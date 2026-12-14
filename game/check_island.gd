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
func run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.manual_time=1700000000
	ui=scene.ui.island
	await snap("welcome")
	await tap("pet")
	await tap("fur1")
	await snap("name")
	check(ui.fur==1,"fur selection")
	await tap("fur0")
	await tap("adopt")
	check(ui.d.created,"adopt")
	ui.jump=0
	await snap("home")
	await tap("pet")
	mouse(Vector2(410,735)*ui.scale,true)
	mouse((ui.foot-Vector2(0,90))*ui.scale,false)
	check(ui.d.care==1 and ui.snack>=0,"no early bite")
	for i in 41: ui._process(.1)
	check(ui.d.care==2,"feed and pet")
	await tap("play")
	for i in 5:
		for j in 20:
			var ev=InputEventMouseMotion.new()
			ev.position=Vector2(ui.star.x,611)*ui.scale+ui.position
			root.push_input(ev,true)
			ui._process((1.95-.14*i)/20+.0001)
			if i==0 and j==10: await snap("stars")
	check(ui.d.games==1 and ui.e.best==5,"catch stars")
	await tap("close")
	await tap("garden")
	for i in 2:
		await tap("plant")
		tick(5)
	await snap("garden")
	await tap("water0")
	check(ui.wet.is_empty(),"short hold cancelled")
	for i in 3:
		await process_frame
		await process_frame
		var water_point=ui.zones["water"+str(i)].get_center()*ui.scale
		mouse(water_point,true)
		ui._process(.6)
		mouse(water_point,false)
	tick(5)
	await tap("plant")
	tick(5)
	check(ui.d.garden.wild==4,"bloom")
	await tap("plant")
	tick(5)
	await tap("travel")
	await snap("travel")
	check(ui.choice==0 and "镜水湾" in scene.Echo.propose(ui.d).why,"own choice")
	await tap("go")
	await tap("travel")
	await tap("pause")
	tick(80)
	check(ui.e.phase=="paused","paused")
	await tap("travel")
	await tap("resume")
	var folder=scene.save_folder
	scene.game=scene.State.new()
	check(scene.game.load_from(folder),"restart")
	tick(48)
	tick(120)
	await snap("post")
	check(ui.e.cards==["leaf"] and ui.panel=="post","single return")
	await tap("secret")
	for i in [1,2]:
		await tap("travel")
		await tap("pick"+str(i))
		await tap("go")
		tick(48)
		await snap("post"+str(i))
		await tap("secret")
	await tap("book")
	await snap("book")
	await tap("close")
	await tap("duet")
	ui.duet.update(.7,scene.chimes)
	await snap("duet")
	for n in 3:
		for j in 7: ui.duet.update(2,scene.chimes)
		for v in ui.duet.phrase.duplicate(): await tap("note"+str(v))
	check(ui.e.get("song",false),"duet")
	await tap("close")
	await tap("square")
	await tap("friend")
	await tap("lamp")
	await snap("square")
	await tap("hang")
	await tap("letter")
	await tap("flower")
	ui.jump=0
	ui.life=0
	ui.sparks.clear()
	await snap("final")
	var s=scene.State.new()
	check(s.load_from(folder) and s.data.echo.get("song",false) and s.data.echo.secrets.size()==3 and s.data.echo.pin=="gear" and s.data.square.home!="" and s.data.echo.letter=="garden" and s.data.garden.round==1,"all rewards saved")
	await tap("games")
	await snap("games")
	check(ui.panel=="games" and ui.zones.has_all(["wind","play","duet","ferry","close"]) and ui.zones.size()==5,"only playable titles")
	await tap("close")
	check(ui.visible and ui.panel=="","return to island")
	print("ISLAND FAILURES ",fail)
	quit(fail)
