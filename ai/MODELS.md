# OCR base-model comparison (messy handwritten marksheets)

Reference data used for comparison: 27 photographed handwritten marksheets
(`ai/crops/`), ground truth in `ai/ground_truth.json` (marks, name, class, roll,
subject, date). Pre-fine-tune baseline measured with the chosen base model below.

## Candidates

| Model | Handwriting strength | Fine-tunable | Local/CPU | Cost/keys | Notes |
|---|---|---|---|---|---|
| **TrOCR-base-handwritten** (Microsoft, MIT) | **Best open-source for handwritten English lines** — transformer vision encoder + text decoder trained specifically on handwritten text (arXiv 2109.10282) | Yes (HF Trainer / simple loop) | Yes (CPU, slow but OK for ~190 line crops) | Free | Chosen base. [model card](https://huggingface.co/microsoft/trocr-base-handwritten) |
| PaddleOCR (PP-OCRv5 / handwriting) | Good on print; handwriting support weaker than TrOCR for English | Yes | Yes (CPU) | Free | Faster on CPU; better if text were Chinese/print |
| Tesseract | Poor on handwriting (baseline only) | Hard (traineddata) | Yes | Free | Not a good pick for messy handwriting |
| EasyOCR / docTR | Print-oriented, mediocre handwriting | Partial | Yes | Free | Not recommended here |
| Google Cloud Vision / Azure Read OCR | **Best** handwriting accuracy | No (black box) | Cloud | Paid, needs keys | Best accuracy but no fine-tune control |
| VL LLM (Qwen2.5-VL via Ollama) | Good extraction via prompting | Heavy (VL fine-tune) | Heavy (GBs) | Free | Overkill for field extraction |

## Recommendation

**Base = `microsoft/trocr-base-handwritten`**, fine-tuned on our line crops.
Reasoning: it is the strongest *open-source, locally runnable, fine-tunable* model
built for handwritten text; MIT licensed; integrates with `transformers`+`torch`
which we already install in `ai/.venv`. Cloud OCR would score higher but offers no
fine-tuning and needs paid keys; Tesseract/EasyOCR are known weak on messy
handwriting.

## Measured pre-fine-tune baseline

Run `ai/ocr_run.py` (TrOCR over `ai/ocr/lines.json` crops) then `ai/evaluate.py`
(compares to `ai/ground_truth.json`). Results in `ai/ocr/accuracy.json`.
See FINETUNE.md for the training path.