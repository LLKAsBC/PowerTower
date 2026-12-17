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
var _rules_overlay: ColorRect
var _hud_panel: Control
var _modal_overlay: ColorRect

# Title screen widgets
var _title_heading: Label
var _title_subtitle: Label
var _title_lang_btn: Button
var _start_btn: Button
var _continue_btn: Button
var _continue_info_label: Label
var _history_btn: Button
var _title_settings_btn: Button
var _quit_btn: Button
var _records_label: Label
var _version_label: Label

# Difficulty & Seed selection widgets
var _diff_title_label: Label
var _diff_back_btn: Button
var _seed_lbl: Label
var _seed_input: LineEdit
var _paste_seed_btn: Button
var _zero_seed_btn: Button
var _start_lvl_lbl: Label
var _start_level_spin: SpinBox
var _start_level_hint: Label
var _launch_btn: Button
var _diff_buttons: Dictionary = {} # diff_key -> Button
var _diff_warning_label: Label
var _selected_diff: String = LevelData.DIFF_NORMAL

# History widgets
var _history_title_label: Label
var _history_back_btn: Button
var _history_list_vbox: VBoxContainer
var _history_summary_label: Label

# Settings widgets
var _settings_title_label: Label
var _lang_lbl: Label
var _lang_btn: Button
var _bgm_lbl: Label
var _bgm_toggle_btn: Button
var _bgm_slider: HSlider
var _bgm_val_label: Label
var _sfx_lbl: Label
var _sfx_toggle_btn: Button
var _sfx_slider: HSlider
var _sfx_val_label: Label
var _combat_hints_lbl: Label
var _combat_hints_btn: Button
var _touch_confirm_lbl: Label
var _touch_confirm_btn: Button
var _disp_row: HBoxContainer
var _disp_lbl: Label
var _fullscreen_btn: Button
var _end_run_btn: Button
var _end_run_confirm_pending: bool = false
var _reset_data_btn: Button
var _reset_confirm_pending: bool = false
var _close_settings_btn: Button
var _settings_version_label: Label
var _settings_state: Dictionary = {}

# Rules overlay widgets
var _rules_title_label: Label
var _rules_sec_titles: Array[Label] = []
var _rules_sec_bodies: Array[Label] = []
var _rules_got_it_btn: Button

# HUD widgets
var _hud_menu_btn: Button
var _hud_level_label: Label
var _hud_subtitle_label: Label
var _hud_retry_box: PanelContainer
var _hud_retry_label: Label
var _hud_steps_label: Label
var _hud_undo_btn: Button
var _hud_retry_btn: Button
var _hud_hint_btn: Button
var _hud_rules_btn: Button
var _hud_settings_btn: Button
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
var _rooms_cleared_prev: int = 0
var _peak_power_in_run: int = 0
var _retries_left: int = 3 # -1 = unlimited
var _total_steps: int = 0
var _current_level_dict: Dictionary = {}


func _ready() -> void:
	_font = _create_cjk_font()
	_settings_state = LevelData.get_settings()
	I18n.set_lang(String(_settings_state.get("language", I18n.detect_default_lang())))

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
	_arena.apply_gameplay_settings(_settings_state)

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
	_build_rules_overlay()
	_build_settings_overlay()

	_refresh_all_ui_text()
	_show_title()


func _input(event: InputEvent) -> void:
	# Unlock browser WebAudio autoplay on first user gesture
	if event is InputEventMouseButton and event.pressed:
		_sfx.ensure_bgm_playing()
	elif event is InputEventScreenTouch and event.pressed:
		_sfx.ensure_bgm_playing()
	elif event is InputEventKey and event.pressed:
		_sfx.ensure_bgm_playing()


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

	var btn_normal := _make_bevel_btn(Color(0.15, 0.18, 0.30, 0.94), Color(0.50, 0.60, 0.82, 0.88), 10, 14, 8, false)
	var btn_hover := _make_bevel_btn(Color(0.22, 0.27, 0.44, 0.98), Color(1.0, 0.85, 0.38, 0.96), 10, 14, 8, false)
	var btn_pressed := _make_bevel_btn(Color(0.10, 0.12, 0.21, 0.98), Color(0.95, 0.74, 0.24, 1.0), 10, 14, 8, true)
	var btn_disabled := _make_box(Color(0.10, 0.11, 0.17, 0.62), Color(0.28, 0.30, 0.38, 0.45), 1, 10, 14, 8)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(0.96, 0.97, 1.0))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.78))
	th.set_color("font_pressed_color", "Button", Color(1.0, 0.90, 0.62))
	th.set_color("font_disabled_color", "Button", Color(0.48, 0.52, 0.60))
	th.set_color("font_outline_color", "Button", Color(0.04, 0.05, 0.10, 0.72))
	th.set_constant("outline_size", "Button", 2)

	var le_normal := _make_box(Color(0.07, 0.09, 0.16, 0.96), Color(0.45, 0.55, 0.78, 0.88), 2, 8, 12, 8)
	var le_focus := _make_box(Color(0.09, 0.12, 0.21, 0.98), Color(1.0, 0.84, 0.34, 1.0), 2, 8, 12, 8)
	var le_readonly := _make_box(Color(0.07, 0.08, 0.13, 0.75), Color(0.28, 0.32, 0.42, 0.6), 1, 8, 12, 8)
	th.set_stylebox("normal", "LineEdit", le_normal)
	th.set_stylebox("focus", "LineEdit", le_focus)
	th.set_stylebox("read_only", "LineEdit", le_readonly)
	th.set_color("font_color", "LineEdit", Color(0.98, 0.96, 1.0))
	th.set_color("font_uneditable_color", "LineEdit", Color(0.52, 0.56, 0.66))
	return th


func _make_box(bg: Color, border: Color, border_w: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8, shadow_sz: int = 0, shadow_col: Color = Color(0.0, 0.0, 0.04, 0.52)) -> StyleBoxFlat:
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
	if shadow_sz > 0:
		sb.shadow_size = shadow_sz
		sb.shadow_color = shadow_col
		sb.shadow_offset = Vector2(0, 4)
	return sb


func _make_bevel_btn(bg: Color, border: Color, radius: int = 12, pad_x: int = 16, pad_y: int = 9, is_pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2 if is_pressed else 5
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y + (2 if is_pressed else 0)
	sb.content_margin_bottom = pad_y - (1 if is_pressed else 0)
	sb.shadow_size = 2 if is_pressed else 8
	sb.shadow_color = Color(0.0, 0.0, 0.05, 0.45)
	sb.shadow_offset = Vector2(0, 1 if is_pressed else 4)
	return sb


func _style_menu_button(btn: Button, bg: Color, border: Color, hover_bg: Color, hover_border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_bevel_btn(bg, border, 12, 18, 10, false))
	btn.add_theme_stylebox_override("hover", _make_bevel_btn(hover_bg, hover_border, 12, 18, 10, false))
	btn.add_theme_stylebox_override("pressed", _make_bevel_btn(bg.darkened(0.20), hover_border, 12, 18, 10, true))


func _make_gold_divider() -> ColorRect:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(0.92, 0.76, 0.36, 0.45)
	return line


func _get_run_rooms_cleared() -> int:
	return _rooms_cleared_prev + _arena.steps


# ==============================================================================
# 1. Title Screen
# ==============================================================================

func _build_title_screen() -> void:
	_title_panel = Control.new()
	_title_panel.name = "TitleScreen"
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ui.add_child(_title_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.add_child(center)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 18)
	outer_v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(outer_v)

	# Floating Emblem Title Crest above the translucent obsidian-gold card
	var crest_v := VBoxContainer.new()
	crest_v.add_theme_constant_override("separation", 4)
	outer_v.add_child(crest_v)

	_title_heading = Label.new()
	_title_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_heading.add_theme_font_size_override("font_size", 56)
	_title_heading.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	_title_heading.add_theme_color_override("font_outline_color", Color(0.18, 0.10, 0.04, 0.96))
	_title_heading.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.85))
	_title_heading.add_theme_constant_override("outline_size", 8)
	_title_heading.add_theme_constant_override("shadow_offset_x", 0)
	_title_heading.add_theme_constant_override("shadow_offset_y", 5)
	_title_heading.add_theme_constant_override("shadow_outline_size", 6)
	crest_v.add_child(_title_heading)

	_title_subtitle = Label.new()
	_title_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_subtitle.add_theme_font_size_override("font_size", 15)
	_title_subtitle.add_theme_color_override("font_color", Color(0.90, 0.84, 0.66, 0.95))
	_title_subtitle.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.92))
	_title_subtitle.add_theme_constant_override("outline_size", 4)
	crest_v.add_child(_title_subtitle)

	# Translucent Dark-Fantasy Obsidian & Antique-Gold Card
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.07, 0.14, 0.78), Color(0.92, 0.76, 0.34, 0.88), 2, 18, 32, 24, 24, Color(0.0, 0.0, 0.05, 0.68)))
	outer_v.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Option 1: Start Game (Royal Sapphire + Gold Trim)
	_start_btn = Button.new()
	_start_btn.name = "StartGameBtn"
	_start_btn.custom_minimum_size = Vector2(0, 52)
	_start_btn.add_theme_font_size_override("font_size", 20)
	_style_menu_button(
		_start_btn,
		Color(0.14, 0.38, 0.76, 0.96), Color(1.0, 0.84, 0.36, 0.96),
		Color(0.20, 0.49, 0.90, 0.98), Color(1.0, 0.94, 0.58, 1.0)
	)
	_start_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_difficulty_screen()
	)
	vbox.add_child(_start_btn)

	# Option 2: Continue (Emerald Jade + Mint Trim)
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueGameBtn"
	_continue_btn.custom_minimum_size = Vector2(0, 48)
	_continue_btn.add_theme_font_size_override("font_size", 18)
	_style_menu_button(
		_continue_btn,
		Color(0.11, 0.38, 0.30, 0.95), Color(0.44, 0.90, 0.68, 0.90),
		Color(0.16, 0.48, 0.38, 0.98), Color(0.68, 1.0, 0.84, 1.0)
	)
	_continue_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_resume_saved_run()
	)
	vbox.add_child(_continue_btn)

	_continue_info_label = Label.new()
	_continue_info_label.name = "ContinueInfoLabel"
	_continue_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_continue_info_label.add_theme_font_size_override("font_size", 12)
	_continue_info_label.add_theme_color_override("font_color", Color(0.62, 0.90, 0.78))
	vbox.add_child(_continue_info_label)

	vbox.add_child(_make_gold_divider())

	# Option 3: Play History (Amethyst + Lavender Trim)
	_history_btn = Button.new()
	_history_btn.name = "HistoryBtn"
	_history_btn.custom_minimum_size = Vector2(0, 44)
	_history_btn.add_theme_font_size_override("font_size", 17)
	_style_menu_button(
		_history_btn,
		Color(0.19, 0.19, 0.36, 0.94), Color(0.68, 0.62, 0.94, 0.85),
		Color(0.27, 0.27, 0.48, 0.98), Color(0.88, 0.84, 1.0, 0.98)
	)
	_history_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_history_screen()
	)
	vbox.add_child(_history_btn)

	# Option 4: Settings (Obsidian-Steel)
	_title_settings_btn = Button.new()
	_title_settings_btn.name = "SettingsBtn"
	_title_settings_btn.custom_minimum_size = Vector2(0, 44)
	_title_settings_btn.add_theme_font_size_override("font_size", 17)
	_title_settings_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_open_settings()
	)
	vbox.add_child(_title_settings_btn)

	# Option 5: Quit (Crimson Velvet, hidden on Web/HTML5)
	_quit_btn = Button.new()
	_quit_btn.name = "QuitGameBtn"
	_quit_btn.custom_minimum_size = Vector2(0, 44)
	_quit_btn.add_theme_font_size_override("font_size", 17)
	_style_menu_button(
		_quit_btn,
		Color(0.30, 0.12, 0.16, 0.94), Color(0.82, 0.38, 0.44, 0.86),
		Color(0.44, 0.16, 0.22, 0.98), Color(1.0, 0.56, 0.56, 0.98)
	)
	_quit_btn.visible = not OS.has_feature("web")
	_quit_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		get_tree().quit()
	)
	vbox.add_child(_quit_btn)

	# Framed Best-Stage Records Pill
	var rec_pill := PanelContainer.new()
	rec_pill.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.05, 0.10, 0.72), Color(0.82, 0.68, 0.34, 0.36), 1, 10, 12, 7))
	vbox.add_child(rec_pill)

	_records_label = Label.new()
	_records_label.name = "RecordsLabel"
	_records_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_records_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_records_label.add_theme_font_size_override("font_size", 12)
	_records_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.92))
	rec_pill.add_child(_records_label)

	# Top-right Quick Language Switcher Pill (1-click ZH / EN / JA)
	_title_lang_btn = Button.new()
	_title_lang_btn.name = "TitleLangBtn"
	_title_lang_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_title_lang_btn.offset_left = -152
	_title_lang_btn.offset_right = -18
	_title_lang_btn.offset_top = 16
	_title_lang_btn.offset_bottom = 52
	_title_lang_btn.add_theme_font_size_override("font_size", 14)
	_style_menu_button(
		_title_lang_btn,
		Color(0.09, 0.11, 0.22, 0.84), Color(0.88, 0.74, 0.36, 0.78),
		Color(0.16, 0.20, 0.36, 0.94), Color(1.0, 0.88, 0.48, 0.98)
	)
	_title_lang_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		var new_lang := I18n.cycle_lang()
		_settings_state["language"] = new_lang
		_apply_and_save_settings()
		_refresh_all_ui_text()
		_arena.refresh_locale_texts()
	)
	_title_panel.add_child(_title_lang_btn)

	# Subtle bottom-left version label (avoids itch.io bottom-right fullscreen button!)
	_version_label = Label.new()
	_version_label.name = "VersionLabel"
	_version_label.text = "PowerTower %s" % LevelData.APP_VERSION
	_version_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_version_label.offset_left = 18
	_version_label.offset_right = 240
	_version_label.offset_top = -34
	_version_label.offset_bottom = -10
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_version_label.add_theme_font_size_override("font_size", 13)
	_version_label.add_theme_color_override("font_color", Color(0.82, 0.84, 0.94, 0.82))
	_version_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.10, 0.85))
	_version_label.add_theme_constant_override("outline_size", 3)
	_title_panel.add_child(_version_label)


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
		var retry_txt := I18n.tr_key("retry_inf_short") if retries < 0 else I18n.tr_fmt("retry_left_short", [retries])
		_continue_info_label.text = I18n.tr_fmt("save_summary", [String(cfg["name"]), lvl_n, retry_txt, seed_t])
		_continue_info_label.add_theme_color_override("font_color", Color(0.56, 0.92, 0.76))
	else:
		_continue_info_label.text = I18n.tr_key("no_save_hint")
		_continue_info_label.add_theme_color_override("font_color", Color(0.55, 0.58, 0.68))

	var best: Dictionary = save.get("best_level", {})
	var hell_txt := I18n.tr_fmt("stage_num_short", [int(best.get(LevelData.DIFF_HELL, 0))]) if bool(save.get("hell_unlocked", false)) else I18n.tr_key("locked_short")
	_records_label.text = I18n.tr_fmt("records_summary", [
		int(best.get(LevelData.DIFF_EASY, 0)),
		int(best.get(LevelData.DIFF_NORMAL, 0)),
		int(best.get(LevelData.DIFF_HARD, 0)),
		hell_txt,
	])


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
	card.custom_minimum_size = Vector2(860, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.15, 0.90), Color(0.90, 0.75, 0.36, 0.90), 2, 18, 28, 22, 22, Color(0.0, 0.0, 0.05, 0.68)))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_diff_title_label = Label.new()
	_diff_title_label.add_theme_font_size_override("font_size", 26)
	_diff_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	_diff_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_diff_title_label)

	_diff_back_btn = Button.new()
	_diff_back_btn.name = "DiffBackBtn"
	_diff_back_btn.custom_minimum_size = Vector2(116, 38)
	_diff_back_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	header.add_child(_diff_back_btn)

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

	_seed_lbl = Label.new()
	_seed_lbl.add_theme_font_size_override("font_size", 15)
	_seed_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	seed_row.add_child(_seed_lbl)

	_seed_input = LineEdit.new()
	_seed_input.name = "SeedInput"
	_seed_input.text = "0"
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_input.custom_minimum_size = Vector2(0, 36)
	_seed_input.text_changed.connect(func(_new_t: String) -> void:
		_sync_seed_and_start_level_ui()
	)
	seed_row.add_child(_seed_input)

	_paste_seed_btn = Button.new()
	_paste_seed_btn.name = "PasteSeedBtn"
	_paste_seed_btn.custom_minimum_size = Vector2(96, 36)
	_paste_seed_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		var clip := DisplayServer.clipboard_get().strip_edges()
		if not clip.is_empty():
			_seed_input.text = clip
			_sync_seed_and_start_level_ui()
		elif OS.has_feature("web"):
			_start_level_hint.text = I18n.tr_key("paste_web_hint")
			_start_level_hint.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
			_seed_input.grab_focus()
	)
	seed_row.add_child(_paste_seed_btn)

	_zero_seed_btn = Button.new()
	_zero_seed_btn.name = "ZeroSeedBtn"
	_zero_seed_btn.custom_minimum_size = Vector2(114, 36)
	_zero_seed_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_seed_input.text = "0"
		_start_level_spin.value = 1
		_sync_seed_and_start_level_ui()
	)
	seed_row.add_child(_zero_seed_btn)

	# Start Level Row
	var start_lvl_row := HBoxContainer.new()
	start_lvl_row.add_theme_constant_override("separation", 10)
	seed_vbox.add_child(start_lvl_row)

	_start_lvl_lbl = Label.new()
	_start_lvl_lbl.add_theme_font_size_override("font_size", 15)
	_start_lvl_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	start_lvl_row.add_child(_start_lvl_lbl)

	_start_level_spin = SpinBox.new()
	_start_level_spin.name = "StartLevelSpin"
	_start_level_spin.min_value = 1
	_start_level_spin.max_value = 999
	_start_level_spin.step = 1
	_start_level_spin.value = 1
	_start_level_spin.custom_minimum_size = Vector2(142, 34)
	_start_level_spin.value_changed.connect(func(_v: float) -> void:
		_update_launch_button_text()
	)
	start_lvl_row.add_child(_start_level_spin)

	_start_level_hint = Label.new()
	_start_level_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_level_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		btn.custom_minimum_size = Vector2(385, 112)
		btn.add_theme_font_size_override("font_size", 14)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_selected_diff = dk
			_refresh_difficulty_cards()
		)
		grid.add_child(btn)
		_diff_buttons[dk] = btn

	_diff_warning_label = Label.new()
	_diff_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_warning_label.add_theme_font_size_override("font_size", 13)
	_diff_warning_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	vbox.add_child(_diff_warning_label)

	_launch_btn = Button.new()
	_launch_btn.name = "LaunchRunBtn"
	_launch_btn.custom_minimum_size = Vector2(0, 48)
	_launch_btn.add_theme_font_size_override("font_size", 19)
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
		_start_level_hint.text = I18n.tr_key("seed_random_hint")
		_start_level_hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.80))
	else:
		_start_level_spin.editable = true
		_start_level_hint.text = I18n.tr_key("seed_custom_hint")
		_start_level_hint.add_theme_color_override("font_color", Color(0.48, 0.94, 0.72))
	_update_launch_button_text()


func _update_launch_button_text() -> void:
	if _launch_btn == null:
		return
	var lvl := 1 if LevelData.is_random_seed_input(_seed_input.text) else clampi(int(_start_level_spin.value), 1, 999)
	if LevelData.is_random_seed_input(_seed_input.text):
		_launch_btn.text = I18n.tr_key("launch_random")
	else:
		_launch_btn.text = I18n.tr_fmt("launch_custom", [_seed_input.text.strip_edges(), lvl])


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
			btn.text = I18n.tr_fmt("diff_locked_card", [String(cfg["name"]), String(cfg["desc"]), String(cfg["unlock_req"])])
			btn.add_theme_stylebox_override("disabled", _make_box(Color(0.11, 0.11, 0.16, 0.82), Color(0.32, 0.30, 0.38, 0.65), 2, 12, 16, 10))
		else:
			var mark := "▶ " if is_sel else "   "
			var rec := I18n.tr_fmt("best_level_fmt", [best_n]) if best_n > 0 else I18n.tr_key("not_cleared_yet")
			btn.text = "%s%s  [%s]\n   %s" % [mark, String(cfg["name"]), rec, String(cfg["desc"])]
			if is_sel:
				btn.add_theme_stylebox_override("normal", _make_box(Color(col.r * 0.28, col.g * 0.28, col.b * 0.28, 0.96), Color(1.0, 0.88, 0.38, 1.0), 3, 12, 16, 10))
				btn.add_theme_stylebox_override("hover", _make_box(Color(col.r * 0.34, col.g * 0.34, col.b * 0.34, 0.98), Color(1.0, 0.94, 0.56, 1.0), 3, 12, 16, 10))
			else:
				btn.add_theme_stylebox_override("normal", _make_box(Color(0.13, 0.15, 0.24, 0.92), Color(col.r, col.g, col.b, 0.65), 2, 12, 16, 10))
				btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.21, 0.34, 0.96), Color(col.r, col.g, col.b, 0.95), 2, 12, 16, 10))

	if LevelData.has_active_run():
		_diff_warning_label.text = I18n.tr_key("diff_warning_has_save")
	else:
		_diff_warning_label.text = I18n.tr_key("diff_warning_no_save")


# ==============================================================================
# 3. Play History Screen (with ★BEST per difficulty & rooms cleared stats)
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
	card.custom_minimum_size = Vector2(940, 560)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.15, 0.92), Color(0.72, 0.66, 0.96, 0.90), 2, 18, 26, 22, 22, Color(0.0, 0.0, 0.05, 0.68)))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	_history_title_label = Label.new()
	_history_title_label.add_theme_font_size_override("font_size", 26)
	_history_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	_history_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_history_title_label)

	_history_summary_label = Label.new()
	_history_summary_label.add_theme_font_size_override("font_size", 14)
	_history_summary_label.add_theme_color_override("font_color", Color(0.76, 0.80, 0.92))
	header.add_child(_history_summary_label)

	_history_back_btn = Button.new()
	_history_back_btn.name = "HistoryBackBtn"
	_history_back_btn.custom_minimum_size = Vector2(116, 38)
	_history_back_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_show_title()
	)
	header.add_child(_history_back_btn)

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
	_history_summary_label.text = I18n.tr_fmt("history_summary", [hist.size(), LevelData.MAX_HISTORY_ITEMS])

	if hist.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = I18n.tr_key("history_empty")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 16)
		empty_lbl.add_theme_color_override("font_color", Color(0.58, 0.62, 0.72))
		_history_list_vbox.add_child(empty_lbl)
		return

	# Find the best run_id per difficulty (must have cleared at least 1 stage)
	var best_run_by_diff: Dictionary = {} # diff_key -> {"run_id": String, "score": int}
	for item_v in hist:
		if typeof(item_v) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_v
		var cleared_c := int(item.get("cleared_count", 0))
		if cleared_c <= 0:
			continue
		var dk := String(item.get("difficulty", LevelData.DIFF_NORMAL))
		var reached_l := int(item.get("reached_level", 1))
		var rooms_c := int(item.get("rooms_cleared", 0))
		var score: int = cleared_c * 1000000 + reached_l * 1000 + rooms_c
		if not best_run_by_diff.has(dk) or score > int(best_run_by_diff[dk]["score"]):
			best_run_by_diff[dk] = {"run_id": String(item.get("run_id", "")), "score": score}

	var hell_unlocked := LevelData.is_hell_unlocked()

	for item_v in hist:
		if typeof(item_v) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_v
		var rid := String(item.get("run_id", ""))
		var diff_k := String(item.get("difficulty", LevelData.DIFF_NORMAL))
		var cfg := LevelData.get_difficulty_config(diff_k)
		var col: Color = cfg["color"]
		var seed_t := String(item.get("seed_text", str(item.get("seed", "0"))))
		var start_l := int(item.get("start_level", 1))
		var reached_l := int(item.get("reached_level", start_l))
		var cleared_c := int(item.get("cleared_count", 0))
		var rooms_c := int(item.get("rooms_cleared", 0))
		var max_p := int(item.get("max_power", 0))
		var ts := String(item.get("timestamp", ""))
		var res_str := LevelData.format_history_result(item)
		var status := String(item.get("status", "ended"))
		var is_best: bool = best_run_by_diff.has(diff_k) and String(best_run_by_diff[diff_k]["run_id"]) == rid and not rid.is_empty()

		var row_card := PanelContainer.new()
		var border_col := Color(1.0, 0.84, 0.28, 0.96) if is_best else (Color(0.45, 0.90, 0.68, 0.85) if status == "active" else Color(col.r, col.g, col.b, 0.55))
		var bg_col := Color(0.16, 0.15, 0.22, 0.96) if is_best else Color(0.13, 0.14, 0.23, 0.94)
		row_card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 2, 10, 14, 10))
		_history_list_vbox.add_child(row_card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row_card.add_child(hbox)

		# Difficulty Pill
		var diff_badge := PanelContainer.new()
		diff_badge.custom_minimum_size = Vector2(78, 0)
		diff_badge.add_theme_stylebox_override("panel", _make_box(Color(col.r * 0.30, col.g * 0.30, col.b * 0.30, 0.95), col, 2, 8, 8, 4))
		hbox.add_child(diff_badge)

		var diff_lbl := Label.new()
		diff_lbl.text = String(cfg["short"])
		diff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diff_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		diff_lbl.add_theme_font_size_override("font_size", 14)
		diff_lbl.add_theme_color_override("font_color", col.lightened(0.35))
		diff_badge.add_child(diff_lbl)

		# Details VBox
		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 3)
		hbox.add_child(info_v)

		var start_tag := I18n.tr_fmt("replay_tag", [start_l]) if start_l > 1 else ""
		var best_tag := I18n.tr_key("best_badge") if is_best else ""
		var line1 := Label.new()
		line1.text = "%s%s%s   |   %s" % [I18n.tr_fmt("seed_prefix", [seed_t]), start_tag, best_tag, ts]
		line1.add_theme_font_size_override("font_size", 15)
		line1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if is_best else Color(0.96, 0.94, 0.80))
		info_v.add_child(line1)

		var power_part := I18n.tr_fmt("peak_power_fmt", [max_p]) if max_p > 0 else ""
		var rooms_part := I18n.tr_fmt("floors_climbed_fmt", [rooms_c]) if rooms_c > 0 else ""
		var cleared_part := I18n.tr_fmt("cleared_total_fmt", [cleared_c])
		var line2 := Label.new()
		line2.text = "%s%s%s%s" % [res_str, power_part, rooms_part, cleared_part]
		line2.add_theme_font_size_override("font_size", 13)
		line2.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
		info_v.add_child(line2)

		# Copy Seed Button
		var copy_btn := Button.new()
		copy_btn.text = I18n.tr_key("btn_copy_seed")
		copy_btn.custom_minimum_size = Vector2(104, 38)
		copy_btn.add_theme_font_size_override("font_size", 13)
		var captured_seed := seed_t
		copy_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			DisplayServer.clipboard_set(captured_seed)
			copy_btn.text = I18n.tr_key("btn_copied")
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if is_instance_valid(copy_btn):
					copy_btn.text = I18n.tr_key("btn_copy_seed")
			)
		)
		hbox.add_child(copy_btn)

		# Quick Replay/Review Button
		var replay_btn := Button.new()
		replay_btn.text = I18n.tr_fmt("btn_replay_level", [reached_l])
		replay_btn.custom_minimum_size = Vector2(114, 38)
		replay_btn.add_theme_font_size_override("font_size", 13)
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
# 4. Settings Overlay (Language / Audio / Combat Hints / Tap Confirm / Display)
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
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.15, 0.95), Color(0.78, 0.82, 0.98, 0.88), 2, 18, 30, 24, 24, Color(0.0, 0.0, 0.05, 0.72)))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	card.add_child(vbox)

	_settings_title_label = Label.new()
	_settings_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_title_label.add_theme_font_size_override("font_size", 26)
	_settings_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
	vbox.add_child(_settings_title_label)

	vbox.add_child(HSeparator.new())

	# Language row
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	vbox.add_child(lang_row)

	_lang_lbl = Label.new()
	_lang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_row.add_child(_lang_lbl)

	_lang_btn = Button.new()
	_lang_btn.name = "LangToggleBtn"
	_lang_btn.custom_minimum_size = Vector2(156, 36)
	_lang_btn.add_theme_stylebox_override("normal", _make_box(Color(0.18, 0.28, 0.48, 0.96), Color(0.66, 0.84, 1.0, 0.9), 2, 8))
	_lang_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		var new_lang := I18n.cycle_lang()
		_settings_state["language"] = new_lang
		_apply_and_save_settings()
		_refresh_all_ui_text()
		_arena.refresh_locale_texts()
	)
	lang_row.add_child(_lang_btn)

	# BGM row
	var bgm_row := HBoxContainer.new()
	bgm_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bgm_row)

	_bgm_lbl = Label.new()
	_bgm_lbl.custom_minimum_size = Vector2(108, 0)
	bgm_row.add_child(_bgm_lbl)

	_bgm_toggle_btn = Button.new()
	_bgm_toggle_btn.name = "BgmToggleBtn"
	_bgm_toggle_btn.custom_minimum_size = Vector2(72, 34)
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

	_sfx_lbl = Label.new()
	_sfx_lbl.custom_minimum_size = Vector2(108, 0)
	sfx_row.add_child(_sfx_lbl)

	_sfx_toggle_btn = Button.new()
	_sfx_toggle_btn.name = "SfxToggleBtn"
	_sfx_toggle_btn.custom_minimum_size = Vector2(72, 34)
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

	# Combat Hints row
	var hints_row := HBoxContainer.new()
	hints_row.add_theme_constant_override("separation", 12)
	vbox.add_child(hints_row)

	_combat_hints_lbl = Label.new()
	_combat_hints_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hints_row.add_child(_combat_hints_lbl)

	_combat_hints_btn = Button.new()
	_combat_hints_btn.name = "CombatHintsBtn"
	_combat_hints_btn.custom_minimum_size = Vector2(156, 36)
	_combat_hints_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_state["combat_hints"] = not bool(_settings_state.get("combat_hints", true))
		_apply_and_save_settings()
	)
	hints_row.add_child(_combat_hints_btn)

	# Tap-to-Preview / Double-Tap Confirm row
	var confirm_row := HBoxContainer.new()
	confirm_row.add_theme_constant_override("separation", 12)
	vbox.add_child(confirm_row)

	_touch_confirm_lbl = Label.new()
	_touch_confirm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_row.add_child(_touch_confirm_lbl)

	_touch_confirm_btn = Button.new()
	_touch_confirm_btn.name = "TouchConfirmBtn"
	_touch_confirm_btn.custom_minimum_size = Vector2(156, 36)
	_touch_confirm_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_state["touch_confirm"] = not bool(_settings_state.get("touch_confirm", OS.has_feature("mobile")))
		_apply_and_save_settings()
	)
	confirm_row.add_child(_touch_confirm_btn)

	# Fullscreen row (hidden on mobile where immersive mode is always used)
	_disp_row = HBoxContainer.new()
	_disp_row.add_theme_constant_override("separation", 12)
	_disp_row.visible = not OS.has_feature("mobile")
	vbox.add_child(_disp_row)

	_disp_lbl = Label.new()
	_disp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_disp_row.add_child(_disp_lbl)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.name = "FullscreenBtn"
	_fullscreen_btn.custom_minimum_size = Vector2(156, 36)
	_fullscreen_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_state["fullscreen"] = not bool(_settings_state.get("fullscreen", false))
		_apply_and_save_settings()
		_apply_window_mode()
	)
	_disp_row.add_child(_fullscreen_btn)

	vbox.add_child(HSeparator.new())

	_end_run_btn = Button.new()
	_end_run_btn.name = "EndRunBtn"
	_end_run_btn.custom_minimum_size = Vector2(0, 42)
	_end_run_btn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.14, 0.16, 0.96), Color(0.95, 0.38, 0.40, 0.9), 2, 8))
	_end_run_btn.add_theme_stylebox_override("hover", _make_box(Color(0.48, 0.18, 0.20, 0.98), Color(1.0, 0.56, 0.54, 1.0), 2, 8))
	_end_run_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		if not _end_run_confirm_pending:
			_end_run_confirm_pending = true
			_end_run_btn.text = I18n.tr_key("btn_end_run_confirm")
		else:
			_end_run_confirm_pending = false
			_end_current_run_manually()
	)
	vbox.add_child(_end_run_btn)

	_reset_data_btn = Button.new()
	_reset_data_btn.name = "ResetDataBtn"
	_reset_data_btn.custom_minimum_size = Vector2(0, 40)
	_reset_data_btn.add_theme_stylebox_override("normal", _make_box(Color(0.28, 0.13, 0.16, 0.95), Color(0.78, 0.34, 0.38, 0.85), 2, 8))
	_reset_data_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		if not _reset_confirm_pending:
			_reset_confirm_pending = true
			_reset_data_btn.text = I18n.tr_key("btn_reset_confirm")
		else:
			_reset_confirm_pending = false
			LevelData.reset_progress_keep_settings()
			_reset_data_btn.text = I18n.tr_key("btn_reset_done")
			if not _in_game:
				_refresh_title_screen()
				_refresh_difficulty_cards()
				_refresh_history_screen()
	)
	vbox.add_child(_reset_data_btn)

	_close_settings_btn = Button.new()
	_close_settings_btn.name = "CloseSettingsBtn"
	_close_settings_btn.custom_minimum_size = Vector2(0, 44)
	_close_settings_btn.add_theme_font_size_override("font_size", 18)
	_close_settings_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.44, 0.82), Color(0.72, 0.88, 1.0), 2, 10))
	_close_settings_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_settings_overlay.visible = false
		_reset_confirm_pending = false
		_end_run_confirm_pending = false
	)
	vbox.add_child(_close_settings_btn)

	_settings_version_label = Label.new()
	_settings_version_label.text = "PowerTower %s" % LevelData.APP_VERSION
	_settings_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_version_label.add_theme_font_size_override("font_size", 12)
	_settings_version_label.add_theme_color_override("font_color", Color(0.54, 0.58, 0.70))
	vbox.add_child(_settings_version_label)


func _open_settings() -> void:
	_settings_state = LevelData.get_settings()
	_reset_confirm_pending = false
	_end_run_confirm_pending = false
	_end_run_btn.text = I18n.tr_key("btn_end_run")
	_end_run_btn.visible = _in_game
	_reset_data_btn.text = I18n.tr_key("btn_reset_data")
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
		"rooms_cleared": _get_run_rooms_cleared(),
		"max_power": _peak_power_in_run,
		"total_steps": _total_steps + _arena.steps,
		"result_key": "hist_ended_manual",
		"result_stage": _current_level_num,
	})
	_settings_overlay.visible = false
	_show_title()


func _sync_settings_ui() -> void:
	var bgm_on := bool(_settings_state.get("bgm_enabled", true))
	var bgm_v := float(_settings_state.get("bgm_volume", 0.65))
	var sfx_on := bool(_settings_state.get("sfx_enabled", true))
	var sfx_v := float(_settings_state.get("sfx_volume", 0.85))
	var hints_on := bool(_settings_state.get("combat_hints", true))
	var confirm_on := bool(_settings_state.get("touch_confirm", OS.has_feature("mobile")))
	var fs := bool(_settings_state.get("fullscreen", false))

	_lang_btn.text = I18n.get_lang_label() + " ▶"
	_bgm_toggle_btn.text = I18n.tr_key("opt_on") if bgm_on else I18n.tr_key("opt_off")
	_bgm_slider.set_value_no_signal(bgm_v)
	_bgm_val_label.text = "%d%%" % int(round(bgm_v * 100.0))

	_sfx_toggle_btn.text = I18n.tr_key("opt_on") if sfx_on else I18n.tr_key("opt_off")
	_sfx_slider.set_value_no_signal(sfx_v)
	_sfx_val_label.text = "%d%%" % int(round(sfx_v * 100.0))

	_combat_hints_btn.text = I18n.tr_key("opt_on") if hints_on else I18n.tr_key("opt_off")
	_touch_confirm_btn.text = I18n.tr_key("opt_on") if confirm_on else I18n.tr_key("opt_off")
	_fullscreen_btn.text = I18n.tr_key("opt_fullscreen") if fs else I18n.tr_key("opt_windowed")


func _apply_and_save_settings() -> void:
	_sfx.apply_settings(_settings_state)
	_arena.apply_gameplay_settings(_settings_state)
	LevelData.save_settings(_settings_state)
	_sync_settings_ui()


func _apply_window_mode() -> void:
	if OS.has_feature("mobile"):
		return
	var fs := bool(_settings_state.get("fullscreen", false))
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


# ==============================================================================
# 4b. First-Time Quick-Start Rules Overlay
# ==============================================================================

func _build_rules_overlay() -> void:
	_rules_overlay = ColorRect.new()
	_rules_overlay.name = "RulesOverlay"
	_rules_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_overlay.color = Color(0.03, 0.04, 0.08, 0.80)
	_rules_overlay.visible = false
	_root_ui.add_child(_rules_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.09, 0.16, 0.96), Color(0.95, 0.78, 0.34, 0.95), 2, 18, 30, 24, 24, Color(0.0, 0.0, 0.05, 0.72)))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_rules_title_label = Label.new()
	_rules_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_title_label.add_theme_font_size_override("font_size", 28)
	_rules_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	vbox.add_child(_rules_title_label)

	vbox.add_child(HSeparator.new())

	_rules_sec_titles.clear()
	_rules_sec_bodies.clear()
	var accent_colors: Array[Color] = [
		Color(1.0, 0.60, 0.42),
		Color(0.54, 0.84, 1.0),
		Color(0.58, 0.95, 0.72),
	]
	for idx in range(3):
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.15, 0.24, 0.94), Color(accent_colors[idx].r, accent_colors[idx].g, accent_colors[idx].b, 0.55), 2, 10, 16, 10))
		vbox.add_child(box)

		var sec_v := VBoxContainer.new()
		sec_v.add_theme_constant_override("separation", 4)
		box.add_child(sec_v)

		var st := Label.new()
		st.add_theme_font_size_override("font_size", 17)
		st.add_theme_color_override("font_color", accent_colors[idx])
		sec_v.add_child(st)
		_rules_sec_titles.append(st)

		var sb := Label.new()
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sb.add_theme_font_size_override("font_size", 14)
		sb.add_theme_color_override("font_color", Color(0.88, 0.91, 0.98))
		sec_v.add_child(sb)
		_rules_sec_bodies.append(sb)

	_rules_got_it_btn = Button.new()
	_rules_got_it_btn.name = "RulesGotItBtn"
	_rules_got_it_btn.custom_minimum_size = Vector2(0, 46)
	_rules_got_it_btn.add_theme_font_size_override("font_size", 18)
	_rules_got_it_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.50, 0.36), Color(0.60, 1.0, 0.78), 2, 10))
	_rules_got_it_btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.62, 0.44), Color(0.80, 1.0, 0.90), 2, 10))
	_rules_got_it_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		LevelData.mark_tutorial_seen()
		_rules_overlay.visible = false
	)
	vbox.add_child(_rules_got_it_btn)


func _open_rules_overlay() -> void:
	_refresh_rules_text()
	_rules_overlay.visible = true


func _refresh_rules_text() -> void:
	_rules_title_label.text = I18n.tr_key("rules_title")
	for i in range(3):
		var num := i + 1
		_rules_sec_titles[i].text = I18n.tr_key("rules_%d_title" % num)
		_rules_sec_bodies[i].text = I18n.tr_key("rules_%d_body" % num)
	_rules_got_it_btn.text = I18n.tr_key("btn_got_it")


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
	top_hbox.add_theme_constant_override("separation", 8)
	top_bar.add_child(top_hbox)

	_hud_menu_btn = Button.new()
	_hud_menu_btn.name = "MenuBtn"
	_hud_menu_btn.custom_minimum_size = Vector2(76, 38)
	_hud_menu_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_save_checkpoint_now(_arena.is_dead and _retries_left != 0, false)
		_show_title()
	)
	top_hbox.add_child(_hud_menu_btn)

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
	_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.24, 0.22, 0.95), Color(0.45, 0.88, 0.68), 2, 8, 10, 4))
	top_hbox.add_child(_hud_retry_box)

	_hud_retry_label = Label.new()
	_hud_retry_label.name = "RetriesLabel"
	_hud_retry_label.add_theme_font_size_override("font_size", 14)
	_hud_retry_box.add_child(_hud_retry_label)

	_hud_steps_label = Label.new()
	_hud_steps_label.name = "StepsLabel"
	_hud_steps_label.add_theme_font_size_override("font_size", 14)
	_hud_steps_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.95))
	top_hbox.add_child(_hud_steps_label)

	_hud_undo_btn = Button.new()
	_hud_undo_btn.name = "UndoBtn"
	_hud_undo_btn.custom_minimum_size = Vector2(104, 38)
	_hud_undo_btn.pressed.connect(func() -> void:
		_attempt_undo()
	)
	top_hbox.add_child(_hud_undo_btn)

	_hud_retry_btn = Button.new()
	_hud_retry_btn.name = "RetryBtn"
	_hud_retry_btn.custom_minimum_size = Vector2(92, 38)
	_hud_retry_btn.pressed.connect(func() -> void:
		_attempt_restart_level()
	)
	top_hbox.add_child(_hud_retry_btn)

	_hud_hint_btn = Button.new()
	_hud_hint_btn.name = "HintBtn"
	_hud_hint_btn.custom_minimum_size = Vector2(60, 38)
	_hud_hint_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_hud_hint_label.text = _arena.get_dynamic_hint()
		_hud_hint_box.visible = not _hud_hint_box.visible
	)
	top_hbox.add_child(_hud_hint_btn)

	_hud_rules_btn = Button.new()
	_hud_rules_btn.name = "RulesBtn"
	_hud_rules_btn.custom_minimum_size = Vector2(54, 38)
	_hud_rules_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_open_rules_overlay()
	)
	top_hbox.add_child(_hud_rules_btn)

	_hud_settings_btn = Button.new()
	_hud_settings_btn.name = "HudSettingsBtn"
	_hud_settings_btn.custom_minimum_size = Vector2(68, 38)
	_hud_settings_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_open_settings()
	)
	top_hbox.add_child(_hud_settings_btn)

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
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.16, 0.96), Color(0.95, 0.78, 0.32), 2, 18, 30, 26, 24, Color(0.0, 0.0, 0.05, 0.72)))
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
# Live Multi-Language UI Refresh
# ==============================================================================

func _refresh_all_ui_text() -> void:
	# Title screen
	_title_heading.text = I18n.tr_key("game_title")
	_title_subtitle.text = I18n.tr_key("game_subtitle")
	_title_lang_btn.text = I18n.get_lang_label() + " ▶"
	_start_btn.text = I18n.tr_key("btn_start")
	_continue_btn.text = I18n.tr_key("btn_continue")
	_history_btn.text = I18n.tr_key("btn_history")
	_title_settings_btn.text = I18n.tr_key("btn_settings")
	_quit_btn.text = I18n.tr_key("btn_quit")
	_refresh_title_screen()

	# Difficulty & Seed screen
	_diff_title_label.text = I18n.tr_key("diff_screen_title")
	_diff_back_btn.text = I18n.tr_key("btn_back_menu")
	_seed_lbl.text = I18n.tr_key("seed_label")
	_seed_input.placeholder_text = I18n.tr_key("seed_placeholder")
	_paste_seed_btn.text = I18n.tr_key("btn_paste")
	_zero_seed_btn.text = I18n.tr_key("btn_random_zero")
	_start_lvl_lbl.text = I18n.tr_key("start_level_label")
	_start_level_spin.prefix = I18n.tr_key("start_level_prefix")
	_start_level_spin.suffix = I18n.tr_key("start_level_suffix")
	_refresh_difficulty_cards()
	_sync_seed_and_start_level_ui()

	# History screen
	_history_title_label.text = I18n.tr_key("history_title")
	_history_back_btn.text = I18n.tr_key("btn_back_menu")
	_refresh_history_screen()

	# Settings overlay
	_settings_title_label.text = I18n.tr_key("settings_title")
	_lang_lbl.text = I18n.tr_key("set_lang")
	_bgm_lbl.text = I18n.tr_key("set_bgm")
	_sfx_lbl.text = I18n.tr_key("set_sfx")
	_combat_hints_lbl.text = I18n.tr_key("set_combat_hints")
	_touch_confirm_lbl.text = I18n.tr_key("set_touch_confirm")
	_disp_lbl.text = I18n.tr_key("set_display")
	_end_run_btn.text = I18n.tr_key("btn_end_run_confirm") if _end_run_confirm_pending else I18n.tr_key("btn_end_run")
	_reset_data_btn.text = I18n.tr_key("btn_reset_confirm") if _reset_confirm_pending else I18n.tr_key("btn_reset_data")
	_close_settings_btn.text = I18n.tr_key("btn_close_settings")
	_sync_settings_ui()

	# Rules overlay
	_refresh_rules_text()

	# Gameplay HUD
	_hud_menu_btn.text = I18n.tr_key("hud_menu")
	_hud_hint_btn.text = I18n.tr_key("hud_hint")
	_hud_rules_btn.text = I18n.tr_key("hud_rules")
	_hud_settings_btn.text = I18n.tr_key("hud_settings")
	if _in_game:
		_update_hud_headers()
		_hud_steps_label.text = I18n.tr_fmt("hud_steps_fmt", [_arena.steps])
		_refresh_retry_ui()
		if _hud_hint_box.visible:
			_hud_hint_label.text = _arena.get_dynamic_hint()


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
	_rules_overlay.visible = false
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
	_rules_overlay.visible = false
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
	_rules_overlay.visible = false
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
	_rooms_cleared_prev = 0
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

	if not LevelData.is_tutorial_seen():
		_open_rules_overlay()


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
	_rooms_cleared_prev = int(run.get("rooms_cleared_prev", int(run.get("total_steps", 0))))
	_peak_power_in_run = int(run.get("peak_power_in_run", 0))
	_retries_left = int(run.get("retries_left", -1))
	_total_steps = int(run.get("total_steps", 0))

	if _run_id.is_empty():
		_run_id = "%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000]
		LevelData.create_history_entry(_run_id, _current_diff, _current_seed, _current_seed_text, _start_level_num)
		LevelData.update_history_entry(_run_id, {
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"rooms_cleared": _rooms_cleared_prev,
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps,
			"result_key": "hist_active_level",
			"result_stage": _current_level_num,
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
	_rules_overlay.visible = false
	_settings_overlay.visible = false
	_hud_hint_box.visible = false

	_update_hud_headers()
	_arena.load_from_checkpoint(_current_level_dict, run, bool(cfg["fog"]), int(cfg["fog_visible_floors"]))
	_refresh_retry_ui()

	if bool(run.get("pending_retry", false)) or _arena.is_dead:
		_show_defeat_or_gameover_modal(_arena.last_death_reason if not _arena.last_death_reason.is_empty() else I18n.tr_key("die_resume_fallback"))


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
		"rooms_cleared_prev": _rooms_cleared_prev,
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
	_hud_level_label.text = I18n.tr_fmt("hud_level_fmt", [_current_level_num, String(cfg["short"])])
	var start_note := I18n.tr_fmt("hud_replay_note", [_start_level_num]) if _start_level_num > 1 else ""
	_hud_subtitle_label.text = I18n.tr_fmt("hud_seed_fmt", [_current_seed_text, start_note])


func _refresh_retry_ui() -> void:
	var cfg := LevelData.get_difficulty_config(_current_diff)
	var max_r := int(cfg["max_retries"])

	if max_r < 0:
		_hud_retry_label.text = I18n.tr_key("hud_retry_inf")
		_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.10, 0.28, 0.24, 0.95), Color(0.42, 0.92, 0.72), 2, 8, 10, 4))
		_hud_undo_btn.text = I18n.tr_key("hud_undo")
		_hud_retry_btn.text = I18n.tr_key("hud_retry")
		_hud_undo_btn.disabled = not _arena.can_undo()
		_hud_retry_btn.disabled = false
	else:
		_hud_retry_label.text = I18n.tr_fmt("hud_retry_fmt", [_retries_left, max_r])
		if _retries_left <= 0:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.36, 0.10, 0.12, 0.95), Color(1.0, 0.36, 0.36), 2, 8, 10, 4))
		elif _retries_left == 1:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.36, 0.22, 0.08, 0.95), Color(1.0, 0.68, 0.24), 2, 8, 10, 4))
		else:
			_hud_retry_box.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.22, 0.36, 0.95), Color(0.55, 0.78, 1.0), 2, 8, 10, 4))
		_hud_undo_btn.text = I18n.tr_key("hud_undo_cost") if _arena.is_dead else I18n.tr_key("hud_undo")
		_hud_retry_btn.text = I18n.tr_key("hud_retry_cost")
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
	_hud_steps_label.text = I18n.tr_fmt("hud_steps_fmt", [steps])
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
				"rooms_cleared": _get_run_rooms_cleared(),
				"max_power": _peak_power_in_run,
				"total_steps": _total_steps + _arena.steps,
				"result_key": "hist_ended_dead",
				"result_stage": _current_level_num,
			})
		else:
			_save_checkpoint_now(true, false)
	elif not _arena.is_ended:
		_save_checkpoint_now(false, false)
		LevelData.update_history_entry(_run_id, {
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"rooms_cleared": _get_run_rooms_cleared(),
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps + _arena.steps,
		})


func _on_victory(final_power: int, steps: int) -> void:
	_total_steps += steps
	_rooms_cleared_prev += steps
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
		"rooms_cleared": _rooms_cleared_prev,
		"max_power": _peak_power_in_run,
		"total_steps": _total_steps,
		"result_key": "hist_active_cleared",
		"result_stage": _current_level_num,
	})

	# Auto-save checkpoint ready for next level!
	_save_checkpoint_now(false, true, _current_level_num + 1)

	_modal_title.text = I18n.tr_fmt("vic_title", [_current_level_num])
	_modal_title.add_theme_color_override("font_color", Color(0.42, 1.0, 0.62))
	_modal_body.text = I18n.tr_key("vic_body")

	if bool(res.get("just_unlocked_hell", false)):
		_modal_unlock_banner.visible = true
		_modal_unlock_label.text = I18n.tr_key("vic_unlock_hell")
	else:
		_modal_unlock_banner.visible = false

	var record_tag := I18n.tr_key("vic_new_best") if bool(res.get("is_new_best", false)) else ""
	var perfect_tag := I18n.tr_key("vic_perfect") if final_power >= max_p else I18n.tr_fmt("vic_ref_power", [max_p])
	_modal_stats.text = I18n.tr_fmt("vic_stats", [
		String(cfg["name"]), record_tag, _current_seed_text,
		final_power, perfect_tag, steps, _rooms_cleared_prev
	])

	_clear_modal_buttons()
	var next_btn := Button.new()
	next_btn.name = "NextLevelBtn"
	next_btn.text = I18n.tr_fmt("btn_next_level", [_current_level_num + 1])
	next_btn.custom_minimum_size = Vector2(168, 44)
	next_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.52, 0.34), Color(0.55, 1.0, 0.72), 2, 8))
	next_btn.add_theme_stylebox_override("hover", _make_box(Color(0.18, 0.64, 0.42), Color(0.76, 1.0, 0.86), 2, 8))
	next_btn.pressed.connect(func() -> void:
		_sfx.play("click")
		_start_level_fresh(_current_level_num + 1)
	)
	_modal_btn_box.add_child(next_btn)

	var home_btn := Button.new()
	home_btn.name = "VictoryMenuBtn"
	home_btn.text = I18n.tr_key("btn_save_menu")
	home_btn.custom_minimum_size = Vector2(156, 44)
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
		var total_rooms := _get_run_rooms_cleared()
		LevelData.clear_active_run()
		LevelData.update_history_entry(_run_id, {
			"status": "ended",
			"reached_level": _current_level_num,
			"cleared_count": _cleared_in_run,
			"rooms_cleared": total_rooms,
			"max_power": _peak_power_in_run,
			"total_steps": _total_steps + _arena.steps,
			"result_key": "hist_ended_dead",
			"result_stage": _current_level_num,
		})

		_modal_title.text = I18n.tr_key("over_title")
		_modal_title.add_theme_color_override("font_color", Color(1.0, 0.30, 0.32))
		_modal_body.text = reason + I18n.tr_key("over_body_suffix")
		var best_lvl := int(LevelData.load_save()["best_level"].get(_current_diff, 0))
		_modal_stats.text = I18n.tr_fmt("over_stats", [
			String(cfg["name"]), _current_seed_text, _cleared_in_run, _current_level_num, total_rooms, best_lvl
		])

		_clear_modal_buttons()
		var review_btn := Button.new()
		review_btn.name = "ReviewCurrentLevelBtn"
		review_btn.text = I18n.tr_fmt("btn_review_level", [_current_level_num])
		review_btn.custom_minimum_size = Vector2(138, 44)
		review_btn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.44, 0.82), Color(1.0, 0.86, 0.36), 2, 8))
		review_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_start_new_run(_current_diff, _current_seed_text, _current_level_num)
		)
		_modal_btn_box.add_child(review_btn)

		var copy_btn := Button.new()
		copy_btn.text = I18n.tr_key("btn_copy_seed")
		copy_btn.custom_minimum_size = Vector2(108, 44)
		var cap_seed := _current_seed_text
		copy_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			DisplayServer.clipboard_set(cap_seed)
			copy_btn.text = I18n.tr_key("btn_copied")
		)
		_modal_btn_box.add_child(copy_btn)

		var pick_btn := Button.new()
		pick_btn.name = "ChangeDiffBtn"
		pick_btn.text = I18n.tr_key("btn_new_game")
		pick_btn.custom_minimum_size = Vector2(96, 44)
		pick_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_show_difficulty_screen()
		)
		_modal_btn_box.add_child(pick_btn)

		var home_btn := Button.new()
		home_btn.text = I18n.tr_key("btn_main_menu")
		home_btn.custom_minimum_size = Vector2(88, 44)
		home_btn.pressed.connect(func() -> void:
			_sfx.play("click")
			_show_title()
		)
		_modal_btn_box.add_child(home_btn)

		_modal_overlay.visible = true
		return

	# Retries available (or unlimited in Easy)
	_modal_title.text = I18n.tr_key("def_title")
	_modal_title.add_theme_color_override("font_color", Color(1.0, 0.40, 0.38))
	_modal_body.text = reason
	if max_r < 0:
		_modal_stats.text = I18n.tr_key("def_easy_stats")
	else:
		_modal_stats.text = I18n.tr_fmt("def_limited_stats", [String(cfg["name"]), _retries_left, max_r])

	_clear_modal_buttons()
	if _arena.can_undo():
		var undo_btn := Button.new()
		undo_btn.name = "ModalUndoBtn"
		undo_btn.text = I18n.tr_key("btn_modal_undo") if max_r < 0 else I18n.tr_key("btn_modal_undo_cost")
		undo_btn.custom_minimum_size = Vector2(154, 44)
		undo_btn.add_theme_stylebox_override("normal", _make_box(Color(0.18, 0.42, 0.76), Color(0.65, 0.85, 1.0), 2, 8))
		undo_btn.pressed.connect(func() -> void:
			_attempt_undo()
		)
		_modal_btn_box.add_child(undo_btn)

	var retry_btn := Button.new()
	retry_btn.name = "ModalRetryBtn"
	retry_btn.text = I18n.tr_key("btn_modal_retry") if max_r < 0 else I18n.tr_key("btn_modal_retry_cost")
	retry_btn.custom_minimum_size = Vector2(154, 44)
	retry_btn.add_theme_stylebox_override("normal", _make_box(Color(0.52, 0.34, 0.12), Color(1.0, 0.82, 0.36), 2, 8))
	retry_btn.pressed.connect(func() -> void:
		_attempt_restart_level()
	)
	_modal_btn_box.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.text = I18n.tr_key("btn_main_menu")
	menu_btn.custom_minimum_size = Vector2(92, 44)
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
		if _rules_overlay.visible:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				_sfx.play("click")
				LevelData.mark_tutorial_seen()
				_rules_overlay.visible = false
			return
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
