"""Bruits de combat : lames, impacts, morts, esquives. Du bruit et des chocs, jamais de note tenue (sinon : clochette).
Usage : python3 effets.py <dossier des sons>"""
import sys
import numpy as np
from base import SR, ecrit, filtre, sature

D = sys.argv[1]; R = np.random.default_rng(7)
T = lambda s: np.arange(int(SR * s)) / SR


def grain(dur, bas, haut, chute, att=.0006, ordre=2):
    """Souffle filtré qui s'éteint."""
    t = T(dur); return filtre(R.normal(size=len(t)), bas, haut, ordre) * np.exp(-t / chute) * np.minimum(1, t / att)


def choc(dur, f0, f1, vite, chute):
    """Coup sourd : une fréquence qui tombe si vite qu'on n'entend pas de note."""
    t = T(dur); f = f1 + (f0 - f1) * np.exp(-t / vite); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / chute) * np.minimum(1, t / .0008)


def craque(dur, n, bas, haut, etale):
    """Petites cassures irrégulières : chair, bois, écorce."""
    o = np.zeros(int(SR * dur))
    for _ in range(n):
        g = grain(.018, bas, haut, R.uniform(.0015, .005)) * R.uniform(.3, 1); i = int(min(R.exponential(etale), dur - .02) * SR); o[i:i + len(g)] += g
    return o


def mele(*l):
    n = max(int(d * SR) + len(x) for d, _, x in l); o = np.zeros(n)
    for d, g, x in l:
        i = int(d * SR); o[i:i + len(x)] += g * x / max(1e-9, np.abs(x).max())
    return o


def fini(x, nom, k=2.2, crete=.84):
    x = filtre(x, 45, None); x = sature(x / np.abs(x).max(), k); q = int(.012 * SR); x[-q:] *= np.linspace(1, 0, q); ecrit(x / np.abs(x).max() * crete, f'{D}/{nom}.ogg', 5)


def souffle(dur, f0, f1, pic, larg=.55):
    """Lame ou corps qui fend l'air : bande de bruit qui glisse de f0 à f1."""
    t = T(dur); n = len(t); b = R.normal(size=n); o = np.zeros(n); pas = 256; f = f0 * (f1 / f0) ** (t / dur); fen = np.hanning(pas * 2)
    for i in range(0, n - pas * 2, pas):
        c = f[i + pas]; o[i:i + pas * 2] += filtre(b[max(0, i - 400):i + pas * 2], c * (1 - larg), min(18000, c * (1 + larg)))[-pas * 2:] * fen
    return o * np.where(t < pic, (t / pic) ** 1.6, np.exp(-(t - pic) / (dur - pic) * 5))


if __name__ == '__main__':
    for i in range(4):  # coup d'épée : claquement, tranche, corps, chair
        j = R.uniform(.9, 1.12)
        fini(mele((0, .8, grain(.012, 1800, 9000, .0022)), (.001, 1., grain(.09, 800 * j, 4800 * j, .02)), (.002, .6, choc(.13, 620 * j, 135, .015, .03)), (.003, 1., grain(.13, 330, 1500 * j, .034)), (.012, .5, craque(.13, 14, 500, 3200, .03))), f'coup_{i}', 2.6)
    for i in range(2):  # troisième coup : plus lourd, plus long
        j = R.uniform(.92, 1.06)
        fini(mele((0, .8, grain(.016, 1500, 8500, .003)), (.001, 1., grain(.15, 650 * j, 4200, .034)), (.002, .7, choc(.28, 560 * j, 82, .022, .06)), (.003, 1.1, grain(.22, 280, 1300, .055)), (.018, .65, craque(.22, 26, 350, 2600, .05))), f'coup_lourd_{i}', 3.0)
    fini(mele((0, 1, grain(.02, 1500, 10000, .004)), (.001, 1.1, grain(.22, 600, 4800, .05)), (.002, .8, choc(.42, 700, 62, .026, .09)), (.003, 1.2, grain(.32, 260, 1300, .08)), (.015, .9, craque(.32, 44, 300, 3000, .08)), (.03, .35, souffle(.3, 3800, 700, .03))), 'coup_crit', 3.4)
    for i in range(3):  # choc d'un sort ou d'une lame qui tourne
        j = [1., 1.14, .88][i]
        fini(mele((0, .6, grain(.02, 700, 4000, .004)), (.001, .6, choc(.13, 480 * j, 145 * j, .016, .03)), (.002, 1, grain(.13, 330, 1700 * j, .032))), f'choc_{i}', 2.2)
    for i in range(3):  # épée dans l'air
        j = [1., 1.2, .74][i]
        fini(mele((0, 1, souffle([.2, .18, .3][i], 700 * j, 2600 * j, [.075, .065, .13][i])), (0, .5, souffle([.2, .18, .3][i], 240 * j, 700 * j, [.08, .07, .14][i]))), f'lame_{i}', 1.4, .7)
    for i in range(3):  # ennemi vaincu : il éclate
        j = [1., 1.2, .8][i]
        fini(mele((0, .7, grain(.02, 900, 7000, .004)), (.001, .7, choc(.32, 440 * j, 75, .03, .075)), (.004, 1.1, grain(.34, 300, 2000 * j, .08)), (.02, .8, craque(.4, 60, 350, 3600 * j, .1))), f'mort_{i}', 2.6)
    fini(mele((0, 1, souffle(.26, 500, 1900, .06)), (0, .55, choc(.12, 190, 80, .03, .04))), 'esquive', 1.5, .75)
    fini(mele((0, .8, souffle(.5, 2600, 260, .02)), (0, .8, choc(.6, 420, 60, .07, .15)), (.0, .5, grain(.03, 1200, 9000, .006)), (.06, .5, souffle(.6, 300, 1300, .3))), 'parfait', 2.2)
    fini(mele((0, .7, grain(.02, 500, 3500, .005)), (.001, .8, choc(.32, 420, 85, .03, .08)), (.003, 1.1, grain(.26, 260, 1300, .065)), (.01, .4, craque(.2, 18, 300, 1800, .05))), 'blesse', 3.0)
