extends Control

## Title Screen: うまれる / おもいだす / ことわり
## Full keyboard/gamepad navigation (no mouse required on PC) + touch buttons on Android.

const TexLoader = preload("res://scripts/systems/tex_loader.gd")

var mode: String = "main" # "main", "load", "settings"
var cursor: int = 0
var load_slots: Array = []
var settings_cursor: int = 0

var bg: TextureRect
var title_lbl: Label
var sub_lbl: Label
var menu_box: VBoxContainer
var sub_panel: PanelContainer
var sub_vbox: VBoxContainer
var hint_lbl: Label
var update_lbl: Label


func _ready() -> void:
	# Android v.1.0.2 本体は project.godot が title.tscn 直起動だったため、
	# 起動初回だけ TK ロゴ画面（logo_splash.tscn）を挟んで表示する
	if get_tree() != null and not get_tree().has_meta("_tk_logo_shown"):
		get_tree().set_meta("_tk_logo_shown", true)
		if ResourceLoader.exists("res://scenes/title/logo_splash.tscn") and TexLoader.has_tex("res://art/ui/logo_tk.png"):
			get_tree().call_deferred("change_scene_to_file", "res://scenes/title/logo_splash.tscn")
			return
	AudioManager.play_bgm("bgm_title")
	_build_ui()
	_refresh_menu()
	UpdateManager.status_changed.connect(_on_update_status)
	UpdateManager.update_finished.connect(_on_update_finished)
	# 起動時に自動で最新データを確認・更新する（手動の「データこうしん」でも再確認可能）
	if not UpdateManager.has_checked_once and not UpdateManager.is_updating:
		UpdateManager.check_and_update()
	if UpdateManager.last_status != "":
		_on_update_status(UpdateManager.last_status)
	else:
		_on_update_status("最新データを自動で 確認中…")


func _exit_tree() -> void:
	if UpdateManager.status_changed.is_connected(_on_update_status):
		UpdateManager.status_changed.disconnect(_on_update_status)
	if UpdateManager.update_finished.is_connected(_on_update_finished):
		UpdateManager.update_finished.disconnect(_on_update_finished)


func _on_update_status(txt: String) -> void:
	if update_lbl:
		update_lbl.text = txt


func _on_update_finished(updated_count: int, ok: bool, msg: String) -> void:
	if updated_count > 0 and ok:
		TexLoader.clear_cache()
		if bg != null and TexLoader.has_tex("res://art/backgrounds/bg_title_beni_hourglass.jpg"):
			bg.texture = TexLoader.load_tex("res://art/backgrounds/bg_title_beni_hourglass.jpg")
	if update_lbl:
		update_lbl.text = msg
		if updated_count > 0 and ok:
			update_lbl.add_theme_color_override("font_color", Color(0.65, 1.0, 0.72))
		elif ok:
			update_lbl.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
		else:
			update_lbl.add_theme_color_override("font_color", Color(0.86, 0.72, 0.62))


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back = ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.05, 0.04, 0.07)
	add_child(back)

	bg = TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.modulate = Color(0.96, 0.94, 0.98, 1.0)
	if TexLoader.has_tex("res://art/backgrounds/bg_title_beni_hourglass.jpg"):
		bg.texture = TexLoader.load_tex("res://art/backgrounds/bg_title_beni_hourglass.jpg")
	elif TexLoader.has_tex("res://art/events/ev_hakoniwa_open.png"):
		bg.texture = TexLoader.load_tex("res://art/events/ev_hakoniwa_open.png")
	add_child(bg)

	var glass_sb = StyleBoxFlat.new()
	glass_sb.bg_color = Color(0.06, 0.05, 0.09, 0.72)
	glass_sb.border_color = Color(0.78, 0.66, 0.42, 0.80)
	glass_sb.set_border_width_all(1)
	glass_sb.set_corner_radius_all(6)
	glass_sb.content_margin_left = 10.0
	glass_sb.content_margin_top = 6.0
	glass_sb.content_margin_right = 10.0
	glass_sb.content_margin_bottom = 6.0

	var title_panel = PanelContainer.new()
	title_panel.position = Vector2(146, 14)
	title_panel.size = Vector2(320, 68)
	title_panel.add_theme_stylebox_override("panel", glass_sb)
	add_child(title_panel)

	var tv = VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	title_panel.add_child(tv)

	title_lbl = Label.new()
	title_lbl.text = "ひとつぶのすな ～こまどりのいかり～"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(0.99, 0.94, 0.80))
	tv.add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.text = "To see a World in a grain of sand"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color(0.90, 0.62, 0.56))
	tv.add_child(sub_lbl)

	var mp = PanelContainer.new()
	mp.position = Vector2(226, 98)
	mp.size = Vector2(188, 206)
	mp.add_theme_stylebox_override("panel", glass_sb)
	add_child(mp)

	menu_box = VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 4)
	mp.add_child(menu_box)

	sub_panel = PanelContainer.new()
	sub_panel.position = Vector2(110, 108)
	sub_panel.size = Vector2(420, 204)
	sub_panel.visible = false
	add_child(sub_panel)

	sub_vbox = VBoxContainer.new()
	sub_vbox.add_theme_constant_override("separation", 6)
	sub_panel.add_child(sub_vbox)

	update_lbl = Label.new()
	update_lbl.position = Vector2(16, 318)
	update_lbl.size = Vector2(608, 16)
	update_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_lbl.add_theme_font_size_override("font_size", 10)
	update_lbl.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
	update_lbl.text = ""
	add_child(update_lbl)

	hint_lbl = Label.new()
	hint_lbl.position = Vector2(16, 336)
	hint_lbl.size = Vector2(608, 18)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 10)
	var is_touch_t: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	hint_lbl.text = "項目をタップして えらぶ" if is_touch_t else "↑↓：えらぶ　Z／Enter：きめる　X／Esc：もどる　F11：ぜんがめん"
	add_child(hint_lbl)


func _get_main_items() -> Array:
	var arr = ["うまれる", "おもいだす", "ことわり", "データこうしん", "おわる"]
	if SaveManager.has_cleared_game():
		arr.insert(1, "つよくて はじめから (NG+)")
	if SaveManager.has_slot(-1):
		arr.push_front("ちゅうだんから つづける")
	return arr


func _make_sel_style() -> StyleBoxFlat:
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.48, 0.16, 0.22, 1.0)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color(1.0, 0.90, 0.45, 1.0)
	st.content_margin_left = 6.0
	st.content_margin_top = 3.0
	st.content_margin_right = 6.0
	st.content_margin_bottom = 3.0
	return st


func _refresh_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	var items = _get_main_items()
	cursor = clampi(cursor, 0, items.size() - 1)
	var sel_st = _make_sel_style()
	for i in range(items.size()):
		var btn = Button.new()
		var is_sel = (mode == "main" and i == cursor)
		btn.text = ("▶ " if is_sel else "　 ") + items[i]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(190, 26)
		if is_sel:
			btn.add_theme_stylebox_override("normal", sel_st)
			btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
		var ci = i
		btn.pressed.connect(func():
			cursor = ci
			_confirm_main()
		)
		menu_box.add_child(btn)


func _refresh_sub_panel() -> void:
	for c in sub_vbox.get_children():
		c.queue_free()
	if mode == "load":
		var title = Label.new()
		title.text = "どの きおくを おもいだしますか？"
		title.add_theme_color_override("font_color", Color(0.96, 0.85, 0.56))
		sub_vbox.add_child(title)
		load_slots = [1, 2, 3, 0]
		cursor = clampi(cursor, 0, load_slots.size() - 1)
		for i in range(load_slots.size()):
			var s: int = load_slots[i]
			var meta = SaveManager.load_slot_meta(s)
			var prefix = "オート" if s == 0 else "きおく%d" % s
			var txt = "%s：あき" % prefix
			if not meta.is_empty():
				txt = "%s：%s  %s  ゆうかんさ%d  (%s)" % [
					prefix, meta["hero_name"], SaveManager.get_map_display_name(meta["map_id"]),
					meta["lv"], SaveManager.format_play_time(meta["play_seconds"])
				]
			var btn = Button.new()
			btn.text = ("▶ " if i == cursor else "　 ") + txt
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_NONE
			btn.disabled = meta.is_empty()
			btn.modulate = Color(1.22, 1.1, 0.78) if i == cursor else Color.WHITE
			var ci = i
			btn.pressed.connect(func():
				cursor = ci
				_confirm_load()
			)
			sub_vbox.add_child(btn)
	elif mode == "settings":
		var title = Label.new()
		var is_touch_ts: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
		title.text = "ことわり（タップで かえる）" if is_touch_ts else "ことわり（←→ で かえる / X で もどる）"
		title.add_theme_color_override("font_color", Color(0.96, 0.85, 0.56))
		sub_vbox.add_child(title)
		var sp_names = ["おそい", "ふつう", "はやい"]
		var sc: int = int(Game.settings["window_scale"])
		var sc_lbl = "ぜんがめん" if sc == 0 else ("960×540" if sc == 1 else ("1280×720(HD)" if sc == 2 else "1920×1080(FHD)"))
		var bm_val = str(Game.settings.get("battle_bgm_mode", "battle"))
		var bm_lbl = "戦闘BGM" if bm_val == "battle" else ("ボスのみ戦闘BGM" if bm_val == "boss_only" else "フィールドBGMのまま")
		var rows = [
			"おんがくの おおきさ：%d%%" % int(round(float(Game.settings["bgm_volume"]) * 100.0)),
			"こうかおんの おおきさ：%d%%" % int(round(float(Game.settings["se_volume"]) * 100.0)),
			"もじの はやさ：%s" % sp_names[clampi(int(Game.settings["text_speed"]), 0, 2)],
			"がめんの おおきさ：%s" % sc_lbl,
			"戦闘時のBGM：%s" % bm_lbl,
		]
		settings_cursor = clampi(settings_cursor, 0, rows.size() - 1)
		for i in range(rows.size()):
			var b_row = Button.new()
			b_row.text = ("▶ " if i == settings_cursor else "　 ") + rows[i]
			b_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_row.focus_mode = Control.FOCUS_NONE
			b_row.modulate = Color(1.22, 1.1, 0.78) if i == settings_cursor else Color.WHITE
			var si = i
			b_row.pressed.connect(func():
				settings_cursor = si
				_adjust_setting(1)
			)
			sub_vbox.add_child(b_row)
		var sh = HBoxContainer.new()
		sh.add_theme_constant_override("separation", 6)
		var b_sl = Button.new()
		b_sl.text = "◀ さげる"
		b_sl.focus_mode = Control.FOCUS_NONE
		b_sl.pressed.connect(func(): _adjust_setting(-1))
		sh.add_child(b_sl)
		var b_sr = Button.new()
		b_sr.text = "▶ あげる"
		b_sr.focus_mode = Control.FOCUS_NONE
		b_sr.pressed.connect(func(): _adjust_setting(1))
		sh.add_child(b_sr)
		sub_vbox.add_child(sh)
	var b_back = Button.new()
	b_back.text = "← もどる"
	b_back.focus_mode = Control.FOCUS_NONE
	b_back.custom_minimum_size = Vector2(92, 24)
	b_back.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	b_back.pressed.connect(func():
		AudioManager.play_se("se_cancel")
		SaveManager.save_settings()
		mode = "main"
		sub_panel.visible = false
		_refresh_menu()
	)
	sub_vbox.add_child(b_back)


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	if mode == "main":
		var n = _get_main_items().size()
		if Input.is_action_just_pressed("move_up"):
			cursor = (cursor - 1 + n) % n
			AudioManager.play_se("se_cursor")
			_refresh_menu()
		elif Input.is_action_just_pressed("move_down"):
			cursor = (cursor + 1) % n
			AudioManager.play_se("se_cursor")
			_refresh_menu()
		elif Input.is_action_just_pressed("ok"):
			_confirm_main()
	elif mode == "load":
		if Input.is_action_just_pressed("move_up"):
			cursor = (cursor - 1 + 4) % 4
			AudioManager.play_se("se_cursor")
			_refresh_sub_panel()
		elif Input.is_action_just_pressed("move_down"):
			cursor = (cursor + 1) % 4
			AudioManager.play_se("se_cursor")
			_refresh_sub_panel()
		elif Input.is_action_just_pressed("ok"):
			_confirm_load()
		elif Input.is_action_just_pressed("cancel"):
			AudioManager.play_se("se_cancel")
			mode = "main"
			sub_panel.visible = false
			cursor = 0
			_refresh_menu()
	elif mode == "settings":
		if Input.is_action_just_pressed("move_up"):
			settings_cursor = (settings_cursor - 1 + 5) % 5
			AudioManager.play_se("se_cursor")
			_refresh_sub_panel()
		elif Input.is_action_just_pressed("move_down"):
			settings_cursor = (settings_cursor + 1) % 5
			AudioManager.play_se("se_cursor")
			_refresh_sub_panel()
		elif Input.is_action_just_pressed("move_left"):
			_adjust_setting(-1)
		elif Input.is_action_just_pressed("move_right"):
			_adjust_setting(1)
		elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("ok"):
			AudioManager.play_se("se_cancel")
			SaveManager.save_settings()
			mode = "main"
			sub_panel.visible = false
			cursor = 0
			_refresh_menu()


func _confirm_main() -> void:
	AudioManager.play_se("se_ok")
	var chosen: String = _get_main_items()[cursor]
	if chosen == "ちゅうだんから つづける":
		if SaveManager.load_slot(-1):
			Game.change_to_field(Game.map_id, Game.player_tile)
	elif chosen == "うまれる":
		get_tree().call_deferred("change_scene_to_file", "res://scenes/title/caution.tscn")
	elif chosen == "つよくて はじめから (NG+)":
		Game.new_game_plus("ベニ")
		Game.change_to_field("m00_hakoniwa", Vector2i(9, 6), "0-1")
	elif chosen == "おもいだす":
		mode = "load"
		cursor = 0
		sub_panel.visible = true
		_refresh_sub_panel()
	elif chosen == "ことわり":
		mode = "settings"
		settings_cursor = 0
		sub_panel.visible = true
		_refresh_sub_panel()
	elif chosen == "データこうしん":
		UpdateManager.check_and_update()
	elif chosen == "おわる":
		SaveManager.save_settings()
		get_tree().quit()


func _confirm_load() -> void:
	var s: int = load_slots[cursor]
	if not SaveManager.has_slot(s):
		AudioManager.play_se("se_cancel")
		return
	AudioManager.play_se("se_ok")
	if SaveManager.load_slot(s):
		Game.change_to_field(Game.map_id, Game.player_tile)


func _adjust_setting(d: int) -> void:
	AudioManager.play_se("se_cursor")
	match settings_cursor:
		0: Game.settings["bgm_volume"] = clampf(float(Game.settings["bgm_volume"]) + d * 0.1, 0.0, 1.0)
		1: Game.settings["se_volume"] = clampf(float(Game.settings["se_volume"]) + d * 0.1, 0.0, 1.0)
		2: Game.settings["text_speed"] = clampi(int(Game.settings["text_speed"]) + d, 0, 2)
		3:
			var order = [1, 2, 3, 0]
			var cur = order.find(int(Game.settings["window_scale"]))
			cur = (cur + d + order.size()) % order.size()
			Game.settings["window_scale"] = order[cur]
		4:
			var bm_order = ["battle", "boss_only", "field"]
			var b_idx = bm_order.find(str(Game.settings.get("battle_bgm_mode", "battle")))
			Game.settings["battle_bgm_mode"] = bm_order[(b_idx + d + bm_order.size()) % bm_order.size()]
	Game.apply_settings()
	_refresh_sub_panel()
