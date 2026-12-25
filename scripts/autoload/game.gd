extends Node

const BRICKS = preload("res://scripts/systems/bricks.gd")

## Autoload: Game
## Holds all runtime game state, party stats/equipment/skills, flags, inventory,
## encyclopedia progress, settings, input bindings, and scene transitions.

const UbusunaEvents = preload("res://scripts/events/ubusuna_events.gd")
const ThamesEvents = preload("res://scripts/events/thames_events.gd")

signal state_changed
signal input_device_changed(device: String)
signal three_eyes_requested(pos_norm: Vector2, duration: float)
signal achievement_unlocked(title: String)

var hero_name: String = "ベニ"
var chapter: int = 0
var map_id: String = "m00_hakoniwa"
var player_tile: Vector2i = Vector2i(9, 6)
var player_facing: Vector2i = Vector2i(0, 1)
var is_night: bool = false
var is_carrying_soul_lamp: bool = false
var hourglass_return_active: bool = false
var mohemohe_shift: int = 0

var party: Array = [] # Array of member Dictionaries
var rage: int = 0 # Beni's rage 0..100
var rou_rage: int = 0 # Prole's rage 0..100
var birobiro: int = 0
var items: Dictionary = {} # "i_kyuuri:medium" -> count, "i_ahiru" -> count
var flags: Dictionary = {}
var play_seconds: float = 0.0
var step_count: int = 0
var steps_until_encounter: int = 32
var unspent_sand_grains: int = 0
var vegetables_bought_total: int = 0
var large_vegetables_bought: int = 0
var ate_any_vegetable: bool = false
var next_battle_bonus_joy: int = 0 # From 蛇舐め (odd_19)
var battle_stalled_once: bool = false

# Encyclopedia / Zukan state
var zukan_enemies_defeated: Dictionary = {}
var zukan_enemies_scanned: Dictionary = {}
var zukan_npcs_met: Dictionary = {}
var zukan_skills_learned: Dictionary = {}
var zukan_shop_eaten: Dictionary = {} # key -> quote
var zukan_bgms_heard: Dictionary = {} # bgm_id -> true
var three_eyes_seen: Dictionary = {}

# Tracking for subevents started (ordered list of subevent IDs for むれに きく)
var active_subevents: Array = []
# S10 hare sightings counter (m10, m20, m30)
# S11 bats caught counter
# S15 rags collected counter
# S18 lark feathers collected counter
# (all stored cleanly in flags)

# Current field runtime reference
var active_field: Node = null
var in_battle: bool = false
var in_event: bool = false
var in_menu: bool = false
var pending_transition: Dictionary = {} # {target_map, target_pos, auto_event}

var visited_maps: Dictionary = {"m00_hakoniwa": true}
var ng_plus_cycle: int = 0
var win_streak: int = 0
var best_win_streak: int = 0

# Settings (ことわり)
var settings: Dictionary = {
	"bgm_volume": 0.8,
	"se_volume": 0.8,
	"text_speed": 1, # 0=おそい, 1=ふつう, 2=はやい
	"window_scale": 2, # 1, 2, 3, 0=全画面
	"hard_mode": false, # てごわい せかい（敵強化＆報酬UP）
	"auto_battle": false, # おまかせ あらがい（自動戦闘 ON/OFF）。ふうせんの あいことば 1940 で ひらくまで 使えない
	"auto_battle_unlocked": false,
	"battle_speed": 1, # 戦闘スピード (1=ふつう, 2=2倍速)
	"auto_dash": false, # じどうダッシュ (常時かけあし ON/OFF)
	"touch_mode": "auto", # ぷにこんタッチ操作 ("auto" / "on" / "off")
	"battle_bgm_mode": "battle", # 戦闘時BGM ("battle" / "boss_only" / "field")
	"debug_mode": false, # デバッグモード (はこにわのふうせん 1776)
	"debug_no_encounter": false, # エンカウント無効化 (デバッグ用)
	"keybinds": {
		"ok": KEY_Z,
		"cancel": KEY_X,
		"jump": KEY_C,
		"gaze": KEY_V,
		"dash": KEY_SHIFT,
	}
}

var last_input_device: String = "keyboard" # "keyboard", "gamepad", "touch"
var is_android: bool = false
var last_used_slot: int = 0 # 0=autosave, 1..3=slots


func _enter_tree() -> void:
	is_android = OS.get_name() == "Android"
	_setup_input_map()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://art/fonts/ipagp.ttf") and ResourceLoader.exists("res://art/fonts/unifont_jp.otf"):
		var f_main = load("res://art/fonts/ipagp.ttf")
		var f_fb = load("res://art/fonts/unifont_jp.otf")
		if f_main is FontFile and f_fb is Font:
			(f_main as FontFile).fallbacks = [f_fb]
	if not is_android and not DisplayServer.is_touchscreen_available():
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	call_deferred("_load_initial_settings")


func _load_initial_settings() -> void:
	if SaveManager:
		SaveManager.load_settings()
	apply_settings()


func _process(delta: float) -> void:
	if active_field != null and not in_menu:
		play_seconds += delta


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if last_input_device != "keyboard":
			last_input_device = "keyboard"
			input_device_changed.emit(last_input_device)
		if event.keycode == KEY_F11 and not event.echo:
			toggle_fullscreen()
	elif (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.4):
		if last_input_device != "gamepad":
			last_input_device = "gamepad"
			input_device_changed.emit(last_input_device)
	elif event is InputEventScreenTouch and event.pressed:
		if last_input_device != "touch":
			last_input_device = "touch"
			input_device_changed.emit(last_input_device)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for a in ["move_left", "move_right", "move_up", "move_down", "dash"]:
			Input.action_release(a)
		if what == NOTIFICATION_APPLICATION_PAUSED and active_field != null and not in_battle and SaveManager:
			SaveManager.save_suspend()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Input.action_press("cancel")
		get_tree().create_timer(0.06).timeout.connect(func(): Input.action_release("cancel"))


func _setup_input_map() -> void:
	var kb: Dictionary = settings.get("keybinds", {})
	_bind_action("move_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind_action("move_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind_action("move_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind_action("move_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	# Enter and Esc are ALWAYS bound as ok / cancel fallbacks per spec
	var ok_key: int = int(kb.get("ok", KEY_Z))
	var cancel_key: int = int(kb.get("cancel", KEY_X))
	var jump_key: int = int(kb.get("jump", KEY_C))
	var gaze_key: int = int(kb.get("gaze", KEY_V))
	var dash_key: int = int(kb.get("dash", KEY_SHIFT))
	_bind_action("ok", [ok_key, KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A])
	_bind_action("cancel", [cancel_key, KEY_ESCAPE], [JOY_BUTTON_B])
	_bind_action("jump", [jump_key], [JOY_BUTTON_X])
	_bind_action("gaze", [gaze_key], [JOY_BUTTON_Y])
	_bind_action("dash", [dash_key], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind_action("tab_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind_action("tab_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind_action("battle_info", [KEY_TAB], [JOY_BUTTON_BACK])
	_bind_action("battle_auto", [KEY_F], [JOY_BUTTON_LEFT_SHOULDER])
	_bind_action("fullscreen", [KEY_F11], [])


func _bind_action(action: String, keys: Array, joy_buttons: Array, axis: int = -1, axis_dir: float = 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var seen_keys: Dictionary = {}
	for k in keys:
		if seen_keys.has(k):
			continue
		seen_keys[k] = true
		var ev = InputEventKey.new()
		ev.keycode = k as Key
		InputMap.action_add_event(action, ev)
	for b in joy_buttons:
		var jb = InputEventJoypadButton.new()
		jb.button_index = b as JoyButton
		InputMap.action_add_event(action, jb)
	if axis >= 0:
		var jm = InputEventJoypadMotion.new()
		jm.axis = axis as JoyAxis
		jm.axis_value = axis_dir
		InputMap.action_add_event(action, jm)


func apply_settings() -> void:
	if AudioManager:
		AudioManager.set_volumes(float(settings.get("bgm_volume", 0.8)), float(settings.get("se_volume", 0.8)))
	_setup_input_map()
	if not is_android:
		var sc: int = int(settings.get("window_scale", 2))
		if sc == 0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var sz = Vector2i(1280, 720)
			if sc == 1:
				sz = Vector2i(960, 540)
			elif sc == 2:
				sz = Vector2i(1280, 720)
			elif sc >= 3:
				sz = Vector2i(1920, 1080)
			DisplayServer.window_set_size(sz)


func toggle_fullscreen() -> void:
	if is_android:
		return
	var mode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		settings["window_scale"] = 2
	else:
		settings["window_scale"] = 0
	apply_settings()
	if SaveManager:
		SaveManager.save_settings()


func get_text_chars_per_sec() -> float:
	match int(settings.get("text_speed", 1)):
		0:
			return 24.0
		2:
			return 95.0
		_:
			return 48.0


func get_control_hint(context: String = "field") -> String:
	if context == "battle":
		if last_input_device == "gamepad":
			return "十字：えらぶ　A：きめる　B：もどる　LB：おまかせON/OFF　Back：みつめた こと"
		return "↑↓←→：えらぶ　Z：きめる　X：もどる　F：おまかせON/OFF　Tab：みつめた こと"
	if last_input_device == "gamepad":
		var s = "A：しらべる　B：メニュー"
		if can_jump():
			s += "　X：とぶ"
		if can_gaze():
			s += "　Y：まなざし"
		s += "　RB：はしる"
		return s
	var kb: Dictionary = settings.get("keybinds", {})
	var k_ok = OS.get_keycode_string(int(kb.get("ok", KEY_Z)))
	var k_cancel = OS.get_keycode_string(int(kb.get("cancel", KEY_X)))
	var k_jump = OS.get_keycode_string(int(kb.get("jump", KEY_C)))
	var k_gaze = OS.get_keycode_string(int(kb.get("gaze", KEY_V)))
	var k_dash = OS.get_keycode_string(int(kb.get("dash", KEY_SHIFT)))
	var out = "%s：しらべる　%s：メニュー" % [k_ok, k_cancel]
	if can_jump():
		out += "　%s：とぶ" % k_jump
	if can_gaze():
		out += "　%s：まなざし" % k_gaze
	out += "　%s：はしる" % k_dash
	return out


func can_jump() -> bool:
	return bool(get_flag("ch1_rou_joined")) or chapter >= 2 or map_id == "m11_web"


func can_gaze() -> bool:
	return bool(get_flag("ch3_kami_joined"))


func new_game(chosen_name: String = "ベニ") -> void:
	hero_name = chosen_name.strip_edges()
	if hero_name == "":
		hero_name = "ベニ"
	chapter = 0
	map_id = "m00_hakoniwa"
	player_tile = Vector2i(9, 6)
	player_facing = Vector2i(0, 1)
	is_night = false
	is_carrying_soul_lamp = false
	hourglass_return_active = false
	mohemohe_shift = 0
	rage = 0
	rou_rage = 0
	birobiro = 0
	items = {}
	flags = {}
	play_seconds = 0.0
	step_count = 0
	unspent_sand_grains = 0
	vegetables_bought_total = 0
	large_vegetables_bought = 0
	ate_any_vegetable = false
	next_battle_bonus_joy = 0
	zukan_enemies_defeated = {}
	zukan_enemies_scanned = {}
	zukan_npcs_met = {}
	zukan_skills_learned = {}
	zukan_shop_eaten = {}
	zukan_bgms_heard = {"bgm_title": true}
	var saved_heard: Variant = settings.get("bgms_heard", {})
	if saved_heard is Dictionary:
		for bk in saved_heard.keys():
			zukan_bgms_heard[str(bk)] = true
	three_eyes_seen = {}
	active_subevents = []
	visited_maps = {"m00_hakoniwa": true}
	ng_plus_cycle = 0
	party = []
	add_party_member("beni", 1)
	roll_next_encounter_steps()
	state_changed.emit()


# 名前の かくし要素（ユーザー指定 2026-12-24）
# 「テスラニキ」… 主人公が 耳の 青い 肌色の うさぎに なる
# 「ミヤ」……… ホラーモード
const SECRET_RABBIT_NAMES := ["テスラニキ"]
const SECRET_HORROR_NAMES := ["ミヤ", "みや"]

func apply_name_secrets(nm: String) -> void:
	var n := nm.strip_edges()
	if SECRET_RABBIT_NAMES.has(n):
		flags["skin_rabbit"] = true
	if SECRET_HORROR_NAMES.has(n):
		flags["horror_mode"] = true


func is_rabbit() -> bool:
	return bool(flags.get("skin_rabbit", false))


func is_horror() -> bool:
	return bool(flags.get("horror_mode", false))


# 主人公の 絵の 種類：beni（ふつう）／rabbit（テスラニキ）／meerkat（ミヤ）
func hero_skin() -> String:
	if is_rabbit():
		return "rabbit"
	if is_horror():
		return "meerkat"
	return "beni"


func new_game_plus(chosen_name: String = "ベニ") -> void:
	new_game(chosen_name)
	var meta: Dictionary = SaveManager.load_clear_meta() if SaveManager else {}
	ng_plus_cycle = int(meta.get("clear_count", 1))
	for eid in meta.get("equips", []):
		flags[str(eid)] = true
	zukan_enemies_defeated = meta.get("zukan_enemies_defeated", {}).duplicate(true)
	zukan_enemies_scanned = meta.get("zukan_enemies_scanned", {}).duplicate(true)
	zukan_skills_learned = meta.get("zukan_skills_learned", {}).duplicate(true)
	birobiro = 200
	unspent_sand_grains = 3
	state_changed.emit()


func format_text(txt: String) -> String:
	return txt.replace("《なまえ》", hero_name).replace("〈なまえ〉", hero_name)


func get_flag(key: String, default_val: Variant = false) -> Variant:
	return flags.get(key, default_val)


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	if key.begins_with("sub_") and key.ends_with("_done") and value:
		active_subevents.erase(key)
	check_achievements()
	state_changed.emit()


func start_subevent(sub_flag: String) -> void:
	if not get_flag(sub_flag) and not active_subevents.has(sub_flag):
		active_subevents.append(sub_flag)


func has_party_member(char_id: String) -> bool:
	for m in party:
		if m["id"] == char_id:
			return true
	return false


func get_party_member(char_id: String) -> Dictionary:
	for m in party:
		if m["id"] == char_id:
			return m
	return {}


func add_party_member(char_id: String, lv_override: int = -1) -> void:
	if has_party_member(char_id):
		return
	var join_lv: int = lv_override
	if join_lv < 1:
		join_lv = 1
		if party.size() > 0:
			join_lv = int(party[0]["lv"])
	var member: Dictionary = {
		"id": char_id,
		"lv": join_lv,
		"exp": 0,
		"hp": 1,
		"equips": [],
		"statuses": [],
		"sand_bonus": {"hp": 0, "atk": 0, "def": 0, "spr": 0, "spd": 0, "luk": 0}
	}
	party.append(member)
	var st = get_member_stats(member)
	member["hp"] = st["max_hp"]
	sync_member_skills(member)
	state_changed.emit()


func get_member_display_name(char_id: String) -> String:
	if char_id == "beni":
		return hero_name
	if Data.characters.has(char_id):
		return str(Data.characters[char_id].get("name", char_id))
	return char_id


func get_total_treadmill_hp_bonus() -> int:
	var per_run: int = int(Data.battle_constants.get("treadmill", {}).get("hp_per_run", 3))
	var runs: int = int(get_flag("run_m11", 0)) + int(get_flag("run_m20", 0)) + int(get_flag("run_m31", 0))
	return runs * per_run


func get_effective_equip_effects(member: Dictionary) -> Dictionary:
	# Combines equipped concepts. Handles eq_gainen ("概念") which doubles the OTHER slot's effects.
	var equips: Array = member.get("equips", [])
	var has_gainen: bool = equips.has("eq_gainen")
	var combined: Dictionary = {
		"hp": 0.0, "atk": 0.0, "def": 0.0, "spr": 0.0, "spd": 0.0, "luk": 0.0,
		"hp_flat": 0, "atk_flat": 0, "def_flat": 0, "spr_flat": 0, "spd_flat": 0, "luk_flat": 0,
		"evade_add": 0, "crit_add": 0, "crit_add_if_no_rage": 0,
		"start_joy": 0, "start_woe": 0,
		"regen_ratio": 0.0, "status_turns_add": 0,
		"poison_on_hit": 0.0, "uta_mult_add": 0.0, "uta_power": 0.0,
		"endure_once": false, "flee_always": false,
		"encounter_steps_mult": 1.0, "birobiro_mult": 1.0, "farthing_mult": 1.0,
		"gaze_reveal_next": false, "gaze_reason": false,
		"rage_rate_mult": 1.0, "battle_start_hp_cost_ratio": 0.0,
		"item_mult_all": 1.0, "item_extra_cost": 0,
		"after_battle_stall_chance": 0.0,
		"always_hit": false, "no_variance": false, "no_crit": false, "status_always_hit_self": false,
		"resist": [], "status_weak": {}, "element_boost": {}, "item_mult": {}
	}
	var cid: String = str(member.get("id", ""))
	for eq_id in equips:
		if eq_id == "eq_gainen":
			continue
		if not Data.equipment.has(eq_id):
			continue
		var eff: Dictionary = Data.equipment[eq_id].get("effect", {})
		var mult: int = 2 if has_gainen else 1
		for _i in range(mult):
			_apply_single_equip_effect(combined, eff, cid)
	# 刻印れんが（ハクスラ要素、scripts/systems/bricks.gd）
	var bk: Dictionary = BRICKS.worn_effect(cid)
	if not bk.is_empty():
		_apply_single_equip_effect(combined, bk, cid)
		for k in bk:
			if str(k).begins_with("mei_"):
				combined[k] = bk[k]
	return combined


func _apply_single_equip_effect(combined: Dictionary, eff: Dictionary, cid: String) -> void:
	for k in ["hp", "atk", "def", "spr", "spd", "luk", "regen_ratio", "poison_on_hit", "uta_mult_add", "uta_power", "battle_start_hp_cost_ratio", "after_battle_stall_chance"]:
		if eff.has(k):
			combined[k] = float(combined[k]) + float(eff[k])
	for k in ["hp_flat", "atk_flat", "def_flat", "spr_flat", "spd_flat", "luk_flat", "evade_add", "crit_add", "start_joy", "start_woe", "status_turns_add", "item_extra_cost"]:
		if eff.has(k):
			combined[k] = int(combined[k]) + int(eff[k])
	if eff.has("thread_start_joy"):
		combined["start_joy"] = int(combined["start_joy"]) + int(eff["thread_start_joy"])
	if eff.has("thread_start_woe"):
		combined["start_woe"] = int(combined["start_woe"]) + int(eff["thread_start_woe"])
	for k in ["endure_once", "flee_always", "gaze_reveal_next", "gaze_reason", "always_hit", "no_variance", "no_crit", "status_always_hit_self"]:
		if eff.get(k, false):
			combined[k] = true
	if eff.has("encounter_steps_mult"):
		combined["encounter_steps_mult"] = float(combined["encounter_steps_mult"]) * float(eff["encounter_steps_mult"])
	if eff.has("birobiro_mult"):
		combined["birobiro_mult"] = float(combined["birobiro_mult"]) * float(eff["birobiro_mult"])
	if eff.has("farthing_mult"):
		combined["farthing_mult"] = float(combined["farthing_mult"]) * float(eff["farthing_mult"])
	if eff.has("item_mult_all"):
		combined["item_mult_all"] = float(combined["item_mult_all"]) * float(eff["item_mult_all"])
	if eff.has("rage_rate_mult"):
		var applies: Array = eff.get("applies_to", ["beni", "rou"])
		if applies.has(cid):
			combined["rage_rate_mult"] = float(combined["rage_rate_mult"]) * float(eff["rage_rate_mult"])
		else:
			if eff.has("others") and eff["others"] is Dictionary:
				for ok in eff["others"].keys():
					combined[ok] = float(combined.get(ok, 0.0)) + float(eff["others"][ok])
			if eff.has("crit_add_if_no_rage"):
				combined["crit_add"] = int(combined["crit_add"]) + int(eff["crit_add_if_no_rage"])
	if eff.has("resist") and eff["resist"] is Array:
		for r in eff["resist"]:
			if not combined["resist"].has(r):
				combined["resist"].append(r)
	if eff.has("status_weak") and eff["status_weak"] is Dictionary:
		for sk in eff["status_weak"].keys():
			combined["status_weak"][sk] = float(combined["status_weak"].get(sk, 1.0)) * float(eff["status_weak"][sk])
	if eff.has("element_boost") and eff["element_boost"] is Dictionary:
		for ek in eff["element_boost"].keys():
			combined["element_boost"][ek] = float(combined["element_boost"].get(ek, 0.0)) + float(eff["element_boost"][ek])
	if eff.has("item_mult") and eff["item_mult"] is Dictionary:
		for ik in eff["item_mult"].keys():
			combined["item_mult"][ik] = float(combined["item_mult"].get(ik, 1.0)) * float(eff["item_mult"][ik])


func get_member_stats(member: Dictionary) -> Dictionary:
	var cid: String = str(member["id"])
	var lv: int = int(member["lv"])
	var sb: Dictionary = member.get("sand_bonus", {})
	var eff = get_effective_equip_effects(member)

	var base_hp: int = Data.get_base_stat(cid, "hp", lv) + int(sb.get("hp", 0)) * 5 + get_total_treadmill_hp_bonus()
	var base_atk: int = Data.get_base_stat(cid, "atk", lv) + int(sb.get("atk", 0))
	var base_def: int = Data.get_base_stat(cid, "def", lv) + int(sb.get("def", 0))
	var base_spr: int = Data.get_base_stat(cid, "spr", lv) + int(sb.get("spr", 0))
	var base_spd: int = Data.get_base_stat(cid, "spd", lv) + int(sb.get("spd", 0))
	var base_luk: int = Data.get_base_stat(cid, "luk", lv) + int(sb.get("luk", 0))

	var hp_mult: float = 1.0 + float(eff["hp"]) + (0.10 if get_flag("ch3_cat_fed") else 0.0)
	var max_hp: int = maxi(1, int(round(float(base_hp) * hp_mult)) + int(eff["hp_flat"]))
	var atk: int = maxi(1, int(round(float(base_atk) * (1.0 + float(eff["atk"])))) + int(eff["atk_flat"]))
	var def_v: int = maxi(1, int(round(float(base_def) * (1.0 + float(eff["def"])))) + int(eff["def_flat"]))
	var spr: int = maxi(1, int(round(float(base_spr) * (1.0 + float(eff["spr"])))) + int(eff["spr_flat"]))
	var spd: int = maxi(1, int(round(float(base_spd) * (1.0 + float(eff["spd"])))) + int(eff["spd_flat"]))
	var luk: int = maxi(1, int(round(float(base_luk) * (1.0 + float(eff["luk"])))) + int(eff["luk_flat"]))

	return {
		"max_hp": max_hp,
		"atk": atk,
		"def": def_v,
		"spr": spr,
		"spd": spd,
		"luk": luk,
		"equip_effects": eff
	}


func has_party_set_bonus(bonus_id: String) -> bool:
	for sb in Data.equipment_set_bonuses:
		if sb.get("id", "") == bonus_id:
			var req: Array = sb.get("members", [])
			for eq_id in req:
				var found = false
				for m in party:
					if m.get("equips", []).has(eq_id):
						found = true
						break
				if not found:
					return false
			return true
	return false


func party_has_status(status_id: String) -> bool:
	for m in party:
		if int(m.get("hp", 0)) <= 0:
			continue
		for st in m.get("statuses", []):
			if (st is Dictionary and st.get("id", "") == status_id) or (st is String and st == status_id):
				return true
	return false


func get_member_kanjou(char_id: String) -> Array:
	var m = get_party_member(char_id)
	if m.is_empty():
		return []
	var c: Dictionary = Data.characters.get(char_id, {})
	if not c.get("can_kanjou", true):
		return []
	var lv: int = int(m["lv"])
	var out: Array = []
	for k in Data.kanjou_list:
		if k["owner"] == char_id and int(k.get("learn_lv", 99)) <= lv:
			out.append(k)
	return out


func get_member_uta(char_id: String) -> Array:
	var m = get_party_member(char_id)
	if m.is_empty():
		return []
	var lv: int = int(m["lv"])
	var out: Array = []
	for u in Data.uta_list:
		if u["owner"] != char_id:
			continue
		var learn_str: String = str(u.get("learn", ""))
		if learn_str == "加入時":
			out.append(u)
		elif learn_str.begins_with("Lv"):
			var req_lv: int = int(learn_str.substr(2))
			if req_lv <= lv:
				out.append(u)
		elif learn_str == "終章イベント":
			if get_flag("learned_orimono"):
				out.append(u)
		elif u["id"] == "u_protest" and get_flag("sub_kyuukin_done"):
			out.append(u)
		elif u["id"] == "u_canon" and get_flag("sub_hane_done"):
			out.append(u)
		elif u["id"] == "u_hallelujah" and get_flag("sub_maigo_done"):
			out.append(u)
		elif u["id"] == "u_tanjoubi" and get_flag("mk_done"):
			out.append(u)
	return out


func sync_member_skills(member: Dictionary) -> void:
	var cid: String = str(member["id"])
	for k in get_member_kanjou(cid):
		zukan_skills_learned[k["id"]] = true
	for u in get_member_uta(cid):
		zukan_skills_learned[u["id"]] = true
	check_achievements()


func grant_exp(amount: int) -> Array:
	# Returns array of level-up event dicts: {member_id, new_lv, learned_skills[]}
	var results: Array = []
	var lv_cap: int = int(Data.battle_constants.get("level_cap", 15))
	var mult: float = 1.2 if has_party_set_bonus("mittsu_no_yoku") else 1.0
	var actual_exp: int = int(round(float(amount) * mult))
	for m in party:
		if int(m["hp"]) <= 0:
			continue
		if int(m["lv"]) >= lv_cap:
			continue
		var before_k = get_member_kanjou(m["id"]).map(func(x): return x["id"])
		var before_u = get_member_uta(m["id"]).map(func(x): return x["id"])
		m["exp"] = int(m["exp"]) + actual_exp
		while int(m["lv"]) < lv_cap:
			var need: int = Data.get_exp_to_next(int(m["lv"]))
			if int(m["exp"]) >= need:
				m["exp"] = int(m["exp"]) - need
				m["lv"] = int(m["lv"]) + 1
				var st = get_member_stats(m)
				m["hp"] = mini(st["max_hp"], int(m["hp"]) + 10)
				var learned: Array = []
				for k in get_member_kanjou(m["id"]):
					if not before_k.has(k["id"]):
						learned.append(k["name"])
						before_k.append(k["id"])
				for u in get_member_uta(m["id"]):
					if not before_u.has(u["id"]):
						learned.append(u["name"])
						before_u.append(u["id"])
				sync_member_skills(m)
				results.append({"member_id": m["id"], "new_lv": int(m["lv"]), "learned": learned})
			else:
				break
	state_changed.emit()
	return results


func heal_party_full(heal_threads_too: bool = false) -> void:
	# Note: torinosu does NOT reduce Beni or Prole's rage!
	for m in party:
		var st = get_member_stats(m)
		m["hp"] = st["max_hp"]
		m["statuses"] = []
	if heal_threads_too:
		flags["_deer_blessed"] = true
	state_changed.emit()


func item_key(item_id: String, size: String = "") -> String:
	var it: Dictionary = Data.items.get(item_id, {})
	if it.get("category", "") == "vegetable":
		var sz = size if size != "" else "medium"
		return "%s:%s" % [item_id, sz]
	return item_id


func parse_item_key(key: String) -> Dictionary:
	if key == "i_daikon_l":
		return {"id": "i_daikon", "size": "large"}
	if key.contains(":"):
		var parts = key.split(":")
		return {"id": parts[0], "size": parts[1]}
	var it: Dictionary = Data.items.get(key, {})
	if it.get("category", "") == "vegetable":
		return {"id": key, "size": "medium"}
	return {"id": key, "size": ""}


func get_item_display_name(key: String) -> String:
	var p = parse_item_key(key)
	var it: Dictionary = Data.items.get(p["id"], {})
	var nm: String = str(it.get("name", p["id"]))
	if p["size"] != "":
		var sz_label: String = str(Data.shop.get("size_rules", {}).get("sizes", {}).get(p["size"], {}).get("label", p["size"]))
		return "%s（%s）" % [nm, sz_label]
	return nm


func add_item(item_id: String, count: int = 1, size: String = "") -> bool:
	if item_id == "i_daikon_l":
		item_id = "i_daikon"
		size = "large"
	var key = item_key(item_id, size)
	var it: Dictionary = Data.items.get(item_id, {})
	var cur: int = int(items.get(key, 0))
	if it.get("category", "") == "foreign":
		var max_st: int = int(it.get("max_stack", 3))
		if cur >= max_st:
			return false
		items[key] = mini(max_st, cur + count)
	else:
		items[key] = cur + count
	state_changed.emit()
	return true


func remove_item(key: String, count: int = 1) -> bool:
	var cur: int = int(items.get(key, 0))
	if cur < count:
		return false
	cur -= count
	if cur <= 0:
		items.erase(key)
	else:
		items[key] = cur
	state_changed.emit()
	return true


func get_item_count(item_id: String, size: String = "") -> int:
	return int(items.get(item_key(item_id, size), 0))


func grant_equip(eq_id: String) -> bool:
	if not Data.equipment.has(eq_id):
		return false
	var fl: String = str(Data.equipment[eq_id].get("flag", eq_id))
	var is_new = not get_flag(fl)
	set_flag(fl, true)
	return is_new


func get_owned_equips() -> Array:
	var out: Array = []
	for eq in Data.equipment_list:
		var fl: String = str(eq.get("flag", eq["id"]))
		if get_flag(fl):
			out.append(eq["id"])
	return out


func is_equip_worn_by(eq_id: String) -> String:
	for m in party:
		if m.get("equips", []).has(eq_id):
			return str(m["id"])
	return ""


func equip_concept(char_id: String, slot_idx: int, eq_id: String) -> void:
	var m = get_party_member(char_id)
	if m.is_empty():
		return
	var equips: Array = m["equips"]
	if eq_id == "":
		if slot_idx >= 0 and slot_idx < equips.size():
			equips.remove_at(slot_idx)
	else:
		# Prevent duplicate on same member or multiple members wearing the same single concept
		for other in party:
			var oe: Array = other["equips"]
			if oe.has(eq_id):
				oe.erase(eq_id)
		if slot_idx < equips.size():
			equips[slot_idx] = eq_id
		elif equips.size() < 2:
			equips.append(eq_id)
	# Clamp HP to new max
	for member in party:
		var st = get_member_stats(member)
		member["hp"] = mini(int(member["hp"]), st["max_hp"])
	state_changed.emit()


func collect_babe(babe_flag: String) -> int:
	if not get_flag(babe_flag):
		set_flag(babe_flag, true)
		AudioManager.play_se("se_babe")
	var cnt = get_babe_count()
	if cnt >= 6 and not get_flag("eq_namida"):
		grant_equip("eq_namida")
	check_achievements()
	return cnt


func get_babe_count() -> int:
	var cnt = 0
	for k in flags.keys():
		if str(k).begins_with("babe_") and flags[k]:
			cnt += 1
	return cnt


func get_poem_count() -> int:
	var cnt = 0
	for p in Data.poem_lines_list:
		if get_flag(str(p["id"])):
			cnt += 1
	return cnt


func get_sign_count() -> int:
	var cnt = 0
	for s in Data.nonsense_signs_list:
		if get_flag("sign_" + str(s["id"])):
			cnt += 1
	return cnt


func get_book_count() -> int:
	var cnt = 0
	for b in Data.books_list:
		if get_flag(str(b["flag"])):
			cnt += 1
	return cnt


func get_sand_total_collected() -> int:
	var cnt = 0
	for k in flags.keys():
		if str(k).begins_with("sand_") and flags[k]:
			cnt += 1
	return cnt


func get_subevent_done_count() -> int:
	var cnt = 0
	for sb in Data.subevents_list:
		if get_flag(str(sb["flag"])):
			cnt += 1
	return cnt


func record_npc_met(npc_id: String) -> void:
	if npc_id == "":
		return
	if not zukan_npcs_met.has(npc_id):
		zukan_npcs_met[npc_id] = true
		check_achievements()


func record_three_eyes(scene_key: String, pos_norm: Vector2 = Vector2(0.72, 0.22), duration: float = 1.0) -> void:
	three_eyes_seen[scene_key] = true
	three_eyes_requested.emit(pos_norm, duration)
	check_achievements()


## おまかせ あらがい（自動戦闘）は、はこにわの ふうせんに 1940 と 入れたときだけ 選べる
func is_auto_battle_unlocked() -> bool:
	return bool(settings.get("auto_battle_unlocked", false))


func is_zukan_enemies_complete() -> bool:
	for e in Data.get_zukan_enemies():
		if (e.get("tags", []) as Array).has("babel"):
			continue  # バベルの塔の 敵は クリア後の ものなので 数えない
		if not zukan_enemies_defeated.has(e["id"]):
			return false
	return true


func get_all_shirushi_defs() -> Array:
	return [
		{"id": "tendo", "name": "天をおこらせた者", "cond": "はじめて天怒になる", "line": "そらが さけた ひを、だれも わすれない。"},
		{"id": "rage_win", "name": "怒りをてばなさぬ者", "cond": "いかり100のまま戦闘に勝つ", "line": "いかりは、てばなす ために あるのでは ない。"},
		{"id": "weave", "name": "糸をおりあげた者", "cond": "はじめておりあがり状態になる", "line": "よろこびと かなしみは、おなじ ぬのに なる。"},
		{"id": "cockpit", "name": "朝をおそれぬ者", "cond": "闘鶏場ランク2で勝つ", "line": "けづめを はずした とき、あさは こわく ない。"},
		{"id": "shusendo", "name": "袋をひらいた者", "cond": "守銭奴のふくろを倒す", "line": "きんかは みな、すなに かえった。"},
		{"id": "all_skills", "name": "すべての声を持つ者", "cond": "技110をすべて覚える", "line": "すべての かんじょうと うたが、むれの なかに ある。"},
		{"id": "all_sand", "name": "砂をかぞえた者", "cond": "すなつぶを20粒 ひろう", "line": "ひとつの つぶの なかに、もうひとつの はこにわが みえた。"},
		{"id": "all_babes", "name": "涙をあつめた者", "cond": "みどりご12体", "line": "ながされた なみだは、えいえんの なかで ねむる。"},
		{"id": "all_poems", "name": "予兆を読みとおした者", "cond": "詩句108連", "line": "ばらばらだった ことばが、ひとつの うたに なった。"},
		{"id": "all_npcs", "name": "名を知る者", "cond": "住人41人", "line": "すなのよの だれもが、いちぎょうの しだった。"},
		{"id": "all_enemies", "name": "被造物を見つめた者", "cond": "ぞうぶつろくをすべて埋める", "line": "つぎめを みれば、だれが つくったか わかる。"},
		{"id": "all_subs", "name": "寄り道の王", "cond": "たのみごと（サブイベント）を18 おえる", "line": "まわりみち だけが、じぶんの みちだった。"},
		{"id": "no_veg", "name": "一粒も食べぬ者", "cond": "野菜を一度も食べずにヤルダバオトの前に立つ", "line": "なにひとつ くちに せず、はてまで とんだ。"},
		{"id": "all_eyes", "name": "みっつの目を数えた者", "cond": "みっつの目をすべての場面で見る", "line": "みつめる ものは、みつめかえされる。"},
		{"id": "all_books", "name": "よむ者", "cond": "本%d冊をすべて読む" % Data.books_list.size(), "line": "かかれた ことは みな、どこかで きいた ことが ある。"},
		{"id": "all_equips", "name": "概念を ぜんぶ もった者", "cond": "概念39種をすべて集める", "line": "かたちの ない ものを、すべて てに いれた。"},
		{"id": "archetype", "name": "砂粒を越えた者", "cond": "名もなき製作者の影を倒す", "line": "下書きの 外へ、とりは じぶんの 羽で とんだ。"},
		{"id": "mk_kuji", "name": "くじを ひかなかった者", "cond": "幕間「うぶすな」を さいごまで みる", "line": "しろい たまは、だれにも よめなかった。"},
		{"id": "mk_asayoru", "name": "あさごと よるごと", "cond": "「とりかえっこ」と「ゆりかごを かぞえる」を おえる", "line": "あさにも よるにも、だれかが うまれた。"},
	]


func check_achievements() -> void:
	var conds = {
		"tendo": get_flag("ever_tendo"),
		"rage_win": get_flag("won_at_rage_100"),
		"weave": get_flag("ever_weave"),
		"cockpit": get_flag("sub_toukei_done"),
		"shusendo": get_flag("sub_shusendo_done"),
		"all_skills": zukan_skills_learned.size() >= 110,
		"all_sand": get_sand_total_collected() >= 20,
		"all_babes": get_babe_count() >= 12,
		"all_poems": get_poem_count() >= 108,
		"all_npcs": zukan_npcs_met.size() >= 41,
		"all_enemies": is_zukan_enemies_complete(),
		"all_subs": get_subevent_done_count() >= 18,
		"no_veg": get_flag("final_cage_seen") and not ate_any_vegetable,
		"all_eyes": three_eyes_seen.size() >= 4,
		"all_books": get_book_count() >= Data.books_list.size(),
		"all_equips": get_owned_equips().size() >= 39,
		"archetype": get_flag("post_archetype_done"),
		"mk_kuji": get_flag("mk_done"),
		"mk_asayoru": get_flag("sub_torikae_done") and get_flag("sub_kazoeru_done"),
	}
	for d in get_all_shirushi_defs():
		var sid: String = d["id"]
		var fk = "shirushi_" + sid
		if conds.get(sid, false) and not flags.get(fk, false):
			flags[fk] = true
			achievement_unlocked.emit(d["name"])


func roll_next_encounter_steps() -> void:
	var enc: Dictionary = Data.battle_constants.get("encounter", {})
	var mn: int = int(enc.get("steps_min", 24))
	var mx: int = int(enc.get("steps_max", 40))
	var base_steps = randi_range(mn, mx)
	# Apply eq_asobi (+25% steps) if any member wears it
	var mult = 1.0
	for m in party:
		var eff = get_effective_equip_effects(m)
		mult *= float(eff["encounter_steps_mult"])
	if map_id == "m90_babel":
		mult *= load("res://scripts/events/babel_events.gd").mod("enc_steps")
	steps_until_encounter = maxi(8, int(round(float(base_steps) * mult)))


func can_encounter_on(mid: String, tile: Vector2i) -> bool:
	var enc: Dictionary = Data.battle_constants.get("encounter", {})
	var no_enc: Array = enc.get("no_encounter_maps", [])
	if no_enc.has(mid):
		return false
	if mid == "m10_meadow" and not get_flag("ch1_rou_joined"):
		return false
	if mid == "m20_dovecote_1f" and not get_flag("ch2_koorogi_joined"):
		return false
	# 幕間うぶすな：とこよるの根の 南西の間（終わりなき夜の子ども）は 出ない
	if mid == "m81_tokoyoru" and tile.x <= 9 and tile.y >= 20:
		return false
	# m25: 火葬場の 待合室の なかは 出ない
	if mid == "m25_kasou" and tile.x >= 11 and tile.x <= 19 and tile.y >= 10 and tile.y <= 26:
		return false
	# m35: 料理番の 台所の なかは 出ない
	if mid == "m35_kara" and tile.x >= 50 and tile.x <= 61 and tile.y >= 13 and tile.y <= 20:
		return false
	# m14: no encounters inside the ruined church walls
	if mid == "m14_church" and tile.x >= 22 and tile.x <= 41 and tile.y >= 12 and tile.y <= 31:
		return false
	if Data.get_encounter_table(mid).is_empty():
		return false
	# Check torinosu safe radius (3 tiles)
	var safe_r: int = int(enc.get("torinosu_safe_radius", 3))
	var md: Dictionary = Data.get_map_data(mid)
	for obj in md.get("objects", []):
		if obj.get("ch", "") == "S":
			var d = maxi(absi(int(obj["x"]) - tile.x), absi(int(obj["y"]) - tile.y))
			if d <= safe_r:
				return false
	return true


func get_party_ask_hint() -> Dictionary:
	# Returns {speaker, text} per script.md "むれに きく（いまの目的）"
	var hints: Array = Data.dialogue.get("party_hints", [])
	var state_key = _get_current_story_hint_key()
	var speaker = "語り"
	var text = ""
	for h in hints:
		if str(h.get("state", "")) == state_key:
			speaker = str(h.get("speaker", "語り"))
			text = str(h.get("text", ""))
			break
	if text == "":
		text = "すなのよの さきへ すすめ。"
	# S21・S22: その マップに いる あいだは、たのみごとの 段階に あわせて 答える
	var sub_h: Dictionary = _get_local_sub_hint()
	if not sub_h.is_empty():
		speaker = str(sub_h["speaker"])
		text = str(sub_h["text"])
	# Substitute crumb count if in ch3_crumbs
	var crumbs: int = get_item_count("i_pankuzu")
	text = text.replace("○", str(crumbs))
	# Append oldest active subevent reminder if any
	if active_subevents.size() > 0:
		var sf: String = str(active_subevents[0])
		for sb in Data.subevents_list:
			if sb["flag"] == sf:
				text += "\n（よりみち：%s ―― %s）" % [sb["name"], sb["map"]]
				break
	return {"speaker": speaker, "text": format_text(text)}


func _get_local_sub_hint() -> Dictionary:
	var em = get_tree().root.find_child("EventManager", true, false)
	if map_id == "m14_church" and not get_flag("sub_kekkon_done"):
		var sp: String = "プロレ" if has_party_member("rou") else "語り"
		if not get_flag("sub_kekkon_start"):
			return {"speaker": sp, "text": "教会に まどぐち が ある。……教会に？"}
		var heard: bool = get_flag("sub_kekkon_clod") and get_flag("sub_kekkon_pebble") and get_flag("sub_kekkon_kakashi") and get_flag("sub_kekkon_flea")
		if not heard:
			var rest: String = em.s21_remaining_names() if em != null and em.has_method("s21_remaining_names") else "のこりの もの"
			return {"speaker": sp, "text": "まだ 聞いていないのは %s だ。" % rest}
		if not get_flag("sub_kekkon_vow"):
			return {"speaker": sp, "text": "まどぐちへ。紙を かく 番だ。"}
		if not get_flag("sub_kekkon_statue"):
			return {"speaker": sp, "text": "あの像を どかすらしい。……こわすのでは なく。"}
		return {"speaker": sp, "text": "まどぐちへ。とどけを 出す 番だ。"}
	if map_id == "m33_observatory" and get_flag("sub_sakasa_start") and not get_flag("sub_sakasa_done"):
		var sp2: String = "神" if has_party_member("kami") else "語り"
		if get_flag("sub_sakasa_kago"):
			return {"speaker": sp2, "text": "てっぺんへ。"}
		if get_flag("sub_sakasa_ame") and get_flag("sub_sakasa_mushi") and get_flag("sub_sakasa_seiza"):
			return {"speaker": sp2, "text": "さいごは、うらがえった つつ です。"}
		var rest2: String = em.s22_remaining_names() if em != null and em.has_method("s22_remaining_names") else "のこりの ところ"
		return {"speaker": sp2, "text": "まだ のぞいていないのは %s です。" % rest2}
	return {}


func _get_current_story_hint_key() -> String:
	if map_id in ["m80_ubusuna", "m81_tokoyoru", "m82_kujibiki"]:
		return UbusunaEvents.hint_key()
	if not get_flag("prologue_done"):
		return "序章"
	if chapter <= 1:
		if not get_flag("ch1_rou_joined"):
			return "第1章・プロレに会う前"
		if get_flag("ch1_boss_done"):
			return "第1章・監督官のあと"
		if map_id == "m11_web":
			return "第1章・作業場の中"
		if map_id == "m12_windfarm":
			return "第1章・風車の丘"
		return "第1章・作業場へ"
	if map_id == "m23_thames" and chapter <= 2:
		return "第2章・テムズ川"
	if chapter == 2:
		if not get_flag("ch2_koorogi_joined"):
			return "第2章・なめくじに会う前"
		if get_flag("ch2_boss_done"):
			return "第2章・皇帝のあと"
		if map_id == "m21_hell" or map_id == "m21_hell_under" or map_id == "m21_hell_cockpit":
			return "第2章・地獄の底"
		return "第2章・2階へ"
	if chapter == 3:
		if not get_flag("ch3_dog_fed"):
			return "第3章・パンくず集め"
		if not get_flag("ch3_kami_joined"):
			return "第3章・神に会う前"
		if get_flag("ch3_boss_done"):
			return "第3章・疑う者のあと"
		if map_id == "m32_throne":
			return "第3章・玉座の前"
		if map_id == "m30_gate" or map_id == "m33_observatory":
			return "第3章・天文台"
		return "第3章・回廊"
	if chapter >= 5 or map_id == "m60_sunanosoko" or get_flag("game_cleared") or get_flag("final_done"):
		if get_flag("post_archetype_done"):
			return "外伝・砂粒の奥のあと"
		if get_flag("post_tenbin_done"):
			return "外伝・設計室の奥へ"
		if map_id == "m60_sunanosoko":
			return "外伝・天秤の前"
		return "外伝・砂粒の入り口"
	if not get_flag("learned_orimono"):
		return "終章・浜"
	return "終章・格子の前"


func get_cage_rim_defeated_count() -> int:
	var n = 0
	for eid in ["e_rim_bar", "e_rim_scrap", "e_rim_wind", "e_rim_eye", "e_rim_feather", "e_rim_key", "e_rim_chorus"]:
		if zukan_enemies_defeated.has(eid):
			n += 1
	return n


func get_short_objective() -> String:
	if map_id in ["m80_ubusuna", "m81_tokoyoru", "m82_kujibiki"]:
		return UbusunaEvents.short_objective()
	match _get_current_story_hint_key():
		"序章":
			if not get_flag("m00_bumped_wall"):
				return "箱庭のふちを しらべる"
			if not is_night:
				return "とりのすで やすむ"
			return "中央の すみへ もどる"
		"第1章・プロレに会う前": return "草原で プロレと 出会う"
		"第1章・作業場へ": return "草原の西「風車の丘」を とおり、丘の北の「糸の作業場」へ"
		"第1章・風車の丘": return "風車の丘の まんなかの 北の はしから「糸の作業場」へ"
		"第1章・作業場の中": return "最奥の「監督官」を たおす"
		"第1章・監督官のあと": return "草原中央の「砂時計」から2章へ"
		"第2章・なめくじに会う前": return "鳩舎1階で なめくじを さがす"
		"第2章・2階へ":
			if not get_flag("ch2_tendo_event_done"):
				return "鳩舎2階の 中央広間を とおる"
			return "2階南東の らせん階段から 地獄へ"
		"第2章・地獄の底": return "地獄の奥で「月桂冠の皇帝」を たおす"
		"第2章・皇帝のあと": return "鳩舎2階の 最北「天窓」から テムズ川へ"
		"第2章・テムズ川": return ThamesEvents.short_objective()
		"第3章・パンくず集め": return "町のパンくずを3つ集め 犬に渡す(%d/3)" % get_item_count("i_pankuzu")
		"第3章・神に会う前": return "門のすぐ右の「迷子」に はなしかける"
		"第3章・天文台": return "門の奥の「まばたきの天文台」を とおり、てっぺんの はしごから「またたく回廊」へ"
		"第3章・回廊": return "東の「またたく回廊」を ぬける"
		"第3章・玉座の前": return "玉座で「疑う者」を たおす"
		"第3章・疑う者のあと": return "玉座の北の 出口から 終章へ"
		"終章・浜": return "天の岸辺で「ひばり」に はなす"
		"終章・格子の前":
			var rc = get_cage_rim_defeated_count()
			if rc < 7:
				return "鳥籠のふちの敵を7種類倒す(%d/7)" % rc
			return "鳥籠のふち右奥で「ヤルダバオト」と 決着"
		"外伝・砂粒の入り口": return "格子・とりのすから「砂粒のなかの世界」へ"
		"外伝・天秤の前": return "砂粒の世界で「記憶を量る天秤」を たおす"
		"外伝・設計室の奥へ": return "北の設計室で「名もなき製作者の影」に 挑む"
		"外伝・砂粒の奥のあと": return "Lv60・全試練・図鑑コンプリートを めざす"
		_: return "すなのよを たびする"


func get_story_journal_entries() -> Array:
	var list: Array = []
	list.append({
		"title": "序章：はこにわ と コマドリのいかり",
		"body": "ガラスの蓋と 紙の草で できた小さな「はこにわ」に 閉じ込められていた コマドリの %s。\n夜のとりのすで 眠ったあと、外から聞こえた声に 導かれ、蓋のすき間から 外の世界『スナノヨ』へ 飛び出した。\n――この世界の空が 赤く怒っているのは、籠に閉じ込められた コマドリ自身の「いかり」が 天に映っているからだ。" % hero_name
	})
	if chapter >= 1 or get_flag("prologue_done"):
		var ch1_b = "草原に出た %s は、誰のためかも 分からない道具を 作り続ける労働者「プロレ」と 出会った。\n風車の丘の北の『糸の作業場』では、住人たちが「空が落ちないように」と 終わりのない労働を 強いられている。" % hero_name
		if get_flag("ch1_boss_done"):
			ch1_b += "\n【解決】鞭を持つ監督官を 倒し、偽りの空を 縫い留めていた糸が ほどけ始めた。草原中央の砂時計が 開き、次の世界・鳩舎への 道がつながった。"
		else:
			ch1_b += "\n【いま】作業場の最奥にいる「鞭を持つ監督官」を 倒し、住人たちを 縛る糸を 断ち切ろう。"
		list.append({"title": "第1章：野の花の草原 と 糸の作業場", "body": ch1_b})
	if chapter >= 2:
		var ch2_b = "砂時計の先は、ぎゅうぎゅうに 詰め込まれた鳩たちの 震えで 揺れ続ける『ふるえる鳩舎』と、その地下に 広がる『地獄の底』。\n壁の穴で「自分はコオロギだ」と 言い張る なめくじ が仲間に 加わった。"
		if get_flag("ch2_tendo_event_done"):
			ch2_b += "\n2階の広間で %s のいかりが 初めて「天怒」として 暴走したが、なめくじの謎かけに よって「いかりを 持つこと」の意味を 知った。" % hero_name
		if get_flag("ch2_boss_done"):
			ch2_b += "\n【解決】地獄の底で「月桂冠の皇帝」を 倒したことで、抑えつけられていた 魂たちが 天へ昇り始めた。鳩舎2階の北に 開いた「天窓」から 天国の門へ 向かおう。"
		else:
			ch2_b += "\n【いま】鳩舎2階の広間を抜け、らせん階段から 地獄の底へ 降りて「月桂冠の皇帝」を 倒そう。"
		list.append({"title": "第2章：ふるえる鳩舎 と 地獄の底", "body": ch2_b})
	if chapter >= 3:
		var ch3_b = "魂たちを追って たどり着いた『天国の門』は、飢えた犬が 門番をしていた。"
		if get_flag("ch3_dog_fed"):
			ch3_b += "\nパンくずを3つ 渡して門を開くと、内側で「迷子」になっていた「神」と 出会った。"
		if get_flag("ch3_kami_joined"):
			ch3_b += "\n神は 昼は人の姿・夜は光の姿に 変わり、偽りの目を 見抜く力「まなざし（V）」を 与えてくれた。"
		if get_flag("ch3_boss_done"):
			ch3_b += "\n【解決】太陽も月も 消し去ろうとしていた「疑う者」を 打ち倒した。倒れ際に 残された問い――「では、この籠を作ったのは 誰だ？」その答えを求め、玉座の北から 終章『天の岸辺』へ。"
		else:
			ch3_b += "\n【いま】迷子（神）を仲間にし、『まばたきの天文台』を ぬけて『またたく回廊』を まなざし（V）で 切り抜け、奥の玉座にいる「疑う者」を 倒そう。"
		list.append({"title": "第3章：天国の門 と 疑いの玉座", "body": ch3_b})
	if chapter >= 4:
		var ch4_b = "世界の果て『天の岸辺』には、地上のすべての 鳴き声が 波となって 打ち寄せている。\nここで 傷ついたひばり から、空も海も まるごと一つの「鳥籠」であり、それを作ったのは 偽の造物主『ヤルダバオト』であると 知らされる。"
		if get_flag("final_done") or get_flag("game_cleared"):
			ch4_b += "\n【解決】鳥籠のふちの右奥で ヤルダバオトを 打ち倒した先で、さらなる真実が 待つ『砂粒のなかの世界』への 扉が 開かれた。"
		elif get_flag("learned_orimono"):
			var rc2 = get_cage_rim_defeated_count()
			if rc2 < 7:
				ch4_b += "\nひばりの導きにより、ヤルダバオトが『鳥籠のふち』の右奥に いると 知った。鳥籠のふちの敵を7種類すべて倒そう（現在 %d／7種類）。" % rc2
			else:
				ch4_b += "\n鳥籠のふちの敵7種類を すべて 打ち倒した！ 『鳥籠のふち』の右奥で 待つ ヤルダバオト と 決着をつけよう。"
		else:
			ch4_b += "\n【いま】浜にいる「ひばり」に 話しかけ、この世界の真実と 最後のうたを 聞こう。"
		list.append({"title": "終章：天の岸辺 と 鳥籠のふちのヤルダバオト", "body": ch4_b})
	if chapter >= 5 or get_flag("final_done") or get_flag("game_cleared") or visited_maps.has("m60_sunanosoko"):
		var ch5_b = "ヤルダバオトの向こう側、一粒の砂の奥に 広がっていたのは、没になった世界と 下書きが 眠る『砂粒のなかの世界』だった。"
		if get_flag("post_archetype_done"):
			ch5_b += "\n【解決】最初の作り手「名もなき製作者の影」を 打ち倒し、不完全なこの世界を 自分たちの手で 肯定した。"
		elif get_flag("post_tenbin_done"):
			ch5_b += "\n「記憶を量る天秤」を 越え、北の「最初の設計室」が開いた。最奥に待つ「名もなき製作者の影」に 挑もう。"
		else:
			ch5_b += "\n【いま】中央広場の「記憶を量る天秤」を 倒し、北の設計室の 扉を 開こう。"
		list.append({"title": "外伝：一粒の砂の奥へ（砂粒のなかの世界）", "body": ch5_b})
	return list


func get_fast_travel_destinations() -> Array:
	# Always allow returning to any earlier chapter's maps + any map visited!
	var catalog = [
		{"map": "m00_hakoniwa", "ch": 0, "pos": Vector2i(9, 6), "label": "序章：はこにわ"},
		{"map": "m10_meadow", "ch": 1, "pos": Vector2i(26, 20), "label": "第1章：野の花の草原"},
		{"map": "m11_web", "ch": 1, "pos": Vector2i(20, 36), "label": "第1章：糸の作業場"},
		{"map": "m12_windfarm", "ch": 1, "pos": Vector2i(35, 45), "label": "第1章：風車の丘"},
		{"map": "m13_greenhouse", "ch": 1, "pos": Vector2i(5, 29), "label": "第1章：ガラスの温室"},
		{"map": "m14_church", "ch": 1, "pos": Vector2i(28, 36), "label": "第1章：崩れた教会"},
		{"map": "m20_dovecote_1f", "ch": 2, "pos": Vector2i(6, 44), "label": "第2章：ふるえる鳩舎 1階"},
		{"map": "m20_dovecote_2f", "ch": 2, "pos": Vector2i(25, 9), "label": "第2章：ふるえる鳩舎 2階"},
		{"map": "m21_hell", "ch": 2, "pos": Vector2i(20, 4), "label": "第2章：地獄の底"},
		{"map": "m22_belltower", "ch": 2, "pos": Vector2i(33, 47), "label": "第2章：さびた鐘楼"},
		{"map": "m23_thames", "ch": 2, "pos": Vector2i(64, 42), "label": "第2章：テムズ川"},
		{"map": "m24_genzai", "ch": 2, "pos": Vector2i(26, 42), "label": "第2章：原罪の落ちる川"},
		{"map": "m25_kasou", "ch": 2, "pos": Vector2i(1, 18), "label": "第2章：火葬場"},
		{"map": "m34_neither", "ch": 3, "pos": Vector2i(1, 20), "label": "第3章：天国でも地獄でもない場所"},
		{"map": "m35_kara", "ch": 3, "pos": Vector2i(62, 21), "label": "第3章：ひびわれた殻の台所"},
		{"map": "m30_gate", "ch": 3, "pos": Vector2i(20, 14), "label": "第3章：天国の門"},
		{"map": "m31_corridor", "ch": 3, "pos": Vector2i(4, 15), "label": "第3章：またたく回廊"},
		{"map": "m32_throne", "ch": 3, "pos": Vector2i(3, 12), "label": "第3章：疑いの玉座"},
		{"map": "m33_observatory", "ch": 3, "pos": Vector2i(36, 45), "label": "第3章：まばたきの天文台"},
		{"map": "m40_shore", "ch": 4, "pos": Vector2i(10, 14), "label": "終章：天の岸辺"},
		{"map": "m41_lighthouse", "ch": 4, "pos": Vector2i(32, 45), "label": "終章：果ての灯台"},
		{"map": "m42_sunken_choir", "ch": 4, "pos": Vector2i(6, 25), "label": "終章：沈んだ聖歌隊の島"},
		{"map": "m43_cage_rim", "ch": 4, "pos": Vector2i(7, 24), "label": "終章：鳥籠のふち"},
		{"map": "m60_sunanosoko", "ch": 5, "pos": Vector2i(20, 26), "label": "外伝：砂粒のなかの世界"},
		{"map": "m61_cheese", "ch": 5, "pos": Vector2i(3, 12), "label": "外伝：戦争と狂気の王国〜チーズ味〜"},
		{"map": "m80_ubusuna", "ch": 4, "pos": Vector2i(20, 27), "label": "幕間：うぶすなの町"},
		{"map": "m81_tokoyoru", "ch": 4, "pos": Vector2i(34, 8), "label": "幕間：とこよるの根"},
		{"map": "m70_kouhaku", "ch": 0, "pos": Vector2i(17, 20), "label": "特別会場：紅白歌合戦会場"},
	]
	# 2026-12-20: only maps the player has actually visited
	var res: Array = []
	for item in catalog:
		var mid: String = item["map"]
		if mid == map_id:
			continue
		if visited_maps.has(mid):
			res.append(item)
	return res


func is_oddity_found(oid: String) -> bool:
	return int(get_flag("nonsense_" + oid + "_count", 0)) > 0


func get_oddity_found_count() -> int:
	var n = 0
	for o in Data.oddities_list:
		if is_oddity_found(str(o["id"])):
			n += 1
	return n


func get_trial_cleared_count() -> int:
	var n = 0
	for tid in [
		"trial_kantokukan", "trial_koutei", "trial_utagau", "trial_yaldabaoth",
		"trial_kinnokezume", "trial_shusendo", "trial_tenbin", "trial_archetype",
		"trial_windfarm", "trial_greenhouse", "trial_belltower", "trial_observatory",
		"trial_lighthouse", "trial_sunken_choir", "trial_boss_rush", "trial_sanba", "trial_seiai"
	]:
		if get_flag(tid):
			n += 1
	return n


func get_completion_summary() -> Dictionary:
	var babes = get_babe_count()
	var poems = get_poem_count()
	var books = get_book_count()
	var books_max = Data.books_list.size()
	var en_def = zukan_enemies_defeated.size()
	var en_max = Data.get_zukan_enemies().size()
	var odds = get_oddity_found_count()
	var odds_max = Data.oddities_list.size()
	var eqs = get_owned_equips().size()
	var subs = get_subevent_done_count() + (1 if get_flag("sub_kouhaku_done") else 0) + (1 if get_flag("mk_done") else 0)
	for ofl in ["sub_opt_church_done", "sub_opt_windfarm_done", "sub_opt_greenhouse_done", "sub_opt_belltower_done", "sub_opt_observatory_done", "sub_opt_lighthouse_done", "sub_opt_sunken_choir_done", "sub_opt_genzai_done", "sub_opt_kara_done", "sub_opt_kasou_done"]:
		if get_flag(ofl):
			subs += 1
	var trials = get_trial_cleared_count()
	var trials_max = 17
	var total_got = babes + poems + books + en_def + odds + eqs + subs + trials
	var subs_max: int = Data.subevents_list.size() + 1 + 10 + 1  # subevents.json ＋ 紅白 ＋ 任意ボス10 ＋ 幕間うぶすな
	var total_max = 12 + Data.poem_lines_list.size() + books_max + en_max + odds_max + Data.equipment_list.size() + subs_max + trials_max
	var pct = (float(total_got) / float(maxi(1, total_max))) * 100.0
	return {
		"babes": babes, "poems": poems, "books": books, "books_max": books_max, "enemies": en_def, "enemies_max": en_max,
		"oddities": odds, "oddities_max": odds_max, "equips": eqs, "equips_max": Data.equipment_list.size(),
		"subs": subs, "subs_max": subs_max, "trials": trials, "trials_max": trials_max, "pct": pct
	}


func preview_member_stats_with_equip(member_id: String, slot_idx: int, new_eq_id: String) -> Dictionary:
	var m = get_party_member(member_id)
	if m.is_empty():
		return {}
	var sim: Dictionary = m.duplicate(true)
	var eqs: Array = sim.get("equips", [])
	while eqs.size() <= slot_idx:
		eqs.append("")
	# Avoid duplicating same equip in both slots during preview
	for i in range(eqs.size()):
		if i != slot_idx and eqs[i] == new_eq_id and new_eq_id != "":
			eqs[i] = ""
	eqs[slot_idx] = new_eq_id
	var clean: Array = []
	for e in eqs:
		if str(e) != "":
			clean.append(str(e))
	sim["equips"] = clean
	return get_member_stats(sim)


func auto_equip_best(member_id: String) -> String:
	var m = get_party_member(member_id)
	if m.is_empty():
		return ""
	var owned = get_owned_equips()
	# Filter to equips not worn by OTHER members
	var pool: Array = []
	for eid in owned:
		var w = is_equip_worn_by(eid)
		if w == "" or w == member_id:
			pool.append(eid)
	if pool.is_empty():
		return "あいている 概念が ありません。"
	# Score each equip by role weights
	var weights = {"hp": 1.0, "atk": 1.5, "def": 1.0, "spr": 1.2, "spd": 1.0, "luk": 0.8}
	if member_id == "rou":
		weights = {"hp": 1.4, "atk": 1.8, "def": 1.4, "spr": 0.6, "spd": 0.8, "luk": 0.6}
	elif member_id == "koorogi":
		weights = {"hp": 0.9, "atk": 0.7, "def": 0.8, "spr": 1.8, "spd": 1.4, "luk": 1.2}
	elif member_id == "kami":
		weights = {"hp": 1.2, "atk": 0.4, "def": 1.0, "spr": 2.2, "spd": 1.0, "luk": 0.8}
	var scored: Array = []
	for eid in pool:
		if eid == "eq_gainen":
			continue
		var eff: Dictionary = Data.equipment.get(eid, {}).get("effect", {})
		var sc = 0.0
		for k in weights.keys():
			sc += float(eff.get(k, 0.0)) * float(weights[k]) * 100.0
			var flat_v: float = float(eff.get(str(k) + "_flat", 0.0))
			if flat_v != 0.0:
				sc += flat_v * float(weights[k]) * (0.6 if str(k) == "hp" else 1.8)
		sc += float(eff.get("crit_add", 0)) * 0.5
		sc += float(eff.get("regen_ratio", 0.0)) * 180.0
		sc += float(eff.get("uta_power", 0.0)) * 120.0
		if eff.get("endure_once", false): sc += 15.0
		scored.append({"id": eid, "score": sc})
	scored.sort_custom(func(a, b): return a["score"] > b["score"])
	var pick1: String = scored[0]["id"] if scored.size() >= 1 else ""
	var pick2: String = scored[1]["id"] if scored.size() >= 2 else ""
	if pool.has("eq_gainen") and scored.size() >= 1 and scored[0]["score"] > (scored[1]["score"] if scored.size() >= 2 else 0.0) * 1.15:
		pick2 = "eq_gainen"
	equip_concept(member_id, 0, pick1)
	if pick2 != "":
		equip_concept(member_id, 1, pick2)
	var n1 = str(Data.equipment.get(pick1, {}).get("name", "なし")) if pick1 != "" else "なし"
	var n2 = str(Data.equipment.get(pick2, {}).get("name", "なし")) if pick2 != "" else "なし"
	return "おすすめ概念を そうびした！（%s / %s）" % [n1, n2]


func release_all_movement_inputs() -> void:
	for act in ["move_up", "move_down", "move_left", "move_right", "dash", "jump", "gaze"]:
		Input.action_release(act)
	if active_field != null and is_instance_valid(active_field):
		var tc = active_field.get("touch_controls")
		if tc != null and is_instance_valid(tc) and tc.has_method("_force_release_all"):
			tc._force_release_all()


func change_to_field(target_map: String, target_pos: Vector2i = Vector2i(-1, -1), auto_event: String = "") -> void:
	release_all_movement_inputs()
	map_id = target_map
	visited_maps[target_map] = true
	if target_pos.x >= 0 and target_pos.y >= 0:
		player_tile = target_pos
	else:
		player_tile = _get_map_default_spawn(target_map)
	pending_transition = {"auto_event": auto_event}
	# Update chapter & autosave on chapter entry
	var new_ch = _chapter_for_map(target_map)
	var entered_new_chapter = new_ch > chapter and not hourglass_return_active
	if entered_new_chapter:
		chapter = new_ch
		if SaveManager:
			SaveManager.save_autosave()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/field/field_scene.tscn")


func _chapter_for_map(mid: String) -> int:
	if mid.begins_with("m00"):
		return 0
	if mid.begins_with("m1"):
		return 1
	if mid.begins_with("m2"):
		return 2
	if mid.begins_with("m3"):
		return 3
	if mid.begins_with("m4") or mid.begins_with("m5"):
		return 4
	if mid.begins_with("m6"):
		return 5
	return chapter


func _get_map_default_spawn(mid: String) -> Vector2i:
	var md: Dictionary = Data.get_map_data(mid)
	for obj in md.get("objects", []):
		if obj.get("ch", "") == "*":
			return Vector2i(int(obj["x"]), int(obj["y"]))
	return Vector2i(2, 2)


func to_save_dict() -> Dictionary:
	return {
		"version": 2,
		"saved_at": Time.get_datetime_string_from_system(),
		"chapter": chapter,
		"map_id": map_id,
		"position": [player_tile.x, player_tile.y],
		"facing": [player_facing.x, player_facing.y],
		"hero_name": hero_name,
		"is_night": is_night,
		"is_carrying_soul_lamp": is_carrying_soul_lamp,
		"hourglass_return_active": hourglass_return_active,
		"mohemohe_shift": mohemohe_shift,
		"visited_maps": visited_maps.duplicate(true),
		"ng_plus_cycle": ng_plus_cycle,
		"win_streak": win_streak,
		"best_win_streak": best_win_streak,
		"party": party.duplicate(true),
		"rage": rage,
		"rou_rage": rou_rage,
		"birobiro": birobiro,
		"items": items.duplicate(true),
		"flags": flags.duplicate(true),
		"play_seconds": int(play_seconds),
		"unspent_sand_grains": unspent_sand_grains,
		"vegetables_bought_total": vegetables_bought_total,
		"large_vegetables_bought": large_vegetables_bought,
		"ate_any_vegetable": ate_any_vegetable,
		"next_battle_bonus_joy": next_battle_bonus_joy,
		"active_subevents": active_subevents.duplicate(true),
		"zukan": {
			"enemies_defeated": zukan_enemies_defeated.duplicate(true),
			"enemies_scanned": zukan_enemies_scanned.duplicate(true),
			"npcs_met": zukan_npcs_met.duplicate(true),
			"skills_learned": zukan_skills_learned.duplicate(true),
			"shop_eaten": zukan_shop_eaten.duplicate(true),
			"three_eyes_seen": three_eyes_seen.duplicate(true),
			"bgms_heard": zukan_bgms_heard.duplicate(true),
		}
	}


func mark_bgm_heard(asset_id: String, save_global: bool = true) -> void:
	if asset_id == "" or not asset_id.begins_with("bgm_"):
		return
	zukan_bgms_heard[asset_id] = true
	var g_heard: Variant = settings.get("bgms_heard", {})
	var g_dict: Dictionary = g_heard if g_heard is Dictionary else {}
	if not g_dict.has(asset_id):
		g_dict[asset_id] = true
		settings["bgms_heard"] = g_dict
		if save_global and SaveManager != null:
			SaveManager.save_settings()


func has_heard_bgm(asset_id: String) -> bool:
	if zukan_bgms_heard.has(asset_id):
		return true
	var g_heard: Variant = settings.get("bgms_heard", {})
	if g_heard is Dictionary and g_heard.has(asset_id):
		return true
	return false


func _backfill_heard_bgms() -> void:
	# 既存セーブデータ向け：すでに訪れたマップや倒したボスの曲は解放済みとして引き継ぐ
	zukan_bgms_heard["bgm_title"] = true
	zukan_bgms_heard["bgm_hakoniwa"] = true
	if AudioManager != null:
		for mid in visited_maps.keys():
			var mb: String = AudioManager.get_bgm_for_map(str(mid))
			if mb != "":
				zukan_bgms_heard[mb] = true
		if visited_maps.has("m80_ubusuna"):
			zukan_bgms_heard["bgm_m80_morning"] = true
			if is_night:
				zukan_bgms_heard["bgm_m80_night"] = true
	if not zukan_enemies_defeated.is_empty():
		zukan_bgms_heard["bgm_battle"] = true
	if visited_maps.has("m20_dovecote_1f") or visited_maps.has("m21_hell"):
		zukan_bgms_heard["bgm_battle_ch2"] = true
	if visited_maps.has("m30_gate") or visited_maps.has("m31_corridor"):
		zukan_bgms_heard["bgm_battle_ch3"] = true
	if visited_maps.has("m43_cage_rim"):
		zukan_bgms_heard["bgm_battle_rim"] = true
	if visited_maps.has("m60_sunanosoko"):
		zukan_bgms_heard["bgm_battle_sand"] = true
	if zukan_enemies_defeated.has("e_kyousan_yuurei"):
		zukan_bgms_heard["bgm_battle_spectre"] = true
	var boss_bgm_map: Dictionary = {
		"b_kantokukan": "bgm_boss_kantokukan",
		"b_koutei": "bgm_boss_koutei",
		"b_kinnokezume": "bgm_boss_kinnokezume",
		"b_utagau": "bgm_utagau",
		"b_shusendo": "bgm_boss_shusendo",
		"b_yaldabaoth": "bgm_yaldabaoth",
		"b_tenbin": "bgm_boss_tenbin",
		"b_archetype": "bgm_archetype",
		"b_windfarm": "bgm_boss_windfarm",
		"b_greenhouse": "bgm_boss_greenhouse",
		"b_belltower": "bgm_boss_belltower",
		"b_observatory": "bgm_boss_observatory",
		"b_lighthouse": "bgm_boss_lighthouse",
		"b_sunken_choir": "bgm_boss_sunken_choir",
		"b_mk_nemuraseya": "bgm_boss_nemuraseya",
		"b_mk_sanba": "bgm_boss_sanba",
		"b_seiai": "bgm_boss_seiai",
		"b_dionysus": "bgm_boss_dionysus",
		"b_seido": "bgm_boss_seido",
		"b_myakuutsu": "bgm_boss_myakuutsu",
		"b_tenkyu_nabe": "bgm_boss_tenkyu_nabe",
		"b_kanashimi": "bgm_boss_kanashimi",
		"b_babel_nimrod": "bgm_boss_babel",
		"b_babel_balal": "bgm_boss_babel",
		"b_babel_ziggurat": "bgm_boss_babel",
		"b_babel_koe": "bgm_boss_babel",
	}
	for bid in boss_bgm_map.keys():
		if zukan_enemies_defeated.has(bid):
			zukan_bgms_heard[str(boss_bgm_map[bid])] = true
	if int(flags.get("babel_best", 0)) > 0:
		zukan_bgms_heard["bgm_m90_babel"] = true
	if bool(flags.get("ch4_boss_done", false)):
		zukan_bgms_heard["bgm_m50_hakoniwa_end"] = true
	var g_heard: Variant = settings.get("bgms_heard", {})
	if g_heard is Dictionary:
		for bk in g_heard.keys():
			zukan_bgms_heard[str(bk)] = true


func from_save_dict(d: Dictionary) -> void:
	chapter = int(d.get("chapter", 0))
	map_id = str(d.get("map_id", "m00_hakoniwa"))
	var pos: Array = d.get("position", [9, 6])
	player_tile = Vector2i(int(pos[0]), int(pos[1]))
	var fac: Array = d.get("facing", [0, 1])
	player_facing = Vector2i(int(fac[0]), int(fac[1]))
	hero_name = str(d.get("hero_name", "ベニ"))
	is_night = bool(d.get("is_night", false))
	is_carrying_soul_lamp = bool(d.get("is_carrying_soul_lamp", false))
	hourglass_return_active = bool(d.get("hourglass_return_active", false))
	mohemohe_shift = int(d.get("mohemohe_shift", 0))
	visited_maps = d.get("visited_maps", {}).duplicate(true)
	visited_maps[map_id] = true
	ng_plus_cycle = int(d.get("ng_plus_cycle", 0))
	win_streak = int(d.get("win_streak", 0))
	best_win_streak = int(d.get("best_win_streak", 0))
	party = d.get("party", []).duplicate(true)
	for m in party:
		if not m.has("sand_bonus"):
			m["sand_bonus"] = {"hp": 0, "atk": 0, "def": 0, "spr": 0, "spd": 0, "luk": 0}
		if not m.has("statuses"):
			m["statuses"] = []
		if not m.has("equips"):
			m["equips"] = []
	rage = int(d.get("rage", 0))
	rou_rage = int(d.get("rou_rage", 0))
	birobiro = int(d.get("birobiro", 0))
	items = d.get("items", {}).duplicate(true)
	flags = d.get("flags", {}).duplicate(true)
	play_seconds = float(d.get("play_seconds", 0))
	unspent_sand_grains = int(d.get("unspent_sand_grains", 0))
	vegetables_bought_total = int(d.get("vegetables_bought_total", 0))
	large_vegetables_bought = int(d.get("large_vegetables_bought", 0))
	ate_any_vegetable = bool(d.get("ate_any_vegetable", false))
	next_battle_bonus_joy = int(d.get("next_battle_bonus_joy", 0))
	active_subevents = d.get("active_subevents", []).duplicate(true)
	var zk: Dictionary = d.get("zukan", {})
	zukan_enemies_defeated = zk.get("enemies_defeated", {}).duplicate(true)
	zukan_enemies_scanned = zk.get("enemies_scanned", {}).duplicate(true)
	zukan_npcs_met = zk.get("npcs_met", {}).duplicate(true)
	zukan_skills_learned = zk.get("skills_learned", {}).duplicate(true)
	zukan_shop_eaten = zk.get("shop_eaten", {}).duplicate(true)
	three_eyes_seen = zk.get("three_eyes_seen", {}).duplicate(true)
	zukan_bgms_heard = zk.get("bgms_heard", {}).duplicate(true)
	_backfill_heard_bgms()
	for m in party:
		sync_member_skills(m)
	roll_next_encounter_steps()


# =========================================================
# DEBUG MODE HELPERS (Unlocked via Hakoniwa Balloon: 1776)
# =========================================================
func debug_set_party_level(new_lv: int) -> int:
	var lv_cap: int = int(Data.battle_constants.get("level_cap", 60))
	var clamped: int = clampi(new_lv, 1, lv_cap)
	for m in party:
		m["lv"] = clamped
		m["exp"] = 0
		sync_member_skills(m)
		var st = get_member_stats(m)
		m["hp"] = st["max_hp"]
	state_changed.emit()
	return clamped


func debug_recruit_all_party() -> void:
	for cid in ["rou", "koorogi", "kami"]:
		if not has_party_member(cid):
			add_party_member(cid)
	state_changed.emit()


func debug_unlock_all_maps() -> void:
	for mid in Data.maps.keys():
		visited_maps[str(mid)] = true
	state_changed.emit()


func debug_unlock_all_equips() -> void:
	for eq in Data.equipment_list:
		grant_equip(str(eq["id"]))
	state_changed.emit()


func debug_unlock_all_zukan_and_books() -> void:
	for b in Data.books_list:
		flags[str(b.get("flag", b["id"] + "_read"))] = true
	for o in Data.oddities_list:
		var cflag: String = str(o.get("count_flag", "nonsense_" + str(o["id"]) + "_count"))
		if int(flags.get(cflag, 0)) <= 0:
			flags[cflag] = 1
	for e in Data.enemies_list:
		var zid: String = str(e.get("zukan_id", e["id"]))
		zukan_enemies_defeated[zid] = true
		zukan_enemies_scanned[zid] = true
	state_changed.emit()


func debug_apply_story_stage(stage_idx: int) -> String:
	var names: Array = [
		"序章（はこにわ）",
		"第1章開始（プロレ加入）",
		"第1章クリア（第2章へ）",
		"第2章クリア（第3章・なめくじ加入）",
		"第3章クリア（終章・神加入）",
		"終章・ヤルダバオト解放（鳥籠の敵7種撃破）",
		"本編クリア（外伝・砂粒の底解放）",
		"全イベント・全マップ・全ボス解放",
	]
	var idx: int = clampi(stage_idx, 0, names.size() - 1)
	if idx >= 1:
		chapter = maxi(chapter, 1)
		flags["prologue_done"] = true
		flags["prologue_intro_seen"] = true
		flags["ch1_intro_seen"] = true
		flags["ch1_rou_joined"] = true
		if not has_party_member("rou"):
			add_party_member("rou")
		visited_maps["m10_meadow"] = true
		visited_maps["m11_web"] = true
	if idx >= 2:
		chapter = maxi(chapter, 2)
		flags["ch1_boss_done"] = true
		flags["ch2_intro_seen"] = true
		visited_maps["m20_dovecote_1f"] = true
		visited_maps["m20_dovecote_2f"] = true
		visited_maps["m21_hell"] = true
	if idx >= 3:
		chapter = maxi(chapter, 3)
		flags["ch2_tendo_done"] = true
		flags["ch2_boss_done"] = true
		flags["ch3_intro_seen"] = true
		flags["ch2_koorogi_joined"] = true
		if not has_party_member("koorogi"):
			add_party_member("koorogi")
		visited_maps["m30_gate"] = true
		visited_maps["m31_corridor"] = true
		visited_maps["m32_throne"] = true
	if idx >= 4:
		chapter = maxi(chapter, 4)
		flags["ch3_gate_open"] = true
		flags["ch3_boss_done"] = true
		flags["ch4_intro_seen"] = true
		flags["ch3_kami_joined"] = true
		if not has_party_member("kami"):
			add_party_member("kami")
		visited_maps["m40_shore"] = true
		visited_maps["m41_lighthouse"] = true
		visited_maps["m42_sunken_choir"] = true
		visited_maps["m43_cage_rim"] = true
	if idx >= 5:
		flags["ch4_hibari_talked"] = true
		for reid in ["e_rim_bar", "e_rim_eye", "e_rim_feather", "e_rim_key", "e_rim_wind", "e_rim_chorus", "e_rim_scrap"]:
			zukan_enemies_defeated[reid] = true
	if idx >= 6:
		chapter = maxi(chapter, 5)
		flags["ch4_boss_done"] = true
		flags["game_cleared"] = true
		flags["ch5_intro_seen"] = true
		visited_maps["m60_sunanosoko"] = true
	if idx >= 7:
		flags["post_tenbin_done"] = true
		flags["post_archetype_done"] = true
		debug_unlock_all_maps()
	state_changed.emit()
	return str(names[idx])


# =========================================================
# 90% COMPLETION REMAINING LOCATION GUIDE
# =========================================================
func _fmt_map_pos(mid: String, x: int, y: int) -> String:
	var mname: String = SaveManager.get_map_display_name(mid) if SaveManager else mid
	if x >= 0 and y >= 0:
		return "%s (%d, %d)" % [mname, x, y]
	return mname


func get_remaining_hints(category: String) -> Array:
	var out: Array = []
	match category:
		"babes":
			var babe_defs: Array = [
				{"flag": "babe_m10_2", "label": "野の花の草原 (6, 10) の大きな花を調べる"},
				{"flag": "babe_m11_1", "label": "糸の作業所 (12, 14)"},
				{"flag": "babe_m20_2", "label": "震える鳩舎2階 (4, 46) 鳩がいない部屋"},
				{"flag": "babe_m21_1", "label": "地底 (4, 20) 西の暗がり"},
				{"flag": "babe_m21_2", "label": "地底 (8, 11) まどぐちの裏"},
				{"flag": "babe_m30_1", "label": "天国の門 (17, 14) 犬の骨の山"},
				{"flag": "babe_m30_2", "label": "天国の門 (23, 14) 猫の寝床"},
				{"flag": "babe_m31_1", "label": "光と影の回廊 (8, 28) 星が消えた場所"},
				{"flag": "babe_m31_2", "label": "光と影の回廊 (60, 28) 柱の影"},
				{"flag": "babe_m40_1", "label": "天の岸辺 (30, 27) 波が引いたときだけ見える"},
				{"flag": "babe_sub_s2", "label": "野の花の草原：花を3つ調べるサブイベント"},
				{"flag": "babe_sub_s7", "label": "震える鳩舎：鳩たちに話しかけるサブイベント"},
			]
			for bd in babe_defs:
				if not bool(get_flag(str(bd["flag"]))):
					out.append("・%s" % str(bd["label"]))
		"poems":
			for p in Data.poem_lines_list:
				if not bool(get_flag(str(p["id"]))):
					var pos: Array = p.get("pos", [-1, -1])
					var px: int = int(pos[0]) if pos.size() >= 2 else -1
					var py: int = int(pos[1]) if pos.size() >= 2 else -1
					out.append("・詩句「%s…」 → %s" % [str(p.get("ja", "")).substr(0, 14), _fmt_map_pos(str(p.get("map", "")), px, py)])
		"books":
			for b in Data.books_list:
				if not bool(get_flag(str(b.get("flag", "")))):
					var pos: Array = b.get("pos", [-1, -1])
					var px: int = int(pos[0]) if pos.size() >= 2 else -1
					var py: int = int(pos[1]) if pos.size() >= 2 else -1
					out.append("・『%s』 → %s" % [str(b.get("title", "")), _fmt_map_pos(str(b.get("map", "")), px, py)])
		"enemies":
			for e in Data.get_zukan_enemies():
				var zid: String = str(e.get("zukan_id", e["id"]))
				if not zukan_enemies_defeated.has(zid):
					var orig: String = str(e.get("origin", "各地"))
					out.append("・%s → %s" % [str(e.get("name", zid)), orig])
		"oddities":
			for o in Data.oddities_list:
				if not is_oddity_found(str(o["id"])):
					var pos: Array = o.get("pos", [-1, -1])
					var px: int = int(pos[0]) if pos.size() >= 2 else -1
					var py: int = int(pos[1]) if pos.size() >= 2 else -1
					out.append("・%s → %s" % [str(o.get("name", "")), _fmt_map_pos(str(o.get("map", "")), px, py)])
		"equips":
			for eq in Data.equipment_list:
				var fl: String = str(eq.get("flag", eq["id"]))
				if not bool(get_flag(fl)):
					var wh: String = str(eq.get("where", "探索で入手"))
					out.append("・%s → %s" % [str(eq.get("name", "")), wh])
		"signs":
			for s in Data.nonsense_signs_list:
				if not bool(get_flag("sign_" + str(s["id"]))):
					var pos: Array = s.get("pos", [-1, -1])
					var px: int = int(pos[0]) if pos.size() >= 2 else -1
					var py: int = int(pos[1]) if pos.size() >= 2 else -1
					out.append("・看板 #%s → %s" % [str(s.get("id", "")), _fmt_map_pos(str(s.get("map", "")), px, py)])
		"subs":
			for sb in Data.subevents_list:
				if not bool(get_flag(str(sb.get("flag", "")))):
					var mnm: String = SaveManager.get_map_display_name(str(sb.get("map", ""))) if SaveManager else str(sb.get("map", ""))
					out.append("・%s → %s" % [str(sb.get("title", "")), mnm])
			if not bool(get_flag("sub_kouhaku_done")):
				out.append("・紅白歌合戦 → とりのすワープ『特別会場：紅白歌合戦会場』")
			var opt_bosses: Array = [
				["sub_opt_church_done", "性愛規範性", "崩れた教会 (31, 21)・最小結婚論のあと"],
				["sub_opt_windfarm_done", "風を紡ぐ巨車輪", "風車の丘 (64, 37)"],
				["sub_opt_greenhouse_done", "枯れぬ温室の女王", "ガラスの温室 (38, 32)"],
				["sub_opt_belltower_done", "舌なき大鐘の守人", "さびた鐘楼 (40, 40)"],
				["sub_opt_observatory_done", "逆天の星読み師", "まばたきの天文台 (9, 29)"],
				["sub_opt_lighthouse_done", "果ての黒灯守", "果ての灯台 (59, 26)"],
				["sub_opt_sunken_choir_done", "沈んだ聖歌隊の長", "沈んだ聖歌隊の島 (14, 31)"],
				["sub_opt_genzai_done", "みゃくうつもの", "原罪の落ちる川 (33, 11)"],
				["sub_opt_kasou_done", "かなしみ", "火葬場 (44, 22)"],
				["sub_opt_kara_done", "天球をいためる鍋", "ひびわれた殻の台所 (32, 21)"],
			]
			for ob in opt_bosses:
				if not bool(get_flag(str(ob[0]))):
					out.append("・任意ボス：%s → %s" % [str(ob[1]), str(ob[2])])
		"trials":
			var tr_defs: Array = [
				["trial_kantokukan", "真・鞭を持つ監督官"], ["trial_koutei", "真・月桂冠の皇帝"],
				["trial_utagau", "真・疑う者"], ["trial_yaldabaoth", "真・ヤルダバオト"],
				["trial_kinnokezume", "真・金の蹴爪"], ["trial_shusendo", "真・守銭奴のふくろ"],
				["trial_tenbin", "真・記憶を量る天秤"], ["trial_archetype", "真・名もなき製作者の影"],
				["trial_windfarm", "真・風を紡ぐ巨車輪"], ["trial_greenhouse", "真・枯れぬ温室の女王"],
				["trial_belltower", "真・舌なき大鐘の守人"], ["trial_observatory", "真・逆天の星読み師"],
				["trial_lighthouse", "真・果ての黒灯守"], ["trial_sunken_choir", "真・沈んだ聖歌隊の長"],
				["trial_boss_rush", "四つの手の連戦（ボスラッシュ）"],
				["trial_sanba", "真・福引きの産婆"], ["trial_seiai", "真・性愛規範性"],
			]
			for td in tr_defs:
				if not bool(get_flag(str(td[0]))):
					out.append("・%s → とりのすの試練（本編で撃破後に解放）" % str(td[1]))
	return out


func style_touch_scroll(sc: ScrollContainer) -> void:
	if sc == null:
		return
	# Enable generous touch drag deadzone so swiping a list scrolls smoothly instead of mis-tapping a skill/item
	sc.scroll_deadzone = 14
	var vbar: VScrollBar = sc.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size = Vector2(22, 0)
	var track = StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.07, 0.12, 0.90)
	track.border_color = Color(0.36, 0.32, 0.42, 0.65)
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	track.content_margin_left = 10
	track.content_margin_right = 10
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var grab = StyleBoxFlat.new()
	grab.bg_color = Color(0.78, 0.66, 0.42, 0.92)
	grab.border_color = Color(1.0, 0.92, 0.66, 0.95)
	grab.set_border_width_all(1)
	grab.set_corner_radius_all(5)
	var grab_hi = grab.duplicate()
	grab_hi.bg_color = Color(0.92, 0.80, 0.52, 0.98)
	var grab_pr = grab.duplicate()
	grab_pr.bg_color = Color(0.98, 0.86, 0.56, 1.0)
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_pr)


