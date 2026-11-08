extends SceneTree

const State = preload("res://state.gd")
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
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.ui.name_input.text = "小蓝试玩"
	scene.ui.create.pressed.emit()
	require(scene.game.data.created, "normal create button works")
	scene.ui.pet.pressed.emit()
	scene.ui.feed.pressed.emit()
	scene.ui.chat.text = "我喜欢自然，也想听详细一点"
	scene.ui.send.pressed.emit()
	require(scene.game.data.nature == 0 and scene.ui.candidates.get_child_count() == 2, "normal chat shows editable candidates")
	scene.ui.candidates.get_child(0).pressed.emit()
	scene.ui.detail.pressed.emit()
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
	scene.ui.garden.pressed.emit()
	scene.ui.advance.pressed.emit()
	require(scene.game.data.visits == 1 and scene.game.can_evolve(), "normal outing and growth loop completes")
	scene.ui.evolve.pressed.emit()
	require(scene.game.data.form == "base", "opening normal preview leaves durable appearance unchanged")
	scene.confirmation.confirmed.emit()
	scene.confirmation.hide()
	require(scene.game.data.form == "leaf", "normal confirmation applies growth")
	scene._page("手记")
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image = root.get_texture().get_image()
		require(image.save_png(ProjectSettings.globalize_path("res://qa/试玩画面.png")) == OK, "rendered screenshot saved")
	print("CHECK RESULT passed=", checks, " failed=", failures)
	quit(0 if failures == 0 else 1)
