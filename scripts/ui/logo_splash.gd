extends Control

## 起動時の ロゴ。フェードインして すこし 見せてから タイトルへ。
## どのキーや タップでも とばせる。

const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const LOGO_PATH := "res://art/ui/logo_tk.png"
const BG_TOP := Color(0.055, 0.086, 0.165)     # 濃い 紺（まんなか）
const BG_EDGE := Color(0.024, 0.039, 0.086)    # ふちは さらに 濃く

var logo: TextureRect
var fade: ColorRect
var t: float = 0.0
var leaving: bool = false

const FADE_IN := 0.7
const HOLD := 1.8
const FADE_OUT := 0.7


func _ready() -> void:
	if get_tree() != null:
		get_tree().set_meta("_tk_logo_shown", true)
	# 起動直後のロゴ表示中にバックグラウンドで自動アップデート確認を開始する
	if UpdateManager != null and not UpdateManager.has_checked_once and not UpdateManager.is_updating:
		UpdateManager.check_and_update()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	logo = TextureRect.new()
	var tex: Texture2D = TexLoader.load_tex(LOGO_PATH)
	if tex == null:
		tex = Data.load_tex(LOGO_PATH) if Data.has_method("load_tex") else load(LOGO_PATH)
	logo.texture = tex
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 画面いっぱいに 広げて、上下に 余白を とり、まんなかに 縦横比を たもって おく
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.offset_left = 60
	logo.offset_right = -60
	logo.offset_top = 85
	logo.offset_bottom = -85
	logo.modulate.a = 0.0
	add_child(logo)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	queue_redraw()


func _draw() -> void:
	var r := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, r), BG_EDGE)
	# まんなかが 明るい ぼかし
	var c := r / 2.0
	for i in range(24, 0, -1):
		var k: float = float(i) / 24.0
		var col: Color = BG_TOP.lerp(BG_EDGE, k)
		draw_circle(c, r.x * 0.62 * k, col)


func _process(delta: float) -> void:
	t += delta
	if t < FADE_IN:
		logo.modulate.a = t / FADE_IN
	elif t < FADE_IN + HOLD:
		logo.modulate.a = 1.0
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
	if pressed and t < FADE_IN + HOLD:
		# とばす：すぐ 暗転へ
		t = FADE_IN + HOLD
		get_viewport().set_input_as_handled()


func _go() -> void:
	if leaving:
		return
	leaving = true
	set_process(false)
	get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
