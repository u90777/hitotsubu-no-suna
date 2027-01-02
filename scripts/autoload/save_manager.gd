extends Node

## Autoload: SaveManager
## Manages 3 manual save slots (user://save_1.json .. save_3.json),
## chapter-start autosave (user://autosave.json), Android suspend save (user://suspend.json),
## and settings (user://settings.json).

const SLOT_COUNT = 3
const AUTOSAVE_PATH = "user://autosave.json"
const SUSPEND_PATH = "user://suspend.json"
const SETTINGS_PATH = "user://settings.json"


func slot_path(slot: int) -> String:
	if slot == 0:
		return AUTOSAVE_PATH
	if slot == -1:
		return SUSPEND_PATH
	return "user://save_%d.json" % clampi(slot, 1, SLOT_COUNT)


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func has_any_save() -> bool:
	if has_slot(-1) or has_slot(0):
		return true
	for i in range(1, SLOT_COUNT + 1):
		if has_slot(i):
			return true
	return false


func save_slot(slot: int) -> bool:
	var data = Game.to_save_dict()
	var path = slot_path(slot)
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: Cannot write " + path)
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	if slot >= 0:
		Game.last_used_slot = slot
	if slot >= 1:
		AudioManager.play_se("se_save")
	return true


func save_autosave() -> bool:
	return save_slot(0)


func save_suspend() -> bool:
	return save_slot(-1)


func clear_suspend() -> void:
	if FileAccess.file_exists(SUSPEND_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SUSPEND_PATH))


func load_slot_meta(slot: int) -> Dictionary:
	var path = slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	return {
		"slot": slot,
		"saved_at": str(parsed.get("saved_at", "")),
		"chapter": int(parsed.get("chapter", 0)),
		"map_id": str(parsed.get("map_id", "")),
		"hero_name": str(parsed.get("hero_name", "ベニ")),
		"lv": int(parsed.get("party", [{"lv": 1}])[0].get("lv", 1)) if parsed.get("party", []).size() > 0 else 1,
		"play_seconds": int(parsed.get("play_seconds", 0)),
	}


func load_slot(slot: int) -> bool:
	var path = slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	Game.from_save_dict(parsed)
	if slot >= 0:
		Game.last_used_slot = slot
	if slot == -1:
		clear_suspend()
	return true


func load_last_save() -> bool:
	if has_slot(Game.last_used_slot):
		return load_slot(Game.last_used_slot)
	for s in [1, 2, 3, 0]:
		if has_slot(s):
			return load_slot(s)
	return false


func save_settings() -> void:
	var f = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(Game.settings, "  "))
	f.close()


const CLEAR_META_PATH = "user://clear_meta.json"


func save_clear_meta() -> void:
	var meta = {
		"cleared": true,
		"equips": Game.get_owned_equips(),
		"zukan_enemies_defeated": Game.zukan_enemies_defeated.duplicate(true),
		"zukan_enemies_scanned": Game.zukan_enemies_scanned.duplicate(true),
		"zukan_skills_learned": Game.zukan_skills_learned.duplicate(true),
		"clear_count": int(load_clear_meta().get("clear_count", 0)) + 1,
	}
	var f = FileAccess.open(CLEAR_META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta, "  "))
		f.close()


func load_clear_meta() -> Dictionary:
	if not FileAccess.file_exists(CLEAR_META_PATH):
		return {}
	var f = FileAccess.open(CLEAR_META_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


func has_cleared_game() -> bool:
	return bool(load_clear_meta().get("cleared", false))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in parsed.keys():
			if k == "keybinds" and parsed[k] is Dictionary:
				for bk in parsed[k].keys():
					Game.settings["keybinds"][bk] = int(parsed[k][bk])
			else:
				Game.settings[k] = parsed[k]
	if not bool(Game.settings.get("auto_battle_unlocked", false)):
		Game.settings["auto_battle"] = false


func get_map_display_name(mid: String) -> String:
	match mid:
		"m00_hakoniwa": return "はこにわ"
		"m10_meadow": return "野の花の草原"
		"m11_web": return "糸の作業場"
		"m12_windfarm": return "風車の丘"
		"m13_greenhouse": return "ガラスの温室"
		"m14_church": return "崩れた教会"
		"m15_sanctuary": return "運命の選択"
		"m20_dovecote_1f": return "ふるえる鳩舎 1階"
		"m20_dovecote_2f": return "ふるえる鳩舎 2階"
		"m21_hell": return "地獄の底"
		"m21_hell_under": return "地獄の底・床下"
		"m21_hell_cockpit": return "闘鶏場「のぼる日 座」"
		"m22_belltower": return "さびた鐘楼"
		"m30_gate": return "天国の門"
		"m31_corridor": return "またたく回廊"
		"m32_throne": return "疑いの玉座"
		"m33_observatory": return "まばたきの天文台"
		"m40_shore": return "天の岸辺"
		"m41_lighthouse": return "果ての灯台"
		"m42_sunken_choir": return "沈んだ聖歌隊の島"
		"m43_cage_rim": return "鳥籠のふち"
		"m50_hakoniwa_end": return "はこにわ（終）"
		"m60_sunanosoko": return "砂粒のなかの世界"
		"m23_thames": return "テムズ川"
		"m24_genzai": return "原罪の落ちる川"
		"m25_kasou": return "火葬場"
		"m26_kitachousen": return "北朝鮮（革命法学広場）"
		"m90_babel": return load("res://scripts/events/babel_events.gd").display_name()
		"m34_neither": return "天国でも地獄でもない場所"
		"m35_kara": return "ひびわれた殻の台所"
		"m61_cheese": return "戦争と狂気の王国〜チーズ味〜"
		"m62_roulettenburg": return "ルーレッテンブルク"
		"m70_kouhaku": return "紅白歌合戦会場"
		"m80_ubusuna": return "うぶすなの町"
		"m81_tokoyoru": return "とこよるの根"
		"m82_kujibiki": return "くじびき堂"
		_: return mid


func format_play_time(secs: int) -> String:
	var h = int(floor(float(secs) / 3600.0))
	var m = int(floor(float(secs % 3600) / 60.0))
	var s = secs % 60
	return "%02d:%02d:%02d" % [h, m, s]
