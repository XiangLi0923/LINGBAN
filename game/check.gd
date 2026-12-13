extends SceneTree

const State = preload("res://state.gd")
const Garden = preload("res://garden.gd")
var checks = 0
var failures = 0

func require(condition: bool, description: String) -> void:
	if not condition:
		push_error("FAIL " + description)
		failures += 1
		return
	checks += 1
	print("PASS " + description)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var state = State.new()
	require(not state.act("create", {"name": "  "}).ok, "empty name is rejected")
	require(state.act("create", {"name": "测试小蓝", "color": "#91cbdc"}).ok, "create companion")
	var suggestion = state.local_reply("我喜欢自然，想听详细一点")
	require(suggestion.candidates.size() == 2 and state.data.nature == 0, "chat suggestions require confirmation")
	require(state.local_reply("我不喜欢花").candidates.is_empty(), "negative preference is not learned as positive")
	state.act("remember", {"key": "nature", "text": "喜欢自然"})
	state.act("remember", {"key": "nature", "text": "喜欢自然"})
	require(state.data.memories.size() == 1 and state.data.nature == 3, "repeated preference is idempotent")
	state.act("game")
	require(not state.can_evolve(), "evolution waits for an outing")
	state.act("depart", {"route": "auto"}, 1000)
	require(state.data.trip.route == "garden", "confirmed nature changes autonomous route")
	require(state.reconcile(999) == 0 and state.reconcile(1029) == 0, "clock rollback and short absence produce no event")
	require(state.reconcile(1030) == 1, "elapsed time produces a recorded event")
	require(state.reconcile(2000) == 0 and state.data.visits == 1, "reconciliation does not duplicate outcomes")
	var fact = state.data.events.back().fact
	var short_text = state.describe(state.data.events.back())
	state.act("remember", {"key": "detail", "text": "详细讲述"})
	require(state.describe(state.data.events.back()).length() > short_text.length() and fact in state.describe(state.data.events.back()), "style changes wording while preserving facts")
	require(state.can_evolve() and state.data.form == "base", "evolution preview does not apply automatically")
	state.act("evolve")
	state.act("restore")
	require(state.data.form == "base" and state.data.visits == 1, "appearance restore preserves history")
	state.act("forget", {"key": "nature"})
	require(state.data.nature == 0 and state.data.events.size() == 1, "forgetting stops preference without rewriting events")
	state.act("depart", {"route": "workshop"}, 2000)
	state.act("advance")
	require(state.data.events.back().item == "齿轮小物", "workshop produces a distinct outcome")
	state.act("depart", {"route": "square"}, 3000)
	require(state.reconcile(3000 + 9999999) == 3, "long absence is capped at three events")
	require(state.data.events.back().route == "square", "third event uses recorded past experience")
	var folder = ProjectSettings.globalize_path("res://qa/state-%s" % str(Time.get_unix_time_from_system()).replace(".", "-"))
	require(state.save_to(folder), "save first snapshot")
	state.act("pet")
	require(state.save_to(folder), "save second snapshot")
	var restored = State.new()
	var normalized_expected = JSON.parse_string(JSON.stringify(state.data))
	require(restored.load_from(folder) and JSON.parse_string(JSON.stringify(restored.data)) == normalized_expected, "reload preserves the complete state")
	var damaged_path = folder.path_join("companion-%d.json" % (state.sequence % 2))
	var damaged = FileAccess.open(damaged_path, FileAccess.WRITE)
	damaged.store_string("interrupted write")
	damaged.close()
	var recovered = State.new()
	require(recovered.load_from(folder) and not recovered.load_notice.is_empty(), "interrupted latest write falls back to valid snapshot")
	_check_garden_rules()
	_check_import_and_recovery()
	_check_garden_life()
	_check_v02_import()
	_check_guest_rules()
	_check_v03_import()
	_check_wish_rules()
	_check_v04_import()
	_check_album_rules()
	_check_v05_import()
	await _check_windows()
	await _check_wild_view()
	await _check_guest_ui()
	await _check_wish_ui()
	await _check_album_ui()
	if "--live-clock" in OS.get_cmdline_user_args():
		await _check_real_timer()
	print("CHECK RESULT passed=", checks, " failed=", failures)
	quit(0 if failures == 0 else 1)

func _check_garden_rules() -> void:
	var seed = State.new()
	seed.act("create", {"name": "同一个初始灵伴"})
	var wild = seed.local_reply("我喜欢让野花自然长")
	var tidy = seed.local_reply("我想把石阶理整齐")
	require(wild.candidates.size() == 1 and wild.candidates[0].key == "wild" and
		tidy.candidates.size() == 1 and tidy.candidates[0].key == "tidy" and seed.data.garden.intent.is_empty(),
		"two garden phrases yield different uncommitted candidates")
	require(seed.local_reply("别把石阶理整齐").candidates.is_empty() and
		seed.local_reply("野花自己长，小径也理整齐").candidates.is_empty(), "negation and mixed intent stay unconfirmed")
	require(not seed.act("garden_allow", {"enabled": true}, 100).ok, "automatic visits unlock after a shared moment")
	seed.act("garden_observe", {"plot": "wild"}, 100)
	require(Garden.advance(seed.data, 104) and seed.data.garden.records.back().mode == "together" and
		int(seed.data.garden.wild) == 0, "direct invitation leaves a shared memory without changing the plot")
	var twin = State.new()
	twin.data = seed.data.duplicate(true)
	seed.act("garden_intent", {"key": "wild"}, 105)
	twin.act("garden_intent", {"key": "tidy"}, 105)
	require(seed.data.garden.intent.related == seed.data.garden.shared.id, "confirmed intent points to a shared moment")
	require(not Garden.advance(seed.data, 1100, true), "without ongoing permission a companion does not self-start")
	for state in [seed, twin]:
		state.act("garden_allow", {"enabled": true}, 110)
		require(not Garden.advance(state.data, 109) and not Garden.advance(state.data, 154.9), "clock rollback and an incomplete slot do not start an action")
		require(Garden.advance(state.data, 155) and state.data.garden.plan.mode == "self" and
			state.data.garden.plan.basis == "intention" and state.data.garden.plan.action in ["seed", "tidy"],
			"online self-start uses the confirmed preference")
		require(not Garden.advance(state.data, 158) and Garden.advance(state.data, 159), "plot mutation waits until action completion")
	require(seed.data.garden.wild == 1 and not seed.data.garden.tidy and twin.data.garden.wild == 0 and twin.data.garden.tidy,
		"identical scene and shared history diverge when only the confirmed memory changes")
	require(twin.data.garden.records.back().after.tidy and not twin.data.garden.records.back().before.tidy,
		"journal reports the actual before and after")
	seed.act("garden_forget", {}, 161)
	require(seed.data.garden.intent.is_empty() and seed.data.garden.wild == 1 and seed.data.garden.records.size() == 2,
		"forgetting preserves the existing trace")
	seed.act("garden_delegate", {}, 162)
	require(seed.data.garden.plan.mode == "delegated" and seed.data.garden.plan.basis == "experience" and
		seed.data.garden.plan.action == "sprout", "delegation uses the recent action once preference is removed")
	Garden.advance(seed.data, 166)
	require(seed.data.garden.wild == 2 and Garden.choose(seed.data.garden).plot == "tidy",
		"growth leaves new shoots and a finished task yields to another plot")
	twin.act("garden_allow", {"enabled": false}, 160)
	require(not Garden.advance(twin.data, 220), "pausing permission stops new automatic activities")
	var long_away = State.new()
	long_away.data = seed.data.duplicate(true)
	long_away.data.garden.wild = 0
	var before_count = int(long_away.data.garden.next_id)
	require(Garden.advance(long_away.data, 10000000, true) and int(long_away.data.garden.next_id) - before_count == 3 and
		long_away.data.garden.wild == 2 and long_away.data.garden.tidy, "long absence applies three chronological actions at most")
	require(not Garden.advance(long_away.data, 10000000, true), "reopening the same timestamp does not catch up twice")
	var path = _fixture("garden")
	require(long_away.save_to(path), "garden plot and action record save together")
	var restart = State.new()
	require(restart.load_from(path) and restart.data.garden.wild == 2 and restart.data.garden.tidy and
		restart.data.garden.records.back().after.tidy, "reopen restores plants, stones and their ledger")

func _fixture(tag: String) -> String:
	return ProjectSettings.globalize_path("res://qa/%s-%d-%d" % [tag, OS.get_process_id(), Time.get_ticks_usec()])

func _check_garden_life() -> void:
	var state = State.new()
	state.act("create", {"name": "花园循环"})
	require(not state.act("garden_water", {}, 10).ok and not state.act("garden_press", {}, 10).ok,
		"watering and keepsakes wait for the corresponding plant stage")
	state.act("garden_observe", {"plot": "wild"}, 10)
	Garden.advance(state.data, 14)
	state.data.garden.wild = 2
	state.data.garden.tidy = true
	var early = JSON.stringify(state.data)
	require(Garden.result_text(state.data.garden.records.back()) in state.local_reply("刚才发生了什么").reply and state.data.garden.records.back().reason in
		state.local_reply("为什么这么做").reply and early == JSON.stringify(state.data), "questions recall recorded facts and reasons without rewriting memory")
	state.act("garden_water", {}, 20)
	require(state.data.garden.wild == 2 and not state.act("garden_water", {}, 21).ok,
		"watering reserves one joint activity and waits for completion")
	Garden.advance(state.data, 24)
	require(state.data.garden.wild == 3 and state.data.garden.records.back().mode == "together" and
		state.data.garden.records.back().before.wild == 2, "watering preserves the actual shared before and after")
	state.act("garden_allow", {"enabled": true}, 25)
	Garden.advance(state.data, 70)
	require(state.data.garden.plan.action == "bloom" and state.data.garden.plan.mode == "self", "a watered plot gives the companion a reason to revisit")
	Garden.advance(state.data, 74)
	require(state.data.garden.wild == 4 and "浇过水" in state.local_reply("后来呢").reply and
		state.data.garden.records.back().reason in state.local_reply("为什么").reply, "the actual bloom becomes the subject of recall")
	require(Garden.choose(state.data.garden).action == "observe" and state.data.garden.round == 0,
		"autonomous actions leave the shared keepsake choice to the player")
	state.act("garden_press", {}, 75)
	Garden.advance(state.data, 79)
	require(state.data.garden.round == 1 and state.data.garden.wild == 1 and state.data.garden.tidy,
		"one flower is kept while the plot can begin a new cycle")
	require(not Garden.advance(state.data, 79) and not state.act("garden_press", {}, 80).ok and
		state.data.garden.round == 1, "repeated completion cannot duplicate the keepsake")
	var path = _fixture("lifecycle")
	state.save_to(path)
	var restored = State.new()
	require(restored.load_from(path) and restored.data.garden.round == 1 and restored.data.garden.wild == 1,
		"the new cycle and cottage keepsake survive reopening")

func _check_v02_import() -> void:
	var previous = State.new()
	previous.act("create", {"name": "第二版的伙伴", "color": "#b9aacb"})
	previous.act("garden_observe", {"plot": "tidy"}, 30)
	Garden.advance(previous.data, 34)
	previous.act("garden_intent", {"key": "wild"}, 35)
	previous.act("garden_delegate", {}, 36)
	previous.data.version = 2
	previous.data.garden.erase("round")
	previous.data.garden.erase("guest")
	for record in previous.data.garden.records:
		record.before.erase("round")
		record.after.erase("round")
		for key in ["leafnote", "stoneart"]:
			record.before.erase(key)
			record.after.erase(key)
	var path = _fixture("v02")
	previous.save_to(path)
	var source = path.path_join("companion-1.json")
	var hash = FileAccess.get_sha256(source)
	var next = State.new()
	require(next.import_previous(path) and next.data.version == 8 and next.data.garden.round == 0 and
		next.data.name == "第二版的伙伴" and next.data.color == previous.data.color and
		next.data.garden.intent.key == "wild", "a V0.2 companion retains its garden, color and confirmed memory")
	require(Garden.advance(next.data, 40) and next.data.garden.wild == 1 and not Garden.advance(next.data, 40),
		"a V0.2 action in progress completes once after import")
	require(next.save_to(_fixture("v03")) and hash == FileAccess.get_sha256(source), "import does not write into the old version")

func _check_import_and_recovery() -> void:
	var original = State.new()
	original.act("create", {"name": "从旧版来", "color": "#d3ad8a"})
	original.act("remember", {"key": "detail", "text": "详细分享"})
	original.act("depart", {"route": "workshop"}, 8000)
	original.data.form = "leaf"
	original.data.version = 1
	original.data.erase("garden")
	var old = _fixture("legacy")
	require(original.save_to(old), "synthetic V0.1 snapshot prepared")
	var old_file = old.path_join("companion-1.json")
	var old_digest = FileAccess.get_sha256(old_file)
	var imported = State.new()
	require(imported.import_legacy(old) and imported.data.name == "从旧版来" and imported.data.form == "leaf" and
		imported.data.style == "detail" and imported.data.garden.shared.is_empty() and not imported.data.garden.allowed,
		"old name, appearance and style import into an unopened garden")
	require(imported.reconcile(8030) == 1 and imported.data.events.back().mode.begins_with("V0.1 旧行程") and
		imported.reconcile(8100) == 0, "legacy journey finishes once and is marked as legacy")
	require(imported.save_to(_fixture("imported")) and old_digest == FileAccess.get_sha256(old_file), "new progress writes to a separate directory")
	var broken = _fixture("recovery")
	DirAccess.make_dir_recursive_absolute(broken)
	for i in range(2):
		var file = FileAccess.open(broken.path_join("companion-%d.json" % i), FileAccess.WRITE)
		file.store_string("corrupt-original-%d" % i)
		file.close()
	var replacement = State.new()
	require(not replacement.load_from(broken) and replacement.storage_prefix.begins_with("recovery-"), "two damaged files create an independent recovery prefix")
	replacement.act("create", {"name": "继续生活"})
	require(replacement.save_to(broken), "recovery progress can be written")
	var reopened = State.new()
	require(reopened.load_from(broken) and reopened.data.name == "继续生活" and
		reopened.storage_prefix == replacement.storage_prefix and FileAccess.get_file_as_string(broken.path_join("companion-0.json")) == "corrupt-original-0",
		"reopening resumes recovery while preserving damaged originals")

func _check_windows() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.manual_time = 5000
	root.add_child(scene)
	await process_frame
	require(scene.world.art.has_all(["home", "garden", "square"]), "home, garden, and plaza illustrations load in the normal game")
	scene.ui.name_input.text = "小满"
	scene.ui.create.pressed.emit()
	require(scene.game.data.created, "normal create button works")
	scene.ui.pet.pressed.emit()
	scene.ui.feed.pressed.emit()
	scene.ui.chat.text = "我喜欢自然，也想听详细一点"
	scene.ui.send.pressed.emit()
	require(scene.game.data.nature == 0 and scene.ui.candidates.get_child_count() == 3, "normal chat shows candidates and a skip action")
	scene.ui.candidates.get_child(0).pressed.emit()
	scene.ui.candidates.get_child(0).pressed.emit()
	scene.ui.game.pressed.emit()
	scene.mini_value = 0.5
	var key = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	scene.mini.window_input.emit(key)
	require(scene.mini_attempts == 1, "mini-game window receives the keyboard alternative")
	for i in range(4):
		scene.mini_value = 0.5
		scene.ui.hit.pressed.emit()
	require(scene.game.data.games == 1, "normal mini-game completes through button signals")
	scene.ui.open_garden.pressed.emit()
	scene.ui.spot_wild.pressed.emit()
	scene.ui.observe.pressed.emit()
	require(scene.game.data.garden.plan.mode == "together", "normal garden buttons start an observation")
	scene.manual_time = 5004
	scene._advance(5004)
	require(scene.ui.allow.visible, "normal shared observation unlocks the consent button")
	scene.ui.chat.text = "我想把石阶理整齐"
	scene.ui.send.pressed.emit()
	scene.ui.candidates.get_child(scene.ui.candidates.get_child_count() - 1).pressed.emit()
	require(scene.game.data.garden.intent.is_empty(), "skipping a candidate leaves no durable intent")
	scene.ui.chat.text = "我想把石阶理整齐"
	scene.ui.send.pressed.emit()
	scene.ui.candidates.get_child(0).pressed.emit()
	scene.ui.allow.pressed.emit()
	scene.manual_time = 5049
	require(scene._advance(5049) and scene.game.data.garden.plan.mode == "self", "normal consent triggers a timed autonomous visit")
	if DisplayServer.get_name() != "headless":
		scene.manual_time = 5051
		scene._refresh()
		await _capture("桌面-灵伴正在照料.png")
		require(scene.world.drew_actor and scene.world.actor_foot.x < scene.world.size.x * 0.46, "pet renders near its selected action")
	scene.manual_time = 5053
	var good_folder: String = scene.save_folder
	var not_dir = good_folder.path_join("companion-%d.json" % (scene.game.sequence % 2))
	scene.save_folder = not_dir
	require(not scene._advance(5053) and not scene.game.data.garden.tidy and not scene.game.data.garden.plan.is_empty(),
		"write failure rolls back the plot and keeps the pending action retryable")
	scene.save_folder = good_folder
	require(scene._advance(5053) and scene.game.data.garden.tidy and scene.game.can_evolve(),
		"normal retry persists ordered stones and unlocks growth once")
	scene.ui.back_home.pressed.emit()
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-小屋.png")
	scene.ui.growth.pressed.emit()
	scene.ui.evolve.pressed.emit()
	require(scene.game.data.form == "base", "opening normal preview leaves durable appearance unchanged")
	scene.ui.confirmation.confirmed.emit()
	scene.ui.confirmation.hide()
	require(scene.game.data.form == "star", "normal confirmation applies growth shaped by the new intent")
	scene.ui.tab_garden.pressed.emit()
	require(scene.game.data.garden.tidy, "returning through normal navigation preserves ordered stones")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-小径变化.png")
		require(scene.world.drawn_plots.tidy, "garden renders the persisted stones")
		for width in [390, 360]:
			root.size = Vector2i(width, 844)
			await process_frame
			await process_frame
			await _capture("窄屏-%d.png" % width)
			require(root.size.x == width and scene.ui.spread.vertical and _fits_width(scene, width),
				"portrait layout and primary controls fit width %d" % width)
		var position = scene.ui.spot_tidy.get_global_rect().get_center()
		for pressed in [true, false]:
			var touch = InputEventScreenTouch.new()
			touch.position = position
			touch.pressed = pressed
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
			await process_frame
		require(scene.selected == "tidy", "touch emulation can select a garden location in the narrow window")
		scene.ui.chat.grab_focus()
		require(scene.ui.chat.has_focus(), "narrow input can take keyboard focus")
		scene.ui.chat.release_focus()
		scene.ui.back_home.pressed.emit()
		scene.ui.game.pressed.emit()
		await _capture("窄屏-追光球.png")
		require(scene.mini.visible and scene.mini.size.x <= root.size.x and scene.mini.size.y <= 340 and
			scene.mini.get_ok_button().is_visible_in_tree(), "mini-game dialog fits the narrow window and exposes its close button")
		scene.mini.hide()
		scene.mini.queue_free()
		scene._cancel_game()
		root.size = Vector2i(1280, 800)
	scene.ui.tab_journal.pressed.emit()
	require(scene.ui.journal.get_child_count() >= 7, "normal journal displays the actual action and reasons")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-手记.png")
	var reopened = State.new()
	require(reopened.load_from(good_folder) and reopened.data.garden.tidy and reopened.data.form == "star",
		"normal UI progress survives reopening")
	scene.queue_free()
	await process_frame

func _check_wild_view() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.manual_time = 6000
	root.add_child(scene)
	await process_frame
	scene.ui.name_input.text = "小满"
	scene.ui.create.pressed.emit()
	scene.ui.open_garden.pressed.emit()
	scene.ui.observe.pressed.emit()
	scene.manual_time = 6004
	scene._advance(6004)
	scene.ui.chat.text = "我喜欢让野花自己长"
	scene.ui.send.pressed.emit()
	scene.ui.candidates.get_child(0).pressed.emit()
	scene.ui.delegate.pressed.emit()
	scene.manual_time = 6008
	require(scene._advance(6008) and scene.game.data.garden.wild == 1 and not scene.game.data.garden.tidy,
		"normal wildflower route plants a marker and leaves stones scattered")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-野花留种.png")
		require(scene.world.drawn_plots.wild == 1 and not scene.world.drawn_plots.tidy, "paper scene renders the wildflower route")
	scene.ui.delegate.pressed.emit()
	scene.manual_time = 6012
	require(scene._advance(6012) and scene.game.data.garden.wild == 2, "continuing in the same garden grows visible shoots")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-野花新芽.png")
		require(scene.world.drawn_plots.wild == 2, "paper scene restores the mature flower plot")
	await _check_watering_ui(scene)
	scene.queue_free()
	await process_frame

func _check_watering_ui(scene: Node) -> void:
	scene.ui.water.pressed.emit()
	require(scene.watering_active and scene.game.data.garden.wild == 2, "normal watering opens an activity before committing a plot change")
	scene.watering.select_plant(1)
	scene.watering.hold(true)
	scene.watering._process(0.4)
	scene.water_dialog.canceled.emit()
	await process_frame
	require(not scene.watering_active and scene.game.data.garden.plan.is_empty() and scene.game.data.garden.wild == 2,
		"leaving a partially completed watering session has no durable effect")
	scene.ui.water.pressed.emit()
	scene.watering.set_process(false)
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(360, 844)
		await process_frame
		await _capture("窄屏-共同浇水.png")
		require(scene.water_dialog.size.x <= 360 and scene.water_dialog.size.y <= 500, "the watering activity fits a 360 pixel window")
		var point = Vector2(scene.water_dialog.position) + scene.watering.get_global_rect().position + scene.watering.size * Vector2(0.85, 0.68)
		for pressed in [true, false]:
			var touch = InputEventScreenTouch.new()
			touch.position = point
			touch.pressed = pressed
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
			await process_frame
		require(scene.watering.selected == 2, "touch can select a seedling inside the watering activity")
	var folder: String = scene.save_folder
	var blocked = folder.path_join("companion-%d.json" % (scene.game.sequence % 2))
	scene.save_folder = blocked
	for i in range(3):
		scene.watering.select_plant(i)
		var key = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		scene.water_dialog.window_input.emit(key)
		require(scene.watering.pouring, "the watering window receives its keyboard action")
		scene.watering._process(1.2)
		key.pressed = false
		scene.water_dialog.window_input.emit(key)
	require(scene.watering.finished and scene.watering_active and scene.ui.water_retry.visible and
		scene.game.data.garden.wild == 2 and scene.game.data.garden.plan.is_empty(),
		"failed watering save retains the completed activity for an explicit retry")
	if DisplayServer.get_name() != "headless":
		await _capture("窄屏-浇水保存重试.png")
		var retry_rect: Rect2 = scene.ui.water_retry.get_global_rect()
		require(retry_rect.end.x <= scene.water_dialog.size.x and retry_rect.end.y <= scene.water_dialog.size.y,
			"the retry action remains inside the narrow dialog")
	scene.save_folder = folder
	scene.ui.water_retry.pressed.emit()
	require(not scene.watering_active and scene.game.data.garden.plan.action == "water", "retry commits exactly one completed watering session")
	scene.manual_time = 6016
	scene._advance(6016)
	require(scene.game.data.garden.wild == 3 and not scene.ui.water.visible, "normal watering completion produces a watered plot")
	scene.ui.delegate.pressed.emit()
	scene.manual_time = 6020
	scene._advance(6020)
	require(scene.game.data.garden.wild == 4 and scene.ui.press_flower.visible, "normal revisit opens flowers and offers a shared keepsake")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 800)
		await _capture("桌面-这一茬开花.png")
	scene.ui.back_home.pressed.emit()
	scene.ui.why.pressed.emit()
	require(scene.game.data.garden.records.back().reason in scene.ui.speech.text, "the home follow-up quotes the latest recorded decision")
	scene.ui.tab_garden.pressed.emit()
	scene.ui.press_flower.pressed.emit()
	scene.manual_time = 6024
	scene._advance(6024)
	scene.ui.back_home.pressed.emit()
	require(scene.game.data.garden.round == 1 and scene.game.data.garden.wild == 1, "normal keepsake button leaves a flower page and a new cycle")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-小屋花笺.png")
		require(scene.world.drew_keepsake, "the home scene draws the persisted flower page")
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.round == 1 and restored.data.garden.wild == 1,
		"the complete watering to keepsake UI loop reloads correctly")

func _check_real_timer() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.ui.name_input.text = "时钟实测"
	scene.ui.create.pressed.emit()
	scene.ui.open_garden.pressed.emit()
	scene.ui.observe.pressed.emit()
	await create_timer(4.9).timeout
	require(not scene.game.data.garden.shared.is_empty(), "real-time engine tick completes a visible shared action")
	scene.ui.allow.pressed.emit()
	scene.game.data.garden.next_at = Time.get_unix_time_from_system() + 0.5
	scene.game.save_to(scene.save_folder)
	await create_timer(5.7).timeout
	require(scene.game.data.garden.wild == 1 and scene.game.data.garden.records.back().mode == "self",
		"real-time engine tick starts and completes an autonomous garden action")
	scene.ui.delegate.pressed.emit()
	await create_timer(4.9).timeout
	scene.ui.water.pressed.emit()
	for i in range(3):
		scene.watering.select_plant(i)
		scene.ui.pour.button_down.emit()
		await create_timer(1.2).timeout
		if i < 2:
			scene.ui.pour.button_up.emit()
	require(not scene.watering_active and scene.game.data.garden.plan.action == "water",
		"real-time hold input completes all three seedlings through the normal activity")
	await create_timer(4.9).timeout
	require(scene.game.data.garden.wild == 3 and scene.game.data.garden.records.back().action == "water",
		"real-time activity finishes with one persisted watering memory")
	scene.ui.guest_invite.pressed.emit()
	await create_timer(4.9).timeout
	require(scene.game.data.garden.guest.waiting and scene.ui.guest_choices.visible,
		"real-time arrival waits for an explicit player activity choice")
	scene.ui.guest_leaf.pressed.emit()
	await create_timer(4.9).timeout
	require(scene.game.data.garden.guest.leafnote and not scene.game.data.garden.guest.waiting,
		"real-time joint resident activity persists its own garden object")
	await create_timer(3.5).timeout
	scene._act("garden_allow", {"enabled": false})
	scene.ui.back_home.pressed.emit()
	scene.ui.wish_alone.pressed.emit()
	await create_timer(4.9).timeout
	require(scene.game.data.garden.wishes.leaf and not scene.game.data.garden.allowed and
		scene.game.data.garden.records.back().action == "collectleaf",
		"real-time one-off wish completes and preserves the absence of ongoing permission")
	scene._open_memory("leaf")
	scene.ui.memory_pin.pressed.emit()
	var reopened = State.new()
	require(reopened.load_from(scene.save_folder) and reopened.data.garden.album.favorites.size() == 1 and
		reopened.data.garden.album.favorites[0].action == "collectleaf", "a real-time completed activity can be read and kept through the normal memory UI")
	scene.queue_free()
	await process_frame

func _check_guest_rules() -> void:
	var state = State.new()
	state.act("create", {"name": "来访规则"}, 10)
	require(not state.act("garden_guest_invite", {}, 10).ok, "resident invitation waits until the garden has a shared introduction")
	state.act("garden_observe", {"plot": "wild"}, 10)
	Garden.advance(state.data, 14)
	state.act("garden_allow", {"enabled": true}, 14)
	var wild = state.data.garden.duplicate(true)
	var tidy = wild.duplicate(true)
	wild.intent = {"key": "wild"}
	tidy.intent = {"key": "tidy"}
	require(Garden.guest_choice(wild).action == "leafnote" and Garden.guest_choice(tidy).action == "stoneart",
		"the same resident and scene suggest different activities for different confirmed intentions")
	require(state.act("garden_guest_invite", {}, 20).ok and not state.act("garden_guest_invite", {}, 21).ok and
		not state.act("garden_guest_make", {"action": "leafnote"}, 21).ok, "one invitation reserves arrival and cannot skip the greeting")
	var arriving = _fixture("arrival")
	state.save_to(arriving)
	var reopened = State.new()
	require(reopened.load_from(arriving) and Garden.advance(reopened.data, 100000, true) and
		reopened.data.garden.guest.waiting and reopened.data.garden.guest.visits == 1 and reopened.data.garden.wild == 0,
		"reopening an arrival completes only the greeting and never chooses an activity for the player")
	state = reopened
	require(not Garden.advance(state.data, 200000, true) and state.data.garden.guest.waiting,
		"an unanswered visit blocks autonomous catch-up without punishment or invented activities")
	for kind in ["garden_water", "garden_press", "garden_observe", "garden_delegate", "depart", "pet"]:
		require(not state.act(kind, {"plot": "wild"}, 100001).ok, "the resident visit excludes concurrent action " + kind)
	require(not state.act("garden_guest_make", {"action": "unknown"}, 100001).ok and state.data.garden.guest.waiting,
		"an unsupported joint activity cannot consume a waiting visit")
	state.act("garden_guest_make", {"action": "leafnote"}, 100002)
	Garden.advance(state.data, 100006)
	var g: Dictionary = state.data.garden
	require(g.guest.leafnote and not g.guest.stoneart and g.wild == 0 and not g.tidy and
		g.records.back().action == "leafnote", "a joint leaf bookmark changes its own object and leaves plants and stones intact")
	var records_before = g.records.size()
	require(not state.act("garden_guest_make", {"action": "leafnote"}, 100007).ok and not Garden.advance(state.data, 100007) and
		g.records.size() == records_before, "repeated completion cannot duplicate a visit object or ledger entry")
	require(not state.act("garden_guest_invite", {}, 100011).ok and Garden.guest_choice(g).action == "stoneart",
		"the next invitation has a short pause and its suggestion remembers the completed object")
	var copy = JSON.stringify(state.data)
	require("小灰" in state.local_reply("刚才遇到谁了").reply and "叶签" in state.local_reply("为什么和小灰这样做").reply and
		copy == JSON.stringify(state.data), "resident follow-ups read actual facts and reasons without writing new memories")
	state.act("garden_allow", {"enabled": false}, 100012)
	state.act("garden_guest_invite", {}, 100055)
	Garden.advance(state.data, 100059)
	require("叶签" in Garden.guest_greeting(g) and int(g.guest.visits) == 2, "a returning resident greets using an object that actually exists")
	state.act("garden_guest_make", {"action": "stoneart"}, 100060)
	Garden.advance(state.data, 100064)
	require(g.guest.stoneart and not g.tidy and "路边" in g.records.back().reason,
		"stone art has a distinct persistent effect and never moves the existing path stones")
	state.act("garden_guest_invite", {}, 100113)
	Garden.advance(state.data, 100117)
	state.act("garden_guest_make", {"action": "stoneart"}, 100118)
	Garden.advance(state.data, 100122)
	require("又看了一遍" in Garden.result_text(g.records.back()) and g.guest.stoneart,
		"repeating a completed craft is described as revisiting the existing object")
	state.act("garden_guest_invite", {}, 100171)
	Garden.advance(state.data, 100175)
	state.act("garden_guest_goodbye", {}, 100176)
	Garden.advance(state.data, 100180)
	require(not g.guest.waiting and g.records.back().action == "goodbye" and g.guest.visits == 4,
		"declining an activity records a real goodbye and preserves both completed objects")
	var folder = _fixture("guest-complete")
	state.save_to(folder)
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.guest.stoneart and restored.data.garden.guest.leafnote and
		restored.data.garden.guest.visits == 4, "resident history and separate objects survive reload")
	var broken = g.duplicate(true)
	broken.guest.waiting = "yes"
	require(not Garden.valid(broken), "malformed resident data is rejected at the save boundary")
	broken = g.duplicate(true)
	broken.guest.waiting = true
	broken.erase("plan")
	require(not Garden.valid(broken), "malformed waiting data cannot dereference a missing plan")

func _check_v03_import() -> void:
	var previous = State.new()
	previous.act("create", {"name": "第三版的伙伴", "color": "#ddad8a"}, 10)
	previous.data.garden.wild = 3
	previous.data.garden.round = 2
	previous.act("garden_delegate", {}, 20)
	previous.data.version = 3
	previous.data.garden.erase("guest")
	var folder = _fixture("v03-source")
	previous.save_to(folder)
	var file = folder.path_join("companion-1.json")
	var digest = FileAccess.get_sha256(file)
	var imported = State.new()
	require(imported.import_previous(folder) and imported.data.name == "第三版的伙伴" and imported.data.version == 8 and
		imported.data.garden.round == 2 and imported.data.garden.guest.visits == 0, "V0.3 migration preserves keepsakes and creates an unvisited resident state")
	require(Garden.advance(imported.data, 24) and imported.data.garden.wild == 4 and not Garden.advance(imported.data, 24),
		"an in-flight V0.3 action completes exactly once after migration")
	require(imported.save_to(_fixture("v04-copy")) and FileAccess.get_sha256(file) == digest,
		"V0.3 import writes only the new copy")

func _check_guest_ui() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.manual_time = 8000
	root.add_child(scene)
	await process_frame
	scene.ui.name_input.text = "小满"
	scene.ui.create.pressed.emit()
	scene.ui.open_garden.pressed.emit()
	scene.ui.observe.pressed.emit()
	scene.manual_time = 8004
	scene._advance(8004)
	scene.ui.guest_invite.pressed.emit()
	require(scene.game.data.garden.plan.action == "meet" and not scene.ui.guest_choices.visible,
		"normal invitation starts the resident's visible arrival before choices appear")
	if DisplayServer.get_name() != "headless":
		scene.manual_time = 8006
		scene._refresh()
		await _capture("桌面-小灰走来.png")
		require(scene.world.drew_guest and scene.world.drew_actor, "arrival renders two independent characters")
	scene.manual_time = 8008
	scene._advance(8008)
	require(scene.ui.guest_choices.visible and scene.ui.observe.disabled and scene.ui.game.disabled,
		"resident choice controls are exposed while conflicting activities are disabled")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-小灰的提议.png")
	var folder: String = scene.save_folder
	var blocked = folder.path_join("companion-%d.json" % (scene.game.sequence % 2))
	scene.save_folder = blocked
	scene.ui.guest_leaf.pressed.emit()
	require(scene.game.data.garden.guest.waiting and scene.game.data.garden.plan.is_empty(),
		"a failed resident choice save leaves the visitor waiting for a retry")
	scene.save_folder = folder
	if DisplayServer.get_name() != "headless":
		for width in [390, 360]:
			root.size = Vector2i(width, 844)
			await process_frame
			await _capture("窄屏-%d-小灰来访.png" % width)
			var fit = true
			for item in [scene.ui.guest_leaf, scene.ui.guest_stones, scene.ui.guest_goodbye, scene.ui.guest_text]:
				var rect: Rect2 = item.get_global_rect()
				fit = fit and rect.position.x >= 0 and rect.end.x <= width + 1
			require(fit and scene.world.drew_guest, "resident and all choice controls fit width %d" % width)
		scene.ui.scroll.ensure_control_visible(scene.ui.guest_goodbye)
		await process_frame
		await _capture("窄屏-360-完整来访选择.png")
		var visible_rect: Rect2 = scene.ui.guest_goodbye.get_global_rect()
		require(visible_rect.position.y >= scene.ui.scroll.global_position.y and visible_rect.end.y <= scene.ui.scroll.get_global_rect().end.y,
			"narrow scrolling reaches the explicit goodbye action")
		var click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = scene.world.guest_foot - Vector2(0, scene.world.guest_radius * 0.78)
		scene.world._gui_input(click)
		require("系统居民" in scene.ui.speech.text, "clicking the resident reveals its own greeting")
		scene.ui.scroll.ensure_control_visible(scene.ui.guest_leaf)
		await process_frame
		var position: Vector2 = scene.ui.guest_leaf.get_global_rect().get_center()
		for pressed in [true, false]:
			var touch = InputEventScreenTouch.new()
			touch.position = position
			touch.pressed = pressed
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
			await process_frame
	else:
		scene.ui.guest_leaf.pressed.emit()
	require(scene.game.data.garden.plan.action == "leafnote", "the visible recommended activity starts through the narrow touch input path")
	scene.manual_time = 8012
	scene._advance(8012)
	scene.ui.back_home.pressed.emit()
	scene.ui.recall.pressed.emit()
	require("小灰" in scene.ui.speech.text and "叶签" in scene.ui.speech.text, "returning home shares the actual resident activity")
	scene.manual_time = 8061
	scene.ui.tab_garden.pressed.emit()
	scene.ui.guest_invite.pressed.emit()
	scene.manual_time = 8065
	scene._advance(8065)
	require("叶签" in scene.ui.guest_text.text and "小灰提议" in scene.ui.guest_stones.text, "the next normal visit acknowledges its previous craft and suggests the other")
	scene.ui.guest_stones.pressed.emit()
	scene.manual_time = 8069
	scene._advance(8069)
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 800)
		await _capture("桌面-小灰留下的物件.png")
		require(scene.world.drew_guest_objects.leafnote and scene.world.drew_guest_objects.stoneart,
			"the normal garden renders both persisted resident objects")
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.guest.leafnote and restored.data.garden.guest.stoneart,
		"the complete normal resident loop survives reopening")
	scene.manual_time = 8118
	scene._refresh()
	scene.ui.guest_invite.pressed.emit()
	scene.manual_time = 8122
	scene._advance(8122)
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(360, 844)
		await process_frame
		await _capture("窄屏-360-再次来访.png")
		var rect: Rect2 = scene.ui.guest_leaf.get_global_rect()
		require(rect.end.x <= 360 and scene.ui.guest_stones.get_global_rect().end.x <= 360,
			"revisiting labels and recommendation fit even when both objects already exist")
	scene.ui.guest_goodbye.pressed.emit()
	scene.manual_time = 8126
	scene._advance(8126)
	scene.manual_time = 8131
	scene._refresh_guest()
	require(not scene.game.data.garden.guest.waiting and not scene.ui.observe.disabled and scene.ui.guest_invite.disabled,
		"normal goodbye restores garden controls while the short re-invitation pause remains")
	scene.queue_free()
	await process_frame
	root.size = Vector2i(1280, 800)

func _wish_seed() -> RefCounted:
	var state = State.new()
	state.act("create", {"name": "小满"}, 10)
	state.act("garden_observe", {"plot": "wild"}, 10)
	Garden.advance(state.data, 14)
	state.act("garden_delegate", {}, 20)
	Garden.advance(state.data, 24)
	return state

func _wish_args(state: RefCounted, mode: String = "together") -> Dictionary:
	var proposal = Garden.wish(state.data)
	return {"source": proposal.get("source", -1), "action": proposal.get("action", ""), "mode": mode}

func _check_wish_rules() -> void:
	var empty = State.new()
	empty.act("create", {"name": "尚无经历"}, 1)
	empty.act("remember", {"key": "nature", "text": "自然观察"}, 1)
	require(Garden.wish(empty.data).is_empty(), "confirmed interest alone cannot invent a wish or supporting experiences")
	for t in [10, 20]:
		empty.act("garden_observe", {"plot": "wild"}, t)
		Garden.advance(empty.data, t + 4)
	require(Garden.wish(empty.data).is_empty(), "repeating the same observation is not two different supporting experiences")
	var state = _wish_seed()
	var before = JSON.stringify(state.data)
	var proposal = Garden.wish(state.data)
	require(proposal.action == "collectleaf" and proposal.evidence.size() == 2 and before == JSON.stringify(state.data),
		"different real experiences produce a read-only proposal with concrete supporting records")
	Garden.advance(state.data, 100000, true)
	require(state.data.garden.plan.is_empty() and not state.data.garden.wishes.leaf,
		"an unaccepted wish cannot start online or during offline catch-up")
	state.act("garden_observe", {"plot": "tidy"}, 30)
	Garden.advance(state.data, 34)
	state.act("garden_delegate", {}, 35)
	Garden.advance(state.data, 39)
	require(Garden.wish(state.data).action == "collectstone", "the most recent eligible experiences can suggest the path collection")
	state.act("remember", {"key": "nature", "text": "自然观察"}, 40)
	require(Garden.wish(state.data).action == "collectleaf", "confirmed interest orders only the candidates supported by actual experiences")
	state.act("garden_intent", {"key": "tidy"}, 40)
	require(Garden.wish(state.data).action == "collectstone", "the current confirmed garden intention takes precedence among eligible wishes")
	var args = _wish_args(state)
	state.act("garden_wish_later", args, 40)
	require(Garden.wish(state.data).is_empty() and not state.data.garden.allowed and state.data.garden.plan.is_empty(),
		"later suppresses all current proposals without granting permission or erasing history")
	var folder = _fixture("postponed-wish")
	state.save_to(folder)
	var resumed = State.new()
	require(resumed.load_from(folder) and Garden.wish(resumed.data).is_empty(), "postponing persists across reopening")
	state.act("garden_observe", {"plot": "tidy"}, 50)
	Garden.advance(state.data, 54)
	require(not Garden.wish(state.data).is_empty() and state.data.garden.records.size() == 5,
		"a later actual experience can make room for a new proposal while preserving past records")
	require(not state.act("garden_wish", args, 55).ok and state.data.garden.plan.is_empty(), "an outdated proposal cannot start a changed plan")
	args = _wish_args(state, "self")
	require(not state.act("garden_wish", args, 55).ok, "wish acceptance cannot silently grant standing autonomous permission")
	args.mode = "delegated"
	require(state.act("garden_wish", args, 55).ok and not state.data.garden.allowed and not state.act("garden_wish", args, 56).ok,
		"a one-off acceptance starts one action without changing the ongoing permission")
	var running = _fixture("wish-running")
	state.save_to(running)
	resumed = State.new()
	require(resumed.load_from(running) and Garden.advance(resumed.data, 59, true) and
		resumed.data.garden.wishes.stone and not resumed.data.garden.wishes.leaf and not resumed.data.garden.allowed,
		"an accepted wish resumes once offline and preserves its one-off authorization")
	require(not Garden.advance(resumed.data, 1000, true) and not resumed.act("garden_wish", args, 1001).ok,
		"reopening again cannot duplicate an already completed collection")
	before = JSON.stringify(resumed.data.garden.records)
	resumed.act("garden_display", {"item": "stone", "visible": false}, 1002)
	require(not resumed.data.garden.wishes.show_stone and resumed.data.garden.wishes.stone and
		before == JSON.stringify(resumed.data.garden.records), "putting away a collection preserves ownership and its actual history")
	require(not resumed.act("garden_display", {"item": "leaf", "visible": true}, 1002).ok,
		"display controls cannot materialize an uncollected object")
	resumed.act("garden_display", {"item": "stone", "visible": true}, 1003)
	resumed.save_to(_fixture("wish-display"))
	require(resumed.data.garden.wishes.show_stone and "我在小径" in resumed.local_reply("刚才发生了什么").reply,
		"a solo result uses the actual solo perspective rather than claiming a shared outing")
	var broken = resumed.data.garden.duplicate(true)
	broken.wishes.show_stone = "yes"
	require(not Garden.valid(broken), "malformed wish visibility is rejected at the save boundary")

func _check_v04_import() -> void:
	var previous = _wish_seed()
	previous.act("garden_guest_invite", {}, 30)
	Garden.advance(previous.data, 34)
	previous.data.garden.guest.leafnote = true
	previous.data.version = 4
	previous.data.garden.erase("wishes")
	for record in previous.data.garden.records:
		for key in ["leaf", "stone"]:
			record.before.erase(key)
			record.after.erase(key)
	var path = _fixture("v04-source")
	previous.save_to(path)
	var source = path.path_join("companion-1.json")
	var digest = FileAccess.get_sha256(source)
	var imported = State.new()
	require(imported.import_previous(path) and imported.data.version == 8 and imported.data.garden.guest.waiting and
		imported.data.garden.guest.leafnote and not imported.data.garden.wishes.leaf,
		"V0.4 import preserves a waiting resident and does not pretend old garden objects are new home collections")
	require(not Garden.wish(imported.data).is_empty() and imported.save_to(_fixture("v05-copy")) and
		FileAccess.get_sha256(source) == digest, "real V0.4 ledger entries can support wishes without writing into their source")

func _check_wish_ui() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.manual_time = 9000
	root.add_child(scene)
	await process_frame
	scene.game = _wish_seed()
	scene._refresh()
	require(scene.ui.wish_panel.visible and "种牌" in scene.ui.wish_evidence.text,
		"normal home shows a concrete wish and its existing supporting events")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-灵伴的小念头.png")
	var folder: String = scene.save_folder
	var blocked = folder.path_join("write-blocker")
	DirAccess.make_dir_recursive_absolute(folder)
	var blocker = FileAccess.open(blocked, FileAccess.WRITE)
	require(blocker != null, "isolated failure fixture can be written before testing save rollback")
	if blocker == null:
		scene.queue_free()
		await process_frame
		return
	blocker.store_string("qa write blocker")
	blocker.close()
	scene.save_folder = blocked
	scene.ui.wish_alone.pressed.emit()
	require(scene.game.data.garden.plan.is_empty() and scene.ui.wish_panel.visible,
		"failed acceptance save rolls back the plan and keeps the wish available")
	scene.save_folder = folder
	if DisplayServer.get_name() != "headless":
		for width in [390, 360]:
			root.size = Vector2i(width, 844)
			await process_frame
			scene.ui.scroll.ensure_control_visible(scene.ui.wish_later)
			await _capture("窄屏-%d-小念头选择.png" % width)
			var rect: Rect2 = scene.ui.wish_later.get_global_rect()
			require(rect.end.x <= width and rect.end.y <= scene.ui.scroll.get_global_rect().end.y,
				"wish text and last choice can be reached in width %d" % width)
		scene.ui.scroll.ensure_control_visible(scene.ui.wish_alone)
		await process_frame
		var point: Vector2 = scene.ui.wish_alone.get_global_rect().get_center()
		for pressed in [true, false]:
			var touch = InputEventScreenTouch.new()
			touch.position = point
			touch.pressed = pressed
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
			await process_frame
	else:
		scene.ui.wish_alone.pressed.emit()
	require(scene.game.data.garden.plan.action == "collectleaf" and scene.view == "home" and not scene.game.data.garden.allowed,
		"normal one-off choice starts only this wish and lets the player stay home")
	scene.manual_time = 9004
	scene.save_folder = blocked
	require(not scene._advance(9004) and not scene.game.data.garden.wishes.leaf and not scene.game.data.garden.plan.is_empty(),
		"collection completion rolls back cleanly when the actual save fails")
	scene.save_folder = folder
	require(scene._advance(9004) and scene.game.data.garden.wishes.leaf, "retry completes the pending wish once")
	scene.ui.recall.pressed.emit()
	require("落叶" in scene.ui.speech.text and "我在" in scene.ui.speech.text, "home recall names the real collection and solo perspective")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 800)
		await _capture("桌面-窗边落叶.png")
		require(scene.world.drew_collection.leaf, "the home scene draws the completed leaf collection")
	scene.ui.display_leaf.pressed.emit()
	if DisplayServer.get_name() != "headless":
		await process_frame
		await process_frame
		require(not scene.world.drew_collection.leaf, "putting the leaf away removes the visible object")
	scene.ui.display_leaf.pressed.emit()
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.wishes.leaf and restored.data.garden.wishes.show_leaf,
		"the normal collection and its display choice reload correctly")
	scene.game.act("garden_observe", {"plot": "tidy"}, 9010)
	Garden.advance(scene.game.data, 9014)
	scene.game.act("garden_delegate", {}, 9015)
	Garden.advance(scene.game.data, 9019)
	scene.manual_time = 9020
	scene._refresh()
	scene.ui.wish_together.pressed.emit()
	require(scene.view == "garden" and scene.game.data.garden.plan.mode == "together",
		"accepting the shared wish takes the normal UI into the garden")
	scene.manual_time = 9024
	scene._advance(9024)
	scene.ui.back_home.pressed.emit()
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-窗边两件收藏.png")
		require(scene.world.drew_collection.leaf and scene.world.drew_collection.stone, "two actual collections have distinct visible home objects")
	require(not scene.ui.wish_panel.visible and "我们在小径" in scene.game.local_reply("刚才发生了什么").reply,
		"completed finite wishes stop prompting and remember whether the player joined")
	scene.queue_free()
	await process_frame

func _flower_round(state: RefCounted, start: float) -> void:
	state.act("garden_delegate", {}, start)
	Garden.advance(state.data, start + 4)
	state.act("garden_water", {}, start + 5)
	Garden.advance(state.data, start + 9)
	state.act("garden_delegate", {}, start + 10)
	Garden.advance(state.data, start + 14)
	state.act("garden_press", {}, start + 15)
	Garden.advance(state.data, start + 19)

func _memory_seed() -> RefCounted:
	var state = _wish_seed()
	state.act("garden_wish", _wish_args(state, "delegated"), 30)
	Garden.advance(state.data, 34)
	state.act("garden_observe", {"plot": "tidy"}, 40)
	Garden.advance(state.data, 44)
	state.act("garden_delegate", {}, 45)
	Garden.advance(state.data, 49)
	state.act("garden_wish", _wish_args(state), 60)
	Garden.advance(state.data, 64)
	state.act("garden_guest_invite", {}, 70)
	Garden.advance(state.data, 74)
	state.act("garden_guest_make", {"action": "leafnote"}, 75)
	Garden.advance(state.data, 79)
	state.act("garden_guest_invite", {}, 128)
	Garden.advance(state.data, 132)
	state.act("garden_guest_make", {"action": "stoneart"}, 133)
	Garden.advance(state.data, 137)
	_flower_round(state, 150)
	return state

func _pin_object(state: RefCounted, key: String) -> Dictionary:
	var record = Garden.object_memory(state.data.garden, key)
	return state.act("garden_pin", {"key": key, "id": record.get("id", -1)}, 180)

func _check_album_rules() -> void:
	var state = _memory_seed()
	var g: Dictionary = state.data.garden
	require(g.album.objects.size() == 5 and g.album.favorites.is_empty(), "five completed objects gain exact origins without being automatically favorited")
	var original_leaf = Garden.object_memory(g, "leafnote").duplicate(true)
	var original_flower = Garden.object_memory(g, "flower").duplicate(true)
	require(Garden.mode_text(original_leaf) == "共同参与" and Garden.mode_text({"action": "observe", "mode": "together"}) == "一起观察",
		"craft participation is not mislabeled as an observation")
	for key in Garden.OBJECT_NAMES:
		require(_pin_object(state, key).ok, "a real object can be kept: " + key)
	require(not _pin_object(state, "leaf").ok and g.album.favorites.size() == 5,
		"repeated pinning does not duplicate a favorite")
	state.act("garden_guest_invite", {}, 190)
	Garden.advance(state.data, 194)
	state.act("garden_guest_make", {"action": "leafnote"}, 195)
	Garden.advance(state.data, 199)
	require(Garden.object_memory(g, "leafnote").id == original_leaf.id,
		"revisiting an existing garden object cannot replace its creation memory")
	_flower_round(state, 210)
	require(Garden.object_memory(g, "flower").id != original_flower.id and Garden.is_favorite(g, int(original_flower.id)),
		"a new flower page updates the object while the old favorite retains its original event")
	require(_pin_object(state, "flower").ok and g.album.favorites.size() == 6, "different flower memories can occupy separate favorite pages")
	_flower_round(state, 240)
	var before = JSON.stringify(g.album.favorites)
	require(not _pin_object(state, "flower").ok and before == JSON.stringify(g.album.favorites),
		"the six-page limit refuses a new favorite without displacing an existing page")
	for i in range(40):
		var t = 300 + i * 5
		state.act("garden_observe", {"plot": "tidy"}, t)
		Garden.advance(state.data, t + 4)
	require(g.records.size() == Garden.MAX_RECORDS and g.records[0].id > original_leaf.id and
		Garden.object_memory(g, "leafnote").id == original_leaf.id and Garden.is_favorite(g, int(original_flower.id)),
		"object origins and favorite snapshots survive rotation of the recent ledger")
	var fact = JSON.stringify(g.records)
	state.act("garden_unpin", {"id": original_flower.id}, 600)
	require(g.album.favorites.size() == 5 and fact == JSON.stringify(g.records) and g.round == 3,
		"removing a bookmark changes neither objects nor current action records")
	before = JSON.stringify(state.data)
	var leaf = Garden.object_memory(g, "leaf")
	require(leaf.reason in state.local_reply("落叶怎么来的").reply and "带回小屋窗边" in state.local_reply("落叶的来历").reply and
		before == JSON.stringify(state.data), "named-object questions recall its own origin instead of the latest unrelated action")
	var folder = _fixture("album")
	state.save_to(folder)
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.album.objects.size() == 5 and restored.data.garden.album.favorites.size() == 5,
		"object and favorite archives persist across reopening after the ledger rotates")
	var bad = g.duplicate(true)
	bad.album.favorites.append(bad.album.favorites[0].duplicate(true))
	require(not Garden.valid(bad), "duplicate saved favorite identities are rejected")
	bad = g.duplicate(true)
	bad.album.objects.leaf = original_flower
	require(not Garden.valid(bad), "an object archive cannot claim an unrelated action as its origin")
	bad = g.duplicate(true)
	bad.album.favorites[0].id = 1.5
	require(not Garden.valid(bad), "fractional memory identities are rejected at the save boundary")

func _check_v05_import() -> void:
	for pruned in [false, true]:
		var previous = _memory_seed()
		if pruned:
			previous.data.garden.records = []
		previous.data.version = 5
		previous.data.garden.erase("album")
		var folder = _fixture("v05-" + str(pruned))
		previous.save_to(folder)
		var source = folder.path_join("companion-1.json")
		var digest = FileAccess.get_sha256(source)
		var imported = State.new()
		require(imported.import_previous(folder) and imported.data.version == 8 and imported.data.garden.wishes.leaf and
			imported.data.garden.guest.stoneart, "V0.5 object ownership migrates without affecting existing play: " + str(pruned))
		if pruned:
			require(imported.data.garden.album.objects.is_empty() and "详细来历没有保留下来" in imported.local_reply("花笺怎么来的").reply and
				not _pin_object(imported, "flower").ok, "an old object without its actual source keeps an honest unavailable origin")
		else:
			require(imported.data.garden.album.objects.size() == 5 and imported.data.garden.album.favorites.is_empty(),
				"retained V0.5 action facts reconstruct object origins without inventing favorites")
		require(imported.save_to(_fixture("v06-copy")) and FileAccess.get_sha256(source) == digest, "old V0.5 source stays byte-for-byte unchanged")

func _check_album_ui() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.manual_time = 10000
	root.add_child(scene)
	await process_frame
	scene.game = _memory_seed()
	scene.game.save_to(scene.save_folder)
	scene._refresh()
	if DisplayServer.get_name() != "headless":
		await process_frame
		await process_frame
		var point: Vector2 = scene.world.global_position + scene.world.memory_areas.collection.get_center()
		for pressed in [true, false]:
			var click = InputEventMouseButton.new()
			click.position = point
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			Input.parse_input_event(click)
			Input.flush_buffered_events()
			await process_frame
	else:
		scene.ui.home_memory.pressed.emit()
	require(is_instance_valid(scene.ui.memory_dialog) and "落叶" in scene.ui.memory_fact.text and "只同意这一次" in scene.ui.memory_mode.text,
		"clicking the window collection opens its own factual memory and participation mode")
	var folder: String = scene.save_folder
	scene.save_folder = folder.path_join("companion-%d.json" % (scene.game.sequence % 2))
	scene.ui.memory_pin.pressed.emit()
	require(scene.game.data.garden.album.favorites.is_empty() and "没有写入" in scene.ui.memory_notice.text,
		"a failed pin save leaves the memory readable and unpinned for retry")
	scene.save_folder = folder
	scene.ui.memory_pin.pressed.emit()
	require(scene.game.data.garden.album.favorites.size() == 1 and scene.ui.memory_pin.text == "移出珍藏",
		"retry keeps the memory exactly once through the normal dialog")
	if DisplayServer.get_name() != "headless":
		await _capture("桌面-物件回忆.png")
		for width in [390, 360]:
			root.size = Vector2i(width, 844)
			await process_frame
			scene.ui.memory_scroll.ensure_control_visible(scene.ui.memory_pin)
			await _capture("窄屏-%d-物件回忆.png" % width)
			var rect: Rect2 = scene.ui.memory_pin.get_global_rect()
			require(scene.ui.memory_dialog.size.x <= width and rect.end.x <= scene.ui.memory_dialog.size.x and
				rect.end.y <= scene.ui.memory_scroll.get_global_rect().end.y + 1,
				"memory text and pin action fit and scroll in width %d" % width)
	scene.ui.memory_dialog.hide()
	scene.ui.memory_dialog.queue_free()
	await process_frame
	scene.ui.tab_journal.pressed.emit()
	scene.ui.favorites.pressed.emit()
	require(scene.ui.memory_entries.size() == 1 and "带回小屋窗边" in scene.ui.memory_fact.text,
		"the normal journal opens the kept page with its exact original fact")
	scene.ui.memory_pin.pressed.emit()
	require(scene.game.data.garden.album.favorites.is_empty() and scene.ui.memory_entries.is_empty() and scene.ui.memory_pin.disabled,
		"removing the final favorite shows a readable empty album")
	scene.ui.memory_dialog.hide()
	scene.ui.memory_dialog.queue_free()
	await process_frame
	scene.ui.tab_garden.pressed.emit()
	if DisplayServer.get_name() != "headless":
		scene.ui.scroll.scroll_vertical = 0
		await process_frame
		await process_frame
		var point: Vector2 = scene.world.global_position + scene.world.memory_areas.stoneart.get_center()
		for pressed in [true, false]:
			var touch = InputEventScreenTouch.new()
			touch.position = point
			touch.pressed = pressed
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
			await process_frame
	else:
		scene._open_memory("stoneart")
	require("石子画" in scene.ui.memory_heading.text and "小灰" in scene.ui.memory_fact.text,
		"the garden object's touch path recalls its own meeting rather than a home collection")
	scene.ui.memory_pin.pressed.emit()
	if DisplayServer.get_name() != "headless":
		await _capture("窄屏-石子画的回忆.png")
	scene.ui.memory_dialog.hide()
	scene.ui.memory_dialog.queue_free()
	await process_frame
	scene.ui.tab_journal.pressed.emit()
	scene.ui.favorites.pressed.emit()
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280, 800)
		await _capture("桌面-珍藏页.png")
	var restored = State.new()
	require(restored.load_from(folder) and restored.data.garden.album.favorites.size() == 1 and
		restored.data.garden.album.favorites[0].action == "stoneart", "the normal add-remove-add album flow survives reopening")
	scene.queue_free()
	await process_frame

func _fits_width(scene: Node, width: int) -> bool:
	for item in [scene.world, scene.ui.chat, scene.ui.send, scene.ui.observe, scene.ui.spot_tidy]:
		var rect: Rect2 = item.get_global_rect()
		if rect.position.x < 0 or rect.end.x > width + 1.0:
			print("WIDTH FAIL ", item.name, " ", rect, " in ", width)
			return false
	return true

func _capture(filename: String) -> void:
	await process_frame
	await process_frame
	await create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	require(image.save_png(ProjectSettings.globalize_path("res://qa/" + filename)) == OK, "rendered " + filename)
