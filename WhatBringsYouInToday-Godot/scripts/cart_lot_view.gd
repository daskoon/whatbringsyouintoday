extends Control

## Deep Top-Down Sloped Night Parking-Lot Cart Collection Engine (Store #0412)
## Models Creative Director Tom's lived closing routine:
## - 1920x1440 sloped hill lot rendered in a dedicated SubViewport (night CanvasModulate + PointLight2D + additive blooms)
## - 6-inch concrete sidewalk curb vs. single flush ADA crosswalk ramp
## - 5 incompatible cart fleet geometries (25 total store inventory) + articulated lever-arm stack physics
## - Dual-wielding ([E] front stack + [Q] left-hip tow), [X] 1-cart curb-hop split, [R] hand-warming
## - Gravity + October wind gusts, runaway cart car-dent alarms, departing cars, & the 8:53 PM Wireless-Mouse Fire-Lane SUV

const CONFIG_PATH: String = "res://data/cart_lot_config.json"
const VIEW_WIDTH: float = 960.0
const VIEW_HEIGHT: float = 656.0
const WORLD_W: float = 1920.0
const WORLD_H: float = 1440.0

## Parked for potential future winter act per Creative Director (keeps code intact without active meter/buttons)
const ENABLE_COLD_HANDS_MECHANIC: bool = false

const CART_ORDER: Array[String] = [
	"flatbed_tv",
	"half_kid",
	"blue_modern",
	"full_5yr",
	"full_10yr"
]

var _config: Dictionary = {}
var _slope_dir: Vector2 = Vector2(-0.20, 0.98).normalized()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# SubViewport & Layered Night World
var _sub_vpc: SubViewportContainer
var _sub_vp: SubViewport
var _world_root: Node2D
var _ground_drawer: Node2D
var _entity_drawer: Node2D
var _canopy_drawer: Node2D
var _canvas_mod: CanvasModulate
var _point_lights_root: Node2D
var _additive_layer: CanvasLayer
var _additive_root: Node2D
var _camera: Camera2D
var _add_mat: CanvasItemMaterial

# Dynamic light references
var _player_point_light: PointLight2D
var _player_glow_sprite: Sprite2D
var _vestibule_point_light: PointLight2D

# Procedural fallback textures & cached sprites
var _fallback_textures: Dictionary = {}
var _player_textures: Dictionary = {}
var _tex_light_radial: Texture2D
var _tex_headlight_cone: Texture2D

# Cart inventory & fleet definitions
var _cart_defs: Dictionary = {}
var _vestibule_counts: Dictionary = {}
var _loose_carts: Array[Dictionary] = []

# Player & Articulated Stack Kinematics
var _player_pos: Vector2 = Vector2(580.0, 195.0)
var _player_vel: Vector2 = Vector2.ZERO
var _heading_angle: float = PI # 0 = UP (-Y), PI = DOWN (+Y)
var _ang_vel: float = 0.0
var _facing_cardinal: String = "down"
var _walk_anim_t: float = 0.0
var _click_walk_target: Vector2 = Vector2(-1.0, -1.0)

# Primary ([E] Right/Front) & Secondary ([Q] Left-Hip Dual-Wield) Held Stacks
var _primary_type: String = ""
var _primary_count: int = 0
var _primary_seg_angles: Array[float] = []
var _secondary_type: String = ""
var _secondary_count: int = 0
var _secondary_seg_angle: float = PI

# Bogged pull-out state, curb-hop state, & 10-yr caster wobble
var _bog_pull_active: bool = false
var _bog_pull_timer: float = 0.0
var _curb_hop_slow_timer: float = 0.0
var _curb_hop_sfx_cd: float = 0.0
var _curb_block_cd: float = 0.0
var _mismatch_cd: float = 0.0
var _wobble_phase: float = 0.0

# Cold Metal Handles & Breath Puffs
var _hand_warmth: float = 100.0
var _rub_hands_timer: float = 0.0
var _numb_shiver_timer: float = 0.0
var _breath_timer: float = 0.8
var _breath_puffs: Array[Dictionary] = []

# Sliding Vestibule Doors
var _door_open_ratio: float = 0.0
var _door_was_open: bool = false

# Wind Gusts, Leaves, Sparks & Floating Popups
var _night_elapsed: float = 0.0
var _wind_gust_active: bool = false
var _wind_gust_timer: float = 0.0
var _next_gust_in: float = 14.0
var _leaves: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _cam_pos: Vector2 = Vector2(580.0, 340.0)
var _cam_shake: float = 0.0

# Lot Obstacles, Cars, Pike Traffic & Wireless-Mouse Fire-Lane Event
var _islands: Array[Dictionary] = []
var _bollards: Array[Vector2] = []
var _delineators: Array[Vector2] = []
var _curbside_cones: Array[Dictionary] = []
var _light_poles: Array[Dictionary] = []
var _lot_cars: Array[Dictionary] = []
var _pike_cars: Array[Dictionary] = []
var _pike_spawn_timer: float = 0.6

# Wireless-Mouse SUV state: "IDLE", "ARRIVING_UP", "ARRIVING_CUT", "SHOPPER_IN", "PARKED", "SHOPPER_OUT", "LEAVING", "DONE"
var _mouse_state: String = "IDLE"
var _mouse_triggered: bool = false
var _mouse_suv_pos: Vector2 = Vector2(155.0, 1430.0)
var _mouse_suv_rot: float = 0.0
var _mouse_timer: float = 0.0
var _mouse_shopper_pos: Vector2 = Vector2.ZERO
var _mouse_shopper_visible: bool = false
var _mouse_bubble_text: String = ""
var _mouse_horn_cd: float = 0.0

# Night stats & Completion Modal
var _collected_this_night: int = 0
var _trips_made: int = 0
var _max_stack_pushed: int = 1
var _dual_wield_trips: int = 0
var _car_dents_tonight: int = 0
var _mouse_survived: bool = false
var _night_completed: bool = false

# HUD Controls (outside SubViewport so 100% crisp & unaffected by CanvasModulate)
var _hud_overlay_drawer: Control
var _lbl_vestibule_count: Label
var _type_badges: Dictionary = {}
var _warmth_bar: ProgressBar
var _lbl_warmth_state: Label
var _btn_act_primary: Button
var _btn_act_secondary: Button
var _btn_act_split: Button
var _btn_act_warm: Button
var _btn_lock_doors: Button
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _gust_banner: PanelContainer
var _gust_label: Label
var _night_btns: Dictionary = {}
var _finale_overlay: ColorRect
var _finale_title: Label
var _finale_body: Label
var _finale_actions: HBoxContainer


func _ready() -> void:
	_rng.randomize()
	clip_contents = true
	_load_config()
	_prepare_textures()
	_build_viewport_world()
	_build_hud()
	_init_leaves()


func on_entered_cart_lot() -> void:
	_setup_night_state(ShiftState.current_day)


# ==============================================================================
# CONFIGURATION & PROCEDURAL FALLBACK TEXTURES
# ==============================================================================

func _load_config() -> void:
	_config = {}
	if FileAccess.file_exists(CONFIG_PATH):
		var raw: String = FileAccess.get_file_as_string(CONFIG_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			_config = parsed as Dictionary

	var s_arr: Array = _config.get("slope_dir", [-0.20, 0.98])
	if s_arr.size() >= 2:
		_slope_dir = Vector2(float(s_arr[0]), float(s_arr[1])).normalized()

	_cart_defs.clear()
	var c_list: Array = _config.get("cart_types", [])
	for item in c_list:
		if item is Dictionary:
			var d: Dictionary = item as Dictionary
			var cid: String = str(d.get("id", ""))
			if not cid.is_empty():
				_cart_defs[cid] = d

	# Ensure fallback defs if JSON missing
	if _cart_defs.is_empty():
		_cart_defs = {
			"flatbed_tv": {"id": "flatbed_tv", "name": "Flatbed TV Cart", "short": "Flatbed", "sprite": "res://assets/carts/cart_flatbed_tv.png", "color": "#E8922D", "fleet_total": 4, "lane_x": 430.0},
			"half_kid": {"id": "half_kid", "name": "Half-Flat + Kid Basket Cart", "short": "Half-Kid", "sprite": "res://assets/carts/cart_half_kid.png", "color": "#38B2AC", "fleet_total": 5, "lane_x": 505.0},
			"blue_modern": {"id": "blue_modern", "name": "Modern Blue Full Cart", "short": "Blue", "sprite": "res://assets/carts/cart_blue_modern.png", "color": "#2B72D6", "fleet_total": 6, "lane_x": 580.0},
			"full_5yr": {"id": "full_5yr", "name": "5-Yr Fleet Full Cart", "short": "5-Yr", "sprite": "res://assets/carts/cart_full_5yr.png", "color": "#A0AEC0", "fleet_total": 5, "lane_x": 655.0},
			"full_10yr": {"id": "full_10yr", "name": "10-Yr Ancient Full Cart", "short": "10-Yr", "sprite": "res://assets/carts/cart_full_10yr.png", "color": "#C87D55", "fleet_total": 5, "lane_x": 730.0}
		}

	_bollards.clear()
	var bol_arr: Array = _config.get("bollards", [])
	for b in bol_arr:
		if b is Array and (b as Array).size() >= 2:
			var ba: Array = b as Array
			_bollards.append(Vector2(float(ba[0]), float(ba[1])))

	_delineators.clear()
	var del_arr: Array = _config.get("delineators", [])
	for dl in del_arr:
		if dl is Array and (dl as Array).size() >= 2:
			var da: Array = dl as Array
			_delineators.append(Vector2(float(da[0]), float(da[1])))

	_curbside_cones.clear()
	var cone_arr: Array = _config.get("curbside_cones", [])
	for cn in cone_arr:
		if cn is Dictionary:
			_curbside_cones.append(cn as Dictionary)

	_islands.clear()
	var isl_arr: Array = _config.get("islands", [])
	for isl in isl_arr:
		if isl is Dictionary:
			_islands.append(isl as Dictionary)

	_light_poles.clear()
	var lp_arr: Array = _config.get("light_poles", [])
	for lp in lp_arr:
		if lp is Dictionary:
			_light_poles.append(lp as Dictionary)


func _prepare_textures() -> void:
	for dir_name in ["down", "up", "left", "right"]:
		_player_textures[dir_name + "_idle"] = ShiftState.safe_load_texture("res://assets/sprites/player_%s_idle.png" % dir_name)
		_player_textures[dir_name + "_walk"] = ShiftState.safe_load_texture("res://assets/sprites/player_%s_walk.png" % dir_name)

	_tex_light_radial = ShiftState.safe_load_texture("res://assets/carts/light_pool_radial.png")
	if _tex_light_radial == null:
		_tex_light_radial = _make_radial_light_fallback(256)

	_tex_headlight_cone = ShiftState.safe_load_texture("res://assets/carts/headlight_cone.png")
	if _tex_headlight_cone == null:
		_tex_headlight_cone = _make_headlight_cone_fallback(180, 280)


func _make_radial_light_fallback(sz: int) -> Texture2D:
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d: float = Vector2(float(x) - half, float(y) - half).length() / half
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.1)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_headlight_cone_fallback(w: int, h: int) -> Texture2D:
	# Fan pointing UP (-Y): narrow emitter near bottom (y = h-8), spreading upward toward y = 0
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx: float = float(w) * 0.5
	for y in range(h):
		var v: float = 1.0 - (float(y) / float(maxi(1, h - 1))) # 0 at bottom -> 1 at top
		var half_span: float = lerpf(10.0, float(w) * 0.48, v)
		var dist_fade: float = clampf(1.0 - v * 0.85, 0.0, 1.0) * clampf(v * 6.0, 0.0, 1.0)
		for x in range(w):
			var dx: float = absf(float(x) - cx)
			if dx <= half_span:
				var edge: float = pow(clampf(1.0 - dx / maxf(1.0, half_span), 0.0, 1.0), 1.5)
				img.set_pixel(x, y, Color(1.0, 0.98, 0.90, dist_fade * edge))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)


func _get_cart_tex(cart_type: String) -> Texture2D:
	var cdef: Dictionary = _cart_defs.get(cart_type, {})
	var sp_path: String = str(cdef.get("sprite", ShiftState.get_cart_type_sprite_path(cart_type)))
	var real_tex: Texture2D = ShiftState.safe_load_texture(sp_path)
	if real_tex != null:
		return real_tex
	var key: String = "cart_" + cart_type
	if _fallback_textures.has(key):
		return _fallback_textures[key] as Texture2D
	var img: Image = Image.create(36, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col: Color = Color(str(cdef.get("color", "#2B72D6")))
	# Nose UP (-Y) at y=3..38, rear handle at bottom (+Y) y=40..45
	img.fill_rect(Rect2i(6, 4, 24, 35), Color(col.r, col.g, col.b, 0.92))
	if cart_type != "flatbed_tv":
		img.fill_rect(Rect2i(9, 8, 18, 25), Color(0.10, 0.13, 0.18, 0.72))
	if cart_type == "half_kid":
		img.fill_rect(Rect2i(8, 22, 20, 14), col.lightened(0.18))
	img.fill_rect(Rect2i(5, 40, 26, 5), Color("#E2E8F0") if cart_type != "blue_modern" else Color("#F7D02C"))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_textures[key] = tex
	return tex


func _get_car_tex(sprite_path: String) -> Texture2D:
	var real_tex: Texture2D = ShiftState.safe_load_texture(sprite_path)
	if real_tex != null:
		return real_tex
	if _fallback_textures.has(sprite_path):
		return _fallback_textures[sprite_path] as Texture2D
	var img: Image = Image.create(64, 120, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body_col: Color = Color("#64748B")
	if "red" in sprite_path:
		body_col = Color("#B83232")
	elif "white" in sprite_path:
		body_col = Color("#CBD5E1")
	elif "blue" in sprite_path:
		body_col = Color("#2B5EA8")
	elif "suv" in sprite_path:
		body_col = Color("#242B38")
	img.fill_rect(Rect2i(6, 6, 52, 108), body_col)
	img.fill_rect(Rect2i(11, 26, 42, 24), Color("#1A2436")) # Front windshield (UP -Y)
	img.fill_rect(Rect2i(12, 52, 40, 36), body_col.lightened(0.10))
	img.fill_rect(Rect2i(10, 7, 10, 5), Color("#FEF3C7")) # Headlights at nose (-Y)
	img.fill_rect(Rect2i(44, 7, 10, 5), Color("#FEF3C7"))
	img.fill_rect(Rect2i(10, 109, 12, 4), Color("#991B1B")) # Taillights at rear (+Y)
	img.fill_rect(Rect2i(42, 109, 12, 4), Color("#991B1B"))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_fallback_textures[sprite_path] = tex
	return tex


func _get_prop_tex(sprite_path: String) -> Texture2D:
	return ShiftState.safe_load_texture(sprite_path)


# ==============================================================================
# SUBVIEWPORT WORLD, LIGHTING & CRISP LOT HUD CONSTRUCTION
# ==============================================================================

func _build_viewport_world() -> void:
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_sub_vpc = SubViewportContainer.new()
	_sub_vpc.position = Vector2.ZERO
	_sub_vpc.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_sub_vpc.stretch = true
	_sub_vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub_vpc)

	_sub_vp = SubViewport.new()
	_sub_vp.size = Vector2i(int(VIEW_WIDTH), int(VIEW_HEIGHT))
	_sub_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sub_vpc.add_child(_sub_vp)

	_world_root = Node2D.new()
	_sub_vp.add_child(_world_root)

	_ground_drawer = Node2D.new()
	_ground_drawer.z_index = 0
	_ground_drawer.draw.connect(_draw_lot_ground)
	_world_root.add_child(_ground_drawer)

	_entity_drawer = Node2D.new()
	_entity_drawer.z_index = 5
	_entity_drawer.draw.connect(_draw_lot_entities)
	_world_root.add_child(_entity_drawer)

	_canopy_drawer = Node2D.new()
	_canopy_drawer.z_index = 12
	_canopy_drawer.draw.connect(_draw_lot_canopies)
	_world_root.add_child(_canopy_drawer)

	# Sparse night CanvasModulate (only affects SubViewport world, never HUD!)
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = Color(0.16, 0.20, 0.30, 1.0)
	_sub_vp.add_child(_canvas_mod)

	_point_lights_root = Node2D.new()
	_sub_vp.add_child(_point_lights_root)

	_camera = Camera2D.new()
	_camera.position = _cam_pos
	_camera.enabled = true
	_sub_vp.add_child(_camera)

	# Additive mist/halo CanvasLayer (follow_viewport_enabled so BLEND_MODE_ADD glows crisply!)
	_additive_layer = CanvasLayer.new()
	_additive_layer.layer = 2
	_additive_layer.follow_viewport_enabled = true
	_sub_vp.add_child(_additive_layer)

	_additive_root = Node2D.new()
	_additive_root.draw.connect(_draw_additive_dynamic_lights)
	_additive_layer.add_child(_additive_root)

	_rebuild_static_lights()


func _rebuild_static_lights() -> void:
	for c in _point_lights_root.get_children():
		c.queue_free()
	for c in _additive_root.get_children():
		c.queue_free()

	var radial_tex: Texture2D = ShiftState.safe_load_texture("res://assets/carts/light_pool_radial.png")
	if radial_tex == null:
		radial_tex = _tex_light_radial

	# 1. Warm golden-white spill from Glass CART RETURN Vestibule (580, 130)
	_vestibule_point_light = _spawn_light_pair(
		Vector2(580.0, 135.0),
		radial_tex,
		Color(1.0, 0.92, 0.74, 1.0),
		2.35,
		1.45,
		0.26
	)
	# Subtle Store Pickup awning glow (225, 162)
	_spawn_light_pair(
		Vector2(225.0, 162.0),
		radial_tex,
		Color(0.45, 0.72, 1.0, 1.0),
		1.45,
		0.85,
		0.16
	)

	# 2. ONLY 3 tall sodium-vapor parking lot light poles (leaving spooky dark pockets!)
	for lp in _light_poles:
		var lx: float = float(lp.get("x", 500.0))
		var ly: float = float(lp.get("y", 550.0))
		var lscale: float = float(lp.get("scale", 2.6))
		var lenergy: float = float(lp.get("energy", 1.35))
		_spawn_light_pair(
			Vector2(lx, ly),
			radial_tex,
			Color(1.0, 0.76, 0.38, 1.0),
			lscale,
			lenergy,
			0.24
		)

	# 3. Yellow BETTER BUY pylon glow at bottom-right (1690, 1345)
	_spawn_light_pair(
		Vector2(1690.0, 1345.0),
		radial_tex,
		Color(1.0, 0.86, 0.25, 1.0),
		1.85,
		1.25,
		0.28
	)

	# 4. Subtle cold visibility halo around the Player
	_player_point_light = PointLight2D.new()
	_player_point_light.texture = radial_tex
	_player_point_light.color = Color(0.76, 0.86, 1.0, 1.0)
	_player_point_light.texture_scale = 1.18
	_player_point_light.energy = 0.88
	_player_point_light.position = _player_pos
	_point_lights_root.add_child(_player_point_light)

	_player_glow_sprite = Sprite2D.new()
	_player_glow_sprite.texture = radial_tex
	_player_glow_sprite.material = _add_mat
	_player_glow_sprite.scale = Vector2(1.05, 1.05)
	_player_glow_sprite.modulate = Color(0.55, 0.72, 0.98, 0.12)
	_player_glow_sprite.position = _player_pos
	_additive_root.add_child(_player_glow_sprite)


func _spawn_light_pair(
	pos: Vector2,
	tex: Texture2D,
	col: Color,
	tex_scale: float,
	energy: float,
	halo_alpha: float
) -> PointLight2D:
	var pl: PointLight2D = PointLight2D.new()
	pl.position = pos
	pl.texture = tex
	pl.color = col
	pl.texture_scale = tex_scale
	pl.energy = energy
	_point_lights_root.add_child(pl)

	var halo: Sprite2D = Sprite2D.new()
	halo.position = pos
	halo.texture = tex
	halo.material = _add_mat
	halo.scale = Vector2(tex_scale, tex_scale)
	halo.modulate = Color(col.r, col.g, col.b, halo_alpha)
	_additive_root.add_child(halo)
	return pl


func _build_hud() -> void:
	# Frost vignette, floating world popups, & <=3 straggler radar pointers
	_hud_overlay_drawer = Control.new()
	_hud_overlay_drawer.position = Vector2.ZERO
	_hud_overlay_drawer.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_hud_overlay_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_overlay_drawer.draw.connect(_draw_hud_overlays)
	add_child(_hud_overlay_drawer)

	# --- TOP-LEFT: VESTIBULE X / 25 + 5 CART MODEL BADGES ---
	var inv_panel: PanelContainer = PanelContainer.new()
	inv_panel.position = Vector2(8.0, 8.0)
	UiTheme.style_panel(inv_panel, Color(0.06, 0.09, 0.15, 0.92), UiTheme.COL_BLUE, 2, 6)
	add_child(inv_panel)

	var inv_vbox: VBoxContainer = VBoxContainer.new()
	inv_vbox.add_theme_constant_override("separation", 4)
	inv_panel.add_child(inv_vbox)

	var inv_top: HBoxContainer = HBoxContainer.new()
	inv_top.add_theme_constant_override("separation", 10)
	inv_vbox.add_child(inv_top)

	_lbl_vestibule_count = Label.new()
	_lbl_vestibule_count.text = "VESTIBULE: 5 / 25"
	_lbl_vestibule_count.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_lbl_vestibule_count.add_theme_font_size_override("font_size", 15)
	inv_top.add_child(_lbl_vestibule_count)

	var slope_hint: Label = Label.new()
	slope_hint.text = "•  5 INCOMPATIBLE TYPES  •  SLOPED HILL"
	slope_hint.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	slope_hint.add_theme_font_size_override("font_size", 11)
	inv_top.add_child(slope_hint)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 5)
	inv_vbox.add_child(badge_row)

	_type_badges.clear()
	for cid in CART_ORDER:
		var cdef: Dictionary = _cart_defs.get(cid, {})
		var b_col: Color = Color(str(cdef.get("color", "#2B72D6")))
		var pill: PanelContainer = PanelContainer.new()
		UiTheme.style_panel(pill, Color(0.09, 0.12, 0.19, 0.95), b_col, 2, 4)
		var blbl: Label = Label.new()
		blbl.text = "%s 1/5" % str(cdef.get("short", cid))
		blbl.add_theme_color_override("font_color", UiTheme.COL_TEXT)
		blbl.add_theme_font_size_override("font_size", 11)
		pill.add_child(blbl)
		badge_row.add_child(pill)
		_type_badges[cid] = {"panel": pill, "label": blbl, "color": b_col}

	# --- TOP-RIGHT: JUMP-STREET NIGHT 1 / 2 / 3 SWITCHER + MOUSE GUY + PODIUM ---
	var dev_panel: PanelContainer = PanelContainer.new()
	dev_panel.position = Vector2(VIEW_WIDTH - 372.0, 8.0)
	UiTheme.style_panel(dev_panel, Color(0.06, 0.09, 0.15, 0.92), UiTheme.COL_BORDER, 2, 5)
	add_child(dev_panel)

	var dev_row: HBoxContainer = HBoxContainer.new()
	dev_row.add_theme_constant_override("separation", 4)
	dev_panel.add_child(dev_row)

	for n_idx in [1, 2, 3]:
		var nb: Button = Button.new()
		nb.text = "Night %d" % n_idx
		nb.custom_minimum_size = Vector2(62.0, 28.0)
		UiTheme.style_button(nb, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 11)
		nb.pressed.connect(func() -> void:
			ShiftState.start_cart_lot_night(n_idx)
		)
		dev_row.add_child(nb)
		_night_btns[n_idx] = nb

	var btn_mouse_test: Button = Button.new()
	btn_mouse_test.text = "Mouse SUV"
	btn_mouse_test.custom_minimum_size = Vector2(78.0, 28.0)
	UiTheme.style_button(btn_mouse_test, Color("#6B3410"), UiTheme.COL_YELLOW, 11)
	btn_mouse_test.pressed.connect(_trigger_wireless_mouse_asshole)
	dev_row.add_child(btn_mouse_test)

	var btn_back_podium: Button = Button.new()
	btn_back_podium.text = "Podium"
	btn_back_podium.custom_minimum_size = Vector2(64.0, 28.0)
	UiTheme.style_button(btn_back_podium, Color("#1D5E3A"), UiTheme.COL_TEXT, 11)
	btn_back_podium.pressed.connect(func() -> void:
		ShiftState.return_to_podium()
	)
	dev_row.add_child(btn_back_podium)

	# --- TOP-CENTER WIND GUST & TOAST BANNERS ---
	_gust_banner = PanelContainer.new()
	_gust_banner.position = Vector2(VIEW_WIDTH * 0.5 - 185.0, 68.0)
	_gust_banner.custom_minimum_size = Vector2(370.0, 30.0)
	_gust_banner.visible = false
	_gust_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_gust_banner, Color(0.10, 0.19, 0.32, 0.92), Color("#63B3ED"), 2, 5)
	add_child(_gust_banner)

	_gust_label = Label.new()
	_gust_label.text = (
		"OCTOBER WIND GUST!  •  Handles Freezing  •  Watch Loose Carts!"
		if ENABLE_COLD_HANDS_MECHANIC
		else "OCTOBER WIND GUST!  •  Watch Unattended Carts on the Hill!"
	)
	_gust_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gust_label.add_theme_color_override("font_color", Color("#BEE3F8"))
	_gust_label.add_theme_font_size_override("font_size", 12)
	_gust_banner.add_child(_gust_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.position = Vector2(VIEW_WIDTH * 0.5 - 260.0, 524.0 if ENABLE_COLD_HANDS_MECHANIC else 552.0)
	_toast_panel.custom_minimum_size = Vector2(520.0, 34.0)
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_panel(_toast_panel, Color(0.14, 0.10, 0.05, 0.94), UiTheme.COL_YELLOW, 2, 6)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_panel.add_child(_toast_label)

	# --- BOTTOM BAR: HELD HANDS CONTROLS + LOCK DOORS (Cold-Hands Meter Parked via ENABLE_COLD_HANDS_MECHANIC) ---
	var bot_h: float = 74.0 if ENABLE_COLD_HANDS_MECHANIC else 48.0
	var bot_panel: PanelContainer = PanelContainer.new()
	bot_panel.position = Vector2(8.0, VIEW_HEIGHT - (bot_h + 8.0))
	bot_panel.size = Vector2(VIEW_WIDTH - 16.0, bot_h)
	UiTheme.style_panel(bot_panel, Color(0.06, 0.09, 0.15, 0.93), UiTheme.COL_BLUE, 2, 6)
	add_child(bot_panel)

	var bot_vbox: VBoxContainer = VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 5)
	bot_panel.add_child(bot_vbox)

	var warmth_row: HBoxContainer = HBoxContainer.new()
	warmth_row.add_theme_constant_override("separation", 10)
	warmth_row.visible = ENABLE_COLD_HANDS_MECHANIC
	bot_vbox.add_child(warmth_row)

	var warmth_title: Label = Label.new()
	warmth_title.text = "HAND WARMTH:"
	warmth_title.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	warmth_title.add_theme_font_size_override("font_size", 12)
	warmth_row.add_child(warmth_title)

	_warmth_bar = ProgressBar.new()
	_warmth_bar.min_value = 0.0
	_warmth_bar.max_value = 100.0
	_warmth_bar.value = 100.0
	_warmth_bar.show_percentage = false
	_warmth_bar.custom_minimum_size = Vector2(180.0, 16.0)
	_warmth_bar.add_theme_stylebox_override("background", UiTheme.make_box(Color("#0F172A"), UiTheme.COL_BORDER, 2, 0))
	_warmth_bar.add_theme_stylebox_override("fill", UiTheme.make_box(Color("#38BDF8"), UiTheme.COL_BORDER, 0, 0))
	warmth_row.add_child(_warmth_bar)

	_lbl_warmth_state = Label.new()
	_lbl_warmth_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_warmth_state.text = "100% (Warm Inside Vestibule)"
	_lbl_warmth_state.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	_lbl_warmth_state.add_theme_font_size_override("font_size", 12)
	warmth_row.add_child(_lbl_warmth_state)

	var ctrl_hint: Label = Label.new()
	ctrl_hint.text = "[WASD/Click] Move  •  Nose-Into-Rear Same Type = Nest"
	ctrl_hint.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	ctrl_hint.add_theme_font_size_override("font_size", 11)
	warmth_row.add_child(ctrl_hint)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	bot_vbox.add_child(act_row)

	_btn_act_primary = Button.new()
	_btn_act_primary.custom_minimum_size = Vector2(215.0, 32.0)
	UiTheme.style_button(_btn_act_primary, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 12)
	_btn_act_primary.pressed.connect(_on_action_primary_e)
	act_row.add_child(_btn_act_primary)

	_btn_act_secondary = Button.new()
	_btn_act_secondary.custom_minimum_size = Vector2(205.0, 32.0)
	UiTheme.style_button(_btn_act_secondary, Color("#28354D"), UiTheme.COL_TEXT, 12)
	_btn_act_secondary.pressed.connect(_on_action_secondary_q)
	act_row.add_child(_btn_act_secondary)

	_btn_act_split = Button.new()
	_btn_act_split.text = "[X] Split 1 Cart"
	_btn_act_split.custom_minimum_size = Vector2(124.0, 32.0)
	UiTheme.style_button(_btn_act_split, Color("#4A3720"), UiTheme.COL_YELLOW, 12)
	_btn_act_split.pressed.connect(_on_action_split_x)
	act_row.add_child(_btn_act_split)

	_btn_act_warm = Button.new()
	_btn_act_warm.text = "[R] Rub Hands"
	_btn_act_warm.custom_minimum_size = Vector2(130.0, 32.0)
	_btn_act_warm.visible = ENABLE_COLD_HANDS_MECHANIC
	UiTheme.style_button(_btn_act_warm, Color("#244A47"), UiTheme.COL_TEXT, 12)
	_btn_act_warm.pressed.connect(_on_action_warm_r)
	act_row.add_child(_btn_act_warm)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(spacer)

	_btn_lock_doors = Button.new()
	_btn_lock_doors.text = "LOCK DOORS & CLOCK OUT [L]"
	_btn_lock_doors.custom_minimum_size = Vector2(226.0, 32.0)
	UiTheme.style_button(_btn_lock_doors, Color("#1D5E3A"), UiTheme.COL_YELLOW, 12)
	_btn_lock_doors.pressed.connect(_attempt_lock_doors_and_clock_out)
	act_row.add_child(_btn_lock_doors)

	# --- 25 / 25 NIGHT COMPLETE / EARLY DEMO DAY 3 FINALE OVERLAY ---
	_finale_overlay = ColorRect.new()
	_finale_overlay.color = Color(0.02, 0.04, 0.08, 0.88)
	_finale_overlay.position = Vector2.ZERO
	_finale_overlay.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	_finale_overlay.visible = false
	add_child(_finale_overlay)

	var fin_card: PanelContainer = PanelContainer.new()
	fin_card.position = Vector2(VIEW_WIDTH * 0.5 - 310.0, VIEW_HEIGHT * 0.5 - 195.0)
	fin_card.size = Vector2(620.0, 390.0)
	UiTheme.style_panel(fin_card, UiTheme.COL_PANEL, UiTheme.COL_YELLOW, 3, 18)
	_finale_overlay.add_child(fin_card)

	var fin_vbox: VBoxContainer = VBoxContainer.new()
	fin_vbox.add_theme_constant_override("separation", 12)
	fin_card.add_child(fin_vbox)

	_finale_title = Label.new()
	_finale_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_title.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	_finale_title.add_theme_font_size_override("font_size", 20)
	fin_vbox.add_child(_finale_title)

	var fin_div: ColorRect = ColorRect.new()
	fin_div.color = UiTheme.COL_BLUE
	fin_div.custom_minimum_size = Vector2(0.0, 2.0)
	fin_vbox.add_child(fin_div)

	_finale_body = Label.new()
	_finale_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_finale_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_body.add_theme_color_override("font_color", UiTheme.COL_TEXT)
	_finale_body.add_theme_font_size_override("font_size", 14)
	fin_vbox.add_child(_finale_body)

	_finale_actions = HBoxContainer.new()
	_finale_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_finale_actions.add_theme_constant_override("separation", 10)
	fin_vbox.add_child(_finale_actions)


# ==============================================================================
# NIGHT SETUP & DETERMINISTIC 25-CART FLEET DISTRIBUTION
# ==============================================================================

func _setup_night_state(night_num: int) -> void:
	_night_completed = false
	if _finale_overlay != null:
		_finale_overlay.visible = false

	_player_pos = Vector2(580.0, 132.0)
	_player_vel = Vector2.ZERO
	_heading_angle = PI
	_ang_vel = 0.0
	_facing_cardinal = "down"
	_click_walk_target = Vector2(-1.0, -1.0)
	_cam_pos = Vector2(580.0, 328.0)
	_cam_shake = 0.0

	_primary_type = ""
	_primary_count = 0
	_primary_seg_angles.clear()
	_secondary_type = ""
	_secondary_count = 0
	_bog_pull_active = false
	_bog_pull_timer = 0.0
	_hand_warmth = 100.0
	_rub_hands_timer = 0.0
	_numb_shiver_timer = 0.0
	_door_open_ratio = 1.0
	_door_was_open = true

	_night_elapsed = 0.0
	_wind_gust_active = false
	_wind_gust_timer = 0.0
	_next_gust_in = 14.0
	_collected_this_night = 0
	_trips_made = 0
	_max_stack_pushed = 1
	_dual_wield_trips = 0
	_car_dents_tonight = 0
	_mouse_survived = false
	_sparks.clear()
	_popups.clear()
	_breath_puffs.clear()

	_mouse_state = "IDLE"
	_mouse_triggered = false
	_mouse_suv_pos = Vector2(155.0, 1430.0)
	_mouse_suv_rot = 0.0
	_mouse_shopper_visible = false
	_mouse_bubble_text = ""

	if _gust_banner != null:
		_gust_banner.visible = false

	# Highlight active Night switcher button
	for k in _night_btns.keys():
		var nb: Button = _night_btns[k] as Button
		var active_n: bool = (int(k) == night_num)
		UiTheme.style_button(
			nb,
			Color("#8A4F1E") if active_n else UiTheme.COL_BLUE,
			UiTheme.COL_YELLOW if active_n else UiTheme.COL_TEXT,
			11
		)

	# Build 25-cart fleet split: carts_in_vestibule + outside_carts == 25
	var inside_target: int = clampi(ShiftState.carts_in_vestibule, 2, ShiftState.TOTAL_STORE_CARTS - 1)
	ShiftState.carts_in_vestibule = inside_target
	var outside_needed: int = ShiftState.TOTAL_STORE_CARTS - inside_target

	var fleet_totals: Dictionary = {}
	var spawned_by_type: Dictionary = {}
	for cid in CART_ORDER:
		var cdef: Dictionary = _cart_defs.get(cid, {})
		fleet_totals[cid] = int(cdef.get("fleet_total", 5))
		spawned_by_type[cid] = 0

	_loose_carts.clear()
	var spawn_templates: Array = _config.get("cart_spawns", [])
	for raw_sp in spawn_templates:
		if _loose_carts.size() >= outside_needed:
			break
		if not (raw_sp is Dictionary):
			continue
		var sp: Dictionary = raw_sp as Dictionary
		var s_type: String = str(sp.get("type", "blue_modern"))
		# Respect fleet_total per cart model; reassign to another type with headroom if needed
		if int(spawned_by_type.get(s_type, 0)) >= int(fleet_totals.get(s_type, 5)):
			for alt_t in CART_ORDER:
				if int(spawned_by_type.get(alt_t, 0)) < int(fleet_totals.get(alt_t, 5)):
					s_type = alt_t
					break
		spawned_by_type[s_type] = int(spawned_by_type.get(s_type, 0)) + 1
		_loose_carts.append({
			"type": s_type,
			"count": 1,
			"pos": Vector2(float(sp.get("x", 500.0)), float(sp.get("y", 500.0))),
			"vel": Vector2.ZERO,
			"rot": float(sp.get("rot", 0.0)),
			"is_bogged": bool(sp.get("bogged", false)),
			"is_wedged": bool(sp.get("wedged", true)),
			"wind_loose": bool(sp.get("wind_loose", false)),
			"creep_grace": 1.2
		})

	_vestibule_counts.clear()
	for cid in CART_ORDER:
		_vestibule_counts[cid] = maxi(0, int(fleet_totals.get(cid, 5)) - int(spawned_by_type.get(cid, 0)))

	# Spawn parked & departing cars
	_lot_cars.clear()
	var n_cfg: Dictionary = _get_night_cfg(night_num)
	var depart_limit: int = int(n_cfg.get("departing_car_limit", 2))
	var depart_assigned: int = 0
	var raw_cars: Array = _config.get("parked_cars", [])
	for rc in raw_cars:
		if not (rc is Dictionary):
			continue
		var cd: Dictionary = rc as Dictionary
		var dep_at: float = float(cd.get("departs_at", -1.0))
		if dep_at > 0.0:
			if depart_assigned < depart_limit:
				depart_assigned += 1
			else:
				dep_at = -1.0
		_lot_cars.append({
			"pos": Vector2(float(cd.get("x", 285.0)), float(cd.get("y", 435.0))),
			"rot": float(cd.get("rot", 1.5708)),
			"sprite": str(cd.get("sprite", "res://assets/carts/car_sedan_silver.png")),
			"departs_at": dep_at,
			"aisle_x": float(cd.get("aisle_x", 455.0)),
			"state": "PARKED", # "PARKED", "WARMUP", "BACKING", "AISLE_DOWN", "LOOP_WEST", "PIKE_OUT", "GONE"
			"state_timer": 0.0,
			"alarm_timer": 0.0,
			"horn_cd": 0.0,
			"lights_on": false
		})

	_pike_cars.clear()
	_refresh_lot_hud()
	_show_toast("NIGHT %d (%s) — %d Carts Scattered Out in the Cold! Bring All 25 Inside." % [
		night_num,
		ShiftState.calendar_label,
		outside_needed
	], 4.8)


func _get_night_cfg(night_num: int) -> Dictionary:
	var nights: Dictionary = _config.get("nights", {})
	var key: String = str(clampi(night_num, 1, 3))
	if nights.has(key) and nights[key] is Dictionary:
		return nights[key] as Dictionary
	return {
		"cold_mult": 1.0,
		"gust_interval_sec": [14.0, 22.0],
		"mouse_asshole_enabled": (night_num >= 2),
		"departing_car_limit": 2
	}


func _init_leaves() -> void:
	_leaves.clear()
	var cols: Array[Color] = [
		Color("#D97706"),
		Color("#B45309"),
		Color("#DC2626"),
		Color("#CA8A04")
	]
	for i in range(30):
		_leaves.append({
			"pos": Vector2(_rng.randf_range(80.0, 1820.0), _rng.randf_range(200.0, 1340.0)),
			"speed": _rng.randf_range(24.0, 52.0),
			"wobble": _rng.randf_range(0.0, TAU),
			"col": cols[i % cols.size()]
		})


# ==============================================================================
# INPUT HANDLING (KEYBOARD + MOUSE / MOBILE LANDSCAPE TOUCH)
# ==============================================================================

func _gui_input(event: InputEvent) -> void:
	if not visible or _night_completed:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var world_click: Vector2 = _screen_to_world(mb.position)
			_click_walk_target = world_click


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _night_completed:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_E or ke.keycode == KEY_SPACE:
				_on_action_primary_e()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_Q:
				_on_action_secondary_q()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_X:
				_on_action_split_x()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_R and ENABLE_COLD_HANDS_MECHANIC:
				_on_action_warm_r()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_L:
				_attempt_lock_doors_and_clock_out()
				get_viewport().set_input_as_handled()


func _screen_to_world(screen_pt: Vector2) -> Vector2:
	return _cam_pos - Vector2(VIEW_WIDTH, VIEW_HEIGHT) * 0.5 + screen_pt


func _world_to_screen(world_pt: Vector2) -> Vector2:
	return world_pt - (_cam_pos - Vector2(VIEW_WIDTH, VIEW_HEIGHT) * 0.5)


# ==============================================================================
# GRAB / DUAL-WIELD / SPLIT / WARM ACTIONS
# ==============================================================================

func _on_action_primary_e() -> void:
	if _numb_shiver_timer > 0.0:
		_show_toast("Hands are numb! Rub hands [R] or duck inside the warm vestibule!", 2.2)
		return

	if _primary_count == 0:
		# Grab nearest loose cart stack into Primary right hand
		var best_idx: int = _find_nearest_loose_cart(74.0)
		if best_idx >= 0:
			var picked: Dictionary = _loose_carts[best_idx]
			_loose_carts.remove_at(best_idx)
			_primary_type = str(picked.get("type", "blue_modern"))
			_primary_count = int(picked.get("count", 1))
			var picked_pos: Vector2 = picked.get("pos", _player_pos + Vector2(0.0, 20.0)) as Vector2
			var pdir: Vector2 = _player_pos.direction_to(picked_pos)
			if pdir.length() > 0.01:
				_heading_angle = atan2(pdir.x, -pdir.y)
			_rebuild_primary_seg_angles()
			if bool(picked.get("is_bogged", false)):
				_bog_pull_active = true
				_bog_pull_timer = 0.35
				Sfx.play_cart_roll(-3.0)
				_show_toast("Bogged in mulch/grass — pull toward asphalt to pop it loose!", 2.6)
			else:
				_bog_pull_active = false
				Sfx.play_cart_nest_clunk(-3.0)
			_max_stack_pushed = maxi(_max_stack_pushed, _primary_count + _secondary_count)
			_refresh_lot_hud()
		else:
			# If standing at vestibule bay without carts, allow quick lockup check
			if _is_inside_vestibule(_player_pos) and ShiftState.carts_in_vestibule >= ShiftState.TOTAL_STORE_CARTS:
				_attempt_lock_doors_and_clock_out()
			else:
				_show_toast("Walk close to a stray cart and press [E] to grab it.", 2.0)
	else:
		# Release Primary stack onto the lot (or promote Secondary into Primary if holding Secondary)
		_drop_held_stack(true, false)
		if _secondary_count > 0:
			_primary_type = _secondary_type
			_primary_count = _secondary_count
			_secondary_type = ""
			_secondary_count = 0
			_rebuild_primary_seg_angles()
		_refresh_lot_hud()


func _on_action_secondary_q() -> void:
	if _numb_shiver_timer > 0.0:
		return
	if _primary_count == 0:
		# Convenience: if Primary is empty, [Q] grabs into Primary first
		_on_action_primary_e()
		return
	if _secondary_count == 0:
		var best_idx: int = _find_nearest_loose_cart(80.0)
		if best_idx >= 0:
			var picked: Dictionary = _loose_carts[best_idx]
			_loose_carts.remove_at(best_idx)
			var p_type: String = str(picked.get("type", "blue_modern"))
			var p_cnt: int = int(picked.get("count", 1))
			# If it actually matches Primary type, telescope-nest right into Primary!
			if p_type == _primary_type and not bool(picked.get("is_bogged", false)):
				_primary_count += p_cnt
				_rebuild_primary_seg_angles()
				Sfx.play_cart_nest_clunk()
				_spawn_sparks(_player_pos + _forward_vec(_heading_angle) * 34.0)
				_add_popup(_player_pos + Vector2(0, -34), "+%d NESTED (x%d)" % [p_cnt, _primary_count], UiTheme.COL_YELLOW)
			else:
				_secondary_type = p_type
				_secondary_count = p_cnt
				_secondary_seg_angle = _heading_angle
				if bool(picked.get("is_bogged", false)):
					_bog_pull_active = true
					_bog_pull_timer = 0.35
				Sfx.play_cart_nest_clunk(-2.0)
				_show_toast(
					"DUAL-WIELDING! Hauling 2 stacks — wider footprint & 2.1x cold drain!"
					if ENABLE_COLD_HANDS_MECHANIC
					else "DUAL-WIELDING! Hauling 2 incompatible stacks — wider lane footprint & heavier drag!",
					3.2
				)
			_max_stack_pushed = maxi(_max_stack_pushed, _primary_count + _secondary_count)
			_refresh_lot_hud()
		else:
			_show_toast("Walk near a second cart/stack and press [Q] to Dual-Wield!", 2.3)
	else:
		_drop_held_stack(false, false)
		_refresh_lot_hud()


func _on_action_split_x() -> void:
	if _primary_count < 2:
		_show_toast("Need a 2+ cart stack to peel off 1 single cart for curb hopping.", 2.2)
		return
	if _secondary_count > 0:
		_show_toast("Drop your left-hand [Q] stack first before splitting 1 cart for curb hop!", 2.4)
		return
	var remainder: int = _primary_count - 1
	var fwd: Vector2 = _forward_vec(_heading_angle)
	var drop_pos: Vector2 = _clamp_world_point(_player_pos + fwd * 48.0, 18.0)
	var wedged_here: bool = _check_point_near_curb_or_wall(drop_pos)
	_loose_carts.append({
		"type": _primary_type,
		"count": remainder,
		"pos": drop_pos,
		"vel": Vector2.ZERO,
		"rot": _heading_angle,
		"is_bogged": false,
		"is_wedged": wedged_here,
		"wind_loose": false,
		"creep_grace": 1.2
	})
	_primary_count = 1
	_rebuild_primary_seg_angles()
	Sfx.play_cart_nest_clunk(-2.5)
	_add_popup(_player_pos + Vector2(0, -30), "SPLIT 1 CART (Curb-Hop Ready!)", UiTheme.COL_GREEN)
	if not wedged_here:
		_show_toast("Peeled 1 cart! Watch the parked x%d stack — it'll roll downhill in 1.2s if not wedged!" % remainder, 3.0)
	_refresh_lot_hud()


func _on_action_warm_r() -> void:
	if _primary_count > 0 or _secondary_count > 0:
		_show_toast("Release metal handles ([E]/[Q]) or step inside Vestibule to warm your hands!", 2.4)
		return
	_rub_hands_timer = 2.4
	Sfx.play_click()
	_add_popup(_player_pos + Vector2(0, -32), "*Blowing warm breath on hands*", Color("#FBD38D"))


func _drop_held_stack(is_primary: bool, forced_by_numb: bool) -> void:
	var c_type: String = _primary_type if is_primary else _secondary_type
	var c_cnt: int = _primary_count if is_primary else _secondary_count
	if c_cnt <= 0:
		return
	var fwd: Vector2 = _forward_vec(_heading_angle)
	var left_v: Vector2 = -_right_vec(_heading_angle)
	var drop_pos: Vector2 = _player_pos + fwd * 32.0 if is_primary else (_player_pos + left_v * 30.0 + fwd * 18.0)
	drop_pos = _clamp_world_point(drop_pos, 18.0)
	var wedged_here: bool = (not forced_by_numb) and _check_point_near_curb_or_wall(drop_pos)
	_loose_carts.append({
		"type": c_type,
		"count": c_cnt,
		"pos": drop_pos,
		"vel": _slope_dir * (18.0 if forced_by_numb else 0.0),
		"rot": _heading_angle,
		"is_bogged": false,
		"is_wedged": wedged_here,
		"wind_loose": false,
		"creep_grace": 0.35 if forced_by_numb else 1.2
	})
	if is_primary:
		_primary_type = ""
		_primary_count = 0
		_primary_seg_angles.clear()
		_bog_pull_active = false
	else:
		_secondary_type = ""
		_secondary_count = 0

	Sfx.play_cart_roll(-3.0)
	if wedged_here:
		_add_popup(drop_pos + Vector2(0, -24), "WEDGED AGAINST CURB", UiTheme.COL_GREEN)
	elif not forced_by_numb:
		_add_popup(drop_pos + Vector2(0, -24), "UNATTENDED ON HILL (1.2s)", UiTheme.COL_YELLOW)


func _find_nearest_loose_cart(max_dist: float) -> int:
	var best_idx: int = -1
	var best_d: float = max_dist
	for i in range(_loose_carts.size()):
		var c: Dictionary = _loose_carts[i]
		var cp: Vector2 = c.get("pos", Vector2.ZERO)
		var cnt: int = int(c.get("count", 1))
		var cfwd: Vector2 = _forward_vec(float(c.get("rot", 0.0)))
		var handle_pt: Vector2 = cp - cfwd * 16.0
		var nose_pt: Vector2 = cp + cfwd * (15.0 * float(maxi(0, cnt - 1)) + 14.0)
		var d: float = minf(_player_pos.distance_to(cp), minf(_player_pos.distance_to(handle_pt), _player_pos.distance_to(nose_pt)))
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


func _rebuild_primary_seg_angles() -> void:
	_primary_seg_angles.clear()
	for _i in range(_primary_count):
		_primary_seg_angles.append(_heading_angle)


# ==============================================================================
# MAIN FRAME LOOP: KINEMATICS, CURB RULE, NESTING, COLD, WIND, CARS & AUDIO
# ==============================================================================

func _process(delta: float) -> void:
	if not visible:
		return
	if _night_completed:
		Sfx.update_cart_push_audio(0.0, 0, false, 0.0)
		return

	_night_elapsed += delta
	_curb_hop_sfx_cd = maxf(0.0, _curb_hop_sfx_cd - delta)
	_curb_block_cd = maxf(0.0, _curb_block_cd - delta)
	_mismatch_cd = maxf(0.0, _mismatch_cd - delta)
	_curb_hop_slow_timer = maxf(0.0, _curb_hop_slow_timer - delta)
	_numb_shiver_timer = maxf(0.0, _numb_shiver_timer - delta)
	_cam_shake = maxf(0.0, _cam_shake - delta * 14.0)

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	_update_wind_and_leaves(delta)
	_update_player_and_trains(delta)
	_update_vestibule_doors_and_banking(delta)
	_update_hand_warmth_and_breath(delta)
	var max_runaway_ratio: float = _update_loose_carts_physics(delta)
	_update_lot_cars(delta)
	_update_wireless_mouse_event(delta)
	_update_pike_traffic(delta)
	_update_particles_and_popups(delta)
	_update_camera_and_lights(delta)

	# Drive dynamic multi-layered rolling/clattering/squeaking/runaway audio
	var total_held: int = _primary_count + _secondary_count
	var speed_ratio: float = clampf(_player_vel.length() / 210.0, 0.0, 1.0)
	var has_10yr: bool = (
		(_primary_count > 0 and _primary_type == "full_10yr")
		or (_secondary_count > 0 and _secondary_type == "full_10yr")
	)
	Sfx.update_cart_push_audio(speed_ratio, total_held, has_10yr, max_runaway_ratio)

	_refresh_lot_hud()
	_ground_drawer.queue_redraw()
	_entity_drawer.queue_redraw()
	_canopy_drawer.queue_redraw()
	_additive_root.queue_redraw()
	_hud_overlay_drawer.queue_redraw()


func _update_wind_and_leaves(delta: float) -> void:
	if _wind_gust_active:
		_wind_gust_timer -= delta
		if _wind_gust_timer <= 0.0:
			_wind_gust_active = false
			if _gust_banner != null:
				_gust_banner.visible = false
			var n_cfg: Dictionary = _get_night_cfg(ShiftState.current_day)
			var iv: Array = n_cfg.get("gust_interval_sec", [14.0, 22.0])
			_next_gust_in = _rng.randf_range(float(iv[0]), float(iv[1]))
	else:
		_next_gust_in -= delta
		if _next_gust_in <= 0.0:
			_wind_gust_active = true
			_wind_gust_timer = 4.6
			if _gust_banner != null:
				_gust_banner.visible = true
			# Shake at most 1 exposed wind_loose cart near the player so the slope feels alive & fair
			for i in range(_loose_carts.size()):
				var lc: Dictionary = _loose_carts[i]
				if bool(lc.get("wind_loose", false)) and bool(lc.get("is_wedged", false)):
					var lpos: Vector2 = lc.get("pos", Vector2.ZERO)
					if lpos.distance_to(_player_pos) < 560.0:
						lc["is_wedged"] = false
						lc["wind_loose"] = false
						lc["creep_grace"] = 0.9
						_loose_carts[i] = lc
						_add_popup(lpos + Vector2(0, -24), "BLOWN LOOSE BY GUST!", Color("#90CDF4"))
						break

	var gust_mult: float = 3.2 if _wind_gust_active else 1.0
	for i in range(_leaves.size()):
		var lf: Dictionary = _leaves[i]
		var lp: Vector2 = lf.get("pos", Vector2.ZERO)
		var lspd: float = float(lf.get("speed", 34.0)) * gust_mult
		var wob: float = float(lf.get("wobble", 0.0)) + delta * (6.5 if _wind_gust_active else 2.6)
		var perp: Vector2 = Vector2(-_slope_dir.y, _slope_dir.x)
		lp += _slope_dir * lspd * delta + perp * sin(wob) * 18.0 * delta
		if lp.y > 1370.0 or lp.x < 60.0:
			lp = Vector2(_rng.randf_range(160.0, 1830.0), _rng.randf_range(190.0, 320.0))
		lf["pos"] = lp
		lf["wobble"] = wob
		_leaves[i] = lf


func _update_player_and_trains(delta: float) -> void:
	var input_dir: Vector2 = Vector2.ZERO
	if _numb_shiver_timer <= 0.0:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			input_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			input_dir.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			input_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			input_dir.x += 1.0

	if input_dir.length() > 0.0:
		_click_walk_target = Vector2(-1.0, -1.0)
		input_dir = input_dir.normalized()
		_rub_hands_timer = 0.0
	elif _click_walk_target.x >= 0.0 and _numb_shiver_timer <= 0.0:
		var diff: Vector2 = _click_walk_target - _player_pos
		if diff.length() > 12.0:
			input_dir = diff.normalized()
			_rub_hands_timer = 0.0
		else:
			_click_walk_target = Vector2(-1.0, -1.0)

	var total_carts: int = _primary_count + _secondary_count
	var primary_len: int = maxi(1, _primary_count)
	var is_dual: bool = (_secondary_count > 0)

	# Bogged cart pull-out resistance (0.35s tug then pop onto asphalt!)
	if _bog_pull_active and total_carts > 0:
		if input_dir.length() > 0.1:
			_bog_pull_timer -= delta
			if _bog_pull_timer <= 0.0:
				_bog_pull_active = false
				Sfx.play_curb_hop()
				_cam_shake = 3.2
				_add_popup(_player_pos + Vector2(0, -30), "*POP* Freed off curb!", UiTheme.COL_GREEN)
			else:
				_player_vel = input_dir * 26.0
				_player_pos += _player_vel * delta * 0.25
				return
		else:
			_player_vel = Vector2.ZERO
			return

	if total_carts == 0:
		# Agile empty-handed Host movement
		var target_vel: Vector2 = input_dir * 238.0
		if _curb_hop_slow_timer > 0.0:
			target_vel *= 0.55
		_player_vel = _player_vel.lerp(target_vel, clampf(delta * 14.0, 0.0, 1.0))
		if input_dir.length() > 0.05:
			var target_ang: float = atan2(input_dir.x, -input_dir.y)
			_heading_angle = lerp_angle(_heading_angle, target_ang, clampf(delta * 14.0, 0.0, 1.0))
	else:
		# Continuous articulated cart-train kinematics with mass, length & rotational inertia!
		var mass_mult: float = 1.0 / (1.0 + 0.13 * float(maxi(0, total_carts - 1)))
		var turn_mult: float = 1.0 / (1.0 + 0.30 * float(maxi(0, primary_len - 1)))
		var warmth_turn_mult: float = lerpf(0.58, 1.0, clampf(_hand_warmth / 30.0, 0.0, 1.0))
		var max_turn_rate: float = 4.4 * turn_mult * warmth_turn_mult * (0.82 if is_dual else 1.0)

		var fwd: Vector2 = _forward_vec(_heading_angle)
		var reversing: bool = false

		if input_dir.length() > 0.05:
			var desired_ang: float = atan2(input_dir.x, -input_dir.y)
			var ang_diff: float = angle_difference(_heading_angle, desired_ang)
			# Allow controlled reverse pull when pulling sharply opposite heading
			if absf(ang_diff) > 2.25:
				reversing = true
				var rev_ang: float = atan2(-input_dir.x, input_dir.y)
				var rev_diff: float = angle_difference(_heading_angle, rev_ang)
				var target_av_r: float = clampf(rev_diff * 3.2, -max_turn_rate * 0.7, max_turn_rate * 0.7)
				_ang_vel = lerpf(_ang_vel, target_av_r, clampf(delta * 6.0, 0.0, 1.0))
			else:
				var target_av: float = clampf(ang_diff * 5.0, -max_turn_rate, max_turn_rate)
				_ang_vel = lerpf(_ang_vel, target_av, clampf(delta * 6.5, 0.0, 1.0))
		else:
			_ang_vel = lerpf(_ang_vel, 0.0, clampf(delta * 9.0, 0.0, 1.0))

		# 10-Yr Ancient Fleet Cart busted front-left caster shimmy!
		var has_10yr: bool = (_primary_type == "full_10yr" or (_secondary_count > 0 and _secondary_type == "full_10yr"))
		if has_10yr and _player_vel.length() > 18.0:
			_wobble_phase += delta * 9.5
			_ang_vel += sin(_wobble_phase) * 0.42

		_heading_angle = wrapf(_heading_angle + _ang_vel * delta, -PI, PI)
		fwd = _forward_vec(_heading_angle)

		var base_push_speed: float = 208.0 * mass_mult * (0.85 if is_dual else 1.0)
		if _curb_hop_slow_timer > 0.0:
			base_push_speed *= 0.45

		var slope_dot: float = fwd.dot(_slope_dir) # +1 downhill, -1 uphill
		var slope_factor: float = 1.0 + (slope_dot * 0.18 if slope_dot >= 0.0 else slope_dot * (0.14 + 0.025 * float(total_carts)))
		slope_factor = clampf(slope_factor, 0.52, 1.26)

		var target_push_vel: Vector2 = Vector2.ZERO
		if input_dir.length() > 0.05:
			if reversing:
				target_push_vel = -fwd * (base_push_speed * 0.56)
			else:
				var align_scale: float = clampf(0.42 + 0.58 * maxf(0.0, fwd.dot(input_dir)), 0.40, 1.0)
				target_push_vel = fwd * (base_push_speed * slope_factor * align_scale)
		else:
			# Subtle downhill tug on heavy stacks if standing idle on the hill
			if total_carts >= 3 and not _is_inside_vestibule(_player_pos) and _player_pos.y > 225.0:
				target_push_vel = _slope_dir * (8.0 + float(total_carts) * 2.0)

		_player_vel = _player_vel.lerp(target_push_vel, clampf(delta * 7.5, 0.0, 1.0))

	# Proposed displacement + 6-INCH CURB RULE & OBSTACLE COLLISION
	var prev_pos: Vector2 = _player_pos
	var next_pos: Vector2 = prev_pos + _player_vel * delta
	next_pos = _resolve_world_and_curb_collision(prev_pos, next_pos, total_carts, is_dual)
	_player_pos = next_pos

	# Update articulated segment angles so long stacks visibly flex around corners
	while _primary_seg_angles.size() < _primary_count:
		_primary_seg_angles.append(_heading_angle)
	for k in range(_primary_count):
		var leader_ang: float = _heading_angle if k == 0 else _primary_seg_angles[k - 1]
		_primary_seg_angles[k] = lerp_angle(_primary_seg_angles[k], leader_ang, clampf(delta * (13.0 - float(mini(k, 5)) * 1.4), 0.15, 1.0))
	if _secondary_count > 0:
		_secondary_seg_angle = lerp_angle(_secondary_seg_angle, _heading_angle, clampf(delta * 10.0, 0.2, 1.0))

	# Check front-nose telescoping nesting vs. mismatch clang against loose carts
	if _primary_count > 0:
		_check_held_stack_cart_collisions(true)
	if _secondary_count > 0:
		_check_held_stack_cart_collisions(false)

	# Update cardinal sprite animation for player
	if _player_vel.length() > 10.0:
		var fv: Vector2 = _forward_vec(_heading_angle) if total_carts > 0 else _player_vel.normalized()
		if absf(fv.x) > absf(fv.y):
			_facing_cardinal = "right" if fv.x > 0.0 else "left"
		else:
			_facing_cardinal = "down" if fv.y > 0.0 else "up"
		_walk_anim_t += delta * 8.5

		# Gentle push-assist if bumping an unheld cart empty-handed
		if total_carts == 0:
			for i in range(_loose_carts.size()):
				var lc: Dictionary = _loose_carts[i]
				var lpos: Vector2 = lc.get("pos", Vector2.ZERO)
				if _player_pos.distance_to(lpos) < 30.0 and not bool(lc.get("is_bogged", false)):
					var push_dir: Vector2 = (_player_pos.direction_to(lpos))
					lc["pos"] = _clamp_world_point(lpos + push_dir * 42.0 * delta, 18.0)
					_loose_carts[i] = lc


func _resolve_world_and_curb_collision(
	prev_pos: Vector2,
	next_pos: Vector2,
	total_carts: int,
	is_dual: bool
) -> Vector2:
	var res: Vector2 = next_pos
	var fwd: Vector2 = _forward_vec(_heading_angle)
	var front_reach: float = 0.0
	if _primary_count > 0:
		front_reach = 28.0 + 15.0 * float(_primary_count - 1) + 20.0
	var nose_prev: Vector2 = prev_pos + fwd * front_reach
	var nose_next: Vector2 = res + fwd * front_reach

	# 1. Outer perimeter walls (Retaining wall x=70, Right fence x=1840, Berm edge y=1340)
	var side_pad: float = 34.0 if is_dual else 20.0
	res.x = clampf(res.x, 76.0 + side_pad, 1834.0 - side_pad)
	res.y = clampf(res.y, 38.0, 1336.0)

	# 2. Storefront solid buildings (leaving ONLY Vestibule x=388..772 open above y=165!)
	var check_y: float = minf(res.y, nose_next.y)
	if check_y < 165.0:
		# Left Store Pickup building (x < 388) and Right Striped Cinderblock Wall (x > 772)
		if prev_pos.x < 388.0 or prev_pos.x > 772.0:
			var push_down: float = 166.0 - check_y
			res.y += push_down
		else:
			# Inside vestibule X range: check front glass walls on either side of sliding doors (x=495..665)
			if prev_pos.y >= 164.0 and check_y < 164.0:
				var cross_x: float = nose_next.x if _primary_count > 0 else res.x
				if cross_x < 498.0 or cross_x > 662.0:
					res.y += (165.0 - check_y)
			res.x = clampf(res.x, 396.0, 764.0)
			res.y = maxf(res.y, 40.0)

	# 3. THE 6-INCH SIDEWALK CURB & SINGLE FLUSH ADA CROSSWALK RAMP (y = 215, flush ramp x = 510..650)
	var curb_y: float = 215.0
	if total_carts <= 1 and (not is_dual):
		var prev_cy: float = nose_prev.y if (_primary_count > 0 and res.y < prev_pos.y) else prev_pos.y
		var next_cy: float = nose_next.y if (_primary_count > 0 and res.y < prev_pos.y) else res.y
		var hop_up: bool = (prev_cy >= curb_y and next_cy < curb_y)
		var hop_dn: bool = (prev_pos.y <= curb_y and res.y > curb_y)
		if hop_up or hop_dn:
			var hx: float = nose_next.x if (hop_up and _primary_count > 0) else res.x
			var on_ramp_1: bool = (hx >= 510.0 and hx <= 650.0)
			if not on_ramp_1:
				var hoppable: bool = ((hx >= 240.0 and hx < 510.0) or (hx > 650.0 and hx <= 1450.0))
				if hoppable:
					if _curb_hop_sfx_cd <= 0.0:
						_curb_hop_sfx_cd = 0.65
						_curb_hop_slow_timer = 0.28
						Sfx.play_curb_hop()
						if total_carts == 1:
							_cam_shake = 2.4
							_add_popup(res + Vector2(0, -28), "*THUD* 1-Cart Curb Hop!", UiTheme.COL_YELLOW)
				else:
					res.y = (curb_y + 2.0) if hop_up else (curb_y - 2.0)
	else:
		# IMPASSABLE 6-INCH CURB FOR 2+ STACKED CARTS OR DUAL-WIELDING (blocks both push & rotation swing!)
		var blocked_by_curb: bool = false
		if prev_pos.y >= curb_y:
			var tip_Now: Vector2 = res + fwd * front_reach
			if tip_Now.y < curb_y + 2.0 and (tip_Now.x < 510.0 or tip_Now.x > 650.0):
				res.y += (curb_y + 2.0) - tip_Now.y
				blocked_by_curb = true
			if res.y < curb_y + 2.0 and (res.x < 510.0 or res.x > 650.0):
				res.y = curb_y + 2.0
				blocked_by_curb = true
		else:
			if res.y > curb_y - 2.0 and (res.x < 510.0 or res.x > 650.0):
				res.y = curb_y - 2.0
				blocked_by_curb = true

		if blocked_by_curb:
			_player_vel.y = 0.0
			_ang_vel *= 0.25
			if _curb_block_cd <= 0.0:
				_curb_block_cd = 1.15
				Sfx.play_cart_mismatch_clang(-2.0)
				Sfx.play_curb_hop(-1.5)
				_cam_shake = 3.0
				_show_toast("Can't jump a 6-inch curb with multiple carts — use the flush crosswalk ramp!", 3.2)

	# 4. Concrete Bollards (radius 13px) & Flexible Delineators
	var body_rad: float = 26.0 if is_dual else 16.0
	for bol in _bollards:
		res = _push_circle_from_point(res, bol, body_rad + 11.0)
		if _primary_count > 0:
			var n_pt: Vector2 = res + fwd * front_reach
			var pushed_n: Vector2 = _push_circle_from_point(n_pt, bol, 22.0)
			res += (pushed_n - n_pt)

	for del_pt in _delineators:
		res = _push_circle_from_point(res, del_pt, body_rad + 8.0)

	# 5. Curbed Mulch / Autumn Tree Islands
	for isl in _islands:
		var r_arr: Array = isl.get("rect", [0.0, 0.0, 10.0, 10.0])
		var ir: Rect2 = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		res = _push_point_from_rect(res, ir, body_rad)
		if _primary_count > 0:
			var n_pt2: Vector2 = res + fwd * front_reach
			var pushed_n2: Vector2 = _push_point_from_rect(n_pt2, ir, 16.0)
			res += (pushed_n2 - n_pt2)

	# 6. Parked / Moving Cars & Wireless-Mouse SUV Blockade!
	for car in _lot_cars:
		if str(car.get("state", "")) == "GONE":
			continue
		var car_rect: Rect2 = _get_car_aabb(car.get("pos", Vector2.ZERO), float(car.get("rot", 0.0)))
		res = _push_point_from_rect(res, car_rect, body_rad)
		if _primary_count > 0:
			var mid_pt: Vector2 = res + fwd * (front_reach * 0.55)
			var tip_pt: Vector2 = res + fwd * front_reach
			res += (_push_point_from_rect(mid_pt, car_rect, 15.0) - mid_pt)
			res += (_push_point_from_rect(tip_pt, car_rect, 15.0) - tip_pt)

	if _mouse_state in ["ARRIVING_UP", "ARRIVING_CUT", "SHOPPER_IN", "PARKED", "SHOPPER_OUT", "LEAVING"]:
		var suv_rect: Rect2 = _get_car_aabb(_mouse_suv_pos, _mouse_suv_rot)
		res = _push_point_from_rect(res, suv_rect, body_rad)
		if _primary_count > 0:
			var tip_suv: Vector2 = res + fwd * front_reach
			var pushed_suv: Vector2 = _push_point_from_rect(tip_suv, suv_rect, 16.0)
			if pushed_suv.distance_to(tip_suv) > 0.1 and _curb_block_cd <= 0.0 and _mouse_state == "PARKED":
				_curb_block_cd = 1.4
				Sfx.play_cart_mismatch_clang(-2.5)
				_show_toast("SUV is blocking the flush ramp! Wait him out, or press [X] to split 1 cart over the curb!", 3.4)
			res += (pushed_suv - tip_suv)

	return res


func _check_held_stack_cart_collisions(is_primary: bool) -> void:
	var h_type: String = _primary_type if is_primary else _secondary_type
	var h_cnt: int = _primary_count if is_primary else _secondary_count
	if h_cnt <= 0:
		return
	var fwd: Vector2 = _forward_vec(_heading_angle)
	var left_v: Vector2 = -_right_vec(_heading_angle)
	var base_pt: Vector2 = (_player_pos + fwd * 28.0) if is_primary else (_player_pos + left_v * 30.0 + fwd * 18.0)
	var nose_pt: Vector2 = base_pt + fwd * (15.0 * float(maxi(0, h_cnt - 1)) + 16.0)

	var i: int = _loose_carts.size() - 1
	while i >= 0:
		var lc: Dictionary = _loose_carts[i]
		var lpos: Vector2 = lc.get("pos", Vector2.ZERO)
		var ltype: String = str(lc.get("type", ""))
		var lcnt: int = int(lc.get("count", 1))
		var dist: float = minf(nose_pt.distance_to(lpos), base_pt.distance_to(lpos))
		if dist < 34.0:
			if ltype == h_type and not bool(lc.get("is_bogged", false)):
				# TELESCOPING SAME-TYPE MERGE!
				_loose_carts.remove_at(i)
				if is_primary:
					_primary_count += lcnt
					_rebuild_primary_seg_angles()
				else:
					_secondary_count += lcnt
				var new_total: int = _primary_count if is_primary else _secondary_count
				_max_stack_pushed = maxi(_max_stack_pushed, _primary_count + _secondary_count)
				Sfx.play_cart_nest_clunk()
				_cam_shake = 4.2
				_spawn_sparks(lpos)
				_add_popup(lpos + Vector2(0, -28), "+%d NESTED (x%d)" % [lcnt, new_total], UiTheme.COL_YELLOW)
				return
			elif ltype != h_type:
				# INCOMPATIBLE CART FRAME MISMATCH CLANG!
				var push_away: Vector2 = _player_pos.direction_to(lpos)
				if not bool(lc.get("is_bogged", false)):
					lc["pos"] = _clamp_world_point(lpos + push_away * 14.0, 18.0)
					_loose_carts[i] = lc
				_player_vel = -push_away * 68.0
				if _mismatch_cd <= 0.0:
					_mismatch_cd = 0.85
					Sfx.play_cart_mismatch_clang()
					_cam_shake = 3.0
					_spawn_sparks((nose_pt + lpos) * 0.5)
					_show_toast("%s won't nest into a %s!" % [
						ShiftState.get_cart_type_label(h_type),
						ShiftState.get_cart_type_label(ltype)
					], 2.8)
				return
		i -= 1


# ==============================================================================
# VESTIBULE SLIDING DOORS, AUTO-BANKING & 25/25 COMPLETION GATE
# ==============================================================================

func _update_vestibule_doors_and_banking(delta: float) -> void:
	var door_center: Vector2 = Vector2(580.0, 162.0)
	var near_door: bool = (_player_pos.distance_to(door_center) < 145.0)
	if _mouse_shopper_visible and _mouse_shopper_pos.distance_to(door_center) < 120.0:
		near_door = true

	var target_open: float = 1.0 if near_door else 0.0
	_door_open_ratio = move_toward(_door_open_ratio, target_open, delta * 3.4)
	if near_door and not _door_was_open:
		_door_was_open = true
		Sfx.play_door_open()
	elif (not near_door) and _door_was_open and _door_open_ratio <= 0.05:
		_door_was_open = false
		Sfx.play_door_close()

	# Auto-bank held cart stacks as soon as they are wheeled cleanly inside the warm Vestibule Bay!
	if _primary_count > 0 or _secondary_count > 0:
		var fwd: Vector2 = _forward_vec(_heading_angle)
		var nose_pt: Vector2 = _player_pos + fwd * (28.0 + 15.0 * float(maxi(0, _primary_count - 1)))
		if _is_inside_vestibule(_player_pos) or _is_inside_vestibule(nose_pt):
			if _player_pos.y <= 152.0 or nose_pt.y <= 136.0:
				_bank_held_stacks_into_vestibule()


func _is_inside_vestibule(pt: Vector2) -> bool:
	return pt.x >= 384.0 and pt.x <= 776.0 and pt.y >= 24.0 and pt.y <= 162.0


func _bank_held_stacks_into_vestibule() -> void:
	var banked_now: int = 0
	var was_dual: bool = (_primary_count > 0 and _secondary_count > 0)
	if _primary_count > 0:
		_vestibule_counts[_primary_type] = int(_vestibule_counts.get(_primary_type, 0)) + _primary_count
		banked_now += _primary_count
		_primary_type = ""
		_primary_count = 0
		_primary_seg_angles.clear()
		_bog_pull_active = false
	if _secondary_count > 0:
		_vestibule_counts[_secondary_type] = int(_vestibule_counts.get(_secondary_type, 0)) + _secondary_count
		banked_now += _secondary_count
		_secondary_type = ""
		_secondary_count = 0

	if banked_now <= 0:
		return

	_trips_made += 1
	if was_dual:
		_dual_wield_trips += 1
	_collected_this_night += banked_now
	ShiftState.carts_in_vestibule = mini(ShiftState.TOTAL_STORE_CARTS, ShiftState.carts_in_vestibule + banked_now)
	Sfx.play_cart_nest_clunk(1.5)
	Sfx.play_confirm()
	_cam_shake = 3.5

	_add_popup(
		Vector2(580.0, 108.0),
		"+%d BANKED! (%d / %d)" % [banked_now, ShiftState.carts_in_vestibule, ShiftState.TOTAL_STORE_CARTS],
		UiTheme.COL_GREEN
	)

	if ShiftState.carts_in_vestibule >= ShiftState.TOTAL_STORE_CARTS:
		_show_toast("ALL 25 / 25 CARTS IN THE BAY! Click [LOCK DOORS & CLOCK OUT] or press [L]!", 6.0)
		ShiftState.add_walkie(
			"MOD",
			"Count's 25 out of 25 in the vestibule! Step inside and hit Lock Doors [L] so we can set the alarm and get out of here!",
			"normal"
		)
	else:
		var rem: int = ShiftState.TOTAL_STORE_CARTS - ShiftState.carts_in_vestibule
		_show_toast("Banked +%d! Vestibule: %d/25 (%d left out in the dark)." % [banked_now, ShiftState.carts_in_vestibule, rem], 3.2)

	ShiftState.task_updated.emit()
	ShiftState.state_updated.emit()


func _attempt_lock_doors_and_clock_out() -> void:
	var count_now: int = ShiftState.carts_in_vestibule
	if count_now < ShiftState.TOTAL_STORE_CARTS:
		var missing: int = ShiftState.TOTAL_STORE_CARTS - count_now
		Sfx.play_wrong()
		var msg: String = "Count's %d/25! Leave one cart on that hill in this wind and a morning shopper's filing an insurance claim before we open. Go get the last %d!" % [count_now, missing]
		_show_toast(msg, 4.4)
		ShiftState.add_walkie("MOD", msg, "urgent")
		return

	# 25 / 25 COMPLETE!
	_night_completed = true
	Sfx.play_confirm()
	Sfx.play_door_close()
	Sfx.update_cart_push_audio(0.0, 0, false, 0.0)

	var day_n: int = ShiftState.current_day
	if day_n >= 3:
		ShiftState.add_walkie(
			"MOD",
			"Twenty-five out of twenty-five in the bay, zero morning insurance claims. First full solo shift without Dale in the books, Host. Doors are locked — go warm your hands up.",
			"normal"
		)
	else:
		ShiftState.add_walkie(
			"MOD",
			"All twenty-five carts accounted for. Deadbolt's turned, alarm's armed. See you back at the podium tomorrow, Host.",
			"normal"
		)

	_open_finale_modal(day_n)


func _open_finale_modal(day_n: int) -> void:
	if _finale_overlay == null:
		return
	_finale_overlay.visible = true
	for c in _finale_actions.get_children():
		c.queue_free()

	if day_n >= 3:
		_finale_title.text = "EARLY DEMO FINALE COMPLETE — DAY 3 (%s)" % ShiftState.calendar_label
		_finale_body.text = (
			"9:00 PM — Store #0412 is locked tight.\n\n"
			+ "Without Dale beside you on the stand, you survived a full solo day at Better Buy and hauled every single incompatible cart model off the freezing Oak Ridge Pike hill before anyone could show up tomorrow morning with a dented fender.\n\n"
			+ "• Vestibule Cart Count:  25 / 25 Secured (Zero Insurance Claims)\n"
			+ "• Hauls Completed:  %d Trips  |  Largest Train Pushed:  x%d Carts\n"
			+ "• Dual-Wield Hauls:  %d  |  Runaway Car Dents:  %d\n"
			+ "• Wireless-Mouse Fire-Lane Blockade:  %s  |  Final Shift CSAT:  %d%%"
		) % [
			maxi(1, _trips_made),
			_max_stack_pushed,
			_dual_wield_trips,
			_car_dents_tonight,
			"Survived" if _mouse_survived else "Clear",
			ShiftState.csat_score
		]
	else:
		_finale_title.text = "NIGHT %d LOCKUP COMPLETE — %s (25 / 25)" % [day_n, ShiftState.calendar_label]
		_finale_body.text = (
			"9:00 PM — All 25 store carts are nested cleanly across the 5 vestibule return lanes.\n\n"
			+ "• Vestibule Cart Count:  25 / 25 Secured\n"
			+ "• Hauls Completed:  %d Trips  |  Largest Train Pushed:  x%d Carts\n"
			+ "• Dual-Wield Hauls:  %d  |  Runaway Car Dents:  %d\n"
			+ "• Final Shift CSAT:  %d%%\n\n"
			+ "Tomorrow's closing sweep gets steeper and colder as October wears on."
		) % [
			maxi(1, _trips_made),
			_max_stack_pushed,
			_dual_wield_trips,
			_car_dents_tonight,
			ShiftState.csat_score
		]

	if day_n < 3:
		var btn_next: Button = Button.new()
		btn_next.text = "Start Day %d Morning Shift ->" % (day_n + 1)
		btn_next.custom_minimum_size = Vector2(210.0, 40.0)
		UiTheme.style_button(btn_next, Color("#1D5E3A"), UiTheme.COL_YELLOW, 13)
		btn_next.pressed.connect(func() -> void:
			_finale_overlay.visible = false
			ShiftState.start_daytime_shift(day_n + 1)
		)
		_finale_actions.add_child(btn_next)

		var btn_next_lot: Button = Button.new()
		btn_next_lot.text = "Jump to Night %d Lot ->" % (day_n + 1)
		btn_next_lot.custom_minimum_size = Vector2(180.0, 40.0)
		UiTheme.style_button(btn_next_lot, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)
		btn_next_lot.pressed.connect(func() -> void:
			ShiftState.start_cart_lot_night(day_n + 1)
		)
		_finale_actions.add_child(btn_next_lot)

	var btn_replay: Button = Button.new()
	btn_replay.text = "Replay Night %d" % day_n
	btn_replay.custom_minimum_size = Vector2(145.0, 40.0)
	UiTheme.style_button(btn_replay, UiTheme.COL_BLUE, UiTheme.COL_TEXT, 13)
	btn_replay.pressed.connect(func() -> void:
		ShiftState.start_cart_lot_night(day_n)
	)
	_finale_actions.add_child(btn_replay)

	var btn_pod: Button = Button.new()
	btn_pod.text = "Return to Podium"
	btn_pod.custom_minimum_size = Vector2(160.0, 40.0)
	UiTheme.style_button(btn_pod, Color("#28354D"), UiTheme.COL_YELLOW, 13)
	btn_pod.pressed.connect(func() -> void:
		_finale_overlay.visible = false
		ShiftState.return_to_podium()
	)
	_finale_actions.add_child(btn_pod)


# ==============================================================================
# FREEZING METAL HANDLES, BREATH PUFFS & RUNAWAY CART HILL PHYSICS
# ==============================================================================

func _update_hand_warmth_and_breath(delta: float) -> void:
	var in_vest: bool = _is_inside_vestibule(_player_pos)
	if not ENABLE_COLD_HANDS_MECHANIC:
		_hand_warmth = 100.0
		_numb_shiver_timer = 0.0
		_rub_hands_timer = 0.0
		if not in_vest:
			_breath_timer -= delta
			if _breath_timer <= 0.0:
				_breath_timer = 2.6
				var fdir0: Vector2 = _forward_vec(_heading_angle)
				_breath_puffs.append({
					"pos": _player_pos + Vector2(0.0, -34.0) + fdir0 * 8.0,
					"vel": fdir0 * 12.0 + _slope_dir * (26.0 if _wind_gust_active else 9.0) + Vector2(0.0, -8.0),
					"life": 1.15,
					"max_life": 1.15
				})
		return

	var n_cfg: Dictionary = _get_night_cfg(ShiftState.current_day)
	var night_cold: float = float(n_cfg.get("cold_mult", 1.0))
	var gust_mult: float = 1.45 if _wind_gust_active else 1.0
	var r_key: bool = Input.is_key_pressed(KEY_R) and _primary_count == 0 and _secondary_count == 0

	if _rub_hands_timer > 0.0:
		_rub_hands_timer = maxf(0.0, _rub_hands_timer - delta)

	if in_vest:
		_hand_warmth = minf(100.0, _hand_warmth + 45.0 * delta)
	elif (_rub_hands_timer > 0.0 or r_key) and _primary_count == 0 and _secondary_count == 0:
		_hand_warmth = minf(100.0, _hand_warmth + 22.0 * delta)
	elif _primary_count > 0 and _secondary_count > 0:
		# Dual-wielding bare cold steel drains 2.1x faster (-6.0%/s base)!
		_hand_warmth = maxf(0.0, _hand_warmth - 6.0 * night_cold * gust_mult * delta)
	elif _primary_count > 0 or _secondary_count > 0:
		_hand_warmth = maxf(0.0, _hand_warmth - 2.8 * night_cold * gust_mult * delta)
	else:
		if _hand_warmth > 55.0:
			_hand_warmth = maxf(55.0, _hand_warmth - 0.35 * night_cold * delta)

	# 0% Warmth -> HANDS NUMB!
	if _hand_warmth <= 0.01 and _numb_shiver_timer <= 0.0:
		if _secondary_count > 0:
			_drop_held_stack(false, true)
			_numb_shiver_timer = 0.85
			_hand_warmth = 16.0
			Sfx.play_cart_mismatch_clang()
			_show_toast("HANDS NUMB! Left hand lost grip & dropped off-hand stack on the hill!", 3.8)
		elif _primary_count > 0:
			_drop_held_stack(true, true)
			_numb_shiver_timer = 1.2
			_hand_warmth = 18.0
			Sfx.play_cart_mismatch_clang()
			_show_toast("HANDS NUMB! Fingers froze on the steel handle — rub hands [R] or get inside!", 3.8)

	# Visible cold white breath puffs every 2.2s outside
	if not in_vest:
		_breath_timer -= delta * (2.2 if (_rub_hands_timer > 0.0 or r_key) else 1.0)
		if _breath_timer <= 0.0:
			_breath_timer = 2.2
			var fdir: Vector2 = _forward_vec(_heading_angle)
			_breath_puffs.append({
				"pos": _player_pos + Vector2(0.0, -34.0) + fdir * 8.0,
				"vel": fdir * 12.0 + _slope_dir * (26.0 if _wind_gust_active else 9.0) + Vector2(0.0, -8.0),
				"life": 1.15,
				"max_life": 1.15
			})


func _update_loose_carts_physics(delta: float) -> float:
	var max_runaway_ratio: float = 0.0
	for i in range(_loose_carts.size()):
		var lc: Dictionary = _loose_carts[i]
		if bool(lc.get("is_bogged", false)) or bool(lc.get("is_wedged", false)):
			lc["vel"] = Vector2.ZERO
			_loose_carts[i] = lc
			continue

		var pos: Vector2 = lc.get("pos", Vector2.ZERO)
		var vel: Vector2 = lc.get("vel", Vector2.ZERO)
		var grace: float = float(lc.get("creep_grace", 1.2))
		if grace > 0.0:
			grace -= delta * (1.5 if _wind_gust_active else 1.0)
			lc["creep_grace"] = grace
			_loose_carts[i] = lc
			continue

		# Gravity + October wind gust accelerates unattended cart downhill along SLOPE_DIR!
		var accel: float = 96.0 if _wind_gust_active else 66.0
		vel += _slope_dir * accel * delta
		if vel.length() > 215.0:
			vel = vel.normalized() * 215.0
		var next_p: Vector2 = pos + vel * delta
		if vel.length() > 14.0:
			lc["rot"] = lerp_angle(float(lc.get("rot", PI)), atan2(vel.x, -vel.y), clampf(delta * 5.0, 0.0, 1.0))

		# Check collision with parked/moving cars -> CAR DENT ALARM!
		var hit_car: bool = false
		for c_idx in range(_lot_cars.size()):
			var car: Dictionary = _lot_cars[c_idx]
			if str(car.get("state", "")) == "GONE":
				continue
			var crect: Rect2 = _get_car_aabb(car.get("pos", Vector2.ZERO), float(car.get("rot", 0.0)))
			if crect.grow(14.0).has_point(next_p):
				hit_car = true
				var impact_spd: float = vel.length()
				next_p = _push_point_from_rect(next_p, crect, 18.0)
				vel = Vector2.ZERO
				lc["is_wedged"] = true
				if impact_spd > 42.0 and float(car.get("alarm_timer", 0.0)) <= 0.0:
					car["alarm_timer"] = 3.0
					_lot_cars[c_idx] = car
					_car_dents_tonight += 1
					ShiftState.csat_score = maxi(0, ShiftState.csat_score - 6)
					ShiftState.state_updated.emit()
					Sfx.play_car_dent_alarm()
					_cam_shake = 6.5
					_spawn_sparks(next_p)
					_add_popup(next_p + Vector2(0, -34), "CAR ALARM! (-6% CSAT)", UiTheme.COL_RED)
					ShiftState.add_walkie(
						"MOD",
						"Host, is that a CAR ALARM out in the lot?! Do NOT let runaway carts roll down that hill into parked cars!",
						"urgent"
					)
				break

		# Check islands, curbs, & perimeter berm (wedges cleanly instead of escaping bounds!)
		if not hit_car:
			for isl in _islands:
				var r_arr: Array = isl.get("rect", [0.0, 0.0, 10.0, 10.0])
				var ir: Rect2 = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
				if ir.grow(15.0).has_point(next_p):
					next_p = _push_point_from_rect(next_p, ir, 16.0)
					vel = Vector2.ZERO
					lc["is_wedged"] = true
					Sfx.play_curb_hop(-3.0)
					break

			if next_p.x <= 86.0 or next_p.x >= 1824.0 or next_p.y >= 1322.0 or (next_p.y <= 220.0 and (next_p.x < 510.0 or next_p.x > 650.0)):
				next_p = _clamp_world_point(next_p, 18.0)
				if next_p.y >= 1316.0:
					lc["is_bogged"] = true
				else:
					lc["is_wedged"] = true
				vel = Vector2.ZERO
				Sfx.play_curb_hop(-3.0)

		lc["pos"] = next_p
		lc["vel"] = vel
		_loose_carts[i] = lc
		max_runaway_ratio = maxf(max_runaway_ratio, clampf(vel.length() / 195.0, 0.0, 1.0))

	return max_runaway_ratio


# ==============================================================================
# DEPARTING PARKED CARS, 8:53 PM WIRELESS-MOUSE SUV & OAK RIDGE PIKE TRAFFIC
# ==============================================================================

func _update_lot_cars(delta: float) -> void:
	for i in range(_lot_cars.size()):
		var car: Dictionary = _lot_cars[i]
		var st: String = str(car.get("state", "PARKED"))
		if st == "GONE":
			continue

		var alarm_t: float = float(car.get("alarm_timer", 0.0))
		if alarm_t > 0.0:
			car["alarm_timer"] = maxf(0.0, alarm_t - delta)
		var horn_cd: float = maxf(0.0, float(car.get("horn_cd", 0.0)) - delta)
		car["horn_cd"] = horn_cd

		var dep_at: float = float(car.get("departs_at", -1.0))
		var cpos: Vector2 = car.get("pos", Vector2.ZERO)
		var crot: float = float(car.get("rot", 1.5708))
		var aisle_x: float = float(car.get("aisle_x", 455.0))

		if st == "PARKED":
			if dep_at > 0.0 and _night_elapsed >= dep_at:
				car["state"] = "WARMUP"
				car["state_timer"] = 2.6
				car["lights_on"] = true
		elif st == "WARMUP":
			var wt: float = float(car.get("state_timer", 0.0)) - delta
			car["state_timer"] = wt
			if wt <= 0.0:
				car["state"] = "BACKING"
		elif st == "BACKING":
			var target_x: float = aisle_x
			var dir_x: float = signf(target_x - cpos.x)
			var probe: Vector2 = cpos + Vector2(dir_x * 68.0, 0.0)
			if _is_path_blocked_by_player(probe, 64.0):
				if horn_cd <= 0.0:
					car["horn_cd"] = 2.2
					Sfx.play_car_horn()
					_add_popup(cpos + Vector2(0, -44), "*HONK!* Backing Out!", UiTheme.COL_YELLOW)
			else:
				cpos.x = move_toward(cpos.x, target_x, 48.0 * delta)
				if absf(cpos.x - target_x) <= 2.0:
					car["state"] = "AISLE_DOWN"
		elif st == "AISLE_DOWN":
			crot = lerp_angle(crot, PI, clampf(delta * 5.5, 0.0, 1.0))
			var probe_d: Vector2 = cpos + Vector2(0.0, 82.0)
			if _is_path_blocked_by_player(probe_d, 62.0):
				if horn_cd <= 0.0:
					car["horn_cd"] = 2.2
					Sfx.play_car_horn()
					_add_popup(cpos + Vector2(0, -44), "*BEEP BEEP!*", UiTheme.COL_YELLOW)
			else:
				cpos.y = move_toward(cpos.y, 1255.0, 118.0 * delta)
				if absf(cpos.y - 1255.0) <= 3.0:
					car["state"] = "LOOP_WEST"
		elif st == "LOOP_WEST":
			crot = lerp_angle(crot, -PI * 0.5, clampf(delta * 6.0, 0.0, 1.0))
			var probe_w: Vector2 = cpos + Vector2(-82.0, 0.0)
			if _is_path_blocked_by_player(probe_w, 60.0):
				if horn_cd <= 0.0:
					car["horn_cd"] = 2.2
					Sfx.play_car_horn()
			else:
				cpos.x = move_toward(cpos.x, 210.0, 138.0 * delta)
				if absf(cpos.x - 210.0) <= 3.0:
					car["state"] = "PIKE_OUT"
		elif st == "PIKE_OUT":
			crot = lerp_angle(crot, PI, clampf(delta * 6.5, 0.0, 1.0))
			cpos.y += 155.0 * delta
			if cpos.y > 1520.0:
				car["state"] = "GONE"

		car["pos"] = cpos
		car["rot"] = crot
		_lot_cars[i] = car


func _trigger_wireless_mouse_asshole() -> void:
	if _mouse_state in ["ARRIVING_UP", "ARRIVING_CUT", "SHOPPER_IN", "PARKED", "SHOPPER_OUT"]:
		_show_toast("Wireless-Mouse SUV is already active in the Fire Lane!", 2.0)
		return
	_mouse_triggered = true
	_mouse_state = "ARRIVING_UP"
	_mouse_suv_pos = Vector2(155.0, 1410.0)
	_mouse_suv_rot = 0.0 # Nose UP (-Y)
	_mouse_shopper_visible = false
	_mouse_bubble_text = ""
	Sfx.play_firelane_screech()
	_show_toast("SCREECHING TIRES AT LOT ENTRANCE — WATCH THE FIRE LANE!!", 3.6)


func _update_wireless_mouse_event(delta: float) -> void:
	_mouse_horn_cd = maxf(0.0, _mouse_horn_cd - delta)
	var n_cfg: Dictionary = _get_night_cfg(ShiftState.current_day)
	if (not _mouse_triggered) and bool(n_cfg.get("mouse_asshole_enabled", false)):
		if _night_elapsed >= 28.0 or _collected_this_night >= 4:
			_trigger_wireless_mouse_asshole()

	match _mouse_state:
		"ARRIVING_UP":
			_push_player_aside_from_suv()
			_mouse_suv_pos.y = move_toward(_mouse_suv_pos.y, 256.0, 430.0 * delta)
			if absf(_mouse_suv_pos.y - 256.0) <= 4.0:
				_mouse_state = "ARRIVING_CUT"
				Sfx.play_firelane_screech(-2.0)
		"ARRIVING_CUT":
			_push_player_aside_from_suv()
			_mouse_suv_rot = lerp_angle(_mouse_suv_rot, PI * 0.5, clampf(delta * 9.0, 0.0, 1.0))
			_mouse_suv_pos = _mouse_suv_pos.move_toward(Vector2(575.0, 222.0), 360.0 * delta)
			if _mouse_suv_pos.distance_to(Vector2(575.0, 222.0)) <= 3.0:
				_mouse_suv_pos = Vector2(575.0, 222.0)
				_mouse_suv_rot = PI * 0.5 # Parked SIDEWAYS right across the x=510..650 flush ramp!
				_mouse_state = "SHOPPER_IN"
				_mouse_shopper_visible = true
				_mouse_shopper_pos = Vector2(575.0, 196.0)
				_mouse_bubble_text = "WAIT DON'T LOCK UP I JUST NEED A WIRELESS MOUSE!!"
				Sfx.play_car_horn(-2.0)
				ShiftState.add_walkie(
					"MOD",
					"Are you KIDDING me?! Some guy in a dark SUV just parked sideways across the Fire Lane ramp at 8:53 PM yelling 'I JUST NEED A WIRELESS MOUSE!!' Flush ramp's blocked for ~38s!",
					"urgent"
				)
		"SHOPPER_IN":
			_mouse_shopper_pos = _mouse_shopper_pos.move_toward(Vector2(580.0, 82.0), 235.0 * delta)
			if _mouse_shopper_pos.distance_to(Vector2(580.0, 82.0)) <= 4.0:
				_mouse_shopper_visible = false
				_mouse_bubble_text = ""
				_mouse_state = "PARKED"
				_mouse_timer = 38.0
		"PARKED":
			_mouse_timer -= delta
			if _mouse_timer <= 0.0:
				_mouse_state = "SHOPPER_OUT"
				_mouse_shopper_visible = true
				_mouse_shopper_pos = Vector2(580.0, 88.0)
				_mouse_bubble_text = "GOT IT THANKS BRO!!"
				ShiftState.add_walkie(
					"STORE PICKUP",
					"Wireless-mouse guy finally tapped his card (declined the Better Buy Card, obviously). He's sprinting back out to his SUV now!",
					"normal"
				)
		"SHOPPER_OUT":
			_mouse_shopper_pos = _mouse_shopper_pos.move_toward(Vector2(575.0, 198.0), 255.0 * delta)
			if _mouse_shopper_pos.distance_to(Vector2(575.0, 198.0)) <= 5.0:
				_mouse_shopper_visible = false
				_mouse_bubble_text = ""
				_mouse_survived = true
				_mouse_state = "LEAVING"
				Sfx.play_firelane_screech(-1.5)
				_show_toast("Flush Crosswalk Ramp is CLEAR again!", 3.2)
		"LEAVING":
			if _mouse_suv_pos.x < 1765.0:
				_mouse_suv_rot = lerp_angle(_mouse_suv_rot, PI * 0.5, clampf(delta * 8.0, 0.0, 1.0))
				_mouse_suv_pos.x = move_toward(_mouse_suv_pos.x, 1770.0, 390.0 * delta)
			else:
				_mouse_suv_rot = lerp_angle(_mouse_suv_rot, PI, clampf(delta * 8.0, 0.0, 1.0))
				_mouse_suv_pos.y += 410.0 * delta
				if _mouse_suv_pos.y > 1520.0:
					_mouse_state = "DONE"


func _push_player_aside_from_suv() -> void:
	if _player_pos.distance_to(_mouse_suv_pos) < 88.0:
		if _mouse_horn_cd <= 0.0:
			_mouse_horn_cd = 1.1
			Sfx.play_car_horn()
		var away: Vector2 = _mouse_suv_pos.direction_to(_player_pos)
		if away.length() < 0.05:
			away = Vector2(1.0, 0.0)
		_player_pos = _clamp_world_point(_mouse_suv_pos + away * 90.0, 20.0)


func _update_pike_traffic(delta: float) -> void:
	_pike_spawn_timer -= delta
	if _pike_spawn_timer <= 0.0:
		_pike_spawn_timer = _rng.randf_range(1.1, 2.6)
		var eastbound: bool = (_rng.randf() < 0.5)
		var lane_y: float = (1422.0 if _rng.randf() < 0.5 else 1433.0) if eastbound else (1395.0 if _rng.randf() < 0.5 else 1406.0)
		var cols: Array[Color] = [Color("#334155"), Color("#475569"), Color("#7F1D1D"), Color("#1E3A8A"), Color("#CBD5E1")]
		_pike_cars.append({
			"pos": Vector2(-80.0 if eastbound else (WORLD_W + 80.0), lane_y),
			"vel_x": _rng.randf_range(340.0, 490.0) * (1.0 if eastbound else -1.0),
			"col": cols[_rng.randi() % cols.size()]
		})

	var idx: int = _pike_cars.size() - 1
	while idx >= 0:
		var pc: Dictionary = _pike_cars[idx]
		var pp: Vector2 = pc.get("pos", Vector2.ZERO)
		pp.x += float(pc.get("vel_x", 380.0)) * delta
		if pp.x < -140.0 or pp.x > WORLD_W + 140.0:
			_pike_cars.remove_at(idx)
		else:
			pc["pos"] = pp
			_pike_cars[idx] = pc
		idx -= 1


func _update_particles_and_popups(delta: float) -> void:
	var bi: int = _breath_puffs.size() - 1
	while bi >= 0:
		var bp: Dictionary = _breath_puffs[bi]
		var life: float = float(bp.get("life", 0.0)) - delta
		if life <= 0.0:
			_breath_puffs.remove_at(bi)
		else:
			bp["life"] = life
			bp["pos"] = (bp.get("pos", Vector2.ZERO) as Vector2) + (bp.get("vel", Vector2.ZERO) as Vector2) * delta
			_breath_puffs[bi] = bp
		bi -= 1

	var si: int = _sparks.size() - 1
	while si >= 0:
		var sp: Dictionary = _sparks[si]
		var slife: float = float(sp.get("life", 0.0)) - delta
		if slife <= 0.0:
			_sparks.remove_at(si)
		else:
			sp["life"] = slife
			sp["pos"] = (sp.get("pos", Vector2.ZERO) as Vector2) + (sp.get("vel", Vector2.ZERO) as Vector2) * delta
			_sparks[si] = sp
		si -= 1

	var pi: int = _popups.size() - 1
	while pi >= 0:
		var pop: Dictionary = _popups[pi]
		var plife: float = float(pop.get("life", 0.0)) - delta
		if plife <= 0.0:
			_popups.remove_at(pi)
		else:
			pop["life"] = plife
			pop["pos"] = (pop.get("pos", Vector2.ZERO) as Vector2) + Vector2(0.0, -22.0 * delta)
			_popups[pi] = pop
		pi -= 1


func _update_camera_and_lights(delta: float) -> void:
	var lead_offset: Vector2 = _forward_vec(_heading_angle) * (36.0 if (_primary_count + _secondary_count) > 0 else 14.0)
	var desired_cam: Vector2 = _player_pos + lead_offset
	desired_cam.x = clampf(desired_cam.x, VIEW_WIDTH * 0.5, WORLD_W - VIEW_WIDTH * 0.5)
	desired_cam.y = clampf(desired_cam.y, VIEW_HEIGHT * 0.5, WORLD_H - VIEW_HEIGHT * 0.5)
	_cam_pos = _cam_pos.lerp(desired_cam, clampf(delta * 7.5, 0.0, 1.0))

	var shake_ofs: Vector2 = Vector2.ZERO
	if _cam_shake > 0.05:
		shake_ofs = Vector2(_rng.randf_range(-_cam_shake, _cam_shake), _rng.randf_range(-_cam_shake, _cam_shake))
	_camera.position = _cam_pos + shake_ofs

	if _player_point_light != null:
		_player_point_light.position = _player_pos
	if _player_glow_sprite != null:
		_player_glow_sprite.position = _player_pos


# ==============================================================================
# CUSTOM WORLD RENDERING: STORE #0412 LOT GEOGRAPHY, PROPS, TRAINS & CANOPIES
# ==============================================================================

func _draw_lot_ground() -> void:
	var font: Font = ThemeDB.fallback_font

	# 1. Base dark sloped asphalt
	_ground_drawer.draw_rect(Rect2(0.0, 0.0, WORLD_W, WORLD_H), Color("#232730"), true)

	# Subtle asphalt aggregate bands + painted hill drainage arrows along _slope_dir
	for row_y in [420.0, 680.0, 960.0, 1245.0]:
		for col_x in [150.0, 455.0, 990.0, 1500.0, 1765.0]:
			var apt: Vector2 = Vector2(col_x, row_y)
			var tip: Vector2 = apt + _slope_dir * 26.0
			var perp: Vector2 = Vector2(-_slope_dir.y, _slope_dir.x)
			_ground_drawer.draw_line(apt - _slope_dir * 16.0, tip, Color(0.55, 0.60, 0.68, 0.16), 2.0)
			_ground_drawer.draw_line(tip, tip - _slope_dir * 9.0 + perp * 6.0, Color(0.55, 0.60, 0.68, 0.16), 2.0)
			_ground_drawer.draw_line(tip, tip - _slope_dir * 9.0 - perp * 6.0, Color(0.55, 0.60, 0.68, 0.16), 2.0)

	# 2. Left Stone Retaining Wall (x = 0..70) & Right Old Fence/Wall (x = 1840..1920)
	_ground_drawer.draw_rect(Rect2(0.0, 0.0, 70.0, 1340.0), Color("#4A4E58"), true)
	for sy in range(0, 1340, 28):
		_ground_drawer.draw_line(Vector2(0.0, float(sy)), Vector2(70.0, float(sy)), Color("#2F333B"), 2.0)
	_ground_drawer.draw_line(Vector2(70.0, 0.0), Vector2(70.0, 1340.0), Color("#8D94A2"), 4.0)

	_ground_drawer.draw_rect(Rect2(1840.0, 0.0, 80.0, 1340.0), Color("#38312B"), true)
	for fy in range(160, 1340, 36):
		_ground_drawer.draw_rect(Rect2(1838.0, float(fy), 10.0, 10.0), Color("#594A3E"), true)
	_ground_drawer.draw_line(Vector2(1840.0, 160.0), Vector2(1840.0, 1340.0), Color("#6E5D4F"), 4.0)

	# 3. Bottom Grassy Highway Berm (y = 1325..1385, x = 305..1845) + 4-Lane Oak Ridge Pike (y = 1385..1440)
	_ground_drawer.draw_rect(Rect2(0.0, 1325.0, 115.0, 60.0), Color("#2D3B28"), true)
	_ground_drawer.draw_rect(Rect2(305.0, 1325.0, 1615.0, 60.0), Color("#2F4229"), true)
	_ground_drawer.draw_line(Vector2(305.0, 1325.0), Vector2(1840.0, 1325.0), Color("#9AA1AE"), 4.0)
	# Entrance/Exit throat apron at x = 115..305
	_ground_drawer.draw_line(Vector2(210.0, 1315.0), Vector2(210.0, 1385.0), Color("#D69E2E"), 2.0)

	# 4-Lane Oak Ridge Pike highway
	_ground_drawer.draw_rect(Rect2(0.0, 1385.0, WORLD_W, 55.0), Color("#161920"), true)
	_ground_drawer.draw_line(Vector2(0.0, 1412.0), Vector2(WORLD_W, 1412.0), Color("#D69E2E"), 2.0)
	_ground_drawer.draw_line(Vector2(0.0, 1415.0), Vector2(WORLD_W, 1415.0), Color("#D69E2E"), 2.0)
	for hx in range(0, int(WORLD_W), 64):
		_ground_drawer.draw_line(Vector2(float(hx), 1399.0), Vector2(float(hx + 28), 1399.0), Color(0.8, 0.84, 0.9, 0.35), 1.5)
		_ground_drawer.draw_line(Vector2(float(hx), 1427.0), Vector2(float(hx + 28), 1427.0), Color(0.8, 0.84, 0.9, 0.35), 1.5)
	if font != null:
		_ground_drawer.draw_string(font, Vector2(540.0, 1376.0), "OAK RIDGE PIKE  (4-LANE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.82, 0.72, 0.55))

	# Glowing Yellow BETTER BUY Pylon Sign at (1690, 1345)
	_ground_drawer.draw_rect(Rect2(1684.0, 1340.0, 12.0, 26.0), Color("#374151"), true)
	_ground_drawer.draw_rect(Rect2(1636.0, 1308.0, 108.0, 34.0), Color("#1E4C8A"), true)
	_ground_drawer.draw_rect(Rect2(1642.0, 1312.0, 96.0, 26.0), Color("#F7D02C"), true)
	if font != null:
		_ground_drawer.draw_string(font, Vector2(1647.0, 1330.0), "BETTER BUY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#0B0E14"))

	# 4. Raised Concrete Sidewalk (y = 165..215) + THE 6-INCH CURB + SINGLE FLUSH CROSSWALK RAMP (x = 510..650)
	_ground_drawer.draw_rect(Rect2(70.0, 165.0, 1770.0, 50.0), Color("#8B929E"), true)
	for jx in range(80, 1840, 60):
		_ground_drawer.draw_line(Vector2(float(jx), 165.0), Vector2(float(jx), 215.0), Color("#6C7380"), 1.5)

	# 6-Inch Raised Curb Lip & Drop Shadow EVERYWHERE except x = 510..650!
	_ground_drawer.draw_rect(Rect2(70.0, 215.0, 440.0, 7.0), Color("#111318"), true)
	_ground_drawer.draw_line(Vector2(70.0, 214.0), Vector2(510.0, 214.0), Color("#CBD5E1"), 3.0)
	_ground_drawer.draw_rect(Rect2(650.0, 215.0, 1190.0, 7.0), Color("#111318"), true)
	_ground_drawer.draw_line(Vector2(650.0, 214.0), Vector2(1840.0, 214.0), Color("#CBD5E1"), 3.0)

	# Single White Diagonal-Striped FLUSH ADA CROSSWALK RAMP (x = 510..650, y = 165..252)
	_ground_drawer.draw_rect(Rect2(510.0, 198.0, 140.0, 56.0), Color("#383E4B"), true)
	_ground_drawer.draw_rect(Rect2(522.0, 200.0, 116.0, 12.0), Color("#ECC94B"), true) # Tactile ADA dome pad
	for rx in range(516, 646, 18):
		_ground_drawer.draw_line(Vector2(float(rx), 215.0), Vector2(float(rx - 8), 252.0), Color("#F1F5F9"), 5.0)
	if font != null:
		_ground_drawer.draw_string(font, Vector2(526.0, 194.0), "FLUSH RAMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#1E293B"))

	# 5. Top Storefront Architecture: Left Curved STORE PICKUP + Warm Glass VESTIBULE + Right Striped Cinderblock Wall
	# Left curved Store Pickup overhang (x = 70..380, y = 0..165)
	_ground_drawer.draw_rect(Rect2(70.0, 0.0, 310.0, 165.0), Color("#1E3A6D"), true)
	_ground_drawer.draw_rect(Rect2(84.0, 118.0, 282.0, 47.0), Color("#254E93"), true)
	_ground_drawer.draw_circle(Vector2(104.0, 145.0), 28.0, Color("#2B5AA8"))
	_ground_drawer.draw_rect(Rect2(130.0, 128.0, 196.0, 26.0), Color("#121926"), true)
	if font != null:
		_ground_drawer.draw_string(font, Vector2(148.0, 146.0), "STORE PICKUP", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#F7D02C"))

	# Glowing Glass CART RETURN VESTIBULE (x = 380..780, y = 24..165) + 5 Color-Coded Return Lanes!
	_ground_drawer.draw_rect(Rect2(380.0, 0.0, 400.0, 24.0), Color("#1B2434"), true)
	_ground_drawer.draw_rect(Rect2(380.0, 24.0, 400.0, 141.0), Color("#463E33"), true) # Warm lit vestibule tile
	_ground_drawer.draw_rect(Rect2(485.0, 126.0, 190.0, 38.0), Color("#262930"), true) # Entrance walk-off mat

	# Draw the 5 color-coded cart return lanes & visibly nested banked carts inside!
	for cid in CART_ORDER:
		var cdef: Dictionary = _cart_defs.get(cid, {})
		var lx: float = float(cdef.get("lane_x", 580.0))
		var lcol: Color = Color(str(cdef.get("color", "#2B72D6")))
		_ground_drawer.draw_rect(Rect2(lx - 28.0, 30.0, 56.0, 88.0), Color(lcol.r, lcol.g, lcol.b, 0.20), true)
		_ground_drawer.draw_rect(Rect2(lx - 28.0, 30.0, 56.0, 88.0), Color(lcol.r, lcol.g, lcol.b, 0.70), false, 2.0)
		if font != null:
			_ground_drawer.draw_string(font, Vector2(lx - 25.0, 20.0), str(cdef.get("short", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lcol.lightened(0.25))
		var banked_n: int = int(_vestibule_counts.get(cid, 0))
		var ctex: Texture2D = _get_cart_tex(cid)
		for k in range(banked_n):
			var cy: float = 44.0 + float(k) * 11.5
			_ground_drawer.draw_texture_rect(ctex, Rect2(lx - 15.0, cy - 18.0, 30.0, 40.0), false)

	# Vestibule glass frame & automatic sliding doors (x = 495..665)
	_ground_drawer.draw_rect(Rect2(380.0, 158.0, 115.0, 8.0), Color("#7DD3FC"), true)
	_ground_drawer.draw_rect(Rect2(665.0, 158.0, 115.0, 8.0), Color("#7DD3FC"), true)
	var slide_px: float = _door_open_ratio * 76.0
	_ground_drawer.draw_rect(Rect2(495.0 - slide_px, 159.0, 85.0, 6.0), Color(0.75, 0.92, 1.0, 0.82), true)
	_ground_drawer.draw_rect(Rect2(580.0 + slide_px, 159.0, 85.0, 6.0), Color(0.75, 0.92, 1.0, 0.82), true)
	if font != null:
		_ground_drawer.draw_string(font, Vector2(522.0, 146.0), "CART RETURN BAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#FDE68A"))

	# Right Side (x = 780..1840, y = 0..165): Authentic Grey-and-White Horizontal-Striped Cinderblock Store Wall!
	_ground_drawer.draw_rect(Rect2(780.0, 0.0, 1060.0, 40.0), Color("#2D323B"), true)
	for band in range(8):
		var by: float = 40.0 + float(band) * 15.6
		var stripe_col: Color = Color("#BCC3CE") if (band % 2 == 0) else Color("#5E6572")
		_ground_drawer.draw_rect(Rect2(780.0, by, 980.0, 15.6), stripe_col, true)
	_ground_drawer.draw_rect(Rect2(1760.0, 40.0, 80.0, 125.0), Color("#3F4550"), true)
	_ground_drawer.draw_line(Vector2(780.0, 165.0), Vector2(1840.0, 165.0), Color("#2A2F38"), 4.0)

	# 6. Yellow FIRE LANE (y = 225..310)
	_ground_drawer.draw_line(Vector2(110.0, 228.0), Vector2(1750.0, 228.0), Color("#ECC94B"), 3.0)
	_ground_drawer.draw_line(Vector2(110.0, 306.0), Vector2(1750.0, 306.0), Color("#ECC94B"), 3.0)
	for fx in range(130, 1730, 48):
		if fx < 500 or fx > 660:
			_ground_drawer.draw_line(Vector2(float(fx), 228.0), Vector2(float(fx + 22), 306.0), Color(0.93, 0.79, 0.29, 0.24), 2.0)
	if font != null:
		for st_x in [270.0, 830.0, 1310.0]:
			_ground_drawer.draw_string(font, Vector2(st_x, 274.0), "FIRE LANE — NO PARKING", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.80, 0.28, 0.72))

	# 7. 3 Double-Sided Perpendicular Parking Aisles (y = 393..1065)
	var stall_banks: Array[Array] = [
		[225.0, 345.0], [565.0, 685.0],
		[765.0, 885.0], [1095.0, 1215.0],
		[1295.0, 1415.0], [1585.0, 1705.0]
	]
	var stripe_paint: Color = Color(0.84, 0.88, 0.94, 0.52)
	for bank_idx in range(stall_banks.size()):
		var bpair: Array = stall_banks[bank_idx]
		var sx0: float = float(bpair[0])
		var sx1: float = float(bpair[1])
		for row_i in range(9):
			var sy_line: float = 393.0 + float(row_i) * 84.0
			_ground_drawer.draw_line(Vector2(sx0, sy_line), Vector2(sx1, sy_line), stripe_paint, 2.0)
		var spine_x: float = sx0 if (bank_idx % 2 == 0) else sx1
		_ground_drawer.draw_line(Vector2(spine_x, 393.0), Vector2(spine_x, 1065.0), stripe_paint, 2.5)

	# 8. Curbed Mulch / Grass Islands
	for isl in _islands:
		var r_arr: Array = isl.get("rect", [0.0, 0.0, 10.0, 10.0])
		var ir: Rect2 = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		_ground_drawer.draw_rect(ir.grow(3.0), Color("#9AA2B1"), true) # Concrete island curb
		_ground_drawer.draw_rect(ir, Color("#3B2D23"), true) # Dark autumn mulch
		_ground_drawer.draw_rect(ir.grow(-9.0), Color("#2D3F28"), true) # Inner turf

	# 9. Drifting Autumn Leaves
	for lf in _leaves:
		var lp: Vector2 = lf.get("pos", Vector2.ZERO)
		var lcol: Color = lf.get("col", Color("#D97706"))
		_ground_drawer.draw_rect(Rect2(lp.x - 3.0, lp.y - 2.0, 6.0, 4.0), lcol, true)
		if _wind_gust_active:
			_ground_drawer.draw_line(lp, lp - _slope_dir * 16.0, Color(0.8, 0.88, 1.0, 0.18), 1.0)


func _draw_lot_entities() -> void:
	var font: Font = ThemeDB.fallback_font

	# 1. Bollards, Orange Delineator Posts, & Blue Curbside 1-4 Cones
	var bol_tex: Texture2D = _get_prop_tex("res://assets/carts/prop_bollard.png")
	for bp in _bollards:
		_entity_drawer.draw_circle(bp + Vector2(2.0, 5.0), 8.0, Color(0, 0, 0, 0.42))
		if bol_tex != null:
			_entity_drawer.draw_texture(bol_tex, bp - Vector2(9.0, 20.0))
		else:
			_entity_drawer.draw_rect(Rect2(bp.x - 6.0, bp.y - 18.0, 12.0, 22.0), Color("#D6CBB5"), true)

	var del_tex: Texture2D = _get_prop_tex("res://assets/carts/prop_orange_delineator.png")
	for dp in _delineators:
		_entity_drawer.draw_circle(dp + Vector2(1.0, 4.0), 7.0, Color(0, 0, 0, 0.40))
		if del_tex != null:
			_entity_drawer.draw_texture(del_tex, dp - Vector2(10.0, 22.0))
		else:
			_entity_drawer.draw_circle(dp, 7.0, Color("#111827"))
			_entity_drawer.draw_rect(Rect2(dp.x - 3.0, dp.y - 20.0, 6.0, 22.0), Color("#EA580C"), true)
			_entity_drawer.draw_rect(Rect2(dp.x - 3.0, dp.y - 15.0, 6.0, 4.0), Color("#F8FAFC"), true)

	var cone_tex: Texture2D = _get_prop_tex("res://assets/carts/prop_curbside_cone_blue.png")
	for cn in _curbside_cones:
		var cp: Vector2 = Vector2(float(cn.get("x", 200.0)), float(cn.get("y", 316.0)))
		var cnum: int = int(cn.get("num", 1))
		if cone_tex != null:
			_entity_drawer.draw_texture(cone_tex, cp - Vector2(12.0, 20.0))
		else:
			_entity_drawer.draw_rect(Rect2(cp.x - 9.0, cp.y - 16.0, 18.0, 20.0), Color("#2563EB"), true)
		if font != null:
			_entity_drawer.draw_string(font, cp + Vector2(-4.0, 14.0), "#%d" % cnum, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#93C5FD"))

	# 2. Oak Ridge Pike Ambient Streaking Cars (bottom 4-lane highway)
	for pc in _pike_cars:
		var pp: Vector2 = pc.get("pos", Vector2.ZERO)
		var vx: float = float(pc.get("vel_x", 360.0))
		var pcol: Color = pc.get("col", Color("#475569"))
		_entity_drawer.draw_rect(Rect2(pp.x - 22.0, pp.y - 7.0, 44.0, 14.0), pcol, true)
		var front_x: float = pp.x + (22.0 if vx > 0.0 else -26.0)
		var rear_x: float = pp.x + (-26.0 if vx > 0.0 else 22.0)
		_entity_drawer.draw_rect(Rect2(front_x, pp.y - 5.0, 4.0, 10.0), Color("#FEF08A"), true)
		_entity_drawer.draw_rect(Rect2(rear_x, pp.y - 5.0, 4.0, 10.0), Color("#EF4444"), true)

	# 3. Parked & Departing Lot Cars + Wireless-Mouse SUV
	for car in _lot_cars:
		if str(car.get("state", "")) == "GONE":
			continue
		_draw_rotated_car(
			car.get("pos", Vector2.ZERO),
			float(car.get("rot", 0.0)),
			str(car.get("sprite", "res://assets/carts/car_sedan_silver.png")),
			float(car.get("alarm_timer", 0.0)) > 0.0
		)

	if _mouse_state in ["ARRIVING_UP", "ARRIVING_CUT", "SHOPPER_IN", "PARKED", "SHOPPER_OUT", "LEAVING"]:
		_draw_rotated_car(_mouse_suv_pos, _mouse_suv_rot, "res://assets/carts/car_suv_dark.png", true)

	# Wireless-Mouse tiny sprinting shopper
	if _mouse_shopper_visible:
		_entity_drawer.draw_circle(_mouse_shopper_pos + Vector2(0.0, 8.0), 8.0, Color(0, 0, 0, 0.45))
		_entity_drawer.draw_rect(Rect2(_mouse_shopper_pos.x - 8.0, _mouse_shopper_pos.y - 18.0, 16.0, 24.0), Color("#DC2626"), true)
		_entity_drawer.draw_circle(_mouse_shopper_pos + Vector2(0.0, -22.0), 7.0, Color("#FBD38D"))

	# 4. Loose Carts & Multi-Cart Loose Stacks in the Lot
	for lc in _loose_carts:
		var lpos: Vector2 = lc.get("pos", Vector2.ZERO)
		var lrot: float = float(lc.get("rot", 0.0))
		var ltype: String = str(lc.get("type", "blue_modern"))
		var lcnt: int = int(lc.get("count", 1))
		var bogged: bool = bool(lc.get("is_bogged", false))
		var wedged: bool = bool(lc.get("is_wedged", false))
		var grace: float = float(lc.get("creep_grace", 1.2))
		var wobble_ang: float = 0.0
		if (not bogged) and (not wedged) and grace > 0.0:
			wobble_ang = sin(_night_elapsed * 22.0) * 0.08
		var lfwd: Vector2 = _forward_vec(lrot + wobble_ang)
		var ctex: Texture2D = _get_cart_tex(ltype)
		for k in range(lcnt):
			var seg_p: Vector2 = lpos + lfwd * (15.0 * float(k))
			_draw_rotated_sprite(_entity_drawer, ctex, seg_p, lrot + wobble_ang + (0.14 if bogged else 0.0), Vector2(1.0, 1.0))

	# 5. Held Primary ([E]) & Secondary ([Q] Dual-Wield) Articulated Cart Trains + Player!
	var fwd: Vector2 = _forward_vec(_heading_angle)
	var left_v: Vector2 = -_right_vec(_heading_angle)
	var right_v: Vector2 = _right_vec(_heading_angle)
	var hand_anchor: Vector2 = _player_pos + Vector2(0.0, -20.0)
	var draw_player_before_carts: bool = (fwd.y > 0.15)

	if draw_player_before_carts:
		_draw_player_character()

	if _primary_count > 0:
		var ptex: Texture2D = _get_cart_tex(_primary_type)
		var p_base: Vector2 = hand_anchor + fwd * 32.0 + (right_v * 10.0 if _secondary_count > 0 else Vector2.ZERO)
		for k in range(_primary_count - 1, -1, -1):
			var seg_ang: float = _primary_seg_angles[k] if k < _primary_seg_angles.size() else _heading_angle
			if _primary_type == "full_10yr" and _player_vel.length() > 15.0:
				seg_ang += sin(_wobble_phase + float(k)) * 0.06
			var seg_pos: Vector2 = p_base + _forward_vec(seg_ang) * (15.0 * float(k))
			_draw_rotated_sprite(_entity_drawer, ptex, seg_pos, seg_ang, Vector2(1.0, 1.0))

	if _secondary_count > 0:
		var stex: Texture2D = _get_cart_tex(_secondary_type)
		var s_base: Vector2 = hand_anchor + left_v * 34.0 + fwd * 20.0
		for k in range(_secondary_count - 1, -1, -1):
			var s_ang: float = _secondary_seg_angle
			var s_pos: Vector2 = s_base + _forward_vec(s_ang) * (15.0 * float(k))
			_draw_rotated_sprite(_entity_drawer, stex, s_pos, s_ang, Vector2(1.0, 1.0))

	if not draw_player_before_carts:
		_draw_player_character()

	_entity_drawer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_player_character() -> void:
	_entity_drawer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_entity_drawer.draw_circle(_player_pos + Vector2(0.0, 3.0), 14.0, Color(0, 0, 0, 0.48))
	var frame_suffix: String = "walk" if (_player_vel.length() > 10.0 and int(_walk_anim_t) % 2 == 0) else "idle"
	var p_spr: Texture2D = _player_textures.get(_facing_cardinal + "_" + frame_suffix, null) as Texture2D
	var shiver_x: float = sin(_night_elapsed * 42.0) * 2.5 if _numb_shiver_timer > 0.0 else 0.0
	if p_spr != null:
		_entity_drawer.draw_texture_rect(p_spr, Rect2(_player_pos.x - 19.0 + shiver_x, _player_pos.y - 60.0, 38.0, 66.0), false)
	else:
		_entity_drawer.draw_rect(Rect2(_player_pos.x - 12.0 + shiver_x, _player_pos.y - 44.0, 24.0, 44.0), Color("#1E4C8A"), true)


func _draw_lot_canopies() -> void:
	# Autumn Tree Canopies & 3 Tall Light Pole Heads (drawn above cars & carts!)
	var tree_tex: Texture2D = _get_prop_tex("res://assets/carts/prop_autumn_tree.png")
	for isl in _islands:
		var t_arr: Array = isl.get("trees", [])
		for tp_raw in t_arr:
			if tp_raw is Array and (tp_raw as Array).size() >= 2:
				var ta: Array = tp_raw as Array
				var tp: Vector2 = Vector2(float(ta[0]), float(ta[1]))
				if tree_tex != null:
					_canopy_drawer.draw_texture(tree_tex, tp - Vector2(42.0, 42.0))
				else:
					_canopy_drawer.draw_circle(tp, 30.0, Color("#9A3412"))
					_canopy_drawer.draw_circle(tp + Vector2(-6.0, -5.0), 22.0, Color("#D97706"))

	var pole_tex: Texture2D = _get_prop_tex("res://assets/carts/prop_light_pole.png")
	for lp in _light_poles:
		var pp: Vector2 = Vector2(float(lp.get("x", 500.0)), float(lp.get("y", 550.0)))
		if pole_tex != null:
			_canopy_drawer.draw_texture(pole_tex, pp - Vector2(18.0, 18.0))
		else:
			_canopy_drawer.draw_circle(pp, 9.0, Color("#475569"))
			_canopy_drawer.draw_circle(pp, 4.0, Color("#FDE68A"))

	# Cold White Breath Puffs & Metallic Nesting Sparks
	for bp in _breath_puffs:
		var bpos: Vector2 = bp.get("pos", Vector2.ZERO)
		var blife: float = float(bp.get("life", 0.5))
		var bmax: float = maxf(0.1, float(bp.get("max_life", 1.15)))
		var alpha: float = clampf(blife / bmax, 0.0, 1.0) * 0.65
		var brad: float = lerpf(8.5, 3.0, clampf(blife / bmax, 0.0, 1.0))
		_canopy_drawer.draw_circle(bpos, brad, Color(0.92, 0.96, 1.0, alpha))

	for sp in _sparks:
		var spos: Vector2 = sp.get("pos", Vector2.ZERO)
		var slife: float = float(sp.get("life", 0.2))
		_canopy_drawer.draw_rect(Rect2(spos.x - 2.0, spos.y - 2.0, 4.0, 4.0), Color(1.0, 0.90, 0.45, clampf(slife * 3.0, 0.0, 1.0)), true)


func _draw_additive_dynamic_lights() -> void:
	# Moving Car Headlight Cones, Red Brake Glows, & Amber Flashing Hazard Lights (BLEND_MODE_ADD!)
	var blink_on: bool = (int(_night_elapsed * 4.4) % 2 == 0)

	for car in _lot_cars:
		var st: String = str(car.get("state", "PARKED"))
		if st == "GONE":
			continue
		var lights_on: bool = bool(car.get("lights_on", false))
		var alarm_on: bool = (float(car.get("alarm_timer", 0.0)) > 0.0)
		if not lights_on and not alarm_on:
			continue
		var cpos: Vector2 = car.get("pos", Vector2.ZERO)
		var crot: float = float(car.get("rot", 0.0))
		if lights_on or (alarm_on and blink_on):
			_draw_car_light_beams(cpos, crot, st == "WARMUP" or st == "BACKING", alarm_on and blink_on)

	# Wireless-Mouse SUV headlights + blinking amber hazards!
	if _mouse_state in ["ARRIVING_UP", "ARRIVING_CUT", "SHOPPER_IN", "PARKED", "SHOPPER_OUT", "LEAVING"]:
		var show_haz: bool = blink_on and (_mouse_state in ["SHOPPER_IN", "PARKED", "SHOPPER_OUT"])
		_draw_car_light_beams(_mouse_suv_pos, _mouse_suv_rot, _mouse_state == "PARKED", show_haz)

	# Pike Traffic Headlight & Taillight Blooms
	for pc in _pike_cars:
		var pp: Vector2 = pc.get("pos", Vector2.ZERO)
		var vx: float = float(pc.get("vel_x", 360.0))
		var dir_s: float = 1.0 if vx > 0.0 else -1.0
		_additive_root.draw_circle(pp + Vector2(dir_s * 34.0, 0.0), 18.0, Color(1.0, 0.95, 0.78, 0.22))
		_additive_root.draw_circle(pp - Vector2(dir_s * 24.0, 0.0), 11.0, Color(1.0, 0.20, 0.20, 0.24))

	_additive_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_car_light_beams(cpos: Vector2, crot: float, brake_bright: bool, hazard_flash: bool) -> void:
	var cfwd: Vector2 = _forward_vec(crot)
	var cright: Vector2 = _right_vec(crot)
	# Headlight cone fan pointing UP (-Y) in local space -> place ahead of nose!
	var cone_center: Vector2 = cpos + cfwd * 165.0
	_additive_root.draw_set_transform(cone_center, crot, Vector2(0.88, 0.92))
	_additive_root.draw_texture(_tex_headlight_cone, -_tex_headlight_cone.get_size() * 0.5, Color(1.0, 0.95, 0.80, 0.34))
	_additive_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Red rear brake lights
	var tail_pt: Vector2 = cpos - cfwd * 56.0
	var b_alpha: float = 0.42 if brake_bright else 0.22
	_additive_root.draw_circle(tail_pt + cright * 18.0, 14.0, Color(1.0, 0.16, 0.16, b_alpha))
	_additive_root.draw_circle(tail_pt - cright * 18.0, 14.0, Color(1.0, 0.16, 0.16, b_alpha))

	# Amber 4-corner hazard lights
	if hazard_flash:
		var nose_pt: Vector2 = cpos + cfwd * 54.0
		for hp in [nose_pt + cright * 24.0, nose_pt - cright * 24.0, tail_pt + cright * 24.0, tail_pt - cright * 24.0]:
			_additive_root.draw_circle(hp, 16.0, Color(1.0, 0.68, 0.10, 0.55))


func _draw_rotated_car(cpos: Vector2, crot: float, sprite_path: String, hazard_border: bool) -> void:
	var tex: Texture2D = _get_car_tex(sprite_path)
	var tsize: Vector2 = tex.get_size()
	_entity_drawer.draw_set_transform(cpos + Vector2(4.0, 6.0), crot, Vector2.ONE)
	_entity_drawer.draw_rect(Rect2(-tsize.x * 0.46, -tsize.y * 0.46, tsize.x * 0.92, tsize.y * 0.92), Color(0, 0, 0, 0.48), true)
	_entity_drawer.draw_set_transform(cpos, crot, Vector2.ONE)
	_entity_drawer.draw_texture(tex, -tsize * 0.5)
	if hazard_border and (int(_night_elapsed * 4.4) % 2 == 0):
		_entity_drawer.draw_rect(Rect2(-28.0, -58.0, 56.0, 6.0), Color("#F59E0B"), true)
		_entity_drawer.draw_rect(Rect2(-28.0, 52.0, 56.0, 6.0), Color("#F59E0B"), true)
	_entity_drawer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rotated_sprite(canvas: Node2D, tex: Texture2D, center: Vector2, rot: float, sc: Vector2) -> void:
	if tex == null:
		return
	var sz: Vector2 = tex.get_size()
	canvas.draw_set_transform(center + Vector2(2.0, 4.0), rot, sc)
	canvas.draw_rect(Rect2(-sz.x * 0.36, -sz.y * 0.38, sz.x * 0.72, sz.y * 0.76), Color(0, 0, 0, 0.36), true)
	canvas.draw_set_transform(center, rot, sc)
	canvas.draw_texture(tex, -sz * 0.5)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ==============================================================================
# CRISP SCREEN-SPACE OVERLAYS: FROST VIGNETTE, SPEECH BUBBLES & STRAGGLER RADAR
# ==============================================================================

func _draw_hud_overlays() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	# 1. Icy Blue Frost Vignette when Hand Warmth < 30%
	if _hand_warmth < 30.0:
		var frost_t: float = clampf((30.0 - _hand_warmth) / 30.0, 0.0, 1.0)
		var f_col: Color = Color(0.45, 0.80, 1.0, 0.36 * frost_t)
		var rim: float = lerpf(10.0, 44.0, frost_t)
		_hud_overlay_drawer.draw_rect(Rect2(0.0, 0.0, VIEW_WIDTH, rim), f_col, true)
		_hud_overlay_drawer.draw_rect(Rect2(0.0, VIEW_HEIGHT - rim, VIEW_WIDTH, rim), f_col, true)
		_hud_overlay_drawer.draw_rect(Rect2(0.0, 0.0, rim, VIEW_HEIGHT), f_col, true)
		_hud_overlay_drawer.draw_rect(Rect2(VIEW_WIDTH - rim, 0.0, rim, VIEW_HEIGHT), f_col, true)

	# 2. World-anchored context tags (Bogged, Rolling, SUV Countdown, Wireless-Mouse Shout)
	for lc in _loose_carts:
		var lpos: Vector2 = lc.get("pos", Vector2.ZERO)
		var sp: Vector2 = _world_to_screen(lpos)
		if sp.x < -40.0 or sp.x > VIEW_WIDTH + 40.0 or sp.y < -40.0 or sp.y > VIEW_HEIGHT - 84.0:
			continue
		var bogged: bool = bool(lc.get("is_bogged", false))
		var wedged: bool = bool(lc.get("is_wedged", false))
		var lvel: Vector2 = lc.get("vel", Vector2.ZERO)
		if bogged and _player_pos.distance_to(lpos) < 220.0:
			_hud_overlay_drawer.draw_string(font, sp + Vector2(-46.0, -28.0), "[BOGGED — PULL [E]]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FBD38D"))
		elif (not wedged) and lvel.length() > 12.0:
			_hud_overlay_drawer.draw_string(font, sp + Vector2(-38.0, -28.0), "! RUNAWAY !", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.COL_RED)
		elif _player_pos.distance_to(lpos) < 84.0:
			var cdef: Dictionary = _cart_defs.get(str(lc.get("type", "")), {})
			var tag: String = "[E] %s x%d" % [str(cdef.get("short", "Cart")), int(lc.get("count", 1))]
			if _primary_count > 0 and _secondary_count == 0 and str(lc.get("type", "")) != _primary_type:
				tag = "[Q] Dual-Wield %s" % str(cdef.get("short", "Cart"))
			_hud_overlay_drawer.draw_string(font, sp + Vector2(-48.0, -28.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.COL_YELLOW)

	# Wireless-Mouse SUV Ramp Blockade Countdown & Sprinter Shout Bubble
	if _mouse_state == "PARKED":
		var suv_sp: Vector2 = _world_to_screen(_mouse_suv_pos)
		if suv_sp.y > 20.0 and suv_sp.y < VIEW_HEIGHT - 90.0:
			var box_r: Rect2 = Rect2(suv_sp.x - 108.0, suv_sp.y - 54.0, 216.0, 24.0)
			_hud_overlay_drawer.draw_rect(box_r, Color(0.22, 0.08, 0.08, 0.92), true)
			_hud_overlay_drawer.draw_rect(box_r, UiTheme.COL_YELLOW, false, 2.0)
			_hud_overlay_drawer.draw_string(
				font,
				suv_sp + Vector2(-98.0, -37.0),
				"RAMP BLOCKED (MOUSE GUY): %ds" % int(ceilf(_mouse_timer)),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
				UiTheme.COL_YELLOW
			)

	if _mouse_shopper_visible and not _mouse_bubble_text.is_empty():
		var msp: Vector2 = _world_to_screen(_mouse_shopper_pos)
		var bw: float = float(_mouse_bubble_text.length()) * 6.8 + 20.0
		var br: Rect2 = Rect2(clampf(msp.x - bw * 0.5, 10.0, VIEW_WIDTH - bw - 10.0), maxf(58.0, msp.y - 52.0), bw, 24.0)
		_hud_overlay_drawer.draw_rect(br, Color(0.10, 0.12, 0.18, 0.95), true)
		_hud_overlay_drawer.draw_rect(br, UiTheme.COL_YELLOW, false, 2.0)
		_hud_overlay_drawer.draw_string(font, br.position + Vector2(10.0, 17.0), _mouse_bubble_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.COL_YELLOW)

	# 3. Subtle Radar Edge Pointers ONLY when <= 3 loose straggler carts remain!
	var loose_remaining: int = 0
	for lc2 in _loose_carts:
		loose_remaining += int(lc2.get("count", 1))
	if loose_remaining > 0 and loose_remaining <= 3:
		for lc3 in _loose_carts:
			var cpos: Vector2 = lc3.get("pos", Vector2.ZERO)
			var csp: Vector2 = _world_to_screen(cpos)
			if csp.x >= 28.0 and csp.x <= VIEW_WIDTH - 28.0 and csp.y >= 68.0 and csp.y <= VIEW_HEIGHT - 96.0:
				continue
			var edge_pt: Vector2 = Vector2(
				clampf(csp.x, 42.0, VIEW_WIDTH - 128.0),
				clampf(csp.y, 76.0, VIEW_HEIGHT - 106.0)
			)
			var cdef3: Dictionary = _cart_defs.get(str(lc3.get("type", "")), {})
			var rcol: Color = Color(str(cdef3.get("color", "#F7D02C")))
			rcol.a = 0.65 + 0.30 * sin(_night_elapsed * 5.0)
			var pill_r: Rect2 = Rect2(edge_pt.x, edge_pt.y, 96.0, 22.0)
			_hud_overlay_drawer.draw_rect(pill_r, Color(0.06, 0.09, 0.15, 0.88), true)
			_hud_overlay_drawer.draw_rect(pill_r, rcol, false, 2.0)
			_hud_overlay_drawer.draw_string(
				font,
				edge_pt + Vector2(7.0, 15.0),
				"-> %s" % str(cdef3.get("short", "Cart")),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				11,
				rcol
			)

	# 4. Floating Feedback Popups (+1 NESTED, BANKED, etc.)
	for pop in _popups:
		var psp: Vector2 = _world_to_screen(pop.get("pos", Vector2.ZERO))
		var pcol: Color = pop.get("col", UiTheme.COL_YELLOW)
		pcol.a = clampf(float(pop.get("life", 1.0)) * 1.4, 0.0, 1.0)
		_hud_overlay_drawer.draw_string(font, psp + Vector2(-56.0, 0.0), str(pop.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, pcol)


func _refresh_lot_hud() -> void:
	if _lbl_vestibule_count == null:
		return
	var in_bay: int = ShiftState.carts_in_vestibule
	_lbl_vestibule_count.text = "VESTIBULE: %d / %d" % [in_bay, ShiftState.TOTAL_STORE_CARTS]
	_lbl_vestibule_count.add_theme_color_override(
		"font_color",
		UiTheme.COL_GREEN if in_bay >= ShiftState.TOTAL_STORE_CARTS else UiTheme.COL_YELLOW
	)

	for cid in CART_ORDER:
		if not _type_badges.has(cid):
			continue
		var b_entry: Dictionary = _type_badges[cid]
		var blbl: Label = b_entry["label"] as Label
		var bpan: PanelContainer = b_entry["panel"] as PanelContainer
		var bcol: Color = b_entry["color"] as Color
		var cdef: Dictionary = _cart_defs.get(cid, {})
		var cur_in: int = int(_vestibule_counts.get(cid, 0))
		var tot_in_fleet: int = int(cdef.get("fleet_total", 5))
		var done_type: bool = (cur_in >= tot_in_fleet)
		blbl.text = "%s %d/%d%s" % [str(cdef.get("short", cid)), cur_in, tot_in_fleet, " ✓" if done_type else ""]
		blbl.add_theme_color_override("font_color", UiTheme.COL_GREEN if done_type else UiTheme.COL_TEXT)
		UiTheme.style_panel(bpan, Color(0.08, 0.18, 0.12, 0.95) if done_type else Color(0.09, 0.12, 0.19, 0.95), UiTheme.COL_GREEN if done_type else bcol, 2, 4)

	_warmth_bar.value = _hand_warmth
	var in_vest: bool = _is_inside_vestibule(_player_pos)
	if in_vest:
		_lbl_warmth_state.text = "%d%%  •  WARMING IN VESTIBULE (+45%%/s)" % int(_hand_warmth)
		_lbl_warmth_state.add_theme_color_override("font_color", UiTheme.COL_GREEN)
	elif _hand_warmth < 30.0:
		_lbl_warmth_state.text = "%d%%  •  FREEZING NUMB! Warm Up [R] or Enter Bay!" % int(_hand_warmth)
		_lbl_warmth_state.add_theme_color_override("font_color", UiTheme.COL_RED)
	elif _primary_count > 0 and _secondary_count > 0:
		_lbl_warmth_state.text = "%d%%  •  Dual-Wielding Cold Steel (2.1x Drain)" % int(_hand_warmth)
		_lbl_warmth_state.add_theme_color_override("font_color", UiTheme.COL_YELLOW)
	else:
		_lbl_warmth_state.text = "%d%%  •  Cold Night Air" % int(_hand_warmth)
		_lbl_warmth_state.add_theme_color_override("font_color", UiTheme.COL_TEXT)

	if _primary_count > 0:
		var pd: Dictionary = _cart_defs.get(_primary_type, {})
		_btn_act_primary.text = "[E] Right: %s x%d (Drop)" % [str(pd.get("short", "Cart")), _primary_count]
	else:
		_btn_act_primary.text = "[E] Right: Empty (Grab)"

	if _secondary_count > 0:
		var sd: Dictionary = _cart_defs.get(_secondary_type, {})
		_btn_act_secondary.text = "[Q] Left: %s x%d (Drop)" % [str(sd.get("short", "Cart")), _secondary_count]
	else:
		_btn_act_secondary.text = "[Q] Left: Empty (Dual-Wield)"

	_btn_act_split.disabled = (_primary_count < 2 or _secondary_count > 0)
	_btn_act_warm.disabled = (_primary_count > 0 or _secondary_count > 0)

	if in_bay >= ShiftState.TOTAL_STORE_CARTS:
		_btn_lock_doors.text = "LOCK DOORS & CLOCK OUT [L] (25/25 ✓)"
	else:
		_btn_lock_doors.text = "LOCK DOORS [L] (%d/25)" % in_bay


# ==============================================================================
# GEOMETRY & VECTOR HELPERS
# ==============================================================================

func _forward_vec(ang: float) -> Vector2:
	return Vector2(sin(ang), -cos(ang))


func _right_vec(ang: float) -> Vector2:
	return Vector2(cos(ang), sin(ang))


func _get_car_aabb(pos: Vector2, rot: float) -> Rect2:
	# Car sprite is 64x120 when vertical (rot ~ 0 or PI) and 120x64 when horizontal (rot ~ +-PI/2)
	var horiz: bool = (absf(sin(rot)) > 0.707)
	var hw: float = 56.0 if horiz else 29.0
	var hh: float = 29.0 if horiz else 56.0
	return Rect2(pos.x - hw, pos.y - hh, hw * 2.0, hh * 2.0)


func _push_circle_from_point(pt: Vector2, center: Vector2, min_dist: float) -> Vector2:
	var diff: Vector2 = pt - center
	var d: float = diff.length()
	if d < min_dist:
		if d < 0.001:
			return center + Vector2(0.0, min_dist)
		return center + (diff / d) * min_dist
	return pt


func _push_point_from_rect(pt: Vector2, rect: Rect2, radius: float) -> Vector2:
	var expanded: Rect2 = rect.grow(radius)
	if not expanded.has_point(pt):
		return pt
	var dl: float = absf(pt.x - expanded.position.x)
	var dr: float = absf((expanded.position.x + expanded.size.x) - pt.x)
	var dt: float = absf(pt.y - expanded.position.y)
	var db: float = absf((expanded.position.y + expanded.size.y) - pt.y)
	var m: float = minf(minf(dl, dr), minf(dt, db))
	if is_equal_approx(m, dl):
		return Vector2(expanded.position.x, pt.y)
	if is_equal_approx(m, dr):
		return Vector2(expanded.position.x + expanded.size.x, pt.y)
	if is_equal_approx(m, dt):
		return Vector2(pt.x, expanded.position.y)
	return Vector2(pt.x, expanded.position.y + expanded.size.y)


func _clamp_world_point(pt: Vector2, pad: float) -> Vector2:
	var res: Vector2 = Vector2(
		clampf(pt.x, 76.0 + pad, 1834.0 - pad),
		clampf(pt.y, 44.0, 1326.0)
	)
	if res.y < 168.0 and (res.x < 394.0 or res.x > 766.0):
		res.y = 172.0
	for isl in _islands:
		var r_arr: Array = isl.get("rect", [0.0, 0.0, 10.0, 10.0])
		var ir: Rect2 = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		res = _push_point_from_rect(res, ir, pad)
	return res


func _check_point_near_curb_or_wall(pt: Vector2) -> bool:
	if pt.x <= 108.0 or pt.x >= 1802.0 or pt.y <= 238.0 or pt.y >= 1304.0:
		return true
	for bol in _bollards:
		if pt.distance_to(bol) <= 44.0:
			return true
	for isl in _islands:
		var r_arr: Array = isl.get("rect", [0.0, 0.0, 10.0, 10.0])
		var ir: Rect2 = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
		if ir.grow(28.0).has_point(pt):
			return true
	return false


func _is_path_blocked_by_player(probe: Vector2, radius: float) -> bool:
	if _player_pos.distance_to(probe) < radius:
		return true
	if _primary_count > 0:
		var nose: Vector2 = _player_pos + _forward_vec(_heading_angle) * (28.0 + 15.0 * float(_primary_count - 1))
		if nose.distance_to(probe) < radius:
			return true
	return false


func _spawn_sparks(world_pt: Vector2) -> void:
	for _i in range(9):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(35.0, 105.0)
		_sparks.append({
			"pos": world_pt,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": _rng.randf_range(0.22, 0.42)
		})


func _add_popup(world_pt: Vector2, text: String, col: Color) -> void:
	_popups.append({
		"pos": world_pt,
		"text": text,
		"col": col,
		"life": 1.65
	})


func _show_toast(msg: String, duration: float = 3.0) -> void:
	if _toast_label == null or _toast_panel == null:
		return
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = duration
