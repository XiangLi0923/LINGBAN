extends SceneTree
const State = preload("res://state.gd")
const Echo = preload("res://echo.gd")
var errors = 0
func test(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)
	else:
		print("PASS ",label)

func _initialize() -> void:
	var folder = ProjectSettings.globalize_path("res://qa/echo-%s-%s" % [OS.get_process_id(),Time.get_ticks_usec()])
	var s = State.new()
	test(not s.act("echo_go",{"route":"gear"},10).ok,"uncreated blocked")
	s.act("create",{"name":"栀子","interest":"gear","detail":true})
	test(s.data.style == "detail" and s.data.echo.interest == "gear","creation choices")
	s.act("game",{"hits":3})
	test(Echo.propose(s.data).route == "glass" and "风铃桥" in Echo.propose(s.data).why,"disagreement with cause")
	test(s.act("echo_decline").ok and s.data.games == 1,"decline retains play")
	test(not s.act("echo_go",{"route":"other"}).ok,"unknown destination blocked")
	test(s.act("echo_go",{"route":"glass"},10).ok,"single approval")
	test(not s.act("echo_go",{"route":"leaf"},20).ok,"duplicate blocked")
	test(s.act("echo_pause",{},25).ok and s.save_to(folder),"pause persists")
	s = State.new()
	test(s.load_from(folder) and not s.act("echo_return",{},9999).ok,"paused offline")
	test(s.act("echo_resume",{},10000).ok and s.data.echo.due == 10030,"resume remaining")
	test(s.act("echo_cancel",{},10002).ok and not s.act("echo_return",{},11000).ok,"revoke prevents return")
	test(s.act("echo_interest",{"route":"leaf"}).ok,"correct interest")
	test(s.act("echo_go",{"route":"gear"},12000).ok and s.save_to(folder),"manual pick")
	s = State.new()
	test(s.load_from(folder) and not s.act("echo_return",{},12044).ok,"early return blocked")
	test(s.act("echo_return",{"opening":true},90000).ok and s.data.echo.core == "gear","offline once")
	test(not s.act("echo_return",{},99000).ok and not s.data.echo.seen,"idempotent return")
	test(s.act("square_resident",{"mode":"companion"}).ok and s.data.square.lamps[0].pieces == ["gear","glass"],"core guides lamp")
	test(s.act("square_home").ok and s.save_to(folder),"hang and persist")
	var old = s.data.square.home
	s = State.new()
	test(s.load_from(folder) and old == s.data.square.home and s.data.echo.first == 3 and s.data.echo.log.size() >= 8,"restart complete")
	test(s.act("echo_read").ok and s.data.echo.seen,"acknowledge")
	var broken = s.data.duplicate(true)
	broken.echo.route = "missing"
	test(not s._valid(broken),"invalid route rejected")
	for i in 50:
		s.act("echo_interest",{"route":"leaf"})
	test(s.data.echo.log.size() == 32 and s._valid(s.data),"bounded history")
	for key in Echo.ROUTES:
		var r = State.new()
		r.act("create",{"name":"灯"})
		r.act("echo_decline")
		r.act("square_resident",{"piece":key})
		test(r.data.square.lamps[0].pieces[0] != r.data.square.lamps[0].pieces[1],"complement " + key)
	quit(errors)
