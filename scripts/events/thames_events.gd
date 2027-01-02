extends RefCounted

## 第2章「テムズ川」（m23_thames）。鳩舎2階の天窓 → テムズ川（南から入り、北の出口）→ 天国の門（3章）。
## 橋＝わたるべからず（倒せない）、川＝歩いて わたれる、結婚の霊柩車＝川を 走りつづける、
## たのみごと「愛」（慈愛 → 制度）。EventManager と FieldController から呼ばれる。

const MAP_ID := "m23_thames"
const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const RIVER_TOP := 17
const RIVER_BOTTOM := 28
const HEARSE_SPEEDS: Array = [2.2, 3.0, 2.6]  # マス／秒（上流＝西 → 下流＝東）
const HEARSE_LINES: Array = [
	"今でもふと思うときがある。",
	"あの時結婚していなければもう少しましな人生を送れたのではないかと、",
	"一度きりの人生、もう少しちゃんと選べたのではないかと、",
	"愛のない結婚、それは結婚の霊柩車だ。",
	"私は結婚の霊柩車。",
	"私は結婚の霊柩車。",
	"せめて優しく、せめて慈悲をもって、せめて愛をこめて、介錯をしてほしい。",
]

var field
var dlg
var em
var hearses: Array = []       # map_objects の 霊柩車（fx を 持つ）
var hit_cooldown: float = 0.0
var busy: bool = false
var last_safe_tile: Vector2i = Vector2i(64, 42)
var was_in_river: bool = false


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_thames(mid: String) -> bool:
	return mid == MAP_ID


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "B" and nm == "制度":
		var v: bool = bool(Game.get_flag("sub_ai_start")) and not bool(Game.get_flag("sub_ai_done"))
		return [v, v]
	if ch == "@" and nm == "結婚の霊柩車":
		return [true, false]  # ぶつかる ために、ふさがない
	return []


static func texture_for(ch: String, nm: String) -> String:
	if ch == "@" and nm == "結婚の霊柩車":
		return "res://art/npcs/npc_hearse.png"
	if ch == "@" and nm == "慈愛":
		return "res://art/npcs/npc_jiai.png"
	if ch == "@" and nm.contains("気球艇"):
		return "res://art/npcs/obj_north_airship.png"
	if ch == "B" and nm == "制度":
		return "res://art/enemies/ene_b_seido.png"
	return ""


static func short_objective() -> String:
	if Game.get_flag("sub_ai_start") and not Game.get_flag("sub_ai_done"):
		return "川の むこう（北の岸）の「制度」に はなす／北の 出口から 天国の門へ"
	return "川を 歩いて わたり、北の 出口から 天国の門へ（橋は わたるべからず）"


# --- 地図を 読みこんだとき -------------------------------------------------
func on_map_built(objs: Array) -> void:
	hearses.clear()
	was_in_river = false
	busy = false
	hit_cooldown = 1.0
	var i := 0
	for o in objs:
		if str(o["ch"]) == "@" and str(o["name"]) == "結婚の霊柩車":
			o["fx"] = float(o["x"])
			o["speed"] = float(HEARSE_SPEEDS[i % HEARSE_SPEEDS.size()])
			hearses.append(o)
			i += 1


func _tile_char(t: Vector2i) -> String:
	return field.map_renderer.get_char_at(t.x, t.y)


func _is_bridge(t: Vector2i) -> bool:
	return t.y >= RIVER_TOP and t.y <= RIVER_BOTTOM and _tile_char(t) == "="


# --- 毎フレーム：霊柩車を 走らせ、川で ぶつかったら イベント --------------------
func process(delta: float) -> void:
	if hearses.is_empty():
		return
	var frozen: bool = busy or Game.in_event or Game.in_battle or Game.in_menu
	if hit_cooldown > 0.0 and not frozen:
		hit_cooldown -= delta
	if not frozen:
		var w: int = int(field.map_renderer.map_w)
		for h in hearses:
			var fx: float = float(h["fx"]) + float(h["speed"]) * delta
			if fx > float(w - 2):
				fx = 1.0
			h["fx"] = fx
			h["x"] = int(round(fx))
			var sp = h.get("sprite", null)
			if sp != null and is_instance_valid(sp):
				sp.position.x = fx * 16.0 + 8.0
				sp.flip_h = false
	if frozen or hit_cooldown > 0.0:
		return
	var p_tile := Vector2i(int(floor(field.player_pos.x / 16.0)), int(floor(field.player_pos.y / 16.0)))
	if _tile_char(p_tile) != "r":
		return
	var px: float = field.player_pos.x / 16.0 - 0.5
	for h in hearses:
		if int(h["y"]) == p_tile.y and absf(float(h["fx"]) - px) < 0.75:
			_hearse_collision(h)
			return


func _hearse_collision(_h: Dictionary) -> void:
	busy = true
	Game.release_all_movement_inputs()
	AudioManager.play_se("se_hit")
	var lines: Array = []
	for t in HEARSE_LINES:
		lines.append({"type": "dialogue", "speaker": "結婚の霊柩車", "text": t})
	await dlg.play_lines(lines)
	var res: Dictionary = await field.start_battle(["e_reikyusha"], false, "")
	if res.get("result") == "victory" and not Game.get_flag("eq_kekkon_shi"):
		Game.grant_equip("eq_kekkon_shi")
		AudioManager.play_se("se_levelup")
		await dlg.show_message("", "概念「結婚(死)」を てにいれた。")
	hit_cooldown = 5.0
	busy = false


# --- マスに 入ったとき ---------------------------------------------------------
func on_entered_tile(tile: Vector2i) -> bool:
	if busy:
		return false
	var c := _tile_char(tile)
	if _is_bridge(tile):
		_bridge_event(tile)
		return true
	if c != "r" and c != "=":
		last_safe_tile = tile
	# はじめて 川を わたりきって 北の 岸に あがった とき：存在しない渡し舟
	if c != "r" and was_in_river and tile.y < RIVER_TOP and not Game.get_flag("thames_ferry_done"):
		was_in_river = false
		_ferry_event(tile)
		return true
	was_in_river = (c == "r")
	if c == "r" and not Game.get_flag("thames_walk_seen"):
		Game.set_flag("thames_walk_seen", true)
		Game.release_all_movement_inputs()
		dlg.show_message("", "この川歩ける！？")
		return true
	return false


const FERRY_NAME := "存在しない渡し舟"

func _ferry_event(tile: Vector2i) -> void:
	busy = true
	Game.set_flag("thames_ferry_done", true)
	Game.release_all_movement_inputs()
	var sp: Sprite2D = Sprite2D.new()
	sp.texture = TexLoader.load_tex("res://art/npcs/npc_ferry_ghost.png")
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.centered = true
	if sp.texture != null:
		var f_sc: float = 44.0 / maxf(1.0, float(maxi(sp.texture.get_width(), sp.texture.get_height())))
		sp.scale = Vector2(f_sc, f_sc)
	else:
		sp.scale = Vector2(0.9, 0.9)
	sp.position = Vector2(tile.x * 16 + 8, (tile.y - 1) * 16 + 6)
	sp.modulate = Color(1, 1, 1, 0)
	sp.z_index = 5
	field.objects_layer.add_child(sp)
	var tw: Tween = sp.create_tween()
	tw.tween_property(sp, "modulate:a", 1.0, 0.8)
	await tw.finished
	await dlg.play_lines([
		{"type": "stage", "text": "目の まえに、ふねの りんかく だけが うかびあがった。なかみは、どこにも ない"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "ここを渡るには、6びろびろ必要だ。"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "この川は地獄・餓鬼・畜生・修羅・人間・天をそれぞれ分け隔てる川。"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "それぞれに1びろびろずつ収める必要がある"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "なに？君は地獄と人間界は経験済みだと？"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "なら２びろびろオマケで４びろびろや。"},
		{"type": "dialogue", "speaker": FERRY_NAME, "text": "テムズ川の４びろびろ。賽の河原よりはマシだろ？"},
	])
	var paid: int = mini(4, maxi(0, int(Game.birobiro)))
	Game.birobiro = int(Game.birobiro) - paid
	if field.has_method("_update_hud"):
		field._update_hud()
	if paid > 0:
		AudioManager.play_se("se_buy")
		await dlg.show_message("", "ピンクのびろびろを %d まい とられた。" % paid)
	else:
		await dlg.show_message("", "（とられる びろびろも なかった。ふねの りんかくは、すこし さびしそうに ゆれた）")
	var tw2: Tween = sp.create_tween()
	tw2.tween_property(sp, "modulate:a", 0.0, 0.8)
	await tw2.finished
	sp.queue_free()
	busy = false
	hit_cooldown = 1.5


func _bridge_name(x: int) -> String:
	if x <= 20:
		return "ウェストミンスター橋"
	if x <= 45:
		return "ロンドン橋"
	return "タワーブリッジ"


func _bridge_event(tile: Vector2i) -> void:
	busy = true
	Game.release_all_movement_inputs()
	await dlg.play_lines([
		{"type": "stage", "text": "%sの なかほどで、欄干が きしんで たちあがった" % _bridge_name(tile.x)},
		{"type": "dialogue", "speaker": "わたるべからず", "text": "わたるべからず。"},
	])
	var res: Dictionary = await field.start_battle(["e_wataru"], true, "lose_ok")
	if res.get("result") == "defeat":
		for m in Game.party:
			if int(m["hp"]) <= 0:
				m["hp"] = 1
		field.warp_player_to(last_safe_tile)
		await dlg.show_message("", "（気がつくと、橋の たもとに たおれていた。橋は、わたるべからず）")
	busy = false
	hit_cooldown = 1.5


# --- しらべる ---------------------------------------------------------------
func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))
	if ch == "@" and nm == "結婚の霊柩車":
		await dlg.show_message("結婚の霊柩車", "ロンドンでは日本と同じ左側通行・右ハンドル。")
		return true
	if ch == "@" and nm == "慈愛":
		await _jiai()
		return true
	if ch == "@" and nm.contains("気球艇"):
		var ans: int = await dlg.ask_choice("北行きの赤い気球艇", "紅星の 描かれた 赤い 気球艇が 霧の 岸辺に 係留されている。\nテムズ川から『北朝鮮（革命法学広場）』へ 飛びますか？", [
			"北朝鮮へ 飛ぶ",
			"やめる",
		])
		if ans == 0:
			AudioManager.play_se("se_portal")
			Game.change_to_field("m26_kitachousen", Vector2i(15, 22))
		return true
	if ch == "B" and nm == "制度":
		await _seido()
		return true
	return false


func _jiai() -> void:
	var sp := "慈愛"
	if Game.get_flag("sub_ai_done"):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": sp, "text": "……ありがとう。制度は たおれた。"},
			{"type": "dialogue", "speaker": sp, "text": "でも、わたしの あたまは まだ ハートの かたちを している。かたちだけが、のこっている。"},
		])
		return
	if Game.get_flag("sub_ai_start"):
		await dlg.show_message(sp, "制度は 川の むこう、北の 岸に いる。橋は つかえない。……川を あるいて いって。")
		return
	var lines: Array = [
		{"type": "stage", "text": "人の かたちを している。あたまだけが、まっかな ハートの かたちを している"},
		{"type": "dialogue", "speaker": sp, "text": "わたしは 慈愛。……だった。いまは、とどけの 用紙に 印刷された ハートの ほう。"},
		{"type": "dialogue", "speaker": sp, "text": "この 街では、あいする ことに 許可が いる。とどけを だせば、あいしている ことに なる。だして いなければ、あいしては いない ことに なる。"},
		{"type": "dialogue", "speaker": sp, "text": "川を 走っている 黒い くるまを みた？ あれは みんな、とどけを だした あとの 愛。"},
	]
	if Game.has_party_member("rou"):
		lines.append({"type": "dialogue", "speaker": "プロレ", "text": "……給金の とどけと おなじだな。紙が さきで、ひとが あと。"})
	lines.append_array([
		{"type": "dialogue", "speaker": sp, "text": "おねがい。川の むこうに いる「制度」を たおして。あれが いるかぎり、愛は ぜんぶ 書類に なる。"},
		{"type": "dialogue", "speaker": sp, "text": "……たおしても、ほんとうの 愛が もどるか どうかは わからない。それでも。"},
	])
	await dlg.play_lines(lines)
	Game.set_flag("sub_ai_start", true)
	Game.start_subevent("sub_ai_done")
	field.refresh_object_visibility()
	AudioManager.play_se("se_oddity")
	await dlg.show_message("", "たのみごと「愛」が はじまった。\n川の むこう（北の 岸）に、なにかが あらわれた。")


func _seido() -> void:
	var sp := "制度"
	var lines: Array = [
		{"type": "stage", "text": "印鑑と 鎖と 指輪と 書類棚が ぬいあわされた 黒い 祭壇。まんなかで、婚姻届が 目を ひらいた"},
		{"type": "dialogue", "speaker": sp, "text": "とどけを だせ。だせば、あいしている ことに なる。"},
		{"type": "dialogue", "speaker": sp, "text": "愛とは 何か。こたえよう。愛とは、受理された 書類の ことで ある。印鑑が おされ、ふたりが ひとくみに なり、名字が ひとつに なる こと。"},
		{"type": "dialogue", "speaker": sp, "text": "こころなど いらぬ。こころは 書類に ならない。書類に ならない ものは、この 街には ない。"},
	]
	if Game.has_party_member("koorogi"):
		lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり。なぞを ひとつ。「印鑑を おすほど かるくなる もの は なにか」。……こたえは、おまえの 中身だ"})
	lines.append({"type": "dialogue", "speaker": sp, "text": "とどけの ない 鳥よ。おまえも ここで、ひとくみに して やろう。"})
	await dlg.play_lines(lines)
	var res: Dictionary = await field.start_battle(["b_seido"], true, "")
	if res.get("result") != "victory":
		return
	Game.set_flag("sub_ai_done", true)
	Game.grant_equip("eq_kekkon_anarchy")
	field.refresh_object_visibility()
	await dlg.play_lines([
		{"type": "dialogue", "speaker": sp, "text": "……受理、されない。……この 敗北は、受理 されない……。"},
		{"type": "stage", "text": "鎖が ほどけ、印鑑が ころがり、婚姻届は 白紙に もどって 川へ ながれていった"},
		{"type": "narration", "text": "たのみごと「愛」クリア！\n概念「結婚(アナーキー)」を てにいれた！"},
	])
	Game.check_achievements()
	await field.show_big_text("それでも真の愛は手に入らなかった")
	if SaveManager:
		SaveManager.save_autosave()
