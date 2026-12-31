"""Butin des ennemis : cœurs de vie et plaques d'armure, 8 images de reflet. Usage : python3 butin.py <dossier>
Rangées : petit cœur, grand cœur, petite plaque, grande plaque. Cases de 48×48, pied au centre bas."""
import sys
import numpy as np
from PIL import Image
C, N = 48, 8
NUIT = (18, 12, 34)
ROUGE = [(92, 14, 44), (150, 24, 56), (208, 40, 72), (240, 78, 96), (255, 146, 140), (255, 226, 214)]
ACIER = [(48, 54, 74), (82, 92, 116), (124, 136, 160), (168, 180, 200), (212, 222, 234), (255, 255, 255)]
LAITON = [(96, 62, 30), (168, 116, 48), (232, 186, 92), (255, 236, 168)]


def coeur(x, y):  # x, y de -1 à 1, y vers le bas ; < 0 dedans
    x = np.abs(x) * 1.12; y = -(y * 1.12) + .12
    return (x * x + y * y - .62) ** 3 - x * x * y ** 3 * 1.5


def ecu(x, y):
    l = np.where(y < -.1, .86, .86 * np.clip(1 - ((y + .1) / 1.08) ** 2, 0, 1) ** .72)
    return np.maximum(np.abs(x) - l, np.maximum(-.94 + .16 * np.abs(x) ** 1.4 - y, y - .98))


def dessine(forme, r, image):
    a = np.zeros((C, C, 4), np.uint8); Y, X = np.mgrid[:C, :C]; cx, cy = C / 2 - .5, C - 3 - r
    x, y = (X - cx) / r, (Y - cy) / r; f = coeur if forme == 'coeur' else ecu; m = f(x, y) < 0
    bord = np.zeros_like(m)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)): bord |= np.roll(m, (dy, dx), (0, 1))
    p = ROUGE if forme == 'coeur' else ACIER
    # relief : lumière en haut à gauche, facettes de cristal ou tôle bombée
    tr = ((X + Y) % 2) * .06
    if forme == 'coeur': k = 2.55 - 1.15 * x * .8 - 1.7 * y * .8 + .55 * np.sign(x - .12 - y * .25) * -1 + tr
    else: k = 2.4 - 1.3 * np.sin(x * 2.0) - .55 * y + tr + .5 * (np.abs(x) < .1)
    i = np.clip(k, 0, 4).astype(int)
    a[bord | m] = (*NUIT, 255); a[m, :3] = np.array(p)[i][m]
    # liseré intérieur
    d = m.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): d &= np.roll(m, (dy, dx), (0, 1))
    lis = m & ~d
    if forme == 'coeur':
        a[lis & (y > .1)] = (*p[0], 255); a[lis & (y < -.2) & (x < .1)] = (*p[4], 255)
        for sx, sy, t in ((-.42, -.42, .17), (-.18, -.6, .07)): a[(np.hypot(x - sx, y - sy) < t) & m] = (*p[5], 255)
    else:
        e = f(x * 1.36, y * 1.36) < 0; e2 = f(x * 1.6, y * 1.6) < 0; an = m & ~e
        a[an, :3] = np.array(p)[np.clip(3.7 - 1.5 * x - 1.0 * y, 1, 5).astype(int)][an]; a[e & ~e2, :3] = p[0]
        g = np.clip(2.3 - .9 * np.sign(x) - .7 * y + tr * 2, 0, 3).astype(int); a[e2, :3] = np.array(p)[g][e2]  # tôle pliée au milieu
        q = np.hypot(x, y + .12); a[(q < .3) & m, :3] = NUIT; n = (q < .24) & m; a[n, :3] = np.array(LAITON)[np.clip(1.8 - 5 * x - 5 * (y + .12), 0, 3).astype(int)][n]
        for sx, sy in ((-.66, -.66), (.66, -.66), (0, .78)): a[(np.hypot(x - sx, y - sy) < .09) & m] = (*p[0], 255)
    # éclat qui balaie l'image
    b = x + y * .6 - (-1.9 + 3.8 * image / (N - 1)); s = (np.abs(b) < .14) & m & ~lis
    a[s, :3] = (a[s, :3] * .35 + np.array(p[5]) * .65).astype(np.uint8)
    return a


o = np.concatenate([np.concatenate([dessine(f, r, i) for i in range(N)], 1) for f, r in (('coeur', 11), ('coeur', 17), ('ecu', 12), ('ecu', 18))], 0)
Image.fromarray(o, 'RGBA').save(sys.argv[1] + '/butin.png', optimize=True)
