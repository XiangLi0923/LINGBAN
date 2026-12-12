extends Node
## Original additive bell voice and a sparse four-bar motif.
var enabled = true
var beat = 0
var delay = 0.4
var cache = {}
var location = "home"
const SCORE = [0,7,14,0,16,14,7,0,5,12,16,19,0,14,7,0]

func ring(hz: float, gain = -14.0) -> void:
	if not enabled:
		return
	if not cache.has(hz):
		var wave = AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var buffer = PackedByteArray()
		buffer.resize(66150)
		for i in 33075:
			var t = i/22050.0
			var a = TAU * hz * t
			var env = minf(t*80,1.0)*exp(-3.6*t)*minf((1.5-t)*10,1.0)
			buffer.encode_s16(i*2,int(19000*env*(sin(a)+0.28*sin(a*2.003)+0.14*sin(a*3.98))))
		wave.data = buffer
		cache[hz] = wave
	var sound = AudioStreamPlayer.new()
	add_child(sound)
	sound.stream = cache[hz]
	sound.volume_db = gain
	sound.finished.connect(sound.queue_free)
	sound.play()

func _process(delta: float) -> void:
	if not enabled:
		return
	delay -= delta
	if delay <= 0:
		delay = 1.9
		if beat % 4 == 0:
			ring(130.81 if beat < 8 else 174.61,-24)
		if SCORE[beat] > 0:
			ring(261.63*pow(2.0,SCORE[beat]/12.0),-26 if location == "home" else -22)
		beat = (beat+1)%SCORE.size()
