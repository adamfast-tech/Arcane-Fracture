"""Compose et joue les musiques : trois combats (combat, electro, taiko), chacun avec sa version calme de même tempo pour
enchaîner sans couture, boss, titre, havre (le village), final (le Cœur de l'Écho). Tout est original. Usage : python3 musique.py <dossier> [combat electro taiko boss titre havre final]"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from base import SR, ecrase, ecrit, filtre, joue, salle, sature

R = np.random.default_rng(3)


class Piste:
    def __init__(self):
        self.n = []

    def __call__(self, t, d, h, v=.8, flou=.006):
        for x in (h if isinstance(h, (list, tuple)) else [h]):
            self.n.append((max(0, t + R.normal() * flou), d, x, float(np.clip(v + R.normal() * .03, .05, 1))))

    def suite(self, t, notes, v=.8, tr=0, tenu=.95):
        """notes : (hauteur ou None, durée)."""
        for h, d in notes:
            if h is not None: self(t, d * tenu, h + tr, v)
            t += d


def boucle(p, total):
    """Deux tours : on gardera le second, qui commence avec les résonances du premier."""
    return [(t + k * total, d, h, v) for k in range(2) for t, d, h, v in p.n]


def scie(notes, bpm, total, coupe=(300, 2600), chute=.16, ecart=.006, sub=.0, tenu=False):
    """Synthé : trois scies désaccordées dans un filtre qui se referme à chaque note."""
    n = int(2 * total * 60 / bpm * SR) + SR; o = np.zeros((n, 2)); cache = {}
    for t, d, h, v in notes:
        cle = (h, round(d, 2)); L = int((d * 60 / bpm + .05) * SR)
        if cle not in cache:
            u = np.arange(L) / SR; f = 440 * 2 ** ((h - 69) / 12); s = [2 * ((f * (1 + e) * u + q) % 1) - 1 for e, q in ((-ecart, .1), (0, .5), (ecart, .8))]
            x = np.stack([s[0] + .7 * s[1], s[2] + .7 * s[1]], -1) / 2 + sub * np.sin(np.pi * f * u)[:, None]
            env = np.exp(-u / chute) if not tenu else np.ones(L); env *= np.minimum(1, u / .003) * np.clip((L - np.arange(L)) / (.03 * SR), 0, 1)
            clair, sombre = filtre(x, None, coupe[1]), filtre(x, None, coupe[0]); k = np.exp(-u / (chute * .5))[:, None]
            cache[cle] = (clair * k + sombre * (1 - k)) * env[:, None]
        i = int(t * 60 / bpm * SR); x = cache[cle]; o[i:i + len(x)] += x[:max(0, n - i)] * v
    return o


def frappes(notes, bpm, total, son):
    n = int(2 * total * 60 / bpm * SR) + SR; o = np.zeros(n)
    for t, _, _, v in notes:
        i = int(t * 60 / bpm * SR); o[i:i + len(son)] += son[:max(0, n - i)] * v
    return np.stack([o, o], -1)


def grosse_caisse():
    u = np.arange(int(.28 * SR)) / SR; f = 52 + 190 * np.exp(-u / .018)
    return sature(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-u / .085) + .5 * filtre(R.normal(size=len(u)), 1500, 7000) * np.exp(-u / .004), 2)


def caisse_claire():
    u = np.arange(int(.3 * SR)) / SR
    return sature(.7 * np.sin(2 * np.pi * np.cumsum(185 + 160 * np.exp(-u / .012)) / SR) * np.exp(-u / .06) + .9 * filtre(R.normal(size=len(u)), 900, 9500) * np.exp(-u / .075), 2.2)


def monte(bpm, total, fins, duree):
    """Souffle qui monte jusqu'aux temps indiqués."""
    n = int(2 * total * 60 / bpm * SR) + SR; o = np.zeros((n, 2)); L = int(duree * 60 / bpm * SR); u = np.arange(L) / L
    for f in fins:
        for k in range(2):
            i = int((f + k * total) * 60 / bpm * SR) - L; x = R.normal(size=(L, 2)); o[i:i + L] += (filtre(x, 500, 2500) * (1 - u[:, None]) + filtre(x, 2500, 11000) * u[:, None]) * (u ** 3)[:, None]
    return o


def finit(pistes, bpm, total, chemin, lufs, q=3):
    """Mélange, ne garde que le second tour, compresse, met au niveau voulu."""
    a = int(round(total * 60 / bpm * SR)); m = np.zeros((2 * a, 2))
    for x, g in pistes:
        x = x[:2 * a]; r = np.sqrt((x[a:] ** 2).mean()) + 1e-9; m[:len(x)] += x / r * g
    m = filtre(m, 32, None); m /= np.abs(m).max(); m = ecrase(m, .24, 1.8, .005, .15); m = sature(m / np.abs(m).max(), 1.4)
    f = int(.05 * SR); w = np.linspace(0, 1, f)[:, None]; m[-f:] = m[-f:] * (1 - w) + m[a - f:a] * w; m = m[a:]  # couture : la fin rejoint ce qui précède le début
    ecrit(m, chemin + '.brut.ogg', 9)
    e = subprocess.run(['ffmpeg', '-hide_banner', '-i', chemin + '.brut.ogg', '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
    v = float(e.split('I:')[-1].split('LUFS')[0]); subprocess.run(['rm', chemin + '.brut.ogg'])
    g = min(10 ** ((lufs - v) / 20), .97 / np.abs(m).max()); ecrit(m * g, chemin, q); print(chemin.split('/')[-1], f'{len(m)/SR:.1f} s, {v + 20*np.log10(g):.1f} LUFS')


def tout(l, bpm, tot):
    """Joue les pistes échantillonnées en parallèle, toutes à la même longueur."""
    n = int(2 * tot * 60 / bpm * SR) + SR
    def une(a):
        p, prog, tam, pan = a; x = joue(boucle(p, tot), bpm, prog, tam, pan)[:n]; return np.pad(x, ((0, n - len(x)), (0, 0)))
    with ThreadPoolExecutor(4) as ex:
        return list(ex.map(une, l))


MIN, MAJ = (0, 3, 7), (0, 4, 7)
THEME = [(74, 1.5), (77, .5), (82, 1), (81, 1), (79, 1.5), (81, .5), (79, 1), (76, 1), (77, 3), (76, .5), (74, .5), (81, 2.5), (79, .5), (77, .5), (76, .5),
         (74, 1.5), (77, .5), (82, 1), (84, 1), (84, 1.5), (82, .5), (81, 1), (79, 1), (81, 2), (77, 1), (84, 1), (85, 3), (81, .5), (76, .5)]
ACC_THEME = [(46, MAJ), (48, MAJ), (50, MIN), (50, MIN), (46, MAJ), (48, MAJ), (41, MAJ), (45, MAJ)]
RIFF = [0, 0, None, 0, 0, None, 3, None, 0, 0, None, 0, 6, 5, 3, 1]


def accord(r, q, bas=57):
    """Notes de l'accord, rangées au-dessus de « bas »."""
    return sorted(((r + i - bas) % 12) + bas for i in q)


def batterie(k, c, ch, cr, t, genre, v=1.):
    """Une mesure. k grosse caisse, c caisse claire, ch charleston et toms, cr cymbales."""
    G = {'riff': (0, .75, 1.5, 2, 2.75, 3.5), 'double': [i / 4 for i in range(16) if i % 4 != 2], 'droit': (0, 1.5, 2, 2.5), 'demi': (0, 2.75)}[genre]
    for x in G: k(t + x, .2, 36, (.95 if x in (0, 2) else .78) * v, .002)
    for x in ((1, 3) if genre != 'demi' else (2,)): c(t + x, .2, 38, .95 * v, .002)
    if genre in ('riff', 'double'): c(t + 2.25, .1, 38, .22 * v)
    for i in range(8): ch(t + i / 2, .2, 42 if genre != 'double' else 51, (.72 if i % 2 == 0 else .45) * v)


def roulement(c, ch, t, v=.9):
    """Un temps et demi de toms qui descendent."""
    for i, h in enumerate((50, 50, 47, 47, 45, 43)): ch(t + i / 4, .2, h, v * (.75 + .05 * i))


def combat(dst):
    bpm, mes = 164, 36; tot = mes * 4
    gui, bas, ost, lead, cho, cui, k, c, ch, cr, tai, nap, vcl, har = (Piste() for _ in range(14))
    A = [50] * 4 + [50, 50, 51, 50]; E = [50, 50, 51, 50, 55, 55, 58, 57]
    def riff(t0, rac, fort):
        for m, r in enumerate(rac):
            t = t0 + 4 * m
            for i, x in enumerate(RIFF):
                if x is None: continue
                acc = i in (0, 6, 12); h = r - 12 + x
                gui(t + i / 4, .22 if not acc else .4, [h, h + 7] if acc else h, .98 if acc else .74, .003); bas(t + i / 4, .22, h - 12, .9 if acc else .7, .002)
            cr(t, 2, 49, .8) if m % 4 == 0 else None
            batterie(k, c, ch, cr, t, 'riff' if not fort else 'double')
            if m % 4 == 3: roulement(c, ch, t + 2.5)
            for i in range(16): ost(t + i / 4, .2, r + 24 + (0, 7, 12, 7, 15, 12, 7, 12)[i % 8] + (r in (51, 57, 58) and i % 8 == 4) - (12 if r > 53 else 0), .85 if i % 16 in (0, 3, 6, 8, 11, 14) else .5)
            for x in (0, .75, 1.5, 2.5): tai(t + x, .5, 41 if x else 36, .85 if x == 0 else .6)
            nap(t, 3.9, accord(r, MIN if r not in (51, 57, 58) else MAJ, 53), .55)
    def theme(t0, plein):
        for m, (r, q) in enumerate(ACC_THEME):
            t = t0 + 4 * m; a = accord(r, q, 57); g = r if r >= 45 else r
            for x, d in ((0, 1.4), (1.5, .45), (2, .9), (3, .45), (3.5, .45)): gui(t + x, d, [g - 12 if g > 47 else g, (g - 12 if g > 47 else g) + 7, g if g > 47 else g + 12], .92 if x in (0, 2) else .78, .003)
            for i in range(8): bas(t + i / 2, .42, r - 12 - (12 if r > 47 else 0), .85 if i % 4 == 0 else .7, .002)
            for i in range(16): ost(t + i / 4, .2, (a + [a[0] + 12, a[1] + 12])[(0, 2, 3, 2, 4, 3, 2, 3)[i % 8]] + (12 if plein else 0), .8 if i % 4 == 0 else .48)
            batterie(k, c, ch, cr, t, 'double' if plein else 'droit'); nap(t, 3.9, a, .6)
            if m % (2 if plein else 4) == 0: cr(t, 2, 57 if m % 4 else 49, .85)
            if m % 4 == 3: roulement(c, ch, t + 2.5)
            cho(t, 3.9, a + ([a[0] + 12] if plein else []), .8 if plein else .5); tai(t, .5, 36, .8); tai(t + 2.5, .5, 41, .6)
            if plein: cui(t, 1.4, [r, r + 12], .9); cui(t + 2, .9, [r, r + 7, r + 12], .85)
            for i, h in enumerate((0, 1, 2, 3, 2, 1)): har(t + i * .5, 1.5, (a + [a[0] + 12])[h] + 12, .5)
        n = THEME if not plein else THEME[:-3] + [(85, 2), (88, 2)]
        lead.suite(t0, n, .92)
        if plein: lead.suite(t0, n, .8, 12)
        vcl.suite(t0, n, .85, -12, 1.02)
    riff(0, A, False); theme(32, False)
    for m, (r, q) in enumerate(((43, MIN), (50, MIN), (51, MAJ), (45, MAJ))):  # respiration : chœur et tambours
        t = 64 + 4 * m; a = accord(r, q, 57); cho(t, 3.9, a + [a[0] + 12], .9); nap(t, 3.9, a, .7); cui(t, 3.6, [r, r + 12], .8); gui(t, 3.8, [r - (12 if r > 47 else 0), r - (12 if r > 47 else 0) + 7], .85, .002); bas(t, 3.8, r - 12 - (12 if r > 47 else 0), .85)
        for x in (0, .75, 1.5, 2.25, 3, 3.5): tai(t + x, .5, 36 if x in (0, 1.5, 3) else 43, .95 if x in (0, 1.5, 3) else .7)
        k(t, .2, 36, .95); k(t + 1.5, .2, 36, .85); c(t + 2, .2, 38, .9); cr(t, 3, 49, .75)
        if m == 3:
            for i in range(16): c(t + i / 4, .1, 38, .25 + .045 * i)
        for i, h in enumerate((0, 1, 2, 3)): har(t + i, 1.5, (a + [a[0] + 12])[h] + 12, .5)
        vcl(t, 3.9, a[2] - 12, .7)
    theme(80, True); riff(112, E, True)
    l = [(gui, 30, 0, 14), (gui, 29, 0, 114), (bas, 34, 0, 64), (ost, 45, 0, 40), (ost, 40, 0, 88), (ost, 48, 0, 64), (lead, 48, 0, 64), (lead, 61, 0, 74), (cho, 52, 0, 64), (cui, 57, 0, 50), (ch, 16, 1, 64), (cr, 16, 1, 64), (tai, 116, 0, 64), (nap, 48, 0, 64), (c, 16, 1, 64), (vcl, 42, 0, 60), (nap, 49, 0, 64), (cho, 53, 0, 64), (har, 46, 0, 80)]
    x = tout([(p, pr, bool(t), pa) for p, pr, t, pa in l], bpm, tot)
    gu = sature(filtre(x[0] / np.abs(x[0]).max() + .8 * x[1] / np.abs(x[1]).max(), 95, 5200), 2.5)
    bk, bc = boucle(k, tot), boucle(c, tot); sb = sature(scie(boucle(bas, tot), bpm, tot, (260, 1500), .3, .004, .5), 2)
    so = scie(boucle(ost, tot), bpm, tot, (700, 5200), .09, .007); sl = scie(boucle(lead, tot), bpm, tot, (1500, 4200), 1.2, .008, tenu=True)
    cordes = salle(x[3] * 1.2 + x[4] + x[5] * .6, 1.3, .3)
    tam = ecrase(frappes(bk, bpm, tot, grosse_caisse()) * .8 + frappes(bc, bpm, tot, caisse_claire()) * .6 + salle(x[14] * 1.4 + x[10] * 1.3, .5, .2, 8000), .25, 4)
    finit([(gu, .75), (x[2], .35), (sb, .55), (cordes, .5), (salle(filtre(so, 300), 1., .2), .30), (salle(x[6] + x[7] * .9, 1.8, .35), .85), (salle(filtre(sl, 350), 1.6, .3), .38), (salle(x[8], 2.2, .5), .5), (salle(x[9], 1.8, .35), .42), (tam, 1.05), (salle(x[11], 1.5, .2, 12000), .22), (salle(x[12], 1.6, .35), .5), (salle(x[13], 1.6, .4), .22), (monte(bpm, tot, (32, 80, 112, 144), 6), .16)], bpm, tot, f'{dst}/combat_1.ogg', -13.5)
    finit([(salle(x[16], 2.4, .5), .8), (salle(x[17], 2.6, .6), .55), (salle(x[15], 2.4, .45), .75), (salle(x[18], 2.4, .5), .4), (salle(filtre(x[12], None, 900), 2.2, .5), .28), (salle(x[3], 2., .5), .13)], bpm, tot, f'{dst}/calme_1.ogg', -20, 2)



THEME_B = [(72, 1), (75, .5), (79, 1.5), (78, .5), (79, .5), (80, 2), (79, 1), (75, 1), (77, 1.5), (79, .5), (77, 1), (74, 1), (75, 3), (74, .5), (72, .5),
           (77, 1), (80, .5), (84, 1.5), (82, .5), (80, .5), (79, 2), (75, 1), (72, 1), (80, 1.5), (77, .5), (73, 1), (77, 1), (74, 2), (79, 1), (83, 1)]
ACC_B = [(48, MIN), (44, MAJ), (46, MAJ), (51, MAJ), (53, MIN), (48, MIN), (49, MAJ), (43, MAJ)]


def boss(dst):
    bpm, mes = 176, 40; tot = mes * 4
    gui, bas, ost, lead, cho, cui, k, c, ch, cr, tai, org, tim = (Piste() for _ in range(13))
    grave = lambda r: r - 12 if r > 46 else r
    def riff(t0, rac):
        for m, r in enumerate(rac):
            t = t0 + 4 * m; g = grave(r); a = accord(r, MAJ if r in (49, 44, 43) else MIN, 58)
            for i in range(16):
                acc = i in (0, 3, 6, 10, 12)
                gui(t + i / 4, .4 if acc else .2, [g, g + 7, g + 12] if acc else g, .98 if acc else .68, .002); bas(t + i / 4, .22, g - 12, .9 if acc else .65, .002)
                ost(t + i / 4, .2, a[0] + 12 + (0, 1, 0, -1, 3, 1, 0, -1)[i % 8] * (1 if m % 2 else 1), .85 if acc else .45)
                k(t + i / 4, .1, 36, .95 if acc else .55, .001)
            for x in (0, .75, 1.5, 2.5): cho(t + x, .55, a + [a[0] + 12], .95); cui(t + x, .5, [g, g + 12, g + 19], .9); org(t + x, .6, [g - 12, g] + a, .8)
            c(t + 1, .2, 38, .95); c(t + 3, .2, 38, .95); cr(t, 2, 49 if m % 2 else 57, .85)
            for x in (0, 1.5, 2.5, 3.5): tai(t + x, .5, 36, .85)
            if m % 4 == 3: roulement(c, ch, t + 2.5, 1)
    def theme(t0, plein):
        for m, (r, q) in enumerate(ACC_B):
            t = t0 + 4 * m; a = accord(r, q, 58); g = grave(r)
            for i in range(8): gui(t + i / 2, .42, [g, g + 7], .9 if i % 4 == 0 else .72, .002); bas(t + i / 2, .42, g - 12, .85, .002)
            for i in range(16): ost(t + i / 4, .2, (a + [a[0] + 12, a[1] + 12])[(0, 1, 2, 3, 4, 3, 2, 1)[i % 8]] + (12 if plein else 0), .8 if i % 4 == 0 else .5)
            batterie(k, c, ch, cr, t, 'double' if plein else 'riff'); cho(t, 3.9, a + [a[0] + 12], .85 if plein else .55); org(t, 3.9, [g - 12, g] + (a if plein else []), .7)
            tai(t, .5, 36, .9); tai(t + 2.5, .5, 41, .7); tim(t, 1, g, .8)
            if m % 2 == 0: cr(t, 2, 49, .85)
            if m % 4 == 3: roulement(c, ch, t + 2.5, 1)
        lead.suite(t0, THEME_B, .95)
        if plein: lead.suite(t0, THEME_B, .85, 12)
        cui.suite(t0, THEME_B, .9, -12)
    riff(0, [48, 48, 49, 48, 48, 48, 44, 43]); theme(32, False)
    for m, (r, q, b) in enumerate(((48, MIN, 48), (43, MAJ, 47), (46, MAJ, 46), (41, MAJ, 45), (44, MAJ, 44), (41, MIN, 41), (43, MAJ, 43), (43, MAJ, 43))):  # la basse descend, l'orgue s'ouvre
        t = 64 + 4 * m; a = accord(r, q, 58); org(t, 3.95, [b - 12, b] + a + [a[0] + 12], .85); cho(t, 3.95, a + [a[0] + 12], .7 + .03 * m); gui(t, 3.8, [grave(b)], .85, .002); bas(t, 3.8, grave(b) - 12, .85); tim(t, 1, grave(b), .9)
        for i in range(8): ost(t + i / 2, .4, (a + [a[0] + 12])[(0, 1, 2, 3, 2, 3, 2, 1)[i]] + 12, .55 + .03 * m)
        for x in ((0, 1.5, 2.5) if m < 6 else (0, .5, 1, 1.5, 2, 2.5, 3, 3.5)): tai(t + x, .5, 36 if x in (0, 1.5) else 41, .85)
        k(t, .2, 36, .95); c(t + 2, .2, 38, .9); cr(t, 3, 49, .7)
        if m == 7:
            for i in range(16): c(t + i / 4, .1, 38, .25 + .045 * i)
    theme(96, True); riff(128, [48, 48, 49, 48, 53, 53, 44, 43])
    x = tout([(gui, 30, 0, 14), (gui, 29, 0, 114), (bas, 34, 0, 64), (ost, 45, 0, 40), (ost, 40, 0, 88), (ost, 48, 0, 64), (lead, 48, 0, 64), (lead, 61, 0, 74), (cho, 52, 0, 64), (cui, 57, 0, 50), (ch, 16, 1, 64), (cr, 16, 1, 64), (tai, 116, 0, 64), (org, 19, 0, 64), (c, 16, 1, 64), (tim, 47, 0, 64)], bpm, tot)
    gu = sature(filtre(x[0] / np.abs(x[0]).max() + .8 * x[1] / np.abs(x[1]).max(), 90, 5000), 2.8)
    sb = sature(scie(boucle(bas, tot), bpm, tot, (240, 1400), .3, .004, .5), 2); so = scie(boucle(ost, tot), bpm, tot, (700, 5000), .09, .007); sl = scie(boucle(lead, tot), bpm, tot, (1500, 4000), 1.2, .008, tenu=True)
    tam = ecrase(frappes(boucle(k, tot), bpm, tot, grosse_caisse()) * .75 + frappes(boucle(c, tot), bpm, tot, caisse_claire()) * .6 + salle(x[14] * 1.4 + x[10] * 1.3, .5, .2, 8000), .25, 4)
    finit([(gu, .75), (x[2], .35), (sb, .5), (salle(x[3] * 1.2 + x[4] + x[5] * .6, 1.3, .3), .5), (salle(filtre(so, 300), 1., .2), .28), (salle(x[6] + x[7] * .9, 1.8, .35), .85), (salle(filtre(sl, 350), 1.6, .3), .36), (salle(x[8], 2.4, .5), .72), (salle(x[9], 1.8, .35), .5), (tam, 1.05), (salle(x[11], 1.5, .2, 12000), .22), (salle(x[12], 1.6, .35), .55), (salle(x[13], 2.6, .5), .42), (salle(x[15], 1.8, .35), .3), (monte(bpm, tot, (32, 96, 128, 160), 6), .16)], bpm, tot, f'{dst}/boss.ogg', -13.5)



def caisse_dnb():
    """Caisse claire sèche et large."""
    u = np.arange(int(.22 * SR)) / SR
    return sature(.8 * np.sin(2 * np.pi * np.cumsum(205 + 260 * np.exp(-u / .008)) / SR) * np.exp(-u / .045) + filtre(R.normal(size=len(u)), 1400, 12000) * np.exp(-u / .055), 3)


def charley(dur):
    u = np.arange(int(dur * 4 * SR)) / SR; return filtre(R.normal(size=len(u)), 7500, 15000, 4) * np.exp(-u / dur)


def retard(x, sec, part=.45, tours=4):
    """Écho, une fois à gauche, une fois à droite."""
    o = x.copy(); n = int(sec * SR)
    for k in range(1, tours + 1):
        y = np.zeros_like(x); y[k * n:] = x[:-k * n]; o += y * part ** k * (np.array([1, .35]) if k % 2 else np.array([.35, 1]))
    return o


THEME_E = [(74, .75), (77, .75), (81, 1), (79, .5), (77, .5), (76, .5), (77, 1.5), (74, 1.5), (72, 1), (74, .75), (77, .75), (82, 1), (81, .5), (79, .5), (77, .5), (79, 1.5), (76, 1.5), (74, 1),
           (81, .75), (82, .75), (86, 1), (84, .5), (81, .5), (79, .5), (81, 2), (77, 1), (74, 1), (82, 1.5), (79, 1.5), (74, 1), (81, 1), (79, .5), (76, .5), (73, 2)]
ACC_E = [(38, MIN), (38, MIN), (34, MAJ), (36, MAJ), (38, MIN), (38, MIN), (43, MIN), (45, MAJ)]


def electro(dst):
    """Combat, deuxième proposition : électronique, nerveuse et sombre."""
    bpm, mes = 174, 36; tot = mes * 4
    k, c, fa, ch, bas, sou, arp, lead, nap, cho, imp = (Piste() for _ in range(11))
    def base(t0, n, plein, theme):
        for m in range(n):
            t = t0 + 4 * m; r, q = ACC_E[m % 8]; a = accord(r, q, 57)
            for x in ((0, 2.5) if not plein else (0, 1.75, 2.5)) + ((3.75,) if m % 4 == 3 else ()): k(t + x, .2, 36, .95, .001)
            for x in (1, 3): c(t + x, .2, 38, .95, .001)
            for x in (1.75, 2.25, 3.5): fa(t + x, .1, 38, .3, .002)
            if m % 4 == 3:
                for i in range(4): c(t + 3 + i / 4, .1, 38, .5 + .13 * i, .001)
            for i in range(16 if plein else 8): ch(t + i * (.25 if plein else .5), .1, 42, .8 if i % 4 == 2 else .45)
            # basse : longues notes qui grondent, coupées par des réponses rapides
            for x, d, h in ((0, 1.4, 0), (1.5, .45, 0), (2, .9, 12 if m % 2 else 0), (3, .22, 0), (3.25, .22, 3 if q == MIN else 4), (3.5, .45, -2)): bas(t + x, d, r + h, .9, .001)
            sou(t, 3.8, r - 0, .8)
            n6 = a + [a[0] + 12, a[1] + 12]
            for i in range(16): arp(t + i / 4, .2, n6[(0, 2, 3, 1, 4, 2, 3, 0, 2, 4, 3, 1, 2, 0, 4, 3)[i]] + 12, .8 if i % 3 == 0 else .5, .001)
            nap(t, 3.95, a, .6)
            if theme: cho(t, 3.95, a + [a[0] + 12], .7)
            if m % 4 == 0: imp(t, 3, 49, .9)
    base(0, 8, False, False); base(32, 8, False, True); lead.suite(32, THEME_E, .85)
    for m, (r, q) in enumerate(((34, MAJ), (36, MAJ), (38, MIN), (45, MAJ))):  # le sol se dérobe
        t = 64 + 4 * m; a = accord(r, q, 57); nap(t, 3.95, a + [a[0] + 12], .85); cho(t, 3.95, a, .9); sou(t, 3.8, r, .9); k(t, .2, 36, .95)
        for i in range(16): arp(t + i / 4, .2, (a + [a[0] + 12])[i % 4] + 12, .55 + .02 * i)
        if m >= 2:
            for i in range(8 if m == 2 else 16): c(t + i * (.5 if m == 2 else .25), .1, 38, .3 + .04 * i)
    base(80, 8, True, True); lead.suite(80, THEME_E, .95); lead.suite(80, THEME_E, .7, 12); base(112, 8, True, False)
    x = tout([(nap, 50, 0, 64), (cho, 52, 0, 64), (lead, 81, 0, 64), (imp, 16, 1, 64), (nap, 48, 0, 64), (fa, 25, 1, 64)], bpm, tot)
    B = lambda p: boucle(p, tot); n = len(x[0]); u = np.arange(n) / SR
    g1 = scie(B(bas), bpm, tot, (500, 500), 9, .013, tenu=True); g2 = scie(B(bas), bpm, tot, (2600, 2600), 9, .017, tenu=True)
    w = (.5 + .5 * np.sin(2 * np.pi * u * bpm / 60 * .75))[:, None] ** 1.5  # filtre qui respire, trois fois toutes les deux noires
    reese = sature((g1 * (1 - .5 * w) + g2 * w * .8) / np.abs(g1).max(), 3.2); reese = filtre(reese, 110, 5500)
    sub = sature(scie(B(sou), bpm, tot, (90, 90), 9, .001, .9, True), 1.5); sub = filtre(sub, 30, 120)
    pompe = np.ones(n)
    for t, _, _, v in B(k):
        i = int(t * 60 / bpm * SR); L = int(.16 * SR); pompe[i:i + L] = np.minimum(pompe[i:i + L], np.linspace(.25, 1, L)[:max(0, n - i)])
    pompe = pompe[:, None]
    ar = retard(filtre(scie(B(arp), bpm, tot, (900, 6500), .07, .006), 350), 60 / bpm * .75); ld = retard(filtre(scie(B(lead), bpm, tot, (2200, 5200), 2, .009, tenu=True), 300), 60 / bpm * 1.5, .3, 3)
    tam = ecrase(frappes(B(k), bpm, tot, grosse_caisse()) * .95 + frappes(B(c), bpm, tot, caisse_dnb()) * .8 + frappes(B(fa), bpm, tot, caisse_dnb()) * .5 + frappes(B(ch), bpm, tot, charley(.018)) * .16, .3, 4)
    finit([(reese * pompe, .85), (sub * pompe, .55), (tam, 1.15), (salle(ar, 1.2, .25) * pompe, .36), (salle(ld + x[2] / np.abs(x[2]).max() * .8, 1.8, .3), .62), (salle(x[0] + x[4], 2.2, .4) * pompe, .35), (salle(x[1], 2.6, .5), .42), (salle(x[3], 2, .3, 12000), .2), (monte(bpm, tot, (32, 80, 112, 144), 8), .2)], bpm, tot, f'{dst}/combat_2.ogg', -13.5)
    # version calme, écrite après pour ne rien changer au combat : nappes, piano grave en écho, violoncelle sur le même thème
    pia, npc, chc, vcl, gro = (Piste() for _ in range(5))
    for m, (r, q) in enumerate(ACC_E * 2 + [(34, MAJ), (36, MAJ), (38, MIN), (45, MAJ)] + ACC_E * 2):
        t = 4 * m; a = accord(r, q, 55); npc(t, 3.98, a, .6); gro(t, 3.9, r, .8)
        if m % 2 == 0 or m >= 16: chc(t, 3.95, [a[0], a[2]], .5)
        for x, h, v in ((0, a[0] - 12, .6), (1.5, a[1], .42), (2.5, a[2], .46), (3.5, a[1], .36)) if m % 2 == 0 else ((0, a[2] - 12, .54), (1, a[0], .4), (2.5, a[1], .44)): pia(t + x, 2.4, h, v, .015)
    vcl.suite(32, THEME_E, .75, -12, 1.03); vcl.suite(80, THEME_E, .8, -12, 1.03)
    x = tout([(pia, 0, 0, 58), (npc, 89, 0, 64), (npc, 48, 0, 64), (chc, 52, 0, 64), (vcl, 42, 0, 68)], bpm, tot)
    g = filtre(sature(scie(B(gro), bpm, tot, (110, 260), 9, .006, .7, True), 1.3), 32, 420)
    finit([(salle(retard(x[0], 60 / bpm * 1.5, .4, 4), 2.4, .4), .7), (salle(x[1], 2.6, .5), .75), (salle(x[2], 2.4, .5), .4), (salle(x[3], 2.8, .6), .45), (salle(x[4], 2.6, .5), .7), (g, .4)], bpm, tot, f'{dst}/calme_2.ogg', -20, 2)


THEME_T = [(74, 3), (75, .5), (74, .5), (69, 3), (70, 1), (67, 2), (69, 1), (70, 1), (74, 4), (79, 2.5), (81, .5), (79, 1), (75, 2), (74, 2), (70, 1.5), (69, .5), (67, 1), (70, 1), (69, 4)]


def gros_taiko(f=62, dur=.9):
    """Grand tambour : la peau qui claque, puis le corps qui gronde."""
    u = np.arange(int(dur * SR)) / SR; g = f + f * 2.2 * np.exp(-u / .022)
    return sature(np.sin(2 * np.pi * np.cumsum(g) / SR) * np.exp(-u / (dur * .28)) + .45 * np.sin(2 * np.pi * np.cumsum(g * 1.59) / SR) * np.exp(-u / .09) + .7 * filtre(R.normal(size=len(u)), 250, 2600) * np.exp(-u / .018), 1.8)


def taiko(dst):
    """Combat, troisième proposition : tambours de guerre, shamisen, flûte shakuhachi."""
    bpm, mes = 152, 32; tot = mes * 4
    gt, mt, pt, boi, sha, kot, flu, cel, cb, cho, cym, gui = (Piste() for _ in range(12))
    DON = (0, .75, 1.5, 2, 2.75, 3.5); KA = (.5, 1, 1.25, 2.5, 3, 3.25)
    RIF = [(62, .5), (62, .25), (63, .25), (62, .5), (67, .5), (62, .25), (63, .25), (62, .5), (69, .5), (67, .25), (63, .25)]; RIF2 = [(62, .5), (62, .25), (63, .25), (62, .5), (70, .5), (69, .25), (67, .25), (63, .5), (62, 1)]
    def pas(t0, n, plein, theme):
        for m in range(n):
            t = t0 + 4 * m; b = (38, 38, 39, 38, 43, 43, 39, 33)[m % 8] if theme else (38, 38, 38, 39)[m % 4]
            for x in DON: gt(t + x, .5, 36, 1 if x in (0, 2) else .75, .004)
            for x in KA: mt(t + x, .3, 41, .8 if x in (1, 3) else .55, .005)
            for i in range(16):
                if plein or i % 2: pt(t + i / 4, .1, 45, .62 if i % 4 == 2 else .36, .004)
            for x in (1, 3): boi(t + x, .2, 76, .7)
            sha.suite(t, RIF if m % 2 == 0 else RIF2, .95 if not theme else .7, 0 if b != 43 else 5, .8)
            if plein: sha.suite(t, RIF if m % 2 == 0 else RIF2, .7, -12 if b != 43 else -7, .8)
            for i in range(8): cel(t + i / 2, .35, [b, b + 12] if i % 4 == 0 else b + (0, 0, 12, 0, 1, 0, 12, 7)[i], .92 if i % 4 == 0 else .68)
            cb(t, 3.9, b - 12 if b > 40 else b, .8)
            if plein:
                gui(t, 1.4, [b, b + 7], .9, .002); gui(t + 1.5, .45, b, .8, .002); gui(t + 2, 1.9, [b, b + 7], .9, .002)
            if theme: cho(t, 3.9, [b + 12, b + 19, b + 24], .75 if plein else .55); kot(t, 1, [b + 24, b + 31], .7); kot(t + 1.5, .5, b + 36, .55); kot(t + 2.5, .5, b + 31, .55)
            if m % 4 == 0: cym(t, 3, 49, .8)
            if m % 4 == 3:
                for i in range(8): gt(t + 2 + i / 4, .2, 36, .5 + .06 * i)
    pas(0, 8, False, False); pas(32, 8, False, True); flu.suite(32, THEME_T, .9, 0, 1.0)
    for m, b in enumerate((38, 39, 43, 33)):  # le duel : presque rien, puis tout revient
        t = 64 + 4 * m; gt(t, .5, 36, 1); gt(t + .75, .5, 36, .7); boi(t + 2, .2, 76, .8); cho(t, 3.9, [b + 12, b + 19, b + 24], .85); cb(t, 3.9, b, .8)
        for i, h in enumerate((0, 1, 5, 7, 8, 7, 5, 1)): kot(t + i / 2, 1, 62 + h + (12 if m % 2 else 0), .5 + .05 * i)
        if m == 3:
            for i in range(16): gt(t + i / 4, .2, 36, .3 + .045 * i); mt(t + i / 4, .2, 41, .3 + .04 * i)
    pas(80, 8, True, True); flu.suite(80, THEME_T, .95); flu.suite(80, THEME_T, .8, 12); pas(112, 4, True, False)
    x = tout([(sha, 106, 0, 50), (kot, 107, 0, 82), (flu, 77, 0, 64), (cel, 48, 0, 54), (cel, 42, 0, 70), (cb, 43, 0, 64), (cho, 53, 0, 64), (cho, 52, 0, 64), (cym, 48, 1, 64), (gt, 116, 0, 64), (boi, 0, 1, 74), (gui, 30, 0, 64)], bpm, tot)
    B = lambda p: boucle(p, tot)
    tam = frappes(B(gt), bpm, tot, gros_taiko()) + frappes(B(mt), bpm, tot, gros_taiko(118, .4)) * .5 * np.array([1, .6]) + frappes(B(pt), bpm, tot, gros_taiko(215, .16)) * .3 * np.array([.6, 1])
    tam = ecrase(salle(tam + x[9] / np.abs(x[9]).max() * .5, 1.5, .28, 3500), .3, 3); gu = sature(filtre(x[11] / np.abs(x[11]).max(), 90, 3800), 2.2)
    finit([(tam, 1.3), (salle(x[0], 1., .22), .72), (salle(x[1], 1.8, .35), .36), (salle(x[2], 2.6, .5), .85), (salle(x[3] + x[4], 1.4, .3), .55), (salle(x[5], 1.4, .25), .3), (salle(x[6] + x[7] * .7, 2.8, .55), .5), (salle(x[8], 2.4, .3, 12000), .2), (salle(x[10], 1.2, .35, 9000), .22), (gu, .34), (monte(bpm, tot, (32, 80, 128), 6), .13)], bpm, tot, f'{dst}/combat_3.ogg', -13.5)
    # version calme, écrite après pour ne rien changer au combat : koto, flûte seule, tambour au loin
    kc, fc, cc, bc, tl, lu = (Piste() for _ in range(6))
    for m in range(mes):
        t = 4 * m; b = (38, 38, 38, 39)[m % 4] if m < 8 or m >= 28 else (38, 39, 43, 33)[m - 16] if 16 <= m < 20 else (38, 38, 39, 38, 43, 43, 39, 33)[(m - 8) % 8 if m < 16 else m - 20]
        bc(t, 3.95, b if b < 40 else b - 12, .7); cc(t, 3.95, [b + 12, b + 19], .5)
        if m % 2 == 0: tl(t, 1, 36, .8); tl(t + .75, 1, 36, .5)
        d = {38: (62, 67, 69, 74), 39: (63, 67, 70, 75), 43: (62, 67, 70, 74), 33: (61, 64, 69, 73)}[b]
        for x, h, v in ((0, d[0] - 12, .7), (.5, d[0], .5), (1.5, d[1], .55), (2, d[2], .6), (3, d[3], .5)) if m % 2 == 0 else ((0, d[2], .6), (1.5, d[1], .5), (2.5, d[0], .55)): kc(t + x, 2.2, h, v, .015)
        if m % 4 == 3: lu(t + 2, .5, 62, .5); lu(t + 2.5, .5, 63, .45); lu(t + 3, .9, 57, .5)
    fc.suite(32, THEME_T, .75, 0, 1.03); fc.suite(80, THEME_T, .8, 0, 1.03)
    x = tout([(kc, 107, 0, 72), (fc, 77, 0, 60), (cc, 53, 0, 64), (cc, 48, 0, 64), (bc, 43, 0, 64), (lu, 106, 0, 48)], bpm, tot)
    loin = filtre(salle(frappes(B(tl), bpm, tot, gros_taiko()), 2.8, .7), None, 700)
    finit([(salle(x[0], 2.2, .4), .75), (salle(x[1], 2.8, .55), .85), (salle(x[2], 2.8, .6), .45), (salle(x[3], 2.6, .5), .45), (salle(x[4], 1.8, .3), .45), (loin, .4), (salle(x[5], 2., .45), .16)], bpm, tot, f'{dst}/calme_3.ogg', -20, 2)


def titre(dst):
    bpm, mes = 76, 16; tot = mes * 4
    pia, nap, cho, vcl, tai, bou, vio = (Piste() for _ in range(7))
    for m, (r, q) in enumerate([(50, MIN), (50, MIN), (46, MAJ), (46, MAJ), (43, MIN), (50, MIN), (51, MAJ), (45, MAJ)] + ACC_THEME):
        t = 4 * m; a = accord(r, q, 57); g = r - 12 if r > 47 else r
        nap(t, 4.2, [g, g + 7] + a, .5 if m < 8 else .65); bou(t, 4.1, [g - 12, g], .75)
        if m >= 4: cho(t, 4.1, a, .5 if m < 8 else .7)
        for i in range(8): pia(t + i / 2, 1.6, ([g + 12, a[1], a[2], a[0] + 12, a[2], a[0] + 12, a[2], a[1]])[i], .5 if i else .68, .012)
        tai(t, 2, 36, .8 if m % 2 == 0 else .45)
        if m % 4 == 3: tai(t + 2.5, .5, 41, .45); tai(t + 3, .5, 41, .55); tai(t + 3.5, .5, 36, .65)
    vcl.suite(0, [(None, 8), (62, 3), (65, 1), (64, 2), (60, 2), (58, 3), (57, 1), (62, 4), (63, 2), (67, 2), (64, 3), (61, 1)], .75, 0, 1.02)
    vcl.suite(32, THEME, .85, -12, 1.02); vio.suite(48, THEME[15:], .6, 0, 1.02)
    x = tout([(pia, 0, 0, 64), (nap, 49, 0, 64), (cho, 53, 0, 64), (vcl, 42, 0, 58), (tai, 116, 0, 64), (bou, 43, 0, 64), (vio, 48, 0, 76)], bpm, tot)
    d = np.stack([filtre(sature(scie(boucle(bou, tot), bpm, tot, (160, 420), 3, .005, .4, True), 1.5)[:, i], 40, 700) for i in (0, 1)], -1)
    finit([(salle(x[0], 3., .5), .6), (salle(x[1], 2.8, .5), .7), (salle(x[2], 3., .6), .65), (salle(x[3], 2.6, .45), .85), (salle(x[4], 3., .6), .35), (salle(x[5], 2., .3), .35), (d, .22), (salle(x[6], 2.8, .5), .45), (monte(bpm, tot, (32, 64), 4), .1)], bpm, tot, f'{dst}/titre.ogg', -17, 2)


HAVRE_A = [(None, 1), (69, .5), (72, .5), (77, 1), (76, 2), (72, 1), (74, 1.5), (76, .5), (77, 1), (72, 3), (None, 1), (70, .5), (72, .5), (74, 1), (72, 2), (69, 1), (67, 1.5), (69, .5), (70, 1), (69, 3)]
HAVRE_B = [(None, 1), (69, .5), (72, .5), (77, 1), (81, 2), (79, 1), (77, 1.5), (76, .5), (74, 1), (77, 3), (None, 1), (82, .5), (81, .5), (79, 1), (81, 1.5), (79, .5), (77, 1), (76, 1), (74, 1), (76, 1), (77, 3)]
ACC_H = [(41, MAJ), (45, MIN), (46, MAJ), (41, MAJ), (43, MIN), (50, MIN), (48, MAJ), (41, MAJ)]
ACC_H2 = [(41, MAJ), (50, MIN), (46, MAJ), (50, MIN), (43, MIN), (45, MIN), (48, MAJ), (41, MAJ)]


def havre(dst):
    """Le village : une valse à 5 h 59, guitare, flûte, boîte à musique, et l'horloge qui bat la mesure."""
    bpm, mes = 108, 40; tot = mes * 3
    gt, bo, flu, cla, cb, cor, tic, tam, har = (Piste() for _ in range(9))
    pont = [(46, MAJ), (48, MAJ), (45, MIN), (50, MIN), (43, MIN), (48, MAJ), (41, MAJ), (48, MAJ)]
    for m, (r, q) in enumerate(ACC_H + ACC_H + ACC_H2 + pont + ACC_H2):
        t = 3 * m; a = accord(r, q, 57); plein = m >= 16 and not 24 <= m < 28
        cb(t, 1.3, r, .8); cb(t + 2, .8, r + 7 if r < 46 else r - 5, .5)
        for i, h in enumerate((a[0], a[1], a[2], a[1], a[2] + (12 if m % 2 else 0), a[1])): gt(t + i / 2, 1.4, h, .62 if i in (0, 2, 4) else .42, .012)
        if m >= 4: tic(t, .1, 76, .5); tic(t + 1, .1, 77, .34); tic(t + 2, .1, 77, .34)
        if m >= 8: tam(t, .4, 41, .55); tam(t + 1.5, .2, 45, .3); tam(t + 2, .2, 45, .42)
        if m >= 8: cor(t, 3, a, .42 if not plein else .6)
        if m < 8 or 24 <= m < 32:
            for i, h in enumerate((a[0] + 24, a[2] + 12, a[1] + 24)): bo(t + i, 1.6, h, .5 if i else .62, .01)
        if m % 8 == 7: har(t + 1, 2, a[0] + 12, .45); har(t + 1.33, 2, a[1] + 12, .45); har(t + 1.66, 2, a[2] + 12, .5); har(t + 2, 2, a[0] + 24, .55)
    flu.suite(24, HAVRE_A, .78, 0, 1.0); flu.suite(48, HAVRE_B, .85, 0, 1.0); flu.suite(96, HAVRE_B, .85, 0, 1.0)
    cla.suite(48, HAVRE_B, .55, -12, 1.0); cla.suite(96, HAVRE_A[:-1] + [(65, 3)], .55, -12, 1.0); bo.suite(96, HAVRE_B, .5, 12, 1.4)
    cla.suite(72, [(74, 2), (77, 1), (76, 2), (79, 1), (76, 1.5), (74, .5), (72, 1), (74, 3), (70, 2), (74, 1), (72, 2), (76, 1), (77, 1.5), (76, .5), (74, 1), (72, 3)], .7, 0, 1.0)
    x = tout([(gt, 24, 0, 48), (bo, 10, 0, 84), (flu, 73, 0, 64), (cla, 71, 0, 56), (cb, 32, 0, 64), (cor, 48, 0, 64), (tic, 0, 1, 78), (tam, 0, 1, 50), (har, 46, 0, 76)], bpm, tot)
    finit([(salle(x[0], 1.6, .28), .85), (salle(x[1], 2.6, .5), .4), (salle(x[2], 2.4, .42), .9), (salle(x[3], 2.2, .4), .5), (salle(x[4], 1.2, .15), .6), (salle(x[5], 2.6, .5), .42), (salle(x[6], 1.4, .3), .12), (salle(filtre(x[7], None, 2500), 1.4, .3), .22), (salle(x[8], 2.6, .5), .22)], bpm, tot, f'{dst}/havre.ogg', -18, 2)


def final(dst):
    """Cœur de l'Écho : l'horloge seule, puis ton propre thème retourné contre toi."""
    bpm, mes = 172, 44; tot = mes * 4
    gui, bas, ost, lead, cho, cui, k, c, ch, cr, tai, org, pia, tic = (Piste() for _ in range(14))
    grave = lambda r: r - 12 if r > 46 else r
    miroir = [(148 - h if h else None, d) for h, d in THEME[:15]]  # le même air, à l'envers : l'autre toi
    def fond(t0, prog, genre, plein):
        for m, (r, q) in enumerate(prog):
            t = t0 + 4 * m; a = accord(r, q, 57); g = grave(r)
            for i in range(16):
                acc = i in (0, 3, 6, 9, 12, 14)
                if plein or acc: gui(t + i / 4, .34 if acc else .2, [g, g + 7] if acc else g, .95 if acc else .66, .002)
                bas(t + i / 4, .22, g - 12, .88 if acc else .62, .002)
                ost(t + i / 4, .2, (a + [a[0] + 12, a[1] + 12])[(4, 3, 2, 1, 3, 2, 1, 0)[i % 8]] + 12, .82 if acc else .46)
            batterie(k, c, ch, cr, t, genre); cho(t, 3.9, a + [a[0] + 12], .85 if plein else .55); org(t, 3.9, [g - 12, g] + a, .62)
            for x in (0, 1.5, 2.5): tai(t + x, .5, 36 if x == 0 else 41, .85)
            for x in range(4): tic(t + x, .1, 76 if x % 2 == 0 else 77, .8)
            if m % 4 == 0: cr(t, 2, 49, .85)
            if m % 4 == 3: roulement(c, ch, t + 2.5, 1)
    for m, (r, q) in enumerate([(50, MIN), (46, MAJ), (43, MIN), (45, MAJ)]):  # l'horloge et un piano
        t = 4 * m; a = accord(r, q, 57)
        for x in range(8): tic(t + x / 2, .1, 76 if x % 2 == 0 else 77, .95 if x % 4 == 0 else .6)
        for i in range(8): pia(t + i / 2, 1.2, (a + [a[0] + 12])[(0, 2, 3, 2, 1, 2, 3, 2)[i]] + 12, .6)
        org(t, 3.95, [grave(r) - 12, grave(r)] + a, .6); bas(t, 3.9, grave(r) - 12, .8); tai(t, 1, 36, .9)
        if m == 3:
            for i in range(16): c(t + i / 4, .1, 38, .25 + .045 * i)
    A = [(50, MIN), (50, MIN), (46, MAJ), (45, MAJ), (43, MIN), (50, MIN), (51, MAJ), (45, MAJ)]
    fond(16, A, 'riff', True); fond(48, ACC_THEME, 'double', True); lead.suite(48, THEME, .95); cui.suite(48, THEME, .85, -12)
    for m, (r, q) in enumerate(ACC_THEME):  # l'air à l'envers, presque nu
        t = 80 + 4 * m; a = accord(r, q, 57); g = grave(r); org(t, 3.95, [g - 12, g] + a, .7); cho(t, 3.95, a, .7); bas(t, 3.9, g - 12, .85); gui(t, 3.8, [g, g + 7], .8, .002)
        for i in range(8): pia(t + i / 2, 1.2, (a + [a[0] + 12])[(3, 2, 1, 0, 1, 2, 3, 2)[i]] + 12, .55); tic(t + i / 2, .1, 76 if i % 2 == 0 else 77, .8 if i % 2 == 0 else .5)
        k(t, .2, 36, .95); c(t + 2, .2, 38, .9)
        for x in (0, .75, 1.5, 2.5): tai(t + x, .5, 36 if x in (0, 1.5) else 41, .8)
        if m == 7:
            for i in range(16): c(t + i / 4, .1, 38, .25 + .045 * i)
    lead.suite(80, miroir, .85)
    fond(112, ACC_THEME, 'double', True); lead.suite(112, THEME[:-3] + [(85, 2), (88, 2)], .95); lead.suite(112, THEME[:-3] + [(85, 2), (88, 2)], .8, 12); cui.suite(112, miroir, .7, -12)
    fond(144, A, 'riff', True)
    x = tout([(gui, 30, 0, 14), (gui, 29, 0, 114), (bas, 34, 0, 64), (ost, 45, 0, 40), (ost, 48, 0, 88), (lead, 48, 0, 64), (lead, 61, 0, 74), (cho, 52, 0, 64), (cui, 57, 0, 50), (ch, 16, 1, 64), (cr, 16, 1, 64), (tai, 116, 0, 64), (org, 19, 0, 64), (c, 16, 1, 64), (pia, 0, 0, 58), (tic, 0, 1, 64)], bpm, tot)
    gu = sature(filtre(x[0] / np.abs(x[0]).max() + .8 * x[1] / np.abs(x[1]).max(), 90, 5000), 2.7)
    sb = sature(scie(boucle(bas, tot), bpm, tot, (240, 1400), .3, .004, .5), 2); so = scie(boucle(ost, tot), bpm, tot, (700, 5200), .09, .007); sl = scie(boucle(lead, tot), bpm, tot, (1500, 4000), 1.2, .008, tenu=True)
    tam = ecrase(frappes(boucle(k, tot), bpm, tot, grosse_caisse()) * .75 + frappes(boucle(c, tot), bpm, tot, caisse_claire()) * .6 + salle(x[13] * 1.4 + x[9] * 1.3, .5, .2, 8000), .25, 4)
    finit([(gu, .7), (x[2], .35), (sb, .5), (salle(x[3] * 1.2 + x[4], 1.3, .3), .48), (salle(filtre(so, 300), 1., .2), .32), (salle(x[5] + x[6] * .9, 1.8, .35), .85), (salle(filtre(sl, 350), 1.6, .3), .38), (salle(x[7], 2.4, .5), .72), (salle(x[8], 1.8, .35), .45), (tam, 1.05), (salle(x[10], 1.5, .2, 12000), .22), (salle(x[11], 1.6, .35), .5), (salle(x[12], 2.6, .5), .4), (salle(x[14], 2., .4), .5), (salle(x[15], 1.6, .4), .2), (monte(bpm, tot, (16, 48, 112, 144), 6), .16)], bpm, tot, f'{dst}/final.ogg', -13.5)


if __name__ == '__main__':
    for n in sys.argv[2:] or ('combat', 'electro', 'taiko', 'boss', 'titre', 'havre', 'final'):
        globals()[n](sys.argv[1])
