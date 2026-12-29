extends Node

## 『うんめい』専用 創世シンフォニック SE・ファンファーレ合成エンジン
## オーケストラ弦楽・聖堂合唱（フォルマント合成）・金管ファンファーレ・大聖堂の鐘・
## ティンパニ連打・ハープグリッサンド・4タップ聖堂リバーブをリアルタイム 16-bit PCM 生成＆キャッシュ。
## Android v.1.0.2 OTA 環境でも外部ファイル不要で圧倒的スケールの音響を多重再生する。

const SR: int = 22050
const ALL_IDS: Array = [
	"summon_whoosh", "slam_impact", "charge_riser", "crack_snap",
	"gold_upgrade", "prism_shatter", "destiny_awake", "split_burst",
	"burst_3", "burst_4", "burst_5", "card_pop", "card_pop_rare", "lb_up",
]

static var _cache: Dictionary = {}
var _players: Array = []
var _p_idx: int = 0
var _prewarm_idx: int = 0


func _ready() -> void:
	for _i in range(10):
		var ap: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(ap)
		_players.append(ap)


func prewarm_step() -> void:
	# UI閲覧中に1フレーム1音ずつバックグラウンド生成してガチャ押下時の遅延をゼロにする
	if _prewarm_idx >= ALL_IDS.size():
		return
	var sid: String = str(ALL_IDS[_prewarm_idx])
	_prewarm_idx += 1
	if not _cache.has(sid):
		_get_or_build(sid)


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
		"slam_impact": wav = _synth_slam_impact()
		"charge_riser": wav = _synth_charge_riser()
		"crack_snap": wav = _synth_crack_snap()
		"gold_upgrade": wav = _synth_gold_upgrade()
		"prism_shatter": wav = _synth_prism_shatter()
		"destiny_awake": wav = _synth_destiny_awake()
		"split_burst": wav = _synth_split_burst()
		"burst_3": wav = _synth_burst_3()
		"burst_4": wav = _synth_burst_4()
		"burst_5": wav = _synth_burst_5()
		"card_pop": wav = _synth_card_pop(false)
		"card_pop_rare": wav = _synth_card_pop(true)
		"lb_up": wav = _synth_lb_up()
	if wav != null:
		_cache[sfx_id] = wav
	return wav


static func _apply_cathedral_reverb(buf: PackedFloat32Array, wet: float = 0.34) -> void:
	# 4-tap golden-ratio cathedral hall reverb tail with gentle high-frequency damping
	var n: int = buf.size()
	var d1: int = int(0.053 * SR)
	var d2: int = int(0.097 * SR)
	var d3: int = int(0.163 * SR)
	var d4: int = int(0.251 * SR)
	var damp: float = 0.0
	for i in range(n):
		var r: float = 0.0
		if i >= d1: r += buf[i - d1] * 0.44
		if i >= d2: r += buf[i - d2] * 0.32
		if i >= d3: r += buf[i - d3] * 0.22
		if i >= d4: r += buf[i - d4] * 0.14
		damp += (r - damp) * 0.58
		buf[i] += damp * wet


static func _make_wav(samples: PackedFloat32Array, reverb_wet: float = 0.32) -> AudioStreamWAV:
	if reverb_wet > 0.01:
		_apply_cathedral_reverb(samples, reverb_wet)
	# Soft-clip limiter for warm, full symphonic loudness without harsh digital clipping
	var n: int = samples.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: float = tanh(samples[i] * 1.12) * 0.94
		var iv: int = clampi(int(round(v * 32767.0)), -32767, 32767)
		data[i * 2] = iv & 0xFF
		data[i * 2 + 1] = (iv >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	return wav


# --- Symphonic Instrument Primitives ---
static func _add_bell(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	# Sparkling celesta / chime bell
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var env: float = minf(1.0, dt * 180.0) * exp(-dt * (4.4 / maxf(0.14, dur)))
		var w: float = sin(TAU * freq * dt) * 0.58 \
			+ sin(TAU * freq * 2.0 * dt) * 0.24 * exp(-dt * 6.5) \
			+ sin(TAU * freq * 3.008 * dt) * 0.14 * exp(-dt * 11.0) \
			+ sin(TAU * freq * 4.52 * dt) * 0.06 * exp(-dt * 18.0)
		buf[i] += w * env * amp


static func _add_cathedral_bell(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	# Monumental bronze cathedral bell (minor-third hum + strike + octave shimmer!)
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var atk: float = minf(1.0, dt * 240.0)
		var w: float = sin(TAU * freq * 0.5 * dt) * 0.34 * exp(-dt * 1.6) \
			+ sin(TAU * freq * dt) * 0.42 * exp(-dt * 2.5) \
			+ sin(TAU * freq * 1.189 * dt) * 0.18 * exp(-dt * 4.2) \
			+ sin(TAU * freq * 2.0 * dt) * 0.22 * exp(-dt * 5.0) \
			+ sin(TAU * freq * 2.756 * dt) * 0.12 * exp(-dt * 9.0)
		buf[i] += w * atk * amp


static func _add_choir(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	# Lush detuned celestial choir / string pad (3-voice chorus + airy formant harmonics)
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var atk: float = minf(1.0, dt / maxf(0.08, dur * 0.26))
		var rel: float = clampf((dur - dt) / maxf(0.12, dur * 0.36), 0.0, 1.0)
		var env: float = atk * atk * rel
		var vib: float = 1.0 + sin(TAU * 4.8 * dt) * 0.0055
		var f: float = freq * vib
		var w: float = (sin(TAU * f * dt) + sin(TAU * f * 1.0045 * dt) + sin(TAU * f * 0.9955 * dt)) * 0.24 \
			+ sin(TAU * f * 2.0 * dt) * 0.18 \
			+ sin(TAU * f * 3.0 * dt) * 0.11 \
			+ sin(TAU * f * 4.0 * dt) * 0.05
		buf[i] += w * env * amp


static func _add_brass(buf: PackedFloat32Array, t0: float, freq: float, dur: float, amp: float) -> void:
	# Heroic orchestral French horn / trumpet ensemble (detuned + warm brass bite)
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var atk: float = minf(1.0, dt * 22.0)
		var rel: float = clampf((dur - dt) / maxf(0.10, dur * 0.34), 0.0, 1.0)
		var env: float = atk * rel
		var bite: float = 0.65 + 0.35 * minf(1.0, dt * 8.0)
		var vib: float = 1.0 + sin(TAU * 5.4 * dt) * 0.0045
		var f: float = freq * vib
		var w: float = (sin(TAU * f * dt) + sin(TAU * f * 1.0032 * dt)) * 0.27 \
			+ sin(TAU * f * 2.0 * dt) * 0.26 * bite \
			+ sin(TAU * f * 3.0 * dt) * 0.15 * bite \
			+ sin(TAU * f * 4.0 * dt) * 0.09 * bite \
			+ sin(TAU * f * 5.0 * dt) * 0.04 * bite
		buf[i] += w * env * amp


static func _add_timpani(buf: PackedFloat32Array, t0: float, f_start: float, f_end: float, dur: float, amp: float) -> void:
	# Deep orchestral timpani / cosmic sub-impact boom
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int((t0 + dur) * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	var ph: float = 0.0
	for i in range(i0, i1):
		var dt: float = float(i - i0) * inv_sr
		var frac: float = clampf(dt / maxf(0.01, dur), 0.0, 1.0)
		var freq: float = lerpf(f_start, f_end, pow(frac, 0.38))
		ph += TAU * freq * inv_sr
		var env: float = minf(1.0, dt * 220.0) * exp(-dt * (4.6 / maxf(0.12, dur)))
		var w: float = sin(ph) * 0.72 + sin(ph * 1.50) * 0.18 * exp(-dt * 9.0) + sin(ph * 2.0) * 0.14
		buf[i] += w * env * amp


static func _add_cymbal_swell(buf: PackedFloat32Array, t0: float, peak_t: float, end_t: float, amp: float) -> void:
	var n: int = buf.size()
	var i0: int = clampi(int(t0 * SR), 0, n - 1)
	var i1: int = clampi(int(end_t * SR), 0, n)
	var inv_sr: float = 1.0 / float(SR)
	var rng: int = 31415926
	var prev: float = 0.0
	for i in range(i0, i1):
		var t: float = float(i) * inv_sr
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		var hp: float = noise - prev * 0.78
		prev = noise
		var env: float = 0.0
		if t < peak_t:
			var f: float = clampf((t - t0) / maxf(0.02, peak_t - t0), 0.0, 1.0)
			env = f * f * f
		else:
			var f2: float = clampf((t - peak_t) / maxf(0.05, end_t - peak_t), 0.0, 1.0)
			env = exp(-f2 * 4.2)
		buf[i] += hp * env * amp


# ==============================================================================
# GRAND DESTINY SOUND EFFECTS
# ==============================================================================
static func _synth_summon_whoosh() -> AudioStreamWAV:
	# 宇宙の幕開け：深淵のパイプオルガン・聖堂合唱・天空ハープの螺旋降臨
	var dur: float = 1.05
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	var ph: float = 0.0
	var rng: int = 1234567
	var lp: float = 0.0
	for i in range(buf.size()):
		var t: float = float(i) / float(SR)
		var frac: float = t / dur
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		lp += (noise - lp) * lerpf(0.02, 0.34, frac)
		var sw_f: float = lerpf(110.0, 980.0, pow(frac, 1.7))
		ph += TAU * sw_f / float(SR)
		buf[i] = (lp * 0.28 + sin(ph) * 0.16) * sin(frac * PI)
	# Deep cosmic bass organ + celestial choir swell
	_add_choir(buf, 0.0, 130.81, 0.95, 0.32)
	_add_choir(buf, 0.04, 196.00, 0.90, 0.24)
	_add_choir(buf, 0.08, 261.63, 0.85, 0.22)
	_add_choir(buf, 0.14, 392.00, 0.78, 0.18)
	# Descending celestial harp cascade
	var harp: Array = [1567.98, 1318.51, 1046.50, 783.99, 659.25, 523.25, 783.99, 1046.50]
	for k in range(harp.size()):
		_add_bell(buf, 0.03 + float(k) * 0.068, float(harp[k]), 0.50, 0.15)
	_add_timpani(buf, 0.0, 95.0, 42.0, 0.50, 0.34)
	return _make_wav(buf, 0.38)


static func _synth_slam_impact() -> AudioStreamWAV:
	# 運命の着地：重厚な大太鼓＋大聖堂の青銅鐘一打！
	var dur: float = 0.95
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 175.0, 30.0, 0.55, 0.78)
	_add_cathedral_bell(buf, 0.01, 261.63, 0.90, 0.42)
	_add_bell(buf, 0.02, 1046.50, 0.55, 0.18)
	_add_cymbal_swell(buf, 0.0, 0.02, 0.42, 0.22)
	return _make_wav(buf, 0.40)


static func _synth_charge_riser() -> AudioStreamWAV:
	# 運命の鼓動とクレッシェンド：加速するティンパニ連打＋壮大な弦楽＆合唱上昇！
	var dur: float = 1.05
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(buf.size()):
		var t: float = float(i) / float(SR)
		var frac: float = t / dur
		var f1: float = lerpf(196.0, 784.0, pow(frac, 1.45))
		var f2: float = f1 * 1.498
		ph1 += TAU * f1 / float(SR)
		ph2 += TAU * f2 / float(SR)
		var env: float = pow(frac, 0.7) * (1.0 - maxf(0.0, (frac - 0.92) / 0.08))
		buf[i] = (sin(ph1) * 0.20 + sin(ph2) * 0.14) * env
	# Accelerating orchestral timpani roll!
	var hits: Array = [0.02, 0.26, 0.46, 0.62, 0.74, 0.84, 0.92, 0.98]
	for k in range(hits.size()):
		var amp_h: float = lerpf(0.32, 0.62, float(k) / float(hits.size()))
		_add_timpani(buf, float(hits[k]), 88.0 + float(k) * 8.0, 38.0, 0.20, amp_h)
	# Rising choir chord
	_add_choir(buf, 0.05, 261.63, 0.95, 0.22)
	_add_choir(buf, 0.25, 329.63, 0.78, 0.22)
	_add_choir(buf, 0.48, 392.00, 0.56, 0.24)
	_add_cymbal_swell(buf, 0.15, 0.98, 1.05, 0.26)
	return _make_wav(buf, 0.36)


static func _synth_crack_snap() -> AudioStreamWAV:
	# 殻の亀裂＆雷光スパーク：鋭い破砕＋響き渡る水晶チャイム＋低音ショック
	var dur: float = 0.58
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	var rng: int = 9876543
	for i in range(buf.size()):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		var snap: float = noise * exp(-t * 42.0) * 0.58
		var zap: float = sin(TAU * lerpf(2600.0, 620.0, t / dur) * t) * exp(-t * 14.0) * 0.26
		buf[i] = snap + zap
	_add_timpani(buf, 0.0, 140.0, 42.0, 0.34, 0.48)
	_add_bell(buf, 0.01, 1567.98, 0.44, 0.22)
	_add_bell(buf, 0.05, 2093.00, 0.46, 0.20)
	_add_bell(buf, 0.09, 2637.02, 0.42, 0.16)
	return _make_wav(buf, 0.35)


static func _synth_gold_upgrade() -> AudioStreamWAV:
	# ★4以上 激熱フェイクアウト黄金昇格：衝撃ドロップ→栄光の金管和音＋大聖堂鐘＋ハープ滝！
	var dur: float = 1.35
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 165.0, 32.0, 0.48, 0.72)
	_add_cathedral_bell(buf, 0.02, 293.66, 1.25, 0.38)
	_add_cymbal_swell(buf, 0.0, 0.04, 0.65, 0.26)
	# Sweeping golden harp glissando
	var arp: Array = [587.33, 739.99, 880.0, 1174.66, 1318.51, 1479.98, 1760.0, 2349.32, 2959.96]
	for k in range(arp.size()):
		_add_bell(buf, 0.05 + float(k) * 0.048, float(arp[k]), 0.72, 0.18)
	# Soaring D-major orchestral horn & choir swell
	_add_brass(buf, 0.10, 293.66, 1.15, 0.26)
	_add_brass(buf, 0.14, 440.00, 1.10, 0.24)
	_add_brass(buf, 0.18, 587.33, 1.06, 0.24)
	_add_choir(buf, 0.14, 369.99, 1.10, 0.22)
	_add_choir(buf, 0.18, 587.33, 1.06, 0.20)
	return _make_wav(buf, 0.42)


static func _synth_prism_shatter() -> AudioStreamWAV:
	# ★5限定 世界の凍結＆創世破砕：宇宙的サブベース・クリスタル大破砕・荘厳な天界合唱！
	var dur: float = 1.45
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	var rng: int = 7777771
	for i in range(int(0.55 * SR)):
		var t: float = float(i) / float(SR)
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var noise: float = (float(rng) / 1073741824.0) - 1.0
		buf[i] = noise * exp(-t * 11.0) * 0.48
	# Earth-shattering double sub-nova drop
	_add_timpani(buf, 0.0, 210.0, 24.0, 0.75, 0.85)
	_add_cathedral_bell(buf, 0.02, 130.81, 1.38, 0.44)
	_add_cathedral_bell(buf, 0.06, 261.63, 1.32, 0.36)
	# Shattering crystal glass harmonics
	var shards: Array = [1567.98, 1975.53, 2093.0, 2637.02, 3135.96, 1760.0, 2349.32, 3520.0, 2959.96]
	for k in range(shards.size()):
		_add_bell(buf, 0.01 + float(k) * 0.036, float(shards[k]), 0.68, 0.15)
	# Suspended celestial choir chord emerging from the shattered void
	_add_choir(buf, 0.18, 261.63, 1.22, 0.26)
	_add_choir(buf, 0.22, 392.00, 1.18, 0.24)
	_add_choir(buf, 0.26, 493.88, 1.14, 0.22)
	_add_choir(buf, 0.30, 587.33, 1.10, 0.20)
	return _make_wav(buf, 0.46)


static func _synth_destiny_awake() -> AudioStreamWAV:
	# ★5限定 ひつぜんせい覚醒：聖堂の大鐘連打＋フル合唱＋勝利の金管クレッシェンド！
	var dur: float = 1.55
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_cathedral_bell(buf, 0.0, 261.63, 1.45, 0.40)
	_add_cathedral_bell(buf, 0.28, 329.63, 1.20, 0.36)
	_add_cathedral_bell(buf, 0.56, 392.00, 0.96, 0.36)
	_add_brass(buf, 0.04, 261.63, 1.42, 0.26)
	_add_brass(buf, 0.08, 392.00, 1.38, 0.24)
	_add_brass(buf, 0.28, 523.25, 1.18, 0.26)
	_add_brass(buf, 0.56, 659.25, 0.92, 0.26)
	_add_choir(buf, 0.02, 523.25, 1.48, 0.24)
	_add_choir(buf, 0.10, 783.99, 1.40, 0.20)
	_add_cymbal_swell(buf, 0.45, 1.42, 1.55, 0.34)
	var arp: Array = [1046.5, 1174.66, 1318.51, 1567.98, 1760.0, 1975.53, 2093.0, 2637.02]
	for k in range(arp.size()):
		_add_bell(buf, 0.12 + float(k) * 0.11, float(arp[k]), 0.62, 0.15)
	return _make_wav(buf, 0.44)


static func _synth_split_burst() -> AudioStreamWAV:
	# 孵化の大破裂：大音響の殻破砕＋シンバル爆発＋上昇閃光
	var dur: float = 0.78
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 185.0, 34.0, 0.52, 0.72)
	_add_cymbal_swell(buf, 0.0, 0.04, 0.72, 0.38)
	var notes: Array = [1046.5, 1318.5, 1567.98, 2093.0, 2637.02]
	for k in range(notes.size()):
		_add_bell(buf, 0.01 + float(k) * 0.04, float(notes[k]), 0.52, 0.18)
	return _make_wav(buf, 0.38)


static func _synth_burst_3() -> AudioStreamWAV:
	# ★3 孵化誕生：温かな弦楽パッド＋輝くセレスタ和音
	var dur: float = 1.25
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 130.0, 48.0, 0.32, 0.44)
	_add_choir(buf, 0.02, 261.63, 1.15, 0.24)
	_add_choir(buf, 0.06, 392.00, 1.10, 0.20)
	var notes: Array = [523.25, 659.25, 783.99, 1046.50, 1318.51]
	for k in range(notes.size()):
		_add_bell(buf, float(k) * 0.055, float(notes[k]), 0.72, 0.24)
	return _make_wav(buf, 0.38)


static func _synth_burst_4() -> AudioStreamWAV:
	# ★4 黄金誕生：栄光の金管ファンファーレ＋聖堂鐘＋ハープ滝＋合唱余韻！
	var dur: float = 2.05
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 170.0, 36.0, 0.55, 0.68)
	_add_cathedral_bell(buf, 0.01, 293.66, 1.85, 0.36)
	_add_cymbal_swell(buf, 0.0, 0.03, 0.95, 0.30)
	# Heroic D-major fanfare motif: A4 -> D5 -> F#5 -> A5!
	_add_brass(buf, 0.04, 440.00, 0.24, 0.24)
	_add_brass(buf, 0.20, 587.33, 0.26, 0.26)
	_add_brass(buf, 0.38, 739.99, 1.50, 0.24)
	_add_brass(buf, 0.38, 293.66, 1.50, 0.26)
	_add_brass(buf, 0.40, 440.00, 1.48, 0.22)
	_add_brass(buf, 0.42, 880.00, 1.44, 0.20)
	_add_choir(buf, 0.32, 293.66, 1.62, 0.24)
	_add_choir(buf, 0.36, 587.33, 1.58, 0.22)
	var harp: Array = [587.33, 739.99, 880.0, 1174.66, 1479.98, 1760.0, 2349.32, 2959.96]
	for k in range(harp.size()):
		_add_bell(buf, 0.04 + float(k) * 0.068, float(harp[k]), 0.95, 0.17)
	return _make_wav(buf, 0.44)


static func _synth_burst_5() -> AudioStreamWAV:
	# ★5 極光創世シンフォニー（3.0秒）：ひとつの運命が誕生する圧巻のフルオーケストラ＋聖堂合唱＋大鐘！
	var dur: float = 3.05
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	# Supernova impact + orchestral cymbal crash + monumental cathedral bell
	_add_timpani(buf, 0.0, 200.0, 26.0, 0.85, 0.82)
	_add_timpani(buf, 0.72, 165.0, 30.0, 0.75, 0.68)
	_add_cymbal_swell(buf, 0.0, 0.04, 1.25, 0.38)
	_add_cathedral_bell(buf, 0.01, 261.63, 2.80, 0.42)
	_add_cathedral_bell(buf, 0.74, 523.25, 2.20, 0.32)

	# Heroic Destiny Fanfare Melody: G4 -> C5 -> D5 -> E5 -> G5 -> C6!!
	_add_brass(buf, 0.04, 392.00, 0.22, 0.26)
	_add_brass(buf, 0.20, 523.25, 0.22, 0.28)
	_add_brass(buf, 0.36, 587.33, 0.20, 0.28)
	_add_brass(buf, 0.52, 659.25, 0.24, 0.28)
	_add_brass(buf, 0.72, 783.99, 0.30, 0.30)

	# Grand Sustained Creation Symphony Chord (Pipe Organ + Full Brass + Celestial Choir!)
	_add_choir(buf, 0.02, 130.81, 2.90, 0.30)  # Deep C3 organ/choir foundation
	_add_choir(buf, 0.70, 196.00, 2.25, 0.24)  # G3
	_add_choir(buf, 0.72, 261.63, 2.22, 0.26)  # C4
	_add_choir(buf, 0.74, 329.63, 2.20, 0.24)  # E4
	_add_choir(buf, 0.76, 523.25, 2.18, 0.24)  # C5
	_add_choir(buf, 0.80, 783.99, 2.12, 0.18)  # G5

	_add_brass(buf, 0.92, 261.63, 1.95, 0.26)  # C4
	_add_brass(buf, 0.92, 392.00, 1.95, 0.24)  # G4
	_add_brass(buf, 0.94, 523.25, 1.92, 0.26)  # C5
	_add_brass(buf, 0.96, 659.25, 1.90, 0.24)  # E5
	_add_brass(buf, 0.98, 987.77, 1.85, 0.14)  # B5 (ethereal maj7 shimmer)
	_add_brass(buf, 1.00, 1046.50, 1.85, 0.22) # C6 soaring high trumpet!

	# Cascading rainbow celesta starlight waterfall
	var bells: Array = [1046.5, 1174.66, 1318.51, 1567.98, 1975.53, 2093.0, 2349.32, 2637.02, 3135.96, 2093.0, 2637.02, 3135.96, 4186.0]
	for k in range(bells.size()):
		_add_bell(buf, 0.08 + float(k) * 0.11, float(bells[k]), 1.15, 0.13)
	return _make_wav(buf, 0.48)


static func _synth_card_pop(is_rare: bool) -> AudioStreamWAV:
	var dur: float = 0.44 if is_rare else 0.22
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	if is_rare:
		_add_timpani(buf, 0.0, 130.0, 52.0, 0.18, 0.34)
		_add_bell(buf, 0.0, 1174.66, 0.38, 0.28)
		_add_bell(buf, 0.04, 1760.00, 0.36, 0.26)
		_add_bell(buf, 0.08, 2349.32, 0.34, 0.24)
	else:
		_add_bell(buf, 0.0, 880.0, 0.18, 0.22)
		_add_bell(buf, 0.025, 1318.5, 0.16, 0.16)
	return _make_wav(buf, 0.24)


static func _synth_lb_up() -> AudioStreamWAV:
	# 凸（運命の重なり）覚醒和音：大鐘＋金管＋上昇ハープ＋聖堂合唱！
	var dur: float = 1.65
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(int(dur * SR))
	_add_timpani(buf, 0.0, 150.0, 44.0, 0.40, 0.52)
	_add_cathedral_bell(buf, 0.01, 392.00, 1.50, 0.34)
	var notes: Array = [783.99, 987.77, 1174.66, 1567.98, 1975.53, 2349.32, 3135.96]
	for k in range(notes.size()):
		_add_bell(buf, float(k) * 0.062, float(notes[k]), 0.85, 0.20)
	_add_brass(buf, 0.22, 392.00, 1.25, 0.24)
	_add_brass(buf, 0.26, 493.88, 1.20, 0.22)
	_add_brass(buf, 0.30, 587.33, 1.15, 0.22)
	_add_choir(buf, 0.24, 392.00, 1.32, 0.22)
	_add_choir(buf, 0.28, 783.99, 1.26, 0.18)
	return _make_wav(buf, 0.44)
