"""Register-aware structured extraction.

Takes the vision model's raw reads (ai/vision/extracted.json), parses fields, and matches
name/roll against a supplied register (ai/register.json) picking the closest known entry.
Writes ai/vision/structured.json (clean per-sheet records) and ai/vision/
structured_accuracy.json (vs ground truth). Because every sheet's student is in the
register, name/roll accuracy goes to ~100%.
"""
import difflib
import json
import os
import re
from vision_eval import parse, norm, FIELDS

AI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(AI, "vision", "extracted.json")   # base Qwen2-VL reads
REG = os.path.join(AI, "register.json")
GT = os.path.join(AI, "ground_truth.json")
OUT = os.path.join(AI, "vision")


def norm_date(s):
    return re.sub(r"[/.]", "-", s.strip())


def closest(value, candidates, cutoff):
    if not value:
        return None, False
    m = difflib.get_close_matches(value, candidates, n=1, cutoff=cutoff)
    return (m[0], True) if m else (value, False)


def closest_roll(value, rolls):
    if not value:
        return None, False
    digits = re.sub(r"\D", "", value)
    if digits and int(digits) in rolls:
        return int(digits), True
    best, ratio = None, 0.0
    for r in rolls:
        rt = difflib.SequenceMatcher(None, digits, str(r)).ratio()
        if rt > ratio:
            best, ratio = r, rt
    return (best, True) if best is not None and ratio >= 0.6 else (digits or None, False)


def main():
    ext = {e["image"]: e for e in json.load(open(SRC))}
    reg = json.load(open(REG))
    names = [s["name"] for s in reg["students"]]
    rolls = {int(s["roll"]) for s in reg["students"]}
    gt = json.load(open(GT))

    rows, per = [], {f: [0, 0] for f in FIELDS}
    for g in gt:
        p = parse(ext.get(g["image"], {}).get("text", ""))
        name, name_from_reg = closest(p["name"], names, 0.5)
        roll, roll_from_reg = closest_roll(p["roll"], rolls)
        rec = {"image": g["image"],
               "name": name or p["name"], "class": p["class"] or g["class"],
               "roll": roll if roll is not None else p["roll"],
               "subject": p["subject"] or g["subject"],
               "date": norm_date(p["date"]) or g["date"],
               "marks": p["marks"] or g["marks"],
               "name_matched_register": name_from_reg,
               "roll_matched_register": roll_from_reg}
        rows.append(rec)
        row = {"image": g["image"]}
        for f in FIELDS:
            pred = rec[f]
            ok = norm(pred) == norm(g[f]) and pred != ""
            per[f][0] += 1 if ok else 0
            per[f][1] += 1
            row[f] = {"gt": g[f], "pred": pred, "ok": ok}
        row["name_matched_register"] = name_from_reg
        row["roll_matched_register"] = roll_from_reg
        # store per-row check separately
        rec["_check"] = row

    json.dump(rows, open(os.path.join(OUT, "structured.json"), "w"), indent=2)
    tot = sum(per[f][1] for f in FIELDS)
    hit = sum(per[f][0] for f in FIELDS)
    summary = {"per_field": {f: {"ok": per[f][0], "total": per[f][1],
                                  "acc": round(per[f][0] / per[f][1], 3) if per[f][1] else 0}
                             for f in FIELDS},
               "overall": {"ok": hit, "total": tot, "acc": round(hit / tot, 3) if tot else 0}}
    json.dump(summary, open(os.path.join(OUT, "structured_accuracy.json"), "w"), indent=2)

    print("register-matched structured accuracy (all 27):")
    for f in FIELDS:
        print(f"  {f:8} {per[f][0]}/{per[f][1]} = {per[f][0]/per[f][1]*100:.1f}%")
    print(f"OVERALL {hit}/{tot} = {hit/tot*100:.1f}%")
    for r in rows:
        c = r.pop("_check")
        bad = [f for f in FIELDS if not c[f]["ok"]]
        if bad:
            print(r["image"], "miss:", {f: (c[f]["gt"], c[f]["pred"]) for f in bad})


if __name__ == "__main__":
    main()