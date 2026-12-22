"""Weather and room loops (stereo Ogg Vorbis q5) and two distant thunders.

Loops are built on a circular buffer: field recordings are cut into pieces that overlap with
equal-power fades all the way around, so there is no seam to hide. Anything with a pitch is
moved into the music's key: the fridge hum sits on Bb, the far-off horn on Db.
"""
from instruments import *  # noqa: F401,F403
from sfx import clip, strike, swept
from score import plate_ir

FSD = os.path.join(CACHE, "fsd", "clips")


@functools.lru_cache(maxsize=None)
def field(i):
    return load("%s/%d.wav" % (FSD, i))


def texture(x, n, piece=5.0, seed=0, skip=.4, level=True, blend=.25, pan=0.0):
    """Endless version of a steady recording, wrapped around n samples. The sources are mono:
    left and right are independent takes, mixed into each other by blend (1 = mono)."""
    a = _texture(x, n, piece, seed, skip, level)
    if blend >= 1:
        return stereo(mono(a), pan)
    b = _texture(x, n, piece, seed + 500, skip, level)
    a, b = mono(a), mono(b)
    return stereo(np.stack([a + blend * b, b + blend * a], 1) / np.sqrt(1 + blend ** 2), pan)


def _texture(x, n, piece, seed, skip, level):
    rng = np.random.default_rng(seed)
    x = x[secs(skip):len(x) - secs(skip)]
    k = max(3, int(round(n / (secs(piece) * .6))))
    hop = n / k
    size = int(hop / .6)
    xf = size - int(hop)
    w = np.ones(size)
    r = np.sin(np.linspace(0, np.pi / 2, xf))
    w[:xf], w[-xf:] = r, r[::-1]
    out = np.zeros((n, 2))
    ref = np.sqrt(np.mean(x ** 2))
    last = -1
    for i in range(k):
        for _ in range(20):
            a = int(rng.integers(0, len(x) - size))
            if last < 0 or abs(a - last) > size // 3:
                break
        last = a
        y = x[a:a + size]
        if level:
            y = y * np.clip(ref / np.sqrt(np.mean(y ** 2)), .5, 2)
        add_wrap(out, y * w[:, None], int(i * hop))
    return out


def slow(n, seed, cycles=(1, 2, 3, 5), depth=1.0):
    """Smooth random motion that closes on itself, roughly -depth..depth."""
    rng = np.random.default_rng(seed)
    t = 2 * np.pi * np.arange(n) / n
    y = sum(np.sin(c * t + rng.uniform(0, 6.28)) / (1 + .25 * i) for i, c in enumerate(cycles))
    return depth * y / np.abs(y).max()


def lev(x, target):
    return x * db(target - lufs(x))


def place(out, x, sec, g=0.0, pan=0.0, wet=0.0, rt=1.6):
    y = stereo(mono(x), pan)
    if wet:
        y = fit(y, len(y) + secs(rt * 1.2))
        y = y + wet * fit(conv(mono(x), plate_ir(rt)), len(y))
    add_wrap(out, y, secs(sec), db(g))


def finish(x, target, top):
    y = periodic(lambda v: hp(lp(v, top), 45), x)
    return lev(y, target)


def amb_diner():
    n = secs(44)
    r = 12 * np.log2(116.54 / 119.8)  # 60 Hz mains -> the hum's octave lands on Bb2
    hum = periodic(lambda v: peq(lp(hp(v, 45), 1800), 520, 6, .6), texture(shift(field(200978), r), n, 6, 1, blend=.6, pan=-.25))
    air = periodic(lambda v: lp(hp(v, 250), 5000), texture(field(212146), n, 6, 2))
    buzz = periodic(lambda v: lp(hp(v, 2600, 4), 8500), texture(shift(field(413566), r), n, 5, 3, blend=1, pan=.45))
    flick = np.ones(n)  # the tube hesitates now and then
    for t in (9.3, 9.42, 27.8, 27.97, 28.05, 39.1):
        i = secs(t)
        flick[i:i + secs(.05)] *= .45
    flick = periodic(lambda v: lp(v, 60, 1), flick)
    dishes = np.zeros((n, 2))
    d = clip(316643)
    for a, b, at, g, pan in ((.35, 1.0, 6.4, 0, -.5), (4.95, 5.7, 18.7, -4, -.4), (8.2, 9.0, 31.2, -2, -.6), (14.4, 15.2, 40.6, -5, -.45)):
        y = lp(hp(fade(d[secs(a):secs(b)], .01, .2), 350), 2600)
        place(dishes, y * db(-26 - momentary(y)), at, g, pan, .9, 1.2)
    y = (lev(hum, -31) + lev(air, -35) + lev(buzz, -41) * (flick * (1 + slow(n, 4, depth=.15)))[:, None]
         + lev(dishes, -38))
    return finish(y, -30, 8500), True


def amb_rain_window():
    n = secs(38)
    out_ = periodic(lambda v: lp(hp(v, 140), 1900, 1), texture(field(54964), n, 4, 11))
    body = periodic(lambda v: lp(hp(v, 300), 6500, 1), texture(field(54964)[::-1], n, 4, 12))
    taps = periodic(lambda v: highshelf(hp(v, 700), 6500, -4), texture(field(402549), n, 6, 13, blend=.1))
    more = periodic(lambda v: lp(hp(v, 500), 7000), texture(field(236292), n, 6, 14, blend=.1))
    # water gathering on the frame and letting go
    drips = np.zeros((n, 2))
    rng = np.random.default_rng(15)
    s = clip(352419)
    e = np.convolve(np.abs(hp(s, 900)), np.ones(64) / 64, "same")
    pk, _ = signal.find_peaks(e, height=np.percentile(e, 99.2), distance=secs(.12))
    for t in np.cumsum(rng.uniform(.5, 2.6, 24)):
        if t < 37.5:
            y = lp(hp(strike(s, pk[rng.integers(len(pk))] / SR, .09, fo=.06), 350), 5000)
            place(drips, y / np.abs(y).max(), t, rng.normal(-3, 3), rng.uniform(-.7, .7), .25, .8)
    swell = db(slow(n, 16, depth=1.3))[:, None]
    y = (lev(out_, -28) + lev(body, -31) + lev(taps, -30) + lev(more, -33)) * swell + lev(drips, -38)
    return finish(y, -26, 9000), True


def amb_rain_heavy():
    n = secs(36)
    a = periodic(lambda v: hp(v, 160), texture(field(427549), n, 5, 21))
    b = periodic(lambda v: lp(hp(v, 320), 8000), texture(field(241195), n, 3, 22, .2))
    c = periodic(lambda v: lp(hp(v, 400), 9000), texture(field(382582), n, 3.5, 23, .2))
    g = .5 + .5 * slow(n, 24, (2, 3, 5, 7))
    wind = []
    for ch in range(2):  # gusts: a noise band that rises in pitch as it gets stronger
        t = np.arange(0, n, 2048)
        gg = np.roll(g, ch * secs(.35))[t]
        z = noise(n, 25 + ch)
        zz = np.concatenate([z, z])
        tt = np.concatenate([t, t + n]) / SR
        w = swept(zz, list(zip(tt, np.tile(260 + 420 * gg, 2))), 1.0, 1024)[n:2 * n]
        h = swept(zz, list(zip(tt, np.tile(620 + 520 * gg, 2))), 5.0, 1024)[n:2 * n]
        wind.append((w / np.sqrt(np.mean(w ** 2)) * (.25 + g ** 1.5) + .22 * h / np.sqrt(np.mean(h ** 2)) * g ** 3))
    wind = np.stack(wind, 1)
    real = periodic(lambda v: lp(hp(v, 90), 1400), texture(field(407012)[secs(4):secs(12)], n, 3, 27, .1))
    sheet = db(2.2 * (g - .5))[:, None]
    y = (lev(a, -26) + lev(b, -27) + lev(c, -29)) * sheet + lev(wind, -28) + lev(real * (g ** 1.2)[:, None], -34)
    return finish(y, -24, 9500), True


def amb_fog():
    n = secs(45)
    hush = periodic(lambda v: lp(hp(v, 70), 900, 1), texture(field(212146), n, 7, 31))
    wide = periodic(lambda v: lp(hp(v, 200), 2600, 1), texture(field(344573)[secs(8):], n, 5, 32))
    out = lev(hush, -29) * db(slow(n, 33, depth=1.5))[:, None] + lev(wide, -36) * db(slow(n, 34, depth=3))[:, None]
    horn = clip(99630)[secs(.05):secs(4.1)]
    st = 12 * np.log2(138.59 / 139.3)  # Db3, the home note, a mile out on the water
    horns = np.zeros((n, 2))
    for at, s, g, pan in ((13.0, 0, 0, .35), (18.6, 0, -4, .38)):
        y = lp(lp(hp(shift(horn, st + s), 110), 620), 900)
        y = fade(y, .7, 1.3)
        place(horns, y / np.sqrt(np.mean(y ** 2)), at, g, pan, 1.6, 4.5)
    drips = np.zeros((n, 2))
    rng = np.random.default_rng(35)
    s = clip(352419)
    e = np.convolve(np.abs(hp(s, 900)), np.ones(64) / 64, "same")
    pk, _ = signal.find_peaks(e, height=np.percentile(e, 99.4), distance=secs(.12))
    for t in np.cumsum(rng.uniform(1.8, 6.0, 12)):
        if t < 44:
            y = lp(hp(strike(s, pk[rng.integers(len(pk))] / SR, .08, fo=.05), 500), 3200)
            place(drips, y / np.abs(y).max(), t, rng.normal(-3, 2), rng.uniform(-.8, .8), .8, 1.6)
    y = out + lev(horns, -31) + lev(drips, -42)
    return finish(y, -29, 5000), True


BIRDS = [  # clip, start, end, at, gain, pan, distance 0..1
    (148155, 1.0, 2.9, 3.0, 0, -.35, .35), (431751, .15, 1.45, 8.6, -4, .55, .6), (148155, 5.6, 7.3, 14.8, -1, -.30, .4),
    (431746, 5.6, 6.8, 20.3, -6, .7, .8), (431751, 2.9, 4.1, 25.4, -3, .5, .55), (148155, 1.0, 2.9, 31.0, -5, -.55, .75),
    (431746, 1.3, 2.3, 35.7, -7, .15, .85), (431751, 5.3, 6.1, 38.8, -4, .55, .6)]


def amb_dawn():
    n = secs(42)
    air = periodic(lambda v: lp(hp(v, 120), 1300, 1), texture(field(212146), n, 7, 41))
    leaf = noise((n, 2), 42)
    leaf = periodic(lambda v: lp(hp(v, 900, 1), 3800, 1), leaf) * db(slow(n, 43, (1, 2, 3, 4), 4))[:, None]
    birds = np.zeros((n, 2))
    for i, a, b, at, g, pan, far in BIRDS:
        y = hp(clip(i)[secs(a):secs(b)], 1500, 4)
        y = lp(fade(y, .06, .18), 9500 - 5500 * far, 1)
        env_ = np.sqrt(np.convolve(y ** 2, np.ones(441) / 441, "same"))  # keep the song, drop its background
        y = y * np.clip((env_ / env_.max() / .10) ** 1.5, 0, 1)
        y = shift(y, -1.0) * db(-24 - momentary(y))
        place(birds, y, at, g - 5 * far, pan, .35 + 1.1 * far, 2.2)
    y = lev(air, -40) + lev(leaf, -47) + lev(birds, -33)
    return finish(y, -32, 11000), True


def _thunder(i, a, b, st, seed):
    x = field(i)[secs(a):secs(b)]
    x = shift(x, st)
    x = hp(x, 32)
    low = lp(x, 260)
    grit = lp(hp(sat(low / np.abs(low).max() * 2.4, 2.0, .3), 220), 900)  # what a phone can still rumble with
    y = lp(x, 1500, 1) + lp(hp(x, 250), 1100) * db(5)
    y = y / np.abs(y).max() + .30 * grit / np.abs(grit).max()
    y = fade(y, .28, 2.8)
    y = fit(y, len(y) + secs(1.6))
    y = y + .45 * fit(conv(y, plate_ir(3.5)), len(y))
    return fade(y, 0, 1.5)


def thunder(i):
    y = _thunder(434352, 4.7, 10.2, -2, 1) if i == 1 else _thunder(360297, 1.0, 6.6, -3, 2)
    y = y * db(-20 - momentary(y))
    return ceiling(compress(y, -20, 2.0, .03, .4) * db(1.5), -4), False


LOOPS = {"amb_diner": amb_diner, "amb_rain_window": amb_rain_window, "amb_rain_heavy": amb_rain_heavy,
         "amb_fog": amb_fog, "amb_dawn": amb_dawn, "thunder_1": lambda: thunder(1), "thunder_2": lambda: thunder(2)}


def render(only=None):
    return {k: f()[0] for k, f in LOOPS.items() if not only or k in only}
