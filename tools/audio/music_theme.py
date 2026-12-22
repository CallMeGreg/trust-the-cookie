"""Title ("Open All Night") and dawn ("First Clear Morning"): one tune, two harmonizations.

The tune sets the game's own instruction, "Crack one. Box one. Leave the rest.":
two rising pairs, then an arrival and a sigh. Its first five notes are the crack ladder
(Eb F Ab Bb Db). In the title the fifth note lands on Db while the floor drops to Cb lydian,
the sigh is a blue Cb, and the loop ends on four rising notes with the fifth missing.
In dawn the Cb becomes C natural (a 4-3 suspension that resolves) and the ladder finally
climbs all the way to Db over Db major.
"""
from instruments import *  # noqa: F401,F403
from music_table import bass_eq, brush_kit, growl, motor, stir_bed
from score import *  # noqa: F401,F403

TITLE = Song(72, 24, swing=0.60, seed=8)
DAWN = Song(75, 18, swing=0.56, seed=12)


def _bass_mix(dry, body):
    x = dry * db(-20 - lufs(dry)) + body * db(-24 - lufs(body))
    x = periodic(bass_eq, np.stack([mono(x)] * 2, 1))
    x = periodic(lambda v: compress(v * db(-18 - lufs(x)), -20, 2.5, .012, .18), x)
    g = periodic(growl, x)
    return x + g * db(lufs(x) - 7.5 - lufs(g))


def _piano_mix(x):
    x = periodic(lambda v: highshelf(peq(peq(lowshelf(v, 140, -4), 280, -3, .9), 1500, 5, .6),
                                     3000, 8.0), x)
    x = width(x, .20, .55)
    return periodic(lambda v: compress(v * db(-20 - lufs(x)), -23, 2.0, .025, .30), x)


# ------------------------------------------------------------------------------- title
#     bar: [(beat, bass note, bass length, voicing, voicing length)]
T_CH = {
    1: [(1, "Bb1", 3.6, "F3 Ab3 C4", 3.4)], 2: [(1, "Gb1", 3.6, "Bb3 Db4 F4", 3.4)],
    3: [(1, "Cb2", 3.8, "Bb3 Eb4 F4", 3.6)], 4: [(1, "F2", 1.8, "A3 Db4 Eb4", 3.4), (3, "Cb2", 1.8, None, 0)],
    5: [(1, "Bb1", 3.6, "F3 Ab3 C4", 3.4)], 6: [(1, "Eb2", 2.8, "Gb3 Db4 F4", 3.4), (4, "A1", .9, None, 0)],
    7: [(1, "Ab1", 3.6, "Gb3 Bb3 Db4 F4", 3.4)],
    8: [(1, "Db2", 1.9, "Ab3 C4 F4", 1.9), (3, "Db2", 1.8, "Cb4 F4 Bb4", 1.8)],
    9: [(1, "Gb1", 2.8, "Bb3 Db4 F4 Ab4", 3.3), (4, "F1", .9, None, 0)],
    10: [(1, "Eb2", 3.6, "Gb3 Bb3 Db4 F4", 3.3)],
    11: [(1, "F2", 2.8, "Ab3 C4 Eb4", 3.3), (4, "A1", .9, None, 0)],
    12: [(1, "Bb1", 3.6, "Ab3 C4 Db4 F4", 3.3)],
    13: [(1, "Gb1", 3.6, "Bb3 C4 F4", 3.3)], 14: [(1, "Cb2", 3.6, "Bb3 Db4 Eb4", 3.3)],
    15: [(1, "Eb2", 2.8, "Gb3 Db4 F4 Ab4", 3.3), (4, "Bb1", .9, None, 0)],
    16: [(1, "Ab1", 1.9, "Gb3 Bb3 Db4 F4", 1.9), (3, "F1", 1.8, "A3 Db4 Eb4", 1.9)],
    17: [(1, "Bb1", 3.6, "F3 Ab3 C4", 3.4)], 18: [(1, "Gb1", 3.6, "Bb3 Db4 F4", 3.4)],
    19: [(1, "Cb2", 3.8, "Bb3 Eb4 F4", 3.6)], 20: [(1, "F2", 1.8, "A3 Db4 Eb4", 3.4), (3, "Cb2", 1.8, None, 0)],
    21: [(1, "Bb1", 3.6, "F3 Ab3 C4", 3.4)], 22: [(1, "Eb2", 2.8, "Gb3 Db4 F4", 3.4), (4, "C2", .9, None, 0)],
    23: [(1, "Cb2", 3.9, "Gb3 Bb3 Eb4 F4", 3.8)], 24: [(1, "Ab1", 3.6, "Gb3 Bb3 Db4", 3.6)],
}
_HOOK = [(0, 1, "Eb4", 1.5, .60), (0, 2.5, "F4", 2.4, .56), (1, 1, "Ab4", 1.5, .64), (1, 2.5, "Bb4", 2.4, .60)]
_SIGH = [(2, 1, "Db5", 1.5, .70), (2, 2.5, "Cb5", .5, .54), (2, 3, "Ab4", 2.6, .58)]
T_MEL = {  # piano melody by start bar
    1: _HOOK + _SIGH,
    5: _HOOK + [(2, 1, "Db5", 1.0, .64), (2, 2, "Eb5", .5, .60), (2, 2.5, "F5", 2.4, .68), (3, 1, "Eb5", 3.6, .60)],
    17: _HOOK + _SIGH,
    21: _HOOK + [(2, 1, "Db5", 3.9, .70)],
}
T_VIB = [  # vibraphone: answers, the B melody, then the tune an octave up
    (4, 2, "Eb5", 1.0, .46), (4, 3, "Db5", .5, .42), (4, 3.5, "A4", 1.4, .44),
    (8, 2.5, "Ab4 F5", 1.4, .36),
    (9, 1, "F5", 2.9, .56), (9, 4, "Eb5", .9, .46), (10, 1, "Db5", 2.9, .54), (10, 4, "Eb5", .5, .44),
    (10, 4.5, "Db5", .5, .42), (11, 1, "C5", 2.9, .54), (11, 4, "Bb4", .9, .46), (12, 1, "Ab4", 3.8, .52),
    (13, 1, "F5", 2.9, .58), (13, 4, "Ab5", .9, .54), (14, 1, "Ab5", 1.9, .60), (14, 3, "F5", 1.9, .54),
    (15, 1, "Eb5", 2.9, .54), (15, 4, "Db5", .9, .46), (16, 1, "Db5", 1.9, .50), (16, 3, "A4", 1.8, .46),
    (17, 1, "Eb5", 1.5, .34), (17, 2.5, "F5", 2.3, .33), (18, 1, "Ab5", 1.5, .36), (18, 2.5, "Bb5", 2.3, .34),
    (20, 2, "Eb5", 1.0, .46), (20, 3, "Db5", .5, .42), (20, 3.5, "A4", 1.4, .44),
    (21, 1, "Eb5", 1.5, .34), (21, 2.5, "F5", 2.3, .33), (22, 1, "Ab5", 1.5, .36), (22, 2.5, "Bb5", 2.3, .34),
    (23, 2.5, "Db5 F5", 3.0, .36),
]
T_FILL = [(12, 2.5, "C5", .5, .36), (12, 3, "Db5", .5, .38), (12, 3.5, "F5", 1.4, .40),
          (14, 2.5, "Bb4", .5, .34), (14, 3.5, "Db5", 1.3, .34), (10, 2.5, "F4 Ab4", 1.4, .32)]
T_STR = [  # bar, bars, [(section, notes)], level
    (13, 1, "Gb2 Db3", "Bb3 F4", "Ab4", .34), (14, 1, "Gb2 Eb3", "Bb3 F4", "Ab4", .40),
    (15, 1, "Eb2 Bb2", "Gb3 Db4", "F4", .40), (16, .5, "Ab2 Eb3", "Gb3 Db4", "F4", .36),
    (17, 1, "Bb2 F3", "Ab3 Db4", "F4", .36), (18, 1, "Gb2 Db3", "Bb3 F4", "Ab4", .42),
    (19, 1, "Cb3 Gb3", "Bb3 Eb4", "F4", .48), (20, .5, "F2 Eb3", "A3 Db4", "Eb4", .42),
    (21, 1, "Bb2 F3", "Ab3 Db4", "F4", .42), (22, 1, "Eb2 Bb2", "Gb3 Db4", "Ab4", .48),
    (23, 1, "Cb3 Gb3", "Bb3 Eb4", "F4 Db5", .56), (24, 1, "Ab2 Eb3", "Gb3 Db4", "F4", .40),
]


def _strings(song, rows, seed):
    out = song.buf()
    ce = song.player(strings("cello", "sus"), out, jitter=14, vjit=.04, pan=.28, seed=seed)
    va = song.player(strings("viola", "sus"), out, jitter=14, vjit=.04, pan=.08, seed=seed + 1)
    vn = song.player(strings("violin", "sus"), out, jitter=14, vjit=.04, pan=-.28, seed=seed + 2)
    for bar, bars, c, a, v, lev in rows:
        d = bars * song.beats + .2
        for p, ns in ((ce, c), (va, a), (vn, v)):
            for one in notes(ns):
                p(bar, 1, one, d, lev, rel=.55, roll_ms=0)
    out = periodic(lambda q: peq(lp(hp(q, 90), 5200), 2600, -2.5, .7), out)
    return width(out, .5, .9)


def title():
    s = TITLE
    pno, mel, vib, bd, bb, gl = (s.buf() for _ in range(6))
    lh = s.player(diner_piano(), pno, late=6, jitter=7, pan=-.08, spread=.25, seed=1, roll=17)
    rh = s.player(diner_piano(), mel, late=2, jitter=8, pan=.05, spread=.25, seed=2, roll=14)
    v = s.player(vibes(), vib, late=8, jitter=8, pan=.15, spread=.3, centre=76, seed=3, roll=16)
    bf = s.player(bass("finger"), bd, late=5, jitter=6, seed=4)
    bp_ = s.player(bass("pluck"), bb, late=5, jitter=6, seed=4)
    for bar, items in T_CH.items():
        for beat, root, bl, voicing, vl in items:
            bf(bar, beat, root, bl, .74 if beat == 1 else .58)
            bp_(bar, beat, root, bl, .74 if beat == 1 else .58)
            if voicing:
                lh(bar, beat, voicing, vl, .46, roll_ms=30 if bar in (1, 3, 9, 14, 19, 23) else 15)
    for start, phrase in T_MEL.items():
        for off, beat, n, d, vel in phrase:
            rh(start + off, beat, n, d + .1, vel + .10)
    for bar, beat, n, d, vel in T_FILL:
        rh(bar, beat, n, d, vel)
    for bar, beat, n, d, vel in T_VIB:
        v(bar, beat, n, d, vel + .12, rel=.25)
    # the ghost in the room: glass and bowed vibraphone, only when the floor drops to Cb
    for i, det in enumerate((.06, -.06)):
        g = s.player(glass_bow(), gl, jitter=20, pan=(-.4, .4)[i], seed=20 + i)
        for bar, n, d in ((3, "Eb5", 5.5), (14, "Eb5", 4.0), (19, "Eb5", 5.5), (23, "Eb5", 6.5)):
            g(bar, 1.5, n2m(n) + det, d, .5, rel=1.2)
    bw = s.player(bowed_vibes(), gl, jitter=15, pan=0, spread=.4, centre=78, seed=23)
    for beat, n in ((1, "Eb5"), (2, "F5"), (3, "Ab5"), (4, "Bb5")):  # four notes; the fifth is missing
        bw(24, beat, n, 2.2, .72 - .03 * beat, rel=.9)
        v(24, beat, n, 1.6, .50 - .02 * beat, rel=.5)
    st = stir_bed(s, lambda bar: [(1, .22), (2, .46), (3, .20), (4, .48)], seed=51, lo=.20)
    kt = brush_kit(s, seed=52, density=.55, kick_on=(1,), fills=(8, 16))
    dr = st * db(-20 - lufs(st)) + kt * db(-22 - lufs(kt))
    dr = periodic(lambda q: lowshelf(lp(hp(q, 50), 10000), 260, -3), dr)

    x = _piano_mix(pno) * db(-3.5) + _piano_mix(mel)
    parts = [(space(x, room=.15, plate=.17, rt=2.3), -21.0),
             (space(motor(vib, s.n, 3.0), room=.10, plate=.28, rt=2.6), -24.5),
             (space(_bass_mix(bd, bb), room=.10, plate=.03), -26.0),
             (space(_strings(s, T_STR, 30), room=.12, plate=.30, rt=2.6), -27.5),
             (space(periodic(lambda q: hp(q, 300), gl), plate=.45, rt=3.0), -31.5),
             (space(dr, room=.20, plate=.04), -32.0)]
    y = sum(p * db(g - lufs(p)) for p, g in parts)
    return finish(y, -20.0, wow=5.0, top=12000)


# -------------------------------------------------------------------------------- dawn
D_CH = {  # bar: [(beat, bass, length, arpeggio notes low to high)]
    1: [(1, "Db2", 3.8, "Ab2 Eb3 F3 Ab3 Eb4 F4")], 2: [(1, "Db2", 3.8, "Ab2 Eb3 F3 Bb3 Eb4 Ab4")],
    3: [(1, "Db2", 3.8, "Ab2 Eb3 F3 Ab3")], 4: [(1, "Gb1", 3.8, "Db3 F3 Bb3 Db4")],
    5: [(1, "Ab1", 3.8, "Eb3 Gb3 Bb3 Eb4")], 6: [(1, "Db2", 3.8, "Ab2 Eb3 F3 Ab3 C4 Eb4")],
    7: [(1, "F2", 3.8, "Ab2 C3 Eb3 Ab3")], 8: [(1, "Gb1", 3.8, "Db3 F3 Bb3 Db4")],
    9: [(1, "Eb2", 3.8, "Bb2 Gb3 Bb3 Db4")], 10: [(1, "Ab1", 3.8, "Eb3 Gb3 Bb3 Db4")],
    11: [(1, "Bb1", 3.8, "F3 Ab3 C4 Db4")], 12: [(1, "Gb1", 3.8, "Db3 F3 Ab3 Bb3")],
    13: [(1, "Eb2", 3.8, "Bb2 Gb3 Bb3 Db4")], 14: [(1, "Ab1", 3.8, "Eb3 Gb3 C4 Eb4")],
    15: [(1, "Db2", 7.6, "Ab2 F3 Ab3 Eb4 F4 Bb4")], 17: [(1, "Db2", 7.4, "Ab2 F3 Bb3 Eb4 Ab4")],
}
D_MEL = [
    (3, 1, "Eb4", 1.5, .58), (3, 2.5, "F4", 2.4, .56), (4, 1, "Ab4", 1.5, .62), (4, 2.5, "Bb4", 2.4, .60),
    (5, 1, "Db5", 1.5, .68), (5, 2.5, "C5", .5, .56), (5, 3, "Ab4", 2.0, .58),
    (7, 1, "Eb4", 1.5, .60), (7, 2.5, "F4", 2.4, .58), (8, 1, "Ab4", 1.5, .64), (8, 2.5, "Bb4", 2.4, .62),
    (9, 1, "Db5", 1.0, .66), (9, 2, "Eb5", .5, .62), (9, 2.5, "F5", 2.4, .70), (10, 1, "Eb5", 3.4, .62),
    (11, 1, "F5", 2.9, .68), (11, 4, "Eb5", .9, .58), (12, 1, "Db5", 2.9, .62), (12, 4, "Eb5", .9, .56),
    (13, 1, "Eb4", 1.9, .60), (13, 3, "F4", 1.9, .62), (14, 1, "Ab4", 1.9, .66), (14, 3, "Bb4", 1.9, .70),
    (15, 1, "Db5", 7.0, .78),  # the fifth note, home at last
]
D_VIB = [(6, 2, "Eb5", 1, .44), (6, 3, "F5", 1, .45), (6, 4, "Ab5", 3.0, .47),
         (13, 1, "Eb5", 1.9, .40), (13, 3, "F5", 1.9, .42), (14, 1, "Ab5", 1.9, .45), (14, 3, "Bb5", 1.9, .48),
         (15, 1, "Db6", 5.0, .54),
         (17, 1, "Eb5", 1.0, .36), (17, 2, "F5", 1.0, .35), (17, 3, "Ab5", 1.0, .34), (17, 4, "Bb5", 1.0, .33),
         (18, 1, "Db6", 3.0, .32)]
D_STR = [
    (1, 2, "Db3 Ab3", "F4", "Ab4", .26), (3, 1, "Db3 Ab3", "C4 F4", "Ab4", .32), (4, 1, "Gb2 Db3", "Bb3 F4", "Ab4", .36),
    (5, 1, "Ab2 Eb3", "Gb3 Bb3", "Eb4", .38), (6, 1, "Db3 Ab3", "F3 C4", "Eb4", .36),
    (7, 1, "F2 C3", "Ab3 Eb4", "Ab4", .38), (8, 1, "Gb2 Db3", "Bb3 F4", "Ab4", .44),
    (9, 1, "Eb2 Bb2", "Gb3 Db4", "Bb4", .50), (10, 1, "Ab2 Eb3", "Gb3 Db4", "Bb4", .48),
    (11, 1, "Bb2 F3", "Ab3 Db4", "C5", .50), (12, 1, "Gb2 Db3", "Bb3 F4", "Ab4", .50),
    (13, 1, "Eb2 Bb2", "Gb3 Db4", "F4 Bb4", .56), (14, 1, "Ab2 Eb3", "Gb3 C4", "Eb4 Bb4", .64),
    (15, 2, "Db3 Ab3", "F4 Ab4", "Eb5 F5", .74), (17, 1.8, "Db3 Ab3", "F4", "Ab4", .40),
]


def dawn():
    s = DAWN
    pno, mel, vib, hrp, bd, bb = (s.buf() for _ in range(6))
    lh = s.player(diner_piano(), pno, late=2, jitter=7, pan=-.08, spread=.3, seed=1)
    rh = s.player(diner_piano(), mel, late=0, jitter=8, pan=.05, spread=.25, seed=2)
    v = s.player(vibes(), vib, late=6, jitter=8, pan=.12, spread=.3, centre=78, seed=3)
    h = s.player(harp(), hrp, late=0, jitter=6, pan=-.2, spread=.45, centre=66, seed=4)
    bf = s.player(bass("finger"), bd, late=4, jitter=6, seed=5)
    bp_ = s.player(bass("pluck"), bb, late=4, jitter=6, seed=5)
    for bar, items in D_CH.items():
        for beat, root, bl, arp in items:
            bf(bar, beat, root, bl, .72)
            bp_(bar, beat, root, bl, .72)
            lh(bar, beat, notes(root)[0], bl, .46)
            ns = notes(arp)
            for i, n in enumerate(ns):
                lh(bar, 1.5 + .5 * i, n, 3.6 - .5 * i if bar < 15 else 6.0, .40 + .02 * i)
            if bar in (1, 2, 6, 10, 15, 17):
                for i, n in enumerate(ns):
                    h(bar, 2 + .5 * i, n + 12, 4.0, .46, rel=.9)
    for i, n in enumerate(notes("Db3 Ab3 Eb4 F4 Ab4 Bb4 Db5 Eb5 F5 Ab5 Bb5 Db6")):  # sunrise gliss into bar 15
        h(14, 3.5 + i * .125, n, 3.0, .40 + .02 * i, rel=1.2)
    for bar, beat, n, d, vel in D_MEL:
        rh(bar, beat, n, d + .1, vel + .10)
    for bar, beat, n, d, vel in D_VIB:
        v(bar, beat, n, d, vel + .12, rel=.4)
    st = stir_bed(s, lambda b: [(2, .4), (4, .42)] if 5 <= b <= 14 else [], seed=61, lo=.0)
    x = _piano_mix(pno) * db(-3.0) + _piano_mix(mel)
    parts = [(space(x, room=.14, plate=.20, rt=2.4), -21.0),
             (space(vib, room=.10, plate=.30, rt=2.8), -26.0),
             (space(hrp, room=.10, plate=.30, rt=2.8), -27.0),
             (space(_bass_mix(bd, bb), room=.10, plate=.03), -27.0),
             (space(_strings(s, D_STR, 40), room=.12, plate=.32, rt=2.8), -24.0),
             (space(st, room=.2), -37.0)]
    y = sum(p * db(g - lufs(p)) for p, g in parts)
    return finish(y, -20.0, wow=2.0, top=14500, drive=.8)


def render(only=None):
    return {n: f() for n, f in (("title", title), ("dawn", dawn)) if not only or n in only}
