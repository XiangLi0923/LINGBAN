extends RefCounted
const Echo = preload("res://echo.gd")
const Square = preload("res://square.gd")
const Garden = preload("res://garden.gd")
var host
var next: Callable
var ink = Color("275a55")

func build(scene, parent) -> void:
	host = scene
	var u = host.ui
	u.chapter = host._column(parent,5)
	var row = host._row(u.chapter)
	u.chapter_title = host._line(row,"",19,ink,true)
	u.chapter_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var action = host._button(row,"",func(): next.call(),"next_step")
	action.size_flags_horizontal = Control.SIZE_SHRINK_END
	action.add_theme_stylebox_override("normal",host._box(ink,ink,9,11))
	action.add_theme_stylebox_override("hover",host._box(Color("36776b"),ink,9,11))
	for key in ["font_color","font_hover_color","font_focus_color"]:
		action.add_theme_color_override(key,Color("fff2cf"))
	u.chapter_line = host._line(u.chapter,"",15,host.MUTED)

func step(title: String, line: String, text: String, callback: Callable) -> void:
	var u = host.ui
	u.chapter_title.text = title
	u.chapter_line.text = line
	u.next_step.text = text
	u.next_step.disabled = not callback.is_valid()
	next = callback

func refresh() -> void:
	var d: Dictionary = host.game.data
	var e: Dictionary = d.echo
	var g: Dictionary = d.garden
	var u = host.ui
	var page = host.view
	u.chapter.visible = d.created
	u.flight.visible = d.created
	if not d.created:
		return
	u.flight.text = "微光远行" if e.seen else "微光来信"
	if e.phase in ["paused","flying"]:
		var paused = e.phase == "paused"
		var left = ceili(maxf(0,e.due-host._now()))
		step("微光  /  " + Echo.PLACE[e.route],e.why,"已暂停" if paused else "余 %d 秒 · 管理" % left,open)
	elif not e.seen:
		step("来自" + Echo.PLACE[e.core],Echo.FOUND[e.core],"收下回声",read)
	elif page == "journal" and d.square.home == "" and e.phase in ["returned","declined"]:
		step("三  /  回声广场","现在去找小灰吧。我们还缺一片灯材。","去广场",func(): host._page("square"))
	elif page == "journal":
		step("手记  /  说给你听","想换个地方看看？可以告诉我，也可以让我坚持自己的小主意。","偏好与远行",open)
	elif page == "square":
		if not d.square.lamps.is_empty() and d.square.home != d.square.lamps.back().id:
			step("四  /  一盏灯，两扇窗","小灰说，带回去吧。广场上的这点光会留在原地。" if d.square.lamps.back().source == "resident" else "另一座岛寄来的光，有了新的去处。","挂回小屋",home)
		elif not resident_done():
			if not e.met:
				step("三  /  圆台边的陌生人","灰色的小家伙扶住一架空灯，试了好几个方向。","认识小灰",meet)
			else:
				step("四  /  留一面给路","先选一份材料，再看看小灰准备了什么。","预览合灯",workshop)
		else:
			step("回声广场  /  暮色正好","小灰在这里守灯。下次可以把邀请码亲手交给朋友。","回家看看",func(): host._page("home"))
	elif page == "garden" and not g.plan.is_empty():
		step("花园  /  正在发生",Garden.plan_text(g.plan),"稍等片刻",Callable())
	elif page == "garden" and Garden.guest_here(g,host._now()):
		step("花园  /  小灰来访","先陪小灰一会儿吧，种子不会跑掉。","看看小灰",host._greet_guest)
	elif page == "home" and d.care == 0:
		step("一  /  第一声回应","这里就是我们要住的地方吗？我想先看看窗外。","摸摸头",host._touch_companion)
	elif page == "home" and d.games == 0:
		step("一  /  窗边的光点","有颗小星星撞到了玻璃。伸出手试试，接不住也没关系。","一起追光",host._start_game)
	elif g.wild < 4 and g.round == 0:
		if page != "garden":
			step("二  /  会记住脚步的花园","没接住的那几颗光，大概先到花园去了。","推门出去",func(): host._page("garden"))
		elif g.wild == 2:
			step("二  /  三株新芽","按住每一株嫩芽，直到叶尖挂满水珠。","一起浇水",host._start_watering)
		else:
			var index = int(g.wild)
			step("二  /  野花角",["这颗种子想住在阳光先到的地方。","土里有声音。我们蹲下来听听吧。","","水珠里好像藏着一种颜色。"][index],["一起播种","照看新芽","","等花绽放"][index],func(): host._act("garden_tend"))
	elif e.phase == "ready":
		step("三  /  一个小小的分歧" if Echo.propose(d).route != e.interest else "三  /  我有个小念头",Echo.propose(d).why,"听听计划",open)
	elif d.square.home == "":
		step("三  /  木桥那一头","小灰在等一位愿意一起做灯的人。","去回声广场",func(): host._page("square"))
	else:
		step("尾声  /  回家的光","原来，从外面看，我们也有一扇亮着的窗。","翻开手记",func(): host._page("journal"))

func letter() -> void:
	var d = host.game.data
	var box = host._dialog("从对岸来的信    /    本机故事", "把信收好",440)
	var col = host._column(box,12)
	host._line(col,"给亮着灯的那扇窗",22,ink,true)
	host._line(col,"昨晚我划船回家，雾把桥吃掉了。我往前划了三桨，看见一盏小灯。再划三桨，它还在。",16)
	host._line(col,"我想把花和铃铛送给你。挑一样放到窗边吧。要是下回雾再来，我们就有两种办法找到彼此了。",16)
	host._line(col,"阿澄  ·  系统居民，选择只保存在本机",14,host.MUTED)
	for key in ["garden","music"]:
		var current = d.echo.letter == key
		var button = host._button(col,("窗边已有  ·  " if current else "收下  ·  ") + ("一盆野花" if key == "garden" else "一串风铃"),func():
			if host._act("echo_letter",{"answer":key}):
				box.queue_free(), "letter_"+key)
		button.disabled = current
	box.popup_centered()

func sky() -> void:
	var box = host._dialog("回声星图    /    窗里的五颗星","回到小屋",430)
	var col = host._column(box,11)
	var map = preload("res://starlight.gd").new()
	map.setup(host,true)
	col.add_child(map)
	host.ui.stars = map
	map.story = host._line(col,"",16,ink)
	map.story.custom_minimum_size.y = 78
	var row = host._row(col)
	for i in 5:
		host._button(row,["窗","光","花","路","灯"][i],map.play.bind(i))
	host._line(col,"轻点星星，按你的顺序弹一遍这段旅程。",14,host.MUTED)
	map.play(4)
	box.popup_centered()

func home() -> void:
	if host._act("square_home"):
		host._page("home")

func read() -> void:
	if host._act("echo_read"):
		host._page("journal")

func resident_done() -> bool:
	for lamp in host.game.data.square.lamps:
		if lamp.source == "resident":
			return true
	return false

func meet() -> void:
	host._act("echo_meet")

func workshop() -> void:
	if not host.game.data.echo.met:
		meet()
		return
	var args = host._square_options()
	var e = host.game.data.echo
	var p = args.piece if args.mode == "player" else (e.core if e.core != "" else e.interest)
	var other = "gear" if p == "glass" else "glass"
	var box = host._dialog("共鸣工坊    /    小灰 · 系统居民","先放一放",330)
	var col = host._column(box,14)
	host._line(col,Square.PIECES[p] + "   ×   " + Square.PIECES[other],25,ink,true)
	host._line(col,("你挑了第一片灯材。" if args.mode == "player" else ("我用了这次带回的灯芯颜色。" if e.core != "" else "我按你选的兴趣挑了灯材。")) + "小灰把%s递过来，补上另一面。" % Square.PIECES[other])
	host._line(col,{"glass":"水面把两扇窗照成了一对。","leaf":"灯亮时，墙上也长出一片叶子。","gear":"铜丝弯成弧，风有了可以歇脚的地方。"}[p],15,host.MUTED)
	host._button(col,"一起点亮",func():
		if host._act("square_resident",args):
			box.queue_free(),"ignite")
	box.popup_centered()

func select(parent, key: String) -> OptionButton:
	var options = OptionButton.new()
	options.custom_minimum_size.y = 44
	for k in Echo.ROUTES:
		options.add_item(Echo.PLACE[k] + "   /   " + Square.PIECES[k])
	options.select(Echo.ROUTES.find(key))
	parent.add_child(options)
	return options

func open() -> void:
	var d = host.game.data
	var e = d.echo
	var dialog = host._dialog("微光远行    /    只在本机","关上这页",495)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var col = host._column(scroll,11)
	if e.phase in ["flying","paused"]:
		host._line(col,Echo.PLACE[e.route],24,ink,true)
		host._line(col,e.why)
		host._line(col,"这次只观察一处。撤销后不带回新灯芯。暂停时，关掉游戏也不会前进。",15)
		var paused = e.phase == "paused"
		choice(col,dialog,"继续这一次" if paused else "暂停这一次","echo_resume" if paused else "echo_pause")
		choice(col,dialog,"撤销授权","echo_cancel")
	else:
		var wish = Echo.propose(d)
		host._line(col,"我想借一颗微光",23,ink,true)
		host._line(col,wish.why)
		host._line(col,"让它替我去看一眼，只去一次。45 秒后回来，关掉游戏也会在下次打开时结算。不会发消息。",14,host.MUTED)
		var menu = select(col,wish.route)
		host.ui.destination = menu
		host._button(col,"只同意这一次",func():
			if host._act("echo_go",{"route":Echo.ROUTES[menu.selected]}):
				dialog.queue_free(),"approve")
		choice(col,dialog,"这次留在家","echo_decline")
		host._button(col,"把所选地点记作我的偏好",func():
			if host._act("echo_interest",{"route":Echo.ROUTES[menu.selected]}):
				dialog.queue_free())
		host._line(col,"当前偏好  ·  " + Echo.PLACE[e.interest],14,host.MUTED)
	dialog.popup_centered()

func choice(col,dialog,text,kind) -> void:
	host._button(col,text,func():
		if host._act(kind):
			dialog.queue_free(),kind)
