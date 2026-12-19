extends CanvasLayer

## 4-digit Password Input Modal for m00_hakoniwa's Balloon ("メタいふうせん").
## Hardened for Android & PC:
## - Renders on layer 60 (above dialogue_box 40 & touch_controls 50)
## - Keeps Game.in_event = true while open so punicon/touch_controls cannot intercept taps
## - Large touch-friendly keypad buttons + top-right & bottom close buttons + Android Back support
## - Also supports keyboard 0-9, Backspace, Enter, Esc

signal done(code: String)

var _digits: String = ""
var _disp_lbl: Label
var _status_lbl: Label
var _open_guard: float = 0.12
var _emitted: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.in_event = true
	Game.release_all_movement_inputs()
	Game.state_changed.emit()
	_build_ui()
	_refresh_display()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_close_cancel()


func _emit_once(code: String) -> void:
	if _emitted:
		return
	_emitted = true
	done.emit(code)


func _close_cancel() -> void:
	AudioManager.play_se("se_cancel")
	_emit_once("")


func _build_ui() -> void:
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.05, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 310)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.11, 0.96)
	sb.border_color = Color(0.82, 0.69, 0.46, 0.92)
	sb.set_border_width_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var head_h = HBoxContainer.new()
	head_h.add_theme_constant_override("separation", 6)
	vb.add_child(head_h)

	var title = Label.new()
	title.text = "メタいふうせん ― 4桁のあいことば"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.99, 0.88, 0.62))
	head_h.add_child(title)

	var b_x = Button.new()
	b_x.text = "×"
	b_x.focus_mode = Control.FOCUS_NONE
	b_x.custom_minimum_size = Vector2(26, 22)
	b_x.add_theme_font_size_override("font_size", 12)
	b_x.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
	b_x.pressed.connect(_close_cancel)
	head_h.add_child(b_x)

	_disp_lbl = Label.new()
	_disp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disp_lbl.add_theme_font_size_override("font_size", 22)
	_disp_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	vb.add_child(_disp_lbl)

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)

	var keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "消す", "0", "決定"]
	for k in keys:
		var b = Button.new()
		b.text = k
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(78, 38)
		b.add_theme_font_size_override("font_size", 14)
		if k == "決定":
			b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		elif k == "消す":
			b.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
		var kv: String = k
		b.pressed.connect(func(): _on_key(kv))
		grid.add_child(b)

	_status_lbl = Label.new()
	_status_lbl.text = "ボタン または 数字キーで 4桁を入力"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 10)
	_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.82))
	vb.add_child(_status_lbl)

	var b_cancel = Button.new()
	b_cancel.text = "× とじる（もどる）"
	b_cancel.focus_mode = Control.FOCUS_NONE
	b_cancel.custom_minimum_size = Vector2(150, 30)
	b_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_cancel.add_theme_font_size_override("font_size", 11)
	b_cancel.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	b_cancel.pressed.connect(_close_cancel)
	vb.add_child(b_cancel)


func _refresh_display() -> void:
	var slots: Array = []
	for i in range(4):
		if i < _digits.length():
			slots.append(_digits.substr(i, 1))
		else:
			slots.append("＿")
	_disp_lbl.text = "[  %s   %s   %s   %s  ]" % [slots[0], slots[1], slots[2], slots[3]]


func _on_key(kv: String) -> void:
	if _emitted:
		return
	if kv == "消す":
		if _digits.length() > 0:
			_digits = _digits.substr(0, _digits.length() - 1)
			AudioManager.play_se("se_cancel")
			_refresh_display()
	elif kv == "決定":
		if _digits.length() < 4:
			AudioManager.play_se("se_cancel")
			_status_lbl.text = "4桁 すべて 入力してください。"
			return
		AudioManager.play_se("se_ok")
		_emit_once(_digits)
	else:
		if _digits.length() < 4:
			_digits += kv
			AudioManager.play_se("se_cursor")
			_refresh_display()


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta


func _input(event: InputEvent) -> void:
	if _open_guard > 0.0 or _emitted:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc >= KEY_0 and kc <= KEY_9:
			_on_key(str(kc - KEY_0))
			get_viewport().set_input_as_handled()
		elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
			_on_key(str(kc - KEY_KP_0))
			get_viewport().set_input_as_handled()
		elif kc == KEY_BACKSPACE:
			_on_key("消す")
			get_viewport().set_input_as_handled()
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
			_on_key("決定")
			get_viewport().set_input_as_handled()
		elif kc == KEY_ESCAPE:
			_close_cancel()
			get_viewport().set_input_as_handled()
