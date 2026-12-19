"""Local test of the SageMaker serving handler (ai/sagemaker/inference.py) on this PC.

Loads the local Qwen2-VL-2B weights (ai/.hf-cache/qwen) and exercises the exact
model_fn/input_fn/predict_fn/output_fn code path the AWS endpoint will use, over the
marksheet crops, scoring with the same field rules as ai/vision_eval.py.

Usage: python local_test.py [sheet_indices...]   (default: all sheets)
Writes ai/sagemaker/local_accuracy.json.
"""
import importlib.util
import json
import os
import sys
import time

AI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # ai/
SM = os.path.join(AI, "sagemaker")
os.environ["SM_MODEL_DIR"] = os.path.join(AI, ".hf-cache", "qwen")


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


inference = _load("inference", os.path.join(SM, "inference.py"))
ve = _load("vision_eval", os.path.join(AI, "vision_eval.py"))

gt = json.load(open(os.path.join(AI, "ground_truth.json")))
idxs = [int(a) for a in sys.argv[1:]] if len(sys.argv) > 1 else list(range(len(gt)))

state = inference.model_fn(os.environ["SM_MODEL_DIR"])
rows, per = [], {f: [0, 0] for f in ve.FIELDS}
for i in idxs:
    g = gt[i]
    data = {"image_path": os.path.join(AI, "crops", g["image"] + ".png")}
    t0 = time.time()
    pred = inference.predict_fn(data, state)
    out = inference.output_fn(pred, "application/json")
    p = ve.parse(json.loads(out)["text"])
    row = {"image": g["image"], "seconds": round(time.time() - t0, 1)}
    for f in ve.FIELDS:
        ok = ve.norm(p[f]) == ve.norm(g[f]) and p[f] != ""
        per[f][0] += 1 if ok else 0
        per[f][1] += 1
        row[f] = {"gt": g[f], "pred": p[f], "ok": ok}
    rows.append(row)
    print(f"[{i}] {g['image']} {row['seconds']}s  marks {g['marks']} -> {p['marks'] or '(empty)'}"
          f"  name {g['name']} -> {p['name'] or '(empty)'}", flush=True)

tot = sum(per[f][1] for f in ve.FIELDS)
hit = sum(per[f][0] for f in ve.FIELDS)
summary = {"per_field": {f: {"ok": per[f][0], "total": per[f][1],
                              "acc": round(per[f][0] / per[f][1], 3) if per[f][1] else 0}
                          for f in ve.FIELDS},
            "overall": {"ok": hit, "total": tot, "acc": round(hit / tot, 3) if tot else 0},
            "rows": rows}
json.dump(summary, open(os.path.join(SM, "local_accuracy.json"), "w"), indent=2)
print("OVERALL", hit, "/", tot, "=", round(hit / tot * 100, 1) if tot else 0, "%")