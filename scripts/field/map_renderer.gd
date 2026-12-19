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


func setup(mid: String) -> void:
	map_id = mid
	var md = Data.get_map_data(mid)
	map_w = int(md.get("w", 20))
	map_h = int(md.get("h", 12))
	rows = md.get("rows", [])
	var prefix = _tileset_prefix(mid)
	var path = "res://art/tiles/tile_%s.png" % prefix
	if Data.has_tex(path):
		tileset_tex = Data.load_tex(path)
	queue_redraw()


func _tileset_prefix(mid: String) -> String:
	if mid.begins_with("m00") or mid.begins_with("m50"): return "m00"
	if mid.begins_with("m10") or mid.begins_with("m12"): return "m10"
	if mid.begins_with("m11") or mid.begins_with("m13"): return "m11"
	if mid.begins_with("m20") or mid.begins_with("m22"): return "m20"
	if mid.begins_with("m21"): return "m21"
	if mid.begins_with("m30"): return "m30"
	if mid.begins_with("m31") or mid.begins_with("m33"): return "m31"
	if mid.begins_with("m32"): return "m32"
	if mid.begins_with("m40") or mid.begins_with("m41") or mid.begins_with("m42") or mid.begins_with("m43"): return "m40"
	if mid.begins_with("m60"): return "m60"
	if mid.begins_with("m70"): return "m70"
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
	elif map_id == "m70_kouhaku":
		draw_rect(Rect2(-64, -64, map_w * TILE + 128, map_h * TILE + 128), Color(0.14, 0.04, 0.07))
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
			if ch == "+" and doubt_active:
				# Vanished translucent bridge!
				draw_rect(dst, Color(0.45, 0.65, 0.85, 0.14), false, 1.0)
				continue
			if ch == "?":
				if not gaze_active:
					continue
				mod = Color(1.0, 0.92, 0.6, 0.85)
			if ch == "w" and tide_is_low:
				# Dry exposed beach sand when tide is low
				src = Rect2(4 * TILE, 0, TILE, TILE)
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
		"=": return 3
		"%": return 4
		":": return 5
		"g": return 6
		"w": return 7
		"+": return 8
		"?": return 9
		_: return 0 # Ground under objects
