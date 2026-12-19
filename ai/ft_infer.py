"""Run the fine-tuned Qwen2-VL (base + LoRA adapter) over the held-out sheets
(gt[21:]) and save reads to ai/vision/ft_extracted.json."""
import json
import os
import torch
from PIL import Image
from transformers import Qwen2VLProcessor, Qwen2VLForConditionalGeneration
from peft import PeftModel

AI = os.path.dirname(os.path.abspath(__file__))
MODEL = os.path.join(AI, ".hf-cache", "qwen")
FT = os.path.join(AI, "vision-ft")
CROPS = os.path.join(AI, "crops")
OUT = os.path.join(AI, "vision")
os.makedirs(OUT, exist_ok=True)

proc = Qwen2VLProcessor.from_pretrained(MODEL)
base = Qwen2VLForConditionalGeneration.from_pretrained(MODEL, torch_dtype=torch.bfloat16)
model = PeftModel.from_pretrained(base, FT)
model.eval()

PROMPT = ("Read this handwritten school marksheet. Output exactly these lines, "
          "nothing else:\nNAME: <value>\nCLASS: <value>\nROLL: <value>\n"
          "SUBJECT: <value>\nDATE: <value>\nMARKS: <the circled score out of 100>\n")

gt = json.load(open(os.path.join(AI, "ground_truth.json")))
res = []
for g in gt[21:]:
    img = Image.open(os.path.join(CROPS, g["image"] + ".png")).convert("RGB")
    msgs = [{"role": "user", "content": [{"type": "image", "image": img},
                                          {"type": "text", "text": PROMPT}]}]
    text = proc.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
    inputs = proc(text=[text], images=[img], return_tensors="pt", padding=True)
    with torch.no_grad():
        ids = model.generate(**inputs, max_new_tokens=120)
    out = proc.batch_decode(ids[:, inputs.input_ids.shape[1]:], skip_special_tokens=True)[0]
    res.append({"image": g["image"], "text": out.strip()})
    print(g["image"], flush=True)
json.dump(res, open(os.path.join(OUT, "ft_extracted.json"), "w"), indent=2)
print("done")