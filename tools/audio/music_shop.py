"""Shop ("Pie Case"): lighter and a bit playful, same key family.

Medium swing at 105 BPM, 32 bars. Pizzicato strings carry a question, clarinet and glockenspiel
answer, the bass walks a little. Harmony leans on Gb (the IV) and Db mixolydian, with one chromatic
wink (A7 to Ab7sus) per eight bars. No long melody, so it can loop while the player reads prices.
"""
from instruments import *  # noqa: F401,F403
from music_table import bass_eq, brush_kit, growl, motor, stir_bed
from music_theme import _bass_mix, _piano_mix
from score import *  # noqa: F401,F403

SONG = Song(105, 32, swing=0.64, seed=17)

# four 8-bar phrases; chords per bar as (bass root, bass second, voicing)
G = {
    "Gb": ("Gb1", "Db2", "Bb3 Db4 F4 Ab4"), "Cb": ("Cb2", "Gb2", "Bb3 Db4 Eb4 F4"),
    "Db": ("Db2", "Ab1", "F3 Bb3 Eb4 Ab4"), "Db7": ("Db2", "F2", "Cb4 Eb4 F4 Bb4"),
    "Bbm": ("Bb1", "F2", "Ab3 C4 Db4 F4"), "Ebm": ("Eb2", "Bb1", "Gb3 Bb3 Db4 F4"),
    "Ab": ("Ab1", "Eb2", "Gb3 Bb3 Db4 F4"), "A7": ("A1", "E2", "G3 C#4 E4 F#4"),
    "Fm": ("F2", "C2", "Ab3 C4 Eb4 Ab4"), "Eb9": ("Eb2", "Bb1", "Ab3 Db4 F4 Bb4"),
}
FORM = ["Gb", "Gb", "Cb", "Cb", "Db", "Bbm", "Ebm", "Ab",
        "Gb", "Gb", "Cb", "Cb", "Db", "Db7", "Gb", "Ab",
        "Bbm", "Bbm", "Ebm", "Ebm", "Fm", "Bbm", "Eb9", "Ab",
        "Gb", "Gb", "Cb", "Cb", "Db", "Bbm", "Ebm", "Ab"]
CHROM = {8, 24}  # A7 on beats 1-2, Ab13sus on 3-4

ASK = [  # pizzicato question: bar offset, beat, note, velocity
    (0, 1, "Db4", .62), (0, 2, "F4", .52), (0, 2.5, "Ab4", .60), (0, 4, "Bb4", .56),
    (1, 1.5, "Ab4", .50), (1, 2.5, "F4", .52), (1, 4, "Eb4", .48),
    (2, 1, "Db4", .60), (2, 2, "F4", .52), (2, 2.5, "Bb4", .60), (2, 4, "Db5", .58),
    (3, 1.5, "Bb4", .52), (3, 3, "F4", .50),
]
ASK_B = [
    (0, 1, "F4", .60), (0, 1.5, "Eb4", .46), (0, 2.5, "Db4", .54), (0, 4, "F4", .54),
    (1, 2, "Ab4", .58), (1, 3.5, "F4", .50),
    (2, 1, "Gb4", .60), (2, 1.5, "F4", .46), (2, 2.5, "Eb4", .54), (2, 4, "Gb4", .54),
    (3, 2, "Bb4", .58), (3, 3.5, "Gb4", .48),
]
REPLY = [  # clarinet, staccato unless a length is given: bar, beat, note, length, velocity
    (5, 1.5, "Ab4", .4, .50), (5, 2, "Bb4", .4, .52), (5, 3, "Db5", 1.4, .58), (6, 1.5, "C5", .4, .50),
    (6, 2.5, "Ab4", 1.2, .52), (7, 3.5, "Bb4", .4, .46), (7, 4, "Db5", .4, .50), (7, 4.5, "F5", .4, .54),
    (13, 1.5, "Ab4", .4, .50), (13, 2, "Bb4", .4, .52), (13, 3, "Eb5", 1.4, .58), (14, 1.5, "Db5", .4, .50),
    (14, 2.5, "Cb5", 1.4, .54), (15, 2.5, "Bb4", .4, .48), (15, 3.5, "Ab4", .4, .46), (16, 1, "F4", 1.4, .50),
    (21, 2, "Eb5", .4, .52), (21, 2.5, "C5", .4, .48), (21, 3.5, "Ab4", 1.2, .52), (22, 3, "F4", .4, .46),
    (22, 3.5, "Ab4", .4, .48), (22, 4, "Db5", 1.6, .56), (23, 3, "Bb4", .4, .48), (23, 4, "Ab4", .4, .46),
    (29, 1.5, "Ab4", .4, .50), (29, 2, "Bb4", .4, .52), (29, 3, "Db5", 1.4, .58), (30, 1.5, "F5", .4, .54),
    (30, 2.5, "Eb5", 1.0, .54), (31, 2, "Db5", .4, .50), (31, 3, "Bb4", .4, .48), (32, 1, "Ab4", 1.6, .50),
]
GLOCK = [(4, 3.5, "F6", .30), (4, 4, "Db6", .28), (8, 2.5, "Ab5", .26), (8, 3, "Bb5", .28), (8, 3.5, "Db6", .30),
         (12, 3.5, "Bb5", .28), (12, 4, "F6", .30), (16, 3, "Eb6", .28), (16, 3.5, "Db6", .28),
         (20, 3, "Db6", .28), (20, 3.5, "Eb6", .28), (20, 4, "Gb6", .30), (24, 3.5, "Eb6", .26), (24, 4, "F6", .28),
         (28, 3.5, "F6", .30), (28, 4, "Db6", .28), (32, 3, "Eb6", .24), (32, 3.5, "F6", .26), (32, 4, "Ab6", .28)]
VIBC = [(b, bt, d) for b in range(1, 33) for bt, d in (((2, .7), (4.5, .6)) if b % 2 else ((2.5, .8),))]


def shop():
    s = SONG
    pz, lowpz, cl, gk, vb, pn, bd, bb = (s.buf() for _ in range(8))
    vn = s.player(strings("violin", "pizz"), pz, late=2, jitter=6, vjit=.08, pan=-.28, spread=.3, seed=1)
    va = s.player(strings("viola", "pizz"), pz, late=5, jitter=6, vjit=.08, pan=.05, seed=2)
    ce = s.player(strings("cello", "pizz"), lowpz, late=4, jitter=6, vjit=.08, pan=.25, seed=3)
    c1 = s.player(clarinet("stac"), cl, late=8, jitter=6, vjit=.06, pan=.22, seed=4)
    c2 = s.player(clarinet("sus"), cl, late=6, jitter=6, vjit=.06, pan=.22, seed=4)
    gl = s.player(glock("medium"), gk, late=4, jitter=5, pan=.4, seed=5)
    vi = s.player(vibes(), vb, late=7, jitter=5, pan=-.12, spread=.3, centre=66, seed=6, roll=5)
    pi = s.player(diner_piano(), pn, late=5, jitter=6, pan=.0, spread=.25, seed=7, roll=8)
    bf = s.player(bass("finger"), bd, late=3, jitter=5, seed=8)
    bp_ = s.player(bass("pluck"), bb, late=3, jitter=5, seed=8)

    def low(bar, beat, n, d, v):
        bf(bar, beat, n, d, v)
        bp_(bar, beat, n, d, v)

    for bar, name in enumerate(FORM, 1):
        root, second, voicing = G[name]
        nxt = n2m(G[FORM[bar % 32]][0])
        if bar in CHROM:
            low(bar, 1, "A1", 1.7, .72)
            low(bar, 3, "Ab1", 1.5, .70)
            vi(bar, 1.5, G["A7"][2], 1.2, .50)
            vi(bar, 3, G["Ab"][2], 1.6, .52)
            continue
        low(bar, 1, root, 1.6, .76)
        low(bar, 3, second, .95, .62)
        if bar % 2 == 0:  # step into the next root from a half or whole step away, on the scale
            cand = [nxt - 1, nxt + 1, nxt + 2, nxt - 2]
            good = [c for c in cand if c % 12 in (0, 1, 3, 5, 6, 8, 10, 11) and c >= 30]
            low(bar, 4, good[0], .85, .62)
        elif bar % 4 == 1:
            low(bar, 4.5, second, .4, .44)
        for b, bt, d in VIBC:
            if b == bar:
                vi(bar, bt, voicing, d, .46 if bt < 3 else .38, rel=.09)
        if bar % 4 in (1, 3):
            pi(bar, 1, notes(voicing)[:3], 3.6, .34)
        for bt, v in ((2, .42), (4, .40)):
            ce(bar, bt, [m - 12 for m in notes(voicing)[1:3]], .5, v)
    for start in (1, 9, 25):
        for off, beat, n, v in ASK:
            vn(start + off, beat, n, .5, v)
            va(start + off, beat, n2m(n) - 12, .5, v - .12)
    for off, beat, n, v in ASK_B:
        vn(17 + off, beat, n, .5, v)
        va(17 + off, beat, n2m(n) - 12, .5, v - .12)
    for bar, beat, n, d, v in REPLY:
        (c1 if d < .5 else c2)(bar, beat, n, d, v)
    for bar, beat, n, v in GLOCK:
        gl(bar, beat, n, .8, v, rel=.5)

    st = stir_bed(s, lambda b: [(2, .52), (4, .55)], seed=71, lo=.16)
    kt = brush_kit(s, seed=72, density=1.15, fills=(8, 16, 24, 32), bars_ride=range(17, 25))
    # finger snaps on 2 and 4 in the outer sections
    rng = np.random.default_rng(73)
    snaps = [trim(load(f, True), -34, .001, -50) for f in sorted(glob.glob(SRC + "/body/Samples/body/snap_[lr]_rr*.wav"))]
    sn = s.buf()
    for bar in list(range(1, 17)) + list(range(25, 33)):
        for beat in (2, 4):
            y = snaps[rng.integers(len(snaps))]
            y = lp(y / np.abs(y).max(), 6500)
            add_wrap(sn, stereo(y, .25 if beat == 2 else .32), int(s.pos(bar, beat) + rng.normal(0, .004) * SR),
                     1 + rng.normal(0, .12))
    dr = st * db(-20 - lufs(st)) + kt * db(-20 - lufs(kt))
    dr = periodic(lambda q: lowshelf(lp(hp(q, 50), 11000), 260, -3), dr)

    pz = periodic(lambda q: peq(hp(q, 140), 1800, 2.5, .7), pz)
    parts = [(space(width(pz, .4, .9), room=.20, plate=.12), -23.5),
             (space(width(lowpz, .3, .7), room=.18, plate=.08), -30.0),
             (space(periodic(lambda q: lp(hp(q, 130), 6000), width(cl, .3, .6)), room=.18, plate=.14), -26.0),
             (space(gk, room=.10, plate=.30, rt=2.2), -33.5),
             (space(motor(vb, s.n, 4.2, .35), room=.12, plate=.14), -26.5),
             (space(_piano_mix(pn), room=.14, plate=.12), -30.0),
             (space(_bass_mix(bd, bb), room=.10, plate=.03), -25.5),
             (space(dr, room=.18, plate=.03), -30.0),
             (space(sn, room=.30, plate=.06), -34.5)]
    y = sum(p * db(g - lufs(p)) for p, g in parts)
    return finish(y, -20.0, wow=3.0, top=13000)


def render(only=None):
    return {"shop": shop()}
