extends Control
## The book illustration is a background. The pet, stones, flowers and signs are live layers.
signal touched
signal plot_selected(plot: String)
const Pet = preload("res://companion.gd")
const Garden = preload("res://garden.gd")
const WILD = Vector2(0.66, 0.78)
const PATH = Vector2(0.35, 0.78)
const ENTRY = Vector2(0.49, 0.70)
const STEPS = [Vector2(-2.4, 0.32), Vector2(-1.00, 0.96), Vector2(0.0, 0.04),
	Vector2(1.03, -0.64), Vector2(2.02, -0.47)]
const ALIGNED = [Vector2(-2.15, 0.50), Vector2(-1.10, 0.26), Vector2(0.0, 0.02),
	Vector2(1.10, -0.22), Vector2(2.16, -0.47)]
const FLOWERS = [Vector2(-1.17, 0.15), Vector2(-0.81, 0.21), Vector2(-0.42, -0.31),
	Vector2(0.00, 0.18), Vector2(0.31, -0.41), Vector2(0.63, 0.04), Vector2(0.96, -0.30)]
var art: Dictionary = {}
var current_data: Dictionary = {}
var location_name = "home"
var selection = ""
var preview_form = ""
var elapsed = 0.0
var bounce = 0.0
var wipe = 0.0
var stones_motion = 0.0
var view_rect = Rect2()
var actor_foot = Vector2.ZERO
var actor_radius = 0.0
var now_override = -1.0
var drawn_plots = {"wild": 0, "tidy": false}
var drew_actor = false
var paper_font: Font

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimSun"])
	paper_font = font
	for key in ["home", "garden"]:
		var texture = Image.new()
		var error = texture.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/%s.png" % key))
		if error == OK:
			art[key] = ImageTexture.create_from_image(texture)
		else:
			push_error("Illustration could not be loaded: " + key)

func show_world(value: Dictionary, where: String, focus_plot: String = "") -> void:
	var next = "garden" if where == "garden" else "home"
	var stayed = next == location_name
	if not stayed:
		wipe = 0.23
		stones_motion = 0.0
	elif next == "garden" and not current_data.is_empty() and not drawn_plots.tidy and value.garden.tidy:
		stones_motion = 0.52
	location_name = next
	current_data = value
	selection = focus_plot
	queue_redraw()

func react() -> void:
	bounce = 1.0

func _process(delta: float) -> void:
	elapsed += delta
	wipe = maxf(0.0, wipe - delta)
	bounce = maxf(0.0, bounce - 2.9 * delta)
	stones_motion = maxf(0.0, stones_motion - delta)
	queue_redraw()

func _time() -> float:
	return now_override if now_override >= 0.0 else Time.get_unix_time_from_system()

func _draw() -> void:
	if size.x <= 1 or size.y <= 1:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("d1c699"))
	var bg = art.get(location_name)
	var source_size = bg.get_size() if bg != null else Vector2(1672, 941)
	var scale_factor = maxf(size.x / source_size.x, size.y / source_size.y)
	var drawn_size = source_size * scale_factor
	view_rect = Rect2((size - drawn_size) * 0.5, drawn_size)
	if bg != null:
		draw_texture_rect(bg, view_rect, false)
	if current_data.is_empty():
		return
	var g: Dictionary = current_data.garden
	var unit = clampf(size.y * 0.088, 20.0, 50.0)
	var is_garden = location_name == "garden"
	var plan: Dictionary = g.plan
	var now = _time()
	var pos = ENTRY if is_garden else Vector2(0.49, 0.83)
	var mood = "happy" if bounce > 0.0 else "idle"
	var look = 0.0
	var working = false
	if is_garden:
		drawn_plots = {"wild": int(g.wild), "tidy": g.tidy}
		_draw_steps(_at(PATH), unit, g.tidy)
		_draw_bed(_at(WILD), unit, int(g.wild))
		if selection in Garden.PLOT:
			var spot = _at(WILD if selection == "wild" else PATH)
			Pet.ellipse(self, spot + Vector2(0, unit * 0.51), Vector2(unit * 1.38, unit * 0.18),
				Color(0.98, 0.91, 0.64, 0.45))
		if not plan.is_empty():
			var destination = _destination(plan.plot)
			var t = clampf((now - float(plan.start)) / Garden.ACTION_TIME, 0.0, 1.0)
			pos = ENTRY.lerp(destination, smoothstep(0.0, 0.56, t))
			look = 1.0 if plan.plot == "wild" else -1.0
			mood = "walk" if t < 0.56 else "curious"
			working = t >= 0.56
		elif not g.records.is_empty():
			var recent: Dictionary = g.records.back()
			if now >= float(recent.due) and now - float(recent.due) < 10.0:
				pos = _destination(recent.plot)
				look = 0.9 if recent.plot == "wild" else -0.9
		elif selection in Garden.PLOT:
			look = 0.6 if selection == "wild" else -0.6
	actor_radius = minf(size.y * (0.155 if is_garden else 0.185), size.x * 0.25)
	actor_foot = _at(pos)
	drew_actor = is_garden or (plan.is_empty() and current_data.trip.is_empty())
	if drew_actor:
		var color = Color.from_string(str(current_data.color), Color("91bda7"))
		var form = str(current_data.form) if preview_form.is_empty() else preview_form
		Pet.paint(self, actor_foot, actor_radius, elapsed, color, look, mood, form, int(current_data.care), bounce)
	if is_garden and working and plan.action != "observe":
		var plot_pos = _at(WILD if plan.plot == "wild" else PATH)
		for i in range(3):
			var lift = fmod(elapsed * 25 + i * 7, 21.0)
			draw_circle(plot_pos + Vector2((i - 1) * unit * 0.24, -lift), 2.0,
				Color(1.0, 0.93, 0.63, 0.75 - lift / 32.0), true, -1, true)
	if wipe > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.95, 0.81, wipe * 2.0))

func _destination(plot: String) -> Vector2:
	return Vector2(0.601, 0.752) if plot == "wild" else Vector2(0.395, 0.728)

func _at(uv: Vector2) -> Vector2:
	return view_rect.position + view_rect.size * uv

func _draw_steps(origin: Vector2, u: float, tidy: bool) -> void:
	var alignment = 1.0 - stones_motion / 0.52 if tidy else 0.0
	for i in range(STEPS.size()):
		var point: Vector2 = STEPS[i].lerp(ALIGNED[i], alignment)
		if i in [1, 3]:
			point.y += (1.0 - alignment) * (0.39 if i == 1 else -0.36)
		var stone = origin + point * u * 0.62
		var half = Vector2(u * (0.31 + (i % 2) * 0.05), u * 0.142)
		var tilt = (1.0 - alignment) * (0.34 if i % 2 == 0 else -0.45) - 0.08
		Pet.ellipse(self, stone + Vector2(2.0, 4.0), half, Color(0.32, 0.28, 0.13, 0.23), Color.TRANSPARENT, 0.0, tilt)
		Pet.ellipse(self, stone, half, Color("bdad83") if i % 2 == 0 else Color("d4c39a"), Color("817454"), 0.12, tilt)
		draw_line(stone - Vector2(half.x * 0.44, half.y * 0.36), stone + Vector2(half.x * 0.38, -half.y * 0.49),
			Color("e7d7ab"), 1.3, true)

func _draw_bed(origin: Vector2, u: float, stage: int) -> void:
	Pet.ellipse(self, origin + Vector2(0, u * 0.10), Vector2(u * 1.43, u * 0.33), Color(0.30, 0.36, 0.16, 0.21))
	for i in range(FLOWERS.size()):
		var offset: Vector2 = FLOWERS[i] * u * 0.96
		_flower(origin + offset, u * (0.60 + 0.10 * float(i % 4)), i)
	if stage >= 2:
		for i in range(3):
			var base = origin + Vector2((0.72 + i * 0.23) * u, (0.24 - i * 0.11) * u)
			draw_line(base, base - Vector2(0, 0.40 * u), Color("566744"), 1.8, true)
			Pet.ellipse(self, base + Vector2(-u * 0.08, -u * 0.29), Vector2(u * 0.07, u * 0.17),
				Color("a9c278"), Color("617d49"), 0.1, -0.75)
			Pet.ellipse(self, base + Vector2(u * 0.08, -u * 0.38), Vector2(u * 0.067, u * 0.14),
				Color("b4c989"), Color("617d49"), 0.1, 0.78)
	if stage >= 1:
		var pole = origin + Vector2(u * 0.45, u * 0.21)
		draw_line(pole, pole - Vector2(0.04, 0.65) * u, Color("795c3b"), maxf(2.0, u * 0.07), true)
		var tag_size = Vector2(0.86, 0.40) * u
		var board = Rect2(pole + Vector2(-0.47, -0.83) * u, tag_size)
		draw_rect(board, Color("e8d09c"))
		draw_rect(board, Color("8d714a"), false, 1.3)
		var font_size = maxi(9, int(u * 0.25))
		var phrase = "留种"
		var span = paper_font.get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(paper_font, board.position + Vector2((tag_size.x - span.x) * 0.5, tag_size.y * 0.73),
			phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("523e27"))

func _flower(base: Vector2, length: float, i: int) -> void:
	var sway = sin(elapsed * 1.55 + i) * length * 0.07 + (float(i % 3) - 1.0) * length * 0.18
	var crown = base + Vector2(sway, -length)
	draw_line(base, crown, Color("657549"), maxf(1.1, length * 0.042), true)
	for sign_value in [-1, 1]:
		var leaf = base.lerp(crown, 0.44 + 0.10 * sign_value) + Vector2(sign_value * length * 0.12, 0)
		Pet.ellipse(self, leaf, Vector2(length * 0.094, length * 0.22), Color("8d9857"),
			Color("627246"), 0.09, sign_value * 0.84)
	for j in range(5):
		var angle = TAU * j / 5.0 + float(i) * 0.6
		var petal = crown + Vector2(cos(angle), sin(angle)) * length * 0.17
		Pet.ellipse(self, petal, Vector2(length * 0.112, length * 0.155),
			Color("f7e6a7") if i % 3 == 0 else Color("eec95f"), Color("ba9a53"), 0.06, angle + PI / 2.0)
	draw_circle(crown, length * 0.10, Color("ba8744"), true, -1, true)
	draw_circle(crown + Vector2(-1, -1), length * 0.047, Color("f8db76"), true, -1, true)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if drew_actor and event.position.distance_to(actor_foot - Vector2(0, actor_radius * 0.78)) < actor_radius:
		touched.emit()
		accept_event()
	elif location_name == "garden":
		for plot in ["wild", "tidy"]:
			var point = _at(WILD if plot == "wild" else PATH)
			if event.position.distance_to(point) <= clampf(size.y * 0.18, 43.0, 96.0):
				plot_selected.emit(plot)
				accept_event()
				return
