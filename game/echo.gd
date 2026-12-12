extends RefCounted
## One light is sent to observe the island. The companion stays with the player.
const ROUTES = ["leaf", "glass", "gear"]
const PLACE = {"leaf":"叶背小径", "glass":"镜水湾", "gear":"风铃桥"}
const FOUND = {"leaf":"叶背的露珠都朝着同一边。让灯芯也长出一点绿吧。", "glass":"水里有两颗星，抬头却只有一颗。另一颗，是我们的窗。", "gear":"风每过一道桥缝，就敲一下铜铃。我记下了最轻的那一声。"}
const Tide=preload("res://tide.gd")
const SECONDS = 45
const LIMIT = 32

static func fresh() -> Dictionary:
	return {"cards":[],"secrets":[],"pin":"","best":0,"interest":"glass", "phase":"ready", "route":"", "core":"", "why":"", "due":0.0, "remaining":0.0, "log":[], "first":-1, "met":false, "seen":true, "letter":""}

static func valid(e: Variant) -> bool:
	if not e is Dictionary or e.get("interest") not in ROUTES or e.get("phase") not in ["ready","flying","paused","declined","returned"]:
		return false
	if e.get("letter","") not in ["","garden","music"]:
		return false
	if e.has("tide") and not Tide.valid(e.tide): return false
	if e.get("wind",0) not in range(16) and not (typeof(e.get("wind"))==TYPE_FLOAT and e.wind==floorf(e.wind) and e.wind>=0 and e.wind<=15): return false
	for field in ["cards","secrets"]:
		var rows = e.get(field,[])
		if not rows is Array or rows.size() > 3:
			return false
		for route in rows:
			if route not in ROUTES or rows.count(route) != 1 or (field == "secrets" and route not in e.get("cards",[])):
				return false
	if not e.get("song",false) is bool or (e.get("song",false) and e.get("secrets",[]).size()!=3):
		return false
	if e.get("pin","") != "" and e.pin not in e.get("secrets",[]):
		return false
	var best = e.get("best",0)
	if typeof(best) not in [TYPE_INT,TYPE_FLOAT] or best != floorf(best) or best < 0 or best > 5:
		return false
	for k in ["route","core"]:
		if e.get(k) != "" and e.get(k) not in ROUTES:
			return false
	for k in ["due","remaining","first"]:
		if typeof(e.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(e[k]):
			return false
	if not e.get("why") is String or not e.get("seen") is bool or not e.get("met") is bool or not e.get("log") is Array or e.log.size() > LIMIT:
		return false
	for row in e.log:
		if not row is String or row.length() > 512:
			return false
	if e.first < -1 or e.first > 5 or e.first != floorf(e.first) or e.remaining < 0 or e.remaining > SECONDS or e.due < 0:
		return false
	if e.phase in ["flying","paused","returned"] and (e.route == "" or e.why.is_empty()):
		return false
	return (e.phase == "flying") == (e.due > 0) and (e.phase == "paused") == (e.remaining > 0) and (e.phase != "returned" or e.core == e.route)

static func note(e: Dictionary, line: String) -> void:
	e.log.push_front(line)
	if e.log.size() > LIMIT:
		e.log.pop_back()

static func propose(d: Dictionary) -> Dictionary:
	var pick = d.echo.interest
	var text = "你选了%s，我也想去那里看看。" % PLACE[pick]
	if int(d.garden.wild) >= 3 or d.garden.round > 0:
		pick = "leaf"
		text = "一起浇过水后，我想看看叶背藏的光。"
	elif d.games > 0:
		pick = "glass"
		text = "玩过追光，我想看看落在水里的那几颗。"
	if pick != d.echo.interest:
		text = "你偏爱%s，我却想去%s。" % [PLACE[d.echo.interest], PLACE[pick]] + text
	return {"route":pick,"why":text}

static func ready(e: Dictionary, now: float) -> bool:
	return e.phase == "flying" and now >= e.due

static func act(d: Dictionary, kind: String, args: Dictionary, now: float) -> Dictionary:
	var e: Dictionary = d.echo
	var busy = e.phase in ["flying","paused"]
	var msg = ""
	var pick = args.get("route","")
	var bad = {"ok":false,"text":"这一步已经变了，看看灯芯现在在哪里吧。"}
	if ready(e,now) and kind != "echo_return":
		return bad
	match kind:
		"echo_cross":
			if not Tide.finish(e,args): return bad
			msg="雾渡第 %d 夜 · "%e.tide.route.size()+("船头" if args.pick=="boat" else "渡口")
		"echo_wish":
			if not e.has("tide") or e.tide.route.size()!=6 or pick not in ["boat","shore","ask"]: return bad
			e.tide.wish=pick
			msg="渡口约定 · "+{"boat":"先照船头","shore":"先照渡口","ask":"每次都问我"}[pick]
		"echo_wind":
			if args.get("score") not in range(16): return bad
			e.wind=maxi(int(e.get("wind",0)),args.score)
			msg="风中追光 · 连续接住 %d 颗"%args.score
		"echo_song":
			if e.secrets.size()!=3 or e.get("song",false): return bad
			e.song=true
			msg="三段风景合成了第一首歌。"
		"echo_pin":
			if pick not in e.cards:
				return bad
			if pick not in e.secrets:
				e.secrets.append(pick)
			e.pin = pick
			msg = "把%s的风景摆在了桌上。" % PLACE[pick]
		"echo_go":
			if busy or pick not in ROUTES:
				return bad
			var wish = propose(d)
			e.route = pick
			e.why = wish.why if pick == wish.route else "你改选了%s，我按你的选择去看。" % PLACE[pick]
			e.phase = "flying"
			e.due = now + SECONDS
			msg = "单次授权 · %s ｜ %s" % [PLACE[pick],e.why]
		"echo_pause":
			if e.phase != "flying":
				return bad
			e.remaining = clampf(e.due - now,0.01,SECONDS)
			e.due = 0
			e.phase = "paused"
			msg = "暂停在%s。等你说继续，光才会再走。" % PLACE[e.route]
		"echo_resume":
			if e.phase != "paused":
				return bad
			e.due = now + e.remaining
			e.remaining = 0
			e.phase = "flying"
			msg = "继续原来那一次观察 · " + PLACE[e.route]
		"echo_cancel":
			if not busy:
				return bad
			e.phase = "declined"
			e.due = 0
			e.remaining = 0
			msg = "已撤销 · %s。这次没有取回灯芯。" % PLACE[e.route]
		"echo_decline":
			if busy:
				return bad
			e.phase = "declined"
			msg = "今天留在家。我们照样能和小灰做灯。"
		"echo_return":
			if not ready(e,now):
				return bad
			e.core = e.route
			if e.route not in e.cards:
				e.cards.append(e.route)
			e.phase = "returned"
			e.due = 0
			e.seen = false
			msg = "%s · %s ｜ %s ｜ 只观察一次，授权已用完。%s" % ["重开后推演" if args.get("opening",false) else "微光归来",PLACE[e.core],e.why,FOUND[e.core]]
		"echo_interest":
			if pick not in ROUTES or busy:
				return bad
			e.interest = pick
			msg = "你告诉我，喜欢的地方是%s。下次我会记得。" % PLACE[pick]
		"echo_meet":
			if e.met:
				return bad
			e.met = true
			msg = "小灰（系统居民）说：你留一面给自己，我留一面给路。"
		"echo_letter":
			if d.square.home == "" or args.get("answer") not in ["garden","music"] or e.get("letter","") == args.answer:
				return bad
			e.letter = args.answer
			msg = "阿澄（本机居民）· " + ("你给窗台添了一盆风里的花。她说，隔着雾也认得这片绿。" if e.letter == "garden" else "你给窗台挂了一串铃。她说，起风时两座岛就在合奏。")
		"echo_read":
			e.seen = true
			return {"ok":true,"text":"我把这一趟，夹在手记里了。"}
		_:
			return bad
	note(e,msg)
	return {"ok":true,"text":msg}
