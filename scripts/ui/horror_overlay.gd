extends CanvasLayer

## ホラーモード（名前「ミヤ」）の 画面効果。
## 四すみの 暗がり・赤い にじみ・ときどき 暗転・ささやき。
## whispers = false なら 暗がりと 赤だけ（戦闘用）。

var whispers: bool = true
var vignette: TextureRect
var tint: ColorRect
var black: ColorRect
var whisper_lbl: Label
var t: float = 0.0
var next_flicker: float = 6.0
var flicker_left: float = 0.0
var next_whisper: float = 25.0
var whisper_t: float = -1.0

const WHISPERS := [
	"……《なまえ》。",
	"うしろ。",
	"いま、だれか いた。",
	"さっきの つぼ、もとに もどしておいたよ。",
	"その 道は、まえにも とおったよね。",
	"かごの そとにも、かごが ある。",
	"あなたが ねむると、わたしが うごく。",
	"ねえ、ずっと いっしょに いて。",
	"みっつめの 目は、あなたの うしろに ある。",
	"せーぶ しても、わたしは きえないよ。",
	"かずを かぞえて。ひとり おおい。",
	"パチパチなるのは なんの音。",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	vignette = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.05), Color(0.03, 0, 0, 0.3), Color(0.02, 0, 0, 0.75), Color(0, 0, 0, 0.97)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.98)
	gt.width = 256
	gt.height = 144
	vignette.texture = gt
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_full(vignette)
	tint = ColorRect.new()
	tint.color = Color(0.45, 0.0, 0.02, 0.16)
	_full(tint)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	_full(black)
	whisper_lbl = Label.new()
	whisper_lbl.add_theme_color_override("font_color", Color(0.85, 0.12, 0.12))
	whisper_lbl.add_theme_font_size_override("font_size", 14)
	whisper_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whisper_lbl.modulate.a = 0.0
	add_child(whisper_lbl)
	next_whisper = randf_range(15.0, 35.0)
	if not whispers:
		# 戦闘中は 文字が 読めるよう うすめに
		vignette.modulate.a = 0.5


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)


func _process(delta: float) -> void:
	t += delta
	# 赤い にじみが ゆっくり 脈うつ
	tint.color.a = (0.22 if whispers else 0.12) + 0.07 * sin(t * 1.3) + 0.03 * sin(t * 7.1)
	# ときどき 電気が きれるように 暗くなる
	if flicker_left > 0.0:
		flicker_left -= delta
		black.color.a = 0.75 if fmod(flicker_left, 0.12) < 0.06 else 0.2
		if flicker_left <= 0.0:
			black.color.a = 0.0
	else:
		next_flicker -= delta
		if next_flicker <= 0.0:
			flicker_left = randf_range(0.15, 0.45)
			next_flicker = randf_range(8.0, 22.0)
	if not whispers:
		return
	if whisper_t >= 0.0:
		whisper_t += delta
		var a: float = 0.0
		if whisper_t < 0.8:
			a = whisper_t / 0.8
		elif whisper_t < 3.2:
			a = 1.0
		elif whisper_t < 4.2:
			a = 1.0 - (whisper_t - 3.2)
		else:
			whisper_t = -1.0
		whisper_lbl.modulate.a = a * 0.85
		whisper_lbl.position.x += sin(t * 23.0) * 0.3
		return
	if Game.in_battle or Game.in_event or Game.in_menu:
		return
	next_whisper -= delta
	if next_whisper <= 0.0:
		next_whisper = randf_range(30.0, 75.0)
		whisper_lbl.text = Game.format_text(WHISPERS[randi() % WHISPERS.size()])
		whisper_lbl.position = Vector2(randf_range(40.0, 380.0), randf_range(30.0, 260.0))
		whisper_t = 0.0
		AudioManager.play_se_varied("se_cancel", 0.0, 0.55)
