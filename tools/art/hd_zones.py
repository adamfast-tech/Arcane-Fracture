"""Les autres régions en haute définition : Collines d'Ambre, Marais Murmurants, Cœur de l'Écho et le village de Havre-Aube.
Sols et décors. Usage : python3 hd_zones.py <dossier> [nom,nom…]   (sans liste : tout). Écrit aussi zones_hd.json, à fusionner dans data/decor_hd.json."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.argv = sys.argv if len(sys.argv) > 1 else ['x', '.']
import hd_decor, decor, ambiance
from hd_decor import Sculpt
from vox import hexa
from decor import W, H, arbre, buisson, rocher, fbm

PI = np.pi
rnd = lambda g: np.random.default_rng(g)


# ---------------------------------------------------------------- végétation et pierres

def saule(g, h, r, tons, luit):
    def f():
        m = Sculpt(graine=g); rg = rnd(g)
        m.part('t').ligne([(0, 0, 0), (rg.uniform(-4, 4), h * .5, 0), (0, h, 0)], r * .22, r * .15, '3c3440')
        for i in range(8):
            t = i / 8 * 6.283; m.ligne([(2 * np.cos(t), 6, 2 * np.sin(t)), (r * .5 * np.cos(t), 1.5, r * .4 * np.sin(t)), (r * .8 * np.cos(t + .3), -1, r * .6 * np.sin(t + .3))], r * .09, .7, '2c2832' if i % 2 else '3c3440')
        m.part('f')
        for i in range(7):
            t = i * 2.4; q = .55 * r * (i / 7) ** .5
            m.boule((q * np.cos(t), h + (7 - i) * 1.4, q * np.sin(t)), (r * .5, r * .34, r * .5), tons[i % 3], rugueux=.45)
        for i in range(26):  # rideaux de feuilles
            t = i / 26 * 6.283; q = r * rg.uniform(.62, 1.0); l = h * rg.uniform(.45, .85)
            x, z = q * np.cos(t), q * np.sin(t) * .8
            m.ligne([(x * .7, h + 4, z * .7), (x, h - 2, z), (x * 1.08, h - l * .6, z * 1.08), (x * 1.05, h - l, z * 1.05)], 2.4, .7, tons[i % 3])
            if i % 3 == 0:
                m.boule((x * 1.05, h - l - 1, z * 1.05), 1.3, luit, True)
        return m, int(r * 3.4), h + int(r) + 10
    return f


def mort(g, h):
    def f():
        m = Sculpt(graine=g); rg = rnd(g); m.part('t').ligne([(0, 0, 0), (3, h * .4, 0), (-1, h * .75, 1), (4, h, 0)], 5.5, 2, '4a4450')
        for i, (y, d) in enumerate(((.45, 1), (.6, -1), (.78, 1), (.9, -1))):
            x = 14 * d * (1.2 - y * .5); m.ligne([(1, h * y, 0), (x, h * (y + .12), rg.uniform(-4, 4)), (x * 1.5, h * (y + .3), 0), (x * 1.4, h * (y + .42), 0)], 2.4, .5, '3c3642')
            m.ligne([(x, h * (y + .12), 0), (x * 1.9, h * (y + .14), 2)], 1.4, .4, '4a4450')
        for i in range(7):
            t = i / 7 * 6.283; m.tige((3 * np.cos(t), 6, 3 * np.sin(t)), (13 * np.cos(t), -1, 11 * np.sin(t)), 2.8, .8, '34303c')
        m.boule((-3, 5, -4), (5, 3, 3), '3c6a54')
        return m, 60, int(h * 1.5)
    return f


def touffe(g, n, h, c, tete=None, lum=False):
    def f():
        m = Sculpt(graine=g); rg = rnd(g); m.part('t')
        for i in range(n):
            x, z = rg.uniform(-10, 10), rg.uniform(-6, 6); k = h * rg.uniform(.6, 1.1); b = rg.uniform(-3, 3)
            m.ligne([(x, 0, z), (x + b * .3, k * .6, z), (x + b, k, z)], .9, .5, c[i % len(c)])
            if tete and i % 2 == 0:
                m.tige((x + b, k, z), (x + b * 1.2, k + 5, z), 1.6, 1.3, tete, lum)
        return m, 40, int(h * 1.4) + 6
    return f


def menhir(g, h, c='8a7a68', rune='ffb040'):
    def f():
        m = Sculpt(graine=g); rg = rnd(g); m.part('t')
        for i in range(5):
            y = i / 5 * h; k = 1 - .10 * i; m.boule((rg.uniform(-.8, .8), y + h * .1, 0), (8.5 * k, h * .19, 6 * k), c, rugueux=.4)
        m.ligne([(-3, h * .72, -6.4), (3, h * .66, -6.4), (-2, h * .5, -6.8), (2, h * .38, -6.8)], .9, .9, rune, lum=True)
        m.boule((-5, 2, -4), (6, 3, 5), '8a8038').boule((6, 1.5, -3), (5, 2.4, 4), '6c5c2c')
        return m, 34, h + 14
    return f


def tente(c1, c2):
    def f():
        m = Sculpt(graine=51); m.part('t')
        for i in range(9):
            t = i / 9 * 2 * PI + .2; x, z = 21 * np.cos(t), 15 * np.sin(t)
            if abs(t - 4.71) > .35:
                m.tige((0, 33, 0), (x, 1, z), 3.0, 7.2, c1 if i % 2 else c2)
        m.boule((0, 9, -7), (7, 10, 4), '1c1218').tige((0, 28, 0), (3, 45, 1), 1.2, .9, '6c4a30').tige((0, 28, 0), (-5, 43, -1), 1.2, .9, '5a3f33')
        for x in (-8, 8):
            m.tige((x, 0, -13), (x * .3, 25, -6), 1.2, 1.0, '7a5a42')
        m.boule((0, 28, -4.6), (3.4, 3.8, 3), 'ece2c4').boule((-1.2, 28.4, -7), 1, '1c1218').boule((1.3, 28.4, -7), 1, '1c1218')
        return m, 66, 54
    return f


def totem():
    m = Sculpt(graine=52); m.part('t').tige((0, 0, 0), (0, 44, 0), 5, 4.4, '6c4a30')
    for y, c in ((9, 'a43c28'), (21, 'd08c30'), (33, '4c7c3c')):
        m.boule((0, y, -1), (7.4, 5.4, 6.4), c)
        for s in (-1, 1):
            m.boule((s * 3, y + 1.4, -6.6), 1.7, 'ff70f0', True).tige((s * 6, y + 3, 0), (s * 13, y + 7, 1), 2.2, .5, c)
        m.tige((-3.4, y - 3, -5.6), (3.4, y - 3, -5.6), 1.2, 1.2, 'ece2c4')
    m.boule((0, 47, 0), (6, 5.4, 6), 'ece2c4').boule((-2.2, 47, -5), 1.5, '1c1218').boule((2.2, 47, -5), 1.5, '1c1218')
    for s in (-1, 1):
        m.ligne([(s * 5, 49, 0), (s * 11, 53, 0), (s * 12, 61, -1)], 2.2, .4, 'dccab0')
    m.boule((0, 0, 0), (9, 3, 8), '6a5a48')
    return m, 50, 70


def palissade():
    m = Sculpt(graine=53); rg = rnd(53); m.part('t')
    for i in range(7):
        x = -18 + i * 6; h = 20 + rg.uniform(-3, 4); m.tige((x, 0, 0), (x + rg.uniform(-1, 1), h, 0), 3, 2.8, ('7a5a42', '5a3f33', '6c4a30')[i % 3]).tige((x, h, 0), (x, h + 7, 0), 2.8, .3, 'a8845c')
    m.tige((-21, 10, -3), (21, 11, -3), 1.2, 1.2, 'c8a070').tige((-21, 17, -3), (21, 16, -3), 1.2, 1.2, 'c8a070')
    return m, 56, 36


def brasero(c1='ff8a2a', c2='ffe080'):
    def f():
        m = Sculpt(graine=54); m.part('t')
        for i in range(3):
            t = i * 2.09 + .5; m.tige((9 * np.cos(t), 0, 7 * np.sin(t)), (3 * np.cos(t), 15, 3 * np.sin(t)), 1.3, 1.3, '40404e')
        m.boule((0, 16, 0), (8.4, 4.4, 8.4), '4c4a5a').boule((0, 18, 0), (6.8, 2.4, 6.8), c1, True)
        for x, h, r in ((0, 16, 4.4), (-4, 10, 3), (4, 11, 3), (1, 9, 3.6)):
            m.tige((x, 18, 0), (x * .6, 18 + h, 0), r, .3, c1, True).tige((x * .8, 18, -2), (x * .5, 18 + h * .6, -2), r * .6, .3, c2, True)
        return m, 34, 44
    return f


def nenuphar():
    m = Sculpt(graine=55); m.part('t')
    for x, z, r in ((0, 0, 10), (-13, 5, 7), (12, -6, 8), (8, 8, 5)):
        m.boule((x, .8, z), (r, 1.2, r * .9), '2c6a50').boule((x, 1.4, z), (r * .7, 1, r * .6), '3c8460')
    for i in range(7):
        t = i / 7 * 2 * PI; m.tige((0, 2, 0), (6 * np.cos(t), 7, 5 * np.sin(t)), 1.8, .5, 'd090f0')
    m.boule((0, 5, 0), 2.2, 'a0fff0', True)
    return m, 60, 20


def lanterne_m(c='70f0e0'):
    def f():
        m = Sculpt(graine=56); m.part('t').ligne([(0, 0, 0), (-1.5, 20, 0), (1, 38, 0)], 2.6, 2, '4a4450').ligne([(1, 37, 0), (8, 41, 0), (13, 38, 0)], 1.6, 1.1, '4a4450')
        m.tige((13, 38, 0), (13, 33, 0), .6, .6, '6c6478').boule((13, 27, 0), (4, 5, 4), c, True).tige((13, 32, 0), (13, 34, 0), 4.2, 1.4, '6c6478').tige((13, 21.6, 0), (13, 20.6, 0), 4, 3.6, '6c6478')
        for t in range(4):
            m.tige((13 + 4 * np.cos(t * PI / 2 + .8), 22, 4 * np.sin(t * PI / 2 + .8)), (13 + 4 * np.cos(t * PI / 2 + .8), 32, 4 * np.sin(t * PI / 2 + .8)), .6, .6, '6c6478')
        m.boule((0, 0, 0), (6, 2.6, 6), '3c5c50')
        return m, 46, 50
    return f


def idole():
    m = Sculpt(graine=57); m.part('t').bloc((-11, 0, -8), (11, 7, 8), '4c5a62').boule((0, 15, 0), (11.5, 9.5, 9.5), '5a6c70').boule((0, 12, -5), (8.6, 5, 6), '6c8084')
    for s in (-1, 1):
        m.boule((s * 6, 24, -2), 4.4, '5a6c70').boule((s * 6, 24.4, -5), 2.5, '70f0e0', True).boule((s * 9.6, 8, -6), (4, 3, 5), '4c5a62')
    m.tige((-6, 13, -10), (6, 13, -10), .9, .9, '2c343c').boule((-7, 21, 3), (5, 3, 4), '3c6a54').boule((7, 8, -8), (4, 2.4, 3), '3c6a54')
    return m, 40, 40


# ---------------------------------------------------------------- Cœur de l'Écho

def horloge():
    m = Sculpt(graine=61); m.part('t')
    R = 32
    for i in range(26):
        a, b = i / 30 * 2 * PI - 1.0, (i + 1) / 30 * 2 * PI - 1.0
        m.tige((R * np.cos(a), 36 + R * np.sin(a), 0), (R * np.cos(b), 36 + R * np.sin(b), 0), 3.6, 3.6, 'c89a3c')
    m.boule((0, 36, 2), (R - 2, R - 2, 2.4), '241c44')
    for i in range(12):
        a = i / 12 * 2 * PI
        if i not in (10,):
            m.tige((.74 * R * np.cos(a), 36 + .74 * R * np.sin(a), -1.6), (.88 * R * np.cos(a), 36 + .88 * R * np.sin(a), -1.6), 1.3 if i % 3 else 2.1, 1.3 if i % 3 else 2.1, 'c0a0ff', True)
    m.tige((0, 36, -3), (-2.2, 57, -3), 1.4, .7, '70f0ff', True).tige((0, 36, -3), (.2, 22.5, -3), 2, 1, '70f0ff', True).boule((0, 36, -3.4), 3, 'f4cc62')
    m.boule((-16, 3, 0), (14, 5, 8), '4a4468').boule((15, 2.4, -2), (12, 4, 8), '3c3858').boule((26, 8, -4), (4, 5, 4), 'c89a3c')
    return m, 84, 78


def colonne(g, h, casse=True):
    def f():
        m = Sculpt(graine=g); m.part('t').bloc((-9, 0, -8), (9, 5, 8), '5a5478')
        n = int(h / 8)
        for i in range(n):
            m.tige((0, 6 + i * 8, 0), (0, 12 + i * 8, 0), 6.2, 6.2, ('6c6490', '7a72a0')[i % 2])
            m.tige((-6, 9.4 + i * 8, -4.4), (6, 9.4 + i * 8, -4.4), .8, .8, '4a4468')
        if casse:
            m.tige((-2, 6 + n * 8, 0), (2, 9 + n * 8, 0), 5.4, 2.4, '7a72a0').boule((13, 3, -5), (6, 4, 5), '6c6490').boule((-4, h + 16, 0), 2.6, '7a72a0').boule((6, h + 21, 2), 1.8, '6c6490')
        else:
            m.bloc((-10, 6 + n * 8, -8), (10, 11 + n * 8, 8), '5a5478')
        m.ligne([(-2, 14, -6.6), (2, 20, -6.6), (-1, 27, -6.6)], .8, .8, 'c79aff', lum=True)
        return m, 48, h + 34
    return f


def sablier():
    m = Sculpt(graine=62); m.part('t').bloc((-13, 0, -9), (13, 5, 9), 'b08034').bloc((-13, 45, -9), (13, 50, 9), 'b08034')
    for x in (-11, 11):
        m.tige((x, 4, -5), (x, 46, -5), 1.7, 1.7, 'd8a848')
    m.boule((0, 15, 0), (9, 10, 7.4), '8890c8').boule((0, 35, 0), (9, 10, 7.4), '8890c8').boule((0, 11, -2), (7.4, 6, 6.4), 'c79aff', True).boule((0, 36, -2), (6.4, 4, 6), 'c79aff', True).tige((0, 34, -2), (0, 14, -2), .9, .9, 'f0d8ff', True)
    return m, 42, 58


def cristal_g(c1, c2, c3):
    def f():
        m = Sculpt(graine=63); m.part('t')
        for dx, dz, h, r in ((0, 0, 46, 7), (-11, 2, 30, 5), (11, 1, 34, 5.4), (4, -7, 18, 4), (-6, -6, 14, 3.4)):
            m.tige((dx * .5, 0, dz * .5), (dx, h * .62, dz), r * .7, r, c1, True).tige((dx, h * .62, dz), (dx * 1.2, h, dz), r, .5, c2, True).tige((dx - r * .4, 4, dz - r * .7), (dx - r * .3, h * .8, dz - r * .5), 1, .6, c3, True)
        return m, 50, 58
    return f


# ---------------------------------------------------------------- village

def toit(m, x0, x1, y, z, h, c1, c2, deb=4):
    n = max(4, int(h / 2.7))
    for i in range(n + 1):
        k = i / n
        for s in (-1, 1):
            m.tige((x0 - deb, y + h * k, s * z * (1 - k) * 1.06), (x1 + deb, y + h * k, s * z * (1 - k) * 1.06), 2.3, 2.3, c1 if i % 2 else c2)
    m.tige((x0 - deb, y + h + 1.6, 0), (x1 + deb, y + h + 1.6, 0), 2.0, 2.0, c2)


def rond(m, y, r, ep, c, n=16):
    P = [(r * np.cos(i / n * 2 * PI), y, r * np.sin(i / n * 2 * PI)) for i in range(n + 1)]
    for a, b in zip(P[:-1], P[1:]):
        m.tige(a, b, ep, ep, c)


def fut(m, y0, y1, r0, r1, c1, c2, pas=3.4):
    """Tour ronde : assises de pierre empilées, qui s'affinent de r0 à r1."""
    n = max(1, int((y1 - y0) / pas))
    for i in range(n + 1):
        rond(m, y0 + (y1 - y0) * i / n, r0 + (r1 - r0) * i / n - 1.8, 2.0, c1 if i % 2 else c2)


def fenetre(m, x, y, z, l=5, h=7, c='ffd070'):
    m.bloc((x - l, y, z - 1.2), (x + l, y + h, z), c, True)
    for a in (x - l, x, x + l):
        m.tige((a, y, z - 1.6), (a, y + h, z - 1.6), .8, .8, '5a3f33')
    for b in (y, y + h):
        m.tige((x - l - .6, b, z - 1.6), (x + l + .6, b, z - 1.6), .9, .9, '5a3f33')


def porte(m, x, z, l=6, h=15, c='7a4c30'):
    m.bloc((x - l, 0, z - 1.4), (x + l, h, z), c).boule((x, h, z - .4), (l, 4, 1.4), c)
    for a in (-l, 0, l):
        m.tige((x + a, 0, z - 2), (x + a, h + (2.6 if a == 0 else 0), z - 2), .7, .7, '4a2c1e')
    m.boule((x + l * .6, h * .5, z - 2.4), 1, 'f4cc62')


def maison(g, l, h, th, mur, t1, t2, fen=2, chem=True):
    def f():
        m = Sculpt(graine=g); z = 16; m.part('t').bloc((-l, 0, -z), (l, 5, z), '7a8092').bloc((-l + 1, 4, -z + 1), (l - 1, h, z - 1), mur)
        for x in (-l, -l * .34, l * .34, l):
            m.tige((x, 4, -z), (x, h, -z), 1.5, 1.5, '5a3f33')
        m.tige((-l, h * .55, -z), (l, h * .55, -z), 1.2, 1.2, '5a3f33').tige((-l, h, -z), (l, h, -z), 1.8, 1.8, '5a3f33')
        porte(m, 0 if fen == 2 else -l * .6, -z)
        for x in ((-l * .67, l * .67) if fen == 2 else (l * .1, l * .67)):
            fenetre(m, x, h * .32, -z, 4.4, 7)
            m.tige((x - 5, h * .32 - 1.6, -z - 2), (x + 5, h * .32 - 1.6, -z - 2), 1.6, 1.6, '7a5a42')
            for q in (-3.4, 0, 3.4):
                m.boule((x + q, h * .32 + .4, -z - 2.4), 1.6, ('ff8ac0', 'ffd860', 'ff7a5a')[int(q) % 3])
        toit(m, -l, l, h + 2, z, th, t1, t2, 3)
        if chem:
            m.bloc((l * .5, h + th * .4, 2), (l * .5 + 7, h + th + 8, 9), '8a7a78')
        return m, int(l * 2 + 24), int(h + th + 20)
    return f


def forge():
    m, w, h = maison(71, 27, 29, 17, '8a7468', '5a5a70', '48485c', 1, False)()
    m.bloc((12, 32, 3), (22, 62, 11), '7a7078').boule((17, 63, 7), (4, 3, 4), 'ff7a24', True)
    m.bloc((30, 0, -20), (40, 6, -12), '40404e').bloc((28, 6, -21), (43, 10, -11), '5a5a70').tige((43, 8, -16), (49, 8.6, -16), 2.2, .4, '5a5a70')  # enclume
    m.bloc((4, 6, -19), (18, 16, -15), 'ff7a24', True).boule((11, 11, -19), (5, 4, 2), 'ffe080', True)
    m.tige((-29, 4, -17), (-29, 26, -17), 1.2, 1.2, '7a5a42').tige((-29, 24, -17), (-38, 24, -17), 1, 1, '7a5a42').bloc((-39, 14, -18), (-31, 22, -16), 'b08850').tige((-37, 16, -19), (-33, 20, -19), 1, 1, '40404e')
    return m, 100, 80


def chapelle():
    m = Sculpt(graine=72); z = 15; m.part('t').bloc((-19, 0, -z), (19, 5, z), '7a8092').bloc((-18, 4, -z + 1), (18, 27, z - 1), 'dcd8e4')
    for x in (-19, 19):
        m.tige((x, 0, -z), (x, 27, -z), 2.4, 2.2, 'b8b4c8')
    porte(m, 0, -z, 6, 14, '8a3040'); toit(m, -18, 18, 27, z, 15, '4a5c9c', '3a4880')
    m.bloc((-8, 27, -13), (8, 52, 3), 'dcd8e4').boule((0, 44, -13.4), (4.6, 6, 1.4), 'ffd860', True)
    for i in range(7):
        k = i / 6; m.tige((-9.5 * (1 - k), 52 + k * 20, -13 + 8 * k), (9.5 * (1 - k), 52 + k * 20, -13 + 8 * k), 2.4, 2.4, '4a5c9c' if i % 2 else '3a4880')
    m.boule((0, 76, -5), 3, 'ffe08a', True)
    for i in range(8):
        a = i * PI / 4; m.tige((3.6 * np.cos(a), 76 + 3.6 * np.sin(a), -5), (7 * np.cos(a), 76 + 7 * np.sin(a), -5), .9, .3, 'ffd060', True)
    for x in (-13, 13):
        m.boule((x, 17, -z + .6), (2.8, 5, 1.2), '80d0ff', True)
    return m, 62, 92


def college():
    m = Sculpt(graine=73); m.part('t'); fut(m, 1, 42, 17, 15, '8a86a8', '9a96b8')
    for y in (3, 20, 38):
        rond(m, y, 16.6, 2.0, '6c6890')
    porte(m, 0, -16.4, 5.4, 14, '4a3672')
    for x, y in ((-9, 25), (9, 25)):
        m.boule((x, y + 3, -12.6), (2.8, 5, 2), 'b090ff', True)
    m.boule((0, 28, -15.6), (3, 5.4, 1.6), 'b090ff', True)
    for i in range(9):
        k = i / 8; rond(m, 43 + 28 * k, 19 * (1 - k) ** 1.2 + .2, 2.4, '503a88' if i % 2 else '6c4cb0')
    m.boule((0, 74, 0), 3.4, 'c0a0ff', True)
    for i in range(5):  # livres et runes qui flottent
        a = i * 1.257; m.bloc((24 * np.cos(a) - 2.6, 44 + 6 * np.sin(i * 2), 14 * np.sin(a) - 1), (24 * np.cos(a) + 2.6, 48 + 6 * np.sin(i * 2), 14 * np.sin(a) + 1), ('c04858', '4a78c0', 'd8a848', '58a060', 'a060d0')[i])
    return m, 70, 92


def atelier():
    m, w, h = maison(74, 24, 27, 14, 'b8a488', '2c8c88', '207070', 1, False)()
    m.boule((2, 52, -4), (9, 9, 9), '70f0ff', True).ligne([(-9, 45, -4), (0, 42, -13), (11, 45, -4)], 2, 2, 'd29a3c')
    for i in range(12):
        a, b = i / 12 * 2 * PI, (i + 1) / 12 * 2 * PI; m.tige((2 + 13 * np.cos(a), 52 + 5 * np.sin(a), -4 + 12 * np.sin(a)), (2 + 13 * np.cos(b), 52 + 5 * np.sin(b), -4 + 12 * np.sin(b)), 1.1, 1.1, 'f4cc62')
    return m, 80, 78


def serre():
    m = Sculpt(graine=75); m.part('t').bloc((-24, 0, -13), (24, 7, 13), '7a5a42')
    m.boule((0, 10, 0), (22, 22, 12), '58b088')
    for i in range(7):
        a = -PI * .5 + i / 6 * PI; m.ligne([(22.6 * np.sin(a), 8, -12.6 * np.cos(a)), (17 * np.sin(a), 24, -9.4 * np.cos(a)), (0, 33, 0)], 1.1, 1.1, 'e0e8e0')
    for y, r in ((9, 23), (20, 19.6)):
        m.ligne([(r * np.sin(a), y, -r * .55 * np.cos(a)) for a in np.linspace(-1.57, 1.57, 9)], 1.1, 1.1, 'e0e8e0')
    porte(m, 0, -13.6, 5, 13, '5c8c50')
    rg = rnd(75)
    for i in range(16):
        x = rg.uniform(-26, 26); m.boule((x, rg.uniform(2, 6), -15), (3.6, 3, 3), '3f8a4a').boule((x + 1, rg.uniform(6, 9), -16.4), 1.6, ('ff8ac0', 'ffe070', 'a0fff0', 'ffa050')[i % 4], i % 4 == 2)
    return m, 74, 46


def tour():
    m = Sculpt(graine=76); m.part('t'); fut(m, 1, 60, 13, 10, '5c5878', '6a6688')
    for y in (2, 16, 30, 44):
        rond(m, y, 13 - y * .06, 1.8, '48446a')
    porte(m, 0, -12.6, 5, 12, '3a2a5a'); rond(m, 61, 12, 2.4, '7a76a0'); rond(m, 65, 12, 2.0, '6c6890'); m.boule((0, 65, 0), (11, 2, 11), '48446a')
    m.tige((-7, 65, 0), (-7, 74, 0), 1.2, 1.2, '6c6890')
    P = [(9, 97), (0, 97), (-7, 92), (-10, 84), (-7, 76), (0, 71), (9, 71)]
    for i in range(6):
        m.tige((*P[i], 0), (*P[i + 1], 0), .6 + 3.4 * (1 - abs(i - 3) / 3), .6 + 3.4 * (1 - abs(i - 2) / 3), 'ffe9a0', True)
    for y in (22, 36, 50):
        m.boule((0, y, -11.4 + y * .04), (2, 4, 1.4), 'ffd070', True)
    return m, 46, 112


def chantier():
    m = Sculpt(graine=77); m.part('t')
    for x in (-20, 0, 20):
        for z in (-9, 9):
            m.tige((x, 0, z), (x, 30, z), 1.3, 1.3, 'a8845c')
    for y in (13, 27):
        m.tige((-23, y, -9), (23, y, -9), 1.1, 1.1, 'c8a070').tige((-23, y, 9), (23, y, 9), 1.1, 1.1, 'a8845c')
        for i in range(6):
            m.bloc((-22 + i * 7.4, y + 1, -9), (-15.6 + i * 7.4, y + 2.2, 9), 'b8946a' if i % 2 else 'a8845c')
    m.tige((-20, 0, -10), (0, 27, -10), .9, .9, '8a6a48').tige((8, 0, -14), (12, 28, -10), 1, 1, '8a6a48').tige((14, 0, -14), (18, 28, -10), 1, 1, '8a6a48')
    for i in range(6):
        m.tige((8.6 + i * .7, 4 + i * 4.4, -13.6 + i * .6), (14.6 + i * .7, 4 + i * 4.4, -13.6 + i * .6), .8, .8, 'c8a070')
    m.bloc((-18, 0, -16), (-6, 5, -11), '8a8c9c').bloc((-15, 5, -15), (-7, 9, -11), '7a8092').boule((26, 3, -12), (6, 4, 5), 'b8946a')
    return m, 66, 46


def puits():
    m = Sculpt(graine=78); m.part('t')
    for j in range(2):
        for i in range(12):
            a = i / 12 * 2 * PI + j * .26; m.boule((11 * np.cos(a), 3 + j * 5, 9 * np.sin(a)), (3.6, 3, 3), ('7a8092', '6c7286', '858ba0')[(i + j) % 3])
    m.boule((0, 9, 0), (8.6, 1, 6.6), '3fd6d0', True)
    for x in (-10, 10):
        m.tige((x, 6, 0), (x, 28, 0), 1.5, 1.5, '7a5a42')
    m.tige((-10, 24, 0), (10, 24, 0), 1.6, 1.6, '5a3f33').tige((2, 24, 0), (2, 15, 0), .5, .5, 'c8a070').tige((2, 14, 0), (2, 11, 0), 2.6, 2.2, '8a6a48'); toit(m, -10, 10, 28, 9, 8, 'a04838', '883a30', 3)
    return m, 40, 46


def etal(c1, c2):
    def f():
        m = Sculpt(graine=79); m.part('t').bloc((-17, 0, -7), (17, 10, 5), '8a6a48')
        for x in (-17, 17):
            m.tige((x, 0, -8), (x, 27, -8), 1.2, 1.2, '7a5a42').tige((x, 0, 6), (x, 31, 6), 1.2, 1.2, '7a5a42')
        for i in range(8):
            m.tige((-17.5 + i * 5, 26, -11), (-17.5 + i * 5, 33, 7), 2.7, 2.7, c1 if i % 2 else c2)
        rg = rnd(79)
        for i in range(14):
            m.boule((-14 + (i % 7) * 4.6, 12 + rg.uniform(0, 1), -5 + (i // 7) * 5), rg.uniform(1.8, 2.6), ('e04838', 'f0b03c', '78b84c', 'a060c0', 'f0e0b0')[i % 5])
        return m, 52, 44
    return f


def mannequin():
    m = Sculpt(graine=80); m.part('t').tige((0, 0, 0), (0, 30, 0), 1.8, 1.8, '7a5a42').tige((-12, 21, 0), (12, 21, 0), 1.6, 1.6, '7a5a42').boule((0, 19, 0), (7, 8, 5), 'd8bc84').boule((0, 31, 0), 5, 'e4cc98').tige((-7, 20, -1), (7, 16, -4.4), 1, 1, 'a04838').boule((0, 0, 0), (7, 2, 6), '6c4a30')
    m.tige((-2.6, 32.6, -4.6), (-1, 30.6, -4.8), .6, .6, '3c241a').tige((-1, 32.6, -4.6), (-2.6, 30.6, -4.8), .6, .6, '3c241a').tige((1, 32.6, -4.6), (2.6, 30.6, -4.8), .6, .6, '3c241a').tige((2.6, 32.6, -4.6), (1, 30.6, -4.8), .6, .6, '3c241a')
    return m, 34, 42


def panneau():
    m = Sculpt(graine=81); m.part('t').tige((0, 0, 0), (0, 21, 0), 1.6, 1.5, '5a3f33').bloc((-11, 12, -2.4), (11, 22, -.6), 'a8845c')
    for y in (15, 18.6):
        m.tige((-8, y, -3), (7, y, -3), .6, .6, '4a2c1e')
    return m, 30, 28


def lampadaire():
    m = Sculpt(graine=82); m.part('t').tige((0, 0, 0), (0, 31, 0), 1.8, 1.4, '3c3a50').boule((0, 1, 0), (4, 2, 4), '3c3a50').boule((0, 36, 0), (4.6, 5.2, 4.6), 'ffd880', True).tige((0, 40.6, 0), (0, 43, 0), 4.4, 1, '3c3a50').tige((0, 31, 0), (0, 32, 0), 3.4, 3.8, '3c3a50')
    return m, 24, 50


def tuyau():
    m = Sculpt(graine=83); m.part('t'); fut(m, 1, 14, 9, 9, '3ca048', '3ca048', 2.2); fut(m, 15, 20, 11.6, 11.6, '54c460', '54c460', 2.2); m.boule((0, 20.6, 0), (9, 1.4, 9), '102818')
    m.bloc((-8, 5, -11), (8, 12, -9.6), 'e4cc98').tige((-5, 9.4, -11.6), (5, 9.4, -11.6), .7, .7, 'a03028').tige((-5, 7, -11.6), (3, 7, -11.6), .7, .7, 'a03028')
    return m, 36, 34


def feu_epee():
    m = Sculpt(graine=84); m.part('t')
    for i in range(8):
        a = i / 8 * 2 * PI; m.boule((10 * np.cos(a), 1.6, 8 * np.sin(a)), (3, 2.4, 2.6), '6a7080')
    m.boule((0, 2, 0), (8, 2.4, 6), '3c343c').boule((0, 3, 0), (5, 1.6, 4), 'ff7a24', True)
    for x, h in ((-3, 9), (0, 13), (3, 8)):
        m.tige((x, 3, 0), (x * .4, 3 + h, 0), 2.8, .3, 'ff9a3a', True).tige((x * .6, 3, -1.6), (x * .3, 3 + h * .6, -1.6), 1.6, .3, 'ffe898', True)
    m.tige((1, 3, 1), (4, 28, 2), 1.4, 1.2, '8890a8').tige((-1.4, 23.6, 2), (8.6, 22.4, 2), 1, 1, '5a5a70').tige((4, 28, 2), (4.6, 33, 2), 1.1, 1.1, '5a3f33').boule((4.8, 34, 2), 1.7, '5a5a70')
    return m, 34, 42


def barriere():
    m = Sculpt(graine=85); m.part('t')
    for x in (-14, 0, 14):
        m.tige((x, 0, 0), (x, 12, 0), 1.7, 1.5, '7a5a42')
    for y in (5, 9.4):
        m.tige((-17, y, -1), (17, y + .6, -1), 1.1, 1.1, 'a8845c')
    return m, 42, 18


def tonneaux():
    m = Sculpt(graine=86); m.part('t')
    for x, z, h in ((-7, 1, 0), (6, 2, 0), (0, -6, 0)):
        m.boule((x, 7, z), (5.6, 8, 5.6), '8a5c38')
        for y in (3.4, 10.6):
            m.tige((x, y, z), (x, y + .9, z), 5.5, 5.5, '4a4a5a')
    m.bloc((9, 0, -10), (19, 9, -2), 'a8845c').tige((9.6, .8, -10.6), (18.4, 8.4, -10.6), .8, .8, '7a5a42')
    return m, 46, 24


def fleurs():
    m = Sculpt(graine=87); rg = rnd(87); m.part('t')
    for i in range(18):
        x, z = rg.uniform(-13, 13), rg.uniform(-7, 7); h = rg.uniform(3, 7); m.tige((x, 0, z), (x, h, z), .6, .5, '3f8a4a').boule((x, h, z), 1.7, ('ff8ac0', 'ffe070', '9ac8ff', 'ffffff', 'ff8a5a')[i % 5]).boule((x, h + .5, z - 1.2), .7, 'ffe070')
    return m, 40, 14


def borne():
    """Borne d'arcade : le clin d'œil au monde d'avant."""
    m = Sculpt(graine=88); m.part('t').bloc((-7, 0, -5), (7, 26, 5), '4a3672').bloc((-7.6, 26, -6), (7.6, 31, 4), 'c848d0', True).bloc((-5.4, 14, -6.4), (5.4, 23, -5), '70f0ff', True).bloc((-6.6, 9.6, -9), (6.6, 11.6, -4), '6c4cb0').boule((-3, 12.6, -7.4), 1.3, 'ff4a5a').boule((1.4, 12.2, -7.4), 1, 'ffe070', True).boule((4, 12.2, -7.4), 1, '70ff90', True)
    return m, 26, 38


def epitaphe():
    m = Sculpt(graine=89); m.part('t').bloc((-7, 0, -2.6), (7, 14, 2.6), '7a8092').boule((0, 14, 0), (7, 5, 2.8), '7a8092').tige((-4, 11, -3.2), (4, 11, -3.2), .6, .6, '4a5060').tige((-4, 8, -3.2), (3, 8, -3.2), .6, .6, '4a5060').boule((0, 0, -4), (8, 1.8, 5), '5a4e4a').boule((5, 2, -4), 1.7, 'ff8ac0').boule((3, 1.6, -5), 1.5, 'ffffff')
    return m, 26, 24


NEUFS = {
    'erable_0': arbre(41, 34, 25, ['8a4a1c', 'b86a20', 'd89030']), 'erable_1': arbre(42, 42, 28, ['9c3c1c', 'c05420', 'e0782c'], 'ffe08a'), 'erable_2': arbre(44, 28, 21, ['a87820', 'c89a30', 'e8c04c']),
    'ble': touffe(45, 24, 15, ['c89a30', 'e0b848', 'a87820'], 'f0d070'), 'menhir_0': menhir(46, 30), 'menhir_1': menhir(47, 20), 'tente_0': tente('a04030', 'c8a070'), 'tente_1': tente('6c4c8c', 'b89868'), 'totem': totem, 'palissade': palissade, 'brasero': brasero(), 'roche_0': rocher(48, 1.05), 'buisson_a': buisson(49, ['b87020', 'd89030'], 'fff0a0'),
    'saule_0': saule(51, 44, 25, ['24544c', '2f6a5c', '1c443c'], '70f0e0'), 'saule_1': saule(52, 36, 21, ['2c5c4c', '3c7a60', '244c40'], 'c0ff90'), 'mort_0': mort(53, 44), 'mort_1': mort(54, 34), 'roseaux': touffe(55, 20, 22, ['3c6a54', '4c8468', '2c5448'], '7a5038'), 'nenuphar': nenuphar, 'lanterne_m': lanterne_m(), 'idole': idole, 'champi_m': decor.lumignon(58, '58e8a0', 'e0ffd0'), 'buisson_m': buisson(59, ['244c44', '2f6a5c'], '70f0e0'),
    'horloge': horloge, 'colonne_0': colonne(64, 38), 'colonne_1': colonne(65, 22), 'colonne_2': colonne(66, 56, False), 'sablier': sablier, 'cristal_g': cristal_g('7a5cf0', 'c0a0ff', 'f0e4ff'), 'cristal_c': cristal_g('2c9cd0', '80e8ff', 'e8ffff'),
    'maison_0': maison(91, 25, 28, 18, 'e4d4b4', 'b05a3c', '984a34'), 'maison_1': maison(92, 21, 32, 16, 'c8bca8', '4c8050', '3c6a44', 1), 'maison_2': maison(93, 28, 27, 17, 'd8c0a0', '8a5088', '743f74'),
    'forge': forge, 'chapelle': chapelle, 'college': college, 'atelier': atelier, 'serre': serre, 'tour': tour, 'chantier': chantier, 'puits': puits, 'etal_0': etal('d04838', 'f4ecd8'), 'etal_1': etal('4870c0', 'f4ecd8'), 'mannequin': mannequin, 'panneau': panneau, 'lampadaire': lampadaire, 'tuyau': tuyau, 'feu_epee': feu_epee, 'barriere': barriere, 'tonneaux': tonneaux, 'fleurs': fleurs, 'borne': borne, 'epitaphe': epitaphe,
}


# ---------------------------------------------------------------- sols

def _pose(img, m, col, k=1.0):
    img[m] = img[m] * (1 - k) + np.array(hexa(col)) * k


def dessin_cadran(img, m, xx, yy, d, rg):
    """Cœur de l'Écho : dalles violettes et immense cadran d'horloge gravé."""
    x, y = xx - W / 2, (yy - H / 2) / .62
    r = np.hypot(x, y); a = np.arctan2(y, x)
    # dalles en anneaux
    an = np.floor(r / 26).astype(int); n = np.maximum(6, an * 6); sec = np.floor((a + PI) / (2 * PI) * n + (an % 2) * .5).astype(int)
    h = np.sin(an * 91.7 + sec * 37.3) * 43758.5; h = h - np.floor(h); img = img * (.82 + .34 * h[..., None])
    joint = ((r % 26) < 1.6) | (np.abs(((a + PI) / (2 * PI) * n + (an % 2) * .5) % 1 - .5) > .5 - 1.0 / np.maximum(8, r / n * 6.283))
    img[joint] *= .52
    for R, e in ((108, 2.0), (196, 1.6), (232, 3.2), (246, 1.2)):
        q = np.abs(r - R) < e; _pose(img, q & (((a * 14 + R).astype(int) % 9) > 0), 'b08cf0', .85)
    for i in range(60):
        t = i / 60 * 2 * PI; u = np.abs(x * np.sin(t) - y * np.cos(t)); v = x * np.cos(t) + y * np.sin(t); g = i % 5 == 0
        q = (u < (3.0 if g else 1.0)) & (v > (204 if g else 218)) & (v < 230); _pose(img, q, 'f0d070' if g else '9070d0', .9)
    for t, L, e in ((-2.2, 92, 3.4), (.35, 176, 2.2)):
        u = np.abs(x * np.sin(t) - y * np.cos(t)); v = x * np.cos(t) + y * np.sin(t); _pose(img, (u < e * (1 - v / L * .6)) & (v > -18) & (v < L), '70e0f0', .8)
    return img


def dessin_place(img, m, xx, yy, d, rg):
    """Havre-Aube : la terre des chemins est pavée."""
    p = 11; yy2 = yy / .8; ly = np.floor(yy2 / p).astype(int); lx = np.floor((xx + (ly % 2) * p * .5) / p).astype(int)
    h = np.sin(lx * 127.1 + ly * 311.7) * 43758.5; h = h - np.floor(h); fx = ((xx + (ly % 2) * p * .5) / p) % 1; fy = (yy2 / p) % 1
    pav = np.array([hexa(c) for c in ('7c7484', '8c8492', '9c94a0', 'aaa2ac')])[(h * 3.99).astype(int)]
    pav = pav * np.where((fy < .16) | (fx < .1), 1.12, 1.0)[..., None]; pav = pav * np.where((fy > .86) | (fx > .9), .56, 1.0)[..., None]
    img[m] = pav[m]
    r = np.hypot(xx - W / 2, (yy - H / 2 - 6) / .66); an = (r > 58) & (r < 66) & m; img[an] = img[an] * .6 + np.array(hexa('d8b860')) * .4
    return img


def lueur_cadran(l):
    return l


THEMES = {
    4: dict(herbe=['3a2a24', '5c3c22', '80581f'[:6], 'a07428', 'bc9038', 'd4ac4c'], terre=['34222a', '4c3430', '684838', '866044', 'a47c58'], touffes=[['3a2a24', '80581f', 'a07428'], ['5c3c22', 'd4ac4c', 'f0d070']], fleurs=[['fff0c0', 'e0783c'], ['ffd0a0', 'c84c30'], ['ffffff', 'e0c050']], cailloux=['34222a', '8a7468', 'b09a88'], nuit='1c1018', eau=.004),
    6: dict(boss=True), 7: dict(herbe=['101e2e', '16303c', '1e4246', '285650', '346c5c', '44806a'], terre=['0c1826', '102434', '163244', '1e4456', '2a5868'], touffes=[['101e2e', '1e4246', '285650'], ['16303c', '44806a', '68a888']], fleurs=[['e0c0ff', '9050d0'], ['c0fff0', '40c8b0'], ['f0ffb0', '88b040']], cailloux=['0c1826', '3c5c6c', '6c8c98'], nuit='081018', eau=.14),
    10: dict(herbe=['1c3c34', '28543c', '347044', '448a4c', '58a456', '74ba62'], terre=['4c4450', '5c5460', '6c6470', '7c7480', '8c8490'], entier=True, dessin=dessin_place, eau=.006, nuit='101828', touffes=[['1c3c34', '347044', '448a4c'], ['28543c', '74ba62', 'a0d878']], fleurs=[['ffd0e8', 'ff80b8'], ['fff0a0', 'f0b040'], ['d0e8ff', '70a8f0']],
             trace=lambda xx, yy, dx, dy, ch: np.maximum.reduce([.72 - np.hypot(dx * 1.15, dy * 1.05), .17 - np.abs(dx + (ch - .5) * .25), .16 - np.abs(dy - .1 + (ch - .5) * .3)])),
    11: dict(herbe=['0c0a1c', '141030', '1e1844', '2a2258', '382e70', '4a3e8a'], terre=['1c1638', '282050', '362c68', '463a80', '584a98'], boss=True, dalles=True, dessin=dessin_cadran, eau=.0, nuit='06040e', touffes=[['141030', '1e1844', '2a2258'], ['1e1844', '382e70', '4a3e8a']], fleurs=[['c0a0ff', '7050d0']] * 3, cailloux=['141030', '463a80', '6c5cb0'], trace=lambda xx, yy, dx, dy, ch: 1.4 - np.hypot(dx, dy)),
}
THEMES[4]['herbe'][2] = '805824'
THEMES[5] = THEMES[4]; THEMES[6] = dict(THEMES[4], boss=True); THEMES[8] = THEMES[7]; THEMES[9] = dict(THEMES[7], boss=True, eau=.22)


def sol(i):
    D = sys.argv[1]; T = THEMES[i]
    hd_decor.sol_hd(i, T, D); ambiance.D = D
    a = np.array(Image.open(f'{D}/sol_{i}_hd.png').convert('RGB'))[::2, ::2].astype(float)
    ambiance.sol_eau(i, a, ambiance.flou(np.array(Image.open(f'{D}/sol_{i}_masque.png'))[..., 0] / 255., 6), T.get('eau', .016)); os.remove(f'{D}/sol_{i}_masque.png')
    return i


def une(n):
    return sol(int(n[4:])) if n.startswith('sol_') else hd_decor.rend(n, sys.argv[1])


decor.DECOR = NEUFS
if __name__ == '__main__':
    noms = sys.argv[2].split(',') if len(sys.argv) > 2 else list(NEUFS) + [f'sol_{i}' for i in THEMES]
    with ProcessPoolExecutor(4) as ex:
        R = [r for r in ex.map(une, noms) if not isinstance(r, int)]
    f = f'{sys.argv[1]}/zones_hd.json'; meta = json.load(open(f)) if os.path.exists(f) else {}
    meta.update(dict(R)); json.dump(meta, open(f, 'w'), separators=(',', ':')); print(len(R), 'décors')
