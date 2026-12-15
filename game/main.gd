extends Node

const Echo = preload("res://echo.gd")
var journey = preload("res://journey.gd").new()
var chimes = preload("res://chimes.gd").new()
const Square = preload("res://square.gd")
const State = preload("res://state.gd")
const Garden = preload("res://garden.gd")
const World = preload("res://world.gd")
const Watering = preload("res://watering.gd")
const COLORS = ["#90baa7", "#8ab9c7", "#ddad8a", "#b9aacb", "#d4c680"]
const INK = Color("41372a")
const MUTED = Color("67563e")
const PAPER = Color("faf2dc")
const LINE = Color("b5a37b")
var game = State.new()
var world: Control
var ui: Dictionary = {}
var save_folder = ""
var legacy_hint = ""
var view = "home"
var selected = "wild"
var qa_mode = false
var manual_time = -1.0
var clock_accum = 0.0
var mini: AcceptDialog
var mini_active = false
var mini_phase = 0.0
var mini_value = 0.5
var mini_attempts = 0
var mini_hits = 0
var title_font: Font
var watering_active = false
var watering: Control
var water_dialog: AcceptDialog

func _input(event):
	if OS.get_environment("LINGBAN_HOUSE")=="1" and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F10:
		get_viewport().set_input_as_handled()
		get_tree().quit()

func _ready() -> void:
	qa_mode = "--qa" in OS.get_cmdline_user_args()
	save_folder = OS.get_environment("LINGBAN_DATA_PATH")
	if save_folder.is_empty():
		save_folder = ProjectSettings.globalize_path("user://灵伴存档")
	legacy_hint = OS.get_environment("LINGBAN_LEGACY_PATH")
	if qa_mode:
		save_folder = ProjectSettings.globalize_path("res://qa/run-%d" % Time.get_ticks_usec())
		legacy_hint = ""
	game.load_from(save_folder)
	add_child(chimes)
	var prefs = ConfigFile.new()
	if not qa_mode:
		prefs.load(save_folder.path_join("settings.ini"))
	chimes.enabled = not qa_mode and prefs.get_value("play","sound",true) == true
	_build()
	if prefs.get_value("play","still",false) == true:
		world.still = true
		ui.motion.text = "恢复动态"
	if game.data.created and game.data.square.home != "":
		_say("你回来啦。阿澄从对岸捎来一封信，压在窗台上。" if game.data.echo.letter == "" else "灯还亮着。欢迎回家，同行者。")
	if not game.load_notice.is_empty():
		_say(game.load_notice)
	_advance(_now(), true)
	if game.data.created:
		_welcome()
	_refresh()
	if not qa_mode or "--island" in OS.get_cmdline_user_args():
		ui.margin.hide()
		ui.island = preload("res://island.gd").new()
		ui.root.add_child(ui.island)
		ui.island.setup(self)
		print("LINGBAN ISLAND READY ",ProjectSettings.get_setting("application/config/version")," places=",world.art.size()+int(FileAccess.file_exists("res://art/tide.png"))+int(FileAccess.file_exists("res://art/pier.png")))
	elif "--opening" in OS.get_cmdline_user_args():
		ui.margin.visible = false
		preload("res://dusk.gd").new().setup(self)
		if qa_mode:
			print("LINGBAN TITLE READY ", ProjectSettings.get_setting("application/config/version"), " art=",world.art.size())

func _preferences() -> void:
	if qa_mode or game.newer:
		return
	var prefs = ConfigFile.new()
	prefs.set_value("play","sound",chimes.enabled)
	prefs.set_value("play","still",world.still)
	if DirAccess.make_dir_recursive_absolute(save_folder) != OK or prefs.save(save_folder.path_join("settings.ini")) != OK:
		_say("声音和动态选项只在本次有效，设置文件没能保存。")

func _sound_toggle() -> void:
	chimes.enabled = not chimes.enabled
	_preferences()
	ui.sound.text = "声音开" if chimes.enabled else "声音关"
	if not chimes.enabled:
		for voice in chimes.get_children():
			voice.queue_free()
	else:
		chimes.ring(523.25)

func _motion_toggle() -> void:
	world.still = not world.still
	_preferences()
	ui.motion.text = "恢复动态" if world.still else "减少动态"

func _now() -> float:
	return manual_time if manual_time >= 0.0 else Time.get_unix_time_from_system()

func _skin() -> Theme:
	var theme = Theme.new()
	var text_font = SystemFont.new()
	text_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "Microsoft YaHei", "SimSun"])
	var heading = SystemFont.new()
	heading.font_names = PackedStringArray(["Noto Serif SC", "SimSun", "Songti SC", "Microsoft YaHei"])
	heading.font_weight = 600
	title_font = heading
	theme.default_font = text_font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", INK)
	for state_name in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(state_name, "Button", INK)
	theme.set_color("font_pressed_color", "Button", PAPER)
	theme.set_color("font_disabled_color", "Button", Color("837663"))
	theme.set_stylebox("normal", "Button", _box(Color("f4e6c8"), LINE, 8, 8))
	theme.set_stylebox("hover", "Button", _box(Color("e9d7ab"), Color("927851"), 3, 8))
	theme.set_stylebox("pressed", "Button", _box(Color("285e59"), Color("285e59"), 3, 8))
	theme.set_stylebox("disabled", "Button", _box(Color("e9dfc7"), Color("c4b897"), 3, 8))
	theme.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, Color("927036"), 3, 8))
	theme.set_stylebox("normal", "LineEdit", _box(Color("fff9e8"), LINE, 2, 8))
	theme.set_stylebox("focus", "LineEdit", _box(Color.TRANSPARENT, Color("927036"), 2, 8))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color("75644e"))
	theme.set_color("caret_color", "LineEdit", INK)
	theme.set_stylebox("background", "ProgressBar", _box(Color("e5d6b1"), LINE, 2))
	theme.set_stylebox("fill", "ProgressBar", _box(Color("8f9a63"), Color("68784c"), 2))
	var window_frame = _box(PAPER, LINE, 3, 14)
	window_frame.expand_margin_top = 30
	theme.set_stylebox("embedded_border", "Window", window_frame)
	theme.set_color("title_color", "Window", INK)
	theme.set_stylebox("panel", "AcceptDialog", _box(PAPER, LINE, 0, 12))
	theme.set_constant("buttons_min_height", "AcceptDialog", 44)
	return theme

func _box(color: Color, border: Color, radius: int = 0, padding: int = 0) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box

func _line(parent: Node, text: String, font_size: int = 16, color: Color = INK, serif: bool = false) -> Label:
	var label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if serif:
		label.add_theme_font_override("font", title_font)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, callback: Callable, key: String = "") -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	if not key.is_empty():
		ui[key] = button
	return button

func _column(parent: Node, separation: int = 10) -> VBoxContainer:
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	return column

func _row(parent: Node) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	return row

func _rule(parent: Node) -> void:
	var line = ColorRect.new()
	line.color = LINE
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	parent.add_child(line)

func _build() -> void:
	var root = Control.new()
	root.theme = _skin()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.root = root
	var background = ColorRect.new()
	background.color = Color("1b303b")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.margin = margin
	var layout = _column(margin, 9)
	var header = _row(layout)
	var brand = _line(header, "灵伴", 31, Color("ffe5af"), true)
	brand.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.edition = _line(header, "暮光浮岛    /    第一盏回声灯", 14, Color("dfcfac"))
	ui.edition.autowrap_mode = TextServer.AUTOWRAP_OFF
	ui.edition.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var space = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(space)
	for page in [["home", "相处"], ["garden", "花园"], ["square", "广场"], ["journal", "手记"]]:
		var target: String = page[0]
		var tab = _button(header, page[1], func(): _page(target), "tab_" + target)
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_SHRINK_END
	_rule(layout)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	ui.scroll = scroll
	var content = _column(scroll, 10)
	var spread = BoxContainer.new()
	spread.add_theme_constant_override("separation", 14)
	content.add_child(spread)
	ui.spread = spread

	var scene_frame = PanelContainer.new()
	scene_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_frame.add_theme_stylebox_override("panel", _box(PAPER, LINE, 12, 10))
	spread.add_child(scene_frame)
	var illustration = _column(scene_frame, 7)
	var caption = _row(illustration)
	ui.place = _line(caption, "", 17, INK, true)
	ui.place.autowrap_mode = TextServer.AUTOWRAP_OFF
	ui.place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.figure_status = _line(caption, "", 13, MUTED)
	ui.figure_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	ui.figure_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	world = World.new()
	world.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	illustration.add_child(world)
	world.touched.connect(_touch_companion)
	world.plot_selected.connect(_select_plot)
	world.guest_touched.connect(_greet_guest)
	world.memory_selected.connect(_open_memory)
	ui.scene_tools = _row(illustration)
	var wild = _button(ui.scene_tools, "野花角", func(): _select_plot("wild"), "spot_wild")
	wild.toggle_mode = true
	var tidy = _button(ui.scene_tools, "石阶小径", func(): _select_plot("tidy"), "spot_tidy")
	tidy.toggle_mode = true
	_button(ui.scene_tools, "回家", func(): _page("home"), "back_home")
	ui.home_caption = _line(illustration, "窗边的小屋  ·  点击灵伴，和它打个招呼。", 14, MUTED)

	journey.build(self,illustration)
	var paper = PanelContainer.new()
	paper.add_theme_stylebox_override("panel", _box(PAPER, LINE, 12, 15))
	spread.add_child(paper)
	ui.paper = paper
	var sidebar = ScrollContainer.new()
	sidebar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.follow_focus = true
	paper.add_child(sidebar)
	ui.sidebar = sidebar
	var notes = _column(sidebar, 9)
	ui.eyebrow = _line(notes, "", 13, MUTED)
	ui.title = _line(notes, "", 29, INK, true)
	ui.title.custom_minimum_size.y = 38
	_rule(notes)
	ui.speech = _line(notes, "窗前的位置给你留着。", 17)
	ui.speech.custom_minimum_size.y = 46
	_build_create(_column(notes))
	_build_home(_column(notes))
	_build_garden(_column(notes))
	_build_square(_column(notes))
	_build_journal(_column(notes))
	_build_talk(_column(notes))
	var foot = _row(content)
	ui.footer = _line(foot, "", 13, Color("e5d4b6"))
	ui.footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.footer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for spec in [["微光远行",journey.open,"flight"],["声音开" if chimes.enabled else "声音关",_sound_toggle,"sound"],["减少动态",_motion_toggle,"motion"]]:
		var control = _button(foot,spec[0],spec[1],spec[2])
		control.size_flags_horizontal = Control.SIZE_SHRINK_END
		control.flat = true
		for k in ["font_color","font_hover_color","font_focus_color"]:
			control.add_theme_color_override(k,Color("ffe4a6"))
	get_viewport().size_changed.connect(_resize)
	_resize()

func _build_create(panel: VBoxContainer) -> void:
	ui.create_panel = panel
	_line(panel, "给它起个名字，选一抹初始颜色。", 15, MUTED)
	var name_field = LineEdit.new()
	name_field.placeholder_text = "输入名字"
	name_field.max_length = 16
	name_field.custom_minimum_size.y = 44
	panel.add_child(name_field)
	ui.name_input = name_field
	var colors = OptionButton.new()
	colors.custom_minimum_size.y = 44
	var names = ["叶绿", "溪蓝", "暖杏", "芋紫", "谷黄"]
	for i in range(names.size()):
		var swatch = Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
		swatch.fill(Color(COLORS[i]))
		colors.add_icon_item(ImageTexture.create_from_image(swatch), names[i])
	panel.add_child(colors)
	ui.colors = colors
	colors.item_selected.connect(func(i):
		world.current_data = game.data.duplicate(true)
		world.current_data.color = COLORS[i]
		world.react())
	_line(panel,"你最想去哪里？",14,MUTED)
	ui.interest = journey.select(panel,"glass")
	ui.style = OptionButton.new()
	ui.style.custom_minimum_size.y = 44
	ui.style.add_item("安静些  ·  简短回应")
	ui.style.add_item("细致些  ·  多说一点")
	panel.add_child(ui.style)
	_button(panel, "开始相处", _create, "create")
	name_field.text_submitted.connect(func(_value): _create())
	_button(panel, "带入 0.1–0.7 存档…", _choose_legacy, "legacy")

func _build_home(panel: VBoxContainer) -> void:
	ui.home_panel = panel
	_button(panel,"阿澄的信",journey.letter,"letter")
	_button(panel,"听听这盏灯  ·  回声星图",journey.sky,"sky")
	_button(panel, "去第一座花园", func(): _page("garden"), "open_garden")
	ui.home_guest = _line(panel, "", 15, MUTED)
	var note = PanelContainer.new()
	note.add_theme_stylebox_override("panel", _box(Color("f2e5c4"), LINE, 2, 10))
	panel.add_child(note)
	ui.wish_panel = note
	var wishes = _column(note, 6)
	_line(wishes, "灵伴的小念头", 20, INK, true)
	ui.wish_text = _line(wishes, "", 15)
	ui.wish_evidence = _line(wishes, "", 13, MUTED)
	_button(wishes, "我陪你去", func(): _wish_decision("together"), "wish_together")
	_button(wishes, "只同意这一次自己去", func(): _wish_decision("delegated"), "wish_alone")
	_button(wishes, "下次再说", func(): _wish_decision("later"), "wish_later")
	ui.collection_text = _line(panel, "", 14, MUTED)
	var collection_buttons = _row(panel)
	_button(collection_buttons, "", func(): _toggle_collection("leaf"), "display_leaf")
	_button(collection_buttons, "", func(): _toggle_collection("stone"), "display_stone")
	_button(panel, "看看物件的来历", func(): _open_memory("objects"), "home_memory")
	var care = _row(panel)
	_button(care, "摸摸头", _touch_companion, "pet")
	_button(care, "喂果冻", _offer_food.bind("草莓果冻"), "feed")
	_button(care, "喂谷物", _offer_food.bind("谷物"), "grain")
	var games = _row(panel)
	_button(games, "一起追光球", _start_game, "game")
	_button(games, "看看成长", _growth, "growth")
	var extras = _row(panel)
	_button(extras, "记下反馈", _feedback)
	_button(extras, "打开存档", _open_save)
	ui.home_keepsake = _line(panel, "", 15, MUTED)
	var reminisce = _row(panel)
	_button(reminisce, "说说刚才的事", func(): _ask_about("刚才做了什么"), "recall")
	_button(reminisce, "为什么这样做", func(): _ask_about("为什么这么做"), "why")

func _build_garden(panel: VBoxContainer) -> void:
	ui.garden_panel = panel
	ui.plot_text = _line(panel, "", 15, MUTED)
	ui.action_status = _line(panel, "", 14, MUTED)
	ui.guest_panel = _column(panel, 6)
	ui.guest_text = _line(ui.guest_panel, "", 15, MUTED)
	_button(ui.guest_panel, "邀请小灰来花园", func(): _act("garden_guest_invite"), "guest_invite")
	ui.guest_choices = _column(ui.guest_panel, 6)
	_button(ui.guest_choices, "一起做落叶签", func(): _act("garden_guest_make", {"action": "leafnote"}), "guest_leaf")
	_button(ui.guest_choices, "一起摆石子画", func(): _act("garden_guest_make", {"action": "stoneart"}), "guest_stones")
	_button(ui.guest_choices, "今天先到这里，下次见", func(): _act("garden_guest_goodbye"), "guest_goodbye")
	_button(panel, "一起给新芽浇水", _start_watering, "water")
	_button(panel, "留一朵在小屋花笺里", func(): _act("garden_press"), "press_flower")
	_button(panel, "一起看看这里", func(): _act("garden_observe", {"plot": selected}), "observe")
	_button(panel, "这次你来决定", func(): _act("garden_delegate"), "delegate")
	_button(panel, "另行授权 · 持续照料花园", _toggle_allow, "allow")
	var preferences = _row(panel)
	_button(preferences, "说说花园意向", _show_intents, "offer")
	_button(preferences, "移除意向", func(): _act("garden_forget"), "forget")
	ui.intent_text = _line(panel, "", 14, MUTED)
	_button(panel, "回想叶签和石子画", func(): _open_memory("garden"), "garden_memory")

func _build_journal(panel: VBoxContainer) -> void:
	ui.journal_panel = panel
	_button(panel, "翻开珍藏页", func(): _open_memory("favorites"), "favorites")
	ui.journal = _column(panel, 12)

func _build_talk(panel: VBoxContainer) -> void:
	ui.talk_panel = panel
	_rule(panel)
	_line(panel, "跟它说句话", 15, MUTED)
	var row = _row(panel)
	var field = LineEdit.new()
	field.placeholder_text = "例如：让野花自己长"
	field.max_length = 240
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 44
	row.add_child(field)
	ui.chat = field
	var send = _button(row, "说给它听", _send_chat, "send")
	send.size_flags_horizontal = Control.SIZE_SHRINK_END
	field.text_submitted.connect(func(_value): _send_chat())
	ui.candidates = _column(panel, 5)

func _resize() -> void:
	var viewport_size = get_viewport().get_visible_rect().size
	var compact = viewport_size.x < 760
	var padding = 9 if compact else 22
	for side in ["left", "right", "top", "bottom"]:
		ui.margin.add_theme_constant_override("margin_" + side, padding)
	ui.edition.visible = viewport_size.x >= 870
	ui.spread.vertical = compact
	ui.spread.add_theme_constant_override("separation", 9 if compact else 16)
	ui.paper.custom_minimum_size = Vector2(0,580) if compact else Vector2(clampf(viewport_size.x * 0.31, 342.0, 460.0),0)
	ui.footer.visible = not compact
	world.custom_minimum_size.y = clampf(viewport_size.x * 0.71, 242.0, 355.0) if compact else clampf(viewport_size.y - (361.0 if view == "garden" else (259.0 if not game.data.created else 301.0)), 302.0, 840.0)
	for child in ui.root.get_children():
		if child is AcceptDialog and child.visible and child.has_meta("body_height"):
			_fit_dialog(child)

func _fit_dialog(dialog: AcceptDialog) -> void:
	var available = get_window().size
	dialog.min_size = Vector2i(mini(380, available.x - 36), 150)
	dialog.size = Vector2i(dialog.min_size.x, mini(int(dialog.get_meta("body_height")), available.y - 60))
	dialog.position = (available - dialog.size) / 2

func _create() -> void:
	if _act("create", {"name": ui.name_input.text, "color": COLORS[ui.colors.selected], "interest": Echo.ROUTES[ui.interest.selected], "detail": ui.style.selected == 1}):
		_say("我是%s。可以先在窗边待一会儿，也可以陪我去看看门外。" % game.data.name)

func _page(target: String) -> void:
	if not game.data.created and target != "home":
		return
	if view != target:
		_clear(ui.candidates)
		ui.scroll.scroll_vertical = 0
		ui.sidebar.scroll_vertical = 0
	view = target
	chimes.location = target
	chimes.ring({"home":392.0,"garden":440.0,"square":523.25,"journal":329.63}[target])
	if target == "home":
		_say("从窗外看，我们也有一盏灯了。" if game.data.square.home != "" else "窗前的位置给你留着。")
		_welcome()
	elif target == "square":
		_say("小灰把空灯架转向对岸，给你让出一半位置。" if game.data.square.lamps.is_empty() else "灯还在这里。要听听它的声音吗？")
	elif target == "garden":
		_say(_plot_description(selected))
	else:
		_say("这里留着我们一起做过的事，也留着花园里已经发生的变化。")
	_refresh()

func _select_plot(plot: String) -> void:
	if view != "garden" or not Garden.PLOT.has(plot):
		return
	selected = plot
	_say(_plot_description(plot))
	_refresh()

func _plot_description(plot: String) -> String:
	var garden: Dictionary = game.data.garden
	if plot == "tidy":
		return "石阶小径 · 踏石已经排回路边，原来的落脚处空了出来。" if garden.tidy else "石阶小径 · 两块踏石散在路上，可以一起过去看看。"
	match int(garden.wild):
		1: return "野花角 · 花旁立着一枚种牌。点手记可以回看是谁放下的。"
		2: return "野花角 · 新芽长出来了。可以陪灵伴给三株新芽一点水。"
		3: return "野花角 · 叶片已经舒展开。下一次来，让灵伴照看花苞。"
		4: return "野花角 · 这一茬新花开好了。可以一起留一朵在小屋花笺里。"
	return "野花角 · 几枝花沿着坡边长，泥土上还没有种牌。"

func _toggle_allow() -> void:
	_act("garden_allow", {"enabled": not game.data.garden.allowed})

func _greet_guest() -> void:
	if game.data.garden.guest.waiting:
		_say(Garden.guest_greeting(game.data.garden))
	else:
		_say("小灰（系统居民）正在路上，等它停下来吧。")

func _wish_decision(mode: String) -> void:
	var proposal = Garden.wish(game.data)
	if proposal.is_empty():
		_refresh()
		return
	var args = {"source": proposal.source, "action": proposal.action, "mode": mode}
	if _act("garden_wish_later" if mode == "later" else "garden_wish", args) and mode == "together":
		_page("garden")

func _toggle_collection(item: String) -> void:
	_act("garden_display", {"item": item, "visible": not game.data.garden.wishes["show_" + item]})

func _offer_food(food: String) -> void:
	if ui.has("island"):
		ui.island.show()
		ui.island.change("home")
		ui.island.offer_snack(food)
	else:
		_act("feed", {"food":food})

func _touch_companion() -> void:
	if not game.data.created:
		return
	if not game.data.garden.plan.is_empty() or not game.data.trip.is_empty() or Garden.guest_here(game.data.garden, _now()):
		world.react()
		_say("我在忙眼前这件小事，一会儿就来。")
	else:
		_act("pet")

func _say(message: String) -> void:
	ui.speech.text = message
	if ui.has("sidebar") and view != "journal":
		ui.sidebar.scroll_vertical = 0

var saving=false
func _act(kind: String, args: Dictionary = {}) -> bool:
	if saving: return false
	saving=true
	var ok=_commit(kind,args)
	saving=false
	if ok and kind in ["harbor.light","harbor.choose","harbor.rework"]:
		game.dock.enter("dock")
	return ok

func _commit(kind: String, args: Dictionary) -> bool:
	var before = game.data.duplicate(true)
	var answer = game.act(kind, args, _now())
	if not answer.ok:
		game.data=before
		if not answer.text.is_empty():
			_say(answer.text)
		return false
	if not game.save_to(save_folder):
		game.data = before
		_refresh()
		_say("刚才的变化没有写入。已保留原进度，请检查存档目录能否写入。")
		return false
	chimes.ring(783.99 if kind in ["square_home","echo_return","square_resident"] else 523.25)
	match kind:
		"pet":
			world.react()
			_say("嘿，我看见你了。我们再待一小会儿。")
		"feed":
			world.react()
			_say("啊呜，谢谢你的%s。" % args.get("food", "点心"))
		"square_resident", "square_accept", "square_home":
			world.react_lantern()
			if not answer.text.is_empty():
				_say(answer.text)
		"remember": _say("记住了「%s」。之后也可以调整。" % args.get("text", "培养方向"))
		"forget": _say("这条培养记录已移除。")
		"evolve": _say("这是我们一起养出来的新模样。")
		"restore": _say("这副模样又回来啦。")
		_:
			if not answer.text.is_empty():
				_say(answer.text)
	_refresh()
	return true

func _advance(now: float, opening: bool = false) -> bool:
	if not game.data.created:
		return false
	var returned = Echo.ready(game.data.echo,now) and _act("echo_return",{"opening":opening})
	if game.data.trip.is_empty() and not Garden.ready(game.data.garden, now):
		return returned
	var before = game.data.duplicate(true)
	var old_count = game.reconcile(now)
	var moved = Garden.advance(game.data, now, opening)
	if old_count == 0 and not moved:
		return false
	if not game.save_to(save_folder):
		game.data = before
		_refresh()
		_say("这次花园进度暂未写入。原来的进度还在，稍后会重试。")
		return false
	var garden: Dictionary = game.data.garden
	if not garden.plan.is_empty():
		_say(Garden.plan_text(garden.plan))
	elif int(garden.next_id) > int(before.garden.next_id):
		var record: Dictionary = garden.records.back()
		if record.mode == "together":
			_say("我记得我们第一次一起看的地方。也可以允许我独处时来花园。"
				if before.garden.shared.is_empty() else Garden.result_text(record))
		elif opening:
			_say("回来啦！" + Garden.result_text(record))
		else:
			_say(_record_speech(record))
		world.react()
	elif old_count > 0:
		_say("旧行程已经记进手记。" + game.describe(game.data.events.back()))
	_refresh()
	return true

func _record_speech(record: Dictionary) -> String:
	var text = Garden.result_text(record)
	return text + " " + str(record.reason) if game.data.style == "detail" else text

func _welcome() -> void:
	var garden: Dictionary = game.data.garden
	if int(garden.seen) == int(garden.next_id) - 1:
		return
	for i in range(garden.records.size() - 1, -1, -1):
		var record: Dictionary = garden.records[i]
		if int(record.id) <= int(garden.seen):
			break
		if record.before != record.after:
			world.react()
			_say("回来啦！" + _record_speech(record))
			break
	_act("garden_seen")

func _process(delta: float) -> void:
	if mini_active:
		mini_phase += delta * 1.65
		mini_value = (sin(mini_phase) + 1.0) * 0.5
		ui.chase.queue_redraw()
	clock_accum += delta
	if clock_accum >= 0.45:
		clock_accum = 0.0
		var now = _now()
		if not watering_active:
			_advance(now)
		journey.refresh()
		if view == "garden" and game.data.created:
			ui.action_status.text = _activity()
		_refresh_guest()
		_refresh_wish()

func _activity() -> String:
	var g: Dictionary = game.data.garden
	if not g.plan.is_empty():
		return Garden.plan_text(g.plan)
	if not game.data.trip.is_empty():
		return "旧行程还在路上。"
	if g.guest.waiting:
		return "小灰在等我们的选择。可以一起做点什么，也可以说下次见。"
	if Garden.guest_here(g, _now()):
		return "和小灰挥挥手，它正沿着小路回家。"
	if g.shared.is_empty():
		return "先和灵伴在一处停留，之后就能让它自己照料花园。"
	if int(g.wild) == 2 and g.tidy:
		return "灵伴想和你一起给新芽浇水。"
	if int(g.wild) == 4 and g.tidy:
		return "这一茬花已经开好，可以一起留下花笺。"
	if g.allowed:
		var remaining = maxi(0, ceili(float(g.next_at) - _now()))
		return "已允许独自出门 · 约 %d 秒后有下一次活动机会" % remaining
	return "你也可以把这一次的行动交给灵伴决定。"

func _refresh() -> void:
	var d: Dictionary = game.data
	var g: Dictionary = d.garden
	var active = not g.plan.is_empty() or not d.trip.is_empty() or Garden.guest_here(g, _now())
	var garden_view = view == "garden" and d.created
	_resize()
	journey.refresh()
	ui.create_panel.visible = not d.created
	ui.sky.visible = d.square.home != ""
	ui.letter.visible = ui.sky.visible
	ui.letter.text = "拆开阿澄的信  ·  本机居民" if d.echo.letter == "" else "重读阿澄的信  ·  更换窗饰"
	ui.flight.visible = d.created
	ui.home_panel.visible = d.created and view == "home"
	ui.garden_panel.visible = garden_view
	ui.journal_panel.visible = d.created and view == "journal"
	ui.square_panel.visible = d.created and view == "square"
	ui.tab_square.disabled = not d.created
	ui.talk_panel.visible = d.created and view not in ["journal", "square"]
	ui.scene_tools.visible = garden_view
	ui.home_caption.visible = not d.created
	ui.tab_garden.disabled = not d.created
	ui.tab_journal.disabled = not d.created
	for name in ["home", "garden", "square", "journal"]:
		ui["tab_" + name].set_pressed_no_signal(view == name)
	ui.place.text = "第一座花园" if garden_view else "窗边小屋"
	ui.figure_status.text = "一页手记" if view == "journal" else ("正在花园活动" if active else ("在你身边" if d.created else "故事从这里开始"))
	ui.eyebrow.text = "花园手记   /   01" if garden_view else ("叶间手记   /   见闻" if view == "journal" else "小屋里的一天")
	ui.title.text = Garden.PLOT[selected] if garden_view else ("留下的日子" if view == "journal" else (d.name if d.created else "故事的第一页"))
	ui.spot_wild.set_pressed_no_signal(selected == "wild")
	ui.spot_tidy.set_pressed_no_signal(selected == "tidy")
	ui.plot_text.text = "野花角 · %s    /    小径 · %s" % [
		["野花初开", "立起种牌", "新芽等水", "叶片舒展", "这一茬开花了"][int(g.wild)], "踏石归位" if g.tidy else "踏石散落"]
	ui.water.visible = int(g.wild) == 2
	ui.water.disabled = active
	ui.press_flower.visible = int(g.wild) == 4
	ui.press_flower.disabled = active
	ui.home_keepsake.visible = int(g.round) > 0
	ui.home_keepsake.text = "窗边留着我们一起做的花笺。"
	ui.recall.disabled = g.records.is_empty()
	ui.why.disabled = g.records.is_empty()
	ui.action_status.text = _activity()
	ui.observe.disabled = active
	ui.delegate.disabled = active or g.shared.is_empty()
	ui.allow.visible = not g.shared.is_empty()
	ui.allow.text = "暂停独自出门" if g.allowed else "另行授权 · 持续照料花园"
	ui.forget.visible = not g.intent.is_empty()
	ui.intent_text.text = "记住了「%s」" % Garden.INTENT[g.intent.key] if not g.intent.is_empty() else "还没有确认过花园意向。"
	_refresh_guest()
	ui.game.disabled = active
	ui.pet.disabled = active
	ui.feed.disabled = active
	ui.grain.disabled = active
	if view == "journal":
		_fill_journal()
	world.now_override = manual_time
	var preview = d
	if not d.created:
		preview = d.duplicate(true)
		preview.color = COLORS[ui.colors.selected]
	world.show_world(preview, "square" if view == "square" else "garden" if garden_view else "home", selected if garden_view else "")
	if view == "square":
		ui.place.text = "回声广场"
		ui.title.text = "在广场合做一盏灯"
		ui.eyebrow.text = "小灰 · 系统居民"
		ui.figure_status.text = "%d 盏合做灯" % d.square.lamps.size()
		_refresh_square()
	_refresh_wish()
	ui.home_memory.visible = _has_memory_object()
	ui.garden_memory.visible = g.guest.leafnote or g.guest.stoneart
	ui.favorites.text = "翻开珍藏页（%d／%d）" % [g.album.favorites.size(), Garden.MAX_FAVORITES]
	ui.home_caption.text = "点灵伴打个招呼；点窗边小物或花笺，回想它的来历。" if _has_memory_object() else "窗边的小屋  ·  点击灵伴，和它打个招呼。"
	if not d.created:
		ui.home_caption.text = "挑一抹颜色，看看它在暮色里的模样。"
	ui.footer.text = "暮光浮岛 0.11   ·   本机存档"

func _has_memory_object() -> bool:
	for key in Garden.OBJECT_NAMES:
		if Garden.owns_object(game.data.garden, key):
			return true
	return false

func _open_memory(group: String) -> void:
	if group == "letter":
		journey.letter()
		return
	if group == "sky":
		journey.sky()
		return
	if not game.data.created:
		return
	if is_instance_valid(ui.get("memory_dialog")):
		ui.memory_dialog.hide()
		ui.memory_dialog.queue_free()
	var entries = []
	if group == "favorites":
		for record in game.data.garden.album.favorites:
			entries.append({"key": Garden.OBJECT_ACTION[record.action], "record": record.duplicate(true)})
	else:
		for key in Garden.OBJECT_NAMES:
			if not Garden.owns_object(game.data.garden, key):
				continue
			if group == "collection" and key not in ["leaf", "stone"]:
				continue
			if group == "garden" and key not in ["leafnote", "stoneart"]:
				continue
			entries.append({"key": key, "record": Garden.object_memory(game.data.garden, key).duplicate(true)})
	ui.memory_entries = entries
	ui.memory_group = group
	var dialog = _dialog("珍藏的回忆" if group == "favorites" else "物件的一页回忆", "合上这一页", 540)
	ui.memory_dialog = dialog
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	dialog.add_child(scroll)
	ui.memory_scroll = scroll
	var panel = _column(scroll, 9)
	var picker = OptionButton.new()
	picker.custom_minimum_size.y = 44
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.clip_text = true
	panel.add_child(picker)
	ui.memory_picker = picker
	var initial = 0
	for i in range(entries.size()):
		picker.add_item(("第 %d 页 · " % (i + 1) if group == "favorites" else "") + Garden.OBJECT_NAMES[entries[i].key])
		if entries[i].key == group:
			initial = i
	ui.memory_heading = _line(panel, "", 24, INK, true)
	ui.memory_mode = _line(panel, "", 14, MUTED)
	_rule(panel)
	ui.memory_fact = _line(panel, "", 17)
	ui.memory_reason = _line(panel, "", 15, MUTED)
	ui.memory_change = _line(panel, "", 15, MUTED)
	ui.memory_pin = _button(panel, "珍藏这一页", _toggle_memory_favorite)
	ui.memory_notice = _line(panel, "", 14, MUTED)
	picker.item_selected.connect(_show_memory_entry)
	picker.disabled = entries.is_empty()
	if not entries.is_empty():
		picker.select(initial)
	_show_memory_entry(initial)
	dialog.popup_centered(dialog.size)

func _show_memory_entry(index: int) -> void:
	ui.memory_index = index
	ui.memory_notice.text = ""
	var entries: Array = ui.memory_entries
	var entry = entries[index] if index >= 0 and index < entries.size() else {}
	var record: Dictionary = entry.get("record", {})
	ui.memory_heading.text = Garden.OBJECT_NAMES[entry.key] if not entry.is_empty() else "还没有珍藏的回忆"
	ui.memory_fact.text = Garden.result_text(record) if not record.is_empty() else ("物件还在，但详细来历没有保留下来。" if not entry.is_empty() else "点一件留下来的小物，选「珍藏这一页」，就能在这里重读。")
	ui.memory_mode.text = "%s · %s%s" % [Garden.mode_text(record), Garden.PLOT[record.plot], " · 按离线时段推演" if record.offline else ""] if not record.is_empty() else ""
	ui.memory_reason.text = "当时为什么\n" + str(record.reason) if not record.is_empty() else ""
	ui.memory_change.text = "留下的变化\n" + Garden.memory_change(record) if not record.is_empty() else ""
	ui.memory_pin.disabled = record.is_empty()
	ui.memory_pin.text = "移出珍藏" if not record.is_empty() and Garden.is_favorite(game.data.garden, int(record.id)) else "珍藏这一页"
	ui.memory_scroll.scroll_vertical = 0

func _toggle_memory_favorite() -> void:
	var entries: Array = ui.memory_entries
	var index: int = ui.memory_index
	if index < 0 or index >= entries.size() or entries[index].record.is_empty():
		return
	var entry: Dictionary = entries[index]
	var id = int(entry.record.id)
	var removing = Garden.is_favorite(game.data.garden, id)
	var success = _act("garden_unpin" if removing else "garden_pin", {"key": entry.key, "id": id})
	if success and ui.memory_group == "favorites":
		_open_memory("favorites")
	else:
		_show_memory_entry(index)
		ui.memory_notice.text = ui.speech.text

func _refresh_wish() -> void:
	var g: Dictionary = game.data.garden
	var proposal = Garden.wish(game.data)
	var busy = not g.plan.is_empty() or not game.data.trip.is_empty() or Garden.guest_here(g, _now()) or watering_active or mini_active
	ui.wish_panel.visible = not proposal.is_empty() and not busy
	if not proposal.is_empty():
		ui.wish_text.text = proposal.reason
		var evidence = PackedStringArray()
		for record in proposal.evidence:
			evidence.append("· " + str(record.text))
		ui.wish_evidence.text = "想起这些已发生的事：\n" + "\n".join(evidence)
	ui.collection_text.visible = g.wishes.leaf or g.wishes.stone
	ui.collection_text.text = "窗边收藏 · " + ("落叶与小石，来自我们留下的日子。" if g.wishes.leaf and g.wishes.stone else ("一片落叶，带着花角的记忆。" if g.wishes.leaf else "一颗小石，带着小径的记忆。"))
	for item in ["leaf", "stone"]:
		ui["display_" + item].visible = g.wishes[item]
		ui["display_" + item].text = ("收起" if g.wishes["show_" + item] else "摆出") + ("落叶" if item == "leaf" else "小石")

func _refresh_guest() -> void:
	var g: Dictionary = game.data.garden
	var here = Garden.guest_here(g, _now())
	var busy = not g.plan.is_empty() or not game.data.trip.is_empty() or here
	ui.guest_panel.visible = not g.shared.is_empty()
	ui.guest_choices.visible = g.guest.waiting
	ui.guest_invite.visible = not here
	ui.guest_invite.disabled = busy or _now() < float(g.guest.next_at)
	ui.guest_text.text = Garden.guest_greeting(g) if g.guest.waiting else ("小灰（系统居民）正和灵伴一起待在花园。" if here else "小灰 · 住在附近的系统居民。可以邀请它来花园坐一会儿。")
	if not here and _now() < float(g.guest.next_at):
		ui.guest_text.text = "小灰刚回去。约 %d 秒后可以再邀请，没有每日次数限制。" % ceili(float(g.guest.next_at) - _now())
	ui.guest_leaf.text = "再看看落叶签" if g.guest.leafnote else "一起做落叶签"
	ui.guest_stones.text = "再看看石子画" if g.guest.stoneart else "一起摆石子画"
	ui["guest_leaf" if Garden.guest_choice(g).action == "leafnote" else "guest_stones"].text += " · 小灰提议"
	ui.observe.visible = not here
	ui.delegate.visible = not here
	ui.allow.visible = not here and not g.shared.is_empty()
	ui.offer.visible = not here
	ui.forget.visible = not here and not g.intent.is_empty()
	ui.intent_text.visible = not here
	ui.water.visible = not here and int(g.wild) == 2
	ui.press_flower.visible = not here and int(g.wild) == 4
	if here and view == "garden":
		ui.title.text = "小灰来访"
		ui.figure_status.text = "小灰在花园"
	elif view == "garden":
		ui.title.text = Garden.PLOT[selected]
		ui.figure_status.text = "正在花园活动" if busy else "在你身边"
	ui.home_guest.visible = here
	ui.home_guest.text = "灵伴陪小灰在花园里，回花园就能继续这次相遇。"
	for key in ["water", "press_flower", "observe", "delegate", "game", "pet", "feed", "grain"]:
		ui[key].disabled = busy or (key == "delegate" and g.shared.is_empty())

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _fill_journal() -> void:
	_clear(ui.journal)
	var data: Dictionary = game.data
	var g: Dictionary = data.garden
	_line(ui.journal,"我们的回声  /  最近 32 条",18,INK,true)
	for entry in data.echo.log:
		_line(ui.journal,entry,15,MUTED)
	_rule(ui.journal)
	for lamp in data.square.lamps:
		_line(ui.journal, "%s × %s · %s与%s" % [lamp.names[0], lamp.names[1], Square.PIECES[lamp.pieces[0]], Square.PIECES[lamp.pieces[1]]], 15, MUTED)
	if not g.intent.is_empty():
		_line(ui.journal, "花园意向 · " + Garden.INTENT[g.intent.key], 15, MUTED)
	if not g.shared.is_empty():
		_line(ui.journal, "初次相处 · 我们一起看过" + Garden.PLOT[g.shared.plot] + "。", 15, MUTED)
	if int(g.round) > 0:
		_line(ui.journal, "小屋花笺 · 我们已经一起留下过花开的样子。", 15, MUTED)
	if g.records.is_empty() and data.events.is_empty() and data.echo.log.is_empty():
		_line(ui.journal, "等我们一起到花园里看看，这里就会留下第一页。", 16, MUTED)
	for i in range(g.records.size() - 1, maxi(-1, g.records.size() - 19), -1):
		var record: Dictionary = g.records[i]
		_rule(ui.journal)
		_line(ui.journal, Garden.result_text(record), 18, INK, true)
		_line(ui.journal, "%s · %s%s" % [Garden.mode_text(record), Garden.PLOT[record.plot], " · 按离线时段推演" if record.offline else ""], 14, MUTED)
		_line(ui.journal, str(record.reason), 15, MUTED)
	if not data.events.is_empty():
		_rule(ui.journal)
		_line(ui.journal, "V0.1 留下的见闻", 20, INK, true)
		for i in range(data.events.size() - 1, -1, -1):
			var item: Dictionary = data.events[i]
			_line(ui.journal, "%s · %s" % [item.title, item.mode], 16)
			_line(ui.journal, item.fact, 14, MUTED)

func _send_chat() -> void:
	var input = ui.chat.text.strip_edges()
	if input.is_empty() or not game.data.created:
		return
	var response = game.local_reply(input)
	ui.chat.clear()
	_say(response.reply)
	world.react()
	_show_candidates(response.candidates)

func _ask_about(text: String) -> void:
	_say(game.local_reply(text).reply)
	_clear(ui.candidates)
	world.react()

func _start_watering() -> void:
	if watering_active or int(game.data.garden.wild) != 2 or not game.data.garden.plan.is_empty() or not game.data.trip.is_empty() or Garden.guest_here(game.data.garden, _now()):
		return
	water_dialog = _dialog("一起给新芽一点水", "先放下", 402)
	var panel = _column(water_dialog, 8)
	var hint = _line(panel, "按住一株新芽，慢慢给它浇水。\n也可用左右键选，按住空格浇。", 14, MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	watering = Watering.new()
	watering.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(watering)
	var controls = _row(panel)
	_button(controls, "上一株", func(): watering.select_plant(watering.selected - 1))
	var pour = _button(controls, "按住浇水", func(): pass, "pour")
	pour.button_down.connect(func(): watering.hold(true))
	pour.button_up.connect(func(): watering.hold(false))
	_button(controls, "下一株", func(): watering.select_plant(watering.selected + 1))
	ui.water_hint = _line(panel, "先选一株，让水慢慢落在叶片旁。", 14, MUTED)
	watering.progress_changed.connect(func():
		ui.water_hint.text = "这株喝到了水，再挪到旁边看看。" if watering.levels[watering.selected] >= 1.0 else "慢慢来，给这株一点水。")
	ui.water_retry = _button(panel, "再试一次保存浇水", _finish_watering)
	ui.water_retry.hide()
	watering.completed.connect(_finish_watering)
	water_dialog.window_input.connect(func(event):
		if is_instance_valid(watering) and watering.handle_key(event):
			water_dialog.set_input_as_handled())
	water_dialog.confirmed.connect(_cancel_watering)
	water_dialog.canceled.connect(_cancel_watering)
	watering_active = true
	water_dialog.popup_centered(water_dialog.size)

func _cancel_watering() -> void:
	watering_active = false
	if is_instance_valid(watering):
		watering.hold(false)

func _finish_watering() -> void:
	if not watering_active or not watering.finished:
		return
	if not _act("garden_water"):
		ui.water_retry.show()
		ui.water_hint.text = "浇水做完了，等进度保存好再回花园。"
		water_dialog.set_meta("body_height", 480)
		_fit_dialog(water_dialog)
		return
	watering_active = false
	water_dialog.hide()
	water_dialog.queue_free()

func _show_intents() -> void:
	_say("你希望以后怎样照料这座花园？选一条确认，也可以暂时跳过。")
	_show_candidates([{"key": "wild", "text": Garden.INTENT.wild, "garden": true},
		{"key": "tidy", "text": Garden.INTENT.tidy, "garden": true}])

func _show_candidates(candidates: Array) -> void:
	_clear(ui.candidates)
	if candidates.is_empty():
		return
	for item in candidates:
		var candidate: Dictionary = item
		var button = _button(ui.candidates, "确认 · " + candidate.text, func(): _remember_candidate(candidate))
		button.set_meta("key", candidate.key)
	var skip = _button(ui.candidates, "暂时不记", func(): _clear(ui.candidates))
	skip.set_meta("skip", true)

func _remember_candidate(candidate: Dictionary) -> void:
	var in_garden = candidate.get("garden", false)
	if not _act("garden_intent" if in_garden else "remember", candidate):
		return
	if in_garden:
		_clear(ui.candidates)
		return
	for child in ui.candidates.get_children():
		if child.get_meta("key", "") == candidate.key:
			ui.candidates.remove_child(child)
			child.queue_free()
	if ui.candidates.get_child_count() == 1:
		_clear(ui.candidates)

func _dialog(title: String, ok_text: String = "收起", height: int = 236) -> AcceptDialog:
	var dialog = AcceptDialog.new()
	dialog.title = title
	dialog.ok_button_text = ok_text
	dialog.set_meta("body_height", height)
	dialog.min_size = Vector2i(mini(380, get_window().size.x - 36), 150)
	dialog.wrap_controls = false
	dialog.unresizable = true
	dialog.theme = ui.root.theme
	ui.root.add_child(dialog)
	_fit_dialog(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	return dialog

func _growth() -> void:
	var dialog = _dialog("成长手记", "收起", 405)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var panel = _column(scroll, 9)
	var heading = _line(panel, "", 15, MUTED)
	var preview = _button(panel, "预览成长模样", func():
		dialog.hide()
		dialog.queue_free()
		_preview_growth(), "evolve")
	var restore = _button(panel, "切回上一外形", func():
		_act("restore")
		dialog.hide()
		dialog.queue_free(), "restore")
	var memories = _column(panel, 5)
	var update_controls = func():
		heading.text = "%s 确认兴趣　%s 一起游戏　%s 留下见闻" % [
			"✓" if game.has_preference() else "○", "✓" if game.data.games > 0 else "○", "✓" if game.data.visits > 0 else "○"]
		preview.disabled = not game.can_evolve()
		restore.disabled = not game.data.evolved
	var progress = func():
		update_controls.call()
		_refresh_growth_memories(memories, update_controls)
	progress.call()
	var legacy = _row(panel)
	_button(legacy, "自然观察", func():
		_act("remember", {"key": "nature", "text": "自然观察"})
		progress.call())
	_button(legacy, "机关探索", func():
		_act("remember", {"key": "craft", "text": "机关探索"})
		progress.call())
	var style = _row(panel)
	_button(style, "简短分享", func():
		_act("remember", {"key": "brief", "text": "简短分享"})
		progress.call())
	_button(style, "详细讲述", func():
		_act("remember", {"key": "detail", "text": "详细讲述"})
		progress.call())
	dialog.popup_centered(dialog.size)

func _refresh_growth_memories(container: VBoxContainer, update_controls: Callable) -> void:
	_clear(container)
	for record in game.data.memories:
		var key: String = record.key
		var row = _row(container)
		var caption = _line(row, record.text, 14, MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var forget = _button(row, "移除", func():
			if _act("forget", {"key": key}):
				update_controls.call()
				_refresh_growth_memories(container, update_controls))
		forget.size_flags_horizontal = Control.SIZE_SHRINK_END

func _preview_growth() -> void:
	if not game.can_evolve():
		return
	world.preview_form = game.candidate_form()
	var dialog = ConfirmationDialog.new()
	dialog.title = "一起确认新模样"
	dialog.dialog_text = "喜欢预览里的新模样吗？"
	dialog.ok_button_text = "就这个模样"
	dialog.cancel_button_text = "先保持现在这样"
	dialog.theme = ui.root.theme
	ui.root.add_child(dialog)
	ui.confirmation = dialog
	dialog.confirmed.connect(func():
		world.preview_form = ""
		_act("evolve")
		dialog.queue_free())
	dialog.canceled.connect(func():
		world.preview_form = ""
		dialog.queue_free())
	dialog.popup_centered()

func _start_game() -> void:
	if mini_active:
		return
	mini = _dialog("追光  /  星星从哪里来", "先休息", 340 if get_window().size.x < 760 else 420)
	mini.confirmed.connect(_cancel_game)
	mini.canceled.connect(_cancel_game)
	var panel = _column(mini, 9)
	var hint = _line(panel, "星星飞进两条虚线之间时，点画面，\n按空格或点「接住」。一共五次。", 15, MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	var field = preload("res://starlight.gd").new()
	field.setup(self)
	if get_window().size.x < 760:
		field.custom_minimum_size.y = 121
	panel.add_child(field)
	ui.chase = field
	ui.mini_score = _line(panel, "", 16)
	_button(panel, "接住", _hit, "hit")
	mini.window_input.connect(_mini_key)
	mini_phase = -PI/2
	mini_value = 0.0
	mini_attempts = 0
	mini_hits = 0
	mini_active = true
	_update_score()
	mini.popup_centered(mini.size)

func _mini_key(event: InputEvent) -> void:
	if mini_active and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_hit()
		mini.set_input_as_handled()

func _hit() -> void:
	if not mini_active:
		return
	mini_attempts += 1
	ui.chase.flash = 1.0
	ui.chase.caught = absf(mini_value - 0.5) < 0.20
	if ui.chase.caught:
		chimes.ring(ui.chase.NOTES[mini_hits])
		mini_hits += 1
	else:
		chimes.ring(196.0,-21)
	mini_phase = PI/2 if mini_attempts%2 else -PI/2
	mini_value = 1.0 if mini_attempts%2 else 0.0
	_update_score()
	if mini_attempts >= 5:
		mini.hide()
		mini.queue_free()
		_cancel_game()
		if _act("game",{"hits":mini_hits}):
			world.react()
			_say("这次接住了 %d 个光点。我把一起玩的经历留下了。" % mini_hits)

func _update_score() -> void:
	ui.mini_score.text = "尝试 %d / 5    ·    接住 %d" % [mini_attempts, mini_hits]

func _cancel_game() -> void:
	mini_active = false

func _open_save() -> void:
	if DirAccess.make_dir_recursive_absolute(save_folder) == OK:
		OS.shell_open(save_folder)

func _feedback() -> void:
	var dialog = _dialog("写下试玩感受", "保存到本机", 285)
	var field = TextEdit.new()
	field.placeholder_text = "你在花园发现了什么？哪一刻最想继续相处？"
	field.custom_minimum_size.y = 150
	dialog.add_child(field)
	dialog.confirmed.connect(func():
		DirAccess.make_dir_recursive_absolute(save_folder)
		var path = save_folder.path_join("feedback-%d.txt" % int(Time.get_unix_time_from_system() * 1000))
		var file = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_say("暂时没能保存反馈。")
			return
		file.store_string(field.text)
		file.flush()
		_say("反馈已留在本机存档目录。" if file.get_error() == OK else "反馈暂未完整保存。")
		file.close())
	dialog.popup_centered(dialog.size)

func _choose_legacy() -> void:
	var picker = FileDialog.new()
	picker.title = "选择 0.1—0.11 的「灵伴存档」文件夹"
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.theme = ui.root.theme
	if not legacy_hint.is_empty() and DirAccess.dir_exists_absolute(legacy_hint):
		picker.current_dir = legacy_hint
	ui.root.add_child(picker)
	picker.dir_selected.connect(func(folder):
		_import_legacy(folder)
		picker.queue_free())
	picker.canceled.connect(picker.queue_free)
	picker.popup_centered_clamped(Vector2i(650, 480), 0.9)

func _import_legacy(folder: String) -> bool:
	var before = game.data
	if not game.import_previous(folder):
		_say("没有找到可读取的进度。请选择 0.1—0.11 的「灵伴存档」。")
		return false
	if not game.save_to(save_folder):
		game.data = before
		_say("新目录暂时无法保存，旧档还在原来的位置。")
		return false
	_say("欢迎回来，%s。之前的模样和经历都带过来了，可以接着去看看花园。" % game.data.name)
	_advance(_now(), true)
	_refresh()
	return true

func _build_square(panel: VBoxContainer) -> void:
	ui.square_panel = panel
	_line(panel, "小灰是本机居民。你带一片灯材，它会带来另一片。", 15, MUTED)
	var material = OptionButton.new()
	for piece in Square.PIECES:
		material.add_item(Square.PIECES[piece])
		material.set_item_metadata(material.item_count - 1, piece)
	panel.add_child(material)
	ui.square_piece = material
	var delegate = CheckButton.new()
	delegate.text = "这一次让灵伴按兴趣选材"
	panel.add_child(delegate)
	ui.square_delegate = delegate
	_button(panel, "和小灰合做", journey.workshop, "square_resident")
	_button(panel, "把最近一盏灯挂到窗边", journey.home, "square_home")
	_rule(panel)
	_line(panel,"朋友来信  /  手动交换",17,INK,true)
	_line(panel,"码中含灵伴昵称、岛屿编号、兴趣和灯材。只发给信任的人，游戏不会代发。",14,MUTED)
	_button(panel, "准备邀请码", func(): _act("square_offer", _square_options()), "square_offer")
	_button(panel, "结束本机等待", func(): _act("square_cancel"), "square_cancel")
	ui.square_code = LineEdit.new()
	ui.square_code.editable = false
	ui.square_code.placeholder_text = "邀请码或回信码"
	panel.add_child(ui.square_code)
	_line(panel,"来信码含昵称、岛屿编号、主题与灯材。只交给你信任的人。",14)
	_button(panel, "复制来信码", func():
		DisplayServer.clipboard_set(ui.square_code.text)
		_say("已复制到本机剪贴板。是否交给朋友，由你决定。"), "square_copy")
	var incoming = LineEdit.new()
	incoming.placeholder_text = "粘贴 LB1- 来信码"
	incoming.max_length = 1000
	panel.add_child(incoming)
	ui.square_input = incoming
	_button(panel, "打开并预览来信", _square_preview)


func _square_options() -> Dictionary:
	return {"piece": ui.square_piece.get_item_metadata(ui.square_piece.selected),
		"mode": "companion" if ui.square_delegate.button_pressed else "player"}

func _square_preview() -> void:
	var code = ui.square_input.text
	var card = Square.decode(code)
	if card.is_empty():
		_say("来信码不完整，请重新复制。")
		return
	var dialog = _dialog("预览来信", "确认合做", 225)
	_line(_column(dialog), "%s · %s · %s。合做后会保存这盏灯；回信由你自己转发。" % [
		card.from.name, Square.THEMES[card.topic], Square.PIECES[card.piece]])
	dialog.confirmed.connect(func():
		var options = _square_options()
		options.code = code
		if _act("square_accept", options):
			ui.square_input.clear())
	dialog.popup_centered()
	_fit_dialog(dialog)

func _refresh_square() -> void:
	var square: Dictionary = game.data.square
	ui.square_offer.disabled = not square.offer.is_empty()
	ui.square_cancel.visible = not square.offer.is_empty()
	ui.square_home.visible = not square.lamps.is_empty() and square.home != square.lamps.back().id
	ui.square_resident.disabled = journey.resident_done()
	ui.square_resident.text = "已和小灰点亮" if journey.resident_done() else ("预览合灯" if game.data.echo.met else "认识小灰")
	var reply: Dictionary = {}
	for index in range(square.lamps.size() - 1, -1, -1):
		if not square.lamps[index].reply.is_empty():
			reply = square.lamps[index].reply
			break
	ui.square_code.text = Square.encode(square.offer if not square.offer.is_empty() else reply)
	ui.square_copy.disabled = ui.square_code.text.is_empty()

func _exit_tree():
	journey.next = Callable()
