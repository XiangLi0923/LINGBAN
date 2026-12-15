extends RefCounted
## All durable game outcomes live here. Dialogue has no authority to change rewards.

const Echo = preload("res://echo.gd")
const TRIP_SECONDS = 30.0
const MAX_OFFLINE_EVENTS = 3
const MAX_OFFLINE_SECONDS = 86400.0
const FULL_SECONDS = 300
const ROUTE_NAMES = {"garden": "花园观察", "workshop": "工坊尝试", "square": "广场交换发现"}
const Square = preload("res://square.gd")
const Garden = preload("res://garden.gd")
var data: Dictionary = fresh()
const Harbor=preload("res://harbor.gd")
var dock=Harbor.new()
var sequence = 0
var load_notice = ""
var storage_prefix = "companion"
var loaded_version = 0
var newer=false

func fresh() -> Dictionary:
	return {"version": 8, "harbor":Harbor.fresh(), "echo": Echo.fresh(), "created": false, "name": "小蓝", "color": "#8ac9db",
		"care": 0, "games": 0, "visits": 0, "nature": 0, "craft": 0,
		"style": "brief", "form": "base", "previous_form": "base", "evolved": false,
		"memories": [], "events": [], "items": {}, "trip": {}, "next_event": 1, "garden": Garden.fresh(), "square": Square.fresh()}

# Optional progress for version 8. Only real actions change these counters.
func wellness(now:float) -> Dictionary:
	var w=data.get("well",{"clean":80,"joy":55,"mask":0,"plays":0})
	var stage=0
	if int(w.mask)==7: stage=2 if w.plays>0 and data.care>=5 else 1
	var next="摸摸头" if not (int(w.mask)&1) else "喂点心" if not (int(w.mask)&2) else "洗洗脸" if not (int(w.mask)&4) else "一起玩一局" if w.plays==0 else "相处满五次" if stage==1 else "围巾添了金边"
	return {"clean":int(w.clean),"joy":int(w.joy),"stage":stage,"name":["初见","熟悉","默契"][stage],"next":next,
		"mood":"雀跃" if w.joy>=85 else "开心" if w.joy>=65 else "自在","full":full(now)}

func _bond(kind:String):
	if not data.has("well"): data.well={"clean":80,"joy":55,"mask":0,"plays":0}
	var w=data.well
	w.mask=int(w.mask)|{"pet":1,"feed":2,"wash":4}.get(kind,0)
	if kind=="play": w.plays=mini(9999,int(w.plays)+1)
	w.clean=100 if kind=="wash" else maxi(0,int(w.clean)-{"play":12,"feed":18}.get(kind,0))
	w.joy=mini(100,int(w.joy)+{"pet":6,"feed":9,"wash":7,"play":12}[kind])

func act(kind: String, args: Dictionary = {}, now: float = -1.0) -> Dictionary:
	if now < 0:
		now = Time.get_unix_time_from_system()
	if kind != "create" and not data.created and not (args.get("desktop",false)==true and kind in ["feed","pet","wash"]):
		return {"ok": false, "text": "先给灵伴一个名字吧。"}
	if kind.begins_with("harbor."):
		var candidate=data.duplicate(true)
		if not dock.apply(candidate,kind,args) or not _valid(JSON.parse_string(JSON.stringify(candidate))):
			return {"ok":false,"text":"这一步还没准备好，请重新靠近确认。"}
		data.harbor=candidate.harbor
		return {"ok":true,"text":""}
	if kind.begins_with("echo_"):
		var reply=Echo.act(data,kind,args,now)
		if reply.ok and kind in ["echo_cross","echo_wind","echo_song"]: _bond("play")
		return reply
	if kind.begins_with("square_"):
		var prior=data.square.duplicate(true)
		var result = Square.act(data, kind, args)
		if not result.ok: data.square=prior
		if result.ok and kind in ["square_resident","square_accept","square_home"]:
			var lamp = data.square.lamps.back()
			Echo.note(data.echo, ("挂回窗边" if kind == "square_home" else "广场点灯") + " · " + "与".join(lamp.names) + " ｜ " + Square.PIECES[lamp.pieces[0]] + " × " + Square.PIECES[lamp.pieces[1]])
		return result
	if kind.begins_with("garden_"):
		return Garden.act(data, kind, args, now)
	if kind in ["pet", "feed", "wash", "game", "depart"] and Garden.guest_here(data.garden, now):
		return {"ok": false, "text": "我陪小灰在花园，等我们说完下次见再来。"}
	match kind:
		"create":
			if data.created:
				return {"ok": false, "text": "你的灵伴已经在这里了。"}
			var pet_name = str(args.get("name", "")).strip_edges().left(16)
			if pet_name.is_empty():
				return {"ok": false, "text": "给它取个名字再开始吧。"}
			data.name = pet_name
			data.color = Color.from_string(str(args.get("color", "#8ac9db")), Color.SKY_BLUE).to_html()
			data.created = true
			if args.get("interest") in Echo.ROUTES:
				data.echo.interest = args.interest
			data.style = "detail" if args.get("detail",false) else "brief"
			Echo.note(data.echo,"相遇 · 你叫我%s。窗边从今天起有了两个位置。" % pet_name)
		"pet", "feed", "wash":
			if not data.trip.is_empty():
				return {"ok": false, "text": "等我回到家，再一起玩吧。"}
			if kind=="wash" and wellness(now).clean==100:
				return {"ok":false,"text":"脸已经干净啦。"}
			if kind=="feed":
				if full(now): return {"ok":false,"text":"已经饱啦，留着待会儿吃吧。"}
				data.snack_at=now
			_bond(kind)
			if data.care == 0:
				Echo.note(data.echo,"初次相处 · " + {"pet":"你摸了摸我的头。","feed":"你分给我第一口点心。","wash":"你擦掉了我耳朵后面的灰。"}[kind])
			data.care = mini(int(data.care) + 1, 9999)
		"calm_game":
			_bond("play")
			data.games=mini(int(data.games)+1,9999)
			Echo.note(data.echo,"慢慢点亮五颗星 · 没有计时。")
		"game":
			_bond("play")
			data.echo.best = maxi(int(data.echo.best),clampi(int(args.get("hits",0)),0,5))
			if data.echo.first < 0:
				data.echo.first = clampi(int(args.get("hits",0)),0,5)
				Echo.note(data.echo,"第一颗微光 · 追了五次，接住 %d 颗。窗边留下了这一晚的光。" % data.echo.first)
			data.games = mini(int(data.games) + 1, 9999)
		"remember":
			var key = str(args.get("key", ""))
			if key not in ["nature", "craft", "brief", "detail"]:
				return {"ok": false, "text": "这项培养内容还没有准备好。"}
			_forget_key(key)
			if key in ["nature", "craft"]:
				data[key] = 3
			else:
				_forget_key("detail" if key == "brief" else "brief")
				data.style = key
			data.memories.append({"key": key, "text": str(args.get("text", "")).left(120), "source": "玩家明确确认"})
		"forget":
			_forget_key(str(args.get("key", "")))
		"depart":
			if not data.trip.is_empty():
				return {"ok": false, "text": "我正在外面探索，可以先等一会儿。"}
			var route = str(args.get("route", "auto"))
			if route == "auto":
				route = "garden" if data.nature >= data.craft else "workshop"
				if int(data.next_event) % 3 == 0 and not data.events.is_empty():
					route = "square"
			if not ROUTE_NAMES.has(route):
				return {"ok": false, "text": "暂时还没有这个地点。"}
			if route == "square" and data.events.is_empty():
				return {"ok": false, "text": "先带回一段见闻，再去广场分享吧。"}
			data.trip = {"route": route, "started": now}
		"advance":
			if data.trip.is_empty():
				return {"ok": false, "text": "先选一个外出方向吧。"}
			_finish_trip(1, "主动推进游戏时段")
		"return":
			data.trip = {}
		"evolve":
			if not can_evolve():
				return {"ok": false, "text": "再留下一项偏好、一次共同游戏和一次外出经历吧。"}
			data.previous_form = data.form
			data.form = candidate_form()
			data.evolved = true
		"restore":
			var old_form = data.form
			data.form = data.previous_form
			data.previous_form = old_form
		_:
			return {"ok": false, "text": "还没有准备好这项动作。"}
	return {"ok": true, "text": ""}

func _forget_key(key: String) -> void:
	data.memories = data.memories.filter(func(m): return m.key != key)
	if key in ["nature", "craft"]:
		data[key] = 0
	if key in ["brief", "detail"] and data.style == key:
		data.style = "brief"

func can_evolve() -> bool:
	return not data.evolved and has_preference() and data.games > 0 and data.visits > 0

func has_preference() -> bool:
	return data.nature > 0 or data.craft > 0 or not data.garden.intent.is_empty()

func candidate_form() -> String:
	if not data.garden.intent.is_empty():
		return "leaf" if data.garden.intent.key == "wild" else "star"
	return "leaf" if data.nature >= data.craft else "star"

func reconcile(now: float) -> int:
	if data.trip.is_empty():
		return 0
	var elapsed = clampf(now - float(data.trip.started), 0, MAX_OFFLINE_SECONDS)
	var count = mini(int(elapsed / TRIP_SECONDS), MAX_OFFLINE_EVENTS)
	if count > 0:
		_finish_trip(count, "按现实经过时长推进")
	return count

func _finish_trip(count: int, mode: String) -> void:
	var route = str(data.trip.route)
	if data.trip.get("legacy", false):
		mode = "V0.1 旧行程 · " + mode
	for i in range(count):
		var id = int(data.next_event)
		var npc = "小灰" if id % 2 == 1 else "小蓝"
		var event = {"id": id, "route": route, "npc": npc, "mode": mode, "time": Time.get_datetime_string_from_system()}
		match route:
			"garden":
				event.title = ["叶子背面的光", "一朵迟开的花", "花园里的新朋友"][id % 3]
				event.fact = "在花园和系统居民%s一起观察了叶脉，还找到一片特别的叶子。" % npc
				event.item = "花叶标本"
				event.reason = "本次选择花园，或自然兴趣影响了自主出行。"
			"workshop":
				event.title = ["转动的第一枚齿轮", "一起完成的小装置", "工坊里的小尝试"][id % 3]
				event.fact = "在工坊向系统居民%s请教，拼出了一个会转动的小装置。" % npc
				event.item = "齿轮小物"
				event.reason = "本次选择工坊，或机关兴趣影响了自主出行。"
			"square":
				event.title = "广场上的发现交换"
				var previous = str(data.events.back().title) if not data.events.is_empty() else "一次散步"
				event.fact = "在广场向系统居民%s分享了《%s》，约好下次再交换游戏里的发现。" % [npc, previous]
				event.item = "相遇纪念"
				event.reason = "已有外出经历，开启了分享路线。"
		data.events.append(event)
		if data.events.size() > 30:
			data.events.pop_front()
		data.items[event.item] = int(data.items.get(event.item, 0)) + 1
		data.next_event = id + 1
		data.visits += 1
	data.trip = {}

func describe(event: Dictionary) -> String:
	if data.style == "detail":
		return "%s 我把这次经历留在了手记里，带回了%s。下次你想陪我往哪个方向走？" % [event.fact, event.item]
	return "%s 带回了%s！" % [event.fact, event.item]

func local_reply(text: String) -> Dictionary:
	if Garden._any(text, ["怎么来", "来历", "想起", "回忆", "为什么"]):
		var names = {"leafnote": ["落叶签", "叶签"], "stoneart": ["石子画"], "flower": ["花笺"], "leaf": ["落叶"], "stone": ["小石", "石头"]}
		for key in names:
			if Garden._any(text, names[key]):
				var record = Garden.object_memory(data.garden, key)
				var reply = Garden.result_text(record) + " " + str(record.reason) if not record.is_empty() else ("这件小物还在，但详细来历没有保留下来。" if Garden.owns_object(data.garden, key) else "这件小物还没有留下来，等我们有了那段真实经历再说。")
				return {"reply": reply, "candidates": []}
	if Garden._any(text, ["想做什么", "自己的想法", "小念头", "小心愿", "想去哪"]):
		var proposal = Garden.wish(data)
		return {"reply": proposal.reason if not proposal.is_empty() else "现在没有新的小念头。可以先陪你待着，等下一段经历。", "candidates": []}
	var record_reply = reply_about_garden(text)
	if not record_reply.is_empty():
		return {"reply": record_reply, "candidates": []}
	var garden_reply = Garden.say(text)
	if not garden_reply.is_empty():
		return garden_reply
	var candidates = []
	if not ("不喜欢" in text or "讨厌" in text):
		if "花" in text or "自然" in text or "植物" in text:
			candidates.append({"key": "nature", "text": "角色兴趣 · 自然观察"})
		if "机关" in text or "机械" in text or "拼搭" in text:
			candidates.append({"key": "craft", "text": "角色兴趣 · 机关探索"})
	if "简短" in text or "少说" in text:
		candidates.append({"key": "brief", "text": "表达习惯 · 简短分享"})
	elif "详细" in text or "多讲" in text:
		candidates.append({"key": "detail", "text": "表达习惯 · 详细讲述"})
	var response = "我在这里。要摸摸我，还是一起去看看外面的世界？"
	if not candidates.is_empty():
		response = "我听到了一些培养方向。你可以选择要让我记住的部分。"
	elif ("今天" in text or "经历" in text or "谁" in text or "见闻" in text) and not data.events.is_empty():
		response = describe(data.events.back())
	elif "累" in text or "难过" in text:
		response = "那就先坐一会儿吧，我陪着你。今天也可以只在家里待着。"
	return {"reply": response, "candidates": candidates}

func reply_about_garden(text: String) -> String:
	var asks_why = Garden._any(text, ["为什么", "为啥", "怎么想", "怎么决定", "怎么选"])
	var asks_guest = Garden._any(text, ["小灰", "见到谁", "遇到谁", "来访", "客人"])
	var asks_story = asks_guest or Garden._any(text, ["刚才", "后来呢", "今天做", "发生了", "今天的事", "见闻", "经历", "然后呢"])
	if not asks_why and not asks_story:
		return ""
	if data.garden.records.is_empty():
		return "我们还没在花园留下经历。先一起去看看吧。"
	var record: Dictionary = data.garden.records.back()
	if asks_guest:
		var found = false
		for i in range(data.garden.records.size() - 1, -1, -1):
			if data.garden.records[i].action in Garden.GUEST_ACTIONS:
				record = data.garden.records[i]
				found = true
				break
		if not found:
			return "小灰是住在附近的系统居民。我们还没有在这座花园里和它见过面，可以邀请它来。"
	var result = Garden.result_text(record)
	if asks_why:
		return result + " " + str(record.reason)
	if data.style == "detail":
		result += " " + str(record.reason)
	return result + (" 还想起了你陪我浇水的那一小会儿。" if record.action == "bloom" else " 这件事留在花园手记里了。")

func full(now:float) -> bool:
	var elapsed=now-float(data.get("snack_at",-1000))
	return elapsed>=0 and elapsed<FULL_SECONDS

func snack_objection(now: float) -> String:
	if not data.trip.is_empty(): return "等我回来再吃吧。"
	if Garden.guest_here(data.garden,now): return "我还在陪小灰呢。"
	if full(now): return "吃饱啦，先放一会儿。"
	return ""

func save_to(folder: String) -> bool:
	if newer: return false
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var next_sequence = sequence + 1
	var payload = JSON.stringify(data)
	var envelope = {"sequence": next_sequence, "payload": payload, "sha256": payload.sha256_text()}
	var path = folder.path_join("%s-%d.json" % [storage_prefix, next_sequence % 2])
	var pending = path + ".writing"
	var file = FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var success = file.get_error() == OK
	file.close()
	if success:
		success = DirAccess.rename_absolute(pending,path) == OK
	if success:
		sequence = next_sequence
	return success

func load_from(folder: String, legacy_only: bool = false) -> bool:
	if not DirAccess.dir_exists_absolute(folder):
		return false
	newer=false
	var normal = _read_pair(folder, "companion", legacy_only)
	if newer: return false
	var best: Dictionary = normal.best
	if best.is_empty():
		var prefixes = []
		for filename in DirAccess.get_files_at(folder):
			if filename.begins_with("recovery-") and (filename.ends_with("-0.json") or filename.ends_with("-1.json")):
				var prefix = filename.left(filename.length() - 7)
				if prefix not in prefixes:
					prefixes.append(prefix)
		prefixes.sort()
		prefixes.reverse()
		for prefix in prefixes:
			var recovery = _read_pair(folder, prefix, legacy_only)
			if newer: return false
			if not recovery.best.is_empty():
				best = recovery.best
				storage_prefix = prefix
				load_notice = "已接续上次单独保存的恢复进度。"
				break
		if best.is_empty() and (normal.present or not prefixes.is_empty()):
			load_notice = "旧存档暂时无法读取，原文件保留。新进度会另存为恢复档。"
			storage_prefix = "recovery-%016d" % int(Time.get_unix_time_from_system() * 1000000.0)
	if best.is_empty():
		return false
	data = best.payload
	if not data.has("square"):
		data.square = Square.fresh()
	loaded_version = int(data.version)
	sequence = int(best.sequence)
	if int(data.version) == 1:
		data.garden = Garden.fresh()
		if not data.trip.is_empty():
			data.trip.legacy = true
	if not data.garden.has("round"):
		data.garden.round = 0
	if not data.garden.has("guest"):
		data.garden.guest = Garden.fresh_guest()
	if not data.garden.has("wishes"):
		data.garden.wishes = Garden.fresh_wishes()
	if loaded_version < 6:
		Garden.migrate_album(data.garden)
	if loaded_version < 7:
		data.echo = Echo.fresh()
		data.echo.interest = "gear" if data.craft > data.nature else ("leaf" if data.nature > 0 else "glass")
	if not data.echo.has("letter"):
		data.echo.letter = ""
	if not data.echo.has("cards"):
		data.echo.cards = [] if data.echo.core == "" else [data.echo.core]
	data.echo.merge({"pin":"","secrets":[],"best":maxi(0,int(data.echo.first))})
	if loaded_version<8: data.harbor=Harbor.fresh()
	data.version = 8
	dock.enter("outside")
	if normal.damaged and load_notice.is_empty():
		load_notice = "已从最近有效副本恢复进度。"
	return true

func import_legacy(folder: String) -> bool:
	if data.created:
		return false
	var previous = get_script().new()
	if not previous.load_from(folder, true) or not previous.data.created:
		return false
	data = previous.data
	return true

func import_previous(folder: String) -> bool:
	if data.created or newer:
		return false
	var previous = get_script().new()
	if not previous.load_from(folder) or previous.loaded_version not in [1, 2, 3, 4, 5, 6, 7, 8] or not previous.data.created:
		return false
	# The desk can be petted before the first visit. Keep those interactions exactly once.
	if data.care>0:
		previous.data.care=mini(9999,int(previous.data.care)+int(data.care))
		if data.has("well"):
			var w=data.well.duplicate(true)
			if previous.data.has("well"):
				var old=previous.data.well
				w.mask=int(w.mask)|int(old.mask)
				w.plays=old.plays
				w.joy=mini(100,int(old.joy)+int(w.joy)-55)
				if (int(data.well.mask)&4)==0: w.clean=maxi(0,int(old.clean)+int(w.clean)-80)
			previous.data.well=w
		if data.has("snack_at") and data.snack_at>previous.data.get("snack_at",0):
			previous.data.snack_at=data.snack_at
	data = previous.data
	return true

func _read_pair(folder: String, prefix: String, legacy_only: bool) -> Dictionary:
	var result = {"best": {}, "present": false, "damaged": false}
	for slot in range(2):
		var path = folder.path_join("%s-%d.json" % [prefix, slot])
		if not FileAccess.file_exists(path):
			continue
		result.present = true
		var candidate = _read_file(path, legacy_only)
		if candidate.is_empty():
			result.damaged = true
			continue
		if result.best.is_empty() or candidate.sequence > result.best.sequence:
			result.best = candidate
	return result

func _read_file(path: String, legacy_only: bool) -> Dictionary:
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var envelope = parser.data
	if not envelope is Dictionary or not envelope.get("payload") is String or not envelope.get("sequence") is float:
		return {}
	if not is_finite(envelope.sequence) or envelope.sequence < 1 or envelope.sequence >= 1000000000 or floorf(envelope.sequence) != envelope.sequence:
		return {}
	if envelope.get("sha256", "") != envelope.payload.sha256_text() or parser.parse(envelope.payload) != OK:
		return {}
	var candidate = parser.data
	if candidate is Dictionary and typeof(candidate.get("version")) in [TYPE_FLOAT,TYPE_INT] and candidate.version>8:
		newer=true
		load_notice="存档来自更新版本。本目录已停止写入，请更新游戏或另选解压目录。"
		return {}
	if not _valid(candidate) or (legacy_only and int(candidate.version) != 1):
		return {}
	return {"sequence": int(envelope.sequence), "payload": candidate}

func _valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if value.has("well"):
		if not value.well is Dictionary: return false
		var bounds={"clean":100,"joy":100,"mask":7,"plays":9999}
		for k in bounds:
			var n=value.well.get(k)
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n<0 or n>bounds[k] or int(n)!=n: return false
	if value.has("snack_at") and (typeof(value.snack_at) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value.snack_at) or value.snack_at<0):
		return false
	var defaults = fresh()
	for key in defaults:
		if key in ["garden", "square", "echo","harbor"]:
			continue
		if not value.has(key):
			return false
		var expected = typeof(defaults[key])
		var actual = typeof(value[key])
		if expected == TYPE_INT:
			if actual not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value[key])) or value[key] < 0 or value[key] > 100000000:
				return false
		elif expected != actual:
			return false
	if int(value.version) not in [1, 2, 3, 4, 5, 6, 7, 8] or float(value.version) != floorf(float(value.version)) or value.name.length() > 16 or value.form not in ["base", "leaf", "star"] or value.previous_form not in ["base", "leaf", "star"] or value.style not in ["brief", "detail"]:
		return false
	if int(value.version) >= 2 and not Garden.valid(value.get("garden"), int(value.version)):
		return false
	if int(value.version) >= 7 and not Echo.valid(value.get("echo")):
		return false
	if value.has("square") and not Square.valid(value.square):
		return false
	if int(value.version)==8 and not Harbor.valid(value): return false
	if value.events.size() > 30 or value.memories.size() > 20:
		return false
	for m in value.memories:
		if not m is Dictionary or m.get("key") not in ["nature", "craft", "brief", "detail"] or not m.get("text") is String:
			return false
	for e in value.events:
		if not e is Dictionary:
			return false
		for key in ["title", "fact", "item", "npc", "reason", "time", "mode", "route"]:
			if not e.get(key) is String or e[key].length() > 600:
				return false
		if not e.get("id") is float:
			return false
	for item in value.items:
		if not value.items[item] is float or value.items[item] < 0:
			return false
	if not value.trip.is_empty():
		if value.trip.get("route") not in ROUTE_NAMES or not value.trip.get("started") is float or not is_finite(value.trip.started):
			return false
	return true
