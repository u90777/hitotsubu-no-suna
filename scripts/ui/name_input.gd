extends Control

## Hero Name Input Screen (default: ベニ, max 8 chars).
## Supports BOTH direct keyboard/IME input AND built-in katakana/hiragana table with arrow keys!

const MAX_LEN = 8
const KANA_ROWS = [
	"アイウエオカキクケコ",
	"サシスセソタチツテト",
	"ナニヌネノハヒフヘホ",
	"マミムメモヤユヨラリ",
	"ルレロワヲンガギグゲ",
	"ゴザジズゼゾダヂヅデ",
	"ドバビブベボパピプペ",
	"ポあいうえおかきくけ",
	"こさしすせそたちつて",
	"となにぬねのはひふへ",
]

var current_name: String = "ベニ"
var gx: int = 0
var gy: int = 0
var _transitioning: bool = false
var _input_delay: float = 0.15

var name_edit: LineEdit
var grid_container: GridContainer
var cell_buttons: Array = []


func _ready() -> void:
	_build_ui()
	_refresh_grid()


func _process(delta: float) -> void:
	if _input_delay > 0.0:
		_input_delay -= delta


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.07)
	add_child(bg)

	var panel = PanelContainer.new()
	panel.position = Vector2(70, 18)
	panel.size = Vector2(500, 324)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var prompt = Label.new()
	prompt.text = "この コマドリの なまえは？（はじめは「ベニ」、8もじまで）"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color", Color(0.96, 0.85, 0.56))
	vbox.add_child(prompt)

	var top_h = HBoxContainer.new()
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	top_h.add_theme_constant_override("separation", 10)
	vbox.add_child(top_h)

	name_edit = LineEdit.new()
	name_edit.text = current_name
	name_edit.max_length = MAX_LEN
	name_edit.custom_minimum_size = Vector2(200, 28)
	name_edit.text_changed.connect(func(nt): current_name = nt)
	name_edit.text_submitted.connect(func(_nt): _confirm_start())
	top_h.add_child(name_edit)

	var del_btn = Button.new()
	del_btn.text = "1もじけす(BS)"
	del_btn.focus_mode = Control.FOCUS_NONE
	del_btn.pressed.connect(_backspace)
	top_h.add_child(del_btn)

	var is_touch_n: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	var ok_btn = Button.new()
	ok_btn.text = "けってい" if is_touch_n else "けってい(Enter)"
	ok_btn.custom_minimum_size = Vector2(118, 32)
	ok_btn.focus_mode = Control.FOCUS_NONE
	ok_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.64))
	ok_btn.pressed.connect(_confirm_start)
	top_h.add_child(ok_btn)

	grid_container = GridContainer.new()
	grid_container.columns = 10
	grid_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid_container.add_theme_constant_override("h_separation", 4)
	grid_container.add_theme_constant_override("v_separation", 2)
	vbox.add_child(grid_container)

	for r in range(KANA_ROWS.size()):
		var row_str: String = KANA_ROWS[r]
		var row_btns: Array = []
		for c in range(row_str.length()):
			var ch = row_str.substr(c, 1)
			var b = Button.new()
			b.text = ch
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(36, 20)
			var cc = ch
			b.pressed.connect(func(): _append_char(cc))
			grid_container.add_child(b)
			row_btns.append(b)
		cell_buttons.append(row_btns)

	var hint = Label.new()
	hint.text = "もじ表をタップして なまえを 入力し、「けってい」で はじめる" if is_touch_n else "矢印キー＋Z：もじ表からえらぶ ／ 直接キー入力もOK ／ Enter：はじめる ／ Esc：もどる"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	vbox.add_child(hint)


func _refresh_grid() -> void:
	for r in range(cell_buttons.size()):
		for c in range(cell_buttons[r].size()):
			var b: Button = cell_buttons[r][c]
			if r == gy and c == gx:
				b.modulate = Color(1.3, 1.15, 0.72)
			else:
				b.modulate = Color.WHITE


func _append_char(ch: String) -> void:
	if _transitioning:
		return
	if name_edit != null:
		current_name = name_edit.text
	if current_name.length() < MAX_LEN:
		current_name += ch
		name_edit.text = current_name
		AudioManager.play_se("se_ok")


func _backspace() -> void:
	if _transitioning:
		return
	if name_edit != null:
		current_name = name_edit.text
	if current_name.length() > 0:
		current_name = current_name.substr(0, current_name.length() - 1)
		name_edit.text = current_name
		AudioManager.play_se("se_cancel")


func _confirm_start() -> void:
	if _transitioning:
		return
	_transitioning = true
	if name_edit != null:
		current_name = name_edit.text
		name_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	AudioManager.play_se("se_ok")
	var chosen: String = current_name.strip_edges()
	if chosen == "":
		chosen = "ベニ"
	Game.new_game(chosen)
	if Game.has_method("apply_name_secrets"):
		Game.apply_name_secrets(chosen)
	else:
		if chosen == "テスラニキ":
			Game.flags["skin_rabbit"] = true
		if chosen == "ミヤ" or chosen == "みや":
			Game.flags["horror_mode"] = true
	var is_hor: bool = Game.is_horror() if Game.has_method("is_horror") else bool(Game.flags.get("horror_mode", false))
	if is_hor:
		await _horror_intro()
	Game.change_to_field("m00_hakoniwa", Vector2i(9, 6), "0-1")


# ホラーモードの はじまり：画面が 暗転し、赤い 文字が にじむ
func _horror_intro() -> void:
	AudioManager.stop_bgm()
	var cl: CanvasLayer = CanvasLayer.new()
	cl.layer = 90
	add_child(cl)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var lb: Label = Label.new()
	lb.set_anchors_preset(Control.PRESET_FULL_RECT)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 20)
	lb.add_theme_color_override("font_color", Color(0.8, 0.05, 0.05))
	cl.add_child(lb)
	var lines: Array = ["……ミヤ。", "やっと きてくれた。", "ずっと、まってたよ。"]
	for ln in lines:
		lb.text = str(ln)
		lb.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(lb, "modulate:a", 1.0, 0.5)
		await get_tree().create_timer(1.4).timeout
		# 文字が ふるえて きえる
		for k in range(6):
			lb.position = Vector2(randf_range(-3, 3), randf_range(-2, 2))
			lb.modulate.a = 1.0 if k % 2 == 0 else 0.3
			await get_tree().create_timer(0.05).timeout
		lb.position = Vector2.ZERO
		lb.modulate.a = 0.0
		await get_tree().create_timer(0.35).timeout
	AudioManager.play_se_varied("se_cancel", 0.0, 0.8)
	await get_tree().create_timer(0.6).timeout


func _input(event: InputEvent) -> void:
	if _transitioning or _input_delay > 0.0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if get_viewport():
				get_viewport().set_input_as_handled()
			_confirm_start()
			return
		if event.keycode == KEY_ESCAPE:
			_transitioning = true
			if get_viewport():
				get_viewport().set_input_as_handled()
			AudioManager.play_se("se_cancel")
			get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
			return
		if event.keycode == KEY_BACKSPACE and not name_edit.has_focus():
			if get_viewport():
				get_viewport().set_input_as_handled()
			_backspace()
			return
		if not name_edit.has_focus():
			if event.keycode == KEY_UP:
				gy = (gy - 1 + KANA_ROWS.size()) % KANA_ROWS.size()
				AudioManager.play_se("se_cursor")
				_refresh_grid()
			elif event.keycode == KEY_DOWN:
				gy = (gy + 1) % KANA_ROWS.size()
				AudioManager.play_se("se_cursor")
				_refresh_grid()
			elif event.keycode == KEY_LEFT:
				gx = (gx - 1 + 10) % 10
				AudioManager.play_se("se_cursor")
				_refresh_grid()
			elif event.keycode == KEY_RIGHT:
				gx = (gx + 1) % 10
				AudioManager.play_se("se_cursor")
				_refresh_grid()
			elif event.keycode == KEY_Z:
				if get_viewport():
					get_viewport().set_input_as_handled()
				_append_char(KANA_ROWS[gy].substr(gx, 1))
