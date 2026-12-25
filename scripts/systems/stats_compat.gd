extends RefCounted

## Android v.1.0.2 OTA-compatible stat & equipment calculator.
## Computes full member stats directly from Data.equipment (including *_flat additions)
## and BRICKS.worn_effect() (including all mei_* combat effects), so both v.1.0.2 APK
## and newer builds behave identically with zero double-counting.

const BRICKS = preload("res://scripts/systems/bricks.gd")


static func _game() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("Game")
	return null


static func _data() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("Data")
	return null


static func _apply_single_equip_effect(combined: Dictionary, eff: Dictionary, cid: String) -> void:
	for k in ["hp", "atk", "def", "spr", "spd", "luk", "regen_ratio", "poison_on_hit", "uta_mult_add", "uta_power", "battle_start_hp_cost_ratio", "after_battle_stall_chance"]:
		if eff.has(k):
			combined[k] = float(combined[k]) + float(eff[k])
	for k in ["hp_flat", "atk_flat", "def_flat", "spr_flat", "spd_flat", "luk_flat", "evade_add", "crit_add", "start_joy", "start_woe", "status_turns_add", "item_extra_cost"]:
		if eff.has(k):
			combined[k] = int(combined[k]) + int(eff[k])
	if eff.has("thread_start_joy"):
		combined["start_joy"] = int(combined["start_joy"]) + int(eff["thread_start_joy"])
	if eff.has("thread_start_woe"):
		combined["start_woe"] = int(combined["start_woe"]) + int(eff["thread_start_woe"])
	for k in ["endure_once", "flee_always", "gaze_reveal_next", "gaze_reason", "always_hit", "no_variance", "no_crit", "status_always_hit_self"]:
		if eff.get(k, false):
			combined[k] = true
	if eff.has("encounter_steps_mult"):
		combined["encounter_steps_mult"] = float(combined["encounter_steps_mult"]) * float(eff["encounter_steps_mult"])
	if eff.has("birobiro_mult"):
		combined["birobiro_mult"] = float(combined["birobiro_mult"]) * float(eff["birobiro_mult"])
	if eff.has("farthing_mult"):
		combined["farthing_mult"] = float(combined["farthing_mult"]) * float(eff["farthing_mult"])
	if eff.has("item_mult_all"):
		combined["item_mult_all"] = float(combined["item_mult_all"]) * float(eff["item_mult_all"])
	if eff.has("rage_rate_mult"):
		var applies: Array = eff.get("applies_to", ["beni", "rou"])
		if applies.has(cid):
			combined["rage_rate_mult"] = float(combined["rage_rate_mult"]) * float(eff["rage_rate_mult"])
		else:
			if eff.has("others") and eff["others"] is Dictionary:
				var oth: Dictionary = eff["others"]
				for ok in oth.keys():
					combined[ok] = float(combined.get(ok, 0.0)) + float(oth[ok])
			if eff.has("crit_add_if_no_rage"):
				combined["crit_add"] = int(combined["crit_add"]) + int(eff["crit_add_if_no_rage"])
	if eff.has("resist") and eff["resist"] is Array:
		var res_arr: Array = combined["resist"]
		for r in eff["resist"]:
			if not res_arr.has(r):
				res_arr.append(r)
	if eff.has("status_weak") and eff["status_weak"] is Dictionary:
		var sw: Dictionary = combined["status_weak"]
		var esw: Dictionary = eff["status_weak"]
		for sk in esw.keys():
			sw[sk] = float(sw.get(sk, 1.0)) * float(esw[sk])
	if eff.has("element_boost") and eff["element_boost"] is Dictionary:
		var eb: Dictionary = combined["element_boost"]
		var eeb: Dictionary = eff["element_boost"]
		for ek in eeb.keys():
			eb[ek] = float(eb.get(ek, 0.0)) + float(eeb[ek])
	if eff.has("item_mult") and eff["item_mult"] is Dictionary:
		var im: Dictionary = combined["item_mult"]
		var eim: Dictionary = eff["item_mult"]
		for ik in eim.keys():
			im[ik] = float(im.get(ik, 1.0)) * float(eim[ik])


static func get_effective_equip_effects(member: Dictionary) -> Dictionary:
	var equips: Array = member.get("equips", [])
	var has_gainen: bool = equips.has("eq_gainen")
	var combined: Dictionary = {
		"hp": 0.0, "atk": 0.0, "def": 0.0, "spr": 0.0, "spd": 0.0, "luk": 0.0,
		"hp_flat": 0, "atk_flat": 0, "def_flat": 0, "spr_flat": 0, "spd_flat": 0, "luk_flat": 0,
		"evade_add": 0, "crit_add": 0, "crit_add_if_no_rage": 0,
		"start_joy": 0, "start_woe": 0,
		"regen_ratio": 0.0, "status_turns_add": 0,
		"poison_on_hit": 0.0, "uta_mult_add": 0.0, "uta_power": 0.0,
		"endure_once": false, "flee_always": false,
		"encounter_steps_mult": 1.0, "birobiro_mult": 1.0, "farthing_mult": 1.0,
		"gaze_reveal_next": false, "gaze_reason": false,
		"rage_rate_mult": 1.0, "battle_start_hp_cost_ratio": 0.0,
		"item_mult_all": 1.0, "item_extra_cost": 0,
		"after_battle_stall_chance": 0.0,
		"always_hit": false, "no_variance": false, "no_crit": false, "status_always_hit_self": false,
		"resist": [], "status_weak": {}, "element_boost": {}, "item_mult": {}
	}
	var cid: String = str(member.get("id", ""))
	var dnode: Node = _data()
	var eq_table: Dictionary = dnode.get("equipment") if (dnode != null and dnode.get("equipment") is Dictionary) else {}
	for eq_id in equips:
		if eq_id == "eq_gainen":
			continue
		if not eq_table.has(eq_id):
			continue
		var eq_row: Dictionary = eq_table[eq_id]
		var eff: Dictionary = eq_row.get("effect", {})
		var mult: int = 2 if has_gainen else 1
		for _i in range(mult):
			_apply_single_equip_effect(combined, eff, cid)
	# 刻印れんが（ハクスラ要素）
	var bk: Dictionary = BRICKS.worn_effect(cid)
	if not bk.is_empty():
		_apply_single_equip_effect(combined, bk, cid)
		for k in bk.keys():
			if str(k).begins_with("mei_"):
				combined[k] = bk[k]
	return combined


static func get_member_stats(member: Dictionary) -> Dictionary:
	var cid: String = str(member.get("id", "beni"))
	var lv: int = int(member.get("lv", 1))
	var sb: Dictionary = member.get("sand_bonus", {})
	var eff: Dictionary = get_effective_equip_effects(member)
	var dnode: Node = _data()
	var gnode: Node = _game()

	var tread_hp: int = int(gnode.call("get_total_treadmill_hp_bonus")) if (gnode != null and gnode.has_method("get_total_treadmill_hp_bonus")) else 0
	var base_hp: int = (int(dnode.call("get_base_stat", cid, "hp", lv)) if dnode != null else 30) + int(sb.get("hp", 0)) * 5 + tread_hp
	var base_atk: int = (int(dnode.call("get_base_stat", cid, "atk", lv)) if dnode != null else 10) + int(sb.get("atk", 0))
	var base_def: int = (int(dnode.call("get_base_stat", cid, "def", lv)) if dnode != null else 10) + int(sb.get("def", 0))
	var base_spr: int = (int(dnode.call("get_base_stat", cid, "spr", lv)) if dnode != null else 10) + int(sb.get("spr", 0))
	var base_spd: int = (int(dnode.call("get_base_stat", cid, "spd", lv)) if dnode != null else 10) + int(sb.get("spd", 0))
	var base_luk: int = (int(dnode.call("get_base_stat", cid, "luk", lv)) if dnode != null else 10) + int(sb.get("luk", 0))

	var cat_fed: bool = bool(gnode.call("get_flag", "ch3_cat_fed")) if (gnode != null and gnode.has_method("get_flag")) else false
	var hp_mult: float = 1.0 + float(eff["hp"]) + (0.10 if cat_fed else 0.0)
	var max_hp: int = maxi(1, int(round(float(base_hp) * hp_mult)) + int(eff["hp_flat"]))
	var atk: int = maxi(1, int(round(float(base_atk) * (1.0 + float(eff["atk"])))) + int(eff["atk_flat"]))
	var def_v: int = maxi(1, int(round(float(base_def) * (1.0 + float(eff["def"])))) + int(eff["def_flat"]))
	var spr: int = maxi(1, int(round(float(base_spr) * (1.0 + float(eff["spr"])))) + int(eff["spr_flat"]))
	var spd: int = maxi(1, int(round(float(base_spd) * (1.0 + float(eff["spd"])))) + int(eff["spd_flat"]))
	var luk: int = maxi(1, int(round(float(base_luk) * (1.0 + float(eff["luk"])))) + int(eff["luk_flat"]))

	return {
		"max_hp": max_hp,
		"atk": atk,
		"def": def_v,
		"spr": spr,
		"spd": spd,
		"luk": luk,
		"equip_effects": eff
	}


static func preview_member_stats_with_equip(member_id: String, slot_idx: int, eq_id: String) -> Dictionary:
	var gnode: Node = _game()
	if gnode == null:
		return {}
	var m: Dictionary = gnode.call("get_party_member", member_id)
	if m.is_empty():
		return {}
	var sim: Dictionary = m.duplicate(true)
	var eqs: Array = sim.get("equips", [])
	while eqs.size() < 2:
		eqs.append("")
	if eq_id == "":
		if slot_idx >= 0 and slot_idx < eqs.size():
			eqs[slot_idx] = ""
	else:
		var other_idx: int = 1 - slot_idx
		if other_idx >= 0 and other_idx < eqs.size() and eqs[other_idx] == eq_id:
			eqs[other_idx] = ""
		if slot_idx >= 0 and slot_idx < eqs.size():
			eqs[slot_idx] = eq_id
	var cleaned: Array = []
	for e in eqs:
		if str(e) != "":
			cleaned.append(e)
	sim["equips"] = cleaned
	return get_member_stats(sim)


static func equip_concept_safe(member_id: String, slot_idx: int, eq_id: String) -> void:
	var gnode: Node = _game()
	if gnode == null:
		return
	var m: Dictionary = gnode.call("get_party_member", member_id)
	var prev_hp: int = int(m.get("hp", 1)) if not m.is_empty() else 1
	gnode.call("equip_concept", member_id, slot_idx, eq_id)
	# Restore HP clamped to true StatsCompat max_hp (prevents v1.0.2 Game.equip_concept from truncating brick/flat HP)
	var party_arr: Array = gnode.get("party")
	for pm in party_arr:
		var st: Dictionary = get_member_stats(pm)
		var mhp: int = int(st["max_hp"])
		if str(pm.get("id", "")) == member_id:
			pm["hp"] = clampi(prev_hp, 1, mhp)
		else:
			pm["hp"] = mini(int(pm.get("hp", 1)), mhp)
	gnode.emit_signal("state_changed")


static func heal_party_full(heal_threads_too: bool = false) -> void:
	var gnode: Node = _game()
	if gnode == null:
		return
	var party_arr: Array = gnode.get("party")
	for m in party_arr:
		var st: Dictionary = get_member_stats(m)
		m["hp"] = int(st["max_hp"])
		m["statuses"] = []
	if heal_threads_too:
		var fl: Dictionary = gnode.get("flags")
		fl["_deer_blessed"] = true
	gnode.emit_signal("state_changed")


static func auto_equip_best(member_id: String) -> String:
	var gnode: Node = _game()
	var dnode: Node = _data()
	if gnode == null or dnode == null:
		return ""
	var m: Dictionary = gnode.call("get_party_member", member_id)
	if m.is_empty():
		return ""
	var owned: Array = gnode.call("get_owned_equips")
	var pool: Array = []
	for eid in owned:
		var w: String = str(gnode.call("is_equip_worn_by", eid))
		if w == "" or w == member_id:
			pool.append(eid)
	if pool.is_empty():
		return "あいている 概念が ありません。"
	var weights: Dictionary = {"hp": 1.0, "atk": 1.5, "def": 1.0, "spr": 1.2, "spd": 1.0, "luk": 0.8}
	if member_id == "rou":
		weights = {"hp": 1.4, "atk": 1.8, "def": 1.4, "spr": 0.6, "spd": 0.8, "luk": 0.6}
	elif member_id == "koorogi":
		weights = {"hp": 0.9, "atk": 0.7, "def": 0.8, "spr": 1.8, "spd": 1.4, "luk": 1.2}
	elif member_id == "kami":
		weights = {"hp": 1.2, "atk": 0.4, "def": 1.0, "spr": 2.2, "spd": 1.0, "luk": 0.8}
	var eq_table: Dictionary = dnode.get("equipment")
	var scored: Array = []
	for eid in pool:
		if eid == "eq_gainen":
			continue
		var eff: Dictionary = eq_table.get(eid, {}).get("effect", {})
		var sc: float = 0.0
		for k in weights.keys():
			sc += float(eff.get(k, 0.0)) * float(weights[k]) * 100.0
			var flat_v: float = float(eff.get(str(k) + "_flat", 0.0))
			if flat_v != 0.0:
				sc += flat_v * float(weights[k]) * (0.6 if str(k) == "hp" else 1.8)
		sc += float(eff.get("crit_add", 0)) * 0.5
		sc += float(eff.get("regen_ratio", 0.0)) * 180.0
		sc += float(eff.get("uta_power", 0.0)) * 120.0
		if eff.get("endure_once", false):
			sc += 15.0
		scored.append({"id": eid, "score": sc})
	scored.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	var pick1: String = str(scored[0]["id"]) if scored.size() >= 1 else ""
	var pick2: String = str(scored[1]["id"]) if scored.size() >= 2 else ""
	if pool.has("eq_gainen") and scored.size() >= 1 and float(scored[0]["score"]) > (float(scored[1]["score"]) if scored.size() >= 2 else 0.0) * 1.15:
		pick2 = "eq_gainen"
	equip_concept_safe(member_id, 0, pick1)
	if pick2 != "":
		equip_concept_safe(member_id, 1, pick2)
	var n1: String = str(eq_table.get(pick1, {}).get("name", "なし")) if pick1 != "" else "なし"
	var n2: String = str(eq_table.get(pick2, {}).get("name", "なし")) if pick2 != "" else "なし"
	return "おすすめ概念を そうびした！（%s / %s）" % [n1, n2]
