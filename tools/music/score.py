#!/usr/bin/env python3
"""Writes the music as MIDI and renders it to MP3 files in assets/music.
Needs fluidsynth, vorbis-tools and the FluidR3 sound font (MIT license):
  apt install fluidsynth fluid-soundfont-gm ffmpeg
Tunes and their sources are in docs/music.md."""
import os, random, re, struct, subprocess, sys, wave

import numpy as np

FONT = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
OUT = os.path.join(os.path.dirname(__file__), '../../assets/music')
Q = 480                              # ticks in a quarter note
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
VIOLIN, VIOLA, CELLO, STRINGS, HARPSI, FLUTE, FIFE, OBOE, BASSOON, HORN, HARP = 40, 41, 42, 48, 6, 73, 72, 68, 70, 60, 46
KICK, SNARE, TOM, ROLL = 35, 38, 41, 38


def tune(text, unit, sharps='', up=0):
    """ABC-like notes to (pitch or None, quarters). ^ _ = are accidentals, > and < dot a pair."""
    out, dot = [], 1.0
    for acc, name, marks, num, pair in re.findall(r"([\^_=]?)([A-Ga-gz])([',]*)(\d*/?\d*)([<>]?)", text.replace('|', ' ')):
        if '/' in num:
            a, b = num.split('/')
            n = float(a or 1) / float(b or 2)
        else:
            n = float(num or 1)
        n *= unit * dot
        dot = 1.0
        if pair:
            dot, n = (0.5, n * 1.5) if pair == '>' else (1.5, n * 0.5)
        if name == 'z':
            out.append((None, n))
            continue
        p = 60 + STEP[name.upper()] + (12 if name.islower() else 0) + 12 * marks.count("'") - 12 * marks.count(',')
        p += {'^': 1, '_': -1, '=': 0, '': 1 if name.upper() in sharps else 0}[acc]
        out.append((p + up, n))
    return out


def chord(name):
    """A chord name to (root 0-11, its notes)."""
    m = re.match(r'([A-G])(#|b)?(m)?(7)?', name)
    r = (STEP[m[1]] + (m[2] == '#') - (m[2] == 'b')) % 12
    return r, [r, (r + (3 if m[3] else 4)) % 12, (r + 7) % 12] + ([(r + 10) % 12] if m[4] else [])


def near(pc, want):
    return min((pc + 12 * o for o in range(11)), key=lambda p: abs(p - want))


class Score:
    def __init__(self, bpm, seed=1):
        self.bpm, self.notes, self.voices = bpm, [], {}
        self.rng = random.Random(seed)

    def voice(self, program, pan=64, room=60, vol=100):
        ch = [c for c in range(16) if c != 9][len(self.voices)]
        self.voices[ch] = (program, pan, room, vol)
        return ch

    def put(self, ch, t, dur, pitch, vel):
        # Players are never exactly together.
        self.notes.append((max(0, t + self.rng.gauss(0, 0.012)), max(0.05, dur), ch, pitch, max(1, min(127, int(vel + self.rng.gauss(0, 3))))))

    def line(self, ch, t, notes, vel=80, legato=0.95, up=0, bar=0):
        for p, n in notes:
            if p is not None:
                strong = 6 if bar and abs((t % bar)) < 0.05 else 0
                self.put(ch, t, n * legato, p + up, vel + strong)
            t += n
        return t

    def under(self, ch, t, notes, chords, size, vel=60, up=0):
        """A second voice: the nearest chord note at least a third below the tune."""
        start = t
        for p, n in notes:
            if p is not None:
                pcs = chord(chords[min(len(chords) - 1, int((t - start + 0.01) / size))])[1]
                self.put(ch, t, n * 0.95, max(q for q in range(p - 12, p - 2) if q % 12 in pcs) + up, vel)
            t += n

    def pad(self, ch, t, chords, size, vel=48, mid=60):
        for c in chords:
            for pc in chord(c)[1][:3]:
                self.put(ch, t, size * 0.98, near(pc, mid), vel)
            t += size

    def bass(self, ch, t, chords, size, hits, vel=62, low=43, short=0.9):
        """hits: (place in quarters, length, 0 root or 1 fifth)"""
        for c in chords:
            r, pcs = chord(c)
            for at, n, fifth in hits:
                self.put(ch, t + at, n * short, near(pcs[2 if fifth else 0], low), vel)
            t += size

    def broken(self, ch, t, chords, size, step, vel=50, mid=60, shape=(0, 1, 2, 1)):
        for c in chords:
            ps = sorted(near(pc, mid) for pc in chord(c)[1][:3])
            for i in range(round(size / step)):
                self.put(ch, t + i * step, step * 1.6, ps[shape[i % len(shape)]], vel + (5 if i == 0 else 0))
            t += size

    def drum(self, t, bars, size, hits, vel=70):
        for b in range(bars):
            for at, what, v in hits:
                self.put(9, t + b * size + at, 0.1, what, vel * v)

    def write(self, name, length, loud):
        ev = []
        for t, d, ch, p, v in self.notes:
            ev += [(round(t * Q), 1, bytes([0x90 | ch, p, v])), (round((t + d) * Q), 0, bytes([0x80 | ch, p, 0]))]
        head = [(0, 0, b'\xff\x51\x03' + struct.pack('>I', int(6e7 / self.bpm))[1:])]
        for ch, (prog, pan, room, vol) in list(self.voices.items()) + [(9, (48, 64, 70, 100))]:
            head += [(0, 0, bytes([0xC0 | ch, prog])), (0, 0, bytes([0xB0 | ch, 10, pan])), (0, 0, bytes([0xB0 | ch, 91, room])), (0, 0, bytes([0xB0 | ch, 7, vol]))]
        track, now = b'', 0
        for t, _, data in head + sorted(ev, key=lambda e: e[:2]):
            d, now = t - now, t
            var = bytes([d & 127])
            while d > 127:
                d >>= 7
                var = bytes([(d & 127) | 128]) + var
            track += var + data
        track += b'\0\xff\x2f\0'
        mid, wav = f'/tmp/{name}.mid', f'/tmp/{name}.wav'
        with open(mid, 'wb') as f:
            f.write(b'MThd' + struct.pack('>IHHH', 6, 0, 1, Q) + b'MTrk' + struct.pack('>I', len(track)) + track)
        subprocess.run(['fluidsynth', '-ni', '-q', '-g', '0.7', '-r', '44100', '-o', 'synth.reverb.room-size=0.75', '-o', 'synth.reverb.level=0.7', '-F', wav, FONT, mid], check=True, stdout=subprocess.DEVNULL)
        seconds = length * 60 / self.bpm
        # The echo of the end sounds under the start, so the loop has no seam.
        with wave.open(wav) as f:
            sound = np.frombuffer(f.readframes(f.getnframes()), np.int16).reshape(-1, 2).astype(np.float32) / 32768
        cut = round(seconds * 44100)
        loop = np.zeros((cut, 2), np.float32)
        loop[:min(cut, len(sound))] = sound[:cut]
        tail = sound[cut:cut + 5 * 44100]
        loop[:len(tail)] += tail
        loop *= 10 ** (loud / 20) / np.sqrt((loop ** 2).mean())
        loop = np.tanh(loop * 1.05)
        # The first quarter second comes again at the end. view/music.gd loops from there.
        loop = np.concatenate([loop, loop[:11025]])
        with wave.open(wav, 'wb') as f:
            f.setparams((2, 2, 44100, len(loop), 'NONE', ''))
            f.writeframes((loop * 32000).astype(np.int16).tobytes())
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-ar', '32000', '-c:a', 'libmp3lame', '-q:a', '7', f'{OUT}/{name}.mp3'], check=True)
        print(name, round(seconds), 's', os.path.getsize(f'{OUT}/{name}.mp3') >> 10, 'KB')


def haydn():
    """Haydn's hymn for Emperor Francis, 1797, for strings."""
    s = Score(66)
    a = tune('G3A B2A2 c2B2 AFG2 e2d2 c2B2 A2BG d4', 0.5, 'F')
    b = tune('A2B2 AFD2 c2B2 AFD2 d2c2 B3B ^c3^c d4', 0.5, 'F')
    c = tune("g3f fed2 e3d dcB2 A3B/c/ decA G2B>A G4", 0.5, 'F')
    ca = 'G D G G Am G D G C G Am G D G D D'.split()
    cb = 'D G D D Am G D D G Am G E A A D D'.split()
    cc = 'G D7 G G C G G G D D7 D7 D7 G D7 G G'.split()
    v1, v2, va, ce = s.voice(VIOLIN, 48), s.voice(VIOLIN, 58, vol=86), s.voice(VIOLA, 74, vol=86), s.voice(CELLO, 84, vol=92)
    st, ho = s.voice(STRINGS, 64, 90, 62), s.voice(HORN, 40, 90, 60)
    t = 0
    for verse in range(3):
        for notes, ch in ((a, ca), (b, cb), (c, cc)):
            lead, up = ((v1, 0), (ce, -12), (v1, 12))[verse]
            n = sum(x[1] for x in notes)
            s.line(lead, t, notes, 70 + 6 * verse, up=up, bar=4)
            s.under((v2, v1, v2)[verse], t, notes, ch, 1, 50, up=(0, 0, 12)[verse])
            s.pad(va if verse != 1 else st, t, [ch[i] for i in range(0, len(ch), 2)], 2, 42, 57)
            if verse != 1:
                s.bass(ce, t, ch, 1, [(0, 1, 0)], 56, 45)
            else:
                s.broken(v2, t, ch, 1, 0.5, 38, 67, (0, 2))
            if verse == 2:
                s.pad(st, t, [ch[i] for i in range(0, len(ch), 2)], 2, 46, 64)
                s.pad(ho, t, [ch[i] for i in range(0, len(ch), 4)], 4, 40, 55)
            t += n
    s.write('haydn', t, -21)


def jig(name, bpm, strains, order, up, lead, marching):
    """A tune in six-eight time. bpm counts quarters. A bar holds three."""
    s = Score(bpm)
    voices = {'flute': s.voice(FLUTE, 50), 'oboe': s.voice(OBOE, 60, vol=78), 'violin': s.voice(VIOLIN, 72, vol=88)}
    second, hc, ba, st = s.voice(OBOE, 80, vol=60), s.voice(HARPSI, 70, vol=66), s.voice(BASSOON, 60, vol=84), s.voice(STRINGS, 64, 90, 56)
    t = 0.0
    for i, k in enumerate(order):
        notes, ch = strains[k]
        who = lead[i % len(lead)]
        pick = notes[0][1] if sum(n[1] for n in notes) % 3 else 0
        n = len(ch) * 1.5
        if who:
            s.line(voices[who], t, notes, 74, 0.88, up, 3)
            s.under(second, t, notes, ch, 1.5, 46, up)
        s.broken(hc, t, ch, 1.5, 0.5, 44, 62, (0, 1, 2))
        s.bass(ba, t, ch, 1.5, [(0, 1.2, 0)], 58, 45)
        if i % 4 >= 2 or who is None:
            s.pad(st, t, [ch[j] for j in range(0, len(ch), 2)], 3, 44, 60)
        if marching and i % 4 >= 2:
            s.drum(t, len(ch) // 2, 3, [(0, KICK, 0.7), (1.5, SNARE, 0.35), (2.5, SNARE, 0.25)], 62)
        t += n
    s.write(name, t, -21)


def malbrough():
    """Malbrough s'en va-t-en guerre, from a manuscript of 1801."""
    # Each strain begins with the bar. The pickup note sounds at the end of the bar before.
    a1 = tune('e2ee2d f3e>fe d2d d>cd e3c2c', 0.5)
    a2 = tune('e2ee2d f3e2g e2cd>cd c3c2z', 0.5)
    b = tune('g2ea2a g3g2g g2ea2a g3g2c', 0.5)
    ca1, ca2, cb = 'C C F C G G C C'.split(), 'C C F C C G C C'.split(), 'C F C C C F C C'.split()
    strains = {'a': (a1, ca1), 'A': (a2, ca2), 'b': (b, cb), 'r': (tune('z24', 0.5), 'Am Am F F C C G G7'.split())}
    jig('malbrough', 132, strains, 'aAbaAaAbaArraAbaA', 0, ['violin', 'violin', 'oboe', 'flute', 'flute'], True)


def lilliburlero():
    """Lilliburlero, the march of King William's men."""
    a = tune('GAG B2B ABA c3 B<dG c2B AGF G3', 0.5, 'F')
    b = tune('g2f g2d d>e=f e2d d>ef g>fe d>cB A2d', 0.5, 'F')
    c = tune('e>dc B>cd e>dc B2d B<dG c2B AGF G3', 0.5, 'F')
    ca, cb, cc = 'G G D C G C D G'.split(), 'G G G C G C G D'.split(), 'C G C G G C D G'.split()
    r = (tune('z24', 0.5), 'Em Em C C G G D D7'.split())
    jig('lilliburlero', 126, {'a': (a, ca), 'b': (b, cb), 'c': (c, cc), 'r': r}, 'aabcaabcrraabcbc', 0,
        ['flute', 'flute', 'oboe', 'oboe', 'violin', 'violin', 'violin', 'violin'], True)


def sanssouci():
    """The King's flute: our own piece, in the manner of a Berlin sonata of the 1750s."""
    s = Score(76)
    fl, hc, ce, st = s.voice(FLUTE, 54, 80), s.voice(HARPSI, 72, vol=74), s.voice(CELLO, 80, vol=84), s.voice(STRINGS, 64, 90, 50)
    a = tune("B2 e>f gf e2 ^d2 z B c2 A>c BA G2 F2 z2", 0.5, 'F')
    a2 = tune("B2 e>f gf e2 ^d2 z B cB AG FE ^D E3 z2", 0.5, 'F')
    b = tune("d2 g>a ba g2 f2 z d e2 c>e dc B2 A2 z2", 0.5, 'F')
    b2 = tune("g2 fe f2 e^d e2 dc B2 z B cA GF G2 F2 E4 z4", 0.5, 'F')
    ca, ca2 = 'Em Em Em Em B7 B7 Am Am Em Em B7 B7'.split(), 'Em Em Em Em B7 B7 Am B7 Em Em Em Em'.split()
    cb, cb2 = 'G G G G D D Am Am G G D D'.split(), 'Em Am B7 B7 Em G Em B7 Am Em B7 B7 Em Em Em Em'.split()
    t = 0.0
    for i, (notes, ch) in enumerate([(a, ca), (a2, ca2), (b, cb), (b2, cb2), (a, ca), (a2, ca2)] * 2):
        n = len(ch)
        s.line(fl, t, notes, 70, 0.93, up=0 if i < 6 or i in (6, 7) else 12 if i in (8, 9) else 0, bar=4)
        s.broken(hc, t, ch, 1, 0.5, 46, 62, (0, 2, 1, 2))
        s.bass(ce, t, ch, 1, [(0, 1, 0)], 54, 45)
        if i >= 6:
            s.pad(st, t, [ch[j] for j in range(0, n, 2)], 2, 42, 60)
        t += n
    s.write('sanssouci', t, -21)


def field():
    """For battle: drums, low strings and a distant fife. Our own piece."""
    s = Score(100)
    st, ce, fi, ho = s.voice(STRINGS, 60, 90, 84), s.voice(CELLO, 76, 70, 92), s.voice(FIFE, 40, 110, 58), s.voice(HORN, 86, 100, 66)
    call = tune("d>e f>d a2 a>g f>e d>e f2 d2 z16", 0.5)
    reply = tune("a>g f>a g>f e>g f>e d>^c d4 z16", 0.5)
    beat = [(0, KICK, 1), (1, SNARE, 0.55), (1.5, SNARE, 0.4), (2, KICK, 0.8), (3, SNARE, 0.6), (3.25, SNARE, 0.35), (3.5, SNARE, 0.4), (3.75, SNARE, 0.35)]
    far = [(0, TOM, 0.8), (1.5, TOM, 0.4), (2, TOM, 0.7)]
    walk = 'Dm Dm Bb Bb Gm Gm A7 A7'.split()
    lift = 'F F C C Gm Bb A A7'.split()
    t = 0.0
    for i, (ch, drums, top) in enumerate([(walk, far, None), (walk, beat, None), (walk, beat, call + reply), (lift, beat, None), (lift, beat, None), (walk, far, None), (walk, beat, call + reply), (lift, beat, call + reply)]):
        s.pad(st, t, ch, 4, 50 + 4 * (i % 4), 57)
        s.bass(ce, t, ch, 4, [(0, 1, 0), (1, 0.5, 0), (1.5, 0.5, 0), (2, 1, 1), (3, 1, 0)] if drums is beat else [(0, 4, 0)], 62, 40)
        s.drum(t, 8, 4, drums, 66)
        if top:
            s.line(fi, t, top if ch is walk else tune("f>g a>f c'2 c'>a g>f e>f g2 e2 z16", 0.5) + reply, 58, 0.85)
        if ch is lift:
            s.pad(ho, t, ch, 4, 48, 53)
        t += 32
    s.write('field', t, -22)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for f in sys.argv[1:] or ['haydn', 'malbrough', 'lilliburlero', 'sanssouci', 'field']:
        globals()[f]()
