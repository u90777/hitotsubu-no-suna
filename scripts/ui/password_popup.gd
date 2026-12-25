extends CanvasLayer

## 4-digit Password Input Modal for m00_hakoniwa's Balloon ("メタいふうせん").
## Android-proof input design:
## - Consumes ALL InputEventScreenTouch and InputEventMouseButton inside _input()
##   so underlying tap-to-confirm / punicon / dialogue handlers NEVER overlap or double-fire.
## - Direct button rect hit-testing with 260ms touch-vs-emulated-mouse deduplication.
## - Buttons use mouse_filter = IGNORE so Button.pressed never double-fires alongside _input().

signal done(code: String)

var _digits: String = ""
var _disp_lbl: Label
var _status_lbl: Label
var _open_guard: float = 0.25
var _emitted: bool = false
var _last_touch_ms: int = 0
var _last_tap_ms: int = -1000
var _last_tap_pos: Vector2 = Vector2(-999, -999)
var _hit_buttons: Array = [] # [{btn: Button, key: String}]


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


func _reg_btn(b: Button, key_val: String) -> void:
	# Disable native Button mouse click so _input() handles BOTH touch & mouse once cleanly
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	_hit_buttons.append({"btn": b, "key": key_val})


func _build_ui() -> void:
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.05, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 300)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var head_h = HBoxContainer.new()
	head_h.add_theme_constant_override("separation", 6)
	head_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	b_x.custom_minimum_size = Vector2(40, 30)
	b_x.add_theme_font_size_override("font_size", 12)
	b_x.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
	_reg_btn(b_x, "CLOSE")
	head_h.add_child(b_x)

	_disp_lbl = Label.new()
	_disp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disp_lbl.add_theme_font_size_override("font_size", 22)
	_disp_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	vb.add_child(_disp_lbl)

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(grid)

	var keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "消す", "0", "決定"]
	for k in keys:
		var b = Button.new()
		b.text = k
		b.custom_minimum_size = Vector2(92, 46)
		b.add_theme_font_size_override("font_size", 16)
		if k == "決定":
			b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		elif k == "消す":
			b.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
		_reg_btn(b, k)
		grid.add_child(b)

	_status_lbl = Label.new()
	_status_lbl.text = "数字を 4つ えらんで「決定」（右上の × で とじる）"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 10)
	_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.82))
	vb.add_child(_status_lbl)



func _refresh_display() -> void:
	var slots: Array = []
	for i in range(4):
		if i < _digits.length():
			slots.append(_digits.substr(i, 1))
		else:
			slots.append("＿")
	_disp_lbl.text = "[  %s   %s   %s   %s  ]" % [slots[0], slots[1], slots[2], slots[3]]


func _flash_btn(b: Button) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.modulate = Color(1.45, 1.35, 0.95, 1.0)
	var tw = create_tween()
	tw.tween_property(b, "modulate", Color.WHITE, 0.14)


func _on_key(kv: String) -> void:
	if _emitted:
		return
	if kv == "CLOSE":
		_close_cancel()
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


func _handle_pointer_tap(pos: Vector2) -> void:
	if _open_guard > 0.0 or _emitted:
		return
	# スマホでは 1回の タップが「タッチ」と「まねた マウス」の 2つで とどく。同じ 場所の 2つめは すてる
	var now: int = Time.get_ticks_msec()
	if now - _last_tap_ms < 180 and pos.distance_to(_last_tap_pos) < 24.0:
		return
	_last_tap_ms = now
	_last_tap_pos = pos
	for entry in _hit_buttons:
		var b: Button = entry["btn"]
		if b != null and is_instance_valid(b) and b.is_visible_in_tree():
			var rect = b.get_global_rect().grow(3.0)
			if rect.has_point(pos):
				_flash_btn(b)
				_on_key(str(entry["key"]))
				return


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta


func _input(event: InputEvent) -> void:
	if _emitted:
		return
	# Strictly consume ALL touch and mouse events so nothing underneath can ever react
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			_handle_pointer_tap(event.position)
		return
	if event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# タッチから まねて つくられた マウスは すてる（タッチの ほうで うけとる）
			if event.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if (Time.get_ticks_msec() - _last_touch_ms) > 400:
				_handle_pointer_tap(event.position)
		return
	if _open_guard > 0.0:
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
