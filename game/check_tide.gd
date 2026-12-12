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
const Puzzle=preload("res://tide.gd")
func run():
 for n in 6:
  for rev in [true,false]:
   var p=Puzzle.new()
   p.setup(n,rev)
   check(not p.reached,"initial "+str(n))
   p.mirrors=p.answer.duplicate()
   p.trace()
   check(p.reached,"solution "+str(n))
 var randoms=true
 for i in 500:
  var q=Puzzle.new()
  q.remix()
  if q.reached: randoms=false
  q.mirrors=q.answer.duplicate()
  q.trace()
  if not q.reached: randoms=false
 check(randoms,"500 random puzzles")
 scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 ui=scene.ui.island
 await snap("entrance")
 await tap("pet")
 await tap("adopt")
 await tap("ferry")
 await snap("arrival")
 for n in 6:
  await tap("begin")
  var p=ui.ferry.board
  check(not scene.game.act("echo_cross",{"step":n,"turns":p.mirrors,"pick":"boat"}).ok,"blocked unsolved")
  if n==0:
   await tap("hint")
   await tap("mirror0")
   await tap("undo")
   check(p.flips==0,"undo")
  for i in p.tiles.size():
   if p.answer[i]!=p.mirrors[i]: await tap("mirror"+str(i))
  if n==3 or n==5: await snap("lake"+str(n))
  check(p.reached,"connected "+str(n))
  await tap("boat" if n%2==0 else "shore")
  var s=scene.State.new()
  check(s.load_from(scene.save_folder) and s.data.echo.tide.route.size()==n+1,"save night "+str(n))
  await tap("next")
 await snap("promise")
 await tap("wishboat")
 await tap("ask")
 await tap("wishshore")
 await tap("random")
 await tap("reset")
 var b=ui.ferry.board
 for i in b.tiles.size():
  if b.answer[i]!=b.mirrors[i]: await tap("mirror"+str(i))
 check(b.reached,"freeplay")
 await tap("end")
 await tap("ask")
 await tap("wishask")
 await tap("random")
 b=ui.ferry.board
 for i in b.tiles.size():
  if b.answer[i]!=b.mirrors[i]: await tap("mirror"+str(i))
 await tap("shore")
 check(ui.ferry.mode=="thanks","ask each time")
 await tap("end")
 await tap("log")
 await snap("log")
 await tap("again3")
 await tap("begin")
 await tap("leave")
 check(ui.e.tide.wish=="ask" and ui.e.tide.route.size()==6,"corrected")
 await tap("play")
 for i in 5: ui._process(2.01)
 await tap("wind")
 for i in 15:
  ui._process(.33)
  if i==4: await snap("wind")
  ui._process(1.4)
 check(ui.e.has("wind"),"wind")
 var saved=scene.State.new()
 check(saved.load_from(scene.save_folder) and saved.data.echo.has("wind"),"wind save")
 print("TIDE FAILURES ",fail)
 quit(fail)
