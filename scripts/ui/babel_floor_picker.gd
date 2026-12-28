extends CanvasLayer

## バベルの塔：はじめる 階を えらぶ 窓。1階〜これまでの 最高階 の どれでも えらべる。
## キーボード：←→ で ±1、↑↓ で ±10、Enter で 決定、Esc で やめる。スマホ：ボタンを タップ。
## スマホでは 1回の タップが「タッチ」と「まねた マウス」の 2つで とどくので、まねた ほうは すてる。

signal done(floor_no: int)

var max_floor: int = 1
var value: int = 1
var _num_lbl: Label
var _emitted := false
var _open_guard := 0.25
var _hit: Array = []
var _last_tap_ms := -1000
var _last_tap_pos := Vector2(-999, -999)


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.in_event = true
	Game.release_all_movement_inputs()
	value = clampi(value, 1, maxi(1, max_floor))
	_build()
	_refresh()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.05, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.06, 0.96)
	sb.border_color = Color(0.80, 0.58, 0.38, 0.95)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(head)
	var title := Label.new()
	title.text = "バベルの塔 ― はじめる 階（1〜%d階）" % max_floor
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.99, 0.86, 0.62))
	head.add_child(title)
	head.add_child(_btn("×", "CLOSE", Vector2(40, 30)))
	_num_lbl = Label.new()
	_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num_lbl.add_theme_font_size_override("font_size", 28)
	_num_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	vb.add_child(_num_lbl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(row)
	for k in ["-10", "-1", "+1", "+10"]:
		row.add_child(_btn(k, k, Vector2(70, 44)))
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 8)
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(row2)
	row2.add_child(_btn("1階", "MIN", Vector2(96, 40)))
	row2.add_child(_btn("最高階", "MAX", Vector2(96, 40)))
	row2.add_child(_btn("決定", "OK", Vector2(96, 40)))
	var hint := Label.new()
	var is_touch_fp: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	hint.text = "ボタンを タップして 階を えらぶ" if is_touch_fp else "←→：1階ずつ　↑↓：10階ずつ　Enter：決定"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.76, 0.74, 0.8))
	vb.add_child(hint)


func _btn(t: String, key: String, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 14)
	_hit.append({"btn": b, "key": key})
	return b


func _refresh() -> void:
	_num_lbl.text = "%d 階" % value


func _finish(v: int) -> void:
	if _emitted:
		return
	_emitted = true
	AudioManager.play_se("se_ok" if v > 0 else "se_cancel")
	done.emit(v)


func _on_key(k: String) -> void:
	if _emitted:
		return
	match k:
		"CLOSE":
			_finish(0)
			return
		"OK":
			_finish(value)
			return
		"MIN":
			value = 1
		"MAX":
			value = max_floor
		_:
			value = clampi(value + int(k), 1, max_floor)
	AudioManager.play_se("se_cursor")
	_refresh()


func _tap(pos: Vector2) -> void:
	if _open_guard > 0.0 or _emitted:
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap_ms < 180 and pos.distance_to(_last_tap_pos) < 24.0:
		return
	_last_tap_ms = now
	_last_tap_pos = pos
	for e in _hit:
		var b: Button = e["btn"]
		if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().grow(3.0).has_point(pos):
			_on_key(str(e["key"]))
			return


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta


func _input(event: InputEvent) -> void:
	if _emitted:
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_tap(event.position)
		return
	if event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
			_tap(event.position)
		return
	if _open_guard > 0.0:
		return
	if event is InputEventKey and event.pressed:
		var kc: int = event.keycode
		var handled := true
		if kc == KEY_LEFT or kc == KEY_A:
			_on_key("-1")
		elif kc == KEY_RIGHT or kc == KEY_D:
			_on_key("+1")
		elif kc == KEY_DOWN or kc == KEY_S:
			_on_key("-10")
		elif kc == KEY_UP or kc == KEY_W:
			_on_key("+10")
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE or kc == KEY_Z:
			if not event.echo:
				_on_key("OK")
		elif kc == KEY_ESCAPE or kc == KEY_X or kc == KEY_BACKSPACE:
			if not event.echo:
				_on_key("CLOSE")
		else:
			handled = false
		if handled:
			get_viewport().set_input_as_handled()
