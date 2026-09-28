extends Node

## Retail Audio Engine for "What Brings You In Today?" (WBYIT)
## Loads assets from res://data/audio_manifest.json with pooled SFX channels,
## unreliable GM-controlled store Muzak, ambient retail beds (fluorescent hum,
## wall clock, shopper chatter), random cart/scanner chaos, and "blibby blibbedy"
## formant voice blips for letter-by-letter dialogue.

signal muzak_state_changed(is_playing: bool, reason: String)

const MANIFEST_PATH := "res://data/audio_manifest.json"
const SFX_POOL_SIZE := 8

var _manifest: Dictionary = {}
var _stream_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()

# Pooled one-shot SFX players
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0

# Dedicated voice-blip player ("blibby blibbedy" typewriter speech)
var _voice_player: AudioStreamPlayer
var _last_voice_ms: int = 0
var _last_voice_clip_idx: int = -1

# Continuous ambience & Muzak decks
var _muzak_player: AudioStreamPlayer
var _hum_player: AudioStreamPlayer
var _clock_player: AudioStreamPlayer
var _chatter_light_player: AudioStreamPlayer
var _chatter_busy_player: AudioStreamPlayer

# Timers for GM Muzak forgetfulness & random retail chaos
var _gm_muzak_timer: Timer
var _chaos_timer: Timer

# Runtime state
var _shift_active: bool = false
var _muzak_on: bool = false
var _muzak_track_idx: int = 0
var _crowd_level: String = "light"


func _ready() -> void:
	_rng.randomize()
	if DisplayServer.get_name() == "headless":
		return
	_load_manifest()
	_setup_players()
	_setup_timers()
	# Automatically bring the Better Buy store floor to life on launch
	start_shift_audio("light")


func _load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("Sfx: audio_manifest.json not found at %s" % MANIFEST_PATH)
		return
	var text := FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		_manifest = parsed
	else:
		push_warning("Sfx: failed to parse %s" % MANIFEST_PATH)


func _setup_players() -> void:
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPool_%d" % i
		add_child(p)
		_sfx_pool.append(p)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoiceBlipPlayer"
	add_child(_voice_player)

	_muzak_player = AudioStreamPlayer.new()
	_muzak_player.name = "MuzakPlayer"
	_muzak_player.finished.connect(_on_muzak_track_finished)
	add_child(_muzak_player)

	_hum_player = _make_loop_player("FluorescentHumPlayer")
	_clock_player = _make_loop_player("ClockTickPlayer")
	_chatter_light_player = _make_loop_player("ChatterLightPlayer")
	_chatter_busy_player = _make_loop_player("ChatterBusyPlayer")


func _make_loop_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.finished.connect(func():
		if _shift_active and p.stream != null:
			p.play()
	)
	add_child(p)
	return p


func _setup_timers() -> void:
	_gm_muzak_timer = Timer.new()
	_gm_muzak_timer.one_shot = true
	_gm_muzak_timer.timeout.connect(_on_gm_muzak_check)
	add_child(_gm_muzak_timer)

	_chaos_timer = Timer.new()
	_chaos_timer.one_shot = true
	_chaos_timer.timeout.connect(_on_ambient_chaos_tick)
	add_child(_chaos_timer)


func _get_stream(path: String, want_loop: bool = false) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is AudioStream:
		if want_loop and res is AudioStreamOggVorbis:
			res.loop = true
		_stream_cache[path] = res
		return res
	return null


func _next_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	var p := _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % SFX_POOL_SIZE
	return p


func play_sfx(sfx_id: String, pitch_jitter: float = 0.0, volume_offset_db: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sfx_table: Dictionary = _manifest.get("sfx", {})
	if not sfx_table.has(sfx_id):
		return
	var entry: Dictionary = sfx_table[sfx_id]
	var stream := _get_stream(str(entry.get("path", "")))
	if stream == null:
		return
	var p := _next_sfx_player()
	p.stream = stream
	p.volume_db = float(entry.get("volume_db", -12.0)) + volume_offset_db
	p.pitch_scale = 1.0 + (_rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	p.play()


# ==============================================================================
# SHIFT AMBIENCE & FLAKY GM MUZAK SYSTEM
# ==============================================================================

func start_shift_audio(crowd_level: String = "light") -> void:
	if DisplayServer.get_name() == "headless":
		return
	_shift_active = true
	var amb: Dictionary = _manifest.get("ambience", {})

	_start_ambience_bed(_hum_player, amb.get("fluorescent_hum", {}))
	_start_ambience_bed(_clock_player, amb.get("clock_tick", {}))
	_start_ambience_bed(_chatter_light_player, amb.get("chatter_light", {}))
	_start_ambience_bed(_chatter_busy_player, amb.get("chatter_busy", {}))

	set_crowd_level(crowd_level)

	# Roll whether the GM actually remembered to turn on the store sound system today
	var cfg: Dictionary = _manifest.get("gm_muzak_config", {})
	var start_prob := float(cfg.get("start_on_probability", 0.55))
	var start_on := _rng.randf() < start_prob
	set_muzak_enabled(start_on, false, "shift_start_on" if start_on else "gm_forgot")

	_schedule_gm_muzak_check()
	_schedule_chaos_event()


func stop_shift_audio() -> void:
	_shift_active = false
	if _gm_muzak_timer:
		_gm_muzak_timer.stop()
	if _chaos_timer:
		_chaos_timer.stop()
	for p in [_muzak_player, _hum_player, _clock_player, _chatter_light_player, _chatter_busy_player]:
		if p:
			p.stop()
	_muzak_on = false


func _start_ambience_bed(player: AudioStreamPlayer, entry: Dictionary) -> void:
	if player == null or entry.is_empty():
		return
	var stream := _get_stream(str(entry.get("path", "")), true)
	if stream == null:
		return
	player.stream = stream
	player.volume_db = float(entry.get("volume_db", -20.0))
	if not player.playing:
		player.play()


func set_crowd_level(level: String) -> void:
	## Adjusts shopper chatter & wall-clock prominence: "dead", "light", or "busy"
	_crowd_level = level
	if DisplayServer.get_name() == "headless":
		return
	var amb: Dictionary = _manifest.get("ambience", {})
	var light_base := float(amb.get("chatter_light", {}).get("volume_db", -17.0))
	var busy_base := float(amb.get("chatter_busy", {}).get("volume_db", -15.0))
	var clock_base := float(amb.get("clock_tick", {}).get("volume_db", -20.0))

	var target_light := -60.0
	var target_busy := -60.0
	var target_clock := clock_base

	match level:
		"dead":
			target_light = light_base - 14.0
			target_busy = -60.0
			target_clock = clock_base + 4.0  # Eerie quiet makes the wall clock louder
		"busy":
			target_light = light_base - 6.0
			target_busy = busy_base
			target_clock = clock_base - 6.0
		_: # "light"
			target_light = light_base
			target_busy = -60.0
			target_clock = clock_base

	var tw := create_tween().set_parallel(true)
	if _chatter_light_player:
		tw.tween_property(_chatter_light_player, "volume_db", target_light, 1.4)
	if _chatter_busy_player:
		tw.tween_property(_chatter_busy_player, "volume_db", target_busy, 1.4)
	if _clock_player:
		tw.tween_property(_clock_player, "volume_db", target_clock, 1.4)


func set_muzak_enabled(enabled: bool, with_pa_click: bool = true, reason: String = "manual") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var changed := (_muzak_on != enabled)
	_muzak_on = enabled
	var tracks: Array = _manifest.get("muzak", [])
	if enabled and tracks.size() > 0:
		if with_pa_click:
			play_sfx("muzak_pa_click_on")
		_muzak_track_idx = _rng.randi() % tracks.size()
		_play_current_muzak_track(with_pa_click)
	else:
		if with_pa_click and changed:
			play_sfx("muzak_pa_click_off")
		if _muzak_player and _muzak_player.playing:
			_muzak_player.stop()
	if changed or reason.begins_with("shift_start") or reason == "gm_forgot":
		muzak_state_changed.emit(_muzak_on, reason)


func toggle_muzak() -> void:
	set_muzak_enabled(not _muzak_on, true, "manual_toggle")


func is_muzak_playing() -> bool:
	return _muzak_on


func _play_current_muzak_track(fade_in: bool = false) -> void:
	var tracks: Array = _manifest.get("muzak", [])
	if tracks.is_empty() or _muzak_player == null:
		return
	var entry: Dictionary = tracks[_muzak_track_idx % tracks.size()]
	var stream := _get_stream(str(entry.get("path", "")), false)
	if stream == null:
		return
	var target_db := float(entry.get("volume_db", -16.0))
	_muzak_player.stream = stream
	if fade_in:
		_muzak_player.volume_db = -36.0
		_muzak_player.play()
		var tw := create_tween()
		tw.tween_property(_muzak_player, "volume_db", target_db, 1.2)
	else:
		_muzak_player.volume_db = target_db
		_muzak_player.play()


func _on_muzak_track_finished() -> void:
	if not _shift_active or not _muzak_on:
		return
	var tracks: Array = _manifest.get("muzak", [])
	if tracks.size() > 1:
		_muzak_track_idx = (_muzak_track_idx + 1) % tracks.size()
	_play_current_muzak_track(false)


func _schedule_gm_muzak_check() -> void:
	if not _shift_active or _gm_muzak_timer == null:
		return
	var cfg: Dictionary = _manifest.get("gm_muzak_config", {})
	var lo := float(cfg.get("gm_remember_check_min_sec", 35.0))
	var hi := float(cfg.get("gm_remember_check_max_sec", 75.0))
	_gm_muzak_timer.start(_rng.randf_range(lo, hi))


func _on_gm_muzak_check() -> void:
	if not _shift_active:
		return
	var cfg: Dictionary = _manifest.get("gm_muzak_config", {})
	if not _muzak_on:
		if _rng.randf() < float(cfg.get("gm_remember_probability", 0.45)):
			set_muzak_enabled(true, true, "gm_remembered")
	else:
		if _rng.randf() < float(cfg.get("gm_accidentally_kill_probability", 0.12)):
			set_muzak_enabled(false, true, "pa_cut_out")
	_schedule_gm_muzak_check()


# ==============================================================================
# RANDOM RETAIL AMBIENT CHAOS (Rolling Carts, Crashes, Scanner Beeps, PA Chimes)
# ==============================================================================

func _schedule_chaos_event() -> void:
	if not _shift_active or _chaos_timer == null:
		return
	var cfg: Dictionary = _manifest.get("ambient_chaos_config", {})
	var lo := float(cfg.get("min_interval_sec", 8.0))
	var hi := float(cfg.get("max_interval_sec", 22.0))
	if _crowd_level == "busy":
		lo *= 0.65
		hi *= 0.65
	elif _crowd_level == "dead":
		lo *= 1.6
		hi *= 1.6
	_chaos_timer.start(_rng.randf_range(lo, hi))


func _on_ambient_chaos_tick() -> void:
	if not _shift_active:
		return
	var weights: Dictionary = _manifest.get("ambient_chaos_config", {}).get("weights", {})
	var total := 0.0
	for v in weights.values():
		total += float(v)
	var roll := _rng.randf() * maxf(total, 0.001)
	var acc := 0.0
	var chosen := "cart_roll"
	for k in weights.keys():
		acc += float(weights[k])
		if roll <= acc:
			chosen = str(k)
			break

	var dist_db := _rng.randf_range(-5.0, 1.5)
	match chosen:
		"cart_roll":
			play_cart_roll(dist_db)
		"scanner_beep":
			play_scanner_beep(dist_db)
		"cart_crash_cart":
			play_cart_crash_cart(dist_db)
		"cart_crash_shelf":
			play_cart_crash_shelf(dist_db)
		"pa_chime":
			play_pa_chime(dist_db)

	_schedule_chaos_event()


# ==============================================================================
# DIALOGUE VOICE BLIPS ("blibby blibbedy" — Expressive Formant Syllables)
# ==============================================================================

func play_voice_blip(voice_id: String = "shopper_mid", ch: String = "") -> void:
	## Call as each character appears in a dialogue box.
	## Automatically skips whitespace/punctuation and throttles into a natural
	## "blibby blibbedy" syllable cadence rather than per-letter alphabet sounds.
	if DisplayServer.get_name() == "headless" or _voice_player == null:
		return
	if not ch.is_empty():
		var trimmed := ch.strip_edges()
		if trimmed.is_empty() or trimmed in [".", ",", "!", "?", ":", ";", "-", "\"", "'", "(", ")", "…"]:
			return
	var voices: Dictionary = _manifest.get("voices", {})
	var profile: Dictionary = voices.get(voice_id, voices.get("shopper_mid", {}))
	if profile.is_empty():
		return

	var now_ms := Time.get_ticks_msec()
	var min_interval := int(profile.get("min_interval_ms", 56))
	if now_ms - _last_voice_ms < min_interval:
		return
	_last_voice_ms = now_ms

	var clips: Array = profile.get("clips", [])
	if clips.is_empty():
		return
	var idx := _rng.randi() % clips.size()
	if clips.size() > 1 and idx == _last_voice_clip_idx:
		idx = (idx + 1) % clips.size()
	_last_voice_clip_idx = idx

	var stream := _get_stream(str(clips[idx]))
	if stream == null:
		return
	var jitter := float(profile.get("pitch_jitter", 0.06))
	_voice_player.stream = stream
	_voice_player.volume_db = float(profile.get("volume_db", -11.0))
	_voice_player.pitch_scale = 1.0 + _rng.randf_range(-jitter, jitter)
	_voice_player.play()


func voice_for_speaker(speaker_name: String) -> String:
	var s := speaker_name.to_upper()
	if "DALE" in s:
		return "dale"
	if "MOD" in s or "MANAGER" in s or "GM" in s:
		return "mod"
	if "PLAYER" in s or "HOST" in s or "YOU" in s:
		return "player"
	if "KAREN" in s or "DEVIL" in s or "ANGRY" in s:
		return "karen"
	var shopper_voices := ["shopper_low", "shopper_mid", "shopper_high"]
	return shopper_voices[abs(s.hash()) % shopper_voices.size()]


# ==============================================================================
# PUBLIC SFX API (100% Backwards-Compatible + Expanded Retail Foley)
# ==============================================================================

func play_door_open() -> void:
	play_sfx("door_whoosh_open", 0.04)


func play_door_close() -> void:
	play_sfx("door_whoosh_close", 0.04)


func play_door_chime() -> void:
	# Automatic sliding doors whoosh open + retail chime, then doors slide shut
	play_door_open()
	play_sfx("door_chime", 0.015)
	if is_inside_tree():
		get_tree().create_timer(2.1).timeout.connect(func():
			if is_inside_tree():
				play_door_close()
		)


func play_walkie() -> void:
	play_sfx("walkie_chirp", 0.03)


func play_walkie_urgent() -> void:
	play_sfx("walkie_urgent", 0.02)


func play_walkie_roger() -> void:
	play_sfx("walkie_roger", 0.03)


func play_confirm() -> void:
	play_sfx("ui_confirm", 0.02)


func play_wrong() -> void:
	play_sfx("ui_wrong", 0.03)


func play_click() -> void:
	play_sfx("ui_click", 0.05)


func play_ambush_sting() -> void:
	play_sfx("ambush_sting", 0.02)


func play_cart_roll(volume_offset_db: float = 0.0) -> void:
	var id := "cart_roll_1" if _rng.randf() < 0.5 else "cart_roll_2"
	play_sfx(id, 0.08, volume_offset_db)


func play_cart_crash_cart(volume_offset_db: float = 0.0) -> void:
	play_sfx("cart_crash_cart", 0.08, volume_offset_db)


func play_cart_crash_shelf(volume_offset_db: float = 0.0) -> void:
	play_sfx("cart_crash_shelf", 0.06, volume_offset_db)


func play_scanner_beep(volume_offset_db: float = 0.0) -> void:
	play_sfx("scanner_beep", 0.02, volume_offset_db)


func play_pa_chime(volume_offset_db: float = 0.0) -> void:
	play_sfx("pa_chime", 0.01, volume_offset_db)
