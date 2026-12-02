extends Node

var _font: Font
var _sfx: SfxManager
var _arena: TowerArena
var _ui_layer: CanvasLayer
var _root_ui: Control

# Views
var _title_panel: Control
var _difficulty_panel: Control
var _history_panel: Control
var _settings_overlay: ColorRect
var _hud_panel: Control
var _modal_overlay: ColorRect

# Title screen widgets
var _continue_btn: Button
var _continue_info_label: Label
var _records_label: Label

# Difficulty & Seed selection widgets
var _seed_input: LineEdit
var _start_level_spin: SpinBox
var _start_level_hint: Label
var _launch_btn: Button
var _diff_buttons: Dictionary = {} # diff_key -> Button
var _diff_warning_label: Label
var _selected_diff: String = LevelData.DIFF_NORMAL

# History widgets
var _history_list_vbox: VBoxContainer
var _history_summary_label: Label

# Settings widgets
var _bgm_toggle_btn: Button
var _bgm_slider: HSlider
var _bgm_val_label: Label
var _sfx_toggle_btn: Button
var _sfx_slider: HSlider
var _sfx_val_label: Label
var _fullscreen_btn: Button
var _end_run_btn: Button
var _end_run_confirm_pending: bool = false
var _reset_data_btn: Button
var _reset_confirm_pending: bool = false
var _settings_state: Dictionary = {}

# HUD widgets
var _hud_level_label: Label
var _hud_subtitle_label: Label
var _hud_retry_box: PanelContainer
var _hud_retry_label: Label
var _hud_steps_label: Label
var _hud_undo_btn: Button
var _hud_retry_btn: Button
var _hud_hint_box: PanelContainer
var _hud_hint_label: Label
var _hud_tooltip_label: Label

# Modal widgets
var _modal_title: Label
var _modal_body: Label
var _modal_stats: Label
var _modal_unlock_banner: PanelContainer
var _modal_unlock_label: Label
var _modal_btn_box: HBoxContainer

# Active run state
var _in_game: bool = false
var _run_id: String = ""
var _current_diff: String = LevelData.DIFF_NORMAL
var _current_seed: int = 12345678
var _current_seed_text: String = "12345678"
var _start_level_num: int = 1
var _current_level_num: int = 1
var _cleared_in_run: int = 0
var _peak_power_in_run: int = 0
var _retries_left: int = 3 # -1 = unlimited
var _total_steps: int = 0
var _current_level_dict: Dictionary = {}


func _ready() -> void:
	_font = _create_cjk_font()
	_settings_state = LevelData.get_settings()

	_sfx = SfxManager.new()
	_sfx.name = "SfxManager"
	add_child(_sfx)
	_sfx.apply_settings(_settings_state)
	_apply_window_mode()

	_arena = TowerArena.new()
	_arena.name = "TowerArena"
	_arena.ui_font = _font
	_arena.sfx = _sfx
	add_child(_arena)

	_arena.state_changed.connect(_on_arena_state_changed)
	_arena.hover_changed.connect(_on_arena_hover_changed)
	_arena.victory_triggered.connect(_on_victory)
	_arena.defeat_triggered.connect(_on_defeat)
	_arena.board_updated.connect(_on_arena_board_updated)

	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	add_child(_ui_layer)

	_root_ui = Control.new()
	_root_ui.name = "RootUI"
	_root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ui.theme = _build_theme()
	_ui_layer.add_child(_root_ui)

	_build_title_screen()
	_build_difficulty_screen()
	_build_history_screen()
	_build_gameplay_hud()
	_build_modal_overlay()
	_build_settings_overlay()

	_show_title()


func _create_cjk_font() -> Font:
	var bundled_path := "res://assets/fonts/SourceHanSansCN-Regular.otf"
	if ResourceLoader.exists(bundled_path):
		var loaded := load(bundled_path)
		if loaded is Font:
			return loaded as Font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray([
		"Noto Sans CJK SC",
		"Source Han Sans CN",
		"Microsoft YaHei",
		"Droid Sans Fallback",
		"WenQuanYi Micro Hei",
		"Sans"
	])
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return sf


func _build_theme() -> Theme:
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 16

	var btn_normal := _make_box(Color(0.18, 0.21, 0.34, 0.96), Color(0.46, 0.56, 0.78, 0.9), 2, 8)
	var btn_hover := _make_box(Color(0.25, 0.31, 0.48, 0.98), Color(1.0, 0.84, 0.34, 0.95), 2, 8)
	var btn_pressed := _make_box(Color(0.13, 0.16, 0.26, 0.98), Color(0.95, 0.74, 0.22, 1.0), 2, 8)
	var btn_disabled := _make_box(Color(0.12, 0.13, 0.19, 0.65), Color(0.28, 0.30, 0.38, 0.5), 1, 8)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(0.95, 0.97, 1.0))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.78))
	th.set_color("font_disabled_color", "Button", Color(0.50, 0.54, 0.62))

	var le_normal := _make_box(Color(0.08, 0.10, 0.17, 0.98), Color(0.45, 0.55, 0.78, 0.9), 2, 8, 12, 8)
	var le_focus := _make_box(Color(0.10, 0.13, 0.22, 0.98), Color(1.0, 0.84, 0.34, 1.0), 2, 8, 12, 8)
	var le_readonly := _make_box(Color(0.07, 0.08, 0.13, 0.75), Color(0.28, 0.32, 0.42, 0.6), 1, 8, 12, 8)
	th.set_stylebox("normal", "LineEdit", le_normal)
	th.set_stylebox("focus", "LineEdit", le_focus)
	th.set_stylebox("read_only", "LineEdit", le_readonly)
	th.set_color("font_color", "LineEdit", Color(0.98, 0.96, 1.0))
	th.set_color("font_uneditable_color", "LineEdit", Color(0.52, 0.56, 0.66))
	return th


func _make_box(bg: Color, border: Color, border_w: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


# ==============================================================================
# 1. Title Screen (开始游戏 / 继续游戏 / 游玩历史 / 设置 / 退出游戏)
# ==============================================================================

func _build_title_screen() -> void:
	_title_panel = Control.new()
	_title_panel.name = "TitleScreen"
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ui.add_child(_title_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.18, 0.93), Color(0.88, 0.72, 0.30, 0.92), 3, 16, 36, 28))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "战 力 高 塔"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.98, 0.96, 1.0))
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	# Option 1: 开始游戏
	var start_btn := Button.new()
	start_btn.name = "StartGameBtn"
	start_btn.text = "开始游戏"
	start_btn.custom_minimum_size = Vector2(0, 48)
	start_btn.add_theme_font_size_override("font_size", 19)
	start_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.44, 0.82), Color(1.0, 0.86, 0.36), 2, 10))
	start_btn.add_theme_stylebox_override("hover", _make_box(Color(0.22, 0.54, 0.94), Color(1.0, 0.94, 0.55), 2, 10))
	start_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_difficulty_screen()
	)
	vbox.add_child(start_btn)

	# Option 2: 继续游戏 (auto-saved checkpoint)
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueGameBtn"
	_continue_btn.text = "继续游戏"
	_continue_btn.custom_minimum_size = Vector2(0, 46)
	_continue_btn.add_theme_font_size_override("font_size", 18)
	_continue_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.42, 0.34, 0.96), Color(0.45, 0.92, 0.68, 0.9), 2, 10))
	_continue_btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.54, 0.42, 0.98), Color(0.68, 1.0, 0.82, 1.0), 2, 10))
	_continue_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_resume_saved_run()
	)
	vbox.add_child(_continue_btn)

	_continue_info_label = Label.new()
	_continue_info_label.name = "ContinueInfoLabel"
	_continue_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_info_label.add_theme_font_size_override("font_size", 12)
	_continue_info_label.add_theme_color_override("font_color", Color(0.62, 0.86, 0.78))
	vbox.add_child(_continue_info_label)

	# Option 3: 游玩历史 (directly below 继续游戏)
	var history_btn := Button.new()
	history_btn.name = "HistoryBtn"
	history_btn.text = "游玩历史"
	history_btn.custom_minimum_size = Vector2(0, 44)
	history_btn.add_theme_font_size_override("font_size", 17)
	history_btn.add_theme_stylebox_override("normal", _make_box(Color(0.20, 0.22, 0.38, 0.96), Color(0.66, 0.62, 0.92, 0.88), 2, 10))
	history_btn.add_theme_stylebox_override("hover", _make_box(Color(0.27, 0.30, 0.50, 0.98), Color(0.88, 0.84, 1.0, 0.98), 2, 10))
	history_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_history_screen()
	)
	vbox.add_child(history_btn)

	# Option 4: 设置
	var settings_btn := Button.new()
	settings_btn.name = "SettingsBtn"
	settings_btn.text = "设置"
	settings_btn.custom_minimum_size = Vector2(0, 44)
	settings_btn.add_theme_font_size_override("font_size", 17)
	settings_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_open_settings()
	)
	vbox.add_child(settings_btn)

	# Option 5: 退出游戏
	var quit_btn := Button.new()
	quit_btn.name = "QuitGameBtn"
	quit_btn.text = "退出游戏"
	quit_btn.custom_minimum_size = Vector2(0, 44)
	quit_btn.add_theme_font_size_override("font_size", 17)
	quit_btn.add_theme_stylebox_override("normal", _make_box(Color(0.28, 0.14, 0.18, 0.95), Color(0.75, 0.36, 0.42, 0.85), 2, 10))
	quit_btn.add_theme_stylebox_override("hover", _make_box(Color(0.42, 0.18, 0.22, 0.98), Color(1.0, 0.52, 0.52, 0.95), 2, 10))
	quit_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		get_tree().quit()
	)
	vbox.add_child(quit_btn)

	_records_label = Label.new()
	_records_label.name = "RecordsLabel"
	_records_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_records_label.add_theme_font_size_override("font_size", 12)
	_records_label.add_theme_color_override("font_color", Color(0.76, 0.78, 0.88))
	vbox.add_child(_records_label)


func _refresh_title_screen() -> void:
	var save := LevelData.load_save()
	var has_run := LevelData.has_active_run()
	_continue_btn.disabled = not has_run
	if has_run:
		var run := LevelData.get_active_run()
		var cfg := LevelData.get_difficulty_config(String(run.get("difficulty", LevelData.DIFF_NORMAL)))
		var lvl_n := int(run.get("level_num", 1))
		var seed_t := String(run.get("seed_text", str(run.get("seed", ""))))
		var retries := int(run.get("retries_left", -1))
		var retry_txt := "无限重试" if retries < 0 else "剩 %d 次重试" % retries
		_continue_info_label.text = "自动断点存档：%s · 第 %d 关 · %s · 种子 %s" % [String(cfg["name"]), lvl_n, retry_txt, seed_t]
		_continue_info_label.add_theme_color_override("font_color", Color(0.56, 0.92, 0.76))
	else:
		_continue_info_label.text = "暂无断点存档，请点击「开始游戏」开启新冒险"
		_continue_info_label.add_theme_color_override("font_color", Color(0.55, 0.58, 0.68))

	var best: Dictionary = save.get("best_level", {})
	var hell_txt := "%d关" % int(best.get(LevelData.DIFF_HELL, 0)) if bool(save.get("hell_unlocked", false)) else "未解锁"
	_records_label.text = "最高通关纪录  |  简单:%d关  普通:%d关  困难:%d关  炼狱:%s" % [
		int(best.get(LevelData.DIFF_EASY, 0)),
		int(best.get(LevelData.DIFF_NORMAL, 0)),
		int(best.get(LevelData.DIFF_HARD, 0)),
		hell_txt,
	]


# ==============================================================================
# 2. Difficulty, Seed (Default 0 = Random) & Custom Start Level Screen
# ==============================================================================

func _build_difficulty_screen() -> void:
	_difficulty_panel = Control.new()
	_difficulty_panel.name = "DifficultyScreen"
	_difficulty_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_difficulty_panel.visible = false
	_root_ui.add_child(_difficulty_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_difficulty_panel.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(840, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.18, 0.95), Color(0.85, 0.72, 0.34, 0.9), 3, 16, 28, 22))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "选择难度与地图种子"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var back_btn := Button.new()
	back_btn.name = "DiffBackBtn"
	back_btn.text = "返回主菜单"
	back_btn.custom_minimum_size = Vector2(110, 38)
	back_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	header.add_child(back_btn)

	# Seed & Start Floor Box
	var seed_box := PanelContainer.new()
	seed_box.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.14, 0.24, 0.92), Color(0.38, 0.46, 0.68, 0.8), 2, 10, 14, 10))
	vbox.add_child(seed_box)

	var seed_vbox := VBoxContainer.new()
	seed_vbox.add_theme_constant_override("separation", 8)
	seed_box.add_child(seed_vbox)

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	seed_vbox.add_child(seed_row)

	var seed_lbl := Label.new()
	seed_lbl.text = "地图种子："
	seed_lbl.add_theme_font_size_override("font_size", 15)
	seed_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	seed_row.add_child(seed_lbl)

	_seed_input = LineEdit.new()
	_seed_input.name = "SeedInput"
	_seed_input.text = "0"
	_seed_input.placeholder_text = "0 = 随机种子；输入非 0 种子可指定起始关卡复盘"
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_input.custom_minimum_size = Vector2(0, 36)
	_seed_input.text_changed.connect(func(_new_t: String) -> void:
		_sync_seed_and_start_level_ui()
	)
	seed_row.add_child(_seed_input)

	var paste_btn := Button.new()
	paste_btn.name = "PasteSeedBtn"
	paste_btn.text = "粘贴种子"
	paste_btn.custom_minimum_size = Vector2(92, 36)
	paste_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		var clip := DisplayServer.clipboard_get().strip_edges()
		if not clip.is_empty():
			_seed_input.text = clip
			_sync_seed_and_start_level_ui()
	)
	seed_row.add_child(paste_btn)

	var zero_btn := Button.new()
	zero_btn.name = "ZeroSeedBtn"
	zero_btn.text = "设为随机(0)"
	zero_btn.custom_minimum_size = Vector2(106, 36)
	zero_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_seed_input.text = "0"
		_start_level_spin.value = 1
		_sync_seed_and_start_level_ui()
	)
	seed_row.add_child(zero_btn)

	# Start Level Row (enabled when custom non-0 seed is entered!)
	var start_lvl_row := HBoxContainer.new()
	start_lvl_row.add_theme_constant_override("separation", 10)
	seed_vbox.add_child(start_lvl_row)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "起始关卡："
	lvl_lbl.add_theme_font_size_override("font_size", 15)
	lvl_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	start_lvl_row.add_child(lvl_lbl)

	_start_level_spin = SpinBox.new()
	_start_level_spin.name = "StartLevelSpin"
	_start_level_spin.min_value = 1
	_start_level_spin.max_value = 999
	_start_level_spin.step = 1
	_start_level_spin.value = 1
	_start_level_spin.prefix = "第 "
	_start_level_spin.suffix = " 关"
	_start_level_spin.custom_minimum_size = Vector2(142, 34)
	_start_level_spin.value_changed.connect(func(_v: float) -> void:
		_update_launch_button_text()
	)
	start_lvl_row.add_child(_start_level_spin)

	_start_level_hint = Label.new()
	_start_level_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_level_hint.add_theme_font_size_override("font_size", 13)
	start_lvl_row.add_child(_start_level_hint)

	# 2x2 Difficulty Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	vbox.add_child(grid)

	_diff_buttons.clear()
	for dk_v in LevelData.DIFFICULTY_ORDER:
		var dk: String = str(dk_v)
		var btn := Button.new()
		btn.name = "DiffBtn_%s" % dk
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(370, 108)
		btn.add_theme_font_size_override("font_size", 14)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_selected_diff = dk
			_refresh_difficulty_cards()
		)
		grid.add_child(btn)
		_diff_buttons[dk] = btn

	_diff_warning_label = Label.new()
	_diff_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_warning_label.add_theme_font_size_override("font_size", 13)
	_diff_warning_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	vbox.add_child(_diff_warning_label)

	_launch_btn = Button.new()
	_launch_btn.name = "LaunchRunBtn"
	_launch_btn.text = "踏入无尽高塔（第 1 关）"
	_launch_btn.custom_minimum_size = Vector2(0, 48)
	_launch_btn.add_theme_font_size_override("font_size", 20)
	_launch_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.48, 0.84), Color(1.0, 0.86, 0.36), 2, 10))
	_launch_btn.add_theme_stylebox_override("hover", _make_box(Color(0.22, 0.58, 0.96), Color(1.0, 0.95, 0.58), 2, 10))
	_launch_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		var raw_seed := _seed_input.text.strip_edges()
		var start_lvl := 1
		var final_seed_txt := raw_seed
		if LevelData.is_random_seed_input(raw_seed):
			final_seed_txt = LevelData.make_random_seed_text()
			start_lvl = 1
		else:
			start_lvl = clampi(int(_start_level_spin.value), 1, 999)
		_start_new_run(_selected_diff, final_seed_txt, start_lvl)
	)
	vbox.add_child(_launch_btn)


func _sync_seed_and_start_level_ui() -> void:
	var is_rand := LevelData.is_random_seed_input(_seed_input.text)
	if is_rand:
		_start_level_spin.value = 1
		_start_level_spin.editable = false
		_start_level_hint.text = "种子为 0（随机）：开局将自动生成新种子并从第 1 关开始。"
		_start_level_hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.80))
	else:
		_start_level_spin.editable = true
		_start_level_hint.text = "已启用自定义种子复盘：可自由选择从第几关开始挑战！"
		_start_level_hint.add_theme_color_override("font_color", Color(0.48, 0.94, 0.72))
	_update_launch_button_text()


func _update_launch_button_text() -> void:
	if _launch_btn == null:
		return
	var lvl := 1 if LevelData.is_random_seed_input(_seed_input.text) else clampi(int(_start_level_spin.value), 1, 999)
	if LevelData.is_random_seed_input(_seed_input.text):
		_launch_btn.text = "踏入无尽高塔（随机种子 · 第 1 关）"
	else:
		_launch_btn.text = "踏入无尽高塔（种子 %s · 从第 %d 关开始）" % [_seed_input.text.strip_edges(), lvl]


func _refresh_difficulty_cards() -> void:
	var save := LevelData.load_save()
	var hell_unlocked := bool(save.get("hell_unlocked", false))
	var best: Dictionary = save.get("best_level", {})

	if _selected_diff == LevelData.DIFF_HELL and not hell_unlocked:
		_selected_diff = LevelData.DIFF_HARD

	for dk_v in LevelData.DIFFICULTY_ORDER:
		var diff_key: String = str(dk_v)
		var cfg := LevelData.get_difficulty_config(diff_key)
		var btn: Button = _diff_buttons[diff_key]
		var is_locked: bool = (diff_key == LevelData.DIFF_HELL and not hell_unlocked)
		var is_sel: bool = (_selected_diff == diff_key and not is_locked)
		var best_n: int = int(best.get(diff_key, 0))
		var col: Color = cfg["color"]

		btn.disabled = is_locked
		if is_locked:
			btn.text = "  🔒 %s（未解锁）\n  %s\n  %s" % [String(cfg["name"]), String(cfg["desc"]), String(cfg["unlock_req"])]
			btn.add_theme_stylebox_override("disabled", _make_box(Color(0.11, 0.11, 0.16, 0.82), Color(0.32, 0.30, 0.38, 0.65), 2, 12, 16, 10))
		else:
			var mark := "▶ " if is_sel else "   "
			var rec := "最高通关：第 %d 关" % best_n if best_n > 0 else "尚未通关"
			btn.text = "%s%s  [%s]\n   %s" % [mark, String(cfg["name"]), rec, String(cfg["desc"])]
			if is_sel:
				btn.add_theme_stylebox_override("normal", _make_box(Color(col.r * 0.28, col.g * 0.28, col.b * 0.28, 0.96), Color(1.0, 0.88, 0.38, 1.0), 3, 12, 16, 10))
				btn.add_theme_stylebox_override("hover", _make_box(Color(col.r * 0.34, col.g * 0.34, col.b * 0.34, 0.98), Color(1.0, 0.94, 0.56, 1.0), 3, 12, 16, 10))
			else:
				btn.add_theme_stylebox_override("normal", _make_box(Color(0.13, 0.15, 0.24, 0.92), Color(col.r, col.g, col.b, 0.65), 2, 12, 16, 10))
				btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.21, 0.34, 0.96), Color(col.r, col.g, col.b, 0.95), 2, 12, 16, 10))

	if LevelData.has_active_run():
		_diff_warning_label.text = "提示：开启新冒险将覆盖当前断点存档，但旧记录仍保留在「游玩历史」中。"
	else:
		_diff_warning_label.text = "不同难度拥有不同初始难度系数，爬塔时每上一层塔身将自动下降一层。"


# ==============================================================================
# 3. Play History Screen (游玩历史 + 复制种子 + 一键复盘)
# ==============================================================================

func _build_history_screen() -> void:
	_history_panel = Control.new()
	_history_panel.name = "HistoryScreen"
	_history_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_history_panel.visible = false
	_root_ui.add_child(_history_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_history_panel.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(920, 560)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.18, 0.96), Color(0.68, 0.64, 0.94, 0.92), 3, 16, 26, 22))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "游 玩 历 史"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_history_summary_label = Label.new()
	_history_summary_label.add_theme_font_size_override("font_size", 14)
	_history_summary_label.add_theme_color_override("font_color", Color(0.76, 0.80, 0.92))
	header.add_child(_history_summary_label)

	var back_btn := Button.new()
	back_btn.name = "HistoryBackBtn"
	back_btn.text = "返回主菜单"
	back_btn.custom_minimum_size = Vector2(110, 38)
	back_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	header.add_child(back_btn)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_history_list_vbox = VBoxContainer.new()
	_history_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_history_list_vbox)


func _refresh_history_screen() -> void:
	for c in _history_list_vbox.get_children():
		c.queue_free()

	var hist := LevelData.get_history()
	_history_summary_label.text = "共 %d 条游玩记录（最多保存 %d 条）" % [hist.size(), LevelData.MAX_HISTORY_ITEMS]

	if hist.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "\n\n暂无游玩历史记录，点击「开始游戏」完成你的第一次爬塔吧！"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 16)
		empty_lbl.add_theme_color_override("font_color", Color(0.58, 0.62, 0.72))
		_history_list_vbox.add_child(empty_lbl)
		return

	var hell_unlocked := LevelData.is_hell_unlocked()

	for item_v in hist:
		if typeof(item_v) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_v
		var diff_k := String(item.get("difficulty", LevelData.DIFF_NORMAL))
		var cfg := LevelData.get_difficulty_config(diff_k)
		var col: Color = cfg["color"]
		var seed_t := String(item.get("seed_text", str(item.get("seed", "0"))))
		var start_l := int(item.get("start_level", 1))
		var reached_l := int(item.get("reached_level", start_l))
		var cleared_c := int(item.get("cleared_count", 0))
		var max_p := int(item.get("max_power", 0))
		var ts := String(item.get("timestamp", ""))
		var res_str := String(item.get("result", "止步第 %d 关" % reached_l))
		var status := String(item.get("status", "ended"))

		var row_card := PanelContainer.new()
		var border_col := Color(0.45, 0.90, 0.68, 0.85) if status == "active" else Color(col.r, col.g, col.b, 0.55)
		row_card.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.14, 0.23, 0.94), border_col, 2, 10, 14, 10))
		_history_list_vbox.add_child(row_card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row_card.add_child(hbox)

		# Difficulty Pill
		var diff_badge := PanelContainer.new()
		diff_badge.custom_minimum_size = Vector2(72, 0)
		diff_badge.add_theme_stylebox_override("panel", _make_box(Color(col.r * 0.30, col.g * 0.30, col.b * 0.30, 0.95), col, 2, 8, 8, 4))
		hbox.add_child(diff_badge)

		var diff_lbl := Label.new()
		diff_lbl.text = String(cfg["short"])
		diff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diff_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		diff_lbl.add_theme_font_size_override("font_size", 15)
		diff_lbl.add_theme_color_override("font_color", col.lightened(0.35))
		diff_badge.add_child(diff_lbl)

		# Details VBox
		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 3)
		hbox.add_child(info_v)

		var start_tag := "  [复盘·自第%d关]" % start_l if start_l > 1 else ""
		var line1 := Label.new()
		line1.text = "种子：%s%s   |   %s" % [seed_t, start_tag, ts]
		line1.add_theme_font_size_override("font_size", 15)
		line1.add_theme_color_override("font_color", Color(0.96, 0.94, 0.80))
		info_v.add_child(line1)

		var power_part := "  ·  最高战力 %d" % max_p if max_p > 0 else ""
		var line2 := Label.new()
		line2.text = "%s%s（累计通过 %d 关）" % [res_str, power_part, cleared_c]
		line2.add_theme_font_size_override("font_size", 13)
		line2.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
		info_v.add_child(line2)

		# Copy Seed Button
		var copy_btn := Button.new()
		copy_btn.text = "复制种子"
		copy_btn.custom_minimum_size = Vector2(96, 38)
		copy_btn.add_theme_font_size_override("font_size", 14)
		var captured_seed := seed_t
		copy_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			DisplayServer.clipboard_set(captured_seed)
			copy_btn.text = "✓ 已复制"
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if is_instance_valid(copy_btn):
					copy_btn.text = "复制种子"
			)
		)
		hbox.add_child(copy_btn)

		# Quick Replay/Review Button
		var replay_btn := Button.new()
		replay_btn.text = "复盘第%d关" % reached_l
		replay_btn.custom_minimum_size = Vector2(106, 38)
		replay_btn.add_theme_font_size_override("font_size", 14)
		var can_replay := (diff_k != LevelData.DIFF_HELL) or hell_unlocked
		replay_btn.disabled = not can_replay
		replay_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.36, 0.62, 0.95), Color(0.55, 0.82, 1.0, 0.9), 2, 8))
		var cap_diff := diff_k
		var cap_lvl := reached_l
		replay_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_show_difficulty_screen(captured_seed, cap_lvl, cap_diff)
		)
		hbox.add_child(replay_btn)


# ==============================================================================
# 4. Settings Overlay
# ==============================================================================

func _build_settings_overlay() -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.03, 0.04, 0.08, 0.78)
	_settings_overlay.visible = false
	_root_ui.add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.18, 0.97), Color(0.74, 0.80, 0.96, 0.9), 3, 16, 30, 26))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "游 戏 设 置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	# BGM row
	var bgm_row := HBoxContainer.new()
	bgm_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bgm_row)

	var bgm_lbl := Label.new()
	bgm_lbl.text = "背景音乐"
	bgm_lbl.custom_minimum_size = Vector2(82, 0)
	bgm_row.add_child(bgm_lbl)

	_bgm_toggle_btn = Button.new()
	_bgm_toggle_btn.name = "BgmToggleBtn"
	_bgm_toggle_btn.custom_minimum_size = Vector2(68, 34)
	_bgm_toggle_btn.pressed.connect(func() -> void:
		_settings_state["bgm_enabled"] = not bool(_settings_state.get("bgm_enabled", true))
		_apply_and_save_settings()
		_sfx.play("click")
	)
	bgm_row.add_child(_bgm_toggle_btn)

	_bgm_slider = HSlider.new()
	_bgm_slider.name = "BgmSlider"
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	_bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_slider.value_changed.connect(func(v: float) -> void:
		_settings_state["bgm_volume"] = v
		_apply_and_save_settings()
	)
	bgm_row.add_child(_bgm_slider)

	_bgm_val_label = Label.new()
	_bgm_val_label.custom_minimum_size = Vector2(48, 0)
	_bgm_val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bgm_row.add_child(_bgm_val_label)

	# SFX row
	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 12)
	vbox.add_child(sfx_row)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "游戏音效"
	sfx_lbl.custom_minimum_size = Vector2(82, 0)
	sfx_row.add_child(sfx_lbl)

	_sfx_toggle_btn = Button.new()
	_sfx_toggle_btn.name = "SfxToggleBtn"
	_sfx_toggle_btn.custom_minimum_size = Vector2(68, 34)
	_sfx_toggle_btn.pressed.connect(func() -> void:
		_settings_state["sfx_enabled"] = not bool(_settings_state.get("sfx_enabled", true))
		_apply_and_save_settings()
		_sfx.play("click")
	)
	sfx_row.add_child(_sfx_toggle_btn)

	_sfx_slider = HSlider.new()
	_sfx_slider.name = "SfxSlider"
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		_settings_state["sfx_volume"] = v
		_apply_and_save_settings()
	)
	sfx_row.add_child(_sfx_slider)

	_sfx_val_label = Label.new()
	_sfx_val_label.custom_minimum_size = Vector2(48, 0)
	_sfx_val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sfx_row.add_child(_sfx_val_label)

	# Fullscreen row
	var disp_row := HBoxContainer.new()
	disp_row.add_theme_constant_override("separation", 12)
	vbox.add_child(disp_row)

	var disp_lbl := Label.new()
	disp_lbl.text = "显示模式"
	disp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disp_row.add_child(disp_lbl)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.name = "FullscreenBtn"
	_fullscreen_btn.custom_minimum_size = Vector2(140, 36)
	_fullscreen_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_state["fullscreen"] = not bool(_settings_state.get("fullscreen", false))
		_apply_and_save_settings()
		_apply_window_mode()
	)
	disp_row.add_child(_fullscreen_btn)

	vbox.add_child(HSeparator.new())

	_end_run_btn = Button.new()
	_end_run_btn.name = "EndRunBtn"
	_end_run_btn.text = "结束本局游戏"
	_end_run_btn.custom_minimum_size = Vector2(0, 42)
	_end_run_btn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.14, 0.16, 0.96), Color(0.95, 0.38, 0.40, 0.9), 2, 8))
	_end_run_btn.add_theme_stylebox_override("hover", _make_box(Color(0.48, 0.18, 0.20, 0.98), Color(1.0, 0.56, 0.54, 1.0), 2, 8))
	_end_run_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		if not _end_run_confirm_pending:
			_end_run_confirm_pending = true
			_end_run_btn.text = "再次点击确认结束本局并记录历史"
		else:
			_end_run_confirm_pending = false
			_end_current_run_manually()
	)
	vbox.add_child(_end_run_btn)

	_reset_data_btn = Button.new()
	_reset_data_btn.name = "ResetDataBtn"
	_reset_data_btn.text = "重置断点存档、历史记录与通关纪录"
	_reset_data_btn.custom_minimum_size = Vector2(0, 40)
	_reset_data_btn.add_theme_stylebox_override("normal", _make_box(Color(0.28, 0.13, 0.16, 0.95), Color(0.78, 0.34, 0.38, 0.85), 2, 8))
	_reset_data_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		if not _reset_confirm_pending:
			_reset_confirm_pending = true
			_reset_data_btn.text = "再次点击确认清空全部进度（含历史与炼狱解锁）"
		else:
			_reset_confirm_pending = false
			LevelData.reset_progress_keep_settings()
			_reset_data_btn.text = "已清空全部进度！"
			if not _in_game:
				_refresh_title_screen()
				_refresh_difficulty_cards()
				_refresh_history_screen()
	)
	vbox.add_child(_reset_data_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseSettingsBtn"
	close_btn.text = "完成并返回"
	close_btn.custom_minimum_size = Vector2(0, 46)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.44, 0.82), Color(0.72, 0.88, 1.0), 2, 10))
	close_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_overlay.visible = false
		_reset_confirm_pending = false
		_end_run_confirm_pending = false
	)
	vbox.add_child(close_btn)


func _open_settings() -> void:
	_settings_state = LevelData.get_settings()
	_reset_confirm_pending = false
	_end_run_confirm_pending = false
	_end_run_btn.text = "结束本局游戏"
	_end_run_btn.visible = _in_game
	_reset_data_btn.text = "重置断点存档、历史记录与通关纪录"
	_reset_data_btn.visible = not _in_game
	_sync_settings_ui()
	_settings_overlay.visible = true


func _end_current_run_manually() -> void:
	if not _in_game:
		_settings_overlay.visible = false
		return
	LevelData.clear_active_run()
	LevelData.update_history_entry(_run_id, {
		"status": "ended",
		"reached_level": _current_level_num,
		"cleared_count": _cleared_in_run,
		"max_power": _peak_power_in_run,
		"total_steps": _total_steps + _arena.steps,
		"result": "主动结束 · 止步第 %d 关（通过 %d 关）" % [_current_level_num, _cleared_in_run],
	})
	_settings_overlay.visible = false
	_show_title()


func _sync_settings_ui() -> void:
	var bgm_on := bool(_settings_state.get("bgm_enabled", true))
	var bgm_v := float(_settings_state.get("bgm_volume", 0.65))
	var sfx_on := bool(_settings_state.get("sfx_enabled", true))
	var sfx_v := float(_settings_state.get("sfx_volume", 0.85))
	var fs := bool(_settings_state.get("fullscreen", false))

	_bgm_toggle_btn.text = "开启" if bgm_on else "关闭"
	_bgm_slider.set_value_no_signal(bgm_v)
	_bgm_val_label.text = "%d%%" % int(round(bgm_v * 100.0))

	_sfx_toggle_btn.text = "开启" if sfx_on else "关闭"
	_sfx_slider.set_value_no_signal(sfx_v)
	_sfx_val_label.text = "%d%%" % int(round(sfx_v * 100.0))

	_fullscreen_btn.text = "全屏模式" if fs else "窗口模式"


func _apply_and_save_settings() -> void:
	_sfx.apply_settings(_settings_state)
	LevelData.save_settings(_settings_state)
	_sync_settings_ui()


func _apply_window_mode() -> void:
	var fs := bool(_settings_state.get("fullscreen", false))
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


# ==============================================================================
# 5. Gameplay HUD
# ==============================================================================

func _build_gameplay_hud() -> void:
	_hud_panel = Control.new()
	_hud_panel.name = "GameplayHUD"
	_hud_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ui.add_child(_hud_panel)

	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 12
	top_bar.offset_right = -12
	top_bar.offset_top = 10
	top_bar.offset_bottom = 78
	top_bar.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.16, 0.92), Color(0.38, 0.44, 0.62, 0.8), 2, 12, 14, 8))
	_hud_panel.add_child(top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_hbox)

	var menu_btn := Button.new()
	menu_btn.name = "MenuBtn"
	menu_btn.text = "主菜单"
	menu_btn.custom_minimum_size = Vector2(74, 38)
	menu_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_save_checkpoint_now(_arena.is_dead and _retries_left != 0, false)
		_show_title()
	)
	top_hbox.add_child(menu_btn)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hbox.add_child(title_vbox)

	_hud_level_label = Label.new()
	_hud_level_label.name = "HudLevelLabel"
	_hud_level_label.add_theme_font_size_override("font_size", 19)
	_hud_level_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
	title_vbox.add_child(_hud_level_label)

	_hud_subtitle_label = Label.new()
	_hud_subtitle_label.name = "HudSubtitleLabel"
	_hud_subtitle_label.add_theme_font_size_override("font_size", 12)
	_hud_subtitle_label.add_theme_color_override("font_color", Color(0.74, 0.78, 0.88))
	title_vbox.add_child(_hud_subtitle_label)

	_hud_retry_box = PanelContainer.new()
	_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.24, 0.22, 0.95), Color(0.45, 0.88, 0.68), 2, 8, 12, 4))
	top_hbox.add_child(_hud_retry_box)

	_hud_retry_label = Label.new()
	_hud_retry_label.name = "RetriesLabel"
	_hud_retry_label.add_theme_font_size_override("font_size", 15)
	_hud_retry_box.add_child(_hud_retry_label)

	_hud_steps_label = Label.new()
	_hud_steps_label.name = "StepsLabel"
	_hud_steps_label.add_theme_font_size_override("font_size", 14)
	_hud_steps_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.95))
	top_hbox.add_child(_hud_steps_label)

	_hud_undo_btn = Button.new()
	_hud_undo_btn.name = "UndoBtn"
	_hud_undo_btn.text = "回退一步(Z)"
	_hud_undo_btn.custom_minimum_size = Vector2(106, 38)
	_hud_undo_btn.pressed.connect(func() -> void:
		_attempt_undo()
	)
	top_hbox.add_child(_hud_undo_btn)

	_hud_retry_btn = Button.new()
	_hud_retry_btn.name = "RetryBtn"
	_hud_retry_btn.text = "重开(R)"
	_hud_retry_btn.custom_minimum_size = Vector2(88, 38)
	_hud_retry_btn.pressed.connect(func() -> void:
		_attempt_restart_level()
	)
	top_hbox.add_child(_hud_retry_btn)

	var hint_btn := Button.new()
	hint_btn.name = "HintBtn"
	hint_btn.text = "提示"
	hint_btn.custom_minimum_size = Vector2(60, 38)
	hint_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_hud_hint_label.text = _arena.get_dynamic_hint()
		_hud_hint_box.visible = not _hud_hint_box.visible
	)
	top_hbox.add_child(hint_btn)

	var hud_settings_btn := Button.new()
	hud_settings_btn.name = "HudSettingsBtn"
	hud_settings_btn.text = "设置"
	hud_settings_btn.custom_minimum_size = Vector2(60, 38)
	hud_settings_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_open_settings()
	)
	top_hbox.add_child(hud_settings_btn)

	_hud_hint_box = PanelContainer.new()
	_hud_hint_box.visible = false
	_hud_hint_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud_hint_box.offset_left = 140
	_hud_hint_box.offset_right = -140
	_hud_hint_box.offset_top = 84
	_hud_hint_box.offset_bottom = 122
	_hud_hint_box.add_theme_stylebox_override("panel", _make_box(Color(0.24, 0.19, 0.08, 0.94), Color(1.0, 0.82, 0.30), 2, 8, 16, 6))
	_hud_panel.add_child(_hud_hint_box)

	_hud_hint_label = Label.new()
	_hud_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_hint_label.add_theme_font_size_override("font_size", 15)
	_hud_hint_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_hud_hint_box.add_child(_hud_hint_label)

	var bot_bar := PanelContainer.new()
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_left = 14
	bot_bar.offset_right = -14
	bot_bar.offset_top = -52
	bot_bar.offset_bottom = -10
	bot_bar.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.16, 0.90), Color(0.36, 0.42, 0.60, 0.75), 2, 10, 16, 6))
	_hud_panel.add_child(bot_bar)

	_hud_tooltip_label = Label.new()
	_hud_tooltip_label.name = "TooltipLabel"
	_hud_tooltip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_tooltip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_tooltip_label.add_theme_font_size_override("font_size", 15)
	_hud_tooltip_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	bot_bar.add_child(_hud_tooltip_label)


# ==============================================================================
# 6. Modal Overlay (Victory / Defeat / Run Over)
# ==============================================================================

func _build_modal_overlay() -> void:
	_modal_overlay = ColorRect.new()
	_modal_overlay.name = "ModalOverlay"
	_modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.color = Color(0.03, 0.04, 0.08, 0.74)
	_modal_overlay.visible = false
	_root_ui.add_child(_modal_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.10, 0.11, 0.19, 0.97), Color(0.95, 0.78, 0.32), 3, 14, 30, 26))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_modal_title = Label.new()
	_modal_title.name = "ModalTitle"
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(_modal_title)

	_modal_body = Label.new()
	_modal_body.name = "ModalBody"
	_modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_theme_font_size_override("font_size", 16)
	_modal_body.add_theme_color_override("font_color", Color(0.86, 0.88, 0.96))
	vbox.add_child(_modal_body)

	_modal_unlock_banner = PanelContainer.new()
	_modal_unlock_banner.visible = false
	_modal_unlock_banner.add_theme_stylebox_override("panel", _make_box(Color(0.38, 0.10, 0.14, 0.96), Color(1.0, 0.74, 0.24, 1.0), 2, 10, 14, 10))
	vbox.add_child(_modal_unlock_banner)

	_modal_unlock_label = Label.new()
	_modal_unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_unlock_label.add_theme_font_size_override("font_size", 16)
	_modal_unlock_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_modal_unlock_banner.add_child(_modal_unlock_label)

	_modal_stats = Label.new()
	_modal_stats.name = "ModalStats"
	_modal_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_stats.add_theme_font_size_override("font_size", 15)
	_modal_stats.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(_modal_stats)

	_modal_btn_box = HBoxContainer.new()
	_modal_btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_modal_btn_box.add_theme_constant_override("separation", 12)
	vbox.add_child(_modal_btn_box)


# ==============================================================================
# Navigation & Run Lifecycle
# ==============================================================================

func _show_title() -> void:
	_in_game = false
	_refresh_title_screen()
	_title_panel.visible = true
	_difficulty_panel.visible = false
	_history_panel.visible = false
	_hud_panel.visible = false
	_modal_overlay.visible = false
	_settings_overlay.visible = false
	_arena.set_demo_mode(true)


func _show_difficulty_screen(prefill_seed: String = "0", prefill_level: int = 1, prefill_diff: String = "") -> void:
	_in_game = false
	if not prefill_diff.is_empty():
		_selected_diff = prefill_diff
	_seed_input.text = prefill_seed
	_start_level_spin.value = clampi(prefill_level, 1, 999)
	_refresh_difficulty_cards()
	_sync_seed_and_start_level_ui()

	_title_panel.visible = false
	_difficulty_panel.visible = true
	_history_panel.visible = false
	_hud_panel.visible = false
	_modal_overlay.visible = false
	_settings_overlay.visible = false
	_arena.set_demo_mode(true)


func _show_history_screen() -> void:
	_in_game = false
	_refresh_history_screen()
	_title_panel.visible = false
	_difficulty_panel.visible = false
	_history_panel.visible = true
	_hud_panel.visible = false
	_modal_overlay.visible = false
	_settings_overlay.visible = false
	_arena.set_demo_mode(true)


func _start_new_run(diff_key: String, seed_text: String, start_level: int = 1) -> void:
	if diff_key == LevelData.DIFF_HELL and not LevelData.is_hell_unlocked():
		diff_key = LevelData.DIFF_HARD
	_run_id = "%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000]
	_current_diff = diff_key
	_current_seed_text = seed_text
	_current_seed = LevelData.parse_seed(seed_text)
	_start_level_num = clampi(start_level, 1, 999)
	_current_level_num = _start_level_num
	_cleared_in_run = 0
	_peak_power_in_run = 0
	_total_steps = 0

	LevelData.create_history_entry(_run_id, _current_diff, _current_seed, _current_seed_text, _start_level_num)
	_start_level_fresh(_start_level_num)


func _start_level_fresh(level_num: int) -> void:
	_current_level_num = maxi(1, level_num)
	var cfg := LevelData.get_difficulty_config(_current_diff)
	_retries_left = int(cfg["max_retries"])
	_current_level_dict = LevelData.generate_level(_current_seed, _current_level_num, _current_diff)

	_in_game = true
	_title_panel.visible = false
	_difficulty_panel.visible = false
	_history_panel.visible = false
	_hud_panel.visible = true
	_modal_overlay.visible = false
	_settings_overlay.visible = false
	_hud_hint_box.visible = false

	_update_hud_headers()
	_arena.load_level(_current_level_dict, bool(cfg["fog"]), int(cfg["fog_visible_floors"]))
	_peak_power_in_run = maxi(_peak_power_in_run, _arena.hero_power)
	_refresh_retry_ui()
	_save_checkpoint_now(false, false)


func _resume_saved_run() -> void:
	if not LevelData.has_active_run():
		return
	var run := LevelData.get_active_run()
	_run_id = String(run.get("run_id", ""))
	_current_diff = String(run.get("difficulty", LevelData.DIFF_NORMAL))
	_current_seed = int(run.get("seed", 12345678))
	_current_seed_text = String(run.get("seed_text", str(_current_seed)))
	_start_level_num = maxi(1, int(run.get("start_level", 1)))
	_current_level_num = maxi(1, int(run.get("level_num", 1)))
	_cleared_in_run = int(run.get("cleared_in_run", maxi(0, _current_level_num - _start_level_num)))
	_peak_power_in_run = int(run.get("peak_power_in_run", 0))
	_retries_left = int(run.get("retries_left", -1))
	_total_steps = int(run.get("total_steps", 0))

	if _run_id.is_empty():
		_run_id = "%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000]
		LevelData.create_history_entry(_run_id, _current_diff, _current_seed, _current_seed_text, _start_level_num)
		LevelData.update_history_entry(_run_id, {
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps,
			"result": "进行中 · 当前第 %d 关" % _current_level_num,
		})

	var pending_next := bool(run.get("pending_next_level", false))
	if pending_next:
		_start_level_fresh(_current_level_num)
		return

	var lvl_dict: Variant = run.get("level_dict", null)
	if typeof(lvl_dict) != TYPE_DICTIONARY or (lvl_dict as Dictionary).is_empty():
		_start_level_fresh(_current_level_num)
		return

	_current_level_dict = (lvl_dict as Dictionary).duplicate(true)
	var cfg := LevelData.get_difficulty_config(_current_diff)

	_in_game = true
	_title_panel.visible = false
	_difficulty_panel.visible = false
	_history_panel.visible = false
	_hud_panel.visible = true
	_modal_overlay.visible = false
	_settings_overlay.visible = false
	_hud_hint_box.visible = false

	_update_hud_headers()
	_arena.load_from_checkpoint(_current_level_dict, run, bool(cfg["fog"]), int(cfg["fog_visible_floors"]))
	_refresh_retry_ui()

	if bool(run.get("pending_retry", false)) or _arena.is_dead:
		_show_defeat_or_gameover_modal(_arena.last_death_reason if not _arena.last_death_reason.is_empty() else "上次行动阵亡，请选择重开本关或回退一步。")


func _save_checkpoint_now(pending_retry: bool = false, pending_next_level: bool = false, override_level_num: int = -1) -> void:
	if not _in_game and not pending_next_level:
		return
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var board := _arena.export_board_state()
	var lvl_to_save := override_level_num if override_level_num > 0 else _current_level_num
	var retries_to_save := int(cfg["max_retries"]) if pending_next_level else _retries_left
	var run_data := {
		"run_id": _run_id,
		"difficulty": _current_diff,
		"seed": _current_seed,
		"seed_text": _current_seed_text,
		"start_level": _start_level_num,
		"level_num": lvl_to_save,
		"cleared_in_run": _cleared_in_run,
		"peak_power_in_run": _peak_power_in_run,
		"retries_left": retries_to_save,
		"total_steps": _total_steps,
		"level_dict": {} if pending_next_level else _current_level_dict,
		"towers": [] if pending_next_level else board["towers"],
		"tower_collapse": [] if pending_next_level else board["tower_collapse"],
		"hero_power": 0 if pending_next_level else board["hero_power"],
		"steps": 0 if pending_next_level else board["steps"],
		"hero_room": [-1, 0] if pending_next_level else board["hero_room"],
		"undo_stack": [] if pending_next_level else board["undo_stack"],
		"is_dead": false if pending_next_level else board["is_dead"],
		"is_ended": false if pending_next_level else board["is_ended"],
		"death_reason": "" if pending_next_level else board["death_reason"],
		"pending_retry": pending_retry,
		"pending_next_level": pending_next_level,
	}
	LevelData.save_active_run(run_data)


func _update_hud_headers() -> void:
	var cfg := LevelData.get_difficulty_config(_current_diff)
	_hud_level_label.text = "第 %d 关 [%s]" % [_current_level_num, String(cfg["short"])]
	var start_note := " · 自第%d关复盘" % _start_level_num if _start_level_num > 1 else ""
	_hud_subtitle_label.text = "种子：%s%s" % [_current_seed_text, start_note]


func _refresh_retry_ui() -> void:
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var max_r := int(cfg["max_retries"])

	if max_r < 0:
		_hud_retry_label.text = "重试: ∞"
		_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.10, 0.28, 0.24, 0.95), Color(0.42, 0.92, 0.72), 2, 8, 12, 4))
		_hud_undo_btn.text = "回退一步(Z)"
		_hud_retry_btn.text = "重开(R)"
		_hud_undo_btn.disabled = not _arena.can_undo()
		_hud_retry_btn.disabled = false
	else:
		_hud_retry_label.text = "重试: %d/%d" % [_retries_left, max_r]
		if _retries_left <= 0:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.36, 0.10, 0.12, 0.95), Color(1.0, 0.36, 0.36), 2, 8, 12, 4))
		elif _retries_left == 1:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.36, 0.22, 0.08, 0.95), Color(1.0, 0.68, 0.24), 2, 8, 12, 4))
		else:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.22, 0.36, 0.95), Color(0.55, 0.78, 1.0), 2, 8, 12, 4))
		_hud_undo_btn.text = "回退一步(-1)" if _arena.is_dead else "回退一步(Z)"
		_hud_retry_btn.text = "重开(-1)"
		_hud_undo_btn.disabled = (not _arena.can_undo()) or (_arena.is_dead and _retries_left <= 0)
		_hud_retry_btn.disabled = (_retries_left <= 0) or (_arena.steps == 0 and not _arena.is_dead)


func _attempt_undo() -> void:
	if not _arena.can_undo():
		return
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var max_r := int(cfg["max_retries"])
	# Alive undo is always free; undoing from death consumes 1 retry on limited-retry difficulties
	if _arena.is_dead and max_r >= 0:
		if _retries_left <= 0:
			_sfx.play("locked")
			return
		_retries_left -= 1
	_modal_overlay.visible = false
	_arena.undo_move()
	_refresh_retry_ui()
	_save_checkpoint_now(false, false)


func _attempt_restart_level() -> void:
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var max_r := int(cfg["max_retries"])
	if max_r >= 0:
		if _arena.steps == 0 and not _arena.is_dead:
			return
		if _retries_left <= 0:
			_sfx.play("locked")
			return
		_retries_left -= 1
	_sfx.play("click")
	_modal_overlay.visible = false
	_hud_hint_box.visible = false
	_arena.restart_level()
	_refresh_retry_ui()
	_save_checkpoint_now(false, false)


# ==============================================================================
# Arena Event Callbacks
# ==============================================================================

func _on_arena_state_changed(hero_power: int, steps: int, _can_undo: bool) -> void:
	_hud_steps_label.text = "步数 %d" % steps
	if hero_power > _peak_power_in_run:
		_peak_power_in_run = hero_power
	_refresh_retry_ui()
	if _hud_hint_box.visible:
		_hud_hint_label.text = _arena.get_dynamic_hint()


func _on_arena_hover_changed(tooltip_text: String) -> void:
	_hud_tooltip_label.text = tooltip_text


func _on_arena_board_updated() -> void:
	if not _in_game:
		return
	if _arena.is_dead:
		if _retries_left == 0:
			LevelData.clear_active_run()
			LevelData.update_history_entry(_run_id, {
				"status": "ended",
				"reached_level": _current_level_num,
				"cleared_count": _cleared_in_run,
				"max_power": _peak_power_in_run,
				"total_steps": _total_steps + _arena.steps,
				"result": "挑战终结 · 阵亡于第 %d 关" % _current_level_num,
			})
		else:
			_save_checkpoint_now(true, false)
	elif not _arena.is_ended:
		_save_checkpoint_now(false, false)
		LevelData.update_history_entry(_run_id, {
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps + _arena.steps,
		})


func _on_victory(final_power: int, steps: int) -> void:
	_total_steps += steps
	_cleared_in_run += 1
	_peak_power_in_run = maxi(_peak_power_in_run, final_power)

	var res := LevelData.record_level_clear(_current_diff, _current_level_num)
	var max_p: int = int(_current_level_dict.get("max_power", final_power))
	var cfg := LevelData.get_difficulty_config(_current_diff)

	# Update live Play History entry
	LevelData.update_history_entry(_run_id, {
		"status": "active",
		"reached_level": _current_level_num + 1,
		"cleared_count": _cleared_in_run,
		"max_power": _peak_power_in_run,
		"total_steps": _total_steps,
		"result": "进行中 · 已通过第 %d 关" % _current_level_num,
	})

	# Auto-save checkpoint ready for next level!
	_save_checkpoint_now(false, true, _current_level_num + 1)

	_modal_title.text = "第 %d 关 · 讨伐成功！" % _current_level_num
	_modal_title.add_theme_color_override("font_color", Color(0.42, 1.0, 0.62))
	_modal_body.text = "魔王灰飞烟灭！下一座更高、更险峻的魔塔正在前方等待。"

	if bool(res.get("just_unlocked_hell", false)):
		_modal_unlock_banner.visible = true
		_modal_unlock_label.text = "🔥 成就达成！困难模式首次突破第 5 关，已永久解锁【炼狱模式】！"
	else:
		_modal_unlock_banner.visible = false

	var record_tag := "  ★新纪录!" if bool(res.get("is_new_best", false)) else ""
	var perfect_tag := "  [超越/达到参考解!]" if final_power >= max_p else "  (参考路线 %d)" % max_p
	_modal_stats.text = "难度：%s%s  |  种子：%s\n最终战力：%d%s\n本关步数：%d 步  |  累计步数：%d 步" % [
		String(cfg["name"]), record_tag, _current_seed_text,
		final_power, perfect_tag, steps, _total_steps
	]

	_clear_modal_buttons()
	var next_btn := Button.new()
	next_btn.name = "NextLevelBtn"
	next_btn.text = "进入第 %d 关" % (_current_level_num + 1)
	next_btn.custom_minimum_size = Vector2(160, 44)
	next_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.52, 0.34), Color(0.55, 1.0, 0.72), 2, 8))
	next_btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.64, 0.42), Color(0.76, 1.0, 0.86), 2, 8))
	next_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_start_level_fresh(_current_level_num + 1)
	)
	_modal_btn_box.add_child(next_btn)

	var home_btn := Button.new()
	home_btn.name = "VictoryMenuBtn"
	home_btn.text = "保存并返回主菜单"
	home_btn.custom_minimum_size = Vector2(150, 44)
	home_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	_modal_btn_box.add_child(home_btn)

	_modal_overlay.visible = true


func _on_defeat(reason: String) -> void:
	_show_defeat_or_gameover_modal(reason)


func _show_defeat_or_gameover_modal(reason: String) -> void:
	_modal_unlock_banner.visible = false
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var max_r := int(cfg["max_retries"])

	# Out of retries -> Run Over!
	if max_r >= 0 and _retries_left <= 0:
		LevelData.clear_active_run()
		LevelData.update_history_entry(_run_id, {
			"status": "ended",
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps + _arena.steps,
			"result": "挑战终结 · 阵亡于第 %d 关" % _current_level_num,
		})

		_modal_title.text = "挑 战 终 结"
		_modal_title.add_theme_color_override("font_color", Color(1.0, 0.30, 0.32))
		_modal_body.text = reason + "\n本关重试次数已耗尽，本局种子与成绩已写入「游玩历史」。"
		var best_lvl := int(LevelData.load_save()["best_level"].get(_current_diff, 0))
		_modal_stats.text = "难度：%s  |  种子：%s\n本次通过关卡：%d 关（止步第 %d 关）  |  历史最高：%d 关" % [
			String(cfg["name"]), _current_seed_text, _cleared_in_run, _current_level_num, best_lvl
		]

		_clear_modal_buttons()
		var review_btn := Button.new()
		review_btn.name = "ReviewCurrentLevelBtn"
		review_btn.text = "复盘第 %d 关" % _current_level_num
		review_btn.custom_minimum_size = Vector2(132, 44)
		review_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.44, 0.82), Color(1.0, 0.86, 0.36), 2, 8))
		review_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_start_new_run(_current_diff, _current_seed_text, _current_level_num)
		)
		_modal_btn_box.add_child(review_btn)

		var copy_btn := Button.new()
		copy_btn.text = "复制种子"
		copy_btn.custom_minimum_size = Vector2(104, 44)
		var cap_seed := _current_seed_text
		copy_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			DisplayServer.clipboard_set(cap_seed)
			copy_btn.text = "✓ 已复制"
		)
		_modal_btn_box.add_child(copy_btn)

		var pick_btn := Button.new()
		pick_btn.name = "ChangeDiffBtn"
		pick_btn.text = "新游戏"
		pick_btn.custom_minimum_size = Vector2(92, 44)
		pick_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_show_difficulty_screen()
		)
		_modal_btn_box.add_child(pick_btn)

		var home_btn := Button.new()
		home_btn.text = "主菜单"
		home_btn.custom_minimum_size = Vector2(88, 44)
		home_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_show_title()
		)
		_modal_btn_box.add_child(home_btn)

		_modal_overlay.visible = true
		return

	# Retries available (or unlimited in Easy)
	_modal_title.text = "挑战失败"
	_modal_title.add_theme_color_override("font_color", Color(1.0, 0.40, 0.38))
	_modal_body.text = reason
	if max_r < 0:
		_modal_stats.text = "简单模式：无限次重试与回退，换个顺序再试一次！"
	else:
		_modal_stats.text = "%s · 本关剩余重试次数：%d / %d 次" % [String(cfg["name"]), _retries_left, max_r]

	_clear_modal_buttons()
	if _arena.can_undo():
		var undo_btn := Button.new()
		undo_btn.name = "ModalUndoBtn"
		undo_btn.text = "回退一步(Z)" if max_r < 0 else "回退一步 (-1重试)"
		undo_btn.custom_minimum_size = Vector2(148, 44)
		undo_btn.add_theme_stylebox_override("normal", _make_box(Color(0.18, 0.42, 0.76), Color(0.65, 0.85, 1.0), 2, 8))
		undo_btn.pressed.connect(func() -> void:
			_attempt_undo()
		)
		_modal_btn_box.add_child(undo_btn)

	var retry_btn := Button.new()
	retry_btn.name = "ModalRetryBtn"
	retry_btn.text = "重开本关(R)" if max_r < 0 else "重开本关 (-1重试)"
	retry_btn.custom_minimum_size = Vector2(148, 44)
	retry_btn.add_theme_stylebox_override("normal", _make_box(Color(0.52, 0.34, 0.12), Color(1.0, 0.82, 0.36), 2, 8))
	retry_btn.pressed.connect(func() -> void:
		_attempt_restart_level()
	)
	_modal_btn_box.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.text = "主菜单"
	menu_btn.custom_minimum_size = Vector2(90, 44)
	menu_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	_modal_btn_box.add_child(menu_btn)

	_modal_overlay.visible = true


func _clear_modal_buttons() -> void:
	for c in _modal_btn_box.get_children():
		c.queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _settings_overlay.visible:
			if event.keycode == KEY_ESCAPE:
				_sfx.play("click")
				_settings_overlay.visible = false
			return
		if not _in_game:
			if (_difficulty_panel.visible or _history_panel.visible) and event.keycode == KEY_ESCAPE:
				_sfx.play("click")
				_show_title()
			return
		if event.keycode == KEY_Z:
			if _arena.can_undo():
				_attempt_undo()
		elif event.keycode == KEY_R:
			_attempt_restart_level()
		elif event.keycode == KEY_ESCAPE:
			_sfx.play("click")
			_save_checkpoint_now(_arena.is_dead and _retries_left != 0, false)
			_show_title()
