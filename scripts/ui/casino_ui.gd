extends CanvasLayer

## ルーレッテンブルク（Roulettenburg）カジノ 4種ミニゲームUI
## mode: "slot" / "roulette" / "blackjack" / "poker"
## 640x360 仮想解像度に最適化。タッチ操作＆キーボード（Esc/Xで閉じる）両対応。

signal done

const TexLoader = preload("res://scripts/systems/tex_loader.gd")

const RED_NUMS: Array = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const WHEEL_ORDER: Array = [
	0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
	5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26
]

const SLOT_SYMS: Array = [
	{"id": "zero", "ch": "０", "sub": "零の白玉", "tex": "res://art/oddities/odd_x25.png", "col": Color(0.28, 0.92, 0.62), "w": 5, "mult": 50},
	{"id": "robin", "ch": "鳥", "sub": "ベニ", "tex": "res://art/characters/face_beni.png", "col": Color(0.98, 0.38, 0.36), "w": 9, "mult": 25},
	{"id": "yalda", "ch": "創", "sub": "ヤルダバオト", "tex": "res://art/enemies/ene_b_yaldabaoth.png", "col": Color(0.84, 0.62, 1.0), "w": 12, "mult": 15},
	{"id": "kami", "ch": "神", "sub": "迷子の神", "tex": "res://art/characters/face_kami.png", "col": Color(1.0, 0.86, 0.42), "w": 16, "mult": 10},
	{"id": "bell", "ch": "鐘", "sub": "半分の鐘", "tex": "res://art/oddities/odd_x29.png", "col": Color(0.86, 0.72, 0.48), "w": 21, "mult": 6},
	{"id": "apple", "ch": "林", "sub": "原罪の林檎", "tex": "res://art/oddities/odd_x28.png", "col": Color(0.96, 0.34, 0.46), "w": 28, "mult": 3},
]

const SUITS: Array = ["♠", "♥", "♦", "♣"]
const RANKS: Array = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

var mode: String = "slot"
var _bet: int = 10
var _busy: bool = false
var _closed: bool = false

# Header / Shared UI
var _coin_lbl: Label
var _biro_lbl: Label
var _msg_lbl: Label
var _msg_portrait: TextureRect
var _last_msg_text: String = ""
var _body_box: Control
var _bet_btns: Array = []
var _card_art_cache: Dictionary = {}
var _roul_hub_tex: Texture2D = null

# Slot state
var _slot_reels: Array = [0, 1, 2]
var _slot_spinning: bool = false
var _slot_t: float = 0.0
var _slot_stops: Array = [0.55, 1.05, 1.60]
var _slot_targets: Array = [0, 0, 0]
var _slot_stopped: Array = [true, true, true]
var _slot_tick_t: float = 0.0
var _slot_reel_rects: Array = []
var _slot_reel_lbls: Array = []
var _slot_sub_lbls: Array = []
var _slot_frames: Array = []
var _slot_tex_cache: Array = []
var _slot_spin_btn: Button

# Roulette state
var _roul_bet_type: String = "zero"  # zero, red, black, even, odd, d1, d2, d3, single
var _roul_single_num: int = 7
var _roul_spinning: bool = false
var _roul_t: float = 0.0
var _roul_dur: float = 2.1
var _roul_angle: float = 0.0
var _roul_start_angle: float = 0.0
var _roul_target_angle: float = 0.0
var _roul_result_num: int = 0
var _roul_wheel: Control
var _roul_type_btns: Dictionary = {}
var _roul_single_lbl: Label
var _roul_spin_btn: Button
var _roul_last_tick_idx: int = -1

# Blackjack state
var _bj_deck: Array = []
var _bj_dealer: Array = []
var _bj_player: Array = []
var _bj_in_round: bool = false
var _bj_hide_hole: bool = true
var _bj_round_bet: int = 0
var _bj_dealer_lbl: Label
var _bj_player_lbl: Label
var _bj_dealer_cards: HBoxContainer
var _bj_player_cards: HBoxContainer
var _bj_deal_btn: Button
var _bj_hit_btn: Button
var _bj_stand_btn: Button
var _bj_dbl_btn: Button

# Poker state
var _pk_deck: Array = []
var _pk_hand: Array = []
var _pk_holds: Array = [false, false, false, false, false]
var _pk_phase: String = "idle"  # idle / hold
var _pk_round_bet: int = 0
var _pk_card_btns: Array = []
var _pk_card_panels: Array = []
var _pk_card_ranks: Array = []
var _pk_card_arts: Array = []
var _pk_hold_lbls: Array = []
var _pk_action_btn: Button


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bet = 10 if mode != "slot" else 10
	_build_root()
	_refresh_header()


func _coins() -> int:
	return maxi(0, int(Game.get_flag("casino_coins", 0)))


func _add_coins(delta: int) -> void:
	var nv: int = maxi(0, _coins() + delta)
	Game.set_flag("casino_coins", nv)
	if delta > 0:
		var tot: int = int(Game.get_flag("casino_total_won", 0)) + delta
		Game.set_flag("casino_total_won", tot)
	_refresh_header()


func _make_style(bg: Color, border: Color, bw: int = 2, r: int = 4) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = r
	sb.corner_radius_top_right = r
	sb.corner_radius_bottom_left = r
	sb.corner_radius_bottom_right = r
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _style_btn(b: Button, bg: Color, border: Color, txt_col: Color = Color(0.98, 0.94, 0.84), fsz: int = 10) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", txt_col)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.9))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.65))
	b.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 4))
	b.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.12), border.lightened(0.15), 2, 4))
	b.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.12), Color(1.0, 0.88, 0.5), 2, 4))
	b.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.11, 0.14, 0.8), Color(0.32, 0.30, 0.36, 0.6), 1, 4))


func _card_tex(path: String) -> Texture2D:
	if _card_art_cache.has(path):
		return _card_art_cache[path]
	var t: Texture2D = TexLoader.load_tex(path)
	_card_art_cache[path] = t
	return t


func _tex_for_card(card: Dictionary) -> Texture2D:
	var r_i: int = int(card.get("r", 1))
	var s_i: int = int(card.get("s", 0))
	if r_i == 1:
		return _card_tex("res://art/characters/face_beni.png")
	if r_i == 13:
		return _card_tex("res://art/enemies/ene_b_koutei.png")
	if r_i == 12:
		return _card_tex("res://art/enemies/ene_b_greenhouse.png")
	if r_i == 11:
		return _card_tex("res://art/characters/face_rou.png")
	if s_i == 0:
		return _card_tex("res://art/oddities/odd_night_mirror.png")
	if s_i == 1:
		return _card_tex("res://art/oddities/odd_x28.png")
	if s_i == 2:
		return _card_tex("res://art/oddities/odd_x25.png")
	return _card_tex("res://art/oddities/odd_x29.png")


func _sync_msg_portrait() -> void:
	if _msg_portrait == null or _msg_lbl == null:
		return
	var txt: String = _msg_lbl.text
	if txt == _last_msg_text:
		return
	_last_msg_text = txt
	var p: String = "res://art/enemies/ene_b_tenbin.png"
	if txt.contains("おばあさま") or txt.contains("ZÉRO") or txt.contains("零"):
		p = "res://art/oddities/odd_x25.png"
	elif txt.contains("アレクセイ"):
		p = "res://art/characters/face_beni.png"
	elif txt.contains("将軍"):
		p = "res://art/enemies/ene_b_koutei.png"
	elif txt.contains("ポリーナ"):
		p = "res://art/characters/face_kami.png"
	elif txt.contains("ド・グリュー"):
		p = "res://art/enemies/ene_b_shusendo.png"
	elif txt.contains("アストリー"):
		p = "res://art/oddities/odd_night_mirror.png"
	elif txt.contains("ブランシュ"):
		p = "res://art/enemies/ene_b_greenhouse.png"
	_msg_portrait.texture = _card_tex(p)


func _build_root() -> void:
	_roul_hub_tex = _card_tex("res://art/oddities/odd_x25.png")
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.015, 0.025, 0.86)
	add_child(dim)

	var frame: PanelContainer = PanelContainer.new()
	frame.position = Vector2(14, 10)
	frame.size = Vector2(612, 340)
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.035, 0.055, 0.98), Color(0.86, 0.70, 0.36, 0.95), 3, 6))
	add_child(frame)

	# Atmospheric illustrated Roulettenburg hall collage backdrop
	var bg_tex: Texture2D = _card_tex("res://art/backgrounds/bg_battle_kouhaku.png")
	if bg_tex != null:
		var bg_r: TextureRect = TextureRect.new()
		bg_r.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_r.texture = bg_tex
		bg_r.modulate = Color(0.85, 0.45, 0.45, 0.16)
		frame.add_child(bg_r)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 5)
	frame.add_child(root_v)

	# --- Header ---
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	root_v.add_child(hdr)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	var titles: Dictionary = {
		"slot": "◆ ルーレッテンブルク ― スロット『零と砂時計』",
		"roulette": "◆ ルーレッテンブルク ― ルーレット『零（ゼロ）の円盤』",
		"blackjack": "◆ ルーレッテンブルク ― ブラックジャック『21の卓』",
		"poker": "◆ ルーレッテンブルク ― ポーカー『モスクワの遺産』",
	}
	title_lbl.text = str(titles.get(mode, "◆ ルーレッテンブルク"))
	hdr.add_child(title_lbl)

	_coin_lbl = Label.new()
	_coin_lbl.add_theme_font_size_override("font_size", 11)
	_coin_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	hdr.add_child(_coin_lbl)

	_biro_lbl = Label.new()
	_biro_lbl.add_theme_font_size_override("font_size", 9)
	_biro_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
	hdr.add_child(_biro_lbl)

	var ex_btn: Button = Button.new()
	ex_btn.text = "+50枚両替"
	ex_btn.custom_minimum_size = Vector2(72, 22)
	_style_btn(ex_btn, Color(0.18, 0.24, 0.16), Color(0.72, 0.82, 0.46), Color(0.96, 0.98, 0.84), 9)
	ex_btn.pressed.connect(_quick_exchange)
	hdr.add_child(ex_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "× とじる"
	close_btn.custom_minimum_size = Vector2(64, 22)
	_style_btn(close_btn, Color(0.28, 0.09, 0.12), Color(0.88, 0.52, 0.48), Color(1.0, 0.90, 0.86), 9)
	close_btn.pressed.connect(_try_close)
	hdr.add_child(close_btn)

	var sep: HSeparator = HSeparator.new()
	root_v.add_child(sep)

	# --- Main Game Area ---
	_body_box = Control.new()
	_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_child(_body_box)

	match mode:
		"slot": _build_slot()
		"roulette": _build_roulette()
		"blackjack": _build_blackjack()
		"poker": _build_poker()

	# --- Bottom Commentary Bar (with illustrated speaker portrait!) ---
	var msg_panel: PanelContainer = PanelContainer.new()
	msg_panel.custom_minimum_size = Vector2(0, 38)
	msg_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.025, 0.04, 0.95), Color(0.68, 0.54, 0.28, 0.8), 1, 4))
	root_v.add_child(msg_panel)

	var msg_h: HBoxContainer = HBoxContainer.new()
	msg_h.add_theme_constant_override("separation", 8)
	msg_panel.add_child(msg_h)

	_msg_portrait = TextureRect.new()
	_msg_portrait.custom_minimum_size = Vector2(30, 30)
	_msg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_msg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_msg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	msg_h.add_child(_msg_portrait)

	_msg_lbl = Label.new()
	_msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_lbl.add_theme_font_size_override("font_size", 10)
	_msg_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	msg_h.add_child(_msg_lbl)
	_set_default_msg()
	_sync_msg_portrait()


func _set_default_msg() -> void:
	match mode:
		"slot":
			_msg_lbl.text = "クルピエ「Faites vos jeux（お賭けください）。『０（零）』が3つ揃えば50倍の大当たりでございます」"
		"roulette":
			_msg_lbl.text = "おばあさま「あたしは『零（ゼロ）』に賭けるよ！ 36倍だ、将軍の顔を見ておやり！」"
		"blackjack":
			_msg_lbl.text = "クルピエ「21に近づけた者の勝ち。最初の2枚で21（ブラックジャック）なら2.5倍でございます」"
		"poker":
			_msg_lbl.text = "アストリー氏「5枚配られたら、残したい札をタップして【HOLD】にし、引き直してください」"


func _refresh_header() -> void:
	if _coin_lbl != null:
		_coin_lbl.text = "コイン：%d枚" % _coins()
	if _biro_lbl != null:
		_biro_lbl.text = "(%dびろ)" % int(Game.birobiro)


func _quick_exchange() -> void:
	if _is_locked():
		return
	if int(Game.birobiro) >= 500:
		Game.birobiro -= 500
		_add_coins(50)
		AudioManager.play_se("se_coin")
		_msg_lbl.text = "クルピエ「500びろびろを、ルーレッテン・コイン 50枚に 両替いたしました！」"
		Game.state_changed.emit()
	elif int(Game.birobiro) >= 100:
		Game.birobiro -= 100
		_add_coins(10)
		AudioManager.play_se("se_coin")
		_msg_lbl.text = "クルピエ「100びろびろを、ルーレッテン・コイン 10枚に 両替いたしました！」"
		Game.state_changed.emit()
	else:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "クルピエ「恐れ入ります、両替には最低 100びろびろ（10枚分）が必要でございます」"


func _is_locked() -> bool:
	return _slot_spinning or _roul_spinning or _bj_in_round or _pk_phase == "hold"


func _try_close() -> void:
	if _closed:
		return
	if _is_locked():
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "クルピエ「勝負の途中で席を立つことはできません、お客様！」"
		return
	_closed = true
	AudioManager.play_se("se_menu_close")
	done.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _closed:
		return
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		_try_close()


func _make_bet_row(amounts: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var lbl: Label = Label.new()
	lbl.text = "賭け金："
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.64))
	row.add_child(lbl)
	_bet_btns.clear()
	for amt in amounts:
		var a_i: int = int(amt)
		var b: Button = Button.new()
		b.text = "%d枚" % a_i
		b.custom_minimum_size = Vector2(54, 26)
		b.pressed.connect(func():
			if _is_locked():
				return
			_bet = a_i
			AudioManager.play_se("se_cursor")
			_refresh_bet_btns()
		)
		row.add_child(b)
		_bet_btns.append({"btn": b, "amt": a_i})
	_refresh_bet_btns()
	return row


func _refresh_bet_btns() -> void:
	for entry in _bet_btns:
		var b: Button = entry["btn"]
		var sel: bool = int(entry["amt"]) == _bet
		if sel:
			_style_btn(b, Color(0.62, 0.44, 0.12), Color(1.0, 0.90, 0.48), Color(1.0, 0.98, 0.90), 10)
		else:
			_style_btn(b, Color(0.16, 0.08, 0.11), Color(0.55, 0.44, 0.28), Color(0.88, 0.82, 0.72), 10)


# ==============================================================================
# 1. SLOT MACHINE（零と砂時計のスロット）
# ==============================================================================
func _build_slot() -> void:
	_slot_tex_cache.clear()
	for s in SLOT_SYMS:
		_slot_tex_cache.append(TexLoader.load_tex(str(s.get("tex", ""))))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 6)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_body_box.add_child(vb)

	var reels_h: HBoxContainer = HBoxContainer.new()
	reels_h.alignment = BoxContainer.ALIGNMENT_CENTER
	reels_h.add_theme_constant_override("separation", 18)
	vb.add_child(reels_h)

	_slot_reel_rects.clear()
	_slot_reel_lbls.clear()
	_slot_sub_lbls.clear()
	_slot_frames.clear()
	for i in range(3):
		var p: PanelContainer = PanelContainer.new()
		p.custom_minimum_size = Vector2(124, 112)
		p.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.035, 0.06), Color(0.88, 0.72, 0.36), 3, 8))
		reels_h.add_child(p)
		_slot_frames.append(p)
		var rv: VBoxContainer = VBoxContainer.new()
		rv.alignment = BoxContainer.ALIGNMENT_CENTER
		rv.add_theme_constant_override("separation", 2)
		p.add_child(rv)
		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(76, 76)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		rv.add_child(tr)
		_slot_reel_rects.append(tr)
		var rl: Label = Label.new()
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_size_override("font_size", 36)
		rl.visible = false
		rv.add_child(rl)
		_slot_reel_lbls.append(rl)
		var sl: Label = Label.new()
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_size_override("font_size", 9)
		sl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
		rv.add_child(sl)
		_slot_sub_lbls.append(sl)
	_update_slot_visuals()

	# Illustrated miniature payout strip
	var pay_row: HBoxContainer = HBoxContainer.new()
	pay_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pay_row.add_theme_constant_override("separation", 8)
	vb.add_child(pay_row)
	for si in range(SLOT_SYMS.size()):
		var sym: Dictionary = SLOT_SYMS[si]
		var item_h: HBoxContainer = HBoxContainer.new()
		item_h.add_theme_constant_override("separation", 3)
		pay_row.add_child(item_h)
		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if si < _slot_tex_cache.size():
			icon.texture = _slot_tex_cache[si]
		item_h.add_child(icon)
		var pl: Label = Label.new()
		pl.add_theme_font_size_override("font_size", 9)
		pl.add_theme_color_override("font_color", sym["col"])
		pl.text = "×%d" % int(sym["mult"])
		item_h.add_child(pl)
	var sub_pay: Label = Label.new()
	sub_pay.add_theme_font_size_override("font_size", 8)
	sub_pay.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
	sub_pay.text = "（零の白玉1つ:×1 / 含む2揃い:×2）"
	pay_row.add_child(sub_pay)

	vb.add_child(_make_bet_row([5, 10, 25, 50, 100]))

	var act_h: HBoxContainer = HBoxContainer.new()
	act_h.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(act_h)

	_slot_spin_btn = Button.new()
	_slot_spin_btn.text = "★ まわす（SPIN）"
	_slot_spin_btn.custom_minimum_size = Vector2(210, 34)
	_style_btn(_slot_spin_btn, Color(0.58, 0.12, 0.16), Color(0.98, 0.82, 0.38), Color(1.0, 0.97, 0.86), 13)
	_slot_spin_btn.pressed.connect(_start_slot_spin)
	act_h.add_child(_slot_spin_btn)


func _roll_slot_symbol() -> int:
	var tot: int = 0
	for s in SLOT_SYMS:
		tot += int(s["w"])
	var r: int = randi() % tot
	var acc: int = 0
	for i in range(SLOT_SYMS.size()):
		acc += int(SLOT_SYMS[i]["w"])
		if r < acc:
			return i
	return SLOT_SYMS.size() - 1


func _update_slot_visuals() -> void:
	for i in range(3):
		var s_idx: int = int(_slot_reels[i])
		var sym: Dictionary = SLOT_SYMS[s_idx]
		var tr: TextureRect = _slot_reel_rects[i]
		var rl: Label = _slot_reel_lbls[i]
		var sl: Label = _slot_sub_lbls[i]
		var tex: Texture2D = _slot_tex_cache[s_idx] if s_idx < _slot_tex_cache.size() else null
		if tex != null:
			tr.texture = tex
			tr.visible = true
			rl.visible = false
		else:
			tr.visible = false
			rl.visible = true
			rl.text = str(sym["ch"])
			rl.add_theme_color_override("font_color", sym["col"])
		sl.text = str(sym["sub"])
		sl.add_theme_color_override("font_color", sym["col"])
		var frame_p: PanelContainer = _slot_frames[i]
		var b_col: Color = sym["col"] if (not _slot_spinning or bool(_slot_stopped[i])) else Color(0.88, 0.72, 0.36)
		frame_p.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.035, 0.06), b_col, 3, 8))


func _start_slot_spin() -> void:
	if _slot_spinning:
		return
	if _coins() < _bet:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "コインが足りません！ 右上の「+50枚両替」か両替カウンターでコインを手に入れてください。"
		return
	_add_coins(-_bet)
	_slot_spinning = true
	_slot_t = 0.0
	_slot_tick_t = 0.0
	_slot_targets = [_roll_slot_symbol(), _roll_slot_symbol(), _roll_slot_symbol()]
	var reach: bool = int(_slot_targets[0]) == int(_slot_targets[1])
	_slot_stops = [0.50, 0.95, 1.75 if reach else 1.35]
	_slot_stopped = [false, false, false]
	_slot_spin_btn.disabled = true
	AudioManager.play_se("se_cursor")
	_msg_lbl.text = "リールが勢いよく回転している……！ アレクセイ「こい、零（ゼロ）よ、揃ってくれ……！」"


func _finish_slot() -> void:
	_slot_spinning = false
	_slot_spin_btn.disabled = false
	var a: int = int(_slot_reels[0])
	var b: int = int(_slot_reels[1])
	var c: int = int(_slot_reels[2])
	var mult: int = 0
	var zero_cnt: int = (1 if a == 0 else 0) + (1 if b == 0 else 0) + (1 if c == 0 else 0)
	if a == b and b == c:
		mult = int(SLOT_SYMS[a]["mult"])
	elif (a == b or b == c or a == c) and zero_cnt >= 1:
		mult = 2
	elif zero_cnt >= 1:
		mult = 1
	if mult > 0:
		var win: int = _bet * mult
		_add_coins(win)
		if a == 0 and b == 0 and c == 0:
			Game.set_flag("casino_zero_hit", true)
			Game.set_flag("casino_jackpots", int(Game.get_flag("casino_jackpots", 0)) + 1)
			AudioManager.play_se("se_levelup")
			_msg_lbl.text = "★★★ ZÉRO JACKPOT!! 零が3つ揃った！！ +%dコイン獲得！（おばあさまが大歓声を上げている！）" % win
		elif mult >= 8:
			AudioManager.play_se("se_levelup")
			_msg_lbl.text = "★ 大当たり！「%s」3つ揃い（×%d）！ +%dコイン獲得！" % [str(SLOT_SYMS[a]["sub"]), mult, win]
		elif mult >= 2:
			AudioManager.play_se("se_coin")
			_msg_lbl.text = "当たり！（×%d） +%dコイン獲得！" % [mult, win]
		else:
			AudioManager.play_se("se_coin")
			_msg_lbl.text = "『零（０）』が顔を出した！ 賭け金返還（+%dコイン）" % win
	else:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "はずれ…… アレクセイ「ちくしょう、いまのは惜しかった！ 次こそ回る番だ！」"


# ==============================================================================
# 2. ROULETTE（ルーレッテンブルクの零盤）
# ==============================================================================
func _build_roulette() -> void:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 10)
	_body_box.add_child(hb)

	# Left: Custom-drawn spinning wheel
	var w_wrap: PanelContainer = PanelContainer.new()
	w_wrap.custom_minimum_size = Vector2(215, 224)
	w_wrap.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.02, 0.03), Color(0.84, 0.68, 0.34), 2, 6))
	hb.add_child(w_wrap)

	_roul_wheel = Control.new()
	_roul_wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roul_wheel.draw.connect(_draw_roulette_wheel)
	w_wrap.add_child(_roul_wheel)

	# Right: Betting Board & Controls
	var rv: VBoxContainer = VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 5)
	hb.add_child(rv)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(grid)

	_roul_type_btns.clear()
	var choices: Array = [
		["zero", "★ 零 (0・ZÉRO) [×36]"],
		["single", "数字一点賭け [×36]"],
		["red", "赤 RED [×2]"],
		["black", "黒 BLACK [×2]"],
		["even", "偶数 EVEN [×2]"],
		["odd", "奇数 ODD [×2]"],
		["d1", "1〜12 [×3]"],
		["d2", "13〜24 [×3]"],
		["d3", "25〜36 [×3]"],
	]
	for item in choices:
		var tid: String = str(item[0])
		var tlbl: String = str(item[1])
		var b: Button = Button.new()
		b.text = tlbl
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 24)
		b.pressed.connect(func():
			if _roul_spinning:
				return
			_roul_bet_type = tid
			AudioManager.play_se("se_cursor")
			_refresh_roul_btns()
		)
		grid.add_child(b)
		_roul_type_btns[tid] = b

	# Single number selector cell (fills 10th grid slot cleanly!)
	var num_h: HBoxContainer = HBoxContainer.new()
	num_h.add_theme_constant_override("separation", 3)
	num_h.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_child(num_h)

	var b_prev: Button = Button.new()
	b_prev.text = "◀"
	b_prev.custom_minimum_size = Vector2(28, 24)
	_style_btn(b_prev, Color(0.18, 0.10, 0.14), Color(0.68, 0.56, 0.34), Color(1, 0.94, 0.8), 10)
	b_prev.pressed.connect(func():
		if _roul_spinning:
			return
		_roul_single_num = 36 if _roul_single_num <= 1 else (_roul_single_num - 1)
		_roul_bet_type = "single"
		AudioManager.play_se("se_cursor")
		_refresh_roul_btns()
	)
	num_h.add_child(b_prev)

	_roul_single_lbl = Label.new()
	_roul_single_lbl.custom_minimum_size = Vector2(56, 20)
	_roul_single_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roul_single_lbl.add_theme_font_size_override("font_size", 10)
	_roul_single_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
	num_h.add_child(_roul_single_lbl)

	var b_next: Button = Button.new()
	b_next.text = "▶"
	b_next.custom_minimum_size = Vector2(28, 24)
	_style_btn(b_next, Color(0.18, 0.10, 0.14), Color(0.68, 0.56, 0.34), Color(1, 0.94, 0.8), 10)
	b_next.pressed.connect(func():
		if _roul_spinning:
			return
		_roul_single_num = 1 if _roul_single_num >= 36 else (_roul_single_num + 1)
		_roul_bet_type = "single"
		AudioManager.play_se("se_cursor")
		_refresh_roul_btns()
	)
	num_h.add_child(b_next)

	_refresh_roul_btns()

	rv.add_child(_make_bet_row([10, 25, 50, 100, 250]))

	_roul_spin_btn = Button.new()
	_roul_spin_btn.text = "★ 円盤を回す（FAITES VOS JEUX!）"
	_roul_spin_btn.custom_minimum_size = Vector2(0, 32)
	_style_btn(_roul_spin_btn, Color(0.10, 0.44, 0.24), Color(0.98, 0.84, 0.42), Color(1.0, 0.98, 0.90), 12)
	_roul_spin_btn.pressed.connect(_start_roulette)
	rv.add_child(_roul_spin_btn)


func _refresh_roul_btns() -> void:
	if _roul_single_lbl != null:
		var col_tag: String = "赤" if RED_NUMS.has(_roul_single_num) else "黒"
		_roul_single_lbl.text = "No.%d(%s)" % [_roul_single_num, col_tag]
	for tid in _roul_type_btns.keys():
		var b: Button = _roul_type_btns[tid]
		var sel: bool = str(tid) == _roul_bet_type
		if sel:
			var bg: Color = Color(0.12, 0.50, 0.28) if tid == "zero" else Color(0.58, 0.36, 0.10)
			_style_btn(b, bg, Color(1.0, 0.92, 0.48), Color(1.0, 0.99, 0.92), 9)
		else:
			var base_bg: Color = Color(0.08, 0.24, 0.14) if tid == "zero" else (Color(0.32, 0.08, 0.10) if tid == "red" else Color(0.14, 0.10, 0.14))
			_style_btn(b, base_bg, Color(0.52, 0.44, 0.28), Color(0.88, 0.84, 0.76), 9)


func _draw_roulette_wheel() -> void:
	if _roul_wheel == null:
		return
	var sz: Vector2 = _roul_wheel.size
	var c: Vector2 = sz * 0.5
	var r_out: float = minf(sz.x, sz.y) * 0.44
	var r_in: float = r_out * 0.56
	# Mahogany outer ring
	_roul_wheel.draw_circle(c, r_out + 7.0, Color(0.28, 0.14, 0.08))
	_roul_wheel.draw_arc(c, r_out + 7.0, 0.0, TAU, 48, Color(0.92, 0.76, 0.38), 2.5)
	# 37 pockets
	var n: int = WHEEL_ORDER.size()
	var step: float = TAU / float(n)
	for i in range(n):
		var a0: float = _roul_angle + float(i) * step - PI * 0.5 - step * 0.5
		var a1: float = a0 + step
		var num: int = int(WHEEL_ORDER[i])
		var col: Color = Color(0.10, 0.58, 0.30) if num == 0 else (Color(0.68, 0.14, 0.16) if RED_NUMS.has(num) else Color(0.10, 0.10, 0.14))
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(cos(a0), sin(a0)) * r_in,
			c + Vector2(cos(a0), sin(a0)) * r_out,
			c + Vector2(cos(a1), sin(a1)) * r_out,
			c + Vector2(cos(a1), sin(a1)) * r_in,
		])
		_roul_wheel.draw_colored_polygon(pts, col)
		_roul_wheel.draw_line(c + Vector2(cos(a0), sin(a0)) * r_in, c + Vector2(cos(a0), sin(a0)) * r_out, Color(0.84, 0.70, 0.36, 0.5), 1.0)
	# Inner gilded hub with collaged ZÉRO pearl medallion
	_roul_wheel.draw_circle(c, r_in, Color(0.12, 0.05, 0.07))
	if _roul_hub_tex != null:
		var hr: float = r_in * 0.78
		_roul_wheel.draw_texture_rect(_roul_hub_tex, Rect2(c.x - hr, c.y - hr, hr * 2.0, hr * 2.0), false, Color(1.0, 1.0, 1.0, 0.30))
	_roul_wheel.draw_arc(c, r_in, 0.0, TAU, 36, Color(0.94, 0.78, 0.40), 2.0)
	# Center result display
	var num_col: Color = Color(0.28, 0.92, 0.56) if _roul_result_num == 0 else (Color(1.0, 0.40, 0.38) if RED_NUMS.has(_roul_result_num) else Color(0.88, 0.88, 0.94))
	var fnt: Font = ThemeDB.fallback_font
	var txt: String = "%d" % _roul_result_num
	_roul_wheel.draw_string(fnt, c + Vector2(-12 if _roul_result_num >= 10 else -6, 7), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, num_col)
	var tag: String = "ZÉRO" if _roul_result_num == 0 else ("RED" if RED_NUMS.has(_roul_result_num) else "BLACK")
	_roul_wheel.draw_string(fnt, c + Vector2(-16, 22), tag, HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.92, 0.84, 0.62))
	# Top golden pointer & ivory ball
	var ptr: PackedVector2Array = PackedVector2Array([
		c + Vector2(0, -r_out + 4.0),
		c + Vector2(-6, -r_out - 9.0),
		c + Vector2(6, -r_out - 9.0),
	])
	_roul_wheel.draw_colored_polygon(ptr, Color(1.0, 0.88, 0.42))
	var ball_r: float = (r_out + r_in) * 0.5
	var ball_ang: float = -PI * 0.5 + (sin(_roul_t * 14.0) * 0.08 if _roul_spinning else 0.0)
	_roul_wheel.draw_circle(c + Vector2(cos(ball_ang), sin(ball_ang)) * ball_r, 4.2, Color(0.98, 0.97, 0.92))


func _start_roulette() -> void:
	if _roul_spinning:
		return
	if _coins() < _bet:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "コインが足りません！ 右上の「+50枚両替」をお使いください。"
		return
	_add_coins(-_bet)
	_roul_spinning = true
	_roul_t = 0.0
	_roul_last_tick_idx = -1
	_roul_spin_btn.disabled = true
	var idx: int = randi() % WHEEL_ORDER.size()
	_roul_result_num = int(WHEEL_ORDER[idx])
	var step: float = TAU / float(WHEEL_ORDER.size())
	_roul_start_angle = fposmod(_roul_angle, TAU)
	var dest_mod: float = fposmod(-float(idx) * step, TAU)
	_roul_target_angle = dest_mod + TAU * 4.0
	AudioManager.play_se("se_cursor")
	_msg_lbl.text = "クルピエ「Rien ne va plus（締め切りです）―― 象牙の玉が円盤を駆ける……！」"


func _finish_roulette() -> void:
	_roul_spinning = false
	_roul_spin_btn.disabled = false
	var n: int = _roul_result_num
	var is_red: bool = RED_NUMS.has(n)
	var mult: int = 0
	match _roul_bet_type:
		"zero":
			if n == 0: mult = 36
		"single":
			if n == _roul_single_num: mult = 36
		"red":
			if n > 0 and is_red: mult = 2
		"black":
			if n > 0 and not is_red: mult = 2
		"even":
			if n > 0 and n % 2 == 0: mult = 2
		"odd":
			if n > 0 and n % 2 == 1: mult = 2
		"d1":
			if n >= 1 and n <= 12: mult = 3
		"d2":
			if n >= 13 and n <= 24: mult = 3
		"d3":
			if n >= 25 and n <= 36: mult = 3
	var cname: String = "緑・零（ZÉRO）" if n == 0 else (("赤 " if is_red else "黒 ") + str(n))
	if mult > 0:
		var win: int = _bet * mult
		_add_coins(win)
		if n == 0 and _roul_bet_type == "zero":
			Game.set_flag("casino_zero_hit", true)
			AudioManager.play_se("se_levelup")
			_msg_lbl.text = "★★★ 零（ZÉRO）的中！！ ×36倍で +%dコイン！！ おばあさま「見たかい将軍！ あたしの言ったとおりだろ！」" % win
		elif mult >= 36:
			AudioManager.play_se("se_levelup")
			_msg_lbl.text = "★★★ 一点賭け的中（%s）！ ×36倍で +%dコイン獲得！！" % [cname, win]
		else:
			AudioManager.play_se("se_coin")
			_msg_lbl.text = "出目は【%s】！ 的中（×%d） +%dコイン獲得！" % [cname, mult, win]
	else:
		AudioManager.play_se("se_cancel")
		if n == 0:
			_msg_lbl.text = "出目は【零（ZÉRO）】……！ クルピエ「零はすべてを飲み込みます。将軍が気を失いそうですな」"
		else:
			_msg_lbl.text = "出目は【%s】……はずれ。アレクセイ「もう一回だ！ 今度こそ運がこちらへ傾く！」" % cname
	if _roul_wheel != null:
		_roul_wheel.queue_redraw()


# ==============================================================================
# 3. BLACKJACK（21の卓）
# ==============================================================================
func _build_blackjack() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 6)
	_body_box.add_child(vb)

	_bj_dealer_lbl = Label.new()
	_bj_dealer_lbl.add_theme_font_size_override("font_size", 10)
	_bj_dealer_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.56))
	_bj_dealer_lbl.text = "ディーラー（クルピエ）"
	vb.add_child(_bj_dealer_lbl)

	_bj_dealer_cards = HBoxContainer.new()
	_bj_dealer_cards.custom_minimum_size = Vector2(0, 62)
	_bj_dealer_cards.add_theme_constant_override("separation", 8)
	vb.add_child(_bj_dealer_cards)

	_bj_player_lbl = Label.new()
	_bj_player_lbl.add_theme_font_size_override("font_size", 10)
	_bj_player_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 0.88))
	_bj_player_lbl.text = "あなたの手札"
	vb.add_child(_bj_player_lbl)

	_bj_player_cards = HBoxContainer.new()
	_bj_player_cards.custom_minimum_size = Vector2(0, 62)
	_bj_player_cards.add_theme_constant_override("separation", 8)
	vb.add_child(_bj_player_cards)

	vb.add_child(_make_bet_row([10, 25, 50, 100, 250]))

	var act_h: HBoxContainer = HBoxContainer.new()
	act_h.alignment = BoxContainer.ALIGNMENT_CENTER
	act_h.add_theme_constant_override("separation", 8)
	vb.add_child(act_h)

	_bj_deal_btn = Button.new()
	_bj_deal_btn.text = "★ 配る（DEAL）"
	_bj_deal_btn.custom_minimum_size = Vector2(126, 32)
	_style_btn(_bj_deal_btn, Color(0.56, 0.14, 0.16), Color(0.98, 0.82, 0.38), Color(1, 0.97, 0.88), 11)
	_bj_deal_btn.pressed.connect(_bj_start)
	act_h.add_child(_bj_deal_btn)

	_bj_hit_btn = Button.new()
	_bj_hit_btn.text = "ヒット（もう1枚）"
	_bj_hit_btn.custom_minimum_size = Vector2(126, 32)
	_style_btn(_bj_hit_btn, Color(0.14, 0.34, 0.22), Color(0.68, 0.90, 0.62), Color(0.95, 1.0, 0.92), 10)
	_bj_hit_btn.pressed.connect(_bj_hit)
	act_h.add_child(_bj_hit_btn)

	_bj_stand_btn = Button.new()
	_bj_stand_btn.text = "スタンド（勝負）"
	_bj_stand_btn.custom_minimum_size = Vector2(126, 32)
	_style_btn(_bj_stand_btn, Color(0.24, 0.18, 0.42), Color(0.76, 0.70, 0.96), Color(0.96, 0.94, 1.0), 10)
	_bj_stand_btn.pressed.connect(_bj_stand)
	act_h.add_child(_bj_stand_btn)

	_bj_dbl_btn = Button.new()
	_bj_dbl_btn.text = "ダブル（2倍賭け）"
	_bj_dbl_btn.custom_minimum_size = Vector2(126, 32)
	_style_btn(_bj_dbl_btn, Color(0.48, 0.32, 0.10), Color(0.98, 0.84, 0.42), Color(1.0, 0.96, 0.84), 10)
	_bj_dbl_btn.pressed.connect(_bj_double)
	act_h.add_child(_bj_dbl_btn)

	_bj_refresh_ui()


func _new_deck() -> Array:
	var d: Array = []
	for s in range(4):
		for r in range(1, 14):
			d.append({"s": s, "r": r})
	d.shuffle()
	return d


func _bj_score(hand: Array) -> int:
	var tot: int = 0
	var aces: int = 0
	for c in hand:
		var r: int = int(c["r"])
		if r == 1:
			aces += 1
			tot += 11
		elif r >= 10:
			tot += 10
		else:
			tot += r
	while tot > 21 and aces > 0:
		tot -= 10
		aces -= 1
	return tot


func _make_card_widget(card: Dictionary, hidden: bool = false, w: int = 54, h: int = 60) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(w, h)
	if hidden:
		p.add_theme_stylebox_override("panel", _make_style(Color(0.32, 0.08, 0.12), Color(0.88, 0.72, 0.38), 2, 5))
		var back_tr: TextureRect = TextureRect.new()
		back_tr.custom_minimum_size = Vector2(w - 14, h - 14)
		back_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		back_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		back_tr.texture = _card_tex("res://art/oddities/odd_night_mirror.png")
		back_tr.modulate = Color(1.0, 0.90, 0.65, 0.92)
		p.add_child(back_tr)
		return p
	p.add_theme_stylebox_override("panel", _make_style(Color(0.96, 0.93, 0.86), Color(0.76, 0.62, 0.36), 2, 5))
	var s_i: int = int(card["s"])
	var r_i: int = int(card["r"])
	var is_red: bool = s_i == 1 or s_i == 2
	var col: Color = Color(0.76, 0.12, 0.14) if is_red else Color(0.12, 0.12, 0.18)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	p.add_child(vb)
	var l1: Label = Label.new()
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 11)
	l1.add_theme_color_override("font_color", col)
	l1.text = "%s%s" % [str(RANKS[r_i - 1]), str(SUITS[s_i])]
	vb.add_child(l1)
	var ctr: TextureRect = TextureRect.new()
	ctr.custom_minimum_size = Vector2(30, 30)
	ctr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ctr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ctr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ctr.texture = _tex_for_card(card)
	vb.add_child(ctr)
	return p


func _bj_refresh_ui() -> void:
	for c in _bj_dealer_cards.get_children():
		c.queue_free()
	for c in _bj_player_cards.get_children():
		c.queue_free()
	for i in range(_bj_dealer.size()):
		_bj_dealer_cards.add_child(_make_card_widget(_bj_dealer[i], _bj_hide_hole and i == 1))
	for c in _bj_player:
		_bj_player_cards.add_child(_make_card_widget(c, false))
	if _bj_dealer.is_empty():
		_bj_dealer_lbl.text = "ディーラー（クルピエ）"
		_bj_player_lbl.text = "あなたの手札"
	else:
		var d_txt: String = "？" if _bj_hide_hole else str(_bj_score(_bj_dealer))
		_bj_dealer_lbl.text = "ディーラー（クルピエ）　合計：%s" % d_txt
		_bj_player_lbl.text = "あなたの手札　合計：%d　（賭け金：%d枚）" % [_bj_score(_bj_player), _bj_round_bet]
	_bj_deal_btn.disabled = _bj_in_round
	_bj_hit_btn.disabled = not _bj_in_round
	_bj_stand_btn.disabled = not _bj_in_round
	_bj_dbl_btn.disabled = (not _bj_in_round) or _bj_player.size() != 2 or _coins() < _bj_round_bet


func _bj_start() -> void:
	if _bj_in_round:
		return
	if _coins() < _bet:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "コインが足りません！ 右上の「+50枚両替」をお使いください。"
		return
	_bj_round_bet = _bet
	_add_coins(-_bj_round_bet)
	_bj_deck = _new_deck()
	_bj_player = [_bj_deck.pop_back(), _bj_deck.pop_back()]
	_bj_dealer = [_bj_deck.pop_back(), _bj_deck.pop_back()]
	_bj_in_round = true
	_bj_hide_hole = true
	AudioManager.play_se("se_cursor")
	var ps: int = _bj_score(_bj_player)
	if ps == 21:
		_bj_resolve(true)
		return
	_msg_lbl.text = "クルピエ「もう1枚引きますか（ヒット）、それとも勝負しますか（スタンド）？」"
	_bj_refresh_ui()


func _bj_hit() -> void:
	if not _bj_in_round:
		return
	_bj_player.append(_bj_deck.pop_back())
	AudioManager.play_se("se_cursor")
	var ps: int = _bj_score(_bj_player)
	if ps > 21:
		_bj_resolve(false)
	elif ps == 21:
		_bj_stand()
	else:
		_msg_lbl.text = "現在 %d。もう1枚引きますか？" % ps
		_bj_refresh_ui()


func _bj_double() -> void:
	if not _bj_in_round or _bj_player.size() != 2 or _coins() < _bj_round_bet:
		return
	_add_coins(-_bj_round_bet)
	_bj_round_bet *= 2
	_bj_player.append(_bj_deck.pop_back())
	AudioManager.play_se("se_coin")
	if _bj_score(_bj_player) > 21:
		_bj_resolve(false)
	else:
		_bj_stand()


func _bj_stand() -> void:
	if not _bj_in_round:
		return
	_bj_hide_hole = false
	while _bj_score(_bj_dealer) < 17:
		_bj_dealer.append(_bj_deck.pop_back())
	_bj_resolve(false)


func _bj_resolve(natural_bj: bool) -> void:
	_bj_in_round = false
	_bj_hide_hole = false
	var ps: int = _bj_score(_bj_player)
	var ds: int = _bj_score(_bj_dealer)
	if ps > 21:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "バースト（%d）！ クルピエ「欲をかきすぎましたな、お客様」" % ps
	elif natural_bj and ds != 21:
		var win: int = int(round(float(_bj_round_bet) * 2.5))
		_add_coins(win)
		AudioManager.play_se("se_levelup")
		_msg_lbl.text = "★ BLACKJACK!! 2.5倍配当で +%dコイン獲得！ ポリーナ「……悪くないわね」" % win
	elif ds > 21 or ps > ds:
		var win2: int = _bj_round_bet * 2
		_add_coins(win2)
		AudioManager.play_se("se_coin")
		_msg_lbl.text = "勝利！（あなた %d vs ディーラー %d） +%dコイン獲得！" % [ps, ds, win2]
	elif ps == ds:
		_add_coins(_bj_round_bet)
		AudioManager.play_se("se_cursor")
		_msg_lbl.text = "引き分け（%d vs %d）。賭け金 %dコインを返還しました。" % [ps, ds, _bj_round_bet]
	else:
		AudioManager.play_se("se_cancel")
		_msg_lbl.text = "敗北……（あなた %d vs ディーラー %d） ド・グリュー侯爵が冷たく微笑んでいる。" % [ps, ds]
	_bj_refresh_ui()


# ==============================================================================
# 4. POKER（5カード・ドローポーカー）
# ==============================================================================
func _build_poker() -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 6)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_body_box.add_child(vb)

	var pay: Label = Label.new()
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pay.add_theme_font_size_override("font_size", 9)
	pay.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56))
	pay.text = "ロイヤル×100 | SF×40 | 4カード×20 | フルハウス×9 | フラッシュ×6 | ストレート×4 | 3カード×3 | 2ペア×2 | J+ペア×1"
	vb.add_child(pay)

	var cards_h: HBoxContainer = HBoxContainer.new()
	cards_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_h.add_theme_constant_override("separation", 10)
	vb.add_child(cards_h)

	_pk_card_btns.clear()
	_pk_card_panels.clear()
	_pk_card_ranks.clear()
	_pk_card_arts.clear()
	_pk_hold_lbls.clear()
	for i in range(5):
		var col_v: VBoxContainer = VBoxContainer.new()
		col_v.add_theme_constant_override("separation", 2)
		cards_h.add_child(col_v)

		var hl: Label = Label.new()
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.custom_minimum_size = Vector2(96, 16)
		hl.add_theme_font_size_override("font_size", 10)
		hl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
		hl.text = ""
		col_v.add_child(hl)
		_pk_hold_lbls.append(hl)

		var wrap: Control = Control.new()
		wrap.custom_minimum_size = Vector2(96, 94)
		col_v.add_child(wrap)

		var cp: PanelContainer = PanelContainer.new()
		cp.set_anchors_preset(Control.PRESET_FULL_RECT)
		cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(cp)
		_pk_card_panels.append(cp)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cp.add_child(cv)

		var rl: Label = Label.new()
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_size_override("font_size", 13)
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(rl)
		_pk_card_ranks.append(rl)

		var art_tr: TextureRect = TextureRect.new()
		art_tr.custom_minimum_size = Vector2(54, 54)
		art_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		art_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(art_tr)
		_pk_card_arts.append(art_tr)

		var cb: Button = Button.new()
		cb.set_anchors_preset(Control.PRESET_FULL_RECT)
		cb.flat = true
		cb.focus_mode = Control.FOCUS_NONE
		var ci: int = i
		cb.pressed.connect(func():
			if _pk_phase != "hold":
				return
			_pk_holds[ci] = not bool(_pk_holds[ci])
			AudioManager.play_se("se_cursor")
			_pk_refresh_ui()
		)
		wrap.add_child(cb)
		_pk_card_btns.append(cb)

	vb.add_child(_make_bet_row([10, 25, 50, 100, 250]))

	var act_h: HBoxContainer = HBoxContainer.new()
	act_h.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(act_h)

	_pk_action_btn = Button.new()
	_pk_action_btn.text = "★ 配る（DEAL）"
	_pk_action_btn.custom_minimum_size = Vector2(220, 34)
	_style_btn(_pk_action_btn, Color(0.56, 0.14, 0.16), Color(0.98, 0.82, 0.38), Color(1.0, 0.97, 0.86), 12)
	_pk_action_btn.pressed.connect(_pk_on_action)
	act_h.add_child(_pk_action_btn)

	_pk_refresh_ui()


func _pk_refresh_ui() -> void:
	for i in range(5):
		var cp: PanelContainer = _pk_card_panels[i]
		var rl: Label = _pk_card_ranks[i]
		var art_tr: TextureRect = _pk_card_arts[i]
		var hl: Label = _pk_hold_lbls[i]
		if i < _pk_hand.size():
			var c: Dictionary = _pk_hand[i]
			var s_i: int = int(c["s"])
			var r_i: int = int(c["r"])
			var is_red: bool = s_i == 1 or s_i == 2
			var col: Color = Color(0.76, 0.12, 0.14) if is_red else Color(0.10, 0.10, 0.16)
			rl.text = "%s %s" % [str(RANKS[r_i - 1]), str(SUITS[s_i])]
			rl.add_theme_color_override("font_color", col)
			art_tr.texture = _tex_for_card(c)
			art_tr.modulate = Color(1.0, 1.0, 1.0, 1.0)
			var held: bool = bool(_pk_holds[i])
			hl.text = "★ HOLD" if held else ""
			var border: Color = Color(1.0, 0.86, 0.24) if held else Color(0.72, 0.58, 0.36)
			var bg: Color = Color(1.0, 0.97, 0.84) if held else Color(0.95, 0.92, 0.86)
			cp.add_theme_stylebox_override("panel", _make_style(bg, border, 3 if held else 2, 5))
		else:
			rl.text = "ROULETTEN"
			rl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.42))
			art_tr.texture = _card_tex("res://art/oddities/odd_night_mirror.png")
			art_tr.modulate = Color(1.0, 0.90, 0.68, 0.92)
			hl.text = ""
			cp.add_theme_stylebox_override("panel", _make_style(Color(0.28, 0.08, 0.12), Color(0.82, 0.68, 0.36), 2, 5))
	if _pk_phase == "hold":
		_pk_action_btn.text = "★ 引き直す（DRAW）"
		_style_btn(_pk_action_btn, Color(0.12, 0.44, 0.24), Color(0.98, 0.86, 0.42), Color(1.0, 0.98, 0.90), 12)
	else:
		_pk_action_btn.text = "★ 配る（DEAL）"
		_style_btn(_pk_action_btn, Color(0.56, 0.14, 0.16), Color(0.98, 0.82, 0.38), Color(1.0, 0.97, 0.86), 12)


func _pk_on_action() -> void:
	if _pk_phase == "idle":
		if _coins() < _bet:
			AudioManager.play_se("se_cancel")
			_msg_lbl.text = "コインが足りません！ 右上の「+50枚両替」をお使いください。"
			return
		_pk_round_bet = _bet
		_add_coins(-_pk_round_bet)
		_pk_deck = _new_deck()
		_pk_hand = []
		for _i in range(5):
			_pk_hand.append(_pk_deck.pop_back())
		_pk_holds = [false, false, false, false, false]
		_pk_phase = "hold"
		AudioManager.play_se("se_cursor")
		_msg_lbl.text = "残したい札をタップして【HOLD】にし、「引き直す（DRAW）」を押してください！"
		_pk_refresh_ui()
	else:
		for i in range(5):
			if not bool(_pk_holds[i]):
				_pk_hand[i] = _pk_deck.pop_back()
		_pk_phase = "idle"
		var res: Dictionary = _eval_poker(_pk_hand)
		var mult: int = int(res["mult"])
		var hname: String = str(res["name"])
		if mult > 0:
			var win: int = _pk_round_bet * mult
			_add_coins(win)
			if mult >= 9:
				AudioManager.play_se("se_levelup")
				_msg_lbl.text = "★★★ %s（×%d）！！ +%dコイン獲得！ 将軍が驚愕して椅子から落ちた！" % [hname, mult, win]
			else:
				AudioManager.play_se("se_coin")
				_msg_lbl.text = "★ %s（×%d）！ +%dコイン獲得！" % [hname, mult, win]
		else:
			AudioManager.play_se("se_cancel")
			_msg_lbl.text = "役なし…… ブランシュ「まあ、次はきっと良い札が来ますわよ」"
		_pk_refresh_ui()


func _eval_poker(hand: Array) -> Dictionary:
	var counts: Dictionary = {}
	var suits_cnt: Dictionary = {}
	var vals: Array = []
	for c in hand:
		var r: int = int(c["r"])
		var s: int = int(c["s"])
		var v: int = 14 if r == 1 else r
		vals.append(v)
		counts[v] = int(counts.get(v, 0)) + 1
		suits_cnt[s] = int(suits_cnt.get(s, 0)) + 1
	vals.sort()
	var is_flush: bool = suits_cnt.size() == 1
	var is_straight: bool = false
	if counts.size() == 5:
		if int(vals[4]) - int(vals[0]) == 4:
			is_straight = true
		elif vals == [2, 3, 4, 5, 14]:
			is_straight = true
	var freq: Array = []
	for k in counts.keys():
		freq.append(int(counts[k]))
	freq.sort()
	freq.reverse()
	if is_flush and is_straight and vals == [10, 11, 12, 13, 14]:
		return {"name": "ロイヤルストレートフラッシュ", "mult": 100}
	if is_flush and is_straight:
		return {"name": "ストレートフラッシュ", "mult": 40}
	if freq.size() >= 1 and int(freq[0]) == 4:
		return {"name": "フォーカード", "mult": 20}
	if freq.size() >= 2 and int(freq[0]) == 3 and int(freq[1]) == 2:
		return {"name": "フルハウス", "mult": 9}
	if is_flush:
		return {"name": "フラッシュ", "mult": 6}
	if is_straight:
		return {"name": "ストレート", "mult": 4}
	if freq.size() >= 1 and int(freq[0]) == 3:
		return {"name": "スリーカード", "mult": 3}
	if freq.size() >= 2 and int(freq[0]) == 2 and int(freq[1]) == 2:
		return {"name": "ツーペア", "mult": 2}
	if freq.size() >= 1 and int(freq[0]) == 2:
		for k in counts.keys():
			if int(counts[k]) == 2 and int(k) >= 11:
				return {"name": "ジャックス・オア・ベター", "mult": 1}
	return {"name": "役なし", "mult": 0}


# ==============================================================================
# ANIMATION TICK
# ==============================================================================
func _process(delta: float) -> void:
	_sync_msg_portrait()
	if _slot_spinning:
		_slot_t += delta
		_slot_tick_t += delta
		var do_tick: bool = _slot_tick_t >= 0.06
		if do_tick:
			_slot_tick_t = 0.0
		var all_done: bool = true
		for i in range(3):
			if not bool(_slot_stopped[i]):
				if _slot_t >= float(_slot_stops[i]):
					_slot_stopped[i] = true
					_slot_reels[i] = int(_slot_targets[i])
					AudioManager.play_se("se_coin")
				else:
					all_done = false
					if do_tick:
						_slot_reels[i] = (int(_slot_reels[i]) + 1) % SLOT_SYMS.size()
		_update_slot_visuals()
		if all_done:
			_finish_slot()

	if _roul_spinning:
		_roul_t += delta
		var p: float = clampf(_roul_t / _roul_dur, 0.0, 1.0)
		var ease_p: float = 1.0 - pow(1.0 - p, 3.0)
		_roul_angle = lerpf(_roul_start_angle, _roul_target_angle, ease_p)
		var tick_idx: int = int(floor(_roul_angle / (TAU / 37.0)))
		if tick_idx != _roul_last_tick_idx:
			_roul_last_tick_idx = tick_idx
			if p < 0.92:
				AudioManager.play_se("se_cursor")
		if _roul_wheel != null:
			_roul_wheel.queue_redraw()
		if p >= 1.0:
			_finish_roulette()
