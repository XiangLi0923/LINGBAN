extends RefCounted
const H=preload("res://harbor.gd")
const P=[Vector2(328,555),Vector2(636,433),Vector2(938,324)]
const NAME=["近桩","弯桩","远桩"]
const Q=[["压低罩沿","照向水面"],["转向外侧","折向木板内侧"],["合上临水半扇","打开两扇"]]

const HELP=["眼前晃得厉害，把光留在脚边。","草牌正对着水，朝内转才能看清字。","对岸有人歇息，别把光送到水上。","靠岸先系一声短的。","转角留一拍。短，停，短。","到岸就收住，让两条带尾垂下。"]
var bg
var atlas
var mode=""
var pos=Vector2(170,606)
var target=-1
var message=""
var error=""
var selected=-1
var elapsed=0.0
var flipped=false
var rhythm=""
var tilt=-1
const PATTERN=["•","• — •","• •"]
func ribbon(u,a,i):
 var end=a+Vector2(8*sin(u.t*2+i),31+i*6)
 var left=Color("237686")
 u.draw_line(a,end,left,12,true)
 u.draw_line(a,end,Color("72dad8"),7,true)
 u.draw_line(a+Vector2(3,0),end+Vector2(3,0),u.GOLD,1,true)
 u.draw_colored_polygon(PackedVector2Array([end-Vector2(6,2),end+Vector2(-6,9),end+Vector2(0,4),end+Vector2(6,9),end+Vector2(6,-2)]),left)
 for dx in [-6,6]:
  u.draw_arc(a+Vector2(dx,-2),5,0,TAU,12,u.GOLD,3,true)
 u.draw_circle(a,5,Color("bd4b2e"))


func draw_item(u,i,p,width):
 var sz=atlas.get_size()/2
 u.draw_texture_rect_region(atlas,Rect2(p-Vector2(width*.5,width*.91),Vector2.ONE*width),Rect2(Vector2(i%2,i/2)*sz+Vector2.ONE*4,sz-Vector2.ONE*8))
func command(u,key,a={}):
 a.revision=int(u.d.harbor.revision)
 var ok=u.perform("harbor."+key,a)
 if not ok: error=u.host.ui.speech.text+"  请重试"
 return ok
func go(u):
 var g=u.host.game.dock
 g.enter("dock",u.d.square.home)
 if u.d.harbor.phase=="invited" and not command(u,"start"):
  g.enter("window")
  return
 if u.d.harbor.phase=="home" and not command(u,"revisit"):
  g.enter("window")
  return
 if not bg:
  bg=u.picture("pier")
  atlas=u.picture("people")
 u.panel="dock"
 pos=Vector2(174,603)
 target=-1
 selected=-1
 elapsed=0
 flipped=false
 message=""
 mode="pick" if u.d.harbor.route=="none" else "walk"
func suggest(h):
 if h.trim_at_start=="music": return ["chime","窗边有风铃。我想给风停的时候留条带子。"]
 if h.trim_at_start=="garden": return ["quiet","花叶底下也看得见路。把光放低一点试试？"]
 if h.last_route=="quiet": return ["chime","上回沿着光走。这回我想听听拐角。"]
 return ["quiet","岸边有条暗线。我想让光只落在脚边。"]
func exit_scene(u):
 target=-1
 u.host.game.dock.enter("window")
 u.panel=""
 u.life=0
 u.cursor="port"
func input(u,k):
 if k.ends_with("_model"): k=k.trim_suffix("_model")
 var h=u.d.harbor
 var g=u.host.game.dock
 error=""
 message=""
 if k=="port":
  g.enter("window")
  if h.phase=="idle" and not command(u,"invite"): return
  if h.phase=="lit":
   if command(u,"home"): u.speak("风走了，结还在。" if h.last_route=="chime" else "这回从窗边也看全了。")
   return
  if u.d.harbor.phase=="invited":
   u.panel="dock"
   mode="note"
  else: go(u)
  return
 if k=="close":
  if mode=="review": mode="pick";g.preview=""
  elif mode in ["remove","detail","work"]: mode="walk"
  elif mode=="pick" and h.route!="none": mode="walk"
  elif g.trial>=0: g.enter("dock");target=-1
  else: exit_scene(u)
  return
 match k:
  "back","returnhome": exit_scene(u)
  "go": go(u)
  "pick":
   g.enter("dock")
   target=-1
   mode="pick"
  "quiet","chime","suggest":
   g.author="companion" if k=="suggest" else "player"
   g.preview=suggest(h)[0] if k=="suggest" else k
   if g.preview==h.route:
    message="这正是正在试摆的方案，原来的选择保留。"
   else: mode="review"
  "accept":
   if command(u,"choose",{"route":g.preview,"picker":g.author,"confirmed":true}):
    mode="walk"
    selected=-1
  "remove": mode="remove"
  "redo":
   if command(u,"rework",{"confirmed":true}): mode="pick"
  "test":
   g.begin(h)
   target=-1
   pos=Vector2(170,606)
  "light":
   if command(u,"light",{"confirmed":true}):
    message="风走了，路还在。" if h.route=="chime" else "原来有一截路，靠没照亮才看得见。"
  "detail": mode="detail"
  "flip": flipped=not flipped
  "confirm":
   if g.near!=selected: return
   if h.route=="quiet" and tilt!=int(selected==1):
    message="太晃眼啦。把光留在木板上，再试一次。"
    return
   if h.route=="chime" and rhythm!=PATTERN[selected]:
    message="再听一遍，照着带尾的纹路打拍子。"
    rhythm=""
    ring(u,selected)
    return
   if command(u,"place",{"mark":H.MARKS[selected]}):
    mode="walk"
    if h.route=="chime": ring(u,selected)
  "left","right":
   if g.near!=selected: return
   if h.route=="quiet":
    tilt=int(k=="right")
    u.host.chimes.ring(392.0 if tilt==0 else 440.0)
   else:
    if rhythm.length()>=5: rhythm=""
    rhythm+=(" " if rhythm!="" else "")+("•" if k=="left" else "—")
    if k=="left": u.host.chimes.ring(554.37)
  _:
   if k.begins_with("post"):
    var i=int(k.right(1))
    if g.trial>=0 and i!=g.trial:
     message="从"+NAME[mini(g.trial,2)]+"接着走。"
     return
    target=i
    g.near=-1
func ring(u,i):
 u.host.chimes.ring([493.88,659.25,880.0][i])
 if i==1:
  var scene=u.panel
  await u.get_tree().create_timer(.45).timeout
  if is_instance_valid(u) and scene==u.panel: u.host.chimes.ring(659.25)
func tick(u,dt):
 if not u.host.world.still: elapsed+=dt
 if target<0: return
 var h=u.d.harbor
 var g=u.host.game.dock
 var p=P[target]-Vector2(76,-14)
 pos=p if u.host.world.still else pos.move_toward(p,dt*630)
 if pos!=p: return
 selected=target
 target=-1
 g.arrive(selected,h)
 if g.trial>=0:
  if h.route=="chime": ring(u,selected)
  return
 if h.phase=="working":
  if int(h.marks)&(1<<selected): message=NAME[selected]+"已经布好了。"
  else:
   mode="work"
   rhythm=""
   tilt=-1
   if h.route=="chime": ring(u,selected)
func window(u):
 var h=u.d.harbor
 var q=h.last_route=="quiet"
 if h.last_route!="none":
  for i in 3:
   var a=Vector2(726+i*49,427)
   if q:
    u.draw_line(a,a+Vector2(39 if i!=2 else 24,0),Color("ffe096"),6,true)
    u.glow(a,6)
   else:
    ribbon(u,a,i)
 else:
  u.host.world.sprites.draw(u,29,Vector2(793,465),79)
 var label={"idle":"窗沿的纸条","invited":"赴约去码头","working":"继续布桩","lit":"回看岸灯","home":"再访码头","revisited":"雾灯码头"}[h.phase]
 u.pill("port",label,807,498,174,u.TEAL)
 u.zones.port=Rect2(716,406,179,119)
 if error!="": u.pill("",error,650,620,610)
func render(u):
 var h=u.d.harbor
 var g=u.host.game.dock
 var gold=u.GOLD
 var teal=u.TEAL
 var dark=Color("102239f5")
 u.zones.clear()
 if mode=="note":
  u.draw_texture_rect(u.host.world.art.home,Rect2(0,0,1280,800),false)
  u.actor(Vector2(630,437),5,239)
  u.box(Rect2(236,445,810,249),dark,gold)
  u.text("岚   ·   本机码头居民",640,491,26,gold)
  u.text("你们窗里的灯，能借我一道光吗？灯不用摘。到码头看看就知道了。",640,553,20,u.PAPER,757)
  u.pill("back","先留在家",501,636,209)
  u.pill("go","去看看",781,636,209,teal)
  if error!="": u.pill("",error,640,739,602)
  return
 u.draw_texture_rect(bg,Rect2(0,0,1280,800),false)
 u.pill("","雾灯码头   /   留一格夜色",171,52,282)
 u.pill("back","回小屋",1179,52,148)
 for i in 3:
  var p=P[i]
  var on=h.last_route!="none"
  var draft=h.phase=="working" and (int(h.marks)&(1<<i))!=0
  if not on and not draft:
   u.draw_line(p,p-Vector2(0,58),Color("482934"),24,true)
   u.draw_line(p,p-Vector2(0,57),Color("b5784f"),17,true)
   u.draw_circle(p-Vector2(0,57),11,Color("edb876"))
   for knot in 3: u.draw_line(p+Vector2(-12,-40+knot*4),p+Vector2(12,-42+knot*4),Color("e2bd84"),3,true)
  if on: fixture(u,p,h.last_route,i,false)
  if draft: fixture(u,p+Vector2(50,5) if on else p,h.route,i,true)
  if mode=="walk" and h.phase=="working" and g.trial<3 and target<0:
   var wanted=g.trial==i
   u.pill("post"+str(i),("走到" if wanted else "")+NAME[i]+("  · 好" if draft and g.trial<0 else ""),p.x,p.y-122,131,teal if wanted or not draft else dark)
   u.zones["post"+str(i)]=Rect2(p.x-65,p.y-146,130,165)
 if h.last_route!="none":
  var calm=h.last_route=="quiet"
  var ratio=1.0 if u.host.world.still else absf(sin(elapsed*.62))
  var at=P[0 if calm else 2].lerp(P[1],ratio)+Vector2(93,8)
  draw_item(u,0 if calm else 1,at,125)
  if h.phase=="revisited":
   if calm:
    u.gift(1,Vector2(540,474),71)
    u.box(Rect2(442,370,119,37),Color("5c3321"),gold,4)
    u.text("沿阶草" if not flipped else "留给它长",501,389,17,u.PAPER,108)
   else:
    ribbon(u,Vector2(557,381),2)
    u.text("←" if flipped else "→",561,355,31,gold,80)
 else:
  draw_item(u,0,Vector2(427,527),125)
  draw_item(u,1,Vector2(731,401),122)
 if mode=="pick" and h.route!="none": u.pill("close","保留当前布置",920,52,193)
 u.actor(pos,3+int(u.t*6)%2 if target>=0 else 0,146)
 u.box(Rect2(71,637,1138,141),dark,Color("d8ad70"),24)
 var line=""
 match mode:
  "pick":
   line="阿澄怕亮光遮住草牌。岚怕风停后听不见路。你想试哪一种？"
   draw_item(u,2,Vector2(249,422),148)
   draw_item(u,3,Vector2(1068,575),151)
   u.zones.quiet_model=Rect2(176,286,148,147)
   u.zones.chime_model=Rect2(992,436,153,148)
   u.pill("quiet","静光罩",367,731,180)
   u.pill("chime","带尾铃",621,731,180)
   u.pill("suggest","你想试哪种？",901,731,226,teal)
  "review":
   line=suggest(h)[1] if g.author=="companion" else ("让光落在脚边，给水面留一格夜色。" if g.preview=="quiet" else "听短铃，看带尾。没风也能看出转角。")
   if h.route!="none": line+="  换线会撤下这轮试摆，已点亮的路保留。"
   u.pill("close","再看看",437,730,175)
   u.pill("accept",("听伙伴的" if g.author=="companion" else "我来定")+"  ·  试"+H.LABEL[g.preview],781,730,310,teal)
   draw_item(u,2 if g.preview=="quiet" else 3,Vector2(1090,595),199)
  "work":
   var q=h.route=="quiet"
   line=NAME[selected]+"   ·   "+HELP[selected+(0 if q else 3)]
   var opts=Q[selected] if q else ["敲一下  •","留一拍  —"]
   if not q:
    line+="     目标  "+PATTERN[selected]+"       你敲的  "+(rhythm if rhythm!="" else "…")
   elif tilt>=0:
    var p=P[selected]
    var correct=tilt==int(selected==1)
    var end=p+Vector2(-83,16) if correct else p-Vector2(58,123)
    u.draw_line(p-Vector2(0,45),end,Color("ffefa988"),16,true)
    u.glow(end,15)
    line+="     "+("光落在脚边了。" if correct else "光照到眼睛了。")
   u.pill("confirm","扣紧灯罩" if q else "打结",1091,730,170,teal)
   u.pill("close","先不摆",205,730,153)
   u.pill("left",opts[0],462,730,238,teal)
   u.pill("right",opts[1],769,730,239,teal)
  "remove":
   line="旧路继续使用。重新布置时，会参考现在的窗饰。"
   u.pill("close","先不改",483,729,182)
   u.pill("redo","重新布置",804,729,208,teal)
  "detail":
   var lines=[]
   for item in h.events.slice(-3): lines.append(H.LABEL[item.route]+(" · 伙伴挑，我确认" if item.picker=="companion" else " · 我选的")+(" · 已重访" if item.visited else ""))
   line="     /     ".join(lines)
   u.pill("close","收起手记",640,727,201)
  _:
   if h.phase=="working":
    if g.trial==3:
     line="脚步已经走通。确认后才会替换原路。"
     u.pill("close","先不点",482,730,208)
     u.pill("light","就这样点亮",801,730,218,teal)
    elif g.trial>=0:
     line="试走   ·   "+H.LABEL[h.route]+"     下一步，带我走到"+NAME[g.trial]
     u.pill("close","取消试走",638,731,176)
    else:
     var todo=[]
     for i in 3:
      if not (int(h.marks)&(1<<i)): todo.append(NAME[i])
     line=H.LABEL[h.route]+"    ·    "+("点岸桩走近，剩下"+"、".join(todo) if todo.size() else "三根都好了。从近桩出发，走一遍吧。")
     u.pill("pick","换个方案",471,730,177)
     if h.marks==7: u.pill("test","开始试走",801,730,207,teal)
     else: u.text("试摆已保存    ·    随时可回家",827,730,18,gold)
   else:
    line="回到窗边，看看这条路。" if h.phase=="lit" else "路还亮着。"
    u.pill("detail","岸边手记",334,730,186)
    if h.phase=="revisited":
     var calm=h.last_route=="quiet"
     line=(("沿阶草  ·  灯下留了一点地方，正好够它长。" if flipped else "阿澄沿暗边走来，把草牌插回了木板边。") if calm else ("岚把铃捂住了。从背面回来，依然能看见方向结。" if flipped else "岚从远桩逆着风走来，在背风侧补了个结。"))
     u.pill("flip","翻草牌" if calm else "看背面的结",640,730,224,teal)
     u.pill("remove","再布一回",946,730,187)
    else: u.pill("returnhome","回家看灯",827,730,215,teal)
 u.text(error if error!="" else (message if message!="" else line),640,674,21,gold,1092)
func fixture(u,p,route,i,draft):
 if route=="quiet":
  u.draw_set_transform(p+Vector2(-28,6),-.18,Vector2(1,.32))
  for j in 12: u.draw_circle(Vector2.ZERO,67-j*5,Color("ffcd6514"))
  u.draw_set_transform(Vector2.ZERO)
  u.glow(p+Vector2(11,-59),11)
  u.draw_line(p+Vector2(-68,18),p+Vector2(-10,9),u.GOLD,2,true)
 else:
  if not draft or u.d.harbor.last_route=="none":
   u.text(PATTERN[i],p.x+21,p.y+16,19,u.PAPER,80)
 draw_item(u,2 if route=="quiet" else 3,p,111)
 if draft: u.draw_dashed_line(p-Vector2(38,-20),p+Vector2(45,20),u.PAPER,3,7)
