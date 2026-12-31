"""Rendu « haute définition » : formes lisses (cônes ronds, ellipsoïdes, triangles) projetées sous n'importe quel angle,
puis mises en couleur comme un dessin : dégradé de 5 tons par matière, ombre portée, creux, lignes intérieures, liseré.

Même repère que vox.py : x vers la droite du modèle, y vers le haut (0 = sol), z vers son dos (il regarde vers -z).
Direction 0 : de face, puis sens horaire à l'écran (2 : vers la gauche, 4 : de dos, 6 : vers la droite).
1 unité = 1 pixel de l'image, soit un demi-pixel du monde."""
import numpy as np
from PIL import Image

SS = 3  # finesse du calcul avant réduction
LUM = np.array([-0.5, 0.66, 0.56]); LUM = LUM / np.linalg.norm(LUM)
NOIR = np.array([16, 10, 26], float)
METAUX = {'acier', 'lame', 'or', 'cristal', 'verre'}


def hx(s):
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float)


def rot(rx=0, ry=0, rz=0):
    rx, ry, rz = np.radians((rx, ry, rz))
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


class Rep:
    """Repère : rotation et position, emboîtables."""
    def __init__(self, R=None, t=(0, 0, 0)):
        self.R = np.eye(3) if R is None else R
        self.t = np.array(t, float)

    def sous(self, t=(0, 0, 0), rx=0, ry=0, rz=0):
        return Rep(self.R @ rot(rx, ry, rz), self.R @ np.array(t, float) + self.t)

    def __call__(self, p):
        return self.R @ np.array(p, float) + self.t

    def d(self, v):
        return self.R @ np.array(v, float)


class Scene:
    def __init__(self, mats):
        self.mats = mats  # nom -> (dégradé 5 tons, options)
        self.noms = list(mats)
        self.p = []
        self.tampons = []  # yeux, bouche : motifs posés au pixel
        self.g = 0

    def groupe(self):
        self.g += 1
        return self

    def cone(self, a, b, ra, rb, mat, g=None):
        self.p.append(('c', np.array(a, float), np.array(b, float), ra, rb, self.noms.index(mat), self.g if g is None else g))
        return self

    def ligne(self, pts, r0, r1, mat, g=None):
        n = len(pts) - 1
        for i in range(n):
            self.cone(pts[i], pts[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, mat, g)
        return self

    def boule(self, c, r, mat, R=None, g=None):
        r = np.array((r, r, r) if np.isscalar(r) else r, float)
        self.p.append(('e', np.array(c, float), np.eye(3) if R is None else R, r, self.noms.index(mat), self.g if g is None else g))
        return self

    def tri(self, a, b, c, mat, g=None):
        self.p.append(('t', np.array([a, b, c], float), self.noms.index(mat), self.g if g is None else g))
        return self

    def quad(self, a, b, c, d, mat, g=None):
        return self.tri(a, b, c, mat, g).tri(a, c, d, mat, g)

    def tampon(self, p, n, motif, pal, marge=2.5):
        """Motif de pixels centré sur le point p, visible si sa normale n regarde l'écran."""
        self.tampons.append((np.array(p, float), np.array(n, float), motif, pal, marge))
        return self

    def echelle(self, k):
        """Agrandit ou réduit tout le modèle autour du sol."""
        q = []
        for e in self.p:
            if e[0] == 'c':
                q.append(('c', e[1] * k, e[2] * k, e[3] * k, e[4] * k) + e[5:])
            elif e[0] == 'e':
                q.append(('e', e[1] * k, e[2], e[3] * k) + e[4:])
            else:
                q.append(('t', e[1] * k) + e[2:])
        self.p = q
        self.tampons = [(t[0] * k,) + t[1:] for t in self.tampons]
        return self

    # ------------------------------------------------------------ projection
    def _passe(self, M, w, h, ox, oy, s, complet=True):
        W, H = int(w * s), int(h * s)
        zb = np.full((H, W), -1e9, np.float32)
        no = np.zeros((H, W, 3), np.float32); ma = np.full((H, W), -1, np.int16); gr = np.zeros((H, W), np.int16)

        def pose(x0, x1, y0, y1, d, ok, nn, mat, g):
            z = zb[y0:y1, x0:x1]
            m = ok & (d > z)
            if not m.any():
                return
            z[m] = d[m]
            if complet:
                no[y0:y1, x0:x1][m] = nn[m]; ma[y0:y1, x0:x1][m] = mat; gr[y0:y1, x0:x1][m] = g

        def fen(u0, u1, v0, v1):
            x0 = max(0, int((u0 + ox) * s)); x1 = min(W, int((u1 + ox) * s) + 2)
            y0 = max(0, int((oy - v1) * s)); y1 = min(H, int((oy - v0) * s) + 2)
            if x0 >= x1 or y0 >= y1:
                return None
            return x0, x1, y0, y1, ((np.arange(x0, x1) + .5) / s - ox)[None, :], (oy - (np.arange(y0, y1) + .5) / s)[:, None]

        for q in self.p:
            if q[0] == 'c':
                _, a, b, ra, rb, mat, g = q
                a, b = M @ a, M @ b
                R = max(ra, rb)
                f = fen(min(a[0], b[0]) - R, max(a[0], b[0]) + R, min(a[1], b[1]) - R, max(a[1], b[1]) + R)
                if f is None:
                    continue
                x0, x1, y0, y1, U, V = f
                n = int(np.clip(np.linalg.norm(b - a) / (0.22 * min(ra, rb) + 0.25), 1, 40)) + 1
                t = np.linspace(0, 1, n)
                c = a[None] + (b - a)[None] * t[:, None]; r = ra + (rb - ra) * t
                du = U[None] - c[:, 0, None, None]; dv = V[None] - c[:, 1, None, None]
                k = (r ** 2)[:, None, None] - du ** 2 - dv ** 2
                d = np.where(k > 0, c[:, 2, None, None] + np.sqrt(np.maximum(k, 0)), -1e8)
                i = d.argmax(0); dm = np.take_along_axis(d, i[None], 0)[0]
                nn = np.stack([(U - c[i, 0]) / r[i], (V - c[i, 1]) / r[i], (dm - c[i, 2]) / r[i]], -1)
                pose(x0, x1, y0, y1, dm, dm > -1e7, nn, mat, g)
            elif q[0] == 'e':
                _, c, R, r, mat, g = q
                c = M @ c; B = M @ R
                Q = B @ np.diag(1 / r ** 2) @ B.T
                e = np.sqrt(np.diag(B @ np.diag(r ** 2) @ B.T))
                f = fen(c[0] - e[0], c[0] + e[0], c[1] - e[1], c[1] + e[1])
                if f is None:
                    continue
                x0, x1, y0, y1, U, V = f
                U, V = np.broadcast_arrays(U - c[0], V - c[1])
                qa = Q[2, 2]; qb = Q[0, 2] * U + Q[1, 2] * V; qc = Q[0, 0] * U * U + 2 * Q[0, 1] * U * V + Q[1, 1] * V * V - 1
                k = qb * qb - qa * qc
                z = (-qb + np.sqrt(np.maximum(k, 0))) / qa
                nn = np.stack([U, V, z], -1) @ Q
                nn /= np.maximum(1e-6, np.linalg.norm(nn, axis=-1, keepdims=True))
                pose(x0, x1, y0, y1, z + c[2], k > 0, nn, mat, g)
            else:
                _, t, mat, g = q
                t = t @ M.T
                f = fen(t[:, 0].min(), t[:, 0].max(), t[:, 1].min(), t[:, 1].max())
                if f is None:
                    continue
                x0, x1, y0, y1, U, V = f
                n = np.cross(t[1] - t[0], t[2] - t[0]); ln = np.linalg.norm(n)
                if ln < 1e-6 or abs(n[2]) < 1e-4:
                    continue
                n = n / ln * (1 if n[2] > 0 else -1)
                U, V = np.broadcast_arrays(U, V)
                ar = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
                w1 = ((U - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (V - t[0, 1])) / ar
                w2 = ((t[1, 0] - t[0, 0]) * (V - t[0, 1]) - (U - t[0, 0]) * (t[1, 1] - t[0, 1])) / ar
                d = t[0, 2] + w1 * (t[1, 2] - t[0, 2]) + w2 * (t[2, 2] - t[0, 2])
                pose(x0, x1, y0, y1, d, (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1), np.broadcast_to(n, U.shape + (3,)), mat, g)
        return zb, no, ma, gr

    def rendu(self, w, h, direction=0, tangage=22, sol=8, rim=(150, 190, 255), angle=None):
        yaw = np.pi + (direction * np.pi / 4 if angle is None else angle)
        right = np.array([np.cos(yaw), 0, -np.sin(yaw)]); vers = np.array([np.sin(yaw), 0, np.cos(yaw)])
        ph = np.radians(tangage)
        up = np.array([0, np.cos(ph), 0]) - vers * np.sin(ph); dep = vers * np.cos(ph) + np.array([0, np.sin(ph), 0])
        M = np.stack([right, up, dep])
        ox, oy = w / 2, h - sol
        Z, N, A, G = self._passe(M, w, h, ox, oy, SS)
        # Réduction : la matière majoritaire du pixel, ses normales moyennes.
        bl = lambda a: a.reshape(h, SS, w, SS, *a.shape[2:]).swapaxes(1, 2).reshape(h, w, SS * SS, *a.shape[2:])
        zb, nb, mb, gb = bl(Z), bl(N), bl(A), bl(G)
        plein = (mb >= 0).sum(-1) >= SS * SS * 0.45
        cle = np.where(mb >= 0, gb.astype(int) * 64 + mb, -1)
        poids = (cle[..., :, None] == cle[..., None, :]).sum(-1) * (mb >= 0) + (zb - zb.max(-1, keepdims=True)).clip(-40, 0) * 0.02
        i = poids.argmax(-1)[..., None]
        k = np.take_along_axis(cle, i, -1); sel = (cle == k) & (mb >= 0)
        n = (nb * sel[..., None]).sum(2); n /= np.maximum(1e-6, np.linalg.norm(n, axis=-1, keepdims=True))
        z = np.where(plein, (np.where(sel, zb, 0).sum(-1) / np.maximum(1, sel.sum(-1))), -1e4)
        ma = np.where(plein, np.take_along_axis(mb, i, -1)[..., 0], -1); gr = np.take_along_axis(gb, i, -1)[..., 0]
        # Ombre portée : le même modèle vu depuis la lumière.
        f = LUM; r2 = np.cross([0, 1, 0], f); r2 /= np.linalg.norm(r2); u2 = np.cross(f, r2)
        L = np.stack([r2, u2, f])
        so, *_ = self._passe(L @ M, 2 * w, 2 * h, w, 1.2 * h, 1, False)
        yy, xx = np.mgrid[0:h, 0:w]
        P = np.stack([xx + .5 - ox, oy - yy - .5, z], -1) @ L.T
        px = np.clip((P[..., 0] + w).astype(int), 0, 2 * w - 1); py = np.clip((1.2 * h - P[..., 1]).astype(int), 0, 2 * h - 1)
        omb = (so[py, px] > P[..., 2] + 2.6) & plein
        # Creux : plus bas que son voisinage.
        zz = np.where(plein, z, np.nan); fl = np.zeros_like(z); nbr = np.zeros_like(z)
        pz = np.pad(zz, 3, constant_values=np.nan)
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                if dx * dx + dy * dy <= 10:
                    v = pz[3 + dy:3 + dy + h, 3 + dx:3 + dx + w]; ok = ~np.isnan(v) & plein
                    fl[ok] += np.clip(v[ok] - z[ok], -1.5, 6); nbr += ok
        creux = np.clip(fl / np.maximum(1, nbr) - 0.35, 0, 2.2)
        k = n @ LUM
        t = 0.50 + 0.40 * k + 0.12 * n[..., 1] - 0.26 * omb - 0.16 * creux
        nv = np.digitize(t, [0.27, 0.46, 0.68, 0.885])
        # Un pixel isolé rejoint ses voisins de même matière.
        for _ in range(2):
            pn = np.pad(nv, 1, constant_values=-9); pg = np.pad(cle_reduite(gr, ma), 1, constant_values=-9); c0 = pg[1:-1, 1:-1]
            vs = [np.where(pg[a:a + h, b:b + w] == c0, pn[a:a + h, b:b + w], -9) for a, b in ((0, 1), (2, 1), (1, 0), (1, 2))]
            v = np.stack(vs, -1); ok = v > -9
            seul = plein & (ok.sum(-1) >= 3) & ((v == nv[..., None]).sum(-1) == 0)
            nv = np.where(seul, np.round(np.where(ok, v, 0).sum(-1) / np.maximum(1, ok.sum(-1))).astype(int), nv)
        img = np.zeros((h, w, 4)); R = np.stack([self.mats[m][0] for m in self.noms]); lum = np.array([self.mats[m][1].get('lum', False) for m in self.noms])
        mm = np.maximum(ma, 0)
        nv = np.where(lum[mm], np.clip(np.round(1.2 + 2.8 * n[..., 2]).astype(int), 1, 4), nv)
        img[..., :3] = R[mm, nv]; img[..., 3] = plein * 255
        # Lignes intérieures : là où une autre forme passe devant.
        pz = np.pad(z, 1, constant_values=-1e4); pg = np.pad(np.where(plein, gr, -1), 1, constant_values=-1)
        lig = np.zeros((h, w), bool)
        for a, b in ((0, 1), (2, 1), (1, 0), (1, 2)):
            vz, vg = pz[a:a + h, b:b + w], pg[a:a + h, b:b + w]
            lig |= plein & (vg >= 0) & (vg != gr) & (vz > z + 1.1)
        lig &= ~lum[mm]
        img[lig, :3] = R[mm, 0][lig] * 0.62 + NOIR * 0.2
        # Liseré froid sur le bord haut droit, puis contour teinté.
        pp = np.pad(plein, 2)
        bord = plein & ~pp[2:-2, 3:-1] & ~lum[mm] & ~lig
        haut = plein & ~pp[1:-3, 2:-2] & ~lum[mm] & ~lig & (n[..., 0] > -0.2)
        if rim is not None:
            for b, q in ((bord, .42), (haut, .22)):
                img[b, :3] = img[b, :3] * (1 - q) + np.array(rim) * q
        self._tamponne(img, M, ox, oy, z, w, h)
        ct = np.zeros((h, w, 3)); nb2 = np.zeros((h, w))
        pi = np.pad(R[mm, 0] * plein[..., None], ((1, 1), (1, 1), (0, 0))); p1 = np.pad(plein, 1)
        for a, b in ((0, 1), (2, 1), (1, 0), (1, 2)):
            ct += pi[a:a + h, b:b + w]; nb2 += p1[a:a + h, b:b + w]
        c = (nb2 > 0) & ~plein
        img[c, :3] = (ct[c] / nb2[c][:, None]) * 0.32 + NOIR * 0.75; img[c, 3] = 255
        out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
        out.info['relief'] = self._relief(n, ma, plein, c, ph, w, h)
        return out

    def _relief(self, n, ma, plein, contour, ph, w, h):
        """Image de relief : direction de la surface (droite, haut, vers nous) ; alpha : 255 mat, 170 métal ou verre, 85 lumineux."""
        nat = np.array([85 if o.get('lum') else (170 if (m in METAUX or o.get('met')) else 255) for m, (_, o) in ((k, self.mats[k]) for k in self.noms)])
        v = np.stack([n[..., 0], n[..., 1] * np.cos(ph) + n[..., 2] * np.sin(ph), n[..., 2] * np.cos(ph) - n[..., 1] * np.sin(ph)], -1)
        v = np.where(plein[..., None], v, (0, .35, .94)); v /= np.maximum(1e-6, np.linalg.norm(v, axis=-1, keepdims=True))
        o = np.zeros((h, w, 4), np.uint8)
        o[..., :3] = np.round((np.round(v * 9) / 9 * .5 + .5) * 255)  # peu de directions différentes : fichier léger
        o[..., 3] = np.where(plein, nat[np.maximum(ma, 0)], np.where(contour, 255, 0)); o[o[..., 3] == 0] = 0
        return Image.fromarray(o)

    def _tamponne(self, img, M, ox, oy, z, w, h):
        for p, nrm, motif, pal, marge in self.tampons:
            q, v = M @ p, M @ nrm
            if v[2] < 0.12:
                continue
            m = motif(v) if callable(motif) else motif
            if not m:
                continue
            H, W = len(m), max(len(l) for l in m)
            x0 = int(np.floor(q[0] + ox - W / 2 + .5)); y0 = int(np.floor(oy - q[1] - H / 2 + .5))
            for j, l in enumerate(m):
                for i, c in enumerate(l):
                    x, y = x0 + i, y0 + j
                    if c != '.' and 0 <= x < w and 0 <= y < h and img[y, x, 3] and z[y, x] < q[2] + marge:
                        img[y, x, :3] = pal[c]


def cle_reduite(g, m):
    return g.astype(int) * 64 + m


def coude(a, b, l1, l2, vers):
    """Articulation entre a et b (deux os de longueur l1 et l2), pliée du côté « vers »."""
    a, b, vers = np.array(a, float), np.array(b, float), np.array(vers, float)
    d = b - a; l = np.linalg.norm(d)
    if l > (l1 + l2) * 0.999:
        b = a + d / l * (l1 + l2) * 0.999; d = b - a; l = np.linalg.norm(d)
    l = max(l, abs(l1 - l2) + 1e-3)
    u = d / max(1e-6, np.linalg.norm(d))
    x = (l1 * l1 - l2 * l2 + l * l) / (2 * l)
    n = vers - u * (vers @ u); n /= max(1e-6, np.linalg.norm(n))
    return a + u * x + n * np.sqrt(max(0, l1 * l1 - x * x)), b


def range_image(im, chemin):
    """Écrit l'image et, à côté, son relief (…_n.png)."""
    im.info['relief'].save(chemin.replace('.png', '_n.png'), optimize=True); im.info.pop('relief'); im.save(chemin, optimize=True)


def atlas(images, larg=2048):
    """Range les images rognées dans une planche. images : clé -> (image, x de l'ancre, y de l'ancre)."""
    r = []; reliefs = {}
    for cle, (im, ax, ay) in images.items():
        b = im.getbbox() or (0, 0, 1, 1)
        r.append((b[3] - b[1], cle, im.crop(b), ax - b[0], ay - b[1])); reliefs[cle] = im.info['relief'].crop(b)
    r.sort(key=lambda e: (-e[0], str(e[1])))
    x = y = hl = 0; pos = {}; pl = []
    for ht, cle, im, ax, ay in r:
        if x + im.width + 1 > larg:
            x, y, hl = 0, y + hl + 1, 0
        pl.append((im, x, y)); pos[cle] = [x, y, im.width, im.height, -round(ax), -round(ay)]
        x += im.width + 1; hl = max(hl, ht)
    out = Image.new('RGBA', (larg, y + hl + 1))
    for im, x, y in pl:
        out.paste(im, (x, y))
    rel = Image.new('RGBA', out.size)
    for cle, im in reliefs.items():
        rel.paste(im, tuple(pos[cle][:2]))
    out.info['relief'] = rel
    return out, pos
