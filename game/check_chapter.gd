extends SceneTree
const State = preload("res://state.gd")
var scene
var failures = 0
var frames = DisplayServer.get_name() != "headless"
func expect(ok: bool, label: String) -> void:
	if ok:
		print("PASS ",label)
	else:
		push_error(label)
		failures += 1

func snap(key: String) -> void:
	for i in 5:
		await process_frame
	if frames:
		await RenderingServer.frame_post_draw
		var target = OS.get_environment("LINGBAN_SHOTS")
		if target != "":
			var picture = root.get_texture().get_image()
			expect(picture.save_png(target.path_join(key+".png")) == OK,"render "+key)
	if key != "title":
		print("LAYOUT ",key," ",scene.ui.spread.size," ",scene.ui.next_step.get_global_rect()," ",scene.ui.sidebar.size)
		if scene.game.data.created:
			expect(scene.ui.next_step.get_global_rect().end.x <= root.size.x and scene.ui.next_step.get_global_rect().end.y <= root.size.y,"on-screen action "+key)

func tick(delta: float) -> void:
	scene.manual_time += delta
	scene._advance(scene.manual_time)
	scene._refresh()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280,800)
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.manual_time = 1700000000
	var u = scene.ui
	if u.has("enter"):
		await snap("title")
		u.enter.pressed.emit()
	await snap("create")
	u.name_input.text = "小满"
	u.interest.select(2)
	u.colors.select(1)
	u.create.pressed.emit()
	expect(scene.game.data.echo.interest == "gear","create and select")
	await snap("home")
	u.next_step.pressed.emit()
	expect(scene.game.data.care == 1,"touch from guide")
	u.next_step.pressed.emit()
	await snap("chase")
	for i in 5:
		scene.mini_value = 0.5
		u.hit.pressed.emit()
	expect(scene.game.data.echo.first == 5,"play")
	u.next_step.pressed.emit()
	expect(scene.view == "garden","garden")
	for i in 2:
		u.next_step.pressed.emit()
		tick(5)
	expect(scene.game.data.garden.wild == 2,"seed to sprout")
	await snap("garden")
	u.next_step.pressed.emit()
	for i in 3:
		scene.watering.select_plant(i)
		scene.watering.hold(true)
		scene.watering._process(1.2)
	await process_frame
	tick(5)
	u.next_step.pressed.emit()
	tick(5)
	expect(scene.game.data.garden.wild == 4,"water and flower")
	await snap("wish")
	u.next_step.pressed.emit()
	await snap("proposal")
	u.approve.pressed.emit()
	await process_frame
	expect(scene.game.data.echo.phase == "flying","approve")
	tick(46)
	expect(scene.game.data.echo.core == "leaf","return")
	u.next_step.pressed.emit()
	expect(scene.view == "journal" and scene.game.data.echo.seen,"read")
	u.tab_square.pressed.emit()
	u.next_step.pressed.emit()
	expect(scene.game.data.echo.met,"meet")
	u.square_delegate.button_pressed = true
	u.next_step.pressed.emit()
	await snap("workshop")
	u.ignite.pressed.emit()
	await snap("square")
	u.next_step.pressed.emit()
	expect(scene.view == "home" and scene.game.data.square.home != "","home lamp")
	await snap("window")
	u.sky.pressed.emit()
	await snap("sky")
	u.stars.play(3)
	expect("叶背" in u.stars.story.text,"map plays actual discovery")
	u.stars.get_window().hide()
	u.stars.get_window().queue_free()
	await process_frame
	u.letter.pressed.emit()
	await snap("letter")
	u.letter_music.pressed.emit()
	await process_frame
	expect(scene.game.data.echo.letter == "music","local letter decorates window")
	var reopened = State.new()
	expect(reopened.load_from(scene.save_folder) and reopened.data.echo.letter == "music" and reopened.data.echo.core == "leaf" and reopened.data.square.home == scene.game.data.square.home,"real persisted lamp and echo")
	u.next_step.pressed.emit()
	await snap("journal")
	expect(scene.view == "journal","epilogue")
	print("CHAPTER FAILURES ",failures)
	quit(failures)
