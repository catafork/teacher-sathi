"""Score the fine-tuned model's held-out reads vs ground truth; writes
ai/vision/ft_accuracy.json and prints per-field accuracy."""
import json
import os
from vision_eval import parse, norm, FIELDS

AI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(AI, "vision", "ft_extracted.json")
GT = os.path.join(AI, "ground_truth.json")
OUT = os.path.join(AI, "vision", "ft_accuracy.json")


def main():
    ext = {e["image"]: e for e in json.load(open(SRC))}
    gt = json.load(open(GT))
    rows, per = [], {f: [0, 0] for f in FIELDS}
    for g in gt[21:]:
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
    print("fine-tuned per-field accuracy (held-out):")
    for f in FIELDS:
        print(f"  {f:8} {per[f][0]}/{per[f][1]} = {per[f][0]/per[f][1]*100:.1f}%")
    print(f"OVERALL {hit}/{tot} = {hit/tot*100:.1f}%")
    for r in rows:
        print(r["image"], "marks", r["marks"]["gt"], "->", r["marks"]["pred"] or "(empty)",
              "name", r["name"]["gt"], "->", r["name"]["pred"] or "(empty)")


if __name__ == "__main__":
    main()