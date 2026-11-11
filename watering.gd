extends Control
## A local, cancellable activity. Durable changes are committed by the game after completion.
signal completed
signal progress_changed
const Pet = preload("res://companion.gd")
var levels = [0.0, 0.0, 0.0]
var selected = 0
var pouring = false
var finished = false
var elapsed = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size.y = 180

func select_plant(index: int) -> void:
	selected = posmod(index, 3)
	progress_changed.emit()
	queue_redraw()

func hold(value: bool) -> void:
	pouring = value and not finished

func handle_key(event: InputEvent) -> bool:
	if not event is InputEventKey or event.echo:
		return false
	if event.keycode == KEY_SPACE:
		hold(event.pressed)
	elif event.pressed and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		select_plant(selected + (1 if event.keycode == KEY_RIGHT else -1))
	else:
		return false
	return true

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			select_plant(clampi(int(event.position.x * 3.0 / size.x), 0, 2))
			grab_focus()
		hold(event.pressed)
		accept_event()
	elif event is InputEventMouseMotion and pouring:
		var index = clampi(int(event.position.x * 3.0 / size.x), 0, 2)
		if index != selected:
			select_plant(index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pouring = false

func _process(delta: float) -> void:
	elapsed += delta
	if pouring and not finished and levels[selected] < 1.0:
		levels[selected] = minf(1.0, levels[selected] + delta * 0.95)
		if levels[selected] >= 1.0:
			pouring = false
			progress_changed.emit()
			finished = levels.all(func(level): return level >= 1.0)
			if finished:
				completed.emit()
	queue_redraw()

func _draw() -> void:
	if size.x < 1:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("efe3bf"))
	for i in range(3):
		var base = Vector2(size.x * (float(i) + 0.5) / 3.0, size.y * 0.81)
		var r = minf(size.x / 7.2, 39.0)
		var full = levels[i] >= 1.0
		Pet.ellipse(self, base + Vector2(0, 4), Vector2(r, r * 0.28),
			Color("b3b485") if full else Color("c9b88d"))
		var tall = r * (0.97 + levels[i] * 0.40)
		var head = base - Vector2(sin(elapsed * 1.8 + i) * r * 0.045, tall)
		draw_line(base, head, Color("6a774b"), 2.2, true)
		for side in [-1, 1]:
			var leaf = head + Vector2(side * r * 0.22, r * 0.33)
			Pet.ellipse(self, leaf, Vector2(r * (0.14 + levels[i] * 0.05), r * 0.34),
				Color("9daf65") if full else Color("a2ad72"), Color("6d7e4d"), 0.1, side * 0.76)
		if i == selected:
			draw_arc(base - Vector2(0, 5), r * 1.04, 0.22, PI - 0.22, 22, Color("9d7c46"), 2.0, true)
			_draw_can(head - Vector2(0, r * 0.98), r, pouring and not full)
		if full:
			var check = PackedVector2Array([base + Vector2(-6, r * 0.6), base + Vector2(-1, r * 0.75), base + Vector2(8, r * 0.43)])
			draw_polyline(check, Color("4f6a43"), 2.0, true)

func _draw_can(origin: Vector2, r: float, stream: bool) -> void:
	var ink = Color("657b7a")
	var body = Rect2(origin - Vector2(r * 0.38, r * 0.44), Vector2(r * 0.76, r * 0.50))
	draw_rect(body, Color("b4c4bd"))
	draw_rect(body, ink, false, 1.4)
	draw_arc(origin + Vector2(r * 0.38, -r * 0.17), r * 0.21, -PI * 0.5, PI * 0.5, 14, ink, 2.0, true)
	draw_line(origin - Vector2(r * 0.34, r * 0.14), origin - Vector2(r * 0.58, -r * 0.07), ink, 3.0, true)
	if stream:
		for i in range(5):
			var y = fmod(elapsed * 1.8 + float(i) * 0.22, 1.0)
			var pos = origin + Vector2(-r * 0.52 + y * r * 0.20, r * (0.18 + y * 0.64))
			draw_line(pos, pos + Vector2(0, 4.0), Color("6b9fb4"), 2.0, true)
