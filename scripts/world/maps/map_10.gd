extends RefCounted
## MAP 10 — 圣诞雪村 / Christmas Village Airfield.
##
## A wartime strip on a snowy northern plain, dressed for Christmas. EnvBuilder
## lays the airfield itself (terrain, apron, runway, hangars, tower, fuel farm,
## emplacement, searchlights, pines, snowfall) and then calls decorate(). This
## module adds everything that makes the place read as somewhere:
##
##   * a village in the pines west of the apron: a 28 m decorated tree with a lit
##     star, a whitewashed chapel with a bell tower and spire, four log cabins
##   * a lantern-lit lane between them with light strings, a sled, a wood stack
##   * a timber guard post on the east apron edge: a wreath on the door, a wood
##     shed, a cleared path, a snowman in the yard
##   * a second lit tree on the west apron edge, post-and-rail yard fencing
##   * wreaths and light strings on the three hangars, two strands over the apron
##   * a far hamlet of lit windows on the horizon so depth holds at 700 m
##
## All geometry is procedural; only the shared textures / materials are reused.

const BULB_COLORS := [
	Color(1.00, 0.56, 0.18),
	Color(1.00, 0.20, 0.13),
	Color(0.40, 0.98, 0.44),
	Color(1.00, 0.86, 0.38),
	Color(0.50, 0.68, 1.00),
]

## [radius factor, base height factor, tier height factor] from bottom to top.
const TREE_TIERS := [
	[1.00, 0.057, 0.464],
	[0.79, 0.307, 0.393],
	[0.56, 0.521, 0.336],
	[0.33, 0.729, 0.229],
]

# --------------------------------------------------------------------- theme

static func patch() -> Dictionary:
	return {
		"name": "圣诞雪村",
		"sky_top": Color(0.0045, 0.0080, 0.0280),
		"sky_horizon": Color(0.140, 0.062, 0.076),
		"star": 1.0,
		"cloud": 0.24,
		"sun_dir": Vector3(0.33, 0.44, -0.83),
		"sun_color": Color(0.86, 0.73, 0.66),
		"sun_energy": 1.05,
		"fog_color": Color(0.100, 0.064, 0.074),
		"fog_density": 0.00024,
		"ambient": 1.02,
		"daylight": 0.0,
		"ground": Color(0.680, 0.712, 0.768),
		"ground_rough": 0.88,
		"veg": "pines",
		"snow": true,
		"water": false,
		"searchlights": 3,
		"wall": Color(0.225, 0.142, 0.112),
		"roof": Color(0.170, 0.078, 0.066),
		"landmark": "none",
	}

# ------------------------------------------------------------------ decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 10110
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.0022
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 4

	var snowy := bool(th["snow"])
	var night := 1.0 - clampf(float(th.get("daylight", 0.0)), 0.0, 1.0) * 0.70
	var bulbs: Array = []

	# west: the village in the pines, the map's landmark silhouette
	_village(root, bulbs, night, snowy, rng)
	# east: the guard post and its yard on the apron edge
	_guard_post(root, bulbs, night, snowy)
	_wood_shed(root, snowy)
	# near props that stay clear of the apron and the runway approach
	_taxiway_tree(root, bulbs, night, snowy, rng)
	_apron_fence(root, snowy)
	# dressing on the shared airfield structures
	_hangars(root, bulbs)
	# _apron_strands(root, bulbs)
	# clutter, drifts, and the horizon
	_snowmen(root, snowy)
	_foreground_clutter(root, bulbs, night, snowy)
	_snow_piles(root, rng, snowy)
	_far_hamlet(root, bulbs, noise)
	_commit_bulbs(root, bulbs)

# ------------------------------------------------------------------- lights

static func _strand(bulbs: Array, from: Vector3, to: Vector3, sag: float, count: int, size_hint := 1.0) -> void:
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var p := from.lerp(to, t)
		p += Vector3(0.0, -sag * 4.0 * t * (1.0 - t), 0.0)
		var c: Color = BULB_COLORS[i % BULB_COLORS.size()]
		bulbs.append([p, size_hint, c])

static func _tree_bulbs(bulbs: Array, origin: Vector3, height: float, radius: float, count: int, rng: RandomNumberGenerator, size_hint: float) -> void:
	for i in count:
		var t := rng.randf_range(0.07, 0.96)
		var r := radius * (1.0 - t) * rng.randf_range(0.70, 1.02)
		var a := rng.randf_range(0.0, TAU)
		var p := origin + Vector3(cos(a) * r, height * t, sin(a) * r)
		var c: Color = BULB_COLORS[i % BULB_COLORS.size()]
		bulbs.append([p, size_hint, c])

static func _commit_bulbs(root: Node3D, bulbs: Array) -> void:
	if bulbs.is_empty():
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.155
	mesh.height = 0.31
	mesh.radial_segments = 6
	mesh.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = bulbs.size()
	for i in bulbs.size():
		var e: Array = bulbs[i]
		var p: Vector3 = e[0]
		var s: float = e[1]
		var c: Color = e[2]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), p))
		mm.set_instance_color(i, c)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(2.60, 2.60, 2.60)
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "StringLights"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

# ------------------------------------------------------------------ village

static func _village(parent: Node3D, bulbs: Array, night: float, snowy: bool, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "ChristmasVillage"
	parent.add_child(g)

	_lit_tree(g, Vector3(-318.0, 0.0, 120.0), 28.0, 9.6, 62, bulbs, night, snowy, rng)
	_chapel(g, Vector3(-262.0, 0.0, 46.0), atan2(262.0, -46.0), night, snowy)

	_cabin(g, Vector3(-352.0, 0.0, 62.0), 1.22, 9.4, 6.6, 3.3, night, snowy, true)
	_cabin(g, Vector3(-338.0, 0.0, 152.0), 2.44, 8.2, 6.0, 3.1, night, snowy, false)
	_cabin(g, Vector3(-262.0, 0.0, 130.0), -0.62, 10.2, 7.2, 3.5, night, snowy, true)
	_cabin(g, Vector3(-384.0, 0.0, 104.0), 1.86, 7.4, 5.6, 3.0, night, snowy, false)

	_lane(g, bulbs, snowy)
	_wood_stack(g, Vector3(-300.0, 0.0, 74.0), 0.5, snowy)
	_sled(g, Vector3(-330.0, 0.0, 136.0), -1.10, snowy)

# --------------------------------------------------------------------- tree

static func _lit_tree(parent: Node3D, pos: Vector3, height: float, radius: float, bulb_count: int, bulbs: Array, night: float, snowy: bool, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "LitTree"
	g.position = pos
	parent.add_child(g)

	var needle := Mats.painted(Color(0.036, 0.104, 0.052), 0.95, 0.0)
	var needle_deep := Mats.painted(Color(0.019, 0.060, 0.032), 0.96, 0.0)
	var bark := Mats.painted(Color(0.070, 0.049, 0.034), 0.95, 0.0)
	var snow := Mats.snow_cap()
	var gold := MeshFactory.mat(Color(1.00, 0.84, 0.38), 0.0, 0.30, Color(1.00, 0.74, 0.26), 16.0)
	var gift_red := Mats.painted(Color(0.420, 0.075, 0.070), 0.55, 0.15)
	var gift_green := Mats.painted(Color(0.075, 0.235, 0.115), 0.55, 0.15)
	var gift_cream := Mats.painted(Color(0.700, 0.620, 0.440), 0.40, 0.35)
	var ribbon := Mats.painted(Color(0.850, 0.720, 0.340), 0.35, 0.55)
	var gift_mats: Array = [gift_red, gift_green, gift_cream]

	var trunk_h := height * 0.20
	MeshFactory.cylinder(g, radius * 0.070, radius * 0.130, trunk_h, Vector3(0.0, trunk_h * 0.5, 0.0), bark, Vector3.ZERO, 10, "Trunk")
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.42
		MeshFactory.box(g, Vector3(radius * 0.22, 0.44, radius * 0.14),
			Vector3(cos(a) * radius * 0.12, 0.22, sin(a) * radius * 0.12), bark, Vector3(0.0, -a, 0.0), "RootFlare")

	for k in TREE_TIERS.size():
		var spec: Array = TREE_TIERS[k]
		var rf: float = spec[0]
		var bf: float = spec[1]
		var hf: float = spec[2]
		var r := radius * rf
		var base_y := height * bf
		var tier_h := height * hf
		var mat: Material = needle
		if k % 2 == 1:
			mat = needle_deep
		MeshFactory.cylinder(g, 0.0, r, tier_h, Vector3(0.0, base_y + tier_h * 0.5, 0.0), mat, Vector3.ZERO, 12, "Tier")
		if snowy:
			MeshFactory.cylinder(g, 0.0, r * 0.94, 0.80, Vector3(0.0, base_y + 0.40, 0.0), snow, Vector3.ZERO, 12, "TierSnow")

	# star topper: a lit core with four crossed arms
	var tip := height * 0.965
	var arm := radius * 0.20
	MeshFactory.sphere(g, radius * 0.070, Vector3(0.0, tip, 0.0), gold, Vector3(1.0, 1.0, 0.55), 12, "StarCore")
	MeshFactory.box(g, Vector3(0.16, arm * 2.0, 0.16), Vector3(0.0, tip, 0.0), gold, Vector3.ZERO, "StarArm")
	MeshFactory.box(g, Vector3(arm * 2.0, 0.16, 0.16), Vector3(0.0, tip, 0.0), gold, Vector3.ZERO, "StarArm")
	MeshFactory.box(g, Vector3(0.13, arm * 1.4, 0.13), Vector3(0.0, tip, 0.0), gold, Vector3(0.0, 0.0, PI * 0.25), "StarArm")
	MeshFactory.box(g, Vector3(arm * 1.4, 0.13, 0.13), Vector3(0.0, tip, 0.0), gold, Vector3(0.0, 0.0, PI * 0.25), "StarArm")

	# parcels in the snow at the foot
	var gifts := 2
	if radius > 6.0:
		gifts = 5
	for k in gifts:
		var a := rng.randf_range(0.0, TAU)
		var rr := rng.randf_range(radius * 0.46, radius * 0.86)
		var sz := Vector3(rng.randf_range(0.70, 1.60), rng.randf_range(0.50, 1.20), rng.randf_range(0.70, 1.50))
		var gp := Vector3(cos(a) * rr, sz.y * 0.5 + 0.04, sin(a) * rr)
		var yaw := rng.randf_range(0.0, PI)
		var gm: Material = gift_mats[k % gift_mats.size()]
		MeshFactory.box(g, sz, gp, gm, Vector3(0.0, yaw, 0.0), "Gift")
		MeshFactory.box(g, Vector3(sz.x * 1.03, sz.y * 1.03, sz.z * 0.16), gp, ribbon, Vector3(0.0, yaw, 0.0), "Ribbon")
		MeshFactory.box(g, Vector3(sz.x * 0.16, sz.y * 1.03, sz.z * 1.03), gp, ribbon, Vector3(0.0, yaw, 0.0), "Ribbon")

	# a low rail ring keeps the crowd off the big tree
	if radius > 6.0:
		var ring := radius + 2.8
		var post_mat := Mats.painted(Color(0.150, 0.112, 0.078), 0.95, 0.0)
		for k in 10:
			var a0 := TAU * float(k) / 10.0
			var p0 := Vector3(cos(a0) * ring, 0.0, sin(a0) * ring)
			MeshFactory.box(g, Vector3(0.15, 1.05, 0.15), p0 + Vector3(0.0, 0.52, 0.0), post_mat, Vector3(0.0, -a0, 0.0), "FencePost")
			if snowy:
				MeshFactory.box(g, Vector3(0.24, 0.07, 0.24), p0 + Vector3(0.0, 1.09, 0.0), snow, Vector3.ZERO, "FenceSnow")
		for k in 10:
			var a1 := TAU * float(k) / 10.0
			var a2 := TAU * float(k + 1) / 10.0
			var q0 := Vector3(cos(a1) * ring, 0.74, sin(a1) * ring)
			var q1 := Vector3(cos(a2) * ring, 0.74, sin(a2) * ring)
			_rail(g, q0, q1, 0.10, post_mat, "FenceRail")

	_tree_bulbs(bulbs, pos, height * 0.94, radius * 0.97, bulb_count, rng, 1.10 + height * 0.045)
	_lamp(g, Vector3(0.0, height * 0.30, 0.0), Color(1.00, 0.74, 0.42), 7.0 * night, 46.0)

# ------------------------------------------------------------------- chapel

static func _chapel(parent: Node3D, pos: Vector3, yaw: float, night: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Chapel"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)

	var stone := Mats.painted(Color(0.700, 0.686, 0.640), 0.92, 0.0)
	var stone_dark := Mats.painted(Color(0.430, 0.418, 0.392), 0.94, 0.0)
	var timber := Mats.painted(Color(0.115, 0.080, 0.058), 0.93, 0.0)
	var roof := Mats.painted(Color(0.130, 0.075, 0.070), 0.86, 0.05)
	var snow := Mats.snow_cap()
	var warm := Mats.warm_window(2.2)
	var gold := MeshFactory.mat(Color(0.900, 0.780, 0.460), 0.55, 0.32)

	var w := 9.6
	var d := 14.0
	var body_h := 5.4
	var wall_top := 0.60 + body_h

	MeshFactory.box(g, Vector3(w + 1.4, 0.60, d + 1.4), Vector3(0.0, 0.30, 0.0), Mats.concrete(), Vector3.ZERO, "Plinth")
	MeshFactory.box(g, Vector3(w, body_h, d), Vector3(0.0, 0.60 + body_h * 0.5, 0.0), stone, Vector3.ZERO, "Nave")
	MeshFactory.box(g, Vector3(w + 0.12, 0.55, d + 0.12), Vector3(0.0, 0.86, 0.0), stone_dark, Vector3.ZERO, "BaseCourse")
	MeshFactory.box(g, Vector3(w + 0.60, 0.34, d + 0.60), Vector3(0.0, wall_top + 0.02, 0.0), timber, Vector3.ZERO, "Eave")

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.55, body_h, 0.55),
				Vector3(sx * w * 0.5, 0.60 + body_h * 0.5, sz * d * 0.5), timber, Vector3.ZERO, "Quoin")
	for sx in [-1.0, 1.0]:
		for sz in [-3.4, 3.6]:
			MeshFactory.box(g, Vector3(0.70, 3.40, 1.10),
				Vector3(sx * (w * 0.5 + 0.14), 2.30, sz), stone_dark, Vector3.ZERO, "Buttress")

	var ridge := _gable_roof(g, w, d, wall_top - 0.10, 0.60, 0.32, roof, stone, snowy, "Roof")
	MeshFactory.box(g, Vector3(0.50, 0.34, d + 1.7), Vector3(0.0, ridge + 0.12, 0.0), timber, Vector3.ZERO, "RidgeBeam")
	if snowy:
		MeshFactory.box(g, Vector3(0.56, 0.10, d + 1.7), Vector3(0.0, ridge + 0.32, 0.0), snow, Vector3.ZERO, "RidgeSnow")

	# bell tower on the front face, belfry lit from inside
	var tower := Node3D.new()
	tower.position = Vector3(0.0, 0.0, d * 0.5 + 1.60)
	g.add_child(tower)
	MeshFactory.box(tower, Vector3(4.4, 0.55, 4.4), Vector3(0.0, 0.28, 0.0), stone_dark, Vector3.ZERO, "TowerFoot")
	MeshFactory.box(tower, Vector3(4.2, 10.0, 4.2), Vector3(0.0, 5.55, 0.0), stone, Vector3.ZERO, "Tower")
	for sz in [-1.0, 1.0]:
		MeshFactory.box(tower, Vector3(1.70, 2.10, 0.14), Vector3(0.0, 8.60, sz * 2.14), warm, Vector3.ZERO, "Belfry")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(tower, Vector3(0.14, 2.10, 1.70), Vector3(sx * 2.14, 8.60, 0.0), warm, Vector3.ZERO, "Belfry")
	MeshFactory.box(tower, Vector3(4.8, 0.30, 4.8), Vector3(0.0, 10.70, 0.0), timber, Vector3.ZERO, "TowerCap")
	MeshFactory.cylinder(tower, 0.0, 3.30, 5.60, Vector3(0.0, 13.65, 0.0), roof, Vector3(0.0, PI * 0.25, 0.0), 4, "Spire")
	if snowy:
		MeshFactory.cylinder(tower, 0.0, 3.36, 1.00, Vector3(0.0, 11.35, 0.0), snow, Vector3(0.0, PI * 0.25, 0.0), 4, "SpireSnow")
	MeshFactory.box(tower, Vector3(0.16, 1.90, 0.16), Vector3(0.0, 17.30, 0.0), gold, Vector3.ZERO, "Cross")
	MeshFactory.box(tower, Vector3(1.10, 0.16, 0.16), Vector3(0.0, 17.60, 0.0), gold, Vector3.ZERO, "Cross")

	# door, arch, steps, porch
	MeshFactory.box(tower, Vector3(1.90, 3.10, 0.24), Vector3(0.0, 2.15, 2.18), timber, Vector3.ZERO, "Door")
	MeshFactory.cylinder(tower, 0.95, 0.95, 0.24, Vector3(0.0, 3.70, 2.18), timber, Vector3(PI * 0.5, 0.0, 0.0), 14, "DoorArch")
	MeshFactory.box(tower, Vector3(3.60, 0.26, 2.10), Vector3(0.0, 4.90, 3.10), roof, Vector3(-0.18, 0.0, 0.0), "PorchRoof")
	if snowy:
		MeshFactory.box(tower, Vector3(3.60, 0.09, 2.10), Vector3(0.0, 5.06, 3.06), snow, Vector3(-0.18, 0.0, 0.0), "PorchSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(tower, Vector3(0.18, 4.70, 0.18), Vector3(sx * 1.58, 2.35, 3.95), timber, Vector3.ZERO, "PorchPost")
	MeshFactory.box(tower, Vector3(2.60, 0.22, 0.90), Vector3(0.0, 0.24, 2.90), stone_dark, Vector3.ZERO, "Step")
	MeshFactory.box(tower, Vector3(2.90, 0.18, 0.80), Vector3(0.0, 0.10, 3.60), stone_dark, Vector3.ZERO, "Step")

	# tall nave windows, warm, with dark reveals
	for sx in [-1.0, 1.0]:
		for sz in [-4.20, 4.20]:
			var zc: float = sz
			MeshFactory.box(g, Vector3(0.10, 2.70, 1.20), Vector3(sx * (w * 0.5 + 0.02), 3.40, zc), timber, Vector3.ZERO, "WindowReveal")
			MeshFactory.box(g, Vector3(0.10, 2.30, 0.92), Vector3(sx * (w * 0.5 + 0.08), 3.40, zc), warm, Vector3.ZERO, "Window")
	MeshFactory.cylinder(g, 1.15, 1.15, 0.18, Vector3(0.0, 7.70, -(d * 0.5 + 0.34)), warm, Vector3(PI * 0.5, 0.0, 0.0), 16, "RoseWindow")

	_lamp(g, Vector3(0.0, 3.40, 4.60), Color(1.00, 0.76, 0.46), 3.40 * night, 30.0)
	_lamp(tower, Vector3(0.0, 8.60, 0.0), Color(1.00, 0.72, 0.40), 1.90 * night, 20.0)

# ------------------------------------------------------------------ cabins

static func _cabin(parent: Node3D, pos: Vector3, yaw: float, w: float, d: float, h: float, night: float, snowy: bool, lit: bool) -> void:
	var g := Node3D.new()
	g.name = "Cabin"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)

	var log := Mats.painted(Color(0.215, 0.138, 0.088), 0.94, 0.0)
	var log_dark := Mats.painted(Color(0.128, 0.082, 0.054), 0.95, 0.0)
	var trim := Mats.painted(Color(0.330, 0.205, 0.128), 0.90, 0.0)
	var roof := Mats.painted(Color(0.155, 0.098, 0.086), 0.88, 0.0)
	var chimney := Mats.painted(Color(0.330, 0.318, 0.298), 0.94, 0.0)
	var snow := Mats.snow_cap()
	var pane := MeshFactory.mat(Color(0.155, 0.130, 0.105), 0.15, 0.20)
	if lit:
		pane = Mats.warm_window(1.45)

	MeshFactory.box(g, Vector3(w + 0.50, 0.36, d + 0.50), Vector3(0.0, 0.18, 0.0), Mats.concrete(), Vector3.ZERO, "Plinth")
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0.0, 0.36 + h * 0.5, 0.0), log, Vector3.ZERO, "Logs")
	for k in 3:
		var y := 0.66 + float(k) * (h / 3.20)
		MeshFactory.box(g, Vector3(w + 0.07, 0.10, d + 0.07), Vector3(0.0, y, 0.0), log_dark, Vector3.ZERO, "Course")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.34, h + 0.10, 0.34),
				Vector3(sx * w * 0.5, 0.36 + h * 0.5, sz * d * 0.5), trim, Vector3.ZERO, "Corner")

	var eave := 0.36 + h
	var ridge := _gable_roof(g, w, d, eave - 0.10, 0.52, 0.26, roof, log_dark, snowy, "Roof")

	# chimney proud of the ridge
	MeshFactory.box(g, Vector3(0.74, ridge - eave + 1.20, 0.74),
		Vector3(-w * 0.26, eave + (ridge - eave + 1.20) * 0.5, -d * 0.20), chimney, Vector3.ZERO, "Chimney")
	if snowy:
		MeshFactory.box(g, Vector3(0.84, 0.12, 0.84),
			Vector3(-w * 0.26, ridge + 1.26, -d * 0.20), snow, Vector3.ZERO, "ChimneySnow")

	# door, windows, porch on the +z face
	MeshFactory.box(g, Vector3(1.05, 2.15, 0.14), Vector3(w * 0.20, 1.44, d * 0.5 + 0.06), trim, Vector3.ZERO, "Door")
	MeshFactory.box(g, Vector3(0.16, 0.16, 0.10), Vector3(w * 0.20 + 0.36, 1.40, d * 0.5 + 0.14), Mats.steel(), Vector3.ZERO, "Handle")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(1.15, 0.95, 0.12),
			Vector3(sx * w * 0.30, 1.90, d * 0.5 + 0.07), pane, Vector3.ZERO, "Window")
		MeshFactory.box(g, Vector3(1.30, 1.10, 0.07),
			Vector3(sx * w * 0.30, 1.90, d * 0.5 + 0.02), log_dark, Vector3.ZERO, "WindowReveal")
	MeshFactory.box(g, Vector3(2.40, 0.20, 1.55), Vector3(w * 0.20, 2.98, d * 0.5 + 0.72), roof, Vector3(-0.14, 0.0, 0.0), "PorchRoof")
	if snowy:
		MeshFactory.box(g, Vector3(2.40, 0.09, 1.55), Vector3(w * 0.20, 3.12, d * 0.5 + 0.68), snow, Vector3(-0.14, 0.0, 0.0), "PorchSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.16, 2.55, 0.16),
			Vector3(w * 0.20 + sx * 0.92, 1.28, d * 0.5 + 1.34), trim, Vector3.ZERO, "PorchPost")
	MeshFactory.box(g, Vector3(1.50, 0.24, 0.80), Vector3(w * 0.20, 0.12, d * 0.5 + 0.78), Mats.concrete(), Vector3.ZERO, "Step")

	if lit:
		_lamp(g, Vector3(w * 0.20, 2.05, d * 0.5 + 0.55), Color(1.00, 0.78, 0.48), 1.80 * night, 13.0)

# -------------------------------------------------------------- roof helper

## Two slopes, a snow layer, a ridge, and stepped gable infill. Returns the
## ridge height above the parent's origin.
static func _gable_roof(parent: Node3D, width: float, depth: float, eave_y: float, pitch: float, thick: float, mat: Material, gable_mat: Material, snowy: bool, nm: String) -> float:
	var over := minf(0.75, width * 0.10)
	var half := width * 0.5 + over
	var slope := half / cos(pitch)
	var rise := half * tan(pitch)
	for sx in [-1.0, 1.0]:
		var rot: float = -pitch * sx
		var cen := Vector3(sx * half * 0.5, eave_y + rise * 0.5, 0.0)
		MeshFactory.box(parent, Vector3(slope + 0.12, thick, depth + over * 2.0), cen, mat, Vector3(0.0, 0.0, rot), nm)
		if snowy:
			MeshFactory.box(parent, Vector3(slope + 0.06, thick * 0.45, depth + over * 2.0 + 0.10),
				cen + Vector3(0.0, thick * 0.62, 0.0), Mats.snow_cap(), Vector3(0.0, 0.0, rot), nm + "Snow")
	MeshFactory.box(parent, Vector3(0.40, 0.26, depth + over * 2.0 + 0.20), Vector3(0.0, eave_y + rise + 0.06, 0.0), mat, Vector3.ZERO, nm + "Ridge")
	# stepped gable infill: each step stays inside the roof planes
	var prev := -0.06
	for s in 3:
		var top_h := rise * (0.42 + 0.27 * float(s))
		var hh := top_h - prev + 0.04
		var hw := (half - top_h / tan(pitch)) * 0.92
		for sz in [-1.0, 1.0]:
			var zb: float = sz * (depth * 0.5 - 0.06)
			MeshFactory.box(parent, Vector3(hw * 2.0, hh, 0.46), Vector3(0.0, eave_y + prev + hh * 0.5, zb), gable_mat, Vector3.ZERO, nm + "Gable")
		prev = top_h
	return eave_y + rise

# -------------------------------------------------------------------- lane

static func _lane(parent: Node3D, bulbs: Array, snowy: bool) -> void:
	var pts: Array = [
		Vector3(-386.0, 0.0, 126.0),
		Vector3(-330.0, 0.0, 106.0),
		Vector3(-274.0, 0.0, 86.0),
		Vector3(-252.0, 0.0, 72.0),
	]
	var posts: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		posts.append(_lamp_post(parent, a, snowy))
		posts.append(_lamp_post(parent, (a + b) * 0.5, snowy))
	posts.append(_lamp_post(parent, pts[pts.size() - 1], snowy))
	for i in posts.size() - 1:
		var p: Vector3 = posts[i]
		var q: Vector3 = posts[i + 1]
		_strand(bulbs, p, q, 0.70, 9, 1.20)
	_lamp(parent, Vector3(-318.0, 4.40, 96.0), Color(1.00, 0.76, 0.46), 2.20, 22.0)

static func _lamp_post(parent: Node3D, pos: Vector3, snowy: bool) -> Vector3:
	var g := Node3D.new()
	g.name = "LampPost"
	g.position = pos
	parent.add_child(g)
	var iron := Mats.painted(Color(0.075, 0.078, 0.080), 0.55, 0.55)
	var glow := MeshFactory.mat(Color(1.00, 0.80, 0.46), 0.0, 0.35, Color(1.00, 0.70, 0.34), 6.0)
	MeshFactory.box(g, Vector3(0.34, 0.18, 0.34), Vector3(0.0, 0.09, 0.0), Mats.concrete(), Vector3.ZERO, "Foot")
	MeshFactory.cylinder(g, 0.06, 0.10, 4.40, Vector3(0.0, 2.20, 0.0), iron, Vector3.ZERO, 8, "Pole")
	MeshFactory.box(g, Vector3(0.40, 0.52, 0.40), Vector3(0.0, 4.62, 0.0), glow, Vector3.ZERO, "Lantern")
	MeshFactory.cylinder(g, 0.0, 0.30, 0.26, Vector3(0.0, 5.00, 0.0), iron, Vector3(0.0, PI * 0.25, 0.0), 4, "Cap")
	if snowy:
		MeshFactory.cylinder(g, 0.30, 0.30, 0.05, Vector3(0.0, 5.16, 0.0), Mats.snow_cap(), Vector3.ZERO, 8, "CapSnow")
	return pos + Vector3(0.0, 4.62, 0.0)

# ------------------------------------------------------------- guard post

static func _guard_post(parent: Node3D, bulbs: Array, night: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "GuardPost"
	g.position = Vector3(170.0, 0.0, 34.0)
	g.rotation.y = -PI * 0.5
	parent.add_child(g)

	var log := Mats.painted(Color(0.230, 0.148, 0.094), 0.94, 0.0)
	var log_dark := Mats.painted(Color(0.135, 0.086, 0.056), 0.95, 0.0)
	var trim := Mats.painted(Color(0.345, 0.215, 0.132), 0.90, 0.0)
	var roof := Mats.painted(Color(0.160, 0.100, 0.088), 0.88, 0.0)
	var snow := Mats.snow_cap()
	var green := Mats.painted(Color(0.055, 0.150, 0.078), 0.92, 0.0)
	var red := Mats.painted(Color(0.490, 0.072, 0.062), 0.72, 0.05)

	var w := 6.2
	var d := 5.0
	var h := 2.9

	MeshFactory.box(g, Vector3(w + 0.60, 0.34, d + 0.60), Vector3(0.0, 0.17, 0.0), Mats.concrete(), Vector3.ZERO, "Plinth")
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0.0, 0.34 + h * 0.5, 0.0), log, Vector3.ZERO, "Logs")
	for k in 3:
		MeshFactory.box(g, Vector3(w + 0.07, 0.09, d + 0.07), Vector3(0.0, 0.62 + float(k) * 0.90, 0.0), log_dark, Vector3.ZERO, "Course")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.30, h + 0.10, 0.30),
				Vector3(sx * w * 0.5, 0.34 + h * 0.5, sz * d * 0.5), trim, Vector3.ZERO, "Corner")

	var eave := 0.34 + h
	var ridge := _gable_roof(g, w, d, eave - 0.10, 0.50, 0.24, roof, log_dark, snowy, "Roof")
	MeshFactory.cylinder(g, 0.13, 0.15, 1.30, Vector3(w * 0.30, ridge + 0.55, -d * 0.18), Mats.steel(), Vector3.ZERO, 8, "StovePipe")
	if snowy:
		MeshFactory.cylinder(g, 0.19, 0.19, 0.09, Vector3(w * 0.30, ridge + 1.22, -d * 0.18), snow, Vector3.ZERO, 8, "StoveSnow")

	# door with a wreath, warm window, porch
	MeshFactory.box(g, Vector3(1.02, 2.12, 0.14), Vector3(0.0, 1.40, d * 0.5 + 0.06), trim, Vector3.ZERO, "Door")
	MeshFactory.box(g, Vector3(1.16, 1.02, 0.12), Vector3(-w * 0.30, 1.78, d * 0.5 + 0.07), Mats.warm_window(1.60), Vector3.ZERO, "Window")
	MeshFactory.box(g, Vector3(1.34, 1.18, 0.07), Vector3(-w * 0.30, 1.78, d * 0.5 + 0.02), log_dark, Vector3.ZERO, "WindowReveal")

	var wr := Vector3(0.0, 1.72, d * 0.5 + 0.20)
	MeshFactory.torus(g, 0.30, 0.49, wr, green, Vector3(PI * 0.5, 0.0, 0.0), "Wreath")
	for k in 4:
		var a := -PI * 0.72 + float(k) * 0.48
		MeshFactory.sphere(g, 0.055, wr + Vector3(cos(a) * 0.40, sin(a) * 0.40, 0.04), red, Vector3.ONE, 6, "Berry")
	MeshFactory.box(g, Vector3(0.26, 0.18, 0.07), wr + Vector3(0.0, -0.46, 0.05), red, Vector3(0.0, 0.0, 0.40), "Bow")
	MeshFactory.box(g, Vector3(0.26, 0.18, 0.07), wr + Vector3(0.0, -0.46, 0.05), red, Vector3(0.0, 0.0, -0.40), "Bow")

	MeshFactory.box(g, Vector3(2.60, 0.20, 1.45), Vector3(0.0, 2.92, d * 0.5 + 0.68), roof, Vector3(-0.14, 0.0, 0.0), "PorchRoof")
	if snowy:
		MeshFactory.box(g, Vector3(2.60, 0.09, 1.45), Vector3(0.0, 3.06, d * 0.5 + 0.64), snow, Vector3(-0.14, 0.0, 0.0), "PorchSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.16, 2.50, 0.16),
			Vector3(sx * 1.10, 1.25, d * 0.5 + 1.26), trim, Vector3.ZERO, "PorchPost")
	MeshFactory.box(g, Vector3(1.60, 0.22, 0.80), Vector3(0.0, 0.11, d * 0.5 + 0.72), Mats.concrete(), Vector3.ZERO, "Step")

	# bench under the window, lantern on a bracket
	MeshFactory.box(g, Vector3(1.90, 0.12, 0.46), Vector3(-w * 0.30, 0.62, d * 0.5 + 0.62), trim, Vector3.ZERO, "Bench")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.12, 0.52, 0.40), Vector3(-w * 0.30 + sx * 0.82, 0.34, d * 0.5 + 0.62), log_dark, Vector3.ZERO, "BenchLeg")
	MeshFactory.box(g, Vector3(0.10, 0.10, 0.10), Vector3(1.05, 2.60, d * 0.5 + 0.50), Mats.steel(), Vector3.ZERO, "LanternBracket")
	MeshFactory.box(g, Vector3(0.28, 0.38, 0.28), Vector3(1.05, 2.32, d * 0.5 + 0.50),
		MeshFactory.mat(Color(1.00, 0.80, 0.46), 0.0, 0.35, Color(1.00, 0.70, 0.34), 7.0), Vector3.ZERO, "Lantern")
	_lamp(g, Vector3(0.0, 2.10, d * 0.5 + 0.90), Color(1.00, 0.78, 0.48), 2.40 * night, 15.0)

	# cleared path out to the apron
	var path := Mats.painted(Color(0.400, 0.430, 0.470), 0.95, 0.0)
	MeshFactory.box(g, Vector3(1.90, 0.03, 9.00), Vector3(0.0, 0.035, d * 0.5 + 5.20), path, Vector3.ZERO, "Path")
	MeshFactory.box(g, Vector3(1.60, 0.03, 3.20), Vector3(-3.60, 0.035, d * 0.5 + 2.20), path, Vector3(0.0, 0.35, 0.0), "Path")

	# a short light string from the porch out to a yard pole
	var yard_pole := Vector3(6.40, 0.0, d * 0.5 + 6.40)
	MeshFactory.cylinder(g, 0.07, 0.11, 3.00, yard_pole + Vector3(0.0, 1.50, 0.0), Mats.steel(), Vector3.ZERO, 8, "YardPole")
	if snowy:
		MeshFactory.cylinder(g, 0.20, 0.20, 0.05, yard_pole + Vector3(0.0, 3.02, 0.0), Mats.snow_cap(), Vector3.ZERO, 8, "YardPoleSnow")
	_strand(bulbs, Vector3(0.0, 3.40, d * 0.5 + 1.60), yard_pole + Vector3(0.0, 2.85, 0.0), 0.55, 9, 1.15)

# ---------------------------------------------------------------- wood shed

static func _wood_shed(parent: Node3D, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "WoodShed"
	g.position = Vector3(166.0, 0.0, 62.0)
	g.rotation.y = 0.24
	parent.add_child(g)
	var post_mat := Mats.painted(Color(0.165, 0.118, 0.078), 0.95, 0.0)
	var plank := Mats.painted(Color(0.255, 0.170, 0.105), 0.93, 0.0)
	var roof := Mats.painted(Color(0.122, 0.078, 0.066), 0.90, 0.02)
	var snow := Mats.snow_cap()

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.16, 2.35, 0.16), Vector3(sx * 1.90, 1.18, sz * 2.00), post_mat, Vector3.ZERO, "Post")
	MeshFactory.box(g, Vector3(4.20, 2.10, 0.12), Vector3(0.0, 1.10, -2.06), plank, Vector3.ZERO, "BackWall")
	MeshFactory.box(g, Vector3(4.60, 0.16, 4.40), Vector3(0.0, 2.46, 0.10), roof, Vector3(-0.20, 0.0, 0.0), "Roof")
	if snowy:
		MeshFactory.box(g, Vector3(4.60, 0.10, 4.42), Vector3(0.0, 2.60, 0.06), snow, Vector3(-0.20, 0.0, 0.0), "RoofSnow")
	# stacked cord wood, ends facing out
	var log_mat := Mats.painted(Color(0.340, 0.235, 0.140), 0.95, 0.0)
	for row in 3:
		for k in 7:
			var x := -1.60 + float(k) * 0.40
			var y := 0.20 + float(row) * 0.36
			MeshFactory.cylinder(g, 0.17, 0.17, 1.40, Vector3(x, y, 0.10), log_mat, Vector3(PI * 0.5, 0.0, 0.0), 7, "Log")
	MeshFactory.box(g, Vector3(1.50, 0.60, 1.00), Vector3(2.70, 0.32, 0.60), plank, Vector3(0.0, 0.22, 0.0), "Crate")

# --------------------------------------------------------- taxiway tree

static func _taxiway_tree(parent: Node3D, bulbs: Array, night: float, snowy: bool, rng: RandomNumberGenerator) -> void:
	_lit_tree(parent, Vector3(-170.0, 0.0, 16.0), 13.0, 4.6, 24, bulbs, night, snowy, rng)

# ------------------------------------------------------------------ fences

static func _apron_fence(parent: Node3D, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "YardFence"
	parent.add_child(g)
	var wood := Mats.painted(Color(0.170, 0.120, 0.082), 0.95, 0.0)
	var snow := Mats.snow_cap()
	var runs: Array = [
		[Vector3(178.0, 0.0, -62.0), Vector3(178.0, 0.0, 124.0)],
		[Vector3(-178.0, 0.0, 26.0), Vector3(-178.0, 0.0, 124.0)],
	]
	var total := 90
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.15, 1.15, 0.15)
	var post_mm := MultiMesh.new()
	post_mm.transform_format = MultiMesh.TRANSFORM_3D
	post_mm.mesh = post_mesh
	post_mm.instance_count = total
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(0.24, 0.07, 0.24)
	var cap_mm := MultiMesh.new()
	cap_mm.transform_format = MultiMesh.TRANSFORM_3D
	cap_mm.mesh = cap_mesh
	cap_mm.instance_count = total

	var idx := 0
	for run in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var span := a.distance_to(b)
		var steps := int(span / 4.40) + 1
		for k in steps:
			if idx >= total:
				break
			var t := 0.0
			if steps > 1:
				t = float(k) / float(steps - 1)
			var p := a.lerp(b, t)
			post_mm.set_instance_transform(idx, Transform3D(Basis(), p + Vector3(0.0, 0.58, 0.0)))
			cap_mm.set_instance_transform(idx, Transform3D(Basis(), p + Vector3(0.0, 1.18, 0.0)))
			idx += 1
		var mid := (a + b) * 0.5
		var yaw := atan2(-(b.z - a.z), b.x - a.x)
		for ry in [0.52, 0.98]:
			MeshFactory.box(g, Vector3(span, 0.11, 0.07), mid + Vector3(0.0, float(ry), 0.0), wood, Vector3(0.0, yaw, 0.0), "Rail")
		if snowy:
			MeshFactory.box(g, Vector3(0.80, 0.20, span), mid + Vector3(0.0, 0.08, 0.0), snow, Vector3(0.0, yaw, 0.0), "FenceDrift")

	post_mm.visible_instance_count = idx
	cap_mm.visible_instance_count = idx
	var pairs: Array = [[post_mm, wood]]
	if snowy:
		pairs.append([cap_mm, snow])
	for pair in pairs:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(mmi)

# ---------------------------------------------------------------- hangars

static func _hangars(parent: Node3D, bulbs: Array) -> void:
	var green := Mats.painted(Color(0.055, 0.150, 0.078), 0.92, 0.0)
	var red := Mats.painted(Color(0.490, 0.072, 0.062), 0.72, 0.05)
	var doors: Array = [
		Vector3(-108.0, 0.0, -141.40),
		Vector3(0.0, 0.0, -149.40),
		Vector3(108.0, 0.0, -141.40),
	]
	for d in doors:
		var p: Vector3 = d
		var c := p + Vector3(0.0, 5.15, 0.0)
		MeshFactory.torus(parent, 0.74, 1.04, c, green, Vector3(PI * 0.5, 0.0, 0.0), "Wreath")
		for k in 5:
			var a := -PI * 0.80 + float(k) * 0.40
			MeshFactory.sphere(parent, 0.085, c + Vector3(cos(a) * 0.89, sin(a) * 0.89, 0.07), red, Vector3.ONE, 6, "Berry")
		MeshFactory.box(parent, Vector3(0.44, 0.30, 0.10), c + Vector3(0.0, -0.99, 0.07), red, Vector3(0.0, 0.0, 0.38), "Bow")
		MeshFactory.box(parent, Vector3(0.44, 0.30, 0.10), c + Vector3(0.0, -0.99, 0.07), red, Vector3(0.0, 0.0, -0.38), "Bow")
		_strand(bulbs, p + Vector3(-13.50, 7.55, 0.12), p + Vector3(13.50, 7.55, 0.12), 0.55, 14, 1.25)

static func _apron_strands(_parent: Node3D, bulbs: Array) -> void:
	_strand(bulbs, Vector3(-46.0, 12.55, 32.0), Vector3(48.0, 12.55, 28.0), 3.20, 30, 1.45)
	_strand(bulbs, Vector3(-52.0, 12.55, -44.0), Vector3(52.0, 12.55, -40.0), 3.20, 30, 1.45)

# ---------------------------------------------------------------- snowmen

static func _snowmen(parent: Node3D, snowy: bool) -> void:
	if not snowy:
		return
	_snowman(parent, Vector3(162.0, 0.0, 92.0), -0.90, 1.00)
	_snowman(parent, Vector3(-164.0, 0.0, 104.0), 2.20, 0.82)

static func _snowman(parent: Node3D, pos: Vector3, yaw: float, scale_f: float) -> void:
	var g := Node3D.new()
	g.name = "Snowman"
	g.position = pos
	g.rotation.y = yaw
	g.scale = Vector3(scale_f, scale_f, scale_f)
	parent.add_child(g)

	var snow := Mats.snow_cap()
	var coal := MeshFactory.mat(Color(0.030, 0.030, 0.034), 0.15, 0.45)
	var carrot := Mats.painted(Color(0.620, 0.280, 0.060), 0.80, 0.05)
	var scarf := Mats.painted(Color(0.470, 0.080, 0.075), 0.92, 0.0)
	var twig := Mats.painted(Color(0.115, 0.082, 0.052), 0.95, 0.0)
	var hat := Mats.painted(Color(0.085, 0.090, 0.098), 0.70, 0.20)

	MeshFactory.sphere(g, 0.62, Vector3(0.0, 0.58, 0.0), snow, Vector3(1.0, 0.94, 1.0), 14, "Body")
	MeshFactory.sphere(g, 0.42, Vector3(0.0, 1.42, 0.0), snow, Vector3(1.0, 0.96, 1.0), 14, "Torso")
	MeshFactory.sphere(g, 0.31, Vector3(0.0, 2.02, 0.0), snow, Vector3(1.0, 0.98, 1.0), 14, "Head")
	MeshFactory.sphere(g, 0.050, Vector3(-0.12, 2.10, 0.29), coal, Vector3.ONE, 6, "Eye")
	MeshFactory.sphere(g, 0.050, Vector3(0.12, 2.10, 0.29), coal, Vector3.ONE, 6, "Eye")
	for k in 4:
		MeshFactory.sphere(g, 0.030, Vector3(-0.13 + float(k) * 0.087, 1.92, 0.245), coal, Vector3.ONE, 6, "Mouth")
	MeshFactory.cylinder(g, 0.0, 0.085, 0.46, Vector3(0.0, 2.02, 0.50), carrot, Vector3(PI * 0.5, 0.0, 0.0), 7, "Nose")
	MeshFactory.box(g, Vector3(0.68, 0.13, 0.68), Vector3(0.0, 1.72, 0.0), scarf, Vector3.ZERO, "Scarf")
	MeshFactory.box(g, Vector3(0.17, 0.52, 0.10), Vector3(0.20, 1.48, 0.32), scarf, Vector3(0.10, 0.0, 0.10), "ScarfTail")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.055, 0.055, 0.98), Vector3(sx * 0.72, 1.46, 0.0), twig, Vector3(0.0, 0.0, sx * 0.55), "Arm")
	MeshFactory.cylinder(g, 0.30, 0.30, 0.34, Vector3(0.0, 2.38, 0.0), hat, Vector3.ZERO, 12, "Hat")
	MeshFactory.cylinder(g, 0.45, 0.45, 0.055, Vector3(0.0, 2.21, 0.0), hat, Vector3.ZERO, 12, "HatBrim")
	MeshFactory.box(g, Vector3(0.26, 0.06, 0.26), Vector3(0.0, 2.56, 0.0), Mats.snow_cap(), Vector3.ZERO, "HatSnow")

# ------------------------------------------------------------- foreground

static func _foreground_clutter(parent: Node3D, bulbs: Array, night: float, snowy: bool) -> void:
	_sled(parent, Vector3(164.0, 0.0, 20.0), 0.72, snowy)
	_crates(parent, Vector3(-166.0, 0.0, 84.0), 0.40, snowy)
	_barrels(parent, Vector3(172.0, 0.0, -30.0), -0.30, snowy)
	# a hand lantern on the crate stack and its pool of light
	_lamp(parent, Vector3(-166.0, 1.30, 84.0), Color(1.00, 0.78, 0.46), 1.70 * night, 12.0)
	var glow := MeshFactory.mat(Color(1.00, 0.80, 0.46), 0.0, 0.35, Color(1.00, 0.70, 0.34), 6.0)
	MeshFactory.box(parent, Vector3(0.26, 0.34, 0.26), Vector3(-166.0, 1.16, 84.0), glow, Vector3.ZERO, "HandLantern")

static func _sled(parent: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Sled"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var wood := Mats.painted(Color(0.300, 0.190, 0.115), 0.90, 0.0)
	var iron := Mats.painted(Color(0.110, 0.115, 0.120), 0.55, 0.55)
	var snow := Mats.snow_cap()
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.10, 0.10, 2.60), Vector3(sx * 0.52, 0.09, 0.0), iron, Vector3.ZERO, "Runner")
		MeshFactory.box(g, Vector3(0.10, 0.55, 0.10), Vector3(sx * 0.52, 0.36, 0.60), iron, Vector3.ZERO, "Strut")
		MeshFactory.box(g, Vector3(0.10, 0.30, 0.10), Vector3(sx * 0.52, 0.52, -0.90), iron, Vector3.ZERO, "Strut")
		MeshFactory.box(g, Vector3(0.11, 0.62, 0.11), Vector3(sx * 0.52, 0.52, -1.14), iron, Vector3(-0.70, 0.0, 0.0), "Curl")
	MeshFactory.box(g, Vector3(1.20, 0.10, 2.30), Vector3(0.0, 0.66, -0.05), wood, Vector3.ZERO, "Deck")
	for k in 4:
		MeshFactory.box(g, Vector3(1.22, 0.07, 0.12), Vector3(0.0, 0.74, -0.95 + float(k) * 0.58), wood, Vector3.ZERO, "Slat")
	MeshFactory.box(g, Vector3(1.10, 0.34, 0.12), Vector3(0.0, 0.86, 1.04), wood, Vector3.ZERO, "Back")
	if snowy:
		MeshFactory.box(g, Vector3(1.16, 0.06, 2.10), Vector3(0.0, 0.80, -0.10), snow, Vector3.ZERO, "SledSnow")

static func _crates(parent: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Crates"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var wood := Mats.painted(Color(0.255, 0.175, 0.102), 0.94, 0.0)
	var stencil := Mats.painted(Color(0.400, 0.330, 0.150), 0.90, 0.0)
	var snow := Mats.snow_cap()
	var specs: Array = [
		[Vector3(0.0, 0.0, 0.0), Vector3(1.30, 0.80, 1.05), 0.10],
		[Vector3(0.05, 0.80, -0.05), Vector3(1.05, 0.70, 0.92), -0.18],
		[Vector3(1.45, 0.0, 0.30), Vector3(0.95, 0.62, 0.85), 0.34],
	]
	for spec in specs:
		var p: Vector3 = spec[0]
		var sz: Vector3 = spec[1]
		var r: float = spec[2]
		MeshFactory.box(g, sz, p + Vector3(0.0, sz.y * 0.5, 0.0), wood, Vector3(0.0, r, 0.0), "Crate")
		MeshFactory.box(g, Vector3(sz.x * 1.02, 0.09, sz.z * 1.02), p + Vector3(0.0, sz.y * 0.62, 0.0), stencil, Vector3(0.0, r, 0.0), "Band")
		if snowy:
			MeshFactory.box(g, Vector3(sz.x * 0.94, 0.06, sz.z * 0.94), p + Vector3(0.0, sz.y + 0.03, 0.0), snow, Vector3(0.0, r, 0.0), "CrateSnow")
	MeshFactory.box(g, Vector3(1.60, 0.10, 1.10), Vector3(0.70, 0.05, 0.15), Mats.painted(Color(0.300, 0.240, 0.160), 0.96, 0.0), Vector3(0.0, 0.10, 0.0), "Pallet")

static func _barrels(parent: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Barrels"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var drum := Mats.painted(Color(0.215, 0.235, 0.195), 0.78, 0.30)
	var rust := Mats.painted(Color(0.310, 0.200, 0.115), 0.92, 0.10)
	var snow := Mats.snow_cap()
	var spots: Array = [
		[Vector3(0.0, 0.0, 0.0), drum],
		[Vector3(0.95, 0.0, 0.10), rust],
		[Vector3(0.45, 0.0, 1.05), drum],
	]
	for spot in spots:
		var p: Vector3 = spot[0]
		var m: Material = spot[1]
		MeshFactory.cylinder(g, 0.42, 0.42, 1.10, p + Vector3(0.0, 0.55, 0.0), m, Vector3.ZERO, 12, "Drum")
		if snowy:
			MeshFactory.cylinder(g, 0.44, 0.44, 0.06, p + Vector3(0.0, 1.12, 0.0), snow, Vector3.ZERO, 12, "DrumSnow")
	MeshFactory.cylinder(g, 0.42, 0.42, 1.10, Vector3(2.10, 0.42, 0.55), rust, Vector3(0.0, 0.40, PI * 0.5), 12, "DrumDown")

# ------------------------------------------------------------- snow piles

static func _snow_piles(parent: Node3D, rng: RandomNumberGenerator, snowy: bool) -> void:
	if not snowy:
		return
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	var spots: Array = [
		Vector3(158.0, 0.0, 48.0), Vector3(174.0, 0.0, 74.0), Vector3(168.0, 0.0, -6.0),
		Vector3(-158.0, 0.0, 4.0), Vector3(-172.0, 0.0, 44.0), Vector3(-156.0, 0.0, 118.0),
		Vector3(-282.0, 0.0, 56.0), Vector3(-336.0, 0.0, 88.0), Vector3(-300.0, 0.0, 134.0),
		Vector3(-360.0, 0.0, 130.0), Vector3(-256.0, 0.0, 96.0), Vector3(-390.0, 0.0, 74.0),
		Vector3(-268.0, 0.0, 30.0), Vector3(-330.0, 0.0, 40.0),
	]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var p: Vector3 = spots[i]
		var basis := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(
			Vector3(rng.randf_range(2.40, 5.60), rng.randf_range(0.30, 0.78), rng.randf_range(1.70, 4.20)))
		mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0.0, -0.10, 0.0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "SnowPiles"
	mmi.multimesh = mm
	mmi.material_override = Mats.snow_cap()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

# ------------------------------------------------------------- far hamlet

static func _far_hamlet(parent: Node3D, bulbs: Array, noise: FastNoiseLite) -> void:
	var g := Node3D.new()
	g.name = "FarHamlet"
	parent.add_child(g)
	var specs: Array = [
		[Vector3(-432.0, 0.0, 486.0), 0.55, 11.0, 8.0, 5.0],
		[Vector3(-486.0, 0.0, 528.0), 1.35, 9.0, 7.0, 4.4],
		[Vector3(-506.0, 0.0, 462.0), 2.15, 12.0, 8.5, 5.4],
		[Vector3(-560.0, 0.0, 574.0), 0.20, 10.0, 7.5, 4.6],
		[Vector3(-596.0, 0.0, 512.0), 1.80, 8.5, 6.5, 4.2],
		[Vector3(-648.0, 0.0, 596.0), 0.90, 11.5, 8.0, 5.0],
	]
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3.ONE
	var wall_mm := MultiMesh.new()
	wall_mm.transform_format = MultiMesh.TRANSFORM_3D
	wall_mm.mesh = wall_mesh
	wall_mm.instance_count = specs.size()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3.ONE
	var roof_mm := MultiMesh.new()
	roof_mm.transform_format = MultiMesh.TRANSFORM_3D
	roof_mm.mesh = roof_mesh
	roof_mm.instance_count = specs.size()

	for i in specs.size():
		var spec: Array = specs[i]
		var p: Vector3 = spec[0]
		var yaw: float = spec[1]
		var w: float = spec[2]
		var d: float = spec[3]
		var h: float = spec[4]
		p.y = _terrain_h(noise, p.x, p.z) - 0.30
		var basis := Basis(Vector3.UP, yaw)
		wall_mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3(w, h, d)), p + Vector3(0.0, h * 0.5, 0.0)))
		var rb := Basis(Vector3.UP, yaw).scaled(Vector3(w * 1.16, 0.70, d * 1.20))
		roof_mm.set_instance_transform(i, Transform3D(rb, p + Vector3(0.0, h + 0.28, 0.0)))
		# two lit windows on the long face
		for k in 2:
			var off := basis * Vector3(-w * 0.22 + float(k) * w * 0.44, h * 0.55, d * 0.5 + 0.12)
			bulbs.append([p + off, 2.60, Color(1.00, 0.74, 0.40)])

	var wall_mi := MultiMeshInstance3D.new()
	wall_mi.multimesh = wall_mm
	wall_mi.material_override = Mats.painted(Color(0.145, 0.095, 0.070), 0.94, 0.0)
	wall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(wall_mi)
	var roof_mi := MultiMeshInstance3D.new()
	roof_mi.multimesh = roof_mm
	roof_mi.material_override = Mats.snow_cap()
	roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(roof_mi)

	# a chapel spire that carries the hamlet silhouette
	var spire_base := Vector3(-516.0, 0.0, 546.0)
	spire_base.y = _terrain_h(noise, spire_base.x, spire_base.z) - 0.30
	MeshFactory.box(g, Vector3(4.0, 13.0, 4.0), spire_base + Vector3(0.0, 6.50, 0.0), Mats.painted(Color(0.165, 0.110, 0.080), 0.94, 0.0), Vector3(0.0, 0.30, 0.0), "FarTower")
	MeshFactory.cylinder(g, 0.0, 2.70, 6.00, spire_base + Vector3(0.0, 15.90, 0.0), Mats.snow_cap(), Vector3(0.0, PI * 0.20, 0.0), 4, "FarSpire")
	bulbs.append([spire_base + Vector3(0.0, 9.40, 2.10), 2.20, Color(1.00, 0.72, 0.38)])

# --------------------------------------------------------------- helpers

static func _rail(parent: Node3D, p0: Vector3, p1: Vector3, height: float, mat: Material, nm: String) -> void:
	var span := p0.distance_to(p1)
	if span < 0.01:
		return
	var mid := (p0 + p1) * 0.5
	var yaw := atan2(-(p1.z - p0.z), p1.x - p0.x)
	MeshFactory.box(parent, Vector3(span, height, 0.07), mid, mat, Vector3(0.0, yaw, 0.0), nm)

static func _wood_stack(parent: Node3D, pos: Vector3, yaw: float, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "WoodStack"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var log_mat := Mats.painted(Color(0.340, 0.235, 0.140), 0.95, 0.0)
	var snow := Mats.snow_cap()
	for row in 3:
		for k in 4:
			var z := -0.60 + float(k) * 0.40
			var y := 0.20 + float(row) * 0.36
			MeshFactory.cylinder(g, 0.17, 0.17, 2.40, Vector3(0.0, y, z), log_mat, Vector3(0.0, 0.0, PI * 0.5), 7, "Log")
	if snowy:
		MeshFactory.box(g, Vector3(2.90, 0.10, 1.90), Vector3(0.0, 1.42, 0.0), snow, Vector3.ZERO, "LogSnow")

static func _terrain_h(noise: FastNoiseLite, x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 34.0 * smoothstep(480.0, 1400.0, Vector2(x, z).length())

static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
	if energy <= 0.02:
		return
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)
