"""The table piece: five synchronized stems, 32 bars at 84 BPM in Db major.

Idea: the five crack notes (Eb F Ab Bb Db, the Db major pentatonic) never change; the
harmony moves underneath them. Every chord here comes from the 4-, 5- and 6-flat scales,
which all contain those five notes, so a cookie can be cracked at any moment and still land
on the harmony. The one exception is F7#5#9 (bars 8 and 16, two beats each), where Bb is
a passing 11th.

Form: A (home, then the bVII-lydian "floor shift"), A', B (away: v minor, IV lydian),
A'' (long dominant pedal, back home). Bar 32 is V13sus, which resolves across the loop point.
"""
from instruments import *  # noqa: F401,F403
from score import *  # noqa: F401,F403

SONG = Song(84, 32, swing=0.63, seed=3)

#      bar: (LH root, LH second note, RH voicing)
CHORDS = {
    1: ("Db2", "Ab2", "C4 Eb4 F4 Ab4"),      # Dbmaj9
    2: ("Db2", "Ab2", None),
    3: ("Cb2", "Gb2", "Bb3 Eb4 F4 Ab4"),     # Cbmaj7#11: same hand, the floor moves
    4: ("Cb2", "Gb2", "Gb3 Bb3 Db4 F4"),
    5: ("Bb1", "F2", "Ab3 Db4 Eb4 F4"),      # Bbm11
    6: ("Eb2", "Bb2", "Gb3 Db4 F4 Ab4"),     # Ebm11
    7: ("Ab1", "Gb2", "Gb3 Bb3 Db4 F4"),     # Ab13sus
    8: ("Db2", None, "F3 Bb3 Eb4 Ab4"),      # Db6/9 | F7#5#9
    9: ("Gb2", "Db3", "Bb3 F4 Ab4 Db5"),     # Gbmaj9
    10: ("Cb2", "Gb2", "Bb3 Eb4 F4 Db5"),    # Cbmaj9#11
    11: ("F2", "Db3", "Ab3 Eb4 F4 C5"),      # Dbmaj9/F
    12: ("Bb1", "F2", "Ab3 Db4 F4 C5"),      # Bbm9
    13: ("Eb2", "Bb2", "Gb3 Db4 F4 Bb4"),    # Ebm11
    14: ("Ab1", "Eb2", "Gb3 Db4 Eb4 Bb4"),   # Ab13sus
    15: ("Db2", "Ab2", "F3 Bb3 Eb4 Ab4 Db5"),  # Db6/9: the five notes stacked in fourths
    16: ("Db2", None, None),                 # | F7#5#9
    17: ("Bb1", "F2", "Ab3 C4 Db4 F4"),      # Bbm9
    18: ("Ab1", "Eb2", "Ab3 C4 Eb4 F4"),     # Bbm11/Ab
    19: ("Gb1", "Db2", "Bb3 C4 F4 Ab4"),     # Gbmaj9#11
    20: ("Gb2", "Db3", "Bb3 C4 F4 Bb4"),
    21: ("Ab1", "Eb2", "Cb4 Db4 Gb4 Bb4"),   # Abm11
    22: ("Db2", "Ab2", "Cb4 Eb4 Gb4 Bb4"),   # Db13sus
    23: ("Gb2", "Db3", "Bb3 Db4 F4 Ab4"),    # Gbmaj9
    24: ("Cb2", "Gb2", "Bb3 Db4 Eb4 F4"),    # Cbmaj9#11
    25: ("Ab1", "Ab2", "C4 Eb4 F4 Ab4"),     # Dbmaj9/Ab
    26: ("Ab1", "Eb2", "C4 F4 Ab4"),
    27: ("Eb2", "Bb2", "Db4 F4 Ab4 C5"),     # Eb9sus
    28: ("Cb2", "Gb2", "Db4 Eb4 F4 Bb4"),    # Cbmaj9#11
    29: ("Bb1", "F2", "Db4 Eb4 F4 Ab4"),     # Bbm11
    30: ("Eb2", "Bb2", "Db4 F4 Gb4 Bb4"),    # Ebm11
    31: ("Ab1", "Gb2", "Db4 F4 Gb4 Bb4"),    # Ab13sus
    32: ("Ab1", "Eb2", "Gb3 Bb3 Db4 F4"),
}

# Right-hand placement per bar: [(beat, length in beats, velocity)], None = whole voicing held
COMP = {
    1: [(2.5, 5.4, .50)], 3: [(2.0, 4.8, .48)], 4: [(2.5, 2.4, .42)], 5: [(2.5, 2.4, .48)],
    6: [(1.5, 3.4, .47)], 7: [(2.0, 2.9, .46)], 8: [(1.0, 2.0, .42)],
    9: [(2.5, 2.4, .49)], 10: [(1.5, 3.4, .44)], 11: [(2.5, 2.4, .47)], 12: [(1.5, 3.4, .44)],
    13: [(2.0, 2.9, .47)], 14: [(1.5, 1.5, .42)], 15: [(1.0, 5.6, .47)],
    17: [(2.0, 1.3, .46), (3.5, 1.4, .37)], 18: [(2.0, 1.3, .43), (3.5, 1.4, .35)],
    19: [(2.0, 1.3, .46), (3.5, 1.4, .38)], 20: [(2.0, 2.9, .42)],
    21: [(2.0, 1.3, .48), (3.5, 1.4, .38)], 22: [(2.0, 1.9, .45)],
    23: [(1.5, 3.4, .48)], 24: [(2.5, 2.4, .42)],
    25: [(2.5, 5.4, .50)], 27: [(2.0, 2.9, .48)], 28: [(1.5, 3.4, .46)], 29: [(2.5, 2.4, .48)],
    30: [(1.5, 3.4, .46)], 31: [(2.0, 2.9, .44)], 32: [(1.5, 3.3, .40)],
}

# Small answers in the right hand: (bar, beat, note, length, velocity)
FILLS = [
    (2, 2.5, "Eb5", 1.0, .40), (2, 3.5, "Db5", 1.0, .37), (2, 4.5, "Ab4", 1.4, .33),
    (6, 3.0, "Bb4", .5, .36), (6, 3.5, "Ab4", .5, .33), (6, 4.0, "F4", 1.0, .33),
    (7, 3.5, "Eb5", .5, .38), (7, 4.0, "Db5", .5, .37), (7, 4.5, "Bb4", .6, .34),
    (8, 1.0, "Ab4", 2.0, .30),
    (10, 3.0, "Eb5", .67, .39), (10, 3.67, "Db5", .67, .36), (10, 4.33, "Bb4", 1.2, .33),
    (12, 3.5, "Ab4", .5, .33), (12, 4.0, "Bb4", 1.0, .35),
    # the title's five-note figure, half hidden, arriving on Db at bar 15
    (14, 3.0, "Eb4", .5, .33), (14, 3.5, "F4", .5, .35), (14, 4.0, "Ab4", .5, .37),
    (14, 4.5, "Bb4", .5, .40),
    (20, 3.0, "Db5", .5, .38), (20, 3.5, "C5", .5, .36), (20, 4.0, "Ab4", .5, .34),
    (20, 4.5, "F4", .6, .31),
    (22, 3.5, "Db5", .5, .35), (22, 4.0, "Bb4", 1.0, .33),
    (26, 2.5, "Eb5", 1.5, .42), (26, 4.0, "C5", 1.0, .36),
    (28, 3.5, "Db5", .5, .35), (28, 4.0, "Eb5", 1.4, .37),
    (30, 3.0, "Db5", .67, .37), (30, 3.67, "Bb4", .67, .35), (30, 4.33, "Ab4", .8, .32),
    (32, 3.5, "Eb4", .5, .30), (32, 4.0, "F4", .5, .31), (32, 4.5, "Ab4", .7, .33),
]


def keys():
    s, dry, ep = SONG, SONG.buf(), SONG.buf()
    lh = s.player(diner_piano(), dry, late=3, jitter=5, pan=-.10, spread=.25, seed=1, gain=0.5)
    rh = s.player(diner_piano(), dry, late=9, jitter=6, pan=.08, spread=.30, seed=2, roll=13)
    tn = s.player(tine, ep, late=11, jitter=5, pan=0, spread=.35, seed=3, roll=13)
    for bar, (root, fifth, voicing) in CHORDS.items():
        half = bar in (8, 16)
        busy = 17 <= bar <= 22
        lh(bar, 1, root, 1.95 if half else 3.95, .50 if bar % 8 == 1 else .46, rel=.14)
        if fifth:  # out of the way before the bass walks up to the next root on beat 4
            lh(bar, 2.5 if busy else 2, fifth, 1.4 if busy else 1.9, .36)
        for beat, dur, vel in COMP.get(bar, []):
            slow_roll = 34 if bar in (1, 15, 25) else 22 if bar in (8, 9, 27) else 12
            rh(bar, beat, voicing, dur, vel, roll_ms=slow_roll)
            tn(bar, beat, voicing, dur, vel * .9, roll_ms=slow_roll)
    for bar, target in ((8, "A3 Eb4 Ab4 Db5"), (16, "A3 Db4 Eb4 Ab4")):
        lh(bar, 3, "F2", 1.95, .44, rel=.14)
        rh(bar, 3, target, 1.9, .43, roll_ms=20)
        tn(bar, 3, target, 1.9, .38, roll_ms=20)
    for bar, beat, note, dur, vel in FILLS:
        rh(bar, beat, note, dur + .15, vel + .03)
        tn(bar, beat, note, dur + .15, vel * .8)
    # tine layer: slow autopan, whole cycles per loop
    t = np.arange(s.n) / s.n
    lfo = np.sin(2 * np.pi * round(3.1 * s.n / SR) * t)
    ep *= np.stack([1 + .22 * lfo, 1 - .22 * lfo], 1)
    dry = width(periodic(lambda v: highshelf(peq(peq(lowshelf(v, 140, -4), 280, -3.0, .9),
                                                 1500, 4.5, .6), 3000, 6.0), dry), .20, .55)
    dry = periodic(lambda v: compress(v * db(-20 - lufs(dry)), -24, 2.2, .025, .30), dry)
    ep = periodic(lambda v: highshelf(peq(v, 900, 2.5, .7), 2500, 4.0), ep)
    x = dry * db(-20 - lufs(dry)) + ep * db(-25.0 - lufs(ep))
    return space(x, room=.16, plate=.13, rt=2.0)


# (bar, beat, note, length in beats, velocity)
BASS = [
    (1, 1, "Db2", 2.3, .80), (1, 3, "Ab1", 1.8, .64),
    (2, 1, "Db2", 2.3, .74), (2, 3, "F2", 1.4, .62), (2, 4.67, "Db2", .3, .40),
    (3, 1, "Cb2", 2.3, .80), (3, 3, "Gb1", 1.8, .62),
    (4, 1, "Cb2", 1.9, .72), (4, 3, "Eb2", .9, .60), (4, 4, "Gb2", .6, .58), (4, 4.67, "Cb2", .3, .42),
    (5, 1, "Bb1", 2.3, .80), (5, 3, "F2", 1.8, .62),
    (6, 1, "Eb2", 2.3, .76), (6, 3, "Bb1", .9, .60), (6, 4, "A1", .9, .60),
    (7, 1, "Ab1", 2.3, .80), (7, 3, "Eb2", 1.8, .62),
    (8, 1, "Db2", 1.9, .72), (8, 3, "F1", 1.7, .68),
    (9, 1, "Gb1", 2.3, .82), (9, 3, "Db2", 1.8, .62),
    (10, 1, "Cb2", 2.3, .76), (10, 3, "Eb2", .9, .60), (10, 4, "Gb2", .9, .62),
    (11, 1, "F2", 2.3, .76), (11, 3, "Db2", .9, .62), (11, 4, "C2", .9, .62),
    (12, 1, "Bb1", 2.3, .78), (12, 3, "F2", .9, .60), (12, 4, "Db2", .9, .60),
    (13, 1, "Eb2", 2.3, .78), (13, 3, "Bb1", 1.8, .62),
    (14, 1, "Ab1", 2.3, .78), (14, 3, "Eb2", 1.5, .62), (14, 4.67, "C2", .3, .44),
    (15, 1, "Db2", 2.8, .82), (15, 3.67, "Ab1", 1.2, .56),
    (16, 1, "Db2", 1.8, .70), (16, 3, "F2", .9, .64), (16, 4, "A1", .9, .66),
    (17, 1, "Bb1", 1.9, .80), (17, 3, "Db2", .9, .62), (17, 4, "F2", .9, .64),
    (18, 1, "Ab2", 1.8, .74), (18, 3, "Eb2", .9, .60), (18, 4, "Ab1", .9, .62),
    (19, 1, "Gb1", 1.9, .82), (19, 3, "Db2", .9, .62), (19, 4, "F2", .9, .62),
    (20, 1, "Gb2", 1.8, .74), (20, 3, "Db2", .9, .60), (20, 4, "Bb1", .9, .62),
    (21, 1, "Ab1", 1.9, .80), (21, 3, "Eb2", .9, .62), (21, 4, "D2", .9, .62),
    (22, 1, "Db2", 1.9, .78), (22, 3, "Ab2", .9, .62), (22, 4, "F2", .9, .62),
    (23, 1, "Gb2", 1.9, .78), (23, 3, "Db2", .9, .62), (23, 4, "C2", .9, .62),
    (24, 1, "Cb2", 2.3, .76), (24, 3, "Gb2", .9, .60), (24, 4, "A1", .9, .62),
    (25, 1, "Ab1", 2.9, .82), (25, 4, "Ab1", .7, .46),
    (26, 1, "Ab1", 2.3, .74), (26, 3, "Ab2", .9, .56), (26, 4, "Db2", .9, .58),
    (27, 1, "Eb2", 2.3, .78), (27, 3, "Bb1", .9, .60), (27, 4, "C2", .9, .60),
    (28, 1, "Cb2", 2.3, .78), (28, 3, "Gb1", 1.8, .62),
    (29, 1, "Bb1", 2.3, .80), (29, 3, "F2", .9, .60), (29, 4, "D2", .9, .60),
    (30, 1, "Eb2", 2.3, .76), (30, 3, "Bb1", .9, .60), (30, 4, "A1", .9, .60),
    (31, 1, "Ab1", 2.3, .80), (31, 3, "Eb2", 1.8, .62),
    (32, 1, "Ab1", 1.9, .72), (32, 3, "Eb2", .9, .60), (32, 4, "Ab1", .6, .50), (32, 4.67, "C2", .3, .46),
]


def bass_eq(v):
    """Keep the wood, trim the sub, lift 250-900 Hz so the line survives a phone speaker."""
    v = lowshelf(hp(v, 40, 2), 90, -5.0)
    return peq(peq(v, 420, 5.0, .7), 1100, 6.0, .7)


def growl(v):
    """Even and odd harmonics of the low notes, 230-1400 Hz only: the part a phone can play."""
    u = lp(hp(v, 70), 320)
    u = sat(u * db(-8 - todb(np.sqrt(np.mean(u ** 2)))), 3.0, .35)
    return lp(hp(u, 230, 4), 1400, 2)


def bass_stem():
    s, dry, body = SONG, SONG.buf(), SONG.buf()
    f = s.player(bass("finger"), dry, late=6, jitter=5, vjit=.05, seed=5)
    p = s.player(bass("pluck"), body, late=6, jitter=5, vjit=.05, seed=5)
    for bar, beat, note, dur, vel in BASS:
        f(bar, beat, note, dur, vel)
        p(bar, beat, note, dur, vel)
    x = dry * db(-20 - lufs(dry)) + body * db(-23.5 - lufs(body))
    x = np.stack([mono(x)] * 2, 1)
    x = periodic(bass_eq, x)
    x = periodic(lambda v: compress(v * db(-18 - lufs(x)), -20, 2.5, .012, .18), x)
    g = periodic(growl, x)
    x = x + g * db(lufs(x) - 7.0 - lufs(g))
    return space(x, room=.10, plate=.03)


# Vibraphone: long tones in the gaps the piano leaves. (bar, beat, notes, length, velocity)
VIBES = [
    (1, 3.5, "Ab4 Eb5", 4.2, .42),
    (4, 1.5, "F5", 1.5, .46), (4, 3, "Eb5", 1.0, .42), (4, 4, "Bb4", 2.6, .40),
    (5, 3.5, "Db5 F5", 3.4, .38),
    (8, 1.5, "Bb4 Eb5", 1.4, .36), (8, 3.5, "Ab4 Db5", 1.3, .36),
    (9, 1.5, "F5", 2.4, .45), (9, 4, "Db5", 2.8, .40),
    (11, 1.5, "C5 Eb5", 3.2, .38),
    (13, 1.5, "Db5", 1.0, .40), (13, 2.5, "F5", 1.0, .43), (13, 3.5, "Ab5", 3.0, .46),
    (15, 3.0, "Ab4 F5", 4.8, .38),
    (17, 3, "Eb5 F5", 1.9, .36), (18, 3, "C5 F5", 1.9, .36), (19, 3, "C5 F5", 1.9, .37),
    (19, 4.5, "Ab5", 3.0, .38),
    (21, 3, "Db5 Gb5", 1.9, .38), (22, 1.5, "Bb4 Eb5", 2.2, .36),
    (23, 3, "Ab4 F5", 2.9, .40), (24, 3.5, "Eb5", 1.4, .38),
    (25, 1.5, "Eb5", 1.0, .42), (25, 2.5, "F5", 1.0, .44), (25, 3.5, "Ab5", 4.0, .47),
    (27, 3.5, "Bb4 F5", 3.0, .38),
    (29, 1.5, "F5", 1.5, .44), (29, 3, "Eb5", 1.5, .41), (29, 4.5, "Ab4", 2.2, .38),
    (31, 3.5, "F4 Db5", 2.8, .37), (32, 3, "Bb4", 1.9, .36),
]


def motor(x, n_loop, hz=3.3, depth=.42):
    """Vibraphone motor: all fans on one shaft, a slow tremolo with a little stereo turn."""
    k = round(hz * n_loop / SR)
    ph = 2 * np.pi * k * np.arange(len(x)) / n_loop
    m = np.stack([.5 + .5 * np.sin(ph), .5 + .5 * np.sin(ph + .55)], 1)
    return x * (1 - depth * m)


def vibes_stem():
    s, dry, hard = SONG, SONG.buf(), SONG.buf()
    v = s.player(vibes(), dry, late=12, jitter=7, pan=.18, spread=.35, centre=74, seed=7, roll=16)
    g = s.player(glock("soft"), hard, late=12, jitter=7, pan=.18, spread=.35, centre=74, seed=7, roll=16)
    for bar, beat, spec, dur, vel in VIBES:
        v(bar, beat, spec, dur, vel + .12, rel=.22)
        g(bar, beat, [m + 12 for m in notes(spec)], dur, vel, rel=.2)
    x = dry * db(-20 - lufs(dry)) + periodic(lambda q: lp(q, 5000), hard) * db(-36 - lufs(hard))
    return space(motor(x, s.n), room=.12, plate=.26, rt=2.4)


# ------------------------------------------------------------------------ brushes
SW = SRC + "/swirly/Samples"


def _hits(folder, rx, n_rr=4):
    """{velocity layer: [mono samples]} from Swirly Drums (CC0)."""
    out = {}
    for f in sorted(glob.glob("%s/%s/*.wav" % (SW, folder))):
        m = re.search(rx, os.path.basename(f))
        if m:
            out.setdefault(int(m[1]), []).append(load(f, True))
    return out


@functools.lru_cache(maxsize=None)
def kit():
    return {
        "tap": _hits("snare_main", r"hit_vl(\d+)_rr\d_top"),
        "foot": _hits("hat_foot", r"foot_vl(\d+)_rr"),
        "kick": _hits("cajon_kick", r"kick_vl(\d+)_rr\d_front"),
        "ride": _hits("ride", r"ride_vl(\d+)_rr"),
        "dig": _hits("snare_dig", r"dig_vl(\d+)_rr\d_top"),
    }


def stir_bed(song, accents, seed=21, lo=.26):
    """Brush stirs: real stir recordings shaped by a per-beat swell. accents: beat -> height."""
    rng = np.random.default_rng(seed)
    n = song.n
    e = np.full(n, lo)
    b = song.spb
    for bar in range(song.bars):
        for beat, h in accents(bar + 1):
            c = int(song.pos(bar + 1, beat) + rng.normal(0, .012) * SR)
            w = int(b * .98)
            k = np.arange(-w, w)
            shape = np.where(k < 0, (1 + np.cos(np.pi * k / w)) / 2, ((1 + np.cos(np.pi * k / w)) / 2) ** 1.6)
            np.add.at(e, (c + k) % n, shape * h * (1 + rng.normal(0, .08)))
    chans = []
    for ch, layer in enumerate((2, 3)):
        parts = [load(f, True) for f in sorted(glob.glob(SW + "/snare_stir/stir_dl%d_rr*.wav" % layer))]
        x, at, i, xf = np.zeros(n), 0, 0, secs(.6)
        while at < n:
            y = parts[i % len(parts)]
            y = y[secs(.2 * ch):] / np.sqrt(np.mean(y ** 2))
            ramp = np.sin(np.linspace(0, np.pi / 2, xf))
            y = y.copy()
            y[:xf] *= ramp
            y[-xf:] *= ramp[::-1]
            add_wrap(x, y[:n], at)
            at += len(y) - xf
            i += 1
        chans.append(x)
    a, c = chans
    dark = periodic(lambda v: lp(v, 2600, 1), a + c)
    bright = periodic(lambda v: hp(v, 1800, 1), c)
    k = np.clip(e, 0, 1.3)
    y = dark * k * .8 + bright * k ** 2 * .7
    d = secs(.011)
    return np.stack([y + .35 * np.roll(a * k, d), y + .35 * np.roll(c * k, d)], 1)


def brush_kit(song, bars_ride=(), fills=(), density=1.0, seed=31, kick_on=(1, 3)):
    """Right-hand brush pattern, hat foot on 2 and 4, feathered kick."""
    rng = np.random.default_rng(seed)
    out = song.buf()
    k = kit()

    def hit(name, layer, bar, beat, g, pan, late=0.0, semis=0.0, cut=None):
        L = k[name][layer]
        y = L[rng.integers(len(L))]
        y = y / (np.abs(y).max() + 1e-9)
        if name in ("tap", "dig"):  # brush wires, not the drum shell
            y = highshelf(lowshelf(hp(y, 150), 420, -7), 2500, 7)
        if semis:
            y = shift(y, semis)
        if cut:
            y = lp(y, cut)
        at = song.pos(bar, beat) + (late + rng.normal(0, 4.5)) / 1000 * SR
        add_wrap(out, stereo(y, pan), int(at), g * (1 + rng.normal(0, .10)))

    for bar in range(1, song.bars + 1):
        ride = bar in bars_ride
        for beat, g in ((1, .50), (2, .62), (2.5, .30), (3, .46), (4, .64), (4.5, .32)):
            if beat in (2.5, 4.5) and rng.random() > .78 * density:
                continue
            if ride:
                hit("ride", int(rng.integers(3, 6)), bar, beat, g * .50, .30, late=4)
            else:
                hit("tap", int(rng.integers(3, 6)) + (2 if beat in (2, 4) else 0), bar, beat,
                    g * .50, .10, late=5)
        for beat in (2, 4):
            hit("foot", int(rng.integers(2, 5)), bar, beat, .34, -.22, late=2)
        for beat in kick_on:
            hit("kick", int(rng.integers(1, 4)), bar, beat, .30 if beat == 1 else .20, 0,
                late=3, cut=900)
        if bar in fills:
            for beat, g in ((3.67, .34), (4, .46), (4.33, .40), (4.67, .52)):
                hit("tap", int(rng.integers(5, 8)), bar, beat, g * .62, -.08, late=3)
            hit("dig", 4, bar, 4.67, .20, -.1)
    return out


def drums():
    s = SONG

    def accents(bar):
        if 17 <= bar <= 24:
            return [(1, .22), (2, .42), (3, .20), (4, .44)]
        return [(1, .30), (2, .62), (3, .26), (4, .64)]
    st = stir_bed(s, accents)
    kt = brush_kit(s, bars_ride=range(17, 25), fills=(8, 16, 24, 32))
    x = st * db(-20 - lufs(st)) + kt * db(-20.5 - lufs(kt))
    x = periodic(lambda v: peq(lowshelf(lp(hp(v, 45), 11000), 260, -3.0), 3500, 2.0, .6), x)
    return space(x, room=.20, plate=.04)


# ------------------------------------------------------------------------ tension
def tension():
    """Faded in for the last cookie and on cursed days: a dominant (Ab) pedal in bowed bass
    and tremolo strings, a clock-like tick, and two wine glasses a few cents apart."""
    s = SONG
    low, trem, high, tick = s.buf(), s.buf(), s.buf(), s.buf()
    cb = s.player(strings("bass", "sus"), low, jitter=15, vjit=.04, seed=41)
    ce = s.player(strings("cello", "trem"), trem, jitter=15, vjit=.05, pan=.25, seed=42)
    vi = s.player(strings("viola", "trem"), trem, jitter=15, vjit=.05, pan=-.25, seed=43)
    vn = s.player(strings("violin", "trem"), trem, jitter=15, vjit=.05, pan=-.1, spread=.2, seed=44)
    gl = s.player(glass_bow(), high, jitter=20, vjit=.05, pan=.35, seed=45)
    gr = s.player(glass_bow(), high, jitter=20, vjit=.05, pan=-.35, seed=46)
    top = ["Eb4 Ab4", "Eb4 Bb4", "Db4 Ab4", "Eb4 Ab4", "F4 Ab4", "Eb4 Bb4", "Db4 F4", "Eb4 Ab4",
           "Db4 F4", "Eb4 F4", "Db4 Bb4", "Eb4 F4", "Eb4 Ab4", "F4 Ab4", "Eb4 Bb4", "F4 Bb4"]
    for i in range(16):
        bar = 1 + 2 * i
        swell = .50 + .16 * np.sin(np.pi * (i % 4 + .5) / 4)
        cb(bar, 1, "Ab1", 7.6, swell + .10, rel=.5)
        cb(bar, 1, "Ab2", 7.6, swell - .12, rel=.5)
        ce(bar, 1, "Ab2" if i % 4 < 2 else "Ab3", 7.7, swell, rel=.5)
        a, b = notes(top[i])
        vi(bar, 1, a, 7.7, swell, rel=.5)
        vn(bar, 1, b, 7.7, swell - .05, rel=.5)
        if i % 2 == 0:
            gl(bar, 2, n2m("Eb5") + .07, 12.5, .5, rel=1.4)
            gr(bar, 2, n2m("Eb5") - .07, 12.5, .5, rel=1.4)
        else:
            gl(bar, 3, n2m("Bb5") + .06, 6.0, .36, rel=1.4)
    rng = np.random.default_rng(47)
    wood = [load(VCSL + "/Struck Idiophones/Woodblock/wood_click_pp_rr%d.wav" % i, True) for i in (1, 2, 3)]
    wood = [trim(w / np.abs(w).max(), -30, .001, -46) for w in wood]
    for bar in range(1, 33):
        for beat, g, semi in ((1, .9, -5), (2, .55, -8), (3, .8, -5), (4, .55, -8), (4.67, .22, -5)):
            y = shift(wood[rng.integers(3)], semi + rng.normal(0, .08))
            at = s.pos(bar, beat) + rng.normal(0, .0025) * SR
            add_wrap(tick, stereo(fade(y, 0, .02), .15), int(at), g * (1 + rng.normal(0, .08)))
    trem = periodic(lambda v: lp(hp(v, 160), 4200), trem)
    low = periodic(lambda v: peq(hp(v, 45), 500, 3, .7), low)
    x = (low * db(-22 - lufs(low)) + trem * db(-21 - lufs(trem)) + high * db(-29 - lufs(high))
         + periodic(lambda v: peq(v, 900, 4, .8), tick) * db(-29 - lufs(tick)))
    return space(x, room=.14, plate=.22, rt=2.6)


STEMS = {  # name: (function, loudness of the stem in the full mix)
    "table_keys": (keys, -22.6),
    "table_bass": (bass_stem, -25.6),
    "table_drums": (drums, -30.0),
    "table_vibes": (vibes_stem, -28.6),
    "table_tension": (tension, -28.5),
}


def render(only=None):
    out = {}
    for name, (fn, target) in STEMS.items():
        if only and name not in only:
            continue
        out[name] = finish(fn(), target, wow=3.5, drive=.8 if "drums" in name else 1.0)
    return out
