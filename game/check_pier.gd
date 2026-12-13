extends "res://check_island.gd"
func press(code):
	for b in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=code
		ev.pressed=b
		root.push_input(ev,true)
	await process_frame
func select(k):
	await process_frame
	await process_frame
	if not ui.zones.has(k):
		check(false,"missing "+k+str(ui.zones.keys()))
		return
	for i in ui.zones.size()+1:
		if ui.cursor==k: break
		await press(KEY_TAB)
	check(ui.cursor==k,"focus "+k)
	await press(KEY_ENTER)
func run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	ui=scene.ui.island
	scene.world.still=true
	await tap("pet")
	await tap("adopt")
	await tap("travel")
	await tap("decline")
	await tap("hook")
	await tap("resident")
	await tap("piecegear")
	await tap("lamp")
	await tap("take")
	check(ui.e.phase=="declined" and ui.d.square.home!="" and ui.e.letter=="","local without letter")
	await tap("port")
	await tap("back")
	await tap("port")
	await tap("go")
	for r in ["quiet","chime"]:
		if r=="chime":
			await select("remove")
			await select("redo")
		await select("suggest" if r=="quiet" else "chime")
		await snap(r+"-preview")
		await select("accept")
		for i in [2,0,1]:
			await select("post"+str(i))
			await process_frame
			if r=="quiet": await select("right" if i==1 else "left")
			else:
				await select("left")
				if i==1: await select("right")
				if i!=0: await select("left")
			await select("confirm")
			if i==2:
				await select("pick")
				await select("chime" if r=="quiet" else "quiet")
				await press(KEY_ESCAPE)
				await press(KEY_ESCAPE)
				check(ui.d.harbor.marks==4,"cancel switch")
		await snap(r+"-placed")
		await select("test")
		await select("post2")
		check(scene.game.dock.trial==0,"order")
		for i in 3: await select("post"+str(i))
		await select("light")
		await select("returnhome")
		await select("port")
		await snap(r+"-home")
		await select("port")
		await select("flip")
		await snap(r+"-visit")
		check(ui.d.harbor.phase=="revisited" and ui.d.harbor.last_route==r,"revisited "+r)
	check(ui.d.harbor.events.size()==2,"events")
	print("PIER FAILURES ",fail)
	quit(fail)
