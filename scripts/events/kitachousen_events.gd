extends RefCounted

## 北朝鮮（革命法学広場：m26_kitachousen）
## テムズ川（m23_thames）南岸の「北行きの赤い気球艇」から渡航。
## 北の名探偵・パクチュソンと共に、革命法学に則って証拠を集め、
## 公開論証裁判でブルジョワ的反革命分子を裁くと概念「正義」（eq_seigi）を獲得！

const MAP_ID: String = "m26_kitachousen"
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")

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


static func is_cleared() -> bool:
	return bool(Game.get_flag("kitachousen_trial_done"))


static func texture_for(ch: String, nm: String) -> String:
	if ch == "@":
		if nm.contains("パクチュソン"):
			return "res://art/npcs/npc_park_jusong.png"
		if nm.contains("ブルジョワ的反革命分子"):
			return "res://art/npcs/npc_bourgeois_suspect.png"
		if nm.contains("気球艇"):
			return "res://art/npcs/obj_north_airship.png"
		if nm.contains("革命法学の記念塔"):
			return "res://art/npcs/obj_juche_monument.png"
		if nm.contains("二重帳簿"):
			return "res://art/npcs/obj_book.png"
		if nm.contains("押収された木箱"):
			return "res://art/npcs/obj_box.png"
		if nm.contains("暗号無線機"):
			return "res://art/npcs/obj_letter.png"
		if nm.contains("配給係"):
			return "res://art/npcs/npc_spinner_a.png"
		if nm.contains("清掃員"):
			return "res://art/npcs/npc_sound_granny.png"
		if nm.contains("書記官"):
			return "res://art/npcs/npc_archivist.png"
	if ch == "k" and nm.contains("革命法学の石碑"):
		return "res://art/npcs/obj_babel_tablet.png"
	return ""


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "@" and nm.contains("ブルジョワ的反革命分子"):
		if is_cleared():
			return [false, false]
		return [true, true]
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

	# 1. 中央法廷壇・記念塔の荘厳な紅金スポットライト
	var mon_p: Vector2 = Vector2(15 * 16 + 8, 6 * 16 + 8)
	_deco.draw_circle(mon_p, 38.0 + pulse * 4.0, Color(0.95, 0.22, 0.28, 0.11))
	_deco.draw_circle(mon_p, 20.0, Color(1.0, 0.84, 0.42, 0.13))

	# 2. パクチュソン＆被告席のスポットライト
	var park_p: Vector2 = Vector2(12 * 16 + 8, 9 * 16 + 8)
	_deco.draw_circle(park_p, 18.0 + pulse * 2.0, Color(1.0, 0.86, 0.48, 0.12))
	if not is_cleared():
		var sus_p: Vector2 = Vector2(18 * 16 + 8, 9 * 16 + 8)
		_deco.draw_circle(sus_p, 18.0 + pulse * 2.0, Color(0.82, 0.34, 0.92, 0.12))

	# 3. 未収集の証拠スポットに黄金の虫眼鏡ビーコンを表示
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
		{"type": "dialogue", "speaker": Game.hero_name, "text": "（……霧の ロンドンの すぐ 隣が、こんなに まっすぐな 石畳の 広場だなんて。中央の 壇上に、鋭い 目をした 探偵さんが 立っている。）"},
	]
	if Game.has_party_member("rou"):
		lines.append({"type": "dialogue", "speaker": "プロレ", "text": "おいおい、すげえ 気合いの 入った 広場じゃねえか！ あの 赤い 星の コートを 着た 男が、噂の『北の名探偵』か？"})
	if Game.has_party_member("koorogi"):
		lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。英国の 契約結婚の 次は、北の 革命法廷か。この 世界の 地図は、距離じゃなく 思想で つながっているらしいな。"})
	if Game.has_party_member("kami"):
		lines.append({"type": "dialogue", "speaker": "神", "text": "厳かな 緊張が 満ちていますね。……まずは 中央の 壇上に いる 探偵さんに 話を 聞いてみましょう。"})
	lines.append({"type": "narration", "text": "【北朝鮮・革命法学広場】中央壇上の『北の名探偵・パクチュソン』に 話しかけよう。"})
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
		await dlg.show_message("革命法学の石碑", "『革命法学・論証の三原則』\n一、物質的根拠の原則：感情でなく、帳簿と物証をもって偽りを暴け。\n二、階級的利害の照合：誰が飢え、誰が贅沢を貪ったかを照らし出せ。\n三、歴史的必然性の論証：私的搾取の背後にある反革命の企図を断罪せよ。")
		return true

	if ch == "@" and nm.contains("革命法学の記念塔"):
		await dlg.show_message("革命法学の記念塔", "紅星と 黄金の 天秤が 刻まれた 記念塔。\n台座には『揺るぎなき 論証こそ、人民の 正義を 打ち立てる』と 彫られている。")
		return true

	if ch == "@" and nm.contains("パクチュソン"):
		await _talk_park_jusong()
		return true

	if ch == "@" and nm.contains("ブルジョワ的反革命分子"):
		await _talk_bourgeois_suspect()
		return true

	if ch == "@" and nm.contains("二重帳簿"):
		await _inspect_evidence_1()
		return true

	if ch == "@" and nm.contains("押収された木箱"):
		await _inspect_evidence_2()
		return true

	if ch == "@" and nm.contains("暗号無線機"):
		await _inspect_evidence_3()
		return true

	if ch == "@" and nm.contains("配給係"):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "配給係の労働者", "text": "まったく 腹が 立つよ！ 毎月 ちゃんと 焼いた 人民の 黒パンが、帳簿の上では いつも 三割も 消えてやがるんだ。"},
			{"type": "dialogue", "speaker": "配給係の労働者", "text": "あの シルクハットの 旦那が 倉庫の裏を うろついた 翌日に限って、帳簿が 書き換わってる。すぐ そこの 棚を 調べてみてくれ！"},
		])
		return true

	if ch == "@" and nm.contains("清掃員"):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "広場の清掃員", "text": "あら 探偵さんの お連れかい？ あの 高慢な 旦那、いつも『わしは 清貧だ』なんて 宣うくせに、すれ違うと 甘ったるい ラヴェンダーの 匂いが するんだよ。"},
			{"type": "dialogue", "speaker": "広場の清掃員", "text": "ほら、東の 押収木箱を 見てごらん。闇市から 流れてきた 舶来石鹸の 領収書が 挟まってるはずさ。"},
		])
		return true

	if ch == "@" and nm.contains("書記官"):
		await dlg.play_lines([
			{"type": "dialogue", "speaker": "人民保安の書記官", "text": "北の 無線塔で 深夜に 不審な 暗号通信を 傍受しました。相手先は 西側の 投機市場です。"},
			{"type": "dialogue", "speaker": "人民保安の書記官", "text": "パクチュソン探偵の 指示で 記録紙を そのまま 机に 残してあります。奥の 暗号無線機を ご確認ください！"},
		])
		return true

	return false


func _talk_park_jusong() -> void:
	var sp := "北の名探偵・パクチュソン"
	if is_cleared():
		var pick: int = await dlg.ask_choice(sp, "よく 来てくれた、同志 %s！ 我々の 論証は 革命法学の 歴史に 刻まれたぞ。今日は どうした？" % Game.hero_name, [
			"革命法学の 講義を 聞く",
			"公開論証裁判を もう一度 再現する",
			"また 来る",
		])
		if pick == 0:
			await dlg.play_lines([
				{"type": "dialogue", "speaker": sp, "text": "よいか、同志。ただ 声高に 罵るだけでは、それは 独断であり 革命法学ではない。"},
				{"type": "dialogue", "speaker": sp, "text": "第一に 物質的根拠。第二に 階級的利害の照合。第三に 歴史的必然性の論証――この 三つが 噛み合ったとき、いかなる 詭弁の 檻も 砕け散るのだ！"},
				{"type": "dialogue", "speaker": sp, "text": "君に 託した 概念『正義』は、その 刃だ。……もっとも、その 刃が 誰を 向くかだけは、君自身の 眼で 見極め続けたまえ。"},
			])
		elif pick == 1:
			await _run_tribunal(true)
		return

	var ev_n: int = evidence_count()
	if not bool(Game.get_flag("nk_case_started")):
		Game.set_flag("nk_case_started", true)
		var lines: Array = [
			{"type": "dialogue", "speaker": sp, "text": "ほう、霧の テムズ川から 飛んできた 勇敢な コマドリと 仲間たちだな。"},
			{"type": "dialogue", "speaker": sp, "text": "私が 北の名探偵、パクチュソンだ。……ちょうど よいところに 来てくれた。"},
			{"type": "dialogue", "speaker": sp, "text": "右の 被告席で すました 顔を している 男を 見たまえ。あれこそ 人民の 配給を 掠め取り、裏で 資本を 肥やす『ブルジョワ的反革命分子』だ！"},
			{"type": "dialogue", "speaker": sp, "text": "だが 我々は 暴力や 決めつけでは 裁かぬ。――『革命法学』に 則り、揺るぎない 証拠と 論証をもって ヤツの 詭弁を 完膚なきまでに 粉砕するのだ！"},
		]
		if Game.has_party_member("rou"):
			lines.append({"type": "dialogue", "speaker": "プロレ", "text": "おおっ、話が わかるじゃねえか！ 労働者の パンを 横取りする ブルジョワ野郎を 論破するなら、俺も 全力で 乗ったぜ！"})
		if Game.has_party_member("koorogi"):
			lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。名探偵に 革命法学か……なかなか 劇的な 取り合わせだ。まずは 広場の 証拠を 洗ってやろうじゃないか。"})
		lines.append({"type": "dialogue", "speaker": sp, "text": "広場の 西の 配給倉庫・東の 押収木箱・北の 無線塔に、決定的な 証拠が 3つ 隠されている。すべて 集めたら 私のところへ 戻ってくれ！"})
		await dlg.play_lines(lines)
		if field.has_method("_update_hud"):
			field._update_hud()
		return

	if ev_n < 3:
		var missing: Array = []
		if not bool(Game.get_flag("nk_ev_1")):
			missing.append("西の配給倉庫（二重帳簿）")
		if not bool(Game.get_flag("nk_ev_2")):
			missing.append("東の押収木箱（石鹸の香り）")
		if not bool(Game.get_flag("nk_ev_3")):
			missing.append("北の無線塔（暗号無線機）")
		await dlg.play_lines([
			{"type": "dialogue", "speaker": sp, "text": "現在 集まった 証拠は %d／3 つだ。革命法学に 抜かりは 許されぬ。" % ev_n},
			{"type": "dialogue", "speaker": sp, "text": "残りの 現場――%s を 検証してきてくれ！ 光の 輪が 目印だ。" % "・".join(missing)},
		])
		return

	# 証拠3つ揃った！公開論証裁判へ！
	var go: int = await dlg.ask_choice(sp, "見事だ！ 3つの 決定的証拠が すべて 揃ったぞ。\nいよいよ 革命法学に 則り、ブルジョワ的反革命分子を 公開論証で 裁くときだ！ 準備は よいか？", [
		"開廷する！（論証で裁く）",
		"もう少し 準備する",
	])
	if go == 0:
		await _run_tribunal(false)


func _talk_bourgeois_suspect() -> void:
	var sp := "ブルジョワ的反革命分子"
	var ev_n: int = evidence_count()
	if ev_n < 3:
		await dlg.play_lines([
			{"type": "dialogue", "speaker": sp, "text": "ふん、田舎の 鳥と 探偵ごっこかね？ わたくしは 清廉潔白な 一市民ですぞ！"},
			{"type": "dialogue", "speaker": sp, "text": "証拠も なしに わたくしを 裁けるものなら やってみたまえ！（※広場の 3つの 証拠を 集めて パクチュソンと 話そう）"},
		])
		return
	var go: int = await dlg.ask_choice(sp, "な、なんだ その 書類の 束は！？ まさか わたくしを 公開裁判に かけるつもりか……！？", [
		"パクチュソンと共に 論証裁判を始める！",
		"まだ 待つ",
	])
	if go == 0:
		await _run_tribunal(false)


func _inspect_evidence_1() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_1")):
		await dlg.show_message("証拠①『二重帳簿と金の懐中時計』", "配給倉庫の裏から 押収した 二重帳簿と 刻印入りの 金時計。\n公式台帳では『ネズミ害』と 記された パンの 代金が、そのまま 被告の 私的口座へ 流れていた。")
		return
	Game.set_flag("nk_ev_1", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "配給倉庫の 棚の 裏から、革張りの『二重帳簿』と ずっしり 重い『金の懐中時計』を 発見した！"},
		{"type": "dialogue", "speaker": sp, "text": "（虫眼鏡を かざす）……ふむ！ 公式帳簿には『ネズミ害により パン三割 損耗』と あるが、裏帳簿には 同じ 量の 売り上げが きっちり 記帳されている！"},
		{"type": "dialogue", "speaker": sp, "text": "これぞ 革命法学・第一原則『物質的根拠』の 決定打だ！ 証拠①『二重帳簿と金の懐中時計』を 確保したぞ！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message("北の名探偵・パクチュソン", "これで 3つの 証拠が すべて 揃った！ 中央壇上へ 戻り、ブルジョワ的反革命分子を 裁こう！")


func _inspect_evidence_2() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_2")):
		await dlg.show_message("証拠②『闇市のフランス石鹸領収書』", "ラヴェンダー香る 最高級フランス石鹸を 闇市で 大量購入した 領収書。\n人民の 配給パンを 横流しした 資金で 贅沢品を 独占していた 動かぬ 証拠。")
		return
	Game.set_flag("nk_ev_2", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "木箱の 蓋を こじ開けると、濃厚な ラヴェンダーの 香りと ともに『闇市のフランス石鹸領収書』が 現れた！"},
		{"type": "dialogue", "speaker": sp, "text": "ほほう……！ かつて モスクワの 市場でも パンと 引き換えに 切られたという、あの フランス製の上物石鹸を 闇市で 箱買いしておるではないか！"},
		{"type": "dialogue", "speaker": sp, "text": "表では 清貧を 装いながら、裏では 搾取した 資金で 贅沢三昧――革命法学・第二原則『階級的利害の照合』が 完了したぞ！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message("北の名探偵・パクチュソン", "これで 3つの 証拠が すべて 揃った！ 中央壇上へ 戻り、ブルジョワ的反革命分子を 裁こう！")


func _inspect_evidence_3() -> void:
	var sp := "北の名探偵・パクチュソン"
	if bool(Game.get_flag("nk_ev_3")):
		await dlg.show_message("証拠③『西側投機筋への越境電文』", "工場の 生産計画と 備蓄量を 西側投機筋へ 秘密裏に 送信していた 暗号電文の 記録紙。\n単なる 個人の 欲を超えた、組織的な 反革命経済工作の 決定的証拠。")
		return
	Game.set_flag("nk_ev_3", true)
	AudioManager.play_se("se_ok")
	await dlg.play_lines([
		{"type": "narration", "text": "無線機の 受信紙から、被告の 署名暗号入りの『西側投機筋への越境電文』を 解読した！"},
		{"type": "dialogue", "speaker": sp, "text": "なんと……！ 工場の 備蓄情報を 西側の 投機市場へ 売り渡し、人民の 暮らしを 外側から 切り崩そうとしていたのか！"},
		{"type": "dialogue", "speaker": sp, "text": "もはや 個人の 貪欲に 留まらぬ！ 革命法学・第三原則『歴史的必然性の論証』の 切り札が 手に入ったぞ！（%d／3）" % evidence_count()},
	])
	if field.has_method("_update_hud"):
		field._update_hud()
	if evidence_count() >= 3:
		await dlg.show_message("北の名探偵・パクチュソン", "これで 3つの 証拠が すべて 揃った！ 中央壇上へ 戻り、ブルジョワ的反革命分子を 裁こう！")


# =========================================================
# 革命法学・公開論証裁判（3段階の論理尋問＆反証）
# =========================================================
func _run_tribunal(is_replay: bool) -> void:
	var pk := "北の名探偵・パクチュソン"
	var sus := "ブルジョワ的反革命分子"
	var mistakes: int = 0

	AudioManager.play_se("se_oddity")
	await dlg.play_lines([
		{"type": "narration", "text": "――紅星の 記念塔の もと、革命法学・公開論証法廷が 開廷した！"},
		{"type": "dialogue", "speaker": pk, "text": "静粛に！ これより 革命法学の 三原則に 則り、ブルジョワ的反革命分子に 対する 公開論証を 開始する！"},
		{"type": "dialogue", "speaker": pk, "text": "同志 %s、ヤツの 詭弁を 聞き逃すな。もっとも 的確な 証拠と 論法で 突き崩すのだ！" % Game.hero_name},
		{"type": "dialogue", "speaker": sus, "text": "けっ、くだらん 茶番だ！ どんな 難癖も わたくしの 弁舌で はね返してやろう！"},
	])

	# --- 第1論証：物質的根拠の原則 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【第1論証：物質的根拠の原則】"},
		{"type": "dialogue", "speaker": sus, "text": "まず 申しておくが、わたくしは 一切 パンを 横領など しておらん！ 倉庫の パンが 三割 減ったのは、ネズミ害と 悪天候の せいでしょうな！"},
		{"type": "dialogue", "speaker": pk, "text": "出たな、自然現象への 責任転嫁！ さあ 同志 %s、どの 証拠と 論証で ヤツの 嘘を 打ち砕く！？" % Game.hero_name},
	])
	while true:
		var c1: int = await dlg.ask_choice("【第1論証】物質的根拠を示せ！", "被告の『ネズミ害でパンが減った』という詭弁を、革命法学で論破しよう！", [
			"『二重帳簿と金の懐中時計』を突きつけ、公式台帳との差額と私的蓄積を暴く！",
			"『お前の顔がブルジョワっぽいから有罪だ！』と直感で叫ぶ",
			"『闇市のフランス石鹸領収書』を見せ、ネズミは石鹸を食べないと主張する",
		])
		if c1 == 0:
			AudioManager.play_se("se_hit")
			await dlg.play_lines([
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（異議あり！ ネズミは 帳簿を 二冊も つけないし、金の 懐中時計も 買わない！）"},
				{"type": "dialogue", "speaker": pk, "text": "その通りだ！！ 革命法学・第一原則『物質的根拠』により、消えた 三割の パンの 代金が 貴様の 私的口座へ 流れた 事実が 確定した！"},
				{"type": "dialogue", "speaker": sus, "text": "ぐぬっ……！ そ、それは ただの 記帳ミスだ！ 事務の 手違いに すぎん！"},
			])
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c1 == 1:
			await dlg.show_message(pk, "待て 同志！ 直感や 印象論で 裁くのは 反動法廷の やり口だ！ 革命法学は まず『物質的根拠（帳簿と物証）』を 突きつけるのだ。もう一度！")
		else:
			await dlg.show_message(pk, "惜しいが 論点が ずれている！ ネズミ害の 嘘を 直接 覆すのは『パンの数量と資金の流れ』を 記した 物質的証拠だ。もう一度！")

	# --- 第2論証：階級的利害の照合 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【第2論証：階級的利害の照合】"},
		{"type": "dialogue", "speaker": sus, "text": "ひぃ……い、いや、仮に 帳簿に 誤りが あったとしても、わたくしは 私腹など 肥やしておらん！ 人民と 同じ 粗末な 暮らしを 送る 質素な 男なのですぞ！"},
		{"type": "dialogue", "speaker": pk, "text": "ほう、清貧の 仮面を かぶってきたか！ だが 労働者が 飢える 陰で、誰が 贅沢を 貪っていたか――同志 %s、階級的利害を 暴け！" % Game.hero_name},
	])
	while true:
		var c2: int = await dlg.ask_choice("【第2論証】階級的利害を照合せよ！", "被告の『人民と同じ質素な暮らしだ』という詭弁を論破しよう！", [
			"『西側投機筋への越境電文』を振りかざし、電波代が高いと責める",
			"『闇市のフランス石鹸領収書』を突きつけ、搾取資金による贅沢消費の階級性を暴く！",
			"『配給の黒パンを今すぐ10個食べてみろ』と無茶を言う",
		])
		if c2 == 1:
			AudioManager.play_se("se_hit")
			var l2: Array = [
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（清貧な 暮らしを する 人が、闇市で 高級フランス石鹸を 箱買いする わけがない！）"},
				{"type": "dialogue", "speaker": pk, "text": "見事な 追及だ！！ 人民が ひと切れの 黒パンに 苦労する 陰で、横流しした 資金を 舶来贅沢品へ 換えていた――これぞ 典型的な ブルジョワ的搾取の 構造だ！"},
			]
			if Game.has_party_member("koorogi"):
				l2.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり。かつて 母の 遺品の 石鹸を パンに 換えた 少年とは、まるで 逆向きの 悪党だな。"})
			l2.append({"type": "dialogue", "speaker": sus, "text": "ぎゃっ……！ わ、わかった、石鹸くらい 認める！ だが それは 個人の 趣味だ！ 反革命などと 大げさな 罪を 着せるな！"})
			await dlg.play_lines(l2)
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c2 == 0:
			await dlg.show_message(pk, "まだ 早い！ いま 崩すべきは『質素な暮らし』という 階級的偽装だ。ヤツの 身から 漂う 贅沢品の 証拠を 突きつけろ！")
		else:
			await dlg.show_message(pk, "それは 論証ではなく 大食い大会だ、同志！ 革命法学・第二原則『階級的利害の照合』に 沿う 物証を 選ぶのだ！")

	# --- 第3論証：歴史的必然性の論証 ---
	await dlg.play_lines([
		{"type": "narration", "text": "【最終論証：歴史的必然性の論証】"},
		{"type": "dialogue", "speaker": sus, "text": "くそっ……！ わたくしは ただ『自由な 市場』と『個人の 利益』を 愛しただけの 善良な 商人だ！ 体制を 転覆させる 反革命分子などでは 断じて ない！"},
		{"type": "dialogue", "speaker": pk, "text": "ついに 本性を 現したな！ さあ 同志 %s、ヤツの 行動が 単なる 個人の 欲を超えた『組織的反革命行為』である 決定的な 論証で、とどめを 刺せ！！" % Game.hero_name},
	])
	while true:
		var c3: int = await dlg.ask_choice("【最終論証】反革命の本質を断罪せよ！", "被告の『ただの善良な商人だ』という最後の詭弁を打ち砕け！", [
			"『二重帳簿』をもう一回 朗読して 相手を 眠らせる",
			"『自由な市場も たまには いいかも』と 急に 妥協する",
			"『西側投機筋への越境電文』を突きつけ、労働者の生産を外部資本へ売り渡す組織的反革命行為と断罪する！",
		])
		if c3 == 2:
			AudioManager.play_se("se_levelup")
			var l3: Array = [
				{"type": "dialogue", "speaker": Game.hero_name, "text": "（みんなの 働いた 成果を 秘密の 電文で 外の 投機屋に 売り渡しておいて、善良な 商人だなんて 言わせない！）"},
				{"type": "dialogue", "speaker": pk, "text": "チェックメイトだ！！ 物質的根拠・階級的利害・歴史的必然性――革命法学の 三原則 すべてが、貴様を『ブルジョワ的反革命分子』と 完全に 論証した！！"},
			]
			if Game.has_party_member("rou"):
				l3.append({"type": "dialogue", "speaker": "プロレ", "text": "ざまあみやがれ！ 俺たちの 汗と パンを 投機の ネタにする 連中は、こうやって 論理で ぶっ潰すに 限るぜ！"})
			if Game.has_party_member("kami"):
				l3.append({"type": "dialogue", "speaker": "神", "text": "嘘の 檻が ひとつずつ 剥がれ落ちていきますね……。真実の 前では、どんな 飾りも 残らないのです。"})
			l3.append_array([
				{"type": "dialogue", "speaker": sus, "text": "ば、ばかな……！ わたくしの 完璧な 資産運用と 弁舌が、こんな 小鳥と 北の 探偵の 論証に 敗れるとは……！"},
				{"type": "dialogue", "speaker": sus, "text": "うわあああぁぁっ！ ま、参りました！ 隠していた パンも 資金も すべて 人民へ 返還しますぅぅ！！"},
				{"type": "narration", "text": "――ブルジョワ的反革命分子は 革命法学の 完璧な 論証の 前に 崩れ落ち、書記官たちに 連行されていった！"},
			])
			await dlg.play_lines(l3)
			break
		mistakes += 1
		AudioManager.play_se("se_cancel")
		if c3 == 0:
			await dlg.show_message(pk, "それだけでは『ただの横領』で 逃げられるぞ！ 外部資本と 結託した 反革命工作の 動かぬ 証拠を 突きつけるのだ！")
		else:
			await dlg.show_message(pk, "こらっ、法廷の 真ん中で 寝返るな同志！！ 人民の 生産を 売り渡す 証拠は もう 手の中に あるはずだ！")

	# --- 決着＆報酬授与 ---
	if is_replay:
		await dlg.show_message(pk, "何度 再現しても 見事な 論証だ！（ミス回数：%d回）\n革命法学の 精神を、これからも 旅の 糧と してくれたまえ。" % mistakes)
		return

	Game.set_flag("kitachousen_trial_done", true)
	Game.grant_equip("eq_seigi")
	GachaSystem.add_orbs(3)
	var perfect: bool = (mistakes == 0)
	if perfect:
		GachaSystem.add_orbs(2)
		Game.birobiro += 400
	field.refresh_object_visibility()
	if field.has_method("_update_hud"):
		field._update_hud()
	Game.state_changed.emit()

	AudioManager.play_se("se_levelup")
	await dlg.play_lines([
		{"type": "dialogue", "speaker": pk, "text": "実に見事な 論証だった、同志 %s！ 君の 鋭い 眼差しと 怒りは、まぎれもなく 革命法学の 理想そのものだ。" % Game.hero_name},
		{"type": "dialogue", "speaker": pk, "text": "その 証として、わが 革命法廷に 伝わる もっとも 重い 概念――『正義』を 君に 授けよう！"},
	])
	var reward_msg: String = "ブルジョワ的反革命分子を 論証で 裁ききった！\n概念「正義」を てにいれた！\n（くちばし+14%・はね+12%・こころ+14%・会心+12%・必中・戦闘開始時よろこびの糸+1）\nさらに かのうせい ×3 を てにいれた！"
	if perfect:
		reward_msg += "\n\n★ 完全論破ボーナス（ノーミス裁定）！\n追加で かのうせい ×2 ＋ びろびろ 400まい を 授与された！"
	await dlg.show_message("✦ 革命法学・裁定完了 ✦", reward_msg)
	if SaveManager != null:
		SaveManager.save_autosave()
