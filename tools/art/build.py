"""Draws every sprite and tile into assets/art. Run: python3 tools/art/build.py [name ...]

Everything is drawn as a hand-colored copperplate engraving: thin washes, fine lines, tone from hatching.

Sprite sheets have eight rows. Row 0 faces away from the viewer. Each next row turns 45 degrees to the right.
"""
import os, sys
from multiprocessing import Pool
os.environ.setdefault('OMP_NUM_THREADS', '1')
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from splat import Model, bleed, PAL, unit
from figures import KIT, COAT, MANE, SHANK, soldier, rider, cannon

OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'art')
PPM = 36                      # pixels to a metre of figure
FOOT = [('stand', 0)] + [('march', i / 6) for i in range(6)] + [('aim', 0), ('aim', 1), ('load', 0), ('load', 1)] + [('charge', i / 4) for i in range(4)] + [('dead', 0)]
CREW = [('ram', 0) if p == 'aim' or (p == 'load' and t == 0) else (('ram', 1) if p == 'load' else (p, t)) for p, t in FOOT]
HORSE = [('stand', 0)] + [('walk', i / 6) for i in range(6)] + [('gallop', i / 6) for i in range(6)] + [('fight', 0), ('fight', 1), ('dead', 0)]


def sheet(models, cell, foot):
    return np.concatenate([np.concatenate([bleed(m.render(np.radians(45 * d), cell, PPM, foot, seed=d)) for m in models], 1) for d in range(8)], 0)


def coat_mask(name):
    """Red: coat, green: mane and tail, blue: lower legs. Half the size of the sheet it belongs to."""
    models = [rider(name, *f) for f in HORSE]
    return np.concatenate([np.concatenate([m.render(np.radians(45 * d), 144, PPM, 39, mask=[COAT, MANE, SHANK]) for m in models], 1) for d in range(8)], 0)


def figure(name):
    if name.endswith('_cannon'):
        return sheet([cannon(name[:2], 0), cannon(name[:2], 0.3)], 144, 39)
    if 'horse' in KIT[name]:
        return sheet([rider(name, *f) for f in HORSE], 144, 39)
    return sheet([soldier(name, *f) for f in (CREW if name.endswith('gun') else FOOT)], 120, 21)


# --- Trees and bushes ---------------------------------------------------------

def V(*a):
    return np.array(a, float)


def tree(kind, seed):
    r = np.random.default_rng(seed); m = Model()
    if kind == 'oak':
        m.tube([(0, 0, 0), (0.03, 0.5, 0), (0, 1.5, 0)], [0.21, 0.14, 0.11], '6b4a33')
        for a in (0.5, 2.6, 4.4):
            m.tube([(0, 1.0, 0), (np.cos(a) * .7, 1.9, np.sin(a) * .7)], [0.1, 0.05], '6b4a33', smooth=False)
        # A tall, full crown of many small clumps, wide low down and rounded at the top.
        blobs = [((0, 2.2, 0), .85), ((0, 2.9, 0), .7)]
        for _ in range(46):
            h = r.uniform(0, 1); a = r.uniform(0, 2 * np.pi); w = 1.12 * np.sqrt(max(0.05, 1 - (h * 1.45 - .45) ** 2)) * r.uniform(.72, 1.0)
            blobs.append(((np.cos(a) * w, 1.35 + h * 2.35, np.sin(a) * w), r.uniform(.22, .40)))
        col = ['728a3c', '85954a', '5f7a38'][seed % 3]
    elif kind == 'poplar':
        m.tube([(0, 0, 0), (0, 1.2, 0)], [0.15, 0.11], '7a5c42')
        blobs = [((r.uniform(-.13, .13), h, r.uniform(-.13, .13)), 0.46 * np.sin(np.pi * ((h - .5) / 4.2) ** .7) + .14) for h in np.linspace(0.9, 4.3, 14)]
        col = '6d8640'
    elif kind == 'spruce':
        # A dark spire. Each tier of boughs droops, and the tiers stand a little apart.
        m.tube([(0, 0, 0), (0, 4.4, 0)], [0.12, 0.02], '5a4636')
        blobs = []; tall = r.uniform(4.2, 4.6)
        for h in np.arange(0.6, tall, 0.2):
            w = 0.80 * (1 - (h - .5) / (tall - .4)) + .02
            for a in np.linspace(0, 2 * np.pi, max(4, int(w * 11)), endpoint=False) + r.uniform(0, 1):
                q = w * r.uniform(.72, 1.05)
                blobs += [((np.cos(a) * q, h - q * .20, np.sin(a) * q), .07 + .07 * w), ((np.cos(a) * q * .5, h, np.sin(a) * q * .5), .07 + .13 * w)]
        col = ['5a6b48', '52634a'][seed % 2]
    elif kind == 'pine':
        # The pine of the sandy Mark: a long bare trunk, red above, with a flat ragged crown.
        lean = r.uniform(-.12, .12); m.tube([(0, 0, 0), (lean * .4, 1.6, 0)], [0.14, 0.11], '5f4a3a'); m.tube([(lean * .4, 1.6, 0), (lean, 3.5, 0)], [0.11, 0.06], '96603f')
        blobs = []; col = ['56683f', '5d6e45'][seed % 2]
        for _ in range(7):
            a = r.uniform(0, 6.28); h = r.uniform(2.6, 4.0); q = r.uniform(.25, .85) * (1 if h < 3.6 else .5); c = V(lean + np.cos(a) * q, h, np.sin(a) * q)
            m.tube([(lean, h - .35, 0), c], [0.04, 0.02], '7a5640', smooth=False)
            blobs += [(c + r.normal(size=3) * (.24, .06, .24), r.uniform(.15, .26)) for _ in range(6)]
    elif kind == 'birch':
        m.tube([(0, 0, 0), (.06, 1.6, 0), (0, 3.6, 0)], [0.09, 0.07, 0.025], 'd9d2c0')
        for h in (.4, .9, 1.3, 1.9): m.box((.05, h, .05), (.14, .05, .14), '3a332d')
        blobs = []; col = '86965a'
        for _ in range(34):
            h = r.uniform(0, 1); a = r.uniform(0, 6.28); w = .62 * np.sin(np.pi * (.15 + h * .8)) * r.uniform(.5, 1.0); blobs.append(((np.cos(a) * w, 1.5 + h * 2.5 - w * .25, np.sin(a) * w), r.uniform(.12, .21)))
    elif kind == 'plum':
        # The orchards along Bohemian roads: short, round and a little crooked.
        m.tube([(0, 0, 0), (.08, .5, 0), (0, 1.0, .03)], [0.11, 0.08, 0.07], '5f4b3d')
        for a in (0.4, 2.5, 4.6): m.tube([(0, .9, 0), (np.cos(a) * .4, 1.4, np.sin(a) * .4)], [0.05, 0.03], '5f4b3d', smooth=False)
        blobs = [(V3(r, .75) * (1, .62, 1) + (0, 1.62, 0), r.uniform(.17, .30)) for _ in range(32)]; col = ['6d8048', '76854a'][seed % 2]
    elif kind == 'bare':
        # An oak or beech before the leaves open: a trunk, forks and fine twigs.
        blobs = []; col = '7a6a50'
        def grow(a, d, long, thick, deep):
            b = a + d * long; mid = (a + b) / 2 + r.normal(size=3) * long * .06
            m.tube([a, mid, b], [thick, thick * .85, thick * .68], '6a5442' if deep > 2 else '7a6350', smooth=False)
            if deep:
                for _ in range(3):
                    n = r.normal(size=3); e = unit(d + unit(n - d * (n @ d)) * r.uniform(.35, .85) + V(0, .15, 0)); grow(b, e, long * r.uniform(.62, .85), max(thick * .60, .016), deep - 1)
        grow(V(0, 0, 0), V(0, 1, 0), 1.15, .15, 5)
    elif kind == 'mulberry':
        # Cut back every year for silkworm leaves: a thick short trunk and a tight round head.
        m.tube([(0, 0, 0), (0.05, 0.6, 0), (0, 1.25, 0)], [0.17, 0.13, 0.16], '6f5842')
        blobs = [((0, 1.9, 0), .55)] + [(V3(r, .85) * (1, .8, 1) + (0, 1.95, 0), r.uniform(.2, .34)) for _ in range(30)]
        col = ['7d8f45', '8a9450'][seed % 2]
    elif kind == 'cypress':
        m.tube([(0, 0, 0), (0, .7, 0)], [0.1, 0.09], '6b513c')
        blobs = [((r.uniform(-.05, .05), h, r.uniform(-.05, .05)), .34 * np.sin(np.pi * ((h - .25) / 4.5) ** .6) + .07) for h in np.linspace(.5, 4.4, 17)]
        col = '55683f'
    else:
        blobs = [(V3(r, 0.42) * (1, .4, 1) + (0, .3, 0), r.uniform(.24, .4)) for _ in range(8)]
        col = '6b8038'
    for c, rad in blobs:
        m.ball(np.asarray(c, float), (rad, rad * .8, rad), col)
    # Break each ball into leaves: push small cells in and out, and tilt their normals.
    P, N = [], []
    for p, n, mt in zip(m.p, m.n, m.m):
        if mt[0] == PAL.get(col):
            q = np.floor(p / 0.10).astype(int)
            h = ((q[:, 0] * 73856093) ^ (q[:, 1] * 19349663) ^ (q[:, 2] * 83492791)) & 1023
            p = p + n * ((h / 1023) * 0.14 - 0.04)[:, None]
            k = np.stack([np.sin(h * 1.7), np.sin(h * 2.9), np.sin(h * 4.1)], 1)
            n = unit(n + k * 0.62)
        P.append(p); N.append(n)
    m.p, m.n = P, N
    return m


def V3(r, s):
    v = r.normal(size=3); return v / np.linalg.norm(v) * s * r.uniform(.45, 1.0)


# --- Flags --------------------------------------------------------------------

def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)])


def flag_design(side):
    n = 30; a = np.zeros((n, n, 3), int); y, x = np.mgrid[0:n, 0:n]; c = (n - 1) / 2
    if side == 'fr':                 # the 1804 pattern: white diamond, blue and red corners, gold lettering
        a[:] = rgb('f4efe0')
        out = np.abs(x - c) + np.abs(y - c) > c + 0.6
        a[out & ((x < c) == (y < c))] = rgb('34529f'); a[out & ((x < c) != (y < c))] = rgb('c23b34')
        for cy, w in ((8, 3), (11, 6), (14, 8), (17, 7), (20, 4)):
            for k in range(-w, w + 1):
                if (k * 7 + cy) % 4:
                    a[cy, int(c + k)] = rgb('c99a34')
        for q in ((4, 4), (4, 25), (25, 4), (25, 25)):
            for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                a[q[0] + dy, q[1] + dx] = rgb('edc552')
    elif side == 'ba':               # white and blue lozenges
        u, v = (x + y * 0.5) / 6.0, (x - y * 0.5) / 6.0
        a[:] = rgb('f4efe0'); a[(np.floor(u) + np.floor(v)) % 2 == 0] = rgb('6f93c4')
    elif side == 'wu':               # yellow with three black antlers, inside a red border
        a[:] = rgb('e0b84a')
        e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); a[e < 3] = rgb('a83a32'); a[e == 3] = rgb('2b2a30')
        for cy in (9, 15, 21):
            a[cy, 7:23] = rgb('2b2a30')
            for k in (8, 12, 16, 20):
                a[cy - 3:cy, k] = rgb('2b2a30')
    elif side == 'sa':               # white, with the black and gold bars and the green crown of rue
        a[:] = rgb('f4efe0')
        e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); a[e < 2] = rgb('4f77a8'); a[e == 3] = rgb('c99a34')
        s = (np.abs(x - c) < 7) & (y > 7) & (y < 24 - np.maximum(0, np.abs(x - c) - 3))
        a[s] = rgb('d9a93a'); a[s & (y % 4 < 2)] = rgb('2b2a30')
        a[s & (np.abs((x - c) - (y - 15)) < 1.6)] = rgb('4c8a4e')
    elif side == 'fo':               # a white cross, with blue and red quarters: an old French regiment
        a[:] = rgb('34529f'); a[(x < c) != (y < c)] = rgb('b5453c'); a[(np.abs(x - c) < 3.2) | (np.abs(y - c) < 3.2)] = rgb('f4efe0')
        for cy in (4, 11, 18, 25):
            a[cy, 14:16] = rgb('d9b246')
        for cx in (4, 11, 18, 25):
            a[14:16, cx] = rgb('d9b246')
    elif side == 'nl':               # orange, white and blue bands, with the lion of the States General
        a[:] = rgb('d9772c'); a[y > 9] = rgb('f4efe0'); a[y > 19] = rgb('3d5a8c')
        lion = ["..##...#..", ".####.##..", "..###.#..#", "...####..#", "..######.#", ".#.#####.#", "#..######.", "...##.##..", "..##...##.", ".##....##."]
        for j, row in enumerate(lion):
            for i, ch in enumerate(row):
                if ch == '#': a[10 + j, 10 + i] = rgb('a83a32')
    elif side == 'hk':               # blue, with a white star and the striped lion
        a[:] = rgb('6f93c4'); u, v = x - c, y - c; r = np.hypot(u, v); th = np.arctan2(v, u)
        a[r < 9 + 4 * np.cos(th * 8)] = rgb('f4efe0'); s = r < 6; a[s] = rgb('c23b34'); a[s & (y % 3 == 0)] = rgb('f4efe0')
        e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); a[e < 2] = rgb('d9b246')
    elif side == 'ff':               # red, with the crowned white eagle of the city
        a[:] = rgb('a83a32'); e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); a[e < 2] = rgb('f4efe0')
        bird = [".......cc.........", "......####........", ".....cc###........", "#.....####......#.", "##.....###.....##.", "###....###....###.", "####..#####..####.", "#################.", ".###############..",
                "..#.#########.#...", "....#########.....", ".....#######......", "...#..#####..#....", "...####.#.####....", "......#####.......", ".....#.###.#......", "....#..#.#..#....."]
        for j, row in enumerate(bird):
            for i, ch in enumerate(row):
                if ch == '#': a[6 + j, 7 + i] = rgb('f4efe0')
                if ch == 'c': a[6 + j, 7 + i] = rgb('d9b246')
    elif side == 'pr':               # white, with a black eagle and black wedges from the corners
        a[:] = rgb('f4efe0'); u, v = np.abs(x - c), np.abs(y - c)
        a[(np.abs(u - v) < np.maximum(0, (u + v - 12) * .16)) & (u + v > 12)] = rgb('2b2a30')
        a[u ** 2 + v ** 2 < 92] = rgb('d9b246'); a[u ** 2 + v ** 2 < 78] = rgb('f4efe0')
        bird = [".......##.......", "......####......", "#......##......#", "##....####....##", "####.######.####", "################", ".##############.", "..############..", "....########....", ".....######.....", "....#.####.#....", "......####......", ".....##..##....."]
        for j, row in enumerate(bird):
            for i, ch in enumerate(row):
                if ch == '#': a[8 + j, 7 + i] = rgb('2b2a30')
    elif side == 're':               # white, with the double eagle of the Empire and a border of red and blue
        a[:] = rgb('f4efe0'); e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); w = ((x + y) // 4) % 2
        a[(e < 3) & (w == 0)] = rgb('a83a32'); a[(e < 3) & (w == 1)] = rgb('4f6fa0')
        bird = ["...##......##...", "....##....##....", "#....##..##....#", "##....####....##", "####.######.####", "################", ".##############.", "..####cccc####..", "....##cccc##....", ".....######.....", "....#.####.#....", "......####......", ".....##..##....."]
        for j, row in enumerate(bird):
            for i, ch in enumerate(row):
                if ch != '.': a[8 + j, 7 + i] = rgb('2b2a30' if ch == '#' else 'd9b246')
    elif side == 'gb':               # the crosses of England and Scotland, as before 1801
        a[:] = rgb('34486f'); a[(np.abs(x - y) < 2.6) | (np.abs(x + y - n + 1) < 2.6)] = rgb('f4efe0')
        a[(np.abs(x - c) < 5) | (np.abs(y - c) < 5)] = rgb('f4efe0'); a[(np.abs(x - c) < 3) | (np.abs(y - c) < 3)] = rgb('b03a32')
    else:                            # yellow, black double eagle, flamed border
        a[:] = rgb('eebf3f')
        e = np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)); along = np.where((y == e) | (y == n - 1 - e), x, y)
        tri = np.abs((along % 5) - 2)
        b = e < 4
        a[b] = rgb('f4efe0'); a[b & (e <= 3 - tri)] = rgb('c23b34'); a[(e < 2) & (tri == 2)] = rgb('2b2a30')
        bird = ["....#.#....#.#....", "...##.##..##.##...", "....###.##.###....", "#....##.##.##....#", "##...########...##", "###.##########.###", "##################",
                "##.############.##", "#..#####cc#####..#", "...#.###cc###.#...", ".....########.....", "...#..######..#...", "..##...####...##..", "......######......", ".....##.##.##....."]
        for j, row in enumerate(bird):
            for i, ch in enumerate(row):
                if ch == '#': a[7 + j, 6 + i] = rgb('2b2a30')
                if ch == 'c': a[7 + j, 6 + i] = rgb('c23b34')
    return a


# Eight trees for each region: four for the woods, two for the roadside, two bushes.
TREES = dict(
    danube=[('oak', 1), ('oak', 2), ('oak', 3), ('oak', 8), ('poplar', 4), ('poplar', 5), ('bush', 6), ('bush', 7)],
    veneto=[('mulberry', 1), ('oak', 2), ('mulberry', 3), ('poplar', 8), ('cypress', 4), ('poplar', 5), ('bush', 6), ('mulberry', 7)],
    bavaria=[('spruce', 1), ('spruce', 2), ('spruce', 3), ('bare', 8), ('bare', 4), ('bare', 5), ('bare', 6), ('spruce', 7)],
    flanders=[('oak', 11), ('poplar', 12), ('poplar', 13), ('oak', 14), ('poplar', 15), ('poplar', 16), ('bush', 17), ('bush', 18)],
    brandenburg=[('pine', 21), ('pine', 22), ('pine', 23), ('birch', 24), ('birch', 25), ('poplar', 26), ('bush', 27), ('birch', 28)],
    bohemia=[('oak', 31), ('spruce', 32), ('oak', 33), ('oak', 38), ('plum', 34), ('plum', 35), ('bush', 36), ('plum', 37)])


def trees(region):
    ms = [tree(*t) for t in TREES[region]]
    return np.concatenate([bleed(m.render(0.3, 192, PPM, 18, leafy=TREES[region][i][0] != 'bare', seed=i)) for i, m in enumerate(ms)], 1)


def flags():
    out = []
    for side in ('fr', 'au', 'ba', 'wu', 'sa', 'fo', 'nl', 'hk', 'gb', 'ao', 'ff', 'pr', 're'):
        big = Image.fromarray(flag_design(side).astype(np.uint8)).resize((240, 240), 0).filter(ImageFilter.ModeFilter(9)).filter(ImageFilter.GaussianBlur(1.2))
        d = np.array(big).astype(float); row = []
        d = d * .8 + np.array([246, 236, 209]) * .2
        for f in range(4):
            H, W = 288, 192; im = np.zeros((H, W, 4)); y, x = np.mgrid[0:H, 0:W]
            pole = np.abs(x - 42) < 3.2
            im[pole & (y > 24)] = (122, 80, 46, 255); im[(np.abs(x - 42) < 4.5) & (y > 6) & (y <= 26)] = (214, 172, 80, 255)
            u = (x - 45) / 120.0; ph = u * 7.5 - f * np.pi / 2; dy = np.sin(ph) * 8 * u + u * 9; v = (y - 33 - dy) / 114.0
            on = (u >= 0) & (u < 1) & (v >= 0) & (v < 1)
            sh = np.where(np.cos(ph) > 0, 1 + .14 * np.cos(ph), 1 + .30 * np.cos(ph))
            im[on, :3] = np.clip(d[(v[on] * 239).astype(int), (u[on] * 239).astype(int)] * sh[on][:, None], 0, 255); im[on, 3] = 255
            hatch = on & ((x + y) % 5 < 1.5) & (np.cos(ph) < -.25); im[hatch, :3] = im[hatch, :3] * .5 + 20
            al = im[..., 3] > 0; e = np.zeros_like(al)
            for k in range(1, 3):
                for ax in (0, 1):
                    e |= al & (~np.roll(al, k, ax) | ~np.roll(al, -k, ax))
            im[e, :3] = (58, 43, 36)
            a = im[..., 3:] / 255; T = lambda q: q.reshape(H // 2, 2, W // 2, 2, -1).mean((1, 3))
            A = T(a); C = T(im[..., :3] * a) / np.maximum(A, 1e-3)
            row.append(bleed(np.concatenate([C, A * 255], -1).astype(np.uint8)))
        out.append(np.concatenate(row, 1))
    return np.concatenate(out, 0)


PLANTS = dict(
    danube=dict(grass=['6f7f4d', '8d9a63', '55603f'], wheat=['a98a52', 'c2a56a', '86693f'], bloom=['#e7d9a0', '#cf5a45', '#e5b83f'], tall=1.0),
    veneto=dict(grass=['788a45', '95a054', '5c6b38'], wheat=['8a9a4c', 'a5ad5c', '6b7a3c'], bloom=['#d9483a', '#d9483a', '#ece2c0'], tall=1.1),
    bavaria=dict(grass=['93855c', 'a89a6c', '716845'], wheat=['6f8350', '86965c', '596a42'], bloom=['#a89a6c', '#93855c', '#c8b98a'], tall=.62),
    flanders=dict(grass=['647a49', '7f945a', '4b5f3a'], wheat=['93905a', 'ada56a', '726f42'], bloom=['#e6dfc6', '#6f86b0', '#d9b246'], tall=.95),
    brandenburg=dict(grass=['8b8a5e', 'a39c70', '6d7048'], wheat=['b09c62', 'c6b27c', '8a784a'], bloom=['#9a7f9c', '#cfc49a', '#8f7392'], tall=.85),
    bohemia=dict(grass=['6d7e49', '87955c', '546239'], wheat=['b08d4e', 'c5a566', '876a3c'], bloom=['#e9e2cc', '#c9583f', '#7f93b8'], tall=1.05))


def vine():
    """Two vines strung between stakes, in the Venetian way."""
    n = 256; r = np.random.default_rng(5); im = Image.new('RGBA', (n, n)); d = ImageDraw.Draw(im)
    for x in (52, 204):
        d.line([(x, n - 1), (x + r.integers(-5, 6), n * .36)], fill='#6b523c', width=9)
        d.line([(x + 6, n - 1), (x + 12, n * .72), (x - 4, n * .5)], fill='#55402f', width=7)
    d.line([(0, n * .47), (52, n * .42), (128, n * .49), (204, n * .42), (n, n * .47)], fill='#55402f', width=5)
    for _ in range(330):
        x = r.uniform(0, n); y = n * (.45 + .05 * np.cos(x / 24)) + abs(r.normal()) * n * .13 - 14; q = r.uniform(6, 12)
        d.ellipse([x - q, y - q * .8, x + q, y + q * .8], fill='#' + ['7d8f45', '94a052', '5f7038', '4a5830'][r.choice(4, p=[.35, .25, .25, .15])])
    return np.array(im.resize((64, 64), Image.LANCZOS))


def tufts(region):
    """Eight small plants in a row: three grasses, two flowers, two wheat, one hedge or vine. 4 metres wide each."""
    kit = PLANTS[region]
    px, k = 64, 4; n = px * k; out = []
    grass, wheat_cols = kit['grass'], kit['wheat']
    for i in range(7):
        r = np.random.default_rng(40 + i); im = Image.new('RGBA', (n, n)); d = ImageDraw.Draw(im)
        wheat = i in (5, 6); tall = (.5 if wheat else .30 + .05 * (i % 3)) * kit['tall']
        for b in range(34 if wheat else (13 if i < 3 else 11)):
            x = n * (.5 + (r.random() - .5) * (.92 if wheat else .5)); h = n * tall * r.uniform(.65, 1.1); bend = n * r.uniform(-.09, .09)
            d.line([(x, n - 1), (x + bend * .3, n - h * .6), (x + bend, n - h)], fill='#' + (wheat_cols if wheat else grass)[r.integers(0, 3)], width=4)
            if wheat and region == 'danube':
                s = n // 40; d.ellipse([x + bend - s, n - h - 3 * s, x + bend + s, n - h + s], fill='#' + wheat_cols[0])
            if i in (3, 4) and b % 2 == 0:
                s = n // 34; d.ellipse([x + bend - s, n - h - s, x + bend + s, n - h + s], fill=kit['bloom'][(b // 2 + i) % 3])
        out.append(bleed(np.array(im.resize((px, px), Image.LANCZOS))))
    out.append(bleed(vine() if region == 'veneto' else tree('bush', 6).render(0.3, px, 34, 6, leafy=region in ('danube', 'flanders', 'bohemia'))))
    return np.concatenate(out, 1)


HOUSES = dict(
    danube=dict(),
    veneto=dict(wall='e6cfa2', stone='cdbb94', roof='b9704c', shut='6f7f5c', door='84603f', frame=False),
    bavaria=dict(wall='e2dac6', beam='3a2b24', stone='b9b2a0', roof='77685a', shut='6a5a48', door='6f5239', shingle=True),
    flanders=dict(wall='b98268', beam='8a5a48', stone='cfc4a8', roof='8d5a4a', shut='4c7350', door='5a4030', frame=False),
    brandenburg=dict(wall='c59a7c', beam='4a382e', stone='b7ac94', roof='a0604a', shut='5b7276', door='5f4636'),
    bohemia=dict(wall='e4c98c', stone='c9bb98', roof='7a6350', shut='8a4a3a', door='6a4c34', frame=False))


def house(region):
    """Four 256-pixel tiles in a row: long wall, gable wall, roof, stone."""
    K = 4; r = np.random.default_rng(3)
    C = dict(wall='f3e8cb', beam='4a352a', stone='d9ccaa', roof='c4705a', glass='7f8f96', shut='7f9a78', door='a27a55', ink='2c1f1c')
    kit = HOUSES[region]; C.update({k: v for k, v in kit.items() if k in C})
    im = Image.new('RGB', (256 * K, 64 * K), '#' + C['wall']); d = ImageDraw.Draw(im)
    def rect(x, y, w, h, c, o=True): d.rectangle([x * K, y * K, (x + w) * K, (y + h) * K], fill='#' + C[c], outline='#' + C['ink'] if o else None, width=2)
    for t in (0, 64):
        rect(t, 54, 64, 10, 'stone')
        for y in range(54, 64, 4):
            for x in range(0, 64, 8): xx = t + (x + (y // 4 % 2) * 4) % 64; d.line([xx * K, y * K, xx * K, (y + 4) * K], fill='#' + C['ink'], width=2)
            d.line([t * K, y * K, (t + 64) * K, y * K], fill='#' + C['ink'], width=2)
        if not kit.get('frame', True):
            # Lime plaster, flaked to the brick near the ground.
            for _ in range(26):
                x, y, q = t + r.uniform(1, 58), 53 - abs(r.normal()) * 9, r.uniform(1.5, 5); d.ellipse([x * K, y * K, (x + q) * K, (y + q * .45) * K], fill='#c79a74')
            continue
        d.line([(t + 4) * K, 29 * K, (t + 27) * K, 52 * K], fill='#' + C['beam'], width=9)
        for x in (0, 30, 61): rect(t + x, 0, 3, 54, 'beam', False)
        for y in (0, 26, 51): rect(t, y, 64, 3, 'beam', False)
    for x, y in ((12, 7), (43, 7), (43, 32), (76, 32), (107, 7), (76, 7)):
        rect(x - 4, y, 4, 13, 'shut'); rect(x + 10, y, 4, 13, 'shut'); rect(x, y, 10, 13, 'glass')
        d.line([(x + 5) * K, y * K, (x + 5) * K, (y + 13) * K], fill='#' + C['wall'], width=4); d.line([x * K, (y + 6) * K, (x + 10) * K, (y + 6) * K], fill='#' + C['wall'], width=4)
    rect(102, 30, 14, 34, 'door')
    for x in (105, 109, 113): d.line([x * K, 31 * K, x * K, 64 * K], fill='#' + C['ink'], width=2)
    rect(128, 0, 64, 64, 'roof', False)
    for j, y in enumerate(range(0, 64, 4)):
        for x in range(0, 64, 4):
            xx = 128 + (x + (j % 2) * 2) % 64; v = r.uniform(.86, 1.12); c = tuple(int(q) for q in np.clip(rgb(C['roof']) * v, 0, 255))
            d.rectangle([xx * K, y * K, min(192, xx + 4) * K, (y + 4) * K], fill=c)
            if r.random() < .55: d.line([xx * K, y * K, xx * K, (y + 3) * K], fill='#' + C['ink'], width=2)
        d.line([128 * K, (y + 4) * K, 192 * K, (y + 4) * K], fill='#' + C['ink'], width=2)
    rect(192, 0, 64, 64, 'wall', False)
    for y in range(0, 64, 8):
        if r.random() < .7: d.line([192 * K, y * K, 256 * K, y * K], fill='#a8987c', width=2)
        for x in range(0, 64, 16):
            if r.random() < .6: xx = 192 + (x + (y // 8 % 2) * 8) % 64; d.line([xx * K, y * K, xx * K, (y + 8) * K], fill='#a8987c', width=2)
    a = np.array(im).astype(float)
    # a ruled ink frame on each tile gives every wall its drawn corner
    for t in range(3):
        a[:, t * 256:t * 256 + 5] = rgb(C['ink']); a[:, t * 256 + 251:t * 256 + 256] = rgb(C['ink'])
    return np.clip(a, 0, 255)


def make(name):
    draw = dict(flags=flags).get(name, (lambda: dict(trees=trees, house=house, tufts=tufts)[name.split('_')[0]](name.split('_')[1])) if name.split('_')[0] in ('trees', 'house', 'tufts') else lambda: coat_mask(name[:-5]) if name.endswith('_coat') else figure(name))
    Image.fromarray(np.asarray(draw()).astype(np.uint8)).save(f'{OUT}/{name}.png')
    return name


if __name__ == '__main__':
    names = sys.argv[1:] or list(KIT) + [k + '_coat' for k in KIT if 'horse' in KIT[k]] + ['fr_cannon', 'au_cannon', 'ba_cannon', 'wu_cannon', 'sa_cannon', 'flags'] + [f'{a}_{b}' for a in ('trees', 'house', 'tufts') for b in TREES]
    with Pool() as p:
        for n in p.imap_unordered(make, names, chunksize=1):
            print(n, flush=True)
