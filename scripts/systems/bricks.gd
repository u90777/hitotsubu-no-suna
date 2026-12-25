extends RefCounted

## ハクスラ要素「刻印れんが」。バベルの塔の 戦い・つぼ・番人から（塔の 外でも たまに）ひろえる。
## 一人に ひとつ「れんが」の わくが あり、概念の 2つの わくとは べつに つけられる。
## れんがには レア度・レベル（ilvl）・ランダムな 能力（1〜6こ、品質 50〜100%）・まれに「銘」が つく。
## 窯（はこにわ・塔の 踊り場）で、そうび／きたえる（+N）／ねりなおす／みがく／くだく ができる。
## 能力の 数値は ilvl に あわせて 上限なく のびる（どこまでも 掘りつづけられる）。
## 保存先は Game.flags：bricks（配列）・brick_uid・brick_worn（なかま→uid）・brick_dust（れんがの粉）など。

const MAX_BAG := 80

const RARITIES := [
	{"name": "ふつう", "adj": "ふつうの ", "stars": "★", "n": 1, "mult": 1.0, "col": Color(0.86, 0.83, 0.78), "dust": 1},
	{"name": "めずらしい", "adj": "めずらしい ", "stars": "★★", "n": 2, "mult": 1.1, "col": Color(0.55, 0.82, 1.0), "dust": 3},
	{"name": "まれ", "adj": "まれな ", "stars": "★★★", "n": 3, "mult": 1.25, "col": Color(1.0, 0.9, 0.42), "dust": 8},
	{"name": "伝説", "adj": "伝説の ", "stars": "★★★★", "n": 4, "mult": 1.45, "col": Color(1.0, 0.62, 0.25), "dust": 20},
	{"name": "神話", "adj": "神話の ", "stars": "★★★★★", "n": 5, "mult": 1.7, "col": Color(1.0, 0.45, 0.62), "dust": 50},
	{"name": "バベル級", "adj": "バベル級の ", "stars": "★★★★★★", "n": 6, "mult": 2.0, "col": Color(0.78, 0.6, 1.0), "dust": 120},
]

# れんがの かたち（base）：[なまえ, おまけ能力, 出はじめる ilvl]
const BASES := [
	["日干しれんが", "hp", 0], ["焼きれんが", "def", 0], ["瀝青れんが", "atk", 0], ["釉薬れんが", "spr", 0],
	["葦まじりの れんが", "spd", 0], ["刻印の れんが", "luk", 0], ["黄金の れんが", "birobiro", 60],
	["格子の れんが", "crit_add", 100], ["鏡の れんが", "evade_add", 200],
]

# 能力：k → [表示名, 形式(pct/int), 基本, ilvlごと, 上限(0=なし)]
const AFFIX := {
	"atk": ["ちから", "pct", 0.03, 0.0015, 0.0],
	"hp": ["いのち", "pct", 0.04, 0.002, 0.0],
	"def": ["まもり", "pct", 0.03, 0.0015, 0.0],
	"spr": ["こころ", "pct", 0.03, 0.0015, 0.0],
	"spd": ["つばさ", "pct", 0.03, 0.0012, 0.0],
	"luk": ["うん", "pct", 0.04, 0.002, 0.0],
	"crit_add": ["会心", "int", 2.0, 0.06, 0.0],
	"evade_add": ["回避", "int", 1.0, 0.04, 0.0],
	"regen_ratio": ["毎ターン 回復", "pct", 0.008, 0.0002, 0.15],
	"uta_mult_add": ["うたの 力", "pct", 0.04, 0.0015, 0.0],
	"el": ["属性の 力", "pct", 0.05, 0.002, 0.0],
	"birobiro": ["びろびろ", "pct", 0.05, 0.002, 0.0],
	"find": ["れんがを 見つける目", "pct", 0.05, 0.002, 0.0],
	"poison_on_hit": ["毒を そえる", "pct", 0.05, 0.001, 0.5],
}
const ELEMENTS := ["heaven", "night", "flower", "sand", "time", "none"]
const EL_NAME := {"heaven": "天", "night": "夜", "flower": "花", "sand": "砂", "time": "刻", "none": "無"}

# 銘（めい）：「〜の」の ことば と ものの ことば を ひとつずつ くみあわせる（例：『海の ばなな』）。
# 「〜の」は ふつうの 力を、ものは 戦いの なかの 特別な 効果を もつ。
# 「〜の」の 性質が ものの 性質と かさなると【共鳴】して 特別な 効果が 強くなり、
# きまった くみあわせ（相乗）では さらに べつの 効果が 生まれる。
const MEI_PRE := {
	"umi": {"w": "海の", "tag": "wave", "eff": {"evade_add": 8}, "desc": "回避+8"},
	"ongaku": {"w": "音楽の", "tag": "sound", "eff": {"uta_mult_add": 0.15}, "desc": "うたの 力+15%"},
	"ikari": {"w": "怒りの", "tag": "rage", "eff": {"atk": 0.15}, "desc": "ちから+15%"},
	"yoru": {"w": "夜の", "tag": "night", "eff": {"element_boost": {"night": 0.25}}, "desc": "夜の 力+25%"},
	"hana": {"w": "花の", "tag": "life", "eff": {"hp": 0.12}, "desc": "いのち+12%"},
	"suna": {"w": "砂の", "tag": "earth", "eff": {"def": 0.15}, "desc": "まもり+15%"},
	"ten": {"w": "天の", "tag": "heaven", "eff": {"element_boost": {"heaven": 0.25}}, "desc": "天の 力+25%"},
	"uso": {"w": "嘘の", "tag": "trick", "eff": {"crit_add": 6, "evade_add": 4}, "desc": "会心+6・回避+4"},
	"netsu": {"w": "熱の", "tag": "fire", "eff": {"atk": 0.08, "crit_add": 4}, "desc": "ちから+8%・会心+4"},
	"chien": {"w": "遅延の", "tag": "time", "eff": {"element_boost": {"time": 0.25}}, "desc": "刻の 力+25%"},
	"okane": {"w": "お金の", "tag": "gold", "eff": {"birobiro_mult": 1.3}, "desc": "びろびろ+30%"},
	"nemuri": {"w": "ねむりの", "tag": "dream", "eff": {"spr": 0.15}, "desc": "こころ+15%"},
	"kaze": {"w": "風の", "tag": "wind", "eff": {"spd": 0.15}, "desc": "つばさ+15%"},
	"koori": {"w": "氷の", "tag": "cold", "eff": {"def": 0.1, "evade_add": 3}, "desc": "まもり+10%・回避+3"},
	"ame": {"w": "雨の", "tag": "wave", "eff": {"hp": 0.08, "def": 0.05}, "desc": "いのち+8%・まもり+5%"},
	"raimei": {"w": "雷鳴の", "tag": "heaven", "eff": {"crit_add": 5, "element_boost": {"heaven": 0.1}}, "desc": "会心+5・天の 力+10%"},
	"hone": {"w": "骨の", "tag": "earth", "eff": {"def": 0.1, "hp": 0.06}, "desc": "まもり+10%・いのち+6%"},
	"ou": {"w": "王の", "tag": "gold", "eff": {"atk": 0.1, "birobiro_mult": 1.15}, "desc": "ちから+10%・びろびろ+15%"},
	"kodomo": {"w": "子どもの", "tag": "life", "eff": {"luk": 0.2}, "desc": "うん+20%"},
	"inori": {"w": "祈りの", "tag": "heaven", "eff": {"spr": 0.12, "hp": 0.05}, "desc": "こころ+12%・いのち+5%"},
	"kyouki": {"w": "狂気の", "tag": "rage", "eff": {"atk": 0.22, "def": -0.08}, "desc": "ちから+22%・まもり-8%"},
	"tori": {"w": "鳥の", "tag": "wind", "eff": {"spd": 0.1, "evade_add": 5}, "desc": "つばさ+10%・回避+5"},
	"kikai": {"w": "機械の", "tag": "time", "eff": {"atk": 0.06, "def": 0.06, "spr": 0.06}, "desc": "ちから・まもり・こころ+6%"},
	"maboroshi": {"w": "幻の", "tag": "dream", "eff": {"evade_add": 6, "crit_add": 3}, "desc": "回避+6・会心+3"},
	"shio": {"w": "塩の", "tag": "earth", "eff": {"def": 0.12, "resist": ["poison"]}, "desc": "まもり+12%・どくに ならない"},
	"hai": {"w": "灰の", "tag": "fire", "eff": {"atk": 0.1, "spr": 0.05}, "desc": "ちから+10%・こころ+5%"},
	"hoshi": {"w": "星の", "tag": "night", "eff": {"luk": 0.15, "crit_add": 4}, "desc": "うん+15%・会心+4"},
	"sakasa": {"w": "さかさの", "tag": "trick", "eff": {"crit_add": 8, "def": -0.05}, "desc": "会心+8・まもり-5%"},
	"chiisana": {"w": "ちいさな", "tag": "life", "eff": {"evade_add": 6, "spd": 0.05}, "desc": "回避+6・つばさ+5%"},
	"ookina": {"w": "おおきな", "tag": "earth", "eff": {"hp": 0.2, "spd": -0.05}, "desc": "いのち+20%・つばさ-5%"},
	"himitsu": {"w": "ひみつの", "tag": "trick", "eff": {"luk": 0.1, "evade_add": 4}, "desc": "うん+10%・回避+4"},
	"saigo": {"w": "さいごの", "tag": "rage", "eff": {"atk": 0.25, "hp": -0.1}, "desc": "ちから+25%・いのち-10%"},
	"hajime": {"w": "はじめの", "tag": "time", "eff": {"start_joy": 1}, "desc": "はじめの よろこびの糸+1"},
	"utahime": {"w": "歌姫の", "tag": "sound", "eff": {"uta_mult_add": 0.2}, "desc": "うたの 力+20%"},
	"sakebi": {"w": "叫びの", "tag": "sound", "eff": {"atk": 0.08, "uta_mult_add": 0.08}, "desc": "ちから+8%・うたの 力+8%"},
	"fuyu": {"w": "冬の", "tag": "cold", "eff": {"def": 0.15}, "desc": "まもり+15%"},
	"natsu": {"w": "夏の", "tag": "fire", "eff": {"atk": 0.12}, "desc": "ちから+12%"},
	"haru": {"w": "春の", "tag": "life", "eff": {"regen_ratio": 0.02}, "desc": "毎ターン いのち 2% もどる"},
	"aki": {"w": "秋の", "tag": "night", "eff": {"spr": 0.1, "luk": 0.08}, "desc": "こころ+10%・うん+8%"},
	"kemono": {"w": "けものの", "tag": "wild", "eff": {"atk": 0.1, "spd": 0.08}, "desc": "ちから+10%・つばさ+8%"},
	"mori": {"w": "森の", "tag": "wild", "eff": {"hp": 0.1, "regen_ratio": 0.01}, "desc": "いのち+10%・毎ターン 1% 回復"},
	"bakuzen": {"w": "ばくぜんとした", "tag": "dream", "eff": {"luk": 0.12, "spr": 0.06}, "desc": "うん+12%・こころ+6%"},
}
# もの：mech は 戦いの なかの 特別な 効果（"mei_" の キー）。scale は 共鳴で 強まる キー
const MEI_NOUN := {
	"banana": {"w": "ばなな", "tags": ["trick", "life", "dream"], "desc": "当てると 15%で 敵が すべって 次の 行動を とばす", "mech": {"mei_slip": 0.15, "mei_slip_n": 1}},
	"kotoba": {"w": "ことば", "tags": ["sound", "trick"], "desc": "当てると 25%で こだま（いたでの 40%を もう一度）", "mech": {"mei_echo": 0.25, "mei_echo_r": 0.4}},
	"ohana": {"w": "お花", "tags": ["life", "wild"], "desc": "毎ターン いのちが 4% もどる", "mech": {"regen_ratio": 0.04}},
	"kane": {"w": "鐘", "tags": ["sound", "heaven"], "desc": "戦いの はじめに よろこびの糸と かなしみの糸 +1", "mech": {"start_joy": 1, "start_woe": 1}},
	"yaiba": {"w": "刃", "tags": ["rage", "fire"], "desc": "会心の いたで +40%", "mech": {"mei_blade": 0.4}},
	"kagami": {"w": "鏡", "tags": ["trick", "wave", "cold"], "desc": "うけた いたでの 25%を はねかえす", "mech": {"mei_reflect": 0.25}},
	"tamago": {"w": "卵", "tags": ["life", "earth", "dream"], "desc": "一度だけ いのち1で たえる", "mech": {"endure_once": true}},
	"inazuma": {"w": "いなずま", "tags": ["heaven", "fire", "rage"], "desc": "当てると 15%で 天の いなずま（いたでの 60%）", "mech": {"mei_bolt": 0.15, "mei_bolt_r": 0.6}},
	"nami": {"w": "波", "tags": ["wave"], "desc": "当てると 25%で ほかの 敵にも いたでの 35%", "mech": {"mei_splash": 0.25, "mei_splash_r": 0.35}},
	"sunadokei": {"w": "砂時計", "tags": ["time", "earth"], "desc": "はじめの 2ターン、うける いたで 半分", "mech": {"mei_hourglass": 2}},
	"kuchibiru": {"w": "くちびる", "tags": ["night", "sound"], "desc": "あたえた いたでの 8%だけ いのちを すう", "mech": {"mei_drain": 0.08}},
	"saifu": {"w": "さいふ", "tags": ["gold"], "desc": "当てると 30%で びろびろを ぬすむ", "mech": {"mei_gold": 0.3}},
	"hane": {"w": "羽根", "tags": ["wind", "dream"], "desc": "当てると 12%で もう一度 うごける", "mech": {"mei_haste": 0.12}},
	"tsurara": {"w": "つらら", "tags": ["cold", "earth"], "desc": "当てると 18%で 敵が こごえて 次の 行動を とばす", "mech": {"mei_slip": 0.18, "mei_slip_n": 1, "mei_slip_msg": "こごえて うごけない"}},
	"hone": {"w": "骨", "tags": ["earth", "night", "wild"], "desc": "敵を たおすと いのちが 15% もどる", "mech": {"mei_kill_heal": 0.15}},
	"oukan": {"w": "王冠", "tags": ["gold", "heaven"], "desc": "敵を たおすと よろこびの糸+1", "mech": {"mei_kill_thread": 1}},
	"namida": {"w": "涙", "tags": ["life", "wave", "night"], "desc": "いのちが 半分 以下の とき いたで +40%", "mech": {"mei_low_hp": 0.4}},
	"kiba": {"w": "牙", "tags": ["rage", "wild"], "desc": "敵の いのちが 3割 以下なら いたで +60%", "mech": {"mei_exec": 0.6}},
	"kinoko": {"w": "毒きのこ", "tags": ["night", "life", "wild"], "desc": "当てると 30%で 敵を どくに する", "mech": {"poison_on_hit": 0.3}},
	"fue": {"w": "笛", "tags": ["sound", "wind"], "desc": "当てると 18%で 敵を こんらんさせる", "mech": {"mei_status": "confuse", "mei_status_c": 0.18}},
	"kamen": {"w": "仮面", "tags": ["trick", "dream"], "desc": "当てると 20%で 敵を おびえさせる", "mech": {"mei_status": "fear", "mei_status_c": 0.2}},
	"makura": {"w": "まくら", "tags": ["dream", "life"], "desc": "当てると 15%で 敵を ねむらせる", "mech": {"mei_status": "sleep", "mei_status_c": 0.15}},
	"tomoshibi": {"w": "灯", "tags": ["fire", "heaven", "life"], "desc": "会心+5・毎ターン いのち 3% もどる", "mech": {"crit_add": 5, "regen_ratio": 0.03}},
	"tokei": {"w": "時計", "tags": ["time", "sound"], "desc": "当てると 15%で もう一度 うごける", "mech": {"mei_haste": 0.15}},
	"tate": {"w": "盾", "tags": ["earth", "cold"], "desc": "戦いの はじめ 3ターン まもり+50%", "mech": {"mei_start_guard": 3}},
	"yari": {"w": "槍", "tags": ["rage", "wind"], "desc": "戦いの はじめに 敵 ぜんいんへ 先制の 一撃", "mech": {"mei_first_strike": 0.8}},
	"yukidaruma": {"w": "雪だるま", "tags": ["cold", "life"], "desc": "うけた いたでの 15%を はねかえす・毎ターン 2% 回復", "mech": {"mei_reflect": 0.15, "regen_ratio": 0.02}},
	"tsuki": {"w": "月", "tags": ["night", "dream"], "desc": "夜の 力+30%・いたでの 5%を すう", "mech": {"element_boost": {"night": 0.3}, "mei_drain": 0.05}},
	"taiyou": {"w": "太陽", "tags": ["heaven", "fire"], "desc": "天の 力+30%・はじめの よろこびの糸+1", "mech": {"element_boost": {"heaven": 0.3}, "start_joy": 1}},
	"ringo": {"w": "りんご", "tags": ["life", "gold", "wild"], "desc": "びろびろ+25%・毎ターン 2% 回復", "mech": {"birobiro_mult": 1.25, "regen_ratio": 0.02}},
	"tegami": {"w": "手紙", "tags": ["time", "sound"], "desc": "当てると 20%で こだま（いたでの 50%）", "mech": {"mei_echo": 0.2, "mei_echo_r": 0.5}},
	"tsuno": {"w": "角", "tags": ["wild", "earth"], "desc": "当てると 25%で ほかの 敵にも いたでの 30%", "mech": {"mei_splash": 0.25, "mei_splash_r": 0.3}},
}
# 共鳴で 強まる キー
const MEI_SCALE := ["mei_slip", "mei_echo", "mei_echo_r", "regen_ratio", "mei_blade", "mei_reflect", "mei_bolt", "mei_bolt_r", "mei_splash", "mei_splash_r", "mei_drain", "mei_gold", "mei_haste", "mei_kill_heal", "mei_low_hp", "mei_exec", "poison_on_hit", "mei_status_c", "mei_first_strike"]
# 相乗：きまった くみあわせで 生まれる 効果
const MEI_COMBO := {
	"ongaku|kotoba": "こだまが こだまを よぶ（何度も つづく）",
	"ikari|yaiba": "さらに 会心+15",
	"hana|ohana": "回復が むれ ぜんいんに とどく",
	"umi|nami": "波が かならず ほかの 敵 ぜんぶに とどく（50%）",
	"uso|kagami": "はねかえしが 2倍・うける いたで -10%",
	"yoru|tamago": "たえた ときに いのちが 全回復する",
	"ten|inazuma": "会心の ときは かならず いなずまが おちる・いなずま 100%",
	"chien|sunadokei": "いたで 半分が 4ターンに のびる",
	"okane|saifu": "当てるたびに かならず びろびろを ぬすむ（3倍）",
	"nemuri|banana": "すべる 確率 35%・2回 とばす",
	"yoru|kuchibiru": "すう 量が 20%に なる",
	"ongaku|kane": "はじめの 糸が +2ずつ に なる",
	"netsu|inazuma": "いなずまが ほかの 敵にも はしる",
	"suna|tamago": "たえた あと 3ターン まもり+50%",
	"koori|tsurara": "こごえが 2回 つづき、こごえた 敵への いたで +30%",
	"ou|oukan": "敵を たおすと よろこびと かなしみの糸 +1",
	"kyouki|kiba": "とどめの いたでが 2倍（+120%）",
	"fuyu|yukidaruma": "はねかえし 40%・うける いたで -15%",
	"tori|hane": "もう一度 うごける 確率 30%",
	"inori|tomoshibi": "回復が むれ ぜんいんに とどく・会心+5",
	"kikai|tokei": "もう一度 うごける 確率 25%・その あと こだま",
	"hoshi|tsuki": "会心の ときは かならず いのちを 15% すう",
	"natsu|taiyou": "天の 力+60%",
	"haru|ringo": "毎ターン 回復が 6%に",
	"ame|namida": "いのちが 半分 以下なら いたで +80%",
	"kaze|yari": "先制の 一撃が 2回",
	"chien|tegami": "こだまが 2回 とどく",
	"aki|kinoko": "どく 60%・どくの 敵への いたで +30%",
	"sakasa|kamen": "おびえ 40%・おびえた 敵への いたで +30%",
	"maboroshi|makura": "ねむり 30%・ねむった 敵への いたで +50%",
	"kemono|tsuno": "角の 一撃が 敵 ぜんぶに とどく",
	"mori|ohana": "毎ターン 回復 6%・いのち+15%",
	"saigo|kiba": "とどめで 敵を たおすと もう一度 うごける",
	"hone|hone": "骨の 骨：たおすと いのち 40% もどる",
	"sakebi|fue": "こんらん 35%・こんらんした 敵への いたで +30%",
	"kodomo|banana": "すべった 敵から びろびろを ひろう",
	"hai|yaiba": "会心の いたで +80%",
	"shio|tsurara": "こごえた 敵は どくにも なる",
}


static func mei_parts(mei: String) -> Array:
	var p: PackedStringArray = mei.split("|")
	if p.size() != 2 or not MEI_PRE.has(p[0]) or not MEI_NOUN.has(p[1]):
		return []
	return [p[0], p[1]]


static func mei_resonant(mei: String) -> bool:
	var pp := mei_parts(mei)
	if pp.is_empty():
		return false
	return (MEI_NOUN[pp[1]]["tags"] as Array).has(MEI_PRE[pp[0]]["tag"])


static func mei_name(mei: String) -> String:
	var pp := mei_parts(mei)
	if pp.is_empty():
		return ""
	return "%s %s" % [MEI_PRE[pp[0]]["w"], MEI_NOUN[pp[1]]["w"]]


static func mei_lines(mei: String) -> Array:
	var pp := mei_parts(mei)
	if pp.is_empty():
		return []
	var out: Array = []
	out.append("銘『%s』" % mei_name(mei) + ("【共鳴】" if mei_resonant(mei) else "") + ("【相乗】" if MEI_COMBO.has(mei) else ""))
	out.append("・%s：%s" % [MEI_PRE[pp[0]]["w"], MEI_PRE[pp[0]]["desc"]])
	out.append("・%s：%s%s" % [MEI_NOUN[pp[1]]["w"], MEI_NOUN[pp[1]]["desc"], "（共鳴で 強まる）" if mei_resonant(mei) else ""])
	if MEI_COMBO.has(mei):
		out.append("・相乗：%s" % MEI_COMBO[mei])
	return out


# 銘の 効果（Game に わたす 形。特別な 効果は "mei_" で はじまる キー）
static func mei_effect(mei: String) -> Dictionary:
	var pp := mei_parts(mei)
	if pp.is_empty():
		return {}
	var e: Dictionary = (MEI_PRE[pp[0]]["eff"] as Dictionary).duplicate(true)
	var mech: Dictionary = (MEI_NOUN[pp[1]]["mech"] as Dictionary).duplicate(true)
	if mei_resonant(mei):
		for k in mech:
			if MEI_SCALE.has(k):
				mech[k] = float(mech[k]) * 1.5
		if mech.has("start_joy"):
			mech["start_joy"] = int(mech["start_joy"]) + 1
		if mech.has("mei_start_guard"):
			mech["mei_start_guard"] = int(mech["mei_start_guard"]) + 1
		if mech.has("mei_hourglass"):
			mech["mei_hourglass"] = int(mech["mei_hourglass"]) + 1
	for k in mech:
		if k == "element_boost":
			var eb: Dictionary = e.get("element_boost", {})
			for el in mech[k]:
				eb[el] = float(eb.get(el, 0.0)) + float(mech[k][el])
			e["element_boost"] = eb
		elif e.has(k) and not (mech[k] is bool) and not (mech[k] is String):
			e[k] = float(e[k]) + float(mech[k]) if k != "birobiro_mult" else float(e[k]) * float(mech[k])
		else:
			e[k] = mech[k]
	match mei:
		"ongaku|kotoba": e["mei_echo_chain"] = true
		"ikari|yaiba": e["crit_add"] = int(e.get("crit_add", 0)) + 15
		"hana|ohana", "inori|tomoshibi":
			e["mei_team_regen"] = float(e.get("regen_ratio", 0.0))
			e["regen_ratio"] = 0.0
			if mei == "inori|tomoshibi":
				e["crit_add"] = int(e.get("crit_add", 0)) + 5
		"umi|nami":
			e["mei_splash"] = maxf(0.5, float(e.get("mei_splash", 0.0)))
			e["mei_splash_all"] = true
		"uso|kagami":
			e["mei_reflect"] = float(e.get("mei_reflect", 0.0)) * 2.0
			e["mei_taken"] = 0.9
		"yoru|tamago": e["mei_full_on_endure"] = true
		"ten|inazuma":
			e["mei_bolt_on_crit"] = true
			e["mei_bolt_r"] = 1.0
		"chien|sunadokei": e["mei_hourglass"] = 4
		"okane|saifu":
			e["mei_gold"] = 1.0
			e["mei_gold_mult"] = 3.0
		"nemuri|banana":
			e["mei_slip"] = 0.35
			e["mei_slip_n"] = 2
		"yoru|kuchibiru": e["mei_drain"] = 0.2
		"ongaku|kane":
			e["start_joy"] = 2
			e["start_woe"] = 2
		"netsu|inazuma": e["mei_bolt_chain"] = true
		"suna|tamago": e["mei_endure_guard"] = true
		"koori|tsurara":
			e["mei_slip_n"] = 2
			e["mei_vs_slip"] = 0.3
		"ou|oukan": e["mei_kill_thread_both"] = true
		"kyouki|kiba": e["mei_exec"] = 1.2
		"fuyu|yukidaruma":
			e["mei_reflect"] = 0.4
			e["mei_taken"] = 0.85
		"tori|hane": e["mei_haste"] = 0.3
		"kikai|tokei":
			e["mei_haste"] = 0.25
			e["mei_echo"] = maxf(0.3, float(e.get("mei_echo", 0.0)))
			e["mei_echo_r"] = 0.4
		"hoshi|tsuki": e["mei_crit_drain"] = 0.15
		"natsu|taiyou":
			var eb2: Dictionary = e.get("element_boost", {})
			eb2["heaven"] = float(eb2.get("heaven", 0.0)) + 0.3
			e["element_boost"] = eb2
		"haru|ringo": e["regen_ratio"] = 0.06
		"ame|namida": e["mei_low_hp"] = 0.8
		"kaze|yari": e["mei_first_strike_n"] = 2
		"chien|tegami":
			e["mei_echo_chain"] = true
		"aki|kinoko":
			e["poison_on_hit"] = 0.6
			e["mei_vs_status"] = {"poison": 0.3}
		"sakasa|kamen":
			e["mei_status_c"] = 0.4
			e["mei_vs_status"] = {"fear": 0.3}
		"maboroshi|makura":
			e["mei_status_c"] = 0.3
			e["mei_vs_status"] = {"sleep": 0.5}
		"kemono|tsuno": e["mei_splash_all"] = true
		"mori|ohana":
			e["regen_ratio"] = 0.06
			e["hp"] = float(e.get("hp", 0.0)) + 0.15
		"saigo|kiba": e["mei_kill_haste"] = true
		"hone|hone": e["mei_kill_heal"] = 0.4
		"sakebi|fue":
			e["mei_status_c"] = 0.35
			e["mei_vs_status"] = {"confuse": 0.3}
		"kodomo|banana": e["mei_slip_gold"] = true
		"hai|yaiba": e["mei_blade"] = 0.8
		"shio|tsurara": e["mei_slip_poison"] = true
	return e


# 銘を きめる。r は れんがの レア度。レア度が 高いほど 相乗・共鳴が 出やすい
static func random_mei(rng: RandomNumberGenerator, r: int) -> String:
	var pk: Array = MEI_PRE.keys()
	var nk: Array = MEI_NOUN.keys()
	var combo_c: float = [0.12, 0.12, 0.15, 0.25, 0.35, 0.6][clampi(r, 0, 5)]
	var res_c: float = [0.3, 0.3, 0.3, 0.35, 0.4, 1.0][clampi(r, 0, 5)]
	var roll: float = rng.randf()
	if roll < combo_c:
		var ck: Array = MEI_COMBO.keys()
		return ck[rng.randi_range(0, ck.size() - 1)]
	var want_res: bool = roll < combo_c + res_c
	for t in 40:
		var m: String = "%s|%s" % [pk[rng.randi_range(0, pk.size() - 1)], nk[rng.randi_range(0, nk.size() - 1)]]
		if mei_resonant(m) == want_res:
			return m
	return "%s|%s" % [pk[rng.randi_range(0, pk.size() - 1)], nk[rng.randi_range(0, nk.size() - 1)]]


# 片方の ことばを のこして もう片方を えらびなおす。aim なら 相乗が あれば かならず 相乗に する
static func reroll_mei_word(rng: RandomNumberGenerator, mei: String, keep_pre: bool, aim: bool) -> String:
	var pp := mei_parts(mei)
	var pk: Array = MEI_PRE.keys()
	var nk: Array = MEI_NOUN.keys()
	var combos: Array = []
	for c in MEI_COMBO:
		var cp: PackedStringArray = str(c).split("|")
		if keep_pre and cp[0] == pp[0] and c != mei:
			combos.append(c)
		elif not keep_pre and cp[1] == pp[1] and c != mei:
			combos.append(c)
	var c_chance: float = 1.0 if aim else 0.3
	if not combos.is_empty() and rng.randf() < c_chance:
		return combos[rng.randi_range(0, combos.size() - 1)]
	if aim:
		# 相乗が ない ときは 共鳴を ねらう
		for t in 40:
			var m: String = ("%s|%s" % [pp[0], nk[rng.randi_range(0, nk.size() - 1)]]) if keep_pre else ("%s|%s" % [pk[rng.randi_range(0, pk.size() - 1)], pp[1]])
			if mei_resonant(m) and m != mei:
				return m
	return ("%s|%s" % [pp[0], nk[rng.randi_range(0, nk.size() - 1)]]) if keep_pre else ("%s|%s" % [pk[rng.randi_range(0, pk.size() - 1)], pp[1]])


static func bag() -> Array:
	var b = Game.get_flag("bricks", [])
	return b if b is Array else []


static func dust() -> int:
	return int(Game.get_flag("brick_dust", 0))


static func add_dust(n: int) -> void:
	Game.set_flag("brick_dust", maxi(0, dust() + n))


static func worn_map() -> Dictionary:
	var w = Game.get_flag("brick_worn", {})
	return w if w is Dictionary else {}


static func find_uid(uid: int) -> Dictionary:
	for b in bag():
		if int(b.get("uid", -1)) == uid:
			return b
	return {}


static func worn_by(uid: int) -> String:
	var w := worn_map()
	for cid in w:
		if int(w[cid]) == uid:
			return str(cid)
	return ""


static func worn_brick(cid: String) -> Dictionary:
	var w := worn_map()
	if not w.has(cid):
		return {}
	return find_uid(int(w[cid]))


# --- 数値 ---------------------------------------------------------------------
static func affix_value(b: Dictionary, a: Dictionary) -> float:
	var k: String = str(a["k"])
	var spec: Array = AFFIX.get(k, ["", "pct", 0.0, 0.0, 0.0])
	var ilvl: float = float(b.get("ilvl", 1))
	var v: float = (float(spec[2]) + float(spec[3]) * ilvl) * float(a.get("roll", 0.75))
	v *= float(RARITIES[int(b.get("r", 0))]["mult"]) * (1.0 + 0.06 * float(b.get("plus", 0)))
	if float(spec[4]) > 0.0:
		v = minf(v, float(spec[4]))
	return v


static func implicit(b: Dictionary) -> Dictionary:
	var base: Array = BASES[int(b.get("base", 0)) % BASES.size()]
	return {"k": base[1], "roll": float(b.get("imp_roll", 0.75)) * 0.5}


static func fmt_affix(b: Dictionary, a: Dictionary, with_q: bool = true) -> String:
	var k: String = str(a["k"])
	var spec: Array = AFFIX.get(k, ["?", "pct", 0, 0, 0])
	var v := affix_value(b, a)
	var label: String = str(spec[0])
	if k == "el":
		label = "%sの 力" % EL_NAME.get(str(a.get("el", "none")), "無")
	var num: String = ("+%.1f%%" % (v * 100.0)) if spec[1] == "pct" else ("+%d" % int(round(v)))
	var q: String = ("（品質 %d%%）" % int(round(float(a.get("roll", 0.75)) * 100.0))) if with_q else ""
	return "%s %s%s" % [label, num, q]


static func display_name(b: Dictionary) -> String:
	var r: Dictionary = RARITIES[int(b.get("r", 0))]
	var nm: String = str(BASES[int(b.get("base", 0)) % BASES.size()][0])
	var plus: int = int(b.get("plus", 0))
	var mei: String = str(b.get("mei", ""))
	var mn: String = mei_name(mei)
	var s: String = ("『%s』" % mn) if mn != "" else ""
	return "%s%s%s%s" % [s, str(r["adj"]) if mn == "" else "", nm, (" +%d" % plus) if plus > 0 else ""]


# くらべるための「つよさ」
static func score(b: Dictionary) -> int:
	var s: float = 0.0
	for a in b.get("aff", []):
		s += float(a.get("roll", 0.75))
	s += float(b.get("imp_roll", 0.75)) * 0.5
	if mei_name(str(b.get("mei", ""))) != "":
		s += 3.0 + (1.5 if mei_resonant(str(b["mei"])) else 0.0) + (2.0 if MEI_COMBO.has(str(b["mei"])) else 0.0)
	var v: float = s * (10.0 + float(b.get("ilvl", 1))) * float(RARITIES[int(b.get("r", 0))]["mult"]) * (1.0 + 0.06 * float(b.get("plus", 0)))
	return int(round(v * 3.0))


# 装備の 効果（Game._apply_single_equip_effect が わかる 形）
static func effect(b: Dictionary) -> Dictionary:
	var e: Dictionary = {"element_boost": {}}
	var lines: Array = (b.get("aff", []) as Array).duplicate()
	lines.append(implicit(b))
	var biro := 1.0
	for a in lines:
		var k: String = str(a["k"])
		var v := affix_value(b, a)
		match k:
			"el":
				var el: String = str(a.get("el", "none"))
				e["element_boost"][el] = float(e["element_boost"].get(el, 0.0)) + v
			"birobiro":
				biro *= 1.0 + v
			"find":
				pass
			"crit_add", "evade_add":
				e[k] = int(e.get(k, 0)) + int(round(v))
			_:
				e[k] = float(e.get(k, 0.0)) + v
	if biro > 1.0:
		e["birobiro_mult"] = biro
	var me: Dictionary = mei_effect(str(b.get("mei", "")))
	for k in me:
		if k == "element_boost":
			for el in me[k]:
				e["element_boost"][el] = float(e["element_boost"].get(el, 0.0)) + float(me[k][el])
		elif k == "birobiro_mult":
			e["birobiro_mult"] = float(e.get("birobiro_mult", 1.0)) * float(me[k])
		elif me[k] is bool or me[k] is Array or me[k] is Dictionary or str(k).begins_with("mei_"):
			e[k] = me[k]
		elif k in ["crit_add", "evade_add", "start_joy", "start_woe"]:
			e[k] = int(e.get(k, 0)) + int(me[k])
		else:
			e[k] = float(e.get(k, 0.0)) + float(me[k])
	return e


static func worn_effect(cid: String) -> Dictionary:
	var b := worn_brick(cid)
	if b.is_empty():
		return {}
	return effect(b)


static func find_bonus() -> float:
	var f := 0.0
	for m in Game.party:
		var b := worn_brick(str(m.get("id", "")))
		if b.is_empty():
			continue
		for a in b.get("aff", []):
			if str(a["k"]) == "find":
				f += affix_value(b, a)
	return f


# --- つくる -------------------------------------------------------------------
static func generate(ilvl: int, min_r: int = 0, findb: float = 0.0, force_mei: bool = false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# 高い 階（ilvl）ほど 高い レア度が 出やすい
	var w: Array = [600.0 / (1.0 + float(ilvl) / 40.0), 280.0, 90.0, 25.0, 5.0, (0.3 + float(ilvl) * 0.008) if ilvl >= 50 else 0.0]
	var luck: float = 1.0 + findb + minf(2.0, float(ilvl) * 0.005)
	for i in range(1, w.size()):
		w[i] = float(w[i]) * pow(luck, float(i))
	var tot := 0.0
	for i in range(min_r, w.size()):
		tot += float(w[i])
	var pick: float = rng.randf() * tot
	var r: int = min_r
	for i in range(min_r, w.size()):
		pick -= float(w[i])
		if pick <= 0.0:
			r = i
			break
	var bases: Array = []
	for i in BASES.size():
		if ilvl >= int(BASES[i][2]):
			bases.append(i)
	var b: Dictionary = {
		"uid": _next_uid(), "base": bases[rng.randi_range(0, bases.size() - 1)], "r": r, "ilvl": ilvl, "plus": 0,
		"aff": [], "imp_roll": rng.randf_range(0.5, 1.0), "mei": "", "lock": false,
	}
	var keys: Array = AFFIX.keys()
	var n: int = int(RARITIES[r]["n"])
	while (b["aff"] as Array).size() < n:
		var a := _rand_affix(rng, b["aff"])
		b["aff"].append(a)
	var mei_chance: float = [0.0, 0.0, 0.08, 0.4, 0.7, 1.0][r]
	if force_mei or rng.randf() < mei_chance:
		b["mei"] = random_mei(rng, r)
	return b


static func _rand_affix(rng: RandomNumberGenerator, have: Array, except_k: String = "") -> Dictionary:
	var keys: Array = AFFIX.keys()
	var used := {}
	for a in have:
		if str(a["k"]) != "el":
			used[str(a["k"])] = true
	for t in 50:
		var k: String = keys[rng.randi_range(0, keys.size() - 1)]
		if used.has(k) or k == except_k:
			continue
		var a: Dictionary = {"k": k, "roll": snappedf(rng.randf_range(0.5, 1.0), 0.01)}
		if k == "el":
			a["el"] = ELEMENTS[rng.randi_range(0, ELEMENTS.size() - 1)]
		return a
	return {"k": "atk", "roll": 0.5}


static func _next_uid() -> int:
	var u: int = int(Game.get_flag("brick_uid", 0)) + 1
	Game.set_flag("brick_uid", u)
	return u


# ふくろに 入れる。いっぱいなら 粉に して 返り値 false
static func add_to_bag(b: Dictionary) -> bool:
	var bg: Array = bag().duplicate()
	Game.set_flag("brick_found_total", int(Game.get_flag("brick_found_total", 0)) + 1)
	var best: int = int(Game.get_flag("brick_best_score", 0))
	if score(b) > best:
		Game.set_flag("brick_best_score", score(b))
	if int(b["r"]) >= 5:
		Game.set_flag("brick_babel_found", int(Game.get_flag("brick_babel_found", 0)) + 1)
	if bg.size() >= MAX_BAG:
		add_dust(int(RARITIES[int(b["r"])]["dust"]))
		return false
	bg.append(b)
	Game.set_flag("bricks", bg)
	return true


# 戦いの あとの ひろいもの。ひろえたら 表示用の 文を 返す（なければ ""）
static func roll_drop(ilvl: int, chance: float, min_r: int = 0, force_mei: bool = false) -> String:
	if randf() >= chance:
		return ""
	var b := generate(maxi(1, ilvl), min_r, find_bonus(), force_mei)
	var ok := add_to_bag(b)
	var r: Dictionary = RARITIES[int(b["r"])]
	if ok:
		return "%s 刻印れんが「%s」（Lv%d）を ひろった！" % [r["stars"], display_name(b), int(b["ilvl"])]
	return "%s 刻印れんがを ひろったが、ふくろが いっぱいで 粉に なった（粉+%d）" % [r["stars"], int(r["dust"])]


# --- 窯での 作業 ----------------------------------------------------------------
static func _replace(b: Dictionary) -> void:
	var bg: Array = bag().duplicate()
	for i in bg.size():
		if int(bg[i].get("uid", -1)) == int(b["uid"]):
			bg[i] = b
	Game.set_flag("bricks", bg)
	var best: int = int(Game.get_flag("brick_best_score", 0))
	if score(b) > best:
		Game.set_flag("brick_best_score", score(b))
	Game.state_changed.emit()


static func equip(cid: String, uid: int) -> void:
	var w: Dictionary = worn_map().duplicate()
	for k in w.keys():
		if int(w[k]) == uid:
			w.erase(k)
	if uid < 0:
		w.erase(cid)
	else:
		w[cid] = uid
	Game.set_flag("brick_worn", w)
	var sc_res: Resource = load("res://scripts/systems/stats_compat.gd")
	for m in Game.party:
		var st: Dictionary = sc_res.call("get_member_stats", m) if sc_res != null else Game.get_member_stats(m)
		m["hp"] = mini(int(m["hp"]), int(st["max_hp"]))
	Game.state_changed.emit()


static func forge_cost(b: Dictionary) -> int:
	var p: int = int(b.get("plus", 0))
	return (p + 1) * (p + 1) * (int(b.get("r", 0)) + 2)


static func forge_chance(b: Dictionary) -> float:
	return maxf(0.25, 1.0 - float(int(b.get("plus", 0))) * 0.07)


# きたえる：成功すれば +1（能力 ぜんぶ +6%）。失敗しても 粉が へるだけ
static func forge(uid: int) -> int:
	var b: Dictionary = find_uid(uid).duplicate(true)
	if b.is_empty():
		return -1
	var c := forge_cost(b)
	if dust() < c:
		return -2
	add_dust(-c)
	if randf() < forge_chance(b):
		b["plus"] = int(b.get("plus", 0)) + 1
		_replace(b)
		return 1
	return 0


static func polish_cost(b: Dictionary) -> int:
	return 3 * (int(b.get("r", 0)) + 1)


static func reroll_cost(b: Dictionary) -> int:
	return 6 * (int(b.get("r", 0)) + 1) + int(b.get("ilvl", 1)) / 5


# みがく：その 能力の 品質だけ ふりなおす（いまより 下がることも ある）
static func polish(uid: int, idx: int) -> int:
	var b: Dictionary = find_uid(uid).duplicate(true)
	if b.is_empty() or idx < 0 or idx >= (b["aff"] as Array).size():
		return -1
	var c := polish_cost(b)
	if dust() < c:
		return -2
	add_dust(-c)
	b["aff"][idx]["roll"] = snappedf(randf_range(0.5, 1.0), 0.01)
	_replace(b)
	return 1


# ねりなおす：その 能力を べつの 能力に かえる
static func reroll(uid: int, idx: int) -> int:
	var b: Dictionary = find_uid(uid).duplicate(true)
	if b.is_empty() or idx < 0 or idx >= (b["aff"] as Array).size():
		return -1
	var c := reroll_cost(b)
	if dust() < c:
		return -2
	add_dust(-c)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var others: Array = (b["aff"] as Array).duplicate()
	var old_k: String = str(others[idx]["k"])
	others.remove_at(idx)
	b["aff"][idx] = _rand_affix(rng, others, old_k)
	_replace(b)
	return 1


static func dismantle(uid: int) -> int:
	var b := find_uid(uid)
	if b.is_empty() or bool(b.get("lock", false)) or worn_by(uid) != "":
		return 0
	var d: int = int(RARITIES[int(b["r"])]["dust"]) * (1 + int(b.get("ilvl", 1)) / 20) + int(b.get("plus", 0)) * 2
	var bg: Array = bag().filter(func(x): return int(x.get("uid", -1)) != uid)
	Game.set_flag("bricks", bg)
	add_dust(d)
	return d


# 鍵の ない、つけていない、まれ より 下の れんがを まとめて くだく
static func dismantle_low() -> Array:
	var n := 0
	var d := 0
	for b in bag().duplicate():
		if int(b["r"]) <= 1 and not bool(b.get("lock", false)) and worn_by(int(b["uid"])) == "":
			d += dismantle(int(b["uid"]))
			n += 1
	return [n, d]


static func toggle_lock(uid: int) -> void:
	var b: Dictionary = find_uid(uid).duplicate(true)
	if b.is_empty():
		return
	b["lock"] = not bool(b.get("lock", false))
	_replace(b)


static func sorted_bag() -> Array:
	var bg: Array = bag().duplicate()
	bg.sort_custom(func(a, b):
		var wa: bool = worn_by(int(a["uid"])) != ""
		var wb: bool = worn_by(int(b["uid"])) != ""
		if wa != wb:
			return wa
		return score(a) > score(b))
	return bg
