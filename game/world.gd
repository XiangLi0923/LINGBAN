extends Control
## The book illustration is a background. The pet, stones, flowers and signs are live layers.
signal touched
signal plot_selected(plot: String)
signal guest_touched
signal memory_selected(key: String)
const Square = preload("res://square.gd")
const Pet = preload("res://companion.gd")
const Sprites = preload("res://sprites.gd")
const Garden = preload("res://garden.gd")
const WILD = Vector2(0.743, 0.76)
const PATH = Vector2(0.35, 0.78)
const ENTRY = Vector2(0.49, 0.70)
const STEPS = [Vector2(-2.4, 0.32), Vector2(-1.00, 0.96), Vector2(0.0, 0.04),
	Vector2(1.03, -0.64), Vector2(2.02, -0.47)]
const ALIGNED = [Vector2(-2.15, 0.50), Vector2(-1.10, 0.26), Vector2(0.0, 0.02),
	Vector2(1.10, -0.22), Vector2(2.16, -0.47)]
var sprites = Sprites.new()
var lantern_reaction_until = 0.0
var art: Dictionary = {}
var current_data: Dictionary = {}
var location_name = "home"
var selection = ""
var preview_form = ""
var still = false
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
	if not sprites.load_atlas():
		push_error("Sprite atlas could not be loaded")
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimSun"])
	paper_font = font
	var island = Image.new()
	if island.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art/square.webp")) == OK:
		art["square"] = ImageTexture.create_from_image(island)
	for key in ["home", "garden"]:
		var texture = Image.new()
		var error = texture.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/%s.png" % key))
		if error == OK:
			art[key] = ImageTexture.create_from_image(texture)
		else:
			push_error("Illustration could not be loaded: " + key)

func show_world(value: Dictionary, where: String, focus_plot: String = "") -> void:
	var next = where if where in ["garden", "square"] else "home"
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

func react_lantern() -> void:
	lantern_reaction_until = elapsed + 2.0

func _process(delta: float) -> void:
	elapsed += 0.0 if still else delta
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
	for i in 18:
		var beat = elapsed * 0.55 + i * 3.73
		var at = Vector2(fposmod(i*0.371,1.0),fposmod(i*0.238,0.72)+0.12)*size + Vector2(sin(beat)*14,cos(beat*0.63)*9)
		draw_circle(at,2,Color(1,0.88,0.58,0.38+0.28*sin(beat)))
	if location_name == "square":
		_draw_square()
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
		var echo = current_data.get("echo",{})
		if current_data.games > 0 or echo.get("core","") != "":
			var mote = _at(Vector2(0.34,0.46)) + Vector2(sin(elapsed)*8,cos(elapsed*1.8)*6)
			var tint = Color(Square.TINTS.get(echo.get("core",""),"ffdb8a"))
			if echo.get("phase") == "flying":
				mote += Vector2(cos(elapsed),sin(elapsed))*unit*0.65
			for i in 6:
				draw_circle(mote,3+i*4,Color(tint,0.8 if i == 0 else 0.07))
			draw_line(mote-Vector2(0,9),mote+Vector2(0,9),tint,2)
			draw_line(mote-Vector2(7,0),mote+Vector2(7,0),tint,2)
		if echo.get("letter","") != "":
			var place = _at(Vector2(0.735,0.54))
			if echo.letter == "garden":
				sprites.draw(self,28,place,unit*1.35)
			else:
				for i in 3:
					var anchor = place + Vector2((i-1)*unit*0.28,-unit*1.7)
					var end = anchor+Vector2(sin(elapsed*2.3+i)*unit*0.11,unit*(1.05+i*0.22))
					draw_line(anchor,end,Color("50302d"),2)
					draw_line(end-Vector2(0,unit*0.42),end,Color("ffcc78"),5)
					draw_circle(end,unit*0.075,Color("faf0cd"))
			_memory_area("letter",Rect2(place-Vector2(0.65,1.7)*unit,Vector2(1.3,1.85)*unit))
		var plaza: Dictionary = current_data.get("square", Square.fresh())
		for lamp in plaza.lamps:
			if lamp.id == plaza.home:
				var hook = _at(Vector2(0.675, 0.636))
				draw_line(hook - Vector2(0,unit*2.5),hook - Vector2(0,unit*1.05),Color("47362b"),2)
				_draw_lantern(hook, unit * 0.94, lamp)
				_memory_area("sky",Rect2(hook-Vector2(0.62,1.85)*unit,Vector2(1.24,2.0)*unit))
				break
	if drew_keepsake:
		var page_pos = _at(Vector2(0.25, 0.79))
		page_pos.x = clampf(page_pos.x, 52.0, size.x * 0.31)
		_draw_keepsake(page_pos, unit)
	if is_garden:
		drawn_plots = {"wild": int(g.wild), "tidy": g.tidy}
		_draw_steps(_plot_point("tidy"), unit, g.tidy)
		_draw_bed(_plot_point("wild"), unit, int(g.wild))
		drew_guest_objects = {"leafnote": g.guest.leafnote, "stoneart": g.guest.stoneart}
		_draw_guest_objects(g, unit)
		if selection in Garden.PLOT:
			var spot = _plot_point(selection)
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
		_draw_companion(actor_foot, actor_radius, color, look, mood, form, int(current_data.care))
	if is_garden and working and plan.action not in ["observe", "meet", "goodbye"]:
		var plot_pos = _plot_point(plan.plot)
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
	if drew_collection.leaf:
		sprites.draw(self, Sprites.LEAF_NOTE, origin + Vector2(-u * 0.37, u * 0.33), u * 0.95)
	if drew_collection.stone:
		sprites.draw(self, Sprites.STONE, origin + Vector2(u * 0.45, u * 0.32), u * 0.85)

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
	var frame = Sprites.RESIDENT_FRONT
	if mood == "walk" and not g.guest.waiting and plan.is_empty():
		frame = Sprites.RESIDENT_BACK
	elif mood == "happy":
		frame = Sprites.RESIDENT_SMILE
	_draw_resident(guest_foot, guest_radius, frame, mood == "walk")
	var font_size = 12 if size.x < 500 else 14
	var label_width = paper_font.get_string_size("小灰 · 系统居民", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var label_pos = Vector2(clampf(guest_foot.x - label_width * 0.5, 3, size.x - label_width - 3), guest_foot.y + guest_radius * 0.42)
	draw_rect(Rect2(label_pos - Vector2(4, font_size), Vector2(label_width + 8, font_size + 5)), Color(0.98, 0.94, 0.83, 0.94))
	draw_string(paper_font, label_pos, "小灰 · 系统居民", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("514333"))
	drew_guest = true

func _draw_guest_objects(g: Dictionary, unit: float) -> void:
	if g.guest.leafnote:
		var origin = _plot_point("wild") + Vector2(unit * 1.48, -unit * 0.25)
		origin.x = clampf(origin.x, unit, size.x - maxf(22, unit * 0.55))
		var leaf = origin - Vector2(0, unit * 0.58)
		_memory_area("leafnote", Rect2(leaf - Vector2(22, 22), Vector2(44, 44)))
		draw_line(origin + Vector2(0, unit * 0.3), leaf, Color("796344"), 2, true)
		sprites.draw(self, Sprites.LEAF_NOTE, leaf + Vector2(0, unit * 0.20), unit * 0.78)
	if g.guest.stoneart:
		var origin = _plot_point("tidy") + Vector2(-unit * 0.3, unit * 0.80)
		origin.x = clampf(origin.x, unit, size.x - unit)
		_memory_area("stoneart", Rect2(origin - Vector2(maxf(22, unit * 0.9), 22), Vector2(maxf(44, unit * 1.8), 44)))
		sprites.draw(self, Sprites.STONE_ART, origin + Vector2(0, unit * 0.25), unit * 1.08)

func _destination(plot: String) -> Vector2:
	return Vector2(0.665, 0.758) if plot == "wild" else Vector2(0.395, 0.728)

func _plot_point(plot: String) -> Vector2:
	var point = _at(WILD if plot == "wild" else PATH)
	point.x = clampf(point.x, size.x * 0.11, size.x * 0.89)
	return point

func _at(uv: Vector2) -> Vector2:
	return view_rect.position + view_rect.size * uv

func _draw_steps(origin: Vector2, u: float, tidy: bool) -> void:
	var alignment = 1.0 - stones_motion / 0.52 if tidy else 0.0
	for i in range(STEPS.size()):
		var point: Vector2 = STEPS[i].lerp(ALIGNED[i], alignment)
		var stone = origin + point * u * 0.62
		sprites.draw(self, Sprites.STONE, stone, u * (0.68 + (i % 2) * 0.10))

func _draw_bed(origin: Vector2, u: float, stage: int) -> void:
	if stage == 0:
		return
	var frame: int = Sprites.GARDEN_STAGE[stage]
	var foot = origin + Vector2(0, u * 0.42)
	if stage == 1:
		sprites.draw(self, frame, foot, u)
		return
	for i in range(3):
		var base = foot + Vector2((i - 1) * u * 0.73, -i * u * 0.14)
		var sway = sin(elapsed * 1.55 + i) * u * 0.022
		sprites.draw(self, frame, base + Vector2(sway, 0), u * (0.94 + i * 0.09))

func _draw_keepsake(origin: Vector2, unit: float) -> void:
	var u = clampf(unit, 23.0, 47.0)
	var sheet = Rect2(origin - Vector2(1.1, 1.1) * u, Vector2(2.2, 1.8) * u)
	_memory_area("flower", sheet)
	sprites.draw(self, Sprites.LETTER, origin + Vector2(0, u * 0.72), u * 1.72)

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
			var point = _plot_point(plot)
			if event.position.distance_to(point) <= clampf(size.y * 0.18, 43.0, 96.0):
				plot_selected.emit(plot)
				accept_event()
				return

func _draw_square() -> void:
	var plaza: Dictionary = current_data.get("square", Square.fresh())
	var unit = clampf(size.y * 0.07, 14.0, 36.0)
	actor_foot = _at(Vector2(0.635, 0.64))
	actor_radius = unit
	drew_actor = true
	drew_guest = false
	_draw_companion(actor_foot, unit, Color.from_string(str(current_data.color), Color.SKY_BLUE),
		0.35, "happy" if bounce > 0.0 else "idle", str(current_data.form), int(current_data.care))
	var pose = Sprites.RESIDENT_LAMP if elapsed < lantern_reaction_until else Sprites.RESIDENT_FRONT
	_draw_resident(_at(Vector2(0.779, 0.614)), unit * 0.85, pose)
	var lamp: Dictionary = {} if plaza.lamps.is_empty() else plaza.lamps.back()
	var anchor = _at(Vector2(0.828, 0.493))
	_draw_lantern(anchor, unit, lamp)
	if not lamp.is_empty():
		for index in range(6):
			var beat = fmod(elapsed * 0.23 + float(index) * 0.167, 1.0)
			var glint = anchor + Vector2((index - 2.5) * unit * 0.22, unit * (-0.5 - beat * 2.1))
			draw_rect(Rect2(glint, Vector2.ONE * 3.0), Color(1.0, 0.86, 0.51, sin(beat * PI) * 0.68))

func _draw_companion(foot: Vector2, radius: float, color: Color, look: float, mood: String,
		form: String, care: int) -> void:
	if sprites.texture == null:
		Pet.paint(self, foot, radius, elapsed, color, look, mood, form, care, bounce)
		return
	Pet.ellipse(self, foot + Vector2(0, 2), Vector2(0.75, 0.16) * radius, Color(0.18, 0.13, 0.09, 0.29))
	sprites.companion(self, foot, radius, elapsed, color, look, mood, form, care, bounce)

func _draw_resident(foot: Vector2, radius: float, frame: int, walking: bool = false) -> void:
	var lift = absf(sin(elapsed * 10.0)) * radius * 0.14 if walking else 0.0
	Pet.ellipse(self, foot + Vector2(0, 2), Vector2(0.57, 0.14) * radius, Color(0.18, 0.13, 0.09, 0.24))
	sprites.draw(self, frame, foot - Vector2(0, lift), radius * 2.0)

func _draw_lantern(foot: Vector2, unit: float, lamp: Dictionary) -> void:
	if lamp.is_empty():
		sprites.draw(self, Sprites.LAMP_DARK, foot, unit * 1.8)
		return
	var hue = Color(Square.TINTS.get(current_data.get("echo",{}).get("core",""),"ffb952"))
	var pulse = (sin(elapsed * 2.5) + 1.0) * 0.5
	var frame = 20 + [0, 1, 2, 3, 2, 1][int(elapsed * 2.8) % 6]
	var center = foot - Vector2(0, unit * 0.63)
	for layer in range(3):
		draw_circle(center, unit * (0.56 + 0.24 * layer + 0.07 * pulse),
			Color(hue,0.10 + pulse * 0.06), true, -1, true)
	sprites.draw(self, frame, foot, unit * 1.8)
	for index in range(2):
		var tint = Color(Square.TINTS[lamp.pieces[index]])
		var chip = Rect2(foot + Vector2((index - 1) * 0.24 - 0.02, 0.08) * unit, Vector2(0.19, 0.12) * unit)
		draw_rect(chip.grow(1.0), Color("51372b"))
		draw_rect(chip, tint)
