extends Node2D
class_name FieldController

## Main exploration controller for all 12 maps (plus m50_hakoniwa_end).
## Manages 8-way movement, followers, chapter gimmicks, object sprites,
## encounters, interactions, battle overlay, menu overlay, and HUD.

const TILE = 16
const UbusunaEvents = preload("res://scripts/events/ubusuna_events.gd")
const ThamesEvents = preload("res://scripts/events/thames_events.gd")
const GenzaiEvents = preload("res://scripts/events/genzai_events.gd")
const NeitherEvents = preload("res://scripts/events/neither_events.gd")
const KaraEvents = preload("res://scripts/events/kara_events.gd")
const KasouEvents = preload("res://scripts/events/kasou_events.gd")
const BabelEvents = preload("res://scripts/events/babel_events.gd")
const CasinoEvents = preload("res://scripts/events/casino_events.gd")
const KitachousenEvents = preload("res://scripts/events/kitachousen_events.gd")
const TexLoader = preload("res://scripts/systems/tex_loader.gd")
const BRICKS = preload("res://scripts/systems/bricks.gd")
const StatsCompat = preload("res://scripts/systems/stats_compat.gd")
const GachaSystem = preload("res://scripts/systems/gacha_system.gd")

# 住人・置き物の専用の絵（名前にふくまれる語 → 絵）。上から順に見るので、くわしい語を先に書く。
const OWN_NPC_ART: Array = [
	["アポローンを名乗るゴリラ", "npc_gorilla_apollon"], ["たばこの吸い殻", "npc_cigarette_butt"], ["概念としての中華", "npc_chuuka_concept"], ["羽の生えた鶏", "npc_winged_chicken"],
	["眠る魂たち", "npc_sleeping_souls"], ["眠る魂", "npc_sleeping_soul"], ["消えかけの星座", "npc_fading_constellation"],
	["鐘撞き鳥", "npc_bell_bird"], ["カモメ", "npc_gull"], ["格子を数える鳥", "npc_bar_bird"],
	["振り子の鳩", "npc_dove_pendulum"], ["鳩4092", "npc_dove_number"], ["耳をふさぐ鳩", "npc_dove_ears"],
	["子羊とナイフ", "npc_lamb_knife"], ["しおれた造花", "npc_wilted_flower"], ["蟻の行列", "npc_ant_line"],
	["盲目の天文学者", "npc_blind_astronomer"], ["うしろむきの天文学者", "npc_back_astronomer"],
	["紙飛行機", "npc_plane_child"], ["楽譜を拾う", "npc_score_child"], ["灯台守", "npc_keeper_shadow"],
	["濡れた指揮者", "npc_wet_conductor"], ["糸くず", "npc_lint_picker"], ["レンズ磨き", "npc_lens_polisher"],
	["霧吹き", "npc_mister"], ["羽の収集家", "npc_feather_collector"], ["手紙売り", "npc_letter_seller"],
	["歯車職人", "npc_gearsmith"], ["空の修理屋", "npc_sky_mender"], ["風車番", "npc_mill_elder"],
	["小さな砂時計の番人", "npc_hourglass_keeper"], ["オルガン弾き", "npc_organist"], ["温室の庭師", "npc_gardener"],
	["ブレイク", "npc_blake2"], ["ノミの幽霊", "npc_flea_ghost"], ["ふたりの かかし", "npc_scarecrow_pair"],
	["梯子", "obj_ladder"],
]
const OWN_ITEM_ART: Array = [
	["あかい ゆりかご", "obj_cradle_red"], ["しろい ゆりかご", "obj_cradle_white"], ["ゆりかご", "obj_cradle_empty"],
	["手紙", "obj_letter"], ["ぬけがら", "obj_cricket_shell"], ["剣の柄", "obj_sword_hilt"],
]


func _own_art(table: Array, nm: String) -> Texture2D:
	for row in table:
		if nm.contains(str(row[0])):
			var path: String = "res://art/npcs/%s.png" % str(row[1])
			if TexLoader.has_tex(path):
				return _load_tex(path)
	return null

const WALK_SPEED = 80.0
const DASH_MULT = 1.6

var map_renderer: MapRenderer
var boss_sanctuary_fx: Node2D
var objects_layer: Node2D
var actors_layer: Node2D
var fx_layer: Node2D
var camera: Camera2D

var player_pos: Vector2 = Vector2.ZERO
var player_sprite: Sprite2D
var player_dir: int = 0 # 0=down, 1=left, 2=right, 3=up
var anim_timer: float = 0.0
var trail: Array = [] # [{pos: Vector2, dir: int}]
var follower_sprites: Array[Sprite2D] = []

var jumping: bool = false
var jump_from: Vector2 = Vector2.ZERO
var jump_to: Vector2 = Vector2.ZERO
var jump_t: float = 0.0

# Map runtime state
var map_objects: Array = [] # runtime object dicts with sprite ref
var push_boxes: Dictionary = {} # Vector2i -> Sprite2D (m20)
var deer_tile: Vector2i = Vector2i(-1, -1)
var deer_sprite: Sprite2D = null
var last_tile: Vector2i = Vector2i(-1, -1)
var half_step_accum: float = 0.0

# Chapter gimmicks
var tremor_timer: float = 0.0
var shake_timer: float = 0.0
var tide_timer: float = 0.0
var tide_is_low: bool = true
var gaze_active: bool = false
var s18_feathers_spawned: Array = []

# Overlays
var dialogue_box: DialogueBox
var event_manager: Node
var hud_layer: CanvasLayer
var map_name_label: Label
var hint_label: Label
var gimmick_label: Label
var party_hud_box: VBoxContainer
var interact_prompt_panel: PanelContainer
var interact_prompt_label: Label
var minimap_overlay: MinimapOverlay
var rage_bar_bg: Control
var darkness_overlay: ColorRect
var gaze_overlay: ColorRect
var three_eyes_sprite: TextureRect
var toast_panel: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0
var touch_controls: CanvasLayer

var _tex_cache: Dictionary = {}
var _active_battle: Node = null
var _active_menu: Node = null
var _active_shop: Node = null
var _active_book: Node = null
var _feather_particles: Array = []
var _portal_cooldown: float = 0.0
var _warp_input_lock: float = 0.0
var _ambient_overlay: Control
var _ambient_particles: Array = []
var _ambient_time: float = 0.0
var _lucky_spots: Array = []
var _dash_dust_timer: float = 0.0
var _glint_timer: float = 0.0
var _near_uncollected: bool = false
var _banter_timer: float = 38.0
var _guide_butterfly: Dictionary = {}
var _gaze_radar_cd: float = 0.0
var _touch_gaze_on: bool = false
var _last_recorded_bgm: String = ""


func _ready() -> void:
	Game.active_field = self
	Game.in_battle = false
	Game.in_menu = false
	Game.in_event = false

	_build_scene_tree()
	Game.three_eyes_requested.connect(_on_three_eyes)
	Game.achievement_unlocked.connect(_on_achievement)
	Game.input_device_changed.connect(func(_d): _update_hint_text())
	Game.state_changed.connect(_on_game_state_changed)

	load_map(Game.map_id, Game.player_tile)
	call_deferred("_run_post_load_events")
	var is_hor: bool = Game.is_horror() if Game.has_method("is_horror") else bool(Game.flags.get("horror_mode", false))
	if is_hor:
		_setup_horror()


func _exit_tree() -> void:
	if Game.active_field == self:
		Game.active_field = null


func _build_scene_tree() -> void:
	map_renderer = MapRenderer.new()
	map_renderer.name = "MapRenderer"
	add_child(map_renderer)

	if ResourceLoader.exists("res://scripts/field/boss_sanctuary_fx.gd"):
		var bfx_script: Script = load("res://scripts/field/boss_sanctuary_fx.gd")
		boss_sanctuary_fx = Node2D.new()
		boss_sanctuary_fx.name = "BossSanctuaryFX"
		boss_sanctuary_fx.set_script(bfx_script)
		add_child(boss_sanctuary_fx)

	objects_layer = Node2D.new()
	objects_layer.name = "ObjectsLayer"
	add_child(objects_layer)

	var _aura_nd: Node2D = Node2D.new()
	_aura_nd.name = "MaxLBAuraFX"
	_aura_nd.draw.connect(_draw_max_lb_auras.bind(_aura_nd))
	add_child(_aura_nd)

	actors_layer = Node2D.new()
	actors_layer.name = "ActorsLayer"
	actors_layer.y_sort_enabled = true
	add_child(actors_layer)

	fx_layer = Node2D.new()
	fx_layer.name = "FXLayer"
	add_child(fx_layer)

	player_sprite = Sprite2D.new()
	player_sprite.name = "PlayerSprite"
	player_sprite.centered = true
	player_sprite.region_enabled = true
	actors_layer.add_child(player_sprite)

	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.enabled = true
	add_child(camera)

	# DialogueBox
	var dlg_scene: PackedScene = load("res://scenes/ui/dialogue_box.tscn")
	dialogue_box = dlg_scene.instantiate()
	add_child(dialogue_box)

	# EventManager
	var ev_script: Script = load("res://scripts/events/event_manager.gd")
	event_manager = Node.new()
	event_manager.name = "EventManager"
	event_manager.set_script(ev_script)
	add_child(event_manager)
	event_manager.setup(self, dialogue_box)

	# HUD
	_build_hud()

	# Touch Controls (Android)
	if ResourceLoader.exists("res://scripts/ui/touch_controls.gd"):
		var tc_script: Script = load("res://scripts/ui/touch_controls.gd")
		touch_controls = CanvasLayer.new()
		touch_controls.name = "TouchControls"
		touch_controls.set_script(tc_script)
		add_child(touch_controls)


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	darkness_overlay = ColorRect.new()
	darkness_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	darkness_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	darkness_overlay.color = Color(0.02, 0.02, 0.05, 0.0)
	darkness_overlay.visible = false
	hud_layer.add_child(darkness_overlay)

	gaze_overlay = ColorRect.new()
	gaze_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	gaze_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gaze_overlay.color = Color(0.95, 0.84, 0.42, 0.14)
	gaze_overlay.visible = false
	hud_layer.add_child(gaze_overlay)

	# Top-left: Party HP & Rage compact visual HUD
	var party_panel = PanelContainer.new()
	party_panel.position = Vector2(8, 6)
	party_panel.custom_minimum_size = Vector2(158, 28)
	hud_layer.add_child(party_panel)

	party_hud_box = VBoxContainer.new()
	party_hud_box.add_theme_constant_override("separation", 2)
	party_panel.add_child(party_hud_box)

	# Top-right: Map name, birobiro, and chapter gimmick status
	var top_panel = PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.offset_left = -288
	top_panel.offset_right = -8
	top_panel.offset_top = 6
	top_panel.offset_bottom = 44
	hud_layer.add_child(top_panel)

	var top_vbox = VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 1)
	top_panel.add_child(top_vbox)

	map_name_label = Label.new()
	map_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	map_name_label.add_theme_font_size_override("font_size", 10)
	top_vbox.add_child(map_name_label)

	gimmick_label = Label.new()
	gimmick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gimmick_label.add_theme_font_size_override("font_size", 9)
	gimmick_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.52))
	gimmick_label.visible = false
	top_vbox.add_child(gimmick_label)

	# Context interaction prompt badge (bottom-center above hint bar)
	interact_prompt_panel = PanelContainer.new()
	interact_prompt_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	interact_prompt_panel.offset_left = 190
	interact_prompt_panel.offset_right = -190
	interact_prompt_panel.offset_top = -54
	interact_prompt_panel.offset_bottom = -30
	interact_prompt_panel.visible = false
	hud_layer.add_child(interact_prompt_panel)

	interact_prompt_label = Label.new()
	interact_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_prompt_label.add_theme_font_size_override("font_size", 10)
	interact_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	interact_prompt_panel.add_child(interact_prompt_label)

	var hint_panel = PanelContainer.new()
	hint_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_panel.offset_left = 8
	hint_panel.offset_top = -24
	hint_panel.offset_right = 540
	hint_panel.offset_bottom = -4
	hud_layer.add_child(hint_panel)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 9)
	hint_label.add_theme_color_override("font_color", Color(0.84, 0.8, 0.74))
	hint_panel.add_child(hint_label)

	# Minimap overlay (すなのめ)
	minimap_overlay = MinimapOverlay.new()
	hud_layer.add_child(minimap_overlay)

	# Three Eyes silent overlay
	three_eyes_sprite = TextureRect.new()
	three_eyes_sprite.custom_minimum_size = Vector2(96, 32)
	three_eyes_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	three_eyes_sprite.visible = false
	hud_layer.add_child(three_eyes_sprite)

	# Achievement toast
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast_panel.offset_left = -320
	toast_panel.offset_right = -8
	# 長い しらせ（まなざし など）は 左と 下へ のびて 折りかえす（画面の 右に はみ出さない）
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast_panel.grow_vertical = Control.GROW_DIRECTION_END
	toast_panel.offset_top = 48
	toast_panel.offset_bottom = 80
	toast_panel.visible = false
	hud_layer.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.custom_minimum_size = Vector2(300, 0)
	toast_label.add_theme_font_size_override("font_size", 11)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	toast_panel.add_child(toast_label)

	# Atmospheric vignette & per-map drifting environmental particles (behind HUD panels)
	_ambient_overlay = Control.new()
	_ambient_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_overlay.draw.connect(_on_ambient_draw)
	hud_layer.add_child(_ambient_overlay)
	hud_layer.move_child(_ambient_overlay, 0)
	_init_ambient_particles()


## S22: のぞいている あいだだけ フィールドを 上下 さかさに する（会話の窓は さかさに しない）
func set_world_flipped(on: bool) -> void:
	if camera == null:
		return
	camera.ignore_rotation = not on
	camera.rotation = PI if on else 0.0


func _load_tex(path: String) -> Texture2D:
	return TexLoader.load_tex(path)


func _get_bgm_for_map_safe(mid: String) -> String:
	match mid:
		"m90_babel": return "bgm_m90_babel"
		"m14_church": return "bgm_m14_church"
		"m15_sanctuary": return "bgm_boss_sanba"
		"m20_dovecote_2f": return "bgm_ch2"
		"m23_thames": return "bgm_m23_thames"
		"m24_genzai": return "bgm_m24_genzai"
		"m25_kasou": return "bgm_boss_tenkyu_nabe"
		"m26_kitachousen": return "bgm_kouhaku_wittgenstein"
		"m34_neither": return "bgm_m34_neither"
		"m35_kara": return "bgm_m35_kara"
		"m61_cheese": return "bgm_m61_cheese"
		"m62_roulettenburg": return "bgm_m62_roulettenburg"
		"m80_ubusuna": return "bgm_m80_night" if Game.is_night else "bgm_m80_morning"
		"m81_tokoyoru": return "bgm_m81_tokoyoru"
		"m82_kujibiki": return "bgm_m82_kujibiki"
	return AudioManager.get_bgm_for_map(mid)


func load_map(mid: String, spawn_tile: Vector2i) -> void:
	Game.release_all_movement_inputs()
	set_world_flipped(false)
	Game.map_id = mid
	var bmd: Dictionary = {}
	if mid == "m90_babel":
		bmd = BabelEvents.sync_to_data()
		var bw: int = int(bmd.get("w", 0))
		var bh: int = int(bmd.get("h", 0))
		var brows: Array = bmd.get("rows", [])
		var bad_sp: bool = spawn_tile.x < 0 or spawn_tile.y < 0 or spawn_tile.x >= bw or spawn_tile.y >= bh
		if not bad_sp and spawn_tile.y < brows.size():
			var br: String = str(brows[spawn_tile.y])
			if spawn_tile.x < br.length() and br.substr(spawn_tile.x, 1) in ["#", "~", " ", "g"]:
				bad_sp = true
		if not bad_sp:
			for bobj in bmd.get("objects", []):
				var bch: String = str(bobj.get("ch", ""))
				if bch in ["@", "B", "S", "y", "b", "c", "k", "n", "r", "F", "T", "G"]:
					if int(bobj.get("x", -1)) == spawn_tile.x and int(bobj.get("y", -1)) == spawn_tile.y:
						bad_sp = true
						break
		if bad_sp:
			spawn_tile = BabelEvents.spawn_tile_for(bmd)
	map_renderer.setup(mid)
	if mid == "m90_babel" and not bmd.is_empty():
		if map_renderer.rows.is_empty():
			map_renderer.map_w = int(bmd.get("w", 15))
			map_renderer.map_h = int(bmd.get("h", 11))
			map_renderer.rows = bmd.get("rows", [])
		if map_renderer.tileset_tex == null:
			map_renderer.tileset_tex = TexLoader.load_tex("res://art/tiles/tile_m90.png")
		if map_renderer.tileset_tex == null:
			map_renderer.tileset_tex = TexLoader.load_tex("res://art/tiles/tile_m21.png")
		map_renderer.queue_redraw()
	if boss_sanctuary_fx != null and boss_sanctuary_fx.has_method("setup"):
		boss_sanctuary_fx.setup(mid)
	player_pos = Vector2(spawn_tile.x * TILE + 8, spawn_tile.y * TILE + 8)
	last_tile = spawn_tile
	Game.player_tile = spawn_tile
	_portal_cooldown = 0.35
	_warp_input_lock = 0.16
	tremor_timer = 0.0
	tide_timer = 0.0
	tide_is_low = true
	gaze_active = false
	_touch_gaze_on = false
	s18_feathers_spawned.clear()

	# Audio
	AudioManager.play_bgm(_get_bgm_for_map_safe(mid))

	# Camera zoom & limits (crisp ~2x RPG framing so sprites and maps fill the HD screen)
	if mid == "m00_hakoniwa" or mid == "m50_hakoniwa_end":
		camera.zoom = Vector2(1.75, 1.75)
		camera.limit_left = -10000
		camera.limit_right = 10000
		camera.limit_top = -10000
		camera.limit_bottom = 10000
		camera.position = Vector2(map_renderer.map_w * TILE * 0.5, map_renderer.map_h * TILE * 0.5)
	elif mid == "m90_babel":
		# バベルの塔：迷路の はしが 左上の むれの いのち表示などに かくれないよう、カメラを 端で 止めない
		camera.zoom = Vector2(2.0, 2.0)
		camera.limit_left = -10000
		camera.limit_right = 10000
		camera.limit_top = -10000
		camera.limit_bottom = 10000
	elif mid == "m21_hell_under" or mid == "m21_hell_cockpit":
		camera.zoom = Vector2(2.0, 2.0)
		camera.limit_left = -10000
		camera.limit_right = 10000
		camera.limit_top = -10000
		camera.limit_bottom = 10000
		camera.position = Vector2(map_renderer.map_w * TILE * 0.5, map_renderer.map_h * TILE * 0.5)
	else:
		camera.zoom = Vector2(2.0, 2.0)
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = maxi(320, map_renderer.map_w * TILE)
		camera.limit_bottom = maxi(180, map_renderer.map_h * TILE)

	_rebuild_map_objects()
	_spawn_lucky_spots(mid, spawn_tile)
	_spawn_guide_butterfly(mid, spawn_tile)
	_rebuild_followers()
	_update_player_visual()
	_update_hud()
	_update_hint_text()
	_show_area_banner(mid)


func _rebuild_map_objects() -> void:
	for c in objects_layer.get_children():
		c.queue_free()
	map_objects.clear()
	push_boxes.clear()
	deer_tile = Vector2i(-1, -1)
	deer_sprite = null

	var md = Data.get_map_data(Game.map_id)
	var deer_spots: Array = []

	if Game.map_id == "m10_meadow":
		# Quiet weathered white-marble archway nestled naturally into the stone ruin at (15,26)
		var arch_fx: Node2D = Node2D.new()
		arch_fx.z_index = -1
		arch_fx.draw.connect(func():
			var ax: float = 15 * TILE
			var ay: float = 26 * TILE
			# Soft moonlit stone threshold & delicate marble arch pediment (no immersion-breaking labels)
			arch_fx.draw_circle(Vector2(ax + 8, ay + 12), 14.0, Color(0.92, 0.94, 1.0, 0.14))
			arch_fx.draw_rect(Rect2(ax - 2, ay - 3, 20, 4), Color(0.90, 0.87, 0.78, 0.85))
			arch_fx.draw_rect(Rect2(ax - 2, ay - 3, 20, 4), Color(0.68, 0.62, 0.50, 0.90), false, 1.0)
			arch_fx.draw_rect(Rect2(ax - 1, ay + 1, 3, 14), Color(0.88, 0.85, 0.76, 0.82))
			arch_fx.draw_rect(Rect2(ax + 14, ay + 1, 3, 14), Color(0.88, 0.85, 0.76, 0.82))
			arch_fx.draw_circle(Vector2(ax + 8, ay + 6), 5.0, Color(1.0, 0.94, 0.70, 0.22))
		)
		objects_layer.add_child(arch_fx)

	if Game.map_id == "m15_sanctuary":
		# Bespoke Greek Marble Sanctuary Floor Mosaic (Astrolabe Altar + Alcove Rugs + Meander Aisle)
		var sanc_floor: Node2D = Node2D.new()
		sanc_floor.z_index = -1
		sanc_floor.draw.connect(func():
			var ac: Vector2 = Vector2(11 * TILE + 8, 5 * TILE + 8)
			# Central gilded marble aisle runner
			sanc_floor.draw_rect(Rect2(10 * TILE + 6, 7 * TILE, 2 * TILE + 4, 9 * TILE), Color(0.14, 0.11, 0.26, 0.34))
			sanc_floor.draw_line(Vector2(10 * TILE + 7, 7 * TILE), Vector2(10 * TILE + 7, 16 * TILE), Color(0.88, 0.74, 0.40, 0.72), 1.4)
			sanc_floor.draw_line(Vector2(12 * TILE + 9, 7 * TILE), Vector2(12 * TILE + 9, 16 * TILE), Color(0.88, 0.74, 0.40, 0.72), 1.4)
			# North Apse Astrolabe Altar Mosaic
			sanc_floor.draw_circle(ac, 40.0, Color(0.12, 0.10, 0.24, 0.46))
			sanc_floor.draw_arc(ac, 40.0, 0.0, TAU, 48, Color(0.94, 0.80, 0.42, 0.86), 1.8)
			sanc_floor.draw_arc(ac, 31.0, 0.0, TAU, 40, Color(0.84, 0.74, 0.48, 0.52), 1.0)
			for ri in range(8):
				var ra: float = float(ri) * TAU / 8.0
				sanc_floor.draw_line(ac + Vector2(cos(ra), sin(ra)) * 12.0, ac + Vector2(cos(ra), sin(ra)) * 39.0, Color(0.94, 0.80, 0.44, 0.42), 1.0)
			sanc_floor.draw_circle(ac, 20.0, Color(1.0, 0.90, 0.56, 0.14))
			# West Chronicle Alcove warm tapestry rug (5, 8)
			var wr: Rect2 = Rect2(3 * TILE + 6, 6 * TILE + 8, 4 * TILE + 4, 4 * TILE + 4)
			sanc_floor.draw_rect(wr, Color(0.32, 0.12, 0.18, 0.38))
			sanc_floor.draw_rect(wr, Color(0.88, 0.72, 0.40, 0.70), false, 1.3)
			sanc_floor.draw_circle(Vector2(5 * TILE + 8, 8 * TILE + 8), 16.0, Color(1.0, 0.84, 0.48, 0.14))
			# East Mirror Alcove silver moonlit rug (17, 8)
			var er: Rect2 = Rect2(15 * TILE + 6, 6 * TILE + 8, 4 * TILE + 4, 4 * TILE + 4)
			sanc_floor.draw_rect(er, Color(0.12, 0.18, 0.34, 0.38))
			sanc_floor.draw_rect(er, Color(0.76, 0.84, 1.0, 0.70), false, 1.3)
			sanc_floor.draw_circle(Vector2(17 * TILE + 8, 8 * TILE + 8), 18.0, Color(0.78, 0.88, 1.0, 0.16))
			# Glowing sanctuary braziers flanking the aisle
			for bp in [Vector2(8 * TILE + 8, 6 * TILE + 8), Vector2(14 * TILE + 8, 6 * TILE + 8), Vector2(8 * TILE + 8, 12 * TILE + 8), Vector2(14 * TILE + 8, 12 * TILE + 8)]:
				sanc_floor.draw_circle(bp, 11.0, Color(1.0, 0.80, 0.36, 0.18))
				sanc_floor.draw_circle(bp, 4.0, Color(0.82, 0.64, 0.32, 0.92))
				sanc_floor.draw_circle(bp + Vector2(0, -1), 2.2, Color(1.0, 0.92, 0.58, 0.96))
		)
		objects_layer.add_child(sanc_floor)

		# Translucent slanting dome sunbeams & floating stardust motes
		var sanc_beams: Node2D = Node2D.new()
		sanc_beams.z_index = 6
		sanc_beams.draw.connect(func():
			var beam1: PackedVector2Array = PackedVector2Array([
				Vector2(8 * TILE, 1 * TILE), Vector2(13 * TILE, 1 * TILE),
				Vector2(15 * TILE, 11 * TILE), Vector2(9 * TILE, 11 * TILE)
			])
			sanc_beams.draw_colored_polygon(beam1, Color(1.0, 0.96, 0.82, 0.055))
			var beam2: PackedVector2Array = PackedVector2Array([
				Vector2(15 * TILE, 3 * TILE), Vector2(19 * TILE, 3 * TILE),
				Vector2(20 * TILE, 12 * TILE), Vector2(15 * TILE, 12 * TILE)
			])
			sanc_beams.draw_colored_polygon(beam2, Color(0.76, 0.88, 1.0, 0.045))
			for si in range(18):
				var sx: float = 40.0 + fmod(float(si) * 53.0, 290.0)
				var sy: float = 28.0 + fmod(float(si) * 37.0, 210.0)
				sanc_beams.draw_circle(Vector2(sx, sy), 1.3 if (si % 2 == 0) else 0.9, Color(1.0, 0.94, 0.68, 0.45))
		)
		objects_layer.add_child(sanc_beams)

	for raw_obj in md.get("objects", []):
		var obj: Dictionary = raw_obj.duplicate(true)
		var ch: String = str(obj.get("ch", ""))
		var x: int = int(obj.get("x", 0))
		var y: int = int(obj.get("y", 0))
		var nm: String = str(obj.get("name", ""))

		# Mohemohe subtle position shift on hourglass return
		if Game.map_id == "m21_hell" and nm.contains("モヘモヘ") and Game.mohemohe_shift > 0:
			x = clampi(x + (Game.mohemohe_shift % 3) - 1, 2, 37)
			obj["x"] = x

		if ch == "d":
			deer_spots.append(Vector2i(x, y))
			continue

		if ch == "X":
			var bsp = Sprite2D.new()
			bsp.texture = _load_tex("res://art/npcs/obj_box.png")
			bsp.position = Vector2(x * TILE + 8, y * TILE + 8)
			objects_layer.add_child(bsp)
			push_boxes[Vector2i(x, y)] = bsp
			continue

		var sp = Sprite2D.new()
		sp.position = Vector2(x * TILE + 8, y * TILE + 8)
		sp.texture = _pick_object_texture(ch, nm, x, y)
		if ch == "n":
			sp.scale = Vector2(0.24, 0.24)
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		elif ch == "B" and sp.texture != null and sp.texture.get_width() >= 100:
			sp.scale = Vector2(0.14, 0.14)
			sp.position.y -= 5.0
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		elif sp.texture != null and (sp.texture.get_width() >= 96 or sp.texture.get_height() >= 96):
			var target_px: float = 20.0
			if nm.contains("りんご") or nm.contains("リンゴ") or nm.contains("林檎"):
				target_px = 44.0
			elif nm.contains("ルーレット") or nm.contains("ブラックジャック") or nm.contains("ポーカー"):
				target_px = 34.0
			elif nm == "うんめい" or nm.contains("どらまつるぎー") or nm == "れきし" or nm.contains("かのうせい孵化機") or nm.contains("すがた見の鏡") or nm.contains("日々の記帳台"):
				target_px = 34.0
			elif nm.contains("スロット") or nm.contains("クルピエ"):
				target_px = 30.0
			elif nm.contains("かまど") or nm.contains("竈") or nm.contains("上下のない") or nm.contains("舟") or nm.contains("霊柩車") or nm.contains("恋人たちの像") or nm.contains("気球艇"):
				target_px = 32.0
			elif nm.contains("革命法学の記念塔"):
				target_px = 38.0
			elif nm.contains("官僚機械"):
				target_px = 28.0
			elif nm.contains("パクチュソン") or nm.contains("ブルジョワ的反革命分子") or nm.contains("偽装模範労働者") or nm.contains("形式法学の亡霊") or nm.contains("功名心の予審官") or nm.contains("退廃文化の密売人") or nm.contains("特権の腐敗幹部") or nm.contains("最終法廷の弁護台"):
				target_px = 24.0
			elif nm.contains("バベルの塔") or nm.contains("窯") or nm.contains("祭壇") or nm.contains("塔の 窓") or nm.contains("踊り場") or nm.contains("石板") or nm.contains("れんがの 山") or nm.contains("のぞき") or nm.contains("水しぶき"):
				target_px = 23.0
			elif ch in ["^", "v", "i"]:
				target_px = 18.0
			var max_dim: float = maxf(float(sp.texture.get_width()), float(sp.texture.get_height()))
			var sc_hd: float = target_px / maxf(1.0, max_dim)
			sp.scale = Vector2(sc_hd, sc_hd)
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if target_px > 18.0:
				sp.position.y -= (target_px - 16.0) * 0.35
		elif ch == "@" and sp.texture != null and sp.texture.get_height() >= 28:
			var sc_f = 0.58 if (nm.contains("プロレ") or nm.contains("迷子")) else 0.54
			sp.scale = Vector2(sc_f, sc_f)
			sp.position.y -= (sp.texture.get_height() * sc_f - 16.0) * 0.45
		objects_layer.add_child(sp)
		obj["sprite"] = sp
		map_objects.append(obj)

	# 50% chance to spawn Wild Deer (さまよう野鹿) on one 'd' marker
	if deer_spots.size() > 0 and randf() < 0.5:
		deer_tile = deer_spots[randi() % deer_spots.size()]
		deer_sprite = Sprite2D.new()
		deer_sprite.texture = _load_tex("res://art/npcs/npc_deer.png")
		deer_sprite.position = Vector2(deer_tile.x * TILE + 8, deer_tile.y * TILE + 8)
		objects_layer.add_child(deer_sprite)

	# S18 lark feathers on m40 shore during low tide
	if Game.map_id == "m40_shore" and Game.get_flag("s18_started") and not Game.get_flag("sub_hibari_done"):
		for idx in range(3):
			if Game.get_flag("s18_feather_%d" % idx):
				continue
			var fpos = Vector2i(14 + idx * 10, 27)
			var fsp = Sprite2D.new()
			fsp.texture = _load_tex("res://art/npcs/obj_crumb.png")
			fsp.position = Vector2(fpos.x * TILE + 8, fpos.y * TILE + 8)
			objects_layer.add_child(fsp)
			map_objects.append({"ch": "i", "x": fpos.x, "y": fpos.y, "name": "ひばりの羽%d" % (idx + 1), "feather_idx": idx, "sprite": fsp})

	refresh_object_visibility()
	if event_manager != null and event_manager.thames != null:
		if ThamesEvents.is_thames(Game.map_id):
			event_manager.thames.on_map_built(map_objects)
		else:
			event_manager.thames.hearses.clear()
	if event_manager != null and event_manager.kasou != null:
		if KasouEvents.is_kasou(Game.map_id):
			event_manager.kasou.on_map_built()
		else:
			event_manager.kasou.clear()
	if event_manager != null and event_manager.babel != null:
		if BabelEvents.is_babel(Game.map_id):
			event_manager.babel.on_map_built()
		else:
			event_manager.babel.clear()
	if event_manager != null and event_manager.genzai != null:
		if GenzaiEvents.is_genzai(Game.map_id):
			event_manager.genzai.on_map_built()
		else:
			event_manager.genzai.clear()
	if event_manager != null and event_manager.casino != null:
		if CasinoEvents.is_casino(Game.map_id):
			event_manager.casino.on_map_built()
		else:
			event_manager.casino.clear()
	if event_manager != null and event_manager.kitachousen != null:
		if KitachousenEvents.is_kitachousen(Game.map_id):
			event_manager.kitachousen.on_map_built()
		else:
			event_manager.kitachousen.clear()


func _pick_object_texture(ch: String, nm: String, x: int, y: int) -> Texture2D:
	match ch:
		"S": return _load_tex("res://art/npcs/obj_torinosu.png")
		"y": return _load_tex("res://art/npcs/npc_snake_shop.png")
		"b": return _load_tex("res://art/npcs/obj_book.png")
		"c": return _load_tex("res://art/npcs/obj_pot.png")
		"k":
			if BabelEvents.is_babel(Game.map_id): return _load_tex("res://art/npcs/obj_babel_tablet.png")
			if KitachousenEvents.is_kitachousen(Game.map_id):
				var kt: String = KitachousenEvents.texture_for(ch, nm)
				if kt != "": return _load_tex(kt)
			return _load_tex("res://art/npcs/obj_sign.png")
		"n":
			var o = Data.get_oddity_at(Game.map_id, x, y)
			if o.is_empty():
				for cand in Data.oddities_list:
					if cand["map"] == Game.map_id and nm.contains(cand["name"]):
						o = cand
						break
			if not o.is_empty():
				var opath = "res://art/oddities/%s.png" % str(o["id"])
				if ResourceLoader.exists(opath):
					return _load_tex(opath)
			var custom_odd_map = {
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
				"ふうせん": "obj_balloon",
				"メタいふうせん": "obj_balloon",
			}
			if nm.contains("夜の側の姿見"):
				return _load_tex("res://art/oddities/odd_night_mirror.png")
			if custom_odd_map.has(nm):
				return _load_tex("res://art/oddities/%s.png" % str(custom_odd_map[nm]))
			return _load_tex("res://art/npcs/obj_oddity.png")
		"r": return _load_tex("res://art/npcs/obj_treadmill.png")
		"F": return _load_tex("res://art/npcs/obj_flower_big.png")
		"p": return _load_tex("res://art/npcs/obj_poem.png")
		"s": return _load_tex("res://art/npcs/obj_sand.png")
		"m": return _load_tex("res://art/npcs/npc_babe.png")
		"T": return _load_tex("res://art/npcs/obj_tools.png")
		"G": return _load_tex("res://art/npcs/obj_gate.png")
		"H", "h", "D", "E", "^", "v":
			if BabelEvents.is_babel(Game.map_id):
				var bpt: String = BabelEvents.texture_for(ch, nm)
				if bpt != "": return _load_tex(bpt)
			if ch == "D" and nm.contains("バベルの塔"):
				return _load_tex("res://art/npcs/obj_babel_gate.png")
			if ch == "E" and (nm.contains("運命の選択") or nm.contains("白亜の小聖堂")):
				return _load_tex("res://art/npcs/obj_gate.png")
			return _load_tex("res://art/npcs/obj_portal.png")
		"i":
			if nm.contains("かのうせい"): return _load_tex("res://art/npcs/obj_kanousei_orb.png")
			if nm.contains("灯"): return _load_tex("res://art/npcs/obj_lamp.png")
			var own_i := _own_art(OWN_ITEM_ART, nm)
			if own_i != null: return own_i
			return _load_tex("res://art/npcs/obj_crumb.png")
		"B":
			if BabelEvents.is_babel(Game.map_id):
				var bbt: String = BabelEvents.texture_for(ch, nm)
				if bbt != "": return _load_tex(bbt)
			if KasouEvents.is_kasou(Game.map_id):
				var ksb: String = KasouEvents.texture_for(ch, nm)
				if ksb != "": return _load_tex(ksb)
			if KaraEvents.is_kara(Game.map_id):
				var kbt: String = KaraEvents.texture_for(ch, nm)
				if kbt != "": return _load_tex(kbt)
			if GenzaiEvents.is_genzai(Game.map_id):
				var gbt: String = GenzaiEvents.texture_for(ch, nm)
				if gbt != "": return _load_tex(gbt)
			if ThamesEvents.is_thames(Game.map_id):
				var tbt: String = ThamesEvents.texture_for(ch, nm)
				if tbt != "": return _load_tex(tbt)
			if UbusunaEvents.is_ubusuna_map(Game.map_id):
				var ubt: String = UbusunaEvents.boss_texture_for(nm)
				if ubt != "": return _load_tex(ubt)
			if nm.contains("性愛規範性"): return _load_tex("res://art/enemies/ene_b_seiai.png")
			if nm.contains("監督官"): return _load_tex("res://art/enemies/ene_b_kantokukan.png")
			if nm.contains("皇帝"): return _load_tex("res://art/enemies/ene_b_koutei.png")
			if nm.contains("疑う者"): return _load_tex("res://art/enemies/ene_b_utagau.png")
			if nm.contains("守銭奴"): return _load_tex("res://art/enemies/ene_b_shusendo.png")
			if nm.contains("天秤"): return _load_tex("res://art/enemies/ene_b_tenbin.png")
			if nm.contains("製作者"): return _load_tex("res://art/enemies/ene_b_archetype.png")
			if nm.contains("巨車輪"): return _load_tex("res://art/enemies/ene_b_windfarm.png")
			if nm.contains("温室の女王"): return _load_tex("res://art/enemies/ene_b_greenhouse.png")
			if nm.contains("大鐘の守人"): return _load_tex("res://art/enemies/ene_b_belltower.png")
			if nm.contains("星読み師"): return _load_tex("res://art/enemies/ene_b_observatory.png")
			if nm.contains("黒灯守"): return _load_tex("res://art/enemies/ene_b_lighthouse.png")
			if nm.contains("聖歌隊の長"): return _load_tex("res://art/enemies/ene_b_sunken_choir.png")
			return _load_tex("res://art/npcs/npc_generic.png")
		"@":
			if nm == "うんめい" or nm.contains("かのうせい孵化機"):
				return _load_tex("res://art/npcs/obj_gacha_machine.png")
			if nm.contains("どらまつるぎー") or nm.contains("すがた見の鏡"):
				return _load_tex("res://art/npcs/obj_skin_mirror.png")
			if nm == "れきし" or nm.contains("日々の記帳台"):
				return _load_tex("res://art/npcs/obj_history_lectern.png")
			if nm.contains("殻守りの星詠み"):
				return _load_tex("res://art/npcs/npc_hourglass_keeper.png")
			if nm == "れんが焼きの 窯":
				return _load_tex("res://art/npcs/obj_brick_kiln.png")
			if nm.contains("気球艇"):
				return _load_tex("res://art/npcs/obj_north_airship.png")
			if BabelEvents.is_babel(Game.map_id):
				var bat: String = BabelEvents.texture_for(ch, nm)
				if bat != "": return _load_tex(bat)
			if CasinoEvents.is_casino(Game.map_id):
				var cat: String = CasinoEvents.texture_for(ch, nm)
				if cat != "": return _load_tex(cat)
			if KitachousenEvents.is_kitachousen(Game.map_id):
				var nkt: String = KitachousenEvents.texture_for(ch, nm)
				if nkt != "": return _load_tex(nkt)
			if KasouEvents.is_kasou(Game.map_id):
				var ksn: String = KasouEvents.texture_for(ch, nm)
				if ksn != "": return _load_tex(ksn)
			if KaraEvents.is_kara(Game.map_id):
				var knt: String = KaraEvents.texture_for(ch, nm)
				if knt != "": return _load_tex(knt)
			if NeitherEvents.is_neither(Game.map_id):
				var nnt: String = NeitherEvents.texture_for(ch, nm)
				if nnt != "": return _load_tex(nnt)
			if GenzaiEvents.is_genzai(Game.map_id):
				var gnt: String = GenzaiEvents.texture_for(ch, nm)
				if gnt != "": return _load_tex(gnt)
			if ThamesEvents.is_thames(Game.map_id):
				var tnt: String = ThamesEvents.texture_for(ch, nm)
				if tnt != "": return _load_tex(tnt)
			if UbusunaEvents.is_ubusuna_map(Game.map_id) or (Game.map_id == "m40_shore" and nm.contains("ゆりかごの舟")):
				var ubn: String = UbusunaEvents.texture_for(nm)
				if ubn != "": return _load_tex(ubn)
			var own_n := _own_art(OWN_NPC_ART, nm)
			if own_n != null: return own_n
			# Special Party Character Pre-Join Sprites!
			if nm.contains("プロレ"): return _load_tex("res://art/npcs/npc_party_rou.png")
			if nm.contains("迷子"): return _load_tex("res://art/npcs/npc_party_kami_child.png")
			# New Philosophers, Kouhaku & Postgame Characters!
			if nm.contains("ディオニュソス") or nm.contains("ソフィスト"): return _load_tex("res://art/npcs/npc_dionysus.png")
			if nm.contains("ヘーゲル"): return _load_tex("res://art/npcs/npc_hegel.png")
			if nm.contains("ウィトゲンシュタイン"): return _load_tex("res://art/npcs/npc_wittgenstein.png")
			if nm.contains("カント"): return _load_tex("res://art/npcs/npc_kant.png")
			if nm.contains("赤い外套"): return _load_tex("res://art/npcs/npc_red_guest.png")
			if nm.contains("袋に詰める"): return _load_tex("res://art/npcs/npc_wind_bagger.png")
			if nm.contains("ガラスを拭く"): return _load_tex("res://art/npcs/npc_glass_boy.png")
			if nm.contains("音を拾い集める"): return _load_tex("res://art/npcs/npc_sound_granny.png")
			if nm.contains("虫飼い"): return _load_tex("res://art/npcs/npc_star_bugkeeper.png")
			if nm.contains("波の数"): return _load_tex("res://art/npcs/npc_wave_counter.png")
			if nm.contains("ソプラノ"): return _load_tex("res://art/npcs/npc_silent_soprano.png")
			if nm.contains("見張り"): return _load_tex("res://art/npcs/npc_sky_watcher.png")
			if nm.contains("書記官") or nm.contains("天文学者"): return _load_tex("res://art/npcs/npc_archivist.png")
			if nm.contains("鏡") or nm.contains("楽譜") or nm.contains("紙飛行機"): return _load_tex("res://art/npcs/npc_mirror_child.png")
			if nm.contains("詩人") or nm.contains("指揮者") or nm.contains("灯台守"): return _load_tex("res://art/npcs/npc_broken_poet.png")
			if nm.contains("まんじゅう"): return _load_tex("res://art/npcs/npc_manju_vendor.png")
			if nm.contains("梯子"): return _load_tex("res://art/npcs/obj_sign.png")
			# Diverse Human Residents!
			if nm.contains("紡ぎ手A") or nm.contains("糸くず") or nm.contains("レンズ"): return _load_tex("res://art/npcs/npc_spinner_a.png")
			if nm.contains("紡ぎ手B") or nm.contains("霧吹き"): return _load_tex("res://art/npcs/npc_spinner_b.png")
			if nm.contains("紡ぎ手C") or nm.contains("手紙売り"): return _load_tex("res://art/npcs/npc_spinner_c.png")
			if nm.contains("紡ぎ手D") or nm.contains("紡ぎ手") or nm.contains("収集家"): return _load_tex("res://art/npcs/npc_spinner_d.png")
			if nm.contains("あざける者"): return _load_tex("res://art/npcs/npc_mocker.png")
			if nm.contains("屋根職人") or nm.contains("歯車職人") or nm.contains("修理屋"): return _load_tex("res://art/npcs/npc_roofer.png")
			if nm.contains("王冠屋") or nm.contains("オルガン"): return _load_tex("res://art/npcs/npc_crownmaker.png")
			if nm.contains("パン屋") or nm.contains("庭師"): return _load_tex("res://art/npcs/npc_baker.png")
			if nm.contains("乞食"): return _load_tex("res://art/npcs/npc_beggar.png")
			if nm.contains("兵士"): return _load_tex("res://art/npcs/npc_soldier.png")
			if nm.contains("子どもと老人") or nm.contains("風車番"): return _load_tex("res://art/npcs/npc_child_elder.png")
			if nm.contains("床下の男"): return _load_tex("res://art/npcs/npc_underfloor.png")
			if nm.contains("給金まどぐち"): return _load_tex("res://art/npcs/npc_window.png")
			if nm.contains("魂") or nm.contains("たましい") or nm.contains("星座"):
				var s_idx = (absi(x + int(floor(float(y) / 2.0))) % 4) + 1
				return _load_tex("res://art/npcs/npc_soul_%d.png" % s_idx)
			# Distinct World Creatures & Objects!
			if nm.contains("太陽"): return _load_tex("res://art/npcs/npc_moon.png" if Game.is_night else "res://art/npcs/npc_sun.png")
			if nm.contains("羊") or nm.contains("子羊"): return _load_tex("res://art/npcs/npc_lamb.png")
			if nm.contains("かかし"): return _load_tex("res://art/npcs/npc_scarecrow.png")
			if nm.contains("恋人たちの像"): return _load_tex("res://art/npcs/npc_statue_lovers.png")
			if nm.contains("土くれ"): return _load_tex("res://art/npcs/npc_clod.png")
			if nm.contains("小石"): return _load_tex("res://art/npcs/npc_pebble.png")
			if nm.contains("花の中") or nm.contains("造花"): return _load_tex("res://art/npcs/npc_flowers_face.png")
			if nm.contains("小鳥") or nm.contains("鐘撞き鳥") or nm.contains("数える鳥") or nm.contains("カモメ"): return _load_tex("res://art/npcs/npc_bird.png")
			if nm.contains("毛虫"): return _load_tex("res://art/npcs/npc_caterpillar.png")
			if nm.contains("蟻"): return _load_tex("res://art/npcs/npc_ant_surveyor.png")
			if nm.contains("鷲"): return _load_tex("res://art/npcs/npc_eagle_surveyor.png")
			if nm.contains("蝶"): return _load_tex("res://art/npcs/npc_butterfly.png")
			if nm.contains("たんぽぽ"): return _load_tex("res://art/npcs/npc_dandelion.png")
			if nm.contains("カエル"): return _load_tex("res://art/npcs/npc_frog_phone.png")
			if nm.contains("馬"): return _load_tex("res://art/npcs/npc_horse.png")
			if nm.contains("ミソサザイ"): return _load_tex("res://art/npcs/npc_wren.png")
			if nm.contains("鳩"): return _load_tex("res://art/npcs/npc_dove.png")
			if nm.contains("犬"): return _load_tex("res://art/npcs/npc_dog.png")
			if nm.contains("猫"): return _load_tex("res://art/npcs/npc_cat.png")
			if nm.contains("座長"): return _load_tex("res://art/npcs/npc_owl_ringmaster.png")
			if nm.contains("雄鶏"): return _load_tex("res://art/npcs/npc_rooster_crowd.png")
			if nm.contains("ふくろう"): return _load_tex("res://art/npcs/npc_owl.png")
			if nm.contains("脳"): return _load_tex("res://art/npcs/npc_brain.png")
			if nm.contains("ウサギ"): return _load_tex("res://art/npcs/npc_hare.png")
			if nm.contains("ひばり"): return _load_tex("res://art/npcs/npc_lark.png")
			if nm.contains("砂時計"): return _load_tex("res://art/npcs/npc_hourglass.png")
			return _load_tex("res://art/npcs/npc_generic.png")
		_:
			return null


func refresh_object_visibility() -> void:
	for obj in map_objects:
		var sp: Sprite2D = obj.get("sprite")
		if sp == null:
			continue
		var ch: String = str(obj.get("ch", ""))
		var x: int = int(obj.get("x", 0))
		var y: int = int(obj.get("y", 0))
		var nm: String = str(obj.get("name", ""))
		var vis = true
		var solid = ch in ["@", "B", "S", "y", "b", "c", "k", "n", "r", "F", "T", "G"]

		if ch in ["*", "l"]:
			vis = false
			solid = false

		# Map-specific visibility & state updates
		if ch == "i" and nm.contains("かのうせい"):
			var oflag: String = "orb_got_%s_%d_%d" % [Game.map_id, x, y]
			vis = not bool(Game.get_flag(oflag))
			solid = false
		if Game.map_id == "m00_hakoniwa":
			if ch == "@" and nm.contains("太陽"):
				sp.texture = _load_tex("res://art/npcs/npc_moon.png" if Game.is_night else "res://art/npcs/npc_sun.png")
			if ch == "k" and x == 9 and y == 2:
				vis = Game.chapter >= 4 and Game.get_sign_count() >= 38
				solid = vis
			if ch == "c" and x == 6 and y == 3:
				vis = Game.chapter >= 4
				solid = vis
		elif Game.map_id == "m10_meadow":
			if ch == "T" and Game.get_flag("ch1_rou_joined"):
				vis = false
				solid = false
			if ch == "@" and nm.contains("プロレ") and Game.get_flag("ch1_rou_joined"):
				vis = false
				solid = false
			if ch == "H" and not Game.get_flag("ch1_boss_done"):
				vis = false
			if (x == 54 and y == 20) or (x == 46 and y == 28):
				vis = Game.is_night and not Game.get_flag("sub_nojika_done")
				solid = vis and ch == "@"
		elif Game.map_id == "m11_web":
			if ch == "@" and nm.contains("ミソサザイ") and Game.get_flag("ch1_wren_freed"):
				vis = false
				solid = false
			if ch == "B" and Game.get_flag("ch1_boss_done"):
				vis = false
				solid = false
			if ch == "b" and x == 20 and y == 2:
				vis = Game.get_flag("ch1_boss_done")
				solid = vis
			if ch == "D" and x == 27 and y == 3:
				var unlocked = bool(Game.get_flag("ch1_boss_done"))
				sp.texture = _load_tex("res://art/npcs/obj_gate.png")
				vis = not unlocked
				solid = not unlocked
		elif Game.map_id == "m20_dovecote_2f":
			if ch == "E" and x == 25 and y == 2:
				vis = Game.get_flag("ch2_boss_done")
		elif Game.map_id == "m21_hell":
			if ch == "B" and Game.get_flag("ch2_boss_done"):
				vis = false
				solid = false
			if ch == "D" and x == 12 and y == 26:
				vis = Game.is_carrying_soul_lamp
		elif Game.map_id == "m30_gate":
			if ch == "G" and x == 15 and y == 12:
				vis = not Game.get_flag("ch3_dog_fed")
				solid = vis
			if ch == "@" and nm.contains("迷子"):
				vis = Game.get_flag("ch3_dog_fed") and not Game.get_flag("ch3_kami_joined")
				solid = vis
			if ch == "i" and nm.contains("パンくず"):
				var cflag = "crumb_%d_%d" % [x, y]
				vis = not Game.get_flag(cflag)
		elif Game.map_id == "m32_throne":
			if ch == "b" and x == 13 and y == 11:
				vis = Game.get_flag("ch3_boss_done")
				solid = vis
			if ch == "E" and x == 12 and y == 2:
				vis = Game.get_flag("ch3_boss_done")
		elif Game.map_id == "m40_shore":
			if ch == "B" and nm.contains("守銭奴") and Game.get_flag("sub_shusendo_done"):
				vis = false
				solid = false
			if (x == 30 and y == 27) or (x == 33 and y == 28) or (x == 36 and y == 28) or nm.contains("ひばりの羽"):
				vis = tide_is_low
			if x == 33 and y == 28 and Game.get_flag("eq_seidou"):
				vis = false
			if obj.has("feather_idx") and Game.get_flag("s18_feather_%d" % int(obj["feather_idx"])):
				vis = false
		elif Game.map_id == "m60_sunanosoko":
			if ch == "B" and nm.contains("天秤") and Game.get_flag("post_tenbin_done"):
				vis = false
				solid = false
			if ch == "G" and x == 20 and y == 9:
				vis = not Game.get_flag("post_tenbin_done")
				solid = vis
			if ch == "B" and nm.contains("製作者") and Game.get_flag("post_archetype_done"):
				vis = false
				solid = false
			if ch == "@" and nm.contains("番人"):
				vis = Game.get_flag("post_archetype_done")
				solid = vis
		elif Game.map_id == "m61_cheese":
			if ch == "k" and nm.begins_with("ここに ソフィスト"):
				vis = bool(Game.get_flag("dio_kingdom_done"))
				solid = vis
			if ch == "@" and nm == "ソフィスト・ディオニュソス" and Game.get_flag("dio_kingdom_done"):
				vis = false
				solid = false
		elif Game.map_id == "m14_church":
			if ch == "B":
				vis = bool(Game.get_flag("sub_kekkon_done")) and not bool(Game.get_flag("sub_opt_church_done"))
				solid = vis
			if ch == "@" and nm.contains("ノミ"):
				vis = Game.is_night
				solid = vis
			if ch == "b" and x == 24 and y == 14:
				vis = Game.get_flag("sub_kekkon_done")
				solid = vis
			if ch == "@" and nm.contains("恋人たちの像"):
				var steps: Array = [31, 33, 35, 38, 40]
				var si: int = clampi(int(Game.get_flag("sub_kekkon_push", 0)), 0, steps.size() - 1)
				if Game.get_flag("sub_kekkon_statue"):
					si = steps.size() - 1
				obj["x"] = steps[si]
				sp.position = Vector2(int(steps[si]) * TILE + 8, y * TILE + 8)
		elif Game.map_id == "m12_windfarm" and ch == "B" and Game.get_flag("sub_opt_windfarm_done"):
			vis = false
			solid = false
		elif Game.map_id == "m13_greenhouse" and ch == "B" and Game.get_flag("sub_opt_greenhouse_done"):
			vis = false
			solid = false
		elif Game.map_id == "m22_belltower" and ch == "B" and Game.get_flag("sub_opt_belltower_done"):
			vis = false
			solid = false
		elif Game.map_id == "m33_observatory" and ch == "B" and Game.get_flag("sub_opt_observatory_done"):
			vis = false
			solid = false
		elif Game.map_id == "m41_lighthouse" and ch == "B" and Game.get_flag("sub_opt_lighthouse_done"):
			vis = false
			solid = false
		elif Game.map_id == "m42_sunken_choir" and ch == "B" and Game.get_flag("sub_opt_sunken_choir_done"):
			vis = false
			solid = false

		# バベルの塔（m90）と はこにわの 入口
		if BabelEvents.is_babel(Game.map_id):
			var bbv: Array = BabelEvents.visibility_for(ch, nm, x, y)
			if bbv.size() == 2:
				vis = bool(bbv[0])
				solid = bool(bbv[1])
		if Game.map_id == "m00_hakoniwa" and ch == "D" and nm.contains("バベルの塔"):
			vis = BabelEvents.is_open()
			solid = false
		if Game.map_id == "m00_hakoniwa" and nm == "れんが焼きの 窯":
			vis = BabelEvents.is_open()
			solid = vis

		# 火葬場（m25）
		if KasouEvents.is_kasou(Game.map_id):
			var ksv: Array = KasouEvents.visibility_for(ch, nm)
			if ksv.size() == 2:
				vis = bool(ksv[0])
				solid = bool(ksv[1])

		# ひびわれた殻の台所（m35）
		if KaraEvents.is_kara(Game.map_id):
			var krv: Array = KaraEvents.visibility_for(ch, nm)
			if krv.size() == 2:
				vis = bool(krv[0])
				solid = bool(krv[1])

		# 原罪の落ちる川（m24）
		if GenzaiEvents.is_genzai(Game.map_id):
			var gzv: Array = GenzaiEvents.visibility_for(ch, nm)
			if gzv.size() == 2:
				vis = bool(gzv[0])
				solid = bool(gzv[1])

		# テムズ川（m23）
		if ThamesEvents.is_thames(Game.map_id):
			var thv: Array = ThamesEvents.visibility_for(ch, nm)
			if thv.size() == 2:
				vis = bool(thv[0])
				solid = bool(thv[1])

		# 北朝鮮（m26）
		if KitachousenEvents.is_kitachousen(Game.map_id):
			var nkv: Array = KitachousenEvents.visibility_for(ch, nm)
			if nkv.size() == 2:
				vis = bool(nkv[0])
				solid = bool(nkv[1])

		# 幕間うぶすな（m40 の舟・m80〜m82）
		if Game.map_id == "m40_shore" or UbusunaEvents.is_ubusuna_map(Game.map_id):
			var ubv: Array = UbusunaEvents.visibility_for(Game.map_id, ch, nm, x, y, sp)
			if ubv.size() == 2:
				vis = bool(ubv[0])
				solid = bool(ubv[1])
		if Game.map_id == "m82_kujibiki" and ch == "@" and nm.contains("産婆"):
			var mk_clr: bool = bool(Game.get_flag("mk_done")) or bool(Game.get_flag("mk_boss_done")) or Game.zukan_enemies_defeated.has("b_mk_sanba")
			vis = mk_clr
			solid = mk_clr

		# Collected sand grains, babes, chests
		if ch == "s":
			if Game.get_flag("sand_%s_%d_%d" % [Game.map_id, x, y]):
				vis = false
		if ch == "m":
			var bflag = _babe_flag_for(Game.map_id, nm, x, y)
			if Game.get_flag(bflag):
				vis = false
		if ch == "c":
			if BabelEvents.is_babel(Game.map_id) and BabelEvents.chest_opened(x, y):
				sp.texture = _load_tex("res://art/npcs/obj_pot_open.png")
			if Game.get_flag("chest_%s_%d_%d" % [Game.map_id, x, y]):
				sp.texture = _load_tex("res://art/npcs/obj_pot_open.png")

		sp.visible = vis
		obj["visible"] = vis
		obj["solid"] = solid


func _babe_flag_for(mid: String, nm: String, x: int, y: int) -> String:
	var idx = nm.find("babe_")
	if idx >= 0:
		var rest = nm.substr(idx)
		var end_i = rest.find("（")
		if end_i > 0:
			rest = rest.substr(0, end_i)
		return rest.strip_edges()
	return "babe_%s_%d_%d" % [mid, x, y]


func _rebuild_followers() -> void:
	for fs in follower_sprites:
		fs.queue_free()
	follower_sprites.clear()
	trail.clear()
	for i in range(60):
		trail.append({"pos": player_pos, "dir": player_dir})
	for i in range(1, Game.party.size()):
		var fs = Sprite2D.new()
		fs.centered = true
		fs.region_enabled = true
		actors_layer.add_child(fs)
		follower_sprites.append(fs)
	_update_follower_sprites()


func _update_player_visual() -> void:
	var ginfo: Dictionary = GachaSystem.skin_dir_info("beni", player_dir)
	if not ginfo.is_empty():
		var gtex: Texture2D = _load_tex(str(ginfo["tex"]))
		if gtex == null:
			gtex = _load_tex(str(ginfo["fallback"]))
		if gtex != null:
			player_sprite.texture = gtex
			player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			player_sprite.region_enabled = false
			player_sprite.flip_h = bool(ginfo["flip_h"])
			var target_g: float = 25.0
			var sc_g: float = target_g / maxf(1.0, float(maxi(gtex.get_width(), gtex.get_height())))
			player_sprite.scale = Vector2(sc_g, sc_g)
			var bob_g: float = absf(sin(anim_timer * 7.5)) * 1.8 if anim_timer > 0.0 else 0.0
			player_sprite.rotation = sin(anim_timer * 7.5) * 0.05 if anim_timer > 0.0 else 0.0
			player_sprite.position = player_pos + Vector2(0, -4.0 - bob_g)
			return
	player_sprite.region_enabled = true
	player_sprite.flip_h = false
	player_sprite.rotation = 0.0
	var skin: String = Game.hero_skin() if Game.has_method("hero_skin") else ("rabbit" if bool(Game.flags.get("skin_rabbit", false)) else ("meerkat" if bool(Game.flags.get("horror_mode", false)) else "beni"))
	var path = "res://art/characters/chr_%s_field_rage.png" % skin if Game.rage >= 50 else "res://art/characters/chr_%s_field.png" % skin
	var tex: Texture2D = _load_tex(path)
	player_sprite.texture = tex
	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var frame = int(anim_timer * 6.0) % 3
	var fw: float = float(tex.get_width()) / 3.0 if tex != null else 32.0
	var fh: float = float(tex.get_height()) / 4.0 if tex != null else 32.0
	player_sprite.region_rect = Rect2(frame * fw, player_dir * fh, fw, fh)
	var target_px: float = 22.0
	player_sprite.scale = Vector2(target_px / maxf(1.0, fw), target_px / maxf(1.0, fh))
	player_sprite.position = player_pos + Vector2(0, -2.0)


func _update_follower_sprites() -> void:
	for i in range(follower_sprites.size()):
		var p_idx = i + 1
		if p_idx >= Game.party.size():
			break
		var cid: String = str(Game.party[p_idx]["id"])
		var fs = follower_sprites[i]
		var trail_idx = clampi((i + 1) * 14, 0, trail.size() - 1)
		var sample: Dictionary = trail[trail_idx]
		var fdir: int = int(sample["dir"])
		var fginfo: Dictionary = GachaSystem.skin_dir_info(cid, fdir)
		if not fginfo.is_empty():
			var fgtex: Texture2D = _load_tex(str(fginfo["tex"]))
			if fgtex == null:
				fgtex = _load_tex(str(fginfo["fallback"]))
			if fgtex != null:
				fs.texture = fgtex
				fs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				fs.region_enabled = false
				fs.flip_h = bool(fginfo["flip_h"])
				var fsc_g: float = 24.0 / maxf(1.0, float(maxi(fgtex.get_width(), fgtex.get_height())))
				fs.scale = Vector2(fsc_g, fsc_g)
				var fbob: float = absf(sin(anim_timer * 7.5 + float(i) * 1.1)) * 1.5 if anim_timer > 0.0 else 0.0
				fs.rotation = sin(anim_timer * 7.5 + float(i) * 1.1) * 0.045 if anim_timer > 0.0 else 0.0
				fs.position = sample["pos"] + Vector2(0, -4.0 - fbob)
				continue
		fs.region_enabled = true
		fs.flip_h = false
		fs.rotation = 0.0
		var frame = int(anim_timer * 6.0) % 3
		var tex_path = ""
		var fh = 32
		var sc = 0.56
		match cid:
			"rou":
				tex_path = "res://art/characters/chr_rou_field.png"
				fh = 48
				sc = 0.58
			"koorogi":
				tex_path = "res://art/characters/chr_koorogi_field.png"
				fh = 32
				sc = 0.55
			"kami":
				var in_night_side = Game.is_night or (Game.map_id == "m31_corridor" and player_pos.x >= 35 * TILE)
				if in_night_side:
					tex_path = "res://art/characters/chr_kami_field_light.png"
					fh = 32
					sc = 0.58
				else:
					tex_path = "res://art/characters/chr_kami_field_human.png"
					fh = 56
					sc = 0.58
		fs.texture = _load_tex(tex_path)
		fs.region_rect = Rect2(frame * 32, fdir * fh, 32, fh)
		fs.scale = Vector2(sc, sc)
		fs.position = sample["pos"] + Vector2(0, -(float(fh) * sc - 16.0) * 0.45)


func _run_post_load_events() -> void:
	var auto_ev: String = str(Game.pending_transition.get("auto_event", ""))
	Game.pending_transition.clear()
	if auto_ev != "":
		await event_manager.run_auto_event(auto_ev)
	elif Game.map_id == "m00_hakoniwa" and not Game.get_flag("prologue_intro_seen"):
		await event_manager.run_auto_event("0-1")
	elif Game.map_id == "m10_meadow" and not Game.get_flag("ch1_intro_seen"):
		await event_manager.run_auto_event("1-1")
	elif Game.map_id == "m20_dovecote_1f" and not Game.get_flag("ch2_intro_seen"):
		await event_manager.run_auto_event("2-1")
	elif Game.map_id == "m21_hell" and not Game.get_flag("ch2_hell_intro_seen"):
		await event_manager.run_auto_event("2-5")
	elif Game.map_id == "m30_gate" and not Game.get_flag("ch3_intro_seen"):
		await event_manager.run_auto_event("3-1")
	elif Game.map_id == "m31_corridor" and not Game.get_flag("ch3_corridor_intro_seen"):
		await event_manager.run_auto_event("3-4")
	elif Game.map_id == "m40_shore" and not Game.get_flag("ch4_intro_seen"):
		await event_manager.run_auto_event("4-1")
	elif Game.map_id == "m60_sunanosoko" and not Game.get_flag("ch5_intro_seen"):
		await event_manager.run_auto_event("5-1")
	elif Game.map_id == "m15_sanctuary" and not Game.get_flag("intro_m15_sanctuary_done"):
		await event_manager.run_auto_event("intro_sanctuary")
	elif Game.map_id == "m62_roulettenburg" and not Game.get_flag("intro_m62_roulettenburg_done"):
		await event_manager.run_auto_event("intro_roulettenburg")
	elif Game.map_id == "m90_babel" and not Game.get_flag("intro_m90_babel_done"):
		await event_manager.run_auto_event("intro_babel")
	elif Game.map_id == "m50_hakoniwa_end":
		await event_manager.run_ending_sequence()
	elif UbusunaEvents.is_ubusuna_map(Game.map_id):
		await event_manager.ubu.on_map_loaded()
	if Game.map_id != "m50_hakoniwa_end" and not Game.in_event and not Game.in_battle and GachaSystem.can_claim_login():
		await event_manager.open_gacha_ui("login")


# =========================================================
# ホラーモード（名前「ミヤ」）
# 画面の 暗がり・赤・ささやき と、列の いちばん うしろに ときどき つく 黒い かげ
# =========================================================
var _horror_shadow: Sprite2D = null
var _horror_shadow_t: float = 0.0
var _horror_shadow_next: float = 20.0

func _setup_horror() -> void:
	var ov = load("res://scripts/ui/horror_overlay.gd").new()
	ov.layer = 9
	add_child(ov)
	_horror_shadow = Sprite2D.new()
	_horror_shadow.centered = true
	_horror_shadow.region_enabled = true
	_horror_shadow.modulate = Color(0, 0, 0, 0)
	actors_layer.add_child(_horror_shadow)
	_horror_shadow_next = randf_range(12.0, 25.0)


func _horror_process(delta: float) -> void:
	if _horror_shadow == null or player_sprite == null:
		return
	var idx: int = clampi(Game.party.size() * 14 + 10, 0, trail.size() - 1)
	if trail.is_empty():
		return
	if _horror_shadow_t > 0.0:
		_horror_shadow_t -= delta
		var sample: Dictionary = trail[idx]
		var tex: Texture2D = player_sprite.texture
		_horror_shadow.texture = tex
		_horror_shadow.region_rect = Rect2(player_sprite.region_rect.position.x, int(sample["dir"]) * player_sprite.region_rect.size.y, player_sprite.region_rect.size.x, player_sprite.region_rect.size.y)
		_horror_shadow.scale = player_sprite.scale * 1.08
		_horror_shadow.position = sample["pos"] + Vector2(0, -2.0)
		var a: float = minf(1.0, _horror_shadow_t) * (0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.03))
		_horror_shadow.modulate = Color(0.02, 0.0, 0.0, a)
		if _horror_shadow_t <= 0.0:
			_horror_shadow.modulate.a = 0.0
	elif not (Game.in_battle or Game.in_event or Game.in_menu):
		_horror_shadow_next -= delta
		if _horror_shadow_next <= 0.0:
			_horror_shadow_next = randf_range(25.0, 60.0)
			_horror_shadow_t = randf_range(3.0, 6.0)


func _record_current_bgm_if_new() -> void:
	if Game.in_menu:
		return
	var cur_b: String = AudioManager.current_bgm_id
	if cur_b == "" or cur_b == _last_recorded_bgm or not cur_b.begins_with("bgm_"):
		return
	_last_recorded_bgm = cur_b
	if Game.has_method("mark_bgm_heard"):
		Game.mark_bgm_heard(cur_b, true)
		return
	var g_heard: Variant = Game.settings.get("bgms_heard", {})
	var g_dict: Dictionary = g_heard if g_heard is Dictionary else {}
	if not g_dict.has(cur_b):
		g_dict[cur_b] = true
		Game.settings["bgms_heard"] = g_dict
		if SaveManager != null:
			SaveManager.save_settings()


func _draw_max_lb_auras(nd: Node2D) -> void:
	var t_now: float = float(Time.get_ticks_msec()) * 0.001
	var spots: Array = [["beni", player_pos]]
	for i in range(follower_sprites.size()):
		var p_idx: int = i + 1
		if p_idx < Game.party.size() and is_instance_valid(follower_sprites[i]):
			spots.append([str(Game.party[p_idx]["id"]), follower_sprites[i].position + Vector2(0, 4.0)])
	for sp_item in spots:
		var cid: String = str(sp_item[0])
		var pos: Vector2 = sp_item[1]
		var lb_b: Dictionary = GachaSystem.char_lb_bonus(cid)
		var au: int = int(lb_b.get("aura", 0))
		if au <= 0:
			continue
		var col: Color = Color.from_hsv(fmod(t_now * 0.45, 1.0), 0.58, 1.0, 0.55) if au >= 2 else Color(1.0, 0.88, 0.34, 0.48)
		nd.draw_arc(pos + Vector2(0, 4.0), 11.5 + sin(t_now * 4.0) * 1.4, 0.0, TAU, 24, col, 1.4)
		for k in range(4 if au >= 2 else 3):
			var a: float = t_now * (3.2 if au >= 2 else 2.2) + float(k) * TAU / float(4 if au >= 2 else 3)
			var p: Vector2 = pos + Vector2(cos(a) * 12.0, sin(a) * 6.0 - 2.0)
			var sc: Color = Color.from_hsv(fmod(t_now * 0.55 + float(k) * 0.25, 1.0), 0.55, 1.0, 0.90) if au >= 2 else Color(1.0, 0.96, 0.62, 0.85)
			nd.draw_circle(p, 1.8, sc)


func _process(delta: float) -> void:
	_record_current_bgm_if_new()
	var _an: Node2D = get_node_or_null("MaxLBAuraFX") as Node2D
	if _an != null:
		_an.queue_redraw()
	if _horror_shadow != null:
		_horror_process(delta)
	if _world_crown_msg_pending:
		_show_world_crown_msg_when_idle()
	if event_manager != null and event_manager.thames != null and ThamesEvents.is_thames(Game.map_id):
		event_manager.thames.process(delta)
	if event_manager != null and event_manager.kasou != null and KasouEvents.is_kasou(Game.map_id):
		event_manager.kasou.process(delta)
	if event_manager != null and event_manager.babel != null and BabelEvents.is_babel(Game.map_id):
		event_manager.babel.process(delta)
	if event_manager != null and event_manager.genzai != null and GenzaiEvents.is_genzai(Game.map_id):
		event_manager.genzai.process(delta)
	if event_manager != null and event_manager.casino != null and CasinoEvents.is_casino(Game.map_id):
		event_manager.casino.process(delta)
	if event_manager != null and event_manager.kitachousen != null and KitachousenEvents.is_kitachousen(Game.map_id):
		event_manager.kitachousen.process(delta)
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
	if _warp_input_lock > 0.0:
		_warp_input_lock -= delta
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false

	_update_feathers(delta)
	_update_gimmicks(delta)
	_update_ambient_fx(delta)

	if Game.in_battle or Game.in_event or Game.in_menu or Game.map_id == "m50_hakoniwa_end" or _warp_input_lock > 0.0:
		interact_prompt_panel.visible = false
		return

	if jumping:
		_process_jump(delta)
		return

	# Toggle Minimap (すなのめ) with Tab
	if Input.is_action_just_pressed("battle_info"):
		minimap_overlay.visible = not minimap_overlay.visible
		if minimap_overlay.visible:
			minimap_overlay.update_state(Game.map_id, Game.player_tile)
			AudioManager.play_se("se_map_open")
		else:
			AudioManager.play_se("se_menu_close")
		return

	if minimap_overlay.visible:
		interact_prompt_panel.visible = false
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("ok"):
			minimap_overlay.visible = false
			AudioManager.play_se("se_menu_close")
		return

	# Open Menu (X / Esc)
	if Input.is_action_just_pressed("cancel"):
		open_main_menu()
		return

	# Gaze (V / Android まなざし): unlocked after Kami joins (Game.can_gaze())
	if _gaze_radar_cd > 0.0:
		_gaze_radar_cd = maxf(0.0, _gaze_radar_cd - delta)
	if Game.can_gaze() and Input.is_action_just_pressed("gaze") and _gaze_radar_cd <= 0.0:
		_gaze_radar_cd = 1.4
		AudioManager.play_se("se_gaze_on")
		_trigger_gaze_radar()
	var want_gaze = Game.can_gaze() and (Input.is_action_pressed("gaze") or _touch_gaze_on)
	if want_gaze != gaze_active:
		gaze_active = want_gaze
		gaze_overlay.visible = gaze_active
		map_renderer.gaze_active = gaze_active
		map_renderer.queue_redraw()
		_update_hud()

	# Jump (C) across 1-tile thread gap 'g'
	if Game.can_jump() and Input.is_action_just_pressed("jump"):
		if _try_jump():
			return

	# Interact (Z / Enter)
	if Input.is_action_just_pressed("ok"):
		_try_interact()
		return

	# 8-way Movement
	var is_moving_now: bool = false
	var is_dash_now: bool = false
	var dir_vec = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if BabelEvents.mirror_now():
		dir_vec.x = -dir_vec.x  # バベルの塔「鏡文字の階」：左右が 逆
	if dir_vec.length() > 0.15:
		dir_vec = dir_vec.normalized()
		if abs(dir_vec.x) > abs(dir_vec.y):
			player_dir = 2 if dir_vec.x > 0 else 1
			Game.player_facing = Vector2i(1 if dir_vec.x > 0 else -1, 0)
		else:
			player_dir = 0 if dir_vec.y > 0 else 3
			Game.player_facing = Vector2i(0, 1 if dir_vec.y > 0 else -1)
		var is_dash = Input.is_action_pressed("dash") != bool(Game.settings.get("auto_dash", false))
		is_dash_now = is_dash
		var spd = WALK_SPEED * (DASH_MULT if is_dash else 1.0)
		var prev_pos = player_pos
		var step = dir_vec * spd * delta
		_move_with_collision(step)
		anim_timer += delta * (1.4 if is_dash else 1.0)
		if player_pos.distance_to(prev_pos) > 0.05:
			is_moving_now = true
			_step_se_timer -= delta
			if _step_se_timer <= 0.0:
				var is_outdoor = Game.map_id in ["m00_hakoniwa", "m10_meadow", "m40_shore"]
				AudioManager.play_se_varied("se_step_grass" if is_outdoor else "se_step_stone", 0.09, 0.45)
				_step_se_timer = 0.21 if is_dash else 0.31
		if trail.is_empty() or trail[0]["pos"].distance_to(player_pos) >= 1.5:
			trail.push_front({"pos": player_pos, "dir": player_dir})
			if trail.size() > 80:
				trail.pop_back()
	else:
		anim_timer = 0.0
		_step_se_timer = 0.05

	_update_exploration_fx(delta, is_dash_now, is_moving_now)
	_update_player_visual()
	_update_follower_sprites()
	_update_interact_prompt()

	# Camera follow (except fixed diorama m00/m50)
	if Game.map_id != "m00_hakoniwa" and Game.map_id != "m50_hakoniwa_end":
		var cam_offset = Vector2(randf_range(-2, 2), randf_range(-2, 2)) if shake_timer > 0.0 else Vector2.ZERO
		camera.position = player_pos + cam_offset
	elif shake_timer > 0.0:
		camera.offset = Vector2(randf_range(-2, 2), randf_range(-2, 2))
	else:
		camera.offset = Vector2.ZERO


var _step_se_timer: float = 0.0


func _move_with_collision(step: Vector2) -> void:
	var nx = Vector2(player_pos.x + step.x, player_pos.y)
	if _can_stand_at(nx):
		player_pos.x = nx.x
	else:
		_on_bump(Vector2i(int(floor(nx.x / TILE)), int(floor(nx.y / TILE))), Vector2i(signi(int(sign(step.x))), 0))
	var ny = Vector2(player_pos.x, player_pos.y + step.y)
	if _can_stand_at(ny):
		player_pos.y = ny.y
	else:
		_on_bump(Vector2i(int(floor(ny.x / TILE)), int(floor(ny.y / TILE))), Vector2i(0, signi(int(sign(step.y)))))

	var cur_tile = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	if cur_tile != last_tile:
		last_tile = cur_tile
		Game.player_tile = cur_tile
		_on_entered_tile(cur_tile)


func _can_stand_at(pos: Vector2) -> bool:
	# Check 4 corners of small 8x8 foot hitbox
	var r = 4.0
	for off in [Vector2(-r, -r), Vector2(r, -r), Vector2(-r, r), Vector2(r, r)]:
		var tx = int(floor((pos.x + off.x) / TILE))
		var ty = int(floor((pos.y + off.y) / TILE))
		if not _is_tile_passable(tx, ty):
			return false
	return true


func _is_tile_passable(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= map_renderer.map_w or ty >= map_renderer.map_h:
		return false
	var ch = map_renderer.get_char_at(tx, ty)
	if ch in ["#", "~", " ", "g"]:
		return false
	if ch == "w" and not tide_is_low and Game.map_id == "m40_shore":
		return false
	if ch == "+" and Game.map_id == "m31_corridor" and Game.party_has_status("doubt"):
		return false
	if ch == "?" and not gaze_active:
		return false
	if (ch == "A" or ch == "N") and not UbusunaEvents.tile_passable(ch):
		return false
	if push_boxes.has(Vector2i(tx, ty)):
		return false
	# Block north of y=10 in m30 until Kami joins
	if Game.map_id == "m30_gate" and ty < 10 and not Game.get_flag("ch3_kami_joined"):
		return false
	# Block Glass Greenhouse entrance in m10 until Prole (rou) joins
	if Game.map_id == "m10_meadow" and tx == 56 and ty == 2 and not Game.get_flag("ch1_rou_joined") and not Game.has_party_member("rou"):
		return false
	# Check solid objects
	for obj in map_objects:
		if obj.get("solid", false) and int(obj["x"]) == tx and int(obj["y"]) == ty:
			return false
	return true


func _on_bump(tile: Vector2i, push_dir: Vector2i) -> void:
	# Invisible wall in m00 -> feather scatter + glass tap SE + first-time 0-2 dialogue
	if Game.map_id == "m00_hakoniwa" and map_renderer.get_char_at(tile.x, tile.y) == "~":
		_spawn_feather(player_pos)
		AudioManager.play_se_varied("se_wall_bump", 0.08, 0.75)
		if not Game.get_flag("m00_bumped_wall"):
			Game.set_flag("m00_bumped_wall", true)
			event_manager.run_m00_wall_bump()
	# Helpful hint if bumping m10_meadow Greenhouse entrance before Prole joins
	if Game.map_id == "m10_meadow" and tile == Vector2i(56, 2) and not Game.get_flag("ch1_rou_joined") and not Game.has_party_member("rou"):
		show_toast("プロレが 仲間になるまで ガラスの温室には 入れない")
	# Helpful hint if bumping m30_gate north barrier before talking to Kami (迷子)
	if Game.map_id == "m30_gate" and tile.y < 10 and not Game.get_flag("ch3_kami_joined"):
		show_toast("門の すぐ右にいる「迷子」に はなしかけよう")
	# うぶすな：朝だけ／夜だけの 通り道
	if Game.map_id == "m80_ubusuna":
		var bch = map_renderer.get_char_at(tile.x, tile.y)
		if bch == "A" and Game.is_night:
			show_toast("あさの 通り道は、よるは 鎧戸が しまっている（とりのすの「うまれの鐘」で 朝に）")
		elif bch == "N" and not Game.is_night:
			show_toast("よるの 通り道の 柵は、あさは ねむっている（とりのすの「うまれの鐘」で 夜に）")
	# Push wooden crate in m20
	if push_boxes.has(tile) and push_dir != Vector2i.ZERO:
		var dest = tile + push_dir
		if _is_tile_passable(dest.x, dest.y):
			var sp: Sprite2D = push_boxes[tile]
			push_boxes.erase(tile)
			push_boxes[dest] = sp
			sp.position = Vector2(dest.x * TILE + 8, dest.y * TILE + 8)
			AudioManager.play_se_varied("se_box_push", 0.08, 0.9)


func _try_jump() -> bool:
	var cur = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	var mid_t = cur + Game.player_facing
	var land_t = cur + Game.player_facing * 2
	if map_renderer.get_char_at(mid_t.x, mid_t.y) == "g" and _is_tile_passable(land_t.x, land_t.y):
		jumping = true
		jump_from = player_pos
		jump_to = Vector2(land_t.x * TILE + 8, land_t.y * TILE + 8)
		jump_t = 0.0
		AudioManager.play_se("se_jump")
		return true
	return false


func _process_jump(delta: float) -> void:
	jump_t += delta * 3.8
	if jump_t >= 1.0:
		jumping = false
		player_pos = jump_to
		last_tile = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
		Game.player_tile = last_tile
		player_sprite.position = player_pos
		AudioManager.play_se("se_land")
		_on_entered_tile(last_tile)
		return
	var p = jump_from.lerp(jump_to, jump_t)
	var arc = sin(jump_t * PI) * 12.0
	player_pos = p
	player_sprite.position = p - Vector2(0, arc)


func _on_entered_tile(tile: Vector2i) -> void:
	# 1. Invisible step-on triggers ('l') — must run even though their sprite is hidden!
	for obj in map_objects:
		var ch: String = str(obj["ch"])
		var ox: int = int(obj["x"])
		var oy: int = int(obj["y"])
		if ch == "l" and event_manager.can_trigger_tile_event(obj):
			var hit = false
			if Game.map_id == "m20_dovecote_2f" and ox == 25 and oy == 25:
				hit = (tile.x >= 18 and tile.x <= 33 and tile.y >= 21 and tile.y <= 29)
			elif Game.map_id == "m21_hell_cockpit" and ox == 7 and oy == 5:
				hit = (tile.x == ox and tile.y == oy)
			elif Game.map_id == "m30_gate" and ox == 15 and oy == 8:
				hit = (abs(tile.x - ox) <= 3 and abs(tile.y - oy) <= 1)
			else:
				hit = (abs(tile.x - ox) <= 2 and abs(tile.y - oy) <= 2)
			if hit:
				event_manager.trigger_tile_event(obj)
				return

	# テムズ川：橋（わたるべからず）・川（はじめて 入ったとき）
	if ThamesEvents.is_thames(Game.map_id) and event_manager.thames.on_entered_tile(tile):
		return

	# 幕間うぶすな：m40 の舟に はじめて 近づいたとき
	if UbusunaEvents.should_call_boat(tile):
		event_manager.ubu.call_boat()
		return

	# 2. Auto-collect sand grains 's', tear babes 'm', and portals
	for obj in map_objects:
		if not obj.get("visible", true):
			continue
		if int(obj["x"]) == tile.x and int(obj["y"]) == tile.y:
			var ch: String = str(obj["ch"])
			if ch == "s":
				event_manager.collect_sand_grain(obj)
				return
			elif ch == "m":
				event_manager.collect_babe_object(obj)
				return
			elif ch in ["E", "D", "^", "v", "H", "h"] and _portal_cooldown <= 0.0:
				event_manager.trigger_portal(obj)
				return

	# m00: return to center (9,6) after night (0-2b) triggers 0-3 whisper!
	if Game.map_id == "m00_hakoniwa" and Game.is_night and not Game.get_flag("prologue_done"):
		if abs(tile.x - 9) <= 1 and abs(tile.y - 6) <= 1:
			event_manager.run_auto_event("0-3")
			return

	# 2. Random encounter step count
	var dbg_no_enc: bool = bool(Game.settings.get("debug_mode", false)) and bool(Game.settings.get("debug_no_encounter", false))
	if not dbg_no_enc and Game.can_encounter_on(Game.map_id, tile):
		var ch = map_renderer.get_char_at(tile.x, tile.y)
		var step_val = 0.5 if (Game.map_id == "m10_meadow" and ch == "=") else 1.0
		half_step_accum += step_val
		if half_step_accum >= 1.0:
			half_step_accum -= 1.0
			Game.step_count += 1
			Game.steps_until_encounter -= 1
			if Game.steps_until_encounter <= 0:
				Game.roll_next_encounter_steps()
				_trigger_random_encounter()


func _try_interact() -> void:
	var cur = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	var front = cur + Game.player_facing

	# Check standing tile first for orbs/sand/poems/items/portals
	for obj in map_objects:
		if not obj.get("visible", true):
			continue
		if int(obj["x"]) == cur.x and int(obj["y"]) == cur.y:
			var ch: String = str(obj["ch"])
			if ch == "m":
				event_manager.collect_babe_object(obj)
				return
			elif ch == "s":
				event_manager.collect_sand_grain(obj)
				return
			elif ch in ["p", "i", "E", "D", "^", "v", "H", "h"]:
				event_manager.interact_object(obj)
				return

	# Check Wild Deer in front
	if deer_tile == front and deer_sprite != null and deer_sprite.visible:
		event_manager.interact_wild_deer()
		return

	# Check front tile objects (including m/s collectibles!)
	for obj in map_objects:
		if not obj.get("visible", true):
			continue
		if int(obj["x"]) == front.x and int(obj["y"]) == front.y:
			var ch: String = str(obj["ch"])
			if ch == "m":
				event_manager.collect_babe_object(obj)
				return
			elif ch == "s":
				event_manager.collect_sand_grain(obj)
				return
			event_manager.interact_object(obj)
			return

	# Also check 1 tile further if standing next to m00 tin sun across '~'
	if Game.map_id == "m00_hakoniwa" and cur == Vector2i(10, 2) and Game.player_facing == Vector2i(0, -1):
		for obj in map_objects:
			if int(obj["x"]) == 10 and int(obj["y"]) == 1:
				event_manager.interact_object(obj)
				return


func _update_gimmicks(delta: float) -> void:
	if shake_timer > 0.0:
		shake_timer -= delta

	# Chapter 2: Dovecote 10-second tremor & crate shift
	if Game.map_id == "m20_dovecote_1f" or Game.map_id == "m20_dovecote_2f":
		tremor_timer += delta
		if tremor_timer >= 10.0:
			tremor_timer = 0.0
			shake_timer = 0.45
			_shift_dovecote_boxes()

	# Chapter 2: Hell Soul Lamp darkness
	if Game.map_id == "m21_hell":
		darkness_overlay.visible = true
		darkness_overlay.color = Color(0.02, 0.02, 0.05, 0.30 if Game.is_carrying_soul_lamp else 0.72)
	elif Game.map_id == "m10_meadow" and Game.is_night:
		darkness_overlay.visible = true
		darkness_overlay.color = Color(0.04, 0.05, 0.16, 0.46)
	elif Game.map_id == "m00_hakoniwa" and Game.is_night:
		darkness_overlay.visible = true
		darkness_overlay.color = Color(0.04, 0.05, 0.16, 0.36)
	elif Game.map_id == "m81_tokoyoru" or (Game.map_id == "m80_ubusuna" and Game.is_night):
		darkness_overlay.visible = true
		darkness_overlay.color = Color(0.04, 0.05, 0.16, 0.44)
	else:
		darkness_overlay.visible = false

	# Chapter 3: Corridor doubt bridge refresh
	if Game.map_id == "m31_corridor":
		var d_now = Game.party_has_status("doubt")
		if d_now != map_renderer.doubt_active:
			map_renderer.doubt_active = d_now
			map_renderer.queue_redraw()

	# Chapter 4: Shore tide timer (20s low tide / 15s high tide)
	if Game.map_id == "m40_shore":
		tide_timer += delta
		var limit = 20.0 if tide_is_low else 15.0
		if tide_timer >= limit:
			tide_timer = 0.0
			tide_is_low = not tide_is_low
			map_renderer.tide_is_low = tide_is_low
			map_renderer.queue_redraw()
			refresh_object_visibility()
			# Gently move player off 'w' if tide comes in
			var ct = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
			if not tide_is_low and map_renderer.get_char_at(ct.x, ct.y) == "w":
				player_pos.y = 25 * TILE + 8
		_update_gimmick_label()


func _shift_dovecote_boxes() -> void:
	var dirs = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var keys = push_boxes.keys()
	for pos in keys:
		if not push_boxes.has(pos):
			continue
		var d: Vector2i = dirs[randi() % dirs.size()]
		var nxt: Vector2i = pos + d
		var p_tile = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
		var ch_nxt = map_renderer.get_char_at(nxt.x, nxt.y)
		if ch_nxt in ["^", "v", "E", "D", "H", "h"]:
			continue
		if Game.map_id == "m20_dovecote_1f" and nxt.y >= 10:
			continue
		if nxt != p_tile and _is_tile_passable(nxt.x, nxt.y):
			var sp: Sprite2D = push_boxes[pos]
			push_boxes.erase(pos)
			push_boxes[nxt] = sp
			sp.position = Vector2(nxt.x * TILE + 8, nxt.y * TILE + 8)


func _spawn_feather(pos: Vector2) -> void:
	var f = ColorRect.new()
	f.size = Vector2(4, 2)
	f.color = Color(0.92, 0.25, 0.25, 0.95)
	f.position = pos
	fx_layer.add_child(f)
	_feather_particles.append({"node": f, "vel": Vector2(randf_range(-20, 20), randf_range(-25, -10)), "life": 0.9})


func _update_feathers(delta: float) -> void:
	for i in range(_feather_particles.size() - 1, -1, -1):
		var fp: Dictionary = _feather_particles[i]
		fp["life"] = float(fp["life"]) - delta
		var nd: ColorRect = fp["node"]
		nd.position += fp["vel"] * delta
		fp["vel"].y += 35.0 * delta
		nd.modulate.a = clampf(float(fp["life"]), 0.0, 1.0)
		if float(fp["life"]) <= 0.0:
			nd.queue_free()
			_feather_particles.remove_at(i)


func _trigger_random_encounter() -> void:
	var table = Data.get_encounter_table(Game.map_id)
	if table.is_empty():
		return
	var total_w = 0
	for entry in table:
		total_w += int(entry.get("weight", 1))
	var r = randi_range(1, maxi(1, total_w))
	var acc = 0
	var chosen: Array = table[0]["enemies"]
	for entry in table:
		acc += int(entry.get("weight", 1))
		if r <= acc:
			chosen = entry["enemies"]
			break
	start_battle(chosen, false, "")


func start_battle(enemy_ids: Array, is_boss: bool = false, special_mode: String = "") -> Dictionary:
	Game.in_battle = true
	AudioManager.play_se("se_encounter")
	var bscene: PackedScene = load("res://scenes/battle/battle_scene.tscn")
	_active_battle = bscene.instantiate()
	add_child(_active_battle)
	_active_battle.start_battle(enemy_ids, is_boss, special_mode)
	var outcome: Dictionary = await _active_battle.battle_finished
	_active_battle.queue_free()
	_active_battle = null
	Game.in_battle = false
	if outcome.get("result", "") == "defeat" and BabelEvents.is_babel(Game.map_id):
		# バベルの塔では ゲームオーバーに しない（はこにわへ 落ちて もどる）
		event_manager.babel.on_defeat()
		return outcome
	if outcome.get("result", "") == "defeat" and special_mode != "trial_boss" and not special_mode.begins_with("ult_") and special_mode != "lose_ok":
		get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/gameover.tscn")
		return outcome
	if outcome.get("result", "") == "victory" and BabelEvents.is_babel(Game.map_id):
		event_manager.babel.after_victory()
	elif outcome.get("result", "") == "victory" and BabelEvents.is_open() and special_mode != "trial_boss" and not special_mode.begins_with("ult_"):
		# 塔が ひらいたあとは、塔の 外の 戦いでも ときどき 刻印れんがを ひろう
		var mx_lv := 1
		for m in Game.party:
			mx_lv = maxi(mx_lv, int(m.get("lv", 1)))
		var bmsg: String = BRICKS.roll_drop(mx_lv, 0.4 if is_boss else 0.05, 1 if is_boss else 0)
		if bmsg != "":
			show_toast(bmsg)
	if outcome.get("result", "") == "final_victory":
		Game.zukan_enemies_defeated["b_yaldabaoth"] = true
		Game.set_flag("final_done", true)
		Game.change_to_field("m50_hakoniwa_end", Vector2i(9, 6), "ending")
		return outcome
	AudioManager.play_bgm(_get_bgm_for_map_safe(Game.map_id))
	_update_player_visual()
	_update_hud()
	return outcome


func open_main_menu() -> void:
	if Game.in_menu or Game.in_battle or Game.in_event:
		return
	Game.in_menu = true
	AudioManager.play_se("se_menu_open")
	var mscene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	_active_menu = mscene.instantiate()
	add_child(_active_menu)
	await _active_menu.closed
	_active_menu.queue_free()
	_active_menu = null
	Game.in_menu = false
	_rebuild_followers()
	_update_hud()


func open_shop() -> void:
	Game.in_menu = true
	var sscene: PackedScene = load("res://scenes/ui/shop_ui.tscn")
	_active_shop = sscene.instantiate()
	add_child(_active_shop)
	_active_shop.open_shop(dialogue_box)
	await _active_shop.closed
	_active_shop.queue_free()
	_active_shop = null
	Game.in_menu = false
	_update_hud()


func open_book(book_id: String) -> void:
	Game.in_menu = true
	var bscene: PackedScene = load("res://scenes/ui/book_reader.tscn")
	_active_book = bscene.instantiate()
	add_child(_active_book)
	_active_book.open_book(book_id)
	await _active_book.closed
	_active_book.queue_free()
	_active_book = null
	Game.in_menu = false
	# Companion reaction after reading book
	var b: Dictionary = Data.books.get(book_id, {})
	var reacts: Array = b.get("reactions", [])
	if reacts.size() > 0:
		var lines: Array = []
		for r in reacts:
			if r is Dictionary:
				var spk: String = str(r.get("speaker", ""))
				if spk == "プロレ" and not Game.has_party_member("rou"): continue
				if spk == "なめくじ" and not Game.has_party_member("koorogi"): continue
				if spk == "神" and not Game.has_party_member("kami"): continue
				lines.append({"type": "say", "speaker": spk, "text": str(r.get("text", ""))})
			elif r is String:
				var raw_s: String = str(r).strip_edges()
				if raw_s == "":
					continue
				# Split consecutive parenthetical entries like （プロレ：…）（なめくじ：…）
				var parts = raw_s.replace("）（", "\n").split("\n")
				for part in parts:
					var seg: String = str(part).strip_edges()
					if seg.begins_with("（"):
						seg = seg.substr(1)
					if seg.ends_with("）"):
						seg = seg.substr(0, seg.length() - 1)
					seg = seg.strip_edges()
					if seg == "":
						continue
					# Handle slash-separated companion quotes (e.g., book_02)
					if seg.contains("プロレ：") and seg.contains("／"):
						for sub in seg.split("／"):
							_append_book_reaction_line(lines, str(sub).strip_edges())
					else:
						_append_book_reaction_line(lines, seg)
		if lines.size() > 0:
			await dialogue_box.play_lines(lines)


func _append_book_reaction_line(lines: Array, seg: String) -> void:
	var colon_i = seg.find("：")
	if colon_i > 0 and colon_i < 18:
		var spk: String = seg.substr(0, colon_i).strip_edges()
		var txt: String = seg.substr(colon_i + 1).strip_edges()
		# Strip leading narrative notes before speaker name (e.g. "仲間はまだいない。読んだあと、針金のかかし")
		var comma_i = spk.rfind("、")
		if comma_i >= 0:
			spk = spk.substr(comma_i + 1).strip_edges()
		var dot_i = spk.rfind("。")
		if dot_i >= 0:
			spk = spk.substr(dot_i + 1).strip_edges()
		if spk == "プロレ" and not Game.has_party_member("rou"): return
		if spk == "なめくじ" and not Game.has_party_member("koorogi"): return
		if spk == "神" and not Game.has_party_member("kami"): return
		lines.append({"type": "say", "speaker": spk, "text": txt})
	else:
		lines.append({"type": "stage", "text": seg})


func _on_three_eyes(pos_norm: Vector2, duration: float) -> void:
	var tex1 = _load_tex("res://art/events/ev_mittsunome.png")
	var tex2 = _load_tex("res://art/events/ev_mittsunome_blink.png")
	if tex1 == null:
		return
	three_eyes_sprite.texture = tex1
	three_eyes_sprite.position = Vector2(pos_norm.x * 540.0, pos_norm.y * 280.0)
	three_eyes_sprite.visible = true
	await get_tree().create_timer(duration * 0.55).timeout
	if is_instance_valid(three_eyes_sprite):
		three_eyes_sprite.texture = tex2 if tex2 != null else tex1
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(three_eyes_sprite):
		three_eyes_sprite.texture = tex1
	await get_tree().create_timer(duration * 0.35).timeout
	if is_instance_valid(three_eyes_sprite):
		three_eyes_sprite.visible = false


func _on_achievement(title: String) -> void:
	toast_label.text = "★ しるし：%s" % title
	toast_panel.visible = true
	toast_timer = 3.5
	AudioManager.play_se("se_babe")


func _on_game_state_changed() -> void:
	refresh_object_visibility()
	_check_map_clear_reward()
	_update_hud()


func _make_hud_bar(val: int, max_v: int, col: Color, w: int = 72) -> ProgressBar:
	var pb = ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(w, 5)
	pb.max_value = maxi(1, max_v)
	pb.value = clampi(val, 0, maxi(1, max_v))
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.11, 0.16, 0.95)
	var fg = StyleBoxFlat.new()
	fg.bg_color = col
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb


func _update_hud() -> void:
	# Rebuild compact Party HP + Rage visual bars
	if party_hud_box != null:
		for c in party_hud_box.get_children():
			c.queue_free()
		for m in Game.party:
			var cid: String = str(m["id"])
			var st = StatsCompat.get_member_stats(m)
			var cur_hp = int(m["hp"])
			var max_hp = int(st["max_hp"])
			var row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			party_hud_box.add_child(row)
			var nm_l = Label.new()
			nm_l.custom_minimum_size = Vector2(50, 12)
			nm_l.add_theme_font_size_override("font_size", 9)
			nm_l.text = Game.get_member_display_name(cid)
			row.add_child(nm_l)
			var ratio = float(cur_hp) / float(maxi(1, max_hp))
			var col = Color(0.32, 0.78, 0.44) if ratio > 0.5 else (Color(0.92, 0.74, 0.26) if ratio > 0.25 else Color(0.88, 0.24, 0.26))
			row.add_child(_make_hud_bar(cur_hp, max_hp, col, 58))
			var num_l = Label.new()
			num_l.add_theme_font_size_override("font_size", 9)
			num_l.text = "%d/%d" % [cur_hp, max_hp]
			row.add_child(num_l)
			if cid == "beni" and (Game.rage > 0 or Game.get_flag("prologue_done")):
				var rrow = HBoxContainer.new()
				rrow.add_theme_constant_override("separation", 4)
				party_hud_box.add_child(rrow)
				var rl = Label.new()
				rl.custom_minimum_size = Vector2(50, 10)
				rl.add_theme_font_size_override("font_size", 8)
				rl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.48))
				rl.text = "いかり"
				rrow.add_child(rl)
				rrow.add_child(_make_hud_bar(Game.rage, 100, Color(0.90, 0.20, 0.24), 58))
				var rnum = Label.new()
				rnum.add_theme_font_size_override("font_size", 8)
				rnum.text = "%d" % Game.rage
				rrow.add_child(rnum)
			elif cid == "rou":
				var rrow2 = HBoxContainer.new()
				rrow2.add_theme_constant_override("separation", 4)
				party_hud_box.add_child(rrow2)
				var rl2 = Label.new()
				rl2.custom_minimum_size = Vector2(50, 10)
				rl2.add_theme_font_size_override("font_size", 8)
				rl2.add_theme_color_override("font_color", Color(0.86, 0.62, 0.42))
				rl2.text = "いかり(鉄)"
				rrow2.add_child(rl2)
				rrow2.add_child(_make_hud_bar(Game.rou_rage, 100, Color("#8A4B2A"), 58))
				var rnum2 = Label.new()
				rnum2.add_theme_font_size_override("font_size", 8)
				rnum2.text = "%d" % Game.rou_rage
				rrow2.add_child(rnum2)

	var nm: String = BabelEvents.display_name() if Game.map_id == "m90_babel" else ("ルーレッテンブルク" if Game.map_id == "m62_roulettenburg" else ("運命の選択" if Game.map_id == "m15_sanctuary" else ("北朝鮮（革命法学広場）" if Game.map_id == "m26_kitachousen" else SaveManager.get_map_display_name(Game.map_id))))
	if Game.is_night and (Game.map_id == "m00_hakoniwa" or Game.map_id == "m10_meadow"):
		nm += "（よる）"
	map_name_label.text = "%s  |  %dびろびろ" % [nm, Game.birobiro]

	_update_gimmick_label()

	if minimap_overlay != null and minimap_overlay.visible:
		minimap_overlay.update_state(Game.map_id, Game.player_tile)


func show_toast(msg: String) -> void:
	if toast_label == null or toast_panel == null:
		return
	toast_label.text = msg
	toast_panel.visible = true
	# 高さは 文に あわせて のばす（前の しらせの 高さを のこさない）
	toast_panel.offset_bottom = toast_panel.offset_top + 32
	toast_panel.reset_size()
	toast_timer = clampf(2.6 + float(msg.length() - 24) * 0.05, 2.6, 4.0)


func _show_area_banner(mid: String) -> void:
	if hud_layer == null:
		return
	var old_b = hud_layer.get_node_or_null("AreaEntryBanner")
	if old_b != null:
		old_b.queue_free()
	var nm: String = BabelEvents.display_name() if mid == "m90_babel" else ("ルーレッテンブルク" if mid == "m62_roulettenburg" else ("運命の選択" if mid == "m15_sanctuary" else ("北朝鮮（革命法学広場）" if mid == "m26_kitachousen" else SaveManager.get_map_display_name(mid))))
	if nm == "":
		return
	var panel = PanelContainer.new()
	panel.name = "AreaEntryBanner"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(165, 42)
	panel.size = Vector2(310, 42)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.06, 0.095, 0.92)
	sb.border_color = Color(0.86, 0.72, 0.44, 0.95)
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)

	var vb_b = VBoxContainer.new()
	vb_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_b.add_theme_constant_override("separation", 1)
	panel.add_child(vb_b)

	var sub_l = Label.new()
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.add_theme_font_size_override("font_size", 8)
	sub_l.add_theme_color_override("font_color", Color(0.84, 0.71, 0.44, 0.92))
	sub_l.text = "回 回 ──  Τ Ο Π Ο Σ  ── 回 回"
	vb_b.add_child(sub_l)

	var lbl = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.97, 0.94, 0.84))
	lbl.text = "◇  %s  ◇" % nm
	vb_b.add_child(lbl)

	panel.modulate.a = 0.0
	hud_layer.add_child(panel)
	var tw = panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.65)
	tw.tween_property(panel, "modulate:a", 0.0, 0.55)
	tw.tween_callback(panel.queue_free)


func _update_gimmick_label() -> void:
	if gimmick_label == null:
		return
	var g_parts: Array = []
	if _near_uncollected:
		g_parts.append("☆ ちかくに ひかりの気配")
	if Game.win_streak >= 2:
		g_parts.append("★ %d連勝" % Game.win_streak)
	if Game.map_id == "m21_hell" and Game.is_carrying_soul_lamp:
		g_parts.append("魂の灯：点灯")
	if Game.map_id == "m31_corridor" and gaze_active:
		g_parts.append("まなざし中")
	if Game.map_id == "m40_shore":
		var rem = int(ceil((20.0 if tide_is_low else 15.0) - tide_timer))
		g_parts.append("ひきしお（のこり%dびょう）" % rem if tide_is_low else "みちしお（のこり%dびょう）" % rem)
	if Game.map_id == "m62_roulettenburg":
		g_parts.append("ルーレッテン・コイン：%d枚" % CasinoEvents.coins())
	if Game.map_id == "m26_kitachousen":
		if KitachousenEvents.is_all_cleared():
			g_parts.append("★ 革命法学・全8章制覇（最高規範・回想編解放）")
		elif KitachousenEvents.is_chapter_done(1):
			g_parts.append("革命法学裁判：%d／8章 制覇（次は第%d章）" % [KitachousenEvents.cleared_chapter_count(), KitachousenEvents.next_chapter()])
		else:
			g_parts.append("革命法学・第1章 証拠：%d／3" % KitachousenEvents.evidence_count())
	var obj_short: String = Game.get_short_objective()
	if obj_short != "":
		g_parts.append("もくてき：" + obj_short)
	gimmick_label.text = " / ".join(g_parts)
	gimmick_label.visible = g_parts.size() > 0


func _is_touch_ui() -> bool:
	return Game.is_android or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func _update_interact_prompt() -> void:
	if interact_prompt_panel == null:
		return
	var touch: bool = _is_touch_ui()
	var cur = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	var front = cur + Game.player_facing
	var prompt_txt = ""

	# Check jumpable thread gap 'g'
	if Game.can_jump():
		var land_t = cur + Game.player_facing * 2
		if map_renderer.get_char_at(front.x, front.y) == "g" and _is_tile_passable(land_t.x, land_t.y):
			prompt_txt = "▶ とぶ（糸のきれめを こえる）" if touch else "[C] とぶ（糸のきれめを こえる）"

	# Check standing-on orbs/sand/poems/items
	if prompt_txt == "":
		for obj in map_objects:
			if not obj.get("visible", true): continue
			if int(obj["x"]) == cur.x and int(obj["y"]) == cur.y and obj["ch"] in ["m", "s", "p", "i"]:
				prompt_txt = _label_for_interact_obj(obj)
				break

	# Check wild deer in front
	if prompt_txt == "" and deer_tile == front and deer_sprite != null and deer_sprite.visible:
		prompt_txt = "▶ はなす：さまよう野鹿（ぜんかいふく）" if touch else "[Z] はなす：さまよう野鹿（ぜんかいふく）"

	# Check front tile objects
	if prompt_txt == "":
		for obj in map_objects:
			if not obj.get("visible", true): continue
			if int(obj["x"]) == front.x and int(obj["y"]) == front.y:
				prompt_txt = _label_for_interact_obj(obj)
				break

	# m00 tin sun across invisible border
	if prompt_txt == "" and Game.map_id == "m00_hakoniwa" and cur == Vector2i(10, 2) and Game.player_facing == Vector2i(0, -1):
		var sun_nm: String = "ブリキの月" if Game.is_night else "ブリキの太陽"
		prompt_txt = ("▶ はなす：%s" % sun_nm) if touch else ("[Z] はなす：%s" % sun_nm)

	interact_prompt_panel.visible = prompt_txt != ""
	if prompt_txt != "":
		interact_prompt_label.text = prompt_txt


func _label_for_interact_obj(obj: Dictionary) -> String:
	var ch: String = str(obj.get("ch", ""))
	var nm: String = str(obj.get("name", "")).split("（")[0]
	var pfx: String = "▶ " if _is_touch_ui() else "[Z] "
	match ch:
		"@":
			if Game.map_id == "m62_roulettenburg" and (nm.contains("スロット") or nm.contains("ルーレット") or nm.contains("ブラックジャック") or nm.contains("ポーカー")):
				return pfx + "あそぶ：%s" % nm
			if nm == "うんめい" or nm.contains("かのうせい孵化機"):
				return pfx + "紡ぐ：うんめい"
			if nm.contains("どらまつるぎー") or nm.contains("すがた見の鏡"):
				return pfx + "着替える：どらまつるぎー"
			if nm == "れきし" or nm.contains("日々の記帳台"):
				return pfx + "ひらく：れきし"
			return pfx + "はなす：%s" % nm
		"B": return pfx + "いどむ：%s" % nm
		"S": return pfx + "やすむ／移動／試練：とりのす"
		"y": return pfx + "かいもの：ガラガラヘビの八百屋"
		"b": return pfx + "よむ：%s" % nm
		"c": return pfx + "あける：すなのつぼ"
		"k": return pfx + "よむ：%s" % (nm if nm != "" else "かんばん")
		"p": return pfx + "よむ：詩句"
		"m": return pfx + "ひろう：なみだのみどりご"
		"s": return pfx + "ひろう：すなつぶ"
		"n": return pfx + "しらべる：%s" % nm
		"r": return pfx + "はしる：ランニングマシン"
		"F": return pfx + "のぞく：大きな花"
		"i": return pfx + "ひろう／しらべる：%s" % nm
		"G": return pfx + "しらべる：%s" % nm
		"T": return pfx + "しらべる：道具の山"
		"E", "D": return pfx + "入る：%s" % (nm if nm != "" else "入口")
		_: return ""


func _update_hint_text() -> void:
	if _is_touch_ui():
		hint_label.text = "左パッド：いどう　右ボタン：しらべる・とぶ・まなざし・メニュー"
	else:
		hint_label.text = Game.get_control_hint("field") + "　Tab：すなのめ"


func _init_ambient_particles() -> void:
	_ambient_particles.clear()
	for i in range(28):
		_ambient_particles.append({
			"x": randf_range(0.0, 640.0),
			"y": randf_range(0.0, 360.0),
			"vx": randf_range(-10.0, 12.0),
			"vy": randf_range(-14.0, 10.0),
			"r": randf_range(1.1, 2.6),
			"phase": randf_range(0.0, TAU),
			"kind": i % 2,
		})


func _update_ambient_fx(delta: float) -> void:
	_ambient_time += delta
	# Subtle living bob/breathe on poems, sand grains, oddities, and bosses
	for obj in map_objects:
		if not bool(obj.get("visible", true)):
			continue
		var ch: String = str(obj.get("ch", ""))
		if ch in ["p", "s", "n", "B"]:
			var sp: Sprite2D = obj.get("sprite", null)
			if sp != null and is_instance_valid(sp):
				if not obj.has("_base_y"):
					obj["_base_y"] = sp.position.y
				var amp = 1.6 if ch in ["p", "s"] else (1.2 if ch == "n" else 1.0)
				var ph = float(int(obj.get("x", 0)) * 3 + int(obj.get("y", 0)) * 7) * 0.4
				sp.position.y = float(obj["_base_y"]) + sin(_ambient_time * 2.6 + ph) * amp

	if _ambient_overlay == null:
		return
	var mid = Game.map_id
	for pt in _ambient_particles:
		var vx: float = float(pt["vx"])
		var vy: float = float(pt["vy"])
		if mid.begins_with("m21") or mid == "m60_sunanosoko":
			vy = -absf(vy) - 7.0
		elif mid.begins_with("m12") or mid.begins_with("m43"):
			vx = absf(vx) + 18.0
			vy = sin(_ambient_time * 2.0 + float(pt["phase"])) * 6.0
		elif mid == "m70_kouhaku":
			vy = absf(vy) + 5.0
			vx = sin(_ambient_time * 1.8 + float(pt["phase"])) * 10.0
		else:
			vx = sin(_ambient_time * 0.9 + float(pt["phase"])) * 8.0
			vy = cos(_ambient_time * 0.7 + float(pt["phase"])) * 6.0
		pt["x"] = fposmod(float(pt["x"]) + vx * delta, 640.0)
		pt["y"] = fposmod(float(pt["y"]) + vy * delta, 360.0)
	_ambient_overlay.queue_redraw()


func _on_ambient_draw() -> void:
	if _ambient_overlay == null:
		return
	var sz = _ambient_overlay.size
	var mid = Game.map_id
	# Subtle cinematic storybook edge vignette
	var v_col = Color(0.02, 0.01, 0.04, 0.14)
	_ambient_overlay.draw_rect(Rect2(0, 0, sz.x, 14), v_col)
	_ambient_overlay.draw_rect(Rect2(0, sz.y - 14, sz.x, 14), v_col)
	_ambient_overlay.draw_rect(Rect2(0, 14, 14, sz.y - 28), v_col)
	_ambient_overlay.draw_rect(Rect2(sz.x - 14, 14, 14, sz.y - 28), v_col)

	# Per-map ambient particle palette
	var col_a = Color(0.98, 0.92, 0.65, 0.42)
	var col_b = Color(0.92, 0.96, 0.85, 0.34)
	if mid.begins_with("m21"):
		col_a = Color(1.0, 0.48, 0.22, 0.55)
		col_b = Color(1.0, 0.78, 0.34, 0.42)
	elif mid.begins_with("m20") or mid.begins_with("m22"):
		col_a = Color(0.96, 0.96, 1.0, 0.40)
		col_b = Color(0.84, 0.86, 0.94, 0.30)
	elif mid.begins_with("m3"):
		col_a = Color(0.82, 0.88, 1.0, 0.52)
		col_b = Color(1.0, 0.94, 0.68, 0.44)
	elif mid.begins_with("m4"):
		col_a = Color(0.96, 0.72, 0.76, 0.42)
		col_b = Color(0.76, 0.90, 1.0, 0.36)
	elif mid == "m60_sunanosoko":
		col_a = Color(1.0, 0.88, 0.52, 0.62)
		col_b = Color(0.74, 0.86, 1.0, 0.48)
	elif mid == "m70_kouhaku":
		col_a = Color(0.98, 0.28, 0.34, 0.55)
		col_b = Color(0.98, 0.97, 0.94, 0.55)

	var sx = sz.x / 640.0
	var sy = sz.y / 360.0
	for pt in _ambient_particles:
		var pulse = 0.55 + 0.45 * sin(_ambient_time * 3.0 + float(pt["phase"]))
		var base_c: Color = col_a if int(pt["kind"]) == 0 else col_b
		var c = Color(base_c.r, base_c.g, base_c.b, base_c.a * pulse)
		var px = float(pt["x"]) * sx
		var py = float(pt["y"]) * sy
		var r = float(pt["r"]) * maxf(1.0, minf(sx, sy) * 0.75)
		_ambient_overlay.draw_circle(Vector2(px, py), r, c)


# =========================================================
# EXPLORATION FUN: Lucky Sand Spots, Proximity Glint, Dash Dust & Companion Banter
# =========================================================
func _spawn_lucky_spots(mid: String, spawn_tile: Vector2i) -> void:
	for sp in _lucky_spots:
		var nd: Node = sp.get("node", null)
		if nd != null and is_instance_valid(nd):
			nd.queue_free()
	_lucky_spots.clear()
	_near_uncollected = false
	if mid in ["m00_hakoniwa", "m50_hakoniwa_end", "m21_hell_under", "m21_hell_cockpit"]:
		return
	var md = Data.get_map_data(mid)
	var mw: int = int(md.get("w", 20))
	var mh: int = int(md.get("h", 12))
	if mw < 22:
		return
	var occupied: Dictionary = {}
	for obj in md.get("objects", []):
		occupied["%d_%d" % [int(obj.get("x", 0)), int(obj.get("y", 0))]] = true
	var candidates: Array = []
	for y in range(2, mh - 2):
		for x in range(2, mw - 2):
			if Vector2i(x, y).distance_to(spawn_tile) < 5.0:
				continue
			if occupied.has("%d_%d" % [x, y]):
				continue
			var ch = map_renderer.get_char_at(x, y)
			if ch in [".", ",", ":", "%"]:
				candidates.append(Vector2i(x, y))
	if candidates.is_empty():
		return
	var count = clampi(int(floor(float(mw) / 18.0)), 2, 3)
	for _i in range(count):
		if candidates.is_empty():
			break
		var idx = randi() % candidates.size()
		var tpos: Vector2i = candidates[idx]
		candidates.remove_at(idx)
		var glow = ColorRect.new()
		glow.size = Vector2(6, 6)
		glow.color = Color(1.0, 0.90, 0.42, 0.85)
		glow.position = Vector2(tpos.x * TILE + 5, tpos.y * TILE + 5)
		fx_layer.add_child(glow)
		_lucky_spots.append({"tile": tpos, "node": glow, "phase": randf() * TAU})


func _update_exploration_fx(delta: float, is_dash_now: bool, is_moving_now: bool) -> void:
	# 1. Pulse shimmering lucky sand spots & check pickup
	var cur_t = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	for i in range(_lucky_spots.size() - 1, -1, -1):
		var sp: Dictionary = _lucky_spots[i]
		sp["phase"] = float(sp["phase"]) + delta * 5.0
		var nd: ColorRect = sp["node"]
		if nd != null and is_instance_valid(nd):
			var p = 0.45 + 0.55 * absf(sin(float(sp["phase"])))
			nd.modulate.a = p
			nd.scale = Vector2(0.85 + 0.35 * p, 0.85 + 0.35 * p)
		var st: Vector2i = sp["tile"]
		if st == cur_t:
			_collect_lucky_spot(sp)
			_lucky_spots.remove_at(i)

	# 2. Dash dust puffs behind Beni
	if is_dash_now and is_moving_now:
		_dash_dust_timer -= delta
		if _dash_dust_timer <= 0.0:
			_dash_dust_timer = 0.14
			_spawn_dash_dust(player_pos + Vector2(0, 4))
	else:
		_dash_dust_timer = 0.05

	# 3. Treasure proximity glint sensor (within 4 tiles of uncollected secrets)
	_glint_timer -= delta
	if _glint_timer <= 0.0:
		_glint_timer = 0.85
		var found_near = false
		var best_dist = 999.0
		var best_pos = Vector2.ZERO
		for obj in map_objects:
			var ch: String = str(obj.get("ch", ""))
			var ox: int = int(obj.get("x", 0))
			var oy: int = int(obj.get("y", 0))
			var is_uncol = false
			if ch == "c" and not Game.get_flag("chest_%s_%d_%d" % [Game.map_id, ox, oy]):
				is_uncol = true
			elif ch == "s" and not Game.get_flag("sand_%s_%d_%d" % [Game.map_id, ox, oy]):
				is_uncol = true
			elif ch == "p":
				var pm = Data.get_poem_at(Game.map_id, ox, oy)
				if not pm.is_empty() and not Game.get_flag(str(pm.get("id", ""))):
					is_uncol = true
			elif ch == "b":
				var bk = Data.get_book_at(Game.map_id, ox, oy)
				if not bk.is_empty() and not Game.get_flag(str(bk.get("flag", ""))):
					is_uncol = true
			elif ch == "n":
				var od = Data.get_oddity_at(Game.map_id, ox, oy)
				if not od.is_empty() and not Game.is_oddity_found(str(od.get("id", ""))):
					is_uncol = true
			if is_uncol:
				var d = Vector2(cur_t).distance_to(Vector2(ox, oy))
				if d <= 4.2 and d < best_dist:
					best_dist = d
					found_near = true
					best_pos = Vector2(ox * TILE + 8, oy * TILE + 4)
		if found_near:
			_spawn_glint_spark(best_pos)
		if found_near != _near_uncollected:
			_near_uncollected = found_near
			_update_gimmick_label()

	# 4. Occasional companion travel banter while exploring
	if is_moving_now and Game.party.size() >= 2 and not Game.in_event and not Game.in_battle and not Game.in_menu:
		_banter_timer -= delta
		if _banter_timer <= 0.0:
			_banter_timer = randf_range(52.0, 78.0)
			_try_companion_banter()

	# 5. Guiding Butterfly flutter toward nearest uncollected secret
	_update_guide_butterfly(delta)


func _collect_lucky_spot(sp: Dictionary) -> void:
	var nd: Node = sp.get("node", null)
	var pos = Vector2(int(sp["tile"].x) * TILE + 8, int(sp["tile"].y) * TILE + 8)
	if nd != null and is_instance_valid(nd):
		nd.queue_free()
	AudioManager.play_se("se_pickup")
	for _k in range(6):
		_spawn_glint_spark(pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)))
	var roll = randi_range(1, 100)
	if roll <= 10:
		Game.unspent_sand_grains += 1
		show_toast("☆ ひかりのすなだまり！ なんと『すなつぶ』を 1つぶ みつけた！")
	elif roll <= 42:
		var bonus_b = randi_range(20, 45) + Game.chapter * 12
		Game.birobiro += bonus_b
		show_toast("☆ ひかりのすなだまり！ %d びろびろを ひろった！" % bonus_b)
	elif roll <= 66:
		var vegs = ["i_kyuuri", "i_tomato", "i_nasu", "i_ninjin", "i_daikon"]
		var vid: String = vegs[randi() % vegs.size()]
		var sz_r = randi_range(1, 100)
		var sz = "small" if sz_r <= 45 else ("medium" if sz_r <= 82 else "large")
		Game.add_item(vid, 1, sz)
		show_toast("☆ ひかりのすなだまり！ %s を みつけた！" % Game.get_item_display_name(Game.item_key(vid, sz)))
	elif roll <= 84:
		Game.next_battle_bonus_joy += 2
		show_toast("☆ ひかりのすなだまり！ つぎの戦闘で よろこびの糸+2 の祝福！")
	else:
		for m in Game.party:
			var st = StatsCompat.get_member_stats(m)
			var heal = maxi(1, int(round(float(st["max_hp"]) * 0.20)))
			m["hp"] = mini(int(st["max_hp"]), int(m["hp"]) + heal)
		show_toast("☆ あたたかい砂の風！ みんなのHPが 20% かいふくした！")
	Game.state_changed.emit()


func _spawn_dash_dust(pos: Vector2) -> void:
	var d = ColorRect.new()
	d.size = Vector2(3, 2)
	d.color = Color(0.90, 0.84, 0.72, 0.68)
	d.position = pos + Vector2(randf_range(-3, 3), randf_range(-1, 2))
	fx_layer.add_child(d)
	_feather_particles.append({"node": d, "vel": Vector2(randf_range(-10, 10), randf_range(-12, -4)), "life": 0.36})


func _spawn_glint_spark(pos: Vector2) -> void:
	var g = ColorRect.new()
	g.size = Vector2(3, 3)
	g.color = Color(1.0, 0.94, 0.54, 0.95)
	g.position = pos + Vector2(randf_range(-4, 4), randf_range(-4, 4))
	fx_layer.add_child(g)
	_feather_particles.append({"node": g, "vel": Vector2(randf_range(-8, 8), randf_range(-24, -12)), "life": 0.55})


func _try_companion_banter() -> void:
	var pool: Array = []
	for m in Game.party:
		var cid: String = str(m["id"])
		if cid == "rou":
			pool.append("プロレ「このあたりの風、作業所の糸車より ずっと静かだな……」")
			pool.append("プロレ「無理はするなよ、ベニ。とりのすが見えたら休もう。」")
			pool.append("プロレ「足元の砂が光っていたら、拾っておいて損はないぞ。」")
		elif cid == "koorogi":
			pool.append("なめくじ「ちり、ちり。すなのめ（マップ）を覗くと、取り忘れが分かるよ。」")
			pool.append("なめくじ「なんだか、この場所の匂い……古い本のページみたいだね。」")
			pool.append("なめくじ「連勝が続くと、敵のめずらしい落とし物が出やすい気がするな。」")
		elif cid == "kami":
			pool.append("神「迷子同士、こうして並んで歩くのも 悪くないものだね。」")
			pool.append("神「空が赤いのは、きみが怒りを手放さずにいる証でもあるんだよ。」")
			pool.append("神「遠くで誰かが祈っている声がする……いや、風の音かな。」")
	if pool.is_empty():
		return
	show_toast(str(pool[randi() % pool.size()]))


func _get_uncollected_list(mid: String) -> Dictionary:
	var md = Data.get_map_data(mid)
	var total_cnt: int = 0
	var rem_list: Array = []
	for obj in md.get("objects", []):
		var ch: String = str(obj.get("ch", ""))
		var ox: int = int(obj.get("x", 0))
		var oy: int = int(obj.get("y", 0))
		if ch == "c":
			total_cnt += 1
			if not Game.get_flag("chest_%s_%d_%d" % [mid, ox, oy]):
				rem_list.append({"tile": Vector2i(ox, oy), "label": "すなのつぼ"})
		elif ch == "s":
			total_cnt += 1
			if not Game.get_flag("sand_%s_%d_%d" % [mid, ox, oy]):
				rem_list.append({"tile": Vector2i(ox, oy), "label": "すなつぶ"})
		elif ch == "p":
			var pm = Data.get_poem_at(mid, ox, oy)
			if not pm.is_empty():
				total_cnt += 1
				if not Game.get_flag(str(pm.get("id", ""))):
					rem_list.append({"tile": Vector2i(ox, oy), "label": "詩句"})
		elif ch == "b":
			var bk = Data.get_book_at(mid, ox, oy)
			if not bk.is_empty():
				total_cnt += 1
				if not Game.get_flag(str(bk.get("flag", ""))):
					rem_list.append({"tile": Vector2i(ox, oy), "label": "蔵書"})
		elif ch == "n":
			var od = Data.get_oddity_at(mid, ox, oy)
			if not od.is_empty():
				total_cnt += 1
				if not Game.is_oddity_found(str(od.get("id", ""))):
					rem_list.append({"tile": Vector2i(ox, oy), "label": "ふしぎなもの"})
	return {"total": total_cnt, "remaining": rem_list}


func _compass_dir_jp(dx: float, dy: float) -> String:
	var ang = rad_to_deg(atan2(dy, dx))
	if ang >= -22.5 and ang < 22.5: return "東"
	if ang >= 22.5 and ang < 67.5: return "南東"
	if ang >= 67.5 and ang < 112.5: return "南"
	if ang >= 112.5 and ang < 157.5: return "南西"
	if ang >= 157.5 or ang < -157.5: return "西"
	if ang >= -157.5 and ang < -112.5: return "北西"
	if ang >= -112.5 and ang < -67.5: return "北"
	return "北東"


func _trigger_gaze_radar() -> void:
	# Golden spark ring around Beni
	for k in range(8):
		var a = float(k) * (TAU / 8.0)
		_spawn_glint_spark(player_pos + Vector2(cos(a) * 14.0, sin(a) * 14.0))
	var info = _get_uncollected_list(Game.map_id)
	var rem: Array = info["remaining"]
	var cur_t = Vector2i(int(floor(player_pos.x / TILE)), int(floor(player_pos.y / TILE)))
	# Light up all uncollected items within 12 tiles
	var best_item: Dictionary = {}
	var best_d: float = 9999.0
	for it in rem:
		var tpos: Vector2i = it["tile"]
		var d = Vector2(cur_t).distance_to(Vector2(tpos))
		if d <= 12.0:
			for _s in range(3):
				_spawn_glint_spark(Vector2(tpos.x * TILE + 8, tpos.y * TILE + 6))
		if d < best_d:
			best_d = d
			best_item = it
	if best_item.is_empty():
		if int(info["total"]) > 0:
			show_toast("☆ まなざし：この地の 収集物は すべて 見つかったようだ。")
		return
	var bt: Vector2i = best_item["tile"]
	var dir_s = _compass_dir_jp(float(bt.x - cur_t.x), float(bt.y - cur_t.y))
	var steps_n = maxi(1, int(round(best_d)))
	show_toast("☆ まなざし：%sのほう（約%d歩）に まだ見ぬ『%s』の気配……" % [dir_s, steps_n, str(best_item["label"])])


func _spawn_guide_butterfly(mid: String, spawn_tile: Vector2i) -> void:
	var old_nd: Node = _guide_butterfly.get("node", null)
	if old_nd != null and is_instance_valid(old_nd):
		old_nd.queue_free()
	_guide_butterfly.clear()
	var md = Data.get_map_data(mid)
	var mw: int = int(md.get("w", 20))
	var mh: int = int(md.get("h", 12))
	if mw < 22:
		return
	var info = _get_uncollected_list(mid)
	var rem: Array = info["remaining"]
	if rem.is_empty():
		return
	# Pick a walkable spot 5..11 tiles from spawn
	var cands: Array = []
	for y in range(2, mh - 2):
		for x in range(2, mw - 2):
			var d = Vector2(x, y).distance_to(Vector2(spawn_tile))
			if d >= 4.5 and d <= 11.0:
				var ch = map_renderer.get_char_at(x, y)
				if ch in [".", ",", ":", "%"]:
					cands.append(Vector2i(x, y))
	if cands.is_empty():
		return
	var pick: Vector2i = cands[randi() % cands.size()]
	var b_node = ColorRect.new()
	b_node.size = Vector2(5, 4)
	b_node.color = Color(1.0, 0.78, 0.86, 0.92)
	b_node.position = Vector2(pick.x * TILE + 6, pick.y * TILE + 5)
	fx_layer.add_child(b_node)
	_guide_butterfly = {
		"node": b_node,
		"pos": Vector2(pick.x * TILE + 8, pick.y * TILE + 8),
		"phase": randf() * TAU,
		"guiding": false,
		"target": Vector2.ZERO,
		"timer": 0.0,
		"dust_cd": 0.0,
	}


func _update_guide_butterfly(delta: float) -> void:
	if _guide_butterfly.is_empty():
		return
	var nd: ColorRect = _guide_butterfly.get("node", null)
	if nd == null or not is_instance_valid(nd):
		_guide_butterfly.clear()
		return
	_guide_butterfly["phase"] = float(_guide_butterfly["phase"]) + delta * 9.0
	var ph = float(_guide_butterfly["phase"])
	var bpos: Vector2 = _guide_butterfly["pos"]
	if not bool(_guide_butterfly["guiding"]):
		# Gentle idle hover until Beni gets close
		var hover = Vector2(cos(ph * 0.45) * 4.0, sin(ph) * 3.0)
		nd.position = bpos + hover - Vector2(2.5, 2.0)
		nd.scale = Vector2(0.75 + 0.35 * absf(sin(ph)), 1.0)
		if bpos.distance_to(player_pos) <= TILE * 2.6:
			var info = _get_uncollected_list(Game.map_id)
			var rem: Array = info["remaining"]
			if rem.is_empty():
				nd.queue_free()
				_guide_butterfly.clear()
				return
			var best_pos = Vector2.ZERO
			var best_d = 99999.0
			for it in rem:
				var tp: Vector2i = it["tile"]
				var wp = Vector2(tp.x * TILE + 8, tp.y * TILE + 8)
				var d = bpos.distance_to(wp)
				if d < best_d:
					best_d = d
					best_pos = wp
			_guide_butterfly["guiding"] = true
			_guide_butterfly["target"] = best_pos
			_guide_butterfly["timer"] = 2.4
			AudioManager.play_se("se_cursor")
	else:
		var tgt: Vector2 = _guide_butterfly["target"]
		var to_t = tgt - bpos
		var step_d = 56.0 * delta
		if to_t.length() > 4.0:
			bpos += to_t.normalized() * step_d
		_guide_butterfly["pos"] = bpos
		nd.position = bpos + Vector2(0, sin(ph) * 2.5) - Vector2(2.5, 2.0)
		nd.scale = Vector2(0.7 + 0.45 * absf(sin(ph * 1.4)), 1.0)
		_guide_butterfly["dust_cd"] = float(_guide_butterfly["dust_cd"]) - delta
		if float(_guide_butterfly["dust_cd"]) <= 0.0:
			_guide_butterfly["dust_cd"] = 0.14
			_spawn_glint_spark(bpos)
		_guide_butterfly["timer"] = float(_guide_butterfly["timer"]) - delta
		if float(_guide_butterfly["timer"]) <= 0.0 or bpos.distance_to(tgt) <= 8.0:
			for _k in range(5):
				_spawn_glint_spark(bpos + Vector2(randf_range(-5, 5), randf_range(-5, 5)))
			nd.queue_free()
			_guide_butterfly.clear()
			show_toast("☆ みちびきの蝶が どこかを 指し示して 消えた……")


func toggle_touch_gaze() -> void:
	if not Game.can_gaze():
		return
	AudioManager.play_se("se_gaze_on")
	_trigger_gaze_radar()
	_touch_gaze_on = not _touch_gaze_on
	gaze_active = _touch_gaze_on
	gaze_overlay.visible = gaze_active
	map_renderer.gaze_active = gaze_active
	map_renderer.queue_redraw()
	_update_hud()


func _get_world_collect_progress() -> Dictionary:
	var total_all: int = 0
	var got_all: int = 0
	for m_key in Data.maps.keys():
		var mid: String = str(m_key)
		var info = _get_uncollected_list(mid)
		var t_cnt: int = int(info["total"])
		var r_cnt: int = (info["remaining"] as Array).size()
		total_all += t_cnt
		got_all += maxi(0, t_cnt - r_cnt)
	var pct: int = 0
	if total_all > 0:
		pct = int(floor(float(got_all) * 100.0 / float(total_all)))
	return {"got": got_all, "total": total_all, "pct": pct}


var _world_crown_msg_pending: bool = false
var _world_crown_msg_showing: bool = false


func _show_world_crown_msg_when_idle() -> void:
	if not _world_crown_msg_pending or _world_crown_msg_showing or dialogue_box == null:
		return
	if Game.in_event or Game.in_battle or dialogue_box._active:
		return
	_world_crown_msg_pending = false
	_world_crown_msg_showing = true
	await dialogue_box.show_message("スナノヨの記憶", "【★ 全マップ 100% 完全制覇！！】\n一粒の砂のすみずみまで歩いた こまどりへ、信じられないほど豪華な至宝が贈られた！\n\n★ 最強概念『ひとつぶの王冠（世界のすべて）』（HP+999 / 全能力+777 / はやさ+300 / きざし+200 / 必中 / うた+50% / 開幕糸+3,+3 / びろびろ2倍）\n★ すなつぶ +30　★ 50,000 びろびろ　★ 大きな野菜セット各3個　★ 全員完全回復！")
	_world_crown_msg_showing = false


func _check_map_clear_reward() -> void:
	var mid: String = Game.map_id
	if mid != "" and not Game.get_flag("map_clear_" + mid):
		var info = _get_uncollected_list(mid)
		if int(info["total"]) >= 2 and (info["remaining"] as Array).is_empty():
			Game.set_flag("map_clear_" + mid, true)

	# 10% World Map Exploration Milestones (10%, 20%, ..., 90%) + 100% Grand Treasure!
	var wp = _get_world_collect_progress()
	var pct: int = int(wp["pct"])
	if int(wp["total"]) <= 0:
		return

	var milestone_defs = {
		10: {"sand": 1, "biro": 150, "item": "", "note": ""},
		20: {"sand": 1, "biro": 250, "item": "i_tomato", "note": "大きなトマト×1"},
		30: {"sand": 2, "biro": 350, "item": "", "note": ""},
		40: {"sand": 2, "biro": 500, "item": "i_daikon", "note": "大きなだいこん×1"},
		50: {"sand": 3, "biro": 800, "item": "", "note": "全員HP全回復！", "heal": true},
		60: {"sand": 3, "biro": 1000, "item": "i_ninjin", "note": "大きなにんじん×1"},
		70: {"sand": 4, "biro": 1300, "item": "", "note": ""},
		80: {"sand": 5, "biro": 1800, "item": "i_kabu", "note": "大きなかぶ×1"},
		90: {"sand": 6, "biro": 2500, "item": "", "note": "全員HP全回復！", "heal": true},
	}

	for step_p in [10, 20, 30, 40, 50, 60, 70, 80, 90]:
		var fkey = "world_clear_milestone_%d" % step_p
		if pct >= step_p and not Game.get_flag(fkey):
			Game.set_flag(fkey, true)
			var md: Dictionary = milestone_defs[step_p]
			var s_add = int(md["sand"])
			var b_add = int(md["biro"])
			Game.unspent_sand_grains += s_add
			Game.birobiro += b_add
			var it_id: String = str(md.get("item", ""))
			if it_id != "":
				Game.add_item(it_id, 1, "large")
			if bool(md.get("heal", false)):
				StatsCompat.heal_party_full()
			AudioManager.play_se("se_levelup")
			var extra_s: String = (" ＆ " + str(md["note"])) if str(md["note"]) != "" else ""
			show_toast("★ 世界制覇 %d%% 達成！ 報酬：すなつぶ+%d ＆ %dびろびろ%s" % [step_p, s_add, b_add, extra_s])
			break

	# 100% GRAND TREASURE: Unbelievably luxurious ultimate reward!
	if pct >= 100 and not Game.get_flag("world_clear_milestone_100"):
		Game.set_flag("world_clear_milestone_100", true)
		Game.grant_equip("eq_world_sand_crown")
		Game.unspent_sand_grains += 30
		Game.birobiro += 50000
		for vid in ["i_tomato", "i_daikon", "i_ninjin", "i_kabu"]:
			Game.add_item(vid, 3, "large")
		StatsCompat.heal_party_full()
		AudioManager.play_se("se_levelup")
		show_toast("★ 全マップ100%制覇！！ 至宝『ひとつぶの王冠（世界のすべて）』＋すなつぶ+30＋50,000びろびろ＋大野菜セット獲得！！")
		# 知らせは いまの 会話が おわってから 出す（会話の とちゅうに かさねると うごけなくなる）
		_world_crown_msg_pending = true





# プレイヤーを 同じ マップの べつの マスへ うつす（テムズ川の 橋で まけたとき など）
func warp_player_to(tile: Vector2i) -> void:
	player_pos = Vector2(tile.x * TILE + 8, tile.y * TILE + 8)
	last_tile = tile
	Game.player_tile = tile
	trail.clear()
	for i in range(60):
		trail.append({"pos": player_pos, "dir": player_dir})
	if player_sprite != null:
		player_sprite.position = player_pos
	_update_follower_sprites()
	camera.position = player_pos


# 画面の まんなかに 大きな 文字を 出す（Z／タップで とじる）
func show_big_text(text: String) -> void:
	var prev_ev: bool = Game.in_event
	Game.in_event = true
	Game.release_all_movement_inputs()
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var lbl := Label.new()
	lbl.text = text
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	lbl.add_theme_font_size_override("font_size", 34)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.92))
	lbl.add_theme_color_override("font_outline_color", Color(0.25, 0.02, 0.06))
	lbl.add_theme_constant_override("outline_size", 8)
	lbl.modulate = Color(1, 1, 1, 0)
	layer.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(dim, "color", Color(0, 0, 0, 0.72), 0.8)
	tw.parallel().tween_property(lbl, "modulate", Color(1, 1, 1, 1), 1.2)
	await tw.finished
	var tapped := [false]
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			tapped[0] = true
		elif ev is InputEventScreenTouch and ev.pressed:
			tapped[0] = true
	)
	var t := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 1.0 and (Input.is_action_just_pressed("ok") or tapped[0]):
			break
		if t > 8.0:
			break
	var tw2 := create_tween()
	tw2.tween_property(layer.get_child(0), "color", Color(0, 0, 0, 0.0), 0.5)
	tw2.parallel().tween_property(lbl, "modulate", Color(1, 1, 1, 0), 0.5)
	await tw2.finished
	layer.queue_free()
	Game.in_event = prev_ev
