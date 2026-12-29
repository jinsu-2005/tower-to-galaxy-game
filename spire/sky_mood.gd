class_name SkyMood
extends Node
## Drives smooth painterly transitions across 5 curated sky & lighting moods:
##   0.0 = Peach Morning   (Arcade Floor 0)
##   1.0 = Coral Sunset    (Arcade Floor 4 — first evening stars appear around 0.9–1.0)
##   2.0 = Violet Twilight (Arcade Floor 8 — rich twilight dusk + emerging cosmic veil)
##   3.0 = Starry Night    (Arcade Floor 12 — deep indigo night + Milky Way ribbon)
##   4.0 = Deep Galaxy     (Arcade Floor 18+ — cosmic obsidian sky + vivid painted Milky Way nebula)
## Uses angled warm golden DirectionalLight3D (~65 deg off camera yaw) + cool lavender-blue ambient
## fill + FOG_MODE_DEPTH (starting cleanly past the hero tower) for vibrant Monument Valley contrast.

const SKY_SHADER: Shader = preload("res://assets/shaders/solaris_sky.gdshader")

@export var world_environment: WorldEnvironment
@export var sun_light: DirectionalLight3D
@export var sky_backdrop: SkyBackdrop
@export var transition_speed: float = 1.6

var _sky_material: ShaderMaterial
var _current_mood: float = 0.0
var _target_mood: float = 0.0
var enable_post_glow: bool = true
var enable_depth_fog: bool = true

var _presets: Array[Dictionary] = [
	{
		# 0: Peach Morning
		"horizon": Color("#FFCC99"),
		"lower": Color("#F5958A"),
		"upper": Color("#709AD6"),
		"zenith": Color("#345FA8"),
		"sun_halo": Color("#FFF0C4"),
		"sun_halo_strength": 0.65,
		"stars": 0.0,
		"nebula": 0.0,
		"constellations": 0.0,
		"nebula_a": Color("#6A48C8"),
		"nebula_b": Color("#38A8D8"),
		"sun_color": Color("#FFE6BA"),
		"sun_energy": 1.80,
		"sun_rot": Vector3(-36.0, -26.0, 0.0),
		"ambient_color": Color("#5F74CC"),
		"ambient_energy": 0.56,
		"sky_contrib": 0.16,
		"fog_color": Color("#F2A690"),
		"glow_intensity": 0.36,
		"cloud_lit": Color("#FFF5E0"),
		"cloud_shadow": Color("#E9A8B2"),
		"cloud_rim": Color("#FFE4AA"),
	},
	{
		# 1: Coral Sunset (Hero Play Store look!)
		"horizon": Color("#FFB074"),
		"lower": Color("#E66474"),
		"upper": Color("#543F8C"),
		"zenith": Color("#1B204B"),
		"sun_halo": Color("#FFE2A8"),
		"sun_halo_strength": 0.78,
		"stars": 0.62,
		"nebula": 0.0,
		"constellations": 0.0,
		"nebula_a": Color("#7548C8"),
		"nebula_b": Color("#3AAFD8"),
		"sun_color": Color("#FFE0A8"),
		"sun_energy": 1.92,
		"sun_rot": Vector3(-34.0, -28.0, 0.0),
		"ambient_color": Color("#525BB8"),
		"ambient_energy": 0.60,
		"sky_contrib": 0.14,
		"fog_color": Color("#D96E7E"),
		"glow_intensity": 0.44,
		"cloud_lit": Color("#FFD2A0"),
		"cloud_shadow": Color("#AA74AA"),
		"cloud_rim": Color("#FFE294"),
	},
	{
		# 2: Violet Twilight
		"horizon": Color("#EE8284"),
		"lower": Color("#944D9C"),
		"upper": Color("#372E76"),
		"zenith": Color("#13173E"),
		"sun_halo": Color("#FFD19C"),
		"sun_halo_strength": 0.52,
		"stars": 0.90,
		"nebula": 0.24,
		"constellations": 0.0,
		"nebula_a": Color("#7444D0"),
		"nebula_b": Color("#3CB4DC"),
		"sun_color": Color("#FFD2A0"),
		"sun_energy": 1.62,
		"sun_rot": Vector3(-30.0, -30.0, 0.0),
		"ambient_color": Color("#4B55B5"),
		"ambient_energy": 0.58,
		"sky_contrib": 0.14,
		"fog_color": Color("#8A5094"),
		"glow_intensity": 0.50,
		"cloud_lit": Color("#F6A6A8"),
		"cloud_shadow": Color("#6F5B9E"),
		"cloud_rim": Color("#FFC98C"),
	},
	{
		# 3: Starry Night (Midnight Indigo + emerging Milky Way)
		"horizon": Color("#9A558A"),
		"lower": Color("#3D327A"),
		"upper": Color("#191D4D"),
		"zenith": Color("#0A0D28"),
		"sun_halo": Color("#FFDBA6"),
		"sun_halo_strength": 0.30,
		"stars": 1.0,
		"nebula": 0.68,
		"constellations": 0.58,
		"nebula_a": Color("#7A48E0"),
		"nebula_b": Color("#36BEE6"),
		"sun_color": Color("#FFD9A4"),
		"sun_energy": 1.48,
		"sun_rot": Vector3(-28.0, -32.0, 0.0),
		"ambient_color": Color("#4A59BA"),
		"ambient_energy": 0.56,
		"sky_contrib": 0.12,
		"fog_color": Color("#3C336B"),
		"glow_intensity": 0.56,
		"cloud_lit": Color("#BE88B8"),
		"cloud_shadow": Color("#424080"),
		"cloud_rim": Color("#FFE0A0"),
	},
	{
		# 4: Deep Galaxy (Cosmic Obsidian Zenith + Luminous Painted Milky Way Ribbon)
		"horizon": Color("#64397E"),
		"lower": Color("#251D5B"),
		"upper": Color("#10133A"),
		"zenith": Color("#050618"),
		"sun_halo": Color("#C2D8FF"),
		"sun_halo_strength": 0.18,
		"stars": 1.0,
		"nebula": 1.18,
		"constellations": 1.0,
		"nebula_a": Color("#884CE8"),
		"nebula_b": Color("#38D6F0"),
		"sun_color": Color("#FFE2B8"),
		"sun_energy": 1.42,
		"sun_rot": Vector3(-26.0, -34.0, 0.0),
		"ambient_color": Color("#5462CE"),
		"ambient_energy": 0.58,
		"sky_contrib": 0.14,
		"fog_color": Color("#241F50"),
		"glow_intensity": 0.64,
		"cloud_lit": Color("#9A84CC"),
		"cloud_shadow": Color("#2C2E66"),
		"cloud_rim": Color("#8FE8FF"),
	},
]


func _ready() -> void:
	_setup_sky_shader()
	apply_mood_value(_current_mood)


func _process(delta: float) -> void:
	if not is_equal_approx(_current_mood, _target_mood):
		var weight: float = 1.0 - exp(-transition_speed * delta)
		_current_mood = lerpf(_current_mood, _target_mood, weight)
		if absf(_current_mood - _target_mood) < 0.002:
			_current_mood = _target_mood
		apply_mood_value(_current_mood)


func set_target_mood(mood_value: float) -> void:
	_target_mood = clampf(mood_value, 0.0, float(_presets.size() - 1))


func set_target_floor(floor_count: int) -> void:
	# Compressed Endless/Arcade cosmos curve:
	#   Floor 0..4  -> 0.0..1.0 (Morning -> Coral Sunset w/ first stars)
	#   Floor 4..8  -> 1.0..2.0 (Coral Sunset -> Violet Twilight)
	#   Floor 8..12 -> 2.0..3.0 (Violet Twilight -> Starry Night at Floor 11-12)
	#   Floor 12..18 -> 3.0..4.0 (Starry Night -> Deep Galaxy at Floor 17-18)
	if floor_count <= 4:
		_target_mood = clampf(float(floor_count) / 4.0, 0.0, 1.0)
	elif floor_count <= 8:
		_target_mood = 1.0 + clampf(float(floor_count - 4) / 4.0, 0.0, 1.0)
	elif floor_count <= 12:
		_target_mood = 2.0 + clampf(float(floor_count - 8) / 4.0, 0.0, 1.0)
	else:
		_target_mood = 3.0 + clampf(float(floor_count - 12) / 6.0, 0.0, 1.0)


func get_target_mood() -> float:
	return _target_mood


func get_current_mood() -> float:
	return _current_mood


func get_max_mood() -> float:
	return float(_presets.size() - 1)


func set_mood_immediate(mood_value: float) -> void:
	_current_mood = clampf(mood_value, 0.0, float(_presets.size() - 1))
	_target_mood = _current_mood
	apply_mood_value(_current_mood)


func apply_mood_value(mood_value: float) -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var clamped: float = clampf(mood_value, 0.0, float(_presets.size() - 1))
	var idx_a: int = int(floor(clamped))
	var idx_b: int = mini(idx_a + 1, _presets.size() - 1)
	var t: float = clamped - float(idx_a)
	var a: Dictionary = _presets[idx_a]
	var b: Dictionary = _presets[idx_b]

	if _sky_material != null:
		_sky_material.set_shader_parameter("horizon_color", (a["horizon"] as Color).lerp(b["horizon"] as Color, t))
		_sky_material.set_shader_parameter("lower_band_color", (a["lower"] as Color).lerp(b["lower"] as Color, t))
		_sky_material.set_shader_parameter("upper_dusk_color", (a["upper"] as Color).lerp(b["upper"] as Color, t))
		_sky_material.set_shader_parameter("zenith_color", (a["zenith"] as Color).lerp(b["zenith"] as Color, t))
		_sky_material.set_shader_parameter("sun_halo_color", (a["sun_halo"] as Color).lerp(b["sun_halo"] as Color, t))
		_sky_material.set_shader_parameter("sun_halo_strength", lerpf(float(a["sun_halo_strength"]), float(b["sun_halo_strength"]), t))
		var raw_stars: float = lerpf(float(a["stars"]), float(b["stars"]), t)
		var star_gate: float = smoothstep(0.78, 1.02, clamped)
		_sky_material.set_shader_parameter("star_intensity", raw_stars * star_gate)
		_sky_material.set_shader_parameter("nebula_intensity", lerpf(float(a["nebula"]), float(b["nebula"]), t))
		_sky_material.set_shader_parameter("constellation_intensity", lerpf(float(a["constellations"]), float(b["constellations"]), t))
		_sky_material.set_shader_parameter("nebula_color_a", (a["nebula_a"] as Color).lerp(b["nebula_a"] as Color, t))
		_sky_material.set_shader_parameter("nebula_color_b", (a["nebula_b"] as Color).lerp(b["nebula_b"] as Color, t))

	var env: Environment = world_environment.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = (a["ambient_color"] as Color).lerp(b["ambient_color"] as Color, t)
	env.ambient_light_energy = lerpf(float(a["ambient_energy"]), float(b["ambient_energy"]), t)
	env.ambient_light_sky_contribution = lerpf(float(a["sky_contrib"]), float(b["sky_contrib"]), t)

	# Depth fog starts at 26m — keeps the hero spire razor crisp while softening distant pillars/clouds!
	env.fog_enabled = enable_depth_fog
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 26.0
	env.fog_depth_end = 74.0
	env.fog_light_color = (a["fog_color"] as Color).lerp(b["fog_color"] as Color, t)
	env.fog_sky_affect = 0.0

	env.glow_enabled = enable_post_glow
	env.glow_intensity = lerpf(float(a["glow_intensity"]), float(b["glow_intensity"]), t) if enable_post_glow else 0.0
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 0.90
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.06

	if sun_light != null:
		sun_light.light_color = (a["sun_color"] as Color).lerp(b["sun_color"] as Color, t)
		sun_light.light_energy = lerpf(float(a["sun_energy"]), float(b["sun_energy"]), t)
		sun_light.rotation_degrees = (a["sun_rot"] as Vector3).lerp(b["sun_rot"] as Vector3, t)

	if sky_backdrop != null:
		var c_lit: Color = (a["cloud_lit"] as Color).lerp(b["cloud_lit"] as Color, t)
		var c_shd: Color = (a["cloud_shadow"] as Color).lerp(b["cloud_shadow"] as Color, t)
		var c_rim: Color = (a["cloud_rim"] as Color).lerp(b["cloud_rim"] as Color, t)
		var c_fog: Color = (a["fog_color"] as Color).lerp(b["fog_color"] as Color, t)
		var s_dir: Vector3 = sun_light.global_transform.basis.z.normalized() if sun_light != null else Vector3(0.45, 0.56, 0.70)
		sky_backdrop.apply_cloud_mood(c_lit, c_shd, c_rim, c_fog, s_dir)


func _setup_sky_shader() -> void:
	if world_environment == null:
		return
	if world_environment.environment == null:
		world_environment.environment = Environment.new()
	var env: Environment = world_environment.environment
	env.background_mode = Environment.BG_SKY
	if env.sky == null:
		env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	env.sky.sky_material = _sky_material
