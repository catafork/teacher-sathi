"""Pre-fine-tune accuracy test: run microsoft/trocr-base-handwritten over every
OCR line crop and dump recognized text to ai/ocr/extracted.json.
"""
import json
import os
import torch
from PIL import Image
from transformers import TrOCRProcessor, VisionEncoderDecoderModel

AI = os.path.dirname(os.path.abspath(__file__))
LINES = os.path.join(AI, "ocr", "lines")
EXTRACTED = os.path.join(AI, "ocr", "extracted.json")
MODEL = os.path.join(AI, ".hf-cache", "model")

print("loading trocr-base-handwritten (local) ...")
model = VisionEncoderDecoderModel.from_pretrained(MODEL)
proc = TrOCRProcessor.from_pretrained(MODEL)
model.eval()

lines = json.load(open(os.path.join(AI, "ocr", "lines.json")))
out = []
for i, L in enumerate(lines):
    img = Image.open(os.path.join(LINES, L["path"])).convert("RGB")
    inputs = proc(images=img, return_tensors="pt")
    with torch.no_grad():
        ids = model.generate(**inputs)
    txt = proc.batch_decode(ids, skip_special_tokens=True)[0]
    out.append(dict(L, text=txt))
    if i % 20 == 0:
        print(f"{i}/{len(lines)}")
json.dump(out, open(EXTRACTED, "w"), indent=2)
print("done ->", EXTRACTED)
