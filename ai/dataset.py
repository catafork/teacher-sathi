"""Build a labeled digit-glyph dataset from the marksheet photos.

Red marks circle + fraction "NN/100". Numerator = marks (2 digits); denominator
= "100" (1,0,0). Strategy: clean red mask (drop ruled lines/edges), dilate so
digit fragments merge into blobs, group blobs into numerator/denominator by a
y-cluster gap, then column-ink projection splits each cluster into digits.
Digits labeled from ground truth. Outputs 28x28 crops + manifest + verify.
"""
import json
import os
import numpy as np
import cv2
from PIL import Image, ImageDraw

AI = os.path.dirname(os.path.abspath(__file__))
CROPS = os.path.join(AI, "crops")
DATASET = os.path.join(AI, "dataset")
DIGITS_DIR = os.path.join(DATASET, "digits")
VERIFY_DIR = os.path.join(DATASET, "verify")
MANIFEST = os.path.join(DATASET, "manifest.json")
os.makedirs(DIGITS_DIR, exist_ok=True)
os.makedirs(VERIFY_DIR, exist_ok=True)
TARGET = 28


def red_mask(bgr):
    b, g, r = cv2.split(bgr.astype(np.int32))
    return ((r > 90) & ((r - g) > 40) & ((r - b) > 30)).astype(np.uint8) * 255


def clean_mask(bgr, W):
    m = red_mask(bgr)
    n, lbl, stats, _ = cv2.connectedComponentsWithStats(m, 8)
    keep = np.zeros_like(m)
    for i in range(1, n):
        x, y, w, h, a = stats[i]
        if w > 300:
            continue
        if h > 150 and w < 60:
            continue
        if (x + w) < 55:
            continue
        if x > W - 130:
            continue
        keep[lbl == i] = 255
    return keep


def digit_blobs(keep, W):
    """Dilate so fragments merge; return small (digit-sized) left-region blobs."""
    dil = cv2.dilate(keep, np.ones((11, 11), np.uint8), iterations=1)
    cnts, _ = cv2.findContours(dil, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    blobs = []
    for c in cnts:
        x, y, w, h = cv2.boundingRect(c)
        if x > W * 0.62:
            continue
        if max(w, h) > 70 or max(w, h) < 5:
            continue  # ring / line remnant / noise
        blobs.append((x, y, w, h, y + h / 2))
    return blobs


def split_clusters(blobs):
    """Split digit blobs into numerator (top) / denominator (bottom) by the
    largest vertical gap between their centers. Returns (num, den) or (None,None)."""
    if len(blobs) < 2:
        return None, None
    blobs = sorted(blobs, key=lambda t: t[4])
    split, best_gap = None, 0
    for i in range(1, len(blobs)):
        gap = blobs[i][4] - blobs[i - 1][4]
        if gap > best_gap:
            best_gap, split = gap, i
    if split is None or best_gap < 12:
        return None, None
    return blobs[:split], blobs[split:]


def col_runs(prof, thresh=0.5):
    runs, inr, s = [], False, 0
    for i in range(len(prof)):
        if prof[i] > thresh:
            if not inr:
                inr, s = True, i
        else:
            if inr:
                runs.append((s, i - 1))
                inr = False
    if inr:
        runs.append((s, len(prof) - 1))
    return runs


def crop_digit(gray, x0, x1, y0, y1):
    sub = gray[y0:y1 + 1, x0:x1 + 1]
    img = Image.fromarray(sub.astype(np.uint8)).convert("L")
    arr = np.asarray(img)
    m = arr < 128
    if m.any():
        ys, xs = np.where(m)
        img = img.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    img = img.resize((TARGET, TARGET), Image.LANCZOS)
    return np.asarray(img)


def save_digit(a28, image_name, field, label, idx):
    fname = f"{image_name}__{field}__{label}__{idx}.png"
    Image.fromarray(a28).save(os.path.join(DIGITS_DIR, fname))
    return {"image": image_name, "field": field, "label": int(label), "path": fname}


def region_digits(keep, gray, blobs, labels, image_name, prefix, draw):
    x0 = min(b[0] for b in blobs)
    x1 = max(b[0] + b[2] for b in blobs)
    y0 = min(b[1] for b in blobs)
    y1 = max(b[1] + b[3] for b in blobs)
    band = keep[y0:y1 + 1, x0:x1 + 1]
    prof = band.sum(axis=0) / 255.0
    runs = col_runs(prof)
    out = []
    for k, (rx0, rx1) in enumerate(runs):
        if k >= len(labels):
            break
        ax = x0 + rx0
        aw = rx1 - rx0 + 1
        a = crop_digit(gray, ax, ax + aw - 1, y0, y1)
        out.append(save_digit(a, image_name, prefix, labels[k], k))
        if draw:
            draw.rectangle([ax, y0, ax + aw - 1, y1], outline=(0, 200, 0), width=2)
    return out


def process(image_name, gt, draw):
    path = os.path.join(CROPS, image_name + ".png")
    bgr = cv2.imread(path)
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    H, W = bgr.shape[:2]
    keep = clean_mask(bgr, W)
    blobs = digit_blobs(keep, W)
    num, den = split_clusters(blobs)
    if num is None:
        return []
    marks = str(gt["marks"])
    results = region_digits(keep, gray, num, [int(c) for c in marks],
                            image_name, "marks_num", draw)
    results += region_digits(keep, gray, den, [1, 0, 0],
                             image_name, "marks_den", draw)
    return results


def main():
    gt_list = json.load(open(os.path.join(AI, "ground_truth.json")))
    manifest = []
    for gt in gt_list:
        image_name = gt["image"]
        img = Image.open(os.path.join(CROPS, image_name + ".png")).convert("RGB")
        draw = ImageDraw.Draw(img)
        res = process(image_name, gt, draw)
        manifest.extend(res)
        img.save(os.path.join(VERIFY_DIR, image_name + "_verify.png"))
        print(f"{image_name}: {len(res)} digit crops (marks={gt['marks']})")
    json.dump(manifest, open(MANIFEST, "w"), indent=2)
    print(f"\nTOTAL digit crops: {len(manifest)}")


if __name__ == "__main__":
    main()