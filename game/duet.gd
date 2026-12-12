extends RefCounted
## Playback is independent of the renderer. A wrong note repeats the phrase.
const NOTES = [523.25,659.25,783.99]
var phrase=[]
var elapsed=0.0
var cursor=0
var lit=-1
var index=0
var score=0
var message=""
var blink=0.0
func start():
	phrase=[randi()%3,randi()%3,randi()%3]
	score=0
	replay()
func replay():
	cursor=0
	index=0
	elapsed=-.55
	lit=-1
	message="先听我弹，看哪一幅画亮起来。"
func update(dt,chimes):
	blink-=dt
	if blink<=0: lit=-1
	if index>phrase.size(): return
	elapsed+=dt
	if elapsed<0: return
	if index==phrase.size():
		message="轮到你了，按刚才的顺序点画。"
	else:
		light(phrase[index],chimes)
	index+=1
	elapsed=-.74
func light(i,chimes):
	lit=i
	blink=.46
	chimes.ring(NOTES[i])
func play(i,chimes):
	if index<=phrase.size() or score==3: return
	light(i,chimes)
	if i!=phrase[cursor]:
		replay()
		message="差一点！再听一遍。"
		elapsed=-1.2
		return
	cursor+=1
	if cursor<phrase.size(): return
	score+=1
	if score==3:
		message="合奏成功！窗边多了一颗会唱歌的星。"
	else:
		phrase.append(randi()%3)
		replay()
		message="对啦！我再添一个音。"
		elapsed=-1.25
