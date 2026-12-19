"""Download Qwen2-VL-2B-Instruct files directly into ai/.hf-cache/qwen."""
import os
import urllib.request

AI = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(AI, ".hf-cache", "qwen")
os.makedirs(D, exist_ok=True)
BASE = "https://huggingface.co/Qwen/Qwen2-VL-2B-Instruct/resolve/main/"
FILES = ["chat_template.json", "config.json", "generation_config.json",
         "merges.txt", "model-00001-of-00002.safetensors",
         "model-00002-of-00002.safetensors", "model.safetensors.index.json",
         "preprocessor_config.json", "tokenizer.json", "tokenizer_config.json",
         "vocab.json"]
for f in FILES:
    dst = os.path.join(D, f)
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        print("skip", f)
        continue
    urllib.request.urlretrieve(BASE + f, dst)
    print("got", f, os.path.getsize(dst))
print("done")