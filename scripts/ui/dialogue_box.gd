extends CanvasLayer
class_name DialogueBox

## Modal dialogue & narration box supporting verbatim script.md playback:
## - "say": speaker badge + optional party portrait + typewriter text
## - "narration": centered white text over darkened screen (語り：)
## - "stage": muted parenthetical description
## - "choice": keyboard/gamepad/touch selectable options with verbatim replies

signal sequence_finished

const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")

var _active: bool = false
var _waiting_input: bool = false
var _in_choice: bool = false
var _choice_index: int = 0
var _choice_options: Array = []
var _last_choice_result: int = 0
var _typing: bool = false
var _full_text: String = ""
var _shown_chars: float = 0.0

var _dim_bg: ColorRect
var _narration_label: Label
var _panel: PanelContainer
var _portrait: TextureRect
var _speaker_label: Label
var _body_label: Label
var _next_arrow: Label
var _choice_panel: PanelContainer
var _choice_vbox: VBoxContainer
var _choice_scroll: ScrollContainer
const CHOICE_MAX_H: float = 236.0  # 360 −12（上の よゆう）−112（会話の 窓）
const CHOICE_MAX_W: float = 360.0
const CHOICE_MIN_W: float = 216.0
var _choice_buttons: Array[Button] = []

var _face_cache: Dictionary = {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.03, 0.025, 0.045, 0.78)
	_dim_bg.visible = false
	add_child(_dim_bg)

	_narration_label = Label.new()
	_narration_label.set_anchors_preset(Control.PRESET_CENTER)
	_narration_label.offset_left = -260
	_narration_label.offset_right = 260
	_narration_label.offset_top = -50
	_narration_label.offset_bottom = 50
	_narration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration_label.add_theme_font_size_override("font_size", 14)
	_narration_label.visible = false
	add_child(_narration_label)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 18
	_panel.offset_right = -18
	_panel.offset_top = -104
	_panel.offset_bottom = -12
	add_child(_panel)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_panel.add_child(hbox)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 64)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.visible = false
	hbox.add_child(_portrait)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	hbox.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
	_speaker_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_speaker_label)

	_body_label = Label.new()
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_body_label)

	_next_arrow = Label.new()
	_next_arrow.text = "▼"
	_next_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_arrow.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
	_next_arrow.visible = false
	vbox.add_child(_next_arrow)

	_choice_panel = PanelContainer.new()
	_choice_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_choice_panel.offset_left = -240
	_choice_panel.offset_right = -24
	_choice_panel.offset_top = -200
	_choice_panel.offset_bottom = -112
	# はばや たかさが たりないときは 左と 上へ のびる（画面の 下や 右に はみ出さない）
	_choice_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_choice_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choice_panel.visible = false
	add_child(_choice_panel)

	_choice_scroll = ScrollContainer.new()
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_panel.add_child(_choice_scroll)

	_choice_vbox = VBoxContainer.new()
	_choice_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_vbox.add_theme_constant_override("separation", 4)
	_choice_scroll.add_child(_choice_vbox)


var _arrow_t: float = 0.0
var _choice_sel_style: StyleBoxFlat


func _get_choice_sel_style() -> StyleBoxFlat:
	if _choice_sel_style == null:
		_choice_sel_style = StyleBoxFlat.new()
		_choice_sel_style.bg_color = Color(0.48, 0.16, 0.22, 1.0)
		_choice_sel_style.border_width_left = 2
		_choice_sel_style.border_width_top = 2
		_choice_sel_style.border_width_right = 2
		_choice_sel_style.border_width_bottom = 2
		_choice_sel_style.border_color = Color(1.0, 0.90, 0.45, 1.0)
		_choice_sel_style.content_margin_left = 6.0
		_choice_sel_style.content_margin_top = 2.0
		_choice_sel_style.content_margin_right = 6.0
		_choice_sel_style.content_margin_bottom = 2.0
	return _choice_sel_style


func _get_face_for_speaker(speaker: String) -> Texture2D:
	var cid: String = ""
	var key = ""
	if speaker == Game.hero_name or speaker == "ベニ":
		cid = "beni"
		var skin_d: String = Game.hero_skin() if Game.has_method("hero_skin") else ("rabbit" if bool(Game.flags.get("skin_rabbit", false)) else ("meerkat" if bool(Game.flags.get("horror_mode", false)) else "beni"))
		key = "face_" + skin_d
	elif speaker == "プロレ" or speaker == "顔のない男":
		cid = "rou"
		key = "face_rou"
	elif speaker == "なめくじ":
		cid = "koorogi"
		key = "face_koorogi"
	elif speaker == "神" or speaker == "迷子":
		cid = "kami"
		key = "face_kami"
	if cid != "":
		var gskin: String = GachaSystem.skin_tex_path(cid)
		if gskin != "":
			var gt: Texture2D = TexLoader.load_tex(gskin)
			if gt != null:
				return gt
	if key == "":
		return null
	var path: String = "res://art/characters/%s.png" % key
	return TexLoader.load_tex(path)


func _process(delta: float) -> void:
	if not _active:
		return
	_arrow_t += delta * 6.0
	if _typing:
		var ff = Input.is_action_pressed("cancel")
		var mult = 4.0 if ff else 1.0
		_shown_chars += delta * Game.get_text_chars_per_sec() * mult
		var n = mini(int(_shown_chars), _full_text.length())
		if _narration_label.visible:
			_narration_label.visible_characters = n
		else:
			_body_label.visible_characters = n
			if ff:
				_next_arrow.text = "▶▶"
				_next_arrow.visible = true
			else:
				_next_arrow.visible = false
		if n >= _full_text.length():
			_typing = false
			_next_arrow.text = "▼"
			_next_arrow.visible = _panel.visible
	elif _next_arrow.visible:
		_next_arrow.text = "▼" if sin(_arrow_t) >= 0.0 else "▽"
	if _waiting_input:
		if _in_choice:
			if Input.is_action_just_pressed("move_up"):
				_choice_index = (_choice_index - 1 + _choice_options.size()) % _choice_options.size()
				AudioManager.play_se("se_cursor")
				_refresh_choices()
			elif Input.is_action_just_pressed("move_down"):
				_choice_index = (_choice_index + 1) % _choice_options.size()
				AudioManager.play_se("se_cursor")
				_refresh_choices()
			elif Input.is_action_just_pressed("ok"):
				AudioManager.play_se("se_ok")
				_last_choice_result = _choice_index
				_in_choice = false
				_waiting_input = false
				_choice_panel.visible = false
		else:
			if Input.is_action_just_pressed("ok"):
				if _typing:
					_typing = false
					if _narration_label.visible:
						_narration_label.visible_characters = -1
					else:
						_body_label.visible_characters = -1
					_next_arrow.text = "▼"
					_next_arrow.visible = _panel.visible
				else:
					AudioManager.play_se("se_ok")
					_waiting_input = false


func _input(event: InputEvent) -> void:
	if not _active or not _waiting_input or _in_choice:
		return
	if event is InputEventScreenTouch and event.pressed:
		if _typing:
			_typing = false
			if _narration_label.visible:
				_narration_label.visible_characters = -1
			else:
				_body_label.visible_characters = -1
			_next_arrow.text = "▼"
			_next_arrow.visible = _panel.visible
		else:
			AudioManager.play_se("se_ok")
			_waiting_input = false


func _refresh_choices() -> void:
	var sel_s = _get_choice_sel_style()
	for i in range(_choice_buttons.size()):
		var lbl: String = str(_choice_options[i])
		var is_sel = (i == _choice_index)
		var btn = _choice_buttons[i]
		btn.text = ("▶ " if is_sel else "　 ") + lbl
		if is_sel:
			btn.add_theme_stylebox_override("normal", sel_s)
			btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
			btn.modulate = Color.WHITE
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_color_override("font_color")
			btn.modulate = Color(0.84, 0.84, 0.90)
	if _choice_index >= 0 and _choice_index < _choice_buttons.size():
		_ensure_choice_visible.call_deferred(_choice_buttons[_choice_index])


func _ensure_choice_visible(btn: Control) -> void:
	if _choice_scroll != null and is_instance_valid(btn) and btn.is_inside_tree():
		_choice_scroll.ensure_control_visible(btn)


## えらびものの 窓の 大きさを 中身に あわせ、画面（640×360）の 内側に おさめる
func _layout_choice_panel(labels: Array) -> void:
	var n: int = labels.size()
	var font: Font = ThemeDB.fallback_font
	var fsize: int = 16
	if _choice_buttons.size() > 0:
		font = _choice_buttons[0].get_theme_font("font")
		fsize = _choice_buttons[0].get_theme_font_size("font_size")
	var w: float = CHOICE_MIN_W
	for l in labels:
		if font != null:
			w = maxf(w, font.get_string_size("▶ " + str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 40.0)
	w = minf(w, CHOICE_MAX_W)
	var content_h: float = float(n) * 26.0 + float(maxi(0, n - 1)) * 4.0 + 14.0
	var h: float = minf(content_h, CHOICE_MAX_H)
	_choice_scroll.custom_minimum_size = Vector2(w - 14.0, h - 14.0)
	for b in _choice_buttons:
		(b as Button).custom_minimum_size = Vector2(w - 30.0, 26)
	_choice_panel.offset_right = -24
	_choice_panel.offset_bottom = -112
	_choice_panel.offset_left = -24 - w
	_choice_panel.offset_top = -112 - h
	_choice_panel.reset_size()


func show_message(speaker: String, text: String, portrait_path: String = "") -> void:
	await play_lines([{"type": "say", "speaker": speaker, "text": text, "portrait": portrait_path}])


func show_narration(text: String) -> void:
	await play_lines([{"type": "narration", "text": text}])


func ask_choice(prompt_speaker: String, prompt_text: String, options: Array) -> int:
	while _active and is_inside_tree():
		await get_tree().process_frame
	var prev_in_event = Game.in_event
	Game.in_event = true
	visible = true
	_active = true
	_dim_bg.visible = false
	_narration_label.visible = false
	_panel.visible = true
	_set_box_content(prompt_speaker, Game.format_text(prompt_text), false, "")
	_body_label.visible_characters = -1
	_typing = false
	_next_arrow.visible = false
	await get_tree().process_frame
	var idx = await _run_choice(options)
	_active = false
	visible = false
	Game.in_event = prev_in_event
	return idx


func _set_box_content(speaker: String, text: String, muted: bool, custom_portrait: String = "") -> void:
	_speaker_label.text = Game.format_text(speaker)
	_speaker_label.visible = speaker != ""
	var face: Texture2D = null
	if custom_portrait != "" and TexLoader.has_tex(custom_portrait):
		face = TexLoader.load_tex(custom_portrait)
		_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	else:
		face = _get_face_for_speaker(speaker)
		_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.texture = face
	_portrait.visible = face != null
	_body_label.text = text
	if muted:
		_body_label.add_theme_color_override("font_color", Color(0.74, 0.72, 0.78))
	else:
		_body_label.add_theme_color_override("font_color", Color(0.96, 0.93, 0.87))


func _run_choice(labels: Array) -> int:
	_choice_options = labels
	_choice_index = 0
	for c in _choice_vbox.get_children():
		c.queue_free()
	_choice_buttons.clear()
	for i in range(labels.size()):
		var btn = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(180, 26)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var captured = i
		btn.pressed.connect(func():
			if _in_choice:
				_choice_index = captured
				_last_choice_result = captured
				AudioManager.play_se("se_ok")
				_in_choice = false
				_waiting_input = false
				_choice_panel.visible = false
		)
		_choice_vbox.add_child(btn)
		_choice_buttons.append(btn)
	_layout_choice_panel(labels)
	_choice_scroll.scroll_vertical = 0
	_choice_panel.visible = true
	_refresh_choices()
	await get_tree().process_frame
	_in_choice = true
	_waiting_input = true
	while _waiting_input and is_inside_tree():
		await get_tree().process_frame
	return _last_choice_result


func play_lines(lines: Array) -> void:
	# ほかの 会話が まだ 出ているときは、おわるまで まつ（かさなると Game.in_event が もどらず うごけなくなる）
	while _active and is_inside_tree():
		await get_tree().process_frame
	var prev_in_event = Game.in_event
	Game.in_event = true
	visible = true
	_active = true
	for entry in lines:
		if not (entry is Dictionary):
			continue
		var t: String = str(entry.get("type", "say"))
		if t == "directive":
			var raw: String = str(entry.get("raw", ""))
			if raw.contains("みっつの目"):
				Game.record_three_eyes("dlg_" + str(Time.get_ticks_msec()), Vector2(randf_range(0.2, 0.8), randf_range(0.15, 0.35)), 1.0)
			continue
		if t == "choice":
			var opts: Array = entry.get("options", [])
			var lbls: Array = []
			for o in opts:
				lbls.append(Game.format_text(str(o.get("label", ""))))
			var chosen = await _run_choice(lbls)
			if chosen >= 0 and chosen < opts.size():
				var replies: Array = opts[chosen].get("replies", [])
				for rep in replies:
					await _display_single(rep)
			continue
		await _display_single(entry)
	_active = false
	_dim_bg.visible = false
	_narration_label.visible = false
	_panel.visible = false
	_choice_panel.visible = false
	visible = false
	Game.in_event = prev_in_event
	sequence_finished.emit()


func _display_single(entry: Dictionary) -> void:
	var t: String = str(entry.get("type", "say"))
	var txt: String = Game.format_text(str(entry.get("text", "")))
	if txt.strip_edges() == "":
		return
	if txt == "どれを選んでも" or txt.begins_with("どれを選んでも"):
		return
	if t == "narration":
		_panel.visible = false
		_dim_bg.visible = true
		_narration_label.visible = true
		_narration_label.text = txt
		_narration_label.visible_characters = 0
		_full_text = txt
		_shown_chars = 0.0
		_typing = true
		await get_tree().process_frame
		_waiting_input = true
		while _waiting_input and is_inside_tree():
			await get_tree().process_frame
		return
	var spk: String = str(entry.get("speaker", ""))
	var cport: String = str(entry.get("portrait", ""))
	var is_stage = (t == "stage")
	_dim_bg.visible = false
	_narration_label.visible = false
	_panel.visible = true
	_next_arrow.visible = false
	_set_box_content(spk, "", is_stage, cport)
	_body_label.visible_characters = 0
	await get_tree().process_frame
	# 窓に おさまらない 長い 文は、文の 切れめで ページに わけて 順に 出す
	var pages: Array = _paginate(txt, is_stage)
	for page in pages:
		var body: String = ("（" + str(page) + "）") if is_stage else str(page)
		_body_label.text = body
		_full_text = body
		_body_label.visible_characters = 0
		_shown_chars = 0.0
		_next_arrow.visible = false
		_typing = true
		await get_tree().process_frame
		_waiting_input = true
		while _waiting_input and is_inside_tree():
			await get_tree().process_frame
		if not is_inside_tree():
			return


const MAX_BODY_LINES := 4


func _measure_lines(body: String, is_stage: bool) -> int:
	var t: String = ("（" + body + "）") if is_stage else body
	var font: Font = _body_label.get_theme_font("font")
	var fs: int = _body_label.get_theme_font_size("font_size")
	var n: int = 0
	for part in t.split("\n"):
		var para := TextParagraph.new()
		para.add_string(part if part != "" else " ", font, fs)
		para.width = _body_label.size.x
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		n += maxi(1, para.get_line_count())
	return n


func _paginate(txt: String, is_stage: bool) -> Array:
	if _body_label.size.x < 40.0 or _measure_lines(txt, is_stage) <= MAX_BODY_LINES:
		return [txt]
	# 文の 切れめ（改行・句点など）で こまかく わける
	var units: Array = []
	var cur := ""
	for i in txt.length():
		var ch: String = txt[i]
		cur += ch
		if ch == "\n" or ch == "。" or ch == "！" or ch == "？" or ch == "」" or ch == "』":
			units.append(cur)
			cur = ""
	if cur != "":
		units.append(cur)
	var pages: Array = []
	var page := ""
	for u in units:
		var cand: String = page + str(u)
		if page != "" and _measure_lines(cand.strip_edges(false, true), is_stage) > MAX_BODY_LINES:
			pages.append(page.strip_edges(false, true))
			page = str(u).lstrip(" \n")
		else:
			page = cand
	if page.strip_edges() != "":
		pages.append(page.strip_edges(false, true))
	return pages if not pages.is_empty() else [txt]


func play_section(section_id: String, start_idx: int = 0, end_idx: int = -1) -> void:
	var sec = Data.get_dialogue_section(section_id)
	var all_lines: Array = sec.get("lines", [])
	if all_lines.is_empty():
		return
	var slice: Array = []
	var stop = all_lines.size() if end_idx < 0 else mini(end_idx, all_lines.size())
	for i in range(start_idx, stop):
		slice.append(all_lines[i])
	await play_lines(slice)
