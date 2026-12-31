"""Flaques nocives, en gris (teintées dans le jeu). Usage : python3 flaque.py <dossier>"""
import sys
import numpy as np
from PIL import Image
W, H = 144, 90
o = np.zeros((H, W * 3, 4), np.uint8)
for v in range(3):
    r = np.random.default_rng(20 + v); y, x = np.mgrid[:H, :W]; dx, dy = (x - W / 2 + .5) / (W / 2 - 3), (y - H / 2 + .5) / (H / 2 - 3); a = np.arctan2(dy, dx); d = np.hypot(dx, dy)
    b = .84 + sum(r.uniform(.02, .06) * np.sin(k * a + r.uniform(0, 6.3)) for k in (2, 3, 4, 5, 7)); m = d < b; q = d / b
    g = np.full((H, W), 118.); g[q > .55] = 100; g[q > .8] = 74; g[(q > .93)] = 46
    tr = (x + y) % 2 == 0; g[(q > .5) & (q <= .55) & tr] = 108; g[(q > .75) & (q <= .8) & tr] = 86
    # reflet : croissant clair en haut à gauche, points ronds
    c = (np.hypot(dx + .1, dy + .16) < .62) & ~(np.hypot(dx - .02, dy - .03) < .66); g[c & m] = 206; g[c & m & (np.hypot(dx + .12, dy + .2) < .56)] = 236
    for _ in range(9):
        t, s, R = r.uniform(0, 6.3), r.uniform(.15, .66), r.integers(2, 5); cx, cy = W / 2 + np.cos(t) * s * W * .42, H / 2 + np.sin(t) * s * H * .42; k = np.hypot(x - cx, (y - cy) * 1.25); g[(k < R) & m] = 58; g[(k < R - 1) & m] = 156; g[(np.hypot(x - cx + 1, y - cy + 1) < 1) & m] = 255
    for _ in range(6):  # éclaboussures détachées
        t = r.uniform(0, 6.3); R = r.integers(2, 4); cx, cy = W / 2 + np.cos(t) * W * .465, H / 2 + np.sin(t) * H * .46; k = np.hypot(x - cx, y - cy); n = (k < R) & ~m; m = m | n; g[n] = 90
    A = np.where(m, np.where(q > .93, 235, 205), 0); o[:, v * W:(v + 1) * W] = np.stack([g, g, g, A], 2).clip(0, 255)
Image.fromarray(o, 'RGBA').save(sys.argv[1] + '/flaque.png', optimize=True)
