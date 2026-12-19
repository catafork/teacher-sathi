import os
import numpy as np
import cv2
from PIL import Image

AI = os.path.dirname(os.path.abspath(__file__))
CROPS = os.path.join(AI, "crops")
DBG = os.path.join(AI, "dataset", "debug")
os.makedirs(DBG, exist_ok=True)


def red_mask(bgr):
    b, g, r = cv2.split(bgr.astype(np.int32))
    return ((r > 90) & ((r - g) > 40) & ((r - b) > 30)).astype(np.uint8) * 255


def dump(name):
    bgr = cv2.imread(os.path.join(CROPS, name + ".png"))
    H, W = bgr.shape[:2]
    m = red_mask(bgr)
    Image.fromarray(m).save(os.path.join(DBG, name + "_red.png"))
    m2 = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8), iterations=2)
    Image.fromarray(m2).save(os.path.join(DBG, name + "_red2.png"))
    cnts, _ = cv2.findContours(m2, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
    print(f"=== {name} (W={W}) contours={len(cnts)} ===")
    rows = []
    for c in cnts:
        x, y, w, h = cv2.boundingRect(c)
        rows.append((x, y, w, h, cv2.contourArea(c)))
    rows.sort(key=lambda t: -(t[2] * t[3]))
    for (x, y, w, h, a) in rows[:20]:
        print(f"  bbox=({x},{y},{w},{h}) area={a:.0f} ar={w/max(h,1):.2f}")


for n in ["IMG_1158-1", "IMG_1167", "IMG_1185"]:
    dump(n)