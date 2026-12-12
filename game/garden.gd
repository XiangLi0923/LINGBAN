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
	"water": "一起给新芽浇水", "bloom": "照看花苞", "press": "留下一页花笺",
	"meet": "迎接小灰", "leafnote": "和小灰做叶签", "stoneart": "和小灰摆石子画", "goodbye": "和小灰告别",
	"collectleaf": "找一片落叶", "collectstone": "挑一颗小石"}
const GUEST_ACTIONS = ["meet", "leafnote", "stoneart", "goodbye"]
const COLLECT = {"collectleaf": "leaf", "collectstone": "stone"}
const OBJECT_NAMES = {"leaf": "窗边落叶", "stone": "窗边小石", "flower": "小屋花笺", "leafnote": "花角叶签", "stoneart": "路边石子画"}
const OBJECT_ACTION = {"collectleaf": "leaf", "collectstone": "stone", "press": "flower", "leafnote": "leafnote", "stoneart": "stoneart"}
const MAX_FAVORITES = 6

static func fresh() -> Dictionary:
	return {"wild": 0, "tidy": false, "round": 0, "intent": {}, "shared": {}, "allowed": false,
		"next_at": 0.0, "plan": {}, "records": [], "next_id": 1, "seen": 0, "guest": fresh_guest(), "wishes": fresh_wishes(), "album": fresh_album()}

static func fresh_album() -> Dictionary:
	return {"objects": {}, "favorites": []}

static func owns_object(g: Dictionary, key: String) -> bool:
	if key in ["leaf", "stone"]:
		return g.wishes[key]
	if key in ["leafnote", "stoneart"]:
		return g.guest[key]
	return key == "flower" and int(g.round) > 0

static func _remember_object(g: Dictionary, record: Dictionary) -> void:
	if not OBJECT_ACTION.has(record.action):
		return
	var key: String = OBJECT_ACTION[record.action]
	if owns_object(g, key) and (key == "flower" or not record.before.get(key, false)):
		g.album.objects[key] = record.duplicate(true)

static func migrate_album(g: Dictionary) -> void:
	g.album = fresh_album()
	for record in g.records:
		_remember_object(g, record)

static func object_memory(g: Dictionary, key: String) -> Dictionary:
	return g.album.objects.get(key, {}) if owns_object(g, key) else {}

static func is_favorite(g: Dictionary, id: int) -> bool:
	for record in g.album.favorites:
		if int(record.id) == id:
			return true
	return false

static func memory_change(record: Dictionary) -> String:
	if record.action in COLLECT:
		return "窗边多了" + ("一片落叶。" if record.action == "collectleaf" else "一颗小石。")
	if record.action == "leafnote":
		return "花角旁从没有叶签，到挂起了我们做的叶签。"
	if record.action == "stoneart":
		return "路边从没有石子画，到多了一圈我们摆的石子。"
	return "小屋留下这茬花的花笺，种牌旁又留出了下一茬的位置。"

static func fresh_wishes() -> Dictionary:
	return {"leaf": false, "stone": false, "show_leaf": true, "show_stone": true, "later_after": 0}

static func wish(data: Dictionary) -> Dictionary:
	var g: Dictionary = data.garden
	var candidates = {}
	for plot in ["wild", "tidy"]:
		var item = "leaf" if plot == "wild" else "stone"
		if g.wishes[item]:
			continue
		var actions = {}
		var evidence = []
		var shared = false
		for record in g.records:
			if record.plot != plot or record.action in GUEST_ACTIONS and record.action not in ["leafnote", "stoneart"] or record.action in COLLECT:
				continue
			actions[record.action] = true
			evidence.append(record)
			shared = shared or record.mode == "together"
		if actions.size() < 2 or not shared or evidence.is_empty():
			continue
		var recent: Dictionary = evidence.back()
		if int(recent.id) <= int(g.wishes.later_after):
			continue
		var first: Dictionary = evidence.front()
		for record in evidence:
			if record.action != recent.action:
				first = record
				break
		var reason = "在%s%s，也%s。我想%s，留在窗边想起这段日子。" % [PLOT[plot], ACTION[first.action], ACTION[recent.action], "找一片落叶" if item == "leaf" else "挑一颗小石"]
		candidates[plot] = {"action": "collectleaf" if item == "leaf" else "collectstone", "plot": plot,
			"source": int(recent.id), "reason": reason, "basis": "experience", "origin": "wish",
			"evidence": [{"id": first.id, "text": result_text(first)}, {"id": recent.id, "text": result_text(recent)}]}
	if candidates.is_empty():
		return {}
	var preferred = str(g.intent.get("key", ""))
	if candidates.has(preferred):
		return candidates[preferred]
	preferred = "wild" if int(data.nature) > int(data.craft) else ("tidy" if int(data.craft) > int(data.nature) else "")
	if candidates.has(preferred):
		return candidates[preferred]
	if candidates.size() == 2:
		return candidates.wild if int(candidates.wild.source) > int(candidates.tidy.source) else candidates.tidy
	return candidates.values()[0]

static func fresh_guest() -> Dictionary:
	return {"visits": 0, "leafnote": false, "stoneart": false, "waiting": false, "leave_at": 0.0, "next_at": 0.0, "plot": "wild"}

static func guest_here(g: Dictionary, now: float) -> bool:
	return g.guest.waiting or now < float(g.guest.leave_at) or (not g.plan.is_empty() and g.plan.action in GUEST_ACTIONS)

static func guest_choice(g: Dictionary) -> Dictionary:
	var intent = str(g.intent.get("key", ""))
	if intent == "wild":
		return {"action": "leafnote", "plot": "wild", "basis": "intention", "reason": "想起我们说定给野花留一角。小灰提议捡一片落叶做叶签，不摘花。"}
	if intent == "tidy":
		return {"action": "stoneart", "plot": "tidy", "basis": "intention", "reason": "想起我们说定小径要好走。小灰提议在路边摆石子画，留出落脚处。"}
	if g.guest.leafnote and not g.guest.stoneart:
		return {"action": "stoneart", "plot": "tidy", "basis": "experience", "reason": "上次已经一起留过叶签。小灰提议这次看看路边的石子。"}
	if g.guest.stoneart and not g.guest.leafnote:
		return {"action": "leafnote", "plot": "wild", "basis": "experience", "reason": "上次已经一起摆过石子画。小灰提议这次找一片落叶。"}
	if g.tidy:
		return {"action": "stoneart", "plot": "tidy", "basis": "environment", "reason": "小径已经整理好。小灰想在路边摆一幅石子画，不挪动踏石。"}
	return {"action": "leafnote", "plot": "wild", "basis": "environment", "reason": "野花角旁有落叶。小灰想和我们做一枚叶签，留住这次见面。"}

static func guest_greeting(g: Dictionary) -> String:
	var start = "小灰（系统居民）在花园等我们。" if int(g.guest.visits) <= 1 else "小灰（系统居民）又来了。"
	if g.guest.leafnote or g.guest.stoneart:
		start += "它还记得我们留下的%s。" % ("叶签和石子画" if g.guest.leafnote and g.guest.stoneart else ("叶签" if g.guest.leafnote else "石子画"))
	return start + str(guest_choice(g).reason)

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
	if kind in ["garden_observe", "garden_delegate", "garden_water", "garden_press", "garden_tend"] and guest_here(g, now):
		return _result(false, "小灰还在花园。先和它做点什么，或说声下次见吧。")
	match kind:
		"garden_pin":
			var record = object_memory(g, str(args.get("key", "")))
			if record.is_empty() or int(record.id) != int(args.get("id", -1)):
				return _result(false, "这件物件还没有可珍藏的详细来历，或当前回忆已更新。")
			if is_favorite(g, int(record.id)):
				return _result(false, "这页已经在珍藏里。")
			if g.album.favorites.size() >= MAX_FAVORITES:
				return _result(false, "六页珍藏已经放满。先收起一页，再留下这次相处吧。")
			g.album.favorites.append(record.duplicate(true))
			return _result(true, "这页留下来了，可以从手记里的珍藏再看。")
		"garden_unpin":
			var id = int(args.get("id", -1))
			if not is_favorite(g, id):
				return _result(false, "这页已经不在珍藏里。")
			g.album.favorites = g.album.favorites.filter(func(record): return int(record.id) != id)
			return _result(true, "已移出珍藏，物件和现有手记保留。")
		"garden_wish", "garden_wish_later":
			var proposal = wish(data)
			if proposal.is_empty() or int(args.get("source", -1)) != int(proposal.source) or str(args.get("action", "")) != proposal.action:
				return _result(false, "刚才的念头已经有了变化，看看现在想做什么吧。")
			if not g.plan.is_empty() or not data.trip.is_empty() or guest_here(g, now):
				return _result(false, "等眼前的事做完，再说这个小念头吧。")
			if kind == "garden_wish_later":
				g.wishes.later_after = int(g.next_id) - 1
				return _result(true, "好呀，今天先不去。有了新的经历，再和你说。")
			var mode = str(args.get("mode", ""))
			if mode not in ["together", "delegated"]:
				return _result(false, "可以陪我去，也可以只同意我这一次自己去。")
			_begin(g, proposal, mode, now)
			return _result(true, plan_text(g.plan))
		"garden_display":
			var item = str(args.get("item", ""))
			if item not in ["leaf", "stone"] or not g.wishes[item]:
				return _result(false, "这件小收藏还没有带回来。")
			if not args.get("visible") is bool:
				return _result(false, "先选摆出来，还是收好吧。")
			g.wishes["show_" + item] = args.visible
			return _result(true, "摆在窗边啦。" if args.visible else "已经收好了，那段经历还在手记里。")
		"garden_guest_invite":
			if g.shared.is_empty():
				return _result(false, "先和灵伴一起看看花园，再邀请邻居吧。")
			if not g.plan.is_empty() or not data.trip.is_empty() or guest_here(g, now):
				return _result(false, "等眼前这件事做完，再邀请小灰。")
			if now < float(g.guest.next_at):
				return _result(false, "小灰刚回去，稍等一小会儿再邀请吧。")
			var choice = guest_choice(g)
			choice.action = "meet"
			choice.reason = "你邀请小灰来花园。" + str(choice.reason)
			_begin(g, choice, "together", now)
			return _result(true, "小灰正从小路走来。")
		"garden_guest_make", "garden_guest_goodbye":
			if not g.guest.waiting or not g.plan.is_empty() or not data.trip.is_empty():
				return _result(false, "等小灰来到花园、停下来后，再一起决定吧。")
			var choice = guest_choice(g)
			if kind == "garden_guest_goodbye":
				choice = {"action": "goodbye", "plot": choice.plot, "basis": "invitation", "reason": "你想今天先到这里。我们和小灰说好下次再见。"}
			else:
				var action = str(args.get("action", ""))
				if action not in ["leafnote", "stoneart"]:
					return _result(false, "先选一件想一起做的小事吧。")
				if action != choice.action:
					choice = {"action": action, "plot": "wild" if action == "leafnote" else "tidy", "basis": "invitation",
						"reason": "你邀请我们捡一片落叶做叶签，不摘花。" if action == "leafnote" else "你邀请我们在路边摆石子画，留出落脚处。"}
			g.guest.waiting = false
			_begin(g, choice, "together", now)
			return _result(true, plan_text(g.plan))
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
		"garden_tend":
			if not g.plan.is_empty() or not data.trip.is_empty() or int(g.wild) not in [0,1,3]:
				return _result(false,"先看看花园现在需要什么吧。")
			var step = ["seed","sprout","","bloom"][int(g.wild)]
			_begin(g,{"action":step,"plot":"wild","reason":"你陪我照看野花角。","basis":"invitation"},"together",now)
			return _result(true,plan_text(g.plan))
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
	return (not g.plan.is_empty() and now >= float(g.plan.due)) or (g.plan.is_empty() and not guest_here(g, now) and g.allowed and now >= float(g.next_at))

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
		elif g.allowed and not guest_here(g, now) and now >= float(g.next_at):
			var started = maxf(float(g.next_at), now - MAX_AWAY) if catch_up else now
			started = maxf(started, float(g.guest.leave_at))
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
	var before = _snapshot(g)
	match record.action:
		"seed": g.wild = 1
		"sprout": g.wild = 2
		"tidy": g.tidy = true
		"water": g.wild = 3
		"bloom": g.wild = 4
		"press":
			g.wild = 1
			g.round = int(g.round) + 1
		"meet":
			g.guest.visits = int(g.guest.visits) + 1
			g.guest.waiting = true
		"leafnote", "stoneart":
			g.guest[record.action] = true
		"collectleaf", "collectstone":
			g.wishes[COLLECT[record.action]] = true
	if record.action in ["leafnote", "stoneart", "goodbye"]:
		g.guest.leave_at = float(record.due) + ACTION_TIME
		g.guest.next_at = float(g.guest.leave_at) + INTERVAL
		if g.allowed:
			g.next_at = maxf(float(g.next_at), float(g.guest.leave_at) + INTERVAL)
	if record.action in GUEST_ACTIONS:
		g.guest.plot = record.plot
	var changed = before != _snapshot(g)
	if not changed and record.mode == "self":
		return
	record.id = int(g.next_id)
	record.before = before
	record.after = _snapshot(g)
	record.offline = catch_up
	g.next_id = int(g.next_id) + 1
	g.records.append(record)
	_remember_object(g, record)
	if g.records.size() > MAX_RECORDS:
		g.records.pop_front()
	if record.mode == "together" and g.shared.is_empty():
		g.shared = {"id": record.id, "plot": record.plot, "time": record.due}
	if changed:
		data.visits = mini(int(data.visits) + 1, 9999)

static func _snapshot(g: Dictionary) -> Dictionary:
	return {"wild": g.wild, "tidy": g.tidy, "round": g.round, "leafnote": g.guest.leafnote, "stoneart": g.guest.stoneart,
		"leaf": g.wishes.leaf, "stone": g.wishes.stone}

static func mode_text(record: Dictionary) -> String:
	if record.action in COLLECT:
		return "陪灵伴实现小念头" if record.mode == "together" else "只同意这一次自己去"
	if record.mode == "together" and record.action != "observe":
		return "共同参与"
	return MODE[record.mode]

static func plan_text(plan: Dictionary) -> String:
	if plan.action in COLLECT:
		return "%s · 去%s%s。" % [mode_text(plan), PLOT[plan.plot], ACTION[plan.action]]
	if plan.action in GUEST_ACTIONS:
		return "%s · %s。" % [ACTION[plan.action], PLOT[plan.plot]]
	return "%s · 正去%s%s。" % [MODE[plan.mode], PLOT[plan.plot], ACTION[plan.action]]

static func result_text(record: Dictionary) -> String:
	match record.action:
		"collectleaf": return ("我们" if record.mode == "together" else "我") + "在野花角找了一片落叶，带回小屋窗边。"
		"collectstone": return ("我们" if record.mode == "together" else "我") + "在小径旁挑了一颗小石，带回小屋窗边。"
		"meet": return "小灰来到花园，在%s旁和我们打了招呼。" % PLOT[record.plot]
		"leafnote": return "我们和小灰用落叶做了一枚叶签，挂在野花角旁。" if not record.before.get("leafnote", false) else "我们和小灰又看了一遍野花角的叶签。"
		"stoneart": return "我们和小灰在小径旁摆出了一幅石子画。" if not record.before.get("stoneart", false) else "我们和小灰又看了一遍小径旁的石子画。"
		"goodbye": return "我们和小灰说了下次见，今天先各自回家。"
		"seed": return "野花角多了一枚种牌。"
		"sprout": return "种牌旁冒出了几片新叶。"
		"tidy": return "散落的石块排回了路边。"
		"water": return "我们一起给三株新芽浇了水，叶片舒展开来。"
		"bloom": return "浇过水的那片新芽，开出了这一茬的小花。"
		"press": return "小屋里多了一页花笺，种牌旁又留出了一角。"
	return "在%s一起看了一会儿。" % PLOT[record.plot] if record.mode == "together" else "在%s停下来观察了一会儿。" % PLOT[record.plot]

static func valid(g: Variant, schema: int = 6) -> bool:
	if not g is Dictionary or not _plots_valid(g):
		return false
	if schema == 2 and g.wild > 2:
		return false
	if schema >= 3 and (not _number(g.get("round")) or floorf(float(g.round)) != float(g.round)):
		return false
	if schema >= 4:
		if not g.get("guest") is Dictionary:
			return false
		for key in ["visits", "next_at", "leave_at"]:
			if not _number(g.guest.get(key)):
				return false
		if floorf(float(g.guest.visits)) != float(g.guest.visits):
			return false
		for key in ["leafnote", "stoneart", "waiting"]:
			if not g.guest.get(key) is bool:
				return false
		if not PLOT.has(g.guest.get("plot")) or (g.guest.waiting and (not g.get("plan") is Dictionary or not g.plan.is_empty())):
			return false
	if schema >= 5:
		if not g.get("wishes") is Dictionary:
			return false
		for key in ["leaf", "stone", "show_leaf", "show_stone"]:
			if not g.wishes.get(key) is bool:
				return false
		for key in ["later_after"]:
			if not _number(g.wishes.get(key)) or float(g.wishes[key]) != floorf(float(g.wishes[key])):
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
		if not _record_valid(record):
			return false
	if schema >= 6:
		if not g.get("album") is Dictionary or not g.album.get("objects") is Dictionary or not g.album.get("favorites") is Array:
			return false
		if g.album.favorites.size() > MAX_FAVORITES:
			return false
		for key in g.album.objects:
			var record = g.album.objects[key]
			if not OBJECT_NAMES.has(key) or not _record_valid(record) or OBJECT_ACTION.get(record.action, "") != key:
				return false
		var seen_ids = {}
		for record in g.album.favorites:
			if not _record_valid(record) or not OBJECT_ACTION.has(record.action) or seen_ids.has(int(record.id)):
				return false
			seen_ids[int(record.id)] = true
	return true

static func _record_valid(record: Variant) -> bool:
	return record is Dictionary and _action_valid(record) and _number(record.get("id")) and record.id >= 1 and floorf(float(record.id)) == float(record.id) and record.get("offline") is bool and _plots_valid(record.get("before")) and _plots_valid(record.get("after"))

static func _plots_valid(g: Variant) -> bool:
	if not g is Dictionary:
		return false
	for key in ["leaf", "stone", "leafnote", "stoneart"]:
		if g.has(key) and not g[key] is bool:
			return false
	return g is Dictionary and _number(g.get("wild")) and g.wild <= 4 and floorf(g.wild) == g.wild and g.get("tidy") is bool and (not g.has("round") or (_number(g.round) and floorf(float(g.round)) == float(g.round)))

static func _action_valid(record: Dictionary) -> bool:
	return PLOT.has(record.get("plot")) and ACTION.has(record.get("action")) and MODE.has(record.get("mode")) and record.get("reason") is String and record.reason.length() <= 160 and record.get("basis") in ["intention", "experience", "environment", "invitation"] and _number(record.get("start")) and _number(record.get("due")) and record.start <= record.due

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0
