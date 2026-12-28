extends RefCounted

## 幕間「うぶすな ～よるごと あさごと～」（m40 のゆりかごの舟 → m80 うぶすなの町 / m81 とこよるの根 / m82 くじびき堂）
## 任意の寄り道。本編のフラグ・ボス・仲間・必須アイテムには さわらない。フラグの頭は mk_。
## EventManager と FieldController から呼ばれる。

const MAPS: Array = ["m80_ubusuna", "m81_tokoyoru", "m82_kujibiki"]
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")
# かぞえうたの じゅん：からっぽ → しろい → あかい
const CRADLE_ORDER: Array = [Vector2i(32, 21), Vector2i(35, 16), Vector2i(31, 11)]

var field
var dlg
var em
var cradle_progress: int = 0  # セーブしない（一時的）


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_ubusuna_map(mid: String) -> bool:
	return MAPS.has(mid)


static func boat_available() -> bool:
	return bool(Game.get_flag("ch3_boss_done")) and bool(Game.get_flag("ch4_intro_seen"))


static func in_progress() -> bool:
	return bool(Game.get_flag("mk_started")) and not bool(Game.get_flag("mk_done"))


# ---------------------------------------------------------
# 表示（field_controller.refresh_object_visibility から）
# 戻り値：[vis, solid]。この幕間に関係のない物は 空の配列
# ---------------------------------------------------------
static func visibility_for(mid: String, ch: String, nm: String, x: int, y: int, sp: Sprite2D) -> Array:
	if mid == "m40_shore" and ch == "@" and nm.contains("ゆりかごの舟"):
		var v = boat_available()
		return [v, v]
	if mid == "m80_ubusuna":
		if ch == "G" and x == 20 and y == 4:
			var closed = not bool(Game.get_flag("mk_gate_open"))
			return [closed, closed]
		if ch == "@":
			if nm.contains("書記"):
				# 夜は 机に 台帳だけ
				if sp != null:
					sp.texture = Data.load_tex("res://art/npcs/obj_book.png" if Game.is_night else "res://art/npcs/npc_archivist.png")
				return [true, true]
			if nm.contains("こうのとり") or nm.contains("あまいよろこびの子"):
				var vm = not Game.is_night
				return [vm, vm]
			if nm.contains("見習い産婆") or nm.contains("ふしあわせの子"):
				return [Game.is_night, Game.is_night]
			if nm.contains("くるみ"):
				var vk = bool(Game.get_flag("mk_m1_done"))
				return [vk, vk]
	if mid == "m81_tokoyoru" and ch == "B":
		var vb = not bool(Game.get_flag("mk_nemuraseya_done"))
		return [vb, vb]
	if mid == "m82_kujibiki":
		if ch == "B" and bool(Game.get_flag("mk_boss_done")):
			if sp != null:
				sp.texture = Data.load_tex("res://art/npcs/obj_pot_open.png")
				sp.scale = Vector2(1, 1)
			return [true, true]
		if ch == "@" and nm.contains("ちいさな 産婆"):
			var vs = bool(Game.get_flag("mk_done"))
			return [vs, vs]
	return []


static func texture_for(nm: String) -> String:
	# 専用の絵ができるまでの 代わりの絵（Antigravity が npc_kurumi.png などを作ったら そちらを使う）
	var table: Array = [
		["ゆりかごの舟", "npc_cradle_boat", "npc_babe"],
		["くるみ", "npc_kurumi", "npc_babe"],
		["渡し守", "npc_ferryman", "npc_window"],
		["書記", "npc_scribe_heron", "npc_archivist"],
		["こうのとり", "npc_umbrella_stork", "npc_bird"],
		["見習い産婆", "npc_night_midwife", "npc_spinner_b"],
		["おばあさん", "npc_abacus_granny", "npc_sound_granny"],
		["あまいよろこびの子", "npc_sweet_child", "npc_mirror_child"],
		["ふしあわせの子", "npc_misery_child", "npc_child_elder"],
		["終わりなき夜の子ども", "npc_endless_night_child", "npc_soul_3"],
		["ちいさな 産婆", "npc_small_midwife", "obj_pot"],
	]
	for row in table:
		if nm.contains(str(row[0])):
			var own = "res://art/npcs/%s.png" % str(row[1])
			if Data.has_tex(own):
				return own
			return "res://art/npcs/%s.png" % str(row[2])
	return ""


static func boss_texture_for(nm: String) -> String:
	if nm.contains("ねむらせ屋"):
		return "res://art/enemies/ene_b_mk_nemuraseya.png" if Data.has_tex("res://art/enemies/ene_b_mk_nemuraseya.png") else "res://art/enemies/ene_e_pendulum_owl.png"
	if nm.contains("福引きの産婆"):
		return "res://art/enemies/ene_b_mk_sanba.png" if Data.has_tex("res://art/enemies/ene_b_mk_sanba.png") else "res://art/enemies/ene_b_shusendo.png"
	return ""


static func tile_passable(ch: String) -> bool:
	if ch == "A":
		return not Game.is_night
	if ch == "N":
		return Game.is_night
	return true


# ---------------------------------------------------------
# 目的・むれに きく
# ---------------------------------------------------------
static func hint_key() -> String:
	if bool(Game.get_flag("mk_done")):
		return "幕間・おわり"
	if not bool(Game.get_flag("mk_m1_done")):
		return "幕間・台帳"
	if bool(Game.get_flag("mk_gate_open")):
		return "幕間・くじびき堂"
	if bool(Game.get_flag("mk_asa_fuda")) and bool(Game.get_flag("mk_yoru_fuda")):
		return "幕間・門"
	if not bool(Game.get_flag("mk_asa_fuda")) and not Game.is_night:
		return "幕間・朝の札"
	if not bool(Game.get_flag("mk_yoru_fuda")):
		return "幕間・夜の札"
	return "幕間・朝の札"


static func short_objective() -> String:
	if bool(Game.get_flag("mk_done")):
		return "くるみは 広場の ゆりかごに いる（幕間おわり）"
	if not bool(Game.get_flag("mk_m1_done")):
		return "広場の 書記に くるみの ことを きく"
	if bool(Game.get_flag("mk_gate_open")):
		return "くじびき堂で「福引きの産婆」と あらがう"
	var asa = bool(Game.get_flag("mk_asa_fuda"))
	var yoru = bool(Game.get_flag("mk_yoru_fuda"))
	if asa and yoru:
		return "広場の 北の 門に ふだを 二枚 さしこむ"
	if not asa and not yoru:
		return "あさの ふだ（東・朝）と よるの ふだ（西・夜）を あつめる"
	if not asa:
		return "朝に 東の回廊の こうのとりから あさの ふだを もらう"
	return "とりのすで よるにして、西の路地の おく『とこよるの根』へ"


# ---------------------------------------------------------
# 自動イベント
# ---------------------------------------------------------
func run_auto(ev_id: String) -> void:
	match ev_id:
		"M-1":
			if Game.get_flag("mk_m1_done"):
				return
			await _run_m1()
		"M-3b":
			if Game.get_flag("mk_m81_intro"):
				return
			Game.set_flag("mk_m81_intro", true)
			await dlg.play_section("M-3b")


func on_map_loaded() -> bool:
	# 戻り値 true：自動イベントを 走らせた
	if Game.map_id == "m80_ubusuna" and Game.get_flag("mk_started") and not Game.get_flag("mk_m1_done"):
		await run_auto("M-1")
		return true
	if Game.map_id == "m81_tokoyoru" and not Game.get_flag("mk_m81_intro"):
		await run_auto("M-3b")
		return true
	return false


func _run_m1() -> void:
	for n in ["生まれの台帳の書記", "くるみ"]:
		Game.record_npc_met(n)
	await dlg.play_section("M-1")
	Game.set_flag("mk_m1_done", true)
	field.refresh_object_visibility()
	await dlg.show_message("語り", "【幕間：うぶすな】くるみに くじを ひかせるには、北の『くじびき堂』へ。\n門を とおるには『あさの ふだ』（東の回廊・朝だけ）と『よるの ふだ』（西の路地の おく・夜だけ）が いる。\n朝と夜は、広場の とりのす「うまれの鐘」で 切りかえられる。")


# m40：舟に はじめて 近づいたとき
static func should_call_boat(tile: Vector2i) -> bool:
	if Game.map_id != "m40_shore" or not boat_available() or Game.get_flag("mk_boat_called"):
		return false
	return absi(tile.x - 20) <= 3 and absi(tile.y - 25) <= 2


func call_boat() -> void:
	Game.set_flag("mk_boat_called", true)
	AudioManager.play_se("se_babe")
	if Game.has_party_member("rou"):
		await dlg.show_message("プロレ", "なんだ ありゃ。波打ちぎわに ゆりかごが ういてる。")
	await dlg.show_message("", "（舟の なかから、赤子の 泣き声が きこえる）")


# ---------------------------------------------------------
# 出入り
# ---------------------------------------------------------
func portal(obj: Dictionary) -> void:
	var ch: String = str(obj["ch"])
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	match Game.map_id:
		"m80_ubusuna":
			if ch == "E" and x == 20 and y == 29:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m40_shore", Vector2i(20, 24))
			elif ch == "E" and x == 1 and y == 8:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m81_tokoyoru", Vector2i(34, 8))
			elif ch == "^" and x == 20 and y == 2:
				if not Game.get_flag("mk_gate_open"):
					return
				AudioManager.play_se("se_portal")
				Game.change_to_field("m82_kujibiki", Vector2i(10, 14))
		"m81_tokoyoru":
			if ch == "E" and x == 35 and y == 8:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m80_ubusuna", Vector2i(2, 8))
		"m82_kujibiki":
			if ch == "v" and x == 10 and y == 15:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m80_ubusuna", Vector2i(20, 3))


# ---------------------------------------------------------
# しらべる（戻り値 true：ここで あつかった）
# ---------------------------------------------------------
func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var x: int = int(obj.get("x", 0))
	var y: int = int(obj.get("y", 0))
	var nm: String = str(obj.get("name", ""))
	var mid: String = Game.map_id
	if mid == "m40_shore":
		if ch == "@" and nm.contains("ゆりかごの舟"):
			await _boat()
			return true
		return false
	if not is_ubusuna_map(mid):
		return false
	match ch:
		"@":
			await _npc(nm, x, y)
			return true
		"B":
			await _boss(nm)
			return true
		"i":
			await _cradle(Vector2i(x, y), nm)
			return true
		"G":
			await _gate()
			return true
		"c":
			await _chest(x, y)
			return true
		"y":
			if not Game.get_flag("mk_shop_line"):
				Game.set_flag("mk_shop_line", true)
				await dlg.show_message("ガラガラヘビ", "ガラガラは わたしの なまえだが、あれは ちがう ガラガラだ。")
			return false
		"k":
			if nm.begins_with("看板「"):
				await _sign(nm)
				return true
			return false
		"p":
			return await _poem(x, y)
	return false


func _boat() -> void:
	Game.record_npc_met("舟をこぐ渡し守")
	if not Game.get_flag("mk_boat_seen"):
		Game.set_flag("mk_boat_seen", true)
		Game.set_flag("mk_boat_called", true)
		Game.record_npc_met("くるみ")
		await dlg.play_section("M-0")
	elif Game.get_flag("mk_done"):
		await dlg.show_message("渡し守", "のりますか。かえりは いつでも。……あの子なら、町の ゆりかごに いますよ。")
	var ans = await dlg.ask_choice("渡し守", "のりますか。かえりは いつでも。", ["のる", "まだ"])
	if ans != 0:
		return
	Game.set_flag("mk_started", true)
	Game.start_subevent("mk_done")
	Game.is_night = false
	AudioManager.play_se("se_portal")
	var auto_ev = "M-1" if not Game.get_flag("mk_m1_done") else ""
	Game.change_to_field("m80_ubusuna", Vector2i(20, 27), auto_ev)


func _npc(nm: String, x: int, y: int) -> void:
	Game.record_npc_met(nm.split("（")[0])
	if nm.contains("渡し守"):
		var ans = await dlg.ask_choice("渡し守", "のりますか。かえりは いつでも。（天の岸辺へ もどる）", ["のる", "やめる"])
		if ans == 0:
			AudioManager.play_se("se_portal")
			Game.change_to_field("m40_shore", Vector2i(20, 24))
		return
	if nm.contains("書記"):
		if Game.is_night:
			await dlg.show_message("", "だれも いない。インクだけが まだ ぬれている。")
			return
		if not Game.get_flag("mk_m1_done"):
			await _run_m1()
		elif Game.get_flag("mk_done"):
			await dlg.show_message("書記", "台帳は 世界より ながもちする。……と、ねんのため もういちど。")
		elif Game.get_flag("mk_gate_open"):
			await dlg.show_message("書記", "門は ひらいた。うえで まわして おいで。ひとり いっかい。")
		elif Game.get_flag("mk_asa_fuda") and Game.get_flag("mk_yoru_fuda"):
			await dlg.show_message("書記", "二枚 そろったね。北の 門へ。")
		else:
			await dlg.show_message("書記", "台帳は 世界より ながもちする。ふだは まだ そろって いない。あさの ふだは 東の 回廊、よるの ふだは 西の 路地の おくだ。")
		return
	if nm.contains("こうのとり"):
		if Game.get_flag("mk_asa_fuda"):
			await dlg.show_message("こうのとり", "いそがしい いそがしい。あさは まいにち くる。")
		elif not Game.get_flag("mk_m2_intro"):
			Game.set_flag("mk_m2_intro", true)
			await dlg.play_section("M-2")
			cradle_progress = 0
		else:
			await dlg.show_message("こうのとり", "ゆらして。かぞえうたの じゅんに。かぞえうたは かべの かんばんに ある。")
		return
	if nm.contains("見習い産婆"):
		if not Game.get_flag("mk_m3_heard"):
			Game.set_flag("mk_m3_heard", true)
			await dlg.play_section("M-3")
		else:
			await dlg.show_message("見習い産婆", "しっ。よるは こえを ちいさく。")
		return
	if nm.contains("おばあさん"):
		await _granny()
		return
	if nm.contains("あまいよろこびの子"):
		await _sweet_child()
		return
	if nm.contains("ふしあわせの子"):
		await _misery_child()
		return
	if nm.contains("くるみ"):
		if Game.get_flag("mk_done"):
			await dlg.show_message("くるみ", "きのう、あかい とりが きた。きのう、だれかが ないた。")
		else:
			await dlg.show_message("くるみ", "あした、あめ。あした、だれかが ころぶ。")
		return
	if nm.contains("終わりなき夜の子ども"):
		if Game.get_flag("mk_yoru_fuda"):
			await dlg.show_message("子ども", "ずっと よる。ずっと あまい。")
			return
		await dlg.play_section("M-3e")
		Game.set_flag("mk_yoru_fuda", true)
		Game.add_item("i_mk_yoru_fuda", 1)
		AudioManager.play_se("se_sand_get")
		await dlg.show_message("", "よるの ふだ を てにいれた。")
		await dlg.play_section("M-3f")
		return
	if nm.contains("ちいさな 産婆"):
		await _kujibiki_orb_shop()
		return
	await dlg.show_message(nm, "……。")


func _kujibiki_orb_shop() -> void:
	while true:
		var msg: String = "からから……。「かのうせい」が ほしいのかい？\n（所持びろびろ：%d ／ 所持かのうせい：%d個）" % [int(Game.birobiro), GachaSystem.orbs()]
		var ans: int = await dlg.ask_choice("くじびき堂『かのうせい』交換", msg, [
			"▶ かのうせい ×1（400びろびろ）",
			"▶ かのうせい ×5（1,900びろびろ）",
			"▶ かのうせい ×10［10連分］（3,600びろびろ）",
			"▶ この場で かのうせい孵化機を ひらく",
			"▶ やめる",
		])
		var packs: Array = [[1, 400], [5, 1900], [10, 3600]]
		if ans >= 0 and ans < packs.size():
			var qty: int = int(packs[ans][0])
			var cost: int = int(packs[ans][1])
			if int(Game.birobiro) < cost:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("ちいさな 産婆", "びろびろが たりないよ。また たまったら おいで。")
			else:
				Game.birobiro -= cost
				GachaSystem.add_orbs(qty)
				Game.state_changed.emit()
				AudioManager.play_se("se_sand_get")
				await dlg.show_message("ちいさな 産婆", "からから！ %dびろびろで「かのうせい」を %d個 わたしたよ。（所持：%d個）" % [cost, qty, GachaSystem.orbs()])
		elif ans == 3:
			if em != null and em.has_method("open_gacha_ui"):
				await em.open_gacha_ui("gacha")
		else:
			break


func _granny() -> void:
	if Game.get_flag("sub_kazoeru_done"):
		await dlg.show_message("おばあさん", "ねむれるよ。")
		return
	if not Game.get_flag("mk_m1_done"):
		await dlg.show_message("おばあさん", "ひとつ ふたつ……。")
		return
	Game.start_subevent("sub_kazoeru_done")
	if Game.is_night:
		Game.set_flag("sub_kazoeru_yoru", true)
		await dlg.show_message("おばあさん", "ひとつ ふたつ……じゅうさん。よるは いつも じゅうさん。")
	else:
		Game.set_flag("sub_kazoeru_asa", true)
		await dlg.show_message("おばあさん", "ひとつ ふたつ……じゅうに。あさは いつも じゅうに。")
	if not (Game.get_flag("sub_kazoeru_asa") and Game.get_flag("sub_kazoeru_yoru")):
		await dlg.show_message("おばあさん", "ゆりかごが ひとつ あわないんだよ。あさと よる、どっちにも はなしを ききに きておくれ。")
		return
	await dlg.play_section("S20")
	Game.set_flag("sub_kazoeru_done", true)
	Game.add_item("i_mk_ubuyu", 2)
	await dlg.show_message("", "たべもの「うぶゆの しずく」を 2こ てにいれた。")
	_check_shirushi()


func _sweet_child() -> void:
	if Game.get_flag("sub_torikae_done") or not Game.get_flag("mk_m1_done"):
		await dlg.show_message("あまいよろこびの子", "あまいのは あきた。まいにち あまい。あしたも あまい。")
		return
	if Game.get_flag("sub_torikae_back"):
		await dlg.play_section("S19c")
		Game.remove_item("i_mk_fushi_kami", 1)
		Game.set_flag("sub_torikae_done", true)
		AudioManager.play_se("se_ok")
		Game.grant_equip("eq_fushiawase")
		await dlg.show_message("", "概念「ふしあわせ」を てにいれた。")
		_check_shirushi()
		return
	if Game.get_flag("sub_torikae_start"):
		await dlg.show_message("あまいよろこびの子", "よるの 子に わたして。かわりに あっちのを もらってきて。")
		return
	Game.start_subevent("sub_torikae_done")
	Game.set_flag("sub_torikae_start", true)
	await dlg.play_section("S19")
	Game.add_item("i_mk_amai_kami", 1)
	await dlg.show_message("", "「あまいよろこびの 紙」を あずかった。")


func _misery_child() -> void:
	if Game.get_flag("sub_torikae_start") and not Game.get_flag("sub_torikae_back"):
		await dlg.play_section("S19b")
		Game.remove_item("i_mk_amai_kami", 1)
		Game.add_item("i_mk_fushi_kami", 1)
		Game.set_flag("sub_torikae_back", true)
		await dlg.show_message("", "「ふしあわせの 紙」を あずかった。朝に 東の回廊へ もっていこう。")
		return
	await dlg.show_message("ふしあわせの子", "いちどで いいから、あまく なりたい。")


func _check_shirushi() -> void:
	# しるし「あさごと よるごと」
	if Game.get_flag("sub_torikae_done") and Game.get_flag("sub_kazoeru_done"):
		Game.check_achievements()


func _cradle(pos: Vector2i, nm: String) -> void:
	AudioManager.play_se("se_cradle_rock")
	if Game.get_flag("mk_asa_fuda"):
		await dlg.show_message("", "%s が しずかに ゆれている。" % nm)
		return
	if not Game.get_flag("mk_m1_done"):
		await dlg.show_message("", "%s。だれも はいっていない。" % nm)
		return
	if CRADLE_ORDER[cradle_progress] == pos:
		cradle_progress += 1
		if cradle_progress < CRADLE_ORDER.size():
			await dlg.show_message("", "%s を ゆらした。" % nm)
			return
		cradle_progress = 0
		await dlg.show_message("", "%s を ゆらした。" % nm)
		AudioManager.play_se("se_ubusuna_bell")
		await dlg.play_section("M-2b")
		Game.set_flag("mk_asa_fuda", true)
		Game.add_item("i_mk_asa_fuda", 1)
		AudioManager.play_se("se_sand_get")
		await dlg.show_message("", "あさの ふだ を てにいれた。")
	else:
		cradle_progress = 0
		field.shake_timer = 0.35
		await dlg.show_message("", "%s を ゆらした。……3つの ゆりかごが がたがた 鳴って、とまった。" % nm)
		await dlg.show_message("こうのとり", "はじめから。")


func _gate() -> void:
	if Game.get_flag("mk_gate_open"):
		return
	if not (Game.get_flag("mk_asa_fuda") and Game.get_flag("mk_yoru_fuda")):
		AudioManager.play_se("se_cancel")
		await dlg.show_message("くじびき堂の門", "ふだを 二枚。あさと よる。ひとり いっかい。")
		return
	await dlg.show_message("", "（あさの ふだと よるの ふだを さしこむ。門の 鍵穴が、まばたきのように 開いて 閉じる）")
	Game.remove_item("i_mk_asa_fuda", 1)
	Game.remove_item("i_mk_yoru_fuda", 1)
	Game.set_flag("mk_gate_open", true)
	AudioManager.play_se("se_portal")
	field.refresh_object_visibility()
	if Game.has_party_member("rou"):
		await dlg.show_message("プロレ", "よし。あとは うえで くじを ひかせるだけだ。")


func _chest(x: int, y: int) -> void:
	var cflag = "chest_%s_%d_%d" % [Game.map_id, x, y]
	if Game.get_flag(cflag):
		await dlg.show_message("", "すなのつぼは からっぽだ。")
		return
	Game.set_flag(cflag, true)
	AudioManager.play_se("se_pot_open")
	field.refresh_object_visibility()
	var key = "%s:%d,%d" % [Game.map_id, x, y]
	match key:
		"m80_ubusuna:38,5":
			Game.grant_equip("eq_asa")
			await dlg.show_message("", "すなのつぼを あけた。概念「あさ」が はいっていた！")
		"m81_tokoyoru:3,5":
			Game.grant_equip("eq_umare")
			await dlg.show_message("", "すなのつぼを あけた。概念「うまれ」が はいっていた！")
		"m80_ubusuna:11,6", "m81_tokoyoru:5,18":
			Game.add_item("i_mk_ubuyu", 1)
			await dlg.show_message("", "すなのつぼを あけた。うぶゆの しずく が はいっていた。")
		"m80_ubusuna:25,10":
			Game.birobiro += 300
			await dlg.show_message("", "すなのつぼを あけた。ピンクのびろびろ 300まい が はいっていた。")
		"m81_tokoyoru:33,6":
			Game.birobiro += 400
			await dlg.show_message("", "すなのつぼを あけた。ピンクのびろびろ 400まい が はいっていた。")
		_:
			Game.birobiro += 50
			await dlg.show_message("", "すなのつぼを あけた。びろびろ 50まい が はいっていた。")


func _sign(nm: String) -> void:
	var texts = {
		"看板「くじびき堂 ／ ひとり いっかい」": "『くじびき堂 ／ ひとり いっかい』",
		"看板「かぞえうた」": "ひとつ　からっぽ　だれも いない\nふたつ　しろくて　まだ かかれない\nみっつめ　あかいと　あさが くる",
		"看板「この さき ずっと よる」": "『この さき ずっと よる』",
		"看板「くじの きまり」": "いち、ひとり いっかい。に、たまの いろは 産婆が きめる。\nさん、きめた いろは 書記が かく。し、かいた ものは のこる。",
	}
	await dlg.show_message(nm.trim_prefix("看板「").trim_suffix("」"), str(texts.get(nm, nm)))


# 再掲の詩句（よげんのしょ の 数には 入れない）
func _poem(x: int, y: int) -> bool:
	var reprints = {
		"m80_ubusuna:18,15": "omen_58", "m80_ubusuna:25,25": "omen_32", "m80_ubusuna:29,23": "omen_59", "m80_ubusuna:10,23": "omen_34",
		"m81_tokoyoru:22,8": "omen_60", "m81_tokoyoru:16,22": "omen_37", "m81_tokoyoru:8,26": "omen_62",
		"m82_kujibiki:10,10": "omen_46",
	}
	var rk = "%s:%d,%d" % [Game.map_id, x, y]
	if not reprints.has(rk):
		return false
	var pid: String = str(reprints[rk])
	for pl in Data.poem_lines_list:
		if str(pl.get("id", "")) == pid:
			var is_new = not Game.get_flag(pid)
			if is_new:
				Game.set_flag(pid, true)
			var txt = "%s\n（%s）" % [str(pl["ja"]), str(pl["en"])]
			if is_new:
				txt += "\nよげんのしょに 一行 ふえた。（%d／%d）" % [Game.get_poem_count(), Data.poem_lines_list.size()]
			await dlg.show_message("詩句", txt)
			return true
	return false


# ---------------------------------------------------------
# ボス
# ---------------------------------------------------------
func _boss(nm: String) -> void:
	if Game.map_id == "m81_tokoyoru" and nm.contains("ねむらせ屋"):
		if Game.get_flag("mk_nemuraseya_done"):
			return
		Game.record_npc_met("ねむらせ屋")
		await dlg.play_section("M-3c")
		var ans = await dlg.ask_choice("", "ねむらせ屋と あらがいますか？", ["あらがう", "まだ"])
		if ans != 0:
			return
		var res = await field.start_battle(["b_mk_nemuraseya"], true, "")
		if res.get("result") == "victory":
			Game.set_flag("mk_nemuraseya_done", true)
			await dlg.play_section("M-3d")
			field.refresh_object_visibility()
		return
	if Game.map_id == "m82_kujibiki" and nm.contains("福引きの産婆"):
		if Game.get_flag("mk_boss_done"):
			await dlg.show_message("", "割れた 福引きの 箱。しろい たまに 混じって、光る「かのうせい」が ころがっている……！")
			await _kujibiki_orb_shop()
			return
		Game.record_npc_met("福引きの産婆")
		await dlg.play_section("M-5")
		var ans2 = await dlg.ask_choice("つくりぬしのて", "福引きの産婆と あらがいますか？", ["あらがう", "まだ"])
		if ans2 != 0:
			return
		var res2 = await field.start_battle(["b_mk_sanba"], true, "")
		if res2.get("result") == "victory":
			Game.set_flag("mk_boss_done", true)
			if Game.grant_equip("eq_amaiyorokobi"):
				await dlg.show_message("", "概念「あまいよろこび」を てにいれた！")
			await _run_m6()


func _run_m6() -> void:
	AudioManager.play_se("se_garapon")
	await dlg.play_section("M-6")
	Game.set_flag("mk_done", true)
	var nk = Game.get_party_member("koorogi")
	if not nk.is_empty():
		Game.sync_member_skills(nk)
		AudioManager.play_se("se_levelup")
		await dlg.show_message("", "なめくじは たんじょうびの羽音 を おぼえた。")
	await dlg.play_section("M-6b")
	Game.rage = mini(100, Game.rage + 10)
	await dlg.show_message("", "%s の いかりが すこし ふえた。" % Game.hero_name)
	Game.check_achievements()
	Game.is_night = false
	if SaveManager:
		SaveManager.save_autosave()
	Game.change_to_field("m80_ubusuna", Vector2i(20, 13))


# ---------------------------------------------------------
# とりのす「うまれの鐘」（m80）
# ---------------------------------------------------------
func ring_bell() -> void:
	var ans = await dlg.ask_choice("うまれの鐘", "うまれの鐘を ならす。", ["あさに する", "よるに する", "やめる"])
	if ans == 2 or ans < 0:
		return
	var to_night = (ans == 1)
	AudioManager.play_se("se_ubusuna_bell")
	if to_night:
		await field.get_tree().create_timer(0.35).timeout
		AudioManager.play_se("se_ubusuna_bell")
	await _flash(Color(0.14, 0.16, 0.42, 1.0) if to_night else Color(1.0, 0.98, 0.92, 1.0))
	Game.is_night = to_night
	StatsCompat.heal_party_full(false)
	field.refresh_object_visibility()
	field.map_renderer.queue_redraw()
	AudioManager.play_bgm(AudioManager.get_bgm_for_map(Game.map_id))
	await dlg.show_message("", "よるに なった。西の 路地の 柵が、目を あけた。" if to_night else "あさに なった。東の 回廊の 格子戸が ひらいた。")


func _flash(col: Color) -> void:
	var layer = CanvasLayer.new()
	layer.layer = 90
	var rect = ColorRect.new()
	rect.color = Color(col.r, col.g, col.b, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	field.add_child(layer)
	var tw = field.create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.3)
	tw.tween_property(rect, "color:a", 0.0, 0.3)
	await tw.finished
	layer.queue_free()


func torinosu_talk() -> void:
	var key = ""
	var sp = ""
	var tx = ""
	if Game.map_id == "m80_ubusuna" and not Game.is_night:
		key = "mk_talk_m80_asa"; sp = "プロレ"; tx = "あさの はんこは かわいてる。よるの はんこは まだ ぬれてる。どっちも おなじ インクなのにな。"
	elif Game.map_id == "m80_ubusuna":
		key = "mk_talk_m80_yoru"; sp = "なめくじ"; tx = "よるに うまれた ものは、あさを しらない。それでも あさの ふだを ほしがる。なぞだ。"
	elif Game.map_id == "m81_tokoyoru":
		key = "mk_talk_m81"; sp = "神"; tx = "ここは くらいのに、こわく ありません。……ふしぎですね。"
	elif Game.map_id == "m82_kujibiki":
		key = "mk_talk_m82"; sp = "プロレ"; tx = "福引きの はこだ。にぎりが すりへってる。ずいぶん まわしたんだな。"
	if key == "" or Game.get_flag(key):
		return
	var who = {"プロレ": "rou", "なめくじ": "koorogi", "神": "kami"}
	if not Game.has_party_member(str(who.get(sp, ""))):
		return
	Game.set_flag(key, true)
	await dlg.show_message(sp, tx)
