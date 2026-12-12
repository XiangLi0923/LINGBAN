extends SceneTree
const State=preload("res://state.gd")
func _initialize():
	var s=State.new()
	var path=OS.get_environment("OLD_FIXTURE")
	var ok=s.import_previous(path)
	if not ok:
		print("OLD IMPORT FAILED")
		quit(1)
		return
	print("0.8 IMPORT ",s.data.echo.cards," best=",s.data.echo.best)
	ok=s.data.echo.cards==["leaf"] and int(s.data.echo.best)==5 and s.data.square.home!=""
	for bad in [{"cards":["leaf","leaf"]},{"secrets":["gear"]},{"best":8},{"pin":"leaf"},{"song":true}]:
		var sample=s.data.duplicate(true)
		sample.echo.merge(bad,true)
		if s._valid(sample): ok=false
	ok=ok and not s.act("echo_pin",{"route":"gear"}).ok and not s.act("echo_song").ok
	print("IMPORT AND VALIDATION ",ok)
	quit(0 if ok else 1)
