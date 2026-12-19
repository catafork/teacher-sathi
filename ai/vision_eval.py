"""Score Qwen2-VL vision output against ground truth using the same field rules
as evaluate.py; writes ai/vision/accuracy.json."""
import json
import os
import re

AI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(AI, "vision", "extracted.json")
GT = os.path.join(AI, "ground_truth.json")
OUT = os.path.join(AI, "vision", "accuracy.json")
FIELDS = ["name", "class", "roll", "subject", "date", "marks"]


def norm(s):
    if s is None:
        return ""
    return re.sub(r"[^a-z0-9]", "", str(s).lower())


def parse(text):
    out = {f: "" for f in FIELDS}
    for line in (text or "").splitlines():
        m = re.match(r"\s*(NAME|CLASS|ROLL|SUBJECT|DATE|MARKS)\s*:\s*(.*)$", line, re.I)
        if not m:
            continue
        key = m.group(1).lower()
        if key == "name":
            out["name"] = m.group(2).strip()
        elif key == "class":
            out["class"] = m.group(2).strip()
        elif key == "roll":
            out["roll"] = m.group(2).strip()
        elif key == "subject":
            out["subject"] = m.group(2).strip()
        elif key == "date":
            out["date"] = m.group(2).strip()
        elif key == "marks":
            d = re.sub(r"\D", "", m.group(2))
            out["marks"] = d[:2] if d else ""
    return out


def main():
    ext = {e["image"]: e for e in json.load(open(SRC))}
    gt = json.load(open(GT))
    rows, per = [], {f: [0, 0] for f in FIELDS}
    for g in gt:
        p = parse(ext.get(g["image"], {}).get("text", ""))
        row = {"image": g["image"]}
        for f in FIELDS:
            ok = norm(p[f]) == norm(g[f]) and p[f] != ""
            per[f][0] += 1 if ok else 0
            per[f][1] += 1
            row[f] = {"gt": g[f], "pred": p[f], "ok": ok}
        rows.append(row)
    tot = sum(per[f][1] for f in FIELDS)
    hit = sum(per[f][0] for f in FIELDS)
    summary = {"per_field": {f: {"ok": per[f][0], "total": per[f][1],
                                  "acc": round(per[f][0] / per[f][1], 3) if per[f][1] else 0}
                             for f in FIELDS},
               "overall": {"ok": hit, "total": tot, "acc": round(hit / tot, 3) if tot else 0},
               "rows": rows}
    json.dump(summary, open(OUT, "w"), indent=2)
    print("per-field accuracy:")
    for f in FIELDS:
        print(f"  {f:8} {per[f][0]}/{per[f][1]} = {per[f][0]/per[f][1]*100:.1f}%")
    print(f"OVERALL {hit}/{tot} = {hit/tot*100:.1f}%")
    for r in rows:
        print(r["image"], "marks", r["marks"]["gt"], "->", r["marks"]["pred"] or "(empty)",
              "name", r["name"]["gt"], "->", r["name"]["pred"] or "(empty)")


if __name__ == "__main__":
    main()