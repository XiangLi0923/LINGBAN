extends RefCounted
## A single room with two mutable plots. The ledger, scene and dialogue share these facts.

const INTERVAL = 45.0
const ACTION_TIME = 4.0
const MAX_AWAY = 86400.0
const MAX_CATCHUP = 3
const MAX_RECORDS = 36
const PLOT = {"wild": "野花角", "tidy": "石阶小径"}
const INTENT = {"wild": "给野花留一角", "tidy": "希望小径好走"}
const MODE = {"together": "一起观察", "delegated": "这次由灵伴决定", "self": "灵伴自行发起"}
const ACTION = {"observe": "停下来观察", "seed": "留下种牌", "sprout": "照看新芽", "tidy": "归拢踏石",
	"water": "一起给新芽浇水", "bloom": "照看花苞", "press": "留下一页花笺"}

static func fresh() -> Dictionary:
	return {"wild": 0, "tidy": false, "round": 0, "intent": {}, "shared": {}, "allowed": false,
		"next_at": 0.0, "plan": {}, "records": [], "next_id": 1, "seen": 0}

static func say(text: String) -> Dictionary:
	var related = _any(text, ["花园", "野花", "种花", "小径", "石阶", "踏石"])
	if not related:
		return {}
	var wild = _any(text, ["留一角", "自己长", "自然长", "自然生长", "留着野花", "保留野花"])
	var tidy = _any(text, ["理整齐", "整理", "整齐", "好走", "归位", "理一理", "挪开"])
	var unsure = _any(text, ["不要", "不用", "别", "不想", "不喜欢", "不该", "不必", "讨厌", "不需要", "还是", "但是", "？", "?"])
	if not unsure and wild != tidy:
		var key = "wild" if wild else "tidy"
		return {"reply": "我听到你想「%s」。要把它留在花园手记里吗？" % INTENT[key],
			"candidates": [{"key": key, "text": INTENT[key], "garden": true}]}
	return {"reply": "我还不确定你想怎样照料花园。可以先看看两处，再选一条想让我记住的意向。",
		"candidates": [], "garden_hint": true}

static func _any(text: String, phrases: Array) -> bool:
	for phrase in phrases:
		if phrase in text:
			return true
	return false

static func act(data: Dictionary, kind: String, args: Dictionary, now: float) -> Dictionary:
	var g: Dictionary = data.garden
	match kind:
		"garden_intent":
			var key = str(args.get("key", ""))
			if not INTENT.has(key):
				return _result(false, "还没有这个花园意向。")
			var last_shared = int(g.shared.get("id", 0))
			for i in range(g.records.size() - 1, -1, -1):
				if g.records[i].mode == "together":
					last_shared = int(g.records[i].id)
					break
			g.intent = {"key": key, "confirmed": now, "source": "本格确认", "related": last_shared}
			return _result(true, "记住了「%s」。等下一次去花园时，我会想起它。" % INTENT[key])
		"garden_forget":
			g.intent = {}
			return _result(true, "我会按后来的经历照料花园。之前做过的事还留在那里。")
		"garden_allow":
			var allow = bool(args.get("enabled", false))
			if allow and g.shared.is_empty():
				return _result(false, "先一起到花园里看一看吧。")
			if g.allowed == allow:
				return _result(false, "")
			g.allowed = allow
			g.next_at = now + INTERVAL if allow else 0.0
			return _result(true, "我们各自待着时，我也可以去看看花园了。" if allow else "接下来我会等你一起去花园。")
		"garden_observe", "garden_delegate":
			if not g.plan.is_empty() or not data.trip.is_empty():
				return _result(false, "让我先把手头这件事做完。")
			if kind == "garden_observe":
				var plot = str(args.get("plot", ""))
				if not PLOT.has(plot):
					return _result(false, "先选一处想一起看的地方吧。")
				_begin(g, {"action": "observe", "plot": plot, "reason": "你约我来这里一起看看。", "basis": "invitation"}, "together", now)
			else:
				_begin(g, choose(g), "delegated", now)
			return _result(true, plan_text(g.plan))
		"garden_water", "garden_press":
			if not g.plan.is_empty() or not data.trip.is_empty():
				return _result(false, "等我把眼前这件小事做完，再一起去。")
			var water = kind == "garden_water"
			if (water and int(g.wild) != 2) or (not water and int(g.wild) != 4):
				return _result(false, "新芽还没有准备好喝水。" if water else "再等这茬新花开好，我们就能留一朵在小屋里。")
			var choice = {"action": "water" if water else "press", "plot": "wild", "basis": "invitation",
				"reason": "你陪我给三株新芽浇水，想看看它们之后的样子。" if water else "你邀请我把这一茬的一朵花留进花笺里，种牌下再等下一茬。"}
			_begin(g, choice, "together", now)
			return _result(true, plan_text(g.plan))
		"garden_seen":
			g.seen = int(g.next_id) - 1
			return _result(true, "")
	return _result(false, "")

static func _result(ok: bool, message: String) -> Dictionary:
	return {"ok": ok, "text": message}

static func choose(g: Dictionary) -> Dictionary:
	var can_wild = int(g.wild) < 2 or int(g.wild) == 3
	var can_tidy = not g.tidy
	if not can_wild and not can_tidy:
		var reason = "新芽在等水。我想等你回来一起照料它们。" if int(g.wild) == 2 else "新花已经开好，想等你一起把这一茬留在小屋里。"
		return {"action": "observe", "plot": "wild", "reason": reason, "basis": "environment"}
	var plot = "wild" if can_wild else "tidy"
	var basis = "environment"
	var reason = "这里还有一处可以照料。"
	var intent = str(g.intent.get("key", ""))
	if (intent == "wild" and can_wild) or (intent == "tidy" and can_tidy):
		plot = intent
		basis = "intention"
		reason = "想起我们说定的「%s」，这里也还有事可做。" % INTENT[intent]
	elif can_wild and can_tidy and not g.records.is_empty():
		plot = str(g.records.back().plot)
		basis = "experience"
		reason = "上次在这里停留过，想接着看看。"
	elif can_wild and can_tidy:
		reason = "两处都可以照料，先去离家门较近的野花角。"
	var action = "tidy"
	if plot == "wild":
		action = "seed" if int(g.wild) == 0 else ("bloom" if int(g.wild) == 3 else "sprout")
		if action == "bloom":
			reason += " 我们一起浇过水，想看看那几片叶子后来怎样了。"
	return {"action": action, "plot": plot, "reason": reason, "basis": basis}

static func _begin(g: Dictionary, choice: Dictionary, mode: String, started: float) -> void:
	g.plan = choice
	g.plan.merge({"mode": mode, "start": started, "due": started + ACTION_TIME})
	if g.allowed:
		g.next_at = maxf(float(g.next_at), started + INTERVAL)

static func ready(g: Dictionary, now: float) -> bool:
	return (not g.plan.is_empty() and now >= float(g.plan.due)) or (g.plan.is_empty() and g.allowed and now >= float(g.next_at))

static func advance(data: Dictionary, now: float, catch_up: bool = false) -> bool:
	var g: Dictionary = data.garden
	if not data.created or not data.trip.is_empty() or not ready(g, now):
		return false
	var changed = false
	var completed = 0
	while completed < MAX_CATCHUP:
		if not g.plan.is_empty():
			if now < float(g.plan.due):
				break
			_finish(data, g, catch_up)
			completed += 1
			changed = true
			if not catch_up:
				break
		elif g.allowed and now >= float(g.next_at):
			var started = maxf(float(g.next_at), now - MAX_AWAY) if catch_up else now
			if catch_up and started + ACTION_TIME > now:
				break
			_begin(g, choose(g), "self", started)
			changed = true
			if not catch_up:
				break
		else:
			break
	if catch_up and completed >= MAX_CATCHUP and g.allowed and float(g.next_at) <= now:
		g.next_at = now + INTERVAL
	return changed

static func _finish(data: Dictionary, g: Dictionary, catch_up: bool) -> void:
	var record: Dictionary = g.plan.duplicate()
	g.plan = {}
	var before = {"wild": g.wild, "tidy": g.tidy, "round": g.round}
	match record.action:
		"seed": g.wild = 1
		"sprout": g.wild = 2
		"tidy": g.tidy = true
		"water": g.wild = 3
		"bloom": g.wild = 4
		"press":
			g.wild = 1
			g.round = int(g.round) + 1
	var changed = before.wild != g.wild or before.tidy != g.tidy or before.round != g.round
	if not changed and record.mode == "self":
		return
	record.id = int(g.next_id)
	record.before = before
	record.after = {"wild": g.wild, "tidy": g.tidy, "round": g.round}
	record.offline = catch_up
	g.next_id = int(g.next_id) + 1
	g.records.append(record)
	if g.records.size() > MAX_RECORDS:
		g.records.pop_front()
	if record.mode == "together" and g.shared.is_empty():
		g.shared = {"id": record.id, "plot": record.plot, "time": record.due}
	if changed:
		data.visits = mini(int(data.visits) + 1, 9999)

static func plan_text(plan: Dictionary) -> String:
	return "%s · 正去%s%s。" % [MODE[plan.mode], PLOT[plan.plot], ACTION[plan.action]]

static func result_text(record: Dictionary) -> String:
	match record.action:
		"seed": return "野花角多了一枚种牌。"
		"sprout": return "种牌旁冒出了几片新叶。"
		"tidy": return "散落的石块排回了路边。"
		"water": return "我们一起给三株新芽浇了水，叶片舒展开来。"
		"bloom": return "浇过水的那片新芽，开出了这一茬的小花。"
		"press": return "小屋里多了一页花笺，种牌旁又留出了一角。"
	return "在%s一起看了一会儿。" % PLOT[record.plot] if record.mode == "together" else "在%s停下来观察了一会儿。" % PLOT[record.plot]

static func valid(g: Variant, schema: int = 3) -> bool:
	if not g is Dictionary or not _plots_valid(g):
		return false
	if schema == 2 and g.wild > 2:
		return false
	if schema >= 3 and (not _number(g.get("round")) or floorf(float(g.round)) != float(g.round)):
		return false
	if not g.get("allowed") is bool or not _number(g.get("next_at")) or not _number(g.get("next_id")) or not _number(g.get("seen")):
		return false
	if g.next_id < 1 or g.seen >= g.next_id or not g.get("records") is Array or g.records.size() > MAX_RECORDS:
		return false
	for key in ["intent", "shared", "plan"]:
		if not g.get(key) is Dictionary:
			return false
	if not g.intent.is_empty() and (not INTENT.has(g.intent.get("key")) or not _number(g.intent.get("confirmed")) or not _number(g.intent.get("related"))):
		return false
	if not g.shared.is_empty() and (not PLOT.has(g.shared.get("plot")) or not _number(g.shared.get("id")) or not _number(g.shared.get("time"))):
		return false
	if not g.plan.is_empty() and not _action_valid(g.plan):
		return false
	for record in g.records:
		if not record is Dictionary or not _action_valid(record) or not _number(record.get("id")) or not record.get("offline") is bool:
			return false
		if not _plots_valid(record.get("before")) or not _plots_valid(record.get("after")):
			return false
	return true

static func _plots_valid(g: Variant) -> bool:
	return g is Dictionary and _number(g.get("wild")) and g.wild <= 4 and floorf(g.wild) == g.wild and g.get("tidy") is bool and (not g.has("round") or (_number(g.round) and floorf(float(g.round)) == float(g.round)))

static func _action_valid(record: Dictionary) -> bool:
	return PLOT.has(record.get("plot")) and ACTION.has(record.get("action")) and MODE.has(record.get("mode")) and record.get("reason") is String and record.reason.length() <= 160 and record.get("basis") in ["intention", "experience", "environment", "invitation"] and _number(record.get("start")) and _number(record.get("due")) and record.start <= record.due

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0
