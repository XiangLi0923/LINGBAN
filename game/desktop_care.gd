extends SceneTree
# Only the launcher calls this while the house is closed. No second save format.
const State=preload("res://state.gd")
func _initialize():
	var dir=OS.get_environment("LINGBAN_DATA_PATH")
	var op=OS.get_environment("LINGBAN_CARE")
	var token=OS.get_environment("LINGBAN_REPLY")
	if dir.is_empty() or op not in ["status","pet","feed","wash"] or token.length()!=32 or not token.is_valid_hex_number(false):
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(dir)!=OK:
		quit(3)
		return
	var s=State.new()
	s.load_from(dir)
	var now=Time.get_unix_time_from_system()
	var result={"ok":true,"text":""}
	if s.newer or not s.load_notice.is_empty() and s.sequence==0:
		result={"ok":false,"text":"请进小屋检查存档。"}
	elif op!="status":
		var backup=s.data.duplicate(true)
		result=s.act(op,{"desktop":true},now)
		if result.ok and not s.save_to(dir):
			result={"ok":false,"text":"保存失败，这次没有记入。"}
		if not result.ok: s.data=backup
	var block=s.snack_objection(now)
	var fur=Color.from_string(s.data.color,Color("90baa7")) if s.data.created else Color("90baa7")
	var summary={"ok":result.ok,"text":result.text,"care":s.data.care,"block":block,
		"fur":"#"+fur.to_html(false),"form":s.data.form,"well":s.wellness(now),
		"until":ceili(s.data.snack_at+s.FULL_SECONDS) if s.full(now) else 0,
		"available":not s.newer and (s.load_notice.is_empty() or s.sequence>0)}
	var f=FileAccess.open(dir.path_join(token+".reply"),FileAccess.WRITE)
	if not f:
		quit(4)
		return
	f.store_string(JSON.stringify(summary))
	f.close()
	quit()
