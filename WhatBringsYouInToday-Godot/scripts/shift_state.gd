extends Node

signal mode_changed(new_mode: String)
signal walkie_received(entry: Dictionary)
signal state_updated()
signal task_updated()

var departments: Array = []
var customers_pool: Array = []
var ambushes_pool: Array = []
var management_tasks: Array = []

# Core shift state
var mode: String = "PODIUM" # "PODIUM" or "FLOOR"
var current_room: String = "store_pickup"
var shift_minutes: int = 600 # 10:00 AM
var _clock_accum: float = 0.0

# Podium / Customer state
var customer_index: int = 0
var active_customer: Dictionary = {}
var waiting_at_door: int = 0
var routed_correct: int = 0
var routed_wrong: int = 0
var tasks_completed: int = 0
var csat_score: int = 100

# Unattended podium escalation while player is on the floor
var unattended_seconds: float = 0.0
var _unattended_stage: int = 0
var _door_queue_accum: float = 0.0

# Management task (e.g., Cover Store Pickup for Karen)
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

func _ready() -> void:
	_load_json_data()
	add_walkie("DALE", "Morning, rookie. Stay on the podium, greet 'em at the door, and whatever you do... don't get dragged into the aisles.", "normal")

func _load_json_data() -> void:
	var cfile := FileAccess.open("res://data/customers.json", FileAccess.READ)
	if cfile:
		var parsed = JSON.parse_string(cfile.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			departments = parsed.get("departments", [])
			customers_pool = parsed.get("customers", [])
	var efile := FileAccess.open("res://data/floor_events.json", FileAccess.READ)
	if efile:
		var parsed = JSON.parse_string(efile.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			ambushes_pool = parsed.get("ambushes", [])
			management_tasks = parsed.get("management_tasks", [])

func _process(delta: float) -> void:
	# Realistic slow-burn shift clock: 1 in-game minute every 4 real seconds
	_clock_accum += delta
	if _clock_accum >= 4.0:
		_clock_accum -= 4.0
		shift_minutes += 1
		state_updated.emit()

	# When off-podium, track unattended desk tension & door pileup
	if mode == "FLOOR":
		unattended_seconds += delta
		_door_queue_accum += delta
		if _door_queue_accum >= 15.0:
			_door_queue_accum = 0.0
			waiting_at_door = mini(waiting_at_door + 1, 5)
			state_updated.emit()

		if unattended_seconds >= 10.0 and _unattended_stage < 1:
			_unattended_stage = 1
			if pickup_task_active:
				add_walkie("DALE", "Front door's unattended while you cover Pickup. Make it snappy.", "warn")
			else:
				add_walkie("DALE", "Uh... you still at the front door? Podium looks real empty on camera.", "warn")
		elif unattended_seconds >= 24.0 and _unattended_stage < 2:
			_unattended_stage = 2
			csat_score = maxi(0, csat_score - 5)
			add_walkie("DALE", "We've got shoppers staring at an empty podium up front. You get trapped in an aisle?", "urgent")
			state_updated.emit()
		elif unattended_seconds >= 40.0 and _unattended_stage < 3:
			_unattended_stage = 3
			csat_score = maxi(0, csat_score - 8)
			add_walkie("MOD", "Host, I need you back at the front door IMMEDIATELY. People are walking right past.", "urgent")
			state_updated.emit()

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
	Sfx.play_walkie()
	walkie_received.emit(entry)

func get_next_customer() -> Dictionary:
	if customers_pool.is_empty():
		return {}
	var cust: Dictionary = customers_pool[customer_index % customers_pool.size()].duplicate(true)
	customer_index += 1
	active_customer = cust
	if waiting_at_door > 0:
		waiting_at_door -= 1
	state_updated.emit()
	return cust

func record_route_result(is_correct: bool, customer: Dictionary) -> void:
	if is_correct:
		routed_correct += 1
		csat_score = mini(100, csat_score + 2)
		Sfx.play_confirm()
		add_walkie("DALE", customer.get("dale_correct", "Clean route."), "normal")
	else:
		routed_wrong += 1
		csat_score = maxi(0, csat_score - 7)
		Sfx.play_wrong()
		add_walkie("DALE", customer.get("dale_wrong", "Wrong department, rookie."), "warn")

	active_customer = {}
	# After 2 routed customers, trigger the Management "Cover Store Pickup (Karen)" call!
	if not _pickup_triggered and (routed_correct + routed_wrong) >= 2:
		_pickup_triggered = true
		trigger_pickup_task()
	state_updated.emit()

func trigger_pickup_task() -> void:
	pickup_task_active = true
	pickup_task_done = false
	var radio_call := "MOD: Host, Pickup is slammed and Karen's tapping her foot. Leave the desk for a sec and hand off her order!"
	if not management_tasks.is_empty():
		radio_call = management_tasks[0].get("radio_call", radio_call)
	add_walkie("MOD", radio_call, "urgent")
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
	add_walkie("MOD", "Appreciate it, Host! Karen's gone. Hustle back to the front doors.", "normal")
	task_updated.emit()
	state_updated.emit()

func start_fetch_mission(customer: Dictionary) -> void:
	fetch_customer = customer.duplicate(true)
	fetch_item_name = customer.get("fetch_item", "Item")
	fetch_target_room = customer.get("fetch_room", "computers")
	fetch_stage = "CHECK_SHELF"
	add_walkie("DALE", "Wait—are you leaving the podium to go grab a %s yourself? Good luck, man." % fetch_item_name, "warn")
	task_updated.emit()
	enter_floor_mode("store_pickup")

func advance_fetch_to_warehouse() -> void:
	fetch_stage = "CHECK_WAREHOUSE"
	add_walkie("DALE", "Not downstocked? Classic. Check the Warehouse pallets—and hurry up.", "warn")
	task_updated.emit()
	state_updated.emit()

func pickup_fetch_item_from_warehouse() -> void:
	fetch_stage = "HAS_ITEM"
	Sfx.play_confirm()
	add_walkie("DALE", "You actually found it?! Get back to the podium before the guy leaves.", "normal")
	task_updated.emit()
	state_updated.emit()

func complete_fetch_at_podium() -> void:
	fetch_stage = ""
	fetch_item_name = ""
	fetch_target_room = ""
	fetch_customer = {}
	routed_correct += 1
	tasks_completed += 1
	csat_score = mini(100, csat_score + 4)
	Sfx.play_confirm()
	add_walkie("DALE", "Miracle of modern retail. Next time just point 'em to the aisle.", "normal")
	task_updated.emit()
	state_updated.emit()

func add_floor_delay_seconds(sec: float) -> void:
	unattended_seconds += sec
	shift_minutes += int(ceil(sec / 4.0))
	if sec >= 10.0:
		waiting_at_door = mini(waiting_at_door + 1, 5)
	state_updated.emit()

func enter_floor_mode(start_room: String = "store_pickup") -> void:
	if mode == "FLOOR":
		return
	mode = "FLOOR"
	current_room = start_room
	unattended_seconds = 0.0
	_unattended_stage = 0
	_door_queue_accum = 0.0
	Sfx.play_click()
	mode_changed.emit("FLOOR")
	state_updated.emit()

func return_to_podium() -> void:
	if mode == "PODIUM":
		return
	var was_gone := unattended_seconds
	mode = "PODIUM"
	unattended_seconds = 0.0
	_unattended_stage = 0
	_door_queue_accum = 0.0
	Sfx.play_click()
	if was_gone >= 22.0:
		add_walkie("DALE", "Look who finally remembered where the front door is.", "normal")
	mode_changed.emit("PODIUM")
	state_updated.emit()

func get_active_objective_text() -> String:
	if pickup_task_active:
		return "MOD TASK: Cover Store Pickup (Karen waiting)"
	if fetch_stage == "CHECK_SHELF":
		return "SELF-IMPOSED: Grab %s in %s" % [fetch_item_name, fetch_target_room.replace("_", " ").capitalize()]
	if fetch_stage == "CHECK_WAREHOUSE":
		return "NOT DOWNSTOCKED: Dig for %s in Warehouse" % fetch_item_name
	if fetch_stage == "HAS_ITEM":
		return "RETURN TO PODIUM: Deliver %s to customer" % fetch_item_name
	return "HOST PODIUM: Greet & route shoppers at the front door"
