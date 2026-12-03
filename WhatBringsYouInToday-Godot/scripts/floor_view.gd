extends Control

const DialogueBoxScript: Script = preload("res://scripts/dialogue_box.gd")

const VIEW_WIDTH: float = 1280.0
const VIEW_HEIGHT: float = 656.0
const PLAYER_SPEED: float = 280.0

var _room_bg: TextureRect
var _room_title: Label
var _unattended_banner: PanelContainer
var _unattended_label: Label
var _doors_layer: Control
var _hotspots_layer: Control
var _npc_layer: Control

var _player_sprite: TextureRect
var _player_shadow: ColorRect
var _pushed_cart_sprite: Sprite2D
var _room_cart_sprite: Sprite2D
var _alibi_toast_panel: PanelContainer
var _alibi_toast_label: Label
var _alibi_toast_timer: float = 0.0
var _fallback_cart_textures: Dictionary = {}
var _player_pos: Vector2 = Vector2(640.0, 480.0)
var _walk_target: Vector2 = Vector2(-1.0, -1.0)
var _facing: String = "down"
var _walk_anim_t: float = 0.0

var _interact_btn: Button
var _active_hotspot: Dictionary = {}

# Modal overlay + reusable JRPG DialogueBox for ambushes, Rachel pickup, shelf/pallet/vending checks
var _modal_bg: ColorRect
var _floor_dialogue: Control
var _modal_open: bool = false

var _player_textures: Dictionary = {}
var _rooms_config: Dictionary = {}
var _current_room_doors: Array = []
var _current_hotspots: Array = []
var _current_npc: Dictionary = {}
var _npc_node: TextureRect = null


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_load_player_textures()
	_define_rooms()
	_build_ui()
	ShiftState.task_updated.connect(_refresh_room_visuals)


func _load_player_textures() -> void:
	for dir in ["down", "up", "left", "right"]:
		_player_textures[dir + "_idle"] = ShiftState.safe_load_texture("res://assets/sprites/player_%s_idle.png" % dir)
		_player_textures[dir + "_walk"] = ShiftState.safe_load_texture("res://assets/sprites/player_%s_walk.png" % dir)


func _define_rooms() -> void:
	_rooms_config = {
		"store_pickup": {
			"title": "STORE PICKUP, CHECKOUT & TECH BENCH",
			"bg": "res://assets/rooms/store_pickup.png",
			"bg_pickup_active": "res://assets/rooms/store_pickup_karen.png",
			"walk_bounds": Rect2(84.0, 224.0, 1112.0, 356.0),
			"doors": [
				{"label": "<- PORTABLE AUDIO", "target": "portable_audio", "rect": Rect2(14.0, 310.0, 148.0, 116.0), "spawn": Vector2(1070.0, 290.0)},
				{"label": "^ COMPUTERS ^", "target": "computers", "rect": Rect2(540.0, 195.0, 200.0, 60.0), "spawn": Vector2(640.0, 520.0)},
				{"label": "v RETURN TO HOST PODIUM v", "target": "PODIUM", "rect": Rect2(490.0, 560.0, 300.0, 56.0), "spawn": Vector2(640.0, 480.0)}
			]
		},
		"portable_audio": {
			"title": "PORTABLE AUDIO",
			"bg": "res://assets/rooms/portable_audio.png",
			"walk_bounds": Rect2(84.0, 206.0, 1112.0, 374.0),
			"doors": [
				{"label": "STORE PICKUP ->", "target": "store_pickup", "rect": Rect2(1118.0, 226.0, 148.0, 108.0), "spawn": Vector2(205.0, 370.0)},
				{"label": "<- WAREHOUSE", "target": "warehouse", "rect": Rect2(14.0, 310.0, 148.0, 116.0), "spawn": Vector2(1070.0, 290.0)},
				{"label": "^ HOME THEATER ^", "target": "home_theater", "rect": Rect2(530.0, 175.0, 220.0, 56.0), "spawn": Vector2(640.0, 520.0)}
			],
			"ambush_id": "hdmi_wifi",
			"ambush_pos": Vector2(626.0, 380.0)
		},
		"computers": {
			"title": "COMPUTERS",
			"bg": "res://assets/rooms/computers.png",
			"walk_bounds": Rect2(84.0, 206.0, 1112.0, 374.0),
			"doors": [
				{"label": "v STORE PICKUP v", "target": "store_pickup", "rect": Rect2(530.0, 560.0, 220.0, 56.0), "spawn": Vector2(640.0, 285.0)},
				{"label": "<- HOME THEATER", "target": "home_theater", "rect": Rect2(14.0, 310.0, 148.0, 116.0), "spawn": Vector2(1070.0, 290.0)}
			],
			"ambush_id": "printer_ink_trap",
			"ambush_pos": Vector2(720.0, 395.0)
		},
		"home_theater": {
			"title": "HOME THEATER",
			"bg": "res://assets/rooms/home_theater.png",
			"walk_bounds": Rect2(84.0, 206.0, 1112.0, 374.0),
			"doors": [
				{"label": "COMPUTERS ->", "target": "computers", "rect": Rect2(1118.0, 226.0, 148.0, 108.0), "spawn": Vector2(205.0, 370.0)},
				{"label": "v PORTABLE AUDIO v", "target": "portable_audio", "rect": Rect2(530.0, 560.0, 220.0, 56.0), "spawn": Vector2(640.0, 260.0)},
				{"label": "<- THE HUB (BREAKROOM)", "target": "the_hub", "rect": Rect2(14.0, 310.0, 160.0, 116.0), "spawn": Vector2(1065.0, 290.0)}
			]
		},
		"warehouse": {
			"title": "WAREHOUSE (BACKROOM)",
			"bg": "res://assets/rooms/warehouse.png",
			"walk_bounds": Rect2(84.0, 206.0, 1112.0, 374.0),
			"doors": [
				{"label": "PORTABLE AUDIO ->", "target": "portable_audio", "rect": Rect2(1118.0, 226.0, 148.0, 108.0), "spawn": Vector2(205.0, 370.0)},
				{"label": "^ THE HUB ^", "target": "the_hub", "rect": Rect2(540.0, 175.0, 200.0, 56.0), "spawn": Vector2(640.0, 520.0)}
			]
		},
		"the_hub": {
			"title": "THE HUB (BREAKROOM)",
			"bg": "res://assets/rooms/the_hub.png",
			"walk_bounds": Rect2(84.0, 206.0, 1112.0, 374.0),
			"doors": [
				{"label": "HOME THEATER ->", "target": "home_theater", "rect": Rect2(1118.0, 226.0, 148.0, 108.0), "spawn": Vector2(215.0, 370.0)},
				{"label": "v WAREHOUSE v", "target": "warehouse", "rect": Rect2(540.0, 560.0, 200.0, 56.0), "spawn": Vector2(640.0, 265.0)}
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

	# Blue Shirt Player (matched to 1280x656 store room adult NPC proportions)
	_player_shadow = ColorRect.new()
	_player_shadow.color = Color(0.0, 0.0, 0.0, 0.45)
	_player_shadow.size = Vector2(68.0, 18.0)
	_player_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_shadow)

	_pushed_cart_sprite = Sprite2D.new()
	_pushed_cart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pushed_cart_sprite.scale = Vector2(1.85, 1.85)
	_pushed_cart_sprite.visible = false
	add_child(_pushed_cart_sprite)

	_player_sprite = TextureRect.new()
	_player_sprite.texture = _player_textures["down_idle"] as Texture2D
	_player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_sprite.size = Vector2(92.0, 164.0)
	_player_sprite.z_index = 1
	_player_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_sprite)

	# Room title badge
	var title_panel: PanelContainer = PanelContainer.new()
	title_panel.position = Vector2(14.0, 12.0)
	UiTheme.style_panel(title_panel, Color(0.07, 0.10, 0.16, 0.90), UiTheme.COL_BLUE, 3, 8)
	add_child(title_panel)
	_room_title = Label.new()
	_room_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_room_title, 15)
	title_panel.add_child(_room_title)

	# Unattended Podium warning pill (top-right: shoppers walk past the empty stand ungreeted!)
	_unattended_banner = PanelContainer.new()
	_unattended_banner.position = Vector2(VIEW_WIDTH - 418.0, 12.0)
	_unattended_banner.custom_minimum_size = Vector2(404.0, 36.0)
	UiTheme.style_panel(_unattended_banner, Color(0.45, 0.11, 0.11, 0.92), UiTheme.COL_RED, 3, 7)
	add_child(_unattended_banner)
	_unattended_label = Label.new()
	_unattended_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unattended_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	UiTheme.apply_sans_bold_font(_unattended_label, 12)
	_unattended_banner.add_child(_unattended_label)

	# Inner-thought toast banner for stray-cart alibi pickups
	_alibi_toast_panel = PanelContainer.new()
	_alibi_toast_panel.position = Vector2(VIEW_WIDTH * 0.5 - 300.0, 56.0)
	_alibi_toast_panel.custom_minimum_size = Vector2(600.0, 44.0)
	_alibi_toast_panel.visible = false
	_alibi_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_alibi_toast_panel, UiTheme.COL_THOUGHT_BG, UiTheme.COL_GREEN, 2, 8)
	add_child(_alibi_toast_panel)
	_alibi_toast_label = Label.new()
	_alibi_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_alibi_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alibi_toast_label.add_theme_color_override("font_color", UiTheme.COL_THOUGHT_TEXT)
	_alibi_toast_label.add_theme_font_size_override("font_size", 13)
	_alibi_toast_panel.add_child(_alibi_toast_label)

	# Context interact button (bottom center, clear of bottom doorway)
	_interact_btn = Button.new()
	_interact_btn.position = Vector2(VIEW_WIDTH * 0.5 - 175.0, VIEW_HEIGHT - 156.0)
	_interact_btn.custom_minimum_size = Vector2(350.0, 44.0)
	UiTheme.style_button(_interact_btn, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 15)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(_trigger_active_hotspot)
	add_child(_interact_btn)

	# Bottom control hint
	var hint_panel: PanelContainer = PanelContainer.new()
	hint_panel.position = Vector2(14.0, VIEW_HEIGHT - 40.0)
	UiTheme.style_panel(hint_panel, Color(0.07, 0.10, 0.16, 0.85), UiTheme.COL_BORDER, 2, 5)
	add_child(hint_panel)
	var hint: Label = Label.new()
	hint.text = "[WASD / Arrows / Click] Walk   |   [E / Space] Interact   |   Walk to Entrance to Return to Podium"
	hint.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	hint.add_theme_font_size_override("font_size", 12)
	hint_panel.add_child(hint)

	# Modal backdrop + JRPG DialogueBox for floor interactions & aisle ambushes
	_modal_bg = ColorRect.new()
	_modal_bg.color = Color(0.02, 0.03, 0.06, 0.74)
	_modal_bg.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_modal_bg.visible = false
	add_child(_modal_bg)

	_floor_dialogue = DialogueBoxScript.new()
	_modal_bg.add_child(_floor_dialogue)
	_floor_dialogue.pin_bottom(64.0, 564.0, 1032.0, 224.0)


func on_entered_floor(room_id: String) -> void:
	_load_room(room_id, Vector2(640.0, 485.0))


func _load_room(room_id: String, spawn_pos: Vector2) -> void:
	ShiftState.current_room = room_id
	_player_pos = spawn_pos
	_walk_target = Vector2(-1.0, -1.0)
	_active_hotspot = {}
	if _interact_btn != null:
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
	var cfg: Dictionary = _rooms_config[room_id] as Dictionary
	_room_title.text = str(cfg.get("title", room_id))

	var bg_path: String = str(cfg.get("bg", ""))
	var fallback_bg: String = bg_path
	if room_id == "store_pickup" and ShiftState.pickup_task_active and cfg.has("bg_pickup_active"):
		bg_path = str(cfg["bg_pickup_active"])
	_room_bg.texture = ShiftState.safe_load_texture(bg_path, fallback_bg)

	# Rebuild doorway markers
	for c in _doors_layer.get_children():
		c.queue_free()
	_current_room_doors = cfg.get("doors", []) as Array
	for raw_d in _current_room_doors:
		if not (raw_d is Dictionary):
			continue
		var d: Dictionary = raw_d as Dictionary
		var r: Rect2 = d["rect"] as Rect2
		var b: Button = Button.new()
		b.text = str(d["label"])
		b.position = r.position
		b.size = r.size
		var is_podium: bool = (str(d["target"]) == "PODIUM")
		UiTheme.style_button(b, Color("#1D5E3A") if is_podium else Color(0.08, 0.14, 0.24, 0.86), UiTheme.COL_YELLOW, 12)
		b.pressed.connect(_on_door_clicked.bind(d))
		_doors_layer.add_child(b)

	# Rebuild hotspots
	for c in _hotspots_layer.get_children():
		c.queue_free()
	_current_hotspots = _get_hotspots_for_room(room_id)
	for raw_h in _current_hotspots:
		if not (raw_h is Dictionary):
			continue
		var h: Dictionary = raw_h as Dictionary
		var badge: PanelContainer = PanelContainer.new()
		var is_cart_hs: bool = (str(h.get("id", "")) == "stray_cart")
		var bw: float = 208.0 if is_cart_hs else 164.0
		var pos_v: Vector2 = h["pos"] as Vector2
		badge.position = pos_v - Vector2(bw * 0.5, 50.0 if is_cart_hs else 42.0)
		badge.custom_minimum_size = Vector2(bw, 30.0)
		UiTheme.style_panel(
			badge,
			Color(0.08, 0.20, 0.14, 0.92) if is_cart_hs else Color(0.14, 0.11, 0.04, 0.90),
			UiTheme.COL_GREEN if is_cart_hs else UiTheme.COL_YELLOW,
			2,
			4
		)
		var lbl: Label = Label.new()
		lbl.text = str(h["tag"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", UiTheme.COL_GREEN if is_cart_hs else UiTheme.COL_YELLOW)
		lbl.add_theme_font_size_override("font_size", 11 if is_cart_hs else 12)
		badge.add_child(lbl)
		_hotspots_layer.add_child(badge)

	# Rebuild ambush NPC & stray alibi cart if active in this room
	for c in _npc_layer.get_children():
		c.queue_free()
	_current_npc = {}
	_npc_node = null
	_room_cart_sprite = null

	if ShiftState.room_stray_carts.has(room_id) and not ShiftState.pushing_day_cart:
		var cart_info: Dictionary = ShiftState.room_stray_carts[room_id] as Dictionary
		var c_type: String = str(cart_info.get("type", "blue_modern"))
		var c_pos: Vector2 = cart_info.get("pos", Vector2(960.0, 440.0)) as Vector2
		var cart_shadow: ColorRect = ColorRect.new()
		cart_shadow.color = Color(0.0, 0.0, 0.0, 0.40)
		cart_shadow.size = Vector2(64.0, 20.0)
		cart_shadow.position = c_pos - Vector2(32.0, 4.0)
		cart_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_npc_layer.add_child(cart_shadow)

		_room_cart_sprite = Sprite2D.new()
		_room_cart_sprite.texture = _get_cart_texture_or_fallback(c_type)
		_room_cart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_room_cart_sprite.position = c_pos - Vector2(0.0, 28.0)
		_room_cart_sprite.rotation = -0.22
		_room_cart_sprite.scale = Vector2(1.85, 1.85)
		_npc_layer.add_child(_room_cart_sprite)

	var ambush_id: String = str(cfg.get("ambush_id", ""))
	if ambush_id != "" and not ShiftState.triggered_ambushes.has(ambush_id):
		for raw_a in ShiftState.ambushes_pool:
			if not (raw_a is Dictionary):
				continue
			var a: Dictionary = raw_a as Dictionary
			if str(a.get("id", "")) == ambush_id:
				_current_npc = a
				var pos: Vector2 = cfg.get("ambush_pos", Vector2(640.0, 380.0)) as Vector2
				_npc_node = TextureRect.new()
				_npc_node.texture = ShiftState.safe_load_texture(
					str(a.get("sprite", "res://assets/sprites/customer_suit.png")),
					"res://assets/sprites/customer_suit.png"
				)
				_npc_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_npc_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				_npc_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				_npc_node.size = Vector2(94.0, 168.0)
				_npc_node.position = pos - Vector2(47.0, 152.0)
				_npc_layer.add_child(_npc_node)
				var ex: Label = Label.new()
				ex.text = "?"
				ex.position = Vector2(38.0, -28.0)
				ex.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
				ex.add_theme_font_size_override("font_size", 26)
				_npc_node.add_child(ex)
				break


func _get_hotspots_for_room(room_id: String) -> Array:
	var list: Array = []
	if room_id == "store_pickup" and ShiftState.pickup_task_active:
		list.append({
			"id": "rachel_pickup",
			"tag": "! RACHEL'S PICKUP !",
			"prompt": "Hand off Rachel's Pickup Order [E]",
			"pos": Vector2(325.0, 420.0),
			"radius": 120.0
		})
	if ShiftState.fetch_stage == "CHECK_SHELF" and ShiftState.fetch_target_room == room_id:
		list.append({
			"id": "check_shelf",
			"tag": "! CHECK SHELF !",
			"prompt": "Check shelf for %s [E]" % ShiftState.fetch_item_name,
			"pos": Vector2(640.0, 310.0),
			"radius": 120.0
		})
	if room_id == "warehouse" and ShiftState.fetch_stage == "CHECK_WAREHOUSE":
		list.append({
			"id": "warehouse_pallet",
			"tag": "! DIG PALLET !",
			"prompt": "Dig pallet for %s [E]" % ShiftState.fetch_item_name,
			"pos": Vector2(480.0, 380.0),
			"radius": 125.0
		})
	if room_id == "the_hub":
		list.append({
			"id": "vending",
			"tag": "VENDING MACHINE",
			"prompt": "Stare at Vending Machine [E]",
			"pos": Vector2(345.0, 320.0),
			"radius": 105.0
		})
	if ShiftState.room_stray_carts.has(room_id) and not ShiftState.pushing_day_cart:
		var sc_info: Dictionary = ShiftState.room_stray_carts[room_id] as Dictionary
		var sc_type: String = str(sc_info.get("type", "blue_modern"))
		var sc_pos: Vector2 = sc_info.get("pos", Vector2(960.0, 440.0)) as Vector2
		list.append({
			"id": "stray_cart",
			"tag": "[STRAY CART - GRAB ALIBI]",
			"prompt": "Grab Stray %s (Walkie Alibi) [E]" % ShiftState.get_cart_type_label(sc_type),
			"pos": sc_pos,
			"radius": 110.0
		})
	return list


func _on_door_clicked(door: Dictionary) -> void:
	if _modal_open:
		return
	Sfx.play_click()
	if str(door["target"]) == "PODIUM":
		ShiftState.return_to_podium()
	else:
		_load_room(str(door["target"]), door["spawn"] as Vector2)


func _gui_input(event: InputEvent) -> void:
	if not visible or _modal_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_walk_target = mb.position


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _modal_open:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_E or ke.keycode == KEY_SPACE:
				if not _active_hotspot.is_empty():
					_trigger_active_hotspot()
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	# Update unattended podium warning + Alibi Shield indicator (shoppers walk straight past ungreeted!)
	var secs: int = int(ShiftState.unattended_seconds)
	if ShiftState.pushing_day_cart:
		_unattended_label.text = "PODIUM EMPTY: %ds  |  ALIBI SHIELD READY!" % secs
	else:
		_unattended_label.text = "PODIUM EMPTY: %ds  |  WALKED PAST UNGREETED: %d" % [secs, ShiftState.ungreeted_walk_ins]

	if _alibi_toast_timer > 0.0:
		_alibi_toast_timer = maxf(0.0, _alibi_toast_timer - delta)
		if _alibi_toast_timer <= 0.0 and _alibi_toast_panel != null:
			_alibi_toast_panel.visible = false

	if _modal_open:
		return

	# Movement (keyboard overrides click-to-walk)
	var move_vec: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_vec.x += 1.0

	if move_vec.length() > 0.0:
		_walk_target = Vector2(-1.0, -1.0)
		move_vec = move_vec.normalized()
	elif _walk_target.x >= 0.0:
		var diff: Vector2 = _walk_target - _player_pos
		if diff.length() > 8.0:
			move_vec = diff.normalized()
		else:
			_walk_target = Vector2(-1.0, -1.0)

	if move_vec.length() > 0.0:
		_player_pos += move_vec * PLAYER_SPEED * delta
		var cfg: Dictionary = _rooms_config[ShiftState.current_room] as Dictionary
		var bounds: Rect2 = cfg["walk_bounds"] as Rect2
		_player_pos.x = clampf(_player_pos.x, bounds.position.x, bounds.position.x + bounds.size.x)
		_player_pos.y = clampf(_player_pos.y, bounds.position.y, bounds.position.y + bounds.size.y)
		if absf(move_vec.x) > absf(move_vec.y):
			_facing = "right" if move_vec.x > 0.0 else "left"
		else:
			_facing = "down" if move_vec.y > 0.0 else "up"
		_walk_anim_t += delta * 8.0
		var frame: String = "walk" if int(_walk_anim_t) % 2 == 0 else "idle"
		_player_sprite.texture = _player_textures[_facing + "_" + frame] as Texture2D
	else:
		_player_sprite.texture = _player_textures[_facing + "_idle"] as Texture2D

	_update_player_node()
	_check_ambush_proximity()
	_check_hotspot_proximity()
	_check_door_proximity()


func _update_player_node() -> void:
	_player_sprite.position = _player_pos - Vector2(46.0, 148.0)
	_player_shadow.position = _player_pos - Vector2(34.0, 8.0)
	if _pushed_cart_sprite == null:
		return
	if ShiftState.pushing_day_cart:
		_pushed_cart_sprite.visible = true
		_pushed_cart_sprite.texture = _get_cart_texture_or_fallback(ShiftState.pushing_day_cart_type)
		match _facing:
			"up":
				_pushed_cart_sprite.position = _player_pos + Vector2(0.0, -104.0)
				_pushed_cart_sprite.rotation = 0.0
				_pushed_cart_sprite.z_index = 0
			"down":
				_pushed_cart_sprite.position = _player_pos + Vector2(0.0, 22.0)
				_pushed_cart_sprite.rotation = PI
				_pushed_cart_sprite.z_index = 2
			"right":
				_pushed_cart_sprite.position = _player_pos + Vector2(62.0, -38.0)
				_pushed_cart_sprite.rotation = PI * 0.5
				_pushed_cart_sprite.z_index = 2
			_:
				_pushed_cart_sprite.position = _player_pos + Vector2(-62.0, -38.0)
				_pushed_cart_sprite.rotation = -PI * 0.5
				_pushed_cart_sprite.z_index = 2
	else:
		_pushed_cart_sprite.visible = false


func _get_cart_texture_or_fallback(cart_type: String) -> Texture2D:
	var path: String = ShiftState.get_cart_type_sprite_path(cart_type)
	var real_tex: Texture2D = ShiftState.safe_load_texture(path)
	if real_tex != null:
		return real_tex
	if _fallback_cart_textures.has(cart_type):
		return _fallback_cart_textures[cart_type] as Texture2D
	var img: Image = Image.create(36, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var frame_col: Color = Color("#2B72D6")
	var handle_col: Color = Color("#F7D02C")
	match cart_type:
		"flatbed_tv":
			frame_col = Color("#D9822B")
			handle_col = Color("#4A5568")
		"half_kid":
			frame_col = Color("#319795")
			handle_col = Color("#2B72D6")
		"full_5yr":
			frame_col = Color("#909AA8")
			handle_col = Color("#2B6CB0")
		"full_10yr":
			frame_col = Color("#A87556")
			handle_col = Color("#718096")
	img.fill_rect(Rect2i(6, 5, 24, 34), Color(frame_col.r, frame_col.g, frame_col.b, 0.85))
	img.fill_rect(Rect2i(9, 8, 18, 26), Color(0.10, 0.13, 0.18, 0.65))
	img.fill_rect(Rect2i(5, 39, 26, 5), handle_col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_cart_textures[cart_type] = tex
	return tex


func _check_door_proximity() -> void:
	for raw_d in _current_room_doors:
		if not (raw_d is Dictionary):
			continue
		var d: Dictionary = raw_d as Dictionary
		var r: Rect2 = d["rect"] as Rect2
		if r.grow(8.0).has_point(_player_pos):
			_on_door_clicked(d)
			return


func _check_ambush_proximity() -> void:
	if _current_npc.is_empty():
		return
	var cfg: Dictionary = _rooms_config[ShiftState.current_room] as Dictionary
	var pos: Vector2 = cfg.get("ambush_pos", Vector2(640.0, 380.0)) as Vector2
	if _player_pos.distance_to(pos) < 92.0:
		var aid: String = str(_current_npc.get("id", ""))
		ShiftState.triggered_ambushes[aid] = true
		_open_ambush_modal(_current_npc)
		_current_npc = {}
		if _npc_node != null:
			_npc_node.queue_free()
			_npc_node = null


func _check_hotspot_proximity() -> void:
	_active_hotspot = {}
	for raw_h in _current_hotspots:
		if not (raw_h is Dictionary):
			continue
		var h: Dictionary = raw_h as Dictionary
		var h_pos: Vector2 = h["pos"] as Vector2
		if _player_pos.distance_to(h_pos) <= float(h["radius"]):
			_active_hotspot = h
			break
	if _active_hotspot.is_empty():
		_interact_btn.visible = false
	else:
		_interact_btn.text = str(_active_hotspot["prompt"])
		_interact_btn.visible = true


func _trigger_active_hotspot() -> void:
	if _active_hotspot.is_empty():
		return
	Sfx.play_click()
	var hid: String = str(_active_hotspot["id"])
	if hid == "rachel_pickup":
		var task: Dictionary = ShiftState.get_pickup_task_data()
		var cust_name: String = str(task.get("customer_name", "Fed-Up Pickup Customer (Rachel)"))
		var p_primary: String = str(task.get("portrait", "res://assets/portraits/frustrated_pickup_regular_angry.png"))
		var p_fallback: String = str(task.get("portrait_fallback", "res://assets/portraits/impatient_shopper_neutral.png"))
		var voice_id: String = str(task.get("voice", "karen"))
		var body_line: String = str(task.get(
			"pickup_greeting",
			"\"Excuse me... I've been standing beside twelve miserable people in those Tech Bench waiting chairs listening to your counter phone ring off the hook! Can somebody PLEASE just scan my air fryer pickup?!\"\n\nYou check bin B-14 behind the ringing phones and scan her pickup slip cleanly."
		))
		_open_simple_modal(
			cust_name,
			p_primary,
			p_fallback,
			voice_id,
			false,
			body_line,
			"Hand over air fryer & finish cover",
			func() -> void:
				ShiftState.complete_pickup_task()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "check_shelf":
		_open_simple_modal(
			"You, Empty Peg (Not Downstocked)",
			ShiftState.get_player_portrait("neutral"),
			"",
			"player",
			false,
			"\"Empty peg for the %s. Topstock is fourteen feet up and closing crew didn't downstock a thing last night... Guaranteed it's sitting on a shrink-wrapped pallet in the Warehouse.\"" % ShiftState.fetch_item_name,
			"Head to the Warehouse",
			func() -> void:
				ShiftState.advance_fetch_to_warehouse()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "warehouse_pallet":
		_open_simple_modal(
			"You, Warehouse Pallet",
			ShiftState.get_player_portrait("neutral"),
			"",
			"player",
			false,
			"\"Three layers of shrink wrap behind the cardboard baler, and... bingo. One %s left. Better sprint this back to the front podium before MOD writes me up.\"" % ShiftState.fetch_item_name,
			"Grab it & run back to Podium!",
			func() -> void:
				ShiftState.pickup_fetch_item_from_warehouse()
				_close_modal()
				_refresh_room_visuals()
		)
	elif hid == "vending":
		_open_simple_modal(
			"Internal Monologue - The Hub Vending Machine",
			ShiftState.get_player_portrait("dead_inside"),
			ShiftState.get_player_portrait("neutral"),
			"player",
			true,
			"(The blue Volt-Ade is wedged sideways on coil B4 like a load-bearing structural beam. Dale warned me on Day 2 never to trust B4... and if MOD catches me lingering in The Hub while shoppers walk past the empty podium ungreeted, that's an instant write-up.)",
			"Step away from coil B4...",
			func() -> void:
				ShiftState.add_floor_delay_seconds(5.0)
				ShiftState.add_walkie(
					"WAREHOUSE",
					"Yo Host, saw your shadow by the Hub vending machine... don't put a dollar in B4, that Volt-Ade's been stuck there since September.",
					"normal"
				)
				_close_modal()
		)
	elif hid == "stray_cart":
		var r_id: String = ShiftState.current_room
		if not ShiftState.room_stray_carts.has(r_id) or ShiftState.pushing_day_cart:
			return
		var sc: Dictionary = ShiftState.room_stray_carts[r_id] as Dictionary
		var c_type: String = str(sc.get("type", "blue_modern"))
		ShiftState.room_stray_carts.erase(r_id)
		ShiftState.pushing_day_cart = true
		ShiftState.pushing_day_cart_type = c_type
		Sfx.play_cart_roll()
		var thought_text: String = "Got a cart. If MOD asks why I left the stand, 'bringing a stray cart up front' is bulletproof, plus one less cart out in the freezing lot tonight."
		if _alibi_toast_label != null and _alibi_toast_panel != null:
			_alibi_toast_label.text = "(" + thought_text + ")"
			_alibi_toast_panel.visible = true
			_alibi_toast_timer = 6.0
		ShiftState.task_updated.emit()
		ShiftState.state_updated.emit()
		_refresh_room_visuals()
		_update_player_node()


func _open_ambush_modal(ambush: Dictionary) -> void:
	Sfx.play_ambush_sting()
	_modal_open = true
	_modal_bg.visible = true
	_floor_dialogue.clear_actions()

	var speaker_name: String = str(ambush.get("speaker", "Shopper"))
	var p_primary: String = str(ambush.get("portrait", ""))
	var p_fallback: String = str(ambush.get("sprite", "res://assets/sprites/customer_suit.png"))
	var voice_id: String = str(ambush.get("voice", Sfx.voice_for_speaker(speaker_name)))

	var choices_arr: Array = ambush.get("choices", []) as Array
	for raw_ch in choices_arr:
		if raw_ch is Dictionary:
			var ch: Dictionary = raw_ch as Dictionary
			var b: Button = Button.new()
			b.text = str(ch.get("label", "Respond"))
			b.custom_minimum_size = Vector2(0.0, 40.0)
			UiTheme.style_button(b, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 14)
			b.pressed.connect(_on_ambush_choice.bind(ambush, ch))
			_floor_dialogue.actions_container.add_child(b)

	_floor_dialogue.show_dialogue(
		"AISLE AMBUSH - " + speaker_name,
		"\"" + str(ambush.get("prompt", "Do you work here?")) + "\"",
		p_primary,
		voice_id,
		false,
		p_fallback
	)


func _on_ambush_choice(ambush: Dictionary, ch: Dictionary) -> void:
	var cost: float = float(ch.get("time_cost", 6))
	ShiftState.add_floor_delay_seconds(cost)
	var r_sender: String = str(ch.get("radio_sender", "MOD"))
	var r_line: String = str(ch.get("radio_line", "Host, shoppers are walking past an empty podium... get back up front!"))
	ShiftState.add_walkie(r_sender, r_line, "warn")

	_floor_dialogue.clear_actions()
	var ok: Button = Button.new()
	ok.text = "Keep moving"
	ok.custom_minimum_size = Vector2(0.0, 40.0)
	UiTheme.style_button(ok, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 14)
	ok.pressed.connect(_close_modal)
	_floor_dialogue.actions_container.add_child(ok)

	var speaker_name: String = str(ambush.get("speaker", "Shopper"))
	var p_primary: String = str(ambush.get("portrait", ""))
	var p_fallback: String = str(ambush.get("sprite", "res://assets/sprites/customer_suit.png"))
	var voice_id: String = str(ambush.get("voice", Sfx.voice_for_speaker(speaker_name)))

	_floor_dialogue.show_dialogue(
		"AISLE AMBUSH - " + speaker_name,
		"\"" + str(ch.get("reply", "Thanks!")) + "\"\n\n(Cost you %d seconds while shoppers walked past the empty podium!)" % int(cost),
		p_primary,
		voice_id,
		false,
		p_fallback
	)


func _open_simple_modal(
	title: String,
	portrait_path: String,
	portrait_fallback: String,
	voice_id: String,
	is_inner_thought: bool,
	body: String,
	btn_label: String,
	callback: Callable
) -> void:
	_modal_open = true
	_modal_bg.visible = true
	_floor_dialogue.clear_actions()

	var b: Button = Button.new()
	b.text = btn_label
	b.custom_minimum_size = Vector2(0.0, 42.0)
	UiTheme.style_button(b, UiTheme.COL_YELLOW, UiTheme.COL_BORDER, 15)
	b.pressed.connect(callback)
	_floor_dialogue.actions_container.add_child(b)

	_floor_dialogue.show_dialogue(
		title,
		body,
		portrait_path,
		voice_id,
		is_inner_thought,
		portrait_fallback
	)


func _close_modal() -> void:
	_modal_open = false
	_modal_bg.visible = false
	if _floor_dialogue != null:
		_floor_dialogue.finish_typing()
