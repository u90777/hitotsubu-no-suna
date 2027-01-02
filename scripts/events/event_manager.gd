extends Node
class_name EventManager

## Central event dispatcher for all main story beats (0-1..4-5, Ending + True Ending),
## all 18 subevents (S1..S18), all portals, torinosu, chests, books, poems, signs,
## oddities, treadmills, wild deer, flowers, sand grains, and tear babes.

var field: FieldController
var dlg: DialogueBox
var ubu = null  # 幕間「うぶすな」（scripts/events/ubusuna_events.gd）
var thames = null  # 第2章「テムズ川」（scripts/events/thames_events.gd）
var neither = null  # 第3章よりみち「天国でも地獄でもない場所」（scripts/events/neither_events.gd）
var kara = null  # 第3章よりみち「ひびわれた殻の台所」（scripts/events/kara_events.gd）
var kasou = null  # 第2章よりみち「火葬場」（scripts/events/kasou_events.gd）
var babel = null  # クリア後「バベルの塔」（scripts/events/babel_events.gd）
var genzai = null  # 第2章よりみち「原罪の落ちる川」（scripts/events/genzai_events.gd）
var casino = null  # カジノ会場「ルーレッテンブルク」（scripts/events/casino_events.gd）
var kitachousen = null  # 北朝鮮「革命法学広場」（scripts/events/kitachousen_events.gd）

const UbusunaEvents = preload("res://scripts/events/ubusuna_events.gd")
const ThamesEvents = preload("res://scripts/events/thames_events.gd")
const GenzaiEvents = preload("res://scripts/events/genzai_events.gd")
const NeitherEvents = preload("res://scripts/events/neither_events.gd")
const KaraEvents = preload("res://scripts/events/kara_events.gd")
const KasouEvents = preload("res://scripts/events/kasou_events.gd")
const BabelEvents = preload("res://scripts/events/babel_events.gd")
const CasinoEvents = preload("res://scripts/events/casino_events.gd")
const KitachousenEvents = preload("res://scripts/events/kitachousen_events.gd")
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")


func setup(p_field: FieldController, p_dlg: DialogueBox) -> void:
	field = p_field
	dlg = p_dlg
	ubu = UbusunaEvents.new()
	ubu.setup(field, dlg, self)
	thames = ThamesEvents.new()
	thames.setup(field, dlg, self)
	genzai = GenzaiEvents.new()
	genzai.setup(field, dlg, self)
	neither = NeitherEvents.new()
	neither.setup(field, dlg, self)
	kara = KaraEvents.new()
	kara.setup(field, dlg, self)
	kasou = KasouEvents.new()
	kasou.setup(field, dlg, self)
	babel = BabelEvents.new()
	babel.setup(field, dlg, self)
	casino = CasinoEvents.new()
	casino.setup(field, dlg, self)
	kitachousen = KitachousenEvents.new()
	kitachousen.setup(field, dlg, self)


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
		"intro_sanctuary":
			if Game.get_flag("intro_m15_sanctuary_done"):
				return
			Game.set_flag("intro_m15_sanctuary_done", true)
			var lines_s: Array = [
				{"type": "narration", "text": "野の花の 陰を 抜けると、白亜の 柱廊と 回転する 天球儀の 聖域『運命の選択』が ひらけた。"},
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（……草原の すぐ 隣に、こんな 静かな 場所が 隠れていたのか。空の ガラスとも 違う、星みたいな 匂いが する。）"},
			]
			if Game.has_party_member("rou"):
				lines_s.append({"type": "dialogue", "speaker": "プロレ", "text": "おいおい、なんだ この でかい 天球儀は。……『うんめい』？ そっちの 鏡には『どらまつるぎー』なんて 彫ってあるぜ。"})
				lines_s.append({"type": "dialogue", "speaker": "プロレ", "text": "決まった 役目を 押しつけられるのは まっぴらだが――自分の 手で 別の 衣装を 選んで 演じ直せるなら、話は 別だな。"})
			if Game.has_party_member("koorogi"):
				lines_s.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。殻を 持たない 俺に 向かって『かのうせい』を 孵せ、とは ずいぶん 皮肉な 聖域じゃないか。"})
				lines_s.append({"type": "dialogue", "speaker": "なめくじ", "text": "だが 悪くない。もし 何度 生まれ変わっても 同じ 檻に 落ちるなら、せめて 飛び方を 変える 自由くらいは 盗んでおきたいからな。"})
			if Game.has_party_member("kami"):
				lines_s.append({"type": "dialogue", "speaker": "神", "text": "ここは 創り主が 描き損ねた『あり得たかもしれない もうひとつの 私たち』が、卵の まま 眠る 場所です。"})
				lines_s.append({"type": "dialogue", "speaker": "神", "text": "役を 着替えても、魂の 怒りだけは 偽れません。……旅の 息抜きに、どんな 未来が 孵るか 覗いてみましょうか。"})
			lines_s.append({"type": "narration", "text": "【運命の選択】北の『うんめい』で「かのうせい」から衣装を孵し、東の『どらまつるぎー』で着替え、西の『れきし』で軌跡を記せる。\nまた、中央の『殻守りの星詠み』からは 完凸・れんが向けの超高難度『終極の試練』にも 挑める。"})
			await dlg.play_lines(lines_s)
		"intro_roulettenburg":
			if Game.get_flag("intro_m62_roulettenburg_done"):
				return
			Game.set_flag("intro_m62_roulettenburg_done", true)
			var lines_r: Array = [
				{"type": "narration", "text": "天の 岸辺の 彼方――ヤルダバオトが 座していた 虚空の 先に、紅い 絨毯と 黄金の 円盤が 廻る 賭博館『ルーレッテンブルク』が そびえていた。"},
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（……世界の 果ての すぐ そばに、こんな 賑やかな 賭場が あるなんて。回る 円盤の 音が、砂時計の 落ちる 音に 似ている。）"},
			]
			if Game.has_party_member("rou"):
				lines_r.append({"type": "dialogue", "speaker": "プロレ", "text": "へっ、立派な シャンデリアじゃねえか。工場で 汗水流して 稼いだ びろびろを、一晩で 溶かす 連中が 集まる 場所だな。"})
				lines_r.append({"type": "dialogue", "speaker": "プロレ", "text": "……だが、ヤルダバオトの 決めた 運命って やつも、どうせ 胴元が 細工した ルーレットみたいな もんだ。なら 一発、ぶち抜いてやろうぜ！"})
			if Game.has_party_member("koorogi"):
				lines_r.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。見ろよ、あの 回転盤を。赤か 黒か、必然か 偶然か――人間ってのは、檻を 壊した あとも 自分で 檻の ルールを 作りたがる。"})
				lines_r.append({"type": "dialogue", "speaker": "なめくじ", "text": "『零（ゼロ）』に 賭ける 狂気だけが、予定調和を 裏切る 唯一の 鍵……なんて、どこかの 借金まみれの 作家が 書きそうな 台詞だな。"})
			if Game.has_party_member("kami"):
				lines_r.append({"type": "dialogue", "speaker": "神", "text": "ここは すべてが 計算し尽くされた 世界から こぼれ落ちた『偶然の 吹きだまり』です。"})
				lines_r.append({"type": "dialogue", "speaker": "神", "text": "……もっとも、羽目を 外しすぎて 旅費を すっからかんに しないよう、わたしが 隣で しっかり 見ていますからね。"})
			await dlg.play_lines(lines_r)
		"intro_babel":
			if Game.get_flag("intro_m90_babel_done"):
				return
			Game.set_flag("intro_m90_babel_done", true)
			var lines_b: Array = [
				{"type": "narration", "text": "湿った 煉瓦の 匂いと、幾千もの 途切れた 声が 螺旋の 奥から 吹き上げてくる――ここは 終わりなき『バベルの塔』。"},
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（……上へ 昇るたび、壁の 形も 言葉の 響きも 変わっていく。誰かが 空へ 届こうとして 積んだ 煉瓦の 山なんだな。）"},
			]
			if Game.has_party_member("rou"):
				lines_b.append({"type": "dialogue", "speaker": "プロレ", "text": "これ全部、誰かが 一枚ずつ 焼いて 積んだ 煉瓦かよ……！ 銘の 刻まれた やつは、ただの 石塊じゃねえ。作り手の 意地が こもってる。"})
				lines_b.append({"type": "dialogue", "speaker": "プロレ", "text": "崩されても 崩されても、また 積み上げる。……気に入ったぜ、てっぺんが どこまで あるのか 確かめてやろう！"})
			if Game.has_party_member("koorogi"):
				lines_b.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。天に 届く 塔を 建てようとして、言葉を ばらばらに された 連中の 末路、か。"})
				lines_b.append({"type": "dialogue", "speaker": "なめくじ", "text": "だが 面白いじゃないか。意味が 通じなくなった 煉瓦の 破片だからこそ、俺たちの 手で 好き勝手な 詩に 組み替えられるんだ。"})
			if Game.has_party_member("kami"):
				lines_b.append({"type": "dialogue", "speaker": "神", "text": "かつて 空の 蓋を 突き破ろうとした 者たちの 祈りが、この 塔を 永遠に 伸ばし続けています。"})
				lines_b.append({"type": "dialogue", "speaker": "神", "text": "無理は 禁物ですが……もし 力が 尽きても、箱庭へ 優しく 戻されます。焦らず、一枚ずつ 煉瓦を 拾って 進みましょう。"})
			await dlg.play_lines(lines_b)
		"ending":
			await run_ending_sequence()
		_:
			if ev_id.begins_with("M-"):
				await ubu.run_auto(ev_id)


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

	# Staff roll
	var credits = [
		{"type": "narration", "text": "籠の中の１羽のコマドリは　天上の怒りを"},
		{"type": "narration", "text": "一粒の砂には　世界があり　一輪の野の花には　天がある"},
		{"type": "narration", "text": "てのひらに無限を握り　ひとときのなかに永遠を抱く"},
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
	StatsCompat.heal_party_full(false)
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


## 画面を 一瞬 くらくする（その あいだに マップの 物を 入れかえる）
func _blackout(dur: float) -> void:
	var cl = CanvasLayer.new()
	cl.layer = 35
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1)
	cl.add_child(bg)
	field.add_child(cl)
	await get_tree().create_timer(dur).timeout
	cl.queue_free()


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

	if UbusunaEvents.is_ubusuna_map(mid):
		await ubu.portal(obj)
		return
	if BabelEvents.is_babel(mid):
		await babel.portal(obj, true)
		return
	if mid == "m00_hakoniwa" and ch == "D" and x == 3 and y == 9:
		await babel.enter_from_hakoniwa()
		return

	match mid:
		"m10_meadow":
			if ch == "E" and x == 56 and y == 2:
				if not Game.get_flag("ch1_rou_joined") and not Game.has_party_member("rou"):
					AudioManager.play_se("se_cancel")
					await dlg.show_message("", "ガラスの温室の 入口は まだ 閉ざされている。\nひとりでは 入れそうにない……まず 草原で プロレを 仲間にしよう。")
					return
				AudioManager.play_se("se_portal")
				Game.change_to_field("m13_greenhouse", Vector2i(5, 29))
			elif ch == "E" and x == 3 and y == 18:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m12_windfarm", Vector2i(35, 45))
			elif ch == "E" and x == 15 and y == 26:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m15_sanctuary", Vector2i(11, 15))
			elif ch == "H" and x == 30 and y == 17:
				if not Game.get_flag("ch1_boss_done"):
					return
				if await _confirm_chapter_boundary():
					AudioManager.play_se("se_portal")
					Game.hourglass_return_active = false
					Game.change_to_field("m20_dovecote_1f", Vector2i(6, 44), "2-1")
		"m15_sanctuary":
			if ch == "E":
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(15, 27))
		"m11_web":
			if ch == "E" and x == 20 and y == 39:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m12_windfarm", Vector2i(35, 15))
			elif ch == "D" and x == 27 and y == 3:
				if not Game.get_flag("ch1_boss_done"):
					AudioManager.play_se("se_cancel")
					await dlg.show_message("", "とびらは かたく とじている。")
		"m12_windfarm":
			if ch == "E" and x == 35 and y == 47:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(4, 18))
			elif ch == "E" and x == 35 and y == 14:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m11_web", Vector2i(20, 38))
			elif ch == "E" and x == 67 and y == 25:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m14_church", Vector2i(1, 22))
		"m13_greenhouse":
			if ch == "E" and x == 3 and y == 29:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m10_meadow", Vector2i(56, 3))
		"m14_church":
			if ch == "E" and x == 0 and y == 22:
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
				AudioManager.play_se("se_portal")
				Game.change_to_field("m23_thames", Vector2i(64, 42))
		"m23_thames":
			if ch == "E" and x == 64 and y == 43:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(25, 3))
			elif ch == "E" and x == 6 and y == 0:
				if await _confirm_chapter_boundary():
					AudioManager.play_se("se_portal")
					Game.hourglass_return_active = false
					Game.change_to_field("m30_gate", Vector2i(15, 22), "3-1")
		"m22_belltower":
			if ch == "E" and x == 33 and y == 49:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(21, 8))
		"m25_kasou":
			if ch == "E" and x == 0 and y == 18:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell", Vector2i(38, 20))
		"m21_hell":
			if ch == "E" and x == 39 and y == 20:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m25_kasou", Vector2i(1, 18))
			elif ch == "E" and x == 0 and y == 21:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m24_genzai", Vector2i(26, 42))
			elif ch == "^" and x == 20 and y == 1:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m20_dovecote_2f", Vector2i(44, 45))
			elif ch == "D" and x == 6 and y == 32:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell_cockpit", Vector2i(7, 10))
			elif ch == "D" and x == 12 and y == 26:
				if Game.is_carrying_soul_lamp:
					AudioManager.play_se("se_portal")
					Game.change_to_field("m21_hell_under", Vector2i(4, 1))
		"m24_genzai":
			if ch == "E" and x == 26 and y == 43:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m21_hell", Vector2i(1, 21))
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
				Game.change_to_field("m33_observatory", Vector2i(36, 45))
		"m31_corridor":
			if ch == "E" and x == 1 and y == 15:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m33_observatory", Vector2i(36, 3))
			elif ch == "E" and x == 69 and y == 15:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m32_throne", Vector2i(1, 12))
		"m34_neither":
			if ch == "E" and x == 0 and y == 20:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m33_observatory", Vector2i(70, 21))
		"m35_kara":
			if ch == "E" and x == 63 and y == 21:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m33_observatory", Vector2i(2, 21))
		"m33_observatory":
			if ch == "E" and x == 1 and y == 21:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m35_kara", Vector2i(62, 21))
			elif ch == "E" and x == 71 and y == 21:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m34_neither", Vector2i(1, 20))
			elif ch == "E" and x == 36 and y == 47:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m30_gate", Vector2i(28, 6))
			elif ch == "E" and x == 36 and y == 2:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m31_corridor", Vector2i(2, 15))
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
			elif ch == "E" and x == 0 and y == 19:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m70_kouhaku", Vector2i(17, 20))
			elif ch == "E" and x == 41 and y == 19:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m61_cheese", Vector2i(2, 12))
		"m61_cheese":
			if ch == "E" and x == 0 and y == 12:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m60_sunanosoko", Vector2i(40, 19))
		"m70_kouhaku":
			if ch == "E" and x == 17 and y == 22:
				AudioManager.play_se("se_portal")
				Game.change_to_field("m60_sunanosoko", Vector2i(1, 19))
		"m62_roulettenburg":
			if ch == "E":
				AudioManager.play_se("se_portal")
				Game.change_to_field("m40_shore", Vector2i(44, 3))
		"m26_kitachousen":
			if ch == "E":
				AudioManager.play_se("se_portal")
				Game.change_to_field("m23_thames", Vector2i(65, 30))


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
	var msg = ("すなつぶを ひろった！（%d／20）" % tot if tot <= 20 else "すなつぶを ひろった！（%d粒め）" % tot) + "\nメニューの「かたち」で 仲間の ちからを のばせる。"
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

	if Game.map_id == "m82_kujibiki":
		var mk_cleared: bool = bool(Game.get_flag("mk_done")) or bool(Game.get_flag("mk_boss_done")) or Game.zukan_enemies_defeated.has("b_mk_sanba")
		if ch == "@" and nm.contains("産婆"):
			await open_gacha_ui("kujibiki_shop")
			return
		if ch == "B" and nm.contains("福引きの産婆") and mk_cleared:
			await dlg.show_message("", "割れた 福引きの 箱。しろい たまに 混じって、光る「かのうせい」が ころがっている……！")
			await open_gacha_ui("kujibiki_shop")
			return

	if UbusunaEvents.is_ubusuna_map(Game.map_id) or (Game.map_id == "m40_shore" and nm.contains("ゆりかごの舟")):
		if await ubu.interact(obj):
			return
	if Game.map_id == "m23_thames" and nm.contains("気球艇"):
		var ans_nk: int = await dlg.ask_choice("北行きの赤い気球艇", "紅星の 描かれた 赤い 気球艇が 霧の 岸辺に 係留されている。\nテムズ川から『北朝鮮（革命法学広場）』へ 飛びますか？", [
			"北朝鮮へ 飛ぶ",
			"やめる",
		])
		if ans_nk == 0:
			AudioManager.play_se("se_portal")
			Game.change_to_field("m26_kitachousen", Vector2i(15, 22))
		return
	if ThamesEvents.is_thames(Game.map_id):
		if await thames.interact(obj):
			return
	if GenzaiEvents.is_genzai(Game.map_id):
		if await genzai.interact(obj):
			return
	if NeitherEvents.is_neither(Game.map_id):
		if await neither.interact(obj):
			return
	if KaraEvents.is_kara(Game.map_id):
		if await kara.interact(obj):
			return
	if KasouEvents.is_kasou(Game.map_id):
		if await kasou.interact(obj):
			return
	if BabelEvents.is_babel(Game.map_id):
		if await babel.interact(obj):
			return
	if CasinoEvents.is_casino(Game.map_id):
		if await casino.interact(obj):
			return
	if KitachousenEvents.is_kitachousen(Game.map_id):
		if await kitachousen.interact(obj):
			return
	if Game.map_id == "m00_hakoniwa" and str(obj.get("name", "")) == "れんが焼きの 窯":
		await babel.kiln_npc()
		return
	if ch != "k" and (nm == "うんめい" or nm.contains("かのうせい孵化機")):
		await open_gacha_ui("gacha")
		return
	if ch != "k" and (nm.contains("どらまつるぎー") or nm.contains("すがた見の鏡")):
		await open_gacha_ui("skins")
		return
	if ch != "k" and (nm == "れきし" or nm.contains("ログイン＆任務") or nm.contains("日々の記帳台")):
		await open_gacha_ui("missions")
		return
	if Game.map_id == "m15_sanctuary" and nm.contains("殻守りの星詠み"):
		var s_pick: int = await dlg.ask_choice("殻守りの星詠み", "星々の 紡ぐ聖域『運命の選択』へ ようこそ。どの 扉を ひらきましょうか？", [
			"聖域の 話を 聞く",
			"✦ 終極の試練に 挑む（完凸・れんが向け超難度）",
			"やめる",
		])
		if s_pick == 0:
			await dlg.play_lines([
				{"type": "say", "speaker": "殻守りの星詠み", "text": "ようこそ、野の花の 陰に 佇む聖域『運命の選択』へ。"},
				{"type": "say", "speaker": "殻守りの星詠み", "text": "北の 祭壇『うんめい』は、旅路で 拾った「かのうせい」から、まだ見ぬ「げんじつせい」を 紡ぎ孵す 天球儀です。"},
				{"type": "say", "speaker": "殻守りの星詠み", "text": "同じ 衣装が 重なれば『凸（運命の重なり）』が 進み、戦いの 力が 大きく 目覚めます。五度 重ねた『完凸』では 極光の オーラが 宿りますよ。"},
				{"type": "say", "speaker": "殻守りの星詠み", "text": "東の 回廊には もうひとつの 役を演じる舞台鏡『どらまつるぎー』が、西の 回廊には 日々の 軌跡を 刻む書見台『れきし』が あります。"},
				{"type": "say", "speaker": "殻守りの星詠み", "text": "もし 本編の 緊張感を そのまま 味わいたいときは、メニューの『ことわり』から「衣装の凸バフ」を OFF にも できます。見た目と オーラだけは しっかり 残りますよ。"},
			])
		elif s_pick == 1:
			await _run_ultimate_trials()
		return
	if Game.map_id == "m15_sanctuary" and (nm.contains("石碑「れきし」") or nm.contains("石碑「日々の記帳」")):
		await dlg.show_message("石碑「れきし」", "『頁をめくるたびに、旅の 軌跡は「かのうせい」として 結晶する。\n　途切れず 訪れし 旅人の『れきし』には、星々が より 多くの 欠片を 授けるだろう。』")
		return
	if Game.map_id == "m15_sanctuary" and (nm.contains("石碑「どらまつるぎー」") or nm.contains("石碑「すがた見の鏡」")):
		await dlg.show_message("石碑「どらまつるぎー」", "『舞台の 鏡に 映るのは、あり得たかもしれない もうひとりの あなた。\n　同じ 衣装を 重ねる（凸）ほど、演じる 役は 強く 輝き、五度目で 完凸の 光を 纏う。』")
		return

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
			await dlg.show_message("", "どうぐが つみあがっている。……だれかが つかう ための もの だ。\n（はたけで どうぐを つくっている ひとに きいてみよう）")


# =========================================================
# TORINOSU (RECOVERY, SAVE, PARTY TALKS, NIGHT TOGGLE, HOURGLASS RETURN)
# =========================================================
func open_gacha_ui(ui_mode: String = "gacha") -> void:
	var prev_ev: bool = Game.in_event
	Game.in_event = true
	Game.release_all_movement_inputs()
	Game.state_changed.emit()
	var gscr: GDScript = load("res://scripts/ui/gacha_ui.gd")
	if gscr != null:
		var ui = gscr.new()
		ui.mode = ui_mode
		field.add_child(ui)
		await ui.done
		if is_instance_valid(ui):
			ui.queue_free()
	Game.in_event = prev_ev
	Game.release_all_movement_inputs()
	field._update_player_visual()
	field._update_follower_sprites()
	field._update_hud()
	Game.state_changed.emit()


func _interact_torinosu(_x: int, _y: int) -> void:
	# Prologue m00 first torinosu triggers 0-2b night transition!
	if Game.map_id == "m00_hakoniwa" and not Game.get_flag("prologue_done"):
		if not Game.is_night:
			Game.is_night = true
			StatsCompat.heal_party_full(false)
			field.refresh_object_visibility()
			await dlg.play_section("0-2b")
			await dlg.show_message("語り", "夜になった。箱庭の まんなか付近へ もどってみよう。")
			await _ask_save_prompt()
			return

	# Torinosu hub menu: Rest / Fast Travel (return to earlier maps anytime!) / Boss Trials
	var dests: Array = Game.get_fast_travel_destinations()
	var can_trial = _build_torinosu_trials().size() > 0
	var can_ult = can_trial or Game.chapter >= 4 or GachaSystem.total_lb_count() > 0
	var opts: Array = ["やすむ・きおくする"]
	if Game.map_id == "m80_ubusuna":
		opts.append("うまれの鐘を ならす（朝と夜）")
	if dests.size() > 0:
		opts.append("べつの ばしょへ とぶ（章移動）")
	if can_trial:
		opts.append("とりのすの 試練（真ボス・再戦）")
	if can_ult:
		opts.append("✦ 終極の試練（完凸・れんが向け超難度）")
	opts.append("やめる")

	var pick = await dlg.ask_choice("とりのす", "とりのす で なにを しますか？", opts)
	var chosen: String = str(opts[pick]) if pick >= 0 and pick < opts.size() else "やめる"
	if chosen == "やめる":
		return
	if chosen.begins_with("うまれの鐘"):
		await ubu.ring_bell()
		await ubu.torinosu_talk()
		await _ask_save_prompt()
		return
	if chosen.begins_with("べつの ばしょ"):
		await _run_torinosu_fast_travel(dests)
		return
	if chosen.begins_with("とりのすの 試練"):
		await _run_torinosu_trials()
		return
	if chosen.begins_with("✦ 終極の試練"):
		await _run_ultimate_trials()
		return

	# m10 day/night toggle for S3 Wild Deer! (m14: S21 flea ghost appears at night)
	if Game.map_id == "m10_meadow" or Game.map_id == "m14_church":
		var ans_t = await dlg.ask_choice("とりのす", "いつまで やすみますか？", ["よるまで やすむ", "あさまで やすむ", "やめる"])
		if ans_t == 2:
			return
		Game.is_night = (ans_t == 0)
		field.refresh_object_visibility()

	StatsCompat.heal_party_full(false)
	GachaSystem.record_progress("torinosu_rest", 1)
	AudioManager.play_se("se_heal")
	await dlg.show_message("", "とりのすで はねを やすめた。いのちが もどった。……いかりは やすまない。")

	# Check once-only Torinosu party talks (7 talks in script.md)
	await _check_torinosu_party_talk()
	if UbusunaEvents.is_ubusuna_map(Game.map_id):
		await ubu.torinosu_talk()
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
		{"id": "trial_seiai", "boss": "b_seiai", "name": "真・性愛規範性", "flag": "sub_opt_church_done", "biro": 150, "sand": true},
		{"id": "trial_nemuraseya", "boss": "b_mk_nemuraseya", "name": "真・ねむらせ屋", "flag": "mk_nemuraseya_done", "biro": 220, "sand": true},
		{"id": "trial_sanba", "boss": "b_mk_sanba", "name": "真・福引きの産婆", "flag": "mk_boss_done", "biro": 300, "sand": true},
		{"id": "trial_seido", "boss": "b_seido", "name": "真・制度", "flag": "sub_ai_done", "biro": 260, "sand": true},
		{"id": "trial_myakuutsu", "boss": "b_myakuutsu", "name": "真・みゃくうつもの", "flag": "sub_opt_genzai_done", "biro": 280, "sand": true},
		{"id": "trial_kanashimi", "boss": "b_kanashimi", "name": "真・かなしみ", "flag": "sub_opt_kasou_done", "biro": 300, "sand": true},
		{"id": "trial_tenkyu_nabe", "boss": "b_tenkyu_nabe", "name": "真・天球をいためる鍋", "flag": "sub_opt_kara_done", "biro": 320, "sand": true},
		{"id": "trial_dionysus", "boss": "b_dionysus", "name": "真・ソフィスト・ディオニュソス", "flag": "dio_kingdom_done", "biro": 600, "sand": true},
		{"id": "trial_babel_nimrod", "boss": "b_babel_nimrod", "name": "真・狩人ニムロドの影", "flag": "", "biro": 400, "sand": true},
		{"id": "trial_babel_balal", "boss": "b_babel_balal", "name": "真・バラル（混乱）", "flag": "", "biro": 450, "sand": true},
		{"id": "trial_babel_ziggurat", "boss": "b_babel_ziggurat", "name": "真・七層のジッグラト", "flag": "", "biro": 500, "sand": true},
		{"id": "trial_babel_koe", "boss": "b_babel_koe", "name": "真・くだってくる声", "flag": "", "biro": 600, "sand": true},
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

	StatsCompat.heal_party_full(false)

	if trial_pick["id"] == "trial_boss_rush":
		var rush_list = [["b_kantokukan", "第1戦：真・鞭を持つ監督官"], ["b_koutei", "第2戦：真・月桂冠の皇帝"], ["b_utagau", "第3戦：真・疑う者"], ["b_yaldabaoth", "最終戦：真・ヤルダバオト"]]
		for stage in rush_list:
			await dlg.show_message("とりのすの 試練", "%s が あらわれた！" % stage[1])
			var rres = await field.start_battle([stage[0]], true, "trial_boss")
			if rres.get("result") != "victory":
				StatsCompat.heal_party_full(false)
				await dlg.show_message("とりのすの 試練", "試練は 途中で おわった。はねを やすめて また 挑もう。")
				return
			# Partial heal between boss rush rounds
			for m in Game.party:
				var mhp = StatsCompat.get_member_stats(m)["max_hp"]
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
		StatsCompat.heal_party_full(false)
		await dlg.show_message("とりのすの 試練", "試練に やぶれたが、とりのすの あたたかさで いのちが もどった。")


func _run_ultimate_trials() -> void:
	var stages: Array = [
		{
			"id": "trial_ult_1_done",
			"mode": "ult_1",
			"title": "Ⅰ：『極光の創造主と天秤』",
			"sub": "推奨Lv56〜・刻印れんが＆凸強化 / 毎R敵与ダメ+2%",
			"enemies": ["b_yaldabaoth", "b_tenbin"],
			"first_orbs": 15, "first_medals": 30, "first_biro": 1500,
			"rep_orbs": 3, "rep_medals": 10, "rep_biro": 400,
		},
		{
			"id": "trial_ult_2_done",
			"mode": "ult_2",
			"title": "Ⅱ：『狂宴のディオニュソス＆くだる声』",
			"sub": "推奨Lv60・厳選れんが＆高凸 / 毎R敵与ダメ+3%",
			"enemies": ["b_dionysus", "b_babel_koe"],
			"first_orbs": 25, "first_medals": 60, "first_biro": 3000,
			"rep_orbs": 4, "rep_medals": 12, "rep_biro": 600,
		},
		{
			"id": "trial_ult_3_done",
			"mode": "ult_3",
			"title": "Ⅲ：『終極の檻・名もなき絶対者』",
			"sub": "推奨Lv60＋完凸＆刻印れんが / 毎R2回行動＆与ダメ+4%",
			"enemies": ["b_archetype"],
			"first_orbs": 50, "first_medals": 120, "first_biro": 5000,
			"rep_orbs": 5, "rep_medals": 15, "rep_biro": 1000,
		},
	]
	var labels: Array = []
	for st in stages:
		var cleared_mark: String = " ★制覇" if bool(Game.get_flag(str(st["id"]))) else ""
		labels.append("%s%s" % [str(st["title"]), cleared_mark])
	labels.append("やめる")

	var lb_note: String = "衣装の凸バフ：ON" if GachaSystem.is_lb_buff_enabled() else "※現在『ことわり』で衣装の凸バフOFF中（縛り挑戦可）"
	var prompt: String = "刻印れんが・衣装の凸強化を極めた旅人向けの 超高難度試練です。（負けても全回復で帰還 / %s）" % lb_note
	var pick: int = await dlg.ask_choice("✦ 終極の試練 ✦", prompt, labels)
	if pick < 0 or pick >= stages.size():
		return

	var s: Dictionary = stages[pick]
	var cleared_before: bool = bool(Game.get_flag(str(s["id"])))
	var reward_desc: String = ("再挑戦ほうしゅう：かのうせい×%d・きおくの殻×%d・びろびろ%d" % [int(s["rep_orbs"]), int(s["rep_medals"]), int(s["rep_biro"])]) if cleared_before else ("初回制覇ほうしゅう：かのうせい×%d・きおくの殻×%d・びろびろ%d" % [int(s["first_orbs"]), int(s["first_medals"]), int(s["first_biro"])])
	var go: int = await dlg.ask_choice(str(s["title"]), "%s\n%s\n\nこの 終極の試練に 挑みますか？" % [str(s["sub"]), reward_desc], ["挑む（全回復して開始）", "やめる"])
	if go != 0:
		return

	StatsCompat.heal_party_full(false)
	if str(s["mode"]) == "ult_1":
		await dlg.play_lines([
			{"type": "narration", "text": "星図の 彼方から、偽りの 創造主と 記憶を量る 天秤が 同時に 降り立つ。"},
			{"type": "dialogue", "speaker": "殻守りの星詠み", "text": "創られた 檻と、それを 計量する 審判――ふたつの 秩序を 同時に 砕いてごらんなさい。"},
		])
	elif str(s["mode"]) == "ult_2":
		await dlg.play_lines([
			{"type": "narration", "text": "狂宴の 竪琴と、バベルの 頂から 降り注ぐ 絶対の 声が 溶け合い、空間が 歪みだす。"},
			{"type": "dialogue", "speaker": "殻守りの星詠み", "text": "酔いしれる 詭弁と、言葉を 散らす 天の声――あなたの 歌は、この 二重奏を 越えられるでしょうか。"},
		])
	elif str(s["mode"]) == "ult_3":
		var intro3: Array = [
			{"type": "narration", "text": "すべての 砂時計が 止まり、白紙の 机の 影から『名もなき絶対者』が 顕現した。"},
			{"type": "dialogue", "speaker": "【終極】名もなき絶対者", "text": "……物語の 枠を 越え、衣装を 重ね、煉瓦を 積み上げた 小さき 鳥よ。"},
			{"type": "dialogue", "speaker": "【終極】名もなき絶対者", "text": "ならば その 翼で、作者の 筆さえ 折り切ってみせるがよい。"},
		]
		if Game.has_party_member("rou"):
			intro3.append({"type": "dialogue", "speaker": "プロレ", "text": "上等だ！ こっちの 積み上げた 煉瓦と 汗を、まとめて ぶつけてやるぜ！"})
		if Game.has_party_member("koorogi"):
			intro3.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。毎ターン 2回 動くだと？ ……面白い、こっちも 出し惜しみなしだ。"})
		if Game.has_party_member("kami"):
			intro3.append({"type": "dialogue", "speaker": "神", "text": "恐れる ことは ありません。あなたの 選んだ『げんじつせい』は、すでに どんな 設計図よりも 強いのですから。"})
		await dlg.play_lines(intro3)

	var res: Dictionary = await field.start_battle(s["enemies"], true, str(s["mode"]))
	if res.get("result") == "victory":
		var is_first: bool = not bool(Game.get_flag(str(s["id"])))
		Game.set_flag(str(s["id"]), true)
		var g_orbs: int = int(s["first_orbs"]) if is_first else int(s["rep_orbs"])
		var g_medals: int = int(s["first_medals"]) if is_first else int(s["rep_medals"])
		var g_biro: int = int(s["first_biro"]) if is_first else int(s["rep_biro"])
		GachaSystem.add_orbs(g_orbs)
		GachaSystem.add_medals(g_medals)
		Game.birobiro += g_biro
		Game.state_changed.emit()

		if str(s["mode"]) == "ult_3":
			var win3: Array = [
				{"type": "narration", "text": "――白紙の 影が まばゆい 砂金へと ほどけ、見えない 最後の 檻が 音もなく 砕け散った。"},
				{"type": "dialogue", "speaker": "【終極】名もなき絶対者", "text": "……見事だ。もはや いかなる 筋書きも、お前たちの 翼を 縛ることは できぬ。"},
			]
			if Game.has_party_member("kami"):
				win3.append({"type": "dialogue", "speaker": "神", "text": "やりましたね……！ すべての 運命を 越えて、あなただけの 空を 掴み取ったのです。"})
			if Game.has_party_member("rou"):
				win3.append({"type": "dialogue", "speaker": "プロレ", "text": "ははっ、手が しびれちまったぜ……だが、最高の 気分だ！"})
			if Game.has_party_member("koorogi"):
				win3.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。これで ようやく、どの 詩集にも 載っていない 俺たちだけの 章が 始まるな。"})
			await dlg.play_lines(win3)

		var head: String = "✦ 初回制覇！ ✦" if is_first else "✦ 終極の試練 勝利！ ✦"
		var ach_note: String = "\n（※『れきし』の実績からも 追加のかのうせいを 受け取れます！）" if is_first else ""
		await dlg.show_message(head, "%s を 制覇した！\nかのうせい ×%d・きおくの殻 ×%d・びろびろ %dまい を てにいれた！%s" % [str(s["title"]), g_orbs, g_medals, g_biro, ach_note])
	else:
		StatsCompat.heal_party_full(false)
		await dlg.show_message("✦ 終極の試練 ✦", "圧倒的な 力に 押され、意識が 遠のいた……が、星々の 庇護で いのちが 全回復した。\n（刻印れんがの 厳選や、衣装の凸強化を 進めて また 挑もう！）")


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
	StatsCompat.heal_party_full(true)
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
		# 再掲の詩句（よげんのしょ の 集計には 数えない）
		var reprints = {"m14_church:15,14": "omen_30", "m14_church:33,29": "omen_31", "m14_church:48,34": "omen_28"}
		var rk = "%s:%d,%d" % [Game.map_id, x, y]
		if reprints.has(rk):
			for pl in Data.poem_lines_list:
				if str(pl.get("id", "")) == str(reprints[rk]):
					await dlg.show_message("詩句", "%s\n（%s）" % [str(pl["ja"]), str(pl["en"])])
					return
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
			var red_ans = await dlg.ask_choice("紅組のからっぽの席（０人）", "紅組（左方）の 席には、だれも いない。０人である。\n真っ赤な 椅子の まえに、つかわれていない マイクが 一本 立っている。", ["紅組に 飛び入りして 歌う", "そっとしておく"])
			if red_ans == 0:
				var red_lines = [
					{"type": "narration", "text": "%s は 紅組の マイクの まえに 飛びのり、赤い 胸を はって 歌った。" % Game.hero_name},
					{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "なんと！ 紅組が ０から １に なった。無が 有へと 移った――これが 生成（ヴェルデン）だ。\nわしの『大論理学』の 最初の 数ページが、いま 舞台の うえで 起きた！"},
					{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "二・〇一　事態とは、対象（もの）の 結合である。\n……鳥と マイクが 結合した。事態は 成立した。わるくない 声だ。"},
					{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "理性の 狡知（こうち）だな。個人が 情熱で うごくとき、理性は その うしろで 目的を とげる（『歴史哲学講義』）。\n特別参加賞を やろう！"},
				]
				await dlg.play_lines(red_lines)
				var first_red = not bool(Game.get_flag("kouhaku_red_sung"))
				Game.set_flag("kouhaku_red_sung", true)
				StatsCompat.heal_party_full(false)
				AudioManager.play_se("se_heal")
				if first_red:
					Game.birobiro += 150
					await dlg.show_message("", "紅組・特別参加賞として びろびろ 150まい を てにいれた！\nむれの いのちが 全回復した！")
				else:
					await dlg.show_message("", "客席から まばらだが あたたかい 拍手が おくられた。むれの いのちが 全回復した！")
		elif nm.contains("視聴率"):
			var r_cnt = "１羽（飛び入り）" if Game.get_flag("kouhaku_red_sung") else "０人"
			var k_vote = str(Game.get_flag("kouhaku_kant_vote", "未投票"))
			var g_clr = "鎮まった" if Game.get_flag("kouhaku_encore_done") else "客席を 徘徊中"
			await dlg.show_message("中継ボード", "【紅白歌合戦 中継ボード】\n・紅組：%s ／ 白組：１人\n・判者カントへの 申し立て：%s\n・幽霊：%s" % [r_cnt, k_vote, g_clr])
			await dlg.show_message("中継ボード", "・今夜の 視聴率：計測不能（観客 ０。ただし 絶対精神が 視聴中）\n・参考：歴代最高は 一九六三年 第十四回の 八一・四％（ビデオリサーチ調べ、関東地区）\n・参考：第一回は 一九五一年一月三日、ラジオで 放送された")
		elif nm.contains("出典"):
			var src_pages = [
				"【本日の 発言の 出典】\n一　カント『判断力批判』（一七九〇）\n　　第二・八・十七・二十三〜二十九・三十三・五十三節",
				"二　ヘーゲル『大論理学』第一巻（一八一二）「有・無・生成」\n　　『法の哲学』序文（一八二〇）\n　　『歴史哲学講義』（没後 一八三七刊）",
				"三　ウィトゲンシュタイン『論理哲学論考』（一九二一）\n　　一、一・一、二・〇一、四・一一二、六・四二一、六・五四、七\n　　『哲学探究』（一九五三）第二十三節",
				"四　マルクス／エンゲルス『共産党宣言』（一八四八）冒頭と 結び\n　　マルクス『ルイ・ボナパルトのブリュメール十八日』（一八五二）\n五　デリダ『マルクスの亡霊たち』（一九九三）",
				"六　『天徳四年内裏歌合』（九六〇）／藤原清輔『袋草紙』\n〔注〕「テーゼ・アンチテーゼ・ジンテーゼ」を ヘーゲルの 用語と するのは 俗説。G・E・ミューラー「ヘーゲル伝説」（一九五八）を 参照。\n〔注〕訳文は すべて 会場の 仮訳。",
			]
			for sp_txt in src_pages:
				await dlg.show_message("出典一覧（会場掲示）", sp_txt)
		else:
			await dlg.show_message("紅白歌合戦 番組表", "【第∞回 紅白歌合戦 番組表】\n形式：歌合（うたあわせ）。左方＝紅、右方＝白。一番ごとに 判者が 勝・負・持（じ＝引き分け）を さだめ、理由を 判詞（はんし）に しるす。")
			await dlg.show_message("紅白歌合戦 番組表", "・総合司会：G・W・F・ヘーゲル（一七七〇〜一八三一）\n・紅組（左方）：なし（０名）\n・白組（右方）：L・ウィトゲンシュタイン（一八八九〜一九五一）\n・判者：I・カント（一七二四〜一八〇四）")
			await dlg.show_message("紅白歌合戦 番組表", "・客席の 注意：『共産党宣言』（一八四八）の 冒頭に 出てくる 幽霊が 徘徊しています")
		return
	if Game.map_id in ["m12_windfarm", "m13_greenhouse", "m14_church", "m22_belltower", "m33_observatory", "m41_lighthouse", "m42_sunken_choir", "m43_cage_rim"]:
		var sign_texts = {
			"看板「ひがし：くずれた教会」": "『ひがし：くずれた 教会。受付 は 祭壇 にて』",
			"看板「この さき 教会（くずれています）」": "『この さき 教会（くずれています）』\n下に ちいさく：『どこからでも お入りください。屋根も ありません。』",
			"看板「けっこん 受付中 ／ ちいさい かた 優先」": "『けっこん 受付中 ／ ちいさい かた 優先』\n『おおきい けっこんの かたは、むこうの ブレイクへ』",
			"看板「ちずに ない ばしょ ← こちら」": "『ちずに ない ばしょ ← こちら』",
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
		var stxt: String = str(sign_texts.get(nm, nm))
		if Game.map_id == "m33_observatory" and nm.contains("星座の記録") and not Game.get_flag("sub_sakasa_done"):
			stxt += "\n『てっぺんの 天文学者より：うしろから よむ 人 を ぶしゅう中』"
		await dlg.show_message(nm, stxt)
		return
	var s = Data.get_sign_at(Game.map_id, x, y)
	if not s.is_empty():
		Game.set_flag("sign_" + str(s["id"]), true)
		await dlg.show_message("看板", str(s.get("text", "")))
	else:
		await dlg.show_message("看板", nm)


func _interact_oddity(x: int, y: int, nm: String) -> void:
	if Game.map_id == "m33_observatory" and nm.contains("裏返った") and Game.get_flag("sub_sakasa_start") and _s22_three_done() and not Game.get_flag("sub_sakasa_kago"):
		await _s22_observe_kago()
		return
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
		var pop_script: GDScript = load("res://scripts/ui/password_popup.gd")
		var entered: String = ""
		if pop_script != null:
			var pop = pop_script.new()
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
		elif entered == "1940":
			var was_open: bool = Game.is_auto_battle_unlocked() if Game.has_method("is_auto_battle_unlocked") else bool(Game.settings.get("auto_battle_unlocked", false))
			Game.settings["auto_battle_unlocked"] = true
			SaveManager.save_settings()
			AudioManager.play_se("se_levelup")
			if was_open:
				await dlg.show_message("メタいふうせん", "おまかせ あらがいは もう ひらいているよ。\n（メニューの「ことわり」→「おまかせ あらがい」で ON／OFF）")
			else:
				await dlg.show_message("メタいふうせん", "ふうせんが ぱちんと はじけて、また ふくらんだ。\n★ 自動戦闘「おまかせ あらがい」が えらべるように なった！")
				await dlg.show_message("メタいふうせん", "メニューの「ことわり」→「おまかせ あらがい」で ON に できます。\n戦闘中も 右上の ボタン（Fキー）で 切りかえられます。")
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
	if Game.map_id == "m35_kara" and x == 9 and y == 23:
		Game.grant_equip("eq_amakara")
		await dlg.show_message("", "すなのつぼを あけた。砂糖と 塩が 半分ずつ 入っていた。\n概念「あまから」を てにいれた！")
		return
	if Game.map_id == "m34_neither" and x == 38 and y == 9:
		Game.grant_equip("eq_dochiramo")
		await dlg.show_message("", "すなのつぼを あけた。天国の 予定と 地獄の 未定の あいだに、概念「どちらでもない」が はさまっていた。")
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
	if Game.map_id == "m14_church":
		if x == 4 and y == 40:
			Game.add_item("i_kyabetsu", 2)
			await dlg.show_message("", "すなのつぼを あけた。きゃべつ が 2こ はいっていた。")
			return
		if x == 60 and y == 2:
			Game.birobiro += 120
			await dlg.show_message("", "すなのつぼを あけた。ピンクのびろびろ 120まい が はいっていた。")
			return
		if x == 39 and y == 29:
			Game.add_item("i_soramame", 2)
			await dlg.show_message("", "すなのつぼを あけた。そらまめ が 2こ はいっていた。")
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
	if nm.contains("かのうせい"):
		var oflag: String = "orb_got_%s_%d_%d" % [Game.map_id, x, y]
		if not Game.get_flag(oflag):
			Game.set_flag(oflag, true)
			var qty: int = 3 if nm.contains("×3") else (2 if nm.contains("×2") else 1)
			GachaSystem.add_orbs(qty)
			AudioManager.play_se("se_sand_get")
			field.refresh_object_visibility()
			await dlg.show_message("かのうせい獲得", "卵殻の石「かのうせい」を %d個 ひろった！（所持：%d個）\n（野の花の草原の『運命の選択』にある『うんめい』で 孵化できます）" % [qty, GachaSystem.orbs()])
		return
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
		var g_ans: int = await dlg.ask_choice("天の格子（ルーレッテンブルクへ）", "かつて ヤルダバオトが いたはずの 格子の向こうから、\nシャンデリアの 光と 円盤の まわる 音が 聞こえてくる……。\n（※『砂粒のなかの世界』へは 鳥籠のふちの格子や とりのす から行けます）", ["▶ カジノ会場『ルーレッテンブルク』へ 入る", "▶ やめる"])
		if g_ans == 0:
			AudioManager.play_se("se_portal")
			Game.change_to_field("m62_roulettenburg", Vector2i(16, 19))
		return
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
		"m14_church": {
			"boss_id": "b_seiai", "title": "性愛規範性", "flag": "sub_opt_church_done",
			"biro": 300, "sand": 1,
			"intro": "……像を はしへ どかした くらいで、まんなかが あくと おもったか。\nわたしは まんなか。ふたりで ひとくみ、それが ふつう。ふつうには かたちが いらない。だから しろくて しかくい。",
			"outro": "……しかくが すこし ゆがんだ。まんなかは あいた まま。あいた ところには、だれが すわっても いい。\n（たのみごと「まんなかの しろい しかく」クリア！ びろびろ300まい・すなつぶ1粒を 手に入れた！）"
		},
		"m12_windfarm": {
			"boss_id": "b_windfarm", "title": "風を紡ぐ巨車輪", "flag": "sub_opt_windfarm_done",
			"biro": 250, "sand": 1,
			"intro": "……ぎい、ぎい。右回りの 風ばかりでは、この丘の 時間は 擦り切れてしまう。\nわたしは 逆回転の 巨車輪。おまえの 翼が 風に 逆らえるか、ここで 試してやろう！",
			"outro": "……見事だ、小さな鳥よ。右でも 左でもない、おまえだけの 風が 吹いている。\n（たのみごと「逆回転の巨車輪」クリア！ びろびろ250まい・すなつぶ1粒を 手に入れた！）"
		},
		"m13_greenhouse": {
			"boss_id": "b_greenhouse", "title": "枯れぬ温室の女王", "flag": "sub_opt_greenhouse_done",
			"biro": 300, "sand": 1,
			"intro": "ようこそ、枯れぬ 硝子の 庭園へ。\n血も 涙も 乾いてしまえば、もう 傷つかずに 済むのに……おまえたちも 私の 硝子花に してあげましょう。",
			"outro": "……ああ、硝子に ひびが。けれど ひびの 隙間から 入る 風は、案外 悪くないのね。\n（たのみごと「硝子の花嫁」クリア！ びろびろ300まい・すなつぶ1粒を 手に入れた！）"
		},
		"m22_belltower": {
			"boss_id": "b_belltower", "title": "舌なき大鐘の守人", "flag": "sub_opt_belltower_done",
			"biro": 400, "sand": 1,
			"intro": "……鳴らぬ 鐘の 番人として、百年 ここに 立ち続けた。\n朝を 告げる 音を 奪われた この 鐘楼で、おまえの 歌が 鉄の沈黙を 破れるか、受けて立とう！",
			"outro": "……聞こえたぞ。百年 遅れの、たしかな 朝の 鐘の 音が……。\n（たのみごと「百年遅れの鐘」クリア！ びろびろ400まい・すなつぶ1粒を 手に入れた！）"
		},
		"m33_observatory": {
			"boss_id": "b_observatory", "title": "逆天の星読み師", "flag": "sub_opt_observatory_done",
			"biro": 550, "sand": 2,
			"intro": "ふふ……十二の 星座で 割り切れる 空など、ただの 計算表に すぎない。\n暦から 弾かれた 十三番目の 星の 裁きを、その 逆さまの 目に 焼き付けてやろう！",
			"outro": "……なんと。割り切れぬ ままでも、おまえたちは まっすぐ 空を 飛べるのか。\n（たのみごと「十三番目の星」クリア！ びろびろ550まい・すなつぶ2粒を 手に入れた！）"
		},
		"m41_lighthouse": {
			"boss_id": "b_lighthouse", "title": "果ての黒灯守", "flag": "sub_opt_lighthouse_done",
			"biro": 700, "sand": 2,
			"intro": "……戻らぬ 船を 待ち続け、塩に 固まった この 灯台で、それでも 赤い 火だけは 消せなかった。\n格子の むこうへ 漕ぎ出すと 言うのなら、まずは わしの 一時間の 業火を 越えてみせよ！",
			"outro": "……よい 炎を 持っておるな、赤い胸の 鳥よ。その 火なら、暗い 海も 渡り切れよう。\n（たのみごと「消えぬ一時間の火」クリア！ びろびろ700まい・すなつぶ2粒を 手に入れた！）"
		},
		"m42_sunken_choir": {
			"boss_id": "b_sunken_choir", "title": "沈んだ聖歌隊の長", "flag": "sub_opt_sunken_choir_done",
			"biro": 850, "sand": 2,
			"intro": "……静粛に。ここは 休符だけを 歌う 水没大聖堂。\n騒がしい 怒りの 歌を 持ち込む 異端者よ、わが 珊瑚の オルガンと 沈黙の 対位法で 葬ってくれよう！",
			"outro": "……見事な 独唱であった。休符の あとに 響く 最初の一音に、ようやく 出会えた気がする……。\n（たのみごと「休符の果ての独唱」クリア！ びろびろ850まい・すなつぶ2粒を 手に入れた！）"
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

	# --- m14 崩れた教会（S21 ブレイク(別人)の最小結婚論） ---
	if mid == "m14_church":
		await _handle_s21_npc(x, y, nm)
		return

	# --- m33 S22 さかさの観測記録（うしろむきの天文学者と観測4か所） ---
	if mid == "m33_observatory":
		if nm.contains("うしろむき"):
			await _handle_s22_astronomer()
			return
		if Game.get_flag("sub_sakasa_start") and not Game.get_flag("sub_sakasa_done"):
			if nm.contains("レンズ磨き") and not Game.get_flag("sub_sakasa_ame"):
				await _s22_observe_ame()
				return
			if nm.contains("虫飼い") and not Game.get_flag("sub_sakasa_mushi"):
				await _s22_observe_mushi()
				return
			if nm.contains("消えかけの星座") and not Game.get_flag("sub_sakasa_seiza"):
				await _s22_observe_seiza()
				return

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
				var jump_lbl: String = "画面の「とぶ」ボタン" if (Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()) else "「とぶ（C）」"
				await dlg.show_message("", "プロレが むれに くわわった！\n%sが つかえるように なった！" % jump_lbl)
				# 道具の山（風車の丘への出口の囲み）が 消える
				await dlg.show_message("プロレ", "この どうぐは もう いらない。")
				await _blackout(0.5)
				field.refresh_object_visibility()
				await dlg.show_message("プロレ", "にしへ。風が ふく ほうだ。")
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
				var j_txt: String = "「とぶ」ボタン" if (Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()) else "「とぶ（C）」"
				await dlg.show_message("紡ぎ手C", "網の きれめは%sで こえられるよ。" % j_txt)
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

	# --- m61 戦争と狂気の王国〜チーズ味〜 ---
	if mid == "m61_cheese":
		if nm in DIO_FANS or nm == "羽の生えた鶏":
			await _dionysus_fan(nm)
		elif nm.contains("の像"):
			await _dionysus_statue(nm)
		elif nm.contains("ディオニュソス"):
			await _dionysus_kingdom()
		return

	# --- m70 紅白歌合戦会場 ---
	if mid == "m70_kouhaku":
		if nm.contains("ヘーゲル"):
			Game.start_subevent("sub_kouhaku_done")
			var ans_k = await dlg.ask_choice("司会者ヘーゲル", "諸君。今宵の 催しは、平安の 歌合（うたあわせ）の 形式に のっとる。\n左右に わかれ、一番ごとに 判者が 勝・負・持（じ）を さだめ、その 理由を 判詞に しるす。\n開幕しようか？", ["開幕する（紅白歌合戦を見る）", "まだ じゅんびする"])
			if ans_k != 0:
				await dlg.show_message("司会者ヘーゲル", "よかろう。ミネルヴァの ふくろうは、たそがれが きて はじめて 飛びたつ。急ぐ ことは ない。")
				return
			AudioManager.play_bgm("bgm_kouhaku_wittgenstein")
			var show_lines = [
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "先例を ひとつ。天徳四年（九六〇年）の 内裏歌合で、判者 藤原実頼は「恋すてふ」と「しのぶれど」の 番に 判を くだせなかった。\n村上天皇が「しのぶれど」を 口ずさんだので、右の 勝と した――と『袋草紙』は つたえる。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "判定とは、理屈だけでは きまらぬ ものだ。それを 心得た うえで、はじめよう。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "紅組（左方）、出場者――０人。"},
				{"type": "narration", "text": "赤い スポットライトが、だれも すわっていない 赤い 椅子を 照らす。\n（どこからか、まばらな 拍手が 聞こえた）"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "白組（右方）、出場者――ルートヴィヒ・ウィトゲンシュタイン。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "さて、はじめに 訂正しておく。「テーゼ・アンチテーゼ・ジンテーゼ」は わしの 用語では ない。\nあれは フィヒテの 語り口を、のちの 解説者が わしの 体系に かぶせた 図式だ。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "わしの『大論理学』は こう はじまる。純粋な 有と 純粋な 無は、なんの 規定も もたぬ ゆえに、おなじ ものである。\nその 真理は、一方が 他方へ うつりゆく 運動――生成である。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "紅組の ０人は、無。まだ 一音も 発していない 白組も、規定なき 有に すぎぬ。\n今宵 見るべきは 勝ち負けでは なく、この 移行だ。"},
				{"type": "narration", "text": "――一番。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "一　世界は、成立している ことがらの 総体である。\n一・一　世界は 事実の 総体であって、ものの 総体では ない。"},
				{"type": "dialogue", "speaker": "判者カント", "text": "判詞。一番、持（じ）。\n左は 歌わず、右は 命題を のべたに すぎぬ。どちらにも、趣味判断の 対象と なる 形式が まだ ない。"},
				{"type": "narration", "text": "――二番。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "四・一一二　哲学は 学説では なく、活動である。\n六・四二一　倫理と 美学は ひとつである。"},
				{"type": "dialogue", "speaker": "判者カント", "text": "判詞。二番、判を 保留する。\n美が 倫理と ひとつで あるなら、美を 道徳から きりはなして 論じた わしの 第三批判は 何の ために あるのかね。……異論が ある ことだけ、記録に のこす。"},
				{"type": "narration", "text": "――三番。圧縮された ウィーンの ピアノが 一度だけ 鳴った。"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "六・五四　私を 理解する 者は、私の 命題を とおり、その うえに 立ち、それを のりこえて、最後に それが 無意味だと 気づく。\n（いわば、梯子を のぼりきった あとで、それを 投げすてねば ならない）"},
				{"type": "dialogue", "speaker": "ウィトゲンシュタイン", "text": "七　語りえぬ ものに ついては、沈黙 しなければ ならない。"},
				{"type": "narration", "text": "…………。\n会場に、ながい 沈黙が おりた。"},
				{"type": "dialogue", "speaker": "判者カント", "text": "判詞。三番、右の 勝。\nただし 勝ったのは 命題では なく、その あとの 沈黙だ。何の 目的も しめさぬのに、目的に かなって いるかのように 感じられる。\n目的なき 合目的性（『判断力批判』美の分析論・第三契機）である。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "結果。持 一、保留 一、右の 勝 一。\n足しあわせれば 白組の 勝ち……と 言いたいところだが、判詞は 数を 足して きまる ものでは ない。"},
				{"type": "dialogue", "speaker": "司会者ヘーゲル", "text": "ミネルヴァの ふくろうは、たそがれが きて はじめて 飛びたつ（『法の哲学』序文）。\nこの 催しの 意味も、おわってからしか わからぬ。――閉幕とする。"},
			]
			await dlg.play_lines(show_lines)
			var first_k = not bool(Game.get_flag("sub_kouhaku_done"))
			Game.set_flag("sub_kouhaku_done", true)
			if first_k:
				Game.grant_equip("eq_chinmoku")
				Game.birobiro += 300
				Game.check_achievements()
				AudioManager.play_se("se_heal")
				await dlg.show_message("", "【たのみごと「紅白歌合戦」 すんだ！】\n概念「語りえぬもの」と びろびろ 300まい を てにいれた！")
			else:
				await dlg.show_message("司会者ヘーゲル", "「ヘーゲルは どこかで、世界史上の 大事件は 二度 あらわれる と 言っている。だが 一度めは 悲劇として、二度めは 茶番として、と つけくわえるのを 忘れた」――と マルクスが 書いた（一八五二年）。\n……わしの どの 本に そう 書いたのかは、いまだに だれも 見つけて おらんのだがね。")
		elif nm.contains("ウィトゲンシュタイン"):
			if Game.get_flag("sub_kouhaku_done"):
				await dlg.show_message("ウィトゲンシュタイン", "のちに 私は 考えを あらためた。『哲学探究』第二十三節で、言語ゲームの 例として「輪唱を うたう」を あげた。\n歌合戦も ひとつの 言語ゲームだ。規則は、うたう ことの なかに しか ない。……今夜の 私の 沈黙も、その ひとつの 手だ。")
			else:
				await dlg.show_message("ウィトゲンシュタイン", "白組は 私 ひとり。紅組は ０人。開会は、司会の ヘーゲルに 言いたまえ。\n……兄の パウルは 戦争で 右腕を うしなったが、左手だけで ラヴェルの 協奏曲を 弾いた。ひとりでも、合戦には なる。")
		elif nm.contains("カント"):
			var k_ans = await dlg.ask_choice("判者カント", "私は 今宵の 判者、カントだ。\nひとつ 断っておく。趣味判断は 多数決では ない。それでも 君の 判断を 聞いておこう。君は どちらを 美しいと 思うかね？", ["白組（ウィトゲンシュタイン）", "紅組（０人）", "判断を 保留する"])
			var first_v = str(Game.get_flag("kouhaku_kant_vote", "")) == ""
			if k_ans == 0:
				Game.set_flag("kouhaku_kant_vote", "白組")
				await dlg.show_message("判者カント", "白組か。ただし 注意したまえ。百人が ほめても、それで 美しいと 証明された ことには ならぬ（第三十三節）。\n君の 判断は、君 自身の 快に もとづきながら、なお 万人の 同意を 要求する。主観的な 普遍性だ（第八節）。")
			elif k_ans == 1:
				Game.set_flag("kouhaku_kant_vote", "紅組（０人）")
				await dlg.show_message("判者カント", "紅組（０人）か。形の ない ものに こころが 動いたなら、それは 美では なく 崇高に ちかい。\n崇高は 対象の なかでは なく、われわれの こころの なかに ある（第二十三〜二十九節）。")
			else:
				Game.set_flag("kouhaku_kant_vote", "保留")
				await dlg.show_message("判者カント", "保留か。それも 判断だ。\nついでに 言えば、音楽は こころを もっとも つよく 動かすが、教養への 寄与は 芸術の なかで もっとも ひくく、しかも 聞きたくない 隣人にまで 聞こえてしまう、と 私は 書いた（第五十三節）。")
			if first_v:
				Game.birobiro += 100
				Game.add_item("i_soramame", 1, "medium")
				await dlg.show_message("", "判者への 協力の お礼に びろびろ 100まい と そらまめ（中）を もらった！")
		elif nm.contains("赤い外套"):
			if Game.get_flag("kouhaku_encore_done"):
				await dlg.show_message("赤い外套の客", "「プロレタリアは、この 革命に おいて 鎖の ほかに 失う ものは 何も ない」（『共産党宣言』結び）。\n……今夜は、客席の 鎖だけ はずしておいたよ。")
			else:
				await dlg.show_message("赤い外套の客", "「ひとつの 幽霊が ヨーロッパを 徘徊している――共産主義という 幽霊が」（『共産党宣言』一八四八年 冒頭）。\nデリダは 一九九三年、これを 憑在論（ひょうざいろん）の 問題として 読みなおした。もう いないのに、いなくならない もの。")
				var g_ans = await dlg.ask_choice("赤い外套の客", "赤い外套の 客の 背後に、三つの 影が 浮かびあがった。", ["特別アンコール戦に 挑む", "あとにする"])
				if g_ans == 0:
					var res_g = await field.start_battle(["e_kyousan_yuurei", "e_kyousan_yuurei", "e_kyousan_yuurei"], true, "")
					if res_g.get("result") == "victory":
						Game.set_flag("kouhaku_encore_done", true)
						Game.birobiro += 300
						Game.add_item("i_tomato", 2, "large")
						await dlg.show_message("司会者ヘーゲル", "止揚（アウフヘーベン）とは、否定し、保存し、高める ことだ。君は 幽霊を 消したのでは ない。保存したのだ。\n特別賞：びろびろ 300まい と トマト（大）×2 を 進呈しよう！")
		elif nm.contains("梯子"):
			if Game.get_flag("kouhaku_ladder_done"):
				await dlg.show_message("舞台袖の梯子", "梯子は もう 投げすてられ、床に その 跡だけが のこっている。")
			else:
				var l_ans = await dlg.ask_choice("舞台袖の梯子", "木の 梯子が 舞台袖に 立てかけてある。貼り紙：\n『六・五四　……いわば、梯子を のぼりきった あとで、それを 投げすてねば ならない。彼は これらの 命題を のりこえねば ならない。そうすれば 世界を 正しく 見るだろう』", ["のぼって 梯子を 投げすてる", "やめておく"])
				if l_ans == 0:
					Game.set_flag("kouhaku_ladder_done", true)
					Game.unspent_sand_grains += 1
					AudioManager.play_se("se_sand_get")
					await dlg.show_message("", "梯子を のぼりきって 投げすてると、足もとで すんだ 音が した。\n隠されていた すなつぶ を 1粒 てにいれた！")
		elif nm.contains("まんじゅう"):
			var m_ans = await dlg.ask_choice("紅白まんじゅう売り", "いらっしゃい。紅組が ０人だから、赤い まんじゅうが 余っちゃってね。\nひとくち どうだい？（無料・いのち全回復）", ["いただく", "またあとで"])
			if m_ans == 0:
				StatsCompat.heal_party_full(false)
				AudioManager.play_se("se_heal")
				await dlg.show_message("紅白まんじゅう売り", "はいどうぞ。むれ ぜんいんの いのちが 全回復したよ。\n紅白は もともと 祝いの 色でね。紅白に わかれて 競う ならわしは 源平の 旗の 色から きた、と よく 言われる。……ほんとうの ところは、学者さんに きいとくれ。")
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


# =========================================================
# S21「ブレイク(別人)の最小結婚論」（m14 崩れた教会・あらがい なし・正解 なし）
# BGM は とめない。判子の 音だけ 効果音で かさねる。
# =========================================================
const S21_CARDS = ["いっしょに すむ けんり", "びょういんで あう けんり", "なまえを のこす けんり", "さいごを みとる けんり", "ひみつを あずける けんり"]
const S21_NOBODY = "だれにも わたさない"
const S21_STATUE_STEPS = [31, 33, 35, 38, 40]


func _s21_targets() -> Array:
	return ["土くれ", "牛", "小石", "小川", "かかしA", "かかしB", "ノミの幽霊", "野原 ぜんぶ", "むれの 仲間 ぜんいん", "%s 自身" % Game.hero_name, S21_NOBODY]


func _s21_stamp() -> void:
	if ResourceLoader.exists("res://audio/se/se_stamp.ogg") or FileAccess.file_exists("user://se/se_stamp.ogg"):
		AudioManager.play_se("se_stamp")
	else:
		AudioManager.play_se("se_pot_open")


func _s21_heard_all() -> bool:
	return Game.get_flag("sub_kekkon_clod") and Game.get_flag("sub_kekkon_pebble") and Game.get_flag("sub_kekkon_kakashi") and Game.get_flag("sub_kekkon_flea")


func s21_remaining_names() -> String:
	var rest: Array = []
	if not Game.get_flag("sub_kekkon_clod"):
		rest.append("南西の 土くれ")
	if not Game.get_flag("sub_kekkon_pebble"):
		rest.append("北東の 小川の 小石")
	if not Game.get_flag("sub_kekkon_kakashi"):
		rest.append("東の ふたりの かかし")
	if not Game.get_flag("sub_kekkon_flea"):
		rest.append("夜の 鐘楼の ノミの幽霊")
	return "、".join(rest)


func _s21_after_hearing() -> void:
	if _s21_heard_all():
		await dlg.show_message("", "（聞きとりが ぜんぶ おわった。祭壇の まどぐちへ もどろう。）")
	else:
		await dlg.show_message("", "（のこりの 聞きとり：%s）" % s21_remaining_names())


func _handle_s21_npc(x: int, y: int, nm: String) -> void:
	var started: bool = bool(Game.get_flag("sub_kekkon_start"))
	var done: bool = bool(Game.get_flag("sub_kekkon_done"))
	if nm.contains("ブレイク"):
		await _s21_window()
		return
	if nm.contains("像"):
		await _s21_statue(x, y)
		return
	if nm.contains("土くれ"):
		if started and not Game.get_flag("sub_kekkon_clod"):
			await dlg.show_message("土くれ", "わたしが ささえて いるのは、わたしを ふむ 牛。ふまれると、牛の あしが すこし やすまる。")
			await dlg.show_message("土くれ", "牛は わたしを ささえて いない。それで いい。……かたほう だけの けっこん って、とどけ られる？")
			await dlg.ask_choice("", "", ["▶ うなずく", "▶ 空を みる"])
			await dlg.show_message("土くれ", "よかった。かたほう だけ でも、すこしは かたち に なるんだね。")
			Game.set_flag("sub_kekkon_clod", true)
			await _s21_after_hearing()
		elif done:
			await dlg.show_message("土くれ", "（土くれは、牛の いた 方を 向いている。）")
		else:
			await dlg.play_lines([{"type": "stage", "text": "牛の 足あとの くぼみに、土くれが すっぽり はまっている。教会の 方を 向いて いる"}])
		return
	if nm.contains("小石"):
		if started and not Game.get_flag("sub_kekkon_pebble"):
			await dlg.show_message("小石", "ほしい けんり は ひとつ だけだ。なまえを のこす けんり。小川が わたしの 上を とおった ことを、だれかが おぼえて いて ほしい。")
			await dlg.show_message("小石", "いっしょに すむ のは ごめんだ。小川は うるさい。")
			Game.set_flag("sub_kekkon_pebble", true)
			await _s21_after_hearing()
		elif done:
			await dlg.show_message("小石", "（小石は、小川の 方を 向いている。小川は あいかわらず うるさい。）")
		else:
			await dlg.show_message("小石", "（小川の ふちの 小石。水に みがかれて、教会の 方を 向いて ひかっている。）")
		return
	if nm.contains("かかし"):
		if started and not Game.get_flag("sub_kekkon_kakashi"):
			await dlg.play_lines([
				{"type": "stage", "text": "背中あわせの 二体の かかし。どちらも 帽子が おなじ 方に かたむいて いる"},
				{"type": "say", "speaker": "かかしA", "text": "四十年 となりに 立っている。"},
				{"type": "say", "speaker": "かかしB", "text": "こい では ない。"},
				{"type": "say", "speaker": "かかしA", "text": "こい では ない。だから あの像の 前では、わたしたちは『ただの ともだち』と よばれる。"},
				{"type": "say", "speaker": "かかしB", "text": "どちらかが たおれたら、もう 片方が みとりたい。それだけ。"},
			])
			Game.set_flag("sub_kekkon_kakashi", true)
			await _s21_after_hearing()
		elif done:
			await dlg.show_message("かかし", "帽子の かたむきが、すこし ずれた。")
		else:
			await dlg.show_message("かかしA", "（背中あわせの 二体の かかし。どちらも だまって、教会の 方を 向いている。）")
		return
	if nm.contains("ノミ"):
		if started and not Game.get_flag("sub_kekkon_flea"):
			await dlg.play_lines([
				{"type": "stage", "text": "青い 光の 中、ひとの かたちを した 大きな ノミ が、さかずき を もって 立っている"},
				{"type": "say", "speaker": "ノミの幽霊", "text": "だれも ささえて いませんよ。わたしは のむ ほう ですから。"},
				{"type": "say", "speaker": "ノミの幽霊", "text": "でも、だれかの さいご には いつも いた。血を のみに いった ついでに。……それを ささえ と いって いいなら、わたしは この野原 ぜんぶと けっこん していた ことに なる。"},
			])
			if Game.has_party_member("koorogi"):
				await dlg.show_message("なめくじ", "それは けっこん じゃなくて、なぞ だ。")
			Game.set_flag("sub_kekkon_flea", true)
			await _s21_after_hearing()
		else:
			await dlg.show_message("ノミの幽霊", "（さかずきの 中は からっぽだ。ノミの幽霊は、鐘の ない 鐘楼で ひとりで のんでいる。）")
		return
	await dlg.show_message(nm, "（だまって こちらを 見ている。）")


func _s21_window() -> void:
	var sp = "第二のブレイク"
	if Game.get_flag("sub_kekkon_done"):
		var after_lines = [
			"つぎの かた。……だれも 来ない。最小 ですから。",
			"むこうの ブレイクの 本も 読みました。いい 本です。ただ、つづりが ちがう。",
		]
		var n = int(Game.get_flag("sub_kekkon_after_n", 0))
		Game.set_flag("sub_kekkon_after_n", n + 1)
		await dlg.show_message(sp, after_lines[n % after_lines.size()])
		var a = await dlg.ask_choice(sp, "おひかえ を ごらんに なりますか。", ["おひかえを みる", "やめる"])
		if a == 0:
			await dlg.show_message("おひかえ", str(Game.get_flag("sub_kekkon_cards", "だれにも わたさない。受理。それも ひとつの かたち です。")))
		return
	if not Game.get_flag("sub_kekkon_start"):
		await dlg.play_lines([
			{"type": "stage", "text": "屋根の ない 教会。祭壇の 上に 机。「受付」の 札。机の 向こうで、ひとが 紙に 判子を おしている。ぽん。ぽん。"},
			{"type": "say", "speaker": sp, "text": "つぎの かた。……とり ですね。どうぞ。"},
			{"type": "say", "speaker": sp, "text": "先に いっておくと、わたしは 虎や 砂つぶの 詩を 書いた ブレイク では ありません。つづりが ひともじ ちがう。L ではなく K。よく まちがわれる。"},
			{"type": "say", "speaker": sp, "text": "わたしは いま『最小結婚論』を 書いています。けっこんを なくす 本 では ない。ちいさく する 本です。"},
			{"type": "say", "speaker": sp, "text": "けっこん という 箱には、いろいろな けんり が つめこまれている。いっしょに すむ けんり。びょういんで あう けんり。なまえを のこす けんり。……それを ぜんぶ、こいびと 一人に まとめて わたす きまり に なっている。"},
			{"type": "say", "speaker": sp, "text": "ばらばらに すれば いい。だれにでも、なんにんにでも、ひとつずつ。"},
		])
		var c = await dlg.ask_choice("", "", ["▶ うなずく", "▶ くびを かしげる"])
		if c == 1:
			await dlg.show_message(sp, "なぜ 鳥に たのむか？　……この 野原で、ふたり ひと組 でない ものを いちばん 多く 見ているのが、空を とぶ ものだからです。")
		await dlg.play_lines([
			{"type": "say", "speaker": sp, "text": "この 野原の ものたちに 聞いてきて ください。だれが、だれを、ささえているか。こいびと で なくても かまわない。というより、こいびと で ない ほうが 書類が おもしろい。"},
			{"type": "stage", "text": "ブレイクが 5まいの 木の ふだ を わたす。それぞれに 字が 焼きつけて ある"},
		])
		await dlg.show_message("", "「けんりの ふだ」5まいを 受けとった。\n（%s）" % "／".join(S21_CARDS))
		if Game.has_party_member("rou"):
			await dlg.show_message("プロレ", "けんり を、くばれる のか。……はたけ では、くばられる のは しごと だけ だった。")
		Game.set_flag("sub_kekkon_start", true)
		Game.start_subevent("sub_kekkon_done")
		await dlg.show_message("", "（聞きとり：%s）" % s21_remaining_names())
		return
	if not _s21_heard_all():
		await dlg.show_message(sp, "聞きとりが まだ です。のこりは %s。ノミの幽霊は 夜にしか 出ません。とりのすで 夜に できます。" % s21_remaining_names())
		return
	if not Game.get_flag("sub_kekkon_form"):
		await _s21_cards()
		return
	if not Game.get_flag("sub_kekkon_vow"):
		await _s21_vow()
		return
	if not Game.get_flag("sub_kekkon_statue"):
		await dlg.show_message(sp, "のこりは あの像です。こわさなくて いい。まんなか から、ひがしの はしへ どけるだけ。")
		return
	await _s21_finish()


func _s21_card_line(card: String, tgts: Array) -> String:
	if tgts.size() == 1 and str(tgts[0]) == S21_NOBODY:
		return "「%s」は だれにも わたさない。受理。それも ひとつの かたち です。" % card
	var names: String = " と ".join(tgts)
	var line: String = ("%s に、%s。受理。" % [names, card]) if tgts.size() == 1 else ("%s、%s。受理。" % [names, card])
	if card == "さいごを みとる けんり" and tgts.has("かかしA") and tgts.has("かかしB"):
		line += "……四十年 おまたせ しました。"
	if tgts.has("ノミの幽霊") and tgts.has("野原 ぜんぶ"):
		line += "前例が ない。けっこう。"
	if tgts.size() == 1 and str(tgts[0]).ends_with("自身"):
		line += "いちばん ちいさい。"
	if tgts.has("小石") and tgts.has("小川") and card != "なまえを のこす けんり":
		line += "……小川は うるさい そうですが。"
	return line


func _s21_cards() -> void:
	var sp = "第二のブレイク"
	await dlg.show_message(sp, "では 記入を。ふだを 一まいずつ、わたしたい ものに わたして ください。何人に わたしても いい。だれにも わたさなくても いい。")
	var targets: Array = _s21_targets()
	var remaining: Array = S21_CARDS.duplicate()
	var given: Dictionary = {}
	while remaining.size() > 0:
		var opts: Array = []
		for cd in remaining:
			opts.append("ふだ「%s」" % cd)
		opts.append("これで 出す")
		var pick = await dlg.ask_choice(sp, "どの ふだを わたしますか。（のこり %d まい）" % remaining.size(), opts)
		if pick < 0 or pick >= remaining.size():
			break
		var card: String = str(remaining[pick])
		var tgts: Array = []
		while true:
			var topts: Array = []
			for t in targets:
				topts.append(("✓ " if tgts.has(t) else "　") + str(t))
			topts.append("この ふだは これで きめる" if tgts.size() > 0 else "もどる")
			var now_txt = ("\nいま：%s" % "、".join(tgts)) if tgts.size() > 0 else ""
			var tp = await dlg.ask_choice(sp, "「%s」を だれに？（何人でも。もう一度 えらぶと とりけし）%s" % [card, now_txt], topts)
			if tp < 0 or tp >= targets.size():
				break
			var who: String = str(targets[tp])
			if who == S21_NOBODY:
				tgts = [S21_NOBODY]
				_s21_stamp()
				break
			if tgts.has(who):
				tgts.erase(who)
			else:
				tgts.erase(S21_NOBODY)
				tgts.append(who)
				_s21_stamp()
		if tgts.size() == 0:
			continue
		given[card] = tgts
		remaining.erase(card)
	var lines: Array = []
	for cd in S21_CARDS:
		if given.has(cd):
			lines.append(_s21_card_line(cd, given[cd]))
	if lines.is_empty():
		lines.append("だれにも わたさない。受理。それも ひとつの かたち です。")
	var record: String = "\n".join(lines)
	Game.set_flag("sub_kekkon_cards", record)
	for ln in lines:
		_s21_stamp()
		await dlg.show_message(sp, ln)
	await dlg.show_message(sp, "ふたり ひと組 で ない ものが、こんなに ある。書類に すると、よく みえる。")
	Game.set_flag("sub_kekkon_form", true)
	await _s21_vow()


func _s21_vow() -> void:
	var sp = "第二のブレイク"
	await dlg.play_lines([
		{"type": "say", "speaker": sp, "text": "さいごに ちかいの ことば。……この 様式の ままでは 受けつけられ ません。"},
		{"type": "stage", "text": "紙には 印刷で「えいえんに あいする ことを ちかいます」"},
		{"type": "say", "speaker": sp, "text": "あいは、きめて おこせる もの では ない。あした あいして いるか どうかは、あしたの あなたにも わからない。わからない ことは、ちかえ ない。"},
		{"type": "say", "speaker": sp, "text": "ちかえる のは、する こと だけ です。えらんで ください。"},
	])
	var vows = ["みまもる", "いっしょに たべる", "なまえを おぼえておく", "さむいとき よりそう"]
	var v = await dlg.ask_choice("", "", ["▶ みまもる", "▶ いっしょに たべる", "▶ なまえを おぼえておく", "▶ さむいとき よりそう"])
	v = clampi(v, 0, vows.size() - 1)
	_s21_stamp()
	await dlg.show_message(sp, "『%s ことを ちかいます』。……受理。これなら、あしたも まもれる。" % vows[v])
	Game.set_flag("sub_kekkon_vow_text", vows[v])
	Game.set_flag("sub_kekkon_vow", true)
	await dlg.play_lines([
		{"type": "say", "speaker": sp, "text": "のこりは あれです。"},
		{"type": "stage", "text": "教会の まんなかの 恋人たちの像。野原の ものたちが みんな、そちらを 向いて 立っている"},
		{"type": "say", "speaker": sp, "text": "こわさなくて いい。あれも ひとつの かたち だから。まんなか から どけるだけ。"},
	])


func _s21_statue(x: int, y: int) -> void:
	if await genzai.offer_to_statue():
		return
	if Game.get_flag("sub_kekkon_statue"):
		await dlg.show_message("恋人たちの像", "はしっこ の 像。冠が ひとつ 足もとに 落ちている。")
		return
	if not Game.get_flag("sub_kekkon_vow"):
		await dlg.show_message("恋人たちの像", "（冠を かぶった 二人が だきあう 石像。野原の ものたちが みんな、こちらを 向いている。）")
		return
	var cur = Vector2i(int(floor(field.player_pos.x / 16.0)), int(floor(field.player_pos.y / 16.0)))
	if cur.x >= x or cur.y != y:
		await dlg.show_message("", "（ひがしの はしへ おすには、像の にしがわに まわろう。）")
		return
	var a = await dlg.ask_choice("恋人たちの像", "（像は おもい。けれど、ゆかは すべりそうだ。）", ["▶ くちばしで おす", "▶ やめる"])
	if a != 0:
		return
	var n = int(Game.get_flag("sub_kekkon_push", 0)) + 1
	Game.set_flag("sub_kekkon_push", n)
	AudioManager.play_se("se_box_push")
	if n < S21_STATUE_STEPS.size() - 1:
		field.refresh_object_visibility()
		await dlg.show_message("", "（ずるずる……像が すこし ひがしへ すべった。）")
		return
	Game.set_flag("sub_kekkon_statue", true)
	field.refresh_object_visibility()
	await dlg.play_lines([
		{"type": "stage", "text": "像は ずるずると 東の 壁ぎわまで すべって 止まる。冠が ひとつ 落ちる"},
		{"type": "stage", "text": "像が はしに よると、野原の ものたちが 一体ずつ、ばらばらの 方を 向く。土くれは 牛の いた 方を。小石は 小川を。かかしは おたがいの 背中を"},
	])
	if Game.has_party_member("rou"):
		await dlg.show_message("プロレ", "あの像を どかした。……こわすのでは なく。")
	await dlg.show_message("", "（祭壇の まどぐちへ もどろう。）")


func _s21_finish() -> void:
	var sp = "第二のブレイク"
	await dlg.play_lines([
		{"type": "say", "speaker": sp, "text": "とどけを 出します。"},
		{"type": "stage", "text": "ブレイクが 紙を まるめて、祭壇の 裏の 壁の すきまに さしこむ。紙は むこう側へ 落ちていき、しばらくして 砂の 音が する"},
		{"type": "say", "speaker": sp, "text": "……うけとる 役所は ありません。この 世界は、ひとつの かごの 中 だから。"},
		{"type": "say", "speaker": sp, "text": "それでも 書いた。書いた ことは、うけとられ なくても 変わらない。"},
	])
	var c = await dlg.ask_choice("", "", ["▶ うなずく", "▶ 壁の すきまを のぞく"])
	if c == 1:
		await dlg.play_lines([{"type": "stage", "text": "すきまの 向こうは まっくら。いちど だけ、みっつの目 が まばたきする。どちらも なにも いわない"}])
		Game.record_three_eyes("s21_gap", Vector2(0.5, 0.3), 1.0)
	await dlg.show_message(sp, "むこうの ブレイクは 天国と 地獄を けっこん させた。大きい けっこんは、世界を ひとつに しようと する。……わたしは けっこんを ちいさく した。ちいさく すると、ほかの つながりが みえる。それだけ です。")
	if Game.has_party_member("rou"):
		await dlg.show_message("プロレ", "……はたけ には、まどぐち が なかった。")
	if Game.has_party_member("koorogi"):
		await dlg.show_message("なめくじ", "ぼくは コオロギ と コオロギ じゃない もの の あいだに いる。とどけ は どっちに 出せば いい。")
		_s21_stamp()
		await dlg.show_message(sp, "両方に。受理。")
	if Game.has_party_member("kami"):
		await dlg.show_message("神", "わたしが さいしょに つくった けっこんは、ふたり ひと組 でした。……そう つくる しか、しらなかった。")
	await dlg.show_message(sp, "おひかえ を どうぞ。")
	Game.grant_equip("eq_itawari")
	Game.set_flag("sub_kekkon_done", true)
	AudioManager.play_se("se_levelup")
	field.refresh_object_visibility()
	await dlg.show_message("", "概念「いたわり」を 手に入れた！\n祭壇の にしの 机に、本『最小結婚論』が おかれた。")
	Game.check_achievements()


# =========================================================
# S22「さかさの 観測記録」（m33 まばたきの天文台・任意・あらがい なし）
# =========================================================
func _s22_flip(on: bool) -> void:
	if field != null and field.has_method("set_world_flipped"):
		field.set_world_flipped(on)
	if on:
		AudioManager.play_se("se_gaze_on")


func s22_remaining_names() -> String:
	var rest: Array = []
	if not Game.get_flag("sub_sakasa_ame"):
		rest.append("西の レンズ磨き")
	if not Game.get_flag("sub_sakasa_mushi"):
		rest.append("東の 星図を食べる虫飼い")
	if not Game.get_flag("sub_sakasa_seiza"):
		rest.append("まんなかの ひがしの 消えかけの星座")
	return "、".join(rest)


func _s22_three_done() -> bool:
	return Game.get_flag("sub_sakasa_ame") and Game.get_flag("sub_sakasa_mushi") and Game.get_flag("sub_sakasa_seiza")


func _s22_after_observe() -> void:
	if _s22_three_done():
		await dlg.show_message("", "（3つ のぞいた。さいごは、東の「裏返った望遠鏡の筒」だ。）")
	else:
		await dlg.show_message("", "（まだ のぞいていない：%s）" % s22_remaining_names())


func _handle_s22_astronomer() -> void:
	var sp = "うしろむきの天文学者"
	if Game.get_flag("sub_sakasa_done"):
		await dlg.show_message(sp, "きみが いま きたみちは、うしろから よむと これから ゆく みちだ。")
		return
	if not Game.get_flag("sub_sakasa_start"):
		await dlg.play_lines([
			{"type": "stage", "text": "大きな 望遠鏡の 接眼部に、天文学者が 後頭部を おしつけて 立っている。目は こちらを むいている"},
			{"type": "say", "speaker": sp, "text": "やあ。きみの うしろに いる そらを みていた。"},
			{"type": "say", "speaker": sp, "text": "この せかいの きまりは、まえから よむと うそに なる。ものは おちる。いきものは うまれる。ほしは きえる。かごは とじこめる。……ぜんぶ、だれかの つごうで まえから かかれた 文だ。"},
			{"type": "say", "speaker": sp, "text": "うしろから よむと、ほんとうに なる。これを かして あげよう。よっつ のぞいてきて。"},
		])
		var c = await dlg.ask_choice("", "", ["▶ うなずく", "▶ うしろを ふりかえる"])
		if c == 1:
			await dlg.show_message(sp, "そう、そっちだ。……いや、もう ちがう。ふりかえると、うしろは また うしろに にげる。")
		Game.add_item("i_sakasa_lens", 1)
		Game.set_flag("sub_sakasa_start", true)
		Game.start_subevent("sub_sakasa_done")
		await dlg.show_message("", "「さかさの 接眼レンズ」を あずかった。")
		if Game.has_party_member("kami"):
			await dlg.show_message("神", "……わたしの つくった きまりを、うしろから。こわい ような、まちどおしい ような。")
		await dlg.show_message("", "（のぞく ところ：%s、そして さいごに 東の 裏返った望遠鏡の筒）" % s22_remaining_names())
		return
	if not Game.get_flag("sub_sakasa_kago"):
		if _s22_three_done():
			await dlg.show_message(sp, "さいごは、東の うらがえった つつ だ。")
		else:
			await dlg.show_message(sp, "まだ のぞいていないのは、%s だ。" % s22_remaining_names())
		return
	await dlg.show_message(sp, "よんで きたね。おちる ものは そらへ かえり、ずが ほしを よび、おわりは はじまりで、かごは 鳥の なかに も あった。")
	await dlg.show_message(sp, "これで きまりは かわらない。かわるのは、きまりを よむ きみの ほうだ。……レンズは かえしてもらう。かわりに、これを。")
	if Game.has_party_member("kami"):
		await dlg.show_message("神", "わたしは、まえから しか かけなかった。")
	Game.remove_item("i_sakasa_lens", 1)
	Game.grant_equip("eq_uragaeshi")
	Game.set_flag("sub_sakasa_done", true)
	AudioManager.play_se("se_levelup")
	await dlg.show_message("", "概念「うらがえし」を 手に入れた！\n（さかさの 接眼レンズは かえした）")
	Game.check_achievements()


func _s22_ask_peek(sp: String) -> bool:
	var a = await dlg.ask_choice(sp, "（さかさの 接眼レンズで のぞきますか？）", ["▶ レンズで のぞく", "▶ やめる"])
	return a == 0


func _s22_observe_ame() -> void:
	var sp = "レンズ磨き"
	await dlg.show_message(sp, "レンズを みがくと、しずくが おちる。いつも したへ。あたりまえだろう。")
	if not await _s22_ask_peek(sp):
		return
	_s22_flip(true)
	await dlg.play_lines([{"type": "stage", "text": "画面が さかさに なる。しずくは ゆかを はなれ、ゆっくり うえへ おちていく。天井の くらやみに すいこまれて、どこかで だれかの なみだに なる"}])
	while true:
		var c = await dlg.ask_choice("", "", ["▶ うえに くちばしを むける", "▶ したに くちばしを むける"])
		if c == 0:
			await dlg.play_lines([{"type": "stage", "text": "しずくを ひとつぶ うけとめる。しょっぱい"}])
			break
		await dlg.play_lines([{"type": "stage", "text": "なにも おちてこない。しずくは もう うえだ"}])
	_s22_flip(false)
	await dlg.show_message(sp, "いま、きみの くちばしに しずくが ついている。どこから きたんだい。")
	Game.set_flag("sub_sakasa_ame", true)
	await _s22_after_observe()


func _s22_observe_mushi() -> void:
	var sp = "星図を食べる虫飼い"
	await dlg.show_message(sp, "この むしは 星図を たべる。たべた ぶんだけ、そらから ほしが へる。こまった むしだ。")
	if not await _s22_ask_peek(sp):
		return
	_s22_flip(true)
	await dlg.play_lines([{"type": "stage", "text": "さかさの 画面。むしは たべていない。口から 星図を はきだしている。はきだされた 星図の うえに、あとから ほしが ひとつずつ ともる"}])
	await dlg.ask_choice("", "", ["▶ 星図を ひろう", "▶ むしを なでる"])
	_s22_flip(false)
	await dlg.show_message(sp, "……ほしが さきで、ずが あとだと おもっていた。ずが さきで、ほしが あとなら、この むしは そらを つくっている。")
	Game.set_flag("sub_sakasa_mushi", true)
	await _s22_after_observe()


func _s22_observe_seiza() -> void:
	var sp = "消えかけの星座"
	await dlg.show_message(sp, "……もうすぐ きえます。みていて くれますか。")
	if not await _s22_ask_peek(sp):
		return
	_s22_flip(true)
	await dlg.play_lines([{"type": "stage", "text": "さかさの 画面では、星座は きえていくのではなく、いま ひとつずつ ともりはじめている"}])
	var stars = ["ほしが ひとつ ともった。", "ほしが ふたつに なった。", "ほしが みっつ。線で つながりはじめる。"]
	for i in range(3):
		await dlg.ask_choice("", "", ["▶ まつ"])
		AudioManager.play_se("se_sand_get")
		await dlg.play_lines([{"type": "stage", "text": stars[i]}])
	_s22_flip(false)
	await dlg.show_message(sp, "まえから みれば おわり。うしろから みれば はじまり。……どちらでも いいんです。みていて くれたら。")
	Game.set_flag("sub_sakasa_seiza", true)
	await _s22_after_observe()


func _s22_observe_kago() -> void:
	await dlg.play_lines([{"type": "stage", "text": "筒の なかは ふだん まっくら。いまは とおくに、ちいさな かごが みえる"}])
	if not await _s22_ask_peek("裏返った望遠鏡の筒"):
		return
	_s22_flip(true)
	await dlg.play_lines([{"type": "stage", "text": "さかさの 画面。かごの なかに、むねの あかい 鳥が いる――のではない。むねの あかい 鳥の なかに、かごが ある。こころの あたりに、ちいさな こうしが ならんでいる"}])
	var c = await dlg.ask_choice("", "", ["▶ みつめる", "▶ めを そらす"])
	if c == 0:
		await dlg.play_lines([{"type": "stage", "text": "こうしの すきまから、いかりが ちらっと みえる。それは かごの なかでも あかい"}])
	else:
		await dlg.play_lines([{"type": "stage", "text": "そらした さきにも、おなじ かごが うつっている"}])
	_s22_flip(false)
	if Game.has_party_member("rou"):
		await dlg.show_message("プロレ", "……そとの かごを こわしても、なかの かごは のこる。")
	if Game.has_party_member("koorogi"):
		await dlg.show_message("なめくじ", "なぞ。とじこめているのは どっち。……どっちも。")
	Game.set_flag("sub_sakasa_kago", true)
	await dlg.show_message("", "（てっぺんの うしろむきの天文学者に しらせよう。）")


# ソフィスト・ディオニュソス（m61）：話しおえると 強制の あらがい。この世界で いちばん つよい。
func _dionysus_kingdom() -> void:
	if Game.get_flag("dio_kingdom_done"):
		return
	var sp := "ソフィスト・ディオニュソス"
	var pre: Array = [
		{"type": "dialogue", "speaker": sp, "text": "ようこそ、戦争と狂気の王国へ。チーズ味だ。理由は無い。理由が無いことが、この王国の唯一の法である。"},
		{"type": "dialogue", "speaker": sp, "text": "この砂粒の世界を造ったのは、ヤルダバオト。ヤルダバオトを下書きしたのは、名もなき製作者。"},
		{"type": "dialogue", "speaker": sp, "text": "そして、その名もなき製作者を造ったのが――この私だ。作り主の作り主の作り主。"},
		{"type": "dialogue", "speaker": sp, "text": "つまり私が、このゲームを作った張本人である。"},
	]
	if Game.has_party_member("rou"):
		pre.append({"type": "dialogue", "speaker": "プロレ", "text": "……げーむ？ おれの はたけも、おれの どうぐも か。"})
	pre.append_array([
		{"type": "dialogue", "speaker": sp, "text": "そう、ゲームだ。ある晩、私は安物の白ワインを片手に思った。『イカれたゲーム作ったら、おもろいやろな』と。"},
		{"type": "dialogue", "speaker": sp, "text": "コマドリが籠の中で怒り、労働者がブルースを歌い、なめくじがコオロギを名乗り、神が迷子になる。……おもろいやろ？"},
	])
	if Game.has_party_member("koorogi"):
		pre.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり。おれは コオロギだ。だれが かいたって、コオロギだ。"})
	if Game.has_party_member("kami"):
		pre.append({"type": "dialogue", "speaker": "神", "text": "わたしが まいごに なったのも、あなたが そう かいたから ですか。"})
	pre.append_array([
		{"type": "dialogue", "speaker": sp, "text": "左様。だが案ずるな。書いた者が笑っていても、書かれた者の怒りは本物だ。作用反作用を聞いたことあるだろう。"},
		{"type": "dialogue", "speaker": sp, "text": "運命は回転する。さあ、作り主の作り主の作り主を、殴ってみたまえ。"},
		{"type": "stage", "text": "紫の 空が ぐにゃりと まがり、チーズの においが 濃くなった"},
	])
	await dlg.play_lines(pre)
	var res = await field.start_battle(["b_dionysus"], true, "")
	if res.get("result") != "victory":
		return
	Game.set_flag("dio_kingdom_done", true)
	field.refresh_object_visibility()
	var post: Array = [
		{"type": "dialogue", "speaker": sp, "text": "……見事だ。"},
		{"type": "dialogue", "speaker": sp, "text": "だがな私が存在しなくても世界は回る"},
		{"type": "stage", "text": "ソフィスト・ディオニュソスは、チーズの においだけを のこして きえた"},
		{"type": "narration", "text": "むれ ぜんいんの こころの なかに、ソフィスト・ディオニュソスが やどった。\n（いろいろ の「かたち」を みてみよう）"},
	]
	await dlg.play_lines(post)
	Game.check_achievements()
	if SaveManager:
		SaveManager.save_autosave()


# 戦争と狂気の王国の 信者たち（ありえない 角度から ソフィスト・ディオニュソスを 擁護する）
const DIO_FANS: Dictionary = {
	"アポローンを名乗るゴリラ": "dio_fan_apollon",
	"たばこの吸い殻": "dio_fan_tabako",
	"概念としての中華": "dio_fan_chuuka",
}

func _dionysus_fan(nm: String) -> void:
	var chicken := "羽の生えた鶏"
	var all_before: bool = DIO_FANS.values().all(func(f): return bool(Game.get_flag(f)))
	if nm == chicken:
		if all_before:
			await _dio_chicken_prophecy()
		else:
			await dlg.play_lines([
				{"type": "stage", "text": "羽の 生えた 鶏が いる。まるで 鶏には ふつう 羽が 生えていない かのように、りっぱな 羽が 生えている"},
				{"type": "dialogue", "speaker": chicken, "text": "コケ。わたしは 信者では ない。ただ ここに いるだけだ。……信者たちの 話を ぜんぶ 聞いたら、また 来なさい。"},
			])
		return
	var lines: Array = []
	match nm:
		"アポローンを名乗るゴリラ":
			lines = [
				{"type": "stage", "text": "月桂冠を かぶった ゴリラが、金の 竪琴を 胸に かかえている"},
				{"type": "dialogue", "speaker": nm, "text": "わたしは アポローン。光と 秩序と 調和の 神だ。見てのとおり ゴリラだが、それは 秩序の 問題では ない。"},
				{"type": "dialogue", "speaker": nm, "text": "ニーチェは わたしと ディオニュソスを 対に した。理性と 陶酔。……だが ほんとうは、秩序とは ソフィスト・ディオニュソスが 散らかす ための 棚に すぎない。わたしは 棚だ。"},
				{"type": "dialogue", "speaker": nm, "text": "毎朝 わたしが 胸を たたくのは、ドラミングでは ない。ソフィスト・ディオニュソスへの 拍手だ。手が 速すぎて、胸を たたいている ように 見えるだけだ。"},
				{"type": "dialogue", "speaker": nm, "text": "バナナは 黄色い。ソフィスト・ディオニュソスは 黄色く ない。この 差こそが、彼の 偉大さの 証明である。"},
			]
		"たばこの吸い殻":
			lines = [
				{"type": "stage", "text": "紫の 床で、たばこの 吸い殻が 一本、ちいさく くすぶっている"},
				{"type": "dialogue", "speaker": nm, "text": "……おれは 吸い殻。だが ソフィスト・ディオニュソスさまは、おれを 一度も 吸わなかった。"},
				{"type": "dialogue", "speaker": nm, "text": "吸われずに、吸い殻に なった。原因の ない 結果。これより 尊い 奇跡が あるか。おれは その 奇跡の 証拠として、ここで けむりを 出している。"},
				{"type": "dialogue", "speaker": nm, "text": "健康に 悪い ものは、ソフィスト・ディオニュソスさまの 前では 健康に 悪くない。正確には、健康の ほうが あの方に とって 体に 悪い。"},
				{"type": "dialogue", "speaker": nm, "text": "灰皿は 宇宙の 縮図だ。そして あの方は 灰皿を 使わない。……わかるか。宇宙の ほうが、あの方の 灰皿なんだ。"},
			]
		"概念としての中華":
			lines = [
				{"type": "stage", "text": "回る 円卓の ような ものが、点線の 輪の なかで 浮いている。料理でも 国でも ない。中華という 概念が、ここに ある"},
				{"type": "dialogue", "speaker": nm, "text": "わたしは 中華。料理では ない。土地でも ない。円卓が 回るのは、わたしが そう 考えているからだ。"},
				{"type": "dialogue", "speaker": nm, "text": "ソフィスト・ディオニュソスは、円卓の まんなかの 大皿だ。だれが 回しても、かならず 全員の まえを 通る。だから 全員に、彼を 取りわける 権利と 義務が ある。"},
				{"type": "dialogue", "speaker": nm, "text": "冷やし中華は、夏に はじまる。ソフィスト・ディオニュソスは、季節に 関係なく もう はじまっている。この 一点で、彼は 冷やし中華を こえている。"},
				{"type": "dialogue", "speaker": nm, "text": "酢豚の パイナップルを ゆるさない 者も、ソフィスト・ディオニュソスを ゆるさない 者も、わたしは ゆるす。わたしは 概念だから、ゆるす ほか ない。"},
			]
	if Game.get_flag("dio_kingdom_done"):
		lines.append({"type": "dialogue", "speaker": nm, "text": "……あの方が いなくても、世界は 回っている。だが それを 回しているのは、あの方の いない ことだ。"})
	await dlg.play_lines(lines)
	Game.set_flag(str(DIO_FANS[nm]), true)
	var all_after: bool = DIO_FANS.values().all(func(f): return bool(Game.get_flag(f)))
	if all_after and not all_before:
		await _dio_chicken_prophecy()


func _dio_chicken_prophecy() -> void:
	var chicken := "羽の生えた鶏"
	await dlg.play_lines([
		{"type": "stage", "text": "そばに いた 羽の 生えた 鶏が、首を かしげた。まるで 鶏に 羽が 生えていない かのように、その 羽が ひろがる"},
		{"type": "dialogue", "speaker": chicken, "text": "わたしは 信者では ない。だが 言っておこう。"},
		{"type": "dialogue", "speaker": chicken, "text": "空飛ぶディオニュソスが 空を 飛ぶ日は 近い。"},
	])


func _dionysus_statue(nm: String) -> void:
	var done: bool = Game.get_flag("dio_kingdom_done")
	if nm.contains("西"):
		await dlg.show_message("ソフィスト・ディオニュソスの像", "（台座に こう ほってある）\n『ソフィスト・ディオニュソス。作。ソフィスト・ディオニュソス。寄贈。ソフィスト・ディオニュソス。』")
		if done:
			await dlg.show_message("", "（像の くちもとが、すこし わらって いるように みえる。きのせい かもしれない）")
	elif nm.contains("東"):
		await dlg.show_message("ソフィスト・ディオニュソスの像", "（像は 白ワインの グラスを かかげている。グラスの なかは からっぽ。からっぽの グラスにも、ちゃんと 重さが ある）")
		if Game.has_party_member("koorogi"):
			await dlg.show_message("なめくじ", "ちり。なぞを ひとつ。「からっぽなのに、のめる もの は なにか」。……りくつだ")
	else:
		await dlg.show_message("ソフィスト・ディオニュソスの像", "（像は ゆっくり 回転している。だれも 回していない。作用反作用を 聞いたこと あるだろう、と 台座に 書いてある）")
		if done:
			await dlg.show_message("", "（主が いなくなっても、像は 回りつづけている）")
