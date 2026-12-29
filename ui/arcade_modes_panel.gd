class_name ArcadeModesPanel
extends VBoxContainer
## Instant Arcade Modes Screen (Phase 7.5):
## Direct 1-tap launch into Sanctuary Campaign OR any of 4 immediately unlocked Arcade Modes:
##   1) Endless Zenith    2) Gale Trial (Wind Gusts)    3) Obelisk Precision (1.85m, 2x)    4) Solar Blitz (60s)

signal campaign_selected()
signal mode_selected(mode_id: StringName)
signal back_requested()
signal settings_requested()

const ICON_BACK: Texture2D = preload("res://assets/icons/icon_back.svg")
const ICON_CROWN: Texture2D = preload("res://assets/icons/icon_crown.svg")
const ICON_WIND: Texture2D = preload("res://assets/icons/icon_wind.svg")
const ICON_STAR: Texture2D = preload("res://assets/icons/icon_star.svg")
const ICON_BOLT: Texture2D = preload("res://assets/icons/icon_bolt.svg")
const ICON_SHARD: Texture2D = preload("res://assets/icons/icon_shard.svg")
const ICON_GEAR: Texture2D = preload("res://assets/icons/icon_gear.svg")

var _back_btn: Button
var _settings_btn: Button
var _shards_label: Label
var _campaign_btn: Button
var _campaign_stars_lbl: Label
var _mode_buttons: Dictionary[StringName, Button] = {}
var _mode_best_labels: Dictionary[StringName, Label] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 16)
	_build_layout()
	refresh_scores()


func get_interactive_buttons() -> Array[Button]:
	var list: Array[Button] = []
	if _back_btn != null:
		list.append(_back_btn)
	if _settings_btn != null:
		list.append(_settings_btn)
	if _campaign_btn != null:
		list.append(_campaign_btn)
	for k: StringName in _mode_buttons.keys():
		var b: Button = _mode_buttons[k]
		if is_instance_valid(b):
			list.append(b)
	return list


func get_mode_cards() -> Array[Button]:
	var list: Array[Button] = []
	for k: StringName in _mode_buttons.keys():
		var b: Button = _mode_buttons[k]
		if is_instance_valid(b):
			list.append(b)
	return list


func update_shards_display(total_shards: int) -> void:
	if _shards_label != null:
		_shards_label.text = str(total_shards)


func refresh_scores() -> void:
	if SaveManager == null:
		return
	update_shards_display(SaveManager.sun_shards)
	if _campaign_stars_lbl != null:
		_campaign_stars_lbl.text = "%d/48" % SaveManager.get_total_stars()
	for mode_id: StringName in _mode_best_labels.keys():
		var lbl: Label = _mode_best_labels[mode_id]
		if is_instance_valid(lbl):
			lbl.text = "BEST %d" % SaveManager.get_arcade_best_score(mode_id)


func _build_layout() -> void:
	# Top Bar: 78x78 Circular Back + 40px MODES + Shards pill
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 14)
	add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.text = ""
	_back_btn.accessibility_name = "Back to Title"
	UiStyles.apply_circular_bevel_button(_back_btn, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0)
	_back_btn.pressed.connect(_on_back_pressed)
	var b_center: CenterContainer = CenterContainer.new()
	b_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_center.add_child(_make_icon_rect(ICON_BACK, 34.0))
	_back_btn.add_child(b_center)
	top_bar.add_child(_back_btn)

	var h_lbl: Label = _make_label("GAME MODES", 38, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.94))
	h_lbl.add_theme_constant_override("outline_size", 6)
	top_bar.add_child(h_lbl)

	var shard_pill: PanelContainer = PanelContainer.new()
	shard_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shard_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shard_pill.add_theme_stylebox_override("panel", UiStyles.make_panel(UiStyles.COL_NAVY_GLASS, UiStyles.COL_GOLD, 16, 14.0, 10.0))
	top_bar.add_child(shard_pill)

	var s_row: HBoxContainer = HBoxContainer.new()
	s_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_row.add_theme_constant_override("separation", 8)
	shard_pill.add_child(s_row)
	s_row.add_child(_make_icon_rect(ICON_SHARD, 24.0))
	_shards_label = _make_label("0", 24, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", true)
	s_row.add_child(_shards_label)

	_settings_btn = Button.new()
	_settings_btn.name = "ModesSettingsButton"
	_settings_btn.text = ""
	_settings_btn.accessibility_name = "Open Settings"
	UiStyles.apply_circular_bevel_button(_settings_btn, UiStyles.COL_INDIGO_BTN, UiStyles.COL_GOLD, 78.0)
	_settings_btn.pressed.connect(_on_settings_pressed)
	var g_center: CenterContainer = CenterContainer.new()
	g_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g_center.add_child(_make_icon_rect(ICON_GEAR, 34.0))
	_settings_btn.add_child(g_center)
	top_bar.add_child(_settings_btn)

	# Vertically centered body so 20:9 (720x1600) phones show balanced compact cards with zero vertical voids!
	var center_body: VBoxContainer = VBoxContainer.new()
	center_body.name = "ArcadeCenterBody"
	center_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_body.alignment = BoxContainer.ALIGNMENT_CENTER
	center_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_body.add_theme_constant_override("separation", 18)
	add_child(center_body)

	# Direct Sanctuary Campaign Banner Button (>= 94px tall)
	_campaign_btn = Button.new()
	_campaign_btn.text = ""
	_campaign_btn.custom_minimum_size = Vector2(200.0, 96.0)
	_campaign_btn.accessibility_name = "Open Sanctuary Campaign"
	UiStyles.apply_bevel_button(_campaign_btn, UiStyles.COL_CORAL_BTN, UiStyles.COL_CORAL_LIP, 22, 16.0, 10.0)
	_campaign_btn.pressed.connect(_on_campaign_pressed)
	center_body.add_child(_campaign_btn)

	var c_margin: MarginContainer = MarginContainer.new()
	c_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_margin.add_theme_constant_override("margin_left", 20)
	c_margin.add_theme_constant_override("margin_right", 20)
	c_margin.add_theme_constant_override("margin_top", 10)
	c_margin.add_theme_constant_override("margin_bottom", 14)
	_campaign_btn.add_child(c_margin)

	var c_row: HBoxContainer = HBoxContainer.new()
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_row.add_theme_constant_override("separation", 14)
	c_margin.add_child(c_row)
	c_row.add_child(_make_icon_rect(ICON_CROWN, 42.0))

	var c_text_col: VBoxContainer = VBoxContainer.new()
	c_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	c_text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_text_col.add_theme_constant_override("separation", 2)
	c_row.add_child(c_text_col)
	c_text_col.add_child(_make_label("CAMPAIGN", 32, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", false))
	c_text_col.add_child(_make_label("4 WORLDS • 16 LEVELS", 22, Color(1.0, 0.94, 0.86, 0.92), HORIZONTAL_ALIGNMENT_LEFT, &"semibold", false))

	var c_star_pill: PanelContainer = PanelContainer.new()
	c_star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c_star_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_star_pill.add_theme_stylebox_override("panel", UiStyles.make_panel(Color(0.08, 0.10, 0.22, 0.82), UiStyles.COL_GOLD, 12, 12.0, 6.0, 2, false))
	var cs_row: HBoxContainer = HBoxContainer.new()
	cs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cs_row.add_theme_constant_override("separation", 6)
	c_star_pill.add_child(cs_row)
	cs_row.add_child(_make_icon_rect(ICON_STAR, 22.0))
	_campaign_stars_lbl = _make_label("0/48", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	cs_row.add_child(_campaign_stars_lbl)
	c_row.add_child(c_star_pill)

	# Instant Arcade Section Header
	var sec_lbl: Label = _make_label("INSTANT ARCADE", 26, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	sec_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.90))
	sec_lbl.add_theme_constant_override("outline_size", 4)
	center_body.add_child(sec_lbl)

	# 2x2 Grid of 4 Immediately Unlocked Visual Arcade Mode Cards (capped 278px height, 16px gaps!)
	var grid: GridContainer = GridContainer.new()
	grid.name = "ArcadeModesGrid"
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	center_body.add_child(grid)

	var defs: Array[Dictionary] = [
		{
			"id": &"endless", "title": "ENDLESS\nZENITH", "tag": "INFINITE CLIMB",
			"icon": ICON_CROWN, "bg": UiStyles.COL_INDIGO_BTN, "lip": UiStyles.COL_GOLD, "txt": UiStyles.COL_IVORY, "dark_mode": false,
		},
		{
			"id": &"gale", "title": "GALE\nTRIAL", "tag": "WIND GUSTS",
			"icon": ICON_WIND, "bg": UiStyles.COL_TEAL_BTN, "lip": UiStyles.COL_TEAL_LIP, "txt": UiStyles.COL_IVORY, "dark_mode": false,
		},
		{
			"id": &"obelisk", "title": "OBELISK\nPRECISION", "tag": "1.85m • 2x PTS",
			"icon": ICON_STAR, "bg": UiStyles.COL_VIOLET_BTN, "lip": UiStyles.COL_VIOLET_LIP, "txt": UiStyles.COL_IVORY, "dark_mode": false,
		},
		{
			"id": &"blitz", "title": "STAR\nBLITZ", "tag": "60s SPRINT",
			"icon": ICON_BOLT, "bg": UiStyles.COL_GOLD_BTN, "lip": UiStyles.COL_GOLD_LIP, "txt": UiStyles.COL_DARK_TEXT, "dark_mode": true,
		},
	]

	for d: Dictionary in defs:
		var mode_id: StringName = d["id"] as StringName
		var card_btn: Button = _build_mode_card(d)
		grid.add_child(card_btn)
		_mode_buttons[mode_id] = card_btn


func _build_mode_card(d: Dictionary) -> Button:
	var mode_id: StringName = d["id"] as StringName
	var is_gold_bg: bool = bool(d["dark_mode"])
	var txt_col: Color = d["txt"] as Color

	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(220.0, 278.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.accessibility_name = "Play %s" % str(d["title"]).replace("\n", " ")
	UiStyles.apply_bevel_button(btn, d["bg"] as Color, d["lip"] as Color, 24, 14.0, 10.0, txt_col)
	btn.pressed.connect(_on_mode_pressed.bind(mode_id))

	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 16)
	btn.add_child(m)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)

	# Framed Icon Badge
	var icon_wrap: CenterContainer = CenterContainer.new()
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon_wrap)

	var icon_bg: PanelContainer = PanelContainer.new()
	icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_bg.add_theme_stylebox_override(
		"panel",
		UiStyles.make_panel(Color(0.08, 0.10, 0.22, 0.84), Color(1.0, 1.0, 1.0, 0.22), 20, 14.0, 14.0, 2, false)
	)
	icon_bg.add_child(_make_icon_rect(d["icon"] as Texture2D, 44.0))
	icon_wrap.add_child(icon_bg)

	# Bold 2-word Mode Title (28px ExtraBold)
	var title_lbl: Label = _make_label(str(d["title"]), 28, txt_col, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	vb.add_child(title_lbl)

	# Compact 2-word Tag (22px SemiBold)
	var tag_col: Color = Color("#242B4F") if is_gold_bg else Color(0.92, 0.94, 1.0, 0.90)
	vb.add_child(_make_label(str(d["tag"]), 22, tag_col, HORIZONTAL_ALIGNMENT_CENTER, &"semibold", false))

	# Personal Best Badge (22px ExtraBold Tabular)
	var best_pill: PanelContainer = PanelContainer.new()
	best_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	best_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_pill.add_theme_stylebox_override(
		"panel",
		UiStyles.make_panel(Color(0.08, 0.10, 0.22, 0.88), UiStyles.COL_GOLD, 12, 14.0, 5.0, 2, false)
	)
	var best_lbl: Label = _make_label("BEST 0", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	best_pill.add_child(best_lbl)
	vb.add_child(best_pill)
	_mode_best_labels[mode_id] = best_lbl

	return btn


func _on_campaign_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	campaign_selected.emit()


func _on_mode_pressed(mode_id: StringName) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	mode_selected.emit(mode_id)


func _on_back_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	back_requested.emit()


func _on_settings_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	settings_requested.emit()


func _make_label(
	txt: String,
	font_sz: int,
	col: Color,
	align: HorizontalAlignment,
	weight: StringName = &"bold",
	tabular: bool = false
) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyles.apply_label_font(l, font_sz, weight, tabular)
	l.add_theme_color_override("font_color", col)
	return l


func _make_icon_rect(tex: Texture2D, px: float) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
