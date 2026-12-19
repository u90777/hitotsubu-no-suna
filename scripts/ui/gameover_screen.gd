extends Control

## Game Over ("わすれる") screen: loads last save or returns to title.

var cursor: int = 0
var buttons: Array[Button] = []


func _ready() -> void:
	AudioManager.play_bgm("bgm_gameover", false)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.04)
	add_child(bg)

	var vbox = VBoxContainer.new()
	vbox.position = Vector2(120, 110)
	vbox.size = Vector2(400, 160)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var msg = Label.new()
	msg.text = "すべてを わすれた。……でも、きおくは のこっている。"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 14)
	vbox.add_child(msg)

	var labels = ["きおくから はじめる", "タイトルへ"]
	for i in range(labels.size()):
		var b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(220, 28)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var ci = i
		b.pressed.connect(func():
			cursor = ci
			_confirm()
		)
		vbox.add_child(b)
		buttons.append(b)
	_refresh()


func _refresh() -> void:
	var labels = ["きおくから はじめる", "タイトルへ"]
	for i in range(buttons.size()):
		buttons[i].text = ("▶ " if i == cursor else "　 ") + labels[i]
		buttons[i].modulate = Color(1.22, 1.1, 0.78) if i == cursor else Color.WHITE


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
		cursor = 1 - cursor
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("ok"):
		_confirm()


func _confirm() -> void:
	AudioManager.play_se("se_ok")
	if cursor == 0:
		if SaveManager.load_last_save():
			Game.change_to_field(Game.map_id, Game.player_tile)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
	else:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
