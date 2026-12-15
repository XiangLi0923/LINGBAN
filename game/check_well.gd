extends SceneTree
const State=preload("res://state.gd")
var fails=0
func test(p,s):
	if not p: fails+=1
	print("PASS " if p else "FAIL ",s)
func _initialize():
	var s=State.new()
	var t=1700000000
	var folder=ProjectSettings.globalize_path("res://qa/well-"+str(Time.get_ticks_usec()))
	var desk={"desktop":true}
	test(s.act("pet",desk,t).ok and s.wellness(t).next=="喂点心","pet before adoption")
	test(s.act("feed",desk,t).ok and s.wellness(t).clean==62 and s.wellness(t).full,"feed")
	var snap=s.data.duplicate(true)
	test(not s.act("feed",desk,t+20).ok and s.data==snap,"full does not charge")
	test(s.act("wash",desk,t+25).ok and s.wellness(t).stage==1 and s.wellness(t).clean==100,"wash raises stage")
	test(not s.act("wash",desk,t+26).ok and s.data.care==3,"no repeat wash")
	test(s.save_to(folder),"save unadopted")
	for i in 3:
		var other=State.new()
		test(other.load_from(folder) and other.wellness(t+100).stage==1,"restart "+str(i))
		s=other
	test(s.act("create",{"name":"心叶"},t+120).ok and s.data.care==3,"adoption keeps progress")
	test(s.act("calm_game",{},t+140).ok and s.wellness(t).clean==88,"playing")
	s.act("wash",{},t+150)
	s.act("pet",{},t+165)
	var then=s.wellness(t+166)
	test(then.stage==2 and then.mood=="雀跃","bond and mood")
	var after=s.wellness(t+86400*90)
	test(not after.full and after.clean==then.clean and after.joy==then.joy and after.stage==then.stage,"90 days no decay")
	test(s.save_to(folder),"save family")
	var fresh=State.new()
	fresh.act("pet",desk,t)
	test(fresh.import_previous(folder) and fresh.data.care==6 and fresh.wellness(t).stage==2,"import merge")
	test(not fresh.import_previous(folder),"import once")
	var bad=JSON.parse_string(JSON.stringify(s.data))
	bad.well.joy="100"
	test(not s._valid(bad),"reject invalid joy")
	bad.well.joy=100
	bad.well.mask=8
	test(not s._valid(bad),"reject invalid actions")
	print("WELL FAILURES ",fails)
	quit(fails)
