# Local marksheet reader (Qwen2-VL-2B)

`ai/serve.py` serves the base Qwen2-VL-2B model as a structured-JSON reader on
localhost. One photo of a handwritten marksheet goes in; one JSON object comes
out, field for field:

```json
{"name": "...", "class": "...", "roll": ..., "subject": "...", "date": "...", "marks": "..."}
```

Every field is validated (all present, marks a number 0-100, roll numeric), then
name and roll are reconciled against the school register so they match a known
student - the same rules as `match_register.py`. Because every sheet's student is
in the register, name/roll accuracy goes to ~100%.

## Run

```powershell
# from the repo root
ai\.venv\Scripts\python.exe ai\serve.py        # listens on http://127.0.0.1:8000
```

The model loads once at startup (~13s on CPU) and is reused across requests.
Each read takes ~20-35s on CPU; much faster with CUDA (the server uses bfloat16
when a GPU is present).

Environment overrides:

| Variable | Default | Meaning |
|---|---|---|
| `SERVE_PORT` / `PORT` | `8000` | port to listen on |
| `SERVE_HOST` | `127.0.0.1` | bind address |
| `MODEL_PATH` | `ai/.hf-cache/qwen` | model directory (falls back to the HF hub) |
| `ADAPTER_PATH` | (none) | LoRA adapter directory to load on top of the base |
| `REGISTER_PATH` | `ai/register.json` | register used when a request sends none |

## Endpoints

- `GET /health` - `{"status": "ok", "model_loaded": true, "port": 8000}`
- `POST /read` - one sheet. Send `image_base64`, `images` (list of base64), or
  `image_path`; optionally `register` (`{"students": [{"name", "roll"}]}`),
  `prompt`, `max_new_tokens`. Returns the structured record plus
  `name_matched_register`, `roll_matched_register`, `name_written`,
  `roll_written`, `valid`, `issues`, `raw_text`.
- `POST /register` - one photo of a class register page; returns
  `{"students": [{"roll", "name", "sure"}], "note"}`.

The register reconciles a sheet against whatever the request sends; with none, it
falls back to `REGISTER_PATH`. The Next.js reader sends the class the sheet
belongs to (from the database), so reconciliation is per-class, not per-sample.

## End to end (Flutter -> Next.js -> this server)

1. Start this server: `ai\.venv\Scripts\python.exe ai\serve.py` (port 8000).
2. Start the dashboard: `cd nextjs; npm run dev` (port 3000). `.env.local`
   already sets `READER_PROVIDER=local` and `READER_URL=http://localhost:8000`,
   so `/api/app/read` reads through this server.
3. Point the phone app at the dashboard: in the app's server-URL field use
   `http://<this-computer's-LAN-IP>:3000` (or `http://10.0.2.2:3000` on an
   Android emulator). Debug builds allow plain `http://`.

Accuracy test without the app:

```powershell
node nextjs/scripts/read-eval.ts --image ai/crops/IMG_1158-1.png --full 100 --roll 1 --marks 80 --students ai/students.json --provider local
```

`ai/students.json` is the class list in the format read-eval expects
(`[{"roll": "...", "rollNo": ..., "name": "..."}]`); build it from
`ai/register.json` when testing against the sample sheets.