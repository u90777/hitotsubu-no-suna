extends Node

## 『うんめい』専用 プロシージャル高品位 SE・ファンファーレ合成エンジン
## AudioStreamWAV (16-bit PCM) をリアルタイム生成＆キャッシュし、
## Android v.1.0.2 OTA 環境でも外部ファイル不要で豪華なガチャSEを多重再生する。

const SR: int = 22050
static var _cache: Dictionary = {}
var _players: Array = []
var _p_idx: int = 0


func _ready() -> void:
	for _i in range(8):
		var ap: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(ap)
		_players.append(ap)


func play(sfx_id: String, vol_db_offset: float = 0.0, pitch: float = 1.0) -> void:
	if _players.is_empty():
		return
	var stream: AudioStreamWAV = _get_or_build(sfx_id)
	if stream == null:
		return
	var ap: AudioStreamPlayer = _players[_p_idx]
	_p_idx = (_p_idx + 1) % _players.size()
	ap.stop()
	ap.stream = stream
	var base_v: float = clampf(float(Game.settings.get("se_volume", 0.85)), 0.0, 1.0)
	if base_v <= 0.001:
		return
	ap.volume_db = linear_to_db(base_v) + vol_db_offset
	ap.pitch_scale = pitch
	ap.play()


static func _get_or_build(sfx_id: String) -> AudioStreamWAV:
	if _cache.has(sfx_id):
		return _cache[sfx_id]
	var wav: AudioStreamWAV = null
	match sfx_id:
		"summon_whoosh": wav = _synth_summon_whoosh()
		"charge_riser": wav = _synth_charge_riser()
		"crack_snap": wav = _synth_crack_snap()
		"gold_upgrade": wav = _synth_gold_upgrade()
		"prism_shatter": wav = _synth_prism_shatter()
		"burst_3": wav = _synth_burst_3()
		"burst_4": wav = _synth_burst_4()
		"burst_5": wav = _synth_burst_5()
		"card_pop": wav = _synth_card_pop(false)
		"card_pop_rare": wav = _synth_card_pop(true)
		"lb_up": wav = _synth_lb_up()
		"slam_impact": wav = _synth_slam_impact()
	if wav != null:
		_cache[sfx_id] = wav
	return wav


static func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: float = clampf(samples[i], -0.98, 0.98)
		var iv: int = int(round(v * 32767.0))
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	return wav


static func _add_bell(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var env: float = minf(1.0, dt * 160.0) * exp(-dt * (5.2 / maxf(0.12, dur)))
		var w: float = sin(TAU * freq * dt) * 0.62 \
			+ sin(TAU * freq * 2.0 * dt) * 0.24 * exp(-dt * 7.0) \
			+ sin(TAU * freq * 3.01 * dt) * 0.14 * exp(-dt * 12.0)
		buf[i] += w * env * amp


static func _add_brass(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var atk: float = minf(1.0, dt * 26.0)
		var rel: float = clampf((dur - dt) / maxf(0.08, dur * 0.35), 0.0, 1.0)
		var env: float = atk * rel
		var vib: float = 1.0 + sin(TAU * 5.2 * dt) * 0.0045
		var f: float = freq * vib
		var w: float = sin(TAU * f * dt) * 0.50 \
			+ sin(TAU * f * 2.0 * dt) * 0.28 \
			+ sin(TAU * f * 3.0 * dt) * 0.14 \
			+ sin(TAU * f * 4.0 * dt) * 0.08
		buf[i] += w * env * amp


static func _add_sub_boom(buf: PackedFloat32Array, t0: float, f_start: float, f_end: float, dur: float, amp: float) -> void:
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	var ph: float = 0.0
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var frac: float = clampf(dt / maxf(0.01, dur), 0.0, 1.0)
		var freq: float = lerpf(f_start, f_end, pow(frac, 0.45))
		ph += TAU * freq * inv_sr
		var env: float = minf(1.0, dt * 180.0) * exp(-dt * (5.5 / maxf(0.1, dur)))
		buf[i] += (sin(ph) * 0.8 + sin(ph * 2.0) * 0.2) * env * amp


static func _synth_summon_whoosh() -> AudioStreamWAV:
	var dur: float = 0.85
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var rng: int = 1234567
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var frac: float = t / dur
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		var cut: float = lerpf(0.03, 0.36, frac)
		lp += (noise - lp) * cut
		var sw_f: float = lerpf(160.0, 1180.0, pow(frac, 1.5))
		ph += TAU * sw_f / float(SR)
		var env: float = sin(frac * PI)
		buf[i] = (lp * 0.32 + sin(ph) * 0.22 + sin(ph * 1.5) * 0.12) * env
	var notes: Array = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98]
	for k in range(notes.size()):
		_add_bell(buf, 0.05 + float(k) * 0.085, float(notes[k]), 0.42, 0.19)
	_add_sub_boom(buf, 0.0, 95.0, 46.0, 0.45, 0.30)
	return _make_wav(buf)


static func _synth_charge_riser() -> AudioStreamWAV:
	var dur: float = 0.90
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var frac: float = t / dur
		var f1: float = lerpf(240.0, 960.0, pow(frac, 1.6))
		var f2: float = f1 * 1.498
		ph1 += TAU * f1 / float(SR)
		ph2 += TAU * f2 / float(SR)
		var pulse: float = 0.65 + 0.35 * sin(TAU * lerpf(5.0, 18.0, frac) * t)
		var env: float = minf(1.0, frac * 4.0) * (1.0 - maxf(0.0, (frac - 0.88) / 0.12))
		buf[i] = (sin(ph1) * 0.24 + sin(ph2) * 0.16) * pulse * env
	# Accelerating dramatic heartbeats!
	_add_sub_boom(buf, 0.02, 84.0, 38.0, 0.22, 0.42)
	_add_sub_boom(buf, 0.34, 92.0, 40.0, 0.20, 0.48)
	_add_sub_boom(buf, 0.58, 104.0, 42.0, 0.18, 0.54)
	_add_sub_boom(buf, 0.74, 118.0, 45.0, 0.16, 0.60)
	return _make_wav(buf)


static func _synth_crack_snap() -> AudioStreamWAV:
	var dur: float = 0.38
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var rng: int = 9876543
	for i in range(n):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		var snap: float = noise * exp(-t * 48.0) * 0.62
		var crackle: float = noise * exp(-maxf(0.0, t - 0.045) * 32.0) * (0.38 if t >= 0.045 else 0.0)
		var zap: float = sin(TAU * lerpf(2400.0, 680.0, t / dur) * t) * exp(-t * 16.0) * 0.28
		buf[i] = snap + crackle + zap
	_add_bell(buf, 0.01, 2093.0, 0.24, 0.22)
	_add_bell(buf, 0.05, 2637.0, 0.26, 0.18)
	return _make_wav(buf)


static func _synth_slam_impact() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var rng: int = 2468135
	for i in range(n):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		buf[i] = noise * exp(-t * 28.0) * 0.35
	_add_sub_boom(buf, 0.0, 150.0, 34.0, 0.38, 0.72)
	_add_bell(buf, 0.02, 880.0, 0.32, 0.16)
	return _make_wav(buf)


static func _synth_gold_upgrade() -> AudioStreamWAV:
	# Dramatic ★4 fake-out upgrade: sub-drop -> soaring golden harp glissando!
	var dur: float = 1.05
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	_add_sub_boom(buf, 0.0, 145.0, 36.0, 0.36, 0.65)
	var arp: Array = [587.33, 739.99, 880.0, 1174.66, 1479.98, 1760.0, 2349.32]
	for k in range(arp.size()):
		_add_bell(buf, 0.06 + float(k) * 0.055, float(arp[k]), 0.58, 0.22)
	_add_brass(buf, 0.18, 293.66, 0.78, 0.24)
	_add_brass(buf, 0.22, 440.0, 0.74, 0.20)
	_add_brass(buf, 0.26, 587.33, 0.70, 0.20)
	return _make_wav(buf)


static func _synth_prism_shatter() -> AudioStreamWAV:
	# Exclusive ★5 full-screen shatter + destiny reversal boom!
	var dur: float = 1.25
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var rng: int = 7777771
	for i in range(n):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		var burst: float = noise * exp(-t * 14.0) * 0.52
		buf[i] = burst
	_add_sub_boom(buf, 0.0, 180.0, 30.0, 0.55, 0.78)
	_add_sub_boom(buf, 0.28, 130.0, 38.0, 0.52, 0.65)
	var shards: Array = [1567.98, 1975.53, 2093.0, 2637.02, 3135.96, 1760.0, 2349.32, 3520.0]
	for k in range(shards.size()):
		_add_bell(buf, 0.02 + float(k) * 0.042, float(shards[k]), 0.52, 0.16)
	_add_brass(buf, 0.32, 261.63, 0.88, 0.26)
	_add_brass(buf, 0.36, 392.00, 0.84, 0.24)
	_add_brass(buf, 0.40, 523.25, 0.80, 0.24)
	_add_brass(buf, 0.44, 659.25, 0.76, 0.22)
	return _make_wav(buf)


static func _synth_burst_3() -> AudioStreamWAV:
	var dur: float = 0.82
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	_add_sub_boom(buf, 0.0, 120.0, 52.0, 0.24, 0.36)
	var notes: Array = [523.25, 659.25, 783.99, 1046.50]
	for k in range(notes.size()):
		_add_bell(buf, float(k) * 0.055, float(notes[k]), 0.55, 0.25)
	return _make_wav(buf)


static func _synth_burst_4() -> AudioStreamWAV:
	var dur: float = 1.45
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	_add_sub_boom(buf, 0.0, 155.0, 40.0, 0.42, 0.58)
	var harp: Array = [587.33, 739.99, 880.0, 1174.66, 1318.51, 1479.98, 1760.0, 2349.32]
	for k in range(harp.size()):
		_add_bell(buf, 0.02 + float(k) * 0.048, float(harp[k]), 0.72, 0.20)
	_add_brass(buf, 0.08, 293.66, 1.20, 0.24)
	_add_brass(buf, 0.12, 369.99, 1.15, 0.20)
	_add_brass(buf, 0.16, 440.00, 1.10, 0.22)
	_add_brass(buf, 0.22, 587.33, 1.05, 0.22)
	return _make_wav(buf)


static func _synth_burst_5() -> AudioStreamWAV:
	# Grand ★5 Supernova Orchestral Fanfare!
	var dur: float = 2.15
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var rng: int = 5555511
	for i in range(int(0.45 * SR)):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		buf[i] = noise * exp(-t * 9.5) * 0.36
	_add_sub_boom(buf, 0.0, 190.0, 32.0, 0.65, 0.72)
	# Fanfare melody: G4 -> C5 -> E5 -> G5 -> C6!
	_add_brass(buf, 0.04, 392.00, 0.22, 0.24)
	_add_brass(buf, 0.20, 523.25, 0.24, 0.26)
	_add_brass(buf, 0.38, 659.25, 0.28, 0.26)
	_add_brass(buf, 0.56, 783.99, 0.30, 0.28)
	# Grand final sustained major-7th celestial chord!
	_add_brass(buf, 0.72, 261.63, 1.35, 0.25)
	_add_brass(buf, 0.72, 392.00, 1.35, 0.22)
	_add_brass(buf, 0.74, 523.25, 1.32, 0.24)
	_add_brass(buf, 0.76, 659.25, 1.30, 0.22)
	_add_brass(buf, 0.78, 987.77, 1.25, 0.14)
	_add_brass(buf, 0.80, 1046.50, 1.22, 0.20)
	# Sparkling rainbow bell waterfall!
	var bells: Array = [1046.5, 1318.5, 1567.98, 1975.53, 2093.0, 2637.02, 3135.96, 2093.0, 2637.02, 3135.96]
	for k in range(bells.size()):
		_add_bell(buf, 0.06 + float(k) * 0.085, float(bells[k]), 0.85, 0.14)
	return _make_wav(buf)


static func _synth_card_pop(is_rare: bool) -> AudioStreamWAV:
	var dur: float = 0.34 if is_rare else 0.18
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	if is_rare:
		_add_bell(buf, 0.0, 1174.66, 0.28, 0.28)
		_add_bell(buf, 0.04, 1760.00, 0.28, 0.26)
		_add_bell(buf, 0.08, 2349.32, 0.25, 0.22)
	else:
		_add_bell(buf, 0.0, 880.0, 0.14, 0.22)
		_add_bell(buf, 0.025, 1318.5, 0.14, 0.16)
	return _make_wav(buf)


static func _synth_lb_up() -> AudioStreamWAV:
	# Exhilarating 凸 (Limit Break) ascending resonance chime!
	var dur: float = 1.15
	var n: int = int(dur * SR)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	_add_sub_boom(buf, 0.0, 140.0, 55.0, 0.28, 0.42)
	var notes: Array = [783.99, 987.77, 1174.66, 1567.98, 1975.53, 2349.32]
	for k in range(notes.size()):
		_add_bell(buf, float(k) * 0.065, float(notes[k]), 0.65, 0.22)
	_add_brass(buf, 0.25, 392.00, 0.80, 0.20)
	_add_brass(buf, 0.28, 587.33, 0.76, 0.18)
	return _make_wav(buf)
