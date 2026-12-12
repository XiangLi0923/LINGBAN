extends RefCounted
const Puzzle=preload("res://tide.gd")
var board=Puzzle.new()
var bg
var mode=""
var hint=-1
var history=[]
var north=false
var error=""
var freeplay=false
var replay=false
var boat=false
func point(p):
 return Vector2(224+p.x*103,246+p.y*89)
func open(u):
 if not bg: bg=u.picture("tide")
 var v=u.e.get("tide",{"route":[],"wish":""})
 replay=false
 freeplay=false
 if v.route.size()==6: mode="end" if v.wish!="" else "ask"
 else: start(v.route.size(),not v.route.is_empty() and v.route.back()=="shore")
func start(n,reverse):
 board.setup(n,reverse)
 hint=-1
 history.clear()
 mode="intro"
 north=reverse
 error=""
func input(u,key):
 var v=u.e.get("tide",{"route":[],"wish":""})
 error=""
 match key:
  "leave":
   u.panel=""
   u.speak("我把渡口的故事记在灯下了。" if v.route.size()>0 else "我们随时可以去渡口。")
  "random":
   replay=true
   freeplay=true
   start(5,false)
   board.remix()
   mode="play"
  "begin": mode="play"
  "hint": hint=board.hint()
  "undo":
   if history.size()>0:
    board.turn(history.pop_back())
    board.flips-=2
    hint=-1
  "reset":
   while history.size()>0: board.turn(history.pop_back())
   board.flips=0
   hint=-1
  "boat","shore":
   if not board.reached: return
   if not replay and not u.perform("echo_cross",{"step":board.step,"pick":key,"turns":board.mirrors.duplicate()}):
    error=u.host.ui.speech.text
    return
   boat=key=="boat"
   mode="thanks" if freeplay else "after"
  "next":
   if replay: mode="end"
   else: open(u)
  "ask": mode="ask"
  "log": mode="log"
  "end": mode="end"
  _:
   if key.begins_with("mirror"):
    var i=int(key.substr(6))
    history.append(i)
    board.turn(i)
    hint=-1
    u.host.chimes.ring(880 if board.reached else 330+55*i)
   elif key.begins_with("wish"):
    if u.perform("echo_wish",{"route":key.substr(4)}): mode="end"
    else: error=u.host.ui.speech.text
   elif key.begins_with("again"):
    replay=true
    freeplay=false
    var n=int(key.right(1))
    start(n,n>0 and v.route[n-1]=="shore")
func render(u):
 var v=u.e.get("tide",{"route":[],"wish":""})
 var n=board.step
 var gold=u.GOLD
 var paper=u.PAPER
 var teal=u.TEAL
 var dark=Color("092330ed")
 u.zones.clear()
 u.draw_texture_rect(bg,Rect2(0,0,1280,800),false)
 for i in 29:
  var p=Vector2(160+fmod(i*131+u.t*9,957),211+i*15+sin(i+u.t)*14)
  u.glow(p,2+sin(i+u.t*2))
 u.pill("leave","回小屋",1194,48,123)
 u.pill("","雾 渡   /   "+("旧渡口" if mode in ["log","end","ask"] else ("无尽水域" if freeplay else "%02d   %s"%[n+1,Puzzle.NAMES[n]])),190,49,301)
 if mode=="play":
  var dest=point(Vector2i(8,board.tiles.back().y))
  var source=point(board.path[0])
  for x in 9:
   for y in 5: u.draw_circle(point(Vector2i(x,y)),2,Color("84ddd590"))
  for j in range(1,board.path.size()):
   var a=point(board.path[j-1])
   var b=point(board.path[j])
   for r in [21,10,5]: u.draw_line(a,b,Color("ffbf472a"),r,true)
   u.draw_line(a,b,Color("fff1ac"),3,true)
   u.glow(a.lerp(b,fmod(u.t*1.45,1)),6)
  for p in board.marks:
   var lit=p in board.path
   u.draw_circle(point(p),18,Color("18655c") if lit else dark)
   u.draw_arc(point(p),16,0,TAU,36,gold if lit else paper,2,true)
   if lit: u.glow(point(p),11)
   else: u.draw_circle(point(p),4,paper)
  for i in board.tiles.size():
   var p=point(board.tiles[i])
   var r=Rect2(p-Vector2.ONE*37,Vector2.ONE*74)
   var hot=r.has_point(u.pointer) or i==hint
   var vec=Vector2(19,19*board.mirrors[i])
   u.draw_circle(p,33,dark)
   u.draw_arc(p,31,0,TAU,48,gold if hot else Color("7addd3"),4 if hot else 2,true)
   u.draw_line(p-vec,p+vec,Color("57d2ce"),10,true)
   u.draw_line(p-vec,p+vec,paper,4,true)
   if i==hint: u.glow(p-Vector2(0,36),12)
   u.zones["mirror"+str(i)]=r
  u.glow(source,23)
  u.host.world.sprites.draw(u,21 if board.reached else 24,dest+Vector2(0,37),95)
  u.text("起点",source.x,source.y+45,17)
  u.text("渡灯",dest.x,dest.y+49,17)
  u.actor(Vector2(118,779),5 if board.reached else 0,157)
  u.box(Rect2(212,674,1006,105),dark,Color("bd985b"),21)
  if board.reached:
   u.pill("undo","撤一步",290,725,127)
   if freeplay and v.wish!="ask":
    u.text(("照约定，先照船头。" if v.wish=="boat" else "照约定，先照渡口。")+"转了 %d 次。"%board.flips,563,725,19,paper,369)
    u.pill("random","换一片水域",849,725,188,teal)
    u.pill("end","回渡口",1068,725)
    return
   u.text("船靠岸了。第一盏灯留给谁？",543,722,22,paper,359)
   u.pill("boat","留在船头",846,725,188,teal)
   u.pill("shore","送上岸",1060,725,179)
  else:
   u.text("点圆镜转向，让光穿过所有小环，照到右边的渡灯。",494,709,20,paper,533)
   u.text("已转 %d 次    ·    %s"%[board.flips,"试试有星星的镜子" if hint>=0 else "光可以交叉"],500,747,17,gold)
   u.pill("undo","撤一步",833,726,121)
   u.pill("reset","重来",968,726,117)
   u.pill("hint","问灵伴",1106,726,125,teal)
 elif mode=="log":
  u.box(Rect2(181,180,916,540),dark,gold,22)
  u.text("渡 口 手 记",640,224,32,gold)
  for i in 6:
   var y=286+i*64
   u.text(Puzzle.AFTER[i][int(v.route[i]=="shore")],559,y,18,paper,690)
   u.pill("again"+str(i),"重游 "+str(i+1),998,y,132)
  u.pill("end","合上",640,670)
 else:
  u.draw_circle(Vector2(628,389),112,Color("092330af"))
  u.draw_arc(Vector2(628,389),112,0,TAU,96,Color("d2ad75"),2,true)
  u.actor(Vector2(628,486),5 if mode in ["end","after"] else 0,258)
  u.box(Rect2(147,494,986,264),dark,Color("c69758"),23)
  if mode=="intro":
   u.text(Puzzle.STORY[n],640,554,25,paper,911,true)
   var sub="点圆镜，让光拐弯。先帮阿澄找到靠岸的路。"
   if n>0: sub=("上次你把光留在船头。阿澄沿南岸送来了新航图。" if not north else "岸上有人接应。这一夜，我们从北边走。")
   u.text(sub,640,613,19,gold,895)
   u.pill("begin","替船引路",640,691,215,teal)
  elif mode=="thanks":
   u.text("你说每次都问你，刚才我记得先停下来。",640,553,24,paper,892)
   u.text("船工把灯拨亮了两次，向你道谢。" if boat else "岸边的孩子提灯跑了一路，替我们送行。",640,612,20,gold)
   u.pill("random","换一片水域",495,693,212,teal)
   u.pill("end","回渡口",770,693,192)
  elif mode=="after":
   u.text(Puzzle.AFTER[n][int(not boat)],640,560,25,paper,917,true)
   u.text("这次重游不改写当年的选择。" if replay else "第 %d 夜   ·   转镜 %d 次   ·   已写进渡口手记"%[n+1,board.flips],640,618,19,gold)
   u.pill("next","回到渡口" if replay else ("听听它怎么说" if n==5 else "下一夜"),640,691,224,teal)
  elif mode=="ask":
   var count=v.route.count("boat")
   u.text("六个晚上，你有 %d 次把灯留在船头，%d 次送上岸。"%[count,6-count],640,548,24,paper,901)
   u.text("我更想给岸上等船的人留一盏。以后我们先照哪边？" if count>=3 else "我却惦记雾里的船。以后我们先照哪边？",640,608,21,gold)
   u.pill("wishboat","先照船头",399,692,206)
   u.pill("wishshore","先照渡口",640,692,206)
   u.pill("wishask","每次都问我",881,692,206,teal)
  else:
   u.text("旧渡口有了新名字。阿澄把它叫作「等你」。",640,549,26,paper,944,true)
   u.text({"boat":"船头的灯会在小屋窗边漂。","shore":"守岸的灯会一直亮在小屋窗边。","ask":"我会把两盏灯都带回去，等你来选。"}[v.wish],640,610,20,gold)
   u.pill("log","手记与重游",383,696,209,teal)
   u.pill("random","无尽水域",640,696,209,teal)
   u.pill("ask","换个约定",891,696,211)
 if error!="": u.pill("",error,640,112,709)
