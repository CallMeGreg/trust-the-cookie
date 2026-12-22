# Audio build

Python scripts that make everything in `game/assets/audio/` from CC0 recordings and synthesis.

```
python fetch_sources.py   # once: sources into the cache, pinned and hash-checked (about 0.5 GB)
python build.py           # all files plus manifest.json, about 2 minutes
python check.py           # format, silence, peak, tuning, loop and sync checks
python mix_test.py out.wav  # simulated play session and masking report
```

Needs Python 3.12 with numpy, scipy, soundfile and pyloudnorm. The cache is
`~/Library/Caches/trust-the-cookie/audio-work`, or `$TTC_AUDIO_CACHE`.

| Script | Content |
|---|---|
| `music_table.py` | five synchronized table stems, 32 bars, 84 BPM |
| `music_theme.py` | title and dawn (one tune, two harmonizations) |
| `music_shop.py` | shop |
| `sfx.py` | all WAV effects; levels per category at the top |
| `ambience.py` | rooms, weather, thunder |
| `instruments.py`, `score.py`, `dsp.py` | samplers, score engine, DSP and metering |
| `sources.json` | every source file with revision and SHA-256 |

Sources and licenses: `art/PROVENANCE_audio.md`.
