extends RefCounted

## 『うんめい』（かのうせい → げんじつせい 孵化）・『どらまつるぎー』（衣装・凸）・『れきし』（ログボ・任務）
## すべて Game.settings["gacha"] に永続保存し、SaveManager.save_settings() で即時保存。
## Android v.1.0.2 OTA 環境でも Autoload 変更なしで 100% 動作する。

const PITY_4_LIMIT: int = 10
const PITY_5_LIMIT: int = 90
const MAX_LIMIT_BREAK: int = 5
const MEDAL_COST_STAR4: int = 30
const MEDAL_COST_STAR5: int = 120
const MEDAL_COST_ORB: int = 5

const CHAR_ORDER: Array = ["beni", "rou", "koorogi", "kami"]
const CHAR_NAMES: Dictionary = {
	"beni": "ベニ",
	"rou": "プロレ",
	"koorogi": "なめくじ",
	"kami": "神",
}

const SKINS: Array = [
	# === ★4 スキン（各キャラ6種・計24種） ===
	# --- ベニ ★4 (6種) ---
	{
		"id": "skin_beni_casino", "char": "beni", "star": 4,
		"name": "紅雀のディーラー・ベニ",
		"title": "ルーレッテンブルクの勝負師",
		"tex": "res://art/skins/skin_beni_casino.png",
		"quote": "「零（ゼロ）に 賭けるなら、赤い胸の 翼に おまかせあれ。」",
	},
	{
		"id": "skin_beni_scholar", "char": "beni", "star": 4,
		"name": "古書堂の司書・ベニ",
		"title": "禁書を啄む小さき知性",
		"tex": "res://art/skins/skin_beni_scholar.png",
		"quote": "「どの頁にも、檻の鍵に なる 言葉が 眠っているはずだ。」",
	},
	{
		"id": "skin_beni_pirate", "char": "beni", "star": 4,
		"name": "海賊船長・ベニ",
		"title": "紅の波間を駆ける小翼",
		"tex": "res://art/skins/skin_beni_pirate.png",
		"quote": "「錨を 上げろ！ 檻の 外の 海は ぜんぶ 俺たちの 航路だ！」",
	},
	{
		"id": "skin_beni_chef", "char": "beni", "star": 4,
		"name": "三ツ星料理人・ベニ",
		"title": "空腹な魂を満たす小さな厨房",
		"tex": "res://art/skins/skin_beni_chef.png",
		"quote": "「さあ、ほかほかの 畑野菜スープだ。腹が 減っては 怒りも 歌えんぞ！」",
	},
	{
		"id": "skin_beni_detective", "char": "beni", "star": 4,
		"name": "霧の探偵・ベニ",
		"title": "倫敦の霧に真実を嗅ぎ分ける者",
		"tex": "res://art/skins/skin_beni_detective.png",
		"quote": "「見えぬ 格子にも、かならず 綻びの 手がかりが 残っているものさ。」",
	},
	{
		"id": "skin_beni_kimono", "char": "beni", "star": 4,
		"name": "宵祭り羽織・ベニ",
		"title": "紅提灯を灯す夏夜の鳥",
		"tex": "res://art/skins/skin_beni_kimono.png",
		"quote": "「今夜だけは 難しい ことを 忘れて、打ち上げ花火を 見上げようか。」",
	},
	# --- プロレ ★4 (6種) ---
	{
		"id": "skin_rou_gentleman", "char": "rou", "star": 4,
		"name": "夜会服の貴公子・プロレ",
		"title": "鎖を外した仮面の紳士",
		"tex": "res://art/skins/skin_rou_gentleman.png",
		"quote": "「……柄じゃねえ服だが、たまには 格好つけても バチは 当たるまい。」",
	},
	{
		"id": "skin_rou_gardener", "char": "rou", "star": 4,
		"name": "温室の庭師・プロレ",
		"title": "硝子花に水を注ぐ手",
		"tex": "res://art/skins/skin_rou_gardener.png",
		"quote": "「誰かの ためじゃなく、自分の ために 咲かせる 花も あるんだな。」",
	},
	{
		"id": "skin_rou_blacksmith", "char": "rou", "star": 4,
		"name": "紅蓮の鍛冶師・プロレ",
		"title": "鎖を砕く槌を振るう労働者",
		"tex": "res://art/skins/skin_rou_blacksmith.png",
		"quote": "「鉄は 熱い うちに 打つ。檻の 格子だって、叩けば 自由の 道具に なる！」",
	},
	{
		"id": "skin_rou_sailor", "char": "rou", "star": 4,
		"name": "灯台の船乗り・プロレ",
		"title": "深い霧を照らす真鍮の灯火",
		"tex": "res://art/skins/skin_rou_sailor.png",
		"quote": "「どんな 暗い 河でも、この ランプさえ あれば 岸は 見失わねえ。」",
	},
	{
		"id": "skin_rou_alchemist", "char": "rou", "star": 4,
		"name": "錬金術師・プロレ",
		"title": "鉛の労働を黄金へ変える者",
		"tex": "res://art/skins/skin_rou_alchemist.png",
		"quote": "「汗と 涙を フラスコで 煮詰めたら、案外 きれいな 光が できたぜ。」",
	},
	{
		"id": "skin_rou_painter", "char": "rou", "star": 4,
		"name": "放浪の画家・プロレ",
		"title": "白紙の空に色を塗る旅人",
		"tex": "res://art/skins/skin_rou_painter.png",
		"quote": "「顔が なくたって、俺の 見た 景色くらいは 自分で 描けるさ。」",
	},
	# --- なめくじ ★4 (6種) ---
	{
		"id": "skin_koorogi_violinist", "char": "koorogi", "star": 4,
		"name": "月夜の楽師・なめくじ",
		"title": "四本の弦を這う夜想曲",
		"tex": "res://art/skins/skin_koorogi_violinist.png",
		"quote": "「ちり、ちり……羽音よりも 少しだけ 遠くへ 届く 音色だ。」",
	},
	{
		"id": "skin_koorogi_clockwork", "char": "koorogi", "star": 4,
		"name": "歯車細工の星守・なめくじ",
		"title": "止まった時計を背負う者",
		"tex": "res://art/skins/skin_koorogi_clockwork.png",
		"quote": "「時間が 殻みたいに 重いなら、いっそ 飾りに してしまえば いい。」",
	},
	{
		"id": "skin_koorogi_wizard", "char": "koorogi", "star": 4,
		"name": "星屑の魔導師・なめくじ",
		"title": "とんがり帽子の小さな占星家",
		"tex": "res://art/skins/skin_koorogi_wizard.png",
		"quote": "「ちり、ちり……星に 名前を つけるのも、案外 悪くない 魔法だろ？」",
	},
	{
		"id": "skin_koorogi_samurai", "char": "koorogi", "star": 4,
		"name": "月影の剣豪・なめくじ",
		"title": "三日月兜の静かなる居合",
		"tex": "res://art/skins/skin_koorogi_samurai.png",
		"quote": "「這う 速さは 遅くとも、一太刀の 切れ味だけは 誰にも 譲らぬ。」",
	},
	{
		"id": "skin_koorogi_barista", "char": "koorogi", "star": 4,
		"name": "珈琲館の給仕・なめくじ",
		"title": "苦味と詩句を運ぶ銀の盆",
		"tex": "res://art/skins/skin_koorogi_barista.png",
		"quote": "「いらっしゃい。……塩だけは どうか 卓上に 置かないで くれよ。」",
	},
	{
		"id": "skin_koorogi_king", "char": "koorogi", "star": 4,
		"name": "王冠の小さな王様・なめくじ",
		"title": "誰にも踏まれぬ庭の君主",
		"tex": "res://art/skins/skin_koorogi_king.png",
		"quote": "「殻を 持たない 俺でも、王冠くらいは 似合うだろう？」",
	},
	# --- 神 ★4 (6種) ---
	{
		"id": "skin_kami_priestess", "char": "kami", "star": 4,
		"name": "神殿の星詠み・神",
		"title": "白亜の柱廊に佇む光",
		"tex": "res://art/skins/skin_kami_priestess.png",
		"quote": "「星々の 軌道は すでに 書かれています。……それでも、書き換えて いいのですよ。」",
	},
	{
		"id": "skin_kami_winter", "char": "kami", "star": 4,
		"name": "雪原の旅人・神",
		"title": "砂時計の灯を掲げる外套",
		"tex": "res://art/skins/skin_kami_winter.png",
		"quote": "「冷たい 夜道でも、この 砂時計の 灯りだけは 消えません。」",
	},
	{
		"id": "skin_kami_bride", "char": "kami", "star": 4,
		"name": "硝子の花嫁・神",
		"title": "百合のヴェールを纏う祝福",
		"tex": "res://art/skins/skin_kami_bride.png",
		"quote": "「誰かと 結ばれる 祈りは、どんな 檻よりも 柔らかく 強いのです。」",
	},
	{
		"id": "skin_kami_librarian", "char": "kami", "star": 4,
		"name": "星図の司書・神",
		"title": "失われた詩集を護る書庫番",
		"tex": "res://art/skins/skin_kami_librarian.png",
		"quote": "「忘れられた 物語も、この 棚の なかでは ずっと 息を しています。」",
	},
	{
		"id": "skin_kami_jester", "char": "kami", "star": 4,
		"name": "月面の道化師・神",
		"title": "三日月の鈴を鳴らす戯れ",
		"tex": "res://art/skins/skin_kami_jester.png",
		"quote": "「おごそかな 顔ばかりでは 退屈でしょう？ たまには 笑いましょう。」",
	},
	{
		"id": "skin_kami_kimono", "char": "kami", "star": 4,
		"name": "白無垢の巫女・神",
		"title": "鶴の刺繍と幣を掲げる清め",
		"tex": "res://art/skins/skin_kami_kimono.png",
		"quote": "「あなたの 歩む 道が、穏やかな 朝露で 清められますように。」",
	},

	# === ★5 超希少レジェンドスキン（各キャラ3種・計12種） ===
	# --- ベニ ★5 (3種) ---
	{
		"id": "skin_beni_phoenix", "char": "beni", "star": 5,
		"name": "【極光】檻を砕く不死鳥・ベニ",
		"title": "すべての格子を焼き切る紅翼",
		"tex": "res://art/skins/skin_beni_phoenix.png",
		"quote": "「見えない檻ごと、極光の 羽ばたきで 灰にしてやる！」",
	},
	{
		"id": "skin_beni_seraph", "char": "beni", "star": 5,
		"name": "【熾天】六翼の暁鳥・ベニ",
		"title": "天上の怒りを竪琴に宿す熾天使",
		"tex": "res://art/skins/skin_beni_seraph.png",
		"quote": "「六枚の 翼が ひらく とき、どんな 高い 壁も ただの 影になる！」",
	},
	{
		"id": "skin_beni_emperor", "char": "beni", "star": 5,
		"name": "【紅帝】鳥籠なき空の覇者・ベニ",
		"title": "砕けた黄金籠を戴く紅の皇帝",
		"tex": "res://art/skins/skin_beni_emperor.png",
		"quote": "「壊れた 籠を 冠に 変えてやった。さあ、砂時計を ひっくり返そう！」",
	},
	# --- プロレ ★5 (3種) ---
	{
		"id": "skin_rou_sovereign", "char": "rou", "star": 5,
		"name": "【暁星】自由の革命騎士・プロレ",
		"title": "万国の鎖を断ち切る白紅の旗手",
		"tex": "res://art/skins/skin_rou_sovereign.png",
		"quote": "「俺たちの 暮らしは 誰の 所有物でもない。さあ、夜明けの 旗を 掲げよう！」",
	},
	{
		"id": "skin_rou_babel", "char": "rou", "star": 5,
		"name": "【バベル】煉瓦と星塔の建築王・プロレ",
		"title": "天へ届く言葉の塔を築く設計者",
		"tex": "res://art/skins/skin_rou_babel.png",
		"quote": "「一枚の 煉瓦から、天の 岸辺まで 届く 塔を 組み上げてみせるぜ。」",
	},
	{
		"id": "skin_rou_phantom", "char": "rou", "star": 5,
		"name": "【怪盗】夜霧の銀仮面・プロレ",
		"title": "奪われた明日を盗み返す紳士",
		"tex": "res://art/skins/skin_rou_phantom.png",
		"quote": "「今夜 いただくのは 宝石じゃねえ――お前らが 奪った 自由の 予告状だ。」",
	},
	# --- なめくじ ★5 (3種) ---
	{
		"id": "skin_koorogi_emperor", "char": "koorogi", "star": 5,
		"name": "【星響】銀河楽団の指揮者・なめくじ",
		"title": "星海の五線譜を統べる巨匠",
		"tex": "res://art/skins/skin_koorogi_emperor.png",
		"quote": "「聴こえるかい。世界そのものが、いま 俺たちの 歌に 合わせて 鳴っている。」",
	},
	{
		"id": "skin_koorogi_dragon", "char": "koorogi", "star": 5,
		"name": "【星龍】天の川を泳ぐ光龍・なめくじ",
		"title": "星雲の尾を引いて昇る小さき龍",
		"tex": "res://art/skins/skin_koorogi_dragon.png",
		"quote": "「地面を 這う 虫だって、夜空の 川へ 飛び込めば 龍に なれるのさ。」",
	},
	{
		"id": "skin_koorogi_oracle", "char": "koorogi", "star": 5,
		"name": "【予言】千の詩を紡ぐ賢者・なめくじ",
		"title": "月桂樹と羊皮紙を纏う古の詩聖",
		"tex": "res://art/skins/skin_koorogi_oracle.png",
		"quote": "「ちり、ちり……書かれなかった 詩の 続きを、いま ここで 詠んでやろう。」",
	},
	# --- 神 ★5 (3種) ---
	{
		"id": "skin_kami_celestial", "char": "kami", "star": 5,
		"name": "【創世】星海と砂時計の女神・神",
		"title": "ひと粒の砂に宇宙を宿す者",
		"tex": "res://art/skins/skin_kami_celestial.png",
		"quote": "「あらゆる『かのうせい』が、あなたの 手のひらで『げんじつせい』と なりますように。」",
	},
	{
		"id": "skin_kami_eclipse", "char": "kami", "star": 5,
		"name": "【日蝕】黒金と白月の双神・神",
		"title": "昼と夜を天球儀に抱く皆既の主",
		"tex": "res://art/skins/skin_kami_eclipse.png",
		"quote": "「光が 欠けても、闇が 満ちても――わたしは どちらも 照らし続けます。」",
	},
	{
		"id": "skin_kami_aurora", "char": "kami", "star": 5,
		"name": "【極星】ガラスの空を割る聖女・神",
		"title": "虹色の破片を導く北極星の羅針盤",
		"tex": "res://art/skins/skin_kami_aurora.png",
		"quote": "「割れた ガラスの 空の 向こうにこそ、本当の 風が 吹いているのですよ。」",
	},
]

const STAR3_POOL: Array = [
	{"item_id": "i_tomato", "size": "normal", "qty": 2, "label": "トマト ×2", "quote": "「太陽を 吸い込んだ 真っ赤な実。かじると いのちが 戻る。」"},
	{"item_id": "i_ninjin", "size": "normal", "qty": 2, "label": "にんじん ×2", "quote": "「土の 匂いが 残る 甘いにんじん。旅の 頼もしい 糧。」"},
	{"item_id": "i_kyabetsu", "size": "normal", "qty": 2, "label": "きゃべつ ×2", "quote": "「幾重にも 巻かれた 朝露の葉。仲間の 疲れを やさしく 癒やす。」"},
	{"item_id": "i_kabu", "size": "normal", "qty": 2, "label": "かぶ ×2", "quote": "「ころんと 白い 畑の恵み。やわらかい 甘みが 胸に しみる。」"},
	{"item_id": "i_daikon", "size": "normal", "qty": 1, "label": "だいこん ×1", "quote": "「ずっしり 立派な 大根。ここ一番の 回復に ぴったり。」"},
	{"item_id": "i_kyuuri", "size": "normal", "qty": 2, "label": "きゅうり ×2", "quote": "「みずみずしい 緑の 実。かじると 頭が すっと 澄みわたる。」"},
	{"item_id": "i_tamanegi", "size": "normal", "qty": 2, "label": "たまねぎ ×2", "quote": "「むいても むいても 涙が出る。……それでも 味は 格別だ。」"},
	{"item_id": "i_tomato", "size": "large", "qty": 1, "label": "大トマト ×1", "quote": "「手のひらに 余る 巨大な 赤トマト！ 贅沢な 回復効果。」"},
	{"item_id": "i_kyabetsu", "size": "large", "qty": 1, "label": "大きゃべつ ×1", "quote": "「ずっしり 重い 大きな きゃべつ。みんなの 分まで たっぷりある。」"},
	{"item_id": "i_drop_amber_nectar", "size": "normal", "qty": 1, "label": "琥珀の虫蜜 ×1", "quote": "「黄金色に 透き通る 甘い蜜。古い 記憶の 香りがする。」"},
	{"item_id": "i_drop_crimson_spool", "size": "normal", "qty": 1, "label": "紅糸のボビン ×1", "quote": "「ほどいても 切れない 紅い糸。ほつれた 運命を 縫い直す。」"},
	{"item_id": "i_drop_wax_tear", "size": "normal", "qty": 1, "label": "蜜蝋のしずく ×1", "quote": "「ほのかに 温かい 黄金の蝋涙。暗闇の 道標に なる。」"},
	{"item_id": "i_drop_feather_charm", "size": "normal", "qty": 1, "label": "抜け落ちた銀羽 ×1", "quote": "「月光を 映す 銀色の 羽根のお守り。軽やかな 風を 呼ぶ。」"},
	{"item_id": "i_drop_ember_coal", "size": "normal", "qty": 1, "label": "消えぬ熾火炭 ×1", "quote": "「いつまでも 赤く 息づく 炭火。胸の 怒りを 静かに 温める。」"},
	{"item_id": "i_drop_clover_dew", "size": "normal", "qty": 1, "label": "四葉の朝露 ×1", "quote": "「野の花の 草原で 掬った ひとしずく。小さな 幸運の 証。」"},
	{"item_id": "i_drop_stained_shard", "size": "normal", "qty": 1, "label": "色硝子の祈り片 ×1", "quote": "「七色の 光を 宿す 硝子片。透かして 覗くと 遠い空が 見える。」"},
	{"item_id": "i_drop_thames_mist", "size": "normal", "qty": 1, "label": "テムズの霧小瓶 ×1", "quote": "「灰色の 河霧を 閉じ込めた 小瓶。栓を 抜くと 汽笛が 響く。」"},
	{"item_id": "i_drop_forbidden_seed", "size": "normal", "qty": 1, "label": "知恵林檎の赤種 ×1", "quote": "「禁断の 果実から こぼれた 赤い種。知ってしまった 者の 印。」"},
]

const LOGIN_TABLE: Array = [
	{"day": 1, "orbs": 2, "biro": 100, "item": "", "sand": 0, "label": "かのうせい×2 ＋ 100びろびろ"},
	{"day": 2, "orbs": 3, "biro": 0, "item": "i_tomato:large", "sand": 0, "label": "かのうせい×3 ＋ 大トマト"},
	{"day": 3, "orbs": 4, "biro": 250, "item": "", "sand": 0, "label": "かのうせい×4 ＋ 250びろびろ"},
	{"day": 4, "orbs": 4, "biro": 0, "item": "i_drop_amber_nectar", "sand": 0, "label": "かのうせい×4 ＋ 琥珀の虫蜜"},
	{"day": 5, "orbs": 5, "biro": 0, "item": "", "sand": 1, "label": "かのうせい×5 ＋ すなつぶ×1"},
	{"day": 6, "orbs": 6, "biro": 500, "item": "", "sand": 0, "label": "かのうせい×6 ＋ 500びろびろ"},
	{"day": 7, "orbs": 10, "biro": 0, "item": "i_drop_cage_shard", "sand": 1, "label": "かのうせい×10（10連分！）＋鳥籠の欠片"},
]

const DAILY_MISSIONS: Array = [
	{"id": "d_battle3", "key": "battles", "goal": 3, "orbs": 2, "title": "本日の戦闘に 3回 勝利する"},
	{"id": "d_uta3", "key": "uta_used", "goal": 3, "orbs": 2, "title": "戦闘で「うた」を 3回 奏でる"},
	{"id": "d_rest1", "key": "torinosu_rest", "goal": 1, "orbs": 1, "title": "とりのすで 1回 休む"},
	{"id": "d_gacha1", "key": "gacha_pulls", "goal": 1, "orbs": 1, "title": "『うんめい』で 1回 孵化する"},
]

const ACH_MISSIONS: Array = [
	{"id": "a_pull1", "stat": "total_pulls", "goal": 1, "orbs": 3, "title": "はじめて『うんめい』を紡ぐ"},
	{"id": "a_pull10", "stat": "total_pulls", "goal": 10, "orbs": 5, "title": "累計 10回『うんめい』を紡ぐ"},
	{"id": "a_pull50", "stat": "total_pulls", "goal": 50, "orbs": 10, "title": "累計 50回『うんめい』を紡ぐ"},
	{"id": "a_pull90", "stat": "total_pulls", "goal": 90, "orbs": 15, "title": "累計 90回『うんめい』を紡ぐ（ひつぜんせいの極み）"},
	{"id": "a_skin3", "stat": "owned_skins_count", "goal": 3, "orbs": 5, "title": "衣装を 3種 集める"},
	{"id": "a_skin10", "stat": "owned_skins_count", "goal": 10, "orbs": 10, "title": "衣装を 10種 集める"},
	{"id": "a_skin20", "stat": "owned_skins_count", "goal": 20, "orbs": 15, "title": "衣装を 20種 集める"},
	{"id": "a_skin36", "stat": "owned_skins_count", "goal": 36, "orbs": 30, "title": "全36種の衣装をコンプリート！"},
	{"id": "a_lb1", "stat": "total_lb_count", "goal": 1, "orbs": 3, "title": "運命の重なり（凸）を 1回 達成する"},
	{"id": "a_lb5", "stat": "total_lb_count", "goal": 5, "orbs": 6, "title": "累計 5回 衣装の凸を達成する"},
	{"id": "a_lbmax1", "stat": "max_lb_count", "goal": 1, "orbs": 10, "title": "いずれかの衣装を 完凸（5凸）にする！"},
	{"id": "a_streak3", "stat": "best_streak", "goal": 3, "orbs": 5, "title": "3日連続ログインを達成する"},
	{"id": "a_streak7", "stat": "best_streak", "goal": 7, "orbs": 10, "title": "7日連続ログインを達成する"},
	{"id": "a_battle20", "stat": "total_battles", "goal": 20, "orbs": 5, "title": "通算 20回 戦闘に勝利する"},
	{"id": "a_ult1", "stat": "flag:trial_ult_1_done", "goal": 1, "orbs": 5, "title": "終極の試練Ⅰ『極光の創造主と天秤』を制覇する"},
	{"id": "a_ult2", "stat": "flag:trial_ult_2_done", "goal": 1, "orbs": 8, "title": "終極の試練Ⅱ『狂宴とくだる声』を制覇する"},
	{"id": "a_ult3", "stat": "flag:trial_ult_3_done", "goal": 1, "orbs": 15, "title": "終極の試練Ⅲ『終極の檻・名もなき絶対者』を制覇する"},
]


static func _state() -> Dictionary:
	var raw: Variant = Game.settings.get("gacha", null)
	var st: Dictionary = raw if raw is Dictionary else {}
	if not st.has("orbs"): st["orbs"] = 0
	if not st.has("medals"): st["medals"] = 0
	if not st.has("pity4"): st["pity4"] = 0
	if not st.has("pity5"): st["pity5"] = 0
	if not st.has("total_pulls"): st["total_pulls"] = 0
	if not st.has("total_battles"): st["total_battles"] = 0
	if not st.has("owned_skins") or not (st["owned_skins"] is Dictionary): st["owned_skins"] = {}
	if not st.has("skin_lb") or not (st["skin_lb"] is Dictionary): st["skin_lb"] = {}
	if not st.has("equipped_skins") or not (st["equipped_skins"] is Dictionary):
		st["equipped_skins"] = {"beni": "", "rou": "", "koorogi": "", "kami": ""}
	if not st.has("history") or not (st["history"] is Array): st["history"] = []
	if not st.has("login_last_date"): st["login_last_date"] = ""
	if not st.has("login_streak"): st["login_streak"] = 0
	if not st.has("best_streak"): st["best_streak"] = 0
	if not st.has("login_total"): st["login_total"] = 0
	if not st.has("login_day_idx"): st["login_day_idx"] = 0
	if not st.has("daily_date"): st["daily_date"] = ""
	if not st.has("daily_prog") or not (st["daily_prog"] is Dictionary): st["daily_prog"] = {}
	if not st.has("daily_claimed") or not (st["daily_claimed"] is Dictionary): st["daily_claimed"] = {}
	if not st.has("ach_claimed") or not (st["ach_claimed"] is Dictionary): st["ach_claimed"] = {}
	if not st.has("free_pull_date"): st["free_pull_date"] = ""
	Game.settings["gacha"] = st
	_ensure_daily_fresh(st)
	return st


static func save() -> void:
	if SaveManager != null:
		SaveManager.save_settings()


static func today_str() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]


static func _ymd_to_jdn(ymd: String) -> int:
	var parts: PackedStringArray = ymd.split("-")
	if parts.size() != 3:
		return -1
	var y: int = int(parts[0])
	var m: int = int(parts[1])
	var d: int = int(parts[2])
	var a: int = (14 - m) / 12
	var y2: int = y + 4800 - a
	var m2: int = m + 12 * a - 3
	return d + (153 * m2 + 2) / 5 + 365 * y2 + y2 / 4 - y2 / 100 + y2 / 400 - 32045


static func _ensure_daily_fresh(st: Dictionary) -> void:
	var td: String = today_str()
	if str(st.get("daily_date", "")) != td:
		st["daily_date"] = td
		st["daily_prog"] = {"battles": 0, "uta_used": 0, "torinosu_rest": 0, "gacha_pulls": 0}
		st["daily_claimed"] = {}


# --- Currencies & Counters ---
static func orbs() -> int:
	return maxi(0, int(_state().get("orbs", 0)))


static func add_orbs(delta: int) -> void:
	var st: Dictionary = _state()
	st["orbs"] = maxi(0, int(st.get("orbs", 0)) + delta)
	save()


static func medals() -> int:
	return maxi(0, int(_state().get("medals", 0)))


static func add_medals(delta: int) -> void:
	var st: Dictionary = _state()
	st["medals"] = maxi(0, int(st.get("medals", 0)) + delta)
	save()


static func pity4_remaining() -> int:
	return maxi(1, PITY_4_LIMIT - int(_state().get("pity4", 0)))


static func pity5_remaining() -> int:
	return maxi(1, PITY_5_LIMIT - int(_state().get("pity5", 0)))


static func has_free_pull_today() -> bool:
	return str(_state().get("free_pull_date", "")) != today_str()


# --- Skins ---
static func get_skin_def(skin_id: String) -> Dictionary:
	for s in SKINS:
		if str(s["id"]) == skin_id:
			return s
	return {}


static func skins_for_char(char_id: String) -> Array:
	var out: Array = []
	for s in SKINS:
		if str(s["char"]) == char_id:
			out.append(s)
	return out


static func has_skin(skin_id: String) -> bool:
	var owned: Dictionary = _state().get("owned_skins", {})
	return bool(owned.get(skin_id, false))


static func owned_skin_count() -> int:
	var owned: Dictionary = _state().get("owned_skins", {})
	var n: int = 0
	for s in SKINS:
		if bool(owned.get(str(s["id"]), false)):
			n += 1
	return n


static func equipped_skin_id(char_id: String) -> String:
	var eq: Dictionary = _state().get("equipped_skins", {})
	var sid: String = str(eq.get(char_id, ""))
	if sid != "" and not has_skin(sid):
		return ""
	return sid


static func equip_skin(char_id: String, skin_id: String) -> bool:
	var st: Dictionary = _state()
	var eq: Dictionary = st.get("equipped_skins", {})
	if skin_id == "":
		eq[char_id] = ""
		st["equipped_skins"] = eq
		save()
		return true
	var sd: Dictionary = get_skin_def(skin_id)
	if sd.is_empty() or str(sd["char"]) != char_id or not has_skin(skin_id):
		return false
	eq[char_id] = skin_id
	st["equipped_skins"] = eq
	save()
	return true


const LEFT_FACING_SKINS: Dictionary = {
	"skin_beni_emperor": true,
	"skin_koorogi_barista": true,
	"skin_koorogi_king": true,
	"skin_koorogi_oracle": true,
	"skin_koorogi_emperor": true,
	"skin_koorogi_dragon": true,
}

# Dedicated right-facing side-profile sprites (art/skins/<id>_side.png)
# for skins whose base portrait is front-facing (all Kami & Prole skins).
const DEDICATED_SIDE_SKINS: Dictionary = {
	"skin_kami_aurora": true,
	"skin_kami_bride": true,
	"skin_kami_celestial": true,
	"skin_kami_eclipse": true,
	"skin_kami_jester": true,
	"skin_kami_kimono": true,
	"skin_kami_librarian": true,
	"skin_kami_priestess": true,
	"skin_kami_winter": true,
	"skin_rou_alchemist": true,
	"skin_rou_babel": true,
	"skin_rou_blacksmith": true,
	"skin_rou_gardener": true,
	"skin_rou_gentleman": true,
	"skin_rou_painter": true,
	"skin_rou_phantom": true,
	"skin_rou_sailor": true,
	"skin_rou_sovereign": true,
}


static func skin_tex_path(char_id: String) -> String:
	var sid: String = equipped_skin_id(char_id)
	if sid == "":
		return ""
	var sd: Dictionary = get_skin_def(sid)
	return str(sd.get("tex", ""))


static func skin_dir_info(char_id: String, dir: int) -> Dictionary:
	# dir: 0=down(front), 1=left, 2=right, 3=up(back)
	var sid: String = equipped_skin_id(char_id)
	if sid == "":
		return {}
	return skin_dir_info_for_id(sid, dir)


static func skin_dir_info_for_id(skin_id: String, dir: int) -> Dictionary:
	var sd: Dictionary = get_skin_def(skin_id)
	if sd.is_empty():
		return {}
	var base_tex: String = str(sd.get("tex", ""))
	if base_tex == "":
		return {}
	var stem: String = base_tex.trim_suffix(".png")
	if dir == 0:
		return {"tex": stem + "_front.png", "fallback": base_tex, "flip_h": false}
	if dir == 3:
		return {"tex": stem + "_back.png", "fallback": base_tex, "flip_h": false}
	if bool(DEDICATED_SIDE_SKINS.get(skin_id, false)):
		return {"tex": stem + "_side.png", "fallback": base_tex, "flip_h": dir == 1}
	var nat_left: bool = bool(LEFT_FACING_SKINS.get(skin_id, false))
	var want_flip: bool = (dir == 2) if nat_left else (dir == 1)
	return {"tex": base_tex, "fallback": base_tex, "flip_h": want_flip}


static func equipped_skin_star(char_id: String) -> int:
	var sid: String = equipped_skin_id(char_id)
	if sid == "":
		return 0
	var sd: Dictionary = get_skin_def(sid)
	return int(sd.get("star", 0))


# --- 凸（かさね / 運命の重なり：0凸〜5凸「完凸」） ---
static func skin_lb(skin_id: String) -> int:
	if skin_id == "" or not has_skin(skin_id):
		return 0
	var lbs: Dictionary = _state().get("skin_lb", {})
	return clampi(int(lbs.get(skin_id, 0)), 0, MAX_LIMIT_BREAK)


static func is_skin_max_lb(skin_id: String) -> bool:
	return skin_lb(skin_id) >= MAX_LIMIT_BREAK


static func total_lb_count() -> int:
	var lbs: Dictionary = _state().get("skin_lb", {})
	var sum: int = 0
	for s in SKINS:
		var sid: String = str(s["id"])
		if has_skin(sid):
			sum += clampi(int(lbs.get(sid, 0)), 0, MAX_LIMIT_BREAK)
	return sum


static func max_lb_skin_count() -> int:
	var lbs: Dictionary = _state().get("skin_lb", {})
	var n: int = 0
	for s in SKINS:
		var sid: String = str(s["id"])
		if has_skin(sid) and int(lbs.get(sid, 0)) >= MAX_LIMIT_BREAK:
			n += 1
	return n


static func lb_pips(lv: int) -> String:
	var c: int = clampi(lv, 0, MAX_LIMIT_BREAK)
	if c >= MAX_LIMIT_BREAK:
		return "◆◆◆◆◆ 完凸"
	return "◆".repeat(c) + "◇".repeat(MAX_LIMIT_BREAK - c) + (" (+%d)" % c if c > 0 else "")


static func skin_lb_bonus(skin_id: String) -> Dictionary:
	var sd: Dictionary = get_skin_def(skin_id)
	if sd.is_empty() or not has_skin(skin_id):
		return {"lv": 0, "star": 0, "atk_pct": 0, "def_pct": 0, "crit_add": 0, "regen_pct": 0, "aura": 0}
	var lv: int = skin_lb(skin_id)
	var st_n: int = int(sd.get("star", 4))
	var atk_pct: int = lv * (10 if st_n >= 5 else 7)
	var def_pct: int = lv * (5 if st_n >= 5 else 4)
	var crit_add: int = lv * (4 if st_n >= 5 else 3)
	var regen_pct: int = 0
	if lv >= MAX_LIMIT_BREAK:
		regen_pct = 12 if st_n >= 5 else 8
	elif lv >= 3:
		regen_pct = 6 if st_n >= 5 else 4
	var aura: int = 2 if (lv >= MAX_LIMIT_BREAK and st_n >= 5) else (1 if lv >= MAX_LIMIT_BREAK else 0)
	return {
		"lv": lv, "star": st_n,
		"atk_pct": atk_pct, "def_pct": def_pct,
		"crit_add": crit_add, "regen_pct": regen_pct, "aura": aura,
	}


static func is_lb_buff_enabled() -> bool:
	return bool(Game.settings.get("lb_buff_enabled", true))


static func char_lb_bonus(char_id: String) -> Dictionary:
	var sid: String = equipped_skin_id(char_id)
	var ind: Dictionary = skin_lb_bonus(sid) if sid != "" else {"lv": 0, "star": 0, "atk_pct": 0, "def_pct": 0, "crit_add": 0, "regen_pct": 0, "aura": 0}
	var res_lv: int = total_lb_count()
	if not is_lb_buff_enabled():
		return {
			"lv": int(ind["lv"]),
			"star": int(ind["star"]),
			"atk_mult": 1.0,
			"taken_mult": 1.0,
			"crit_add": 0,
			"regen_pct": 0,
			"aura": int(ind["aura"]),
			"resonance_lv": res_lv,
			"atk_pct": 0,
			"def_pct": 0,
			"buff_disabled": true,
		}
	var res_atk: int = mini(30, res_lv)          # 合計凸数1ごとに全員与ダメ+1%（最大+30%）
	var res_def: float = minf(15.0, float(res_lv) * 0.5)  # 全員被ダメ-0.5%（最大-15%）
	var tot_atk_pct: int = int(ind["atk_pct"]) + res_atk
	var tot_def_pct: float = float(ind["def_pct"]) + res_def
	return {
		"lv": int(ind["lv"]),
		"star": int(ind["star"]),
		"atk_mult": 1.0 + float(tot_atk_pct) / 100.0,
		"taken_mult": maxf(0.45, 1.0 - tot_def_pct / 100.0),
		"crit_add": int(ind["crit_add"]),
		"regen_pct": int(ind["regen_pct"]),
		"aura": int(ind["aura"]),
		"resonance_lv": res_lv,
		"atk_pct": tot_atk_pct,
		"def_pct": int(round(tot_def_pct)),
		"buff_disabled": false,
	}


# --- Login Bonus ---
static func can_claim_login() -> bool:
	return str(_state().get("login_last_date", "")) != today_str()


static func login_info() -> Dictionary:
	var st: Dictionary = _state()
	return {
		"streak": int(st.get("login_streak", 0)),
		"best_streak": int(st.get("best_streak", 0)),
		"total": int(st.get("login_total", 0)),
		"day_idx": int(st.get("login_day_idx", 0)),
		"last_date": str(st.get("login_last_date", "")),
		"can_claim": can_claim_login(),
	}


static func streak_bonus_orbs(streak: int) -> int:
	if streak >= 14:
		return 3
	if streak >= 7:
		return 2
	if streak >= 2:
		return 1
	return 0


static func claim_login_bonus() -> Dictionary:
	var st: Dictionary = _state()
	var td: String = today_str()
	if str(st.get("login_last_date", "")) == td:
		return {"ok": false}
	var last_d: String = str(st.get("login_last_date", ""))
	var streak: int = int(st.get("login_streak", 0))
	if last_d == "":
		streak = 1
	else:
		var diff: int = _ymd_to_jdn(td) - _ymd_to_jdn(last_d)
		if diff == 1:
			streak += 1
		else:
			streak = 1
	var day_idx: int = (int(st.get("login_day_idx", 0)) % 7) + 1
	var row: Dictionary = LOGIN_TABLE[day_idx - 1]
	var base_orbs: int = int(row["orbs"])
	var bonus_orbs: int = streak_bonus_orbs(streak)
	var total_orbs: int = base_orbs + bonus_orbs
	st["login_last_date"] = td
	st["login_streak"] = streak
	st["best_streak"] = maxi(int(st.get("best_streak", 0)), streak)
	st["login_total"] = int(st.get("login_total", 0)) + 1
	st["login_day_idx"] = day_idx
	st["orbs"] = int(st.get("orbs", 0)) + total_orbs

	var biro_gain: int = int(row.get("biro", 0))
	if biro_gain > 0:
		Game.birobiro += biro_gain
	var sand_gain: int = int(row.get("sand", 0))
	if sand_gain > 0:
		Game.unspent_sand_grains += sand_gain
	var item_spec: String = str(row.get("item", ""))
	if item_spec != "":
		if item_spec.contains(":"):
			var sp: PackedStringArray = item_spec.split(":")
			Game.add_item(sp[0], 1, sp[1])
		else:
			Game.add_item(item_spec, 1, "normal")
	Game.state_changed.emit()
	save()
	return {
		"ok": true,
		"day": day_idx,
		"streak": streak,
		"base_orbs": base_orbs,
		"bonus_orbs": bonus_orbs,
		"total_orbs": total_orbs,
		"label": str(row["label"]),
	}


# --- Gacha Pull (『うんめい』：「かのうせい」 → 「げんじつせい」 孵化) ---
static func _pick_from_star(star: int) -> Dictionary:
	var pool: Array = []
	for s in SKINS:
		if int(s["star"]) == star:
			pool.append(s)
	if pool.is_empty():
		return {}
	return pool[randi() % pool.size()]


static func pull(count: int, use_free: bool = false) -> Dictionary:
	var st: Dictionary = _state()
	if use_free:
		if count != 1 or not has_free_pull_today():
			return {"ok": false, "err": "本日の無料『うんめい』は 使用済みです。"}
		st["free_pull_date"] = today_str()
	else:
		if int(st.get("orbs", 0)) < count:
			return {"ok": false, "err": "「かのうせい」が 足りません。（所持：%d個）" % int(st.get("orbs", 0))}
		st["orbs"] = int(st.get("orbs", 0)) - count

	var owned: Dictionary = st.get("owned_skins", {})
	var lbs: Dictionary = st.get("skin_lb", {})
	var hist: Array = st.get("history", [])
	var results: Array = []
	var max_star: int = 3
	var now_d: Dictionary = Time.get_datetime_dict_from_system()
	var ts: String = "%02d/%02d %02d:%02d" % [int(now_d.get("month", 1)), int(now_d.get("day", 1)), int(now_d.get("hour", 0)), int(now_d.get("minute", 0))]

	for _i in range(count):
		var p4: int = int(st.get("pity4", 0)) + 1
		var p5: int = int(st.get("pity5", 0)) + 1
		var star: int = 3
		var by_pity: bool = false
		if p5 >= PITY_5_LIMIT:
			star = 5
			by_pity = true
			p5 = 0
			p4 = 0
		elif randi() % 200 == 0:
			star = 5
			p5 = 0
			p4 = 0
		elif p4 >= PITY_4_LIMIT:
			star = 4
			by_pity = true
			p4 = 0
		elif randi() % 25 == 0:
			star = 4
			p4 = 0
		st["pity4"] = p4
		st["pity5"] = p5
		st["total_pulls"] = int(st.get("total_pulls", 0)) + 1
		max_star = maxi(max_star, star)

		if star >= 4:
			var sk: Dictionary = _pick_from_star(star)
			var sid: String = str(sk["id"])
			var is_dupe: bool = bool(owned.get(sid, false))
			var medal_gain: int = 0
			var orb_refund: int = 0
			var lb_up: bool = false
			var lb_lv: int = int(lbs.get(sid, 0))
			var is_max_lb: bool = false
			if is_dupe:
				if lb_lv < MAX_LIMIT_BREAK:
					lb_lv += 1
					lbs[sid] = lb_lv
					lb_up = true
					is_max_lb = (lb_lv >= MAX_LIMIT_BREAK)
					medal_gain = 20 if star == 5 else 5
					st["medals"] = int(st.get("medals", 0)) + medal_gain
				else:
					# 完凸超過還元：大量のきおくの殻＋かのうせい直接返還！
					medal_gain = 100 if star == 5 else 25
					orb_refund = 5 if star == 5 else 2
					st["medals"] = int(st.get("medals", 0)) + medal_gain
					st["orbs"] = int(st.get("orbs", 0)) + orb_refund
			else:
				owned[sid] = true
				lbs[sid] = 0
				lb_lv = 0
			var entry: Dictionary = {
				"star": star, "type": "skin", "id": sid, "char": str(sk["char"]),
				"name": str(sk["name"]), "title": str(sk["title"]), "tex": str(sk["tex"]),
				"quote": str(sk["quote"]), "dupe": is_dupe, "medals": medal_gain, "pity": by_pity,
				"lb_up": lb_up, "lb_lv": lb_lv, "is_max_lb": is_max_lb, "orb_refund": orb_refund,
			}
			results.append(entry)
			hist.push_front({"r": star, "name": str(sk["name"]), "dupe": is_dupe, "lb_up": lb_up, "lb_lv": lb_lv, "pity": by_pity, "t": ts})
		else:
			var it: Dictionary = STAR3_POOL[randi() % STAR3_POOL.size()]
			var it_id: String = str(it["item_id"])
			Game.add_item(it_id, int(it["qty"]), str(it["size"]))
			var item_tex: String = "res://art/items/item_%s.png" % it_id
			var entry3: Dictionary = {
				"star": 3, "type": "item", "id": it_id,
				"name": str(it["label"]), "title": "げんじつせいの恵み", "tex": item_tex,
				"quote": str(it.get("quote", "「旅の 糧と なる 確かな 現実。」")), "dupe": false, "medals": 0, "pity": false,
				"lb_up": false, "lb_lv": 0, "is_max_lb": false, "orb_refund": 0,
			}
			results.append(entry3)
			hist.push_front({"r": 3, "name": str(it["label"]), "dupe": false, "pity": false, "t": ts})

	st["owned_skins"] = owned
	st["skin_lb"] = lbs
	while hist.size() > 50:
		hist.pop_back()
	st["history"] = hist
	var dprog: Dictionary = st.get("daily_prog", {})
	dprog["gacha_pulls"] = int(dprog.get("gacha_pulls", 0)) + count
	st["daily_prog"] = dprog
	Game.state_changed.emit()
	save()
	return {"ok": true, "results": results, "max_star": max_star}


# --- Exchange Shop (きおくの殻：未所持解放＆凸強化にも対応！) ---
static func exchange_skin(skin_id: String) -> Dictionary:
	var st: Dictionary = _state()
	var sk: Dictionary = get_skin_def(skin_id)
	if sk.is_empty():
		return {"ok": false, "msg": "該当衣装が見つかりません。"}
	var owned: Dictionary = st.get("owned_skins", {})
	var lbs: Dictionary = st.get("skin_lb", {})
	var already: bool = bool(owned.get(skin_id, false))
	var cur_lb: int = int(lbs.get(skin_id, 0))
	if already and cur_lb >= MAX_LIMIT_BREAK:
		return {"ok": false, "msg": "すでに 完凸（5凸 MAX）に達しています。"}
	var cost: int = MEDAL_COST_STAR5 if int(sk["star"]) == 5 else MEDAL_COST_STAR4
	if int(st.get("medals", 0)) < cost:
		return {"ok": false, "msg": "きおくの殻が %d個 必要です。" % cost}
	st["medals"] = int(st.get("medals", 0)) - cost
	if already:
		cur_lb += 1
		lbs[skin_id] = cur_lb
		st["skin_lb"] = lbs
		save()
		var max_note: String = "【✦完凸達成！✦】" if cur_lb >= MAX_LIMIT_BREAK else "（%d凸）" % cur_lb
		return {"ok": true, "msg": "★%d「%s」の 運命が重なった！ %s" % [int(sk["star"]), str(sk["name"]), max_note]}
	owned[skin_id] = true
	lbs[skin_id] = 0
	st["owned_skins"] = owned
	st["skin_lb"] = lbs
	save()
	return {"ok": true, "msg": "★%d「%s」を 交換しました！" % [int(sk["star"]), str(sk["name"])]}


static func exchange_orb() -> Dictionary:
	var st: Dictionary = _state()
	if int(st.get("medals", 0)) < MEDAL_COST_ORB:
		return {"ok": false, "msg": "きおくの殻が %d個 必要です。" % MEDAL_COST_ORB}
	st["medals"] = int(st.get("medals", 0)) - MEDAL_COST_ORB
	st["orbs"] = int(st.get("orbs", 0)) + 1
	save()
	return {"ok": true, "msg": "「かのうせい」を 1個 交換しました！"}


# --- Daily & Achievement Missions ---
static func record_progress(key: String, delta: int = 1) -> void:
	var st: Dictionary = _state()
	var dprog: Dictionary = st.get("daily_prog", {})
	dprog[key] = int(dprog.get(key, 0)) + delta
	st["daily_prog"] = dprog
	if key == "battles":
		st["total_battles"] = int(st.get("total_battles", 0)) + delta
	save()


static func get_mission_entries() -> Array:
	var st: Dictionary = _state()
	var dprog: Dictionary = st.get("daily_prog", {})
	var dclaim: Dictionary = st.get("daily_claimed", {})
	var aclaim: Dictionary = st.get("ach_claimed", {})
	var out: Array = []
	for m in DAILY_MISSIONS:
		var mid: String = str(m["id"])
		var cur: int = int(dprog.get(str(m["key"]), 0))
		var goal: int = int(m["goal"])
		var claimed: bool = bool(dclaim.get(mid, false))
		out.append({
			"kind": "daily", "id": mid, "title": "【デイリー】" + str(m["title"]),
			"cur": mini(cur, goal), "goal": goal, "orbs": int(m["orbs"]),
			"claimed": claimed, "ready": (cur >= goal and not claimed),
		})
	for a in ACH_MISSIONS:
		var aid: String = str(a["id"])
		var stat_k: String = str(a["stat"])
		var cur2: int = 0
		if stat_k == "owned_skins_count":
			cur2 = owned_skin_count()
		elif stat_k == "total_lb_count":
			cur2 = total_lb_count()
		elif stat_k == "max_lb_count":
			cur2 = max_lb_skin_count()
		elif stat_k.begins_with("flag:"):
			cur2 = 1 if bool(Game.get_flag(stat_k.substr(5))) else 0
		else:
			cur2 = int(st.get(stat_k, 0))
		var goal2: int = int(a["goal"])
		var claimed2: bool = bool(aclaim.get(aid, false))
		out.append({
			"kind": "ach", "id": aid, "title": "【実績】" + str(a["title"]),
			"cur": mini(cur2, goal2), "goal": goal2, "orbs": int(a["orbs"]),
			"claimed": claimed2, "ready": (cur2 >= goal2 and not claimed2),
		})
	return out


static func claimable_mission_count() -> int:
	var n: int = 0
	for m in get_mission_entries():
		if bool(m["ready"]):
			n += 1
	return n


static func claim_mission(kind: String, mid: String) -> Dictionary:
	var st: Dictionary = _state()
	for m in get_mission_entries():
		if str(m["kind"]) == kind and str(m["id"]) == mid:
			if not bool(m["ready"]):
				return {"ok": false}
			if kind == "daily":
				var dc: Dictionary = st.get("daily_claimed", {})
				dc[mid] = true
				st["daily_claimed"] = dc
			else:
				var ac: Dictionary = st.get("ach_claimed", {})
				ac[mid] = true
				st["ach_claimed"] = ac
			var gain: int = int(m["orbs"])
			st["orbs"] = int(st.get("orbs", 0)) + gain
			save()
			return {"ok": true, "orbs": gain, "title": str(m["title"])}
	return {"ok": false}


static func claim_all_missions() -> int:
	var total: int = 0
	for m in get_mission_entries():
		if bool(m["ready"]):
			var r: Dictionary = claim_mission(str(m["kind"]), str(m["id"]))
			if bool(r.get("ok", false)):
				total += int(r.get("orbs", 0))
	return total


static func history() -> Array:
	return _state().get("history", [])
