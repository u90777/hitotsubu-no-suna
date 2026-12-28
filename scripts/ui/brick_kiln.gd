extends CanvasLayer

## れんが焼きの 窯：刻印れんがを つける・きたえる・みがく・ねりなおす・くだく 画面。
## キーボード：↑↓ で れんがを えらぶ、←→ で する ことを えらぶ、Z/Enter で 決定、X/Esc で もどる。
## スマホ：れんがや ボタンを タップ。

signal closed

const BR = preload("res://scripts/systems/bricks.gd")

enum Mode { LIST, EQUIP, AFFIX }

var mode: int = Mode.LIST
var sel: int = 0
var opt: int = 0
var _list: Array = []
var _opts: Array = []   # [{label, act, arg}]
var _list_box: VBoxContainer
var _scroll: ScrollContainer
var _head_lbl: Label
var _party_lbl: Label
var _name_lbl: Label
var _detail_lbl: Label
var _opt_box: HFlowContainer
var _msg_lbl: Label
var _open_guard := 0.25
var _closed := false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.in_event = true
	Game.release_all_movement_inputs()
	_build()
	_refresh_all()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.02, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 10
	panel.offset_top = 8
	panel.offset_right = -10
	panel.offset_bottom = -8
	panel.clip_contents = true
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.07, 0.05, 0.97)
	sb.border_color = Color(0.85, 0.55, 0.3, 0.95)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var head: HBoxContainer = HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(head)
	_head_lbl = _label(12, Color(1.0, 0.85, 0.6))
	_head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head_lbl.clip_text = true
	_head_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_head_lbl)
	# Reserve fixed space on the right of the header for the pinned close button
	var xb_spacer: Control = Control.new()
	xb_spacer.custom_minimum_size = Vector2(72, 26)
	head.add_child(xb_spacer)
	_party_lbl = _label(9, Color(0.85, 0.82, 0.78))
	_party_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_party_lbl.custom_minimum_size = Vector2(0, 14)
	vb.add_child(_party_lbl)
	var main: HBoxContainer = HBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 8)
	vb.add_child(main)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(240, 0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(_scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 1)
	_scroll.add_child(_list_box)
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	main.add_child(right)
	_name_lbl = _label(12, Color.WHITE)
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	right.add_child(_name_lbl)
	_detail_lbl = _label(10, Color(0.92, 0.9, 0.86))
	_detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_detail_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_detail_lbl)
	_opt_box = HFlowContainer.new()
	_opt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_box.add_theme_constant_override("h_separation", 4)
	_opt_box.add_theme_constant_override("v_separation", 4)
	right.add_child(_opt_box)
	_msg_lbl = _label(10, Color(1.0, 0.92, 0.55))
	_msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	vb.add_child(_msg_lbl)
	var hint: Label = _label(8, Color(0.7, 0.68, 0.66))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.clip_text = true
	var is_touch_k: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	hint.text = "れんがを タップして えらび、下の ボタンで つける・きたえる・くだく" if is_touch_k else "↑↓：れんが　←→：する こと　Z/Enter：決定　X/Esc：もどる・とじる"
	vb.add_child(hint)
	# Pin close button directly to root's top-right so it can NEVER move off-screen
	var xb: Button = Button.new()
	xb.text = "× とじる"
	xb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	xb.offset_left = -84
	xb.offset_right = -16
	xb.offset_top = 14
	xb.offset_bottom = 42
	xb.focus_mode = Control.FOCUS_NONE
	xb.add_theme_font_size_override("font_size", 10)
	xb.add_theme_color_override("font_color", Color(1.0, 0.90, 0.84))
	xb.pressed.connect(func(): if _open_guard <= 0.0: _close())
	root.add_child(xb)


func _label(sz: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _refresh_all() -> void:
	_list = BR.sorted_bag()
	sel = clampi(sel, 0, maxi(0, _list.size() - 1))
	_head_lbl.text = "れんが焼きの 窯　れんがの粉 %d　ふくろ %d/%d" % [BR.dust(), _list.size(), BR.MAX_BAG]
	var pl: Array = []
	for m in Game.party:
		var cid: String = str(m["id"])
		var b: Dictionary = BR.worn_brick(cid)
		pl.append("%s：%s" % [Game.get_member_display_name(cid), (BR.RARITIES[int(b["r"])]["stars"] + BR.display_name(b)) if not b.is_empty() else "（なし）"])
	_party_lbl.text = " ／ ".join(pl)
	for c in _list_box.get_children():
		c.queue_free()
	for i in _list.size():
		var b: Dictionary = _list[i]
		var bt: Button = Button.new()
		bt.focus_mode = Control.FOCUS_NONE
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.clip_text = true
		bt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bt.add_theme_font_size_override("font_size", 9)
		var w: String = BR.worn_by(int(b["uid"]))
		var tag: String = ("[%s]" % Game.get_member_display_name(w).left(2)) if w != "" else ("[鍵]" if bool(b.get("lock", false)) else "")
		bt.text = "%s%s %s Lv%d ／ %d" % [("▶" if i == sel else "　"), tag, BR.display_name(b), int(b["ilvl"]), BR.score(b)]
		bt.add_theme_color_override("font_color", BR.RARITIES[int(b["r"])]["col"])
		bt.add_theme_color_override("font_hover_color", BR.RARITIES[int(b["r"])]["col"])
		var idx: int = i
		bt.pressed.connect(func(): _tap_list(idx))
		_list_box.add_child(bt)
	if _list.is_empty():
		var l: Label = _label(10, Color(0.8, 0.78, 0.74))
		l.text = "れんがが ひとつも ない。\nバベルの塔で 戦ったり つぼを あけたり すると ひろえる。\n（塔の 外の 戦いでも、ときどき）"
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		_list_box.add_child(l)
	_refresh_detail()


func _cur() -> Dictionary:
	if _list.is_empty():
		return {}
	return _list[clampi(sel, 0, _list.size() - 1)]


func _refresh_detail() -> void:
	var b := _cur()
	if b.is_empty():
		_name_lbl.text = ""
		_detail_lbl.text = "最高の つよさ：%d　ひろった 数：%d" % [int(Game.get_flag("brick_best_score", 0)), int(Game.get_flag("brick_found_total", 0))]
	else:
		var r: Dictionary = BR.RARITIES[int(b["r"])]
		_name_lbl.text = "%s %s" % [r["stars"], BR.display_name(b)]
		_name_lbl.add_theme_color_override("font_color", r["col"])
		var lines: Array = []
		var w := BR.worn_by(int(b["uid"]))
		lines.append("%s　Lv%d　つよさ %d%s%s" % [r["name"], int(b["ilvl"]), BR.score(b), ("　つけている：%s" % Game.get_member_display_name(w)) if w != "" else "", "　[鍵]" if bool(b.get("lock", false)) else ""])
		lines.append("（かたち）" + BR.fmt_affix(b, BR.implicit(b), false))
		var i := 1
		for a in b.get("aff", []):
			lines.append("%d. %s" % [i, BR.fmt_affix(b, a)])
			i += 1
		lines.append_array(BR.mei_lines(str(b.get("mei", ""))))
		_detail_lbl.text = "\n".join(lines)
	_build_opts()


func _build_opts() -> void:
	_opts.clear()
	var b := _cur()
	match mode:
		Mode.LIST:
			if not b.is_empty():
				_opts.append({"label": "つける", "act": "equip_menu"})
				_opts.append({"label": "きたえる（粉%d・%d%%）" % [BR.forge_cost(b), int(round(BR.forge_chance(b) * 100.0))], "act": "forge"})
				_opts.append({"label": "みがく／ねりなおす", "act": "affix_menu"})
				_opts.append({"label": "くだく", "act": "dismantle"})
				_opts.append({"label": "鍵を はずす" if bool(b.get("lock", false)) else "鍵を かける", "act": "lock"})
			_opts.append({"label": "★★まで まとめて くだく", "act": "dismantle_low"})
		Mode.EQUIP:
			for m in Game.party:
				_opts.append({"label": Game.get_member_display_name(str(m["id"])) + "に つける", "act": "equip", "arg": str(m["id"])})
			var w := BR.worn_by(int(b.get("uid", -1)))
			if w != "":
				_opts.append({"label": "はずす", "act": "unequip", "arg": w})
			_opts.append({"label": "もどる", "act": "back"})
		Mode.AFFIX:
			var i := 0
			for a in b.get("aff", []):
				_opts.append({"label": "%d みがく（粉%d）" % [i + 1, BR.polish_cost(b)], "act": "polish", "arg": i})
				_opts.append({"label": "%d ねりなおす（粉%d）" % [i + 1, BR.reroll_cost(b)], "act": "reroll", "arg": i})
				i += 1
			_opts.append({"label": "もどる", "act": "back"})
	opt = clampi(opt, 0, maxi(0, _opts.size() - 1))
	for c in _opt_box.get_children():
		c.queue_free()
	for i in _opts.size():
		var bt := Button.new()
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", 10)
		bt.custom_minimum_size = Vector2(0, 28)
		bt.text = ("▶ " if i == opt else "") + str(_opts[i]["label"])
		if i == opt:
			bt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
		var idx := i
		bt.pressed.connect(func(): _tap_opt(idx))
		_opt_box.add_child(bt)


func _tap_list(i: int) -> void:
	if _open_guard > 0.0 or _closed:
		return
	sel = i
	mode = Mode.LIST
	AudioManager.play_se("se_cursor")
	_refresh_all()


func _tap_opt(i: int) -> void:
	if _open_guard > 0.0 or _closed:
		return
	opt = i
	_do()


func _do() -> void:
	if _opts.is_empty():
		return
	var o: Dictionary = _opts[opt]
	var b := _cur()
	var uid: int = int(b.get("uid", -1))
	match str(o["act"]):
		"equip_menu":
			mode = Mode.EQUIP
			opt = 0
			AudioManager.play_se("se_ok")
		"affix_menu":
			mode = Mode.AFFIX
			opt = 0
			AudioManager.play_se("se_ok")
		"back":
			mode = Mode.LIST
			opt = 0
			AudioManager.play_se("se_cancel")
		"equip":
			BR.equip(str(o["arg"]), uid)
			AudioManager.play_se("se_equip")
			_msg("%sに「%s」を つけた。" % [Game.get_member_display_name(str(o["arg"])), BR.display_name(b)])
			mode = Mode.LIST
			opt = 0
		"unequip":
			BR.equip(str(o["arg"]), -1)
			AudioManager.play_se("se_cancel")
			_msg("はずした。")
			mode = Mode.LIST
			opt = 0
		"forge":
			var r := BR.forge(uid)
			if r == -2:
				_msg("れんがの粉が たりない。（いらない れんがを くだくと 粉に なる）")
				AudioManager.play_se("se_cancel")
			elif r == 1:
				AudioManager.play_se("se_levelup")
				_msg("窯の 火が はぜた。「%s」に なった！（能力 ぜんぶ +6%%）" % BR.display_name(BR.find_uid(uid)))
			else:
				AudioManager.play_se("se_wall_bump")
				_msg("ひびが はいって、もとに もどった……（粉だけ へった）")
		"polish", "reroll":
			var idx: int = int(o["arg"])
			var before: String = BR.fmt_affix(b, b["aff"][idx])
			var r2 := BR.polish(uid, idx) if o["act"] == "polish" else BR.reroll(uid, idx)
			if r2 == -2:
				_msg("れんがの粉が たりない。")
				AudioManager.play_se("se_cancel")
			else:
				var nb := BR.find_uid(uid)
				AudioManager.play_se("se_weave")
				_msg("%s → %s" % [before, BR.fmt_affix(nb, nb["aff"][idx])])
		"dismantle":
			if bool(b.get("lock", false)):
				_msg("鍵が かかっている。")
			elif BR.worn_by(uid) != "":
				_msg("つけている れんがは くだけない。")
			else:
				var d := BR.dismantle(uid)
				AudioManager.play_se("se_pot_open")
				_msg("くだいて、れんがの粉 %dに した。" % d)
		"dismantle_low":
			var res: Array = BR.dismantle_low()
			AudioManager.play_se("se_pot_open")
			_msg("★と ★★の れんが %dこを くだいた（粉+%d）。鍵つき・つけている ものは のこした。" % [res[0], res[1]])
		"lock":
			BR.toggle_lock(uid)
			AudioManager.play_se("se_cursor")
	_refresh_all()


func _msg(t: String) -> void:
	_msg_lbl.text = t


func _close() -> void:
	if _closed:
		return
	_closed = true
	AudioManager.play_se("se_menu_close")
	Game.in_event = false
	Game.state_changed.emit()
	closed.emit()


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta


func _ensure_visible() -> void:
	if sel < _list_box.get_child_count():
		var c: Control = _list_box.get_child(sel)
		await get_tree().process_frame
		if is_instance_valid(c):
			_scroll.ensure_control_visible(c)


func _input(event: InputEvent) -> void:
	if _closed or _open_guard > 0.0:
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var kc: int = event.keycode
	var handled := true
	if kc == KEY_UP or kc == KEY_W:
		if mode == Mode.LIST:
			if not _list.is_empty():
				sel = (sel - 1 + _list.size()) % _list.size()
				AudioManager.play_se("se_cursor")
				_refresh_all()
				_ensure_visible()
		else:
			_move_opt(-1)
	elif kc == KEY_DOWN or kc == KEY_S:
		if mode == Mode.LIST:
			if not _list.is_empty():
				sel = (sel + 1) % _list.size()
				AudioManager.play_se("se_cursor")
				_refresh_all()
				_ensure_visible()
		else:
			_move_opt(1)
	elif kc == KEY_LEFT or kc == KEY_A:
		_move_opt(-1)
	elif kc == KEY_RIGHT or kc == KEY_D:
		_move_opt(1)
	elif kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE or kc == KEY_Z:
		if not event.echo:
			_do()
	elif kc == KEY_ESCAPE or kc == KEY_X or kc == KEY_BACKSPACE:
		if not event.echo:
			if mode != Mode.LIST:
				mode = Mode.LIST
				opt = 0
				AudioManager.play_se("se_cancel")
				_refresh_all()
			else:
				_close()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _move_opt(d: int) -> void:
	if _opts.is_empty():
		return
	opt = (opt + d + _opts.size()) % _opts.size()
	AudioManager.play_se("se_cursor")
	_build_opts()
