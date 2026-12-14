extends SceneTree
const State=preload("res://state.gd")
var failed=0
func verify(ok,case):
	print("PASS " if ok else "FAIL ",case)
	if not ok: failed+=1
func _initialize():
	var path=OS.get_environment("DESK_CASE")
	var source=OS.get_environment("DESK_PREVIOUS")
	if not path.replace("\\","/").contains("/qa/") or not source.replace("\\","/").contains("/qa/B/") or DirAccess.dir_exists_absolute(path):
		quit(3)
		return
	var hashes=[]
	for i in 2: hashes.append(FileAccess.get_sha256(source.path_join("companion-%d.json"%i)))
	var original=State.new()
	if not original.load_from(source) or original.loaded_version!=8 or not original.data.created:
		quit(4)
		return
	var before=original.data
	verify(before.harbor.last_route=="chime" and before.harbor.phase=="revisited","0.11 resident and lit route")
	var desk=State.new()
	verify(desk.act("feed",{"desktop":true},10000).ok and desk.save_to(path),"pre-adoption feed persisted")
	var joined=State.new()
	verify(joined.load_from(path) and not joined.data.created and joined.full(10002),"reopen before import")
	verify(joined.import_previous(source) and joined.save_to(path),"import existing partner into isolated directory")
	var after=State.new()
	verify(after.load_from(path) and after.sequence==2,"reopen after import")
	verify(after.data.care==before.care+1 and after.full(10299),"one carry-over and fullness")
	verify(after.data.harbor==before.harbor and after.data.square==before.square,"route and lamp unchanged")
	verify(after.data.echo==before.echo and after.data.garden==before.garden,"letters and garden unchanged")
	verify(not after.import_previous(source),"no duplicate merge")
	var count=after.data.care
	verify(not after.act("feed",{},10299.9).ok and after.data.care==count,"refusal before five minutes")
	verify(after.act("feed",{},10300).ok and after.data.care==count+1,"next meal after five minutes")
	for i in 2: verify(hashes[i]==FileAccess.get_sha256(source.path_join("companion-%d.json"%i)),"source slot %d unchanged"%i)
	var future=path.path_join("future")
	var f=State.new()
	f.data.version=9
	f.save_to(future)
	var guarded=State.new()
	verify(not guarded.load_from(future) and guarded.newer and not guarded.import_previous(source) and not guarded.save_to(future),"newer version protected")
	print("FAILURES ",failed)
	quit(failed)
