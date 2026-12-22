"""Sampled and synthesized instruments used by music.py and sfx.py.

Every sampled zone is tuned to A440 by measurement and levelled by measured loudness,
so uneven source libraries play evenly. Samples live in the cache (see fetch_sources.py).
"""
import functools
import glob
import os
import re

from dsp import *  # noqa: F401,F403

SRC = os.path.join(CACHE, "src")
VCSL = SRC + "/vcsl/Idiophones"
VSCO = SRC + "/vsco"


@functools.lru_cache(maxsize=600)
def _load(paths, gains):
    x = None
    for p, g in zip(paths, gains):
        y = load(p) * g
        x = y if x is None else fit(x, max(len(x), len(y))) + fit(y, max(len(x), len(y)))
    return x


class Sampler:
    """zones: {midi: {layer: [round robins]}}, each round robin a tuple of files to sum."""

    def __init__(self, zones, gains=(1.0,), level_win=0.5, level_hp=100.0, lead=0.0,
                 rel=0.12, dyn=26.0, split=(0.5,), tune_tol=70, tune_win=1.2, trim_db=-40,
                 harmonic=False):
        self.zones, self.gains = zones, gains
        self.level_win, self.level_hp = level_win, level_hp
        self.lead, self.rel, self.dyn, self.split = lead, rel, dyn, split
        self.tol, self.tune_win, self.trim_db = tune_tol, tune_win, trim_db
        self.f0 = f0_harmonic if harmonic else f0_near
        self._cal, self._rr = {}, {}

    def _zone(self, midi, layer, rr):
        """Returns (sample, measured midi, gain), measured once per file."""
        paths = self.zones[midi][layer][rr]
        if paths not in self._cal:
            x = _load(paths, self.gains)
            e = np.abs(mono(x))
            on = int(np.argmax(e > e.max() * db(self.trim_db)))
            x = x[on:]
            seg = mono(x)[secs(0.02):secs(0.02 + self.level_win)]
            lev = todb(np.sqrt(np.mean(hp(seg, self.level_hp) ** 2)))
            t = mono(x)[secs(0.05):secs(0.05 + self.tune_win)]
            hz = self.f0(t, midi_hz(midi), self.tol)
            self._cal[paths] = (x, 69 + 12 * np.log2(hz / 440), -20.0 - lev)
        return self._cal[paths]

    def note(self, midi, vel=0.7, dur=1.0, rel=None):
        """One note: vel 0..1, dur seconds until the release starts. The first sample
        returned sits self.lead seconds before the musical onset."""
        zones = sorted(self.zones, key=lambda z: abs(z - midi))
        z = zones[0]
        layers = sorted(self.zones[z])
        want = layers[min(int(np.searchsorted(self.split, vel)), len(layers) - 1)]
        rrs = self.zones[z][want]
        k = self._rr.get((z, want), 0)
        self._rr[(z, want)] = k + 1
        x, m, g = self._zone(z, want, k % len(rrs))
        r = self.rel if rel is None else rel
        need = secs((dur + 6 * r + 0.05) * 2 ** ((midi - m) / 12)) + 64
        y = shift(x[:need], midi - m) * db(g - self.dyn * (1 - vel))
        n = secs(dur + self.lead)
        if len(y) > n:
            t = np.arange(len(y) - n) / SR
            y = y.copy()
            y[n:] *= np.exp(-t / r)[:, None]
            y = y[:n + secs(6 * r)]
        return fade(y, 0.0008, min(0.03, len(y) / SR / 4))


def _octave(name, off):
    m = re.match(r"([A-Ga-g])([#b]?)(-?\d)", name)
    base = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}[m[1].lower()]
    return base + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1 + off)


def _collect(pattern, rx, off, key=lambda m: (m["n"], m["l"])):
    zones = {}
    for f in sorted(glob.glob(pattern)):
        m = re.search(rx, os.path.basename(f))
        if m:
            name, layer = key(m)
            zones.setdefault(_octave(name, off), {}).setdefault(layer, []).append((f,))
    return zones


@functools.lru_cache(maxsize=None)
def felt_piano():
    """Osiris Piano (CC0): soft-pedal grand at very low dynamics, inside + edge + room mics."""
    zones = {}
    for f in sorted(glob.glob(SRC + "/osiris/UC-Sus/A/*.flac")):
        m = re.search(r"MicA_([A-G]-?\d)_(vl\d)", f)
        trio = tuple(f.replace("/A/", "/%s/" % c).replace("MicA", "Mic" + c) for c in "ABC")
        zones.setdefault(_octave(m[1], 1), {}).setdefault(m[2], []).append(trio)
    return Sampler(zones, gains=(0.9, 0.7, 0.55), lead=0.022, rel=0.10, dyn=19, split=(0.62,),
                   level_win=0.7, level_hp=140, trim_db=-55, harmonic=True, tune_tol=60)


@functools.lru_cache(maxsize=None)
def upright():
    """Knight upright, softest layer (VCSL, CC0; sampled by Simon Dalzell)."""
    z = _collect(SRC + "/vcsl/Chordophones/Zithers/Upright Piano, Knight/Sustains/*.wav",
                 r"vl1_rr1_(?P<n>[A-G]#?\d)(?P<l>)\.wav", 1)
    return Sampler(z, lead=0.006, rel=0.10, dyn=19, level_win=0.7, level_hp=140, trim_db=-44,
                   harmonic=True, tune_tol=50)


class Layer:
    """Several samplers played as one instrument, onsets aligned. parts: [(sampler, dB)]."""

    def __init__(self, *parts):
        self.parts = parts
        self.lead = max(p.lead for p, _ in parts)

    def note(self, midi, vel=0.7, dur=1.0, rel=None):
        out = np.zeros((0, 2))
        for p, g in self.parts:
            y = p.note(midi, vel, dur, rel)
            at = secs(self.lead - p.lead)
            out = fit(out, max(len(out), len(y) + at))
            out[at:at + len(y)] += db(g) * y
        return out


@functools.lru_cache(maxsize=None)
def diner_piano():
    """The game's piano: an old upright with the felt down, a soft grand underneath."""
    return Layer((upright(), 0.0), (felt_piano(), -2.5))


@functools.lru_cache(maxsize=None)
def vibes():
    z = _collect(VCSL + "/Struck Idiophones/Vibraphone/Soft Mallets/*.wav",
                 r"soft_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1)
    z.pop(min(z), None)
    return Sampler(z, lead=0.004, rel=0.16, dyn=22, split=(0.45,), level_win=0.8, level_hp=150)


@functools.lru_cache(maxsize=None)
def bowed_vibes():
    z = _collect(VCSL + "/Struck Idiophones/Vibraphone/Bowed/*.wav",
                 r"bowed_(?P<n>[A-G]#?\d)_(?P<l>rr\d)", 1)
    return Sampler(z, lead=0.35, rel=0.5, dyn=20, level_win=3.0, trim_db=-30, tune_win=3.0)


@functools.lru_cache(maxsize=None)
def bass(kind="finger"):
    """Sneakybass (CC0): upright bass at late-night practice volume. File names are one
    octave above sounding pitch."""
    z = _collect(SRC + "/sneaky/Samples/%s/*.wav" % kind,
                 r"sneakybass_(?P<n>[a-g]b?\d)_(?P<l>[a-z]+)_rr", -1)
    return Sampler(z, lead=0.018, rel=0.06, dyn=20, level_win=0.45, level_hp=55, tune_win=0.8,
                   trim_db=-32, tune_tol=85, harmonic=True)


@functools.lru_cache(maxsize=None)
def strings(which="violin", kind="trem"):
    pat, rx, off = {
        ("violin", "trem"): ("Strings/Violin Section/Trem", r"Trem_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("viola", "trem"): ("Strings/Viola Section/trem", r"trem_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("cello", "trem"): ("Strings/Cello Section/trem", r"trem_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("violin", "sus"): ("Strings/Violin Section/susVib", r"susVib_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("viola", "sus"): ("Strings/Viola Section/susvib", r"susvib_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("cello", "sus"): ("Strings/Cello Section/susvib", r"susvib_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("bass", "sus"): ("Strings/Solo Contrabass/SusNV", r"SusNV_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1),
        ("violin", "pizz"): ("Strings/Violin Section/Pizz", r"Pizz_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1),
        ("viola", "pizz"): ("Strings/Viola Section/pizz", r"pizz_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1),
        ("cello", "pizz"): ("Strings/Cello Section/pizzT", r"pizzT_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1),
    }[(which, kind)]
    z = _collect("%s/%s/*.wav" % (VSCO, pat), rx, off)
    if kind == "pizz":
        return Sampler(z, lead=0.006, rel=0.12, dyn=20, split=(0.6,), level_win=0.25, tune_win=0.4,
                       tune_tol=60, trim_db=-34, harmonic=True)
    return Sampler(z, lead=0.10, rel=0.35, dyn=20, level_win=2.5, tune_win=2.5, tune_tol=60,
                   trim_db=-34, level_hp=60 if which == "bass" else 120, harmonic=True)


@functools.lru_cache(maxsize=None)
def clarinet(kind="stac"):
    if kind == "stac":
        z = _collect(VSCO + "/Woodwinds/Clarinet/stac/*.wav",
                     r"stac_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1)
        return Sampler(z, lead=0.044, rel=0.05, dyn=18, split=(0.4, 0.75), level_win=0.15,
                       tune_win=0.2, trim_db=-34, tune_tol=130, harmonic=True)
    z = _collect(VSCO + "/Woodwinds/Clarinet/susLong/*.wav",
                 r"susLong_(?P<n>[A-G]#?\d)_(?P<l>v\d)", 1)
    return Sampler(z, lead=0.13, rel=0.09, dyn=18, split=(0.6,), level_win=1.5, tune_win=1.5,
                   trim_db=-30, tune_tol=130, harmonic=True)


@functools.lru_cache(maxsize=None)
def flute():
    z = _collect(VSCO + "/Woodwinds/Flute/susNV/*.wav", r"susNV_(?P<n>[A-G]#?\d)_(?P<l>v1)", 1)
    return Sampler(z, lead=0.05, rel=0.12, dyn=18, level_win=1.5, tune_win=1.5, trim_db=-30,
                   harmonic=True)


@functools.lru_cache(maxsize=None)
def harp():
    z = _collect(VSCO + "/Strings/Harp/*.wav", r"KSHarp_(?P<n>[A-G]#?\d)_(?P<l>[mpf]+)", 0)
    for v in z.values():
        for k in list(v):
            v["a"] = v.pop(k)
    return Sampler(z, lead=0.004, rel=0.5, dyn=20, level_win=0.6, trim_db=-40, harmonic=True)


@functools.lru_cache(maxsize=None)
def chimes():
    z = _collect(VCSL + "/Struck Idiophones/Hand Chimes/*.wav",
                 r"sus_(?P<n>[A-G]#?\d)_(?P<l>r\d+)", 1)
    z.pop(86, None)  # this one is damped in the recording
    return Sampler(z, lead=0.009, rel=0.3, dyn=20, level_win=0.5, trim_db=-40)


@functools.lru_cache(maxsize=None)
def glock(layer="medium"):
    z = _collect(VCSL + "/Struck Idiophones/Glockenspiel/glock_%s_*.wav" % layer,
                 r"glock_[a-z]+_(?P<n>[A-G]#?\d)_(?P<l>\d+)", 1)
    for v in z.values():
        for k in list(v):
            v["a"] = v.pop(k)
    return Sampler(z, lead=0.002, rel=0.3, dyn=20, level_win=0.3, trim_db=-36)


@functools.lru_cache(maxsize=None)
def kalimba():
    """Only the tines that ring cleanly, from two VCSL kalimbas (CC0)."""
    d = VCSL + "/Plucked Idiophones/"
    t, k = d + "Kalimba, Tanzania/MBira3_pluck_Main_", d + "Kalimba, Kenya/Mbira6_Normal_MainSpirit_"
    z = {65: t + "F3_k17_50_100_rr2.wav", 67: t + "G3_k6_50_100_rr2.wav",
         73: t + "C#4_k5_50_100_rr2.wav", 75: t + "D#4_k4_50_100_rr2.wav",
         71: k + "B3_k12_vl3_rr2.wav", 68: k + "G#3_k11_vl3_rr2.wav",
         61: k + "C#3_k7_vl3_rr2.wav"}
    return Sampler({m: {"a": [(f,)]} for m, f in z.items()}, lead=0.002, rel=0.08, dyn=20,
                   level_win=0.15, tune_win=0.5, trim_db=-36)


@functools.lru_cache(maxsize=None)
def glass_bow():
    """Rubbed wine glasses (VCSL, CC0)."""
    d = VCSL + "/Friction Idiophones/Wine Glasses/Sustains/Slow/"
    z = {75: d + "glass1_D#4_Slow_1_Main.wav", 78: d + "glass2_F#4_Slow_1_Main.wav",
         82.5: d + "glass3_A#4_Slow_1_Main.wav", 86: d + "glass4_D5_Slow_2_Main.wav"}
    z = {m: f for m, f in z.items() if os.path.exists(f)}
    return Sampler({m: {"a": [(f,)]} for m, f in z.items()}, lead=0.2, rel=0.6, dyn=20,
                   level_win=4.0, tune_win=4.0, trim_db=-26)


# --------------------------------------------------------------------------- synthesis
def tine(midi, vel=0.6, dur=1.0, rel=0.12, bright=1.0):
    """Soft electric piano: sine tine through an asymmetric pickup, plus a short tine 'ting'."""
    f = midi_hz(midi)
    n = secs(dur + 6 * rel)
    t = np.arange(n) / SR
    tau = 2.6 * (261.6 / f) ** 0.45
    a = (0.25 + 0.75 * vel) * (0.72 * np.exp(-t / tau) + 0.28 * np.exp(-t / (tau * .18)))
    x = a * np.sin(2 * np.pi * f * t)
    pick = 0.32 * bright
    y = (x + pick) / (1 + 1.1 * (x + pick) ** 2)
    y -= y[-1]
    ting = np.sin(2 * np.pi * 7.07 * f * t) * np.exp(-t / 0.055) if 7.07 * f < 9000 else 0
    y = y + 0.055 * vel * bright * ting
    y = hp(y, 60, 1)
    y *= 1 - np.exp(-t / 0.0015)
    k = secs(dur)
    if n > k:
        y[k:] *= np.exp(-(t[k:] - t[k]) / rel)
    return fade(y, 0, 0.01) * db(-20 * (1 - vel) - 12)


def bell(midi, dur=2.0, tau=0.8, bright=0.5, seed=0, partials=None):
    """Additive bell. partials: [(ratio, gain, decay factor)]."""
    f = midi_hz(midi)
    t = np.arange(secs(dur)) / SR
    rng = np.random.default_rng(seed)
    y = np.zeros_like(t)
    for r, g, d in partials or [(1, 1, 1), (2.0, .28, .7), (2.756, .35 * bright, .45),
                                (5.404, .22 * bright, .22), (8.93, .10 * bright, .10)]:
        if f * r < 16000:
            y += g * np.exp(-t / (tau * d)) * np.sin(2 * np.pi * f * r * t + rng.uniform(0, .4))
    return fade(y * (1 - np.exp(-t / 0.0007)), 0, 0.02)


def noise(size, seed=0):
    return np.random.default_rng(seed).normal(size=size)
