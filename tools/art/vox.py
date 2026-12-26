"""Petit sculpteur en volume : on pose des formes simples dans une grille de cubes, puis on rend le modèle en
pixel art sous n'importe quel angle (1 cube = 1 pixel du monde). Même lumière et même contour que le héros.

Repère : x vers la droite du modèle, y vers le haut (0 = sol), z vers son dos (il regarde vers -z).
Direction 0 : de face, puis sens horaire à l'écran (2 : vers la gauche, 4 : de dos, 6 : vers la droite)."""
import numpy as np
from PIL import Image

OUTLINE = (14, 10, 28)
L = np.array([-0.55, 0.6, 0.6]); L = L / np.linalg.norm(L)


def hexa(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def bruit(shape, pas, rng):
    """Bruit de valeur 3D lissé, entre -1 et 1."""
    g = rng.uniform(-1, 1, [int(s / pas) + 3 for s in shape])
    idx = [np.arange(s) / pas for s in shape]
    out = 0
    i0 = [np.floor(i).astype(int) for i in idx]
    f = [i - np.floor(i) for i in idx]
    f = [t * t * (3 - 2 * t) for t in f]
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[0] if a else 1 - f[0])[:, None, None] * (f[1] if b else 1 - f[1])[None, :, None] * (f[2] if c else 1 - f[2])[None, None, :]
                out = out + w * g[np.ix_(i0[0] + a, i0[1] + b, i0[2] + c)]
    return out


class Modele:
    def __init__(self, dim=(48, 48, 48), graine=1):
        self.dim = dim
        self.o = np.array([dim[0] // 2, 2, dim[2] // 2])
        self.rng = np.random.default_rng(graine)
        self.parts, self.piv, self.parent, self._srf = {}, {}, {}, {}
        ax = [np.arange(d) - self.o[i] for i, d in enumerate(dim)]
        self.X, self.Y, self.Z = np.meshgrid(*ax, indexing='ij')
        self.cur = 'corps'

    def part(self, nom, pivot=(0, 0, 0), parent=None):
        self.cur = nom
        self.piv[nom] = np.array(pivot, float)
        self.parent[nom] = parent
        return self

    def _g(self):
        if self.cur not in self.parts:
            self.parts[self.cur] = [np.zeros(self.dim, bool), np.zeros(self.dim + (3,), np.float32), np.zeros(self.dim, bool)]
            self.piv.setdefault(self.cur, np.zeros(3)); self.parent.setdefault(self.cur, None)
        return self.parts[self.cur]

    def _pose(self, m, col, lum, var, peindre):
        occ, c, g = self._g()
        if peindre:
            m = m & occ
        cc = hexa(col) if isinstance(col, str) else np.array(col, float)
        n = int(m.sum())
        v = 1 + self.rng.uniform(-var, var, (n, 1)) if var else np.ones((n, 1))
        occ |= m
        c[m] = np.clip(cc * v, 0, 255)
        g[m] = lum

    def boule(self, c, r, col, lum=False, var=0.05, peindre=False, rugueux=0.0, pas=4):
        r = (r, r, r) if np.isscalar(r) else r
        d = ((self.X - c[0]) / r[0]) ** 2 + ((self.Y - c[1]) / r[1]) ** 2 + ((self.Z - c[2]) / r[2]) ** 2
        if rugueux:
            d = d + rugueux * bruit(self.dim, pas, self.rng)
        self._pose(d <= 1.0, col, lum, var, peindre)
        return self

    def tige(self, a, b, ra, rb, col, lum=False, var=0.07, peindre=False):
        a, b = np.array(a, float), np.array(b, float)
        ab = b - a
        t = ((self.X - a[0]) * ab[0] + (self.Y - a[1]) * ab[1] + (self.Z - a[2]) * ab[2]) / max(1e-6, ab @ ab)
        t = np.clip(t, 0, 1)
        d = np.sqrt((self.X - a[0] - ab[0] * t) ** 2 + (self.Y - a[1] - ab[1] * t) ** 2 + (self.Z - a[2] - ab[2] * t) ** 2)
        self._pose(d <= ra + (rb - ra) * t, col, lum, var, peindre)
        return self

    def ligne(self, pts, r0, r1, col, **k):
        n = len(pts) - 1
        for i in range(n):
            self.tige(pts[i], pts[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, col, **k)
        return self

    def bloc(self, a, b, col, lum=False, var=0.05, peindre=False):
        m = (self.X >= a[0]) & (self.X <= b[0]) & (self.Y >= a[1]) & (self.Y <= b[1]) & (self.Z >= a[2]) & (self.Z <= b[2])
        self._pose(m, col, lum, var, peindre)
        return self

    def creuse(self, c, r):
        occ = self._g()[0]
        r = (r, r, r) if np.isscalar(r) else r
        occ &= ~(((self.X - c[0]) / r[0]) ** 2 + ((self.Y - c[1]) / r[1]) ** 2 + ((self.Z - c[2]) / r[2]) ** 2 <= 1)
        return self

    def points(self, n, col, lum=False, haut=None):
        """Éclats posés au hasard sur la surface de la partie (fleurs, taches)."""
        occ, c, g = self._g()
        s = self._bord(occ)
        if haut is not None:
            s &= self.Y > haut
        q = np.argwhere(s)
        for i in self.rng.choice(len(q), min(n, len(q)), replace=False):
            x, y, z = q[i]
            c[x, y, z] = hexa(col); g[x, y, z] = lum
        return self

    @staticmethod
    def _bord(o):
        p = np.pad(o, 1)
        plein = p[2:, 1:-1, 1:-1] & p[:-2, 1:-1, 1:-1] & p[1:-1, 2:, 1:-1] & p[1:-1, :-2, 1:-1] & p[1:-1, 1:-1, 2:] & p[1:-1, 1:-1, :-2]
        return o & ~plein

    def _surface(self, nom):
        if nom not in self._srf:
            occ, c, g = self.parts[nom]
            f = np.pad(occ.astype(np.float32), 3)
            for _ in range(2):
                for ax in range(3):
                    f = (np.roll(f, 1, ax) + f + np.roll(f, -1, ax)) / 3
            gr = np.stack(np.gradient(f), -1)[3:-3, 3:-3, 3:-3]
            q = np.argwhere(self._bord(occ))
            n = -gr[q[:, 0], q[:, 1], q[:, 2]]
            n /= np.maximum(1e-6, np.linalg.norm(n, axis=1, keepdims=True))
            self._srf[nom] = (q - self.o, n, c[q[:, 0], q[:, 1], q[:, 2]], g[q[:, 0], q[:, 1], q[:, 2]])
        return self._srf[nom]

    def _xf(self, nom, pose):
        """Rotation (degrés x, y, z), décalage, échelle d'une partie, dans le repère de son parent."""
        d = pose.get(nom, {})
        rx, ry, rz = np.radians(d.get('r', (0, 0, 0)))
        cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
        R = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
        A = R @ np.diag(np.array(d.get('s', (1, 1, 1)), float))
        t = self.piv[nom] + np.array(d.get('t', (0, 0, 0)), float) - A @ self.piv[nom]
        p = self.parent[nom]
        if p:
            B, u = self._xf(p, pose)
            return B @ A, B @ t + u
        return A, t

    def rendu(self, w, h, direction=0, pose=None, tangage=15, sol=3, contour=True, eclat=0.0):
        pose = pose or {}
        yaw = np.pi + direction * np.pi / 4
        right = np.array([np.cos(yaw), 0, -np.sin(yaw)]); vers = np.array([np.sin(yaw), 0, np.cos(yaw)])
        ph = np.radians(tangage)
        up = np.array([0, np.cos(ph), 0]) - vers * np.sin(ph)
        dep = vers * np.cos(ph) + np.array([0, np.sin(ph), 0])
        zb = np.full((h, w), -1e9); img = np.zeros((h, w, 4), np.uint8)
        P, N, C, G = [], [], [], []
        off = np.array([[a, b, c] for a in (-.26, .26) for b in (-.26, .26) for c in (-.26, .26)])
        for nom in self.parts:
            q, n, c, g = self._surface(nom)
            if not len(q):
                continue
            A, t = self._xf(nom, pose)
            pp = (q[:, None, :] + off[None]).reshape(-1, 3) @ A.T + t
            nn = n @ A.T
            nn /= np.maximum(1e-6, np.linalg.norm(nn, axis=1, keepdims=True))
            P.append(pp); N.append(np.repeat(nn, 8, 0)); C.append(np.repeat(c, 8, 0)); G.append(np.repeat(g, 8))
        P, N, C, G = np.concatenate(P), np.concatenate(N), np.concatenate(C), np.concatenate(G)
        sx = np.floor(P @ right + w / 2).astype(int); sy = np.floor(h - sol - P @ up).astype(int)
        d = P @ dep + G * 0.6
        ok = (sx >= 0) & (sx < w) & (sy >= 0) & (sy < h)
        sx, sy, d, N, C, G = sx[ok], sy[ok], d[ok], N[ok], C[ok], G[ok]
        o = np.argsort(d, kind='stable')
        sx, sy, d, N, C, G = sx[o], sy[o], d[o], N[o], C[o], G[o]
        nv = np.stack([N @ right, N @ up, N @ dep], -1)
        k = nv @ L
        m = np.where(k > 0.78, 1.16, np.where(k > 0.18, 1.0, np.where(k > -0.3, 0.76, 0.56)))[:, None]
        froid = np.array([0.88, 0.94, 1.14]); chaud = np.array([1.05, 1.02, 0.93])
        col = C * m * np.where(m < 1, froid, np.where(m > 1, chaud, 1.0))
        col = np.where(G[:, None], C * (1 + eclat * 0.25) + eclat * 25, col)
        img[sy, sx, :3] = np.clip(col, 0, 255); img[sy, sx, 3] = 255
        if contour:
            a = img[..., 3] > 0
            p = np.pad(a, 1)
            v = (p[2:, 1:-1] | p[:-2, 1:-1] | p[1:-1, 2:] | p[1:-1, :-2]) & ~a
            img[v] = OUTLINE + (255,)
        return Image.fromarray(img)


def planche(mod, w, h, anims, dirs=8, **k):
    """Une ligne par direction, une colonne par image. Renvoie l'image et l'index {nom: [première, nombre]}."""
    n = sum(len(v) for v in anims.values())
    out = Image.new('RGBA', (n * w, dirs * h))
    idx, c = {}, 0
    for nom, poses in anims.items():
        idx[nom] = [c, len(poses)]
        for p in poses:
            for d in range(dirs):
                out.paste(mod.rendu(w, h, d, p, eclat=p.get('_eclat', 0), **k), (c * w, d * h))
            c += 1
    return out, idx
