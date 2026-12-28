extends CanvasLayer
class_name ShopUI

## Rattlesnake's Vegetable Shop ("ガラガラヘビの八百屋").
## Sells chapter vegetables in 小/中/大 sizes and とおくの たべもの (max 3).
## Handles S5 price-tag subevent (5 large veg -> 2 large eggplants),
## eq_yoku2 (10 total veg), and eq_xihongshi (tomato in m30 after book_11).

signal closed

var dlg: DialogueBox
var stock: Array = [] # [{id, size, price, is_foreign}]
var cursor: int = 0
var size_idx: int = 1 # 0=small, 1=medium, 2=large (for vegetables)
var _busy: bool = false

var header_lbl: Label
var size_lbl: Label
var list_scroll: ScrollContainer
var list_vbox: VBoxContainer
var desc_lbl: Label
var msg_lbl: Label
var _sel_style: StyleBoxFlat


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sel_style = StyleBoxFlat.new()
	_sel_style.bg_color = Color(0.48, 0.16, 0.22, 1.0)
	_sel_style.border_width_left = 2
	_sel_style.border_width_top = 2
	_sel_style.border_width_right = 2
	_sel_style.border_width_bottom = 2
	_sel_style.border_color = Color(1.0, 0.90, 0.45, 1.0)
	_sel_style.content_margin_left = 6.0
	_sel_style.content_margin_top = 2.0
	_sel_style.content_margin_right = 6.0
	_sel_style.content_margin_bottom = 2.0
	_build_ui()


func _build_ui() -> void:
	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.025, 0.045, 0.76)
	add_child(dim)

	var panel = PanelContainer.new()
	panel.position = Vector2(40, 20)
	panel.size = Vector2(560, 320)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	header_lbl = Label.new()
	header_lbl.add_theme_font_size_override("font_size", 13)
	header_lbl.add_theme_color_override("font_color", Color(0.96, 0.85, 0.56))
	vbox.add_child(header_lbl)

	size_lbl = Label.new()
	size_lbl.add_theme_font_size_override("font_size", 11)
	size_lbl.add_theme_color_override("font_color", Color(0.86, 0.94, 0.78))
	vbox.add_child(size_lbl)

	list_scroll = ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Game.style_touch_scroll(list_scroll)
	vbox.add_child(list_scroll)

	list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 2)
	list_scroll.add_child(list_vbox)

	desc_lbl = Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.84))
	vbox.add_child(desc_lbl)

	msg_lbl = Label.new()
	msg_lbl.add_theme_font_size_override("font_size", 11)
	msg_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.62))
	vbox.add_child(msg_lbl)

	var ctrl_h = HBoxContainer.new()
	ctrl_h.add_theme_constant_override("separation", 6)
	vbox.add_child(ctrl_h)

	var b_sm = Button.new()
	b_sm.text = "◀ ちいさく"
	b_sm.focus_mode = Control.FOCUS_NONE
	b_sm.custom_minimum_size = Vector2(82, 24)
	b_sm.add_theme_font_size_override("font_size", 10)
	b_sm.pressed.connect(func():
		size_idx = maxi(0, size_idx - 1)
		AudioManager.play_se("se_cursor")
		_refresh()
	)
	ctrl_h.add_child(b_sm)

	var b_lg = Button.new()
	b_lg.text = "▶ おおきく"
	b_lg.focus_mode = Control.FOCUS_NONE
	b_lg.custom_minimum_size = Vector2(82, 24)
	b_lg.add_theme_font_size_override("font_size", 10)
	b_lg.pressed.connect(func():
		size_idx = mini(2, size_idx + 1)
		AudioManager.play_se("se_cursor")
		_refresh()
	)
	ctrl_h.add_child(b_lg)

	var b_buy = Button.new()
	b_buy.text = "かう"
	b_buy.focus_mode = Control.FOCUS_NONE
	b_buy.custom_minimum_size = Vector2(68, 24)
	b_buy.add_theme_font_size_override("font_size", 10)
	b_buy.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
	b_buy.pressed.connect(_try_buy)
	ctrl_h.add_child(b_buy)

	var sp_s = Control.new()
	sp_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_h.add_child(sp_s)

	var b_exit = Button.new()
	b_exit.text = "× みせをでる"
	b_exit.focus_mode = Control.FOCUS_NONE
	b_exit.custom_minimum_size = Vector2(92, 24)
	b_exit.add_theme_font_size_override("font_size", 10)
	b_exit.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	b_exit.pressed.connect(func():
		AudioManager.play_se("se_cancel")
		closed.emit()
	)
	ctrl_h.add_child(b_exit)

	var is_touch_s: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	var hint = Label.new()
	hint.text = "やさいと おおきさを タップして えらび、「かう」で 購入" if is_touch_s else "↑↓：えらぶ　←→：やさいの おおきさ（小・中・大）　Z：かう　X：でる"
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	vbox.add_child(hint)


func open_shop(p_dlg: DialogueBox) -> void:
	dlg = p_dlg
	var ch_key = str(clampi(Game.chapter if Game.chapter >= 1 else 1, 1, 4))
	stock.clear()
	for vid in Data.shop.get("inventory_by_chapter", {}).get(ch_key, []):
		stock.append({"id": str(vid), "is_foreign": false})
	for fid in Data.shop.get("foreign_by_chapter", {}).get(ch_key, []):
		stock.append({"id": str(fid), "is_foreign": true})
	# 幕間うぶすなの やおや：うぶゆの しずく も うる
	if Game.map_id == "m80_ubusuna":
		for uid in Data.shop.get("ubusuna_extra", []):
			stock.append({"id": str(uid), "is_foreign": true})
	cursor = 0
	size_idx = 1
	msg_lbl.text = "ガラガラヘビ「いらっしゃい。とぐろの うえから えらびな。」"
	_refresh()


func _current_size_key() -> String:
	return ["small", "medium", "large"][size_idx]


func _refresh() -> void:
	header_lbl.text = "ガラガラヘビの八百屋 (%d/%d)   |   びろびろ：%dまい" % [cursor + 1, maxi(1, stock.size()), Game.birobiro]
	var sz_tags = ["【小】" if size_idx == 0 else " 小 ", "【中】" if size_idx == 1 else " 中 ", "【大】" if size_idx == 2 else " 大 "]
	var is_touch_sr: bool = Game.is_android or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	size_lbl.text = ("やさいの おおきさ： %s   %s   %s" if is_touch_sr else "やさいの おおきさ（←→）： %s   %s   %s") % [sz_tags[0], sz_tags[1], sz_tags[2]]
	for c in list_vbox.get_children():
		list_vbox.remove_child(c)
		c.queue_free()
	cursor = clampi(cursor, 0, maxi(0, stock.size() - 1))
	var sel_btn: Control = null
	for i in range(stock.size()):
		var entry: Dictionary = stock[i]
		var iid: String = entry["id"]
		var sz = "" if entry["is_foreign"] else _current_size_key()
		var price = Data.get_item_price(iid, sz if sz != "" else "medium")
		var key = Game.item_key(iid, sz)
		var owned = int(Game.items.get(key, 0))
		var tag = "【とおく】" if entry["is_foreign"] else ""
		var b = Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		var is_sel = (i == cursor)
		if is_sel:
			b.add_theme_stylebox_override("normal", _sel_style)
			b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
			sel_btn = b
		else:
			b.modulate = Color(0.82, 0.82, 0.88)
		var price_txt: String = "%dまい" % price
		if not entry["is_foreign"] and sz == "large" and Game.large_vegetables_bought > 0 and not Game.get_flag("sub_hebi_done"):
			var frags: Array = ["『いかりは…』", "『かごのそと…』", "『ひとりの…』", "『くだものは…』"]
			if (i % 4) < Game.large_vegetables_bought:
				price_txt = "%s(%d)" % [str(frags[(i + Game.large_vegetables_bought) % frags.size()]), price]
		b.text = "%s%s%s  ―  %s（もち:%d）" % ["▶ " if is_sel else "　 ", tag, Game.get_item_display_name(key), price_txt, owned]
		var ci = i
		b.pressed.connect(func():
			cursor = ci
			_try_buy()
		)
		list_vbox.add_child(b)
	if sel_btn != null and list_scroll != null:
		_sync_scroll_to(list_scroll, sel_btn)
	if cursor < stock.size():
		var cur_e = stock[cursor]
		var cur_sz = "" if bool(cur_e["is_foreign"]) else _current_size_key()
		desc_lbl.text = Data.get_item_size_desc(str(cur_e["id"]), cur_sz)


func _sync_scroll_to(scroll: ScrollContainer, btn: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(scroll) or not is_instance_valid(btn):
		return
	var view_h = int(scroll.size.y)
	if view_h <= 0:
		return
	var parent_c = btn.get_parent() as Control
	var content_h = int(parent_c.size.y) if parent_c != null else 0
	var max_scroll = maxi(0, content_h - view_h)
	var center_y = int(btn.position.y + btn.size.y * 0.5 - float(view_h) * 0.5)
	scroll.scroll_vertical = clampi(center_y, 0, max_scroll)


var _open_guard: float = 0.14


func _process(delta: float) -> void:
	if _open_guard > 0.0:
		_open_guard -= delta
		return
	if _busy:
		return
	if Input.is_action_just_pressed("move_up"):
		cursor = (cursor - 1 + stock.size()) % stock.size()
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("move_down"):
		cursor = (cursor + 1) % stock.size()
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("move_left"):
		size_idx = (size_idx + 2) % 3
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("move_right"):
		size_idx = (size_idx + 1) % 3
		AudioManager.play_se("se_cursor")
		_refresh()
	elif Input.is_action_just_pressed("ok"):
		_try_buy()
	elif Input.is_action_just_pressed("cancel"):
		AudioManager.play_se("se_cancel")
		closed.emit()


func _try_buy() -> void:
	if stock.is_empty() or _busy:
		return
	var entry: Dictionary = stock[cursor]
	var iid: String = entry["id"]
	var is_foreign: bool = entry["is_foreign"]
	var sz = "" if is_foreign else _current_size_key()
	var price = Data.get_item_price(iid, sz if sz != "" else "medium")

	if Game.birobiro < price:
		AudioManager.play_se("se_cancel")
		msg_lbl.text = "びろびろが たりない。かおが ひとつ たりない。"
		return
	if is_foreign and Game.get_item_count(iid) >= 3:
		AudioManager.play_se("se_cancel")
		msg_lbl.text = "とおくの たべものは 3つまでしか もてないよ。"
		return

	Game.birobiro -= price
	Game.add_item(iid, 1, sz)
	AudioManager.play_se("se_buy")
	msg_lbl.text = "%s を かった！" % Game.get_item_display_name(Game.item_key(iid, sz))

	_busy = true
	# First foreign food buy speech
	if is_foreign and not Game.get_flag("shop_first_foreign"):
		Game.set_flag("shop_first_foreign", true)
		var fline: String = str(Data.shop.get("foreign_rules", {}).get("first_buy_line", ""))
		if dlg != null and fline != "":
			await dlg.show_message("ガラガラヘビ", fline)

	if not is_foreign:
		Game.vegetables_bought_total += 1
		if sz == "large":
			Game.large_vegetables_bought += 1
			if not Game.get_flag("sub_hebi_done"):
				Game.start_subevent("sub_hebi_done")
				if Game.large_vegetables_bought < 5:
					msg_lbl.text = "%s を かった！（値札の数字が詩ににじんだ… 大やさい %d/5）" % [Game.get_item_display_name(Game.item_key(iid, sz)), Game.large_vegetables_bought]
				else:
					# S5: 5 large vegetables bought!
					Game.set_flag("sub_hebi_done", true)
					Game.add_item("i_nasu", 2, "large")
					Game.check_achievements()
					if dlg != null:
						await dlg.play_section("S5")
						await dlg.show_message("", "ナス（大）を 2つ もらった！")
		# eq_yoku2: 10 total vegetables bought!
		if Game.vegetables_bought_total >= 10 and not Game.get_flag("eq_yoku2"):
			Game.grant_equip("eq_yoku2")
			if dlg != null:
				await dlg.show_message("ガラガラヘビ", "おきゃくさん、かいかたに 欲が でてきましたね。\n概念「欲」を もらった！")
		# eq_xihongshi: tomato bought in m30 after reading book_11!
		if iid == "i_tomato" and Game.map_id == "m30_gate" and Game.get_flag("book_11_read") and not Game.get_flag("eq_xihongshi"):
			Game.grant_equip("eq_xihongshi")
			if dlg != null:
				await dlg.show_message("ガラガラヘビ", "あまいか しょっぱいかで、くにが ふたつに わかれた そうですよ。\n概念「西紅柿炒鶏蛋」を もらった！")

	_busy = false
	_refresh()
