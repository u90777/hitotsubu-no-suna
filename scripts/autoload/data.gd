extends Node

## Autoload: Data
## Loads all 21 authoritative JSON files from res://data/ (plus res://data/dialogue.json)
## and exposes ID-indexed dictionaries and lookup helpers.

var characters: Dictionary = {}
var characters_order: Array = []
var kanjou: Dictionary = {}
var kanjou_list: Array = []
var uta: Dictionary = {}
var uta_list: Array = []
var skill_rules: Dictionary = {}
var enemies: Dictionary = {}
var enemies_list: Array = []
var encounters: Dictionary = {}
var items: Dictionary = {}
var items_list: Array = []
var shop: Dictionary = {}
var equipment: Dictionary = {}
var equipment_list: Array = []
var equipment_rules: Dictionary = {}
var equipment_set_bonuses: Array = []
var statuses: Dictionary = {}
var statuses_list: Array = []
var elements: Dictionary = {}
var elements_list: Array = []
var element_affinity: Dictionary = {}
var growth: Dictionary = {}
var battle_constants: Dictionary = {}
var enemy_skill_rules: Dictionary = {}
var poem_lines: Dictionary = {}
var poem_lines_list: Array = []
var nonsense_signs: Dictionary = {}
var nonsense_signs_list: Array = []
var sign_39: Dictionary = {}
var subevents: Dictionary = {}
var subevents_list: Array = []
var maps_meta: Dictionary = {}
var maps: Dictionary = {}
var books: Dictionary = {}
var books_list: Array = []
var oddities: Dictionary = {}
var oddities_list: Array = []
var treadmills: Dictionary = {}
var dialogue: Dictionary = {}

var loaded_ok: bool = false

# Spatial lookup caches: map_id -> Dictionary("x,y" -> data)
var poems_by_map_pos: Dictionary = {}
var signs_by_map_pos: Dictionary = {}
var books_by_map_pos: Dictionary = {}
var oddities_by_map_pos: Dictionary = {}
var treadmills_by_map_pos: Dictionary = {}


func _ready() -> void:
	load_all()


func _read_json(path: String) -> Variant:
	if path.begins_with("res://data/"):
		var ov_path: String = "user://data/" + path.substr(11)
		if FileAccess.file_exists(ov_path):
			var ov_f = FileAccess.open(ov_path, FileAccess.READ)
			if ov_f != null:
				var ov_txt = ov_f.get_as_text()
				ov_f.close()
				var ov_parsed: Variant = JSON.parse_string(ov_txt)
				if ov_parsed != null:
					return ov_parsed
	if not FileAccess.file_exists(path):
		push_error("Data: Missing JSON file: " + path)
		return null
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Data: Cannot open JSON file: " + path)
		return null
	var txt = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed == null:
		push_error("Data: Failed to parse JSON file: " + path)
	return parsed


var _tex_override_cache: Dictionary = {}


func clear_tex_cache() -> void:
	_tex_override_cache.clear()


func has_tex(res_path: String) -> bool:
	if res_path.begins_with("res://"):
		var ov: String = "user://override/" + res_path.substr(6)
		if FileAccess.file_exists(ov):
			return true
	return ResourceLoader.exists(res_path)


func load_tex(res_path: String) -> Texture2D:
	if _tex_override_cache.has(res_path):
		return _tex_override_cache[res_path]
	if res_path.begins_with("res://"):
		var ov: String = "user://override/" + res_path.substr(6)
		if FileAccess.file_exists(ov):
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path(ov))
			if img == null or img.is_empty():
				img = Image.load_from_file(ov)
			if img == null or img.is_empty():
				var raw: PackedByteArray = FileAccess.get_file_as_bytes(ov)
				if raw.size() > 0:
					var tmp_img: Image = Image.new()
					var low_ov: String = ov.to_lower()
					var err_img: int = ERR_INVALID_DATA
					if low_ov.ends_with(".png"):
						err_img = tmp_img.load_png_from_buffer(raw)
					elif low_ov.ends_with(".jpg") or low_ov.ends_with(".jpeg"):
						err_img = tmp_img.load_jpg_from_buffer(raw)
					if err_img == OK and not tmp_img.is_empty():
						img = tmp_img
			if img != null and not img.is_empty():
				var itex: ImageTexture = ImageTexture.create_from_image(img)
				_tex_override_cache[res_path] = itex
				return itex
	if ResourceLoader.exists(res_path):
		var res = ResourceLoader.load(res_path)
		if res is Texture2D:
			_tex_override_cache[res_path] = res
			return res
	return null


func reload_all() -> void:
	clear_tex_cache()
	load_all()


func load_all() -> void:
	# 1. characters.json
	var raw_chars: Variant = _read_json("res://data/characters.json")
	if raw_chars is Array:
		characters.clear()
		characters_order.clear()
		for c in raw_chars:
			characters[c["id"]] = c
			characters_order.append(c["id"])

	# 2. kanjou.json
	var raw_kanjou: Variant = _read_json("res://data/kanjou.json")
	if raw_kanjou is Array:
		kanjou.clear()
		kanjou_list = raw_kanjou
		for k in raw_kanjou:
			kanjou[k["id"]] = k

	# 3. uta.json
	var raw_uta: Variant = _read_json("res://data/uta.json")
	if raw_uta is Array:
		uta.clear()
		uta_list = raw_uta
		for u in raw_uta:
			uta[u["id"]] = u

	# 4. skill_rules.json
	var raw_sr: Variant = _read_json("res://data/skill_rules.json")
	if raw_sr is Dictionary:
		skill_rules = raw_sr

	# 5. enemies.json
	var raw_ene: Variant = _read_json("res://data/enemies.json")
	if raw_ene is Array:
		enemies.clear()
		enemies_list = raw_ene
		for e in raw_ene:
			enemies[e["id"]] = e

	# 6. encounters.json
	var raw_enc: Variant = _read_json("res://data/encounters.json")
	if raw_enc is Dictionary:
		encounters = raw_enc.get("tables", {})

	# 7. items.json
	var raw_items: Variant = _read_json("res://data/items.json")
	if raw_items is Array:
		items.clear()
		items_list = raw_items
		for it in raw_items:
			items[it["id"]] = it

	# 8. shop.json
	var raw_shop: Variant = _read_json("res://data/shop.json")
	if raw_shop is Dictionary:
		shop = raw_shop

	# 9. equipment.json
	var raw_eq: Variant = _read_json("res://data/equipment.json")
	if raw_eq is Dictionary:
		equipment.clear()
		equipment_rules = raw_eq.get("rules", {})
		equipment_set_bonuses = raw_eq.get("set_bonus", [])
		equipment_list = raw_eq.get("equipment", [])
		for eq in equipment_list:
			equipment[eq["id"]] = eq
		# Bonus replayability / completionist concepts
		var bonus_eqs = [
			{
				"id": "eq_fushigi_eye",
				"name": "ふしぎの眼",
				"desc": "いみのわからないもの19種を すべてみつけた 証。全能力+15%・会心+15・びろびろ獲得1.5倍",
				"line": "わからない ものを そのまま おぼえて おく こと。",
				"effect": {"hp": 0.15, "atk": 0.15, "def": 0.15, "spr": 0.15, "spd": 0.15, "luk": 0.15, "crit_add": 15, "birobiro_mult": 1.5}
			},
			{
				"id": "eq_komadori_crown",
				"name": "こまどりの王冠",
				"desc": "とりのすの試練「四つの手の連戦」制覇の 証。全能力+25%・毎ターンいのち8%回復・喜/哀の糸+1で開始",
				"line": "かごの なかでも、うたう ものは おうで ある。",
				"effect": {"hp": 0.25, "atk": 0.25, "def": 0.25, "spr": 0.25, "spd": 0.25, "luk": 0.25, "regen_ratio": 0.08, "thread_start_joy": 1, "thread_start_woe": 1}
			}
		]
		for beq in bonus_eqs:
			equipment[beq["id"]] = beq
			equipment_list.append(beq)

	# 10. statuses.json
	var raw_st: Variant = _read_json("res://data/statuses.json")
	if raw_st is Array:
		statuses.clear()
		statuses_list = raw_st
		for st in raw_st:
			statuses[st["id"]] = st

	# 11. elements.json
	var raw_el: Variant = _read_json("res://data/elements.json")
	if raw_el is Dictionary:
		elements.clear()
		elements_list = raw_el.get("elements", [])
		element_affinity = raw_el.get("affinity", {})
		for el in elements_list:
			elements[el["id"]] = el

	# 12. growth.json
	var raw_gr: Variant = _read_json("res://data/growth.json")
	if raw_gr is Dictionary:
		growth = raw_gr

	# 13. battle_constants.json
	var raw_bc: Variant = _read_json("res://data/battle_constants.json")
	if raw_bc is Dictionary:
		battle_constants = raw_bc

	# 14. enemy_skill_rules.json
	var raw_esr: Variant = _read_json("res://data/enemy_skill_rules.json")
	if raw_esr is Dictionary:
		enemy_skill_rules = raw_esr

	# 15. poem_lines.json
	var raw_poems: Variant = _read_json("res://data/poem_lines.json")
	if raw_poems is Dictionary:
		poem_lines.clear()
		poems_by_map_pos.clear()
		poem_lines_list = raw_poems.get("lines", [])
		for p in poem_lines_list:
			poem_lines[p["id"]] = p
			var mid: String = str(p.get("map", ""))
			var pos: Array = p.get("pos", [])
			if mid != "" and pos.size() == 2:
				if not poems_by_map_pos.has(mid):
					poems_by_map_pos[mid] = {}
				poems_by_map_pos[mid]["%d,%d" % [int(pos[0]), int(pos[1])]] = p

	# 16. nonsense_signs.json
	var raw_signs: Variant = _read_json("res://data/nonsense_signs.json")
	if raw_signs is Dictionary:
		nonsense_signs.clear()
		signs_by_map_pos.clear()
		nonsense_signs_list = raw_signs.get("signs", [])
		sign_39 = raw_signs.get("sign_39", {})
		for s in nonsense_signs_list:
			nonsense_signs[s["id"]] = s
			var mid: String = str(s.get("map", ""))
			var pos: Array = s.get("pos", [])
			if mid != "" and pos.size() == 2:
				if not signs_by_map_pos.has(mid):
					signs_by_map_pos[mid] = {}
				signs_by_map_pos[mid]["%d,%d" % [int(pos[0]), int(pos[1])]] = s

	# 17. subevents.json
	var raw_sub: Variant = _read_json("res://data/subevents.json")
	if raw_sub is Dictionary:
		subevents.clear()
		subevents_list = raw_sub.get("subevents", [])
		for sb in subevents_list:
			subevents[sb["id"]] = sb

	# 18. maps.json
	var raw_maps: Variant = _read_json("res://data/maps.json")
	if raw_maps is Dictionary:
		maps_meta = {
			"walkable": raw_maps.get("walkable", ""),
			"legend": raw_maps.get("legend", {})
		}
		maps = raw_maps.get("maps", {})

	# 19. books.json
	var raw_books: Variant = _read_json("res://data/books.json")
	if raw_books is Dictionary:
		books.clear()
		books_by_map_pos.clear()
		books_list = raw_books.get("books", [])
		for b in books_list:
			books[b["id"]] = b
			var mid: String = str(b.get("map", ""))
			var pos: Array = b.get("pos", [])
			if mid != "" and pos.size() == 2:
				if not books_by_map_pos.has(mid):
					books_by_map_pos[mid] = {}
				books_by_map_pos[mid]["%d,%d" % [int(pos[0]), int(pos[1])]] = b

	# 20. oddities.json
	var raw_odd: Variant = _read_json("res://data/oddities.json")
	if raw_odd is Dictionary:
		oddities.clear()
		oddities_by_map_pos.clear()
		oddities_list = raw_odd.get("oddities", [])
		for o in oddities_list:
			oddities[o["id"]] = o
			var mid: String = str(o.get("map", ""))
			var pos: Array = o.get("pos", [])
			if mid != "" and pos.size() == 2:
				if not oddities_by_map_pos.has(mid):
					oddities_by_map_pos[mid] = {}
				oddities_by_map_pos[mid]["%d,%d" % [int(pos[0]), int(pos[1])]] = o

	# 21. treadmills.json
	var raw_tm: Variant = _read_json("res://data/treadmills.json")
	if raw_tm is Dictionary:
		treadmills = raw_tm
		treadmills_by_map_pos.clear()
		for m in raw_tm.get("machines", []):
			var mid: String = str(m.get("map", ""))
			var pos: Array = m.get("pos", [])
			if mid != "" and pos.size() == 2:
				if not treadmills_by_map_pos.has(mid):
					treadmills_by_map_pos[mid] = {}
				treadmills_by_map_pos[mid]["%d,%d" % [int(pos[0]), int(pos[1])]] = m

	# 22. dialogue.json (parsed verbatim from script.md)
	if FileAccess.file_exists("res://data/dialogue.json"):
		var raw_dlg: Variant = _read_json("res://data/dialogue.json")
		if raw_dlg is Dictionary:
			dialogue = raw_dlg

	loaded_ok = _verify_counts()


func _verify_counts() -> bool:
	var checks = {
		"characters": [characters.size(), 4],
		"kanjou": [kanjou.size(), 47],
		"uta": [uta.size(), 64],
		"enemies": [enemies.size(), 102],
		"items": [items.size(), 47],
		"equipment": [equipment.size(), 58],
		"statuses": [statuses.size(), 8],
		"poem_lines": [poem_lines.size(), 120],
		"nonsense_signs": [nonsense_signs.size(), 45],
		"subevents": [subevents.size(), 23],
		"maps": [maps.size(), 31],
		"books": [books.size(), 42],
		"oddities": [oddities.size(), 52],
		"treadmills": [treadmills.get("machines", []).size(), 3],
	}
	var all_ok = true
	for k in checks.keys():
		var got: int = checks[k][0]
		var exp_cnt: int = checks[k][1]
		if got != exp_cnt:
			push_warning("Data count mismatch for %s: got %d, expected %d" % [k, got, exp_cnt])
			all_ok = false
	return all_ok


func get_element_mult(atk_el: String, def_el: String) -> float:
	if element_affinity.has(atk_el) and element_affinity[atk_el].has(def_el):
		return float(element_affinity[atk_el][def_el])
	return 1.0


func get_element_name(el_id: String) -> String:
	if elements.has(el_id):
		return str(elements[el_id].get("name", "無"))
	return "無"


func get_element_color(el_id: String) -> Color:
	if elements.has(el_id):
		return Color(str(elements[el_id].get("color", "#B8B0A0")))
	return Color("#B8B0A0")


func get_exp_to_next(lv: int) -> int:
	for row in growth.get("exp_table", []):
		if int(row.get("lv", 0)) == lv:
			return int(row.get("exp_to_next", 999999))
	if lv >= 1:
		return int(floor(6.0 * pow(float(lv), 1.6)))
	return 999999


func get_base_stat(char_id: String, stat_name: String, lv: int) -> int:
	if not characters.has(char_id):
		return 10
	var c: Dictionary = characters[char_id]
	var b: float = float(c["base"].get(stat_name, 10))
	var g: float = float(c["growth"].get(stat_name, 1.0))
	return int(floor(b + g * float(lv - 1)))


const BabelEvents = preload("res://scripts/events/babel_events.gd")


func get_map_data(map_id: String) -> Dictionary:
	if map_id == "m90_babel":
		return BabelEvents.map_data()
	if map_id == "m50_hakoniwa_end":
		return maps.get("m00_hakoniwa", {})
	return maps.get(map_id, {})


func get_poem_at(map_id: String, x: int, y: int) -> Dictionary:
	var lookup_map = "m00_hakoniwa" if map_id == "m50_hakoniwa_end" else map_id
	if poems_by_map_pos.has(lookup_map):
		return poems_by_map_pos[lookup_map].get("%d,%d" % [x, y], {})
	return {}


func get_sign_at(map_id: String, x: int, y: int) -> Dictionary:
	var lookup_map = "m00_hakoniwa" if map_id == "m50_hakoniwa_end" else map_id
	if signs_by_map_pos.has(lookup_map):
		return signs_by_map_pos[lookup_map].get("%d,%d" % [x, y], {})
	return {}


func get_book_at(map_id: String, x: int, y: int) -> Dictionary:
	var lookup_map = "m00_hakoniwa" if map_id == "m50_hakoniwa_end" else map_id
	if books_by_map_pos.has(lookup_map):
		return books_by_map_pos[lookup_map].get("%d,%d" % [x, y], {})
	return {}


func get_oddity_at(map_id: String, x: int, y: int) -> Dictionary:
	var lookup_map = "m00_hakoniwa" if map_id == "m50_hakoniwa_end" else map_id
	if oddities_by_map_pos.has(lookup_map):
		return oddities_by_map_pos[lookup_map].get("%d,%d" % [x, y], {})
	return {}


func get_treadmill_at(map_id: String, x: int, y: int) -> Dictionary:
	if treadmills_by_map_pos.has(map_id):
		return treadmills_by_map_pos[map_id].get("%d,%d" % [x, y], {})
	return {}


func get_encounter_table(map_id: String) -> Array:
	if map_id == "m90_babel":
		return BabelEvents.encounter_table()
	if map_id == "m20_dovecote_1f" or map_id == "m20_dovecote_2f":
		return encounters.get("m20_dovecote", [])
	return encounters.get(map_id, [])


func get_item_price(item_id: String, size: String = "medium") -> int:
	if not items.has(item_id):
		return 0
	var it: Dictionary = items[item_id]
	if it.get("category", "") == "vegetable" and it.has("sizes") and it["sizes"] is Dictionary:
		if it["sizes"].has(size):
			return int(it["sizes"][size].get("price", it.get("price", 0)))
	return int(it.get("price", 0))


func get_item_value(item_id: String, size: String = "medium") -> Variant:
	if not items.has(item_id):
		return 0
	var it: Dictionary = items[item_id]
	if it.get("category", "") == "vegetable" and it.has("sizes") and it["sizes"] is Dictionary:
		if it["sizes"].has(size):
			return it["sizes"][size].get("value", it.get("value", 0))
	return it.get("value", 0)


func get_item_size_desc(item_id: String, size: String = "medium") -> String:
	if not items.has(item_id):
		return ""
	var it: Dictionary = items[item_id]
	if it.get("category", "") != "vegetable":
		return str(it.get("desc", ""))
	var sz = size if size != "" else "medium"
	var val: Variant = get_item_value(item_id, sz)
	var eff: String = str(it.get("effect", ""))
	var sz_jp = "小" if sz == "small" else ("大" if sz == "large" else "中")
	var turns = 2 if sz == "small" else (4 if sz == "large" else 3)
	match eff:
		"heal_hp":
			return "【大きさ：%s】仲間1人の いのちを %d 回復する。（大きいほど回復量アップ）" % [sz_jp, int(val)]
		"heal_hp_all":
			return "【大きさ：%s】味方全体の いのちを %d 回復する。（大きいほど回復量アップ）" % [sz_jp, int(val)]
		"revive":
			var pct = int(round(float(val) * 100.0))
			return "【大きさ：%s】ねむった仲間1人を いのち%d%% で めざめさせる。" % [sz_jp, pct]
		"buff_atk":
			var pct = int(round(float(val) * 100.0))
			return "【大きさ：%s】戦闘中、仲間1人の くちばし+%d%%（%dターン）。" % [sz_jp, pct, turns]
		"buff_uta":
			var pct = int(round(float(val) * 100.0))
			return "【大きさ：%s】戦闘中、仲間1人の こころ+%d%%（%dターン）。" % [sz_jp, pct, turns]
		"cure":
			return "【大きさ：%s】%s。" % [sz_jp, str(val)]
		"rage_down":
			return "【大きさ：%s】ベニの いかりを %d しずめる。" % [sz_jp, int(val)]
		"thread_joy":
			return "【大きさ：%s】戦闘中、よろこびの糸を +%d本 ふやす。" % [sz_jp, int(val)]
		"thread_woe":
			return "【大きさ：%s】戦闘中、かなしみの糸を +%d本 ふやす。" % [sz_jp, int(val)]
	return str(it.get("desc", ""))


func get_skill(skill_id: String) -> Dictionary:
	if kanjou.has(skill_id):
		return kanjou[skill_id]
	if uta.has(skill_id):
		return uta[skill_id]
	return {}


func get_zukan_enemies() -> Array:
	# 21 distinct zukan entries (e_ondori shares zukan_id with b_kinnokezume)
	var out: Array = []
	for e in enemies_list:
		if e.has("zukan_id"):
			continue
		if (e.get("tags", []) as Array).has("no_zukan"):
			continue
		out.append(e)
	return out


func get_dialogue_section(section_id: String) -> Dictionary:
	return dialogue.get("sections", {}).get(section_id, {})


func get_system_text(key: String, fallback: String = "") -> String:
	return str(dialogue.get("system_texts", {}).get(key, fallback))
