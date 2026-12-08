extends RefCounted
## MAP 06 — GREAT PLAINS / 大平原.
##
## A bright, wide, sparse wartime strip dropped into the middle of the North
## American plains. EnvBuilder lays the airfield itself (terrain, apron, runway,
## hangars, tower, fuel farm, emplacement, searchlights) and then calls
## decorate(). This module dresses the empty land around that so the horizon
## reads at 200-800 m instead of ending at the apron edge:
##
##   * banded buttes on the skyline, hazed into the west and north
##   * a grain-elevator town edge east of the runway: silos, headhouse, bin, siding
##   * a riveted steel water tower over the east apron
##   * a red gambrel-roofed barn, tractor, windmill and stock tank west of the road
##   * a two-track dirt road entering from the west, with a sagging utility line
##   * split-rail fences and a farm gate, a dry wash, cottonwood windbreaks
##   * stubble and wheat fields, dry-grass clumps, apron-edge clutter
##
## Everything is procedural; only the shared textures are loaded.

# --------------------------------------------------------------------- theme

static func patch() -> Dictionary:
	return {
		"name": "大平原",
		"sky_top": Color(0.118, 0.290, 0.615),
		"sky_horizon": Color(0.760, 0.700, 0.575),
		"star": 0.0,
		"cloud": 0.30,
		"sun_dir": Vector3(-0.58, 0.36, -0.72),
		"sun_color": Color(1.000, 0.898, 0.742),
		"sun_energy": 3.40,
		"fog_color": Color(0.680, 0.640, 0.545),
		"fog_density": 0.00011,
		"ambient": 2.05,
		"daylight": 1.0,
		"ground": Color(0.415, 0.360, 0.212),
		"ground_rough": 0.97,
		"ground_tex": "res://textures/dry_grass_albedo.png",
		"veg": "none",
		"snow": false,
		"water": false,
		"searchlights": 0,
		"wall": Color(0.455, 0.450, 0.400),
		"roof": Color(0.395, 0.345, 0.285),
		"landmark": "none",
	}

# ------------------------------------------------------------------ decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606
	var daylight: float = clampf(float(th.get("daylight", 1.0)), 0.0, 1.0)
	var gloom: float = clampf(1.0 - daylight * 0.85, 0.0, 1.0)

	_fields(root)
	_dirt_road(root)
	_dry_wash(root, rng)
	_grass(root, rng)
	_fences(root, rng)
	_barn(root, gloom)
	_tractor(root, Vector3(-269.0, 0.0, 112.0), 0.62)
	_windmill(root, gloom)
	_water_tower(root, gloom)
	_grain_elevator(root, gloom)
	_utility_line(root)
	_distant_town(root)
	_cottonwoods(root, rng)
	_dead_tree(root, Vector3(-248.0, 0.0, 208.0), 0.42)
	_foreground(root, gloom, rng)
	_buttes(root)
	_dust_haze(root)

# -------------------------------------------------------------------- ground

static func _fields(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Fields"
	root.add_child(g)
	var tex := "res://textures/dry_grass_albedo.png"
	# cut stubble west of the road
	_field(g, Vector3(-570.0, 0.0, 40.0), Vector2(240.0, 320.0), 0.05, Color(0.470, 0.402, 0.232), tex)
	# standing wheat, warmer
	_field(g, Vector3(-545.0, 0.0, -290.0), Vector2(260.0, 300.0), -0.03, Color(0.565, 0.472, 0.266), tex)
	# east hay ground, north hay ground
	_field(g, Vector3(390.0, 0.0, 300.0), Vector2(260.0, 220.0), 0.08, Color(0.505, 0.436, 0.250), tex)
	_field(g, Vector3(420.0, 0.0, -70.0), Vector2(280.0, 250.0), -0.06, Color(0.430, 0.404, 0.238), tex)
	_field(g, Vector3(0.0, 0.0, 430.0), Vector2(460.0, 210.0), 0.0, Color(0.520, 0.448, 0.258), tex)
	# mown verge past the runway so the strip does not end on a hard line
	_field(g, Vector3(-96.0, 0.0, 296.0), Vector2(190.0, 70.0), 0.0, Color(0.418, 0.392, 0.244), tex)

static func _field(parent: Node3D, centre: Vector3, size: Vector2, yaw: float, colour: Color, tex: String) -> void:
	var pm := PlaneMesh.new()
	pm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = Mats.ground_material(colour, 0.985, 0.45, tex)
	mi.position = centre + Vector3(0.0, 0.014, 0.0)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _road_points() -> Array:
	return [
		Vector3(-430.0, 0.0, 250.0),
		Vector3(-360.0, 0.0, 196.0),
		Vector3(-300.0, 0.0, 150.0),
		Vector3(-252.0, 0.0, 100.0),
		Vector3(-226.0, 0.0, 40.0),
		Vector3(-220.0, 0.0, -30.0),
		Vector3(-236.0, 0.0, -110.0),
		Vector3(-280.0, 0.0, -180.0),
		Vector3(-344.0, 0.0, -238.0),
	]

static func _dirt_road(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "DirtRoad"
	root.add_child(g)
	var pts := _road_points()
	var bed := Mats.ground_material(Color(0.556, 0.496, 0.378), 0.99, 0.35, "res://textures/sand_albedo.png")
	var crown := Mats.ground_material(Color(0.492, 0.446, 0.320), 1.0, 0.35, "res://textures/dry_grass_albedo.png")
	var rut := Mats.ground_material(Color(0.386, 0.344, 0.264), 1.0, 0.35, "res://textures/sand_albedo.png")
	_ribbon(g, pts, 4.3, 0.0, 0.026, bed, "RoadBed")
	_ribbon(g, pts, 1.5, 0.0, 0.030, crown, "RoadCrown")
	_ribbon(g, pts, 0.60, -1.62, 0.033, rut, "RutL")
	_ribbon(g, pts, 0.60, 1.62, 0.033, rut, "RutR")
	# drifted sand at the shoulder
	var rng := RandomNumberGenerator.new()
	rng.seed = 611
	var dust := MeshFactory.mat(Color(0.560, 0.500, 0.382), 0.0, 1.0)
	for i in 26:
		var a: Vector3 = pts[i % (pts.size() - 1)]
		var b: Vector3 = pts[i % (pts.size() - 1) + 1]
		var t := rng.randf_range(0.1, 0.9)
		var p := a.lerp(b, t)
		var side := 4.4 if (i % 2 == 0) else -4.4
		MeshFactory.sphere(g, 1.0, p + Vector3(side, 0.02, 0.0), dust,
			Vector3(rng.randf_range(1.4, 3.4), 0.12, rng.randf_range(0.7, 1.6)), 8, "Shoulder")

static func _dry_wash(root: Node3D, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "DryWash"
	root.add_child(g)
	var pts: Array = [
		Vector3(-292.0, 0.0, 214.0),
		Vector3(-356.0, 0.0, 254.0),
		Vector3(-452.0, 0.0, 264.0),
		Vector3(-558.0, 0.0, 246.0),
		Vector3(-664.0, 0.0, 272.0),
		Vector3(-790.0, 0.0, 300.0),
	]
	var sand := Mats.ground_material(Color(0.610, 0.548, 0.424), 1.0, 0.35, "res://textures/sand_albedo.png")
	var bank := Mats.ground_material(Color(0.436, 0.386, 0.278), 1.0, 0.5, "res://textures/rock_albedo.png")
	_ribbon(g, pts, 5.4, 0.0, 0.012, bank, "WashBank")
	_ribbon(g, pts, 3.9, 0.0, 0.016, sand, "WashBed")
	var stone := MeshFactory.mat(Color(0.430, 0.396, 0.340), 0.0, 0.96)
	var stone_dark := MeshFactory.mat(Color(0.300, 0.282, 0.248), 0.0, 0.97)
	for i in 22:
		var idx := rng.randi_range(0, pts.size() - 2)
		var a: Vector3 = pts[idx]
		var b: Vector3 = pts[idx + 1]
		var p := a.lerp(b, rng.randf_range(0.0, 1.0))
		var lateral := rng.randf_range(-6.2, 6.2)
		p += Vector3(lateral, 0.0, rng.randf_range(-2.0, 2.0))
		var s := rng.randf_range(0.35, 1.35)
		MeshFactory.sphere(g, 1.0, p + Vector3(0.0, s * 0.22, 0.0), stone if i % 3 != 0 else stone_dark,
			Vector3(s * 1.5, s * 0.55, s * 1.1), 8, "WashStone")

# --------------------------------------------------------------------- grass

static func _grass(root: Node3D, rng: RandomNumberGenerator) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.34
	blade.height = 1.0
	blade.radial_segments = 5
	blade.rings = 1

	var count := 880
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = count

	var placed := 0
	var guard := 0
	while placed < count and guard < count * 14:
		guard += 1
		var p := Vector3.ZERO
		if rng.randf() < 0.55:
			# inside one of the crop rectangles
			var pick := rng.randi_range(0, 4)
			match pick:
				0: p = Vector3(rng.randf_range(-680.0, -460.0), 0.0, rng.randf_range(-110.0, 190.0))
				1: p = Vector3(rng.randf_range(-670.0, -420.0), 0.0, rng.randf_range(-430.0, -150.0))
				2: p = Vector3(rng.randf_range(270.0, 510.0), 0.0, rng.randf_range(195.0, 400.0))
				3: p = Vector3(rng.randf_range(290.0, 550.0), 0.0, rng.randf_range(-185.0, 55.0))
				_: p = Vector3(rng.randf_range(-220.0, 220.0), 0.0, rng.randf_range(330.0, 530.0))
		else:
			var a := rng.randf_range(0.0, TAU)
			var r := 160.0 + sqrt(rng.randf_range(0.0, 1.0)) * 380.0
			p = Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) < 172.0 and absf(p.z) < 132.0:
			continue
		if absf(p.x) < 272.0 and absf(p.z - 168.0) < 27.0:
			continue
		if _road_clearance(p) < 7.0:
			continue
		var s := rng.randf_range(0.55, 1.55)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.14, 0.14))
		basis = basis.scaled(Vector3(rng.randf_range(0.8, 1.3), s, rng.randf_range(0.8, 1.3)))
		mm.set_instance_transform(placed, Transform3D(basis, p + Vector3(0.0, s * 0.5, 0.0)))
		var warm := rng.randf_range(0.0, 1.0)
		var col := Color(0.610, 0.532, 0.320).lerp(Color(0.452, 0.492, 0.276), warm * 0.55)
		var sh := rng.randf_range(0.78, 1.16)
		mm.set_instance_color(placed, Color(col.r * sh, col.g * sh, col.b * sh))
		placed += 1
	mm.visible_instance_count = placed

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.98
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DryGrass"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

# -------------------------------------------------------------------- fences

static func _fences(root: Node3D, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "SplitRail"
	root.add_child(g)
	_fence_run(g, Vector3(-196.0, 0.0, -120.0), Vector3(-196.0, 0.0, 22.0), 4.4, rng)
	_fence_run(g, Vector3(-196.0, 0.0, 30.0), Vector3(-196.0, 0.0, 92.0), 4.4, rng)
	_fence_run(g, Vector3(-198.0, 0.0, 96.0), Vector3(-240.0, 0.0, 96.0), 4.4, rng)
	_fence_run(g, Vector3(-330.0, 0.0, 64.0), Vector3(-330.0, 0.0, 168.0), 4.6, rng)
	_gate(g, Vector3(-196.0, 0.0, 22.0))

static func _fence_run(parent: Node3D, a: Vector3, b: Vector3, spacing: float, rng: RandomNumberGenerator) -> void:
	var span := b - a
	span.y = 0.0
	var length := span.length()
	if length < spacing * 1.2:
		return
	var dir := span / length
	var yaw := atan2(dir.x, dir.z)
	var bays := maxi(1, int(round(length / spacing)))
	var step := length / float(bays)
	var posts := bays + 1

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.16, 1.58, 0.16)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.11, 0.16, step)

	var mm_p := MultiMesh.new()
	mm_p.transform_format = MultiMesh.TRANSFORM_3D
	mm_p.use_colors = true
	mm_p.mesh = post_mesh
	mm_p.instance_count = posts
	var mm_r := MultiMesh.new()
	mm_r.transform_format = MultiMesh.TRANSFORM_3D
	mm_r.use_colors = true
	mm_r.mesh = rail_mesh
	mm_r.instance_count = bays * 3

	for i in posts:
		var p := a + dir * (step * float(i))
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.055, 0.055))
		mm_p.set_instance_transform(i, Transform3D(basis, p + Vector3(0.0, 0.72, 0.0)))
		var sh := rng.randf_range(0.80, 1.10)
		mm_p.set_instance_color(i, Color(0.402 * sh, 0.336 * sh, 0.258 * sh))

	var ri := 0
	for i in bays:
		var mid := a + dir * (step * (float(i) + 0.5))
		for k in 3:
			var y := 0.52 + float(k) * 0.40 + rng.randf_range(-0.035, 0.035)
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.028, 0.028))
			mm_r.set_instance_transform(ri, Transform3D(basis, mid + Vector3(0.0, y, 0.0)))
			var sh2 := rng.randf_range(0.78, 1.12)
			mm_r.set_instance_color(ri, Color(0.444 * sh2, 0.376 * sh2, 0.288 * sh2))
			ri += 1

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96

	var mi_p := MultiMeshInstance3D.new()
	mi_p.name = "FencePosts"
	mi_p.multimesh = mm_p
	mi_p.material_override = mat
	parent.add_child(mi_p)
	var mi_r := MultiMeshInstance3D.new()
	mi_r.name = "FenceRails"
	mi_r.multimesh = mm_r
	mi_r.material_override = mat
	parent.add_child(mi_r)

static func _gate(parent: Node3D, hinge: Vector3) -> void:
	var g := Node3D.new()
	g.name = "FarmGate"
	g.position = hinge
	parent.add_child(g)
	var wood := Mats.painted(Color(0.352, 0.290, 0.212), 0.95, 0.0)
	var wood_dark := Mats.painted(Color(0.238, 0.196, 0.148), 0.96, 0.0)
	var steel := Mats.steel()

	for sz in [0.0, 8.0]:
		MeshFactory.box(g, Vector3(0.26, 2.10, 0.26), Vector3(0.0, 1.05, sz), wood_dark, Vector3.ZERO, "GatePost")
		MeshFactory.box(g, Vector3(0.34, 0.16, 0.34), Vector3(0.0, 2.16, sz), steel, Vector3.ZERO, "GateCap")

	var leaf := Node3D.new()
	leaf.name = "GateLeaf"
	leaf.position = Vector3(0.0, 0.0, 0.45)
	leaf.rotation.y = 1.02
	g.add_child(leaf)
	for k in 5:
		MeshFactory.box(leaf, Vector3(0.09, 0.13, 6.20), Vector3(0.0, 0.55 + float(k) * 0.30, 3.10), wood, Vector3.ZERO, "GateRail")
	for sz in [0.30, 6.05]:
		MeshFactory.box(leaf, Vector3(0.11, 1.60, 0.13), Vector3(0.0, 0.95, sz), wood_dark, Vector3.ZERO, "GateStile")
	_beam(leaf, Vector3(0.0, 0.35, 0.30), Vector3(0.0, 1.75, 6.05), 0.10, wood_dark, "GateBrace")
	MeshFactory.box(leaf, Vector3(0.10, 0.22, 0.40), Vector3(0.0, 1.05, 5.60), steel, Vector3.ZERO, "GateLatch")

# ---------------------------------------------------------------------- barn

static func _barn(root: Node3D, gloom: float) -> void:
	var g := Node3D.new()
	g.name = "Barn"
	g.position = Vector3(-286.0, 0.0, 96.0)
	g.rotation.y = 0.10
	root.add_child(g)

	var stone := Mats.painted(Color(0.352, 0.330, 0.286), 0.97, 0.0)
	var board := Mats.painted(Color(0.398, 0.152, 0.118), 0.93, 0.0)
	var board_dark := Mats.painted(Color(0.286, 0.108, 0.086), 0.94, 0.0)
	var trim := Mats.painted(Color(0.780, 0.760, 0.700), 0.90, 0.0)
	var tin := Mats.painted(Color(0.372, 0.318, 0.248), 0.72, 0.35)
	var tin_dark := Mats.painted(Color(0.246, 0.222, 0.192), 0.80, 0.25)
	var wood := Mats.painted(Color(0.226, 0.176, 0.126), 0.95, 0.0)

	var w := 15.0
	var d := 11.5
	var h := 7.4
	var wall_top := 0.85 + h

	MeshFactory.box(g, Vector3(w + 0.9, 0.85, d + 0.9), Vector3(0.0, 0.425, 0.0), stone, Vector3.ZERO, "Footing")
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0.0, 0.85 + h * 0.5, 0.0), board, Vector3.ZERO, "Body")

	# corner boards and eave fascia
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.28, h, 0.28), Vector3(sx * (w * 0.5 - 0.03), 0.85 + h * 0.5, sz * (d * 0.5 - 0.03)), trim, Vector3.ZERO, "Corner")
		MeshFactory.box(g, Vector3(w + 0.30, 0.22, 0.12), Vector3(0.0, wall_top - 0.12, sx * (d * 0.5 + 0.03)), trim, Vector3.ZERO, "Fascia")
	for i in 11:
		var bx: float = -6.6 + float(i) * 1.32
		MeshFactory.box(g, Vector3(0.10, h - 0.5, 0.07), Vector3(bx, 0.85 + (h - 0.5) * 0.5, d * 0.5 + 0.035), board_dark, Vector3.ZERO, "Batten")
	for i in 7:
		var bz: float = -4.6 + float(i) * 1.55
		MeshFactory.box(g, Vector3(0.10, h - 0.5, 0.07), Vector3(w * 0.5 + 0.035, 0.85 + (h - 0.5) * 0.5, bz), board_dark, Vector3.ZERO, "Batten")

	# gambrel roof: lower 45 deg panel, then the shallow upper panel
	var break_y := wall_top + 1.90
	var ridge_y := break_y + 1.90
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(2.78, 0.26, d + 1.7), Vector3(sx * 6.52, wall_top + 0.94, 0.0), tin, Vector3(0.0, 0.0, -sx * 0.785), "RoofLower")
		MeshFactory.box(g, Vector3(5.93, 0.24, d + 1.6), Vector3(sx * 2.80, break_y + 0.93, 0.0), tin, Vector3(0.0, 0.0, -sx * 0.327), "RoofUpper")
		MeshFactory.box(g, Vector3(0.34, 0.16, d + 1.7), Vector3(sx * 7.55, wall_top + 0.06, 0.0), tin_dark, Vector3.ZERO, "Eave")
	MeshFactory.box(g, Vector3(0.56, 0.30, d + 1.8), Vector3(0.0, ridge_y + 0.02, 0.0), tin_dark, Vector3.ZERO, "Ridge")

	# gable infill, stepped to stay under the roof
	MeshFactory.box(g, Vector3(12.40, 1.35, d - 0.30), Vector3(0.0, wall_top + 0.62, 0.0), board, Vector3.ZERO, "GableLow")
	MeshFactory.box(g, Vector3(7.40, 1.30, d - 0.34), Vector3(0.0, wall_top + 1.86, 0.0), board, Vector3.ZERO, "GableMid")
	MeshFactory.box(g, Vector3(3.40, 0.95, d - 0.40), Vector3(0.0, wall_top + 2.70, 0.0), board, Vector3.ZERO, "GableTop")

	# great doors on the gable end, white frame and X bracing
	var dz := d * 0.5
	MeshFactory.box(g, Vector3(6.30, 5.45, 0.20), Vector3(0.0, 0.85 + 2.72, dz + 0.11), board_dark, Vector3.ZERO, "Doors")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.22, 5.60, 0.16), Vector3(sx * 3.24, 0.85 + 2.80, dz + 0.20), trim, Vector3.ZERO, "DoorStile")
	MeshFactory.box(g, Vector3(6.90, 0.22, 0.16), Vector3(0.0, 0.85 + 5.55, dz + 0.20), trim, Vector3.ZERO, "DoorHead")
	MeshFactory.box(g, Vector3(0.14, 5.45, 0.08), Vector3(0.0, 0.85 + 2.72, dz + 0.24), trim, Vector3.ZERO, "DoorSplit")
	_beam(g, Vector3(-3.05, 1.00, dz + 0.26), Vector3(3.05, 5.90, dz + 0.26), 0.15, trim, "DoorBrace")
	_beam(g, Vector3(3.05, 1.00, dz + 0.26), Vector3(-3.05, 5.90, dz + 0.26), 0.15, trim, "DoorBrace")

	# hayloft door + hoist beam with a hanging block
	MeshFactory.box(g, Vector3(2.55, 1.85, 0.14), Vector3(0.0, wall_top + 1.42, dz + 0.08), board_dark, Vector3.ZERO, "LoftDoor")
	MeshFactory.box(g, Vector3(2.80, 0.16, 0.10), Vector3(0.0, wall_top + 2.42, dz + 0.12), trim, Vector3.ZERO, "LoftHead")
	_beam(g, Vector3(0.0, ridge_y + 0.05, dz + 0.20), Vector3(0.0, ridge_y + 0.05, dz + 2.70), 0.28, wood, "HoistBeam")
	MeshFactory.sphere(g, 0.19, Vector3(0.0, ridge_y - 0.06, dz + 2.55), Mats.steel(), Vector3.ONE, 8, "HoistBlock")
	MeshFactory.box(g, Vector3(0.05, 2.10, 0.05), Vector3(0.0, ridge_y - 1.30, dz + 2.55), wood, Vector3.ZERO, "HoistRope")

	# cupola and weathervane
	MeshFactory.box(g, Vector3(1.95, 1.65, 1.95), Vector3(0.0, ridge_y + 0.95, 0.0), trim, Vector3.ZERO, "Cupola")
	for sx in [-1.0, 1.0]:
		for k in 3:
			MeshFactory.box(g, Vector3(1.70, 0.10, 0.05), Vector3(0.0, ridge_y + 0.52 + float(k) * 0.32, sx * 0.99), board_dark, Vector3.ZERO, "Louver")
	var cup_roof := CylinderMesh.new()
	cup_roof.top_radius = 0.0
	cup_roof.bottom_radius = 1.72
	cup_roof.height = 0.90
	cup_roof.radial_segments = 4
	cup_roof.rings = 1
	MeshFactory.mesh(g, cup_roof, tin_dark, Vector3(0.0, ridge_y + 2.22, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "CupolaRoof")
	MeshFactory.cylinder(g, 0.05, 0.06, 1.60, Vector3(0.0, ridge_y + 3.35, 0.0), Mats.steel(), Vector3.ZERO, 6, "VaneRod")
	MeshFactory.box(g, Vector3(0.95, 0.09, 0.05), Vector3(0.25, ridge_y + 3.85, 0.0), Mats.steel(), Vector3.ZERO, "VaneArrow")
	MeshFactory.box(g, Vector3(0.28, 0.34, 0.04), Vector3(-0.20, ridge_y + 3.85, 0.0), Mats.steel(), Vector3.ZERO, "VaneTail")

	# lean-to on the north side, rusty tin, two posts
	var lx := -(w * 0.5 + 2.35)
	MeshFactory.box(g, Vector3(4.70, 3.70, 9.40), Vector3(lx, 0.85 + 1.85, -0.60), board_dark, Vector3.ZERO, "LeanTo")
	MeshFactory.box(g, Vector3(5.50, 0.20, 9.80), Vector3(lx - 0.15, 0.85 + 4.30, -0.60), tin, Vector3(0.0, 0.0, 0.17), "LeanRoof")
	for sz in [-4.40, 3.20]:
		MeshFactory.cylinder(g, 0.13, 0.17, 4.80, Vector3(lx - 2.05, 2.40, -0.60 + sz), wood, Vector3.ZERO, 7, "LeanPost")

	# clutter: barrels, a wagon wheel, a bale
	var barrel := Mats.painted(Color(0.290, 0.238, 0.166), 0.92, 0.10)
	MeshFactory.cylinder(g, 0.40, 0.40, 0.96, Vector3(4.20, 0.48, dz + 1.05), barrel, Vector3.ZERO, 12, "Barrel")
	MeshFactory.cylinder(g, 0.40, 0.40, 0.96, Vector3(5.15, 0.48, dz + 1.90), barrel, Vector3.ZERO, 12, "Barrel")
	MeshFactory.cylinder(g, 0.40, 0.40, 0.96, Vector3(5.05, 0.41, dz + 0.95), barrel, Vector3(0.0, 0.0, PI * 0.5), 12, "BarrelDown")
	MeshFactory.torus(g, 0.70, 0.88, Vector3(-5.90, 0.90, dz + 0.30), wood, Vector3(PI * 0.5, 0.0, 0.18), "WagonWheel")
	MeshFactory.cylinder(g, 0.16, 0.16, 0.30, Vector3(-5.90, 0.90, dz + 0.30), Mats.steel(), Vector3(PI * 0.5, 0.0, 0.0), 8, "WheelHub")
	var straw := Mats.painted(Color(0.588, 0.512, 0.300), 0.97, 0.0)
	MeshFactory.box(g, Vector3(1.25, 0.72, 0.86), Vector3(6.40, 0.38, -dz + 1.30), straw, Vector3(0.0, 0.12, 0.0), "Bale")

	# one work lamp under the eave, dim in daylight
	MeshFactory.box(g, Vector3(0.36, 0.22, 0.26), Vector3(3.50, 5.35, dz + 0.55), Mats.warm_window(0.8), Vector3.ZERO, "Lamp")
	_lamp(g, Vector3(3.50, 5.20, dz + 0.85), Color(1.0, 0.78, 0.48), 2.0 * gloom, 15.0)

# ------------------------------------------------------------------- tractor

static func _tractor(root: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.name = "Tractor"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var paint := Mats.painted(Color(0.238, 0.276, 0.176), 0.78, 0.25)
	var rust := Mats.painted(Color(0.352, 0.238, 0.156), 0.90, 0.15)
	var rubber := Mats.painted(Color(0.060, 0.058, 0.056), 0.94, 0.0)
	var iron := Mats.painted(Color(0.150, 0.150, 0.148), 0.62, 0.55)

	MeshFactory.box(g, Vector3(1.35, 1.00, 2.55), Vector3(0.0, 1.25, -0.15), paint, Vector3.ZERO, "Chassis")
	MeshFactory.box(g, Vector3(0.90, 0.78, 1.55), Vector3(0.0, 1.30, 0.95), paint, Vector3.ZERO, "Hood")
	MeshFactory.box(g, Vector3(0.94, 0.82, 0.14), Vector3(0.0, 1.26, 1.76), iron, Vector3.ZERO, "Grille")
	for k in 4:
		MeshFactory.box(g, Vector3(0.86, 0.06, 0.05), Vector3(0.0, 1.02 + float(k) * 0.16, 1.84), iron, Vector3.ZERO, "GrilleBar")
	MeshFactory.box(g, Vector3(0.52, 0.16, 0.56), Vector3(0.0, 1.86, -0.62), rust, Vector3.ZERO, "Seat")
	MeshFactory.box(g, Vector3(0.52, 0.50, 0.13), Vector3(0.0, 2.10, -0.92), rust, Vector3.ZERO, "SeatBack")
	MeshFactory.torus(g, 0.19, 0.25, Vector3(0.0, 2.05, -0.05), iron, Vector3(1.05, 0.0, 0.0), "Wheel")
	MeshFactory.cylinder(g, 0.06, 0.06, 0.72, Vector3(0.0, 1.75, 0.18), iron, Vector3(0.72, 0.0, 0.0), 6, "SteeringColumn")

	for sx in [-1.0, 1.0]:
		MeshFactory.cylinder(g, 0.86, 0.86, 0.44, Vector3(sx * 1.06, 0.86, -0.92), rubber, Vector3(0.0, 0.0, PI * 0.5), 16, "RearTyre")
		MeshFactory.torus(g, 0.58, 0.72, Vector3(sx * 1.10, 0.86, -0.92), iron, Vector3(0.0, 0.0, PI * 0.5), "RearRim")
		MeshFactory.cylinder(g, 0.22, 0.22, 0.50, Vector3(sx * 1.08, 0.86, -0.92), iron, Vector3(0.0, 0.0, PI * 0.5), 8, "RearHub")
		MeshFactory.box(g, Vector3(0.18, 1.05, 1.70), Vector3(sx * 1.02, 1.82, -0.86), paint, Vector3.ZERO, "Fender")
		MeshFactory.cylinder(g, 0.44, 0.44, 0.30, Vector3(sx * 0.80, 0.44, 1.52), rubber, Vector3(0.0, 0.0, PI * 0.5), 12, "FrontTyre")
		MeshFactory.cylinder(g, 0.20, 0.20, 0.34, Vector3(sx * 0.80, 0.44, 1.52), iron, Vector3(0.0, 0.0, PI * 0.5), 8, "FrontHub")

	MeshFactory.cylinder(g, 0.07, 0.07, 1.30, Vector3(0.52, 2.20, 0.62), iron, Vector3.ZERO, 6, "Exhaust")
	MeshFactory.cylinder(g, 0.10, 0.10, 0.18, Vector3(0.52, 2.88, 0.62), rust, Vector3.ZERO, 6, "ExhaustCap")
	MeshFactory.box(g, Vector3(0.90, 0.14, 0.14), Vector3(0.0, 0.72, -1.72), iron, Vector3.ZERO, "Drawbar")

# ------------------------------------------------------------------ windmill

static func _windmill(root: Node3D, _gloom: float) -> void:
	var g := Node3D.new()
	g.name = "Windmill"
	g.position = Vector3(-300.0, 0.0, 130.0)
	g.rotation.y = 0.35
	root.add_child(g)

	var steel := Mats.painted(Color(0.372, 0.386, 0.372), 0.66, 0.55)
	var galvan := Mats.painted(Color(0.560, 0.570, 0.548), 0.58, 0.62)
	var vane_mat := Mats.painted(Color(0.740, 0.706, 0.600), 0.80, 0.15)
	var pipe := Mats.painted(Color(0.216, 0.226, 0.216), 0.80, 0.35)

	var hgt := 12.0
	var base_half := 2.30
	var top_half := 0.95
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var bx: float = sx * base_half
			var bz: float = sz * base_half
			var tx: float = sx * top_half
			var tz: float = sz * top_half
			var mid := Vector3((bx + tx) * 0.5, hgt * 0.5, (bz + tz) * 0.5)
			var rot: Vector3 = Vector3(atan2(tz - bz, hgt), 0.0, -atan2(tx - bx, hgt))
			MeshFactory.cylinder(g, 0.09, 0.15, hgt + 0.20, mid, steel, rot, 7, "Leg")
			MeshFactory.box(g, Vector3(0.46, 0.20, 0.46), Vector3(bx, 0.10, bz), Mats.concrete(), Vector3.ZERO, "Footing")

	for k in 3:
		var y := 3.40 + float(k) * 3.20
		var half := base_half + (top_half - base_half) * (y / hgt)
		MeshFactory.box(g, Vector3(half * 2.10, 0.09, 0.09), Vector3(0.0, y, half), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(half * 2.10, 0.09, 0.09), Vector3(0.0, y, -half), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(0.09, 0.09, half * 2.10), Vector3(half, y, 0.0), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(0.09, 0.09, half * 2.10), Vector3(-half, y, 0.0), steel, Vector3.ZERO, "Girt")
	for k in 2:
		var y0 := 3.40 + float(k) * 3.20
		var y1 := y0 + 3.20
		var h0 := base_half + (top_half - base_half) * (y0 / hgt)
		var h1 := base_half + (top_half - base_half) * (y1 / hgt)
		_beam(g, Vector3(-h0, y0, h0), Vector3(h1, y1, h1), 0.07, steel, "Brace")
		_beam(g, Vector3(h0, y0, h0), Vector3(-h1, y1, h1), 0.07, steel, "Brace")
		_beam(g, Vector3(-h0, y0, -h0), Vector3(h1, y1, -h1), 0.07, steel, "Brace")
		_beam(g, Vector3(h0, y0, -h0), Vector3(-h1, y1, -h1), 0.07, steel, "Brace")

	MeshFactory.box(g, Vector3(2.30, 0.16, 2.30), Vector3(0.0, hgt + 0.06, 0.0), steel, Vector3.ZERO, "Deck")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(g, 0.05, 0.05, 1.00, Vector3(sx * 1.05, hgt + 0.58, sz * 1.05), steel, Vector3.ZERO, 5, "RailPost")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(2.15, 0.06, 0.06), Vector3(0.0, hgt + 1.05, sx * 1.05), steel, Vector3.ZERO, "Rail")
		MeshFactory.box(g, Vector3(0.06, 0.06, 2.15), Vector3(sx * 1.05, hgt + 1.05, 0.0), steel, Vector3.ZERO, "Rail")

	MeshFactory.box(g, Vector3(0.82, 0.86, 1.05), Vector3(0.0, hgt + 0.60, 0.0), Mats.painted(Color(0.286, 0.300, 0.276), 0.70, 0.45), Vector3.ZERO, "Gearbox")

	# fan
	var fan := Node3D.new()
	fan.name = "Fan"
	fan.position = Vector3(0.0, hgt + 0.72, 0.86)
	g.add_child(fan)
	MeshFactory.torus(fan, 1.92, 2.12, Vector3.ZERO, steel, Vector3(PI * 0.5, 0.0, 0.0), "FanRim")
	for k in 12:
		var a := TAU * float(k) / 12.0
		MeshFactory.box(fan, Vector3(0.34, 1.46, 0.05),
			Vector3(sin(a) * 1.32, cos(a) * 1.32, 0.0), galvan, Vector3(0.16, 0.0, -a), "FanBlade")
	MeshFactory.cylinder(fan, 0.28, 0.28, 0.36, Vector3(0.0, 0.0, 0.10), steel, Vector3(PI * 0.5, 0.0, 0.0), 10, "FanHub")

	# tail boom and vane
	_beam(g, Vector3(0.0, hgt + 0.55, -0.30), Vector3(0.0, hgt + 0.42, -4.70), 0.13, steel, "TailBoom")
	_beam(g, Vector3(0.0, hgt + 0.15, -0.50), Vector3(0.0, hgt + 0.42, -3.90), 0.07, steel, "TailBrace")
	MeshFactory.box(g, Vector3(0.07, 1.70, 1.95), Vector3(0.0, hgt + 1.28, -5.10), vane_mat, Vector3.ZERO, "Vane")
	MeshFactory.box(g, Vector3(0.10, 0.10, 2.00), Vector3(0.0, hgt + 2.10, -5.10), steel, Vector3.ZERO, "VaneTop")

	# pump rod down the tower and into the tank
	MeshFactory.box(g, Vector3(0.08, hgt - 0.40, 0.08), Vector3(0.0, hgt * 0.5, 0.16), pipe, Vector3.ZERO, "PumpRod")
	MeshFactory.cylinder(g, 0.20, 0.20, 0.60, Vector3(0.0, 0.30, 0.16), pipe, Vector3.ZERO, 8, "PumpHead")

	_stock_tank(root, Vector3(-305.4, 0.0, 135.6))

static func _stock_tank(root: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "StockTank"
	g.position = pos
	g.rotation.y = 0.2
	root.add_child(g)
	var galvan := Mats.painted(Color(0.548, 0.556, 0.534), 0.60, 0.58)
	var galvan_dark := Mats.painted(Color(0.372, 0.380, 0.362), 0.78, 0.35)
	var wet := MeshFactory.mat(Color(0.086, 0.132, 0.118), 0.34, 0.10)

	MeshFactory.cylinder(g, 2.52, 2.62, 1.18, Vector3(0.0, 0.59, 0.0), galvan, Vector3.ZERO, 18, "Tank")
	MeshFactory.torus(g, 2.46, 2.63, Vector3(0.0, 1.17, 0.0), galvan_dark, Vector3.ZERO, "TankRim")
	MeshFactory.torus(g, 2.48, 2.64, Vector3(0.0, 0.62, 0.0), galvan_dark, Vector3.ZERO, "TankBand")
	MeshFactory.cylinder(g, 2.36, 2.36, 0.06, Vector3(0.0, 1.02, 0.0), wet, Vector3.ZERO, 18, "Water")
	# feed pipe and an overflow elbow
	MeshFactory.cylinder(g, 0.13, 0.13, 3.20, Vector3(2.10, 1.70, 0.0), galvan_dark, Vector3(0.0, 0.0, PI * 0.5), 8, "FeedPipe")
	MeshFactory.cylinder(g, 0.13, 0.13, 1.30, Vector3(3.70, 1.10, 0.0), galvan_dark, Vector3.ZERO, 8, "Riser")
	MeshFactory.box(g, Vector3(0.30, 0.30, 0.30), Vector3(3.70, 0.40, 0.0), Mats.concrete(), Vector3.ZERO, "TroughPad")
	MeshFactory.box(g, Vector3(2.40, 0.60, 0.90), Vector3(0.20, 0.30, 3.00), galvan_dark, Vector3.ZERO, "Trough")
	MeshFactory.box(g, Vector3(2.20, 0.06, 0.72), Vector3(0.20, 0.56, 3.00), wet, Vector3.ZERO, "TroughWater")

# --------------------------------------------------------------- water tower

static func _water_tower(root: Node3D, gloom: float) -> void:
	var g := Node3D.new()
	g.name = "WaterTower"
	g.position = Vector3(186.0, 0.0, 58.0)
	root.add_child(g)
	var steel := Mats.painted(Color(0.352, 0.360, 0.352), 0.68, 0.50)
	var tank_mat := Mats.painted(Color(0.508, 0.520, 0.500), 0.62, 0.45)
	var tank_dark := Mats.painted(Color(0.318, 0.330, 0.318), 0.78, 0.30)
	var board := Mats.painted(Color(0.790, 0.766, 0.690), 0.88, 0.0)
	var rivet := Mats.painted(Color(0.238, 0.244, 0.238), 0.70, 0.45)

	var top_y := 17.0
	var base_half := 5.20
	var top_half := 2.50
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var bx: float = sx * base_half
			var bz: float = sz * base_half
			var tx: float = sx * top_half
			var tz: float = sz * top_half
			var mid := Vector3((bx + tx) * 0.5, top_y * 0.5, (bz + tz) * 0.5)
			var rot: Vector3 = Vector3(atan2(tz - bz, top_y), 0.0, -atan2(tx - bx, top_y))
			MeshFactory.cylinder(g, 0.20, 0.28, top_y + 0.3, mid, steel, rot, 8, "Leg")
			MeshFactory.box(g, Vector3(1.10, 0.50, 1.10), Vector3(bx, 0.25, bz), Mats.concrete(), Vector3.ZERO, "Footing")

	for k in 2:
		var y := 5.60 + float(k) * 5.70
		var half := base_half + (top_half - base_half) * (y / top_y)
		MeshFactory.box(g, Vector3(half * 2.10, 0.12, 0.12), Vector3(0.0, y, half), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(half * 2.10, 0.12, 0.12), Vector3(0.0, y, -half), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(0.12, 0.12, half * 2.10), Vector3(half, y, 0.0), steel, Vector3.ZERO, "Girt")
		MeshFactory.box(g, Vector3(0.12, 0.12, half * 2.10), Vector3(-half, y, 0.0), steel, Vector3.ZERO, "Girt")
	for k in 2:
		var y0 := 5.60 + float(k) * 5.70
		var y1 := y0 + 5.70
		var h0 := base_half + (top_half - base_half) * (y0 / top_y)
		var h1 := base_half + (top_half - base_half) * (y1 / top_y)
		_beam(g, Vector3(-h0, y0, h0), Vector3(h1, y1, h1), 0.09, steel, "Brace")
		_beam(g, Vector3(h0, y0, h0), Vector3(-h1, y1, h1), 0.09, steel, "Brace")
		_beam(g, Vector3(-h0, y0, -h0), Vector3(h1, y1, -h1), 0.09, steel, "Brace")
		_beam(g, Vector3(h0, y0, -h0), Vector3(-h1, y1, -h1), 0.09, steel, "Brace")

	# riser column and the tank itself
	MeshFactory.cylinder(g, 0.46, 0.50, top_y + 0.6, Vector3(0.0, (top_y + 0.6) * 0.5, 0.0), rivet, Vector3.ZERO, 12, "Riser")
	MeshFactory.cylinder(g, 4.30, 4.30, 6.20, Vector3(0.0, 20.10, 0.0), tank_mat, Vector3.ZERO, 20, "Tank")
	MeshFactory.cylinder(g, 4.30, 0.90, 1.60, Vector3(0.0, 16.20, 0.0), tank_dark, Vector3.ZERO, 20, "TankBottom")
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 4.60
	roof.height = 1.90
	roof.radial_segments = 20
	roof.rings = 1
	MeshFactory.mesh(g, roof, tank_dark, Vector3(0.0, 24.15, 0.0), Vector3.ZERO, Vector3.ONE, "TankRoof")
	MeshFactory.torus(g, 4.32, 4.46, Vector3(0.0, 18.30, 0.0), rivet, Vector3.ZERO, "Band")
	MeshFactory.torus(g, 4.32, 4.46, Vector3(0.0, 21.90, 0.0), rivet, Vector3.ZERO, "Band")
	MeshFactory.torus(g, 4.36, 4.50, Vector3(0.0, 23.30, 0.0), steel, Vector3.ZERO, "Rail")

	# town-name board, weathered, on the field-facing side
	MeshFactory.box(g, Vector3(3.40, 1.60, 0.10), Vector3(0.0, 20.40, 4.40), board, Vector3.ZERO, "SignBoard")
	MeshFactory.box(g, Vector3(3.10, 0.16, 0.06), Vector3(0.0, 20.05, 4.47), tank_dark, Vector3.ZERO, "SignRule")
	MeshFactory.box(g, Vector3(3.10, 0.16, 0.06), Vector3(0.0, 20.75, 4.47), tank_dark, Vector3.ZERO, "SignRule")

	# ladder on the +Z face
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.09, top_y - 0.30, 0.09), Vector3(sx * 0.28, (top_y - 0.30) * 0.5, 4.62), steel, Vector3.ZERO, "LadderRail")
	for k in 9:
		MeshFactory.box(g, Vector3(0.62, 0.07, 0.07), Vector3(0.0, 1.10 + float(k) * 1.75, 4.62), steel, Vector3.ZERO, "LadderRung")

	MeshFactory.sphere(g, 0.22, Vector3(0.0, 25.25, 0.0),
		MeshFactory.mat(Color(1.0, 0.20, 0.10), 0.0, 0.4, Color(1.0, 0.10, 0.05), 4.0), Vector3.ONE, 8, "Beacon")
	_lamp(g, Vector3(0.0, 18.00, 0.0), Color(1.0, 0.76, 0.46), 1.6 * gloom, 18.0)

# ------------------------------------------------------------- grain elevator

static func _grain_elevator(root: Node3D, gloom: float) -> void:
	var g := Node3D.new()
	g.name = "GrainElevator"
	g.position = Vector3(205.0, 0.0, 236.0)
	g.rotation.y = -0.26
	root.add_child(g)
	var concrete := Mats.painted(Color(0.612, 0.588, 0.528), 0.93, 0.0)
	var concrete_dark := Mats.painted(Color(0.420, 0.404, 0.366), 0.95, 0.0)
	var white := Mats.painted(Color(0.780, 0.752, 0.680), 0.86, 0.05)
	var galvan := Mats.painted(Color(0.520, 0.532, 0.512), 0.66, 0.45)
	var rust := Mats.painted(Color(0.436, 0.266, 0.166), 0.92, 0.10)
	var stone := Mats.painted(Color(0.352, 0.344, 0.316), 0.97, 0.0)

	# twin silos with domed caps
	for sx in [-1.0, 1.0]:
		MeshFactory.cylinder(g, 3.10, 3.10, 17.0, Vector3(sx * 4.40, 8.50, 0.0), concrete, Vector3.ZERO, 20, "Silo")
		MeshFactory.sphere(g, 3.10, Vector3(sx * 4.40, 17.00, 0.0), concrete_dark, Vector3(1.0, 0.42, 1.0), 20, "SiloCap")
		MeshFactory.cylinder(g, 3.14, 3.14, 0.40, Vector3(sx * 4.40, 12.00, 0.0), concrete_dark, Vector3.ZERO, 20, "SiloBand")
		MeshFactory.cylinder(g, 3.16, 3.16, 0.30, Vector3(sx * 4.40, 3.10, 0.0), rust, Vector3.ZERO, 20, "SiloStain")

	# headhouse over the silos
	MeshFactory.box(g, Vector3(7.20, 7.20, 6.20), Vector3(0.0, 20.60, 0.0), white, Vector3.ZERO, "Headhouse")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(4.05, 0.24, 6.70), Vector3(sx * 1.78, 24.90, 0.0), galvan, Vector3(0.0, 0.0, -sx * 0.28), "HeadRoof")
	MeshFactory.box(g, Vector3(0.40, 0.28, 6.80), Vector3(0.0, 25.18, 0.0), galvan, Vector3.ZERO, "HeadRidge")
	MeshFactory.box(g, Vector3(1.30, 1.90, 0.12), Vector3(-1.90, 20.90, 3.15), Mats.warm_window(0.9), Vector3.ZERO, "HeadWindow")
	MeshFactory.box(g, Vector3(1.30, 1.90, 0.12), Vector3(1.90, 20.90, 3.15), Mats.warm_window(0.9), Vector3.ZERO, "HeadWindow")

	# elevator leg down to the receiving pit
	_beam(g, Vector3(0.0, 1.20, 9.40), Vector3(0.0, 19.20, 2.30), 0.90, galvan, "Leg")
	MeshFactory.box(g, Vector3(3.20, 0.70, 3.20), Vector3(0.0, 0.35, 9.40), concrete_dark, Vector3.ZERO, "Pit")

	# scale house alongside
	MeshFactory.box(g, Vector3(5.20, 3.60, 4.20), Vector3(-11.60, 1.80, 7.00), white, Vector3.ZERO, "ScaleHouse")
	MeshFactory.box(g, Vector3(5.80, 0.26, 4.80), Vector3(-11.60, 3.72, 7.00), galvan, Vector3.ZERO, "ScaleRoof")
	MeshFactory.box(g, Vector3(1.50, 1.00, 0.10), Vector3(-11.60, 2.40, 9.12), Mats.warm_window(0.8), Vector3.ZERO, "ScaleWindow")
	MeshFactory.box(g, Vector3(1.05, 2.25, 0.10), Vector3(-9.65, 1.12, 9.12), stone, Vector3.ZERO, "ScaleDoor")

	# corrugated bin with rust streaks
	MeshFactory.cylinder(g, 4.20, 4.20, 7.40, Vector3(12.60, 3.70, -1.60), galvan, Vector3.ZERO, 22, "Bin")
	var bin_roof := CylinderMesh.new()
	bin_roof.top_radius = 0.0
	bin_roof.bottom_radius = 4.62
	bin_roof.height = 1.95
	bin_roof.radial_segments = 22
	bin_roof.rings = 1
	MeshFactory.mesh(g, bin_roof, galvan, Vector3(12.60, 8.38, -1.60), Vector3.ZERO, Vector3.ONE, "BinRoof")
	MeshFactory.cylinder(g, 4.24, 4.24, 0.80, Vector3(12.60, 0.90, -1.60), rust, Vector3.ZERO, 22, "BinBand")
	for k in 3:
		var a := -0.6 + float(k) * 1.10
		MeshFactory.box(g, Vector3(0.22, 5.60, 0.10),
			Vector3(12.60 + sin(a) * 4.16, 3.90, -1.60 + cos(a) * 4.16), rust, Vector3(0.0, a, 0.0), "BinStain")

	# short siding: gravel bed, ties, rail
	MeshFactory.box(g, Vector3(42.0, 0.14, 5.40), Vector3(0.0, 0.07, 13.20), stone, Vector3.ZERO, "Ballast")
	for k in 7:
		MeshFactory.box(g, Vector3(2.70, 0.16, 0.28), Vector3(-16.8 + float(k) * 5.6, 0.24, 13.20), concrete_dark, Vector3.ZERO, "Tie")
	for sz in [-0.72, 0.72]:
		MeshFactory.box(g, Vector3(40.0, 0.14, 0.16), Vector3(0.0, 0.40, 13.20 + sz), Mats.steel(), Vector3.ZERO, "Rail")

	# ladder rungs on the left silo
	for k in 7:
		MeshFactory.box(g, Vector3(0.60, 0.08, 0.08), Vector3(-4.40 - 3.14, 2.20 + float(k) * 1.95, 0.0), Mats.steel(), Vector3.ZERO, "SiloRung")

	_lamp(g, Vector3(0.0, 5.80, 9.00), Color(1.0, 0.80, 0.52), 2.4 * gloom, 24.0)

# --------------------------------------------------------------- utility line

static func _utility_line(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "UtilityLine"
	root.add_child(g)
	var wood := Mats.painted(Color(0.256, 0.204, 0.148), 0.95, 0.0)
	var iron := Mats.painted(Color(0.150, 0.150, 0.148), 0.66, 0.50)
	var wire := MeshFactory.mat(Color(0.106, 0.112, 0.118), 0.55, 0.62)
	var insul := Mats.painted(Color(0.420, 0.412, 0.372), 0.72, 0.05)

	var anchors: Array = [
		Vector3(-263.0, 0.0, 120.0),
		Vector3(-229.0, 0.0, 66.0),
		Vector3(-215.0, 0.0, 6.0),
		Vector3(-220.0, 0.0, -72.0),
	]
	var tops: Array = []
	for i in anchors.size():
		var base: Vector3 = anchors[i]
		var lean := 0.02 * float(i % 2)
		MeshFactory.cylinder(g, 0.16, 0.24, 10.60, base + Vector3(0.0, 5.30, 0.0), wood, Vector3(lean, 0.0, lean * 0.7), 8, "Pole")
		MeshFactory.box(g, Vector3(2.40, 0.14, 0.14), base + Vector3(0.0, 9.90, 0.0), wood, Vector3.ZERO, "Crossarm")
		_beam(g, base + Vector3(0.0, 9.28, 0.0), base + Vector3(1.15, 9.86, 0.0), 0.10, wood, "ArmBrace")
		for sx in [-1.0, 1.0]:
			MeshFactory.cylinder(g, 0.09, 0.11, 0.24, base + Vector3(sx * 1.05, 10.08, 0.0), insul, Vector3.ZERO, 6, "Insulator")
		if i == 2:
			MeshFactory.cylinder(g, 0.44, 0.44, 1.15, base + Vector3(0.82, 8.30, 0.0), iron, Vector3.ZERO, 10, "Transformer")
			MeshFactory.box(g, Vector3(0.07, 1.00, 0.07), base + Vector3(0.82, 8.30, 0.50), iron, Vector3.ZERO, "Drop")
		tops.append(base + Vector3(0.0, 10.20, 0.0))

	for k in tops.size() - 1:
		var a: Vector3 = tops[k]
		var b: Vector3 = tops[k + 1]
		for sx in [-1.05, 1.05]:
			var p0 := a + Vector3(sx, 0.0, 0.0)
			var p1 := b + Vector3(sx, 0.0, 0.0)
			var mid := (p0 + p1) * 0.5 + Vector3(0.0, -1.25, 0.0)
			_beam(g, p0, mid, 0.05, wire, "Wire")
			_beam(g, mid, p1, 0.05, wire, "Wire")

# -------------------------------------------------------------- distant town

static func _distant_town(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "DistantTown"
	g.position = Vector3(-720.0, 0.0, 316.0)
	g.rotation.y = 0.30
	root.add_child(g)
	var haze := Color(0.700, 0.664, 0.578)
	var white := MeshFactory.mat(Color(0.700, 0.672, 0.606).lerp(haze, 0.35), 0.0, 0.95)
	var roof := MeshFactory.mat(Color(0.372, 0.302, 0.244).lerp(haze, 0.40), 0.0, 0.92)
	var brick := MeshFactory.mat(Color(0.470, 0.330, 0.262).lerp(haze, 0.40), 0.0, 0.94)
	var tin := MeshFactory.mat(Color(0.480, 0.460, 0.418).lerp(haze, 0.38), 0.0, 0.88)
	var leaf := MeshFactory.mat(Color(0.184, 0.212, 0.148).lerp(haze, 0.42), 0.0, 0.96)

	# [offset, size, wall material]
	var houses: Array = [
		[Vector3(0.0, 0.0, 0.0), Vector3(9.0, 5.4, 8.0), white],
		[Vector3(22.0, 0.0, -6.0), Vector3(8.0, 4.6, 9.0), brick],
		[Vector3(-20.0, 0.0, 10.0), Vector3(10.0, 5.0, 7.0), white],
		[Vector3(42.0, 0.0, 8.0), Vector3(7.0, 4.2, 7.0), brick],
		[Vector3(-44.0, 0.0, -8.0), Vector3(8.0, 4.8, 8.0), white],
	]
	for spec in houses:
		var p: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		var m: Material = spec[2]
		MeshFactory.box(g, s, p + Vector3(0.0, s.y * 0.5, 0.0), m, Vector3.ZERO, "House")
		for sx in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(s.x * 0.60, 0.30, s.z + 0.9),
				p + Vector3(sx * s.x * 0.24, s.y + (s.x * 0.30) * 0.5, 0.0), roof,
				Vector3(0.0, 0.0, sx * -0.52), "Roof")

	# church with a steeple
	MeshFactory.box(g, Vector3(9.0, 5.6, 12.0), Vector3(10.0, 2.8, 26.0), white, Vector3.ZERO, "Church")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(5.2, 0.30, 12.8), Vector3(10.0 + sx * 2.0, 6.4, 26.0), roof, Vector3(0.0, 0.0, sx * -0.55), "ChurchRoof")
	MeshFactory.box(g, Vector3(3.4, 9.0, 3.4), Vector3(10.0, 7.5, 20.0), white, Vector3.ZERO, "Steeple")
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 2.1
	spire.height = 5.4
	spire.radial_segments = 4
	spire.rings = 1
	MeshFactory.mesh(g, spire, tin, Vector3(10.0, 14.7, 20.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "Spire")

	# elevator and bins on the town edge
	MeshFactory.box(g, Vector3(6.0, 18.0, 7.0), Vector3(-52.0, 9.0, 24.0), tin, Vector3.ZERO, "TownElevator")
	MeshFactory.box(g, Vector3(6.6, 0.40, 7.6), Vector3(-52.0, 18.2, 24.0), roof, Vector3.ZERO, "TownElevatorRoof")
	for k in 2:
		MeshFactory.cylinder(g, 3.0, 3.0, 11.0, Vector3(-62.0 + float(k) * 8.0, 5.5, 24.0), tin, Vector3.ZERO, 12, "TownBin")
		MeshFactory.sphere(g, 3.0, Vector3(-62.0 + float(k) * 8.0, 11.0, 24.0), roof, Vector3(1.0, 0.35, 1.0), 12, "TownBinCap")

	for tp in [Vector3(-8.0, 0.0, 24.0), Vector3(34.0, 0.0, 22.0), Vector3(-30.0, 0.0, -18.0)]:
		var tp3: Vector3 = tp
		MeshFactory.cylinder(g, 0.34, 0.52, 5.6, tp3 + Vector3(0.0, 2.8, 0.0), leaf, Vector3.ZERO, 6, "Trunk")
		MeshFactory.sphere(g, 2.6, tp3 + Vector3(0.0, 7.0, 0.0), leaf, Vector3(1.15, 0.90, 1.15), 10, "Crown")

# --------------------------------------------------------------- cottonwoods

static func _cottonwoods(root: Node3D, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "Cottonwoods"
	root.add_child(g)
	var bark := Mats.painted(Color(0.298, 0.276, 0.238), 0.96, 0.0)
	var leaf := Mats.painted(Color(0.192, 0.222, 0.146), 0.95, 0.0)
	var leaf_light := Mats.painted(Color(0.244, 0.268, 0.176), 0.95, 0.0)

	var spots: Array = [
		Vector3(-318.0, 0.0, 240.0),
		Vector3(-372.0, 0.0, 268.0),
		Vector3(-428.0, 0.0, 250.0),
		Vector3(-486.0, 0.0, 268.0),
		Vector3(-540.0, 0.0, 242.0),
		Vector3(-604.0, 0.0, 262.0),
		# a windbreak at the barn
		Vector3(-346.0, 0.0, 84.0),
		Vector3(-352.0, 0.0, 108.0),
		Vector3(-348.0, 0.0, 136.0),
	]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var h := rng.randf_range(3.6, 5.4)
		var yaw := rng.randf_range(0.0, TAU)
		MeshFactory.cylinder(g, 0.26, 0.44, h, p + Vector3(0.0, h * 0.5, 0.0), bark, Vector3(0.03, 0.0, 0.02), 7, "Trunk")
		var crown_y := h + 2.30
		MeshFactory.sphere(g, 1.0, p + Vector3(0.0, crown_y, 0.0), leaf_light,
			Vector3(rng.randf_range(2.7, 3.5), rng.randf_range(2.1, 2.8), rng.randf_range(2.7, 3.5)), 12, "Crown")
		MeshFactory.sphere(g, 1.0, p + Vector3(rng.randf_range(-1.4, 1.4), crown_y + rng.randf_range(0.8, 1.8), rng.randf_range(-1.4, 1.4)), leaf,
			Vector3(rng.randf_range(1.9, 2.6), rng.randf_range(1.6, 2.2), rng.randf_range(1.9, 2.6)), 10, "Crown")
		MeshFactory.sphere(g, 1.0, p + Vector3(cos(yaw) * 1.9, crown_y - 0.9, sin(yaw) * 1.9), leaf,
			Vector3(rng.randf_range(1.6, 2.3), rng.randf_range(1.3, 1.9), rng.randf_range(1.6, 2.3)), 10, "Crown")

static func _dead_tree(root: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.name = "DeadCottonwood"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var bark := Mats.painted(Color(0.372, 0.352, 0.316), 0.97, 0.0)
	var bark_dark := Mats.painted(Color(0.256, 0.244, 0.222), 0.97, 0.0)
	MeshFactory.cylinder(g, 0.34, 0.58, 5.40, Vector3(0.0, 2.70, 0.0), bark, Vector3(-0.05, 0.0, 0.03), 8, "Trunk")
	_beam(g, Vector3(0.0, 4.10, 0.0), Vector3(-1.90, 6.80, 0.60), 0.34, bark, "Limb")
	_beam(g, Vector3(0.0, 4.30, 0.0), Vector3(1.70, 7.30, -0.40), 0.30, bark, "Limb")
	_beam(g, Vector3(0.0, 4.60, 0.0), Vector3(0.55, 7.90, 1.10), 0.24, bark_dark, "Limb")
	_beam(g, Vector3(-1.20, 5.80, 0.35), Vector3(-2.70, 7.60, 1.30), 0.14, bark_dark, "Twig")
	_beam(g, Vector3(1.10, 6.20, -0.20), Vector3(2.50, 8.20, -0.90), 0.13, bark_dark, "Twig")
	_beam(g, Vector3(0.40, 6.60, 0.80), Vector3(1.10, 9.10, 1.70), 0.11, bark_dark, "Twig")
	_beam(g, Vector3(-0.60, 3.10, 0.30), Vector3(-1.60, 4.30, 1.10), 0.15, bark_dark, "Stub")

# ---------------------------------------------------------------- foreground

static func _foreground(root: Node3D, gloom: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "ApronEdge"
	root.add_child(g)
	_windsock(g, Vector3(-178.0, 0.0, 130.0))
	_drums(g, Vector3(-171.0, 0.0, 44.0), rng)
	_bales(g, Vector3(-174.0, 0.0, -14.0), 0.22, rng)
	_signpost(g, Vector3(-212.0, 0.0, 124.0), -0.42)
	_rocks(g, rng)
	_yard_lamp(g, Vector3(-169.0, 0.0, 30.0), gloom)

static func _windsock(parent: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Windsock"
	g.position = pos
	parent.add_child(g)
	var pole := Mats.painted(Color(0.700, 0.686, 0.640), 0.86, 0.10)
	var steel := Mats.steel()
	var orange := Mats.painted(Color(0.760, 0.318, 0.098), 0.90, 0.0)
	var cream := Mats.painted(Color(0.820, 0.790, 0.700), 0.90, 0.0)

	MeshFactory.cylinder(g, 0.11, 0.18, 6.60, Vector3(0.0, 3.30, 0.0), pole, Vector3.ZERO, 10, "Pole")
	MeshFactory.box(g, Vector3(0.90, 0.14, 0.90), Vector3(0.0, 0.09, 0.0), Mats.concrete(), Vector3.ZERO, "Base")
	MeshFactory.box(g, Vector3(0.30, 0.30, 0.30), Vector3(0.0, 6.62, 0.0), steel, Vector3.ZERO, "Pivot")
	MeshFactory.torus(g, 0.40, 0.52, Vector3(0.0, 6.62, 0.55), steel, Vector3(PI * 0.5, 0.0, 0.0), "Hoop")

	# three tapering segments, drooping down-wind
	var segs: Array = [
		[Vector3(0.0, 6.56, 1.35), 0.50, 0.43, 1.40, orange],
		[Vector3(0.0, 6.26, 2.70), 0.43, 0.35, 1.40, cream],
		[Vector3(0.0, 5.88, 4.02), 0.35, 0.24, 1.40, orange],
	]
	for s in segs:
		var p: Vector3 = s[0]
		var r0: float = s[1]
		var r1: float = s[2]
		var ln: float = s[3]
		var m: Material = s[4]
		var droop := 0.10 + p.z * 0.048
		MeshFactory.cylinder(g, r1, r0, ln, p, m, Vector3(PI * 0.5 + droop, 0.0, 0.0), 12, "Sock")
	MeshFactory.cylinder(g, 0.24, 0.24, 0.06, Vector3(0.0, 5.52, 4.70), cream, Vector3(PI * 0.5 + 0.18, 0.0, 0.0), 12, "SockTip")

static func _yard_lamp(parent: Node3D, pos: Vector3, gloom: float) -> void:
	var g := Node3D.new()
	g.name = "YardLamp"
	g.position = pos
	parent.add_child(g)
	var pole := Mats.painted(Color(0.286, 0.292, 0.276), 0.76, 0.35)
	MeshFactory.cylinder(g, 0.07, 0.11, 4.60, Vector3(0.0, 2.30, 0.0), pole, Vector3.ZERO, 8, "Post")
	MeshFactory.box(g, Vector3(0.40, 0.16, 0.40), Vector3(0.0, 4.56, 0.0), pole, Vector3.ZERO, "Head")
	MeshFactory.box(g, Vector3(0.34, 0.20, 0.34), Vector3(0.0, 4.36, 0.0), Mats.warm_window(0.7), Vector3.ZERO, "Glass")
	_lamp(g, Vector3(0.0, 4.10, 0.0), Color(1.0, 0.80, 0.52), 2.2 * gloom, 14.0)

static func _drums(parent: Node3D, pos: Vector3, _rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "FuelDrums"
	g.position = pos
	g.rotation.y = 0.3
	parent.add_child(g)
	var olive := Mats.painted(Color(0.238, 0.252, 0.180), 0.82, 0.20)
	var rust := Mats.painted(Color(0.372, 0.238, 0.148), 0.94, 0.05)
	var wood := Mats.painted(Color(0.352, 0.282, 0.198), 0.95, 0.0)

	MeshFactory.box(g, Vector3(3.40, 0.14, 2.60), Vector3(0.0, 0.07, 0.0), wood, Vector3.ZERO, "Pallet")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.92, Vector3(-0.90, 0.60, -0.55), olive, Vector3.ZERO, 12, "Drum")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.92, Vector3(0.05, 0.60, -0.55), rust, Vector3.ZERO, 12, "Drum")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.92, Vector3(-0.42, 0.60, 0.62), olive, Vector3.ZERO, 12, "Drum")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.92, Vector3(1.05, 0.48, 0.55), rust, Vector3(0.0, 0.0, PI * 0.5), 12, "DrumDown")
	MeshFactory.torus(g, 0.345, 0.375, Vector3(-0.90, 0.78, -0.55), Mats.steel(), Vector3.ZERO, "DrumBand")
	MeshFactory.torus(g, 0.345, 0.375, Vector3(0.05, 0.78, -0.55), Mats.steel(), Vector3.ZERO, "DrumBand")

static func _bales(parent: Node3D, pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "HayBales"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var straw := Mats.painted(Color(0.588, 0.516, 0.302), 0.97, 0.0)
	var straw_dark := Mats.painted(Color(0.470, 0.404, 0.222), 0.97, 0.0)
	var twine := Mats.painted(Color(0.300, 0.272, 0.180), 0.92, 0.0)

	var layout: Array = [
		[Vector3(0.0, 0.37, 0.0), 0.0],
		[Vector3(1.34, 0.37, 0.10), 0.0],
		[Vector3(0.62, 0.37, 1.06), 0.0],
		[Vector3(0.66, 1.10, 0.30), 0.10],
		[Vector3(2.60, 0.37, 0.62), 0.30],
	]
	for i in layout.size():
		var spec: Array = layout[i]
		var p: Vector3 = spec[0]
		var yaw2: float = spec[1]
		MeshFactory.box(g, Vector3(1.26, 0.74, 0.88), p, straw, Vector3(0.0, yaw2, 0.0), "Bale")
		for sx in [-0.34, 0.34]:
			MeshFactory.box(g, Vector3(0.05, 0.76, 0.90), p + Vector3(sx, 0.0, 0.0), twine, Vector3(0.0, yaw2, 0.0), "Twine")
	MeshFactory.box(g, Vector3(1.30, 0.74, 0.90), Vector3(2.55, 0.37, -0.55), straw_dark, Vector3(0.0, rng.randf_range(-0.2, 0.2), 0.0), "Bale")

static func _signpost(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.name = "Signpost"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var wood := Mats.painted(Color(0.330, 0.268, 0.190), 0.95, 0.0)
	var paint := Mats.painted(Color(0.740, 0.722, 0.660), 0.90, 0.0)
	MeshFactory.cylinder(g, 0.10, 0.13, 3.10, Vector3(0.0, 1.55, 0.0), wood, Vector3.ZERO, 7, "Post")
	MeshFactory.box(g, Vector3(1.70, 0.30, 0.08), Vector3(0.70, 2.72, 0.10), paint, Vector3(0.0, 0.06, 0.02), "Board")
	MeshFactory.box(g, Vector3(1.40, 0.26, 0.08), Vector3(-0.60, 2.28, 0.10), paint, Vector3(0.0, -0.10, -0.03), "Board")
	MeshFactory.box(g, Vector3(1.10, 0.10, 0.02), Vector3(0.70, 2.72, 0.15), wood, Vector3.ZERO, "BoardRule")
	MeshFactory.box(g, Vector3(0.90, 0.10, 0.02), Vector3(-0.60, 2.28, 0.15), wood, Vector3.ZERO, "BoardRule")

static func _rocks(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var stone := MeshFactory.mat(Color(0.404, 0.372, 0.320), 0.0, 0.96)
	var stone_dark := MeshFactory.mat(Color(0.286, 0.268, 0.236), 0.0, 0.97)
	var spots: Array = [
		Vector3(-186.0, 0.0, -96.0), Vector3(-188.0, 0.0, 62.0), Vector3(-183.0, 0.0, 110.0),
		Vector3(-236.0, 0.0, 118.0), Vector3(-302.0, 0.0, 156.0), Vector3(-300.0, 0.0, 202.0),
		Vector3(-322.0, 0.0, 232.0), Vector3(-350.0, 0.0, 244.0), Vector3(-404.0, 0.0, 236.0),
	]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var s := rng.randf_range(0.55, 1.45)
		MeshFactory.sphere(parent, 1.0, p + Vector3(0.0, s * 0.30, 0.0), stone if i % 3 != 0 else stone_dark,
			Vector3(s * 1.45, s * 0.62, s * 1.05), 8, "Rock")

# -------------------------------------------------------------------- buttes

static func _buttes(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Buttes"
	root.add_child(g)
	# [centre, bottom radius, top radius, height, haze]
	var specs: Array = [
		[Vector3(-1020.0, -8.0, -520.0), 330.0, 232.0, 132.0, 0.20],
		[Vector3(-640.0, -10.0, -1180.0), 260.0, 180.0, 104.0, 0.38],
		[Vector3(-260.0, -6.0, 1420.0), 380.0, 268.0, 150.0, 0.46],
		[Vector3(1180.0, -8.0, 260.0), 240.0, 168.0, 88.0, 0.34],
		[Vector3(760.0, -10.0, -980.0), 300.0, 208.0, 118.0, 0.28],
	]
	for spec in specs:
		var base: Vector3 = spec[0]
		var rb: float = spec[1]
		var rt: float = spec[2]
		var h: float = spec[3]
		var haze: float = spec[4]
		_mesa(g, base, rb, rt, h, haze)

	# a low shoulder ridge, almost dissolved into the haze
	var far := Color(0.560, 0.540, 0.492)
	var ridge: Array = [
		[Vector3(-1800.0, -60.0, 420.0), Vector3(900.0, 150.0, 460.0)],
		[Vector3(1500.0, -70.0, -900.0), Vector3(820.0, 130.0, 400.0)],
		[Vector3(-400.0, -80.0, 2100.0), Vector3(1100.0, 170.0, 520.0)],
	]
	for spec in ridge:
		var p: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		var mi := MeshFactory.sphere(g, 1.0, p, MeshFactory.mat(far, 0.0, 0.99), s, 12, "Ridge")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _mesa(parent: Node3D, base: Vector3, rb: float, rt: float, h: float, haze: float) -> void:
	var haze_col := Color(0.716, 0.686, 0.608)
	var foot_col := Color(0.542, 0.468, 0.354).lerp(haze_col, haze)
	var body_col := Color(0.452, 0.386, 0.292).lerp(haze_col, haze)
	var band_col := Color(0.362, 0.314, 0.248).lerp(haze_col, haze)
	var cap_col := Color(0.330, 0.294, 0.238).lerp(haze_col, haze)
	var m_foot := MeshFactory.mat(foot_col, 0.0, 0.98)
	var m_body := MeshFactory.mat(body_col, 0.0, 0.97)
	var m_band := MeshFactory.mat(band_col, 0.0, 0.98)
	var m_cap := MeshFactory.mat(cap_col, 0.0, 0.96)

	var talus := MeshFactory.cylinder(parent, rb, rb * 1.24, h * 0.26,
		base + Vector3(0.0, h * 0.13, 0.0), m_foot, Vector3(0.0, 0.30, 0.0), 12, "MesaTalus")
	talus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := MeshFactory.cylinder(parent, rt, rb * 1.02, h * 0.62,
		base + Vector3(0.0, h * 0.26 + h * 0.31, 0.0), m_body, Vector3(0.0, -0.20, 0.0), 9, "Mesa")
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 2:
		var t := 0.30 + float(k) * 0.42
		var r := lerpf(rb, rt, t)
		var band := MeshFactory.cylinder(parent, r * 1.025, r * 1.025, h * 0.04,
			base + Vector3(0.0, h * 0.26 + h * 0.62 * t, 0.0), m_band, Vector3.ZERO, 9, "MesaBand")
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cap := MeshFactory.cylinder(parent, rt * 1.07, rt * 0.99, h * 0.15,
		base + Vector3(0.0, h * 0.88 + h * 0.075, 0.0), m_cap, Vector3.ZERO, 9, "MesaCap")
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if haze < 0.35:
		var scrub := MeshFactory.mat(Color(0.238, 0.238, 0.180).lerp(haze_col, haze), 0.0, 0.97)
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.4
			MeshFactory.sphere(parent, 1.0,
				base + Vector3(cos(a) * rt * 0.55, h * 1.02, sin(a) * rt * 0.55), scrub,
				Vector3(rt * 0.16, h * 0.045, rt * 0.16), 8, "MesaScrub")

# ------------------------------------------------------------------- haze

static func _dust_haze(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "DustHaze"
	root.add_child(g)
	var puff := MeshFactory.tex("res://textures/smoke.png")
	var banks: Array = [
		[Vector3(-140.0, 6.0, 520.0), Vector3(780.0, 13.0, 210.0), 0.050],
		[Vector3(260.0, 13.0, 780.0), Vector3(900.0, 20.0, 250.0), 0.042],
		[Vector3(-540.0, 8.0, 390.0), Vector3(430.0, 15.0, 170.0), 0.040],
		[Vector3(640.0, 12.0, 470.0), Vector3(400.0, 16.0, 170.0), 0.034],
	]
	for spec in banks:
		var c: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		var a: float = spec[2]
		for shell in 2:
			var grow := 1.0 + float(shell) * 0.30
			var alpha := a * (1.0 - float(shell) * 0.42)
			var m := StandardMaterial3D.new()
			m.albedo_texture = puff
			m.albedo_color = Color(0.880, 0.842, 0.744, alpha)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_receive_shadows = true
			m.uv1_scale = Vector3(2.4 + float(shell), 1.0, 1.0)
			var mi := MeshFactory.sphere(g, 1.0, c, m, Vector3(s.x * grow, s.y * grow, s.z * grow), 14, "Haze")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ helpers

static func _ribbon(parent: Node3D, pts: Array, half_w: float, offset: float, y: float, material: Material, nm: String) -> void:
	if pts.size() < 2:
		return
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dir := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if dir.length_squared() < 0.0001:
			continue
		dir = dir.normalized()
		var perp := Vector3(-dir.z, 0.0, dir.x)
		var lo := perp * (offset - half_w)
		var hi := perp * (offset + half_w)
		var base := verts.size()
		verts.append(a + lo + Vector3(0.0, y, 0.0))
		verts.append(a + hi + Vector3(0.0, y, 0.0))
		verts.append(b + lo + Vector3(0.0, y, 0.0))
		verts.append(b + hi + Vector3(0.0, y, 0.0))
		tris.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	if tris.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = MeshFactory.build_surface(verts, tris)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _road_clearance(p: Vector3) -> float:
	var pts := _road_points()
	var best := 9999.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		best = minf(best, _seg_dist(p, a, b))
	return best

static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return ap.length()
	var t := clampf(ap.dot(ab) / len2, 0.0, 1.0)
	var closest := a + Vector3(ab.x * t, 0.0, ab.z * t)
	return Vector3(p.x - closest.x, 0.0, p.z - closest.z).length()

static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
	if energy < 0.02 or reach < 0.5:
		return
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)

static func _beam(parent: Node3D, a: Vector3, b: Vector3, thick: float, material: Material, nm: String) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.05:
		return
	var dir := d / length
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.985:
		up = Vector3.FORWARD
	var bm := BoxMesh.new()
	bm.size = Vector3(thick, thick, length)
	var mid := (a + b) * 0.5
	var mi := MeshFactory.mesh(parent, bm, material, mid, Vector3.ZERO, Vector3.ONE, nm)
	mi.transform = Transform3D(Basis.looking_at(dir, up), mid)
