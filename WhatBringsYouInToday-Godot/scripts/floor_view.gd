extends Control

const VIEW_WIDTH: float = 960.0
const VIEW_HEIGHT: float = 656.0
const PLAYER_SPEED: float = 250.0

var _room_bg: TextureRect
var _room_title: Label
var _unattended_banner: PanelContainer
var _unattended_label: Label
var _doors_layer: Control
var _hotspots_layer: Control
var _npc_layer: Control

var _player_sprite: TextureRect
var _player_shadow: ColorRect
var _player_pos: Vector2 = Vector2(480, 480)
var _walk_target: Vector2 = Vector2(-1, -1)
var _facing: String = "down"
var _walk_anim_t: float = 0.0

var _interact_btn: Button
var _active_hotspot: Dictionary = {}

# Modal popup for ambushes, shelf checks, pickup counter, etc.
var _modal_bg: ColorRect
var _modal_panel: PanelContainer
var _modal_portrait: TextureRect
var _modal_speaker: Label
var _modal_text: Label
var _modal_choices: VBoxContainer
var _modal_open: bool = false

var _player_textures: Dictionary = {}
var _rooms_config: Dictionary = {}
var _current_room_doors: Array = []
var _current_hotspots: Array = []
var _current_npc: Dictionary = {}
var _npc_node: TextureRect = null

func _ready() -> void:
	clip_contents = true
	_load_player_textures()
	_define_rooms()
	_build_ui()
	ShiftState.task_updated.connect(_refresh_room_visuals)

func _load_player_textures() -> void:
	for dir in ["down", "up", "left", "right"]:
		_player_textures[dir + "_idle"] = load("res://assets/sprites/player_%s_idle.png" % dir)
		_player_textures[dir + "_walk"] = load("res://assets/sprites/player_%s_walk.png" % dir)

func _define_rooms() -> void:
	_rooms_config = {
		"store_pickup": {
			"title": "STORE PICKUP & FRONT ENTRANCE",
			"bg": "res://assets/rooms/store_pickup.png",
			"bg_karen": "res://assets/rooms/store_pickup_karen.png",
			"walk_bounds": Rect2(70, 230, 820, 350),
			"doors": [
				{"label": "<- PORTABLE AUDIO", "target": "portable_audio", "rect": Rect2(10, 320, 120, 120), "spawn": Vector2(820, 400)},
				{"label": "^ COMPUTERS ^", "target": "computers", "rect": Rect2(400, 195, 160, 60), "spawn": Vector2(480, 520)},
				{"label": "v RETURN TO HOST PODIUM v", "target": "PODIUM", "rect": Rect2(350, 560, 260, 56), "spawn": Vector2(480, 480)}
			]
		},
		"portable_audio": {
			"title": "PORTABLE AUDIO",
			"bg": "res://assets/rooms/portable_audio.png",
			"walk_bounds": Rect2(70, 210, 820, 370),
			"doors": [
				{"label": "STORE PICKUP ->", "target": "store_pickup", "rect": Rect2(830, 320, 120, 120), "spawn": Vector2(155, 390)},
				{"label": "<- WAREHOUSE", "target": "warehouse", "rect": Rect2(10, 320, 120, 120), "spawn": Vector2(810, 420)},
				{"label": "^ HOME THEATER ^", "target": "home_theater", "rect": Rect2(390, 175, 180, 56), "spawn": Vector2(480, 520)}
			],
			"ambush_id": "hdmi_wifi",
			"ambush_pos": Vector2(470, 380)
		},
		"computers": {
			"title": "COMPUTERS",
			"bg": "res://assets/rooms/computers.png",
			"walk_bounds": Rect2(70, 210, 820, 370),
			"doors": [
				{"label": "v STORE PICKUP v", "target": "store_pickup", "rect": Rect2(390, 560, 180, 56), "spawn": Vector2(480, 285)},
				{"label": "<- HOME THEATER", "target": "home_theater", "rect": Rect2(10, 320, 120, 120), "spawn": Vector2(810, 400)}
			],
			"ambush_id": "printer_ink_trap",
			"ambush_pos": Vector2(540, 395)
		},
		"home_theater": {
			"title": "HOME THEATER",
			"bg": "res://assets/rooms/home_theater.png",
			"walk_bounds": Rect2(70, 210, 820, 370),
			"doors": [
				{"label": "COMPUTERS ->", "target": "computers", "rect": Rect2(830, 320, 120, 120), "spawn": Vector2(155, 390)},
				{"label": "v PORTABLE AUDIO v", "target": "portable_audio", "rect": Rect2(390, 560, 180, 56), "spawn": Vector2(480, 260)},
				{"label": "<- THE HUB (BREAKROOM)", "target": "the_hub", "rect": Rect2(10, 320, 140, 120), "spawn": Vector2(800, 410)}
			]
		},
		"warehouse": {
			"title": "WAREHOUSE (BACKROOM)",
			"bg": "res://assets/rooms/warehouse.png",
			"walk_bounds": Rect2(70, 210, 820, 370),
			"doors": [
				{"label": "PORTABLE AUDIO ->", "target": "portable_audio", "rect": Rect2(830, 320, 120, 120), "spawn": Vector2(155, 390)},
				{"label": "^ THE HUB ^", "target": "the_hub", "rect": Rect2(400, 175, 160, 56), "spawn": Vector2(480, 520)}
			]
		},
		"the_hub": {
			"title": "THE HUB (BREAKROOM)",
			"bg": "res://assets/rooms/the_hub.png",
			"walk_bounds": Rect2(70, 210, 820, 370),
			"doors": [
				{"label": "HOME THEATER ->", "target": "home_theater", "rect": Rect2(830, 320, 120, 120), "spawn": Vector2(175, 390)},
				{"label": "v WAREHOUSE v", "target": "warehouse", "rect": Rect2(400, 560, 160, 56), "spawn": Vector2(480, 265)}
			]
		}
	}

func _build_ui() -> void:
	_room_bg = TextureRect.new()
	_room_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_room_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_room_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	add_child(_room_bg)

	_doors_layer = Control.new()
	_doors_layer.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_doors_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_doors_layer)

	_hotspots_layer = Control.new()
	_hotspots_layer.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_hotspots_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hotspots_layer)

	_npc_layer = Control.new()
	_npc_layer.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_npc_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_npc_layer)

	# Blue Shirt Player
	_player_shadow = ColorRect.new()
	_player_shadow.color = Color(0, 0, 0, 0.45)
	_player_shadow.size = Vector2(36, 10)
	_player_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_shadow)

	_player_sprite = TextureRect.new()
	_player_sprite.texture = _player_textures["down_idle"]
	_player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_sprite.size = Vector2(46, 82)
	_player_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_sprite)

	# Room title badge
	var title_panel := PanelContainer.new()
	title_panel.position = Vector2(14, 12)
	UiTheme.style_panel(title_panel, Color(0.07, 0.10, 0.16, 0.90), UiTheme.COL_BLUE, 3, 8)
	add_child(title_panel)
	_room_title = Label.new()
	_room_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_room_title.add_theme_font_size_override("font_size", 15)
	title_panel.add_child(_room_title)

	# Unattended Podium warning pill (top-right)
	_unattended_banner = PanelContainer.new()
	_unattended_banner.position = Vector2(VIEW_WIDTH - 320, 12)
	_unattended_banner.custom_minimum_size = Vector2(306, 36)
	UiTheme.style_panel(_unattended_banner, Color(0.45, 0.11, 0.11, 0.92), UiTheme.COL_RED, 3, 7)
	add_child(_unattended_banner)
	_unattended_label = Label.new()
	_unattended_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unattended_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_unattended_label.add_theme_font_size_override("font_size", 14)
	_unattended_banner.add_child(_unattended_label)

	# Context interact button (bottom center, clear of bottom doorway)
	_interact_btn = Button.new()
	_interact_btn.position = Vector2(VIEW_WIDTH * 0.5 - 170, VIEW_HEIGHT - 156)
	_interact_btn.custom_minimum_size = Vector2(340, 44)
	UiTheme.style_button(_interact_btn, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 15)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(_trigger_active_hotspot)
	add_child(_interact_btn)

	# Bottom control hint
	var hint_panel := PanelContainer.new()
	hint_panel.position = Vector2(14, VIEW_HEIGHT - 40)
	UiTheme.style_panel(hint_panel, Color(0.07, 0.10, 0.16, 0.85), UiTheme.COL_BORDER, 2, 5)
	add_child(hint_panel)
	var hint := Label.new()
	hint.text = "[WASD / Arrows / Click] Walk   |   [E / Space] Interact   |   Walk to Entrance to Return to Podium"
	hint.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	hint.add_theme_font_size_override("font_size", 12)
	hint_panel.add_child(hint)

	# Modal popup for floor ambushes / interactions
	_modal_bg = ColorRect.new()
	_modal_bg.color = Color(0.02, 0.03, 0.06, 0.72)
	_modal_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_modal_bg.visible = false
	add_child(_modal_bg)

	_modal_panel = PanelContainer.new()
	_modal_panel.position = Vector2(140, 150)
	_modal_panel.custom_minimum_size = Vector2(VIEW_WIDTH - 280, 310)
	UiTheme.style_panel(_modal_panel, UiTheme.COL_PANEL, UiTheme.COL_YELLOW, 3, 18)
	_modal_bg.add_child(_modal_panel)

	var mroot := VBoxContainer.new()
	mroot.add_theme_constant_override("separation", 12)
	_modal_panel.add_child(mroot)

	var mtop := HBoxContainer.new()
	mtop.add_theme_constant_override("separation", 14)
	mroot.add_child(mtop)

	_modal_portrait = TextureRect.new()
	_modal_portrait.custom_minimum_size = Vector2(72, 96)
	_modal_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_modal_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mtop.add_child(_modal_portrait)

	var mtext_box := VBoxContainer.new()
	mtext_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtext_box.add_theme_constant_override("separation", 6)
	mtop.add_child(mtext_box)

	_modal_speaker = Label.new()
	_modal_speaker.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_modal_speaker.add_theme_font_size_override("font_size", 18)
	mtext_box.add_child(_modal_speaker)

	_modal_text = Label.new()
	_modal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_text.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_modal_text.add_theme_font_size_override("font_size", 15)
	mtext_box.add_child(_modal_text)

	_modal_choices = VBoxContainer.new()
	_modal_choices.add_theme_constant_override("separation", 8)
	mroot.add_child(_modal_choices)

func on_entered_floor(room_id: String) -> void:
	_load_room(room_id, Vector2(480, 485))

func _load_room(room_id: String, spawn_pos: Vector2) -> void:
	ShiftState.current_room = room_id
	_player_pos = spawn_pos
	_walk_target = Vector2(-1, -1)
	_active_hotspot = {}
	if _interact_btn:
		_interact_btn.visible = false
	_close_modal()
	_refresh_room_visuals()
	_update_player_node()

func _refresh_room_visuals() -> void:
	if _room_bg == null:
		return
	var room_id: String = ShiftState.current_room
	if not _rooms_config.has(room_id):
		room_id = "store_pickup"
	var cfg: Dictionary = _rooms_config[room_id]
	_room_title.text = cfg.get("title", room_id)

	var bg_path: String = cfg.get("bg", "")
	if room_id == "store_pickup" and ShiftState.pickup_task_active and cfg.has("bg_karen"):
		bg_path = cfg["bg_karen"]
	_room_bg.texture = load(bg_path)

	# Rebuild doorway markers
	for c in _doors_layer.get_children():
		c.queue_free()
	_current_room_doors = cfg.get("doors", [])
	for d in _current_room_doors:
		var r: Rect2 = d["rect"]
		var b := Button.new()
		b.text = d["label"]
		b.position = r.position
		b.size = r.size
		var is_podium: bool = (d["target"] == "PODIUM")
		UiTheme.style_button(b, Color("#1D5E3A") if is_podium else Color(0.08, 0.14, 0.24, 0.82), UiTheme.COL_YELLOW, 12)
		b.pressed.connect(_on_door_clicked.bind(d))
		_doors_layer.add_child(b)

	# Rebuild hotspots
	for c in _hotspots_layer.get_children():
		c.queue_free()
	_current_hotspots = _get_hotspots_for_room(room_id)
	for h in _current_hotspots:
		var badge := PanelContainer.new()
		badge.position = h["pos"] - Vector2(75, 42)
		badge.custom_minimum_size = Vector2(150, 30)
		UiTheme.style_panel(badge, Color(0.14, 0.11, 0.04, 0.90), UiTheme.COL_YELLOW, 2, 4)
		var lbl := Label.new()
		lbl.text = h["tag"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
		lbl.add_theme_font_size_override("font_size", 12)
		badge.add_child(lbl)
		_hotspots_layer.add_child(badge)

	# Rebuild ambush NPC if active in this room
	for c in _npc_layer.get_children():
		c.queue_free()
	_current_npc = {}
	_npc_node = null
	var ambush_id: String = cfg.get("ambush_id", "")
	if ambush_id != "" and not ShiftState.triggered_ambushes.has(ambush_id):
		for a in ShiftState.ambushes_pool:
			if a.get("id", "") == ambush_id:
				_current_npc = a
				var pos: Vector2 = cfg.get("ambush_pos", Vector2(480, 380))
				_npc_node = TextureRect.new()
				_npc_node.texture = load(a.get("sprite", "res://assets/sprites/customer_suit.png"))
				_npc_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				_npc_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				_npc_node.size = Vector2(48, 86)
				_npc_node.position = pos - Vector2(24, 72)
				_npc_layer.add_child(_npc_node)
				var ex := Label.new()
				ex.text = "?"
				ex.position = Vector2(16, -24)
				ex.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
				ex.add_theme_font_size_override("font_size", 22)
				_npc_node.add_child(ex)
				break

func _get_hotspots_for_room(room_id: String) -> Array:
	var list: Array = []
	if room_id == "store_pickup" and ShiftState.pickup_task_active:
		list.append({
			"id": "karen_pickup",
			"tag": "! KAREN'S ORDER !",
			"prompt": "Hand off Karen's Pickup Order [E]",
			"pos": Vector2(245, 420),
			"radius": 115.0
		})
	if ShiftState.fetch_stage == "CHECK_SHELF" and ShiftState.fetch_target_room == room_id:
		list.append({
			"id": "check_shelf",
			"tag": "! CHECK SHELF !",
			"prompt": "Check shelf for %s [E]" % ShiftState.fetch_item_name,
			"pos": Vector2(480, 310),
			"radius": 115.0
		})
	if room_id == "warehouse" and ShiftState.fetch_stage == "CHECK_WAREHOUSE":
		list.append({
			"id": "warehouse_pallet",
			"tag": "! DIG PALLET !",
			"prompt": "Dig pallet for %s [E]" % ShiftState.fetch_item_name,
			"pos": Vector2(360, 380),
			"radius": 120.0
		})
	if room_id == "the_hub":
		list.append({
			"id": "vending",
			"tag": "VENDING MACHINE",
			"prompt": "Stare at Vending Machine [E]",
			"pos": Vector2(260, 320),
			"radius": 100.0
		})
	return list

func _on_door_clicked(door: Dictionary) -> void:
	if _modal_open:
		return
	Sfx.play_click()
	if door["target"] == "PODIUM":
		ShiftState.return_to_podium()
	else:
		_load_room(door["target"], door["spawn"])

func _gui_input(event: InputEvent) -> void:
	if not visible or _modal_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_walk_target = event.position

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _modal_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or event.keycode == KEY_SPACE:
			if not _active_hotspot.is_empty():
				_trigger_active_hotspot()

func _process(delta: float) -> void:
	if not visible:
		return
	# Update unattended podium warning
	var secs := int(ShiftState.unattended_seconds)
	_unattended_label.text = "PODIUM EMPTY: %ds  |  DOOR QUEUE: %d" % [secs, ShiftState.waiting_at_door]

	if _modal_open:
		return

	# Movement (keyboard overrides click-to-walk)
	var move_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_vec.x += 1.0

	if move_vec.length() > 0.0:
		_walk_target = Vector2(-1, -1)
		move_vec = move_vec.normalized()
	elif _walk_target.x >= 0.0:
		var diff := _walk_target - _player_pos
		if diff.length() > 8.0:
			move_vec = diff.normalized()
		else:
			_walk_target = Vector2(-1, -1)

	if move_vec.length() > 0.0:
		_player_pos += move_vec * PLAYER_SPEED * delta
		var bounds: Rect2 = _rooms_config[ShiftState.current_room]["walk_bounds"]
		_player_pos.x = clampf(_player_pos.x, bounds.position.x, bounds.position.x + bounds.size.x)
		_player_pos.y = clampf(_player_pos.y, bounds.position.y, bounds.position.y + bounds.size.y)
		if absf(move_vec.x) > absf(move_vec.y):
			_facing = "right" if move_vec.x > 0.0 else "left"
		else:
			_facing = "down" if move_vec.y > 0.0 else "up"
		_walk_anim_t += delta * 8.0
		var frame := "walk" if int(_walk_anim_t) % 2 == 0 else "idle"
		_player_sprite.texture = _player_textures[_facing + "_" + frame]
	else:
		_player_sprite.texture = _player_textures[_facing + "_idle"]

	_update_player_node()
	_check_ambush_proximity()
	_check_hotspot_proximity()
	_check_door_proximity()

func _update_player_node() -> void:
	_player_sprite.position = _player_pos - Vector2(23, 72)
	_player_shadow.position = _player_pos - Vector2(18, 4)

func _check_door_proximity() -> void:
	for d in _current_room_doors:
		var r: Rect2 = d["rect"]
		if r.grow(8.0).has_point(_player_pos):
			_on_door_clicked(d)
			return

func _check_ambush_proximity() -> void:
	if _current_npc.is_empty():
		return
	var cfg: Dictionary = _rooms_config[ShiftState.current_room]
	var pos: Vector2 = cfg.get("ambush_pos", Vector2(480, 380))
	if _player_pos.distance_to(pos) < 88.0:
		var aid: String = _current_npc.get("id", "")
		ShiftState.triggered_ambushes[aid] = true
		_open_ambush_modal(_current_npc)
		_current_npc = {}
		if _npc_node:
			_npc_node.queue_free()
			_npc_node = null

func _check_hotspot_proximity() -> void:
	_active_hotspot = {}
	for h in _current_hotspots:
		if _player_pos.distance_to(h["pos"]) <= float(h["radius"]):
			_active_hotspot = h
			break
	if _active_hotspot.is_empty():
		_interact_btn.visible = false
	else:
		_interact_btn.text = _active_hotspot["prompt"]
		_interact_btn.visible = true

func _trigger_active_hotspot() -> void:
	if _active_hotspot.is_empty():
		return
	Sfx.play_click()
	var hid: String = _active_hotspot["id"]
	if hid == "karen_pickup":
		_open_simple_modal(
			"Store Pickup — Karen",
			"res://assets/sprites/customer_pink.png",
			"\"Finally! I've been standing here for THREE whole minutes! Just give me my air fryer.\"\n\nYou scan bin B-14, hand her the box, and survive the glare.",
			"Hand over order & finish",
			func():
				ShiftState.complete_pickup_task()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "check_shelf":
		_open_simple_modal(
			"Empty Peg — Not Downstocked!",
			"res://assets/sprites/player_down_idle.png",
			"You check the peg for %s... completely empty. Topstock is 14 feet up and nobody downstocked last night.\n\nIt's probably sitting on a pallet in the WAREHOUSE." % ShiftState.fetch_item_name,
			"Ugh... Head to the Warehouse",
			func():
				ShiftState.advance_fetch_to_warehouse()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "warehouse_pallet":
		_open_simple_modal(
			"Warehouse Pallet",
			"res://assets/sprites/player_down_idle.png",
			"You tear through three layers of shrink wrap behind the baler and actually find ONE %s!\n\nNow haul it back to the Host Podium before your customer walks out." % ShiftState.fetch_item_name,
			"Grab it & run back to Podium!",
			func():
				ShiftState.pickup_fetch_item_from_warehouse()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "vending":
		_open_simple_modal(
			"The Hub — Vending Machine",
			"res://assets/sprites/player_down_idle.png",
			"The blue Volt-Ade is stuck on coil B4. Your walkie crackles softly:\n\n\"DALE: Don't even think about hiding in The Hub, rookie.\"",
			"Back to work...",
			func():
				ShiftState.add_floor_delay_seconds(5.0)
				_close_modal()
		)

func _open_ambush_modal(ambush: Dictionary) -> void:
	Sfx.play_wrong()
	_modal_open = true
	_modal_bg.visible = true
	_modal_portrait.texture = load(ambush.get("sprite", "res://assets/sprites/customer_suit.png"))
	_modal_speaker.text = "AISLE AMBUSH — " + ambush.get("speaker", "Shopper")
	_modal_text.text = "\"" + ambush.get("prompt", "Do you work here?") + "\""
	for c in _modal_choices.get_children():
		c.queue_free()
	for ch in ambush.get("choices", []):
		var b := Button.new()
		b.text = ch.get("label", "Respond")
		b.custom_minimum_size = Vector2(0, 42)
		UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 14)
		b.pressed.connect(_on_ambush_choice.bind(ch))
		_modal_choices.add_child(b)

func _on_ambush_choice(ch: Dictionary) -> void:
	var cost := float(ch.get("time_cost", 6))
	ShiftState.add_floor_delay_seconds(cost)
	ShiftState.add_walkie("DALE", ch.get("dale_line", "Get back to the door!"), "warn")
	_modal_text.text = "\"" + ch.get("reply", "Thanks!") + "\"\n\n(Cost you %d seconds while the front podium sat empty!)" % int(cost)
	for c in _modal_choices.get_children():
		c.queue_free()
	var ok := Button.new()
	ok.text = "Keep moving"
	ok.custom_minimum_size = Vector2(0, 40)
	UiTheme.style_button(ok, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 14)
	ok.pressed.connect(_close_modal)
	_modal_choices.add_child(ok)

func _open_simple_modal(title: String, portrait_path: String, body: String, btn_label: String, callback: Callable) -> void:
	_modal_open = true
	_modal_bg.visible = true
	_modal_portrait.texture = load(portrait_path)
	_modal_speaker.text = title
	_modal_text.text = body
	for c in _modal_choices.get_children():
		c.queue_free()
	var b := Button.new()
	b.text = btn_label
	b.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(b, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 15)
	b.pressed.connect(callback)
	_modal_choices.add_child(b)

func _close_modal() -> void:
	_modal_open = false
	_modal_bg.visible = false
