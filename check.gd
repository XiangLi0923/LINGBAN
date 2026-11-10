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
	require(restored.load_from(folder) and restored.data == normalized_expected, "reload preserves the complete state")
	var damaged_path = folder.path_join("companion-%d.json" % (state.sequence % 2))
	var damaged = FileAccess.open(damaged_path, FileAccess.WRITE)
	damaged.store_string("interrupted write")
	damaged.close()
	var recovered = State.new()
	require(recovered.load_from(folder) and not recovered.load_notice.is_empty(), "interrupted latest write falls back to valid snapshot")
	_check_garden_rules()
	_check_import_and_recovery()
	await _check_windows()
	await _check_wild_view()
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
	return ProjectSettings.globalize_path("res://qa/%s-%d" % [tag, Time.get_ticks_usec()])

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
	require(scene.world.art.size() == 2, "both original storybook illustrations load in the normal game")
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
	scene.queue_free()
	await process_frame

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
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	require(image.save_png(ProjectSettings.globalize_path("res://qa/" + filename)) == OK, "rendered " + filename)
