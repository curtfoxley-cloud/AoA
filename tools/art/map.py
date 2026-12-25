"""Draws the campaign maps: relief in hachures, rivers and coast, like engraved maps of the time.
python3 map.py [1809 | 1747 | 1757]

Data (not in the repository, fetch it into ~/geo):
  Natural Earth 10 m coastline, land, lakes, rivers. Public domain.
  Terrain Tiles on AWS (terrarium, zoom 7), modern heights. Credits are in docs/campaign.md.

Writes assets/art/NAME_map.png and NAME_land.png. NAME, the frame and the towns come from sim/wars.gd. The second holds, for each pixel, the number of the town
whose land it is (red) and whether it is sea or outside the war (green). view/campaign_map.gdshader colors it by owner.
"""
import json, math, os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

GEO = os.path.expanduser('~/geo/')
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
# The same frame as CampaignMap in view/campaign_map.gd: middle of the map, and pixels for each degree of latitude.
WAR = sys.argv[1] if len(sys.argv) > 1 else '1809'
SRC = open(os.path.join(ROOT, 'sim/wars.gd')).read()
SRC = SRC[SRC.index('\t"%s": {' % WAR):]
_m = re.search(r'"map": \{"art": "(\w+)", "mid": Vector2\(([\d.]+), ([\d.]+)\), "scale": ([\d.]+), "squeeze": ([\d.]+)', SRC)
NAME, MID, SCALE, SIZE = _m[1], (float(_m[2]), float(_m[3])), float(_m[4]), (1760, 800)
STEEPER = SCALE / 158.0                     # a larger scale stretches the slopes, so the strokes make up for it
K = 1.5                                     # texture pixels for each interface pixel
W, H = int(SIZE[0] * K), int(SIZE[1] * K)
SQ = float(_m[5])
rng = np.random.default_rng(1809)


def px(lon, lat):
    return (W / 2 + (lon - MID[0]) * SQ * SCALE * K, H / 2 - (lat - MID[1]) * SCALE * K)


# --- Heights -----------------------------------------------------------------
def heights():
    X0, Y0, NX, NY = 64, 41, 10, 7
    big = np.zeros((NY * 256, NX * 256), np.float32)
    for x in range(NX):
        for y in range(NY):
            t = np.asarray(Image.open(f'{GEO}dem/{X0+x}_{Y0+y}.png').convert('RGB'), np.float32)
            big[y*256:y*256+256, x*256:x*256+256] = t[..., 0] * 256 + t[..., 1] + t[..., 2] / 256 - 32768
    im = Image.fromarray(big).filter(ImageFilter.BoxBlur(1.5)) if False else Image.fromarray(big)
    big = np.asarray(im)
    lon = MID[0] + (np.arange(W) - W / 2) / (SQ * SCALE * K)
    lat = MID[1] - (np.arange(H) - H / 2) / (SCALE * K)
    n = 2 ** 7
    u = ((lon + 180) / 360 * n - X0) * 256 - .5
    v = ((1 - np.arcsinh(np.tan(np.radians(lat))) / math.pi) / 2 * n - Y0) * 256 - .5
    u, v = np.clip(u, 0, NX*256-2), np.clip(v, 0, NY*256-2)
    ui, vi = u.astype(int), v.astype(int)
    fu, fv = (u - ui)[None, :], (v - vi)[:, None]
    g = lambda a, b: big[np.ix_(vi + a, ui + b)]
    return (g(0,0)*(1-fu)+g(0,1)*fu)*(1-fv) + (g(1,0)*(1-fu)+g(1,1)*fu)*fv


def blur(a, r):
    for ax in (0, 1):
        for _ in range(2):
            k = 2 * r + 1
            p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)], mode='edge')
            c = np.cumsum(p, axis=ax, dtype=np.float64)
            a = ((c[k:] - c[:-k]) if ax == 0 else (c[:, k:] - c[:, :-k])) / k
    return a


def lines(path, keep=lambda p: True):
    for f in json.load(open(GEO + path))['features']:
        if not f['geometry'] or not keep(f['properties']):
            continue
        g = f['geometry']
        for l in (g['coordinates'] if g['type'].startswith('Multi') else [g['coordinates']]):
            yield f['properties'], l


def main():
    S = 2                                   # lines are drawn at twice the size, then reduced
    h = heights()
    # Land
    land = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(land)
    for _, poly in lines('ne_10m_land.json'):
        for i, ring in enumerate(poly):
            p = [px(*q[:2]) for q in ring]
            if min(a for a, b in p) < W and max(a for a, b in p) > 0 and min(b for a, b in p) < H and max(b for a, b in p) > 0:
                d.polygon(p, fill=0 if i else 255)
    land = np.asarray(land) > 127
    hs = blur(np.maximum(h, 0), 3)
    gy, gx = np.gradient(hs)
    if STEEPER > 1:
        gx, gy = gx * STEEPER * 2.2, gy * STEEPER * 2.2
    steep = np.hypot(gx, gy)
    # Paper, with stains
    noise = lambda n: np.asarray(Image.fromarray(rng.random((H // n + 2, W // n + 2)).astype(np.float32)).resize((W, H), 3))
    stain = noise(220) * .5 + noise(60) * .3 + noise(9) * .2
    paper = np.array([203, 187, 150], np.float32)[None, None] * (0.88 + 0.2 * stain[..., None])
    # A soft wash of shade on the side away from the light, under the strokes
    light = np.clip((gx * .8 + gy * .6) / 34, -1, 1)
    high = np.clip((hs - 500) / 2200, 0, 1)
    paper *= (1 - .20 * np.clip(light, 0, 1) - .10 * high)[..., None]
    paper *= np.array([1, 1 - .02, 1 - .05])[None, None]
    sea = np.array([150, 158, 146], np.float32)
    paper = np.where(land[..., None], paper, sea[None, None] * (0.86 + .2 * stain[..., None]))
    img = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8)).resize((W * S, H * S), 1)
    d = ImageDraw.Draw(img, 'RGBA')
    # Hachures: short strokes down the slope. Steep ground gets thicker and closer strokes.
    step = 7
    for y0 in range(4, H - 4, step):
        for x0 in range(4, W - 4, step):
            x, y = x0 + rng.uniform(-3, 3), y0 + rng.uniform(-3, 3)
            i, j = min(H - 1, max(0, int(y))), min(W - 1, max(0, int(x)))
            s = steep[i, j]
            if s < 5 or not land[i, j] or rng.random() > (s - 3) / 16:
                continue
            ux, uy = -gx[i, j] / s, -gy[i, j] / s
            n = rng.uniform(4.5, 7.5) + min(4, s * .08)
            dark = .55 + .45 * max(0, light[i, j])
            w = (0.7 + min(1.5, s / 26)) * (0.65 + .75 * max(0, light[i, j]))
            d.line([((x - ux * n / 2) * S, (y - uy * n / 2) * S), ((x + ux * n / 2) * S, (y + uy * n / 2) * S)],
                   fill=(58, 46, 34, int(210 * dark)), width=max(1, round(w * S * .75)))
    # Water lines along the coast
    dist = land.astype(np.float32)
    for k, a in ((5, 120), (11, 85), (18, 55), (27, 35)):
        b = blur(land.astype(np.float32), k)
        e = np.abs(b - .12) < .022 * 5 / k + .008
        m = Image.fromarray((np.where(~land & e, a, 0)).astype(np.uint8)).resize((W * S, H * S), 1)
        img.paste((44, 56, 60), (0, 0), m)
    d = ImageDraw.Draw(img, 'RGBA')
    ink = (44, 52, 58)
    for _, l in lines('ne_10m_coastline.json'):
        p = [(a * S, b * S) for a, b in (px(*q[:2]) for q in l)]
        if any(-50 < a < W*S+50 and -50 < b < H*S+50 for a, b in p):
            d.line(p, fill=(40, 36, 32, 255), width=round(1.6 * S), joint='curve')
    big = re.compile('Danube|Donau|Rhine|Rhein|^Po$|Drava|Drau|Sava|Inn$|Elbe|Vltava|Adige|Meuse|Maas|Schelde|Escaut|Waal|Lek|Labe|Oder|Odra|Saale', re.I)
    for name in ('ne_10m_rivers_europe.json', 'ne_10m_rivers_lake_centerlines.json'):
        for pr, l in lines(name):
            p = [(a * S, b * S) for a, b in (px(*q[:2]) for q in l)]
            if not any(-50 < a < W*S+50 and -50 < b < H*S+50 for a, b in p) or len(p) < 2:
                continue
            nm = str(pr.get('name') or pr.get('name_en') or '')
            w = 3.4 if re.search('Danube|Donau', nm) else 2.2 if big.search(nm) else 1.2
            d.line(p, fill=(52, 66, 70, 255), width=round(w * S * .9), joint='curve')
            if w > 3:
                d.line(p, fill=(140, 152, 144, 255), width=round(w * S * .32), joint='curve')
    for _, poly in lines('ne_10m_lakes.json'):
        p = [(a * S, b * S) for a, b in (px(*q[:2]) for q in poly[0])]
        if any(0 < a < W*S and 0 < b < H*S for a, b in p):
            d.polygon(p, fill=(140, 150, 142, 255), outline=ink + (255,))
    # Roads and towns come from sim/campaign.gd
    src = SRC[:SRC.index('"roads": [')]
    towns = {m[0]: (float(m[1]), float(m[2])) for m in re.findall(r'"(\w+)": \{"name": "[^"]+", "at": Vector2\(([\d.]+), ([\d.]+)\)', src)}
    ids = list(towns)
    # Land of each town: the nearest town, along a wandering line
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    wx, wy = (noise(70) - .5) * 70 + (noise(22) - .5) * 22, (noise(70) - .5) * 70 + (noise(22) - .5) * 22
    best, who = np.full((H, W), 1e18, np.float32), np.zeros((H, W), np.uint8)
    for i, t in enumerate(ids):
        a, b = px(*towns[t])
        q = (xx + wx - a) ** 2 + (yy + wy - b) ** 2
        who = np.where(q < best, i, who)
        best = np.minimum(best, q)
    far = [i for i, m in enumerate(re.findall(r'"name": "[^"]+", "at": [^}]*"side": (\d)', src)) if m == '2']
    away = (np.sqrt(best) > 128 * K) | np.isin(who, far)           # beyond the war: Switzerland, Saxony, Turkey
    out = (~land) | away
    Image.fromarray(np.dstack([who * 8, np.where(out, 255, 0).astype(np.uint8), np.zeros_like(who)])).save(os.path.join(ROOT, f'assets/art/{NAME}_land.png'))
    img = img.resize((W, H), 1)
    img.save(os.path.join(ROOT, f'assets/art/{NAME}_map.png'))


main()
