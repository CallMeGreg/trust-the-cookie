"""All one-shot sound effects and the two short SFX loops (mono, 44.1 kHz, 16-bit WAV).

Tuned sounds use Db major pentatonic, the notes the music never contradicts:
LADDER = Eb5 F5 Ab5 Bb5 Db6. Layers are levelled with nrm() (K-weighted level in a 125 ms
window, which follows how loud a short sound feels) and mixed in dB below that.
"""
from instruments import *  # noqa: F401,F403
from score import plate_ir, room_ir

LADDER = [75, 77, 80, 82, 85]
KN = SRC + "/kenney/audio/"
FSD = os.path.join(CACHE, "fsd", "clips")

# category: target level in LUFS over 125 ms, measured on the mono file (3 LU more once it plays
# on two speakers). The ceiling is -3 dBTP, but levels are set so that snap + note + bell + music
# can stack without clipping the master bus.
LEVELS = {"crack": -20.5, "crumble": -27.0, "note": -21.5, "hit": -21.5, "score": -19.0,
          "sting": -18.0, "reward": -20.0, "ui": -23.5, "foley": -22.5, "loop": -28.5}
REG = {}


def sfx(name, cat, tuned=None, trim_db=-46, trim_to=1.0, level=0.0, loop=False):
    def deco(fn):
        REG[name] = dict(fn=fn, cat=cat, tuned=tuned, trim=trim_db, level=level, loop=loop, pre=trim_to)
        return fn
    return deco


# ------------------------------------------------------------------------- small tools
@functools.lru_cache(maxsize=None)
def clip(i):
    return load("%s/%d.wav" % (FSD, i), True)


@functools.lru_cache(maxsize=None)
def ken(p):
    return load(KN + p + ".ogg", True)


def seg(x, a, b, fi=.003, fo=.01):
    return fade(x[secs(a):secs(b)], fi, fo)


def strike(x, t, post=.05, pre=.0006, fo=None, thr=.12):
    """Cut one impact out of a recording: starts at its real onset near time t."""
    j, w = secs(t), secs(.012)
    e = np.abs(x)
    p = max(0, j - w) + int(np.argmax(e[max(0, j - w):j + w]))
    lo = max(0, p - secs(.008))
    s = lo + int(np.argmax(e[lo:p + 1] >= thr * e[p]))
    s = max(0, s - secs(pre))
    y = x[s:s + secs(post)]
    return fade(y, .0003, min(post * .6, .03) if fo is None else fo)


def nrm(x, lev=-20.0):
    return x * db(lev - momentary(x, .125))


def mix(*layers):
    """layers: (signal, start seconds, gain dB)"""
    n = max(secs(t) + len(x) for x, t, g in layers)
    out = np.zeros(n)
    for x, t, g in layers:
        add(out, x, secs(t), db(g))
    return out


def dec(x, tau):
    return x * np.exp(-np.arange(len(x)) / SR / tau)


@functools.lru_cache(maxsize=None)
def _irs():
    return mono(room_ir()), {rt: mono(plate_ir(rt)) for rt in (1.2, 2.0, 3.0)}


def wet(x, room=0.0, plate=0.0, rt=2.0, length=None):
    r, p = _irs()
    y = np.zeros(len(x) + max(len(r), len(p[rt])))
    add(y, x)
    if room:
        add(y, conv(hp(x, 250), r), 0, room)
    if plate:
        add(y, conv(hp(x, 250), p[rt]), 0, plate)
    return fade(y[:secs(length)], 0, .25) if length else y


def play(inst, m, vel=.7, dur=1.0, rel=None, det=0.0):
    """A sampled note, mono, onset at sample 0."""
    y = mono(inst.note(m + det / 100.0, vel, dur, rel) if hasattr(inst, "note") else inst(m, vel, dur))
    return y[secs(getattr(inst, "lead", 0.0)):]


def limiter(x, ceil=-3.2, look=.0012):
    u = np.abs(signal.resample_poly(x, 4, 1))
    u = fit(u, len(x) * 4).reshape(-1, 4).max(1)
    g = np.minimum(1.0, db(ceil) / np.maximum(u, 1e-9))
    w = 2 * secs(look) + 1
    g = ndimage.minimum_filter1d(g, w)
    h = np.hanning(w + 2)[1:-1]
    return x * np.convolve(np.pad(g, w // 2, "edge"), h / h.sum(), "valid")


def master(x, lev, max_limit=9.0):
    """Reach the category level; take at most max_limit dB off the peaks to get there."""
    y = x * db(lev - momentary(x, .125))
    over = true_peak(y) + 3.1
    if over > max_limit:
        y = y * db(max_limit - over)
    if over > 0:
        y = limiter(y)
    return ceiling(y, -3.05)


def swept(x, pts, q=1.1, blocks=256):
    """Band-pass whose centre follows pts [(seconds, Hz)]. Used for slides and air."""
    n, out = len(x), np.zeros(len(x) + 2 * blocks)
    t, f = zip(*pts)
    w = np.hanning(2 * blocks + 1)[:-1]
    pad = np.concatenate([np.zeros(blocks), x, np.zeros(3 * blocks)])
    fr = np.fft.rfftfreq(2 * blocks, 1 / SR)
    for i in range(0, n + blocks, blocks):
        c = np.exp(np.interp(i / SR, t, np.log(f)))
        g = np.exp(-.5 * (np.log(np.maximum(fr, 1) / c) / (.6 / q)) ** 2)
        y = np.fft.irfft(np.fft.rfft(pad[i:i + 2 * blocks] * w) * g)
        out[i:i + 2 * blocks] += y[:len(out[i:i + 2 * blocks])]
    return out[blocks:blocks + n]


def warp_speed(x, r0, r1):
    """Play x with speed gliding from r0 to r1 (a slide that slows down also drops in pitch)."""
    r = np.geomspace(r0, r1, int(len(x) / np.sqrt(r0 * r1)))
    p = np.cumsum(r)
    return np.interp(p[p < len(x) - 1], np.arange(len(x)), x)


# ----------------------------------------------------------------------------- the crack
# Continuous takes, not slices: chips crushed over a china plate give the crisp body and its natural
# ring-out, a dry stick gives the snap on top, a light wood knock gives the shell some size.
#   body (clip, onset s, semitones), stick (clip, onset s, semitones, dB), knock (Kenney wood no., semitones)
SNAPS = {
    1: ((398774, .799, 0), (354102, .349, 0, -4), (0, 3.0)),
    2: ((398774, 2.710, 0), (319231, .691, 0, -4), (2, 1.5)),
    3: ((398764, .046, 0), (319230, .733, 0, -4), (3, 4.0)),
    4: ((398774, 2.277, 0), (403643, .117, 0, -4), (1, 2.5)),
    5: ((398774, 1.172, -.5), (354102, .349, -1, -4), (4, 0.5)),
}


def _snap(k):
    (c, t, st), (sc, tt, s2, sg), (w, ws) = SNAPS[k]
    body = hp(shift(strike(clip(c), t, .15, fo=.07), st), 270)
    stick = hp(shift(strike(clip(sc), tt, .09, fo=.06), s2), 350)
    knock = shift(dec(ken("impact-sounds/impactWood_light_00%d" % w)[:secs(.12)], .022), ws)
    return mix((nrm(body), 0, 0), (nrm(stick), 0, sg), (nrm(lp(hp(knock, 260), 1800)), .0005, -9))


def _tone_match(x, target, amount=.25):
    """Nudge a sound's broad spectrum toward a target (one bakery, five cookies)."""
    n = 4096
    f = np.fft.rfftfreq(n, 1 / SR)

    def smooth(v):
        P = np.abs(np.fft.rfft(fit(v, n))) ** 2
        lf = np.log2(np.maximum(f, 20))
        c = np.arange(np.log2(150), np.log2(16000), .25)
        s = [10 * np.log10((P * np.exp(-.5 * ((lf - k) / .3) ** 2)).sum() + 1e-12) for k in c]
        return c, np.array(s)
    c, a = smooth(x)
    _, b = smooth(target)
    d = np.clip(b - a - np.median(b - a), -8, 8) * amount
    g = np.interp(np.log2(np.maximum(f, 20)), c, d)
    h = np.fft.fftshift(np.fft.irfft(db(g)))[n // 2 - 512:n // 2 + 512] * np.hanning(1024)
    y = np.convolve(x, h)
    return y[512:512 + len(x)]


@functools.lru_cache(maxsize=None)
def snaps():
    raw = {k: nrm(_snap(k)) for k in SNAPS}
    avg = np.mean([fit(v, 8192) for v in raw.values()], axis=0)
    out = {}
    for k, v in raw.items():
        y = _tone_match(np.concatenate([np.zeros(64), v]), avg)
        y = peq(highshelf(y, 7000, -6.0), 3000, 4.0, .6)
        out[k] = sat(y / np.abs(y).max() * 2.0, 1.0)
    return out


for _k in SNAPS:
    sfx("snap_%d" % _k, "crack", trim_db=-34)(lambda k=_k: fade(snaps()[k][:secs(.17)], 0, .06))

CHINA = [(60471, .240), (60467, .009), (60470, .004), (60475, .848), (214188, .045)]


def _crumble(takes, length, china, seed):
    """Real chip crumbs settling. takes: [(clip, start s, delay s, dB)]; china: ticks on the plate."""
    rng = np.random.default_rng(seed)
    n = secs(length)
    fall = env([(0, 1), (length * .35, .75), (length * .75, .30), (length, 0)], n)
    lay = []
    for c, a, d, g in takes:
        y = hp(clip(c)[secs(a):secs(a + length - d)], 220)
        lay.append((nrm(fade(y, .002, .05)) * fall[secs(d):secs(d) + len(y)], d, g))
    for t in np.sort(length * .85 * rng.beta(1.1, 1.6, china)):
        c, at = CHINA[rng.integers(len(CHINA))]
        y = hp(shift(strike(clip(c), at, .10, fo=.07), rng.uniform(0, 5)), 1200)
        lay.append((nrm(y), t, -19 - 6 * t / length + rng.normal(0, 1.5)))
    return lp(fit(mix(*lay), n + secs(.05)), 10000)


sfx("crumble_1", "crumble", trim_db=-46)(lambda: _crumble([(398764, .40, 0, 0), (398774, 2.62, .05, -5)], .36, 2, 4))
sfx("crumble_2", "crumble", trim_db=-46)(lambda: _crumble([(398768, 1.40, 0, 0), (398764, .82, .04, -4)], .42, 1, 17))
sfx("crumble_3", "crumble", trim_db=-46)(lambda: _crumble([(398768, 1.00, 0, 0)], .30, 2, 29))


# ------------------------------------------------------------------- ladder notes and bells
def pluck(m, dur=.26, rel=.075, vib=-3.0, wood=-10.0):
    """Kalimba tine + damped vibraphone + a touch of wood: the voice of a cracked cookie."""
    k = play(kalimba(), m, .8, dur, rel)
    k = hp(k, .82 * midi_hz(m), 6)
    v = play(vibes(), m, .62, dur, rel)
    w = strike(load(VCSL + "/Struck Idiophones/Woodblock/wood_click_pp_rr1.wav", True), .004, .05, fo=.03)
    w = lp(shift(w, m - 88.6), 6000)
    e = play(tine, m, .75, dur * .6)                                        # a little electric-piano bark
    g = dec(play(glock("soft"), m + 12, .7, dur, rel), .10)                 # and an octave of glint
    f, t = midi_hz(m), np.arange(secs(.16)) / SR                            # the tine's own overtone, 5.4 x f0
    o = np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t / .030) * (1 - np.exp(-t / .0004))
    return mix((nrm(k), 0, 0), (nrm(v), 0, vib), (nrm(w), 0, wood), (nrm(e), 0, -6), (nrm(g), 0, -11), (nrm(o), 0, -9))


for _i, _m in enumerate(LADDER):
    def _note(i=_i, m=_m):
        if i < 4:
            return wet(pluck(m), room=.10, length=.50 + .02 * i)
        # the fifth cookie: longer, with the fifth and octave below blooming under it
        y = mix((pluck(m, .55, .22, vib=-1.0), 0, 0),
                (nrm(play(vibes(), m - 12, .5, .7, .28)), .012, -8.0),
                (nrm(play(vibes(), m - 5, .5, .7, .28)), .022, -9.5))
        return wet(y, room=.10, plate=.10, rt=1.2, length=1.25)
    sfx("note_%d" % (_i + 1), "note", tuned=midi_hz(_m), trim_db=-40)(_note)

    def _hit(i=_i, m=_m + 12):
        last = i == 4
        d = .9 if last else .6
        g = play(glock("medium"), m, .7, d, .30)
        c = play(chimes(), m, .7, d, .34)
        o = bell(m + 12, .5, .16, .25, seed=i)
        y = mix((nrm(dec(g, .13)), 0, 0), (nrm(c), .001, -.5), (nrm(o), .002, -15))  # glockenspiel strikes, chime rings
        y = highshelf(peq(y, 3500, -2.0, .8), 7000, -5.0)
        return wet(y, plate=.16, rt=1.2, length=1.5 if last else 1.15)
    sfx("hit_%d" % (_i + 1), "hit", tuned=midi_hz(_m + 12), trim_db=-40)(_hit)


# ------------------------------------------------------------------------------- scoring
def enamel(semi=0.0, tau=.009):
    y = dec(strike(clip(214190), .015, .05, fo=.02), tau)
    return lp(hp(shift(y, semi), 900), 7000)


for _i, _m in enumerate((68, 70, 73)):
    def _tick(i=_i, m=_m):
        w = strike(load(VCSL + "/Struck Idiophones/Woodblock/wood_click_f_rr1.wav", True), .004, .09, fo=.05)
        w = lp(shift(w, m + 12 - 88.0), 6000)
        t = play(tine, m, .7, .16)
        return wet(mix((nrm(w), 0, 0), (nrm(pluck(m, .13, .05)), 0, -3), (nrm(t[:secs(.4)]), 0, -7),
                       (nrm(enamel(i * 2)), 0, -9)), room=.08, length=.42)
    sfx("score_tick_%d" % (_i + 1), "score", tuned=midi_hz(_m), trim_db=-38, level=-2.0)(_tick)


def chord(inst, ms, vel, dur, rel, roll, g=0.0):
    return [(play(inst, m, vel, dur - i * roll, rel), i * roll, g) for i, m in enumerate(notes_(ms))]


def notes_(s):
    return [n2m(v) for v in s.split()]


@sfx("score_chord", "score", tuned=midi_hz(n2m("Db4")), trim_db=-40)
def score_chord():
    p = mix(*chord(diner_piano(), "Db3 Ab3 Eb4 F4 Ab4", .66, 1.5, .30, .012))
    v = mix(*chord(vibes(), "Ab4 Db5 F5", .60, 1.6, .34, .016))
    s = mix((play(strings("viola", "sus"), 65, .5, 1.2, .35), 0, 0), (play(strings("cello", "sus"), 56, .5, 1.2, .35), 0, 0))
    s = fade(s, .18)
    y = mix((nrm(highshelf(peq(p, 1500, 4, .6), 3000, 6)), 0, 0), (nrm(v), .008, -3), (nrm(s), 0, -13))
    return wet(y, room=.12, plate=.14, rt=2.0, length=2.4)


@sfx("score_chord_big", "score", tuned=midi_hz(n2m("Db4")), trim_db=-40, level=1.5)
def score_chord_big():
    h = mix(*[(play(harp(), m, .6 + .02 * i, 1.8, .6), i * .034, 0) for i, m in enumerate(notes_("Db3 Ab3 Eb4 F4 Ab4 Bb4 Db5 Eb5 F5 Ab5 Db6"))])
    p = mix(*chord(diner_piano(), "Db2 Db3 Ab3 F4 Ab4 Db5", .85, 2.1, .40, .006))
    v = mix(*chord(vibes(), "Db5 F5 Ab5", .75, 2.0, .45, .012))
    st = mix(*[(play(strings(w, "sus"), n2m(n), .7, 1.9, .5), 0, 0) for w, n in
               (("cello", "Db3"), ("cello", "Ab3"), ("viola", "F4"), ("violin", "Ab4"), ("violin", "Eb5"))])
    st = st * env([(0, .15), (.45, 1), (1.6, .8), (2.6, .3)], len(st))
    g = play(glock("medium"), 97, .6, 1.2, .4)
    y = mix((nrm(h), 0, -4), (nrm(highshelf(peq(p, 1500, 4, .6), 3000, 7)), .03, 0), (nrm(v), .04, -3),
            (nrm(st), .02, -7), (nrm(g), .37, -14))
    return wet(y, room=.10, plate=.20, rt=2.0, length=3.4)


@sfx("count_loop", "loop", loop=True, level=-1.0)
def count_loop():
    n, per = secs(.96), secs(.06)
    out = np.zeros(n)
    rng = np.random.default_rng(5)
    a = lp(hp(strike(load(VCSL + "/Struck Idiophones/Woodblock/wood_click_pp_rr3.wav", True), .004, .03, fo=.02), 500), 5000)
    for i in range(n // per):
        y = shift(dec(a, .007), rng.choice([-5, -3, 0, 2]) + rng.normal(0, .2))
        add_wrap(out, nrm(y), i * per + int(rng.normal(0, 30)), db(-3 * (i % 2) + rng.normal(0, 1.2)))
        add_wrap(out, nrm(enamel(4 + rng.uniform(-2, 2), .004)), i * per + int(rng.normal(0, 30)), db(-9 + rng.normal(0, 1.5)))
    return out


# ------------------------------------------------------------------------- big moments
@functools.lru_cache(maxsize=None)
def desk_bell():
    """A real hotel desk bell; its loudest partial (2262 Hz) is tuned down 34 cents to Db7."""
    a, b = clip(149268), clip(149270)
    f = f0_near(a[secs(.25):secs(1.4)], 2262)
    st = 12 * np.log2(midi_hz(97) / f)
    y = shift(strike(a, .165, 2.9, pre=.0008, fo=.5), st)
    z = shift(strike(b, .130, 2.9, pre=.0008, fo=.5), st)
    return y / np.abs(y).max() * .7 + fit(z / np.abs(z).max(), len(y)) * .3


@sfx("bell_counter", "sting", tuned=midi_hz(97), trim_db=-40, level=-.5)
def bell_counter():
    b = desk_bell()
    b = b * np.exp(-np.arange(len(b)) / SR / 1.1)
    b = highshelf(peq(b, 4050, -4.0, 2.0), 5600, -10.0)
    w = play(chimes(), 85, .6, 1.2, .4)
    y = mix((nrm(b), 0, 0), (nrm(w), .002, -17), (nrm(dec(ken("impact-sounds/impactWood_light_002")[:secs(.1)], .02)), 0, -10))
    return wet(y, room=.10, plate=.08, rt=1.2, length=2.0)


@sfx("lucky_break", "sting", tuned=midi_hz(75), trim_db=-40, level=1.5)
def lucky_break():
    L = 3.7
    rng = np.random.default_rng(8)
    lay = []
    for i, m in enumerate(LADDER):  # the five notes, together
        lay += [(nrm(play(chimes(), m, .8, 2.4, .6)), .004 * i, -3), (nrm(play(vibes(), m, .8, 2.2, .7)), .004 * i, -4),
                (nrm(play(glock("medium"), m + 12, .7, 1.4, .5)), .010 + .012 * i, -11)]
    strike_ = mix(*lay)
    glow = []
    for i, m in enumerate(LADDER):  # and then they glow
        for det in (-6, 5):
            glow.append((nrm(play(bowed_vibes(), m, .7, 2.0, .7, det)), .02 * i, -4))
        glow.append((nrm(play(glass_bow(), m + (12 if m < 78 else 0), .6, 2.2, .8)), .05, -8))
    for w, n in (("cello", "Db3"), ("cello", "Ab3"), ("viola", "F4"), ("viola", "Ab4"), ("violin", "Db5"), ("violin", "F5")):
        glow.append((nrm(play(strings(w, "sus"), n2m(n), .7, 2.1, .7)), 0, -4))
    glow = mix(*glow)
    glow = glow * env([(0, .08), (.35, .45), (1.05, 1.0), (1.9, .85), (3.4, .15), (3.7, 0)], len(glow))
    shim = np.zeros(secs(L))
    for t in np.sort(rng.uniform(.18, 2.4, 34)):  # shimmer: tiny bells drifting upward
        m = LADDER[rng.integers(5)] + (12 if t < .9 else 24 if rng.random() < .55 else 12)
        add(shim, bell(m, .9, .22, .3, seed=int(t * 1e4)) * rng.uniform(.4, 1), secs(t), np.sin(np.pi * min(t / 2.6, 1)) ** .6)
    run = mix(*[(play(harp(), m, .6, 1.8, .6), i * .042, 0) for i, m in enumerate(notes_("Db3 Ab3 Eb4 F4 Ab4 Bb4 Db5 Eb5 F5 Ab5 Bb5 Db6"))])
    root = mix((play(diner_piano(), 37, .9, 2.4, .6), 0, 0), (play(diner_piano(), 49, .8, 2.4, .6), 0, 0))
    y = mix((nrm(strike_), 0, 0), (nrm(glow), 0, -1.0), (nrm(shim), 0, -5), (nrm(run), .01, -6), (nrm(root), .004, -9))
    y = wet(y, room=.06, plate=.30, rt=3.0, length=L)
    return highshelf(peq(y, 2400, -1.0, .8), 9000, 2.0)


@sfx("heat_up", "reward", tuned=midi_hz(73), trim_db=-38)
def heat_up():
    """Oil catching a pepper; a small tone climbs from Ab4 to Db5 with the flame."""
    s = lp(hp(clip(137258)[secs(14.46):secs(15.42)], 350), 13000)
    s = s * env([(0, .3), (.04, 1), (.30, .9), (.60, .6), (.96, 0)], len(s))
    t = np.arange(secs(.75)) / SR
    k = np.clip((t - .10) / .22, 0, 1)
    f = midi_hz(68 + 5 * k * k * (3 - 2 * k))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = (np.sin(ph) + .25 * np.sin(2 * ph) + .10 * np.sin(3 * ph)) * env([(0, 0), (.07, .6), (.32, 1), (.75, 0)], len(t))
    return wet(mix((nrm(s), 0, 0), (nrm(tone), .02, -4), (nrm(play(chimes(), 85, .6, .4, .2)), .33, -14)), room=.06, length=.98)


@sfx("level_up", "reward", tuned=midi_hz(85), trim_db=-40)
def level_up():
    y = mix((pluck(80, .12, .06), 0, -1.5), (pluck(85, .40, .20, vib=-1), .105, 0), (nrm(play(chimes(), 92, .6, .5, .25)), .108, -10))
    return wet(y, room=.08, plate=.10, rt=1.2, length=.95)


@sfx("stamp", "reward", trim_db=-36, level=1.0)
def stamp():
    hit = mix((nrm(seg(ken("rpg-audio/bookPlace1"), .024, .24, .0008, .10)), 0, 0),
              (nrm(seg(ken("casino-audio/card-slide-3"), .070, .19, .001, .07)), .030, -5))
    pad = dec(ken("impact-sounds/impactSoft_medium_001")[:secs(.16)], .05)
    wood = shift(dec(ken("impact-sounds/impactWood_medium_002")[:secs(.2)], .035), -3)
    peel = hp(strike(clip(82383), .070, .03, fo=.02), 1200)
    y = mix((nrm(lp(hit, 7000)), 0, 0), (nrm(pad), .026, -8), (nrm(wood), .027, -9), (nrm(peel), .150, -13))
    return peq(hp(y, 70), 700, 2.5, .8)


@sfx("cash", "reward", trim_db=-38)
def cash():
    """A few coins put down on the table, one natural take."""
    x = lp(hp(clip(419469)[secs(.05):secs(.80)], 200), 8500)
    return fade(x, .001, .30)


@sfx("day_lost", "sting", trim_db=-40, level=-1.0)
def day_lost():
    th = ken("impact-sounds/impactSoft_heavy_002")
    kick = strike(load(SRC + "/swirly/Samples/cajon_kick/cajon_kick_vl6_rr1_front.wav", True), .003, .4, fo=.25)
    wood = shift(dec(ken("impact-sounds/impactWood_medium_003")[:secs(.3)], .05), -7)
    pn = mix(*chord(diner_piano(), "Bb2 F3 Db4", .55, 1.5, .25, .010))
    # the room powers down: hum drops in pitch and fades until only the rain is left
    t = np.arange(secs(1.7)) / SR
    f = 120 * np.exp(-np.maximum(t - .15, 0) * .55)
    ph = 2 * np.pi * np.cumsum(f) / SR
    hum = sum(np.sin(k * ph) * a for k, a in ((1, .6), (2, 1.0), (3, .5), (4, .7), (6, .35), (8, .2)))
    hum = hum * env([(0, 0), (.02, 1), (.25, .9), (1.2, .12), (1.7, 0)], len(t))
    air = swept(noise(len(t), 3), [(0, 1500), (.4, 900), (1.6, 250)], .8) * env([(0, .2), (.05, 1), (1.3, .1), (1.7, 0)], len(t))
    body = peq(hp(lp(ken("impact-sounds/impactPlank_medium_001"), 800), 200), 400, 5, .8)[:secs(.35)]
    y = mix((nrm(lp(th, 700)), 0, -4), (nrm(kick), 0, -5), (nrm(wood), 0, -4), (nrm(dec(body, .07)), 0, 0),
            (nrm(hp(lp(pn, 2200), 180)), .012, -9), (nrm(hum), .0, -13), (nrm(air), 0, -14))
    return wet(fade(y, .004), room=.12, length=2.0)


@sfx("curse_sting", "sting", trim_db=-44, level=-1.5)
def curse_sting():
    sw = mix((play(strings("bass", "sus"), n2m("Cb2"), .8, 1.7, .4), 0, 0), (play(strings("cello", "trem"), n2m("Cb3"), .8, 1.7, .4), 0, -2),
             (play(strings("viola", "trem"), n2m("F3"), .7, 1.7, .4), 0, -4))
    sw = sw * env([(0, .12), (.55, 1.0), (1.1, .7), (1.9, 0)], len(sw))
    sw = peq(hp(sw, 60), 600, 3, .7)
    b = mix((nrm(play(chimes(), n2m("Cb5"), .8, 1.3, .4, -22)), 0, 0), (nrm(play(chimes(), n2m("Cb5"), .8, 1.3, .4, 19)), .004, -1),
            (nrm(play(glock("medium"), n2m("F6"), .6, 1.0, .4, -30)), .002, -11))
    t = np.arange(len(b)) / SR
    b = b * (1 - .25 * (.5 + .5 * np.sin(2 * np.pi * 5.1 * t)))
    rev = play(bowed_vibes(), n2m("F5"), .7, 1.0, .1, -15)[:secs(.62)]
    rev = fade(rev[::-1], .35, .02)
    y = mix((nrm(sw), 0, -2.0), (nrm(b), .52, 1.5), (nrm(rev), 0, -7))
    return wet(y, room=.06, plate=.28, rt=3.0, length=2.3)


@sfx("on_the_house", "sting", tuned=midi_hz(97), trim_db=-40, level=-1.5)
def on_the_house():
    b = desk_bell()
    b = highshelf(peq(b, 4050, -4.0, 2.0), 6000, -6.0)
    b1, b2 = dec(b[:secs(.5)], .25), dec(b[:secs(1.6)], .5)
    ch = mix(*chord(diner_piano(), "Gb2 Db3 Bb3 F4 Ab4", .62, .62, .16, .010)) * db(-1)
    c2 = mix(*chord(diner_piano(), "Db3 Ab3 F4 Ab4 Db5", .66, 1.4, .32, .014))
    v = mix(*chord(vibes(), "Ab4 Db5 F5", .55, 1.4, .35, .014))
    eq = lambda q: highshelf(peq(q, 1500, 4, .6), 3000, 6)  # noqa: E731
    y = mix((nrm(fade(b1, 0, .1)), 0, -2.5), (nrm(fade(b2, 0, .4)), .17, -1.0), (nrm(eq(ch)), .36, -2.0),
            (nrm(eq(c2)), .80, 0), (nrm(v), .81, -4))
    return wet(y, room=.12, plate=.13, rt=2.0, length=2.7)


@sfx("run_won", "sting", tuned=midi_hz(85), trim_db=-40, level=.5)
def run_won():
    """Dawn cadence: IV, V, I under the five-note figure. The fifth note comes home."""
    b = .42
    mel = [(0, "Eb5", 1.0), (1.0, "F5", 1.0), (2.0, "Ab5", 1.0), (3.0, "Bb5", 1.2), (4.4, "Db6", 6.0)]
    pn = [(0, "Gb2 Db3 Bb3 Db4", 1.9), (2.0, "Ab2 Eb3 Gb3 C4", 2.3), (4.4, "Db2 Ab2 F3 Ab3 Eb4 F4", 8.0)]
    lay = []
    for t, n, d in mel:
        last = t > 4
        lay += [(nrm(play(diner_piano(), n2m(n) - 12, .8, d * b, .3)), t * b, -4), (nrm(play(vibes(), n2m(n), .75, d * b * 1.1, .4)), t * b, -4),
                (nrm(play(chimes(), n2m(n), .7, min(d * b, 2.2), .5)), t * b, -8 if not last else -4)]
    eq = lambda q: highshelf(peq(q, 1500, 3, .6), 3000, 6)  # noqa: E731
    for t, c, d in pn:
        lay.append((nrm(eq(mix(*chord(diner_piano(), c, .72, d * b, .4, .018)))), t * b, -4))
    st = []
    for t, d, ns in ((0, 2.0, "Gb2 Db3 Bb3 F4 Ab4"), (2.0, 2.4, "Ab2 Eb3 C4 Gb4 Bb4"), (4.4, 9.5, "Db3 Ab3 F4 Ab4 Eb5 F5")):
        for w, n in zip(("cello", "cello", "viola", "violin", "violin", "violin"), ns.split()):
            st.append((play(strings(w, "sus"), n2m(n), .7, d * b, .45), t * b, 0))
    st = mix(*st)
    st = st * env([(0, .3), (1.7, .7), (1.9, .9), (3.2, 1.0), (5.0, .6), (7.4, 0)], len(st))
    lay.append((nrm(st), 0, -3))
    run = [(play(harp(), m, .55 + .02 * i, 2.5, .8), 4.4 * b - .36 + i * .036, 0) for i, m in
           enumerate(notes_("Db3 Ab3 Eb4 F4 Ab4 Bb4 Db5 Eb5 F5 Ab5 Bb5 Db6"))]
    lay.append((nrm(mix(*run)), 0, -8))
    lay.append((nrm(mix(*[(play(glock("medium"), n2m(n), .5, 1.5, .5), t, 0) for t, n in
                          ((2.7, "Ab6"), (3.15, "Eb6"), (3.6, "F6"), (4.05, "Db7"))])), 0, -15))
    y = wet(mix(*lay), room=.08, plate=.22, rt=3.0, length=7.6)
    return fade(y, 0, 1.6)


# ------------------------------------------------------------------ interface and foley
@sfx("tap", "ui", trim_db=-38, level=3.0)
def tap():
    k = strike(clip(265003), .355, .12, fo=.08)
    return peq(peq(lp(hp(k, 170), 6500), 330, -4, .9), 1400, 5, .7)


@sfx("select", "ui", trim_db=-38)
def select():
    lift = seg(clip(398774), 2.20, 2.27, .02, .015)
    c = hp(shift(strike(clip(214188), .045, .16, fo=.11), 1), 450)
    r = play(kalimba(), 75, .5, .05, .03)
    return mix((nrm(hp(lift, 1500)), 0, -9), (nrm(c), .026, 0), (nrm(hp(r, 520, 4)), .028, -12))


@sfx("deselect", "ui", trim_db=-38)
def deselect():
    w = shift(dec(ken("impact-sounds/impactWood_light_001")[:secs(.08)], .013), 4)
    c = hp(strike(clip(214186), .245, .16, fo=.11), 350)
    return mix((nrm(lp(c, 6000)), 0, 0), (nrm(w), 0, -5))


@sfx("button", "ui", trim_db=-34)
def button():
    w = shift(dec(ken("impact-sounds/impactWood_light_003")[:secs(.06)], .010), 7)
    return mix((nrm(enamel(0)), 0, 0), (nrm(w), 0, -4), (nrm(enamel(5, .005)), .052, -11))


@sfx("button_primary", "ui", tuned=midi_hz(73), trim_db=-36, level=2.0)
def button_primary():
    w = shift(dec(ken("impact-sounds/impactWood_medium_002")[:secs(.12)], .026), 1)
    t = mix((play(tine, 68, .6, .12), 0, 0), (play(tine, 73, .6, .14), .008, 0))[:secs(.45)]
    return wet(mix((nrm(enamel(-3)), 0, -1), (nrm(w), 0, -1), (nrm(t), .002, -4), (nrm(enamel(3, .005)), .060, -12)), room=.06, length=.42)


def paper_slide(src, a, b, dur, f0, f1):
    x = warp_speed(src[secs(a):secs(b)], 1.15, .85)
    n = secs(dur)
    while len(x) < n:
        x = np.concatenate([x, x[::-1]])
    y = .6 * nrm(x[:n]) + nrm(swept(x[:n], [(0, f0 * .8), (dur * .3, f0), (dur, f1)], .6))
    return y * env([(0, 0), (dur * .12, .8), (dur * .4, 1), (dur * .75, .45), (dur, 0)], n)


SLIDES = {1: (clip, 211246, .400, .640), 2: (ken, "casino-audio/card-slide-7", .160, .420), 3: (clip, 211246, .690, .910)}
for _k, (_get, _f, _a, _b) in SLIDES.items():
    def _slide(get=_get, f=_f, a=_a, b=_b):
        x = hp(seg(get(f), a, b, .012, .09), 300)
        return compress(x / np.abs(x).max(), -20, 2.5, .003, .06)
    sfx("slip_slide_%d" % _k, "foley", trim_db=-34, level=-1.0)(_slide)


@sfx("slip_land", "foley", trim_db=-36, level=-1.0)
def slip_land():
    return fade(hp(ken("casino-audio/card-place-1")[secs(.090):secs(.26)], 200), .012, .08)


def china_slide(a, b, r0=1.0, r1=1.0):
    """A plate really pushed across a table (FSD50K 418513)."""
    return lp(hp(warp_speed(clip(418513)[secs(a):secs(b)], r0, r1), 160), 8000)


@sfx("plate_in", "foley", trim_db=-34, level=2.0)
def plate_in():
    s = china_slide(2.35, 2.87, 1.10, .92)
    d = len(s) / SR
    s = s * env([(0, 0), (.06, .7), (.22, 1), (d - .10, .55), (d, .12)], len(s))
    down = hp(clip(418523)[secs(2.170):secs(2.64)], 120)  # set down, then the small settle, as recorded
    y = mix((nrm(s), 0, -4), (nrm(fade(peq(down, 420, 3, .8), .001, .12)), d - .035, 0))
    return wet(y, room=.06, length=1.05)


@sfx("plate_out", "foley", trim_db=-34, level=.5)
def plate_out():
    c = strike(clip(322404), .016, .22, fo=.16)
    d = clip(322405)[secs(.77):secs(1.25)]  # stacked onto the arm
    s = china_slide(2.12, 2.72)
    s = s * env([(0, .5), (.12, 1), (.32, .8), (len(s) / SR, 0)], len(s))
    return wet(mix((nrm(fade(hp(d, 200), .02, .25)), .10, -3), (nrm(s), 0, 0), (nrm(lp(c, 7000)), .10, -8)), room=.06, length=.72)


@sfx("sendback", "foley", trim_db=-34, level=1.5)
def sendback():
    s = china_slide(2.45, 3.10)
    s = s * env([(0, .6), (.05, 1), (.26, .85), (len(s) / SR, 0)], len(s))
    c = strike(clip(214186), .245, .26, fo=.18)
    r = clip(60473)
    f = f0_near(r[secs(.08):secs(.4)], 1990)
    ring = shift(strike(r, .058, .8, fo=.4), 12 * np.log2(midi_hz(94) / f))
    y = mix((nrm(fade(hp(clip(322405)[secs(.665):secs(.95)], 200), .001, .15)), 0, 0), (nrm(c), .002, -6), (nrm(s), .012, 0), (nrm(ring), .004, -15))
    return wet(y, room=.06, length=.95)


def pail(x, g=.5):
    """The hollow of a folded paper take-out box."""
    t = np.arange(secs(.04)) / SR
    ir = sum(a * np.sin(2 * np.pi * f * t + i) * np.exp(-t / d) for i, (f, a, d) in
             enumerate(((340, 1, .0050), (560, 1, .0042), (910, .9, .0034), (1480, .7, .0026))))
    return mix((nrm(x), 0, 0), (nrm(conv(x, ir)), 0, float(todb(g))))


@sfx("box_open", "foley", trim_db=-38)
def box_open():
    a = hp(ken("casino-audio/cards-pack-open-1")[secs(.02):secs(.36)], 180)  # a real folding carton
    return pail(fade(a, .002, .14), .18)


@sfx("box_close", "foley", trim_db=-38)
def box_close():
    a = hp(clip(364739)[secs(.09):secs(.30)], 200)
    b = seg(ken("rpg-audio/bookClose"), .062, .22, .001, .10)
    y = mix((nrm(fade(a, .01, .08)), 0, 0), (nrm(hp(b, 130)), .150, -1))
    return pail(y, .18)


@sfx("box_drop", "foley", trim_db=-38, level=1.0)
def box_drop():
    """A cookie knocks the carton floor, hops once, settles."""
    floor = hp(clip(334214)[secs(.86):secs(1.10)], 150)
    w = [shift(dec(ken("impact-sounds/impactWood_light_00%d" % k)[:secs(.07)], .011), v) for k, v in ((0, 7), (2, 9))]
    c = [hp(strike(clip(398774), t, .06, fo=.04), 400) for t in (1.172, 1.122)]
    y = mix((nrm(fade(floor, .002, .12)), 0, 0), (nrm(w[0]), .004, -4), (nrm(c[0]), .004, -8), (nrm(w[1]), .092, -10), (nrm(c[1]), .092, -13))
    return pail(y, .30)


@sfx("paper_in", "foley", trim_db=-28)
def paper_in():
    y = paper_slide(clip(10419), .08, .60, .40, 3000, 1700)
    stop = lp(hp(strike(ken("casino-audio/card-place-1"), .160, .05, fo=.035), 300), 4500)
    return mix((nrm(y), 0, 0), (nrm(stop), .335, -5), (nrm(hp(seg(clip(211246), .45, .72, .05, .15), 900)), .03, -7))


@sfx("paper_flip", "foley", trim_db=-36)
def paper_flip():
    x = hp(ken("casino-audio/card-slide-8")[secs(.07):secs(.42)], 250)
    x = compress(x / np.abs(x).max(), -22, 2.5, .003, .06)
    return mix((nrm(fade(x, .01, .10)), 0, 0), (nrm(fade(hp(clip(82383)[secs(.04):secs(.30)], 400), .01, .1)), .05, -7))


@sfx("tear", "foley", trim_db=-30, level=1.0)
def tear():
    x = clip(389465)[secs(.62):secs(1.02)]
    y = hp(warp_speed(x, .9, 1.35), 400)
    z = hp(warp_speed(seg(clip(10428), .05, .46, .02, .05), .85, 1.4), 900)
    y = mix((nrm(fade(y, .01, .05)), 0, 0), (nrm(z), 0, -4), (nrm(hp(strike(clip(390876), 4.45, .04, fo=.02), 800)), .30, -5))
    return lp(y, 9000)


@sfx("pen", "foley", trim_db=-30, level=-2.0)
def pen():
    x = clip(335519)
    y = mix((nrm(seg(x, .10, .27, .01, .03)), 0, 0), (nrm(seg(x, .28, .46, .01, .03)), .17, -2), (nrm(seg(x, .66, .82, .01, .03)), .37, -1),
            (nrm(seg(x, 1.02, 1.22, .01, .05)), .53, -1.5))
    tk = [(nrm(hp(strike(clip(214190), .015, .012, fo=.008), 1500)), t, -13) for t in (0, .172, .372, .532)]
    return peq(lp(lp(hp(mix((y, 0, 0), *tk), 700), 6000), 7000), 2200, 5, .7)


@sfx("charm_use", "reward", tuned=midi_hz(75), trim_db=-40, level=-.5)
def charm_use():
    lay = []
    for i, m in enumerate((75, 80, 82, 87, 89, 92, 97)):
        t = .038 * i
        lay += [(nrm(play(chimes(), m, .7, .7, .3)), t, -3 - i * .4), (nrm(hp(play(kalimba(), m - 12, .7, .10, .05), .82 * midi_hz(m - 12), 4)), t, -4 - i),
                (nrm(play(glock("soft"), min(m + 12, 108), .6, .5, .25)), t + .01, -15)]
    return wet(mix(*lay), plate=.20, rt=2.0, length=1.35)


@sfx("buy", "reward", trim_db=-38, level=-1.0)
def buy():
    """Coins down, the goods set on the counter."""
    c = lp(hp(seg(clip(419469), .10, .38, .003, .14), 350), 8500)
    b = hp(seg(ken("rpg-audio/bookPlace3"), .008, .20, .001, .11), 120)
    return mix((nrm(c), 0, 0), (nrm(b), .135, -2))


@sfx("sell", "reward", trim_db=-38, level=-1.0)
def sell():
    """Paper given, coins pushed back across the table."""
    c = lp(hp(seg(clip(419469), 1.40, 1.78, .003, .18), 350), 8500)
    p = hp(seg(ken("casino-audio/card-place-1"), .150, .32, .001, .12), 200)
    return mix((nrm(p), 0, -3), (nrm(c), .045, 0))


@sfx("denied", "ui", trim_db=-34, level=1.0)
def denied():
    a = lp(strike(clip(144948), .195, .11, fo=.08), 1100)
    b = lp(strike(clip(144948), .375, .13, fo=.09), 900)
    c = lp(ken("impact-sounds/impactSoft_medium_000"), 600)
    m = lambda x: peq(hp(x, 120), 480, 4, .8)  # noqa: E731
    return mix((nrm(m(shift(a, -3))), 0, 0), (nrm(c), 0, -8), (nrm(m(shift(b, -5))), .125, -1.5), (nrm(c), .125, -9))


@sfx("whoosh_soft", "ui", trim_db=-38, level=-1.0)
def whoosh_soft():
    d = .46
    e = env([(0, 0), (.08, .4), (.17, 1), (.30, .4), (d, 0)], secs(d))
    a = swept(noise(secs(d), 21), [(0, 350), (.17, 1300), (d, 380)], .7) * e
    c = seg(ken("rpg-audio/bookFlip2"), .06, .34, .06, .15)
    return mix((nrm(a), 0, 0), (nrm(lp(hp(c, 300), 3000)), .04, -8))


def _ticks(out, seed, rate, lo, hi):
    rng = np.random.default_rng(seed)
    src = [(378287, 1.624), (378287, 2.045), (378287, 2.379), (354103, 1.795), (354103, .776), (156625, .354), (156628, .317), (398768, .443)]
    for _ in range(int(rate * len(out) / SR)):
        c, t = src[rng.integers(len(src))]
        y = hp(shift(strike(clip(c), t, .014, fo=.009), rng.uniform(-6, 1)), 700)
        add_wrap(out, nrm(y), rng.integers(len(out)), db(rng.uniform(lo, hi)))


@sfx("big_crack_build", "loop", loop=True, level=3.0)
def big_crack_build():
    """Tension while the finger holds: a slow wood creak, stick-slip grains, and splinters."""
    n = secs(1.8)
    rng = np.random.default_rng(14)
    wood = lp(hp(strike(clip(400653), .377, .03, fo=.02), 300), 4200)
    slip = np.zeros(n)
    t = 0.0
    while t < n / SR:  # friction grabs and lets go 24 to 46 times a second, in two slow waves
        w = .5 - .5 * np.cos(2 * np.pi * 2 * t * SR / n)
        y = shift(wood, -4 + 3.0 * w + rng.normal(0, .5))
        add_wrap(slip, nrm(y), int(t * SR), db(-7 + 7 * w + rng.normal(0, 1.5)))
        t += (1 / (24 + 22 * w)) * rng.uniform(.82, 1.18)
    cr = lp(hp(ken("rpg-audio/creak3"), 200), 2600)
    groan = np.zeros(n)
    g = secs(.10)
    for i in range(0, n, g // 4):
        p = secs(.075) + int(secs(.10) * (.5 - .5 * np.cos(4 * np.pi * i / n))) + rng.integers(-500, 500)
        add_wrap(groan, shift(cr[p:p + g] * np.hanning(g), -4 + rng.normal(0, .5)), i)
    tk = np.zeros(n)
    _ticks(tk, 3, 9, -9, 0)
    return (slip * db(-23 - momentary(slip, .4)) + groan * db(-31 - momentary(groan, .4))
            + tk * db(-28 - momentary(tk, .4)))


@sfx("big_crack", "crack", trim_db=-34, level=1.5)
def big_crack():
    s = snaps()
    wd = seg(clip(183453), .060, .30, .001, .12)
    many = hp(seg(clip(403642), .095, .42, .0005, .15), 700)
    k = shift(dec(ken("impact-sounds/impactWood_medium_002")[:secs(.3)], .05), -4)
    sub = dec(ken("impact-sounds/impactSoft_heavy_000")[:secs(.3)], .07)
    y = mix((nrm(s[4]), 0, -7), (nrm(s[1]), .038, 0), (nrm(lp(wd, 6000)), .038, -2.5), (nrm(many), .040, -4), (nrm(k), .038, -2.5), (nrm(sub), .038, -8),
            (nrm(s[2]), .098, -7), (nrm(s[5]), .165, -11), (nrm(_crumble([(398774, 1.05, 0, 0), (398768, .80, .08, -2)], .55, 3, 77)), .10, -8))
    return wet(y, room=.10, length=.85)


@sfx("wax_break", "crack", tuned=midi_hz(80), trim_db=-34, level=-.5)
def wax_break():
    a = lp(strike(clip(164472), .148, .10, fo=.07), 3600)
    b = lp(strike(clip(183450), 1.677, .05, fo=.03), 4500)
    k = shift(dec(ken("impact-sounds/impactWood_light_004")[:secs(.12)], .026), -4)
    p = paper_slide(clip(10420), .1, .4, .16, 2600, 1500)
    y = mix((nrm(hp(a, 250)), 0, 0), (nrm(b), .020, -5), (nrm(k), 0, -2.5), (nrm(p), .06, -13), (nrm(play(chimes(), 80, .6, .30, .22)), .012, -13),
            (nrm(_crumble([(398764, .42, 0, 0)], .25, 0, 5)), .05, -10), (nrm(hp(shift(strike(clip(398774), 2.277, .15, fo=.07), -3), 200)), 0, 1.5))
    return wet(y, room=.08, plate=.05, rt=1.2, length=.75)


@sfx("foil_tear", "crack", tuned=midi_hz(87), trim_db=-32, level=-3.0)
def foil_tear():
    f = hp(seg(clip(337520), .64, 1.06, .001, .16), 500)
    g = hp(warp_speed(seg(clip(278113), 10.22, 10.62, .005, .1), .95, 1.25), 1000)
    t = hp(warp_speed(seg(clip(10428), .05, .46, .03, .08), .8, 1.4), 1200)
    sh = mix((play(chimes(), 87, .6, .6, .35), .16, 0), (play(chimes(), 94, .6, .6, .35), .20, -2), (play(glock("soft"), 99, .6, .5, .3), .24, -8))
    y = mix((nrm(f), 0, 0), (nrm(g), .06, -4), (nrm(t), .10, -7), (nrm(sh), .0, -17))
    return wet(highshelf(y, 8500, -3), plate=.05, rt=2.0, length=1.05)


# -------------------------------------------------------------------------------- build
def build(only=None):
    out = {}
    for name, r in REG.items():
        if only and name not in only:
            continue
        x = r["fn"]()
        lev = LEVELS[r["cat"]] + r["level"]
        if r["loop"]:
            m = float(np.sqrt(np.mean(np.concatenate([x, x]) ** 2)))
            y = x * db(lev - momentary(np.concatenate([x, x, x]), .4)) if m else x
            out[name] = ceiling(y, -3.05)
            continue
        x = trim(x, r["trim"], r["pre"] / 1000.0, -60)
        x = fade(x, .0004, min(.03, len(x) / SR / 5))
        out[name] = master(x, lev)
    return out


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    for n, x in build(sys.argv[1:] or None).items():
        write_wav(os.path.join(OUT, n + ".wav"), x, loop=REG[n]["loop"])
        print("%-18s %5.2fs" % (n, len(x) / SR))
