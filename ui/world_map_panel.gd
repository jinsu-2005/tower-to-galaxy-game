class_name WorldMapPanel
extends VBoxContainer
## Tabbed One-World-at-a-Time Sanctuary Campaign Map (v1.0.0 Polish).
## Features 4 distinctly color-graded World themes (Sunset Coral, Aegean Teal, Dusk Violet, Midnight Gold),
## unmistakable Playable Next / Cleared / Locked medallion states, compact 20:9 tab-to-card bonding,
## and a crisp per-world ★ X/12 progress strip.

signal level_selected(level_id: int)
signal back_requested()
signal settings_requested()

const ICON_BACK: Texture2D = preload("res://assets/icons/icon_back.svg")
const ICON_STAR: Texture2D = preload("res://assets/icons/icon_star.svg")
const ICON_STAR_EMPTY: Texture2D = preload("res://assets/icons/icon_star_empty.svg")
const ICON_SHARD: Texture2D = preload("res://assets/icons/icon_shard.svg")
const ICON_LOCK: Texture2D = preload("res://assets/icons/icon_lock.svg")
const ICON_PLAY: Texture2D = preload("res://assets/icons/icon_play.svg")
const ICON_CHECK: Texture2D = preload("res://assets/icons/icon_check.svg")
const ICON_GEAR: Texture2D = preload("res://assets/icons/icon_gear.svg")

const WORLD_TAB_NAMES: Array[String] = ["COAST", "WIND", "OBELISK", "ZENITH"]
const WORLD_TAB_COLORS: Array[Color] = [
	UiStyles.COL_CORAL_BTN,
	UiStyles.COL_TEAL_BTN,
	UiStyles.COL_VIOLET_BTN,
	UiStyles.COL_GOLD_BTN,
]
const WORLD_TAB_LIPS: Array[Color] = [
	UiStyles.COL_CORAL_LIP,
	UiStyles.COL_TEAL_LIP,
	UiStyles.COL_VIOLET_LIP,
	UiStyles.COL_GOLD_LIP,
]
const WORLD_TAB_TEXT: Array[Color] = [
	UiStyles.COL_IVORY,
	UiStyles.COL_IVORY,
	UiStyles.COL_IVORY,
	UiStyles.COL_DARK_TEXT,
]
# Distinct rich World card backgrounds & Cleared jewel surfaces (WCAG high-contrast verified!)
const WORLD_CARD_BGS: Array[Color] = [
	Color(0.18, 0.10, 0.16, 0.95), # W0 Sunlit Coast: warm sunset terracotta-plum
	Color(0.06, 0.17, 0.21, 0.95), # W1 Zephyr Ridge: crisp deep Aegean teal
	Color(0.12, 0.09, 0.24, 0.95), # W2 Twilight Citadel: luminous dusk violet
	Color(0.14, 0.11, 0.08, 0.96), # W3 Obsidian Zenith: midnight bronze-obsidian
]
const WORLD_CLEARED_BGS: Array[Color] = [
	Color("#4B2433"), # W0 Cleared: warm rose-terracotta jewel
	Color("#13464C"), # W1 Cleared: rich Aegean lagoon jewel
	Color("#32245C"), # W2 Cleared: deep amethyst jewel
	Color("#3A2E1A"), # W3 Cleared: burnished antique-gold obsidian
]
const WORLD_CLEARED_LIPS: Array[Color] = [
	Color("#EB6350"),
	Color("#2CA8A4"),
	Color("#9A75F0"),
	Color("#F5C14E"),
]

var selected_world_idx: int = 0

var _back_btn: Button
var _settings_btn: Button
var _stars_total_label: Label
var _shards_label: Label
var _tab_buttons: Array[Button] = []
var _world_card: PanelContainer
var _world_title_label: Label
var _world_badge_label: Label
var _world_badge_panel: PanelContainer
var _levels_grid: GridContainer
var _world_prog_label: Label
var _world_prog_bar: ProgressBar
var _medallion_buttons: Dictionary[int, Button] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 14)
	_build_layout()
	refresh_map()


func get_interactive_buttons() -> Array[Button]:
	var list: Array[Button] = []
	if _back_btn != null:
		list.append(_back_btn)
	if _settings_btn != null:
		list.append(_settings_btn)
	for tb: Button in _tab_buttons:
		if is_instance_valid(tb):
			list.append(tb)
	for k: int in _medallion_buttons.keys():
		var mb: Button = _medallion_buttons[k]
		if is_instance_valid(mb):
			list.append(mb)
	return list


func get_medallion_buttons() -> Array[Button]:
	var list: Array[Button] = []
	for k: int in _medallion_buttons.keys():
		var mb: Button = _medallion_buttons[k]
		if is_instance_valid(mb):
			list.append(mb)
	return list


func select_world(world_idx: int) -> void:
	selected_world_idx = clampi(world_idx, 0, 3)
	refresh_map()


func update_shards_display(total_shards: int) -> void:
	if _shards_label != null:
		_shards_label.text = str(total_shards)


func refresh_map() -> void:
	if _stars_total_label != null and SaveManager != null:
		_stars_total_label.text = "%d/48" % SaveManager.get_total_stars()
	if _shards_label != null and SaveManager != null:
		_shards_label.text = str(SaveManager.sun_shards)

	for i: int in range(_tab_buttons.size()):
		var tb: Button = _tab_buttons[i]
		var is_sel: bool = (i == selected_world_idx)
		var bg: Color = WORLD_TAB_COLORS[i] if is_sel else UiStyles.COL_INDIGO_BTN
		var lip: Color = WORLD_TAB_LIPS[i] if is_sel else UiStyles.COL_INDIGO_LIP
		var txt_col: Color = WORLD_TAB_TEXT[i] if is_sel else UiStyles.COL_IVORY
		UiStyles.apply_bevel_button(tb, bg, lip, 16, 8.0, 8.0, txt_col)
		var lbl: Label = tb.get_node_or_null("TabLabel") as Label
		if lbl != null:
			lbl.add_theme_color_override("font_color", txt_col)

	var worlds: Array[Dictionary] = LevelCatalog.get_worlds()
	var w_cfg: Dictionary = worlds[selected_world_idx]
	var w_col: Color = WORLD_TAB_COLORS[selected_world_idx]
	var w_txt: Color = WORLD_TAB_TEXT[selected_world_idx]
	var card_bg: Color = WORLD_CARD_BGS[selected_world_idx]
	var border_col: Color = WORLD_CLEARED_LIPS[selected_world_idx]

	if _world_card != null:
		_world_card.add_theme_stylebox_override(
			"panel",
			UiStyles.make_panel(card_bg, border_col, 24, 20.0, 18.0, 2, true)
		)
	if _world_title_label != null:
		_world_title_label.text = str(w_cfg["name"]).replace("WORLD %d — " % (selected_world_idx + 1), "")
	if _world_badge_label != null:
		_world_badge_label.text = str(w_cfg["badge"])
		_world_badge_label.add_theme_color_override("font_color", w_txt)
	if _world_badge_panel != null:
		_world_badge_panel.add_theme_stylebox_override("panel", UiStyles.make_panel(w_col, w_col.lightened(0.15), 12, 14.0, 6.0, 1, false))

	var w_stars: int = SaveManager.get_world_stars(selected_world_idx) if SaveManager != null else 0
	if _world_prog_label != null:
		_world_prog_label.text = "%d / 12" % w_stars
	if _world_prog_bar != null:
		_world_prog_bar.value = float(w_stars)
		_world_prog_bar.add_theme_stylebox_override("fill", UiStyles.make_progress_fill_style(border_col))

	if _levels_grid == null:
		return
	for c: Node in _levels_grid.get_children():
		_levels_grid.remove_child(c)
		c.queue_free()
	_medallion_buttons.clear()

	var world_levels: Array[Dictionary] = LevelCatalog.get_levels_in_world(selected_world_idx)
	var world_max_open: int = SaveManager.get_world_unlocked_max(selected_world_idx) if SaveManager != null else (selected_world_idx * 4 + 1)

	for lvl: Dictionary in world_levels:
		var lvl_id: int = int(lvl["id"])
		var unlocked: bool = SaveManager == null or SaveManager.is_level_unlocked(lvl_id)
		var earned_stars: int = SaveManager.get_level_stars(lvl_id) if SaveManager != null else 0
		var is_next: bool = unlocked and (lvl_id == world_max_open) and (earned_stars == 0)
		var med_btn: Button = _build_level_medallion(lvl, selected_world_idx, unlocked, earned_stars, is_next)
		_levels_grid.add_child(med_btn)
		_medallion_buttons[lvl_id] = med_btn

	# Play 2-beat celebratory unlock pulse on newly unlocked medallion when visiting the Map!
	var pulse_id: int = SaveManager.last_newly_unlocked_level if SaveManager != null else 0
	if pulse_id > 0 and _medallion_buttons.has(pulse_id):
		var pulse_btn: Button = _medallion_buttons[pulse_id]
		pulse_btn.offset_transform_enabled = true
		pulse_btn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		var tw: Tween = pulse_btn.create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(pulse_btn, "offset_transform_scale", Vector2(1.07, 1.07), 0.18)
		tw.tween_property(pulse_btn, "offset_transform_scale", Vector2.ONE, 0.16)
		tw.tween_property(pulse_btn, "offset_transform_scale", Vector2(1.05, 1.05), 0.16)
		tw.tween_property(pulse_btn, "offset_transform_scale", Vector2.ONE, 0.18)
		SaveManager.last_newly_unlocked_level = 0


func _build_layout() -> void:
	# 1. Top Header Bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_PASS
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

	var h_lbl: Label = _make_label("CAMPAIGN", 38, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.94))
	h_lbl.add_theme_constant_override("outline_size", 6)
	top_bar.add_child(h_lbl)

	var tally_pill: PanelContainer = PanelContainer.new()
	tally_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tally_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tally_pill.add_theme_stylebox_override(
		"panel",
		UiStyles.make_panel(UiStyles.COL_NAVY_GLASS, UiStyles.COL_GOLD, 16, 14.0, 8.0)
	)
	top_bar.add_child(tally_pill)

	var tally_vb: VBoxContainer = VBoxContainer.new()
	tally_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tally_vb.add_theme_constant_override("separation", 4)
	tally_pill.add_child(tally_vb)

	var star_row: HBoxContainer = HBoxContainer.new()
	star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_row.add_theme_constant_override("separation", 6)
	tally_vb.add_child(star_row)
	star_row.add_child(_make_icon_rect(ICON_STAR, 22.0))
	_stars_total_label = _make_label("0/48", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, &"bold", true)
	star_row.add_child(_stars_total_label)

	var shard_row: HBoxContainer = HBoxContainer.new()
	shard_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shard_row.add_theme_constant_override("separation", 6)
	tally_vb.add_child(shard_row)
	shard_row.add_child(_make_icon_rect(ICON_SHARD, 22.0))
	_shards_label = _make_label("0", 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"bold", true)
	shard_row.add_child(_shards_label)

	_settings_btn = Button.new()
	_settings_btn.name = "MapSettingsButton"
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

	# 2. Bonded Cohesive Body (Tabs + Active World Card bonded tightly together, gently centered on tall 20:9 phones!)
	var body_wrap: VBoxContainer = VBoxContainer.new()
	body_wrap.name = "WorldCenterBody"
	body_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	body_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_wrap.add_theme_constant_override("separation", 14)
	add_child(body_wrap)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.name = "WorldTabsRow"
	tab_row.add_theme_constant_override("separation", 14)
	body_wrap.add_child(tab_row)

	_tab_buttons.clear()
	for i: int in range(4):
		var tb: Button = Button.new()
		tb.text = ""
		tb.custom_minimum_size = Vector2(78.0, 78.0)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.accessibility_name = "World %d %s" % [i + 1, WORLD_TAB_NAMES[i]]
		UiStyles.apply_bevel_button(tb, UiStyles.COL_INDIGO_BTN, UiStyles.COL_INDIGO_LIP, 16, 8.0, 8.0)
		tb.pressed.connect(_on_tab_pressed.bind(i))

		var t_lbl: Label = _make_label(WORLD_TAB_NAMES[i], 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
		t_lbl.name = "TabLabel"
		t_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tb.add_child(t_lbl)
		tab_row.add_child(tb)
		_tab_buttons.append(tb)

	# 3. Color-Graded Active World Card Container (tight 14px gap below World Tabs!)
	_world_card = PanelContainer.new()
	_world_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_world_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_world_card.add_theme_stylebox_override(
		"panel",
		UiStyles.make_panel(WORLD_CARD_BGS[0], WORLD_CLEARED_LIPS[0], 24, 20.0, 18.0, 2, true)
	)
	body_wrap.add_child(_world_card)

	var card_vb: VBoxContainer = VBoxContainer.new()
	card_vb.add_theme_constant_override("separation", 16)
	_world_card.add_child(card_vb)

	var w_hdr: HBoxContainer = HBoxContainer.new()
	w_hdr.add_theme_constant_override("separation", 12)
	card_vb.add_child(w_hdr)

	_world_title_label = _make_label("STARLIT COAST", 34, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, &"extrabold", false)
	_world_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_hdr.add_child(_world_title_label)

	_world_badge_panel = PanelContainer.new()
	_world_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_world_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_badge_label = _make_label("CALM", 22, UiStyles.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", false)
	_world_badge_panel.add_child(_world_badge_label)
	w_hdr.add_child(_world_badge_panel)

	_levels_grid = GridContainer.new()
	_levels_grid.name = "LevelsGrid"
	_levels_grid.columns = 2
	_levels_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_levels_grid.add_theme_constant_override("h_separation", 16)
	_levels_grid.add_theme_constant_override("v_separation", 16)
	card_vb.add_child(_levels_grid)

	# Compact Per-World Progress Bar Strip (★ X / 12)
	var prog_row: HBoxContainer = HBoxContainer.new()
	prog_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_row.add_theme_constant_override("separation", 10)
	card_vb.add_child(prog_row)

	prog_row.add_child(_make_icon_rect(ICON_STAR, 24.0))
	_world_prog_bar = ProgressBar.new()
	_world_prog_bar.show_percentage = false
	_world_prog_bar.min_value = 0.0
	_world_prog_bar.max_value = 12.0
	_world_prog_bar.value = 0.0
	_world_prog_bar.custom_minimum_size = Vector2(180.0, 14.0)
	_world_prog_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_prog_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_world_prog_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_prog_bar.add_theme_stylebox_override("background", UiStyles.make_progress_bg_style())
	_world_prog_bar.add_theme_stylebox_override("fill", UiStyles.make_progress_fill_style(UiStyles.COL_GOLD))
	prog_row.add_child(_world_prog_bar)

	_world_prog_label = _make_label("0 / 12", 22, UiStyles.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT, &"extrabold", true)
	prog_row.add_child(_world_prog_label)


func _build_level_medallion(
	lvl: Dictionary,
	w_idx: int,
	unlocked: bool,
	earned_stars: int,
	is_next: bool
) -> Button:
	var lvl_id: int = int(lvl["id"])
	var is_cleared: bool = unlocked and earned_stars >= 1
	var is_zenith_next: bool = is_next and (w_idx == 3)

	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(220.0, 266.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.disabled = not unlocked
	btn.accessibility_name = "Level %d %s" % [lvl_id, str(lvl["name"])]

	var bg: Color
	var lip: Color
	if is_next:
		bg = WORLD_TAB_COLORS[w_idx]
		lip = WORLD_TAB_LIPS[w_idx]
	elif is_cleared:
		bg = WORLD_CLEARED_BGS[w_idx]
		lip = UiStyles.COL_GOLD if earned_stars >= 3 else WORLD_CLEARED_LIPS[w_idx]
	else:
		bg = Color(0.11, 0.13, 0.22, 0.78)
		lip = Color(0.26, 0.29, 0.42, 0.52)

	var btn_txt_col: Color = UiStyles.COL_DARK_TEXT if is_zenith_next else UiStyles.COL_IVORY
	UiStyles.apply_bevel_button(btn, bg, lip, 22, 12.0, 10.0, btn_txt_col)
	if not unlocked:
		# Explicit recessed dark slate disabled stylebox so locked cards read unmistakably distinct!
		var lock_sb: StyleBoxFlat = UiStyles.make_bevel_box(
			Color(0.08, 0.09, 0.16, 0.76),
			Color(0.24, 0.27, 0.38, 0.42),
			22,
			UiStyles.BEVEL_DISABLED_BOTTOM,
			12.0,
			10.0,
			1.0
		)
		btn.add_theme_stylebox_override("disabled", lock_sb)
	else:
		btn.pressed.connect(_on_level_pressed.bind(lvl_id))

	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(m)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	# Top compact floor pill + status badge (PLAY for Next, CHECK for Cleared)
	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.alignment = BoxContainer.ALIGNMENT_CENTER
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_theme_constant_override("separation", 8)
	vb.add_child(top_r)

	var fl_pill: PanelContainer = PanelContainer.new()
	fl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_bg: Color
	var pill_txt: Color
	if is_next:
		pill_bg = Color(0.08, 0.10, 0.22, 0.90) if is_zenith_next else UiStyles.COL_GOLD
		pill_txt = UiStyles.COL_GOLD if is_zenith_next else UiStyles.COL_DARK_TEXT
	elif is_cleared:
		pill_bg = Color(0.08, 0.10, 0.22, 0.86)
		pill_txt = UiStyles.COL_GOLD
	else:
		pill_bg = Color(0.08, 0.10, 0.20, 0.72)
		pill_txt = Color(0.68, 0.72, 0.84, 0.76)
	fl_pill.add_theme_stylebox_override("panel", UiStyles.make_panel(pill_bg, Color(1.0, 1.0, 1.0, 0.20), 10, 12.0, 3.0, 1, false))
	fl_pill.add_child(_make_label("%d FL" % int(lvl["target_floors"]), 22, pill_txt, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true))
	top_r.add_child(fl_pill)

	if is_cleared:
		var chk_pill: PanelContainer = PanelContainer.new()
		chk_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chk_pill.add_theme_stylebox_override("panel", UiStyles.make_panel(UiStyles.COL_GOLD, Color(1.0, 1.0, 1.0, 0.24), 10, 6.0, 4.0, 1, false))
		chk_pill.add_child(_make_icon_rect(ICON_CHECK, 18.0))
		top_r.add_child(chk_pill)

	# Center oversized 54px ExtraBold level number (ALWAYS visible — paired inline with PLAY / LOCK!)
	var num_row: HBoxContainer = HBoxContainer.new()
	num_row.alignment = BoxContainer.ALIGNMENT_CENTER
	num_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_row.add_theme_constant_override("separation", 8)
	vb.add_child(num_row)

	var num_col: Color = UiStyles.COL_DARK_TEXT if is_zenith_next else (UiStyles.COL_IVORY if unlocked else Color(0.68, 0.72, 0.86, 0.68))
	var num_lbl: Label = _make_label("%02d" % lvl_id, 54, num_col, HORIZONTAL_ALIGNMENT_CENTER, &"extrabold", true)
	if not is_zenith_next:
		num_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 0.85))
		num_lbl.add_theme_constant_override("outline_size", 5)
	num_row.add_child(num_lbl)
	if is_next:
		var play_ic: TextureRect = _make_icon_rect(ICON_PLAY, 28.0)
		play_ic.modulate = UiStyles.COL_DARK_TEXT if is_zenith_next else Color(1.0, 0.96, 0.88, 0.95)
		num_row.add_child(play_ic)
	elif not unlocked:
		var lock_ic: TextureRect = _make_icon_rect(ICON_LOCK, 28.0)
		lock_ic.modulate = Color(0.76, 0.80, 0.92, 0.82)
		num_row.add_child(lock_ic)

	# Short 2-word level title (24px Bold)
	var name_col: Color = UiStyles.COL_DARK_TEXT if is_zenith_next else (UiStyles.COL_IVORY if unlocked else Color(0.66, 0.70, 0.84, 0.66))
	var name_lbl: Label = _make_label(str(lvl["name"]), 24, name_col, HORIZONTAL_ALIGNMENT_CENTER, &"bold", false)
	name_lbl.clip_text = true
	vb.add_child(name_lbl)

	# Big 3-star medallion strip (30x30 stars — clearly legible slate/gold-tint outline for unearned slots!)
	var stars_row: HBoxContainer = HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_row.add_theme_constant_override("separation", 8)
	vb.add_child(stars_row)
	for s: int in range(1, 4):
		var is_earned: bool = unlocked and earned_stars >= s
		var st_icon: TextureRect = _make_icon_rect(ICON_STAR if is_earned else ICON_STAR_EMPTY, 30.0)
		if is_earned:
			st_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif is_zenith_next:
			st_icon.modulate = Color(0.18, 0.22, 0.40, 0.85)
		elif unlocked:
			st_icon.modulate = Color(1.0, 0.98, 0.92, 0.94)
		else:
			st_icon.modulate = Color(0.66, 0.70, 0.84, 0.52)
		stars_row.add_child(st_icon)

	return btn


func _on_tab_pressed(world_idx: int) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	select_world(world_idx)


func _on_level_pressed(level_id: int) -> void:
	if AudioManager != null:
		AudioManager.play_ui_tap()
	level_selected.emit(level_id)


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
