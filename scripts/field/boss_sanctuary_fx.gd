extends Node2D

## BossSanctuaryFX: Draws bespoke, animated, theme-tailored luxurious decorations
## around every boss's arena on the field (all 14 bosses).

const TILE: float = 16.0

var _time: float = 0.0
var _sanctuaries: Array = [] # Array of { "theme": String, "pos": Vector2 }


func setup(map_id: String) -> void:
	_sanctuaries.clear()
	_time = 0.0
	match map_id:
		"m11_web":
			_add("kantokukan", 20, 3)
		"m21_hell":
			_add("koutei", 20, 37)
		"m21_hell_cockpit":
			_add("kinnokezume", 10, 7)
		"m32_throne":
			_add("utagau", 12, 10)
		"m40_shore":
			_add("shusendo", 48, 27)
			_add("yaldabaoth", 44, 1)
		"m43_cage_rim":
			_add("yaldabaoth", 69, 24)
		"m60_sunanosoko":
			_add("tenbin", 20, 12)
			_add("archetype", 20, 4)
		"m12_windfarm":
			_add("windfarm", 64, 37)
		"m13_greenhouse":
			_add("greenhouse", 38, 32)
		"m22_belltower":
			_add("belltower", 40, 40)
		"m33_observatory":
			_add("observatory", 9, 29)
		"m41_lighthouse":
			_add("lighthouse", 59, 26)
		"m42_sunken_choir":
			_add("sunken_choir", 14, 31)
	visible = not _sanctuaries.is_empty()
	set_process(visible)
	queue_redraw()


func _add(theme: String, tx: int, ty: int) -> void:
	_sanctuaries.append({
		"theme": theme,
		"pos": Vector2(float(tx) * TILE + 8.0, float(ty) * TILE + 8.0),
	})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for s in _sanctuaries:
		var c: Vector2 = s["pos"]
		var theme: String = str(s["theme"])
		match theme:
			"kantokukan": _draw_kantokukan(c)
			"koutei": _draw_koutei(c)
			"kinnokezume": _draw_kinnokezume(c)
			"utagau": _draw_utagau(c)
			"shusendo": _draw_shusendo(c)
			"yaldabaoth": _draw_yaldabaoth(c)
			"tenbin": _draw_tenbin(c)
			"archetype": _draw_archetype(c)
			"windfarm": _draw_windfarm(c)
			"greenhouse": _draw_greenhouse(c)
			"belltower": _draw_belltower(c)
			"observatory": _draw_observatory(c)
			"lighthouse": _draw_lighthouse(c)
			"sunken_choir": _draw_sunken_choir(c)


func _draw_pillar(p: Vector2, col: Color, cap_col: Color, h: float = 20.0) -> void:
	draw_circle(p + Vector2(0, 3), 6.0, Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(Rect2(p.x - 4.0, p.y - h, 8.0, h + 2.0), col)
	draw_rect(Rect2(p.x - 5.5, p.y - h - 2.0, 11.0, 3.0), cap_col)
	draw_rect(Rect2(p.x - 5.5, p.y, 11.0, 3.0), cap_col)


func _draw_flame(p: Vector2, col_out: Color, col_in: Color, phase: float) -> void:
	var flk: float = sin(_time * 9.0 + phase) * 1.4
	draw_circle(p, 7.0 + flk * 0.4, Color(col_out.r, col_out.g, col_out.b, 0.22))
	draw_circle(p + Vector2(0, -1.0 + flk * 0.3), 3.6, col_out)
	draw_circle(p + Vector2(0, -1.5 + flk * 0.2), 1.8, col_in)


func _draw_spokes(c: Vector2, r_in: float, r_out: float, count: int, rot: float, col: Color, width: float = 1.2) -> void:
	for i in range(count):
		var a: float = rot + TAU * float(i) / float(count)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		draw_line(c + dir * r_in, c + dir * r_out, col, width, true)


# 1. 鞭を持つ監督官: 紅糸の織機玉座＆監察絨毯
func _draw_kantokukan(c: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.5)
	draw_rect(Rect2(c.x - 28.0, c.y - 16.0, 56.0, 74.0), Color(0.36, 0.06, 0.10, 0.72))
	draw_rect(Rect2(c.x - 26.0, c.y - 14.0, 52.0, 70.0), Color(0.86, 0.68, 0.30, 0.85), false, 1.5)
	draw_circle(c, 36.0, Color(0.55, 0.08, 0.14, 0.18 + pulse * 0.08))
	draw_arc(c, 32.0, 0.0, TAU, 36, Color(0.92, 0.24, 0.28, 0.78), 1.5, true)
	draw_arc(c, 22.0, 0.0, TAU, 28, Color(0.94, 0.78, 0.38, 0.75), 1.0, true)
	_draw_spokes(c, 10.0, 34.0, 8, _time * 0.25, Color(0.90, 0.18, 0.22, 0.55), 1.0)
	var corners = [Vector2(-36, -20), Vector2(36, -20), Vector2(-36, 26), Vector2(36, 26)]
	for i in range(corners.size()):
		var pt: Vector2 = c + corners[i]
		draw_line(pt + Vector2(0, -16), c, Color(0.88, 0.16, 0.22, 0.45), 1.0, true)
		_draw_pillar(pt, Color(0.28, 0.14, 0.16), Color(0.85, 0.66, 0.32), 18.0)
		_draw_flame(pt + Vector2(0, -21), Color(0.95, 0.35, 0.22, 0.9), Color(1.0, 0.92, 0.68), float(i) * 1.4)


# 2. 月桂冠の皇帝: 黄金の月桂樹玉座＆熾火の凱旋列柱
func _draw_koutei(c: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.2)
	draw_rect(Rect2(c.x - 32.0, c.y - 68.0, 64.0, 92.0), Color(0.42, 0.07, 0.09, 0.75))
	draw_rect(Rect2(c.x - 29.0, c.y - 65.0, 58.0, 86.0), Color(0.96, 0.80, 0.34, 0.92), false, 2.0)
	draw_circle(c, 42.0, Color(0.96, 0.74, 0.24, 0.14 + pulse * 0.08))
	draw_arc(c, 38.0, 0.0, TAU, 40, Color(0.98, 0.82, 0.34, 0.88), 2.0, true)
	draw_arc(c, 28.0, 0.0, TAU, 32, Color(0.95, 0.55, 0.20, 0.72), 1.2, true)
	# Golden laurel leaves around ring
	for i in range(12):
		var a: float = _time * 0.3 + TAU * float(i) / 12.0
		var lp: Vector2 = c + Vector2(cos(a), sin(a)) * 33.0
		draw_circle(lp, 2.6, Color(0.98, 0.86, 0.38, 0.85))
	for row in [-46.0, -20.0, 8.0]:
		for sx in [-38.0, 38.0]:
			var pt: Vector2 = c + Vector2(sx, row)
			_draw_pillar(pt, Color(0.32, 0.24, 0.20), Color(0.95, 0.78, 0.32), 20.0)
			_draw_flame(pt + Vector2(0, -23), Color(1.0, 0.48, 0.14, 0.95), Color(1.0, 0.96, 0.70), row + sx)


# 3. 金の蹴爪: 黄金の闘鶏リング＆羽根舞う競技壇
func _draw_kinnokezume(c: Vector2) -> void:
	draw_circle(c, 46.0, Color(0.28, 0.16, 0.08, 0.45))
	draw_arc(c, 44.0, 0.0, TAU, 44, Color(0.98, 0.82, 0.32, 0.92), 2.5, true)
	draw_arc(c, 36.0, 0.0, TAU, 36, Color(0.88, 0.24, 0.20, 0.78), 1.5, true)
	_draw_spokes(c, 16.0, 44.0, 8, -_time * 0.4, Color(0.96, 0.80, 0.34, 0.45), 1.2)
	for i in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var pt: Vector2 = c + Vector2(cos(a), sin(a)) * 46.0
		_draw_pillar(pt, Color(0.45, 0.32, 0.14), Color(1.0, 0.86, 0.38), 18.0)
		_draw_flame(pt + Vector2(0, -21), Color(1.0, 0.72, 0.22, 0.9), Color(1.0, 0.98, 0.82), float(i) * 1.7)
	# Floating golden feathers
	for i in range(6):
		var fa: float = _time * 0.9 + float(i) * 1.05
		var fp: Vector2 = c + Vector2(cos(fa) * 30.0, sin(fa * 1.3) * 20.0)
		draw_circle(fp, 1.8, Color(1.0, 0.88, 0.42, 0.75))


# 4. 疑う者: 鏡面の水晶玉座＆疑問と瞳の幾何学紋
func _draw_utagau(c: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.0)
	draw_circle(c, 44.0, Color(0.18, 0.14, 0.34, 0.32 + pulse * 0.10))
	draw_arc(c, 42.0, 0.0, TAU, 44, Color(0.76, 0.82, 0.98, 0.82), 1.8, true)
	draw_arc(c, 28.0, 0.0, TAU, 32, Color(0.62, 0.46, 0.92, 0.75), 1.2, true)
	# Orbiting mirror shards
	for i in range(6):
		var a: float = _time * 0.45 + TAU * float(i) / 6.0
		var mp: Vector2 = c + Vector2(cos(a) * 36.0, sin(a) * 28.0)
		var pts: PackedVector2Array = PackedVector2Array([
			mp + Vector2(0, -6), mp + Vector2(4, 0), mp + Vector2(0, 6), mp + Vector2(-4, 0)
		])
		draw_colored_polygon(pts, Color(0.84, 0.90, 1.0, 0.72))
	# All-seeing eye arc behind throne
	draw_arc(c + Vector2(0, -4), 18.0, PI * 0.15, PI * 0.85, 20, Color(0.88, 0.92, 1.0, 0.65), 1.4, true)
	draw_arc(c + Vector2(0, 4), 18.0, PI * 1.15, PI * 1.85, 20, Color(0.88, 0.92, 1.0, 0.65), 1.4, true)
	for sx in [-34.0, 34.0]:
		for sy in [-24.0, 22.0]:
			_draw_pillar(c + Vector2(sx, sy), Color(0.32, 0.34, 0.48), Color(0.82, 0.86, 0.98), 20.0)


# 5. 守銭奴のふくろ: びろびろ紙幣と金貨の山・強欲の宝物庫
func _draw_shusendo(c: Vector2) -> void:
	draw_circle(c, 40.0, Color(0.45, 0.34, 0.08, 0.25))
	draw_arc(c, 36.0, 0.0, TAU, 36, Color(0.96, 0.80, 0.26, 0.82), 1.8, true)
	# Piles of gold coins & birobiro bills
	for i in range(18):
		var a: float = float(i) * 2.39996
		var r: float = 14.0 + float(i % 5) * 5.2
		var p: Vector2 = c + Vector2(cos(a) * r, sin(a) * r * 0.78)
		if i % 3 == 0:
			draw_rect(Rect2(p.x - 4.0, p.y - 2.0, 8.0, 4.0), Color(0.94, 0.62, 0.68, 0.88))
			draw_rect(Rect2(p.x - 4.0, p.y - 2.0, 8.0, 4.0), Color(0.98, 0.88, 0.56, 0.9), false, 0.8)
		else:
			draw_circle(p, 3.0, Color(0.98, 0.82, 0.26, 0.92))
			draw_circle(p + Vector2(-0.8, -0.8), 1.1, Color(1.0, 0.98, 0.78, 0.9))
	# Glinting sparkles
	for i in range(6):
		var sp_a: float = _time * 1.4 + float(i) * 1.1
		var gl: float = maxf(0.0, sin(_time * 4.5 + float(i) * 1.7))
		if gl > 0.2:
			var gp: Vector2 = c + Vector2(cos(sp_a) * 28.0, sin(sp_a * 0.8) * 22.0)
			draw_line(gp + Vector2(-3, 0), gp + Vector2(3, 0), Color(1.0, 0.96, 0.70, gl), 1.2)
			draw_line(gp + Vector2(0, -3), gp + Vector2(0, 3), Color(1.0, 0.96, 0.70, gl), 1.2)


# 6. ヤルダバオト: 偽神の黄金鳥籠祭壇＆万華鏡光輪
func _draw_yaldabaoth(c: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.8)
	draw_circle(c, 52.0, Color(0.75, 0.14, 0.18, 0.16 + pulse * 0.10))
	draw_circle(c, 34.0, Color(0.98, 0.80, 0.34, 0.16 + pulse * 0.08))
	draw_arc(c, 48.0, 0.0, TAU, 48, Color(0.98, 0.82, 0.36, 0.92), 2.2, true)
	draw_arc(c, 36.0, 0.0, TAU, 40, Color(0.94, 0.24, 0.28, 0.85), 1.6, true)
	draw_arc(c, 22.0, 0.0, TAU, 28, Color(1.0, 0.94, 0.74, 0.82), 1.2, true)
	_draw_spokes(c, 22.0, 48.0, 12, _time * 0.35, Color(0.98, 0.84, 0.42, 0.65), 1.3)
	_draw_spokes(c, 12.0, 36.0, 12, -_time * 0.5, Color(0.94, 0.26, 0.28, 0.52), 1.0)
	# Ornate cage-bar pillars
	for sx in [-40.0, 40.0]:
		for sy in [-28.0, 28.0]:
			var pt: Vector2 = c + Vector2(sx, sy)
			_draw_pillar(pt, Color(0.24, 0.18, 0.16), Color(0.98, 0.82, 0.38), 24.0)
			_draw_flame(pt + Vector2(0, -27), Color(0.98, 0.28, 0.24, 0.95), Color(1.0, 0.96, 0.78), sx + sy)
	# Swirling golden sand motes
	for i in range(10):
		var a: float = _time * 0.8 + TAU * float(i) / 10.0
		var r: float = 28.0 + sin(_time * 1.7 + float(i)) * 12.0
		draw_circle(c + Vector2(cos(a) * r, sin(a) * r * 0.8), 1.7, Color(1.0, 0.90, 0.52, 0.85))


# 7. 記憶を量る天秤: 白金の量り祭壇＆均衡の双皿紋
func _draw_tenbin(c: Vector2) -> void:
	draw_circle(c, 42.0, Color(0.68, 0.78, 0.96, 0.16))
	draw_arc(c, 40.0, 0.0, TAU, 40, Color(0.88, 0.92, 0.98, 0.86), 1.8, true)
	draw_arc(c, 26.0, 0.0, TAU, 32, Color(0.94, 0.82, 0.46, 0.75), 1.2, true)
	# Swaying twin scale pans
	var sway: float = sin(_time * 1.8) * 5.0
	var lp: Vector2 = c + Vector2(-32.0, sway)
	var rp: Vector2 = c + Vector2(32.0, -sway)
	draw_line(lp, rp, Color(0.92, 0.86, 0.62, 0.85), 1.6, true)
	draw_circle(lp, 9.0, Color(0.96, 0.90, 0.68, 0.28))
	draw_arc(lp, 9.0, 0.0, TAU, 20, Color(0.98, 0.92, 0.64, 0.9), 1.4, true)
	draw_circle(rp, 9.0, Color(0.42, 0.52, 0.86, 0.28))
	draw_arc(rp, 9.0, 0.0, TAU, 20, Color(0.76, 0.84, 1.0, 0.9), 1.4, true)
	for sx in [-36.0, 36.0]:
		_draw_pillar(c + Vector2(sx, -24.0), Color(0.58, 0.62, 0.72), Color(0.95, 0.86, 0.52), 20.0)


# 8. 名もなき製作者の影: 最初の設計室・青写真と白紙の原初祭壇
func _draw_archetype(c: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 1.6)
	draw_rect(Rect2(c.x - 46.0, c.y - 34.0, 92.0, 74.0), Color(0.10, 0.16, 0.30, 0.55))
	draw_rect(Rect2(c.x - 44.0, c.y - 32.0, 88.0, 70.0), Color(0.86, 0.92, 1.0, 0.65), false, 1.4)
	# Blueprint geometry lines
	draw_arc(c, 38.0, 0.0, TAU, 44, Color(0.92, 0.96, 1.0, 0.82), 1.5, true)
	draw_arc(c, 24.0, 0.0, TAU, 32, Color(0.98, 0.88, 0.56, 0.75 + pulse * 0.2), 1.2, true)
	_draw_spokes(c, 8.0, 42.0, 8, _time * 0.22, Color(0.82, 0.90, 1.0, 0.52), 1.0)
	# Floating blank manuscript pages
	for i in range(6):
		var a: float = _time * 0.55 + TAU * float(i) / 6.0
		var pp: Vector2 = c + Vector2(cos(a) * 34.0, sin(a) * 24.0)
		draw_rect(Rect2(pp.x - 3.5, pp.y - 4.5, 7.0, 9.0), Color(0.98, 0.96, 0.90, 0.80))
		draw_rect(Rect2(pp.x - 3.5, pp.y - 4.5, 7.0, 9.0), Color(0.75, 0.68, 0.52, 0.75), false, 0.8)


# 9. 風を紡ぐ巨車輪: 真鍮の大風車陣＆回転歯車
func _draw_windfarm(c: Vector2) -> void:
	draw_circle(c, 42.0, Color(0.48, 0.38, 0.16, 0.22))
	draw_arc(c, 40.0, 0.0, TAU, 40, Color(0.88, 0.74, 0.38, 0.88), 2.2, true)
	draw_arc(c, 22.0, 0.0, TAU, 28, Color(0.82, 0.66, 0.30, 0.82), 1.6, true)
	_draw_spokes(c, 8.0, 40.0, 8, _time * 0.9, Color(0.92, 0.78, 0.42, 0.75), 2.0)
	# Swirling wind arcs
	for i in range(4):
		var a: float = _time * 1.5 + float(i) * PI * 0.5
		draw_arc(c, 46.0, a, a + 0.85, 14, Color(0.94, 0.96, 0.86, 0.62), 1.4, true)
	for sx in [-38.0, 38.0]:
		for sy in [-24.0, 24.0]:
			_draw_pillar(c + Vector2(sx, sy), Color(0.46, 0.36, 0.22), Color(0.92, 0.78, 0.38), 18.0)


# 10. 枯れぬ温室の女王: ステンドグラスの薔薇園＆硝子露の王冠陣
func _draw_greenhouse(c: Vector2) -> void:
	draw_circle(c, 42.0, Color(0.18, 0.44, 0.32, 0.26))
	draw_arc(c, 40.0, 0.0, TAU, 40, Color(0.68, 0.94, 0.78, 0.85), 1.8, true)
	# Stained-glass crimson petals
	for i in range(8):
		var a: float = _time * 0.2 + TAU * float(i) / 8.0
		var pp: Vector2 = c + Vector2(cos(a), sin(a)) * 28.0
		draw_circle(pp, 7.0, Color(0.86, 0.22, 0.34, 0.42))
		draw_arc(pp, 7.0, 0.0, TAU, 16, Color(0.98, 0.84, 0.62, 0.72), 1.0, true)
	for i in range(8):
		var da: float = -_time * 0.7 + TAU * float(i) / 8.0
		var dp: Vector2 = c + Vector2(cos(da) * 34.0, sin(da) * 26.0)
		draw_circle(dp, 2.0, Color(0.82, 0.98, 1.0, 0.85))
	for sx in [-36.0, 36.0]:
		for sy in [-22.0, 22.0]:
			_draw_pillar(c + Vector2(sx, sy), Color(0.76, 0.90, 0.88, 0.85), Color(0.96, 0.82, 0.56), 20.0)


# 11. 舌なき大鐘の守人: 青銅大鐘の共鳴陣＆無音の音波リング
func _draw_belltower(c: Vector2) -> void:
	draw_circle(c, 40.0, Color(0.16, 0.28, 0.26, 0.32))
	draw_arc(c, 38.0, 0.0, TAU, 40, Color(0.54, 0.78, 0.68, 0.82), 2.0, true)
	# Expanding silent resonance ripples
	for i in range(3):
		var phase: float = fmod(_time * 0.55 + float(i) * 0.333, 1.0)
		var r: float = 10.0 + phase * 44.0
		var al: float = (1.0 - phase) * 0.75
		draw_arc(c, r, 0.0, TAU, 36, Color(0.68, 0.92, 0.84, al), 1.6, true)
	for sx in [-36.0, 36.0]:
		for sy in [-24.0, 24.0]:
			_draw_pillar(c + Vector2(sx, sy), Color(0.28, 0.38, 0.34), Color(0.76, 0.68, 0.42), 22.0)


# 12. 逆天の星読み師: 黄金の天球儀・十二宮星図の天文祭壇
func _draw_observatory(c: Vector2) -> void:
	draw_circle(c, 44.0, Color(0.08, 0.12, 0.32, 0.52))
	draw_arc(c, 42.0, 0.0, TAU, 48, Color(0.96, 0.82, 0.40, 0.92), 2.0, true)
	draw_arc(c, 32.0, 0.0, TAU, 36, Color(0.78, 0.86, 1.0, 0.72), 1.2, true)
	_draw_spokes(c, 32.0, 42.0, 12, _time * 0.25, Color(0.96, 0.82, 0.40, 0.75), 1.2)
	# Twinkling 13 stars
	for i in range(13):
		var a: float = -_time * 0.35 + TAU * float(i) / 13.0
		var r: float = 16.0 + float(i % 3) * 8.0
		var tw: float = 0.55 + 0.45 * sin(_time * 3.5 + float(i) * 1.2)
		draw_circle(c + Vector2(cos(a) * r, sin(a) * r), 1.8 * tw, Color(1.0, 0.96, 0.72, tw))


# 13. 果ての黒灯守: 漆黒の灯台回転灯＆塩結晶の羅針盤陣
func _draw_lighthouse(c: Vector2) -> void:
	draw_circle(c, 44.0, Color(0.08, 0.14, 0.22, 0.42))
	draw_arc(c, 42.0, 0.0, TAU, 44, Color(0.84, 0.92, 0.98, 0.85), 1.8, true)
	_draw_spokes(c, 10.0, 42.0, 8, 0.0, Color(0.78, 0.88, 0.96, 0.58), 1.4)
	# Sweeping lighthouse searchlight beams
	var ba: float = _time * 0.85
	for off in [0.0, PI]:
		var a1: float = ba + off - 0.18
		var a2: float = ba + off + 0.18
		var tri: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(a1), sin(a1)) * 58.0,
			c + Vector2(cos(a2), sin(a2)) * 58.0,
		])
		draw_colored_polygon(tri, Color(0.86, 0.94, 1.0, 0.22))
	# White salt crystal pillars
	for sx in [-36.0, 36.0]:
		for sy in [-24.0, 24.0]:
			_draw_pillar(c + Vector2(sx, sy), Color(0.88, 0.92, 0.96, 0.9), Color(1.0, 1.0, 1.0), 18.0)


# 14. 沈んだ聖歌隊の長: 水没パイプオルガン＆五線譜の聖歌円陣
func _draw_sunken_choir(c: Vector2) -> void:
	draw_circle(c, 44.0, Color(0.10, 0.24, 0.42, 0.36))
	# 5 concentric musical staff lines
	for i in range(5):
		draw_arc(c, 22.0 + float(i) * 4.5, 0.0, TAU, 40, Color(0.82, 0.92, 1.0, 0.55), 0.9, true)
	# Coral organ pipes around back arc
	for i in range(6):
		var a: float = PI + (float(i) + 0.5) * (PI / 6.0)
		var pp: Vector2 = c + Vector2(cos(a) * 40.0, sin(a) * 28.0)
		var ph: float = 16.0 + sin(float(i) * 1.1) * 8.0
		_draw_pillar(pp, Color(0.88, 0.72, 0.70), Color(0.98, 0.92, 0.86), ph)
	# Rising luminous bubbles
	for i in range(8):
		var ph2: float = fmod(_time * 0.45 + float(i) * 0.13, 1.0)
		var bx: float = c.x + sin(float(i) * 2.1) * 32.0
		var by: float = c.y + 18.0 - ph2 * 48.0
		draw_arc(Vector2(bx, by), 2.5, 0.0, TAU, 12, Color(0.76, 0.96, 1.0, (1.0 - ph2) * 0.85), 1.0, true)
