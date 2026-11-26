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

# Dedicated outdoor closing Cart-Lot audio decks
var _lot_wind_player: AudioStreamPlayer
var _cart_single_loop_player: AudioStreamPlayer
var _cart_stack_loop_player: AudioStreamPlayer
var _cart_squeak_loop_player: AudioStreamPlayer
var _runaway_cart_loop_player: AudioStreamPlayer

# Timers for GM Muzak forgetfulness & random retail chaos
var _gm_muzak_timer: Timer
var _chaos_timer: Timer

# Runtime state
var _shift_active: bool = false
var _cart_lot_active: bool = false
var _manifest_reloaded_for_lot: bool = false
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

	_lot_wind_player = _make_lot_loop_player("NightLotWindPlayer")
	_cart_single_loop_player = _make_lot_loop_player("CartSingleLoopPlayer")
	_cart_stack_loop_player = _make_lot_loop_player("CartStackLoopPlayer")
	_cart_squeak_loop_player = _make_lot_loop_player("CartSqueakLoopPlayer")
	_runaway_cart_loop_player = _make_lot_loop_player("RunawayCartLoopPlayer")


func _make_loop_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.finished.connect(func() -> void:
		if _shift_active and p.stream != null:
			p.play()
	)
	add_child(p)
	return p


func _make_lot_loop_player(node_name: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = node_name
	p.finished.connect(func() -> void:
		if _cart_lot_active and p.stream != null:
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
	if not path.begins_with("res://assets/") or (".." in path):
		return null
	var clean_path: String = path.simplify_path()
	if not clean_path.begins_with("res://assets/"):
		return null
	var cache_key: String = clean_path + ("#loop" if want_loop else "")
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream

	var res: AudioStream = null
	if ResourceLoader.exists(clean_path):
		var loaded: Resource = load(clean_path)
		if loaded is AudioStream:
			res = (loaded.duplicate() as AudioStream) if want_loop else (loaded as AudioStream)
	elif FileAccess.file_exists(clean_path):
		if clean_path.to_lower().ends_with(".wav"):
			res = _load_raw_wav_file(clean_path)
		elif clean_path.to_lower().ends_with(".ogg"):
			res = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(clean_path))

	if res != null:
		if want_loop and res is AudioStreamOggVorbis:
			var ogg: AudioStreamOggVorbis = res as AudioStreamOggVorbis
			ogg.loop = true
		elif want_loop and res is AudioStreamWAV:
			var wav: AudioStreamWAV = res as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var is_16bit: bool = (wav.format == AudioStreamWAV.FORMAT_16_BITS)
			var bytes_per_frame: int = maxi(1, (2 if is_16bit else 1) * (2 if wav.stereo else 1))
			wav.loop_end = int(wav.data.size() / bytes_per_frame)
		_stream_cache[cache_key] = res
		return res
	return null


func _load_raw_wav_file(res_path: String) -> AudioStreamWAV:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null
	var channels: int = 1
	var sample_rate: int = 44100
	var bits_per_sample: int = 16
	var pcm_data: PackedByteArray = PackedByteArray()
	var pos: int = 12
	var total_len: int = bytes.size()
	while pos + 8 <= total_len:
		var chunk_id: String = bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size: int = int(bytes.decode_u32(pos + 4))
		var data_start: int = pos + 8
		if chunk_id == "fmt " and data_start + 16 <= total_len:
			channels = maxi(1, int(bytes.decode_u16(data_start + 2)))
			sample_rate = maxi(8000, int(bytes.decode_u32(data_start + 4)))
			bits_per_sample = int(bytes.decode_u16(data_start + 14))
		elif chunk_id == "data" and data_start < total_len:
			var end_idx: int = mini(total_len, data_start + chunk_size)
			pcm_data = bytes.slice(data_start, end_idx)
			break
		pos = data_start + chunk_size + (chunk_size % 2)
	if pcm_data.is_empty():
		return null
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS if bits_per_sample >= 16 else AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = (channels >= 2)
	stream.data = pcm_data
	return stream


func _next_sfx_player() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	for p in _sfx_pool:
		if not p.playing:
			return p
	var p := _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % SFX_POOL_SIZE
	return p


func _resolve_audio_entry(key: String, want_ambience_first: bool = false) -> Dictionary:
	var amb_table: Dictionary = _manifest.get("ambience", {})
	var sfx_table: Dictionary = _manifest.get("sfx", {})
	if want_ambience_first and amb_table.has(key):
		var a_val: Dictionary = amb_table[key]
		return a_val
	if sfx_table.has(key):
		var s_val: Dictionary = sfx_table[key]
		return s_val
	if amb_table.has(key):
		var a_val2: Dictionary = amb_table[key]
		return a_val2
	if not _manifest_reloaded_for_lot:
		_manifest_reloaded_for_lot = true
		_load_manifest()
		amb_table = _manifest.get("ambience", {})
		sfx_table = _manifest.get("sfx", {})
		if want_ambience_first and amb_table.has(key):
			var ar: Dictionary = amb_table[key]
			return ar
		if sfx_table.has(key):
			var sr: Dictionary = sfx_table[key]
			return sr
		if amb_table.has(key):
			var ar2: Dictionary = amb_table[key]
			return ar2
	# Candidate direct paths if manifest has not been updated yet
	var candidates: Array[String] = [
		"res://assets/audio/sfx/%s.wav" % key,
		"res://assets/audio/sfx/%s.ogg" % key,
		"res://assets/audio/ambience/%s.ogg" % key,
		"res://assets/audio/ambience/%s.wav" % key
	]
	for cand in candidates:
		if ResourceLoader.exists(cand) or FileAccess.file_exists(cand):
			return {"path": cand, "volume_db": -13.0}
	return {}


func play_sfx(sfx_id: String, pitch_jitter: float = 0.0, volume_offset_db: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var entry: Dictionary = _resolve_audio_entry(sfx_id, false)
	if entry.is_empty():
		return
	var stream: AudioStream = _get_stream(str(entry.get("path", "")))
	if stream == null:
		return
	var p: AudioStreamPlayer = _next_sfx_player()
	if p == null:
		return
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

	if _chatter_light_player == null and _chatter_busy_player == null and _clock_player == null:
		return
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


# ==============================================================================
# OUTDOOR CLOSING CART-LOT MULTI-LAYERED AUDIO ENGINE
# ==============================================================================

func start_cart_lot_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Pause indoor chatter/Muzak & retail timers while outside in the dark lot
	stop_shift_audio()
	_cart_lot_active = true

	var wind_entry: Dictionary = _resolve_audio_entry("night_lot_wind", true)
	if not wind_entry.is_empty() and _lot_wind_player != null:
		var wind_stream: AudioStream = _get_stream(str(wind_entry.get("path", "")), true)
		if wind_stream != null:
			_lot_wind_player.stream = wind_stream
			_lot_wind_player.volume_db = float(wind_entry.get("volume_db", -15.5))
			_lot_wind_player.pitch_scale = 1.0
			if not _lot_wind_player.playing:
				_lot_wind_player.play()

	_prime_lot_loop_deck(_cart_single_loop_player, "cart_roll_loop_single", "cart_roll_1")
	_prime_lot_loop_deck(_cart_stack_loop_player, "cart_roll_loop_stack", "cart_roll_2")
	_prime_lot_loop_deck(_cart_squeak_loop_player, "cart_squeak_10yr_loop", "")
	_prime_lot_loop_deck(_runaway_cart_loop_player, "cart_roll_loop_stack", "cart_roll_loop_single")


func _prime_lot_loop_deck(player: AudioStreamPlayer, primary_key: String, fallback_key: String) -> void:
	if player == null:
		return
	var entry: Dictionary = _resolve_audio_entry(primary_key, false)
	if entry.is_empty() and not fallback_key.is_empty():
		entry = _resolve_audio_entry(fallback_key, false)
	if entry.is_empty():
		return
	var stream: AudioStream = _get_stream(str(entry.get("path", "")), true)
	if stream == null:
		return
	player.stream = stream
	player.volume_db = -55.0
	player.pitch_scale = 1.0
	if player.playing:
		player.stop()


func stop_cart_lot_audio(resume_indoor: bool = true) -> void:
	_cart_lot_active = false
	var lot_players: Array[AudioStreamPlayer] = [
		_lot_wind_player,
		_cart_single_loop_player,
		_cart_stack_loop_player,
		_cart_squeak_loop_player,
		_runaway_cart_loop_player
	]
	for p in lot_players:
		if p != null and p.playing:
			p.stop()
	if resume_indoor and DisplayServer.get_name() != "headless" and not _shift_active:
		start_shift_audio(_crowd_level)


func update_cart_push_audio(
	speed_ratio: float,
	total_held_carts: int,
	has_10yr_cart: bool,
	runaway_speed_ratio: float
) -> void:
	if DisplayServer.get_name() == "headless" or not _cart_lot_active:
		return
	var spd: float = clampf(speed_ratio, 0.0, 1.0)
	var runaway_spd: float = clampf(runaway_speed_ratio, 0.0, 1.0)

	# 1. Single cart caster/frame rolling bed: -42 dB stopped -> -11 dB moving, pitch 0.80 -> 1.24
	if _cart_single_loop_player != null and _cart_single_loop_player.stream != null:
		if total_held_carts >= 1 and spd > 0.015:
			if not _cart_single_loop_player.playing:
				_cart_single_loop_player.volume_db = -42.0
				_cart_single_loop_player.play()
			var target_single_db: float = lerpf(-42.0, -11.0, spd)
			var target_single_pitch: float = lerpf(0.80, 1.24, spd)
			_cart_single_loop_player.volume_db = lerpf(_cart_single_loop_player.volume_db, target_single_db, 0.22)
			_cart_single_loop_player.pitch_scale = lerpf(_cart_single_loop_player.pitch_scale, target_single_pitch, 0.22)
		else:
			if _cart_single_loop_player.playing:
				_cart_single_loop_player.volume_db = lerpf(_cart_single_loop_player.volume_db, -42.0, 0.25)
				_cart_single_loop_player.pitch_scale = lerpf(_cart_single_loop_player.pitch_scale, 0.80, 0.25)
				if total_held_carts <= 0 and _cart_single_loop_player.volume_db <= -41.0:
					_cart_single_loop_player.stop()

	# 2. Multi-cart wire-basket & wheel-train clatter: silent at 1 cart, -20 dB at 2 -> -6.5 dB at 6+
	if _cart_stack_loop_player != null and _cart_stack_loop_player.stream != null:
		if total_held_carts >= 2 and spd > 0.02:
			if not _cart_stack_loop_player.playing:
				_cart_stack_loop_player.volume_db = -44.0
				_cart_stack_loop_player.play()
			var stack_t: float = clampf(float(total_held_carts - 2) / 4.0, 0.0, 1.0)
			var full_stack_db: float = lerpf(-20.0, -6.5, stack_t)
			var target_stack_db: float = lerpf(-38.0, full_stack_db, spd)
			var target_stack_pitch: float = lerpf(0.90, 1.18, clampf(spd * 0.72 + stack_t * 0.28, 0.0, 1.0))
			_cart_stack_loop_player.volume_db = lerpf(_cart_stack_loop_player.volume_db, target_stack_db, 0.20)
			_cart_stack_loop_player.pitch_scale = lerpf(_cart_stack_loop_player.pitch_scale, target_stack_pitch, 0.20)
		else:
			if _cart_stack_loop_player.playing:
				_cart_stack_loop_player.volume_db = lerpf(_cart_stack_loop_player.volume_db, -52.0, 0.28)
				if _cart_stack_loop_player.volume_db <= -48.0:
					_cart_stack_loop_player.stop()

	# 3. 10-Yr ancient cart wobbly squeaky wheel loop
	if _cart_squeak_loop_player != null and _cart_squeak_loop_player.stream != null:
		if has_10yr_cart and spd > 0.08:
			if not _cart_squeak_loop_player.playing:
				_cart_squeak_loop_player.volume_db = -36.0
				_cart_squeak_loop_player.play()
			var target_sq_db: float = lerpf(-21.0, -10.5, spd)
			var target_sq_pitch: float = lerpf(0.92, 1.24, spd)
			_cart_squeak_loop_player.volume_db = lerpf(_cart_squeak_loop_player.volume_db, target_sq_db, 0.22)
			_cart_squeak_loop_player.pitch_scale = lerpf(_cart_squeak_loop_player.pitch_scale, target_sq_pitch, 0.22)
		else:
			if _cart_squeak_loop_player.playing:
				_cart_squeak_loop_player.volume_db = lerpf(_cart_squeak_loop_player.volume_db, -52.0, 0.30)
				if _cart_squeak_loop_player.volume_db <= -48.0:
					_cart_squeak_loop_player.stop()

	# 4. Runaway unattended cart accelerating downhill in the dark
	if _runaway_cart_loop_player != null and _runaway_cart_loop_player.stream != null:
		if runaway_spd > 0.05:
			if not _runaway_cart_loop_player.playing:
				_runaway_cart_loop_player.volume_db = -38.0
				_runaway_cart_loop_player.play()
			var target_run_db: float = lerpf(-26.0, -8.5, runaway_spd)
			var target_run_pitch: float = lerpf(0.88, 1.34, runaway_spd)
			_runaway_cart_loop_player.volume_db = lerpf(_runaway_cart_loop_player.volume_db, target_run_db, 0.22)
			_runaway_cart_loop_player.pitch_scale = lerpf(_runaway_cart_loop_player.pitch_scale, target_run_pitch, 0.22)
		else:
			if _runaway_cart_loop_player.playing:
				_runaway_cart_loop_player.volume_db = lerpf(_runaway_cart_loop_player.volume_db, -52.0, 0.28)
				if _runaway_cart_loop_player.volume_db <= -48.0:
					_runaway_cart_loop_player.stop()


func _play_lot_sfx_or_fallback(primary_id: String, fallback_id: String, pitch_jitter: float = 0.04, volume_offset_db: float = 0.0) -> void:
	var entry: Dictionary = _resolve_audio_entry(primary_id, false)
	if not entry.is_empty():
		play_sfx(primary_id, pitch_jitter, volume_offset_db)
	elif not fallback_id.is_empty():
		play_sfx(fallback_id, pitch_jitter, volume_offset_db)


func play_cart_nest_clunk(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("cart_nest_clunk", "cart_crash_cart", 0.05, volume_offset_db)


func play_cart_mismatch_clang(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("cart_mismatch_clang", "cart_crash_shelf", 0.06, volume_offset_db)


func play_curb_hop(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("curb_hop_thud", "cart_roll_1", 0.05, volume_offset_db)


func play_car_dent_alarm(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("car_dent_alarm", "ambush_sting", 0.02, volume_offset_db)


func play_firelane_screech(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("tires_screech_firelane", "cart_crash_shelf", 0.03, volume_offset_db)


func play_car_horn(volume_offset_db: float = 0.0) -> void:
	_play_lot_sfx_or_fallback("car_horn_impatient", "ui_wrong", 0.04, volume_offset_db)
