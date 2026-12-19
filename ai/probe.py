import sys
import numpy as np
from PIL import Image
from scipy import ndimage


def red_mask(img):
    a = np.asarray(img.convert("RGB")).astype(int)
    R, G, B = a[..., 0], a[..., 1], a[..., 2]
    # red ink: R channel clearly dominant over G and B
    return (R > 90) & ((R - G) > 40) & ((R - B) > 30)


def analyze(path):
    img = Image.open(path)
    m = red_mask(img)
    lbl, n = ndimage.label(m)
    print("image:", path, "red pixels:", int(m.sum()), "components:", n)
    comps = []
    for i in range(1, n + 1):
        ys, xs = np.where(lbl == i)
        if len(xs) == 0:
            continue
        comps.append((i, len(xs), xs.min(), xs.max(), ys.min(), ys.max()))
    # sort by size desc, show the big ones (likely circle + digit clusters)
    comps.sort(key=lambda c: -c[1])
    for c in comps[:12]:
        print("  comp", c[0], "size", c[1], "x", c[2], c[3], "y", c[4], c[5])
    # visualization: highlight red pixels in green
    vis = np.asarray(img.convert("RGB")).copy()
    vis[m] = [0, 255, 0]
    out = path.replace(".png", "_redvis.png")
    Image.fromarray(vis).save(out)
    print("  saved vis ->", out)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        analyze(p)