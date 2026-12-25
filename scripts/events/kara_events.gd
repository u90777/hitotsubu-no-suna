extends RefCounted

## 第3章のよりみち「ひびわれた殻の台所」（m35_kara）。まばたきの天文台の 西の はしから 入る。
## 西紅柿炒鶏蛋の 秘密：この世界に たまごが ない のは、世界 そのものが たったひとつの たまご だから。
## 空は 殻の 内がわ、星は ひび、中華鍋の 湖は 作り手が 先に 用意した トマト。
## 甘党（あたためて かえす）と 塩党（割って いためる）の あらそいは、世界の 終わりかたの あらそい。
## たのみごと：料理番 → のぞき穴の ひび 三つ → 任意ボス「天球をいためる鍋」→ 料理番が 秘密を 語る（概念「殻」）。

const MAP_ID := "m35_kara"
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const FLAG_BOSS := "sub_opt_kara_done"
const BOSS_NAME := "天球をいためる鍋"
const PEEPS := ["のぞき穴の ひび（北の原）", "のぞき穴の ひび（東の山）", "のぞき穴の ひび（塩の村の底）"]

# 名前 → [絵, せりふの 列（"＊"で はじまる 行は ト書き）]
const PEOPLE: Dictionary = {
	"甘党の長老": ["npc_sweet_elder", [
		"ようこそ、甘党の村へ。西紅柿炒鶏蛋は 砂糖で つくる。トマトの すっぱさを、砂糖が やさしく つつむ。それが 正しい。",
		"たまごは あたためる ものだ。あたためれば、なかから なにかが 生まれる。甘さとは、待つ ことだよ。",
		"塩党の 連中は 割る ことしか 考えておらん。割ったら、もう もとには もどらんのに。",
	]],
	"甘党の子ども": ["npc_sweet_child", [
		"ぼく、たまごって 見たこと ない。でも 甘いんだって。長老が そう 言ってた。",
		"空が あったかい 日は、だれかが 世界を あたためてる 日なんだって。きょうは ちょっと あったかい。",
	]],
	"塩党の長": ["npc_salt_chief", [
		"塩党の村だ。西紅柿炒鶏蛋は 塩だ。トマトの すっぱさを 立たせるのは 塩だけだ。",
		"たまごは 割る ものだ。割らなければ、中身は ずっと 閉じこめられた まま。それが あわれだと 思わんか。",
		"甘党は 待てと 言う。待って、待って、この 世界は いつまで 殻の なかに いる つもりだ。",
	]],
	"塩党の見張り": ["npc_salt_guard", [
		"菜箸の 橋は 一本きり。あれを 渡れば 甘党の 土地だ。……渡った ことは ない。おたがいにな。",
		"見張っているのは 甘党じゃない。ひびだ。空の ひびが ふえるのを、毎晩 数えている。きのうより 三つ ふえた。",
	]],
}

var field
var dlg
var em


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_kara(mid: String) -> bool:
	return mid == MAP_ID


static func peeps_done() -> int:
	var n: int = 0
	for i in 3:
		if Game.get_flag("kara_peep_%d" % (i + 1)):
			n += 1
	return n


static func visibility_for(ch: String, nm: String) -> Array:
	if ch == "B" and nm == BOSS_NAME:
		var v: bool = peeps_done() >= 3 and not bool(Game.get_flag(FLAG_BOSS))
		return [v, v]
	return []


static func texture_for(ch: String, nm: String) -> String:
	if ch == "B" and nm == BOSS_NAME:
		return "res://art/enemies/ene_b_tenkyu_nabe.png"
	if ch == "@":
		if PEOPLE.has(nm):
			return "res://art/npcs/%s.png" % str(PEOPLE[nm][0])
		if nm == "年老いた料理番":
			return "res://art/npcs/npc_old_cook.png"
		if nm == "かまどの火":
			return "res://art/npcs/obj_kamado.png"
		if nm.begins_with("のぞき穴の ひび"):
			return "res://art/npcs/obj_kara_peep.png"
		if nm == "鍋の底の 張り紙":
			return "res://art/npcs/obj_nabe_note.png"
	return ""


func _party_speaker(pref: Array) -> String:
	var names := {"rou": "プロレ", "koorogi": "なめくじ", "kami": "神"}
	for id in pref:
		if Game.has_party_member(id):
			return names[id]
	return ""


# --- しらべる ---------------------------------------------------------------
func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))
	if ch == "@":
		if PEOPLE.has(nm):
			await _talk(nm)
			return true
		if nm == "年老いた料理番":
			await _cook()
			return true
		if nm == "かまどの火":
			StatsCompat.heal_party_full(false)
			AudioManager.play_se("se_heal")
			await dlg.show_message("", "かまどの 火に あたった。トマトの 煮える においが する。\nむれの いのちが 全回復した。")
			return true
		if PEEPS.has(nm):
			await _peep(PEEPS.find(nm) + 1)
			return true
		if nm == "鍋の底の 張り紙":
			if Game.get_flag(FLAG_BOSS):
				await dlg.show_message("鍋の底の 張り紙", "『鍋は 冷えた。きょうの 火は おしまい』\n……あとから 書き足された 字だ。")
			elif peeps_done() >= 3:
				await dlg.show_message("鍋の底の 張り紙", "『この 鍋は あたたまっています。おたまに ご注意ください』")
			else:
				await dlg.show_message("鍋の底の 張り紙", "『この 鍋は 冷えています。\n三つの ひびを のぞいた かたが 来ると、あたたまります』")
			return true
	if ch == "k":
		if nm.contains("甘党の村"):
			await dlg.show_message("看板", "『ここより 甘党の村。塩の もちこみ 禁止。\nたまごは あたためて 待つ こと』")
			return true
		if nm.contains("塩党の村"):
			await dlg.show_message("看板", "『ここより 塩党の村。砂糖の もちこみ 禁止。\nたまごは 割る こと（たまごが あれば）』")
			return true
		if nm.contains("台所の 掲示"):
			await dlg.show_message("台所の 掲示", "『本日の 献立：西紅柿炒鶏蛋\n材料：トマト（湖に あり）\n　　　たまご（さがしています）\n味つけ：係争中』")
			return true
	if ch == "B" and nm == BOSS_NAME:
		await _boss()
		return true
	return false


func _talk(nm: String) -> void:
	var lines: Array = PEOPLE[nm][1]
	var key := "kara_talk_" + nm
	var i: int = int(Game.get_flag(key, 0))
	var t: String = str(lines[i % lines.size()])
	Game.set_flag(key, i + 1)
	if t.begins_with("＊"):
		await dlg.play_lines([{"type": "stage", "text": t.substr(1)}])
	else:
		await dlg.show_message(nm, t)


# --- 年老いた料理番 -----------------------------------------------------------
func _cook() -> void:
	var sp := "年老いた料理番"
	if Game.get_flag("kara_secret_told"):
		await dlg.show_message(sp, "たまごは まだ 一つも ない。……だから この 料理は、まだ だれも 食べていない。それで いいのかも しれん。")
		return
	if Game.get_flag(FLAG_BOSS):
		await _secret()
		return
	if not Game.get_flag("kara_start"):
		Game.set_flag("kara_start", true)
		Game.start_subevent(FLAG_BOSS)
		var lines: Array = [
			{"type": "dialogue", "speaker": sp, "text": "おや、赤い 胸の 鳥か。ここは 台所だ。この 世界で いちばん ふるい 台所。"},
			{"type": "dialogue", "speaker": sp, "text": "わしは 西紅柿炒鶏蛋を つくる ために いる。トマトは ある。湖 ひとつぶん ある。\n……だが、たまごが ない。"},
			{"type": "dialogue", "speaker": sp, "text": "この 世界には、たまごが 一つも ない。鳥は 紙と 記憶から つくられた。\nおまえも、たぶん そうだ。"},
			{"type": "dialogue", "speaker": sp, "text": "甘党と 塩党は、まだ つくっても いない 料理の 味つけで、村を 二つに 割った。\nたまごも ないのにな。"},
			{"type": "dialogue", "speaker": sp, "text": "天文台で 空を 見たか。あれは 星では ない。ひびだ。ひびの むこうから、光が もれている。"},
			{"type": "dialogue", "speaker": sp, "text": "この 台所にも、外が のぞける ひびが 三つ ある。北の 原、東の 山、塩の 村の 底。\nのぞいて きておくれ。わしは もう 目が わるい。"},
		]
		var ps := _party_speaker(["kami", "rou", "koorogi"])
		if ps == "神":
			lines.append({"type": "dialogue", "speaker": "神", "text": "空が 殻……？ わたしは 空の 上に いた はずなのだが。……上とは、どこだったか。"})
		elif ps == "プロレ":
			lines.append({"type": "dialogue", "speaker": "プロレ", "text": "材料が そろわない 料理の ために 働かされる。どこの 台所も 同じだな。"})
		await dlg.play_lines(lines)
		await dlg.show_message("", "（たのみごと「西紅柿炒鶏蛋の 秘密」を うけた。\n空の ひびを 三つ のぞこう）")
		return
	var n := peeps_done()
	if n >= 3:
		await dlg.show_message(sp, "見たのか、三つとも。……湖の ほうで 鍋が 鳴っている。\n鍋の 底へ 行け。あれが 冷めるまで、わしの 話は つづかん。")
	else:
		await dlg.show_message(sp, "ひびは 三つ。北の 原、東の 山、塩の 村の 底。\nのぞいたのは、まだ %d つ だな。" % n)


# --- のぞき穴の ひび --------------------------------------------------------
func _peep(i: int) -> void:
	var fl := "kara_peep_%d" % i
	if Game.get_flag(fl):
		var again := ["ひびの むこうは、まだ しろくて あたたかい。上下する 羽毛の ような ものが 見える。",
			"ひびの むこうで、油が 光っている。火の 音は、さっきより 近い。",
			"ひびの むこうの 文字は、まだ そこに ある。だれかの 字で、西紅柿炒鶏蛋。"]
		await dlg.show_message("のぞき穴の ひび", again[i - 1])
		return
	var lines: Array = []
	match i:
		1:
			lines = [
				{"type": "stage", "text": "地面の ひびに 目を あてた。ひびの ふちは、うすくて 白い。殻の 断面だ"},
				{"type": "stage", "text": "むこうは まっしろで、あたたかい。羽毛の ような ものが、ゆっくり 上下している"},
				{"type": "stage", "text": "……だれかが、この 世界の 上に すわっている。息を するたび、空が すこし あたたまる"},
			]
		2:
			lines = [
				{"type": "stage", "text": "殻の 山の ひびから、むこうを のぞいた"},
				{"type": "stage", "text": "黒い 鉄の まるい ふちが 見える。油が 光っている。ぱち、ぱち、と 火の 音が する"},
				{"type": "stage", "text": "……だれかが、なにかを 割る ために、鍋を あたためて 待っている"},
			]
		3:
			lines = [
				{"type": "stage", "text": "塩の 村の 底の ひびは、ほかより 大きい。からだごと のぞきこんだ"},
				{"type": "stage", "text": "見えたのは、まるく 大きく そりかえる、白い 壁の 外がわ。この 世界の 殻の、外がわだ"},
				{"type": "stage", "text": "殻の 外に、ふとい 筆の 字が 書いてあった。献立に しるしを つける ように"},
				{"type": "stage", "text": "「西紅柿炒鶏蛋」"},
			]
	await dlg.play_lines(lines)
	Game.set_flag(fl, true)
	AudioManager.play_se("se_oddity")
	var n := peeps_done()
	if n < 3:
		await dlg.show_message("", "（のぞいた ひび：%d／3）" % n)
		return
	var tail: Array = [
		{"type": "stage", "text": "遠くの 湖の ほうから、じゅう、と 鉄が 熱くなる 音が した"},
	]
	var ps := _party_speaker(["koorogi", "rou", "kami"])
	if ps == "なめくじ":
		tail.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり……ぼくたち、もしかして 献立の なかに いる？"})
	elif ps != "":
		tail.append({"type": "dialogue", "speaker": ps, "text": "外に 字が 書いてある 世界か。……読まれる がわ だったんだな、われわれは。"})
	await dlg.play_lines(tail)
	await dlg.show_message("", "（のぞいた ひび：3／3　中華鍋の 湖の まんなかが あたたまった）")
	field.refresh_object_visibility()


# --- 任意ボス「天球をいためる鍋」 ---------------------------------------------
func _boss() -> void:
	if Game.get_flag(FLAG_BOSS) or peeps_done() < 3:
		return
	var sp := BOSS_NAME
	await dlg.play_lines([
		{"type": "stage", "text": "湖の まんなかで、巨大な 中華鍋が 赤く 焼けている。鍋の 内がわには、天文台で 見た 星座が そっくり 描かれていた"},
		{"type": "dialogue", "speaker": sp, "text": "わたしは 鍋。この 世界の 底で あり、ふたでも ある。"},
		{"type": "dialogue", "speaker": sp, "text": "料理人は まだ 決めていない。あたためて かえすか、割って いためるか。\n甘いか、しょっぱいか。"},
		{"type": "dialogue", "speaker": sp, "text": "決まるまで、わたしは 熱く なりつづける。決まらない 熱で、空を いためつづける。"},
	])
	var a: int = await dlg.ask_choice(sp, "赤い 胸の 鳥。おまえが 決めるか。", ["▶ あたためる", "▶ 割る", "▶ 決めない"])
	Game.set_flag("kara_choice", a)
	var reply := ["あたためる、か。甘党の 答えだ。ならば その 羽で、わたしより 熱く なってみせよ。",
		"割る、か。塩党の 答えだ。ならば まず、わたしを 割ってみせよ。",
		"決めない、か。……それが いちばん 熱い。いちばん 長く 煮える 答えだ。"]
	await dlg.show_message(sp, reply[clampi(a, 0, 2)])
	var res: Dictionary = await field.start_battle(["b_tenkyu_nabe"], true, "")
	if res.get("result") == "victory":
		Game.set_flag(FLAG_BOSS, true)
		Game.birobiro += 500
		Game.unspent_sand_grains += 1
		Game.check_achievements()
		field.refresh_object_visibility()
		await dlg.play_lines([
			{"type": "stage", "text": "鍋は ゆっくり 冷えていった。鍋肌の 星座が 一つずつ はがれて、空へ のぼり、ひびに もどっていく"},
			{"type": "stage", "text": "トマトの 湖が しずまった。台所の ほうで、だれかが おたまを 置く 音が した"},
		])
		await dlg.show_message("", "（任意ボス「天球をいためる鍋」を たおした！\nびろびろ500まい・すなつぶ1粒を 手に入れた！\n年老いた料理番の ところへ もどろう）")
		if SaveManager:
			SaveManager.save_autosave()


# --- 秘密 ----------------------------------------------------------------------
func _secret() -> void:
	var sp := "年老いた料理番"
	var lines: Array = [
		{"type": "dialogue", "speaker": sp, "text": "鍋が 冷えたな。……では、話そう。西紅柿炒鶏蛋の 秘密だ。"},
		{"type": "dialogue", "speaker": sp, "text": "この 世界に たまごが ない わけ。\nそれは、この 世界 そのものが、たった 一つの たまご だからだ。"},
		{"type": "dialogue", "speaker": sp, "text": "空は 殻の 内がわ。星は ひび。中華鍋の 湖は、作り手が 先に 用意しておいた トマト。\n天文台の 連中が 数えていたのは、ひびの 数だったのさ。"},
		{"type": "dialogue", "speaker": sp, "text": "作り手の 料理帖には、こう 書いてあった。\n『西紅柿炒鶏蛋。たまごは、世界を 一つ つかう』"},
		{"type": "dialogue", "speaker": sp, "text": "甘党は あたためて かえそうと 言い、塩党は 割って いためようと 言った。\nどちらも、この 世界の 終わりかたの 話を していたんだ。料理の 話の ふりを してな。"},
	]
	var a: int = int(Game.get_flag("kara_choice", 2))
	match a:
		0:
			lines.append({"type": "dialogue", "speaker": sp, "text": "おまえは あたためると 言ったそうだな。だが、かえるのは だれだ。\n殻の なかの もの ぜんぶか。それとも、おまえ だけか。"})
		1:
			lines.append({"type": "dialogue", "speaker": sp, "text": "おまえは 割ると 言ったそうだな。割れば 外に 出られる。\nだが 外は、油の 音が する 場所だ。"})
		_:
			lines.append({"type": "dialogue", "speaker": sp, "text": "おまえは 決めないと 言ったそうだな。それが いちばん この 世界らしい。\n殻は 割れず、かえりもせず、ただ 閉じている。"})
	lines.append({"type": "dialogue", "speaker": sp, "text": "……どれでも 同じ かもしれん。なかから 見れば、殻も 籠も おなじ かたちだ。"})
	lines.append({"type": "dialogue", "speaker": sp, "text": "いつか、紙では なく ぬくもりから 生まれた 鳥が、さいしょの たまごを 産むだろう。\nそのとき はじめて、この 料理は つくれる。……つくらずに すむ かもしれん。"})
	if Game.has_party_member("koorogi"):
		lines.append({"type": "dialogue", "speaker": "なめくじ", "text": "ちり。ぼくは コオロギだから、たまごから 生まれた はずだ。……たぶん。"})
	if Game.has_party_member("rou"):
		lines.append({"type": "dialogue", "speaker": "プロレ", "text": "あたためるのも 割るのも、手を うごかすのは いつも 下の 者だ。"})
	if Game.has_party_member("kami"):
		lines.append({"type": "dialogue", "speaker": "神", "text": "殻の 外の ことは、わたしにも わからない。……神なのにな。"})
	lines.append({"type": "dialogue", "speaker": sp, "text": "これを 持っていけ。鍋の 底に はりついていた、世界の 殻の かけらだ。"})
	await dlg.play_lines(lines)
	Game.set_flag("kara_secret_told", true)
	Game.grant_equip("eq_kara")
	AudioManager.play_se("se_heal")
	await dlg.show_message("", "概念「殻」を てにいれた。\n（たのみごと「西紅柿炒鶏蛋の 秘密」クリア！）")
	if SaveManager:
		SaveManager.save_autosave()
