extends SceneTree
const State=preload("res://state.gd")
const Square=preload("res://square.gd")
var failed=0
func check(ok,k):
 print("PASS " if ok else "FAIL ",k)
 if not ok: failed+=1
func _initialize():
 var base=OS.get_environment("MIG_DIR")
 if not base.contains("qa") or DirAccess.dir_exists_absolute(base):
  quit(2)
  return
 for k in ["six","none","friend","unhung","pause","due","canceled"]:
  var s=State.new()
  s.act("create",{"name":"雨"})
  if k=="friend":
   var other=State.new()
   other.act("create",{"name":"岛"})
   other.act("square_offer")
   s.act("square_accept",{"code":Square.encode(other.data.square.offer),"piece":"gear"})
  elif k!="none": s.act("square_resident")
  if k not in ["none","unhung"]: s.act("square_home")
  if k in ["pause","due","canceled"]: s.act("echo_go",{"route":"gear"},10)
  if k=="pause": s.act("echo_pause",{},20)
  if k=="canceled": s.act("echo_cancel",{},20)
  s.data.erase("harbor")
  s.data.version=6 if k=="six" else 7
  if k=="six": s.data.erase("echo")
  var dir=base.path_join(k)
  check(s.save_to(dir),k+" seed")
  var old=dir.path_join("companion-1.json")
  var hashed=FileAccess.get_sha256(old)
  var g=State.new()
  check(g.import_previous(dir) and g.data.version==8 and g.data.square.home==s.data.square.home and g.data.harbor.phase=="idle",k+" migration")
  check(not g.import_previous(dir),k+" occupied")
  g.dock.enter("window")
  var valid=k not in ["none","unhung"]
  check(g.act("harbor.invite",{"revision":0}).ok==valid,k+" eligibility")
  if k=="friend":
   var lamp=g.data.square.home
   g.act("echo_letter",{"answer":"music"})
   g.dock.enter("dock",lamp)
   g.act("harbor.start",{"revision":0})
   g.act("square_resident")
   g.act("square_home")
   g.act("echo_letter",{"answer":"garden"})
   check(g.data.harbor.lamp_id==lamp and g.data.square.home!=lamp and g.data.harbor.trim_at_start=="music" and g.data.echo.letter=="garden","retained reference and trim")
  if k in ["pause","due","canceled"]:
   check(g.act("echo_return",{},100).ok==(k=="due") and not g.act("echo_return",{},101).ok,k+" single return")
  var exported=dir+"-copy"
  var r=State.new()
  check(g.save_to(exported) and r.load_from(exported) and r.load_from(exported) and r.sequence==1 and r.data.harbor.phase==g.data.harbor.phase and r.data.echo.phase==g.data.echo.phase and FileAccess.get_sha256(old)==hashed,k+" double load")
 print("FAILED ",failed)
 quit(failed)
