"""Segment marksheets into OCR line crops using the RULED lines as separators.
- text lines: gaps between horizontal ruled lines that contain black ink
- marks: the red circle band (fraction num/den), inverted
Outputs ai/ocr/lines/*.png + lines.json.
"""
import json
import os
import numpy as np
import cv2
from PIL import Image

AI = os.path.dirname(os.path.abspath(__file__))
CROPS = os.path.join(AI, "crops")
LINES = os.path.join(AI, "ocr", "lines")
os.makedirs(LINES, exist_ok=True)


def masks(bgr):
    b, g, r = cv2.split(bgr.astype(np.int32))
    red = ((r > 90) & ((r - g) > 40) & ((r - b) > 30))
    blue = ((b > r + 15) & (b > 60))
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    neutral = (np.abs(r - g) < 25) & (np.abs(g - b) < 25) & (np.abs(r - b) < 25)
    black = (gray < 100) & neutral & (~red) & (~blue)
    return black, red


def runs_of(rows):
    runs, i, n = [], 0, len(rows)
    while i < n:
        if rows[i]:
            j = i
            while j < n and rows[j]:
                j += 1
            runs.append((i, j - 1))
            i = j
        else:
            i += 1
    return runs


def main():
    gt_list = json.load(open(os.path.join(AI, "ground_truth.json")))
    out = []
    for gt in gt_list:
        name = gt["image"]
        bgr = cv2.imread(os.path.join(CROPS, name + ".png"))
        H, W = bgr.shape[:2]
        black, red = masks(bgr)
        ruled = (red.sum(axis=1) > 0.5 * W)
        ruled_runs = [r for r in runs_of(ruled) if r[1] - r[0] >= 1]
        # text lines: gaps between ruled lines containing black ink
        k = 0
        bounds = [0] + [r[0] for r in ruled_runs] + [H]
        for a, b in zip(bounds[:-1], bounds[1:]):
            seg = black[a:b, :]
            ink = seg.sum(axis=1)
            rows = np.where(ink > 3)[0]
            if len(rows) < 5:
                continue
            y0, y1 = a + int(rows[0]), a + int(rows[-1])
            fn = f"{name}__line{k}.png"
            Image.fromarray(bgr[y0:y1 + 1, :, :]).save(os.path.join(LINES, fn))
            out.append({"image": name, "kind": "text", "y0": int(y0), "y1": int(y1), "path": fn})
            k += 1
        # marks: red circle band on the left
        red_left = red.copy()
        red_left[:, int(W * 0.45):] = False
        crow = red_left.sum(axis=1)
        circle_runs = [r for r in runs_of(crow > 40) if r[1] - r[0] >= 40]
        if circle_runs:
            y0, y1 = circle_runs[0]
            sub = red_left[y0:y1 + 1, :]
            cols = np.where(sub.sum(axis=0) > 2)[0]
            if len(cols):
                x0, x1 = int(cols[0]), int(cols[-1])
                inv = np.where(sub[:, x0:x1 + 1], 0, 255).astype(np.uint8)
                fn = f"{name}__marks0.png"
                Image.fromarray(inv).save(os.path.join(LINES, fn))
                out.append({"image": name, "kind": "marks", "y0": int(y0), "y1": int(y1), "path": fn})
    json.dump(out, open(os.path.join(AI, "ocr", "lines.json"), "w"), indent=2)
    print("line crops:", len(out))


if __name__ == "__main__":
    main()