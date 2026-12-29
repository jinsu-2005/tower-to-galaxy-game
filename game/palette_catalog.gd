extends Node
## Centralized 7-slot PBR material catalog for Solaris Spire.
## Applies vibrant, gl_compatibility-tuned StandardMaterial3D overrides across all imported .glb assets
## with per-floor accent_ceramic rotation and Solar Resonance lantern emission boost.

const BASE_LANTERN_ENERGY: float = 0.75
const RESONANCE_LANTERN_ENERGY: float = 2.20

var active_palette: StringName = &"terracotta"
var _material_cache: Dictionary[String, StandardMaterial3D] = {}

var _palettes: Dictionary[StringName, Dictionary] = {
	&"terracotta": {
		"display_name": "Sunset Terracotta",
		"stone_primary": Color("#FFF4E3"),
		"stone_shadow": Color("#DEC6AA"),
		"metal_brass": Color("#F5C14E"),
		"wood_cedar": Color("#9E5634"),
		"foliage_moss": Color("#45A859"),
		"lantern_albedo": Color("#FFE694"),
		"lantern_emission": Color("#FFB347"),
		"accents": [
			Color("#EB6350"), # Sunset Coral
			Color("#2CA8A4"), # Aegean Teal
			Color("#F4AC3B"), # Marigold
			Color("#3F84C8"), # Coastal Azure
			Color("#DC5F84"), # Bougainvillea Rose
		],
	},
	&"aegean": {
		"display_name": "Aegean Santorini",
		"stone_primary": Color("#F7FAFF"),
		"stone_shadow": Color("#B6C8DE"),
		"metal_brass": Color("#DCE3EC"),
		"wood_cedar": Color("#6A768C"),
		"foliage_moss": Color("#3DA884"),
		"lantern_albedo": Color("#A8F0FF"),
		"lantern_emission": Color("#4CC9FF"),
		"accents": [
			Color("#2B6CC4"), # Aegean Cobalt
			Color("#26B3B8"), # Lagoon Teal
			Color("#F4C94E"), # Sun Lemon
			Color("#6878D8"), # Cycladic Periwinkle
			Color("#EE7262"), # Warm Coral
		],
	},
	&"obsidian": {
		"display_name": "Obsidian & Gold",
		"stone_primary": Color("#3F4454"),
		"stone_shadow": Color("#282C3A"),
		"metal_brass": Color("#F7C852"),
		"wood_cedar": Color("#593E30"),
		"foliage_moss": Color("#3E9170"),
		"lantern_albedo": Color("#FFD878"),
		"lantern_emission": Color("#FFA433"),
		"accents": [
			Color("#D14B4B"), # Cinnabar Crimson
			Color("#299699"), # Imperial Teal
			Color("#E09434"), # Burnished Ochre
			Color("#645AC4"), # Royal Indigo
			Color("#C24E85"), # Plum Rose
		],
	},
}


func _ready() -> void:
	if SaveManager != null and _palettes.has(SaveManager.active_palette):
		active_palette = SaveManager.active_palette


func set_active_palette(palette_id: StringName) -> void:
	if not _palettes.has(palette_id):
		return
	active_palette = palette_id
	if SaveManager != null:
		SaveManager.active_palette = palette_id
	Events.palette_changed.emit(palette_id)


func get_palette_swatch_colors(palette_id: StringName) -> Array[Color]:
	var pid: StringName = palette_id if _palettes.has(palette_id) else &"terracotta"
	var pal: Dictionary = _palettes[pid]
	var accents: Array = pal["accents"] as Array
	var accent_0: Color = accents[0] as Color if accents.size() > 0 else Color("#EB6350")
	return [
		pal["stone_primary"] as Color,
		pal["metal_brass"] as Color,
		accent_0,
		pal["lantern_albedo"] as Color,
	]


func get_material_for_slot(
	slot_name: String,
	accent_index: int = 0,
	resonance_active: bool = false,
	palette_id: StringName = &""
) -> StandardMaterial3D:
	var pid: StringName = active_palette if palette_id == &"" else palette_id
	if not _palettes.has(pid):
		pid = &"terracotta"
	var pal: Dictionary = _palettes[pid]
	var accents: Array = pal["accents"]
	var wrapped_accent: int = posmod(accent_index, accents.size()) if slot_name == "accent_ceramic" else 0
	var res_key: int = 1 if (resonance_active and slot_name == "lantern_glass") else 0
	var cache_key: String = "%s|%s|%d|%d" % [String(pid), slot_name, wrapped_accent, res_key]
	if _material_cache.has(cache_key):
		return _material_cache[cache_key]

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.resource_name = slot_name
	match slot_name:
		"stone_primary":
			mat.albedo_color = pal["stone_primary"] as Color
			mat.roughness = 0.85
			mat.metallic = 0.0
		"stone_shadow":
			mat.albedo_color = pal["stone_shadow"] as Color
			mat.roughness = 0.90
			mat.metallic = 0.0
		"accent_ceramic":
			mat.albedo_color = accents[wrapped_accent] as Color
			mat.roughness = 0.46
			mat.metallic = 0.05
		"metal_brass":
			mat.albedo_color = pal["metal_brass"] as Color
			mat.roughness = 0.26
			mat.metallic = 0.85
		"wood_cedar":
			mat.albedo_color = pal["wood_cedar"] as Color
			mat.roughness = 0.75
			mat.metallic = 0.0
		"foliage_moss":
			mat.albedo_color = pal["foliage_moss"] as Color
			mat.roughness = 0.80
			mat.metallic = 0.0
		"lantern_glass":
			mat.albedo_color = pal["lantern_albedo"] as Color
			mat.roughness = 0.18
			mat.metallic = 0.05
			mat.emission_enabled = true
			mat.emission = pal["lantern_emission"] as Color
			mat.emission_energy_multiplier = RESONANCE_LANTERN_ENERGY if resonance_active else BASE_LANTERN_ENERGY
		_:
			mat.albedo_color = pal["stone_primary"] as Color
			mat.roughness = 0.85

	_material_cache[cache_key] = mat
	return mat


func apply_to_node(
	root: Node,
	accent_index: int = 0,
	resonance_active: bool = false,
	visibility_end: float = 0.0,
	palette_id: StringName = &""
) -> void:
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root as MeshInstance3D
		if visibility_end > 0.0:
			mi.visibility_range_end = visibility_end
			mi.visibility_range_end_margin = 6.0
		var mesh_res: Mesh = mi.mesh
		if mesh_res != null:
			for si: int in range(mesh_res.get_surface_count()):
				var base_mat: Material = mesh_res.surface_get_material(si)
				if base_mat != null and base_mat.resource_name != "":
					var override_mat: StandardMaterial3D = get_material_for_slot(
						base_mat.resource_name,
						accent_index,
						resonance_active,
						palette_id
					)
					mi.set_surface_override_material(si, override_mat)
	for child: Node in root.get_children():
		apply_to_node(child, accent_index, resonance_active, visibility_end, palette_id)
