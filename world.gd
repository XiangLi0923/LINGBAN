extends Control
## The book illustration is a background. The pet, stones, flowers and signs are live layers.
signal touched
signal plot_selected(plot: String)
signal guest_touched
signal memory_selected(key: String)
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
var drew_keepsake = false
var drew_collection = {"leaf": false, "stone": false}
var drew_guest = false
var guest_foot = Vector2.ZERO
var guest_radius = 0.0
var drew_guest_objects = {"leafnote": false, "stoneart": false}
var paper_font: Font
var memory_areas = {}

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
	memory_areas = {}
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
	drew_guest = false
	drew_keepsake = not is_garden and int(g.round) > 0
	drew_collection = {"leaf": false, "stone": false}
	if not is_garden:
		_draw_collection(g, unit)
	if drew_keepsake:
		var page_pos = _at(Vector2(0.25, 0.79))
		page_pos.x = clampf(page_pos.x, 52.0, size.x * 0.31)
		_draw_keepsake(page_pos, unit)
	if is_garden:
		drawn_plots = {"wild": int(g.wild), "tidy": g.tidy}
		_draw_steps(_at(PATH), unit, g.tidy)
		_draw_bed(_at(WILD), unit, int(g.wild))
		drew_guest_objects = {"leafnote": g.guest.leafnote, "stoneart": g.guest.stoneart}
		_draw_guest_objects(g, unit)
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
		elif g.guest.waiting:
			pos = _destination(g.guest.plot)
			look = 0.8
			mood = "curious"
		elif not g.records.is_empty():
			var recent: Dictionary = g.records.back()
			if now >= float(recent.due) and now - float(recent.due) < 10.0:
				pos = _destination(recent.plot)
				look = 0.9 if recent.plot == "wild" else -0.9
		elif selection in Garden.PLOT:
			look = 0.6 if selection == "wild" else -0.6
	actor_radius = minf(size.y * (0.155 if is_garden else 0.185), size.x * 0.25)
	actor_foot = _at(pos)
	drew_actor = is_garden or (plan.is_empty() and current_data.trip.is_empty() and not Garden.guest_here(g, now))
	if is_garden and Garden.guest_here(g, now):
		_draw_guest(g, plan, now)
	if drew_actor:
		var color = Color.from_string(str(current_data.color), Color("91bda7"))
		var form = str(current_data.form) if preview_form.is_empty() else preview_form
		Pet.paint(self, actor_foot, actor_radius, elapsed, color, look, mood, form, int(current_data.care), bounce)
	if is_garden and working and plan.action not in ["observe", "meet", "goodbye"]:
		var plot_pos = _at(WILD if plan.plot == "wild" else PATH)
		for i in range(3):
			var lift = fmod(elapsed * 25 + i * 7, 21.0)
			var tint = Color(0.39, 0.64, 0.72, 0.75 - lift / 32.0) if plan.action == "water" else Color(1.0, 0.93, 0.63, 0.75 - lift / 32.0)
			draw_circle(plot_pos + Vector2((i - 1) * unit * 0.24, -lift), 2.0, tint, true, -1, true)
	if wipe > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.95, 0.81, wipe * 2.0))

func _draw_collection(g: Dictionary, unit: float) -> void:
	var wishes: Dictionary = g.wishes
	drew_collection = {"leaf": wishes.leaf and wishes.show_leaf, "stone": wishes.stone and wishes.show_stone}
	if not drew_collection.leaf and not drew_collection.stone:
		return
	var u = clampf(unit, 22.0, 45.0)
	var origin = _at(Vector2(0.22, 0.54))
	origin.x = clampf(origin.x, u * 1.1, size.x - u * 1.1)
	_memory_area("collection", Rect2(origin - Vector2(maxf(22, u * 1.1), maxf(22, u * 0.7)), Vector2(maxf(44, u * 2.2), maxf(44, u * 1.4))))
	Pet.ellipse(self, origin + Vector2(0, u * 0.10), Vector2(u * 1.02, u * 0.38), Color("d5bd89"), Color("9c845d"), 0.05)
	if drew_collection.leaf:
		var leaf = origin + Vector2(-u * 0.27, -u * 0.14)
		Pet.ellipse(self, leaf, Vector2(u * 0.25, u * 0.56), Color("b7a15f"), Color("7d7549"), 0.06, -0.66)
		draw_line(leaf + Vector2(u * 0.28, u * 0.38), leaf - Vector2(u * 0.27, u * 0.36), Color("7d7549"), 1.4, true)
		for side in [-1, 1]:
			draw_line(leaf, leaf + Vector2(side * u * 0.21, -u * 0.08), Color("8c8051"), 1, true)
	if drew_collection.stone:
		var stone = origin + Vector2(u * 0.46, -u * 0.11)
		Pet.ellipse(self, stone, Vector2(u * 0.31, u * 0.24), Color("aeb6a4"), Color("7b816d"), 0.08, -0.15)
		Pet.ellipse(self, stone - Vector2(u * 0.05, u * 0.09), Vector2(u * 0.17, u * 0.08), Color("c4c9b3"))

func _draw_guest(g: Dictionary, plan: Dictionary, now: float) -> void:
	var plot = str(plan.plot) if not plan.is_empty() and plan.action in Garden.GUEST_ACTIONS else str(g.guest.plot)
	var destination = _destination(plot) + Vector2(0.145, -0.04)
	var gate = Vector2(0.84, 0.67)
	var position_uv = destination
	var mood = "curious"
	if not plan.is_empty():
		var t = clampf((now - float(plan.start)) / Garden.ACTION_TIME, 0, 1)
		if plan.action == "meet":
			position_uv = gate.lerp(destination, smoothstep(0, 0.75, t))
			mood = "walk" if t < 0.75 else "curious"
		elif plan.action in ["leafnote", "stoneart"]:
			position_uv = (_destination(g.guest.plot) + Vector2(0.145, -0.04)).lerp(destination, smoothstep(0, 0.56, t))
			mood = "walk" if t < 0.56 else "happy"
	elif not g.guest.waiting:
		var leaving = clampf(1.0 - (float(g.guest.leave_at) - now) / Garden.ACTION_TIME, 0, 1)
		position_uv = destination.lerp(gate, smoothstep(0, 1, leaving))
		mood = "walk"
	guest_radius = actor_radius * 0.64
	guest_foot = _at(position_uv)
	guest_foot.x = clampf(guest_foot.x, guest_radius + 6, size.x - guest_radius - 6)
	Pet.paint(self, guest_foot, guest_radius, elapsed + 1.9, Color("a9a69e"), -0.85, mood, "base", 0, 0)
	# A paper scarf distinguishes the resident even when the player's chosen color is grey.
	Pet.ellipse(self, guest_foot - Vector2(0, guest_radius * 0.31), Vector2(0.70, 0.13) * guest_radius,
		Color("b0795b"), Color("77533f"), 0.1, 0.02)
	Pet.ellipse(self, guest_foot + Vector2(0.47, -0.10) * guest_radius, Vector2(0.12, 0.29) * guest_radius,
		Color("b88362"), Color("77533f"), 0.08, -0.40)
	var font_size = 12 if size.x < 500 else 14
	var label_width = paper_font.get_string_size("小灰 · 系统居民", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var label_pos = Vector2(clampf(guest_foot.x - label_width * 0.5, 3, size.x - label_width - 3), guest_foot.y + guest_radius * 0.42)
	draw_rect(Rect2(label_pos - Vector2(4, font_size), Vector2(label_width + 8, font_size + 5)), Color(0.98, 0.94, 0.83, 0.94))
	draw_string(paper_font, label_pos, "小灰 · 系统居民", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("514333"))
	drew_guest = true

func _draw_guest_objects(g: Dictionary, unit: float) -> void:
	if g.guest.leafnote:
		var origin = _at(WILD) + Vector2(unit * 1.85, -unit * 0.25)
		origin.x = clampf(origin.x, unit, size.x - maxf(22, unit * 0.55))
		draw_line(origin + Vector2(0, unit * 0.3), origin - Vector2(0, unit * 1.25), Color("796344"), 2, true)
		var leaf = origin - Vector2(0, unit * 0.75)
		_memory_area("leafnote", Rect2(leaf - Vector2(22, 22), Vector2(44, 44)))
		Pet.ellipse(self, leaf, Vector2(0.22, 0.44) * unit, Color("b9a060"), Color("796b43"), 0.07, 0.25)
		draw_line(leaf + Vector2(-0.08, 0.37) * unit, leaf + Vector2(0.09, -0.34) * unit, Color("796b43"), 1.2, true)
		draw_arc(leaf - Vector2(0, unit * 0.39), unit * 0.13, 0, TAU, 16, Color("87643f"), 1.1, true)
	if g.guest.stoneart:
		var origin = _at(PATH) + Vector2(-unit * 0.3, unit * 0.80)
		origin.x = clampf(origin.x, unit, size.x - unit)
		_memory_area("stoneart", Rect2(origin - Vector2(maxf(22, unit * 0.9), 22), Vector2(maxf(44, unit * 1.8), 44)))
		Pet.ellipse(self, origin, Vector2(0.83, 0.37) * unit, Color(0.40, 0.36, 0.22, 0.15))
		for i in range(7):
			var angle = i * TAU / 7
			var center = origin + Vector2(cos(angle) * 0.62, sin(angle) * 0.27) * unit
			Pet.ellipse(self, center, Vector2(0.18, 0.11) * unit, Color("c6ad83") if i % 2 else Color("a3a18a"), Color("78715a"), 0.10, angle)
		Pet.ellipse(self, origin, Vector2(0.16, 0.11) * unit, Color("dfc67e"), Color("9a8459"), 0.10)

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
			var base = origin + Vector2((0.72 + i * 0.37) * u, (0.24 - i * 0.18) * u)
			if stage >= 3:
				Pet.ellipse(self, base + Vector2(0, 2), Vector2(u * 0.16, u * 0.055), Color("89906a"))
			if stage >= 4:
				_flower(base, u * (0.91 + i * 0.13), i + 10, Color("e5b0a4"))
				continue
			draw_line(base, base - Vector2(0, 0.40 * u), Color("566744"), 1.8, true)
			Pet.ellipse(self, base + Vector2(-u * 0.08, -u * 0.29), Vector2(u * 0.07, u * 0.17),
				Color("a9c278"), Color("617d49"), 0.1, -0.75)
			Pet.ellipse(self, base + Vector2(u * 0.08, -u * 0.38), Vector2(u * 0.067, u * 0.14),
				Color("b4c989"), Color("617d49"), 0.1, 0.78)
			if stage == 3:
				Pet.ellipse(self, base - Vector2(0, u * 0.48), Vector2(u * 0.075, u * 0.11),
					Color("c2b988"), Color("718252"), 0.1)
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

func _flower(base: Vector2, length: float, i: int, petal_tint: Color = Color.TRANSPARENT) -> void:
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
		var tint = petal_tint if petal_tint.a > 0.0 else (Color("f7e6a7") if i % 3 == 0 else Color("eec95f"))
		Pet.ellipse(self, petal, Vector2(length * 0.112, length * 0.155), tint, Color("ba9a53"), 0.06, angle + PI / 2.0)
	draw_circle(crown, length * 0.10, Color("ba8744"), true, -1, true)
	draw_circle(crown + Vector2(-1, -1), length * 0.047, Color("f8db76"), true, -1, true)

func _draw_keepsake(origin: Vector2, unit: float) -> void:
	var u = clampf(unit, 23.0, 47.0)
	var sheet = Rect2(origin - Vector2(1.1, 1.55) * u, Vector2(2.2, 2.65) * u)
	_memory_area("flower", sheet)
	draw_rect(Rect2(sheet.position + Vector2(3, 5), sheet.size), Color(0.26, 0.20, 0.12, 0.15))
	draw_rect(sheet, Color("f4e5bf"))
	draw_rect(sheet, Color("a8946c"), false, 1.2)
	draw_line(origin + Vector2(-0.44, 0.29) * u, origin + Vector2(0.18, -0.83) * u, Color("7c8250"), 1.8, true)
	Pet.ellipse(self, origin + Vector2(-0.12, -0.13) * u, Vector2(0.12, 0.39) * u, Color("a8a974"), Color("7e8054"), 0.08, -0.87)
	var flower_center = origin + Vector2(0.17, -0.77) * u
	for i in range(5):
		var angle = i * TAU / 5.0
		Pet.ellipse(self, flower_center + Vector2(cos(angle), sin(angle)) * u * 0.25,
			Vector2(0.18, 0.27) * u, Color("dca69a"), Color("ac8372"), 0.08, angle + PI / 2.0)
	draw_circle(flower_center, u * 0.115, Color("bca05e"), true, -1, true)
	for i in range(2):
		var start = origin + Vector2(-0.71, 0.62 + i * 0.14) * u
		draw_line(start, start + Vector2((1.30 - i * 0.19) * u, 0), Color("bba881"), 1.0, true)

func _memory_area(key: String, rect: Rect2) -> void:
	memory_areas[key] = rect.intersection(Rect2(Vector2.ZERO, size))

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	for key in memory_areas:
		if memory_areas[key].has_point(event.position):
			memory_selected.emit(key)
			accept_event()
			return
	if drew_guest and event.position.distance_to(guest_foot - Vector2(0, guest_radius * 0.78)) < guest_radius:
		guest_touched.emit()
		accept_event()
	elif drew_actor and event.position.distance_to(actor_foot - Vector2(0, actor_radius * 0.78)) < actor_radius:
		touched.emit()
		accept_event()
	elif location_name == "garden":
		for plot in ["wild", "tidy"]:
			var point = _at(WILD if plot == "wild" else PATH)
			if event.position.distance_to(point) <= clampf(size.y * 0.18, 43.0, 96.0):
				plot_selected.emit(plot)
				accept_event()
				return
