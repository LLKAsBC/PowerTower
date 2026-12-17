class_name LevelData
extends RefCounted

const APP_VERSION := "v1.1.1"
const SAVE_PATH := "user://power_tower_save.json"
const LEGACY_SAVE_FILE := "idiot_game_save.json"

const DIFF_EASY := "easy"
const DIFF_NORMAL := "normal"
const DIFF_HARD := "hard"
const DIFF_HELL := "hell"
const DIFFICULTY_ORDER := [DIFF_EASY, DIFF_NORMAL, DIFF_HARD, DIFF_HELL]
const HELL_UNLOCK_LEVEL := 5
const MAX_HISTORY_ITEMS := 100


static func get_difficulty_config(diff_key: String) -> Dictionary:
	match diff_key:
		DIFF_EASY:
			return {
				"key": DIFF_EASY,
				"diff_id": 1,
				"name": I18n.tr_key("diff_easy_name"),
				"short": I18n.tr_key("diff_easy_short"),
				"init_coeff": 0.75,
				"level_offset": 0.0,
				"tightness_base": 0.52,
				"tightness_max": 0.85,
				"boss_base": 0.62,
				"boss_max": 0.88,
				"max_retries": -1,
				"fog": false,
				"fog_visible_floors": 99,
				"free_undo": true,
				"desc": I18n.tr_key("diff_easy_desc"),
				"color": Color(0.24, 0.80, 0.56),
				"unlock_req": "",
			}
		DIFF_NORMAL:
			return {
				"key": DIFF_NORMAL,
				"diff_id": 2,
				"name": I18n.tr_key("diff_normal_name"),
				"short": I18n.tr_key("diff_normal_short"),
				"init_coeff": 1.00,
				"level_offset": 2.0,
				"tightness_base": 0.62,
				"tightness_max": 0.91,
				"boss_base": 0.72,
				"boss_max": 0.93,
				"max_retries": 3,
				"fog": false,
				"fog_visible_floors": 99,
				"free_undo": false,
				"desc": I18n.tr_key("diff_normal_desc"),
				"color": Color(0.32, 0.64, 0.96),
				"unlock_req": "",
			}
		DIFF_HARD:
			return {
				"key": DIFF_HARD,
				"diff_id": 3,
				"name": I18n.tr_key("diff_hard_name"),
				"short": I18n.tr_key("diff_hard_short"),
				"init_coeff": 1.35,
				"level_offset": 5.0,
				"tightness_base": 0.72,
				"tightness_max": 0.94,
				"boss_base": 0.80,
				"boss_max": 0.95,
				"max_retries": 3,
				"fog": true,
				"fog_visible_floors": 2,
				"free_undo": false,
				"desc": I18n.tr_key("diff_hard_desc"),
				"color": Color(0.96, 0.58, 0.22),
				"unlock_req": "",
			}
		DIFF_HELL:
			return {
				"key": DIFF_HELL,
				"diff_id": 4,
				"name": I18n.tr_key("diff_hell_name"),
				"short": I18n.tr_key("diff_hell_short"),
				"init_coeff": 1.75,
				"level_offset": 9.0,
				"tightness_base": 0.80,
				"tightness_max": 0.96,
				"boss_base": 0.86,
				"boss_max": 0.97,
				"max_retries": 1,
				"fog": true,
				"fog_visible_floors": 2,
				"free_undo": false,
				"desc": I18n.tr_key("diff_hell_desc"),
				"color": Color(0.94, 0.24, 0.34),
				"unlock_req": I18n.tr_key("hell_unlock_req"),
			}
	return get_difficulty_config(DIFF_NORMAL)


static func make_random_seed_text() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return str(rng.randi_range(10000000, 99999999))


static func is_random_seed_input(seed_text: String) -> bool:
	var t := seed_text.strip_edges()
	return t.is_empty() or t == "0"


static func parse_seed(seed_text: String) -> int:
	var trimmed := seed_text.strip_edges()
	if trimmed.is_empty() or trimmed == "0":
		trimmed = make_random_seed_text()
	if trimmed.is_valid_int():
		var parsed := absi(trimmed.to_int())
		if parsed == 0:
			parsed = 1
		return parsed % 2147483647
	var h: int = 2166136261
	for i in range(trimmed.length()):
		h = ((h ^ trimmed.unicode_at(i)) * 16777619) & 0x7FFFFFFF
	if h == 0:
		h = 1337
	return h


static func _mix_level_seed(run_seed: int, level_num: int, diff_id: int, attempt: int = 0) -> int:
	var x: int = (run_seed & 0x7FFFFFFF) ^ ((level_num * 2654435761) & 0x7FFFFFFF) ^ ((diff_id * 1597334677) & 0x7FFFFFFF) ^ ((attempt * 2246822519) & 0x7FFFFFFF)
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0x7FFFFFFF
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0x7FFFFFFF
	x = (x ^ (x >> 16)) & 0x7FFFFFFF
	return maxi(1, x)


static func generate_level(run_seed: int, level_num: int, difficulty: String = DIFF_NORMAL) -> Dictionary:
	var lvl_num := maxi(1, level_num)
	for attempt in range(16):
		var candidate := _generate_level_attempt(run_seed, lvl_num, difficulty, attempt)
		var path: Array = candidate.get("golden_path", [])
		if _verify_golden_path(candidate, path):
			return candidate
	return _generate_safe_fallback(run_seed, lvl_num, difficulty)


static func _generate_level_attempt(run_seed: int, level_num: int, difficulty: String, attempt: int) -> Dictionary:
	var cfg := get_difficulty_config(difficulty)
	var diff_id: int = int(cfg["diff_id"])
	var init_coeff: float = float(cfg["init_coeff"])
	var lvl_offset: float = float(cfg["level_offset"])

	var rng := RandomNumberGenerator.new()
	rng.seed = _mix_level_seed(run_seed, level_num, diff_id, attempt)

	var eff: float = float(level_num) * init_coeff + lvl_offset

	var num_towers := 1
	if eff < 2.1:
		num_towers = 1
	elif eff < 5.6:
		num_towers = 2
	elif eff < 15.0:
		num_towers = 3
	else:
		num_towers = 4 if (eff >= 20.0 or rng.randf() < 0.65) else 3

	var base_h := clampi(int(round(3.1 + eff * 0.44)), 4, 18)
	var heights: Array[int] = []
	for t in range(num_towers):
		var delta_h := 0
		if num_towers > 1:
			delta_h = rng.randi_range(-1, 1)
		heights.append(clampi(base_h + delta_h, 4, 20))

	var total_rooms := 0
	var max_h := 0
	for h in heights:
		total_rooms += h
		max_h = maxi(max_h, h)

	var boss_candidates: Array[int] = []
	for t in range(num_towers):
		if heights[t] == max_h:
			boss_candidates.append(t)
	var boss_t: int = boss_candidates[rng.randi_range(0, boss_candidates.size() - 1)]
	var boss_f: int = heights[boss_t] - 1

	var next_f: Array[int] = []
	for t in range(num_towers):
		next_f.append(0)

	var golden_path: Array = []
	var last_t := -1
	for _step_i in range(total_rooms - 1):
		var choices: Array[int] = []
		for t in range(num_towers):
			var nf := next_f[t]
			if nf >= heights[t]:
				continue
			if t == boss_t and nf == boss_f:
				continue
			choices.append(t)
		var chosen_t := choices[0]
		if choices.size() > 1:
			var switched: Array[int] = []
			for c in choices:
				if c != last_t:
					switched.append(c)
			if switched.size() > 0 and rng.randf() < 0.66:
				chosen_t = switched[rng.randi_range(0, switched.size() - 1)]
			else:
				chosen_t = choices[rng.randi_range(0, choices.size() - 1)]
		golden_path.append([chosen_t, next_f[chosen_t]])
		next_f[chosen_t] += 1
		last_t = chosen_t
	golden_path.append([boss_t, boss_f])

	var types: Array[String] = []
	for _i in range(total_rooms):
		types.append("enemy")
	types[total_rooms - 1] = "boss"

	var mul_count := 0
	if eff >= 1.5:
		mul_count = clampi(1 + int(eff / 7.5), 1, 3)

	var add_count := clampi(1 + int(total_rooms / 9), 1, 5)

	var trap_sub_count := 0
	if eff >= 3.2:
		trap_sub_count = clampi(1 + int(total_rooms / 11), 1, 6)

	var trap_div_count := 0
	if eff >= 6.0:
		trap_div_count = clampi(1 + int(total_rooms / 16), 1, 4)

	var grow_count := 0
	if eff >= 4.2:
		grow_count = clampi(1 + int(total_rooms / 7), 1, 7)

	if total_rooms >= 22:
		trap_div_count = maxi(trap_div_count, int(total_rooms / 10))
		trap_sub_count = maxi(trap_sub_count, int(total_rooms / 8))

	var can_be_trap := func(idx: int) -> bool:
		if idx <= 0 or idx >= total_rooms - 2:
			return false
		var coord: Array = golden_path[idx]
		var t: int = int(coord[0])
		var f: int = int(coord[1])
		return f + 1 < heights[t]

	for d_i in range(trap_div_count):
		var cands: Array[int] = []
		var seg_lo := maxi(1, int(float(total_rooms) * (0.10 + float(d_i) * 0.18)))
		var seg_hi := mini(total_rooms - 2, seg_lo + maxi(4, int(float(total_rooms) * 0.25)))
		for idx in range(seg_lo, seg_hi):
			if types[idx] == "enemy" and can_be_trap.call(idx):
				cands.append(idx)
		if cands.is_empty():
			for idx in range(1, total_rooms - 2):
				if types[idx] == "enemy" and can_be_trap.call(idx):
					cands.append(idx)
		if cands.size() > 0:
			var pick: int = cands[rng.randi_range(0, cands.size() - 1)]
			types[pick] = "trap_div"
			if pick + 1 < total_rooms - 1 and types[pick + 1] == "enemy" and add_count > 0:
				types[pick + 1] = "buff_add"
				add_count -= 1

	for _s in range(trap_sub_count):
		var cands: Array[int] = []
		for idx in range(1, total_rooms - 2):
			if types[idx] == "enemy" and can_be_trap.call(idx):
				cands.append(idx)
		if cands.size() > 0:
			var pick: int = cands[rng.randi_range(0, cands.size() - 1)]
			types[pick] = "trap_sub"

	for _m in range(mul_count):
		var cands: Array[int] = []
		var lo := maxi(1, int(float(total_rooms) * 0.22))
		var hi := total_rooms - 1
		for idx in range(lo, hi):
			if types[idx] == "enemy":
				cands.append(idx)
		if cands.size() > 0:
			var pick: int = cands[rng.randi_range(0, cands.size() - 1)]
			types[pick] = "buff_mul"

	for _a in range(add_count):
		var cands: Array[int] = []
		for idx in range(0, total_rooms - 2):
			if types[idx] == "enemy":
				cands.append(idx)
		if cands.size() > 0:
			var pick: int = cands[rng.randi_range(0, cands.size() - 1)]
			types[pick] = "buff_add"

	for _g in range(grow_count):
		var cands: Array[int] = []
		for idx in range(1, total_rooms - 1):
			if types[idx] == "enemy":
				cands.append(idx)
		if cands.size() > 0:
			var pick: int = cands[rng.randi_range(0, cands.size() - 1)]
			types[pick] = "grow_enemy"

	var start_power := 5 + rng.randi_range(0, 3) + mini(int(eff), 24)
	if difficulty == DIFF_EASY and level_num == 1:
		start_power = 5
	var sim_p := start_power

	var tight_base: float = float(cfg["tightness_base"])
	var tight_max: float = float(cfg["tightness_max"])
	var tightness := clampf(tight_base + float(level_num - 1) * 0.022 * init_coeff, tight_base, tight_max)

	var boss_base: float = float(cfg["boss_base"])
	var boss_max: float = float(cfg["boss_max"])
	var boss_ratio := clampf(boss_base + float(level_num - 1) * 0.018 * init_coeff, boss_base, boss_max)

	var tall_pace := total_rooms > 16

	var towers: Array = []
	for t in range(num_towers):
		var arr: Array = []
		for _f in range(heights[t]):
			arr.append({})
		towers.append(arr)

	for idx in range(total_rooms):
		var coord: Array = golden_path[idx]
		var t: int = int(coord[0])
		var f: int = int(coord[1])
		var rtype: String = types[idx]
		var is_sealed := f > 0
		var room: Dictionary = {
			"type": rtype,
			"val": 1,
			"sealed": is_sealed,
		}

		var damp := 1.0
		if tall_pace:
			if sim_p > 500000:
				damp = 0.22
			elif sim_p > 50000:
				damp = 0.42
			elif sim_p > 5000:
				damp = 0.68

		match rtype:
			"enemy":
				var lo_r := clampf(tightness * 0.65 * damp, 0.12, 0.86)
				var hi_r := clampf(tightness * (1.0 if (idx % 3 == 0) else damp), lo_r + 0.05, 0.96)
				var ratio := rng.randf_range(lo_r, hi_r)
				var val := clampi(int(round(float(sim_p) * ratio)), 1, sim_p - 1)
				room["val"] = val
				sim_p += val
			"grow_enemy":
				var target_lo := clampf(tightness * 0.78, 0.50, 0.90)
				var target_hi := clampf(tightness + 0.03, 0.65, 0.96)
				var target := clampi(int(round(float(sim_p) * rng.randf_range(target_lo, target_hi))), 2, sim_p - 1)
				var max_grow := int(floor(float(target - 1) / float(maxi(1, idx))))
				if idx >= 1 and max_grow >= 1:
					var g_lo := maxi(1, int(floor(float(max_grow) * 0.28)))
					var g_hi := maxi(g_lo, int(floor(float(max_grow) * 0.70)))
					var grow_rate := rng.randi_range(g_lo, g_hi)
					var init_val := target - grow_rate * idx
					if init_val >= 1:
						room["type"] = "grow_enemy"
						room["val"] = init_val
						room["grow"] = grow_rate
						sim_p += target
					else:
						room["type"] = "enemy"
						room["val"] = target
						sim_p += target
				else:
					room["type"] = "enemy"
					room["val"] = target
					sim_p += target
			"buff_add":
				var val := maxi(2, int(round(float(sim_p) * rng.randf_range(0.28, 0.62) * damp)))
				room["val"] = val
				sim_p += val
			"buff_mul":
				var mul := 3 if (eff >= 9.0 and sim_p < 4000 and rng.randf() < 0.25) else 2
				if sim_p * mul > 5000000:
					var fallback_add := maxi(5, int(round(float(sim_p) * 0.35)))
					room["type"] = "buff_add"
					room["val"] = fallback_add
					sim_p += fallback_add
				else:
					room["val"] = mul
					sim_p *= mul
			"trap_sub":
				if sim_p >= 7:
					var sub_lo := maxi(2, int(round(float(sim_p) * 0.24)))
					var sub_hi := clampi(int(round(float(sim_p) * 0.54)), sub_lo, sim_p - 3)
					var val := rng.randi_range(sub_lo, sub_hi)
					room["val"] = val
					sim_p -= val
				else:
					var val := clampi(int(round(float(sim_p) * 0.65)), 1, sim_p - 1)
					room["type"] = "enemy"
					room["val"] = val
					sim_p += val
			"trap_div":
				if sim_p >= 8:
					room["val"] = 2
					sim_p = int(sim_p / 2)
				else:
					var val := clampi(int(round(float(sim_p) * 0.65)), 1, sim_p - 1)
					room["type"] = "enemy"
					room["val"] = val
					sim_p += val
			"boss":
				var boss_val := clampi(int(round(float(sim_p) * boss_ratio)), maxi(1, int(float(sim_p) * 0.58)), sim_p - 1)
				room["val"] = boss_val
				sim_p += boss_val

		towers[t][f] = room

	return {
		"id": level_num,
		"seed": run_seed,
		"difficulty": difficulty,
		"coeff": init_coeff,
		"start_power": start_power,
		"max_power": sim_p,
		"max_tower_height": max_h,
		"total_rooms": total_rooms,
		"towers": towers,
		"golden_path": golden_path,
	}


static func _generate_safe_fallback(run_seed: int, level_num: int, difficulty: String) -> Dictionary:
	var cfg := get_difficulty_config(difficulty)
	var sp := 6 + mini(level_num * 2, 30)
	var e1 := sp - 2
	var p1 := sp + e1
	var e2 := p1 - 2
	var p2 := p1 + e2
	var boss_v := p2 * 2 - 3
	return {
		"id": level_num,
		"seed": run_seed,
		"difficulty": difficulty,
		"coeff": float(cfg["init_coeff"]),
		"start_power": sp,
		"max_power": p2 * 2 + boss_v,
		"max_tower_height": 4,
		"total_rooms": 4,
		"towers": [[
			{"type": "enemy", "val": e1, "sealed": false},
			{"type": "enemy", "val": e2, "sealed": true},
			{"type": "buff_mul", "val": 2, "sealed": true},
			{"type": "boss", "val": boss_v, "sealed": true},
		]],
		"golden_path": [[0, 0], [0, 1], [0, 2], [0, 3]],
	}


static func _verify_golden_path(lvl: Dictionary, path: Array) -> bool:
	var towers: Array = lvl.get("towers", []).duplicate(true)
	if towers.is_empty() or path.is_empty():
		return false
	for t_arr in towers:
		for r in t_arr:
			r["cleared"] = false
			r["cur_val"] = int(r.get("val", 0))
			r["grow"] = int(r.get("grow", 0))
			r["sealed"] = bool(r.get("sealed", false))

	var power := int(lvl.get("start_power", 5))
	var won := false

	for step_i in range(path.size()):
		var coord: Array = path[step_i]
		var t: int = int(coord[0])
		var f: int = int(coord[1])
		if t < 0 or t >= towers.size() or f < 0 or f >= towers[t].size():
			return false
		var room: Dictionary = towers[t][f]
		if bool(room["cleared"]):
			return false
		if bool(room["sealed"]) and f > 0 and not bool(towers[t][f - 1]["cleared"]):
			return false
		var rtype: String = room["type"]
		var val: int = int(room["cur_val"])
		if val <= 0:
			return false
		match rtype:
			"enemy", "grow_enemy", "boss":
				if power <= val:
					return false
				power += val
				room["cleared"] = true
				if rtype == "boss":
					won = true
			"buff_add":
				power += val
				room["cleared"] = true
			"buff_mul":
				power *= val
				room["cleared"] = true
			"trap_sub":
				power -= val
				if power <= 0:
					return false
				room["cleared"] = true
			"trap_div":
				power = int(power / maxi(1, val))
				if power <= 0:
					return false
				room["cleared"] = true
		if power <= 0:
			return false
		if not won:
			for ti in range(towers.size()):
				for fi in range(towers[ti].size()):
					var ro: Dictionary = towers[ti][fi]
					if not bool(ro["cleared"]) and int(ro["grow"]) > 0:
						ro["cur_val"] = int(ro["cur_val"]) + int(ro["grow"])
	return won


static func get_room_tooltip(room: Dictionary, current_val: int, hero_power: int, is_locked: bool, is_hidden: bool = false, floor_num: int = 1) -> String:
	if is_hidden:
		return I18n.tr_fmt("tip_fog_room", [floor_num])
	if room.get("cleared", false):
		return I18n.tr_fmt("tip_cleared_room", [floor_num])
	var prefix := "[%dF] " % floor_num
	if is_locked:
		prefix += I18n.tr_key("tip_locked_prefix")
	var rtype: String = room.get("type", "enemy")
	match rtype:
		"enemy":
			var verdict := I18n.tr_fmt("tip_enemy_kill", [current_val, hero_power + current_val]) if hero_power > current_val else I18n.tr_fmt("tip_enemy_die", [current_val])
			return prefix + I18n.tr_fmt("tip_enemy_fmt", [current_val, verdict])
		"grow_enemy":
			var g: int = int(room.get("grow", 0))
			var verdict := I18n.tr_fmt("tip_enemy_kill", [current_val, hero_power + current_val]) if hero_power > current_val else I18n.tr_fmt("tip_enemy_die", [current_val])
			return prefix + I18n.tr_fmt("tip_grow_fmt", [current_val, g, verdict])
		"boss":
			var verdict := I18n.tr_key("tip_boss_kill") if hero_power > current_val else I18n.tr_fmt("tip_boss_die", [current_val])
			return prefix + I18n.tr_fmt("tip_boss_fmt", [current_val, verdict])
		"buff_add":
			return prefix + I18n.tr_fmt("tip_buff_add", [current_val, hero_power + current_val])
		"buff_mul":
			return prefix + I18n.tr_fmt("tip_buff_mul", [current_val, hero_power * current_val])
		"trap_sub":
			var after := hero_power - current_val
			var verdict := I18n.tr_fmt("tip_trap_sub_ok", [current_val, after]) if after > 0 else I18n.tr_fmt("tip_trap_sub_die", [current_val])
			return prefix + I18n.tr_fmt("tip_trap_sub_fmt", [current_val, verdict])
		"trap_div":
			var after := int(hero_power / maxi(1, current_val))
			var verdict := I18n.tr_fmt("tip_trap_div_ok", [current_val, after]) if after > 0 else I18n.tr_fmt("tip_trap_div_die", [current_val])
			return prefix + I18n.tr_fmt("tip_trap_div_fmt", [current_val, verdict])
	return ""


# ==============================================================================
# Persistent Save, Legacy Migration, Auto-Save Checkpoint, Play History & Settings
# ==============================================================================

static func _default_save() -> Dictionary:
	return {
		"version": 4,
		"hell_unlocked": false,
		"tutorial_seen": false,
		"best_level": {
			DIFF_EASY: 0,
			DIFF_NORMAL: 0,
			DIFF_HARD: 0,
			DIFF_HELL: 0,
		},
		"settings": {
			"language": I18n.detect_default_lang(),
			"bgm_enabled": true,
			"bgm_volume": 0.65,
			"sfx_enabled": true,
			"sfx_volume": 0.85,
			"combat_hints": true,
			"touch_confirm": OS.has_feature("mobile"),
			"fullscreen": false,
		},
		"active_run": null,
		"history": [],
	}


static func _try_migrate_legacy_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		return
	# 1. Check same user dir with legacy filename
	var same_dir_legacy := "user://" + LEGACY_SAVE_FILE
	if FileAccess.file_exists(same_dir_legacy):
		var src := FileAccess.open(same_dir_legacy, FileAccess.READ)
		if src != null:
			var txt := src.get_as_text()
			src.close()
			var dst := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			if dst != null:
				dst.store_string(txt)
				dst.close()
				return
	# 2. Check sibling legacy app_userdata dirs on desktop (when project name migrated to PowerTower)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var user_dir := OS.get_user_data_dir()
		var parent_dir := user_dir.get_base_dir()
		var legacy_candidates: Array[String] = [
			parent_dir.path_join("战力高塔").path_join(LEGACY_SAVE_FILE),
			parent_dir.path_join("IdiotGame").path_join(LEGACY_SAVE_FILE),
		]
		for old_path in legacy_candidates:
			if FileAccess.file_exists(old_path):
				var src2 := FileAccess.open(old_path, FileAccess.READ)
				if src2 != null:
					var txt2 := src2.get_as_text()
					src2.close()
					var dst2 := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
					if dst2 != null:
						dst2.store_string(txt2)
						dst2.close()
						return


static func load_save() -> Dictionary:
	_try_migrate_legacy_save()
	var def := _default_save()
	if not FileAccess.file_exists(SAVE_PATH):
		return def
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return def
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return def
	var d: Dictionary = parsed

	if not d.has("hell_unlocked"):
		d["hell_unlocked"] = false
	if not d.has("tutorial_seen"):
		d["tutorial_seen"] = false
	if not d.has("best_level") or typeof(d["best_level"]) != TYPE_DICTIONARY:
		d["best_level"] = def["best_level"].duplicate(true)
	else:
		for k in DIFFICULTY_ORDER:
			if not d["best_level"].has(k):
				d["best_level"][k] = 0
	if not d.has("settings") or typeof(d["settings"]) != TYPE_DICTIONARY:
		d["settings"] = def["settings"].duplicate(true)
	else:
		for sk in def["settings"].keys():
			if not d["settings"].has(sk):
				d["settings"][sk] = def["settings"][sk]
	if not d.has("active_run"):
		d["active_run"] = null
	if not d.has("history") or typeof(d["history"]) != TYPE_ARRAY:
		d["history"] = []
	if not bool(d.get("hell_unlocked", false)) and int(d["best_level"].get(DIFF_HARD, 0)) >= HELL_UNLOCK_LEVEL:
		d["hell_unlocked"] = true
	return d


static func write_save(data: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


static func get_settings() -> Dictionary:
	return load_save()["settings"]


static func save_settings(settings: Dictionary) -> void:
	var data := load_save()
	data["settings"] = settings.duplicate(true)
	write_save(data)


static func is_tutorial_seen() -> bool:
	return bool(load_save().get("tutorial_seen", false))


static func mark_tutorial_seen() -> void:
	var data := load_save()
	data["tutorial_seen"] = true
	write_save(data)


static func is_hell_unlocked() -> bool:
	return bool(load_save().get("hell_unlocked", false))


static func has_active_run() -> bool:
	var run: Variant = load_save().get("active_run", null)
	return typeof(run) == TYPE_DICTIONARY and not (run as Dictionary).is_empty()


static func get_active_run() -> Dictionary:
	var run: Variant = load_save().get("active_run", null)
	if typeof(run) == TYPE_DICTIONARY:
		return (run as Dictionary).duplicate(true)
	return {}


static func save_active_run(run_data: Dictionary) -> void:
	var data := load_save()
	var copy := run_data.duplicate(true)
	copy["saved_at"] = Time.get_datetime_string_from_system(false, true)
	data["active_run"] = copy
	write_save(data)


static func clear_active_run() -> void:
	var data := load_save()
	data["active_run"] = null
	write_save(data)


static func record_level_clear(difficulty: String, level_num: int) -> Dictionary:
	var data := load_save()
	var prev_best: int = int(data["best_level"].get(difficulty, 0))
	var is_new_best := level_num > prev_best
	if is_new_best:
		data["best_level"][difficulty] = level_num

	var just_unlocked_hell := false
	if difficulty == DIFF_HARD and level_num >= HELL_UNLOCK_LEVEL and not bool(data.get("hell_unlocked", false)):
		data["hell_unlocked"] = true
		just_unlocked_hell = true

	write_save(data)
	return {
		"is_new_best": is_new_best,
		"best_level": int(data["best_level"].get(difficulty, level_num)),
		"just_unlocked_hell": just_unlocked_hell,
	}


static func get_history() -> Array:
	var data := load_save()
	var hist: Variant = data.get("history", [])
	if typeof(hist) == TYPE_ARRAY:
		return (hist as Array).duplicate(true)
	return []


static func format_history_result(item: Dictionary) -> String:
	var rkey := String(item.get("result_key", ""))
	var rstage := int(item.get("result_stage", item.get("reached_level", 1)))
	if not rkey.is_empty():
		return I18n.tr_fmt(rkey, [rstage])
	# Fallback for older v1.0 saves without result_key
	var status := String(item.get("status", "ended"))
	var reached := int(item.get("reached_level", 1))
	match status:
		"active":
			return I18n.tr_fmt("hist_active_level", [reached])
		"abandoned":
			return I18n.tr_fmt("hist_abandoned", [reached])
		_:
			return I18n.tr_fmt("hist_ended_dead", [reached])


static func create_history_entry(run_id: String, difficulty: String, seed_val: int, seed_text: String, start_level: int) -> void:
	var data := load_save()
	var hist: Array = data.get("history", [])

	for item in hist:
		if typeof(item) == TYPE_DICTIONARY and String(item.get("status", "")) == "active":
			item["status"] = "abandoned"
			var r_lvl := int(item.get("reached_level", 1))
			item["result_key"] = "hist_abandoned"
			item["result_stage"] = r_lvl

	var entry := {
		"run_id": run_id,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"difficulty": difficulty,
		"seed": seed_val,
		"seed_text": seed_text,
		"start_level": start_level,
		"reached_level": start_level,
		"cleared_count": 0,
		"rooms_cleared": 0,
		"max_power": 0,
		"total_steps": 0,
		"status": "active",
		"result_key": "hist_active_level",
		"result_stage": start_level,
	}
	hist.insert(0, entry)
	while hist.size() > MAX_HISTORY_ITEMS:
		hist.pop_back()
	data["history"] = hist
	write_save(data)


static func update_history_entry(run_id: String, fields: Dictionary) -> void:
	if run_id.is_empty():
		return
	var data := load_save()
	var hist: Array = data.get("history", [])
	for item in hist:
		if typeof(item) == TYPE_DICTIONARY and String(item.get("run_id", "")) == run_id:
			for k in fields.keys():
				item[k] = fields[k]
			item["updated_at"] = Time.get_datetime_string_from_system(false, true)
			data["history"] = hist
			write_save(data)
			return


static func reset_progress_keep_settings() -> void:
	var cur := load_save()
	var fresh := _default_save()
	fresh["settings"] = cur["settings"].duplicate(true)
	write_save(fresh)
