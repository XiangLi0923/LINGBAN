extends Node

const State = preload("res://state.gd")
const World = preload("res://world.gd")
var game = State.new()
var world: Node3D
var ui: Dictionary = {}
var save_folder = ""
var qa_mode = false
var speech: Label
var status: Label
var pages: Dictionary = {}
var confirmation: ConfirmationDialog
var confirm_action: Callable
var create_panel: PanelContainer
var pending_candidates: Array = []
var mini: Window
var mini_active = false
var mini_phase = 0.0
var mini_value = 0.5
var mini_attempts = 0
var mini_hits = 0
var mini_bar: ProgressBar
var mini_label: Label
var pulse = 0.0
var last_second = -1
var ink = Color("29463e")
var muted = Color("698078")

func _ready() -> void:
	qa_mode = "--qa" in OS.get_cmdline_user_args()
	save_folder = OS.get_executable_path().get_base_dir().path_join("灵伴存档")
	var launcher_save_folder = OS.get_environment("LINGBAN_DATA_PATH")
	if not launcher_save_folder.is_empty():
		save_folder = launcher_save_folder
	if qa_mode:
		save_folder = ProjectSettings.globalize_path("res://qa/run-%s" % str(Time.get_unix_time_from_system()).replace(".", "-"))
	game.load_from(save_folder)
	var snapshot = game.data.duplicate(true)
	var advanced = game.reconcile(Time.get_unix_time_from_system())
	if advanced > 0 and not game.save_to(save_folder):
		game.data = snapshot
		game.load_notice = "离线进度暂时未能保存，请检查存档文件夹的写入权限。"
	world = World.new()
	add_child(world)
	world.touched.connect(func(): _act("pet"))
	_build_ui()
	_refresh()
	if not game.data.created:
		_show_creation()
	elif advanced > 0:
		_say("回来啦！" + game.describe(game.data.events.back()))
		world.react()
	if not game.load_notice.is_empty():
		_say(game.load_notice)
	get_tree().auto_accept_quit = true

func _theme() -> Theme:
	var theme = Theme.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei"])
	theme.default_font = font
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", ink)
	theme.set_color("font_color", "Button", ink)
	theme.set_color("font_hover_color", "Button", ink)
	theme.set_color("font_disabled_color", "Button", Color("99aaa2"))
	theme.set_stylebox("normal", "Button", _box(Color("edf3e9"), 12))
	theme.set_stylebox("hover", "Button", _box(Color("d6e6d9"), 12))
	theme.set_stylebox("pressed", "Button", _box(Color("c6ddce"), 12))
	theme.set_stylebox("disabled", "Button", _box(Color("f0f1eb"), 12))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), 12, Color("69a995")))
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_color("font_placeholder_color", "LineEdit", muted)
	theme.set_stylebox("normal", "LineEdit", _box(Color("f2f5ee"), 10))
	theme.set_stylebox("focus", "LineEdit", _box(Color("f2f5ee"), 10, Color("76aa99")))
	theme.set_stylebox("panel", "PopupMenu", _box(Color("fffdf5"), 12))
	return theme

func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0 else 0)
	return box

func _label(parent: Node, text: String, size: int = 18, color: Color = Color("29463e")) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, callback: Callable, key: String = "") -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 43
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	if not key.is_empty():
		ui[key] = button
	return button

func _row(parent: Node) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row

func _card(parent: Node, rectangle: Rect2) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.position = rectangle.position
	panel.size = rectangle.size
	panel.add_theme_stylebox_override("panel", _box(Color("fffdf5"), 22))
	parent.add_child(panel)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	return column

func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	layer.add_child(root)
	var title = _label(root, "灵伴", 38)
	title.position = Vector2(38, 26)
	title.size = Vector2(150, 55)
	var subtitle = _label(root, "原始测试版 0.1   /   培养 · 相遇 · 归来", 17, muted)
	subtitle.position = Vector2(163, 47)
	subtitle.size = Vector2(650, 30)
	status = _label(root, "本地规则回应  ·  进度自动保存", 16, muted)
	status.position = Vector2(1020, 48)
	status.size = Vector2(385, 30)
	var left = _card(root, Rect2(32, 115, 263, 635))
	_label(left, "我的灵伴", 15, muted)
	ui.pet_name = _label(left, "初生的混沌体", 27)
	ui.pet_status = _label(left, "给它一个名字，故事就开始了。", 16, muted)
	ui.stats = _label(left, "", 18)
	_label(left, "第一份成长", 19)
	ui.milestones = _label(left, "", 17, muted)
	ui.progress = ProgressBar.new()
	ui.progress.custom_minimum_size.y = 9
	ui.progress.show_percentage = false
	ui.progress.max_value = 3
	left.add_child(ui.progress)
	ui.next_step = _label(left, "", 16, muted)
	_button(left, "预览成长模样", _preview_growth, "evolve")
	_button(left, "切换上一外形", func(): _act("restore"), "restore")
	var space = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(space)
	_button(left, "记下试玩反馈", _feedback)
	_button(left, "打开存档文件夹", func(): OS.shell_open(save_folder))
	var scene_title = _label(root, "今天，也想和你一起待一会儿。", 23)
	scene_title.position = Vector2(345, 127)
	scene_title.size = Vector2(650, 45)
	var scene_hint = _label(root, "点点我的身体，或者从右侧开始互动", 16, muted)
	scene_hint.position = Vector2(347, 171)
	scene_hint.size = Vector2(650, 35)
	var bubble = _card(root, Rect2(340, 688, 650, 149))
	_label(bubble, "灵伴说", 15, muted)
	speech = _label(bubble, "你好，我正在等你给我一个名字。", 19)
	speech.custom_minimum_size.y = 64
	var right = _card(root, Rect2(1020, 115, 388, 722))
	var tabs = _row(right)
	for page_name in ["相处", "世界", "成长", "手记"]:
		_button(tabs, page_name, func(): _page(page_name))
	for page_name in ["相处", "世界", "成长", "手记"]:
		var page = VBoxContainer.new()
		page.add_theme_constant_override("separation", 12)
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right.add_child(page)
		pages[page_name] = page
	_build_home(pages["相处"])
	_build_world(pages["世界"])
	_build_growth(pages["成长"])
	_build_journal(pages["手记"])
	_page("相处")
	confirmation = ConfirmationDialog.new()
	confirmation.title = "一起确认"
	confirmation.min_size = Vector2i(560, 230)
	confirmation.theme = root.theme
	confirmation.ok_button_text = "确认"
	confirmation.cancel_button_text = "暂时保持"
	confirmation.confirmed.connect(func():
		world.update_pet(game.data)
		if confirm_action.is_valid():
			confirm_action.call())
	confirmation.canceled.connect(func(): world.update_pet(game.data))
	root.add_child(confirmation)
	ui.root = root
	var footer = _label(root, "系统居民优先体验  ·  外出每 30 秒推进一段  ·  可主动推进  ·  试玩反馈保存在本机", 14, muted)
	footer.position = Vector2(39, 862)
	footer.size = Vector2(1350, 26)

func _build_home(page: VBoxContainer) -> void:
	_label(page, "一起待一会儿", 23)
	_label(page, "陪伴会留下小小的动作变化。想去哪儿、怎么说话，可以在成长页一起决定。", 16, muted)
	_button(page, "摸摸头", func(): _act("pet"), "pet")
	var food = _row(page)
	_button(food, "喂果冻", func(): _act("feed", {"food": "果冻"}), "feed")
	_button(food, "喂谷物", func(): _act("feed", {"food": "谷物"}))
	_button(page, "一起追光球", _start_game, "game")
	_label(page, "和它说句话", 19)
	var chat = LineEdit.new()
	chat.placeholder_text = "我喜欢花，也想听详细一点"
	chat.max_length = 240
	chat.custom_minimum_size.y = 47
	chat.text_submitted.connect(func(_text): _send_chat())
	page.add_child(chat)
	ui.chat = chat
	_button(page, "说给它听", _send_chat, "send")
	ui.candidates = VBoxContainer.new()
	ui.candidates.add_theme_constant_override("separation", 8)
	page.add_child(ui.candidates)
	_label(page, "本轮使用本地规则回应。培养候选经你确认后保存。", 15, muted)

func _build_world(page: VBoxContainer) -> void:
	_label(page, "去外面碰碰运气", 23)
	ui.trip = _label(page, "", 17, muted)
	_button(page, "去花园观察", func(): _act("depart", {"route": "garden"}), "garden")
	_button(page, "去工坊尝试", func(): _act("depart", {"route": "workshop"}), "workshop")
	_button(page, "去广场交换发现", func(): _act("depart", {"route": "square"}), "square")
	_button(page, "这次让灵伴自己选", func(): _act("depart", {"route": "auto"}), "auto")
	_button(page, "推进一次游戏时段", func(): _act("advance"), "advance")
	_button(page, "回家休息", func(): _act("return"), "return")
	_label(page, "小蓝与小灰是系统居民。关闭游戏后，下次打开会按离线时长推进，最多带回三段新见闻。", 16, muted)

func _build_growth(page: VBoxContainer) -> void:
	_label(page, "慢慢长成自己的样子", 22)
	_label(page, "兴趣影响自主活动。表达习惯影响同一段见闻的讲述方式。", 16, muted)
	_button(page, "记住自然观察", func(): _act("remember", {"key": "nature", "text": "角色兴趣 · 自然观察"}), "nature")
	_button(page, "记住机关探索", func(): _act("remember", {"key": "craft", "text": "角色兴趣 · 机关探索"}), "craft")
	var styles = _row(page)
	_button(styles, "简短分享", func(): _act("remember", {"key": "brief", "text": "表达习惯 · 简短分享"}))
	_button(styles, "详细讲述", func(): _act("remember", {"key": "detail", "text": "表达习惯 · 详细讲述"}), "detail")
	_label(page, "已确认的培养记录", 19)
	ui.memories = VBoxContainer.new()
	ui.memories.add_theme_constant_override("separation", 7)
	page.add_child(ui.memories)
	_label(page, "移除记录会停止它影响未来。外形可以单独恢复，已发生的经历会留在手记里。", 15, muted)

func _build_journal(page: VBoxContainer) -> void:
	_label(page, "带回来的一点世界", 22)
	ui.items = _label(page, "", 17, muted)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 420
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	ui.journal = VBoxContainer.new()
	ui.journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.journal.add_theme_constant_override("separation", 15)
	scroll.add_child(ui.journal)
	_button(page, "再听一次最近的见闻", func():
		if not game.data.events.is_empty():
			_say(game.describe(game.data.events.back())))

func _page(page_name: String) -> void:
	for key in pages:
		pages[key].visible = key == page_name

func _show_creation() -> void:
	create_panel = PanelContainer.new()
	create_panel.position = Vector2(463, 236)
	create_panel.size = Vector2(515, 400)
	create_panel.add_theme_stylebox_override("panel", _box(Color("fffdf5"), 24, Color("b5cfc0")))
	ui.root.add_child(create_panel)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 17)
	create_panel.add_child(column)
	_label(column, "初次见面", 29)
	_label(column, "从一个名字、一种颜色开始。\n我们的故事可以慢慢长大。", 18, muted)
	var field = LineEdit.new()
	field.placeholder_text = "给它取个名字"
	field.text = "小蓝"
	field.max_length = 16
	field.custom_minimum_size.y = 48
	column.add_child(field)
	ui.name_input = field
	var picker = ColorPickerButton.new()
	picker.text = "选择初始颜色"
	picker.color = Color("8ac9db")
	picker.custom_minimum_size.y = 45
	column.add_child(picker)
	ui.color_input = picker
	_button(column, "你好，灵伴", func():
		if _act("create", {"name": field.text, "color": picker.color.to_html()}):
			create_panel.queue_free()
			create_panel = null
			_say("我有名字啦！摸摸我，或者和我玩一会儿吧。"), "create")
	field.grab_focus()

func _act(kind: String, args: Dictionary = {}) -> bool:
	var before = game.data.duplicate(true)
	var result = game.act(kind, args)
	if not result.ok:
		_say(result.text)
		return false
	if not game.save_to(save_folder):
		game.data = before
		_say("刚才的变化未能保存，进度已经恢复。请检查存档文件夹的写入权限。")
		return false
	world.react()
	match kind:
		"pet": _say("嘿嘿，摸到啦。和你一起待着真好。")
		"feed": _say("啊呜！谢谢你的%s。吃完想和你一起玩一会儿。" % args.get("food", "点心"))
		"remember": _say("记住啦。" + args.get("text", "") + "，以后可以随时调整。")
		"forget": _say("这条培养记录已经移除，之后会按新的方向相处。")
		"depart": _say("我去%s看看，回来讲给你听。" % State.ROUTE_NAMES[game.data.trip.route])
		"advance": _say("我回来啦！" + game.describe(game.data.events.back()))
		"return": _say("回到家啦。我们可以继续一起待着。")
		"evolve": _say("这是我们一起留下的新模样！我还记得一起玩、一起出门的事。")
		"restore": _say("换回这个模样啦。我们的经历还好好留着。")
	_refresh()
	return true

func _say(text: String) -> void:
	speech.text = text

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _refresh() -> void:
	var d = game.data
	ui.pet_name.text = d.name if d.created else "初生的混沌体"
	ui.pet_status.text = "在外面探索" if not d.trip.is_empty() else "在家，等你靠近"
	ui.stats.text = "陪伴互动  %d\n共同游戏  %d\n外出见闻  %d" % [d.care, d.games, d.visits]
	var conditions = [d.nature > 0 or d.craft > 0, d.games > 0, d.visits > 0]
	var milestones = ["确认一项兴趣", "一起玩一次游戏", "带回一次见闻"]
	var lines = []
	var total = 0
	for i in range(3):
		lines.append(("✓  " if conditions[i] else "○  ") + milestones[i])
		if conditions[i]: total += 1
	ui.milestones.text = "\n".join(lines)
	ui.progress.value = total
	ui.next_step.text = "可以看看新模样了。" if game.can_evolve() else "第一份成长已留下，可以继续调整培养方向。" if d.evolved else "明显进化会先让你预览。"
	ui.evolve.disabled = not game.can_evolve()
	ui.restore.disabled = not d.evolved
	for key in ["pet", "feed", "game", "send", "nature", "craft", "detail"]:
		ui[key].disabled = not d.created or not d.trip.is_empty()
	for key in ["garden", "workshop", "square", "auto"]:
		ui[key].disabled = not d.created or not d.trip.is_empty()
	ui.square.disabled = ui.square.disabled or d.events.is_empty()
	ui.advance.disabled = d.trip.is_empty()
	ui["return"].disabled = d.trip.is_empty()
	ui.trip.text = "外出后等待约 30 秒，或主动推进一个游戏时段。" if d.trip.is_empty() else "%s中。可以先离开，或推进一次时段看它归来。" % State.ROUTE_NAMES[d.trip.route]
	_clear(ui.memories)
	if d.memories.is_empty():
		_label(ui.memories, "还没有长期培养记录。", 16, muted)
	for memory in d.memories:
		var row = _row(ui.memories)
		var description = _label(row, memory.text, 16)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var forget_button = _button(row, "移除", func(): _act("forget", {"key": memory.key}))
		forget_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_clear(ui.journal)
	if d.events.is_empty():
		_label(ui.journal, "第一次相遇，正在路上。", 17, muted)
	var events = d.events.duplicate()
	events.reverse()
	for event in events:
		_label(ui.journal, event.title, 20)
		_label(ui.journal, event.fact, 16)
		_label(ui.journal, "%s · %s\n%s" % [event.item, event.mode, event.reason], 14, muted)
	var item_lines = []
	for item in d.items:
		item_lines.append("%s × %d" % [item, d.items[item]])
	ui.items.text = "   ".join(item_lines) if not item_lines.is_empty() else "还没有纪念物。"
	world.update_pet(d)
	status.text = "本地规则回应  ·  第 %d 次进度已保存" % game.sequence

func _send_chat() -> void:
	var text = ui.chat.text.strip_edges()
	if text.is_empty() or not game.data.created or not game.data.trip.is_empty():
		return
	var answer = game.local_reply(text)
	_say(answer.reply)
	ui.chat.text = ""
	_clear(ui.candidates)
	for candidate in answer.candidates:
		var candidate_button = _button(ui.candidates, "确认 · " + candidate.text, func(): _remember_candidate(candidate))
		candidate_button.set_meta("candidate_key", candidate.key)
	world.react()

func _remember_candidate(candidate: Dictionary) -> void:
	if _act("remember", candidate):
		for button in ui.candidates.get_children():
			if button.get_meta("candidate_key", "") == candidate.key:
				ui.candidates.remove_child(button)
				button.queue_free()

func _preview_growth() -> void:
	if not game.can_evolve():
		return
	world.update_pet(game.data, game.candidate_form())
	confirmation.dialog_text = "画面中的灵伴正在展示候选模样。\n\n变化来自你确认的兴趣、共同游戏和外出见闻。\n接受后可切换回上一外形。暂时保持会恢复当前模样。"
	confirm_action = func(): _act("evolve")
	confirmation.popup_centered()

func _start_game() -> void:
	if not game.data.created or not game.data.trip.is_empty():
		_say("等我回家，就可以一起玩了。")
		return
	mini = Window.new()
	mini.title = "一起追光球"
	mini.size = Vector2i(620, 290)
	mini.transient = true
	mini.exclusive = true
	mini.theme = ui.root.theme
	mini.close_requested.connect(_cancel_game)
	mini.window_input.connect(_mini_key)
	add_child(mini)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	mini.add_child(margin)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	_label(column, "光点来到绿色区域，点“接住”或按空格。", 20)
	mini_label = _label(column, "", 18)
	var bar_holder = Control.new()
	bar_holder.custom_minimum_size.y = 35
	column.add_child(bar_holder)
	mini_bar = ProgressBar.new()
	mini_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mini_bar.show_percentage = false
	bar_holder.add_child(mini_bar)
	var target = ColorRect.new()
	target.color = Color(0.35, 0.75, 0.56, 0.4)
	target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target.anchor_left = 0.35
	target.anchor_right = 0.65
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(target)
	_button(column, "接住", _hit, "hit")
	mini_phase = 0
	mini_attempts = 0
	mini_hits = 0
	mini_active = true
	mini.popup_centered()
	_update_game_label()

func _cancel_game() -> void:
	mini_active = false
	mini.hide()
	mini.queue_free()

func _hit() -> void:
	if not mini_active:
		return
	mini_attempts += 1
	if mini_value >= 0.35 and mini_value <= 0.65:
		mini_hits += 1
	mini_phase += 0.8
	_update_game_label()
	if mini_attempts >= 5:
		_cancel_game()
		if _act("game"):
			_say("一起接住了 %d 次光！能和你玩这一轮，我很开心。" % mini_hits)

func _update_game_label() -> void:
	mini_label.text = "第 %d / 5 次  ·  已接住 %d 次  ·  没接住也可以继续" % [mini_attempts + 1, mini_hits]

func _mini_key(event: InputEvent) -> void:
	if mini_active and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_hit()
		mini.set_input_as_handled()

func _process(delta: float) -> void:
	pulse += delta
	if mini_active:
		mini_phase += delta * 1.5
		mini_value = (sin(mini_phase) + 1.0) / 2.0
		mini_bar.value = mini_value * 100
	var second = int(pulse)
	if second != last_second and game.data.created and not game.data.trip.is_empty():
		last_second = second
		var before = game.data.duplicate(true)
		if game.reconcile(Time.get_unix_time_from_system()) > 0:
			if game.save_to(save_folder):
				world.react()
				_say("我回来啦！" + game.describe(game.data.events.back()))
				_refresh()
			else:
				game.data = before
				_say("这次归来暂时未保存，进度已恢复。")

func _feedback() -> void:
	var dialog = AcceptDialog.new()
	dialog.title = "记下这一轮的感受"
	dialog.min_size = Vector2i(650, 400)
	dialog.theme = ui.root.theme
	dialog.ok_button_text = "保存到本机"
	var field = TextEdit.new()
	field.custom_minimum_size = Vector2(590, 285)
	field.placeholder_text = "哪一刻最像在陪伴？哪里无聊或卡住？希望灵伴再多做什么？"
	dialog.add_child(field)
	dialog.confirmed.connect(func():
		var filename = "feedback-%s.txt" % str(Time.get_unix_time_from_system()).replace(".", "-")
		var file = FileAccess.open(save_folder.path_join(filename), FileAccess.WRITE)
		if file == null:
			_say("反馈还没能保存，请稍后再试。")
		else:
			file.store_string(field.text)
			file.flush()
			var success = file.get_error() == OK
			file.close()
			_say("反馈已保存在本机存档文件夹。谢谢你告诉我。" if success else "反馈保存失败，请稍后再试。")
		dialog.queue_free())
	dialog.canceled.connect(func(): dialog.queue_free())
	ui.root.add_child(dialog)
	dialog.popup_centered()
