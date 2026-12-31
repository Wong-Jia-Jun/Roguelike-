class_name Sfx
extends RefCounted
## Tiny synthesised sound effects, so the draft needs no audio files.

static var root: Node
static var muted := false
static var _bank := {}

# kind: [wave, start Hz, end Hz, seconds, noise amount, volume]
const DEFS := {
	tap = ["sq", 320, 240, 0.05, 0.1, 0.12], move = ["sin", 160, 110, 0.07, 0.5, 0.2], hit = ["sq", 190, 60, 0.13, 0.7, 0.35], hurt = ["saw", 130, 45, 0.22, 0.6, 0.4],
	zap = ["saw", 1500, 180, 0.16, 0.5, 0.22], sin = ["sin", 420, 150, 0.3, 0.15, 0.3], bump = ["sq", 95, 40, 0.16, 0.8, 0.4], die = ["saw", 260, 35, 0.38, 0.45, 0.35],
	guard = ["sin", 620, 880, 0.12, 0.1, 0.2], heal = ["sin", 520, 1040, 0.25, 0.0, 0.2], chain = ["sq", 900, 700, 0.09, 0.4, 0.15], grab = ["sin", 700, 1400, 0.18, 0.0, 0.25],
	bell = ["sin", 147, 139, 1.1, 0.04, 0.45], step = ["sin", 110, 70, 0.05, 0.75, 0.09],
	turn = ["sin", 196, 196, 0.7, 0.03, 0.35], win = ["sin", 392, 784, 0.7, 0.0, 0.3], lose = ["saw", 180, 50, 1.2, 0.1, 0.3], water = ["sin", 240, 90, 0.4, 0.8, 0.2],
}

static func play(kind: String) -> void:
	if muted or root == null or not DEFS.has(kind):
		return
	if not _bank.has(kind):
		_bank[kind] = _make(DEFS[kind])
	var p := AudioStreamPlayer.new()
	p.stream = _bank[kind]
	p.pitch_scale = randf_range(0.93, 1.07)
	root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

static func _make(d: Array) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * d[3])
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var ns := 0.0
	for i in n:
		var t := float(i) / n
		ph += lerpf(d[1], d[2], sqrt(t)) / rate
		var w := fposmod(ph, 1.0)
		var v := sin(w * TAU) if d[0] == "sin" else (signf(w - 0.5) if d[0] == "sq" else w * 2 - 1)
		if i % 4 == 0:
			ns = randf_range(-1, 1)
		v = lerpf(v, ns, d[4]) * pow(1 - t, 2.2) * minf(1, i / 60.0) * d[5]
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s
