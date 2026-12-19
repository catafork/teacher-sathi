"""SageMaker inference handler for Qwen2-VL-2B-Instruct (marksheet field extraction).

Deploy on ml.g5.xlarge (GPU). Behaviour:
  - loads the base model from SM_MODEL_DIR if the weights are present there,
    otherwise downloads Qwen/Qwen2-VL-2B-Instruct from the HF hub on first load;
  - optionally wraps a LoRA adapter (set ADAPTER_PATH env, e.g. /opt/ml/model/adapter);
  - accepts JSON {"image_base64": "...", "prompt": "..."} or {"image_path": "..."};
  - returns {"text": "<NAME/CLASS/ROLL/SUBJECT/DATE/MARKS lines>"}.

Standard SageMaker serving-script contract: model_fn / input_fn / predict_fn / output_fn.
"""
import base64
import io
import json
import os

import torch
from PIL import Image
from transformers import Qwen2VLProcessor, Qwen2VLForConditionalGeneration

MODEL_DIR = os.environ.get("SM_MODEL_DIR", "/opt/ml/model")
HF_MODEL_ID = os.environ.get("HF_MODEL_ID", "Qwen/Qwen2-VL-2B-Instruct")
ADAPTER_PATH = os.environ.get("ADAPTER_PATH", "")
DEFAULT_PROMPT = (
    "Read this handwritten school marksheet. Output exactly these lines, "
    "nothing else:\nNAME: <value>\nCLASS: <value>\nROLL: <value>\n"
    "SUBJECT: <value>\nDATE: <value>\nMARKS: <the circled score out of 100>\n"
)


def _load_image(data):
    if data.get("image_base64"):
        return Image.open(io.BytesIO(base64.b64decode(data["image_base64"]))).convert("RGB")
    if data.get("image_path"):
        return Image.open(data["image_path"]).convert("RGB")
    raise ValueError("request must contain image_base64 or image_path")


def model_fn(model_dir):
    """Load base model (+ optional LoRA adapter) once; reuse across requests."""
    src = model_dir if os.path.exists(os.path.join(model_dir, "config.json")) else HF_MODEL_ID
    proc = Qwen2VLProcessor.from_pretrained(src)
    base = Qwen2VLForConditionalGeneration.from_pretrained(src, torch_dtype=torch.bfloat16)
    if ADAPTER_PATH and os.path.isdir(ADAPTER_PATH):
        from peft import PeftModel
        base = PeftModel.from_pretrained(base, ADAPTER_PATH)
    base.eval()
    if torch.cuda.is_available():
        base = base.to("cuda")
    return {"model": base, "proc": proc}


def input_fn(input_data, content_type):
    return json.loads(input_data)


def predict_fn(data, state):
    model, proc = state["model"], state["proc"]
    img = _load_image(data)
    prompt = data.get("prompt", DEFAULT_PROMPT)
    msgs = [{"role": "user", "content": [{"type": "image", "image": img},
                                          {"type": "text", "text": prompt}]}]
    text = proc.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
    inputs = proc(text=[text], images=[img], return_tensors="pt", padding=True)
    if torch.cuda.is_available():
        inputs = {k: v.to("cuda") for k, v in inputs.items()}
    with torch.no_grad():
        ids = model.generate(**inputs, max_new_tokens=int(data.get("max_new_tokens", 120)))
    out = proc.batch_decode(ids[:, inputs.input_ids.shape[1]:], skip_special_tokens=True)[0].strip()
    return {"text": out}


def output_fn(prediction, content_type):
    return json.dumps(prediction)