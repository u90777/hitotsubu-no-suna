extends Node
class_name EventManager

## Central event dispatcher for all main story beats (0-1..4-5, Ending + True Ending),
## all 18 subevents (S1..S18), all portals, torinosu, chests, books, poems, signs,
## oddities, treadmills, wild deer, flowers, sand grains, and tear babes.

var field: FieldController
var dlg: DialogueBox


func setup(p_field: FieldController, p_dlg: DialogueBox) -> void:
	field = p_field
	dlg = p_dlg


# =========================================================
# AUTO EVENTS ON MAP ENTRY / STORY BEATS
# =========================================================
func run_auto_event(ev_id: String) -> void:
	match ev_id:
		"0-1":
			Game.set_flag("prologue_intro_seen", true)
			await _show_cg("res://art/events/ev_hakoniwa_open.png", 1.8)
			await dlg.play_section("0-1")
			await dlg.show_message("語り", "【プロローグ】ガラスの蓋に 閉じ込められた コマドリの %s。まずは 箱庭の ふち（見えない壁）を しらべてみよう。" % Game.hero_name)
		"0-3":
			if Game.get_flag("prologue_done"):
				return
			Game.set_flag("prologue_done", true)
			Game.rage = 20
			Game.is_night = false
			await dlg.play_section("0-3")
			await dlg.show_message("語り", "――こうして %s は ガラスの蓋の すき間から 外の世界『スナノヨ』へ 飛び出した。\n空が赤く 怒っている理由は、まだ 誰も 知らない。" % Game.hero_name)
			Game.change_to_field("m10_meadow", Vector2i(5, 21), "1-1")
		"1-1":
			Game.set_flag("ch1_intro_seen", true)
			Game.record_npc_met("花の中の顔たち")
			await dlg.play_section("1-1")
			if Game.grant_equip("eq_yorokobi"):
				await dlg.show_message("", "概念「よろこび」を てにいれた！")
			await dlg.show_message("語り", "【第1章：野の花の草原】箱庭の外に 広がっていたのは、花の中に 顔がのぞく 奇妙な草原。\nまずは 草原を歩いて、道具を作り続けている 労働者「プロレ」を 探してみよう。（あらすじは メニューの『むれ』から いつでも確認できます）")
		"2-1":
			Game.set_flag("ch2_intro_seen", true)
			await dlg.play_section("2-1")
			await dlg.show_message("語り", "【第2章：ふるえる鳩舎】砂時計をくぐった先は、ぎゅうぎゅう詰めの 鳩たちの震えで 揺れ続ける 巨大な鳩舎だった。\n壁の穴にいるという 虫（なめくじ）を探し、さらに下の『地獄の底』を支配する 皇帝のもとへ 向かおう。")
		"2-5":
			Game.set_flag("ch2_hell_intro_seen", true)
			await dlg.play_section("2-5")
			await dlg.show_message("語り", "【第2章・後半：地獄の底】鳩舎の地下に 広がるのは、暗い「地獄の底」。\nここでは「月桂冠の皇帝」が 魂たちを 押さえつけている。奥の玉座にいる 皇帝を倒せば、魂たちは 天へ昇れるはずだ。")
		"3-1":
			Game.set_flag("ch3_intro_seen", true)
			await dlg.play_section("3-1")
			await dlg.show_message("語り", "【第3章：天国の門】皇帝を倒したことで 昇っていった 魂たちを追い、天国の門へ たどり着いた。\n門は 飢えた犬が 守っている。町の地面に落ちている「パンくず」を 3つ集めて 犬に渡そう。")
		"3-4":
			Game.set_flag("ch3_corridor_intro_seen", true)
			Game.record_three_eyes("ch3_corridor", Vector2(0.5, 0.2), 1.1)
			await dlg.play_section("3-4")
			await dlg.show_message("語り", "【第3章・後半：またたく回廊】この先では「うたがい」の力で 太陽も月も 足場さえも 消えかけている。\n神から教わった「まなざし（Vキー長押し）」で 隠れた道を見抜き、奥の玉座にいる『疑う者』を 倒そう。")
		"4-1":
			Game.set_flag("ch4_intro_seen", true)
			await dlg.play_section("4-1")
			await dlg.show_message("語り", "【終章：天の岸辺】「この籠を 作ったのは 誰か？」――疑う者が残した 最後の問いの 答えを求めて、世界の果てへ 来た。\nまずは 浜にいる「傷ついたひばり」に 話しかけて、この世界の真実を 聞こう。")
		"5-1":
			Game.set_flag("ch5_intro_seen", true)
			var lines_51 = [
				{"type": "narration", "text": "格子の向こう、落ちた一粒の砂の なかへ 足を踏み入れると、星図と ガラスの回廊が 広がっていた。"},
				{"type": "dialogue", "speaker": "プロレ", "text": "……おい、空が ガラスで できてるぜ。それに、あちこちに 描きかけの 箱庭が 浮いてる……！"},
				{"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。ヤルダバオトが 作った 世界も、まだ 誰かの 机の上の『下書き』に すぎなかった らしいな。"},
				{"type": "dialogue", "speaker": "神", "text": "ええ……ここは『砂粒のなかの世界』。不完全だといって 捨てられた 試作品や 忘れられた詩が 沈む場所です。"},
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（胸の奥の いかりは まだ 熱い。……この世界の いちばん奥にいる『最初の作り手』に 会いにいこう。）"},
				{"type": "narration", "text": "【外伝：砂粒のなかの世界】レベル上限が Lv60 に 解放された。\n中央広場の「記憶を量る天秤」を 打ち倒し、北の「最初の設計室」の扉を 開こう。"},
			]
			await dlg.play_lines(lines_51)
		"ending":
			await run_ending_sequence()


func run_m00_wall_bump() -> void:
	# First-time invisible wall bump plays 0-2 scarecrow lines + Three Eyes!
	var sec = Data.get_dialogue_section("0-2")
	var lines: Array = sec.get("lines", [])
	if lines.size() > 4:
		await dlg.play_lines(lines.slice(4))
	Game.record_three_eyes("prologue", Vector2(0.75, 0.18), 1.1)
	await dlg.show_message("語り", "見えないガラスの壁に ぶつかった。右上にある「とりのす」で 休んで夜にしてみよう。")


func run_ending_sequence() -> void:
	Game.in_event = true
	AudioManager.play_bgm("bgm_hakoniwa")
	await _show_cg("res://art/events/ev_hakoniwa_end.png", 2.8)
	await dlg.play_section("ending")
	await _show_cg("res://art/events/ev_eye.png", 2.2)

	# Staff roll with Page 6 of テスラニキせっき
	var credits = [
		{"type": "narration", "text": "籠の中の１羽のコマドリは　天上の怒りを"},
		{"type": "narration", "text": "一粒の砂には　世界があり"},
		{"type": "narration", "text": "―― テスラニキせっき　さいごのページ ――\nとりは いまも 籠の なかに いて、いかりも そこに ある。"},
		{"type": "narration", "text": "ひとつぶのすな～こまどりのいかり～\nおわり"},
	]
	await dlg.play_lines(credits)
	Game.record_three_eyes("ending_credits", Vector2(0.5, 0.5), 1.2)
	await get_tree().create_timer(1.4).timeout

	# True ending epilogue when all 12 tear babes are collected!
	if Game.get_babe_count() >= 12:
		await dlg.play_section("ending_true")

	Game.set_flag("game_cleared", true)
	Game.set_flag("final_done", true)
	Game.heal_party_full(false)
	if SaveManager:
		SaveManager.save_clear_meta()
		SaveManager.save_autosave()
	await dlg.show_message("", "クリア ありがとう！\n天の岸辺の 格子の向こうに、外伝マップ『砂粒のなかの世界』が 開かれた！\nレベル上限も Lv60 まで 解放され、このまま 続けて 探索できます。\n（タイトル画面の「つよくて はじめから（NG+）」も 解放されました）")

	var post_ans = await dlg.ask_choice("クリア後", "このまま 冒険を つづけますか？", ["このまま 探索をつづける（天の岸辺へ）", "タイトル画面へ もどる"])
	Game.in_event = false
	if post_ans == 1:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/title/title.tscn")
	else:
		Game.change_to_field("m40_shore", Vector2i(42, 11))


func _show_cg(path: String, dur: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var cl = CanvasLayer.new()
	cl.layer = 35
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1)
	cl.add_child(bg)
	var tr_rect = TextureRect.new()
	tr_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_rect.texture = Data.load_tex(path)
	cl.add_child(tr_rect)
	field.add_child(cl)
	var t = 0.0
	while t < dur:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 0.4 and Input.is_action_just_pressed("ok"):
			break
	cl.queue_free()


# =========================================================
# PORTALS & MAP TRANSITIONS
# =========================================================
func trigger_portal(obj: Dictionary) -> void:
	var ch: String = str(obj["ch"])
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var mid = Game.map_id

	match mid:
		"m10_meadow":
			if ch == "E" and x == 56 and y == 2:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m11_web", Vector2i(20, 38))
			elif ch == "E" and x == 3 and y == 18:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m12_windfarm", Vector2i(35, 45))
			elif ch == "H" and x == 30 and y == 17:
				if not Game.get_flag("ch1_boss_done"):
					return
				if await _confirm_chapter_boundary():
					AudioManager.play_se("se_portal")
					Game.hourglass_return_active = false
					Game.change_to_field("m20_dovecote_1f", Vector2i(6, 44), "2-1")
		"m11_web":
			if ch == "E" and x == 20 and y == 39:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(56, 3))
			elif ch == "D" and x == 27 and y == 3:
				if not Game.get_flag("ch1_boss_done"):
					AudioManager.play_se("se_cancel")
					await dlg.show_message("", "とびらは かたく とじている。")
		"m12_windfarm":
			if ch == "E" and x == 35 and y == 47:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(4, 18))
			elif ch == "E" and x == 67 and y == 25:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m13_greenhouse", Vector2i(5, 29))
		"m13_greenhouse":
			if ch == "E" and x == 3 and y == 29:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m12_windfarm", Vector2i(66, 25))
		"m20_dovecote_1f":
			if ch == "^" and x == 25 and y == 8:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(25, 9))
			elif ch == "h" and x == 24 and y == 30:
				if not Game.get_flag("ch2_koorogi_joined"):
					await _handle_namekuji_hole()
		"m20_dovecote_2f":
			if ch == "v" and x == 25 and y == 8:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_1f", Vector2i(25, 9))
			elif ch == "E" and x == 20 and y == 8:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m22_belltower", Vector2i(33, 47))
			elif ch == "v" and x == 44 and y == 46:
				if not Game.get_flag("ch2_tendo_event_done"):
					await dlg.show_message("なめくじ", "まだ ひろま（まんなかの おおべや）を とおっていない。もどって とおろう。ちり。")
					return
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell", Vector2i(20, 2))
			elif ch == "E" and x == 25 and y == 2:
				if not Game.get_flag("ch2_boss_done"):
					return
				if await _confirm_chapter_boundary():
					AudioManager.play_se("se_portal")
					Game.hourglass_return_active = false
					Game.change_to_field("m30_gate", Vector2i(15, 22), "3-1")
		"m22_belltower":
			if ch == "E" and x == 33 and y == 49:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(21, 8))
		"m21_hell":
			if ch == "^" and x == 20 and y == 1:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(44, 45))
			elif ch == "D" and x == 6 and y == 32:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell_cockpit", Vector2i(7, 10))
			elif ch == "D" and x == 12 and y == 26:
				if Game.is_carrying_soul_lamp:
					AudioManager.play_se("se_portal")
					Game.change_to_field("m21_hell_under", Vector2i(4, 1))
		"m21_hell_under":
			if ch == "^" and x == 4 and y == 0:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell", Vector2i(12, 25))
		"m21_hell_cockpit":
			if ch == "E" and x == 7 and y == 11:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell", Vector2i(6, 33))
		"m30_gate":
			if ch == "E" and x == 29 and y == 6:
				if not Game.get_flag("ch3_kami_joined"):
					await dlg.show_message("", "門の そばの 迷子に はなしかけて みよう。")
					return
				AudioManager.play_se("se_portal")
				Game.change_to_field("m31_corridor", Vector2i(2, 15))
		"m31_corridor":
			if ch == "E" and x == 1 and y == 15:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m30_gate", Vector2i(28, 6))
			elif ch == "E" and x == 15 and y == 12:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m33_observatory", Vector2i(36, 45))
			elif ch == "E" and x == 69 and y == 15:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m32_throne", Vector2i(1, 12))
		"m33_observatory":
			if ch == "E" and x == 36 and y == 47:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m31_corridor", Vector2i(15, 13))
		"m32_throne":
			if ch == "E" and x == 0 and y == 12:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m31_corridor", Vector2i(68, 15))
			elif ch == "E" and x == 12 and y == 2:
				if not Game.get_flag("ch3_boss_done"):
					return
				if await _confirm_chapter_boundary():
					AudioManager.play_se("se_portal")
					Game.hourglass_return_active = false
					Game.change_to_field("m40_shore", Vector2i(2, 14), "4-1")
		"m40_shore":
			if ch == "E" and x == 6 and y == 14:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m41_lighthouse", Vector2i(32, 45))
		"m41_lighthouse":
			if ch == "E" and x == 32 and y == 47:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m40_shore", Vector2i(7, 14))
			elif ch == "E" and x == 67 and y == 24:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m42_sunken_choir", Vector2i(6, 25))
		"m42_sunken_choir":
			if ch == "E" and x == 4 and y == 25:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m41_lighthouse", Vector2i(66, 24))
			elif ch == "E" and x == 67 and y == 25:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m43_cage_rim", Vector2i(7, 24))
		"m43_cage_rim":
			if ch == "E" and x == 5 and y == 24:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m42_sunken_choir", Vector2i(66, 25))
		"m60_sunanosoko":
			if ch == "E" and x == 20 and y == 28:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m40_shore", Vector2i(44, 3))
		"m70_kouhaku":
			if ch == "E" and x == 17 and y == 22:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(26, 20))


func _confirm_chapter_boundary() -> bool:
	var ans = await dlg.ask_choice("", "つぎの 章へ すすむ？（とりのす から いつでも まえのマップへ もどれます）", ["いく", "まだ"])
	return ans == 0


# =========================================================
# STEP-ON TILE EVENTS ('l')
# =========================================================
func can_trigger_tile_event(obj: Dictionary) -> bool:
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var mid = Game.map_id
	if mid == "m10_meadow" and x == 54 and y == 20:
		return Game.is_night and not Game.get_flag("sub_nojika_done") and not Game.get_flag("s3_hoof_seen")
	elif mid == "m20_dovecote_1f" and x == 32 and y == 26:
		return bool(Game.get_flag("ch2_koorogi_joined")) and not bool(Game.get_flag("ev_2_2b_seen"))
	elif mid == "m20_dovecote_1f" and x == 24 and y == 40:
		return not bool(Game.get_flag("hare_seen_m20"))
	elif mid == "m20_dovecote_2f" and x == 25 and y == 25:
		return not bool(Game.get_flag("ch2_tendo_event_done"))
	elif mid == "m21_hell" and x == 34 and y == 6:
		return bool(Game.get_flag("s6_started")) and not bool(Game.get_flag("s6_has_handle"))
	elif mid == "m21_hell_cockpit" and x == 7 and y == 5:
		return true
	elif mid == "m30_gate" and x == 15 and y == 8:
		return not bool(Game.get_flag("hare_seen_m30"))
	elif mid == "m31_corridor" and x == 35 and y == 19:
		return not bool(Game.get_flag("eq_byoutekizettai"))
	return false


func trigger_tile_event(obj: Dictionary) -> void:
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var mid = Game.map_id

	if mid == "m10_meadow" and x == 54 and y == 20:
		# S3 Wild Deer's wandering path (night only)
		if Game.is_night and not Game.get_flag("sub_nojika_done") and not Game.get_flag("s3_hoof_seen"):
			Game.start_subevent("sub_nojika_done")
			Game.set_flag("s3_hoof_seen", true)
			await dlg.show_message("", "夜の 草原に ひづめの あとが つづいている。草原を 三度 めぐった さきに、だれかが ねむって いる……。")
	elif mid == "m20_dovecote_1f" and x == 32 and y == 26:
		if Game.get_flag("ch2_koorogi_joined") and not Game.get_flag("ev_2_2b_seen"):
			Game.set_flag("ev_2_2b_seen", true)
			await dlg.play_section("2-2b")
	elif mid == "m20_dovecote_1f" and x == 24 and y == 40:
		if not Game.get_flag("hare_seen_m20"):
			Game.set_flag("hare_seen_m20", true)
			await dlg.show_message("", "（野ウサギが まっしぐらに かけぬけて いった。なにかから にげて いるようだ。）")
	elif mid == "m20_dovecote_2f" and x == 25 and y == 25:
		# 2-4 Scripted Tendo Event Battle!
		if not Game.get_flag("ch2_tendo_event_done"):
			Game.set_flag("ch2_tendo_event_done", true)
			await dlg.play_section("2-4", 0, 6)
			await field.start_battle(["e_hishimeki", "e_hishimeki", "e_hishimeki"], true, "tendo_event")
			Game.record_three_eyes("ch2_tendo", Vector2(0.24, 0.25), 1.0)
			await dlg.play_section("2-4", 6)
	elif mid == "m21_hell" and x == 34 and y == 6:
		# Dark alley with にくやのかげ for S6
		if Game.get_flag("s6_started") and not Game.get_flag("s6_has_handle"):
			await dlg.show_message("", "くらい とおりの おくから、にくやのかげが あらわれた！")
			await field.start_battle(["e_nikuya"], false, "")
	elif mid == "m21_hell_cockpit" and x == 7 and y == 5:
		await _handle_cockpit_ring()
	elif mid == "m30_gate" and x == 15 and y == 8:
		if not Game.get_flag("hare_seen_m30"):
			Game.set_flag("hare_seen_m30", true)
			await dlg.show_message("", "（野ウサギが 門の むこうの 道を かけぬけて いった。これが 3どめ だ。）")
	elif mid == "m31_corridor" and x == 35 and y == 19:
		# Straight line -> 概念「病的な絶対」
		if not Game.get_flag("eq_byoutekizettai"):
			var si: Dictionary = Data.dialogue.get("side_inspects", {}).get("病的な絶対", {})
			await dlg.play_lines(si.get("lines", []))
			Game.grant_equip("eq_byoutekizettai")
			await dlg.show_message("", "概念「病的な絶対」を てにいれた！")


# =========================================================
# COLLECTIBLES: SAND GRAINS ('s') & TEAR BABES ('m')
# =========================================================
func collect_sand_grain(obj: Dictionary) -> void:
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var fl = "sand_%s_%d_%d" % [Game.map_id, x, y]
	if Game.get_flag(fl):
		return
	Game.set_flag(fl, true)
	Game.unspent_sand_grains += 1
	AudioManager.play_se("se_sand_get")
	var tot = Game.get_sand_total_collected()
	var msg = "すなつぶを ひろった！（%d／20）\nメニューの「かたち」で 仲間の ちからを のばせる。" % tot
	if tot >= 20:
		msg += "\nひとつの つぶの なかに、はこにわが もうひとつ みえた。"
	await dlg.show_message("", msg)


func collect_babe_object(obj: Dictionary) -> void:
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var nm: String = str(obj.get("name", ""))
	var bflag = field._babe_flag_for(Game.map_id, nm, x, y)
	if Game.get_flag(bflag):
		return
	var cnt = Game.collect_babe(bflag)
	var hints = [
		"……はなの なかに、ちいさな かお……",
		"……いとの さき、そらが ぬわれて いる……",
		"……はとが ふるえて、したの へやが ゆれる……",
		"……ともしびを もてば、ゆかの われめが みえる……",
		"……もんの まえの いぬ、ぱんくずを まってる……",
		"……うたがうと、あしばが きえて しまう……",
		"……まなざしで みれば、かくされた みちが ある……",
		"……なみが ひく 20びょう だけ、すなが みえる……",
		"……かごは、ずっと ここに あった……",
		"……12にん そろえば、とびらが すこし あく……",
	]
	var whisper: String = hints[(cnt - 1) % hints.size()]
	var msg = "なみだのみどりごを みつけた！（%d／12）\nみどりごの ねごと：「%s」" % [cnt, whisper]
	if cnt == 6:
		msg += "\n概念「なみだ」を てにいれた！"
	await dlg.show_message("", msg)


# =========================================================
# OBJECT INTERACTION DISPATCHER (Z / Enter)
# =========================================================
func interact_object(obj: Dictionary) -> void:
	var ch: String = str(obj.get("ch", ""))
	var x: int = int(obj.get("x", 0))
	var y: int = int(obj.get("y", 0))
	var nm: String = str(obj.get("name", ""))

	match ch:
		"S":
			await _interact_torinosu(x, y)
		"y":
			await _interact_shop()
		"b":
			await _interact_book(x, y)
		"p":
			await _interact_poem(x, y)
		"k":
			await _interact_sign(x, y, nm)
		"n":
			await _interact_oddity(x, y, nm)
		"r":
			await _interact_treadmill(x, y)
		"c":
			await _interact_chest(x, y, nm)
		"F":
			await _interact_big_flower(x, y, nm)
		"i":
			await _interact_pickup_item(obj)
		"G":
			await _interact_gate(x, y, nm)
		"B":
			await _interact_boss(x, y, nm)
		"@":
			await _interact_npc(x, y, nm)
		"E", "D", "^", "v", "H", "h":
			await trigger_portal(obj)
		"T":
			await dlg.show_message("", "つみあがった 道具の 山が 道を ふさいで いる。畑の ひとに はなしかけて みよう。")


# =========================================================
# TORINOSU (RECOVERY, SAVE, PARTY TALKS, NIGHT TOGGLE, HOURGLASS RETURN)
# =========================================================
func _interact_torinosu(_x: int, _y: int) -> void:
	# Prologue m00 first torinosu triggers 0-2b night transition!
	if Game.map_id == "m00_hakoniwa" and not Game.get_flag("prologue_done"):
		if not Game.is_night:
			Game.is_night = true
			Game.heal_party_full(false)
			field.refresh_object_visibility()
			await dlg.play_section("0-2b")
			await dlg.show_message("語り", "夜になった。箱庭の まんなか付近へ もどってみよう。")
			await _ask_save_prompt()
			return

	# Torinosu hub menu: Rest / Fast Travel (return to earlier maps anytime!) / Boss Trials
	var dests: Array = Game.get_fast_travel_destinations()
	var can_trial = _build_torinosu_trials().size() > 0
	var opts: Array = ["やすむ・きおくする"]
	if dests.size() > 0:
		opts.append("べつの ばしょへ とぶ（章移動）")
	if can_trial:
		opts.append("とりのすの 試練（真ボス・再戦）")
	opts.append("やめる")

	var pick = await dlg.ask_choice("とりのす", "とりのす で なにを しますか？", opts)
	var chosen: String = str(opts[pick]) if pick >= 0 and pick < opts.size() else "やめる"
	if chosen == "やめる":
		return
	if chosen.begins_with("べつの ばしょ"):
		await _run_torinosu_fast_travel(dests)
		return
	if chosen.begins_with("とりのすの 試練"):
		await _run_torinosu_trials()
		return

	# m10 day/night toggle for S3 Wild Deer!
	if Game.map_id == "m10_meadow":
		var ans_t = await dlg.ask_choice("とりのす", "いつまで やすみますか？", ["よるまで やすむ", "あさまで やすむ", "やめる"])
		if ans_t == 2:
			return
		Game.is_night = (ans_t == 0)
		field.refresh_object_visibility()

	Game.heal_party_full(false)
	AudioManager.play_se("se_heal")
	await dlg.show_message("", "とりのすで はねを やすめた。いのちが もどった。……いかりは やすまない。")

	# Check once-only Torinosu party talks (7 talks in script.md)
	await _check_torinosu_party_talk()
	await _ask_save_prompt()


func _run_torinosu_fast_travel(dests: Array) -> void:
	# Paginate cleanly if >5 destinations (max 5 per page + next/back)
	var page = 0
	var per_page = 5
	while true:
		var start_i = page * per_page
		var end_i = mini(start_i + per_page, dests.size())
		var labels: Array = []
		var slice: Array = []
		for i in range(start_i, end_i):
			labels.append(str(dests[i]["label"]))
			slice.append(dests[i])
		if end_i < dests.size():
			labels.append("つぎの ページへ ▶")
		if page > 0:
			labels.append("◀ まえの ページへ")
		labels.append("やめる")
		var ans = await dlg.ask_choice("とりのす・マップ移動", "どこへ とびますか？（まえの章にも いつでも もどれます）", labels)
		var picked_txt: String = str(labels[ans]) if ans >= 0 and ans < labels.size() else "やめる"
		if picked_txt == "やめる":
			return
		if picked_txt.begins_with("つぎの"):
			page += 1
			continue
		if picked_txt.begins_with("◀"):
			page -= 1
			continue
		var target: Dictionary = slice[ans]
		AudioManager.play_se("se_portal")
		Game.hourglass_return_active = false
		Game.change_to_field(str(target["map"]), target["pos"])
		return


func _has_defeated_boss(boss_id: String, flag_name: String = "") -> bool:
	if flag_name != "" and bool(Game.get_flag(flag_name)):
		return true
	return bool(Game.zukan_enemies_defeated.get(boss_id, false))


func _build_torinosu_trials() -> Array:
	var trials: Array = []
	var defs: Array = [
		{"id": "trial_kantokukan", "boss": "b_kantokukan", "name": "真・鞭を持つ監督官", "flag": "ch1_boss_done", "biro": 120, "sand": true},
		{"id": "trial_koutei", "boss": "b_koutei", "name": "真・月桂冠の皇帝", "flag": "ch2_boss_done", "biro": 180, "sand": true},
		{"id": "trial_utagau", "boss": "b_utagau", "name": "真・疑う者", "flag": "ch3_boss_done", "biro": 240, "sand": true},
		{"id": "trial_yaldabaoth", "boss": "b_yaldabaoth", "name": "真・ヤルダバオト", "flag": "ch4_boss_done", "biro": 350, "sand": true, "extra_unlock": bool(Game.get_flag("ch3_boss_done")) or Game.chapter >= 4},
		{"id": "trial_kinnokezume", "boss": "b_kinnokezume", "name": "真・金の蹴爪", "flag": "sub_toukei_done", "biro": 200, "sand": true},
		{"id": "trial_shusendo", "boss": "b_shusendo", "name": "真・守銭奴のふくろ", "flag": "sub_shusendo_done", "biro": 320, "sand": true},
		{"id": "trial_tenbin", "boss": "b_tenbin", "name": "真・記憶を量る天秤", "flag": "post_tenbin_done", "biro": 450, "sand": true},
		{"id": "trial_archetype", "boss": "b_archetype", "name": "真・名もなき製作者の影", "flag": "post_archetype_done", "biro": 1000, "sand": false},
		{"id": "trial_windfarm", "boss": "b_windfarm", "name": "真・風を紡ぐ巨車輪", "flag": "sub_opt_windfarm_done", "biro": 140, "sand": true},
		{"id": "trial_greenhouse", "boss": "b_greenhouse", "name": "真・枯れぬ温室の女王", "flag": "sub_opt_greenhouse_done", "biro": 160, "sand": true},
		{"id": "trial_belltower", "boss": "b_belltower", "name": "真・舌なき大鐘の守人", "flag": "sub_opt_belltower_done", "biro": 220, "sand": true},
		{"id": "trial_observatory", "boss": "b_observatory", "name": "真・逆天の星読み師", "flag": "sub_opt_observatory_done", "biro": 260, "sand": true},
		{"id": "trial_lighthouse", "boss": "b_lighthouse", "name": "真・果ての黒灯守", "flag": "sub_opt_lighthouse_done", "biro": 320, "sand": true},
		{"id": "trial_sunken_choir", "boss": "b_sunken_choir", "name": "真・沈んだ聖歌隊の長", "flag": "sub_opt_sunken_choir_done", "biro": 360, "sand": true},
	]
	for d in defs:
		var unlocked: bool = _has_defeated_boss(str(d["boss"]), str(d["flag"])) or bool(d.get("extra_unlock", false))
		if unlocked:
			var cleared_mark: String = " ★済" if Game.get_flag(str(d["id"])) else ""
			trials.append({
				"id": str(d["id"]),
				"enemies": [str(d["boss"])],
				"label": str(d["name"]) + cleared_mark,
				"reward_biro": int(d["biro"]),
				"sand": bool(d["sand"]),
			})
	if Game.get_flag("ch1_boss_done") and Game.get_flag("ch2_boss_done") and Game.get_flag("ch3_boss_done"):
		var cr = " ★済" if Game.get_flag("trial_boss_rush") else ""
		trials.append({"id": "trial_boss_rush", "enemies": ["rush"], "label": "四つの手の連戦（ボスラッシュ）" + cr, "reward_biro": 500, "sand": false})
	return trials


func _run_torinosu_trials() -> void:
	var trials: Array = _build_torinosu_trials()
	if trials.is_empty():
		await dlg.show_message("とりのすの 試練", "まだ 再戦できる ボスは いないようだ。")
		return

	var page: int = 0
	var per_page: int = 5
	var trial_pick: Dictionary = {}
	while true:
		var start_i: int = page * per_page
		var end_i: int = mini(start_i + per_page, trials.size())
		var labels: Array = []
		var slice: Array = []
		for i in range(start_i, end_i):
			labels.append(str(trials[i]["label"]))
			slice.append(trials[i])
		if end_i < trials.size():
			labels.append("つぎの ページへ ▶")
		if page > 0:
			labels.append("◀ まえの ページへ")
		labels.append("やめる")
		var total_pages: int = int(ceil(float(trials.size()) / float(per_page)))
		var prompt: String = "再戦する ボスを えらんでください（%d／%dページ・負けても全回復で もどれます）" % [page + 1, maxi(1, total_pages)]
		var ans = await dlg.ask_choice("とりのすの 試練", prompt, labels)
		var picked_txt: String = str(labels[ans]) if ans >= 0 and ans < labels.size() else "やめる"
		if picked_txt == "やめる":
			return
		if picked_txt.begins_with("つぎの"):
			page += 1
			continue
		if picked_txt.begins_with("◀"):
			page -= 1
			continue
		trial_pick = slice[ans]
		break

	Game.heal_party_full(false)

	if trial_pick["id"] == "trial_boss_rush":
		var rush_list = [["b_kantokukan", "第1戦：真・鞭を持つ監督官"], ["b_koutei", "第2戦：真・月桂冠の皇帝"], ["b_utagau", "第3戦：真・疑う者"], ["b_yaldabaoth", "最終戦：真・ヤルダバオト"]]
		for stage in rush_list:
			await dlg.show_message("とりのすの 試練", "%s が あらわれた！" % stage[1])
			var rres = await field.start_battle([stage[0]], true, "trial_boss")
			if rres.get("result") != "victory":
				Game.heal_party_full(false)
				await dlg.show_message("とりのすの 試練", "試練は 途中で おわった。はねを やすめて また 挑もう。")
				return
			# Partial heal between boss rush rounds
			for m in Game.party:
				var mhp = Game.get_member_stats(m)["max_hp"]
				m["hp"] = mini(mhp, int(m["hp"]) + int(round(float(mhp) * 0.45)))
		var first_r = not bool(Game.get_flag("trial_boss_rush"))
		Game.set_flag("trial_boss_rush", true)
		Game.birobiro += 500
		var msg = "四つの手の連戦 を すべて 制覇した！\nびろびろ 500まい を てにいれた！"
		if first_r:
			Game.grant_equip("eq_komadori_crown")
			msg += "\n初回制覇ほうしゅう：秘蔵の概念「こまどりの王冠」を てにいれた！"
		await dlg.show_message("とりのすの 試練", msg)
		return

	var res = await field.start_battle(trial_pick["enemies"], true, "trial_boss")
	if res.get("result") == "victory":
		var first_clear = not bool(Game.get_flag(trial_pick["id"]))
		Game.set_flag(trial_pick["id"], true)
		var b_gain: int = int(trial_pick["reward_biro"])
		Game.birobiro += b_gain
		var msg2 = "%s を うちたおした！\nびろびろ %dまい を てにいれた！" % [str(trial_pick["label"]).split(" ★")[0], b_gain]
		if first_clear and bool(trial_pick["sand"]):
			Game.unspent_sand_grains += 1
			msg2 += "\n初回クリアほうしゅう：すなつぶ を 1つ てにいれた！"
		await dlg.show_message("とりのすの 試練", msg2)
	else:
		Game.heal_party_full(false)
		await dlg.show_message("とりのすの 試練", "試練に やぶれたが、とりのすの あたたかさで いのちが もどった。")


func _ask_save_prompt() -> void:
	var ans = await dlg.ask_choice("", "きおくしますか？", ["はい", "いいえ"])
	if ans == 0:
		# Open save UI directly via main menu save tab or quick slot selector
		var slot_labels = []
		for s in [1, 2, 3]:
			var meta = SaveManager.load_slot_meta(s)
			if meta.is_empty():
				slot_labels.append("きおく %d：あき" % s)
			else:
				slot_labels.append("きおく %d：%s（%s Lv%d）" % [s, meta["hero_name"], SaveManager.get_map_display_name(meta["map_id"]), meta["lv"]])
		slot_labels.append("やめる")
		var pick = await dlg.ask_choice("きおく", "どの きおくに のこしますか？", slot_labels)
		if pick >= 0 and pick < 3:
			SaveManager.save_slot(pick + 1)
			await dlg.show_message("", "きおくした。")


func _check_torinosu_party_talk() -> void:
	var talks: Array = Data.dialogue.get("torinosu_talks", [])
	var talk_rules = {
		"畑のことば": Game.map_id == "m10_meadow" and Game.has_party_member("rou"),
		"糸のゆめ": Game.map_id == "m11_web" and Game.has_party_member("rou") and not Game.get_flag("ch1_boss_done"),
		"コオロギの証明": (Game.map_id == "m20_dovecote_1f" or Game.map_id == "m20_dovecote_2f") and Game.has_party_member("koorogi"),
		"灯のしたで": Game.map_id == "m21_hell" and Game.has_party_member("koorogi"),
		"かみのて": Game.map_id == "m30_gate" and Game.has_party_member("kami"),
		"ひるとよるのさかい": Game.map_id == "m31_corridor" and Game.has_party_member("kami"),
		"はまのおと": Game.map_id == "m40_shore" and Game.has_party_member("kami"),
	}
	for t in talks:
		var tid: String = str(t["id"])
		var fl = "talk_torinosu_" + tid
		if talk_rules.get(tid, false) and not Game.get_flag(fl):
			Game.set_flag(fl, true)
			await dlg.play_lines(t.get("lines", []))
			return


# =========================================================
# SHOP, WILD DEER, BOOKS, POEMS, SIGNS, CHESTS, TREADMILLS, ODDITIES
# =========================================================
func _interact_shop() -> void:
	Game.record_npc_met("ガラガラヘビ")
	if not Game.get_flag("shop_intro_seen"):
		Game.set_flag("shop_intro_seen", true)
		await dlg.play_section("1-3")
	elif Game.get_flag("hebinameji_got") and not Game.get_flag("shop_hebiiri_commented"):
		Game.set_flag("shop_hebiiri_commented", true)
		await dlg.show_message("ガラガラヘビ", "……その びろびろ。いとこの においが します。とっておきなさい。うちでは うけとれません。")
	elif int(Game.get_flag("nonsense_odd_19_count", 0)) >= 1 and not Game.get_flag("shop_hebinameji_commented"):
		Game.set_flag("shop_hebinameji_commented", true)
		await dlg.show_message("ガラガラヘビ", "……いとこが、おせわに なって います。")
	await field.open_shop()


func interact_wild_deer() -> void:
	Game.record_npc_met("さまよう野鹿")
	Game.heal_party_full(true)
	AudioManager.play_se("se_heal")
	await dlg.show_message("さまよう野鹿", "（人間の めを した 野鹿が、しずかに こべを たれた。むれの いのちと 糸が みたされた。）")


func _interact_book(x: int, y: int) -> void:
	var b = Data.get_book_at(Game.map_id, x, y)
	if b.is_empty():
		return
	await field.open_book(str(b["id"]))


func _interact_poem(x: int, y: int) -> void:
	var p = Data.get_poem_at(Game.map_id, x, y)
	if p.is_empty():
		return
	var pid: String = str(p["id"])
	var is_new = not Game.get_flag(pid)
	if is_new:
		Game.set_flag(pid, true)
	var txt = "%s\n（%s）" % [str(p["ja"]), str(p["en"])]
	if is_new:
		txt += "\nよげんのしょに 一行 ふえた。（%d／%d）" % [Game.get_poem_count(), Data.poem_lines_list.size()]
	await dlg.show_message("詩句", txt)


func _interact_sign(x: int, y: int, nm: String) -> void:
	# 39th sign in m00 (Chapter 4 only when all 38 read)
	if Game.map_id == "m00_hakoniwa" and x == 9 and y == 2:
		await dlg.show_message("39枚目の看板", str(Data.sign_39.get("text", "どれにも いみは なかった")))
		return
	# S13 Lost child notice board in m30 after Kami joins!
	if Game.map_id == "m30_gate" and nm.contains("まいご") and Game.get_flag("ch3_kami_joined") and not Game.get_flag("sub_maigo_done"):
		await _run_subevent_s13()
		return
	if Game.map_id == "m60_sunanosoko":
		await dlg.show_message("古びた石碑「設計図の余白」", "『完璧な世界は、まだ紙の上にしかない。歪んだ砂粒はすべて、ここへ沈めて書き直す。――最初の作り手』\n下の方に、小さな文字で 書き足されている。\n『それでも わたしは、赤い胸の 鳥を 消せなかった。』")
		return
	if Game.map_id == "m70_kouhaku":
		if nm.contains("紅組"):
			var red_ans = await dlg.ask_choice("紅組のからっぽの席（０人）", "紅組の 席には、だれも いない。０人である。\n真っ赤な 椅子の まえに、使われていない マイクが ぽつんと 立っている。", ["紅組に 飛び入り参加して 歌う！", "そっとしておく"])
			if red_ans == 0:
				var red_lines = [
					{"type": "narration", "text": "%s は 紅組の マイクの前に 飛び乗り、赤い胸を 張って 声高らかに 歌いあげた！" % Game.hero_name},
					{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "なっ……なんと！！ 紅組が ０人から １羽に 増えただと！？ わしの「無」という テーゼが 崩壊してしまうではないか！！"},
					{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "２．０１　鳥が 紅組から 歌うことは、論理空間において 可能である。……悪くない 声だ。"},
					{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "ええい、これもまた 歴史の狡知（こうち）か……！ 特別参加賞を やろう！"},
				]
				await dlg.play_lines(red_lines)
				var first_red = not bool(Game.get_flag("kouhaku_red_sung"))
				Game.set_flag("kouhaku_red_sung", true)
				Game.heal_party_full(false)
				AudioManager.play_se("se_heal")
				if first_red:
					Game.birobiro += 150
					await dlg.show_message("", "紅組・特別参加賞として びろびろ 150まい を てにいれた！\nむれの いのちが 全回復した！")
				else:
					await dlg.show_message("", "客席から まばらだが あたたかい 拍手が おくられた。むれの いのちが 全回復した！")
		elif nm.contains("視聴率"):
			var r_cnt = "１羽（飛び入り）" if Game.get_flag("kouhaku_red_sung") else "０人"
			var k_vote = str(Game.get_flag("kouhaku_kant_vote", "未投票"))
			var g_clr = "鎮静化済み" if Game.get_flag("kouhaku_encore_done") else "客席を徘徊中"
			await dlg.show_message("視聴率ボード", "【紅白歌合戦 リアルタイム中継】\n・世帯視聴率：0.0%（ただし絶対精神が全編視聴中）\n・紅組出場者：%s ／ 白組出場者：１人\n・審査員カントの票：%s\n・共産主義という幽霊：%s" % [r_cnt, k_vote, g_clr])
		else:
			await dlg.show_message("紅白歌合戦プログラム", "【第∞回 紅白歌合戦 プログラム】\n・総合司会：ゲオルク・ヴィルヘルム・フリードリヒ・ヘーゲル\n・紅組出場者：なし（０名）\n・白組出場者：ルートヴィヒ・ウィトゲンシュタイン（１名）\n・特別審査員：イマヌエル・カント\n※客席には ときどき「共産主義という幽霊」が 徘徊します。ご注意ください。")
		return
	if Game.map_id in ["m12_windfarm", "m13_greenhouse", "m22_belltower", "m33_observatory", "m41_lighthouse", "m42_sunken_choir", "m43_cage_rim"]:
		var sign_texts = {
			"看板「風車のまわりかた」": "『風車は 風を受けるために 回るのではない。空の紙が めくれないように 回しているのだ。』",
			"看板「羽根のかぞえかた」": "『いち、に、さん、し……五枚目は いつも どこかに 飛んでいってしまう。』",
			"看板「かざむき注意」": "『北から 吹いた 風は、南へ 行くまえに たいてい 迷子になる。』",
			"看板「落ちたねじの行方」": "『落ちてきた ねじを 拾ったら、そのまま ポケットに 入れて 忘れること。』",
			"看板「造花の育てかた」": "『水は やっては ならない。代わりに きれいな 絵の具と 嘘を 少し 混ぜること。』",
			"看板「湿度のきまり」": "『ガラスが 曇るくらいが ちょうどよい。外が 見えなければ 誰も 逃げない。』",
			"看板「ガラスを叩かないで」": "『ガラスを 叩くと、なかではなく 外のほうが 割れることが あります。』",
			"看板「温室の温度計」": "『目盛りが「きのうの 夕方」を 指したまま 動かない。』",
			"看板「鐘のない鐘楼」": "『皇帝の 命令により、鐘の舌は すべて 取り外された。静かな 鳩舎こそ 美しい。』",
			"看板「皇帝の布告」": "『許可なく 羽ばたくことを 禁ず。――月桂冠の皇帝』",
			"看板「歯車の油さし当番」": "『月曜：鳩A　火曜：鳩B　水曜：全員 ぎゅうぎゅうで 動けず中止。』",
			"看板「てっぺんの眺め」": "『ここから 見ると、地獄も 天国も 同じ 屋根の下に 見える。』",
			"看板「星座の記録」": "『昨夜、また ひとつ 星座が「本当に そこにあるのか？」と 疑われて 消えた。』",
			"看板「望遠鏡の注意書き」": "『のぞき込む ときは、向こうからも のぞき込まれていると 思え。』",
			"看板「西のレンズ庫」": "『遠くが 近く 見える レンズは 売り切れ。近くが 遠く 見える レンズのみ 在庫あり。』",
			"看板「瞬きの回数」": "『三回 まばたき するあいだに、星が 二つ 減りました。』",
			"看板「灯台の日誌」": "『三百日め。海から 打ち寄せる 声が、今日は すべて コマドリの 鳴き声に 聞こえた。』",
			"看板「引き潮のしらせ」": "『潮が 引いても、沈んだ 歌までは 乾かない。』",
			"看板「漂流物おきば」": "『持ち主の いない ため息は、ここへ 並べて 干してあります。』",
			"看板「灯台のレンズ」": "『光は まわる。けれど 照らしているのは 海ではなく、檻の 影だ。』",
			"看板「譜面台のメモ」": "『休符の ところでは、波の 音だけを 聴くこと。』",
			"看板「潮に濡れた讃美歌」": "『インクが にじんで 読めないが、最後の 行だけ「ひかり」と 残っている。』",
			"看板「沈んだ座席表」": "『前列は すべて 満席（ただし 潮が 満ちたため 全員 魚になった）。』",
			"看板「東の鉄格子へ」": "『このさき、世界の ふち。帽子が 飛ばされないよう ご注意。』",
			"看板「格子の太さ」": "『見上げれば 空、見下ろせば 海。その 境目に 鉄の 柱が 立っている。』",
			"看板「外側の風のにおい」": "『鉄格子の むこうから、ほんの すこしだけ 紙ではない 草の においが する。』",
			"看板「いちばん高い止まり木」": "『ここに 止まると、箱庭の 蓋を 閉めた 手の ひらが 見えるらしい。』",
			"看板「世界のへり」": "『このさき 書きかけ。足元の 白紙に ご注意ください。』",
		}
		await dlg.show_message(nm, str(sign_texts.get(nm, nm)))
		return
	var s = Data.get_sign_at(Game.map_id, x, y)
	if not s.is_empty():
		Game.set_flag("sign_" + str(s["id"]), true)
		await dlg.show_message("看板", str(s.get("text", "")))
	else:
		await dlg.show_message("看板", nm)


func _interact_oddity(x: int, y: int, nm: String) -> void:
	if Game.map_id == "m00_hakoniwa" and nm.contains("ふうせん"):
		var prev_ev: bool = Game.in_event
		Game.in_event = true
		Game.release_all_movement_inputs()
		Game.state_changed.emit()
		AudioManager.play_se("se_oddity")
		await dlg.show_message("メタいふうせん", "これはえんどこんてんつだよ。")
		Game.in_event = true
		Game.release_all_movement_inputs()
		Game.state_changed.emit()
		var pop_script: Script = load("res://scripts/ui/password_popup.gd")
		var entered: String = ""
		if pop_script != null:
			var pop: CanvasLayer = pop_script.new()
			field.add_child(pop)
			entered = await pop.done
			if is_instance_valid(pop):
				pop.queue_free()
		if entered == "":
			Game.in_event = prev_ev
			Game.state_changed.emit()
			return
		if entered == "1878":
			var is_new_eq: bool = Game.grant_equip("eq_super_trotsky_pickaxe")
			AudioManager.play_se("se_levelup")
			if is_new_eq:
				await dlg.show_message("メタいふうせん", "カチリ、と 異質な 音が 鳴り、ふうせんから 眩い 光が こぼれた！\n★ 秘蔵の概念『スーパートロツキーピッケル』（くちばし+2500・きざし+100）を 手に入れた！")
			else:
				await dlg.show_message("メタいふうせん", "『スーパートロツキーピッケル』は すでに 手に入れているよ。\n（メニューの「概念」から そうび できます）")
		elif entered == "1776":
			var next_dbg: bool = not bool(Game.settings.get("debug_mode", false))
			Game.settings["debug_mode"] = next_dbg
			if not next_dbg:
				Game.settings["debug_no_encounter"] = false
			SaveManager.save_settings()
			AudioManager.play_se("se_levelup" if next_dbg else "se_cancel")
			if next_dbg:
				await dlg.show_message("メタいふうせん", "★ デバッグモードが 有効になりました！\nメニューの「ことわり」→「★ デバッグメニュー」から、エンカウント切替・レベル変更・ストーリー進行度変更・全解放などが つかえます。")
			else:
				await dlg.show_message("メタいふうせん", "デバッグモードを OFF に しました。")
		else:
			AudioManager.play_se("se_cancel")
			await dlg.show_message("メタいふうせん", "『%s』……ふうせんは すこし ゆれただけで、なにも おきなかった。" % entered)
		Game.in_event = prev_ev
		Game.state_changed.emit()
		return

	AudioManager.play_se("se_oddity")
	# Special mirror for 欲望 in m31 (50, 19)
	if Game.map_id == "m31_corridor" and x == 50 and y == 19:
		var m_cnt = int(Game.get_flag("mirror_yokubou_count", 0)) + 1
		Game.set_flag("mirror_yokubou_count", m_cnt)
		if m_cnt == 1:
			await dlg.show_message("", "（姿見に%sが うつっている。すこし ほしそうな かおを している）" % Game.hero_name)
		elif m_cnt == 2:
			await dlg.show_message("", "（うつった%sは、もっと ほしそうな かおを している。なにが ほしいのかは、かがみの おくにも うつっていない）" % Game.hero_name)
		elif m_cnt == 3 and not Game.get_flag("eq_yokubou"):
			Game.grant_equip("eq_yokubou")
			await dlg.show_message("", "（うつった%sが、さきに はねを のばして くる。なにかを わたされた）\n概念「欲望」を てにいれた！" % Game.hero_name)
		else:
			await dlg.show_message("", "（かがみの なかは もう からっぽだ。）")
		return

	var o = Data.get_oddity_at(Game.map_id, x, y)
	if o.is_empty():
		# Fallback match by name (e.g., shifted Mohemohe)
		for cand in Data.oddities_list:
			if cand["map"] == Game.map_id and nm.contains(cand["name"]):
				o = cand
				break
	if o.is_empty():
		var extra_oddities = {
			"ひだりまきの つむじかぜ": "（その場から いっぽも 動かず、ずっと 左回りに まわり続けている 小さな つむじ風だ。なかから 鉛筆削りの においが する。）",
			"空のネジ山": "（地面に 巨大な 真鍮の ネジ穴が ぽつんと 埋まっている。のぞき込むと、かすかに 誰かの いびきが 聞こえた。）",
			"羽根のない風見鶏": "（胴体だけの 風見鶏が、風の ない 方向を じっと 指している。嘴の さきに 紙切れが 挟まっているが、白紙だ。）",
			"水滴だけの鉢植え": "（土も 花も ない 植木鉢に、透明な 水滴だけが 茎のように まっすぐ 立っている。触れると ぬるい。）",
			"曇った体温計": "（巨大な ガラスの 体温計が 地面に 刺さっている。水銀の かわりに、小さな 造花の 花びらが 上下している。）",
			"造花の種袋（中身はボタン）": "（『よく 咲く 造花の たね』と 書かれた 袋。なかを のぞくと、色の 違う プラスチックの ボタンが 七つ 入っていた。）",
			"舌のない巨大な鐘": "（舌を 抜かれた 巨大な 鉄の 鐘。耳を 当てると、まだ 鳴らされていない 百年ぶんの 鐘の 音が、静かに 渋滞している。）",
			"ふるえる振子": "（時計の ない 振子だけが、空中で ぶるぶる 震えている。左右に 揺れるのでは なく、ただ 怖がって 震えている。）",
			"鳩の羽でできた時計の針": "（長針も 短針も 鳩の 羽で できた 時計の 残骸。いつも『せまい時 せまい分』を 指している。）",
			"まばたきする天球儀": "（真鍮の 天球儀が、こちらが 見るたび ぱちくりと まばたき する。目を そらすと ほっとしたように 回転を 始める。）",
			"欠けた十三番目の星": "（床に 落ちた ガラスの 星。角が 十三本 あり、数え終わる ころには 最初の 角を 忘れてしまう。）",
			"裏返った望遠鏡の筒": "（のぞき込むと、遠くの 星ではなく、いま 自分の 背中の うしろに ある 景色が 逆さまに 映っていた。）",
			"濡れないマッチ箱": "（波しぶきの なかに 転がっているのに、擦れば いつでも 点きそうな マッチ箱。ラベルには『一時間だけ 燃える火』と ある。）",
			"声の詰まったガラス瓶": "（コルク栓の された ガラス瓶。振ると なかから、見知らぬ 誰かの「おはよう」と「さようなら」が 同時に 鳴った。）",
			"塩で固まった羅針盤": "（真っ白な 塩の 結晶に 閉じ込められた 羅針盤。針は 北ではなく、まっすぐ 真上を 指して 固まっている。）",
			"水没したパイプオルガン": "（半分 水に 沈んだ パイプオルガン。波が 打ち寄せるたび、低い 和音が ひとりで ぼおんと 鳴る。）",
			"泡を吐くメトロノーム": "（水たまりに 沈んだ メトロノームが、ぷく、ぷく、と 正確な 拍子で 泡を 吐き続けている。）",
			"休符だけの楽譜台": "（濡れた 楽譜台の 上に、休符しか 書かれていない 楽譜が 開かれている。めくっても めくっても 休符だけだ。）",
			"外側の風が鳴る空き瓶": "（鉄格子の そばに 置かれた 空き瓶。口に 耳を 近づけると、紙の 草ではない 本物の 草原の 風の 音が した。）",
			"曲がった鉄格子の切れ端": "（ほんの 数ミリだけ 誰かが 内側から こじ開けようとした 跡の ある 鉄格子の 破片。まだ ほんのり 温かい。）",
			"紙じゃない草の押し花": "（本に 挟まれていた らしい、見覚えの ない 緑色の 草。紙の においは せず、ちぎれた 切り口から ほんとうの 青臭さが する。）",
		}
		var extra_odd_icons = {
			"ひだりまきの つむじかぜ": "odd_x01",
			"空のネジ山": "odd_x02",
			"羽根のない風見鶏": "odd_x03",
			"水滴だけの鉢植え": "odd_x04",
			"曇った体温計": "odd_x05",
			"造花の種袋（中身はボタン）": "odd_x06",
			"舌のない巨大な鐘": "odd_x07",
			"ふるえる振子": "odd_x08",
			"鳩の羽でできた時計の針": "odd_x09",
			"まばたきする天球儀": "odd_x10",
			"欠けた十三番目の星": "odd_x11",
			"裏返った望遠鏡の筒": "odd_x12",
			"濡れないマッチ箱": "odd_x13",
			"声の詰まったガラス瓶": "odd_x14",
			"塩で固まった羅針盤": "odd_x15",
			"水没したパイプオルガン": "odd_x16",
			"泡を吐くメトロノーム": "odd_x17",
			"休符だけの楽譜台": "odd_x18",
			"外側の風が鳴る空き瓶": "odd_x19",
			"曲がった鉄格子の切れ端": "odd_x20",
			"紙じゃない草の押し花": "odd_x21",
		}
		if extra_oddities.has(nm):
			var ex_port = "res://art/oddities/%s.png" % str(extra_odd_icons.get(nm, "odd_x01"))
			await dlg.show_message(nm, str(extra_oddities[nm]), ex_port)
		else:
			await dlg.show_message("", nm)
		return

	var cflag: String = str(o.get("count_flag", "nonsense_" + o["id"] + "_count"))
	var cnt = int(Game.get_flag(cflag, 0)) + 1
	Game.set_flag(cflag, cnt)
	var oport = "res://art/oddities/%s.png" % str(o["id"])

	# Special multi-stage oddities from script.md
	if o["id"] == "odd_16": # 声峨
		if cnt == 1:
			await dlg.show_message(o["name"], str(o["text_1"]), oport)
		elif Game.get_flag("ch3_boss_done"):
			await dlg.show_message(o["name"], "せきばらいは きこえない。てっぺんまで のぼれた。てっぺんには なにも ない。", oport)
		else:
			await dlg.show_message(o["name"], str(o["text_2_on"]), oport)
		await _check_oddity_milestones(cnt)
		return

	if o["id"] == "odd_17": # さかさのかみ (7 stages)
		var stages: Array = [
			"さかさのかみ。てんじょうから あしで ぶらさがって、ないている。なみだは うえへ おちていく。",
			"さかさのかみは、まえより もっと ないている。",
			"さかさのかみは、もっと もっと ないている。てんじょうに、なみだの しみが ひろがる。",
			"さかさのかみは、こえを あげて ないている。だれの ために ないているのかは、わからない。",
			"さかさのかみは、なきやまない。じごくの そこが、すこし しめって きた。",
			"さかさのかみは、なくのを わすれる くらい ないている。",
			"……もう、それいじょう なけない くらい ないている。",
		]
		await dlg.show_message("さかさのかみ", stages[mini(cnt - 1, stages.size() - 1)], oport)
		if cnt == 1 and Game.has_party_member("kami"):
			await dlg.show_message("神", "……あたまに、ちが のぼります。わたしでは ありません。たぶん。")
		await _check_oddity_milestones(cnt)
		return

	if o["id"] == "odd_18": # おねがいします (10th past tense!)
		if cnt == 10:
			await dlg.show_message("紙", "……おねがいしました。", oport)
		else:
			await dlg.show_message("紙", "おねがいします。", oport)
		if cnt == 1 and Game.has_party_member("kami"):
			await dlg.show_message("神", "……わたしに、でしょうか。ちがいますね。わたしも、だれかに いいたかった ことばです。")
		await _check_oddity_milestones(cnt)
		return

	if o["id"] == "odd_19": # 蛇舐め (full 5-stage sequence + へびいりの びろびろ + 法学!)
		Game.next_battle_bonus_joy = 1
		if cnt == 1:
			await dlg.show_message("蛇舐め", "へびなめ。これこそ ひとの よろこび。\n（つぎの あらがいを よろこびの糸+1で はじめる）", oport)
		elif cnt == 2:
			await dlg.show_message("蛇舐め", "蛇が でて、はいる。でて、はいる。そのたびに、ひとは しあわせそうに めを ほそめる。これこそ ひとの よろこび。", oport)
		elif cnt == 3:
			Game.set_flag("hebinameji_got", true)
			Game.add_item("i_hebiiri_birobiro", 1)
			await dlg.play_lines([
				{"type": "stage", "text": "蛇が、さいごに ひとつ なめて、くちから するりと でる。ひとは いちばん しあわせそうな かおを する"},
				{"type": "stage", "text": "蛇は だいの うえに おちていた びろびろを みつける。かかれた 浮浪者の くちが、あなに なっている。蛇は その あなの なかへ、ゆっくり はいっていく"},
				{"type": "narration", "text": "へびなめの おれい である。"},
				{"type": "say", "speaker": "", "text": "「へびいりの びろびろ」を てにいれた！", "portrait": oport}
			])
		elif cnt == 4:
			await dlg.play_lines([
				{"type": "say", "speaker": "へびなめの ひと", "text": "……法学。", "portrait": oport},
				{"type": "say", "speaker": "へびなめの ひと", "text": "わたしは むかし、ひとが ひとで ある ための きまりを まなんで いた。なにを しても よくて、なにを しては いけないか。だれの もので、だれの つみか。", "portrait": oport},
				{"type": "say", "speaker": "へびなめの ひと", "text": "きまりは ぜんぶ おぼえた。けれど、どの じょうぶんにも、「ひととしての しあわせ」は かいて なかった。かいて あるのは、しあわせを じゃましては いけない、と いう ことだけ。", "portrait": oport},
				{"type": "say", "speaker": "へびなめの ひと", "text": "ひととしての しあわせとは、りゆうの いらない ことを、いちにちじゅう くりかえす ことだ。だれに みられても、だれに みられなくても。おだいが なくても。", "portrait": oport},
				{"type": "say", "speaker": "へびなめの ひと", "text": "でて、はいる。でて、はいる。ひとは それだけで いい。……これこそ ひとの よろこび。", "portrait": oport}
			])
			if Game.has_party_member("rou"):
				await dlg.show_message("プロレ", "……りゆうの いらない こと。おれの どうぐづくりには、いつも りゆうが あった。たにんの りゆうが。")
		else:
			await dlg.show_message("へびなめの ひと", "（ひとは へびの いない くちを、それでも しあわせそうに うごかしている）これこそ ひとの よろこび。", oport)
		await _check_oddity_milestones(cnt)
		return

	# Standard 2-stage oddity
	if cnt == 1:
		await dlg.show_message(o["name"], str(o.get("text_1", "")), oport)
	else:
		await dlg.show_message(o["name"], str(o.get("text_2_on", o.get("text_1", ""))), oport)
	await _check_oddity_milestones(cnt)


func _check_oddity_milestones(cnt: int) -> void:
	if cnt != 1:
		return
	var found = Game.get_oddity_found_count()
	var total_odds = Data.oddities_list.size()
	if field != null:
		field.show_toast("ふしぎ図鑑に登録！（%d／%d）" % [found, total_odds])
	if found >= 5 and not Game.get_flag("odd_milestone_5"):
		Game.set_flag("odd_milestone_5", true)
		Game.birobiro += 80
		await dlg.show_message("", "ふしぎな ものを 5つ 見つけた！\nびろびろ 80まい を もらった！")
	if found >= 10 and not Game.get_flag("odd_milestone_10"):
		Game.set_flag("odd_milestone_10", true)
		Game.unspent_sand_grains += 1
		await dlg.show_message("", "ふしぎな ものを 10こ 見つけた！\nすなつぶ を 1つ てにいれた！")
	if found >= 19 and not Game.get_flag("odd_milestone_19"):
		Game.set_flag("odd_milestone_19", true)
		Game.grant_equip("eq_fushigi_eye")
		await dlg.show_message("", "ふしぎな ものを 19種 見つけた！\n秘蔵の概念「ふしぎの眼」を てにいれた！")
	if found >= 30 and not Game.get_flag("odd_milestone_30"):
		Game.set_flag("odd_milestone_30", true)
		Game.unspent_sand_grains += 2
		Game.birobiro += 200
		await dlg.show_message("", "ふしぎな ものを 30種 見つけた！\nすなつぶ 2つ と びろびろ 200まい を てにいれた！")
	if found >= total_odds and total_odds >= 40 and not Game.get_flag("odd_milestone_all"):
		Game.set_flag("odd_milestone_all", true)
		Game.unspent_sand_grains += 3
		Game.birobiro += 500
		await dlg.show_message("", "全%d種の ふしぎな ものを 完全コンプリートした！\nすなつぶ 3つ と びろびろ 500まい を てにいれた！" % total_odds)


func _interact_treadmill(x: int, y: int) -> void:
	var tm = Data.get_treadmill_at(Game.map_id, x, y)
	if tm.is_empty():
		return
	var fl: String = str(tm["flag"])
	var runs = int(Game.get_flag(fl, 0))
	var max_runs = int(Data.treadmills.get("runs_per_machine", 5))
	var hp_gain = int(Data.treadmills.get("hp_per_run", 3))
	if runs >= max_runs:
		await dlg.show_message("ランニングマシン", str(Data.treadmills.get("after_limit_text", "ベルトは もう うごかない。")))
		return
	var ans = await dlg.ask_choice("ランニングマシン", "はしる？（のこり %dかい）" % (max_runs - runs), ["はい", "いいえ"])
	if ans != 0:
		await dlg.show_message("", "（ベルトは だれも のせずに うごきつづける）")
		return
	Game.set_flag(fl, runs + 1)
	for m in Game.party:
		m["hp"] = int(m["hp"]) + hp_gain
	AudioManager.play_se("se_levelup")
	await dlg.show_message("", "（むれ全員が ベルトの うえを はしる。あしおとと、ちいさな いきの おと。しらない うたが あしもとを ながれていく）\nむれ ぜんいんの さいだい いのちが +%d ふえた！" % hp_gain)
	if not Game.get_flag("treadmill_first_run_talk"):
		Game.set_flag("treadmill_first_run_talk", true)
		if Game.has_party_member("rou"):
			await dlg.show_message("プロレ", "はたけを たがやす ほうが、まだ どこかへ つく。")
		if Game.has_party_member("koorogi"):
			await dlg.show_message("なめくじ", "コオロギは とぶから、はしらない。……はしる けど。")
		if Game.has_party_member("kami"):
			await dlg.show_message("神", "あせ、と いうのですね。これが。")


func _interact_chest(x: int, y: int, _nm: String) -> void:
	var cflag = "chest_%s_%d_%d" % [Game.map_id, x, y]
	if Game.get_flag(cflag):
		await dlg.show_message("", "すなのつぼは からっぽだ。")
		return
	Game.set_flag(cflag, true)
	AudioManager.play_se("se_pot_open")
	# Special Concept chests
	if Game.map_id == "m00_hakoniwa" and x == 6 and y == 3:
		Game.grant_equip("eq_gainen")
		await dlg.show_message("", "なにも はいっていない。……という 概念「概念」を 手に入れた！")
		return
	if Game.map_id == "m20_dovecote_2f" and x == 46 and y == 6:
		Game.grant_equip("eq_mugen")
		await dlg.show_message("", "すなのつぼを あけた。概念「むげん」が はいっていた！")
		return
	if Game.map_id == "m31_corridor" and x == 52 and y == 27:
		Game.grant_equip("eq_yoru")
		await dlg.show_message("", "すなのつぼを あけた。概念「よる」が はいっていた！")
		return
	if Game.map_id == "m31_corridor" and x == 58 and y == 1:
		Game.grant_equip("eq_chishiki")
		await dlg.show_message("", "すなのつぼを あけた。概念「ちしき」が はいっていた！")
		return
	if Game.map_id == "m60_sunanosoko" and x == 4 and y == 14:
		Game.grant_equip("eq_sunadokei_heart")
		await dlg.show_message("", "すなのつぼを あけた。秘蔵の概念「砂時計の心臓」を てにいれた！")
		return
	if Game.map_id == "m60_sunanosoko" and x == 37 and y == 14:
		Game.grant_equip("eq_kago_key")
		await dlg.show_message("", "すなのつぼを あけた。秘蔵の概念「ひらかれた鍵」を てにいれた！")
		return
	if Game.map_id == "m60_sunanosoko" and x == 14 and y == 4:
		Game.birobiro += 800
		Game.unspent_sand_grains += 2
		await dlg.show_message("", "設計室のすなのつぼを あけた。\nびろびろ 800まい と すなつぶ 2粒を てにいれた！")
		return
	if Game.map_id == "m70_kouhaku" and x == 30 and y == 4:
		Game.add_item("i_lanzhou", 1)
		Game.birobiro += 200
		await dlg.show_message("", "楽屋のすなのつぼを あけた。\n差し入れの「蘭州牛肉面」と びろびろ 200まい を てにいれた！")
		return
	var new_map_chests = {
		"m12_windfarm:9,9": ["eq_fuusha", "まわる羽根"],
		"m13_greenhouse:34,5": ["eq_onshitsu", "ガラスの露"],
		"m22_belltower:33,7": ["eq_kane_hibiki", "鳴らぬ鐘"],
		"m33_observatory:36,5": ["eq_bouenkyou", "さかさの望遠鏡"],
		"m41_lighthouse:32,6": ["eq_toudai", "ともしび"],
		"m42_sunken_choir:36,5": ["eq_seika", "しずんだ和音"],
		"m43_cage_rim:67,24": ["eq_kago_fuchi", "鉄格子の風"],
	}
	var ck = "%s:%d,%d" % [Game.map_id, x, y]
	if new_map_chests.has(ck):
		var ce: Array = new_map_chests[ck]
		Game.grant_equip(str(ce[0]))
		await dlg.show_message("", "すなのつぼを あけた。概念「%s」を てにいれた！" % str(ce[1]))
		return

	# Standard loot: medium vegetables or pink birobiro
	var h = (x * 17 + y * 31) % 5
	match h:
		0:
			Game.add_item("i_kyuuri", 1, "medium")
			await dlg.show_message("", "すなのつぼを あけた。きゅうり（中）が はいっていた。")
		1:
			Game.add_item("i_tamanegi", 1, "medium")
			await dlg.show_message("", "すなのつぼを あけた。たまねぎ（中）が はいっていた。")
		2:
			Game.add_item("i_tomato", 1, "medium")
			await dlg.show_message("", "すなのつぼを あけた。トマト（中）が はいっていた。")
		3:
			Game.add_item("i_nasu", 1, "medium")
			await dlg.show_message("", "すなのつぼを あけた。ナス（中）が はいっていた。")
		_:
			Game.birobiro += 25
			await dlg.show_message("", "すなのつぼを あけた。びろびろ 25まい が はいっていた。")


func _interact_big_flower(x: int, y: int, _nm: String) -> void:
	# Flower 1 at (6,10) holds babe_m10_2!
	if x == 6 and y == 10 and not Game.get_flag("babe_m10_2"):
		var cnt = Game.collect_babe("babe_m10_2")
		await dlg.show_message("花の中の天国", "大きな花の おくに、ひかる 赤子が ねむって いた！\nなみだのみどりごを みつけた！（%d／12）" % cnt)
		return
	# S2 Caterpillar's mother search: inspect 3 flowers!
	if Game.get_flag("s2_started") and not Game.get_flag("s2_butterfly_found"):
		var fkey = "s2_flower_%d_%d" % [x, y]
		if not Game.get_flag(fkey):
			Game.set_flag(fkey, true)
			var cnt = int(Game.get_flag("s2_flower_count", 0)) + 1
			Game.set_flag("s2_flower_count", cnt)
			if cnt < 3:
				await dlg.show_message("花の中の天国", "ちいさな 顔たちが みあげて いる。ここには ちょうちょは いない ようだ。（%d／3）" % cnt)
			else:
				Game.set_flag("s2_butterfly_found", true)
				await dlg.show_message("花の中の天国", "花びらの あいだに、「押し蝶」の 切り抜きが はさまって いた。毛虫に しらせて あげよう。")
			return
	await dlg.show_message("花の中の天国", "（花びらの なかに ちいさな 天国が ひろがり、ちいさな 顔たちが こちらを みあげて いる。）")


func _interact_pickup_item(obj: Dictionary) -> void:
	var x: int = int(obj["x"])
	var y: int = int(obj["y"])
	var nm: String = str(obj.get("name", ""))
	if Game.map_id == "m20_dovecote_1f" and nm.contains("手紙"):
		await dlg.show_message("床の手紙", "「ここは せまい。だが そとは もっと せまい。」")
	elif Game.map_id == "m21_hell" and nm.contains("灯"):
		Game.is_carrying_soul_lamp = true
		AudioManager.play_se("se_sand_get")
		field.refresh_object_visibility()
		await dlg.play_section("2-5b")
	elif Game.map_id == "m30_gate" and nm.contains("パンくず"):
		var cf = "crumb_%d_%d" % [x, y]
		if not Game.get_flag(cf):
			Game.set_flag(cf, true)
			Game.add_item("i_pankuzu", 1)
			AudioManager.play_se("se_sand_get")
			await dlg.show_message("", "パンくずを ひろった！（いま %dこ）" % Game.get_item_count("i_pankuzu"))
	elif Game.map_id == "m31_corridor" and nm.contains("ぬけがら"):
		# S12 Namekuji's wings!
		if not Game.get_flag("sub_hane_done") and Game.has_party_member("koorogi"):
			await dlg.play_section("S12")
			Game.set_flag("sub_hane_done", true)
			Game.grant_equip("eq_nazo")
			Game.sync_member_skills(Game.get_party_member("koorogi"))
			await dlg.show_message("", "概念「なぞ」を てにいれた！\nなめくじは うた「羽音のカノン」を おぼえた！")
	elif Game.map_id == "m40_shore" and x == 33 and y == 28:
		# Bronze sword concept!
		if not Game.get_flag("eq_seidou"):
			AudioManager.play_se("se_sand_get")
			Game.grant_equip("eq_seidou")
			await dlg.show_message("", "けんは ない。けん という かんがえ だけが のこっていた。\n概念「青銅の剣」を てにいれた！")
			if Game.has_party_member("rou"):
				await dlg.show_message("プロレ", "さいしょに これを つくった やつも、たがやす ための ものを つくる つもり だったのかも しれない。")
	elif obj.has("feather_idx"):
		var fidx = int(obj["feather_idx"])
		Game.set_flag("s18_feather_%d" % fidx, true)
		var fcnt = int(Game.get_flag("s18_feather_count", 0)) + 1
		Game.set_flag("s18_feather_count", fcnt)
		AudioManager.play_se("se_sand_get")
		await dlg.show_message("", "ひばりの 羽を ひろった！（%d／3）" % fcnt)


func _interact_gate(_x: int, _y: int, _nm: String) -> void:
	if Game.map_id == "m30_gate":
		await dlg.show_message("天国の門", "門は かたく とじている。わきの うえた犬に パンくずを 3つ あげよう。")
	elif Game.map_id == "m40_shore":
		var cleared = Game.get_flag("final_done") or Game.get_flag("game_cleared") or (SaveManager != null and SaveManager.has_cleared_game())
		if cleared:
			var g_ans = await dlg.ask_choice("天の格子", "格子の向こうに、星粒の瞬く『砂粒のなかの世界』への 道が 開いている。", ["砂粒のなかの世界へ すすむ（外伝・新マップ）", "やめる"])
			if g_ans == 0:
				AudioManager.play_se("se_portal")
				var auto_ev = "5-1" if not Game.get_flag("ch5_intro_seen") else ""
				Game.change_to_field("m60_sunanosoko", Vector2i(20, 26), auto_ev)
			return
		await dlg.show_message("天の格子", "ここは 静まり返っている……。\nヤルダバオトは、この先の『鳥籠のふち』の 右奥に いるはずだ。（まずは 浜にいる「傷ついたひばり」に 話を聞こう）")
	elif Game.map_id == "m43_cage_rim":
		var cleared_rim = Game.get_flag("final_done") or Game.get_flag("game_cleared") or (SaveManager != null and SaveManager.has_cleared_game())
		if cleared_rim:
			var r_ans = await dlg.ask_choice("鳥籠のふちの格子", "ヤルダバオトの 格子の向こうに、『砂粒のなかの世界』への 道も 開いている。", ["砂粒のなかの世界へ すすむ（外伝・新マップ）", "ヤルダバオトと ふたたび あらがう", "やめる"])
			if r_ans == 0:
				AudioManager.play_se("se_portal")
				var auto_ev2 = "5-1" if not Game.get_flag("ch5_intro_seen") else ""
				Game.change_to_field("m60_sunanosoko", Vector2i(20, 26), auto_ev2)
				return
			elif r_ans != 1:
				return
		else:
			if not Game.get_flag("learned_orimono"):
				AudioManager.play_se("se_cancel")
				await dlg.show_message("鳥籠のふちの格子", "格子は 固く 閉じている。まずは『天の岸辺』にいる「傷ついたひばり」に 話を聞こう。")
				return
			var rim_cnt = Game.get_cage_rim_defeated_count()
			if rim_cnt < 7:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("鳥籠のふちの格子", "格子の 封印は まだ 解けていない……。\nこの『鳥籠のふち』に 現れる 7種類の 敵を すべて 倒してから 挑もう。（現在：%d／7種類 撃破）" % rim_cnt)
				return
		# Final Cage & Yaldabaoth!
		Game.set_flag("final_cage_seen", true)
		AudioManager.play_bgm("ev_cage_reveal", false)
		await dlg.play_section("4-4")
		var ans = await dlg.ask_choice("", "格子の まえへ すすみますか？", ["すすむ（ヤルダバオトへ）", "まだ"])
		if ans != 0:
			AudioManager.play_bgm("bgm_ch4_rim")
			return
		await dlg.play_section("4-5")
		await field.start_battle(["b_yaldabaoth"], true, "final")
	elif Game.map_id == "m60_sunanosoko":
		await dlg.show_message("最初の設計室の扉", "重い真鍮の扉は まだ 閉じている。\n手前に 浮かぶ『記憶を量る天秤』を 打ち倒せば、道が 開くはずだ。")


# =========================================================
# BOSSES ('B')
# =========================================================
func _interact_boss(_x: int, _y: int, nm: String) -> void:
	if Game.map_id == "m11_web" and not Game.get_flag("ch1_boss_done"):
		await dlg.play_section("1-8")
		var res = await field.start_battle(["b_kantokukan"], true, "")
		if res.get("result") == "victory":
			Game.set_flag("ch1_boss_done", true)
			Game.grant_equip("eq_shinjitsu")
			await dlg.show_message("", "概念「しんじつ」を てにいれた！")
			await dlg.play_section("1-8b")
			await dlg.play_section("1-9")
	elif Game.map_id == "m21_hell" and not Game.get_flag("ch2_boss_done"):
		await dlg.play_section("2-6")
		var res = await field.start_battle(["b_koutei"], true, "")
		if res.get("result") == "victory":
			Game.set_flag("ch2_boss_done", true)
			Game.grant_equip("eq_senbou")
			await dlg.show_message("", "概念「せんぼう」を てにいれた！")
			await dlg.play_section("2-6b")
			await dlg.play_section("2-6c")
			await dlg.play_section("2-7")
	elif Game.map_id == "m32_throne":
		if not Game.get_flag("ch3_boss_done"):
			await dlg.play_section("3-6")
			var res = await field.start_battle(["b_utagau"], true, "")
			if res.get("result") == "victory":
				Game.set_flag("ch3_boss_done", true)
				Game.grant_equip("eq_gimon")
				await dlg.show_message("", "概念「ぎもん」を てにいれた！")
				await dlg.play_section("3-6b")
				await dlg.play_section("3-7")
		else:
			await dlg.show_message("石の椅子", "そこには ただの 石の椅子が あるだけだ。")
	elif Game.map_id == "m40_shore" and nm.contains("守銭奴") and not Game.get_flag("sub_shusendo_done"):
		# S17 Optional Superboss 守銭奴のふくろ!
		Game.start_subevent("sub_shusendo_done")
		await dlg.play_section("S17")
		var ans = await dlg.ask_choice("", "守銭奴のふくろと あらがいますか？", ["あらがう", "やめる"])
		if ans == 0:
			var res = await field.start_battle(["b_shusendo"], true, "")
			if res.get("result") == "victory":
				Game.set_flag("sub_shusendo_done", true)
				Game.grant_equip("eq_yoku")
				await dlg.show_message("", "きんかは すべて すなに かわった。\n概念「よく」を てにいれた！")
	elif Game.map_id == "m60_sunanosoko" and nm.contains("天秤") and not Game.get_flag("post_tenbin_done"):
		var pre_t = [
			{"type": "dialogue", "speaker": "記憶を量る天秤", "text": "……止まれ。これより先は『最初の設計室』。不完全な砂粒は 通せぬ。"},
			{"type": "dialogue", "speaker": "記憶を量る天秤", "text": "おまえたちの 喜びと 悲しみを 皿に乗せよう。釣り合わねば、すべて 白紙へ 戻す。"},
			{"type": "dialogue", "speaker": "プロレ", "text": "上等だ！ おれたちの 暮らしは、てめえの 秤なんかに 収まるかよ！"},
			{"type": "dialogue", "speaker": "なめくじ", "text": "ちり。傾いてるからこそ、前に 転がるんだよ。やってやろうぜ！"},
		]
		await dlg.play_lines(pre_t)
		var res_t = await field.start_battle(["b_tenbin"], true, "")
		if res_t.get("result") == "victory":
			Game.set_flag("post_tenbin_done", true)
			Game.grant_equip("eq_tenbin_weight")
			field.refresh_object_visibility()
			var post_t = [
				{"type": "dialogue", "speaker": "記憶を量る天秤", "text": "……なんと。赤い羽一枚の 重さが、白い砂の 山を 押し上げたか……。"},
				{"type": "narration", "text": "真鍮の天秤が 静かに ほどけ、北の『最初の設計室の扉』が 音を立てて 開いた！\n秘蔵の概念「かたむく天秤」を てにいれた！"},
			]
			await dlg.play_lines(post_t)
	elif Game.map_id == "m60_sunanosoko" and nm.contains("製作者") and not Game.get_flag("post_archetype_done"):
		var pre_a = [
			{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "……よく ここへ たどり着いたな、赤い胸の コマドリよ。"},
			{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "ヤルダバオトも、鳩舎も、天国の門も――すべては わたしが 描き、途中で 捨てた 下書きに すぎぬ。"},
			{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "怒りも、貧しさも、疑いも 残ってしまった 失敗作だ。……いま わたしが 消しゴムで きれいに やり直して やろう。"},
			{"type": "dialogue", "speaker": "神", "text": "いいえ！ 不完全でも、泣いて、怒って、迷子になって――それでも 隣で 歌い合った 日々は、失敗作では ありません！"},
			{"type": "dialogue", "speaker": "プロレ", "text": "そうだ！ 傷だらけの 手で 作った もんを、勝手に 捨てられて たまるか！"},
			{"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。下書きの 線から はみ出した ところにしか、本当の 物語は 生まれないんだぜ。"},
			{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "……面白い。ならば 見せてみよ。紙を 突き破るほどの、おまえたちの 怒りと 歌を！"},
		]
		await dlg.play_lines(pre_a)
		var ans_a = await dlg.ask_choice("", "名もなき製作者の影に 挑みますか？", ["あらがう（外伝・最終決戦）", "まだ じゅんびする"])
		if ans_a != 0:
			return
		var res_a = await field.start_battle(["b_archetype"], true, "")
		if res_a.get("result") == "victory":
			Game.set_flag("post_archetype_done", true)
			Game.grant_equip("eq_eien_suna")
			Game.birobiro += 1500
			Game.check_achievements()
			field.refresh_object_visibility()
			if SaveManager:
				SaveManager.save_autosave()
			var post_a = [
				{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "……見事だ。紙の上の 鳥が、ついに 描き手の 手を 越えたか……。"},
				{"type": "dialogue", "speaker": "名もなき製作者の影", "text": "もう、消しゴムは いらぬ。……この 一粒の砂は、おまえたちの 世界だ。"},
				{"type": "narration", "text": "巨大な影は 金色の砂となって ほどけ、星図の空へ 静かに 還っていった。"},
				{"type": "dialogue", "speaker": "神", "text": "……終わりましたね。もう 誰も、この世界を やり直したりは しません。"},
				{"type": "dialogue", "speaker": "プロレ", "text": "へへっ……腹が 減ったな。地上へ 戻って、うまい 野菜でも 食おうぜ！"},
				{"type": "dialogue", "speaker": "なめくじ", "text": "ちり。まだまだ 歩き足りないな、ベニ。好きな ところへ 飛んでいこうぜ。"},
				{"type": "narration", "text": "【外伝クリア！】\n究極の概念「永遠のひと粒」と びろびろ 1500まい を てにいれた！\nとりのすの試練に「真・名もなき製作者の影」が 追加された！"},
				{"type": "narration", "text": "……舞い落ちた 最後の紙片の 裏に、赤いインクで こう 記されていた。\n\n　　　『 1878 』\n\n（はこにわの「ふうせん」で 入力してみよう）"},
			]
			await dlg.play_lines(post_a)
	else:
		await _interact_new_map_optional_boss(nm)


func _interact_new_map_optional_boss(_nm: String) -> void:
	var specs: Dictionary = {
		"m12_windfarm": {
			"boss_id": "b_windfarm", "title": "風を紡ぐ巨車輪", "flag": "sub_opt_windfarm_done",
			"biro": 250, "sand": 1,
			"intro": "……ぎい、ぎい。右回りの 風ばかりでは、この丘の 時間は 擦り切れてしまう。\nわたしは 逆回転の 巨車輪。おまえの 翼が 風に 逆らえるか、ここで 試してやろう！",
			"outro": "……見事だ、小さな鳥よ。右でも 左でもない、おまえだけの 風が 吹いている。\n（クエスト「逆回転の巨車輪」クリア！ びろびろ250まい・すなつぶ1粒を 手に入れた！）"
		},
		"m13_greenhouse": {
			"boss_id": "b_greenhouse", "title": "枯れぬ温室の女王", "flag": "sub_opt_greenhouse_done",
			"biro": 300, "sand": 1,
			"intro": "ようこそ、枯れぬ 硝子の 庭園へ。\n血も 涙も 乾いてしまえば、もう 傷つかずに 済むのに……おまえたちも 私の 硝子花に してあげましょう。",
			"outro": "……ああ、硝子に ひびが。けれど ひびの 隙間から 入る 風は、案外 悪くないのね。\n（クエスト「硝子の花嫁」クリア！ びろびろ300まい・すなつぶ1粒を 手に入れた！）"
		},
		"m22_belltower": {
			"boss_id": "b_belltower", "title": "舌なき大鐘の守人", "flag": "sub_opt_belltower_done",
			"biro": 400, "sand": 1,
			"intro": "……鳴らぬ 鐘の 番人として、百年 ここに 立ち続けた。\n朝を 告げる 音を 奪われた この 鐘楼で、おまえの 歌が 鉄の沈黙を 破れるか、受けて立とう！",
			"outro": "……聞こえたぞ。百年 遅れの、たしかな 朝の 鐘の 音が……。\n（クエスト「百年遅れの鐘」クリア！ びろびろ400まい・すなつぶ1粒を 手に入れた！）"
		},
		"m33_observatory": {
			"boss_id": "b_observatory", "title": "逆天の星読み師", "flag": "sub_opt_observatory_done",
			"biro": 550, "sand": 2,
			"intro": "ふふ……十二の 星座で 割り切れる 空など、ただの 計算表に すぎない。\n暦から 弾かれた 十三番目の 星の 裁きを、その 逆さまの 目に 焼き付けてやろう！",
			"outro": "……なんと。割り切れぬ ままでも、おまえたちは まっすぐ 空を 飛べるのか。\n（クエスト「十三番目の星」クリア！ びろびろ550まい・すなつぶ2粒を 手に入れた！）"
		},
		"m41_lighthouse": {
			"boss_id": "b_lighthouse", "title": "果ての黒灯守", "flag": "sub_opt_lighthouse_done",
			"biro": 700, "sand": 2,
			"intro": "……戻らぬ 船を 待ち続け、塩に 固まった この 灯台で、それでも 赤い 火だけは 消せなかった。\n格子の むこうへ 漕ぎ出すと 言うのなら、まずは わしの 一時間の 業火を 越えてみせよ！",
			"outro": "……よい 炎を 持っておるな、赤い胸の 鳥よ。その 火なら、暗い 海も 渡り切れよう。\n（クエスト「消えぬ一時間の火」クリア！ びろびろ700まい・すなつぶ2粒を 手に入れた！）"
		},
		"m42_sunken_choir": {
			"boss_id": "b_sunken_choir", "title": "沈んだ聖歌隊の長", "flag": "sub_opt_sunken_choir_done",
			"biro": 850, "sand": 2,
			"intro": "……静粛に。ここは 休符だけを 歌う 水没大聖堂。\n騒がしい 怒りの 歌を 持ち込む 異端者よ、わが 珊瑚の オルガンと 沈黙の 対位法で 葬ってくれよう！",
			"outro": "……見事な 独唱であった。休符の あとに 響く 最初の一音に、ようやく 出会えた気がする……。\n（クエスト「休符の果ての独唱」クリア！ びろびろ850まい・すなつぶ2粒を 手に入れた！）"
		},
	}
	if not specs.has(Game.map_id):
		return
	var sp: Dictionary = specs[Game.map_id]
	var fl: String = str(sp["flag"])
	if Game.get_flag(fl):
		return
	Game.start_subevent(fl)
	await dlg.show_message(str(sp["title"]), str(sp["intro"]))
	var ans = await dlg.ask_choice("", "%s と あらがいますか？（任意ボス戦）" % str(sp["title"]), ["あらがう", "やめる"])
	if ans != 0:
		return
	var res = await field.start_battle([str(sp["boss_id"])], true, "")
	if res.get("result") == "victory":
		Game.set_flag(fl, true)
		Game.birobiro += int(sp["biro"])
		Game.unspent_sand_grains += int(sp["sand"])
		Game.check_achievements()
		field.refresh_object_visibility()
		await dlg.show_message(str(sp["title"]), str(sp["outro"]))


# =========================================================
# NPC INTERACTIONS ('@') — MAIN STORY + ALL 18 SUBEVENTS
# =========================================================
func _interact_npc(x: int, y: int, nm: String) -> void:
	Game.record_npc_met(nm.split("（")[0].split("★")[0])
	var mid = Game.map_id

	# --- m00 はこにわ ---
	if mid == "m00_hakoniwa":
		if nm.contains("太陽"):
			if Game.is_night:
				await dlg.show_message("ブリキの月", "わたしは 太陽の うらがわ。おもての ことは、なにも しらない。")
			else:
				await dlg.show_message("ブリキの太陽", "きょうも ひるは つづく。だれも ねじを まいた おぼえは ないが。")
		elif nm.contains("羊"):
			if Game.is_night:
				await dlg.show_message("紙の羊", "ひつじを かぞえると ねむれる らしい。いち。……いち。……いち。")
			else:
				await dlg.show_message("紙の羊", "めえ。ここの くさは たべられない。たべられない くさを たべるのが、わたしの しごとだ。")
		elif nm.contains("かかし"):
			if Game.is_night:
				await dlg.show_message("針金のかかし", "よるに なると、蓋の むこうの 影が うごく。まんなかに もどってみな。")
			else:
				await dlg.show_message("針金のかかし", "みぎへ いっても、ひだりへ いっても、さいごは ここに もどる。それを 世界と よぶのだよ。")
		elif nm.contains("ディオニュソス") or nm.contains("ソフィスト"):
			var dio_lines = [
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "運命は回転する。"},
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "星の運航は我々のアリアドネの糸"},
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "高天の回転は世界の、そして我々人類の運命を定める"},
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "タイヤの回転は地球を動かす原動力だ。"},
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "作用反作用を聞いたことあるだろう。"},
				{"type": "dialogue", "speaker": "真理の代弁者ソフィスト・ディオニュソス", "text": "車を動かす力は反対方向へと地球を動かしている。"},
			]
			await dlg.play_lines(dio_lines)
		return

	# --- m10 野の花の草原 ---
	if mid == "m10_meadow":
		if nm.contains("花の中"):
			await dlg.show_message("花の中の顔たち", Data.dialogue.get("npc_repeat_lines", {}).get("花の中の顔たち", "天国は せまい。"))
		elif nm.contains("小鳥"):
			if not Game.get_flag("ev_1_2_seen"):
				Game.set_flag("ev_1_2_seen", true)
				await dlg.play_section("1-2")
			elif Game.get_flag("ch1_boss_done"):
				await dlg.show_message("小鳥A", "草原の まんなかに 穴が あいたよ！ したから 鳩の ふるえる 音が する。")
			else:
				await dlg.show_message("小鳥A", Data.dialogue.get("npc_repeat_lines", {}).get("小鳥A", "天は まだ おこってる。"))
		elif nm.contains("プロレ"):
			if not Game.get_flag("ch1_rou_joined"):
				await dlg.play_section("1-4")
				Game.add_party_member("rou")
				Game.set_flag("ch1_rou_joined", true)
				field._rebuild_followers()
				await dlg.show_message("", "プロレが むれに くわわった！\n「とぶ（C）」が つかえるように なった！")
				# 1-5 Tutorial battle right after Prole joins!
				await dlg.play_section("1-5")
				await field.start_battle(["e_hanakogane"], false, "tutorial")
				await dlg.play_section("1-5b")
		elif nm.contains("蟻の測量士"):
			await _handle_s1_surveyor("ant")
		elif nm.contains("鷲の測量士"):
			await _handle_s1_surveyor("eagle")
		elif nm.contains("毛虫"):
			await _handle_caterpillar()
		elif nm.contains("眠る魂"):
			# S3 Wild Deer conclusion!
			if Game.is_night and not Game.get_flag("sub_nojika_done"):
				await dlg.play_section("S3")
				Game.set_flag("sub_nojika_done", true)
				Game.set_flag("sand_sub_s3", true)
				Game.unspent_sand_grains += 1
				Game.record_npc_met("野鹿")
				await dlg.show_message("", "すなつぶ（いのち）を てにいれた！")
		else:
			if not Game.get_flag("ev_1_3b_seen"):
				Game.set_flag("ev_1_3b_seen", true)
				await dlg.play_section("1-3b")
			else:
				await dlg.show_message(nm, "（草原の 住人は しずかに こちらを みている。）")
		return

	# --- m11 糸の作業場 ---
	if mid == "m11_web":
		if nm.contains("ミソサザイ"):
			if not Game.get_flag("ch1_wren_freed"):
				await dlg.play_section("1-7")
				Game.set_flag("ch1_wren_freed", true)
				Game.grant_equip("eq_yurushi")
				await dlg.show_message("", "概念「ゆるし」を てにいれた！")
		elif nm.contains("馬"):
			# S4 Whipped horse (after foreman)
			if not Game.get_flag("sub_uma_done"):
				Game.start_subevent("sub_uma_done")
				await dlg.play_section("S4")
				Game.set_flag("sub_uma_done", true)
				Game.set_flag("sand_sub_s4", true)
				Game.unspent_sand_grains += 1
				await dlg.show_message("", "すなつぶ（くちばし）を てにいれた！")
			else:
				await dlg.show_message("鞭打たれた馬", "（荷車の わだち だけが のこっている。）")
		elif nm.contains("紡ぎ手C"):
			if not Game.get_flag("ev_1_6_seen"):
				Game.set_flag("ev_1_6_seen", true)
				await dlg.play_section("1-6")
			else:
				await dlg.show_message("紡ぎ手C", "網の きれめは「とぶ（C）」で こえられるよ。")
		else:
			if not Game.get_flag("ev_1_6b_seen"):
				Game.set_flag("ev_1_6b_seen", true)
				await dlg.play_section("1-6b")
			else:
				await dlg.show_message(nm, Data.dialogue.get("npc_repeat_lines", {}).get("紡ぎ手A", "糸を まわして いる。"))
		return

	# --- m20 ふるえる鳩舎 (1F / 2F) ---
	if mid == "m20_dovecote_1f" or mid == "m20_dovecote_2f":
		if nm.contains("あざける者"):
			await _handle_s7_mocker()
		elif nm.contains("子羊"):
			await _handle_lamb_and_s6()
		elif nm.contains("4092"):
			# S16 trade chain step 2: 糸くず -> 鳩の羽
			if Game.get_flag("s16_stage", 0) == 1:
				Game.set_flag("s16_stage", 2)
				await dlg.show_message("鳩（4092ばん）", "あ、糸くずだ。かわりに わたしの「鳩の羽」を あげるよ。")
			else:
				await dlg.show_message("鳩（4092ばん）", Data.dialogue.get("npc_repeat_lines", {}).get("鳩（4092ばん）", "わたしは 4092。"))
		elif nm.contains("鳩★"):
			if not Game.get_flag("ev_2_1b_seen"):
				Game.set_flag("ev_2_1b_seen", true)
				await dlg.play_section("2-1b")
			else:
				await dlg.show_message("鳩", "壁の ちいさな 穴から 羽音が きこえるよ。")
		else:
			await dlg.show_message(nm, "せまい。せまいが、そとは もっと せまいと きいた。")
		return

	# --- m21 地獄の底 & subrooms ---
	if mid.begins_with("m21_hell"):
		if nm.contains("給金まどぐち"):
			# S8 Prole's wages!
			if not Game.get_flag("sub_kyuukin_done"):
				Game.start_subevent("sub_kyuukin_done")
				if not Game.get_flag("ch2_boss_done"):
					await dlg.show_message("給金まどぐち", "（窓口には だれも いない。皇帝を たおした あとに もういちど きてみよう。）")
				else:
					await dlg.play_section("S8")
					Game.set_flag("sub_kyuukin_done", true)
					Game.grant_equip("eq_jounetsu")
					Game.sync_member_skills(Game.get_party_member("rou"))
					await dlg.show_message("", "概念「じょうねつ」を てにいれた！\nプロレは うた「プロテストソング」を おぼえた！")
			else:
				await dlg.show_message("給金まどぐち", "「ほんじつ 永劫 やすみ」の 札が かかっている。")
		elif nm.contains("座長"):
			await dlg.show_message("座長（ミミズク）", "ようこそ「のぼる日 座」へ！ 中央の リングに 立てば、あらがいが はじまるぞ。")
		elif nm.contains("床下の男"):
			await dlg.show_message("床下の男", "うえの やつらも、さらに うえの やつらも、みな うらめしい。うらんで いる あいだ だけ、おれは ここに いる。")
		else:
			await dlg.show_message(nm, Data.dialogue.get("npc_repeat_lines", {}).get("よみのたましい", "よばれなかった。だから まだ、わたしで いられる。"))
		return

	# --- m30 天国の門 ---
	if mid == "m30_gate":
		if nm.contains("犬"):
			await _handle_starved_dog()
		elif nm.contains("猫"):
			await _handle_widows_cat()
		elif nm.contains("迷子"):
			if not Game.get_flag("ch3_kami_joined"):
				await dlg.play_section("3-3")
				Game.add_party_member("kami")
				Game.set_flag("ch3_kami_joined", true)
				field._rebuild_followers()
				await dlg.show_message("", "神が むれに くわわった！\n「まなざし（V）」が つかえるように なった！")
				await dlg.play_section("3-3b")
		elif nm.contains("兵士"):
			# S14 Soldier & Summer Day
			if not Game.get_flag("sub_heishi_done"):
				Game.start_subevent("sub_heishi_done")
				await dlg.play_section("S14")
				Game.set_flag("sub_heishi_done", true)
				Game.set_flag("sand_sub_s14", true)
				Game.unspent_sand_grains += 1
				await dlg.show_message("", "すなつぶ（はね）を てにいれた！")
			else:
				await dlg.show_message("兵士", "銃は もう 鍬に なった。夏は しずかだ。")
		elif nm.contains("乞食"):
			# S15 Beggar's Rags
			if not Game.get_flag("sub_boro_done"):
				if not Game.get_flag("s15_started"):
					Game.set_flag("s15_started", true)
					Game.start_subevent("sub_boro_done")
					await dlg.play_section("S15", 0, 6)
				elif int(Game.get_flag("s15_cloth_count", 0)) >= 8:
					await dlg.play_section("S15", 6)
					Game.set_flag("sub_boro_done", true)
					Game.set_flag("sand_sub_s15", true)
					Game.unspent_sand_grains += 1
					await dlg.show_message("", "すなつぶ（きざし）を てにいれた！")
				else:
					await dlg.show_message("乞食", "ぼろのはた を たおして、ぬのを 8まい あつめて くれ。（いま %d／8）" % int(Game.get_flag("s15_cloth_count", 0)))
			else:
				await dlg.show_message("乞食", "外套は たたんで しまって ある。そらの さけめが ひとつ とじた。")
		elif nm.contains("屋根職人"):
			if not Game.get_flag("ev_3_1b_seen"):
				Game.set_flag("ev_3_1b_seen", true)
				await dlg.play_section("3-1b")
			else:
				await dlg.show_message("屋根職人", Data.dialogue.get("npc_repeat_lines", {}).get("屋根職人", "ふえたのは そら だけだ。"))
		else:
			await dlg.show_message(nm, "（門の むこうの 国の 住人は、とおくを みている。）")
		return

	# --- m31 またたく回廊 ---
	if mid == "m31_corridor":
		if nm.contains("ふくろう"):
			if not Game.get_flag("ev_3_5_seen"):
				Game.set_flag("ev_3_5_seen", true)
				await dlg.play_section("3-5")
				Game.grant_equip("eq_shinjiru")
				await dlg.show_message("", "概念「しんじるこころ」を てにいれた！")
				await dlg.play_section("3-5c")
			else:
				await dlg.show_message("回廊の話すふくろう", Data.dialogue.get("npc_repeat_lines", {}).get("回廊の話すふくろう", "ほ、ほう。"))
		elif nm.contains("野ウサギ"):
			# S10 Hunted Hare!
			if not Game.get_flag("sub_usagi_done"):
				Game.start_subevent("sub_usagi_done")
				await dlg.play_section("S10")
				Game.set_flag("sub_usagi_done", true)
				Game.grant_equip("eq_eien")
				await dlg.show_message("", "概念「えいえん」を てにいれた！")
			else:
				await dlg.show_message("野ウサギ", "……でも、どこへ にげれば よかったの。")
		elif nm.contains("しんじない脳"):
			# S11 Returning Bats!
			if not Game.get_flag("sub_koumori_done"):
				Game.start_subevent("sub_koumori_done")
				await dlg.play_section("S11")
				Game.set_flag("sub_koumori_done", true)
				Game.set_flag("sand_sub_s11", true)
				Game.unspent_sand_grains += 1
				await dlg.show_message("", "こうもりを 5ひき 脳に かえした！\nすなつぶ（こころ）を てにいれた！")
			else:
				await dlg.show_message("しんじない脳", "……しんじて みようか。……いや、また だまる。")
		elif nm.contains("子どもと老人"):
			# S16 Toys & Reason trade chain finale!
			if not Game.get_flag("sub_warashibe_done"):
				if int(Game.get_flag("s16_stage", 0)) >= 5:
					await dlg.play_section("S16")
					Game.set_flag("sub_warashibe_done", true)
					Game.grant_equip("eq_asobi")
					Game.grant_equip("eq_rikutsu")
					await dlg.show_message("", "概念「あそび」と 概念「りくつ」を てにいれた！")
				else:
					await dlg.show_message("子どもと老人", "（子どもは りくつを、老人は おもちゃを ほしがって いる。各地の 住人と ものを こうかんして みては？）")
			else:
				await dlg.show_message("子どもと老人", "（ふたりは こうかんした ものを だいて、しずかに ないて いる。）")
		return

	# --- m40 天の岸辺 ---
	if mid == "m40_shore":
		if nm.contains("ひばり"):
			await _handle_wounded_lark()
		elif nm.contains("砂時計"):
			await _handle_reverse_hourglass()
		return

	# --- m60 砂粒のなかの世界（外伝） ---
	if mid == "m60_sunanosoko":
		if nm.contains("書記官"):
			if Game.get_flag("post_archetype_done"):
				await dlg.show_message("忘れられた書記官", "ページが ひとりで 書き足されていく……！\nもう 誰も 没に しない。あんたたちの 歩いた跡が、新しい 聖典だよ。")
			else:
				await dlg.show_message("忘れられた書記官", "ここは『最初の作り手』が 描き損ねた 世界を 放り込んだ 書庫だ。\nヤルダバオトでさえ、最初の設計図の 写しに すぎなかった。\n北へ 行くなら、まずは 中央の『記憶を量る天秤』を 越えなけりゃ ならない。")
		elif nm.contains("鏡"):
			if Game.get_flag("post_archetype_done"):
				await dlg.show_message("ひび割れた鏡の子ども", "鏡のなかの 赤いとり、さっきより ずっと やさしい 目を してる。\nおこっても いいし、わらっても いいんだね。")
			else:
				await dlg.show_message("ひび割れた鏡の子ども", "ひび割れた 鏡を のぞくと、おこった とりが うつるよ。\nでも それは わるいことじゃ ないんだって。\nおこるのは、じぶんを 消されたくないって しょうこだもの。")
		elif nm.contains("詩人"):
			if Game.get_flag("post_archetype_done"):
				await dlg.show_message("折れた羽の詩人", "『一粒の砂に世界があり、一羽の鳥に天がある』――\nようやく 詩の 最後の行が 結ばれたよ。ありがとう、小さな 旅人たち。")
			else:
				await dlg.show_message("折れた羽の詩人", "この砂粒の 奥では、Lv15を 越えても まだ 声と 感情が 伸びていく。\n西の書庫と 東の鏡回廊に 眠る 秘蔵の概念を 集めて、天秤と その奥の影に 備えるといい。")
		elif nm.contains("番人"):
			await dlg.show_message("小さな砂時計の番人", "砂時計を ひっくり返せば、また 新しい一時間が はじまる。\nとりのすから いつでも どの世界へも 飛べるし、真・名もなき製作者の影との 再戦も できるよ。")
		return

	# --- m70 紅白歌合戦会場 ---
	if mid == "m70_kouhaku":
		if nm.contains("ヘーゲル"):
			Game.start_subevent("sub_kouhaku_done")
			var ans_k = await dlg.ask_choice("司会者ヘーゲル", "諸君！ 歴史の理性が ここに 結実した。\nこれより『紅白歌合戦』を 開幕しようか？", ["開幕する（紅白歌合戦を見る）", "まだ じゅんびする"])
			if ans_k != 0:
				await dlg.show_message("司会者ヘーゲル", "ふむ、熟慮も また 弁証法の ひと段階だ。準備ができたら 声をかけたまえ。")
				return
			AudioManager.play_bgm("bgm_kouhaku_wittgenstein")
			var show_lines = [
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "――それでは ただいまより、第∞回『紅白歌合戦』を 開幕する！！"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "まず 紅組の 出場者を 紹介しよう！\n……紅組、出場者――０人！！"},
				{"type": "narration", "text": "赤いスポットライトが、誰も座っていない 真っ赤な椅子を 荘厳に 照らし出す。\n（パチパチパチ……と、どこからか まばらな 拍手が 聞こえた。）"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "みごとだ！ 紅組の「無（非存在）」という テーゼが、ここに 完全に 提示された！"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "続いて 白組の 出場者を 紹介しよう！\n白組、ただ一人の 出場者――ルートヴィヒ・ウィトゲンシュタイン！！"},
				{"type": "narration", "text": "白いスポットライトの なか、ウィトゲンシュタインが マイクの前へ 歩み出る。\n圧縮された ウィーンのピアノが 鳴り響く――。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "１．世界は、成立している ことがらの 総体である。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "２．紅組は ０人である。したがって 紅組は 歌わない。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "３．白組は 私ひとりである。よって 私が マイクの前に 立つ。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "７．語りえぬものについては、沈黙しなければならない。"},
				{"type": "narration", "text": "…………。\n会場じゅうに、極限まで 圧縮された 完璧な 沈黙が 降りた。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "ブラボー！！ なんと 壮大な 弁証法だ！！\n紅組０人の「無」と、白組ひとりの「沈黙」が ぶつかりあい、いま 高次の 止揚（アウフヘーベン）が 成し遂げられた！"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "結果発表！！\n紅組 ０票、白組 １票（ただし 語りえぬため 保留）！！\n――これにて 本日の 紅白歌合戦は、絶対精神の もとに 閉幕とする！"},
			]
			await dlg.play_lines(show_lines)
			var first_k = not bool(Game.get_flag("sub_kouhaku_done"))
			Game.set_flag("sub_kouhaku_done", true)
			if first_k:
				Game.grant_equip("eq_chinmoku")
				Game.birobiro += 300
				Game.check_achievements()
				AudioManager.play_se("se_heal")
				await dlg.show_message("", "【サイドクエスト「紅白歌合戦」クリア！】\n概念「語りえぬもの」と びろびろ 300まい を てにいれた！")
			else:
				await dlg.show_message("司会者ヘーゲル", "何度 観ても、歴史は 二度 くりかえす……いや、それは 別の男の 言葉だったな。ははは！")
		elif nm.contains("ウィトゲンシュタイン"):
			if Game.get_flag("sub_kouhaku_done"):
				await dlg.show_message("ウィトゲンシュタイン", "６．５４　私の 歌を 聴き終えた 者は、最後に それを 梯子のように 投げ捨てなければならない。\n……もっとも、私は ほとんど 沈黙していただけだが。")
			else:
				await dlg.show_message("ウィトゲンシュタイン", "１．白組は 私ひとりである。\n１．１　紅組は ０人である。\n２．司会の ヘーゲルに 話しかければ、開会する。\n７．それ以上は、沈黙する。")
		elif nm.contains("カント"):
			var k_ans = await dlg.ask_choice("審査員カント", "諸君、私は 特別審査員の カントだ。\n無関心な 美的判断力によって 審査せねばならぬが……君は どちらに 票を 投じるかね？", ["白組（ウィトゲンシュタイン）に 投票", "紅組（０人）に 投票", "棄権して 沈黙する"])
			var first_v = str(Game.get_flag("kouhaku_kant_vote", "")) == ""
			if k_ans == 0:
				Game.set_flag("kouhaku_kant_vote", "白組")
				await dlg.show_message("審査員カント", "なるほど、白組か！ 沈黙のうちに 崇高（サブライム）を 見出したわけだな。定言命法に かなった 判断だ。")
			elif k_ans == 1:
				Game.set_flag("kouhaku_kant_vote", "紅組（０人）")
				await dlg.show_message("審査員カント", "ほう、紅組（０人）に 投票するとは！ 経験に 先立つ ア・プリオリな 歌を 聴いたのだな。じつに 興味深い。")
			else:
				Game.set_flag("kouhaku_kant_vote", "沈黙（棄権）")
				await dlg.show_message("審査員カント", "判断を 保留するか。物自体としての 歌合戦は、ついに 認識しえぬと いうことだな。")
			if first_v:
				Game.birobiro += 100
				Game.add_item("i_soramame", 1, "medium")
				await dlg.show_message("", "審査員参加の お礼に びろびろ 100まい と そらまめ（中）を もらった！")
		elif nm.contains("赤い外套"):
			if Game.get_flag("kouhaku_encore_done"):
				await dlg.show_message("赤い外套の客", "……みごとだ。幽霊たちは しばらく 客席の すみで おとなしく 歌を 聴くことに するよ。")
			else:
				var g_ans = await dlg.ask_choice("赤い外套の客", "「ひとつの 幽霊が、この 紅白歌合戦会場を 徘徊している……」\n赤い外套の 客が 立ち上がり、背後に 三つの 影が 浮かび上がった！", ["特別アンコール戦に 挑む！", "あとにする"])
				if g_ans == 0:
					var res_g = await field.start_battle(["e_kyousan_yuurei", "e_kyousan_yuurei", "e_kyousan_yuurei"], true, "")
					if res_g.get("result") == "victory":
						Game.set_flag("kouhaku_encore_done", true)
						Game.birobiro += 300
						Game.add_item("i_tomato", 2, "large")
						await dlg.show_message("司会者ヘーゲル", "おおっ！ 乱入した 幽霊たちを みごとに 止揚したな！\n特別ボーナス：びろびろ 300まい と トマト（大）×2 を 進呈しよう！")
		elif nm.contains("梯子"):
			if Game.get_flag("kouhaku_ladder_done"):
				await dlg.show_message("舞台袖の梯子", "梯子は もう 投げ捨てられ、きれいな 跡だけが 残っている。")
			else:
				var l_ans = await dlg.ask_choice("舞台袖の梯子", "木製の 梯子が 舞台袖に 立てかけてある。\n『登り終えたあとで、この梯子を 投げ捨てなければならない』と 貼紙がある。", ["登って 梯子を 投げ捨てる", "やめておく"])
				if l_ans == 0:
					Game.set_flag("kouhaku_ladder_done", true)
					Game.unspent_sand_grains += 1
					AudioManager.play_se("se_sand_get")
					await dlg.show_message("", "梯子を 登りきって 投げ捨てると、足元から 澄んだ 音が した！\n隠されていた すなつぶ を 1粒 てにいれた！")
		elif nm.contains("まんじゅう"):
			var m_ans = await dlg.ask_choice("紅白まんじゅう売り", "いらっしゃい！ 紅組が ０人だから、赤い まんじゅうが 余っちゃってね。\nよかったら ひとくち 食べていくかい？（無料・いのち全回復）", ["いただく", "またあとで"])
			if m_ans == 0:
				Game.heal_party_full(false)
				AudioManager.play_se("se_heal")
				await dlg.show_message("紅白まんじゅう売り", "はいどうぞ！ 紅白まんじゅうで むれ ぜんいんの いのちが 全回復したよ。\nそれにしても、ウィトゲンシュタインさん ひとりで 紅白やるなんて すごい度胸だよねえ。")
		return

	# --- 新設7マップ（各章4マップ拡張）の住人たち ---
	var extra_npcs = {
		"風車番の老人": "風車が まわるたび、空の 継ぎ目が すこしだけ 軋むんだ。\nあんたも 上ばかり 見ていると 目が まわるよ。",
		"紙飛行機の子ども": "おりがみで ひこうきを 折ったのに、風が 上から 吹きおろしてきて すぐ 落ちちゃうんだ。",
		"糸くず拾い": "作業場から 飛んできた 白い糸くずを 集めてるよ。\nいつか 自分の マフラーを 編むんだ。",
		"温室の庭師": "ここの 花は みんな 造花さ。枯れないかわりに、いい 匂いも しないんだ。",
		"しおれた造花": "（紙で できた 花びらが、湿気で しっとり 垂れ下がっている。）\n「……ほんものの 雨が、どんな 味か しりたいな。」",
		"霧吹きを持つ女": "毎日 ガラスに 霧を 吹くのが わたしの 仕事。\n外が 見えなければ、誰も ここから 出たがらないからね。",
		"鐘撞き鳥": "鐘の 舌を 皇帝に 奪われてから、もう 百年も 音のない 鐘を 撞いているよ。\nでも、耳を 澄ませば 怒りの 響きだけは 聞こえるんだ。",
		"耳をふさぐ鳩": "くるっくー……鳩舎の 揺れが ここまで 響いてくるよ。\n静かな 場所なんて、この世界には ないのかな。",
		"錆びた歯車職人": "さびついた 歯車を 磨いてるんだ。\nいつか この 鐘楼の 時計が また 動きだす 日の ためにね。",
		"盲目の天文学者": "目は 見えないが、星が 減っていく 音は 聞こえる。\n『疑う者』が ひとつ 疑うたび、空から ガラス玉が 落ちるような 音が するのだ。",
		"消えかけの星座": "……わたしは、本当に ここに いるの？\n誰かが まなざしを 向けてくれないと、輪郭が ほどけてしまいそう……。",
		"レンズ磨き": "望遠鏡の レンズを いくら 磨いても、映るのは いつも 鳥籠の 格子ばかりなんだよ。",
		"灯台守の影": "この 灯台の 光は、船を 呼ぶためじゃ ない。\n迷子になった 鳴き声たちが、岸辺へ 帰ってこられるように 点けているんだ。",
		"漂着した手紙売り": "波に 打ち上げられた 宛名のない 手紙ばかり 集めているよ。\nどれも 最後に「ここから 出たい」と 書いてある。",
		"塩まみれのカモメ": "かあ、かあ。この 海の 塩は、全部 誰かの 涙で できてるらしいよ。",
		"濡れた指揮者": "潮が 満ちても、指揮棒だけは 降ろせない。\n沈んだ 聖歌隊の 歌は、まだ 終わっていないからね。",
		"楽譜を拾う子ども": "波の あいだに 落ちていた 楽譜を ひろったよ。\n音符が ぜんぶ 小さな 鳥の かたちを してるんだ。",
		"潮風のオルガン弾き": "鍵盤の 半分は 塩で 固まっちまった。\nでも 残った 音だけでも、神さまへの 歌は 弾けるさ。",
		"格子を数える鳥": "一本、二本、三本……数えきれないほど 太い 鉄格子だ。\nそれでも、すき間の 向こうから 風は ちゃんと 吹いてくるよ。",
		"落ちた羽の収集家": "ここで 拾った 赤い羽は、どれも 触ると ほのかに 温かいんだ。\nきっと、諦めなかった 鳥たちの 羽なんだろうね。",
		"空の修理屋": "空の ひび割れを 繕いに 来たんだが……もう 俺の 手には 負えないな。\nこの 籠は、もうすぐ 開くんだろう。",
		"風を袋に詰める男": "風車の 羽根が こぼした 風を、紙袋に 詰めて 売ってるんだ。\n開けると たいてい「ため息」に 変わっちまうんだけどね。",
		"ガラスを拭く少年": "ぼくが ガラスを 拭くと、すぐ お姉さんが 霧吹きで 曇らせるんだ。\nどっちが 先に 根負けするか、まいにち 勝負してるよ。",
		"音を拾い集める老婆": "鐘楼の 下に 落ちた 鳴りそこないの 音を、エプロンに 拾い集めて いるんだよ。\nほら、耳を 近づけると かすかに『ごおん』って 言うだろう？",
		"星図を食べる虫飼い": "わたしの 虫は 星座の 線だけを 食べるんだ。\nだから 最近の 夜空は、点ばかりで つながって いないんだよ。",
		"波の数を数える男": "三万四千二百十二……いや、いまの 波は さっきと 同じ 声だったな。\n同じ 声は 二回 数えない きまりなんだ。",
		"声のないソプラノ": "（くちびる だけが 静かに うごいている。……声は 聞こえないのに、胸の あたりが すこし 温かくなった。）",
		"外の空を夢見る見張り": "格子の 外側には、天井のない 空が あるらしいぜ。\nもし 本当に そうなら、鳥は どこまで 飛んでも ぶつからないんだな。",
	}
	for k in extra_npcs.keys():
		if nm.contains(k):
			await dlg.show_message(k, str(extra_npcs[k]))
			return


# =========================================================
# SPECIFIC STORY & SUBEVENT HANDLERS
# =========================================================
func _handle_namekuji_hole() -> void:
	if not Game.get_flag("ch2_koorogi_joined"):
		await dlg.play_section("2-2")
		Game.add_party_member("koorogi")
		Game.set_flag("ch2_koorogi_joined", true)
		field._rebuild_followers()
		await dlg.show_message("", "なめくじが むれに くわわった！")
	else:
		await dlg.show_message("", "なめくじの 穴だ。かべの おくから すずしい かぜが する。")


func _handle_s1_surveyor(which: String) -> void:
	if Game.get_flag("sub_sokuryou_done"):
		var k = "蟻の測量士" if which == "ant" else "鷲の測量士"
		await dlg.show_message(k, Data.dialogue.get("npc_repeat_lines", {}).get(k, "47だ。"))
		return
	Game.start_subevent("sub_sokuryou_done")
	Game.set_flag("s1_talked_" + which, true)
	if Game.get_flag("s1_talked_ant") and Game.get_flag("s1_talked_eagle"):
		await dlg.play_section("S1")
		Game.set_flag("sub_sokuryou_done", true)
		Game.grant_equip("eq_uso")
		await dlg.show_message("", "概念「うそ」を てにいれた！")
	else:
		var spk = "蟻の測量士" if which == "ant" else "鷲の測量士"
		await dlg.show_message(spk, "アリの 1インチと 鷲の 1マイルは おなじ ながさだ！ むこうの 測量士にも きいて みろ！")


func _handle_caterpillar() -> void:
	# Also starts S16 trade chain (stage 0 -> 1: 糸くず)
	if int(Game.get_flag("s16_stage", 0)) == 0:
		Game.set_flag("s16_stage", 1)
		Game.start_subevent("sub_warashibe_done")
		await dlg.show_message("葉の上の毛虫", "……あ、これ「糸くず」を あげるね。だれか ほしがる ひとが いるかも。")
	if Game.get_flag("sub_kemushi_done"):
		await dlg.show_message("葉の上の毛虫", "……そう。もう とばないのね。")
		return
	if Game.get_flag("s2_butterfly_found"):
		await dlg.play_section("S2")
		Game.set_flag("sub_kemushi_done", true)
		var cnt = Game.collect_babe("babe_sub_s2")
		await dlg.show_message("", "なみだのみどりごを てにいれた！（%d／12）" % cnt)
		return
	var c = int(Game.get_flag("s2_talk_count", 0)) + 1
	Game.set_flag("s2_talk_count", c)
	if c >= 3:
		Game.set_flag("s2_started", true)
		Game.start_subevent("sub_kemushi_done")
		await dlg.show_message("葉の上の毛虫", "ねえ、大きな花の 天国を 3つ のぞいて、わたしの おかあさん（ちょうちょ）を さがして くれる？")
	else:
		await dlg.show_message("葉の上の毛虫", "（母親の 声で くりかえす）……そこへ おいき。鳩の ふるえる ところへ。（%d／3）" % c)


func _handle_lamb_and_s6() -> void:
	if not Game.get_flag("ev_2_3_seen"):
		Game.set_flag("ev_2_3_seen", true)
		await dlg.play_section("2-3")
	# S16 trade chain step 3: 鳩の羽 -> 子羊の鈴
	if int(Game.get_flag("s16_stage", 0)) == 2:
		Game.set_flag("s16_stage", 3)
		await dlg.show_message("子羊", "きれいな 鳩の羽ね。かわりに「子羊の鈴」を あげるわ。")
	if Game.get_flag("sub_kohitsuji_done"):
		await dlg.show_message("子羊", Data.dialogue.get("npc_repeat_lines", {}).get("子羊", "きょうも ゆるしたの。"))
		return
	if Game.get_flag("s6_has_handle"):
		await dlg.play_section("S6")
		Game.set_flag("sub_kohitsuji_done", true)
		Game.grant_equip("eq_kanashimi")
		await dlg.show_message("", "概念「かなしみ」を てにいれた！")
	else:
		Game.set_flag("s6_started", true)
		Game.start_subevent("sub_kohitsuji_done")
		await dlg.show_message("子羊", "この子（刃だけのナイフ）の 柄を さがして ほしいの。地獄の底の くらい通りに いる「にくやのかげ」が もって いるわ。")


func _handle_s7_mocker() -> void:
	if Game.get_flag("sub_azakeru_done"):
		await dlg.show_message("", "そこには もう、笑う者は いない。")
		return
	Game.start_subevent("sub_azakeru_done")
	var cnt = int(Game.get_flag("s7_talk_count", 0)) + 1
	Game.set_flag("s7_talk_count", cnt)
	if cnt < 5:
		await dlg.show_message("あざける者", "ははは、赤子の しんこう なんて ばかばかしい！（はなしかける たびに 男は としを とっていく…… %d／6）" % cnt)
	elif cnt == 5:
		await dlg.show_message("あざける老人", "……げほっ。わらいかたを わすれて しまった……（5／6）")
	else:
		await dlg.play_section("S7")
		Game.set_flag("sub_azakeru_done", true)
		Game.grant_equip("eq_osanago")
		var bcnt = Game.collect_babe("babe_sub_s7")
		await dlg.show_message("", "概念「おさなごの信」と なみだのみどりご（%d／12）を てにいれた！" % bcnt)


func _handle_cockpit_ring() -> void:
	# S9 Cockfighting Ring! Rank 1 in Ch2 (5 consecutive bouts), Rank 2 in Ch4 (Golden Spur)!
	if Game.chapter >= 4 and Game.get_flag("s9_rank1_done") and not Game.get_flag("sub_toukei_done"):
		var ans2 = await dlg.ask_choice("闘鶏場・ランク2", "金の蹴爪 に いどみますか？", ["いどむ", "やめる"])
		if ans2 == 0:
			var res = await field.start_battle(["b_kinnokezume"], true, "toukei_r2")
			if res.get("result") == "victory":
				Game.set_flag("sub_toukei_done", true)
				Game.set_flag("sand_sub_s9", true)
				Game.unspent_sand_grains += 1
				await dlg.play_section("S9")
				await dlg.show_message("", "すなつぶ（つばさ）を てにいれた！")
		return
	if not Game.get_flag("s9_rank1_done"):
		Game.start_subevent("sub_toukei_done")
		var ans = await dlg.ask_choice("闘鶏場・ランク1", "蹴爪の雄鶏 たちと 5れんせん しますか？", ["いどむ", "やめる"])
		if ans == 0:
			for bout in range(1, 6):
				await dlg.show_message("座長（ミミズク）", "だい %d せん、はじめっ！" % bout)
				var res = await field.start_battle(["e_ondori"] if bout < 4 else ["e_ondori", "e_ondori"], false, "toukei_r1")
				if res.get("result") != "victory":
					return
			Game.set_flag("s9_rank1_done", true)
			await dlg.show_message("座長（ミミズク）", "みごと ランク1 せいは！ 終章で さかさの砂時計から もどって くれば、ランク2「金の蹴爪」が まって いるぞ！")
	else:
		await dlg.show_message("座長（ミミズク）", "ランク1は せいは ずみだ。終章に なったら 砂時計から もどって こい！")


func _handle_starved_dog() -> void:
	# S16 trade chain step 4: 子羊の鈴 -> 犬の骨
	if int(Game.get_flag("s16_stage", 0)) == 3:
		Game.set_flag("s16_stage", 4)
		await dlg.show_message("うえた犬", "すずの おと……かわりに「犬の骨」を どうぞ。")
	if Game.get_flag("ch3_dog_fed"):
		await dlg.show_message("うえた犬", Data.dialogue.get("npc_repeat_lines", {}).get("うえた犬", "うえて いない ふりは じょうずに なる。"))
		return
	var crumbs = Game.get_item_count("i_pankuzu")
	if crumbs >= 3:
		Game.remove_item("i_pankuzu", 3)
		Game.set_flag("ch3_dog_fed", true)
		AudioManager.play_se("se_ok")
		await dlg.show_message("うえた犬", "（パンくずを 3つ わたした。犬は ゆっくり たべ、天国の門が ひらいた！）")
	else:
		await dlg.show_message("うえた犬", "……おなかが すいた。門の まえの 町に おちて いる パンくずを 3つ ほしい……（いま %d／3）" % crumbs)


func _handle_widows_cat() -> void:
	# S16 trade chain step 5: 犬の骨 -> 猫のひげ
	if int(Game.get_flag("s16_stage", 0)) == 4:
		Game.set_flag("s16_stage", 5)
		await dlg.show_message("未亡人の猫", "ほね……まあ、ありがとう。おれいに「猫のひげ」を あげるわ。回廊の 子どもと 老人に みせて ごらん。")
	if Game.get_flag("ch3_cat_fed"):
		await dlg.show_message("未亡人の猫", Data.dialogue.get("npc_repeat_lines", {}).get("未亡人の猫", "まつのは なれて いるの。"))
		return
	if not Game.get_flag("ch3_dog_fed"):
		await dlg.show_message("未亡人の猫", "さきに 門の いぬに パンくずを 3つ あげて おやり。わたしの ぶんは、門の むこうの パン屋に あるわ。")
		return
	if Game.get_item_count("i_pankuzu") >= 1:
		Game.remove_item("i_pankuzu", 1)
		Game.set_flag("ch3_cat_fed", true)
		Game.grant_equip("eq_mazushisa")
		await dlg.play_section("3-2")
		await dlg.show_message("", "むれ ぜんいんの さいだい いのちが +10% あがった！\n概念「まずしさ」を てにいれた！")
	else:
		await dlg.show_message("未亡人の猫", "門の むこうの パン屋の 棚に、4つめの パンくずが あるはずよ。")


func _run_subevent_s13() -> void:
	Game.start_subevent("sub_maigo_done")
	await dlg.play_section("S13")
	Game.set_flag("sub_maigo_done", true)
	Game.grant_equip("eq_hikari")
	Game.sync_member_skills(Game.get_party_member("kami"))
	await dlg.show_message("", "概念「ひかり」を てにいれた！\n神は うた「ハレルヤ」を おぼえた！")


func _handle_wounded_lark() -> void:
	if not Game.get_flag("learned_orimono"):
		await dlg.play_section("4-2")
		Game.set_flag("learned_orimono", true)
		Game.sync_member_skills(Game.get_party_member("beni"))
		Game.set_flag("s18_started", true)
		Game.start_subevent("sub_hibari_done")
		field._rebuild_map_objects()
		await dlg.show_message("", "%s は 最終うた「よろこびとかなしみのおりもの」を おぼえた！\n（波が ひいた ときに 浜に うちあがる「ひばりの羽」を 3まい 集めて 渡すと、さらなる 助けが 得られます）" % Game.hero_name)
		var lark_guide = [
			{"type": "dialogue", "speaker": "傷ついたひばり", "text": "……ヤルダバオトは、この浜の 西の防波堤の 先――『果ての灯台』と『沈んだ聖歌隊の島』を 越えた『鳥籠のふち』の 右奥に いるよ。"},
			{"type": "dialogue", "speaker": "傷ついたひばり", "text": "ただし、そのまま 行っても 格子は 開かない。『鳥籠のふち』に 棲む 7種類の 被造物を すべて 倒した あとで なければ、ヤルダバオトには 挑めないんだ。"},
			{"type": "dialogue", "speaker": "傷ついたひばり", "text": "まずは『鳥籠のふち』へ 向かい、7種類の 敵を すべて 打ち倒しておいで。終わったら 鳥籠のふちの 右奥で、ヤルダバオトと 決着を つけるんだ。"},
		]
		await dlg.play_lines(lark_guide)
		return
	if not Game.get_flag("sub_hibari_done") and int(Game.get_flag("s18_feather_count", 0)) >= 3:
		await dlg.play_section("S18")
		Game.set_flag("sub_hibari_done", true)
		await dlg.show_message("", "ヤルダバオト戦で 毎ひとまばたきの 終わりに むれ全員の いのちが 5% 回復する ように なった！")
		return
	var rc = Game.get_cage_rim_defeated_count()
	if not Game.get_flag("final_done") and not Game.get_flag("game_cleared"):
		if rc < 7:
			await dlg.show_message("傷ついたひばり", "ヤルダバオトは『鳥籠のふち』の 右奥に いるよ。\n鳥籠のふちの 敵は、いま %d／7種類 倒しているね。あと %d種類 すべて 倒してから 挑むんだ。\n（西の防波堤から『果ての灯台』→『沈んだ聖歌隊の島』→『鳥籠のふち』、または とりのすの移動から 行けるよ）" % [rc, 7 - rc])
		else:
			await dlg.show_message("傷ついたひばり", "鳥籠のふちの 7種類の 敵を すべて 打ち倒したんだね！\nもう 封印は 解けているはずだ。『鳥籠のふち』の 右奥へ 行き、ヤルダバオトと 決着を つけておいで！")
		return
	await dlg.show_message("傷ついたひばり", Data.dialogue.get("npc_repeat_lines", {}).get("ひばり", "うたえない あいだ、そらは だまって いる。"))


func _handle_reverse_hourglass() -> void:
	if not Game.get_flag("ev_4_3_seen"):
		Game.set_flag("ev_4_3_seen", true)
		await dlg.play_section("4-3")
	var ans = await dlg.ask_choice("さかさの砂時計", "なにを しますか？", [
		"これまでの 場所へ もどる",
		"台座の本「四体」を よむ",
		"やめる"
	])
	if ans == 1:
		await field.open_book("book_16")
		return
	if ans != 0:
		return
	var dests = [
		["m00_hakoniwa", Vector2i(14, 3), "はこにわ（序章）"],
		["m10_meadow", Vector2i(6, 22), "野の花の草原（第1章）"],
		["m11_web", Vector2i(21, 36), "糸の作業場（第1章）"],
		["m20_dovecote_1f", Vector2i(8, 45), "ふるえる鳩舎（第2章）"],
		["m21_hell", Vector2i(20, 4), "地獄の底（第2章）"],
		["m30_gate", Vector2i(21, 14), "天国の門（第3章）"],
		["m31_corridor", Vector2i(34, 16), "またたく回廊（第3章）"],
		["m31_corridor", Vector2i(66, 16), "疑いの玉座の手前（第3章）"],
	]
	var labels = dests.map(func(x): return x[2])
	labels.append("やめる")
	var pick = await dlg.ask_choice("さかさの砂時計", "どの ときへ もどりますか？", labels)
	if pick >= 0 and pick < dests.size():
		Game.hourglass_return_active = true
		Game.mohemohe_shift += 1
		Game.change_to_field(dests[pick][0], dests[pick][1])
