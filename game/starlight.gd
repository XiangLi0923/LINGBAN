extends Control
## The chase and the final playable sky share the same five-note scale.
const Square = preload("res://square.gd")
const Echo = preload("res://echo.gd")
const NOTES = [293.66,329.63,392.0,440.0,587.33]
var host
var sky = false
var age = 0.0
var flash = 0.0
var caught = false
var focus = -1
var story: Label
var points = [Vector2(0.11,0.60),Vector2(0.29,0.32),Vector2(0.51,0.46),Vector2(0.68,0.22),Vector2(0.87,0.48)]

func setup(scene, map = false) -> void:
	host = scene
	sky = map
	clip_contents = true
	custom_minimum_size.y = 175
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL

func _process(delta: float) -> void:
	age += 0 if host.world.still else delta
	flash = maxf(0,flash-delta*2.3)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if sky:
			var nearest = 0
			for i in 5:
				if event.position.distance_to(points[i]*size) < event.position.distance_to(points[nearest]*size):
					nearest = i
			play(nearest)
		else:
			host._hit()
		accept_event()

func play(i: int) -> void:
	focus = i
	var d = host.game.data
	var lamp = {}
	for entry in d.square.lamps:
		if entry.id == d.square.home:
			lamp = entry
	var lines = [
		"窗边  ·  我叫%s，这是我们的小屋。" % d.name,
		("追光  ·  第一次一起追了五次，接住 %d 颗。" % d.echo.first) if d.echo.first >= 0 else "追光  ·  这页还没有留下成绩。",
		"花园  ·  记得吗？我们浇过的那几片叶子开花了。" if d.garden.wild == 4 or d.garden.round > 0 else "花园  ·  还可以去野花角看看。",
		"远行  ·  " + Echo.FOUND.get(d.echo.core,"等哪天你愿意了，再把光借给我。"),
		"灯材  ·  " + " 与 ".join(lamp.names) + "，" + Square.PIECES[lamp.pieces[0]] + "配上" + Square.PIECES[lamp.pieces[1]] + "。" if not lamp.is_empty() else "窗边还没有灯。"]
	story.text = lines[i]
	if i==4 and not d.harbor.events.is_empty() and d.harbor.events.back().visited:
		story.text+="  码头留下了"+host.State.Harbor.LABEL[d.harbor.last_route]+"。"

	host.chimes.ring(NOTES[i])
	flash = 1

func glint(at: Vector2, radius: float, col: Color) -> void:
	for j in 5:
		draw_circle(at,radius*(1.4+j*0.56),Color(col,0.07))
	for j in 4:
		var n = Vector2.RIGHT.rotated(PI*0.5*j)
		draw_colored_polygon(PackedVector2Array([at+n*radius*1.45,at+n.orthogonal()*radius*0.36,at-n.orthogonal()*radius*0.36]),col)
	draw_circle(at,radius*0.29,Color("fffceb"))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("14263d"))
	for j in 60:
		var at = Vector2(fposmod(j*0.7549,1.0),fposmod(j*0.5698,0.90))*size
		draw_circle(at,1.3 if j%5==0 else 0.65,Color(1,0.96,0.78,0.50+0.32*sin(age+j)))
	for i in 2:
		var hills = PackedVector2Array([Vector2(0,size.y)])
		for x in range(0,int(size.x)+9,8):
			hills.append(Vector2(x,size.y*(0.75+0.13*i)+sin(0.035*x+i)*11+cos(x*0.063)*3))
		hills.append(size)
		draw_colored_polygon(hills,Color("2c465c") if i==0 else Color("1c3547"))
	if sky:
		if not host.game.data.harbor.events.is_empty() and host.game.data.harbor.events.back().visited:
			draw_line(points[0]*size,points[4]*size,Color("ffd389"),2,true)
		for i in 4:
			draw_dashed_line(points[i]*size,points[i+1]*size,Color("8ca5b0"),1,4)
		for i in 5:
			glint(points[i]*size,9+flash*6 if focus==i else 6,Color("ffda86") if focus==i else Color("b3dedd"))
		return
	var middle = size * Vector2(0.5,0.38)
	var width = (size.x-44)*0.2
	draw_rect(Rect2(middle-Vector2(width,35),Vector2(width*2,70)),Color("34576180"))
	for side in [-1,1]:
		var x = middle.x+width*side
		draw_dashed_line(Vector2(x,middle.y-34),Vector2(x,middle.y+34),Color("b5e9d3"),1.5,4)
	for i in 10:
		var x = 22+(size.x-44)*(sin(host.mini_phase-i*0.047)+1)*0.5
		draw_circle(Vector2(x,middle.y+sin(age*3-i*0.14)*9),4-i*0.32,Color(1,0.79,0.36,0.45-i*0.044))
	var pos = Vector2(22+(size.x-44)*host.mini_value,middle.y+sin(age*3)*9)
	glint(pos,10,Color("ffd57a"))
	if flash > 0:
		draw_arc(pos,9+(1-flash)*28,0,TAU,40,Color(0.8,1,0.8,flash) if caught else Color(0.75,0.8,1,flash),2)
	host.world.sprites.companion(self,Vector2(middle.x,size.y-7),minf(31,size.y*0.174),age,Color(host.game.data.color),0.0,"happy" if caught and flash>0 else "idle",host.game.data.form,0,flash)
