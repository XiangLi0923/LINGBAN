extends SceneTree
var scene
var ui
var fail=0
func check(ok,label):
	if not ok: fail+=1
	print("PASS " if ok else "FAILED ",label)
func _initialize(): run.call_deferred()
func snap(key):
	for i in 4: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var dir=OS.get_environment("LINGBAN_SHOTS")
		if dir!="": check(root.get_texture().get_image().save_png(dir.path_join(key+".png"))==OK,key)
func mouse(pos,down):
	var ev=InputEventMouseButton.new()
	ev.position=pos+ui.position
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=down
	root.push_input(ev,true)
func tap(k):
	await process_frame
	await process_frame
	if not ui.zones.has(k):
		check(false,"missing "+k+str(ui.zones.keys()))
		return
	var p=ui.zones[k].get_center()*ui.scale
	mouse(p,true)
	mouse(p,false)
	await process_frame
func tick(n):
	scene.manual_time+=n
	scene._advance(scene.manual_time)
func key(code, repeat=false, reverse=false):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	ev.echo=repeat
	ev.shift_pressed=reverse
	root.push_input(ev,true)
	await process_frame
func run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.manual_time=1700000000
	ui=scene.ui.island
	for f in ["dusk","starlight","world","companion","journey","watering","sprites"]:
		check(not FileAccess.file_exists("res://"+f+".gd"),"exclude "+f)
	check(scene.world.sprites.image.get_region(Rect2i(0,0,1024,256)).get_used_rect().size==Vector2i.ZERO,"prototype poses stripped")
	await snap("welcome")
	await tap("pet")
	await tap("close")
	await tap("pet")
	await key(KEY_TAB)
	await key(KEY_TAB,false,true)
	await key(KEY_ENTER)
	check(ui.entry.has_focus(),"keyboard can return to the name field after tabbing out")
	if ui.panel!="name": await tap("pet")
	await tap("fur2")
	await tap("fur0")
	await tap("adopt")
	await snap("home")
	check(ui.zones.has_all(["pet","hook","care","play","food","garden","square","book","home","travel","ferry","sound","motion","games","desktop"]),"home connects")
	var original_sound=scene.chimes.enabled
	await tap("sound")
	check(scene.chimes.enabled!=original_sound,"sound changes from its startup setting")
	await tap("sound")
	check(scene.chimes.enabled==original_sound,"sound restores its startup setting")
	await tap("care")
	await snap("care")
	await tap("stroke")
	await tap("care")
	await tap("snack")
	ui._process(1.2)
	await key(KEY_ESCAPE)
	check(ui.d.care==1 and ui.snack<0,"escape cancels snack")
	await tap("food")
	check(ui.snack>=0,"single fast tap on food")
	for i in 41: ui._process(.1)
	check(ui.d.care==2 and scene.game.full(scene._now()),"tap meal delivered exactly once")
	await tap("care")
	await tap("wipe")
	ui._process(.5)
	await snap("wash")
	await key(KEY_ESCAPE)
	check(ui.d.care==2 and ui.washing<0,"escape cancels wash")
	await tap("care")
	await tap("wipe")
	ui._process(2.3)
	check(ui.d.care==3 and scene.game.wellness(scene._now()).stage==1,"shared bond")
	await tap("games")
	await snap("games")
	check(ui.zones.size()==4 and ui.zones.has_all(["play","wind","ferry","close"]),"three available")
	await tap("play")
	await snap("five")
	await key(KEY_LEFT)
	check(ui.round_id>=0 and ui.goal.x<640,"keyboard move")
	var before=ui.goal.x
	await key(KEY_LEFT,true)
	check(ui.goal.x<before,"holding arrow keeps moving in star games")
	await tap("close")
	await tap("games")
	await tap("wind")
	await snap("wind")
	for i in 15: ui._process(1.76)
	check(ui.panel=="score" and ui.e.has("wind"),"wind score")
	await tap("play")
	for i in 5: ui._process(2.1)
	await snap("score")
	await tap("close")
	await tap("motion")
	await tap("games")
	await tap("play")
	await snap("calm")
	for i in 5: await tap("catch")
	check(ui.panel=="" and ui.d.games==2,"calm finished")
	await tap("motion")
	await tap("games")
	await tap("ferry")
	await tap("begin")
	await snap("cross")
	await tap("mirror0")
	await tap("undo")
	await tap("hint")
	await tap("reset")
	await tap("leave")
	check(ui.panel=="" and ui.room=="home","ferry return")
	await tap("book")
	await tap("travel")
	await tap("pick2")
	await tap("prefer")
	await tap("decline")
	await tap("travel")
	await tap("go")
	await tap("travel")
	await tap("cancel")
	await tap("garden")
	await snap("garden")
	await tap("square")
	await tap("friend")
	await tap("pieceleaf")
	await tap("pieceglass")
	await tap("piecegear")
	await tap("lamp")
	await tap("take")
	await tap("skyview")
	await snap("stars")
	for i in 5:
		await tap("memory"+str(i))
		check(ui.memory==i,"recall "+str(i))
	await tap("close")
	await tap("letter")
	await tap("music")
	await tap("letter")
	await tap("flower")
	await tap("port")
	await tap("back")
	await tap("pet")
	await tap("pet")
	await tap("care")
	await snap("mature")
	await tap("close")
	await tap("square")
	await snap("plaza")
	await tap("home")
	await snap("lamp")
	var reload=scene.State.new()
	check(reload.load_from(scene.save_folder) and reload.wellness(scene._now()).stage==2 and reload.data.square.home!="","new stage and lamp saved")
	print("PLAYER FAILURES ",fail)
	quit(fail)
