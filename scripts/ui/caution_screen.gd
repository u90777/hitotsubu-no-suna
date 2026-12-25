extends Control

## 「うまれる」を 押したあとの 注意書き。
## 紺の 背景に、警告の 三角・二重の わく・見出しの 帯。
## しばらく 見せてから 名前の 入力へ。1秒 たてば キーや タップで すすめる。

const BG := Color(0.035, 0.059, 0.125)
const WHITE := Color(1, 1, 1)
const AMBER := Color(0.96, 0.78, 0.26)
const DIM := Color(1, 1, 1, 0.55)

const HEAD := "ご ち ゅ う い"
const LEAD := "このげーむには、つぎの ものが ふくまれています。"
const ITEMS := ["しりめつれつな てんかい", "わかりそうで わからない すとーりー"]
const FOOT := "あらかじめ ごりょうしょう ください。"
const HINT := "なにか おして すすむ"

const FADE_IN := 0.6
const HOLD := 5.5
const MIN_SHOW := 1.0
const FADE_OUT := 0.6

var t: float = 0.0
var leaving: bool = false
var root: Control
var hint_lbl: Label
var fade: ColorRect
var font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = get_theme_default_font()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.modulate.a = 0.0
	root.draw.connect(_draw_frame)
	add_child(root)
	_label(HEAD, Vector2(0, 112), 22, WHITE)
	_label(LEAD, Vector2(0, 160), 13, WHITE)
	for i in ITEMS.size():
		_label("◆  " + ITEMS[i], Vector2(0, 190 + i * 26), 16, WHITE)
	_label(FOOT, Vector2(0, 252), 12, DIM)
	hint_lbl = _label(HINT, Vector2(0, 318), 10, DIM)
	hint_lbl.modulate.a = 0.0
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)


func _label(txt: String, pos: Vector2, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos
	l.size = Vector2(640, fs + 8)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	root.add_child(l)
	return l


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), BG)


func _draw_frame() -> void:
	# 二重の わく
	var r := Rect2(118, 34, 404, 252)
	root.draw_rect(r, Color(1, 1, 1, 0.85), false, 1.5)
	root.draw_rect(r.grow(-5), Color(1, 1, 1, 0.35), false, 1.0)
	# 四すみの かざり
	for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		root.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), AMBER)
	# 警告の 三角（見出しの 上）
	var cx := 320.0
	var top := Vector2(cx, 52)
	var tri := PackedVector2Array([top, Vector2(cx + 26, 98), Vector2(cx - 26, 98)])
	root.draw_colored_polygon(tri, AMBER)
	var inner := PackedVector2Array([Vector2(cx, 62), Vector2(cx + 19, 94), Vector2(cx - 19, 94)])
	root.draw_colored_polygon(inner, BG)
	root.draw_rect(Rect2(cx - 2, 70, 4, 13), AMBER)
	root.draw_rect(Rect2(cx - 2, 86, 4, 4), AMBER)
	# 見出しの 両わきの 線
	root.draw_line(Vector2(150, 125), Vector2(250, 125), Color(1, 1, 1, 0.6), 1.0)
	root.draw_line(Vector2(390, 125), Vector2(490, 125), Color(1, 1, 1, 0.6), 1.0)
	# 本文の 区切り
	root.draw_line(Vector2(170, 150), Vector2(470, 150), Color(1, 1, 1, 0.25), 1.0)
	# 下の 黄色と 紺の しま（注意の 帯）
	var y := 270.0
	var x := 124.0
	while x < 516.0:
		var p := PackedVector2Array([Vector2(x, y + 10), Vector2(x + 8, y), Vector2(minf(x + 16, 516), y), Vector2(minf(x + 8, 516), y + 10)])
		root.draw_colored_polygon(p, Color(AMBER, 0.8))
		x += 16.0


func _process(delta: float) -> void:
	t += delta
	if t < FADE_IN:
		root.modulate.a = t / FADE_IN
	elif t < FADE_IN + HOLD:
		root.modulate.a = 1.0
		if t > MIN_SHOW:
			# 「なにか おして」は ゆっくり 明滅
			hint_lbl.modulate.a = 0.45 + 0.4 * sin((t - MIN_SHOW) * 3.0)
	elif t < FADE_IN + HOLD + FADE_OUT:
		fade.color.a = (t - FADE_IN - HOLD) / FADE_OUT
	else:
		_go()


func _input(event: InputEvent) -> void:
	if leaving:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		if t >= MIN_SHOW and t < FADE_IN + HOLD:
			t = FADE_IN + HOLD


func _go() -> void:
	if leaving:
		return
	leaving = true
	set_process(false)
	get_tree().call_deferred("change_scene_to_file", "res://scenes/title/name_input.tscn")
