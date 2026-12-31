"""Bêtes des autres régions, en haute définition : loup, crapaud, vipère, tête et cou de l'Hydre, poule, lapin de lumière.
Usage : python3 hd_betes.py <dossier> [apercu]"""
import json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from hd import range_image, Scene, Rep, coude, hx, atlas, rot
import hd_creatures as HC

S = lambda a: float(np.sin(a))
C = lambda a: float(np.cos(a))
V = lambda *a: np.array(a, float)
LU = {'lum': True}
MATS = {
    'poil': (hx('3a2418 6c4424 a8702c d8a048 f8dc8c'), {}), 'dos': (hx('241620 40283c 644040 8c5c4c b88468'), {}), 'ventre': (hx('8c6c50 b89870 dcc49c f4e8cc ffffff'), {}), 'griffe': (hx('5a4a48 94846e cabc9c ece2c4 fffcec'), {}), 'truffe': (hx('0c0814 1a1222 2e2236 4a3a54 6e5c7c'), {}),
    'esprit': (hx('1c5c40 34a068 70e898 c0ffc8 ffffff'), LU), 'frac': (hx('7a1090 c828e0 f470ff ffc0ff ffffff'), LU), 'cyan': (hx('0e6e86 1fa8b8 4fe0e0 a4fff2 f0ffff'), LU), 'langue': (hx('7a2040 b03858 e06078 ff98a0 ffd0d0'), {}),
    'peau': (hx('14342c 1f5444 34805c 58ac74 a0dc98'), {}), 'pustule': (hx('8c7a1c c0b030 e8e050 fff890 ffffff'), LU), 'clair': (hx('5c7450 8ca870 bcd498 e4f4c4 ffffff'), {}),
    'ecaille': (hx('0c2438 143c58 1f6080 3890ac 7cd0d8'), {}), 'ecaille2': (hx('102c38 1c5058 2f8078 58b89c a8ecc8'), {}), 'creme': (hx('4c6c70 7ca09c b0d0c0 dcf0dc ffffff'), {}), 'nageoire': (hx('401c54 703484 a858b8 d890dc f8d0f4'), {}), 'gueule': (hx('2c0c20 5c1c38 943450 c85c6c f49c98'), {}),
    'plume': (hx('8c7c90 bcb0c0 e4dce4 fbf6f4 ffffff'), {}), 'crete': (hx('6c1420 a82030 e03c40 ff7468 ffb8a8'), {}), 'bec': (hx('8c4c10 c87c18 f4ac30 ffd468 fff4b8'), {}), 'plume_o': (hx('8a5418 c8872c f0b84a fcdc80 fff6c8'), {}), 'cape': (hx('3f0f26 74162e ab2438 d8424a f5806a'), {}),
}
OE = {'L': (24, 10, 34), 'r': (255, 80, 214), 'W': (255, 255, 255), 'c': (90, 240, 240), 'y': (255, 214, 60), 'k': (20, 8, 24), 'g': (190, 255, 200)}


def loup(p, esprit=False):
    s = Scene(MATS); po, do, ve = ('esprit',) * 3 if esprit else ('poil', 'dos', 'ventre')
    b = Rep(rot(*p.get('r', (0, 0, 0))), (0, p.get('y', 0), 0)); P = b
    ph = p.get('ph', 0)
    cor = b.sous((0, 21, 0), *p.get('c', (0, 0, 0)))
    s.groupe().boule(cor((0, 0, -9)), (8.4, 9.4, 10), po, cor.R).boule(cor((0, -1, 5)), (6.8, 7.4, 11), po, cor.R).boule(cor((0, 0, 13)), (7.4, 8, 7.6), po, cor.R)
    s.groupe().boule(cor((0, -5.4, -7)), (5.4, 5, 9), ve, cor.R)
    for i in range(7):  # crinière et échine
        z = -15 + i * 4.6; h = 6.5 - i * .5
        s.groupe().cone(cor((0, 7.4 - i * .25, z)), cor((0, 11 + h * .5 - i * .5, z + 5)), 3.6 - i * .22, .5, do)
        for c in (1, -1):
            if i < 4: s.groupe().cone(cor((c * 5, 5, z)), cor((c * 8.2, 6.5, z + 6)), 3.0, .5, do)
    for (x, z, k) in ((4.8, -11, 0), (-4.8, -11, 1), (4.8, 12, 2), (-4.8, 12, 3)):
        f = p.get('pattes', [(0, 0)] * 4)[k]; a = cor((x, -3, z)); t = b((x * 1.05, 2.4 + f[1], z + f[0]))
        ge, t = coude(a, t, 9.4, 9.4, b.d((0, 0, 1 if z > 0 else .6)))
        s.groupe().cone(a, ge, 4.4 if z > 0 else 3.8, 2.7, po); s.groupe().cone(ge, t, 2.6, 2.1, po).cone(t, t + b.d((0, -.6, -3.4)), 2.5, 1.9, po)
        for u in (-1.2, 1.2):
            s.groupe().cone(t + b.d((u, -.8, -4.4)), t + b.d((u, -1.4, -6.6)), .8, .2, 'griffe')
    q = [cor((0, 3, 18))] + [cor((S(ph + i) * i * .8, 3 + 1.4 * i - p.get('queue', 0) * i, 18 + i * 5)) for i in range(1, 5)]
    s.groupe().ligne(q, 3.2, 5.0, do).cone(q[-1], cor((S(ph + 4) * 4, 9 - 5 * p.get('queue', 0), 45)), 5, .4, po)
    t = cor.sous((0, 7, -17), *p.get('t', (0, 0, 0)))
    s.groupe().cone(cor((0, 2, -13)), t((0, 1, -1)), 7.4, 6.4, po)
    s.groupe().boule(t((0, 2.4, -3)), (7.6, 6.8, 7), po, t.R)
    s.groupe().cone(t((0, .6, -8)), t((0, -.6, -15.5)), 4.4, 2.6, po).boule(t((0, .8, -17)), 1.7, 'truffe')
    m = p.get('m', 0); s.groupe().cone(t((0, -2.6, -6)), t((0, -3.4 - m * 4, -13)), 3.0, 1.8, ve)
    for c in (1, -1):
        s.groupe().cone(t((c * 5, 6.6, -1)), t((c * 7.4, 15.5, 1)), 3.2, .4, do)
        s.groupe().cone(t((c * 1.8, -1.6, -14)), t((c * 1.8, -4.4, -14.4)), .8, .2, 'griffe')
        s.tampon(t((c * 4.2, 3.4, -8.6)), t.d((c * .5, .1, -1)), ['LL.', 'LrW', '.rr'] if c < 0 else ['.LL', 'WrL', 'rr.'], dict(OE, r=(255, 80, 214) if not esprit else (255, 255, 255)), 4)
        if not esprit:
            s.groupe().ligne([cor((c * 8.2, 3, -13)), cor((c * 8.6, -1, -8)), cor((c * 7.2, 2, -2)), cor((c * 7.0, -2, 4))], .9, .7, 'frac')
    return s


def poses_loup():
    m = []
    for i in range(6):
        t = i / 6 * 2 * np.pi; f = lambda d: (9 * S(t + d), 5 * max(0, C(t + d)))
        m.append(dict(y=2.5 * abs(S(t)), c=(5 * S(t), 0, 0), pattes=[f(0), f(.7), f(np.pi), f(np.pi + .7)], ph=t, queue=.3, t=(-3 * S(t), 0, 0)))
    ch = [dict(c=(-9, 0, 0), y=-3, pattes=[(-3, 0), (-3, 0), (3, 0), (3, 0)], t=(12, 0, 0), queue=1.2, m=.6), dict(c=(-13, 0, 0), y=-4.5, pattes=[(-4, 0), (-4, 0), (4, 0), (4, 0)], t=(16, 0, 0), queue=1.4, m=1)]
    return {'marche': m, 'charge': ch, 'bond': [dict(c=(9, 0, 0), y=7, pattes=[(-12, 9), (-12, 7), (11, 5), (11, 3)], m=1.3, queue=.2)]}


def crapaud(p):
    s = Scene(MATS); q = p.get('sq', 1.0); l = 1 + (1 - q) * .6; b = Rep(rot(*p.get('r', (0, 0, 0))), (0, p.get('y', 0), 0)); P = lambda v: b((v[0] * l, v[1] * q, v[2] * l)); g = p.get('gorge', 0)
    s.groupe().boule(P((0, 13, 2)), (16.5 * l, 12 * q, 16 * l), 'peau', b.R).boule(P((0, 11, -8)), (14.5 * l, 9 * q, 9.5 * l), 'peau', b.R)
    s.groupe().boule(P((0, 8, -8.5)), (12.4 * l + g * 2, 7.4 * q + g * 1.5, 9.6 * l + g * 3), 'clair', b.R)
    s.groupe().ligne([P((-12.6, 11.4, -11)), P((-6, 9.6, -17)), P((0, 9.4, -18.4)), P((6, 9.6, -17)), P((12.6, 11.4, -11))], 1.0, 1.0, 'truffe')
    if p.get('langue'):
        s.groupe().cone(P((0, 9, -17)), P((0, 7, -34)), 2.6, 2.2, 'langue').boule(P((0, 7, -36)), 3.4, 'langue')
    e = p.get('ext', 0)
    for c in (1, -1):
        s.groupe().boule(P((c * 8.4, 22.6, -7)), 5.4, 'peau').boule(P((c * 8.8, 23, -10.4)), 3.6, 'pustule')
        s.tampon(P((c * 9, 23, -13.6)), b.d((c * .35, .1, -1)), ['kkk', 'kkk'], OE, 4)
        a = P((c * 14, 8, 8)); s.groupe().cone(a, P((c * (19 + e * 2), 9, 3 + e * 12)), 6.4, 4.4, 'peau').cone(P((c * (19 + e * 2), 9, 3 + e * 12)), P((c * 18, 2.4, 8 + e * 16)), 3.8, 2.6, 'peau').cone(P((c * 18, 2.4, 8 + e * 16)), P((c * 21, 1.8, -1 + e * 16)), 2.8, 2.0, 'peau')
        a = P((c * 12.4, 8, -9)); s.groupe().cone(a, P((c * 16, 3, -12 - e * 5)), 4.2, 2.6, 'peau').cone(P((c * 16, 2.6, -12 - e * 5)), P((c * 17.6, 1.8, -17 - e * 5)), 2.6, 1.6, 'peau')
    for x, y, z, r in ((0, 24.5, 4, 2.6), (6, 23, 8, 2.2), (-7, 22.6, 7, 2.6), (11, 19, 6, 2.0), (-12, 18, 4, 2.2), (2, 23, 12, 2.0), (-3, 20.6, 15, 2.2), (8, 18, 14, 2.4)):
        s.groupe().boule(P((x, y, z)), r, 'pustule')
    return s


def poses_crapaud():
    return {'marche': [dict(sq=a, y=y, ext=e, gorge=g) for a, y, e, g in ((1, 0, 0, 0), (.9, 0, 0, .6), (.78, 0, 0, 0), (1.06, 7, .8, 0), (1.06, 11, 1, 0), (.84, 0, .2, 0))], 'charge': [dict(sq=.8, gorge=1), dict(sq=.7, gorge=2)], 'bond': [dict(sq=1.1, y=6, ext=1), dict(sq=.95, langue=1, gorge=.4)]}


def vipere(p):
    s = Scene(MATS); ph = p.get('ph', 0); e = p.get('e', 0); a = p.get('amp', 1.0); L = []
    for i in range(22):  # corps en vagues, puis cou dressé
        k = i / 21; z = -2 + k * 40 * (1 - e * .1); L.append(V(S(ph + k * 9) * 9.5 * a * min(1, k * 3), 4.2 - k * 1.2, z))
    h = 20 * (1 - e * .75); cou = [V(0, 4.2, -2), V(S(ph) * 1.2, h * .5, -5 - e * 7), V(0, h, -7 - e * 18)]
    s.groupe().ligne(L, 5.4, 1.0, 'ecaille2'); s.groupe().ligne(cou, 5.4, 4.6, 'ecaille2'); s.groupe().ligne([c + V(0, -.6, -2.6) for c in cou], 3.6, 3.2, 'creme')
    for i in range(1, 20, 2):
        s.groupe().boule(L[i] + V(0, 4.2 - i * .17, 0), (3.4 - i * .1, 1.6, 2.6), 'nageoire')
    b = Rep(rot(p.get('tx', 0) - e * 8, 0, 0), cou[-1])
    for c in (1, -1):  # capuchon
        s.groupe().boule(b((c * 6.2, -5, 1.4)), (5.2, 8.4, 2.2), 'ecaille2', b.sous(rz=-c * 14).R).boule(b((c * 6.4, -5, -.4)), (3.4, 6, 1.6), 'nageoire', b.sous(rz=-c * 14).R)
    m = p.get('m', 0)
    s.groupe().boule(b((0, 2.4, -3)), (6, 4.4, 7.4), 'ecaille2', b.R).cone(b((0, 1.8, -8)), b((0, 1.2, -12.5)), 3.8, 2.4, 'ecaille2')
    s.groupe().cone(b((0, -.8, -5)), b((0, -1.6 - m * 4, -11.5)), 3.2, 1.8, 'gueule')
    if m:
        for c in (1, -1):
            s.groupe().cone(b((c * 2, .4, -11.6)), b((c * 2, -4.4, -12)), .9, .2, 'griffe')
    else:
        s.groupe().cone(b((0, -.6, -12)), b((0, -1.4, -18)), .5, .3, 'langue')
    for c in (1, -1):
        s.tampon(b((c * 4, 4.4, -7.4)), b.d((c * .55, .1, -1)), ['LLL', 'yLy'], OE, 4)
        s.groupe().ligne([b((c * 3, 6, -5)), b((c * 5, 7.6, 1)), b((c * 5, 8.4, 6))], 1.5, .3, 'nageoire')
    return s


def poses_vipere():
    return {'marche': [dict(ph=i / 6 * 2 * np.pi, tx=3 * S(i)) for i in range(6)], 'charge': [dict(ph=0, e=-.2, amp=1.3), dict(ph=0, e=-.35, amp=1.5, m=.6)], 'bond': [dict(ph=1, e=1, amp=.5, m=1.3)]}


def hydre_tete(p):
    """Tête seule : le cou est dessiné par le jeu, anneau par anneau."""
    s = Scene(MATS); b = Rep(rot(p.get('x', 0), 0, 0), (0, 32, 0)); m = p.get('m', 0)
    s.groupe().boule(b((0, 0, 6)), (13, 12, 13), 'ecaille', b.R).boule(b((0, 2, -4)), (14, 11, 13), 'ecaille', b.R)
    s.groupe().cone(b((0, 1.6, -10)), b((0, -.4, -29)), 10, 7, 'ecaille').boule(b((0, 2.6, -31)), (6, 4, 4), 'ecaille')
    for c in (1, -1):
        s.groupe().boule(b((c * 3, 4.6, -33)), 1.2, 'truffe')
        s.groupe().cone(b((c * 8, 7, -8)), b((c * 6.4, 5.4, -17)), 3.6, 2.2, 'ecaille2')
        s.tampon(b((c * 9, 4.6, -13)), b.d((c * .7, .15, -1)), ['LLLLL', 'LcWcL', '.ccc.'], OE, 6)
        s.groupe().ligne([b((c * 8, 9, 2)), b((c * 13, 17, 8)), b((c * 14, 25, 18))], 3.2, .5, 'griffe')
        for i, (y, l) in enumerate(((6, 17), (0, 20), (-6, 16))):  # nageoires de joue
            s.groupe().cone(b((c * 11, y * .7, 5)), b((c * (11 + l), y * 1.8, 13)), 2.0, .5, 'griffe')
            s.groupe().tri(b((c * 10, 4, 4)), b((c * (10 + l), y * 1.7, 13)), b((c * 10, -6, 6)), 'nageoire')
        for i in range(5):
            s.groupe().cone(b((c * (8 - i * .7), -2.6 - i * .2, -13 - i * 4)), b((c * (8.4 - i * .7), -7.4 - i * .2, -13.4 - i * 4)), 1.5, .2, 'griffe')
    for i in range(6):
        s.groupe().cone(b((0, 11 - i * .4, -8 + i * 4.4)), b((0, 20 - abs(i - 2) * 1.8, -1 + i * 5)), 2.6, .4, 'nageoire')
    j = Rep(b.R @ rot(-m * 26, 0, 0), b((0, -4, -2)))
    s.groupe().boule(j((0, -2, -8)), (9.6, 4.6, 12), 'ecaille2', j.R).cone(j((0, -2, -12)), j((0, -1.6, -26)), 7.4, 4.6, 'ecaille2')
    s.groupe().boule(j((0, 1.4, -13)), (7, 2.4, 12), 'gueule', j.R)
    if m:
        s.groupe().ligne([j((0, 3, -8)), j((0, 5, -20)), j((0, 3.4, -30))], 2.6, 1.0, 'langue')
        s.groupe().boule(j((0, 6, -5)), 4.4, 'cyan')
    for c in (1, -1):
        for i in range(4):
            s.groupe().cone(j((c * (6.8 - i * .6), .6, -14 - i * 4)), j((c * (6.8 - i * .6), 5, -14.4 - i * 4)), 1.3, .2, 'griffe')
    return s


def hydre_cou(p):
    s = Scene(MATS); s.groupe().boule((0, 14, 0), (12.5, 12, 12.5), 'ecaille'); s.groupe().boule((0, 12, -4), (9, 9.4, 9.6), 'creme')
    for c in (-1, 0, 1):
        s.groupe().cone((c * 5, 24, 2), (c * 7, 33 - abs(c) * 3, 6), 2.8, .4, 'nageoire')
    return s


def poule(p, roi=False):
    s = Scene(MATS); b = Rep(rot(*p.get('r', (0, 0, 0))), (0, 7 + p.get('y', 0), 0)); pl = 'plume_o' if roi else 'plume'
    s.groupe().boule(b((0, 6, 1)), (7.6, 7, 9), pl, b.R)
    for c in (1, -1):
        w = p.get('aile', 0); s.groupe().boule(b((c * (7 + w * 3), 6.6 + w * 3, 2)), (2.4 + w * 2, 4.6, 6.4), pl, b.sous(rz=c * (12 + w * 50)).R)
        f = p.get('pas', 0) * c; s.groupe().cone(b((c * 3, 0, 0)), b((c * 3, -5.4 + max(0, f) * 2, -f * 4)), 1.0, .9, 'bec').cone(b((c * 3, -5.8 + max(0, f) * 2, -f * 4)), b((c * 3.4, -6.2 + max(0, f) * 2, -f * 4 - 3)), 1.0, .6, 'bec')
    for i in range(5):
        s.groupe().cone(b(((i - 2) * 1.6, 8, 8)), b(((i - 2) * 3.4, 16 - abs(i - 2) * 1.4, 14)), 2.6, 1.2, pl)
    t = b.sous((0, 14 + p.get('tete', 0), -6 - p.get('pic', 0) * 4), rx=-p.get('pic', 0) * 40)
    s.groupe().cone(b((0, 9, -4)), t((0, 0, 0)), 4.8, 4.0, pl); s.groupe().boule(t((0, 1.6, -.6)), (4.8, 4.8, 4.8), pl)
    s.groupe().cone(t((0, 1, -4.4)), t((0, .2, -8.4)), 1.9, .3, 'bec').boule(t((0, -2.4, -4.4)), (1.4, 2.2, 1.2), 'crete')
    if roi:
        for i in range(7):
            a = i / 7 * 2 * np.pi; s.groupe().cone(t((3.6 * S(a), 5.4, 3.6 * C(a) - .6)), t((4.6 * S(a), 11, 4.6 * C(a) - .6)), 1.3, .3, 'bec').boule(t((4.6 * S(a), 11.4, 4.6 * C(a) - .6)), .9, 'frac')
        for x in (-4, 0, 4):
            s.groupe().ligne([b((x, 11, 4)), b((x * 1.5, 5, 13)), b((x * 1.8, -4, 16))], 2.8, 2.8, 'cape')
    else:
        for i in range(3):
            s.groupe().boule(t((0, 6.2 - i * .3, -2.4 + i * 2.4)), (1.1, 2.4, 1.7), 'crete')
    for c in (1, -1):
        s.tampon(t((c * 3, 2.6, -4)), t.d((c * .8, 0, -1)), ['kk', 'kW'] if c < 0 else ['kk', 'Wk'], OE, 3)
    return s


def poses_poule():
    return {'marche': [dict(pas=S(i * np.pi / 2), y=.8 * abs(C(i * np.pi / 2)), tete=.8 * (i % 2)) for i in range(4)], 'charge': [dict(aile=.6, tete=1.5), dict(aile=1, y=2, tete=2)], 'bond': [dict(aile=1, y=5, pic=1), dict(aile=.4, y=3, pic=.6)], 'pique': [dict(pic=1.6), dict(pic=2.2, tete=-4)]}


LAP = dict(HC.MATS, poil=(hx('8c80d0 b8b0f0 dcd8ff f4f4ff ffffff'), LU), clair=(hx('b8b0f0 dcd8ff f4f4ff ffffff ffffff'), LU), feuille=(hx('4060c0 60a0f0 90d8ff d0f4ff ffffff'), LU), mousse=(hx('4060c0 60a0f0 90d8ff d0f4ff ffffff'), LU), ronce=(hx('4060c0 60a0f0 90d8ff d0f4ff ffffff'), LU))


def lapin_lumiere(p):
    garde = HC.MATS; HC.MATS = LAP
    try:
        return HC.lapin(p)
    finally:
        HC.MATS = garde


TOUS = {
    'loup_ambre': (loup, poses_loup(), 130, 110, 40, 8), 'loup': (lambda p: loup(p, True), poses_loup(), 130, 110, 40, 8), 'crapaud': (crapaud, poses_crapaud(), 120, 100, 40, 8), 'vipere': (vipere, poses_vipere(), 130, 100, 40, 8),
    'hydre_tete': (hydre_tete, {'repos': [dict(), dict(x=-4)], 'charge': [dict(m=.5, x=8), dict(m=1, x=12)], 'gueule': [dict(m=1.2, x=-6)]}, 130, 120, 40, 8), 'hydre_cou': (hydre_cou, {'repos': [dict()]}, 60, 60, 14, 1),
    'poule': (poule, poses_poule(), 70, 70, 24, 8), 'roi_poule': (lambda p: poule(p, True).echelle(2.4), poses_poule(), 170, 150, 50, 8), 'lapin_lumiere': (lapin_lumiere, HC.poses_lapin(), 110, 100, 36, 8),
}


def une(arg):
    nom, an, i, k = arg; f, A, w, h, sol, d = TOUS[nom]
    return (nom, an, i, k), f(A[an][i]).rendu(w, h, k, sol=sol)


if __name__ == '__main__':
    dst = sys.argv[1]
    if len(sys.argv) > 2:
        L = [(n, an, i, k) for n, v in TOUS.items() for an, l in v[1].items() for i in range(len(l)) for k in ((6, 7, 0) if i == 0 else (7,)) if k < v[5]]
        with ProcessPoolExecutor(4) as ex:
            R = [im for _, im in ex.map(une, L)]
        o = Image.new('RGBA', (1900, 2400), (52, 72, 66, 255)); x = y = h = 0
        for im in R:
            im = im.crop(im.getbbox()); im = im.resize((im.width * 2, im.height * 2), 0)
            if x + im.width > 1900: x, y, h = 0, y + h + 6, 0
            o.alpha_composite(im, (x, y)); x += im.width + 8; h = max(h, im.height)
        o.crop((0, 0, 1900, y + h)).convert('RGB').save(dst); sys.exit()
    for nom, (f, A, w, h, sol, d) in TOUS.items():
        with ProcessPoolExecutor(4) as ex:
            im = {c[1:]: v for c, v in ex.map(une, [(nom, an, i, k) for an in A for i in range(len(A[an])) for k in range(d)], chunksize=4)}
        pl, pos = atlas({c: (v, w // 2, h - sol) for c, v in im.items()}, 1024); range_image(pl, f'{dst}/{nom}_hd.png')
        json.dump({'dirs': d, 'anims': {an: [0, len(l)] for an, l in A.items()}, 'images': {an: [[pos[(an, i, k)] for k in range(d)] for i in range(len(l))] for an, l in A.items()}}, open(f'{dst}/{nom}_hd.json', 'w'), separators=(',', ':')); print(nom, pl.size, flush=True)
