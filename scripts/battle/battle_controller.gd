extends CanvasLayer
class_name BattleController

## Complete Turn-Based Command Battle System ("あらがい")
## Driven 100% by res://data/*.json (battle_constants, skill_rules, kanjou, uta,
## enemies, enemy_skill_rules, items, equipment, elements, statuses).

signal battle_finished(outcome: Dictionary)

enum Phase { START, INPUT, ORDER, ACT, ROUND_END, END }

const _TexLoader = preload("res://scripts/systems/tex_loader.gd")
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")
const MK_ENEMY_ART: Dictionary = {
	"e_mk_hone_kounotori": "e_garasutori", "e_mk_shirotama": "e_astrolabe_jelly", "e_mk_ubugi": "e_kyousan_yuurei",
	"e_mk_hankogani": "e_foghorn_crab", "e_mk_mezamashi": "e_pendulum_owl", "e_mk_heso_denwa": "e_clapper_bat",
	"b_mk_nemuraseya": "e_pendulum_owl", "b_mk_sanba": "b_shusendo",
}
var phase: int = Phase.START
var is_boss_battle: bool = false
var special_mode: String = "" # "", "tutorial", "tendo_event", "toukei_r1", "toukei_r2"
var round_num: int = 0
var can_flee: bool = true

# Shared thread resources
var joy_threads: int = 1
var woe_threads: int = 1
var was_woven_announced: bool = false

# Runtime combatants
var allies: Array = []
var enemies: Array = []

# Input state
var input_member_idx: int = 0
var menu_depth: int = 0 # 0=root cmd, 1=sub(family/genre/item/guard_thread), 2=skill, 3=target
var root_cursor: int = 0
var sub_cursor: int = 0
var skill_cursor: int = 0
var target_cursor: int = 0
var target_is_ally: bool = false
var pending_cmd_type: String = "" # "kanjou", "uta", "guard", "item", "gaze", "flee"
var pending_group_list: Array = []
var pending_skill_list: Array = []
var pending_chosen_skill: Dictionary = {}
var pending_item_key: String = ""
var queued_actions: Dictionary = {} # ally_idx -> action dict
var last_used_skill: Dictionary = {} # char_id -> skill_id
var blueberry_used: bool = false
var song_streak_count: int = 0
var utagau_cough_cooldown: int = 0
var show_info_popup: bool = false
var ally_quote_counts: Dictionary = {}
var last_battle_quote: String = ""
var auto_battle: bool = false
var _auto_dispatching: bool = false
var auto_kanjou_total: int = 0
var auto_uta_total: int = 0
var battle_speed: int = 1
var round_harmony_chain: int = 0
var _touch_preview_idx: int = -1

# UI Nodes
var bg_rect: TextureRect
var enemy_row: HBoxContainer
var _enemy_row_base_pos: Vector2 = Vector2(20, 36)
var enemy_nodes: Array = []
var ally_row: HBoxContainer
var ally_cards: Array = []
var thread_bar_panel: PanelContainer
var thread_label: Label
var speed_toggle_btn: Button
var auto_toggle_btn: Button
var _auto_on_style: StyleBoxFlat
var _auto_off_style: StyleBoxFlat
var log_panel: PanelContainer
var log_label: Label
var quote_label: Label
var cmd_panel: PanelContainer
var cmd_scroll: ScrollContainer
var cmd_title: Label
var cmd_list: VBoxContainer
var _sel_style: StyleBoxFlat
var _sel_dis_style: StyleBoxFlat
var desc_label: Label
var info_popup: PanelContainer
var info_popup_label: Label
var fx_overlay: TextureRect
var hint_label: Label

var _waiting_ok: bool = false
var _tex_cache: Dictionary = {}
var _anim_time: float = 0.0
var _enemy_hit_timers: Dictionary = {}
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sel_style = StyleBoxFlat.new()
	_sel_style.bg_color = Color(0.48, 0.16, 0.22, 1.0)
	_sel_style.border_width_left = 2
	_sel_style.border_width_top = 2
	_sel_style.border_width_right = 2
	_sel_style.border_width_bottom = 2
	_sel_style.border_color = Color(1.0, 0.90, 0.45, 1.0)
	_sel_style.content_margin_left = 5.0
	_sel_style.content_margin_top = 1.0
	_sel_style.content_margin_right = 5.0
	_sel_style.content_margin_bottom = 1.0

	_sel_dis_style = StyleBoxFlat.new()
	_sel_dis_style.bg_color = Color(0.24, 0.14, 0.18, 0.9)
	_sel_dis_style.border_width_left = 2
	_sel_dis_style.border_width_top = 2
	_sel_dis_style.border_width_right = 2
	_sel_dis_style.border_width_bottom = 2
	_sel_dis_style.border_color = Color(0.75, 0.55, 0.42, 0.9)
	_sel_dis_style.content_margin_left = 5.0
	_sel_dis_style.content_margin_top = 1.0
	_sel_dis_style.content_margin_right = 5.0
	_sel_dis_style.content_margin_bottom = 1.0

	_auto_on_style = StyleBoxFlat.new()
	_auto_on_style.bg_color = Color(0.58, 0.22, 0.18, 1.0)
	_auto_on_style.border_width_left = 1
	_auto_on_style.border_width_top = 1
	_auto_on_style.border_width_right = 1
	_auto_on_style.border_width_bottom = 1
	_auto_on_style.border_color = Color(1.0, 0.88, 0.42, 1.0)
	_auto_on_style.content_margin_left = 6.0
	_auto_on_style.content_margin_top = 1.0
	_auto_on_style.content_margin_right = 6.0
	_auto_on_style.content_margin_bottom = 1.0

	_auto_off_style = StyleBoxFlat.new()
	_auto_off_style.bg_color = Color(0.14, 0.13, 0.18, 0.95)
	_auto_off_style.border_width_left = 1
	_auto_off_style.border_width_top = 1
	_auto_off_style.border_width_right = 1
	_auto_off_style.border_width_bottom = 1
	_auto_off_style.border_color = Color(0.45, 0.42, 0.52, 0.9)
	_auto_off_style.content_margin_left = 6.0
	_auto_off_style.content_margin_top = 1.0
	_auto_off_style.content_margin_right = 6.0
	_auto_off_style.content_margin_bottom = 1.0

	_build_ui()


func _load_tex(path: String) -> Texture2D:
	return _TexLoader.load_tex(path)


func _build_ui() -> void:
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	bg_rect = TextureRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(bg_rect)

	# Top thread & weave bar + Auto-Battle toggle button
	thread_bar_panel = PanelContainer.new()
	thread_bar_panel.position = Vector2(12, 6)
	thread_bar_panel.size = Vector2(616, 26)
	root.add_child(thread_bar_panel)

	var top_h = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	thread_bar_panel.add_child(top_h)

	thread_label = Label.new()
	thread_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thread_label.add_theme_font_size_override("font_size", 10)
	thread_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thread_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_h.add_child(thread_label)

	var info_btn = Button.new()
	info_btn.text = "敵情報"
	info_btn.focus_mode = Control.FOCUS_NONE
	info_btn.custom_minimum_size = Vector2(54, 18)
	info_btn.add_theme_font_size_override("font_size", 9)
	info_btn.pressed.connect(func():
		show_info_popup = not show_info_popup
		_refresh_info_popup()
		AudioManager.play_se("se_ok" if show_info_popup else "se_cancel")
	)
	top_h.add_child(info_btn)

	var back_btn = Button.new()
	back_btn.text = "← もどる"
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.custom_minimum_size = Vector2(64, 18)
	back_btn.add_theme_font_size_override("font_size", 9)
	back_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.78))
	back_btn.pressed.connect(func():
		Input.action_press("cancel")
		get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release("cancel"))
	)
	top_h.add_child(back_btn)

	speed_toggle_btn = Button.new()
	speed_toggle_btn.focus_mode = Control.FOCUS_NONE
	speed_toggle_btn.custom_minimum_size = Vector2(44, 18)
	speed_toggle_btn.add_theme_font_size_override("font_size", 9)
	speed_toggle_btn.pressed.connect(_toggle_battle_speed)
	top_h.add_child(speed_toggle_btn)

	auto_toggle_btn = Button.new()
	auto_toggle_btn.focus_mode = Control.FOCUS_NONE
	auto_toggle_btn.custom_minimum_size = Vector2(106, 18)
	auto_toggle_btn.add_theme_font_size_override("font_size", 9)
	auto_toggle_btn.pressed.connect(_toggle_auto_battle)
	top_h.add_child(auto_toggle_btn)

	# Enemy arena area
	enemy_row = HBoxContainer.new()
	enemy_row.position = Vector2(20, 36)
	enemy_row.size = Vector2(600, 138)
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 18)
	root.add_child(enemy_row)

	# FX overlay
	fx_overlay = TextureRect.new()
	fx_overlay.position = Vector2(288, 84)
	fx_overlay.size = Vector2(64, 64)
	fx_overlay.visible = false
	root.add_child(fx_overlay)

	# Ally status cards strip
	ally_row = HBoxContainer.new()
	ally_row.position = Vector2(12, 178)
	ally_row.size = Vector2(616, 58)
	ally_row.add_theme_constant_override("separation", 6)
	root.add_child(ally_row)

	# Bottom left: command menu
	cmd_panel = PanelContainer.new()
	cmd_panel.position = Vector2(12, 240)
	cmd_panel.size = Vector2(256, 104)
	root.add_child(cmd_panel)

	var cmd_v = VBoxContainer.new()
	cmd_v.add_theme_constant_override("separation", 2)
	cmd_panel.add_child(cmd_v)

	var cmd_head = HBoxContainer.new()
	cmd_head.add_theme_constant_override("separation", 4)
	cmd_v.add_child(cmd_head)

	cmd_title = Label.new()
	cmd_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_title.add_theme_font_size_override("font_size", 11)
	cmd_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	cmd_head.add_child(cmd_title)

	var btn_sc_up = Button.new()
	btn_sc_up.text = "▲"
	btn_sc_up.focus_mode = Control.FOCUS_NONE
	btn_sc_up.custom_minimum_size = Vector2(24, 18)
	btn_sc_up.add_theme_font_size_override("font_size", 9)
	btn_sc_up.pressed.connect(func():
		cmd_scroll.scroll_vertical = maxi(0, cmd_scroll.scroll_vertical - 56)
		AudioManager.play_se("se_cursor")
	)
	cmd_head.add_child(btn_sc_up)

	var btn_sc_dn = Button.new()
	btn_sc_dn.text = "▼"
	btn_sc_dn.focus_mode = Control.FOCUS_NONE
	btn_sc_dn.custom_minimum_size = Vector2(24, 18)
	btn_sc_dn.add_theme_font_size_override("font_size", 9)
	btn_sc_dn.pressed.connect(func():
		cmd_scroll.scroll_vertical = cmd_scroll.scroll_vertical + 56
		AudioManager.play_se("se_cursor")
	)
	cmd_head.add_child(btn_sc_dn)

	cmd_scroll = ScrollContainer.new()
	cmd_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cmd_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cmd_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	Game.style_touch_scroll(cmd_scroll)
	cmd_v.add_child(cmd_scroll)

	cmd_list = VBoxContainer.new()
	cmd_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_list.add_theme_constant_override("separation", 2)
	cmd_scroll.add_child(cmd_list)

	# Bottom right: battle log & skill description & companion quote
	log_panel = PanelContainer.new()
	log_panel.position = Vector2(274, 240)
	log_panel.size = Vector2(354, 104)
	root.add_child(log_panel)

	var log_v = VBoxContainer.new()
	log_v.add_theme_constant_override("separation", 2)
	log_panel.add_child(log_v)

	log_label = Label.new()
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 11)
	log_v.add_child(log_label)

	desc_label = Label.new()
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 10)
	desc_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.78))
	log_v.add_child(desc_label)

	quote_label = Label.new()
	quote_label.add_theme_font_size_override("font_size", 10)
	quote_label.add_theme_color_override("font_color", Color(0.94, 0.82, 0.62))
	log_v.add_child(quote_label)

	# Control hint bar
	hint_label = Label.new()
	hint_label.position = Vector2(14, 345)
	hint_label.size = Vector2(612, 14)
	hint_label.add_theme_font_size_override("font_size", 9)
	hint_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	var is_touch_b: bool = Game.is_android or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()
	hint_label.text = "コマンドをタップで説明確認 ／ ダブルタップ・長押しで決定" if is_touch_b else Game.get_control_hint("battle")
	root.add_child(hint_label)

	# Tab enemy detail popup
	info_popup = PanelContainer.new()
	info_popup.position = Vector2(120, 52)
	info_popup.size = Vector2(400, 150)
	info_popup.visible = false
	root.add_child(info_popup)

	info_popup_label = Label.new()
	info_popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_popup_label.add_theme_font_size_override("font_size", 11)
	info_popup.add_child(info_popup_label)


func start_battle(enemy_ids: Array, boss: bool = false, mode: String = "") -> void:
	is_boss_battle = boss
	special_mode = mode
	can_flee = (not boss) and (mode == "")
	round_num = 0
	blueberry_used = false
	song_streak_count = 0
	utagau_cough_cooldown = 0
	ally_quote_counts.clear()
	last_used_skill.clear()
	var auto_ok: bool = Game.is_auto_battle_unlocked() if Game.has_method("is_auto_battle_unlocked") else bool(Game.settings.get("auto_battle_unlocked", false))
	var is_hor: bool = Game.is_horror() if Game.has_method("is_horror") else bool(Game.flags.get("horror_mode", false))
	auto_battle = bool(Game.settings.get("auto_battle", false)) and auto_ok
	if is_hor and get_node_or_null("HorrorOverlay") == null:
		var hov = load("res://scripts/ui/horror_overlay.gd").new()
		hov.name = "HorrorOverlay"
		hov.whispers = false
		hov.layer = layer + 1
		add_child(hov)
	if auto_toggle_btn != null:
		auto_toggle_btn.visible = auto_ok
	_auto_dispatching = false
	auto_kanjou_total = 0
	auto_uta_total = 0
	_refresh_auto_button()

	# Background & BGM
	var bg_ch = clampi(Game.chapter if Game.chapter >= 1 else 1, 1, 4)
	if Game.map_id == "m70_kouhaku" or enemy_ids.has("e_kyousan_yuurei"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_kouhaku.png")
	elif special_mode.begins_with("ult_") or Game.map_id == "m60_sunanosoko" or enemy_ids.has("b_archetype") or enemy_ids.has("b_tenbin"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_ch5.png")
	elif Game.map_id == "m90_babel" and Data.has_tex("res://art/backgrounds/bg_battle_babel.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_babel.png")
	elif Game.map_id == "m25_kasou" and Data.has_tex("res://art/backgrounds/bg_battle_kasou.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_kasou.png")
	elif Game.map_id == "m35_kara" and Data.has_tex("res://art/backgrounds/bg_battle_kara.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_kara.png")
	elif Game.map_id == "m34_neither" and Data.has_tex("res://art/backgrounds/bg_battle_neither.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_neither.png")
	elif Game.map_id == "m24_genzai" and Data.has_tex("res://art/backgrounds/bg_battle_genzai.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_genzai.png")
	elif Game.map_id == "m23_thames" and Data.has_tex("res://art/backgrounds/bg_battle_thames.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_thames.png")
	elif Game.map_id in ["m80_ubusuna", "m81_tokoyoru", "m82_kujibiki"] and Data.has_tex("res://art/backgrounds/bg_battle_ubusuna.png"):
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_ubusuna.png")
	else:
		bg_rect.texture = _load_tex("res://art/backgrounds/bg_battle_ch%d.png" % bg_ch)
	var bbgm_mode: String = str(Game.settings.get("battle_bgm_mode", "battle"))
	var should_play_battle_bgm: bool = (bbgm_mode == "battle") or (bbgm_mode == "boss_only" and is_boss_battle)
	if should_play_battle_bgm:
		if enemy_ids.has("b_archetype"):
			AudioManager.play_bgm("bgm_archetype")
		elif enemy_ids.has("b_tenbin"):
			AudioManager.play_bgm("bgm_boss_tenbin")
		elif enemy_ids.has("b_yaldabaoth"):
			AudioManager.play_bgm("bgm_yaldabaoth")
		elif enemy_ids.has("b_shusendo"):
			AudioManager.play_bgm("bgm_boss_shusendo")
		elif enemy_ids.has("b_mk_sanba"):
			AudioManager.play_bgm("bgm_boss_sanba")
		elif enemy_ids.has("b_myakuutsu"):
			AudioManager.play_bgm("bgm_boss_myakuutsu")
		elif Game.map_id == "m90_babel" or enemy_ids.has("b_babel_nimrod") or enemy_ids.has("b_babel_balal") or enemy_ids.has("b_babel_ziggurat") or enemy_ids.has("b_babel_koe"):
			AudioManager.play_bgm("bgm_boss_babel")
		elif enemy_ids.has("b_kanashimi"):
			AudioManager.play_bgm("bgm_boss_kanashimi")
		elif enemy_ids.has("b_tenkyu_nabe"):
			AudioManager.play_bgm("bgm_boss_tenkyu_nabe")
		elif enemy_ids.has("b_seido"):
			AudioManager.play_bgm("bgm_boss_seido")
		elif enemy_ids.has("b_dionysus"):
			AudioManager.play_bgm("bgm_boss_dionysus")
		elif enemy_ids.has("b_seiai"):
			AudioManager.play_bgm("bgm_boss_seiai")
		elif enemy_ids.has("b_mk_nemuraseya"):
			AudioManager.play_bgm("bgm_boss_nemuraseya")
		elif enemy_ids.has("b_utagau"):
			AudioManager.play_bgm("bgm_utagau")
		elif enemy_ids.has("b_kinnokezume"):
			AudioManager.play_bgm("bgm_boss_kinnokezume")
		elif enemy_ids.has("b_koutei"):
			AudioManager.play_bgm("bgm_boss_koutei")
		elif enemy_ids.has("b_kantokukan"):
			AudioManager.play_bgm("bgm_boss_kantokukan")
		elif enemy_ids.has("b_windfarm"):
			AudioManager.play_bgm("bgm_boss_windfarm")
		elif enemy_ids.has("b_greenhouse"):
			AudioManager.play_bgm("bgm_boss_greenhouse")
		elif enemy_ids.has("b_belltower"):
			AudioManager.play_bgm("bgm_boss_belltower")
		elif enemy_ids.has("b_observatory"):
			AudioManager.play_bgm("bgm_boss_observatory")
		elif enemy_ids.has("b_lighthouse"):
			AudioManager.play_bgm("bgm_boss_lighthouse")
		elif enemy_ids.has("b_sunken_choir"):
			AudioManager.play_bgm("bgm_boss_sunken_choir")
		elif enemy_ids.has("e_kyousan_yuurei"):
			AudioManager.play_bgm("bgm_battle_spectre")
		elif is_boss_battle:
			AudioManager.play_bgm("bgm_boss")
		elif Game.map_id == "m43_cage_rim" or (enemy_ids.size() > 0 and str(enemy_ids[0]).begins_with("e_rim_")):
			AudioManager.play_bgm("bgm_battle_rim")
		elif Game.map_id == "m60_sunanosoko":
			AudioManager.play_bgm("bgm_battle_sand")
		elif Game.map_id in ["m30_gate", "m31_corridor", "m32_throne", "m33_observatory", "m34_neither", "m35_kara"]:
			AudioManager.play_bgm("bgm_battle_ch3")
		elif Game.map_id in ["m20_dovecote_1f", "m20_dovecote_2f", "m21_hell", "m21_hell_under", "m21_hell_cockpit", "m22_belltower", "m23_thames", "m24_genzai", "m25_kasou"]:
			AudioManager.play_bgm("bgm_battle_ch2")
		else:
			AudioManager.play_bgm("bgm_battle")
		var b_id: String = AudioManager.current_bgm_id
		if b_id != "" and b_id.begins_with("bgm_"):
			if Game.has_method("mark_bgm_heard"):
				Game.mark_bgm_heard(b_id, true)
			else:
				var g_h: Variant = Game.settings.get("bgms_heard", {})
				var g_d: Dictionary = g_h if g_h is Dictionary else {}
				if not g_d.has(b_id):
					g_d[b_id] = true
					Game.settings["bgms_heard"] = g_d
					if SaveManager != null:
						SaveManager.save_settings()

	# Init threads from battle_constants + equipment + 蛇舐め + wild deer
	battle_speed = 2 if int(Game.settings.get("battle_speed", 1)) >= 2 else 1
	round_harmony_chain = 0
	_refresh_speed_button()
	var ts: Dictionary = Data.battle_constants.get("thread_start", {"joy": 1, "woe": 1})
	joy_threads = int(ts.get("joy", 1)) + Game.next_battle_bonus_joy
	woe_threads = int(ts.get("woe", 1))
	Game.next_battle_bonus_joy = 0
	if Game.get_flag("_deer_blessed"):
		joy_threads += 2
		woe_threads += 2
		Game.set_flag("_deer_blessed", false)

	# Init allies
	allies.clear()
	var is_night_map = Game.is_night or Game.map_id in ["m20_dovecote_1f", "m20_dovecote_2f", "m21_hell"] or (Game.map_id == "m31_corridor" and Game.player_tile.x >= 35)
	for m in Game.party:
		var st = StatsCompat.get_member_stats(m)
		var eff: Dictionary = st["equip_effects"]
		joy_threads += int(eff["start_joy"])
		woe_threads += int(eff["start_woe"])
		if m == Game.party[0] and Game.has_party_set_bonus("yorugoto_asagoto"):
			joy_threads += 1
			woe_threads += 1
		var cur_hp: int = int(m["hp"])
		if float(eff["battle_start_hp_cost_ratio"]) > 0.0 and cur_hp > 1:
			var cost = maxi(1, int(round(float(st["max_hp"]) * float(eff["battle_start_hp_cost_ratio"]))))
			cur_hp = maxi(1, cur_hp - cost)
		allies.append({
			"id": m["id"],
			"name": Game.get_member_display_name(m["id"]),
			"member_ref": m,
			"max_hp": st["max_hp"],
			"hp": cur_hp,
			"atk": st["atk"],
			"def": st["def"],
			"spr": st["spr"],
			"spd": st["spd"],
			"luk": st["luk"],
			"eff": eff,
			"statuses": _clone_statuses(m.get("statuses", [])),
			"buffs": {}, # stat -> {val: float, turns: int}
			"guarding": false,
			"gaze_crit_bonus": false,
			"taunt_turns": 0,
			"evade_buff": 0,
			"endured": false,
			"kami_form": "light" if is_night_map else "human",
			"tendo_turns": 0,
			"fatigue_turns": 0,
			"double_action_next": false,
			"status_immune_turns": 0,
			"status_immune_list": [],
			"regen_turns": 0,
			"regen_ratio": 0.0,
			"nenbutsu_stacks": 0,
			"repeat_skill": {},
		})
	var tmax: int = int(Data.battle_constants.get("thread_max", 9))
	joy_threads = clampi(joy_threads, 0, tmax)
	woe_threads = clampi(woe_threads, 0, tmax)

	# Init enemies
	enemies.clear()
	for idx in range(enemy_ids.size()):
		_spawn_enemy(str(enemy_ids[idx]), false)

	_rebuild_battle_visuals()
	call_deferred("_begin_sequence")


func _clone_statuses(raw: Array) -> Array:
	var out: Array = []
	for s in raw:
		if s is Dictionary:
			out.append(s.duplicate(true))
		elif s is String:
			var sd: Dictionary = Data.statuses.get(s, {})
			out.append({"id": s, "turns": int(sd.get("turns", 3)), "severe": false})
	return out


func _spawn_enemy(eid: String, weakened: bool) -> void:
	var ed: Dictionary = Data.enemies.get(eid, {})
	if ed.is_empty():
		return
	var is_trial = (special_mode == "trial_boss")
	var is_ult = special_mode.begins_with("ult_")
	var is_hard = bool(Game.settings.get("hard_mode", false))
	var hp_mult = 1.65 if is_trial else (1.45 if is_hard else 1.0)
	var stat_mult = 1.25 if is_trial else (1.20 if is_hard else 1.0)
	var ult_spd_add: int = 0
	var ult_lv: int = -1
	var ult_custom_name: String = ""
	if is_ult:
		if special_mode == "ult_1":
			if eid == "b_yaldabaoth":
				hp_mult = 3.5
				stat_mult = 1.85
				ult_spd_add = 14
			elif eid == "b_tenbin":
				hp_mult = 2.6
				stat_mult = 1.65
				ult_spd_add = 12
			else:
				hp_mult = 2.8
				stat_mult = 1.65
				ult_spd_add = 12
			ult_lv = 56
		elif special_mode == "ult_2":
			if eid == "b_dionysus":
				hp_mult = 2.2
				stat_mult = 1.65
				ult_spd_add = 10
			elif eid == "b_babel_koe":
				hp_mult = 8.5
				stat_mult = 2.60
				ult_spd_add = 20
			else:
				hp_mult = 2.6
				stat_mult = 1.75
				ult_spd_add = 16
			ult_lv = 60
		elif special_mode == "ult_3":
			hp_mult = 3.8
			stat_mult = 1.95
			ult_spd_add = 22
			ult_lv = 65
			if eid == "b_archetype":
				ult_custom_name = "【終極】名もなき絶対者"
	var reward_mult: float = 1.0
	var babel_lv: int = -1
	if Game.map_id == "m90_babel" and not is_ult:
		# バベルの塔：階に あわせて 強さと ほうびを かえる
		var bsc: Array = load("res://scripts/events/babel_events.gd").scale_for(ed)
		hp_mult *= float(bsc[0])
		stat_mult *= float(bsc[1])
		reward_mult = float(bsc[2])
		babel_lv = int(bsc[3])
	var babel_prefix: String = ""
	if Game.map_id == "m90_babel" and not is_ult and not (ed.get("tags", []) as Array).has("boss"):
		# 上の 階ほど、敵が 変異して 出てくる
		var af: Array = load("res://scripts/events/babel_events.gd").affix_for("%s/%d/%d/%s/%d" % [str(Game.get_flag("babel_seed", 1)), int(Game.get_flag("babel_floor", 1)), Game.step_count, eid, enemies.size()])
		babel_prefix = str(af[0])
		hp_mult *= float(af[1])
		stat_mult *= float(af[2])
		reward_mult *= float(af[3])
	var max_hp = maxi(1, int(round(float(ed.get("hp", 30)) * hp_mult)))
	var hp = maxi(1, int(floor(float(max_hp) / 2.0))) if weakened else max_hp
	var ename = ult_custom_name if ult_custom_name != "" else (("【終極】" if is_ult else ("真・" if is_trial else "")) + babel_prefix + str(ed.get("name", eid)))
	enemies.append({
		"id": eid,
		"name": ename,
		"data": ed,
		"max_hp": max_hp,
		"hp": hp,
		"atk": maxi(1, int(round(float(ed.get("atk", 10)) * stat_mult))),
		"def": maxi(1, int(round(float(ed.get("def", 6)) * stat_mult))),
		"spr": maxi(1, int(round(float(ed.get("spr", 6)) * stat_mult))),
		"spd": int(ed.get("spd", 8)) + (ult_spd_add if is_ult else (3 if is_trial else 0)),
		"luk": int(ed.get("luk", 5)),
		"element": str(ed.get("element", "none")),
		"lv": ult_lv if ult_lv > 0 else (babel_lv if babel_lv > 0 else int(ed.get("lv", 1)) + (4 if is_trial else 0)),
		"reward_mult": reward_mult,
		"tags": ed.get("tags", []).duplicate(),
		"statuses": [],
		"buffs": {},
		"scanned": false,
		"next_skill": "",
		"counter_turns": 0,
		"charge_turns": 0,
		"muttered": false,
	})


func _rebuild_battle_visuals() -> void:
	for c in enemy_row.get_children():
		c.queue_free()
	enemy_nodes.clear()
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		var box = VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 2)
		enemy_row.add_child(box)

		var tex_r = TextureRect.new()
		var tex_path: String = "res://art/enemies/ene_%s.png" % e["id"]
		if not Data.has_tex(tex_path) and MK_ENEMY_ART.has(str(e["id"])):
			# 幕間うぶすなの 敵：専用の絵が できるまでは 似た 絵で 代用
			tex_path = "res://art/enemies/ene_%s.png" % str(MK_ENEMY_ART[str(e["id"])])
		var tex = _load_tex(tex_path)
		tex_r.texture = tex
		tex_r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var is_final: bool = e["tags"].has("final")
		var is_boss: bool = e["tags"].has("boss")
		var is_arch: bool = (e["id"] == "b_archetype")
		tex_r.custom_minimum_size = Vector2(210, 112) if is_final else (Vector2(156, 140) if is_arch else (Vector2(108, 108) if is_boss else Vector2(84, 84)))
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		box.add_child(tex_r)

		var ebar = _make_mini_bar(Color(0.84, 0.24, 0.28), 64)
		ebar.visible = false
		box.add_child(ebar)

		var lbl = Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 10)
		box.add_child(lbl)

		enemy_nodes.append({"box": box, "tex": tex_r, "bar": ebar, "label": lbl})

	for c in ally_row.get_children():
		c.queue_free()
	ally_cards.clear()
	for i in range(allies.size()):
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ally_row.add_child(p)
		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		p.add_child(vb)
		var name_l = Label.new()
		name_l.add_theme_font_size_override("font_size", 10)
		vb.add_child(name_l)
		var hp_bar = _make_mini_bar(Color(0.32, 0.78, 0.44), 100)
		vb.add_child(hp_bar)
		var sub_l = Label.new()
		sub_l.add_theme_font_size_override("font_size", 9)
		vb.add_child(sub_l)
		var rage_bar = _make_mini_bar(Color(0.88, 0.20, 0.24), 100)
		rage_bar.visible = false
		vb.add_child(rage_bar)
		ally_cards.append({"panel": p, "name_lbl": name_l, "hp_bar": hp_bar, "sub_lbl": sub_l, "rage_bar": rage_bar})

	_refresh_status_ui()


func _make_mini_bar(fill_col: Color, min_w: int) -> ProgressBar:
	var pb = ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(min_w, 5)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.11, 0.16, 0.95)
	var fg = StyleBoxFlat.new()
	fg.bg_color = fill_col
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb


func _spawn_battle_popup(text_val: String, pos: Vector2, col: Color) -> void:
	var lbl = Label.new()
	lbl.text = text_val
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 26.0, 0.75)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.chain().tween_callback(lbl.queue_free)


func _refresh_status_ui() -> void:
	var woven = _is_woven()
	var joy_dots = "◆".repeat(joy_threads) + "◇".repeat(maxi(0, 9 - joy_threads))
	var woe_dots = "◆".repeat(woe_threads) + "◇".repeat(maxi(0, 9 - woe_threads))
	thread_label.text = "よろこびの糸 %s (%d)   |   かなしみの糸 %s (%d)%s" % [
		joy_dots, joy_threads, woe_dots, woe_threads,
		"   ★おりあがり！" if woven else ""
	]
	if woven:
		thread_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	else:
		thread_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))

	for i in range(enemies.size()):
		if i >= enemy_nodes.size():
			break
		var e: Dictionary = enemies[i]
		var nd: Dictionary = enemy_nodes[i]
		var is_targeted = (phase == Phase.INPUT and menu_depth == 3 and not target_is_ally and target_cursor == i)
		if e["hp"] <= 0:
			nd["box"].modulate = Color(0.35, 0.35, 0.35, 0.25)
		elif is_targeted:
			nd["box"].modulate = Color(1.35, 1.24, 0.78, 1.0)
		else:
			nd["box"].modulate = Color(1, 1, 1, 1)
		var ebar: ProgressBar = nd["bar"]
		ebar.visible = (e["hp"] > 0 and (e["scanned"] or e["hp"] < e["max_hp"]))
		ebar.max_value = maxi(1, int(e["max_hp"]))
		ebar.value = int(e["hp"])
		var marker = "▼【" if is_targeted else ""
		var marker_end = "】" if is_targeted else ""
		var st_str = _format_statuses(e["statuses"])
		var hp_str = " [%d/%d]" % [e["hp"], e["max_hp"]] if e["scanned"] else ""
		nd["label"].text = "%s%s%s%s%s" % [marker, e["name"], marker_end, hp_str, (" " + st_str) if st_str != "" else ""]
		nd["label"].add_theme_color_override("font_color", Color(1.0, 0.92, 0.48) if is_targeted else Color(0.95, 0.92, 0.86))

	for i in range(allies.size()):
		if i >= ally_cards.size():
			break
		var a: Dictionary = allies[i]
		var card: Dictionary = ally_cards[i]
		var is_active = (phase == Phase.INPUT and input_member_idx == i)
		var is_t_ally = (phase == Phase.INPUT and menu_depth == 3 and target_is_ally and target_cursor == i)
		var cur_mark = "▶ " if (is_active or is_t_ally) else ""
		var st_str = _format_statuses(a["statuses"])
		if a["hp"] <= 0:
			st_str = "ねむり"
		card["name_lbl"].text = "%s%s  %d/%d %s" % [cur_mark, a["name"], a["hp"], a["max_hp"], st_str]
		card["name_lbl"].add_theme_color_override("font_color", Color(1.0, 0.94, 0.58) if (is_active or is_t_ally) else Color(0.95, 0.92, 0.86))

		var hp_bar: ProgressBar = card["hp_bar"]
		hp_bar.max_value = maxi(1, int(a["max_hp"]))
		hp_bar.value = int(a["hp"])
		var hp_ratio = float(a["hp"]) / float(maxi(1, int(a["max_hp"])))
		var hp_col = Color(0.32, 0.78, 0.44) if hp_ratio > 0.5 else (Color(0.92, 0.74, 0.26) if hp_ratio > 0.25 else Color(0.88, 0.24, 0.26))
		var hp_fg = StyleBoxFlat.new()
		hp_fg.bg_color = hp_col
		hp_bar.add_theme_stylebox_override("fill", hp_fg)

		var rbar: ProgressBar = card["rage_bar"]
		if a["id"] == "beni":
			card["sub_lbl"].text = "いかり:%d%s" % [Game.rage, " 【天怒】" if a["tendo_turns"] > 0 else ""]
			rbar.visible = true
			rbar.max_value = 100
			rbar.value = Game.rage
		elif a["id"] == "rou":
			card["sub_lbl"].text = "いかり(鉄):%d" % Game.rou_rage
			rbar.visible = true
			rbar.max_value = 100
			rbar.value = Game.rou_rage
			var rfg = StyleBoxFlat.new()
			rfg.bg_color = Color("#8A4B2A")
			rbar.add_theme_stylebox_override("fill", rfg)
		elif a["id"] == "kami":
			card["sub_lbl"].text = "すがた：%s" % ("ひかり（回復+30%）" if a["kami_form"] == "light" else "ひと（攻撃+30%）")
			rbar.visible = false
		else:
			card["sub_lbl"].text = "はねおと（うた×1.2）"
			rbar.visible = false

		if a["hp"] <= 0:
			card["panel"].modulate = Color(0.55, 0.42, 0.46)
		elif is_active or is_t_ally:
			card["panel"].modulate = Color(1.22, 1.15, 0.85)
		else:
			card["panel"].modulate = Color.WHITE


func _format_statuses(sts: Array) -> String:
	var names: Array = []
	for s in sts:
		var sid: String = str(s["id"])
		var nm: String = str(Data.statuses.get(sid, {}).get("name", sid))
		if s.get("severe", false):
			nm = "もうどく"
		names.append(nm)
	return "[%s]" % ",".join(names) if names.size() > 0 else ""


func _is_woven() -> bool:
	return joy_threads == woe_threads and joy_threads >= 3


func _begin_sequence() -> void:
	phase = Phase.START
	if is_boss_battle and enemies.size() > 0:
		await _show_log("つくりぬし の て ―― %s が あらわれた！" % enemies[0]["name"])
	elif enemies.size() == 1:
		await _show_log("%s が あらわれた。" % enemies[0]["name"])
	else:
		await _show_log("%s たちが あらわれた。" % enemies[0]["name"])
	_try_party_quote("あらがいの はじめ")
	# 刻印れんがの 銘：盾（はじめの まもり）・槍（先制の 一撃）
	for al in allies:
		if al["hp"] <= 0:
			continue
		if int(al["eff"].get("mei_start_guard", 0)) > 0:
			al["mei_guard_turns"] = int(al["eff"]["mei_start_guard"])
		var fs: float = float(al["eff"].get("mei_first_strike", 0.0))
		if fs > 0.0:
			var fl: Array = []
			for t in int(al["eff"].get("mei_first_strike_n", 1)):
				for e in enemies:
					if e["hp"] <= 0 or e["tags"].has("final"):
						continue
					var fd: int = maxi(1, int(round(float(_eff_stat(al, "atk")) * fs - float(_eff_stat(e, "def")) * 0.5)))
					e["hp"] = maxi(1, e["hp"] - fd)
					fl.append("%s に %d" % [e["name"], fd])
			if not fl.is_empty():
				await _show_log("%s の 槍が さきに とどいた！ %s" % [al["name"], "、".join(fl)])
	if special_mode == "tendo_event":
		# Chapter 2 scripted Tendo event: Beni hits 100 rage immediately!
		Game.rage = 100
		_trigger_tendo_state(allies[0])
		await _show_log("%s の むねの あかが もえあがった！　天怒 じょうたいに なった！" % Game.hero_name)
	_start_next_round()


func _start_next_round() -> void:
	round_num += 1
	queued_actions.clear()
	_auto_dispatching = false
	for a in allies:
		a["guarding"] = false
	for e in enemies:
		if e["hp"] > 0:
			e["next_skill"] = _choose_enemy_skill(e)
	if _is_woven() and not was_woven_announced:
		was_woven_announced = true
		Game.set_flag("ever_weave", true)
		AudioManager.play_se("se_weave")
	phase = Phase.INPUT
	input_member_idx = -1
	_advance_input_member()


func _advance_input_member() -> void:
	input_member_idx += 1
	while input_member_idx < allies.size():
		var a: Dictionary = allies[input_member_idx]
		if a["hp"] <= 0 or _has_status(a, "cage") or _has_status(a, "sleep"):
			input_member_idx += 1
			continue
		if a["id"] == "beni" and a["tendo_turns"] > 0:
			# Auto-decide Tendo action
			var skill_id = "k_akaimune" if Game.get_member_kanjou("beni").any(func(k): return k["id"] == "k_akaimune") else "k_ikari"
			queued_actions[input_member_idx] = {"type": "kanjou", "skill": Data.kanjou[skill_id], "target_idx": _random_living_enemy(), "tendo_auto": true}
			input_member_idx += 1
			continue
		break
	if input_member_idx >= allies.size():
		_execute_round()
		return
	if auto_battle:
		_queue_auto_actions_from_current()
		return
	menu_depth = 0
	root_cursor = 0
	_rebuild_cmd_menu()
	_refresh_status_ui()


func _refresh_auto_button() -> void:
	if auto_toggle_btn == null:
		return
	var key_lbl = "LB" if Game.last_input_device == "gamepad" else "F"
	if auto_battle:
		auto_toggle_btn.text = "★[%s] おまかせ:ON" % key_lbl
		auto_toggle_btn.add_theme_stylebox_override("normal", _auto_on_style)
		auto_toggle_btn.add_theme_stylebox_override("hover", _auto_on_style)
		auto_toggle_btn.add_theme_stylebox_override("pressed", _auto_on_style)
		auto_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.68))
	else:
		auto_toggle_btn.text = "[%s] おまかせ:OFF" % key_lbl
		auto_toggle_btn.add_theme_stylebox_override("normal", _auto_off_style)
		auto_toggle_btn.add_theme_stylebox_override("hover", _auto_off_style)
		auto_toggle_btn.add_theme_stylebox_override("pressed", _auto_off_style)
		auto_toggle_btn.add_theme_color_override("font_color", Color(0.80, 0.78, 0.86))


func _toggle_auto_battle() -> void:
	var auto_ok: bool = Game.is_auto_battle_unlocked() if Game.has_method("is_auto_battle_unlocked") else bool(Game.settings.get("auto_battle_unlocked", false))
	if phase == Phase.END or not auto_ok:
		return
	auto_battle = not auto_battle
	Game.settings["auto_battle"] = auto_battle
	if SaveManager:
		SaveManager.save_settings()
	AudioManager.play_se("se_ok" if auto_battle else "se_cancel")
	_refresh_auto_button()
	if auto_battle:
		if phase == Phase.INPUT and not _auto_dispatching:
			_queue_auto_actions_from_current()
		else:
			desc_label.text = "★ おまかせ あらがい：ON（かんじょう・うたう自動）  Fキーで解除"
	else:
		if phase == Phase.INPUT and not _auto_dispatching:
			menu_depth = 0
			root_cursor = 0
			_rebuild_cmd_menu()
			_refresh_status_ui()
		else:
			desc_label.text = "おまかせ あらがい：OFF（つぎの こうどうから 手動）"


func _refresh_speed_button() -> void:
	if speed_toggle_btn == null:
		return
	if battle_speed >= 2:
		speed_toggle_btn.text = "▶▶2x"
		speed_toggle_btn.add_theme_stylebox_override("normal", _auto_on_style)
		speed_toggle_btn.add_theme_stylebox_override("hover", _auto_on_style)
		speed_toggle_btn.add_theme_stylebox_override("pressed", _auto_on_style)
		speed_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.68))
	else:
		speed_toggle_btn.text = "▶ 1x"
		speed_toggle_btn.add_theme_stylebox_override("normal", _auto_off_style)
		speed_toggle_btn.add_theme_stylebox_override("hover", _auto_off_style)
		speed_toggle_btn.add_theme_stylebox_override("pressed", _auto_off_style)
		speed_toggle_btn.add_theme_color_override("font_color", Color(0.80, 0.78, 0.86))


func _toggle_battle_speed() -> void:
	if phase == Phase.END:
		return
	battle_speed = 2 if battle_speed < 2 else 1
	Game.settings["battle_speed"] = battle_speed
	if SaveManager:
		SaveManager.save_settings()
	AudioManager.play_se("se_ok" if battle_speed >= 2 else "se_cancel")
	_refresh_speed_button()


func _trigger_shake(strength: float = 4.5, duration: float = 0.22) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _queue_auto_actions_from_current() -> void:
	if _auto_dispatching or phase != Phase.INPUT:
		return
	_auto_dispatching = true
	var start_idx = input_member_idx
	var backup_queued = queued_actions.duplicate(true)
	var backup_kanjou_total = auto_kanjou_total
	var backup_uta_total = auto_uta_total

	# Build shared round planner so the party coordinates threads, heals, revives, and Kanjou/Uta balance
	var plan: Dictionary = {
		"avail_joy": joy_threads,
		"avail_woe": woe_threads,
		"round_kanjou": 0,
		"round_uta": 0,
		"heal_all_planned": false,
		"heal_targets": {},
		"revive_targets": {},
		"cure_planned": false,
		"buff_planned": {},
	}
	# Account for actions already manually queued earlier in this round
	for q_idx in queued_actions.keys():
		var qa: Dictionary = queued_actions[q_idx]
		var qt: String = str(qa.get("type", ""))
		if qt == "uta":
			var qsk: Dictionary = qa.get("skill", {})
			plan["avail_joy"] = maxi(0, int(plan["avail_joy"]) - int(qsk.get("cost_joy", 0)))
			plan["avail_woe"] = maxi(0, int(plan["avail_woe"]) - int(qsk.get("cost_woe", 0)))
			plan["round_uta"] = int(plan["round_uta"]) + 1
		elif qt == "kanjou":
			plan["round_kanjou"] = int(plan["round_kanjou"]) + 1

	var preview_lines: Array = []
	var idx = start_idx
	while idx < allies.size():
		var a: Dictionary = allies[idx]
		if a["hp"] <= 0 or _has_status(a, "cage") or _has_status(a, "sleep"):
			idx += 1
			continue
		if a["id"] == "beni" and a["tendo_turns"] > 0:
			var skill_id = "k_akaimune" if Game.get_member_kanjou("beni").any(func(k): return k["id"] == "k_akaimune") else "k_ikari"
			queued_actions[idx] = {"type": "kanjou", "skill": Data.kanjou[skill_id], "target_idx": _random_living_enemy(), "tendo_auto": true}
			preview_lines.append("%s：%s（天怒）" % [a["name"], str(Data.kanjou[skill_id]["name"])])
			idx += 1
			continue
		var chosen: Dictionary = _choose_auto_action_for(idx, plan)
		queued_actions[idx] = chosen
		preview_lines.append("%s：%s" % [a["name"], _format_auto_action_summary(chosen)])
		idx += 1

	# Show brief readable summary in command pane; player can press F anytime to cancel back to manual
	for c in cmd_list.get_children():
		cmd_list.remove_child(c)
		c.queue_free()
	cmd_title.text = "★ おまかせ あらがい中（Fで解除）"
	for pl in preview_lines:
		var lb = Label.new()
		lb.text = "▶ " + str(pl)
		lb.add_theme_font_size_override("font_size", 10)
		lb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
		cmd_list.add_child(lb)
	desc_label.text = "かんじょう・うたうを バランスよく 選択中...（Fキーまたは右上ボタンで解除）"
	_refresh_status_ui()

	var wait_t = 0.0
	while wait_t < 0.22:
		await get_tree().process_frame
		if not is_instance_valid(self) or phase != Phase.INPUT:
			_auto_dispatching = false
			return
		if not auto_battle:
			# Cancelled back to manual before round execution
			queued_actions = backup_queued
			auto_kanjou_total = backup_kanjou_total
			auto_uta_total = backup_uta_total
			input_member_idx = start_idx
			_auto_dispatching = false
			menu_depth = 0
			root_cursor = 0
			_rebuild_cmd_menu()
			_refresh_status_ui()
			return
		wait_t += get_process_delta_time()

	_auto_dispatching = false
	input_member_idx = allies.size()
	_execute_round()


func _format_auto_action_summary(act: Dictionary) -> String:
	var t: String = str(act.get("type", ""))
	if t == "kanjou":
		return "【感】%s" % str(act.get("skill", {}).get("name", ""))
	if t == "uta":
		return "【歌】%s" % str(act.get("skill", {}).get("name", ""))
	if t == "guard":
		return "まとう（%sの糸+1）" % ("喜" if str(act.get("thread", "joy")) == "joy" else "哀")
	return t


func _can_use_skill_with_threads(a: Dictionary, sk: Dictionary, avail_joy: int, avail_woe: int) -> bool:
	var extra: Dictionary = sk.get("extra", {})
	if sk.has("cost_joy"):
		if avail_joy < int(sk.get("cost_joy", 0)) or avail_woe < int(sk.get("cost_woe", 0)):
			return false
	if extra.get("requires_weave", false) and not _is_woven():
		return false
	if sk["id"] == "u_hito_sanbika" and a["kami_form"] != "human":
		return false
	if extra.has("rage_min"):
		var r = Game.rage if a["id"] == "beni" else Game.rou_rage
		if r < int(extra["rage_min"]):
			return false
	if sk["id"] == "u_tennoikari" and Game.rage < 50:
		return false
	return true


func _choose_auto_action_for(member_idx: int, plan: Dictionary) -> Dictionary:
	var a: Dictionary = allies[member_idx]
	var cdata: Dictionary = Data.characters.get(a["id"], {})
	var can_k: bool = bool(cdata.get("can_kanjou", true))
	var avail_joy: int = int(plan["avail_joy"])
	var avail_woe: int = int(plan["avail_woe"])

	# Gather battlefield state
	var living_enemies: Array = []
	var enemy_hp_sum = 0.0
	var enemy_max_hp_sum = 1.0
	var has_utagau = false
	for i in range(enemies.size()):
		if enemies[i]["hp"] > 0:
			living_enemies.append(i)
			enemy_hp_sum += float(enemies[i]["hp"])
			enemy_max_hp_sum += float(enemies[i]["max_hp"])
			if enemies[i]["id"] == "b_utagau":
				has_utagau = true

	var dead_allies: Array = []
	var lowest_ally_idx = member_idx
	var lowest_hp_ratio = 2.0
	var injured_count = 0
	var critical_count = 0
	var party_statuses: Dictionary = {}
	for i in range(allies.size()):
		var al: Dictionary = allies[i]
		if al["hp"] <= 0:
			if not plan["revive_targets"].has(i):
				dead_allies.append(i)
			continue
		var ratio = float(al["hp"]) / float(maxi(1, int(al["max_hp"])))
		if ratio < 0.72:
			injured_count += 1
		if ratio <= 0.45:
			critical_count += 1
		if not plan["heal_targets"].has(i) and ratio < lowest_hp_ratio:
			lowest_hp_ratio = ratio
			lowest_ally_idx = i
		for st in al["statuses"]:
			party_statuses[str(st["id"])] = true

	# Balance bias between Kanjou and Uta across round + battle
	var diff_total = auto_kanjou_total - auto_uta_total
	var diff_round = int(plan["round_kanjou"]) - int(plan["round_uta"])
	var balance_bias = diff_total + diff_round * 2

	# Collect candidate skills (Kanjou + Uta)
	var candidates: Array = []
	if can_k:
		for k in Game.get_member_kanjou(a["id"]):
			if _can_use_skill_with_threads(a, k, avail_joy, avail_woe):
				candidates.append({"type": "kanjou", "skill": k})
	for u in Game.get_member_uta(a["id"]):
		if _can_use_skill_with_threads(a, u, avail_joy, avail_woe):
			candidates.append({"type": "uta", "skill": u})

	var best_act: Dictionary = {}
	var best_score: float = -99999.0
	var best_meta: Dictionary = {}

	for cand in candidates:
		var ctype: String = str(cand["type"])
		var is_uta: bool = (ctype == "uta")
		var sk: Dictionary = cand["skill"]
		var extra: Dictionary = sk.get("extra", {})
		var kind: String = str(sk.get("kind", "attack"))
		var tgt_mode: String = str(sk.get("target", "enemy"))
		var pwr: float = float(sk.get("power", 0))
		var score: float = 0.0
		var target_idx: int = _first_living_enemy()
		var role_tag: String = "attack"
		var is_enemy_target: bool = tgt_mode in ["enemy", "enemy_one", "enemy_all", "all_enemies", "random_enemies"]

		# --- 1. Evaluate skill utility by role ---
		if not is_enemy_target and (kind == "revive" or extra.has("revive_hp_ratio")):
			if dead_allies.size() > 0:
				target_idx = int(dead_allies[0])
				score = 265.0
				role_tag = "revive"
			elif kind == "revive":
				continue
			else:
				# Dual-purpose heal+revive (e.g., u_hallelujah) falls through to heal check
				if plan["heal_all_planned"] or (injured_count < 2 and critical_count == 0 and party_statuses.is_empty()):
					continue
				score = 195.0 + float(critical_count) * 35.0
				target_idx = 0
				role_tag = "heal_all"
		elif not is_enemy_target and (kind == "heal" or kind == "cure"):
			var can_cure_any = false
			if extra.has("cure"):
				var cspec = extra["cure"]
				if cspec is String and cspec == "all":
					can_cure_any = not party_statuses.is_empty()
				elif cspec is Array:
					for cs in cspec:
						if party_statuses.has(str(cs)):
							can_cure_any = true
							break
			var heals_hp = (pwr > 0.0 or extra.has("heal_ratio") or extra.has("regen_ratio"))
			if tgt_mode in ["all_allies", "ally_all"]:
				if not heals_hp and can_cure_any:
					if plan["cure_planned"]:
						continue
					score = 185.0
					if party_statuses.has("doubt") or party_statuses.has("cage"):
						score += 35.0
					role_tag = "cure"
					target_idx = 0
				elif heals_hp:
					if plan["heal_all_planned"]:
						continue
					if injured_count < 2 and critical_count == 0 and not (can_cure_any and not plan["cure_planned"]):
						continue
					score = 150.0 + float(injured_count) * 26.0 + float(critical_count) * 45.0
					if a["id"] == "kami" and a["kami_form"] == "light":
						score += 24.0
					if can_cure_any:
						score += 38.0
					role_tag = "heal_all"
					target_idx = 0
				else:
					continue
			elif tgt_mode == "self":
				var self_ratio = float(a["hp"]) / float(maxi(1, int(a["max_hp"])))
				if self_ratio > 0.56 or plan["heal_targets"].has(member_idx):
					continue
				score = 160.0 + (0.60 - self_ratio) * 120.0
				target_idx = member_idx
				role_tag = "heal_one"
			else:
				# Single ally heal/cure
				var picked_t = lowest_ally_idx
				var needs_heal = (lowest_hp_ratio <= 0.62)
				if not needs_heal and can_cure_any:
					for ai in range(allies.size()):
						if allies[ai]["hp"] > 0 and not allies[ai]["statuses"].is_empty():
							picked_t = ai
							break
					score = 155.0
					role_tag = "cure"
					target_idx = picked_t
				elif needs_heal:
					score = 155.0 + (0.65 - lowest_hp_ratio) * 140.0
					if a["id"] == "kami" and a["kami_form"] == "light":
						score += 22.0
					if can_cure_any and not allies[picked_t]["statuses"].is_empty():
						score += 35.0
					target_idx = picked_t
					role_tag = "heal_one"
				else:
					continue
		elif not is_enemy_target and kind == "buff":
			var buff_key = ""
			for sk_stat in ["atk", "def", "spr", "spd"]:
				if extra.has(sk_stat + "_up") or extra.has("self_" + sk_stat + "_up"):
					buff_key = sk_stat
					break
			if buff_key == "" and extra.has("self_evade_up"):
				buff_key = "evade"
			if buff_key != "" and plan["buff_planned"].has(buff_key):
				continue
			# Avoid re-applying already active buff
			var already_has = false
			if tgt_mode == "self":
				if buff_key == "evade":
					already_has = int(a["evade_buff"]) > 0
				elif buff_key != "":
					already_has = a["buffs"].has(buff_key) and float(a["buffs"][buff_key]["val"]) > 0.0
			else:
				var buffed_cnt = 0
				var alive_cnt = 0
				for al in allies:
					if al["hp"] > 0:
						alive_cnt += 1
						if buff_key != "" and al["buffs"].has(buff_key) and float(al["buffs"][buff_key]["val"]) > 0.0:
							buffed_cnt += 1
				already_has = (alive_cnt > 0 and buffed_cnt * 2 >= alive_cnt)
			if already_has:
				continue
			# Buffs shine in boss battles or when enemies still have substantial HP
			var enemy_ratio = enemy_hp_sum / enemy_max_hp_sum
			if not is_boss_battle and enemy_ratio < 0.45 and living_enemies.size() <= 1:
				continue
			score = 88.0 if tgt_mode == "self" else (96.0 + float(allies.size()) * 6.0)
			if is_boss_battle and round_num <= 3:
				score += 22.0
			if extra.has("cure"):
				for cs in extra["cure"]:
					if party_statuses.has(str(cs)):
						score += 55.0
			target_idx = member_idx if tgt_mode == "self" else 0
			role_tag = "buff:" + buff_key
		else:
			# Offensive / Debuff skill targeting enemy
			if living_enemies.is_empty():
				continue
			var pick_res: Dictionary = _pick_best_enemy_for_skill(a, sk, is_uta, living_enemies)
			target_idx = int(pick_res["target_idx"])
			score = float(pick_res["score"])
			role_tag = "attack"
			# Special boss counter: Namekuji's u_koorogi vs Questioner (b_utagau) or party doubt!
			if sk["id"] == "u_koorogi":
				if has_utagau:
					score += 185.0
				if party_statuses.has("doubt"):
					score += 95.0
			if sk["id"] == "u_orimono":
				score += 110.0

		# --- 2. Harmonic Balance between Kanjou & Uta ---
		# Emergency revives/heals always act freely; regular attacks/buffs/debuffs balance Kanjou & Uta!
		var is_emergency = (role_tag == "revive" or (role_tag in ["heal_all", "heal_one"] and critical_count > 0))
		if can_k and not is_emergency:
			if is_uta:
				if balance_bias > 0:
					score += minf(88.0, float(balance_bias) * 24.0)
				elif balance_bias < 0:
					score += maxf(-68.0, float(balance_bias) * 22.0)
				var cj: int = int(sk.get("cost_joy", 0))
				var cw: int = int(sk.get("cost_woe", 0))
				if cj + cw > 0:
					if avail_joy + avail_woe >= 3:
						score += 28.0
					elif avail_joy + avail_woe >= 2:
						score += 12.0
				else:
					# Zero-cost uta (e.g. warabeuta) stays polite when paid uta is available, but helps early balance
					if avail_joy + avail_woe >= 2:
						score -= 14.0
				if a["id"] == "koorogi":
					score += 10.0
				if _has_status(a, "doubt") and sk["id"] != "u_koorogi":
					score -= 48.0
				if _has_status(a, "nazuke"):
					score -= 500.0
			else:
				if balance_bias < 0:
					score += minf(88.0, float(-balance_bias) * 24.0)
				elif balance_bias > 0:
					score += maxf(-68.0, float(-balance_bias) * 22.0)
				var j_gain: int = int(sk.get("joy", 0))
				var w_gain: int = int(sk.get("woe", 0))
				# Encourage spinning threads when low, and balancing joy/woe toward Weave (おりあがり)
				if avail_joy + avail_woe <= 2 and (j_gain + w_gain) > 0:
					score += float(j_gain + w_gain) * 22.0
				if avail_joy < avail_woe and j_gain > 0:
					score += 18.0
				elif avail_woe < avail_joy and w_gain > 0:
					score += 18.0
				# Beni rage safety (avoid accidental runaway Tendo unless close to finishing)
				if a["id"] == "beni":
					var r_delta: int = int(sk.get("rage", 0))
					if Game.rage >= 80:
						if r_delta < 0:
							score += 24.0
						elif r_delta > 0:
							score -= 22.0
		elif not can_k and is_uta:
			# Kami (Uta specialist): prefer spending threads when plentiful
			var cj2: int = int(sk.get("cost_joy", 0))
			var cw2: int = int(sk.get("cost_woe", 0))
			if cj2 + cw2 > 0 and avail_joy + avail_woe >= 3:
				score += 18.0

		# Variety bonus (avoid repeating exact same skill back-to-back)
		if str(last_used_skill.get(a["id"], "")) == str(sk["id"]):
			score -= 16.0
		score += randf_range(-4.0, 4.0)

		if score > best_score:
			best_score = score
			best_act = {"type": ctype, "skill": sk, "target_idx": target_idx}
			best_meta = {"role": role_tag, "is_uta": is_uta, "skill": sk, "target_idx": target_idx}

	# Fallback if nothing usable: guard and weave the scarcer thread
	if best_act.is_empty():
		var th = "joy" if avail_joy <= avail_woe else "woe"
		return {"type": "guard", "thread": th}

	# Update shared round planner & battle-wide Kanjou/Uta balance counters
	var chosen_sk: Dictionary = best_meta["skill"]
	var chosen_role: String = str(best_meta["role"])
	last_used_skill[a["id"]] = str(chosen_sk["id"])
	if bool(best_meta["is_uta"]):
		plan["avail_joy"] = maxi(0, avail_joy - int(chosen_sk.get("cost_joy", 0)))
		plan["avail_woe"] = maxi(0, avail_woe - int(chosen_sk.get("cost_woe", 0)))
		plan["round_uta"] = int(plan["round_uta"]) + 1
		if can_k:
			auto_uta_total += 1
	else:
		plan["round_kanjou"] = int(plan["round_kanjou"]) + 1
		auto_kanjou_total += 1

	if chosen_role == "revive":
		plan["revive_targets"][int(best_meta["target_idx"])] = true
	elif chosen_role == "heal_all":
		plan["heal_all_planned"] = true
	elif chosen_role == "heal_one":
		plan["heal_targets"][int(best_meta["target_idx"])] = true
	elif chosen_role == "cure":
		plan["cure_planned"] = true
	elif chosen_role.begins_with("buff:"):
		var bk = chosen_role.substr(5)
		if bk != "":
			plan["buff_planned"][bk] = true

	return best_act


func _pick_best_enemy_for_skill(a: Dictionary, sk: Dictionary, is_uta: bool, living_enemies: Array) -> Dictionary:
	var extra: Dictionary = sk.get("extra", {})
	var tgt_mode: String = str(sk.get("target", "enemy"))
	var pwr: float = float(sk.get("power", 0))
	var hits: int = int(extra.get("hits", 1))
	var el: String = str(sk.get("element", "none"))
	var cdata: Dictionary = Data.characters.get(a["id"], {})

	# Handle zero-power enemy debuff skills (e.g., u_komoriuta, u_norito)
	if pwr <= 0.0:
		var best_ei = int(living_enemies[0])
		var best_ds = -999.0
		var st_id: String = str(extra.get("status", ""))
		for ei in living_enemies:
			var e: Dictionary = enemies[ei]
			var ds = 68.0
			if st_id != "":
				if _has_status(e, st_id):
					ds = -200.0
				elif e["tags"].has("boss") or e["tags"].has("final"):
					ds = 32.0
				else:
					ds = 82.0
			else:
				# Stat debuff (atk_down / def_down / spd_down)
				var fresh = false
				for dk in ["atk", "def", "spd"]:
					if extra.has(dk + "_down") and not e["buffs"].has(dk):
						fresh = true
				ds = (86.0 + (22.0 if tgt_mode in ["all_enemies", "enemy_all"] else 0.0)) if fresh else -150.0
			if ds > best_ds:
				best_ds = ds
				best_ei = ei
		return {"target_idx": best_ei, "score": best_ds}

	var eff_pwr = pwr * float(hits)
	if extra.has("power_per_rage"):
		var cur_r = Game.rage if a["id"] == "beni" else Game.rou_rage
		var r_cost = cur_r if str(extra.get("rage_cost", "0")) == "all" else mini(cur_r, int(extra.get("rage_cost", 0)))
		eff_pwr += float(r_cost) * float(extra["power_per_rage"])
	if is_uta:
		eff_pwr *= float(cdata.get("uta_mult", 1.0))
		if a["id"] == "kami" and a["kami_form"] == "human":
			eff_pwr *= 1.3
		if _is_woven():
			eff_pwr *= 1.1
	else:
		eff_pwr *= float(cdata.get("kanjou_mult", 1.0))

	var atk_stat: float = float(_eff_stat(a, "spr" if (is_uta and str(sk.get("stat", "")) != "atk") else "atk"))
	var is_aoe = tgt_mode in ["all_enemies", "enemy_all", "random_enemies"]
	var best_idx = int(living_enemies[0])
	var best_s = -999.0

	if is_aoe:
		var total_s = 0.0
		var hit_scale = 1.0 if tgt_mode != "random_enemies" else (1.0 / float(maxi(1, living_enemies.size())))
		for ei in living_enemies:
			var e: Dictionary = enemies[ei]
			var em = Data.get_element_mult(el, e["element"])
			if extra.get("pierce_absorb", false):
				em = maxf(1.0, em)
			var def_s = float(_eff_stat(e, "spr")) * 0.5 if is_uta else float(_eff_stat(e, "def"))
			var est_dmg = maxf(1.0, (atk_stat * (eff_pwr / 100.0) * 2.0 - def_s) * em)
			var mult_w = (1.0 if em >= 1.0 else -0.4)
			total_s += (eff_pwr * 0.62 * em * mult_w + minf(40.0, est_dmg * 0.35)) * hit_scale
		if living_enemies.size() >= 2 and tgt_mode != "random_enemies":
			total_s *= 0.85 # Gentle cap so AoE doesn't completely overshadow single-target
		if extra.has("atk_down") or extra.has("def_down") or extra.has("spd_down"):
			total_s += 24.0
		return {"target_idx": best_idx, "score": total_s}

	for ei in living_enemies:
		var e: Dictionary = enemies[ei]
		var em = Data.get_element_mult(el, e["element"])
		if extra.get("pierce_absorb", false):
			em = maxf(1.0, em)
		var def_s = float(_eff_stat(e, "spr")) * 0.5 if is_uta else float(_eff_stat(e, "def"))
		var est_dmg = maxf(1.0, (atk_stat * (eff_pwr / 100.0) * 2.0 - def_s) * em)
		var sc = eff_pwr * 0.65 * em + minf(50.0, est_dmg * 0.40)
		if em < 0.8:
			sc -= 45.0
		if est_dmg >= float(e["hp"]):
			sc += 24.0
		else:
			# Focus-fire slightly wounded enemies to thin the pack
			var e_ratio = float(e["hp"]) / float(maxi(1, int(e["max_hp"])))
			sc += (1.0 - e_ratio) * 14.0
		if extra.has("atk_down") or extra.has("def_down") or extra.has("spd_down"):
			sc += 18.0
		if extra.has("status") and not _has_status(e, str(extra["status"])):
			sc += 16.0
		if extra.has("heal_self_ratio") and float(a["hp"]) / float(maxi(1, int(a["max_hp"]))) < 0.75:
			sc += 18.0
		if sc > best_s:
			best_s = sc
			best_idx = ei
	return {"target_idx": best_idx, "score": best_s}


func _get_root_commands(a: Dictionary) -> Array:
	var c: Dictionary = Data.characters.get(a["id"], {})
	var cmds: Array = []
	if c.get("can_kanjou", true):
		cmds.append({"id": "kanjou", "label": "かんじょう", "desc": "かんじょうを ぶつけ、糸を つむぐ"})
	cmds.append({"id": "uta", "label": "うたう", "desc": "糸を つかって うたを うたう"})
	cmds.append({"id": "guard", "label": "まとう", "desc": "ダメージはんぶん。えらんだ糸を1本つむぐ"})
	cmds.append({"id": "item", "label": "ついばむ", "desc": "たべものを つかう"})
	cmds.append({"id": "gaze", "label": "みつめる", "desc": "相手の じゃくてんと いのちを みる（次のかんじょう会心+20）"})
	if can_flee:
		cmds.append({"id": "flee", "label": "はばたく", "desc": "あらがいから にげる"})
	return cmds


func _rebuild_cmd_menu() -> void:
	for c in cmd_list.get_children():
		cmd_list.remove_child(c)
		c.queue_free()
	if phase != Phase.INPUT or input_member_idx >= allies.size():
		cmd_title.text = ""
		return
	var a: Dictionary = allies[input_member_idx]
	var sel_btn: Control = null
	var sel_idx: int = 0
	if menu_depth == 0:
		var cmds = _get_root_commands(a)
		root_cursor = clampi(root_cursor, 0, cmds.size() - 1)
		cmd_title.text = "%s の こうどう (%d/%d)" % [a["name"], root_cursor + 1, cmds.size()]
		cmd_scroll.scroll_vertical = 0
		# 2 columns x 3 rows so all 6 actions are visible simultaneously without scrolling
		var cols_box = HBoxContainer.new()
		cols_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols_box.add_theme_constant_override("separation", 4)
		cmd_list.add_child(cols_box)
		var col_l = VBoxContainer.new()
		col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_l.add_theme_constant_override("separation", 3)
		cols_box.add_child(col_l)
		var col_r = VBoxContainer.new()
		col_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_r.add_theme_constant_override("separation", 3)
		cols_box.add_child(col_r)
		for i in range(cmds.size()):
			var ci = i
			var target_col = col_l if i < 3 else col_r
			_add_cmd_button_to(target_col, cmds[i]["label"], i == root_cursor, func(): _select_root(ci), false, 104)
		desc_label.text = "【%s】%s" % [cmds[root_cursor]["label"], cmds[root_cursor]["desc"]]
	elif menu_depth == 1:
		if pending_cmd_type == "kanjou":
			sub_cursor = clampi(sub_cursor, 0, maxi(0, pending_group_list.size() - 1))
			sel_idx = sub_cursor
			cmd_title.text = "かんじょう ＞ けいとう (%d/%d)" % [sub_cursor + 1, maxi(1, pending_group_list.size())]
			for i in range(pending_group_list.size()):
				var ci = i
				var b = _add_cmd_button(str(pending_group_list[i]), i == sub_cursor, func(): _select_sub(ci))
				if i == sub_cursor:
					sel_btn = b
			if sub_cursor < pending_group_list.size():
				desc_label.text = "選択中：【%s】  →／Z で わざを えらぶ" % str(pending_group_list[sub_cursor])
		elif pending_cmd_type == "uta":
			sub_cursor = clampi(sub_cursor, 0, maxi(0, pending_group_list.size() - 1))
			sel_idx = sub_cursor
			cmd_title.text = "うたう ＞ しゅるい (%d/%d)" % [sub_cursor + 1, maxi(1, pending_group_list.size())]
			for i in range(pending_group_list.size()):
				var ci = i
				var b = _add_cmd_button(str(pending_group_list[i]), i == sub_cursor, func(): _select_sub(ci))
				if i == sub_cursor:
					sel_btn = b
			if sub_cursor < pending_group_list.size():
				desc_label.text = "選択中：【%s】  →／Z で うたを えらぶ" % str(pending_group_list[sub_cursor])
		elif pending_cmd_type == "guard":
			sub_cursor = clampi(sub_cursor, 0, 1)
			sel_idx = sub_cursor
			cmd_title.text = "まとう ＞ どちらの糸？ (%d/2)" % (sub_cursor + 1)
			var b0 = _add_cmd_button("よろこびの糸 +1", sub_cursor == 0, func(): _select_sub(0))
			var b1 = _add_cmd_button("かなしみの糸 +1", sub_cursor == 1, func(): _select_sub(1))
			sel_btn = b0 if sub_cursor == 0 else b1
			desc_label.text = "うける ダメージが はんぶんに なり、えらんだ糸を1本つむぐ"
		elif pending_cmd_type == "item":
			if pending_group_list.is_empty():
				cmd_title.text = "ついばむ ＞ たべもの"
				_add_cmd_button("（なにも もっていない）", true, func(): pass)
				desc_label.text = "X で もどる"
			else:
				sub_cursor = clampi(sub_cursor, 0, pending_group_list.size() - 1)
				sel_idx = sub_cursor
				cmd_title.text = "ついばむ ＞ たべもの (%d/%d)" % [sub_cursor + 1, pending_group_list.size()]
				var is_tm_i = Game.is_android or Game.last_input_device == "touch"
				for i in range(pending_group_list.size()):
					var ci = i
					var k: String = pending_group_list[i]
					var p = Game.parse_item_key(k)
					var it: Dictionary = Data.items.get(p["id"], {})
					var verb = "【みる】" if it.get("command_label", "") == "みる" else ""
					var b = _add_cmd_button("%s%s ×%d" % [verb, Game.get_item_display_name(k), Game.items[k]], i == sub_cursor, func():
						if is_tm_i and _touch_preview_idx != ci:
							sub_cursor = ci
							_touch_preview_idx = ci
							AudioManager.play_se("se_cursor")
							_rebuild_cmd_menu()
						else:
							_touch_preview_idx = -1
							_select_sub(ci)
					)
					if i == sub_cursor:
						sel_btn = b
				var cur_k: String = pending_group_list[sub_cursor]
				var cur_p = Game.parse_item_key(cur_k)
				var tap_h_i = "\n（※もう一度タップで つかう）" if (is_tm_i and _touch_preview_idx == sub_cursor) else ("\n（※タップで効果確認 → もう一度タップで使用）" if is_tm_i else "")
				desc_label.text = "【%s】%s%s" % [Game.get_item_display_name(cur_k), Data.get_item_size_desc(cur_p["id"], cur_p["size"]), tap_h_i]
	elif menu_depth == 2:
		skill_cursor = clampi(skill_cursor, 0, maxi(0, pending_skill_list.size() - 1))
		sel_idx = skill_cursor
		cmd_title.text = "%s ＞ わざ (%d/%d)" % ["かんじょう" if pending_cmd_type == "kanjou" else "うたう", skill_cursor + 1, maxi(1, pending_skill_list.size())]
		var is_tm = Game.is_android or Game.last_input_device == "touch"
		for i in range(pending_skill_list.size()):
			var ci = i
			var sk: Dictionary = pending_skill_list[i]
			var usable = _can_use_skill(a, sk)
			var cost_txt = ""
			if pending_cmd_type == "uta":
				cost_txt = " [喜%d/哀%d]" % [int(sk.get("cost_joy", 0)), int(sk.get("cost_woe", 0))]
			var lbl = "%s%s" % [sk["name"], cost_txt]
			var b = _add_cmd_button(lbl, i == skill_cursor, func():
				if is_tm and _touch_preview_idx != ci:
					skill_cursor = ci
					_touch_preview_idx = ci
					AudioManager.play_se("se_cursor")
					_rebuild_cmd_menu()
				else:
					_touch_preview_idx = -1
					_select_skill(ci)
			, (not usable) and (not is_tm))
			if is_tm and not usable:
				b.modulate = Color(0.62, 0.60, 0.66, 0.85)
			if i == skill_cursor:
				sel_btn = b
		if skill_cursor < pending_skill_list.size():
			var csk: Dictionary = pending_skill_list[skill_cursor]
			var el_n = Data.get_element_name(str(csk.get("element", "none")))
			var meta_parts: Array = []
			if int(csk.get("power", 0)) > 0:
				meta_parts.append("威力%d" % int(csk["power"]))
			if pending_cmd_type == "uta":
				meta_parts.append("糸:喜%d/哀%d" % [int(csk.get("cost_joy", 0)), int(csk.get("cost_woe", 0))])
			else:
				if int(csk.get("joy", 0)) > 0: meta_parts.append("喜+%d" % int(csk["joy"]))
				if int(csk.get("woe", 0)) > 0: meta_parts.append("哀+%d" % int(csk["woe"]))
				if int(csk.get("rage", 0)) != 0: meta_parts.append("いかり%+d" % int(csk["rage"]))
			var lock_txt = "" if _can_use_skill(a, csk) else "（※いまは つかえない）"
			var tap_hint = ""
			if is_tm and _can_use_skill(a, csk):
				tap_hint = "  ★もう一度タップで発動！" if _touch_preview_idx == skill_cursor else "  （タップで効果確認→再タップで発動）"
			desc_label.text = "【%s】[%s] %s%s%s\n%s" % [
				csk["name"], el_n, " ".join(meta_parts), lock_txt, tap_hint, str(csk.get("desc", ""))
			]
	elif menu_depth == 3:
		var is_touch_bt: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
		cmd_title.text = "あいてを えらぶ（タップで決定）" if is_touch_bt else "あいてを えらぶ（←→ / Z）"
		cmd_scroll.scroll_vertical = 0
		if target_is_ally:
			var t_a: Dictionary = allies[target_cursor]
			_add_cmd_button("%s（いのち %d/%d）" % [t_a["name"], t_a["hp"], t_a["max_hp"]], true, func(): _confirm_target())
			desc_label.text = ("対象：【%s】  タップで けってい" if is_touch_bt else "対象：【%s】  ←→ で へんこう ／ Z で けってい") % t_a["name"]
		else:
			var t_e: Dictionary = enemies[target_cursor]
			_add_cmd_button("%s" % t_e["name"], true, func(): _confirm_target())
			desc_label.text = ("対象：【%s】  タップで けってい" if is_touch_bt else "対象：【%s】  ←→ で へんこう ／ Z で けってい") % t_e["name"]
	if sel_btn != null and cmd_scroll != null and _touch_preview_idx < 0:
		var est_stride = 22
		var view_h = maxi(1, int(cmd_scroll.size.y))
		cmd_scroll.scroll_vertical = maxi(0, sel_idx * est_stride + int(est_stride * 0.5) - int(view_h * 0.5))
		_sync_scroll_to(cmd_scroll, sel_btn)
	_refresh_status_ui()


func _add_cmd_button(txt: String, selected: bool, cb: Callable, disabled: bool = false) -> Button:
	return _add_cmd_button_to(cmd_list, txt, selected, cb, disabled, 218)


func _add_cmd_button_to(parent_box: Container, txt: String, selected: bool, cb: Callable, disabled: bool = false, min_w: int = 218) -> Button:
	var btn = Button.new()
	btn.text = ("▶ " if selected else "　 ") + txt
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = disabled
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(min_w, 20)
	btn.add_theme_font_size_override("font_size", 11)
	if selected:
		btn.add_theme_stylebox_override("normal", _sel_style)
		btn.add_theme_stylebox_override("disabled", _sel_dis_style)
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
		btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.65, 0.62))
	else:
		btn.modulate = Color(0.78, 0.78, 0.84) if not disabled else Color(0.55, 0.52, 0.58)
	btn.pressed.connect(cb)
	parent_box.add_child(btn)
	return btn


func _sync_scroll_to(scroll: ScrollContainer, btn: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(scroll) or not is_instance_valid(btn):
		return
	var view_h = int(scroll.size.y)
	if view_h <= 0:
		return
	var parent_c = btn.get_parent() as Control
	var content_h = int(parent_c.size.y) if parent_c != null else 0
	var max_scroll = maxi(0, content_h - view_h)
	var center_y = int(btn.position.y + btn.size.y * 0.5 - float(view_h) * 0.5)
	scroll.scroll_vertical = clampi(center_y, 0, max_scroll)


func _can_use_skill(a: Dictionary, sk: Dictionary) -> bool:
	var extra: Dictionary = sk.get("extra", {})
	if sk.has("cost_joy"):
		if joy_threads < int(sk.get("cost_joy", 0)) or woe_threads < int(sk.get("cost_woe", 0)):
			return false
	if extra.get("requires_weave", false) and not _is_woven():
		return false
	if sk["id"] == "u_hito_sanbika" and a["kami_form"] != "human":
		return false
	if extra.has("rage_min"):
		var r = Game.rage if a["id"] == "beni" else Game.rou_rage
		if r < int(extra["rage_min"]):
			return false
	if sk["id"] == "u_tennoikari" and Game.rage < 50:
		return false
	return true


func _process(delta: float) -> void:
	_anim_time += delta
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if enemy_row != null and is_instance_valid(enemy_row):
			if _shake_timer > 0.0:
				enemy_row.position = _enemy_row_base_pos + Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength * 0.5, _shake_strength * 0.5))
			else:
				enemy_row.position = _enemy_row_base_pos
				_shake_strength = 0.0
	for i in range(mini(enemies.size(), enemy_nodes.size())):
		var e: Dictionary = enemies[i]
		var en_tex: TextureRect = enemy_nodes[i]["tex"]
		if en_tex == null or not is_instance_valid(en_tex):
			continue
		if e["hp"] <= 0:
			continue
		var ht: float = float(_enemy_hit_timers.get(i, 0.0))
		if ht > 0.0:
			ht = maxf(0.0, ht - delta)
			_enemy_hit_timers[i] = ht
			var shake_x = sin(ht * 95.0) * 5.0 * (ht / 0.24)
			en_tex.position.x = shake_x
			en_tex.modulate = Color(1.6, 0.55, 0.55, 1.0) if ht > 0.06 else Color.WHITE
		else:
			en_tex.position.x = 0.0
			var bob = sin(_anim_time * 2.4 + float(i) * 1.3) * 2.2
			en_tex.position.y = bob
			en_tex.modulate = Color.WHITE
	if phase != Phase.END and Input.is_action_just_pressed("battle_auto"):
		_toggle_auto_battle()
		return
	if _waiting_ok:
		if Input.is_action_just_pressed("ok"):
			_waiting_ok = false
		return
	if phase != Phase.INPUT or _auto_dispatching:
		return
	if Input.is_action_just_pressed("battle_info"):
		show_info_popup = not show_info_popup
		_refresh_info_popup()
		return
	if show_info_popup:
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("ok"):
			show_info_popup = false
			info_popup.visible = false
		return

	if menu_depth == 3:
		if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_up"):
			_cycle_target(-1)
		elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_down"):
			_cycle_target(1)
		elif Input.is_action_just_pressed("ok"):
			_confirm_target()
		elif Input.is_action_just_pressed("cancel"):
			AudioManager.play_se("se_cancel")
			menu_depth = 0 if pending_cmd_type == "gaze" else (1 if pending_cmd_type == "item" else 2)
			_rebuild_cmd_menu()
		return

	if Input.is_action_just_pressed("move_up"):
		_move_cursor(-1)
	elif Input.is_action_just_pressed("move_down"):
		_move_cursor(1)
	elif menu_depth == 0 and (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right")):
		var n = _get_root_commands(allies[input_member_idx]).size()
		if n > 3:
			AudioManager.play_se("se_cursor")
			if root_cursor < 3:
				root_cursor = mini(n - 1, root_cursor + 3)
			else:
				root_cursor = root_cursor - 3
			_rebuild_cmd_menu()
	elif Input.is_action_just_pressed("ok") or (Input.is_action_just_pressed("move_right") and menu_depth == 1):
		if menu_depth == 0: _select_root(root_cursor)
		elif menu_depth == 1: _select_sub(sub_cursor)
		elif menu_depth == 2: _select_skill(skill_cursor)
	elif Input.is_action_just_pressed("cancel") or (Input.is_action_just_pressed("move_left") and menu_depth > 0):
		AudioManager.play_se("se_cancel")
		if menu_depth > 0:
			menu_depth -= 1
			_rebuild_cmd_menu()


func _move_cursor(delta_i: int) -> void:
	AudioManager.play_se("se_cursor")
	if menu_depth == 0:
		var n = _get_root_commands(allies[input_member_idx]).size()
		root_cursor = (root_cursor + delta_i + n) % n
	elif menu_depth == 1:
		var n = 2 if pending_cmd_type == "guard" else maxi(1, pending_group_list.size())
		sub_cursor = (sub_cursor + delta_i + n) % n
	elif menu_depth == 2:
		var n = maxi(1, pending_skill_list.size())
		skill_cursor = (skill_cursor + delta_i + n) % n
	_rebuild_cmd_menu()


func _select_root(idx: int) -> void:
	_touch_preview_idx = -1
	var a: Dictionary = allies[input_member_idx]
	var cmds = _get_root_commands(a)
	var cid: String = cmds[idx]["id"]
	pending_cmd_type = cid
	AudioManager.play_se("se_ok")
	if cid == "kanjou":
		var learned = Game.get_member_kanjou(a["id"])
		pending_skill_list.clear()
		var fam_order: Array = Data.skill_rules.get("menu", {}).get("families", [])
		for fam in fam_order:
			for k in learned:
				if str(k.get("family", "")) == str(fam):
					pending_skill_list.append(k)
		for k in learned:
			if not pending_skill_list.has(k):
				pending_skill_list.append(k)
		skill_cursor = 0
		menu_depth = 2
		_rebuild_cmd_menu()
	elif cid == "uta":
		var learned = Game.get_member_uta(a["id"])
		pending_skill_list.clear()
		for u in learned:
			pending_skill_list.append(u)
		skill_cursor = 0
		menu_depth = 2
		_rebuild_cmd_menu()
	elif cid == "guard":
		sub_cursor = 0
		menu_depth = 1
		_rebuild_cmd_menu()
	elif cid == "item":
		pending_group_list.clear()
		for k in Game.items.keys():
			if int(Game.items[k]) <= 0:
				continue
			var p = Game.parse_item_key(k)
			var it: Dictionary = Data.items.get(p["id"], {})
			if it.get("kind", "") == "consumable":
				if p["id"] == "i_blueberry" and blueberry_used:
					continue
				pending_group_list.append(k)
		sub_cursor = 0
		menu_depth = 1
		_rebuild_cmd_menu()
	elif cid == "gaze":
		var living_cnt = 0
		for e in enemies:
			if e["hp"] > 0:
				living_cnt += 1
		target_is_ally = false
		target_cursor = _first_living_enemy()
		if living_cnt <= 1:
			queued_actions[input_member_idx] = {"type": "gaze", "target_idx": target_cursor}
			_advance_input_member()
		else:
			menu_depth = 3
			_rebuild_cmd_menu()
	elif cid == "flee":
		queued_actions[input_member_idx] = {"type": "flee"}
		_advance_input_member()


func _select_sub(idx: int) -> void:
	var a: Dictionary = allies[input_member_idx]
	AudioManager.play_se("se_ok")
	if pending_cmd_type == "guard":
		queued_actions[input_member_idx] = {"type": "guard", "thread": "joy" if idx == 0 else "woe"}
		_advance_input_member()
		return
	if pending_cmd_type == "item":
		if pending_group_list.is_empty():
			return
		pending_item_key = pending_group_list[idx]
		var p = Game.parse_item_key(pending_item_key)
		var it: Dictionary = Data.items.get(p["id"], {})
		var eff: String = str(it.get("effect", ""))
		if eff in ["heal_hp_all", "heal_ratio_all", "cure_party", "revive_all_and_heal", "gaze_all_enemies", "thread_joy", "thread_woe", "rage_down"]:
			queued_actions[input_member_idx] = {"type": "item", "item_key": pending_item_key, "target_idx": 0}
			_advance_input_member()
		elif eff == "cure" and p["size"] == "large":
			queued_actions[input_member_idx] = {"type": "item", "item_key": pending_item_key, "target_idx": 0}
			_advance_input_member()
		else:
			target_is_ally = true
			target_cursor = 0
			menu_depth = 3
			_rebuild_cmd_menu()
		return





	var grp: String = str(pending_group_list[idx])
	pending_skill_list.clear()
	if pending_cmd_type == "kanjou":
		for k in Game.get_member_kanjou(a["id"]):
			if k["family"] == grp:
				pending_skill_list.append(k)
	else:
		for u in Game.get_member_uta(a["id"]):
			if u["genre"] == grp:
				pending_skill_list.append(u)
	skill_cursor = 0
	menu_depth = 2
	_rebuild_cmd_menu()


func _select_skill(idx: int) -> void:
	if idx >= pending_skill_list.size():
		return
	var a: Dictionary = allies[input_member_idx]
	var sk: Dictionary = pending_skill_list[idx]
	if not _can_use_skill(a, sk):
		AudioManager.play_se("se_cancel")
		return
	AudioManager.play_se("se_ok")
	pending_chosen_skill = sk
	var tgt: String = str(sk.get("target", "enemy_one"))
	if tgt in ["enemy_all", "all_enemies", "random_enemies", "ally_all", "all_allies", "self"]:
		queued_actions[input_member_idx] = {"type": pending_cmd_type, "skill": sk, "target_idx": 0}
		_advance_input_member()
	elif tgt in ["ally_one", "ally", "ally_dead"]:
		target_is_ally = true
		target_cursor = 0
		menu_depth = 3
		_rebuild_cmd_menu()
	else:
		var living_cnt = 0
		for e in enemies:
			if e["hp"] > 0:
				living_cnt += 1
		target_is_ally = false
		target_cursor = _first_living_enemy()
		if living_cnt <= 1:
			queued_actions[input_member_idx] = {"type": pending_cmd_type, "skill": sk, "target_idx": target_cursor}
			_advance_input_member()
		else:
			menu_depth = 3
			_rebuild_cmd_menu()


func _cycle_target(dir_i: int) -> void:
	AudioManager.play_se("se_cursor")
	if target_is_ally:
		target_cursor = (target_cursor + dir_i + allies.size()) % allies.size()
	else:
		for _step in range(enemies.size()):
			target_cursor = (target_cursor + dir_i + enemies.size()) % enemies.size()
			if enemies[target_cursor]["hp"] > 0:
				break
	_rebuild_cmd_menu()


func _confirm_target() -> void:
	AudioManager.play_se("se_ok")
	if pending_cmd_type == "gaze":
		queued_actions[input_member_idx] = {"type": "gaze", "target_idx": target_cursor}
	elif pending_cmd_type == "item":
		queued_actions[input_member_idx] = {"type": "item", "item_key": pending_item_key, "target_idx": target_cursor}
	else:
		queued_actions[input_member_idx] = {"type": pending_cmd_type, "skill": pending_chosen_skill, "target_idx": target_cursor}
	_advance_input_member()


func _input(event: InputEvent) -> void:
	var is_tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
	if not is_tap:
		return
	if _waiting_ok:
		_waiting_ok = false
		if get_viewport():
			get_viewport().set_input_as_handled()
		return
	if show_info_popup:
		show_info_popup = false
		if info_popup != null:
			info_popup.visible = false
		if get_viewport():
			get_viewport().set_input_as_handled()


func _refresh_info_popup() -> void:
	info_popup.visible = show_info_popup
	if not show_info_popup:
		return
	var lines: Array = ["【みつめた こと】"]
	for e in enemies:
		if e["hp"] <= 0:
			continue
		if not e["scanned"]:
			lines.append("%s：まだ みつめて いない" % e["name"])
		else:
			var el_nm = Data.get_element_name(e["element"])
			var mat: String = str(e["data"].get("look", ""))
			lines.append("%s（属性:%s / いのち:%d/%d）\n　つぎ：%s\n　材料：%s" % [e["name"], el_nm, e["hp"], e["max_hp"], e["next_skill"], mat])
	info_popup_label.text = "\n".join(lines)


func _execute_round() -> void:
	phase = Phase.ORDER
	cmd_title.text = "あらがい中..."
	for c in cmd_list.get_children():
		c.queue_free()
	desc_label.text = ""

	# Build speed-ordered queue
	var actors: Array = []
	for i in range(allies.size()):
		if not queued_actions.has(i):
			continue
		var a: Dictionary = allies[i]
		var act: Dictionary = queued_actions[i]
		var spd: float = float(_eff_stat(a, "spd")) * randf_range(0.9, 1.1)
		if act.get("type") == "guard" or (act.get("skill", {}).get("extra", {}).get("priority", false)):
			spd += 1000.0
		actors.append({"is_ally": true, "idx": i, "spd": spd, "act": act})
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		if e["hp"] <= 0:
			continue
		var spd: float = float(_eff_stat(e, "spd")) * randf_range(0.9, 1.1)
		actors.append({"is_ally": false, "idx": i, "spd": spd})
	actors.sort_custom(func(x, y): return x["spd"] > y["spd"])

	phase = Phase.ACT
	round_harmony_chain = 0
	var utagau_coughed_this_round = false
	for item in actors:
		if _check_battle_ended():
			return
		if item["is_ally"]:
			var a: Dictionary = allies[item["idx"]]
			if a["hp"] <= 0:
				continue
			# Check cage / sleep / fear
			if _has_status(a, "cage"):
				await _show_log("%s は かごに とらわれて うごけない！" % a["name"])
				continue
			if _has_status(a, "sleep"):
				await _show_log("%s は ひかりの なかで ねむっている……" % a["name"])
				continue
			if _has_status(a, "fear") and randf() < 0.25:
				await _show_log("%s は おびえて うずくまって しまった！" % a["name"])
				continue

			# Execute repeated canon skill first (doesn't consume turn)
			if not a["repeat_skill"].is_empty():
				var rsk: Dictionary = a["repeat_skill"]
				a["repeat_skill"] = {}
				await _show_log("%s の 羽音のカノン が こだまする！" % a["name"])
				await _perform_skill(a, rsk, _random_living_enemy(), true)
				if _check_battle_ended():
					return

			var act: Dictionary = item["act"]
			# Check utagau cough canceling song
			if act.get("type") == "uta" and utagau_coughed_this_round:
				await _show_log("%s の うたは ひどい せきばらいに うちけされた！" % a["name"])
				continue

			var act_t: String = str(act.get("type", ""))
			if act_t == "kanjou" or act_t == "uta":
				round_harmony_chain += 1
				if round_harmony_chain >= 2:
					var h_pct = 15 if round_harmony_chain == 2 else (30 if round_harmony_chain == 3 else 50)
					_spawn_battle_popup("♪ きょうめい ×%d (+%d%%)" % [round_harmony_chain, h_pct], Vector2(260, 56), Color(1.0, 0.88, 0.42))
					if round_harmony_chain == 4:
						for al_h in allies:
							if al_h["hp"] > 0:
								var h_amt = maxi(1, int(round(float(al_h["max_hp"]) * 0.10)))
								al_h["hp"] = mini(al_h["max_hp"], al_h["hp"] + h_amt)
						if allies.size() > 0:
							_modify_rage(allies[0], 6)
						_spawn_battle_popup("♪ 大合唱！ 全体HP回復＆いかり+6", Vector2(210, 38), Color(1.0, 0.72, 0.88))

			var repeats = 2 if a["double_action_next"] else 1
			a["double_action_next"] = false
			for _rep in range(repeats):
				if _check_battle_ended() or a["hp"] <= 0:
					break
				var fled = await _perform_ally_action(a, act)
				if fled:
					_finish_battle("fled")
					return
		else:
			var e: Dictionary = enemies[item["idx"]]
			if e["hp"] <= 0:
				continue
			if _has_status(e, "cage") or _has_status(e, "sleep"):
				await _show_log("%s は うごけない！" % e["name"])
				continue
			if _has_status(e, "fear") and randf() < 0.25:
				await _show_log("%s は おびえて いる！" % e["name"])
				continue
			var e_acts: int = 2 if special_mode == "ult_3" else 1
			for _ea in range(e_acts):
				if _check_battle_ended() or e["hp"] <= 0:
					break
				if _ea == 1:
					await _show_log("【終極の威圧】%s の 連続行動！" % e["name"])
				var coughed = await _perform_enemy_action(e)
				if coughed:
					utagau_coughed_this_round = true

		# Chapter 2 scripted Tendo event ends after 1 round with Namekuji calming Beni!
		if special_mode == "tendo_event" and round_num >= 1:
			await _show_log("なめくじ：ちり、ちり。なぞを ひとつ。いかりは もつ ものか、もたれる ものか。")
			allies[0]["tendo_turns"] = 0
			Game.rage = 50
			_finish_battle("tendo_calmed")
			return

	if _check_battle_ended():
		return

	await _process_round_end()
	if _check_battle_ended():
		return
	_start_next_round()


func _perform_ally_action(a: Dictionary, act: Dictionary) -> bool:
	var t: String = str(act["type"])
	if t == "flee":
		var always = bool(a["eff"].get("flee_always", false))
		var base_flee: float = float(Data.battle_constants.get("flee_base", 0.7))
		if always or randf() < base_flee:
			AudioManager.play_se("se_battle_flee")
			_try_party_quote("はばたく（成功）")
			await _show_log("はばたいた。")
			return true
		else:
			AudioManager.play_se("se_cancel")
			_try_party_quote("はばたく（失敗）")
			await _show_log("はばたけなかった。")
			return false
	if t == "guard":
		AudioManager.play_se("se_battle_guard")
		a["guarding"] = true
		if act["thread"] == "joy":
			_add_threads(1, 0)
			await _show_log("%s は みを まもり、よろこびの糸を 1本 つむいだ。" % a["name"])
		else:
			_add_threads(0, 1)
			await _show_log("%s は みを まもり、かなしみの糸を 1本 つむいだ。" % a["name"])
		return false
	if t == "gaze":
		AudioManager.play_se("se_battle_gaze")
		var ti: int = int(act["target_idx"])
		if ti >= enemies.size() or enemies[ti]["hp"] <= 0:
			ti = _first_living_enemy()
		var e: Dictionary = enemies[ti]
		e["scanned"] = true
		Game.zukan_enemies_scanned[e["id"]] = true
		a["gaze_crit_bonus"] = true
		var el_nm = Data.get_element_name(e["element"])
		var msg = "%s を みつめた！ 属性:%s いのち:%d/%d" % [e["name"], el_nm, e["hp"], e["max_hp"]]
		if a["eff"].get("gaze_reason", false) or a["eff"].get("gaze_reveal_next", false):
			msg += "\nつぎの こうどう：「%s」（くせ：%s）" % [e["next_skill"], str(e["data"].get("habit", ""))]
		await _show_log(msg)
		return false
	if t == "item":
		await _perform_item(a, str(act["item_key"]), int(act["target_idx"]))
		return false
	if t == "kanjou" or t == "uta":
		var sk: Dictionary = act["skill"]
		var ti: int = int(act["target_idx"])
		if _has_status(a, "confuse"):
			ti = _random_living_enemy()
		await _perform_skill(a, sk, ti, t == "uta")
	return false


func _perform_skill(a: Dictionary, sk: Dictionary, target_idx: int, is_uta: bool) -> void:
	var extra: Dictionary = sk.get("extra", {})
	if is_uta:
		# 幕間うぶすな：なづけ（名前が「なにか」になって うたが でない）
		if _has_status(a, "nazuke"):
			await _show_log("%s は なまえを とられて「なにか」に なっている。うたが でない！" % a["name"])
			return
		# Check doubt 50% misfire
		if _has_status(a, "doubt") and randf() < 0.5:
			await _show_log("%s は うたがいに とらわれ、%s が でなかった！" % [a["name"], sk["name"]])
			return
		var cj = int(sk.get("cost_joy", 0))
		var cw = int(sk.get("cost_woe", 0))
		if joy_threads < cj or woe_threads < cw:
			await _show_log("糸が たりない！")
			return
		joy_threads -= cj
		woe_threads -= cw
		song_streak_count += 1
		AudioManager.play_uta_se(sk["id"], str(sk.get("genre", "")))
		GachaSystem.record_progress("uta_used", 1)
		_flash_fx("res://art/fx/fx_uta_wave.png")
	else:
		song_streak_count = 0
		_add_threads(int(sk.get("joy", 0)), int(sk.get("woe", 0)))
		var rage_delta = int(sk.get("rage", 0))
		if rage_delta != 0:
			_modify_rage(a, rage_delta)
		_flash_fx("res://art/fx/fx_kanjou_%s.png" % str(sk.get("family", "いかり")))

	if extra.has("gain_joy"):
		_add_threads(int(extra["gain_joy"]), 0)

	# Self HP cost
	if extra.has("self_hp_cost_ratio"):
		var cost = maxi(1, int(round(float(a["max_hp"]) * float(extra["self_hp_cost_ratio"]))))
		a["hp"] = maxi(1, a["hp"] - cost)

	# Repeat next turn (羽音のカノン)
	if extra.get("repeat_next_turn", false):
		a["repeat_skill"] = sk

	var kind: String = str(sk.get("kind", "damage"))
	var tgt_mode: String = str(sk.get("target", "enemy_one"))
	var is_enemy_target: bool = tgt_mode in ["enemy", "enemy_one", "enemy_all", "all_enemies", "random_enemies"]

	# Support / Heal / Buff / Cure skills
	if not is_enemy_target and kind in ["heal", "buff", "cure", "revive"]:
		var targets: Array = [a] if tgt_mode == "self" else (allies if tgt_mode in ["ally_all", "all_allies"] else [allies[clampi(target_idx, 0, allies.size() - 1)]])
		var sup_msgs: Array = ["%s の %s！" % [a["name"], sk["name"]]]
		for ta in targets:
			if extra.has("revive_hp_ratio") and ta["hp"] <= 0:
				ta["hp"] = maxi(1, int(round(float(ta["max_hp"]) * float(extra["revive_hp_ratio"]))))
				ta["statuses"].clear()
				sup_msgs.append("%s が めを さました！" % ta["name"])
				_try_party_quote("ねむりから おきた", ta["id"])
				AudioManager.play_se("se_heal")
			elif ta["hp"] > 0:
				if int(sk.get("power", 0)) > 0:
					var h_mult = 1.3 if (a["id"] == "kami" and a["kami_form"] == "light") else 1.0
					var heal = int(round(float(_eff_stat(a, "spr")) * (float(sk["power"]) / 100.0) * 1.5 * randf_range(0.95, 1.05) * h_mult))
					ta["hp"] = mini(ta["max_hp"], ta["hp"] + maxi(1, heal))
					sup_msgs.append("%s の いのちが %d もどった。" % [ta["name"], heal])
					AudioManager.play_se("se_heal")
				elif extra.has("heal_ratio"):
					var heal = maxi(1, int(round(float(ta["max_hp"]) * float(extra["heal_ratio"]))))
					ta["hp"] = mini(ta["max_hp"], ta["hp"] + heal)
					sup_msgs.append("%s の いのちが %d もどった。" % [ta["name"], heal])
					AudioManager.play_se("se_heal")
				var turns = int(extra.get("turns", 3))
				for stat_k in ["atk", "def", "spr", "spd"]:
					if extra.has(stat_k + "_up"):
						ta["buffs"][stat_k] = {"val": float(extra[stat_k + "_up"]), "turns": turns}
					if extra.has("self_" + stat_k + "_up") and ta == a:
						ta["buffs"][stat_k] = {"val": float(extra["self_" + stat_k + "_up"]), "turns": turns}
				if extra.has("self_evade_up") and ta == a:
					a["evade_buff"] = int(float(extra["self_evade_up"]) * 100.0)
				if extra.get("taunt", false) and ta == a:
					a["taunt_turns"] = turns
				if extra.has("regen_ratio"):
					ta["regen_ratio"] = float(extra["regen_ratio"])
					ta["regen_turns"] = turns
				if extra.has("cure"):
					_cure_statuses(ta, extra["cure"])
		await _show_log("\n".join(sup_msgs))
		if extra.has("extra_action_chance") and randf() < float(extra["extra_action_chance"]):
			a["double_action_next"] = true
			await _show_log("%s は もういちど うごける きざし！" % a["name"])
		return

	# Offensive / Debuff skills
	var e_targets: Array = []
	var is_random_hits: bool = (tgt_mode == "random_enemies")
	if tgt_mode in ["enemy_all", "all_enemies"]:
		for e in enemies:
			if e["hp"] > 0:
				e_targets.append(e)
	elif not is_random_hits:
		var ti = clampi(target_idx, 0, enemies.size() - 1)
		if enemies[ti]["hp"] <= 0:
			ti = _first_living_enemy()
		if ti >= 0 and ti < enemies.size() and enemies[ti]["hp"] > 0:
			e_targets.append(enemies[ti])

	# Rage consumption for gekido / tennoikari
	var consumed_rage = 0
	if extra.has("rage_cost"):
		var cur_r = Game.rage if a["id"] == "beni" else Game.rou_rage
		if str(extra["rage_cost"]) == "all":
			consumed_rage = cur_r
			if a["id"] == "beni": Game.rage = 0
			else: Game.rou_rage = 0
		else:
			consumed_rage = mini(cur_r, int(extra["rage_cost"]))
			if a["id"] == "beni": Game.rage -= consumed_rage
			else: Game.rou_rage -= consumed_rage

	# Cure party side effect (e.g. u_koorogi cures party doubt!)
	if extra.has("cure_party"):
		for al in allies:
			_cure_statuses(al, [str(extra["cure_party"])])

	var hits = int(extra.get("hits", 1))
	var msgs: Array = ["%s の %s！" % [a["name"], sk["name"]]]
	var hit_pairs: Array = []
	if is_random_hits:
		for _h in range(hits):
			hit_pairs.append(null) # Resolve living random target on each hit
	else:
		for e in e_targets:
			for _h in range(hits):
				hit_pairs.append(e)

	var zero_power_debuff: bool = (int(sk.get("power", 0)) <= 0 and not extra.has("power_per_rage"))
	for pair_e in hit_pairs:
		var e: Dictionary
		if pair_e == null:
			var r_idx = _random_living_enemy()
			if r_idx < 0 or r_idx >= enemies.size() or enemies[r_idx]["hp"] <= 0:
				break
			e = enemies[r_idx]
		else:
			e = pair_e
			if e["hp"] <= 0:
				continue

		if zero_power_debuff:
			var applied_any = false
			var turns0 = int(extra.get("turns", 3))
			for sk_k in ["atk", "def", "spd"]:
				if extra.has(sk_k + "_down"):
					e["buffs"][sk_k] = {"val": -float(extra[sk_k + "_down"]), "turns": turns0}
					applied_any = true
			if extra.has("status") and randf() < float(extra.get("chance", 0.5)):
				_inflict_status(e, str(extra["status"]))
				msgs.append("%s は %s に なった！" % [e["name"], str(Data.statuses.get(extra["status"], {}).get("name", extra["status"]))])
				applied_any = true
			if extra.get("dispel_buffs", false):
				e["buffs"].clear()
				applied_any = true
			if applied_any and not extra.has("status"):
				msgs.append("%s の ちからが よわまった！" % e["name"])
			elif not applied_any:
				msgs.append("%s には きかなかった！" % e["name"])
			continue

		var hit_res = _calc_and_apply_damage(a, e, sk, is_uta, consumed_rage)
		if hit_res["missed"]:
			msgs.append("%s には はずれた！" % e["name"])
			_try_party_quote("かんじょうが はずれた", a["id"])
		else:
			var is_weak = bool(hit_res.get("weak", false))
			var ctxt = "よちょう！ " if hit_res["crit"] else ""
			var wtxt = "じゃくてん！ " if is_weak else ""
			msgs.append("%s%s%s に %d の いたで！" % [wtxt, ctxt, e["name"], hit_res["dmg"]])
			var pop_col = Color(1.0, 0.90, 0.35) if (hit_res["crit"] or is_weak) else Color(1.0, 0.96, 0.92)
			_spawn_battle_popup(("%s%s-%d" % [wtxt, ctxt, hit_res["dmg"]]), Vector2(280 + randf_range(-40, 40), 92), pop_col)
			if is_weak:
				if joy_threads <= woe_threads:
					_add_threads(1, 0)
				else:
					_add_threads(0, 1)
				_spawn_battle_popup("WEAK! +糸", Vector2(280 + randf_range(-30, 30), 72), Color(1.0, 0.85, 0.30))
				_trigger_shake(4.5, 0.20)
			if hit_res["crit"]:
				AudioManager.play_se("se_battle_crit")
				_try_party_quote("よちょう（会心）", a["id"])
				_trigger_shake(5.5, 0.24)
			else:
				AudioManager.play_se("se_hit")
			var hit_ei = enemies.find(e)
			if hit_ei >= 0:
				_enemy_hit_timers[hit_ei] = 0.24
			_mei_on_hit(a, e, hit_res, msgs)
			# Counter if Questioner is waiting for answer
			if e["counter_turns"] > 0 and e["hp"] > 0:
				var cdmg = maxi(1, int(round(float(e["atk"]) * 0.9)))
				a["hp"] = maxi(0, a["hp"] - cdmg)
				msgs.append("%s の はんげき！ %s に %d！" % [e["name"], a["name"], cdmg])
			# Apply debuffs/status/scan/dispel/steal
			var turns = int(extra.get("turns", 3))
			for sk_k in ["atk", "def", "spd"]:
				if extra.has(sk_k + "_down"):
					e["buffs"][sk_k] = {"val": -float(extra[sk_k + "_down"]), "turns": turns}
			if extra.has("status") and randf() < float(extra.get("chance", 0.5)):
				_inflict_status(e, str(extra["status"]))
				msgs.append("%s は %s に なった！" % [e["name"], str(Data.statuses.get(extra["status"], {}).get("name", extra["status"]))])
			if float(a["eff"].get("poison_on_hit", 0.0)) > 0.0 and randf() < float(a["eff"]["poison_on_hit"]):
				_inflict_status(e, "poison")
			if extra.get("scan", false):
				e["scanned"] = true
				Game.zukan_enemies_scanned[e["id"]] = true
			if extra.get("dispel_buffs", false):
				e["buffs"].clear()
			if extra.get("steal_farthing", false):
				var stolen = randi_range(4, 12)
				Game.birobiro += stolen
				msgs.append("びろびろを %dまい うばった！" % stolen)
			# Enemy mutter once when below 50% HP
			if e["hp"] > 0 and e["hp"] * 2 <= e["max_hp"] and not e["muttered"]:
				e["muttered"] = true
				var mt: String = str(e["data"].get("mutter", ""))
				if mt != "":
					msgs.append("%s「%s」" % [e["name"], mt])

	# Self side effects
	if extra.has("heal_self_ratio"):
		var hl = maxi(1, int(round(float(a["max_hp"]) * float(extra["heal_self_ratio"]))))
		a["hp"] = mini(a["max_hp"], a["hp"] + hl)
	var sturns = int(extra.get("turns", 3))
	for sk_k in ["atk", "def", "spr", "spd"]:
		if extra.has("self_" + sk_k + "_up"):
			a["buffs"][sk_k] = {"val": float(extra["self_" + sk_k + "_up"]), "turns": sturns}
		if extra.has("self_" + sk_k + "_down"):
			a["buffs"][sk_k] = {"val": -float(extra["self_" + sk_k + "_down"]), "turns": sturns}
	if extra.has("stack_per_use"):
		a["nenbutsu_stacks"] = mini(int(extra.get("stack_max", 5)), int(a["nenbutsu_stacks"]) + 1)

	a["gaze_crit_bonus"] = false
	await _show_log("\n".join(msgs))
	if extra.has("extra_action_chance") and randf() < float(extra["extra_action_chance"]):
		a["double_action_next"] = true
		await _show_log("%s は もういちど うごける きざし！" % a["name"])


# 刻印れんがの 銘：当てたときの 特別な 効果（こだま・いなずま・波・すう・さいふ・ばなな）
func _mei_on_hit(a: Dictionary, e: Dictionary, hit_res: Dictionary, msgs: Array) -> void:
	var eff: Dictionary = a["eff"]
	var dmg: int = int(hit_res.get("dmg", 0))
	if dmg <= 0:
		return
	if e["hp"] <= 0:
		# たおした とき：骨・王冠・さいごの牙
		var kh: float = float(eff.get("mei_kill_heal", 0.0))
		if kh > 0.0 and a["hp"] > 0:
			var hl0: int = maxi(1, int(round(float(a["max_hp"]) * kh)))
			a["hp"] = mini(a["max_hp"], a["hp"] + hl0)
			msgs.append("%s は 骨を かじって いのちを %d とりもどした。" % [a["name"], hl0])
		if int(eff.get("mei_kill_thread", 0)) > 0:
			_add_threads(1, 1 if eff.get("mei_kill_thread_both", false) else 0)
			msgs.append("王冠が かがやいた。糸が ふえた！")
		if eff.get("mei_kill_haste", false):
			a["double_action_next"] = true
			msgs.append("%s は とどめの いきおいで もう一度 うごける！" % a["name"])
	if hit_res.get("crit", false) and float(eff.get("mei_crit_drain", 0.0)) > 0.0 and a["hp"] > 0:
		var cd: int = maxi(1, int(round(float(a["max_hp"]) * float(eff["mei_crit_drain"]))))
		a["hp"] = mini(a["max_hp"], a["hp"] + cd)
		msgs.append("星の 月あかり。%s は いのちを %d すった。" % [a["name"], cd])
	var hs: float = float(eff.get("mei_haste", 0.0))
	if hs > 0.0 and randf() < hs and not a.get("double_action_next", false):
		a["double_action_next"] = true
		msgs.append("%s は もう一度 うごける！" % a["name"])
	var stc: float = float(eff.get("mei_status_c", 0.0))
	if stc > 0.0 and e["hp"] > 0 and str(eff.get("mei_status", "")) != "" and randf() < stc:
		if _inflict_status(e, str(eff["mei_status"])):
			msgs.append("%s は %s に なった！" % [e["name"], str(Data.statuses.get(eff["mei_status"], {}).get("name", eff["mei_status"]))])
	var ech: float = float(eff.get("mei_echo", 0.0))
	if ech > 0.0:
		var n := 0
		while n < 6 and e["hp"] > 0 and randf() < (ech if n == 0 else ech * 0.7):
			var d2: int = maxi(1, int(round(float(dmg) * float(eff.get("mei_echo_r", 0.4)))))
			e["hp"] = maxi(0, e["hp"] - d2)
			msgs.append("こだま%s！ %s に %d！" % ["" if n == 0 else "×%d" % (n + 1), e["name"], d2])
			n += 1
			if not eff.get("mei_echo_chain", false):
				break
	var bch: float = float(eff.get("mei_bolt", 0.0))
	if bch > 0.0 and (randf() < bch or (hit_res.get("crit", false) and eff.get("mei_bolt_on_crit", false))):
		var bd: int = maxi(1, int(round(float(dmg) * float(eff.get("mei_bolt_r", 0.6)) * Data.get_element_mult("heaven", e["element"]))))
		var tgts: Array = [e]
		if eff.get("mei_bolt_chain", false):
			tgts = enemies.filter(func(x): return x["hp"] > 0)
		for t in tgts:
			t["hp"] = maxi(0, t["hp"] - bd)
			msgs.append("天の いなずま！ %s に %d！" % [t["name"], bd])
	var sch: float = float(eff.get("mei_splash", 0.0))
	if sch > 0.0 and randf() < sch:
		var others: Array = enemies.filter(func(x): return x != e and x["hp"] > 0)
		if not eff.get("mei_splash_all", false) and others.size() > 1:
			others = [others[randi() % others.size()]]
		for t in others:
			var sd: int = maxi(1, int(round(float(dmg) * float(eff.get("mei_splash_r", 0.35)))))
			t["hp"] = maxi(0, t["hp"] - sd)
			msgs.append("波が %s に とどいた！ %d！" % [t["name"], sd])
	var dr: float = float(eff.get("mei_drain", 0.0))
	if dr > 0.0 and a["hp"] > 0:
		var hl: int = maxi(1, int(round(float(dmg) * dr)))
		a["hp"] = mini(a["max_hp"], a["hp"] + hl)
		msgs.append("%s は いのちを %d すった。" % [a["name"], hl])
	var gch: float = float(eff.get("mei_gold", 0.0))
	if gch > 0.0 and randf() < gch:
		var amt: int = maxi(1, int(round(float(randi_range(3, 8) + int(e.get("lv", 1))) * float(eff.get("mei_gold_mult", 1.0)))))
		Game.birobiro += amt
		msgs.append("さいふが ひらいた。びろびろを %dまい ぬすんだ！" % amt)
	var sl: float = float(eff.get("mei_slip", 0.0))
	if sl > 0.0 and e["hp"] > 0 and not e["tags"].has("final") and randf() < sl:
		e["mei_slip"] = int(eff.get("mei_slip_n", 1))
		e["mei_slip_msg"] = str(eff.get("mei_slip_msg", "すべって ころんでいる"))
		msgs.append("%s は %s！" % [e["name"], "こごえた" if eff.has("mei_slip_msg") else "ばななで すべった"])
		if eff.get("mei_slip_gold", false):
			var g2: int = randi_range(5, 12) + int(e.get("lv", 1))
			Game.birobiro += g2
			msgs.append("すべった 敵の ポケットから びろびろが %dまい おちた。" % g2)
		if eff.get("mei_slip_poison", false):
			_inflict_status(e, "poison")


func _calc_and_apply_damage(a: Dictionary, e: Dictionary, sk: Dictionary, is_uta: bool, consumed_rage: int) -> Dictionary:
	var extra: Dictionary = sk.get("extra", {})
	var eff: Dictionary = a["eff"]
	# Hit check (uta is always sure-hit; eq_byoutekizettai is always sure-hit)
	if not is_uta and not eff.get("always_hit", false):
		var ev_cap: int = int(Data.battle_constants.get("evade_cap", 30))
		var evade: float = minf(float(ev_cap), float(_eff_stat(e, "spd")) / 10.0)
		var hit_chance: float = float(sk.get("hit", 95)) - evade
		if randf() * 100.0 > hit_chance:
			return {"missed": true, "dmg": 0, "crit": false}

	# Crit check
	var crit = false
	if not eff.get("no_crit", false):
		var crit_cap: int = int(Data.battle_constants.get("crit_cap", 75))
		var cr: float = float(sk.get("crit", 5)) + float(_eff_stat(a, "luk")) / 4.0
		if _is_woven():
			cr += float(Data.battle_constants.get("weave_bonus", {}).get("crit_add", 15))
		if a["gaze_crit_bonus"] and not is_uta:
			cr += 20.0
		cr += float(eff.get("crit_add", 0))
		if Game.map_id == "m90_babel":
			cr += load("res://scripts/events/babel_events.gd").mod("crit_add")
		if a["id"] == "beni":
			cr += float(int(floor(float(Game.rage) / 10.0)))
			if a["tendo_turns"] > 0:
				cr += float(Data.battle_constants.get("rage", {}).get("tendo_crit_add", 25))
		elif a["id"] == "rou":
			cr += float(int(floor(float(Game.rou_rage) / 10.0)))
		var _lb_c: Dictionary = GachaSystem.char_lb_bonus(str(a["id"]))
		cr += float(_lb_c.get("crit_add", 0))
		cr = clampf(cr, 0.0, float(crit_cap))
		crit = (randf() * 100.0) < cr

	var power: float = float(sk.get("power", 100))
	if extra.has("power_per_rage"):
		power += float(consumed_rage) * float(extra["power_per_rage"])
	var el: String = str(sk.get("element", "none"))
	var e_mult: float = Data.get_element_mult(el, e["element"])
	if extra.get("pierce_absorb", false):
		e_mult = maxf(1.0, e_mult)
	var r_val: float = 1.0 if eff.get("no_variance", false) else randf_range(float(Data.battle_constants.get("rand_min", 0.9)), float(Data.battle_constants.get("rand_max", 1.1)))
	var c_mult: float = float(Data.battle_constants.get("crit_mult", 1.75)) if crit else 1.0
	if crit:
		c_mult += float(eff.get("mei_blade", 0.0))  # 刻印れんがの 銘「刃」
	var def_ign: float = float(Data.battle_constants.get("crit_def_ignore", 0.5)) if crit else 1.0
	var w_mult: float = float(Data.battle_constants.get("weave_bonus", {}).get("song_power_mult", 1.1)) if (is_uta and _is_woven()) else 1.0

	# Multipliers B
	var cdata: Dictionary = Data.characters.get(a["id"], {})
	var b_mult = 1.0
	if is_uta:
		if extra.has("blues_atk_mult"):
			b_mult *= float(extra["blues_atk_mult"])
		else:
			b_mult *= float(cdata.get("uta_mult", 1.0))
		b_mult *= (1.0 + float(eff.get("uta_mult_add", 0.0)) + float(eff.get("uta_power", 0.0)))
		if a["id"] == "kami" and a["kami_form"] == "human":
			b_mult *= 1.3
	else:
		b_mult *= float(cdata.get("kanjou_mult", 1.0))

	# Element boost from concepts
	var eboost: Dictionary = eff.get("element_boost", {})
	if eboost.has(el):
		b_mult *= (1.0 + float(eboost[el]))

	# Rage ATK multiplier & Prole low-HP trait
	if a["id"] == "beni":
		b_mult *= (1.0 + float(Game.rage) * float(Data.battle_constants.get("rage", {}).get("atk_bonus_per_point", 0.005)))
		if a["tendo_turns"] > 0:
			b_mult *= float(Data.battle_constants.get("rage", {}).get("tendo_atk_mult", 1.5))
	elif a["id"] == "rou":
		b_mult *= (1.0 + float(Game.rou_rage) * float(Data.battle_constants.get("rou_rage", {}).get("atk_bonus_per_point", 0.006)))
		if a["hp"] * 2 <= a["max_hp"]:
			b_mult *= 1.25

	# 『どらまつるぎー』衣装の凸＆運命共鳴 与ダメ補正
	var _lb_a: Dictionary = GachaSystem.char_lb_bonus(str(a["id"]))
	b_mult *= float(_lb_a.get("atk_mult", 1.0))

	# Conditional skill extras
	if extra.has("solo_mult"):
		var alive_cnt = 0
		for al in allies:
			if al["hp"] > 0: alive_cnt += 1
		if alive_cnt == 1:
			b_mult *= float(extra["solo_mult"])
	if extra.has("vs_buffed_mult") and not e["buffs"].is_empty():
		b_mult *= float(extra["vs_buffed_mult"])
	if extra.has("vs_higher_lv_mult") and e["lv"] > int(a["member_ref"]["lv"]):
		b_mult *= float(extra["vs_higher_lv_mult"])
	if extra.has("vs_tag_doubt_mult") and e["tags"].has("doubt"):
		b_mult *= float(extra["vs_tag_doubt_mult"])
	if extra.has("vs_tag_soul_mult") and e["tags"].has("soul"):
		b_mult *= float(extra["vs_tag_soul_mult"])
	if extra.has("power_up_if_hp_below") and float(a["hp"]) / float(a["max_hp"]) <= float(extra["power_up_if_hp_below"]):
		b_mult *= float(extra.get("mult", 1.5))
	if extra.has("stack_per_use"):
		b_mult *= (1.0 + float(a["nenbutsu_stacks"]) * float(extra["stack_per_use"]))

	# Questioner (b_utagau) halves everything except Namekuji's u_koorogi!
	if e["id"] == "b_utagau" and sk["id"] != "u_koorogi":
		b_mult *= 0.5

	# 刻印れんがの 銘：涙（いのち半分以下）・牙（とどめ）・こごえ／状態の 敵への ついげき
	if float(eff.get("mei_low_hp", 0.0)) > 0.0 and a["hp"] * 2 <= a["max_hp"]:
		b_mult *= 1.0 + float(eff["mei_low_hp"])
	if float(eff.get("mei_exec", 0.0)) > 0.0 and e["hp"] * 10 <= e["max_hp"] * 3:
		b_mult *= 1.0 + float(eff["mei_exec"])
	if float(eff.get("mei_vs_slip", 0.0)) > 0.0 and int(e.get("mei_slip", 0)) > 0:
		b_mult *= 1.0 + float(eff["mei_vs_slip"])
	var vss = eff.get("mei_vs_status", {})
	if vss is Dictionary:
		for sid in vss:
			if _has_status(e, str(sid)):
				b_mult *= 1.0 + float(vss[sid])

	# バベルの塔：階の 方言と ひろった ことば
	if Game.map_id == "m90_babel":
		var BB = load("res://scripts/events/babel_events.gd")
		b_mult *= BB.mod("uta" if is_uta else "kanjou")
		if e["tags"].has("boss"):
			b_mult *= BB.mod("boss_dmg")

	var h_mult: float = 1.0
	if round_harmony_chain == 2:
		h_mult = 1.15
	elif round_harmony_chain == 3:
		h_mult = 1.30
	elif round_harmony_chain >= 4:
		h_mult = 1.50

	var raw_d: float
	if is_uta:
		var use_atk = str(sk.get("stat", "")) == "atk"
		var atk_stat = float(_eff_stat(a, "atk" if use_atk else "spr"))
		var def_stat = float(_eff_stat(e, "spr")) * 0.5 * def_ign
		raw_d = (atk_stat * (power / 100.0) * 2.0 - def_stat) * e_mult * r_val * c_mult * w_mult * b_mult * h_mult
	else:
		var atk_stat = float(_eff_stat(a, "atk"))
		var def_stat = float(_eff_stat(e, "def")) * def_ign
		raw_d = (atk_stat * (power / 100.0) * 2.0 - def_stat) * e_mult * r_val * c_mult * b_mult * h_mult

	var dmg = maxi(1, int(round(raw_d)))
	e["hp"] = maxi(0, e["hp"] - dmg)
	_wake_on_damage(e)
	return {"missed": false, "dmg": dmg, "crit": crit, "weak": (e_mult > 1.05)}


func _perform_item(a: Dictionary, key: String, target_idx: int) -> void:
	var p = Game.parse_item_key(key)
	var it: Dictionary = Data.items.get(p["id"], {})
	if it.is_empty():
		return
	var eff_name: String = str(it.get("effect", ""))
	var is_veg: bool = it.get("category", "") == "vegetable"
	if is_veg:
		Game.ate_any_vegetable = true

	# Check eq_yoku2 ("欲": x1.5 effect, consumes +1 extra if available) & eq_xihongshi (tomato x1.5)
	var item_mult = 1.0
	var consume_cnt = 1
	if not it.get("not_consumed", false):
		var extra_cost = int(a["eff"].get("item_extra_cost", 0))
		if extra_cost > 0 and int(Game.items.get(key, 0)) >= 1 + extra_cost:
			consume_cnt = 1 + extra_cost
			item_mult *= float(a["eff"].get("item_mult_all", 1.5))
		var im: Dictionary = a["eff"].get("item_mult", {})
		if im.has(p["id"]):
			item_mult *= float(im[p["id"]])
		Game.remove_item(key, consume_cnt)
	elif p["id"] == "i_blueberry":
		blueberry_used = true

	# Record eaten quote in やおやの帳面
	var after_line: String = str(it.get("after_line", ""))
	Game.zukan_shop_eaten[key] = after_line

	var ta: Dictionary = allies[clampi(target_idx, 0, allies.size() - 1)]
	var val: Variant = Data.get_item_value(p["id"], p["size"])
	var msgs: Array = ["%s は %s を ついばんだ！" % [a["name"], Game.get_item_display_name(key)]]
	if p["id"] == "i_blueberry":
		msgs[0] = "%s は 見るブルーベリー を じっと みた！" % a["name"]

	match eff_name:
		"heal_hp":
			var h = maxi(1, int(round(float(val) * item_mult)))
			if ta["hp"] > 0:
				ta["hp"] = mini(ta["max_hp"], ta["hp"] + h)
				msgs.append("%s の いのちが %d もどった。" % [ta["name"], h])
			AudioManager.play_se("se_heal")
		"heal_hp_all":
			var h = maxi(1, int(round(float(val) * item_mult)))
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + h)
			msgs.append("むれ ぜんいんの いのちが %d もどった。" % h)
			AudioManager.play_se("se_heal")
		"heal_full_one":
			if ta["hp"] > 0:
				ta["hp"] = ta["max_hp"]
				ta["buffs"]["def"] = {"val": 0.2, "turns": 3}
				msgs.append("%s の いのちが ぜんぶ もどり、はねが あがった！" % ta["name"])
			AudioManager.play_se("se_heal")
		"heal_ratio_all":
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + int(round(float(al["max_hp"]) * float(val) * item_mult)))
					if str(it.get("cure", "")) == "all":
						_cure_statuses(al, "all")
					else:
						_cure_statuses(al, ["poison"])
			msgs.append("むれ ぜんいんの いのちが もどり、やまいが ぬけた！" if str(it.get("cure", "")) == "all" else "むれ ぜんいんの いのちが もどり、どくが ぬけた！")
			AudioManager.play_se("se_heal")
		"revive":
			if ta["hp"] <= 0:
				ta["hp"] = maxi(1, int(round(float(ta["max_hp"]) * clampf(float(val) * item_mult, 0.1, 1.0))))
				ta["statuses"].clear()
				msgs.append("%s が めを さました！" % ta["name"])
				_try_party_quote("ねむりから おきた", ta["id"])
			AudioManager.play_se("se_heal")
		"revive_all_and_heal":
			for al in allies:
				if al["hp"] <= 0:
					al["hp"] = maxi(1, int(round(float(al["max_hp"]) * 0.5)))
					al["statuses"].clear()
				else:
					al["hp"] = mini(al["max_hp"], al["hp"] + int(round(float(al["max_hp"]) * 0.3)))
			msgs.append("ねむった 仲間が めを さまし、むれの いのちが もどった！")
			AudioManager.play_se("se_heal")
		"buff_atk":
			var b_turns = 2 if p["size"] == "small" else (4 if p["size"] == "large" else 3)
			var b_val = float(val) * item_mult
			ta["buffs"]["atk"] = {"val": b_val, "turns": b_turns}
			msgs.append("%s の くちばしが +%d%% あがった！（%dターン）" % [ta["name"], int(round(b_val * 100.0)), b_turns])
		"buff_uta":
			var u_turns = 2 if p["size"] == "small" else (4 if p["size"] == "large" else 3)
			var u_val = float(val) * item_mult
			ta["buffs"]["spr"] = {"val": u_val, "turns": u_turns}
			msgs.append("%s の こころが +%d%% あがった！（%dターン）" % [ta["name"], int(round(u_val * 100.0)), u_turns])
		"buff_one":
			ta["buffs"]["atk"] = {"val": float(it.get("atk_up", 0.3)) * item_mult, "turns": 4}
			ta["buffs"]["spr"] = {"val": float(it.get("spr_up", 0.3)) * item_mult, "turns": 4}
			ta["buffs"]["spd"] = {"val": -float(it.get("spd_down", 0.2)), "turns": 4}
			msgs.append("%s の くちばしと こころが あがった！" % ta["name"])
		"double_action_next_turn":
			ta["double_action_next"] = true
			msgs.append("%s は つぎの ひとまばたきに 2かい うごける！" % ta["name"])
		"gaze_all_enemies":
			for e in enemies:
				if e["hp"] > 0:
					e["scanned"] = true
					Game.zukan_enemies_scanned[e["id"]] = true
			for al in allies:
				al["gaze_crit_bonus"] = true
			msgs.append("てき ぜんいんの じゃくてんと いのちが みえた！")
		"cure":
			if p["size"] == "large":
				for al in allies:
					_cure_statuses(al, "all")
				msgs.append("むれ ぜんいんの やまいが なおった！")
			elif p["size"] == "medium":
				_cure_statuses(ta, "all")
				msgs.append("%s の やまいが ぜんぶ なおった！" % ta["name"])
			else:
				if ta["statuses"].size() > 0:
					ta["statuses"].pop_front()
				msgs.append("%s の やまいが 1つ なおった！" % ta["name"])
		"cure_party":
			for al in allies:
				_cure_statuses(al, it.get("cure", ["fear", "confuse", "doubt"]))
				al["status_immune_turns"] = int(it.get("immune_turns", 2))
				al["status_immune_list"] = it.get("cure", [])
			Game.rage = maxi(0, Game.rage + int(it.get("beni_rage", -20)))
			msgs.append("けむりが むれの やまいを はらい、いかりを すこし しずめた。")
		"rage_down":
			var rd = int(round(float(val) * item_mult))
			Game.rage = maxi(0, Game.rage - rd)
			allies[0]["tendo_turns"] = 0
			msgs.append("%s の いかりが %d しずまった。" % [Game.hero_name, rd])
		"thread_joy":
			var tj = int(round(float(val) * item_mult))
			_add_threads(tj, 0)
			msgs.append("よろこびの糸が +%d本 ふえた！" % tj)
		"thread_woe":
			var tw = int(round(float(val) * item_mult))
			_add_threads(0, tw)
			msgs.append("かなしみの糸が +%d本 ふえた！" % tw)
		"concept_senbou":
			var hs = int(round(float(val) * item_mult))
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + hs)
					al["buffs"]["atk"] = {"val": 0.30, "turns": 3}
			_add_threads(2, 0)
			msgs.append("むれ ぜんいんの いのちが %d もどり、くちばし+30%・よろこびの糸+2！" % hs)
			AudioManager.play_se("se_heal")
		"concept_gimon":
			var hg = int(round(float(val) * item_mult))
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + hg)
			for e in enemies:
				if e["hp"] > 0:
					e["buffs"].clear()
			_add_threads(0, 2)
			msgs.append("むれ ぜんいんの いのちが %d もどり、敵の強化を解除・かなしみの糸+2！" % hg)
			AudioManager.play_se("se_heal")
		"concept_yoku":
			var hy = int(round(float(val) * item_mult))
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + hy)
			Game.birobiro += 150
			_add_threads(2, 0)
			msgs.append("むれ ぜんいんの いのちが %d もどり、びろびろ150まい・よろこびの糸+2！" % hy)
			AudioManager.play_se("se_heal")
		"concept_tenbin":
			var ht = int(round(float(val) * item_mult))
			for al in allies:
				if al["hp"] > 0:
					al["hp"] = mini(al["max_hp"], al["hp"] + ht)
			_add_threads(3, 3)
			msgs.append("むれ ぜんいんの いのちが %d もどり、よろこび・かなしみの糸+3！" % ht)
			AudioManager.play_se("se_heal")

	if after_line != "":
		msgs.append("「%s」" % after_line)
	await _show_log("\n".join(msgs))


func _choose_enemy_skill(e: Dictionary) -> String:
	var sks: Array = e["data"].get("skills", ["体当たり"])
	if e["id"] == "b_utagau" and song_streak_count >= 2 and utagau_cough_cooldown <= 0:
		for s in sks:
			if str(s).contains("ひどいせきばらい"):
				utagau_cough_cooldown = 3
				return str(s)
	if e["id"] == "b_shusendo" and e["charge_turns"] > 0:
		return "ためこみ解放(全体・大)"
	return str(sks[randi() % sks.size()])


func _perform_enemy_action(e: Dictionary) -> bool:
	# バベルの塔「にげる 黄金れんが」：3ターン目に にげる
	if e["id"] == "e_babel_ougon" and round_num >= 3:
		e["hp"] = 0
		Game.set_flag("babel_goblin_fled", true)
		await _show_log("%s は れんがの すきまへ にげだした！" % e["name"])
		return false
	# 刻印れんがの 銘「ばなな」：すべって 行動を とばす
	if int(e.get("mei_slip", 0)) > 0:
		e["mei_slip"] = int(e["mei_slip"]) - 1
		await _show_log("%s は %s！" % [e["name"], str(e.get("mei_slip_msg", "すべって ころんでいる"))])
		return false
	# テムズ川：結婚の霊柩車は こうげき しない／わたるべからず は いのちが へらない
	if e["id"] == "e_reikyusha":
		await _show_log("%s は しずかに はしりつづけている。" % e["name"])
		return false
	if e["id"] == "e_wataru":
		e["hp"] = e["max_hp"]
	if str(e["id"]).begins_with("e_mk_") or str(e["id"]).begins_with("b_mk_"):
		await _mk_enemy_turn(e)
		return false
	var sk_str: String = e["next_skill"] if e["next_skill"] != "" else _choose_enemy_skill(e)
	var rules = Data.enemy_skill_rules
	var coughed = false

	# Special non-damage or scripted enemy moves
	if sk_str.contains("ひどいせきばらい"):
		coughed = true
		await _apply_enemy_damage(e, allies, 45.0, sk_str, "ひどいせきばらい で うたが うちけされた！")
		return coughed
	if sk_str.contains("答えを待つ"):
		e["counter_turns"] = 2
		await _show_log("%s は こたえを まって いる……（うごくと はんげき）" % e["name"])
		return false
	if sk_str.contains("ためこむ"):
		e["charge_turns"] = 2
		e["buffs"]["def"] = {"val": 0.5, "turns": 2}
		await _show_log("%s は きんかを ためこんで いる！" % e["name"])
		return false
	if sk_str.contains("ためこみ解放"):
		e["charge_turns"] -= 1
		if e["charge_turns"] > 0:
			await _show_log("%s は まだ ためこんで いる……" % e["name"])
			return false
		await _apply_enemy_damage(e, allies, float(rules.get("big_skill_power", 150)), "ためこみ解放")
		return false
	if sk_str.contains("朝日の見栄"):
		e["buffs"]["atk"] = {"val": 0.5, "turns": 2}
		await _show_log("%s の 朝日の見栄！ くちばしが あがった！" % e["name"])
		return false
	if sk_str.contains("かぞえる"):
		if joy_threads >= woe_threads and joy_threads > 0:
			joy_threads -= 1
		elif woe_threads > 0:
			woe_threads -= 1
		await _show_log("%s は 味方の 糸を 1本 うばった！" % e["name"])
		return false
	if sk_str.contains("仲間を呼ぶ") or sk_str.contains("ひしめきばとを呼ぶ") or sk_str.contains("敵を一体つくる"):
		if enemies.size() < 4:
			var spawn_id = "e_hishimeki" if not sk_str.contains("敵を一体") else ["e_hanakogane", "e_wanpaku", "e_koumori"][randi() % 3]
			var weak = (e["id"] == "b_yaldabaoth" and Game.is_zukan_enemies_complete())
			_spawn_enemy(spawn_id, weak)
			_rebuild_battle_visuals()
			await _show_log("%s は %s を つくりだした！%s" % [e["name"], Data.enemies[spawn_id]["name"], "（ずかんの ちからで よわっている！）" if weak else ""])
			return false

	# Determine AoE vs single & power
	var is_all = sk_str.contains("全体")
	var power = float(rules.get("single_skill_power", 120))
	if sk_str.contains("全体・大"):
		power = float(rules.get("big_skill_power", 150))
	elif is_all:
		power = float(rules.get("all_skill_power", 80))
	elif sk_str.contains("体当たり"):
		power = float(rules.get("normal_attack_power", 100))
	elif sk_str.contains("どく") or sk_str.contains("うたがい") or sk_str.contains("おびえ") or sk_str.contains("かご"):
		power = float(rules.get("status_skill_power", 60))

	var targets: Array = []
	if is_all:
		for al in allies:
			if al["hp"] > 0:
				targets.append(al)
	else:
		var chosen = _pick_enemy_ally_target()
		if not chosen.is_empty():
			targets.append(chosen)

	await _apply_enemy_damage(e, targets, power, sk_str)

	if sk_str.contains("自爆"):
		e["hp"] = 0
		await _show_log("%s は もえつきて きえた！" % e["name"])
	return false


func _apply_enemy_damage(e: Dictionary, targets: Array, power: float, sk_str: String, extra_note: String = "") -> void:
	var sk_name = sk_str.split("(")[0].split("（")[0]
	var dmg_mult: float = float(Data.battle_constants.get("enemy_damage_mult", 0.8))
	var msgs: Array = ["%s の %s！" % [e["name"], sk_name]]
	for al in targets:
		if al["hp"] <= 0:
			continue
		var def_v = float(_eff_stat(al, "def"))
		if al["id"] == "rou":
			def_v *= (1.0 + float(Game.rou_rage) * float(Data.battle_constants.get("rou_rage", {}).get("def_bonus_per_point", 0.002)))
		var raw_d = (float(_eff_stat(e, "atk")) * (power / 100.0) * 2.0 - def_v) * randf_range(0.9, 1.1) * dmg_mult
		if special_mode == "ult_1":
			raw_d *= (1.0 + float(maxi(0, round_num - 1)) * 0.02)
		elif special_mode == "ult_2":
			raw_d *= (1.0 + float(maxi(0, round_num - 1)) * 0.03)
		elif special_mode == "ult_3":
			raw_d *= (1.0 + float(maxi(0, round_num - 1)) * 0.04)
		if al["guarding"]:
			raw_d *= float(Data.battle_constants.get("guard_damage_mult", 0.5))
		if Game.map_id == "m90_babel":
			raw_d *= load("res://scripts/events/babel_events.gd").mod("taken")
		# 『どらまつるぎー』衣装の凸＆運命共鳴 被ダメ軽減
		var _lb_d: Dictionary = GachaSystem.char_lb_bonus(str(al["id"]))
		raw_d *= float(_lb_d.get("taken_mult", 1.0))
		# 刻印れんがの 銘：砂時計・嘘の鏡
		if round_num <= int(al["eff"].get("mei_hourglass", 0)):
			raw_d *= 0.5
		raw_d *= float(al["eff"].get("mei_taken", 1.0))
		if int(al.get("mei_guard_turns", 0)) > 0:
			raw_d /= 1.5
		var dmg = maxi(1, int(round(raw_d)))
		var prev_hp: int = al["hp"]
		al["hp"] = maxi(0, al["hp"] - dmg)
		# Endure once (eq_namida)
		if al["hp"] == 0 and prev_hp > 0 and al["eff"].get("endure_once", false) and not al["endured"]:
			al["endured"] = true
			al["hp"] = 1
			msgs.append("%s は なみだの ちからで いのち1で たえた！" % al["name"])
			if al["eff"].get("mei_full_on_endure", false):
				al["hp"] = al["max_hp"]
				msgs.append("夜の 卵が われて、%s の いのちが 全回復した！" % al["name"])
			if al["eff"].get("mei_endure_guard", false):
				al["mei_guard_turns"] = 3
				msgs.append("砂の 殻が %s を つつんだ！（3ターン まもり+50%%）" % al["name"])
		else:
			msgs.append("%s に %d の いたで！" % [al["name"], dmg])
		var refl: float = float(al["eff"].get("mei_reflect", 0.0))
		if refl > 0.0 and e["hp"] > 0:
			var rd: int = maxi(1, int(round(float(dmg) * refl)))
			e["hp"] = maxi(0, e["hp"] - rd)
			msgs.append("鏡が はねかえした！ %s に %d！" % [e["name"], rd])
		AudioManager.play_se("se_hit")
		var al_idx = allies.find(al)
		if al_idx >= 0 and al_idx < ally_cards.size():
			var c_panel: Control = ally_cards[al_idx]["panel"]
			var p_pos = c_panel.global_position + Vector2(c_panel.size.x * 0.45, -6)
			_spawn_battle_popup("-%d" % dmg, p_pos, Color(1.0, 0.36, 0.38))
		_wake_on_damage(al)

		# Rage gain on hit / ally down
		if al["id"] == "beni":
			_modify_rage(al, int(Data.battle_constants.get("rage", {}).get("on_beni_hit", 5)))
		elif al["id"] == "rou":
			_modify_rage(al, int(Data.battle_constants.get("rou_rage", {}).get("on_hit", 5)))
		if sk_str.contains("ベニのいかり+30"):
			_modify_rage(allies[0], 30)
		elif sk_str.contains("ベニのいかり+10"):
			_modify_rage(allies[0], 10)

		if al["hp"] == 0:
			msgs.append("%s は ねむった。" % al["name"])
			_try_party_quote("じぶんが ねむる", al["id"])
			_try_party_quote("仲間が ねむった")
			_modify_rage(allies[0], int(Data.battle_constants.get("rage", {}).get("on_ally_down", 25)))
			for other in allies:
				if other["id"] == "rou" and other["hp"] > 0:
					_modify_rage(other, int(Data.battle_constants.get("rou_rage", {}).get("on_ally_down", 25)))
			continue

		# Status infliction from skill string
		var inf_list = [
			["もうどく", "poison", 0.65, true],
			["どく", "poison", 0.45, false],
			["うたがい", "doubt", 0.50, false],
			["おびえ", "fear", 0.35, false],
			["かご", "cage", 0.55, false],
		]
		for row in inf_list:
			if sk_str.contains(row[0]):
				var base_ch: float = float(row[2])
				if al["eff"].get("status_always_hit_self", false):
					base_ch = 1.0
				elif al["eff"].get("status_weak", {}).has(row[1]):
					base_ch *= float(al["eff"]["status_weak"][row[1]])
				if randf() < base_ch and _inflict_status(al, row[1], row[3]):
					msgs.append("%s は %s に なった！" % [al["name"], row[0]])
				break
	if extra_note != "":
		msgs.append(extra_note)
	await _show_log("\n".join(msgs))


func _process_round_end() -> void:
	phase = Phase.ROUND_END
	if utagau_cough_cooldown > 0:
		utagau_cough_cooldown -= 1
	var notes: Array = []

	# S18 Lark Feather blessing vs Yaldabaoth
	if Game.get_flag("sub_hibari_done") and enemies.any(func(e): return e["id"] == "b_yaldabaoth"):
		for al in allies:
			if al["hp"] > 0:
				al["hp"] = mini(al["max_hp"], al["hp"] + maxi(1, int(round(float(al["max_hp"]) * 0.05))))
		notes.append("ひばりの うたごえが むれの いのちを いやす。")

	# 『どらまつるぎー』3凸以上・完凸の 毎ターン自動回復
	for al in allies:
		if al["hp"] <= 0 or al["hp"] >= al["max_hp"]:
			continue
		var _lb_r: Dictionary = GachaSystem.char_lb_bonus(str(al["id"]))
		var rpct: int = int(_lb_r.get("regen_pct", 0))
		if rpct > 0:
			var hgain: int = maxi(1, int(round(float(al["max_hp"]) * float(rpct) / 100.0)))
			al["hp"] = mini(al["max_hp"], al["hp"] + hgain)
			notes.append("✦ %s の 衣装の加護（%d凸）が いのちを %d いやした！" % [al["name"], int(_lb_r.get("lv", 0)), hgain])

	var team_reg: float = 0.0
	for al0 in allies:
		if al0["hp"] > 0:
			team_reg += float(al0["eff"].get("mei_team_regen", 0.0))
	for al in allies:
		if al["hp"] <= 0:
			continue
		if int(al.get("mei_guard_turns", 0)) > 0:
			al["mei_guard_turns"] = int(al["mei_guard_turns"]) - 1
		# Concept / song regen
		var reg = float(al["eff"].get("regen_ratio", 0.0)) + (float(al["regen_ratio"]) if al["regen_turns"] > 0 else 0.0) + team_reg
		if reg > 0.0:
			al["hp"] = mini(al["max_hp"], al["hp"] + maxi(1, int(round(float(al["max_hp"]) * reg))))
		if al["regen_turns"] > 0: al["regen_turns"] -= 1
		if al["taunt_turns"] > 0: al["taunt_turns"] -= 1
		if al["status_immune_turns"] > 0: al["status_immune_turns"] -= 1
		if al["fatigue_turns"] > 0: al["fatigue_turns"] -= 1

		# Poison tick
		for s in al["statuses"]:
			if s["id"] == "poison":
				var pct = 0.12 if s.get("severe", false) else 0.06
				var pd = maxi(1, int(round(float(al["max_hp"]) * pct)))
				al["hp"] = maxi(1, al["hp"] - pd)
				notes.append("%s は どくで %d の いたで！" % [al["name"], pd])

		# Decrement status turns & buffs
		_tick_statuses_and_buffs(al)

		# Tendo countdown
		if al["id"] == "beni" and al["tendo_turns"] > 0:
			al["tendo_turns"] -= 1
			if al["tendo_turns"] <= 0:
				Game.rage = 0
				_add_threads(0, 3)
				al["fatigue_turns"] = 2
				notes.append("%s の 天怒が とけ、かなしみの糸が 3本 ふえた。" % al["name"])

		# Kami form swap every round
		if al["id"] == "kami":
			al["kami_form"] = "human" if al["kami_form"] == "light" else "light"
			notes.append("神の すがたが %s に かわった。" % ("ひかり" if al["kami_form"] == "light" else "ひと"))

	for e in enemies:
		if e["hp"] <= 0:
			continue
		if e["counter_turns"] > 0: e["counter_turns"] -= 1
		for s in e["statuses"]:
			if s["id"] == "poison":
				var pd = maxi(1, int(round(float(e["max_hp"]) * 0.06)))
				e["hp"] = maxi(0, e["hp"] - pd)
				notes.append("%s は どくで %d の いたで！" % [e["name"], pd])
		_tick_statuses_and_buffs(e)

	if notes.size() > 0:
		await _show_log("\n".join(notes))


func _tick_statuses_and_buffs(unit: Dictionary) -> void:
	for i in range(unit["statuses"].size() - 1, -1, -1):
		var s: Dictionary = unit["statuses"][i]
		if int(s["turns"]) > 0:
			s["turns"] = int(s["turns"]) - 1
			if int(s["turns"]) <= 0:
				unit["statuses"].remove_at(i)
	for bk in unit["buffs"].keys().duplicate():
		unit["buffs"][bk]["turns"] = int(unit["buffs"][bk]["turns"]) - 1
		if int(unit["buffs"][bk]["turns"]) <= 0:
			unit["buffs"].erase(bk)


func _modify_rage(a: Dictionary, delta: int) -> void:
	var mult = float(a["eff"].get("rage_rate_mult", 1.0)) if delta > 0 else 1.0
	var adj = int(round(float(delta) * mult))
	if a["id"] == "beni":
		var prev = Game.rage
		Game.rage = clampi(Game.rage + adj, 0, 100)
		if Game.rage >= 100 and prev < 100 and a["tendo_turns"] <= 0:
			_trigger_tendo_state(a)
	elif a["id"] == "rou":
		var prev = Game.rou_rage
		Game.rou_rage = clampi(Game.rou_rage + adj, 0, 100)
		if Game.rou_rage >= 100 and prev < 100:
			_try_party_quote("プロレの いかりが 100")


func _trigger_tendo_state(a: Dictionary) -> void:
	a["tendo_turns"] = int(Data.battle_constants.get("rage", {}).get("tendo_turns", 3))
	Game.set_flag("ever_tendo", true)
	AudioManager.play_se("se_rage_max")
	AudioManager.play_se("se_robin_cry")
	_try_party_quote("ベニの いかりが 100")


func _add_threads(dj: int, dw: int) -> void:
	var tmax: int = int(Data.battle_constants.get("thread_max", 9))
	joy_threads = clampi(joy_threads + dj, 0, tmax)
	woe_threads = clampi(woe_threads + dw, 0, tmax)
	if dj > 0 or dw > 0:
		AudioManager.play_se("se_thread")


func _eff_stat(unit: Dictionary, stat_name: String) -> int:
	var base: float = float(unit.get(stat_name, 10))
	if unit["buffs"].has(stat_name):
		base *= (1.0 + float(unit["buffs"][stat_name]["val"]))
	if stat_name == "spd" and int(unit.get("fatigue_turns", 0)) > 0:
		base *= 0.5
	return maxi(1, int(round(base)))


func _has_status(unit: Dictionary, sid: String) -> bool:
	for s in unit["statuses"]:
		if s["id"] == sid:
			return true
	return false


func _inflict_status(unit: Dictionary, sid: String, severe: bool = false) -> bool:
	if unit.has("id") and unit["id"] == "koorogi" and sid == "doubt":
		return false
	if unit.has("eff") and unit["eff"].get("resist", []).has(sid):
		return false
	if int(unit.get("status_immune_turns", 0)) > 0 and unit.get("status_immune_list", []).has(sid):
		return false
	var turns = int(Data.statuses.get(sid, {}).get("turns", 3))
	if turns > 0 and unit.has("eff"):
		turns = maxi(1, turns + int(unit["eff"].get("status_turns_add", 0)))
	for s in unit["statuses"]:
		if s["id"] == sid:
			s["turns"] = turns
			if severe: s["severe"] = true
			return true
	unit["statuses"].append({"id": sid, "turns": turns, "severe": severe})
	return true


func _cure_statuses(unit: Dictionary, cure_spec: Variant) -> void:
	if cure_spec is String and cure_spec == "all":
		unit["statuses"].clear()
		return
	var arr: Array = cure_spec if cure_spec is Array else [str(cure_spec)]
	for i in range(unit["statuses"].size() - 1, -1, -1):
		if arr.has(unit["statuses"][i]["id"]):
			unit["statuses"].remove_at(i)


func _wake_on_damage(unit: Dictionary) -> void:
	for i in range(unit["statuses"].size() - 1, -1, -1):
		var sid: String = str(unit["statuses"][i]["id"])
		if sid == "sleep":
			unit["statuses"].remove_at(i)
		elif (sid == "cage" or sid == "confuse") and randf() < 0.5:
			unit["statuses"].remove_at(i)


func _pick_enemy_ally_target() -> Dictionary:
	for al in allies:
		if al["hp"] > 0 and al["taunt_turns"] > 0:
			return al
	var alive: Array = []
	for al in allies:
		if al["hp"] > 0:
			alive.append(al)
	if alive.is_empty():
		return {}
	return alive[randi() % alive.size()]


func _first_living_enemy() -> int:
	for i in range(enemies.size()):
		if enemies[i]["hp"] > 0:
			return i
	return 0


func _random_living_enemy() -> int:
	var living: Array = []
	for i in range(enemies.size()):
		if enemies[i]["hp"] > 0:
			living.append(i)
	return living[randi() % living.size()] if living.size() > 0 else 0


func _check_battle_ended() -> bool:
	var any_enemy = false
	for e in enemies:
		if e["hp"] > 0:
			any_enemy = true
			break
	if not any_enemy:
		call_deferred("_handle_victory")
		return true
	var any_ally = false
	for a in allies:
		if a["hp"] > 0:
			any_ally = true
			break
	if not any_ally:
		call_deferred("_finish_battle", "defeat")
		return true
	return false


func _handle_victory() -> void:
	phase = Phase.END
	GachaSystem.record_progress("battles", 1)
	# Final boss (ヤルダバオト): NO victory screen, straight to ending! (Except during Torinosu / Ultimate trial)
	if special_mode != "trial_boss" and not special_mode.begins_with("ult_") and enemies.any(func(e): return e["tags"].has("final")):
		for fe in enemies:
			var fed: Dictionary = fe["data"]
			var fz_id: String = str(fed.get("zukan_id", fe["id"]))
			Game.zukan_enemies_defeated[fz_id] = true
		GachaSystem.add_orbs(5)
		_sync_back_to_game(true)
		_finish_battle("final_victory")
		return

	if Game.rage >= 100:
		Game.set_flag("won_at_rage_100", true)

	# Win Streak (すなチェイン) bonus: 2..10+ consecutive wins -> up to +30% EXP/birobiro & +15% rare drop rate
	Game.win_streak += 1
	if Game.win_streak > Game.best_win_streak:
		Game.best_win_streak = Game.win_streak
	var streak_steps: int = clampi(Game.win_streak - 1, 0, 10)
	var streak_mult: float = 1.0 + float(streak_steps) * 0.03
	var streak_rare_add: float = float(streak_steps) * 0.015

	_try_party_quote("勝ち")
	var total_exp = 0
	var total_biro = 0
	var dropped_names: Array = []
	for e in enemies:
		var ed: Dictionary = e["data"]
		var z_id: String = str(ed.get("zukan_id", e["id"]))
		Game.zukan_enemies_defeated[z_id] = true
		total_exp += int(round(float(ed.get("exp", 0)) * float(e.get("reward_mult", 1.0))))
		total_biro += int(round(float(ed.get("birobiro", 0)) * float(e.get("reward_mult", 1.0))))
		# S6 Knife handle drop from にくやのかげ
		if e["id"] == "e_nikuya" and Game.get_flag("s6_started") and not Game.get_flag("s6_has_handle"):
			Game.set_flag("s6_has_handle", true)
			dropped_names.append("ナイフの柄")
		# S15 Cloth drop from ぼろのはた
		if e["id"] == "e_borobata" and Game.get_flag("s15_started") and not Game.get_flag("sub_boro_done"):
			var cnt = int(Game.get_flag("s15_cloth_count", 0)) + 1
			Game.set_flag("s15_cloth_count", cnt)
			dropped_names.append("ぬの（%d/8）" % mini(8, cnt))
		# Standard drops
		var drop_id = ed.get("drop", null)
		if drop_id != null and str(drop_id) != "" and randf() < float(ed.get("drop_rate", 0.25)):
			var d_str: String = str(drop_id)
			if d_str.begins_with("eq_"):
				if Game.grant_equip(d_str):
					var eq_nm: String = str(Data.equipment.get(d_str, {}).get("name", d_str))
					dropped_names.append("概念『%s』" % eq_nm)
			else:
				var sz = _roll_veg_drop_size()
				Game.add_item(d_str, 1, sz)
				dropped_names.append(Game.get_item_display_name(Game.item_key(d_str, sz)))
		# Rare foreign & enemy-exclusive drops (boosted by Win Streak!)
		for fi in Data.items_list:
			var db = fi.get("dropped_by", null)
			if db is Dictionary:
				var matched_e: bool = (str(db.get("enemy", "")) == e["id"])
				if not matched_e and db.has("enemies") and db["enemies"] is Array:
					matched_e = db["enemies"].has(e["id"])
				if matched_e and randf() < (float(db.get("rate", 0.03)) + streak_rare_add):
					if Game.add_item(fi["id"], 1):
						if str(fi.get("category", "")) == "enemy_drop":
							dropped_names.append("★限定『%s』" % str(fi["name"]))
						else:
							dropped_names.append(str(fi["name"]))

	# 「かのうせい」ガチャ石ドロップ（ボス勝利は確定×3、通常戦は15%+連勝補正で×1）
	if is_boss_battle:
		GachaSystem.add_orbs(3)
		dropped_names.append("★かのうせい ×3")
	elif randf() < (0.15 + streak_rare_add):
		GachaSystem.add_orbs(1)
		dropped_names.append("★かのうせい ×1")

	# Hard mode bonus (+50% EXP & birobiro)
	if bool(Game.settings.get("hard_mode", false)):
		total_exp = int(round(float(total_exp) * 1.5))
		total_biro = int(round(float(total_biro) * 1.5))

	# Win Streak multiplier
	if streak_steps > 0:
		total_exp = int(round(float(total_exp) * streak_mult))
		total_biro = int(round(float(total_biro) * streak_mult))

	# Birobiro multipliers (eq_yoku x2, eq_mazushisa x0.5)
	var b_mult = 1.0
	for a in allies:
		b_mult *= float(a["eff"].get("birobiro_mult", 1.0)) * float(a["eff"].get("farthing_mult", 1.0))
	total_biro = int(round(float(total_biro) * b_mult))
	Game.birobiro += total_biro

	_sync_back_to_game(true)

	var win_lines: Array = ["いたみを %d おぼえた。%d びろびろを ひろった。" % [total_exp, total_biro]]
	if Game.win_streak >= 2:
		win_lines.append("★ %d連勝すなチェイン！（EXP・びろびろ +%d%% ／ レアドロップ率UP）" % [Game.win_streak, streak_steps * 3])
	if dropped_names.size() > 0:
		win_lines.append("おとしもの：%s" % "、".join(dropped_names))
	if Game.has_party_set_bonus("mittsu_no_yoku"):
		win_lines.append("ガラガラヘビの声：よく、よく、よく。")

	var lv_ups = Game.grant_exp(total_exp)
	for lu in lv_ups:
		AudioManager.play_se("se_levelup")
		var lu_mid: String = str(lu["member_id"])
		var lu_m: Dictionary = Game.get_party_member(lu_mid)
		if not lu_m.is_empty():
			var lu_st: Dictionary = StatsCompat.get_member_stats(lu_m)
			lu_m["hp"] = int(lu_st["max_hp"])
		var nm = Game.get_member_display_name(lu_mid)
		win_lines.append("%s の ゆうかんさが %d に なった！" % [nm, lu["new_lv"]])
		_try_party_quote("ゆうかんさ が上がった", lu_mid)
		for sk_nm in lu["learned"]:
			win_lines.append("%s は「%s」を おぼえた。" % [nm, sk_nm])

	# eq_xihongshi 10% post-battle stall quote
	for a in allies:
		if float(a["eff"].get("after_battle_stall_chance", 0.0)) > 0.0 and randf() < float(a["eff"]["after_battle_stall_chance"]):
			win_lines.append("……あまい？　しょっぱい？")
			break

	await _show_log("\n".join(win_lines))
	_finish_battle("victory")


func _roll_veg_drop_size() -> String:
	var r = randi_range(1, 100)
	if r <= 60: return "small"
	if r <= 90: return "medium"
	return "large"


func _sync_back_to_game(keep_half_rage: bool) -> void:
	for a in allies:
		var m: Dictionary = a["member_ref"]
		m["hp"] = clampi(int(a["hp"]), 0, int(a["max_hp"]))
		# Fear clears on battle end; poison & doubt persist!
		var persist: Array = []
		for s in a["statuses"]:
			if s["id"] in ["poison", "doubt"]:
				persist.append(s)
		m["statuses"] = persist
	if keep_half_rage:
		var ratio: float = float(Data.battle_constants.get("rage", {}).get("keep_after_battle_ratio", 0.5))
		Game.rage = int(floor(float(Game.rage) * ratio))
		Game.rou_rage = int(floor(float(Game.rou_rage) * ratio))
	Game.check_achievements()
	Game.state_changed.emit()


func _finish_battle(result_str: String) -> void:
	phase = Phase.END
	if result_str == "fled" or result_str == "defeat":
		Game.win_streak = 0
	if result_str == "fled" or result_str == "tendo_calmed":
		_sync_back_to_game(true)
	battle_finished.emit({"result": result_str})


func _try_party_quote(situation: String, forced_id: String = "") -> void:
	var tbl: Dictionary = Data.dialogue.get("battle_lines", {}).get(situation, {})
	if tbl.is_empty():
		return
	var candidates: Array = []
	for a in allies:
		var cid: String = str(a["id"])
		if cid == "beni" or a["hp"] <= 0:
			continue
		if forced_id != "" and cid != forced_id:
			continue
		if int(ally_quote_counts.get(cid, 0)) >= 2:
			continue
		var txt: String = str(tbl.get(cid, ""))
		if txt != "" and txt != last_battle_quote:
			candidates.append({"id": cid, "name": a["name"], "text": txt})
	if candidates.is_empty():
		return
	var pick: Dictionary = candidates[randi() % candidates.size()]
	ally_quote_counts[pick["id"]] = int(ally_quote_counts.get(pick["id"], 0)) + 1
	last_battle_quote = pick["text"]
	quote_label.text = "%s「%s」" % [pick["name"], pick["text"]]


func _flash_fx(path: String) -> void:
	var t = _load_tex(path)
	if t == null:
		return
	fx_overlay.texture = t
	fx_overlay.visible = true
	await get_tree().create_timer(0.15 if battle_speed >= 2 else 0.28).timeout
	if is_instance_valid(fx_overlay):
		fx_overlay.visible = false


func _show_log(txt: String) -> void:
	_refresh_status_ui()
	_refresh_auto_button()
	_refresh_speed_button()
	log_label.text = Game.format_text(txt)
	_waiting_ok = true
	# Brief auto-advance safety or press ok (snappier pacing during Auto-Battle / 2x speed)
	var t = 0.0
	var spd_div = 1.9 if battle_speed >= 2 else 1.0
	var max_wait = (0.78 if auto_battle else 1.8) / spd_div
	while _waiting_ok and t < max_wait:
		await get_tree().process_frame
		t += get_process_delta_time()
		spd_div = 1.9 if battle_speed >= 2 else 1.0
		max_wait = (0.78 if auto_battle else 1.8) / spd_div
	_waiting_ok = false

# =========================================================
# 幕間うぶすな の 敵（e_mk_* / b_mk_*）
# =========================================================
func _mk_alive_allies() -> Array:
	var out: Array = []
	for al in allies:
		if al["hp"] > 0:
			out.append(al)
	return out


func _mk_lowest_ally() -> Dictionary:
	var best: Dictionary = {}
	for al in allies:
		if al["hp"] > 0 and (best.is_empty() or float(al["hp"]) / float(al["max_hp"]) < float(best["hp"]) / float(best["max_hp"])):
			best = al
	return best


func _mk_status_roll(targets: Array, sid: String, chance: float, label: String) -> void:
	var msgs: Array = []
	for al in targets:
		if al["hp"] <= 0:
			continue
		var ch: float = chance
		if al["eff"].get("status_weak", {}).has(sid):
			ch *= float(al["eff"]["status_weak"][sid])
		if randf() < ch and _inflict_status(al, sid):
			msgs.append("%s は %s に なった！" % [al["name"], label])
	if msgs.size() > 0:
		await _show_log("\n".join(msgs))


func _mk_hit(e: Dictionary, targets: Array, power: float, sk_name: String) -> void:
	var tg: Array = []
	for t in targets:
		if not t.is_empty() and t["hp"] > 0:
			tg.append(t)
	if tg.is_empty():
		return
	await _apply_enemy_damage(e, tg, power, sk_name)


func _mk_enemy_turn(e: Dictionary) -> void:
	var rules = Data.enemy_skill_rules
	var p_single: float = float(rules.get("single_skill_power", 120))
	var p_all: float = float(rules.get("all_skill_power", 80))
	var p_big: float = float(rules.get("big_skill_power", 150))
	var p_status: float = float(rules.get("status_skill_power", 60))
	e["mk_turn"] = int(e.get("mk_turn", 0)) + 1
	var alive: Array = _mk_alive_allies()
	if alive.is_empty():
		return
	match str(e["id"]):
		"e_mk_hone_kounotori":
			var low = _mk_lowest_ally()
			if randf() < 0.5:
				await _mk_hit(e, [low], p_single, "つつきおとす")
			else:
				await _mk_hit(e, [low], p_status, "はこびさる")
				await _mk_status_roll([low], "cage", 0.30, "かご")
		"e_mk_shirotama":
			if int(e["mk_turn"]) % 3 == 0:
				await _show_log("%s の はずれ。……なにも おこらない。" % e["name"])
			elif randf() < 0.5:
				await _mk_hit(e, [alive[randi() % alive.size()]], p_single * 0.9, "あたり")
			else:
				var lucky: Dictionary = alive[randi() % alive.size()]
				var hv = maxi(1, int(round(float(lucky["max_hp"]) * 0.08)))
				lucky["hp"] = mini(lucky["max_hp"], lucky["hp"] + hv)
				await _show_log("%s の あたり！ ……%s の いのちが %d もどった。" % [e["name"], lucky["name"], hv])
		"e_mk_ubugi":
			var caged: Array = []
			for al in alive:
				if _has_status(al, "cage"):
					caged.append(al)
			if caged.is_empty() and e["hp"] < e["max_hp"] and randf() < 0.3:
				var hv2 = maxi(1, int(round(float(e["max_hp"]) * 0.1)))
				e["hp"] = mini(e["max_hp"], e["hp"] + hv2)
				await _show_log("%s は じぶんを あたためた。いのちが %d もどった。" % [e["name"], hv2])
			else:
				var tgt: Dictionary = caged[randi() % caged.size()] if not caged.is_empty() else alive[randi() % alive.size()]
				await _mk_hit(e, [tgt], p_status, "くるむ")
				await _mk_status_roll([tgt], "cage", 0.40, "かご")
		"e_mk_hankogani":
			var pool: Array = []
			for al in alive:
				if str(al["id"]) != str(e.get("mk_last", "")):
					pool.append(al)
			if pool.is_empty():
				pool = alive
			var tg2: Dictionary = pool[randi() % pool.size()]
			e["mk_last"] = str(tg2["id"])
			if randf() < 0.5:
				AudioManager.play_se("se_stamp")
				await _mk_hit(e, [tg2], p_status, "ふしあわせを おす")
				_add_threads(0, 1)
				await _show_log("はんこが おされた。かなしみの糸が 1本 ふえた。")
			else:
				await _mk_hit(e, [tg2], p_single, "はさむ")
		"e_mk_mezamashi":
			var sleeping = alive.any(func(al): return _has_status(al, "sleep"))
			if sleeping and bool(e.get("mk_slept", false)):
				e["mk_slept"] = false
				await _mk_hit(e, alive, p_all * 0.5, "ベルを ならす")
			else:
				e["mk_slept"] = true
				await _show_log("%s は ひつじを かぞえはじめた……。ひつじが いっぴき……ひつじが いっぴき……" % e["name"])
				await _mk_status_roll(alive, "sleep", 0.35, "ねむり")
		"e_mk_heso_denwa":
			if int(e.get("mk_call_turns", 0)) > 0 and str(e.get("mk_call_target", "")) != "":
				e["mk_call_turns"] = int(e["mk_call_turns"]) - 1
				for al in alive:
					if str(al["id"]) == str(e["mk_call_target"]):
						var cd = maxi(1, int(round(float(al["max_hp"]) * 0.04)))
						al["hp"] = maxi(1, al["hp"] - cd)
						await _show_log("ながでんわは まだ つづいている。%s に %d の いたで。" % [al["name"], cd])
			if e["hp"] * 2 < e["max_hp"] and not bool(e.get("mk_called", false)) and enemies.size() < 4:
				e["mk_called"] = true
				var spawn_id: String = ["e_mk_hone_kounotori", "e_mk_shirotama", "e_mk_ubugi", "e_mk_hankogani", "e_mk_mezamashi"][randi() % 5]
				_spawn_enemy(spawn_id, false)
				_rebuild_battle_visuals()
				await _show_log("%s の よびだし。……もしもし。%s が きた！" % [e["name"], Data.enemies[spawn_id]["name"]])
			else:
				var tg3: Dictionary = alive[randi() % alive.size()]
				await _mk_hit(e, [tg3], p_status * 1.1, "ながでんわ")
				e["mk_call_turns"] = 2
				e["mk_call_target"] = str(tg3["id"])
		"b_mk_nemuraseya":
			var sleepers: Array = []
			for al in alive:
				if _has_status(al, "sleep"):
					sleepers.append(al)
			if int(e["mk_turn"]) == 1:
				await _show_log("%s の こもりうた。ねむれ ねむれ……" % e["name"])
				await _mk_status_roll(alive, "sleep", 0.45, "ねむり")
			elif not sleepers.is_empty():
				await _mk_hit(e, [sleepers[randi() % sleepers.size()]], p_big * 1.3, "まくらを おしつける")
			else:
				var r = randf()
				if r < 0.3:
					await _show_log("%s の こもりうた。ねむれ ねむれ……" % e["name"])
					await _mk_status_roll(alive, "sleep", 0.45, "ねむり")
				elif r < 0.75:
					await _mk_hit(e, [alive[randi() % alive.size()]], p_single, "まくらを おしつける")
				else:
					for al in alive:
						al["buffs"]["spd"] = {"val": -0.2, "turns": 2}
					await _show_log("%s は よるを のばした。むれの つばさが おもく なった。" % e["name"])
		"b_mk_sanba":
			await _mk_sanba_turn(e, p_all, p_big, p_status)
		_:
			await _mk_hit(e, [alive[randi() % alive.size()]], p_single, "体当たり")


func _mk_sanba_turn(e: Dictionary, p_all: float, p_big: float, p_status: float) -> void:
	if int(e["mk_turn"]) == 1:
		for al in allies:
			if str(al["id"]) == "koorogi" and al["hp"] > 0:
				quote_label.text = "なめくじ「ちり。こたえを とりあげる 産婆か。なら、わたしの なぞは とりあげられまい。」"
	# さいごの ひとたま（いのちが半分を切ったら1戦に1回）
	if bool(e.get("mk_final_charging", false)):
		e["mk_final_charging"] = false
		e["mk_final_used"] = true
		AudioManager.play_se("se_garapon")
		await _mk_hit(e, _mk_alive_allies(), p_big, "さいごの ひとたま")
		return
	if e["hp"] * 2 < e["max_hp"] and not bool(e.get("mk_final_used", false)):
		e["mk_final_charging"] = true
		AudioManager.play_se("se_garapon")
		await _show_log("%s は 箱を ゆっくり まわしはじめた……（さいごの ひとたま）" % e["name"])
		return
	var spins: int = 1
	var allow_gold := true
	while spins > 0:
		spins -= 1
		if _check_battle_ended():
			return
		var color := _mk_garapon_roll(allow_gold)
		AudioManager.play_se("se_garapon")
		var alive: Array = _mk_alive_allies()
		if alive.is_empty():
			return
		match color:
			"きん":
				await _show_log("がらがら……きんの たま。もう いちど まわす！")
				spins += 2
				allow_gold = false
			"あか":
				await _show_log("がらがら……あかい たま。")
				await _mk_hit(e, alive, p_all, "はずれの つぶて")
			"あお":
				await _show_log("がらがら……あおい たま。")
				var tg: Dictionary = alive[randi() % alive.size()]
				if str(tg["id"]) == "koorogi":
					await _show_log("%s の なづけ！ なめくじの なまえが「コオロギ」に なった。うたは そのまま うたえる。" % e["name"])
					quote_label.text = "なめくじ「……ちり。わるくない。」"
				elif _inflict_status(tg, "nazuke"):
					await _show_log("%s の なづけ！ %s の なまえが「なにか」に なった。うたが うたえない！" % [e["name"], tg["name"]])
				else:
					await _show_log("%s の なづけ！ ……しかし なにも かわらなかった。" % e["name"])
			"きいろ":
				await _show_log("がらがら……きいろい たま。")
				if joy_threads > 0:
					joy_threads -= 1
					await _show_log("%s は よろこびの糸を 1本 とりあげた！" % e["name"])
				var tg2: Dictionary = alive[randi() % alive.size()]
				await _mk_hit(e, [tg2], p_status, "うぶぎで くるむ")
				await _mk_status_roll([tg2], "cage", 0.50, "かご")
			_:
				await _show_log("がらがら……しろい たま。……なにも おこらない。")


func _mk_garapon_roll(allow_gold: bool) -> String:
	var table: Array = [["あか", 35], ["あお", 25], ["きいろ", 15], ["しろ", 15]]
	if allow_gold:
		table.append(["きん", 10])
	var total := 0
	for row in table:
		total += int(row[1])
	var r := randi() % total
	for row in table:
		r -= int(row[1])
		if r < 0:
			return str(row[0])
	return "しろ"
