extends Node
# All sounds are made from maths when the game starts.
var on = true
var lib = {}
var jet
func _ready():
	lib = {"grab":_tone([520, 880], 0.14), "drop":_tone([700, 480], 0.14), "home":_tone([523, 659, 784], 0.3), "win":_tone([523, 659, 784, 1047, 1319], 0.8), "oops":_tone([240, 130], 0.3, 1), "pop":_tone([900, 1500], 0.12), "click":_tone([600], 0.04), "step":_tone([150, 110], 0.05), "honk":_tone([210, 210, 160, 230, 230, 170], 0.34, 1), "giggle":_tone([700, 950, 720, 1000, 760, 1100, 900, 1250], 0.5), "wake":_tone([330, 440, 660, 880], 0.6)}
	jet = AudioStreamPlayer.new(); jet.stream = _noise(); jet.volume_db = -22; add_child(jet)
func _wav(d, loop = false):
	var w = AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = d
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = d.size() / 2
	return w
func _tone(f, dur, sq = 0):
	var n = int(22050 * dur); var d = PackedByteArray(); d.resize(n * 2); var ph = 0.0
	for i in range(n):
		var t = float(i) / n; var k = min(int(t * f.size()), f.size() - 1)
		var hz = f[k] if f.size() > 2 else lerp(float(f[0]), float(f[-1]), t)
		ph += TAU * hz / 22050
		var v = sin(ph) + 0.3 * sin(ph * 2)
		if sq: v = sign(v) * 0.5
		d.encode_s16(i * 2, int(v * 7000 * (1 - t) * min(1.0, i / 60.0)))
	return _wav(d)
func _noise():
	var d = PackedByteArray(); d.resize(44100); var v = 0.0
	for i in range(22050):
		v = v * 0.86 + randf_range(-1, 1) * 0.14
		d.encode_s16(i * 2, int(v * 22000))
	return _wav(d, true)
func play(n, vol = -8.0):
	if not on or DisplayServer.get_name() == "headless": return
	var p = AudioStreamPlayer.new(); p.stream = lib[n]; p.volume_db = vol; add_child(p); p.finished.connect(p.queue_free); p.play()
func thrust(b):
	if DisplayServer.get_name() == "headless": return
	if b and on and not jet.playing: jet.play()
	elif (not b or not on) and jet.playing: jet.stop()
