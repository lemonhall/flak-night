extends RefCounted
## MAP 05 — 黎明海岸 / Dawn Coast.
##
## Theme slot 5 (EnvBuilder.THEMES[4], "日本海岸") rebuilt as a dawn coastal
## airfield: a great vermilion torii standing in the shallows on the north
## axis, a stone causeway and stone lanterns leading out through a smaller
## first gate, a shrine precinct on the headland to the west, black pine
## groves, a rocky shore, a timber jetty with fishing boats, and a low red sun
## rising right behind the great gate.
##
## Everything is procedural; only the shared textures are reused. Every prop is
## anchored with ground_h(), a replica of the height field the shared terrain
## mesh is built from, so nothing floats above or sinks into the ground.

# ---------------------------------------------------------------- axis
# The gate axis: north-north-west, so the torii stands on the runway centre
# line extended out to sea and the sun rises behind it.
const AXIS := Vector3(-0.300, 0.0, 0.954)
const SIDE := Vector3(0.954, 0.0, 0.300)

const SHORE_START := 258.0
const SHORE_END := 440.0

# ---------------------------------------------------------------- palette
const C_RED := Color(0.640, 0.115, 0.080)
const C_RED_DK := Color(0.375, 0.062, 0.050)
const C_RED_WET := Color(0.245, 0.050, 0.044)
const C_LACQUER := Color(0.058, 0.052, 0.048)
const C_WOOD := Color(0.205, 0.135, 0.082)
const C_WOOD_DK := Color(0.098, 0.072, 0.052)
const C_WOOD_GREY := Color(0.185, 0.165, 0.132)
const C_STONE := Color(0.335, 0.330, 0.300)
const C_STONE_DK := Color(0.150, 0.155, 0.148)
const C_STONE_LT := Color(0.455, 0.445, 0.400)
const C_MOSS := Color(0.082, 0.112, 0.068)
const C_PINE := Color(0.046, 0.070, 0.046)
const C_TRUNK := Color(0.112, 0.090, 0.072)
const C_ROPE := Color(0.320, 0.290, 0.210)
const C_BOAT := Color(0.300, 0.215, 0.140)
const C_BOAT_DK := Color(0.140, 0.102, 0.072)
const C_NET := Color(0.185, 0.190, 0.150)
const C_RUST := Color(0.290, 0.150, 0.072)
const C_PAPER := Color(0.720, 0.690, 0.610)

# ================================================================ theme patch
static func patch() -> Dictionary:
	return {
		"name": "黎明海岸",
		"sky_top": Color(0.025, 0.050, 0.130),
		"sky_horizon": Color(0.550, 0.300, 0.260),
		"star": 0.35,
		"cloud": 0.42,
		"sun_dir": Vector3(-0.296, 0.158, 0.942),
		"sun_color": Color(1.0, 0.580, 0.380),
		"sun_energy": 1.50,
		"fog_color": Color(0.300, 0.200, 0.210),
		"fog_density": 0.00010,
		"ambient": 1.35,
		"daylight": 0.45,
		"ground": Color(0.155, 0.165, 0.115),
		"ground_rough": 0.955,
		"ground_tex": "res://textures/grass_albedo.png",
		"veg": "pines",
		"snow": false,
		"water": true,
		"searchlights": 0,
		"wall": Color(0.255, 0.228, 0.182),
		"roof": Color(0.210, 0.148, 0.112),
		"landmark": "none",
	}

# ==================================================================== decorate
static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5505
	var g := Node3D.new()
	g.name = "Map05DawnCoast"
	root.add_child(g)

	var daylight := clampf(float(th.get("daylight", 0.34)), 0.0, 1.0)
	var night := 1.0 - daylight * 0.62

	# the gate composition
	var shore := _shore_t()
	# clear the shared pine layer out of the precinct and off the sight line
	_clear_pines(root, Vector3(-124.0, 0.0, 210.0), 21.0)
	_clear_pines(root, Vector3(174.0, 0.0, 244.0), 19.0)
	var ct := 196.0
	while ct < 330.0:
		_clear_pines(root, AXIS * ct, 11.0)
		ct += 9.0

	_great_torii(g, shore + 5.0)
	_approach_path(g, shore + 13.0, rng)
	_first_gate(g, 214.0)
	_path_lanterns(g, 226.0, 248.0, 270.0, 290.0, night)
	_shrine(g, night)

	# the coast itself
	_shore_rocks(g, rng)
	_torii_footing_rocks(g, shore, rng)
	_pine_groves(g, rng)
	_jetty(g, night)

	# foreground clutter on the west apron edge
	_apron_edge(g, rng, night)

# =========================================================== terrain sampling
static var _field_noise: FastNoiseLite = null

static func _sampler() -> FastNoiseLite:
	if _field_noise == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.0022
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 4
		_field_noise = n
	return _field_noise

## EnvBuilder._terrain_mesh() height at a raw sample point (before the -0.06).
static func _analytic(x: float, z: float) -> float:
	var d := sqrt(x * x + z * z)
	var coast := smoothstep(300.0, 390.0, d)
	return _sampler().get_noise_2d(x, z) * 7.0 * smoothstep(120.0, 290.0, d) - coast * 11.0

## Visible ground height: the shared mesh is a 56x56 grid over 900 m, so the
## real surface is the flat-shaded interpolation of its four cell corners.
static func ground_h(x: float, z: float) -> float:
	var step := 900.0 / 56.0
	var gx := floorf((x + 450.0) / step)
	var gz := floorf((z + 450.0) / step)
	var x0 := -450.0 + gx * step
	var z0 := -450.0 + gz * step
	var u := clampf((x - x0) / step, 0.0, 1.0)
	var v := clampf((z - z0) / step, 0.0, 1.0)
	var h00 := _analytic(x0, z0)
	var h10 := _analytic(x0 + step, z0)
	var h01 := _analytic(x0, z0 + step)
	var h11 := _analytic(x0 + step, z0 + step)
	var h := 0.0
	if u + v <= 1.0:
		h = h00 + u * (h10 - h00) + v * (h01 - h00)
	else:
		h = h11 + (1.0 - u) * (h01 - h11) + (1.0 - v) * (h10 - h11)
	return h - 0.06

## Walk out along the gate axis until the ground drops under the waterline.
static func _shore_t() -> float:
	var t := SHORE_START
	while t < SHORE_END:
		var p := AXIS * t
		if ground_h(p.x, p.z) < -0.60:
			return t
		t += 1.5
	return 336.0

## Walk out along an arbitrary bearing until the waterline.
static func _shore_on(dir: Vector3) -> Vector3:
	var r := 250.0
	while r < SHORE_END:
		var p := dir * r
		if ground_h(p.x, p.z) < -0.60:
			return p
		r += 1.5
	return dir * 336.0

# ================================================================ great torii
## A myojin-style gate, 19.4 m to the kasagi, standing with both feet in the
## water. Built in a local frame: +X along the span, +Z out to sea.
static func _great_torii(parent: Node3D, t: float) -> void:
	var centre := AXIS * t
	var foot_l := centre - SIDE * 11.0
	var foot_r := centre + SIDE * 11.0
	var yb := minf(ground_h(foot_l.x, foot_l.z), ground_h(foot_r.x, foot_r.z))

	var g := Node3D.new()
	g.name = "GreatTorii"
	g.transform = Transform3D(Basis(SIDE, Vector3.UP, AXIS), Vector3(centre.x, yb + 0.02, centre.z))
	parent.add_child(g)

	var red := Mats.painted(C_RED, 0.74, 0.06)
	var red_dk := Mats.painted(C_RED_DK, 0.80, 0.05)
	var red_wet := Mats.painted(C_RED_WET, 0.52, 0.20)
	var lacquer := Mats.painted(C_LACQUER, 0.68, 0.14)
	var stone := Mats.painted(C_STONE_DK, 0.94, 0.02)
	var moss := Mats.painted(C_MOSS, 0.98, 0.0)

	var top := 19.4
	for sx in [-1.0, 1.0]:
		var x := float(sx) * 11.0
		# footing stone, half drowned
		MeshFactory.cylinder(g, 2.05, 2.35, 1.40, Vector3(x, -0.35, 0.0), stone, Vector3.ZERO, 14, "Footing")
		# mussel and weed collar at the waterline
		MeshFactory.cylinder(g, 1.74, 1.96, 0.50, Vector3(x, 0.28, 0.0), moss, Vector3.ZERO, 14, "Weed")
		# the pillar, tapering upward (uchikorobi)
		MeshFactory.cylinder(g, 1.14, 1.56, top + 1.6, Vector3(x, (top - 1.6) * 0.5, 0.0), red, Vector3.ZERO, 18, "Pillar")
		# wet band just above the waterline, still holding its colour
		MeshFactory.cylinder(g, 1.520, 1.575, 1.55, Vector3(x, 0.96, 0.0), red_wet, Vector3.ZERO, 18, "WetBand")
		# the paint has gone entirely on a short stretch above it
		MeshFactory.cylinder(g, 1.505, 1.520, 0.55, Vector3(x, 2.05, 0.0), red_dk, Vector3.ZERO, 18, "WornBand")

	# nuki: the lower tie beam, passing through both pillars
	MeshFactory.box(g, Vector3(30.4, 1.52, 2.10), Vector3(0.0, 14.55, 0.0), red, Vector3.ZERO, "Nuki")
	MeshFactory.box(g, Vector3(30.4, 0.22, 2.16), Vector3(0.0, 15.34, 0.0), lacquer, Vector3.ZERO, "NukiCap")
	for sx in [-1.0, 1.0]:
		# the wedge that locks the nuki through the pillar
		MeshFactory.box(g, Vector3(0.9, 1.72, 2.34), Vector3(sx * 11.0, 14.55, 0.0), red_dk, Vector3.ZERO, "Kusabi")

	# gakuzuka: the strut between the beams, carrying the plaque
	MeshFactory.box(g, Vector3(1.70, 2.55, 0.72), Vector3(0.0, 17.05, 0.0), red, Vector3.ZERO, "Gakuzuka")
	MeshFactory.box(g, Vector3(1.42, 1.86, 0.16), Vector3(0.0, 17.05, 0.40), lacquer, Vector3.ZERO, "Plaque")
	MeshFactory.box(g, Vector3(1.22, 1.62, 0.10), Vector3(0.0, 17.05, 0.46), Mats.painted(Color(0.52, 0.41, 0.16), 0.55, 0.55), Vector3.ZERO, "PlaqueFace")

	# shimaki: the straight beam under the curved cap
	MeshFactory.box(g, Vector3(36.2, 0.92, 2.62), Vector3(0.0, 18.60, 0.0), red, Vector3.ZERO, "Shimaki")
	MeshFactory.box(g, Vector3(36.2, 0.14, 2.68), Vector3(0.0, 19.04, 0.0), red_dk, Vector3.ZERO, "ShimakiTop")

	# kasagi: five segments sweeping up at the ends, black lacquered on top
	var seg := 7.7
	for i in 5:
		var cx := (float(i) - 2.0) * seg
		var lift := 0.30 * pow(float(i) - 2.0, 2.0)
		var tilt := 0.075 * (float(i) - 2.0)
		MeshFactory.box(g, Vector3(seg + 0.3, 1.18, 3.02), Vector3(cx, 19.62 + lift, 0.0), red, Vector3(0.0, 0.0, tilt), "Kasagi")
		MeshFactory.box(g, Vector3(seg + 0.34, 0.26, 3.10), Vector3(cx, 20.16 + lift, 0.0), lacquer, Vector3(0.0, 0.0, tilt), "KasagiCap")

	# bronze caps on the upturned tips and a bolt band on each pillar
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.30, 0.95, 3.12), Vector3(sx * 19.15, 21.45, 0.0), Mats.painted(C_STONE_LT, 0.55, 0.6), Vector3(0.0, 0.0, sx * 0.16), "KasagiTip")
		for y in [8.2, 11.6]:
			MeshFactory.cylinder(g, 1.38, 1.42, 0.34, Vector3(sx * 11.0, y, 0.0), lacquer, Vector3.ZERO, 16, "Band")

# =============================================================== first gate
## A slim shinmei gate at the head of the causeway, 9 m to the kasagi.
static func _first_gate(parent: Node3D, t: float) -> void:
	var centre := AXIS * t
	var fl := centre - SIDE * 5.6
	var fr := centre + SIDE * 5.6
	var yb := minf(ground_h(fl.x, fl.z), ground_h(fr.x, fr.z))
	var g := Node3D.new()
	g.name = "FirstGate"
	g.transform = Transform3D(Basis(SIDE, Vector3.UP, AXIS), Vector3(centre.x, yb, centre.z))
	parent.add_child(g)

	var red := Mats.painted(C_RED, 0.76, 0.06)
	var red_dk := Mats.painted(C_RED_DK, 0.82, 0.04)
	var lacquer := Mats.painted(C_LACQUER, 0.66, 0.16)
	var stone := Mats.painted(C_STONE, 0.94, 0.02)

	var top := 8.6
	for sx in [-1.0, 1.0]:
		var x := float(sx) * 5.6
		MeshFactory.cylinder(g, 0.72, 0.88, 0.90, Vector3(x, 0.10, 0.0), stone, Vector3.ZERO, 12, "Base")
		MeshFactory.cylinder(g, 0.30, 0.42, top + 0.9, Vector3(x, (top - 0.9) * 0.5, 0.0), red, Vector3.ZERO, 12, "Pillar")
		MeshFactory.cylinder(g, 0.415, 0.435, 0.72, Vector3(x, 0.92, 0.0), red_dk, Vector3.ZERO, 12, "WetBand")
	MeshFactory.box(g, Vector3(14.4, 0.62, 1.10), Vector3(0.0, 6.42, 0.0), red, Vector3.ZERO, "Nuki")
	MeshFactory.box(g, Vector3(14.4, 0.12, 1.16), Vector3(0.0, 6.76, 0.0), lacquer, Vector3.ZERO, "NukiCap")
	MeshFactory.box(g, Vector3(0.62, 1.15, 0.44), Vector3(0.0, 7.32, 0.0), red_dk, Vector3.ZERO, "Strut")
	for i in 3:
		var cx := (float(i) - 1.0) * 5.4
		var lift := 0.26 * pow(float(i) - 1.0, 2.0)
		var tilt := 0.070 * (float(i) - 1.0)
		MeshFactory.box(g, Vector3(5.9, 0.62, 1.34), Vector3(cx, 8.34 + lift, 0.0), red, Vector3(0.0, 0.0, tilt), "Kasagi")
		MeshFactory.box(g, Vector3(5.94, 0.16, 1.40), Vector3(cx, 8.70 + lift, 0.0), lacquer, Vector3(0.0, 0.0, tilt), "KasagiCap")

# =============================================================== causeway
## Flat stone slabs from the head of the axis out past the waterline: where the
## seabed is under the sea the slabs become short piers standing in the water.
static func _approach_path(parent: Node3D, t_end: float, rng: RandomNumberGenerator) -> void:
	var t := 210.0
	var n := 0
	while t < t_end:
		n += 1
		t += 4.3
	if n == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	mm.mesh = unit
	mm.instance_count = n

	var idx := 0
	var tt := 210.0
	while idx < n:
		var base := AXIS * tt
		var side_off := SIDE * rng.randf_range(-0.22, 0.22)
		var p := base + side_off
		var h := ground_h(p.x, p.z)
		var top := maxf(h + 0.10, 0.16)
		var bot := h - 1.80
		var hgt := top - bot
		var w := rng.randf_range(3.15, 3.65)
		var d := rng.randf_range(3.30, 3.75)
		var basis := Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)).scaled(Vector3(w, hgt, d))
		mm.set_instance_transform(idx, Transform3D(basis, Vector3(p.x, bot + hgt * 0.5, p.z)))
		idx += 1
		tt += 4.3
	mm.visible_instance_count = idx
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Causeway"
	mmi.multimesh = mm
	mmi.material_override = Mats.painted(C_STONE, 0.93, 0.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mmi)

	# loose edging stones, half sunk in the grass
	for i in 14:
		var et := 210.0 + float(i) * 6.4
		for sx in [-1.0, 1.0]:
			var ep: Vector3 = AXIS * et + SIDE * (float(sx) * rng.randf_range(2.4, 3.1))
			var eh := ground_h(ep.x, ep.z)
			MeshFactory.sphere(parent, 0.62, Vector3(ep.x, eh + 0.12, ep.z), Mats.painted(C_STONE_DK, 0.95, 0.0),
				Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.35, 0.6), rng.randf_range(0.7, 1.3)), 7, "Edging")

# =========================================================== stone lanterns
static func _path_lanterns(parent: Node3D, t1: float, t2: float, t3: float, t4: float, night: float) -> void:
	var ts := [t1, t2, t3, t4]
	for i in ts.size():
		var s := 1.0 + 0.10 * float(i)
		for sx in [-1.0, 1.0]:
			var p: Vector3 = AXIS * float(ts[i]) + SIDE * (float(sx) * 5.3)
			if ground_h(p.x, p.z) < -0.45:
				continue
			_stone_lantern(parent, p, s, night * 0.8)

## Kasuga-style lantern: plinth, shaft, platform, fire box, hexagonal roof.
static func _stone_lantern(parent: Node3D, pos: Vector3, s: float, glow: float) -> void:
	var h := ground_h(pos.x, pos.z)
	var g := Node3D.new()
	g.name = "Lantern"
	g.position = Vector3(pos.x, h, pos.z)
	g.rotation.y = (pos.x * 0.37 + pos.z * 0.11)
	parent.add_child(g)

	var stone := Mats.painted(C_STONE, 0.94, 0.0)
	var stone_dk := Mats.painted(C_STONE_DK, 0.95, 0.0)
	var moss := Mats.painted(C_MOSS, 0.98, 0.0)

	MeshFactory.cylinder(g, 0.66 * s, 0.80 * s, 0.52 * s, Vector3(0.0, 0.26 * s, 0.0), stone_dk, Vector3.ZERO, 6, "Plinth")
	MeshFactory.cylinder(g, 0.24 * s, 0.30 * s, 1.62 * s, Vector3(0.0, 1.33 * s, 0.0), stone, Vector3.ZERO, 8, "Shaft")
	for i in 3:
		var a := TAU * float(i) / 3.0
		MeshFactory.sphere(g, 0.17 * s, Vector3(cos(a) * 0.30 * s, 0.50 * s, sin(a) * 0.30 * s), moss, Vector3.ONE, 6, "Moss")
	MeshFactory.box(g, Vector3(1.08 * s, 0.20 * s, 1.08 * s), Vector3(0.0, 2.20 * s, 0.0), stone_dk, Vector3.ZERO, "Platform")
	MeshFactory.box(g, Vector3(0.80 * s, 0.66 * s, 0.80 * s), Vector3(0.0, 2.62 * s, 0.0), stone, Vector3.ZERO, "FireBox")
	MeshFactory.box(g, Vector3(0.56 * s, 0.46 * s, 0.84 * s), Vector3(0.0, 2.62 * s, 0.0),
		MeshFactory.mat(Color(1.0, 0.80, 0.48), 0.0, 0.4, Color(1.0, 0.62, 0.28), 2.4 * glow), Vector3.ZERO, "Glow")
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 1.03 * s
	roof.height = 0.60 * s
	roof.radial_segments = 6
	roof.rings = 1
	MeshFactory.mesh(g, roof, stone_dk, Vector3(0.0, 3.25 * s, 0.0), Vector3.ZERO, Vector3.ONE, "Roof")
	MeshFactory.sphere(g, 0.15 * s, Vector3(0.0, 3.62 * s, 0.0), stone, Vector3(1.0, 1.4, 1.0), 6, "Finial")

# ================================================================ shrine
static func _shrine(parent: Node3D, night: float) -> void:
	var pos := Vector3(-124.0, 0.0, 210.0)
	var yaw := 0.35
	var base := ground_h(pos.x, pos.z)
	var top := base + 0.85
	# settle the terrace on the highest corner so it never floats
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c: Vector3 = pos + Vector3(float(sx) * 7.5, 0.0, float(sz) * 6.0)
			top = maxf(top, ground_h(c.x, c.z) + 0.85)

	var g := Node3D.new()
	g.name = "Shrine"
	g.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, top, pos.z))
	parent.add_child(g)

	var stone := Mats.painted(C_STONE, 0.93, 0.0)
	var stone_dk := Mats.painted(C_STONE_DK, 0.95, 0.0)
	var wood := Mats.painted(C_WOOD, 0.88, 0.02)
	var wood_dk := Mats.painted(C_WOOD_DK, 0.92, 0.0)
	var roof_mat := Mats.painted(C_LACQUER, 0.62, 0.18)
	var plaster := Mats.painted(C_PAPER, 0.90, 0.0)
	var gold := Mats.painted(Color(0.50, 0.40, 0.15), 0.50, 0.55)

	# terrace and steps
	MeshFactory.box(g, Vector3(15.0, 3.20, 12.0), Vector3(0.0, -1.50, 0.0), stone_dk, Vector3.ZERO, "Terrace")
	MeshFactory.box(g, Vector3(15.3, 0.16, 12.3), Vector3(0.0, 0.12, 0.0), stone, Vector3.ZERO, "TerraceTop")
	for i in 4:
		MeshFactory.box(g, Vector3(4.4, 1.40, 0.95), Vector3(0.0, -0.68 - float(i) * 0.28, 6.0 + float(i) * 0.92), stone, Vector3.ZERO, "Step")

	# the sanctuary, on a raised floor
	MeshFactory.box(g, Vector3(9.4, 0.36, 7.2), Vector3(0.0, 1.10, 0.0), wood_dk, Vector3.ZERO, "Floor")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(g, 0.17, 0.20, 1.30, Vector3(sx * 3.9, 0.55, sz * 2.9), wood, Vector3.ZERO, 8, "StiltPost")
	MeshFactory.box(g, Vector3(8.4, 2.85, 6.2), Vector3(0.0, 2.70, 0.0), wood, Vector3.ZERO, "Body")
	MeshFactory.box(g, Vector3(8.5, 1.05, 6.22), Vector3(0.0, 1.72, 0.0), wood_dk, Vector3.ZERO, "Skirt")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.10, 2.30, 3.4), Vector3(sx * 4.22, 2.80, 0.4), plaster, Vector3.ZERO, "Plaster")
	# front veranda, rail and steps
	MeshFactory.box(g, Vector3(8.2, 0.18, 1.55), Vector3(0.0, 1.34, 3.55), wood, Vector3.ZERO, "Veranda")
	MeshFactory.box(g, Vector3(8.2, 0.10, 0.16), Vector3(0.0, 1.95, 4.28), wood_dk, Vector3.ZERO, "RailTop")
	for i in 9:
		MeshFactory.box(g, Vector3(0.10, 0.55, 0.10), Vector3(-3.6 + float(i) * 0.9, 1.66, 4.28), wood_dk, Vector3.ZERO, "RailPost")
	MeshFactory.box(g, Vector3(3.0, 0.20, 0.80), Vector3(0.0, 1.24, 4.60), wood, Vector3.ZERO, "VerandaStep")

	# the roof: two planes, a ridge, and four lifted eave corners
	for sz in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(11.2, 0.34, 4.85), Vector3(0.0, 4.86, sz * 2.35), roof_mat, Vector3(sz * 0.46, 0.0, 0.0), "RoofPlane")
		MeshFactory.box(g, Vector3(11.3, 0.10, 4.9), Vector3(0.0, 5.08, sz * 2.35), Mats.painted(Color(0.10, 0.105, 0.095), 0.80, 0.20), Vector3(sz * 0.46, 0.0, 0.0), "RoofSheen")
	MeshFactory.box(g, Vector3(11.8, 0.46, 0.80), Vector3(0.0, 5.72, 0.0), wood_dk, Vector3.ZERO, "Ridge")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.34, 0.34, 1.05), Vector3(sx * 5.94, 6.06, 0.0), wood_dk, Vector3(0.0, 0.0, sx * 0.30), "RidgeEnd")
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(1.35, 0.26, 0.34), Vector3(sx * 5.15, 4.98, sz * 4.24), roof_mat, Vector3(sz * -0.30, 0.0, sx * 0.34), "EaveCorner")
	# gable barge boards
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.14, 1.55, 5.4), Vector3(sx * 5.62, 5.16, 0.0), wood_dk, Vector3(0.0, 0.0, 0.0), "Barge")

	# front fittings: offering box, bell rope, hanging bell, two lamps
	MeshFactory.box(g, Vector3(1.75, 0.80, 0.75), Vector3(0.0, 0.62, 5.35), wood_dk, Vector3.ZERO, "OfferingBox")
	for i in 6:
		MeshFactory.box(g, Vector3(1.60, 0.09, 0.09), Vector3(0.0, 1.05, 5.02 + float(i) * 0.13), wood, Vector3.ZERO, "Slat")
	MeshFactory.cylinder(g, 0.07, 0.07, 2.60, Vector3(0.0, 2.20, 4.40), Mats.painted(C_ROPE, 0.95, 0.0), Vector3.ZERO, 6, "BellRope")
	MeshFactory.sphere(g, 0.24, Vector3(0.0, 3.35, 4.40), gold, Vector3(1.0, 0.9, 1.0), 10, "Bell")
	_lamp(g, Vector3(0.0, 3.60, 2.60), Color(1.0, 0.66, 0.34), 2.4 * night, 15.0)
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.28, 0.34, 0.28), Vector3(sx * 3.25, 3.05, 3.62), wood_dk, Vector3.ZERO, "HangLamp")
		MeshFactory.box(g, Vector3(0.20, 0.24, 0.22), Vector3(sx * 3.25, 3.04, 3.62),
			MeshFactory.mat(Color(1.0, 0.82, 0.52), 0.0, 0.4, Color(1.0, 0.66, 0.30), 2.6 * night), Vector3.ZERO, "HangGlow")

	# two large lanterns flank the terrace steps
	for sx in [-1.0, 1.0]:
		var lp := Vector3(pos.x + cos(yaw) * sx * 7.0 + sin(yaw) * 8.6, 0.0, pos.z - sin(yaw) * sx * 7.0 + cos(yaw) * 8.6)
		_stone_lantern(parent, lp, 1.35, night)

	# shrine fence: two runs of low stone wall with a gap at the steps. The
	# footing runs well below the terrace so it never hangs over the slope.
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(4.6, 2.60, 0.42), Vector3(sx * 5.6, -0.15, 7.45), stone_dk, Vector3.ZERO, "Fence")
		MeshFactory.box(g, Vector3(4.7, 0.12, 0.50), Vector3(sx * 5.6, 1.20, 7.45), stone, Vector3.ZERO, "FenceCap")

	# the chōzuya: a shelter over the stone water basin
	var cz := Node3D.new()
	cz.name = "Chozuya"
	cz.position = Vector3(-6.4, 0.0, 5.4)
	cz.rotation.y = -0.18
	g.add_child(cz)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(cz, 0.11, 0.13, 2.40, Vector3(sx * 1.35, 1.28, sz * 1.00), wood, Vector3.ZERO, 6, "Post")
	MeshFactory.box(cz, Vector3(3.3, 0.16, 2.6), Vector3(0.0, 2.58, 0.0), roof_mat, Vector3(0.0, 0.0, 0.06), "Roof")
	MeshFactory.box(cz, Vector3(3.4, 0.10, 2.7), Vector3(0.0, 2.04, 0.0), wood_dk, Vector3.ZERO, "Beam")
	MeshFactory.box(cz, Vector3(1.70, 0.62, 1.10), Vector3(0.0, 0.51, 0.0), stone_dk, Vector3.ZERO, "Basin")
	MeshFactory.box(cz, Vector3(1.44, 0.06, 0.86), Vector3(0.0, 0.83, 0.0), MeshFactory.mat(Color(0.055, 0.090, 0.098), 0.35, 0.10), Vector3.ZERO, "Water")
	for i in 3:
		MeshFactory.box(cz, Vector3(0.10, 0.10, 1.20), Vector3(-0.55 + float(i) * 0.55, 0.88, 0.0), Mats.painted(C_WOOD_GREY, 0.90, 0.0), Vector3.ZERO, "Ladle")

	# two kitsune on plinths, facing the gate
	for sx in [-1.0, 1.0]:
		var kp := Node3D.new()
		kp.name = "Kitsune"
		kp.position = Vector3(sx * 3.4, 0.0, 8.3)
		kp.rotation.y = -sx * 0.30
		g.add_child(kp)
		MeshFactory.box(kp, Vector3(0.95, 2.20, 0.95), Vector3(0.0, -0.05, 0.0), stone_dk, Vector3.ZERO, "Plinth")
		MeshFactory.box(kp, Vector3(0.42, 0.92, 0.52), Vector3(0.0, 1.52, 0.0), stone, Vector3(0.0, 0.0, 0.04), "Body")
		MeshFactory.sphere(kp, 0.24, Vector3(0.0, 2.10, 0.10), stone, Vector3(1.0, 0.95, 1.15), 8, "Head")
		for ex in [-1.0, 1.0]:
			MeshFactory.cylinder(kp, 0.0, 0.10, 0.26, Vector3(ex * 0.14, 2.36, 0.04), stone, Vector3.ZERO, 5, "Ear")
		MeshFactory.box(kp, Vector3(0.14, 0.72, 0.16), Vector3(0.0, 1.86, -0.34), stone, Vector3(-0.5, 0.0, 0.0), "Tail")

	# two paper banners on the terrace
	for sx in [-1.0, 1.0]:
		MeshFactory.cylinder(g, 0.07, 0.09, 6.20, Vector3(sx * 5.9, 3.10, 5.7), wood_dk, Vector3.ZERO, 6, "BannerPole")
		MeshFactory.box(g, Vector3(0.86, 3.20, 0.06), Vector3(sx * 5.9, 4.55, 5.7), Mats.painted(C_PAPER, 0.92, 0.0), Vector3.ZERO, "Banner")
		MeshFactory.box(g, Vector3(0.50, 0.34, 0.08), Vector3(sx * 5.9, 5.60, 5.7), Mats.painted(C_RED, 0.85, 0.0), Vector3.ZERO, "BannerMark")

# =============================================================== shore rocks
## Two boulder belts: dark wet rock at and below the waterline, dry pale rock
## just above it. Distributed over 26 bearings around the north sector.
static func _shore_rocks(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var bearings: Array = []
	for i in 26:
		var a := -1.20 + 2.40 * float(i) / 25.0
		bearings.append(Vector3(sin(a), 0.0, cos(a)))

	var count := 0
	for b in bearings:
		count += 4
	if count <= 0:
		return

	var wet_mesh := SphereMesh.new()
	wet_mesh.radius = 1.0
	wet_mesh.height = 2.0
	wet_mesh.radial_segments = 7
	wet_mesh.rings = 4
	var dry_mesh := SphereMesh.new()
	dry_mesh.radius = 1.0
	dry_mesh.height = 2.0
	dry_mesh.radial_segments = 6
	dry_mesh.rings = 3

	var mm_w := MultiMesh.new()
	mm_w.transform_format = MultiMesh.TRANSFORM_3D
	mm_w.mesh = wet_mesh
	mm_w.instance_count = count
	var mm_d := MultiMesh.new()
	mm_d.transform_format = MultiMesh.TRANSFORM_3D
	mm_d.mesh = dry_mesh
	mm_d.instance_count = count

	var iw := 0
	var id := 0
	for b in bearings:
		var dir: Vector3 = b
		var shore := _shore_on(dir)
		var perp := Vector3(-dir.z, 0.0, dir.x)
		for k in 4:
			var along := rng.randf_range(-7.0, 11.0)
			var lateral := rng.randf_range(-9.0, 9.0)
			var p := shore + dir * along + perp * lateral
			if absf(p.x) < 156.0 and absf(p.z) < 146.0:
				continue
			if absf(p.z - 168.0) < 32.0 and absf(p.x) < 284.0:
				continue
			var s := rng.randf_range(1.1, 3.9)
			var h := ground_h(p.x, p.z)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(
				Vector3(s * rng.randf_range(0.8, 1.5), s * rng.randf_range(0.32, 0.62), s * rng.randf_range(0.7, 1.3)))
			if along < 2.0:
				if iw < count:
					mm_w.set_instance_transform(iw, Transform3D(basis, Vector3(p.x, h + s * 0.10, p.z)))
					iw += 1
			else:
				if id < count:
					mm_d.set_instance_transform(id, Transform3D(basis, Vector3(p.x, h + s * 0.14, p.z)))
					id += 1
	mm_w.visible_instance_count = iw
	mm_d.visible_instance_count = id
	for pair in [[mm_w, Mats.rock()], [mm_d, Mats.painted(C_STONE_LT, 0.95, 0.0)]]:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "ShoreRocks"
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mmi)

## Barnacled rock heaped around the feet of the great gate.
static func _torii_footing_rocks(parent: Node3D, t: float, rng: RandomNumberGenerator) -> void:
	for sx in [-1.0, 1.0]:
		var foot: Vector3 = AXIS * t + SIDE * (float(sx) * 11.0)
		for i in 6:
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(1.9, 4.4)
			var p := foot + Vector3(cos(a) * r, 0.0, sin(a) * r)
			var h := ground_h(p.x, p.z)
			var s := rng.randf_range(0.6, 1.7)
			MeshFactory.sphere(parent, 1.0, Vector3(p.x, maxf(h, -0.5) + s * 0.10, p.z), Mats.rock(),
				Vector3(s * rng.randf_range(0.9, 1.6), s * rng.randf_range(0.30, 0.55), s * rng.randf_range(0.8, 1.4)), 7, "FootRock")

# ================================================================= pines
## Black pines: a leaning trunk and four flat layered pads. Built as two
## MultiMeshes so a whole grove costs two draw calls.
static func _pine_groves(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var avoid: Array = [
		Vector3(-124.0, 20.0, 210.0),          # shrine precinct
		Vector3(174.0, 22.0, 244.0),           # jetty
		Vector3(0.0, 16.0, 170.0),             # runway centre
	]
	var spots: Array = []
	_append_pines(spots, Vector3(-124.0, 0.0, 210.0), 16.0, 40.0, 12, avoid, rng)
	_append_pines(spots, Vector3(-196.0, 0.0, 150.0), 18.0, 62.0, 10, avoid, rng)
	_append_pines(spots, Vector3(210.0, 0.0, 200.0), 20.0, 66.0, 11, avoid, rng)
	_append_pines(spots, Vector3(-178.0, 0.0, 44.0), 22.0, 58.0, 8, avoid, rng)
	_append_pines(spots, Vector3(48.0, 0.0, 246.0), 14.0, 34.0, 7, avoid, rng)
	if spots.size() == 0:
		return

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	var pad_mesh := SphereMesh.new()
	pad_mesh.radius = 1.0
	pad_mesh.height = 2.0
	pad_mesh.radial_segments = 8
	pad_mesh.rings = 4

	var n := spots.size()
	var mm_t := MultiMesh.new()
	mm_t.transform_format = MultiMesh.TRANSFORM_3D
	mm_t.mesh = trunk_mesh
	mm_t.instance_count = n
	var mm_p := MultiMesh.new()
	mm_p.transform_format = MultiMesh.TRANSFORM_3D
	mm_p.mesh = pad_mesh
	mm_p.instance_count = n * 4

	var ti := 0
	var pi := 0
	for s in spots:
		var p: Vector3 = s
		var hgt := rng.randf_range(6.2, 10.8)
		var lean := rng.randf_range(-0.16, 0.16)
		var yaw := rng.randf_range(0.0, TAU)
		var h := ground_h(p.x, p.z)
		var tb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean) * Basis().scaled(Vector3(1.0, hgt, 1.0))
		mm_t.set_instance_transform(ti, Transform3D(tb, Vector3(p.x, h + hgt * 0.48, p.z)))
		ti += 1
		for k in 4:
			var frac := 0.58 + 0.14 * float(k)
			var ang := yaw + TAU * float(k) * 0.25 + rng.randf_range(-0.5, 0.5)
			var reach := (2.9 - 0.42 * float(k)) * rng.randf_range(0.6, 1.05)
			var off := Vector3(cos(ang) * reach, 0.0, sin(ang) * reach)
			var ps := rng.randf_range(1.95, 2.95) * (1.0 - 0.06 * float(k))
			var pb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(
				Vector3(ps, ps * rng.randf_range(0.24, 0.38), ps * rng.randf_range(0.85, 1.2)))
			mm_p.set_instance_transform(pi, Transform3D(pb, Vector3(p.x + off.x, h + hgt * frac, p.z + off.z)))
			pi += 1

	mm_t.visible_instance_count = ti
	mm_p.visible_instance_count = pi
	for pair in [[mm_t, Mats.painted(C_TRUNK, 0.96, 0.0)], [mm_p, Mats.painted(C_PINE, 0.97, 0.0)]]:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BlackPines"
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mmi)

static func _append_pines(spots: Array, centre: Vector3, rmin: float, rmax: float, count: int, avoid: Array, rng: RandomNumberGenerator) -> void:
	var guard := 0
	var placed := 0
	while placed < count and guard < count * 24:
		guard += 1
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(rmin, rmax)
		var p := centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) < 156.0 and absf(p.z) < 146.0:
			continue
		if absf(p.z - 168.0) < 32.0 and absf(p.x) < 284.0:
			continue
		if Vector2(p.x, p.z).length() > 420.0:
			continue
		if ground_h(p.x, p.z) < -0.4:
			continue
		var bad := false
		for a2 in avoid:
			var av: Vector3 = a2
			if Vector2(p.x - av.x, p.z - av.z).length() < av.y:
				bad = true
				break
		if bad:
			continue
		spots.append(p)
		placed += 1

# ================================================================= jetty
static func _jetty(parent: Node3D, night: float) -> void:
	var dir := Vector3(0.581, 0.0, 0.814)
	var perp := Vector3(dir.z, 0.0, -dir.x)
	var shore := _shore_on(dir)
	var yaw := atan2(dir.x, dir.z)
	var g := Node3D.new()
	g.name = "Jetty"
	g.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(shore.x, 0.0, shore.z))
	parent.add_child(g)

	var post_mat := Mats.painted(Color(0.135, 0.115, 0.088), 0.94, 0.0)
	var plank := Mats.painted(C_WOOD_GREY, 0.93, 0.0)
	var metal := Mats.painted(C_RUST, 0.72, 0.35)

	# the deck is lifted clear of the highest ground at its landward end, then
	# everything that sits on it rides in a child so the height only lives here
	var land := shore - dir * 6.4
	var deck_y := maxf(ground_h(land.x, land.z) + 0.62, 1.02)
	var dg := Node3D.new()
	dg.name = "Deck"
	dg.position = Vector3(0.0, deck_y - 1.02, 0.0)
	g.add_child(dg)

	# piles driven into the beach and the shallows, and the deck on top of them
	for i in 7:
		var z := -6.4 + float(i) * 2.7
		for sx in [-1.0, 1.0]:
			var wp: Vector3 = shore + dir * z + perp * (float(sx) * 1.55)
			var h := ground_h(wp.x, wp.z)
			var bot := minf(h, -0.30) - 0.55
			var hgt := deck_y + 0.10 - bot
			MeshFactory.cylinder(g, 0.19, 0.24, hgt, Vector3(sx * 1.55, bot + hgt * 0.5, z), post_mat, Vector3.ZERO, 8, "Pile")
	MeshFactory.box(dg, Vector3(3.5, 0.16, 16.4), Vector3(0.0, 1.02, 1.4), plank, Vector3.ZERO, "Deck")
	for i in 9:
		MeshFactory.box(dg, Vector3(3.6, 0.05, 0.12), Vector3(0.0, 1.11, -6.3 + float(i) * 1.9), post_mat, Vector3.ZERO, "PlankGap")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(dg, Vector3(0.22, 0.20, 16.4), Vector3(sx * 1.62, 1.22, 1.4), post_mat, Vector3.ZERO, "Stringer")
	MeshFactory.box(dg, Vector3(0.14, 0.85, 0.14), Vector3(-1.62, 0.60, -2.0), post_mat, Vector3.ZERO, "Brace")
	MeshFactory.box(dg, Vector3(0.14, 0.85, 0.14), Vector3(1.62, 0.60, 4.8), post_mat, Vector3.ZERO, "Brace")

	# mooring bollard with rope and a pair of crates at the head
	MeshFactory.cylinder(dg, 0.20, 0.24, 0.75, Vector3(0.9, 1.45, -5.4), metal, Vector3.ZERO, 10, "Bollard")
	MeshFactory.torus(dg, 0.30, 0.42, Vector3(0.9, 1.62, -5.4), Mats.painted(C_ROPE, 0.95, 0.0), Vector3(PI * 0.5, 0.0, 0.0), "RopeCoil")
	MeshFactory.box(dg, Vector3(1.05, 0.72, 0.90), Vector3(-0.85, 1.48, -5.9), Mats.painted(C_WOOD, 0.90, 0.0), Vector3(0.0, 0.22, 0.0), "Crate")
	MeshFactory.box(dg, Vector3(0.85, 0.58, 0.75), Vector3(-0.80, 1.42, -4.9), Mats.painted(C_WOOD, 0.90, 0.0), Vector3(0.0, -0.14, 0.0), "Crate")
	MeshFactory.sphere(dg, 0.55, Vector3(0.75, 1.30, 6.7), Mats.painted(C_NET, 0.97, 0.0), Vector3(1.1, 0.45, 1.3), 9, "NetHeap")
	_lamp(dg, Vector3(0.0, 2.60, -3.0), Color(1.0, 0.70, 0.40), 2.2 * night, 16.0)
	MeshFactory.cylinder(dg, 0.09, 0.11, 2.55, Vector3(1.50, 2.30, -3.0), post_mat, Vector3.ZERO, 6, "LampPost")
	MeshFactory.box(dg, Vector3(0.34, 0.26, 0.34), Vector3(1.50, 3.58, -3.0),
		MeshFactory.mat(Color(1.0, 0.84, 0.55), 0.0, 0.4, Color(1.0, 0.66, 0.30), 3.2 * night), Vector3.ZERO, "LampGlow")

	# boats live in world space: one alongside the jetty, one hauled up on the
	# beach, plus a dark silhouette further out along the same bearing
	_boat(parent, shore + dir * 0.6 + perp * 4.2, yaw + PI * 0.5, 1.0, true, true)
	_boat(parent, shore - dir * 12.0 + perp * 8.6, yaw + 0.30, 0.92, false, false)
	_boat(parent, shore + dir * 46.0 - perp * 26.0, yaw + 2.60, 1.05, true, false)

# ================================================================= boats
## A small wooden fishing boat: 8.2 m hull with a wheelhouse, mast, furled sail
## and nets. Local +Z is the bow.
static func _boat(parent: Node3D, pos: Vector3, yaw: float, s: float, floating: bool, lit: bool) -> void:
	var g := Node3D.new()
	g.name = "FishingBoat"
	var y := pos.y
	var roll := 0.0
	var pitch := 0.0
	if floating:
		y = -1.40
		roll = 0.022
		pitch = 0.014
	else:
		y = ground_h(pos.x, pos.z) + 0.10
		roll = 0.16
		pitch = 0.05
	g.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, pitch) * Basis(Vector3.RIGHT, roll).scaled(Vector3(s, s, s)), Vector3(pos.x, y, pos.z))
	parent.add_child(g)

	var hull := Mats.painted(C_BOAT, 0.82, 0.05)
	var hull_dk := Mats.painted(C_BOAT_DK, 0.88, 0.03)
	var trim := Mats.painted(C_PAPER, 0.85, 0.0)
	var deck := Mats.painted(C_WOOD_GREY, 0.93, 0.0)

	# hull: a flat bottom, flared sides, a raked bow and a flat transom
	MeshFactory.box(g, Vector3(1.95, 0.46, 7.40), Vector3(0.0, 0.42, 0.0), hull_dk, Vector3.ZERO, "Keel")
	MeshFactory.box(g, Vector3(2.30, 0.34, 6.90), Vector3(0.0, 0.74, -0.1), hull_dk, Vector3.ZERO, "Bottom")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.20, 1.10, 7.10), Vector3(sx * 1.20, 1.16, -0.1), hull, Vector3(0.0, 0.0, sx * 0.10), "Side")
		MeshFactory.box(g, Vector3(0.26, 0.16, 7.30), Vector3(sx * 1.30, 1.76, -0.1), trim, Vector3.ZERO, "Gunwale")
		MeshFactory.box(g, Vector3(0.16, 0.55, 1.55), Vector3(sx * 0.98, 1.22, 3.60), hull, Vector3(0.0, sx * 0.58, 0.0), "Bow")
		MeshFactory.box(g, Vector3(0.18, 0.42, 1.30), Vector3(sx * 0.45, 0.86, 3.92), hull_dk, Vector3(0.0, sx * 0.72, 0.0), "BowStem")
	MeshFactory.box(g, Vector3(2.24, 1.02, 0.22), Vector3(0.0, 1.18, -3.62), hull, Vector3.ZERO, "Transom")
	MeshFactory.box(g, Vector3(2.34, 0.14, 0.28), Vector3(0.0, 1.74, -3.62), trim, Vector3.ZERO, "TransomCap")

	# cockpit, wheelhouse, roof
	MeshFactory.box(g, Vector3(2.20, 0.12, 4.20), Vector3(0.0, 1.34, -1.00), deck, Vector3.ZERO, "Sole")
	MeshFactory.box(g, Vector3(1.55, 1.35, 1.75), Vector3(0.0, 2.12, -1.55), trim, Vector3.ZERO, "Wheelhouse")
	MeshFactory.box(g, Vector3(1.72, 0.14, 1.95), Vector3(0.0, 2.86, -1.55), hull_dk, Vector3.ZERO, "HouseRoof")
	MeshFactory.box(g, Vector3(1.22, 0.46, 0.07), Vector3(0.0, 2.42, -0.66), MeshFactory.glass(Color(0.09, 0.13, 0.14, 0.7)), Vector3.ZERO, "Window")
	if lit:
		MeshFactory.box(g, Vector3(0.66, 0.36, 0.05), Vector3(0.55, 2.38, -0.64),
			MeshFactory.mat(Color(1.0, 0.80, 0.50), 0.0, 0.4, Color(1.0, 0.62, 0.28), 2.2), Vector3.ZERO, "HouseGlow")

	# mast, boom, furled sail
	MeshFactory.cylinder(g, 0.06, 0.10, 5.20, Vector3(0.0, 4.05, 1.85), hull_dk, Vector3(-0.05, 0.0, 0.0), 8, "Mast")
	MeshFactory.cylinder(g, 0.05, 0.05, 3.60, Vector3(0.0, 4.55, 0.10), hull_dk, Vector3(PI * 0.5, 0.0, 0.0), 6, "Boom")
	MeshFactory.cylinder(g, 0.17, 0.15, 3.10, Vector3(0.0, 4.80, 0.20), Mats.canvas(), Vector3(PI * 0.5, 0.0, 0.0), 8, "FurledSail")
	MeshFactory.sphere(g, 0.16, Vector3(0.0, 6.68, 1.72),
		MeshFactory.mat(Color(1.0, 0.86, 0.58), 0.0, 0.4, Color(1.0, 0.64, 0.28), 3.4 if lit else 0.6), Vector3.ONE, 8, "MastLight")

	# nets, fenders, one coil of rope
	MeshFactory.sphere(g, 0.60, Vector3(0.0, 1.62, 2.35), Mats.painted(C_NET, 0.97, 0.0), Vector3(1.15, 0.42, 1.35), 9, "Net")
	for sx in [-1.0, 1.0]:
		for sz in [-2.6, 0.6]:
			MeshFactory.sphere(g, 0.17, Vector3(sx * 1.34, 1.32, sz), Mats.painted(Color(0.075, 0.070, 0.062), 0.9, 0.05), Vector3(1.0, 1.6, 1.0), 6, "Fender")
	MeshFactory.torus(g, 0.20, 0.30, Vector3(0.0, 1.44, -3.10), Mats.painted(C_ROPE, 0.95, 0.0), Vector3(PI * 0.5, 0.0, 0.0), "RopeCoil")

# ============================================================ apron edge
## The working end of the field: a fish drying rack, crates of the morning
## catch, glass floats, a coil of net and a tiny wayside shrine.
static func _apron_edge(parent: Node3D, rng: RandomNumberGenerator, night: float) -> void:
	var g := Node3D.new()
	g.name = "ApronEdge"
	parent.add_child(g)

	var wood := Mats.painted(C_WOOD, 0.91, 0.0)
	var wood_dk := Mats.painted(C_WOOD_DK, 0.94, 0.0)
	var rope := Mats.painted(C_ROPE, 0.95, 0.0)
	var fish := Mats.painted(Color(0.36, 0.32, 0.24), 0.72, 0.10)
	var stone := Mats.painted(C_STONE, 0.94, 0.0)
	var stone_dk := Mats.painted(C_STONE_DK, 0.95, 0.0)

	# fish drying rack: an A-frame with hanging split fish
	var rack := Node3D.new()
	rack.name = "DryingRack"
	var rp := Vector3(-168.0, 0.0, 104.0)
	rack.position = Vector3(rp.x, ground_h(rp.x, rp.z), rp.z)
	rack.rotation.y = 0.42
	g.add_child(rack)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(rack, 0.09, 0.12, 2.45, Vector3(sx * 2.6, 1.18, sz * 0.85), wood_dk, Vector3.ZERO, 6, "Leg")
		for sz in [-1.0, 1.0]:
			MeshFactory.box(rack, Vector3(5.4, 0.10, 0.10), Vector3(0.0, 1.05, sz * 0.85), wood_dk, Vector3.ZERO, "Brace")
	for i in 4:
		MeshFactory.box(rack, Vector3(5.5, 0.08, 0.08), Vector3(0.0, 2.30 - float(i) * 0.34, 0.0), wood, Vector3.ZERO, "Rail")
		for k in 6:
			MeshFactory.box(rack, Vector3(0.12, 0.52, 0.06), Vector3(-2.35 + float(k) * 0.94, 2.06 - float(i) * 0.34, 0.02), fish, Vector3(0.0, 0.0, rng.randf_range(-0.12, 0.12)), "Fish")
	# the rack roof, a strip of tarred board
	MeshFactory.box(rack, Vector3(5.8, 0.10, 2.3), Vector3(0.0, 2.62, 0.0), Mats.canvas(), Vector3(0.10, 0.0, 0.0), "RackRoof")

	# crates of the catch, floats and a net heap beside it
	var stack := Node3D.new()
	stack.name = "Catch"
	var sp := Vector3(-158.0, 0.0, 126.0)
	stack.position = Vector3(sp.x, ground_h(sp.x, sp.z), sp.z)
	stack.rotation.y = -0.28
	g.add_child(stack)
	MeshFactory.box(stack, Vector3(1.45, 0.72, 1.05), Vector3(0.0, 0.36, 0.0), wood, Vector3.ZERO, "Crate")
	MeshFactory.box(stack, Vector3(1.30, 0.66, 0.95), Vector3(0.12, 1.04, 0.06), wood, Vector3(0.0, 0.12, 0.0), "Crate")
	MeshFactory.box(stack, Vector3(1.20, 0.12, 0.90), Vector3(0.12, 1.42, 0.06), Mats.painted(C_NET, 0.97, 0.0), Vector3.ZERO, "Catch")
	for i in 5:
		MeshFactory.sphere(stack, 0.16, Vector3(-0.9 + float(i) * 0.32, 0.16, 0.9), MeshFactory.mat(Color(0.42, 0.44, 0.30), 0.30, 0.32),
			Vector3(1.0, 1.0, 1.0), 8, "GlassFloat")
	MeshFactory.sphere(stack, 0.72, Vector3(1.55, 0.26, -0.55), Mats.painted(C_NET, 0.97, 0.0), Vector3(1.2, 0.38, 1.1), 9, "NetHeap")
	MeshFactory.torus(stack, 0.42, 0.58, Vector3(1.20, 0.30, 0.55), rope, Vector3(PI * 0.5, 0.0, 0.0), "RopeCoil")
	MeshFactory.cylinder(stack, 0.34, 0.38, 1.05, Vector3(-1.45, 0.52, -0.30), Mats.painted(C_RUST, 0.75, 0.35), Vector3.ZERO, 12, "Drum")

	# wayside shrine on the apron corner
	var hk := Node3D.new()
	hk.name = "WaysideShrine"
	var hp := Vector3(-172.0, 0.0, 74.0)
	hk.position = Vector3(hp.x, ground_h(hp.x, hp.z), hp.z)
	hk.rotation.y = -0.55
	g.add_child(hk)
	MeshFactory.box(hk, Vector3(1.60, 0.55, 1.30), Vector3(0.0, 0.10, 0.0), stone_dk, Vector3.ZERO, "Base")
	MeshFactory.box(hk, Vector3(0.92, 0.90, 0.78), Vector3(0.0, 0.82, 0.0), Mats.painted(C_WOOD_DK, 0.92, 0.0), Vector3.ZERO, "Body")
	MeshFactory.box(hk, Vector3(0.60, 0.44, 0.06), Vector3(0.0, 0.92, -0.40), Mats.painted(Color(0.42, 0.36, 0.26), 0.80, 0.05), Vector3.ZERO, "Door")
	for sz in [-1.0, 1.0]:
		MeshFactory.box(hk, Vector3(1.42, 0.12, 0.86), Vector3(0.0, 1.36, sz * 0.34), stone, Vector3(sz * -0.42, 0.0, 0.0), "Roof")
	MeshFactory.box(hk, Vector3(1.50, 0.16, 0.26), Vector3(0.0, 1.46, 0.0), stone, Vector3.ZERO, "Ridge")
	for sx in [-1.0, 1.0]:
		MeshFactory.cylinder(hk, 0.16, 0.20, 1.10, Vector3(sx * 1.30, 0.55, 0.15), stone, Vector3.ZERO, 6, "Post")
	MeshFactory.box(hk, Vector3(0.30, 0.22, 0.26), Vector3(-1.30, 1.20, 0.15),
		MeshFactory.mat(Color(1.0, 0.80, 0.48), 0.0, 0.4, Color(1.0, 0.60, 0.26), 2.4 * night), Vector3.ZERO, "Glow")
	_lamp(hk, Vector3(0.0, 1.30, 0.30), Color(1.0, 0.66, 0.34), 2.0 * night, 12.0)

	# a stack of driftwood planks and two oil drums at the edge of the apron
	var t := Node3D.new()
	t.name = "Junk"
	var tp := Vector3(-163.0, 0.0, 48.0)
	t.position = Vector3(tp.x, ground_h(tp.x, tp.z), tp.z)
	t.rotation.y = 0.18
	g.add_child(t)
	for i in 4:
		MeshFactory.box(t, Vector3(3.4, 0.14, 0.42), Vector3(0.0, 0.10 + float(i) * 0.15, -0.6 + float(i) * 0.46),
			Mats.painted(C_WOOD_GREY, 0.94, 0.0), Vector3(0.0, rng.randf_range(-0.05, 0.05), 0.0), "Plank")
	for sx in [1.05, 2.05]:
		MeshFactory.cylinder(t, 0.42, 0.42, 1.10, Vector3(sx, 0.55, 1.30), Mats.painted(C_RUST, 0.78, 0.30), Vector3.ZERO, 12, "Drum")
		MeshFactory.cylinder(t, 0.40, 0.40, 0.06, Vector3(sx, 1.12, 1.30), Mats.painted(C_WOOD_DK, 0.9, 0.0), Vector3.ZERO, 12, "DrumLid")

# ================================================================= helpers
static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)

## Wipe the shared pine layer out of a precinct: env_builder builds the pine
## groves before decorate() runs, so instances that landed inside the shrine
## clearing or on the gate axis are shrunk to nothing instead of moved.
static func _clear_pines(root: Node3D, centre: Vector3, radius: float) -> void:
	var tree_mat := Mats.tree_dark()
	var tiny := Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -700.0, 0.0))
	for child in root.get_children():
		if not (child is MultiMeshInstance3D):
			continue
		var mmi := child as MultiMeshInstance3D
		if mmi == null:
			continue
		if mmi.material_override != tree_mat:
			continue
		var mm := mmi.multimesh
		if mm == null:
			continue
		for i in mm.instance_count:
			var p := mm.get_instance_transform(i).origin
			if Vector2(p.x - centre.x, p.z - centre.z).length() < radius:
				mm.set_instance_transform(i, tiny)
