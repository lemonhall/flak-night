extends RefCounted
## MAP 01 — 极夜基地 / Polar Night Airfield.
##
## A winter airbase on a frozen plain: snow-buried revetments with two parked
## interceptors, a wire perimeter with a lit checkpoint, a frozen lake with a
## shore hut and a jetty, a relay mast on a ridge line, and a faint aurora.
## Everything is procedural; only the shared textures are reused.

# ---------------------------------------------------------------- theme

static func patch() -> Dictionary:
	return {
		"name": "极夜基地",
		"sky_top": Color(0.0011, 0.0030, 0.0088),
		"sky_horizon": Color(0.015, 0.028, 0.052),
		"star": 1.0,
		"cloud": 0.18,
		"sun_dir": Vector3(0.26, 0.47, -0.84),
		"sun_color": Color(0.56, 0.68, 0.93),
		"sun_energy": 1.15,
		"fog_color": Color(0.026, 0.043, 0.072),
		"fog_density": 0.00022,
		"ambient": 0.92,
		"daylight": 0.0,
		"ground": Color(0.58, 0.66, 0.76),
		"ground_rough": 0.90,
		"veg": "pines",
		"snow": true,
		"water": false,
		"searchlights": 4,
		"wall": Color(0.105, 0.115, 0.126),
		"roof": Color(0.070, 0.078, 0.089),
		"landmark": "radar"
	}

# ------------------------------------------------------------- decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2101
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.0022
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4

	var snowy := bool(th["snow"])
	var night := 1.0 - clampf(float(th.get("daylight", 0.0)), 0.0, 1.0) * 0.65

	# wind-sculpted drifts across the open snow
	_snow_drifts(root, snowy, rng)

	# perimeter wire with a checkpoint on the west gate
	_perimeter_fence(root, snowy)
	_checkpoint(root, th, night)

	# four aircraft revetments, two of them occupied
	_revetment(root, Vector3(-198.0, 0.0, 4.0), PI * 0.5, snowy)
	_revetment(root, Vector3(-198.0, 0.0, 82.0), PI * 0.5, snowy)
	_revetment(root, Vector3(200.0, 0.0, -6.0), -PI * 0.5, snowy)
	_revetment(root, Vector3(200.0, 0.0, 74.0), -PI * 0.5, snowy)
	_parked_jet(root, Vector3(-198.0, 0.0, 4.0), PI * 0.5, snowy)
	_parked_jet(root, Vector3(200.0, 0.0, 74.0), -PI * 0.5, snowy)
	_work_lamp(root, Vector3(-198.0, 0.0, 4.0), PI * 0.5, night)

	# frozen lake south-east of the field
	_frozen_lake(root, th, noise, rng, night)

	# horizon: ridge line, relay mast, aurora
	_ridge_line(root, th)
	_aurora(root, th)

	# foreground clutter along the apron edge
	_snowplow(root, Vector3(-172.0, 0.0, 104.0), -0.55, snowy)
	_fuel_bowser(root, Vector3(176.0, 0.0, 96.0), 2.25, snowy)
	_windsock(root, Vector3(-183.0, 0.0, 127.0), snowy)
	_apron_clutter(root, Vector3(-167.0, 0.0, 74.0), rng, snowy)

# ---------------------------------------------------------------- drifts

static func _snow_drifts(root: Node3D, snowy: bool, rng: RandomNumberGenerator) -> void:
	if not snowy:
		return
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 34
	var i := 0
	var guard := 0
	while i < 34 and guard < 400:
		guard += 1
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(178.0, 430.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) < 300.0 and p.z > 116.0 and p.z < 222.0:
			continue
		if p.distance_to(Vector3(330.0, 0.0, 285.0)) < 92.0:
			continue
		var basis := Basis(Vector3.UP, rng.randf_range(-0.30, 0.30)).scaled(
			Vector3(rng.randf_range(4.0, 9.0), rng.randf_range(0.28, 0.70), rng.randf_range(2.0, 5.0)))
		mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0.0, -0.12, 0.0)))
		i += 1
	mm.visible_instance_count = i
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "SnowDrifts"
	mmi.multimesh = mm
	mmi.material_override = Mats.snow_cap()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

# ---------------------------------------------------------------- fence

static func _perimeter_fence(root: Node3D, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Perimeter"
	root.add_child(g)
	var post_mat := Mats.painted(Color(0.150, 0.140, 0.118), 0.92, 0.05)
	var wire_mat := MeshFactory.mat(Color(0.30, 0.31, 0.32), 0.55, 0.55)
	var snow := Mats.snow_cap()
	var west_count := 41
	var east_count := 41
	var north_count := 52
	var total := west_count + east_count + north_count

	var post := BoxMesh.new()
	post.size = Vector3(0.13, 2.25, 0.13)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = post
	mm.instance_count = total
	var cap := BoxMesh.new()
	cap.size = Vector3(0.23, 0.07, 0.23)
	var mmc := MultiMesh.new()
	mmc.transform_format = MultiMesh.TRANSFORM_3D
	mmc.mesh = cap
	mmc.instance_count = total

	var idx := 0
	for k in west_count:
		_fence_post(mm, mmc, idx, Vector3(-205.0, 0.0, -192.0 + float(k) * 8.15))
		idx += 1
	for k in east_count:
		_fence_post(mm, mmc, idx, Vector3(205.0, 0.0, -192.0 + float(k) * 8.15))
		idx += 1
	for k in north_count:
		_fence_post(mm, mmc, idx, Vector3(-205.0 + float(k) * 8.04, 0.0, -192.0))
		idx += 1
	mm.visible_instance_count = idx
	mmc.visible_instance_count = idx

	var pairs: Array = [[mm, post_mat]]
	if snowy:
		pairs.append([mmc, snow])
	for pair in pairs:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mmi)

	# three wire strands per run
	for y in [0.58, 1.16, 1.86]:
		MeshFactory.box(g, Vector3(0.05, 0.05, 326.0), Vector3(-205.0, y, -29.0), wire_mat, Vector3.ZERO, "Wire")
		MeshFactory.box(g, Vector3(0.05, 0.05, 326.0), Vector3(205.0, y, -29.0), wire_mat, Vector3.ZERO, "Wire")
		MeshFactory.box(g, Vector3(410.0, 0.05, 0.05), Vector3(0.0, y, -192.0), wire_mat, Vector3.ZERO, "Wire")

	# weathered / storm-damaged section
	MeshFactory.box(g, Vector3(0.13, 2.25, 0.13), Vector3(-205.0, 1.05, 46.0), post_mat, Vector3(0.0, 0.0, 0.30), "BentPost")
	MeshFactory.box(g, Vector3(0.23, 0.07, 0.23), Vector3(-205.7, 2.18, 46.0), snow, Vector3(0.0, 0.0, 0.30), "BentCap")
	MeshFactory.box(g, Vector3(0.13, 2.25, 0.13), Vector3(-205.0, 1.02, 54.0), post_mat, Vector3(0.18, 0.0, 0.0), "BentPost")
	MeshFactory.box(g, Vector3(0.13, 2.40, 0.13), Vector3(-206.6, 0.14, 62.0), post_mat, Vector3(0.0, 0.4, PI * 0.5), "FallenPost")

static func _fence_post(mm: MultiMesh, mmc: MultiMesh, idx: int, p: Vector3) -> void:
	mm.set_instance_transform(idx, Transform3D(Basis(), p + Vector3(0.0, 1.12, 0.0)))
	mmc.set_instance_transform(idx, Transform3D(Basis(), p + Vector3(0.0, 2.30, 0.0)))

# ------------------------------------------------------------ revetment

static func _revetment(root: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Revetment"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var wall := Mats.painted(Color(0.150, 0.158, 0.165), 0.88, 0.06)
	var grime := Mats.painted(Color(0.085, 0.090, 0.096), 0.92, 0.04)
	var snow := Mats.snow_cap()
	var conc := Mats.concrete()
	var rut := Mats.painted(Color(0.40, 0.44, 0.50), 0.95, 0.0)

	# pad, drifted snow and tyre ruts out of the bay
	MeshFactory.box(g, Vector3(22.0, 0.10, 20.5), Vector3(0.0, 0.05, 0.0), conc, Vector3.ZERO, "Pad")
	MeshFactory.box(g, Vector3(21.0, 0.06, 19.5), Vector3(0.0, 0.12, 0.4), snow, Vector3.ZERO, "PadSnow")
	for sx in [-1.7, 1.7]:
		MeshFactory.box(g, Vector3(0.72, 0.03, 15.0), Vector3(sx, 0.155, 6.0), rut, Vector3.ZERO, "Rut")

	# battered side walls, dark inner faces, snow cap and drift at the foot
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(3.4, 4.4, 20.0), Vector3(sx * 10.2, 2.2, 0.0), wall, Vector3.ZERO, "Wall")
		MeshFactory.box(g, Vector3(0.5, 4.4, 20.0), Vector3(sx * 8.35, 2.2, 0.0), grime, Vector3.ZERO, "WallFace")
		MeshFactory.box(g, Vector3(4.6, 0.30, 20.6), Vector3(sx * 10.1, 4.55, 0.0), snow, Vector3(0.0, 0.0, sx * -0.16), "WallSnow")
		MeshFactory.box(g, Vector3(5.6, 0.90, 20.4), Vector3(sx * 11.4, 0.45, 0.0), snow, Vector3.ZERO, "WallDrift")

	# rear wall
	MeshFactory.box(g, Vector3(23.6, 4.9, 3.2), Vector3(0.0, 2.45, -9.6), wall, Vector3.ZERO, "BackWall")
	MeshFactory.box(g, Vector3(0.40, 4.9, 3.4), Vector3(0.0, 2.45, -8.0), grime, Vector3.ZERO, "BackFace")
	MeshFactory.box(g, Vector3(24.4, 0.32, 4.2), Vector3(0.0, 5.05, -9.6), snow, Vector3(0.0, 0.0, 0.06), "BackSnow")
	MeshFactory.box(g, Vector3(25.6, 1.10, 5.4), Vector3(0.0, 0.55, -11.4), snow, Vector3.ZERO, "BackDrift")

	# stores against the rear wall
	var drum := Mats.painted(Color(0.22, 0.24, 0.20), 0.78, 0.30)
	for dx in [-5.4, -4.3]:
		MeshFactory.cylinder(g, 0.42, 0.42, 1.10, Vector3(dx, 0.67, -6.6), drum, Vector3.ZERO, 12, "Drum")
		if snowy:
			MeshFactory.cylinder(g, 0.44, 0.44, 0.06, Vector3(dx, 1.24, -6.6), snow, Vector3.ZERO, 12, "DrumSnow")
	var crate := Mats.painted(Color(0.24, 0.26, 0.18), 0.90, 0.0)
	MeshFactory.box(g, Vector3(1.5, 0.8, 1.0), Vector3(5.8, 0.52, -6.4), crate, Vector3(0.0, 0.22, 0.0), "Crate")

# ----------------------------------------------------------- parked jet

static func _parked_jet(root: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "ParkedJet"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var skin := Mats.painted(Color(0.175, 0.185, 0.180), 0.62, 0.35)
	var dark := Mats.painted(Color(0.075, 0.080, 0.082), 0.72, 0.30)
	var snow := Mats.snow_cap()
	var glass := MeshFactory.glass(Color(0.07, 0.11, 0.12, 0.72))

	MeshFactory.cylinder(g, 0.55, 0.62, 10.5, Vector3(0.0, 1.05, 0.0), skin, Vector3(PI * 0.5, 0.0, 0.0), 16, "Fuselage")
	MeshFactory.cylinder(g, 0.10, 0.60, 2.6, Vector3(0.0, 1.05, 6.1), skin, Vector3(PI * 0.5, 0.0, 0.0), 16, "Nose")
	MeshFactory.cylinder(g, 0.50, 0.28, 2.2, Vector3(0.0, 1.05, -6.0), skin, Vector3(PI * 0.5, 0.0, 0.0), 16, "TailCone")
	MeshFactory.cylinder(g, 0.42, 0.40, 0.9, Vector3(0.0, 1.05, 6.45), dark, Vector3(PI * 0.5, 0.0, 0.0), 16, "Intake")
	MeshFactory.cylinder(g, 0.40, 0.40, 0.7, Vector3(0.0, 1.05, -7.0), dark, Vector3(PI * 0.5, 0.0, 0.0), 14, "Nozzle")

	MeshFactory.sphere(g, 0.72, Vector3(0.0, 1.85, 1.95), glass, Vector3(0.78, 0.50, 1.75), 14, "Canopy")
	MeshFactory.box(g, Vector3(1.20, 0.09, 2.30), Vector3(0.0, 1.58, 1.95), dark, Vector3.ZERO, "CanopyFrame")

	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(5.0, 0.18, 3.4), Vector3(sx * 3.3, 0.95, -0.7), skin, Vector3(0.0, sx * 0.38, 0.0), "Wing")
		MeshFactory.box(g, Vector3(1.9, 0.12, 1.2), Vector3(sx * 1.25, 1.05, -5.3), skin, Vector3(0.0, sx * 0.34, 0.0), "Tailplane")
		if snowy:
			MeshFactory.box(g, Vector3(4.4, 0.06, 2.8), Vector3(sx * 3.3, 1.06, -0.7), snow, Vector3(0.0, sx * 0.38, 0.0), "WingSnow")
			MeshFactory.sphere(g, 1.0, Vector3(sx * 2.2, 0.05, 0.6), snow, Vector3(2.4, 0.30, 3.6), 10, "JetDrift")

	MeshFactory.box(g, Vector3(0.16, 2.45, 1.55), Vector3(0.0, 2.35, -5.0), skin, Vector3(-0.18, 0.0, 0.0), "Fin")
	if snowy:
		MeshFactory.box(g, Vector3(0.90, 0.06, 5.0), Vector3(0.0, 1.66, -1.2), snow, Vector3.ZERO, "FuselageSnow")
		MeshFactory.box(g, Vector3(0.20, 0.05, 1.05), Vector3(0.0, 3.52, -5.25), snow, Vector3(-0.18, 0.0, 0.0), "FinSnow")

static func _work_lamp(root: Node3D, pos: Vector3, yaw: float, night: float) -> void:
	var g := Node3D.new()
	g.name = "WorkLamp"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var pole := Mats.steel()
	MeshFactory.cylinder(g, 0.09, 0.13, 4.5, Vector3(6.5, 2.25, -6.5), pole, Vector3.ZERO, 8, "Pole")
	MeshFactory.box(g, Vector3(0.52, 0.22, 0.34), Vector3(6.5, 4.60, -6.5), pole, Vector3.ZERO, "Head")
	MeshFactory.box(g, Vector3(0.40, 0.16, 0.06), Vector3(6.5, 4.46, -6.30),
		MeshFactory.mat(Color(0.80, 0.94, 1.0), 0.0, 0.35, Color(0.62, 0.85, 1.0), 7.0), Vector3.ZERO, "Lens")
	_lamp(g, Vector3(6.5, 4.35, -6.10), Color(0.68, 0.86, 1.0), 2.6 * night, 17.0)

# ----------------------------------------------------------- frozen lake

static func _frozen_lake(root: Node3D, _th: Dictionary, noise: FastNoiseLite, rng: RandomNumberGenerator, night: float) -> void:
	var centre := Vector3(330.0, 0.0, 285.0)
	var g := Node3D.new()
	g.name = "FrozenLake"
	g.position = centre
	root.add_child(g)
	var ice := MeshFactory.mat(Color(0.085, 0.135, 0.180), 0.42, 0.18)
	var ice_deep := MeshFactory.mat(Color(0.052, 0.092, 0.125), 0.32, 0.26)
	var snow := Mats.snow_cap()
	var crack := MeshFactory.mat(Color(0.50, 0.57, 0.66), 0.0, 0.82)

	MeshFactory.cylinder(g, 55.0, 57.0, 0.36, Vector3(0.0, 0.18, 0.0), ice, Vector3.ZERO, 40, "IceSheet")
	MeshFactory.cylinder(g, 17.0, 19.0, 0.02, Vector3(4.0, 0.375, -7.0), ice_deep, Vector3.ZERO, 26, "IceDeep")

	# pressure cracks radiating from the shallows
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.42
		var dir := Vector3(cos(a), 0.0, sin(a))
		var reach := rng.randf_range(18.0, 46.0)
		var mid := dir * (6.0 + reach * 0.5) + Vector3(0.0, 0.38, 0.0)
		MeshFactory.box(g, Vector3(0.30, 0.02, reach), mid, crack, Vector3(0.0, PI * 0.5 - a, 0.0), "Crack")

	# snow rim, half burying the ice edge
	for i in 20:
		var a2 := TAU * float(i) / 20.0 + rng.randf_range(-0.07, 0.07)
		var rr := rng.randf_range(56.0, 66.0)
		var p := Vector3(cos(a2) * rr, 0.0, sin(a2) * rr)
		if p.distance_to(Vector3(20.0, 0.0, -56.0)) < 10.0:
			continue
		p.y = _terrain_h(noise, centre.x + p.x, centre.z + p.z) - 0.15
		MeshFactory.sphere(g, 1.0, p, snow,
			Vector3(rng.randf_range(3.0, 7.0), rng.randf_range(0.30, 0.70), rng.randf_range(2.0, 4.0)), 10, "ShoreDrift")

	# boulders breaking through the shore
	for i in 5:
		var a3 := TAU * float(i) / 5.0 + 0.9
		var rr2 := rng.randf_range(58.0, 68.0)
		var bp := Vector3(cos(a3) * rr2, 0.0, sin(a3) * rr2)
		bp.y = _terrain_h(noise, centre.x + bp.x, centre.z + bp.z)
		MeshFactory.sphere(g, 1.0, bp + Vector3(0.0, 0.35, 0.0), Mats.rock(),
			Vector3(rng.randf_range(1.6, 3.4), rng.randf_range(0.9, 1.8), rng.randf_range(1.4, 2.8)), 8, "Boulder")

	# ice-fishing hut on the near shore
	var hut := Node3D.new()
	hut.name = "IceHut"
	hut.position = Vector3(20.0, 0.0, -56.0)
	hut.rotation.y = -0.35
	g.add_child(hut)
	var wood := Mats.painted(Color(0.205, 0.175, 0.140), 0.94, 0.0)
	var tar := Mats.painted(Color(0.085, 0.085, 0.080), 0.90, 0.10)
	MeshFactory.box(hut, Vector3(5.2, 2.60, 4.0), Vector3(0.0, 1.30, 0.0), tar, Vector3.ZERO, "Hut")
	MeshFactory.box(hut, Vector3(5.2, 1.30, 4.02), Vector3(0.0, 0.65, 0.0), wood, Vector3.ZERO, "HutSkirt")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(hut, Vector3(3.1, 0.14, 4.5), Vector3(sx * 1.15, 2.78, 0.0), wood, Vector3(0.0, 0.0, sx * -0.32), "HutRoof")
		MeshFactory.box(hut, Vector3(3.2, 0.14, 4.6), Vector3(sx * 1.18, 2.94, 0.0), snow, Vector3(0.0, 0.0, sx * -0.32), "HutSnow")
	MeshFactory.box(hut, Vector3(1.00, 0.62, 0.10), Vector3(0.0, 1.75, -2.04), Mats.warm_window(1.6), Vector3.ZERO, "HutWindow")
	MeshFactory.box(hut, Vector3(0.90, 1.80, 0.10), Vector3(1.55, 0.90, -2.04), wood, Vector3.ZERO, "HutDoor")
	MeshFactory.cylinder(hut, 0.15, 0.17, 1.40, Vector3(-1.60, 3.30, 0.80), Mats.steel(), Vector3.ZERO, 8, "StovePipe")
	MeshFactory.cylinder(hut, 0.20, 0.20, 0.10, Vector3(-1.60, 4.03, 0.80), snow, Vector3.ZERO, 8, "StoveSnow")
	_lamp(hut, Vector3(0.0, 1.85, -2.60), Color(1.0, 0.74, 0.42), 2.2 * night, 13.0)

	# half-sunk jetty
	var jetty := Node3D.new()
	jetty.name = "Jetty"
	jetty.position = Vector3(-26.0, 0.0, -50.0)
	jetty.rotation.y = 0.75
	g.add_child(jetty)
	for i in 4:
		MeshFactory.cylinder(jetty, 0.14, 0.17, 1.60, Vector3(0.0, 0.55, -3.0 + float(i) * 2.0), Mats.painted(Color(0.16, 0.13, 0.10), 0.95, 0.0), Vector3.ZERO, 6, "JettyPost")
	MeshFactory.box(jetty, Vector3(1.5, 0.12, 8.0), Vector3(0.0, 1.36, 0.0), Mats.painted(Color(0.20, 0.17, 0.13), 0.94, 0.0), Vector3.ZERO, "JettyDeck")
	MeshFactory.box(jetty, Vector3(1.6, 0.08, 8.1), Vector3(0.0, 1.46, 0.0), snow, Vector3.ZERO, "JettySnow")

	# shoreline pines frame the ice
	_pine_cluster(root, noise, centre, 66.0, 118.0, 26, rng)

# ------------------------------------------------------------ ridge line

static func _ridge_line(root: Node3D, _th: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "RidgeLine"
	root.add_child(g)
	var rock := MeshFactory.mat(Color(0.255, 0.300, 0.370), 0.0, 0.95)
	var specs := [
		[Vector3(0.0, -16.0, -880.0), Vector3(560.0, 62.0, 250.0)],
		[Vector3(-430.0, -18.0, -800.0), Vector3(360.0, 42.0, 200.0)],
		[Vector3(430.0, -20.0, -790.0), Vector3(330.0, 36.0, 190.0)]
	]
	for spec in specs:
		var p: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		MeshFactory.sphere(g, 1.0, p, rock, s, 16, "Ridge")

	# relay mast on the centre crest, aviation red/white
	var mast := Node3D.new()
	mast.name = "RelayMast"
	mast.position = Vector3(-120.0, 38.0, -820.0)
	g.add_child(mast)
	var steel := Mats.steel()
	var red := Mats.painted(Color(0.42, 0.10, 0.09), 0.80, 0.15)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(mast, 0.10, 0.16, 27.0, Vector3(sx * 1.8, 13.5, sz * 1.8), steel, Vector3.ZERO, 6, "Leg")
	for y in [6.0, 13.5, 21.0]:
		MeshFactory.box(mast, Vector3(4.2, 0.09, 0.09), Vector3(0.0, y, 1.8), steel, Vector3.ZERO, "Brace")
		MeshFactory.box(mast, Vector3(4.2, 0.09, 0.09), Vector3(0.0, y, -1.8), steel, Vector3.ZERO, "Brace")
		MeshFactory.box(mast, Vector3(0.09, 0.09, 4.2), Vector3(1.8, y, 0.0), steel, Vector3.ZERO, "Brace")
		MeshFactory.box(mast, Vector3(0.09, 0.09, 4.2), Vector3(-1.8, y, 0.0), steel, Vector3.ZERO, "Brace")
	MeshFactory.box(mast, Vector3(3.4, 0.22, 3.4), Vector3(0.0, 21.4, 0.0), red, Vector3.ZERO, "Band")
	MeshFactory.box(mast, Vector3(2.8, 0.18, 2.8), Vector3(0.0, 27.2, 0.0), steel, Vector3.ZERO, "Deck")
	MeshFactory.sphere(mast, 1.30, Vector3(0.4, 28.4, 0.2), Mats.painted(Color(0.55, 0.57, 0.58), 0.60, 0.40),
		Vector3(1.0, 0.35, 1.0), 14, "Dish")
	MeshFactory.sphere(mast, 0.62, Vector3(0.0, 29.4, 0.0),
		MeshFactory.mat(Color(1.0, 0.16, 0.10), 0.0, 0.40, Color(1.0, 0.10, 0.05), 7.0), Vector3.ONE, 10, "Beacon")

	# obstruction lights along the crest
	for lp in [Vector3(-330.0, 30.0, -820.0), Vector3(300.0, 20.0, -800.0)]:
		MeshFactory.sphere(g, 0.55, lp, MeshFactory.mat(Color(1.0, 0.14, 0.08), 0.0, 0.4, Color(1.0, 0.10, 0.04), 6.0), Vector3.ONE, 8, "Obstruction")

# --------------------------------------------------------------- aurora

static func _aurora(root: Node3D, th: Dictionary) -> void:
	if float(th.get("daylight", 0.0)) > 0.35:
		return
	var g := Node3D.new()
	g.name = "Aurora"
	root.add_child(g)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var curtain := _glow_mat(0.09, Color(0.28, 1.0, 0.68))
	var haze := _glow_mat(0.045, Color(0.16, 0.85, 0.70))
	for i in 10:
		var p := Vector3(-900.0 + float(i) * 200.0, 390.0, -1180.0 - float(i % 3) * 90.0)
		var s := Vector3(150.0, 330.0 + float(i % 4) * 55.0, 1.0)
		var q := MeshFactory.mesh(g, quad, curtain, p, Vector3.ZERO, s, "Curtain")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		var p2 := Vector3(-1000.0 + float(i) * 400.0, 245.0, -1330.0)
		var q2 := MeshFactory.mesh(g, quad, haze, p2, Vector3.ZERO, Vector3(520.0, 190.0, 1.0), "Haze")
		q2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _glow_mat(alpha: float, colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeshFactory.tex("res://textures/smoke.png")
	m.albedo_color = Color(colour.r, colour.g, colour.b, alpha)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m

# ------------------------------------------------------------ checkpoint

static func _checkpoint(root: Node3D, _th: Dictionary, night: float) -> void:
	var g := Node3D.new()
	g.name = "Checkpoint"
	g.position = Vector3(-198.0, 0.0, 116.0)
	root.add_child(g)
	var snow := Mats.snow_cap()
	var wall := Mats.painted(Color(0.175, 0.180, 0.165), 0.88, 0.06)
	var trim := Mats.painted(Color(0.085, 0.090, 0.086), 0.85, 0.10)
	MeshFactory.box(g, Vector3(3.6, 2.70, 3.0), Vector3(0.0, 1.35, 0.0), wall, Vector3.ZERO, "Hut")
	MeshFactory.box(g, Vector3(3.7, 0.35, 3.1), Vector3(0.0, 0.18, 0.0), trim, Vector3.ZERO, "Skirt")
	MeshFactory.box(g, Vector3(4.0, 0.18, 3.4), Vector3(0.0, 2.78, 0.0), trim, Vector3(0.0, 0.0, 0.05), "Roof")
	MeshFactory.box(g, Vector3(4.1, 0.16, 3.5), Vector3(0.0, 2.94, 0.0), snow, Vector3(0.0, 0.0, 0.05), "RoofSnow")
	MeshFactory.box(g, Vector3(0.08, 0.72, 1.10), Vector3(1.82, 1.70, 0.30), Mats.warm_window(1.8), Vector3.ZERO, "Window")
	MeshFactory.box(g, Vector3(0.10, 1.85, 0.85), Vector3(1.82, 0.95, -0.95), trim, Vector3.ZERO, "Door")
	MeshFactory.box(g, Vector3(0.06, 0.55, 0.85), Vector3(-1.84, 1.72, 0.30), Mats.warm_window(1.2), Vector3.ZERO, "Window")
	MeshFactory.cylinder(g, 0.08, 0.10, 3.4, Vector3(-1.20, 4.40, 1.10), Mats.steel(), Vector3.ZERO, 6, "Antenna")
	MeshFactory.sphere(g, 0.17, Vector3(-1.20, 6.20, 1.10),
		MeshFactory.mat(Color(1.0, 0.30, 0.18), 0.0, 0.4, Color(1.0, 0.18, 0.08), 6.0), Vector3.ONE, 8, "Beacon")
	_lamp(g, Vector3(0.0, 2.20, -2.20), Color(1.0, 0.76, 0.45), 2.6 * night, 15.0)

	# checkpoint barrier just inside the wire
	var bar := Node3D.new()
	bar.name = "Barrier"
	bar.position = Vector3(-3.4, 0.0, 2.0)
	g.add_child(bar)
	var post := Mats.painted(Color(0.42, 0.10, 0.09), 0.85, 0.15)
	for sz in [-3.2, 3.2]:
		MeshFactory.cylinder(bar, 0.13, 0.16, 1.40, Vector3(0.0, 0.70, sz), post, Vector3.ZERO, 8, "BarPost")
	MeshFactory.box(bar, Vector3(0.12, 0.12, 6.2), Vector3(0.0, 1.22, 0.0), Mats.painted(Color(0.62, 0.60, 0.52), 0.8, 0.05), Vector3.ZERO, "Arm")
	for sz in [-2.4, 0.0, 2.4]:
		MeshFactory.box(bar, Vector3(0.14, 0.14, 1.10), Vector3(0.0, 1.22, sz), post, Vector3.ZERO, "ArmBand")
	MeshFactory.box(bar, Vector3(0.82, 0.58, 0.06), Vector3(0.0, 1.64, 3.2),
		MeshFactory.mat(Color(0.72, 0.62, 0.38), 0.0, 0.55, Color(0.85, 0.68, 0.32), 0.7), Vector3.ZERO, "Sign")

# --------------------------------------------------------- apron clutter

static func _snowplow(root: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "SnowPlow"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var paint := Mats.painted(Color(0.34, 0.27, 0.10), 0.74, 0.22)
	var dark := Mats.painted(Color(0.100, 0.108, 0.110), 0.76, 0.30)
	var snow := Mats.snow_cap()
	MeshFactory.box(g, Vector3(2.50, 0.55, 6.40), Vector3(0.0, 0.95, 0.0), dark, Vector3.ZERO, "Chassis")
	MeshFactory.box(g, Vector3(2.40, 1.90, 2.30), Vector3(0.0, 2.05, 1.50), paint, Vector3.ZERO, "Cab")
	MeshFactory.box(g, Vector3(2.18, 0.85, 0.08), Vector3(0.0, 2.35, 2.66), MeshFactory.glass(Color(0.12, 0.18, 0.22, 0.65)), Vector3.ZERO, "Windscreen")
	MeshFactory.box(g, Vector3(2.50, 1.50, 3.00), Vector3(0.0, 1.95, -1.70), dark, Vector3.ZERO, "Hopper")
	if snowy:
		MeshFactory.box(g, Vector3(2.35, 0.10, 1.90), Vector3(0.0, 3.02, 1.30), snow, Vector3.ZERO, "CabSnow")
		MeshFactory.box(g, Vector3(2.30, 0.12, 2.80), Vector3(0.0, 2.74, -1.70), snow, Vector3.ZERO, "HopperSnow")
	MeshFactory.box(g, Vector3(5.40, 1.35, 0.20), Vector3(0.45, 0.95, 4.15), paint, Vector3(-0.22, 0.34, 0.0), "Blade")
	if snowy:
		MeshFactory.box(g, Vector3(5.10, 0.10, 0.34), Vector3(0.30, 1.62, 4.02), snow, Vector3(-0.22, 0.34, 0.0), "BladeSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.16, 0.16, 2.40), Vector3(sx * 1.15, 0.95, 2.60), Mats.steel(), Vector3.ZERO, "PlowArm")
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.62
	wheel.bottom_radius = 0.62
	wheel.height = 0.42
	wheel.radial_segments = 12
	for sx in [-1.0, 1.0]:
		for sz in [-2.05, 2.35]:
			MeshFactory.mesh(g, wheel, MeshFactory.mat(Color(0.045, 0.045, 0.045), 0.0, 0.9),
				Vector3(sx * 1.28, 0.62, sz), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, "Wheel")
	MeshFactory.sphere(g, 0.16, Vector3(0.0, 3.20, 1.40),
		MeshFactory.mat(Color(1.0, 0.62, 0.14), 0.0, 0.4, Color(1.0, 0.55, 0.10), 9.0), Vector3.ONE, 8, "Beacon")
	for sx in [-0.90, 0.90]:
		MeshFactory.box(g, Vector3(0.34, 0.22, 0.08), Vector3(sx, 1.58, 2.72),
			MeshFactory.mat(Color(1.0, 0.92, 0.74), 0.0, 0.35, Color(1.0, 0.86, 0.62), 6.0), Vector3.ZERO, "Headlight")

static func _fuel_bowser(root: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "FuelBowser"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var tank_mat := Mats.painted(Color(0.26, 0.27, 0.24), 0.72, 0.35)
	var dark := Mats.painted(Color(0.100, 0.105, 0.105), 0.78, 0.28)
	var snow := Mats.snow_cap()
	MeshFactory.box(g, Vector3(2.40, 0.42, 7.20), Vector3(0.0, 0.85, 0.0), dark, Vector3.ZERO, "Frame")
	MeshFactory.cylinder(g, 1.12, 1.12, 5.20, Vector3(0.0, 1.95, -0.30), tank_mat, Vector3(PI * 0.5, 0.0, 0.0), 20, "Tank")
	for sz in [-2.60, 2.60]:
		MeshFactory.sphere(g, 1.12, Vector3(0.0, 1.95, -0.30 + sz), tank_mat, Vector3(1.0, 1.0, 0.35), 18, "TankCap")
	for sz in [-1.60, 0.60]:
		MeshFactory.box(g, Vector3(2.30, 0.30, 0.42), Vector3(0.0, 1.10, sz), dark, Vector3.ZERO, "Saddle")
	if snowy:
		MeshFactory.box(g, Vector3(1.70, 0.09, 4.40), Vector3(0.0, 3.04, -0.30), snow, Vector3.ZERO, "TankSnow")
	MeshFactory.box(g, Vector3(2.30, 1.70, 1.90), Vector3(0.0, 1.85, 2.55), tank_mat, Vector3.ZERO, "Cab")
	MeshFactory.box(g, Vector3(2.10, 0.80, 0.08), Vector3(0.0, 2.10, 3.52), MeshFactory.glass(Color(0.12, 0.18, 0.22, 0.65)), Vector3.ZERO, "Windscreen")
	if snowy:
		MeshFactory.box(g, Vector3(2.25, 0.09, 1.60), Vector3(0.0, 2.74, 2.50), snow, Vector3.ZERO, "CabSnow")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.26, Vector3(1.10, 1.55, 0.90), Mats.steel(), Vector3(0.0, 0.0, PI * 0.5), 12, "HoseReel")
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.58
	wheel.bottom_radius = 0.58
	wheel.height = 0.40
	wheel.radial_segments = 12
	for sx in [-1.0, 1.0]:
		for sz in [-2.30, -1.00, 2.55]:
			MeshFactory.mesh(g, wheel, MeshFactory.mat(Color(0.045, 0.045, 0.045), 0.0, 0.9),
				Vector3(sx * 1.24, 0.58, sz), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, "Wheel")
	MeshFactory.box(g, Vector3(0.34, 0.20, 0.08), Vector3(-0.85, 1.35, 3.56),
		MeshFactory.mat(Color(1.0, 0.92, 0.74), 0.0, 0.35, Color(1.0, 0.86, 0.62), 5.0), Vector3.ZERO, "Headlight")
	MeshFactory.box(g, Vector3(2.42, 0.22, 0.10), Vector3(0.0, 0.62, 3.60), Mats.painted(Color(0.52, 0.40, 0.08), 0.8, 0.1), Vector3.ZERO, "Hazard")

static func _windsock(root: Node3D, pos: Vector3, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Windsock"
	g.position = pos
	g.rotation.y = -0.42
	root.add_child(g)
	var orange := Mats.painted(Color(0.55, 0.24, 0.06), 0.88, 0.0)
	var white := Mats.painted(Color(0.66, 0.65, 0.60), 0.88, 0.0)
	MeshFactory.cylinder(g, 0.08, 0.13, 7.00, Vector3(0.0, 3.50, 0.0), Mats.steel(), Vector3.ZERO, 8, "Pole")
	MeshFactory.box(g, Vector3(0.60, 0.08, 0.60), Vector3(0.0, 0.06, 0.0), Mats.concrete(), Vector3.ZERO, "Foot")
	MeshFactory.cylinder(g, 0.34, 0.44, 1.30, Vector3(0.70, 6.80, 0.0), orange, Vector3(0.0, 0.0, -PI * 0.5), 12, "Sock1")
	MeshFactory.cylinder(g, 0.24, 0.34, 1.30, Vector3(2.00, 6.62, 0.0), white, Vector3(0.0, 0.0, -PI * 0.5), 12, "Sock2")
	MeshFactory.cylinder(g, 0.13, 0.24, 1.20, Vector3(3.24, 6.46, 0.0), orange, Vector3(0.0, 0.0, -PI * 0.5), 12, "Sock3")
	if snowy:
		MeshFactory.sphere(g, 0.22, Vector3(0.0, 7.06, 0.0), Mats.snow_cap(), Vector3(1.0, 0.55, 1.0), 8, "PoleSnow")

static func _apron_clutter(root: Node3D, pos: Vector3, rng: RandomNumberGenerator, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "ApronClutter"
	g.position = pos
	g.rotation.y = 0.30
	root.add_child(g)
	var drum := Mats.painted(Color(0.22, 0.24, 0.20), 0.78, 0.30)
	var rust := Mats.painted(Color(0.30, 0.20, 0.12), 0.92, 0.10)
	var snow := Mats.snow_cap()
	var crate := Mats.painted(Color(0.24, 0.26, 0.18), 0.90, 0.0)

	for i in 5:
		var dx := -1.20 + float(i % 3) * 1.05
		var dz := -0.90 + (1.05 if i >= 3 else 0.0)
		MeshFactory.cylinder(g, 0.42, 0.42, 1.10, Vector3(dx, 0.55, dz), drum, Vector3(0.0, rng.randf_range(0.0, 1.0), 0.0), 12, "Drum")
		if snowy:
			MeshFactory.cylinder(g, 0.44, 0.44, 0.06, Vector3(dx, 1.12, dz), snow, Vector3.ZERO, 12, "DrumSnow")
	# a toppled drum and a crate stack
	MeshFactory.cylinder(g, 0.42, 0.42, 1.10, Vector3(1.90, 0.42, 0.60), rust, Vector3(0.0, 0.7, PI * 0.5), 12, "DrumDown")
	MeshFactory.box(g, Vector3(1.30, 0.70, 0.95), Vector3(-2.60, 0.36, 0.20), crate, Vector3(0.0, 0.25, 0.0), "Crate")
	MeshFactory.box(g, Vector3(1.05, 0.55, 0.80), Vector3(-2.55, 1.00, 0.15), crate, Vector3(0.0, -0.18, 0.0), "Crate")
	# cable reel
	MeshFactory.cylinder(g, 0.92, 0.92, 0.62, Vector3(2.90, 0.92, -1.40), Mats.painted(Color(0.20, 0.17, 0.13), 0.94, 0.0), Vector3(0.0, 0.0, PI * 0.5), 16, "Reel")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.70, Vector3(2.90, 0.92, -1.40), Mats.steel(), Vector3(0.0, 0.0, PI * 0.5), 10, "ReelHub")
	MeshFactory.box(g, Vector3(1.90, 0.14, 1.05), Vector3(2.90, 0.10, -1.40), Mats.painted(Color(0.24, 0.21, 0.16), 0.95, 0.0), Vector3.ZERO, "ReelBase")
	# generator set under a tarp
	MeshFactory.box(g, Vector3(2.20, 1.30, 1.30), Vector3(-0.20, 0.68, -1.90), Mats.canvas(), Vector3(0.0, 0.12, 0.0), "Generator")
	if snowy:
		MeshFactory.box(g, Vector3(2.25, 0.10, 1.35), Vector3(-0.20, 1.36, -1.90), snow, Vector3(0.0, 0.12, 0.0), "GeneratorSnow")

# ---------------------------------------------------------------- pines

static func _pine_cluster(root: Node3D, noise: FastNoiseLite, centre: Vector3, inner: float, outer: float, count: int, rng: RandomNumberGenerator) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.15
	trunk.bottom_radius = 0.27
	trunk.height = 3.4
	trunk.radial_segments = 6
	trunk.rings = 1
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 2.40
	crown.height = 9.60
	crown.radial_segments = 7
	crown.rings = 1
	var mm_t := MultiMesh.new()
	mm_t.transform_format = MultiMesh.TRANSFORM_3D
	mm_t.mesh = trunk
	mm_t.instance_count = count
	var mm_c := MultiMesh.new()
	mm_c.transform_format = MultiMesh.TRANSFORM_3D
	mm_c.mesh = crown
	mm_c.instance_count = count

	var i := 0
	var guard := 0
	while i < count and guard < count * 8:
		guard += 1
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(inner, outer)
		var p := centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) < 292.0 and p.z > 118.0 and p.z < 222.0:
			continue
		if absf(p.x) < 172.0 and absf(p.z) < 132.0:
			continue
		p.y = _terrain_h(noise, p.x, p.z)
		var s := rng.randf_range(0.85, 1.50)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		mm_t.set_instance_transform(i, Transform3D(basis, p + Vector3(0.0, 1.70 * s, 0.0)))
		mm_c.set_instance_transform(i, Transform3D(basis, p + Vector3(0.0, 7.15 * s, 0.0)))
		i += 1
	mm_t.visible_instance_count = i
	mm_c.visible_instance_count = i

	for pair in [[mm_t, Mats.tree_dark()], [mm_c, Mats.snow_cap()]]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mmi)

# --------------------------------------------------------------- helpers

static func _terrain_h(noise: FastNoiseLite, x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 34.0 * smoothstep(480.0, 1400.0, Vector2(x, z).length())

static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)
