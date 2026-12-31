"""Bruit répétable, relief (rouge, vert) et flaques (bleu) des sols, pour l'éclairage réaliste. Usage : python3 ambiance.py <dossier des images>"""
import sys
import numpy as np
from PIL import Image

D = sys.argv[1]


def bruit(n, graine, pente):
    r = np.random.default_rng(graine); f = np.fft.fftfreq(n)
    k = np.hypot(*np.meshgrid(f, f)); k[0, 0] = 1
    a = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * k ** -pente * (k > 1.5 / n)).real
    return a.ravel().argsort().argsort().reshape(n, n) / (n * n - 1)  # réparti également de 0 à 1


def flou(a, r):
    for ax in (0, 1):
        for _ in range(3):
            a = sum(np.roll(a, i, ax) for i in range(-r, r + 1)) / (2 * r + 1)
    return a


def sol_eau(i, a, terre, eau=.016):
    """Relief et flaques d'un sol. eau : part du terrain couverte de flaques."""
    H, W = a.shape[:2]
    y, x = np.mgrid[0:H, 0:W]
    d = (np.abs((x - 440) / 288) ** 3.4 + np.abs((y - 300) / 172) ** 3.4) ** (1 / 3.4)
    b = np.tile(bruit(256, 20 + i, 2.3), (4, 4)); yy = (y * 1.75).astype(int) % 1024  # flaques étirées en largeur
    v = b[yy, x % 1024] * .75 + terre * .42 - np.clip(d - .95, 0, 1) * 3
    s = np.sort(v.ravel())[min(H * W - 1, int(H * W * (1 - eau)))]
    m = np.clip((flou(v, 1) - s) / .075 + .5, 0, 1) if eau > 0 else np.zeros((H, W))
    vide = np.array(Image.open(f'{D}/sol_{i}_lueur.png').convert('RGBA'))[..., 3] > 217; m = m * np.clip(1 - flou(vide.astype(float), 4) * 7, 0, 1)  # pas de flaque sur les plaques brisées
    g = np.array(Image.open(f'{D}/sol_{i}_hd.png').convert('RGB')) @ (.35, .5, .15) / 255
    pente = [np.clip((np.roll(g, -1, ax) - np.roll(g, 1, ax)) * 3.4, -1, 1) for ax in (1, 0)]
    pente = [q.reshape(H, 2, W, 2).mean((1, 3)) for q in pente]
    rel = [np.round((np.round(q * 12) / 12 * .5 + .5) * 254) for q in pente]
    Image.fromarray(np.uint8(np.stack([*rel, np.round(m * 32) / 32 * 255], -1))).save(f'{D}/sol_{i}_eau.png', optimize=True)


if __name__ == '__main__':
    Image.fromarray(np.uint8(np.stack([bruit(256, 1, 1.9), bruit(256, 2, 1.5), bruit(256, 3, 1.1)], -1) * 255)).save(f'{D}/bruit.png', optimize=True)
    for i in range(4):
        a = np.array(Image.open(f'{D}/sol_{i}.png').convert('RGB')).astype(float)
        sol_eau(i, a, flou(((a[..., 0] >= a[..., 1]) & (a[..., 0] > 40)).astype(float), 6))
