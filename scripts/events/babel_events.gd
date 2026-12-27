extends RefCounted

## クリア後の やりこみ「バベルの塔」（m90_babel）。はこにわの 南西の すみ (3,9) の 入口から 入る。
## 塔は 上へ 無限に つづく。階ごとに 迷路を 自動で つくり、階段（^）で 上の 階へ のぼる。
## 敵は 階が 上がるほど 強くなる（これまでの 敵ぜんぶ＋塔だけの 敵）。10階ごとに ボス。
## いちばん 高く のぼった 階は「babel_best」に 記録され、次からは その 階までの どこからでも はじめられる。
## 塔の なかで 負けても ゲームオーバーには ならず、はこにわへ 落ちて もどる。
## 地図は maps.json に 入れず、Data.get_map_data("m90_babel") から map_data() を 呼んで その場で つくる。

const MAP_ID := "m90_babel"
const ENTRANCE_MAP := "m00_hakoniwa"
const ENTRANCE_POS := Vector2i(3, 9)
const RETURN_POS := Vector2i(4, 8)
const OWN_ENEMIES := ["e_babel_renga", "e_babel_tar", "e_babel_shita", "e_babel_hashigo", "e_babel_sekkou"]
const BOSSES := ["b_babel_nimrod", "b_babel_balal", "b_babel_ziggurat", "b_babel_koe"]
const BOSS_NAMES := {"b_babel_nimrod": "狩人ニムロドの影", "b_babel_balal": "バラル（混乱）", "b_babel_ziggurat": "七層のジッグラト", "b_babel_koe": "くだってくる声"}

# 階の 石板に きざまれた ことばの かけら（毎階 ひとつ）
const FRAGMENTS := [
	"『さあ、れんがを つくって よく 焼こう』\n……石板の 下の ほうは、知らない 文字で 書きつがれている。",
	"『天まで とどく 塔を 建てて、名を あげよう』\n名前の ところだけ、何度も けずられた あとが ある。",
	"れんがには 石の かわりを、瀝青（アスファルト）には しっくいの かわりを させた、と 書いてある。",
	"In the beginning was the Word.\n……その 下に、同じ 意味らしい 文が 七十あまりの 文字で ならんでいる。",
	"この 階を 建てた 者は、上の 階を 建てた 者と、ことばが 通じなかった らしい。継ぎめが ずれている。",
	"『全地は 一つの ことば、同じ 言語だった』\n……と 書いた 石板が、三つに 割れている。",
	"ここから 見える 空は、下の 階で 見た 空と おなじ 高さに ある。",
	"Toren van Babel. Turmbau zu Babel. Tour de Babel.\n名前だけが、ずっと 上まで 書きつがれている。",
	"ブリューゲルは この 塔を 二度 えがいた。二枚とも、まだ 建てている とちゅうだった。",
	"『主は そこで 全地の ことばを 乱された』\n……乱された あとの ことばで、この 石板は 読める。",
	"石工の 落書き：「上の 連中が なにを 言ってるか わからん。でも 積むのは やめない」",
	"この 階の れんがは、まだ あたたかい。だれかが さっきまで 焼いていた。",
	"塔の 高さを はかろうと した 者は、はかりおえる まえに 塔が 一階 高く なるのを 見た。",
	"ボルヘスの 図書館は 六角形の 部屋が 無限に つづく。この 塔は、それを 縦に 積んだ ものかも しれない。",
	"『わたしたちが 全地に 散らされることの ないように』\n……散らされないために 積んだ 塔が、ことばを 散らした。",
	"このあたりで、空が 一度 近づいて、また 遠ざかった 跡が ある。",
]

# 階ごとの「方言」：その 階だけの きまり。1階・番人の 階・窓の 階は ふつう。
const DIALECTS := [
	{"id": "normal", "name": "", "desc": ""},
	{"id": "yaki", "name": "焼きたての階", "desc": "れんがが まだ 熱い。敵が かたく、そのぶん ほうびが 多い。"},
	{"id": "shita", "name": "散らされた舌の階", "desc": "この 階では うたが よく ひびき、かんじょうは つうじにくい。"},
	{"id": "tsugumu", "name": "口を つぐむ階", "desc": "この 階では うたが こもり、かんじょうが よく とどく。"},
	{"id": "yami", "name": "くらやみの階", "desc": "窓が ひとつも ない。足もとしか 見えない。ほうびが 多い。"},
	{"id": "neba", "name": "瀝青の階", "desc": "床が ねばつく。敵に 出あいやすいが、ほうびも 多い。"},
	{"id": "shizuka", "name": "しずかな階", "desc": "だれも いない。敵に ほとんど 出あわない。"},
	{"id": "takara", "name": "くらの階", "desc": "れんがの つぼが たくさん 置いてある。"},
	{"id": "kama", "name": "窯の階", "desc": "あちこちで 窯が 燃えている。刻印れんがを ひろいやすい。", "min": 8},
	{"id": "meinokai", "name": "銘の階", "desc": "壁に ことばが ほられている。ここで ひろう れんがには かならず 銘が つく。", "min": 15},
	{"id": "kouzan", "name": "れんが鉱の階", "desc": "くずれた れんがの 山が たくさん ある。くだくと 粉や れんがが 出る。", "min": 5},
	{"id": "kaze", "name": "風の とおる階", "desc": "風が 傷を なでる。戦いの あと、いのちが 少し もどる。"},
	{"id": "juunin", "name": "塔の 者の階", "desc": "出てくるのは 塔で 生まれた 敵だけ。ほうびが 多い。"},
	{"id": "ame", "name": "ことばの 雨の階", "desc": "石板が あちこちに 落ちている。ことばを たくさん ひろえる。", "min": 40},
	{"id": "kyojin", "name": "巨人の階", "desc": "ネフィリムの 背たけで 建てた 階。敵が 大きく、ほうびも 大きい。", "min": 40},
	{"id": "kobito", "name": "小人の階", "desc": "天井が ひくい。敵は 小さいが、むれで 出てくる。", "min": 40},
]

# 塔の 層（のぼるほど 塔の つくりが かわる）
const STRATA := [
	{"from": 1, "id": "renga", "name": "焼きれんがの層", "desc": "焼いた れんがを 瀝青で つないだ、いちばん 古い 層。"},
	{"from": 25, "id": "rekisei", "name": "瀝青の層", "desc": "壁から 黒い 瀝青が したたっている。ここから 上は、あとから 継ぎたされた 塔だ。"},
	{"from": 50, "id": "shoko", "name": "書庫の層", "desc": "壁が 本で できている。どの 本も、ちがう ことばで 同じ ことを 書いている。"},
	{"from": 100, "id": "koushi", "name": "格子の層", "desc": "壁に 鉄の 格子が うめこまれている。籠の 天井と、同じ 太さの 格子だ。"},
	{"from": 200, "id": "kagami", "name": "鏡の層", "desc": "壁が ぜんぶ 鏡に なった。どの 鏡にも、塔を のぼる 鳥が うつっている。"},
]

# ことばの くみあわせで できる「文」
const SENTENCES := [
	{"id": "hiuta", "need": ["feuer", "canto"], "name": "火の うた", "desc": "うたと かんじょうの 力 さらに +20%"},
	{"id": "pankin", "need": ["pane", "oro"], "name": "パンと 金", "desc": "戦いの あと さらに 10% 回復・ほうび さらに +20%"},
	{"id": "heiwa", "need": ["mir", "murus"], "name": "平和の 壁", "desc": "うける ダメージ さらに -15%"},
	{"id": "kikai", "need": ["scala", "tree"], "name": "木の 階段", "desc": "階を のぼるたび さらに 20% 回復"},
	{"id": "hajime", "need": ["logos", "hikari"], "name": "はじめに ことばが あった", "desc": "会心の 確率 さらに +15"},
	{"id": "ishi", "need": ["mut", "pierre"], "name": "石の 勇気", "desc": "番人への ダメージ さらに +40%"},
	{"id": "babel", "need": [], "name": "バベルの 文", "desc": "ちがう ことばを 6つ もつと できる。すべての 力 +25%"},
]

# 敵の 変異（上の 階ほど 出やすい）：[なまえの 頭, いのち, 強さ, ほうび, 出はじめる 階]
const AFFIXES := [
	["二重の ", 1.8, 1.0, 1.6, 10],
	["瀝青まみれの ", 1.1, 1.3, 1.4, 10],
	["散らされた ", 0.6, 1.0, 1.2, 10],
	["通じない ", 1.2, 1.1, 1.3, 20],
	["天を めざす ", 0.8, 1.5, 1.5, 30],
	["七十の 舌をもつ ", 1.4, 1.2, 1.8, 60],
	["格子ごしの ", 1.6, 1.4, 2.0, 100],
	["鏡うつしの ", 1.5, 1.5, 2.2, 200],
]

# 上の 階ほど、塔の 住人の ことばが みだれる
const SCRAMBLE := {
	"塔": ["Turm", "tower", "torre", "башня"],
	"ことば": ["Wort", "word", "λογος", "parola"],
	"れんが": ["brick", "Ziegel", "mattone"],
	"上": ["oben", "up", "su"],
	"空": ["sky", "cielo", "небо"],
	"わたし": ["ich", "io", "я"],
	"あなた": ["du", "tu", "ты"],
	"名": ["nomen", "name", "Name"],
}

# 塔で ひろう「ことば」：その のぼりの あいだだけ 効く。塔を 出ると 散ってしまう。
const WORDS := [
	{"id": "feuer", "w": "Feuer", "lang": "ドイツ語", "mean": "火", "desc": "かんじょうの 力 +15%"},
	{"id": "canto", "w": "canto", "lang": "イタリア語", "mean": "うた", "desc": "うたの 力 +15%"},
	{"id": "pane", "w": "pane", "lang": "イタリア語", "mean": "パン", "desc": "戦いの あと いのちが 8% もどる"},
	{"id": "oro", "w": "oro", "lang": "スペイン語", "mean": "金", "desc": "びろびろと けいけん +20%"},
	{"id": "mir", "w": "мир", "lang": "ロシア語", "mean": "平和", "desc": "敵に 出あいにくく なる"},
	{"id": "logos", "w": "λογος", "lang": "ギリシア語", "mean": "ことば", "desc": "会心の 確率 +8"},
	{"id": "murus", "w": "murus", "lang": "ラテン語", "mean": "壁", "desc": "うける ダメージ -12%"},
	{"id": "mut", "w": "Mut", "lang": "ドイツ語", "mean": "勇気", "desc": "番人への ダメージ +30%"},
	{"id": "hikari", "w": "ひかり", "lang": "日本語", "mean": "光", "desc": "くらやみの 階でも 遠くまで 見える"},
	{"id": "scala", "w": "scala", "lang": "イタリア語", "mean": "階段", "desc": "上への 階段の 方角が 足もとに 光る"},
	{"id": "tree", "w": "tree", "lang": "英語", "mean": "木", "desc": "階を のぼるたび いのちが 10% もどる"},
	{"id": "pierre", "w": "pierre", "lang": "フランス語", "mean": "石", "desc": "つぼの びろびろが ふえる"},
]

# 塔の 住人（番人の いない 階に ときどき いる）
const RESIDENTS := ["ことばの 両替屋", "通じない 石工", "名を あげたい 人", "おりてくる 人", "賭けの れんが職人", "塔の 郵便配達", "翻訳者の 亡霊", "もうひとりの こまどり", "銘彫り"]
const RESIDENT_MIN := {"塔の 郵便配達": 20, "翻訳者の 亡霊": 30, "もうひとりの こまどり": 120, "銘彫り": 12}
const RESIDENT_ART := {
	"ことばの 両替屋": "npc_babel_changer", "通じない 石工": "npc_babel_mason", "名を あげたい 人": "npc_babel_namer",
	"おりてくる 人": "npc_babel_descender", "賭けの れんが職人": "npc_babel_gambler",
	"塔の 郵便配達": "npc_babel_postman", "銘彫り": "npc_babel_carver", "翻訳者の 亡霊": "npc_babel_ghost", "もうひとりの こまどり": "npc_babel_mirror_robin",
}

const BRICKS = preload("res://scripts/systems/bricks.gd")
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")

var field
var dlg
var em
var _overlay: Node2D = null
var _deco: Node2D = null
var _t: float = 0.0

static var _cache_key: String = ""
static var _cache: Dictionary = {}
static var _enc_key: String = ""
static var _enc: Array = []


func setup(p_field, p_dlg, p_em) -> void:
	field = p_field
	dlg = p_dlg
	em = p_em


static func is_babel(mid: String) -> bool:
	return mid == MAP_ID


static func is_open() -> bool:
	return bool(Game.get_flag("game_cleared")) or bool(Game.get_flag("final_done"))


static func cur_floor() -> int:
	return maxi(1, int(Game.get_flag("babel_floor", 1)))


static func best_floor() -> int:
	return int(Game.get_flag("babel_best", 0))


static func is_boss_floor(f: int) -> bool:
	return f % 10 == 0


static func boss_for(f: int) -> String:
	return BOSSES[int((f / 10 - 1)) % BOSSES.size()]


static func display_name() -> String:
	var dn: String = str(cur_dialect()["name"])
	return "バベルの塔 %d階" % cur_floor() + ((" ―%s―" % dn) if dn != "" else "")


static func is_milestone(f: int) -> bool:
	return f == 25 or f == 50 or f == 75 or (f >= 100 and f % 100 == 0)


# その 階の 方言（30階から 2つ、70階から 3つ、150階から 4つ 重なる）
static func dialects_for(f: int, sd: int) -> Array:
	if f <= 1 or is_boss_floor(f) or is_milestone(f):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d/dialect" % [sd, f])
	if f < 30 and rng.randf() < 0.2:
		return []
	var n: int = 1 + (1 if f >= 30 else 0) + (1 if f >= 70 else 0) + (1 if f >= 150 else 0)
	var pool: Array = []
	for i in range(1, DIALECTS.size()):
		if f >= int(DIALECTS[i].get("min", 0)):
			pool.append(DIALECTS[i])
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var i: int = rng.randi_range(0, pool.size() - 1)
		var d: Dictionary = pool[i]
		pool.remove_at(i)
		# しずかな階と 敵の 多い 階は いっしょに しない
		if d["id"] == "shizuka" and out.any(func(x): return x["id"] in ["neba", "kobito", "juunin"]):
			continue
		if d["id"] in ["neba", "kobito", "juunin"] and out.any(func(x): return x["id"] == "shizuka"):
			continue
		out.append(d)
	return out


# まえとの くみあわせ用（ひとつに まとめた なまえと 説明）
static func dialect_for(f: int, sd: int) -> Dictionary:
	var ds := dialects_for(f, sd)
	if ds.is_empty():
		return DIALECTS[0]
	if ds.size() == 1:
		return ds[0]
	var names: Array = ds.map(func(d): return str(d["name"]).trim_suffix("階").trim_suffix("の").trim_suffix(" "))
	var descs: Array = ds.map(func(d): return d["desc"])
	return {"id": ds[0]["id"], "name": "＋".join(names), "desc": "\n".join(descs)}


static func cur_dialect() -> Dictionary:
	return dialect_for(cur_floor(), int(Game.get_flag("babel_seed", 1)))


static func has_dialect(id: String) -> bool:
	for d in dialects_for(cur_floor(), int(Game.get_flag("babel_seed", 1))):
		if d["id"] == id:
			return true
	return false


static func stratum_for(f: int) -> Dictionary:
	var st: Dictionary = STRATA[0]
	for s2 in STRATA:
		if f >= int(s2["from"]):
			st = s2
	return st


static func sentences() -> Array:
	var have := {}
	for id in words():
		have[id] = true
	var out: Array = []
	for sn in SENTENCES:
		if sn["id"] == "babel":
			if have.size() >= 6:
				out.append(sn["id"])
		elif (sn["need"] as Array).all(func(x): return have.has(x)):
			out.append(sn["id"])
	return out


static func has_sentence(id: String) -> bool:
	return sentences().has(id)


static func sentence_info(id: String) -> Dictionary:
	for sn in SENTENCES:
		if sn["id"] == id:
			return sn
	return {}


# 敵の 変異（seed_s ごとに きまる）。[なまえの 頭, いのち, 強さ, ほうび]
static func affix_for(seed_s: String) -> Array:
	var f := cur_floor()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_s)
	var chance: float = clampf(float(f - 8) / 120.0, 0.0, 0.65)
	if rng.randf() >= chance:
		return ["", 1.0, 1.0, 1.0]
	var pool: Array = AFFIXES.filter(func(a): return f >= int(a[4]))
	if pool.is_empty():
		return ["", 1.0, 1.0, 1.0]
	var a: Array = pool[rng.randi_range(0, pool.size() - 1)]
	return [a[0], a[1], a[2], a[3]]


# 番人の 何巡目か（40階で ひとめぐり）
static func boss_round(f: int) -> int:
	return (f / 10 - 1) / BOSSES.size() + 1


static func boss_ids_for(f: int) -> Array:
	if f % 50 == 0:
		var a: String = boss_for(f)
		var b: String = BOSSES[(BOSSES.find(a) + 2) % BOSSES.size()]
		return [a, b]
	return [boss_for(f)]


static func boss_display(f: int) -> String:
	var ids := boss_ids_for(f)
	var r := boss_round(f)
	var pre: String = ("%d巡目の " % r) if r >= 2 else ""
	if ids.size() == 2:
		return pre + "%sと %s" % [BOSS_NAMES[ids[0]], BOSS_NAMES[ids[1]]]
	return pre + BOSS_NAMES[ids[0]]


# 塔の 住人の ことばを、高さに あわせて みだす
static func scramble(text: String) -> String:
	var f := cur_floor()
	var p: float = clampf(float(f - 20) / 120.0, 0.0, 0.7)
	if p <= 0.0:
		return text
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [text, f])
	var out := text
	for k in SCRAMBLE:
		var parts: PackedStringArray = out.split(k)
		if parts.size() <= 1:
			continue
		var res: String = parts[0]
		for i in range(1, parts.size()):
			if rng.randf() < p:
				var alts: Array = SCRAMBLE[k]
				res += alts[rng.randi_range(0, alts.size() - 1)]
			else:
				res += k
			res += parts[i]
		out = res
	return out


static func words() -> Array:
	return Game.get_flag("babel_words", []) as Array


static func word_n(id: String) -> int:
	return words().count(id)


static func word_info(id: String) -> Dictionary:
	for w in WORDS:
		if w["id"] == id:
			return w
	return {}


static func word_label(id: String) -> String:
	var w := word_info(id)
	return "%s（%s）" % [w.get("w", id), w.get("mean", "")]


static func words_summary() -> String:
	var ws := words()
	if ws.is_empty():
		return "もっている ことば：なし"
	var counts := {}
	var order: Array = []
	for id in ws:
		if not counts.has(id):
			order.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array = []
	for id in order:
		parts.append(word_label(id) + ("×%d" % counts[id] if int(counts[id]) > 1 else ""))
	var out: String = "もっている ことば：" + "、".join(parts)
	var ss := sentences()
	if not ss.is_empty():
		out += "\n文：" + "、".join(ss.map(func(x): return "『%s』" % sentence_info(x)["name"]))
	return out


# 方言と ことばを あわせた 倍率など（塔の なかでだけ 使う）
static func _dmul(table: Dictionary) -> float:
	var m: float = 1.0
	for d in dialects_for(cur_floor(), int(Game.get_flag("babel_seed", 1))):
		m *= float(table.get(d["id"], 1.0))
	return m


static func mod(key: String) -> float:
	var all_up: float = 1.25 if has_sentence("babel") else 1.0
	match key:
		"enemy_hp":
			return _dmul({"yaki": 1.3, "kyojin": 2.0, "kobito": 0.5})
		"reward":
			var r: float = _dmul({"yaki": 1.5, "yami": 1.3, "neba": 1.25, "juunin": 1.2, "kyojin": 2.2, "kobito": 1.1})
			return r * (1.0 + 0.2 * word_n("oro")) * (1.2 if has_sentence("pankin") else 1.0)
		"uta":
			var u: float = _dmul({"shita": 1.4, "tsugumu": 0.7})
			return u * (1.0 + 0.15 * word_n("canto")) * (1.2 if has_sentence("hiuta") else 1.0) * all_up
		"kanjou":
			var k: float = _dmul({"shita": 0.7, "tsugumu": 1.4})
			return k * (1.0 + 0.15 * word_n("feuer")) * (1.2 if has_sentence("hiuta") else 1.0) * all_up
		"taken":
			return pow(0.88, word_n("murus")) * (0.85 if has_sentence("heiwa") else 1.0)
		"enc_steps":
			return _dmul({"neba": 0.6, "shizuka": 3.0, "kobito": 0.8}) * (1.0 + 0.25 * word_n("mir"))
		"post_heal":
			return (0.12 if has_dialect("kaze") else 0.0) + 0.08 * word_n("pane") + (0.1 if has_sentence("pankin") else 0.0)
		"boss_dmg":
			return (1.0 + 0.3 * word_n("mut")) * (1.4 if has_sentence("ishi") else 1.0)
		"crit_add":
			return 8.0 * word_n("logos") + (15.0 if has_sentence("hajime") else 0.0)
		"climb_heal":
			return 0.1 * word_n("tree") + (0.2 if has_sentence("kikai") else 0.0)
	return 1.0


static func mirror_now() -> bool:
	return false  # 左右が 逆に なる ギミックは ユーザーの 指示で なくした


# --- 迷路を つくる -----------------------------------------------------------
static func map_data() -> Dictionary:
	var f: int = cur_floor()
	var sd: int = int(Game.get_flag("babel_seed", 1))
	var key: String = "%d:%d" % [f, sd]
	if key != _cache_key or _cache.is_empty():
		_cache = _build(f, sd)
		_cache_key = key
	if Data != null:
		Data.maps[MAP_ID] = _cache
	return _cache


static func sync_to_data() -> Dictionary:
	var md: Dictionary = map_data()
	if Data != null:
		Data.maps[MAP_ID] = md
		Data.encounters[MAP_ID] = encounter_table()
	return md


static func _is_open_tile(rlist: Array, blocked: Dictionary, pos: Vector2i) -> bool:
	if pos.y < 0 or pos.y >= rlist.size():
		return false
	var row_s: String = str(rlist[pos.y])
	if pos.x < 0 or pos.x >= row_s.length():
		return false
	var tc: String = row_s.substr(pos.x, 1)
	if tc in ["#", "~", " ", "g"]:
		return false
	return not blocked.has(pos)


static func spawn_tile_for(md: Dictionary) -> Vector2i:
	var rlist: Array = md.get("rows", [])
	var objs: Array = md.get("objects", [])
	var blocked: Dictionary = {}
	for obj in objs:
		var och: String = str(obj.get("ch", ""))
		if och in ["@", "B", "S", "y", "b", "c", "k", "n", "r", "F", "T", "G"]:
			blocked[Vector2i(int(obj.get("x", -1)), int(obj.get("y", -1)))] = true
	for want_ch in ["*", "v"]:
		for obj in objs:
			if str(obj.get("ch", "")) == want_ch:
				var cand: Vector2i = Vector2i(int(obj.get("x", 1)), int(obj.get("y", 1)))
				if _is_open_tile(rlist, blocked, cand):
					return cand
	for y in range(rlist.size()):
		var row_s: String = str(rlist[y])
		for x in range(row_s.length()):
			var cand2: Vector2i = Vector2i(x, y)
			if _is_open_tile(rlist, blocked, cand2):
				return cand2
	return Vector2i(1, 1)


static func _build(f: int, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d/babel" % [sd, f])
	var cw: int = 7 + mini(f / 3, 13)   # 横の 部屋数（だんだん 広くなる）
	var chh: int = 5 + mini(f / 5, 9)   # 縦の 部屋数
	var W: int = cw * 2 + 1
	var H: int = chh * 2 + 1
	var g: Array = []
	for y in H:
		var row: Array = []
		row.resize(W)
		row.fill("#")
		g.append(row)
	# 穴を ほる（うしろ向きに もどる 深さ優先）
	var visited := {}
	var start := Vector2i(rng.randi_range(0, cw - 1), rng.randi_range(0, chh - 1))
	var stack: Array = [start]
	visited[start] = true
	g[start.y * 2 + 1][start.x * 2 + 1] = "."
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not stack.is_empty():
		var c: Vector2i = stack[stack.size() - 1]
		var opts: Array = []
		for d in dirs:
			var n: Vector2i = c + d
			if n.x >= 0 and n.y >= 0 and n.x < cw and n.y < chh and not visited.has(n):
				opts.append(n)
		if opts.is_empty():
			stack.pop_back()
			continue
		var nx: Vector2i = opts[rng.randi_range(0, opts.size() - 1)]
		visited[nx] = true
		g[nx.y * 2 + 1][nx.x * 2 + 1] = "."
		g[c.y + nx.y + 1][c.x + nx.x + 1] = "."
		stack.append(nx)
	# ボスの 階は 一本道の まま。ほかの 階は 少し 輪を つくって 迷いやすく する
	var boss_f := is_boss_floor(f)
	if not boss_f:
		var loops: int = (cw * chh) / 7
		for i in loops:
			var x: int = rng.randi_range(1, W - 2)
			var y: int = rng.randi_range(1, H - 2)
			if g[y][x] == "#" and ((x % 2 == 0 and y % 2 == 1) or (x % 2 == 1 and y % 2 == 0)):
				g[y][x] = "."
	# 入口から いちばん 遠い 部屋に 階段
	var sp := Vector2i(start.x * 2 + 1, start.y * 2 + 1)
	var dist := {sp: 0}
	var prev := {}
	var q: Array = [sp]
	var far := sp
	var qi := 0
	while qi < q.size():
		var p: Vector2i = q[qi]
		qi += 1
		for d in dirs:
			var n: Vector2i = p + d
			if n.x > 0 and n.y > 0 and n.x < W - 1 and n.y < H - 1 and g[n.y][n.x] != "#" and not dist.has(n):
				dist[n] = int(dist[p]) + 1
				prev[n] = p
				q.append(n)
				if n.x % 2 == 1 and n.y % 2 == 1 and int(dist[n]) > int(dist[far]):
					far = n
	# 行きどまり（部屋で、通路が 一本だけ）
	var dead: Array = []
	for cy in chh:
		for cx in cw:
			var p := Vector2i(cx * 2 + 1, cy * 2 + 1)
			if p == sp or p == far:
				continue
			var k := 0
			for d in dirs:
				if g[p.y + d.y][p.x + d.x] != "#":
					k += 1
			if k == 1:
				dead.append(p)
	# 床の かざり：くずれた れんが（%）
	for i in (W * H) / 18:
		var x: int = rng.randi_range(1, W - 2)
		var y: int = rng.randi_range(1, H - 2)
		if g[y][x] == ".":
			g[y][x] = "%"
	var objs: Array = []
	objs.append({"ch": "*", "x": sp.x, "y": sp.y, "name": "はじめに立つ所", "note": ""})
	objs.append({"ch": "^", "x": far.x, "y": far.y, "name": "上への 階段", "note": ""})
	# 入口の となりに 塔を おりる 階段
	for d in dirs:
		var n: Vector2i = sp + d
		if g[n.y][n.x] != "#":
			var n2: Vector2i = n + d
			var down_at: Vector2i = n2 if (n2.x > 0 and n2.y > 0 and n2.x < W - 1 and n2.y < H - 1 and g[n2.y][n2.x] != "#" and n2 != far) else n
			if down_at != far:
				objs.append({"ch": "v", "x": down_at.x, "y": down_at.y, "name": "塔を おりる 階段", "note": ""})
			break
	if boss_f:
		var gate: Vector2i = prev.get(far, far)
		objs.append({"ch": "B", "x": gate.x, "y": gate.y, "name": boss_display(f), "note": ",".join(boss_ids_for(f))})
	dead.sort_custom(func(a, b): return (a.x * 7 + a.y * 13 + f) % 17 < (b.x * 7 + b.y * 13 + f) % 17)
	var used: Dictionary = {}
	for existing_o in objs:
		used[Vector2i(int(existing_o["x"]), int(existing_o["y"]))] = true
	var dia: Dictionary = dialect_for(f, sd)
	var n_chest: int = mini(1 + f / 12, 4)
	if dialects_for(f, sd).any(func(x): return x["id"] == "takara"):
		n_chest = n_chest * 2 + 3
	for p in dead:
		if n_chest <= 0:
			break
		if used.has(p):
			continue
		objs.append({"ch": "c", "x": p.x, "y": p.y, "name": "れんがの つぼ", "note": ""})
		used[p] = true
		n_chest -= 1
	var n_tab: int = 4 if dialects_for(f, sd).any(func(x): return x["id"] == "ame") else 1
	for p in dead:
		if n_tab <= 0:
			break
		if not used.has(p):
			objs.append({"ch": "k", "x": p.x, "y": p.y, "name": "ことばの 石板", "note": ""})
			used[p] = true
			n_tab -= 1
	var taken0 := {}
	for o in objs:
		taken0[Vector2i(int(o["x"]), int(o["y"]))] = true
	# 窓の 階（25・50・75・100、そのあとは 100階ごと）：入口の 近くに 塔の 窓
	if is_milestone(f):
		var wp := _spot_near(g, objs, dist, sp, far, 1, 6, true)
		if wp.x >= 0:
			objs.append({"ch": "@", "x": wp.x, "y": wp.y, "name": "塔の 窓", "note": ""})
	# 塔の 住人（番人の いない 3階より 上に ときどき）
	var res_pool: Array = RESIDENTS.filter(func(r): return f >= int(RESIDENT_MIN.get(r, 0)))
	var res_chance: float = 0.45 + minf(0.35, float(f) / 400.0)
	if f >= 3 and not boss_f and not is_milestone(f) and rng.randf() < res_chance:
		var md: int = int(dist[far])
		var rp := _spot_near(g, objs, dist, sp, far, maxi(3, md / 4), maxi(4, md * 3 / 4), true)
		if rp.x >= 0:
			objs.append({"ch": "@", "x": rp.x, "y": rp.y, "name": res_pool[rng.randi_range(0, res_pool.size() - 1)], "note": "住人"})
	# 刻印れんがの ギミック：くずれた れんがの 山・にげる 黄金れんが・刻印の 祭壇
	var dsx: Array = dialects_for(f, sd)
	var n_pile: int = (1 if rng.randf() < 0.5 else 0) + (3 if dsx.any(func(x): return x["id"] == "kouzan") else 0)
	var md2: int = int(dist[far])
	for i in n_pile:
		var pp2 := _spot_near(g, objs, dist, sp, far, 2 + rng.randi_range(0, maxi(1, md2 / 2)), md2, true)
		if pp2.x >= 0:
			objs.append({"ch": "@", "x": pp2.x, "y": pp2.y, "name": "くずれた れんがの 山", "note": ""})
	if f >= 5 and not boss_f and rng.randf() < 0.1:
		var gp := _spot_near(g, objs, dist, sp, far, maxi(3, md2 / 3), md2, true)
		if gp.x >= 0:
			objs.append({"ch": "@", "x": gp.x, "y": gp.y, "name": "まぶしい れんが", "note": ""})
	if f >= 10 and not boss_f and rng.randf() < 0.12:
		var ap := _spot_near(g, objs, dist, sp, far, 2, md2, true)
		if ap.x >= 0:
			objs.append({"ch": "@", "x": ap.x, "y": ap.y, "name": "刻印の 祭壇", "note": ""})
	if f % 5 == 0:
		# 5階ごとに 入口の 近くに 踊り場（全回復）
		var lp := _spot_near(g, objs, dist, sp, far, 2, 10, false)
		if lp.x >= 0:
			objs.append({"ch": "@", "x": lp.x, "y": lp.y, "name": "やすらぎの 踊り場", "note": "全回復"})
	# さいごに 入口から 階段まで、すべての 物に 手が とどくか たしかめる。だめなら 足した 物から 外す
	var guard := 0
	while not _all_reachable(g, objs, sp, far, Vector2i(-1, -1)) and guard < 20:
		guard += 1
		var removed := false
		for i in range(objs.size() - 1, -1, -1):
			if str(objs[i]["ch"]) in ["@", "k", "c"]:
				objs.remove_at(i)
				removed = true
				break
		if not removed:
			break
	var rows: Array = []
	for y in H:
		rows.append("".join(g[y]))
	var area: String = "バベルの塔 %d階" % f
	if str(dia["name"]) != "":
		area += " ―%s―" % dia["name"]
	return {"id": MAP_ID, "area": area, "w": W, "h": H, "rows": rows, "objects": objs}


# 物を 置いても 道が ふさがらない 場所を さがす（入口からの 道のりが lo〜hi）
static func _spot_near(g: Array, objs: Array, dist: Dictionary, sp: Vector2i, far: Vector2i, lo: int, hi: int, room_only: bool) -> Vector2i:
	# 近くに なければ、少しずつ 遠くまで さがす
	var h2: int = hi
	for k in 4:
		var p := _spot_in(g, objs, dist, sp, far, lo, h2)
		if p.x >= 0:
			return p
		h2 = h2 * 2 + 4
	return _spot_in(g, objs, dist, sp, far, 1, 99999)


static func _spot_in(g: Array, objs: Array, dist: Dictionary, sp: Vector2i, far: Vector2i, lo: int, hi: int) -> Vector2i:
	var taken := {}
	for o in objs:
		taken[Vector2i(int(o["x"]), int(o["y"]))] = true
	var cands: Array = []
	for p in dist.keys():
		var dd: int = int(dist[p])
		if dd < lo or dd > hi or taken.has(p) or p == far or p == sp:
			continue
		cands.append(p)
	cands.sort_custom(func(a, b):
		var da: int = int(dist[a])
		var db: int = int(dist[b])
		return da < db or (da == db and (a.x + a.y) < (b.x + b.y)))
	# まず 壁に 小さな くぼみを ほって、そこに 置く（くぼみは 行きどまりなので 道を ふさがない）
	var H: int = g.size()
	var W: int = (g[0] as Array).size()
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for p in cands:
		for d in dirs:
			var t: Vector2i = p + d
			if t.x <= 0 or t.y <= 0 or t.x >= W - 1 or t.y >= H - 1 or g[t.y][t.x] != "#" or taken.has(t):
				continue
			var open_n := 0
			for d2 in dirs:
				if g[t.y + d2.y][t.x + d2.x] != "#":
					open_n += 1
			if open_n == 1:
				g[t.y][t.x] = "."
				return t
	for p in cands:
		if _all_reachable(g, objs, sp, far, p):
			return p
	return Vector2i(-1, -1)


const SOLID_CH := ["@", "c", "k"]


# 入口から 上への 階段へ 行けて、ほかの 物にも ぜんぶ 手が とどくか（番人は たおせば 消えるので 通れる あつかい）
static func _all_reachable(g: Array, objs: Array, sp: Vector2i, far: Vector2i, extra: Vector2i) -> bool:
	var blocked := {}
	for o in objs:
		if str(o["ch"]) in SOLID_CH:
			blocked[Vector2i(int(o["x"]), int(o["y"]))] = true
	if extra.x >= 0:
		blocked[extra] = true
	var H: int = g.size()
	var W: int = (g[0] as Array).size()
	var seen := {sp: true}
	var q: Array = [sp]
	var qi := 0
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while qi < q.size():
		var p: Vector2i = q[qi]
		qi += 1
		for d in dirs:
			var n: Vector2i = p + d
			if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H or seen.has(n) or blocked.has(n) or g[n.y][n.x] == "#":
				continue
			seen[n] = true
			q.append(n)
	if not seen.has(far):
		return false
	var check: Array = objs.map(func(o): return Vector2i(int(o["x"]), int(o["y"])))
	if extra.x >= 0:
		check.append(extra)
	for p in check:
		if blocked.has(p):
			var ok := false
			for d in dirs:
				if seen.has(p + d):
					ok = true
					break
			if not ok:
				return false
		elif not seen.has(p):
			return false
	return true


# --- 出る 敵 -----------------------------------------------------------------
static func encounter_table() -> Array:
	var f := cur_floor()
	var key := "%d:%d" % [f, int(Game.get_flag("babel_seed", 1))]
	if key == _enc_key:
		return _enc
	var pool: Array = []
	for e in Data.enemies_list:
		var tags: Array = e.get("tags", [])
		var eid: String = str(e.get("id", ""))
		if tags.has("boss") or tags.has("no_zukan") or tags.has("babel") or tags.has("optional"):
			continue
		if int(e.get("hp", 0)) > 450 or int(e.get("atk", 0)) <= 1:
			continue
		pool.append(eid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/enc" % key)
	var table: Array = []
	var max_n: int = 1 + mini(f / 6, 2)
	var juunin: bool = has_dialect("juunin")
	if has_dialect("kobito"):
		max_n += 2
	for i in 14:
		var grp: Array = []
		var n: int = rng.randi_range(1, max_n)
		for j in n:
			if rng.randf() < 0.4 or juunin:
				grp.append(OWN_ENEMIES[rng.randi_range(0, OWN_ENEMIES.size() - 1)])
			else:
				grp.append(pool[rng.randi_range(0, pool.size() - 1)])
		table.append({"enemies": grp, "weight": 1})
	_enc = table
	_enc_key = key
	return table


# 階に あわせた 強さ：[いのちの 倍率, ほかの 強さの 倍率, ほうびの 倍率, 見かけの レベル]
static func scale_for(ed: Dictionary) -> Array:
	var f := float(cur_floor())
	var is_boss: bool = (ed.get("tags", []) as Array).has("boss")
	var target: float = (10.0 if is_boss else 6.0) + f * 1.1
	var lv: float = maxf(1.0, float(ed.get("lv", 1)))
	var r: float = target / lv
	return [pow(r, 1.2) * mod("enemy_hp"), pow(r, 0.75), maxf(0.4, r) * mod("reward"), int(round(target))]


static func texture_for(ch: String, nm: String) -> String:
	match ch:
		"^": return "res://art/npcs/obj_babel_stairs.png"
		"v": return "res://art/npcs/obj_babel_down.png"
		"k": return "res://art/npcs/obj_babel_tablet.png"
		"c": return ""
		"@":
			if nm == "塔の 窓": return "res://art/npcs/obj_babel_window.png"
			if nm == "くずれた れんがの 山": return "res://art/npcs/obj_brick_pile.png"
			if nm == "まぶしい れんが": return "res://art/npcs/obj_gold_brick.png"
			if nm == "刻印の 祭壇": return "res://art/npcs/obj_brick_altar.png"
			if RESIDENT_ART.has(nm): return "res://art/npcs/%s.png" % RESIDENT_ART[nm]
			return "res://art/npcs/obj_babel_landing.png"
		"B":
			var best_i: int = 9999
			var best_id: String = ""
			for id in BOSS_NAMES:
				var at: int = nm.find(BOSS_NAMES[id])
				if at >= 0 and at < best_i:
					best_i = at
					best_id = id
			if best_id != "":
				return "res://art/enemies/ene_%s.png" % best_id
	return ""


static func visibility_for(ch: String, nm: String, x: int = -1, y: int = -1) -> Array:
	if ch == "@" and (nm == "くずれた れんがの 山" or nm == "まぶしい れんが") and x >= 0:
		var used: Dictionary = Game.get_flag("babel_used_objs", {}) if Game.get_flag("babel_used_objs", {}) is Dictionary else {}
		if used.has("%d:%d:%d:%d" % [cur_floor(), int(Game.get_flag("babel_seed", 1)), x, y]):
			return [false, false]
	if ch == "B":
		var v: bool = not _boss_cleared()
		return [v, v]
	return []


static func _boss_cleared() -> bool:
	return str(Game.get_flag("babel_boss_clear", "")) == "%d:%d" % [cur_floor(), int(Game.get_flag("babel_seed", 1))]


static func chest_opened(x: int, y: int) -> bool:
	var opened: Dictionary = Game.get_flag("babel_chests", {})
	return opened.has("%d:%d:%d:%d" % [cur_floor(), int(Game.get_flag("babel_seed", 1)), x, y])


# --- 入口（はこにわ） ---------------------------------------------------------
func enter_from_hakoniwa() -> void:
	if not is_open():
		return
	if not Game.get_flag("babel_intro"):
		Game.set_flag("babel_intro", true)
		await dlg.play_lines([
			{"type": "stage", "text": "はこにわの すみの 砂が くずれて、下から 焼いた れんがの 階段が あらわれていた"},
			{"type": "stage", "text": "階段は 上へ 上へと つづいている。見あげても、てっぺんは 見えない"},
			{"type": "narration", "text": "むかし 人は、天に とどく 塔を 建てようとして、ことばを ばらばらに された という。\n\nこの 塔は 天に とどかない。\nとどかないまま、いまも 一階ずつ 高く なっている。"},
		])
	var b := best_floor()
	var opts: Array = ["▶ 1階から のぼる"]
	if b >= 2:
		opts.append("▶ とちゅうの 階から（最高 %d階）" % b)
	opts.append("▶ やめる")
	var a: int = await dlg.ask_choice("バベルの塔", "上へ 無限に つづく 塔。のぼった いちばん 高い 階：%d階\n（塔の なかで たおれても、はこにわへ 落ちて もどるだけ）" % b, opts)
	var start_f: int = 1
	if opts[a] == "▶ やめる":
		return
	if b >= 2 and a == 1:
		var picker_script: GDScript = load("res://scripts/ui/babel_floor_picker.gd")
		var pk = picker_script.new()
		pk.max_floor = b
		pk.value = b
		field.add_child(pk)
		start_f = await pk.done
		if is_instance_valid(pk):
			pk.queue_free()
		Game.in_event = false
		Game.state_changed.emit()
		if start_f <= 0:
			return
	# 高く のぼった ことの ある 者は、ことばを 持ちこめる（30階で 1つ、80階で 2つ、150階で 3つ）
	Game.set_flag("babel_words", [])
	var carry: int = (1 if b >= 30 else 0) + (1 if b >= 80 else 0) + (1 if b >= 150 else 0)
	for i in carry:
		await _choose_word("塔の 入口", "まえに のぼった ときの ことばが、口の なかに のこっている。（%d/%d）" % [i + 1, carry], _pick_words(3, "%d/carry/%d/%d" % [randi() % 100000, i, b]), true)
	_go_to_floor(start_f, true, true)


func _go_to_floor(f: int, new_run: bool, keep_words: bool = false) -> void:
	if new_run:
		Game.set_flag("babel_seed", randi() % 1000000 + 1)
		Game.set_flag("babel_run_start", f)
		if not keep_words:
			Game.set_flag("babel_words", [])
	elif mod("climb_heal") > 0.0:
		heal_pct(mod("climb_heal"))
	Game.set_flag("babel_floor", f)
	Game.set_flag("babel_chests", {})
	if f > best_floor():
		Game.set_flag("babel_best", f)
	var md_floor: Dictionary = sync_to_data()
	var sp_floor: Vector2i = spawn_tile_for(md_floor)
	AudioManager.play_se("se_portal")
	Game.change_to_field(MAP_ID, sp_floor)


# --- 塔の なか ----------------------------------------------------------------
func portal(obj: Dictionary, from_touch: bool = false) -> void:
	var ch: String = str(obj.get("ch", ""))
	if ch == "v" and from_touch:
		return  # 塔を おりる 階段は、しらべた ときだけ
	if ch == "^":
		if is_boss_floor(cur_floor()) and not _boss_cleared():
			await dlg.show_message("", "（階段の まえに、なにかが 立ちはだかっている）")
			return
		var nf := cur_floor() + 1
		_go_to_floor(nf, false)
	elif ch == "v":
		var a: int = await dlg.ask_choice("塔を おりる 階段", "塔を おりて はこにわへ もどる？\n（いま %d階。最高記録 %d階。ひろった ことばは 散ってしまう）" % [cur_floor(), best_floor()], ["▶ おりる", "▶ のぼりつづける"])
		if a == 0:
			Game.set_flag("babel_words", [])
			AudioManager.play_se("se_portal")
			Game.change_to_field(ENTRANCE_MAP, RETURN_POS)


func interact(obj: Dictionary) -> bool:
	var ch: String = str(obj.get("ch", ""))
	var x: int = int(obj.get("x", 0))
	var y: int = int(obj.get("y", 0))
	match ch:
		"c":
			await _chest(x, y)
			return true
		"k":
			await _tablet(x, y)
			return true
		"@":
			var nm: String = str(obj.get("name", ""))
			if nm == "塔の 窓":
				await _window()
				return true
			if nm == "くずれた れんがの 山":
				await _pile(x, y)
				return true
			if nm == "まぶしい れんが":
				await _goblin(x, y)
				return true
			if nm == "刻印の 祭壇":
				await _altar()
				return true
			if RESIDENT_ART.has(nm):
				await _resident(nm)
				return true
			StatsCompat.heal_party_full(true)
			AudioManager.play_se("se_heal")
			var la: int = await dlg.ask_choice("やすらぎの 踊り場", "階段の とちゅうに、風の とおる 踊り場が あった。むれの いのちが 全回復した。\nすみに 小さな 窯が ある。", ["▶ 窯を ひらく（刻印れんが）", "▶ 先へ すすむ"])
			if la == 0:
				await open_kiln()
			return true
		"B":
			await _boss(str(obj.get("note", ",".join(boss_ids_for(cur_floor())))))
			return true
		"^", "v":
			await portal(obj)
			return true
	return false


func _chest(x: int, y: int) -> void:
	if chest_opened(x, y):
		await dlg.show_message("", "れんがの つぼは からっぽだ。")
		return
	var opened: Dictionary = (Game.get_flag("babel_chests", {}) as Dictionary).duplicate()
	opened["%d:%d:%d:%d" % [cur_floor(), int(Game.get_flag("babel_seed", 1)), x, y]] = true
	Game.set_flag("babel_chests", opened)
	AudioManager.play_se("se_pot_open")
	field.refresh_object_visibility()
	var f := cur_floor()
	var bm: String = brick_drop(f + 6, 0.3)
	if bm != "":
		await dlg.show_message("", "つぼの 底に れんがが はりついていた。\n" + bm)
	var r := randi() % 100
	if word_n("pierre") > 0:
		r = mini(r, randi() % 100)
	if r < 45:
		var amt: int = 40 + f * 12
		amt = int(round(float(amt) * (1.0 + 0.5 * word_n("pierre"))))
		Game.birobiro += amt
		await dlg.show_message("", "れんがの つぼを あけた。びろびろが %dまい はいっていた！" % amt)
	else:
		var veg: Array = ["i_tomato", "i_nasu", "i_kyuuri", "i_jagaimo", "i_tamanegi"]
		var vid: String = veg[randi() % veg.size()]
		var n: int = 1 + mini(f / 20, 3)
		Game.add_item(vid, n)
		var vname: String = str(Data.items.get(vid, {}).get("name", vid))
		await dlg.show_message("", "れんがの つぼを あけた。%sが %dこ はいっていた！" % [vname, n])


func _boss(note: String) -> void:
	if _boss_cleared():
		return
	var ids: Array = Array(note.split(","))
	var bid: String = str(ids[0])
	var f := cur_floor()
	var sp: String = BOSS_NAMES.get(bid, "？")
	var lines: Array = []
	match bid:
		"b_babel_nimrod":
			lines = [
				{"type": "stage", "text": "弓を もった 大きな 影が、階段の まえに 立っている。影の 足もとには、焼きかけの れんがが 積まれている"},
				{"type": "dialogue", "speaker": sp, "text": "この 塔を 建てはじめたのは わたしだ、と 言われている。\n……わたしは その 言い伝えの 影だ。本人は、もっと 上に いる。"},
				{"type": "dialogue", "speaker": sp, "text": "天を 射ぬく つもりで 積んだ。積むほどに、天は 一階ずつ 遠くなった。"},
			]
		"b_babel_balal":
			lines = [
				{"type": "stage", "text": "いくつもの 口が かさなった かたまりが、いっせいに しゃべっている"},
				{"type": "dialogue", "speaker": sp, "text": "はじめに ことばが――In the beginning――Am Anfang――Au commencement――"},
				{"type": "dialogue", "speaker": sp, "text": "……つうじない。つうじない。つうじないまま、ここまで 積んだ。"},
			]
		"b_babel_ziggurat":
			lines = [
				{"type": "stage", "text": "七段の 小さな 塔が、塔の なかに 建っている。いちばん 上の 段で、火が ゆれている"},
				{"type": "dialogue", "speaker": sp, "text": "わたしは 塔の なかの 塔。一段 のぼるごとに、天は 一段 遠くなる。"},
				{"type": "dialogue", "speaker": sp, "text": "それでも のぼるのか、赤い 胸の 鳥。……籠の 天井は、どの 階から 見ても 同じ 高さだ。"},
			]
		_:
			lines = [
				{"type": "stage", "text": "上の 階から、声だけが 階段を おりてくる"},
				{"type": "dialogue", "speaker": sp, "text": "さあ、くだって、かれらの ことばを みだそう。"},
				{"type": "dialogue", "speaker": sp, "text": "……くだってきたら、おまえが いた。おまえの ことばは、まだ ひとつか。"},
			]
	var r := boss_round(f)
	if r >= 2:
		lines.append({"type": "dialogue", "speaker": sp, "text": "……また 会ったな。わたしは %d度目の わたしだ。\n塔が 高くなるたびに、わたしも 建てなおされる。" % r})
	if ids.size() >= 2:
		var sp2: String = BOSS_NAMES.get(str(ids[1]), "？")
		lines.append({"type": "stage", "text": "階段の 影から、%sも あらわれた。二つの 番人は、たがいの ことばが わからないまま、こちらを 見ている" % sp2})
		lines.append({"type": "dialogue", "speaker": sp2, "text": scramble("ここは わたしの 階だ。……いや、わたしの 階だ。……ことばが 通じない。ならば、いっしょに たたかおう。")})
	await dlg.play_lines(lines)
	var res: Dictionary = await field.start_battle(ids, true, "")
	if res.get("result") == "victory":
		Game.set_flag("babel_boss_clear", "%d:%d" % [f, int(Game.get_flag("babel_seed", 1))])
		Game.set_flag("babel_bosses_beaten", int(Game.get_flag("babel_bosses_beaten", 0)) + 1)
		var amt: int = (300 + f * 40) * ids.size()
		sp = boss_display(f)
		Game.birobiro += amt
		field.refresh_object_visibility()
		await dlg.play_lines([
			{"type": "stage", "text": "%sは れんがの 粉に なって くずれた。上への 階段が あらわれた" % sp},
		])
		await dlg.show_message("", "（%d階の 番人を たおした！ びろびろ %dまい を 手に入れた）" % [f, amt])
		for i in ids.size():
			await dlg.show_message("", brick_drop(f + 8, 1.0, 2))


# 塔の なかで 負けたとき（ゲームオーバーに しない）
func on_defeat() -> void:
	StatsCompat.heal_party_full(true)
	Game.set_flag("babel_words", [])
	var f := cur_floor()
	await dlg.play_lines([
		{"type": "stage", "text": "足を すべらせて、塔の そとへ 落ちた。れんがの 壁が、上へ 上へと 遠ざかっていく"},
		{"type": "narration", "text": "バベルの塔 %d階で たおれた。\n最高記録：%d階\n\nひろった ことばは、落ちる とちゅうで ぜんぶ 散っていった。" % [f, best_floor()]},
	])
	Game.change_to_field(ENTRANCE_MAP, RETURN_POS)


# --- ことば ------------------------------------------------------------------
static func heal_pct(p: float) -> void:
	if p <= 0.0:
		return
	for m in Game.party:
		var st: Dictionary = StatsCompat.get_member_stats(m)
		var mx: int = int(st.get("max_hp", 1))
		if int(m.get("hp", 0)) > 0:
			m["hp"] = mini(mx, int(m["hp"]) + maxi(1, int(round(float(mx) * p))))
	Game.state_changed.emit()


func _pick_words(n: int, seed_s: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_s)
	var pool: Array = WORDS.map(func(w): return w["id"])
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var i: int = rng.randi_range(0, pool.size() - 1)
		out.append(pool[i])
		pool.remove_at(i)
	return out


# ことばを ひとつ えらんで もつ。えらべば true
func _choose_word(speaker: String, prompt: String, cands: Array, allow_skip: bool = true) -> bool:
	var opts: Array = []
	for id in cands:
		var w := word_info(id)
		opts.append("▶ %s（%s・%s）：%s" % [w["w"], w["lang"], w["mean"], w["desc"]])
	if allow_skip:
		opts.append("▶ どれも えらばない")
	var a: int = await dlg.ask_choice(speaker, prompt, opts)
	if a < 0 or a >= cands.size():
		return false
	await add_word(str(cands[a]))
	return true


# ことばを ひとつ ふやす。あたらしい「文」が できたら しらせる
func add_word(id: String) -> void:
	var before := sentences()
	var ws: Array = words().duplicate()
	ws.append(id)
	Game.set_flag("babel_words", ws)
	Game.set_flag("babel_words_total", int(Game.get_flag("babel_words_total", 0)) + 1)
	AudioManager.play_se("se_levelup")
	await dlg.show_message("", "「%s」を おぼえた。\n%s\n（塔を 出るか 落ちると、ことばは 散ってしまう）" % [word_label(id), words_summary()])
	for sid in sentences():
		if not before.has(sid):
			var sn := sentence_info(sid)
			var made: Dictionary = (Game.get_flag("babel_sentences_made", {}) as Dictionary).duplicate()
			made[sid] = true
			Game.set_flag("babel_sentences_made", made)
			AudioManager.play_se("se_weave")
			await dlg.show_message("", "ことばと ことばが つながって、文に なった！\n『%s』――%s" % [sn["name"], sn["desc"]])


func _floor_key() -> String:
	return "%d:%d" % [cur_floor(), int(Game.get_flag("babel_seed", 1))]


func _tablet(x: int, y: int) -> void:
	var f := cur_floor()
	var i: int = (f * 7 + x * 3 + y + int(Game.get_flag("babel_seed", 1))) % FRAGMENTS.size()
	await dlg.show_message("ことばの 石板（%d階）" % f, scramble(FRAGMENTS[i]))
	var tkey: String = "%s:%d:%d" % [_floor_key(), x, y]
	var tr0 = Game.get_flag("babel_tablet_read", {})
	if tr0 is Dictionary and (tr0 as Dictionary).has(tkey):
		await dlg.show_message("", "石板の ことばは、もう 読みとった。\n%s" % words_summary())
		return
	var cands := _pick_words(3, "%s/tablet" % tkey)
	var got: bool = await _choose_word("ことばの 石板", "石板の すみに、知らない ことばが みっつ きざまれている。\nひとつだけ、読みとれそうだ。", cands)
	if got:
		var tr: Dictionary = {}
		var old = Game.get_flag("babel_tablet_read", {})
		if old is Dictionary:
			for k in old:
				if str(k).begins_with(_floor_key() + ":"):
					tr[k] = true
		tr[tkey] = true
		Game.set_flag("babel_tablet_read", tr)


# --- 塔の 窓（25・50・75・100階、そのあと 100階ごと） --------------------------
func _window() -> void:
	var f := cur_floor()
	var lines: Array = []
	match f:
		25:
			lines = ["れんがの 窓から 下を のぞいた。", "はこにわが 見える。指先ほどの 大きさだ。\nあの なかで、ずっと 籠に いた。"]
		50:
			lines = ["窓の 下に、はこにわは もう 見えない。", "かわりに、ひとつぶの 砂が 見える。\n世界ぜんぶが、あの 一粒の なかに ある。……はずだった。"]
		75:
			lines = ["雲の 上に 出た。", "見あげると、空に 細い 線が 何本も 縦に 走っている。\n遠すぎて、それが なにかは まだ わからない。"]
		100:
			lines = ["線は、格子だった。", "空の 天井は、籠の 格子で できていた。\n塔は、格子の すきまを 通れない 太さに なっていた。", "それでも 塔は 一階 高くなる。\nそのたびに、格子も 一階ぶん 遠くなる。"]
		200:
			lines = ["窓の むこうに、もう 一本の 塔が 建っている。", "むこうの 塔の 窓から、赤い 胸の 鳥が こちらを 見ている。\nまばたきを すると、むこうの 鳥も まばたきした。"]
		300:
			lines = ["むこうの 塔の 窓の むこうにも 塔が あり、その 窓の むこうにも……", "塔は、横にも 無限に 建っていた。\nどの 窓にも、赤い 胸の 鳥が いる。"]
		_:
			var more: Array = [
				"窓の 外は、窓の 内と おなじ 高さ だった。",
				"窓の 外で、だれかが れんがを 焼いている。けむりが 下へ のぼっていく。",
				"窓の 外に、みっつの 目が あった。\n……まばたきを したら、もう なかった。",
				"窓の 外には なにも ない。窓わくだけが、上へ つづいている。",
			]
			lines = [more[(f / 100) % more.size()]]
	var pl: Array = []
	for t in lines:
		pl.append({"type": "stage", "text": t})
	await dlg.play_lines(pl)
	var seen: Dictionary = (Game.get_flag("babel_windows", {}) as Dictionary).duplicate()
	if str(seen.get(str(f), "")) == _floor_key():
		return
	seen[str(f)] = _floor_key()
	Game.set_flag("babel_windows", seen)
	await _choose_word("塔の 窓", "窓わくに、風で はこばれてきた ことばが ひっかかっている。", _pick_words(3, "%s/window" % _floor_key()))


# --- 塔の 住人 ----------------------------------------------------------------
func _say(nm: String, t: String) -> void:
	await dlg.show_message(nm, scramble(t))


func _resident(nm: String) -> void:
	var f := cur_floor()
	var done: bool = str(Game.get_flag("babel_npc_done", "")) == _floor_key()
	match nm:
		"ことばの 両替屋":
			if done:
				await _say(nm, "まいど。ことばは 一階に ひとつまで。\n上の 階にも、また べつの わたしが いるよ。")
				return
			var price: int = 60 + f * 15
			await _say(nm, "ことばが 散らされてから、わたしの 商売は 大はんじょう。\nびろびろ %dまいで、ことばを ひとつ 両替するよ。" % price)
			if Game.birobiro < price:
				await _say(nm, "……おや、びろびろが たりないね。\nことばは ただでは 通じないのさ。")
				return
			var cands := _pick_words(2, "%s/shop" % _floor_key())
			var opts: Array = []
			for id in cands:
				var w := word_info(id)
				opts.append("▶ %s（%s）：%s" % [w["w"], w["mean"], w["desc"]])
			opts.append("▶ やめておく")
			var a: int = await dlg.ask_choice(nm, "どっちに する？（びろびろ %dまい）" % price, opts)
			if a < 0 or a >= cands.size():
				await _say(nm, "そう。だまっているのも、ひとつの ことばだね。")
				return
			Game.birobiro -= price
			Game.set_flag("babel_npc_done", _floor_key())
			await _say(nm, "「%s」。いい ひびきだ。" % word_label(cands[a]))
			await add_word(str(cands[a]))
		"通じない 石工":
			var kinds := {}
			for id in words():
				kinds[id] = true
			if kinds.size() < 3:
				var babble: Array = [
					"Ziegel! Ziegel! ……mortier? ……瀝青、pitch, Pech……",
					"Questa scala non finisce mai. ……Нет? ……No? ……いや？",
					"ああ、あんたも 上へ？ ……Upstairs? ……Aufwärts? ……ανω……",
				]
				await _say(nm, babble[(f + Game.step_count) % babble.size()])
				await dlg.show_message("", "（なにを 言っているのか わからない。\n ちがう ことばを みっつ もっていれば、通じるかも しれない）")
				return
			var nxt_boss: int = (f / 10 + 1) * 10
			var target: int = mini(f + 3, nxt_boss)
			await _say(nm, "……おお、通じる！ ひさしぶりに 人と 話した。\nこの 塔の 裏階段を 知ってるんだ。わしらが 積みのこした 階を とばせる。")
			if done or target <= f + 1:
				await _say(nm, "……と 思ったが、すぐ 上に 番人が いる。裏階段は 番人の まえで とぎれてるんだ。")
				return
			var a2: int = await dlg.ask_choice(nm, "裏階段で %d階まで 行くかい？（あいだの 階の つぼや 石板は 見られない）" % target, ["▶ 行く", "▶ 自分の 足で のぼる"])
			if a2 == 0:
				Game.set_flag("babel_npc_done", _floor_key())
				await _say(nm, "れんがの すきまを くぐって、まっすぐ 上だ。")
				_go_to_floor(target, false)
		"名を あげたい 人":
			await _say(nm, "さあ、塔を 建てて、名を あげよう。天まで とどく 名を。\n……あなたも この れんがに 名を きざまないか。")
			if done:
				await _say(nm, "名は 一階に ひとつ。……ほら、もう きざんである。%s。" % Game.hero_name)
				return
			if words().is_empty():
				await _say(nm, "名を きざむには、ことばを ひとつ さしだす ならわしだ。\n……あなたは まだ、ことばを ひとつも もっていない。")
				return
			var a3: int = await dlg.ask_choice(nm, "ことばを ひとつ さしだして、名を れんがに きざむ？\n（ことばは なくなるが、記録に のこり、びろびろ %dまいを もらえる）" % (100 + f * 20), ["▶ きざむ", "▶ やめておく"])
			if a3 != 0:
				await _say(nm, "そうか。名を あげない者は、散らされることも ない。")
				return
			var ws2: Array = words().duplicate()
			var lost: String = str(ws2[randi() % ws2.size()])
			ws2.erase(lost)
			Game.set_flag("babel_words", ws2)
			Game.set_flag("babel_npc_done", _floor_key())
			var names: Array = (Game.get_flag("babel_names", []) as Array).duplicate()
			names.append(f)
			Game.set_flag("babel_names", names)
			var amt: int = 100 + f * 20
			Game.birobiro += amt
			AudioManager.play_se("se_sand_get")
			await dlg.play_lines([
				{"type": "stage", "text": "%sは、れんがに 名を きざんだ。きざむ あいだに「%s」が 口から こぼれて、どこかへ 散っていった" % [Game.hero_name, word_label(lost)]},
			])
			await dlg.show_message("", "（%d階の れんがに 名が のこった。びろびろ %dまい を もらった）\n%s" % [f, amt, words_summary()])
		"おりてくる 人":
			var sd: int = int(Game.get_flag("babel_seed", 1))
			var nd: Dictionary = dialect_for(f + 1, sd)
			var talk: Array = [
				"上から おりてきた。上には なにが あったか？ ……塔が あったよ。",
				"てっぺんを 見に 行ったんだ。てっぺんは、いつも 一階 上に あった。",
				"上の 人たちとは ことばが 通じなかった。だから おりてきた。下の 人とも、もう 通じない。",
			]
			await _say(nm, talk[f % talk.size()])
			if is_boss_floor(f + 1):
				await _say(nm, "すぐ 上に、%sが いる。\nわたしは あれの 横を、目を つぶって とおってきた。" % BOSS_NAMES[boss_for(f + 1)])
			elif str(nd["name"]) != "":
				await _say(nm, "すぐ 上は「%s」だよ。\n%s" % [nd["name"], nd["desc"]])
			else:
				await _say(nm, "すぐ 上は、なんの へんてつも ない 階だ。それが いちばん こわい。")
		"塔の 郵便配達":
			if done:
				await _say(nm, "配達は 一階に 一通。つぎの 手紙は、もっと 上で わたすよ。")
				return
			Game.set_flag("babel_npc_done", _floor_key())
			var past_best: int = best_floor()
			var names_n: int = (Game.get_flag("babel_names", []) as Array).size()
			await _say(nm, "%sさんに 手紙です。差出人は……%sさん。\n消印は「バベルの塔 %d階」に なっています。" % [Game.hero_name, Game.hero_name, maxi(1, past_best - (f % 7) - 1)])
			var letters: Array = [
				"『いまの わたしへ。上は どうですか。こちらは まだ、れんがの 色が 赤いです』",
				"『この 手紙が とどくころ、わたしは もっと 上に いるか、もう 落ちています。どちらでも、ことばは 散ります』",
				"『名を %d回 きざみました。どの 名も、もう 読めません』" % names_n,
				"『窓から 下を 見ないこと。見ると、のぼった 理由を わすれます』",
				"『返事は いりません。返事を 書く ことばは、ここでは 通じないから』",
			]
			await dlg.play_lines([{"type": "stage", "text": letters[(f + names_n) % letters.size()]}])
			await _choose_word(nm, "封筒の なかに、ことばが ふたつ はいっていた。", _pick_words(2, "%s/letter" % _floor_key()), false)
		"翻訳者の 亡霊":
			await _say(nm, "わたしは この 塔の ことばを、ぜんぶ 訳そうとした。\n訳しおわる まえに、塔が 一階 高くなった。それを 千回 くりかえした。")
			if done:
				await _say(nm, "訳は 一階に 一度きり。……訳しすぎると、もとの ことばが 消えてしまう。")
				return
			if words().is_empty():
				await _say(nm, "あなたは まだ ことばを もっていない。訳すものが ない。……うらやましい。")
				return
			var held: Array = []
			for id in words():
				if not held.has(id):
					held.append(id)
			var opts5: Array = held.map(func(id): return "▶ %s を 訳してもらう" % word_label(id))
			opts5.append("▶ やめておく")
			var a5: int = await dlg.ask_choice(nm, "どの ことばを、ほかの ことばに 訳そうか。\n（訳した ことばは、べつの ことばに かわる。なにに なるかは 選べる）", opts5)
			if a5 < 0 or a5 >= held.size():
				return
			var from_id: String = str(held[a5])
			var cands5: Array = _pick_words(4, "%s/trans" % _floor_key()).filter(func(x): return x != from_id).slice(0, 3)
			var opts6: Array = cands5.map(func(id): return "▶ %s：%s" % [word_label(id), word_info(id)["desc"]])
			var a6: int = await dlg.ask_choice(nm, "「%s」は、こう 訳せる。" % word_label(from_id), opts6)
			if a6 < 0 or a6 >= cands5.size():
				return
			Game.set_flag("babel_npc_done", _floor_key())
			var ws5: Array = words().duplicate()
			ws5.erase(from_id)
			Game.set_flag("babel_words", ws5)
			Game.set_flag("babel_words_total", maxi(0, int(Game.get_flag("babel_words_total", 0)) - 1))
			await _say(nm, "……訳した。もとの「%s」は、もう どこにも ない。" % word_label(from_id))
			await add_word(str(cands5[a6]))
		"もうひとりの こまどり":
			var won: int = int(Game.get_flag("babel_mirror_won", 0))
			await dlg.play_lines([
				{"type": "stage", "text": "鏡の なかに、青い 胸の こまどりが いる。こちらが 羽を うごかすと、むこうは 反対の 羽を うごかした"},
				{"type": "dialogue", "speaker": nm, "text": scramble("わたしは、ことばが 散らされなかった ほうの あなた。\nずっと 同じ ことばで、ずっと 同じ 籠に いる。")},
			])
			if done:
				await _say(nm, "きょうは もう 鏡の 外には 出ない。……あなたが 上へ 行くなら、わたしも 上へ 行く。")
				return
			var a7: int = await dlg.ask_choice(nm, "鏡の むこうの こまどりと たたかう？\n（むこうも 番人なみに 強い。勝てば ことばと びろびろ）", ["▶ たたかう", "▶ 目を そらす"])
			if a7 != 0:
				await _say(nm, "目を そらしても、鏡は あなたを うつしている。")
				return
			Game.set_flag("babel_npc_done", _floor_key())
			var grp7: Array = [BOSSES[(f / 10) % BOSSES.size()]]
			var res7: Dictionary = await field.start_battle(grp7, true, "")
			if res7.get("result") == "victory":
				Game.set_flag("babel_mirror_won", won + 1)
				var amt7: int = 500 + f * 50
				Game.birobiro += amt7
				await dlg.play_lines([
					{"type": "stage", "text": "鏡に ひびが はいった。ひびの むこうで、青い こまどりは まだ こちらを 見ている"},
					{"type": "dialogue", "speaker": nm, "text": scramble("……あなたの ことばは、ばらばらなのに 強い。\nわたしの ことばを ひとつ、もっていって。")},
				])
				await dlg.show_message("", "（びろびろ %dまい を 手に入れた）" % amt7)
				await dlg.show_message("", brick_drop(f + 12, 1.0, 3))
				await _choose_word(nm, "鏡の ひびから、ことばが みっつ こぼれた。", _pick_words(3, "%s/mirror" % _floor_key()), false)
		"銘彫り":
			await _carver(nm)
		"賭けの れんが職人":
			if done:
				await _say(nm, "賭けは 一階に 一度きり。れんがは もう 焼きなおしだ。")
				return
			await _say(nm, "焼きあがった れんがが みっつ。ひとつには ことば、ひとつには びろびろ、\nひとつには……塔の 者が はいってる。")
			var a4: int = await dlg.ask_choice(nm, "どの れんがを わる？", ["▶ ひだりの れんが", "▶ まんなかの れんが", "▶ みぎの れんが", "▶ わらない"])
			if a4 < 0 or a4 > 2:
				await _say(nm, "賭けない者は、負けない。でも 塔も 高くは ならない。")
				return
			Game.set_flag("babel_npc_done", _floor_key())
			var roll: int = (hash("%s/bet" % _floor_key()) + a4) % 3
			if roll < 0:
				roll += 3
			AudioManager.play_se("se_pot_open")
			if roll == 0:
				await _choose_word(nm, "れんがが われて、なかから ことばが こぼれた。", _pick_words(2, "%s/bet" % _floor_key()), false)
			elif roll == 1:
				var amt2: int = 120 + f * 25
				Game.birobiro += amt2
				await dlg.show_message("", "れんがが われて、びろびろが %dまい こぼれた！" % amt2)
			else:
				await _say(nm, "あーあ。それは 塔の 者の れんがだ。")
				var grp: Array = []
				for i in 3:
					grp.append(OWN_ENEMIES[randi() % OWN_ENEMIES.size()])
				var res: Dictionary = await field.start_battle(grp, false, "")
				if res.get("result") == "victory":
					var amt3: int = 200 + f * 30
					Game.birobiro += amt3
					await _say(nm, "……やるね。かけ金は ちゃんと はらうよ。\n（びろびろ %dまい を もらった）" % amt3)


# --- 戦いの あと（field_controller から 呼ばれる） ------------------------------
static func brick_drop(ilvl: int, chance: float, min_r: int = 0) -> String:
	if has_dialect("kama"):
		chance *= 2.0
	return BRICKS.roll_drop(ilvl, chance, min_r, has_dialect("meinokai"))


func after_victory() -> void:
	heal_pct(mod("post_heal"))
	if bool(Game.get_flag("babel_goblin_fled", false)):
		Game.set_flag("babel_goblin_fled", false)
		return
	# 刻印れんが（ハクスラ）：塔の 戦いの あと ときどき ひろう
	var m: String = brick_drop(cur_floor() + 5, 0.22 + minf(0.15, float(cur_floor()) / 400.0))
	if m != "":
		field.show_toast(m)


func open_kiln() -> void:
	var k: CanvasLayer = load("res://scripts/ui/brick_kiln.gd").new()
	field.add_child(k)
	await k.closed
	if is_instance_valid(k):
		k.queue_free()


func kiln_npc() -> void:
	if not is_open() and not is_babel(Game.map_id):
		return
	if not Game.get_flag("brick_kiln_intro"):
		Game.set_flag("brick_kiln_intro", true)
		await dlg.play_lines([
			{"type": "stage", "text": "塔の 入口の となりで、小さな 窯が 燃えている。窯の なかで、れんがが 文字を うかべては 消している"},
			{"type": "narration", "text": "塔で ひろった「刻印れんが」は、ひとりに ひとつ、概念とは べつに 身に つけられる。\n窯では れんがを きたえたり、能力を みがいたり、いらない れんがを 粉に くだいたり できる。"},
		])
	await open_kiln()


# --- 階に 入ったとき：くらやみ・階段の 方角・方言の しらせ ----------------------
func on_map_built() -> void:
	clear()
	_deco = Node2D.new()
	_deco.draw.connect(_draw_deco)
	field.map_renderer.add_child(_deco)
	_overlay = Node2D.new()
	_overlay.z_index = 50
	_overlay.draw.connect(_draw_overlay)
	field.map_renderer.add_child(_overlay)
	_announce.call_deferred()


func clear() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	if _deco != null and is_instance_valid(_deco):
		_deco.queue_free()
	_deco = null


# 層ごとの 壁の かざり（一度だけ 描く）
func _draw_deco() -> void:
	var st: String = str(stratum_for(cur_floor())["id"])
	if st == "renga":
		return
	var rows: Array = map_data()["rows"]
	var book_cols: Array = [Color(0.55, 0.18, 0.15), Color(0.2, 0.3, 0.5), Color(0.25, 0.4, 0.25), Color(0.6, 0.5, 0.2), Color(0.35, 0.2, 0.4)]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != "#":
				continue
			var px: float = float(x * 16)
			var py: float = float(y * 16)
			var h: int = (x * 31 + y * 17) % 97
			match st:
				"rekisei":
					_deco.draw_rect(Rect2(px, py, 16, 3), Color(0.08, 0.06, 0.06, 0.85))
					for k in 2:
						var dx: float = float((h + k * 7) % 14) + 1.0
						var ln: float = 3.0 + float((h + k * 5) % 9)
						_deco.draw_rect(Rect2(px + dx, py + 3, 1.5, ln), Color(0.08, 0.06, 0.06, 0.8))
				"shoko":
					_deco.draw_rect(Rect2(px, py, 16, 16), Color(0.35, 0.24, 0.14))
					var bx: float = 1.0
					var i := 0
					while bx < 15.0:
						var w: float = 2.0 + float((h + i * 3) % 2)
						var c: Color = book_cols[(h + i) % book_cols.size()]
						var top: float = 2.0 + float((h + i) % 3)
						_deco.draw_rect(Rect2(px + bx, py + top, w, 6.0 - top + 1.0), c)
						_deco.draw_rect(Rect2(px + bx, py + 9.0 + float((h + i * 5) % 2), w, 6.0), book_cols[(h + i + 2) % book_cols.size()])
						bx += w + 0.5
						i += 1
					_deco.draw_rect(Rect2(px, py + 7, 16, 1.5), Color(0.22, 0.14, 0.08))
				"koushi":
					_deco.draw_rect(Rect2(px, py, 16, 16), Color(0.1, 0.1, 0.14, 0.35))
					for bx2 in [3.0, 8.0, 13.0]:
						_deco.draw_rect(Rect2(px + bx2, py, 1.5, 16), Color(0.15, 0.15, 0.2))
						_deco.draw_rect(Rect2(px + bx2 + 0.5, py, 0.5, 16), Color(0.5, 0.5, 0.6))
					_deco.draw_rect(Rect2(px, py + 1, 16, 1.5), Color(0.15, 0.15, 0.2))
				"kagami":
					_deco.draw_rect(Rect2(px, py, 16, 16), Color(0.75, 0.85, 0.95))
					_deco.draw_rect(Rect2(px + 1, py + 1, 14, 14), Color(0.55, 0.68, 0.82))
					_deco.draw_line(Vector2(px + 3 + float(h % 4), py + 3), Vector2(px + 8 + float(h % 4), py + 8), Color(1, 1, 1, 0.8), 1.0)
					if h % 11 == 0:
						_deco.draw_circle(Vector2(px + 8, py + 9), 2.0, Color(0.85, 0.25, 0.2, 0.7))


func process(delta: float) -> void:
	_t += delta
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	var pp: Vector2 = field.player_pos
	var dark: bool = has_dialect("yami")
	var light: int = word_n("hikari")
	if dark and light < 2:
		var r: float = 40.0 + 40.0 * float(light) + sin(_t * 3.0) * 1.5
		for i in 6:
			_overlay.draw_arc(pp, r + float(i) * 4.0 + 2.0, 0.0, TAU, 48, Color(0.03, 0.02, 0.02, 0.16 * float(i + 1)), 4.5)
		_overlay.draw_arc(pp, r + 24.0 + 500.0, 0.0, TAU, 64, Color(0.03, 0.02, 0.02, 0.97), 1000.0)
	if word_n("scala") > 0:
		var md: Dictionary = map_data()
		for o in md["objects"]:
			if o["ch"] == "^":
				var tp := Vector2(float(o["x"]) * 16.0 + 8.0, float(o["y"]) * 16.0 + 8.0)
				var dv: Vector2 = tp - pp
				if dv.length() < 20.0:
					break
				var dn: Vector2 = dv.normalized()
				var c: Vector2 = pp + dn * (16.0 + sin(_t * 4.0) * 2.0) + Vector2(0, 4)
				var side: Vector2 = Vector2(-dn.y, dn.x)
				_overlay.draw_colored_polygon(PackedVector2Array([c + dn * 5.0, c - dn * 3.0 + side * 3.5, c - dn * 3.0 - side * 3.5]), Color(1.0, 0.85, 0.4, 0.85))
				break


func _announce() -> void:
	var key := _floor_key()
	if str(Game.get_flag("babel_announced", "")) == key:
		return
	Game.set_flag("babel_announced", key)
	var d: Dictionary = cur_dialect()
	var f := cur_floor()
	var stt: Dictionary = stratum_for(f)
	var n := 0
	while (Game.in_event or dlg._active) and n < 600:
		await field.get_tree().process_frame
		n += 1
	if not is_babel(Game.map_id) or cur_floor() != f:
		return
	if int(stt["from"]) > 1 and int(Game.get_flag("babel_stratum_seen", 1)) < int(stt["from"]):
		Game.set_flag("babel_stratum_seen", int(stt["from"]))
		AudioManager.play_se("se_map_open")
		await dlg.play_lines([{"type": "stage", "text": "【%s】%s" % [stt["name"], stt["desc"]]}])
	var ds := dialects_for(f, int(Game.get_flag("babel_seed", 1)))
	if ds.size() >= 2:
		var lines2: Array = ds.map(func(x): return "〈%s〉%s" % [x["name"], x["desc"]])
		await dlg.show_message("バベルの塔 %d階" % f, "方言が %dつ まざっている。\n" % ds.size() + "\n".join(lines2))
	elif str(d["name"]) != "":
		await dlg.show_message("バベルの塔 %d階" % f, "〈%s〉\n%s" % [d["name"], d["desc"]])
	elif is_milestone(f):
		await dlg.show_message("バベルの塔 %d階" % f, "この 階には、めずらしく 窓が ある。")



# --- 刻印れんがの ギミック ------------------------------------------------------
func _mark_used(x: int, y: int) -> void:
	var used: Dictionary = (Game.get_flag("babel_used_objs", {}) as Dictionary).duplicate() if Game.get_flag("babel_used_objs", {}) is Dictionary else {}
	var pre: String = "%d:%d:" % [cur_floor(), int(Game.get_flag("babel_seed", 1))]
	for k in used.keys():
		if not str(k).begins_with(pre):
			used.erase(k)
	used[pre + "%d:%d" % [x, y]] = true
	Game.set_flag("babel_used_objs", used)
	field.refresh_object_visibility()


func _pile(x: int, y: int) -> void:
	var f := cur_floor()
	_mark_used(x, y)
	AudioManager.play_se("se_pot_open")
	var d: int = 3 + f / 4 + randi() % 4
	BRICKS.add_dust(d)
	await dlg.show_message("", "くずれた れんがの 山を くだいた。れんがの粉が %d たまった。" % d)
	var m: String = brick_drop(f + 5, 0.25)
	if m != "":
		await dlg.show_message("", "がれきの なかから 一つ、きれいな れんがが 出てきた。\n" + m)


func _goblin(x: int, y: int) -> void:
	var f := cur_floor()
	await dlg.play_lines([
		{"type": "stage", "text": "金色の れんがが、小さな 足で 立ちあがった。目が あうと、にげだす かまえを した"},
	])
	_mark_used(x, y)
	Game.set_flag("babel_goblin_fled", false)
	var res: Dictionary = await field.start_battle(["e_babel_ougon"], false, "")
	if res.get("result") != "victory":
		return
	if bool(Game.get_flag("babel_goblin_fled", false)):
		Game.set_flag("babel_goblin_fled", false)
		await dlg.show_message("", "黄金れんがは、れんがの すきまへ にげこんだ。……金色の 粉だけが のこっていた。（粉+%d）" % (5 + f / 5))
		BRICKS.add_dust(5 + f / 5)
		return
	await dlg.show_message("", "黄金れんがを つかまえた！ なかから 刻印れんがが ころがり出た。")
	await dlg.show_message("", brick_drop(f + 15, 1.0, 3))
	await dlg.show_message("", brick_drop(f + 10, 1.0, 2))


func _altar() -> void:
	await dlg.show_message("刻印の 祭壇", "同じ 星の かずの れんがを 三つ ささげると、ひとつ 上の 星の れんがが ひとつ 焼きあがる。\n（鍵の かかった もの・つけている ものは ささげない）")
	var opts: Array = []
	var rs: Array = []
	for r in range(0, BRICKS.RARITIES.size() - 1):
		var cands: Array = BRICKS.bag().filter(func(b): return int(b["r"]) == r and not bool(b.get("lock", false)) and BRICKS.worn_by(int(b["uid"])) == "")
		if cands.size() >= 3:
			opts.append("▶ %s を 3つ → %s を 1つ（%dこ ある）" % [BRICKS.RARITIES[r]["stars"], BRICKS.RARITIES[r + 1]["stars"], cands.size()])
			rs.append(r)
	if rs.is_empty():
		await dlg.show_message("", "（ささげられる れんがが たりない）")
		return
	opts.append("▶ やめる")
	var a: int = await dlg.ask_choice("刻印の 祭壇", "どれを ささげる？（いちばん つよさの ひくい ものから ささげる）", opts)
	if a < 0 or a >= rs.size():
		return
	var r2: int = int(rs[a])
	var cands2: Array = BRICKS.bag().filter(func(b): return int(b["r"]) == r2 and not bool(b.get("lock", false)) and BRICKS.worn_by(int(b["uid"])) == "")
	cands2.sort_custom(func(p, q): return BRICKS.score(p) < BRICKS.score(q))
	var top_ilvl := 0
	for i in 3:
		top_ilvl = maxi(top_ilvl, int(cands2[i]["ilvl"]))
		var bg: Array = BRICKS.bag().filter(func(b): return int(b["uid"]) != int(cands2[i]["uid"]))
		Game.set_flag("bricks", bg)
	var nb: Dictionary = BRICKS.generate(maxi(top_ilvl, cur_floor() + 5), r2 + 1, BRICKS.find_bonus(), has_dialect("meinokai"))
	nb["r"] = maxi(int(nb["r"]), r2 + 1)
	BRICKS.add_to_bag(nb)
	AudioManager.play_se("se_levelup")
	await dlg.play_lines([{"type": "stage", "text": "三つの れんがが 祭壇の 火に とけて、ひとつに なった"}])
	await dlg.show_message("", "%s「%s」（Lv%d）が 焼きあがった！" % [BRICKS.RARITIES[int(nb["r"])]["stars"], BRICKS.display_name(nb), int(nb["ilvl"])])


func _carver(nm: String) -> void:
	await _say(nm, "れんがに ことばを ほるのが わしの しごとだ。\nつけている れんがを 見せてくれ。銘を ほるか、銘の ことばを ひとつ ほりなおそう。")
	var worn: Array = []
	for m in Game.party:
		var b: Dictionary = BRICKS.worn_brick(str(m["id"]))
		if not b.is_empty():
			worn.append(b)
	if worn.is_empty():
		await _say(nm, "なんだ、れんがを つけていないのか。窯で つけてから また おいで。")
		return
	var opts: Array = worn.map(func(b): return "▶ %s" % BRICKS.display_name(b))
	opts.append("▶ やめる")
	var a: int = await dlg.ask_choice(nm, "どの れんがに ほる？", opts)
	if a < 0 or a >= worn.size():
		return
	var b2: Dictionary = (worn[a] as Dictionary).duplicate(true)
	var cost: int = 20 + int(b2["r"]) * 15
	var aim_cost: int = cost * 3
	var parts := BRICKS.mei_parts(str(b2.get("mei", "")))
	var ops: Array = []
	var acts: Array = []
	if parts.is_empty():
		ops = ["▶ 銘を ほる（粉 %d）" % cost]
		acts = ["new"]
	else:
		ops = ["▶「%s」を ほりなおす（粉 %d）" % [BRICKS.MEI_PRE[parts[0]]["w"], cost], "▶「%s」を ほりなおす（粉 %d）" % [BRICKS.MEI_NOUN[parts[1]]["w"], cost],
			"▶「%s」を のこして 相乗を ねらう（粉 %d）" % [BRICKS.MEI_PRE[parts[0]]["w"], aim_cost], "▶「%s」を のこして 相乗を ねらう（粉 %d）" % [BRICKS.MEI_NOUN[parts[1]]["w"], aim_cost]]
		acts = ["pre", "noun", "aim_keep_pre", "aim_keep_noun"]
	ops.append("▶ やめる")
	var a2: int = await dlg.ask_choice(nm, "いまの 銘：%s\nいまの 粉：%d（相乗を ねらうと、あう ことばが あれば かならず 相乗に なる）" % [("『%s』" % BRICKS.mei_name(str(b2["mei"]))) if not parts.is_empty() else "なし", BRICKS.dust()], ops)
	if a2 < 0 or a2 >= acts.size():
		return
	var act: String = acts[a2]
	var need: int = aim_cost if act.begins_with("aim") else cost
	if BRICKS.dust() < need:
		await _say(nm, "粉が たりないな。いらない れんがを くだいて 持っておいで。")
		return
	BRICKS.add_dust(-need)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	match act:
		"new": b2["mei"] = BRICKS.random_mei(rng, int(b2["r"]))
		"pre": b2["mei"] = BRICKS.reroll_mei_word(rng, str(b2["mei"]), false, false)
		"noun": b2["mei"] = BRICKS.reroll_mei_word(rng, str(b2["mei"]), true, false)
		"aim_keep_pre": b2["mei"] = BRICKS.reroll_mei_word(rng, str(b2["mei"]), true, true)
		"aim_keep_noun": b2["mei"] = BRICKS.reroll_mei_word(rng, str(b2["mei"]), false, true)
	BRICKS._replace(b2)
	AudioManager.play_se("se_weave")
	var lines: Array = BRICKS.mei_lines(str(b2["mei"]))
	await _say(nm, "ほれたぞ。『%s』。%s" % [BRICKS.mei_name(str(b2["mei"])), "……おお、ことばと ことばが ひとつの 力に なった！" if BRICKS.MEI_COMBO.has(str(b2["mei"])) else ("……おお、ことばどうしが 響きあっている。" if BRICKS.mei_resonant(str(b2["mei"])) else "")])
	await dlg.show_message("", "\n".join(lines.slice(1)))
