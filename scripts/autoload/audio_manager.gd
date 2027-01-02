extends Node

## Autoload: AudioManager
## Plays BGM and SE by asset ID from res://audio/bgm/<id>.ogg and res://audio/se/<id>.ogg.
## Gracefully stays silent when audio files are not yet placed, so OGG assets can be
## dropped in later without code changes.

var bgm_player: AudioStreamPlayer
var se_players: Array[AudioStreamPlayer] = []
const MAX_SE_PLAYERS = 8

var current_bgm_id: String = ""
var current_bgm_source: String = ""
var bgm_volume: float = 0.8
var se_volume: float = 0.8
var _stream_cache: Dictionary = {}
var _bgm_file_index: Dictionary = {} # lower_key ("bgm_title.mp3") -> exact path


# 幕間うぶすな：Gemini の曲・効果音が とどくまでの 代わり
const SE_FALLBACK: Dictionary = {
	"se_ubusuna_bell": "se_save", "se_cradle_rock": "se_box_push", "se_garapon": "se_pot_open", "se_stamp": "se_ok",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	add_child(bgm_player)
	for i in range(MAX_SE_PLAYERS):
		var p = AudioStreamPlayer.new()
		p.name = "SEPlayer_%d" % i
		add_child(p)
		se_players.append(p)
	_scan_bgm_dirs()
	_apply_volumes()


func _scan_bgm_dirs() -> void:
	_bgm_file_index.clear()
	# Scan res://audio/bgm first, then user://bgm (user:// overrides res://)
	for base_dir in ["res://audio/bgm", "user://bgm"]:
		var dir = DirAccess.open(base_dir)
		if dir == null:
			continue
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var clean: String = fname
				# In exported Android APK, imported files appear as "<name>.mp3.import" or ".remap"
				if clean.ends_with(".import"):
					clean = clean.substr(0, clean.length() - 7)
				elif clean.ends_with(".remap"):
					clean = clean.substr(0, clean.length() - 6)
				var low: String = clean.to_lower()
				if low.ends_with(".mp3") or low.ends_with(".ogg") or low.ends_with(".wav"):
					var full_p: String = "%s/%s" % [base_dir, clean]
					var key: String = ("%s:%s" % ["user" if base_dir.begins_with("user://") else "res", low])
					_bgm_file_index[key] = full_p
			fname = dir.get_next()
		dir.list_dir_end()


func get_bgm_diagnostics() -> Dictionary:
	var res_mp3: int = 0
	var user_mp3: int = 0
	var res_ogg: int = 0
	for k in _bgm_file_index.keys():
		var ks: String = str(k)
		if ks.begins_with("res:") and ks.ends_with(".mp3"):
			res_mp3 += 1
		elif ks.begins_with("user:") and ks.ends_with(".mp3"):
			user_mp3 += 1
		elif ks.begins_with("res:") and ks.ends_with(".ogg"):
			res_ogg += 1
	return {
		"res_mp3": res_mp3,
		"user_mp3": user_mp3,
		"res_ogg": res_ogg,
		"source": current_bgm_source,
	}


func rescan_bgm() -> void:
	var prev_id: String = current_bgm_id
	var prev_src: String = current_bgm_source
	var was_playing: bool = bgm_player != null and bgm_player.playing
	_stream_cache.clear()
	_scan_bgm_dirs()
	if prev_id != "" and was_playing:
		var new_stream = _load_bgm_stream(prev_id)
		if new_stream != null and current_bgm_source != prev_src:
			current_bgm_id = ""
			play_bgm(prev_id)


func set_volumes(new_bgm: float, new_se: float) -> void:
	bgm_volume = clampf(new_bgm, 0.0, 1.0)
	se_volume = clampf(new_se, 0.0, 1.0)
	_apply_volumes()


func _apply_volumes() -> void:
	if bgm_player:
		bgm_player.volume_db = linear_to_db(bgm_volume) if bgm_volume > 0.001 else -80.0
	var se_db = linear_to_db(se_volume) if se_volume > 0.001 else -80.0
	for p in se_players:
		p.volume_db = se_db


func _load_audio(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	# 1. Try Godot ResourceLoader (works for imported .mp3 / .ogg inside Android APK .pck)
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res = ResourceLoader.load(path)
		if res is AudioStream:
			_stream_cache[path] = res
			return res
	# 2. Try raw FileAccess (works for user://bgm/*.mp3 and non-imported raw .mp3 in APK)
	if FileAccess.file_exists(path):
		var low: String = path.to_lower()
		if low.ends_with(".mp3"):
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
			if bytes.size() > 0:
				var mp3: AudioStreamMP3 = AudioStreamMP3.load_from_buffer(bytes)
				if mp3 == null:
					mp3 = AudioStreamMP3.new()
					mp3.data = bytes
				if mp3 != null:
					_stream_cache[path] = mp3
					return mp3
		elif low.ends_with(".ogg"):
			var ogg = AudioStreamOggVorbis.load_from_file(path)
			if ogg != null:
				_stream_cache[path] = ogg
				return ogg
	_stream_cache[path] = null
	return null


func _load_ogg(path: String) -> AudioStream:
	return _load_audio(path)


func _load_bgm_stream(asset_id: String) -> AudioStream:
	var aid_low: String = asset_id.to_lower()
	# 優先: mp3（user → res）→ ogg（user → res）→ wav。
	# 「データこうしん」で user://bgm に 入った 無音の 仮ファイル（1秒ほど）が、
	# あとから 置いた 本物の 曲より 先に 選ばれないように、仮ファイルは あとまわしに する。
	var lookup_order: Array = [
		["user", "%s.mp3" % aid_low, "user://bgm/%s.mp3" % asset_id],
		["res", "%s.mp3" % aid_low, "res://audio/bgm/%s.mp3" % asset_id],
		["user", "%s.ogg" % aid_low, "user://bgm/%s.ogg" % asset_id],
		["res", "%s.ogg" % aid_low, "res://audio/bgm/%s.ogg" % asset_id],
		["res", "%s.wav" % aid_low, "res://audio/bgm/%s.wav" % asset_id],
	]
	var placeholder: AudioStream = null
	var placeholder_path: String = ""
	for item in lookup_order:
		var idx_key: String = "%s:%s" % [item[0], item[1]]
		var target_path: String = str(_bgm_file_index.get(idx_key, item[2]))
		var s = _load_audio(target_path)
		if s == null:
			continue
		if s.get_length() > 0.0 and s.get_length() < 2.0:
			# 無音の 仮ファイル。ほかに 本物が なければ これを 使う
			if placeholder == null:
				placeholder = s
				placeholder_path = target_path
			continue
		current_bgm_source = target_path
		return s
	current_bgm_source = placeholder_path
	return placeholder


func play_bgm(asset_id: String, loop: bool = true) -> void:
	if asset_id == "":
		stop_bgm()
		return
	if current_bgm_id == asset_id and bgm_player.playing:
		if Game != null and Game.has_method("mark_bgm_heard"):
			Game.mark_bgm_heard(asset_id)
		return
	current_bgm_id = asset_id
	var stream = _load_bgm_stream(asset_id)
	if stream == null:
		bgm_player.stop()
		return
	if Game != null and Game.has_method("mark_bgm_heard"):
		Game.mark_bgm_heard(asset_id)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop
	bgm_player.stream = stream
	var target_db = linear_to_db(bgm_volume) if bgm_volume > 0.001 else -80.0
	bgm_player.volume_db = maxf(-42.0, target_db - 22.0) if bgm_volume > 0.001 else -80.0
	bgm_player.play()
	if bgm_volume > 0.001:
		var tw = create_tween()
		tw.tween_property(bgm_player, "volume_db", target_db, 0.45)


func stop_bgm() -> void:
	current_bgm_id = ""
	if bgm_player:
		bgm_player.stop()


func play_se(asset_id: String) -> void:
	play_se_varied(asset_id, 0.0, 1.0)


func play_se_varied(asset_id: String, pitch_var: float = 0.06, vol_mult: float = 1.0) -> void:
	if asset_id == "" or se_volume <= 0.001:
		return
	var user_se: String = "user://se/%s.ogg" % asset_id
	var path: String = user_se if FileAccess.file_exists(user_se) else ("res://audio/se/%s.ogg" % asset_id)
	var stream = _load_audio(path)
	if stream == null and SE_FALLBACK.has(asset_id):
		stream = _load_audio("res://audio/se/%s.ogg" % str(SE_FALLBACK[asset_id]))
	if stream == null:
		return
	var target: AudioStreamPlayer = se_players[0]
	for p in se_players:
		if not p.playing:
			target = p
			break
	target.stream = stream
	target.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var) if pitch_var > 0.0 else 1.0
	var v = clampf(se_volume * vol_mult, 0.001, 1.5)
	target.volume_db = linear_to_db(v)
	target.play()


func play_uta_se(uta_id: String, genre: String = "") -> void:
	var specific = "se_uta_%s" % uta_id
	if _load_audio("res://audio/se/%s.ogg" % specific) != null:
		play_se(specific)
		return
	if genre != "":
		var genre_key = "se_uta_genre_%s" % genre
		if _load_audio("res://audio/se/%s.ogg" % genre_key) != null:
			play_se(genre_key)
			return
	play_se("se_thread")


func get_bgm_for_map(map_id: String) -> String:
	match map_id:
		"m00_hakoniwa":
			return "bgm_hakoniwa"
		"m50_hakoniwa_end":
			return "bgm_m50_hakoniwa_end"
		"m10_meadow":
			return "bgm_ch1"
		"m11_web":
			return "bgm_ch1_web"
		"m12_windfarm":
			return "bgm_m12_windfarm"
		"m13_greenhouse":
			return "bgm_m13_greenhouse"
		"m14_church":
			return "bgm_m14_church"
		"m15_sanctuary":
			return "bgm_boss_sanba"
		"m20_dovecote_1f":
			return "bgm_ch2"
		"m20_dovecote_2f":
			return "bgm_ch2"
		"m21_hell":
			return "bgm_ch2_hell"
		"m21_hell_under":
			return "bgm_m21_hell_under"
		"m21_hell_cockpit":
			return "bgm_m21_hell_cockpit"
		"m22_belltower":
			return "bgm_m22_belltower"
		"m30_gate":
			return "bgm_ch3"
		"m31_corridor":
			return "bgm_ch3_corridor"
		"m32_throne":
			return "bgm_m32_throne"
		"m33_observatory":
			return "bgm_m33_observatory"
		"m40_shore":
			return "bgm_ch4_shore"
		"m41_lighthouse":
			return "bgm_m41_lighthouse"
		"m42_sunken_choir":
			return "bgm_m42_sunken_choir"
		"m43_cage_rim":
			return "bgm_ch4_rim"
		"m60_sunanosoko":
			return "bgm_ch5_sand"
		"m70_kouhaku":
			return "bgm_kouhaku_wittgenstein"
		"m61_cheese":
			return "bgm_m61_cheese"
		"m62_roulettenburg":
			return "bgm_m62_roulettenburg"
		"m23_thames":
			return "bgm_m23_thames"
		"m24_genzai":
			return "bgm_m24_genzai"
		"m25_kasou":
			return "bgm_boss_tenkyu_nabe"
		"m26_kitachousen":
			return "bgm_kouhaku_wittgenstein"
		"m90_babel":
			return "bgm_m90_babel"
		"m34_neither":
			return "bgm_m34_neither"
		"m35_kara":
			return "bgm_m35_kara"
		"m80_ubusuna":
			return "bgm_m80_night" if Game.is_night else "bgm_m80_morning"
		"m81_tokoyoru":
			return "bgm_m81_tokoyoru"
		"m82_kujibiki":
			return "bgm_m82_kujibiki"
		_:
			return "bgm_ch1"
