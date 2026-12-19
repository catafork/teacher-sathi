"""Download TrOCR files directly into ai/.hf-cache/model (existing dir, no temp
subdirs) so the sandbox allows writes, then inference loads from the local path."""
import os
import urllib.request

AI = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(AI, ".hf-cache", "model")
os.makedirs(D, exist_ok=True)
BASE = "https://huggingface.co/microsoft/trocr-base-handwritten/resolve/main/"
FILES = ["config.json", "generation_config.json", "merges.txt",
         "preprocessor_config.json", "special_tokens_map.json",
         "tokenizer_config.json", "vocab.json", "model.safetensors"]
for f in FILES:
    dst = os.path.join(D, f)
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        print("skip", f)
        continue
    urllib.request.urlretrieve(BASE + f, dst)
    print("got", f, os.path.getsize(dst))
print("done")