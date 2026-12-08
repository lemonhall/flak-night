class_name EnvBuilder
extends RefCounted
## Builds the night airfield: sky, lighting, terrain, buildings, props, snow.

const MOON_DIR := Vector3(0.33, 0.44, -0.83)

const THEMES := [
	{
		"name": "雪原前哨", "sky_top": Color(0.0020, 0.0045, 0.012), "sky_horizon": Color(0.020, 0.030, 0.055),
		"star": 1.0, "cloud": 0.34, "sun_dir": MOON_DIR, "sun_color": Color(0.62, 0.73, 1.0), "sun_energy": 1.3,
		"fog_color": Color(0.032, 0.045, 0.075), "fog_density": 0.00016, "ambient": 1.0, "daylight": 0.0,
		"ground": Color(0.62, 0.67, 0.74), "ground_rough": 0.92, "veg": "pines", "snow": true,
		"landmark": "none", "water": false, "searchlights": 4, "wall": Color(0.115, 0.12, 0.125),
		"roof": Color(0.075, 0.080, 0.085),
	},
	{
		"name": "地中海", "sky_top": Color(0.16, 0.34, 0.62), "sky_horizon": Color(0.62, 0.74, 0.86),
		"star": 0.0, "cloud": 0.18, "sun_dir": Vector3(0.55, 0.40, -0.72), "sun_color": Color(1.0, 0.92, 0.78), "sun_energy": 3.2,
		"fog_color": Color(0.62, 0.70, 0.80), "fog_density": 0.00012, "ambient": 2.0, "daylight": 1.0,
		"ground": Color(0.34, 0.31, 0.20), "ground_rough": 0.95, "ground_tex": "res://textures/dry_grass_albedo.png", "veg": "palms", "snow": false,
		"landmark": "village", "water": true, "searchlights": 0, "wall": Color(0.55, 0.50, 0.38),
		"roof": Color(0.55, 0.28, 0.16),
	},
	{
		"name": "埃及", "sky_top": Color(0.10, 0.22, 0.50), "sky_horizon": Color(0.80, 0.48, 0.28),
		"star": 0.05, "cloud": 0.15, "sun_dir": Vector3(0.75, 0.28, -0.60), "sun_color": Color(1.0, 0.75, 0.50), "sun_energy": 2.6,
		"fog_color": Color(0.55, 0.38, 0.22), "fog_density": 0.00018, "ambient": 1.8, "daylight": 0.85,
		"ground": Color(0.58, 0.44, 0.25), "ground_rough": 0.96, "ground_tex": "res://textures/sand_albedo.png", "veg": "palms", "snow": false,
		"landmark": "pyramids", "water": false, "searchlights": 0, "wall": Color(0.42, 0.33, 0.21),
		"roof": Color(0.32, 0.24, 0.15),
	},
	{
		"name": "中国山地", "sky_top": Color(0.28, 0.36, 0.42), "sky_horizon": Color(0.52, 0.52, 0.46),
		"star": 0.0, "cloud": 0.60, "sun_dir": Vector3(-0.35, 0.35, -0.86), "sun_color": Color(0.92, 0.90, 0.82), "sun_energy": 1.6,
		"fog_color": Color(0.35, 0.38, 0.36), "fog_density": 0.00030, "ambient": 1.4, "daylight": 0.75,
		"ground": Color(0.18, 0.21, 0.13), "ground_rough": 0.95, "ground_tex": "res://textures/grass_albedo.png", "veg": "bamboo", "snow": false,
		"landmark": "pagoda", "water": false, "searchlights": 0, "wall": Color(0.24, 0.22, 0.17),
		"roof": Color(0.13, 0.13, 0.11),
	},
	{
		"name": "日本海岸", "sky_top": Color(0.12, 0.24, 0.48), "sky_horizon": Color(0.75, 0.42, 0.38),
		"star": 0.10, "cloud": 0.40, "sun_dir": Vector3(0.80, 0.26, -0.54), "sun_color": Color(1.0, 0.68, 0.55), "sun_energy": 2.4,
		"fog_color": Color(0.48, 0.30, 0.28), "fog_density": 0.00020, "ambient": 1.6, "daylight": 0.80,
		"ground": Color(0.24, 0.25, 0.18), "ground_rough": 0.94, "ground_tex": "res://textures/grass_albedo.png", "veg": "pines", "snow": false,
		"landmark": "torii", "water": true, "searchlights": 0, "wall": Color(0.28, 0.25, 0.20),
		"roof": Color(0.28, 0.14, 0.11),
	},
	{
		"name": "美国平原", "sky_top": Color(0.14, 0.32, 0.62), "sky_horizon": Color(0.68, 0.58, 0.45),
		"star": 0.0, "cloud": 0.35, "sun_dir": Vector3(-0.60, 0.30, -0.74), "sun_color": Color(1.0, 0.85, 0.65), "sun_energy": 3.0,
		"fog_color": Color(0.55, 0.50, 0.42), "fog_density": 0.00015, "ambient": 1.9, "daylight": 1.0,
		"ground": Color(0.32, 0.28, 0.17), "ground_rough": 0.96, "ground_tex": "res://textures/dry_grass_albedo.png", "veg": "none", "snow": false,
		"landmark": "windmill", "water": false, "searchlights": 0, "wall": Color(0.48, 0.36, 0.25),
		"roof": Color(0.38, 0.22, 0.14),
	},
	{
		"name": "俄罗斯", "sky_top": Color(0.004, 0.010, 0.025), "sky_horizon": Color(0.035, 0.055, 0.085),
		"star": 0.9, "cloud": 0.55, "sun_dir": Vector3(0.20, 0.35, -0.92), "sun_color": Color(0.60, 0.72, 0.88), "sun_energy": 0.9,
		"fog_color": Color(0.035, 0.050, 0.070), "fog_density": 0.00028, "ambient": 0.95, "daylight": 0.0,
		"ground": Color(0.52, 0.56, 0.60), "ground_rough": 0.92, "veg": "birch", "snow": true,
		"landmark": "radar", "water": false, "searchlights": 3, "wall": Color(0.13, 0.14, 0.14),		"roof": Color(0.10, 0.11, 0.12),
	},
	{
		"name": "北极光", "sky_top": Color(0.002, 0.020, 0.020), "sky_horizon": Color(0.02, 0.16, 0.12),
		"star": 1.0, "cloud": 0.20, "sun_dir": Vector3(0.10, 0.30, -0.95), "sun_color": Color(0.55, 0.90, 0.80), "sun_energy": 0.8,
		"fog_color": Color(0.02, 0.10, 0.09), "fog_density": 0.00018, "ambient": 0.9, "daylight": 0.0,
		"ground": Color(0.60, 0.72, 0.76), "ground_rough": 0.55, "ground_tex": "res://textures/rock_albedo.png", "veg": "none", "snow": true,
		"landmark": "none", "water": false, "searchlights": 2, "wall": Color(0.10, 0.14, 0.15),
		"roof": Color(0.08, 0.11, 0.12),
	},
	{
		"name": "太平洋岛屿", "sky_top": Color(0.06, 0.12, 0.30), "sky_horizon": Color(0.55, 0.25, 0.20),
		"star": 0.25, "cloud": 0.30, "sun_dir": Vector3(0.45, 0.18, -0.88), "sun_color": Color(1.0, 0.58, 0.35), "sun_energy": 1.8,
		"fog_color": Color(0.28, 0.16, 0.14), "fog_density": 0.00022, "ambient": 1.25, "daylight": 0.55,
		"ground": Color(0.12, 0.20, 0.10), "ground_rough": 0.95, "ground_tex": "res://textures/jungle_albedo.png", "veg": "palms", "snow": false,
		"landmark": "volcano", "water": true, "searchlights": 2, "wall": Color(0.20, 0.21, 0.16),
		"roof": Color(0.15, 0.16, 0.12),
	},
	{
		"name": "圣诞夜", "sky_top": Color(0.006, 0.010, 0.035), "sky_horizon": Color(0.12, 0.06, 0.08),
		"star": 1.0, "cloud": 0.28, "sun_dir": MOON_DIR, "sun_color": Color(0.85, 0.70, 0.65), "sun_energy": 1.0,
		"fog_color": Color(0.09, 0.06, 0.07), "fog_density": 0.00022, "ambient": 1.0, "daylight": 0.0,
		"ground": Color(0.66, 0.70, 0.76), "ground_rough": 0.88, "veg": "pines", "snow": true,
		"landmark": "christmas", "water": false, "searchlights": 3, "wall": Color(0.22, 0.14, 0.11),
		"roof": Color(0.18, 0.08, 0.07),
	},
]

static func theme(index: int) -> Dictionary:
	var i := clampi(index, 0, THEMES.size() - 1)
	var base: Dictionary = THEMES[i].duplicate(true)
	var mod = _map_module(i)
	if mod != null:
		base.merge(mod.patch(), true)
	return base

static func _map_module(index: int):
	var path := "res://scripts/world/maps/map_%02d.gd" % (index + 1)
	if not ResourceLoader.exists(path):
		return null
	return load(path)

static func create_environment(quality: int, theme_index := 0, menu := false) -> WorldEnvironment:
	var th := theme(theme_index)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("zenith_color", th["sky_top"])
	sm.set_shader_parameter("horizon_color", th["sky_horizon"])
	sm.set_shader_parameter("moon_dir", th["sun_dir"])
	sm.set_shader_parameter("moon_color", th["sun_color"])
	sm.set_shader_parameter("star_amount", float(th["star"]))
	sm.set_shader_parameter("cloud_amount", float(th["cloud"]))
	sm.set_shader_parameter("daylight", float(th.get("daylight", 0.0)))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(th["ambient"])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15 + float(th.get("daylight", 0.0)) * 0.12
	env.tonemap_white = 8.0

	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.0

	env.set("glow_levels/1", 0.0)
	env.set("glow_levels/2", 0.5)
	env.set("glow_levels/3", 0.8)
	env.set("glow_levels/4", 0.7)
	env.set("glow_levels/5", 0.4)
	env.set("glow_levels/6", 0.0)
	env.set("glow_levels/7", 0.0)

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.04

	env.ssao_enabled = quality >= 1
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.7
	env.ssao_power = 1.4
	env.ssao_detail = 0.7
	env.ssil_enabled = quality >= 2
	env.ssil_radius = 5.0
	env.ssil_intensity = 1.1
	env.ssr_enabled = false

	env.volumetric_fog_enabled = quality >= 1
	var dl := float(th.get("daylight", 0.0))
	env.volumetric_fog_density = 0.010 if bool(th["snow"]) else (0.0012 + (1.0 - dl) * 0.0040)
	var fog_col: Color = th["fog_color"]
	env.volumetric_fog_albedo = fog_col.lightened(0.45)
	env.volumetric_fog_emission = fog_col * 0.12
	env.volumetric_fog_emission_energy = 0.4
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_gi_inject = 0.4
	env.volumetric_fog_sky_affect = 0.25

	env.fog_enabled = true
	env.fog_light_color = th["fog_color"]
	env.fog_light_energy = 0.55
	env.fog_density = float(th["fog_density"]) * (1.0 - 0.55 * dl)
	env.fog_sky_affect = 0.22
	env.fog_aerial_perspective = 0.15
	env.fog_height = 2.0
	env.fog_height_density = 0.012

	we.environment = env
	return we

static func create_moon(theme_index := 0) -> DirectionalLight3D:
	var th := theme(theme_index)
	var sun_dir: Vector3 = th["sun_dir"]
	var l := DirectionalLight3D.new()
	l.name = "Moonlight"
	l.light_color = th["sun_color"]
	l.light_energy = float(th["sun_energy"])
	l.light_angular_distance = 0.6
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	l.directional_shadow_max_distance = 900.0
	l.directional_shadow_split_1 = 0.08
	l.directional_shadow_split_2 = 0.22
	l.directional_shadow_split_3 = 0.5
	l.shadow_blur = 1.6
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 1.2
	l.transform = Transform3D(Basis.looking_at(-sun_dir, Vector3.UP), Vector3(0, 60, 0))
	return l

static func build_airfield(root: Node3D, quality: int, theme_index := 0) -> Dictionary:
	var th := theme(theme_index)
	var out := {"searchlights": [], "snow": null}
	_build_ground(root, th)
	_build_runway(root, th)
	_build_buildings(root, th)
	_build_emplacement(root)
	_build_searchlights(root, out, th)
	_build_trees(root, quality, th)
	if String(th["veg"]) == "palms":
		_build_near_palms(root, th)
	_build_hills(root, th)
	_build_vehicles(root)
	_build_landmark(root, th)
	if th["water"]:
		_build_water(root, th)
	if th["snow"]:
		out["snow"] = _build_snow(root, quality)
	var mod = _map_module(theme_index)
	if mod != null:
		mod.decorate(root, th)
	return out

# ------------------------------------------------------------------ terrain
static func _build_ground(root: Node3D, th: Dictionary) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = _terrain_mesh(th)
	ground.material_override = _ground_mat(th)
	ground.position.y = -0.06
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)

	var apron := MeshInstance3D.new()
	apron.name = "Apron"
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(330, 250)
	apron.mesh = pm2
	apron.material_override = Mats.concrete()
	apron.position.y = 0.02
	apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(apron)

	if not bool(th["snow"]):
		return
	# snow drift banks around the apron edge
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var snow_mat := Mats.snow_cap()
	for i in 42:
		var edge := rng.randi() % 4
		var p := Vector3.ZERO
		match edge:
			0: p = Vector3(rng.randf_range(-190, 190), 0.0, -132.0)
			1: p = Vector3(rng.randf_range(-190, 190), 0.0, 132.0)
			2: p = Vector3(-172.0, 0.0, rng.randf_range(-130, 130))
			_: p = Vector3(172.0, 0.0, rng.randf_range(-130, 130))
		MeshFactory.sphere(root, 1.0, p + Vector3(0, 0.1, 0), snow_mat, Vector3(rng.randf_range(3, 9), rng.randf_range(0.35, 0.9), rng.randf_range(2, 5)), 12, "Drift")

static func _ground_mat(th: Dictionary) -> Material:
	if bool(th["snow"]):
		return Mats.snow_ground()
	return Mats.ground_material(th["ground"], float(th["ground_rough"]), 0.5, String(th.get("ground_tex", "")))

static func _terrain_mesh(th: Dictionary) -> ArrayMesh:
	var water := bool(th["water"])
	var size := 900.0 if water else 6000.0
	var grid := 56
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.0022
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(grid + 1):
		for ix in range(grid + 1):
			var x := -size * 0.5 + size * float(ix) / float(grid)
			var z := -size * 0.5 + size * float(iz) / float(grid)
			var d := Vector2(x, z).length()
			var h := 0.0
			if water:
				var coast := smoothstep(300.0, 390.0, d)
				h = noise.get_noise_2d(x, z) * 7.0 * smoothstep(120.0, 290.0, d) - coast * 11.0
			else:
				h = noise.get_noise_2d(x, z) * 34.0 * smoothstep(480.0, 1400.0, d)
			st.set_uv(Vector2(x, z) * 0.035)
			st.add_vertex(Vector3(x, h, z))
	for iz in grid:
		for ix in grid:
			var i0 := iz * (grid + 1) + ix
			var i1 := i0 + 1
			var i2 := i0 + grid + 1
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i3)
	st.generate_normals()
	return st.commit()

static func _build_water(root: Node3D, _th: Dictionary) -> void:
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	sea.mesh = pm
	sea.material_override = Mats.water()
	sea.position.y = -0.55
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sea)

static func _build_runway(root: Node3D, _th: Dictionary) -> void:
	var rw := MeshInstance3D.new()
	rw.name = "Runway"
	var pm := PlaneMesh.new()
	pm.size = Vector2(520, 46)
	rw.mesh = pm
	rw.material_override = Mats.asphalt()
	rw.position = Vector3(0, 0.03, 168)
	rw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rw)

	# taxiway from apron to runway
	var tw := MeshInstance3D.new()
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(24, 70)
	tw.mesh = pm2
	tw.material_override = Mats.asphalt()
	tw.position = Vector3(0, 0.035, 130)
	tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tw)

	# runway threshold markings
	var mark_mat := MeshFactory.mat(Color(0.72, 0.72, 0.68), 0.0, 0.8)
	for i in 8:
		MeshFactory.box(root, Vector3(0.8, 0.01, 14), Vector3(-250 + i * 2.2, 0.05, 168), mark_mat, Vector3.ZERO, "Mark")
		MeshFactory.box(root, Vector3(0.8, 0.01, 14), Vector3(250 - i * 2.2, 0.05, 168), mark_mat, Vector3.ZERO, "Mark")

	_build_edge_lights(root)

static func _build_edge_lights(root: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 8
	sphere.rings = 4
	mm.mesh = sphere
	mm.instance_count = 120
	var count := 0
	for i in 27:
		var x := -240.0 + i * 18.5
		for z in [-20.0, 20.0]:
			if count >= 120:
				break
			mm.set_instance_transform(count, Transform3D(Basis(), Vector3(x, 0.22, 168 + z)))
			count += 1
	mm.visible_instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RunwayLights"
	mmi.multimesh = mm
	mmi.material_override = MeshFactory.mat(Color(1.0, 0.86, 0.62), 0.0, 0.4, Color(1.0, 0.72, 0.34), 5.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

	# taxiway blue lights
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.mesh = sphere
	mm2.instance_count = 16
	var c2 := 0
	for i in 8:
		for x in [-12.0, 12.0]:
			mm2.set_instance_transform(c2, Transform3D(Basis(), Vector3(x, 0.22, 102 + i * 9.0)))
			c2 += 1
	mm2.visible_instance_count = c2
	var mmi2 := MultiMeshInstance3D.new()
	mmi2.multimesh = mm2
	mmi2.material_override = MeshFactory.mat(Color(0.35, 0.55, 1.0), 0.0, 0.4, Color(0.25, 0.45, 1.0), 3.0)
	mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi2)

# ---------------------------------------------------------------- buildings
static func _build_buildings(root: Node3D, th: Dictionary) -> void:
	_hangar(root, Vector3(-108, 0, -158), 0.0, th)
	_hangar(root, Vector3(0, 0, -166), 0.0, th)
	_hangar(root, Vector3(108, 0, -158), 0.0, th)
	_control_tower(root, Vector3(158, 0, -96))
	_fuel_farm(root, Vector3(-150, 0, -58), th)

	# warm apron floodlight poles
	for p in [Vector3(-46, 0, 32), Vector3(48, 0, 28), Vector3(-52, 0, -44), Vector3(52, 0, -40)]:
		_floodlight(root, p)

static func _hangar(root: Node3D, pos: Vector3, yaw: float, th: Dictionary) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	g.name = "Hangar"
	root.add_child(g)
	var w := 46.0
	var d := 32.0
	var h := 9.0
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0, h * 0.5, 0), Mats.painted(th["wall"], 0.7, 0.15), Vector3.ZERO, "Walls")
	# shallow gable roof
	var roof_mat := Mats.painted(th["roof"], 0.55, 0.35)
	for side in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(w * 0.56, 0.45, d + 1.2), Vector3(side * w * 0.245, h + 1.5, 0), roof_mat, Vector3(0, 0, side * -0.20), "Roof")
		if bool(th["snow"]):
			MeshFactory.box(g, Vector3(w * 0.56, 0.045, d + 1.3), Vector3(side * w * 0.245, h + 1.73, 0), Mats.snow_cap(), Vector3(0, 0, side * -0.20), "RoofSnow")
	MeshFactory.box(g, Vector3(0.7, 0.5, d + 1.2), Vector3(0, h + 2.72, 0), Mats.steel(), Vector3.ZERO, "Ridge")
	# door
	MeshFactory.box(g, Vector3(w * 0.72, h * 0.78, 0.5), Vector3(0, h * 0.39, d * 0.5 + 0.1), Mats.painted(Color(0.10, 0.11, 0.12), 0.5, 0.55), Vector3.ZERO, "Door")
	for i in 7:
		var x := -w * 0.33 + i * (w * 0.66 / 6.0)
		MeshFactory.box(g, Vector3(0.18, h * 0.76, 0.12), Vector3(x, h * 0.38, d * 0.5 + 0.38), Mats.steel(), Vector3.ZERO, "DoorRib")
	# side windows, warm light
	for i in 4:
		var wx := -9.0 + i * 6.0
		MeshFactory.box(g, Vector3(2.2, 0.7, 0.1), Vector3(wx, h * 0.72, d * 0.5 + 0.42), Mats.warm_window(0.9), Vector3.ZERO, "Window")
	# small roof vent
	MeshFactory.box(g, Vector3(3.0, 1.0, 2.0), Vector3(-w * 0.26, h + 3.1, 0), Mats.steel(), Vector3.ZERO, "Vent")
	# apron light spill
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 2.6
	l.omni_range = 26.0
	l.position = Vector3(0, 6.0, d * 0.5 + 5.0)
	l.shadow_enabled = false
	g.add_child(l)

static func _control_tower(root: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	g.name = "Tower"
	root.add_child(g)
	MeshFactory.box(g, Vector3(9, 15, 9), Vector3(0, 7.5, 0), Mats.dark_building(), Vector3.ZERO, "Base")
	MeshFactory.box(g, Vector3(13, 3.6, 12), Vector3(0, 16.8, 0), Mats.painted(Color(0.09, 0.10, 0.11), 0.45, 0.4), Vector3.ZERO, "Cab")
	MeshFactory.box(g, Vector3(12.4, 2.4, 11.4), Vector3(0, 16.9, 0), MeshFactory.glass(Color(0.35, 0.55, 0.6, 0.5)), Vector3.ZERO, "Glass")
	MeshFactory.box(g, Vector3(13.6, 0.4, 12.6), Vector3(0, 18.8, 0), Mats.steel(), Vector3.ZERO, "Roof")
	MeshFactory.cylinder(g, 0.12, 0.2, 7.0, Vector3(0, 22.5, 0), Mats.steel(), Vector3.ZERO, 8, "Antenna")
	MeshFactory.sphere(g, 0.22, Vector3(0, 26.1, 0), MeshFactory.mat(Color(1, 0.15, 0.1), 0.0, 0.4, Color(1, 0.08, 0.04), 8.0), Vector3.ONE, 8, "Beacon")
	var l := OmniLight3D.new()
	l.light_color = Color(0.9, 0.7, 0.42)
	l.light_energy = 2.2
	l.omni_range = 24.0
	l.position = Vector3(0, 17.0, 0)
	g.add_child(l)

static func _fuel_farm(root: Node3D, pos: Vector3, th: Dictionary) -> void:
	var g := Node3D.new()
	g.position = pos
	g.name = "FuelFarm"
	root.add_child(g)
	var tank_mat := Mats.painted(Color(0.30, 0.31, 0.30), 0.55, 0.55)
	for i in 3:
		var x := -22.0 + i * 22.0
		MeshFactory.cylinder(g, 6.5, 6.5, 8.0, Vector3(x, 4.0, 0), tank_mat, Vector3.ZERO, 24, "Tank")
		MeshFactory.sphere(g, 6.5, Vector3(x, 8.0, 0), tank_mat, Vector3(1, 0.45, 1), 24, "TankDome")
		if bool(th["snow"]):
			MeshFactory.cylinder(g, 6.65, 6.65, 0.5, Vector3(x, 7.9, 0), Mats.snow_cap(), Vector3.ZERO, 24, "TankSnow")
		MeshFactory.cylinder(g, 6.55, 6.55, 1.1, Vector3(x, 2.0, 0), Mats.painted(Color(0.55, 0.42, 0.08), 0.7, 0.2), Vector3.ZERO, 24, "Hazard")
		MeshFactory.cylinder(g, 0.35, 0.35, 6.0, Vector3(x + 4.0, 0.0, 8.0), Mats.steel(), Vector3(0, 0, 0.5), 8, "Pipe")
	# concrete containment
	MeshFactory.box(g, Vector3(74, 0.5, 30), Vector3(0, 0.25, 0), Mats.concrete(), Vector3.ZERO, "Bund")

static func _floodlight(root: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	g.name = "Floodlight"
	root.add_child(g)
	MeshFactory.cylinder(g, 0.18, 0.32, 13.0, Vector3(0, 6.5, 0), Mats.steel(), Vector3.ZERO, 10, "Pole")
	MeshFactory.box(g, Vector3(1.6, 0.7, 0.9), Vector3(0, 13.1, 0), Mats.steel(), Vector3(0, 0.4, 0), "Head")
	MeshFactory.box(g, Vector3(1.2, 0.5, 0.1), Vector3(0, 13.05, -0.5), MeshFactory.mat(Color(1, 0.95, 0.8), 0.0, 0.4, Color(1.0, 0.85, 0.6), 8.0), Vector3(0, 0.4, 0), "Lens")
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.6)
	l.light_energy = 8.0
	l.spot_range = 48.0
	l.spot_angle = 42.0
	l.spot_attenuation = 1.2
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.7
	l.position = Vector3(0, 13.0, 0)
	l.rotation = Vector3(deg_to_rad(-38), 0.4, 0)
	g.add_child(l)

# -------------------------------------------------------------- emplacement
static func _build_emplacement(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Emplacement"
	root.add_child(g)
	MeshFactory.box(g, Vector3(8.0, 0.24, 8.0), Vector3(0, 0.12, 0), Mats.concrete(), Vector3.ZERO, "Pad")
	# sandbag wall with a gap behind the gun
	var bag_mesh := BoxMesh.new()
	bag_mesh.size = Vector3(0.86, 0.28, 0.46)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bag_mesh
	mm.instance_count = 210
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var count := 0
	for layer in 3:
		var radius := 9.5 + layer * 0.05
		var seg := 58
		for i in seg:
			var a := TAU * float(i) / float(seg)
			if absf(angle_difference(a, PI * 0.5)) < 0.34:
				continue
			var p := Vector3(cos(a) * radius, 0.40 + layer * 0.30 + rng.randf_range(-0.02, 0.02), sin(a) * radius)
			var tangent := Vector3(-sin(a), 0, cos(a))
			var basis := Basis.looking_at(tangent, Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
			basis = basis * Basis(Vector3.UP, rng.randf_range(-0.15, 0.15))
			basis = basis.scaled(Vector3(rng.randf_range(0.92, 1.06), 1.0, rng.randf_range(0.9, 1.08)))
			mm.set_instance_transform(count, Transform3D(basis, p))
			var sh := rng.randf_range(0.82, 1.12)
			mm.set_instance_color(count, Color(0.34 * sh, 0.31 * sh, 0.25 * sh))
			count += 1
	mm.visible_instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sandbags"
	mmi.multimesh = mm
	var bag_mat := StandardMaterial3D.new()
	bag_mat.albedo_color = Color(1, 1, 1)
	bag_mat.vertex_color_use_as_albedo = true
	bag_mat.roughness = 0.97
	mmi.material_override = bag_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mmi)

	# ammo crates and loose shell pallets
	var crate_mat := MeshFactory.mat(Color(0.20, 0.23, 0.15), 0.0, 0.85)
	var strap_mat := Mats.steel()
	for i in 9:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(6.2, 8.4)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.45, 0.7), rng.randf_range(0.6, 0.9))
		MeshFactory.box(g, s, pos + Vector3(0, s.y * 0.5 + 0.02, 0), crate_mat, Vector3(0, rng.randf_range(-0.4, 0.4), 0), "Crate")
		MeshFactory.box(g, Vector3(s.x * 0.08, s.y * 1.02, s.z * 1.04), pos + Vector3(0, s.y * 0.5 + 0.02, 0), strap_mat, Vector3.ZERO, "Strap")
	# shell pallet
	MeshFactory.box(g, Vector3(1.5, 0.18, 1.0), Vector3(5.6, 0.12, 3.2), Mats.painted(Color(0.35, 0.34, 0.28), 0.8), Vector3.ZERO, "Pallet")
	for i in 5:
		for j in 4:
			MeshFactory.cylinder(g, 0.055, 0.055, 0.42, Vector3(5.0 + i * 0.12, 0.42, 2.9 + j * 0.14), MeshFactory.mat(Color(0.55, 0.42, 0.16), 0.8, 0.35), Vector3.ZERO, 8, "Shell")
	# work light on the emplacement
	var work := OmniLight3D.new()
	work.light_color = Color(1.0, 0.80, 0.55)
	work.light_energy = 3.0
	work.omni_range = 16.0
	work.position = Vector3(6.0, 4.2, 6.0)
	work.shadow_enabled = false
	g.add_child(work)
	var post := MeshFactory.cylinder(g, 0.06, 0.08, 4.2, Vector3(6.0, 2.1, 6.0), Mats.steel(), Vector3.ZERO, 6, "LightPost")
	MeshFactory.box(g, Vector3(0.4, 0.25, 0.3), Vector3(6.0, 4.25, 6.0), MeshFactory.mat(Color(1, 0.9, 0.7), 0.0, 0.4, Color(1, 0.8, 0.55), 8.0), Vector3.ZERO, "Lamp")

# ------------------------------------------------------------- searchlights
static func _build_searchlights(root: Node3D, out: Dictionary, th: Dictionary) -> void:
	var spots := [Vector3(-38, 0, 30), Vector3(44, 0, 12), Vector3(6, 0, -50), Vector3(-28, 0, -22)]
	var want := int(th.get("searchlights", 4))
	var idx := 0
	for p in spots:
		if idx >= want:
			break
		var sl := _searchlight(root, p, idx)
		out["searchlights"].append(sl)
		idx += 1

static func _searchlight(root: Node3D, pos: Vector3, index: int) -> Node3D:
	var base := Node3D.new()
	base.name = "Searchlight%d" % index
	base.position = pos
	root.add_child(base)
	var steel := Mats.steel()
	# four legs
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(base, 0.09, 0.12, 14.0, Vector3(sx * 0.75, 7.0, sz * 0.75), steel, Vector3.ZERO, 6, "Leg")
	for y in [4.0, 8.0, 12.0]:
		MeshFactory.box(base, Vector3(1.9, 0.12, 0.12), Vector3(0, y, 0.75), steel, Vector3.ZERO, "Brace")
		MeshFactory.box(base, Vector3(0.12, 0.12, 1.9), Vector3(0.75, y, 0), steel, Vector3.ZERO, "Brace")
	MeshFactory.box(base, Vector3(2.4, 0.25, 2.4), Vector3(0, 14.1, 0), Mats.painted(Color(0.13, 0.14, 0.14), 0.6, 0.4), Vector3.ZERO, "Deck")
	MeshFactory.box(base, Vector3(0.9, 0.4, 0.3), Vector3(0.5, 14.3, 0.5), steel, Vector3(0, 0.6, 0), "Rail")

	var yaw := Node3D.new()
	yaw.name = "Yaw"
	yaw.position = Vector3(0, 14.4, 0)
	base.add_child(yaw)
	MeshFactory.box(yaw, Vector3(1.5, 0.7, 1.9), Vector3(0, 0.1, 0), Mats.painted(Color(0.14, 0.15, 0.15), 0.55, 0.5), Vector3.ZERO, "Housing")
	MeshFactory.cylinder(yaw, 0.78, 0.78, 0.25, Vector3(0, 0.1, -1.0), MeshFactory.mat(Color(1, 0.97, 0.88), 0.0, 0.35, Color(1.0, 0.95, 0.82), 6.0), Vector3(PI * 0.5, 0, 0), 24, "Lens")

	var pitch := Node3D.new()
	pitch.name = "Pitch"
	pitch.position = Vector3(0, 0.25, 0)
	yaw.add_child(pitch)
	var spot := SpotLight3D.new()
	spot.light_color = Color(0.85, 0.92, 1.0)
	spot.light_energy = 22.0
	spot.spot_range = 1600.0
	spot.spot_angle = 7.0
	spot.spot_attenuation = 0.6
	spot.spot_angle_attenuation = 1.4
	spot.shadow_enabled = false
	spot.light_volumetric_fog_energy = 8.0
	spot.position = Vector3(0, 0, -1.0)
	pitch.add_child(spot)

	# visible volumetric-looking beam cone
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var cone := CylinderMesh.new()
	cone.top_radius = 20.0
	cone.bottom_radius = 0.5
	cone.height = 1150.0
	cone.radial_segments = 32
	cone.cap_top = false
	cone.cap_bottom = false
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/beam.gdshader")
	cone.material = bm
	beam.mesh = cone
	beam.rotation.x = -PI * 0.5
	beam.position = Vector3(0, 0, -575.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pitch.add_child(beam)
	pitch.rotation.x = deg_to_rad(58)

	var script := load("res://scripts/world/searchlight.gd")
	if script != null:
		base.set_script(script)
		base.set("base_yaw", 0.6 * index - 0.5)
		base.set("sweep", 0.42 + 0.08 * index)
	return base

# ------------------------------------------------------------------- nature
static func _build_trees(root: Node3D, quality: int, th: Dictionary) -> void:
	var veg := String(th["veg"])
	if veg == "none" or veg == "palms":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var n := 240 if quality >= 1 else 140
	var trunk_mesh := CylinderMesh.new()
	var top_mesh := CylinderMesh.new()
	var top2: CylinderMesh = null

	var trunk_mat := Mats.tree_dark()
	var leaf_mat := Mats.tree_dark()
	var top_mat := Mats.snow_cap() if bool(th["snow"]) else Mats.tree_dark()
	var trunk_h := 4.0
	var trunk_y := 2.0
	var top_y := 8.0

	match veg:
		"cypress":
			trunk_mesh.top_radius = 0.14
			trunk_mesh.bottom_radius = 0.24
			trunk_mesh.height = 5.0
			top_mesh.top_radius = 0.0
			top_mesh.bottom_radius = 1.25
			top_mesh.height = 13.0
			top_mesh.radial_segments = 7
			trunk_h = 5.0
			trunk_y = 2.5
			top_y = 7.0
			leaf_mat = Mats.painted(Color(0.055, 0.095, 0.055), 0.95, 0.0)
			top_mat = leaf_mat
		"palms":
			trunk_mesh.top_radius = 0.16
			trunk_mesh.bottom_radius = 0.28
			trunk_mesh.height = 9.0
			top_mesh.top_radius = 0.0
			top_mesh.bottom_radius = 3.2
			top_mesh.height = 2.2
			top_mesh.radial_segments = 7
			trunk_h = 9.0
			trunk_y = 4.5
			top_y = 9.4
			leaf_mat = Mats.painted(Color(0.08, 0.22, 0.09), 0.9, 0.0)
			top_mat = leaf_mat
		"bamboo":
			trunk_mesh.top_radius = 0.07
			trunk_mesh.bottom_radius = 0.10
			trunk_mesh.height = 12.0
			top_mesh.top_radius = 0.0
			top_mesh.bottom_radius = 1.0
			top_mesh.height = 3.2
			top_mesh.radial_segments = 6
			trunk_h = 12.0
			trunk_y = 6.0
			top_y = 12.6
			leaf_mat = Mats.painted(Color(0.12, 0.24, 0.10), 0.9, 0.0)
			top_mat = leaf_mat
		"birch":
			trunk_mesh.top_radius = 0.12
			trunk_mesh.bottom_radius = 0.20
			trunk_mesh.height = 7.0
			top_mesh.top_radius = 0.0
			top_mesh.bottom_radius = 2.0
			top_mesh.height = 6.0
			top_mesh.radial_segments = 7
			trunk_h = 7.0
			trunk_y = 3.5
			top_y = 8.2
			trunk_mat = Mats.painted(Color(0.62, 0.60, 0.55), 0.9, 0.0)
			leaf_mat = Mats.painted(Color(0.13, 0.18, 0.12), 0.95, 0.0)
			top_mat = leaf_mat
		_:
			trunk_mesh.top_radius = 0.18
			trunk_mesh.bottom_radius = 0.32
			trunk_mesh.height = 4.0
			top_mesh.top_radius = 0.0
			top_mesh.bottom_radius = 2.4
			top_mesh.height = 8.0
			top_mesh.radial_segments = 8
			top2 = CylinderMesh.new()
			top2.top_radius = 0.0
			top2.bottom_radius = 1.6
			top2.height = 5.2
			top2.radial_segments = 8
			trunk_h = 4.0
			trunk_y = 2.0
			top_y = 8.0
	trunk_mesh.radial_segments = 6
	top_mesh.rings = 1

	var mm_t := _multimesh(trunk_mesh, n)
	var mm_c := _multimesh(top_mesh, n)
	var mm_c2 := _multimesh(top2, n) if top2 != null else null
	var i := 0
	var max_r := 320.0 if bool(th["water"]) else 640.0
	while i < n:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(150, max_r)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < 290 and p.z > 120 and p.z < 220:
			continue
		if absf(p.x) < 190 and absf(p.z) < 150:
			continue
		var s := rng.randf_range(0.7, 1.6)
		var yaw := rng.randf_range(0, TAU)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s))
		mm_t.set_instance_transform(i, Transform3D(b, p + Vector3(0, trunk_y * s, 0)))
		mm_c.set_instance_transform(i, Transform3D(b, p + Vector3(0, top_y * s, 0)))
		if mm_c2 != null:
			mm_c2.set_instance_transform(i, Transform3D(b, p + Vector3(0, 12.2 * s, 0)))
		i += 1
	var pairs: Array = [[mm_t, trunk_mat], [mm_c, top_mat]]
	if mm_c2 != null:
		pairs.append([mm_c2, top_mat])
	for pair in pairs:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mmi)

static func _multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	return mm

static func _build_near_palms(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var trunk_mat := Mats.painted(Color(0.24, 0.19, 0.13), 0.95, 0.0)
	var leaf_mat := Mats.painted(Color(0.075, 0.20, 0.085), 0.92, 0.0)
	var nut_mat := Mats.painted(Color(0.30, 0.24, 0.10), 0.9, 0.0)
	for i in 26:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(95, 285)
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(pos.x) < 195 and pos.z > 115 and pos.z < 225:
			continue
		if absf(pos.x) < 175 and absf(pos.z) < 140:
			continue
		var g := Node3D.new()
		g.position = pos
		g.rotation.y = rng.randf_range(0, TAU)
		root.add_child(g)
		var h := rng.randf_range(8.5, 13.0)
		var lean := rng.randf_range(-0.10, 0.10)
		MeshFactory.cylinder(g, 0.24, 0.42, h, Vector3(0, h * 0.5, 0), trunk_mat, Vector3(lean, 0, lean * 0.6), 8, "PalmTrunk")
		var top := Vector3(lean * h, h, lean * 0.6 * h)
		for k in 7:
			var ang := TAU * float(k) / 7.0 + rng.randf_range(-0.12, 0.12)
			var droop := -0.55 - rng.randf_range(0.0, 0.25)
			var dir := Vector3(cos(ang), 0, sin(ang))
			var leaf_pos := top + dir * 1.05 + Vector3(0, 0.1, 0)
			MeshFactory.box(g, Vector3(0.26, 0.055, 3.4), leaf_pos, leaf_mat, Vector3(droop, -ang, 0), "PalmFrond")
			MeshFactory.box(g, Vector3(0.18, 0.04, 2.2), leaf_pos + dir * 1.1 + Vector3(0, -0.35, 0), leaf_mat, Vector3(droop - 0.25, -ang, 0), "PalmFrond")
		for k in 3:
			var ca := TAU * float(k) / 3.0
			MeshFactory.sphere(g, 0.16, top + Vector3(cos(ca) * 0.35, -0.25, sin(ca) * 0.35), nut_mat, Vector3.ONE, 8, "Coconut")
	# a few hand-placed palms along the apron edge so the coast reads immediately
	for fp in [Vector3(-160, 0, 280), Vector3(-90, 0, 320), Vector3(160, 0, 280), Vector3(90, 0, 320), Vector3(-220, 0, 250), Vector3(220, 0, 250)]:
		var pg := Node3D.new()
		pg.position = fp
		pg.rotation.y = rng.randf_range(0, TAU)
		root.add_child(pg)
		var ph := rng.randf_range(9.0, 12.5)
		MeshFactory.cylinder(pg, 0.26, 0.44, ph, Vector3(0, ph * 0.5, 0), trunk_mat, Vector3(0.06, 0, 0.03), 8, "PalmTrunk")
		var ptop := Vector3(0.06 * ph, ph, 0.03 * ph)
		for k in 8:
			var ang := TAU * float(k) / 8.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			MeshFactory.box(pg, Vector3(0.28, 0.06, 3.8), ptop + dir * 1.1, leaf_mat, Vector3(-0.62, -ang, 0), "PalmFrond")
			MeshFactory.box(pg, Vector3(0.18, 0.045, 2.4), ptop + dir * 2.0 + Vector3(0, -0.45, 0), leaf_mat, Vector3(-0.9, -ang, 0), "PalmFrond")
		for k in 3:
			var ca := TAU * float(k) / 3.0
			MeshFactory.sphere(pg, 0.18, ptop + Vector3(cos(ca) * 0.4, -0.3, sin(ca) * 0.4), nut_mat, Vector3.ONE, 8, "Coconut")

static func _build_hills(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var ground_col: Color = th["ground"]
	var c := ground_col.darkened(0.55)
	if bool(th["snow"]):
		c = Color(0.045, 0.055, 0.070)
	else:
		c = c.lerp(Color(0.32, 0.38, 0.42), 0.35 + 0.35 * float(th.get("daylight", 0.0)))
	var mat := Mats.ground_material(c, 0.98, 0.55, String(th.get("ground_tex", "")))
	for i in 18:
		var a := TAU * float(i) / 18.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(2300, 3800)
		var p := Vector3(cos(a) * r, -50, sin(a) * r)
		MeshFactory.sphere(root, 1.0, p, mat, Vector3(rng.randf_range(900, 1600), rng.randf_range(150, 330), rng.randf_range(650, 1100)), 16, "Hill")

static func _build_landmark(root: Node3D, th: Dictionary) -> void:
	match String(th["landmark"]):
		"pyramids":
			var sand := MeshFactory.mat(Color(0.46, 0.34, 0.19), 0.0, 0.96)
			var specs := [[Vector3(820, -18, -980), 250.0, 190.0], [Vector3(1180, -18, -840), 195.0, 150.0], [Vector3(560, -18, -1240), 150.0, 115.0]]
			for spec in specs:
				var py := CylinderMesh.new()
				py.top_radius = 0.0
				py.bottom_radius = float(spec[1])
				py.height = float(spec[2])
				py.radial_segments = 4
				py.rings = 1
				var mi := MeshInstance3D.new()
				mi.mesh = py
				mi.material_override = sand
				mi.position = spec[0] + Vector3(0, float(spec[2]) * 0.5, 0)
				mi.rotation.y = PI * 0.25
				root.add_child(mi)
		"village":
			var gv := Node3D.new()
			gv.position = Vector3(-230, 0, 300)
			root.add_child(gv)
			var white := Mats.painted(Color(0.80, 0.77, 0.68), 0.9, 0.0)
			var tile := Mats.painted(Color(0.48, 0.22, 0.14), 0.85, 0.0)
			for k in 6:
				var hx := -22.0 + float(k % 3) * 22.0
				var hz := -12.0 + float(k / 3) * 24.0
				var hh := 6.0 + float(k % 2) * 2.0
				MeshFactory.box(gv, Vector3(13, hh, 10), Vector3(hx, hh * 0.5, hz), white, Vector3.ZERO, "House")
				MeshFactory.box(gv, Vector3(14, 0.5, 11), Vector3(hx, hh + 0.3, hz), tile, Vector3(0, 0, 0.16), "Roof")
				MeshFactory.box(gv, Vector3(1.4, 1.0, 0.1), Vector3(hx, hh * 0.55, hz + 5.05), Mats.warm_window(1.2), Vector3.ZERO, "Window")
			MeshFactory.cylinder(gv, 2.2, 2.6, 16.0, Vector3(34, 8.0, 0), white, Vector3.ZERO, 8, "ChurchTower")
			MeshFactory.sphere(gv, 2.5, Vector3(34, 16.2, 0), tile, Vector3(1, 0.7, 1), 8, "ChurchDome")
		"radar":
			var gr := Node3D.new()
			gr.position = Vector3(-230, 0, 300)
			root.add_child(gr)
			var steel := Mats.steel()
			for lx in [-2.0, 2.0]:
				for lz in [-2.0, 2.0]:
					MeshFactory.cylinder(gr, 0.12, 0.18, 18.0, Vector3(lx, 9.0, lz), steel, Vector3.ZERO, 6, "Leg")
			MeshFactory.box(gr, Vector3(5.2, 0.3, 5.2), Vector3(0, 18.0, 0), steel, Vector3.ZERO, "Deck")
			var dish := MeshFactory.sphere(gr, 3.2, Vector3(0, 21.0, 0), Mats.painted(Color(0.55, 0.57, 0.58), 0.6, 0.4), Vector3(1.0, 0.28, 1.0), 18, "Dish")
			dish.rotation.x = -0.55
			MeshFactory.cylinder(gr, 0.25, 0.25, 2.0, Vector3(0, 19.8, 0), steel, Vector3.ZERO, 8, "Mast")
			MeshFactory.sphere(gr, 0.30, Vector3(0, 23.0, 0), MeshFactory.mat(Color(1, 0.12, 0.08), 0.0, 0.4, Color(1.0, 0.08, 0.04), 7.0), Vector3.ONE, 8, "Beacon")
		"torii":
			var red := Mats.painted(Color(0.55, 0.10, 0.07), 0.7, 0.1)
			var g := Node3D.new()
			g.position = Vector3(0, 0, 330)
			root.add_child(g)
			for x in [-17.0, 17.0]:
				MeshFactory.cylinder(g, 1.0, 1.35, 18.0, Vector3(x, 9.0, 0), red, Vector3.ZERO, 10, "Pillar")
			MeshFactory.box(g, Vector3(46, 1.3, 2.2), Vector3(0, 18.6, 0), red, Vector3.ZERO, "TopBeam")
			MeshFactory.box(g, Vector3(38, 0.9, 1.6), Vector3(0, 15.2, 0), red, Vector3.ZERO, "Beam")
			MeshFactory.box(g, Vector3(4.0, 2.6, 1.0), Vector3(0, 19.7, 0), red, Vector3.ZERO, "Plaque")
			var wood2 := Mats.painted(Color(0.20, 0.13, 0.09), 0.9, 0.0)
			MeshFactory.box(g, Vector3(18, 8, 14), Vector3(0, 4.0, 44), wood2, Vector3.ZERO, "Shrine")
			var sroof := CylinderMesh.new()
			sroof.top_radius = 0.0
			sroof.bottom_radius = 14.0
			sroof.height = 5.0
			sroof.radial_segments = 4
			var smi := MeshInstance3D.new()
			smi.mesh = sroof
			smi.material_override = Mats.painted(Color(0.10, 0.10, 0.09), 0.8, 0.2)
			smi.position = Vector3(0, 10.5, 44)
			smi.rotation.y = PI * 0.25
			g.add_child(smi)
			for lx in [-7.0, 7.0]:
				MeshFactory.box(g, Vector3(0.6, 3.0, 0.6), Vector3(lx, 1.5, 34), red, Vector3.ZERO, "LanternPost")
				MeshFactory.box(g, Vector3(1.2, 1.0, 1.2), Vector3(lx, 3.2, 34), MeshFactory.mat(Color(1, 0.8, 0.5), 0.0, 0.4, Color(1.0, 0.65, 0.3), 5.0), Vector3.ZERO, "Lantern")
		"windmill":
			var g2 := Node3D.new()
			g2.position = Vector3(150, 0, 300)
			root.add_child(g2)
			MeshFactory.cylinder(g2, 2.2, 3.6, 16.0, Vector3(0, 8.0, 0), Mats.painted(Color(0.55, 0.50, 0.40), 0.9, 0.0), Vector3.ZERO, 12, "Tower")
			var hub := Vector3(0, 16.0, 0)
			for k in 4:
				var ang := k * PI * 0.5
				var dir := Vector3(cos(ang), sin(ang), 0)
				MeshFactory.box(g2, Vector3(0.7, 9.0, 0.22), hub + dir * 4.5, Mats.painted(Color(0.70, 0.66, 0.55), 0.9, 0.0), Vector3(0, 0, ang), "Blade")
			MeshFactory.cylinder(g2, 1.0, 1.0, 1.2, hub, Mats.steel(), Vector3(PI * 0.5, 0, 0), 10, "Hub")
			var barn := Mats.painted(Color(0.42, 0.12, 0.09), 0.9, 0.0)
			MeshFactory.box(g2, Vector3(16, 7, 11), Vector3(-30, 3.5, 22), barn, Vector3.ZERO, "Barn")
			MeshFactory.box(g2, Vector3(17, 0.5, 12), Vector3(-30, 7.4, 22), Mats.painted(Color(0.16, 0.14, 0.12), 0.9, 0.0), Vector3(0, 0, 0.12), "BarnRoof")
			MeshFactory.cylinder(g2, 2.4, 2.6, 12.0, Vector3(30, 6.0, 18), Mats.painted(Color(0.55, 0.52, 0.44), 0.9, 0.0), Vector3.ZERO, 12, "Silo")
			MeshFactory.sphere(g2, 2.6, Vector3(30, 12.2, 18), Mats.steel(), Vector3(1, 0.6, 1), 12, "SiloCap")
		"pagoda":
			var g3 := Node3D.new()
			g3.position = Vector3(-150, 0, 340)
			root.add_child(g3)
			var wood := Mats.painted(Color(0.30, 0.12, 0.08), 0.85, 0.05)
			var roof := Mats.painted(Color(0.10, 0.10, 0.09), 0.8, 0.2)
			for tier in 3:
				var y := 2.0 + tier * 7.0
				var w := 18.0 - tier * 4.0
				MeshFactory.box(g3, Vector3(w, 5.0, w), Vector3(0, y, 0), wood, Vector3.ZERO, "Tier")
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = w * 0.78
				cone.height = 3.2
				cone.radial_segments = 4
				var mi := MeshInstance3D.new()
				mi.mesh = cone
				mi.material_override = roof
				mi.position = Vector3(0, y + 4.0, 0)
				mi.rotation.y = PI * 0.25
				g3.add_child(mi)
		"christmas":
			var g4 := Node3D.new()
			g4.position = Vector3(90, 0, 250)
			root.add_child(g4)
			var tree := CylinderMesh.new()
			tree.top_radius = 0.0
			tree.bottom_radius = 8.0
			tree.height = 20.0
			tree.radial_segments = 10
			var mi2 := MeshInstance3D.new()
			mi2.mesh = tree
			mi2.material_override = Mats.painted(Color(0.045, 0.14, 0.065), 0.95, 0.0)
			mi2.position = Vector3(0, 10.0, 0)
			g4.add_child(mi2)
			MeshFactory.sphere(g4, 1.0, Vector3(0, 20.6, 0), MeshFactory.mat(Color(1, 0.85, 0.35), 0.0, 0.3, Color(1.0, 0.8, 0.3), 16.0), Vector3.ONE, 12, "Star")
			var tree_light := OmniLight3D.new()
			tree_light.light_color = Color(1.0, 0.72, 0.38)
			tree_light.light_energy = 7.0
			tree_light.omni_range = 38.0
			tree_light.position = Vector3(0, 9.0, 0)
			g4.add_child(tree_light)
			var rng2 := RandomNumberGenerator.new()
			rng2.seed = 88
			for k in 34:
				var a := rng2.randf_range(0, TAU)
				var h := rng2.randf_range(2.0, 18.0)
				var rad := (1.0 - h / 20.0) * 8.0 + 0.3
				MeshFactory.sphere(g4, 0.30, Vector3(cos(a) * rad, h, sin(a) * rad), MeshFactory.mat(Color(1, 0.5, 0.25), 0.0, 0.4, Color(1.0, 0.45, 0.2), 12.0), Vector3.ONE, 8, "Light")
			var cabin := Mats.painted(Color(0.30, 0.17, 0.11), 0.9, 0.0)
			var snowroof := Mats.snow_cap()
			for k in 4:
				var cx := -26.0 + float(k % 2) * 56.0
				var cz := 34.0 + float(k / 2) * 28.0
				MeshFactory.box(g4, Vector3(10, 5, 8), Vector3(cx, 2.5, cz), cabin, Vector3.ZERO, "Cabin")
				MeshFactory.box(g4, Vector3(11, 0.35, 9), Vector3(cx, 5.2, cz), snowroof, Vector3(0, 0, 0.18), "CabinSnow")
				MeshFactory.box(g4, Vector3(1.2, 1.0, 0.1), Vector3(cx, 2.6, cz + 4.05), Mats.warm_window(1.4), Vector3.ZERO, "CabinWindow")
		"volcano":
			var g5 := Node3D.new()
			g5.position = Vector3(900, -20, -1200)
			root.add_child(g5)
			var cone := CylinderMesh.new()
			cone.top_radius = 120.0
			cone.bottom_radius = 620.0
			cone.height = 330.0
			cone.radial_segments = 18
			var mi3 := MeshInstance3D.new()
			mi3.mesh = cone
			mi3.material_override = MeshFactory.mat(Color(0.08, 0.09, 0.08), 0.0, 0.98)
			mi3.position = Vector3(0, 165, 0)
			g5.add_child(mi3)
			MeshFactory.sphere(g5, 70.0, Vector3(0, 330, 0), MeshFactory.mat(Color(1, 0.25, 0.08), 0.0, 0.7, Color(1.0, 0.18, 0.05), 2.5), Vector3(1.0, 0.25, 1.0), 18, "Crater")

static func _build_vehicles(root: Node3D) -> void:
	for spec in [[Vector3(-112, 0, -70), 0.3], [Vector3(112, 0, -76), -0.2]]:
		var g := Node3D.new()
		g.position = spec[0]
		g.rotation.y = spec[1]
		g.name = "Truck"
		root.add_child(g)
		var body := Mats.painted(Color(0.19, 0.21, 0.16), 0.7, 0.3)
		MeshFactory.box(g, Vector3(2.4, 2.0, 2.2), Vector3(0, 1.5, -2.2), body, Vector3.ZERO, "Cab")
		MeshFactory.box(g, Vector3(2.5, 2.6, 4.2), Vector3(0, 1.9, 1.2), body, Vector3.ZERO, "Bed")
		MeshFactory.box(g, Vector3(2.3, 0.7, 4.0), Vector3(0, 3.4, 1.2), Mats.canvas(), Vector3.ZERO, "Canvas")
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.55
		wheel.bottom_radius = 0.55
		wheel.height = 0.4
		wheel.radial_segments = 12
		for wx in [-1.15, 1.15]:
			for wz in [-2.8, 0.4, 2.0]:
				MeshFactory.mesh(g, wheel, MeshFactory.mat(Color(0.04, 0.04, 0.04), 0.0, 0.9), Vector3(wx, 0.55, wz), Vector3(0, 0, PI * 0.5), Vector3.ONE, "Wheel")
		MeshFactory.box(g, Vector3(0.5, 0.2, 0.1), Vector3(-0.75, 1.3, -3.32), MeshFactory.mat(Color(1, 0.9, 0.7), 0, 0.3, Color(1, 0.85, 0.6), 4.0), Vector3.ZERO, "Headlight")

# --------------------------------------------------------------------- snow
static func _build_snow(root: Node3D, quality: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Snow"
	p.amount = 6500 if quality >= 2 else (3200 if quality == 1 else 1500)
	p.lifetime = 18.0
	p.preprocess = 18.0
	p.local_coords = false
	p.fixed_fps = 60
	p.visibility_aabb = AABB(Vector3(-140, -60, -140), Vector3(280, 200, 280))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(65, 30, 65)
	pm.direction = Vector3(0.18, -1.0, 0.12)
	pm.spread = 18.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.8
	pm.gravity = Vector3(0.5, -1.2, 0.2)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.12
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshFactory.tex("res://textures/snowflake.png")
	mat.albedo_color = Color(0.9, 0.94, 1.0, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	return p
