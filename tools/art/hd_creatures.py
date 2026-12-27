"""Créatures du bois en haute définition (voir hd.py). Usage : python3 hd_creatures.py <dossier> [apercu nom]"""
import json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from hd import range_image, Scene, Rep, coude, hx, atlas, rot

S = lambda a: float(np.sin(a))
C = lambda a: float(np.cos(a))
LU = {'lum': True}
MATS = {
    'chapeau': (hx('2c1250 4c2288 7b3fc4 a868ee d8a4ff'), {}), 'lamelle': (hx('4a1450 8a2a86 d050c8 ff8cf0 ffd0ff'), LU), 'tache': (hx('7a5aa8 a88cd0 d8c4f2 f4eaff ffffff'), {}),
    'pied': (hx('86606a bc968a e8ccae f8e8d0 fffaea'), {}), 'terre': (hx('2e1c22 4e3230 74503e 9c7452 c49c70'), {}),
    'rose': (hx('b01ea0 e83cd0 ff72ec ffb4fa ffffff'), LU), 'cyan': (hx('0e6e86 1fa8b8 4fe0e0 a4fff2 f0ffff'), LU),
    'poil': (hx('38242a 5c3e3c 8a6252 b48a6c dcb894'), {}), 'clair': (hx('7a5c58 a88672 d6b898 f2dcbe fff6e4'), {}), 'chair': (hx('7a3450 a8506c d8809a f4acbc ffd4dc'), {}),
    'feuille': (hx('12302c 1e5238 367c44 62ac50 a4dc72'), {}), 'mousse': (hx('102a30 1a4a40 2c6e4c 4c9a58 8ccc70'), {}), 'ronce': (hx('1c2a22 33502e 567e3a 86ac50 c0dc80'), {}),
    'flamme': (hx('c82c1c f8641c ff9a2c ffc84c fff0a0'), LU), 'coeur': (hx('ff9c30 ffc848 ffe880 fffac8 ffffff'), LU), 'braise': (hx('8c1c24 d83a1c ff7a24 ffb03a ffe070'), LU),
    'nuit': (hx('140a26 281444 40246c 624096 9468cc'), {}), 'meches': (hx('281244 46207a 6e34b4 9c5ce0 cc98ff'), {}), 'aile': (hx('4a2c9c 6e48d0 9a74f4 c4a4ff ecdcff'), LU), 'aile2': (hx('301c74 4c30a4 7450d4 9c7af4 ccb4ff'), LU), 'peauv': (hx('6c4c94 9474bc c0a0e0 e2ccf8 fff4ff'), {}),
    'ecorce': (hx('221820 40302e 64503c 8c7450 bca474'), {}), 'seve': (hx('34502c 567a3c 82a850 b0d06c e0f0a0'), {}),
    'cerf': (hx('1e121c 3a2228 5e3a38 865a4a b48468'), {}), 'os': (hx('6a5650 9c8670 d0bc98 f0e2c0 fffbea'), {}), 'sabot': (hx('0c0814 1a1222 2e2236 4a3a54 6e5c7c'), {}),
    'petale': (hx('6c1a50 a83078 e0559c ff8cc0 ffc8e0'), {}), 'pollen': (hx('b06a18 e09c28 ffcc48 ffe88c fffbd8'), LU),
}
OE = {'L': (30, 12, 40), 'N': (22, 8, 30), 'r': (255, 80, 214), 'R': (255, 170, 246), 'W': (255, 255, 255), 'j': (255, 70, 92), 'J': (255, 170, 160), 'b': (120, 34, 84), 'd': (255, 246, 226), 'o': (110, 28, 40), 'k': (70, 24, 30)}


def ligne_courbe(s, P, pts, r0, r1, mat):
    s.ligne([P(p) for p in pts], r0, r1, mat)


def champignon(p):
    s = Scene(MATS); q = p.get('sq', 1.0); lx = 2 - q if q > 1 else 1 + (1 - q) * .8
    b = Rep(rot(*p.get('r', (0, 0, 0))), (0, p.get('y', 0), 0))
    P = lambda v: b((v[0] * lx, v[1] * q, v[2] * lx))
    for c in (1, -1):  # pieds
        s.groupe().cone(P((c * 6, 3.2 + p.get('leve', 0) * (c > 0), 1)), P((c * 7.4, 2.4 + p.get('leve', 0) * (c > 0), -5)), 4.2, 3.4, 'terre')
    s.groupe().cone(P((0, 8, 0)), P((0, 22, 0)), 11.6, 9.6, 'pied')
    s.boule(P((0, 9, -2)), (11.4, 6.4, 10.8), 'pied')
    for c in (1, -1):  # bras courts
        a = p.get('bras', 0)
        s.groupe().cone(P((c * 10.5, 15, -1)), P((c * (15.5 + a * .5), 11.5 + a * 6, -4.5 - a)), 2.9, 2.5, 'pied')
        s.boule(P((c * (16.2 + a * .5), 11.2 + a * 6.6, -5 - a)), 2.7, 'terre')
    for i in range(14):  # collerette
        t = i / 14 * 2 * np.pi
        s.groupe().cone(P((8.6 * C(t), 25.5, 8.6 * S(t))), P((12.4 * C(t), 22.6 - (i % 2) * 1.2, 12.4 * S(t))), 2.4, 1.5, 'tache')
    ch = b.sous((0, 27 * q + p.get('cy', 0), 1.5), *p.get('cr', (0, 0, 0)))
    K = lambda v: ch((v[0] * (lx * .5 + .5), v[1], v[2] * (lx * .5 + .5)))
    s.groupe().boule(K((0, 1.4, 0)), (18.2, 3.4, 18.2), 'lamelle', ch.R)
    s.groupe()
    for i in range(18):
        t = i / 18 * 2 * np.pi
        s.cone(K((0, 9.5, 0)), K((16.4 * C(t), 4.0 - 1.1 * (i % 3 == 0), 16.4 * S(t))), 10.2, 4.6, 'chapeau')
    s.boule(K((0, 12.4, 0)), (14.8, 9.4, 14.8), 'chapeau', ch.R)
    for a, e, r in ((-90, 40, 4.6), (-38, 26, 3.4), (-142, 22, 3.8), (20, 44, 4.4), (165, 40, 3.8), (75, 28, 4.4), (112, 58, 3.6), (-65, 72, 3.2), (-118, 12, 2.4), (-62, 10, 2.6), (45, 12, 3.0), (140, 10, 2.8), (0, 8, 2.6), (195, 12, 2.4)):
        a, e = np.radians(a), np.radians(e)
        n = np.array([C(a) * C(e), S(e), S(a) * C(e)])
        s.groupe().boule(K((n[0] * 18.6, 5.4 + n[1] * 15.4, n[2] * 18.6)), (r, r * .8, r), 'tache')
    # petites pousses sur le chapeau
    for x, z, h in ((7, 5, 7), (10.5, 3, 4.6)):
        s.groupe().cone(K((x, 15, z)), K((x * 1.15, 17 + h, z)), 1.2, .9, 'pied'); s.groupe().boule(K((x * 1.15, 18 + h, z)), (3.1, 2.1, 3.1), 'lamelle')
    c = p.get('colere', False)
    og = ['NN...', 'NNNN.', 'NrRNN', 'NrRrN', '.NrN.'] if not c else ['NN...', 'NNNN.', 'NRWRN', 'NrRRN', '.NrN.']
    for e in (1, -1):
        s.tampon(P((e * 4.8, 15.4, -10.6)), b.d((e * .42, 0, -1)), [l[::-1] if e < 0 else l for l in og], OE, 5)
    s.tampon(P((0, 9.4, -12.2)), b.d((0, 0, -1)), ['NNNNN', 'NdNdN', '.NNN.'] if c else ['NNNNN', '.dNd.'], OE, 5)
    return s


def poses_champignon():
    m = [dict(sq=q, y=y * 2, cy=c * 1.6, leve=l, bras=b) for q, y, c, l, b in [(.86, 0, -1, 0, 0), (1.08, 2, 0, 1, .4), (1.10, 6, 1, 2, 1), (1.03, 8, 1, 2, 1), (1.04, 4, 2, 1, .5), (.82, 0, -1, 0, 0)]]
    return {'marche': m, 'charge': [dict(sq=.80, r=(10, 0, 0), colere=True, cy=-1), dict(sq=.70, r=(14, 0, 0), colere=True, cy=-2, bras=-.3)],
            'bond': [dict(sq=1.16, y=6, r=(-24, 0, 0), cr=(-6, 0, 0), colere=True, bras=1.4, leve=2)]}


def lapin(p):
    s = Scene(MATS); b = Rep(rot(*p.get('r', (0, 0, 0))), (0, 5 + p.get('y', 0), 0)); f, h = p.get('av', 0), p.get('ar', 0); e = p.get('et', 1.0)
    P = lambda v: b((v[0], v[1], v[2] * e))
    s.groupe().boule(P((0, 8, 6)), (9.0, 9.0, 10.5), 'poil', b.R).boule(P((0, 8.4, -3)), (7.4, 7.6, 8.4), 'poil', b.R)
    s.groupe().boule(P((0, 5.2, -6)), (5.4, 5.6, 5.0), 'clair', b.R)
    s.groupe().boule(P((0, 9, 17)), 4.2, 'clair').boule(P((0, 11, 18.4)), 3.0, 'clair')
    for c in (1, -1):
        an = np.radians(h); s.groupe().boule(P((c * 7, 6, 8)), (3.8, 6.4, 7.0), 'poil', b.R)
        a = P((c * 7, 2.6, 9)); z = a + b.d((0, -4.6 * C(an), -7 - 0 + 9 * -S(an) * -1)); s.groupe().cone(a, z, 2.9, 2.3, 'poil')
        an = np.radians(f); a = P((c * 4.6, 4.6, -6)); s.groupe().cone(a, a + b.d((0, -8.6 * C(an), -8.6 * S(an) - 1.4)), 2.7, 2.2, 'poil').boule(a + b.d((0, -8.8 * C(an), -8.8 * S(an) - 2.2)), 2.4, 'clair')
    # ronces sur le dos
    for j, (x, z0) in enumerate(((-4.6, -4), (0, -6), (4.6, -4))):
        pts = [P((x, 14.4, z0)), P((x * 1.3, 17.6, z0 + 7)), P((x * 1.1, 16.6, z0 + 15)), P((x * .7, 11, z0 + 21))]
        s.groupe().ligne(pts, 1.7, 1.2, 'ronce')
        for i in range(3):
            q = pts[i] * .45 + pts[i + 1] * .55
            s.groupe().cone(q, q + b.d(((i - 1) * 2.4 + x * .3, 6.4, 1.8)), 1.25, .25, 'os')
            s.groupe().boule(q + b.d((2.2 * (-1) ** i, 1.4, 0)), (2.5, .9, 1.6), 'feuille', rot(0, 40 * i, 20))
    s.groupe().boule(P((0, 17.6, 7)), 1.8, 'rose').boule(P((-5.6, 15.6, 12)), 1.4, 'rose').boule(P((5.8, 16.2, 2)), 1.4, 'rose')
    t = b.sous((0, 13, -9 * e), *p.get('tete', (0, 0, 0)))
    s.groupe().boule(t((0, 4, -2.5)), (7.2, 6.8, 7.0), 'poil', t.R)
    for c in (1, -1):
        s.groupe().boule(t((c * 3.4, 1.4, -6.4)), (3.6, 3.0, 3.2), 'clair', t.R)
        o = p.get('oreille', 0)
        q = [t((c * 3.4, 9, -.5)), t((c * 5.6, 17, 1.5 + o)), t((c * 7.4, 24, 5.4 + o * 2.4))]
        s.groupe().ligne(q, 2.9, 1.5, 'poil'); s.groupe().ligne([v + t.d((0, -.4, -1.7)) for v in q], 1.8, .7, 'chair')
    s.groupe().boule(t((0, 2.9, -9.2)), (1.4, 1.0, 1.0), 'chair')
    for c in (1, -1):
        s.tampon(t((c * 4.4, 5.2, -7.6)), t.d((c * .62, .05, -1)), [l[::-1] if c < 0 else l for l in ['NN..', 'NjNN', 'NJjN', '.NN.']], OE, 5)
        s.tampon(t((c * .9, -1.2, -8.8)), t.d((0, -.05, -1)), ['d', 'd'], OE, 4)
    return s


def poses_lapin():
    m = [dict(r=(r, 0, 0), y=y * 1.8, av=f, ar=h, tete=(-r, 0, 0), oreille=o) for r, y, f, h, o in [(0, 0, 0, 0, 0), (14, 3, 46, -20, 2), (0, 7, 62, -52, 4), (-12, 4, 8, -14, 3), (-8, 1, -30, 32, 1)]]
    return {'marche': m, 'charge': [dict(r=(-10, 0, 0), y=-2.4, tete=(-8, 0, 0), oreille=5, ar=20)], 'bond': [dict(r=(8, 0, 0), y=8, av=78, ar=-60, et=1.14, oreille=6, tete=(-10, 0, 0))]}


def feu_follet(p):
    s = Scene(MATS); ph = p.get('ph', 0); q = p.get('sq', 1.0); b = Rep(None, (0, 24 + p.get('y', 0), 0))
    P = lambda v: b((v[0] * (2 - q), v[1] * q, v[2] * (2 - q)))
    s.groupe().boule(P((0, 0, 0)), (13.6 * (2 - q), 14 * q, 13), 'braise')
    for i, (x, z, h, r) in enumerate(((0, 2, 32, 9), (-7, 1, 21, 6.5), (7.4, 2, 23, 6.5), (-3.6, 6, 26, 6.5), (4, 6, 27, 6), (-11.4, 0, 11, 4.6), (11.4, 0, 13, 4.6))):
        w = 3.2 * S(ph + i * 1.9)
        s.groupe().ligne([P((x, 3, z)), P((x * 1.12 + w * .4, h * .55, z + 1)), P((x * .9 + w * 1.5, h, z + 2.4))], r, .7, 'flamme' if i in (0, 2, 5) else 'braise')
    s.groupe().boule(P((0, -1, -2.6)), (11 * (2 - q), 11.4 * q, 11.4), 'flamme')
    s.groupe().boule(P((0, -2.4, -4.6)), (8.2 * (2 - q), 8.4 * q, 9.6), 'coeur')
    for i in range(3):
        t = i * 2.094 + p.get('tour', 0); R = 21 * p.get('ray', 1); c = b((R * C(t), 1 + 4 * S(t * 2 + ph), R * S(t)))
        s.groupe().cone(c, c + np.array([-4 * S(t) * -1, 5, 4 * C(t) * -1]) * .8, 3.0, .5, 'flamme').boule(c, 2.2, 'coeur')
    cl = p.get('colere', False)
    for c in (1, -1):
        s.tampon(P((c * 4.6, .4, -13.6)), (c * .4, 0, -1), [l[::-1] if c < 0 else l for l in (['oo...', 'kooo.', '.kkoo', '.kWk.', '..k..'] if cl else ['.oo.', 'okko', 'oWko', 'okko', '.oo.'])], OE, 6)
    s.tampon(P((0, -6.8, -13.0)), (0, 0, -1), ['okkkko', 'okddko', '.oooo.'] if cl else ['okkko', '.ooo.'], OE, 6)
    return s


def poses_feu():
    m = [dict(ph=i / 6 * 2 * np.pi, y=6 + 3 * S(i / 6 * 6.283), sq=1 - .05 * S(i / 6 * 6.283), tour=i / 6 * 2.094) for i in range(6)]
    return {'marche': m, 'charge': [dict(ph=1, y=8, sq=.88, ray=.75, tour=.6, colere=True), dict(ph=2.4, y=10, sq=.82, ray=.5, tour=1.3, colere=True)], 'bond': [dict(ph=4, y=8, sq=1.18, ray=1.3, tour=2, colere=True)]}


def pixie(p):
    s = Scene(MATS); b = Rep(rot(*p.get('r', (0, 0, 0))), (0, 20 + p.get('y', 0), 0)); w = p.get('aile', 0)
    for c in (1, -1):  # ailes : quatre voiles nervurées
        for j, (mat, R, rx, L) in enumerate((('aile', rot(0, c * w, c * 6), 8, [(0, 0), (8, 9), (17, 19), (25, 22), (30, 17), (28, 8), (20, 2), (9, -1)]), ('aile2', rot(0, c * w * .8, 0), 0, [(0, -1), (10, 0), (19, -3), (22, -10), (17, -18), (11, -20), (5, -11)]))):
            f = Rep(b.R @ R, b((c * 2, 9, 4.6 + j)))
            v = [f((c * x, y, 1.2 * np.sin(x * .16))) for x, y in L]
            s.groupe()
            for i in range(1, len(v) - 1):
                s.tri(v[0], v[i], v[i + 1], mat)
            s.groupe()
            for i in range(1, len(v) - 1):
                s.cone(v[i], v[i + 1], .8, .8, 'nuit')
            for i in range(2, len(v) - 1, 2):
                s.cone(v[0], v[0] * .25 + v[i] * .75, .5, .35, 'nuit')
            g = v[0] * .3 + v[len(v) // 2] * .7
            s.boule(g, 2.0, 'rose')
    # robe en pétales
    for i in range(9):
        t = i / 9 * 2 * np.pi; o = p.get('trainee', 0)
        s.groupe().ligne([b((2.4 * C(t), 4, 2.4 * S(t))), b((5.4 * C(t), -2, 5.2 * S(t) + o * .5)), b((4.6 * C(t), -10 - 2.4 * (i % 2), 4.4 * S(t) + o * 1.8))], 2.7, .5, 'nuit')
    s.groupe().cone(b((0, 3.5, 0)), b((0, 10.5, 0)), 3.2, 4.2, 'nuit').boule(b((0, 8.8, -3.8)), 1.5, 'rose')
    for c in (1, -1):
        m = p.get('mains', (8.6, 1.5, -5.5)); k, h = coude(b((c * 4.2, 11, 0)), b((c * m[0], m[1], m[2])), 5, 5.4, b.d((c, 0, .6)))
        s.groupe().cone(b((c * 4.2, 11, 0)), k, 1.7, 1.4, 'peauv').cone(k, h, 1.4, 1.2, 'peauv').boule(h, 1.7, 'peauv')
        if p.get('colere'):
            s.boule(h + b.d((0, 1, -2)), 2.4, 'rose')
    t = b.sous((0, 14, 0), *p.get('tete', (0, 0, 0)))
    s.groupe().boule(t((0, 6.4, 0)), (8.6, 8.2, 8.0), 'peauv', t.R)
    s.groupe().boule(t((0, 9.4, 2.4)), (9.4, 8.0, 8.4), 'meches', t.R)
    for x, y, z, X, Y, Z in ((1, 15, -4, 4.8, 11.4, -8.4), (-2, 15, -4, -2.4, 11.4, -9.0), (5, 14, -3, 8.6, 9.0, -5), (-5.4, 14, -3, -8.8, 8.6, -5), (-7, 11, 2, -10.8, 1, 2.4), (7, 11, 2, 10.8, 1, 2.4), (4, 10, 7, 6, 0, 8), (-4, 10, 7, -6, 0, 8), (0, 10, 8, 0, -2, 9.6)):
        s.groupe().cone(t((x, y, z)), t((X, Y, Z)), 2.7, .7, 'meches')
    for c in (1, -1):
        s.groupe().ligne([t((c * 5, 15, 0)), t((c * 9, 21, 1)), t((c * 8.4, 27, -1.4))], 2.0, .5, 'chapeau').boule(t((c * 8.4, 27.6, -1.6)), 1.3, 'rose')
        s.groupe().cone(t((c * 8.2, 6.5, .6)), t((c * 14, 8.6, 2)), 1.7, .4, 'peauv')
        e = ['NNN.', 'NrRN', 'NrWN', 'NrRN', '.rr.'] if not p.get('colere') else ['NN..', 'NNNN', 'NRWN', '.rR.']
        s.tampon(t((c * 3.6, 5.2, -7.6)), t.d((c * .42, 0, -1)), [l[::-1] if c < 0 else l for l in e], OE, 4)
    s.tampon(t((0, 1.4, -7.4)), t.d((0, 0, -1)), ['bb'] if not p.get('colere') else ['bNb', 'dbd'], OE, 4)
    return s


def poses_pixie():
    m = [dict(y=8 + (2 if i in (1, 2) else 0), r=(-10, 0, 0), tete=(8, 0, 0), aile=w, trainee=1.6 + .5 * S(i * 1.6)) for i, w in enumerate((4, -34, -54, -20))]
    return {'marche': m, 'charge': [dict(y=11, r=(12, 0, 0), aile=-56, mains=(5, 17, -6), colere=True, tete=(-6, 0, 0)), dict(y=13, r=(16, 0, 0), aile=-66, mains=(3.4, 20, -5), colere=True, tete=(-8, 0, 0))],
            'bond': [dict(y=8, r=(-18, 0, 0), aile=12, mains=(6, 7, -10), colere=True, tete=(12, 0, 0), trainee=3)]}


def dryade(p):
    s = Scene(MATS); a = p.get('a', 0); b = Rep(rot(*p.get('r', (0, 0, 0))), (0, p.get('y', 0), 0))
    for i in range(12):  # jupe de racines
        t = i / 12 * 2 * np.pi; k = 1.6 * S(a + t * 2)
        s.groupe().ligne([b((4.4 * C(t), 30, 4.2 * S(t))), b((9 * C(t), 19, 8.6 * S(t))), np.array([12 * C(t + .15) + k * .5, 8, 11.4 * S(t + .15)]), np.array([(17.5 - 2 * (i % 2)) * C(t + .4) + k, 1.8, (16.5 - 2 * (i % 2)) * S(t + .4)])], 4.2, 1.3, 'ecorce')
        if i % 3 == 0:
            s.boule(b((9.4 * C(t), 20, 9.2 * S(t))), 2.2, 'mousse')
    s.groupe().cone(b((0, 28, 0)), b((0, 36, 0)), 5.0, 4.4, 'seve').boule(b((0, 42, -.4)), (6.6, 6.4, 5.4), 'seve', b.R)
    for c in (1, -1):
        s.groupe().ligne([b((c * 6.4, 46, -1)), b((c * 4, 40, -5.4)), b((c * 1.4, 32, -4.8))], 1.3, .9, 'ecorce')
    s.groupe().boule(b((0, 37.6, -5.0)), 2.4, 'rose')
    for n in range(8):
        t = n / 8 * 2 * np.pi
        s.groupe().cone(b((4 * C(t), 47.6, 3.6 * S(t))), b((9.6 * C(t), 44.4, 8.4 * S(t))), 2.3, .5, 'feuille')
    for c, k in ((1, 'bd'), (-1, 'bg')):
        m = p.get(k, (12, 24, -5)); ep = b((c * 6.8, 45, 0)); co, mn = coude(ep, b((c * m[0], m[1], m[2])), 12, 12, b.d((c, -.3, .7)))
        s.groupe().cone(ep, co, 2.6, 2.0, 'seve'); s.groupe().cone(co, mn, 2.4, 2.6, 'ecorce')
        u = (mn - co) / np.linalg.norm(mn - co)
        for d in (-1, 0, 1):
            s.groupe().cone(mn, mn + u * 6 + b.d((d * 2.6, 0, -1.6)), 1.3, .3, 'ecorce')
        if p.get('colere'):
            s.boule(mn + u * 5, 2.6, 'rose')
    t = b.sous((0, 50, 0), *p.get('tete', (0, 0, 0)))
    s.groupe().boule(t((0, 7, 0)), (7.8, 8.2, 7.4), 'seve', t.R)
    s.groupe().boule(t((0, 10.4, 2.4)), (9.2, 7.6, 8.2), 'mousse', t.R)
    for i, (x, y, z, X, Y, Z) in enumerate(((1.5, 16, -4, 5, 11.4, -8.4), (-2, 16, -4, -3.4, 11, -8.8), (-6, 14, -2, -9.4, 8, -5), (6, 14, -2, 9.6, 8, -5), (-8, 10, 3, -12, -4, 3), (8, 10, 3, 12, -4, 3), (-5, 9, 8, -8, -10, 8), (5, 9, 8, 8, -10, 8), (0, 9, 9, 0, -14, 10))):
        s.groupe().cone(t((x, y, z)), t((X + S(a + i), Y, Z)), 3.4, .9, 'mousse' if i % 2 else 'feuille')
    for c in (1, -1):
        q = [t((c * 4, 16, 0)), t((c * 9, 25, -1)), t((c * 8, 35, 2))]
        s.groupe().ligne(q, 2.0, .7, 'ecorce').cone(q[1], t((c * 17, 30, -2)), 1.4, .4, 'ecorce').cone(q[1] * .5 + q[2] * .5, t((c * 2.6, 36, -1)), 1.1, .4, 'ecorce')
        s.groupe().boule(q[2], 2.0, 'rose').boule(t((c * 17, 30.4, -2)), 1.7, 'rose')
        for d in (0, 1, 2):
            s.groupe().boule(q[1] + t.d((c * 2 * d - 2, 2 + d, 2 - d)), (2.6, 1.2, 1.8), 'feuille', rot(20 * d, 50 * d, 30 * c))
        s.tampon(t((c * 3.4, 6.4, -7.0)), t.d((c * .4, 0, -1)), [l[::-1] if c < 0 else l for l in (['NN..', 'NrNN', 'NRrN', '.NN.'] if not p.get('colere') else ['NN..', 'NRNN', 'NWRN', '.NN.'])], OE, 4)
    for x, y, z in ((-6, 17, 0), (4.6, 18, -2), (0, 18.6, 3)):
        s.groupe()
        for i in range(5):
            u = i / 5 * 6.283; s.boule(t((x + 2.1 * C(u), y, z + 2.1 * S(u))), (1.8, 1.1, 1.8), 'petale')
        s.boule(t((x, y + .9, z)), 1.2, 'pollen')
    s.tampon(t((0, 2.4, -7.0)), t.d((0, 0, -1)), ['NN'] if not p.get('colere') else ['NNN', '.N.'], OE, 4)
    return s


def poses_dryade():
    m = []
    for i in range(6):
        t = i / 6 * 6.283
        m.append(dict(a=t, y=1 + S(2 * t), r=(-3, 6 * S(t), 3 * S(t)), bd=(12, 25 + 2 * S(t), -6 + 5 * S(t)), bg=(12, 25 - 2 * S(t), -6 - 5 * S(t))))
    return {'marche': m, 'charge': [dict(a=1, y=1, bd=(14, 44, -14), bg=(14, 44, -14), tete=(8, 0, 0), colere=True), dict(a=2, y=2, bd=(16, 60, -10), bg=(16, 60, -10), tete=(16, 0, 0), r=(5, 0, 0), colere=True)],
            'bond': [dict(a=3, y=3, bd=(20, 66, -2), bg=(20, 66, -2), tete=(20, 0, 0), r=(7, 0, 0), colere=True)]}


def cerf(p):
    s = Scene(MATS); b = Rep(rot(*p.get('r', (0, 0, 0))), (0, 50 + p.get('y', 0), 4))
    s.groupe().boule(b((0, 0, 14)), (15.5, 16.5, 17), 'cerf', b.R).boule(b((0, 1, 0)), (15, 16, 20), 'cerf', b.R).boule(b((0, 3.6, -18)), (16, 18, 15), 'cerf', b.R)
    s.groupe().boule(b((0, -9, -2)), (10, 7.5, 20), 'clair', b.R)
    for c in (1, -1):  # fractures sur les flancs
        for q in ([(15.6, 6, -20), (17, -1, -17), (15.4, -6, -12), (15.6, -12, -14)], [(15.4, 2, 6), (15.8, -4, 11), (14.8, -8, 9)]):
            s.groupe().ligne([b((c * x, y, z)) for x, y, z in q], 1.1, .6, 'rose')
    # manteau de mousse et de champignons
    al = np.random.default_rng(5)
    for i in range(34):
        z = al.uniform(-27, 25); t = al.uniform(-1.05, 1.05); r = al.uniform(3.0, 5.4)
        x, y = 14.5 * S(t), 2 + 16.2 * C(t) + (1.5 if z < -8 else 0)
        s.groupe().boule(b((x, y, z)), (r, r * .8, r), ('mousse', 'mousse', 'feuille')[i % 3])
        if abs(t) > .55:
            s.cone(b((x, y, z)), b((x * 1.10, y - al.uniform(5, 12), z + 1)), 2.0, .5, 'mousse')
    for x, z, r in ((-5, -10, 3.4), (4, -2, 4.2), (-3, 9, 3.2), (6, 14, 2.8)):
        s.groupe().cone(b((x, 19, z)), b((x, 25, z)), 1.4, 1.1, 'pied'); s.groupe().boule(b((x, 26, z)), (r, r * .66, r), 'lamelle')
    s.groupe().cone(b((0, 6, 29)), b((0, -4, 36)), 5.0, 2.0, 'clair')
    for i, (x, z) in enumerate(((-9, -20), (9, -20), (-9, 21), (9, 21))):
        an = np.radians(p.get('p%d' % (i + 1), 0)); hp = b((x, -5, z)); av = i < 2
        ge = hp + b.d((0, -19 * C(an), -19 * S(an))); an2 = an * .4 - (0 if av else .22) - max(0, an) * .5
        pi = ge + np.array([0, -20 * C(an2), -20 * S(an2)])
        s.groupe().cone(hp, ge, 8.0 if not av else 7.0, 3.9, 'cerf'); s.groupe().cone(ge, pi, 3.5, 2.7, 'cerf')
        s.groupe().boule(pi, (3.8, 2.6, 4.2), 'clair'); s.groupe().cone(pi + (0, -1.6, -1), pi + (0, -4.4, -2.6), 3.4, 3.9, 'sabot')
    co = b.sous((0, 9, -26), *p.get('cou', (0, 0, 0)))
    s.groupe().cone(co((0, 0, 2)), co((0, 25, -10)), 12, 8.0, 'cerf')
    for i in range(9):  # crinière du poitrail
        x = (i % 3 - 1) * 5.4; y = 20 - (i // 3) * 9
        s.groupe().cone(co((x, y, -11 - (i // 3) * -1.4)), co((x * 1.15, y - 12, -13.6 + (i // 3) * 2)), 4.4, .7, 'clair')
    t = co.sous((0, 28, -12), *p.get('tete', (0, 0, 0)))
    s.groupe().boule(t((0, 2, -3)), (9, 9, 11), 'cerf', t.R)
    s.groupe().cone(t((0, 0, -10)), t((0, -4.6, -24)), 6.6, 4.4, 'cerf').boule(t((0, -6.6, -21)), (4, 2.8, 5), 'clair', t.R)
    s.groupe().boule(t((0, -3.0, -28)), (3.8, 3.0, 2.8), 'sabot', t.R)
    s.groupe().ligne([t((0, 9.6, -8)), t((0, 5.2, -14)), t((0, 1.4, -21))], 2.2, 1.0, 'os')
    for c in (1, -1):
        s.groupe().cone(t((c * 7, 5, 3)), t((c * 20, 8, 7)), 3.6, 1.0, 'cerf'); s.groupe().cone(t((c * 9, 5.2, 1)), t((c * 17, 7.6, 4.6)), 2.0, .6, 'chair')
        q = [(c * 5, 9, 1), (c * 13, 20, 5), (c * 24, 34, 6), (c * 26, 50, 0), (c * 21, 62, -6)]
        s.groupe().ligne([t(v) for v in q], 3.6, 1.0, 'os')
        for u, v in ((q[1], (c * 9, 33, -10)), (q[2], (c * 38, 42, 3)), (q[2], (c * 15, 47, -4)), (q[3], (c * 38, 58, 0)), (q[0], (c * 9, 16, -13))):
            s.groupe().cone(t(u), t(v), 2.1, .6, 'os')
            s.groupe().boule(t(np.array(v) + (0, 1, 0)), 2.6, 'rose')
        s.groupe().boule(t((c * 21, 63, -6)), 2.8, 'rose')
        for d in range(3):
            s.groupe().ligne([t((c * (14 + d * 5), 22 + d * 6, 5)), t((c * (15 + d * 5), 14 + d * 6, 6)), t((c * (14.4 + d * 5), 9 + d * 6, 5))], 1.4, .5, 'mousse')
        s.tampon(t((c * 7.0, 3.4, -10.4)), t.d((c * .9, .1, -.75)), [l[::-1] if c < 0 else l for l in ['NNN..', 'NRRNN', 'NWRrN', '.NrN.']], OE, 6)
    return s


def poses_cerf():
    a = {'marche': [], 'charge': [], 'bond': [], 'cri': []}
    for i in range(6):
        t = i / 6 * 6.283
        a['marche'].append(dict(y=2 * S(2 * t), p1=26 * S(t), p4=26 * S(t), p2=-26 * S(t), p3=-26 * S(t), cou=(5 * S(2 * t), 0, 0)))
    a['charge'] = [dict(cou=(-52, 0, 0), tete=(-14, 0, 0), p1=34), dict(cou=(-60, 0, 0), tete=(-16, 0, 0), r=(-4, 0, 0), p1=-14)]
    for r, y, f, h in [(8, 6, 52, -48), (0, 10, 20, -15), (-8, 4, -40, 44), (0, 2, -10, 10)]:
        a['bond'].append(dict(r=(r, 0, 0), y=y, cou=(-54, 0, 0), tete=(-12, 0, 0), p1=f, p2=f * .8, p3=h, p4=h * .8))
    a['cri'] = [dict(r=(16, 0, 0), y=5, cou=(16, 0, 0), tete=(18, 0, 0), p1=44, p2=58, p3=-16, p4=-16)]
    return a


def fleur(p):
    s = Scene(MATS); a = p.get('a', 0); k = 3 * S(a)
    s.groupe().ligne([(0, 1, 0), (4 + k * .3, 14, 0), (k, 30, 0)], 3.6, 2.6, 'feuille')
    for i in range(6):
        t = i / 6 * 6.283
        s.groupe().ligne([(0, 3, 0), (9 * C(t), 8, 9 * S(t)), (17 * C(t), 3, 17 * S(t))], 3.6, .8, 'feuille' if i % 2 else 'ronce')
    b = Rep(rot(0, 0, -k * 1.4), (k, 32, 0)); e = 1 + .06 * S(a)
    for j, (n, r, y, w) in enumerate(((9, 17, 1.5, 5.4), (7, 11.5, 5.5, 4.6))):
        for i in range(n):
            t = i / n * 6.283 + j * .3
            s.groupe().ligne([b((3 * C(t), 0, 3 * S(t))), b((r * .6 * C(t) * e, y + 3, r * .6 * S(t) * e)), b((r * C(t) * e, y + (2 if j else -1), r * S(t) * e))], w * .7, w * .55, 'petale')
    s.groupe().boule(b((0, 8, 0)), (7, 6, 7), 'pollen')
    for i in range(5):
        t = i / 5 * 6.283 + a; s.groupe().cone(b((3 * C(t), 11, 3 * S(t))), b((5.4 * C(t), 18, 5.4 * S(t))), .8, .6, 'os').boule(b((5.4 * C(t), 18.6, 5.4 * S(t))), 1.4, 'pollen')
    return s


TOUS = {  # nom : sculpteur, poses, largeur, hauteur, sol, directions
    'champignon': (champignon, poses_champignon(), 84, 88, 16, 8), 'lapin': (lapin, poses_lapin(), 84, 88, 18, 8), 'feu_follet': (feu_follet, poses_feu(), 84, 100, 12, 8),
    'pixie': (pixie, poses_pixie(), 100, 100, 14, 8), 'dryade': (dryade, poses_dryade(), 100, 132, 22, 8), 'cerf': (cerf, poses_cerf(), 210, 220, 40, 8),
    'fleur': (fleur, {'marche': [dict(a=i / 4 * 6.283) for i in range(4)]}, 80, 80, 22, 1)}


def une(arg):
    nom, an, i, k = arg
    f, A, w, h, sol, _ = TOUS[nom]
    return (an, i, k), f(A[an][i]).rendu(w, h, k, sol=sol)


if __name__ == '__main__':
    dst = sys.argv[1]
    if len(sys.argv) > 2:
        L = []
        for nom in sys.argv[2].split(','):
            f, A, w, h, sol, d = TOUS[nom]
            L.append([(nom, 'marche', 0, k) for k in range(min(d, 8))] + [(nom, an, i, 7 if d > 1 else 0) for an in A for i in range(len(A[an])) if (an, i) != ('marche', 0)])
        with ProcessPoolExecutor(4) as ex:
            R = [[im for _, im in ex.map(une, l)] for l in L]
        z = 2; ha = [max(im.height for im in r) * z for r in R]
        o = Image.new('RGBA', (max(sum(im.width for im in r[:8]) for r in R) * z, sum(h * -(-len(r) // 8) for h, r in zip(ha, R))), (46, 74, 54, 255)); y = 0
        for r, h in zip(R, ha):
            for j, im in enumerate(r):
                o.alpha_composite(im.resize((im.width * z, im.height * z), 0), (j % 8 * im.width * z, y + j // 8 * h))
            y += h * -(-len(r) // 8)
        o.convert('RGB').save(dst); sys.exit()
    meta = {}
    with ProcessPoolExecutor(4) as ex:
        for nom, (f, A, w, h, sol, d) in TOUS.items():
            im = dict(ex.map(une, [(nom, an, i, k) for an in A for i in range(len(A[an])) for k in range(d)], chunksize=4))
            pl, pos = atlas({c: (v, w // 2, h - sol) for c, v in im.items()}, 1024 if nom != 'cerf' else 2048)
            range_image(pl, f'{dst}/{nom}_hd.png')
            meta[nom] = {'dirs': d, 'anims': {an: [0, len(l)] for an, l in A.items()}, 'images': {an: [[pos[(an, i, k)] for k in range(d)] for i in range(len(l))] for an, l in A.items()}}
            print(nom, pl.size)
    json.dump(meta, open(f'{dst}/creatures_hd.json', 'w'), separators=(',', ':'))
