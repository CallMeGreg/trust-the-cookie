"""Acceptance checks for game/assets/audio: format, silence, peaks, tuning, loops, stem sync.

    python check.py
"""
import json
import sys

from dsp import *  # noqa: F401,F403


def main():
    man = json.load(open(os.path.join(OUT, "manifest.json")))["files"]
    bad, stems, size = [], set(), 0
    levels = {}
    for name, e in man.items():
        path = os.path.join(OUT, e["file"])
        info = sf.info(path)
        size += os.path.getsize(path)
        x, sr = sf.read(path, always_2d=True)

        def need(ok, what):
            if not ok:
                bad.append("%s: %s" % (e["file"], what))
        need(sr == SR, "sample rate %d" % sr)
        need(len(x) == e["samples"], "manifest is stale")
        tp = true_peak(x)
        if path.endswith(".wav"):
            need(info.subtype == "PCM_16" and x.shape[1] == 1, "not 16-bit mono")
            need(tp <= -2.95, "true peak %.1f" % tp)
            if not e["loop"]:
                lead = 1000 * np.argmax(np.abs(x[:, 0]) > db(-50)) / SR
                need(lead < 5, "leading silence %.1f ms" % lead)
                need(np.abs(x[-1]).max() < db(-50), "does not end in silence")
            if e.get("tuned_hz"):
                y = x[secs(.35):, 0] if name in ("heat_up", "on_the_house", "run_won", "level_up", "buy", "sell") else x[:, 0]
                f = f0_near(y, e["tuned_hz"], 60)
                c = 1200 * np.log2(f / e["tuned_hz"])
                need(abs(c) < 12, "%.0f cents off %s" % (c, e["tuned_note"]))
            levels.setdefault(e["category"], []).append(e["loudness_125ms"])
        else:
            need(x.shape[1] == 2, "not stereo")
            need(tp <= -2.0, "true peak %.1f" % tp)
        if e["loop"]:
            y = np.concatenate([x[-SR:], x[:SR]])
            step = np.abs(np.diff(y, axis=0)).max(1)
            need(step[SR - 1] <= np.percentile(step, 99.7) + 1e-4, "step at the loop point")
        if name.startswith("table_"):
            stems.add(len(x))
    if len(stems) != 1:
        bad.append("table stems differ in length: %s" % stems)
    print("%d files, %.1f MB, table stems %s samples" % (len(man), size / 1e6, stems))
    print("125 ms loudness by category:", {k: "%.1f..%.1f" % (min(v), max(v)) for k, v in levels.items()})
    for b in bad:
        print("  FAIL " + b)
    print("OK" if not bad else "%d problems" % len(bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
