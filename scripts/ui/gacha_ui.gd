extends CanvasLayer

## 『うんめい』（かのうせい → げんじつせい 孵化）・『どらまつるぎー』（衣装＆凸）・『れきし』（ログボ＆任務）・くじ引き堂交換所
## mode: "gacha" / "skins" / "login" / "missions" / "kujibiki_shop"

signal done

const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")
const GachaSfx = preload("res://scripts/ui/gacha_sfx.gd")

var mode: String = "gacha"

var _closed: bool = false
var _sfx: Node = null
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
var _sc_badge: Label = null

# Skin changer state
var _skin_char: String = "beni"
var _skin_sel_id: String = ""
var _skin_scroll_y: int = 0
var _skin_scroll_node: ScrollContainer = null
var _skin_preview_dir: int = 0  # 0=前, 2=横, 3=後

# Hatching cinematic state
var _fx_overlay: Control = null
var _fx_canvas: Control = null
var _fx_result_box: Control = null
var _fx_skip_btn: Button = null
var _fx_active: bool = false
var _fx_t: float = 0.0
var _fx_reveal_t: float = 0.0
var _fx_phase: int = 0  # 0=animating, 1=revealed
var _fx_max_star: int = 3
var _fx_has_lb: bool = false
var _fx_results: Array = []
var _fx_particles: Array = []
var _fx_stars: Array = []
var _fx_comets: Array = []
var _fx_shatter_rays: Array = []
var _fx_shards: Array = []
var _fx_slashes: Array = []
var _fx_celebrate: Array = []
var _fx_card_nodes: Array = []
var _fx_se_flags: Dictionary = {}
var _fx_was_10: bool = false


func _ready() -> void:
	layer = 64
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx = GachaSfx.new()
	add_child(_sfx)
	if mode == "missions":
		mode = "gacha"
		_cur_tab = "missions"
	_build_root()


func _play_sfx(id: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if _sfx != null and is_instance_valid(_sfx) and _sfx.has_method("play"):
		_sfx.play(id, vol_db, pitch)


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


func _widen_scroll(sc: ScrollContainer) -> void:
	var vsb: VScrollBar = sc.get_v_scroll_bar()
	if vsb != null:
		vsb.custom_minimum_size = Vector2(18, 0)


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
	var bg_t: Texture2D = _tex("res://art/backgrounds/bg_battle_ch5.png")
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
	icon_tr.custom_minimum_size = Vector2(24, 24)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if mode == "skins":
		icon_tr.texture = _tex("res://art/npcs/obj_skin_mirror.png")
	elif mode == "login" or (mode == "gacha" and _cur_tab == "missions"):
		icon_tr.texture = _tex("res://art/npcs/obj_history_lectern.png")
	elif mode == "kujibiki_shop":
		icon_tr.texture = _tex("res://art/npcs/obj_kanousei_orb.png")
	else:
		icon_tr.texture = _tex("res://art/npcs/obj_gacha_machine.png")
	head.add_child(icon_tr)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	if mode == "skins":
		title_lbl.text = "◆ どらまつるぎー ―― 衣装・凸（全%d種）" % GachaSystem.SKINS.size()
	elif mode == "login":
		title_lbl.text = "◆ れきし ―― 日めくりログインボーナス"
	elif mode == "kujibiki_shop":
		title_lbl.text = "◆ くじびき堂 ―― ちいさな産婆の「かのうせい」交換所"
	else:
		title_lbl.text = "◆ うんめい ―― げんじつせい召喚"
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
	_tab_btns.clear()
	if mode == "gacha":
		var th: HBoxContainer = HBoxContainer.new()
		th.add_theme_constant_override("separation", 5)
		rv.add_child(th)
		var tabs: Array = [
			["pull", "★ うんめい"],
			["exchange", "◆ 殻の交換・凸"],
			["missions", "✦ れきし（任務）"],
			["info", "？ 割合・凸・履歴"],
		]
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
		if mode == "kujibiki_shop":
			_medal_lbl.text = "│ びろびろ：%d" % int(Game.birobiro)
		else:
			_medal_lbl.text = "│ 殻：%d" % GachaSystem.medals()
	var mcnt: int = GachaSystem.claimable_mission_count() + (1 if GachaSystem.can_claim_login() else 0)
	for pair in _tab_btns:
		var tk: String = str(pair[0])
		var tb: Button = pair[1]
		if tk == "missions":
			tb.text = ("✦ れきし (%d!)" % mcnt) if mcnt > 0 else "✦ れきし（任務）"
		var active: bool = (tk == _cur_tab)
		var bg: Color = Color(0.28, 0.16, 0.42) if active else Color(0.11, 0.08, 0.18)
		var bd: Color = Color(1.0, 0.86, 0.42) if active else Color(0.46, 0.38, 0.62)
		_style_btn(tb, bg, bd, Color(1.0, 0.96, 0.78) if active else Color(0.84, 0.80, 0.92), 10)


func _clear_body() -> void:
	if _skin_scroll_node != null and is_instance_valid(_skin_scroll_node):
		_skin_scroll_y = _skin_scroll_node.scroll_vertical
	_skin_scroll_node = null
	for c in _body_box.get_children():
		c.queue_free()
	_sc_img = null
	_sc_name = null
	_sc_quote = null
	_sc_badge = null


func _rebuild_body() -> void:
	_clear_body()
	_refresh_header()
	if mode == "login":
		_build_login_view()
	elif mode == "skins":
		_build_skins_view()
	elif mode == "kujibiki_shop":
		_build_kujibiki_shop_view()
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

	_sc_badge = Label.new()
	_sc_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sc_badge.add_theme_font_size_override("font_size", 10)
	_sc_badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	_sc_badge.text = "★★★★★ 極光スキン (1/12) ★★★★★"
	sc_v.add_child(_sc_badge)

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
		var cnt5: int = maxi(1, _star5_list().size())
		_showcase_idx = (_showcase_idx + cnt5 - 1) % cnt5
		_showcase_t = 0.0
		_update_showcase()
	)
	sc_ctrl.add_child(prev_b)
	var next_b: Button = Button.new()
	next_b.text = "つぎ ▶"
	next_b.custom_minimum_size = Vector2(64, 22)
	_style_btn(next_b, Color(0.16, 0.12, 0.28), Color(0.68, 0.56, 0.86), Color(0.95, 0.92, 1.0), 9)
	next_b.pressed.connect(func():
		var cnt5: int = maxi(1, _star5_list().size())
		_showcase_idx = (_showcase_idx + 1) % cnt5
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
	lore.text = "『うんめい』を紡ぎ、「かのうせい」から「げんじつせい」を孵す。\n★3：旅のアイテム ／ ★4・★5：全%d種衣装（重複で凸＋強化！）" % GachaSystem.SKINS.size()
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
		free_btn.text = "✦ 1日1回 無料『うんめい』！（かのうせい消費 0） ✦"
		_style_btn(free_btn, Color(0.10, 0.40, 0.28), Color(0.46, 0.98, 0.72), Color(1.0, 1.0, 0.92), 11)
		free_btn.pressed.connect(func(): _do_pull(1, true))
	else:
		free_btn.text = "✦ 本日の無料『うんめい』は 受け取り済み（明日復活！）"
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
	p1_btn.text = "1連『うんめい』\n（かのうせい ×1）"
	_style_btn(p1_btn, Color(0.16, 0.24, 0.46), Color(0.62, 0.86, 1.0), Color(0.96, 0.98, 1.0), 11)
	p1_btn.pressed.connect(func(): _do_pull(1, false))
	pull_h.add_child(p1_btn)

	var p10_btn: Button = Button.new()
	p10_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p10_btn.custom_minimum_size = Vector2(0, 48)
	p10_btn.text = "★ 10連『うんめい』 ★\n（かのうせい ×10・★4以上確定！）"
	_style_btn(p10_btn, Color(0.56, 0.14, 0.22), Color(1.0, 0.86, 0.36), Color(1.0, 0.98, 0.86), 11)
	p10_btn.pressed.connect(func(): _do_pull(10, false))
	pull_h.add_child(p10_btn)

	# Bottom Row: Skin collection + Total 凸 + Jump to Dramaturgy
	var foot_h: HBoxContainer = HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 6)
	rv.add_child(foot_h)

	var col_lbl: Label = Label.new()
	col_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_lbl.add_theme_font_size_override("font_size", 10)
	col_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.96))
	col_lbl.text = "衣装：%d/%d種 │ 累計凸：%d（完凸:%d）" % [GachaSystem.owned_skin_count(), GachaSystem.SKINS.size(), GachaSystem.total_lb_count(), GachaSystem.max_lb_skin_count()]
	foot_h.add_child(col_lbl)

	var skin_jump: Button = Button.new()
	skin_jump.text = "◆ どらまつるぎーへ"
	skin_jump.custom_minimum_size = Vector2(126, 26)
	_style_btn(skin_jump, Color(0.24, 0.16, 0.38), Color(0.86, 0.72, 0.42), Color(1.0, 0.94, 0.78), 10)
	skin_jump.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "skins"
		_rebuild_all_for_mode()
	)
	foot_h.add_child(skin_jump)


func _rebuild_all_for_mode() -> void:
	for c in get_children():
		if c == _sfx:
			continue
		c.queue_free()
	_fx_overlay = null
	_fx_canvas = null
	_fx_result_box = null
	_fx_active = false
	_build_root()


func _star5_list() -> Array:
	var star5s: Array = []
	for s in GachaSystem.SKINS:
		if int(s["star"]) == 5:
			star5s.append(s)
	return star5s


func _update_showcase() -> void:
	if _sc_img == null:
		return
	var star5s: Array = _star5_list()
	if star5s.is_empty():
		return
	var idx: int = _showcase_idx % star5s.size()
	var sd: Dictionary = star5s[idx]
	if _sc_badge != null:
		_sc_badge.text = "★★★★★ 極光衣装 (%d/%d) ★★★★★" % [idx + 1, star5s.size()]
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
	_fx_has_lb = false
	for r in _fx_results:
		if bool(r.get("lb_up", false)):
			_fx_has_lb = true
			break
	_fx_was_10 = (count == 10)
	_start_hatch_cinematic()


func _show_quick_banner(msg: String, col: Color) -> void:
	var p: PanelContainer = PanelContainer.new()
	p.position = Vector2(110, 148)
	p.size = Vector2(420, 58)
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
	tw.tween_interval(1.45)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


# ==============================================================================
# HYPER-KINETIC THEATRICAL DESTINY CINEMATIC（『うんめい』：激しい動き＆合成SE演出）
# ==============================================================================
func _fx_duration() -> float:
	if _fx_max_star == 5:
		return 4.35
	if _fx_max_star == 4:
		return 3.05
	return 2.25


func _start_hatch_cinematic() -> void:
	_close_fx_overlay()
	_fx_active = true
	_fx_t = 0.0
	_fx_reveal_t = 0.0
	_fx_phase = 0
	_fx_se_flags.clear()
	_fx_particles.clear()
	_fx_stars.clear()
	_fx_comets.clear()
	_fx_shatter_rays.clear()
	_fx_shards.clear()
	_fx_slashes.clear()
	_fx_celebrate.clear()
	_fx_card_nodes.clear()

	# 1) 110 twinkling cosmic background stars
	for _si in range(110):
		_fx_stars.append({
			"x": randf_range(0.0, 640.0),
			"y": randf_range(0.0, 360.0),
			"sz": randf_range(0.9, 2.8),
			"ph": randf() * TAU,
			"sp": randf_range(2.6, 8.5),
			"tint": Color.from_hsv(randf_range(0.50, 0.95), randf_range(0.10, 0.45), 1.0),
		})

	# 2) 12 high-speed diagonal shooting comets
	for _ci in range(12):
		_fx_comets.append({
			"x0": randf_range(-80.0, 560.0),
			"y0": randf_range(-40.0, 140.0),
			"vx": randf_range(340.0, 560.0),
			"vy": randf_range(150.0, 260.0),
			"t0": randf_range(0.02, 2.5),
			"len": randf_range(52.0, 108.0),
		})

	# 3) Up to 160 high-velocity converging vortex motes, starbursts & streaks
	var pcount: int = 160 if _fx_max_star == 5 else (105 if _fx_max_star == 4 else 65)
	var pal5: Array = [
		Color(1.0, 0.88, 0.34), Color(1.0, 0.42, 0.72), Color(0.42, 0.94, 1.0),
		Color(0.94, 0.62, 1.0), Color(1.0, 0.98, 0.82), Color(0.56, 1.0, 0.78),
	]
	for i in range(pcount):
		var ang: float = randf() * TAU
		var spd: float = randf_range(115.0, 360.0)
		var col: Color = Color(0.58, 0.88, 1.0) if (i % 3 != 0) else Color(0.86, 0.96, 1.0)
		if _fx_max_star == 4:
			col = Color(1.0, 0.86, 0.32) if (i % 2 == 0) else Color(1.0, 0.96, 0.70)
		elif _fx_max_star == 5:
			col = pal5[i % pal5.size()]
		_fx_particles.append({
			"a": ang, "r0": randf_range(130.0, 360.0), "spd": spd,
			"sz": randf_range(2.2, 6.8), "col": col, "ph": randf() * TAU,
			"kind": i % 3,
		})

	# 4) 24 full-screen crystal shatter crack rays (★5 time-freeze destiny break!)
	for si2 in range(24):
		var ba: float = float(si2) * TAU / 24.0 + randf_range(-0.10, 0.10)
		var segs: Array = []
		var r_cur: float = 16.0
		var a_cur: float = ba
		for _k in range(6):
			r_cur += randf_range(46.0, 74.0)
			a_cur += randf_range(-0.14, 0.14)
			segs.append(Vector2(cos(a_cur), sin(a_cur)) * r_cur)
		_fx_shatter_rays.append(segs)

	# 5) 26 explosive flying physical eggshell shards (gravity + spin on split!)
	for shi in range(26):
		var sa: float = randf() * TAU
		var sp: float = randf_range(220.0, 520.0)
		_fx_shards.append({
			"vx": cos(sa) * sp,
			"vy": sin(sa) * sp - randf_range(70.0, 170.0),
			"rot0": randf() * TAU,
			"vrot": randf_range(-16.0, 16.0),
			"sz": randf_range(7.0, 18.0),
			"col": pal5[shi % pal5.size()] if _fx_max_star == 5 else (Color(1.0, 0.92, 0.56) if _fx_max_star == 4 else Color(0.92, 0.96, 1.0)),
		})

	# 6) Dramatic diagonal flash slashes across screen on crack / upgrade moments!
	_fx_slashes = [
		{"t0": 0.85, "dur": 0.24, "a": -0.42, "col": Color(0.84, 0.96, 1.0)},
		{"t0": 1.12, "dur": 0.30, "a": 0.48,  "col": Color(1.0, 0.92, 0.42), "min_star": 4},
		{"t0": 1.24, "dur": 0.28, "a": -0.58, "col": Color(1.0, 0.84, 0.28), "min_star": 4},
		{"t0": 1.72, "dur": 0.34, "a": -0.35, "col": Color(1.0, 0.62, 0.92), "min_star": 5},
		{"t0": 1.84, "dur": 0.34, "a": 0.38,  "col": Color(0.54, 0.96, 1.0), "min_star": 5},
	]

	# 7) 105 celebratory floating feathers & star-confetti for the reveal screen
	for ci2 in range(105):
		var ccol: Color = Color(0.62, 0.88, 1.0)
		if _fx_max_star == 4:
			ccol = Color(1.0, 0.88, 0.34) if (ci2 % 2 == 0) else Color(1.0, 0.96, 0.78)
		elif _fx_max_star == 5:
			ccol = pal5[ci2 % pal5.size()]
		_fx_celebrate.append({
			"x": randf_range(12.0, 628.0),
			"y": randf_range(0.0, 360.0),
			"vy": randf_range(-58.0, -18.0),
			"vx": randf_range(-24.0, 24.0),
			"sz": randf_range(2.2, 5.8),
			"ph": randf() * TAU,
			"col": ccol,
			"kind": ci2 % 3,
		})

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
	_style_btn(_fx_skip_btn, Color(0.14, 0.10, 0.24, 0.92), Color(0.86, 0.72, 0.42), Color(1.0, 0.96, 0.86), 10)
	_fx_skip_btn.pressed.connect(_skip_cinematic)
	_fx_overlay.add_child(_fx_skip_btn)

	_play_sfx("summon_whoosh", 1.5)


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
	_fx_card_nodes.clear()
	_fx_active = false
	_rebuild_body()


func _draw_star_flare(pos: Vector2, sz: float, col: Color) -> void:
	_fx_canvas.draw_line(pos + Vector2(-sz * 2.1, 0), pos + Vector2(sz * 2.1, 0), col, maxf(1.2, sz * 0.42))
	_fx_canvas.draw_line(pos + Vector2(0, -sz * 2.1), pos + Vector2(0, sz * 2.1), col, maxf(1.2, sz * 0.42))
	_fx_canvas.draw_circle(pos, sz * 0.55, Color(1.0, 1.0, 1.0, col.a))


func _draw_jagged_bolt(p0: Vector2, p1: Vector2, col: Color, width: float, seed_val: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([p0])
	var dir: Vector2 = p1 - p0
	var perp: Vector2 = Vector2(-dir.y, dir.x).normalized()
	var steps: int = 6
	for k in range(1, steps):
		var frac: float = float(k) / float(steps)
		var jitter: float = sin(seed_val * 13.7 + float(k) * 5.9) * 16.0
		pts.append(p0.lerp(p1, frac) + perp * jitter)
	pts.append(p1)
	_fx_canvas.draw_polyline(pts, Color(col.r, col.g, col.b, col.a * 0.35), width * 2.8)
	_fx_canvas.draw_polyline(pts, col, width)


func _draw_seraph_wings(origin: Vector2, open_f: float, t: float) -> void:
	# Six symmetrical luminous aurora plumes unfolding behind the hatching egg!
	for side in [-1.0, 1.0]:
		for plume in range(3):
			var base_deg: float = -0.58 + float(plume) * 0.46
			var spread: float = (135.0 - float(plume) * 18.0) * open_f
			var wave: float = sin(t * 5.5 + float(plume) * 1.1) * 0.08
			var ang: float = base_deg + wave
			if side < 0.0:
				ang = PI - ang
			var tip: Vector2 = origin + Vector2(cos(ang), sin(ang)) * spread
			var mid: Vector2 = origin.lerp(tip, 0.52) + Vector2(0.0, -24.0 * open_f)
			var perp: Vector2 = Vector2(-sin(ang), cos(ang)) * (18.0 - float(plume) * 3.0) * open_f
			var poly: PackedVector2Array = PackedVector2Array([
				origin, mid + perp, tip, mid - perp * 0.55
			])
			var hue: float = fmod(0.11 + float(plume) * 0.24 + t * 0.22, 1.0)
			var wc: Color = Color.from_hsv(hue, 0.52, 1.0, 0.34 * open_f)
			var rim: Color = Color(1.0, 0.96, 0.74, 0.82 * open_f)
			_fx_canvas.draw_colored_polygon(poly, wc)
			_fx_canvas.draw_polyline(PackedVector2Array([origin, mid + perp, tip, mid - perp * 0.55, origin]), rim, 1.8)


func _draw_speedlines(origin: Vector2, intensity: float, col: Color, t: float) -> void:
	if intensity <= 0.02:
		return
	var line_n: int = 44
	for i in range(line_n):
		var ang: float = float(i) * TAU / float(line_n) + floor(t * 28.0) * 0.13
		var inner_r: float = lerpf(185.0, 95.0, intensity) + sin(float(i) * 3.7 + t * 24.0) * 28.0
		var outer_r: float = 430.0
		var p0: Vector2 = origin + Vector2(cos(ang), sin(ang)) * inner_r
		var p1: Vector2 = origin + Vector2(cos(ang), sin(ang)) * outer_r
		var w: float = (2.6 if i % 3 == 0 else 1.2) * intensity
		_fx_canvas.draw_line(p0, p1, Color(col.r, col.g, col.b, col.a * intensity * (0.55 if i % 2 == 0 else 0.30)), w)


func _egg_pose_at(et: float, cc: Vector2) -> Dictionary:
	# 卵そのもののダイナミックな軌道・回転・3D擬似自転・伸縮（本体＆残像トレイルで共通使用）
	var pos: Vector2 = cc
	var rot: float = 0.0
	var sx: float = 1.0
	var sy: float = 1.0
	var is_gold: bool = (_fx_max_star >= 4 and et >= 1.12)
	var is_prism: bool = (_fx_max_star == 5 and et >= 2.04)

	if et < 0.40:
		# Stage 1: 宇宙からの螺旋軌道＆高速3回転スピン急降下！
		var df: float = clampf(et / 0.40, 0.0, 1.0)
		var ease_in: float = df * df * df
		var spiral_a: float = lerpf(-PI * 1.45, 0.0, df)
		var spiral_r: float = lerpf(185.0, 0.0, pow(df, 1.6))
		pos = cc + Vector2(sin(spiral_a) * spiral_r, lerpf(-225.0, 0.0, ease_in) - cos(spiral_a) * spiral_r * 0.28)
		rot = lerpf(-TAU * 2.5, 0.0, df)
		sx = lerpf(0.24, 0.82, df)
		sy = lerpf(0.32, 1.32, df)
	elif et < 0.50:
		# Stage 2a: 着地スラム潰れ（極端なスクワッシュ＆傾き）
		var sf: float = (et - 0.40) / 0.10
		var sq: float = sin(sf * PI)
		pos = cc + Vector2(0.0, 14.0 * sq)
		rot = -0.18 * sq
		sx = 1.0 + 0.52 * sq
		sy = 1.0 - 0.42 * sq
	elif et < 0.74:
		# Stage 2b: 反動ハイジャンプ＆空中360°宙返りフリップ！
		var jf: float = (et - 0.50) / 0.24
		var arc_y: float = -sin(jf * PI) * 68.0
		pos = cc + Vector2(sin(jf * PI) * 14.0, arc_y)
		rot = jf * TAU
		var stretch: float = sin(jf * PI)
		sx = 1.0 - 0.14 * stretch
		sy = 1.0 + 0.20 * stretch
	elif et < 0.85:
		# Stage 3a: 生きているように内側から蹴り揺れる大振子ロック！
		var rf: float = et - 0.74
		var rock: float = sin(rf * 44.0)
		pos = cc + Vector2(rock * 18.0, -absf(rock) * 12.0)
		rot = rock * 0.46
		var swell: float = absf(sin(rf * 28.0))
		sx = 1.0 + 0.18 * swell
		sy = 1.0 - 0.12 * swell
	elif et < 1.12:
		# Stage 3b: 亀裂リコイル弾け飛び→斜め傾き激震！
		var cf: float = (et - 0.85) / 0.27
		var kick: float = exp(-cf * 5.2)
		var vib: float = sin(et * 92.0) * (1.0 - kick * 0.4)
		pos = cc + Vector2(-26.0 * kick + vib * 10.0, -22.0 * kick + cos(et * 76.0) * 6.0)
		rot = -0.42 * kick + sin(et * 52.0) * 0.24
		sx = 1.08 + 0.14 * sin(et * 34.0)
		sy = 1.04 - 0.10 * sin(et * 34.0)
	elif is_gold and not (_fx_max_star == 5 and et >= 1.72):
		# Stage 4 (★4以上): 黄金昇格・3D風超高速コマ自転＆浮上ズーム！
		var gf: float = et - 1.12
		var spin_prog: float = clampf(gf / 0.55, 0.0, 1.0)
		var spin_ang: float = pow(spin_prog, 0.75) * TAU * 4.5
		var pseudo_3d: float = cos(spin_ang)
		var base_sc: float = lerpf(1.05, 1.28, spin_prog)
		pos = cc + Vector2(sin(gf * 22.0) * 12.0, -18.0 * sin(minf(1.0, gf / 0.35) * PI * 0.5) + sin(gf * 18.0) * 6.0)
		rot = sin(gf * 28.0) * 0.22
		sx = (0.18 if absf(pseudo_3d) < 0.18 else absf(pseudo_3d)) * (1.0 if pseudo_3d >= 0.0 else -1.0) * base_sc
		sy = (base_sc + (1.0 - absf(pseudo_3d)) * 0.16)
	elif _fx_max_star == 5 and et >= 1.72 and et < 2.04:
		# Stage 5a (★5限定): 世界凍結・無重力浮上＆臨界激震！
		var ff: float = (et - 1.72) / 0.32
		var ease_f: float = 1.0 - pow(1.0 - ff, 2.5)
		pos = cc + Vector2(sin(et * 115.0) * 9.0, lerpf(-12.0, -42.0, ease_f) + cos(et * 98.0) * 6.0)
		rot = lerpf(0.0, -0.26, ease_f) + sin(et * 88.0) * 0.14
		var sc5: float = lerpf(1.22, 1.38, ease_f)
		sx = sc5
		sy = sc5
	elif is_prism:
		# Stage 5b (★5限定): 極光覚醒・8の字大躍動＆3D高速自転＆極大膨張！
		var pf: float = et - 2.04
		var fig_x: float = sin(pf * 13.5) * 38.0
		var fig_y: float = sin(pf * 27.0) * 16.0 - 16.0
		var spin3d: float = cos(pf * 19.0)
		var grow: float = clampf(1.22 + pf * 0.16, 1.22, 1.48)
		pos = cc + Vector2(fig_x, fig_y)
		rot = sin(pf * 13.5) * 0.36
		sx = (0.24 if absf(spin3d) < 0.24 else absf(spin3d)) * (1.0 if spin3d >= 0.0 else -1.0) * grow
		sy = grow + absf(sin(pf * 26.0)) * 0.14
	else:
		# ★3 終盤：破裂直前の激しい揺れ＆膨張
		var tf: float = et - 1.12
		var rock3: float = sin(et * 46.0)
		pos = cc + Vector2(rock3 * 20.0, sin(et * 34.0) * 10.0)
		rot = rock3 * 0.38
		var swell3: float = 1.08 + tf * 0.18 + sin(et * 28.0) * 0.12
		sx = swell3
		sy = swell3 * 0.96

	return {"pos": pos, "rot": rot, "scale": Vector2(sx, sy)}


func _draw_hatch_fx() -> void:
	if _fx_canvas == null:
		return
	var sz: Vector2 = _fx_canvas.size
	var c: Vector2 = sz * 0.5
	var fnt: Font = ThemeDB.fallback_font
	var t: float = _fx_t
	var dur: float = _fx_duration()

	# --- Deep Cosmos Backdrop ---
	var bg_col: Color = Color(0.018, 0.014, 0.055, 0.97)
	if _fx_phase == 0 and _fx_max_star == 5 and t >= 1.72 and t < 2.04:
		bg_col = Color(0.004, 0.002, 0.010, 0.996)
	elif _fx_phase == 0 and _fx_max_star == 5 and t >= 2.04:
		bg_col = Color(0.036, 0.010, 0.082, 0.98)
	elif _fx_phase == 0 and _fx_max_star == 4 and t >= 1.12:
		bg_col = Color(0.052, 0.030, 0.012, 0.97)
	_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), bg_col)

	# Twinkling multi-depth starfield
	for st in _fx_stars:
		var tw: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * float(st["sp"]) + float(st["ph"])))
		var sc_c: Color = st["tint"]
		_fx_canvas.draw_circle(Vector2(float(st["x"]), float(st["y"])), float(st["sz"]), Color(sc_c.r, sc_c.g, sc_c.b, tw * 0.85))

	# ================= PHASE 1: CELEBRATORY REVEAL BACKDROP =================
	if _fx_phase == 1:
		var rt: float = _fx_reveal_t
		var ray_n: int = 28 if _fx_max_star == 5 else (18 if _fx_max_star == 4 else 12)
		for ri in range(ray_n):
			var ra: float = rt * (0.78 if _fx_max_star == 5 else 0.44) + float(ri) * TAU / float(ray_n)
			var rcol: Color = Color(0.46, 0.72, 1.0, 0.09)
			if _fx_max_star == 4:
				rcol = Color(1.0, 0.86, 0.34, 0.14)
			elif _fx_max_star == 5:
				rcol = Color.from_hsv(fmod(float(ri) / float(ray_n) + rt * 0.30, 1.0), 0.60, 1.0, 0.19)
			_fx_canvas.draw_line(c, c + Vector2(cos(ra), sin(ra)) * 430.0, rcol, 19.0 if _fx_max_star == 5 else 13.0)

		var aura_c: Color = Color(0.32, 0.58, 0.92, 0.16) if _fx_max_star == 3 else (Color(1.0, 0.82, 0.30, 0.22) if _fx_max_star == 4 else Color(1.0, 0.66, 0.88, 0.28))
		_fx_canvas.draw_circle(c, 240.0 + sin(rt * 4.0) * 18.0, aura_c)
		_fx_canvas.draw_arc(c, 165.0 + sin(rt * 3.0) * 10.0, 0.0, TAU, 56, Color(aura_c.r, aura_c.g, aura_c.b, 0.48), 2.2)

		for cf in _fx_celebrate:
			var cx_p: float = fposmod(float(cf["x"]) + rt * float(cf["vx"]) + sin(rt * 3.2 + float(cf["ph"])) * 18.0, 640.0)
			var cy_p: float = fposmod(float(cf["y"]) + rt * float(cf["vy"]), 360.0)
			var ccol: Color = cf["col"]
			var ca: float = 0.45 + 0.45 * sin(rt * 5.5 + float(cf["ph"]))
			if int(cf["kind"]) == 1:
				_draw_star_flare(Vector2(cx_p, cy_p), float(cf["sz"]) * 0.95, Color(ccol.r, ccol.g, ccol.b, ca))
			else:
				_fx_canvas.draw_circle(Vector2(cx_p, cy_p), float(cf["sz"]) * 0.74, Color(ccol.r, ccol.g, ccol.b, ca))

		# Supernova impact shockwaves & flash right on reveal!
		if rt < 0.85:
			var prog: float = rt / 0.85
			var ring_r: float = lerpf(24.0, 440.0, 1.0 - pow(1.0 - prog, 2.8))
			var ring_a: float = (1.0 - prog) * 0.92
			var rc2: Color = Color(1.0, 0.96, 0.74, ring_a) if _fx_max_star >= 4 else Color(0.80, 0.94, 1.0, ring_a)
			_fx_canvas.draw_arc(c, ring_r, 0.0, TAU, 64, rc2, 8.0 * (1.0 - prog) + 1.0)
			_fx_canvas.draw_arc(c, ring_r * 0.68, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, ring_a * 0.75), 4.0 * (1.0 - prog) + 0.6)
			_draw_speedlines(c, (1.0 - prog) * 0.9, rc2, rt)
			if rt < 0.32:
				var fa2: float = (1.0 - rt / 0.32) * 0.90
				_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.98, 0.92, fa2))
		return

	# ================= PHASE 0: HYPER-KINETIC DESTINY SPECTACLE =================
	# Violent camera screen shake synchronized to impact slam, cracks, fake-outs & ★5 break!
	var cam_shake: Vector2 = Vector2.ZERO
	var shake_amp: float = 0.0
	if t >= 0.40 and t < 0.64:
		shake_amp = lerpf(16.0, 0.0, (t - 0.40) / 0.24)
	elif t >= 0.84 and t < 1.04:
		shake_amp = lerpf(12.0, 2.5, (t - 0.84) / 0.20)
	elif _fx_max_star >= 4 and t >= 1.12 and t < 1.50:
		shake_amp = lerpf(18.0, 4.0, (t - 1.12) / 0.38)
	elif _fx_max_star == 5 and t >= 1.72 and t < 2.25:
		shake_amp = 21.0 if t < 2.04 else lerpf(16.0, 6.0, (t - 2.04) / 0.21)
	elif t > 0.64:
		shake_amp = clampf((t - 0.64) * 4.5, 1.5, 11.0)
	if t >= dur - 0.58:
		shake_amp = maxf(shake_amp, 17.0)
	if shake_amp > 0.1:
		cam_shake = Vector2(sin(t * 97.0) * shake_amp, cos(t * 83.0) * shake_amp * 0.82)
	var cc: Vector2 = c + cam_shake

	# Shooting comets streaking across cosmos
	for cm in _fx_comets:
		var ct: float = t - float(cm["t0"])
		if ct > 0.0 and ct < 1.15:
			var head: Vector2 = Vector2(float(cm["x0"]) + float(cm["vx"]) * ct, float(cm["y0"]) + float(cm["vy"]) * ct)
			var tail_dir: Vector2 = Vector2(float(cm["vx"]), float(cm["vy"])).normalized()
			var tail: Vector2 = head - tail_dir * float(cm["len"])
			var ca2: float = sin(clampf(ct / 1.15, 0.0, 1.0) * PI) * 0.90
			_fx_canvas.draw_line(tail, head, Color(0.84, 0.94, 1.0, ca2 * 0.50), 4.0)
			_fx_canvas.draw_line(tail.lerp(head, 0.4), head, Color(1.0, 0.98, 0.86, ca2), 2.0)
			_draw_star_flare(head, 3.2, Color(1.0, 0.98, 0.90, ca2))

	# Tier palette (with thrilling fake-out at t=1.12 for ★4+, rainbow break at t=2.04 for ★5!)
	var ring_col: Color = Color(0.46, 0.82, 1.0, 0.78)
	var is_gold_phase: bool = (_fx_max_star >= 4 and t >= 1.12)
	var is_prism_phase: bool = (_fx_max_star == 5 and t >= 2.04)
	if is_prism_phase:
		ring_col = Color.from_hsv(fmod(t * 0.75, 1.0), 0.65, 1.0, 0.96)
	elif is_gold_phase:
		ring_col = Color(1.0, 0.86, 0.30, 0.92)

	# Dynamic anime focus speedlines (stronger during slams, upgrades, and pre-split!)
	var speed_int: float = 0.25
	if t >= 0.40 and t < 0.66:
		speed_int = 0.85
	elif is_prism_phase or t >= dur - 0.58:
		speed_int = 1.0
	elif is_gold_phase:
		speed_int = 0.72
	elif t > 0.84:
		speed_int = 0.52
	_draw_speedlines(cc, speed_int, ring_col, t)

	# 1) Vertical Celestial Summoning Beam (pulses violently with beat!)
	var beat_w: float = 1.0 + 0.28 * absf(sin(t * 11.0))
	var beam_w: float = lerpf(14.0, (118.0 if is_prism_phase else (84.0 if is_gold_phase else 54.0)), clampf(t / 0.65, 0.0, 1.0)) * beat_w
	var beam_a: float = 0.18 if not is_gold_phase else (0.34 if is_prism_phase else 0.25)
	_fx_canvas.draw_rect(Rect2(cc.x - beam_w * 0.5, 0.0, beam_w, sz.y), Color(ring_col.r, ring_col.g, ring_col.b, beam_a))
	_fx_canvas.draw_rect(Rect2(cc.x - beam_w * 0.22, 0.0, beam_w * 0.44, sz.y), Color(1.0, 0.98, 0.92, beam_a * 1.2))

	# 2) High-speed Rotating God-Rays & Flapping Seraphic Wings
	if is_prism_phase:
		var dt5: float = t - 2.04
		for bi in range(36):
			var ba: float = float(bi) * TAU / 36.0 + dt5 * 1.65
			var bc: Color = Color.from_hsv(fmod(float(bi) / 36.0 + dt5 * 0.65, 1.0), 0.68, 1.0, clampf(dt5 * 1.1, 0.0, 0.52))
			_fx_canvas.draw_line(cc, cc + Vector2(cos(ba), sin(ba)) * 440.0, bc, 20.0 if (bi % 2 == 0) else 9.0)
		var wing_open: float = clampf(dt5 / 0.36, 0.0, 1.0)
		_draw_seraph_wings(cc, 1.0 - pow(1.0 - wing_open, 3.0) + sin(dt5 * 14.0) * 0.07, t * 1.8)
	elif is_gold_phase:
		var dt4: float = t - 1.12
		for gi in range(28):
			var ga: float = float(gi) * TAU / 28.0 + dt4 * 1.15
			var gc: Color = Color(1.0, 0.86, 0.34, clampf(dt4 * 0.9, 0.0, 0.32)) if (gi % 2 == 0) else Color(1.0, 0.96, 0.72, clampf(dt4 * 0.7, 0.0, 0.20))
			_fx_canvas.draw_line(cc, cc + Vector2(cos(ga), sin(ga)) * 420.0, gc, 14.0 if (gi % 2 == 0) else 6.0)

	# 3) Triple Accelerating Wheel-of-Destiny Astrolabe Rings (angular velocity ramps quadratically!)
	var scale_in: float = clampf(t / 0.42, 0.08, 1.0)
	var zoom_surge: float = 1.0 + clampf((t - 0.65) * 0.14, 0.0, 0.36) + sin(t * 16.0) * 0.05
	var r_outer: float = 136.0 * scale_in * zoom_surge
	var rot1: float = t * 2.1 + t * t * 1.35
	var rot2: float = -(t * 3.1 + t * t * 1.85)
	var rot3: float = t * 4.2 + t * t * 2.10
	_fx_canvas.draw_arc(cc, r_outer, 0.0, TAU, 64, ring_col, 3.2)
	_fx_canvas.draw_arc(cc, r_outer * 0.86, 0.0, TAU, 56, Color(ring_col.r, ring_col.g, ring_col.b, 0.56), 1.6)
	_fx_canvas.draw_arc(cc, r_outer * 0.60, 0.0, TAU, 44, Color(1.0, 0.96, 0.82, 0.62), 1.8)
	for ti in range(24):
		var ta: float = rot1 * 0.65 + float(ti) * TAU / 24.0
		var r_a: float = r_outer * (0.86 if ti % 2 == 0 else 0.92)
		_fx_canvas.draw_line(cc + Vector2(cos(ta), sin(ta)) * r_a, cc + Vector2(cos(ta), sin(ta)) * r_outer, Color(ring_col.r, ring_col.g, ring_col.b, 0.82), 1.8)
	for tri in range(4):
		var pts: PackedVector2Array = PackedVector2Array()
		var base_a: float = (rot1 if tri % 2 == 0 else rot2) + float(tri) * PI / 6.0
		var rad_t: float = r_outer * (0.86 if tri < 2 else 0.60)
		for k in range(4):
			var ka: float = base_a + float(k) * TAU / 3.0
			pts.append(cc + Vector2(cos(ka), sin(ka)) * rad_t)
		_fx_canvas.draw_polyline(pts, Color(ring_col.r, ring_col.g, ring_col.b, 0.54), 1.8)
	for ni in range(6):
		var na: float = rot3 * 0.72 + float(ni) * TAU / 6.0
		var np: Vector2 = cc + Vector2(cos(na), sin(na)) * r_outer
		_fx_canvas.draw_circle(np, 4.6, Color(1.0, 0.98, 0.86, 0.94))
		_fx_canvas.draw_arc(np, 8.2, 0.0, TAU, 16, ring_col, 1.5)

	# 4) Impact Slam & Fake-Out Shockwave Rings!
	if t >= 0.40 and t < 0.85:
		var sp0: float = (t - 0.40) / 0.45
		var rr0: float = lerpf(16.0, 290.0, 1.0 - pow(1.0 - sp0, 2.5))
		_fx_canvas.draw_arc(cc + Vector2(0, 26), rr0, 0.0, TAU, 56, Color(0.84, 0.96, 1.0, (1.0 - sp0) * 0.90), 6.5 * (1.0 - sp0) + 1.0)
	if is_gold_phase and t < 1.72:
		var g_p: float = (t - 1.12) / 0.60
		_fx_canvas.draw_arc(cc, lerpf(20.0, 390.0, g_p), 0.0, TAU, 56, Color(1.0, 0.92, 0.42, (1.0 - g_p) * 0.98), 9.0 * (1.0 - g_p) + 1.0)
		_fx_canvas.draw_arc(cc, lerpf(8.0, 260.0, g_p), 0.0, TAU, 48, Color(1.0, 1.0, 0.88, (1.0 - g_p) * 0.85), 4.5 * (1.0 - g_p) + 0.8)
	if is_prism_phase and t < 2.75:
		var p_p: float = (t - 2.04) / 0.71
		_fx_canvas.draw_arc(cc, lerpf(24.0, 460.0, p_p), 0.0, TAU, 64, Color(1.0, 0.86, 0.98, (1.0 - p_p) * 0.98), 12.0 * (1.0 - p_p) + 1.5)
		_fx_canvas.draw_arc(cc, lerpf(14.0, 340.0, p_p), 0.0, TAU, 56, Color(1.0, 0.92, 0.42, (1.0 - p_p) * 0.92), 6.0 * (1.0 - p_p) + 1.0)

	# 5) 160 High-Velocity Converging Vortex Motes & Streaks
	for p in _fx_particles:
		var swirl: float = 4.2 if is_prism_phase else (2.8 if is_gold_phase else 1.85)
		var pa: float = float(p["a"]) + t * swirl
		var dist: float = fposmod(float(p["r0"]) - t * float(p["spd"]) * (1.55 if is_prism_phase else 1.25), 320.0) + 14.0
		var pos: Vector2 = cc + Vector2(cos(pa), sin(pa)) * dist
		var pc: Color = p["col"]
		if not is_gold_phase and _fx_max_star >= 4:
			pc = Color(0.58, 0.88, 1.0)
		elif is_gold_phase and not is_prism_phase and _fx_max_star == 5:
			pc = Color(1.0, 0.88, 0.36)
		var pa_alpha: float = clampf(t * 1.8, 0.18, 0.96) * clampf(dist / 70.0, 0.25, 1.0)
		var kind: int = int(p["kind"])
		if kind == 1:
			_draw_star_flare(pos, float(p["sz"]) * 0.92, Color(pc.r, pc.g, pc.b, pa_alpha))
		elif kind == 2:
			var prev_p: Vector2 = cc + Vector2(cos(pa - 0.22), sin(pa - 0.22)) * (dist + 22.0)
			_fx_canvas.draw_line(prev_p, pos, Color(pc.r, pc.g, pc.b, pa_alpha * 0.90), maxf(1.8, float(p["sz"]) * 0.60))
		else:
			_fx_canvas.draw_circle(pos, float(p["sz"]) * 0.82, Color(pc.r, pc.g, pc.b, pa_alpha))

	# 6) Hyper-Expressive 「かのうせい」 Egg Choreography (Spiral Drop, 360° Flip, 3D Spin, Afterimages & Tumbling Split!)
	var split_start: float = dur - 0.62
	var pose_t: float = minf(t, split_start)
	var pose: Dictionary = _egg_pose_at(pose_t, cc)
	var orb_c: Vector2 = pose["pos"]
	var orb_rot: float = float(pose["rot"])
	var orb_sc: Vector2 = pose["scale"]
	var orb_base: float = 112.0

	# Radial aura behind egg
	_fx_canvas.draw_circle(orb_c, 98.0 + t * 28.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.16))
	_fx_canvas.draw_circle(orb_c, 66.0 + absf(sin(t * 20.0)) * 16.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.30))
	_fx_canvas.draw_circle(orb_c, 44.0, Color(1.0, 0.98, 0.90, 0.28))

	# High-voltage jagged lightning arcs snapping directly onto the moving egg!
	if t > 0.70 and t < split_start:
		var bolt_n: int = 10 if is_prism_phase else (6 if is_gold_phase else 4)
		for bi2 in range(bolt_n):
			var ba2: float = rot2 + float(bi2) * TAU / float(bolt_n) + floor(t * 20.0) * 0.41
			var p_edge: Vector2 = cc + Vector2(cos(ba2), sin(ba2)) * r_outer
			var b_col: Color = Color(1.0, 0.96, 0.72, 0.94) if is_gold_phase else Color(0.74, 0.94, 1.0, 0.86)
			_draw_jagged_bolt(p_edge, orb_c, b_col, 2.5, t * 12.0 + float(bi2) * 3.1)

	var orb_t: Texture2D = _tex("res://art/npcs/obj_kanousei_orb.png")
	if orb_t != null:
		if t >= split_start:
			var st_dt: float = t - split_start
			var sp_f: float = clampf(st_dt / 0.56, 0.0, 1.0)
			var tex_sz: Vector2 = orb_t.get_size()
			var half_src_l: Rect2 = Rect2(0, 0, tex_sz.x * 0.5, tex_sz.y)
			var half_src_r: Rect2 = Rect2(tex_sz.x * 0.5, 0, tex_sz.x * 0.5, tex_sz.y)
			# Counter-spinning parabolic tumbling left & right eggshell halves!
			var pos_l: Vector2 = orb_c + Vector2(-210.0 * pow(sp_f, 0.75) - 24.0, -95.0 * sp_f + 220.0 * sp_f * sp_f)
			var pos_r: Vector2 = orb_c + Vector2(215.0 * pow(sp_f, 0.75) + 24.0, -110.0 * sp_f + 240.0 * sp_f * sp_f)
			var rot_l: float = orb_rot - sp_f * 2.65
			var rot_r: float = orb_rot + sp_f * 2.95
			var fade_h: float = 1.0 - sp_f * 0.65
			_fx_canvas.draw_set_transform(pos_l, rot_l, Vector2(1.0 + sp_f * 0.15, 1.0 + sp_f * 0.15))
			_fx_canvas.draw_texture_rect_region(orb_t, Rect2(-orb_base * 0.25, -orb_base * 0.5, orb_base * 0.5, orb_base), half_src_l, Color(1.0, 1.0, 1.0, fade_h))
			_fx_canvas.draw_set_transform(pos_r, rot_r, Vector2(1.0 + sp_f * 0.15, 1.0 + sp_f * 0.15))
			_fx_canvas.draw_texture_rect_region(orb_t, Rect2(-orb_base * 0.25, -orb_base * 0.5, orb_base * 0.5, orb_base), half_src_r, Color(1.0, 1.0, 1.0, fade_h))
			_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 26 Physical gravity-driven spinning shards blasting outward!
			for sh in _fx_shards:
				var sp_x: float = orb_c.x + float(sh["vx"]) * st_dt
				var sp_y: float = orb_c.y + float(sh["vy"]) * st_dt + 0.5 * 680.0 * st_dt * st_dt
				var ang_s: float = float(sh["rot0"]) + float(sh["vrot"]) * st_dt
				var s_r: float = float(sh["sz"])
				var tri_p: PackedVector2Array = PackedVector2Array([
					Vector2(sp_x + cos(ang_s) * s_r, sp_y + sin(ang_s) * s_r),
					Vector2(sp_x + cos(ang_s + 2.2) * s_r * 0.75, sp_y + sin(ang_s + 2.2) * s_r * 0.75),
					Vector2(sp_x + cos(ang_s + 4.3) * s_r * 0.85, sp_y + sin(ang_s + 4.3) * s_r * 0.85),
				])
				var sc2: Color = sh["col"]
				_fx_canvas.draw_colored_polygon(tri_p, Color(sc2.r, sc2.g, sc2.b, 1.0 - sp_f * 0.5))
			# Blinding expanding core light!
			_fx_canvas.draw_circle(orb_c, 30.0 + sp_f * 185.0, Color(1.0, 0.99, 0.90, 0.96))
		else:
			# 6 Luminous Motion Afterimages trailing the egg's real spiral/flip/3D-spin trajectory!
			var ghost_n: int = 6 if is_prism_phase else 5
			for gi3 in range(ghost_n, 0, -1):
				var gt: float = t - float(gi3) * 0.022
				if gt < 0.0:
					continue
				var gp: Dictionary = _egg_pose_at(gt, cc)
				var g_alpha: float = (1.0 - float(gi3) / float(ghost_n + 1)) * (0.48 if is_prism_phase else 0.34)
				var g_col: Color = Color.from_hsv(fmod(t * 0.8 + float(gi3) * 0.14, 1.0), 0.70, 1.0, g_alpha) if is_prism_phase else Color(ring_col.r, ring_col.g, ring_col.b, g_alpha)
				_fx_canvas.draw_set_transform(gp["pos"], float(gp["rot"]), gp["scale"])
				_fx_canvas.draw_texture_rect(orb_t, Rect2(-orb_base * 0.5, -orb_base * 0.5, orb_base, orb_base), false, g_col)

			# Main Egg Sprite with full rotation & 3D squash/spin transform!
			_fx_canvas.draw_set_transform(orb_c, orb_rot, orb_sc)
			_fx_canvas.draw_texture_rect(orb_t, Rect2(-orb_base * 0.5, -orb_base * 0.5, orb_base, orb_base), false)

			# Glowing magma fissures drawn IN EGG LOCAL SPACE so cracks rotate & spin WITH the egg!
			if t > 0.84:
				var cr_a: float = clampf((t - 0.84) * 2.4, 0.0, 1.0)
				var cr_col: Color = Color(1.0, 0.98, 0.88, cr_a)
				var cr_glow: Color = Color(ring_col.r, ring_col.g, ring_col.b, cr_a * 0.78)
				var crack1: PackedVector2Array = PackedVector2Array([
					Vector2(-32, -8), Vector2(-11, 9), Vector2(6, -11), Vector2(30, 7)
				])
				var crack2: PackedVector2Array = PackedVector2Array([
					Vector2(-6, -34), Vector2(8, -9), Vector2(-8, 16), Vector2(11, 36)
				])
				_fx_canvas.draw_polyline(crack1, cr_glow, 9.0)
				_fx_canvas.draw_polyline(crack1, cr_col, 3.2)
				_fx_canvas.draw_polyline(crack2, cr_glow, 7.5)
				_fx_canvas.draw_polyline(crack2, cr_col, 2.8)
			_fx_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 7) Diagonal High-Speed Destiny Flash Slashes across the entire screen!
	for sl in _fx_slashes:
		if _fx_max_star < int(sl.get("min_star", 3)):
			continue
		var st0: float = float(sl["t0"])
		var sdur: float = float(sl["dur"])
		if t >= st0 and t < st0 + sdur:
			var sf: float = (t - st0) / sdur
			var sa: float = float(sl["a"])
			var dir_v: Vector2 = Vector2(cos(sa), sin(sa)) * 480.0
			var scol: Color = sl["col"]
			var wid: float = (1.0 - sf) * 28.0
			_fx_canvas.draw_line(cc - dir_v, cc + dir_v, Color(scol.r, scol.g, scol.b, (1.0 - sf) * 0.85), wid)
			_fx_canvas.draw_line(cc - dir_v, cc + dir_v, Color(1.0, 1.0, 1.0, (1.0 - sf)), wid * 0.35)

	# 8) EXCLUSIVE ★5 FULL-SCREEN CRYSTAL SHATTER (t = 1.72..2.65)!
	if _fx_max_star == 5 and t >= 1.72 and t < 2.65:
		var sh_prog: float = clampf((t - 1.72) / 0.22, 0.0, 1.0)
		var sh_fade: float = 1.0 if t < 2.15 else clampf(1.0 - (t - 2.15) / 0.50, 0.0, 1.0)
		for segs in _fx_shatter_rays:
			var pts_s: PackedVector2Array = PackedVector2Array([orb_c])
			var cnt_s: int = maxi(1, int(ceil(float(segs.size()) * sh_prog)))
			for k2 in range(cnt_s):
				pts_s.append(orb_c + segs[k2])
			_fx_canvas.draw_polyline(pts_s, Color(1.0, 0.86, 0.36, 0.55 * sh_fade), 6.2)
			_fx_canvas.draw_polyline(pts_s, Color(1.0, 0.99, 0.92, 0.98 * sh_fade), 2.2)

	# 9) Kinetic Slide-In Captions & ★5 Aurora Cut-In Ribbon
	if is_prism_phase:
		var slide_f: float = clampf((t - 2.04) / 0.22, 0.0, 1.0)
		var ease_s: float = 1.0 - pow(1.0 - slide_f, 3.0)
		var bar_x: float = lerpf(-640.0, 0.0, ease_s)
		var by: float = c.y - 138.0
		_fx_canvas.draw_rect(Rect2(bar_x, by, sz.x, 46.0), Color(0.03, 0.01, 0.07, 0.90))
		_fx_canvas.draw_line(Vector2(bar_x, by), Vector2(bar_x + sz.x, by), Color(1.0, 0.88, 0.36, 0.98), 2.8)
		_fx_canvas.draw_line(Vector2(bar_x, by + 46.0), Vector2(bar_x + sz.x, by + 46.0), Color(1.0, 0.88, 0.36, 0.98), 2.8)
		_fx_canvas.draw_string(fnt, Vector2(bar_x + c.x - 196, by + 30), "―― 『うんめい』反転・ひつぜんせい極光覚醒 ――", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.94, 0.56))
		var bar2_x: float = lerpf(640.0, 0.0, ease_s)
		_fx_canvas.draw_rect(Rect2(bar2_x, c.y + 102, sz.x, 32), Color(0.03, 0.01, 0.07, 0.86))
		_fx_canvas.draw_line(Vector2(bar2_x, c.y + 102), Vector2(bar2_x + sz.x, c.y + 102), Color(1.0, 0.72, 0.92, 0.92), 1.8)
		_fx_canvas.draw_string(fnt, Vector2(bar2_x + c.x - 146, c.y + 123), "✦ ★★★★★  極光 げんじつせい 降臨  ★★★★★ ✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.86, 0.96))
	elif _fx_max_star == 5 and t >= 1.72:
		_fx_canvas.draw_string(fnt, Vector2(c.x - 138, c.y + 124), "―― うんめいの殻が、砕け散る……！！ ――", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.94, 0.64))
	elif is_gold_phase:
		var gf: float = clampf((t - 1.12) / 0.18, 0.0, 1.0)
		var gx: float = lerpf(-640.0, 0.0, 1.0 - pow(1.0 - gf, 3.0))
		_fx_canvas.draw_rect(Rect2(gx, c.y + 104, sz.x, 30), Color(0.06, 0.03, 0.01, 0.84))
		_fx_canvas.draw_line(Vector2(gx, c.y + 104), Vector2(gx + sz.x, c.y + 104), Color(1.0, 0.86, 0.34, 0.94), 2.0)
		_fx_canvas.draw_string(fnt, Vector2(gx + c.x - 160, c.y + 124), "★★★★ 黄金の『うんめい』昇格――！ ★★★★", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.92, 0.48))
	else:
		var cap: String = "星々の彼方より、「かのうせい」が舞い降りる……！"
		if t > 0.84:
			cap = "『うんめい』が動き、殻が裂け始めた……！"
		_fx_canvas.draw_string(fnt, Vector2(c.x - 150, c.y + 122), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.86, 0.94, 1.0))

	# 10) Blinding Supernova Flash right before Reveal!
	if t > dur - 0.36:
		var fa: float = clampf((t - (dur - 0.36)) / 0.36, 0.0, 1.0)
		var fc: Color = Color(1.0, 0.98, 0.90, fa) if _fx_max_star >= 4 else Color(0.92, 0.97, 1.0, fa)
		_fx_canvas.draw_rect(Rect2(Vector2.ZERO, sz), fc)


func _reveal_hatch_results() -> void:
	_fx_phase = 1
	_fx_reveal_t = 0.0
	_fx_card_nodes.clear()
	if _fx_skip_btn != null:
		_fx_skip_btn.visible = false
	if _fx_max_star == 5:
		_play_sfx("burst_5", 2.0)
	elif _fx_max_star == 4:
		_play_sfx("burst_4", 1.5)
	else:
		_play_sfx("burst_3", 1.0)

	_fx_result_box = Control.new()
	_fx_result_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.add_child(_fx_result_box)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.position = Vector2(18, 10)
	rv.size = Vector2(604, 340)
	rv.add_theme_constant_override("separation", 6)
	_fx_result_box.add_child(rv)

	var top_l: Label = Label.new()
	top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_l.add_theme_font_size_override("font_size", 14)
	if _fx_max_star == 5:
		top_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.46))
		top_l.text = "✦ ★★★★★ 『うんめい』極光孵化 ★★★★★ ✦"
	elif _fx_max_star == 4:
		top_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		top_l.text = "★★★★ 『うんめい』黄金孵化！ ★★★★"
	else:
		top_l.add_theme_color_override("font_color", Color(0.80, 0.94, 1.0))
		top_l.text = "✦ 「げんじつせい」が 孵化した！ ✦"
	rv.add_child(top_l)

	if _fx_results.size() == 1:
		var r: Dictionary = _fx_results[0]
		var st_n: int = int(r["star"])
		var bd_col: Color = Color(1.0, 0.72, 0.92) if st_n == 5 else (Color(1.0, 0.86, 0.36) if st_n == 4 else Color(0.56, 0.78, 0.96))
		var bg_col: Color = Color(0.18, 0.07, 0.26, 0.95) if st_n == 5 else (Color(0.17, 0.12, 0.06, 0.95) if st_n == 4 else Color(0.08, 0.10, 0.18, 0.95))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var card_sb: StyleBoxFlat = _make_style(bg_col, bd_col, 3, 8)
		card.add_theme_stylebox_override("panel", card_sb)
		rv.add_child(card)
		_fx_card_nodes.append({"node": card, "sb": card_sb, "star": st_n, "idx": 0, "popped": true})

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var stars_l: Label = Label.new()
		stars_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars_l.add_theme_font_size_override("font_size", 13)
		stars_l.add_theme_color_override("font_color", bd_col)
		var tag_pity: String = " 【ひつぜんせい発動！】" if bool(r.get("pity", false)) else ""
		var tag_new: String = ""
		if bool(r.get("lb_up", false)):
			var lv_now: int = int(r.get("lb_lv", 1))
			if bool(r.get("is_max_lb", false)):
				tag_new = " 【✦✦ 完凸達成(5凸 MAX)！オーラ解放 ✦✦】殻+%d" % int(r.get("medals", 0))
			else:
				tag_new = " 【✦ 運命の重なり！ 凸+%d (%s) ✦】殻+%d" % [lv_now, GachaSystem.lb_pips(lv_now), int(r.get("medals", 0))]
		elif int(r.get("orb_refund", 0)) > 0:
			tag_new = " 【完凸超過→かのうせい+%d＆殻+%d！】" % [int(r["orb_refund"]), int(r.get("medals", 0))]
		elif str(r["type"]) == "skin":
			tag_new = " [NEW衣装！]"
		stars_l.text = "%s%s%s" % ["★".repeat(st_n), tag_pity, tag_new]
		cv.add_child(stars_l)

		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(128, 128)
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
			eq_btn.text = "★ いま すぐ この衣装に着替える！"
			eq_btn.custom_minimum_size = Vector2(246, 28)
			eq_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_style_btn(eq_btn, Color(0.22, 0.44, 0.22), Color(0.98, 0.88, 0.44), Color(1.0, 0.98, 0.90), 11)
			var cid_e: String = str(r["char"])
			var sid_e: String = str(r["id"])
			eq_btn.pressed.connect(func():
				GachaSystem.equip_skin(cid_e, sid_e)
				_play_sfx("lb_up", -1.0)
				eq_btn.text = "✓ 着替えました！"
				eq_btn.disabled = true
			)
			cv.add_child(eq_btn)
	else:
		# 10-Pull 5x2 Grid with rhythmic slam-in reveal + per-card SFX!
		var grid: GridContainer = GridContainer.new()
		grid.columns = 5
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		rv.add_child(grid)

		for ci in range(_fx_results.size()):
			var r: Dictionary = _fx_results[ci]
			var st_n: int = int(r["star"])
			var bd: Color = Color(1.0, 0.72, 0.92) if st_n == 5 else (Color(1.0, 0.86, 0.36) if st_n == 4 else Color(0.46, 0.62, 0.84))
			var bg: Color = Color(0.24, 0.08, 0.30, 0.96) if st_n == 5 else (Color(0.22, 0.15, 0.05, 0.96) if st_n == 4 else Color(0.08, 0.10, 0.18, 0.94))
			var cell: PanelContainer = PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cell.modulate.a = 0.0
			var cell_sb: StyleBoxFlat = _make_style(bg, bd, 3 if st_n >= 4 else 1, 5)
			cell.add_theme_stylebox_override("panel", cell_sb)
			grid.add_child(cell)
			_fx_card_nodes.append({"node": cell, "sb": cell_sb, "star": st_n, "idx": ci, "popped": false})

			var cv: VBoxContainer = VBoxContainer.new()
			cv.alignment = BoxContainer.ALIGNMENT_CENTER
			cv.add_theme_constant_override("separation", 1)
			cell.add_child(cv)

			var sl: Label = Label.new()
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.add_theme_font_size_override("font_size", 9)
			sl.add_theme_color_override("font_color", bd)
			var extra: String = ""
			if bool(r.get("lb_up", false)):
				extra = " 完凸!" if bool(r.get("is_max_lb", false)) else " 凸+%d!" % int(r.get("lb_lv", 1))
			elif int(r.get("orb_refund", 0)) > 0:
				extra = " 石+%d!" % int(r["orb_refund"])
			elif bool(r.get("pity", false)):
				extra = " 天井!"
			elif str(r["type"]) == "skin":
				extra = " NEW!"
			sl.text = "%s%s" % ["★".repeat(st_n), extra]
			cv.add_child(sl)

			var itr: TextureRect = TextureRect.new()
			itr.custom_minimum_size = Vector2(56, 56)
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
	again_b.text = "もういちど %d連『うんめい』（残：%d個）" % [again_n, GachaSystem.orbs()]
	again_b.custom_minimum_size = Vector2(246, 30)
	_style_btn(again_b, Color(0.48, 0.14, 0.22), Color(1.0, 0.86, 0.36), Color(1.0, 0.98, 0.88), 11)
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
	info.text = "重複で自動凸（最大5凸）＋きおくの殻を獲得！交換所では未所持衣装の解放だけでなく、所持衣装の『凸+1』強化も可能です！"
	vb.add_child(info)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	_widen_scroll(sc)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	sc.add_child(lv)

	# Orb exchange row
	var orb_row: HBoxContainer = _make_exchange_row(
		"res://art/npcs/obj_kanousei_orb.png",
		"かのうせい ×1", "『うんめい』用の石を1個補充（何度でも交換可）",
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
		var lb_lv: int = GachaSystem.skin_lb(sid)
		var is_max: bool = owned and lb_lv >= GachaSystem.MAX_LIMIT_BREAK
		var st_n: int = int(s["star"])
		var cost: int = GachaSystem.MEDAL_COST_STAR5 if st_n == 5 else GachaSystem.MEDAL_COST_STAR4
		var btn_label: String = "✦ 完凸済" if is_max else (("凸+1 (%d個)" % cost) if owned else ("解放 (%d個)" % cost))
		var sub_txt: String = ("%s  │  %s" % [GachaSystem.lb_pips(lb_lv), str(s["title"])]) if owned else str(s["title"])
		var row: HBoxContainer = _make_exchange_row(
			str(s["tex"]),
			"%s %s" % ["★".repeat(st_n), str(s["name"])],
			sub_txt,
			btn_label,
			is_max,
			func():
				var r: Dictionary = GachaSystem.exchange_skin(sid)
				if bool(r["ok"]):
					_play_sfx("lb_up", 0.5)
				else:
					AudioManager.play_se("se_cancel")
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
	_widen_scroll(sc)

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
	rl.add_theme_font_size_override("font_size", 9)
	rl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.84))
	rl.text = "【『うんめい』提供割合 ＆ 天井「ひつぜんせい」】\n★★★★★ 極光衣装（12種）：0.5%（90回天井）\n★★★★ 衣装（24種）：4.0%（10回天井）\n★★★ アイテム：95.5%\n\n【凸（運命の重なり：最大5凸「完凸」）】\n所持衣装が重複すると自動凸+1＋殻獲得！\n・★4凸：与ダメ+7%/被ダメ-4%/会心+3%（毎凸）\n・★5凸：与ダメ+10%/被ダメ-5%/会心+4%（毎凸）\n・3凸〜毎ターンHP回復 ／ 5凸(完凸)で極光オーラ！\n・全衣装の累計凸数で全員に『運命共鳴』バフ発動！\n・完凸超過は かのうせい直接還元（★4:+2 / ★5:+5）"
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
	hl.text = "【直近の『うんめい』履歴（最大50件）】"
	rv.add_child(hl)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	_widen_scroll(sc)

	var hv: VBoxContainer = VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(hv)

	var hist: Array = GachaSystem.history()
	if hist.is_empty():
		var el: Label = Label.new()
		el.add_theme_font_size_override("font_size", 10)
		el.add_theme_color_override("font_color", Color(0.70, 0.68, 0.78))
		el.text = "まだ履歴がありません。"
		hv.add_child(el)
	else:
		for h in hist:
			var r_n: int = int(h.get("r", 3))
			var ln: Label = Label.new()
			ln.add_theme_font_size_override("font_size", 9)
			ln.add_theme_color_override("font_color", Color(1.0, 0.74, 0.92) if r_n == 5 else (Color(1.0, 0.86, 0.42) if r_n == 4 else Color(0.84, 0.86, 0.92)))
			var pt: String = "[天井]" if bool(h.get("pity", false)) else ""
			var lt: String = "[%d凸]" % int(h.get("lb_lv", 1)) if bool(h.get("lb_up", false)) else ""
			ln.text = "%s  ★%d%s%s  %s" % [str(h.get("t", "")), r_n, pt, lt, str(h.get("name", ""))]
			hv.add_child(ln)


# ==============================================================================
# MODE: SKINS（『すがた見の鏡』 — スキン変更所・全36種スクロール対応）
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
		var own_c: int = 0
		var char_skins: Array = GachaSystem.skins_for_char(cid)
		for cs in char_skins:
			if GachaSystem.has_skin(str(cs["id"])):
				own_c += 1
		cb.text = "%s (%d/%d)%s" % [str(GachaSystem.CHAR_NAMES[cid]), own_c, char_skins.size(), " ★" if eq_id != "" else ""]
		_style_btn(cb, Color(0.28, 0.16, 0.42) if is_sel else Color(0.12, 0.09, 0.20), Color(1.0, 0.86, 0.42) if is_sel else Color(0.46, 0.40, 0.62), Color(1.0, 0.96, 0.82), 10)
		var c_cap: String = cid
		cb.pressed.connect(func():
			AudioManager.play_se("se_cursor")
			_skin_char = c_cap
			_skin_sel_id = GachaSystem.equipped_skin_id(c_cap)
			_skin_scroll_y = 0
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
	prev_p.custom_minimum_size = Vector2(232, 0)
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
	p_img.custom_minimum_size = Vector2(114, 114)
	p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not cur_sd.is_empty():
		var dinfo: Dictionary = GachaSystem.skin_dir_info_for_id(str(cur_sd["id"]), _skin_preview_dir)
		var dtex: Texture2D = _tex(str(dinfo.get("tex", "")))
		if dtex == null:
			dtex = _tex(str(dinfo.get("fallback", str(cur_sd["tex"]))))
		p_img.texture = dtex
		p_img.flip_h = bool(dinfo.get("flip_h", false))
	else:
		p_img.texture = _tex(str(def_tex_map[_skin_char]))
		p_img.flip_h = false
	p_img.modulate = Color(1, 1, 1, 1) if is_owned else Color(0.18, 0.16, 0.24, 0.92)
	pv.add_child(p_img)

	if not cur_sd.is_empty():
		var dir_h: HBoxContainer = HBoxContainer.new()
		dir_h.alignment = BoxContainer.ALIGNMENT_CENTER
		dir_h.add_theme_constant_override("separation", 4)
		pv.add_child(dir_h)
		var dir_defs: Array = [[0, "前姿"], [2, "横姿"], [3, "後ろ姿"]]
		for dd in dir_defs:
			var d_val: int = int(dd[0])
			var db: Button = Button.new()
			db.text = str(dd[1])
			db.custom_minimum_size = Vector2(54, 20)
			var is_d: bool = (_skin_preview_dir == d_val)
			_style_btn(db, Color(0.32, 0.20, 0.48) if is_d else Color(0.14, 0.11, 0.22), Color(1.0, 0.86, 0.38) if is_d else Color(0.50, 0.44, 0.68), Color(1.0, 0.96, 0.80) if is_d else Color(0.82, 0.80, 0.92), 9)
			db.pressed.connect(func():
				AudioManager.play_se("se_cursor")
				_skin_preview_dir = d_val
				_rebuild_body()
			)
			dir_h.add_child(db)

	var p_nm: Label = Label.new()
	p_nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_nm.add_theme_font_size_override("font_size", 11)
	p_nm.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	p_nm.text = ("%s %s" % ["★".repeat(int(cur_sd["star"])), str(cur_sd["name"])]) if not cur_sd.is_empty() else ("%s（本来のすがた）" % str(GachaSystem.CHAR_NAMES[_skin_char]))
	pv.add_child(p_nm)

	# 凸（運命の重なり）ステータス表示！
	var lb_lbl: Label = Label.new()
	lb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb_lbl.add_theme_font_size_override("font_size", 9)
	if not cur_sd.is_empty() and is_owned:
		var lb_b: Dictionary = GachaSystem.skin_lb_bonus(str(cur_sd["id"]))
		var lv_i: int = int(lb_b["lv"])
		lb_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.94) if lv_i >= 5 else (Color(1.0, 0.88, 0.42) if lv_i > 0 else Color(0.74, 0.76, 0.88)))
		if lv_i > 0:
			var reg_s: String = (" / 毎T回復+%d%%" % int(lb_b["regen_pct"])) if int(lb_b["regen_pct"]) > 0 else ""
			var au_s: String = " ★オーラ" if int(lb_b["aura"]) > 0 else ""
			lb_lbl.text = "%s\n与ダメ+%d%% / 被ダメ-%d%% / 会心+%d%%%s%s" % [GachaSystem.lb_pips(lv_i), int(lb_b["atk_pct"]), int(lb_b["def_pct"]), int(lb_b["crit_add"]), reg_s, au_s]
		else:
			lb_lbl.text = "%s\n（『うんめい』重複・殻交換で凸強化！）" % GachaSystem.lb_pips(0)
	else:
		var tot_lb: int = GachaSystem.total_lb_count()
		lb_lbl.add_theme_color_override("font_color", Color(0.74, 0.86, 0.98))
		lb_lbl.text = "運命共鳴（累計%d凸）：全員 与ダメ+%d%% / 被ダメ-%d%%" % [tot_lb, mini(30, tot_lb), int(round(minf(15.0, float(tot_lb) * 0.5)))]
	if not GachaSystem.is_lb_buff_enabled():
		lb_lbl.text += "\n※ことわりで凸バフOFF中（見た目＆オーラのみ）"
	pv.add_child(lb_lbl)

	var p_q: Label = Label.new()
	p_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_q.add_theme_font_size_override("font_size", 9)
	p_q.add_theme_color_override("font_color", Color(0.84, 0.82, 0.94))
	p_q.text = str(cur_sd["quote"]) if (not cur_sd.is_empty() and is_owned) else ("未所持（『うんめい』・殻の交換所で入手）" if not is_owned else "旅立ちのときの、見慣れたすがた。")
	pv.add_child(p_q)

	var eq_btn: Button = Button.new()
	eq_btn.custom_minimum_size = Vector2(196, 26)
	eq_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if is_equipped:
		eq_btn.text = "✓ 現在この衣装です"
		eq_btn.disabled = true
		_style_btn(eq_btn, Color(0.16, 0.16, 0.22), Color(0.46, 0.46, 0.54), Color(0.76, 0.78, 0.84), 10)
	elif not is_owned:
		eq_btn.text = "未所持（『うんめい』で解放）"
		eq_btn.disabled = true
		_style_btn(eq_btn, Color(0.16, 0.12, 0.18), Color(0.46, 0.34, 0.48), Color(0.74, 0.66, 0.78), 10)
	else:
		eq_btn.text = "★ この衣装に着替える！"
		_style_btn(eq_btn, Color(0.18, 0.42, 0.24), Color(1.0, 0.86, 0.42), Color(1.0, 0.98, 0.90), 11)
		eq_btn.pressed.connect(func():
			GachaSystem.equip_skin(_skin_char, _skin_sel_id)
			_play_sfx("lb_up", -1.5)
			_rebuild_body()
		)
	pv.add_child(eq_btn)

	# Right scrollable list of skins for this character (10 entries: Standard + 6 ★4 + 3 ★5)
	var r_v: VBoxContainer = VBoxContainer.new()
	r_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_v.add_theme_constant_override("separation", 5)
	main_h.add_child(r_v)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r_v.add_child(sc)
	_widen_scroll(sc)
	_skin_scroll_node = sc

	var list_v: VBoxContainer = VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 4)
	sc.add_child(list_v)

	var entries: Array = [{"id": "", "star": 0, "tex": str(def_tex_map[_skin_char]), "name": "%s（本来のすがた）" % str(GachaSystem.CHAR_NAMES[_skin_char])}]
	for s in GachaSystem.skins_for_char(_skin_char):
		entries.append(s)

	var eq_now: String = GachaSystem.equipped_skin_id(_skin_char)
	for ent in entries:
		var eid: String = str(ent["id"])
		var own_e: bool = (eid == "" or GachaSystem.has_skin(eid))
		var sel_e: bool = (eid == _skin_sel_id)
		var lb_e: int = GachaSystem.skin_lb(eid) if eid != "" else 0
		var row_h: HBoxContainer = HBoxContainer.new()
		row_h.add_theme_constant_override("separation", 5)
		list_v.add_child(row_h)

		var thumb: TextureRect = TextureRect.new()
		thumb.custom_minimum_size = Vector2(32, 32)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		thumb.texture = _tex(str(ent.get("tex", "")))
		thumb.modulate = Color(1, 1, 1, 1) if own_e else Color(0.18, 0.16, 0.24, 0.85)
		row_h.add_child(thumb)

		var b: Button = Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var st_tag: String = "【★%d】" % int(ent["star"]) if int(ent["star"]) > 0 else "【標準】"
		var lb_tag: String = (" [✦完凸]" if lb_e >= 5 else (" [%d凸]" % lb_e if lb_e > 0 else "")) if (eid != "" and own_e) else ""
		var state_tag: String = " [装備中]" if eid == eq_now else ("" if own_e else " [未所持]")
		b.text = " %s %s%s%s" % [st_tag, str(ent["name"]), lb_tag, state_tag]
		var bg_c: Color = Color(0.28, 0.16, 0.42) if sel_e else (Color(0.12, 0.10, 0.22) if own_e else Color(0.08, 0.07, 0.12))
		var bd_c: Color = Color(1.0, 0.86, 0.38) if sel_e else (Color(1.0, 0.72, 0.92) if lb_e >= 5 else (Color(0.96, 0.72, 0.38) if int(ent["star"]) == 5 else Color(0.48, 0.44, 0.64)))
		var tx_c: Color = Color(1.0, 0.96, 0.80) if own_e else Color(0.56, 0.54, 0.64)
		_style_btn(b, bg_c, bd_c, tx_c, 10)
		var cap_id: String = eid
		b.pressed.connect(func():
			AudioManager.play_se("se_cursor")
			_skin_sel_id = cap_id
			_rebuild_body()
		)
		row_h.add_child(b)

	# Restore scroll position smoothly on next frame
	var target_sy: int = _skin_scroll_y
	sc.set_deferred("scroll_vertical", target_sy)

	var foot: HBoxContainer = HBoxContainer.new()
	r_v.add_child(foot)
	var cnt_l: Label = Label.new()
	cnt_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cnt_l.add_theme_font_size_override("font_size", 10)
	cnt_l.add_theme_color_override("font_color", Color(0.86, 0.84, 0.94))
	cnt_l.text = "衣装：%d/%d種 │ 累計凸：%d（完凸:%d）" % [GachaSystem.owned_skin_count(), GachaSystem.SKINS.size(), GachaSystem.total_lb_count(), GachaSystem.max_lb_skin_count()]
	foot.add_child(cnt_l)

	var to_gacha: Button = Button.new()
	to_gacha.text = "★ 『うんめい』へ"
	to_gacha.custom_minimum_size = Vector2(126, 26)
	_style_btn(to_gacha, Color(0.48, 0.14, 0.22), Color(1.0, 0.86, 0.38), Color(1.0, 0.98, 0.88), 10)
	to_gacha.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "gacha"
		_cur_tab = "pull"
		_rebuild_all_for_mode()
	)
	foot.add_child(to_gacha)


# ==============================================================================
# MODE: KUJIBIKI ORB SHOP（くじ引き堂 ちいさな産婆の「かのうせい」交換所）
# ==============================================================================
func _build_kujibiki_shop_view() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 10)
	_body_box.add_child(hb)

	# Left Midwife Panel
	var lp: PanelContainer = PanelContainer.new()
	lp.custom_minimum_size = Vector2(226, 0)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.06, 0.16, 0.94), Color(0.88, 0.72, 0.38), 2, 6))
	hb.add_child(lp)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	var sp_tr: TextureRect = TextureRect.new()
	sp_tr.custom_minimum_size = Vector2(106, 106)
	sp_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sp_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mw_tex: Texture2D = _tex("res://art/npcs/npc_small_midwife.png")
	sp_tr.texture = mw_tex if mw_tex != null else _tex("res://art/npcs/obj_kanousei_orb.png")
	lv.add_child(sp_tr)

	var sp_nm: Label = Label.new()
	sp_nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_nm.add_theme_font_size_override("font_size", 12)
	sp_nm.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	sp_nm.text = "ちいさな 産婆"
	lv.add_child(sp_nm)

	var quote_l: Label = Label.new()
	quote_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_l.add_theme_font_size_override("font_size", 10)
	quote_l.add_theme_color_override("font_color", Color(0.92, 0.88, 0.96))
	quote_l.text = "「からから……。\nびろびろを くれたら、\n光る『かのうせい』を わけてあげるよ。」"
	lv.add_child(quote_l)

	var wallet_l: Label = Label.new()
	wallet_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wallet_l.add_theme_font_size_override("font_size", 11)
	wallet_l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.56))
	wallet_l.text = "所持びろびろ：%d\n所持かのうせい：%d個" % [int(Game.birobiro), GachaSystem.orbs()]
	lv.add_child(wallet_l)

	var go_gacha: Button = Button.new()
	go_gacha.text = "★ この場で『うんめい』をひらく"
	go_gacha.custom_minimum_size = Vector2(188, 30)
	go_gacha.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_btn(go_gacha, Color(0.48, 0.14, 0.24), Color(1.0, 0.86, 0.36), Color(1.0, 0.98, 0.88), 10)
	go_gacha.pressed.connect(func():
		AudioManager.play_se("se_ok")
		mode = "gacha"
		_cur_tab = "pull"
		_rebuild_all_for_mode()
	)
	lv.add_child(go_gacha)

	# Right Purchase Packs Column
	var rv: VBoxContainer = VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 8)
	hb.add_child(rv)

	var packs: Array = [
		{"qty": 1, "cost": 400, "title": "かのうせい ×1", "sub": "まずはお試しで 1個 交換", "bg": Color(0.14, 0.22, 0.38), "bd": Color(0.62, 0.86, 1.0)},
		{"qty": 5, "cost": 1900, "title": "かのうせい ×5", "sub": "ちょっとお得！（5%OFF）", "bg": Color(0.18, 0.28, 0.24), "bd": Color(0.56, 0.96, 0.72)},
		{"qty": 10, "cost": 3600, "title": "★ かのうせい ×10（10連分！）", "sub": "10連孵化にぴったり！（10%OFF）", "bg": Color(0.44, 0.16, 0.22), "bd": Color(1.0, 0.86, 0.36)},
		{"qty": 50, "cost": 17000, "title": "✦ かのうせい ×50（特大パック）", "sub": "まとめてたっぷり！（15%OFF）", "bg": Color(0.32, 0.12, 0.42), "bd": Color(1.0, 0.72, 0.92)},
	]

	for pk in packs:
		var qty: int = int(pk["qty"])
		var cost: int = int(pk["cost"])
		var can_buy: bool = (int(Game.birobiro) >= cost)
		var row_p: PanelContainer = PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.08, 0.18, 0.92), pk["bd"] if can_buy else Color(0.38, 0.36, 0.46), 2, 6))
		rv.add_child(row_p)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row_p.add_child(rh)

		var o_tr: TextureRect = TextureRect.new()
		o_tr.custom_minimum_size = Vector2(38, 38)
		o_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		o_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		o_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		o_tr.texture = _tex("res://art/npcs/obj_kanousei_orb.png")
		rh.add_child(o_tr)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		rh.add_child(tv)

		var t1: Label = Label.new()
		t1.add_theme_font_size_override("font_size", 11)
		t1.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
		t1.text = str(pk["title"])
		tv.add_child(t1)

		var t2: Label = Label.new()
		t2.add_theme_font_size_override("font_size", 9)
		t2.add_theme_color_override("font_color", Color(0.78, 0.76, 0.88))
		t2.text = str(pk["sub"])
		tv.add_child(t2)

		var buy_b: Button = Button.new()
		buy_b.custom_minimum_size = Vector2(118, 38)
		buy_b.text = "%d びろびろ\n購入する" % cost if can_buy else "%d びろびろ\n（不足）" % cost
		buy_b.disabled = not can_buy
		_style_btn(buy_b, pk["bg"], pk["bd"], Color(1.0, 0.98, 0.90), 10)
		var cap_q: int = qty
		var cap_c: int = cost
		buy_b.pressed.connect(func():
			if int(Game.birobiro) < cap_c:
				AudioManager.play_se("se_cancel")
				_show_quick_banner("びろびろが 足りません！", Color(1.0, 0.5, 0.5))
				return
			Game.birobiro -= cap_c
			GachaSystem.add_orbs(cap_q)
			Game.state_changed.emit()
			AudioManager.play_se("se_sand_get")
			_show_quick_banner("からから！ かのうせい ×%d を手に入れた！（所持：%d個）" % [cap_q, GachaSystem.orbs()], Color(0.62, 0.98, 0.76))
			_rebuild_body()
		)
		rh.add_child(buy_b)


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
# PROCESS TICK (Showcase rotation + 60 FPS Hatching Animation & Staggered Pop-In)
# ==============================================================================
func _process(delta: float) -> void:
	if _closed:
		return
	if not _fx_active and _sfx != null and is_instance_valid(_sfx) and _sfx.has_method("prewarm_step"):
		_sfx.prewarm_step()
	if mode == "gacha" and _cur_tab == "pull" and not _fx_active and _sc_img != null:
		_showcase_t += delta
		if _showcase_t >= 3.2:
			_showcase_t = 0.0
			var cnt5: int = maxi(1, _star5_list().size())
			_showcase_idx = (_showcase_idx + 1) % cnt5
			_update_showcase()

	if _fx_active and _fx_canvas != null:
		_fx_t += delta
		_fx_canvas.queue_redraw()
		if _fx_phase == 0:
			var dur: float = _fx_duration()
			if _fx_t >= 0.40 and not _fx_se_flags.has("slam"):
				_fx_se_flags["slam"] = true
				_play_sfx("slam_impact", 2.0)
			if _fx_t >= 0.62 and not _fx_se_flags.has("riser"):
				_fx_se_flags["riser"] = true
				_play_sfx("charge_riser", 1.0)
			if _fx_t >= 0.85 and not _fx_se_flags.has("crack"):
				_fx_se_flags["crack"] = true
				_play_sfx("crack_snap", 1.8)
			if _fx_max_star >= 4 and _fx_t >= 1.12 and not _fx_se_flags.has("gold"):
				_fx_se_flags["gold"] = true
				_play_sfx("gold_upgrade", 2.2)
			if _fx_max_star == 5 and _fx_t >= 1.72 and not _fx_se_flags.has("shatter"):
				_fx_se_flags["shatter"] = true
				_play_sfx("prism_shatter", 2.8)
			if _fx_max_star == 5 and _fx_t >= 2.04 and not _fx_se_flags.has("s5"):
				_fx_se_flags["s5"] = true
				_play_sfx("destiny_awake", 2.2)
			if _fx_t >= dur - 0.62 and not _fx_se_flags.has("split"):
				_fx_se_flags["split"] = true
				_play_sfx("split_burst", 2.2)
			if _fx_t >= dur:
				_reveal_hatch_results()
		else:
			_fx_reveal_t += delta
			if _fx_has_lb and _fx_reveal_t >= 0.52 and not _fx_se_flags.has("lb_chime"):
				_fx_se_flags["lb_chime"] = true
				_play_sfx("lb_up", 1.5)
			# Kinetic slam-in card reveal + rhythmic per-card SFX + rainbow/gold border shimmer!
			for item in _fx_card_nodes:
				var nd: Control = item["node"]
				if not is_instance_valid(nd):
					continue
				var idx: int = int(item["idx"])
				var st_n: int = int(item["star"])
				var delay: float = float(idx) * 0.070
				var lt: float = _fx_reveal_t - delay
				if lt <= 0.0:
					nd.modulate.a = 0.0
				else:
					if not bool(item.get("popped", false)):
						item["popped"] = true
						if st_n >= 4:
							_play_sfx("card_pop_rare", 0.5, 1.0 + float(idx) * 0.025)
						else:
							_play_sfx("card_pop", -2.5, 0.96 + float(idx) * 0.03)
					var p: float = clampf(lt / 0.20, 0.0, 1.0)
					nd.modulate.a = p
					nd.pivot_offset = nd.size * 0.5
					# Slam down from 1.55 -> 0.92 -> 1.0!
					var sc_v: float = lerpf(1.55, 0.92, 1.0 - pow(1.0 - p, 3.0)) if p < 0.72 else lerpf(0.92, 1.0, (p - 0.72) / 0.28)
					nd.scale = Vector2(sc_v, sc_v)
					var sb: StyleBoxFlat = item["sb"]
					if st_n == 5:
						sb.border_color = Color.from_hsv(fmod(_fx_reveal_t * 0.65 + float(idx) * 0.12, 1.0), 0.62, 1.0)
					elif st_n == 4:
						var glow: float = 0.78 + 0.22 * sin(_fx_reveal_t * 6.0 + float(idx))
						sb.border_color = Color(1.0, glow, 0.30)
