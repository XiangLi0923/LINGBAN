extends RefCounted
## Drawn as separate paper shapes so color, eyes and expressions remain independent.

static func paint(canvas: CanvasItem, foot: Vector2, radius: float, seconds: float, tint: Color,
		look: float, mood: String, form: String, care: int, bounce: float) -> void:
	var step = absf(sin(seconds * 13.0)) if mood == "walk" else 0.0
	var breath = sin(seconds * 2.4) * 0.024
	var lift = radius * (step * 0.19 + bounce * 0.23)
	var r = radius * (1.0 + minf(float(care), 28.0) * 0.002)
	var width = r * (1.0 - step * 0.08 + breath + bounce * 0.05)
	var height = r * (0.89 + step * 0.09 - breath - bounce * 0.035)
	var center = foot - Vector2(0, height * 0.88 + lift)
	ellipse(canvas, foot + Vector2(0, 2), Vector2(r * 1.03, r * 0.19), Color(0.25, 0.21, 0.10, 0.16))
	ellipse(canvas, foot + Vector2(0, 4), Vector2(r * 0.82, r * 0.125), Color(0.27, 0.22, 0.09, 0.12))
	var paper = tint.lerp(Color("eadbb4"), 0.16)
	var outline = paper.darkened(0.49)
	ellipse(canvas, center, Vector2(width, height), paper, outline, 0.024)
	ellipse(canvas, center + Vector2(-width * 0.16, -height * 0.22), Vector2(width * 0.76, height * 0.68),
		Color(paper.lightened(0.23), 0.23))
	ellipse(canvas, center + Vector2(width * 0.22, height * 0.47), Vector2(width * 0.60, height * 0.34),
		Color(paper.darkened(0.25), 0.12))
	for i in range(68):
		var angle = i * 2.399963
		var scale_factor = sqrt((i + 0.8) / 69.0) * 0.92
		var grain = center + Vector2(cos(angle) * width, sin(angle) * height) * scale_factor
		canvas.draw_line(grain, grain + Vector2(r * (0.018 + float(i % 5) * 0.009), -r * 0.018),
			Color(paper.lightened(0.43) if i % 3 != 0 else paper.darkened(0.37), 0.19), maxf(0.8, r * 0.011), true)
	var blink = fmod(seconds + 0.77, 5.1) > 4.94
	var eye_height = r * (0.028 if blink else 0.29 if mood == "curious" else 0.275)
	var face_x = look * r * 0.15
	for side in [-1, 1]:
		var eye = center + Vector2(float(side) * r * 0.27 + face_x, -r * 0.07 - float(side) * look * r * 0.035)
		ellipse(canvas, eye, Vector2(r * 0.235, eye_height), Color("fff0cf"), Color("62634a"), 0.031)
		if not blink:
			var pupil = eye + Vector2(look * r * 0.09, r * (0.059 if mood == "curious" else 0.022))
			ellipse(canvas, pupil, Vector2(r * 0.107, r * 0.131), Color("34372d"))
			canvas.draw_circle(pupil + Vector2(-r * 0.031, -r * 0.038), r * 0.028, Color("fff5dc"), true, -1, true)
		var cheek = center + Vector2(float(side) * r * 0.57 + face_x * 0.45, r * 0.24)
		ellipse(canvas, cheek, Vector2(r * 0.131, r * 0.071), Color("d69272"))
		for mark in range(3):
			var spot = cheek + Vector2((mark - 1) * r * 0.034, 0)
			canvas.draw_line(spot, spot + Vector2(r * 0.019, -r * 0.018), Color("b97360"), maxf(0.8, r * 0.013), true)
	var mouth = center + Vector2(face_x, r * 0.36)
	if mood == "happy":
		canvas.draw_arc(mouth, r * 0.081, 0.20, PI - 0.20, 12, outline, maxf(1.0, r * 0.021), true)
	else:
		ellipse(canvas, mouth, Vector2(r * 0.033, r * 0.022), outline)
	var top = center + Vector2(-r * 0.05, -height * 0.87)
	if form == "leaf":
		ellipse(canvas, top - Vector2(r * 0.07, r * 0.09), Vector2(r * 0.13, r * 0.22), Color("7e935c"), outline, 0.055, -0.61)
		ellipse(canvas, top + Vector2(r * 0.11, -r * 0.06), Vector2(r * 0.11, r * 0.18), Color("a3aa69"), outline, 0.055, 0.76)
	elif form == "star":
		var points = PackedVector2Array()
		for i in range(10):
			var angle = float(i) * TAU / 10.0 - PI / 2.0
			points.append(top - Vector2(0, r * 0.09) + Vector2(cos(angle), sin(angle)) * r * (0.23 if i % 2 == 0 else 0.10))
		canvas.draw_colored_polygon(points, Color("efd18a"))
		points.append(points[0])
		canvas.draw_polyline(points, Color("937a47"), maxf(1.0, r * 0.019), true)

static func ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, ink: Color,
		line: Color = Color.TRANSPARENT, weight: float = 0.0, rotation: float = 0.0) -> void:
	var points = PackedVector2Array()
	for i in range(42):
		var angle = float(i) * TAU / 42.0
		var grain = 1.0 + sin(angle * 5.0 + 1.1) * 0.013 + sin(angle * 9.0) * 0.007
		var dot = (Vector2(cos(angle), sin(angle)) * radii * grain).rotated(rotation)
		points.append(center + dot)
	canvas.draw_colored_polygon(points, ink)
	if weight > 0:
		points.append(points[0])
		canvas.draw_polyline(points, line, maxf(1.0, minf(radii.x, radii.y) * weight), true)
