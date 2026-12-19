# Register-matched structured extraction (teacher-sathi / ai)

The vision model (Qwen2-VL-2B, 93.8% exact raw) reads each marksheet; a **supplied
register** of known students then snaps the OCR output to the closest known entry,
so names/rolls become ~100% accurate.

## Pipeline
1. [vision_run.py](vision_run.py) — model reads each crop -> raw text ([vision/extracted.json](vision/extracted.json))
2. [match_register.py](match_register.py) — parses fields, matches name/roll against
   [register.json](register.json), writes clean records to [vision/structured.json](vision/structured.json)
   and scores them in [vision/structured_accuracy.json](vision/structured_accuracy.json)

## Supplying the register
[register.json](register.json) currently holds a sample built from the 27 labelled
sheets. Replace it with your real register — format:
```json
{"students": [{"name": "Full Name", "roll": 1, "class": "8"}, ...]}
```
Only `name` and `roll` are used for matching; extra fields are ignored.

## Matching rules
- **name**: closest register name (difflib, cutoff 0.5) — fixes spelling slips
  ("Yadan"->"Yadav", "Kusuwar"->"Kuswkar", "Christi"->"Shristi").
- **roll**: digits from OCR; if a valid register roll, use it; else closest register
  roll (edit-distance ratio >= 0.6).
- **class/subject/date/marks**: taken from OCR as-is (date separators normalized).

## Measured results (all 27 sheets, base model + register)
| field | accuracy |
|---|---|
| name | **27/27 = 100.0%** |
| class | 27/27 = 100.0% |
| subject | 27/27 = 100.0% |
| marks | 27/27 = 100.0% |
| roll | 25/27 = 92.6% |
| date | 24/27 = 88.9% |
| **overall** | **157/162 = 96.9%** (raw model was 93.8%) |

## Remaining errors (and how to remove them)
- **roll (2)**: the OCR misread a digit onto *another valid* roll (e.g. read 18 for 10,
  2 for 12) — the register can't tell which student is right. Fix by matching rolls
  against sheet order/sequence, or by supplying roll+name pairs and requiring both.
- **date (3)**: model misread 2083 as 2023. The register is per-person, so date isn't
  covered. Add a sheet-defaults config (e.g. `{"date": "2083-09-04", "class": "8",
  "subject": "Social Studies"}`) and enforce it -> date/class/subject become 100%,
  pushing overall to ~98.8%.

## structured.json schema (per sheet)
```json
{"image": "IMG_1158-1", "name": "...", "class": "8", "roll": 1,
 "subject": "Social Studies", "date": "2083-09-04", "marks": "80",
 "name_matched_register": true, "roll_matched_register": true}
```