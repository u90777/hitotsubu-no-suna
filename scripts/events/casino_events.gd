extends RefCounted

## カジノ会場「ルーレッテンブルク」（m62_roulettenburg）
## ドストエフスキー『賭博者』パロディ。天の岸辺（m40_shore）の元々ヤルダバオトがいた格子 (44,1) から入場。
## 4種の遊技（スロット・ルーレット・ブラックジャック・ポーカー）＋両替・景品交換所＋登場人物パロディ。

const MAP_ID: String = "m62_roulettenburg"
const BRICKS = preload("res://scripts/systems/bricks.gd")

var field
var dlg
var em
var _deco: Node2D = null
var _t: float = 0.0


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_casino(mid: String) -> bool:
	return mid == MAP_ID


static func coins() -> int:
	return maxi(0, int(Game.get_flag("casino_coins", 0)))


static func add_coins(delta: int) -> void:
	Game.set_flag("casino_coins", maxi(0, coins() + delta))
	Game.state_changed.emit()


static func texture_for(ch: String, nm: String) -> String:
	if ch == "@":
		if nm.contains("スロット") or nm.contains("ルーレット") or nm.contains("ブラックジャック") or nm.contains("ポーカー"):
			return ""  # 豪華なカジノ台は _draw_deco() で専用描画する
		if nm.contains("クルピエ"):
			return "res://art/npcs/npc_owl_ringmaster.png"
		if nm.contains("アレクセイ"):
			return "res://art/npcs/npc_broken_poet.png"
		if nm.contains("おばあさま"):
			return "res://art/npcs/npc_sound_granny.png"
		if nm.contains("将軍"):
			return "res://art/npcs/npc_soldier.png"
		if nm.contains("ポリーナ"):
			return "res://art/npcs/npc_silent_soprano.png"
		if nm.contains("ド・グリュー"):
			return "res://art/npcs/npc_red_guest.png"
		if nm.contains("アストリー"):
			return "res://art/npcs/npc_archivist.png"
		if nm.contains("ブランシュ"):
			return "res://art/npcs/npc_mirror_child.png"
	return ""


func on_map_built() -> void:
	clear()
	_deco = Node2D.new()
	_deco.z_index = 2
	_deco.draw.connect(_draw_deco)
	field.map_renderer.add_child(_deco)
	if not bool(Game.get_flag("casino_intro_seen")):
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
	var fnt: Font = ThemeDB.fallback_font
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)

	# 1. Warm chandelier golden pools along the central crimson carpet
	for cy in [6, 11, 16]:
		var cp: Vector2 = Vector2(16 * 16 + 8, cy * 16 + 8)
		_deco.draw_circle(cp, 34.0 + pulse * 3.0, Color(1.0, 0.86, 0.44, 0.08))
		_deco.draw_circle(cp, 18.0, Color(1.0, 0.90, 0.56, 0.10))

	# 2. North Exchange Counter (13..19, y=3..4)
	_deco.draw_rect(Rect2(13 * 16, 3 * 16 + 4, 7 * 16, 20), Color(0.32, 0.14, 0.08, 0.95))
	_deco.draw_rect(Rect2(13 * 16, 3 * 16 + 4, 7 * 16, 20), Color(0.92, 0.76, 0.36, 0.95), false, 1.5)
	_deco.draw_string(fnt, Vector2(13 * 16 + 18, 3 * 16 + 2), "EXCHANGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.90, 0.52))

	# 3. Slot Machines at (5, 7) and (5, 12)
	for sy in [7, 12]:
		var r: Rect2 = Rect2(5 * 16 - 4, sy * 16 - 6, 24, 24)
		_deco.draw_rect(r, Color(0.56, 0.12, 0.16))
		_deco.draw_rect(r, Color(0.96, 0.80, 0.36), false, 2.0)
		_deco.draw_rect(Rect2(r.position.x + 3, r.position.y + 4, 18, 10), Color(0.08, 0.05, 0.08))
		_deco.draw_string(fnt, r.position + Vector2(4, 12), "000", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.32, 0.96, 0.62) if pulse > 0.4 else Color(1.0, 0.88, 0.38))
		# Lever on right side
		_deco.draw_line(r.position + Vector2(24, 14), r.position + Vector2(28, 6), Color(0.86, 0.78, 0.56), 1.5)
		_deco.draw_circle(r.position + Vector2(28, 5), 2.5, Color(0.92, 0.20, 0.22))
	_deco.draw_string(fnt, Vector2(4 * 16 + 2, 6 * 16 - 2), "SLOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.88, 0.48))

	# 4. Grand Roulette Table at (11, 6)
	var rr: Rect2 = Rect2(10 * 16 - 2, 5 * 16 + 4, 52, 32)
	_deco.draw_rect(rr, Color(0.08, 0.34, 0.18))
	_deco.draw_rect(rr, Color(0.92, 0.76, 0.36), false, 2.0)
	var wc: Vector2 = rr.position + Vector2(15, 16)
	_deco.draw_circle(wc, 11.0, Color(0.34, 0.16, 0.08))
	_deco.draw_circle(wc, 8.5, Color(0.68, 0.14, 0.16))
	_deco.draw_arc(wc, 8.5, _t * 2.5, _t * 2.5 + 1.1, 10, Color(0.16, 0.78, 0.42), 2.5)
	_deco.draw_circle(wc, 3.0, Color(0.98, 0.84, 0.40))
	# Felt betting grid on right half
	_deco.draw_rect(Rect2(rr.position.x + 29, rr.position.y + 6, 18, 20), Color(0.06, 0.24, 0.12))
	_deco.draw_rect(Rect2(rr.position.x + 29, rr.position.y + 6, 18, 20), Color(0.92, 0.78, 0.38, 0.8), false, 1.0)
	_deco.draw_string(fnt, Vector2(10 * 16 + 2, 5 * 16 + 2), "ROULETTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.42, 0.96, 0.64))

	# 5. Blackjack Table at (21, 6)
	var br: Rect2 = Rect2(20 * 16 - 2, 5 * 16 + 4, 52, 30)
	_deco.draw_rect(br, Color(0.08, 0.32, 0.22))
	_deco.draw_rect(br, Color(0.92, 0.76, 0.36), false, 2.0)
	_deco.draw_arc(br.position + Vector2(26, 6), 18.0, 0.15, PI - 0.15, 20, Color(0.95, 0.84, 0.46, 0.7), 1.2)
	# Two tiny white cards
	_deco.draw_rect(Rect2(br.position.x + 19, br.position.y + 11, 6, 8), Color(0.96, 0.94, 0.88))
	_deco.draw_rect(Rect2(br.position.x + 27, br.position.y + 11, 6, 8), Color(0.96, 0.94, 0.88))
	_deco.draw_string(fnt, Vector2(20 * 16 + 2, 5 * 16 + 2), "21 BJ", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.88, 0.48))

	# 6. Poker Tables at (27, 7) and (27, 12)
	for py in [7, 12]:
		var pr: Rect2 = Rect2(26 * 16 + 4, py * 16 - 4, 32, 24)
		_deco.draw_rect(pr, Color(0.10, 0.26, 0.34))
		_deco.draw_rect(pr, Color(0.92, 0.76, 0.36), false, 2.0)
		for ci in range(5):
			_deco.draw_rect(Rect2(pr.position.x + 4 + ci * 5, pr.position.y + 8, 4, 7), Color(0.96, 0.94, 0.88))
	_deco.draw_string(fnt, Vector2(26 * 16 + 4, 6 * 16 - 2), "POKER", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.74, 0.90, 1.0))


func _play_intro() -> void:
	var guard: int = 0
	while (Game.in_event or dlg._active) and guard < 240:
		await field.get_tree().process_frame
		guard += 1
	if not is_casino(Game.map_id) or bool(Game.get_flag("casino_intro_seen")):
		return
	Game.set_flag("casino_intro_seen", true)
	await dlg.play_lines([
		{"type": "stage", "text": "天の格子の向こうは、赤い絨毯とシャンデリアが眩しく揺れる、華美な温泉町の賭博場だった"},
		{"type": "dialogue", "speaker": "クルピエ長", "text": "ようこそ、お嬢様・お坊ちゃま――いや、赤い胸の小鳥様！　ここは『ルーレッテンブルク』。モスクワの遺産も、将軍の電報も、すべて円盤のひと回しで決まる都でございます。"},
		{"type": "dialogue", "speaker": "なめくじ", "text": "ちり、ちり……『ヤルダバオト』が いたはずの 格子の先に、よりによって 賭博場が 建っているとはな。……まあ、世界も だいたい サイコロみたいな ものだ。"},
		{"type": "stage", "text": "奥のカウンターで びろびろを『ルーレッテン・コイン』に両替し、4つの卓（スロット・ルーレット・ブラックジャック・ポーカー）で 遊ぶことができる！"},
	])


func _open_game(game_mode: String) -> void:
	var prev_ev: bool = Game.in_event
	Game.in_event = true
	Game.release_all_movement_inputs()
	Game.state_changed.emit()
	var ui_scr: GDScript = load("res://scripts/ui/casino_ui.gd")
	if ui_scr != null:
		var ui = ui_scr.new()
		ui.mode = game_mode
		field.add_child(ui)
		await ui.done
		if is_instance_valid(ui):
			ui.queue_free()
	Game.in_event = prev_ev
	Game.release_all_movement_inputs()
	Game.state_changed.emit()


func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", ""))

	if ch == "k":
		if nm.contains("案内板"):
			await dlg.show_message("ルーレッテンブルク案内板", "【ようこそ 賭博の都・ルーレッテンブルクへ】\n・西の区画：スロット台（０が3つ揃えば50倍！）\n・北西の卓：ルーレット『零（ゼロ）の円盤』（零一点賭け36倍！）\n・北東の卓：ブラックジャック『21の卓』\n・東の区画：5カード・ドローポーカー\n・北の中央：両替＆限定景品カウンター\n※現在の所持コイン：%d枚" % coins())
			return true
		if nm.contains("賭博者の手記"):
			await dlg.play_lines([
				{"type": "narration", "text": "『ルーレッテンブルク賭博手記』――とある家庭教師の覚書\n\n「きょうも将軍は、モスクワのおばあさまが亡くなったという電報を待っている。だが、当のおばあさまは車椅子に乗ってルーレッテンブルクへ乗り込んできた。『零（ゼロ）に賭けろ！』と叫びながら、金貨の山を円盤へ放り込んでいる。」"},
				{"type": "narration", "text": "「人はなぜ回すのか？　富のためではない。理屈や借用書や身分という『見えない檻』を、たった一度の『零（ゼロ）』の奇跡で吹き飛ばせるかもしれない――その熱病のひと瞬間に、われわれは酔いしれるのだ。\n　……ちなみに、わたしは先ほど今月の給金をすべて黒に賭けて失った。ポリーナには内緒である。」"},
			])
			return true
		return false

	if ch != "@":
		return false

	# --- 4 Casino Tables ---
	if nm.contains("スロット"):
		await _open_game("slot")
		return true
	if nm.contains("ルーレット"):
		await _open_game("roulette")
		return true
	if nm.contains("ブラックジャック"):
		await _open_game("blackjack")
		return true
	if nm.contains("ポーカー"):
		await _open_game("poker")
		return true

	# --- Exchange & Prize Counter ---
	if nm.contains("クルピエ長"):
		await _exchange_and_prizes()
		return true

	# --- 7 Dostoevsky "The Gambler" Parody NPCs ---
	if nm.contains("アレクセイ"):
		if not bool(Game.get_flag("casino_alexei_gift")):
			Game.set_flag("casino_alexei_gift", true)
			add_coins(50)
			AudioManager.play_se("se_coin")
			await dlg.play_lines([
				{"type": "dialogue", "speaker": "アレクセイ", "text": "おい、赤い胸の小鳥さん！　きみも『零（ゼロ）』の声を聞きに来たのかい！？　計算じゃない、理屈じゃない、運命の回転だ！"},
				{"type": "dialogue", "speaker": "アレクセイ", "text": "ほら、まずは景気づけに 50コイン 持っていきな！　……なに、これは将軍から前借りした給金さ。勝ったら倍にして返すつもりだから問題ない！"},
				{"type": "stage", "text": "アレクセイから ルーレッテン・コインを 50枚 もらった！（所持：%d枚）" % coins()},
			])
		else:
			await dlg.show_message("アレクセイ", "ポリーナのためなら、モスクワの屋敷だって何だって賭けてみせる！\n……えっ、鳥籠の檻を壊す旅？　それならなおさら『零（ゼロ）』に賭けなよ！　零は赤でも黒でもない、檻の外側の数なんだ！")
		return true

	if nm.contains("おばあさま"):
		if bool(Game.get_flag("casino_zero_hit")) and not bool(Game.get_flag("casino_babushka_bonus")):
			Game.set_flag("casino_babushka_bonus", true)
			add_coins(200)
			AudioManager.play_se("se_levelup")
			await dlg.play_lines([
				{"type": "dialogue", "speaker": "おばあさま", "text": "おおっ！！　あんた、ほんとうに『零（ゼロ）』を当てたのかい！！　あっぱれだよ、小鳥さん！"},
				{"type": "dialogue", "speaker": "おばあさま", "text": "見たかい将軍！　あたしの遺産を電報で待ってる暇があったら、この赤い小鳥の爪の垢でも煎じて飲みな！　ほら、ご褒美の 200コイン だよ！"},
				{"type": "stage", "text": "おばあさまから 祝儀の 200コイン をもらった！（所持：%d枚）" % coins()},
			])
		else:
			await dlg.show_message("おばあさま", "ふん、モスクワでくたばるのを待ってた将軍の顔ったらなかったよ！\n死んでやるもんか！　あたしが車椅子のまま『零（ゼロ）』に全額積んでやる！\nあんたも『零』を当てて見せておくれ、たんまりご褒美をやるからね！")
		return true

	if nm.contains("将軍"):
		await dlg.show_message("将軍", "おい、フロントにモスクワからの電報はまだ届いていないかね！？\n……なに、おばあさま本人が隣でルーレットを回しているだと！？\nばかな、あれは幻覚だ……わしの抵当に入った領地が、今まさに『零』に吸い込まれているだと……！？")
		return true

	if nm.contains("ポリーナ"):
		if bool(Game.get_flag("casino_zero_hit")):
			await dlg.show_message("ポリーナ", "……ほんとうに『零』を引き当てたのね。\nふふ、少しだけ見直したわ。あなたなら、この世界を囲う見えない格子さえ、歌ひとつで割ってしまえるかもしれないわね。")
		else:
			await dlg.show_message("ポリーナ", "わたしのために勝ってきなさい。……負けても、べつに驚かないけれど。\nここにいる男たちはみんな、自分の敗北さえも芝居がかった詩みたいに愛しているんだから。")
		return true

	if nm.contains("ド・グリュー"):
		await dlg.show_message("ド・グリュー侯爵", "ボンジュール、小さき翼の紳士。賭博とは実に洗練された資本の移動でございますな。\nおや、将軍の借用書がまた一枚、私の懐に舞い込んできましたよ。……まあ、あなた方の『概念』とやらも、なかなか値打ちがありそうですな。")
		return true

	if nm.contains("アストリー"):
		await dlg.show_message("アストリー氏", "……静かな紅茶が一杯あれば十分なのですが、友人がここで『零』に取り憑かれてしまいましてね。\n小鳥さん、円盤が回っているあいだだけは、誰もが自分が自由だと錯覚するものです。……けれど、本当に檻を破るのは、賭け金ではなく『怒り』と『歌』ですよ。")
		return true

	if nm.contains("ブランシュ"):
		if coins() >= 1000:
			await dlg.show_message("ブランシュ", "あらまあ、1,000枚以上のコインをお持ちなの！？　素敵！！\nさあ赤い胸の貴公子さま、今すぐ馬車を仕立ててパリへ参りましょう！　シャンパンの塔を建ててしまいますわよ！")
		else:
			await dlg.show_message("ブランシュ", "あら、可愛い小鳥のお客さま！　コインを 1,000枚以上 お持ちになったら、また声をかけてくださる？\nパリ行きの切符は、勝った人の懐にしか舞い降りませんのよ。")
		return true

	return false


func _exchange_and_prizes() -> void:
	while true:
		var msg: String = "いらっしゃいませ、ルーレッテンブルク両替・景品カウンターでございます。\n現在の所持コイン：%d枚 ／ 所持びろびろ：%d" % [coins(), int(Game.birobiro)]
		var ans: int = await dlg.ask_choice("クルピエ長（両替・景品）", msg, [
			"▶ びろびろ → コインに両替（10びろ＝1枚）",
			"▶ コイン → びろびろに換金（1枚＝10びろ）",
			"▶ 限定景品と交換する",
			"▶ やめる",
		])
		if ans == 0:
			var b_ans: int = await dlg.ask_choice("コイン購入", "何枚 購入されますか？（所持びろびろ：%d）" % int(Game.birobiro), [
				"▶ 10枚（100びろびろ）",
				"▶ 100枚（1,000びろびろ）",
				"▶ 500枚（5,000びろびろ）",
				"▶ 1,000枚（10,000びろびろ）",
				"▶ もどる",
			])
			var packs: Array = [[10, 100], [100, 1000], [500, 5000], [1000, 10000]]
			if b_ans >= 0 and b_ans < packs.size():
				var c_add: int = int(packs[b_ans][0])
				var cost: int = int(packs[b_ans][1])
				if int(Game.birobiro) < cost:
					AudioManager.play_se("se_cancel")
					await dlg.show_message("クルピエ長", "びろびろが 足りないようでございます……。")
				else:
					Game.birobiro -= cost
					add_coins(c_add)
					AudioManager.play_se("se_coin")
					await dlg.show_message("クルピエ長", "%dびろびろを %dコインに 両替いたしました！ ご武運を！" % [cost, c_add])
		elif ans == 1:
			var s_ans: int = await dlg.ask_choice("コイン換金", "何枚 びろびろに 戻しますか？（所持コイン：%d枚）" % coins(), [
				"▶ 50枚 → 500びろびろ",
				"▶ 200枚 → 2,000びろびろ",
				"▶ 1,000枚 → 10,000びろびろ",
				"▶ ぜんぶ換金する（%dびろびろ）" % (coins() * 10),
				"▶ もどる",
			])
			var sell_n: int = 0
			if s_ans == 0: sell_n = 50
			elif s_ans == 1: sell_n = 200
			elif s_ans == 2: sell_n = 1000
			elif s_ans == 3: sell_n = coins()
			if sell_n > 0:
				if coins() < sell_n:
					AudioManager.play_se("se_cancel")
					await dlg.show_message("クルピエ長", "コインが %d枚 ございません。" % sell_n)
				else:
					add_coins(-sell_n)
					Game.birobiro += sell_n * 10
					AudioManager.play_se("se_coin")
					Game.state_changed.emit()
					await dlg.show_message("クルピエ長", "%dコインを %dびろびろに 換金いたしました！" % [sell_n, sell_n * 10])
		elif ans == 2:
			await _prize_shop()
		else:
			break


func _prize_shop() -> void:
	while true:
		var has_zero: bool = bool(Game.get_flag("eq_roulette_zero"))
		var has_tel: bool = bool(Game.get_flag("eq_telegram"))
		var has_chair: bool = bool(Game.get_flag("eq_babushka_chair"))
		var opts: Array = [
			"▶ 概念「零（ゼロ）の誘惑」[500枚]%s" % ("（済）" if has_zero else ""),
			"▶ 概念「未着の電報」[800枚]%s" % ("（済）" if has_tel else ""),
			"▶ 概念「おばあさまの車椅子」[1,200枚]%s" % ("（済）" if has_chair else ""),
			"▶ 大野菜4種セット [200枚]",
			"▶ すなつぶ ×3 [300枚]",
			"▶ カジノ特製 刻印れんが（★★★★確定）[1,500枚]",
			"▶ もどる",
		]
		var p: int = await dlg.ask_choice("ルーレッテンブルク景品交換（所持：%d枚）" % coins(), "どの景品と交換なさいますか？", opts)
		if p == 0:
			if has_zero:
				await dlg.show_message("クルピエ長", "すでに『零（ゼロ）の誘惑』を お持ちでございます。")
			elif coins() < 500:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 500枚 必要でございます。")
			else:
				add_coins(-500)
				Game.set_flag("eq_roulette_zero", true)
				AudioManager.play_se("se_levelup")
				await dlg.show_message("景品獲得", "概念『零（ゼロ）の誘惑』を手に入れた！\n（会心+20%・きざし+18・びろびろ獲得+30%）")
		elif p == 1:
			if has_tel:
				await dlg.show_message("クルピエ長", "すでに『未着の電報』を お持ちでございます。")
			elif coins() < 800:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 800枚 必要でございます。")
			else:
				add_coins(-800)
				Game.set_flag("eq_telegram", true)
				AudioManager.play_se("se_levelup")
				await dlg.show_message("景品獲得", "概念『未着の電報』を手に入れた！\n（はやさ+25%・回避+15%・戦闘開始時よろこびの糸+1）")
		elif p == 2:
			if has_chair:
				await dlg.show_message("クルピエ長", "すでに『おばあさまの車椅子』を お持ちでございます。")
			elif coins() < 1200:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 1,200枚 必要でございます。")
			else:
				add_coins(-1200)
				Game.set_flag("eq_babushka_chair", true)
				AudioManager.play_se("se_levelup")
				await dlg.show_message("景品獲得", "概念『おばあさまの車椅子』を手に入れた！\n（いのち+180・はね+25%・状態異常耐性UP）")
		elif p == 3:
			if coins() < 200:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 200枚 必要でございます。")
			else:
				add_coins(-200)
				for vid in ["i_tomato", "i_daikon", "i_ninjin", "i_kabu"]:
					Game.add_item(vid, 1, "large")
				AudioManager.play_se("se_coin")
				await dlg.show_message("景品獲得", "大トマト・大大根・大ニンジン・大カブを 各1つ手に入れた！")
		elif p == 4:
			if coins() < 300:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 300枚 必要でございます。")
			else:
				add_coins(-300)
				Game.unspent_sand_grains += 3
				AudioManager.play_se("se_sand_get")
				Game.state_changed.emit()
				await dlg.show_message("景品獲得", "すなつぶを 3つ 手に入れた！（メニューの「かたち」で能力強化に使えます）")
		elif p == 5:
			if coins() < 1500:
				AudioManager.play_se("se_cancel")
				await dlg.show_message("クルピエ長", "コインが 1,500枚 必要でございます。")
			else:
				add_coins(-1500)
				var mx_lv: int = 30
				for m in Game.party:
					mx_lv = maxi(mx_lv, int(m.get("lv", 1)))
				var nb: Dictionary = BRICKS.generate(mx_lv + 10, 3, BRICKS.find_bonus(), true)
				BRICKS.add_to_bag(nb)
				AudioManager.play_se("se_levelup")
				await dlg.show_message("景品獲得", "カジノ特製 刻印れんが\n%s「%s」（Lv%d）を手に入れた！\n（はこにわ／バベルの塔の れんが焼きの窯で装備できます）" % [BRICKS.RARITIES[int(nb["r"])]["stars"], BRICKS.display_name(nb), int(nb["ilvl"])])
		else:
			break
