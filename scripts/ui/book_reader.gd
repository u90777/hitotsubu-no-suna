extends CanvasLayer
class_name BookReader

## Reads any of the 22 books from books.json with page turning (Z/Enter) & closing (X/Esc).
## Special rules:
## - book_2 (テスラニキせっき): unlocks pages 1..5 progressively with story flags
## - book_17 (さかさのかみ): rotates screen 180 degrees upside-down while reading!
## - book_20 (ヤルダバオト): completely blank white pages!

signal closed

var book_data: Dictionary = {}
var pages: Array = []
var page_idx: int = 0

var pivot: Control
var panel: PanelContainer
var title_lbl: Label
var author_lbl: Label
var body_lbl: Label
var page_lbl: Label
var body_scroll: ScrollContainer
var more_lbl: Label
var _blink_t: float = 0.0
var _touch_start: Vector2 = Vector2.ZERO
var _touch_down: bool = false


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.82)
	add_child(dim)

	pivot = Control.new()
	pivot.position = Vector2(0, 0)
	pivot.size = Vector2(640, 360)
	pivot.pivot_offset = Vector2(320, 180)
	add_child(pivot)

	panel = PanelContainer.new()
	panel.position = Vector2(96, 36)
	panel.size = Vector2(448, 288)
	pivot.add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	title_lbl = Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	vbox.add_child(title_lbl)

	author_lbl = Label.new()
	author_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	author_lbl.add_theme_font_size_override("font_size", 10)
	author_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.70))
	vbox.add_child(author_lbl)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	# 長い ページ（四体 など）は ページの 中を ↑↓ で スクロールする
	body_scroll = ScrollContainer.new()
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.custom_minimum_size = Vector2(420, 120)
	vbox.add_child(body_scroll)

	body_lbl = Label.new()
	body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 12)
	body_scroll.add_child(body_lbl)

	more_lbl = Label.new()
	more_lbl.text = "▼"
	more_lbl.add_theme_font_size_override("font_size", 12)
	more_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	more_lbl.position = Vector2(96 + 448 - 26, 36 + 288 - 70)
	more_lbl.visible = false
	pivot.add_child(more_lbl)

	page_lbl = Label.new()
	page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page_lbl.add_theme_font_size_override("font_size", 10)
	page_lbl.add_theme_color_override("font_color", Color(0.85, 0.8, 0.68))
	vbox.add_child(page_lbl)

	var btn_bar = HBoxContainer.new()
	btn_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(btn_bar)

	var b_prev = Button.new()
	b_prev.text = "◀ まえへ"
	b_prev.focus_mode = Control.FOCUS_NONE
	b_prev.custom_minimum_size = Vector2(78, 24)
	b_prev.add_theme_font_size_override("font_size", 10)
	b_prev.pressed.connect(func():
		if page_idx > 0:
			AudioManager.play_se("se_tab")
			page_idx -= 1
			_render_page()
	)
	btn_bar.add_child(b_prev)

	var b_next = Button.new()
	b_next.text = "▶ つぎへ"
	b_next.focus_mode = Control.FOCUS_NONE
	b_next.custom_minimum_size = Vector2(78, 24)
	b_next.add_theme_font_size_override("font_size", 10)
	b_next.pressed.connect(func():
		if page_idx + 1 < pages.size():
			AudioManager.play_se("se_tab")
			page_idx += 1
			_render_page()
		else:
			AudioManager.play_se("se_menu_close")
			closed.emit()
	)
	btn_bar.add_child(b_next)

	var sp_b = Control.new()
	sp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_bar.add_child(sp_b)

	var b_close = Button.new()
	b_close.text = "× とじる"
	b_close.focus_mode = Control.FOCUS_NONE
	b_close.custom_minimum_size = Vector2(78, 24)
	b_close.add_theme_font_size_override("font_size", 10)
	b_close.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	b_close.pressed.connect(func():
		AudioManager.play_se("se_menu_close")
		closed.emit()
	)
	btn_bar.add_child(b_close)


func open_book(book_id: String) -> void:
	book_data = Data.books.get(book_id, {})
	if book_data.is_empty():
		closed.emit()
		return

	Game.set_flag(str(book_data.get("flag", book_id + "_read")), true)
	var raw_pages: Array = book_data.get("pages", [])
	pages.clear()

	# Progressive page unlock for book_02 (テスラニキせっき)
	if book_id == "book_02":
		var max_p = 1
		if Game.get_flag("prologue_done"): max_p = 2
		if Game.get_flag("ch1_boss_done"): max_p = 3
		if Game.get_flag("ch2_boss_done"): max_p = 4
		if Game.get_flag("final_cage_seen"): max_p = 5
		for i in range(mini(max_p, raw_pages.size())):
			pages.append(raw_pages[i])
		Game.set_flag("tesura_seen_pages", max_p)
	else:
		pages = raw_pages.duplicate()

	if pages.is_empty():
		pages = [""]

	# Special book_17 (さかさのかみ): upside down while reading!
	if book_id == "book_17":
		pivot.rotation_degrees = 180.0
	else:
		pivot.rotation_degrees = 0.0

	# Special book_20 (ヤルダバオト): pure white blank pages
	if book_id == "book_20":
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.97, 0.96, 0.94, 1.0)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.75, 0.72, 0.68)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		panel.add_theme_stylebox_override("panel", style)
		title_lbl.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3))
		author_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
		body_lbl.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2))
		page_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))

	page_idx = 0
	_open_guard = 0.14
	_render_page()


var _open_guard: float = 0.14


func _render_page() -> void:
	title_lbl.text = "『%s』" % str(book_data.get("title", ""))
	author_lbl.text = "かいた もの：%s" % str(book_data.get("author", "―"))
	var p: Variant = pages[page_idx]
	if p is Dictionary:
		body_lbl.text = Game.format_text(str(p.get("text", "")))
	else:
		body_lbl.text = Game.format_text(str(p))
	if body_scroll != null:
		body_scroll.scroll_vertical = 0
	page_lbl.text = "%d / %d ページ  （Z/Enter：つぎへ　←：まえへ　↑↓：スクロール　X/Esc：とじる）" % [page_idx + 1, pages.size()]


func _scroll_max() -> int:
	if body_scroll == null:
		return 0
	var bar: VScrollBar = body_scroll.get_v_scroll_bar()
	return maxi(0, int(bar.max_value - bar.page))


func _process(delta: float) -> void:
	# ページの いちばん下まで 来ていないときは ▼ を 点滅
	_blink_t += delta
	if more_lbl != null and body_scroll != null:
		var not_end: bool = body_scroll.scroll_vertical < _scroll_max() - 2
		more_lbl.visible = not_end and fmod(_blink_t, 0.9) < 0.6
	if _open_guard > 0.0:
		_open_guard -= delta
		return
	if body_scroll != null:
		if Input.is_action_pressed("move_down"):
			body_scroll.scroll_vertical = mini(_scroll_max(), body_scroll.scroll_vertical + int(ceil(220.0 * delta)))
		elif Input.is_action_pressed("move_up"):
			body_scroll.scroll_vertical = maxi(0, body_scroll.scroll_vertical - int(ceil(220.0 * delta)))
	if Input.is_action_just_pressed("ok") or Input.is_action_just_pressed("move_right"):
		if page_idx + 1 < pages.size():
			AudioManager.play_se("se_tab")
			page_idx += 1
			_render_page()
		else:
			AudioManager.play_se("se_menu_close")
			closed.emit()
	elif Input.is_action_just_pressed("move_left"):
		if page_idx > 0:
			AudioManager.play_se("se_tab")
			page_idx -= 1
			_render_page()
	elif Input.is_action_just_pressed("cancel"):
		AudioManager.play_se("se_menu_close")
		closed.emit()


func _input(event: InputEvent) -> void:
	if _open_guard > 0.0:
		return
	# 上下に ドラッグすると スクロール。指を はなした ときに ほとんど うごいて いなければ ページを めくる
	if event is InputEventScreenTouch and event.pressed:
		_touch_down = body_scroll != null and body_scroll.get_global_rect().has_point(event.position)
		_touch_start = event.position
		return
	if event is InputEventScreenDrag and _touch_down and body_scroll != null:
		var dy: float = event.relative.y
		if absf(pivot.rotation_degrees - 180.0) < 1.0:
			dy = -dy
		body_scroll.scroll_vertical = clampi(body_scroll.scroll_vertical - int(dy), 0, _scroll_max())
		return
	if event is InputEventScreenTouch and not event.pressed:
		if not _touch_down:
			return
		_touch_down = false
		if event.position.distance_to(_touch_start) > 12.0:
			return
		if page_idx + 1 < pages.size():
			AudioManager.play_se("se_tab")
			page_idx += 1
			_render_page()
		else:
			AudioManager.play_se("se_menu_close")
			closed.emit()
