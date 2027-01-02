extends Node2D
class_name MapRenderer

## Renders a map directly from Data.maps[map_id] using the chapter's 16x16 tileset atlas.
## Dynamically reflects live gimmick states:
## - m10 tools pile 'T' (disappears after ch1_rou_joined)
## - m31 doubt bridges '+' (vanish when any party member has 'doubt')
## - m31 gaze hidden path '?' (visible when holding gaze)
## - m40 tide waves 'w' (dry sand during low tide, crimson waves during high tide)
## - m50 visible birdcage around hero & red crack

const TILE = 16

var map_id: String = ""
var map_w: int = 20
var map_h: int = 12
var rows: Array = []
var tileset_tex: Texture2D

var tide_is_low: bool = true
var gaze_active: bool = false
var doubt_active: bool = false
var flicker_phase: float = 0.0
var is_night_tint: bool = false


const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const BabelEvents = preload("res://scripts/events/babel_events.gd")


func setup(mid: String) -> void:
	map_id = mid
	var md: Dictionary = Data.get_map_data(mid)
	if mid == "m90_babel":
		md = BabelEvents.sync_to_data()
	map_w = int(md.get("w", 20))
	map_h = int(md.get("h", 12))
	rows = md.get("rows", [])
	var prefix: String = _tileset_prefix(mid)
	var path: String = "res://art/tiles/tile_%s.png" % prefix
	tileset_tex = TexLoader.load_tex(path)
	if tileset_tex == null:
		tileset_tex = TexLoader.load_tex("res://art/tiles/tile_m21.png")
	if tileset_tex == null:
		tileset_tex = TexLoader.load_tex("res://art/tiles/tile_m10.png")
	queue_redraw()


func _tileset_prefix(mid: String) -> String:
	if mid.begins_with("m00") or mid.begins_with("m50"): return "m00"
	if mid == "m15_sanctuary": return "m30"
	if mid.begins_with("m10") or mid.begins_with("m12") or mid.begins_with("m14"): return "m10"
	if mid.begins_with("m11") or mid.begins_with("m13"): return "m11"
	if mid.begins_with("m90"): return "m90" if TexLoader.has_tex("res://art/tiles/tile_m90.png") else "m21"
	if mid.begins_with("m26"): return "m70"
	if mid.begins_with("m25"): return "m25" if TexLoader.has_tex("res://art/tiles/tile_m25.png") else "m21"
	if mid.begins_with("m35"): return "m35" if TexLoader.has_tex("res://art/tiles/tile_m35.png") else "m31"
	if mid.begins_with("m34"): return "m34" if TexLoader.has_tex("res://art/tiles/tile_m34.png") else "m31"
	if mid.begins_with("m24"): return "m24" if TexLoader.has_tex("res://art/tiles/tile_m24.png") else "m21"
	if mid.begins_with("m23"): return "m23" if TexLoader.has_tex("res://art/tiles/tile_m23.png") else "m20"
	if mid.begins_with("m20") or mid.begins_with("m22"): return "m20"
	if mid.begins_with("m21"): return "m21"
	if mid.begins_with("m30"): return "m30"
	if mid.begins_with("m31") or mid.begins_with("m33"): return "m31"
	if mid.begins_with("m32"): return "m32"
	if mid.begins_with("m40") or mid.begins_with("m41") or mid.begins_with("m42") or mid.begins_with("m43"): return "m40"
	if mid.begins_with("m62"): return "m70"
	if mid.begins_with("m61"): return "m61"
	if mid.begins_with("m60"): return "m60"
	if mid.begins_with("m70"): return "m70"
	# 幕間うぶすな：専用タイル（tile_m80〜m82）ができるまでは 近い章の タイルを 使う
	if mid.begins_with("m80"): return "m80" if TexLoader.has_tex("res://art/tiles/tile_m80.png") else "m30"
	if mid.begins_with("m81"): return "m81" if TexLoader.has_tex("res://art/tiles/tile_m81.png") else "m21"
	if mid.begins_with("m82"): return "m82" if TexLoader.has_tex("res://art/tiles/tile_m82.png") else "m32"
	return "m10"


func get_char_at(tx: int, ty: int) -> String:
	if ty < 0 or ty >= rows.size():
		return " "
	var row: String = str(rows[ty])
	if tx < 0 or tx >= row.length():
		return " "
	return row.substr(tx, 1)


func _draw() -> void:
	if tileset_tex == null or rows.is_empty():
		return
	# Background void
	var bg_col = Color(0.05, 0.04, 0.07)
	if map_id == "m00_hakoniwa" or map_id == "m50_hakoniwa_end":
		bg_col = Color(0.11, 0.08, 0.06)
		draw_rect(Rect2(-320, -180, map_w * TILE + 640, map_h * TILE + 360), bg_col)
	elif map_id == "m31_corridor":
		# Day side vs Night side backdrop
		draw_rect(Rect2(0, 0, 35 * TILE, map_h * TILE), Color(0.24, 0.21, 0.16))
		draw_rect(Rect2(35 * TILE, 0, (map_w - 35) * TILE, map_h * TILE), Color(0.05, 0.05, 0.12))
	elif map_id == "m60_sunanosoko":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.04, 0.04, 0.11))
	elif map_id == "m62_roulettenburg":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.14, 0.03, 0.05))
	elif map_id == "m26_kitachousen":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.11, 0.03, 0.045))
	elif map_id == "m90_babel":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.20, 0.14, 0.10))
	elif map_id == "m25_kasou":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.09, 0.08, 0.08))
	elif map_id == "m35_kara":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.93, 0.89, 0.80))
	elif map_id == "m34_neither":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.42, 0.38, 0.41))
	elif map_id == "m24_genzai":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.16, 0.03, 0.03))
	elif map_id == "m23_thames":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.03, 0.03, 0.04))
	elif map_id == "m61_cheese":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.20, 0.05, 0.26))
	elif map_id == "m70_kouhaku":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.14, 0.04, 0.07))
	elif map_id == "m80_ubusuna":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.05, 0.05, 0.12) if Game.is_night else Color(0.93, 0.90, 0.84))
	elif map_id == "m81_tokoyoru":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.05, 0.05, 0.12))
	elif map_id == "m15_sanctuary":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.045, 0.04, 0.105))
	elif map_id == "m82_kujibiki":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.11, 0.08, 0.06))
	else:
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), bg_col)

	for y in range(rows.size()):
		var row: String = str(rows[y])
		for x in range(row.length()):
			var ch = row.substr(x, 1)
			if ch == " ":
				continue
			var tile_idx = _tile_index_for_char(ch)
			if tile_idx < 0:
				continue
			var dst = Rect2(x * TILE, y * TILE, TILE, TILE)
			var src = Rect2(tile_idx * TILE, 0, TILE, TILE)
			var mod = Color.WHITE
			if map_id == "m31_corridor" and x >= 35:
				mod = Color(0.68, 0.70, 0.92)
			if ch == "+" and doubt_active and map_id == "m31_corridor":
				# Vanished translucent bridge!
				draw_rect(dst, Color(0.45, 0.65, 0.85, 0.14), false, 1.0)
				continue
			if ch == "?":
				if not gaze_active:
					continue
				mod = Color(1.0, 0.92, 0.6, 0.85)
			if ch == "w" and tide_is_low and map_id == "m40_shore":
				# Dry exposed beach sand when tide is low
				src = Rect2(4 * TILE, 0, TILE, TILE)
			if ch == "A" or ch == "N":
				# うぶすな：A＝朝だけ開く格子戸、N＝夜だけ目をあける柵
				var open_now: bool = (not Game.is_night) if ch == "A" else Game.is_night
				if open_now:
					draw_texture_rect_region(tileset_tex, dst, src, mod)
					var lc = Color(1.0, 0.98, 0.9, 0.55) if ch == "A" else Color(0.95, 0.85, 0.45, 0.6)
					draw_line(dst.position + Vector2(1, 1), dst.position + Vector2(1, 15), lc, 1.0)
					draw_line(dst.position + Vector2(15, 1), dst.position + Vector2(15, 15), lc, 1.0)
				else:
					draw_texture_rect_region(tileset_tex, dst, Rect2(1 * TILE, 0, TILE, TILE), Color(0.75, 0.72, 0.8))
					var cc = Color(0.35, 0.3, 0.28, 0.9) if ch == "A" else Color(0.55, 0.5, 0.65, 0.9)
					for sy in [3, 7, 11]:
						draw_line(dst.position + Vector2(2, sy), dst.position + Vector2(14, sy), cc, 1.0)
					if ch == "N":
						# 目をつぶった 顔
						draw_line(dst.position + Vector2(5, 13), dst.position + Vector2(7, 13), cc, 1.0)
						draw_line(dst.position + Vector2(9, 13), dst.position + Vector2(11, 13), cc, 1.0)
				continue
			draw_texture_rect_region(tileset_tex, dst, src, mod)

	# m00 diorama subtle frame + invisible wall hint; m50 visible cage + sky crack
	if map_id == "m00_hakoniwa" or map_id == "m50_hakoniwa_end":
		draw_rect(Rect2(0, 0, map_w * TILE, map_h * TILE), Color(0.85, 0.82, 0.74, 0.35), false, 2.0)
		if map_id == "m50_hakoniwa_end":
			# Visible birdcage bars around interior (x:3..16, y:2..9)
			var cx0 = 3 * TILE
			var cy0 = 2 * TILE
			var cw = 14 * TILE
			var ch_px = 8 * TILE
			draw_rect(Rect2(cx0, cy0, cw, ch_px), Color(0.86, 0.82, 0.76, 0.9), false, 2.0)
			for bx in range(cx0 + 12, cx0 + cw, 12):
				draw_line(Vector2(bx, cy0), Vector2(bx, cy0 + ch_px), Color(0.86, 0.82, 0.76, 0.55), 1.0)
			# Red crack across top
			draw_polyline(PackedVector2Array([
				Vector2(24, 6), Vector2(96, 18), Vector2(148, 12), Vector2(212, 24), Vector2(296, 8)
			]), Color(0.88, 0.16, 0.18, 0.95), 2.0)
			# Door slightly open if 12 babes collected
			if Game.get_babe_count() >= 12:
				draw_rect(Rect2(9 * TILE, 4 * TILE, 16, 16), Color(0.98, 0.92, 0.7, 0.35))

	# m31 straight line at (35, 19)
	if map_id == "m31_corridor":
		draw_line(Vector2(35 * TILE, 0), Vector2(35 * TILE, map_h * TILE), Color(0.95, 0.95, 0.98, 0.7), 1.0)


func _tile_index_for_char(ch: String) -> int:
	match ch:
		"#": return 1
		"~": return 2
		"r": return 2
		"=": return 3
		"%": return 4
		":": return 5
		"g": return 6
		"w": return 7
		"+": return 8
		"?": return 9
		_: return 0 # Ground under objects
