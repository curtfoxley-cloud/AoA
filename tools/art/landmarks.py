"""Draws the landmarks: one sheet of eight views for the battlefield, and one small picture for the campaign map.

Run: python3 tools/art/landmarks.py [town ...], then python3 tools/art/landmarks.py --atlas, then sh tools/art/import.sh.
Each landmark is drawn as it stood in its war. sim/landmarks.gd holds its name and its facts, and docs/landmarks.md the sources.
Shapes are in metres: x across, y up, z toward the front of the building.
"""
import os, sys
from multiprocessing import Pool
os.environ.setdefault('OMP_NUM_THREADS', '1')
import numpy as np
from PIL import Image
from splat import Model, bleed

OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'art')
UNIT = 40.0                   # metres in one unit of the renderer, so that lines stay as fine as on the figures
CELL, FOOT = 320, 66        # battlefield: pixels, and pixels below the middle of the ground
# Metres to a pixel. The hills need more room. sim/landmarks.gd marks the same towns as wide.
WIDE = ['passau', 'udine', 'trieste', 'laibach', 'graz', 'salzburg', 'linz', 'krems', 'brunn', 'pressburg', 'namur', 'nijmegen', 'kassel', 'regensburg', 'lille', 'prague', 'eisenach', 'glatz']
SCALE = lambda town: 0.82 if town in WIDE else 0.6
FINE = {'sluis': .055, 'roermond': .08, 'leuven': .08, 'frankfurt': .12, 'innsbruck': .12, 'olmutz': .06, 'schweidnitz': .10}     # small buildings fill the map picture too, so they need more points
MINI = 144                    # map: pixels
ORDER = ['ulm', 'augsburg', 'ingolstadt', 'regensburg', 'landshut', 'munich', 'passau', 'innsbruck', 'trent', 'milan', 'verona', 'udine',
         'trieste', 'laibach', 'villach', 'graz', 'salzburg', 'linz', 'budweis', 'krems', 'vienna', 'brunn', 'pressburg',
         'lille', 'bruges', 'ghent', 'antwerp', 'brussels', 'mons', 'leuven', 'namur', 'liege', 'sluis', 'middelburg', 'bergen',
         'breda', 'rotterdam', 'denbosch', 'nijmegen', 'roermond', 'maastricht', 'aachen', 'kassel', 'frankfurt',
         'berlin', 'dresden', 'breslau', 'schweidnitz', 'prague', 'magdeburg', 'wittenberg', 'torgau', 'halle', 'leipzig', 'naumburg', 'bautzen',
         'erfurt', 'eisenach', 'bamberg', 'pilsen', 'koniggratz', 'olmutz', 'glatz']
COLUMNS = 8

STONE, PALE, BRICK, PLASTER = 'c9b996', 'ddd2b4', 'ab6a50', 'e2d3ab'
TILE, SLATE, COPPER, LEAD = 'a5563f', '6b7078', '6f9c86', '8c9296'
DARK, GOLD, ROCK, GRASS = '4a3f38', 'c79a3c', '9a8d74', '8a8f5a'


class Build(Model):
    def __init__(self, density=0.17):
        super().__init__(density)
        self.push(scale=1 / UNIT)

    def face(self, a, b, c, d, col, out, w=1.0):
        """A flat face with corners a b c d. out: a point inside the building, which the face looks away from."""
        a, b, c, d, out = (np.asarray(v, float) for v in (a, b, c, d, out))
        nu = max(2, int(max(np.linalg.norm(b - a), np.linalg.norm(c - d)) / self.d)); nv = max(2, int(max(np.linalg.norm(d - a), np.linalg.norm(c - b)) / self.d))
        u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing='ij'); u, v = u[..., None], v[..., None]
        P = ((a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v).reshape(-1, 3)
        n = np.cross(b - a, d - a); n = n if np.linalg.norm(n) > 1e-6 else np.cross(c - d, a - d)
        n = n / np.linalg.norm(n); n = n * np.sign(n @ ((a + b + c + d) / 4 - out) or 1)
        from splat import PAL
        self._add(P, np.tile(n, (len(P), 1)), np.full(len(P), PAL.get(col, w)))

    def block(self, x, z, w, l, h, col, y=0.0):
        self.box((x, y + h / 2, z), (w, h, l), col)

    def gable(self, x, z, w, l, y, rise, roof, wall, over=0.8):
        """A roof whose ridge runs along z."""
        W, L = w / 2 + over, l / 2 + over; mid = (x, y, z)
        for s in (-1, 1):
            self.face((x, y + rise, z - L), (x, y + rise, z + L), (x + s * W, y, z + L), (x + s * W, y, z - L), roof, mid)
            self.face((x, y + rise, z + s * l / 2), (x, y + rise, z + s * l / 2), (x + w / 2, y, z + s * l / 2), (x - w / 2, y, z + s * l / 2), wall, mid)

    def hip(self, x, z, w, l, y, rise, roof):
        W, L = w / 2 + .8, l / 2 + .8; r = max(0.0, L - W); mid = (x, y, z)
        for s in (-1, 1):
            self.face((x, y + rise, z - r), (x, y + rise, z + r), (x + s * W, y, z + L), (x + s * W, y, z - L), roof, mid)
            self.face((x, y + rise, z + s * r), (x, y + rise, z + s * r), (x + W, y, z + s * L), (x - W, y, z + s * L), roof, mid)

    def windows(self, x, z, w, l, y, h, n, wide=1.6, ends=0, col=DARK):
        """Tall dark openings: n along each long wall, and some on the end walls."""
        for s in (-1, 1):
            for i in range(n):
                self.box((x + s * w / 2, y + h / 2, z - l / 2 + l * (i + .5) / n), (0.5, h, wide), col)
            for i in range(ends):
                self.box((x - w / 2 + w * (i + .5) / ends, y + h / 2, z + s * l / 2), (wide, h, 0.5), col)

    def hall(self, x, z, w, l, h, rise, wall=STONE, roof=TILE, n=7, ribs=True):
        self.block(x, z, w, l, h, wall); self.gable(x, z, w, l, h, rise, roof, wall)
        self.windows(x, z, w, l, h * .28, h * .52, n, max(1.4, l / n * .32))
        if ribs:
            for s in (-1, 1):
                for i in range(n + 1):
                    self.box((x + s * (w / 2 + .9), h * .45, z - l / 2 + l * i / n), (1.8, h * .9, 1.3), wall)

    def basilica(self, x, z, w, l, h, rise, wall=STONE, roof=TILE, n=8):
        """A high nave between two lower aisles."""
        self.block(x, z, w, l, h * .52, wall)
        for s in (-1, 1):
            self.face((x + s * w * .24, h * .70, z - l / 2), (x + s * w * .24, h * .70, z + l / 2), (x + s * (w / 2 + .6), h * .50, z + l / 2), (x + s * (w / 2 + .6), h * .50, z - l / 2), roof, (x, 0, z))
        self.windows(x, z, w, l, h * .12, h * .30, n, l / n * .34)
        self.block(x, z, w * .48, l, h, wall); self.gable(x, z, w * .48, l, h, rise, roof, wall)
        self.windows(x, z, w * .48, l, h * .74, h * .20, n, l / n * .34)

    def apse(self, x, z, r, h, rise, wall=STONE, roof=TILE):
        self.tube([(x, 0, z), (x, h, z)], [r, r], wall, smooth=False); self.spire(x, z, h, r * 1.08, rise, roof, 10)

    def tower(self, x, z, w, h, wall=STONE, y=0.0, stages=3, wide=None, clock=False):
        self.block(x, z, w, w, h, wall, y)
        for i in range(stages):
            t = y + h * (i + 1) / stages; e = h / stages
            self.box((x, t, z), (w + 1.0, 0.9, w + 1.0), wall)
            self.windows(x, z, w, w, t - e * .78, e * .52, 1 if w < 9 else 2, wide or w * .16, 1 if w < 9 else 2)
        if clock:
            for s in (-1, 1):
                self.ball((x + s * w / 2, y + h * .80, z), (.5, w * .27, w * .27), 'efe6cc'); self.ball((x, y + h * .80, z + s * w / 2), (w * .27, w * .27, .5), 'efe6cc')

    def spire(self, x, z, y, r, h, col, sides=8, top=0.0, turn=None):
        """A pyramid with flat sides. r: from the middle to a corner. top: the same at the upper end."""
        t = np.arange(sides + 1) * 2 * np.pi / sides + (np.pi / sides if turn is None else turn)
        for a, b in zip(t[:-1], t[1:]):
            lo = [(x + r * np.sin(q), y, z + r * np.cos(q)) for q in (a, b)]; hi = [(x + top * np.sin(q), y + h, z + top * np.cos(q)) for q in (a, b)]
            self.face(hi[0], hi[1], lo[1], lo[0], col, (x, y, z))

    def turned(self, x, z, y, rings, col):
        """A round shape, such as a dome. rings: [radius, height above y] from the bottom up."""
        self.tube([(x, y + h, z) for _, h in rings], [max(r, .05) for r, _ in rings], col, smooth=False)

    def onion(self, x, z, y, r, h, col=COPPER):
        self.turned(x, z, y, [[r * .92, 0], [r * 1.06, h * .10], [r * 1.0, h * .22], [r * .62, h * .38], [r * .34, h * .46], [r * .36, h * .58], [r * .40, h * .66], [r * .16, h * .78], [r * .05, h]], col)

    def cross(self, x, z, y, s=3.0):
        self.box((x, y + s / 2, z), (.7, s, .7), GOLD); self.box((x, y + s * .62, z), (s * .55, .7, .7), GOLD)

    def pins(self, x, z, y, w, h, col=STONE, r=1.0):
        for a in (-1, 1):
            for b in (-1, 1):
                self.spire(x + a * w / 2, z + b * w / 2, y, r, h, col, 4)

    def hill(self, w, l, h, rock=0.5, seed=1):
        """A steep hill with a flat top and bare rock on the upper part."""
        r = np.random.default_rng(seed); nt = 520; na = 1500
        t, a = np.meshgrid(np.linspace(0, 1, nt), np.linspace(0, 2 * np.pi, na, endpoint=False), indexing='ij')
        ph = r.uniform(0, 6.28, 6); wob = 1 + .06 * np.sin(3 * a + ph[0]) + .05 * np.sin(7 * a + ph[1]) + .025 * np.sin(17 * a + ph[2] + t * 9)
        q = np.where(t < .35, t / .35 * .56, .56 + (t - .35) / .65 * .44)
        y = np.where(t < .35, h, h * (1 - ((t - .35) / .65)) ** 1.25) + np.where(t < .35, 0, .7 * np.sin(23 * a + 11 * t + ph[3]))
        P = np.stack([w / 2 * q * wob * np.sin(a), y, l / 2 * q * wob * np.cos(a)], -1)
        from splat import PAL
        mat = np.where((y > h * (1 - rock)) & (t > .35), PAL.get(ROCK), PAL.get(GRASS))
        self._grid(P, np.array([0, -h, 0.0]), mat)

    def wall(self, pts, h, y=0.0, col=STONE, thick=2.4, teeth=False):
        for a, b in zip(pts, pts[1:]):
            a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); n = np.array([d[1], -d[0]]) / L * thick / 2
            for s in (-1, 1):
                self.face((*(a + n * s)[[0]], y + h, (a + n * s)[1]), (*(b + n * s)[[0]], y + h, (b + n * s)[1]), (*(b + n * s)[[0]], y, (b + n * s)[1]), (*(a + n * s)[[0]], y, (a + n * s)[1]), col, (*((a + b) / 2)[[0]], y, ((a + b) / 2)[1]))
            self.face((a[0] + n[0], y + h, a[1] + n[1]), (b[0] + n[0], y + h, b[1] + n[1]), (b[0] - n[0], y + h, b[1] - n[1]), (a[0] - n[0], y + h, a[1] - n[1]), col, (a[0], y, a[1]))
            if teeth:
                for i in range(int(L / 5)):
                    p = a + d * (i + .5) / int(L / 5); self.box((p[0], y + h + .8, p[1]), (2.2, 1.8, 2.2), col)

    def keep(self, x, z, r, h, y=0.0, col=STONE, roof=TILE, rise=9.0):
        self.tube([(x, y, z), (x, y + h, z)], [r, r], col, smooth=False)
        if roof:
            self.spire(x, z, y + h, r * 1.2, rise, roof, 12)
        for s in range(3):
            self.box((x + r * np.sin(s * 2.1), y + h * .7, z + r * np.cos(s * 2.1)), (1.4, 3.0, 1.4), DARK)

    def palace(self, x, z, w, l, h, y=0.0, col=PLASTER, roof=TILE, rows=3, n=9, rise=7.0):
        self.block(x, z, w, l, h, col, y)
        for i in range(rows):
            self.windows(x, z, w, l, y + h * (i + .28) / rows, h / rows * .46, max(2, int(n * l / max(w, l))), 1.6, max(2, int(n * w / max(w, l))))
        self.hip(x, z, w, l, y + h, rise, roof) if l >= w else self._hipx(x, z, w, l, y + h, rise, roof)

    def _hipx(self, x, z, w, l, y, rise, roof):
        self.push(pivot=(x, 0, z), yaw=np.pi / 2); self.hip(x, z, l, w, y, rise, roof); self.pop()

    def gothic_front(self, w, z, h, wall, twin):
        """Two square towers at the front. twin: their height, width, and what tops them."""
        for s in (-1, 1):
            self.tower(s * (w - twin[1]) / 2, z, twin[1], twin[0], wall, stages=4)


# --- 1809 ---------------------------------------------------------------------

def ulm(m):          # the tower stopped in 1543 and had no spire until 1890
    m.basilica(0, -14, 48, 86, 38, 13, BRICK, TILE, 9); m.apse(0, -58, 11, 26, 12, BRICK, TILE)
    m.tower(0, 36, 25, 70, STONE, stages=4); m.pins(0, 36, 70, 22, 9, STONE, 2.0); m.spire(0, 36, 70, 14, 9, TILE, 4)
    for s in (-1, 1):
        m.tower(s * 17, -44, 9, 42, BRICK, stages=3); m.spire(s * 17, -44, 42, 6.5, 7, TILE, 4)

def augsburg(m):     # the Perlach tower and Elias Holl's town hall
    m.palace(-20, 0, 34, 44, 38, 0, PLASTER, TILE, 5, 6, 5); m.block(-20, 0, 15, 44, 48, PLASTER); m.gable(-20, 0, 15, 44, 48, 9, TILE, PLASTER)
    m.windows(-20, 0, 15, 44, 40, 4, 1, 2, 3)
    for s in (-1, 1):
        m.tower(-20 + s * 14.5, 0, 9, 46, PLASTER, stages=4); m.onion(-20 + s * 14.5, 0, 46, 5.4, 13)
    m.tower(24, 6, 10.5, 54, PALE, stages=5, clock=True); m.turned(24, 6, 54, [[4.6, 0], [4.6, 7]], PALE); m.onion(24, 6, 61, 5, 13)

def ingolstadt(m):   # two towers set cornerwise and never finished
    m.block(0, -8, 34, 78, 26, BRICK); m.gable(0, -8, 34, 78, 26, 27, TILE, BRICK); m.windows(0, -8, 34, 78, 7, 14, 9, 2.8)
    for s, h in ((-1, 58), (1, 64)):
        m.push(pivot=(s * 19, 0, 32), yaw=np.pi / 4); m.tower(s * 19, 32, 14, h, BRICK, stages=5); m.spire(s * 19, 32, h, 10, 5, TILE, 4); m.pop()

def regensburg(m):   # the cathedral had no spires before 1859; the bridge still had its north tower in April 1809
    m.push(move=(0, 0, -52)); m.basilica(0, -6, 38, 70, 32, 13, PALE, TILE, 7); m.apse(0, -42, 9, 24, 11, PALE)
    for s in (-1, 1):
        m.tower(s * 13, 32, 13, 50, PALE, stages=4); m.spire(s * 13, 32, 50, 9.5, 4, TILE, 4)
    m.pop()
    n = 9
    for i in range(n + 1):
        x = -86 + 172 * i / n; m.block(x, 34, 7, 13, 11, STONE)
        for s in (-1, 1): m.spire(x, 34 + s * 7, 0, 4.6, 7, STONE, 4)
    m.block(0, 34, 180, 9, 5, STONE, 9); m.wall([(-90, 29.8), (90, 29.8)], 2.2, 14, STONE, 1); m.wall([(-90, 38.2), (90, 38.2)], 2.2, 14, STONE, 1)
    for i in range(n): m.box((-86 + 172 * (i + .5) / n, 4.2, 34), (11.6, 8.4, 8.4), '5d6a68')
    m.tower(-92, 34, 11, 32, PLASTER, stages=3, clock=True); m.spire(-92, 34, 32, 8.5, 13, TILE, 4)
    m.tower(92, 34, 12, 34, STONE, stages=3); m.spire(92, 34, 34, 9, 10, TILE, 4)

def landshut(m):     # a brick tower of about 130 m
    m.hall(0, -18, 29, 76, 29, 21, BRICK, TILE, 9); m.apse(0, -56, 12, 27, 17, BRICK)
    m.tower(0, 27, 15, 66, BRICK, stages=5, clock=True); m.turned(0, 27, 66, [[7, 0], [6.4, 20]], BRICK); m.pins(0, 27, 66, 13, 12, STONE, 1.6)
    m.spire(0, 27, 86, 7.4, 5, STONE, 8, 5.4); m.turned(0, 27, 90, [[5, 0], [4.4, 11]], BRICK); m.spire(0, 27, 101, 5.4, 29, SLATE); m.cross(0, 27, 129)

def munich(m):       # two towers of about 98 m with domes
    m.hall(0, -12, 40, 92, 32, 24, BRICK, TILE, 10); m.apse(0, -57, 17, 30, 19, BRICK)
    for s in (-1, 1):
        m.tower(s * 14.5, 38, 13.5, 62, BRICK, stages=5, clock=True); m.turned(s * 14.5, 38, 62, [[6.6, 0], [6.4, 17]], BRICK)
        m.turned(s * 14.5, 38, 79, [[7.0, 0], [7.6, 3], [7.0, 7.5], [4.6, 11], [2.2, 13.0], [1.5, 15], [1.6, 17], [.2, 20]], COPPER)

def passau(m):       # the fortress over the Danube
    m.hill(190, 120, 46, .55, 3); m.palace(-14, -6, 54, 17, 17, 46, PLASTER, TILE, 3, 9); m.palace(26, 2, 16, 34, 14, 46, PLASTER, TILE, 3, 7)
    m.tower(-34, 8, 12, 27, STONE, 46, 3); m.spire(-34, 8, 73, 9, 9, TILE, 4); m.tower(8, 12, 9, 22, PALE, 46, 3); m.onion(8, 12, 68, 4.6, 9)
    m.wall([(-50, 24), (-8, 30), (42, 24), (48, -16)], 9, 42, STONE, 2.4, True); m.keep(-50, 22, 5, 14, 42); m.keep(43, 23, 5, 13, 42)

def innsbruck(m):    # the court church
    m.block(0, -6, 24, 54, 21, PLASTER); m.gable(0, -6, 24, 54, 21, 15, TILE, PLASTER); m.windows(0, -6, 24, 54, 6, 11, 7, 2.6)
    m.tower(8, -36, 9, 34, PLASTER, stages=4, clock=True); m.onion(8, -36, 34, 5.0, 17); m.palace(-28, 4, 20, 52, 14, 0, PLASTER, TILE, 2, 8)
    m.hip(0, 27, 18, 9, 9, 5, TILE); m.block(0, 26, 17, 9, 9, PALE)

def trent(m):        # the castle of the prince-bishops
    m.block(0, 0, 150, 66, 6, STONE); m.keep(-24, -6, 9.5, 40, 6, STONE, None); m.wall([(-24 + 9.5 * np.cos(a), -6 + 9.5 * np.sin(a)) for a in np.linspace(0, 6.28, 9)], 2, 46, STONE, 1.4, True)
    m.palace(-24, 8, 44, 24, 22, 6, PALE, TILE, 3, 8); m.palace(34, 2, 52, 28, 19, 6, PLASTER, TILE, 3, 9); m.palace(4, 4, 18, 22, 16, 6, PALE, TILE, 3, 4)
    m.wall([(-75, 33), (75, 33), (75, -33)], 10, 0, STONE, 2.6, True); m.wall([(-75, 33), (-75, -33)], 10, 0, STONE, 2.6, True); m.keep(-75, 33, 6, 14); m.keep(75, 33, 6, 14); m.tower(66, -24, 11, 32, STONE, stages=3); m.spire(66, -24, 32, 9, 5, TILE, 4)

def milan(m):        # the great spire stood; the front was nearly done
    W = 'e6dcc6'
    m.block(0, -4, 66, 112, 26, W); m.block(0, -4, 44, 112, 34, W); m.block(0, -4, 20, 112, 44, W); m.block(0, -26, 88, 30, 34, W); m.block(0, -26, 88, 14, 43, W); m.apse(0, -62, 16, 36, 7, W, W)
    m.windows(0, -4, 66, 112, 6, 14, 10, 2.8); m.windows(0, 0, 44, 104, 28, 4, 10, 2); m.windows(0, 0, 20, 104, 36, 6, 10, 2); m.windows(0, -26, 88, 30, 8, 18, 2, 4)
    z1 = 52
    for x, h in ((-33, 32), (-22, 40), (-10, 51), (10, 51), (22, 40), (33, 32)):
        m.box((x, h / 2, z1), (3.4, h, 3.4), W); m.spire(x, z1, h, 2.4, 11, W, 4)
    for x in (-27, -16, 0, 16, 27): m.box((x, 5, z1), (5, 10, .8), DARK); m.box((x, 18, z1), (3, 7, .8), DARK)
    for z in np.linspace(-56, 44, 11):
        for s in (-1, 1):
            m.box((s * 33.6, 14, z), (2.4, 28, 2), W); m.spire(s * 33.6, z, 28, 1.7, 11, W, 4); m.spire(s * 22, z, 34, 1.5, 11, W, 4); m.spire(s * 10, z, 44, 1.4, 9, W, 4)
    m.turned(0, -26, 44, [[9, 0], [8, 13]], W); m.spire(0, -26, 57, 8, 15, W, 8, 2.4); m.spire(0, -26, 71, 2.6, 34, W); m.box((0, 106.5, -26), (1.4, 4, 1.4), GOLD)
    for a in range(8): m.spire(8.6 * np.cos(a * .785), -26 + 8.6 * np.sin(a * .785), 55, 1.3, 13, W, 4)

def verona(m):       # the inner ring of two tiers, and four arches of the outer one
    A = 'cdb08c'; n = 48
    e = lambda t, a, b: (a * np.cos(t), b * np.sin(t))
    for t0, t1 in zip(np.linspace(0, 2 * np.pi, n + 1)[:-1], np.linspace(0, 2 * np.pi, n + 1)[1:]):
        p, q = e(t0, 69, 55), e(t1, 69, 55); i0, i1 = e(t0, 65, 51), e(t1, 65, 51); f0, f1 = e(t0, 37, 22), e(t1, 37, 22); mid = (0, 0, 0)
        m.face((p[0], 18, p[1]), (q[0], 18, q[1]), (q[0], 0, q[1]), (p[0], 0, p[1]), A, mid); m.face((p[0], 18, p[1]), (q[0], 18, q[1]), (i1[0], 18, i1[1]), (i0[0], 18, i0[1]), A, mid)
        m.face((i0[0], 18, i0[1]), (i1[0], 18, i1[1]), (f1[0], 1.5, f1[1]), (f0[0], 1.5, f0[1]), 'd8c29c', (0, -400, 0))
        c = e((t0 + t1) / 2, 69.2, 55.2)
        for y in (1, 10): m.box((c[0], y + 2.8, c[1]), (3.6, 5.6, 3.6), DARK)
    for k in range(9):
        r = k / 9; ring = [(e(t, 65 - 28 * r, 51 - 29 * r)) for t in np.linspace(0, 2 * np.pi, 160)]
        m.tube([(x, 18.3 - 16.5 * r, z) for x, z in ring], [.5] * 160, 'a98d68', ref=(0, 1, 0), smooth=False, cap=False)
    m.face((-37, 1.4, -22), (37, 1.4, -22), (37, 1.4, 22), (-37, 1.4, 22), 'd3bd92', (0, -50, 0))
    for k in range(5):
        t = 1.15 + k * .125; x, z = e(t, 76, 62); m.box((x, 15, z), (3.2, 30, 3.2), A)
    for y in (9.6, 19.2, 29.2):
        a, b = e(1.13, 76, 62), e(1.67, 76, 62); m.wall([e(1.13 + .54 * k / 6, 76, 62) for k in range(7)], 1.8, y, A, 2.6)

def udine(m):
    m.hill(170, 110, 26, .1, 5); m.palace(10, 0, 62, 24, 23, 26, PALE, TILE, 3, 11, 6); m.palace(10, 0, 22, 28, 26, 26, PALE, TILE, 3, 4, 6)
    m.tower(-42, 2, 7, 32, STONE, 26, 4); m.turned(-42, 2, 58, [[3.4, 0], [3.4, 6]], STONE); m.turned(-42, 2, 64, [[4, 0], [3.6, 3], [1.4, 6], [.2, 8]], COPPER); m.box((-42, 74, 2), (1.6, 4, 1), GOLD)
    m.block(-34, -12, 12, 22, 9, PLASTER, 26); m.gable(-34, -12, 12, 22, 35, 5, TILE, PLASTER)

def trieste(m):
    m.hill(180, 120, 22, .15, 6); m.push(move=(0, 22, 0)); m.block(-22, 0, 34, 40, 9, STONE); m.block(-22, 0, 14, 40, 14, STONE); m.gable(-22, 0, 14, 40, 14, 5, TILE, STONE); m.gable(-22, 0, 36, 40, 9, 5, TILE, STONE)
    m.ball((-22, 11, 20.2), (4, 4, .6), DARK); m.tower(-42, 16, 11, 24, STONE, stages=2); m.hip(-42, 16, 11, 11, 24, 4, TILE)
    m.wall([(12, 22), (52, 14), (48, -28), (14, -22), (12, 22)], 14, 0, STONE, 3, True); m.keep(12, 22, 8, 15, 0, STONE, None); m.keep(52, 14, 6, 15, 0, STONE, None); m.palace(32, -8, 20, 14, 18, 0, PLASTER, TILE, 3, 5); m.pop()

def laibach(m):
    m.hill(200, 130, 50, .12, 7); m.push(move=(0, 50, 0)); m.palace(0, -20, 60, 13, 15, 0, PLASTER, TILE, 2, 9); m.palace(-28, 2, 12, 40, 14, 0, PLASTER, TILE, 2, 7); m.palace(28, 4, 12, 36, 13, 0, PLASTER, TILE, 2, 7)
    m.wall([(-34, 24), (0, 30), (34, 22)], 11, 0, STONE, 2.4, True); m.keep(-34, 24, 7, 17); m.keep(34, 22, 7, 16); m.tower(8, -18, 9, 25, STONE, stages=3); m.spire(8, -18, 25, 8, 8, TILE, 4); m.pop()

def villach(m):
    m.hall(0, -16, 24, 54, 17, 17, PLASTER, TILE, 7); m.tower(0, 26, 12, 50, STONE, stages=5, clock=True); m.pins(0, 26, 50, 11, 9, STONE, 1.6); m.spire(0, 26, 50, 7, 44, SLATE)

def graz(m):         # still a fortress in the summer of 1809
    m.hill(210, 130, 60, .35, 8); m.push(move=(0, 60, 0)); m.palace(-8, -12, 46, 14, 14, 0, PLASTER, TILE, 2, 8); m.palace(-34, 6, 14, 28, 13, 0, PLASTER, TILE, 2, 6)
    m.wall([(-50, 20), (-10, 30), (36, 26), (52, 2)], 9, -5, STONE, 2.6, True); m.keep(-50, 18, 6, 14, -5); m.turned(-12, 14, 0, [[6, 0], [6, 27]], STONE); m.onion(-12, 14, 27, 6.6, 12, TILE)
    m.tower(46, 14, 10, 20, PLASTER, -9, 2); m.block(46, 14, 14, 14, 3.6, '7a5a40', 11); m.block(46, 14, 10, 10, 9, PLASTER, 14)
    for s in (-1, 1): m.ball((46 + s * 5, 19, 14), (.6, 4.4, 4.4), 'efe6cc'); m.ball((46, 19, 14 + s * 5), (4.4, 4.4, .6), 'efe6cc')
    m.spire(46, 14, 23, 9, 11, TILE, 4); m.pop()

def salzburg(m):
    m.hill(230, 130, 58, .75, 9); m.push(move=(0, 58, 0)); W = 'ddd6c2'
    m.palace(0, -4, 44, 26, 30, 0, W, SLATE, 4, 7, 8); m.palace(-34, -2, 28, 18, 21, 0, W, SLATE, 3, 6); m.palace(36, 0, 26, 18, 18, 0, W, SLATE, 3, 6)
    for x, z in ((-20, 11), (22, 11), (22, -18), (-20, -18)): m.keep(x, z, 5, 32, 0, W, SLATE, 8)
    m.wall([(-66, 14), (-24, 26), (30, 26), (62, 10), (58, -16)], 13, -7, W, 2.6, True); m.keep(-66, 14, 7, 18, -7, W, SLATE); m.keep(62, 10, 7, 17, -7, W, SLATE); m.keep(4, 27, 6, 16, -7, W, SLATE); m.pop()

def linz(m):         # the pilgrim church on the Pöstlingberg
    m.hill(230, 150, 56, .08, 10); m.push(move=(0, 56, 0)); m.block(0, -4, 20, 34, 17, PLASTER); m.gable(0, -4, 20, 34, 17, 9, TILE, PLASTER); m.windows(0, -4, 20, 34, 5, 8, 4, 2.4); m.block(0, -4, 34, 14, 15, PLASTER)
    for s in (-1, 1): m.tower(s * 11, 15, 8, 26, PLASTER, stages=3); m.onion(s * 11, 15, 26, 4.8, 14)
    m.block(0, 15, 14, 7, 21, PLASTER); m.box((0, 4, 18.6), (4, 8, .6), DARK); m.wall([(-34, 26), (34, 26)], 5, 0, STONE); m.pop()

def budweis(m):
    m.block(-24, -6, 26, 52, 18, PLASTER); m.gable(-24, -6, 26, 52, 18, 15, TILE, PLASTER); m.windows(-24, -6, 26, 52, 5, 9, 6, 2.6); m.tower(6, 10, 13, 48, STONE, stages=4, clock=True)
    m.block(6, 10, 16, 16, 1.6, STONE, 48); m.block(6, 10, 10.5, 10.5, 8, PLASTER, 49); m.spire(6, 10, 57, 9, 6, TILE, 4, 3.4); m.turned(6, 10, 63, [[2.4, 0], [2.4, 4], [.2, 9]], COPPER)

def krems(m):        # Göttweig abbey on its hill
    m.hill(260, 170, 48, .05, 11); m.push(move=(0, 48, 0)); m.palace(0, -30, 110, 15, 17, 0, PLASTER, TILE, 3, 17); m.palace(-50, 2, 14, 56, 16, 0, PLASTER, TILE, 3, 9); m.palace(50, 2, 14, 56, 16, 0, PLASTER, TILE, 3, 9)
    m.block(0, -4, 20, 42, 20, PLASTER); m.gable(0, -4, 20, 42, 20, 10, TILE, PLASTER)
    for s in (-1, 1): m.tower(s * 11, 18, 9, 27, PALE, stages=3); m.spire(s * 11, 18, 27, 7, 6, TILE, 4); m.onion(s * 50, 31, 21, 6, 9); m.block(s * 50, 31, 15, 15, 21, PLASTER)
    m.pop()

def vienna(m):       # one finished tower of about 136 m, and a stump with a cap
    m.hall(0, -2, 40, 88, 26, 38, STONE, '8b8f5c', 9); m.apse(0, -48, 12, 24, 14, STONE, SLATE)
    for i in range(7): m.box((10.6, 45, -38 + i * 12), (1, 9, 3), 'd8c98a'); m.box((-10.6, 45, -38 + i * 12), (1, 9, 3), 'd8c98a')
    for s in (-1, 1): m.tower(s * 15, 42, 8, 46, STONE, stages=5); m.spire(s * 15, 42, 46, 5.4, 18, STONE)
    m.tower(31, -10, 17, 56, STONE, stages=4); m.pins(31, -10, 56, 15, 20, STONE, 2.2); m.turned(31, -10, 56, [[7.6, 0], [6.8, 20]], STONE); m.pins(31, -10, 72, 11, 16, STONE, 1.6); m.spire(31, -10, 76, 7.0, 58, STONE); m.cross(31, -10, 132, 4)
    m.tower(-31, -10, 17, 52, STONE, stages=4); m.turned(-31, -10, 52, [[6, 0], [6, 6]], STONE); m.turned(-31, -10, 58, [[6.4, 0], [5.6, 4], [2, 7], [2, 9], [.2, 12]], COPPER)

def brunn(m):        # the Spielberg, fortress and prison
    m.hill(220, 150, 42, .1, 12); m.push(move=(0, 42, 0)); m.palace(0, -18, 76, 14, 15, 0, PLASTER, TILE, 2, 13); m.palace(-34, 6, 14, 40, 14, 0, PLASTER, TILE, 2, 7); m.palace(34, 6, 14, 40, 14, 0, PLASTER, TILE, 2, 7); m.palace(0, 20, 60, 12, 12, 0, PLASTER, TILE, 2, 10)
    m.tower(0, 20, 9, 24, PLASTER, stages=3, clock=True); m.spire(0, 20, 24, 7, 9, TILE, 4); m.wall([(-62, 0), (-44, 38), (44, 38), (62, 0), (44, -36)], 9, -6, BRICK, 5); m.pop()

def pressburg(m):    # gutted by fire in 1811, whole in 1809
    m.hill(210, 140, 44, .3, 13); m.push(move=(0, 44, 0)); W = 'e4dcc4'; m.palace(0, -18, 52, 13, 27, 0, W, TILE, 4, 9); m.palace(0, 18, 52, 13, 27, 0, W, TILE, 4, 9); m.palace(-22, 0, 13, 48, 27, 0, W, TILE, 4, 8); m.palace(22, 0, 13, 48, 27, 0, W, TILE, 4, 8)
    for x, z, w, h in ((-27, 23, 14, 42), (27, 23, 9, 36), (27, -23, 9, 36), (-27, -23, 9, 36)): m.tower(x, z, w, h, W, stages=4); m.spire(x, z, h, w * .74, 9, TILE, 4)
    m.wall([(-60, 10), (-40, 38), (42, 38), (58, 6)], 8, -5, STONE, 3, True); m.pop()


# --- 1747 ---------------------------------------------------------------------

def lille(m):        # Vauban's five-pointed citadel
    pts = []
    for i in range(5):
        a = i * 2 * np.pi / 5 + np.pi / 2
        for d, r in ((-.42, 66), (-.22, 72), (0, 98), (.22, 72), (.42, 66)): pts.append((r * np.cos(a + d), r * np.sin(a + d)))
    pts.append(pts[0]); m.wall(pts, 11, 0, BRICK, 7); m.wall(pts, 1.4, 11, GRASS, 6)
    for k in range(5):
        a = k * 2 * np.pi / 5 + np.pi / 2 + np.pi / 5; m.push(yaw=-(a - np.pi / 2)); m.palace(0, 44, 40, 9, 9, 0, PLASTER, SLATE, 2, 8, 6); m.pop()
    m.push(yaw=np.pi / 5); m.block(0, 64, 18, 10, 15, PALE); m.box((0, 5, 69.4), (6, 9, .8), DARK); m._hipx(0, 64, 18, 10, 15, 7, SLATE); m.pop()
    m.block(0, 0, 14, 20, 9, PALE); m.gable(0, 0, 14, 20, 9, 6, SLATE, PALE); m.spire(0, 6, 14, 2.6, 10, SLATE)

def _halles(m, w, l, h, wall=BRICK, roof=TILE):
    m.block(0, -l / 2 + 6, w, l, h, wall); m.windows(0, -l / 2 + 6, w, l, h * .35, h * .4, 6, 2, 7); m._hipx(0, -l / 2 + 6, w, l, h, 9, roof) if w > l else m.hip(0, -l / 2 + 6, w, l, h, 9, roof)

def bruges(m):       # the wooden spire burned in 1741 and was not rebuilt
    _halles(m, 62, 48, 17); m.tower(0, 6, 15, 30, BRICK, stages=2); m.pins(0, 6, 30, 14, 9, STONE, 1.8); m.tower(0, 6, 13, 22, BRICK, 30, 2); m.pins(0, 6, 52, 12, 8, STONE, 1.6)
    m.turned(0, 6, 52, [[6.4, 0], [6.4, 1]], STONE); m.spire(0, 6, 52, 6.6, 29, STONE, 8, 6.2)
    for a in range(8): q = a * np.pi / 4; m.box((6.1 * np.sin(q), 66, 6 + 6.1 * np.cos(q)), (1.7, 18, 1.7), DARK)
    m.spire(0, 6, 81, 6.4, 2, SLATE)

def ghent(m):
    _halles(m, 30, 44, 18, STONE, SLATE); m.tower(0, 14, 13, 58, STONE, stages=4, clock=True); m.pins(0, 14, 58, 12, 11, STONE, 1.7); m.turned(0, 14, 58, [[5, 0], [4.8, 8]], '7a6048'); m.spire(0, 14, 66, 5.8, 21, SLATE); m.box((0, 88, 14), (5, 1.6, 1.4), GOLD); m.box((2, 89.6, 14), (1.2, 2.4, 1.2), GOLD)

def antwerp(m):      # one finished tower of 123 m, and one that stopped
    m.basilica(0, -14, 54, 92, 34, 15, PALE, SLATE, 9); m.block(0, -26, 74, 15, 33, PALE); m.push(pivot=(0, 0, -26), yaw=np.pi / 2); m.gable(0, -26, 15, 74, 33, 13, SLATE, PALE); m.pop(); m.apse(0, -62, 13, 28, 13, PALE, SLATE)
    m.turned(0, -26, 44, [[6, 0], [6, 8]], PALE); m.turned(0, -26, 52, [[7, 0], [5.6, 4], [2.4, 6], [2.4, 9], [.2, 14]], SLATE)
    m.tower(-17, 38, 15, 62, PALE, stages=4, clock=True); m.pins(-17, 38, 62, 13, 13, PALE, 1.9); m.spire(-17, 38, 62, 7.4, 22, PALE, 8, 5.6); m.pins(-17, 38, 82, 8, 10, PALE, 1.4); m.spire(-17, 38, 84, 5.4, 17, PALE, 8, 2.6); m.spire(-17, 38, 100, 3.0, 21, PALE); m.cross(-17, 38, 120)
    m.tower(17, 38, 15, 46, PALE, stages=3); m.spire(17, 38, 46, 9.5, 5, SLATE, 4)

def brussels(m):     # the tower is off the middle
    m.palace(-4, 0, 62, 15, 21, 0, PALE, SLATE, 3, 15, 15)
    for x in (-35, 27): m.box((x, 14, 8), (2.4, 28, 2.4), PALE); m.spire(x, 8, 28, 2, 9, PALE)
    for i in range(12): m.box((-33 + i * 5.2, 3, 8), (2.8, 6, .8), DARK)
    m.tower(2, 6, 11, 46, PALE, stages=4); m.pins(2, 6, 46, 10, 14, PALE, 1.5); m.spire(2, 6, 46, 5.4, 26, PALE, 8, 4.0); m.pins(2, 6, 68, 5.4, 9, PALE, 1.1); m.spire(2, 6, 72, 3.6, 21, PALE); m.box((2, 95, 6), (1.6, 5, 1.2), GOLD); m.box((3.4, 96, 6), (3, .8, .8), GOLD)

def mons(m):         # the only Baroque belfry in Belgium
    m.hill(120, 90, 12, 0, 14); m.push(move=(0, 12, 0)); m.tower(0, 0, 14, 48, STONE, stages=4, clock=True); m.turned(0, 0, 48, [[7.4, 0], [6.8, 4], [4.6, 8], [4, 9], [4, 15]], SLATE); m.onion(0, 0, 63, 4.8, 13, SLATE); m.cross(0, 0, 75)
    for s in (-1, 1):
        for q in (-1, 1): m.onion(s * 6, q * 6, 48, 2.3, 11, SLATE)
    m.pop()

def leuven(m):
    m.palace(0, 0, 38, 14, 23, 0, PALE, SLATE, 3, 10, 17)
    for i in range(11): m.box((-19 + i * 3.8, 12, 7.4), (1.1, 24, 1.1), PALE); m.spire(-19 + i * 3.8, 7.4, 24, 1, 4, PALE, 4)
    for x in (-19, 19):
        for z in (-7, 7): m.turned(x, z, 0, [[2.2, 0], [2.2, 32]], PALE); m.spire(x, z, 32, 2.8, 15, PALE); m.windows(x, z, 3.4, 3.4, 26, 4, 1, 1, 1)
        m.turned(x, 0, 20, [[2.0, 0], [2.0, 20]], PALE); m.spire(x, 0, 40, 2.6, 15, PALE)

def namur(m):
    m.hill(260, 130, 54, .7, 15); m.push(move=(0, 54, 0)); m.wall([(-70, 16), (-36, 32), (-20, 22), (20, 22), (36, 32), (70, 12), (60, -22), (-60, -22), (-70, 16)], 12, -5, STONE, 5); m.keep(-26, 0, 8, 20, 0, STONE, None); m.keep(-4, -8, 8, 22, 0, STONE, None); m.wall([(-26, 0), (-4, -8)], 13, 0, STONE, 3, True)
    m.palace(34, 0, 40, 12, 12, 0, BRICK, SLATE, 2, 8); m.block(8, 8, 9, 16, 9, PALE); m.gable(8, 8, 9, 16, 9, 6, SLATE, PALE); m.pop()

def liege(m):        # pulled down after 1794
    m.basilica(0, -8, 38, 88, 31, 14, STONE, SLATE, 9); m.apse(0, -53, 11, 26, 12, STONE, SLATE); m.block(0, -26, 60, 14, 30, STONE); m.push(pivot=(0, 0, -26), yaw=np.pi / 2); m.gable(0, -26, 14, 60, 30, 13, SLATE, STONE); m.pop()
    m.tower(27, -10, 16, 68, STONE, stages=5, clock=True); m.pins(27, -10, 68, 14, 15, STONE, 2); m.turned(27, -10, 68, [[7, 0], [6.6, 16]], STONE); m.spire(27, -10, 84, 7.8, 46, SLATE); m.cross(27, -10, 129)
    for s in (-1, 1): m.tower(s * 13, 38, 12, 44, 'c2a779', stages=4); m.spire(s * 13, 38, 44, 9, 17, SLATE, 4)

def sluis(m):
    m.palace(0, -6, 22, 26, 14, 0, STONE, SLATE, 2, 6, 12); m.tower(0, 9, 9, 24, STONE, stages=3, clock=True); m.spire(0, 9, 24, 5, 13, SLATE)
    for a in (-1, 1):
        for b in (-1, 1): m.turned(a * 4.6, 9 + b * 4.6, 17, [[1.6, 0], [1.6, 9]], STONE); m.spire(a * 4.6, 9 + b * 4.6, 26, 2.2, 6, SLATE)

def middelburg(m):   # the upper part dates from 1712
    m.hall(-20, -10, 18, 58, 18, 14, BRICK, SLATE, 7); m.hall(-2, -16, 16, 44, 18, 13, BRICK, SLATE, 5); m.spire(18, 12, 0, 8.6, 54, STONE, 8, 7.6)
    for y in (14, 30, 46):
        for a in range(8): q = a * np.pi / 4; m.box((18 + 7.6 * np.sin(q), y, 12 + 7.6 * np.cos(q)), (1.8, 9, 1.8), DARK)
        m.turned(18, 12, y + 7, [[8.8, 0], [8.8, 1]], STONE)
    m.turned(18, 12, 54, [[8.6, 0], [8.6, 1.4], [6.4, 2], [5.4, 8], [4.6, 9], [4.6, 18]], SLATE); m.onion(18, 12, 72, 5.6, 16, SLATE); m.cross(18, 12, 87)

def bergen(m):       # before the bombardment of 1747
    m.basilica(0, -14, 44, 66, 30, 14, PALE, SLATE, 7); m.apse(0, -48, 11, 24, 11, PALE, SLATE); m.block(0, -26, 58, 13, 29, PALE); m.push(pivot=(0, 0, -26), yaw=np.pi / 2); m.gable(0, -26, 13, 58, 29, 12, SLATE, PALE); m.pop()
    m.tower(0, 25, 14, 46, STONE, stages=4, clock=True); m.spire(0, 25, 46, 7.4, 8, STONE, 8, 6.6); m.spire(0, 25, 54, 7.8, 15, SLATE, 8)

def breda(m):        # 97 m; the present top dates from 1702
    m.basilica(0, -16, 38, 72, 27, 13, PALE, SLATE, 8); m.apse(0, -53, 10, 24, 11, PALE, SLATE); m.block(0, -24, 52, 13, 26, PALE); m.push(pivot=(0, 0, -24), yaw=np.pi / 2); m.gable(0, -24, 13, 52, 26, 11, SLATE, PALE); m.pop()
    m.tower(0, 27, 15, 46, PALE, stages=4); m.pins(0, 27, 46, 13, 9, PALE, 1.7); m.spire(0, 27, 46, 7.2, 21, PALE, 8, 6.4)
    for a in range(8): q = a * np.pi / 4; m.box((6.4 * np.sin(q), 57, 27 + 6.4 * np.cos(q)), (1.8, 14, 1.8), DARK)
    m.turned(0, 27, 67, [[7.4, 0], [7.6, 3], [5.6, 8], [3, 10], [3, 16], [3.8, 17], [3.4, 20], [1, 23], [.2, 30]], SLATE)

def rotterdam(m):    # the wooden spire came down in 1645
    m.basilica(0, -14, 40, 70, 28, 13, BRICK, SLATE, 8); m.apse(0, -50, 10, 24, 11, BRICK, SLATE); m.block(0, -22, 56, 13, 27, BRICK); m.push(pivot=(0, 0, -22), yaw=np.pi / 2); m.gable(0, -22, 13, 56, 27, 12, SLATE, BRICK); m.pop()
    m.tower(0, 28, 16, 48, PALE, stages=3); m.block(0, 28, 14, 14, 15, PALE, 48); m.windows(0, 28, 14, 14, 51, 9, 2, 2.2, 2); m.block(0, 28, 15, 15, 1.4, PALE, 63)
    m.spire(0, -22, 40, 3, 13, SLATE)

def denbosch(m):
    m.basilica(0, -14, 52, 94, 31, 14, PALE, SLATE, 10); m.apse(0, -62, 13, 27, 12, PALE, SLATE); m.block(0, -26, 62, 15, 31, PALE); m.push(pivot=(0, 0, -26), yaw=np.pi / 2); m.gable(0, -26, 15, 62, 31, 12, SLATE, PALE); m.pop()
    for z in np.linspace(-56, 26, 9):
        for s in (-1, 1): m.box((s * 26.6, 11, z), (2.2, 22, 2), PALE); m.spire(s * 26.6, z, 22, 1.6, 8, PALE, 4)
    m.turned(0, -26, 42, [[7, 0], [7, 8]], PALE); m.turned(0, -26, 50, [[7.8, 0], [6.4, 5], [2.6, 7], [2.6, 11], [.2, 16]], SLATE)
    m.tower(0, 36, 14, 44, BRICK, stages=4, clock=True); m.turned(0, 36, 44, [[5.6, 0], [5.4, 9]], SLATE); m.onion(0, 36, 53, 5.8, 20, SLATE)

def nijmegen(m):     # pulled down in 1797
    m.hill(200, 120, 20, .1, 16); m.push(move=(0, 20, 0)); m.tower(-14, -8, 17, 40, 'b5a184', stages=4); m.spire(-14, -8, 40, 13, 12, SLATE, 4); m.pins(-14, -8, 38, 16, 8, SLATE, 2); m.palace(18, -8, 40, 15, 19, 0, BRICK, SLATE, 3, 8, 10); m.palace(-42, 0, 28, 14, 13, 0, BRICK, SLATE, 2, 6, 9)
    m.turned(48, 14, 0, [[9, 0], [9, 7]], BRICK); m.spire(48, 14, 7, 9.6, 4, SLATE, 16, 5); m.turned(48, 14, 9, [[5, 0], [5, 7]], BRICK); m.spire(48, 14, 16, 5.8, 7, SLATE, 8)
    m.wall([(-66, 8), (-40, 30), (30, 32), (68, 14), (62, -18)], 10, -4, BRICK, 2.6, True); m.keep(-40, 30, 6, 16, -4, BRICK, SLATE); m.keep(30, 32, 6, 16, -4, BRICK, SLATE); m.pop()

def roermond(m):     # one small belfry; the tall front towers came after 1863
    R = 'bca888'; m.basilica(0, -2, 26, 46, 19, 8, R, SLATE, 6); m.block(0, 23, 28, 10, 23, R); m._hipx(0, 23, 28, 10, 23, 6, SLATE); m.spire(0, -20, 0, 9, 26, R, 8, 9); m.turned(0, -20, 26, [[9.6, 0], [8.6, 4], [5, 7.5], [1, 10], [.2, 13]], SLATE); m.apse(0, -32, 7, 15, 6, R, SLATE)
    for s in (-1, 1): m.spire(s * 11, -26, 0, 3.8, 24, R, 8, 3.8); m.spire(s * 11, -26, 24, 4.6, 8, SLATE)
    m.turned(0, 12, 26, [[2, 0], [2, 5]], SLATE); m.onion(0, 12, 31, 2.8, 8, SLATE)

def maastricht(m):   # two old towers with a Gothic spire between them
    m.basilica(0, -14, 40, 60, 23, 10, 'c4ac84', SLATE, 8); m.apse(0, -46, 8, 20, 8, 'c4ac84', SLATE); m.block(0, 24, 38, 16, 32, 'b99c74'); m.windows(0, 24, 38, 16, 18, 8, 1, 2, 7)
    for s in (-1, 1): m.tower(s * 14, 24, 11, 42, 'b99c74', stages=4); m.spire(s * 14, 24, 42, 8.6, 13, SLATE, 4)
    m.turned(0, 24, 32, [[4.6, 0], [4.6, 13]], '7d7f80'); m.spire(0, 24, 45, 5.4, 29, SLATE); m.cross(0, 24, 73)
    m.block(34, -16, 15, 48, 18, BRICK); m.gable(34, -16, 15, 48, 18, 11, SLATE, BRICK); m.tower(34, 12, 9, 52, 'a4523c', stages=4); m.pins(34, 12, 52, 8, 8, STONE, 1.3); m.spire(34, 12, 52, 5.4, 15, SLATE)

def aachen(m):       # Charlemagne's chapel under the roof of 1664, and the tall choir
    m.spire(0, 0, 0, 16, 17, STONE, 16, 16); m.spire(0, 0, 17, 16.8, 5, SLATE, 16, 10); m.spire(0, 0, 17, 9.6, 14, STONE, 8, 9.6)
    for a in range(8): q = a * np.pi / 4 + np.pi / 8; m.box((8.9 * np.sin(q), 25, 8.9 * np.cos(q)), (1.8, 6, 1.8), DARK)
    t = [[10.8, 0], [11.6, 3], [9.4, 8], [5, 11.5], [2.6, 13], [2.6, 18], [3.2, 19], [2, 22], [.2, 27]]
    for (r0, y0), (r1, y1) in zip(t[:-1], t[1:]): m.spire(0, 0, 31 + y0, r0, y1 - y0, SLATE, 8, r1)
    m.block(0, -32, 17, 34, 33, PALE); m.gable(0, -32, 17, 34, 33, 13, SLATE, PALE); m.windows(0, -32, 17, 34, 6, 23, 6, 3.2); m.apse(0, -49, 8.5, 33, 12, PALE, SLATE)
    m.tower(0, 22, 12, 34, STONE, stages=3); m.spire(0, 22, 34, 9, 8, SLATE, 4)

def kassel(m):       # Hercules over the park, finished in 1717
    m.hill(200, 150, 30, .1, 17); m.push(move=(0, 30, 0)); m.spire(0, 0, 0, 36, 33, 'a59a80', 8, 34)
    for a in range(8):
        q = a * np.pi / 4
        for d in (-.24, 0, .24): m.box((32.4 * np.sin(q + d), 8, 32.4 * np.cos(q + d)), (4.4, 12, 4.4), DARK); m.box((31.6 * np.sin(q + d), 24, 31.6 * np.cos(q + d)), (4.4, 11, 4.4), DARK)
    m.turned(0, 0, 33, [[34, 0], [33, .6]], 'a59a80'); m.spire(0, 0, 33, 11, 30, 'a59a80', 4); m.box((0, 64, 0), (3.6, 2, 3.6), 'a59a80'); m.tube([(0, 65, 0), (0, 69, 0), (.4, 72, 0)], [1.5, 1.9, 1.0], '6d8a72', smooth=False); m.ball((.4, 73, 0), 1.0, '6d8a72'); m.tube([(1.6, 71, 0), (3.0, 67, 0), (3.2, 65, 0)], [.6, .6, .9], '6d8a72', smooth=False); m.pop()
    for i in range(7): m.box((0, 25 - i * 3.6, 58 + i * 5), (13, 2, 7), 'a8b6b2')

def frankfurt(m):    # the tower ended in a low cap
    R = 'b0705a'; m.hall(0, -20, 22, 40, 25, 15, R, SLATE, 4); m.block(0, -4, 62, 15, 25, R); m.push(pivot=(0, 0, -4), yaw=np.pi / 2); m.gable(0, -4, 15, 62, 25, 14, SLATE, R); m.pop(); m.windows(0, -4, 62, 15, 7, 13, 1, 3, 6); m.hall(0, 10, 28, 18, 23, 12, R, SLATE, 2)
    m.tower(0, 28, 15, 42, R, stages=3, clock=True); m.pins(0, 28, 42, 13, 9, R, 1.8); m.spire(0, 28, 42, 7.2, 20, R, 8, 6.4)
    for a in range(8): q = a * np.pi / 4; m.box((6.4 * np.sin(q), 53, 28 + 6.4 * np.cos(q)), (1.8, 12, 1.8), DARK)
    m.turned(0, 28, 62, [[6.8, 0], [6, 3.4], [3.6, 6], [1.6, 7], [1.6, 9], [.2, 11]], SLATE)


# --- 1757 ---------------------------------------------------------------------

def berlin(m):       # the palace, before the dome of 1850
    m.palace(-38, 0, 22, 96, 28, 0, PLASTER, SLATE, 4, 13, 3); m.palace(38, 0, 22, 96, 28, 0, PLASTER, SLATE, 4, 13, 3)
    for z in (-38, 38): m.palace(0, z, 60, 20, 28, 0, PLASTER, SLATE, 4, 9, 3)
    for z in (-49, 49):
        for x in (-20, 20):
            m.block(x, z, 13, 4, 31, PALE)
            for q in (-4.5, 0, 4.5): m.tube([(x + q, 9, z + (3 if z > 0 else -3)), (x + q, 27, z + (3 if z > 0 else -3))], [1.1, 1.0], PALE)
            m.box((x, 5, z + (2.4 if z > 0 else -2.4)), (5, 9, 1), DARK)
    m.block(50, 0, 6, 26, 32, PALE)
    for q in (-8, 0, 8): m.box((53.4, 6, q), (1, 11, 5), DARK)

def dresden(m):      # the stone bell of the Frauenkirche
    m.block(0, 0, 40, 40, 27, STONE)
    for s in (-1, 1):
        m.gable(0, s * 14, 14, 13, 27, 8, STONE, STONE)
        for q in (-1, 1): m.tower(s * 17.5, q * 17.5, 8.5, 38, STONE, stages=3); m.turned(s * 17.5, q * 17.5, 38, [[4.4, 0], [4.8, 3], [3, 7], [1.6, 9], [.2, 14]], STONE)
    m.windows(0, 0, 40, 40, 5, 17, 3, 3.6, 3)
    m.turned(0, 0, 27, [[19, 0], [17.6, 5], [15.0, 11], [13.4, 16], [13.0, 22], [12.4, 27], [10.4, 32], [7.4, 36], [4.8, 38]], STONE)
    for a in range(8): q = a * np.pi / 4 + .39; m.box((13.4 * np.sin(q), 46, 13.4 * np.cos(q)), (1.8, 5, 1.8), DARK)
    m.turned(0, 0, 65, [[4.8, 0], [4.8, 9], [5.4, 9.6], [4.2, 13], [1.4, 16], [.4, 20]], STONE)
    for a in range(8): q = a * np.pi / 4; m.box((4.8 * np.sin(q), 69.5, 4.8 * np.cos(q)), (1.4, 6, 1.4), DARK)
    m.cross(0, 0, 85, 5)

def breslau(m):      # the caps of the 16th century, two years before the fire took them
    m.basilica(0, -8, 32, 72, 27, 13, BRICK, TILE, 8); m.block(0, -48, 26, 12, 20, BRICK); m.gable(0, -48, 26, 12, 20, 8, TILE, BRICK)
    for s in (-1, 1): m.tower(s * 12, 33, 12, 56, BRICK, stages=5); m.turned(s * 12, 33, 56, [[6.4, 0], [6.8, 2], [5, 6], [3, 8], [3, 13], [3.4, 14], [1.8, 17], [.2, 27]], COPPER)
    for s in (-1, 1): m.turned(s * 11, -58, 0, [[5, 0], [5, 13], [5.4, 14], [3.6, 18], [1.2, 20], [.2, 24]], PLASTER)

def schweidnitz(m):  # wood, straw and clay, in the form of a cross
    W, B = 'e8dfc6', '4a382e'
    m.block(0, 0, 18, 44, 14, W); m.block(0, 0, 31, 18, 14, W); m.gable(0, 0, 18, 44, 14, 8, TILE, W)
    m.push(yaw=np.pi / 2); m.gable(0, 0, 18, 31, 14, 8, TILE, W); m.pop()
    for w, l in ((18, 44), (31, 18)):
        for y in (.6, 4.8, 9.2, 13.6):
            for s in (-1, 1): m.box((s * w / 2, y, 0), (.5, .6, l), B); m.box((0, y, s * l / 2), (w, .6, .5), B)
        for s in (-1, 1):
            for i in range(int(l / 3) + 1): m.box((s * w / 2, 7, -l / 2 + l * i / int(l / 3)), (.5, 14, .5), B)
            for i in range(int(w / 3) + 1): m.box((-w / 2 + w * i / int(w / 3), 7, s * l / 2), (.5, 14, .5), B)
    for s in (-1, 1): m.block(s * 9, 17, 9, 9, 8, W); m.hip(s * 9, 17, 9, 9, 8, 4, TILE)
    m.turned(0, 0, 20, [[2, 0], [2, 4], [2.3, 5], [1, 7], [.1, 10]], COPPER)
    m.tower(26, 14, 7, 17, W, stages=2); m.turned(26, 14, 17, [[4, 0], [3.4, 3], [1.6, 5], [1.6, 8], [.1, 12]], SLATE)

def prague(m):       # the bridge, with the castle and the unfinished cathedral on its hill behind
    m.push(move=(0, 0, -42)); m.hill(196, 92, 34, .15, 21); m.pop()
    m.palace(14, -38, 96, 12, 16, 33, PLASTER, TILE, 3, 17, 6); m.palace(-52, -40, 26, 14, 14, 33, PLASTER, TILE, 3, 5, 6)
    m.hall(6, -52, 20, 34, 30, 15, STONE, SLATE, 4); m.block(6, -52, 20, 34, 34, STONE, 0)
    m.tower(20, -46, 12, 52, STONE, 33, 4); m.turned(20, -46, 85, [[6.6, 0], [6.8, 3], [4, 8], [2.6, 10], [2.8, 14], [1, 17], [.1, 25]], COPPER)
    n = 9
    for i in range(n + 1):
        x = -82 + 164 * i / n; m.block(x, 38, 7, 12, 11, STONE)
        for s in (-1, 1): m.spire(x, 38 + s * 6.5, 0, 4.4, 8, STONE, 4); m.box((x, 17.5, 38 + s * 4.3), (1.5, 4.4, 1.5), '6d675a')
    m.block(0, 38, 172, 9, 5, STONE, 9); m.wall([(-86, 33.8), (86, 33.8)], 1.6, 14, STONE, 1); m.wall([(-86, 42.2), (86, 42.2)], 1.6, 14, STONE, 1)
    for i in range(n): m.box((-82 + 164 * (i + .5) / n, 4.2, 38), (11, 8.4, 8.4), '5d6a68')
    m.tower(90, 38, 13, 34, STONE, stages=3); m.spire(90, 38, 34, 9.4, 17, SLATE, 4)
    for a in (-1, 1):
        for b in (-1, 1): m.spire(90 + a * 6, 38 + b * 6, 34, 1.9, 11, SLATE, 4)
    m.tower(-90, 38, 11, 28, STONE, stages=3); m.spire(-90, 38, 28, 8, 14, SLATE, 4)

def magdeburg(m):    # about 100 m, finished in 1520
    m.basilica(0, -14, 36, 84, 32, 15, STONE, SLATE, 9); m.block(0, -26, 56, 14, 31, STONE); m.push(pivot=(0, 0, -26), yaw=np.pi / 2); m.gable(0, -26, 14, 56, 31, 12, SLATE, STONE); m.pop(); m.apse(0, -58, 13, 24, 12, STONE, SLATE)
    m.block(0, 34, 14, 14, 50, STONE); m.gable(0, 34, 14, 14, 50, 9, SLATE, STONE); m.box((0, 24, 41.4), (6, 26, 1), DARK)
    for s in (-1, 1):
        m.tower(s * 13, 34, 13, 60, STONE, stages=5); m.spire(s * 13, 34, 60, 6.4, 14, STONE, 8, 5.8); m.pins(s * 13, 34, 60, 11, 11, STONE, 1.5); m.spire(s * 13, 34, 74, 6.4, 24, STONE); m.cross(s * 13, 34, 97, 3)

def wittenberg(m):   # the castle church and its tower, before the fire of 1760
    m.hall(0, -6, 19, 48, 21, 15, STONE, TILE, 6); m.apse(0, -32, 9, 21, 12, STONE)
    m.block(-26, 14, 14, 52, 19, PLASTER); m.gable(-26, 14, 14, 52, 19, 10, TILE, PLASTER); m.windows(-26, 14, 14, 52, 4, 4, 8, 1.6, 2); m.windows(-26, 14, 14, 52, 12, 4, 8, 1.6, 2)
    m.keep(-8, 27, 8.5, 34, 0, STONE, None); m.turned(-8, 27, 34, [[9.4, 0], [9.4, 3], [7, 7], [4, 10], [3.6, 15], [4, 16], [1.6, 20], [.2, 27]], SLATE)
    m.keep(-26, 42, 8.5, 26, 0, STONE, TILE, 13)

def torgau(m):       # Hartenfels, round a court
    for x, z, w, l in ((-27, 0, 13, 66), (24, -8, 13, 50), (0, -30, 48, 13), (2, 27, 46, 12)):
        m.palace(x, z, w, l, 20, 0, PLASTER, TILE, 3, 9, 11)
    m.tower(-30, 31, 12, 38, PLASTER, stages=4); m.turned(-30, 31, 38, [[7, 0], [6.4, 4], [3.6, 7], [3.4, 11], [.2, 19]], SLATE)
    m.keep(29, 27, 7, 32, 0, PLASTER, None); m.turned(29, 27, 32, [[7.6, 0], [7, 4], [4, 7], [3.6, 11], [.2, 19]], SLATE); m.tower(28, -30, 10, 34, PLASTER, stages=3); m.spire(28, -30, 34, 7.6, 15, SLATE, 4)
    m.keep(-17, 0, 6, 25, 0, PALE, None); m.turned(-17, 0, 25, [[6.4, 0], [5, 4], [2, 7], [.2, 11]], SLATE)     # the open stair

def halle(m):        # four towers, and the Red Tower on its own
    m.hall(0, 0, 22, 52, 24, 17, STONE, TILE, 7)
    for s in (-1, 1):
        m.tower(s * 7.5, 31, 11, 46, STONE, stages=4); m.spire(s * 7.5, 31, 46, 7.6, 30, SLATE)
        m.tower(s * 7.5, -31, 10, 42, STONE, stages=4); m.turned(s * 7.5, -31, 42, [[5.6, 0], [6, 3], [4, 7], [3, 9], [3, 14], [1, 17], [.1, 22]], COPPER)
    m.box((0, 40, -31), (6, 1.2, 3), STONE)
    m.tower(40, 16, 11, 46, STONE, stages=4, clock=True); m.pins(40, 16, 46, 10, 13, SLATE, 1.8); m.spire(40, 16, 46, 7, 36, SLATE)

def leipzig(m):      # St. Thomas: the steep roof, and the tower of 1702
    m.hall(0, 2, 25, 50, 19, 27, PLASTER, TILE, 7); m.hall(0, -34, 12, 24, 17, 15, PLASTER, TILE, 3)
    m.tower(8, -20, 11, 40, PLASTER, stages=4, clock=True); m.spire(8, -20, 40, 6.2, 8, PLASTER, 8, 5.4); m.turned(8, -20, 48, [[6, 0], [5.4, 4], [3, 7], [2.4, 8], [2.4, 12], [1, 14], [.1, 20]], COPPER)

def naumburg(m):     # the western towers had no spires yet
    m.basilica(0, 0, 24, 56, 22, 12, PALE, TILE, 6); m.block(0, -20, 36, 12, 21, PALE); m.push(pivot=(0, 0, -20), yaw=np.pi / 2); m.gable(0, -20, 12, 36, 21, 9, TILE, PALE); m.pop()
    m.apse(0, -36, 8, 20, 13, PALE); m.hall(0, 37, 12, 20, 20, 12, PALE, TILE, 3)
    for s in (-1, 1): m.tower(s * 10, -29, 9, 38, PALE, stages=4); m.turned(s * 10, -29, 38, [[5, 0], [5.4, 2], [3.6, 6], [2.4, 8], [2.4, 12], [1, 14], [.1, 19]], COPPER)
    m.tower(10, 29, 10, 44, PALE, stages=4); m.spire(10, 29, 44, 7.4, 8, SLATE, 4); m.tower(-10, 29, 10, 25, PALE, stages=2); m.spire(-10, 29, 25, 7.4, 6, SLATE, 4)

def bautzen(m):      # the Reichenturm leans
    m.push(roll=np.radians(-1.6)); m.keep(0, 0, 6, 36, 0, STONE, None); m.turned(0, 0, 36, [[6.6, 0], [6.6, 1.5], [5, 2], [4.8, 9], [5.4, 9.6], [4.2, 13], [2, 15], [1.8, 19], [.2, 24]], PLASTER); m.pop()
    m.wall([(-46, 6), (-6, 2)], 9, 0, STONE, 2.6, True); m.wall([(6, 2), (46, 6)], 9, 0, STONE, 2.6, True); m.keep(-46, 6, 6, 15); m.keep(46, 6, 6, 15)
    for x, z, w, l in ((-26, -14, 11, 15), (-10, -17, 10, 13), (12, -15, 11, 15), (28, -13, 10, 14)): m.block(x, z, w, l, 10, PLASTER); m.gable(x, z, w, l, 10, 8, TILE, PLASTER); m.windows(x, z, w, l, 3, 2.6, 3, 1.4, 2)

def erfurt(m):       # the cathedral and St. Severus on one hill, with the great stair between them
    m.hill(150, 96, 13, 0, 22); m.push(move=(-22, 12, 0)); m.hall(0, 8, 20, 34, 20, 14, STONE, SLATE, 4); m.hall(0, -26, 14, 30, 25, 15, STONE, SLATE, 5)
    m.tower(0, -8, 12, 40, STONE, stages=3)
    for s in (-1, 1): m.tower(s * 11, -8, 9, 38, STONE, stages=3); m.spire(s * 11, -8, 38, 6.4, 7, SLATE, 4)
    m.spire(0, -8, 40, 8.4, 9, SLATE, 4); m.pop()
    m.push(move=(26, 12, 0)); m.hall(0, 0, 25, 38, 17, 19, STONE, SLATE, 5)
    for x, h in ((-8, 27), (0, 33), (8, 27)): m.tower(x, -22, 7.5, h, STONE, stages=3); m.spire(x, -22, h, 5.2, 27, SLATE)
    m.pop()
    for i in range(12): m.block(2, 47 - i * 1.7, 18, 1.8, 1.0 + i * 1.05, PALE)

def eisenach(m):     # the Wartburg, half ruined, before its great keep of 1859
    m.hill(170, 110, 42, .5, 23); m.palace(14, 8, 38, 13, 17, 42, STONE, SLATE, 3, 9, 8)
    m.palace(-26, -4, 13, 30, 9, 42, 'e8dfc6', TILE, 2, 6, 8); m.palace(-8, -20, 22, 9, 8, 42, 'e8dfc6', TILE, 2, 5, 7)
    m.block(-1, 4, 10, 10, 11, STONE, 42); m.block(-2, 3, 5, 6, 15, STONE, 42)      # the stump of the old keep
    m.tower(40, -8, 9, 20, STONE, 42, 2); m.wall([(-38, 14), (-6, 20), (36, 18), (46, -8), (20, -26), (-20, -26), (-38, -16), (-38, 14)], 7, 39, STONE, 2.4)

def bamberg(m):      # the eastern pair got its steep spires only after 1766
    m.basilica(0, 0, 28, 64, 25, 11, PALE, SLATE, 7); m.block(0, 24, 40, 12, 24, PALE); m.push(pivot=(0, 0, 24), yaw=np.pi / 2); m.gable(0, 24, 12, 40, 24, 9, SLATE, PALE); m.pop()
    m.apse(0, -34, 9, 21, 10, PALE, SLATE); m.apse(0, 44, 8, 22, 11, PALE, SLATE)
    for s in (-1, 1):
        m.tower(s * 12, 36, 10, 54, PALE, stages=6); m.spire(s * 12, 36, 54, 7.2, 27, SLATE)
        m.tower(s * 12, -29, 10, 50, PALE, stages=5); m.spire(s * 12, -29, 50, 7.4, 13, SLATE)

def pilsen(m):       # one tower of 102 m; the other was never built
    m.hall(0, -8, 30, 52, 25, 25, STONE, TILE, 6); m.apse(0, -40, 10, 23, 14, STONE)
    m.tower(-10, 26, 13, 58, STONE, stages=5, clock=True); m.pins(-10, 26, 58, 11, 10, SLATE, 1.5); m.spire(-10, 26, 58, 7.6, 43, SLATE); m.cross(-10, 26, 100)
    m.block(9, 26, 14, 13, 26, STONE); m.hip(9, 26, 14, 13, 26, 6, TILE)

def koniggratz(m):   # the White Tower and the church of the Holy Spirit
    m.hall(-22, -6, 24, 48, 21, 16, BRICK, TILE, 6); m.apse(-22, -33, 9, 20, 12, BRICK)
    for s in (-1, 1): m.tower(-22 + s * 7.5, 21, 7.5, 34, BRICK, stages=4); m.turned(-22 + s * 7.5, 21, 34, [[4, 0], [4, 3], [2.4, 5], [.1, 12]], SLATE)
    m.tower(20, 14, 13, 50, 'ddd2b4', stages=5, clock=True); m.turned(20, 14, 50, [[7, 0], [7, 4], [4.6, 8], [3.4, 10], [3.4, 14], [1.4, 17], [.2, 22]], COPPER)

def olmutz(m):       # the Holy Trinity Column, new in 1754
    for i in range(7): m.turned(0, 0, i * .7, [[9.4 - i * .55, 0], [9.4 - i * .55, .7]], PALE)
    m.turned(0, 0, 4.9, [[4.4, 0], [4.4, 5], [4.9, 5.4], [3.4, 6], [3.3, 11], [3.8, 11.4], [2.2, 12.2], [1.4, 20], [.9, 25]], STONE)
    for lev, r, h in ((9.9, 4.6, 6), (10.4, 5.4, 6), (16.2, 3.4, 6)):
        for a in range(h):
            q = a * 2 * np.pi / h + r; x, z = r * np.sin(q), r * np.cos(q); m.box((x, lev - .5, z), (1.1, 1, 1.1), PALE); m.tube([(x, lev, z), (x, lev + 1.3, z), (x, lev + 1.8, z)], [.45, .3, .12], '8b8371'); m.ball((x, lev + 2.0, z), (.24, .28, .24), '8b8371')
    for a in range(6): q = a * np.pi / 3; m.box((3.9 * np.sin(q), 7, 3.9 * np.cos(q)), (1.2, 2.6, 1.2), DARK)
    m.ball((0, 26.8, 0), (1.5, 1.2, 1.0), GOLD); m.ball((0, 30.6, 0), (.8, 1.6, .8), GOLD); m.cross(0, 0, 31.6, 2.4)

def glatz(m):        # the hill fortress
    m.hill(200, 140, 34, .2, 24); r = [(66 * np.sin(a) * (1.2 if i % 2 else .82), 44 * np.cos(a) * (1.2 if i % 2 else .82)) for i, a in enumerate(np.linspace(0, 2 * np.pi, 13))]
    m.wall(r, 11, 24, BRICK, 3.2); r = [(40 * np.sin(a) * (1.2 if i % 2 else .8), 27 * np.cos(a) * (1.2 if i % 2 else .8)) for i, a in enumerate(np.linspace(0, 2 * np.pi, 11))]
    m.wall(r, 10, 33, STONE, 3.0); m.palace(0, 0, 40, 12, 10, 34, PLASTER, TILE, 2, 9, 6); m.keep(-14, 0, 6, 22, 34, STONE, TILE, 7)


def model(town):
    m = Build(FINE.get(town, 0.17)); globals()[town](m); return m


def make(town):
    m = model(town)
    rows = [bleed(m.render(np.radians(45 * d), CELL, UNIT / SCALE(town), FOOT, seed=d)) for d in range(8)]
    Image.fromarray(np.concatenate(rows, 0)).save(f'{OUT}/landmark_{town}.png')
    # The map picture fills its cell, so a town hall reads as well as a cathedral.
    P = np.concatenate(m.p); yaw, elev = np.radians(-145), np.radians(20); c, s = np.cos(yaw), np.sin(yaw)
    f = -P[:, 0] * s + P[:, 2] * c; X = P[:, 0] * c + P[:, 2] * s; Y = P[:, 1] * np.cos(elev) + f * np.sin(elev)
    ppm = min((MINI - 8) / (2 * np.abs(X).max()), (MINI - 6) / (Y.max() - Y.min()))
    Image.fromarray(bleed(m.render(yaw, MINI, ppm, int(4 - Y.min() * ppm), elev=elev, seed=3))).save(f'/tmp/mini_{town}.png')
    return town


if __name__ == '__main__':
    towns = [a for a in sys.argv[1:] if a[0] != '-'] or ORDER
    if '--atlas' not in sys.argv:
        with Pool() as p:
            for t in p.imap_unordered(make, towns, chunksize=1): print(t, flush=True)
    rows = -(-len(ORDER) // COLUMNS); a = Image.new('RGBA', (MINI * COLUMNS, MINI * rows))
    if all(os.path.exists(f'/tmp/mini_{t}.png') for t in ORDER):
        for i, t in enumerate(ORDER): a.paste(Image.open(f'/tmp/mini_{t}.png'), (i % COLUMNS * MINI, i // COLUMNS * MINI))
        a.save(f'{OUT}/landmarks.png')
