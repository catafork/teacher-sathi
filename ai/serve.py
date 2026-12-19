"""Serve Qwen2-VL-2B as a structured-JSON marksheet reader on localhost.

The model reads one handwritten marksheet photo and answers with a single JSON
object, field for field:

    {"name": "...", "class": "...", "roll": ..., "subject": "...", "date": "...", "marks": "..."}

Every field is validated (all present, marks a number 0-100, roll numeric), then
name and roll are reconciled against the school register so they match a known
student - the same rules as match_register.py. The register comes from the
request ("register") or REGISTER_PATH (default ai/register.json).

Run from ai/:
    .venv\\Scripts\\python.exe serve.py            # http://127.0.0.1:8000
    $env:SERVE_PORT=9000; .venv\\Scripts\\python.exe serve.py

Endpoints:
    GET  /health    -> {"status": "ok", "model_loaded": true, "port": 8000}
    POST /read      -> {"image_base64": "..."} | {"image_path": "..."} | {"images": ["..."]}
                       optional: "register": {"students": [{"name": "...", "roll": 1}]},
                       "prompt": "...", "max_new_tokens": 256
                       -> {"name", "class", "roll", "subject", "date", "marks",
                           "name_matched_register", "roll_matched_register",
                           "name_written", "roll_written", "valid", "issues", "raw_text"}
    POST /register  -> one photo of a class register: {"images": ["..."], "prompt": "..."}
                       -> {"students": [{"roll", "name", "sure"}], "note"}
"""
import base64
import io
import json
import os
import re
import threading
from contextlib import asynccontextmanager

import torch
from PIL import Image
from fastapi import FastAPI, HTTPException, Request
from transformers import Qwen2VLProcessor, Qwen2VLForConditionalGeneration

from match_register import closest, closest_roll, norm_date
from vision_eval import FIELDS, parse

AI = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.environ.get("MODEL_PATH") or os.path.join(AI, ".hf-cache", "qwen")
ADAPTER_PATH = os.environ.get("ADAPTER_PATH", "")
REGISTER_PATH = os.environ.get("REGISTER_PATH") or os.path.join(AI, "register.json")
PORT = int(os.environ.get("SERVE_PORT") or os.environ.get("PORT") or 8000)
HOST = os.environ.get("SERVE_HOST", "127.0.0.1")

STRUCTURED_PROMPT = (
    "Read this handwritten school marksheet. The images show the sheet and its "
    "marks, roll and name areas. Answer with ONE JSON object and nothing else:\n"
    '{"name": "<student name as written>", "class": "<class>", "roll": <roll number>, '
    '"subject": "<subject>", "date": "<date>", "marks": "<the score out of 100>"}\n'
    'Use "" or null for a field you cannot read. No other text, no markdown.'
)

REGISTER_PROMPT = (
    "This is a photo of one page of a class register. List every student on it, "
    "in order from top to bottom, as one JSON object:\n"
    '{"students": [{"roll": "<roll number as written>", "name": "<name as written>", '
    '"sure": true}], "note": "<anything unclear, or empty>"}\n'
    "Leave out headings, dates, attendance ticks, totals and signatures."
)

_state = {"model": None, "proc": None}
_lock = threading.Lock()


def load_model():
    """Base Qwen2-VL-2B (+ optional LoRA adapter); loaded once, reused across requests."""
    src = MODEL_PATH if os.path.exists(os.path.join(MODEL_PATH, "config.json")) else "Qwen/Qwen2-VL-2B-Instruct"
    proc = Qwen2VLProcessor.from_pretrained(src)
    dtype = torch.bfloat16 if torch.cuda.is_available() else torch.float32
    base = Qwen2VLForConditionalGeneration.from_pretrained(src, torch_dtype=dtype)
    if ADAPTER_PATH and os.path.isdir(ADAPTER_PATH):
        from peft import PeftModel
        base = PeftModel.from_pretrained(base, ADAPTER_PATH)
    base.eval()
    if torch.cuda.is_available():
        base = base.to("cuda")
    return base, proc


@asynccontextmanager
async def lifespan(app: FastAPI):
    with _lock:
        _state["model"], _state["proc"] = load_model()
    print(f"Qwen2-VL loaded from {MODEL_PATH}", flush=True)
    yield


app = FastAPI(title="Teacher Sathi marksheet reader", lifespan=lifespan)


@app.get("/health")
async def health():
    return {"status": "ok", "model_loaded": _state["model"] is not None, "port": PORT}


def images_from(body):
    """PIL images from image_base64, images (list of base64) or image_path."""
    try:
        if body.get("image_base64"):
            return [Image.open(io.BytesIO(base64.b64decode(body["image_base64"]))).convert("RGB")]
        if body.get("images"):
            return [Image.open(io.BytesIO(base64.b64decode(b))).convert("RGB") for b in body["images"]]
        if body.get("image_path"):
            return [Image.open(body["image_path"]).convert("RGB")]
    except Exception as e:
        raise HTTPException(400, f"image could not be decoded: {e}")
    raise HTTPException(400, "send image_base64, images or image_path")


def generate(imgs, prompt, max_new_tokens):
    with _lock:
        model, proc = _state["model"], _state["proc"]
        content = [{"type": "image", "image": im} for im in imgs]
        content.append({"type": "text", "text": prompt})
        msgs = [{"role": "user", "content": content}]
        text = proc.apply_chat_template(msgs, tokenize=False, add_generation_prompt=True)
        inputs = proc(text=[text], images=imgs, return_tensors="pt", padding=True)
        if torch.cuda.is_available():
            inputs = {k: v.to("cuda") for k, v in inputs.items()}
        with torch.no_grad():
            ids = model.generate(**inputs, max_new_tokens=int(max_new_tokens))
        return proc.batch_decode(ids[:, inputs.input_ids.shape[1]:], skip_special_tokens=True)[0].strip()


def json_object(text):
    """The first JSON object in the model output (code fences tolerated), or None."""
    text = re.sub(r"^\s*```(json)?\s*", "", text or "")
    text = re.sub(r"\s*```\s*$", "", text)
    try:
        obj = json.loads(text)
        return obj if isinstance(obj, dict) else None
    except Exception:
        pass
    dec = json.JSONDecoder()
    i = text.find("{")
    while i != -1:
        try:
            obj, _ = dec.raw_decode(text[i:])
            if isinstance(obj, dict):
                return obj
        except Exception:
            pass
        i = text.find("{", i + 1)
    return None


def read_fields(text):
    """Structured fields from the model output: JSON first, NAME:/... lines as fallback."""
    out = {f: "" for f in FIELDS}
    obj = json_object(text)
    if obj:
        for f in FIELDS:
            v = obj.get(f)
            if v is not None:
                out[f] = str(v).strip()
    for f, v in parse(text).items():
        if not out[f]:
            out[f] = v
    return out


def validate(fields):
    """Schema checks: every field present, marks a number 0-100, roll numeric."""
    issues = []
    for f in FIELDS:
        if fields.get(f) == "":
            issues.append(f"{f} not read")
    marks = fields.get("marks", "")
    if marks:
        digits = re.sub(r"\D", "", marks)
        if not digits or not 0 <= int(digits) <= 100:
            issues.append("marks must be a number from 0 to 100")
    roll = fields.get("roll", "")
    if roll and not re.sub(r"\D", "", roll):
        issues.append("roll must be a number")
    return issues


def register_students(body):
    """The register to reconcile against: request override, else REGISTER_PATH."""
    reg = body.get("register")
    if reg is None:
        with open(REGISTER_PATH, encoding="utf-8") as fh:
            reg = json.load(fh)
    if isinstance(reg, list):
        return reg
    return reg.get("students", []) if isinstance(reg, dict) else []


def reconcile(fields, students):
    """Correct name/roll to the closest known student; keep the rest as read."""
    names = [s.get("name", "") for s in students]
    rolls = {int(s["roll"]) for s in students if str(s.get("roll", "")).isdigit()}
    name, name_matched = closest(fields.get("name"), names, 0.5)
    roll, roll_matched = closest_roll(fields.get("roll"), rolls)
    cls = fields.get("class")
    if not cls:
        for s in students:
            if (name and s.get("name") == name) or (roll is not None and str(s.get("roll")) == str(roll)):
                cls = str(s.get("class", ""))
                break
    return {
        "name": name or fields.get("name"),
        "class": cls,
        "roll": roll if roll is not None else (re.sub(r"\D", "", fields.get("roll")) or None),
        "subject": fields.get("subject"),
        "date": norm_date(fields.get("date")),
        "marks": fields.get("marks"),
        "name_matched_register": name_matched,
        "roll_matched_register": roll_matched,
    }


@app.post("/read")
async def read(request: Request):
    body = await request.json()
    imgs = images_from(body)
    prompt = body.get("prompt") or STRUCTURED_PROMPT
    text = generate(imgs, prompt, body.get("max_new_tokens", 256))
    fields = read_fields(text)
    issues = validate(fields)
    rec = reconcile(fields, register_students(body))
    rec.update({
        "name_written": fields.get("name"),
        "roll_written": fields.get("roll"),
        "valid": not issues,
        "issues": issues,
        "raw_text": text,
    })
    return rec


@app.post("/register")
async def register(request: Request):
    body = await request.json()
    imgs = images_from(body)
    prompt = body.get("prompt") or REGISTER_PROMPT
    text = generate(imgs, prompt, body.get("max_new_tokens", 512))
    obj = json_object(text) or {"students": [], "note": "could not be read"}
    out = []
    for s in obj.get("students") if isinstance(obj.get("students"), list) else []:
        if not isinstance(s, dict):
            continue
        roll, name = str(s.get("roll", "")).strip(), str(s.get("name", "")).strip()
        if roll or name:
            out.append({"roll": roll, "name": name, "sure": s.get("sure") is True})
    return {"students": out, "note": str(obj.get("note", "") or "")}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host=HOST, port=PORT)