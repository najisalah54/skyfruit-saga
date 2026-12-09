# Writes T_BoatWood.png: a tileable greyscale plank texture (4 planks per tile, grain along U) that the boat
# material multiplies over its flat colours. Needs numpy and Pillow:  python make_wood_texture.py
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(11)


def tile_noise(rows, cols):
    """Smooth noise that wraps, stretched along U so it reads as grain."""
    small = rng.random((rows, cols)).astype(np.float32)
    big = np.concatenate([small, small[:, :2]], axis=1)
    img = Image.fromarray((big * 255).astype(np.uint8)).resize((N * (cols + 2) // cols, rows), Image.BICUBIC)
    a = np.asarray(img, dtype=np.float32)[:, :N] / 255.0
    return np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((N, N), Image.BILINEAR), dtype=np.float32) / 255.0


grain = 0.55 * tile_noise(256, 6) + 0.3 * tile_noise(128, 3) + 0.15 * tile_noise(512, 12)
v = np.arange(N)[:, None] / N
plank = np.floor(v * 4).astype(int)
tone = np.array([0.0, -0.07, 0.04, -0.03])[plank % 4]                     # every plank a slightly different board
edge = np.abs((v * 4) % 1.0 - 0.5) * 2                                    # 1 at a seam
seam = np.clip((edge - 0.9) / 0.1, 0, 1) ** 2
u = np.arange(N)[None, :] / N
butt = np.zeros((N, N), np.float32)                                       # where two boards meet end to end
for p, at in enumerate((0.31, 0.78, 0.12, 0.55)):
    butt += (plank == p) * np.clip(1 - np.abs(u - at) * N / 2.5, 0, 1)
img = 0.78 + (grain - 0.5) * 0.34 + tone - 0.5 * seam - 0.35 * butt
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'T_BoatWood.png')
Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), 'L').save(out)
print('wrote', out)
