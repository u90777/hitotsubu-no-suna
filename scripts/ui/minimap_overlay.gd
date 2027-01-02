extends PanelContainer
class_name MinimapOverlay

const BabelEvents = preload("res://scripts/events/babel_events.gd")

## 「すなのめ」 (Map Overview Overlay) toggled with Tab during field exploration.
## Shows walls, walkable ground, torinosu (gold), bosses (red), exits (cyan),
## and Beni's blinking crimson position.

var map_id: String = ""
var player_tile: Vector2i = Vector2i.ZERO
var _draw_ctrl: Control
var _title_lbl: Label
var _legend_lbl: Label
var _blink: float = 0.0


func _ready() -> void:
	position = Vector2(150, 42)
	size = Vector2(340, 260)
	visible = false

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 12)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	vb.add_child(_title_lbl)

	_draw_ctrl = Control.new()
	_draw_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draw_ctrl.draw.connect(_on_canvas_draw)
	vb.add_child(_draw_ctrl)

	var foot_h = HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 6)
	vb.add_child(foot_h)

	_legend_lbl = Label.new()
	_legend_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_legend_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_lbl.add_theme_font_size_override("font_size", 9)
	_legend_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
	_legend_lbl.text = "●赤:自分 ●金:巣 ●水:出入口 ●橙:ボス ●黄:つぼ/砂 ●紫:詩句 ●緑:本 ●桃:ふしぎ"
	foot_h.add_child(_legend_lbl)

	var b_close = Button.new()
	b_close.text = "× とじる"
	b_close.focus_mode = Control.FOCUS_NONE
	b_close.custom_minimum_size = Vector2(64, 20)
	b_close.add_theme_font_size_override("font_size", 9)
	b_close.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	b_close.pressed.connect(func():
		AudioManager.play_se("se_cancel")
		visible = false
	)
	foot_h.add_child(b_close)


func _count_uncollected(mid: String) -> Dictionary:
	var md = Data.get_map_data(mid)
	var rem = {"chest": 0, "sand": 0, "poem": 0, "book": 0, "odd": 0}
	for obj in md.get("objects", []):
		var ch: String = str(obj.get("ch", ""))
		var x: int = int(obj.get("x", 0))
		var y: int = int(obj.get("y", 0))
		if ch == "c" and not Game.get_flag("chest_%s_%d_%d" % [mid, x, y]):
			rem["chest"] = int(rem["chest"]) + 1
		elif ch == "s" and not Game.get_flag("sand_%s_%d_%d" % [mid, x, y]):
			rem["sand"] = int(rem["sand"]) + 1
		elif ch == "p":
			var pm = Data.get_poem_at(mid, x, y)
			if not pm.is_empty() and not Game.get_flag(str(pm.get("id", ""))):
				rem["poem"] = int(rem["poem"]) + 1
		elif ch == "b":
			var bk = Data.get_book_at(mid, x, y)
			if not bk.is_empty() and not Game.get_flag(str(bk.get("flag", ""))):
				rem["book"] = int(rem["book"]) + 1
		elif ch == "n":
			var od = Data.get_oddity_at(mid, x, y)
			if not od.is_empty() and not Game.is_oddity_found(str(od.get("id", ""))):
				rem["odd"] = int(rem["odd"]) + 1
	return rem


func _get_world_pct() -> Dictionary:
	var total_all: int = 0
	var got_all: int = 0
	for m_key in Data.maps.keys():
		var mid: String = str(m_key)
		var md = Data.get_map_data(mid)
		var rem = _count_uncollected(mid)
		var rem_sum = int(rem["chest"]) + int(rem["sand"]) + int(rem["poem"]) + int(rem["book"]) + int(rem["odd"])
		var map_tot: int = 0
		for obj in md.get("objects", []):
			var ch: String = str(obj.get("ch", ""))
			var ox: int = int(obj.get("x", 0))
			var oy: int = int(obj.get("y", 0))
			if ch == "c" or ch == "s":
				map_tot += 1
			elif ch == "p" and not Data.get_poem_at(mid, ox, oy).is_empty():
				map_tot += 1
			elif ch == "b" and not Data.get_book_at(mid, ox, oy).is_empty():
				map_tot += 1
			elif ch == "n" and not Data.get_oddity_at(mid, ox, oy).is_empty():
				map_tot += 1
		total_all += map_tot
		got_all += maxi(0, map_tot - rem_sum)
	var pct = int(floor(float(got_all) * 100.0 / float(maxi(1, total_all))))
	return {"got": got_all, "total": total_all, "pct": pct}


func update_state(mid: String, ptile: Vector2i) -> void:
	map_id = mid
	player_tile = ptile
	var disp_nm: String = SaveManager.get_map_display_name(mid)
	if mid == "m90_babel":
		BabelEvents.sync_to_data()
		disp_nm = BabelEvents.display_name()
	elif mid == "m62_roulettenburg":
		disp_nm = "ルーレッテンブルク"
	elif mid == "m26_kitachousen":
		disp_nm = "北朝鮮（革命法学広場）"
	var obj_s: String = Game.get_short_objective()
	var rem = _count_uncollected(mid)
	var parts: Array = []
	if int(rem["chest"]) > 0: parts.append("つぼ:%d" % int(rem["chest"]))
	if int(rem["sand"]) > 0: parts.append("すな:%d" % int(rem["sand"]))
	if int(rem["poem"]) > 0: parts.append("詩句:%d" % int(rem["poem"]))
	if int(rem["book"]) > 0: parts.append("本:%d" % int(rem["book"]))
	if int(rem["odd"]) > 0: parts.append("ふしぎ:%d" % int(rem["odd"]))
	var wp = _get_world_pct()
	var wp_pct = int(wp["pct"])
	var rem_txt: String = "未回収：%s" % " / ".join(parts) if parts.size() > 0 else "★ このマップ 制覇済み！"
	_title_lbl.text = "すなのめ ―― %s（世界制覇 %d%%）\nもくてき：%s\n%s" % [disp_nm, wp_pct, obj_s, rem_txt]
	if visible and _draw_ctrl != null:
		_draw_ctrl.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_blink += delta * 5.0
	_draw_ctrl.queue_redraw()


func _on_canvas_draw() -> void:
	var md: Dictionary = Data.get_map_data(map_id)
	if map_id == "m90_babel" and (md.is_empty() or (md.get("rows", []) as Array).is_empty()):
		md = BabelEvents.sync_to_data()
	var rows: Array = md.get("rows", [])
	if rows.is_empty():
		return
	var mw: int = int(md.get("w", 20))
	var mh: int = int(md.get("h", 12))
	var area = _draw_ctrl.size
	var cell = minf(area.x / float(mw), area.y / float(mh))
	var ox = (area.x - cell * float(mw)) * 0.5
	var oy = (area.y - cell * float(mh)) * 0.5

	_draw_ctrl.draw_rect(Rect2(ox - 2, oy - 2, cell * float(mw) + 4, cell * float(mh) + 4), Color(0.03, 0.03, 0.05, 0.95))

	for y in range(rows.size()):
		var rstr: String = str(rows[y])
		for x in range(rstr.length()):
			var ch = rstr.substr(x, 1)
			if ch == " ":
				continue
			var col = Color(0.28, 0.30, 0.36, 0.9)
			if ch == "#":
				col = Color(0.10, 0.10, 0.14, 0.9)
			elif ch == "~":
				col = Color(0.10, 0.18, 0.32, 0.92)
			elif ch == "%":
				col = Color(0.46, 0.40, 0.28, 0.9)
			elif ch == "=":
				col = Color(0.62, 0.54, 0.40, 0.95)
			elif ch == ":":
				col = Color(0.58, 0.54, 0.66, 0.9)
			elif ch == "w":
				col = Color(0.58, 0.18, 0.22, 0.9)
			_draw_ctrl.draw_rect(Rect2(ox + x * cell, oy + y * cell, maxf(1.0, cell), maxf(1.0, cell)), col)

	for obj in md.get("objects", []):
		var ch: String = str(obj.get("ch", ""))
		var x: int = int(obj.get("x", 0))
		var y: int = int(obj.get("y", 0))
		var dot_c = Color(0, 0, 0, 0)
		var r_scale = 0.65
		if ch == "S":
			dot_c = Color(1.0, 0.88, 0.35)
		elif ch in ["E", "D", "^", "v", "H"]:
			dot_c = Color(0.38, 0.88, 0.96)
		elif ch == "B":
			dot_c = Color(1.0, 0.48, 0.22)
		elif ch == "y":
			dot_c = Color(0.42, 0.88, 0.48)
		elif ch == "c" and not Game.get_flag("chest_%s_%d_%d" % [map_id, x, y]):
			dot_c = Color(0.95, 0.96, 0.48)
			r_scale = 0.50
		elif ch == "s" and not Game.get_flag("sand_%s_%d_%d" % [map_id, x, y]):
			dot_c = Color(1.0, 0.78, 0.30)
			r_scale = 0.50
		elif ch == "p":
			var pm = Data.get_poem_at(map_id, x, y)
			if pm.is_empty() or not Game.get_flag(str(pm.get("id", ""))):
				dot_c = Color(0.76, 0.56, 1.0)
				r_scale = 0.50
		elif ch == "b":
			var bk = Data.get_book_at(map_id, x, y)
			if not bk.is_empty() and not Game.get_flag(str(bk.get("flag", ""))):
				dot_c = Color(0.42, 0.92, 0.58)
				r_scale = 0.52
		elif ch == "n":
			var od = Data.get_oddity_at(map_id, x, y)
			if od.is_empty() or not Game.is_oddity_found(str(od.get("id", ""))):
				dot_c = Color(0.98, 0.56, 0.76)
				r_scale = 0.50
		if dot_c.a > 0.0:
			var r = maxf(1.8, cell * r_scale)
			_draw_ctrl.draw_circle(Vector2(ox + (x + 0.5) * cell, oy + (y + 0.5) * cell), r, dot_c)

	# Blinking crimson hero dot
	var p_col = Color(1.0, 0.24, 0.28) if sin(_blink) >= 0.0 else Color(1.0, 0.95, 0.85)
	_draw_ctrl.draw_circle(Vector2(ox + (player_tile.x + 0.5) * cell, oy + (player_tile.y + 0.5) * cell), maxf(3.0, cell * 0.85), p_col)
