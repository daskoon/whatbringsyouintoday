extends Node

signal mode_changed(new_mode: String)
signal campaign_phase_changed(new_phase: String)
signal cutscene_requested(scene_id: String)
signal walkie_received(entry: Dictionary)
signal walkie_floor_query_updated()
signal walkie_floor_query_resolved(query_data: Dictionary)
signal walkie_open_requested()
signal state_updated()
signal task_updated()
signal ask_floor_walkie_requested()

var departments: Array = []
var customers_pool: Array = []
var ambushes_pool: Array = []
var management_tasks: Array = []
var intro_scenes_by_id: Dictionary = {}
var tutorial_pools: Dictionary = {}

const TOTAL_STORE_CARTS: int = 25
const MAX_TRAINWRECK_STRIKES: int = 3
const MVP_FLOOR_WALKING_ENABLED: bool = false

const CART_TYPE_LABELS: Dictionary = {
	"flatbed_tv": "Flatbed TV Cart",
	"half_kid": "Half-Flat + Kid Basket Cart",
	"blue_modern": "Modern Blue Full Cart",
	"full_5yr": "5-Yr Fleet Full Cart",
	"full_10yr": "10-Yr Ancient Full Cart"
}

const CART_TYPE_SPRITES: Dictionary = {
	"flatbed_tv": "res://assets/carts/cart_flatbed_tv.png",
	"half_kid": "res://assets/carts/cart_half_kid.png",
	"blue_modern": "res://assets/carts/cart_blue_modern.png",
	"full_5yr": "res://assets/carts/cart_full_5yr.png",
	"full_10yr": "res://assets/carts/cart_full_10yr.png"
}

# Campaign & Core Shift State ("TITLE", "CUTSCENE", "PODIUM", "FLOOR", "CART_LOT")
var campaign_phase: String = "TITLE"
var active_cutscene_id: String = ""
var mode: String = "TITLE"
var current_room: String = "store_pickup"
var current_day: int = 1 # 1 -> OCT 15, 2 -> OCT 16, 3 -> OCT 17
var current_night_index: int = 1
var calendar_label: String = "OCT 15"
var shift_minutes: int = 600 # 10:00 AM
var _clock_accum: float = 0.0
var _day_cart_pull_accum: float = 0.0
var _closing_triggered_today: bool = false

# Dale & Guided Training Flags (Dale 100% GONE on Day 3+)
var dale_at_podium: bool = false
var leave_desk_locked: bool = false
var tutorial_safe_mode: bool = false
var day3_opening_pending: bool = false
var phase_routed_count: int = 0
var phase_target_customers: int = 0

# Persistent 25-Cart Store Ledger & Daytime "Mario Mushroom" Alibi Carts
var carts_in_vestibule: int = 15
var _alibi_carts_banked_today: int = 0
var pushing_day_cart: bool = false
var pushing_day_cart_type: String = ""
var room_stray_carts: Dictionary = {}

# Rigged Host KPI ("The Quit Role": impossible to raise while planted at the front door)
var sales_per_hour: int = 0

# Progressive retail stress grey-hair aging tier (0 = fresh, 1 = grey1, 2 = grey2)
var player_aging_stage: int = 0

# Modular HR "Three Trainwrecks" Write-Up Ledger
var trainwreck_strikes: int = 0
var trainwreck_history: Array[Dictionary] = []

const CustomerDNAScript: Script = preload("res://scripts/customer_dna.gd")

# Podium / Customer state
var customer_index: int = 0
var appearance_roll_counter: int = 0
var active_customer: Dictionary = {}
var customer_relationships: Dictionary = {}
var served_customer_returns: Dictionary = {}
var ungreeted_walk_ins: int = 0
var routed_correct: int = 0
var routed_wrong: int = 0
var tasks_completed: int = 0
var csat_score: int = 100
var _last_crowd_level: String = "light"

# Unattended podium escalation while player is on the floor (shoppers walk straight past ungreeted)
var unattended_seconds: float = 0.0
var _unattended_stage: int = 0
var _unattended_csat_lost_this_trip: int = 0
var _ungreeted_walk_accum: float = 0.0

# Management task (Cover Store Pickup for frustrated regular Rachel, Day 3+ solo)
var pickup_task_active: bool = false
var pickup_task_done: bool = false
var _pickup_triggered: bool = false

# Voluntary fetch mission ("Wait here, I'll go grab it myself")
# Stages: "", "CHECK_SHELF", "CHECK_WAREHOUSE", "HAS_ITEM"
var fetch_stage: String = ""
var fetch_item_name: String = ""
var fetch_target_room: String = ""
var fetch_customer: Dictionary = {}

# Floor ambushes already triggered this shift
var triggered_ambushes: Dictionary = {}

# Walkie-talkie feed & live delayed floor response state
var walkie_log: Array = []
var pending_podium_query: Dictionary = {}
var walkie_waiting_response: bool = false
var walkie_wait_remaining: float = 0.0
var walkie_wait_total: float = 0.0
var _walkie_query_token: int = 0
var _pending_radio_reply: Dictionary = {}
var _ptt_status_cycle_idx: int = 0

# Safe runtime texture cache (supports both imported StreamTextures & fresh unimported PNGs)
var _texture_cache: Dictionary = {}


func _ready() -> void:
	_load_json_data()
	calendar_label = get_day_calendar_label(current_day)
	carts_in_vestibule = get_day_baseline_vestibule_carts(current_day)
	_spawn_daytime_stray_carts()
	if not Sfx.muzak_state_changed.is_connected(_on_muzak_state_changed):
		Sfx.muzak_state_changed.connect(_on_muzak_state_changed)


func get_day_calendar_label(day_num: int) -> String:
	match day_num:
		1:
			return "OCT 15"
		2:
			return "OCT 16"
		_:
			return "OCT 17"


func get_day_baseline_vestibule_carts(day_num: int) -> int:
	match day_num:
		1:
			return 19 # Night 1: 6 carts out
		2:
			return 15 # Night 2: 10 carts out
		_:
			return 10 # Night 3: 15 carts out


func get_day_floor_min_carts(day_num: int) -> int:
	return mini(TOTAL_STORE_CARTS - 1, get_day_baseline_vestibule_carts(day_num) + _alibi_carts_banked_today)


func get_cart_type_label(cart_type: String) -> String:
	return str(CART_TYPE_LABELS.get(cart_type, "Shopping Cart"))


func get_cart_type_sprite_path(cart_type: String) -> String:
	return str(CART_TYPE_SPRITES.get(cart_type, "res://assets/carts/cart_blue_modern.png"))


func _spawn_daytime_stray_carts() -> void:
	room_stray_carts = {
		"store_pickup": {"type": "half_kid", "pos": Vector2(960, 445)},
		"portable_audio": {"type": "blue_modern", "pos": Vector2(330, 485)},
		"computers": {"type": "full_5yr", "pos": Vector2(965, 470)},
		"home_theater": {"type": "flatbed_tv", "pos": Vector2(365, 320)}
	}


# ==============================================================================
# DEVSEC (7.6): SAFE ASSET LOADING & STRICT JSON SCHEMA VALIDATION
# ==============================================================================

func safe_load_texture(path: String, fallback: String = "") -> Texture2D:
	var tex: Texture2D = _try_safe_load_texture(path)
	if tex != null:
		return tex
	if not fallback.is_empty() and fallback != path:
		return _try_safe_load_texture(fallback)
	return null


func _try_safe_load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not path.begins_with("res://assets/") or ".." in path:
		push_warning("ShiftState: rejected non-whitelisted texture path '%s'" % path)
		return null
	var clean: String = path.simplify_path()
	if not clean.begins_with("res://assets/"):
		push_warning("ShiftState: rejected traversal texture path '%s'" % path)
		return null
	if _texture_cache.has(clean):
		return _texture_cache[clean] as Texture2D
	if ResourceLoader.exists(clean):
		var res: Resource = load(clean)
		if res is Texture2D:
			_texture_cache[clean] = res
			return res as Texture2D
	# Support freshly generated res://assets/*.png files before Godot Editor generates .import
	if FileAccess.file_exists(clean):
		var img: Image = Image.new()
		if img.load(ProjectSettings.globalize_path(clean)) == OK and not img.is_empty():
			var tex: ImageTexture = ImageTexture.create_from_image(img)
			_texture_cache[clean] = tex
			return tex
	return null


func _asset_exists(path: String) -> bool:
	return path.begins_with("res://assets/") and not (".." in path) and (
		ResourceLoader.exists(path) or FileAccess.file_exists(path)
	)


func get_player_portrait(expr: String = "neutral") -> String:
	var safe_expr: String = expr.strip_edges().to_lower()
	if safe_expr.is_empty():
		safe_expr = "neutral"
	if player_aging_stage > 0:
		var aged_expr: String = "res://assets/portraits/player_grey%d_%s.png" % [player_aging_stage, safe_expr]
		if _asset_exists(aged_expr):
			return aged_expr
		var aged_neutral: String = "res://assets/portraits/player_grey%d_neutral.png" % player_aging_stage
		if _asset_exists(aged_neutral):
			return aged_neutral
	var base_expr: String = "res://assets/portraits/player_%s.png" % safe_expr
	if _asset_exists(base_expr):
		return base_expr
	return "res://assets/portraits/player_neutral.png"


func get_intro_scene_data(scene_id: String) -> Dictionary:
	if intro_scenes_by_id.has(scene_id) and intro_scenes_by_id[scene_id] is Dictionary:
		return (intro_scenes_by_id[scene_id] as Dictionary).duplicate(true)
	return {}


func get_tutorial_pool(pool_key: String) -> Array:
	if tutorial_pools.has(pool_key) and tutorial_pools[pool_key] is Array:
		return (tutorial_pools[pool_key] as Array).duplicate(true)
	return []


func _load_json_data() -> void:
	departments.clear()
	customers_pool.clear()
	ambushes_pool.clear()
	management_tasks.clear()
	intro_scenes_by_id.clear()
	tutorial_pools.clear()

	if FileAccess.file_exists("res://data/customers.json"):
		var cfile: FileAccess = FileAccess.open("res://data/customers.json", FileAccess.READ)
		if cfile != null:
			var parsed: Variant = JSON.parse_string(cfile.get_as_text())
			if parsed is Dictionary:
				var pdict: Dictionary = parsed as Dictionary
				var raw_depts: Variant = pdict.get("departments", [])
				if raw_depts is Array:
					for d in raw_depts:
						if d is String and not str(d).is_empty():
							departments.append(str(d))
				var raw_custs: Variant = pdict.get("customers", [])
				if raw_custs is Array:
					for c in raw_custs:
						if c is Dictionary and (c as Dictionary).has("id") and (c as Dictionary).has("greeting"):
							customers_pool.append(c as Dictionary)
			else:
				push_warning("ShiftState: malformed JSON in res://data/customers.json")

	if FileAccess.file_exists("res://data/floor_events.json"):
		var efile: FileAccess = FileAccess.open("res://data/floor_events.json", FileAccess.READ)
		if efile != null:
			var parsed_e: Variant = JSON.parse_string(efile.get_as_text())
			if parsed_e is Dictionary:
				var edict: Dictionary = parsed_e as Dictionary
				var raw_ambushes: Variant = edict.get("ambushes", [])
				if raw_ambushes is Array:
					for a in raw_ambushes:
						if a is Dictionary and (a as Dictionary).has("id") and ((a as Dictionary).get("choices", []) is Array):
							ambushes_pool.append(a as Dictionary)
				var raw_tasks: Variant = edict.get("management_tasks", [])
				if raw_tasks is Array:
					for t in raw_tasks:
						if t is Dictionary and (t as Dictionary).has("id"):
							management_tasks.append(t as Dictionary)
			else:
				push_warning("ShiftState: malformed JSON in res://data/floor_events.json")

	if FileAccess.file_exists("res://data/story/intro_manifest.json"):
		var mfile: FileAccess = FileAccess.open("res://data/story/intro_manifest.json", FileAccess.READ)
		if mfile != null:
			var parsed_m: Variant = JSON.parse_string(mfile.get_as_text())
			if parsed_m is Dictionary:
				var mdict: Dictionary = parsed_m as Dictionary
				var raw_scenes: Variant = mdict.get("scenes", [])
				if raw_scenes is Array:
					for s in raw_scenes:
						if s is Dictionary:
							var sdict: Dictionary = s as Dictionary
							var sid: String = str(sdict.get("id", ""))
							if not sid.is_empty():
								intro_scenes_by_id[sid] = sdict
			else:
				push_warning("ShiftState: malformed JSON in res://data/story/intro_manifest.json")

	if FileAccess.file_exists("res://data/story/tutorial_customers.json"):
		var tfile: FileAccess = FileAccess.open("res://data/story/tutorial_customers.json", FileAccess.READ)
		if tfile != null:
			var parsed_t: Variant = JSON.parse_string(tfile.get_as_text())
			if parsed_t is Dictionary:
				var tdict: Dictionary = parsed_t as Dictionary
				for key_name in ["day1_dale_demo", "day1_break_solo", "day1_afternoon_coop", "day2_training"]:
					if tdict.get(key_name) is Array:
						tutorial_pools[key_name] = tdict.get(key_name)
			else:
				push_warning("ShiftState: malformed JSON in res://data/story/tutorial_customers.json")


# ==============================================================================
# UNIFIED DIEGETIC WALKIE QUERY & DELAYED FLOOR RESPONSE ENGINE
# ==============================================================================

func set_podium_walkie_query(query_data: Dictionary) -> void:
	_walkie_query_token += 1
	pending_podium_query = query_data.duplicate(true)
	pending_podium_query["token"] = _walkie_query_token
	pending_podium_query["status"] = "READY"
	walkie_floor_query_updated.emit()


func clear_podium_walkie_query() -> void:
	_walkie_query_token += 1
	pending_podium_query.clear()
	if walkie_waiting_response and str(_pending_radio_reply.get("kind", "")) == "podium_query":
		walkie_waiting_response = false
		walkie_wait_remaining = 0.0
		walkie_wait_total = 0.0
		_pending_radio_reply.clear()
	walkie_floor_query_updated.emit()


func start_podium_walkie_transmission(open_walkie_dialog: bool = true) -> bool:
	if pending_podium_query.is_empty() or str(pending_podium_query.get("status", "")) != "READY":
		return false
	if walkie_waiting_response:
		return false

	var ask_line: String = str(pending_podium_query.get(
		"ask_line",
		"Uh, hey floor, quick check from Host up front?"
	))
	var rep_sender: String = str(pending_podium_query.get("reply_sender", "FLOOR"))
	var rep_line: String = str(pending_podium_query.get("reply_line", "Copy Host!"))
	var q_token: int = int(pending_podium_query.get("token", _walkie_query_token))

	pending_podium_query["status"] = "WAITING"
	add_walkie("HOST", ask_line, "normal")

	var delay_sec: float = 1.8 if tutorial_safe_mode else 3.2
	walkie_waiting_response = true
	walkie_wait_total = delay_sec
	walkie_wait_remaining = delay_sec
	_pending_radio_reply = {
		"kind": "podium_query",
		"token": q_token,
		"sender": rep_sender,
		"text": rep_line,
		"level": "normal"
	}

	if open_walkie_dialog:
		walkie_open_requested.emit()
	walkie_floor_query_updated.emit()
	return true


func start_general_radio_check() -> bool:
	if walkie_waiting_response:
		return false

	var step: int = _ptt_status_cycle_idx
	_ptt_status_cycle_idx += 1

	var host_line: String = "Uh, hey floor, quick status check from the front podium?"
	if mode == "FLOOR":
		host_line = "Host on the floor, quick check on Channel 1?"
	add_walkie("HOST", host_line, "normal")

	var rep_sender: String = "COMPUTERS"
	var rep_line: String = "Copy Host, floor hears you."
	var rep_level: String = "normal"

	if tutorial_safe_mode:
		if dale_at_podium:
			rep_sender = "DALE"
			rep_line = "Walkie's loud and clear! Wait till a shopper asks where something is, then key the floor if you need an aisle."
		else:
			rep_sender = "COMPUTERS"
			rep_line = "Copy Host! Greet the next shopper at the podium and holler if you need an aisle check!"
	elif pickup_task_active and (step % 2 == 0):
		rep_sender = "STORE PICKUP"
		rep_line = "Rachel's still fuming right next to the twelve Tech Bench waiting chairs while our phones ring off the hook! Walk over and scan her order!"
		rep_level = "warn"
	elif fetch_stage == "CHECK_SHELF" and (step % 2 == 0):
		rep_sender = "COMPUTERS"
		rep_line = "You left the podium to grab a %s in %s?! Five bucks says closing crew never downstocked it." % [
			fetch_item_name,
			fetch_target_room.replace("_", " ").capitalize()
		]
	elif fetch_stage == "CHECK_WAREHOUSE" and (step % 2 == 0):
		rep_sender = "WAREHOUSE"
		rep_line = "Warehouse door's on the left side of Portable Audio. Dig the shrink-wrapped pallet by the baler and sprint back up front!"
		rep_level = "warn"
	elif mode == "FLOOR" and (step % 3 == 0):
		rep_sender = "MOD"
		rep_line = "Host, unless I called you to cover Pickup, stay planted at the front doors. Shoppers are walking right past the stand ungreeted!"
		rep_level = "warn"
	else:
		match step % 5:
			0:
				rep_sender = "COMPUTERS"
				rep_line = "Six of us covering a floor built for twenty, and half the crew is hiding behind endcaps on their phones. Keep 'em coming, Host."
			1:
				rep_sender = "TECH BENCH"
				rep_line = "Only two of us behind the counter and twelve people glaring from the waiting chairs... give check-ins a heads-up!"
				rep_level = "warn"
			2:
				rep_sender = "CH 01"
				rep_line = "[Static... GM didn't answer the walkie.]"
				rep_level = "warn"
			3:
				rep_sender = "WAREHOUSE"
				rep_line = "Heads up at the podium... two kids are racing a cart past Home Theater and MOD's prowling for Better Buy Card apps."
			_:
				rep_sender = "STORE PICKUP"
				rep_line = "Pickup phones will not stop ringing. If somebody ordered in the parking lot two minutes ago, tell 'em to wait for the Ready email!"

	var delay_sec: float = 1.4 if tutorial_safe_mode else 2.2
	walkie_waiting_response = true
	walkie_wait_total = delay_sec
	walkie_wait_remaining = delay_sec
	_pending_radio_reply = {
		"kind": "status_check",
		"token": _walkie_query_token,
		"sender": rep_sender,
		"text": rep_line,
		"level": rep_level
	}
	walkie_floor_query_updated.emit()
	return true


func _tick_walkie_wait(delta: float) -> void:
	if not walkie_waiting_response:
		return
	walkie_wait_remaining = maxf(0.0, walkie_wait_remaining - delta)
	if walkie_wait_remaining > 0.0:
		return

	walkie_waiting_response = false
	walkie_wait_total = 0.0
	var reply: Dictionary = _pending_radio_reply.duplicate(true)
	_pending_radio_reply.clear()

	var sender: String = str(reply.get("sender", "FLOOR"))
	var text: String = str(reply.get("text", "Copy Host."))
	var level: String = str(reply.get("level", "normal"))
	add_walkie(sender, text, level)
	Sfx.play_walkie_roger()

	if str(reply.get("kind", "")) == "podium_query":
		var r_token: int = int(reply.get("token", -1))
		if not pending_podium_query.is_empty() and int(pending_podium_query.get("token", -2)) == r_token:
			pending_podium_query["status"] = "ANSWERED"
			walkie_floor_query_resolved.emit(pending_podium_query.duplicate(true))
	walkie_floor_query_updated.emit()


# ==============================================================================
# EARLY DEMO CAMPAIGN FLOW (TITLE -> PROLOGUE -> DAY 1 -> DAY 2 -> DAY 3)
# ==============================================================================

func _reset_transient_shift_flags() -> void:
	active_customer = {}
	ungreeted_walk_ins = 0
	unattended_seconds = 0.0
	_unattended_stage = 0
	_unattended_csat_lost_this_trip = 0
	_ungreeted_walk_accum = 0.0
	_clock_accum = 0.0
	_day_cart_pull_accum = 0.0
	pushing_day_cart = false
	pushing_day_cart_type = ""
	pickup_task_active = false
	pickup_task_done = false
	_pickup_triggered = false
	fetch_stage = ""
	fetch_item_name = ""
	fetch_target_room = ""
	fetch_customer = {}
	_walkie_query_token += 1
	pending_podium_query.clear()
	walkie_waiting_response = false
	walkie_wait_remaining = 0.0
	walkie_wait_total = 0.0
	_pending_radio_reply.clear()


func start_intro_crawl() -> void:
	go_to_title()


func go_to_title() -> void:
	_reset_transient_shift_flags()
	dale_at_podium = false
	leave_desk_locked = true
	tutorial_safe_mode = false
	day3_opening_pending = false
	active_cutscene_id = ""
	campaign_phase = "TITLE"
	mode = "TITLE"
	Sfx.stop_cart_lot_audio(false)
	Sfx.stop_all_cutscene_audio(false)
	Sfx.stop_shift_audio()
	if Sfx.has_method("play_title_bgm"):
		Sfx.call("play_title_bgm")
	else:
		Sfx.play_cutscene_bgm("bgm_title_theme")
	mode_changed.emit("TITLE")
	campaign_phase_changed.emit("TITLE")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_new_game_prologue() -> void:
	csat_score = 100
	routed_correct = 0
	routed_wrong = 0
	tasks_completed = 0
	sales_per_hour = 0
	player_aging_stage = 0
	trainwreck_strikes = 0
	trainwreck_history.clear()
	customer_relationships.clear()
	served_customer_returns.clear()
	triggered_ambushes.clear()
	walkie_log.clear()
	customer_index = 0
	appearance_roll_counter = 1
	play_cutscene_id("scene_0_1_strike_three")


func play_cutscene_id(scene_id: String) -> void:
	_reset_transient_shift_flags()
	var sdata: Dictionary = get_intro_scene_data(scene_id)
	var phase_name: String = str(sdata.get("phase", "PROLOGUE_CRASH"))
	dale_at_podium = false
	leave_desk_locked = true
	tutorial_safe_mode = true
	day3_opening_pending = false
	active_cutscene_id = scene_id
	campaign_phase = phase_name
	mode = "CUTSCENE"
	mode_changed.emit("CUTSCENE")
	campaign_phase_changed.emit(campaign_phase)
	cutscene_requested.emit(scene_id)
	walkie_floor_query_updated.emit()
	state_updated.emit()


func on_cutscene_finished(scene_id: String, next_scene_id: String, _was_skipped: bool = false) -> void:
	match scene_id:
		"scene_0_1_strike_three":
			play_cutscene_id("scene_0_2_thirty_days_unpaid")
		"scene_0_2_thirty_days_unpaid":
			play_cutscene_id("scene_0_3_the_interview")
		"scene_0_3_the_interview":
			Sfx.stop_all_cutscene_audio(false)
			start_day1_shadow()
		"scene_1_4_day2_office_meeting":
			Sfx.stop_all_cutscene_audio(false)
			start_day2_solo_close()
		_:
			if not next_scene_id.is_empty() and intro_scenes_by_id.has(next_scene_id):
				var ndata: Dictionary = get_intro_scene_data(next_scene_id)
				if str(ndata.get("type", "")).begins_with("cutscene"):
					play_cutscene_id(next_scene_id)
					return
			Sfx.stop_all_cutscene_audio(false)
			start_day3_solo(true)


func start_day1_shadow() -> void:
	_reset_transient_shift_flags()
	current_day = 1
	current_night_index = 1
	calendar_label = get_day_calendar_label(1)
	shift_minutes = 750 # 12:30 PM (Player's 12:30-9:00 PM closing shift; Dale works 10:00-6:30 PM)
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(1)
	_spawn_daytime_stray_carts()

	dale_at_podium = true
	leave_desk_locked = true
	tutorial_safe_mode = true
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = maxi(3, get_tutorial_pool("day1_dale_demo").size())

	campaign_phase = "DAY_1_SHADOW"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"GM",
		"Afternoon team! Our new Closing Host just clocked in at twelve-thirty to shadow Dale up at the podium. Give 'em a hand on Channel 1!",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_1_SHADOW")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day1_break() -> void:
	_reset_transient_shift_flags()
	current_day = 1
	current_night_index = 1
	calendar_label = get_day_calendar_label(1)
	shift_minutes = 840 # 2:00 PM (Dale's 2:00-2:30 PM lunch break)
	_closing_triggered_today = false
	carts_in_vestibule = get_day_baseline_vestibule_carts(1)

	dale_at_podium = false
	leave_desk_locked = true
	tutorial_safe_mode = true
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = maxi(4, get_tutorial_pool("day1_break_solo").size())

	campaign_phase = "DAY_1_BREAK"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"COMPUTERS",
		"Dale's on his thirty-minute lunch till 2:30. Floor team's got your back on the walkie if you need an aisle check, rookie!",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_1_BREAK")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day1_afternoon() -> void:
	_reset_transient_shift_flags()
	current_day = 1
	current_night_index = 1
	calendar_label = get_day_calendar_label(1)
	shift_minutes = 870 # 2:30 PM (Dale returns from lunch; afternoon rush till Dale's 6:30 PM clock-out)
	_closing_triggered_today = false
	carts_in_vestibule = get_day_baseline_vestibule_carts(1)

	dale_at_podium = true
	leave_desk_locked = true
	tutorial_safe_mode = true
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = maxi(5, get_tutorial_pool("day1_afternoon_coop").size())

	campaign_phase = "DAY_1_AFTERNOON"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"DALE",
		"Back from lunch on Channel 1! Afternoon rush is picking up, trainee's taking lead at the front doors!",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_1_AFTERNOON")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day1_solo_close() -> void:
	_reset_transient_shift_flags()
	current_day = 1
	current_night_index = 1
	calendar_label = get_day_calendar_label(1)
	shift_minutes = 1110 # 6:30 PM (Dale's 10:00 AM - 6:30 PM shift ends; Player holds till 8:45 PM)
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(1)
	_spawn_daytime_stray_carts()

	dale_at_podium = false
	leave_desk_locked = not MVP_FLOOR_WALKING_ENABLED
	tutorial_safe_mode = false
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = 6

	campaign_phase = "DAY_1_SOLO_CLOSE"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"MOD",
		"6:30 PM: Dale's ten-to-six-thirty shift is wrapped. Hold the podium solo through the evening wave till 8:45, Host, then I'll cover the stand while you bring in the 6 carts outside.",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_1_SOLO_CLOSE")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day2_rhythm() -> void:
	_reset_transient_shift_flags()
	current_day = 2
	current_night_index = 2
	calendar_label = get_day_calendar_label(2)
	shift_minutes = 750 # 12:30 PM
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(2)
	_spawn_daytime_stray_carts()

	dale_at_podium = true
	leave_desk_locked = true
	tutorial_safe_mode = true
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = maxi(6, get_tutorial_pool("day2_training").size())

	campaign_phase = "DAY_2_RHYTHM"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"DALE",
		"Afternoon radio check! Day Two up at the front doors, trainee's driving the podium today!",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_2_RHYTHM")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day2_office_cutscene() -> void:
	current_day = 2
	current_night_index = 2
	calendar_label = get_day_calendar_label(2)
	shift_minutes = 1095 # 6:15 PM (15 minutes before Dale's 6:30 PM clock-out)
	play_cutscene_id("scene_1_4_day2_office_meeting")


func start_day2_solo_close() -> void:
	_reset_transient_shift_flags()
	current_day = 2
	current_night_index = 2
	calendar_label = get_day_calendar_label(2)
	shift_minutes = 1110 # 6:30 PM
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(2)
	_spawn_daytime_stray_carts()

	dale_at_podium = false
	leave_desk_locked = not MVP_FLOOR_WALKING_ENABLED
	tutorial_safe_mode = false
	day3_opening_pending = false
	phase_routed_count = 0
	phase_target_customers = 7

	campaign_phase = "DAY_2_SOLO_CLOSE"
	mode = "PODIUM"
	Sfx.start_shift_audio("light")
	add_walkie(
		"MOD",
		"6:30 PM: Dale's clocked out on his final Store 412 shift. Hold the front podium through evening traffic till 8:45 cart sweep, Host.",
		"normal"
	)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_2_SOLO_CLOSE")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func start_day3_solo(with_opening_bell: bool = true) -> void:
	_reset_transient_shift_flags()
	triggered_ambushes.clear()
	current_day = 3
	current_night_index = 3
	calendar_label = get_day_calendar_label(3)
	shift_minutes = 599 if with_opening_bell else 600
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(3)
	_spawn_daytime_stray_carts()

	# Day 3+: Dale is 100% GONE
	dale_at_podium = false
	leave_desk_locked = not MVP_FLOOR_WALKING_ENABLED
	tutorial_safe_mode = false
	day3_opening_pending = with_opening_bell
	phase_routed_count = 0
	phase_target_customers = 14

	campaign_phase = "DAY_3_SOLO"
	mode = "PODIUM"
	Sfx.start_shift_audio("dead" if with_opening_bell else "light")
	if not with_opening_bell:
		add_walkie(
			"MOD",
			"Doors are unlocked. Six of us on the floor today, two techs at Tech Bench, phones already ringing at Pickup. Stay planted at the podium and hand out those Better Buy Card flyers.",
			"normal"
		)
	mode_changed.emit("PODIUM")
	campaign_phase_changed.emit("DAY_3_SOLO")
	walkie_floor_query_updated.emit()
	task_updated.emit()
	state_updated.emit()


func check_solo_phase_closing_ready() -> bool:
	if tutorial_safe_mode or _closing_triggered_today:
		return false
	if campaign_phase in ["DAY_1_SOLO_CLOSE", "DAY_2_SOLO_CLOSE", "DAY_3_SOLO"]:
		if phase_target_customers > 0 and phase_routed_count >= phase_target_customers:
			if fetch_stage.is_empty() and not pickup_task_active:
				shift_minutes = 1245
				_closing_triggered_today = true
				start_cart_lot_night(-1)
				return true
	return false


# ==============================================================================
# SHIFT LOOP, SKELETON-CREW WALKIE ESCALATION & AMBIENT CROWD / MUZAK HOOKS
# ==============================================================================

func _process(delta: float) -> void:
	if mode in ["INTRO_CRAWL", "TITLE", "CUTSCENE"]:
		return

	_tick_walkie_wait(delta)

	if tutorial_safe_mode or day3_opening_pending:
		return

	# Realistic slow-burn shift clock: 1 in-game minute every 4 real seconds
	_clock_accum += delta
	if _clock_accum >= 4.0:
		_clock_accum -= 4.0
		if mode == "CART_LOT":
			if shift_minutes < 1259:
				shift_minutes += 1
		else:
			shift_minutes += 1
		state_updated.emit()

	# Daytime shopper cart drain vs. 8:45 PM closing cart trigger
	if mode != "CART_LOT":
		_day_cart_pull_accum += delta
		if _day_cart_pull_accum >= 52.0:
			_day_cart_pull_accum = 0.0
			var floor_min: int = get_day_floor_min_carts(current_day)
			if carts_in_vestibule > floor_min:
				carts_in_vestibule -= 1
				state_updated.emit()
		if shift_minutes >= 1245 and not _closing_triggered_today:
			_closing_triggered_today = true
			start_cart_lot_night(-1)
			return

	# When off-podium, track unattended desk tension & shoppers walking past ungreeted (zero Dale, solo floor!)
	if mode == "FLOOR":
		unattended_seconds += delta
		_ungreeted_walk_accum += delta
		if _ungreeted_walk_accum >= 14.0:
			_ungreeted_walk_accum = 0.0
			ungreeted_walk_ins += 1
			_update_crowd_audio()
			state_updated.emit()

		if unattended_seconds >= 10.0 and _unattended_stage < 1:
			_unattended_stage = 1
			if pickup_task_active:
				add_walkie("STORE PICKUP", "Appreciate you jogging over to cover Pickup, Host, but shoppers just walked right past the empty podium ungreeted. Make it snappy!", "warn")
			else:
				add_walkie("STORE PICKUP", "Uh, Host? People are walking right past the empty front podium into the store without anyone greeting them.", "warn")
		elif unattended_seconds >= 24.0 and _unattended_stage < 2:
			_unattended_stage = 2
			csat_score = maxi(0, csat_score - 5)
			_unattended_csat_lost_this_trip += 5
			add_walkie("WAREHOUSE", "Hey Host, Entrance Cam 1 shows shoppers strolling right past the empty stand into the aisles ungreeted. Did you get trapped in an aisle?", "urgent")
			state_updated.emit()
		elif unattended_seconds >= 40.0 and _unattended_stage < 3:
			_unattended_stage = 3
			csat_score = maxi(0, csat_score - 8)
			_unattended_csat_lost_this_trip += 8
			add_walkie("MOD", "Host, get back to the front podium IMMEDIATELY. Customers are walking straight past the stand ungreeted and leaving the front empty is how write-ups happen.", "urgent")
			state_updated.emit()


func _update_crowd_audio() -> void:
	if mode in ["INTRO_CRAWL", "TITLE", "CUTSCENE"]:
		return
	var level: String = "busy" if ungreeted_walk_ins >= 2 else ("dead" if ungreeted_walk_ins == 0 and active_customer.is_empty() else "light")
	if level != _last_crowd_level:
		_last_crowd_level = level
		Sfx.set_crowd_level(level)


func _on_muzak_state_changed(_is_playing: bool, reason: String) -> void:
	if mode in ["INTRO_CRAWL", "TITLE", "CUTSCENE", "CART_LOT"] or tutorial_safe_mode or day3_opening_pending:
		return
	match reason:
		"gm_forgot":
			var line: String = "Ten bucks says GM forgot to flip the ceiling PA rack on again. Nothing like raw fluorescent buzz and awkward eye contact."
			if walkie_log.size() <= 1 and is_inside_tree():
				get_tree().create_timer(2.4).timeout.connect(func() -> void:
					if is_inside_tree() and mode in ["PODIUM", "FLOOR"] and not tutorial_safe_mode:
						add_walkie("WAREHOUSE", line, "normal")
				)
			else:
				add_walkie("WAREHOUSE", line, "normal")
		"gm_remembered":
			add_walkie("COMPUTERS", "Whoa, ceiling speakers just clicked on. Guess GM finally stepped out of the back office and noticed the dead silence.", "normal")
		"pa_cut_out":
			add_walkie("WAREHOUSE", "Aaand somebody bumped the back-office amp rack again. RIP store playlist, back to fluorescent hum.", "normal")


func format_clock() -> String:
	var h24: int = int(shift_minutes / 60) % 24
	var mins: int = shift_minutes % 60
	var ampm: String = "AM" if h24 < 12 else "PM"
	var h12: int = h24 % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, mins, ampm]


func add_walkie(sender: String, text: String, level: String = "normal") -> void:
	var entry: Dictionary = {
		"time": format_clock(),
		"sender": sender,
		"text": text,
		"level": level
	}
	walkie_log.append(entry)
	if walkie_log.size() > 30:
		walkie_log.pop_front()
	if level == "urgent":
		Sfx.play_walkie_urgent()
	else:
		Sfx.play_walkie()
	walkie_received.emit(entry)


func get_pickup_task_data() -> Dictionary:
	if not management_tasks.is_empty():
		return management_tasks[0] as Dictionary
	return {}


func _attach_customer_dna_if_needed(cust: Dictionary) -> void:
	if not bool(cust.get("use_procedural_dna", false)):
		return
	var cid: String = str(cust.get("id", ""))
	if not cid.is_empty() and customer_relationships.has(cid):
		var rel: Variant = customer_relationships[cid]
		if rel is Dictionary and (rel as Dictionary).get("dna") is Dictionary:
			var cached_dna: Dictionary = ((rel as Dictionary).get("dna") as Dictionary).duplicate(true)
			if not cached_dna.is_empty():
				cust["dna"] = cached_dna
				if cached_dna.has("floor_sprite"):
					cust["floor_sprite"] = str(cached_dna.get("floor_sprite"))
				return
	appearance_roll_counter += 1
	var rolled_dna: Dictionary = CustomerDNAScript.call("roll_dna", appearance_roll_counter + current_day * 97) as Dictionary
	cust["dna"] = rolled_dna
	if rolled_dna.has("floor_sprite"):
		cust["floor_sprite"] = str(rolled_dna.get("floor_sprite"))


func get_next_customer() -> Dictionary:
	if customers_pool.is_empty():
		return {}
	if current_day >= 2 and phase_target_customers > 0 and phase_routed_count >= maxi(2, phase_target_customers - 2):
		for customer_value in customers_pool:
			if not (customer_value is Dictionary):
				continue
			var returning_customer: Dictionary = customer_value as Dictionary
			var returning_id: String = str(returning_customer.get("id", ""))
			if int(returning_customer.get("return_visit_day", -1)) != current_day:
				continue
			if served_customer_returns.has(returning_id) or not customer_relationships.has(returning_id):
				continue
			var return_copy: Dictionary = returning_customer.duplicate(true)
			return_copy["is_return_visit"] = true
			_attach_customer_dna_if_needed(return_copy)
			served_customer_returns[returning_id] = true
			active_customer = return_copy
			_update_crowd_audio()
			state_updated.emit()
			return return_copy

	var cust: Dictionary = (customers_pool[customer_index % customers_pool.size()] as Dictionary).duplicate(true)
	customer_index += 1
	_attach_customer_dna_if_needed(cust)
	active_customer = cust
	_update_crowd_audio()
	state_updated.emit()
	return cust


func get_customer_relationship(customer_id: String) -> Dictionary:
	var relationship: Variant = customer_relationships.get(customer_id, {})
	return (relationship as Dictionary).duplicate(true) if relationship is Dictionary else {}


func record_customer_relationship(customer: Dictionary, trust_delta: int, memory_note: String = "") -> void:
	var customer_id: String = str(customer.get("id", ""))
	if customer_id.is_empty():
		return
	var relationship: Dictionary = get_customer_relationship(customer_id)
	relationship["trust"] = clampi(int(relationship.get("trust", 0)) + trust_delta, -6, 6)
	relationship["interactions"] = int(relationship.get("interactions", 0)) + 1
	if customer.get("dna") is Dictionary and not (customer.get("dna") as Dictionary).is_empty():
		relationship["dna"] = (customer.get("dna") as Dictionary).duplicate(true)
	if not memory_note.is_empty():
		var memories: Array = relationship.get("memories", []) if relationship.get("memories", []) is Array else []
		memories.append(memory_note)
		while memories.size() > 3:
			memories.pop_front()
		relationship["memories"] = memories
	customer_relationships[customer_id] = relationship


func add_host_interaction_time(minutes: int) -> void:
	var added_minutes: int = maxi(0, minutes)
	if added_minutes == 0 or mode == "CART_LOT":
		return
	shift_minutes += added_minutes
	state_updated.emit()
	if shift_minutes >= 1245 and not _closing_triggered_today:
		_closing_triggered_today = true
		call_deferred("start_cart_lot_night", -1)


func advance_phase_clock_for_customer() -> void:
	if mode == "CART_LOT":
		return
	match campaign_phase:
		"DAY_1_SHADOW":
			shift_minutes = mini(835, shift_minutes + 18)
		"DAY_1_BREAK":
			shift_minutes = mini(869, shift_minutes + 5)
		"DAY_1_AFTERNOON":
			shift_minutes = mini(1105, shift_minutes + 38)
		"DAY_1_SOLO_CLOSE":
			shift_minutes = mini(1242, shift_minutes + 21)
		"DAY_2_RHYTHM":
			shift_minutes = mini(1090, shift_minutes + 42)
		"DAY_2_SOLO_CLOSE":
			shift_minutes = mini(1242, shift_minutes + 18)
		"DAY_3_SOLO":
			shift_minutes = mini(1242, shift_minutes + 45)
			if phase_routed_count == 5:
				add_walkie("MOD", "1:45 PM check-in: Pickup line's backed up past the waiting chairs, Host. Keep calling clean handoffs from the front stand!", "normal")
			elif phase_routed_count == 10:
				add_walkie("COMPUTERS", "Dinner wave's rolling in off Oak Ridge. Hang in there up front, Host, homestretch to nine close!", "normal")


func record_route_result(is_correct: bool, customer: Dictionary, radio_override: Dictionary = {}) -> void:
	phase_routed_count += 1
	advance_phase_clock_for_customer()
	clear_podium_walkie_query()
	if is_correct:
		routed_correct += 1
		csat_score = mini(100, csat_score + 2)
		Sfx.play_confirm()
		var ok_sender: String = str(radio_override.get("sender", customer.get("radio_correct_sender", str(customer.get("correct_department", "FLOOR")).to_upper())))
		var ok_line: String = str(radio_override.get("line", customer.get("radio_correct", "Copy, Host. Heading over right after I pitch this Better Buy Card.")))
		add_walkie(ok_sender, ok_line, "normal")
	else:
		routed_wrong += 1
		csat_score = maxi(0, csat_score - 7)
		Sfx.play_wrong()
		var err_sender: String = str(radio_override.get("sender", customer.get("radio_wrong_sender", "MOD")))
		var err_line: String = str(radio_override.get("line", customer.get("radio_wrong", "Wrong department, Host. Sending this shopper back toward the front podium.")))
		add_walkie(err_sender, err_line, "warn")

	active_customer = {}
	_update_crowd_audio()

	if MVP_FLOOR_WALKING_ENABLED and campaign_phase == "DAY_3_SOLO" and not _pickup_triggered and phase_routed_count >= 2:
		_pickup_triggered = true
		trigger_pickup_task()
	state_updated.emit()


func trigger_pickup_task() -> void:
	pickup_task_active = true
	pickup_task_done = false
	var task: Dictionary = get_pickup_task_data()
	var sender: String = str(task.get("radio_sender", "MOD"))
	var radio_call: String = str(task.get(
		"radio_call",
		"Host, Pickup phones are ringing off the hook and a regular's fuming beside the twelve Tech Bench waiting chairs. Step off the stand for thirty seconds and hand off her order!"
	))
	add_walkie(sender, radio_call, "urgent")
	task_updated.emit()
	state_updated.emit()


func complete_pickup_task() -> void:
	if not pickup_task_active:
		return
	pickup_task_active = false
	pickup_task_done = true
	tasks_completed += 1
	csat_score = mini(100, csat_score + 5)
	Sfx.play_confirm()
	var task: Dictionary = get_pickup_task_data()
	var sender: String = str(task.get("complete_sender", "MOD"))
	var done_line: String = str(task.get(
		"complete_line",
		"Appreciate the cover at Pickup, Host. Rachel's headed out. Hustle right back to the front doors."
	))
	add_walkie(sender, done_line, "normal")
	task_updated.emit()
	state_updated.emit()


func start_fetch_mission(customer: Dictionary) -> void:
	if not MVP_FLOOR_WALKING_ENABLED or leave_desk_locked:
		Sfx.play_wrong()
		return
	clear_podium_walkie_query()
	fetch_customer = customer.duplicate(true)
	fetch_item_name = str(customer.get("fetch_item", "Item"))
	fetch_target_room = str(customer.get("fetch_room", "computers"))
	fetch_stage = "CHECK_SHELF"
	active_customer = {}
	_update_crowd_audio()
	add_walkie("MOD", "Host, where are you going?! Just queue the customer for %s. Don't leave the front podium to pull product yourself!" % fetch_item_name, "warn")
	task_updated.emit()
	enter_floor_mode("store_pickup")


func advance_fetch_to_warehouse() -> void:
	fetch_stage = "CHECK_WAREHOUSE"
	add_walkie("WAREHOUSE", "Empty peg on the floor? Closing crew didn't downstock a thing last night. Check the shrink-wrapped pallet by the baler and hurry back.", "warn")
	task_updated.emit()
	state_updated.emit()


func pickup_fetch_item_from_warehouse() -> void:
	fetch_stage = "HAS_ITEM"
	Sfx.play_confirm()
	add_walkie("WAREHOUSE", "Nice dig, ex-Field Tech. Now haul that %s back to the podium before your customer walks out." % fetch_item_name, "normal")
	task_updated.emit()
	state_updated.emit()


func complete_fetch_at_podium() -> void:
	fetch_stage = ""
	fetch_item_name = ""
	fetch_target_room = ""
	fetch_customer = {}
	active_customer = {}
	phase_routed_count += 1
	routed_correct += 1
	tasks_completed += 1
	csat_score = mini(100, csat_score + 4)
	Sfx.play_confirm()
	_update_crowd_audio()
	add_walkie("COMPUTERS", "Wait, you actually pulled that from Warehouse yourself? Careful, man, your Sales-Per-Hour still reads $0 up there.", "normal")
	if campaign_phase == "DAY_3_SOLO" and not _pickup_triggered and phase_routed_count >= 2:
		_pickup_triggered = true
		trigger_pickup_task()
	task_updated.emit()
	state_updated.emit()


func add_floor_delay_seconds(sec: float) -> void:
	unattended_seconds += sec
	shift_minutes += int(ceil(sec / 4.0))
	if sec >= 10.0:
		ungreeted_walk_ins += 1
	_update_crowd_audio()
	state_updated.emit()


func set_mode(new_mode: String, start_room: String = "store_pickup") -> void:
	if new_mode == "FLOOR":
		if not MVP_FLOOR_WALKING_ENABLED:
			return
		if leave_desk_locked:
			Sfx.play_wrong()
			if dale_at_podium:
				add_walkie("DALE", "Easy, field tech! Stick right here behind the podium with me during training!", "normal")
			else:
				add_walkie("COMPUTERS", "Stay planted up front till Dale gets back from break! Key the walkie if you need an aisle check.", "normal")
			return
		if mode == "FLOOR":
			return
		clear_podium_walkie_query()
		mode = "FLOOR"
		current_room = start_room
		unattended_seconds = 0.0
		_unattended_stage = 0
		_unattended_csat_lost_this_trip = 0
		_ungreeted_walk_accum = 0.0
		ungreeted_walk_ins = 0
		Sfx.play_click()
		mode_changed.emit("FLOOR")
		state_updated.emit()
		return

	if new_mode == "CART_LOT":
		start_cart_lot_night(-1)
		return

	# Default -> "PODIUM"
	if mode == "PODIUM":
		return
	var prev_mode: String = mode
	var was_gone: float = unattended_seconds
	var lost_csat: int = _unattended_csat_lost_this_trip
	mode = "PODIUM"
	unattended_seconds = 0.0
	_unattended_stage = 0
	_unattended_csat_lost_this_trip = 0
	_ungreeted_walk_accum = 0.0
	ungreeted_walk_ins = 0
	_update_crowd_audio()

	if prev_mode == "FLOOR" and pushing_day_cart:
		var cart_label: String = get_cart_type_label(pushing_day_cart_type)
		pushing_day_cart = false
		pushing_day_cart_type = ""
		carts_in_vestibule = mini(TOTAL_STORE_CARTS - 1, carts_in_vestibule + 1)
		_alibi_carts_banked_today += 1
		Sfx.play_cart_nest_clunk()
		if was_gone >= 12.0:
			var refund: int = clampi(maxi(4, lost_csat), 4, 8)
			csat_score = mini(100, csat_score + refund)
			add_walkie(
				"HOST",
				"Back up front. Spotted a stray %s left back there, wheeled it up to the front bay on my way back." % cart_label,
				"normal"
			)
			add_walkie(
				"MOD",
				"...Alright, fair enough. Good catch. Just stay planted at the podium now.",
				"normal"
			)
	else:
		Sfx.play_click()
		if prev_mode == "FLOOR" and was_gone >= 22.0:
			add_walkie("STORE PICKUP", "Host is finally back on the stand. Warn check-ins that Tech Bench already has twelve people waiting.", "normal")

	mode_changed.emit("PODIUM")
	task_updated.emit()
	state_updated.emit()


func enter_floor_mode(start_room: String = "store_pickup") -> void:
	set_mode("FLOOR", start_room)


func return_to_podium() -> void:
	if mode == "CART_LOT":
		if campaign_phase in ["DAY_1_SOLO_CLOSE", "DAY_2_SOLO_CLOSE"]:
			shift_minutes = 1110
		elif campaign_phase in ["DAY_1_SHADOW", "DAY_2_RHYTHM"]:
			shift_minutes = 750
		else:
			shift_minutes = 600
		_closing_triggered_today = false
	set_mode("PODIUM")


func start_cart_lot_night(night_num: int = -1) -> void:
	var prev_day: int = current_day
	var was_in_lot: bool = (mode == "CART_LOT")
	if night_num >= 1 and night_num <= 3:
		current_day = night_num
		current_night_index = night_num
		calendar_label = get_day_calendar_label(current_day)
		if was_in_lot or night_num != prev_day or _alibi_carts_banked_today == 0:
			carts_in_vestibule = get_day_baseline_vestibule_carts(current_day)
		match current_day:
			1:
				campaign_phase = "DAY_1_SOLO_CLOSE"
			2:
				campaign_phase = "DAY_2_SOLO_CLOSE"
			_:
				campaign_phase = "DAY_3_SOLO"
	else:
		current_night_index = current_day
		calendar_label = get_day_calendar_label(current_day)
		carts_in_vestibule = clampi(carts_in_vestibule, 0, TOTAL_STORE_CARTS - 1)

	dale_at_podium = false
	leave_desk_locked = false
	tutorial_safe_mode = false
	day3_opening_pending = false
	pushing_day_cart = false
	pushing_day_cart_type = ""
	unattended_seconds = 0.0
	_unattended_stage = 0
	_unattended_csat_lost_this_trip = 0
	_ungreeted_walk_accum = 0.0
	ungreeted_walk_ins = 0
	shift_minutes = 1245 # 8:45 PM
	_clock_accum = 0.0
	_closing_triggered_today = true
	clear_podium_walkie_query()

	mode = "CART_LOT"
	mode_changed.emit("CART_LOT")
	campaign_phase_changed.emit(campaign_phase)
	task_updated.emit()
	state_updated.emit()

	add_walkie(
		"MOD",
		"Host, I've got the podium for the last fifteen minutes. Get out front and bring all twenty-five carts inside before lockup. Wind's picking up on that hill, do NOT leave one out there for a morning insurance claim.",
		"urgent"
	)


func record_trainwreck(code: String, description: String) -> int:
	trainwreck_strikes = mini(MAX_TRAINWRECK_STRIKES, trainwreck_strikes + 1)
	trainwreck_history.append({
		"day": current_day,
		"time": format_clock(),
		"code": code,
		"description": description
	})
	state_updated.emit()
	return trainwreck_strikes


func start_daytime_shift(day_num: int) -> void:
	var clamped_day: int = clampi(day_num, 1, 3)
	match clamped_day:
		1:
			start_day1_shadow()
		2:
			start_day2_rhythm()
		_:
			start_day3_solo(true)


func get_active_objective_text() -> String:
	if mode in ["INTRO_CRAWL", "TITLE"]:
		return "BETTER BUY STORE #0412 | EARLY DEMO"
	if mode == "CUTSCENE":
		var cdata: Dictionary = get_intro_scene_data(active_cutscene_id)
		return "STORY: %s" % str(cdata.get("title", "Prologue"))
	if mode == "CART_LOT":
		if carts_in_vestibule >= TOTAL_STORE_CARTS:
			return "VESTIBULE FULL (25/25): Step inside & Lock Doors to Clock Out!"
		return "CLOSING CART SWEEP (NIGHT %d): Haul all 25 carts inside (%d/%d)" % [
			current_day,
			carts_in_vestibule,
			TOTAL_STORE_CARTS
		]

	match campaign_phase:
		"DAY_1_SHADOW":
			return "DAY 1: Shadow Dale at Podium"
		"DAY_1_BREAK":
			var b_target: int = maxi(4, phase_target_customers)
			return "DALE'S BREAK (%d/%d)" % [mini(b_target, phase_routed_count), b_target]
		"DAY_1_AFTERNOON":
			var a_target: int = maxi(5, phase_target_customers)
			return "AFTERNOON W/ DALE (%d/%d)" % [mini(a_target, phase_routed_count), a_target]
		"DAY_1_SOLO_CLOSE":
			return "EVENING CLOSE (%d/%d)" % [mini(phase_target_customers, phase_routed_count), phase_target_customers]
		"DAY_2_RHYTHM":
			var d2_target: int = maxi(6, phase_target_customers)
			return "DAY 2 W/ DALE (%d/%d)" % [mini(d2_target, phase_routed_count), d2_target]
		"DAY_2_SOLO_CLOSE":
			return "DAY 2 CLOSE (%d/%d)" % [mini(phase_target_customers, phase_routed_count), phase_target_customers]

	var alibi_suffix: String = "  [ALIBI CART SHIELD]" if pushing_day_cart else ""
	if pickup_task_active:
		var task: Dictionary = get_pickup_task_data()
		return str(task.get("title", "MOD TASK: Cover Store Pickup (Rachel waiting)")) + alibi_suffix
	if fetch_stage == "CHECK_SHELF":
		return ("SELF-IMPOSED: Grab %s in %s" % [fetch_item_name, fetch_target_room.replace("_", " ").capitalize()]) + alibi_suffix
	if fetch_stage == "CHECK_WAREHOUSE":
		return ("NOT DOWNSTOCKED: Dig for %s in Warehouse" % fetch_item_name) + alibi_suffix
	if fetch_stage == "HAS_ITEM":
		return ("RETURN TO PODIUM: Deliver %s to customer" % fetch_item_name) + alibi_suffix
	if pushing_day_cart:
		return "RETURN TO PODIUM: Bank stray %s (Walkie Alibi Active!)" % get_cart_type_label(pushing_day_cart_type)
	return "DAY 3 SOLO SHIFT: Greet & route shoppers at the front door (%d/%d)" % [
		mini(phase_target_customers, phase_routed_count),
		maxi(1, phase_target_customers)
	]
