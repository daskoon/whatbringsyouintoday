class_name CustomerDNA
extends RefCounted

## Deterministic, Orthogonal Procedural Shopper Appearance Compositor (220x310 + 190x238 Portrait).
## Obeys PROJECT_BIBLE.md Section 3.1 & story/CUSTOMER_APPEARANCE_PIPELINE.md:
## - Visual identity traits (skin/base silhouette, hair/hat, outfit, eyewear/scarf) are rolled on an
##   independent seed stream with zero coupling to customer behavior, mood, or department.
## - Stores generated DNA on the customer instance Dictionary so Podium, DialogueBox, Fetch returns,
##   and multi-day Returning Regulars preserve exact visual continuity.

const MODULAR_DIR: String = "res://assets/podium/customers/modular/"
const CANVAS_W: int = 220
const CANVAS_H: int = 310
const PORTRAIT_CROP: Rect2i = Rect2i(63, 10, 95, 119)
const PORTRAIT_OUT_W: int = 190
const PORTRAIT_OUT_H: int = 238

const BASE_FILES: Array[String] = [
	"base_0.png",
	"base_1.png",
	"base_2.png",
	"base_3.png"
]

const BOTTOM_STEMS: Array[String] = [
	"bottom_0_jeans",
	"bottom_1_slacks",
	"bottom_2_chinos",
	"bottom_3_cargo"
]

const TOP_STEMS: Array[String] = [
	"top_0_flannel",
	"top_1_hoodie",
	"top_2_jacket",
	"top_3_cardigan"
]

const HAIR_FILES: Array[String] = [
	"hair_0_curls.png",
	"hair_1_waves.png",
	"hair_2_braids.png",
	"hair_3_buzz.png",
	"hair_4_parted.png"
]

const FLOOR_SPRITES: Array[String] = [
	"res://assets/sprites/customer_cap.png",
	"res://assets/sprites/customer_pink.png",
	"res://assets/sprites/customer_suit.png"
]

static var _layer_image_cache: Dictionary = {}
static var _podium_tex_cache: Dictionary = {}
static var _portrait_tex_cache: Dictionary = {}


static func roll_dna(appearance_seed: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Golden-ratio hash mix keeps sequential counters well-distributed and 100% independent of behavior
	rng.seed = int((appearance_seed * 2654435761) ^ 0x5BF03635)

	var base_idx: int = rng.randi() % BASE_FILES.size()
	var is_wide: bool = (base_idx == 3)
	var bottom_idx: int = rng.randi() % BOTTOM_STEMS.size()
	var top_idx: int = rng.randi() % TOP_STEMS.size()

	# Head presentation: 68% hair (5 textures/styles), 12% beanie, 12% baseball cap, 8% clean bald/shaved
	var head_roll: float = rng.randf()
	var head_mode: String = "hair"
	var hair_idx: int = rng.randi() % HAIR_FILES.size()
	if head_roll >= 0.92:
		head_mode = "bald"
		hair_idx = -1
	elif head_roll >= 0.80:
		head_mode = "cap"
		hair_idx = -1
	elif head_roll >= 0.68:
		head_mode = "beanie"
		hair_idx = -1

	var has_glasses: bool = (rng.randf() < 0.20)
	var has_scarf: bool = (rng.randf() < 0.24)
	var floor_sprite: String = FLOOR_SPRITES[rng.randi() % FLOOR_SPRITES.size()]

	var dna: Dictionary = {
		"seed": appearance_seed,
		"base_idx": base_idx,
		"is_wide": is_wide,
		"bottom_idx": bottom_idx,
		"top_idx": top_idx,
		"head_mode": head_mode,
		"hair_idx": hair_idx,
		"has_glasses": has_glasses,
		"has_scarf": has_scarf,
		"floor_sprite": floor_sprite
	}
	dna["cache_key"] = _make_key(dna)
	return dna


static func _make_key(dna: Dictionary) -> String:
	return "b%d_bt%d_tp%d_%s%d_g%d_s%d" % [
		int(dna.get("base_idx", 0)),
		int(dna.get("bottom_idx", 0)),
		int(dna.get("top_idx", 0)),
		str(dna.get("head_mode", "hair")),
		int(dna.get("hair_idx", 0)),
		1 if bool(dna.get("has_glasses", false)) else 0,
		1 if bool(dna.get("has_scarf", false)) else 0
	]


static func _load_layer_image(filename: String) -> Image:
	if filename.is_empty():
		return null
	if _layer_image_cache.has(filename):
		return _layer_image_cache[filename] as Image
	var full_path: String = MODULAR_DIR + filename
	var tex: Texture2D = ShiftState.safe_load_texture(full_path)
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_layer_image_cache[filename] = img
	return img


static func _composite_image(dna: Dictionary) -> Image:
	var base_idx: int = clampi(int(dna.get("base_idx", 0)), 0, BASE_FILES.size() - 1)
	var is_wide: bool = (base_idx == 3) or bool(dna.get("is_wide", false))
	var suffix: String = "_wide.png" if is_wide else ".png"

	var base_img: Image = _load_layer_image(BASE_FILES[base_idx])
	if base_img == null:
		return null

	var canvas: Image = Image.create(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0.0, 0.0, 0.0, 0.0))
	var full_rect: Rect2i = Rect2i(0, 0, CANVAS_W, CANVAS_H)

	# 1. Body Base
	canvas.blend_rect(base_img, full_rect, Vector2i.ZERO)

	# 2. Bottoms
	var bottom_idx: int = int(dna.get("bottom_idx", 0))
	if bottom_idx >= 0 and bottom_idx < BOTTOM_STEMS.size():
		var b_img: Image = _load_layer_image(BOTTOM_STEMS[bottom_idx] + suffix)
		if b_img != null:
			canvas.blend_rect(b_img, full_rect, Vector2i.ZERO)

	# 3. Tops
	var top_idx: int = int(dna.get("top_idx", 0))
	if top_idx >= 0 and top_idx < TOP_STEMS.size():
		var t_img: Image = _load_layer_image(TOP_STEMS[top_idx] + suffix)
		if t_img != null:
			canvas.blend_rect(t_img, full_rect, Vector2i.ZERO)

	# 4. Hair (omitted when wearing beanie/cap or when bald)
	var head_mode: String = str(dna.get("head_mode", "hair"))
	if head_mode == "hair":
		var hair_idx: int = clampi(int(dna.get("hair_idx", 0)), 0, HAIR_FILES.size() - 1)
		var h_img: Image = _load_layer_image(HAIR_FILES[hair_idx])
		if h_img != null:
			canvas.blend_rect(h_img, full_rect, Vector2i.ZERO)

	# 5. Accessories: Eyewear, Headwear, Neckwear
	if bool(dna.get("has_glasses", false)):
		var gl_img: Image = _load_layer_image("acc_glasses.png")
		if gl_img != null:
			canvas.blend_rect(gl_img, full_rect, Vector2i.ZERO)

	if head_mode == "beanie":
		var bn_img: Image = _load_layer_image("acc_beanie.png")
		if bn_img != null:
			canvas.blend_rect(bn_img, full_rect, Vector2i.ZERO)
	elif head_mode == "cap":
		var cp_img: Image = _load_layer_image("acc_cap.png")
		if cp_img != null:
			canvas.blend_rect(cp_img, full_rect, Vector2i.ZERO)

	if bool(dna.get("has_scarf", false)):
		var sc_img: Image = _load_layer_image("acc_scarf.png")
		if sc_img != null:
			canvas.blend_rect(sc_img, full_rect, Vector2i.ZERO)

	return canvas


static func build_podium_texture(dna: Dictionary) -> Texture2D:
	if dna.is_empty():
		return null
	var key: String = str(dna.get("cache_key", _make_key(dna)))
	if _podium_tex_cache.has(key):
		return _podium_tex_cache[key] as Texture2D
	var img: Image = _composite_image(dna)
	if img == null:
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_podium_tex_cache[key] = tex
	return tex


static func build_portrait_texture(dna: Dictionary) -> Texture2D:
	if dna.is_empty():
		return null
	var key: String = str(dna.get("cache_key", _make_key(dna)))
	if _portrait_tex_cache.has(key):
		return _portrait_tex_cache[key] as Texture2D
	var img: Image = _composite_image(dna)
	if img == null:
		return null
	var cropped: Image = img.get_region(PORTRAIT_CROP)
	cropped.resize(PORTRAIT_OUT_W, PORTRAIT_OUT_H, Image.INTERPOLATE_NEAREST)
	var tex: ImageTexture = ImageTexture.create_from_image(cropped)
	_portrait_tex_cache[key] = tex
	return tex
