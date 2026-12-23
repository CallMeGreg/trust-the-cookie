extends Node
## All sound. Effects come from a small pool of players; the table music is one set of synchronized stems whose layers fade
## in as the day goes on, so the score thickens from Breakfast to Dinner without ever restarting.

const FOLDER := "res://assets/audio/"
const VOICES := 14
const STEMS: PackedStringArray = ["table_keys", "table_bass", "table_drums", "table_vibes", "table_tension"]
const SILENT := -80.0

## For tests that run far faster than real time. The engine frees a player's old volume two frames after a change, and at
## thousands of frames per second its audio thread may still be reading it, which crashes. At playing speed that cannot happen.
var silent := false

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _music := AudioStreamPlayer.new()
var _music_old := AudioStreamPlayer.new()
var _stems: AudioStreamSynchronized
var _music_name := ""
var _layers := {}
var _beds := {}  # ambience name -> player
var _roll := AudioStreamPlayer.new()
var _squeeze := AudioStreamPlayer.new()
var _gains := {}
var _hushed := false
var _cue := 0  # delayed sounds belong to a cue; skipping ahead drops the ones still waiting


func _ready() -> void:
	for bus: String in ["Music", "Ambience", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effects"
		add_child(p)
		_voices.append(p)
	for p: AudioStreamPlayer in [_music, _music_old]:
		p.bus = &"Music"
		add_child(p)
	for p: AudioStreamPlayer in [_roll, _squeeze]:
		p.bus = &"Effects"
		add_child(p)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	_load_gains()
	App.settings.changed.connect(func(key: String) -> void: if key in ["sound", "music"]: _apply_volumes())
	_apply_volumes()


## Per-file gains chosen by ear and measurement live next to the audio in manifest.json.
func _load_gains() -> void:
	if not FileAccess.file_exists(FOLDER + "manifest.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "manifest.json"))
	if parsed is Dictionary:
		for name: String in parsed.get("files", {}):
			_gains[name] = float(parsed.files[name].get("gain_db", 0.0))


func _gain(name: String) -> float:
	return _gains.get(name, 0.0)


func _apply_volumes() -> void:
	var sound: float = App.settings.values.sound
	var music: float = App.settings.values.music
	_set_bus("Effects", sound)
	_set_bus("Ambience", sound * 0.9)
	_set_bus("Music", music)


func _set_bus(bus: String, level: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, level <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(level * level, 0.0001)))


func _stream(name: String, loop := false) -> AudioStream:
	if silent:
		return null
	if not _streams.has(name):
		var s: AudioStream = null
		for extension: String in [".wav", ".ogg"]:
			if ResourceLoader.exists(FOLDER + name + extension):
				s = load(FOLDER + name + extension)
				break
		if s is AudioStreamOggVorbis:
			s.loop = loop
		elif s is AudioStreamWAV:  # whatever loop points the file itself brings along
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
			if loop:
				s.loop_end = int(s.get_length() * s.mix_rate)
		_streams[name] = s
	return _streams[name]


# --- Effects ----------------------------------------------------------------------------------------------------------

func play(name: String, gain := 0.0, pitch := 1.0, delay := 0.0) -> void:
	var s := _stream(name)
	if s == null or _hushed:
		return
	if delay > 0.0:
		var cue := _cue
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if cue == _cue:
				play(name, gain, pitch))
		return
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.volume_db = gain + float(_gains.get(name, 0.0))
	p.pitch_scale = pitch
	p.play()


## While a skipped animation runs to its end, every sound along the way would land at once. Silence them.
func hush(on: bool) -> void:
	_hushed = on
	if on:
		_cue += 1


func hushed() -> bool:
	return _hushed


## One of several recordings, never pitched exactly the same twice.
func play_any(name: String, count: int, gain := 0.0, spread := 0.04, delay := 0.0) -> void:
	play("%s_%d" % [name, 1 + randi() % count], gain, 1.0 + randf_range(-spread, spread), delay)


## Each cookie in a meal is one note higher; a lucky one rings a small bell on top.
func crack(index: int, hit: bool) -> void:
	var was := _hushed
	_hushed = false  # the crack is never skipped
	play_any("snap", 5)
	play("note_%d" % (index + 1), 0.0, 1.0, 0.03)
	play_any("crumble", 3, 0.0, 0.08, 0.05)
	if hit:
		play("hit_%d" % (index + 1), 0.0, 1.0, 0.07)
	_hushed = was


## The total counting up.
func roll(on: bool) -> void:
	_sustain(_roll, "count_loop", on, true)


## A sealed cookie under strain: once, and only for as long as it is held.
func squeeze(on: bool) -> void:
	_sustain(_squeeze, "big_crack_build", on, false)


func _sustain(p: AudioStreamPlayer, name: String, on: bool, loop: bool) -> void:
	if not on:
		p.stop()
		return
	p.stream = _stream(name, loop)
	p.volume_db = _gain(name)
	if p.stream:
		p.play()


# --- Music ------------------------------------------------------------------------------------------------------------

func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var out := _music
	_music = _music_old
	_music_old = out
	var fade := create_tween().set_parallel()
	fade.tween_property(out, "volume_db", SILENT, 1.2)
	fade.chain().tween_callback(out.stop)
	if name == "":
		return
	var s: AudioStream = _table_stems() if name == "table" else _stream(name, name != "dawn")
	if s == null or silent:
		return
	_music.stream = s
	_music.volume_db = SILENT
	_music.play()
	fade.parallel().tween_property(_music, "volume_db", float(_gains.get(name, 0.0)), 1.0)


func _table_stems() -> AudioStream:
	if _stems == null:
		_stems = AudioStreamSynchronized.new()
		_stems.stream_count = STEMS.size()
		for i in STEMS.size():
			_stems.set_sync_stream(i, _stream(STEMS[i], true))
			_layers[i] = _gain(STEMS[i]) if i == 0 else SILENT
			_stems.set_sync_stream_volume(i, _layers[i])
	return _stems


## Breakfast is keys alone, Lunch adds bass, Dinner the whole band. `tense` is for cursed days and last cookies.
func table_layers(meal: int, tense: bool) -> void:
	_table_stems()
	var playing := [true, meal >= 1, meal >= 2, meal >= 2, tense]
	var want := range(STEMS.size()).map(func(i: int) -> float: return _gain(STEMS[i]) if playing[i] else SILENT)
	for i in STEMS.size():
		if is_equal_approx(_layers[i], want[i]):
			continue
		var from: float = _layers[i]
		_layers[i] = want[i]
		var step := func(k: float) -> void: _stems.set_sync_stream_volume(i, linear_to_db(maxf(lerpf(db_to_linear(from), db_to_linear(want[i]), k), 0.0001)))
		create_tween().tween_method(step, 0.0, 1.0, 2.0)


## Music steps back while something important sounds.
func duck(db := -5.0, seconds := 1.2) -> void:
	var bus := AudioServer.get_bus_index("Music")
	var home := linear_to_db(maxf(pow(App.settings.values.music, 2.0), 0.0001))
	var step := func(v: float) -> void: AudioServer.set_bus_volume_db(bus, home + v)
	var t := create_tween()
	t.tween_method(step, 0.0, db, 0.12)
	t.tween_interval(seconds)
	t.tween_method(step, db, 0.0, 0.8)


# --- Room and weather -------------------------------------------------------------------------------------------------

func ambience(day: int) -> void:
	var want := {"amb_diner": 0.0}
	if day <= 3:
		want["amb_rain_window"] = 0.0
	elif day <= 6:
		want["amb_fog"] = 0.0
	elif day <= 9:
		want["amb_rain_heavy"] = 0.0
	set_beds(want)


func set_beds(want: Dictionary, seconds := 1.5) -> void:
	for name: String in _beds.keys():
		if not want.has(name):
			var old: AudioStreamPlayer = _beds[name]
			_beds.erase(name)
			var t := create_tween()
			t.tween_property(old, "volume_db", SILENT, seconds)
			t.tween_callback(old.queue_free)
	for name: String in want:
		if not _beds.has(name):
			var s := _stream(name, true)
			if s == null:
				continue
			var p := AudioStreamPlayer.new()
			p.bus = &"Ambience"
			p.stream = s
			p.volume_db = SILENT
			add_child(p)
			p.play()
			_beds[name] = p
		create_tween().tween_property(_beds[name], "volume_db", want[name] + float(_gains.get(name, 0.0)), seconds)
