extends Control
## Opening tableau. The unlit lantern uses the same atlas as the world.
var host
var t = 0.0
var enter: Button
var shade: GradientTexture2D
var quiet: Button

func setup(scene) -> void:
	host = scene
	host.ui.root.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0,0.25,0.64,1.0])
	grad.colors = PackedColorArray([Color("10172bf9"),Color("142039e0"),Color("211e4030"),Color("24153212")])
	shade = GradientTexture2D.new()
	shade.gradient = grad
	shade.width = 512
	shade.fill_to = Vector2.RIGHT
	enter = host._button(self,"回到窗边     →" if host.game.data.created else "走进暮色     →",begin,"enter")
	enter.add_theme_stylebox_override("normal",host._box(Color("f6cf83"),Color("ffe8b2"),24,9))
	enter.add_theme_stylebox_override("hover",host._box(Color("ffe9b5"),Color("fff7d6"),24,9))
	enter.add_theme_font_size_override("font_size",19)
	quiet = host._button(self,"",func(): host._sound_toggle())
	quiet.flat = true
	for k in ["font_color","font_hover_color","font_focus_color"]:
		quiet.add_theme_color_override(k,Color("fff0cc"))
	enter.add_theme_stylebox_override("focus",host._box(Color.TRANSPARENT,Color("ffdf9c"),24,0))
	enter.grab_focus()

func begin() -> void:
	host.chimes.ring(392.0)
	host.ui.margin.visible = true
	host._refresh()
	if not host.game.data.created:
		# Nested scroll containers need their first layout before focus tracking.
		enter.disabled = true
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(host) and not host.game.data.created and host.ui.name_input.is_visible_in_tree():
			host.ui.name_input.grab_focus()
	else:
		host.ui.tab_home.grab_focus()
	queue_free()

func _process(delta: float) -> void:
	t += delta if not host.world.still else 0.0
	enter.position = Vector2(size.x * 0.087,size.y * 0.69)
	enter.size = Vector2(minf(242,size.x * 0.64),54)
	quiet.text = "声音  ·  开" if host.chimes.enabled else "声音  ·  关"
	quiet.position = Vector2(size.x - 135,18)
	quiet.size = Vector2(110,44)
	queue_redraw()

func inscription(y: float, text: String, px: int, tint: Color, heading = false) -> void:
	var f: Font = host.title_font if heading else get_theme_default_font()
	draw_string(f,Vector2(size.x * 0.087,y * size.y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _draw() -> void:
	if not host or not host.world.art.has("square"):
		return
	var cover = maxf(size.x / 1400.0,size.y / 933.0)
	var extent = Vector2(1400,933) * cover
	var corner = (size - extent) * 0.5
	draw_texture_rect(host.world.art.square,Rect2(corner,extent),false)
	var dark = Color("101931")
	dark.a = 0.36 if size.x < 740 else 0.09
	draw_rect(Rect2(Vector2.ZERO,size),dark)
	var scale_factor = minf(size.x / 1200.0,size.y / 750.0)
	var u = maxf(0.58,scale_factor)
	var p = corner + extent * Vector2(0.766,0.502)
	var atlas = host.world.sprites
	atlas.draw(self,18,p + Vector2(-75,5)*u,106*u)
	atlas.draw(self,0,p + Vector2(80,14)*u,118*u)
	var lit = not host.game.data.square.home.is_empty()
	atlas.draw(self,20 + int(t*3)%4 if lit else 24,p,90*u)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	for i in 56:
		var a = t * (0.25 + (i%9)*0.02) + i
		var point = Vector2(fposmod(i*73.15,1.0),fposmod(i*17.731,1.0))*size + Vector2(sin(a)*13,cos(a*1.5)*19)
		var gold = Color(1.0,0.84,0.52,0.43+0.38*sin(a*2))
		draw_circle(point,5,gold*Color(1,1,1,0.12))
		draw_circle(point,1+(i%3)*0.5,gold)
	var ivory = Color("fff2d0")
	var amber = Color("f4c478")
	var origin = Vector2(size.x*0.087,size.y*0.225)
	for i in 4:
		var v = Vector2.RIGHT.rotated(i*PI/2)
		draw_colored_polygon(PackedVector2Array([origin + v*14,origin+v.orthogonal()*3,origin-v.orthogonal()*3]),amber)
	draw_line(origin+Vector2(24,0),origin+Vector2(91,0),amber,1)
	draw_string(get_theme_default_font(),origin+Vector2(107,5),"回 声 群 岛    /    01",HORIZONTAL_ALIGNMENT_LEFT,-1,14,amber)
	inscription(0.405,"灵 伴",int(100*u),ivory,true)
	inscription(0.487,"暮 光 浮 岛    ·    第一盏回声灯",int(24*u),amber,true)
	inscription(0.584,"海面上有一扇窗，还在等你点亮。" if not lit else "原来，隔着海看得见我们家的灯。",int(18*u+2),ivory)
	inscription(0.923,"LINGBAN     /     0.8         本机存档",13,Color("dbd3c5"))
