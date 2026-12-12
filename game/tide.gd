extends RefCounted
# Coordinates encode column * 10 + row. Each authored route is also a hint path.
const MAPS=[
 [22,20],
 [13,11,51,54],
 [10,13,33,31,61,64],
 [24,21,61,63,43,42,72,70],
 [12,14,64,60,30,33,53,51,71,72],
 [11,14,74,70,20,23,63,61,41,42]
]
const NORTH=[
 [22,20],
 [21,23,53,50],
 [11,14,54,52,32,30],
 [10,12,62,64,34,33,73,71],
 [13,11,51,54,24,22,62,60,70,73],
 [20,24,64,61,31,33,73,70,50,52]
]
const NAMES=["最后一班船","没有地址的信","倒流的河","芦苇里的铃声","被抹掉的地名","两岸同灯"]
const STORY=[
 "阿澄喊我别再摇铃。雾把回声送错了岸，船已经绕了三圈。",
 "船底有一封没写地址的信。拆开一看，里面只画了一只耳朵。",
 "我把信贴在耳边。听见了！有人在水下，一笔一笔写着我们的名字。",
 "那是旧渡口的听潮人。村子搬走了，他还在替人收最后一封信。",
 "他把旧村名从地图上擦掉了。‘没有人回来，留着码头做什么？’",
 "船上的人把旧村名一盏一盏拼了出来。原来他们每年都回来，只是找不到岸。"
]
const AFTER=[
 ["阿澄把灯挂上船头。船上多了一位抱着空信箱的老人。","岸边的孩子用灯照见了石阶。最下面一级刻着一只耳朵。"],
 ["船工揭开船板，找到了半张旧航图。","守夜人摊开账本，每年今夜都有一笔没签名的船钱。"],
 ["阿澄把桨收了起来。船顺着水声，自己漂回了从前的航道。","岸上的孩子蹲下来读名字。每念一个，芦苇里就响一下。"],
 ["老人在船尾打了个结，说这是不忘回家的系法。","孩子们用芦苇扎了一只小船，给听潮人留了一个座位。"],
 ["阿澄把最后一点火借给船客，每个人都护着自己的那一小簇。","守夜人把旧村的门牌挨个摆上石阶，空了很久的岸又有了门。"],
 ["我把第一盏灯系上船头。以后每一趟船，都带着旧村出门。","我把第一盏灯放回渡口。以后回家的人，隔着雾也能认出这里。"]
]
var tiles=[]
var answer=[]
var mirrors=[]
var path=[]
var reached=false
var step=0
var flips=0
var marks=[]
func coord(v,reverse):
 return Vector2i(int(v/10),4-v%10 if reverse else v%10)
func remix():
 var rows=[0,1,2,3,4]
 var cols=[1,2,3,4,5,6,7]
 rows.shuffle()
 cols.shuffle()
 var pattern=[]
 for i in 4:
  pattern.append(cols[i]*10+rows[i])
  pattern.append(cols[i]*10+rows[i+1])
 setup(5,false,pattern)
 for i in mirrors.size(): mirrors[i]=[-1,1].pick_random()
 trace()
 if reached:
  mirrors[0]*=-1
  trace()
  if reached:
   mirrors=answer.duplicate()
   mirrors[0]*=-1
   trace()
func setup(n,reverse,pattern=[]):
 step=n
 flips=0
 tiles.clear()
 answer.clear()
 mirrors.clear()
 marks.clear()
 for v in ((NORTH[n] if reverse else MAPS[n]) if pattern.is_empty() else pattern): tiles.append(coord(v,reverse))
 var prev=Vector2i(0,tiles[0].y)
 for i in tiles.size():
  var p=tiles[i]
  var next=tiles[i+1] if i+1<tiles.size() else Vector2i(8,p.y)
  var a=(p-prev).sign()
  var b=(next-p).sign()
  var slope=1 if a.x+a.y==b.x+b.y else -1
  answer.append(slope)
  mirrors.append(-slope if i%3!=1 else slope)
  if i%2==0 and p.distance_to(next)>1: marks.append(p+b)
  prev=p
 trace()
func trace():
 reached=false
 path=[Vector2i(0,tiles[0].y)]
 var dir=Vector2i.RIGHT
 var seen=[]
 while true:
  var q=path.back()+dir
  path.append(q)
  if q.x<=0 or q.x>=8 or q.y<0 or q.y>4: break
  if q in tiles:
   var i=tiles.find(q)
   dir=Vector2i(dir.y,dir.x)*int(mirrors[i])
   if [q,dir] in seen: break
   seen.append([q,dir])
 reached=path.back()==Vector2i(8,tiles.back().y)
 for m in marks:
  if m not in path: reached=false
func turn(i):
 mirrors[i]*=-1
 flips+=1
 trace()
func hint():
 for i in tiles.size():
  if mirrors[i]!=answer[i]: return i
 return -1
static func valid(v):
 if not v is Dictionary or not v.get("route") is Array or v.route.size()>6: return false
 for k in v.route:
  if k not in ["boat","shore"]: return false
 return v.get("wish") in ["","boat","shore","ask"] and (v.route.size()==6 or v.wish=="")
static func finish(e,args):
 var v=e.get("tide",{"route":[],"wish":""})
 var n=v.route.size()
 var pick=args.get("pick")
 if n>=6 or args.get("step")!=n or pick not in ["boat","shore"]: return false
 var puzzle=load("res://tide.gd").new()
 puzzle.setup(n,n>0 and v.route.back()=="shore")
 var turns=args.get("turns")
 if not turns is Array or turns.size()!=puzzle.tiles.size(): return false
 for a in turns:
  if a not in [-1,1]: return false
 puzzle.mirrors=turns
 puzzle.trace()
 if not puzzle.reached: return false
 v.route.append(pick)
 e.tide=v
 return true
