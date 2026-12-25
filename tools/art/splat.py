"""A small renderer that turns solid shapes into drawings that look like hand-colored engravings.

Shapes are sampled as dense points with normals. The renderer finds the nearest surface at each
pixel, lays a thin wash of its color, and builds the shade from fine crossing lines.

Space: x to the figure's right, y up, z forward. Metres.
"""
import colorsys
import numpy as np

ELEV = np.radians(33)
LIGHT = np.array([-0.55, 0.70, 0.46]); LIGHT = LIGHT / np.linalg.norm(LIGHT)


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)


class Palette:
    """Materials. Each has five tones, from outline to highlight."""
    def __init__(self):
        self.ids, self.ramps, self.weight = {}, [], []

    def get(self, hexcol, weight=1.0):
        key = (hexcol, weight)
        if key not in self.ids:
            r, g, b = (int(hexcol[i:i + 2], 16) / 255 for i in (0, 2, 4))
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            ramp = []
            # Shadows lean to blue and gain colour. Lights lean to yellow and lose it.
            for k, (dv, ds, mix) in enumerate([(0.27, 1.15, .34), (0.52, 1.12, .22), (0.76, 1.05, .10), (1.0, 1.0, 0), (1.17, 0.80, 0)]):
                c = np.array(colorsys.hsv_to_rgb(h, min(1, s * ds), min(1, v * dv)))
                cool = np.array([.16, .17, .33]) * (0.5 + 0.6 * v)
                c = c * (1 - mix) + cool * mix
                if k == 4:
                    c = np.minimum(1, c * 1.0 + np.array([.05, .04, .0]))
                ramp.append(np.round(c * 255))
            self.ids[key] = len(self.ramps)
            self.ramps.append(ramp)
            self.weight.append(weight)
        return self.ids[key]


PAL = Palette()


class Model:
    def __init__(self, density=0.0065):
        self.p, self.n, self.m, self.d = [], [], [], density
        self.stack = [(np.eye(3), np.zeros(3))]

    # --- transforms
    def push(self, pivot=(0, 0, 0), yaw=0.0, pitch=0.0, roll=0.0, move=(0, 0, 0), scale=1.0):
        cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
        Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])      # yaw > 0 turns to the right
        X = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]])      # pitch > 0 leans forward
        Z = np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
        R = Y @ X @ Z * scale
        pivot = np.asarray(pivot, float)
        t = pivot - R @ pivot + np.asarray(move, float)
        R0, t0 = self.stack[-1]
        self.stack.append((R0 @ R, R0 @ t + t0))

    def pop(self):
        self.stack.pop()

    def at(self, p):
        R, t = self.stack[-1]
        return R @ np.asarray(p, float) + t

    # --- shapes
    def _grid(self, P, centre, mat):
        du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1)
        n = np.cross(du, dv)
        out = P - centre
        flip = np.sign((n * out).sum(-1, keepdims=True)); flip[flip == 0] = 1
        n = unit(n * flip)
        bad = np.abs(n).sum(-1) < 0.5
        n[bad] = unit(out[bad])
        self._add(P.reshape(-1, 3), n.reshape(-1, 3), np.broadcast_to(mat, P.shape[:2]).reshape(-1))

    def _add(self, p, n, m):
        R, t = self.stack[-1]
        self.p.append(p @ R.T + t); self.n.append(unit(n @ R.T)); self.m.append(np.asarray(m, int))

    def tube(self, path, radii, col, ref=(1, 0, 0), paint=None, w=1.0, smooth=True, cap=True):
        """A solid that follows a path. radii: one number or (side, depth) per point.
        paint(u, a) may return colours: u runs along the path, a is the angle from the side axis."""
        path = np.asarray(path, float)
        rad = np.array([(r, r) if np.isscalar(r) else r for r in radii], float)
        seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
        s = np.concatenate([[0], np.cumsum(seg)]); L = s[-1]
        nu = max(4, int(L / self.d))
        u = np.linspace(0, L, nu)
        if smooth and len(path) > 2:
            C, Rr = _smooth(s, path, u), _smooth(s, rad, u)
        else:
            C = np.stack([np.interp(u, s, path[:, k]) for k in range(3)], 1)
            Rr = np.stack([np.interp(u, s, rad[:, k]) for k in range(2)], 1)
        T = unit(np.gradient(C, axis=0))
        ref = np.asarray(ref, float)
        S = unit(ref - T * (T @ ref)[:, None]); B = np.cross(T, S)
        na = max(8, int(2 * np.pi * Rr.max() / self.d))
        a = np.linspace(0, 2 * np.pi, na, endpoint=False)
        P = C[:, None] + S[:, None] * (Rr[:, 0:1] * np.cos(a))[..., None] + B[:, None] * (Rr[:, 1:2] * np.sin(a))[..., None]
        mat = PAL.get(col, w)
        if paint is not None:
            U, A = np.meshgrid(u / L, a, indexing='ij')
            mat = np.full(U.shape, mat)
            for mask, c in paint(U, A):
                mat[mask] = PAL.get(c, 1.6)
        self._grid(P, C[:, None], mat)
        if cap:
            for k, sg in ((0, -1), (-1, 1)):
                q = np.linspace(0, 1, max(2, int(Rr[k].max() / self.d)))[:, None, None]
                D = C[k] + q * (P[k] - C[k])[None]
                D = D.reshape(-1, 3)
                self._add(D, np.tile(T[k] * sg, (len(D), 1)), np.full(len(D), PAL.get(col, w)))

    def ball(self, c, r, col, w=1.0, paint=None):
        r = np.array([r] * 3 if np.isscalar(r) else r, float)
        nt = max(6, int(np.pi * r.max() / self.d)); np_ = nt * 2
        t = np.linspace(0.02, np.pi - 0.02, nt); f = np.linspace(0, 2 * np.pi, np_, endpoint=False)
        T, F = np.meshgrid(t, f, indexing='ij')
        D = np.stack([np.sin(T) * np.sin(F), np.cos(T), np.sin(T) * np.cos(F)], -1)
        n = unit(D / r)
        mat = np.full(T.shape, PAL.get(col, w))
        if paint is not None:
            for mask, cc in paint(D):
                mat[mask] = PAL.get(cc, 1.6)
        self._add((D * r + c).reshape(-1, 3), n.reshape(-1, 3), mat.reshape(-1))

    def box(self, c, size, col, w=1.0):
        h = np.asarray(size, float) / 2
        for ax in range(3):
            i, j = (ax + 1) % 3, (ax + 2) % 3
            a = np.linspace(-h[i], h[i], max(2, int(2 * h[i] / self.d))); b = np.linspace(-h[j], h[j], max(2, int(2 * h[j] / self.d)))
            A, B = np.meshgrid(a, b, indexing='ij')
            for sg in (-1, 1):
                P = np.zeros(A.shape + (3,)); P[..., i] = A; P[..., j] = B; P[..., ax] = sg * h[ax]
                n = np.zeros(3); n[ax] = sg
                P = P.reshape(-1, 3) + np.asarray(c, float)
                self._add(P, np.tile(n, (len(P), 1)), np.full(len(P), PAL.get(col, w)))

    # --- render: thin watercolor washes under engraved lines
    def render(self, yaw, cell, ppm, foot, elev=ELEV, ss=3, seed=0, leafy=False, mask=None):
        """yaw 0 faces away from the viewer, +90 degrees faces right. foot: pixels from the bottom. leafy: draw as foliage.
        mask: three colors. Returns, at half size, how much of each pixel is each of them."""
        P, N, M = np.concatenate(self.p), np.concatenate(self.n), np.concatenate(self.m)
        c, s = np.cos(yaw), np.sin(yaw)
        def view(v):
            f = -v[:, 0] * s + v[:, 2] * c
            return np.stack([v[:, 0] * c + v[:, 2] * s, v[:, 1] * np.cos(elev) + f * np.sin(elev), v[:, 1] * np.sin(elev) - f * np.cos(elev)], 1)
        Q, G = view(P), view(N)
        W = cell * ss
        px = np.floor((Q[:, 0] * ppm + cell / 2) * ss).astype(int); py = np.floor((cell - foot - Q[:, 1] * ppm) * ss).astype(int)
        ok = (px >= 0) & (py >= 0) & (px < W) & (py < W) & (G[:, 2] > -0.3)
        px, py, Q, G, M, P = px[ok], py[ok], Q[ok], G[ok], M[ok], P[ok]
        order = np.argsort(Q[:, 2], kind='stable'); flat = (py * W + px)[order]
        mat = np.full(W * W, -1); dep = np.full(W * W, -99.0); nor = np.zeros((W * W, 3)); hgt = np.zeros(W * W)
        mat[flat] = M[order]; dep[flat] = Q[order, 2]; nor[flat] = G[order]; hgt[flat] = P[order, 1]
        mat, dep, nor, hgt = mat.reshape(W, W), dep.reshape(W, W), nor.reshape(W, W, 3), hgt.reshape(W, W)
        # Close pinholes between samples.
        for _ in range(2):
            hole = mat < 0
            cnt = sum(np.roll(~hole, d, a) for a in (0, 1) for d in (1, -1))
            for a in (0, 1):
                for d in (1, -1):
                    take = hole & (cnt >= 3) & (np.roll(mat, d, a) >= 0) & (mat < 0)
                    for arr in (mat, dep, nor, hgt):
                        arr[take] = np.roll(arr, d, a)[take]
        solid = mat >= 0
        if mask:
            hexes = np.array([mask.index(h) if h in mask else -1 for h, _ in PAL.ids] + [-1])     # last entry: empty
            part = np.stack([hexes[mat] == i for i in range(3)], -1).astype(float); q = ss * 2
            T = lambda a: a.reshape(cell // 2, q, cell // 2, q, -1).mean((1, 3))
            return np.round(T(part) / np.maximum(T(solid.astype(float)), 1e-3) * 255).astype(np.uint8)
        base = np.array(PAL.ramps)[np.maximum(mat, 0)][:, :, 3] / 255.0
        lit = nor @ LIGHT
        yy, xx = np.mgrid[0:W, 0:W]
        rng = np.random.default_rng(seed)
        def blotch(n):
            g = rng.random((n + 1, n + 1)); u = xx / W * n; v = yy / W * n; i, j = u.astype(int), v.astype(int); fu, fv = u - i, v - j
            return (g[j, i] * (1 - fu) + g[j, i + 1] * fu) * (1 - fv) + (g[j + 1, i] * (1 - fu) + g[j + 1, i + 1] * fu) * fv
        def edges(th):
            e = np.zeros((W, W), bool); m2 = np.zeros((W, W), bool); sil = np.zeros((W, W), bool)
            for a in (0, 1):
                for d in (1, -1):
                    nb = np.roll(solid, d, a); nd = np.roll(dep, d, a); nm = np.roll(mat, d, a)
                    sil |= solid & ~nb
                    e |= solid & nb & (nd - dep > th)
                    m2 |= solid & nb & (nm != mat) & (nm > mat)
            return sil, e, m2
        def grow(e, n):
            for _ in range(n):
                e = e | np.roll(e, 1, 0) | np.roll(e, 1, 1)
            return e
        paper = np.array([0.965, 0.925, 0.82]); ink = np.array([0.17, 0.12, 0.11])
        lum = base @ [.3, .55, .15]
        dark = lum < 0.24
        # Thin pigment: the paper shows through the light side.
        gy = lum[..., None]
        wash = (base * 0.82 + gy * 0.18) * 0.80 + paper * 0.20        # old pigment, faded and thin
        wash = wash * (0.93 + 0.14 * blotch(9)[..., None]) * (0.80 + 0.26 * np.clip(lit + 0.25, 0, 1))[..., None]
        hi = np.clip((lit - 0.35) * 1.7, 0, 1)[..., None] * np.where(dark, 0.20, 0.42)[..., None]
        col = wash * (1 - hi) + paper * hi
        sh = lit < 0.12
        col = np.where(sh[..., None], col * np.array([0.72, 0.70, 0.78]), col)
        # Tone comes from line, as on a copperplate: one set of fine lines in half shade, a second across it in deep shade.
        if leafy:
            # Foliage is scribble: short curled strokes, denser away from the light.
            curl = np.sin((xx * 0.9 + 5.0 * np.sin(yy / ss * 0.9)) / ss * 1.9) * np.sin((yy * 1.1 + 5.0 * np.sin(xx / ss * 0.8)) / ss * 1.7)
            tone = np.clip(0.52 - lit, 0, 1)
            col = col * (1.06 - 0.42 * tone[..., None])
            col = np.where((curl > 1.0 - 1.15 * tone)[..., None], col * 0.42 + ink * 0.58, col)
        else:
            bend = hgt * ppm * ss * 0.25                      # lines wrap round the form
            one = (xx * 0.55 + yy + bend) % (2.6 * ss) < ss * 0.62
            two = (xx * 1.1 - yy + bend) % (2.6 * ss) < ss * 0.55
            col = np.where((one & (lit < 0.10))[..., None], col * 0.5 + ink * 0.5, col)
            col = np.where((two & (lit < -0.16))[..., None], col * 0.5 + ink * 0.5, col)
        sil, e, m2 = edges(0.06 if not leafy else 9.0)
        shade_side = lit < 0.30
        # A thin line, firmer on the shaded side and lighter toward the sun. No heavy contour.
        rim = (sil | e) & solid if not leafy else sil & (blotch(40) > 0.55)
        firm = grow(rim, 1) & shade_side & solid
        col = np.where(m2[..., None] & ~rim[..., None], col * 0.62 + ink * 0.38, col)
        col = np.where(rim[..., None], col * 0.25 + ink * 0.75, col)
        col = np.where(firm[..., None], ink * 0.9 + col * 0.1, col)
        col = np.clip(col, 0, 1)
        al = solid.astype(float)
        T = lambda a: a.reshape(cell, ss, cell, ss, -1).mean((1, 3))
        A = T(al); C = T(col * al[..., None]) / np.maximum(A, 1e-3)
        return np.concatenate([np.round(C * 255), np.round(A * 255)], -1).astype(np.uint8)


def _smooth(s, V, u):
    """Catmull-Rom through the points."""
    m = np.gradient(V, s, axis=0) if len(s) > 2 else np.repeat(np.diff(V, axis=0) / np.diff(s)[:, None], 2, 0)
    i = np.clip(np.searchsorted(s, u, side='right') - 1, 0, len(s) - 2)
    h = (s[i + 1] - s[i])[:, None]; t = ((u - s[i])[:, None]) / h
    return ((2 * t**3 - 3 * t**2 + 1) * V[i] + (t**3 - 2 * t**2 + t) * h * m[i]
            + (-2 * t**3 + 3 * t**2) * V[i + 1] + (t**3 - t**2) * h * m[i + 1])


def bleed(img):
    """Give clear pixels the colour of their neighbours, so that smaller copies have no dark fringe."""
    a = img.astype(float); rgb, al = a[..., :3].copy(), a[..., 3] > 0
    for _ in range(6):
        acc = np.zeros_like(rgb); cnt = np.zeros(al.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            r = np.roll(rgb * al[..., None], (dy, dx), (0, 1)); k = np.roll(al, (dy, dx), (0, 1))
            acc += r; cnt += k
        new = ~al & (cnt > 0)
        rgb[new] = acc[new] / cnt[new][:, None]; al = al | new
    out = img.copy(); keep = img[..., 3] > 0; out[~keep, :3] = rgb[~keep]
    return out
