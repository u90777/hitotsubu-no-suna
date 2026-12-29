extends CanvasLayer
class_name MainMenu

## Complete 9-Tab RPG Pause Menu:
## 0: かたち (stats + spend すなつぶ)
## 1: わざ (inspect kanjou/uta + myth lore)
## 2: たべもの (use field items, inspect key items)
## 3: 概念 (equip up to 2 concepts per member, shows eq_gainen & set bonuses)
## 4: むれ (reorder party + むれに きく)
## 5: よげんのしょ (64 poem lines + tear babes + sand grains + signs + 16 しるし)
## 6: ずかん (ぞうぶつろく / じゅうにんろく / わざのしょ / やおやの帳面 / ほんだな)
## 7: きおく (save slots 1..3 with overwrite confirmation)
## 8: ことわり (BGM/SE volume, text speed, window scale, key rebinding)

signal closed

const _TexLoader = preload("res://scripts/systems/tex_loader.gd")
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")
const TABS = ["かたち", "わざ", "たべもの", "概念", "むれ", "たのみごと", "よげんのしょ", "ずかん", "きおく", "ことわり", "おわる"]
const ZUKAN_SUBS = ["ぞうぶつろく", "じゅうにんろく", "わざのしょ", "やおやの帳面", "ほんだな", "ふしぎ図鑑", "やりこみ達成率"]

var tab_idx: int = 0
var cursor: int = 0
var sub_cursor: int = 0
var member_idx: int = 0
var zukan_sub: int = 0
var sub_mode: String = "" # "", "sand_stat", "equip_pick", "save_confirm", "item_target", "rebind", "quit_confirm", "title_confirm"
var pending_item_key: String = ""
var pending_save_slot: int = 1
var pending_equip_slot: int = 0
var pending_rebind_action: String = ""
var _book_reader: Node = null
var _saved_field_bgm: String = ""
var _jukebox_used: bool = false

var tab_bar: HBoxContainer
var header_info: Label
var left_scroll: ScrollContainer
var left_vbox: VBoxContainer
var right_scroll: ScrollContainer
var right_vbox: VBoxContainer
var right_art_wrap: CenterContainer
var right_art_rect: TextureRect
var right_label: Label
var status_msg: Label
var hint_label: Label
var _sel_style: StyleBoxFlat


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	_saved_field_bgm = AudioManager.current_bgm_id if AudioManager.current_bgm_id != "" else AudioManager.get_bgm_for_map(Game.map_id)
	_sel_style = StyleBoxFlat.new()
	_sel_style.bg_color = Color(0.48, 0.16, 0.22, 1.0)
	_sel_style.border_width_left = 2
	_sel_style.border_width_top = 2
	_sel_style.border_width_right = 2
	_sel_style.border_width_bottom = 2
	_sel_style.border_color = Color(1.0, 0.90, 0.45, 1.0)
	_sel_style.content_margin_left = 6.0
	_sel_style.content_margin_top = 2.0
	_sel_style.content_margin_right = 6.0
	_sel_style.content_margin_bottom = 2.0
	_build_ui()
	_refresh()


func _exit_tree() -> void:
	_restore_field_bgm()


func _restore_field_bgm() -> void:
	if not _jukebox_used:
		return
	_jukebox_used = false
	var target_bgm: String = _saved_field_bgm if _saved_field_bgm != "" else AudioManager.get_bgm_for_map(Game.map_id)
	if target_bgm != "" and AudioManager.current_bgm_id != target_bgm:
		AudioManager.play_bgm(target_bgm)


func _build_ui() -> void:
	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.025, 0.045, 0.80)
	add_child(dim)

	var main_panel = PanelContainer.new()
	main_panel.position = Vector2(12, 10)
	main_panel.size = Vector2(616, 340)
	add_child(main_panel)

	var root_v = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	main_panel.add_child(root_v)

	tab_bar = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 2)
	root_v.add_child(tab_bar)

	header_info = Label.new()
	header_info.add_theme_font_size_override("font_size", 10)
	header_info.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56))
	root_v.add_child(header_info)

	var body_h = HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 8)
	root_v.add_child(body_h)

	left_scroll = ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(240, 220)
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Game.style_touch_scroll(left_scroll)
	body_h.add_child(left_scroll)

	left_vbox = VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 2)
	left_scroll.add_child(left_vbox)

	right_scroll = ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Game.style_touch_scroll(right_scroll)
	body_h.add_child(right_scroll)

	right_vbox = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 6)
	right_scroll.add_child(right_vbox)

	right_art_wrap = CenterContainer.new()
	right_art_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_art_wrap.visible = false
	right_vbox.add_child(right_art_wrap)

	var art_frame = PanelContainer.new()
	var art_sb = StyleBoxFlat.new()
	art_sb.bg_color = Color(0.06, 0.05, 0.08, 0.92)
	art_sb.border_width_left = 1
	art_sb.border_width_top = 1
	art_sb.border_width_right = 1
	art_sb.border_width_bottom = 1
	art_sb.border_color = Color(0.79, 0.67, 0.43, 0.85)
	art_sb.content_margin_left = 6.0
	art_sb.content_margin_top = 6.0
	art_sb.content_margin_right = 6.0
	art_sb.content_margin_bottom = 6.0
	art_frame.add_theme_stylebox_override("panel", art_sb)
	right_art_wrap.add_child(art_frame)

	right_art_rect = TextureRect.new()
	right_art_rect.custom_minimum_size = Vector2(120, 120)
	right_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art_frame.add_child(right_art_rect)

	right_label = Label.new()
	right_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_label.add_theme_font_size_override("font_size", 11)
	right_vbox.add_child(right_label)

	status_msg = Label.new()
	status_msg.add_theme_font_size_override("font_size", 10)
	status_msg.add_theme_color_override("font_color", Color(0.98, 0.78, 0.58))
	root_v.add_child(status_msg)

	var ctrl_bar = HBoxContainer.new()
	ctrl_bar.add_theme_constant_override("separation", 4)
	root_v.add_child(ctrl_bar)

	var b_left = Button.new()
	b_left.text = "◀"
	b_left.focus_mode = Control.FOCUS_NONE
	b_left.custom_minimum_size = Vector2(36, 22)
	b_left.add_theme_font_size_override("font_size", 10)
	b_left.pressed.connect(func(): _handle_left_right(-1))
	ctrl_bar.add_child(b_left)

	var b_right = Button.new()
	b_right.text = "▶"
	b_right.focus_mode = Control.FOCUS_NONE
	b_right.custom_minimum_size = Vector2(36, 22)
	b_right.add_theme_font_size_override("font_size", 10)
	b_right.pressed.connect(func(): _handle_left_right(1))
	ctrl_bar.add_child(b_right)

	var b_up = Button.new()
	b_up.text = "▲"
	b_up.focus_mode = Control.FOCUS_NONE
	b_up.custom_minimum_size = Vector2(34, 22)
	b_up.add_theme_font_size_override("font_size", 10)
	b_up.pressed.connect(func():
		if right_scroll != null:
			right_scroll.scroll_vertical = maxi(0, right_scroll.scroll_vertical - 72)
	)
	ctrl_bar.add_child(b_up)

	var b_down = Button.new()
	b_down.text = "▼"
	b_down.focus_mode = Control.FOCUS_NONE
	b_down.custom_minimum_size = Vector2(34, 22)
	b_down.add_theme_font_size_override("font_size", 10)
	b_down.pressed.connect(func():
		if right_scroll != null:
			right_scroll.scroll_vertical += 72
	)
	ctrl_bar.add_child(b_down)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_bar.add_child(spacer)

	var b_close = Button.new()
	b_close.text = "← もどる／とじる"
	b_close.focus_mode = Control.FOCUS_NONE
	b_close.custom_minimum_size = Vector2(118, 22)
	b_close.add_theme_font_size_override("font_size", 10)
	b_close.add_theme_color_override("font_color", Color(1.0, 0.86, 0.78))
	b_close.pressed.connect(func():
		if sub_mode != "":
			AudioManager.play_se("se_cancel")
			if sub_mode == "jukebox":
				_restore_field_bgm()
			sub_mode = ""
			cursor = 0
			_refresh()
		else:
			_restore_field_bgm()
			AudioManager.play_se("se_menu_close")
			SaveManager.save_settings()
			closed.emit()
	)
	ctrl_bar.add_child(b_close)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 9)
	hint_label.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
	hint_label.text = "タブや項目をタップして操作 ／ 下のボタンで切替・決定・とじる" if _is_touch_menu() else "Q／E：タブきりかえ　↑↓：えらぶ　←→：なかま／あたい　Z：きめる　X：とじる"
	root_v.add_child(hint_label)


func _is_touch_menu() -> bool:
	return Game.is_android or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func _refresh() -> void:
	for c in tab_bar.get_children():
		c.queue_free()
	for i in range(TABS.size()):
		var b = Button.new()
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 9)
		if i == tab_idx:
			b.add_theme_stylebox_override("normal", _sel_style)
			b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
		else:
			b.modulate = Color(0.75, 0.75, 0.82)
		var ci = i
		b.pressed.connect(func():
			if sub_mode == "jukebox":
				_restore_field_bgm()
			tab_idx = ci
			cursor = 0
			sub_mode = ""
			status_msg.text = ""
			AudioManager.play_se("se_tab")
			_refresh()
		)
		tab_bar.add_child(b)

	header_info.text = "%s  |  びろびろ:%dまい  |  みどりご:%d/12  |  すなつぶ:%d(のこり%d)  |  じかん:%s" % [
		SaveManager.get_map_display_name(Game.map_id), Game.birobiro,
		Game.get_babe_count(), Game.get_sand_total_collected(), Game.unspent_sand_grains,
		SaveManager.format_play_time(int(Game.play_seconds))
	]

	for c in left_vbox.get_children():
		left_vbox.remove_child(c)
		c.queue_free()

	if right_art_wrap != null:
		right_art_wrap.visible = false
	if right_art_rect != null:
		right_art_rect.texture = null

	match tab_idx:
		0: _render_status_tab()
		1: _render_skills_tab()
		2: _render_items_tab()
		3: _render_equip_tab()
		4: _render_party_tab()
		5: _render_quests_tab()
		6: _render_omen_tab()
		7: _render_zukan_tab()
		8: _render_save_tab()
		9: _render_settings_tab()
		10: _render_quit_tab()


func _set_right_art(res_path: String, box_size: Vector2 = Vector2(120, 120)) -> void:
	if right_art_wrap == null or right_art_rect == null:
		return
	var tex: Texture2D = _TexLoader.load_tex(res_path) if res_path != "" else null
	if tex != null:
		right_art_rect.custom_minimum_size = box_size
		right_art_rect.texture = tex
		right_art_wrap.visible = true
	else:
		right_art_rect.texture = null
		right_art_wrap.visible = false


func _add_section_header(title: String) -> void:
	var lbl = Label.new()
	lbl.text = "─ %s ─" % title
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	left_vbox.add_child(lbl)


func _add_row(txt: String, sel: bool, cb: Callable = Callable()) -> void:
	var b = Button.new()
	b.text = ("▶ " if sel else "　 ") + txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 10)
	if sel:
		b.add_theme_stylebox_override("normal", _sel_style)
		b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
	else:
		b.modulate = Color(0.82, 0.82, 0.88)
	if cb.is_valid():
		b.pressed.connect(cb)
	left_vbox.add_child(b)
	if sel and left_scroll != null:
		_sync_scroll_to(left_scroll, b)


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


# --- TAB 0: かたち ---
func _render_status_tab() -> void:
	member_idx = clampi(member_idx, 0, Game.party.size() - 1)
	if sub_mode == "sand_stat":
		var stats = [["hp", "いのち +5"], ["atk", "くちばし +1"], ["def", "はね +1"], ["spr", "こころ +1"], ["spd", "つばさ +1"], ["luk", "きざし +1"]]
		cursor = clampi(cursor, 0, stats.size() - 1)
		for i in range(stats.size()):
			var ci = i
			_add_row(stats[i][1], i == cursor, func():
				cursor = ci
				_apply_sand_grain(stats[ci][0])
			)
		right_label.text = "%s に すなつぶを つかう。\nのびる のうりょくを えらんで ください。（のこり %dつぶ）" % [Game.get_member_display_name(Game.party[member_idx]["id"]), Game.unspent_sand_grains]
		return

	for i in range(Game.party.size()):
		var pm: Dictionary = Game.party[i]
		var pst = StatsCompat.get_member_stats(pm)
		var ci = i
		_add_row("%s  ゆうかんさ%d  いのち%d/%d" % [Game.get_member_display_name(pm["id"]), pm["lv"], pm["hp"], pst["max_hp"]], i == member_idx, func():
			member_idx = ci
			_refresh()
		)
	if Game.unspent_sand_grains > 0:
		_add_row("★ すなつぶを つかう（%dつぶ）" % Game.unspent_sand_grains, cursor == 99, func():
			sub_mode = "sand_stat"
			cursor = 0
			_refresh()
		)

	var m: Dictionary = Game.party[member_idx]
	var cid: String = m["id"]
	var st = StatsCompat.get_member_stats(m)
	var cdata: Dictionary = Data.characters.get(cid, {})
	var lv_cap: int = int(Data.battle_constants.get("level_cap", 60))
	var next_exp = Data.get_exp_to_next(int(m["lv"]))
	var exp_txt: String = "MAX" if int(m["lv"]) >= lv_cap else "%d / %d" % [int(m["exp"]), next_exp]
	var rage_ln = ""
	if cid == "beni": rage_ln = "\nいかり：%d / 100" % Game.rage
	elif cid == "rou": rage_ln = "\nいかり（鉄）：%d / 100" % Game.rou_rage
	var eq_names = []
	for eid in m.get("equips", []):
		eq_names.append(str(Data.equipment.get(eid, {}).get("name", eid)))
	right_label.text = "%s（%s）\nゆうかんさ：%d　いたみ：%s\nいのち：%d / %d\nくちばし：%d　はね：%d\nこころ：%d　つばさ：%d　きざし：%d%s\n概念：%s\nとくせい：%s%s" % [
		Game.get_member_display_name(cid), "ソフィスト・ディオニュソス" if Game.get_flag("dio_kingdom_done") else str(cdata.get("species", "")),
		m["lv"], exp_txt,
		m["hp"], st["max_hp"], st["atk"], st["def"], st["spr"], st["spd"], st["luk"],
		rage_ln,
		"・".join(eq_names) if eq_names.size() > 0 else "なし",
		str(cdata.get("trait", "")),
		"\n（Z で すなつぶを つかう）" if Game.unspent_sand_grains > 0 else ""
	]
	# 刻印れんが（つけている れんが）
	var BR = load("res://scripts/systems/bricks.gd")
	var bk: Dictionary = BR.worn_brick(cid)
	if not bk.is_empty():
		var al: Array = []
		for a in bk.get("aff", []):
			al.append(BR.fmt_affix(bk, a, false))
		var btxt: String = "\nれんが：%s %s（Lv%d・つよさ %d）\n　%s" % [BR.RARITIES[int(bk["r"])]["stars"], BR.display_name(bk), int(bk["ilvl"]), BR.score(bk), "、".join(al)]
		var ml: Array = BR.mei_lines(str(bk.get("mei", "")))
		if not ml.is_empty():
			btxt += "\n　" + str(ml[0]) + "：" + "／".join(ml.slice(1).map(func(x): return str(x).trim_prefix("・")))
		right_label.text += btxt
	elif Game.get_flag("brick_found_total", 0):
		right_label.text += "\nれんが：なし（れんが焼きの 窯で つけられる）"


func _apply_sand_grain(stat_k: String) -> void:
	if Game.unspent_sand_grains <= 0:
		sub_mode = ""
		_refresh()
		return
	var m: Dictionary = Game.party[member_idx]
	m["sand_bonus"][stat_k] = int(m["sand_bonus"].get(stat_k, 0)) + 1
	if stat_k == "hp":
		m["hp"] = int(m["hp"]) + 5
	Game.unspent_sand_grains -= 1
	AudioManager.play_se("se_levelup")
	status_msg.text = "%s の ちからが えいきゅうに のびた！" % Game.get_member_display_name(m["id"])
	sub_mode = ""
	_refresh()


# --- TAB 1: わざ ---
func _render_skills_tab() -> void:
	member_idx = clampi(member_idx, 0, Game.party.size() - 1)
	var cid: String = Game.party[member_idx]["id"]
	var skills: Array = []
	for k in Game.get_member_kanjou(cid):
		skills.append({"kind_lbl": "感", "data": k})
	for u in Game.get_member_uta(cid):
		skills.append({"kind_lbl": "歌", "data": u})
	cursor = clampi(cursor, 0, maxi(0, skills.size() - 1))
	for i in range(skills.size()):
		var sk: Dictionary = skills[i]["data"]
		var ci = i
		_add_row("[%s] %s" % [skills[i]["kind_lbl"], sk["name"]], i == cursor, func():
			cursor = ci
			_refresh()
		)
	if cursor < skills.size():
		var sk: Dictionary = skills[cursor]["data"]
		var cost_ln = ""
		if sk.has("cost_joy"):
			cost_ln = "\n糸：喜%d／哀%d　種類：%s" % [int(sk["cost_joy"]), int(sk["cost_woe"]), str(sk.get("genre", ""))]
		else:
			cost_ln = "\n系統：%s　糸：+喜%d/+哀%d" % [str(sk.get("family", "")), int(sk.get("joy", 0)), int(sk.get("woe", 0))]
		var sw_hint: String = "" if _is_touch_menu() else "（←→ で なかまきりかえ）"
		right_label.text = "%s の わざ%s\n\n【%s】[%s]%s\n%s\n\n語り：%s" % [
			Game.get_member_display_name(cid), sw_hint, sk["name"],
			Data.get_element_name(str(sk.get("element", "none"))),
			cost_ln, str(sk.get("desc", "")), str(sk.get("lore", ""))
		]


# --- TAB 2: たべもの ---
func _render_items_tab() -> void:
	if sub_mode == "item_target":
		cursor = clampi(cursor, 0, Game.party.size() - 1)
		for i in range(Game.party.size()):
			var m: Dictionary = Game.party[i]
			var st = StatsCompat.get_member_stats(m)
			var ci = i
			_add_row("%s（いのち %d/%d）" % [Game.get_member_display_name(m["id"]), m["hp"], st["max_hp"]], i == cursor, func():
				# タッチ・クリックは 1回目で えらぶだけ。えらんでいる なかま を もう一度 押すと つかう
				if cursor != ci:
					cursor = ci
					AudioManager.play_se("se_cursor")
					_refresh()
					return
				_use_field_item(pending_item_key, ci)
			)
		right_label.text = "%s を だれに つかいますか？%s" % [Game.get_item_display_name(pending_item_key), _two_tap_note()]
		return

	var keys = Game.items.keys()
	keys.sort()
	if keys.is_empty():
		_add_row("（なにも もっていない）", true)
		right_label.text = "たべものは まだ もっていない。"
		return
	cursor = clampi(cursor, 0, keys.size() - 1)
	for i in range(keys.size()):
		var k: String = keys[i]
		var ci = i
		_add_row("%s ×%d" % [Game.get_item_display_name(k), int(Game.items[k])], i == cursor, func():
			# タッチ・クリックは 1回目で えらぶだけ（説明を 見る）。えらんでいる 行を もう一度 押すと つかう
			if cursor != ci:
				cursor = ci
				AudioManager.play_se("se_cursor")
				_refresh()
				return
			_try_activate_item(k)
		)
	var p = Game.parse_item_key(keys[cursor])
	right_label.text = "%s\n\n%s%s" % [Game.get_item_display_name(keys[cursor]), Data.get_item_size_desc(p["id"], p["size"]), _two_tap_note()]


func _two_tap_note() -> String:
	var tc = get_tree().root.find_child("TouchControls", true, false)
	var touch_on: bool = DisplayServer.is_touchscreen_available()
	if tc is CanvasLayer:
		touch_on = touch_on or (tc as CanvasLayer).visible
	return "\n\n（もういちど タップで つかう）" if touch_on else ""


func _try_activate_item(key: String) -> void:
	var p = Game.parse_item_key(key)
	var it: Dictionary = Data.items.get(p["id"], {})
	if p["id"] == "i_sophist_dionysus":
		AudioManager.play_se("se_cancel")
		status_msg.text = "ソフィスト・ディオニュソスは つかえない。ソフィスト・ディオニュソスだから。"
		return
	if it.get("kind", "") == "key":
		AudioManager.play_se("se_cancel")
		status_msg.text = "これは ここでは つかえない。"
		return
	var eff: String = str(it.get("effect", ""))
	if eff in ["heal_hp", "revive", "heal_full_one", "cure"]:
		if eff == "cure" and p["size"] == "large":
			_use_field_item(key, 0)
			return
		pending_item_key = key
		sub_mode = "item_target"
		cursor = 0
		_refresh()
	elif eff in ["heal_hp_all", "heal_ratio_all", "revive_all_and_heal", "rage_down", "concept_senbou", "concept_gimon", "concept_yoku", "concept_tenbin"]:
		_use_field_item(key, 0)
	else:
		AudioManager.play_se("se_cancel")
		status_msg.text = "これは あらがいの なかで つかう たべもの だ。"


func _use_field_item(key: String, target_i: int) -> void:
	var p = Game.parse_item_key(key)
	var it: Dictionary = Data.items.get(p["id"], {})
	var eff: String = str(it.get("effect", ""))
	if it.get("category", "") == "vegetable":
		Game.ate_any_vegetable = true
	var val: Variant = Data.get_item_value(p["id"], p["size"])
	var m: Dictionary = Game.party[clampi(target_i, 0, Game.party.size() - 1)]
	var st = StatsCompat.get_member_stats(m)
	match eff:
		"heal_hp": m["hp"] = mini(st["max_hp"], int(m["hp"]) + int(val))
		"heal_full_one": m["hp"] = st["max_hp"]
		"heal_hp_all", "concept_senbou", "concept_gimon", "concept_tenbin":
			for pm in Game.party:
				if int(pm["hp"]) > 0:
					pm["hp"] = mini(StatsCompat.get_member_stats(pm)["max_hp"], int(pm["hp"]) + int(val))
		"concept_yoku":
			for pm in Game.party:
				if int(pm["hp"]) > 0:
					pm["hp"] = mini(StatsCompat.get_member_stats(pm)["max_hp"], int(pm["hp"]) + int(val))
			Game.birobiro += 150
		"heal_ratio_all":
			for pm in Game.party:
				if int(pm["hp"]) > 0:
					var mhp = StatsCompat.get_member_stats(pm)["max_hp"]
					pm["hp"] = mini(mhp, int(pm["hp"]) + int(round(float(mhp) * float(val))))
					pm["statuses"] = []
		"revive":
			if int(m["hp"]) <= 0:
				m["hp"] = maxi(1, int(round(float(st["max_hp"]) * float(val))))
				m["statuses"] = []
		"revive_all_and_heal":
			for pm in Game.party:
				var mhp = StatsCompat.get_member_stats(pm)["max_hp"]
				if int(pm["hp"]) <= 0:
					pm["hp"] = maxi(1, int(floor(float(mhp) / 2.0)))
					pm["statuses"] = []
				else:
					pm["hp"] = mini(mhp, int(pm["hp"]) + int(round(float(mhp) * 0.3)))
		"cure":
			if p["size"] == "large":
				for pm in Game.party: pm["statuses"] = []
			elif p["size"] == "medium":
				m["statuses"] = []
			else:
				var sts: Array = m.get("statuses", [])
				if sts.size() > 0:
					sts.pop_front()
					m["statuses"] = sts
		"rage_down":
			Game.rage = maxi(0, Game.rage - int(val))
	Game.remove_item(key, 1)
	Game.zukan_shop_eaten[key] = str(it.get("after_line", ""))
	AudioManager.play_se("se_heal")
	status_msg.text = "「%s」" % str(it.get("after_line", "おいしかった。"))
	sub_mode = ""
	cursor = 0
	_refresh()


# --- TAB 3: 概念 (装備) ---
func _format_stat_diff(cur_st: Dictionary, nxt_st: Dictionary) -> String:
	var pairs = [["max_hp", "いのち"], ["atk", "くちばし"], ["def", "はね"], ["spr", "こころ"], ["spd", "つばさ"], ["luk", "きざし"]]
	var parts: Array = []
	for p in pairs:
		var k: String = p[0]
		var nm: String = p[1]
		var v0: int = int(cur_st.get(k, 0))
		var v1: int = int(nxt_st.get(k, 0))
		var d = v1 - v0
		if d > 0:
			parts.append("%s %d→%d(+%d)" % [nm, v0, v1, d])
		elif d < 0:
			parts.append("%s %d→%d(%d)" % [nm, v0, v1, d])
		else:
			parts.append("%s %d" % [nm, v0])
	return "  ".join(parts.slice(0, 3)) + "\n" + "  ".join(parts.slice(3, 6))


func _render_equip_tab() -> void:
	member_idx = clampi(member_idx, 0, Game.party.size() - 1)
	var m: Dictionary = Game.party[member_idx]
	var equips: Array = m.get("equips", [])
	var cur_st = StatsCompat.get_member_stats(m)
	var char_bar_parts: Array = []
	for i in range(Game.party.size()):
		var nm = Game.get_member_display_name(Game.party[i]["id"])
		char_bar_parts.append("【%s】" % nm if i == member_idx else nm)
	var char_bar = "◀ " + "  ".join(char_bar_parts) + (" ▶" if _is_touch_menu() else " ▶（←→で切替）")

	if sub_mode == "equip_pick":
		var owned = Game.get_owned_equips()
		owned.push_front("") # unequip option
		cursor = clampi(cursor, 0, owned.size() - 1)
		for i in range(owned.size()):
			var eid: String = owned[i]
			var lbl = "（この枠を はずす）"
			if eid != "":
				var wearer = Game.is_equip_worn_by(eid)
				var w_tag = ""
				if wearer == m["id"]:
					w_tag = " [装備中]"
				elif wearer != "":
					w_tag = " [%s]" % Game.get_member_display_name(wearer)
				lbl = "%s%s" % [str(Data.equipment[eid]["name"]), w_tag]
			var ci = i
			_add_row(lbl, i == cursor, func():
				cursor = ci
				var chosen_id: String = owned[ci]
				StatsCompat.equip_concept_safe(m["id"], pending_equip_slot, chosen_id)
				AudioManager.play_se("se_equip" if chosen_id != "" else "se_cancel")
				if chosen_id == "":
					status_msg.text = "概念%d を はずした。" % (pending_equip_slot + 1)
				else:
					status_msg.text = "%s に「%s」を そうびした！" % [Game.get_member_display_name(m["id"]), str(Data.equipment[chosen_id]["name"])]
				sub_mode = ""
				cursor = pending_equip_slot
				_refresh()
			)
		var ceid: String = owned[cursor]
		var nxt_st = StatsCompat.preview_member_stats_with_equip(m["id"], pending_equip_slot, ceid)
		var diff_str = _format_stat_diff(cur_st, nxt_st)
		if ceid == "":
			right_label.text = "%s（枠%d）\nこの枠の 概念を はずす。\n\n【のうりょく変化】\n%s" % [Game.get_member_display_name(m["id"]), pending_equip_slot + 1, diff_str]
		else:
			var eq: Dictionary = Data.equipment[ceid]
			var desc = "もう一方の枠の 概念効果を 2倍にする。" if ceid == "eq_gainen" else str(eq.get("desc", ""))
			var wearer2 = Game.is_equip_worn_by(ceid)
			var swap_note = ("\n※現在 %s が装備中（Zでつけかえ）" % Game.get_member_display_name(wearer2)) if (wearer2 != "" and wearer2 != m["id"]) else ""
			right_label.text = "【%s】%s\n%s\n\n【のうりょく変化】\n%s\n\n%s" % [eq["name"], swap_note, desc, diff_str, str(eq.get("line", ""))]
		return

	cursor = clampi(cursor, 0, 3)
	for s in range(2):
		var eq_nm = "（なし）"
		if s < equips.size():
			eq_nm = str(Data.equipment.get(equips[s], {}).get("name", equips[s]))
		var cs = s
		_add_row("概念%d：%s" % [s + 1, eq_nm], s == cursor, func():
			pending_equip_slot = cs
			sub_mode = "equip_pick"
			cursor = 0
			_refresh()
		)
	_add_row("★ おすすめ概念を 自動装備", cursor == 2, func():
		status_msg.text = StatsCompat.auto_equip_best(m["id"])
		AudioManager.play_se("se_equip")
		_refresh()
	)
	_add_row("× この仲間の 概念を ぜんぶはずす", cursor == 3, func():
		StatsCompat.equip_concept_safe(m["id"], 1, "")
		StatsCompat.equip_concept_safe(m["id"], 0, "")
		status_msg.text = "%s の 概念を ぜんぶ はずした。" % Game.get_member_display_name(m["id"])
		AudioManager.play_se("se_cancel")
		_refresh()
	)
	var bonus_txt = "\n★そろい効果「みっつの よく」発動中（いたみ+20%）！" if Game.has_party_set_bonus("mittsu_no_yoku") else ""
	var eq_details: Array = []
	for s in range(2):
		if s < equips.size() and Data.equipment.has(equips[s]):
			var eqd: Dictionary = Data.equipment[equips[s]]
			eq_details.append("枠%d「%s」：%s" % [s + 1, eqd["name"], str(eqd.get("desc", ""))])
		else:
			eq_details.append("枠%d：（あき）" % (s + 1))
	right_label.text = "%s\n\n%s\n\n【現在ののうりょく】\nいのち:%d  くちばし:%d  はね:%d\nこころ:%d  つばさ:%d  きざし:%d\n所持概念：%d／%d%s" % [
		char_bar, "\n".join(eq_details),
		cur_st["max_hp"], cur_st["atk"], cur_st["def"],
		cur_st["spr"], cur_st["spd"], cur_st["luk"],
		Game.get_owned_equips().size(), Data.equipment_list.size(), bonus_txt
	]


# --- TAB 4: むれ & あらすじ ---
func _render_party_tab() -> void:
	var rows: Array = ["★ これまでの あらすじ（物語の整理）", "むれに きく（仲間のヒント）"]
	for i in range(Game.party.size()):
		rows.append("ならび：%d番目 %s" % [i + 1, Game.get_member_display_name(Game.party[i]["id"])])
	cursor = clampi(cursor, 0, rows.size() - 1)
	for i in range(rows.size()):
		var ci = i
		_add_row(rows[i], i == cursor, func():
			cursor = ci
			_party_action()
		)
	if cursor == 0:
		var lines: Array = ["【いまの もくてき】\n▶ %s\n" % Game.get_short_objective()]
		for ent in Game.get_story_journal_entries():
			lines.append("■ %s\n%s\n" % [ent["title"], ent["body"]])
		right_label.text = "\n".join(lines)
	elif cursor == 1:
		var h = Game.get_party_ask_hint()
		right_label.text = "【むれに きく】\n%s：\n「%s」\n\n【いまの もくてき】\n%s" % [h["speaker"], h["text"], Game.get_short_objective()]
	else:
		right_label.text = "Z で せんとうの メンバーと ならびを いれかえる。"


func _party_action() -> void:
	if cursor == 0:
		status_msg.text = "いまの もくてき：%s" % Game.get_short_objective()
		AudioManager.play_se("se_ok")
	elif cursor == 1:
		var h = Game.get_party_ask_hint()
		status_msg.text = "%s「%s」" % [h["speaker"], h["text"].replace("\n", " ")]
		AudioManager.play_se("se_ok")
	else:
		var idx = cursor - 2
		if idx > 0 and idx < Game.party.size():
			var tmp = Game.party[idx]
			Game.party[idx] = Game.party[idx - 1]
			Game.party[idx - 1] = tmp
			AudioManager.play_se("se_ok")
			_refresh()


# --- TAB 5: クエスト（サイドクエスト一覧） ---
func _get_sidequest_guide(sid: String) -> String:
	match sid:
		"sub_sokuryou": return "第1章『野の花の草原』にいる「アリ測量士」と「ワシ測量士」の両方に話しかけ、どちらの味方をするか決着をつけよう。"
		"sub_kemushi": return "第1章『野の花の草原』の毛虫に話しかけたあと、草原にいる「蝶」に話しかけて母を伝えて戻ろう。"
		"sub_nojika": return "第1章『野の花の草原』のとりのすで「よるまで やすむ」を選び、夜の草原に現れる「野鹿」に話しかけよう。"
		"sub_uma": return "第1章『糸の作業場』で「鞭を持つ監督官」を倒したあと、作業場にいる「馬」に話しかけよう。"
		"sub_hebi": return "ガラガラヘビの八百屋で、おおきさを【大】に切りかえて野菜を合計5つ買おう（現在 %d／5）。" % mini(5, int(Game.large_vegetables_bought))
		"sub_kohitsuji": return "第2章『ふるえる鳩舎』にいる「子羊」に話しかけたあと、『地獄の底』の「にくやのかげ」を倒して「ナイフの柄」を手に入れ、子羊に届けよう。"
		"sub_azakeru": return "第2章『ふるえる鳩舎』にいる「あざける者」に話しかけ、問いかけに答えよう。"
		"sub_kyuukin": return "第2章『地獄の底』でプロレの給金にまつわる住民（または床下のイベント）を調べ、プロレの過去を最後まで見届けよう。"
		"sub_toukei": return "第2章『地獄の底』の扉から『闘鶏場「のぼる日 座」』へ入り、ランク1・ランク2（終章解放）の試合に勝利しよう。"
		"sub_usagi": return "第3章『またたく回廊』にいる「野ウサギ」に話しかけ、追っ手から逃げる手伝いをしよう。"
		"sub_koumori": return "第3章『またたく回廊』の夜の側で、まなざし（Vキー長押し）を使い隠れた道やこうもりのイベントを解決しよう。"
		"sub_hane": return "第3章『またたく回廊』でなめくじに関するイベントを起こし、「なめくじの羽」の物語を見届けよう。"
		"sub_maigo": return "第3章『天国の門』で神を仲間にしたあと、門付近にある「まいごのお知らせ看板」を調べよう。"
		"sub_heishi": return "第3章『天国の門』にいる「兵士」に話しかけ、夏の日の記憶を最後まで聞こう。"
		"sub_boro": return "第3章『天国の門』の「乞食」に話しかけたあと、『またたく回廊』などで「ぼろのはた」を倒して「ぬの」を8枚集めて渡そう。"
		"sub_warashibe": return "第1章〜第3章の各地の住民と品物を交換しつづけ、『天国の門』の「子どもと老人」に「おもちゃ」と「りくつ」を届けよう。"
		"sub_shusendo": return "終章『天の岸辺』の南東の端にいる強敵「守銭奴のふくろ」に話しかけて倒そう。"
		"sub_hibari": return "終章『天の岸辺』で「傷ついたひばり」に話しかけたあと、引き潮の浜に落ちている「ひばりの羽」を3枚集めて渡そう。"
		"sub_kouhaku": return "とりのすの「べつの ばしょへ とぶ」から『特別会場：紅白歌合戦会場』へ行き、ステージ中央の「司会者ヘーゲル」に話しかけて紅白歌合戦を最後まで見届けよう。"
		"mk_ubusuna": return "終章『天の岸辺』の 南の 波打ちぎわに、ゆりかごの舟が 流れついている（終章 4-1 のあと）。舟に のって うぶすなの町へ。広場の 書記に 話を きき、あさの ふだ と よるの ふだ を あつめて、北の くじびき堂へ のぼろう。"
		"sub_torikae": return "うぶすなの町の 東の回廊（朝）で あまいよろこびの子に 話しかけ、はんこの 紙を 夜の 西の路地の ふしあわせの子へ わたし、かわりの 紙を 朝に もってかえろう。"
		"sub_kazoeru": return "うぶすなの町の 広場で、ゆりかごを かぞえる おばあさんに 朝と 夜の 両方で 話しかけよう。"
		"sub_kekkon": return "風車の丘の 東、くずれた教会の 祭壇の まどぐちで、べつの ブレイクに 話しかけよう。"
		"sub_sakasa": return "天文台の てっぺんで、望遠鏡を うしろ向きに のぞいている 天文学者に 話しかけよう。"
		"sub_opt_windfarm": return "第1章『風車の丘』の南東の奥（64,37）にいる任意ボス「風を紡ぐ巨車輪」に挑み、打ち倒そう。（限定敵「さかまき風車鳥」も出現）"
		"sub_opt_greenhouse": return "第1章『ガラスの温室』の中央南（38,32）にいる任意ボス「枯れぬ温室の女王」に挑み、打ち倒そう。（限定敵「硝子花のかげろう」も出現）"
		"sub_opt_belltower": return "第2章『さびた鐘楼』の南東（40,40）にいる任意ボス「舌なき大鐘の守人」に挑み、打ち倒そう。（限定敵「さび鐘のしろがね蛾」も出現）"
		"sub_opt_observatory": return "第3章『まばたきの天文台』の西回廊（9,29）にいる任意ボス「逆天の星読み師」に挑み、打ち倒そう。（限定敵「十三番目の星くず」も出現）"
		"sub_opt_lighthouse": return "終章『果ての灯台』の東の岩場（59,26）にいる任意ボス「果ての黒灯守」に挑み、打ち倒そう。（限定敵「塩かぶりの灯火魚」も出現）"
		"sub_ai": return "第2章『テムズ川』の 南の 部屋に 立つ「慈愛」に 話しかけ、川を 歩いて わたって 北の 岸に あらわれる「制度」を たおそう。（橋は わたるべからず）"
		"sub_opt_kara": return "第3章『まばたきの天文台』の 西の ひびわれから『ひびわれた殻の台所』へ。年老いた料理番に 話を きき、のぞき穴の ひびを 三つ のぞいたら、湖の まんなか（32,21）の「天球をいためる鍋」を 打ち倒し、料理番の もとへ もどろう。"
		"sub_opt_kasou": return "第2章『地獄の底』の 東の 煙の 道から『火葬場』へ。炉の 廊下を ぬけ、いちばん 奥の 煙突の 根もと（44,22）に しゃがむ「かなしみ」を 打ち倒そう。"
		"sub_opt_genzai": return "第2章『地獄の底』の 西の 裂けめから『原罪の落ちる川』へ。滝の そば（33,11）に いる 任意ボス「みゃくうつもの」を しらべて、打ち倒そう。"
		"sub_opt_church": return "崩れた教会で たのみごと「ブレイク(別人)の最小結婚論」を おえたあと、像が あった まんなか（31,21）に あらわれる 任意ボス「性愛規範性」に 挑み、打ち倒そう。"
		"sub_opt_sunken_choir": return "終章『沈んだ聖歌隊の島』の西の浅瀬（14,31）にいる任意ボス「沈んだ聖歌隊の長」に挑み、打ち倒そう。（限定敵「水没聖歌のうみうし」も出現）"
		_: return "各地の住民に話しかけて手がかりを探そう。"


func _render_quests_tab() -> void:
	var qlist: Array = []
	for s in Data.subevents_list:
		qlist.append({
			"id": str(s.get("id", "")),
			"name": str(s.get("name", "")),
			"chapter": str(s.get("chapter", "")),
			"map": str(s.get("map", "")),
			"flag": str(s.get("flag", "")),
			"reward": str(s.get("reward", "")),
		})
	qlist.append({
		"id": "sub_kouhaku",
		"name": "紅白歌合戦",
		"chapter": "特別",
		"map": "紅白歌合戦会場（とりのすから移動）",
		"flag": "sub_kouhaku_done",
		"reward": "概念「語りえぬもの」＋びろびろ300まい",
	})
	var opt_quests: Array = [
		{"id": "sub_opt_windfarm", "name": "逆回転の巨車輪", "chapter": "第1章", "map": "風車の丘", "flag": "sub_opt_windfarm_done", "reward": "びろびろ250＋すなつぶ1粒"},
		{"id": "sub_opt_greenhouse", "name": "硝子の花嫁", "chapter": "第1章", "map": "ガラスの温室", "flag": "sub_opt_greenhouse_done", "reward": "びろびろ300＋すなつぶ1粒"},
		{"id": "sub_opt_belltower", "name": "百年遅れの鐘", "chapter": "第2章", "map": "さびた鐘楼", "flag": "sub_opt_belltower_done", "reward": "びろびろ400＋すなつぶ1粒"},
		{"id": "sub_opt_observatory", "name": "十三番目の星", "chapter": "第3章", "map": "まばたきの天文台", "flag": "sub_opt_observatory_done", "reward": "びろびろ550＋すなつぶ2粒"},
		{"id": "sub_opt_lighthouse", "name": "消えぬ一時間の火", "chapter": "終章", "map": "果ての灯台", "flag": "sub_opt_lighthouse_done", "reward": "びろびろ700＋すなつぶ2粒"},
		{"id": "sub_opt_church", "name": "まんなかの しろい しかく", "chapter": "第1章", "map": "崩れた教会", "flag": "sub_opt_church_done", "reward": "びろびろ300＋すなつぶ1粒"},
		{"id": "sub_opt_kara", "name": "西紅柿炒鶏蛋の 秘密", "chapter": "第3章", "map": "ひびわれた殻の台所", "flag": "sub_opt_kara_done", "reward": "びろびろ500＋すなつぶ1粒＋概念「殻」"},
		{"id": "sub_opt_kasou", "name": "かなしみ", "chapter": "第2章", "map": "火葬場", "flag": "sub_opt_kasou_done", "reward": "びろびろ400＋すなつぶ1粒＋概念「灰」"},
		{"id": "sub_opt_genzai", "name": "みゃくうつもの", "chapter": "第2章", "map": "原罪の落ちる川", "flag": "sub_opt_genzai_done", "reward": "びろびろ400＋すなつぶ1粒"},
		{"id": "sub_opt_sunken_choir", "name": "休符の果ての独唱", "chapter": "終章", "map": "沈んだ聖歌隊の島", "flag": "sub_opt_sunken_choir_done", "reward": "びろびろ850＋すなつぶ2粒"},
	]
	for oq in opt_quests:
		qlist.append(oq)
	qlist.append({"id": "mk_ubusuna", "name": "幕間 うぶすな", "chapter": "幕間（終章 4-1 のあと）", "map": "うぶすなの町（天の岸辺の ゆりかごの舟から）", "flag": "mk_done", "reward": "概念「あまいよろこび」＋なめくじの うた「たんじょうびの羽音」"})
	var cleared_cnt = 0
	for q in qlist:
		if Game.get_flag(str(q["flag"])):
			cleared_cnt += 1
	cursor = clampi(cursor, 0, qlist.size() - 1)
	for i in range(qlist.size()):
		var q: Dictionary = qlist[i]
		var fl: String = str(q["flag"])
		var is_done: bool = Game.get_flag(fl)
		var is_started: bool = Game.active_subevents.has(fl)
		var mark = "★済" if is_done else ("▶進" if is_started else "・未")
		var ci = i
		_add_row("[%s] %s" % [mark, q["name"]], i == cursor, func():
			cursor = ci
			_refresh()
		)
	var cur_q: Dictionary = qlist[cursor]
	var cur_fl: String = str(cur_q["flag"])
	var cur_done: bool = Game.get_flag(cur_fl)
	var cur_started: bool = Game.active_subevents.has(cur_fl)
	var state_txt = "★ クリア済み" if cur_done else ("▶ 進行中（未クリア）" if cur_started else "・ 未クリア")
	var txt = "【たのみごと：%d／%d】\n\n■ %s\n状態：%s\n章：%s　場所：%s\nほうしゅう：%s\n" % [
		cleared_cnt, qlist.size(), cur_q["name"], state_txt, cur_q["chapter"], cur_q["map"], cur_q["reward"]
	]
	if cur_done:
		txt += "\nこの たのみごと は もう すんでいる。"
	else:
		txt += "\n【クリアするために やること】\n%s" % _get_sidequest_guide(str(cur_q["id"]))
	right_label.text = txt


# --- TAB 6: よげんのしょ ---
# [file_id, title, category] — 全66曲を「基本→各章フィールド→幕間/外伝/無限迷宮→通常戦闘→本編ボス→任意ボス→幕間/外伝/バベルボス」の規則順で整理
const JUKEBOX_TRACKS = [
	# I. タイトル・序章・終幕
	["bgm_title", "タイトル：ひとつぶのすな", "Ⅰ. タイトル・序章・終幕"],
	["bgm_hakoniwa", "序章：はこにわ", "Ⅰ. タイトル・序章・終幕"],
	["bgm_m50_hakoniwa_end", "終幕：はこにわ（帰還）", "Ⅰ. タイトル・序章・終幕"],
	["bgm_gameover", "終焉：ねむりのとき（ゲームオーバー）", "Ⅰ. タイトル・序章・終幕"],
	# II. フィールド：第1章
	["bgm_ch1", "第1章：野の花の草原", "Ⅱ. フィールド：第1章"],
	["bgm_ch1_web", "第1章：糸の作業場", "Ⅱ. フィールド：第1章"],
	["bgm_m12_windfarm", "第1章：風車の丘", "Ⅱ. フィールド：第1章"],
	["bgm_m13_greenhouse", "第1章：ガラスの温室", "Ⅱ. フィールド：第1章"],
	["bgm_m14_church", "第1章：崩れた教会", "Ⅱ. フィールド：第1章"],
	# III. フィールド：第2章
	["bgm_ch2", "第2章：ふるえる鳩舎 1階", "Ⅲ. フィールド：第2章"],
	["bgm_m20_dovecote_2f", "第2章：ふるえる鳩舎 2階", "Ⅲ. フィールド：第2章"],
	["bgm_ch2_hell", "第2章：地獄の底", "Ⅲ. フィールド：第2章"],
	["bgm_m21_hell_under", "第2章：地獄の地下闘鶏場", "Ⅲ. フィールド：第2章"],
	["bgm_m21_hell_cockpit", "第2章：地獄の操縦室", "Ⅲ. フィールド：第2章"],
	["bgm_m22_belltower", "第2章：さびた鐘楼", "Ⅲ. フィールド：第2章"],
	["bgm_m23_thames", "第2章：テムズ川", "Ⅲ. フィールド：第2章"],
	["bgm_m24_genzai", "第2章：原罪の落ちる川", "Ⅲ. フィールド：第2章"],
	["bgm_m25_kasou", "第2章：火葬場", "Ⅲ. フィールド：第2章"],
	# IV. フィールド：第3章
	["bgm_ch3", "第3章：天国の門", "Ⅳ. フィールド：第3章"],
	["bgm_ch3_corridor", "第3章：またたく回廊", "Ⅳ. フィールド：第3章"],
	["bgm_m32_throne", "第3章：玉座の間", "Ⅳ. フィールド：第3章"],
	["bgm_m33_observatory", "第3章：まばたきの天文台", "Ⅳ. フィールド：第3章"],
	["bgm_m34_neither", "第3章：天国でも地獄でもない場所", "Ⅳ. フィールド：第3章"],
	["bgm_m35_kara", "第3章：ひびわれた殻の台所", "Ⅳ. フィールド：第3章"],
	# V. フィールド：終章
	["bgm_ch4_shore", "終章：天の岸辺", "Ⅴ. フィールド：終章"],
	["bgm_m41_lighthouse", "終章：果ての灯台", "Ⅴ. フィールド：終章"],
	["bgm_m42_sunken_choir", "終章：沈んだ聖歌隊の島", "Ⅴ. フィールド：終章"],
	["bgm_ch4_rim", "終章：鳥籠のふち", "Ⅴ. フィールド：終章"],
	# VI. フィールド：幕間・外伝・特別
	["bgm_m80_morning", "幕間：うぶすなの町（朝）", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m80_night", "幕間：うぶすなの町（夜）", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m81_tokoyoru", "幕間：とこよるの根", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m82_kujibiki", "幕間：くじびき堂", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_ch5_sand", "外伝：砂粒のなかの世界", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m61_cheese", "外伝：戦争と狂気の王国〜チーズ味〜", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m62_roulettenburg", "特別：賭博の都・ルーレッテンブルク", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_kouhaku_wittgenstein", "特別：圧縮されたウィトゲンシュタイン", "Ⅵ. フィールド：幕間・外伝・特別"],
	["bgm_m90_babel", "無限迷宮：バベルの塔", "Ⅵ. フィールド：幕間・外伝・特別"],
	# VII. 通常戦闘
	["bgm_battle", "戦闘（第1章）：あらがい", "Ⅶ. 通常戦闘"],
	["bgm_battle_ch2", "戦闘（第2章）：鳩舎と地獄の狂騒", "Ⅶ. 通常戦闘"],
	["bgm_battle_ch3", "戦闘（第3章）：天国の偽りの讃歌", "Ⅶ. 通常戦闘"],
	["bgm_battle_rim", "戦闘（鳥籠のふち）：七つの番鳥", "Ⅶ. 通常戦闘"],
	["bgm_battle_sand", "戦闘（外伝）：砂粒の深淵", "Ⅶ. 通常戦闘"],
	["bgm_battle_spectre", "戦闘（紅白）：共産主義という幽霊", "Ⅶ. 通常戦闘"],
	# VIII. ボス戦闘：本編
	["bgm_boss", "中ボス・試練戦：つくりぬしの手", "Ⅷ. ボス戦闘：本編"],
	["bgm_boss_kantokukan", "第1章ボス：鞭を持つ監督官", "Ⅷ. ボス戦闘：本編"],
	["bgm_boss_koutei", "第2章大ボス：月桂冠の皇帝", "Ⅷ. ボス戦闘：本編"],
	["bgm_boss_kinnokezume", "第2章ボス：金の蹴爪", "Ⅷ. ボス戦闘：本編"],
	["bgm_utagau", "第3章ボス：疑う者", "Ⅷ. ボス戦闘：本編"],
	["bgm_boss_shusendo", "第3章大ボス：守銭奴のふくろ", "Ⅷ. ボス戦闘：本編"],
	["bgm_yaldabaoth", "最終決戦：ヤルダバオト", "Ⅷ. ボス戦闘：本編"],
	# IX. ボス戦闘：各地の任意ボス（章順）
	["bgm_boss_windfarm", "第1章任意：風を紡ぐ巨車輪", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_greenhouse", "第1章任意：枯れぬ温室の女王", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_seiai", "第1章任意：性愛規範性", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_belltower", "第2章任意：舌なき大鐘の守人", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_seido", "第2章任意：制度（たのみごと「愛」）", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_myakuutsu", "第2章任意：みゃくうつもの", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_kanashimi", "第2章任意：かなしみ", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_observatory", "第3章任意：逆天の星読み師", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_tenkyu_nabe", "第3章任意：天球をいためる鍋", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_lighthouse", "終章任意：果ての黒灯守", "Ⅸ. ボス戦闘：各地の任意ボス"],
	["bgm_boss_sunken_choir", "終章任意：沈んだ聖歌隊の長", "Ⅸ. ボス戦闘：各地の任意ボス"],
	# X. ボス戦闘：幕間・外伝・バベル
	["bgm_boss_nemuraseya", "幕間中ボス：ねむらせ屋", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
	["bgm_boss_sanba", "幕間ボス：福引きの産婆", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
	["bgm_boss_tenbin", "外伝ボス：記憶を量る天秤", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
	["bgm_archetype", "外伝裏ボス：名もなき製作者の影", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
	["bgm_boss_dionysus", "外伝ボス：ソフィスト・ディオニュソス", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
	["bgm_boss_babel", "無限迷宮：バベルの塔の番人", "Ⅹ. ボス戦闘：幕間・外伝・バベル"],
]

func _is_bgm_heard(tid: String) -> bool:
	if Game.has_method("has_heard_bgm"):
		return Game.has_heard_bgm(tid)
	if tid == "bgm_title" or tid == "bgm_hakoniwa" or tid == AudioManager.current_bgm_id:
		return true
	var g_heard: Variant = Game.settings.get("bgms_heard", {})
	if g_heard is Dictionary and g_heard.has(tid):
		return true
	return false


func _mark_bgm_heard_safe(tid: String, save_now: bool = false) -> void:
	if Game.has_method("mark_bgm_heard"):
		Game.mark_bgm_heard(tid, save_now)
		return
	var g_heard: Variant = Game.settings.get("bgms_heard", {})
	var g_dict: Dictionary = g_heard if g_heard is Dictionary else {}
	g_dict[tid] = true
	Game.settings["bgms_heard"] = g_dict
	if save_now and SaveManager != null:
		SaveManager.save_settings()


func _is_auto_battle_open() -> bool:
	if Game.has_method("is_auto_battle_unlocked"):
		return Game.is_auto_battle_unlocked()
	return bool(Game.settings.get("auto_battle_unlocked", false))


func _get_heard_jukebox_count() -> int:
	var n: int = 0
	for tr in JUKEBOX_TRACKS:
		if _is_bgm_heard(str(tr[0])):
			n += 1
	return n


var _jukebox_backfilled: bool = false


func _backfill_heard_bgms_safe() -> void:
	if _jukebox_backfilled:
		return
	_jukebox_backfilled = true
	var g_heard: Variant = Game.settings.get("bgms_heard", {})
	var g_dict: Dictionary = g_heard if g_heard is Dictionary else {}
	var changed: bool = false
	var to_add: Array = ["bgm_title", "bgm_hakoniwa"]
	if AudioManager.current_bgm_id != "" and AudioManager.current_bgm_id.begins_with("bgm_"):
		to_add.append(AudioManager.current_bgm_id)
	var map_bgm_table: Dictionary = {
		"m00_hakoniwa": "bgm_hakoniwa",
		"m10_meadow": "bgm_ch1",
		"m11_web": "bgm_ch1_web",
		"m12_windfarm": "bgm_m12_windfarm",
		"m13_greenhouse": "bgm_m13_greenhouse",
		"m14_church": "bgm_m14_church",
		"m20_dovecote_1f": "bgm_ch2",
		"m20_dovecote_2f": "bgm_m20_dovecote_2f",
		"m21_hell": "bgm_ch2_hell",
		"m21_hell_under": "bgm_m21_hell_under",
		"m21_hell_cockpit": "bgm_m21_hell_cockpit",
		"m22_belltower": "bgm_m22_belltower",
		"m23_thames": "bgm_m23_thames",
		"m24_genzai": "bgm_m24_genzai",
		"m25_kasou": "bgm_m25_kasou",
		"m30_gate": "bgm_ch3",
		"m31_corridor": "bgm_ch3_corridor",
		"m32_throne": "bgm_m32_throne",
		"m33_observatory": "bgm_m33_observatory",
		"m34_neither": "bgm_m34_neither",
		"m35_kara": "bgm_m35_kara",
		"m40_shore": "bgm_ch4_shore",
		"m41_lighthouse": "bgm_m41_lighthouse",
		"m42_sunken_choir": "bgm_m42_sunken_choir",
		"m43_cage_rim": "bgm_ch4_rim",
		"m60_sunanosoko": "bgm_ch5_sand",
		"m61_cheese": "bgm_m61_cheese",
		"m62_roulettenburg": "bgm_m62_roulettenburg",
		"m70_kouhaku": "bgm_kouhaku_wittgenstein",
		"m80_ubusuna": "bgm_m80_morning",
		"m81_tokoyoru": "bgm_m81_tokoyoru",
		"m82_kujibiki": "bgm_m82_kujibiki",
		"m90_babel": "bgm_m90_babel",
	}
	for mid in Game.visited_maps.keys():
		var mkey: String = str(mid)
		if map_bgm_table.has(mkey):
			to_add.append(str(map_bgm_table[mkey]))
	if not Game.zukan_enemies_defeated.is_empty():
		to_add.append("bgm_battle")
	if Game.visited_maps.has("m20_dovecote_1f") or Game.visited_maps.has("m21_hell"):
		to_add.append("bgm_battle_ch2")
	if Game.visited_maps.has("m30_gate") or Game.visited_maps.has("m31_corridor"):
		to_add.append("bgm_battle_ch3")
	if Game.visited_maps.has("m43_cage_rim"):
		to_add.append("bgm_battle_rim")
	if Game.visited_maps.has("m60_sunanosoko"):
		to_add.append("bgm_battle_sand")
	if Game.zukan_enemies_defeated.has("e_kyousan_yuurei"):
		to_add.append("bgm_battle_spectre")
	var boss_bgms: Dictionary = {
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
	for bid in boss_bgms.keys():
		if Game.zukan_enemies_defeated.has(bid):
			to_add.append(str(boss_bgms[bid]))
	if int(Game.flags.get("babel_best", 0)) > 0:
		to_add.append("bgm_m90_babel")
	if bool(Game.flags.get("ch4_boss_done", false)):
		to_add.append("bgm_m50_hakoniwa_end")
	for tid in to_add:
		var ts: String = str(tid)
		if ts != "" and not g_dict.has(ts):
			g_dict[ts] = true
			changed = true
		if Game.has_method("mark_bgm_heard"):
			Game.mark_bgm_heard(ts, false)
	if changed:
		Game.settings["bgms_heard"] = g_dict
		if SaveManager != null:
			SaveManager.save_settings()


func _render_omen_tab() -> void:
	_backfill_heard_bgms_safe()
	var heard_total: int = _get_heard_jukebox_count()
	if sub_mode == "jukebox":
		cursor = clampi(cursor, 0, JUKEBOX_TRACKS.size() - 1)
		var last_cat: String = ""
		for i in range(JUKEBOX_TRACKS.size()):
			var track: Array = JUKEBOX_TRACKS[i]
			var tid: String = str(track[0])
			var cat: String = str(track[2]) if track.size() >= 3 else ""
			if cat != "" and cat != last_cat:
				_add_section_header(cat)
				last_cat = cat
			var play_id: String = "bgm_ch2" if tid == "bgm_m20_dovecote_2f" else ("bgm_boss_tenkyu_nabe" if tid == "bgm_m25_kasou" else tid)
			var is_heard: bool = _is_bgm_heard(tid) or (play_id != tid and _is_bgm_heard(play_id))
			var playing_mark = " ♪" if (is_heard and (AudioManager.current_bgm_id == tid or AudioManager.current_bgm_id == play_id)) else ""
			var row_txt: String = ("%02d. %s%s" % [i + 1, track[1], playing_mark]) if is_heard else ("%02d. ？？？？？？" % [i + 1])
			var ci = i
			_add_row(row_txt, i == cursor, func():
				cursor = ci
				if not is_heard:
					AudioManager.play_se("se_cancel")
					status_msg.text = "まだ 聴いたことの ない 曲だ。冒険を 進めて 解放しよう。"
					_refresh()
					return
				_jukebox_used = true
				AudioManager.play_bgm(play_id)
				var src_tag: String = "MP3" if AudioManager.current_bgm_source.to_lower().ends_with(".mp3") else "OGG"
				status_msg.text = "♪ 再生中：%s（%s / %s）" % [track[1], play_id, src_tag]
				_refresh()
			)
		var cur_tr: Array = JUKEBOX_TRACKS[cursor]
		var cur_id: String = str(cur_tr[0])
		var cur_play_id: String = "bgm_ch2" if cur_id == "bgm_m20_dovecote_2f" else ("bgm_boss_tenkyu_nabe" if cur_id == "bgm_m25_kasou" else cur_id)
		var cur_cat: String = str(cur_tr[2]) if cur_tr.size() >= 3 else ""
		var cur_heard: bool = _is_bgm_heard(cur_id) or (cur_play_id != cur_id and _is_bgm_heard(cur_play_id))
		var diag: Dictionary = AudioManager.get_bgm_diagnostics()
		var cur_src: String = str(diag.get("source", ""))
		var fmt_label: String = "MP3" if cur_src.to_lower().ends_with(".mp3") else ("OGG" if cur_src.to_lower().ends_with(".ogg") else "なし")
		if cur_heard:
			right_label.text = "【おんがくしつ（BGM鑑賞）】\n解放数：%d／%d 曲\n分類：%s\n曲番号：%02d／%d\n曲名：%s\nファイルID：%s\n現在の再生形式：%s\n検出MP3数：APK内 %d曲 ／ 端末内 %d曲\n\n決定で その曲を 再生します。\n戻るで もどります。\n（※audio/bgm/%s.mp3 を置くと自作MP3で再生可能）" % [
				heard_total, JUKEBOX_TRACKS.size(), cur_cat, cursor + 1, JUKEBOX_TRACKS.size(), cur_tr[1], cur_id, fmt_label,
				int(diag.get("res_mp3", 0)), int(diag.get("user_mp3", 0)),
				cur_id
			]
		else:
			right_label.text = "【おんがくしつ（BGM鑑賞）】\n解放数：%d／%d 曲\n分類：%s\n曲番号：%02d／%d\n曲名：？？？？？？\n\nまだ 冒険のなかで 聴いたことの ない 曲です。\n一度でも ゲーム内で 聴いた 曲だけが ここで 再生できます。" % [
				heard_total, JUKEBOX_TRACKS.size(), cur_cat, cursor + 1, JUKEBOX_TRACKS.size()
			]
		return

	var p_total = Data.poem_lines_list.size()
	var rows = ["ちりばめた詩句（%d／%d）" % [Game.get_poem_count(), p_total], "しるし（実績）", "あつめた もの", "♪ おんがくしつ（%d／%d曲）" % [heard_total, JUKEBOX_TRACKS.size()]]
	cursor = clampi(cursor, 0, rows.size() - 1)
	for i in range(rows.size()):
		var ci = i
		_add_row(rows[i], i == cursor, func():
			cursor = ci
			if ci == 3:
				sub_mode = "jukebox"
				cursor = 0
			_refresh()
		)
	if cursor == 0:
		var lines: Array = []
		if Game.get_poem_count() >= p_total:
			lines.append("★ %d連すべてが そろい、詩が ひとつに つながった！" % p_total)
		for p in Data.poem_lines_list:
			if Game.get_flag(str(p["id"])):
				lines.append("・%s" % str(p["ja"]))
		right_label.text = "\n".join(lines) if lines.size() > 0 else "まだ 詩句は よんで いない。"
	elif cursor == 1:
		var lines: Array = []
		for d in Game.get_all_shirushi_defs():
			var got: bool = bool(Game.get_flag("shirushi_" + d["id"]))
			lines.append("%s %s\n　%s" % ["★" if got else "・", d["name"] if got else "？？？", d["line"] if got else d["cond"]])
		right_label.text = "\n".join(lines)
	elif cursor == 2:
		var comp_s = Game.get_completion_summary()
		right_label.text = "なみだのみどりご：%d／12\nすなつぶ：%d粒（20粒で実績）\n意味のない看板：%d／%d\n概念：%d／%d\nほんだな：%d／%d\nたのみごと：%d／%d" % [
			Game.get_babe_count(), Game.get_sand_total_collected(),
			Game.get_sign_count(), Data.nonsense_signs_list.size(), Game.get_owned_equips().size(), Data.equipment_list.size(),
			Game.get_book_count(), Data.books_list.size(),
			int(comp_s["subs"]), int(comp_s.get("subs_max", 25))
		]
	else:
		right_label.text = "【おんがくしつ】\n冒険のなかで 一度でも 聴いた BGM を いつでも 鑑賞できます。（現在 %d／%d 曲 解放）\n（自作 .mp3 に差し替えた曲も ここで 試聴できます！）" % [heard_total, JUKEBOX_TRACKS.size()]


# --- TAB 6: ずかん ---
const ZUKAN_MAP_ORDER = [
	"m00_hakoniwa",
	"m10_meadow", "m11_web", "m12_windfarm", "m13_greenhouse", "m14_church",
	"m20_dovecote_1f", "m20_dovecote_2f", "m21_hell", "m21_hell_under", "m21_hell_cockpit", "m22_belltower", "m23_thames", "m24_genzai", "m25_kasou",
	"m30_gate", "m31_corridor", "m32_throne", "m33_observatory", "m34_neither", "m35_kara",
	"m40_shore", "m41_lighthouse", "m42_sunken_choir", "m43_cage_rim",
	"m80_ubusuna", "m81_tokoyoru", "m82_kujibiki",
	"m60_sunanosoko", "m61_cheese", "m70_kouhaku", "m90_babel",
]

const ZUKAN_BOSS_ORDER = [
	"b_kantokukan", "b_windfarm", "b_greenhouse", "b_seiai",
	"b_koutei", "b_kinnokezume", "b_belltower", "b_seido", "b_myakuutsu", "b_kanashimi",
	"b_utagau", "b_observatory", "b_tenkyu_nabe",
	"b_shusendo", "b_lighthouse", "b_sunken_choir", "b_yaldabaoth",
	"b_mk_nemuraseya", "b_mk_sanba",
	"b_tenbin", "b_archetype", "b_dionysus",
	"b_babel_nimrod", "b_babel_balal", "b_babel_ziggurat", "b_babel_koe",
]


func _zukan_map_group(map_id_str: String) -> Dictionary:
	var idx: int = ZUKAN_MAP_ORDER.find(map_id_str)
	if idx == -1:
		idx = 999
	var cat: String = "Ⅵ. 幕間・外伝・特別"
	if map_id_str == "m00_hakoniwa":
		cat = "Ⅰ. 序章：はこにわ"
	elif map_id_str.begins_with("m1"):
		cat = "Ⅱ. 第1章"
	elif map_id_str.begins_with("m2"):
		cat = "Ⅲ. 第2章"
	elif map_id_str.begins_with("m3"):
		cat = "Ⅳ. 第3章"
	elif map_id_str.begins_with("m4"):
		cat = "Ⅴ. 終章"
	return {"idx": idx, "cat": cat}


func _get_sorted_zukan_enemies() -> Array:
	var raw: Array = Data.get_zukan_enemies()
	var items: Array = []
	for i in range(raw.size()):
		var e: Dictionary = raw[i]
		var eid: String = str(e.get("id", ""))
		var tags: Array = e.get("tags", [])
		var ch: int = int(e.get("chapter", 1))
		var is_boss: bool = eid.begins_with("b_") or tags.has("boss")
		var grp: int = 0
		var sub: int = i
		var cat: String = ""
		if is_boss:
			var bpos: int = ZUKAN_BOSS_ORDER.find(eid)
			if bpos == -1:
				bpos = 900 + i
			if tags.has("ubusuna") or tags.has("babel") or ch >= 5:
				grp = 7
				cat = "Ⅷ. 幕間・外伝・バベルのボス"
			else:
				grp = 6
				cat = "Ⅶ. 本編・各地のボス"
			sub = bpos
		elif tags.has("babel"):
			grp = 5
			cat = "Ⅵ. バベルの塔の被造物"
			sub = i
		elif tags.has("ubusuna"):
			grp = 4
			cat = "Ⅴ. 幕間・外伝の被造物"
			sub = 100 + i
		elif ch >= 5:
			grp = 4
			cat = "Ⅴ. 幕間・外伝の被造物"
			if tags.has("kouhaku"):
				sub = 3000 + i
			else:
				sub = 2000 + i
		elif ch == 4:
			grp = 3
			cat = "Ⅳ. 終章の被造物"
			if tags.has("lighthouse"):
				sub = 1000 + i
			elif tags.has("sunken_choir"):
				sub = 2000 + i
			elif tags.has("cage_rim"):
				sub = 3000 + i
			else:
				sub = i
		elif ch == 3:
			grp = 2
			cat = "Ⅲ. 第3章の被造物"
			if tags.has("gate"):
				sub = 1000 + i
			elif tags.has("observatory"):
				sub = 3000 + i
			elif tags.has("neither"):
				sub = 4000 + i
			elif tags.has("kara"):
				sub = 5000 + i
			else:
				sub = 2000 + i
		elif ch == 2:
			grp = 1
			cat = "Ⅱ. 第2章の被造物"
			if tags.has("dovecote"):
				sub = 1000 + i
			elif tags.has("hell"):
				sub = 2000 + i
			elif tags.has("belltower"):
				sub = 3000 + i
			elif tags.has("thames"):
				sub = 4000 + i
			elif tags.has("genzai"):
				sub = 5000 + i
			elif tags.has("kasou"):
				sub = 6000 + i
			else:
				sub = 1500 + i
		else:
			grp = 0
			cat = "Ⅰ. 第1章の被造物"
			if tags.has("web"):
				sub = 1000 + i
			elif tags.has("windfarm"):
				sub = 2000 + i
			elif tags.has("greenhouse"):
				sub = 3000 + i
			elif tags.has("church"):
				sub = 4000 + i
			else:
				sub = i
		items.append({"enemy": e, "grp": grp, "sub": sub, "cat": cat})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["grp"]) != int(b["grp"]):
			return int(a["grp"]) < int(b["grp"])
		return int(a["sub"]) < int(b["sub"])
	)
	return items


func _get_sorted_zukan_skills() -> Array:
	var owner_order: Array = ["beni", "rou", "koorogi", "kami"]
	var owner_names: Dictionary = {"beni": "ベニ", "rou": "プロレ", "koorogi": "なめくじ", "kami": "神"}
	var roman: Array = ["Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ", "Ⅴ", "Ⅵ", "Ⅶ", "Ⅷ"]
	var items: Array = []
	for i in range(Data.kanjou_list.size()):
		var sk: Dictionary = Data.kanjou_list[i]
		var ow: String = str(sk.get("owner", "beni"))
		var oi: int = owner_order.find(ow)
		if oi == -1:
			oi = 4
		var grp: int = oi * 2
		var r_str: String = str(roman[grp]) if grp < roman.size() else str(grp + 1)
		var cat: String = "%s. %sのかんじょう" % [r_str, str(owner_names.get(ow, ow))]
		var lv_v: int = int(sk.get("learn_lv", 0))
		items.append({"skill": sk, "grp": grp, "lv": lv_v, "idx": i, "cat": cat})
	for i in range(Data.uta_list.size()):
		var sk2: Dictionary = Data.uta_list[i]
		var ow2: String = str(sk2.get("owner", "beni"))
		var oi2: int = owner_order.find(ow2)
		if oi2 == -1:
			oi2 = 4
		var grp2: int = oi2 * 2 + 1
		var r_str2: String = str(roman[grp2]) if grp2 < roman.size() else str(grp2 + 1)
		var cat2: String = "%s. %sのうた" % [r_str2, str(owner_names.get(ow2, ow2))]
		var lv_v2: int = int(sk2.get("learn_lv", 0))
		items.append({"skill": sk2, "grp": grp2, "lv": lv_v2, "idx": i, "cat": cat2})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["grp"]) != int(b["grp"]):
			return int(a["grp"]) < int(b["grp"])
		if int(a["lv"]) != int(b["lv"]):
			return int(a["lv"]) < int(b["lv"])
		return int(a["idx"]) < int(b["idx"])
	)
	return items


func _get_sorted_zukan_books() -> Array:
	var items: Array = []
	for i in range(Data.books_list.size()):
		var b: Dictionary = Data.books_list[i]
		var mg: Dictionary = _zukan_map_group(str(b.get("map", "")))
		items.append({"book": b, "midx": int(mg["idx"]), "cat": str(mg["cat"]), "no": int(b.get("no", i + 1)), "idx": i})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["midx"]) != int(b["midx"]):
			return int(a["midx"]) < int(b["midx"])
		return int(a["no"]) < int(b["no"])
	)
	return items


func _get_sorted_zukan_oddities() -> Array:
	var items: Array = []
	for i in range(Data.oddities_list.size()):
		var o: Dictionary = Data.oddities_list[i]
		var mg: Dictionary = _zukan_map_group(str(o.get("map", "")))
		items.append({"odd": o, "midx": int(mg["idx"]), "cat": str(mg["cat"]), "idx": i})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["midx"]) != int(b["midx"]):
			return int(a["midx"]) < int(b["midx"])
		return int(a["idx"]) < int(b["idx"])
	)
	return items


func _render_zukan_tab() -> void:
	if bool(Game.get_flag("game_cleared")) or bool(Game.get_flag("final_done")) or bool(Game.get_flag("ch4_boss_done")):
		Game.zukan_enemies_defeated["b_yaldabaoth"] = true
	zukan_sub = clampi(zukan_sub, 0, ZUKAN_SUBS.size() - 1)
	var sub_title = ("＜ %s ＞" if _is_touch_menu() else "＜ %s ＞（←→ で きりかえ）") % ZUKAN_SUBS[zukan_sub]
	var head = Label.new()
	head.text = sub_title
	head.add_theme_color_override("font_color", Color(0.95, 0.85, 0.56))
	head.add_theme_font_size_override("font_size", 10)
	left_vbox.add_child(head)

	match zukan_sub:
		0: # ぞうぶつろく (章順・ボス分類整理済み)
			var elist: Array = _get_sorted_zukan_enemies()
			cursor = clampi(cursor, 0, maxi(0, elist.size() - 1))
			var seen_cnt: int = 0
			var last_ecat: String = ""
			for i in range(elist.size()):
				var entry: Dictionary = elist[i]
				var e: Dictionary = entry["enemy"]
				var ecat: String = str(entry["cat"])
				if ecat != last_ecat:
					_add_section_header(ecat)
					last_ecat = ecat
				var seen = Game.zukan_enemies_defeated.has(e["id"])
				if seen:
					seen_cnt += 1
				var ci = i
				_add_row("%03d. %s" % [i + 1, e["name"] if seen else "？？？"], i == cursor, func():
					cursor = ci
					_refresh()
				)
			if cursor < elist.size():
				var cur_entry: Dictionary = elist[cursor]
				var cur_e: Dictionary = cur_entry["enemy"]
				if right_scroll != null:
					right_scroll.scroll_vertical = 0
				if Game.zukan_enemies_defeated.has(cur_e["id"]):
					var eid_str: String = str(cur_e["id"])
					var is_boss_art: bool = eid_str.begins_with("b_")
					_set_right_art("res://art/enemies/ene_%s.png" % eid_str, Vector2(140, 140) if is_boss_art else Vector2(116, 116))
					var scanned = Game.zukan_enemies_scanned.has(cur_e["id"])
					var mat = str(cur_e.get("look", "")) if scanned else "（みつめる で ざいりょうが わかる）"
					right_label.text = "【%s】(%d／%d 撃破)\n分類：%s\n属性:%s  いのち:%d\nくせ：%s\nつぶやき：「%s」\nコラージュ材料：%s" % [
						cur_e["name"], seen_cnt, elist.size(), str(cur_entry["cat"]),
						Data.get_element_name(cur_e["element"]), cur_e["hp"],
						str(cur_e.get("habit", "")), str(cur_e.get("mutter", "")), mat
					]
				else:
					right_label.text = "まだ たおして いない 被造物。\n分類：%s（現在 %d／%d 撃破）" % [str(cur_entry["cat"]), seen_cnt, elist.size()]
		1: # じゅうにんろく
			var met = Game.zukan_npcs_met.keys()
			met.sort()
			if met.size() >= 41:
				met.append("みっつの目")
			if met.is_empty():
				_add_row("（まだ だれとも はなしていない）", true)
				right_label.text = "住人に はなしかけると ここに のる。"
				return
			cursor = clampi(cursor, 0, met.size() - 1)
			for i in range(met.size()):
				var ci = i
				_add_row("%02d. %s" % [i + 1, str(met[i])], i == cursor, func():
					cursor = ci
					_refresh()
				)
			var nm: String = str(met[cursor])
			if nm == "みっつの目":
				right_label.text = "" # Intentionally blank per spec!
			else:
				right_label.text = "【%s】（出会った住人：%d人）\n%s" % [nm, met.size(), str(Data.dialogue.get("npc_repeat_lines", {}).get(nm, "すなのよの 住人。"))]
		2: # わざのしょ (仲間別・かんじょう／うた順)
			var slist: Array = _get_sorted_zukan_skills()
			cursor = clampi(cursor, 0, maxi(0, slist.size() - 1))
			var got_cnt: int = 0
			var last_scat: String = ""
			for i in range(slist.size()):
				var sentry: Dictionary = slist[i]
				var sk: Dictionary = sentry["skill"]
				var scat: String = str(sentry["cat"])
				if scat != last_scat:
					_add_section_header(scat)
					last_scat = scat
				var got = Game.zukan_skills_learned.has(sk["id"])
				if got:
					got_cnt += 1
				var ci = i
				_add_row("%03d. %s" % [i + 1, sk["name"] if got else "？？？"], i == cursor, func():
					cursor = ci
					_refresh()
				)
			if cursor < slist.size():
				var cur_s: Dictionary = slist[cursor]
				var csk: Dictionary = cur_s["skill"]
				if Game.zukan_skills_learned.has(csk["id"]):
					right_label.text = "【%s】(%d／%d 習得)\n分類：%s\n%s\n\n語り：%s" % [
						csk["name"], got_cnt, slist.size(), str(cur_s["cat"]), str(csk.get("desc", "")), str(csk.get("lore", ""))
					]
				else:
					right_label.text = "まだ おぼえて いない わざ。\n分類：%s（現在 %d／%d 習得）" % [str(cur_s["cat"]), got_cnt, slist.size()]
		3: # やおやの帳面
			var keys = Game.zukan_shop_eaten.keys()
			keys.sort()
			if keys.is_empty():
				_add_row("（まだ なにも たべていない）", true)
				right_label.text = "たべものを ついばむと ひとことが きろく される。"
				return
			cursor = clampi(cursor, 0, keys.size() - 1)
			for i in range(keys.size()):
				var ci = i
				_add_row("%02d. %s" % [i + 1, Game.get_item_display_name(keys[i])], i == cursor, func():
					cursor = ci
					_refresh()
				)
			right_label.text = "【%s】（記録：%d種）\n「%s」" % [Game.get_item_display_name(keys[cursor]), keys.size(), str(Game.zukan_shop_eaten[keys[cursor]])]
		4: # ほんだな (章・マップ順)
			var blist: Array = _get_sorted_zukan_books()
			cursor = clampi(cursor, 0, maxi(0, blist.size() - 1))
			var last_bcat: String = ""
			for i in range(blist.size()):
				var bentry: Dictionary = blist[i]
				var b: Dictionary = bentry["book"]
				var bcat: String = str(bentry["cat"])
				if bcat != last_bcat:
					_add_section_header(bcat)
					last_bcat = bcat
				var read: bool = bool(Game.get_flag(str(b["flag"])))
				var ci = i
				_add_row("%02d. %s" % [i + 1, b["title"] if read else "？？？"], i == cursor, func():
					cursor = ci
					if read:
						_open_book_from_menu(b["id"])
				)
			if cursor < blist.size():
				var cb_entry: Dictionary = blist[cursor]
				var cb: Dictionary = cb_entry["book"]
				if Game.get_flag(str(cb["flag"])):
					right_label.text = "『%s』(%d／%d 冊)\n分類：%s\nかいた もの：%s\nばしょ：%s\n\n%s\n\n（Z で よみなおす）" % [
						cb["title"], Game.get_book_count(), blist.size(), str(cb_entry["cat"]),
						str(cb.get("author", "")), str(cb.get("place", "")), str(cb.get("summary", ""))
					]
				else:
					right_label.text = "まだ よんで いない 本。\n分類：%s（現在 %d／%d 冊）" % [str(cb_entry["cat"]), Game.get_book_count(), blist.size()]
		5: # ふしぎ図鑑 (章・マップ順)
			var olist: Array = _get_sorted_zukan_oddities()
			var omax = olist.size()
			cursor = clampi(cursor, 0, maxi(0, omax - 1))
			var last_ocat: String = ""
			for i in range(omax):
				var oentry: Dictionary = olist[i]
				var o: Dictionary = oentry["odd"]
				var ocat: String = str(oentry["cat"])
				if ocat != last_ocat:
					_add_section_header(ocat)
					last_ocat = ocat
				var found = Game.is_oddity_found(str(o["id"]))
				var ci = i
				_add_row("%02d. %s" % [i + 1, str(o["name"]) if found else "？？？"], i == cursor, func():
					cursor = ci
					_refresh()
				)
			if cursor < omax:
				var co_entry: Dictionary = olist[cursor]
				var co: Dictionary = co_entry["odd"]
				var m_nm = SaveManager.get_map_display_name(str(co.get("map", "")))
				if right_scroll != null:
					right_scroll.scroll_vertical = 0
				if Game.is_oddity_found(str(co["id"])):
					_set_right_art("res://art/oddities/%s.png" % str(co["id"]), Vector2(76, 76))
					var ztxt = str(co.get("zukan_text", ""))
					if ztxt == "":
						ztxt = "%s\n\n%s" % [str(co.get("text_1", "")), str(co.get("text_2_on", ""))]
					right_label.text = "【%s】(%d／%d 発見)　※ホイール／PgUp・PgDnでスクロール\n分類：%s ／ ばしょ：%s\n\n%s\n\n────────────\n報酬：5個(80びろびろ) / 10個(すなつぶ) / 19個(ふしぎの眼) / 30個(すなつぶ×2) / %d個(全制覇祝福)" % [
						co["name"], Game.get_oddity_found_count(), omax, str(co_entry["cat"]), m_nm, ztxt, omax
					]
				else:
					right_label.text = "まだ みつけて いない ふしぎ。\n分類：%s\nヒント：%s の どこかにある（現在 %d／%d）\n\n報酬：5個(80びろびろ) / 10個(すなつぶ) / 19個(ふしぎの眼) / 30個(すなつぶ×2) / %d個(全制覇祝福)" % [
						str(co_entry["cat"]), m_nm, Game.get_oddity_found_count(), omax, omax
					]
		6: # やりこみ達成率
			var comp = Game.get_completion_summary()
			var sign_cur: int = Game.get_sign_count()
			var sign_max: int = Data.nonsense_signs_list.size()
			var cat_defs: Array = [
				{"cat": "summary", "name": "総合達成率：%.1f%%" % float(comp["pct"]), "cur": 0, "max": 0},
				{"cat": "babes", "name": "なみだのみどりご", "cur": int(comp["babes"]), "max": 12},
				{"cat": "poems", "name": "よげんのしょ（詩句）", "cur": int(comp["poems"]), "max": Data.poem_lines_list.size()},
				{"cat": "books", "name": "ほんだな（本）", "cur": int(comp["books"]), "max": int(comp.get("books_max", 33))},
				{"cat": "enemies", "name": "ぞうぶつろく（敵）", "cur": int(comp["enemies"]), "max": int(comp.get("enemies_max", 68))},
				{"cat": "oddities", "name": "ふしぎ図鑑（奇物）", "cur": int(comp["oddities"]), "max": int(comp.get("oddities_max", 40))},
				{"cat": "equips", "name": "概念（装備）", "cur": int(comp["equips"]), "max": int(comp["equips_max"])},
				{"cat": "signs", "name": "意味のない看板", "cur": sign_cur, "max": sign_max},
				{"cat": "subs", "name": "たのみごと", "cur": int(comp["subs"]), "max": int(comp.get("subs_max", 25))},
				{"cat": "trials", "name": "とりのすの試練（真ボス・連戦）", "cur": int(comp["trials"]), "max": int(comp.get("trials_max", 15))},
			]
			cursor = clampi(cursor, 0, cat_defs.size() - 1)
			for i in range(cat_defs.size()):
				var cd: Dictionary = cat_defs[i]
				var row_lbl: String = str(cd["name"])
				if str(cd["cat"]) != "summary":
					var cc: int = int(cd["cur"])
					var cm: int = int(cd["max"])
					var badge: String = ""
					if cm > 0 and cc >= cm:
						badge = " ★完"
					elif cm > 0 and cc * 10 >= cm * 9:
						badge = " [90%ヒント!]"
					row_lbl = "%s：%d／%d%s" % [str(cd["name"]), cc, cm, badge]
				var ci = i
				_add_row(row_lbl, i == cursor, func():
					cursor = ci
					_refresh()
				)
			var sel_cd: Dictionary = cat_defs[cursor]
			if str(sel_cd["cat"]) == "summary":
				var hm_txt = "ON（敵強化・報酬1.5倍）" if bool(Game.settings.get("hard_mode", false)) else "OFF（ふつう）"
				var ng_txt = "%d周目" % (Game.ng_plus_cycle + 1)
				right_label.text = "【スナノヨ やりこみ記録】\n総合達成率：%.1f%%\n周回：%s\nてごわいせかい：%s\nバベルの塔 最高到達：%s\n　ひろった ことば（のべ）：%d　名を きざんだ 階：%d　見た 窓：%d\n　つくった 文：%d種　鏡の こまどりに 勝った：%d回\n刻印れんが：ひろった数 %d　いちばんの つよさ %d　バベル級 %dこ\n\n■ 90%%達成・残り場所ガイド\n各項目を 9割（90%%）以上 集めると、その項目を選んだときに 残りの未収集アイテムの 正確な場所・座標が すべて表示されます！\n\n■ とりのすの試練\nとりのす から 全26体の真ボスや「四つの手の連戦」に 挑めます。" % [
					float(comp["pct"]), ng_txt, hm_txt, ("%d階（番人 %d体 撃破）" % [int(Game.get_flag("babel_best", 0)), int(Game.get_flag("babel_bosses_beaten", 0))]) if int(Game.get_flag("babel_best", 0)) > 0 else "まだ のぼっていない",
					int(Game.get_flag("babel_words_total", 0)), (Game.get_flag("babel_names", []) as Array).size(), (Game.get_flag("babel_windows", {}) as Dictionary).size(),
					(Game.get_flag("babel_sentences_made", {}) as Dictionary).size(), int(Game.get_flag("babel_mirror_won", 0)),
					int(Game.get_flag("brick_found_total", 0)), int(Game.get_flag("brick_best_score", 0)), int(Game.get_flag("brick_babel_found", 0))
				]
			else:
				var sc_cur: int = int(sel_cd["cur"])
				var sc_max: int = int(sel_cd["max"])
				var pct_cat: float = (float(sc_cur) / float(maxi(1, sc_max))) * 100.0
				var req_90: int = int(ceil(float(sc_max) * 0.9))
				if sc_cur >= sc_max:
					right_label.text = "【%s】%d／%d（100%%）\n\n★ 完全コンプリート達成！おめでとうございます！" % [str(sel_cd["name"]), sc_cur, sc_max]
				elif sc_cur * 10 >= sc_max * 9:
					var hints: Array = Game.get_remaining_hints(str(sel_cd["cat"]))
					var body_h: String = "\n".join(hints) if hints.size() > 0 else "（残り項目なし）"
					right_label.text = "【%s】%d／%d（%.1f%%）\n★ 90%%達成ボーナス：残りの場所ガイド解放！\n（※ホイール・▲▼・PgUp/PgDnでスクロール）\n\n%s" % [
						str(sel_cd["name"]), sc_cur, sc_max, pct_cat, body_h
					]
				else:
					var need_more: int = maxi(1, req_90 - sc_cur)
					right_label.text = "【%s】%d／%d（%.1f%%）\n\n90%%（%d個）以上 集めると、残りの 未収集アイテムが どこにあるか 正確な場所・座標が 表示されます。\n（あと %d個で 残り場所ガイド解放！）" % [
						str(sel_cd["name"]), sc_cur, sc_max, pct_cat, req_90, need_more
					]


func _open_book_from_menu(book_id: String) -> void:
	var bscene: PackedScene = load("res://scenes/ui/book_reader.tscn")
	_book_reader = bscene.instantiate()
	add_child(_book_reader)
	_book_reader.open_book(book_id)
	await _book_reader.closed
	_book_reader.queue_free()
	_book_reader = null
	_refresh()


# --- TAB 7: きおく ---
func _render_save_tab() -> void:
	if sub_mode == "save_confirm":
		cursor = clampi(cursor, 0, 1)
		_add_row("はい（うわがき する）", cursor == 0, func(): _do_save(pending_save_slot))
		_add_row("いいえ", cursor == 1, func():
			sub_mode = ""
			cursor = pending_save_slot - 1
			_refresh()
		)
		right_label.text = "きおく %d に うわがき しますか？" % pending_save_slot
		return

	cursor = clampi(cursor, 0, 2)
	for s in [1, 2, 3]:
		var meta = SaveManager.load_slot_meta(s)
		var txt = "きおく %d：あき" % s
		if not meta.is_empty():
			txt = "きおく %d：%s  %s  Lv%d" % [s, meta["hero_name"], SaveManager.get_map_display_name(meta["map_id"]), meta["lv"]]
		var cs = s
		_add_row(txt, (s - 1) == cursor, func():
			pending_save_slot = cs
			if SaveManager.has_slot(cs):
				sub_mode = "save_confirm"
				cursor = 0
				_refresh()
			else:
				_do_save(cs)
		)
	right_label.text = "いまの きおくを のこす わくを えらんで ください。"


func _do_save(slot: int) -> void:
	SaveManager.save_slot(slot)
	status_msg.text = "きおくした。（きおく %d）" % slot
	sub_mode = ""
	cursor = slot - 1
	_refresh()


var debug_story_stage: int = 1


# --- TAB 8: ことわり ---
func _render_settings_tab() -> void:
	if sub_mode == "debug":
		var no_enc: bool = bool(Game.settings.get("debug_no_encounter", false))
		var cur_lv: int = int(Game.party[0]["lv"]) if Game.party.size() > 0 else 1
		var lv_cap: int = int(Data.battle_constants.get("level_cap", 60))
		var stage_names: Array = [
			"序章（はこにわ）",
			"第1章開始（プロレ加入）",
			"第1章クリア（第2章へ）",
			"第2章クリア（第3章・なめくじ加入）",
			"第3章クリア（終章・神加入）",
			"終章・ヤルダバオト解放（鳥籠の敵7種済）",
			"本編クリア（外伝・砂粒の底解放）",
			"全イベント・全マップ・全ボス解放",
		]
		debug_story_stage = clampi(debug_story_stage, 0, stage_names.size() - 1)
		var dbg_rows: Array = [
			"敵エンカウント：%s" % ("OFF（出ない）" if no_enc else "通常（出る）"),
			"パーティLv：+1（現在 Lv%d / %d）" % [cur_lv, lv_cap],
			"パーティLv：+5",
			"パーティLv：-1",
			"パーティLv：60（最大）にする",
			"ストーリー進行度選択（←→）：%s" % str(stage_names[debug_story_stage]),
			"▶ 選択中のストーリー進行度を 適用する",
			"パーティ全回復（HP全快・異常解除・いかり0）",
			"びろびろ +10000 ＆ すなつぶ +10",
			"全仲間を加入（プロレ・なめくじ・神）",
			"全概念（装備）を解放",
			"全マップ移動（とりのすワープ）を解放",
			"全本・全図鑑・全ボス試練を解放",
			"デバッグモードを OFF にする",
		]
		cursor = clampi(cursor, 0, dbg_rows.size() - 1)
		for i in range(dbg_rows.size()):
			var ci: int = i
			_add_row(dbg_rows[i], i == cursor, func():
				cursor = ci
				match ci:
					0:
						Game.settings["debug_no_encounter"] = not bool(Game.settings.get("debug_no_encounter", false))
						SaveManager.save_settings()
						status_msg.text = "エンカウントを %s にしました。" % ("OFF" if bool(Game.settings["debug_no_encounter"]) else "通常")
					1:
						var nl = Game.debug_set_party_level(cur_lv + 1)
						status_msg.text = "全員のレベルを Lv%d に変更しました。" % nl
					2:
						var nl2 = Game.debug_set_party_level(cur_lv + 5)
						status_msg.text = "全員のレベルを Lv%d に変更しました。" % nl2
					3:
						var nl3 = Game.debug_set_party_level(cur_lv - 1)
						status_msg.text = "全員のレベルを Lv%d に変更しました。" % nl3
					4:
						var nl4 = Game.debug_set_party_level(lv_cap)
						status_msg.text = "全員のレベルを最大（Lv%d）にしました。" % nl4
					5:
						debug_story_stage = (debug_story_stage + 1) % stage_names.size()
						status_msg.text = "進行度候補：%s（下の「適用する」で反映）" % str(stage_names[debug_story_stage])
					6:
						var applied = Game.debug_apply_story_stage(debug_story_stage)
						status_msg.text = "進行度を「%s」へ適用しました！" % applied
					7:
						StatsCompat.heal_party_full(true)
						Game.rage = 0
						Game.rou_rage = 0
						status_msg.text = "パーティを全回復し、いかりを0にしました。"
					8:
						Game.birobiro += 10000
						Game.unspent_sand_grains += 10
						status_msg.text = "びろびろ +10000・すなつぶ +10 を付与しました。"
					9:
						Game.debug_recruit_all_party()
						status_msg.text = "プロレ・なめくじ・神 を全員仲間にしました。"
					10:
						Game.debug_unlock_all_equips()
						status_msg.text = "すべての概念（装備）を解放しました。"
					11:
						Game.debug_unlock_all_maps()
						status_msg.text = "全21マップへの「とりのすワープ」を解放しました。"
					12:
						Game.debug_unlock_all_zukan_and_books()
						for tr in JUKEBOX_TRACKS:
							_mark_bgm_heard_safe(str(tr[0]), false)
						SaveManager.save_settings()
						status_msg.text = "全本・全図鑑・全ボス再戦・おんがくしつ全曲を解放しました。"
					13:
						Game.settings["debug_mode"] = false
						Game.settings["debug_no_encounter"] = false
						SaveManager.save_settings()
						sub_mode = ""
						cursor = 0
						status_msg.text = "デバッグモードを OFF にしました。"
				AudioManager.play_se("se_ok")
				_refresh()
			)
		right_label.text = "【★ デバッグメニュー】\nはこにわの ふうせん（1776）で解放された開発・検証用メニューです。\n\n・敵エンカウント ON/OFF\n・パーティLv 自由変更（Lv1〜Lv60）\n・ストーリー進行度の一括切替（仲間・章・ボスフラグ同期）\n・全回復 / びろびろ＆すなつぶ付与 / 全概念・全マップ・全図鑑解放\n\n（※「← もどる／とじる」または X で ことわりへ戻ります）"
		return

	var sp_names = ["おそい", "ふつう", "はやい"]
	var sc: int = int(Game.settings["window_scale"])
	var sc_lbl = "ぜんがめん" if sc == 0 else ("960×540" if sc == 1 else ("1280×720(HD)" if sc == 2 else "1920×1080(FHD)"))
	var hm_lbl = "ON（敵強化・報酬1.5倍）" if bool(Game.settings.get("hard_mode", false)) else "OFF（ふつう）"
	var ab_lbl = "ON（かんじょう・うたう自動）" if bool(Game.settings.get("auto_battle", false)) else "OFF（手動）"
	if not _is_auto_battle_open():
		ab_lbl = "？？？（まだ えらべない）"
	var tm_val = str(Game.settings.get("touch_mode", "auto"))
	var tm_lbl = "自動（タッチ検知）" if tm_val == "auto" else ("常にON（マウスでも試用可）" if tm_val == "on" else "OFF")
	var bm_val = str(Game.settings.get("battle_bgm_mode", "battle"))
	var bm_lbl = "戦闘BGM" if bm_val == "battle" else ("ボスのみ戦闘BGM" if bm_val == "boss_only" else "フィールドBGMのまま")
	var bs_lbl = "2倍速（テンポUP）" if int(Game.settings.get("battle_speed", 1)) >= 2 else "ふつう（1x）"
	var ad_lbl = "ON（常時かけあし）" if bool(Game.settings.get("auto_dash", false)) else "OFF"
	var lb_lbl = "ON（戦闘強化あり）" if GachaSystem.is_lb_buff_enabled() else "OFF（見た目＆オーラのみ）"
	var kb: Dictionary = Game.settings["keybinds"]
	var rows = [
		"おんがくの おおきさ：%d%%" % int(round(float(Game.settings["bgm_volume"]) * 100.0)),
		"こうかおんの おおきさ：%d%%" % int(round(float(Game.settings["se_volume"]) * 100.0)),
		"もじの はやさ：%s" % sp_names[clampi(int(Game.settings["text_speed"]), 0, 2)],
		"がめんの おおきさ：%s" % sc_lbl,
		"てごわい せかい：%s" % hm_lbl,
		"おまかせ あらがい：%s" % ab_lbl,
		"じゆうないどう：%s" % tm_lbl,
		"戦闘時のBGM：%s" % bm_lbl,
		"戦闘スピード：%s" % bs_lbl,
		"じどうダッシュ：%s" % ad_lbl,
		"衣装の凸バフ：%s" % lb_lbl,
	]
	if not _is_touch_menu():
		rows.append("キー：しらべる（%s）" % OS.get_keycode_string(int(kb["ok"])))
		rows.append("キー：キャンセル（%s）" % OS.get_keycode_string(int(kb["cancel"])))
		rows.append("キー：とぶ（%s）" % OS.get_keycode_string(int(kb["jump"])))
		rows.append("キー：まなざし（%s）" % OS.get_keycode_string(int(kb["gaze"])))
		rows.append("キー：はしる（%s）" % OS.get_keycode_string(int(kb["dash"])))
	if bool(Game.settings.get("debug_mode", false)):
		rows.append("★ デバッグメニューを開く")
	cursor = clampi(cursor, 0, rows.size() - 1)
	for i in range(rows.size()):
		var ci = i
		var row_txt: String = str(rows[i])
		_add_row(row_txt, i == cursor, func():
			cursor = ci
			if row_txt.begins_with("★ デバッグ"):
				sub_mode = "debug"
				cursor = 0
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 4:
				Game.settings["hard_mode"] = not bool(Game.settings.get("hard_mode", false))
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 5:
				if not _is_auto_battle_open():
					AudioManager.play_se("se_cancel")
					return
				Game.settings["auto_battle"] = not bool(Game.settings.get("auto_battle", false))
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 6:
				var tm_order = ["auto", "on", "off"]
				var t_idx = tm_order.find(str(Game.settings.get("touch_mode", "auto")))
				Game.settings["touch_mode"] = tm_order[(t_idx + 1) % tm_order.size()]
				SaveManager.save_settings()
				Game.state_changed.emit()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 7:
				var bm_order = ["battle", "boss_only", "field"]
				var b_idx = bm_order.find(str(Game.settings.get("battle_bgm_mode", "battle")))
				Game.settings["battle_bgm_mode"] = bm_order[(b_idx + 1) % bm_order.size()]
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 8:
				Game.settings["battle_speed"] = 2 if int(Game.settings.get("battle_speed", 1)) < 2 else 1
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 9:
				Game.settings["auto_dash"] = not bool(Game.settings.get("auto_dash", false))
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci == 10:
				Game.settings["lb_buff_enabled"] = not GachaSystem.is_lb_buff_enabled()
				SaveManager.save_settings()
				AudioManager.play_se("se_ok")
				_refresh()
			elif ci >= 11 and ci <= 15 and not _is_touch_menu():
				_start_rebind(ci)
		)
	if sub_mode == "rebind":
		right_label.text = "あたらしい キーを おして ください……\n（Enter と Esc は いつでも つかえます）"
	elif _is_touch_menu():
		right_label.text = "項目をタップして あたいを かえる。\n「衣装の凸バフ」を OFF にすると、衣装や完凸オーラの見た目は残したまま戦闘強化だけ無効にできます（本編の緊張感を保ちたい方向け）。\n「戦闘スピード」を 2倍速 にすると、戦闘の演出・メッセージが軽快になります（戦闘中の右上ボタンでも切替可）。\n「じどうダッシュ」ONで常にかけあし、「てごわい せかい」ONで敵強化＆報酬1.5倍。\n所持かのうせい：%d個（野の花の草原『運命の選択』の『うんめい』で孵化できます）" % GachaSystem.orbs()
	else:
		right_label.text = "←→ で あたいを かえる。\n「衣装の凸バフ」を OFF にすると、衣装や完凸オーラの見た目は残したまま戦闘強化だけ無効にできます（本編の緊張感を保ちたい方向け）。\n「戦闘スピード」を 2倍速 にすると、戦闘の演出・メッセージが軽快になります（戦闘中の右上ボタンでも切替可）。\n「じどうダッシュ」ONで常時かけあし、「おまかせ あらがい」ONで自動戦闘、「てごわい せかい」ONで敵強化＆報酬1.5倍。\n所持かのうせい：%d個（野の花の草原『運命の選択』の『うんめい』で孵化できます）" % GachaSystem.orbs()


func _start_rebind(row_i: int) -> void:
	var acts = ["ok", "cancel", "jump", "gaze", "dash"]
	pending_rebind_action = acts[row_i - 11]
	sub_mode = "rebind"
	_refresh()


# --- TAB 9: おわる ---
func _render_quit_tab() -> void:
	if sub_mode == "title_confirm":
		cursor = clampi(cursor, 0, 1)
		_add_row("はい（タイトルへ もどる）", cursor == 0, func():
			SaveManager.save_settings()
			Game.in_menu = false
			get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
		)
		_add_row("いいえ", cursor == 1, func():
			sub_mode = ""
			cursor = 0
			_refresh()
		)
		right_label.text = "タイトル画面へ もどりますか？\n（きおく していない しんこうは きえます）"
		return
	if sub_mode == "quit_confirm":
		cursor = clampi(cursor, 0, 1)
		_add_row("はい（ゲームを おわる）", cursor == 0, func():
			SaveManager.save_settings()
			get_tree().quit()
		)
		_add_row("いいえ", cursor == 1, func():
			sub_mode = ""
			cursor = 1
			_refresh()
		)
		right_label.text = "ゲームを しゅうりょう しますか？\n（きおく していない しんこうは きえます）"
		return

	cursor = clampi(cursor, 0, 1)
	_add_row("タイトルへ もどる", cursor == 0, func():
		sub_mode = "title_confirm"
		cursor = 1
		AudioManager.play_se("se_ok")
		_refresh()
	)
	_add_row("ゲームを おわる", cursor == 1, func():
		sub_mode = "quit_confirm"
		cursor = 1
		AudioManager.play_se("se_ok")
		_refresh()
	)
	right_label.text = "タイトル画面へ もどるか、ゲームを しゅうりょう できます。\n（おわる まえに「きおく」タブで セーブしておくのを おすすめします）"


func _input(event: InputEvent) -> void:
	if _book_reader != null:
		return
	if sub_mode == "" and right_scroll != null and event is InputEventKey and event.pressed:
		if event.keycode == KEY_PAGEDOWN:
			right_scroll.scroll_vertical += 72
			if get_viewport():
				get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_PAGEUP:
			right_scroll.scroll_vertical = maxi(0, right_scroll.scroll_vertical - 72)
			if get_viewport():
				get_viewport().set_input_as_handled()
			return
	if sub_mode == "rebind" and event is InputEventKey and event.pressed and not event.echo:
		Game.settings["keybinds"][pending_rebind_action] = int(event.keycode)
		Game.apply_settings()
		SaveManager.save_settings()
		sub_mode = ""
		status_msg.text = "キーを へんこう しました。"
		AudioManager.play_se("se_ok")
		if get_viewport():
			get_viewport().set_input_as_handled()
		_refresh()


var _open_guard: float = 0.14


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta
		return
	if _book_reader != null or sub_mode == "rebind":
		return
	if Input.is_action_just_pressed("cancel"):
		if sub_mode != "":
			AudioManager.play_se("se_cancel")
			if sub_mode == "jukebox":
				_restore_field_bgm()
			sub_mode = ""
			cursor = 0
			_refresh()
		else:
			_restore_field_bgm()
			AudioManager.play_se("se_menu_close")
			SaveManager.save_settings()
			closed.emit()
		return
	if sub_mode == "":
		if Input.is_action_just_pressed("tab_prev"):
			tab_idx = (tab_idx - 1 + TABS.size()) % TABS.size()
			cursor = 0
			status_msg.text = ""
			AudioManager.play_se("se_tab")
			_refresh()
			return
		if Input.is_action_just_pressed("tab_next"):
			tab_idx = (tab_idx + 1) % TABS.size()
			cursor = 0
			status_msg.text = ""
			AudioManager.play_se("se_tab")
			_refresh()
			return

	if Input.is_action_just_pressed("move_up"):
		if tab_idx == 0 and sub_mode == "":
			member_idx = (member_idx - 1 + Game.party.size()) % Game.party.size()
		else:
			cursor = maxi(0, cursor - 1)
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("move_down"):
		if tab_idx == 0 and sub_mode == "":
			member_idx = (member_idx + 1) % Game.party.size()
		else:
			cursor += 1
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("move_left"):
		_handle_left_right(-1)
	elif Input.is_action_just_pressed("move_right"):
		_handle_left_right(1)
	elif Input.is_action_just_pressed("ok"):
		_handle_ok()


func _handle_left_right(d: int) -> void:
	AudioManager.play_se("se_cursor")
	if tab_idx in [1, 3] and sub_mode == "":
		member_idx = (member_idx + d + Game.party.size()) % Game.party.size()
		cursor = 0
	elif tab_idx == 7:
		zukan_sub = (zukan_sub + d + ZUKAN_SUBS.size()) % ZUKAN_SUBS.size()
		cursor = 0
	elif tab_idx == 9 and sub_mode == "debug":
		if cursor == 5:
			debug_story_stage = (debug_story_stage + d + 8) % 8
		elif cursor == 1:
			var cur_lv: int = int(Game.party[0]["lv"]) if Game.party.size() > 0 else 1
			Game.debug_set_party_level(cur_lv + d)
	elif tab_idx == 9 and sub_mode == "":
		match cursor:
			0: Game.settings["bgm_volume"] = clampf(float(Game.settings["bgm_volume"]) + d * 0.1, 0.0, 1.0)
			1: Game.settings["se_volume"] = clampf(float(Game.settings["se_volume"]) + d * 0.1, 0.0, 1.0)
			2: Game.settings["text_speed"] = clampi(int(Game.settings["text_speed"]) + d, 0, 2)
			3:
				var order = [1, 2, 3, 0]
				var cur = order.find(int(Game.settings["window_scale"]))
				Game.settings["window_scale"] = order[(cur + d + order.size()) % order.size()]
			4:
				Game.settings["hard_mode"] = not bool(Game.settings.get("hard_mode", false))
			5:
				if _is_auto_battle_open():
					Game.settings["auto_battle"] = not bool(Game.settings.get("auto_battle", false))
			6:
				var tm_order = ["auto", "on", "off"]
				var t_idx = tm_order.find(str(Game.settings.get("touch_mode", "auto")))
				Game.settings["touch_mode"] = tm_order[(t_idx + d + tm_order.size()) % tm_order.size()]
				Game.state_changed.emit()
			7:
				var bm_order = ["battle", "boss_only", "field"]
				var b_idx = bm_order.find(str(Game.settings.get("battle_bgm_mode", "battle")))
				Game.settings["battle_bgm_mode"] = bm_order[(b_idx + d + bm_order.size()) % bm_order.size()]
			8:
				Game.settings["battle_speed"] = 2 if int(Game.settings.get("battle_speed", 1)) < 2 else 1
			9:
				Game.settings["auto_dash"] = not bool(Game.settings.get("auto_dash", false))
			10:
				Game.settings["lb_buff_enabled"] = not GachaSystem.is_lb_buff_enabled()
		Game.apply_settings()
	_refresh()


func _handle_ok() -> void:
	if tab_idx == 0 and sub_mode == "" and Game.unspent_sand_grains > 0:
		sub_mode = "sand_stat"
		cursor = 0
		AudioManager.play_se("se_ok")
		_refresh()
		return
	var btns: Array = []
	for c in left_vbox.get_children():
		if c is Button:
			btns.append(c)
	if cursor >= 0 and cursor < btns.size():
		(btns[cursor] as Button).pressed.emit()
