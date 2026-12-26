"""Créatures du Bois des Lucioles, fracturé : voir vox.py. Usage : python3 creatures.py <dossier de sortie>"""
import json, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from vox import Modele, planche

S = lambda a: float(np.sin(a))


def champignon():
    m = Modele((40, 44, 40), 3)
    m.part('pied', (0, 0, 0)).tige((0, 3, 0), (0, 13, 0), 6.4, 5, 'f0dfc6').boule((-3.4, 1, -1), (2.8, 2, 3.4), 'b79a86').boule((3.4, 1, -1), (2.8, 2, 3.4), 'b79a86')
    for s in (-1, 1):
        m.boule((s * 2.8, 7.5, -6), (1.5, 2.2, 1.8), '1c1030', False, 0, peindre=True).boule((s * 2.8, 8, -6.4), (.8, .9, 1.6), 'ff7bf0', True, 0, peindre=True)
    m.boule((0, 4, -6), (1.8, .9, 1.8), '5a2a48', False, 0, peindre=True)
    m.part('chapeau', (0, 13, 0), 'pied').boule((0, 14, 1), (10.6, 9.6, 10.6), '7b3fb0')
    occ = m.parts['chapeau'][0]; occ &= m.Y >= 13
    m.boule((0, 13, 1), (9, 1.6, 9), 'c9a2d8')
    for c in [(-5, 20, -5), (4, 21, -4), (0, 17, -9), (-9, 16, 1), (8, 17, 2), (2, 22, 5), (-4, 19, 8), (9, 15, -5)]:
        m.boule(c, 2.4, 'f2dcff', peindre=True, var=0)
    a = {'marche': [], 'charge': [], 'bond': []}
    for sq, y, ch in [(0.86, 0, -1), (1.1, 2, 0), (1.12, 6, 1), (1.04, 8, 1), (1.06, 4, 2), (0.8, 0, -1)]:
        a['marche'].append({'pied': {'s': (2 - sq, sq, 2 - sq), 't': (0, y, 0)}, 'chapeau': {'t': (0, ch, 0)}})
    a['charge'] = [{'pied': {'s': (1.15, .8, 1.15), 'r': (10, 0, 0)}, '_eclat': 1}, {'pied': {'s': (1.24, .68, 1.24), 'r': (14, 0, 0)}, '_eclat': 1}]
    a['bond'] = [{'pied': {'s': (.88, 1.18, .88), 't': (0, 3, 0), 'r': (-24, 0, 0)}, 'chapeau': {'r': (-6, 0, 0)}, '_eclat': 1}]
    return 'champignon', m, 40, 40, a


def lapin():
    m = Modele((36, 36, 40), 4)
    m.part('corps', (0, 5, 2)).boule((0, 6, 2), (5, 5, 7), '8d6f63').boule((0, 5, 9), 2.4, 'd9c6b4')
    for i, (x, z) in enumerate([(-3, -1), (0, 0), (3, -1), (-3, 4), (0, 5), (3, 4), (-2, 8), (2, 8)]):
        m.tige((x, 9, z), (x * 1.6, 14, z + 2), 1.3, 0.4, '4f8a4a' if i % 2 else '7fb35a')
    m.part('tete', (0, 8, -4), 'corps').boule((0, 9, -6), (4, 4, 4), 'a08072').boule((0, 7, -9), (2, 1.6, 1.4), 'd9c6b4')
    for s in (-1, 1):
        m.tige((s * 2, 12, -5), (s * 4, 20, -2), 1.6, 1.0, 'a08072').tige((s * 2, 13, -6), (s * 4, 19, -3), .8, .5, 'd58aa0')
        m.boule((s * 3, 10, -9), 1.3, 'ff4d6a', True, 0)
    for n, x, z in (('p1', -3, -4), ('p2', 3, -4), ('p3', -3, 7), ('p4', 3, 7)):
        m.part(n, (x, 4, z), 'corps').tige((x, 4, z), (x, 1, z - 1), 1.8, 1.6, '6f554d')
    a = {'marche': []}
    for r, y, f, b in [(0, 0, 0, 0), (12, 3, 40, -40), (0, 6, 55, -55), (-10, 4, 10, -10), (-8, 1, -30, 35)]:
        a['marche'].append({'corps': {'r': (r, 0, 0), 't': (0, y, 0)}, 'p1': {'r': (f, 0, 0)}, 'p2': {'r': (f, 0, 0)}, 'p3': {'r': (b, 0, 0)}, 'p4': {'r': (b, 0, 0)}, 'tete': {'r': (-r, 0, 0)}})
    a['charge'] = [{'corps': {'s': (1.1, .8, .95), 'r': (-8, 0, 0)}, '_eclat': 1}]
    a['bond'] = [{'corps': {'r': (10, 0, 0), 't': (0, 5, 0), 's': (.95, .95, 1.15)}, 'p1': {'r': (70, 0, 0)}, 'p2': {'r': (70, 0, 0)}, 'p3': {'r': (-65, 0, 0)}, 'p4': {'r': (-65, 0, 0)}, '_eclat': 1}]
    return 'lapin', m, 40, 36, a


def feu_follet():
    m = Modele((36, 44, 36), 5)
    m.part('corps', (0, 14, 0)).boule((0, 14, 0), (7, 8, 7), 'ffc94d', True, .04).tige((0, 18, 0), (1, 28, 1), 5, .8, 'ff9d3c', True).tige((-3, 18, 0), (-5, 24, 0), 3, .6, 'ffb14a', True).tige((3, 18, 1), (6, 23, 1), 3, .6, 'ffb14a', True)
    m.boule((0, 13, -2), (5, 5, 5.6), 'fff1b8', True, .02)
    for s in (-1, 1):
        m.boule((s * 2.6, 14, -7), (1.4, 2.2, 1.6), '4a1c50', False, 0)
    m.boule((0, 10, -7), (1.6, 1.0, 1.6), '4a1c50', False, 0)
    m.part('eclats', (0, 14, 0))
    for i in range(3):
        t = i * 2.094
        m.boule((11 * np.cos(t), 13 + i * 2, 11 * np.sin(t)), 1.7, 'fff1b8', True, 0)
    a = {'marche': [], 'charge': [], 'bond': []}
    for i in range(6):
        t = i / 6 * 2 * np.pi
        a['marche'].append({'corps': {'t': (0, 3 + 1.6 * S(t), 0), 's': (1 + .05 * S(t), 1 - .05 * S(t), 1)}, 'eclats': {'r': (0, i * 20, 0), 't': (0, 3 + 1.5 * S(t + 1), 0)}})
    a['charge'] = [{'corps': {'t': (0, 4, 0), 's': (1.15, .9, 1.15)}, 'eclats': {'r': (0, 30, 0), 's': (.75, 1, .75)}, '_eclat': 1}, {'corps': {'t': (0, 5, 0), 's': (1.24, .84, 1.24)}, 'eclats': {'r': (0, 70, 0), 's': (.5, 1, .5)}, '_eclat': 1.4}]
    a['bond'] = [{'corps': {'t': (0, 4, 0), 's': (.86, 1.2, .86)}, 'eclats': {'s': (1.25, 1, 1.25)}, '_eclat': 1.4}]
    return 'feu_follet', m, 40, 42, a


def pixie():
    m = Modele((48, 44, 36), 6)
    m.part('corps', (0, 14, 0)).tige((0, 9, 0), (0, 15, 0), 2.6, 3.4, '4a2f70').tige((0, 9, 0), (0, 4, 1), 3.2, .8, '5d3d8c')
    m.tige((-3, 14, 0), (-5, 9, -3), 1.2, .9, '6a4a96').tige((3, 14, 0), (5, 9, -3), 1.2, .9, '6a4a96')
    m.part('tete', (0, 17, 0), 'corps').boule((0, 20, 0), (5.4, 5, 5), 'c8a6e8').boule((0, 22.6, 2), (5.8, 4.4, 4.8), '2c1744')
    m.tige((-3, 23, 0), (-6, 28, 2), 1.3, .4, '241338').tige((3, 23, 0), (6, 28, 2), 1.3, .4, '241338')
    for s in (-1, 1):
        m.boule((s * 2.3, 19.4, -4.6), (1.4, 2, 1.4), 'ff3fd0', True, 0)
    for n, s in (('ag', -1), ('ad', 1)):
        m.part(n, (s * 1.5, 14, 2), 'corps')
        m.boule((s * 9, 19, 3), (7.6, 5.4, .9), 'a06af0', True, .08).boule((s * 7, 11, 3), (5.4, 4, .9), '6f49c8', True, .08)
        m.boule((s * 10, 19, 3), (4, 2.6, 1), 'd9b8ff', True, .05, peindre=True)
    a = {'marche': [], 'charge': [], 'bond': []}
    for i, w in enumerate((0, 38, 55, 24)):
        a['marche'].append({'corps': {'t': (0, 4 + (1 if i in (1, 2) else 0), 0), 'r': (-8, 0, 0)}, 'ag': {'r': (0, -w, 0)}, 'ad': {'r': (0, w, 0)}})
    a['charge'] = [{'corps': {'t': (0, 5, 0), 'r': (12, 0, 0)}, 'ag': {'r': (0, -60, 0)}, 'ad': {'r': (0, 60, 0)}, '_eclat': 1}] * 1 + [{'corps': {'t': (0, 6, 0), 'r': (16, 0, 0)}, 'ag': {'r': (0, -70, 0)}, 'ad': {'r': (0, 70, 0)}, '_eclat': 1.5}]
    a['bond'] = [{'corps': {'t': (0, 4, 0), 'r': (-18, 0, 0)}, 'ag': {'r': (0, 10, 0)}, 'ad': {'r': (0, -10, 0)}, '_eclat': 1}]
    return 'pixie', m, 48, 44, a


def dryade():
    m = Modele((44, 56, 40), 7)
    m.part('corps', (0, 12, 0))
    for i in range(9):
        t = i / 9 * 2 * np.pi
        m.ligne([(2.5 * np.cos(t), 14, 2.5 * np.sin(t)), (5 * np.cos(t), 7, 5 * np.sin(t)), (7.5 * np.cos(t + .3), 1, 7.5 * np.sin(t + .3))], 2.4, 1.0, '5a4632' if i % 2 else '6d5a3a')
    m.tige((0, 13, 0), (0, 23, 0), 3, 3.6, '6f8a4c').boule((0, 20, -2), (3, 3, 2), '86a45a')
    m.boule((0, 17, -3), 1.6, 'ff5fe0', True, 0)
    m.part('tete', (0, 25, 0), 'corps').boule((0, 28, 0), (4, 4.4, 4), 'a8c07a').boule((0, 30, 1.6), (5.2, 4.4, 4.6), '3f6b3c', rugueux=.35, pas=2)
    m.tige((0, 30, 3), (0, 16, 5), 4, 1.4, '3f6b3c').points(12, 'e88ad8', True)
    for s in (-1, 1):
        m.boule((s * 1.8, 28, -4), (1, 1.3, 1), 'ff5fe0', True, 0)
        m.ligne([(s * 2, 33, 0), (s * 5, 38, 0), (s * 5, 43, 1)], 1.2, .5, '6d5a3a').tige((s * 5, 38, 0), (s * 9, 41, -1), .9, .4, '6d5a3a')
    for n, s in (('bg', -1), ('bd', 1)):
        m.part(n, (s * 4, 22, 0), 'corps').ligne([(s * 4, 22, 0), (s * 7, 16, -1), (s * 7, 10, -3)], 1.6, 1.0, '86a45a').boule((s * 7, 9, -3), 1.6, '6d5a3a')
    a = {'marche': [], 'charge': [], 'bond': []}
    for i in range(6):
        t = i / 6 * 2 * np.pi
        a['marche'].append({'corps': {'r': (0, 5 * S(t), 2.5 * S(t)), 't': (0, .8 * S(2 * t), 0)}, 'bg': {'r': (14 * S(t), 0, 0)}, 'bd': {'r': (-14 * S(t), 0, 0)}})
    a['charge'] = [{'bg': {'r': (60, 0, -30)}, 'bd': {'r': (60, 0, 30)}, 'tete': {'r': (10, 0, 0)}, '_eclat': 1}, {'bg': {'r': (120, 0, -40)}, 'bd': {'r': (120, 0, 40)}, 'tete': {'r': (18, 0, 0)}, '_eclat': 1.4}]
    a['bond'] = [{'corps': {'t': (0, 2, 0)}, 'bg': {'r': (150, 0, -50)}, 'bd': {'r': (150, 0, 50)}, 'tete': {'r': (24, 0, 0)}, '_eclat': 1.6}]
    return 'dryade', m, 48, 56, a


def cerf():
    m = Modele((64, 80, 72), 8)
    m.part('corps', (0, 24, 2)).boule((0, 25, 2), (9, 9, 15), '5b3d33').boule((0, 27, -9), (8.4, 9.4, 8), '6b4739').boule((0, 20, -6), (6, 5, 10), '8a6350')
    m.boule((0, 30, 0), (6, 6, 14), '2e5a40', rugueux=.5, pas=3).points(26, 'ff5fe0', True, 28)
    m.tige((0, 26, 16), (0, 22, 20), 3, 1.6, 'd9c6b4')
    m.part('cou', (0, 30, -12), 'corps').tige((0, 28, -12), (0, 41, -18), 6.4, 4.6, '6b4739').tige((0, 30, -17), (0, 38, -21), 3.6, 2.6, 'd9c6b4')
    m.part('tete', (0, 42, -18), 'cou').boule((0, 43, -20), (4.8, 4.8, 6), '6b4739').tige((0, 42, -23), (0, 40, -30), 3.6, 2.6, '7d5545').boule((0, 41, -32), (2, 1.6, 1.4), '1c1020')
    for s in (-1, 1):
        m.boule((s * 4.2, 44, -23), (1.2, 1.5, 1.7), 'ff5fe0', True, 0).tige((s * 4, 46, -17), (s * 10, 47, -15), 1.8, .8, '8a6350')
        b = [(s * 3, 47, -18), (s * 9, 53, -16), (s * 14, 61, -15), (s * 13, 70, -18)]
        m.ligne(b, 1.9, .9, 'e6d3ae')
        for q, e in ((b[1], (s * 5, 61, -21)), (b[2], (s * 20, 66, -18)), (b[2], (s * 8, 68, -21)), (b[1], (s * 16, 54, -19))):
            m.tige(q, e, 1.2, .5, 'e6d3ae')
            m.boule(e, 1.3, 'ff5fe0', True, 0)
    for n, x, z in (('p1', -5, -10), ('p2', 5, -10), ('p3', -5, 13), ('p4', 5, 13)):
        m.part(n, (x, 21, z), 'corps').tige((x, 21, z), (x, 11, z + (1 if z > 0 else 0)), 3.6, 2, '5b3d33').tige((x, 11, z), (x, 2, z - 1), 1.9, 1.7, '4a312a').boule((x, 1, z - 1), (2.2, 1.8, 2.6), '1c1020')
    a = {'marche': [], 'charge': [], 'bond': [], 'cri': []}
    for i in range(6):
        t = i / 6 * 2 * np.pi
        a['marche'].append({'corps': {'t': (0, S(2 * t), 0)}, 'p1': {'r': (26 * S(t), 0, 0)}, 'p4': {'r': (26 * S(t), 0, 0)}, 'p2': {'r': (-26 * S(t), 0, 0)}, 'p3': {'r': (-26 * S(t), 0, 0)}, 'cou': {'r': (4 * S(2 * t), 0, 0)}})
    a['charge'] = [{'cou': {'r': (-42, 0, 0)}, 'tete': {'r': (-20, 0, 0)}, 'p1': {'r': (30, 0, 0)}, '_eclat': 1}, {'cou': {'r': (-50, 0, 0)}, 'tete': {'r': (-22, 0, 0)}, 'corps': {'r': (-4, 0, 0)}, 'p1': {'r': (-14, 0, 0)}, '_eclat': 1.5}]
    for r, y, f, b in [(8, 3, 50, -50), (0, 5, 20, -15), (-8, 2, -40, 45), (0, 1, -10, 10)]:
        a['bond'].append({'corps': {'r': (r, 0, 0), 't': (0, y, 0)}, 'cou': {'r': (-46, 0, 0)}, 'tete': {'r': (-18, 0, 0)}, 'p1': {'r': (f, 0, 0)}, 'p2': {'r': (f * .8, 0, 0)}, 'p3': {'r': (b, 0, 0)}, 'p4': {'r': (b * .8, 0, 0)}, '_eclat': 1})
    a['cri'] = [{'corps': {'r': (14, 0, 0), 't': (0, 2, 0)}, 'cou': {'r': (18, 0, 0)}, 'tete': {'r': (14, 0, 0)}, 'p1': {'r': (40, 0, 0)}, 'p2': {'r': (55, 0, 0)}, '_eclat': 1.5}]
    return 'cerf', m, 88, 92, a


def fleur():
    m = Modele((40, 44, 40), 9)
    m.part('tige', (0, 0, 0)).ligne([(0, 0, 0), (2, 7, 0), (0, 15, 0)], 2.2, 1.6, '3f6b3c')
    for s in (-1, 1):
        m.boule((s * 6, 3, 0), (6, 1.6, 3), '4f8a4a').boule((0, 3, s * 5), (3, 1.4, 5), '4f8a4a')
    m.part('fleur', (0, 16, 0), 'tige')
    for i in range(7):
        t = i / 7 * 2 * np.pi
        m.boule((6.5 * np.cos(t), 19, 6.5 * np.sin(t)), (4.4, 2.2, 4.4), 'e0529c' if i % 2 else 'c23a86').boule((8 * np.cos(t), 20.4, 8 * np.sin(t)), (2, 1.2, 2), 'ff9ad0', peindre=True)
    m.boule((0, 21, 0), (4.4, 4, 4.4), 'ffd860', True, .06)
    a = {'marche': [{'tige': {'r': (0, 0, 4 * S(i / 4 * 2 * np.pi))}, 'fleur': {'s': (1 + .05 * S(i / 4 * 6.28),) * 3}} for i in range(4)]}
    return 'fleur', m, 40, 40, a


def sylvarche():
    m = Modele((150, 150, 90), 10)
    ec, ef, ecl = '5a3f33', '41292a', '7a5a42'
    m.part('racines', (0, 0, 0))
    for i in range(13):
        t = i / 13 * 2 * np.pi + .1
        r = 30 + 7 * S(i * 2.3)
        c, s = np.cos(t), np.sin(t)
        m.ligne([(8 * c, 14, 7 * s), (17 * c, 6, 14 * s), (r * c, 2, r * .8 * s), ((r + 9) * np.cos(t + .22), 0, (r + 9) * .8 * np.sin(t + .22))], 6.5, 1.2, ec if i % 2 else ef)
    m.part('tronc', (0, 8, 0))
    m.ligne([(0, 6, 0), (1, 26, 0), (-1, 48, 1), (0, 66, 2)], 16, 13, ec, var=.09)
    for i in range(16):
        t = i / 16 * 2 * np.pi
        c, s = np.cos(t), np.sin(t)
        m.ligne([(16 * c, 5, 16 * s), (14.6 * np.cos(t + .15), 30, 14.6 * np.sin(t + .15)), (13.4 * np.cos(t - .05), 62, 13.4 * np.sin(t - .05))], 1.9, 1.5, ecl if i % 2 else ef)
    # Visage : arcades, yeux, bouche béante où bat le Nexus.
    for s in (-1, 1):
        m.tige((s * 3, 44, -14), (s * 11, 49, -10), 2.8, 2.2, ecl)
        m.boule((s * 6.5, 40, -13), (4, 3.8, 3.4), '1a0c1e', False, 0).boule((s * 6.2, 40, -15), (2.2, 2.4, 2.2), 'ff5fe0', True, 0).boule((s * 6.2, 40.5, -16.4), (1, 1.2, 1), 'ffe6ff', True, 0)
    m.tige((0, 40, -14), (0, 33, -17), 1.8, 2.8, ecl)
    m.boule((0, 24, -13), (7.5, 6, 4.4), '1a0c1e', False, 0).boule((0, 23, -14), (4.6, 3.4, 3.6), 'c23ae0', True, .1).boule((0, 23, -16), (2, 1.6, 2), 'ffd0ff', True, 0)
    for x in (-5, -2, 2, 5):
        m.tige((x, 30, -16), (x * .9, 26.5, -17), 1.3, .4, 'd9c6a4').tige((x, 17.5, -16), (x * .9, 20.5, -17), 1.3, .4, 'd9c6a4')
    # Fractures lumineuses dans l'écorce.
    for p in ([(9, 58, -12), (6, 52, -14), (9, 47, -14)], [(-10, 34, -13), (-12, 26, -12), (-9, 18, -14)], [(11, 30, -13), (13, 20, -12), (10, 10, -14)]):
        m.ligne(p, 1.1, .8, 'ff8af0', lum=True)
    for n, s in (('brasG', -1), ('brasD', 1)):
        m.part(n, (s * 12, 56, 0), 'tronc')
        m.ligne([(s * 10, 54, 0), (s * 27, 56, -4), (s * 38, 43, -9), (s * 40, 27, -13)], 6.4, 4.4, ec, var=.09)
        for k in range(4):
            e = (s * (34 + k * 4), 13 - (k % 2) * 2, -17 + k * 2.4)
            m.ligne([(s * 40, 28, -13), (s * (36 + k * 3), 20, -16 + k * 2), e], 2.4, .8, ef)
        m.ligne([(s * 26, 58, -3), (s * 34, 66, -2), (s * 36, 74, -4)], 2.4, .8, ec).boule((s * 34, 70, -2), (8, 6, 7), '2f6a44', rugueux=.6, pas=3).points(14, 'ff9ae8', True)
    m.part('ramure', (0, 66, 2), 'tronc')
    for x, y, z, r, c in [(0, 92, 4, 29, '24543c'), (-26, 84, 2, 21, '2a5f40'), (26, 85, 2, 21, '2a5f40'), (-13, 104, 6, 20, '34724a'), (14, 105, 5, 20, '34724a'), (0, 82, -14, 20, '2f6a44'), (-17, 90, -15, 15, '3f8052'), (18, 92, -14, 15, '3f8052'), (0, 113, 4, 15, '4a9058')]:
        m.boule((x, y, z), (r, r * .74, r * .82), c, rugueux=.42, pas=5, var=.1)
    m.points(330, 'ff8af0', True).points(200, 'b06af0', True).points(300, '6fb35c')
    for x, z in ((-30, -6), (-20, -18), (22, -18), (32, -4)):
        m.ligne([(x, 76, z), (x + 1, 66, z), (x - 1, 58 - abs(x) % 7, z)], 1.1, .6, '4a9058')
    a = {'repos': [], 'frappe': [], 'cri': [], 'balaye': []}
    for i in range(6):
        t = i / 6 * 2 * np.pi
        a['repos'].append({'tronc': {'r': (0, 0, 1.2 * S(t))}, 'ramure': {'r': (0, 0, 1.8 * S(t - .7)), 's': (1 + .012 * S(t),) * 3}, 'brasG': {'r': (3 * S(t), 0, 3 * S(t))}, 'brasD': {'r': (3 * S(t + 1), 0, 3 * S(t + 1))}})
    a['frappe'] = [{'brasG': {'r': (45, 0, -34)}, 'brasD': {'r': (45, 0, 34)}, 'tronc': {'r': (5, 0, 0)}, '_eclat': .6}, {'brasG': {'r': (96, 0, -52)}, 'brasD': {'r': (96, 0, 52)}, 'tronc': {'r': (8, 0, 0)}, 'ramure': {'r': (4, 0, 0)}, '_eclat': 1.4}, {'brasG': {'r': (-6, 0, 12)}, 'brasD': {'r': (-6, 0, -12)}, 'tronc': {'r': (-8, 0, 0), 't': (0, -3, 0)}, 'ramure': {'r': (-6, 0, 0)}, '_eclat': 1.4}, {'brasG': {'r': (0, 0, 6)}, 'brasD': {'r': (0, 0, -6)}, 'tronc': {'r': (-4, 0, 0), 't': (0, -1, 0)}}]
    a['cri'] = [{'brasG': {'r': (20, 0, -60)}, 'brasD': {'r': (20, 0, 60)}, 'tronc': {'r': (6, 0, s)}, 'ramure': {'s': (1.05,) * 3, 'r': (0, 0, -2 * s)}, '_eclat': 1.8} for s in (-1.5, 1.5)]
    a['balaye'] = [{'brasG': {'r': (30, -30, -30)}, 'tronc': {'r': (0, 10, 2)}, '_eclat': 1}, {'brasG': {'r': (20, 60, 10)}, 'tronc': {'r': (-4, -12, -3)}, '_eclat': 1}]
    return 'sylvarche', m, 176, 150, a


TOUS = [champignon, lapin, feu_follet, pixie, dryade, cerf, fleur, sylvarche]


def fabrique(i):
    nom, m, w, h, a = TOUS[i]()
    seul = nom in ('sylvarche', 'fleur')
    img, idx = planche(m, w, h, a, 1 if seul else 8, sol=(16 if nom == 'sylvarche' else 5 if nom == 'cerf' else 4))
    img.save(f'{sys.argv[1]}/{nom}.png')
    return nom, {'w': w, 'h': h, 'dirs': 1 if seul else 8, 'sol': 16 if nom == 'sylvarche' else 5 if nom == 'cerf' else 4, 'anims': idx}


if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex:
        meta = dict(ex.map(fabrique, range(len(TOUS))))
    json.dump(meta, open(f'{sys.argv[1]}/creatures.json', 'w'), indent=1)
    print({k: (v['w'], v['h']) for k, v in meta.items()})
