extends RefCounted
## All durable game outcomes live here. Dialogue has no authority to change rewards.

const TRIP_SECONDS = 30.0
const MAX_OFFLINE_EVENTS = 3
const MAX_OFFLINE_SECONDS = 86400.0
const ROUTE_NAMES = {"garden": "花园观察", "workshop": "工坊尝试", "square": "广场交换发现"}
var data: Dictionary = fresh()
var sequence = 0
var load_notice = ""
var storage_prefix = "companion"

func fresh() -> Dictionary:
	return {"version": 1, "created": false, "name": "小蓝", "color": "#8ac9db",
		"care": 0, "games": 0, "visits": 0, "nature": 0, "craft": 0,
		"style": "brief", "form": "base", "previous_form": "base", "evolved": false,
		"memories": [], "events": [], "items": {}, "trip": {}, "next_event": 1}

func act(kind: String, args: Dictionary = {}, now: float = -1.0) -> Dictionary:
	if now < 0:
		now = Time.get_unix_time_from_system()
	if kind != "create" and not data.created:
		return {"ok": false, "text": "先给灵伴一个名字吧。"}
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
		"pet", "feed":
			if not data.trip.is_empty():
				return {"ok": false, "text": "等我回到家，再一起玩吧。"}
			data.care = mini(int(data.care) + 1, 9999)
		"game":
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
	return not data.evolved and (data.nature > 0 or data.craft > 0) and data.games > 0 and data.visits > 0

func candidate_form() -> String:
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

func save_to(folder: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var next_sequence = sequence + 1
	var payload = JSON.stringify(data)
	var envelope = {"sequence": next_sequence, "payload": payload, "sha256": payload.sha256_text()}
	var path = folder.path_join("%s-%d.json" % [storage_prefix, next_sequence % 2])
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var success = file.get_error() == OK
	file.close()
	if success:
		sequence = next_sequence
	return success

func load_from(folder: String) -> bool:
	var best: Dictionary = {}
	var present = false
	var damaged = false
	for slot in range(2):
		var path = folder.path_join("%s-%d.json" % [storage_prefix, slot])
		if not FileAccess.file_exists(path):
			continue
		present = true
		var parser = JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path)) != OK:
			damaged = true
			continue
		var envelope = parser.data
		if not envelope is Dictionary or not envelope.get("payload") is String or not envelope.get("sequence") is float:
			damaged = true
			continue
		if envelope.get("sha256", "") != envelope.payload.sha256_text():
			damaged = true
			continue
		var payload_parser = JSON.new()
		if payload_parser.parse(envelope.payload) != OK:
			damaged = true
			continue
		var candidate = payload_parser.data
		if not _valid(candidate):
			damaged = true
			continue
		if best.is_empty() or envelope.sequence > best.sequence:
			best = envelope
	if best.is_empty():
		if present:
			load_notice = "已有存档无法读取，原文件保留。本次新进度将存入单独的恢复档。"
			storage_prefix = "recovery-%s" % str(Time.get_unix_time_from_system()).replace(".", "-")
		return false
	data = JSON.parse_string(best.payload)
	sequence = int(best.sequence)
	if damaged:
		load_notice = "已从最近有效副本恢复进度。"
	return true

func _valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var defaults = fresh()
	for key in defaults:
		if not value.has(key):
			return false
		var expected = typeof(defaults[key])
		var actual = typeof(value[key])
		if expected == TYPE_INT:
			if actual not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value[key])) or value[key] < 0 or value[key] > 100000000:
				return false
		elif expected != actual:
			return false
	if int(value.version) != 1 or value.name.length() > 16 or value.form not in ["base", "leaf", "star"] or value.previous_form not in ["base", "leaf", "star"] or value.style not in ["brief", "detail"]:
		return false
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
