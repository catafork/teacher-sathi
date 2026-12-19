"""Build the TrOCR fine-tune set from line crops + ground truth.
marks pairs are exact (from GT); text pairs use base-OCR text, flagged unverified.
Splits train/test 80/20 by image. Outputs ai/finetune/{pairs,train,test}.json.
"""
import json
import os

AI = os.path.dirname(os.path.abspath(__file__))
GT = os.path.join(AI, "ground_truth.json")
LINES = os.path.join(AI, "ocr", "lines.json")
EXTRACTED = os.path.join(AI, "ocr", "extracted.json")
OUT = os.path.join(AI, "finetune")
os.makedirs(OUT, exist_ok=True)

KEY = {"name": "name", "class": "class", "roll": "roll", "subject": "subject", "date": "date"}


def main():
    gt = {g["image"]: g for g in json.load(open(GT))}
    lines = json.load(open(LINES))
    extracted = {}
    if os.path.exists(EXTRACTED):
        for e in json.load(open(EXTRACTED)):
            extracted.setdefault(e["path"], e.get("text", ""))
    pairs = []
    for L in lines:
        g = gt[L["image"]]
        if L["kind"] == "marks":
            # numerator = first marks band (by y), denominator = second
            bands = sorted([x for x in lines if x["image"] == L["image"] and x["kind"] == "marks"],
                           key=lambda x: x["y0"])
            order = [x["path"] for x in bands].index(L["path"])
            target = str(g["marks"]) if order == 0 else "100"
            pairs.append({"path": L["path"], "target": target, "kind": "marks", "verified": True})
        else:
            low = (extracted.get(L["path"], "") or "").lower()
            field = next((k for k in KEY if k in low), None)
            target = extracted.get(L["path"], "")
            pairs.append({"path": L["path"], "target": target, "kind": "text",
                          "field": field, "verified": False})
    json.dump(pairs, open(os.path.join(OUT, "pairs.json"), "w"), indent=2)
    images = sorted({p["path"].split("__")[0] for p in pairs})
    test_imgs = set(images[::5])  # ~20%
    train = [p for p in pairs if p["path"].split("__")[0] not in test_imgs]
    test = [p for p in pairs if p["path"].split("__")[0] in test_imgs]
    json.dump(train, open(os.path.join(OUT, "train.json"), "w"), indent=2)
    json.dump(test, open(os.path.join(OUT, "test.json"), "w"), indent=2)
    print(f"pairs={len(pairs)} train={len(train)} test={len(test)}")


if __name__ == "__main__":
    main()