extends CanvasLayer

## ガチャ専用画面（『かのうせい孵化機』）・スキン変更画面（『すがた見の鏡』）・ログインボーナス画面
## mode: "gacha" / "skins" / "login" / "missions"

signal done

const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")

var mode: String = "gacha"

var _closed: bool = false
var _tex_cache: Dictionary = {}
var _root_panel: PanelContainer
var _orb_lbl: Label
var _medal_lbl: Label
var _body_box: Control
var _tab_btns: Array = []
var _cur_tab: String = "pull"  # pull / exchange / missions / info

# Showcase rotation
var _showcase_idx: int = 0
var _showcase_t: float = 0.0
var _sc_img: TextureRect = null
var _sc_name: Label = null
var _sc_quote: Label = null

# Skin changer state
var _skin_char: String = "beni"
var _skin_sel_id: String = ""

# Hatching cinematic state
var _fx_overlay: Control = null
var _fx_canvas: Control = null
var _fx_result_box: Control = null
var _fx_skip_btn: Button = null
var _fx_active: bool = false
var _fx_t: float = 0.0
var _fx_phase: int = 0  # 0=animating, 1=revealed
var _fx_max_star: int = 3
var _fx_results: Array = []
var _fx_particles: Array = []
var _fx_se_flags: Dictionary = {}
var _fx_was_10: bool = false


func _ready() -> void:
	layer = 64
	process_mode = Node.PROCESS_MODE_ALWAYS
	if mode == "missions":
		mode = "gacha"
		_cur_tab = "missions"
	_build_root()


func _close() -> void:
	if _closed:
		return
	_closed = true
	AudioManager.play_se("se_cancel")
	done.emit()


func _input(event: InputEvent) -> void:
	if _closed:
		return
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		if _fx_active:
			if _fx_phase == 0:
				_skip_cinematic()
			else:
				_close_fx_overlay()
		else:
			_close()


func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = TexLoader.load_tex(path)
	_tex_cache[path] = t
	return t


func _make_style(bg: Color, border: Color, bw: int = 2, r: int = 5) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _style_btn(b: Button, bg: Color, border: Color, txt: Color = Color(0.98, 0.95, 0.86), fsz: int = 11) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", txt)
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.94, 0.62))
	b.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 5))
	b.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.14), border.lightened(0.14), 2, 5))
	b.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.12), Color(1.0, 0.94, 0.62), 2, 5))
	b.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.11, 0.16, 0.85), Color(0.32, 0.30, 0.40, 0.6), 1, 5))


func _build_root() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.045, 0.88)
	add_child(dim)

	_root_panel = PanelContainer.new()
	_root_panel.position = Vector2(12, 8)
	_root_panel.size = Vector2(616, 344)
	_root_panel.clip_contents = true
	_root_panel.add_theme_stylebox_override("panel", _make_style(Color(0.065, 0.045, 0.115, 0.98), Color(0.86, 0.72, 0.38, 0.95), 3, 7))
	add_child(_root_panel)

	# Atmospheric starlit backdrop collage
	var bg_t: Texture2D = _tex("res://art/backgrounds/bg_battle_observatory.png")
	if bg_t != null:
		var bg_r: TextureRect = TextureRect.new()
		bg_r.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_r.texture = bg_t
		bg_r.modulate = Color(0.70, 0.62, 0.95, 0.14)
		_root_panel.add_child(bg_r)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	_root_panel.add_child(rv)

	# --- Header ---
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	rv.add_child(head)

	var icon_tr: TextureRect = TextureRect.new()
	icon_tr.custom_minimum_size = Vector2(22, 22)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon_tr.texture = _tex("res://art/npcs/obj_skin_mirror.png" if mode == "skins" else "res://art/npcs/obj_kanousei_orb.png")
	head.add_child(icon_tr)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	if mode == "skins":
		title_lbl.text = "◆ すがた見の鏡 ―― スキン変更所"
	elif mode == "login":
		title_lbl.text = "◆ 日めくりログインボーナス ―― かのうせいの贈り物"
	else:
		title_lbl.text = "◆ かのうせい孵化機 ―― げんじつせい召喚"
	head.add_child(title_lbl)

	_orb_lbl = Label.new()
	_orb_lbl.add_theme_font_size_override("font_size", 11)
	_orb_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	head.add_child(_orb_lbl)

	_medal_lbl = Label.new()
	_medal_lbl.add_theme_font_size_override("font_size", 10)
	_medal_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.44))
	head.add_child(_medal_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "× とじる"
	close_btn.custom_minimum_size = Vector2(68, 24)
	_style_btn(close_btn, Color(0.32, 0.10, 0.14), Color(0.92, 0.54, 0.48), Color(1.0, 0.94, 0.88), 10)
	close_btn.pressed.connect(_close)
	head.add_child(close_btn)

	# --- Sub-tabs (for gacha mode) ---
	if mode == "gacha":
		var th: HBoxContainer = HBoxContainer.new()
		th.add_theme_constant_override("separation", 5)
		rv.add_child(th)
		var tabs: Array = [
			["pull", "★ 孵化（ガチャ）"],
			["exchange", "◆ 殻の交換所"],
			["missions", "✦ 任務＆ログボ"],
			["info", "？ 割合・履歴"],
		]
		_tab_btns.clear()
		for td in tabs:
			var tb: Button = Button.new()
			tb.text = str(td[1])
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size = Vector2(0, 24)
			var tkey: String = str(td[0])
			tb.pressed.connect(func():
				AudioManager.play_se("se_cursor")
				_cur_tab = tkey
				_rebuild_body()
			)
			th.add_child(tb)
			_tab_btns.append([tkey, tb])

	_body_box = Control.new()
	_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(_body_box)

	_refresh_header()
	_rebuild_body()


func _refresh_header() -> void:
	if _orb_lbl != null:
		_orb_lbl.text = "かのうせい：%d個" % GachaSystem.orbs()
	if _medal_lbl != null:
		_medal_lbl.text = "│ 殻：%d" % GachaSystem.medals()
	var mcnt: int = GachaSystem.claimable_mission_count() + (1 if GachaSystem.can_claim_login() else 0)
	for pair in _tab_btns:
		var tk: String = str(pair[0])
		var tb: Button = pair[1]
		if tk == "missions":
			tb.text = ("✦ 任務＆ログボ (%d!)" % mcnt) if mcnt > 0 else "✦ 任務＆ログボ"
		var active: bool = (tk == _cur_tab)
		var bg: Color = Color(0.28, 0.16, 0.42) if active else Color(0.11, 0.08, 0.18)
		var bd: Color = Color(1.0, 0.86, 0.42) if active else Color(0.46, 0.38, 0.62)
		_style_btn(tb, bg, bd, Color(1.0, 0.96, 0.78) if active else Color(0.84, 0.80, 0.92), 10)


func _clear_body() -> void:
	for c in _body_box.get_children():
		c.queue_free()
	_sc_img = null
	_sc_name = null
	_sc_quote = null


func _rebuild_body() -> void:
	_clear_body()
	_refresh_header()
	if mode == "login":
		_build_login_view()
	elif mode == "skins":
		_build_skins_view()
	else:
		match _cur_tab:
			"pull": _build_gacha_pull_tab()
			"exchange": _build_exchange_tab()
			"missions": _build_missions_tab()
			"info": _build_info_tab()


# ==============================================================================
# TAB 1: GACHA PULL（「かのうせい」→「げんじつせい」孵化）
# ==============================================================================
func _build_gacha_pull_tab() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 8)
	_body_box.add_child(hb)

	# Left Showcase Panel (★5 Legend Skins Carousel)
	var sc_panel: PanelContainer = PanelContainer.new()
	sc_panel.custom_minimum_size = Vector2(236, 0)
	sc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.17, 0.92), Color(0.92, 0.76, 0.36, 0.90), 2, 6))
	hb.add_child(sc_panel)

	var sc_v: VBoxContainer = VBoxContainer.new()
	sc_v.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_v.add_theme_constant_override("separation", 4)
	sc_panel.add_child(sc_v)

	var badge: Label = Label.new()
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 10)
	badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	badge.text = "★★★★★ ピックアップ極光スキン ★★★★★"
	sc_v.add_child(badge)

	_sc_img = TextureRect.new()
	_sc_img.custom_minimum_size = Vector2(144, 144)
	_sc_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sc_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sc_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sc_v.add_child(_sc_img)

	_sc_name = Label.new()
	_sc_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sc_name.add_theme_font_size_override("font_size", 11)
	_sc_name.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	sc_v.add_child(_sc_name)

	_sc_quote = Label.new()
	_sc_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sc_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sc_quote.add_theme_font_size_override("font_size", 9)
	_sc_quote.add_theme_color_override("font_color", Color(0.84, 0.82, 0.94))
	sc_v.add_child(_sc_quote)

	var sc_ctrl: HBoxContainer = HBoxContainer.new()
	sc_ctrl.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_ctrl.add_theme_constant_override("separation", 8)
	sc_v.add_child(sc_ctrl)
	var prev_b: Button = Button.new()
	prev_b.text = "◀ まえ"
	prev_b.custom_minimum_size = Vector2(64, 22)
	_style_btn(prev_b, Color(0.16, 0.12, 0.28), Color(0.68, 0.56, 0.86), Color(0.95, 0.92, 1.0), 9)
	prev_b.pressed.connect(func():
		_showcase_idx = (_showcase_idx + 3) % 4
		_showcase_t = 0.0
		_update_showcase()
	)
	sc_ctrl.add_child(prev_b)
	var next_b: Button = Button.new()
	next_b.text = "つぎ ▶"
	next_b.custom_minimum_size = Vector2(64, 22)
	_style_btn(next_b, Color(0.16, 0.12, 0.28), Color(0.68, 0.56, 0.86), Color(0.95, 0.92, 1.0), 9)
	next_b.pressed.connect(func():
		_showcase_idx = (_showcase_idx + 1) % 4
		_showcase_t = 0.0
		_update_showcase()
	)
	sc_ctrl.add_child(next_b)
	_update_showcase()

	# Right Controls Column
	var rv: VBoxContainer = VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 6)
	hb.add_child(rv)

	# Lore & Pity ("ひつぜんせい") Panel
	var pity_panel: PanelContainer = PanelContainer.new()
	pity_panel.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.07, 0.18, 0.92), Color(0.76, 0.62, 0.34, 0.85), 2, 5))
	rv.add_child(pity_panel)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	pity_panel.add_child(pv)

	var lore: Label = Label.new()
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.add_theme_font_size_override("font_size", 10)
	lore.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	lore.text = "「かのうせい」を孵化させ、新たな「げんじつせい」を現す。\n★3：旅のアイテム ／ ★4(1/25)・★5(1/200)：仲間スキン"
	pv.add_child(lore)

	var p4_rem: int = GachaSystem.pity4_remaining()
	var p5_rem: int = GachaSystem.pity5_remaining()
	var p4_bar_lbl: Label = Label.new()
	p4_bar_lbl.add_theme_font_size_override("font_size", 10)
	p4_bar_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	p4_bar_lbl.text = "◆ ひつぜんせい（★4確定天井）：あと %d 回（%d / 10）" % [p4_rem, 10 - p4_rem]
	pv.add_child(p4_bar_lbl)

	var pb4: ProgressBar = ProgressBar.new()
	pb4.max_value = 10
	pb4.value = 10 - p4_rem
	pb4.show_percentage = false
	pb4.custom_minimum_size = Vector2(0, 7)
	pv.add_child(pb4)

	var p5_bar_lbl: Label = Label.new()
	p5_bar_lbl.add_theme_font_size_override("font_size", 10)
	p5_bar_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.88))
	p5_bar_lbl.text = "★ ひつぜんせい（★5確定天井）：あと %d 回（%d / 90）" % [p5_rem, 90 - p5_rem]
	pv.add_child(p5_bar_lbl)

	var pb5: ProgressBar = ProgressBar.new()
	pb5.max_value = 90
	pb5.value = 90 - p5_rem
	pb5.show_percentage = false
	pb5.custom_minimum_size = Vector2(0, 7)
	pv.add_child(pb5)

	# Daily Free Pull Banner Button
	var free_ok: bool = GachaSystem.has_free_pull_today()
	var free_btn: Button = Button.new()
	free_btn.custom_minimum_size = Vector2(0, 34)
	if free_ok:
		free_btn.text = "✦ 1日1回 無料孵化！（かのうせい消費 0） ✦"
		_style_btn(free_btn, Color(0.10, 0.40, 0.28), Color(0.46, 0.98, 0.72), Color(1.0, 1.0, 0.92), 11)
		free_btn.pressed.connect(func(): _do_pull(1, true))
	else:
		free_btn.text = "✦ 本日の無料孵化は 受け取り済み（明日また復活！）"
		free_btn.disabled = true
		_style_btn(free_btn, Color(0.14, 0.14, 0.18), Color(0.36, 0.38, 0.44), Color(0.65, 0.65, 0.72), 10)
	rv.add_child(free_btn)

	# 1-Pull and 10-Pull Buttons
	var pull_h: HBoxContainer = HBoxContainer.new()
	pull_h.add_theme_constant_override("separation", 8)
	rv.add_child(pull_h)

	var p1_btn: Button = Button.new()
	p1_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_btn.custom_minimum_size = Vector2(0, 48)
	p1_btn.text = "1連孵化\n（かのうせい ×1）"
	_style_btn(p1_btn, Color(0.16, 0.24, 0.46), Color(0.62, 0.86, 1.0), Color(0.96, 0.98, 1.0), 11)
	p1_btn.pressed.connect(func(): _do_pull(1, false))
	pull_h.add_child(p1_btn)

	var p10_btn: Button = Button.new()
	p10_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p10_btn.custom_minimum_size = Vector2(0, 48)
	p10_btn.text = "★ 10連孵化 ★\n（かのうせい ×10・★4以上確定！）"
	_style_btn(p10_btn, Color(0.56, 0.14, 0.22), Color(1.0, 0.86, 0.36), Color(1.0, 0.98, 0.86), 11)
	p10_btn.pressed.connect(func(): _do_pull(10, false))
	pull_h.add_child(p10_btn)

	# Bottom Row: Skin collection count + Jump to Skin Mirror
	var foot_h: HBoxContainer = HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 6)
	rv.add_child(foot_h)

	var col_lbl: Label = Label.new()
	col_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_lbl.add_theme_font_size_override("font_size", 10)
	col_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.96))
	col_lbl.text = "スキン収集：%d / %d種　｜　総孵化：%d回" % [GachaSystem.owned_skin_count(), GachaSystem.SKINS.size(), int(GachaSystem._state().get("total_pulls", 0))]
	foot_h.add_child(col_lbl)

	var skin_jump: Button = Button.new()
	skin_jump.text = "◆ スキン変更へ"
	skin_jump.custom_minimum_size = Vector2(114, 26)
	_style_btn(skin_jump, Color(0.24, 0.16, 0.38), Color(0.86, 0.72, 0.42), Color(1.0, 0.94, 0.78), 10)
	skin_jump.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "skins"
		_rebuild_all_for_mode()
	)
	foot_h.add_child(skin_jump)


func _rebuild_all_for_mode() -> void:
	for c in get_children():
		c.queue_free()
	_fx_overlay = null
	_fx_canvas = null
	_fx_result_box = null
	_fx_active = false
	_build_root()


func _update_showcase() -> void:
	if _sc_img == null:
		return
	var star5s: Array = []
	for s in GachaSystem.SKINS:
		if int(s["star"]) == 5:
			star5s.append(s)
	if star5s.is_empty():
		return
	var sd: Dictionary = star5s[_showcase_idx % star5s.size()]
	_sc_img.texture = _tex(str(sd["tex"]))
	_sc_name.text = str(sd["name"])
	_sc_quote.text = str(sd["quote"])


func _do_pull(count: int, use_free: bool) -> void:
	var res: Dictionary = GachaSystem.pull(count, use_free)
	if not bool(res.get("ok", false)):
		AudioManager.play_se("se_cancel")
		_show_quick_banner(str(res.get("err", "「かのうせい」が 足りません。")), Color(1.0, 0.45, 0.45))
		return
	_refresh_header()
	_fx_results = res["results"]
	_fx_max_star = int(res["max_star"])
	_fx_was_10 = (count == 10)
	_start_hatch_cinematic()


func _show_quick_banner(msg: String, col: Color) -> void:
	var p: PanelContainer = PanelContainer.new()
	p.position = Vector2(120, 150)
	p.size = Vector2(400, 56)
	p.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.12, 0.97), col, 2, 6))
	add_child(p)
	var l: Label = Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", col)
	l.text = msg
	p.add_child(l)
	var tw: Tween = create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


# ==============================================================================
# THEATRICAL HATCHING CINEMATIC（「かのうせい」→「げんじつせい」孵化演出）
# ==============================================================================
func _start_hatch_cinematic() -> void:
	_close_fx_overlay()
	_fx_active = true
	_fx_t = 0.0
	_fx_phase = 0
	_fx_se_flags.clear()
	_fx_particles.clear()
	var pcount: int = 56 if _fx_max_star == 5 else (32 if _fx_max_star == 4 else 18)
	for i in range(pcount):
		var ang: float = randf() * TAU
		var spd: float = randf_range(55.0, 230.0)
		var col: Color = Color(0.62, 0.88, 1.0)
		if _fx_max_star == 4:
			col = Color(1.0, 0.86, 0.34) if (i % 2 == 0) else Color(1.0, 0.96, 0.72)
		elif _fx_max_star == 5:
			var pal: Array = [
				Color(1.0, 0.86, 0.32), Color(1.0, 0.44, 0.68),
				Color(0.46, 0.92, 1.0), Color(0.92, 0.64, 1.0),
			]
			col = pal[i % pal.size()]
		_fx_particles.append({"a": ang, "spd": spd, "sz": randf_range(2.2, 6.0), "col": col, "ph": randf() * TAU})

	_fx_overlay = Control.new()
	_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fx_overlay)

	_fx_canvas = Control.new()
	_fx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_canvas.draw.connect(_draw_hatch_fx)
	_fx_overlay.add_child(_fx_canvas)

	_fx_skip_btn = Button.new()
	_fx_skip_btn.text = "スキップ ▶▶"
	_fx_skip_btn.position = Vector2(534, 14)
	_fx_skip_btn.size = Vector2(92, 26)
	_style_btn(_fx_skip_btn, Color(0.14, 0.10, 0.24, 0.9), Color(0.86, 0.72, 0.42), Color(1.0, 0.96, 0.86), 10)
	_fx_skip_btn.pressed.connect(_skip_cinematic)
	_fx_overlay.add_child(_fx_skip_btn)

	AudioManager.play_se("se_portal")


func _skip_cinematic() -> void:
	if not _fx_active or _fx_phase != 0:
		return
	_reveal_hatch_results()


func _close_fx_overlay() -> void:
	if _fx_overlay != null and is_instance_valid(_fx_overlay):
		_fx_overlay.queue_free()
	_fx_overlay = null
	_fx_canvas = null
	_fx_result_box = null
	_fx_skip_btn = null
	_fx_active = false
	_rebuild_body()


func _draw_hatch_fx() -> void:
	if _fx_canvas == null:
		return
	var sz: Vector2 = _fx_canvas.size
	var c: Vector2 = sz * 0.5
	var fnt: Font = ThemeDB.fallback_font
	var t: float = _fx_t
	var dur: float = 3.05 if _fx_max_star == 5 else (2.15 if _fx_max_star == 4 else 1.65)

	# Deep celestial backdrop
	var bg_col: Color = Color(0.02, 0.015, 0.06, 0.96)
	if _fx_max_star == 5 and t >= 1.35 and t < 2.55:
		bg_col = Color(0.01, 0.005, 0.02, 0.99)
	_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), bg_col)

	if _fx_phase == 1:
		# Soft radiant backdrop behind result cards
		var aura_c: Color = Color(0.32, 0.54, 0.88, 0.14) if _fx_max_star == 3 else (Color(1.0, 0.80, 0.28, 0.18) if _fx_max_star == 4 else Color(1.0, 0.68, 0.86, 0.22))
		_fx_canvas.draw_circle(c, 220.0 + sin(t * 2.5) * 14.0, aura_c)
		if _fx_max_star >= 4:
			for ri in range(12):
				var ra: float = t * 0.45 + float(ri) * TAU / 12.0
				_fx_canvas.draw_line(c, c + Vector2(cos(ra), sin(ra)) * 340.0, Color(1.0, 0.88, 0.44, 0.10), 14.0)
		return

	# Phase 0: Animating the hatching of 「かのうせい」 -> 「げんじつせい」
	# 1. Rotating Greek-geometric magic circles
	var rot1: float = t * 1.4
	var rot2: float = -t * 2.1
	var ring_col: Color = Color(0.54, 0.82, 1.0, 0.55)
	if _fx_max_star == 4 and t > 0.95:
		ring_col = Color(1.0, 0.84, 0.32, 0.78)
	elif _fx_max_star == 5 and t > 0.95:
		ring_col = Color.from_hsv(fmod(t * 0.55, 1.0), 0.58, 1.0, 0.88)

	var r_outer: float = 112.0 + sin(t * 5.0) * 6.0
	_fx_canvas.draw_arc(c, r_outer, 0.0, TAU, 48, ring_col, 2.2)
	_fx_canvas.draw_arc(c, r_outer * 0.78, 0.0, TAU, 40, Color(ring_col.r, ring_col.g, ring_col.b, 0.45), 1.4)
	# Rotating hexagram triangles
	for tri in range(2):
		var pts: PackedVector2Array = PackedVector2Array()
		var base_a: float = rot1 if tri == 0 else rot2 + PI / 3.0
		for k in range(4):
			var ka: float = base_a + float(k) * TAU / 3.0
			pts.append(c + Vector2(cos(ka), sin(ka)) * (r_outer * 0.92))
		_fx_canvas.draw_polyline(pts, Color(ring_col.r, ring_col.g, ring_col.b, 0.42), 1.6)

	# 2. Converging light rays & stardust
	for p in _fx_particles:
		var pa: float = float(p["a"]) + t * (1.8 if _fx_max_star == 5 else 0.9)
		var dist: float = maxf(8.0, 260.0 - t * float(p["spd"]))
		var pos: Vector2 = c + Vector2(cos(pa), sin(pa)) * dist
		var pc: Color = p["col"]
		_fx_canvas.draw_circle(pos, float(p["sz"]), Color(pc.r, pc.g, pc.b, clampf(t * 1.1, 0.1, 0.9)))

	# 3. Descending & trembling 「かのうせい」 egg-capsule
	var drop_y: float = lerpf(-80.0, 0.0, clampf(t / 0.55, 0.0, 1.0))
	var shake: Vector2 = Vector2.ZERO
	if t > 0.70:
		var amp: float = (t - 0.70) * (10.0 if _fx_max_star == 5 else 6.5)
		shake = Vector2(sin(t * 58.0) * amp, cos(t * 47.0) * amp * 0.65)
	var orb_c: Vector2 = c + Vector2(0, drop_y) + shake
	var orb_sz: float = 96.0 + (sin(t * 18.0) * 4.0 if t > 0.7 else 0.0)
	var glow_r: float = 68.0 + t * 28.0
	_fx_canvas.draw_circle(orb_c, glow_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.18))

	var orb_t: Texture2D = _tex("res://art/npcs/obj_kanousei_orb.png")
	if orb_t != null:
		_fx_canvas.draw_texture_rect(orb_t, Rect2(orb_c.x - orb_sz * 0.5, orb_c.y - orb_sz * 0.5, orb_sz, orb_sz), false)

	# 4. Lightning crack lines across the eggshell after t > 0.85
	if t > 0.85:
		var cr_a: float = clampf((t - 0.85) * 1.6, 0.0, 1.0)
		var cr_col: Color = Color(0.85, 0.96, 1.0, cr_a) if _fx_max_star == 3 else (Color(1.0, 0.92, 0.45, cr_a) if _fx_max_star == 4 else Color(1.0, 0.96, 0.78, cr_a))
		var crack1: PackedVector2Array = PackedVector2Array([
			orb_c + Vector2(-24, -4), orb_c + Vector2(-8, 6), orb_c + Vector2(4, -8), orb_c + Vector2(22, 4)
		])
		var crack2: PackedVector2Array = PackedVector2Array([
			orb_c + Vector2(-4, -26), orb_c + Vector2(6, -6), orb_c + Vector2(-6, 14), orb_c + Vector2(8, 28)
		])
		_fx_canvas.draw_polyline(crack1, cr_col, 2.8)
		_fx_canvas.draw_polyline(crack2, cr_col, 2.4)

	# 5. EXCLUSIVE ★5 LEGENDARY CINEMATIC CALLIGRAPHY & AURORA RAYS!
	if _fx_max_star == 5 and t >= 1.35:
		var dt5: float = t - 1.35
		for bi in range(18):
			var ba: float = float(bi) * TAU / 18.0 + dt5 * 0.75
			var bc: Color = Color.from_hsv(fmod(float(bi) / 18.0 + dt5 * 0.4, 1.0), 0.62, 1.0, clampf(dt5 * 0.7, 0.0, 0.42))
			_fx_canvas.draw_line(orb_c, orb_c + Vector2(cos(ba), sin(ba)) * 380.0, bc, 16.0)
		# Dramatic black ribbon with golden lettering
		_fx_canvas.draw_rect(Rect2(0, c.y - 128, sz.x, 38), Color(0.03, 0.01, 0.06, 0.86))
		_fx_canvas.draw_line(Vector2(0, c.y - 128), Vector2(sz.x, c.y - 128), Color(1.0, 0.86, 0.36, 0.95), 2.0)
		_fx_canvas.draw_line(Vector2(0, c.y - 90), Vector2(sz.x, c.y - 90), Color(1.0, 0.86, 0.36, 0.95), 2.0)
		_fx_canvas.draw_string(fnt, Vector2(c.x - 148, c.y - 103), "―― ひつぜんせい、極光ノ孵化 ――", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.52))
		_fx_canvas.draw_string(fnt, Vector2(c.x - 106, c.y + 112), "★★★★★  げんじつせい 降臨  ★★★★★", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.80, 0.92))
	else:
		var cap: String = "「かのうせい」が 震えている……"
		if t > 0.95 and _fx_max_star == 4:
			cap = "黄金のひび割れ――！ 「げんじつせい」が 孵化する！"
		elif t > 0.95:
			cap = "殻が ひらき、「げんじつせい」が 孵化する……！"
		_fx_canvas.draw_string(fnt, Vector2(c.x - 138, c.y + 114), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.94, 0.76))

	# 6. White-gold supernova flash right before reveal
	if t > dur - 0.35:
		var fa: float = clampf((t - (dur - 0.35)) / 0.35, 0.0, 1.0)
		var fc: Color = Color(1.0, 0.98, 0.88, fa) if _fx_max_star >= 4 else Color(0.92, 0.96, 1.0, fa)
		_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), fc)


func _reveal_hatch_results() -> void:
	_fx_phase = 1
	if _fx_skip_btn != null:
		_fx_skip_btn.visible = false
	if _fx_max_star == 5:
		AudioManager.play_se("se_levelup")
	elif _fx_max_star == 4:
		AudioManager.play_se("se_sand_get")
	else:
		AudioManager.play_se("se_coin")

	_fx_result_box = Control.new()
	_fx_result_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.add_child(_fx_result_box)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.position = Vector2(20, 12)
	rv.size = Vector2(600, 336)
	rv.add_theme_constant_override("separation", 6)
	_fx_result_box.add_child(rv)

	var top_l: Label = Label.new()
	top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_l.add_theme_font_size_override("font_size", 14)
	if _fx_max_star == 5:
		top_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44))
		top_l.text = "★★★★★ 「げんじつせい」極光孵化 ★★★★★"
	elif _fx_max_star == 4:
		top_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		top_l.text = "★★★★ 「げんじつせい」黄金孵化！ ★★★★"
	else:
		top_l.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
		top_l.text = "✦ 「げんじつせい」が 孵化した！ ✦"
	rv.add_child(top_l)

	if _fx_results.size() == 1:
		# Single spotlight card
		var r: Dictionary = _fx_results[0]
		var st_n: int = int(r["star"])
		var bd_col: Color = Color(1.0, 0.72, 0.92) if st_n == 5 else (Color(1.0, 0.86, 0.36) if st_n == 4 else Color(0.56, 0.78, 0.96))
		var bg_col: Color = Color(0.18, 0.08, 0.24, 0.96) if st_n == 5 else (Color(0.16, 0.12, 0.08, 0.96) if st_n == 4 else Color(0.08, 0.10, 0.18, 0.96))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_style(bg_col, bd_col, 3, 8))
		rv.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var stars_l: Label = Label.new()
		stars_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars_l.add_theme_font_size_override("font_size", 14)
		stars_l.add_theme_color_override("font_color", bd_col)
		var tag_pity: String = " 【ひつぜんせい発動！】" if bool(r.get("pity", false)) else ""
		var tag_new: String = " [重複→殻+%d]" % int(r.get("medals", 0)) if bool(r.get("dupe", false)) else (" [NEWスキン！]" if str(r["type"]) == "skin" else "")
		stars_l.text = "%s%s%s" % ["★".repeat(st_n), tag_pity, tag_new]
		cv.add_child(stars_l)

		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(126, 126)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.texture = _tex(str(r["tex"]))
		cv.add_child(tr)

		var nm_l: Label = Label.new()
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.add_theme_font_size_override("font_size", 14)
		nm_l.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
		nm_l.text = str(r["name"])
		cv.add_child(nm_l)

		var ql: Label = Label.new()
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ql.add_theme_font_size_override("font_size", 10)
		ql.add_theme_color_override("font_color", Color(0.88, 0.86, 0.94))
		ql.text = str(r["quote"])
		cv.add_child(ql)

		if str(r["type"]) == "skin":
			var eq_btn: Button = Button.new()
			eq_btn.text = "★ いま すぐ このすがたに 着替える！"
			eq_btn.custom_minimum_size = Vector2(240, 28)
			eq_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_style_btn(eq_btn, Color(0.24, 0.42, 0.22), Color(0.98, 0.88, 0.44), Color(1.0, 0.98, 0.90), 11)
			var cid_e: String = str(r["char"])
			var sid_e: String = str(r["id"])
			eq_btn.pressed.connect(func():
				GachaSystem.equip_skin(cid_e, sid_e)
				AudioManager.play_se("se_levelup")
				eq_btn.text = "✓ 着替えました！"
				eq_btn.disabled = true
			)
			cv.add_child(eq_btn)
	else:
		# 10-Pull 5x2 Grid!
		var grid: GridContainer = GridContainer.new()
		grid.columns = 5
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		rv.add_child(grid)

		for r in _fx_results:
			var st_n: int = int(r["star"])
			var bd: Color = Color(1.0, 0.72, 0.92) if st_n == 5 else (Color(1.0, 0.86, 0.36) if st_n == 4 else Color(0.42, 0.56, 0.76))
			var bg: Color = Color(0.22, 0.08, 0.28, 0.96) if st_n == 5 else (Color(0.20, 0.14, 0.06, 0.96) if st_n == 4 else Color(0.08, 0.10, 0.18, 0.94))
			var cell: PanelContainer = PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cell.add_theme_stylebox_override("panel", _make_style(bg, bd, 3 if st_n >= 4 else 1, 5))
			grid.add_child(cell)

			var cv: VBoxContainer = VBoxContainer.new()
			cv.alignment = BoxContainer.ALIGNMENT_CENTER
			cv.add_theme_constant_override("separation", 1)
			cell.add_child(cv)

			var sl: Label = Label.new()
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.add_theme_font_size_override("font_size", 9)
			sl.add_theme_color_override("font_color", bd)
			var extra: String = " 天井!" if bool(r.get("pity", false)) else (" 殻+%d" % int(r.get("medals", 0)) if bool(r.get("dupe", false)) else (" NEW!" if str(r["type"]) == "skin" else ""))
			sl.text = "%s%s" % ["★".repeat(st_n), extra]
			cv.add_child(sl)

			var itr: TextureRect = TextureRect.new()
			itr.custom_minimum_size = Vector2(54, 54)
			itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			itr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			itr.texture = _tex(str(r["tex"]))
			cv.add_child(itr)

			var nl: Label = Label.new()
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nl.clip_text = true
			nl.add_theme_font_size_override("font_size", 8)
			nl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
			nl.text = str(r["name"])
			cv.add_child(nl)

	# Bottom action buttons
	var bh: HBoxContainer = HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 10)
	rv.add_child(bh)

	var again_n: int = 10 if _fx_was_10 else 1
	var again_b: Button = Button.new()
	again_b.text = "もういちど %d連孵化（残：%d個）" % [again_n, GachaSystem.orbs()]
	again_b.custom_minimum_size = Vector2(220, 30)
	_style_btn(again_b, Color(0.46, 0.14, 0.22), Color(1.0, 0.86, 0.36), Color(1.0, 0.98, 0.88), 11)
	again_b.pressed.connect(func():
		_do_pull(again_n, false)
	)
	bh.add_child(again_b)

	var ok_b: Button = Button.new()
	ok_b.text = "もどる"
	ok_b.custom_minimum_size = Vector2(110, 30)
	_style_btn(ok_b, Color(0.16, 0.14, 0.26), Color(0.72, 0.66, 0.86), Color(0.96, 0.94, 1.0), 11)
	ok_b.pressed.connect(_close_fx_overlay)
	bh.add_child(ok_b)


# ==============================================================================
# TAB 2: MEDAL EXCHANGE SHOP（きおくの殻 交換所）
# ==============================================================================
func _build_exchange_tab() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 5)
	_body_box.add_child(vb)

	var info: Label = Label.new()
	info.add_theme_font_size_override("font_size", 10)
	info.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	info.text = "所持スキンが重複すると「きおくの殻」（★4:+10 / ★5:+50）に変換されます。好きなスキンや石と交換可能！"
	vb.add_child(info)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	sc.add_child(lv)

	# Orb exchange row
	var orb_row: HBoxContainer = _make_exchange_row(
		"res://art/npcs/obj_kanousei_orb.png",
		"かのうせい ×1", "ガチャ石を1個補充（何度でも交換可）",
		"殻 %d個で交換" % GachaSystem.MEDAL_COST_ORB, false,
		func():
			var r: Dictionary = GachaSystem.exchange_orb()
			AudioManager.play_se("se_coin" if bool(r["ok"]) else "se_cancel")
			_show_quick_banner(str(r["msg"]), Color(0.62, 0.98, 0.78) if bool(r["ok"]) else Color(1.0, 0.5, 0.5))
			_rebuild_body()
	)
	lv.add_child(orb_row)

	for s in GachaSystem.SKINS:
		var sid: String = str(s["id"])
		var owned: bool = GachaSystem.has_skin(sid)
		var st_n: int = int(s["star"])
		var cost: int = GachaSystem.MEDAL_COST_STAR5 if st_n == 5 else GachaSystem.MEDAL_COST_STAR4
		var row: HBoxContainer = _make_exchange_row(
			str(s["tex"]),
			"%s %s" % ["★".repeat(st_n), str(s["name"])],
			str(s["title"]),
			"所持済み" if owned else ("殻 %d個" % cost),
			owned,
			func():
				var r: Dictionary = GachaSystem.exchange_skin(sid)
				AudioManager.play_se("se_levelup" if bool(r["ok"]) else "se_cancel")
				_show_quick_banner(str(r["msg"]), Color(1.0, 0.90, 0.44) if bool(r["ok"]) else Color(1.0, 0.5, 0.5))
				_rebuild_body()
		)
		lv.add_child(row)


func _make_exchange_row(tex_p: String, title: String, sub: String, btn_txt: String, is_done: bool, cb: Callable) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var tr: TextureRect = TextureRect.new()
	tr.custom_minimum_size = Vector2(36, 36)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.texture = _tex(tex_p)
	hb.add_child(tr)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(tv)
	var l1: Label = Label.new()
	l1.add_theme_font_size_override("font_size", 11)
	l1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if title.contains("★★★★★") else Color(0.95, 0.93, 0.98))
	l1.text = title
	tv.add_child(l1)
	var l2: Label = Label.new()
	l2.add_theme_font_size_override("font_size", 9)
	l2.add_theme_color_override("font_color", Color(0.76, 0.74, 0.86))
	l2.text = sub
	tv.add_child(l2)

	var b: Button = Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(98, 28)
	b.disabled = is_done
	_style_btn(b, Color(0.18, 0.34, 0.24) if not is_done else Color(0.16, 0.16, 0.20), Color(0.92, 0.78, 0.38), Color(1.0, 0.98, 0.88), 10)
	b.pressed.connect(cb)
	hb.add_child(b)
	return hb


# ==============================================================================
# TAB 3: DAILY / ACHIEVEMENT MISSIONS & LOGIN BONUS
# ==============================================================================
func _build_missions_tab() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 5)
	_body_box.add_child(vb)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	vb.add_child(top_h)

	var li: Dictionary = GachaSystem.login_info()
	var l_lbl: Label = Label.new()
	l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_lbl.add_theme_font_size_override("font_size", 10)
	l_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	l_lbl.text = "連続ログイン：%d日（最高%d日／累計%d日）" % [int(li["streak"]), int(li["best_streak"]), int(li["total"])]
	top_h.add_child(l_lbl)

	var log_btn: Button = Button.new()
	log_btn.text = "★ ログボ受取！" if bool(li["can_claim"]) else "ログボ確認"
	log_btn.custom_minimum_size = Vector2(106, 26)
	_style_btn(log_btn, Color(0.52, 0.18, 0.22) if bool(li["can_claim"]) else Color(0.18, 0.16, 0.28), Color(1.0, 0.86, 0.38), Color(1.0, 0.98, 0.88), 10)
	log_btn.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "login"
		_rebuild_all_for_mode()
	)
	top_h.add_child(log_btn)

	var all_b: Button = Button.new()
	all_b.text = "達成を一括受取"
	all_b.custom_minimum_size = Vector2(106, 26)
	all_b.disabled = (GachaSystem.claimable_mission_count() == 0)
	_style_btn(all_b, Color(0.14, 0.40, 0.26), Color(0.56, 0.98, 0.72), Color(1.0, 0.98, 0.90), 10)
	all_b.pressed.connect(func():
		var g: int = GachaSystem.claim_all_missions()
		if g > 0:
			AudioManager.play_se("se_levelup")
			_show_quick_banner("任務報酬：かのうせい ×%d を受け取りました！" % g, Color(0.62, 0.98, 0.76))
			_rebuild_body()
	)
	top_h.add_child(all_b)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	sc.add_child(lv)

	for m in GachaSystem.get_mission_entries():
		var mh: HBoxContainer = HBoxContainer.new()
		mh.add_theme_constant_override("separation", 6)
		lv.add_child(mh)
		var ml: Label = Label.new()
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.add_theme_font_size_override("font_size", 10)
		ml.add_theme_color_override("font_color", Color(0.60, 0.62, 0.68) if bool(m["claimed"]) else (Color(1.0, 0.94, 0.56) if bool(m["ready"]) else Color(0.92, 0.90, 0.96)))
		ml.text = "%s  （%d / %d）  報酬：かのうせい×%d" % [str(m["title"]), int(m["cur"]), int(m["goal"]), int(m["orbs"])]
		mh.add_child(ml)

		var cb: Button = Button.new()
		cb.custom_minimum_size = Vector2(78, 24)
		if bool(m["claimed"]):
			cb.text = "受取済"
			cb.disabled = true
			_style_btn(cb, Color(0.14, 0.14, 0.18), Color(0.36, 0.36, 0.44), Color(0.62, 0.62, 0.68), 9)
		elif bool(m["ready"]):
			cb.text = "受け取る！"
			_style_btn(cb, Color(0.16, 0.44, 0.26), Color(0.98, 0.88, 0.42), Color(1.0, 0.98, 0.90), 9)
			var mk: String = str(m["kind"])
			var mid: String = str(m["id"])
			cb.pressed.connect(func():
				var r: Dictionary = GachaSystem.claim_mission(mk, mid)
				if bool(r.get("ok", false)):
					AudioManager.play_se("se_coin")
					_show_quick_banner("かのうせい ×%d を獲得！" % int(r["orbs"]), Color(0.62, 0.98, 0.76))
					_rebuild_body()
			)
		else:
			cb.text = "進行中"
			cb.disabled = true
			_style_btn(cb, Color(0.14, 0.12, 0.22), Color(0.42, 0.38, 0.56), Color(0.76, 0.74, 0.86), 9)
		mh.add_child(cb)


# ==============================================================================
# TAB 4: RATES & HISTORY（提供割合・孵化履歴）
# ==============================================================================
func _build_info_tab() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 8)
	_body_box.add_child(hb)

	var left: PanelContainer = PanelContainer.new()
	left.custom_minimum_size = Vector2(262, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.16, 0.92), Color(0.72, 0.60, 0.36), 2, 5))
	hb.add_child(left)

	var rl: Label = Label.new()
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.add_theme_font_size_override("font_size", 10)
	rl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.84))
	rl.text = "【提供割合 ＆ 天井「ひつぜんせい」】\n\n★★★★★ 極光スキン：0.5%（1/200）\n　→ 90回ごとに確定天井（ひつぜんせい）\n\n★★★★ 衣装スキン：4.0%（1/25）\n　→ 10回ごとに確定天井（ひつぜんせい）\n\n★★★ アイテム：95.5%\n\n【重複救済】\n所持済みスキンは「きおくの殻」に変換：\n★4重複＝10個 ／ ★5重複＝50個\n交換所で未所持スキンと直接交換できます！\n\n【かのうせいの入手先】\n・ログインボーナス（連続で増量！）\n・デイリー＆実績任務／道中の光る石\n・戦闘ドロップ＆ボス撃破報酬\n・くじ引き堂ボス撃破後、びろびろ購入"
	left.add_child(rl)

	var right: PanelContainer = PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.06, 0.15, 0.92), Color(0.54, 0.48, 0.72), 2, 5))
	hb.add_child(right)

	var rv: VBoxContainer = VBoxContainer.new()
	right.add_child(rv)
	var hl: Label = Label.new()
	hl.add_theme_font_size_override("font_size", 10)
	hl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	hl.text = "【直近の孵化履歴（最大50件）】"
	rv.add_child(hl)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(hv)

	var hist: Array = GachaSystem.history()
	if hist.is_empty():
		var el: Label = Label.new()
		el.add_theme_font_size_override("font_size", 10)
		el.add_theme_color_override("font_color", Color(0.70, 0.68, 0.78))
		el.text = "まだ孵化履歴がありません。"
		hv.add_child(el)
	else:
		for h in hist:
			var r_n: int = int(h.get("r", 3))
			var ln: Label = Label.new()
			ln.add_theme_font_size_override("font_size", 9)
			ln.add_theme_color_override("font_color", Color(1.0, 0.74, 0.92) if r_n == 5 else (Color(1.0, 0.86, 0.42) if r_n == 4 else Color(0.84, 0.86, 0.92)))
			var pt: String = "[天井]" if bool(h.get("pity", false)) else ""
			ln.text = "%s  ★%d%s  %s" % [str(h.get("t", "")), r_n, pt, str(h.get("name", ""))]
			hv.add_child(ln)


# ==============================================================================
# MODE: SKINS（『すがた見の鏡』 — スキン変更所）
# ==============================================================================
func _build_skins_view() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 6)
	_body_box.add_child(vb)

	# Character tabs
	var ch_h: HBoxContainer = HBoxContainer.new()
	ch_h.add_theme_constant_override("separation", 6)
	vb.add_child(ch_h)
	for cid in GachaSystem.CHAR_ORDER:
		var cb: Button = Button.new()
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 26)
		var is_sel: bool = (cid == _skin_char)
		var eq_id: String = GachaSystem.equipped_skin_id(cid)
		cb.text = "%s%s" % [str(GachaSystem.CHAR_NAMES[cid]), " ★" if eq_id != "" else ""]
		_style_btn(cb, Color(0.28, 0.16, 0.42) if is_sel else Color(0.12, 0.09, 0.20), Color(1.0, 0.86, 0.42) if is_sel else Color(0.46, 0.40, 0.62), Color(1.0, 0.96, 0.82), 11)
		var c_cap: String = cid
		cb.pressed.connect(func():
			AudioManager.play_se("se_cursor")
			_skin_char = c_cap
			_skin_sel_id = GachaSystem.equipped_skin_id(c_cap)
			_rebuild_body()
		)
		ch_h.add_child(cb)

	if _skin_sel_id != "":
		var chk: Dictionary = GachaSystem.get_skin_def(_skin_sel_id)
		if chk.is_empty() or str(chk["char"]) != _skin_char:
			_skin_sel_id = GachaSystem.equipped_skin_id(_skin_char)

	var main_h: HBoxContainer = HBoxContainer.new()
	main_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_h.add_theme_constant_override("separation", 8)
	vb.add_child(main_h)

	# Left preview panel
	var prev_p: PanelContainer = PanelContainer.new()
	prev_p.custom_minimum_size = Vector2(240, 0)
	prev_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_p.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.17, 0.94), Color(0.90, 0.76, 0.38), 2, 6))
	main_h.add_child(prev_p)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 4)
	prev_p.add_child(pv)

	var def_tex_map: Dictionary = {
		"beni": "res://art/characters/face_beni.png",
		"rou": "res://art/characters/face_rou.png",
		"koorogi": "res://art/characters/face_koorogi.png",
		"kami": "res://art/characters/face_kami.png",
	}
	var cur_sd: Dictionary = GachaSystem.get_skin_def(_skin_sel_id) if _skin_sel_id != "" else {}
	var is_owned: bool = true if _skin_sel_id == "" else GachaSystem.has_skin(_skin_sel_id)
	var is_equipped: bool = (_skin_sel_id == GachaSystem.equipped_skin_id(_skin_char))

	var p_img: TextureRect = TextureRect.new()
	p_img.custom_minimum_size = Vector2(130, 130)
	p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p_img.texture = _tex(str(cur_sd["tex"]) if not cur_sd.is_empty() else str(def_tex_map[_skin_char]))
	p_img.modulate = Color(1, 1, 1, 1) if is_owned else Color(0.18, 0.16, 0.24, 0.92)
	pv.add_child(p_img)

	var p_nm: Label = Label.new()
	p_nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_nm.add_theme_font_size_override("font_size", 11)
	p_nm.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	p_nm.text = ("%s %s" % ["★".repeat(int(cur_sd["star"])), str(cur_sd["name"])]) if not cur_sd.is_empty() else ("%s（本来のすがた）" % str(GachaSystem.CHAR_NAMES[_skin_char]))
	pv.add_child(p_nm)

	var p_q: Label = Label.new()
	p_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_q.add_theme_font_size_override("font_size", 9)
	p_q.add_theme_color_override("font_color", Color(0.84, 0.82, 0.94))
	p_q.text = str(cur_sd["quote"]) if (not cur_sd.is_empty() and is_owned) else ("未所持（かのうせい孵化機・殻の交換所で入手）" if not is_owned else "旅立ちのときの、見慣れたすがた。")
	pv.add_child(p_q)

	var eq_btn: Button = Button.new()
	eq_btn.custom_minimum_size = Vector2(190, 28)
	eq_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if is_equipped:
		eq_btn.text = "✓ 現在このすがたです"
		eq_btn.disabled = true
		_style_btn(eq_btn, Color(0.16, 0.16, 0.22), Color(0.46, 0.46, 0.54), Color(0.76, 0.78, 0.84), 10)
	elif not is_owned:
		eq_btn.text = "未所持（ガチャで孵化しよう）"
		eq_btn.disabled = true
		_style_btn(eq_btn, Color(0.16, 0.12, 0.18), Color(0.46, 0.34, 0.48), Color(0.74, 0.66, 0.78), 10)
	else:
		eq_btn.text = "★ このすがたに着替える！"
		_style_btn(eq_btn, Color(0.18, 0.42, 0.24), Color(1.0, 0.86, 0.42), Color(1.0, 0.98, 0.90), 11)
		eq_btn.pressed.connect(func():
			GachaSystem.equip_skin(_skin_char, _skin_sel_id)
			AudioManager.play_se("se_levelup")
			_rebuild_body()
		)
	pv.add_child(eq_btn)

	# Right list of skins for this character
	var r_v: VBoxContainer = VBoxContainer.new()
	r_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_v.add_theme_constant_override("separation", 5)
	main_h.add_child(r_v)

	var entries: Array = [{"id": "", "star": 0, "name": "%s（本来のすがた）" % str(GachaSystem.CHAR_NAMES[_skin_char])}]
	for s in GachaSystem.skins_for_char(_skin_char):
		entries.append(s)

	var eq_now: String = GachaSystem.equipped_skin_id(_skin_char)
	for ent in entries:
		var eid: String = str(ent["id"])
		var own_e: bool = (eid == "" or GachaSystem.has_skin(eid))
		var sel_e: bool = (eid == _skin_sel_id)
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var st_tag: String = "【★%d】" % int(ent["star"]) if int(ent["star"]) > 0 else "【標準】"
		var state_tag: String = "  [装備中]" if eid == eq_now else ("" if own_e else "  [未所持]")
		b.text = "  %s %s%s" % [st_tag, str(ent["name"]), state_tag]
		var bg_c: Color = Color(0.28, 0.16, 0.42) if sel_e else (Color(0.12, 0.10, 0.22) if own_e else Color(0.08, 0.07, 0.12))
		var bd_c: Color = Color(1.0, 0.86, 0.38) if sel_e else (Color(0.92, 0.72, 0.38) if int(ent["star"]) == 5 else Color(0.48, 0.44, 0.64))
		var tx_c: Color = Color(1.0, 0.96, 0.80) if own_e else Color(0.56, 0.54, 0.64)
		_style_btn(b, bg_c, bd_c, tx_c, 10)
		var cap_id: String = eid
		b.pressed.connect(func():
			AudioManager.play_se("se_cursor")
			_skin_sel_id = cap_id
			_rebuild_body()
		)
		r_v.add_child(b)

	var foot: HBoxContainer = HBoxContainer.new()
	r_v.add_child(foot)
	var cnt_l: Label = Label.new()
	cnt_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cnt_l.add_theme_font_size_override("font_size", 10)
	cnt_l.add_theme_color_override("font_color", Color(0.86, 0.84, 0.94))
	cnt_l.text = "全スキン収集率：%d / %d種" % [GachaSystem.owned_skin_count(), GachaSystem.SKINS.size()]
	foot.add_child(cnt_l)

	var to_gacha: Button = Button.new()
	to_gacha.text = "★ 孵化機（ガチャ）へ"
	to_gacha.custom_minimum_size = Vector2(138, 26)
	_style_btn(to_gacha, Color(0.48, 0.14, 0.22), Color(1.0, 0.86, 0.38), Color(1.0, 0.98, 0.88), 10)
	to_gacha.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "gacha"
		_cur_tab = "pull"
		_rebuild_all_for_mode()
	)
	foot.add_child(to_gacha)


# ==============================================================================
# MODE: LOGIN BONUS STAMP CARD（連続ログインボーナス）
# ==============================================================================
func _build_login_view() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 8)
	_body_box.add_child(vb)

	var li: Dictionary = GachaSystem.login_info()
	var can_c: bool = bool(li["can_claim"])
	var cur_streak: int = int(li["streak"])
	var next_day: int = (int(li["day_idx"]) % 7) + 1 if can_c else int(li["day_idx"])
	var preview_streak: int = cur_streak + 1 if (can_c and str(li["last_date"]) != "" and GachaSystem._ymd_to_jdn(GachaSystem.today_str()) - GachaSystem._ymd_to_jdn(str(li["last_date"])) == 1) else (1 if can_c else cur_streak)
	var bonus_now: int = GachaSystem.streak_bonus_orbs(preview_streak)

	var head_l: Label = Label.new()
	head_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head_l.add_theme_font_size_override("font_size", 11)
	head_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	head_l.text = "連続ログイン：%d日目（連続ボーナス：かのうせい +%d個！）　／　累計：%d日" % [preview_streak, bonus_now, int(li["total"]) + (1 if can_c else 0)]
	vb.add_child(head_l)

	# 7-Day Stamp Grid (4 top + 3 bottom centered)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)

	for i in range(GachaSystem.LOGIN_TABLE.size()):
		var row: Dictionary = GachaSystem.LOGIN_TABLE[i]
		var dnum: int = int(row["day"])
		var stamped: bool = (dnum < next_day) or (dnum == next_day and not can_c)
		var is_today: bool = (dnum == next_day and can_c)
		var p: PanelContainer = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bg: Color = Color(0.28, 0.14, 0.24, 0.96) if is_today else (Color(0.10, 0.20, 0.14, 0.92) if stamped else Color(0.09, 0.08, 0.16, 0.90))
		var bd: Color = Color(1.0, 0.88, 0.36) if is_today else (Color(0.46, 0.86, 0.56) if stamped else Color(0.46, 0.42, 0.60))
		p.add_theme_stylebox_override("panel", _make_style(bg, bd, 3 if is_today else 1, 5))
		grid.add_child(p)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 2)
		p.add_child(cv)

		var dl: Label = Label.new()
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_size_override("font_size", 10)
		dl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46) if is_today else (Color(0.56, 0.96, 0.66) if stamped else Color(0.86, 0.84, 0.94)))
		dl.text = "%d日目%s" % [dnum, " ★TODAY!" if is_today else (" ✓済" if stamped else "")]
		cv.add_child(dl)

		var itr: TextureRect = TextureRect.new()
		itr.custom_minimum_size = Vector2(36, 36)
		itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		itr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		itr.texture = _tex("res://art/npcs/obj_kanousei_orb.png")
		cv.add_child(itr)

		var rl: Label = Label.new()
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_font_size_override("font_size", 8)
		rl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
		rl.text = str(row["label"])
		cv.add_child(rl)

	# Streak bonus explainer cell (8th slot in 4x2 grid!)
	var sp_p: PanelContainer = PanelContainer.new()
	sp_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp_p.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.10, 0.24, 0.92), Color(0.86, 0.72, 0.42), 2, 5))
	grid.add_child(sp_p)
	var sp_l: Label = Label.new()
	sp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sp_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sp_l.add_theme_font_size_override("font_size", 8)
	sp_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	sp_l.text = "【連続ボーナス】\n2〜6日連続：+1個\n7〜13日連続：+2個\n14日〜連続：+3個\n毎日ログインで\n7日目に10連分！"
	sp_p.add_child(sp_l)

	# Claim Button
	var bh: HBoxContainer = HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 10)
	vb.add_child(bh)

	var claim_btn: Button = Button.new()
	claim_btn.custom_minimum_size = Vector2(280, 34)
	if can_c:
		claim_btn.text = "★ 本日のログインボーナスを受け取る！ ★"
		_style_btn(claim_btn, Color(0.54, 0.16, 0.22), Color(1.0, 0.88, 0.36), Color(1.0, 0.98, 0.88), 11)
		claim_btn.pressed.connect(func():
			var res: Dictionary = GachaSystem.claim_login_bonus()
			if bool(res.get("ok", false)):
				AudioManager.play_se("se_levelup")
				_show_quick_banner("連続%d日目！ かのうせい ×%d を受け取った！" % [int(res["streak"]), int(res["total_orbs"])], Color(1.0, 0.92, 0.46))
				_rebuild_body()
		)
	else:
		claim_btn.text = "✓ 本日のログインボーナスは受け取り済み"
		claim_btn.disabled = true
		_style_btn(claim_btn, Color(0.14, 0.22, 0.16), Color(0.46, 0.78, 0.56), Color(0.84, 0.96, 0.86), 10)
	bh.add_child(claim_btn)

	var done_btn: Button = Button.new()
	done_btn.text = "冒険へ"
	done_btn.custom_minimum_size = Vector2(100, 34)
	_style_btn(done_btn, Color(0.16, 0.14, 0.28), Color(0.72, 0.66, 0.88), Color(0.96, 0.94, 1.0), 11)
	done_btn.pressed.connect(_close)
	bh.add_child(done_btn)


# ==============================================================================
# PROCESS TICK (Showcase rotation + 60 FPS Hatching Animation)
# ==============================================================================
func _process(delta: float) -> void:
	if _closed:
		return
	if mode == "gacha" and _cur_tab == "pull" and not _fx_active and _sc_img != null:
		_showcase_t += delta
		if _showcase_t >= 3.4:
			_showcase_t = 0.0
			_showcase_idx = (_showcase_idx + 1) % 4
			_update_showcase()

	if _fx_active and _fx_canvas != null:
		_fx_t += delta
		_fx_canvas.queue_redraw()
		if _fx_phase == 0:
			if _fx_t >= 0.85 and not _fx_se_flags.has("crack"):
				_fx_se_flags["crack"] = true
				AudioManager.play_se("se_pot_open")
			if _fx_max_star >= 4 and _fx_t >= 1.05 and not _fx_se_flags.has("gold"):
				_fx_se_flags["gold"] = true
				AudioManager.play_se("se_sand_get")
			if _fx_max_star == 5 and _fx_t >= 1.35 and not _fx_se_flags.has("s5"):
				_fx_se_flags["s5"] = true
				AudioManager.play_se("se_levelup")
			var dur: float = 3.05 if _fx_max_star == 5 else (2.15 if _fx_max_star == 4 else 1.65)
			if _fx_t >= dur:
				_reveal_hatch_results()
