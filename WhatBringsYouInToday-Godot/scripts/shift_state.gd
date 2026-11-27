extends Node

signal mode_changed(new_mode: String)
signal walkie_received(entry: Dictionary)
signal state_updated()
signal task_updated()

var departments: Array = []
var customers_pool: Array = []
var ambushes_pool: Array = []
var management_tasks: Array = []

const TOTAL_STORE_CARTS: int = 25
const MAX_TRAINWRECK_STRIKES: int = 3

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

# Core shift state & October timeline
var mode: String = "PODIUM" # "PODIUM", "FLOOR", or "CART_LOT"
var current_room: String = "store_pickup"
var current_day: int = 3 # 1 -> OCT 15, 2 -> OCT 16, 3 -> OCT 17 (Day 3 vertical slice default)
var calendar_label: String = "OCT 17"
var shift_minutes: int = 600 # 10:00 AM
var _clock_accum: float = 0.0
var _day_cart_pull_accum: float = 0.0
var _closing_triggered_today: bool = false

# Persistent 25-Cart Store Ledger & Daytime "Mario Mushroom" Alibi Carts
var carts_in_vestibule: int = 5
var _alibi_carts_banked_today: int = 0
var pushing_day_cart: bool = false
var pushing_day_cart_type: String = ""
var room_stray_carts: Dictionary = {}

# Rigged Host KPI ("The Quit Role" — impossible to raise while planted at the front door)
var sales_per_hour: int = 0

# Progressive retail stress grey-hair aging tier (0 = fresh, 1 = grey1, 2 = grey2)
var player_aging_stage: int = 0

# Modular HR "Three Trainwrecks" Write-Up Ledger
var trainwreck_strikes: int = 0
var trainwreck_history: Array[Dictionary] = []

# Podium / Customer state
var customer_index: int = 0
var active_customer: Dictionary = {}
var waiting_at_door: int = 0
var routed_correct: int = 0
var routed_wrong: int = 0
var tasks_completed: int = 0
var csat_score: int = 100
var _last_crowd_level: String = "light"

# Unattended podium escalation while player is on the floor
var unattended_seconds: float = 0.0
var _unattended_stage: int = 0
var _unattended_csat_lost_this_trip: int = 0
var _door_queue_accum: float = 0.0

# Management task (Cover Store Pickup for frustrated regular Rachel)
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

# Walkie-talkie feed
var walkie_log: Array = []

# Safe runtime texture cache (supports both imported StreamTextures & fresh unimported PNGs)
var _texture_cache: Dictionary = {}


func _ready() -> void:
	_load_json_data()
	calendar_label = get_day_calendar_label(current_day)
	carts_in_vestibule = get_day_baseline_vestibule_carts(current_day)
	_spawn_daytime_stray_carts()
	if not Sfx.muzak_state_changed.is_connected(_on_muzak_state_changed):
		Sfx.muzak_state_changed.connect(_on_muzak_state_changed)
	add_walkie(
		"MOD",
		"Doors are unlocked. Six of us on the floor today, two techs at Tech Bench, phones already ringing at Pickup. Stay planted at the podium and hand out those Better Buy Card flyers.",
		"normal"
	)
	_update_crowd_audio()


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
			return 15
		2:
			return 10
		_:
			return 5


func get_day_floor_min_carts(day_num: int) -> int:
	return maxi(2, get_day_baseline_vestibule_carts(day_num) - 2) + _alibi_carts_banked_today


func get_cart_type_label(cart_type: String) -> String:
	return str(CART_TYPE_LABELS.get(cart_type, "Shopping Cart"))


func get_cart_type_sprite_path(cart_type: String) -> String:
	return str(CART_TYPE_SPRITES.get(cart_type, "res://assets/carts/cart_blue_modern.png"))


func _spawn_daytime_stray_carts() -> void:
	room_stray_carts = {
		"store_pickup": {"type": "half_kid", "pos": Vector2(735, 445)},
		"portable_audio": {"type": "blue_modern", "pos": Vector2(250, 485)},
		"computers": {"type": "full_5yr", "pos": Vector2(740, 470)},
		"home_theater": {"type": "flatbed_tv", "pos": Vector2(275, 320)}
	}


# ==============================================================================
# DEVSEC (§7.6): SAFE ASSET LOADING & STRICT JSON SCHEMA VALIDATION
# ==============================================================================

func safe_load_texture(path: String, fallback: String = "") -> Texture2D:
	var tex := _try_safe_load_texture(path)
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
	var clean := path.simplify_path()
	if not clean.begins_with("res://assets/"):
		push_warning("ShiftState: rejected traversal texture path '%s'" % path)
		return null
	if _texture_cache.has(clean):
		return _texture_cache[clean]
	if ResourceLoader.exists(clean):
		var res := load(clean)
		if res is Texture2D:
			_texture_cache[clean] = res
			return res
	# Support freshly generated res://assets/*.png files before Godot Editor generates .import
	if FileAccess.file_exists(clean):
		var img := Image.new()
		if img.load(ProjectSettings.globalize_path(clean)) == OK and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_texture_cache[clean] = tex
			return tex
	return null


func _asset_exists(path: String) -> bool:
	return path.begins_with("res://assets/") and not (".." in path) and (
		ResourceLoader.exists(path) or FileAccess.file_exists(path)
	)


func get_player_portrait(expr: String = "neutral") -> String:
	var safe_expr := expr.strip_edges().to_lower()
	if safe_expr.is_empty():
		safe_expr = "neutral"
	if player_aging_stage > 0:
		var aged_expr := "res://assets/portraits/player_grey%d_%s.png" % [player_aging_stage, safe_expr]
		if _asset_exists(aged_expr):
			return aged_expr
		var aged_neutral := "res://assets/portraits/player_grey%d_neutral.png" % player_aging_stage
		if _asset_exists(aged_neutral):
			return aged_neutral
	var base_expr := "res://assets/portraits/player_%s.png" % safe_expr
	if _asset_exists(base_expr):
		return base_expr
	return "res://assets/portraits/player_neutral.png"


func _load_json_data() -> void:
	departments.clear()
	customers_pool.clear()
	ambushes_pool.clear()
	management_tasks.clear()

	if FileAccess.file_exists("res://data/customers.json"):
		var cfile := FileAccess.open("res://data/customers.json", FileAccess.READ)
		if cfile:
			var parsed = JSON.parse_string(cfile.get_as_text())
			if parsed is Dictionary:
				var raw_depts = parsed.get("departments", [])
				if raw_depts is Array:
					for d in raw_depts:
						if d is String and not d.is_empty():
							departments.append(d)
				var raw_custs = parsed.get("customers", [])
				if raw_custs is Array:
					for c in raw_custs:
						if c is Dictionary and c.has("id") and c.has("greeting"):
							customers_pool.append(c)
			else:
				push_warning("ShiftState: malformed JSON in res://data/customers.json")

	if FileAccess.file_exists("res://data/floor_events.json"):
		var efile := FileAccess.open("res://data/floor_events.json", FileAccess.READ)
		if efile:
			var parsed = JSON.parse_string(efile.get_as_text())
			if parsed is Dictionary:
				var raw_ambushes = parsed.get("ambushes", [])
				if raw_ambushes is Array:
					for a in raw_ambushes:
						if a is Dictionary and a.has("id") and (a.get("choices", []) is Array):
							ambushes_pool.append(a)
				var raw_tasks = parsed.get("management_tasks", [])
				if raw_tasks is Array:
					for t in raw_tasks:
						if t is Dictionary and t.has("id"):
							management_tasks.append(t)
			else:
				push_warning("ShiftState: malformed JSON in res://data/floor_events.json")


# ==============================================================================
# SHIFT LOOP, SKELETON-CREW WALKIE ESCALATION & AMBIENT CROWD / MUZAK HOOKS
# ==============================================================================

func _process(delta: float) -> void:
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

	# When off-podium, track unattended desk tension & door pileup (zero Dale — Day 3+ solo shift!)
	if mode == "FLOOR":
		unattended_seconds += delta
		_door_queue_accum += delta
		if _door_queue_accum >= 15.0:
			_door_queue_accum = 0.0
			waiting_at_door = mini(waiting_at_door + 1, 5)
			_update_crowd_audio()
			state_updated.emit()

		if unattended_seconds >= 10.0 and _unattended_stage < 1:
			_unattended_stage = 1
			if pickup_task_active:
				add_walkie("STORE PICKUP", "Appreciate you jogging over to cover Pickup, Host, but two shoppers just walked in behind you—make it snappy!", "warn")
			else:
				add_walkie("STORE PICKUP", "Uh, Host? I'm looking right past the Tech Bench waiting chairs and the front podium is totally empty.", "warn")
		elif unattended_seconds >= 24.0 and _unattended_stage < 2:
			_unattended_stage = 2
			csat_score = maxi(0, csat_score - 5)
			_unattended_csat_lost_this_trip += 5
			add_walkie("WAREHOUSE", "Hey Host, Entrance Cam 1 shows shoppers staring at an empty stand with Better Buy Card flyers. Did you get trapped in an aisle?", "urgent")
			state_updated.emit()
		elif unattended_seconds >= 40.0 and _unattended_stage < 3:
			_unattended_stage = 3
			csat_score = maxi(0, csat_score - 8)
			_unattended_csat_lost_this_trip += 8
			add_walkie("MOD", "Host, get back to the front podium IMMEDIATELY. Leaving that stand unstaffed is how write-ups happen.", "urgent")
			state_updated.emit()


func _update_crowd_audio() -> void:
	var level := "busy" if waiting_at_door >= 2 else ("dead" if waiting_at_door == 0 and active_customer.is_empty() else "light")
	if level != _last_crowd_level:
		_last_crowd_level = level
		Sfx.set_crowd_level(level)


func _on_muzak_state_changed(_is_playing: bool, reason: String) -> void:
	match reason:
		"gm_forgot":
			var line := "Ten bucks says GM forgot to flip the ceiling PA rack on again. Nothing like raw fluorescent buzz and awkward eye contact."
			if walkie_log.size() <= 1 and is_inside_tree():
				get_tree().create_timer(2.4).timeout.connect(func():
					if is_inside_tree():
						add_walkie("WAREHOUSE", line, "normal")
				)
			else:
				add_walkie("WAREHOUSE", line, "normal")
		"gm_remembered":
			add_walkie("COMPUTERS", "Whoa, ceiling speakers just clicked on—guess GM finally stepped out of the back office and noticed the dead silence.", "normal")
		"pa_cut_out":
			add_walkie("WAREHOUSE", "Aaand somebody bumped the back-office amp rack again. RIP store playlist, back to fluorescent hum.", "normal")


func format_clock() -> String:
	var h24: int = (shift_minutes / 60) % 24
	var mins: int = shift_minutes % 60
	var ampm: String = "AM" if h24 < 12 else "PM"
	var h12: int = h24 % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, mins, ampm]


func add_walkie(sender: String, text: String, level: String = "normal") -> void:
	var entry := {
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
		return management_tasks[0]
	return {}


func get_next_customer() -> Dictionary:
	if customers_pool.is_empty():
		return {}
	var cust: Dictionary = customers_pool[customer_index % customers_pool.size()].duplicate(true)
	customer_index += 1
	active_customer = cust
	if waiting_at_door > 0:
		waiting_at_door -= 1
	_update_crowd_audio()
	state_updated.emit()
	return cust


func record_route_result(is_correct: bool, customer: Dictionary) -> void:
	if is_correct:
		routed_correct += 1
		csat_score = mini(100, csat_score + 2)
		Sfx.play_confirm()
		var ok_sender := str(customer.get("radio_correct_sender", str(customer.get("correct_department", "FLOOR")).to_upper()))
		var ok_line := str(customer.get("radio_correct", "Copy, Host. Heading over right after I pitch this Better Buy Card."))
		add_walkie(ok_sender, ok_line, "normal")
	else:
		routed_wrong += 1
		csat_score = maxi(0, csat_score - 7)
		Sfx.play_wrong()
		var err_sender := str(customer.get("radio_wrong_sender", "MOD"))
		var err_line := str(customer.get("radio_wrong", "Wrong department, Host—sending this shopper back toward the front podium."))
		add_walkie(err_sender, err_line, "warn")

	active_customer = {}
	_update_crowd_audio()

	# After 2 routed customers, trigger the grounded Management "Cover Store Pickup (Rachel)" call!
	if not _pickup_triggered and (routed_correct + routed_wrong) >= 2:
		_pickup_triggered = true
		trigger_pickup_task()
	state_updated.emit()


func trigger_pickup_task() -> void:
	pickup_task_active = true
	pickup_task_done = false
	var task := get_pickup_task_data()
	var sender := str(task.get("radio_sender", "MOD"))
	var radio_call := str(task.get(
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
	var task := get_pickup_task_data()
	var sender := str(task.get("complete_sender", "MOD"))
	var done_line := str(task.get(
		"complete_line",
		"Appreciate the cover at Pickup, Host. Rachel's headed out—hustle right back to the front doors."
	))
	add_walkie(sender, done_line, "normal")
	task_updated.emit()
	state_updated.emit()


func start_fetch_mission(customer: Dictionary) -> void:
	fetch_customer = customer.duplicate(true)
	fetch_item_name = str(customer.get("fetch_item", "Item"))
	fetch_target_room = str(customer.get("fetch_room", "computers"))
	fetch_stage = "CHECK_SHELF"
	active_customer = {}
	_update_crowd_audio()
	add_walkie("MOD", "Host, where are you going?! Just queue the customer for %s—don't leave the front podium to pull product yourself!" % fetch_item_name, "warn")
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
	routed_correct += 1
	tasks_completed += 1
	csat_score = mini(100, csat_score + 4)
	Sfx.play_confirm()
	_update_crowd_audio()
	add_walkie("COMPUTERS", "Wait, you actually pulled that from Warehouse yourself? Careful, man—your Sales-Per-Hour still reads $0 up there.", "normal")
	task_updated.emit()
	state_updated.emit()


func add_floor_delay_seconds(sec: float) -> void:
	unattended_seconds += sec
	shift_minutes += int(ceil(sec / 4.0))
	if sec >= 10.0:
		waiting_at_door = mini(waiting_at_door + 1, 5)
	_update_crowd_audio()
	state_updated.emit()


func set_mode(new_mode: String, start_room: String = "store_pickup") -> void:
	if new_mode == "FLOOR":
		if mode == "FLOOR":
			return
		mode = "FLOOR"
		current_room = start_room
		unattended_seconds = 0.0
		_unattended_stage = 0
		_unattended_csat_lost_this_trip = 0
		_door_queue_accum = 0.0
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
	_door_queue_accum = 0.0

	if prev_mode == "FLOOR" and pushing_day_cart:
		var cart_label: String = get_cart_type_label(pushing_day_cart_type)
		pushing_day_cart = false
		pushing_day_cart_type = ""
		carts_in_vestibule = mini(TOTAL_STORE_CARTS, carts_in_vestibule + 1)
		_alibi_carts_banked_today += 1
		Sfx.play_cart_nest_clunk()
		if was_gone >= 12.0:
			var refund: int = clampi(maxi(4, lost_csat), 4, 8)
			csat_score = mini(100, csat_score + refund)
			add_walkie(
				"HOST",
				"Back up front — spotted a stray %s left back there, wheeled it up to the front bay on my way back." % cart_label,
				"normal"
			)
			add_walkie(
				"MOD",
				"...Alright, fair enough. Good catch. Just stay planted at the podium now.",
				"normal"
			)
		# If nobody was calling you out on walkie yet, quietly park the cart in the bay (+1 banked for tonight, zero manager nagging!)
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
		shift_minutes = 600
		_closing_triggered_today = false
	set_mode("PODIUM")


func start_cart_lot_night(night_num: int = -1) -> void:
	var prev_day: int = current_day
	var was_in_lot: bool = (mode == "CART_LOT")
	if night_num >= 1 and night_num <= 3:
		current_day = night_num
		calendar_label = get_day_calendar_label(current_day)
		if was_in_lot or night_num != prev_day or _alibi_carts_banked_today == 0:
			carts_in_vestibule = get_day_baseline_vestibule_carts(current_day)
	else:
		calendar_label = get_day_calendar_label(current_day)
		carts_in_vestibule = clampi(carts_in_vestibule, 0, TOTAL_STORE_CARTS - 1)

	pushing_day_cart = false
	pushing_day_cart_type = ""
	unattended_seconds = 0.0
	_unattended_stage = 0
	_unattended_csat_lost_this_trip = 0
	_door_queue_accum = 0.0
	shift_minutes = 1245 # 8:45 PM
	_clock_accum = 0.0
	_closing_triggered_today = true

	mode = "CART_LOT"
	mode_changed.emit("CART_LOT")
	task_updated.emit()
	state_updated.emit()

	add_walkie(
		"MOD",
		"Host, I've got the podium for the last fifteen minutes. Get out front and bring all twenty-five carts inside before lockup — wind's picking up on that hill, do NOT leave one out there for a morning insurance claim.",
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
	current_day = clampi(day_num, 1, 3)
	calendar_label = get_day_calendar_label(current_day)
	shift_minutes = 600 # 10:00 AM
	_clock_accum = 0.0
	_day_cart_pull_accum = 0.0
	_closing_triggered_today = false
	_alibi_carts_banked_today = 0
	carts_in_vestibule = get_day_baseline_vestibule_carts(current_day)
	pushing_day_cart = false
	pushing_day_cart_type = ""
	unattended_seconds = 0.0
	_unattended_stage = 0
	_unattended_csat_lost_this_trip = 0
	_spawn_daytime_stray_carts()
	mode = "PODIUM"
	add_walkie(
		"MOD",
		"Morning, Host — %s shift is live. Vestibule cart bay is at %d/%d. Keep the front door moving." % [
			calendar_label,
			carts_in_vestibule,
			TOTAL_STORE_CARTS
		],
		"normal"
	)
	mode_changed.emit("PODIUM")
	task_updated.emit()
	state_updated.emit()


func get_active_objective_text() -> String:
	if mode == "CART_LOT":
		if carts_in_vestibule >= TOTAL_STORE_CARTS:
			return "VESTIBULE FULL (25/25): Step inside & Lock Doors to Clock Out!"
		return "CLOSING CART SWEEP: Haul all 25 carts inside before lockup (%d/%d)" % [
			carts_in_vestibule,
			TOTAL_STORE_CARTS
		]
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
	return "HOST PODIUM: Greet & route shoppers at the front door"
