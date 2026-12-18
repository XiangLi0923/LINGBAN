extends Control
const Echo = preload("res://echo.gd")
const PAPER = Color("fff1cb")
const INK = Color("482637")
const GOLD = Color("ffcd73")
const WOOD = Color("351c13fc")
const TEAL = Color("166257")
const POINTS = [Vector2(.37,.72),Vector2(.68,.24),Vector2(.22,.34)]
const HINTS = ["找找看，谁在叶子底下打瞌睡？","哪一弯月亮，捞起来不会湿？","是谁在屋檐下唱歌？"]
const GIFTS = ["我走得很轻，没吵醒小兔。","月亮缺的那一块，像不像我咬的？","我学会了风的声音。叮——"]
var ferry=preload("res://ferry.gd").new()
var wind=false
var streak=0
var record=0
var targets=[]
var cursor=""
var held=""
var material_pick=""
var suspended=false
var pier=preload("res://harbor_view.gd").new()
var host
var duet=preload("res://duet.gd").new()
var mint
var fur=0
var palettes={}
var gifts
var atlas
var body
var title
var entry = LineEdit.new()
var room = "home"
var panel = ""
var choice = 1
var t = 0.0
var idle = 0.0
var jump = 0.0
var foot = Vector2(630,653)
var goal = foot
var pointer = Vector2.ZERO
var zones = {}
var lines = ""
var life = 0.0
var wet = []
var watering_time=0.0
var calm_hits=0
var sparks = []
var round_id = -1
var hits = 0
var age = 0.0
var star = Vector2.ZERO
var carry = false
var snack=-1.0
var washing=-1.0
var dish=Vector2.ZERO
var seat=Vector2.ZERO
var reject=""
var food_kind="草莓果冻"

func offer_snack(kind="草莓果冻"):
	if snack>=0 or panel!="" or round_id>=0: return
	food_kind=kind
	snack=0
	carry=false
	held=""
	jump=0
	idle=0
	goal=foot
	var dx=1 if foot.x<650 else -1
	dish=foot+Vector2(dx*224,-27)
	seat=foot+Vector2(dx*162,0)
	reject=host.game.snack_objection(host._now())
	speak("好香，是刚烤的谷粒吗？" if kind=="谷物" else "咦？闻到草莓味了。")

func pudding(at,width,grain=false):
	draw_set_transform(at,0,Vector2.ONE*width/64.0)
	if grain:
		draw_circle(Vector2.ZERO,25,Color("914b29"))
		draw_circle(Vector2.ZERO,22,Color("f2b751"))
		for i in 9:
			var p=Vector2.from_angle(i*2.4)*sqrt(i)*6
			draw_line(p-Vector2(1,3),p+Vector2(2,3),Color("a04c25"),4)
			draw_circle(p-Vector2(1,3),2.4,Color("fff0b3"))
		draw_set_transform(Vector2.ZERO)
		return
	var shape=PackedVector2Array([Vector2(-19,-4),Vector2(19,-4),Vector2(25,17),Vector2(19,24),Vector2(-19,24),Vector2(-25,17),Vector2(-19,-4)])
	draw_colored_polygon(shape,Color("ffcb73"))
	draw_polyline(shape,Color("803927"),2,true)
	box(Rect2(-19,-10,38,15),Color("e44839"),Color("8b3428"),7)
	draw_circle(Vector2(0,-14),10,Color("912835"))
	draw_circle(Vector2(0,-14),8,Color("f34446"))
	draw_line(Vector2(-7,-24),Vector2(5,-21),Color("4d9650"),5)
	for q in [Vector2(-4,-17),Vector2(3,-15),Vector2(-1,-11)]: draw_circle(q,1.45,Color("fff5c0"))
	draw_line(Vector2(-14,7),Vector2(-15,16),Color("fff8dd"),4)
	draw_set_transform(Vector2.ZERO)

func snack_tick(dt):
	if snack<0: return
	var before=snack
	snack+=dt
	if snack>=.72: goal=seat
	if before<1.5 and snack>=1.5:
		if reject!="":
			speak(reject)
			snack=-1
			return
		speak("我自己拿！")
	if before<2.2 and snack>=2.2: speak("啊呜……")
	if snack>=3.85:
		snack=-1
		if perform("feed",{"food":food_kind}):
			burst(foot-Vector2(0,121))
			speak("吃饱啦！一起相处了 %d 次。"%int(d.care))
var shown = false
var last_stage = 0
var memory=4
var d: Dictionary:
	get: return host.game.data
var e: Dictionary:
	get: return d.echo

func picture(key):
	var im = Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+key+".png")) != OK:
		push_error(key)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func setup(owner_node):
	host = owner_node
	mint = picture("mint")
	gifts = picture("gifts")
	atlas = picture("atlas")
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	body = host.ui.root.theme.default_font
	title = host.title_font
	size = Vector2(1280,800)
	fit()
	get_parent().resized.connect(fit)
	add_child(entry)
	entry.position = Vector2(470,457)
	entry.size = Vector2(340,56)
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.max_length = 12
	entry.add_theme_font_size_override("font_size",25)
	entry.text = "小满"
	entry.text_submitted.connect(func(_s):
		entry.release_focus()
		cursor="adopt")
	entry.hide()
	last_stage = d.garden.wild
	if d.created:
		speak("回来啦！今天想去哪儿？")
	if host.game.load_notice != "": speak(host.game.load_notice)

func fit():
	var factor=minf(get_parent().size.x/size.x,get_parent().size.y/size.y)
	scale = Vector2.ONE*factor
	position=(get_parent().size-size*factor)*.5

func speak(s):
	lines = s
	life = 4.5

func perform(key,args={}):
	if host._act(key,args): return true
	speak(host.ui.speech.text)
	return false

func change(place):
	room = place
	panel = ""
	foot = Vector2(618 if room=="home" else 470,652)
	goal = foot
	idle = 0
	host.chimes.location = room
	host.chimes.ring(440)
	speak({"garden":"来，把三粒种子种在一起。" if d.garden.wild==0 else "去看看我们的花吧。","square":"是小灰！去跟它打个招呼吧。" if not e.met else "广场的灯，照得见我们的窗。","home":"到家啦。"}[room])

func burst(p):
	jump = .85
	for i in 12:
		sparks.append([p+Vector2.from_angle(i*TAU/12)*68,Vector2.from_angle(i*TAU/12)*randf_range(70,165),.86])

func _process(delta):
	if not visible or suspended: return
	snack_tick(delta)
	if washing>=0:
		washing+=delta
		if washing>=2.16:
			washing=-1
			if perform("wash"):
				burst(foot-Vector2(0,145))
				speak("擦干净啦，连铃铛也亮了。")
	if held.begins_with("water"): watering_time+=delta
	if panel=="dock": pier.tick(self,delta)
	if panel=="duet": duet.update(delta,host.chimes)
	if not host.world.still: t += delta
	life -= delta
	jump = maxf(0,jump-delta)
	idle += delta
	if d.created and not e.seen and e.phase=="returned" and not shown and panel in ["","travel"] and round_id<0 and not carry and snack<0 and washing<0:
		choice = Echo.ROUTES.find(e.core)
		panel = "post"
		shown = true
		host.chimes.ring(987.77)
	if e.phase=="flying": shown=false
	if last_stage != d.garden.wild:
		last_stage = d.garden.wild
		wet.clear()
		if room=="garden":
			burst(Vector2(785,531))
			speak(["","种牌立好了。","按住水珠，金圈满了再松手。","花苞鼓起来了！","闻到了吗？花开了！"][int(last_stage)])
	if round_id>=0:
		age += delta
		var speed = (1.54-round_id*.046) if wind else 1.95 - round_id*.14
		star = Vector2(targets[round_id]+sin(age*3.2+round_id)*(106 if wind else 60),92+536*age/speed)
		if age>=speed:
			if absf(star.x-foot.x)<91:
				hits+=1
				streak+=1
				record=maxi(record,streak)
				burst(star-Vector2(0,100))
				host.chimes.ring(440*pow(2,hits/6.0))
			else: streak=0
			round_id+=1
			age=0
			if round_id==(15 if wind else 5):
				round_id=-1
				if wind:
					if perform("echo_wind",{"score":record}): panel="score"
				elif perform("game",{"hits":hits}): panel="score"
	elif idle>9 and idle<10 and panel=="" and d.created and not host.world.still:
		goal.x = (799 if room=="home" else 634) if foot.x<600 else 418
		idle=11
	foot = foot.move_toward(goal,delta*(950 if round_id>=0 else 382))
	for s in sparks:
		s[0]+=s[1]*delta
		s[1].y+=130*delta
		s[2]-=delta
	while not sparks.is_empty() and sparks[0][2]<=0: sparks.pop_front()
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		held=""
		carry=false
		suspended=true
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: suspended=false

func _input(event):
	if not visible or suspended or not event is InputEventKey or not event.pressed: return
	if event.echo and (round_id<0 or event.keycode not in [KEY_LEFT,KEY_RIGHT]): return
	if washing>=0:
		if event.keycode==KEY_ESCAPE:
			washing=-1
			speak("毛巾先放这儿。")
		return
	if snack>=0:
		if event.keycode==KEY_ESCAPE:
			snack=-1
			goal=foot
			speak("留到下一次吧。")
		return
	if entry.has_focus() and event.keycode==KEY_TAB:
		entry.release_focus()
		cursor="name_input"
	elif entry.has_focus() and event.keycode!=KEY_ESCAPE: return
	if event.keycode==KEY_H and room=="home" and panel=="" and round_id<0 and d.created and d.square.home!="":
		action("port")
		get_viewport().set_input_as_handled()
		return
	if round_id>=0 and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		goal.x=clampf(goal.x+(-108 if event.keycode==KEY_LEFT else 108),232,1048)
		get_viewport().set_input_as_handled()
		return
	if event.keycode in [KEY_TAB,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP,KEY_ENTER,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		if zones.is_empty(): return
		var keys=zones.keys()
		if event.keycode in [KEY_ENTER,KEY_SPACE]:
			if cursor in keys:
				var k=cursor
				cursor=""
				held=""
				if k=="food":
					offer_snack()
				else: action(k)
			else: cursor=keys[0]
		else:
			var reverse=event.shift_pressed or event.keycode in [KEY_LEFT,KEY_UP]
			cursor=keys[posmod(keys.find(cursor)+(-1 if reverse else 1),keys.size())] if cursor in keys else keys[-1 if reverse else 0]
		return
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		round_id=-1
		carry=false
		action("close")

func _gui_input(event):
	if snack>=0 or washing>=0:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			if zones.has("desktop") and zones.desktop.has_point(event.position):
				get_tree().quit()
			elif zones.has("cancel_care") and zones.cancel_care.has_point(event.position):
				snack=-1
				washing=-1
				goal=foot
				speak("先收好，等会儿再说。")
		return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	if suspended: return
	pointer=event.position
	if held.begins_with("water") and (not zones.has(held) or not zones[held].has_point(pointer)): held=""
	var key=""
	for k in zones:
		if zones[k].has_point(pointer): key=k
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if key!="" else CURSOR_ARROW
	if round_id>=0 and pointer.y>80:
		goal.x=clampf(pointer.x,232,1048)
		goal.y=653
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		cursor=""
		if not event.pressed:
			var before=held
			held=""
			if before.begins_with("water") and watering_time<.55:
				speak("按住水珠，等金圈绕完再松手。")
				return
			if before!="" and before==key:
				action(key)
				return
			if carry:
				carry=false
				if key=="food" or (pointer-foot+Vector2(0,104)).length()<160: offer_snack()
				else: speak("点一下果冻就可以啦。")
			return
		idle=0
		# Keep the food hit zone until release, even when both arrive in one frame.
		if key=="food":
			carry=true
			held=""
		elif key!="":
			held=key
			watering_time=0
		elif panel=="post": speak("再靠近一点，仔细看画里。")
		elif panel=="" and round_id<0 and d.created:
			goal=Vector2(clampf(pointer.x,352 if room=="home" else 180,967 if room=="home" else 695),clampf(pointer.y,606,685))
			life=0

func action(key):
	zones.clear()
	if key=="desktop":
		get_tree().quit()
		return
	if panel=="dock" or key=="port":
		pier.input(self,key)
		queue_redraw()
		return
	if key=="play" and host.world.still:
		panel="calm"
		calm_hits=0
		return
	if key=="catch":
		host.chimes.ring([392,440,523,587,659][calm_hits])
		calm_hits+=1
		if calm_hits==5:
			panel=""
			if perform("calm_game"): speak("慢慢点亮的五颗星，也有自己的歌。")
		return
	if key=="hook":
		change("square")
		return
	if key=="soil":
		action("plant")
		return
	if key=="resident":
		action("friend")
		return
	if key=="take":
		action("hang")
		return
	if key=="skyview":
		host.journey.sky()
		return
	if key.begins_with("memory"):
		memory=int(key.right(1))
		host.chimes.ring([293.66,329.63,392.0,440.0,587.33][memory])
		return
	if key.begins_with("piece"):
		material_pick=key.substr(5)
		return
	if panel=="ferry":
		ferry.input(self,"leave" if key=="close" else key)
		queue_redraw()
		return
	if key=="ferry":
		if room!="home": change("home")
		panel="ferry"
		ferry.open(self)
		return
	var route = Echo.ROUTES[choice]
	match key:
		"close":
			round_id=-1
			if panel=="post" and not e.seen and e.core==route and not perform("echo_read"): return
			panel=""
			entry.hide()
			life=0
		"games":
			panel="games"
			life=0
		"care":
			panel="care"
			life=0
		"wipe":
			panel=""
			if host.game.wellness(host._now()).clean==100:
				speak("脸已经干净啦。")
				return
			washing=0
			goal=foot
			jump=0
			speak("先擦擦耳朵后面……")
		"snack":
			panel=""
			offer_snack()
		"stroke":
			panel=""
			action("pet")
		"import":
			host._choose_legacy()
			var picker=host.ui.root.get_child(-1)
			picker.dir_selected.connect(func(_path): speak(host.ui.speech.text))
		"sound": host._sound_toggle()
		"motion": host._motion_toggle()
		"pet":
			goal=foot
			if not d.created:
				panel="name"
				entry.show()
				entry.grab_focus()
				entry.select_all()
			elif perform("pet"):
				burst(foot-Vector2(0,154))
				speak(["再揉一下，左边也要。","嘘，听见围巾里的铃铛了吗？","你手心好暖。","要不要去窗边放一颗微光？"][int(d.care)%4])
		"adopt":
			if perform("create",{"name":entry.text,"color":host.COLORS[fur],"interest":route}):
				entry.hide()
				panel=""
				burst(foot-Vector2(0,124))
				speak("我叫%s！想尝尝草莓果冻。"%d.name)
		"name_input":
			entry.grab_focus()
			entry.select_all()
		"home","garden","square": change(key)
		"food": offer_snack()
		"play","wind":
			wind=key=="wind"
			streak=0
			record=0
			targets.clear()
			var x=640
			for i in 15:
				x=clampi(x+randi_range(190,394)*(1 if x<640 else -1),331,949)
				targets.append(x)
			panel=""
			round_id=0
			age=0
			hits=0
			goal=Vector2(640,653)
			life=0
		"book": panel="book"
		"duet":
			panel="duet"
			duet.start()
		"song":
			burst(Vector2(977,351))
			for i in e.secrets:
				host.chimes.ring(duet.NOTES[Echo.ROUTES.find(i)])
				await get_tree().create_timer(.28).timeout
		"travel":
			choice=Echo.ROUTES.find(e.route if e.phase in ["paused","flying"] else Echo.propose(d).route)
			panel="travel"
		"go","resume","pause","cancel","decline":
			if perform("echo_"+key,{"route":route}):
				if key=="go": shown=false
				panel=""
				speak({"go":"微光出发啦！我们一起等它。","pause":"微光停下来等你了。","resume":"它又飞起来了！","cancel":"微光回来了，没带走任何东西。","decline":"那我们就留在家里吧。"}[key])
		"prefer":
			if perform("echo_interest",{"route":route}): speak("记住了，你喜欢"+Echo.PLACE[route]+"。")
		"secret","pin":
			if perform("echo_pin",{"route":route}):
				if not e.seen and e.core==route: perform("echo_read")
				change("home")
				burst(Vector2(312,432))
				speak("三个音都找到了，来窗边合奏吧！" if e.secrets.size()==3 else GIFTS[choice])
		"plant":
			if perform("garden_press" if d.garden.wild==4 else "garden_tend"):
				goal=Vector2(553,652)
				life=0
		"friend":
			material_pick=""
			if not e.met: perform("echo_meet")
			if e.met: panel="friend"
		"lamp":
			if perform("square_resident",{"mode":"companion" if material_pick=="" else "player","piece":material_pick}):
				panel=""
				burst(Vector2(800,475))
				speak("一起点亮啦！带回去挂在窗边吧。")
		"hang":
			if perform("square_home"): change("home")
		"letter": panel="letter"
		"music","flower":
			if perform("echo_letter",{"answer":"music" if key=="music" else "garden"}):
				panel=""
				speak("隔着雾，也认得我们家的窗了。")
		_:
			var i=int(key.right(1))
			if key.begins_with("fur"): fur=i
			if key.begins_with("note"):
				duet.play(i,host.chimes)
				if duet.score==3 and not e.get("song",false) and not perform("echo_song"): duet.message="保存失败，请检查存档目录。"
			if key.begins_with("pick"): choice=i
			if key.begins_with("card"):
				choice=i
				panel="post"
			if key.begins_with("water") and i not in wet:
				wet.append(i)
				burst(pointer)
				host.chimes.ring(550+i*110)
				if wet.size()==3 and not perform("garden_water"): wet.clear()
	queue_redraw()

func box(r,bg,edge=Color.TRANSPARENT,radius=16):
	var style=StyleBoxFlat.new()
	style.bg_color=bg
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.border_color=edge
	style.shadow_size=5
	style.shadow_offset=Vector2(0,3)
	style.shadow_color=Color("200e1f45")
	draw_style_box(style,r)

func text(s,x,y,fs=20,c=PAPER,w=450,heading=false):
	var f=title if heading else body
	while fs>12 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w: fs-=1
	draw_string(f,Vector2(x-w*.5,y+fs*.35),s,HORIZONTAL_ALIGNMENT_CENTER,w,fs,c)

func pill(key,s,x,y,w=134,bg=WOOD,c=PAPER,h=46):
	var r=Rect2(x-w*.5,y-h*.5,w,h)
	var hover=r.has_point(pointer) and key!=""
	if key!="": zones[key]=r
	box(r,bg.lightened(.13) if hover else bg,GOLD if hover else Color("dcac6c"),h/2)
	text(s,x,y,19,c,w-17)

func art(i,r):
	var half=atlas.get_width()*.5
	draw_texture_rect_region(atlas,r,Rect2(Vector2(i%2,i/2)*half+Vector2.ONE*3,Vector2.ONE*(half-6)))

func icon(i,p,sz):
	var points=[Vector2(735,789),Vector2(943,789),Vector2(1146,789),Vector2(735,1040),Vector2(943,1040),Vector2(1146,1040)]
	draw_texture_rect_region(atlas,Rect2(p-Vector2.ONE*sz*.5,Vector2.ONE*sz),Rect2((points[i]-Vector2(100,100))*atlas.get_width()/1254.0,Vector2.ONE*200*atlas.get_width()/1254.0))

func glow(p,r):
	if r<1.15: return
	for n in [3,2,1]: draw_circle(p,r*n,Color(1,.66,.19,.085))
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2(.28,-.28)*r,p+Vector2.RIGHT*r,p+Vector2(.28,.28)*r,p+Vector2.DOWN*r,p+Vector2(-.28,.28)*r,p+Vector2.LEFT*r,p+Vector2(-.28,-.28)*r]),Color("fff2a5"))

func gift(i,p,sz):
	var top=0 if i<3 else 447
	var height=438 if i<3 else 563
	var rect=Rect2(i%3*512+3,top,506,height)
	draw_texture_rect_region(gifts,Rect2(p.x-sz*.5,p.y-sz*height/506,sz,sz*height/506),rect)

func coat():
	var tint=Color.from_string(d.color,Color("90baa7")) if d.created else Color(host.COLORS[fur])
	var key=tint.to_html(false)
	if key=="90baa7": return mint
	if not palettes.has(key):
		# Reuse the legacy colour choice on the new coat, keeping the scarf and face intact.
		var im=mint.get_image()
		im.clear_mipmaps()
		for y in im.get_height():
			for x in im.get_width():
				var px=im.get_pixel(x,y)
				if px.a>.05 and px.g>px.r*1.015 and px.g>px.b*.96 and px.h>.19 and px.h<.56:
					im.set_pixel(x,y,Color.from_hsv(tint.h,minf(.78,px.s*.85+tint.s*.44),px.v,px.a))
		im.generate_mipmaps()
		palettes[key]=ImageTexture.create_from_image(im)
	return palettes[key]

func actor(p,i,sz,flip=false):
	var offsets=[459,458,414,440,402,448]
	var factor=sz/512.0
	draw_set_transform(p,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(coat(),Rect2(-sz*.5,-offsets[i]*factor,sz,sz),Rect2(Vector2(i%3,i/3)*mint.get_width()/3.0,Vector2.ONE*mint.get_width()/3.0))
	if d.created and d.form in ["leaf","star"]:
		host.world.sprites.draw(self,33 if d.form=="leaf" else 34,Vector2(sz*.21,-sz*.46),sz*.25)
	draw_set_transform(Vector2.ZERO)

func _draw():
	_paint()
	if cursor in zones: draw_rect(zones[cursor].grow(3),Color("fff886"),false,4)

func _paint():
	if host==null: return
	if panel=="dock":
		pier.render(self)
		return
	if panel=="ferry":
		ferry.render(self)
		return
	zones.clear()
	draw_texture_rect(host.world.art[room],Rect2(Vector2.ZERO,size),false)
	for i in 32:
		var p=Vector2(fmod(193*i+17*t,1280),120+fmod(i*151,524)+18*sin(i+t))
		glow(p,2.1+1.45*sin(t*2+i))
	if d.created and round_id<0: objects()
	var running=foot.distance_to(goal)>2
	var asleep=idle>19 and panel=="" and round_id<0
	var frame=3+int(t*7)%2 if running else (1 if asleep else (5 if not d.created or (d.echo.best==5 and idle>5) else 0))
	var lift=absf(sin(t*10))*12 if running else 0.0
	if jump>0 and not host.world.still:
		frame=2
		lift=sin(jump*PI/.85)*56
	draw_set_transform(foot,0,Vector2(1,.21))
	for i in 4: draw_circle(Vector2.ZERO,92-i*9,Color("31112a36"))
	draw_set_transform(Vector2.ZERO)
	if snack>=2.2 and not host.world.still: lift=absf(sin(snack*10))*7
	actor(foot-Vector2(0,lift),frame,(250 if not running else 224)+sin(t*2.7)*3,goal.x<foot.x)
	if washing>=0:
		for i in 11:
			var a=fmod(washing*.6+i*.27,1)
			var spot=foot+Vector2(73*sin(i*10+a),-72-a*161)
			draw_circle(spot,6+i%4*3,Color("7adbd88a"))
			draw_arc(spot,6+i%4*3,0,TAU,24,PAPER,2,true)
		var towel=foot+Vector2(54*sin(washing*7),-116+12*cos(washing*7))
		box(Rect2(towel-Vector2(33,15),Vector2(66,39)),Color("c1eee2"),INK,12)
		draw_line(towel-Vector2(24,4),towel+Vector2(24,-4),TEAL,3)
	if snack>=0:
		var bite=clampf((snack-2.18)/1.67,0,1)
		var grab=smoothstep(1.48,2.2,snack)
		var p=dish.lerp(foot-Vector2(-11,96+lift+13*bite),grab)
		pudding(p,(75-16*grab)*(1-bite),food_kind=="谷物")
		if bite>0:
			for side in [-1,1]: draw_circle(p+Vector2(side*18,16),10,Color("f9e4bf"))
	if asleep: text("z  Z",foot.x+90,foot.y-184,28)
	if round_id<0 and not (room=="garden" and foot.x>720): zones.pet=Rect2(foot.x-102,foot.y-221,204,226)
	if host.game.newer:
		zones.clear()
		pill("",host.game.load_notice,640,715,879)
		return
	if not d.created:
		pill("import","带回旧伙伴",1164,54,164)
		if panel=="" and OS.get_environment("LINGBAN_HOUSE")=="1": pill("desktop","回桌面  F10",125,54,166)
		pill("pet","点点我，带我回家",630,723,234,TEAL,PAPER,55)
		draw_string_outline(title,Vector2(57,183),"灵 伴",HORIZONTAL_ALIGNMENT_CENTER,298,77,8,INK)
		text("灵 伴",206,156,77,PAPER,298,true)
		box(Rect2(62,202,288,43),Color("2a1515db"))
		text("浮 光 岛    ·    萤 火 来 信",206,223,19,GOLD)
	elif round_id>=0:
		zones.clear()
		draw_rect(Rect2(0,0,1280,800),Color("170e332f"))
		var progress = "%d / %d 颗   已接 %d" % [round_id+1,15 if wind else 5,hits]
		pill("",progress+("   连击 %d"%streak if wind else "   鼠标或方向键"),640,54,432)
		pill("close","结束",1190,54,108)
		if wind:
			var landing=targets[round_id]+sin((1.54-round_id*.046)*3.2+round_id)*106
			draw_arc(Vector2(landing,644),32,0,TAU,40,GOLD,3,true)
			if round_id<14: text("下一颗   "+("往左" if targets[round_id+1]<landing else "往右"),640,746,22)
		for i in 6: glow(star-Vector2(i*3,i*12),8-i)
		glow(star,27)
		draw_circle(star,13,Color.WHITE)
	else:
		pill("",d.name+"   ·   "+{"home":"窗边小屋","garden":"野花角","square":"萤灯广场"}[room],152,51,250)
		if room=="home":
			var v=e.get("tide",{"route":[],"wish":""})
			pill("ferry","雾渡   ·   %d / 6"%v.route.size(),393,51,174,TEAL)
			if v.wish!="":
				for i in (2 if v.wish=="ask" else 1):
					var x=750+int(75*sin(t*.63)) if v.wish=="boat" or i==1 else 831
					host.world.sprites.draw(self,21,Vector2(x,405+3*sin(t*2)),69)
		pill("sound","有声" if host.chimes.enabled else "静音",969,51,88)
		pill("motion","静景" if host.world.still else "动态",1068,51,88)
		pill("games","更多玩法",1190,51,128)
		var keys=["food","play","garden","square","book","home"]
		var labels=["吃饱了" if host.game.full(host._now()) else "喂果冻","点星星" if host.world.still else "接星星","花园","广场","图册","小屋"]
		if room!="home" and panel=="" and OS.get_environment("LINGBAN_HOUSE")=="1": pill("desktop","回桌面  F10",405,51,166)
		if room=="home":
			pill("care","照料  ·  "+host.game.wellness(host._now()).name,574,51,165,TEAL)
			if panel=="" and OS.get_environment("LINGBAN_HOUSE")=="1": pill("desktop","回桌面  F10",777,51,166)
		box(Rect2(350,697,580,95),WOOD,Color("c3955f"),28)
		for i in 6:
			var x=410+i*92
			var r=Rect2(x-44,698,88,93)
			var over=r.has_point(pointer)
			zones[keys[i]]=r
			icon(i,Vector2(x,730-5*int(over)),59)
			text(labels[i],x,772,17,GOLD if over or room==keys[i] else PAPER,86)
		var caption="放飞微光"
		if e.phase=="flying": caption="归来还有 %d 秒"%maxi(0,ceili(e.due-host._now()))
		if e.phase=="paused": caption="微光已暂停"
		pill("travel",caption,809 if room=="home" else 641,169 if room=="home" else 51,173,TEAL)
		if room=="home": glow(Vector2(809,206+sin(t*3)*4),9)
	if life>0 and panel=="" and not carry and round_id<0:
		var width=clampf(lines.length()*19+44,160,495)
		pill("",lines,clampf(foot.x,width*.5+10,1270-width*.5),foot.y-259,width,PAPER,INK,49)
	if room=="home" and d.created and d.square.home!="" and round_id<0: pier.window(self)
	if snack>=0 or washing>=0:
		var desk=zones.get("desktop")
		zones.clear()
		if desk!=null: zones.desktop=desk
		pill("cancel_care","收起毛巾" if washing>=0 else "收起点心",1084,731,168)
	if carry: pudding(pointer,55)
	if not host.world.still:
		for s in sparks: glow(s[0],s[2]*9)
	if panel!="": overlay()

func objects():
	var sprites=host.world.sprites
	if room=="home":
		if e.secrets.size()==3:
			pill("duet","窗边合奏",263,330,155,TEAL)
		if e.get("song",false):
			glow(Vector2(968,353),18+3*sin(t*3))
			zones.song=Rect2(935,322,62,65)
		if e.pin!="":
			box(Rect2(194,378,128,140),PAPER,INK,4)
			art(Echo.ROUTES.find(e.pin),Rect2(201,385,114,114))
			zones["card"+str(Echo.ROUTES.find(e.pin))]=Rect2(194,378,128,140)
		if d.garden.round>0: gift(3,Vector2(370,467),78)
		if d.square.home=="":
			sprites.draw(self,24,Vector2(1074,311),127)
			pill("hook","去广场取灯" if d.square.lamps.size() else "找小灰做灯",1060,346,170)
			zones.hook=Rect2(971,192,186,181)
		else:
			zones.skyview=Rect2(1018,176,123,139)
			draw_line(Vector2(1035,189),Vector2(1035,250),INK,6)
			sprites.draw(self,20+int(t*3)%4,Vector2(1074,311),156)
			pill("letter","阿澄来信" if e.letter=="" else "换窗饰",1068,348)
			if e.letter=="garden": gift(3,Vector2(909,456),94)
			if e.letter=="music": gift(4,Vector2(742,226),120)
		if d.games>0:
			for i in int(e.best): glow(Vector2(745+i*51,274+sin(i*1.5)*26),8)
	elif room=="garden":
		var stage=int(d.garden.wild)
		for i in 3:
			var p=[Vector2(860,610),Vector2(940,630),Vector2(997,589)][i]
			if stage>0: gift(stage-1,p,97 if stage>2 else 80)
			if stage==2 and d.garden.plan.is_empty():
				if i not in wet:
					zones["water"+str(i)]=Rect2(p.x-31,p.y-106,62,109)
					var drop=p-Vector2(0,86+sin(t*3+i)*5)
					if held=="water"+str(i):
						draw_arc(drop,24,-PI/2,-PI/2+TAU*minf(1,watering_time/.55),36,GOLD,5,true)
					draw_circle(drop,14,TEAL)
					draw_circle(drop,11,Color("65ddea"))
					draw_circle(drop-Vector2(3,4),4,Color.WHITE)
				else: glow(p-Vector2(0,78),12)
		if not d.garden.plan.is_empty(): pill("","照料中  %d 秒"%maxi(0,ceili(d.garden.plan.due-host._now())),830,420,192)
		elif stage!=2: pill("plant",["种下野花","唤醒种子","","轻碰花苞","摘一朵带回家"][stage],830,435,186,TEAL)
		if stage!=2 and d.garden.plan.is_empty(): zones.soil=Rect2(795,502,265,147)
	else:
		gift(5,Vector2(816,625),185)
		if not host.journey.resident_done(): zones.resident=Rect2(737,455,170,169)
		if d.square.lamps.size() and d.square.home!=d.square.lamps.back().id:
			zones.take=Rect2(915,463,138,153)
			sprites.draw(self,21,Vector2(983,597),151)
			pill("hang","把灯带回去",970,377,171,TEAL)
		if not host.journey.resident_done(): pill("friend","和小灰合灯" if e.met else "认识小灰",816,423,160,TEAL)
		else:
			sprites.draw(self,20+int(t*3)%4,Vector2(983,597),151)
			if d.square.home==d.square.lamps.back().id: pill("home","回家看灯",917,414)

func overlay():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("140c21a3"))
	var route=Echo.ROUTES[choice]
	var place=Echo.PLACE[route]
	var busy=e.phase in ["flying","paused"]
	if panel=="care":
		var w=host.game.wellness(host._now())
		box(Rect2(253,127,774,546),PAPER,GOLD,24)
		text("照料手记   ·   "+w.name,640,194,34,INK,486,true)
		pill("close","回小屋",920,181,132)
		actor(Vector2(446,493),2 if w.joy>=85 else 0,234)
		for i in 3:
			var y=296+i*65
			text(["饱腹","清洁","心情"][i],625,y,22,INK,96)
			text(["刚吃饱" if w.full else "可以吃点心","%d / 100"%w.clean,w.mood][i],819,y,24,TEAL,228)
			draw_line(Vector2(578,y+30),Vector2(923,y+30),Color("e1c39b"),2)
		text("相处 %d 次     ·     "%int(d.care)+("下次试试"+w.next if w.stage<2 else w.next),640,522,21,INK,680)
		pill("stroke","摸摸头",417,599,174,TEAL)
		pill("snack","吃饱了" if w.full else "喂果冻",640,599,174,WOOD if w.full else TEAL)
		pill("wipe","已经干净" if w.clean==100 else "洗洗脸",863,599,174,WOOD if w.clean==100 else TEAL)
	elif panel=="games":
		box(Rect2(248,99,784,602),PAPER,GOLD,26)
		text("浮光岛  ·  更多玩法",640,168,38,INK,570,true)
		pill("close","返回",944,154,112)
		var games=[
			["play","点星星" if host.world.still else "接星星","按顺序点亮五颗星，不计时" if host.world.still else "左右移动，接住五颗落星"],
			["wind","风中追光","跟着风找落点，挑战十五连击"],
			["ferry","雾渡","转动镜子，为雾中的船引路"]]
		if e.secrets.size()==3: games.append(["duet","窗边合奏","听铃声、看亮光，依次弹回旋律"])
		for i in games.size():
			var y=275+104*i
			var row=games[i]
			box(Rect2(306,y-43,668,86),Color("f0deb9"),Color("d7b784"),18)
			var emblem=Vector2(364,y)
			draw_circle(emblem,31,INK)
			match i:
				0:
					glow(emblem,17)
					draw_arc(emblem,22,.24,2.2,24,GOLD,2,true)
				1:
					for j in 3:
						draw_line(emblem+Vector2(-20,-8+j*8),emblem+Vector2(4-j*4,-8+j*8),GOLD,3,true)
					glow(emblem+Vector2(12,-5),11)
				2:
					draw_polyline(PackedVector2Array([emblem+Vector2(-21,14),emblem+Vector2(3,14),emblem+Vector2(3,-13)]),GOLD,3,true)
					draw_line(emblem+Vector2(-6,4),emblem+Vector2(12,22),PAPER,4,true)
					glow(emblem+Vector2(3,-13),9)
				3:
					text("♪",364,y,36,GOLD,65)
			text(row[2],600,y,21,INK,380)
			pill(row[0],row[1],867,y,160,TEAL,PAPER,51)
			zones[row[0]]=Rect2(306,y-43,668,86)
		if games.size()==3: text("收齐三段回音，窗边就能合奏了。",640,605,20,TEAL)
	elif panel=="stars":
		box(Rect2(169,99,942,610),INK,GOLD,24)
		pill("close","回小屋",1010,157,132)
		text("回声星图",640,170,36,PAPER,480,true)
		var lines_map=["第一次见面，你给我取名叫"+d.name+"。","第一场接住了 %d 颗星。"%e.first if e.first>=0 else "还没去接过星星呢。","还记得第一次开花吗？" if d.garden.wild==4 or d.garden.round>0 else "野花角等我们去浇水。",Echo.FOUND.get(e.core,"等你愿意了，我们再出发。"),"窗边的灯还亮着。"]
		for lamp in d.square.lamps:
			if lamp.id==d.square.home: lines_map[4]=" 与 ".join(lamp.names)+" · "+host.Square.PIECES[lamp.pieces[0]]+" 配 "+host.Square.PIECES[lamp.pieces[1]]
		if not d.harbor.events.is_empty() and d.harbor.events.back().visited: lines_map[4]+="   ·   "+host.State.Harbor.LABEL[d.harbor.last_route]
		var prev=Vector2.ZERO
		for i in 5:
			var pos=Vector2(306+i*168,328+64*cos(i*2))
			if i>0: draw_dashed_line(prev,pos,Color("89afaa"),2,7)
			prev=pos
			glow(pos,31 if memory==i else 14)
			pill("memory"+str(i),["窗","光","花","路","灯"][i],pos.x,pos.y+73,85,TEAL if memory==i else WOOD)
			zones["memory"+str(i)]=Rect2(pos-Vector2(58,46),Vector2(116,150))
		text(lines_map[memory],640,574,24,GOLD,870)
		text("轻触星星，弹一遍我们的旅程。",640,646,18,PAPER)
	elif panel=="calm":
		pill("close","结束",1180,52)
		text("依次点亮五颗星   ·   不计时",640,150,29,PAPER)
		for i in 5:
			var p=Vector2(218+211*i,383+sin(i*2)*87)
			if i==calm_hits: zones.catch=Rect2(p-Vector2.ONE*65,Vector2.ONE*130)
			if i<=calm_hits: glow(p,26)
			draw_arc(p,48,0,TAU,48,GOLD if i<=calm_hits else PAPER,3,true)
			text(str(i+1),p.x,p.y+74)
	elif panel=="duet":
		box(Rect2(169,99,942,610),PAPER,GOLD,24)
		text("窗边合奏   ·   %d / 3"%duet.score,640,165,35,INK,550,true)
		text(duet.message,640,232,21,TEAL,788)
		pill("close","合上",1032,149,99)
		for i in 3:
			var r=Rect2(229+i*282,282,258,258)
			box(r.grow(8),GOLD if duet.lit==i else INK,INK,9)
			art(i,r)
			if duet.lit!=i: draw_rect(r,Color("140a287c"))
			else: glow(r.get_center(),34)
			zones["note"+str(i)]=r
			text(["叶","月","铃"][i],r.get_center().x,576,22,INK)
		if duet.score==3: pill("duet","再弹一首",640,645,163,TEAL)
		else:
			for i in duet.phrase.size(): draw_circle(Vector2(640+(i-(duet.phrase.size()-1)*.5)*44,644),9,TEAL if i<duet.cursor else Color("d9b686"))
	elif panel=="post":
		box(Rect2(172,103,936,594),PAPER,GOLD,15)
		var photo=Rect2(194,125,550,550)
		art(choice,photo)
		text("浮 光 岛 邮 局     /     0%d"%(choice+1),920,205,18,TEAL)
		text(place,920,279,45,INK,305,true)
		var story=Echo.FOUND[route].replace("。","。\n").split("\n",false)
		for i in story.size(): text(story[i],920,353+i*34,20,INK,305)
		if route in e.secrets:
			text(GIFTS[choice],920,511,19,TEAL,303)
			pill("pin","摆回书桌",920,598,172,TEAL)
		else:
			text("画中藏着一份礼物",920,496,22,TEAL)
			text(HINTS[choice],920,548,18,INK,309)
			var center=photo.position+POINTS[choice]*photo.size
			zones.secret=Rect2(center-Vector2(78,74),Vector2(156,148))
			if idle>6 or zones.secret.has_point(pointer) or (life>0 and "仔细看" in lines): glow(center,10+sin(t*3)*3)
		pill("close","收好",1031,151,96)
	elif panel in ["travel","book"]:
		box(Rect2(169,99,942,610),PAPER,GOLD,24)
		var book=panel=="book"
		text("旅途图册    %d / 3"%e.cards.size() if book else ("微光在路上" if busy else "让微光去哪儿？"),640,160,38,INK,600,true)
		pill("close","合上",1032,149,99)
		text("每幅画里藏着一个音，集齐三个就能在窗边合奏。" if book else (e.why if busy else Echo.propose(d).why),640,218,20,TEAL,862)
		for i in 3:
			var r=Rect2(229+i*282,260,258,258)
			var k=Echo.ROUTES[i]
			var locked=book and k not in e.cards
			box(r.grow(6),TEAL if i==choice and not book else Color("d5b682"),Color.TRANSPARENT,5)
			art(i,r)
			if locked or (busy and not book and i!=choice):
				draw_rect(r,Color("251a30c9"))
				if locked: text("等待来信",r.get_center().x,385)
			elif book or not busy: zones[("card" if book else "pick")+str(i)]=r.grow(4).expand(r.end+Vector2(0,49))
			text(("已找到  ·  " if book and k in e.secrets else ("选中  ·  " if not book and i==choice else ""))+Echo.PLACE[k],r.get_center().x,553,20,INK)
		if book:
			text("接星纪录   %d / 5       花笺   %d      画中秘密   %d / 3"%[e.best,d.garden.round,e.secrets.size()],528,636,20,INK,540)
			pill("travel","去放微光",924,636,189,TEAL)
		elif busy:
			pill("pause" if e.phase=="flying" else "resume","暂停" if e.phase=="flying" else "继续这一趟",504,636,205,TEAL)
			pill("cancel","撤销这一次",773,636,205)
		else:
			pill("decline","今天不去",322,630,159)
			pill("prefer","记住我喜欢这里",541,630,199)
			pill("go","只去一次   ·   "+place,860,630,298,TEAL)
			text("45 秒后回来，关掉游戏也能完成这一次。",857,677,15,INK)
	else:
		box(Rect2(350,132,580,542),PAPER,GOLD,24)
		pill("close","返回" if panel in ["name","score"] else "放下",856,180,99)
		if panel=="friend": gift(5,Vector2(640,355),176)
		else: actor(Vector2(640,344),5 if panel!="score" or hits<4 else 2,209)
		if panel=="name":
			text("以后，你想怎么叫我？",640,392,32,INK,526,true)
			zones.name_input=Rect2(entry.position,entry.size)
			for i in 5:
				var p=Vector2(516+62*i,551)
				draw_circle(p,22,INK if fur==i else Color("d9b686"))
				draw_circle(p,18,Color(host.COLORS[i]))
				zones["fur"+str(i)]=Rect2(p-Vector2(25,25),Vector2(50,50))
			pill("adopt","一起住吧",640,618,222,TEAL,PAPER,57)
		elif panel=="score":
			text("接住了 %d 颗星星"%hits,640,401,35,INK,500,true)
			text(("本局连击 %d    历史连击 %d"%[record,e.get("wind",0)] if wind else "试试风中追光？看准落点，连续接住十五颗。"),640,473,20,TEAL)
			pill("play","轻松五颗",517,577,184)
			pill("wind","风中追光",747,577,222,TEAL)
		elif panel=="friend":
			text("小灰给你留了半盏灯",640,401,33,INK,503,true)
			var material=e.core if e.core!="" else e.interest
			if material_pick!="": material=material_pick
			for i in 3:
				var k=Echo.ROUTES[i]
				pill("piece"+k,host.Square.PIECES[k],480+i*160,534,141,TEAL if material==k else WOOD)
			text("我带%s，小灰出%s。一起点亮它吗？"%[host.Square.PIECES[material],host.Square.PIECES[host.Square.other_piece(material)]],640,477,20,TEAL)
			pill("lamp","一起点灯",640,612,211,TEAL)
		elif panel=="letter":
			text("对岸的阿澄寄来一封信",640,394,32,INK,525,true)
			text("我看见你们的灯了。下次起雾的时候，",640,461,20,INK)
			text("让我凭花香，还是铃声认出你的窗？",640,498,20,INK)
			pill("flower","种一盆花",518,589,193,TEAL)
			pill("music","挂一串铃",758,589,193,TEAL)
	if life>0 and ("写入" in lines or "名字" in lines or "记住" in lines or "暂时" in lines): pill("",lines,640,751,550)
