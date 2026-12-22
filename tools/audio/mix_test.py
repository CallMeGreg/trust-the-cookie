"""Simulated play session at the suggested gains, plus a masking report.

    python mix_test.py out.wav

Dinner stems + rain on the window + room tone, five plates, a send-back, two lucky numbers, the
score count, the tension stem for the last cookie, the counter bell. For every sound it reports how
far it stands above the bed (music + ambience) in one-third-octave bands, full range and
high-passed at 250 Hz (a phone speaker).
"""
import json
import sys

from dsp import *  # noqa: F401,F403

MAN = json.load(open(os.path.join(OUT, "manifest.json")))["files"]
L = 60.0

E = []  # (seconds, file, extra dB)


def at(t, *names):
    for n in names:
        n, g = n if isinstance(n, tuple) else (n, 0.0)
        E.append((t, n, g))


def crack(t, k, snap, crumb, slide, hit=False):
    at(t, "snap_%d" % snap, "note_%d" % k, "crumble_%d" % crumb)
    if hit:
        at(t + .03, "hit_%d" % k)
    at(t + .10, "slip_slide_%d" % slide)
    at(t + .36, "slip_land")


def session():
    at(1.0, "plate_in")
    at(2.6, "select"); at(3.4, "deselect"); at(3.7, "select")
    crack(4.5, 1, 3, 1, 1)
    at(5.7, "box_open"); at(6.2, "box_drop"); at(6.9, "box_close"); at(7.6, "plate_out")
    at(8.7, "plate_in"); at(10.0, "tap"); at(10.8, "button"); at(11.4, "sendback")
    at(12.4, "plate_in"); at(13.7, "select")
    crack(14.5, 2, 1, 2, 2, hit=True)
    at(15.7, "plate_out"); at(16.7, "plate_in"); at(18.0, "select")
    crack(18.9, 3, 5, 3, 3)
    at(20.1, "charm_use"); at(21.7, "denied"); at(22.6, "plate_out"); at(23.5, "plate_in"); at(24.9, "select")
    crack(25.7, 4, 2, 1, 1, hit=True)
    at(27.0, "plate_out"); at(28.0, "plate_in"); at(29.5, "select")
    crack(31.2, 5, 4, 2, 2, hit=True)
    at(32.7, "score_tick_1"); at(33.05, "score_tick_2"); at(33.4, "score_tick_3")
    for i in range(1):
        at(33.75 + .96 * i, "count_loop")
    at(34.75, "score_chord_big"); at(37.0, "bell_counter")
    at(38.6, "paper_in"); at(39.4, "stamp"); at(40.2, "heat_up"); at(41.3, "level_up"); at(42.3, "cash")
    at(43.4, "paper_flip"); at(44.4, "button_primary"); at(45.0, "whoosh_soft")
    at(46.4, "curse_sting"); at(49.2, "tap"); at(50.0, "box_open")
    at(50.9, "big_crack_build"); at(52.7, "big_crack")
    at(54.2, "lucky_break")
    return sorted(E)


def load_file(n):
    e = MAN[n]
    x, _ = sf.read(os.path.join(OUT, e["file"]), always_2d=True)
    return (np.repeat(x, 2, 1) if x.shape[1] == 1 else x) * db(e["gain_db"])


def loop_to(x, n, start=0.0):
    x = np.roll(x, -secs(start), axis=0)
    return np.tile(x, (int(np.ceil(n / len(x))) + 1, 1))[:n]


BANDS = 1000 * 2.0 ** (np.arange(-9, 10) / 3.0)


def third_oct(x):
    """Energy in 1/3-octave bands with simple upward/downward spread of masking."""
    S = np.abs(np.fft.rfft(x * signal.windows.tukey(len(x), .16)[:, None], axis=0)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    p = np.array([S[(f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in BANDS]) + 1e-12
    k = np.arange(len(p))
    d = k[:, None] - k[None, :]
    spread = 10 ** (np.where(d >= 0, -4.0 * d, 9.0 * d) / 10)
    return 10 * np.log10(p), 10 * np.log10(spread @ p)


def report(events, bed, phone):
    f = (lambda x: hp(x, 250, 4)) if phone else (lambda x: x)
    b = f(bed)
    rows = []
    for t, n, g in events:
        x = f(load_file(n) * db(g))
        c = loud_curve(x, .125, .005)
        i = max(0, int(np.argmax(c)) * secs(.005) - secs(.125))
        w, pre = secs(.14), secs(.013)  # the taper ends before the onset, so attacks count fully
        i = min(i, max(0, len(x) - w))
        s = fit(np.concatenate([np.zeros((pre, 2)), x])[i:i + w], w)
        m = b[secs(t) + i - pre:secs(t) + i - pre + w]
        if len(m) < w:
            continue
        sp, _ = third_oct(s)
        _, mk = third_oct(m)
        snr = sp - mk
        k = BANDS >= (250 if phone else 125)
        rows.append((n, t, float(c.max()), momentary(m, .125), float(np.sort(snr[k])[-3:].mean()),
                     float(snr[k].max()), int(BANDS[k][np.argmax(snr[k])])))
    return rows


def main(out):
    n = secs(L)
    ev = session()
    music = sum(loop_to(load_file("table_" + s), n, 45.0) for s in ("keys", "bass", "drums", "vibes"))
    tens = loop_to(load_file("table_tension"), n, 45.0)
    tens = tens * env([(0, 0), (28.0, 0), (29.5, 1), (32.4, 1), (33.4, 0), (46.2, 0), (47.5, 1), (54.0, 1), (54.3, .3), (L, .3)], n)[:, None]
    amb = loop_to(load_file("amb_rain_window"), n) + loop_to(load_file("amb_diner"), n)
    duck = db(env([(0, 0), (54.15, 0), (54.3, -8), (57.0, -8), (58.6, 0), (L, 0)], n))[:, None]
    bed = (music + tens) * duck + amb
    fx = np.zeros((n, 2))
    for t, name, g in ev:
        add(fx, load_file(name), secs(t), db(g))
    y = bed + fx
    y = fade(y, .5, 1.5)
    print("bed: music %.1f, ambience %.1f LUFS | mix %.1f LUFS, %.1f dBTP | phone (HP 250) %.1f LUFS"
          % (lufs(music), lufs(amb), lufs(y), true_peak(y), lufs(hp(y, 250, 4))))
    k = np.argsort(-np.abs(y).max(1))
    hot = []
    for i in k[:40000]:
        if all(abs(i - j) > SR // 2 for j in hot):
            hot.append(i)
        if len(hot) == 6:
            break
    print("highest peaks:", ", ".join("%.2fs %.1f dB (bed %.1f)" % (i / SR, todb(np.abs(y[i]).max()), todb(np.abs(bed[i]).max())) for i in hot))
    a, b = report(ev, bed, False), report(ev, bed, True)
    print("SNR over the masked threshold of the bed: best 1/3-octave band, and mean of the best three")
    print("%-17s %5s | %6s %6s %6s %6s %5s | phone: %6s %6s" %
          ("sound", "t", "L125", "bed", "best", "top3", "Hz", "best", "top3"))
    seen = set()
    for p, q in zip(a, b):
        if p[0] in seen:
            continue
        seen.add(p[0])
        flag = " <-- weak" if min(p[4], q[4]) < 6 or min(p[5], q[5]) < 9 else ""
        print("%-17s %5.1f | %6.1f %6.1f %6.1f %6.1f %5d | %13.1f %6.1f%s" % (p[0], p[1], p[2], p[3], p[5], p[4], p[6], q[5], q[4], flag))
    sf.write(out, ceiling(y, -1.0), SR, subtype="PCM_16")
    print("wrote", out)
    return y, bed, fx


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(CACHE, "mix_test.wav"))
