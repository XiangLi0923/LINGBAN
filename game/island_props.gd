extends RefCounted
const CELL=128
const FOOT=Vector2(64,120)
var texture: ImageTexture
var image: Image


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
