extends RefCounted

## 北朝鮮（革命法学広場：m26_kitachousen）
## テムズ川（m23_thames）南岸の「北行きの赤い気球艇」から渡航。
## 北の名探偵・パクチュソンと共に、現実の社会主義法学・革命法学の法理で戦う
## 全8章『革命法学・逆転裁判』シリーズ！
## - 第1章クリア：概念「正義」（eq_seigi）
## - 第2〜7章：各実在法理をテーマにした逆転裁判（全6事件）
## - 第8章（最終章）：プロレ vs パクチュソンの逆転裁判 → 概念「最高規範」（eq_saikou_kihan）＆「回想編」解放！

const MAP_ID: String = "m26_kitachousen"
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")
const Cases = preload("res://scripts/events/kitachousen_cases.gd")

var field
var dlg
var em
var _deco: Node2D = null
var _t: float = 0.0


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_kitachousen(mid: String) -> bool:
	return mid == MAP_ID


static func evidence_count() -> int:
	var n: int = 0
	if bool(Game.get_flag("nk_ev_1")):
		n += 1
	if bool(Game.get_flag("nk_ev_2")):
		n += 1
	if bool(Game.get_flag("nk_ev_3")):
		n += 1
	return n


static func is_chapter_done(ch_num: int) -> bool:
	if ch_num == 1:
		return bool(Game.get_flag("nk_ch1_done")) or bool(Game.get_flag("kitachousen_trial_done"))
	return bool(Game.get_flag("nk_ch%d_done" % ch_num))


static func is_chapter_perfect(ch_num: int) -> bool:
	return bool(Game.get_flag("nk_ch%d_perfect" % ch_num))


static func cleared_chapter_count() -> int:
	var n: int = 0
	for i in range(1, 9):
		if is_chapter_done(i):
			n += 1
	return n


static func next_chapter() -> int:
	for i in range(1, 9):
		if not is_chapter_done(i):
			return i
	return 9


static func is_cleared() -> bool:
	return is_chapter_done(1)


static func is_all_cleared() -> bool:
	return cleared_chapter_count() >= 8


static func texture_for(ch: String, nm: String) -> String:
	if ch == "@":
		if nm.contains("パクチュソン"):
			return "res://art/npcs/npc_park_jusong.png"
		if nm.contains("ブルジョワ的反革命分子"):
			return "res://art/npcs/npc_bourgeois_suspect.png"
		if nm.contains("偽装模範労働者"):
			return "res://art/npcs/npc_nk_ch2_cho.png"
		if nm.contains("形式法学の亡霊"):
			return "res://art/npcs/npc_nk_ch3_pashuka.png"
		if nm.contains("功名心の予審官"):
			return "res://art/npcs/npc_nk_ch4_li.png"
		if nm.contains("退廃文化の密売人"):
			return "res://art/npcs/npc_nk_ch5_verlaine.png"
		if nm.contains("特権の腐敗幹部"):
			return "res://art/npcs/npc_nk_ch6_kim.png"
		if nm.contains("官僚機械"):
			return "res://art/npcs/npc_nk_ch7_machine.png"
		if nm.contains("最終法廷の弁護台"):
			return "res://art/npcs/obj_nk_ch8_stand.png"
		if nm.contains("気球艇"):
			return "res://art/npcs/obj_north_airship.png"
		if nm.contains("革命法学の記念塔"):
			return "res://art/npcs/obj_juche_monument.png"
		if nm.contains("成分調査書") or nm.contains("二重帳簿"):
			return "res://art/npcs/obj_book.png"
		if nm.contains("生活総和") or nm.contains("押収"):
			return "res://art/npcs/obj_box.png"
		if nm.contains("暗号書簡") or nm.contains("暗号無線機"):
			return "res://art/npcs/obj_letter.png"
		if nm.contains("配給係"):
			return "res://art/npcs/npc_spinner_a.png"
		if nm.contains("清掃員") or nm.contains("人民班長"):
			return "res://art/npcs/npc_sound_granny.png"
		if nm.contains("予審員") or nm.contains("書記官"):
			return "res://art/npcs/npc_archivist.png"
	if ch == "k" and nm.contains("革命法学の石碑"):
		return "res://art/npcs/obj_babel_tablet.png"
	return ""


static func _dock_chapter_for_name(nm: String) -> int:
	if nm.contains("ブルジョワ的反革命分子"): return 1
	if nm.contains("偽装模範労働者"): return 2
	if nm.contains("形式法学の亡霊"): return 3
	if nm.contains("功名心の予審官"): return 4
	if nm.contains("退廃文化の密売人"): return 5
	if nm.contains("特権の腐敗幹部"): return 6
	if nm.contains("官僚機械"): return 7
	if nm.contains("最終法廷の弁護台"): return 8
	return 0


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "@":
		var dch: int = _dock_chapter_for_name(nm)
		if dch > 0:
			var show_now: bool = (next_chapter() == dch)
			return [show_now, show_now]
	return []


func on_map_built() -> void:
	clear()
	_deco = Node2D.new()
	_deco.z_index = 2
	_deco.draw.connect(_draw_deco)
	field.map_renderer.add_child(_deco)
	if not bool(Game.get_flag("kitachousen_intro_seen")):
		_play_intro.call_deferred()


func clear() -> void:
	if _deco != null and is_instance_valid(_deco):
		_deco.queue_free()
	_deco = null


func process(delta: float) -> void:
	_t += delta
	if _deco != null and is_instance_valid(_deco):
		_deco.queue_redraw()


func _draw_deco() -> void:
	if _deco == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.2)

	# 1. 中央法廷壇・記念塔の荘厳な紅金スポットライト（全8章制覇後は極光の黄金オーラ！）
	var mon_p: Vector2 = Vector2(15 * 16 + 8, 6 * 16 + 8)
	if is_all_cleared():
		_deco.draw_circle(mon_p, 44.0 + pulse * 5.0, Color(1.0, 0.86, 0.36, 0.14))
		_deco.draw_arc(mon_p, 26.0 + pulse * 3.0, 0.0, TAU, 32, Color(1.0, 0.92, 0.52, 0.45), 1.5)
	else:
		_deco.draw_circle(mon_p, 38.0 + pulse * 4.0, Color(0.95, 0.22, 0.28, 0.11))
		_deco.draw_circle(mon_p, 20.0, Color(1.0, 0.84, 0.42, 0.13))

	# 2. パクチュソン＆被告席のスポットライト（全8章クリアまで常に点灯！）
	var park_p: Vector2 = Vector2(12 * 16 + 8, 9 * 16 + 8)
	_deco.draw_circle(park_p, 18.0 + pulse * 2.0, Color(1.0, 0.86, 0.48, 0.14))
	if not is_all_cleared():
		var sus_p: Vector2 = Vector2(18 * 16 + 8, 9 * 16 + 8)
		var dock_col: Color = Color(1.0, 0.78, 0.34, 0.16) if next_chapter() == 8 else Color(0.82, 0.34, 0.92, 0.13)
		_deco.draw_circle(sus_p, 18.0 + pulse * 2.5, dock_col)

	# 3. 第1章の未収集予審資料スポットに黄金のビーコンを表示
	if not is_cleared():
		var clues: Array = [
			["nk_ev_1", Vector2(5 * 16 + 8, 13 * 16 + 8)],
			["nk_ev_2", Vector2(25 * 16 + 8, 13 * 16 + 8)],
			["nk_ev_3", Vector2(15 * 16 + 8, 3 * 16 + 8)],
		]
		for cl in clues:
			if not bool(Game.get_flag(str(cl[0]))):
				var cp: Vector2 = cl[1]
				_deco.draw_arc(cp, 11.0 + pulse * 4.5, 0.0, TAU, 24, Color(1.0, 0.88, 0.40, 0.55 - pulse * 0.25), 1.5)
				_deco.draw_circle(cp, 6.0, Color(1.0, 0.84, 0.36, 0.16))


func _play_intro() -> void:
	if not is_kitachousen(Game.map_id) or bool(Game.get_flag("kitachousen_intro_seen")):
		return
	Game.set_flag("kitachousen_intro_seen", true)
	var lines: Array = [
		{"type": "narration", "text": "テムズ川の 濃い 霧を 突き抜けた 赤い 気球艇が、荘厳な 大理石と 紅星が そびえる 広場『北朝鮮』へ 降り立った。"},
		{"type": "dialogue", "speaker": Game.hero_name, "text": "（……契約書と 霧の テムズ川の すぐ 向こうに、こんなに 張り詰めた 法廷広場が あるなんて。中央の 壇上に、鋭い 目をした 探偵さんが 立っている。）"},
	]
	if Game.has_party_member("rou"):
		lines.append({"type": "dialogue", "speaker": "プロレ", "text": "おいおい、すげえ 気合いの 入った 広場じゃねえか！ あの 赤い 星の コートを 着た 男が、噂の『北の名探偵』か？"})
	if Game.has_party_member("koorogi"):
		lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。英国の『契約と制度』の 次は、北の『革命法学』か。この 世界の 地理は、距離じゃなく 法哲学の 対立軸で つながっているらしいな。"})
	if Game.has_party_member("kami"):
		lines.append({"type": "dialogue", "speaker": "神", "text": "法が 誰の ために あるのかを 問い詰める、厳格な 気配が 満ちています。……まずは 中央の 壇上の 探偵さんに 話を 聞いてみましょう。"})
	lines.append({"type": "narration", "text": "【北朝鮮・革命法学広場】中央壇上の『北の名探偵・パクチュソン』に 話しかけよう。（全8章の『革命法学・逆転裁判』に挑戦できる！）"})
	await dlg.play_lines(lines)


func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))

	if ch == "@" and nm.contains("気球艇"):
		var ans: int = await dlg.ask_choice("テムズ川行きの赤い気球艇", "赤い 気球艇で 霧の『テムズ川』へ 戻りますか？", ["テムズ川へ 戻る", "まだ 残る"])
		if ans == 0:
			AudioManager.play_se("se_portal")
			Game.change_to_field("m23_thames", Vector2i(65, 30))
		return true

	if ch == "k" and nm.contains("革命法学の石碑"):
		await dlg.show_message("革命法学の石碑", "『社会主義・革命法学の三大法理』\n一、労働階級的原則と階級路線（刑法2条・刑訴法2条）：法は中立に非ず。階級的本質・出身成分・大衆の知恵に依拠せよ。\n二、社会的危険性と類推適用（罪刑法定主義批判）：明文の抜け穴を許さず、制度への実質的危険性を類推条項で断罪せよ。\n三、反革命の敵対的目的と最高規範：一般経済犯（社会的教養）と、体制転覆の敵対分子（断固たる独裁制裁）を峻別せよ。")
		return true

	if ch == "@" and nm.contains("革命法学の記念塔"):
		var cl_cnt: int = cleared_chapter_count()
		var extra: String = "\n\n【全8章制覇の碑文】『法を超えし 魂の声――概念「最高規範」ここに 刻まる』" if is_all_cleared() else ("\n\n現在の 革命法学・逆転裁判 進行：%d／8章 制覇" % cl_cnt)
		await dlg.show_message("革命法学の記念塔", "紅星と 黄金の 天秤が 刻まれた 記念塔。\n台座には『法とは 支配階級の 意思の 体系であり、プロレタリア独裁の 鋭利なる 武器である』と 彫られている。" + extra)
		return true

	if ch == "@" and nm.contains("パクチュソン"):
		await _talk_park_jusong()
		return true

	if ch == "@" and nm.contains("ブルジョワ的反革命分子"):
		await _talk_bourgeois_suspect()
		return true

	if ch == "@":
		var dch_i: int = _dock_chapter_for_name(nm)
		if dch_i >= 2 and dch_i <= 8:
			await _talk_dock_defendant(dch_i)
			return true

	if ch == "@" and (nm.contains("成分調査書") or nm.contains("二重帳簿")):
		await _inspect_evidence_1()
		return true

	if ch == "@" and (nm.contains("生活総和") or nm.contains("押収")):
		await _inspect_evidence_2()
		return true

	if ch == "@" and (nm.contains("暗号書簡") or nm.contains("暗号無線機")):
		await _inspect_evidence_3()
		return true

	if ch == "@" and nm.contains("配給係"):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "配給係の労働者", "text": "聞いてくれよ！ あの シルクハットの 旦那は『法の下の平等だ、俺の 計算違いも 労働者の ミスと 同じ 事務過失だ』って ほざいてるんだ！"},
			{"type": "dialogue", "speaker": "配給係の労働者", "text": "ふざけるな！ 俺たちは 額に 汗して パンを 焼いてるんだぞ。倉庫の 棚に『予審の成分調査書と配給台帳』が あるから、ヤツの 階級的本質を 見てやってくれ！"},
		])
		return true

	if ch == "@" and (nm.contains("清掃員") or nm.contains("人民班長")):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "人民班長の清掃員", "text": "あたしは この 地区30戸の 人民班長さ。毎週の『生活総和』で みんなが 自己批判と 相互批判を するのに、あの 旦那だけ いつも 抜け道ばかり 探してるんだよ。"},
			{"type": "dialogue", "speaker": "人民班長の清掃員", "text": "『刑法典に 書いてない 取引だから 合法だ』なんて 嘯いてね。東の『生活総和・押収木箱』に、人民班の 告発記録と 退廃的な 舶来石鹸の 契約書が 入ってるよ！"},
		])
		return true

	if ch == "@" and (nm.contains("予審員") or nm.contains("書記官")):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "人民保安の予審員", "text": "刑事訴訟法に 則り、予審段階で 被疑者の 通信と 財産目録を 押収しました。"},
			{"type": "dialogue", "speaker": "人民保安の予審員", "text": "被告は『ただの 一般経済犯だ、自白による減刑と 社会的教養で 済ませろ』と 主張していますが――奥の『傍受暗号書簡』を 読めば、その 敵対的目的が 明白です！"},
		])
		return true

	return false


func _talk_park_jusong() -> void:
	var sp := "北の名探偵・パクチュソン"

	# === 全8章 制覇後：回想編（任意の章を再プレイ）解放！ ===
	if is_all_cleared():
		var pick_all: int = await dlg.ask_choice(sp, "ようこそ、同志 %s！ そして わが 生涯最高の 論敵・プロレよ！\n全8章を 論破し抜いた 今、どの 裁判でも『回想編』として やり直せるぞ。" % Game.hero_name, [
			"✦ 回想編：任意の章（第1〜8章）の論証をやり直す",
			"革命法学の 講義を 聞く",
			"また 来る",
		])
		if pick_all == 0:
			await _open_replay_menu()
		elif pick_all == 1:
			await _park_lecture()
		return

	# === 第1章クリア済み・第2〜8章 進行中！ ===
	if is_chapter_done(1):
		var nxt: int = next_chapter()
		var nxt_title: String = str(Cases.CHAPTER_TITLES[nxt - 1])
		var nxt_btn: String = ("▶【最終決戦】%s に挑む！" % nxt_title) if nxt == 8 else ("▶ %s に挑む！" % nxt_title)
		var prompt: String = "革命法学・逆転裁判（進行：%d／8章 制覇）\n次は『%s』だ！ 準備は よいか、同志 %s？" % [cleared_chapter_count(), nxt_title, Game.hero_name]
		if nxt == 8:
			prompt = "革命法学・逆転裁判（進行：7／8章 制覇）\nついに 最終章――『プロレ vs パクチュソン』の 逆転裁判だ！ 全8章制覇で 概念「最高規範」＆「回想編」が 解放されるぞ！"
		var pick_mid: int = await dlg.ask_choice(sp, prompt, [
			nxt_btn,
			"革命法学の 講義を 聞く",
			"また 来る",
		])
		if pick_mid == 0:
			await _run_case_chapter(nxt, false)
		elif pick_mid == 1:
			await _park_lecture()
		return

	# === 第1章（広場での証拠収集 → 公開論証裁判） ===
	var ev_n: int = evidence_count()
	if not bool(Game.get_flag("nk_case_started")):
		Game.set_flag("nk_case_started", true)
		var lines: Array = [
			{"type": "dialogue", "speaker": sp, "text": "ほう、ブルジョワ契約法の 本場・テムズ川から 飛んできた コマドリと 仲間たちだな。"},
			{"type": "dialogue", "speaker": sp, "text": "私が 北の名探偵、パクチュソンだ。……いま まさに、厄介な 知能犯と 対峙している ところだ。"},
			{"type": "dialogue", "speaker": sp, "text": "右の 被告席の 男――あれは 人民の 配給網を 食い物にし、体制を 内側から 腐らせようとした『ブルジョワ的反革命分子』だ。"},
			{"type": "dialogue", "speaker": sp, "text": "ところが ヤツは 西側の 近代法学――『法の下の平等』『罪刑法定主義』『契約の自由』を 盾にして、合法的な 言い逃れを 企てておる！"},
			{"type": "dialogue", "speaker": sp, "text": "まずは 第1章の 現場検証だ！ 広場の 3箇所から 予審・人民班の 記録を 集めてきてくれ！（※全8章の 革命法学裁判を 制覇すれば、究極の 概念『最高規範』も 授けよう！）"},
		]
		if Game.has_party_member("rou"):
			lines.append({"type": "dialogue", "speaker": "プロレ", "text": "なるほどな！ 法律の 条文の すき間を ついて 労働者を 騙す 手口か――テムズ川の『制度』と 同じ 臭いが するぜ。やってやろうじゃねえか！"})
		if Game.has_party_member("koorogi"):
			lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。『法の下の平等』と『階級路線』、『罪刑法定主義』と『類推適用』の ガチンコ対決か。これは 面白い 見世物に なりそうだ。"})
		await dlg.play_lines(lines)
		if field.has_method("_update_hud"):
			field._update_hud()
		return

	if ev_n < 3:
		var missing: Array = []
		if not bool(Game.get_flag("nk_ev_1")):
			missing.append("西の倉庫（予審の成分調査書と配給台帳）")
		if not bool(Game.get_flag("nk_ev_2")):
			missing.append("東の木箱（人民班の生活総和・押収木箱）")
		if not bool(Game.get_flag("nk_ev_3")):
			missing.append("北の予審室（予審員の傍受暗号書簡）")
		await dlg.play_lines([
			{"type": "dialogue", "speaker": sp, "text": "第1章の 予審・大衆資料は 現在 %d／3 件だ。" % ev_n},
			{"type": "dialogue", "speaker": sp, "text": "残りの 現場――%s を 検証してきてくれ！ 光の 輪が 目印だ。" % "・".join(missing)},
		])
		return

	var go: int = await dlg.ask_choice(sp, "見事だ！ 予審調書と 人民班の 記録、3つの 決定的資料が すべて 揃ったぞ。\nいよいよ 第1章の 公開論証裁判を 開廷する！ 準備は よいか？", [
		"第1章：公開論証裁判を 開廷する！",
		"もう少し 準備する",
	])
	if go == 0:
		await _run_tribunal_ch1(false)


func _park_lecture() -> void:
	var sp := "北の名探偵・パクチュソン"
	await dlg.play_lines([
		{"type": "dialogue", "speaker": sp, "text": "よいか、同志。西側の ブルジョワ法学は『法は 誰に対しても 中立で、条文に 書いてないことは 裁けない』と 教える。"},
		{"type": "dialogue", "speaker": sp, "text": "だが 現実の 革命法学（社会主義法学）は、その 形式主義こそ 搾取階級を 守る 隠れ蓑だと 見抜いたのだ。"},
		{"type": "dialogue", "speaker": sp, "text": "『労働階級的原則（階級路線）』『社会的危険性と 類推適用』『大衆路線と 生活総和』『客観的証拠主義』『社会政治的生命体論』――そして 成文法を 越える『最高規範』。"},
		{"type": "dialogue", "speaker": sp, "text": "……だが 法の 論理が 完璧に 閉じた 瞬間、法は『もうひとつの檻』にも なる。それを 見極め続けることこそ、真の 正義なのだ。"},
	])


func _open_replay_menu() -> void:
	var page: int = 0
	while true:
		var start_i: int = page * 4
		var end_i: int = mini(start_i + 4, 8)
		var labels: Array = []
		var nums: Array = []
		for idx in range(start_i, end_i):
			var cnum: int = idx + 1
			var badge: String = " ★完全論破" if is_chapter_perfect(cnum) else " ★済"
			labels.append(str(Cases.CHAPTER_TITLES[idx]) + badge)
			nums.append(cnum)
		if page == 0:
			labels.append("第5〜8章へ ▶")
		else:
			labels.append("◀ 第1〜4章へ")
		labels.append("やめる")
		var pick: int = await dlg.ask_choice("✦ 回想編：革命法学・逆転裁判（%d／2ページ）" % (page + 1), "やり直したい 章を えらんでください（第1〜8章・すべて再演可能）", labels)
		var chosen: String = str(labels[pick]) if pick >= 0 and pick < labels.size() else "やめる"
		if chosen == "やめる":
			return
		if chosen.begins_with("第5"):
			page = 1
			continue
		if chosen.begins_with("◀"):
			page = 0
			continue
		var target_ch: int = int(nums[pick])
		if target_ch == 1:
			await _run_tribunal_ch1(true)
		else:
			await _run_case_chapter(target_ch, true)
		return


func _talk_bourgeois_suspect() -> void:
	var sp := "ブルジョワ的反革命分子"
	var ev_n: int = evidence_count()
	if ev_n < 3:
		await dlg.play_lines([
			{"type": "dialogue", "speaker": sp, "text": "ほっほっほ、近代法治主義の 基本を ご存じかな？『法の下の平等』『罪刑法定主義』『契約の自由』――わたくしは 何ひとつ 条文に 触れておりませんぞ！"},
			{"type": "dialogue", "speaker": sp, "text": "そんな 古臭い 革命法学とやらで わたくしを 論破できるものなら、予審資料を 3つ 揃えて 挑んでみたまえ！"},
		])
		return
	var go: int = await dlg.ask_choice(sp, "ほう、予審調書と 人民班の 記録を 集めてきたかね？ 面白い、近代ブルジョワ法学の 正当性を 教えてやろう！", [
		"第1章：パクチュソンと共に 公開論証裁判を始める！",
		"まだ 待つ",
	])
	if go == 0:
		await _run_tribunal_ch1(false)


func _talk_dock_defendant(ch_num: int) -> void:
	var taunts: Dictionary = {
		2: ["偽装模範労働者・チョ", "ふふん、私は 生産目標120%の 模範労働者だ！ 憲法63条の もと、私に 楯突くつもりかね？"],
		3: ["形式法学の亡霊・パシュカ", "くくく……社会主義では 法そのものが 死滅するのだよ。存在しない 法で 私を 裁いてみたまえ！"],
		4: ["功名心の予審官・リ", "ふん、パン屋の 自白書は すでに 取ってある。『自白は 証拠の 女王』――文句が あるなら 法廷で 聞こう！"],
		5: ["退廃文化の密売人・ヴェルレーヌ", "やあ、小鳥さん。甘い ラヴェンダーの 詩集を 裁くなんて 野暮だよ。表現の自由と 戦う 気かい？"],
		6: ["特権の腐敗幹部・キム局長", "無礼者め！ 核心階層の 局長たる 私を 被告席に 立たせるとは いい 度胸だ！ 返り討ちにしてやる！"],
		7: ["官僚機械・法規執行委員会", "ガチャン、ガチャン。規定違反ゼロ。押印不備ノ 書類ニヨル 異議申立テハ 受理不可デアル。"],
		8: ["最終法廷の弁護台", "紅星と 黄金の 天秤が 静かに 輝いている――いよいよ 最終決戦『プロレ vs 北の名探偵・パクチュソン』の 幕が 上がる！"],
	}
	var pair: Array = taunts.get(ch_num, ["被告", "さあ、革命法廷で 決着を つけよう！"])
	var sp: String = str(pair[0])
	var line: String = str(pair[1])
	var btn: String = "▶【最終決戦】第8章：プロレ vs パクチュソン を開廷する！" if ch_num == 8 else ("▶ %s を開廷する！" % str(Cases.CHAPTER_TITLES[ch_num - 1]))
	var pick: int = await dlg.ask_choice(sp, line, [btn, "まだ 待つ"])
	if pick == 0:
		await _run_case_chapter(ch_num, false)


func _inspect_evidence_1() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_1")):
		await dlg.show_message("資料①『予審の成分調査書と配給台帳』", "被告の 出身成分（旧地主・投機商人の系譜）と、職務上の 地位を 利用して 主動的に パン配給を 3割 抜いていた 予審調書。\n刑法第2条『労働階級的原則』および 第32条『主動分子・職務上の地位利用による加重』の 根拠。")
		return
	Game.set_flag("nk_ev_1", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "配給倉庫の 棚から、『予審の成分調査書』と 改ざんされた『配給台帳』を 発見した！"},
		{"type": "dialogue", "speaker": sp, "text": "（虫眼鏡を かざす）……なるほど！ ヤツは 旧地主・投機商人の 出身成分を 隠し、倉庫管理の 職務上の 地位を 利用して 主動的に パンを 抜いていたのか！"},
		{"type": "dialogue", "speaker": sp, "text": "刑法第2条『労働階級的原則』と 第32条『犯罪の主動分子・職務利用』――形式的な 平等を 装う ヤツの 階級的本質を 暴く 資料①を 確保したぞ！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message(sp, "3つの 予審・大衆資料が すべて 揃った！ 中央壇上へ 戻り、第1章の 公開論証裁判を 開廷しよう！")


func _inspect_evidence_2() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_2")):
		await dlg.show_message("資料②『人民班の生活総和録と押収石鹸契約書』", "30戸単位の 人民班『生活総和（自己批判・相互批判）』で 集まった 大衆告発と、刑法典の 明文の 抜け穴を 突いた『退廃的フランス石鹸の 私的物々交換契約書』。\n『社会的危険性』と『類推適用』を 発動する 決定的根拠。")
		return
	Game.set_flag("nk_ev_2", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "押収木箱から、人民班の『生活総和・相互批判録』と ラヴェンダー香る『フランス石鹸の 私的契約書』を 発見した！"},
		{"type": "dialogue", "speaker": sp, "text": "おおっ！ 刑事訴訟法第2条『大衆の力および知恵に依拠する』大衆路線が 活きたな！ 人民班の 相互批判で、ヤツの 抜け穴取引が すべて 記録されている！"},
		{"type": "dialogue", "speaker": sp, "text": "ヤツは『現行刑法典に 舶来石鹸の 物々交換を 禁じる 明文はない』と 嘯いているが……革命法学には『社会的危険性』と『類推適用』が ある！ 資料②を 確保した！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message(sp, "3つの 予審・大衆資料が すべて 揃った！ 中央壇上へ 戻り、第1章の 公開論証裁判を 開廷しよう！")


func _inspect_evidence_3() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_3")):
		await dlg.show_message("資料③『予審員の傍受暗号書簡』", "『計画配給を 内側から 麻痺させ、社会主義制度への 不信を 煽り、西側投機資本へ 引き渡す』と 記された 暗号書簡。\n単なる 経済秩序違反（一般犯罪）ではなく、体制転覆を 企図する『反国家・反革命の 敵対的目的』を 立証する 切り札。")
		return
	Game.set_flag("nk_ev_3", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "予審員の 机から、被告の 暗号署名入り『反国家・敵対書簡』の 押収調書を 確認した！"},
		{"type": "dialogue", "speaker": sp, "text": "『パンの 配給遅延を 演出し、人民の 思想を 動揺させ、社会主義制度を 内側から 転覆させる』だと……！"},
		{"type": "dialogue", "speaker": sp, "text": "これで ヤツの 逃げ道は 絶たれた！ 単なる『一般経済犯（社会的教養の対象）』ではなく、時効なき『反国家・反革命犯罪』の 敵対的目的が 立証されたぞ！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message(sp, "3つの 予審・大衆資料が すべて 揃った！ 中央壇上へ 戻り、第1章の 公開論証裁判を 開廷しよう！")


# =========================================================
# 共通ヘルパー：台詞フォーマット（%HERO% 置換＆パーティ条件フィルタ）
# =========================================================
func _format_lines(raw_lines: Array) -> Array:
	var out: Array = []
	for item in raw_lines:
		if not (item is Dictionary):
			continue
		var p_req: String = str(item.get("party", ""))
		if p_req != "" and not Game.has_party_member(p_req):
			continue
		var cp: Dictionary = item.duplicate()
		cp.erase("party")
		if cp.has("speaker"):
			cp["speaker"] = str(cp["speaker"]).replace("%HERO%", Game.hero_name)
		if cp.has("text"):
			cp["text"] = str(cp["text"]).replace("%HERO%", Game.hero_name)
		out.append(cp)
	return out


# =========================================================
# 第2章〜第8章 共通・逆転裁判エンジン
# =========================================================
func _run_case_chapter(ch_num: int, is_replay: bool) -> void:
	var cdata: Dictionary = Cases.get_case(ch_num)
	if cdata.is_empty():
		return
	var pk := "北の名探偵・パクチュソン"
	var mistakes: int = 0
	var is_finale: bool = bool(cdata.get("is_finale", false))

	AudioManager.play_se("se_oddity")
	await dlg.play_lines(_format_lines(cdata.get("intro", [])))

	var rounds: Array = cdata.get("rounds", [])
	for r_idx in range(rounds.size()):
		var rd: Dictionary = rounds[r_idx]
		var setup_lines: Array = [{"type": "narration", "text": str(rd.get("banner", ""))}]
		setup_lines.append_array(_format_lines(rd.get("setup", [])))
		await dlg.play_lines(setup_lines)

		var p_title: String = str(rd.get("prompt_title", "【異議あり！】")).replace("%HERO%", Game.hero_name)
		var p_body: String = str(rd.get("prompt_body", "")).replace("%HERO%", Game.hero_name)
		var choices: Array = rd.get("choices", [])
		var correct_i: int = int(rd.get("correct", 0))
		var wrong_msgs: Array = rd.get("wrong_msgs", [])

		while true:
			var picked: int = await dlg.ask_choice(p_title, p_body, choices)
			if picked == correct_i:
				if r_idx == rounds.size() - 1:
					AudioManager.play_se("se_levelup")
				else:
					AudioManager.play_se("se_hit")
				await dlg.play_lines(_format_lines(rd.get("success", [])))
				break
			mistakes += 1
			AudioManager.play_se("se_cancel")
			# Map picked index (skipping correct_i) into wrong_msgs
			var w_idx: int = picked if picked < correct_i else (picked - 1)
			var wm: Dictionary = wrong_msgs[clampi(w_idx, 0, maxi(0, wrong_msgs.size() - 1))] if wrong_msgs.size() > 0 else {"speaker": pk, "text": "論点が ずれているぞ！ もう一度 考え直せ！"}
			var wsp: String = str(wm.get("speaker", pk)).replace("%HERO%", Game.hero_name)
			var wtx: String = str(wm.get("text", "")).replace("%HERO%", Game.hero_name)
			await dlg.show_message(wsp, wtx)

	await dlg.play_lines(_format_lines(cdata.get("outro", [])))

	var perfect: bool = (mistakes == 0)
	if perfect:
		Game.set_flag("nk_ch%d_perfect" % ch_num, true)

	if is_replay:
		var perf_s: String = " ★完全論破！" if perfect else "（ミス回数：%d回）" % mistakes
		await dlg.show_message("✦ 回想編 完了 ✦", "%s を 再現完了した！%s" % [str(cdata.get("title", "")), perf_s])
		return

	Game.set_flag("nk_ch%d_done" % ch_num, true)
	field.refresh_object_visibility()
	var g_orbs: int = int(cdata.get("orbs", 2))
	var g_biro: int = int(cdata.get("biro", 300))
	if perfect:
		g_orbs += (3 if is_finale else 1)
	GachaSystem.add_orbs(g_orbs)
	Game.birobiro += g_biro

	if is_finale:
		Game.grant_equip("eq_saikou_kihan")
		AudioManager.play_se("se_levelup")
		var fin_msg: String = "『革命法学・逆転裁判』全8章を すべて 論破し抜いた！！\n\n究極の概念「最高規範」を てにいれた！\n（いのち+15%・くちばし+18%・はね+16%・こころ+18%・はやさ+10%・会心+15%・4種状態異常耐性・開始時よろこび＆かなしみの糸+1）\n\nさらに かのうせい ×%d ＋ びろびろ %dまい を 獲得！\n★『回想編』が 解放された！（パクチュソンから第1〜8章の 任意の 論証を いつでも やり直せます）" % [g_orbs, g_biro]
		if perfect:
			fin_msg += "\n\n★ 最終決戦・完全論破ボーナス込み！"
		await dlg.show_message("✦ 全8章完遂・概念『最高規範』獲得！ ✦", fin_msg)
	else:
		var msg: String = "%s を 解決した！\nかのうせい ×%d ＋ びろびろ %dまい を てにいれた！%s\n（進行：%d／8章 制覇。パクチュソンに 話しかけると 第%d章へ 進めます）" % [
			str(cdata.get("title", "")),
			g_orbs, g_biro,
			"\n★ 完全論破（ノーミス）ボーナス：かのうせい +1 込み！" if perfect else "",
			cleared_chapter_count(),
			ch_num + 1,
		]
		await dlg.show_message("✦ 逆転判決・解決！ ✦", msg)

	if field.has_method("_update_hud"):
		field._update_hud()
	Game.state_changed.emit()
	if SaveManager != null:
		SaveManager.save_autosave()


# =========================================================
# 第1章：革命法学・公開論証裁判（現実の社会主義法学 vs 近代ブルジョワ法学）
# =========================================================
func _run_tribunal_ch1(is_replay: bool) -> void:
	var pk := "北の名探偵・パクチュソン"
	var sus := "ブルジョワ的反革命分子"
	var mistakes: int = 0

	AudioManager.play_se("se_oddity")
	await dlg.play_lines([
		{"type": "narration", "text": "――第1章『配給倉庫とブルジョワ的反革命分子』！ 紅星の 記念塔の もと、人民参審員と 人民班の 大衆が 見守る なか、公開論証裁判が 開廷した！"},
		{"type": "dialogue", "speaker": pk, "text": "開廷を 宣言する！ これより 近代ブルジョワ法学の 偽善を 盾にする 被告を、革命法学の 厳正なる 法理によって 論破・断罪する！"},
		{"type": "dialogue", "speaker": sus, "text": "ふふん、面白い！ 法律の 専門家たる わたくしが、近代法治主義の 鉄壁の 論理で 黙らせてやろう！"},
	])

	# --- 第1論証：『法の下の平等・形式主義』vs『労働階級的原則・階級路線（刑法2条・32条）』 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【第1論証：法の下の平等 vs 労働階級的原則（階級路線）】"},
		{"type": "dialogue", "speaker": sus, "text": "第一に！ 近代法の 大原則『法の下の平等』を 持ち出そう。パンの 数量が 合わなかったのは、労働者が やりがちな 些細な 計算ミスと 同じ『単なる 事務過失』だ！"},
		{"type": "dialogue", "speaker": sus, "text": "誰が やっても 同じ 行為は 同じ 軽微な ミス！ わたくしの 出身成分や 職位を 持ち出して 特別に 重く 見るなど、近代法違反の 差別ですぞ！"},
		{"type": "dialogue", "speaker": pk, "text": "来たぞ 同志 %s！ 行為の 表面だけを 切り取る ブルジョワ的『形式平等』の 詭弁だ！ 革命法学の 法理で どう 撃ち抜く！？" % Game.hero_name},
	])
	while true:
		var c1: int = await dlg.ask_choice("【第1論証】ブルジョワ『形式平等』を論破せよ！", "『労働者の計算ミスと同じ事務過失だ、出自や地位を見るな』という抗弁を革命法学で砕け！", [
			"『法の下の平等は大事なので、今回は労働者と同じ口頭注意にしよう』と譲歩する",
			"『予審の成分調査書』と刑法2条【労働階級的原則】・32条【主動分子】を突きつけ、法は階級闘争の武器であり搾取階級の主動的横領は過失と本質が異なると論破する！",
			"『中立・無階級の純粋法学に照らして、計算機の故障だけを審理する』と主張する",
		])
		if c1 == 1:
			AudioManager.play_se("se_hit")
			await dlg.play_lines([
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（異議あり！！ 法は 中立な 飾りじゃない！ 労働者の うっかりミスと、地位を 使って 計画的に パンを 抜く 主動分子を『同じ』と 呼ぶのが 嘘なんだ！）"},
				{"type": "dialogue", "speaker": pk, "text": "まさに 革命法学の 精髄だ！！ 朝鮮刑法第2条『労働階級的原則』および 第32条『主動分子・職務利用の加重』――抽象的な 平等を 隠れ蓑にする ブルジョワ形式主義は 完全に 粉砕された！"},
				{"type": "dialogue", "speaker": sus, "text": "ぐぬぬっ……！ 階級的本質だと！？ だが、まだ わたくしには 最強の 盾が あるぞ！"},
			])
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c1 == 0:
			await dlg.show_message(pk, "待て 同志！ 搾取者と 労働者を 形式的に 同一視することこそ ブルジョワ法学の 罠だ！ 刑法第2条の『労働階級的原則』を 思い出せ！")
		else:
			await dlg.show_message(pk, "ケルゼン風の『純粋法学』は 革命法学が 最も 批判する ブルジョワ形式主義だぞ！ 階級路線と 予審の 成分調査書で 撃ち抜け！")

	# --- 第2論証：『罪刑法定主義・契約自由』vs『社会的危険性と類推適用（旧刑法10条・パシュカーニス批判）』 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【第2論証：罪刑法定主義 vs 社会的危険性と類推適用】"},
		{"type": "dialogue", "speaker": sus, "text": "第二に！ わたくしが フランス石鹸を パンと 交換したのは、当事者同士の 合意に 基づく『契約の自由』だ！"},
		{"type": "dialogue", "speaker": sus, "text": "しかも 現行の 刑法典を 隅から 隅まで 読みたまえ！『ラヴェンダー石鹸の 特殊な 交換』を 禁じる 明文規定は 一文字も 書いていない！ 近代刑法の 大原則『罪刑法定主義（法律なければ刑罰なし・類推解釈の禁止）』により、わたくしは 無罪だ！！"},
		{"type": "dialogue", "speaker": pk, "text": "ほほう、ついに 出たな『罪刑法定主義』の 抜け穴戦術！ さあ 同志 %s、革命法学は 条文に 書いていない 抜け穴行為を どの 法理で 断罪する！？" % Game.hero_name},
	])
	while true:
		var c2: int = await dlg.ask_choice("【第2論証】ブルジョワ『罪刑法定主義』を論破せよ！", "『条文に明文がないから無罪だ、合意の自由契約だ』という抗弁を革命法学で砕け！", [
			"『たしかに条文に書いてないなら罰せない。明日、議会で新法を作ってからやり直そう』と引き下がる",
			"『合意さえあれば商品交換は神聖なので、取引税だけ徴収して許す』と提案する",
			"『人民班の生活総和録』と【実質的・社会的危険性および類推適用】を突きつけ、明文のすき間を突いて制度を害する行為は類似条項の類推適用で断罪できると論破する！",
		])
		if c2 == 2:
			AudioManager.play_se("se_hit")
			var l2: Array = [
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（くらえ！！ 条文の すき間を すり抜けて みんなを 飢えさせておいて『書いてないから無罪』なんて 通らない！ 社会を 壊す 危険そのものが 罪なんだ！）"},
				{"type": "dialogue", "speaker": pk, "text": "完璧だ！！ 革命法学に おける 犯罪の 本質は 条文の 字面ではなく『社会主義制度に 対する 実質的・社会的危険性』だ！"},
				{"type": "dialogue", "speaker": pk, "text": "旧ソ連刑法16条・革命期朝鮮刑法10条の『類推適用の原則』――直接の 明文が なくとも、大衆の 生活総和が 証明した 社会的危険性に 照らし、最も 類似した 条項を 類推適用して 断罪する！！"},
			]
			if Game.has_party_member("koorogi"):
				l2.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり……『法律に 書いてなくても、危険なら 類似条文で 裁ける』か。法典の 外側まで ぜんぶ 網で 覆っちまう 理論だな。かつて 石鹸を 売った 少年も、似た 抑揚で 裁かれたっけ。"})
			l2.append({"type": "dialogue", "speaker": sus, "text": "ぎゃっ……！ 類推適用だと！？ ブルジョワ法の 抜け穴が まったく 通用せん……！ だ、だが まだ 最後の 切り札が あるぞ！"})
			await dlg.play_lines(l2)
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c2 == 0:
			await dlg.show_message(pk, "それでは 罪刑法定主義（事後法禁止）の 術中に どっぷり ハマっておるぞ同志！ 革命法学が 形式的な 明文主義を 乗り越えた 法理『社会的危険性と類推適用』を 使え！")
		else:
			await dlg.show_message(pk, "パシュカーニスが 批判した『商品交換＝ブルジョワ法形式』を そのまま 認めて どうする！ 人民班の 生活総和録と『類推適用』で 撃ち抜け！")

	# --- 第3論証：『一般経済犯・自白減刑（33条）＆社会的教養（2条）』vs『反革命の敵対的目的・革命的法意識（最高規範）』 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【最終論証：一般犯罪の教養処分 vs 反革命の敵対的目的と最高規範】"},
		{"type": "dialogue", "speaker": sus, "text": "わ、わかった！ 認める、自白するぞ！ だが 刑法第33条を 見たまえ！『自白又は告白したとき』は 刑を 軽くする 条件だ！"},
		{"type": "dialogue", "speaker": sus, "text": "それに 刑法第2条にも『社会的教養を 第一とし、法的制裁を これに 配合する』と 書いてある！ わたくしは ただ 欲に 駆られた『一般経済犯』に すぎん！ 自己批判書を 書いて 軽い 教養処分だけで 釈放したまえ！"},
		{"type": "dialogue", "speaker": pk, "text": "小賢しい！ こちらの 刑法条文（第2条・第33条）まで 逆手に 取って『一般犯罪』へ 逃げ込む気か！ さあ 同志 %s、一般犯罪と『ブルジョワ的反革命分子』を 分かつ 決定打を 叩き込め！！" % Game.hero_name},
	])
	while true:
		var c3: int = await dlg.ask_choice("【最終論証】反革命の敵対的目的を断罪せよ！", "『自白した一般経済犯だから社会的教養だけで許せ』という最後の逃げ口上を砕け！", [
			"『予審員の傍受暗号書簡』と【反国家・反革命の敵対的目的および最高規範（革命的法意識）】を突きつけ、体制転覆を企図する敵対分子には社会的教養ではなくプロレタリア独裁の断固たる法的制裁（時効なき反国家犯罪）が適用されると論破する！",
			"『自白は証拠の女王だから、とりあえず反省文を3枚書かせて許してやろう』と温情をかける",
			"『刑法第2条の社会的教養を優先し、配給倉庫の係に復帰させる』と判決する",
		])
		if c3 == 0:
			AudioManager.play_se("se_levelup")
			var l3: Array = [
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（うわべの 自白で ごまかせない！ この 暗号書簡には、最初から みんなの 暮らしと 仕組みを 壊して 売り渡す『敵対的な 目的』が 書いてある！）"},
				{"type": "dialogue", "speaker": pk, "text": "それこそが 決定的な 峻別だ！！ 革命法学において『社会的教養』が 適用されるのは 誤りを 犯した 人民大衆に 対してのみ！"},
				{"type": "dialogue", "speaker": pk, "text": "制度転覆の『敵対的目的』を 抱く 反国家・反革命分子には、成文法を 越える 最高規範たる 革命的法意識と 党の路線に 則り、プロレタリア独裁の 鉄槌――時効なき 反国家犯罪としての 断固たる 法的制裁が 下されるのだ！！"},
			]
			if Game.has_party_member("rou"):
				l3.append({"type": "dialogue", "speaker": "プロレ", "text": "すげえな……ヤツの 持ち出した『平等』も『条文の抜け穴』も『自白減刑』も、理屈で 根こそぎ ひっくり返しちまったぜ！"})
			if Game.has_party_member("kami"):
				l3.append({"type": "dialogue", "speaker": "神", "text": "……法とは、誰かの『正義』を 支えるために 編まれた 言葉の 檻なのですね。どんなに 鋭い 論理でも、その 先にある 人の 顔を 忘れては なりませんよ。"})
			l3.append_array([
				{"type": "dialogue", "speaker": sus, "text": "ば、ばかな……！ 形式平等も、罪刑法定主義も、条文を 逆手に 取った 自白減刑さえも、革命法学の 体系の 前に すべて 瓦解するとは……！"},
				{"type": "dialogue", "speaker": sus, "text": "うわあああぁぁっ！ わたくしの ブルジョワ法学が……完全に 論破されたぁぁ！！"},
				{"type": "narration", "text": "――ブルジョワ的反革命分子は 革命法学の 厳格な 論証の 前に 完全に 沈黙し、人民保安の 予審員たちに 連行されていった。"},
			])
			await dlg.play_lines(l3)
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c3 == 1:
			await dlg.show_message(pk, "甘いぞ 同志！ ヴィシンスキーの『自白は証拠の女王』とは 有罪立証の 武器であって、反革命分子を 逃がす 免罪符ではない！ 暗号書簡の『敵対的目的』を 突きつけろ！")
		else:
			await dlg.show_message(pk, "それは 敵対分子に 倉庫の 鍵を 返すような ものだ！ 革命法学は『人民内部の過失（教養）』と『敵対的反革命分子（独裁制裁）』を 厳格に 峻別するのだ！")

	var perfect: bool = (mistakes == 0)
	if perfect:
		Game.set_flag("nk_ch1_perfect", true)

	if is_replay:
		var perf_s: String = " ★完全論破！" if perfect else "（ミス回数：%d回）" % mistakes
		await dlg.show_message("✦ 回想編 完了 ✦", "%s を 再現完了した！%s" % [str(Cases.CHAPTER_TITLES[0]), perf_s])
		return

	Game.set_flag("kitachousen_trial_done", true)
	Game.set_flag("nk_ch1_done", true)
	Game.grant_equip("eq_seigi")
	GachaSystem.add_orbs(3)
	if perfect:
		GachaSystem.add_orbs(2)
		Game.birobiro += 400
	field.refresh_object_visibility()
	if field.has_method("_update_hud"):
		field._update_hud()
	Game.state_changed.emit()

	AudioManager.play_se("se_levelup")
	var epilogue: Array = [
		{"type": "dialogue", "speaker": pk, "text": "見事だったぞ、同志 %s！ 労働階級的原則・社会的危険性と類推適用・反革命の敵対的目的の峻別――現実の 革命法学の すべてを 使いこなして ヤツを 裁ききったな。" % Game.hero_name},
		{"type": "dialogue", "speaker": pk, "text": "その 証として、わが 法廷に 伝わる 概念――『正義』を 君に 授けよう！ さらに まだ 7つの 大事件（全8章）が 控えているぞ。もう一度 話しかければ 第2章へ 進める！"},
	]
	if Game.has_party_member("koorogi"):
		epilogue.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。……誰が 裁き、誰が 裁かれるかで『正義』の かたちは まるで 変わる。……だからこそ、重い 概念だな。"})
	await dlg.play_lines(epilogue)

	var reward_msg: String = "第1章クリア！ 革命法学の 論証で ブルジョワ的反革命分子を 裁ききった！\n概念「正義」を てにいれた！\n（くちばし+14%・はね+12%・こころ+14%・会心+12%・必中・戦闘開始時よろこびの糸+1）\nさらに かのうせい ×3 を てにいれた！\n（※パクチュソンに 話しかけると 第2章〜第8章へ 挑戦できます！）"
	if perfect:
		reward_msg += "\n\n★ 完全論破ボーナス（ノーミス裁定）！\n追加で かのうせい ×2 ＋ びろびろ 400まい を 授与された！"
	await dlg.show_message("✦ 第1章・裁定完了（1／8） ✦", reward_msg)
	if SaveManager != null:
		SaveManager.save_autosave()
