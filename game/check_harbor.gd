extends SceneTree
var s
var failed=0
func test(ok,k):
 if not ok: failed+=1
 print("PASS " if ok else "FAIL ",k)
func do_it(k,a={},yes=true):
 a.revision=int(s.game.data.harbor.revision)
 var n=s.game.sequence
 var old=JSON.stringify(s.game.data)
 var ok=s._act("harbor."+k,a)
 test(ok==yes and s.game.sequence==n+int(yes) and (yes or old==JSON.stringify(s.game.data)),k+" "+str(yes))
func scene_dir(): return s.save_folder.path_join("future")
func _initialize(): run.call_deferred()
func run():
 s=load("res://main.tscn").instantiate()
 root.add_child(s)
 var g=s.game
 var raw=OS.get_environment("OLD_FIXTURE")
 test(g.import_previous(raw) and g.data.version==8 and g.data.echo.phase=="declined","migration")
 var future=scene_dir()
 var writer=s.State.new()
 writer.data=g.data.duplicate(true)
 writer.save_to(future)
 writer.data.version=9
 writer.save_to(future)
 var reader=s.State.new()
 test(not reader.load_from(future) and reader.newer and not reader.save_to(future),"future slot protected")
 var lamp=g.data.square.home
 var id=g.data.square.id
 g.data.square.id=""
 var invalid=g.act("square_accept",{"code":"oops"})
 test(not invalid.ok and g.data.square.id=="","reject")
 g.data.square.id=id
 g.dock.enter("window")
 g.data.square.home=""
 do_it("invite",{},false)
 g.data.square.home=lamp
 do_it("invite")
 g.dock.enter("dock",lamp)
 do_it("start")
 var path=s.save_folder
 for route in ["quiet","chime"]:
  g.dock.enter("dock")
  if route=="chime":
   do_it("rework",{"confirmed":true})
   test(g.data.harbor.last_route=="quiet","service")
  g.dock.preview=route
  do_it("choose",{"route":route,"picker":"player","confirmed":true})
  var snapshot=g.data.duplicate(true)
  for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
   g.data=snapshot.duplicate(true)
   var passed=true
   for j in order:
    g.dock.arrive(j,g.data.harbor)
    passed=passed and g.act("harbor.place",{"revision":int(g.data.harbor.revision),"mark":g.Harbor.MARKS[j]}).ok
   test(passed and g.data.harbor.marks==7,"order "+str(order))
  g.data=snapshot.duplicate(true)
  var rev=int(g.data.harbor.revision)
  g.dock.arrive(0,g.data.harbor)
  test(not g.act("harbor.place",{"revision":rev-1,"mark":"near"}).ok,"stale revision")
  for i in [2,0,0,1]:
   g.dock.arrive(i,g.data.harbor)
   var a={"mark":g.Harbor.MARKS[i]}
   if i==1:
    s.save_folder="res://main.gd/bad"
    do_it("place",a,false)
    s.save_folder=path
    test(g.load_from(path) and g.data.harbor.marks==5,"recover 5")
    g.dock.enter("dock")
    g.dock.arrive(i,g.data.harbor)
   do_it("place",a,not (int(g.data.harbor.marks)&(1<<i)))
  g.dock.begin(g.data.harbor)
  for i in [2,0,1,2]: g.dock.arrive(i,g.data.harbor)
  test(g.load_from(path) and g.data.harbor.marks==7,"resume")
  g.dock.enter("dock")
  do_it("light",{"confirmed":true},false)
  g.dock.begin(g.data.harbor)
  for i in [0,1,2]: g.dock.arrive(i,g.data.harbor)
  s.save_folder="res://main.gd/bad"
  do_it("light",{"confirmed":true},false)
  s.save_folder=path
  do_it("light",{"confirmed":true})
  do_it("light",{"confirmed":true},false)
  test(g.load_from(path) and g.data.harbor.phase=="lit","lit")
  g.dock.enter("window")
  do_it("home")
  g.dock.enter("dock")
  do_it("revisit")
  do_it("revisit",{},false)
 test(g.load_from(path) and g.data.harbor.events.size()==2 and g.data.square.home==lamp,"preserved")
 print("FAILURES ",failed)
 quit(failed)
