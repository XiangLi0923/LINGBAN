extends RefCounted
## Frame order matches the sprite atlas built by art/build_sprites.py.

const CELL = 128
const FOOT = Vector2(64, 120)
const PET_IDLE = [0, 0, 2, 2, 1, 2]
const PET_WALK = [4, 5, 6, 7]
const PET_CURIOUS = [8, 9, 10, 11]
const PET_HAPPY = [12, 13, 14, 15]
const RESIDENT_FRONT = 16
const RESIDENT_BACK = 17
const RESIDENT_LAMP = 18
const RESIDENT_SMILE = 19
const LAMP_DARK = 24
const GARDEN_STAGE = [25, 25, 26, 27, 28]
const LETTER = 29
const STONE = 30
const LEAF_NOTE = 31
const STONE_ART = 32
const LEAF_CHARM = 33
const STAR_CHARM = 34

var texture: ImageTexture
var image: Image
var palettes: Dictionary = {}

func load_atlas() -> bool:
	image = Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/sprites.png")) != OK:
		return false
	texture = ImageTexture.create_from_image(image)
	return true

func draw(canvas: CanvasItem, frame: int, foot: Vector2, cell_size: float,
		active_texture: Texture2D = null) -> void:
	var source = Rect2(Vector2(frame % 8, floori(float(frame) / 8.0)) * CELL, Vector2.ONE * CELL)
	var target = Rect2(foot - FOOT * (cell_size / CELL), Vector2.ONE * cell_size)
	canvas.draw_texture_rect_region(texture if active_texture == null else active_texture, target, source)

func companion(canvas: CanvasItem, foot: Vector2, radius: float, seconds: float,
		tint: Color, look: float, mood: String, form: String, care: int, bounce: float) -> void:
	var frames: Array = PET_IDLE
	var phase = fmod(seconds, 4.8) * 1.25
	var lift = sin(seconds * 2.7) * radius * 0.018
	match mood:
		"walk":
			frames = PET_WALK
			phase = seconds * 8.0
			lift = absf(sin(seconds * 12.0)) * radius * 0.09
		"curious":
			frames = PET_CURIOUS
			phase = seconds * 1.65
		"happy":
			frames = PET_HAPPY
			phase = (1.0 - bounce) * 4.0
			lift = sin(PI * (1.0 - bounce)) * radius * 0.17
	var frame: int = frames[int(phase) % frames.size()]
	var cell_size = radius * (1.85 + minf(float(care), 28.0) * 0.004)
	var offset = foot - Vector2(0, lift)
	var facing_left = look < -0.25 and mood == "walk"
	if facing_left:
		canvas.draw_set_transform(foot, 0.0, Vector2(-1, 1))
		offset -= foot
	draw(canvas, frame, offset, cell_size, _palette(tint))
	if form in ["leaf", "star"]:
		var top = 0.66 if frame in [12, 14] else 1.45
		draw(canvas, LEAF_CHARM if form == "leaf" else STAR_CHARM,
			offset + Vector2(radius * 0.20, -radius * top), radius * 0.65)
	if facing_left:
		canvas.draw_set_transform(Vector2.ZERO)

func _palette(tint: Color) -> Texture2D:
	if tint.is_equal_approx(Color("90baa7")):
		return texture
	var key = tint.to_html(false)
	if not palettes.has(key):
		# Keep eyes, cheeks and transparent pixels. Only shift the green fur.
		var variants = image.get_region(Rect2i(0, 0, 8 * CELL, 2 * CELL))
		for y in range(variants.get_height()):
			for x in range(variants.get_width()):
				var ink = variants.get_pixel(x, y)
				if ink.a > 0.0 and ink.g > ink.r * 1.02 and ink.g > ink.b * 1.08:
					var saturation = clampf(ink.s * 0.50 + tint.s * 0.45, 0.16, 0.78)
					var value = ink.v * remap(tint.v, 0.0, 1.0, 0.62, 1.13)
					variants.set_pixel(x, y, Color.from_hsv(tint.h, saturation, value, ink.a))
		palettes[key] = ImageTexture.create_from_image(variants)
	return palettes[key]
