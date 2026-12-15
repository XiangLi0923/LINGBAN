extends Node
## Shipping root. The archived prototype and its UI are never constructed.
const Echo = preload("res://echo.gd")
var chimes = preload("res://chimes.gd").new()
const Square = preload("res://square.gd")
const State = preload("res://state.gd")
const Garden = preload("res://garden.gd")
const COLORS = ["#90baa7", "#8ab9c7", "#ddad8a", "#b9aacb", "#d4c680"]
var game=State.new()
var title_font: Font
var qa_mode=false
var manual_time=-1.0
var save_folder=""
var legacy_hint=""
var clock_accum=0.0
var world={"art":{},"sprites":preload("res://island_props.gd").new(),"still":false}
var ui={"root":Control.new(),"speech":{"text":""}}
var journey=self

func _input(event):
	if OS.get_environment("LINGBAN_HOUSE")=="1" and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F10:
		get_viewport().set_input_as_handled()
		get_tree().quit()

func _ready() -> void:
	qa_mode = "--qa" in OS.get_cmdline_user_args()
	get_window().title="灵伴 · 浮光岛"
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
	world.still=prefs.get_value("play","still",false)==true
	add_child(ui.root)
	ui.root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.root.theme=_skin()
	if not world.sprites.load_atlas(): push_error("Missing props")
	for key in ["home","garden","square"]:
		var bg=Image.new()
		var err=bg.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art/square.webp")) if key=="square" else bg.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+key+".png"))
		if err!=OK:
			push_error("Missing background "+key)
			get_tree().quit(3)
			return
		world.art[key]=ImageTexture.create_from_image(bg)
	_advance(_now(),true)
	ui.island=preload("res://island.gd").new()
	ui.root.add_child(ui.island)
	ui.island.setup(self)
	print("LINGBAN ISLAND READY ",ProjectSettings.get_setting("application/config/version")," places=5")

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
	if not chimes.enabled:
		for voice in chimes.get_children():
			voice.queue_free()
	else:
		chimes.ring(523.25)

func _motion_toggle() -> void:
	world.still = not world.still
	_preferences()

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
	return theme

func resident_done():
	for lamp in game.data.square.lamps:
		if lamp.source=="resident": return true
	return false

func _say(value):
	ui.speech.text=value
	if ui.has("island"): ui.island.speak(value)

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
		_say("刚才的变化没有写入。已保留原进度，请检查存档目录能否写入。")
		return false
	chimes.ring(783.99 if kind in ["square_home","echo_return","square_resident"] else 523.25)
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
		_say("花园进度保存失败，稍后重试。")
		return false
	return true

func _process(delta):
	clock_accum+=delta
	if clock_accum>=.45:
		clock_accum=0
		_advance(_now())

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
	return true

func sky():
	ui.island.panel="stars"
	ui.island.memory=4
	chimes.ring(587.33)
