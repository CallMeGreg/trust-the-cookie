"""Shared DSP helpers for the Trust the Cookie audio build.

Everything is float64, 44.1 kHz. Mono signals are (n,), stereo signals are (n, 2).
Loops are processed with periodic boundary conditions (periodic, circ_conv, tape),
so a loop is seamless by construction and not because of a crossfade at the seam.
"""
import os
import struct
from fractions import Fraction

import numpy as np
import pyloudnorm
import soundfile as sf
from scipy import ndimage, signal

SR = 44100
CACHE = os.path.expanduser(
    os.environ.get("TTC_AUDIO_CACHE", "~/Library/Caches/trust-the-cookie/audio-work"))
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "audio")


# --------------------------------------------------------------------------- basics
def db(x):
    return 10.0 ** (np.asarray(x, float) / 20.0)


def todb(x):
    return 20.0 * np.log10(np.maximum(np.abs(x), 1e-12))


def secs(t):
    return int(round(t * SR))


def midi_hz(m):
    return 440.0 * 2.0 ** ((np.asarray(m, float) - 69.0) / 12.0)


_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def n2m(name):
    """'Db5' -> 73 (C4 = 60). Handles b, #, and Cb/B# octave spelling."""
    pc, i = _PC[name[0]], 1
    while name[i] in "b#":
        pc += -1 if name[i] == "b" else 1
        i += 1
    return pc + 12 * (int(name[i:]) + 1)


def load(path, as_mono=False):
    x, sr = sf.read(path, always_2d=True)
    if sr != SR:
        f = Fraction(SR, sr)
        x = signal.resample_poly(x, f.numerator, f.denominator, axis=0)
    if x.shape[1] == 1:
        x = x[:, 0]
        return x if as_mono else np.stack([x, x], 1)
    return x.mean(1) if as_mono else x[:, :2]


def mono(x):
    return x if x.ndim == 1 else x.mean(1)


def stereo(x, pan=0.0):
    """Constant-power pan for mono, balance for stereo. pan in -1..1."""
    a = (pan + 1) * np.pi / 4
    left, right = np.cos(a) * np.sqrt(2), np.sin(a) * np.sqrt(2)
    if x.ndim == 1:
        return np.stack([x * left, x * right], 1)
    return x * np.array([left, right])


def fit(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros((n - len(x),) + x.shape[1:])])


def add(buf, x, pos=0, g=1.0):
    """Mix x into buf at sample pos (clipped at the end of buf)."""
    pos = int(pos)
    if pos < 0:
        x, pos = x[-pos:], 0
    n = min(len(x), len(buf) - pos)
    if n > 0:
        buf[pos:pos + n] += g * x[:n]
    return buf


def add_wrap(buf, x, pos=0, g=1.0):
    """Mix x into a loop buffer: whatever rings past the end lands at the start."""
    n_buf, pos, i = len(buf), int(pos) % len(buf), 0
    while i < len(x):
        n = min(len(x) - i, n_buf - pos)
        buf[pos:pos + n] += g * x[i:i + n]
        i, pos = i + n, 0
    return buf


def shift(x, semis):
    """Pitch shift by resampling (length changes with pitch, like tape or a sampler)."""
    if abs(semis) < 1e-4:
        return x
    f = Fraction(2.0 ** (-semis / 12.0)).limit_denominator(600)
    return signal.resample_poly(x, f.numerator, f.denominator, axis=0)


# --------------------------------------------------------------------------- envelopes
def _shape(e, x):
    return e if x.ndim == 1 else e[:, None]


def fade(x, a=0.0, r=0.0, curve="cos"):
    """Fade in over a seconds and out over r seconds."""
    y = x.copy()
    na, nr = min(secs(a), len(x)), min(secs(r), len(x))
    if na > 1:
        y[:na] = y[:na] * _shape(0.5 - 0.5 * np.cos(np.pi * np.arange(na) / na), x)
    if nr > 1:
        t = np.arange(nr) / nr
        e = 0.5 + 0.5 * np.cos(np.pi * t) if curve == "cos" else np.exp(-5.0 * t) * (1 - t)
        y[-nr:] = y[-nr:] * _shape(e, x)
    return y


def expdec(n, tau, a=0.0):
    t = np.arange(n) / SR
    e = np.exp(-t / tau)
    if a > 0:
        e *= 1 - np.exp(-t / (a / 3.0))
    return e


def env(points, n=None):
    """Piecewise-linear envelope from [(seconds, value), ...]."""
    t, v = zip(*points)
    n = n or secs(t[-1])
    return np.interp(np.arange(n) / SR, t, v)


# --------------------------------------------------------------------------- filters
def _sos(x, sos):
    return signal.sosfilt(sos, x, axis=0)


def hp(x, f, order=2):
    return _sos(x, signal.butter(order, f, "hp", fs=SR, output="sos"))


def lp(x, f, order=2):
    return _sos(x, signal.butter(order, min(f, SR / 2 * 0.98), "lp", fs=SR, output="sos"))


def bp(x, lo, hi, order=2):
    return _sos(x, signal.butter(order, [lo, hi], "bp", fs=SR, output="sos"))


def _rbj(kind, f, g, q):
    A, w = 10 ** (g / 40.0), 2 * np.pi * f / SR
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    if kind == "peak":
        b, a = [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]
    else:
        k = 2 * np.sqrt(A) * al
        sgn = 1 if kind == "low" else -1
        b = [A * ((A + 1) - sgn * (A - 1) * c + k),
             sgn * 2 * A * ((A - 1) - sgn * (A + 1) * c),
             A * ((A + 1) - sgn * (A - 1) * c - k)]
        a = [(A + 1) + sgn * (A - 1) * c + k,
             -sgn * 2 * ((A - 1) + sgn * (A + 1) * c),
             (A + 1) + sgn * (A - 1) * c - k]
    b, a = np.array(b), np.array(a)
    return np.concatenate([b / a[0], a / a[0]])[None, :]


def peq(x, f, g, q=0.9):
    return _sos(x, _rbj("peak", f, g, q))


def lowshelf(x, f, g, q=0.7):
    return _sos(x, _rbj("low", f, g, q))


def highshelf(x, f, g, q=0.7):
    return _sos(x, _rbj("high", f, g, q))


def periodic(fn, x):
    """Apply a causal effect to a loop in steady state: run two passes, keep the second."""
    y = fn(np.concatenate([x, x]))
    return y[len(x):2 * len(x)]


def width(x, low=0.25, high=0.7, f=450):
    """Scale the side signal: narrow below f, wider above. Keeps the mix solid in mono."""
    m, d = (x[:, 0] + x[:, 1]) / 2, (x[:, 0] - x[:, 1]) / 2
    lo = lp(d, f, 1)
    d = low * lo + high * (d - lo)
    return np.stack([m + d, m - d], 1)


# --------------------------------------------------------------------------- space
def make_ir(rt, seed, pre=0.0, early=(), lowcut=150, highcut=9000, n_ch=2):
    """Synthetic room: band-wise decaying noise plus a few early taps, unit energy.

    rt: {centre Hz: RT60 seconds}. early: [(seconds, gain, pan), ...].
    """
    rng = np.random.default_rng(seed)
    n = secs(max(rt.values()) * 1.15)
    t = np.arange(n) / SR
    y = np.zeros((n, n_ch))
    fs = sorted(rt)
    edges = [20] + [np.sqrt(a * b) for a, b in zip(fs, fs[1:])] + [18000]
    for f, lo, hi in zip(fs, edges, edges[1:]):
        b = bp(rng.normal(size=(n, n_ch)), lo, hi, 2)
        y += b * (10 ** (-3 * t / rt[f]))[:, None]
    y *= (1 - np.exp(-t / 0.004))[:, None]
    y = hp(lp(y, highcut, 2), lowcut, 2)
    y /= np.sqrt((y ** 2).sum(0)).mean()
    p = secs(pre)
    out = np.zeros((n + p, n_ch))
    out[p:] = y
    for sec, g, pan in early:
        out[secs(sec)] += g * (stereo(np.ones(1), pan)[0] if n_ch == 2 else 1.0)
    return out / np.sqrt((out ** 2).sum(0)).mean()


def conv(x, ir):
    """Linear convolution; the tail is kept."""
    if x.ndim == 1 and (ir.ndim == 1 or ir.shape[1] == 1):
        return signal.fftconvolve(x, ir.reshape(-1))
    s = x if x.ndim == 2 else np.stack([x, x], 1)
    h = ir if ir.ndim == 2 and ir.shape[1] == 2 else np.stack([ir.reshape(-1)] * 2, 1)
    return np.stack([signal.fftconvolve(s[:, c], h[:, c]) for c in range(2)], 1)


def circ_conv(x, ir):
    """Circular convolution for loops (reverb tails wrap around the seam)."""
    n = len(x)
    if len(ir) > n:
        k = int(np.ceil(len(ir) / n)) * n
        ir = fit(ir, k).reshape((-1, n) + ir.shape[1:]).sum(0)
    X = np.fft.rfft(x, axis=0)
    H = np.fft.rfft(fit(ir, n), axis=0)
    return np.fft.irfft(X * H, n, axis=0)


def tape(x, wow=4.0, flutter=0.8, wow_hz=0.55, flutter_hz=7.3, seed=11, loop=True):
    """Wow and flutter in cents. LFO rates snap to whole cycles per loop; the same seed
    and length give the same motion, so parallel stems stay in tune with each other."""
    n = len(x)
    total = n / SR
    rng = np.random.default_rng(seed)
    t = np.arange(n) / SR
    d = np.zeros(n)
    for hz, cents in ((wow_hz, wow * .7), (wow_hz * 1.73, wow * .3), (flutter_hz, flutter)):
        f = max(1, round(hz * total)) / total if loop else hz
        amp = (2 ** (cents / 1200) - 1) / (2 * np.pi * f)
        d += amp * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28))
    pos = np.arange(n) + d * SR
    mode = "grid-wrap" if loop else "nearest"
    if x.ndim == 1:
        return ndimage.map_coordinates(x, [pos], order=3, mode=mode)
    return np.stack([ndimage.map_coordinates(x[:, c], [pos], order=3, mode=mode)
                     for c in range(x.shape[1])], 1)


def sat(x, drive=1.0, bias=0.0):
    """Soft tape-like saturation, 2x oversampled, unity gain for small signals."""
    u = signal.resample_poly(x, 2, 1, axis=0) * drive
    y = (np.tanh(u + bias) - np.tanh(bias)) / (drive * (1 - np.tanh(bias) ** 2))
    return signal.resample_poly(y, 1, 2, axis=0)[:len(x)]


def compress(x, thr=-18.0, ratio=2.0, att=0.01, rel=0.15, knee=6.0):
    """Feed-forward stereo-linked compressor."""
    lvl = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    hop = 32
    pad = fit(lvl, int(np.ceil(len(lvl) / hop)) * hop).reshape(-1, hop).max(1)
    over = todb(pad) - thr
    k = 1 - 1 / ratio
    gr = np.where(over <= -knee / 2, 0,
                  np.where(over >= knee / 2, over * k, k * (over + knee / 2) ** 2 / (2 * knee)))
    a, r = np.exp(-hop / SR / att), np.exp(-hop / SR / rel)
    g, s = np.empty_like(gr), 0.0
    for i, v in enumerate(gr):
        c = a if v > s else r
        s = c * s + (1 - c) * v
        g[i] = s
    e = db(-np.interp(np.arange(len(x)), np.arange(len(g)) * hop + hop / 2, g))
    return x * _shape(e, x)


# --------------------------------------------------------------------------- measuring
def true_peak(x):
    return float(todb(np.abs(signal.resample_poly(x, 4, 1, axis=0)).max()))


def _kweight(x):
    """ITU-R BS.1770 K-weighting for 44.1 kHz."""
    f0, gain, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = np.tan(np.pi * f0 / SR)
    vh = 10 ** (gain / 20)
    vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    s1 = [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0,
          1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
    f0, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f0 / SR)
    a0 = 1 + k / q + k * k
    s2 = [1, -2, 1, 1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
    return signal.sosfilt(np.array([s1, s2]), x, axis=0)


def loud_curve(x, win=0.4, hop=0.01):
    """K-weighted level (LUFS scale) in sliding windows, zero padded at both ends."""
    y = x if x.ndim == 2 else x[:, None]
    w, h = secs(win), secs(hop)
    z = np.zeros((w, y.shape[1]))
    y = _kweight(np.concatenate([z, y, z]))
    c = np.concatenate([[0], np.cumsum((y ** 2).sum(1))])
    i = np.arange(0, len(y) - w, h)
    return -0.691 + 10 * np.log10(np.maximum((c[i + w] - c[i]) / w, 1e-12))


def momentary(x, win=0.4):
    return float(loud_curve(x, win).max())


def lufs(x):
    y = x if x.ndim == 2 else x[:, None]
    if len(y) < secs(0.5):
        return momentary(x)
    return float(pyloudnorm.Meter(SR).integrated_loudness(y))


def centroid(x):
    m = mono(x)
    S = np.abs(np.fft.rfft(m * np.hanning(len(m)))) ** 2
    return float((S * np.fft.rfftfreq(len(m), 1 / SR)).sum() / S.sum())


def attack_ms(x, lo=0.1, hi=0.9):
    e = np.abs(signal.hilbert(mono(x)))
    p = int(np.argmax(e))
    pre = e[:p + 1]
    a = np.nonzero(pre <= lo * e[p])[0]
    b = np.nonzero(pre >= hi * e[p])[0]
    return 1000.0 * (b[0] - (a[-1] if len(a) else 0)) / SR if len(b) else 0.0


def f0_near(x, hz, cents=80):
    """Strongest partial within +-cents of hz (parabolic peak on a zero-padded FFT)."""
    m = mono(x)
    m = m * np.hanning(len(m))
    N = max(1 << 19, 1 << int(np.ceil(np.log2(len(m)))))
    S = np.abs(np.fft.rfft(m, N))
    f = np.fft.rfftfreq(N, 1 / SR)
    a, b = np.searchsorted(f, [hz * 2 ** (-cents / 1200), hz * 2 ** (cents / 1200)])
    k = a + int(np.argmax(S[a:b]))
    y0, y1, y2 = np.log(S[k - 1:k + 2] + 1e-20)
    return float((k + 0.5 * (y0 - y2) / (y0 - 2 * y1 + y2 + 1e-20)) * SR / N)


def f0_harmonic(x, hz, cents=60, k=8):
    """Fundamental of a harmonic tone: best comb of k partials within +-cents of hz.
    Safer than f0_near for low strings, where the fundamental itself is weak."""
    m = mono(x)
    m = m * np.hanning(len(m))
    N = 1 << 19
    S = np.abs(np.fft.rfft(m, N)) ** 0.5
    c = hz * 2 ** (np.arange(-cents, cents + 0.5, 0.5) / 1200)
    h = [i for i in range(1, k + 1) if i * hz < 6000]
    score = sum(np.interp(c * i * N / SR, np.arange(len(S)), S) / i ** 0.25 for i in h)
    return float(c[int(np.argmax(score))])


def trim(x, thr=-50.0, pre=0.001, tail=-66.0):
    """Cut silence: start pre seconds before the first sample above thr dB re peak."""
    e = np.abs(mono(x))
    e = e / (e.max() + 1e-12)
    on = np.nonzero(e > db(thr))[0]
    end = np.nonzero(e > db(tail))[0]
    return x[max(0, on[0] - secs(pre)):end[-1] + 1]


# --------------------------------------------------------------------------- writing
def ceiling(x, tp=-3.0):
    p = true_peak(x)
    return x * db(tp - p) if p > tp else x


def write_wav(path, x, loop=False):
    """16-bit WAV. loop=True adds a smpl chunk, which Godot's importer reads as a forward loop."""
    y = np.round(np.clip(x, -1, 1) * 32767).astype(np.int16)
    sf.write(path, y, SR, subtype="PCM_16")
    if loop:
        body = struct.pack("<9I", 0, 0, 1000000000 // SR, 60, 0, 0, 0, 1, 0)
        body += struct.pack("<6I", 0, 0, 0, len(y) - 1, 0, 0)
        with open(path, "r+b") as f:
            f.seek(0, 2)
            f.write(b"smpl" + struct.pack("<I", len(body)) + body)
            size = f.tell()
            f.seek(4)
            f.write(struct.pack("<I", size - 8))


def write_ogg(path, x, q=6.0):
    """Ogg Vorbis through libsndfile/libvorbis; compression_level = 1 - q/10."""
    with sf.SoundFile(path, "w", SR, x.shape[1], format="OGG", subtype="VORBIS",
                      compression_level=1.0 - q / 10.0) as f:
        for i in range(0, len(x), 1 << 16):
            f.write(x[i:i + (1 << 16)])
