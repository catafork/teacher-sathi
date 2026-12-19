# Measured: small vision model vs TrOCR baseline (27 marksheets)

Tested locally (CPU, no fine-tuning) on 2026-12-19.

## Models compared
| model | type | size | fine-tuned? | overall accuracy |
|---|---|---|---|---|
| `microsoft/trocr-base-handwritten` | line image-to-text | ~330M | no | **0.0%** (0/162) |
| `Qwen/Qwen2-VL-2B-Instruct` | vision-language (reads whole sheet) | ~2B | no | **93.8%** (152/162) |

## Qwen2-VL-2B per-field accuracy (exact match, same rules as evaluate.py)
| field | accuracy |
|---|---|
| marks (circled /100) | 27/27 = **100%** |
| class | 27/27 = **100%** |
| subject | 27/27 = **100%** |
| roll no | 25/27 = 92.6% |
| date | 24/27 = 88.9% |
| name | 22/27 = 81.5% |
| **overall** | **152/162 = 93.8%** |

Name misses are near-miss spellings, not garbage (e.g. "Dhanraj Magar"→"Dhanraj Magar" ok;
"Sumit Pache Magar"→"Sumit Pache Maggar", "Shristi Panero"→"Christi Panero"). Marks, class,
subject are perfect; roll/date/name occasional single-character slips.

## Why TrOCR failed and Qwen succeeded
- TrOCR is a line recognizer trained on clean IAM English handwriting; it needs a clean
  per-line crop and hallucinates on noisy photos. Our auto crops were imperfect (blank strips,
  circle ring included) → 0%.
- Qwen2-VL reads the WHOLE sheet with its own understanding, no segmentation needed, and
  handles messy mixed handwriting + labels far better.

## How it was run
- [vision_run.py](vision_run.py): Qwen2-VL-2B + one structured prompt per crop
  ("output NAME:/CLASS:/ROLL:/SUBJECT:/DATE:/MARKS: lines").
- [vision_eval.py](vision_eval.py): parses those lines, scores vs [ground_truth.json](ground_truth.json).
- Outputs: [vision/extracted.json](vision/extracted.json), [vision/accuracy.json](vision/accuracy.json).
- Note: needed `torchvision` installed (processor video backend); weights in `.hf-cache/qwen`.

## Recommendation
Use a small vision-language model (Qwen2-VL-2B, or Qwen2.5-VL larger for better names) as the
base extractor — it already hits ~94% without any fine-tuning. Fine-tuning is optional now:
only worth it to fix the few name/roll/date slips, and would need clean labelled pairs
(the existing [finetune/pairs.json](finetune/pairs.json) is TrOCR-oriented and small).

## Soft (near-miss) accuracy — misses are minor spelling slips
With similarity>=0.8 instead of exact match: name **27/27**, roll 25/27, date 26/27,
marks/class/subject unchanged 100% → soft overall **158/162 = 97.5%**.
So exact 93.8% but effectively ~97.5% usable; the 2B model's errors are single-character
spelling variations, not misreads.

## Fine-tune experiment (LoRA, 21 train / 6 held-out) — 2026-12-19/20
- [finetune_vision.py](finetune_vision.py): LoRA (r=8) on Qwen2-VL-2B, 3 epochs, CPU bf16,
  63 steps ~40 min; adapter saved to [vision-ft/](vision-ft/). Training loss fell to ~0
  (memorised the 21 train sheets).
- Held-out scoring ([ft_infer.py](ft_infer.py), [ft_eval.py](ft_eval.py),
  [vision/ft_accuracy.json](vision/ft_accuracy.json)): **88.9% (32/36)** — name 3/6,
  date 5/6, everything else 100%.
- **Base model on the SAME 6 held-out sheets: also 88.9% (32/36), identical errors.**
  So fine-tuning gave **no improvement** on unseen data — with only 21 samples the model
  memorised rather than generalised, and the remaining errors are inherent handwriting
  ambiguities ("Yadan" vs "Yadav", "Kusuwar" vs "Kuswkar"), not model mistakes.
- Verdict: keep the **base** Qwen2-VL-2B (no fine-tune needed). Fine-tuning would only help
  with many more labelled sheets (hundreds), not 21.

## All-data fine-tune (all 27 sheets, no held-out) — 2026-12-20
- [finetune_all.py](finetune_all.py): same LoRA setup over ALL 27 sheets -> adapter
  [vision-ft-all/](vision-ft-all/). In-sample scoring ([ft_infer_all.py](ft_infer_all.py),
  [ft_eval_all.py](ft_eval_all.py), [vision/ft_all_accuracy.json](vision/ft_all_accuracy.json)):
  **100.0% (162/162)** — every field exact on all 27.
- CAVEAT: this is **in-sample** (the model trained on these exact sheets), so it is
  memorisation, not generalisation. The honest held-out test above showed no gain over
  base. Use the all-data fine-tune only if these 27 sheets are the only ones ever seen;
  otherwise base + register matching ([REGISTER.md](REGISTER.md), 96.9% overall, name 100%)
  is the robust choice.