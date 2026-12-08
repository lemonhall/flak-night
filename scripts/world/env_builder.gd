class_name EnvBuilder
extends RefCounted
## Builds the night airfield: sky, lighting, terrain, buildings, props, snow.

const MOON_DIR := Vector3(0.33, 0.44, -0.83)

static func create_environment(quality: int, menu := false) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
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
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color(0.58, 0.65, 0.80)
	env.volumetric_fog_emission = Color(0.006, 0.010, 0.018)
	env.volumetric_fog_emission_energy = 0.4
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_gi_inject = 0.4
	env.volumetric_fog_sky_affect = 0.25

	env.fog_enabled = true
	env.fog_light_color = Color(0.032, 0.045, 0.075)
	env.fog_light_energy = 0.55
	env.fog_density = 0.00016
	env.fog_sky_affect = 0.22
	env.fog_aerial_perspective = 0.15
	env.fog_height = 2.0
	env.fog_height_density = 0.012

	we.environment = env
	return we

static func create_moon() -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.name = "Moonlight"
	l.light_color = Color(0.62, 0.73, 1.0)
	l.light_energy = 1.3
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
	l.transform = Transform3D(Basis.looking_at(-MOON_DIR, Vector3.UP), Vector3(0, 60, 0))
	return l

static func build_airfield(root: Node3D, quality: int) -> Dictionary:
	var out := {"searchlights": [], "snow": null}
	_build_ground(root)
	_build_runway(root)
	_build_buildings(root)
	_build_emplacement(root)
	_build_searchlights(root, out)
	_build_trees(root, quality)
	_build_hills(root)
	_build_vehicles(root)
	out["snow"] = _build_snow(root, quality)
	return out

# ------------------------------------------------------------------ terrain
static func _build_ground(root: Node3D) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "SnowField"
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	ground.mesh = pm
	ground.material_override = Mats.snow_ground()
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

static func _build_runway(root: Node3D) -> void:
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
static func _build_buildings(root: Node3D) -> void:
	_hangar(root, Vector3(-108, 0, -158), 0.0)
	_hangar(root, Vector3(0, 0, -166), 0.0)
	_hangar(root, Vector3(108, 0, -158), 0.0)
	_control_tower(root, Vector3(158, 0, -96))
	_fuel_farm(root, Vector3(-150, 0, -58))

	# warm apron floodlight poles
	for p in [Vector3(-46, 0, 32), Vector3(48, 0, 28), Vector3(-52, 0, -44), Vector3(52, 0, -40)]:
		_floodlight(root, p)

static func _hangar(root: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	g.name = "Hangar"
	root.add_child(g)
	var w := 46.0
	var d := 32.0
	var h := 9.0
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0, h * 0.5, 0), Mats.dark_building(), Vector3.ZERO, "Walls")
	# shallow gable roof
	var roof_mat := MeshFactory.mat(Color(0.075, 0.080, 0.085), 0.1, 0.9)
	for side in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(w * 0.56, 0.45, d + 1.2), Vector3(side * w * 0.245, h + 1.5, 0), roof_mat, Vector3(0, 0, side * -0.20), "Roof")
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

static func _fuel_farm(root: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	g.name = "FuelFarm"
	root.add_child(g)
	var tank_mat := Mats.painted(Color(0.30, 0.31, 0.30), 0.55, 0.55)
	for i in 3:
		var x := -22.0 + i * 22.0
		MeshFactory.cylinder(g, 6.5, 6.5, 8.0, Vector3(x, 4.0, 0), tank_mat, Vector3.ZERO, 24, "Tank")
		MeshFactory.sphere(g, 6.5, Vector3(x, 8.0, 0), tank_mat, Vector3(1, 0.45, 1), 24, "TankDome")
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
static func _build_searchlights(root: Node3D, out: Dictionary) -> void:
	var spots := [Vector3(-38, 0, 30), Vector3(44, 0, 12), Vector3(6, 0, -50), Vector3(-28, 0, -22)]
	var idx := 0
	for p in spots:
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
static func _build_trees(root: Node3D, quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var n := 240 if quality >= 1 else 140
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 4.0
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.0
	cone_mesh.bottom_radius = 2.4
	cone_mesh.height = 8.0
	cone_mesh.radial_segments = 8
	cone_mesh.rings = 1
	var cone2 := CylinderMesh.new()
	cone2.top_radius = 0.0
	cone2.bottom_radius = 1.6
	cone2.height = 5.2
	cone2.radial_segments = 8

	var mm_t := _multimesh(trunk_mesh, n)
	var mm_c := _multimesh(cone_mesh, n)
	var mm_c2 := _multimesh(cone2, n)
	var i := 0
	while i < n:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(210, 640)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		# keep the runway clear
		if absf(p.x) < 290 and p.z > 120 and p.z < 220:
			continue
		if absf(p.x) < 190 and absf(p.z) < 150:
			continue
		var s := rng.randf_range(0.7, 1.6)
		var yaw := rng.randf_range(0, TAU)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s))
		mm_t.set_instance_transform(i, Transform3D(b, p + Vector3(0, 2.0 * s, 0)))
		mm_c.set_instance_transform(i, Transform3D(b, p + Vector3(0, 8.0 * s, 0)))
		mm_c2.set_instance_transform(i, Transform3D(b, p + Vector3(0, 12.2 * s, 0)))
		i += 1
	for pair in [[mm_t, Mats.tree_dark()], [mm_c, Mats.tree_dark()], [mm_c2, Mats.snow_cap()]]:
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

static func _build_hills(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var mat := MeshFactory.mat(Color(0.030, 0.036, 0.044), 0.0, 0.98)
	for i in 14:
		var a := TAU * float(i) / 14.0 + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(3300, 4300)
		var p := Vector3(cos(a) * r, -25, sin(a) * r)
		MeshFactory.sphere(root, 1.0, p, mat, Vector3(rng.randf_range(900, 1500), rng.randf_range(35, 85), rng.randf_range(650, 1000)), 16, "Hill")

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
