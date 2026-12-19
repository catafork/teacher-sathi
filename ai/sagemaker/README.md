# Running Qwen2-VL-2B on AWS (SageMaker, GPU xlarge)

Deploy target: **`ml.g5.xlarge`** (1× A10G GPU, ~16 GB VRAM — the 2B model in bf16
needs ~4–5 GB, so this is comfortable). The serving code is in this folder:

- `inference.py` — SageMaker serving handler (loads the model, runs the marksheet prompt)
- `requirements.txt` — pinned libs the endpoint installs at deploy time

The model weights live on *this* machine in `ai/.hf-cache/qwen` (~4 GB). You do **not**
need to move them: `inference.py` downloads `Qwen/Qwen2-VL-2B-Instruct` from the HF hub
on the endpoint's first request (endpoints have internet access by default). If you'd
rather ship the weights, upload `ai/.hf-cache/qwen` to S3 and point the model at it.

## 0. Copy the two files to the AWS machine

`inference.py` and `requirements.txt` are plain text — copy them any way you like
(paste into files, USB, email, Drive). They must sit together in one folder.

Optional: the fine-tuned LoRA adapters (`ai/vision-ft`, `ai/vision-ft-all`) are small
(≈tens of MB). Copy one of those folders too if you want the fine-tuned variant;
set `ADAPTER_PATH` in the endpoint env (see step 3). Base-only works and is what
`VISION_TEST.md` recommends.

## 1. Create an S3 bucket (console, on the AWS machine)

1. AWS console → **S3** → **Create bucket**.
   - Name: e.g. `teacher-sathi-models` (globally unique)
   - Region: pick the same region you'll deploy in (e.g. `us-east-1` or `ap-south-1`)
   - Leave everything else default → create.
2. Open the bucket → **Create folder** `code/` → upload `inference.py` and
   `requirements.txt` into it.

## 2. Create the model (console)

1. AWS console → **SageMaker** → left nav **Models** → **Create model**.
2. Model name: `qwen2-vl-2b-marksheet`.
3. **Bring your own model (BYOM)** / inference script:
   - Inference script: `s3://teacher-sathi-models/code/inference.py`
   - Requirements: `s3://teacher-sathi-models/code/requirements.txt`
4. Container image: choose a **PyTorch GPU** image (the console lists GPU images;
   pick e.g. `pytorch-inference:2.4-gpu-py311-...`). CPU images work too but are slow.
5. Model data: leave empty (weights download from HF hub at first request).
   Or set it to `s3://teacher-sathi-models/model/` if you uploaded the weights.
6. Instance type: **`ml.g5.xlarge`**.
7. Create the model.

## 3. Deploy the endpoint (console)

1. From the model page → **Deploy** → endpoint name `qwen2-vl-2b-marksheet`
   → instance count 1 → **Deploy**.
2. Wait for status **InService** (a few minutes).
3. (Optional, fine-tuned variant) edit the model's environment to add
   `ADAPTER_PATH=/opt/ml/model/adapter` after uploading the adapter folder to
   `s3://teacher-sathi-models/model/adapter/` and setting that folder as model data.

## 4. Test it

Console: model page → **Test endpoint** (paste a JSON body), or CLI on the AWS machine:

```bash
# one marksheet crop, base64-encoded
$img = [Convert]::ToBase64String([IO.File]::ReadAllBytes("IMG_1158-1.png"))
$body = @{ image_base64 = $img } | ConvertTo-Json -Compress
aws sagemaker invoke-endpoint --endpoint-name qwen2-vl-2b-marksheet \
  --content-type application/json --body $body
```

Expected output: `{"text": "NAME: ...\nCLASS: ...\nROLL: ...\nSUBJECT: ...\nDATE: ...\nMARKS: ..."}`.
First call is slow (downloads ~4 GB of weights); subsequent calls are fast on the GPU.
Validate against `ai/ground_truth.json` with the field rules in `ai/vision_eval.py`.

## 5. CLI alternative (if you prefer commands over the console)

```bash
# 1. bucket + code
aws s3 mb s3://teacher-sathi-models
aws s3 cp inference.py       s3://teacher-sathi-models/code/inference.py
aws s3 cp requirements.txt   s3://teacher-sathi-models/code/requirements.txt

# 2. model (image URI is region-specific; see note below)
aws sagemaker create-model --model-name qwen2-vl-2b-marksheet \
  --primary-container Image=<pytorch-gpu-image-uri>,ModelData=s3://teacher-sathi-models/code/ \
  --execution-role-arn <sagemaker-execution-role-arn>

# 3. endpoint config + endpoint
aws sagemaker create-endpoint-config --endpoint-config-name qwen2vl-cfg --json '{
  "EndpointConfigName": "qwen2vl-cfg",
  "ProductionVariants": [{
    "VariantName": "AllTraffic",
    "ModelName": "qwen2-vl-2b-marksheet",
    "InitialInstanceCount": 1,
    "InstanceType": "ml.g5.xlarge"
  }]
}'
aws sagemaker create-endpoint --endpoint-name qwen2-vl-2b-marksheet \
  --endpoint-config-name qwen2vl-cfg
aws sagemaker wait endpoint-in-service --endpoint-name qwen2-vl-2b-marksheet
```

Notes:
- `<pytorch-gpu-image-uri>` — get it from the console's image dropdown, or with the
  SageMaker Python SDK: `python -c "from sagemaker.image_uris import retrieve; print(retrieve('pytorch-inference', '<region>', version='2.4', pytorch_version='2.4', py_version='py311', instance_type='ml.g5.xlarge'))"`.
- `<sagemaker-execution-role-arn>` — an IAM role trusted by `sagemaker.amazonaws.com`
  with `AmazonSageMakerFullAccess` + read access to the bucket. The console creates
  one for you during BYOM if you don't have it.

## 6. Cost & cleanup

- `ml.g5.xlarge` ≈ **$0.5–0.7/hr** on-demand while the endpoint runs (SageMaker
  endpoints don't support Spot).
- **Delete when idle**: `aws sagemaker delete-endpoint --endpoint-name qwen2-vl-2b-marksheet`
  (and the endpoint config) so you don't pay while not testing.
- S3 storage for the code is negligible; weights (if uploaded) ≈ $0.02–0.03/GB-month.

## 7. Wire into the Next.js app (later)

Server-side route handler calling the endpoint with SigV4
(`@aws-sdk/client-sagemaker-runtime`), keys in `.env.local`. Keep the call server-side
so credentials never reach the browser.