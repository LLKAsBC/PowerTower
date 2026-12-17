class_name TowerArena
extends Node2D

signal state_changed(hero_power: int, steps: int, can_undo: bool)
signal hover_changed(tooltip_text: String)
signal victory_triggered(final_power: int, steps: int)
signal defeat_triggered(reason: String)
signal board_updated()
signal room_conquered()

const MAX_VISIBLE_ROWS := 5

const SPRITE_PATHS := {
	"hero_idle": "res://assets/sprites/units/hero_idle.png",
	"enemy_imp": "res://assets/sprites/units/enemy_imp.png",
	"enemy_orc": "res://assets/sprites/units/enemy_orc.png",
	"enemy_abyss_knight": "res://assets/sprites/units/enemy_abyss_knight.png",
	"enemy_grow_beast": "res://assets/sprites/units/enemy_grow_beast.png",
	"enemy_boss": "res://assets/sprites/units/enemy_boss.png",
	"item_potion_add": "res://assets/sprites/items/item_potion_add.png",
	"item_sacred_sword": "res://assets/sprites/items/item_sacred_sword.png",
	"trap_curse_sub": "res://assets/sprites/items/trap_curse_sub.png",
	"trap_void_div": "res://assets/sprites/items/trap_void_div.png",
	"overlay_sealed_chain": "res://assets/sprites/overlays/overlay_sealed_chain.png",
	"overlay_fog_room": "res://assets/sprites/overlays/overlay_fog_room.png",
	"bg_twilight_sky": "res://assets/sprites/env/bg_twilight_sky.png",
	"ground_terrace": "res://assets/sprites/env/ground_terrace.png",
	"tower_hero_pedestal": "res://assets/sprites/env/tower_hero_pedestal.png",
	"tower_room_bg": "res://assets/sprites/env/tower_room_bg.png",
	"tower_room_cleared": "res://assets/sprites/env/tower_room_cleared.png",
	"tower_top_battlement": "res://assets/sprites/env/tower_top_battlement.png",
	"vfx_sword_slash": "res://assets/sprites/vfx/vfx_sword_slash.png",
}

var ui_font: Font
var sfx: SfxManager

var demo_mode: bool = true
var fog_enabled: bool = false
var fog_visible_floors: int = 2
var combat_hints: bool = true
var touch_confirm: bool = false

var level_dict: Dictionary = {}
var towers: Array = []
var tower_collapse: Array[int] = []
var hero_power: int = 5
var steps: int = 0
var hero_room: Vector2i = Vector2i(-1, 0)
var undo_stack: Array = []
var is_ended: bool = false
var is_dead: bool = false
var last_death_reason: String = ""

var _tex: Dictionary = {}

# Animation & interaction state
var _time: float = 0.0
var _visual_collapse: Array[float] = []
var _scroll_floors: float = 0.0
var _target_scroll_floors: float = 0.0
var _animating: bool = false
var _anim_t: float = 0.0
var _anim_dur: float = 0.24
var _anim_from: Vector2 = Vector2.ZERO
var _anim_to: Vector2 = Vector2.ZERO
var _pending_target: Vector2i = Vector2i(-1, -1)
var _hero_draw_pos: Vector2 = Vector2.ZERO
var _hero_pop: float = 0.0
var _hero_facing: float = 1.0
var _death_t: float = 0.0

var _shake_amp: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _hovered_room: Vector2i = Vector2i(-1, -1)
var _armed_room: Vector2i = Vector2i(-1, -1)
var _touch_drag_accum: float = 0.0

# Cached layout rectangles
var _hero_pedestal_rect: Rect2 = Rect2()
var _room_rects: Dictionary = {}
var _tower_x: Array[float] = []
var _scroll_up_rect: Rect2 = Rect2()
var _scroll_down_rect: Rect2 = Rect2()
var _room_size: Vector2 = Vector2(180, 102)
var _ground_y: float = 636.0
var _top_clip_y: float = 96.0
var _unit_scale: float = 0.90

# Ambient & FX pools
var _stars: Array = []
var _embers: Array = []
var _particles: Array = []
var _floaters: Array = []
var _slashes: Array = []


func _ready() -> void:
	_load_sprites()
	_init_ambient()


func _load_sprites() -> void:
	_tex.clear()
	for key_v in SPRITE_PATHS.keys():
		var key: String = str(key_v)
		var path: String = SPRITE_PATHS[key]
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is Texture2D:
				_tex[key] = res


func _get_tex(key: String) -> Texture2D:
	if _tex.has(key):
		return _tex[key] as Texture2D
	return null


func _init_ambient() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	_stars.clear()
	for i in range(42):
		_stars.append({
			"pos": Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 320.0)),
			"r": rng.randf_range(1.0, 2.2),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(1.0, 3.0),
		})
	_embers.clear()
	for i in range(26):
		_embers.append({
			"pos": Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(100.0, 720.0)),
			"vy": rng.randf_range(-18.0, -45.0),
			"vx": rng.randf_range(-12.0, 12.0),
			"r": rng.randf_range(1.5, 3.0),
			"phase": rng.randf_range(0.0, TAU),
		})


func apply_gameplay_settings(settings: Dictionary) -> void:
	combat_hints = bool(settings.get("combat_hints", true))
	touch_confirm = bool(settings.get("touch_confirm", OS.has_feature("mobile")))
	if not touch_confirm:
		_armed_room = Vector2i(-1, -1)
	_update_hover_tooltip()
	queue_redraw()


func refresh_locale_texts() -> void:
	_update_hover_tooltip()
	queue_redraw()


func set_demo_mode(enabled: bool) -> void:
	demo_mode = enabled
	_hovered_room = Vector2i(-1, -1)
	_armed_room = Vector2i(-1, -1)
	_particles.clear()
	_floaters.clear()
	_slashes.clear()
	queue_redraw()


func set_fog_rules(enabled: bool, visible_floors: int = 2) -> void:
	fog_enabled = enabled
	fog_visible_floors = maxi(1, visible_floors)
	queue_redraw()


func load_level(lvl: Dictionary, fog: bool = false, fog_floors: int = 2) -> void:
	demo_mode = false
	fog_enabled = fog
	fog_visible_floors = maxi(1, fog_floors)
	level_dict = lvl.duplicate(true)
	hero_power = int(level_dict.get("start_power", 5))
	steps = 0
	hero_room = Vector2i(-1, 0)
	undo_stack.clear()
	is_ended = false
	is_dead = false
	last_death_reason = ""
	_animating = false
	_hovered_room = Vector2i(-1, -1)
	_armed_room = Vector2i(-1, -1)
	_hero_pop = 0.0
	_hero_facing = 1.0
	_death_t = 0.0
	_scroll_floors = 0.0
	_target_scroll_floors = 0.0
	_particles.clear()
	_floaters.clear()
	_slashes.clear()

	towers.clear()
	tower_collapse.clear()
	_visual_collapse.clear()
	var raw_towers: Array = level_dict.get("towers", [])
	for t_arr in raw_towers:
		var tower_copy: Array = []
		for r in t_arr:
			var rd: Dictionary = r.duplicate(true)
			rd["cleared"] = false
			rd["base_val"] = int(rd.get("val", 0))
			rd["cur_val"] = int(rd.get("val", 0))
			rd["grow"] = int(rd.get("grow", 0))
			rd["sealed"] = bool(rd.get("sealed", false))
			rd["pulse"] = 0.0
			tower_copy.append(rd)
		towers.append(tower_copy)
		tower_collapse.append(0)
		_visual_collapse.append(0.0)

	_recompute_layout()
	_hero_draw_pos = _get_hero_anchor(hero_room)
	state_changed.emit(hero_power, steps, false)
	hover_changed.emit(_default_tip_text())
	queue_redraw()


func load_from_checkpoint(lvl: Dictionary, board_state: Dictionary, fog: bool, fog_floors: int) -> void:
	demo_mode = false
	fog_enabled = fog
	fog_visible_floors = maxi(1, fog_floors)
	level_dict = lvl.duplicate(true)
	hero_power = int(board_state.get("hero_power", level_dict.get("start_power", 5)))
	steps = int(board_state.get("steps", 0))
	hero_room = _arr_to_vec2i(board_state.get("hero_room", [-1, 0]))
	is_dead = bool(board_state.get("is_dead", false))
	is_ended = bool(board_state.get("is_ended", false))
	last_death_reason = String(board_state.get("death_reason", ""))
	_animating = false
	_hovered_room = Vector2i(-1, -1)
	_armed_room = Vector2i(-1, -1)
	_hero_pop = 0.0
	_hero_facing = 1.0
	_death_t = 1.0 if is_dead else 0.0
	_scroll_floors = 0.0
	_target_scroll_floors = 0.0
	_particles.clear()
	_floaters.clear()
	_slashes.clear()

	towers.clear()
	var saved_towers: Array = board_state.get("towers", [])
	for t_arr in saved_towers:
		var tower_copy: Array = []
		for r in t_arr:
			var rd: Dictionary = (r as Dictionary).duplicate(true)
			rd["cleared"] = bool(rd.get("cleared", false))
			rd["base_val"] = int(rd.get("base_val", rd.get("val", 0)))
			rd["cur_val"] = int(rd.get("cur_val", rd.get("val", 0)))
			rd["grow"] = int(rd.get("grow", 0))
			rd["sealed"] = bool(rd.get("sealed", false))
			rd["pulse"] = 0.0
			tower_copy.append(rd)
		towers.append(tower_copy)

	tower_collapse.clear()
	_visual_collapse.clear()
	var saved_col: Variant = board_state.get("tower_collapse", null)
	for ti in range(towers.size()):
		var col_val := 0
		if typeof(saved_col) == TYPE_ARRAY and ti < (saved_col as Array).size():
			col_val = int(saved_col[ti])
		else:
			for fi in range(towers[ti].size()):
				if bool(towers[ti][fi].get("cleared", false)):
					col_val = maxi(col_val, fi)
		tower_collapse.append(col_val)
		_visual_collapse.append(float(col_val))

	undo_stack.clear()
	var saved_undo: Array = board_state.get("undo_stack", [])
	for snap in saved_undo:
		var sd: Dictionary = (snap as Dictionary).duplicate(true)
		sd["hero_room"] = _arr_to_vec2i(sd.get("hero_room", [-1, 0]))
		undo_stack.append(sd)

	_recompute_layout()
	_hero_draw_pos = _get_hero_anchor(hero_room)
	state_changed.emit(hero_power, steps, undo_stack.size() > 0)
	hover_changed.emit(_default_tip_text())
	queue_redraw()


func export_board_state() -> Dictionary:
	var serialized_undo: Array = []
	for snap in undo_stack:
		var sd: Dictionary = (snap as Dictionary).duplicate(true)
		var hr: Vector2i = sd.get("hero_room", Vector2i(-1, 0))
		sd["hero_room"] = [hr.x, hr.y]
		serialized_undo.append(sd)

	var clean_towers: Array = []
	for t_arr in towers:
		var tc: Array = []
		for r in t_arr:
			var rd: Dictionary = (r as Dictionary).duplicate(true)
			rd["pulse"] = 0.0
			tc.append(rd)
		clean_towers.append(tc)

	var col_copy: Array = []
	for c in tower_collapse:
		col_copy.append(c)

	return {
		"hero_power": hero_power,
		"steps": steps,
		"hero_room": [hero_room.x, hero_room.y],
		"towers": clean_towers,
		"tower_collapse": col_copy,
		"undo_stack": serialized_undo,
		"is_dead": is_dead,
		"is_ended": is_ended,
		"death_reason": last_death_reason,
	}


func _arr_to_vec2i(v: Variant) -> Vector2i:
	if v is Vector2i:
		return v
	if v is Array and (v as Array).size() >= 2:
		return Vector2i(int(v[0]), int(v[1]))
	return Vector2i(-1, 0)


func _max_scroll_floors() -> float:
	var max_rem := 0
	for ti in range(towers.size()):
		var col := tower_collapse[ti] if ti < tower_collapse.size() else 0
		var rem: int = towers[ti].size() - col
		max_rem = maxi(max_rem, rem)
	return float(maxi(0, max_rem - MAX_VISIBLE_ROWS))


func _default_tip_text() -> String:
	var has_tall := _max_scroll_floors() > 0.0
	if fog_enabled:
		return I18n.tr_fmt("tip_default_fog", [fog_visible_floors])
	if has_tall:
		return I18n.tr_key("tip_default_tall")
	return I18n.tr_key("tip_default")


func restart_level() -> void:
	if not level_dict.is_empty():
		load_level(level_dict, fog_enabled, fog_visible_floors)
		board_updated.emit()


func can_undo() -> bool:
	return undo_stack.size() > 0 and not _animating


func undo_move() -> bool:
	if undo_stack.is_empty() or _animating:
		return false
	var snap: Dictionary = undo_stack.pop_back()
	hero_power = int(snap["hero_power"])
	steps = int(snap["steps"])
	hero_room = _arr_to_vec2i(snap["hero_room"])
	towers = snap["towers"].duplicate(true)
	var snap_col: Variant = snap.get("tower_collapse", null)
	if typeof(snap_col) == TYPE_ARRAY and (snap_col as Array).size() == towers.size():
		tower_collapse.clear()
		for c in snap_col:
			tower_collapse.append(int(c))
	else:
		for ti in range(towers.size()):
			var col_val := 0
			for fi in range(towers[ti].size()):
				if bool(towers[ti][fi].get("cleared", false)):
					col_val = maxi(col_val, fi)
			if ti < tower_collapse.size():
				tower_collapse[ti] = col_val
	is_ended = false
	is_dead = false
	last_death_reason = ""
	_armed_room = Vector2i(-1, -1)
	_target_scroll_floors = 0.0
	_recompute_layout()
	_hero_draw_pos = _get_hero_anchor(hero_room)
	_hero_pop = 0.25
	if sfx != null:
		sfx.play("undo")
	state_changed.emit(hero_power, steps, undo_stack.size() > 0)
	_update_hover_tooltip()
	board_updated.emit()
	queue_redraw()
	return true


func is_room_visible(t_idx: int, f_idx: int) -> bool:
	if not fog_enabled:
		return true
	if t_idx < 0 or t_idx >= towers.size():
		return false
	var tower: Array = towers[t_idx]
	if f_idx < 0 or f_idx >= tower.size():
		return false
	var room: Dictionary = tower[f_idx]
	if bool(room.get("cleared", false)):
		return true
	var uncleared_below := 0
	for i in range(f_idx):
		if not bool(tower[i].get("cleared", false)):
			uncleared_below += 1
	return uncleared_below < fog_visible_floors


func is_room_locked(t_idx: int, f_idx: int) -> bool:
	if t_idx < 0 or t_idx >= towers.size():
		return true
	var tower: Array = towers[t_idx]
	if f_idx < 0 or f_idx >= tower.size():
		return true
	var room: Dictionary = tower[f_idx]
	if not bool(room.get("sealed", false)):
		return false
	if f_idx <= 0:
		return false
	var below: Dictionary = tower[f_idx - 1]
	return not bool(below.get("cleared", false))


func get_dynamic_hint() -> String:
	var path: Array = level_dict.get("golden_path", [])
	for coord in path:
		var t := int(coord[0])
		var f := int(coord[1])
		if t >= 0 and t < towers.size() and f >= 0 and f < towers[t].size():
			var room: Dictionary = towers[t][f]
			if not bool(room.get("cleared", false)) and not is_room_locked(t, f) and is_room_visible(t, f):
				return I18n.tr_fmt("hint_next_tower", [t + 1])
	return I18n.tr_key("hint_fallback")


func _recompute_layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280.0, 720.0)

	_top_clip_y = 92.0
	var bottom_margin := 84.0
	_ground_y = vp.y - bottom_margin
	var avail_h := _ground_y - _top_clip_y

	var num_towers: int = maxi(1, towers.size())
	var max_visible_h := 1
	for ti in range(towers.size()):
		var col := tower_collapse[ti] if ti < tower_collapse.size() else 0
		max_visible_h = maxi(max_visible_h, mini(MAX_VISIBLE_ROWS, towers[ti].size() - col))
	var rows_for_sizing := clampi(max_visible_h, 4, MAX_VISIBLE_ROWS)

	var floor_h: float = minf(114.0, (avail_h - 36.0) / float(rows_for_sizing))
	_unit_scale = clampf(floor_h / 114.0, 0.80, 1.0)

	var room_w: float = 196.0
	var hero_w: float = 158.0
	var gap: float = 54.0
	if num_towers == 2:
		room_w = 192.0
		gap = 50.0
	elif num_towers == 3:
		room_w = 178.0
		gap = 40.0
	elif num_towers >= 4:
		room_w = 162.0
		hero_w = 142.0
		gap = 28.0

	var total_w := hero_w + gap * float(num_towers) + room_w * float(num_towers)
	var max_w := vp.x - 104.0 # Leave clean margin for right-side scroll buttons on tall levels
	if total_w > max_w:
		var shrink := max_w / total_w
		room_w *= shrink
		hero_w *= shrink
		gap *= shrink
		total_w = max_w

	_room_size = Vector2(room_w, floor_h)
	var start_x := (vp.x - total_w) * 0.5

	_hero_pedestal_rect = Rect2(start_x, _ground_y - floor_h, hero_w, floor_h)

	_room_rects.clear()
	_tower_x.clear()
	var cur_x := start_x + hero_w + gap
	for t_idx in range(towers.size()):
		var tower: Array = towers[t_idx]
		_tower_x.append(cur_x)
		var vis_col := _visual_collapse[t_idx] if t_idx < _visual_collapse.size() else 0.0
		for f_idx in range(tower.size()):
			var visual_row := float(f_idx) - vis_col - _scroll_floors
			var ry := _ground_y - (visual_row + 1.0) * floor_h
			_room_rects[Vector2i(t_idx, f_idx)] = Rect2(cur_x, ry, room_w, floor_h)
		cur_x += room_w + gap

	# Right-margin interactive scroll buttons for non-wheel / mobile / trackpad players
	var btn_x := vp.x - 58.0
	var mid_y := (_top_clip_y + _ground_y) * 0.5
	_scroll_up_rect = Rect2(btn_x, mid_y - 54.0, 44.0, 44.0)
	_scroll_down_rect = Rect2(btn_x, mid_y + 10.0, 44.0, 44.0)


func _get_hero_anchor(room_coord: Vector2i) -> Vector2:
	if room_coord.x < 0:
		return Vector2(_hero_pedestal_rect.get_center().x, _hero_pedestal_rect.end.y - 8.0 * _unit_scale)
	if _room_rects.has(room_coord):
		var r: Rect2 = _room_rects[room_coord]
		return Vector2(r.get_center().x, r.end.y - 8.0 * _unit_scale)
	return Vector2(200.0, _ground_y - 8.0)


func _process(delta: float) -> void:
	_time += delta

	var col_changed := false
	for ti in range(mini(tower_collapse.size(), _visual_collapse.size())):
		var target_c := float(tower_collapse[ti])
		var cur_c := _visual_collapse[ti]
		if absf(target_c - cur_c) > 0.002:
			_visual_collapse[ti] = lerpf(cur_c, target_c, minf(1.0, delta * 11.0))
			col_changed = true
		elif cur_c != target_c:
			_visual_collapse[ti] = target_c
			col_changed = true

	var max_sc := _max_scroll_floors()
	_target_scroll_floors = clampf(_target_scroll_floors, 0.0, max_sc)
	if absf(_target_scroll_floors - _scroll_floors) > 0.002:
		_scroll_floors = lerpf(_scroll_floors, _target_scroll_floors, minf(1.0, delta * 14.0))
		col_changed = true
	elif _scroll_floors != _target_scroll_floors:
		_scroll_floors = _target_scroll_floors
		col_changed = true

	if col_changed and not demo_mode:
		_recompute_layout()
		if not _animating and not is_dead:
			_hero_draw_pos = _get_hero_anchor(hero_room)

	var vp := get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	for e in _embers:
		var pos: Vector2 = e["pos"]
		pos.y += float(e["vy"]) * delta
		pos.x += (float(e["vx"]) + sin(_time * 1.8 + float(e["phase"])) * 10.0) * delta
		if pos.y < -10.0:
			pos.y = vp.y + 10.0
			pos.x = fmod(pos.x + vp.x, vp.x)
		e["pos"] = pos

	if _hero_pop > 0.0:
		_hero_pop = maxf(0.0, _hero_pop - delta * 2.8)

	if is_dead:
		_death_t = minf(1.0, _death_t + delta * 4.2)
	else:
		_death_t = 0.0

	for t_arr in towers:
		for r in t_arr:
			if float(r.get("pulse", 0.0)) > 0.0:
				r["pulse"] = maxf(0.0, float(r["pulse"]) - delta * 2.5)

	if _shake_amp > 0.01:
		_shake_amp = maxf(0.0, _shake_amp - delta * 36.0)
		_shake_offset = Vector2(
			sin(_time * 85.0) * _shake_amp,
			cos(_time * 97.0) * _shake_amp * 0.75
		)
	else:
		_shake_offset = Vector2.ZERO

	if _animating:
		_anim_t += delta / _anim_dur
		var t := clampf(_anim_t, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 3.0)
		var arc_h := 56.0 + _anim_from.distance_to(_anim_to) * 0.12
		var p := _anim_from.lerp(_anim_to, eased)
		p.y -= sin(t * PI) * arc_h
		_hero_draw_pos = p
		if _anim_t >= 1.0:
			_animating = false
			_resolve_room_entry(_pending_target)

	var i := _particles.size() - 1
	while i >= 0:
		var pt: Dictionary = _particles[i]
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			var vel: Vector2 = pt["vel"]
			vel.y += float(pt["grav"]) * delta
			pt["vel"] = vel
			pt["pos"] = Vector2(pt["pos"]) + vel * delta
		i -= 1

	i = _floaters.size() - 1
	while i >= 0:
		var fl: Dictionary = _floaters[i]
		fl["life"] = float(fl["life"]) - delta
		if float(fl["life"]) <= 0.0:
			_floaters.remove_at(i)
		else:
			fl["pos"] = Vector2(fl["pos"]) + Vector2(0.0, -52.0 * delta)
		i -= 1

	i = _slashes.size() - 1
	while i >= 0:
		var sl: Dictionary = _slashes[i]
		sl["life"] = float(sl["life"]) - delta
		if float(sl["life"]) <= 0.0:
			_slashes.remove_at(i)
		i -= 1

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if demo_mode or is_ended or _animating:
		return
	if event is InputEventScreenDrag:
		var max_sc := _max_scroll_floors()
		if max_sc > 0.0:
			_touch_drag_accum += event.relative.y
			if absf(_touch_drag_accum) >= 34.0:
				var delta_floors := _touch_drag_accum / 68.0
				_target_scroll_floors = clampf(_target_scroll_floors + delta_floors, 0.0, max_sc)
				_touch_drag_accum = 0.0
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			var max_sc := _max_scroll_floors()
			if max_sc > 0.0:
				_target_scroll_floors = clampf(_target_scroll_floors + 1.0, 0.0, max_sc)
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _target_scroll_floors > 0.0:
				_target_scroll_floors = clampf(_target_scroll_floors - 1.0, 0.0, _max_scroll_floors())
			return
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var mp: Vector2 = make_input_local(event).position
			# Check right-margin scroll buttons first
			if _max_scroll_floors() > 0.0:
				if _scroll_up_rect.has_point(mp):
					if sfx != null:
						sfx.play("click")
					_target_scroll_floors = clampf(_target_scroll_floors + 1.0, 0.0, _max_scroll_floors())
					return
				if _scroll_down_rect.has_point(mp):
					if sfx != null:
						sfx.play("click")
					_target_scroll_floors = clampf(_target_scroll_floors - 1.0, 0.0, _max_scroll_floors())
					return
			var hit := _hit_test_room(mp)
			if hit.x >= 0:
				_handle_room_click(hit)
			else:
				_armed_room = Vector2i(-1, -1)
				_update_hover_tooltip()
	elif event is InputEventMouseMotion:
		var mp: Vector2 = make_input_local(event).position
		var hit := _hit_test_room(mp)
		if hit != _hovered_room:
			_hovered_room = hit
			_update_hover_tooltip()


func _handle_room_click(coord: Vector2i) -> void:
	var t := coord.x
	var f := coord.y
	var room: Dictionary = towers[t][f]
	if bool(room["cleared"]):
		_armed_room = Vector2i(-1, -1)
		return
	if not is_room_visible(t, f) or is_room_locked(t, f):
		_armed_room = Vector2i(-1, -1)
		_try_enter_room(coord)
		return
	if touch_confirm:
		if _armed_room != coord:
			_armed_room = coord
			_hovered_room = coord
			if sfx != null:
				sfx.play("click", 1.12)
			_update_hover_tooltip()
			queue_redraw()
			return
		_armed_room = Vector2i(-1, -1)
	_try_enter_room(coord)


func _hit_test_room(pos: Vector2) -> Vector2i:
	if pos.y > _ground_y or pos.y < _top_clip_y - 8.0:
		return Vector2i(-1, -1)
	for coord_v in _room_rects.keys():
		var coord: Vector2i = coord_v
		var t_i: int = coord.x
		var f_i: int = coord.y
		var col := tower_collapse[t_i] if t_i < tower_collapse.size() else 0
		if f_i < col:
			continue
		var rect: Rect2 = _room_rects[coord]
		if rect.end.y <= _top_clip_y or rect.position.y >= _ground_y:
			continue
		if rect.has_point(pos):
			return coord
	return Vector2i(-1, -1)


func _update_hover_tooltip() -> void:
	var focus := _armed_room if (touch_confirm and _armed_room.x >= 0) else _hovered_room
	if focus.x < 0:
		hover_changed.emit(_default_tip_text())
		return
	var t := focus.x
	var f := focus.y
	if t >= towers.size() or f >= towers[t].size():
		hover_changed.emit(_default_tip_text())
		return
	var room: Dictionary = towers[t][f]
	var visible := is_room_visible(t, f)
	var locked := is_room_locked(t, f)
	var tip := LevelData.get_room_tooltip(room, int(room["cur_val"]), hero_power, locked, not visible, f + 1)
	if touch_confirm and _armed_room == focus and visible and not locked and not bool(room["cleared"]):
		tip += I18n.tr_key("tip_tap_confirm_suffix")
	hover_changed.emit(tip)


func _try_enter_room(coord: Vector2i) -> void:
	var t := coord.x
	var f := coord.y
	var room: Dictionary = towers[t][f]
	if bool(room["cleared"]):
		return
	if not is_room_visible(t, f):
		if sfx != null:
			sfx.play("locked")
		_shake_amp = 4.0
		var r_fog: Rect2 = _room_rects[coord]
		_spawn_floater(r_fog.get_center(), I18n.tr_key("flt_fog"), Color(0.72, 0.78, 0.96))
		return
	if is_room_locked(t, f):
		if sfx != null:
			sfx.play("locked")
		_shake_amp = 4.0
		var r: Rect2 = _room_rects[coord]
		_spawn_floater(r.get_center(), I18n.tr_key("flt_locked"), Color(1.0, 0.78, 0.3))
		return

	_target_scroll_floors = 0.0
	_scroll_floors = 0.0
	_armed_room = Vector2i(-1, -1)
	_recompute_layout()

	var col_snap: Array = []
	for c in tower_collapse:
		col_snap.append(c)
	undo_stack.append({
		"hero_power": hero_power,
		"steps": steps,
		"hero_room": hero_room,
		"towers": towers.duplicate(true),
		"tower_collapse": col_snap,
	})

	_animating = true
	_anim_t = 0.0
	_anim_from = _hero_draw_pos
	_anim_to = _get_hero_anchor(coord)
	_pending_target = coord
	if _anim_to.x < _anim_from.x - 4.0:
		_hero_facing = -1.0
	elif _anim_to.x > _anim_from.x + 4.0:
		_hero_facing = 1.0


func _resolve_room_entry(coord: Vector2i) -> void:
	var t := coord.x
	var f := coord.y
	var room: Dictionary = towers[t][f]
	var rtype: String = room["type"]
	var val: int = int(room["cur_val"])
	var center: Vector2 = _room_rects[coord].get_center()

	var prev_vis: Array[bool] = []
	if fog_enabled:
		for fi in range(towers[t].size()):
			prev_vis.append(is_room_visible(t, fi))

	var won_level := false
	var died := false
	var death_reason := ""

	match rtype:
		"enemy", "grow_enemy", "boss":
			if hero_power > val:
				hero_power += val
				room["cleared"] = true
				hero_room = coord
				_hero_draw_pos = _get_hero_anchor(coord)
				_hero_pop = 1.0
				_spawn_slash(center, Color(1.0, 0.92, 0.55))
				_spawn_burst(center, Color(0.95, 0.35, 0.35), 22 if rtype != "boss" else 48)
				_spawn_floater(center + Vector2(0, -24), "+%d" % val, Color(0.35, 1.0, 0.55))
				_shake_amp = 9.0 if rtype != "boss" else 16.0
				if rtype == "boss":
					won_level = true
					if sfx != null:
						sfx.play("boss_kill")
						sfx.play("victory")
					_spawn_burst(center, Color(1.0, 0.85, 0.25), 36)
				else:
					if sfx != null:
						sfx.play("kill", randf_range(0.94, 1.08))
			else:
				died = true
				if hero_power == val:
					death_reason = I18n.tr_fmt("die_equal", [hero_power, val])
				else:
					death_reason = I18n.tr_fmt("die_higher", [val, hero_power])
				_spawn_slash(center, Color(1.0, 0.22, 0.22))
				_spawn_burst(center, Color(1.0, 0.2, 0.2), 28)
				_spawn_floater(center + Vector2(0, -24), I18n.tr_key("flt_weak"), Color(1.0, 0.35, 0.35))
				_shake_amp = 15.0
				if sfx != null:
					sfx.play("defeat")
		"buff_add":
			hero_power += val
			room["cleared"] = true
			hero_room = coord
			_hero_draw_pos = _get_hero_anchor(coord)
			_hero_pop = 1.0
			_spawn_burst(center, Color(0.25, 0.95, 0.72), 20)
			_spawn_floater(center + Vector2(0, -24), "+%d" % val, Color(0.3, 1.0, 0.82))
			_shake_amp = 4.0
			if sfx != null:
				sfx.play("buff_add")
		"buff_mul":
			hero_power *= val
			room["cleared"] = true
			hero_room = coord
			_hero_draw_pos = _get_hero_anchor(coord)
			_hero_pop = 1.25
			_spawn_burst(center, Color(1.0, 0.85, 0.22), 30)
			_spawn_floater(center + Vector2(0, -28), I18n.tr_fmt("flt_mul_burst", [val]), Color(1.0, 0.9, 0.3))
			_shake_amp = 10.0
			if sfx != null:
				sfx.play("buff_mul")
		"trap_sub":
			hero_power -= val
			if hero_power <= 0:
				hero_power = 0
				died = true
				death_reason = I18n.tr_fmt("die_trap_sub", [val])
				_spawn_burst(center, Color(0.7, 0.2, 1.0), 26)
				_spawn_floater(center + Vector2(0, -24), I18n.tr_key("flt_zero"), Color(1.0, 0.35, 0.45))
				_shake_amp = 14.0
				if sfx != null:
					sfx.play("defeat")
			else:
				room["cleared"] = true
				hero_room = coord
				_hero_draw_pos = _get_hero_anchor(coord)
				_hero_pop = 0.6
				_spawn_burst(center, Color(0.68, 0.32, 0.95), 18)
				_spawn_floater(center + Vector2(0, -24), "-%d" % val, Color(0.88, 0.45, 1.0))
				_shake_amp = 7.0
				if sfx != null:
					sfx.play("trap")
		"trap_div":
			hero_power = int(hero_power / maxi(1, val))
			if hero_power <= 0:
				hero_power = 0
				died = true
				death_reason = I18n.tr_fmt("die_trap_div", [val])
				_spawn_burst(center, Color(0.7, 0.2, 1.0), 26)
				_spawn_floater(center + Vector2(0, -24), I18n.tr_key("flt_zero"), Color(1.0, 0.35, 0.45))
				_shake_amp = 14.0
				if sfx != null:
					sfx.play("defeat")
			else:
				room["cleared"] = true
				hero_room = coord
				_hero_draw_pos = _get_hero_anchor(coord)
				_hero_pop = 0.6
				_spawn_burst(center, Color(0.68, 0.32, 0.95), 20)
				_spawn_floater(center + Vector2(0, -24), "÷%d" % val, Color(0.88, 0.45, 1.0))
				_shake_amp = 8.0
				if sfx != null:
					sfx.play("trap")

	if died:
		is_dead = true
		is_ended = true
		last_death_reason = death_reason
		_hero_draw_pos = _anim_from.lerp(_anim_to, 0.55)
		state_changed.emit(hero_power, steps, undo_stack.size() > 0)
		board_updated.emit()
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if is_dead and not demo_mode:
				defeat_triggered.emit(death_reason)
		)
		return

	steps += 1
	room_conquered.emit()

	if t < tower_collapse.size() and f > tower_collapse[t]:
		tower_collapse[t] = f
		if t < _tower_x.size():
			var base_center := Vector2(_tower_x[t] + _room_size.x * 0.5, _ground_y - 4.0)
			_spawn_burst(base_center, Color(0.58, 0.54, 0.66), 14)

	var tower: Array = towers[t]
	if f + 1 < tower.size():
		var above: Dictionary = tower[f + 1]
		if bool(above["sealed"]) and not bool(above["cleared"]):
			var above_rect: Rect2 = _room_rects[Vector2i(t, f + 1)]
			var seam_pos := Vector2(above_rect.get_center().x, above_rect.end.y)
			_spawn_burst(seam_pos, Color(0.95, 0.82, 0.45), 14)
			_spawn_floater(seam_pos + Vector2(0, -14), I18n.tr_key("flt_unlock"), Color(1.0, 0.88, 0.42))
			if sfx != null and not won_level:
				sfx.play("unlock")

	if fog_enabled and not won_level:
		for fi in range(tower.size()):
			if not prev_vis[fi] and is_room_visible(t, fi):
				var rev_rect: Rect2 = _room_rects[Vector2i(t, fi)]
				if rev_rect.position.y >= _top_clip_y - _room_size.y:
					_spawn_burst(rev_rect.get_center(), Color(0.55, 0.85, 1.0), 16)
					_spawn_floater(rev_rect.get_center() + Vector2(0, -10), I18n.tr_key("flt_reveal"), Color(0.68, 0.92, 1.0))
				if sfx != null:
					sfx.play("reveal")

	if not won_level:
		for ti in range(towers.size()):
			for fi in range(towers[ti].size()):
				var r_other: Dictionary = towers[ti][fi]
				if not bool(r_other["cleared"]) and int(r_other["grow"]) > 0:
					var g: int = int(r_other["grow"])
					r_other["cur_val"] = int(r_other["cur_val"]) + g
					if is_room_visible(ti, fi):
						r_other["pulse"] = 1.0
						var rc_rect: Rect2 = _room_rects[Vector2i(ti, fi)]
						if rc_rect.position.y >= _top_clip_y and rc_rect.end.y <= _ground_y + 4.0:
							_spawn_floater(rc_rect.get_center() + Vector2(36, -28), "▲+%d" % g, Color(1.0, 0.62, 0.22))

	state_changed.emit(hero_power, steps, undo_stack.size() > 0)
	_update_hover_tooltip()

	if won_level:
		is_ended = true
		board_updated.emit()
		var final_p := hero_power
		var final_s := steps
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if is_ended and not is_dead and not demo_mode:
				victory_triggered.emit(final_p, final_s)
		)
	else:
		board_updated.emit()


func _spawn_burst(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(70.0, 260.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -55.0),
			"grav": 460.0,
			"r": randf_range(2.5, 6.2),
			"col": col.lightened(randf_range(-0.15, 0.25)),
			"life": randf_range(0.35, 0.72),
			"max_life": 0.72,
		})


func _spawn_floater(pos: Vector2, text: String, col: Color) -> void:
	_floaters.append({
		"pos": pos,
		"text": text,
		"col": col,
		"life": 0.95,
		"max_life": 0.95,
	})


func _spawn_slash(pos: Vector2, col: Color) -> void:
	_slashes.append({
		"pos": pos,
		"col": col,
		"life": 0.26,
		"max_life": 0.26,
		"ang": randf_range(-0.6, 0.6),
	})


func _draw() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280.0, 720.0)

	draw_set_transform(_shake_offset, 0.0, Vector2.ONE)

	_draw_backdrop_sky(vp)

	if demo_mode:
		_draw_ground_terrace(vp)
		_draw_demo_silhouettes(vp)
		_draw_embers()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	_recompute_layout()
	if not _animating and not is_dead:
		_hero_draw_pos = _get_hero_anchor(hero_room)

	for t_idx in range(towers.size()):
		_draw_tower(t_idx)

	_draw_ground_terrace(vp)
	_draw_tower_labels()
	_draw_hero_pedestal()

	var arc_target := _armed_room if (touch_confirm and _armed_room.x >= 0) else _hovered_room
	if not _animating and not is_ended and arc_target.x >= 0:
		if arc_target.x < towers.size() and arc_target.y < towers[arc_target.x].size():
			var hr: Dictionary = towers[arc_target.x][arc_target.y]
			if not bool(hr["cleared"]) and is_room_visible(arc_target.x, arc_target.y) and not is_room_locked(arc_target.x, arc_target.y):
				var target_center: Vector2 = _room_rects[arc_target].get_center()
				if target_center.y >= _top_clip_y and target_center.y <= _ground_y:
					_draw_attack_arc(_hero_draw_pos + Vector2(0, -34 * _unit_scale), target_center)

	_draw_hero_character(_hero_draw_pos)
	_draw_scroll_controls()

	_draw_slashes()
	_draw_particles()
	_draw_floaters()
	_draw_embers()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_scroll_controls() -> void:
	var max_sc := _max_scroll_floors()
	if max_sc <= 0.0:
		return
	var can_up := _target_scroll_floors < max_sc - 0.05
	var can_down := _target_scroll_floors > 0.05

	var bg_on := Color(0.14, 0.16, 0.28, 0.92)
	var bg_off := Color(0.10, 0.11, 0.18, 0.45)
	var bd_on := Color(1.0, 0.84, 0.36, 0.90)
	var bd_off := Color(0.36, 0.40, 0.54, 0.40)

	draw_rect(_scroll_up_rect, bg_on if can_up else bg_off)
	draw_rect(_scroll_up_rect, bd_on if can_up else bd_off, false, 2.0)
	_draw_centered_text(_scroll_up_rect.get_center(), "▲", 18, Color(1.0, 0.94, 0.70) if can_up else Color(0.5, 0.52, 0.62, 0.55))

	draw_rect(_scroll_down_rect, bg_on if can_down else bg_off)
	draw_rect(_scroll_down_rect, bd_on if can_down else bd_off, false, 2.0)
	_draw_centered_text(_scroll_down_rect.get_center(), "▼", 18, Color(1.0, 0.94, 0.70) if can_down else Color(0.5, 0.52, 0.62, 0.55))


func _draw_backdrop_sky(vp: Vector2) -> void:
	var bg_tex := _get_tex("bg_twilight_sky")
	if bg_tex != null:
		var tex_s := bg_tex.get_size()
		var scale_f := maxf(vp.x / maxf(1.0, tex_s.x), vp.y / maxf(1.0, tex_s.y))
		var draw_s := tex_s * scale_f
		var offset := (vp - draw_s) * 0.5
		draw_texture_rect(bg_tex, Rect2(offset, draw_s), false, Color(0.76, 0.76, 0.84, 1.0))
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.05, 0.11, 0.24))
		for s in _stars:
			var a := 0.22 + 0.45 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
			draw_circle(s["pos"], float(s["r"]), Color(0.95, 0.96, 1.0, a))
		return

	var bands := 14
	var top_col := Color(0.06, 0.08, 0.16)
	var mid_col := Color(0.13, 0.11, 0.24)
	var bot_col := Color(0.20, 0.14, 0.24)
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var y0 := t0 * vp.y
		var h := vp.y / float(bands) + 2.0
		var c := top_col.lerp(mid_col, t0 * 2.0) if t0 < 0.5 else mid_col.lerp(bot_col, (t0 - 0.5) * 2.0)
		draw_rect(Rect2(0.0, y0, vp.x, h), c)


func _draw_ground_terrace(vp: Vector2) -> void:
	var g_h := maxf(100.0, vp.y - _ground_y + 40.0)
	var ground_tex := _get_tex("ground_terrace")
	if ground_tex != null:
		draw_set_transform(_shake_offset + Vector2(0.0, _ground_y + g_h), 0.0, Vector2(1.0, -1.0))
		draw_texture_rect(ground_tex, Rect2(0.0, 0.0, vp.x, g_h), false, Color(0.76, 0.74, 0.84, 1.0))
		draw_set_transform(_shake_offset, 0.0, Vector2.ONE)
		draw_rect(Rect2(0.0, _ground_y, vp.x, g_h), Color(0.05, 0.05, 0.10, 0.42))
		draw_line(Vector2(0.0, _ground_y), Vector2(vp.x, _ground_y), Color(0.70, 0.64, 0.82, 0.72), 2.0)
		return
	draw_rect(Rect2(0.0, _ground_y, vp.x, g_h), Color(0.11, 0.10, 0.15))
	draw_rect(Rect2(0.0, _ground_y, vp.x, 7.0), Color(0.28, 0.25, 0.34))
	draw_line(Vector2(0.0, _ground_y), Vector2(vp.x, _ground_y), Color(0.52, 0.46, 0.60, 0.7), 2.0)


func _draw_embers() -> void:
	for e in _embers:
		var a := 0.45 + 0.35 * sin(_time * 4.0 + float(e["phase"]))
		draw_circle(e["pos"], float(e["r"]), Color(1.0, 0.62, 0.25, a))


func _draw_demo_silhouettes(vp: Vector2) -> void:
	_unit_scale = 1.0
	var left_r := Rect2(74, _ground_y - 310, 186, 310)
	var right_r := Rect2(vp.x - 260, _ground_y - 360, 186, 360)
	var room_tex := _get_tex("tower_room_bg")
	var bat_tex := _get_tex("tower_top_battlement")

	var demo_rects: Array[Rect2] = [left_r, right_r]
	for r: Rect2 in demo_rects:
		draw_rect(Rect2(r.position + Vector2(8, 6), r.size), Color(0, 0, 0, 0.42))
		draw_rect(r, Color(0.14, 0.12, 0.20, 0.95))
		if room_tex != null:
			var floors := 3
			var fh: float = r.size.y / float(floors)
			for fi in range(floors):
				var fr := Rect2(r.position.x + 8, r.end.y - float(fi + 1) * fh + 4, r.size.x - 16, fh - 8)
				draw_texture_rect(room_tex, fr, false, Color(0.62, 0.60, 0.72, 0.9))
		draw_rect(r, Color(0.42, 0.36, 0.54, 0.85), false, 3.0)
		if bat_tex != null:
			var bw: float = r.size.x + 22.0
			var bh: float = bw * (112.0 / 384.0)
			draw_texture_rect(bat_tex, Rect2(r.get_center().x - bw * 0.5, r.position.y - bh + 10.0, bw, bh), false)
		else:
			_draw_battlements(r, Color(0.19, 0.18, 0.27), Color(0.38, 0.34, 0.48))

	_draw_hero_character(Vector2(left_r.get_center().x, _ground_y - 12), true, 1)
	_draw_enemy_boss(Vector2(right_r.get_center().x, _ground_y - 12), 999, true)


func _draw_hero_pedestal() -> void:
	var r := _hero_pedestal_rect
	var ped_tex := _get_tex("tower_hero_pedestal")
	if ped_tex != null:
		var pw := r.size.x * 1.24
		var ph := pw * (240.0 / 320.0)
		var pr := Rect2(r.get_center().x - pw * 0.5, _ground_y - ph + 4.0, pw, ph)
		draw_texture_rect(ped_tex, pr, false, Color(0.76, 0.80, 0.96, 1.0))
		_draw_centered_text(Vector2(r.get_center().x, _ground_y + 18), I18n.tr_key("pedestal_label"), 14, Color(0.76, 0.88, 1.0, 0.95))
		return

	draw_rect(Rect2(r.position.x + 8, r.position.y + 8, r.size.x, r.size.y), Color(0, 0, 0, 0.38))
	draw_rect(r, Color(0.16, 0.20, 0.32))
	draw_rect(r, Color(0.38, 0.56, 0.84), false, 3.0)
	_draw_centered_text(Vector2(r.get_center().x, r.end.y + 18), I18n.tr_key("pedestal_label"), 14, Color(0.66, 0.82, 1.0, 0.9))


func _draw_tower(t_idx: int) -> void:
	var tower: Array = towers[t_idx]
	if tower.is_empty() or t_idx >= _tower_x.size():
		return

	var cur_x := _tower_x[t_idx]
	var room_w := _room_size.x
	var floor_h := _room_size.y
	var vis_col := _visual_collapse[t_idx] if t_idx < _visual_collapse.size() else 0.0

	var top_floor_idx := tower.size() - 1
	var top_v_row := float(top_floor_idx) - vis_col - _scroll_floors
	var top_visible := top_v_row < float(MAX_VISIBLE_ROWS) - 0.15

	var visible_top_y := maxf(_top_clip_y - 2.0, _ground_y - (top_v_row + 1.0) * floor_h)
	var shell_rect := Rect2(cur_x, visible_top_y, room_w, _ground_y - visible_top_y)

	draw_rect(Rect2(shell_rect.position.x + 10, shell_rect.position.y + 8, shell_rect.size.x, shell_rect.size.y), Color(0, 0, 0, 0.46))
	draw_rect(shell_rect, Color(0.16, 0.14, 0.20))

	for f_idx in range(tower.size()):
		var v_row := float(f_idx) - vis_col - _scroll_floors
		if v_row < -1.05:
			continue
		var coord := Vector2i(t_idx, f_idx)
		var rect: Rect2 = _room_rects[coord]
		if rect.position.y < _top_clip_y - 10.0:
			continue
		var room: Dictionary = tower[f_idx]
		_draw_room(coord, rect, room)

	draw_rect(shell_rect, Color(0.46, 0.40, 0.54), false, 3.0)

	if top_visible:
		var bat_tex := _get_tex("tower_top_battlement")
		if bat_tex != null:
			var bw := shell_rect.size.x + 24.0
			var bh := bw * (112.0 / 384.0)
			draw_texture_rect(bat_tex, Rect2(shell_rect.get_center().x - bw * 0.5, shell_rect.position.y - bh + 8.0, bw, bh), false)
		else:
			_draw_battlements(shell_rect, Color(0.25, 0.21, 0.28), Color(0.46, 0.38, 0.48))
	else:
		var hidden_above := maxi(1, int(ceil(top_v_row - float(MAX_VISIBLE_ROWS) + 1.0)))
		var cap_r := Rect2(cur_x - 2, visible_top_y - 14, room_w + 4, 24)
		draw_rect(cap_r, Color(0.14, 0.13, 0.22, 0.94))
		draw_rect(cap_r, Color(0.68, 0.60, 0.86, 0.85), false, 2.0)
		var cap_txt := I18n.tr_fmt("tower_above_fog", [hidden_above]) if fog_enabled else I18n.tr_fmt("tower_above_scroll", [hidden_above])
		_draw_centered_text(cap_r.get_center(), cap_txt, 11, Color(0.95, 0.88, 0.56))


func _draw_tower_labels() -> void:
	for t_idx in range(towers.size()):
		if t_idx >= _tower_x.size():
			continue
		var tower: Array = towers[t_idx]
		var col := tower_collapse[t_idx] if t_idx < tower_collapse.size() else 0
		var cleared_cnt := 0
		for r in tower:
			if bool(r.get("cleared", false)):
				cleared_cnt += 1
		var cx := _tower_x[t_idx] + _room_size.x * 0.5
		var base_name := I18n.tr_fmt("tower_n", [t_idx + 1]) if towers.size() > 1 else I18n.tr_key("tower_single")
		var status_txt := I18n.tr_fmt("tower_status_climbed" if col > 0 else "tower_status_base", [base_name, cleared_cnt, tower.size()])
		_draw_centered_text(Vector2(cx, _ground_y + 18), status_txt, 13, Color(0.92, 0.88, 0.98, 0.95))


func _draw_battlements(r: Rect2, fill_col: Color, border_col: Color) -> void:
	var merlon_w := 22.0
	var merlon_h := 13.0
	var count := int(r.size.x / 34.0)
	if count < 2:
		count = 2
	var step := (r.size.x - merlon_w) / float(count - 1)
	for i in range(count):
		var mr := Rect2(r.position.x + float(i) * step, r.position.y - merlon_h, merlon_w, merlon_h)
		draw_rect(mr, fill_col)
		draw_rect(mr, border_col, false, 2.0)


func _draw_room(coord: Vector2i, rect: Rect2, room: Dictionary) -> void:
	var cleared: bool = bool(room["cleared"])
	var visible := is_room_visible(coord.x, coord.y)
	var locked := is_room_locked(coord.x, coord.y)
	var armed := (touch_confirm and _armed_room == coord and not cleared and not is_ended)
	var hovered := ((_hovered_room == coord) or armed) and not cleared and not is_ended
	var inner := rect.grow_individual(-7, -5, -7, -4)

	if not visible:
		draw_rect(inner, Color(0.12, 0.10, 0.20, 0.98))
		var fog_tex := _get_tex("overlay_fog_room")
		var cx := inner.get_center().x
		var cy := inner.get_center().y
		if fog_tex != null:
			var pulse_a := 0.80 + 0.12 * sin(_time * 2.2 + float(coord.x * 5 + coord.y * 11))
			draw_texture_rect(fog_tex, inner, false, Color(0.76, 0.72, 0.94, pulse_a))
			draw_rect(inner, Color(0.05, 0.04, 0.12, 0.36))
		draw_rect(inner, Color(0.40, 0.38, 0.62, 0.72), false, 2.0)
		draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), Color(0.36, 0.31, 0.42), 4.0)
		_draw_centered_text(Vector2(cx, cy - 6), "?", int(round(28.0 * _unit_scale)), Color(0.92, 0.90, 1.0, 0.92))
		_draw_centered_text(Vector2(cx, cy + 18 * _unit_scale), I18n.tr_key("room_unknown"), 12, Color(0.82, 0.82, 0.96, 0.88))
		_draw_floor_badge(inner, coord.y + 1, Color(0.76, 0.78, 0.95, 0.8))
		if hovered:
			draw_rect(inner.grow(2.0), Color(0.68, 0.72, 1.0, 0.82), false, 2.5)
		return

	var rtype: String = room["type"]
	var val: int = int(room["cur_val"])

	var room_tex := _get_tex("tower_room_cleared") if cleared else _get_tex("tower_room_bg")
	if room_tex != null:
		var tint := Color(0.86, 0.86, 0.94, 1.0)
		if cleared:
			tint = Color(0.76, 0.84, 0.92, 0.95)
		elif rtype == "boss":
			tint = Color(1.0, 0.66, 0.70, 1.0)
		elif rtype == "buff_mul":
			tint = Color(1.0, 0.92, 0.68, 1.0)
		elif rtype == "buff_add":
			tint = Color(0.72, 0.98, 0.88, 1.0)
		elif rtype == "trap_sub" or rtype == "trap_div":
			tint = Color(0.84, 0.68, 1.0, 1.0)
		elif rtype == "grow_enemy":
			tint = Color(1.0, 0.76, 0.62, 1.0)
		draw_texture_rect(room_tex, inner, false, tint)
		draw_rect(inner, Color(0.05, 0.05, 0.10, 0.28 if not cleared else 0.32))
	else:
		draw_rect(inner, Color(0.14, 0.12, 0.18))

	draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), Color(0.36, 0.31, 0.42), 4.0)
	_draw_floor_badge(inner, coord.y + 1, Color(0.92, 0.90, 0.98, 0.72))

	var foot_pos := Vector2(rect.get_center().x, rect.end.y - 7.0 * _unit_scale)
	if cleared:
		if hero_room != coord:
			_draw_centered_text(rect.get_center(), I18n.tr_key("room_cleared"), 14, Color(0.62, 0.88, 0.78, 0.68))
	else:
		var pulse_s := 1.0 + float(room.get("pulse", 0.0)) * 0.18
		match rtype:
			"enemy":
				_draw_enemy_unit(foot_pos, val, false, 0, pulse_s)
			"grow_enemy":
				_draw_enemy_unit(foot_pos, val, true, int(room["grow"]), pulse_s)
			"boss":
				_draw_enemy_boss(foot_pos, val, false)
			"buff_add":
				_draw_buff_add(foot_pos, val)
			"buff_mul":
				_draw_buff_mul(foot_pos, val)
			"trap_sub":
				_draw_trap_sub(foot_pos, val)
			"trap_div":
				_draw_trap_div(foot_pos, val)

		# Optional intuitive Win / Lethal indicator badge for unlocked visible rooms
		if combat_hints and not locked and not is_ended:
			_draw_combat_hint_badge(inner, rtype, val)

	if locked and not cleared:
		draw_rect(inner, Color(0.04, 0.04, 0.08, 0.38))
		var chain_tex := _get_tex("overlay_sealed_chain")
		if chain_tex != null:
			draw_texture_rect(chain_tex, inner, false, Color(1.0, 1.0, 1.0, 0.76))
		_draw_room_value_pill_overlay(foot_pos, room)

	if hovered:
		var glow_col := Color(0.38, 1.0, 0.68, 0.98) if armed else (Color(1.0, 0.86, 0.30, 0.95) if not locked else Color(0.95, 0.35, 0.35, 0.85))
		draw_rect(inner, Color(glow_col.r, glow_col.g, glow_col.b, 0.16 if armed else 0.13))
		draw_rect(inner.grow(2.0), glow_col, false, 3.5 if armed else 3.0)


func _draw_combat_hint_badge(inner: Rect2, rtype: String, val: int) -> void:
	var badge_pos := Vector2(inner.position.x + 15.0, inner.position.y + 15.0)
	match rtype:
		"enemy", "grow_enemy", "boss":
			if hero_power > val:
				draw_circle(badge_pos, 9.0, Color(0.10, 0.62, 0.36, 0.92))
				draw_arc(badge_pos, 9.0, 0.0, TAU, 16, Color(0.55, 1.0, 0.76), 1.6)
				_draw_centered_text(badge_pos, "✓", 12, Color.WHITE)
			else:
				var pulse := 0.72 + 0.28 * sin(_time * 6.0)
				draw_circle(badge_pos, 9.0, Color(0.76, 0.12, 0.16, 0.92 * pulse))
				draw_arc(badge_pos, 9.0, 0.0, TAU, 16, Color(1.0, 0.56, 0.52), 1.6)
				_draw_centered_text(badge_pos, "!", 13, Color.WHITE)
		"trap_sub":
			if hero_power - val <= 0:
				draw_circle(badge_pos, 9.0, Color(0.76, 0.12, 0.16, 0.92))
				draw_arc(badge_pos, 9.0, 0.0, TAU, 16, Color(1.0, 0.56, 0.52), 1.6)
				_draw_centered_text(badge_pos, "!", 13, Color.WHITE)
		"trap_div":
			if int(hero_power / maxi(1, val)) <= 0:
				draw_circle(badge_pos, 9.0, Color(0.76, 0.12, 0.16, 0.92))
				draw_arc(badge_pos, 9.0, 0.0, TAU, 16, Color(1.0, 0.56, 0.52), 1.6)
				_draw_centered_text(badge_pos, "!", 13, Color.WHITE)


func _draw_room_value_pill_overlay(foot: Vector2, room: Dictionary) -> void:
	var s := _unit_scale
	var rtype: String = room["type"]
	var val: int = int(room["cur_val"])
	match rtype:
		"enemy":
			var bg := Color(0.72, 0.14, 0.18, 0.92) if val <= 80 else Color(0.60, 0.12, 0.28, 0.92)
			_draw_power_pill(foot + Vector2(0, -74 * s), str(val), bg, Color(1.0, 0.68, 0.68, 0.92), s * 0.94)
		"grow_enemy":
			_draw_power_pill(foot + Vector2(0, -74 * s), str(val), Color(0.76, 0.26, 0.06, 0.92), Color(1.0, 0.76, 0.26, 0.92), s * 0.94)
			_draw_small_tag(foot + Vector2(46 * s, -74 * s), "▲+%d" % int(room["grow"]), Color(0.92, 0.46, 0.10, 0.92))
		"boss":
			_draw_power_pill(foot + Vector2(0, -78 * s), "BOSS %d" % val, Color(0.62, 0.06, 0.12, 0.95), Color(1.0, 0.84, 0.24, 0.95), s * 0.98)
		"buff_add":
			_draw_power_pill(foot + Vector2(0, -70 * s), "+%d" % val, Color(0.06, 0.56, 0.40, 0.92), Color(0.55, 1.0, 0.82, 0.92), s * 0.94)
		"buff_mul":
			_draw_power_pill(foot + Vector2(0, -72 * s), "×%d" % val, Color(0.80, 0.50, 0.04, 0.92), Color(1.0, 0.94, 0.48, 0.92), s * 0.96)
		"trap_sub":
			_draw_power_pill(foot + Vector2(0, -70 * s), "-%d" % val, Color(0.42, 0.14, 0.64, 0.92), Color(0.86, 0.55, 1.0, 0.92), s * 0.94)
		"trap_div":
			_draw_power_pill(foot + Vector2(0, -70 * s), "÷%d" % val, Color(0.36, 0.10, 0.58, 0.92), Color(0.90, 0.60, 1.0, 0.92), s * 0.94)


func _draw_floor_badge(inner: Rect2, floor_num: int, col: Color) -> void:
	if ui_font == null:
		return
	var txt := "%dF" % floor_num
	var fs := 11
	var ts := ui_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(inner.end.x - ts.x - 6.0, inner.position.y + 14.0)
	draw_string(ui_font, pos + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
	draw_string(ui_font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_sprite_centered_foot(tex: Texture2D, foot: Vector2, draw_size: float, flip_x: bool = false, rot: float = 0.0, mod: Color = Color.WHITE) -> void:
	var center := Vector2(foot.x, foot.y - draw_size * 0.46)
	var sc := Vector2(-1.0 if flip_x else 1.0, 1.0)
	draw_set_transform(_shake_offset + center, rot, sc)
	draw_texture_rect(tex, Rect2(-draw_size * 0.5, -draw_size * 0.5, draw_size, draw_size), false, mod)
	draw_set_transform(_shake_offset, 0.0, Vector2.ONE)


func _draw_attack_arc(from_p: Vector2, to_p: Vector2) -> void:
	var segs := 14
	var mid := (from_p + to_p) * 0.5 + Vector2(0.0, -52.0)
	for i in range(segs):
		if i % 2 == 1:
			continue
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := from_p.lerp(mid, t0).lerp(mid.lerp(to_p, t0), t0)
		var p1 := from_p.lerp(mid, t1).lerp(mid.lerp(to_p, t1), t1)
		draw_line(p0, p1, Color(1.0, 0.9, 0.38, 0.85), 3.0)
	draw_circle(to_p, 6.0, Color(1.0, 0.9, 0.38, 0.9))


func _draw_hero_character(foot: Vector2, is_demo: bool = false, demo_val: int = 1) -> void:
	var s := 1.0 if is_demo else _unit_scale
	var bob := sin(_time * 4.2) * 2.2 * s if not _animating and not is_dead else 0.0
	var p := foot + Vector2(0, bob)

	_draw_oval(foot + Vector2(0, 1), 24.0 * s, 6.0 * s, Color(0, 0, 0, 0.48))

	var hero_tex := _get_tex("hero_idle")

	if is_dead:
		if hero_tex != null:
			var eased := 1.0 - pow(1.0 - _death_t, 3.0)
			var fall_dir := -1.0 if _hero_facing >= 0.0 else 1.0
			var rot := fall_dir * eased * (PI * 0.46)
			var draw_sz := 86.0 * s
			var drop_y := eased * 14.0 * s
			var tint := Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.52, 0.44, 0.48, 0.92), eased)
			_draw_sprite_centered_foot(hero_tex, p + Vector2(fall_dir * eased * 8.0 * s, 4 * s + drop_y), draw_sz, _hero_facing < 0.0, rot, tint)
			_draw_centered_text(p + Vector2(0, -40 * s), "×_×", int(round(18 * s)), Color(1.0, 0.38, 0.38, eased))
			_draw_power_pill(p + Vector2(0, -64 * s), str(hero_power), Color(0.55, 0.16, 0.18), Color(1.0, 0.5, 0.5), s)
			return
		draw_rect(Rect2(p.x - 20 * s, p.y - 13 * s, 40 * s, 13 * s), Color(0.32, 0.42, 0.58))
		_draw_centered_text(p + Vector2(0, -32 * s), "×_×", int(round(17 * s)), Color(1.0, 0.35, 0.35))
		_draw_power_pill(p + Vector2(0, -58 * s), str(hero_power), Color(0.55, 0.16, 0.18), Color(1.0, 0.5, 0.5), s)
		return

	var p_val := demo_val if is_demo else hero_power
	var pop_scale := s * (1.0 + _hero_pop * 0.28)
	if hero_tex != null:
		var draw_sz := (118.0 if is_demo else 88.0 * s) * (1.0 + _hero_pop * 0.10)
		_draw_sprite_centered_foot(hero_tex, p + Vector2(0, 4 * s), draw_sz, _hero_facing < 0.0)
		var pill_y := -116.0 if is_demo else -78.0 * s
		_draw_power_pill(p + Vector2(0, pill_y), str(p_val), Color(0.12, 0.44, 0.88), Color(1.0, 0.88, 0.38), pop_scale)
		return

	draw_rect(Rect2(p.x - 12 * s, p.y - 36 * s, 24 * s, 26 * s), Color(0.30, 0.54, 0.92))
	_draw_power_pill(p + Vector2(0, -72 * s), str(p_val), Color(0.12, 0.44, 0.88), Color(1.0, 0.88, 0.38), pop_scale)


func _draw_enemy_unit(foot: Vector2, val: int, is_grow: bool, grow_amt: int, pulse_s: float) -> void:
	var s := _unit_scale
	var bob := sin(_time * 3.6 + foot.x * 0.03 + foot.y * 0.02) * 2.2 * s
	var p := foot + Vector2(0, bob)
	_draw_oval(foot + Vector2(0, 1), 24.0 * s, 6.0 * s, Color(0, 0, 0, 0.45))

	if is_grow:
		var aura := (26.0 + sin(_time * 7.0) * 3.5) * s
		draw_circle(p + Vector2(0, -34 * s), aura, Color(1.0, 0.42, 0.10, 0.22))
		var g_tex := _get_tex("enemy_grow_beast")
		if g_tex != null:
			_draw_sprite_centered_foot(g_tex, p + Vector2(0, 4 * s), 88.0 * s * pulse_s, true)
		else:
			draw_circle(p + Vector2(0, -22 * s), 18.0 * s, Color(0.86, 0.30, 0.12))
		_draw_power_pill(p + Vector2(0, -74 * s), str(val), Color(0.78, 0.26, 0.06), Color(1.0, 0.76, 0.26), s * pulse_s)
		_draw_small_tag(p + Vector2(46 * s, -74 * s), "▲+%d" % grow_amt, Color(0.95, 0.48, 0.10))
	elif val <= 15:
		var imp_tex := _get_tex("enemy_imp")
		if imp_tex != null:
			_draw_sprite_centered_foot(imp_tex, p + Vector2(0, 4 * s), 78.0 * s * pulse_s, false)
		else:
			draw_circle(p + Vector2(0, -17 * s), 16.0 * s, Color(0.82, 0.22, 0.28))
		_draw_power_pill(p + Vector2(0, -74 * s), str(val), Color(0.72, 0.14, 0.18), Color(1.0, 0.65, 0.65), s * pulse_s)
	elif val <= 80:
		var orc_tex := _get_tex("enemy_orc")
		if orc_tex != null:
			_draw_sprite_centered_foot(orc_tex, p + Vector2(0, 4 * s), 88.0 * s * pulse_s, true)
		else:
			draw_rect(Rect2(p.x - 14 * s, p.y - 34 * s, 28 * s, 28 * s), Color(0.32, 0.52, 0.30))
		_draw_power_pill(p + Vector2(0, -74 * s), str(val), Color(0.74, 0.14, 0.18), Color(1.0, 0.68, 0.68), s * pulse_s)
	else:
		var kn_tex := _get_tex("enemy_abyss_knight")
		if kn_tex != null:
			_draw_sprite_centered_foot(kn_tex, p + Vector2(0, 4 * s), 88.0 * s * pulse_s, false)
		else:
			draw_rect(Rect2(p.x - 13 * s, p.y - 37 * s, 26 * s, 26 * s), Color(0.22, 0.18, 0.32))
		_draw_power_pill(p + Vector2(0, -74 * s), str(val), Color(0.66, 0.12, 0.26), Color(1.0, 0.58, 0.82), s * pulse_s)


func _draw_enemy_boss(foot: Vector2, val: int, is_demo: bool = false) -> void:
	var s := 1.0 if is_demo else _unit_scale
	var bob := sin(_time * 2.8) * 2.8 * s
	var p := foot + Vector2(0, bob)
	_draw_oval(foot + Vector2(0, 1), 30.0 * s, 7.5 * s, Color(0, 0, 0, 0.52))

	var aura := (36.0 + sin(_time * 4.5) * 4.0) * s
	draw_circle(p + Vector2(0, -40 * s), aura, Color(0.95, 0.14, 0.20, 0.22))

	var boss_tex := _get_tex("enemy_boss")
	var pill_txt := str(val) if is_demo else "BOSS %d" % val
	if boss_tex != null:
		var draw_sz := 144.0 if is_demo else 98.0 * s
		_draw_sprite_centered_foot(boss_tex, p + Vector2(0, 6 * s), draw_sz, false)
		var pill_y := -134.0 if is_demo else -78.0 * s
		_draw_power_pill(p + Vector2(0, pill_y), pill_txt, Color(0.62, 0.06, 0.12), Color(1.0, 0.84, 0.24), s * 1.02)
		return

	draw_rect(Rect2(p.x - 16 * s, p.y - 40 * s, 32 * s, 29 * s), Color(0.24, 0.10, 0.16))
	_draw_power_pill(p + Vector2(0, -78 * s), pill_txt, Color(0.62, 0.06, 0.12), Color(1.0, 0.84, 0.24), s * 1.04)


func _draw_buff_add(foot: Vector2, val: int) -> void:
	var s := _unit_scale
	var bob := sin(_time * 4.0 + foot.x) * 3.8 * s
	var p := foot + Vector2(0, bob)
	_draw_oval(foot + Vector2(0, 1), 18.0 * s, 5.0 * s, Color(0, 0, 0, 0.36))
	draw_circle(p + Vector2(0, -30 * s), 26.0 * s, Color(0.18, 0.95, 0.72, 0.20))

	var tex := _get_tex("item_potion_add")
	if tex != null:
		_draw_sprite_centered_foot(tex, p + Vector2(0, -2 * s), 68.0 * s, false)
	else:
		draw_circle(p + Vector2(0, -22 * s), 13.0 * s, Color(0.14, 0.82, 0.62))
	_draw_power_pill(p + Vector2(0, -70 * s), "+%d" % val, Color(0.06, 0.58, 0.42), Color(0.55, 1.0, 0.82), s)


func _draw_buff_mul(foot: Vector2, val: int) -> void:
	var s := _unit_scale
	var bob := sin(_time * 4.4 + foot.x) * 4.2 * s
	var p := foot + Vector2(0, bob)
	_draw_oval(foot + Vector2(0, 1), 19.0 * s, 5.0 * s, Color(0, 0, 0, 0.36))
	draw_circle(p + Vector2(0, -32 * s), 28.0 * s, Color(1.0, 0.84, 0.22, 0.22))

	var tex := _get_tex("item_sacred_sword")
	if tex != null:
		_draw_sprite_centered_foot(tex, p + Vector2(0, -2 * s), 76.0 * s, false)
	else:
		draw_circle(p + Vector2(0, -28 * s), 16.0 * s, Color(1.0, 0.85, 0.25))
	_draw_power_pill(p + Vector2(0, -72 * s), "×%d" % val, Color(0.82, 0.52, 0.04), Color(1.0, 0.94, 0.48), s * 1.04)


func _draw_trap_sub(foot: Vector2, val: int) -> void:
	var s := _unit_scale
	var pulse := sin(_time * 5.0) * 2.5 * s
	_draw_oval(foot + Vector2(0, 1), 22.0 * s, 5.5 * s, Color(0, 0, 0, 0.42))
	draw_circle(foot + Vector2(0, -30 * s), 26.0 * s + pulse, Color(0.65, 0.22, 0.95, 0.20))

	var tex := _get_tex("trap_curse_sub")
	if tex != null:
		_draw_sprite_centered_foot(tex, foot + Vector2(0, 4 * s), 72.0 * s, false)
	else:
		draw_circle(foot + Vector2(0, -26 * s), 14.0 * s, Color(0.42, 0.12, 0.62))
	_draw_power_pill(foot + Vector2(0, -70 * s), "-%d" % val, Color(0.42, 0.14, 0.64), Color(0.86, 0.55, 1.0), s)


func _draw_trap_div(foot: Vector2, val: int) -> void:
	var s := _unit_scale
	_draw_oval(foot + Vector2(0, 1), 22.0 * s, 5.5 * s, Color(0, 0, 0, 0.40))
	draw_circle(foot + Vector2(0, -32 * s), 28.0 * s, Color(0.55, 0.15, 0.88, 0.22))

	var tex := _get_tex("trap_void_div")
	if tex != null:
		var rot := sin(_time * 2.2) * 0.18
		_draw_sprite_centered_foot(tex, foot + Vector2(0, 2 * s), 74.0 * s, false, rot)
	else:
		draw_circle(foot + Vector2(0, -28 * s), 16.0 * s, Color(0.36, 0.10, 0.58))
	_draw_power_pill(foot + Vector2(0, -70 * s), "÷%d" % val, Color(0.36, 0.10, 0.58), Color(0.90, 0.60, 1.0), s * 1.02)


func _draw_power_pill(center: Vector2, text: String, bg: Color, border: Color, sc: float = 1.0) -> void:
	if ui_font == null:
		return
	var len_shrink := 1.0
	if text.length() >= 10:
		len_shrink = 0.74
	elif text.length() >= 7:
		len_shrink = 0.86
	var font_size := maxi(11, int(round(16.0 * sc * len_shrink)))
	var t_size := ui_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pw := maxf(44.0 * sc, t_size.x + 18.0 * sc)
	var ph := 23.0 * sc
	var rect := Rect2(center.x - pw * 0.5, center.y - ph * 0.5, pw, ph)
	draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size), Color(0, 0, 0, 0.55))
	draw_rect(rect, bg)
	draw_rect(rect, border, false, 2.0)
	var text_pos := Vector2(center.x - t_size.x * 0.5, center.y + t_size.y * 0.28)
	draw_string(ui_font, text_pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.78))
	draw_string(ui_font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func _draw_small_tag(center: Vector2, text: String, bg: Color) -> void:
	if ui_font == null:
		return
	var fs := maxi(10, int(round(12.0 * _unit_scale)))
	var ts := ui_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var rect := Rect2(center.x - ts.x * 0.5 - 4, center.y - 9, ts.x + 8, 18)
	draw_rect(rect, bg)
	draw_rect(rect, Color(1.0, 0.92, 0.65, 0.85), false, 1.4)
	draw_string(ui_font, Vector2(center.x - ts.x * 0.5, center.y + 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _draw_centered_text(center: Vector2, text: String, fs: int, col: Color) -> void:
	if ui_font == null:
		return
	var ts := ui_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(center.x - ts.x * 0.5, center.y + ts.y * 0.28)
	draw_string(ui_font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
	draw_string(ui_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_slashes() -> void:
	var slash_tex := _get_tex("vfx_sword_slash")
	for sl in _slashes:
		var t := clampf(float(sl["life"]) / float(sl["max_life"]), 0.0, 1.0)
		var pos: Vector2 = sl["pos"]
		var col: Color = sl["col"]
		col.a = t
		var ang: float = sl["ang"]
		if slash_tex != null:
			var sz := lerpf(132.0, 82.0, t)
			draw_set_transform(_shake_offset + pos, ang, Vector2.ONE)
			draw_texture_rect(slash_tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(1.0, 1.0, 1.0, t))
			draw_set_transform(_shake_offset, 0.0, Vector2.ONE)
		else:
			draw_arc(pos, 34.0 + (1.0 - t) * 18.0, ang - 1.2, ang + 1.2, 16, col, 6.0 * t)


func _draw_particles() -> void:
	for pt in _particles:
		var t := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var c: Color = pt["col"]
		c.a = t
		draw_circle(pt["pos"], float(pt["r"]) * t, c)


func _draw_floaters() -> void:
	if ui_font == null:
		return
	for fl in _floaters:
		var t := clampf(float(fl["life"]) / float(fl["max_life"]), 0.0, 1.0)
		var c: Color = fl["col"]
		c.a = t
		var fs := 21
		var text: String = fl["text"]
		var ts := ui_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := Vector2(fl["pos"]) + Vector2(-ts.x * 0.5, 0.0)
		draw_string(ui_font, pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.78 * t))
		draw_string(ui_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


func _draw_oval(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var segs := 18
	for i in range(segs):
		var a := float(i) * TAU / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
