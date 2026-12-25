extends RefCounted

## 第2章のよりみち「原罪の落ちる川」（m24_genzai）。地獄の底（m21）の 西の 裂けめから 入る。
## りんごの木＝概念「罪の起源」、原罪の滝＝アイテム「原罪の基」（崩れた教会の 恋人たちの像に かけると 概念「歴史」）、
## 任意ボス「みゃくうつもの」（なにも しゃべらない）。EventManager と FieldController から呼ばれる。

const MAP_ID := "m24_genzai"
const FLAG_BOSS := "sub_opt_genzai_done"

var field
var dlg
var em
var _overlay: Node2D = null
var _t: float = 0.0
var _fall_tiles: Array = []   # 滝（g）の マス
var _pool_edge: Array = []    # 滝の 真下の 滝つぼの マス（しぶき）


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_genzai(mid: String) -> bool:
	return mid == MAP_ID


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "B" and nm == "みゃくうつもの":
		var v: bool = not bool(Game.get_flag(FLAG_BOSS))
		return [v, v]
	return []


static func texture_for(ch: String, nm: String) -> String:
	if ch == "@" and nm == "りんごの木":
		return "res://art/npcs/obj_apple_tree.png"
	if ch == "@" and nm.begins_with("原罪の滝"):
		return "res://art/npcs/obj_genzai_splash.png"
	if ch == "B" and nm == "みゃくうつもの":
		return "res://art/enemies/ene_b_myakuutsu.png"
	return ""


# --- 地図を 読みこんだとき：滝の うごきを 描く 層を つくる -------------------
func on_map_built() -> void:
	clear()
	_fall_tiles.clear()
	_pool_edge.clear()
	var r = field.map_renderer
	for y in range(int(r.map_h)):
		for x in range(int(r.map_w)):
			if r.get_char_at(x, y) == "g":
				_fall_tiles.append(Vector2i(x, y))
				if r.get_char_at(x, y + 1) == "~":
					_pool_edge.append(Vector2i(x, y + 1))
	_overlay = Node2D.new()
	_overlay.z_index = 1
	_overlay.draw.connect(_draw_overlay)
	field.map_renderer.add_child(_overlay)


func clear() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func process(delta: float) -> void:
	_t += delta
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	# 落ちる 赤い 水の すじ（上から 下へ ながれる）
	for t in _fall_tiles:
		var px: float = float(t.x * 16)
		var py: float = float(t.y * 16)
		for k in 3:
			var lx: float = px + 2.0 + float((t.x * 5 + k * 6) % 13)
			var off: float = fmod(_t * 46.0 + float(k * 11 + t.x * 7), 16.0)
			var col := Color(1.0, 0.55, 0.55, 0.55) if k != 1 else Color(1.0, 0.92, 0.9, 0.35)
			_overlay.draw_line(Vector2(lx, py + off - 6.0), Vector2(lx, py + off), col, 1.0)
	# 滝つぼの しぶき
	for t in _pool_edge:
		var cx: float = float(t.x * 16 + 8)
		var cy: float = float(t.y * 16 + 4)
		var ph: float = _t * 5.0 + float(t.x)
		var rr: float = 3.0 + sin(ph) * 1.5
		_overlay.draw_circle(Vector2(cx + sin(ph * 0.7) * 3.0, cy), rr, Color(1.0, 0.75, 0.72, 0.35))


# --- しらべる ---------------------------------------------------------------
func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))
	if ch == "@" and nm == "りんごの木":
		await _apple_tree()
		return true
	if ch == "@" and nm.begins_with("原罪の滝"):
		await _falls()
		return true
	if ch == "B" and nm == "みゃくうつもの":
		await _myakuutsu()
		return true
	return false


func _apple_tree() -> void:
	if Game.get_flag("eq_tsumi_kigen"):
		await dlg.show_message("", "りんごの木。枝の さきに、かじられた あとの ある 実が ひとつだけ さがっている。もう さわっても なにも おきない。")
		return
	await dlg.play_lines([
		{"type": "stage", "text": "黄色い 地面に、りんごの木が 一本 立っている。滝の しぶきを あびて、実は どれも 赤い"},
		{"type": "stage", "text": "くちばしの さきが 実に ふれた。……あたたかい"},
	])
	Game.grant_equip("eq_tsumi_kigen")
	AudioManager.play_se("se_heal")
	await dlg.show_message("", "概念「罪の起源」を てにいれた。")


func _falls() -> void:
	if Game.get_flag("genzai_fall_done"):
		await dlg.show_message("原罪の滝", "赤い 水が 上から 落ちつづけている。滝の なかには 入れない。")
		return
	await dlg.play_lines([
		{"type": "stage", "text": "赤い 水が、崖の 上から ずっと 落ちつづけている。どこから 来るのかは 見えない。滝の なかには 入れない"},
		{"type": "stage", "text": "滝つぼの ふちで、しぶきを ひとすくい うけとめた。すくった 水は、びんの なかでも まだ 落ちつづけている"},
	])
	Game.set_flag("genzai_fall_done", true)
	Game.add_item("i_genzai_moto", 1)
	AudioManager.play_se("se_pot_open")
	await dlg.show_message("", "「原罪の基」を てにいれた。（いまは つかえない）")


func _murmur_speaker() -> String:
	if Game.has_party_member("kami"):
		return "神"
	if Game.has_party_member("koorogi"):
		return "なめくじ"
	if Game.has_party_member("rou"):
		return "プロレ"
	return ""


func _myakuutsu() -> void:
	if Game.get_flag(FLAG_BOSS):
		return
	Game.start_subevent(FLAG_BOSS)
	var lines: Array = [
		{"type": "stage", "text": "ドーナツの かたちに まるまった 赤い 肉が、ぶよぶよと 脈うっている。肉の あいだから、赤子の 顔が いくつも のぞいている"},
		{"type": "stage", "text": "どろっとした白く臭い液をかけられた"},
	]
	var sp := _murmur_speaker()
	if sp != "":
		lines.append({"type": "dialogue", "speaker": sp, "text": "われわれとあれはおなじなのかもしれない"})
	else:
		lines.append({"type": "narration", "text": "われわれとあれはおなじなのかもしれない"})
	await dlg.play_lines(lines)
	var res: Dictionary = await field.start_battle(["b_myakuutsu"], true, "")
	if res.get("result") == "victory":
		Game.set_flag(FLAG_BOSS, true)
		Game.birobiro += 400
		Game.unspent_sand_grains += 1
		Game.check_achievements()
		field.refresh_object_visibility()
		await dlg.play_lines([
			{"type": "stage", "text": "みゃくうつものは ゆっくりと しぼみ、黄色い 地面に しみこんでいった。最後まで、なにも 言わなかった"},
		])
		await dlg.show_message("", "（たのみごと「みゃくうつもの」クリア！ びろびろ400まい・すなつぶ1粒を 手に入れた！）")
		if SaveManager:
			SaveManager.save_autosave()


# --- 崩れた教会の 恋人たちの像に「原罪の基」を かける -------------------------
# event_manager._s21_statue の はじめに 呼ばれる。かけたら true。
func offer_to_statue() -> bool:
	if Game.get_flag("eq_rekishi") or Game.get_item_count("i_genzai_moto") <= 0:
		return false
	var a: int = await dlg.ask_choice("恋人たちの像", "（冠を かぶった 二人が だきあう 石像。もっている「原罪の基」が、びんの なかで 落ちつづけている）", ["▶ 原罪の基を かける", "▶ やめる"])
	if a != 0:
		return true
	Game.remove_item("i_genzai_moto", 1)
	await dlg.play_lines([
		{"type": "stage", "text": "びんを かたむけると、赤い 水が 像の 冠から 足もとへ ながれおちた。石の ふたりは うごかない"},
		{"type": "stage", "text": "水が 乾くと、像の 台座に、こまかい 年号の ような きざみが いちめんに あらわれていた"},
	])
	Game.grant_equip("eq_rekishi")
	AudioManager.play_se("se_heal")
	await dlg.show_message("", "概念「歴史」を てにいれた。")
	return true
