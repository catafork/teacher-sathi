"""LoRA fine-tune Qwen2-VL-2B on ALL 27 labelled sheets. Saves adapter to ai/vision-ft-all/.
Same setup as finetune_vision.py (3 epochs, CPU bf16, batch 1) but no held-out split."""
import json
import os
import torch
from PIL import Image
from transformers import Qwen2VLProcessor, Qwen2VLForConditionalGeneration
from peft import LoraConfig, get_peft_model

AI = os.path.dirname(os.path.abspath(__file__))
MODEL = os.path.join(AI, ".hf-cache", "qwen")
CROPS = os.path.join(AI, "crops")
OUT = os.path.join(AI, "vision-ft-all")
os.makedirs(OUT, exist_ok=True)

proc = Qwen2VLProcessor.from_pretrained(MODEL)
base = Qwen2VLForConditionalGeneration.from_pretrained(MODEL, torch_dtype=torch.bfloat16)
cfg = LoraConfig(r=8, lora_alpha=16, lora_dropout=0.05,
                 target_modules=["q_proj", "k_proj", "v_proj", "o_proj",
                                 "gate_proj", "up_proj", "down_proj"])
model = get_peft_model(base, cfg)
model.train()

PROMPT = ("Read this handwritten school marksheet. Output exactly these lines, "
          "nothing else:\nNAME: <value>\nCLASS: <value>\nROLL: <value>\n"
          "SUBJECT: <value>\nDATE: <value>\nMARKS: <the circled score out of 100>\n")

gt = json.load(open(os.path.join(AI, "ground_truth.json")))
train = gt  # all 27 sheets
opt = torch.optim.AdamW([p for p in model.parameters() if p.requires_grad], lr=1e-4)

for epoch in range(3):
    for g in train:
        img = Image.open(os.path.join(CROPS, g["image"] + ".png")).convert("RGB")
        msgs = [{"role": "user", "content": [{"type": "image", "image": img},
                                             {"type": "text", "text": PROMPT}]}]
        prompt_text = proc.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
        target = (f"NAME: {g['name']}\nCLASS: {g['class']}\nROLL: {g['roll']}\n"
                  f"SUBJECT: {g['subject']}\nDATE: {g['date']}\nMARKS: {g['marks']}\n")
        full_text = proc.apply_chat_template(
            msgs + [{"role": "assistant", "content": target}],
            tokenize=False, add_generation_prompt=False)
        p = proc(text=[prompt_text], images=[img], return_tensors="pt")
        f = proc(text=[full_text], images=[img], return_tensors="pt")
        labels = f["input_ids"].clone()
        labels[0, :p["input_ids"].shape[1]] = -100
        out = model(**f, labels=labels)
        out.loss.backward()
        opt.step()
        opt.zero_grad()
        print(epoch, g["image"], round(float(out.loss.detach()), 4), flush=True)

model.save_pretrained(OUT)
proc.save_pretrained(OUT)
print("saved adapter ->", OUT)