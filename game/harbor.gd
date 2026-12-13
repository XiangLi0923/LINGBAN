extends RefCounted
const MARKS=["near","bend","far"]
const TYPES=["quiet","chime"]
const LABEL={"quiet":"静光","chime":"风响","none":"未选"}
var location="outside"
var near=-1
var preview=""
var author="player"
var shown=""
var trial=-1
var ticket=[]
func enter(place,lamp=""):
 location=place
 shown=lamp
 preview=""
 near=-1
 trial=-1
 ticket=[]
func bind_key(h):
 return [h.lamp_id,h.revision,h.route,h.marks]
func begin(h):
 if location=="dock" and h.phase=="working" and h.marks==7:
  ticket=bind_key(h)
  trial=0
  near=-1
func arrive(i,h):
 near=i
 if trial==i and ticket==bind_key(h): trial+=1
static func fresh():
 return {"phase":"idle","route":"none","trim_at_start":"none","lamp_id":"","marks":0,"picker":"player","revision":0,"last_route":"none","events":[]}
static func exists(d,id):
 if id=="": return false
 for l in d.square.lamps:
  if l.id==id: return true
 return false
static func valid(d):
 var h=d.get("harbor")
 if not h is Dictionary or not d.get("square") is Dictionary: return false
 for k in fresh():
  if not h.has(k): return false
  if typeof(fresh()[k])==TYPE_STRING and not h[k] is String: return false
 for k in ["marks","revision"]:
  if typeof(h[k]) not in [TYPE_INT,TYPE_FLOAT] or h[k]<0 or h[k]>999999 or h[k]!=floorf(h[k]): return false
 if h.marks>7 or h.phase not in ["idle","invited","working","lit","home","revisited"]: return false
 if h.phase in ["idle","invited"]:
  var empty=fresh()
  empty.phase=h.phase
  for k in empty:
   if h[k]!=empty[k]: return false
  return (h.phase=="idle" or (d.created and exists(d,d.square.home)))
 if not d.created or not exists(d,h.lamp_id) or h.trim_at_start not in ["none","garden","music"] or h.picker not in ["player","companion"]: return false
 if not LABEL.has(h.route) or not LABEL.has(h.last_route) or not h.events is Array: return false
 if h.route=="none" and (h.marks!=0 or h.picker!="player"): return false
 var last="none"
 var prev=-1
 var visited=true
 for item in h.events:
  if not item is Dictionary or item.get("route") not in TYPES or item.get("picker") not in ["companion","player"] or item.get("lamp")!=h.lamp_id or not item.get("visited") is bool: return false
  if typeof(item.get("rev")) not in [TYPE_FLOAT,TYPE_INT] or item.rev!=floorf(item.rev) or item.rev<=prev or item.rev>h.revision or not visited: return false
  prev=item.rev
  last=item.route
  visited=item.visited
 if h.last_route!=last: return false
 if h.phase=="working": return prev<h.revision and visited
 return prev==h.revision and last==h.route and h.marks==7 and h.events.back().picker==h.picker and visited==(h.phase=="revisited")
func apply(d,kind,a):
 var h=d.harbor
 if typeof(a.get("revision"))!=TYPE_INT or a.revision!=h.revision: return false
 var yes=a.get("confirmed") is bool and a.confirmed
 var trim=d.echo.get("letter","")
 if location!=("window" if kind in ["harbor.invite","harbor.home"] else "dock"): return false
 match kind:
  "harbor.invite":
   if h.phase!="idle" or not exists(d,d.square.home): return false
   h.phase="invited"
  "harbor.start","harbor.rework":
   if kind=="harbor.start":
    if h.phase!="invited" or shown!=d.square.home or not exists(d,shown): return false
    h.lamp_id=shown
   else:
    if h.phase!="revisited" or not yes: return false
    h.revision+=1
   h.phase="working"
   h.trim_at_start="none" if trim=="" else trim
   h.marks=0
   h.picker="player"
   h.route="none"
  "harbor.choose":
   if h.phase!="working" or author not in ["companion","player"] or not yes or preview not in TYPES or a.get("route")!=preview or a.get("picker")!=author or h.route==preview: return false
   if h.route!="none": h.revision+=1
   h.route=preview
   h.picker=author
   h.marks=0
  "harbor.place":
   if h.phase!="working" or h.route=="none" or near not in [0,1,2] or a.get("mark")!=MARKS[near] or a.has("marks") or int(h.marks)&(1<<near): return false
   h.marks=int(h.marks)|(1<<near)
  "harbor.light":
   if h.phase!="working" or not yes or h.marks!=7 or trial!=3 or ticket!=bind_key(h): return false
   h.phase="lit"
   h.last_route=h.route
   h.events.append({"lamp":h.lamp_id,"rev":h.revision,"picker":h.picker,"route":h.route,"visited":false})
  "harbor.home":
   if h.phase!="lit": return false
   h.phase="home"
  "harbor.revisit":
   if h.phase!="home": return false
   h.phase="revisited"
   h.events.back().visited=true
  _: return false
 return true
