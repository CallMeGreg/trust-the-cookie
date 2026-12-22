"""Build every audio asset of the game and game/assets/audio/manifest.json.

    python fetch_sources.py     # once: CC0 sources into the cache (about 0.5 GB)
    python build.py             # everything, about two minutes
    python build.py sfx         # or: music, ambience, sfx, manifest
    python check.py             # format, silence, peak, tuning, loop and sync checks
    python mix_test.py          # simulated play session + masking report

Needs numpy, scipy, soundfile (libsndfile with Vorbis) and pyloudnorm.
"""
import json
import os
import sys

from dsp import *  # noqa: F401,F403

MUSIC = {  # name: (module, bpm, bars, beats per bar, use)
    "table_keys": ("music_table", 84, 32, 4, "table stem: Breakfast and up"),
    "table_bass": ("music_table", 84, 32, 4, "table stem: Lunch and up"),
    "table_drums": ("music_table", 84, 32, 4, "table stem: Dinner"),
    "table_vibes": ("music_table", 84, 32, 4, "table stem: Dinner"),
    "table_tension": ("music_table", 84, 32, 4, "table stem: fade in over 1-2 s for the last cookie and cursed days"),
    "title": ("music_theme", 72, 24, 4, "title screen, main theme"),
    "shop": ("music_shop", 105, 32, 4, "shop between days"),
    "dawn": ("music_theme", 75, 18, 4, "run won; resolves the title theme"),
}

# Suggested playback gain in dB, checked with mix_test.py. Files are mastered so most need none.
GAIN = {
    "table_keys": -5, "table_bass": -5, "table_drums": -5, "table_vibes": -5, "table_tension": -5,
    "title": -1, "shop": -5, "dawn": -1,
    "amb_diner": -9, "amb_rain_window": -9, "amb_rain_heavy": -10, "amb_fog": -5, "amb_dawn": -2,
    "thunder_1": -3, "thunder_2": -4,
}

USE = {
    "snap": "cookie crack, random without repeats; pitch_scale 0.97-1.03 is safe (not tuned)",
    "crumble": "crumbs, start with the snap",
    "note": "ladder note for the Nth cookie of the meal, start with the snap",
    "hit": "lucky number, start 20-40 ms after the snap",
    "score_tick": "Base, Pattern, Ticket land",
    "score_chord": "the total lands", "score_chord_big": "the total clears the day",
    "count_loop": "number roll-up, stop with a 30 ms fade",
    "bell_counter": "day cleared", "lucky_break": "five lucky numbers; duck music by 8 dB for 3 s",
    "heat_up": "a number heats up", "level_up": "a pattern levels up", "stamp": "stamp on the check",
    "cash": "pay lands", "day_lost": "stop the music with it, keep the rain and raise it by about 8 dB",
    "curse_sting": "curse revealed (bell deliberately 20 cents off Cb5)", "on_the_house": "the kitchen covers the rest",
    "run_won": "run won; crossfade into dawn.ogg from 5 s",
    "tap": "generic tap", "select": "cookie previewed", "deselect": "preview dropped",
    "button": "secondary button", "button_primary": "primary button",
    "slip_slide": "ticket slip slides out, about 100 ms after the snap", "slip_land": "slip lands in its slot",
    "plate_in": "plate served", "plate_out": "plate cleared", "sendback": "plate sent back",
    "box_open": "To-Go Box opens", "box_close": "To-Go Box closes", "box_drop": "cookie boxed",
    "paper_in": "check or panel slides in", "paper_flip": "page or tab", "tear": "paper tear", "pen": "handwriting",
    "charm_use": "charm used", "buy": "bought", "sell": "sold", "denied": "not allowed",
    "whoosh_soft": "screen transition",
    "big_crack_build": "loop while a sealed cookie is held; raise volume and pitch_scale 1.0-1.25 with progress",
    "big_crack": "sealed cookie breaks", "wax_break": "rare seal breaks", "foil_tear": "ancient foil tears",
    "amb_diner": "room tone, always on indoors", "amb_rain_window": "days 1-3", "amb_fog": "days 4-6",
    "amb_rain_heavy": "days 7-9", "amb_dawn": "days 10-12 and victory", "thunder": "days 7-9, every 40-90 s",
}
NAMES = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]


def note_name(hz):
    m = int(round(69 + 12 * np.log2(hz / 440.0)))
    return NAMES[m % 12] + str(m // 12 - 1)


def usage(name):
    base = name.rstrip("0123456789").rstrip("_") if name[-1].isdigit() else name
    return USE.get(name) or USE.get(base, "")


def path(name, ext):
    return os.path.join(OUT, name + ext)


def build_music():
    for mod in sorted({v[0] for v in MUSIC.values()}):
        want = [k for k, v in MUSIC.items() if v[0] == mod]
        for name, x in __import__(mod).render(want).items():
            write_ogg(path(name, ".ogg"), x, 6.0)
            print("  %-16s %7.3f s" % (name, len(x) / SR), flush=True)


def build_ambience():
    import ambience
    for name, x in ambience.render().items():
        write_ogg(path(name, ".ogg"), x, 5.0)
        print("  %-16s %7.3f s" % (name, len(x) / SR), flush=True)


def build_sfx():
    import sfx
    for name, x in sfx.build().items():
        write_wav(path(name, ".wav"), x, loop=sfx.REG[name]["loop"])
    print("  %d sound effects" % len(sfx.REG))


def manifest():
    import sfx
    meta = sfx.REG
    files = {}
    for f in sorted(os.listdir(OUT)):
        name, ext = os.path.splitext(f)
        if ext not in (".wav", ".ogg"):
            continue
        x, _ = sf.read(os.path.join(OUT, f), always_2d=True)
        e = {"file": f, "duration_s": round(len(x) / SR, 3), "samples": len(x), "channels": x.shape[1]}
        if name in MUSIC:
            mod, bpm, bars, beats, use = MUSIC[name]
            e.update(category="music", loop=True, lufs=round(lufs(x), 1), bpm=bpm, bars=bars, beats_per_bar=beats,
                     key="Bb minor / Db major" if name == "title" else "Db major", use=use)
        elif ext == ".ogg":
            loop = name.startswith("amb_")
            e.update(category="ambience" if loop else "weather", loop=loop, lufs=round(lufs(x), 1), use=usage(name))
        else:
            m = meta[name]
            x = x[:, 0]
            e.update(category=m["cat"], loop=m["loop"], loudness_125ms=round(momentary(np.stack([x, x], 1), .125), 1), use=usage(name))
            if m["tuned"]:
                e.update(tuned_hz=round(float(m["tuned"]), 1), tuned_note=note_name(m["tuned"]))
        e["true_peak_dbtp"] = round(true_peak(x), 1)
        e["gain_db"] = GAIN.get(name, 0)
        files[name] = e
    full = sum(sf.read(path(n, ".ogg"), always_2d=True)[0] for n in MUSIC if n.startswith("table_") and n != "table_tension")
    doc = {
        "about": "Trust the Cookie audio. Generated by tools/audio/build.py; sources in art/PROVENANCE_audio.md.",
        "sample_rate": SR,
        "key": "Db major (A = 440 Hz). Title leans on the relative Bb minor.",
        "ladder": {"notes": ["Eb5", "F5", "Ab5", "Bb5", "Db6"],
                   "rule": "Every table chord contains or accepts these five notes, so a crack fits at any moment."},
        "godot": {
            "loops": "Entries with loop=true need loop enabled at import (wav: edit/loop_mode=Forward, ogg: loop=true). "
                     "Leave bpm and beat_count at 0 so the full file is the loop.",
            "table_stems": "AudioStreamSynchronized with the five table_*.ogg; all have exactly the same sample count. "
                           "Mute a stem with -80 dB (set_sync_stream_volume), never by stopping it.",
            "master": "Put an AudioEffectHardLimiter (ceiling -1 dB) on Master: a crack, note, bell and music chord can coincide.",
            "gain_db": "Suggested volume_db per file with all buses at 0 dB. Music and SFX buses stay free for the options menu.",
        },
        "loudness": "lufs = integrated. loudness_125ms = loudest 125 ms on the LUFS scale with the mono file on both speakers.",
        "table_full_mix_lufs": round(lufs(full), 1),
        "table_full_mix_true_peak_dbtp": round(true_peak(full), 1),
        "files": files,
    }
    with open(path("manifest", ".json"), "w") as h:
        json.dump(doc, h, indent=1)
        h.write("\n")
    size = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) / 1e6
    print("  %d files, %.1f MB, Dinner mix %.1f LUFS / %.1f dBTP" % (len(files), size, doc["table_full_mix_lufs"],
                                                                      doc["table_full_mix_true_peak_dbtp"]))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    steps = {"sfx": build_sfx, "ambience": build_ambience, "music": build_music, "manifest": manifest}
    todo = sys.argv[1:] or list(steps)
    for k in todo:
        print(k, flush=True)
        steps[k]()
    if "manifest" not in todo:
        manifest()
