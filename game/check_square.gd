extends SceneTree

const State = preload("res://state.gd")
const Square = preload("res://square.gd")
var failures = 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
	else:
		print("PASS " + label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host = State.new()
	var guest = State.new()
	host.act("create", {"name": "测试阿团"})
	guest.act("create", {"name": "测试晚星"})
	var folder = ProjectSettings.globalize_path("res://qa/square-%d" % Time.get_ticks_usec())
	host.data.version = 6
	host.data.erase("echo")
	host.data.erase("square")
	check(host.save_to(folder), "create isolated legacy V0.6 save")
	host = State.new()
	check(host.load_from(folder) and host.data.name == "测试阿团" and host.data.square.lamps.is_empty(), "old save gains an empty square while preserving the companion")
	host.act("remember", {"key":"nature", "text":"植物"})
	check(host.act("square_offer", {"mode":"companion"}).ok and host.data.square.offer.piece == "leaf", "companion interest chooses leaf material")
	var offer = Square.encode(host.data.square.offer)
	check(not host.act("square_accept", {"code": offer}).ok, "own invite is rejected")
	check(guest.act("square_accept", {"code": offer, "piece":"gear"}).ok, "receiver contributes a different material")
	var reply = Square.encode(guest.data.square.lamps[0].reply)
	check(host.act("square_accept", {"code": reply}).ok and host.data.square.offer.is_empty(), "reply closes the matching invite")
	check(host.data.square.lamps[0].id == guest.data.square.lamps[0].id and host.data.square.lamps[0].pieces == ["leaf", "gear"], "two saves agree on lamp identity and colors")
	check(not host.act("square_accept", {"code": reply}).ok, "replayed reply does not duplicate lamp")
	check(host.act("square_resident").ok and not host.act("square_resident").ok, "system resident is playable exactly once per world")
	check(host.act("square_home").ok and host.save_to(folder), "place a completed lamp at home and save")
	var reopened = State.new()
	check(reopened.load_from(folder) and reopened.data.square.home == host.data.square.home, "home placement survives reopening")
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.game.data = reopened.data
	scene._page("square")
	await process_frame
	check(scene.ui.square_panel.visible and scene.world.location_name == "square" and scene.world.art.has("square"), "plaza is reachable through the main scene")
	scene._page("journal")
	check(scene.ui.journal_panel.visible, "switching from plaza to old journal remains usable")
	quit(failures)
