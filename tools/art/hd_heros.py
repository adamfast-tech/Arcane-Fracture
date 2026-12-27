"""L'Épéiste en haute définition (voir hd.py). Usage : python3 hd_heros.py <dossier de sortie> [apercu]"""
import json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from hd import range_image, Scene, Rep, coude, hx, atlas, rot

MATS = {
    'peau': (hx('9c5a58 cf8a76 f0b896 fcd6b4 fff0dc'), {}),
    'cheveu': (hx('5c6a9a 8f9fc8 c3cfe8 eaf0fc ffffff'), {}),
    'rouge': (hx('3f0f26 74162e ab2438 d8424a f5806a'), {}),
    'sombre': (hx('150f22 231a34 372a4c 50406a 7460a0'), {}),
    'or': (hx('5e3418 96602a d29a3c f4cc62 fff2b0'), {}),
    'acier': (hx('3c4666 6a7ba0 a3b5d0 d8e4f4 ffffff'), {}),
    'lame': (hx('5a6c94 8ea4c8 bccfe6 e6f0fc ffffff'), {}),
    'cyan': (hx('0e6e86 1fa8b8 4fe0e0 a4fff2 f0ffff'), {'lum': True}),
    'botte': (hx('1c1220 32202e 50343c 74504c 9c7460'), {}),
    'chemise': (hx('1a1a2c 2a2c46 414668 5e6690 8c98c0'), {}),
}
P_OEIL = {'L': (34, 22, 48), 'b': (150, 160, 200), 'I': (12, 98, 128), 'i': (60, 214, 224), 'W': (255, 255, 255), 'w': (214, 226, 244), 'm': (150, 74, 76), 'r': (236, 150, 128)}


def oeil(cote, ferme=False):
    def f(v):
        a = abs(v[0])
        if ferme:
            return ['LLL', '.L.'] if a < .75 else ['LL']
        if a > .80:
            return ['LL', 'Iw', 'II', 'Ii', 'iW'] if v[0] < 0 else ['LL', 'wI', 'II', 'iI', 'Wi']
        m = ['LLLL', 'WIIL', 'wIIL', 'wIiL', '.iW.'] if cote > 0 else ['LLLL', 'LIIW', 'LIIw', 'LiIw', '.Wi.']
        if a > .45 and (v[0] > 0) == (cote < 0):  # l'œil le plus loin se resserre
            m = ['LLL', 'IIW', 'IIw', 'iIw', 'Wi.'] if cote < 0 else ['LLL', 'WII', 'wII', 'wIi', '.iW']
        return m
    return f


def heros(p):
    """Construit l'Épéiste dans une pose (voir POSES)."""
    s = Scene(MATS)
    g = lambda k, d: p.get(k, d)
    vent = np.array(g('vent', (0, 0, 1.0)), float); ph = g('phase', 0.0)
    base = Rep(rot(*g('corps', (0, 0, 0))), np.array(g('pos', (0, 0, 0)), float))
    hanche = base.sous((0, 20 + g('bas', 0), 0), *g('bassin', (0, 0, 0)))
    buste = hanche.sous((0, 2, 0), *g('buste', (0, 0, 0)))
    tete = buste.sous((0, 19.5, -0.4), *g('tete', (0, 0, 0)))

    # Jambes : cuisse, tibia, botte à revers.
    for cote, k in ((1, 'pd'), (-1, 'pg')):
        a = hanche((cote * 3.5, -0.5, 0))
        f = np.array(g(k, (cote * 3.8, 0, 0)), float)
        cible = base((f[0], f[1] + 4.2 , f[2])) if not g('libre', False) else base((f[0], f[1] + 4.2, f[2]))
        gen, che = coude(a, cible, 8.6, 8.8, base.d((cote * .25, 0, -1)))
        s.groupe().cone(a, gen, 3.9, 3.1, 'sombre')
        s.groupe().cone(gen, che, 3.0, 2.7, 'botte').cone(gen + (che - gen) * .12, gen + (che - gen) * .26, 3.7, 3.6, 'or')
        pt = f[3] if len(f) > 3 else 0
        R = base.sous(ry=-cote * 10, rx=pt)
        s.cone(che + R.d((0, -2.0, .6)), che + R.d((0, -2.6, -4.2)), 2.5, 2.0, 'botte')

    # Manteau : pans découpés en lés, le vent les soulève.
    def lé(ang, l=1.0, mat='rouge', r=2.7):
        c, q = np.sin(ang), -np.cos(ang)
        pts = [hanche((6.0 * c, 3.2, 4.6 * q)), hanche((7.8 * c, -3.5, 6.2 * q))]
        for i, (f, e) in enumerate(((.55, 9.4), (1.0, 10.8))):
            o = vent * (f ** 1.4) * 5.2 * (1 + .22 * np.sin(ph + ang * 2 + i)) + np.array([np.sin(ph * 1.0 + ang * 3) * f * .9, 0, 0])
            y = -3.5 - 7.0 * f * l + max(0, np.linalg.norm(vent) - .6) * 2.6 * f
            pts.append(hanche((e * c, y, (e - 1.6) * q)) + base.d(o * (1, .5, 1)))
        s.groupe().ligne(pts, r, r * 1.02, mat)
        return pts
    bords = []
    for a in np.radians((42, 78, 114, 148, 180, 212, 246, 282, 318)):
        bords.append(lé(a, 1.0 + .12 * np.cos(a * 3)))
    for u, v in zip(bords[:-1], bords[1:]):
        s.groupe().cone(u[-1], (u[-1] + v[-1]) / 2, 1.55, 1.3, 'or').cone((u[-1] + v[-1]) / 2, v[-1], 1.3, 1.55, 'or')
    for u in (bords[0], bords[-1]):
        s.groupe().ligne([q + base.d((0, 0, -1.6)) for q in u], 1.2, 1.3, 'or')

    # Buste : chemise sombre, manteau croisé, revers dorés, ceinture.
    s.groupe().boule(buste((0, 4, 0)), (6.4, 5.5, 4.9), 'rouge', buste.R).boule(buste((0, 10.5, 0)), (8.0, 6.4, 5.6), 'rouge', buste.R)
    s.groupe().cone(buste((0, 14, -3.0)), buste((0, 3, -3.7)), 2.5, 1.5, 'chemise')
    for c in (1, -1):
        s.groupe().ligne([buste((c * 4.6, 16, -2.4)), buste((c * 3.4, 11, -5.0)), buste((c * 1.7, 3.5, -4.9))], 1.05, 1.0, 'or')
    s.groupe()
    for i in range(12):
        a, b = i / 12 * 2 * np.pi, (i + 1) / 12 * 2 * np.pi
        s.cone(buste((6.3 * np.cos(a), 1.6, 5.0 * np.sin(a))), buste((6.3 * np.cos(b), 1.6, 5.0 * np.sin(b))), 1.55, 1.55, 'sombre')
    s.groupe().boule(buste((0, 1.6, -5.6)), (2.0, 1.8, 1.2), 'or', buste.R).boule(buste((0, 1.6, -6.7)), (.9, .9, .7), 'cyan')
    # Col montant et écharpe.
    s.groupe()
    for i in range(10):
        a = np.radians(35 + i * 29); b = np.radians(35 + (i + 1) * 29)
        s.cone(buste((5.2 * np.sin(a), 16.6 + .8 * np.cos(a), -4.4 * np.cos(a))), buste((5.2 * np.sin(b), 16.6 + .8 * np.cos(b), -4.4 * np.cos(b))), 2.0, 2.0, 'sombre')
    for j, x in enumerate((-2.4, 2.2)):
        pts = [buste((x, 16.2, 5.0))]
        for i in range(1, 6):
            o = vent * i * 3.5 + np.array([np.sin(ph + i * .9 + j * 1.6) * i * .55 + x * .10 * i, -i * (3.3 - 1.5 * min(1.4, np.linalg.norm(vent))) + np.sin(ph * 1 + i * 1.1 + j) * .9, i * .5])
            pts.append(buste((x, 16.2, 5.0)) + base.d(o))
        s.groupe().ligne(pts, 2.0, 1.1, 'sombre').boule(pts[-1], 1.5, 'cyan')

    # Bras : main au bout, épaulière d'acier à gauche, gant.
    epee = None
    for cote, k in ((-1, 'mg'), (1, 'md')):
        a = buste((cote * 7.9, 13.2, .2))
        m = buste(g(k, (cote * 9.5, 1.5, -2)))
        co, m = coude(a, m, 7.4, 7.2, buste.d(g('cg' if cote < 0 else 'cd', (cote * .8, -.6, .7))))
        s.groupe().cone(a, co, 3.5, 2.9, 'rouge')
        s.groupe().cone(co, co + (m - co) * .6, 2.9, 3.0, 'rouge').cone(co + (m - co) * .54, co + (m - co) * .62, 3.3, 3.3, 'or')
        s.groupe().cone(co + (m - co) * .72, m, 2.5, 2.7, 'sombre')
        if cote < 0:
            s.groupe().boule(a + buste.d((-.9, 1.5, 0)), (4.6, 3.6, 4.6), 'acier', buste.sous(rz=22).R)
            s.groupe().boule(a + buste.d((-2.0, -.9, 0)), (3.9, 2.5, 4.3), 'acier', buste.sous(rz=26).R)
            s.boule(a + buste.d((-3.2, 2.2, -2.9)), 1.15, 'cyan')
            s.boule(m + buste.d((-.6, .3, -1.9)), 1.2, 'cyan')
        else:
            epee = m
    # Épée : fusée, garde dorée, lame à arête, rune.
    d = buste.d(g('lame', (.15, .95, -.35))); d = d / np.linalg.norm(d)
    q = buste.d(g('plat', (0, 0, 1))); q = q - d * (q @ d); q /= max(1e-6, np.linalg.norm(q)); e = np.cross(d, q)
    m = epee
    s.groupe().cone(m - d * 4.6, m + d * 2.4, 1.25, 1.25, 'botte').boule(m - d * 5.4, 1.7, 'or')
    s.groupe().cone(m + d * 3.4 - q * 4.6, m + d * 3.4 + q * 4.6, 1.25, 1.25, 'or').boule(m + d * 3.4, 1.9, 'or').boule(m + d * 3.5 + e * 1.4, .95, 'cyan').boule(m + d * 3.5 - e * 1.4, .95, 'cyan')
    s.groupe()
    b0, b1, bt = m + d * 4.2, m + d * 28, m + d * 35
    for sg in (1, -1):
        w0, w1 = q * 2.5 * sg, q * 2.15 * sg
        for ep in (1, -1):
            n = e * 1.1 * ep
            s.quad(b0 + n, b1 + n * .8, b1 + w1, b0 + w0, 'lame').tri(b1 + n * .8, bt, b1 + w1, 'lame')
    for ep in (1, -1):
        s.cone(m + d * 6 + e * .75 * ep, m + d * 17 + e * .7 * ep, .55, .45, 'cyan')

    # Tête : visage, oreilles, mèches.
    s.groupe().cone(buste((0, 15, 0)), tete((0, 1, 0)), 2.6, 2.6, 'peau')
    s.groupe().boule(tete((0, 8.2, 0)), (8.6, 8.8, 8.3), 'peau', tete.R).boule(tete((0, 4.6, -1.8)), (6.0, 4.6, 6.0), 'peau', tete.R)
    for c in (1, -1):
        s.groupe().boule(tete((c * 8.7, 6.6, .8)), (1.3, 2.3, 1.7), 'peau', tete.R)
    # Chevelure : calotte, puis mèches une à une.
    s.groupe().boule(tete((0, 10.6, 1.7)), (9.9, 9.0, 9.3), 'cheveu', tete.R)
    vt = tete.R.T @ base.d(vent)
    def meche(pts, r0, r1=.35, souple=0.0):
        n = len(pts) - 1
        q = [tete(np.array(pt, float) + vt * souple * (i / n) ** 1.6 * 4 + np.array([np.sin(ph + pt[0]) * souple * i / n * .8, 0, 0])) for i, pt in enumerate(pts)]
        s.groupe().ligne(q, r0, r1, 'cheveu')
    #   frange
    meche([(1.0, 18.6, -4.6), (3.6, 16.6, -8.2), (4.6, 12.4, -9.6)], 2.6)
    meche([(-1.0, 18.8, -4.6), (-1.9, 16.8, -8.8), (-.4, 11.6, -10.4)], 2.8)
    meche([(-2.6, 18.0, -4.0), (-5.4, 15.8, -7.4), (-5.0, 12.2, -9.0)], 2.5)
    meche([(3.4, 17.8, -3.4), (6.8, 14.8, -6.4), (7.6, 10.8, -7.2)], 2.5)
    #   côtés, jusqu'à la mâchoire
    meche([(-7.6, 14.2, -1.6), (-9.6, 9.4, -2.2), (-8.8, 2.8, -2.0)], 2.3, .4, .25)
    meche([(7.6, 14.2, -1.6), (9.6, 9.4, -2.2), (8.8, 2.8, -2.0)], 2.3, .4, .25)
    #   épis du sommet
    meche([(0, 17.6, 0), (2.0, 21.4, .6), (5.4, 22.6, 2.6)], 3.0, .4, .15)
    meche([(-2, 17.6, 1), (-4.4, 21.0, 2.0), (-8.0, 21.4, 4.6)], 3.0, .4, .15)
    meche([(5, 15.6, 2), (9.0, 17.4, 4.2), (12.2, 16.2, 7.0)], 2.8, .4, .2)
    meche([(-5, 15.6, 2), (-9.6, 16.0, 5.0), (-12.4, 13.6, 8.0)], 2.8, .4, .2)
    #   nuque
    for x, y, zf in ((-7.6, 8, 5.4), (-3.6, 7, 8.8), (0.6, 7, 9.6), (4.4, 7, 8.6), (7.8, 8, 5.2)):
        meche([(x, y + 4, zf * .82), (x * 1.12, y - 2.5, zf * 1.12), (x * 1.0, y - 9.5, zf * 1.02 + 1.0)], 3.1, .5, .55)
    #   longue queue de cheval nouée d'or
    n0 = np.array([0, 12.5, 10.4])
    s.groupe().boule(tete(n0), 2.3, 'or')
    pts = [tete(n0)]
    for i in range(1, 6):
        o = vent * i * 3.1 + np.array([np.sin(ph + i * .8) * i * .5, -i * (4.3 - 1.7 * min(1.3, np.linalg.norm(vent))) + 2.0, 1.4 * min(i, 2)])
        pts.append(tete(n0) + base.d(o))
    for dx in (-1.3, 1.3):
        s.groupe().ligne([q + base.d((dx * min(i, 2) * .7, 0, 0)) for i, q in enumerate(pts)], 2.7, .6, 'cheveu')
    # Visage.
    fe = g('ferme', False)
    for c in (1, -1):
        s.tampon(tete((c * 3.7, 6.7, -7.7)), tete.d((c * .34, 0, -1)), oeil(-c, fe), P_OEIL, 3.4)
    s.tampon(tete((0, 1.9, -7.6)), tete.d((0, 0, -1)), g('bouche', ['mm']), P_OEIL, 3)
    return s


W, H, SOL = 168, 150, 48
S = lambda a: float(np.sin(a))


def cle(a, b, k):
    r = {}
    for n in set(a) | set(b):
        u, v = a.get(n, b.get(n)), b.get(n, a.get(n))
        if isinstance(u, (tuple, int, float)) and not isinstance(u, bool):
            if isinstance(u, tuple) and len(u) != len(v):  # pied avec ou sans inclinaison
                u, v = u + (0,) * (4 - len(u)), v + (0,) * (4 - len(v))
            r[n] = tuple(np.array(u, float) * (1 - k) + np.array(v, float) * k) if isinstance(u, tuple) else u * (1 - k) + v * k
        else:
            r[n] = u if k < .5 else v
    return r


def poses():
    a = {}
    # Garde : genoux fléchis, lame basse vers l'avant.
    garde = {'bas': -1.4, 'bassin': (0, -14, 0), 'buste': (-5, -10, 0), 'tete': (3, 18, 0), 'pd': (5.2, 0, 2.6), 'pg': (-4.2, 0, -2.6),
             'md': (9.0, 3.4, -5.6), 'lame': (.42, .80, -.52), 'plat': (.3, .5, .8), 'mg': (-8.2, 3.0, -4.6), 'vent': (.18, 0, .55)}
    a['repos'] = []
    for i in range(4):
        t = i / 4 * 2 * np.pi
        q = dict(garde); q.update(bas=-1.4 - .6 * S(t), phase=t, md=(9.0, 3.4 + .5 * S(t - .6), -5.6), mg=(-8.2, 3.0 + .5 * S(t - .6), -4.6), vent=(.18 + .08 * S(t), 0, .55 + .1 * S(t + 1)))
        a['repos'].append(q)
    a['course'] = []
    for i in range(8):
        t = i / 8 * 2 * np.pi
        def pied(u):
            c = S(u); l = max(0, np.cos(u))  # avance quand le pied est levé
            return (0, 6.5 * l + .6 * max(0, -c), -10.5 * c, 30 * l)
        d, e = pied(t), pied(t + np.pi)
        a['course'].append({'bas': -1.6 + 1.5 * abs(np.cos(t)), 'corps': (0, 0, 0), 'bassin': (-6, 9 * S(t), 0), 'buste': (-15, -16 * S(t), 0), 'tete': (15, 6 * S(t), 0),
                            'pd': (3.2,) + d[1:], 'pg': (-3.2,) + e[1:], 'md': (9.4, 2.2, 3.4 - 1.6 * S(t)), 'cd': (.6, .1, 1), 'lame': (.35, -.12, .95), 'plat': (0, 1, 0),
                            'mg': (-7.4, 5.4 - 1.0 * S(t), -5.0 - 4.2 * S(t)), 'vent': (0, .10, 1.45), 'phase': 2 * t})
    # Tailles : armé, passage, suite. La lame balaie l'horizontale.
    def coup(ang, haut, yaw, lean, pd, pg, vent, h2=None, tilt=0.0):
        r = np.radians(ang)
        m = (12.2 * np.sin(r) + 1.5, haut, -12.2 * np.cos(r) + .5)
        d = (np.sin(r + np.radians(tilt)), (h2 if h2 is not None else 0) / 10, -np.cos(r + np.radians(tilt)))
        return {'bas': -2.6, 'bassin': (0, yaw * .4, 0), 'buste': (lean, yaw * .7, 0), 'tete': (-lean * .7, -yaw * .85, 0), 'pd': pd, 'pg': pg, 'md': m, 'cd': (.5, -.5, .6),
                'lame': d, 'plat': (0, .15, 1) if abs(ang) > 60 else (1, 0, 0), 'mg': (-9.6, 7, 3.4), 'vent': vent, 'bouche': ['LL', 'rr']}
    a['taille1'] = [coup(128, 11, -44, 2, (6, 0, 5), (-4, 0, -3), (-.5, 0, .7), 3, 34), coup(84, 10, -26, -6, (6, 0, 6), (-4, 0, -5), (.6, .1, 1.1), 1, 30), coup(18, 8.5, 4, -10, (5.5, 0, 8), (-3.6, 0, -7), (1.1, .1, 1.0), -.6, 0),
                    coup(-58, 7.5, 34, -9, (5, 0, 8.5), (-3.4, 0, -7.4), (1.2, .1, .5), -1.2, -34), coup(-82, 7, 42, -6, (5, 0, 7.5), (-3.6, 0, -6.6), (.7, 0, .4), -1.4, -46)]
    a['taille2'] = [coup(-86, 9, 44, 0, (5, 0, 7), (-4, 0, -6), (.5, 0, .5), 1.5, -40), coup(-52, 10, 26, -6, (3.6, 0, 1), (-4.6, 0, 1), (-.4, .1, 1.0), 2, -24), coup(-6, 10.5, -4, -10, (3.4, 0, -6.6), (-5.2, 0, 7), (-1.1, .1, 1.0), 2.4, 0),
                    coup(66, 12, -32, -9, (3.4, 0, -7.4), (-5.4, 0, 8), (-1.2, .1, .5), 3.6, 30), coup(94, 13, -42, -5, (3.6, 0, -6.6), (-5.2, 0, 7), (-.7, 0, .4), 4.2, 42)]
    hautx = lambda y, z, l, lean, b, pd, pg, v, bouche=('LL', 'rr'): {'bas': b, 'bassin': (0, 0, 0), 'buste': (lean, -6, 0), 'tete': (-lean * .6, 6, 0), 'pd': pd, 'pg': pg, 'md': (3.0, y, z), 'mg': (-1.6, y - 1.2, z + .4), 'cd': (1, .2, -.1), 'cg': (-1, .2, -.1),
                                                                            'lame': l, 'plat': (0, 1, 1), 'vent': v, 'bouche': list(bouche)}
    a['taille3'] = [hautx(21, -4, (.1, .55, .85), 12, -2, (5, 0, 5), (-4, 0, -4), (0, -.2, .5)), hautx(23.5, -5, (.1, .8, .6), 14, 5, (4.6, 5, 5, -30), (-4, 5, -2, -10), (0, -.7, .6)), hautx(22, -9, (0, .95, -.35), 2, 6, (4.4, 5, 6, -30), (-3.6, 6, -4), (0, -.4, 1.0)),
                    hautx(8, -13, (0, -.1, -1), -22, -4.5, (4.6, 0, 9), (-4, 0, -9), (0, .9, 1.1)), hautx(4, -11.5, (0, -.38, -.92), -26, -6, (4.8, 0, 10), (-4, 0, -9.4), (0, .8, .8)), hautx(4.5, -11, (0, -.36, -.92), -21, -5, (4.8, 0, 9), (-4, 0, -8.6), (0, .3, .6))]
    a['fente'] = [{'bas': -4, 'bassin': (-6, -24, 0), 'buste': (-14, -26, 0), 'tete': (14, 44, 0), 'pd': (5, 0, 8), 'pg': (-4, 0, -5), 'md': (8.5, 7, 4), 'cd': (.6, .2, 1), 'lame': (-.1, .08, -1), 'plat': (0, 1, 0), 'mg': (-6, 8, -10), 'vent': (0, .1, 1.2)},
                  {'bas': -6, 'bassin': (-10, 26, 0), 'buste': (-26, 22, 0), 'tete': (30, -40, 0), 'pd': (4, 3, 15, -40), 'pg': (-4, 0, -12), 'md': (3, 13, -14), 'cd': (1, 0, 0), 'lame': (-.36, .36, -.9), 'plat': (0, 1, 0), 'mg': (-9, 7, 9), 'vent': (0, .3, 2.0), 'bouche': ['LL', 'rr']}]
    a['moulinet'] = [dict(coup(70, 8, -22, -4, (6, 0, 2), (-6, 0, -2), (-1.3, .5, .9), .4, 14), bas=-3.4)]
    a['esquive'] = [{'pos': (0, -1, 0), 'bas': -4 - i, 'bassin': (-26, 0, 0), 'buste': (-30, 6 - 12 * i, 0), 'tete': (44, 0, 0), 'pd': ((3.4, 2, 13, -40) if i == 0 else (3.4, 2, -5, 10)), 'pg': ((-3.4, 1, -7) if i == 0 else (-3.4, 3, 11, -40)), 'md': (9.6, 5, 6), 'cd': (.5, .4, 1),
                     'lame': (.22, .10, 1), 'plat': (0, 1, 0), 'mg': (-8.6, 6, 4 - 9 * i), 'vent': (0, .35, 2.1), 'phase': i * 2.5} for i in range(2)]
    a['touche'] = [{'bas': -2.5, 'bassin': (10, 0, 0), 'buste': (16 - 6 * i, 14, 6), 'tete': (12 - 5 * i, 8, -8), 'pd': (5.4, 0, 4), 'pg': (-5, 2 - 2 * i, -6, 14), 'md': (12.5, 6, -1), 'lame': (.85, -.25, -.4), 'plat': (0, 0, 1), 'mg': (-11.5, 8, -3), 'vent': (0, .2, -.6), 'ferme': True, 'bouche': ['LL', 'rr']} for i in range(2)]
    # Défaite : à genoux, puis à terre.
    k0 = dict(a['touche'][0]); gen = {'bas': -9.5, 'bassin': (0, 0, 0), 'buste': (-20, 0, 0), 'tete': (-22, 0, 0), 'pd': (4.4, 0, 9.5, -70), 'pg': (-4.4, 0, 9.5, -70), 'md': (7, 3, -10), 'lame': (.1, -.75, -.4), 'plat': (1, 0, 0), 'mg': (-6, 3, -7), 'vent': (0, 0, .4), 'ferme': True, 'bouche': ['mm']}
    ter = dict(gen, corps=(-78, 0, 0), pos=(0, 5.0, 10), bas=-4, buste=(-4, 0, 0), tete=(6, 26, 0), pd=(4.4, -2, 2, -40), pg=(-4.4, -2, 3, -40), md=(13, 14, -2), lame=(.9, .5, 0), mg=(-10, 16, -2), vent=(0, 0, .15))
    a['defaite'] = [k0, cle(k0, gen, .5), gen, dict(gen, bas=-10), cle(gen, ter, .45), ter, ter]
    a['victoire'] = []
    leve = {'bas': 0, 'buste': (3, 0, 0), 'tete': (6, 0, 0), 'pd': (4.6, 0, 1.5), 'pg': (-4.6, 0, -.5), 'md': (7, 24, -3), 'cd': (1, .1, 0), 'lame': (.05, 1, -.05), 'plat': (1, 0, 0), 'mg': (-9, 2, -1), 'vent': (.5, .2, .9), 'bouche': ['mm']}
    for i in range(7):
        q = cle(garde, leve, min(1, i / 3)); q['phase'] = i / 7 * 2 * np.pi; a['victoire'].append(q)
    # Incantation : lame dressée devant soi, main gauche ouverte ; puis lancer.
    a['charge'] = []
    for i in range(4):
        t = i / 4 * 2 * np.pi
        a['charge'].append({'bas': -3 + .4 * S(t), 'bassin': (0, -10, 0), 'buste': (2, -8, 0), 'tete': (0, 14, 0), 'pd': (6.2, 0, 3.4), 'pg': (-5.4, 0, -3.4), 'md': (7.2, 9.6, -8.0), 'lame': (.10, 1, -.12), 'plat': (1, 0, .2),
                            'mg': (-5.0, 8.4 + .5 * S(t), -10.4), 'vent': (.75 * S(t), .95, .55), 'phase': t})
    a['lance'] = [{'bas': -3.4, 'bassin': (0, 16, 0), 'buste': (-10, 18, 0), 'tete': (8, -30, 0), 'pd': (5, 0, 7), 'pg': (-4.6, 0, -7), 'md': (10.8, 6, 5), 'cd': (.6, 0, 1), 'lame': (.55, .1, .85), 'plat': (0, 1, 0), 'mg': (-3.6, 12.4, -13.4), 'cg': (-1, 0, 0), 'vent': (0, .4, 1.7), 'bouche': ['LL', 'rr']},
                  {'bas': -3, 'bassin': (0, 12, 0), 'buste': (-7, 14, 0), 'tete': (6, -22, 0), 'pd': (5, 0, 6), 'pg': (-4.6, 0, -6), 'md': (10.4, 5, 3), 'cd': (.6, 0, 1), 'lame': (.6, .2, .75), 'plat': (0, 1, 0), 'mg': (-4.4, 11.4, -12.6), 'cg': (-1, 0, 0), 'vent': (0, .2, 1.0)}]
    return a


def une(arg):
    nom, i, k, p = arg
    return (nom, i, k), heros(p).rendu(W, H, k, sol=SOL)


if __name__ == '__main__':
    A = poses(); dst = sys.argv[1]
    if len(sys.argv) > 2:  # aperçu : une planche agrandie
        if sys.argv[2] == 'tour':
            T = [('repos', 0, k) for k in range(8)]
        else:
            T = [(n, i, int(sys.argv[3]) if len(sys.argv) > 3 else 6) for n in sys.argv[2].split(',') for i in range(len(A[n]))]
        with ProcessPoolExecutor(4) as ex:
            L = [im for _, im in ex.map(une, [(n, i, k, A[n][i]) for n, i, k in T])]
        z = 3; cw, chh = 120 * z, 120 * z; cols = 4
        o = Image.new('RGBA', (cols * cw, -(-len(L) // cols) * chh), (46, 74, 54, 255))
        for j, im in enumerate(L):
            o.alpha_composite(im.crop((24, 14, 144, 134)).resize((cw, chh), 0), (j % cols * cw, j // cols * chh))
        o.convert('RGB').save(dst); sys.exit()
    with ProcessPoolExecutor(4) as ex:
        im = dict(ex.map(une, [(n, i, k, p) for n, l in A.items() for i, p in enumerate(l) for k in range(8)], chunksize=8))
    pl, pos = atlas({c: (v, W // 2, H - SOL) for c, v in im.items()})
    range_image(pl, f'{dst}/heros_hd.png')
    json.dump({'dirs': 8, 'anims': {n: [0, len(l)] for n, l in A.items()}, 'images': {n: [[pos[(n, i, k)] for k in range(8)] for i in range(len(l))] for n, l in A.items()}}, open(f'{dst}/heros_hd.json', 'w'), separators=(',', ':'))
    print(pl.size)
