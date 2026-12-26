"""Soldiers, riders, horses and guns of 1809, built from shapes. See splat.py."""
import numpy as np
from splat import Model, unit

V = lambda *a: np.array(a, float)
# Horses are drawn in greys. The game colors each one from its coat list, using a mask sheet.
COAT, MANE, SHANK = 'b4b4b4', 'b5b5b5', 'b6b6b6'
HEAD = 1.08       # a slightly large head keeps the hat and face readable
SKIN, STEEL, WOOD, BRASS, LEATHER, BLACK, WHITE = 'dca27e', 'c9d1da', '7a4a2a', 'd9ac45', '6e4a30', '2b2a30', 'f2eddd'

KIT = {
 # French line: blue coat, white lapels, red cuffs and collar, shako.
 'fr_line':  dict(coat='3757a6', face='c23b34', lapel=WHITE, legs=WHITE, gaiter=BLACK, tail='c23b34', hat='shako', plume='c23b34', epaul='3757a6', belts=WHITE, pack=True, hair='4a3324'),
 # French light infantry: blue throughout, green and yellow epaulettes, tall green plume.
 'fr_light': dict(coat='3757a6', face='c23b34', lapel='3757a6', legs='3b5a9e', gaiter=BLACK, tail='3757a6', hat='shako', plume='4f9a4a', epaul='5aa04c', belts=WHITE, pack=True, hair='3a2a20', tall=True),
 'fr_gun':   dict(coat='33508f', face='c23b34', lapel='33508f', legs='33508f', gaiter=BLACK, tail='c23b34', hat='shako', plume='c23b34', epaul='c23b34', belts=WHITE, pack=False, hair='4a3324'),
 # Austrian line: white coat, crested leather helmet, still common in 1809.
 'au_line':  dict(coat='efeadb', face='b5453c', lapel='efeadb', legs='e6e0d0', gaiter=BLACK, tail='b5453c', hat='kasket', plume='e3b53c', epaul='efeadb', belts='fffbe8', pack=True, hair='8a6236'),
 # Jaeger: pike grey and green, upturned hat.
 'au_light': dict(coat='8d99a0', face='4c8a4e', lapel='8d99a0', legs='8d99a0', gaiter=BLACK, tail='4c8a4e', hat='corsehut', plume='3f7f45', epaul='4c8a4e', belts='2f2c2c', pack=True, hair='6b4a2c'),
 'au_gun':   dict(coat='8f6a48', face='c23b34', lapel='8f6a48', legs='e6e0d0', gaiter=BLACK, tail='c23b34', hat='corsehut', plume='e3b53c', epaul='8f6a48', belts=WHITE, pack=False, hair='6b4a2c'),
 'fr_heavy': dict(coat='3757a6', face='c23b34', lapel='3757a6', legs=WHITE, gaiter=BLACK, tail='c23b34', hat='cuirassier', plume='c23b34', epaul='c23b34', cuirass=STEEL, hair='4a3324', horse=COAT, mane=MANE, cloth='3757a6', edge=WHITE),
 'fr_hussar':dict(coat='3f8a55', face='c23b34', lapel='3f8a55', legs='c23b34', gaiter=BLACK, tail='3f8a55', hat='shako', plume='4f9a4a', epaul='e3b53c', braid='edc552', hair='4a3324', horse=COAT, mane=MANE, cloth='3f8a55', edge='e3b53c', tall=True),
 'au_heavy': dict(coat='efeadb', face='8a3030', lapel='efeadb', legs='e6e0d0', gaiter=BLACK, tail='8a3030', hat='crest', plume='e3b53c', epaul='efeadb', cuirass='3a3b44', hair='8a6236', horse=COAT, mane=MANE, cloth='b5453c', edge='e3b53c'),
 'au_light_horse': dict(coat='3f7f55', face='c23b34', lapel='3f7f55', legs=WHITE, gaiter=BLACK, tail='c23b34', hat='crest', plume='e3b53c', epaul='3f7f55', belts=WHITE, hair='6b4a2c', horse=COAT, mane=MANE, cloth='b5453c', edge='e3b53c'),
}

# French dragoons: green coat, brass helmet, no breastplate. Austrian dragoons: white coat, crested helmet.
KIT['fr_dragoon'] = dict(KIT['fr_heavy'], coat='3c7050', lapel='c9574a', tail='c9574a', face='c9574a', epaul='3c7050', belts=WHITE, cloth='3c7050', helm=BRASS)
KIT['au_dragoon'] = dict(KIT['au_heavy'], face='2f3036', tail='2f3036', belts=WHITE)
for _k in ('fr_dragoon', 'au_dragoon'):
    del KIT[_k]['cuirass']
# Border infantry (Grenzer): brown coat, blue Hungarian trousers, black belts, shako.
KIT['au_grenz'] = dict(KIT['au_light'], coat='7a5a42', lapel='7a5a42', epaul='7a5a42', face='c08a3a', tail='c08a3a', legs='5c74a0', hat='shako', plume='e3b53c')

# The Confederation of the Rhine. Bavaria: cornflower blue and a black crested helmet. Wuerttemberg: dark blue, yellow and
# a low crested helmet. Saxony: white coats and the old two-cornered hat, worn until 1810.
KIT['ba_line'] = dict(KIT['fr_line'], coat='7d9cc4', lapel='c23b34', epaul='7d9cc4', hat='crest', plume='26242b', side='e9e4d4', hair='6b4a2c')
KIT['ba_light'] = dict(KIT['ba_line'], coat='4c7350', lapel='2f3036', face='c23b34', epaul='4c7350', legs='8d8f90', side='4f9a4a')
KIT['ba_gun'] = dict(KIT['ba_line'], coat='34486f', lapel='2f3036', epaul='34486f', legs='34486f', side='c23b34', pack=False)
KIT['ba_heavy'] = dict(KIT['au_dragoon'], face='c23b34', tail='c23b34', lapel='c23b34', plume='26242b', side='e9e4d4', cloth='c23b34', edge=WHITE)
KIT['ba_light_horse'] = dict(KIT['au_light_horse'], coat='456b4a', lapel='c23b34', epaul='456b4a', plume='26242b', side='e9e4d4', cloth='c23b34', edge=WHITE)
KIT['wu_line'] = dict(KIT['fr_line'], coat='34446e', face='d9b246', lapel='d9b246', tail='c23b34', epaul='d9b246', hat='kasket', plume='26242b', hair='6b4a2c')
KIT['wu_light'] = dict(KIT['wu_line'], coat='46684a', lapel='46684a', face='2f3036', tail='2f3036', epaul='46684a', legs='46684a', hat='shako', plume='4f9a4a', belts='2f2c2c')
KIT['wu_gun'] = dict(KIT['wu_line'], coat='8aa2c0', lapel='2f3036', face='2f3036', tail='d9b246', epaul='8aa2c0', pack=False)
KIT['wu_heavy'] = dict(KIT['au_light_horse'], coat='34446e', face='d9b246', lapel='d9b246', tail='d9b246', epaul='34446e', plume='26242b', cloth='34446e', edge='d9b246')
KIT['wu_light_horse'] = dict(KIT['au_light_horse'], coat='46684a', face='d9b246', lapel='46684a', tail='d9b246', epaul='46684a', plume='26242b', cloth='46684a', edge='d9b246')
KIT['sa_line'] = dict(KIT['au_line'], face='4f77a8', tail='efeadb', lapel='4f77a8', hat='bicorne', plume=WHITE)
KIT['sa_light'] = dict(KIT['sa_line'], face='4c8a4e', lapel='4c8a4e', plume='4f9a4a')
KIT['sa_gun'] = dict(KIT['au_gun'], coat='46684a', lapel='c23b34', epaul='46684a', hat='bicorne', plume='c23b34')
KIT['sa_heavy'] = dict(KIT['au_dragoon'], coat='e2d3a0', face='34446e', tail='34446e', lapel='34446e', epaul='e2d3a0', hat='bicorne', plume=WHITE, cloth='c23b34', edge='d9b246')
KIT['sa_light_horse'] = dict(KIT['au_light_horse'], coat='b5453c', face='46684a', lapel='46684a', tail='46684a', epaul='b5453c', hat='bicorne', plume=WHITE, cloth='b5453c', edge='d9b246')

KIT['fr_team'] = dict(KIT['fr_gun'], horse=COAT, mane=MANE, cloth='33508f', edge='c23b34')
KIT['au_team'] = dict(KIT['au_gun'], horse=COAT, mane=MANE, cloth='8f6a48', edge='e3b53c')
# The war of 1747. Everyone wears the three-cornered hat, a long coat with turned-back skirts, and long gaiters.
# French: grey-white, with colored cuffs. Irish in French service: red. Dutch and Hessian: blue. British: red. Austrian: white.
GREY, LONG = 'dcd6c4', 'e8e2d0'
KIT['fo_line'] = dict(coat=GREY, face='3a5590', lapel=GREY, legs=GREY, gaiter=LONG, tail=GREY, hat='tricorne', trim='d9ac45', plume='f2eddd', epaul=GREY, belts='c9a877', pack=True, hair='c9c2b4')
KIT['fo_irish'] = dict(KIT['fo_line'], coat='b5453c', face='2f3036', lapel='b5453c', tail='b5453c', epaul='b5453c', legs=LONG)
KIT['fo_light'] = dict(KIT['fo_line'], coat='4a68a0', face='c23b34', lapel='4a68a0', tail='c23b34', epaul='4a68a0', legs='c23b34', gaiter=BLACK, plume='c23b34')
KIT['fo_gun'] = dict(KIT['fo_line'], coat='3f5c92', face='c23b34', lapel='3f5c92', legs='c23b34', tail='c23b34', epaul='3f5c92', pack=False)
KIT['fo_heavy'] = dict(KIT['fr_dragoon'], coat='46639c', face='c23b34', lapel='46639c', tail='c23b34', epaul='46639c', hat='tricorne', trim='f2eddd', plume='f2eddd', cloth='46639c', edge='f2eddd', hair='c9c2b4')
KIT['fo_hussar'] = dict(KIT['fr_hussar'], coat='6f93c4', lapel='6f93c4', epaul='6f93c4', legs='c23b34', tail='6f93c4', braid=WHITE, hat='mirliton', plume='c23b34', cloth='6f93c4', edge='c23b34')
KIT['nl_line'] = dict(KIT['fo_line'], coat='3d5a8c', face='c23b34', lapel='c23b34', legs=LONG, gaiter='4a4744', tail='c23b34', epaul='3d5a8c', trim='f2eddd', plume='d9772c', belts='d8bf94')
KIT['nl_light'] = dict(KIT['nl_line'], coat='6a6f5a', lapel='6a6f5a', face='d9772c', tail='6a6f5a', epaul='6a6f5a', legs='8a7a5c', gaiter=BLACK)
KIT['nl_gun'] = dict(KIT['nl_line'], coat='34486f', epaul='34486f', legs='34486f', pack=False)
KIT['nl_heavy'] = dict(KIT['fo_heavy'], coat=GREY, face='c23b34', lapel=GREY, tail='c23b34', epaul=GREY, trim='d9ac45', plume='d9772c', cloth='c23b34', edge='d9ac45')
KIT['nl_horse'] = dict(KIT['nl_heavy'], coat='3d5a8c', lapel='3d5a8c', epaul='3d5a8c', cloth='3d5a8c')
KIT['hk_line'] = dict(KIT['nl_line'], coat='34466f', face='c9a03c', lapel='c9a03c', tail='c23b34', epaul='34466f', legs=LONG, gaiter=BLACK, plume='c23b34', hat='mitre')
KIT['hk_heavy'] = dict(KIT['nl_heavy'], coat='6f93c4', face='c9574a', lapel='c9574a', tail='c9574a', epaul='6f93c4', plume='f2eddd', cloth='6f93c4')
KIT['hk_light'] = dict(KIT['hk_line'], coat='46614a', face='b5453c', lapel='46614a', tail='b5453c', epaul='46614a', legs='b98f5a', hat='tricorne', trim='d9ac45', plume='4f9a4a')
KIT['hk_gun'] = dict(KIT['hk_line'], coat='34466f', face='b5453c', lapel='b5453c', epaul='34466f', hat='tricorne', pack=False)
# Frankfurt: our own guess, in the red and white of the city's arms.
KIT['ff_line'] = dict(KIT['nl_line'], coat='8a4038', face='efe6d2', lapel='efe6d2', tail='efe6d2', epaul='8a4038', legs='4a4744', gaiter=BLACK, trim='f2eddd', plume='f2eddd')
KIT['ff_light'] = dict(KIT['hk_light'], coat='5a6148', lapel='5a6148', epaul='5a6148', face='8a4038', tail='8a4038', legs='6b5a44', plume='f2eddd')
KIT['ff_heavy'] = dict(KIT['nl_heavy'], coat='8a4038', face='efe6d2', lapel='8a4038', tail='efe6d2', epaul='8a4038', trim='f2eddd', plume='f2eddd', cloth='efe6d2', edge='8a4038')
KIT['ff_gun'] = dict(KIT['ff_line'], coat='4e5158', face='8a4038', lapel='4e5158', epaul='4e5158', legs='4e5158', pack=False)
KIT['gb_line'] = dict(KIT['fo_line'], coat='b03a32', face='d9b246', lapel='d9b246', legs='b03a32', gaiter=LONG, tail='d9b246', epaul='b03a32', trim='f2eddd', plume='2b2a30')
KIT['gb_light'] = dict(KIT['gb_line'], lapel='b03a32', legs='41583f', gaiter='b98a7a', tail='41583f', hat='bonnet', plume='2b2a30')
KIT['gb_gun'] = dict(KIT['gb_line'], coat='34486f', face='c23b34', lapel='c23b34', legs='34486f', tail='c23b34', epaul='34486f', pack=False)
KIT['gb_heavy'] = dict(KIT['nl_heavy'], coat='b03a32', face='34486f', lapel='34486f', tail='34486f', epaul='b03a32', hat='mitre', plume='34486f', cloth='34486f', edge='d9ac45')
KIT['gb_horse'] = dict(KIT['gb_heavy'], face='4c7350', lapel='4c7350', tail='4c7350', hat='tricorne', trim='f2eddd', plume='2b2a30', cloth='4c7350')
KIT['ao_line'] = dict(KIT['fo_line'], coat='efeadb', face='c23b34', lapel='c23b34', legs='efeadb', gaiter=BLACK, tail='c23b34', epaul='efeadb', trim='f2eddd', plume='4c8a4e', hair='6b4a2c')
KIT['ao_light'] = dict(KIT['au_grenz'], coat='a83a32', lapel='a83a32', epaul='a83a32', face='d9b246', tail='a83a32', legs='5c74a0', hat='mirliton', plume='2b2a30')
KIT['ao_gun'] = dict(KIT['ao_line'], coat='8f6a48', face='c23b34', lapel='8f6a48', epaul='8f6a48', pack=False)
KIT['ao_hussar'] = dict(KIT['fo_hussar'], coat='3d5a8c', lapel='3d5a8c', epaul='3d5a8c', tail='3d5a8c', legs='c23b34', braid='edc552', hat='mirliton', plume='3f7f45', cloth='c23b34', edge='edc552')
KIT['fo_team'] = dict(KIT['fo_gun'], horse=COAT, mane=MANE, cloth='3f5c92', edge='c23b34')
KIT['nl_team'] = dict(KIT['nl_gun'], horse=COAT, mane=MANE, cloth='34486f', edge='c23b34')

# The war of 1757. Prussian blue is darker than French blue, and everything about it is tight and plain.
KIT['pr_line'] = dict(KIT['fo_line'], coat='2f4270', face='c23b34', lapel='c23b34', legs='3f3b40', gaiter=BLACK, tail='c23b34', epaul='2f4270', trim='f2eddd', plume='2b2a30', belts=WHITE, hair='d8d2c4')
KIT['pr_guard'] = dict(KIT['pr_line'], hat='mitre', face='d9ac45', lapel='c23b34', plume='f2eddd')
KIT['pr_light'] = dict(KIT['pr_line'], face='7fa0c8', lapel='2f4270', tail='7fa0c8', legs='7fa0c8', trim='2b2a30', plume='7fa0c8', hair='6b4a2c')
KIT['pr_gun'] = dict(KIT['pr_line'], face='2f4270', lapel='2f4270', pack=False)
KIT['pr_heavy'] = dict(KIT['nl_heavy'], coat='efe6cc', face='34486f', lapel='efe6cc', tail='34486f', epaul='efe6cc', cuirass='3a3b44', trim='26252b', plume='f2eddd', cloth='34486f', edge='f2eddd', hair='d8d2c4')
KIT['pr_horse'] = dict(KIT['nl_heavy'], coat='7fa0c8', face='c23b34', lapel='c23b34', tail='c23b34', epaul='7fa0c8', trim='26252b', plume='f2eddd', cloth='7fa0c8', edge='c23b34', hair='d8d2c4')
KIT['pr_hussar'] = dict(KIT['fo_hussar'], coat='a83a32', lapel='a83a32', epaul='34486f', tail='a83a32', legs='efe3c2', braid=WHITE, hat='mirliton', plume='f2eddd', cloth='34486f', edge='a83a32')
KIT['ao_heavy'] = dict(KIT['nl_heavy'], coat='efeadb', face='c23b34', lapel='efeadb', tail='c23b34', epaul='efeadb', legs='c23b34', cuirass='3a3b44', trim='d9ac45', plume='4c8a4e', cloth='c23b34', edge='d9ac45', hair='6b4a2c')
# The Army of the Empire: every contingent dressed as its prince could pay for. This is one of them.
KIT['re_line'] = dict(KIT['fo_line'], coat='d8d0ba', face='4f6fa0', lapel='4f6fa0', legs='4f6fa0', gaiter=BLACK, tail='4f6fa0', epaul='d8d0ba', trim='d9ac45', plume='4c8a4e', hair='6b4a2c')
KIT['re_heavy'] = dict(KIT['nl_heavy'], coat='d8d0ba', face='8a3030', lapel='d8d0ba', tail='8a3030', epaul='d8d0ba', cuirass='3a3b44', trim='d9ac45', plume='4c8a4e', cloth='8a3030', edge='d9ac45')
KIT['re_gun'] = dict(KIT['re_line'], coat='6f747c', face='8a3030', lapel='6f747c', epaul='6f747c', legs='6f747c', tail='8a3030', pack=False)

for _k, _c, _e in (('ba', '34486f', 'c23b34'), ('wu', '8aa2c0', '2f3036'), ('sa', '46684a', 'c23b34')):
    KIT[_k + '_team'] = dict(KIT[_k + '_gun'], horse=COAT, mane=MANE, cloth=_c, edge=_e)


def limb(m, a, b, l1, l2, bend, r, col, end=None, end_frac=0.75, end_r=None):
    """Two-bone limb from a to b. The joint points toward bend."""
    a, b = V(*a), V(*b)
    d = b - a; L = np.linalg.norm(d)
    if L > (l1 + l2) * 0.995:
        b = a + d / L * (l1 + l2) * 0.995; d = b - a; L = np.linalg.norm(d)
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = np.sqrt(max(0, l1 * l1 - x * x))
    t = d / L; side = unit(V(*bend) - t * (V(*bend) @ t))
    j = a + t * x + side * h
    ref = (0, 0, 1) if abs(t[0]) > 0.8 else (1, 0, 0)
    m.tube([a, j], [r[0], r[1]], col, ref=ref, smooth=False)
    m.ball(j, r[1] * 1.03, col)
    if end:
        k = j + (b - j) * end_frac
        m.tube([j, k], [r[1], (r[1] + r[2]) / 2], col, ref=ref, smooth=False)
        e = end_r or r[2] * 1.25
        m.tube([k, b], [e, e], end, ref=ref, smooth=False)
    else:
        m.tube([j, b], [r[1], r[2]], col, ref=ref, smooth=False)
    return j, b


def leg(m, hip, foot, k, bend=(0, 0, 1), toe=(0, 0, 1)):
    ankle = V(*foot) + V(0, 0.09, 0)
    limb(m, hip, ankle, 0.43, 0.42, bend, (0.098, 0.068, 0.046), k['legs'], k['gaiter'], 0.12, 0.062)
    t = unit(V(*toe))
    m.tube([ankle + V(0, -0.045, 0) - t * 0.05, ankle + V(0, -0.05, 0) + t * 0.17], [(0.05, 0.045), (0.042, 0.03)], BLACK, smooth=False)


def head(m, c, k):
    """c: base of the neck."""
    c = V(*c)
    m.push(pivot=c, scale=HEAD)
    m.tube([c, c + V(0, 0.11, 0.01)], [0.075, 0.06], k['face'])
    m.tube([c + V(0, 0.035, 0.0), c + V(0, 0.075, 0.0)], [0.088, 0.085], k['face'], w=1.6)
    h = c + V(0, 0.205, 0.015)
    m.ball(h, (0.083, 0.115, 0.1), SKIN, w=1.4, paint=lambda D: [((D[..., 2] < 0.12) & (D[..., 1] > -0.55) | (np.abs(D[..., 0]) > .82) & (D[..., 1] > -0.3), k['hair'])])
    m.ball(h + V(0, -0.005, 0.105), 0.021, SKIN, w=1.4)
    m.box(h + V(0, -0.052, 0.092), (0.075, 0.018, 0.022), k['hair'], w=1.3)
    t = h + V(0, 0.05, 0)
    hat = k['hat']
    if hat == 'shako':
        m.tube([t, t + V(0, 0.09, 0), t + V(0, 0.215, 0)], [0.106, 0.112, 0.132], BLACK, paint=lambda u, a: [(u > 0.9, k['face'])])
        m.box(t + V(0, 0.012, 0.125), (0.15, 0.02, 0.09), '1c1b20')
        m.ball(t + V(0, 0.085, 0.118), (0.045, 0.05, 0.02), BRASS, w=1.8)
        if k.get('tall'):
            m.tube([t + V(0, 0.2, 0.1), t + V(0, 0.32, 0.1), t + V(0, 0.44, 0.085)], [0.026, 0.04, 0.022], k['plume'], w=1.5)
        else:
            m.ball(t + V(0, 0.25, 0.1), 0.044, k['plume'], w=1.5)
    elif hat == 'kasket' or hat == 'crest':
        big = hat == 'crest'
        m.ball(t + V(0, 0.03, -0.005), (0.112, 0.125, 0.125), '34323a')
        m.box(t + V(0, 0.01, 0.13), (0.16, 0.02, 0.08), '34323a')
        m.ball(t + V(0, 0.075, 0.105), (0.06, 0.055, 0.02), BRASS, w=1.7)
        r = 0.045 if big else 0.036
        path = [t + V(0, 0.13, 0.13), t + V(0, 0.215, 0.075), t + V(0, 0.225, -0.03), t + V(0, 0.15, -0.135)]
        m.tube(path, [r * .8, r * 1.3, r * 1.3, r], k['plume'], paint=lambda u, a: [(u > 0.56, BLACK)], w=1.4)
        if k.get('side'):
            m.tube([t + V(-0.11, 0.05, 0.03), t + V(-0.13, 0.18, 0.03), t + V(-0.12, 0.29, 0.01)], [0.02, 0.032, 0.016], k['side'], w=1.6)
    elif hat == 'bicorne':
        m.ball(t + V(0, 0.03, 0), (0.105, 0.11, 0.115), '2b2a30')
        for z in (-0.085, 0.085):
            m.tube([t + V(-0.23, 0.03, z * 0.3), t + V(-0.12, 0.13, z), t + V(0, 0.185, z), t + V(0.12, 0.13, z), t + V(0.23, 0.03, z * 0.3)], [0.028, 0.05, 0.06, 0.05, 0.028], '2b2a30')
        m.ball(t + V(-0.09, 0.15, 0.12), 0.032, WHITE, w=1.7)
        m.tube([t + V(-0.09, 0.19, 0.09), t + V(-0.09, 0.31, 0.08)], [0.03, 0.022], k['plume'], w=1.5)
    elif hat == 'tricorne':
        m.ball(t + V(0, 0.035, 0), (0.108, 0.105, 0.115), '26252b')
        # Three turned-up sides, with lace along the top edge. One corner points forward.
        c3 = [t + V(0, 0.045, 0.225), t + V(-0.205, 0.05, -0.095), t + V(0.205, 0.05, -0.095)]
        for a3, b3 in ((0, 1), (1, 2), (2, 0)):
            p, q = c3[a3], c3[b3]
            mid = (p + q) / 2 + V(0, 0.075, 0) - unit(((p + q) / 2 - t) * V(1, 0, 1)) * 0.02
            m.tube([p, (p + mid) / 2 + V(0, 0.018, 0), mid, (q + mid) / 2 + V(0, 0.018, 0), q], [0.022, 0.042, 0.052, 0.042, 0.022], '26252b')
            up = V(0, 0.05, 0)
            m.tube([p + V(0, 0.02, 0), (p + mid) / 2 + V(0, 0.055, 0), mid + up, (q + mid) / 2 + V(0, 0.055, 0), q + V(0, 0.02, 0)], [0.013] * 5, k.get('trim', BRASS), w=1.7)
        m.ball(t + V(-0.1, 0.13, 0.08), 0.03, k['plume'], w=1.7)
    elif hat == 'mitre':
        # The tall pointed cap of the fusiliers and grenadiers: a metal front plate, cloth behind.
        m.tube([t, t + V(0, 0.12, -0.005), t + V(0, 0.27, -0.02), t + V(0, 0.36, -0.03)], [(0.105, 0.11), (0.098, 0.09), (0.055, 0.05), (0.018, 0.018)], k['face'])
        m.tube([t + V(0, 0.0, 0.07), t + V(0, 0.13, 0.075), t + V(0, 0.27, 0.035), t + V(0, 0.36, 0.0)], [(0.1, 0.045), (0.09, 0.035), (0.05, 0.028), (0.014, 0.014)], BRASS, w=1.5)
        m.ball(t + V(0, 0.375, -0.02), 0.03, k['plume'], w=1.7)
    elif hat == 'mirliton':
        # The tall felt cap of the hussars and Croats.
        m.tube([t, t + V(0, 0.13, 0), t + V(0, 0.27, -0.01)], [0.108, 0.098, 0.088], '2a282d')
        m.tube([t + V(0.09, 0.26, 0), t + V(0.14, 0.16, 0.0), t + V(0.15, 0.03, -0.02)], [0.03, 0.036, 0.02], k['plume'], w=1.4)
    elif hat == 'bonnet':
        m.ball(t + V(0, 0.045, 0), (0.135, 0.06, 0.135), '34466f')
        m.tube([t, t + V(0, 0.025, 0)], [0.108, 0.11], 'c23b34')
        m.ball(t + V(0, 0.105, 0), 0.026, 'c23b34', w=1.7)
    elif hat == 'corsehut':
        m.ball(t + V(0, 0.05, 0), (0.108, 0.13, 0.115), '34323a')
        m.tube([t + V(0, 0.0, 0), t + V(0, 0.02, 0)], [(0.15, 0.165), (0.155, 0.17)], '34323a')
        m.tube([t + V(-0.13, 0.02, 0), t + V(-0.13, 0.21, 0)], [(0.018, 0.15), (0.018, 0.09)], '34323a')
        m.tube([t + V(-0.13, 0.18, 0), t + V(-0.14, 0.3, 0.0), t + V(-0.12, 0.37, -0.03)], [0.026, 0.035, 0.018], k['plume'], w=1.5)
        m.ball(t + V(-0.03, 0.06, 0.11), (0.03, 0.03, 0.02), BRASS, w=1.6)
    elif hat == 'cuirassier':
        m.ball(t + V(0, 0.03, 0), (0.11, 0.13, 0.12), k.get('helm', STEEL))
        m.tube([t + V(0, 0.0, 0), t + V(0, 0.04, 0)], [(0.115, 0.125), (0.114, 0.124)], '3a2a24')
        m.box(t + V(0, 0.005, 0.13), (0.15, 0.02, 0.08), '2b2a30')
        m.tube([t + V(0, 0.12, 0.12), t + V(0, 0.2, 0.07), t + V(0, 0.2, -0.04), t + V(0, 0.12, -0.12)], [0.028, 0.034, 0.034, 0.028], BRASS, w=1.4)
        m.tube([t + V(0, 0.2, 0.0), t + V(0, 0.18, -0.13), t + V(0, 0.0, -0.18), t + V(0, -0.2, -0.17)], [0.03, 0.045, 0.05, 0.03], '231f22', w=1.3)
        m.tube([t + V(-0.11, 0.06, 0.02), t + V(-0.13, 0.2, 0.02), t + V(-0.12, 0.33, 0.0)], [0.022, 0.034, 0.018], k['plume'], w=1.6)
    m.pop()


def torso(m, k, base, mounted=False):
    """base: middle of the hips. Returns the shoulders."""
    b = V(*base)
    path = [b + V(0, -0.02, 0), b + V(0, 0.12, 0.0), b + V(0, 0.3, 0.015), b + V(0, 0.43, 0.0), b + V(0, 0.5, -0.005)]
    rad = [(0.158, 0.115), (0.145, 0.108), (0.18, 0.128), (0.185, 0.112), (0.09, 0.075)]
    def paint(u, a):
        # a = 90 degrees is the back or the chest, by the sign below.
        front = -np.sin(a); x = np.cos(a)
        out = []
        if k['lapel'] != k['coat']:
            out.append(((front > 0.35) & (np.abs(x) < 0.8) & (u > 0.3) & (u < 0.93), k['lapel']))
        elif 'braid' not in k:
            out.append(((front > 0.5) & (np.abs(np.abs(x) - 0.2) < 0.09) & (u > 0.3) & (u < 0.93), BRASS if k['coat'] != 'efeadb' else k['face']))
        if 'braid' in k:
            out.append(((front > 0.2) & (np.abs(x) < 0.75) & (np.sin(u * 60) > 0.1) & (u > .25) & (u < 0.93), k['braid']))
        out.append(((front > 0.6) & (np.abs(x) < 0.3) & (u < 0.3), k['legs']))
        if k.get('belts'):
            y = u - 0.3
            out.append(((np.abs(np.abs(x) * 1.25 - (0.2 + y * 1.15)) < 0.13) & (u > 0.12) & (u < 0.96) if False else
                        ((np.abs(x * np.sign(front) - (u - 0.45) * 1.9) < 0.17) | (np.abs(x * np.sign(front) + (u - 0.45) * 1.9) < 0.17)) & (u > 0.12) & (u < 0.95), k['belts']))
        return out
    m.tube(path, rad, k['coat'], paint=paint)
    if 'cuirass' in k:
        m.tube([b + V(0, 0.08, 0), b + V(0, 0.28, 0.03), b + V(0, 0.42, 0.01)], [(0.165, 0.13), (0.2, 0.158), (0.165, 0.12)], k['cuirass'],
               paint=lambda u, a: [(u < 0.09, k['face'])])
    # Coat tails.
    if not mounted:
        for s in (-1, 1):
            m.tube([b + V(s * 0.075, 0.04, -0.07), b + V(s * 0.085, -0.14, -0.115), b + V(s * 0.075, -0.33, -0.125)],
                   [(0.085, 0.04), (0.08, 0.035), (0.05, 0.025)], k['coat'], paint=lambda u, a: [((u > 0.45) & (np.cos(a) * s < 0.1), k['tail'])])
    else:
        m.tube([b + V(0, 0.03, -0.08), b + V(0, -0.1, -0.2)], [(0.14, 0.05), (0.1, 0.03)], k['coat'], paint=lambda u, a: [(u > 0.6, k['tail'])])
    for s in (-1, 1):
        m.ball(b + V(s * 0.195, 0.44, 0), (0.075, 0.045, 0.07), k['epaul'], w=1.2)
    if k.get('pack'):
        m.box(b + V(0, 0.27, -0.2), (0.3, 0.3, 0.13), '94663f')
        m.tube([b + V(-0.17, 0.465, -0.2), b + V(0.17, 0.465, -0.2)], [0.062, 0.062], 'b9ae95', ref=(0, 1, 0))
        m.box(b + V(0.09, -0.06, -0.175), (0.18, 0.12, 0.07), BLACK)
    return b + V(-0.2, 0.42, 0), b + V(0.2, 0.42, 0), b + V(0, 0.48, 0)


def arm(m, k, sh, hand, bend):
    _, e = limb(m, sh, hand, 0.29, 0.27, bend, (0.066, 0.056, 0.046), k['coat'], k['face'], 0.7, 0.054)
    m.ball(e, 0.047, SKIN)


def musket(m, butt, d):
    """From the butt plate along d. 1.5 m, plus the bayonet."""
    butt, d = V(*butt), unit(V(*d))
    down = unit(V(0, -1, 0) - d * (V(0, -1, 0) @ d)) if abs(d[1]) < 0.95 else V(0, 0, 1)
    ref = (1, 0, 0) if abs(d[0]) < 0.9 else (0, 0, 1)
    m.tube([butt + down * 0.05, butt + d * 0.3 + down * 0.02, butt + d * 0.45], [(0.026, 0.06), (0.026, 0.035), (0.026, 0.03)], WOOD, ref=ref, w=1.5)
    m.tube([butt + d * 0.42, butt + d * 1.2], [0.026, 0.023], WOOD, ref=ref, w=1.5, smooth=False)
    m.tube([butt + d * 0.45 - down * 0.022, butt + d * 1.4 - down * 0.014], [0.017, 0.016], STEEL, ref=ref, w=1.7, smooth=False)
    m.tube([butt + d * 1.4, butt + d * 1.74], [0.017, 0.013], 'e6ecf2', ref=ref, w=2.4, smooth=False)


def feet(phase, stride, lift):
    """Foot place for a walk cycle. phase 0..1."""
    p = phase % 1.0
    if p < 0.5:                       # on the ground, moving back
        return V(0, 0, stride * (0.5 - 2 * p))
    q = (p - 0.5) * 2
    return V(0, lift * np.sin(np.pi * q), stride * (-0.5 + q))


def soldier(uniform, pose, t=0.0):
    k = KIT[uniform]; m = Model()
    gun = uniform.endswith('gun')
    if pose in ('dead', 'fall'):
        back = pose == 'dead'
        m.push(pivot=(0, 0.1, 0), pitch=-1.45 if back else 1.42, move=(0, 0.06, 0.8 if back else -0.8))
        leg(m, (-0.09, 0.9, 0), (-0.17, 0.06, 0.02), k); leg(m, (0.09, 0.9, 0), (0.24, 0.12, 0.16 if back else 0.0), k)
        l, r, n = torso(m, k, (0, 0.92, 0))
        arm(m, k, l, (-0.62, 1.5, 0.02), (0, -1, 0)); arm(m, k, r, (0.5, 0.98, 0.0), (1, 0, 0))
        head(m, n, k); m.pop()
        if not gun:
            m.push(yaw=0.7); musket(m, (0.75, 0.05, -0.9), (0.05, 0, 1)); m.pop()
        return m
    if pose == 'stand':
        leg(m, (-0.09, 0.9, 0), (-0.1, 0, 0), k, toe=(-0.3, 0, 1)); leg(m, (0.09, 0.9, 0), (0.1, 0, 0), k, toe=(0.3, 0, 1))
        l, r, n = torso(m, k, (0, 0.92, 0))
        arm(m, k, r, (0.27, 0.88, 0.03), (0.4, 0, -1))
        if gun:
            arm(m, k, l, (-0.27, 0.88, 0.03), (-0.4, 0, -1))
        else:
            arm(m, k, l, (-0.2, 1.0, 0.2), (-0.5, 0, -1)); musket(m, (-0.2, 0.9, 0.17), (-0.03, 1, -0.2))
        head(m, n, k)
    elif pose == 'march':
        bob = 0.025 * abs(np.sin(2 * np.pi * t))
        for s, ph in ((-1, t), (1, t + 0.5)):
            leg(m, (s * 0.09, 0.9 + bob, 0), V(s * 0.09, 0, 0) + feet(ph, 0.62, 0.13), k)
        m.push(pivot=(0, 0.9, 0), pitch=0.05, yaw=0.08 * np.cos(2 * np.pi * t))
        l, r, n = torso(m, k, (0, 0.92 + bob, 0))
        sw = np.cos(2 * np.pi * t)
        arm(m, k, r, (0.27, 0.93, 0.05 + 0.24 * sw), (0.3, 0, -1))
        if gun:
            arm(m, k, l, (-0.27, 0.93, 0.05 - 0.24 * sw), (-0.3, 0, -1))
        else:
            arm(m, k, l, (-0.2, 1.02 + bob, 0.2), (-0.5, 0, -1)); musket(m, (-0.2, 0.92 + bob, 0.17), (-0.03, 1, -0.24))
        head(m, n, k); m.pop()
    elif pose == 'aim':
        leg(m, (-0.09, 0.88, 0), (-0.12, 0, 0.24), k); leg(m, (0.09, 0.88, 0), (0.13, 0, -0.22), k, toe=(0.8, 0, 0.6))
        m.push(pivot=(0, 0.9, 0), yaw=0.55, pitch=0.04)
        l, r, n = torso(m, k, (0, 0.9, 0)); L, R, NN = m.at(l), m.at(r), m.at(n)
        m.pop()
        kick = 0.05 * t
        butt = V(0.13, 1.37 + kick * .6, 0.02 - kick); d = unit(V(-0.05, 0.02 + kick * 1.6, 1))
        musket(m, butt, d)
        arm(m, k, R, butt + d * 0.33 + V(0.02, -0.04, 0), (1, -0.35, 0)); arm(m, k, L, butt + d * 0.72 + V(0, -0.05, 0), (-0.2, -1, 0))
        m.push(pivot=NN, roll=-0.12, yaw=0.05); head(m, NN + V(0.02, -0.01, 0.03), k); m.pop()
    elif pose == 'load':
        leg(m, (-0.09, 0.9, 0), (-0.14, 0, 0.1), k, toe=(-0.3, 0, 1)); leg(m, (0.09, 0.9, 0), (0.12, 0, -0.08), k, toe=(0.6, 0, 1))
        l, r, n = torso(m, k, (0, 0.92, 0))
        musket(m, (-0.16, 0.06, 0.28), (0.12, 1, 0.1))
        arm(m, k, l, (-0.09, 0.98, 0.36), (-1, -0.4, 0))
        y = 1.62 + 0.22 * t
        arm(m, k, r, (0.08, y - 0.04, 0.4), (1, -0.5, 0))
        m.tube([(0.05, 1.45, 0.42), (0.09, y + 0.34 * t, 0.45)], [0.013, 0.013], STEEL, w=2.0, smooth=False)
        head(m, n, k)
    elif pose == 'charge':
        bob = 0.05 * abs(np.sin(2 * np.pi * t))
        for s, ph in ((-1, t), (1, t + 0.5)):
            f = feet(ph, 1.0, 0.34)
            leg(m, (s * 0.09, 0.87 + bob, 0), V(s * 0.09, 0, -0.05) + f, k)
        m.push(pivot=(0, 0.88, 0), pitch=0.24, yaw=0.3)
        l, r, n = torso(m, k, (0, 0.9 + bob, 0)); L, R, NN = m.at(l), m.at(r), m.at(n); m.pop()
        if not gun:
            butt = V(0.24, 1.0 + bob, -0.16); d = unit(V(-0.12, 0.26, 1))
            musket(m, butt, d)
            arm(m, k, R, butt + d * 0.32, (0.7, 0, -1)); arm(m, k, L, butt + d * 0.78 + V(0, -0.03, 0), (-1, -0.6, 0))
        else:
            sw = np.cos(2 * np.pi * t) * 0.3
            arm(m, k, R, (0.3, 1.1, 0.2 + sw), (0.5, 0, -1)); arm(m, k, L, (-0.3, 1.1, 0.2 - sw), (-0.5, 0, -1))
        m.push(pivot=NN, pitch=0.05); head(m, NN + V(0, 0, 0.02), k); m.pop()
    elif pose == 'ram':               # a gunner at work, with the rammer
        leg(m, (-0.09, 0.88, 0), (-0.16, 0, 0.22), k); leg(m, (0.09, 0.88, 0), (0.16, 0, -0.2), k)
        m.push(pivot=(0, 0.9, 0), pitch=0.2)
        l, r, n = torso(m, k, (0, 0.9, 0)); L, R, NN = m.at(l), m.at(r), m.at(n); m.pop()
        z = 0.42 + 0.14 * t
        m.tube([(-0.3, 1.0, z - 0.9), (0.22, 1.2, z + 0.9)], [0.022, 0.022], WOOD, w=1.7, smooth=False)
        m.tube([(0.2, 1.19, z + 0.85), (0.26, 1.215, z + 1.05)], [0.06, 0.06], 'b9ae95', smooth=False)
        arm(m, k, R, (0.07, 1.15, z + 0.35), (1, -0.5, 0)); arm(m, k, L, (-0.06, 1.08, z - 0.05), (-1, -0.5, 0))
        head(m, NN, k)
    return m


# --- Horses ------------------------------------------------------------------

def horse(m, k, gait, t, lift=0.0):
    c, mane = k['horse'], k['mane']
    m.tube([(0, 1.18, -0.86), (0, 1.22, -0.66), (0, 1.16, -0.3), (0, 1.12, 0.1), (0, 1.17, 0.45), (0, 1.2, 0.68)],
           [(0.12, 0.13), (0.27, 0.29), (0.275, 0.29), (0.28, 0.3), (0.25, 0.3), (0.13, 0.17)], c)
    reach = 0.10 if gait == 'gallop' else 0.0
    nod = 0.05 * np.sin(2 * np.pi * t) if gait != 'stand' else 0.0
    neck = [V(0, 1.25, 0.52), V(0, 1.5, 0.78 + reach), V(0, 1.78 - reach + nod, 0.98 + reach * 1.6)]
    m.tube(neck, [(0.145, 0.24), (0.105, 0.165), (0.085, 0.115)], c)
    h = neck[2]
    m.tube([h + V(0, 0.05, -0.05), h + V(0, -0.03, 0.16), h + V(0, -0.2 + reach, 0.36 + reach * .6), h + V(0, -0.26 + reach, 0.44 + reach * .6)],
           [(0.08, 0.105), (0.078, 0.1), (0.052, 0.062), (0.05, 0.05)], c)
    m.tube([h + V(0, -0.02, 0.18), h + V(0, -0.13 + reach * .6, 0.32)], [(0.081, 0.07), (0.06, 0.06)], '2b2220', w=0.8)
    for s in (-1, 1):
        m.tube([h + V(s * 0.05, 0.09, -0.04), h + V(s * 0.062, 0.22, -0.04)], [0.03, 0.008], c)
    m.tube([h + V(0, 0.12, 0.0), h + V(0, 0.05, -0.14), neck[1] + V(0, 0.1, -0.15), neck[0] + V(0, 0.2, -0.16)], [(0.035, 0.04), (0.04, 0.06), (0.04, 0.07), (0.03, 0.04)], mane, w=1.2)
    sway = 0.12 if gait == 'gallop' else 0.0
    m.tube([(0, 1.32, -0.88), (0, 1.22 + sway, -1.06 - sway), (0, 0.86 + sway * 1.8, -1.14 - sway * 2.4), (0, 0.55 + sway * 3, -1.12 - sway * 3)], [0.05, 0.075, 0.085, 0.03], mane, w=1.1)
    fore = [(-0.14, 1.02, 0.5), (0.14, 1.02, 0.5)]; hind = [(-0.15, 1.05, -0.62), (0.15, 1.05, -0.62)]
    if gait == 'stand':
        off = [V(0, 0, 0.02), V(0, 0, -0.03), V(0, 0, -0.1), V(0, 0, 0.02)]
    elif gait == 'walk':
        off = [feet(t + p, 0.62, 0.16) for p in (0, 0.5, 0.75, 0.25)]
    else:
        off = [feet(t + p, 1.35, 0.42) for p in (0.02, 0.17, 0.52, 0.66)]
    for i, (x, y, z) in enumerate(fore + hind):
        f = i < 2
        hoof = V(x, 0.06, z + (0.04 if f else -0.1)) + off[i] * (1 if gait != 'gallop' else V(1, 1, 1.0))
        limb(m, (x, y, z), hoof + V(0, 0.05, 0), 0.52, 0.50, (0, 0, 1) if f else (0, 0, -1), (0.12 if f else 0.15, 0.062, 0.04), c, SHANK, 0.6, 0.045)
        m.tube([hoof + V(0, 0.06, 0), hoof + V(0, -0.05, 0.02)], [0.052, 0.068], '2b2220', smooth=False)


def rider(uniform, pose, t=0.0):
    k = KIT[uniform]; m = Model(0.0095)
    if pose == 'dead':
        m.push(pivot=(0, 0.25, 0), roll=1.45, move=(0.35, 0.08, 0)); horse(m, k, 'walk', 0.3); m.pop()
        m.push(pivot=(0, 0.1, 0), pitch=-1.45, yaw=0.9, move=(-1.0, 0.1, 0.9))
        leg(m, (-0.09, 0.9, 0), (-0.2, 0.06, 0), k); leg(m, (0.09, 0.9, 0), (0.24, 0.1, 0.1), k)
        l, r, n = torso(m, k, (0, 0.92, 0)); arm(m, k, l, (-0.6, 1.5, 0), (0, -1, 0)); arm(m, k, r, (0.55, 1.0, 0), (1, 0, 0)); head(m, n, k); m.pop()
        return m
    gait = {'stand': 'stand', 'walk': 'walk'}.get(pose, 'gallop')
    y = 0.05 * np.sin(2 * np.pi * t) if gait == 'gallop' else 0.0
    m.push(pivot=(0, 1.1, 0), pitch=-0.07 * np.cos(2 * np.pi * t) if gait == 'gallop' else 0.0, move=(0, y, 0))
    if pose == 'fight':
        m.pop(); m.push(pivot=(0, 0.9, -0.6), pitch=-0.2 - 0.12 * t)
    horse(m, k, gait, t)
    # Saddle cloth with a pale edge.
    for r_, col, a, b in ((0.012, k['edge'], -0.74, 0.12), (0.028, k['cloth'], -0.68, 0.06)):
        m.tube([(0, 1.165, a), (0, 1.13, (a + b) / 2), (0, 1.12, b)], [(0.29 + r_, 0.3 + r_)] * 3, col,
               paint=lambda u, an: [(np.sin(an) > (0.55 if r_ < .02 else 0.42), k['horse'])], w=1.1, cap=False)
    m.box((0, 1.47, -0.1), (0.26, 0.1, 0.46), LEATHER)
    m.tube([(-0.26, 1.5, -0.42), (0.26, 1.5, -0.42)], [0.085, 0.085], k['cloth'], ref=(0, 1, 0), paint=lambda u, a: [((u < 0.12) | (u > 0.88), k['edge'])])
    lean = 0.22 if gait == 'gallop' else 0.02
    for s in (-1, 1):
        hip = V(s * 0.12, 1.55, -0.06); foot = V(s * 0.37, 0.86, 0.12)
        limb(m, hip, foot + V(0, 0.08, 0), 0.42, 0.42, (s * 0.5, 0.3, 1), (0.1, 0.075, 0.05), k['legs'], BLACK, 0.05, 0.072)
        m.tube([foot + V(0, 0.03, -0.06), foot + V(s * .02, 0.04, 0.16)], [(0.05, 0.045), (0.042, 0.03)], BLACK, smooth=False)
    m.push(pivot=(0, 1.55, -0.08), pitch=lean)
    l, r, n = torso(m, k, (0, 1.56, -0.08), mounted=True); L, R, NN = m.at(l), m.at(r), m.at(n); m.pop()
    R_, t_ = m.stack[-1]; inv = lambda p: R_.T @ (p - t_)
    L, R, NN = inv(L), inv(R), inv(NN)
    hand = V(-0.06, 1.72, 0.28); arm(m, k, L, hand, (-1, -0.6, -0.2))
    m.tube([hand, (-0.1, 1.62, 0.85), (-0.07, 1.62, 1.2)], [0.014] * 3, LEATHER, w=1.4)
    if pose in ('stand', 'walk'):
        g = V(0.3, 1.72, 0.2); arm(m, k, R, g, (0.6, -0.4, -1)); d = unit(V(0.02, 1, -0.12))
    elif pose == 'gallop':
        g = R + V(0.08, 0.22, 0.42); arm(m, k, R, g, (1, -0.3, 0)); d = unit(V(-0.05, 0.42, 1))
    else:
        g = R + (V(0.18, 0.44, 0.1) if t < 0.5 else V(0.12, 0.1, 0.48)); arm(m, k, R, g, (1, 0, -0.4)); d = unit(V(-0.1, 1, -0.5) if t < 0.5 else V(-0.35, 0.05, 1))
    if not uniform.endswith('team'):
        m.ball(g, 0.055, BRASS)
        m.tube([g, g + d * 0.45, g + d * 0.92], [0.02, 0.02, 0.014], 'e6ecf2', w=2.4)
    head(m, NN, k)
    m.pop()
    return m


def wheel(m, c, r, col, spin=0.0, d=0.028):
    a = np.linspace(0, 2 * np.pi, 25)
    ring = np.stack([np.full(25, c[0]), c[1] + r * np.cos(a), c[2] + r * np.sin(a)], 1)
    m.tube(ring, [0.045] * 25, col, w=1.4, cap=False)
    for i in range(6):
        b = spin + i * np.pi / 6
        m.tube([(c[0], c[1] - r * np.cos(b), c[2] - r * np.sin(b)), (c[0], c[1] + r * np.cos(b), c[2] + r * np.sin(b))], [d, d], col, smooth=False)
    m.tube([(c[0] - 0.12, c[1], c[2]), (c[0] + 0.12, c[1], c[2])], [0.075, 0.075], BLACK, ref=(0, 1, 0), smooth=False)


def cannon(side, recoil=0.0):
    m = Model(0.0095)
    wood = {'fr': '6f7d4c', 'au': 'd9a63a', 'ba': '7f95ab', 'wu': '8b7a58', 'sa': '5c646b'}[side]
    bronze = 'cf9a4a'
    m.push(move=(0, 0, -recoil))
    y = 0.78
    d = unit(V(0, 0.05, 1)); b = V(0, y + 0.22, -0.55)
    m.tube([b - d * 0.14, b - d * 0.05, b, b + d * 0.5, b + d * 1.5, b + d * 1.62, b + d * 1.7], [0.03, 0.05, 0.15, 0.142, 0.1, 0.13, 0.11], bronze, paint=lambda u, a: [((np.abs(u - 0.36) < 0.02) | (np.abs(u - 0.62) < 0.02), 'f0cf86'), (u > .985, BLACK)])
    for s in (-1, 1):
        m.tube([(s * 0.17, y + 0.08, 0.35), (s * 0.16, y - 0.02, -0.4), (s * 0.12, 0.2, -1.7)], [(0.055, 0.14), (0.055, 0.13), (0.05, 0.08)], wood)
    for z, yy in ((-0.75, .55), (-1.5, .28)):
        m.box((0, yy, z), (0.3, 0.09, 0.12), wood)
    m.tube([(-0.62, y - 0.02, 0.02), (0.62, y - 0.02, 0.02)], [0.05, 0.05], wood, ref=(0, 1, 0))
    for s in (-1, 1):
        wheel(m, (s * 0.7, y - 0.03, 0.02), 0.7, wood, spin=0.2)
    m.pop()
    return m
