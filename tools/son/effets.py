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


def metal(dur, n, bas, haut, chute):
    """Acier étouffé : beaucoup de fréquences au hasard, éteintes aussitôt, donc aucune note."""
    t = T(dur); o = np.zeros(len(t))
    for f in np.exp(R.uniform(np.log(bas), np.log(haut), n)): o += np.sin(2 * np.pi * f * t + R.uniform(0, 6.3)) * np.exp(-t / (chute * R.uniform(.5, 1.3))) * R.uniform(.3, 1)
    return o * np.minimum(1, t / .0004)


def rugueux(x, pas, niveaux):
    """Son de borne d'arcade : moins de points, moins de niveaux."""
    x = x / np.abs(x).max(); return np.round(np.repeat(x[::pas], pas)[:len(x)] * niveaux) / niveaux


def salle(x, part, dur=.22):
    n = int(SR * dur); h = filtre(R.normal(size=n), 300, 4500) * np.exp(-np.arange(n) / SR / (dur / 5)); o = np.concatenate([x / np.abs(x).max(), np.zeros(n)]); r = np.convolve(o, h)[:len(o)]; return o + part * r / np.abs(r).max()


def tranchant(g):
    """1. La lame coupe : sifflement très court, chair ouverte. g : 0 léger, 1 lourd, 2 critique."""
    j = R.uniform(.88, 1.14); L = 1 + .55 * g; q = R.uniform(.7, 1.3)
    return mele((0, .55, grain(.05 * L, 3200 * j, 11000, .012 * L, .004)), (.004, 1., grain(.12 * L, 1300 * j, 6500 * j, .021 * L, .002)), (.009 * q, .95, grain(.16 * L, 320, 1500 * j, .036 * L)), (.008, .45 + .15 * g, choc(.14 * L, 520 * j, 125 - 25 * g, .016, .032 * L)), (.02, .6, craque(.13 * L, int(10 + 14 * g), 600, 3400, .035 * L)))


def lourd(g):
    """2. Le coup sourd : le poids d'abord."""
    j = R.uniform(.9, 1.12); L = 1 + .8 * g; q = R.uniform(.7, 1.3)
    return mele((0, .7, grain(.014, 1500, 8000, .0025)), (.001, .8, grain(.09 * L, 700 * j, 3800 * j, .018 * L)), (.002, .85 + .1 * g, choc(.16 * L, 600 * j, 128 - 26 * g, .016, .036 * L)), (.003 * q, 1.1, grain(.15 * L, 260, 1200 * j, .04 * L)), (.012, .4, craque(.13 * L, int(9 + 12 * g), 350, 2400, .035 * L)))


def arcade(g):
    """3. Jeu de combat : claque nette, son écrasé, queue courte."""
    j = R.uniform(.9, 1.14); L = 1 + .7 * g; t = T(.15 * L); f = 150 + (1150 * j - 150) * np.exp(-t / (.014 * L)); c = np.tanh(4 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t / (.032 * L))
    x = mele((0, 1., grain(.01, 2000, 12000, .0018)), (.0005, .75, filtre(c, 160, 5000)), (.001, 1.1, rugueux(grain(.14 * L, 600 * j, 5200 * j, .03 * L), 5, 9)), (.004, .6, grain(.13 * L, 260, 1100, .035 * L)))
    return salle(sature(x / np.abs(x).max(), 3), .3 + .1 * g)


def acier(g):
    """4. Acier contre écorce dure : choc métallique étouffé, sans résonance."""
    j = R.uniform(.88, 1.14); L = 1 + .6 * g
    return mele((0, .8, grain(.012, 2500, 12000, .002)), (.0005, .85, metal(.12 * L, 46, 700 * j, 7500 * j, .017 * L)), (.002, 1., grain(.12 * L, 420, 2600 * j, .026 * L)), (.002, .6, choc(.13 * L, 560 * j, 130 - 20 * g, .015, .03 * L)), (.014, .75, craque(.15 * L, int(12 + 14 * g), 900, 4800, .03 * L)))


CONTACTS = {'1': tranchant, '2': lourd, '3': arcade, '4': acier}


def contacts(cle, prefixe=''):
    """Une famille de contacts : 6 légers, 3 lourds (troisième coup), 3 critiques, tous différents."""
    for nom, n, g, k in (('coup', 6, 0, 2.4), ('coup_lourd', 3, 1, 2.8), ('coup_crit', 3, 2, 3.2)):
        for i in range(n): fini(CONTACTS[cle](g), f'{prefixe}{nom}_{i}', k)


if __name__ == '__main__':
    if len(sys.argv) > 2:  # à l'écoute : contacts seulement, une famille par préfixe
        for c in CONTACTS: contacts(c, f'c{c}_')
        sys.exit()
    for c in CONTACTS: contacts(c, f'c{c}_')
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
