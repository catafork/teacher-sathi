# Fine-tuning TrOCR on our marksheet handwriting (plan — not yet run)

Base model: `microsoft/trocr-base-handwritten`. Fine-tune teaches it *our*
handwriting style and the marks fraction layout.

## 1. Dataset (prepared, not trained)

`ai/build_finetune.py` emits:
- `ai/finetune/pairs.json` — every OCR line crop + target text.
  - `kind=marks` pairs are **exact** (numerator -> true marks digits,
    denominator -> "100", from `ground_truth.json`).
  - `kind=text` pairs use the base-OCR text as target and are flagged
    `verified=false`; correct them against ground truth before trusting results.
- `ai/finetune/train.json` / `test.json` — 80/20 split **by image** (no leakage).

Format per pair: `{"path": <png under ai/ocr/lines>, "target": <str>, "kind": ..., "verified": bool}`.

## 2. Training procedure (HF transformers)

```python
from transformers import AutoProcessor, TrOCRForConditionalGeneration, TrainingArguments, Trainer
model = TrOCRForConditionalGeneration.from_pretrained("microsoft/trocr-base-handwritten")
proc  = AutoProcessor.from_pretrained("microsoft/trocr-base-handwritten")
# dataset: image -> processor(images=..., text=target, padding=True, truncation=True)
# collate, then Trainer(model, args=TrainingArguments(lr=5e-5, num_train_epochs=3,
#   per_device_train_batch_size=4, eval_strategy="steps"), train_dataset=..., ...)
```
- LR ~5e-5, 2-4 epochs, batch 4 (CPU: expect slow; GPU strongly recommended).
- Evaluate on `test.json` with the same `evaluate.py` logic (field accuracy),
  not just token accuracy, because the goal is field extraction.
- Keep `ai/ocr/accuracy.json` (base) as the before/after comparison.

## 3. After fine-tune

Re-run `ai/ocr_run.py` pointed at the fine-tuned checkpoint, then `ai/evaluate.py`;
report accuracy delta vs the base baseline. Export for app use via
`model.save_pretrained()` (optionally quantize to int8 for Flutter/tflite parity
with `flutter/assets/models/digits_int8.tflite`).

## 4. Why not fine-tune yet

Baseline first (this run) tells us whether fine-tuning is even needed and gives an
honest accuracy reference; fine-tune only after reviewing `ai/ocr/accuracy.json`.