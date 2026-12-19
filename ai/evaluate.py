"""Compare TrOCR extracted text against ground_truth.json and report per-field
and overall accuracy (pre-fine-tune baseline)."""
import json
import os
import re

AI = os.path.dirname(os.path.abspath(__file__))
EXTRACTED = os.path.join(AI, "ocr", "extracted.json")
GT = os.path.join(AI, "ground_truth.json")


def digits(s):
    return re.sub(r"\D", "", s or "")


def field_value(text, key):
    low = (text or "").lower()
    if key in low:
        idx = low.find(key)
        rest = text[idx + len(key):]
        return rest.split(":", 1)[-1].strip() if ":" in rest else rest.strip()
    return None


def predict(image_extracted):
    text_lines = [e for e in image_extracted if e["kind"] == "text"]
    marks_lines = sorted([e for e in image_extracted if e["kind"] == "marks"],
                         key=lambda e: e["y0"])
    pred = {}
    pred["marks"] = digits(marks_lines[0]["text"]) if marks_lines else ""
    pred["name"] = field_value(" ".join(e["text"] for e in text_lines), "name")
    pred["class"] = field_value(" ".join(e["text"] for e in text_lines), "class")
    pred["roll"] = field_value(" ".join(e["text"] for e in text_lines), "roll")
    pred["subject"] = field_value(" ".join(e["text"] for e in text_lines), "subject")
    pred["date"] = digits(field_value(" ".join(e["text"] for e in text_lines), "date") or "")
    return pred


def norm(s):
    if s is None:
        return ""
    return re.sub(r"[^a-z0-9]", "", str(s).lower())


def main():
    ex = json.load(open(EXTRACTED))
    gt = {g["image"]: g for g in json.load(open(GT))}
    by_image = {}
    for e in ex:
        by_image.setdefault(e["image"], []).append(e)
    fields = ["marks", "name", "class", "roll", "subject", "date"]
    hits = {f: 0 for f in fields}
    total = 0
    rows = []
    for image, g in gt.items():
        pred = predict(by_image.get(image, []))
        row = {"image": image, "gt": {f: g[f] for f in fields}, "pred": pred}
        for f in fields:
            total += 1
            ok = norm(pred[f]) == norm(g[f]) and pred[f] != ""
            if ok:
                hits[f] += 1
            row[f] = "OK" if ok else "MISS"
        rows.append(row)
    print("per-field accuracy:")
    for f in fields:
        print(f"  {f:8s} {hits[f]}/{len(gt)} = {100.0*hits[f]/len(gt):.1f}%")
    correct = sum(hits.values())
    print(f"OVERALL {correct}/{total} = {100.0*correct/total:.1f}%")
    json.dump(rows, open(os.path.join(AI, "ocr", "accuracy.json"), "w"), indent=2)
    for r in rows:
        print(f"{r['image']}: marks gt={r['gt']['marks']} pred={r['pred']['marks']} "
              f"({r['marks']}) name={r['name']} ({r['name'] if 'name' in r else '?'})")


if __name__ == "__main__":
    main()