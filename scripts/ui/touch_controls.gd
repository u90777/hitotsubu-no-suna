extends CanvasLayer

## Punicon-style ("ぷにこん") Floating Virtual Controller + Toggleable D-Pad for Android & Touchscreens.
## Hardened against stuck / phantom movement on Android:
## - Tracks active touch IDs and unconditionally releases all movement actions on modal open, focus loss, or touch end.
## - Syncs D-Pad button states every frame from Button.button_pressed so sliding a finger off a button NEVER sticks.
## - Uses clean 14px deadzone & 0.38 axis threshold so resting/tapping a thumb never drifts into unintended directions.

const MAX_RADIUS: float = 46.0
const DEADZONE: float = 14.0
const AXIS_THRESH: float = 0.38
const DASH_RATIO: float = 0.80

var root_ctrl: Control
var punicon_canvas: Control
var idle_hint_lbl: Label

var stick_active: bool = false
var stick_touch_id: int = -1
var stick_origin: Vector2 = Vector2.ZERO
var stick_current: Vector2 = Vector2.ZERO
var stick_press_time: float = 0.0
var stick_max_drag: float = 0.0
var _using_mouse_sim: bool = false
var _active_touches: Dictionary = {}

var ripple_pos: Vector2 = Vector2.ZERO
var ripple_alpha: float = 0.0
var ripple_radius: float = 0.0

var btn_ok: Button
var btn_cancel: Button
var btn_jump: Button
var btn_gaze: Button
var btn_map: Button
var btn_pad_toggle: Button
var dpad_container: Control
var dpad_buttons: Dictionary = {} # action_name -> Button
var use_dpad: bool = false
var action_buttons: Array = []

var _ok_tap_timer: float = 0.0
var _dir_state: Dictionary = {
	"move_left": false,
	"move_right": false,
	"move_up": false,
	"move_down": false,
	"dash": false,
}


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_force_release_all()
	_update_visibility()
	Game.input_device_changed.connect(func(_d): _update_visibility())
	Game.state_changed.connect(_on_state_changed)


func _exit_tree() -> void:
	_force_release_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_force_release_all()


func _on_state_changed() -> void:
	_update_visibility()
	_update_skill_buttons()


func _should_enable_punicon() -> bool:
	var mode: String = str(Game.settings.get("touch_mode", "auto"))
	if mode == "off":
		return false
	if mode == "on":
		return true
	return Game.is_android or Game.last_input_device == "touch" or DisplayServer.is_touchscreen_available()


func _is_field_interactive() -> bool:
	if Game.in_battle or Game.in_event or Game.in_menu:
		return false
	if Game.active_field != null and Game.active_field.get("minimap_overlay") != null:
		if Game.active_field.minimap_overlay.visible:
			return false
	return true


func _update_visibility() -> void:
	var en: bool = _should_enable_punicon()
	var show_now: bool = en and _is_field_interactive()
	if not show_now:
		_force_release_all()
	visible = show_now
	_update_skill_buttons()


func _update_skill_buttons() -> void:
	if btn_jump != null:
		btn_jump.visible = Game.can_jump()
	if btn_gaze != null:
		btn_gaze.visible = Game.can_gaze()
		var is_g_on = false
		if Game.active_field != null and Game.active_field.get("_touch_gaze_on") != null:
			is_g_on = bool(Game.active_field._touch_gaze_on)
		btn_gaze.text = "まなざし:ON" if is_g_on else "まなざし"
	if dpad_container != null:
		dpad_container.visible = use_dpad
	if btn_pad_toggle != null:
		btn_pad_toggle.text = "じゆうないどう" if use_dpad else "たくさんのやじるし"
	if idle_hint_lbl != null and not stick_active:
		idle_hint_lbl.visible = not use_dpad


func _build_ui() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	# Fullscreen Punicon drawing layer
	punicon_canvas = Control.new()
	punicon_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	punicon_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	punicon_canvas.draw.connect(_draw_punicon)
	root_ctrl.add_child(punicon_canvas)

	# Subtle bottom-left idle hint
	idle_hint_lbl = Label.new()
	idle_hint_lbl.text = "じゆうないどう：がめんを なぞって うごく／タップで しらべる"
	idle_hint_lbl.position = Vector2(12, 340)
	idle_hint_lbl.add_theme_font_size_override("font_size", 9)
	idle_hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78, 0.55))
	idle_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(idle_hint_lbl)

	# 4-way Arrow Pad (▲▼◀▶) on bottom-left (toggleable with Punicon!)
	dpad_container = Control.new()
	dpad_container.position = Vector2(14, 214)
	dpad_container.size = Vector2(124, 124)
	dpad_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dpad_container)

	var b_up = _make_dpad_btn("▲", Vector2(42, 0), "move_up")
	var b_down = _make_dpad_btn("▼", Vector2(42, 82), "move_down")
	var b_left = _make_dpad_btn("◀", Vector2(0, 41), "move_left")
	var b_right = _make_dpad_btn("▶", Vector2(84, 41), "move_right")
	var b_dash = _make_dpad_btn("走", Vector2(42, 41), "dash")
	dpad_buttons = {
		"move_up": b_up,
		"move_down": b_down,
		"move_left": b_left,
		"move_right": b_right,
		"dash": b_dash,
	}

	# Mode switch button (bottom-left corner above pad)
	btn_pad_toggle = _make_orb_btn("たくさんのやじるし", Vector2(12, 184), Vector2(110, 24), "", Color(0.16, 0.18, 0.28, 0.68), Color(0.76, 0.80, 0.94, 0.80))
	btn_pad_toggle.pressed.connect(func():
		use_dpad = not use_dpad
		# じゆうないどう に もどしたら 走りは OFF（もう一度 やじるしに しても 歩きから）
		var bd: Button = dpad_buttons.get("dash")
		if bd != null:
			bd.set_pressed_no_signal(false)
		_force_release_all()
		AudioManager.play_se("se_cursor")
		_update_skill_buttons()
	)

	# Translucent rounded action orbs (bottom-right)
	btn_ok = _make_orb_btn("しらべる", Vector2(546, 280), Vector2(78, 56), "ok", Color(0.68, 0.24, 0.26, 0.72), Color(0.98, 0.84, 0.58, 0.92))
	btn_cancel = _make_orb_btn("いろいろ", Vector2(474, 294), Vector2(64, 42), "cancel", Color(0.18, 0.20, 0.30, 0.68), Color(0.76, 0.78, 0.90, 0.85))
	btn_jump = _make_orb_btn("とぶ", Vector2(554, 228), Vector2(66, 42), "jump", Color(0.22, 0.42, 0.36, 0.70), Color(0.72, 0.96, 0.86, 0.88))
	btn_gaze = _make_orb_btn("まなざし", Vector2(478, 236), Vector2(68, 42), "", Color(0.32, 0.22, 0.48, 0.72), Color(0.86, 0.76, 0.98, 0.90))
	btn_gaze.pressed.connect(func():
		if Game.active_field != null and Game.active_field.has_method("toggle_touch_gaze"):
			Game.active_field.toggle_touch_gaze()
			_update_skill_buttons()
	)
	btn_map = _make_orb_btn("すなのめ", Vector2(558, 186), Vector2(64, 34), "", Color(0.24, 0.30, 0.42, 0.70), Color(0.74, 0.90, 0.98, 0.86))
	btn_map.pressed.connect(func():
		_force_release_all()
		if Game.active_field != null and Game.active_field.get("minimap_overlay") != null:
			var mm = Game.active_field.minimap_overlay
			mm.visible = not mm.visible
			if mm.visible:
				mm.update_state(Game.map_id, Game.player_tile)
				AudioManager.play_se("se_menu_open")
			else:
				AudioManager.play_se("se_menu_close")
	)
	action_buttons = [btn_ok, btn_cancel, btn_jump, btn_gaze, btn_map, btn_pad_toggle, b_up, b_down, b_left, b_right, b_dash]


func _make_dpad_btn(lbl: String, pos: Vector2, action_name: String) -> Button:
	var b = Button.new()
	b.text = lbl
	b.position = pos
	b.size = Vector2(40, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84, 0.95))
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.14, 0.22, 0.68)
	sb.border_color = Color(0.92, 0.84, 0.64, 0.82)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	var sb_p = sb.duplicate()
	sb_p.bg_color = Color(0.45, 0.30, 0.24, 0.88)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("hover", sb)
	if action_name == "dash":
		# 走るボタンは 切りかえ式：1回 押すと 走りつづけ、もう一度 押すと 歩きに もどる。
		# 走っているあいだは 押しこんだ色のまま。メニューや会話を ひらいても OFF に しない
		b.toggle_mode = true
		b.add_theme_stylebox_override("hover_pressed", sb_p)
		b.toggled.connect(func(on: bool): _set_dir(action_name, on))
	else:
		b.button_down.connect(func(): _set_dir(action_name, true))
		b.button_up.connect(func(): _set_dir(action_name, false))
	dpad_container.add_child(b)
	return b


func _make_orb_btn(lbl: String, pos: Vector2, sz: Vector2, action_name: String, bg_col: Color, border_col: Color) -> Button:
	var b = Button.new()
	b.text = lbl
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88, 0.96))

	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(22)
	b.add_theme_stylebox_override("normal", sb)

	var sb_p = sb.duplicate()
	sb_p.bg_color = Color(bg_col.r + 0.16, bg_col.g + 0.14, bg_col.b + 0.14, 0.90)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("hover", sb)

	if action_name != "":
		b.button_down.connect(func(): Input.action_press(action_name))
		b.button_up.connect(func(): Input.action_release(action_name))
	root_ctrl.add_child(b)
	return b


func _is_point_on_button(pt: Vector2) -> bool:
	for b in action_buttons:
		if b != null and b.is_visible_in_tree():
			var r = Rect2(b.global_position - Vector2(6, 6), b.size + Vector2(12, 12))
			if r.has_point(pt):
				return true
	return false


func _process(delta: float) -> void:
	# Keep visibility synced with modal states (battle/event/menu/minimap)
	var should_show: bool = _should_enable_punicon() and _is_field_interactive()
	if visible != should_show:
		if not should_show:
			_force_release_all()
		visible = should_show
		_update_skill_buttons()

	# Anti-stuck safety: in D-Pad mode, sync every directional action directly from button_pressed!
	if visible and use_dpad:
		for act in dpad_buttons.keys():
			var db: Button = dpad_buttons[act]
			if db != null:
				_set_dir(act, db.button_pressed)
	elif visible and stick_active and not _using_mouse_sim:
		# Anti-stuck safety: if OS canceled the touch without release event, clear immediately
		if not _active_touches.has(stick_touch_id):
			_force_release_all()

	if _ok_tap_timer > 0.0:
		_ok_tap_timer -= delta
		if _ok_tap_timer <= 0.0:
			Input.action_release("ok")

	if ripple_alpha > 0.0:
		ripple_alpha = maxf(0.0, ripple_alpha - delta * 2.6)
		ripple_radius += delta * 68.0
		if punicon_canvas != null:
			punicon_canvas.queue_redraw()
	elif stick_active and punicon_canvas != null:
		punicon_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	# Track active screen touch indices globally so releases are never missed
	if event is InputEventScreenTouch:
		if event.pressed:
			_active_touches[event.index] = event.position
			if Game.last_input_device != "touch":
				Game.last_input_device = "touch"
				Game.input_device_changed.emit("touch")
				_update_visibility()
		else:
			_active_touches.erase(event.index)
			if stick_active and not _using_mouse_sim and event.index == stick_touch_id:
				_end_stick(event.position)
				return

	if not visible or use_dpad:
		return

	# Native touchscreen events (Android / iOS / Touch PC)
	if event is InputEventScreenTouch:
		if event.pressed:
			if not stick_active and not _is_point_on_button(event.position):
				_begin_stick(event.index, event.position, false)
	elif event is InputEventScreenDrag:
		_active_touches[event.index] = event.position
		if stick_active and not _using_mouse_sim and event.index == stick_touch_id:
			_drag_stick(event.position)

	# Allow PC mouse-drag simulation ONLY when touch_mode is explicitly set to "on"
	elif str(Game.settings.get("touch_mode", "auto")) == "on":
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not stick_active and not _is_point_on_button(event.position):
					_begin_stick(-2, event.position, true)
			else:
				if stick_active and _using_mouse_sim:
					_end_stick(event.position)
		elif event is InputEventMouseMotion:
			if stick_active and _using_mouse_sim:
				_drag_stick(event.position)


func _begin_stick(tid: int, pos: Vector2, is_mouse: bool) -> void:
	stick_active = true
	stick_touch_id = tid
	_using_mouse_sim = is_mouse
	stick_origin = pos
	stick_current = pos
	stick_press_time = Time.get_ticks_msec() / 1000.0
	stick_max_drag = 0.0
	if idle_hint_lbl != null:
		idle_hint_lbl.visible = false
	_apply_stick(Vector2.ZERO)
	if punicon_canvas != null:
		punicon_canvas.queue_redraw()


func _drag_stick(pos: Vector2) -> void:
	stick_current = pos
	var diff: Vector2 = pos - stick_origin
	var dist: float = diff.length()
	if dist > stick_max_drag:
		stick_max_drag = dist
	# Gently follow thumb only when stretched well past outer rim (prevents overshoot/jitter)
	if dist > MAX_RADIUS + 14.0:
		stick_origin = pos - diff.normalized() * (MAX_RADIUS + 10.0)
		diff = pos - stick_origin
	_apply_stick(diff)
	if punicon_canvas != null:
		punicon_canvas.queue_redraw()


func _end_stick(pos: Vector2) -> void:
	var held_sec: float = (Time.get_ticks_msec() / 1000.0) - stick_press_time
	var was_quick_tap: bool = (stick_max_drag < 12.0 and held_sec < 0.25)
	_force_release_all()
	if was_quick_tap and _is_field_interactive():
		# Quick tap on open field -> Punicon tap-to-interact (ok)!
		ripple_pos = pos
		ripple_alpha = 0.90
		ripple_radius = 8.0
		Input.action_press("ok")
		_ok_tap_timer = 0.06
	if punicon_canvas != null:
		punicon_canvas.queue_redraw()


func _apply_stick(diff: Vector2) -> void:
	var dist: float = diff.length()
	if dist < DEADZONE:
		_set_dir("move_left", false)
		_set_dir("move_right", false)
		_set_dir("move_up", false)
		_set_dir("move_down", false)
		_set_dir("dash", false)
		return
	var clamped: Vector2 = diff.limit_length(MAX_RADIUS)
	var norm: Vector2 = clamped / MAX_RADIUS
	_set_dir("move_left", norm.x < -AXIS_THRESH)
	_set_dir("move_right", norm.x > AXIS_THRESH)
	_set_dir("move_up", norm.y < -AXIS_THRESH)
	_set_dir("move_down", norm.y > AXIS_THRESH)
	_set_dir("dash", norm.length() >= DASH_RATIO)


func _force_release_all() -> void:
	stick_active = false
	stick_touch_id = -1
	_using_mouse_sim = false
	_active_touches.clear()
	_ok_tap_timer = 0.0
	for a in ["move_left", "move_right", "move_up", "move_down", "dash"]:
		_dir_state[a] = false
		Input.action_release(a)
	for act in ["jump", "gaze", "ok"]:
		Input.action_release(act)
	if idle_hint_lbl != null:
		idle_hint_lbl.visible = not use_dpad
	if punicon_canvas != null:
		punicon_canvas.queue_redraw()


func _set_dir(action_name: String, pressed: bool) -> void:
	if bool(_dir_state.get(action_name, false)) == pressed:
		return
	_dir_state[action_name] = pressed
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)


func _draw_punicon() -> void:
	# Tap ripple effect
	if ripple_alpha > 0.0:
		punicon_canvas.draw_arc(ripple_pos, ripple_radius, 0.0, TAU, 32, Color(0.98, 0.86, 0.56, ripple_alpha), 2.0, true)

	if not stick_active:
		return

	var diff: Vector2 = stick_current - stick_origin
	var clamped: Vector2 = diff.limit_length(MAX_RADIUS)
	var knob_pos: Vector2 = stick_origin + clamped
	var ratio: float = clampf(clamped.length() / MAX_RADIUS, 0.0, 1.0)
	var is_dash: bool = ratio >= DASH_RATIO

	# Soft outer Punicon base circle
	var base_fill = Color(0.10, 0.08, 0.14, 0.32)
	var ring_col = Color(0.98, 0.58, 0.36, 0.85) if is_dash else Color(0.96, 0.86, 0.62, 0.65)
	punicon_canvas.draw_circle(stick_origin, MAX_RADIUS, base_fill)
	punicon_canvas.draw_arc(stick_origin, MAX_RADIUS, 0.0, TAU, 40, ring_col, 2.2, true)
	punicon_canvas.draw_arc(stick_origin, MAX_RADIUS * 0.45, 0.0, TAU, 28, Color(0.95, 0.90, 0.78, 0.22), 1.0, true)

	# Elastic tether line from center to thumb orb
	if clamped.length() >= DEADZONE:
		punicon_canvas.draw_line(stick_origin, knob_pos, Color(ring_col.r, ring_col.g, ring_col.b, 0.55), 3.0, true)
		var ang: float = clamped.angle()
		punicon_canvas.draw_arc(stick_origin, MAX_RADIUS + 2.0, ang - 0.55, ang + 0.55, 16, Color(1.0, 0.92, 0.68, 0.92), 3.2, true)

	# Glowing Punicon thumb orb
	var orb_col = Color(0.98, 0.52, 0.34, 0.88) if is_dash else Color(0.98, 0.86, 0.58, 0.84)
	punicon_canvas.draw_circle(knob_pos, 17.0, Color(orb_col.r, orb_col.g, orb_col.b, 0.28))
	punicon_canvas.draw_circle(knob_pos, 12.0, orb_col)
	punicon_canvas.draw_arc(knob_pos, 12.0, 0.0, TAU, 24, Color(1.0, 0.98, 0.90, 0.92), 1.5, true)
