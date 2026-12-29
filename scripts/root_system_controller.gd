extends Node3D
## Realistic Interconnected Root System controller (Section 02).
## Loads a sculpted organic root GLB (buttress flare, terrain sprawl, stream bridge,
## ruin wrap, or hero title root network), applies shared PBR bark + velvety moss +
## deep cavity shadow materials, places soft ground-hugging contact shadow decals
## where roots meet soil/stone/other roots, and attaches wind-swaying hanging
## vegetation with adaptive quality & camera distance culling.

const MODEL_PATHS := {
	"buttress": "res://assets/models/root_buttress_flare.glb",
	"terrain_sprawl": "res://assets/models/root_terrain_sprawl.glb",
	"stream_bridge": "res://assets/models/root_stream_bridge.glb",
	"ruin_wrap": "res://assets/models/root_ruin_wrap.glb",
	"hero_title": "res://assets/models/root_hero_title.glb",
}

const VINES_PATH := "res://assets/models/hanging_vines.glb"

@export_enum("buttress", "terrain_sprawl", "stream_bridge", "ruin_wrap", "hero_title")
var root_archetype: String = "buttress"
@export var is_hero_root: bool = false
@export var humidity: float = 0.65
@export var tint: Color = Color(0.76, 0.74, 0.66)
@export var enable_contact_shadows: bool = true
@export var enable_hanging_vegetation: bool = true
@export var enable_mushrooms: bool = true
@export var shadow_opacity: float = 0.58

static var _cached_models: Dictionary = {}
static var _cached_vines: PackedScene = null
static var _shadow_tex: ImageTexture = null
static var _moss_mat: Material = null
static var _cavity_mat: Material = null
static var _mush_stem_mat: StandardMaterial3D = null

var _hanging_vines: Array[Dictionary] = []
var _mushroom_nodes: Array[Node3D] = []
var _shadow_nodes: Array[Node3D] = []
var _last_quality: int = -1


func _ready() -> void:
	_ensure_shared()
	_build_root_visual()
	if enable_contact_shadows and root_archetype != "buttress":
		_build_contact_shadows()
	if enable_hanging_vegetation:
		_build_hanging_vegetation()
	_apply_quality_tier(GameState.quality_level)


static func _ensure_shared() -> void:
	if _cached_vines == null and ResourceLoader.exists(VINES_PATH):
		_cached_vines = load(VINES_PATH)
	if _shadow_tex == null:
		var sz := 64
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half := float(sz - 1) * 0.5
		for y in range(sz):
			for x in range(sz):
				var dx := (float(x) - half) / half
				var dy := (float(y) - half) / half
				var d := sqrt(dx * dx + dy * dy)
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				a *= a
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_shadow_tex = ImageTexture.create_from_image(img)
	if _moss_mat == null:
		var m_sm := BarkMaterialHelper.create_root_material({
			"is_hero_tree": false,
			"albedo_tint": Color(0.22, 0.42, 0.22),
			"moss_albedo": Color(0.11, 0.29, 0.14),
			"moss_highlight": Color(0.28, 0.48, 0.20),
			"triplanar_scale": 0.65,
			"normal_strength": 0.15,
			"moss_amount": 0.98,
			"humidity_moss_boost": 0.95,
			"wetness": 0.06,
			"base_roughness": 0.98,
			"ao_strength": 0.85,
			"underside_cavity_ao": 0.65,
			"gold_rim_strength": 0.10,
			"cyan_bounce_strength": 0.08,
		})
		if m_sm != null:
			_moss_mat = m_sm
		else:
			var m_fb := StandardMaterial3D.new()
			m_fb.albedo_color = Color(0.13, 0.30, 0.16)
			m_fb.metallic = 0.0
			m_fb.roughness = 0.98
			m_fb.metallic_specular = 0.04
			_moss_mat = m_fb
	if _cavity_mat == null:
		var c_sm := BarkMaterialHelper.create_root_material({
			"is_hero_tree": false,
			"albedo_tint": Color(0.06, 0.09, 0.08),
			"moss_albedo": Color(0.03, 0.08, 0.05),
			"moss_highlight": Color(0.05, 0.12, 0.08),
			"triplanar_scale": 0.42,
			"moss_amount": 0.25,
			"wetness": 0.06,
			"base_roughness": 0.96,
			"ao_strength": 1.0,
			"underside_cavity_ao": 1.0,
			"gold_rim_strength": 0.0,
			"cyan_bounce_strength": 0.04,
			"caustic_strength": 0.0,
		})
		if c_sm != null:
			_cavity_mat = c_sm
		else:
			var c_fb := StandardMaterial3D.new()
			c_fb.albedo_color = Color(0.014, 0.024, 0.022)
			c_fb.metallic = 0.0
			c_fb.roughness = 0.98
			c_fb.metallic_specular = 0.02
			_cavity_mat = c_fb
	if _mush_stem_mat == null:
		_mush_stem_mat = StandardMaterial3D.new()
		_mush_stem_mat.albedo_color = Color(0.74, 0.78, 0.70)
		_mush_stem_mat.metallic = 0.0
		_mush_stem_mat.roughness = 0.88
		_mush_stem_mat.metallic_specular = 0.06


func _load_archetype_scene(key: String) -> PackedScene:
	if _cached_models.has(key):
		return _cached_models[key] as PackedScene
	var path: String = str(MODEL_PATHS.get(key, MODEL_PATHS["buttress"]))
	if ResourceLoader.exists(path):
		var ps: PackedScene = load(path)
		if ps != null:
			_cached_models[key] = ps
			return ps
	return null


func _build_root_visual() -> void:
	var ps := _load_archetype_scene(root_archetype)
	if ps == null:
		return
	var vis := ps.instantiate() as Node3D
	if vis == null:
		return
	vis.name = "RootSculpt"
	add_child(vis)

	var bark_mat := BarkMaterialHelper.create_root_material({
		"is_hero_tree": is_hero_root,
		"albedo_tint": tint,
		"triplanar_scale": 0.26 if is_hero_root else 0.32,
		"normal_strength": 0.30,
		"detail_normal_strength": 0.14,
		"moss_amount": clampf(0.46 + humidity * 0.34, 0.35, 0.86),
		"wetness": 0.08,
		"base_roughness": 0.92,
		"displacement_strength": 0.075 if is_hero_root else 0.0,
		"underside_cavity_ao": 0.62,
		"humidity_moss_boost": clampf(humidity * 0.75, 0.18, 0.85),
		"caustic_strength": 0.10 if root_archetype == "stream_bridge" else 0.06,
		"cyan_bounce_strength": 0.12 if root_archetype == "stream_bridge" else 0.08,
		"gold_rim_strength": 0.14 if is_hero_root else 0.12,
	})
	_apply_materials_recursive(vis, bark_mat)


func _apply_materials_recursive(node: Node, bark_mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var n_low := mi.name.to_lower()
			if "cavit" in n_low:
				mi.material_override = _cavity_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif "moss" in n_low:
				mi.material_override = _moss_mat
			elif "mushcap" in n_low:
				_mushroom_nodes.append(mi)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif "mushstem" in n_low:
				mi.material_override = _mush_stem_mat
				_mushroom_nodes.append(mi)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				if bark_mat != null:
					mi.material_override = bark_mat
		_apply_materials_recursive(child, bark_mat)


func _build_contact_shadows() -> void:
	var pads: Array = []
	match root_archetype:
		"buttress":
			pads = [
				{"pos": Vector3(0.0, 0.04, 0.1), "size": Vector2(4.8, 3.2), "a": 1.0},
				{"pos": Vector3(-3.1, 0.03, 0.2), "size": Vector2(3.6, 2.2), "a": 0.78},
				{"pos": Vector3(3.3, 0.03, 0.1), "size": Vector2(3.8, 2.2), "a": 0.78},
			]
		"terrain_sprawl":
			pads = [
				{"pos": Vector3(-1.4, 0.04, 0.05), "size": Vector2(4.4, 2.4), "a": 0.88},
				{"pos": Vector3(1.8, 0.04, 0.05), "size": Vector2(4.0, 2.2), "a": 0.84},
			]
		"ruin_wrap":
			pads = [
				{"pos": Vector3(-2.3, 0.04, 0.25), "size": Vector2(2.8, 2.1), "a": 0.90},
				{"pos": Vector3(2.3, 0.04, 0.25), "size": Vector2(2.8, 2.1), "a": 0.90},
				{"pos": Vector3(0.0, 0.04, 0.55), "size": Vector2(3.6, 1.8), "a": 0.72},
			]
		"hero_title":
			pads = [
				{"pos": Vector3(-2.2, 0.05, 0.2), "size": Vector2(5.2, 3.4), "a": 1.0},
				{"pos": Vector3(0.4, 0.04, 0.15), "size": Vector2(4.6, 2.6), "a": 0.84},
				{"pos": Vector3(2.8, 0.04, 0.2), "size": Vector2(3.4, 2.2), "a": 0.76},
			]
		"stream_bridge":
			pads = [
				{"pos": Vector3(-3.4, 0.04, 0.0), "size": Vector2(2.6, 2.0), "a": 0.78},
				{"pos": Vector3(3.4, 0.04, 0.0), "size": Vector2(2.6, 2.0), "a": 0.78},
			]

	var holder := Node3D.new()
	holder.name = "RootContactShadows"
	add_child(holder)

	for i in range(pads.size()):
		var p: Dictionary = pads[i]
		var mi := MeshInstance3D.new()
		mi.name = "ContactShadow_%d" % i
		var pm := PlaneMesh.new()
		pm.size = p["size"]
		mi.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = _shadow_tex
		smat.albedo_color = Color(0.008, 0.028, 0.026, clampf(shadow_opacity * float(p["a"]), 0.12, 0.78))
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.render_priority = -3
		mi.material_override = smat
		mi.position = p["pos"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		_shadow_nodes.append(mi)


func _build_hanging_vegetation() -> void:
	if _cached_vines == null:
		return
	var spots: Array = []
	match root_archetype:
		"hero_title":
			spots = [
				{"pos": Vector3(-1.35, 0.35, 0.95), "sc": 0.42},
				{"pos": Vector3(1.65, -0.05, 0.85), "sc": 0.38},
				{"pos": Vector3(-3.25, 0.45, 0.55), "sc": 0.46},
			]
		"stream_bridge":
			spots = [
				{"pos": Vector3(-1.25, 0.55, 0.12), "sc": 0.34},
				{"pos": Vector3(0.45, 0.48, -0.08), "sc": 0.30},
			]
		"terrain_sprawl":
			spots = [
				{"pos": Vector3(-1.25, 0.48, 0.25), "sc": 0.34},
				{"pos": Vector3(2.15, 0.38, -0.10), "sc": 0.30},
			]
		"ruin_wrap":
			spots = [
				{"pos": Vector3(-1.55, 4.15, 0.42), "sc": 0.46},
				{"pos": Vector3(1.45, 4.20, 0.38), "sc": 0.44},
			]
		_:
			return

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 41.0 + global_position.y * 19.0)) + 29
	var v_holder := Node3D.new()
	v_holder.name = "RootHangingVegetation"
	add_child(v_holder)

	for s in spots:
		var inst := _cached_vines.instantiate() as Node3D
		if inst == null:
			continue
		inst.position = s["pos"]
		var sc: float = float(s["sc"])
		inst.scale = Vector3(sc, sc, sc)
		inst.rotation.y = rng.randf_range(-0.35, 0.35)
		v_holder.add_child(inst)
		_hanging_vines.append({
			"node": inst,
			"phase_delay": rng.randf_range(0.3, 2.4),
			"stiffness": rng.randf_range(0.72, 1.08),
			"bend": rng.randf_range(0.09, 0.16),
			"length_factor": rng.randf_range(0.65, 1.15),
			"angle": 0.0,
			"vel": 0.0,
		})


func _apply_quality_tier(tier: int) -> void:
	_last_quality = tier
	var show_mush := enable_mushrooms and tier >= 1
	for m in _mushroom_nodes:
		if is_instance_valid(m):
			m.visible = show_mush
	var show_vines := enable_hanging_vegetation and tier >= 1
	for v in _hanging_vines:
		var vn: Node3D = v["node"]
		if is_instance_valid(vn):
			vn.visible = show_vines


func _process(delta: float) -> void:
	var tier := GameState.quality_level
	if tier != _last_quality:
		_apply_quality_tier(tier)

	if _hanging_vines.is_empty() or tier == 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and absf(cam.global_position.x - global_position.x) > 40.0:
		return
	for v in _hanging_vines:
		var vn: Node3D = v["node"]
		if is_instance_valid(vn):
			var res := ForestWind.step_pendulum_sway(
				float(v["angle"]),
				float(v["vel"]),
				vn.global_position,
				delta,
				float(v["phase_delay"]),
				float(v["stiffness"]),
				float(v["length_factor"]),
				float(v["bend"])
			)
			v["angle"] = res.x
			v["vel"] = res.y
			vn.rotation.z = res.x
