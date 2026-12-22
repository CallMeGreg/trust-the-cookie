"""Score engine: bars, swing, humanized timing and velocity, loop-safe rendering."""
import numpy as np

from dsp import *  # noqa: F401,F403


def notes(spec):
    """'Bb3 Eb4' or ['Bb3', 'Eb4'] or midi numbers -> list of midi numbers."""
    if isinstance(spec, str):
        spec = spec.split()
    return [n2m(s) if isinstance(s, str) else s for s in np.atleast_1d(spec)] \
        if not isinstance(spec, (int, float)) else [spec]


class Song:
    """A loop of `bars` bars. Tempo is chosen so one beat is a whole number of samples."""

    def __init__(self, bpm, bars, beats=4, swing=0.62, seed=1):
        self.bpm, self.bars, self.beats, self.swing, self.seed = bpm, bars, beats, swing, seed
        self.spb = SR * 60.0 / bpm
        assert abs(self.spb - round(self.spb)) < 1e-9, "pick a tempo with integer samples per beat"
        self.spb = int(round(self.spb))
        self.n = self.spb * beats * bars
        self.beat_s = self.spb / SR

    def warp(self, beat):
        """Swing the off-beat eighth; explicit triplets (x.33, x.67) stay where they are."""
        b, f = divmod(beat, 1.0)
        if min(abs(f - 1 / 3), abs(f - 2 / 3)) < 0.012:
            return beat
        s = self.swing
        return b + (f * 2 * s if f < 0.5 else s + (f - 0.5) * 2 * (1 - s))

    def pos(self, bar, beat):
        return ((bar - 1) * self.beats + self.warp(beat - 1)) * self.spb

    def buf(self):
        return np.zeros((self.n, 2))

    def player(self, inst, buf, late=0.0, jitter=6.0, vjit=0.05, pan=0.0, spread=0.0,
               centre=64, seed=0, roll=9.0, gain=0.0):
        """Returns play(bar, beat, notes, dur, vel, ...) that writes humanized notes into buf.

        late: constant lay-back in ms. jitter: timing sigma in ms. roll: ms between chord notes.
        """
        rng = np.random.default_rng(self.seed * 1000 + seed)
        drift = [0.0]
        lead = getattr(inst, "lead", 0.0)
        fn = inst.note if hasattr(inst, "note") else inst

        def play(bar, beat, spec, dur, vel=0.5, roll_ms=None, rel=None, g=0.0, p=None):
            drift[0] = 0.7 * drift[0] + rng.normal(0, jitter * 0.7)
            ms = late + float(np.clip(drift[0], -2.2 * jitter, 2.2 * jitter))
            r = roll if roll_ms is None else roll_ms
            for i, m in enumerate(sorted(notes(spec))):
                v = float(np.clip(vel * (1 + rng.normal(0, vjit)), 0.03, 1.0))
                at = ms + i * r * (1 + rng.normal(0, 0.18)) + rng.normal(0, 1.2)
                kw = {} if rel is None else {"rel": rel}
                y = fn(m, v, max(0.05, dur * self.beat_s - at / 1000.0), **kw)
                where = pan + spread * (m - centre) / 24.0 if p is None else p
                y = stereo(y, float(np.clip(where, -0.9, 0.9)))
                start = self.pos(bar, beat) + (at / 1000.0 - lead) * SR
                add_wrap(buf, y, int(round(start)), db(gain + g))
        return play


# ------------------------------------------------------------------------ shared rooms
def room_ir():
    """The diner: small, soft furnishings, first reflections off glass and a tin ceiling."""
    return make_ir({180: 0.42, 700: 0.38, 2500: 0.30, 7000: 0.18}, seed=5, pre=0.006,
                   early=[(0.0065, .30, -.5), (0.0112, .26, .6), (0.0171, .20, -.2),
                          (0.0237, .15, .35)], lowcut=180, highcut=6500)


def plate_ir(rt=1.9, seed=9):
    """A dark plate for glow."""
    return make_ir({200: rt * 0.85, 800: rt, 2500: rt * 0.75, 7000: rt * 0.35}, seed=seed,
                   pre=0.024, lowcut=260, highcut=5200)


def space(x, room=0.0, plate=0.0, rt=1.9, duck_low=True):
    """Loop-safe reverb sends (levels in linear gain)."""
    y = x.copy()
    src = periodic(lambda v: hp(v, 220), x) if duck_low else x
    if room:
        y += room * circ_conv(src, room_ir())
    if plate:
        y += plate * circ_conv(src, plate_ir(rt))
    return y


def finish(x, target, wow=4.0, top=12500, drive=0.9, seed=11):
    """Tape stage used on every music stem: gentle saturation, wow, soft top, set loudness."""
    y = x * db(-16.0 - lufs(x))
    y = sat(np.concatenate([y[-256:], y, y[:256]]), drive)[256:-256]
    y = tape(y, wow=wow, seed=seed)
    y = periodic(lambda v: hp(lp(v, top, 2), 32, 2), y)
    return y * db(target - lufs(y))
