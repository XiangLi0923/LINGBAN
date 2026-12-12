extends SceneTree
## Run each stage in a separate process with a new test directory.
const State = preload("res://state.gd")
var folder = OS.get_environment("LINGBAN_DATA_PATH")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not folder.get_file().begins_with("restart-fixture-") or not folder.contains("qa"):
		quit(2)
		return
	var args = OS.get_cmdline_user_args()
	if "seed" in args:
		if DirAccess.dir_exists_absolute(folder):
			quit(3)
			return
		var s = State.new()
		s.act("create",{"name":"初雪","interest":"glass"})
		s.act("square_resident",{"piece":"gear"})
		s.act("square_home")
		s.act("echo_letter",{"answer":"garden"})
		s.act("echo_go",{"route":"leaf"},Time.get_unix_time_from_system() - (0 if "real" in args else 52))
		quit(0 if s.save_to(folder) else 4)
		return
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in range(20):
		await process_frame
	var d = scene.game.data
	var count = 0
	for entry in d.echo.log:
		if "重开后推演" in entry:
			count += 1
	var ok = count == 1 and d.echo.core == "leaf" and d.echo.phase == "returned" and d.echo.letter == "garden" and d.square.home == d.square.lamps[0].id and (scene.ui.island.panel=="post" if "first" in args else scene.ui.island.panel=="") and d.echo.cards==["leaf"]
	print("RESTART ",ok," returns=",count," sequence=",scene.game.sequence)
	scene.ui.island.action("close")
	await process_frame
	scene.ui.island.action("sound")
	if "first" in args:
		ok = ok and not scene.chimes.enabled and scene.game.sequence == 3
	else:
		ok = ok and scene.chimes.enabled and scene.game.sequence == 3
	scene.chimes.set_process(false)
	await create_timer(1.8).timeout
	quit(0 if ok else 1)
