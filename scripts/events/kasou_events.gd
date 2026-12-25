extends RefCounted

## 第2章のよりみち「火葬場」（m25_kasou）。地獄の底（m21）の 東の 壁から 入る。
## 前庭（灰の 庭）→ 待合室 → 告別ホール → 炉の 廊下 → 収骨室／煙突の間。
## 住民は 7人。みんな「パチパチなるのはなんの音。」とだけ 言う（ユーザー指定、変えない）。
## いちばん 奥に 任意ボス「かなしみ」。たおしても 音は やまない。

const MAP_ID := "m25_kasou"
const FLAG_BOSS := "sub_opt_kasou_done"
const BOSS_NAME := "かなしみ"
const LINE := "パチパチなるのはなんの音。"

# 住民の 名前 → 絵
const PEOPLE: Dictionary = {
	"煙を 見あげる 女": "npc_kasou_smoke_woman",
	"受付の 人": "npc_kasou_reception",
	"遺影を かかえた 老人": "npc_kasou_portrait_old",
	"花を もった 子ども": "npc_kasou_flower_child",
	"喪主": "npc_kasou_moshu",
	"炉の 番人": "npc_kasou_furnace_keeper",
	"骨上げ係": "npc_kasou_kotsuage",
}

var field
var dlg
var em
var _overlay: Node2D = null
var _t: float = 0.0
var _fire_tiles: Array = []


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_kasou(mid: String) -> bool:
	return mid == MAP_ID


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "B" and nm == BOSS_NAME:
		var v: bool = not bool(Game.get_flag(FLAG_BOSS))
		return [v, v]
	return []


static func texture_for(ch: String, nm: String) -> String:
	if ch == "B" and nm == BOSS_NAME:
		return "res://art/enemies/ene_b_kanashimi.png"
	if ch == "@" and PEOPLE.has(nm):
		return "res://art/npcs/%s.png" % str(PEOPLE[nm])
	return ""


# --- 炉の 火の ゆらめきと、ふる 灰 --------------------------------------------
func on_map_built() -> void:
	clear()
	_fire_tiles.clear()
	var r = field.map_renderer
	for y in range(int(r.map_h)):
		for x in range(int(r.map_w)):
			if r.get_char_at(x, y) == "g":
				_fire_tiles.append(Vector2i(x, y))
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
	for t in _fire_tiles:
		var cx: float = float(t.x * 16 + 8)
		var cy: float = float(t.y * 16 + 10)
		var ph: float = _t * 7.0 + float(t.x * 3 + t.y * 5)
		var a: float = 0.35 + 0.25 * sin(ph)
		_overlay.draw_circle(Vector2(cx + sin(ph * 0.6) * 1.5, cy), 4.0 + sin(ph * 1.3) * 1.2, Color(1.0, 0.55, 0.15, a))
		_overlay.draw_circle(Vector2(cx, cy + 1.0), 2.0, Color(1.0, 0.9, 0.5, a))
	# ふる 灰（画面の ひろさぶん、ゆっくり おちる）
	var r = field.map_renderer
	var w: float = float(int(r.map_w) * 16)
	var h: float = float(int(r.map_h) * 16)
	for i in 90:
		var x: float = fmod(float(i * 97) + sin(_t * 0.7 + float(i)) * 12.0, w)
		var y: float = fmod(float(i * 53) + _t * (8.0 + float(i % 5) * 3.0), h)
		_overlay.draw_rect(Rect2(x, y, 1.5, 1.5), Color(0.85, 0.83, 0.8, 0.55))


# --- しらべる ---------------------------------------------------------------
func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))
	if ch == "@" and PEOPLE.has(nm):
		await dlg.show_message(nm, LINE)
		return true
	if ch == "k":
		if nm.contains("案内板"):
			await dlg.show_message("火葬場の 案内板", "『火葬場　ご案内\n待合室 → 告別ホール → 炉 → 収骨室\nお骨上げまで、おおよそ 一時間半 です』")
			await dlg.show_message("火葬場の 案内板", "下の すみに、だれかが 小さく 書き足している。\n『いちばん 奥の 煙突の 根もとには、近づかないこと』")
			return true
		if nm.contains("番号札"):
			await dlg.show_message("炉の 番号札", "『一番炉から 十四番炉まで、ただいま すべて 使用中』\n……どの 炉の 扉も、ずっと 閉じた まま 燃えている。")
			return true
	if ch == "B" and nm == BOSS_NAME:
		await _boss()
		return true
	return false


func _boss() -> void:
	if Game.get_flag(FLAG_BOSS):
		return
	Game.start_subevent(FLAG_BOSS)
	await dlg.play_lines([
		{"type": "stage", "text": "煙突の 根もとに、だれかが ひざを かかえて しゃがみこんでいる。顔は 煙で、からだは 灰で できている"},
		{"type": "stage", "text": "近づくと、パチパチと 音が した"},
		{"type": "dialogue", "speaker": BOSS_NAME, "text": "……みんな、あの 音が なにか 知りたがる。"},
		{"type": "dialogue", "speaker": BOSS_NAME, "text": "教えたら、泣いて しまうから。わたしが かわりに、ここに しゃがんでいる。"},
	])
	var res: Dictionary = await field.start_battle(["b_kanashimi"], true, "")
	if res.get("result") == "victory":
		Game.set_flag(FLAG_BOSS, true)
		Game.birobiro += 400
		Game.unspent_sand_grains += 1
		Game.grant_equip("eq_hai")
		Game.check_achievements()
		field.refresh_object_visibility()
		var lines: Array = [
			{"type": "stage", "text": "かなしみは くずれて、小さな 灰の 山に なった。灰は まだ あたたかい"},
			{"type": "stage", "text": "パチパチと いう 音は、やまなかった"},
		]
		if Game.has_party_member("rou"):
			lines.append({"type": "dialogue", "speaker": "プロレ", "text": "……かなしみを たおしても、かなしく なくは ならないんだな。"})
		if Game.has_party_member("koorogi"):
			lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり。ぼくの 羽音じゃ ないよ。……ほんとうに。"})
		await dlg.play_lines(lines)
		await dlg.show_message("", "（任意ボス「かなしみ」を たおした！\nびろびろ400まい・すなつぶ1粒・概念「灰」を 手に入れた！）")
		if SaveManager:
			SaveManager.save_autosave()
