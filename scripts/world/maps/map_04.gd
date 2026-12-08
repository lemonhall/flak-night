extends RefCounted
## MAP 04 — 云雾山峪 / Misty Karst Valley.
##
## An overcast valley airfield in the limestone country of southern China. The
## shared airfield sits on the valley floor; this module wraps it in the things
## that make the place read as a place rather than a flat green field:
##
##   * a chain of karst towers closing the horizon, mist pooling at their feet
##   * a seven-tier pagoda on a limestone pinnacle across the valley (landmark)
##   * drowned rice terraces stepping up the east slope, with bunds and paddies
##   * a whitewashed farm hamlet and a water mill at the foot of the terraces
##   * a rubble stone boundary wall with a tiled gate on the apron's east edge
##   * a timber watchtower, bamboo groves, a sagging power line, and the usual
##     apron-edge clutter (well, cart, jars, drying racks, straw stacks)
##
## Everything is procedural and reuses the shared textures. EnvBuilder builds
## the terrain, apron, runway, hangars, tower, fuel farm, emplacement, generic
## trees and the generic landmark before decorate() is called.

const PAGODA_POS := Vector3(-430.0, 0.0, 520.0)
const HILL_POS := Vector3(350.0, 0.0, 62.0)
const WALL_X := 180.0

# --------------------------------------------------------------------- theme

static func patch() -> Dictionary:
	return {
		"sky_top": Color(0.160, 0.190, 0.212),
		"sky_horizon": Color(0.455, 0.480, 0.472),
		"star": 0.0,
		"cloud": 0.86,
		"sun_dir": Vector3(-0.30, 0.46, -0.83),
		"sun_color": Color(0.860, 0.900, 0.880),
		"sun_energy": 0.95,
		"fog_color": Color(0.400, 0.435, 0.430),
		"fog_density": 0.00058,
		"ambient": 1.60,
		"daylight": 0.55,
		"ground": Color(0.135, 0.160, 0.108),
		"ground_rough": 0.90,
		"ground_tex": "res://textures/grass_albedo.png",
		"veg": "bamboo",
		"snow": false,
		"water": false,
		"searchlights": 1,
		"wall": Color(0.215, 0.205, 0.168),
		"roof": Color(0.112, 0.118, 0.104),
		"landmark": "none",
	}

# ------------------------------------------------------------------ decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2404
	var daylight: float = clampf(float(th.get("daylight", 0.0)), 0.0, 1.0)
	var dusk: float = 1.0 - daylight * 0.45

	_karst_range(root)
	_pagoda_pinnacle(root, dusk)
	_spire_pavilion(root, dusk)
	_terraces(root, rng)
	_village(root, dusk, rng)
	_stone_wall(root, dusk)
	_watchtower(root, dusk)
	_bamboo_groves(root, rng)
	_power_line(root)
	_foreground(root, dusk, rng)
	_mist(root)

# -------------------------------------------------------------------- karst

static func _karst_range(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "KarstRange"
	root.add_child(g)
	var rock := MeshFactory.mat(Color(0.238, 0.262, 0.236), 0.0, 0.93)
	var rock_dark := MeshFactory.mat(Color(0.126, 0.146, 0.134), 0.0, 0.96)
	var crown := MeshFactory.mat(Color(0.080, 0.116, 0.076), 0.0, 0.95)
	var far_rock := MeshFactory.mat(Color(0.300, 0.330, 0.322), 0.0, 0.94)

	# [base, bottom radius, top radius, height]
	var specs: Array = [
		[Vector3(-820.0, -8.0, 300.0), 152.0, 55.0, 118.0],
		[Vector3(-980.0, -10.0, 760.0), 190.0, 62.0, 152.0],
		[Vector3(-560.0, -6.0, 990.0), 138.0, 44.0, 128.0],
		[Vector3(175.0, -10.0, 1055.0), 208.0, 68.0, 164.0],
		[Vector3(700.0, -8.0, 870.0), 168.0, 52.0, 138.0],
		[Vector3(965.0, -6.0, 505.0), 148.0, 46.0, 112.0],
		[Vector3(855.0, -5.0, 110.0), 128.0, 40.0, 96.0],
		[Vector3(615.0, -6.0, -425.0), 158.0, 50.0, 124.0],
		[Vector3(235.0, -8.0, -755.0), 188.0, 57.0, 148.0],
		[Vector3(-300.0, -7.0, -830.0), 172.0, 54.0, 138.0],
		[Vector3(-720.0, -6.0, -420.0), 142.0, 44.0, 118.0],
		[Vector3(-1000.0, -8.0, -55.0), 162.0, 50.0, 128.0],
		[Vector3(-380.0, -4.0, -170.0), 62.0, 20.0, 58.0],
		[Vector3(430.0, -5.0, -300.0), 74.0, 24.0, 66.0],
	]
	for spec in specs:
		var base: Vector3 = spec[0]
		var rb: float = spec[1]
		var rt: float = spec[2]
		var h: float = spec[3]
		var yaw := float(int(absf(base.x)) % 9) * 0.31
		# talus skirt, then the sheer cliff above it
		MeshFactory.cylinder(g, rb, rb * 1.34, h * 0.22, base + Vector3(0.0, h * 0.11, 0.0), rock_dark, Vector3(0.0, yaw, 0.0), 14, "KarstSkirt")
		MeshFactory.cylinder(g, rt, rb, h, base + Vector3(0.0, h * 0.5, 0.0), rock, Vector3(0.0, -yaw, 0.0), 14, "Karst")
		# forested dome on the summit — the karst signature
		MeshFactory.sphere(g, 1.0, base + Vector3(0.0, h - rt * 0.30, 0.0), crown, Vector3(rt * 1.16, rt * 0.62, rt * 1.16), 14, "KarstCrown")
		# a knife-thin satellite spike beside the bigger towers
		if rb > 130.0:
			var off := Vector3(cos(yaw + 1.1), 0.0, sin(yaw + 1.1)) * rb * 0.72
			MeshFactory.cylinder(g, 5.0, 20.0, h * 0.62, base + off + Vector3(0.0, h * 0.31, 0.0), rock_dark, Vector3(0.0, 0.0, 0.05), 8, "KarstSpike")

	# deep ridge behind the towers, nearly lost in the haze
	var ridge: Array = [
		[Vector3(-1500.0, -40.0, 900.0), Vector3(760.0, 190.0, 520.0)],
		[Vector3(600.0, -45.0, 1450.0), Vector3(900.0, 230.0, 560.0)],
		[Vector3(1350.0, -40.0, -700.0), Vector3(680.0, 170.0, 480.0)]
	]
	for spec in ridge:
		var p: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		MeshFactory.sphere(g, 1.0, p, far_rock, s, 16, "FarRidge")

# ------------------------------------------------------------------- pagoda

static func _pagoda_pinnacle(root: Node3D, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "PagodaSpire"
	g.position = PAGODA_POS
	root.add_child(g)

	var rock := MeshFactory.mat(Color(0.232, 0.252, 0.228), 0.0, 0.94)
	var rock_dark := MeshFactory.mat(Color(0.118, 0.136, 0.126), 0.0, 0.96)
	var crown := MeshFactory.mat(Color(0.076, 0.110, 0.072), 0.0, 0.95)

	# three necks stacked to give the spire a craggy, leaning profile
	MeshFactory.cylinder(g, 62.0, 96.0, 30.0, Vector3(0.0, 15.0, 0.0), rock_dark, Vector3.ZERO, 13, "SpireBase")
	MeshFactory.cylinder(g, 40.0, 64.0, 34.0, Vector3(2.5, 47.0, -1.5), rock, Vector3(0.02, 0.4, 0.03), 12, "SpireMid")
	MeshFactory.cylinder(g, 27.0, 42.0, 26.0, Vector3(4.2, 76.0, -2.6), rock, Vector3(-0.02, 0.9, 0.04), 12, "SpireNeck")
	# mossy plateau the pagoda stands on
	MeshFactory.cylinder(g, 24.0, 29.0, 5.0, Vector3(4.6, 90.0, -2.9), crown, Vector3.ZERO, 16, "Plateau")

	var pg := Node3D.new()
	pg.name = "Pagoda"
	pg.position = Vector3(4.6, 92.0, -2.9)
	g.add_child(pg)

	var stone := Mats.painted(Color(0.318, 0.312, 0.286), 0.94, 0.0)
	var wood := Mats.painted(Color(0.232, 0.126, 0.096), 0.88, 0.02)
	var timber := Mats.painted(Color(0.146, 0.104, 0.076), 0.92, 0.0)
	var tile := Mats.painted(Color(0.096, 0.106, 0.098), 0.80, 0.10)
	var lit := Mats.warm_window(2.6)
	var gold := Mats.painted(Color(0.560, 0.430, 0.165), 0.42, 0.78)
	var pine_trunk := Mats.painted(Color(0.135, 0.112, 0.086), 0.95, 0.0)
	var pine_crown := Mats.painted(Color(0.062, 0.098, 0.066), 0.95, 0.0)

	# two stone terraces and a stair down the front
	MeshFactory.box(pg, Vector3(30.0, 2.6, 30.0), Vector3(0.0, 1.3, 0.0), stone, Vector3.ZERO, "Plinth")
	MeshFactory.box(pg, Vector3(25.0, 1.8, 25.0), Vector3(0.0, 3.5, 0.0), stone, Vector3.ZERO, "Plinth2")
	for i in 4:
		MeshFactory.box(pg, Vector3(5.4, 0.62, 0.95), Vector3(0.0, 0.31 + float(i) * 0.62, 17.4 - float(i) * 0.95), stone, Vector3.ZERO, "Stair")

	var y := 4.4
	for tier in 7:
		var w := 17.0 - float(tier) * 1.70
		var body_h := 3.40
		# balcony deck under the body
		MeshFactory.box(pg, Vector3(w + 2.6, 0.30, w + 2.6), Vector3(0.0, y + 0.15, 0.0), timber, Vector3.ZERO, "Balcony")
		MeshFactory.box(pg, Vector3(w, body_h, w), Vector3(0.0, y + 0.30 + body_h * 0.5, 0.0), wood, Vector3.ZERO, "Tier")
		# lit band of windows front and back
		MeshFactory.box(pg, Vector3(w * 0.52, 0.62, 0.16), Vector3(0.0, y + 1.92, w * 0.5 + 0.07), lit, Vector3.ZERO, "WindowF")
		MeshFactory.box(pg, Vector3(w * 0.52, 0.62, 0.16), Vector3(0.0, y + 1.92, -w * 0.5 - 0.07), lit, Vector3.ZERO, "WindowB")
		# pyramidal eave, wide enough to read from the apron
		var er := (w * 0.5 + 2.8) * 1.4142
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = er
		cone.height = 2.20
		cone.radial_segments = 4
		cone.rings = 1
		MeshFactory.mesh(pg, cone, tile, Vector3(0.0, y + 0.30 + body_h + 1.10, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "Eave")
		# upturned corner beams
		for k in 4:
			var ang := PI * 0.25 + PI * 0.5 * float(k)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var cp := dir * (er * 0.78) + Vector3(0.0, y + 0.30 + body_h + 0.86, 0.0)
			MeshFactory.box(pg, Vector3(3.4, 0.20, 0.55), cp, tile, Vector3(0.0, -ang, 0.34), "EaveTip")
		y += 0.30 + body_h + 0.28

	# finial: mast, five rings, glowing pearl
	MeshFactory.cylinder(pg, 0.30, 1.10, 1.20, Vector3(0.0, y + 0.50, 0.0), tile, Vector3.ZERO, 8, "FinialBase")
	MeshFactory.cylinder(pg, 0.10, 0.20, 8.20, Vector3(0.0, y + 5.50, 0.0), gold, Vector3.ZERO, 8, "Mast")
	for k in 5:
		var ry := y + 2.40 + float(k) * 1.15
		MeshFactory.torus(pg, 0.30, 0.82 - float(k) * 0.09, Vector3(0.0, ry, 0.0), gold, Vector3.ZERO, "Ring")
	MeshFactory.sphere(pg, 0.55, Vector3(0.0, y + 9.60, 0.0),
		MeshFactory.mat(Color(1.0, 0.72, 0.32), 0.0, 0.40, Color(1.0, 0.62, 0.24), 2.4), Vector3.ONE, 10, "FinialGlow")

	# pines stand on the cardinal sides of the platform and frame the silhouette
	for k in 4:
		var ang2 := PI * 0.5 * float(k) + 0.28
		var pp := Vector3(cos(ang2), 0.0, sin(ang2)) * 20.5 + Vector3(0.0, 0.42, 0.0)
		_pine(pg, pp, 10.5 + float(k % 2) * 3.6, pine_trunk, pine_crown, 0.4 + float(k) * 0.7)

	# one warm lamp so the pagoda reads again at dusk
	_lamp(pg, Vector3(0.0, 8.0, 0.0), Color(1.0, 0.74, 0.42), 1.4 * dusk, 42.0)

static func _spire_pavilion(root: Node3D, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "SisterSpire"
	g.position = Vector3(-660.0, 0.0, 610.0)
	root.add_child(g)
	var rock := MeshFactory.mat(Color(0.220, 0.242, 0.222), 0.0, 0.94)
	var rock_dark := MeshFactory.mat(Color(0.112, 0.130, 0.122), 0.0, 0.96)
	var crown := MeshFactory.mat(Color(0.072, 0.106, 0.070), 0.0, 0.95)
	var wood := Mats.painted(Color(0.226, 0.124, 0.094), 0.90, 0.02)
	var tile := Mats.painted(Color(0.094, 0.104, 0.096), 0.82, 0.10)

	MeshFactory.cylinder(g, 44.0, 62.0, 30.0, Vector3(0.0, 15.0, 0.0), rock_dark, Vector3.ZERO, 11, "SpireSkirt")
	MeshFactory.cylinder(g, 18.0, 46.0, 34.0, Vector3(0.0, 46.0, 0.0), rock, Vector3(0.02, 0.7, -0.02), 11, "SpireBody")
	MeshFactory.cylinder(g, 17.0, 21.0, 4.0, Vector3(0.0, 63.0, 0.0), crown, Vector3.ZERO, 14, "SpireTop")

	var pv := Node3D.new()
	pv.position = Vector3(0.0, 65.0, 0.0)
	g.add_child(pv)
	MeshFactory.box(pv, Vector3(11.0, 0.7, 11.0), Vector3(0.0, 0.35, 0.0), Mats.concrete(), Vector3.ZERO, "PavilionBase")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(pv, 0.24, 0.30, 4.2, Vector3(sx * 3.4, 2.8, sz * 3.4), wood, Vector3.ZERO, 8, "PavilionPost")
	MeshFactory.box(pv, Vector3(8.6, 0.28, 8.6), Vector3(0.0, 5.0, 0.0), wood, Vector3.ZERO, "PavilionDeck")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 7.4
	cone.height = 3.6
	cone.radial_segments = 4
	cone.rings = 1
	MeshFactory.mesh(pv, cone, tile, Vector3(0.0, 6.9, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "PavilionRoof")
	MeshFactory.sphere(pv, 0.30, Vector3(0.0, 9.1, 0.0),
		MeshFactory.mat(Color(1.0, 0.70, 0.34), 0.0, 0.4, Color(1.0, 0.58, 0.22), 2.0), Vector3.ONE, 8, "PavilionLantern")
	_lamp(pv, Vector3(0.0, 4.4, 0.0), Color(1.0, 0.72, 0.40), 1.1 * dusk, 26.0)

# ----------------------------------------------------------------- terraces

static func _terraces(root: Node3D, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "Terraces"
	g.position = HILL_POS
	root.add_child(g)
	var soil := Mats.painted(Color(0.148, 0.156, 0.106), 0.95, 0.0)
	var mud := Mats.painted(Color(0.098, 0.102, 0.080), 0.96, 0.0)
	var paddy := MeshFactory.mat(Color(0.058, 0.090, 0.086), 0.28, 0.13)
	var rice := Mats.painted(Color(0.168, 0.204, 0.096), 0.92, 0.0)
	var stone := Mats.painted(Color(0.252, 0.250, 0.228), 0.96, 0.0)

	for i in 9:
		var r := 100.0 - float(i) * 10.4
		var y := float(i) * 2.35
		var off := Vector3(rng.randf_range(-3.4, 3.4), 0.0, rng.randf_range(-3.4, 3.4))
		MeshFactory.cylinder(g, r, r + 1.0, 2.35, off + Vector3(0.0, y + 1.175, 0.0), soil, Vector3.ZERO, 26, "TerraceStep")
		MeshFactory.torus(g, r - 1.6, r + 0.5, off + Vector3(0.0, y + 2.32, 0.0), mud, Vector3.ZERO, "Bund")
		if i % 2 == 0:
			MeshFactory.cylinder(g, r - 2.5, r - 2.5, 0.10, off + Vector3(0.0, y + 2.40, 0.0), paddy, Vector3.ZERO, 24, "Paddy")
		else:
			MeshFactory.cylinder(g, r - 2.5, r - 2.5, 0.12, off + Vector3(0.0, y + 2.40, 0.0), rice, Vector3.ZERO, 24, "Rice")
		# stone-faced riser on the near (west) arc, where it is actually seen
		if i < 7:
			MeshFactory.box(g, Vector3(0.9, 2.35, 9.0), off + Vector3(-(r + 0.3), y + 1.18, 0.0), stone, Vector3.ZERO, "RiserFace")

	# crest shrine and its pines
	var crest := Node3D.new()
	crest.name = "CrestShrine"
	crest.position = Vector3(0.0, 21.15, 0.0)
	g.add_child(crest)
	MeshFactory.box(crest, Vector3(3.4, 0.5, 3.0), Vector3(0.0, 0.25, 0.0), stone, Vector3.ZERO, "ShrineBase")
	MeshFactory.box(crest, Vector3(2.6, 2.2, 2.2), Vector3(0.0, 1.6, 0.0), Mats.painted(Color(0.300, 0.286, 0.256), 0.95, 0.0), Vector3.ZERO, "Shrine")
	var sroof := CylinderMesh.new()
	sroof.top_radius = 0.0
	sroof.bottom_radius = 3.3
	sroof.height = 1.5
	sroof.radial_segments = 4
	sroof.rings = 1
	MeshFactory.mesh(crest, sroof, Mats.painted(Color(0.092, 0.100, 0.094), 0.82, 0.1), Vector3(0.0, 3.4, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "ShrineRoof")
	MeshFactory.box(crest, Vector3(0.5, 0.6, 0.12), Vector3(0.0, 1.7, 1.14), Mats.warm_window(1.4), Vector3.ZERO, "ShrineLamp")
	var pine_trunk := Mats.painted(Color(0.132, 0.110, 0.084), 0.95, 0.0)
	var pine_crown := Mats.painted(Color(0.060, 0.096, 0.064), 0.95, 0.0)
	_pine(crest, Vector3(-8.0, 0.0, 3.0), 13.0, pine_trunk, pine_crown, 0.6)
	_pine(crest, Vector3(7.5, 0.0, -4.0), 16.0, pine_trunk, pine_crown, 1.4)
	_pine(crest, Vector3(2.0, 0.0, 9.5), 11.0, pine_trunk, pine_crown, 2.2)

# ------------------------------------------------------------------- village

static func _village(root: Node3D, dusk: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "Hamlet"
	root.add_child(g)

	_farmhouse(g, Vector3(232.0, 0.0, 78.0), -1.42, 1.0, dusk)
	_farmhouse(g, Vector3(247.0, 0.0, 100.0), -1.92, 0.92, dusk)
	_farmhouse(g, Vector3(238.0, 0.0, 46.0), -1.18, 0.86, dusk)

	var stone := Mats.painted(Color(0.262, 0.258, 0.234), 0.96, 0.0)
	var tile := Mats.painted(Color(0.094, 0.102, 0.096), 0.82, 0.10)
	var straw := Mats.painted(Color(0.310, 0.272, 0.150), 0.95, 0.0)

	# courtyard walls between the houses
	var yard: Array = [
		[Vector3(228.0, 0.0, 92.0), Vector3(0.45, 1.35, 22.0)],
		[Vector3(240.0, 0.0, 62.0), Vector3(20.0, 1.30, 0.45)],
		[Vector3(252.0, 0.0, 92.0), Vector3(0.45, 1.25, 18.0)]
	]
	for spec in yard:
		var p: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		MeshFactory.box(g, s, p + Vector3(0.0, s.y * 0.5, 0.0), stone, Vector3.ZERO, "YardWall")
		MeshFactory.box(g, Vector3(s.x + 0.35, 0.22, s.z + 0.35), p + Vector3(0.0, s.y + 0.11, 0.0), tile, Vector3.ZERO, "YardCap")

	# straw stacks and a drying floor in the yard
	for i in 3:
		var a := 0.7 + float(i) * 2.1
		var hp := Vector3(222.0 + cos(a) * 6.0, 0.0, 70.0 + sin(a) * 7.0)
		var hcone := CylinderMesh.new()
		hcone.top_radius = 0.0
		hcone.bottom_radius = 2.1
		hcone.height = 3.2
		hcone.radial_segments = 10
		MeshFactory.mesh(g, hcone, straw, hp + Vector3(0.0, 1.6, 0.0), Vector3(0.0, rng.randf_range(0.0, TAU), 0.0), Vector3.ONE, "StrawStack")
		MeshFactory.cylinder(g, 2.2, 2.3, 0.5, hp + Vector3(0.0, 0.25, 0.0), Mats.painted(Color(0.196, 0.176, 0.120), 0.96, 0.0), Vector3.ZERO, 10, "StrawBase")
	MeshFactory.box(g, Vector3(9.0, 0.10, 7.0), Vector3(228.0, 0.05, 84.0), Mats.concrete(), Vector3.ZERO, "DryingFloor")

	_mill(g, dusk)

static func _farmhouse(parent: Node3D, pos: Vector3, yaw: float, scale_f: float, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "Farmhouse"
	g.position = pos
	g.rotation.y = yaw
	g.scale = Vector3.ONE * scale_f
	parent.add_child(g)
	var plaster := Mats.painted(Color(0.448, 0.436, 0.386), 0.95, 0.0)
	var timber := Mats.painted(Color(0.150, 0.114, 0.084), 0.93, 0.0)
	var tile := Mats.painted(Color(0.090, 0.098, 0.092), 0.80, 0.12)
	var stone := Mats.painted(Color(0.252, 0.250, 0.228), 0.96, 0.0)
	var dark := Mats.painted(Color(0.062, 0.060, 0.056), 0.92, 0.0)
	var w := 9.4
	var d := 6.6
	var h := 3.3

	MeshFactory.box(g, Vector3(w + 0.7, 0.60, d + 0.7), Vector3(0.0, 0.30, 0.0), stone, Vector3.ZERO, "Base")
	MeshFactory.box(g, Vector3(w, h, d), Vector3(0.0, 0.60 + h * 0.5, 0.0), plaster, Vector3.ZERO, "Body")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.26, h, 0.26), Vector3(sx * (w * 0.5 - 0.15), 0.60 + h * 0.5, d * 0.5 - 0.14), timber, Vector3.ZERO, "Post")
		MeshFactory.box(g, Vector3(0.26, h, 0.26), Vector3(sx * (w * 0.5 - 0.15), 0.60 + h * 0.5, -d * 0.5 + 0.14), timber, Vector3.ZERO, "Post")
	MeshFactory.box(g, Vector3(w + 0.3, 0.22, 0.22), Vector3(0.0, 0.60 + h - 0.28, d * 0.5 - 0.12), timber, Vector3.ZERO, "Beam")

	var wall_top := 0.60 + h
	var ridge_y := wall_top + 2.70
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(w * 0.60, 0.20, d + 1.9), Vector3(sx * 2.465, ridge_y - 1.365, 0.0), tile, Vector3(0.0, 0.0, sx * -0.506), "Roof")
		MeshFactory.box(g, Vector3(2.60, 0.16, 0.44), Vector3(sx * 4.55, wall_top + 0.10, d * 0.5 + 0.80), tile, Vector3(0.0, 0.0, sx * 0.30), "EaveCurl")
	MeshFactory.box(g, Vector3(w * 0.42, 0.26, d + 2.1), Vector3(0.0, ridge_y, 0.0), timber, Vector3.ZERO, "Ridge")

	# door, lit window with a lattice, chimney
	MeshFactory.box(g, Vector3(1.15, 2.15, 0.12), Vector3(1.95, 1.67, d * 0.5 + 0.02), timber, Vector3.ZERO, "Door")
	MeshFactory.box(g, Vector3(1.35, 1.15, 0.10), Vector3(-2.30, 2.35, d * 0.5 + 0.03), dark, Vector3.ZERO, "WindowRecess")
	MeshFactory.box(g, Vector3(1.15, 0.95, 0.07), Vector3(-2.30, 2.35, d * 0.5 + 0.08), Mats.warm_window(1.7), Vector3.ZERO, "WindowPane")
	MeshFactory.box(g, Vector3(0.06, 0.95, 0.06), Vector3(-2.30, 2.35, d * 0.5 + 0.12), timber, Vector3.ZERO, "Mullion")
	MeshFactory.box(g, Vector3(1.15, 0.06, 0.06), Vector3(-2.30, 2.35, d * 0.5 + 0.12), timber, Vector3.ZERO, "Mullion")
	MeshFactory.box(g, Vector3(0.72, 1.45, 0.72), Vector3(w * 0.30, ridge_y - 0.85, -d * 0.18), stone, Vector3.ZERO, "Chimney")
	MeshFactory.box(g, Vector3(0.92, 0.14, 0.92), Vector3(w * 0.30, ridge_y - 0.12, -d * 0.18), dark, Vector3.ZERO, "ChimneyCap")

	_lamp(g, Vector3(0.0, 2.10, d * 0.5 + 1.35), Color(1.0, 0.76, 0.44), 1.5 * dusk, 15.0)

static func _mill(parent: Node3D, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "WaterMill"
	g.position = Vector3(236.0, 0.0, 2.0)
	g.rotation.y = -0.92
	parent.add_child(g)
	var wood := Mats.painted(Color(0.180, 0.142, 0.100), 0.94, 0.0)
	var dark := Mats.painted(Color(0.088, 0.086, 0.078), 0.92, 0.0)
	var tile := Mats.painted(Color(0.092, 0.100, 0.094), 0.82, 0.10)
	var stone := Mats.painted(Color(0.246, 0.244, 0.222), 0.96, 0.0)
	var water := MeshFactory.mat(Color(0.052, 0.082, 0.080), 0.30, 0.12)

	MeshFactory.box(g, Vector3(7.6, 0.7, 6.6), Vector3(0.0, 0.35, 0.0), stone, Vector3.ZERO, "MillBase")
	MeshFactory.box(g, Vector3(7.0, 3.6, 6.0), Vector3(0.0, 2.5, 0.0), wood, Vector3.ZERO, "MillBody")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(4.4, 0.22, 7.2), Vector3(sx * 1.75, 5.40, 0.0), tile, Vector3(0.0, 0.0, sx * -0.50), "MillRoof")
	MeshFactory.box(g, Vector3(3.6, 0.20, 7.4), Vector3(0.0, 6.40, 0.0), wood, Vector3.ZERO, "MillRidge")
	MeshFactory.box(g, Vector3(1.05, 1.95, 0.10), Vector3(-1.55, 1.80, 3.04), dark, Vector3.ZERO, "MillDoor")
	MeshFactory.box(g, Vector3(0.95, 0.80, 0.08), Vector3(1.70, 2.45, 3.04), Mats.warm_window(1.5), Vector3.ZERO, "MillWindow")
	MeshFactory.cylinder(g, 0.20, 0.20, 2.4, Vector3(2.30, 6.10, -1.40), Mats.steel(), Vector3.ZERO, 6, "MillStack")

	# wheel: two rims, spokes and paddles, axis along local X
	var wheel := Node3D.new()
	wheel.name = "WaterWheel"
	wheel.position = Vector3(-4.35, 3.10, 1.30)
	wheel.rotation.z = PI * 0.5
	g.add_child(wheel)
	var rim := Mats.painted(Color(0.164, 0.128, 0.092), 0.94, 0.0)
	var hub := Mats.painted(Color(0.120, 0.102, 0.078), 0.94, 0.0)
	MeshFactory.torus(wheel, 3.10, 3.40, Vector3(0.0, 0.34, 0.0), rim, Vector3.ZERO, "WheelRim")
	MeshFactory.torus(wheel, 3.10, 3.40, Vector3(0.0, -0.34, 0.0), rim, Vector3.ZERO, "WheelRim")
	for k in 8:
		var a := TAU * float(k) / 8.0
		MeshFactory.box(wheel, Vector3(0.16, 3.30, 0.16), Vector3(cos(a) * 1.65, 0.0, sin(a) * 1.65), rim, Vector3(0.0, 0.0, 0.0), "Spoke")
		MeshFactory.box(wheel, Vector3(1.10, 0.10, 0.86), Vector3(cos(a) * 3.05, 0.0, sin(a) * 3.05), rim, Vector3(0.0, -a, 0.0), "Paddle")
	MeshFactory.cylinder(wheel, 0.34, 0.34, 1.10, Vector3.ZERO, hub, Vector3.ZERO, 10, "Hub")

	# flume feeding the wheel, and the tail race below it
	MeshFactory.box(g, Vector3(1.30, 0.28, 5.20), Vector3(-4.30, 6.55, -1.10), wood, Vector3(-0.32, 0.0, 0.0), "Flume")
	MeshFactory.box(g, Vector3(2.6, 0.08, 6.4), Vector3(-4.20, 0.05, 1.20), water, Vector3.ZERO, "TailRace")
	MeshFactory.box(g, Vector3(0.30, 1.10, 6.6), Vector3(-5.55, 0.55, 1.20), stone, Vector3.ZERO, "RaceWall")
	_lamp(g, Vector3(0.0, 2.30, 3.60), Color(1.0, 0.74, 0.42), 1.2 * dusk, 14.0)

# ---------------------------------------------------------------- stone wall

static func _stone_wall(root: Node3D, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "StoneWall"
	root.add_child(g)
	var stone := Mats.painted(Color(0.262, 0.262, 0.238), 0.96, 0.0)
	var stone_dark := Mats.painted(Color(0.142, 0.146, 0.132), 0.97, 0.0)
	var cap := Mats.painted(Color(0.104, 0.108, 0.100), 0.90, 0.08)
	var moss := Mats.painted(Color(0.108, 0.136, 0.092), 0.95, 0.0)
	var wood := Mats.painted(Color(0.176, 0.130, 0.094), 0.93, 0.0)
	var tile := Mats.painted(Color(0.092, 0.100, 0.094), 0.82, 0.10)

	# four runs, broken by the gate and a collapsed stretch
	var runs: Array = [
		[-130.0, -94.0],
		[-86.0, -46.0],
		[-40.0, 6.0],
		[12.0, 58.0]
	]
	for run in runs:
		var z0: float = run[0]
		var z1: float = run[1]
		var span: float = z1 - z0
		var count: int = maxi(1, int(round(span / 8.6)))
		var seg_len: float = span / float(count)
		for k in count:
			var h := 2.30
			if k == 1 and count > 2:
				h = 1.42
			var z := z0 + seg_len * (float(k) + 0.5)
			MeshFactory.box(g, Vector3(1.05, h, seg_len - 0.06), Vector3(WALL_X, h * 0.5, z), stone, Vector3.ZERO, "WallSeg")
			MeshFactory.box(g, Vector3(1.18, 0.52, seg_len - 0.06), Vector3(WALL_X, 0.26, z), stone_dark, Vector3.ZERO, "WallFoot")
			MeshFactory.box(g, Vector3(1.34, 0.26, seg_len + 0.14), Vector3(WALL_X, h + 0.13, z), cap, Vector3.ZERO, "WallCap")
			if k % 2 == 0:
				MeshFactory.sphere(g, 1.0, Vector3(WALL_X + 0.62, h - 0.22, z), moss, Vector3(0.14, 0.20, seg_len * 0.34), 8, "Moss")
	# a fallen span
	MeshFactory.box(g, Vector3(1.05, 2.30, 2.6), Vector3(WALL_X - 1.80, 0.62, -42.0), stone, Vector3(0.0, 0.55, 1.22), "FallenWall")
	MeshFactory.box(g, Vector3(1.30, 0.24, 2.7), Vector3(WALL_X - 3.05, 1.30, -40.4), cap, Vector3(0.0, 0.55, 1.22), "FallenCap")

	# gate: two piers, a timber lintel, a tiled roof, doors and lanterns
	var gate := Node3D.new()
	gate.name = "Gate"
	gate.position = Vector3(WALL_X, 0.0, -90.0)
	g.add_child(gate)
	for sz in [-4.4, 4.4]:
		MeshFactory.box(gate, Vector3(2.10, 0.55, 2.10), Vector3(0.0, 0.27, sz), stone_dark, Vector3.ZERO, "PierFoot")
		MeshFactory.box(gate, Vector3(1.70, 4.55, 1.70), Vector3(0.0, 2.55, sz), stone, Vector3.ZERO, "Pier")
		MeshFactory.box(gate, Vector3(1.95, 0.24, 1.95), Vector3(0.0, 4.92, sz), cap, Vector3.ZERO, "PierCap")
	MeshFactory.box(gate, Vector3(1.10, 0.52, 10.4), Vector3(0.0, 5.20, 0.0), wood, Vector3.ZERO, "Lintel")
	for sx2 in [-1.0, 1.0]:
		MeshFactory.box(gate, Vector3(1.75, 0.18, 11.20), Vector3(sx2 * 0.80, 5.70, 0.0), tile, Vector3(0.0, 0.0, sx2 * -0.40), "GateRoof")
	MeshFactory.box(gate, Vector3(0.36, 0.26, 11.30), Vector3(0.0, 6.02, 0.0), wood, Vector3.ZERO, "GateRidge")
	MeshFactory.box(gate, Vector3(0.16, 3.40, 3.00), Vector3(0.0, 2.10, -1.62), wood, Vector3.ZERO, "DoorLeaf")
	MeshFactory.box(gate, Vector3(0.16, 3.40, 3.00), Vector3(0.0, 2.10, 1.62), wood, Vector3.ZERO, "DoorLeaf")
	for sz in [-0.55, 0.55]:
		MeshFactory.box(gate, Vector3(0.34, 0.44, 0.30), Vector3(-0.14, 2.60, sz), MeshFactory.mat(Color(1.0, 0.78, 0.46), 0.0, 0.4, Color(1.0, 0.68, 0.32), 3.0), Vector3.ZERO, "Lantern")
	_lamp(gate, Vector3(0.0, 3.20, 0.0), Color(1.0, 0.74, 0.42), 1.8 * dusk, 18.0)

# --------------------------------------------------------------- watchtower

static func _watchtower(root: Node3D, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "Watchtower"
	g.position = Vector3(196.0, 0.0, 42.0)
	g.rotation.y = -0.28
	root.add_child(g)
	var wood := Mats.painted(Color(0.188, 0.146, 0.104), 0.94, 0.0)
	var wood_dark := Mats.painted(Color(0.126, 0.098, 0.072), 0.95, 0.0)
	var stone := Mats.painted(Color(0.246, 0.244, 0.222), 0.96, 0.0)
	var tile := Mats.painted(Color(0.090, 0.098, 0.092), 0.82, 0.10)
	var rope := Mats.painted(Color(0.320, 0.284, 0.196), 0.95, 0.0)

	MeshFactory.box(g, Vector3(8.2, 0.45, 8.2), Vector3(0.0, 0.22, 0.0), stone, Vector3.ZERO, "Footing")
	# splayed legs
	var leg_top := 11.9
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var bx: float = 3.10 * sx
			var bz: float = 3.10 * sz
			var tx: float = 1.70 * sx
			var tz: float = 1.70 * sz
			var mid := Vector3((bx + tx) * 0.5, leg_top * 0.5, (bz + tz) * 0.5)
			var rot: Vector3 = Vector3(atan2(tz - bz, leg_top), 0.0, -atan2(tx - bx, leg_top))
			MeshFactory.cylinder(g, 0.15, 0.24, leg_top + 0.3, mid, wood, rot, 8, "Leg")
			MeshFactory.box(g, Vector3(0.70, 0.40, 0.70), Vector3(bx, 0.20, bz), stone, Vector3.ZERO, "LegFoot")
	# girts and X bracing on all four faces
	for k in 3:
		var y := 3.30 + float(k) * 2.90
		var half := 3.10 - (3.10 - 1.70) * (y / leg_top)
		var drop := 2.90 if k > 0 else 3.20
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(half * 2.0, 0.16, 0.16), Vector3(0.0, y, sz * half), wood_dark, Vector3.ZERO, "Girt")
		for sx in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.16, 0.16, half * 2.0), Vector3(sx * half, y, 0.0), wood_dark, Vector3.ZERO, "Girt")
		for sz in [-1.0, 1.0]:
			_beam(g, Vector3(-half, y, sz * half), Vector3(half, y - drop, sz * half), 0.13, wood_dark, "Brace")
			_beam(g, Vector3(half, y, sz * half), Vector3(-half, y - drop, sz * half), 0.13, wood_dark, "Brace")

	# deck, railing, hut, hipped roof
	var deck_y := 12.05
	MeshFactory.box(g, Vector3(6.30, 0.26, 6.30), Vector3(0.0, deck_y, 0.0), wood, Vector3.ZERO, "Deck")
	for k in 6:
		var t := -2.85 + float(k) * 1.14
		MeshFactory.box(g, Vector3(0.16, 0.12, 6.30), Vector3(t, deck_y - 0.20, 0.0), wood_dark, Vector3.ZERO, "Joist")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.16, 1.05, 0.16), Vector3(sx * 3.00, deck_y + 0.65, sz * 3.00), wood_dark, Vector3.ZERO, "RailPost")
	for sz in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(6.20, 0.13, 0.13), Vector3(0.0, deck_y + 1.12, sz * 3.00), wood, Vector3.ZERO, "Rail")
		MeshFactory.box(g, Vector3(6.20, 0.10, 0.10), Vector3(0.0, deck_y + 0.66, sz * 3.00), wood, Vector3.ZERO, "Rail")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.13, 0.13, 6.20), Vector3(sx * 3.00, deck_y + 1.12, 0.0), wood, Vector3.ZERO, "Rail")
		MeshFactory.box(g, Vector3(0.10, 0.10, 6.20), Vector3(sx * 3.00, deck_y + 0.66, 0.0), wood, Vector3.ZERO, "Rail")

	MeshFactory.box(g, Vector3(4.60, 2.50, 4.60), Vector3(0.0, deck_y + 1.40, 0.0), wood, Vector3.ZERO, "Hut")
	MeshFactory.box(g, Vector3(1.05, 1.85, 0.10), Vector3(0.0, deck_y + 1.10, 2.32), wood_dark, Vector3.ZERO, "HutDoor")
	MeshFactory.box(g, Vector3(1.40, 0.85, 0.08), Vector3(-1.30, deck_y + 1.70, 2.33), Mats.warm_window(1.6), Vector3.ZERO, "HutWindow")
	MeshFactory.box(g, Vector3(1.40, 0.85, 0.08), Vector3(1.30, deck_y + 1.70, 2.33), Mats.warm_window(1.6), Vector3.ZERO, "HutWindow")
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 5.0
	roof.height = 2.0
	roof.radial_segments = 4
	roof.rings = 1
	MeshFactory.mesh(g, roof, tile, Vector3(0.0, deck_y + 3.65, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "HutRoof")
	MeshFactory.box(g, Vector3(0.30, 0.55, 0.30), Vector3(0.0, deck_y + 4.85, 0.0), wood_dark, Vector3.ZERO, "Finial")

	# bell under the eave
	MeshFactory.cylinder(g, 0.06, 0.06, 0.55, Vector3(2.10, deck_y + 2.95, 2.10), rope, Vector3.ZERO, 6, "BellRope")
	MeshFactory.sphere(g, 0.30, Vector3(2.10, deck_y + 2.62, 2.10), Mats.painted(Color(0.300, 0.250, 0.120), 0.55, 0.65), Vector3(1.0, 0.92, 1.0), 10, "Bell")

	# banner and ladder
	MeshFactory.box(g, Vector3(0.10, 2.30, 1.30), Vector3(-2.36, deck_y + 2.10, 1.10), Mats.painted(Color(0.290, 0.108, 0.086), 0.94, 0.0), Vector3.ZERO, "Banner")
	MeshFactory.box(g, Vector3(0.09, 0.09, 1.45), Vector3(-2.36, deck_y + 3.30, 1.10), wood_dark, Vector3.ZERO, "BannerPole")
	for sx in [-1.0, 1.0]:
		_beam(g, Vector3(sx * 0.34, 0.10, 3.45), Vector3(sx * 0.34, deck_y - 0.20, 3.05), 0.11, wood_dark, "Ladder")
	for k in 11:
		var t := float(k) / 11.0
		var y := 0.10 + (deck_y - 0.30) * t
		var z := 3.45 - 0.40 * t
		MeshFactory.box(g, Vector3(0.76, 0.08, 0.08), Vector3(0.0, y, z), wood_dark, Vector3.ZERO, "Rung")

	# beacon
	MeshFactory.sphere(g, 0.20, Vector3(0.0, deck_y + 5.10, 0.0),
		MeshFactory.mat(Color(1.0, 0.24, 0.12), 0.0, 0.4, Color(1.0, 0.14, 0.06), 7.0), Vector3.ONE, 8, "Beacon")
	_lamp(g, Vector3(0.0, deck_y + 1.60, 0.0), Color(1.0, 0.76, 0.44), 2.0 * dusk, 20.0)

# ------------------------------------------------------------------- bamboo

static func _bamboo_groves(root: Node3D, rng: RandomNumberGenerator) -> void:
	var groves: Array = [
		[Vector3(-226.0, 0.0, 96.0), 26.0, 18],
		[Vector3(230.0, 0.0, -18.0), 28.0, 20],
		[Vector3(-262.0, 0.0, 226.0), 34.0, 22],
		[Vector3(300.0, 0.0, -120.0), 40.0, 24],
		[Vector3(-320.0, 0.0, -230.0), 45.0, 26]
	]
	var total := 0
	for spec in groves:
		total += int(spec[2])

	var culm := CylinderMesh.new()
	culm.top_radius = 0.055
	culm.bottom_radius = 0.105
	culm.height = 1.0
	culm.radial_segments = 6
	culm.rings = 1
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.0
	leaf.bottom_radius = 1.0
	leaf.height = 2.6
	leaf.radial_segments = 6
	leaf.rings = 1

	var mm_culm := MultiMesh.new()
	mm_culm.transform_format = MultiMesh.TRANSFORM_3D
	mm_culm.mesh = culm
	mm_culm.instance_count = total
	var mm_leaf := MultiMesh.new()
	mm_leaf.transform_format = MultiMesh.TRANSFORM_3D
	mm_leaf.use_colors = true
	mm_leaf.mesh = leaf
	mm_leaf.instance_count = total * 2

	var litter := Node3D.new()
	litter.name = "BambooLitter"
	root.add_child(litter)
	var litter_mat := Mats.painted(Color(0.086, 0.104, 0.070), 0.97, 0.0)
	for spec in groves:
		var c: Vector3 = spec[0]
		var rad: float = spec[1]
		MeshFactory.cylinder(litter, rad * 0.92, rad, 0.10, c + Vector3(0.0, 0.05, 0.0), litter_mat, Vector3.ZERO, 16, "Litter")

	var i := 0
	var li := 0
	for spec in groves:
		var centre: Vector3 = spec[0]
		var rad2: float = spec[1]
		var count: int = spec[2]
		var made := 0
		var guard := 0
		while made < count and guard < count * 12:
			guard += 1
			var a := rng.randf_range(0.0, TAU)
			var r := sqrt(rng.randf_range(0.0, 1.0)) * rad2
			var p := centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
			if absf(p.x) < 152.0 and absf(p.z) < 142.0:
				continue
			if absf(p.x) < 284.0 and p.z > 134.0 and p.z < 202.0:
				continue
			# keep the hamlet, the mill and the terrace toe clear of culms
			if p.x > 214.0 and p.x < 270.0 and p.z > -14.0 and p.z < 114.0:
				continue
			var height := rng.randf_range(8.5, 14.5)
			var yaw := rng.randf_range(0.0, TAU)
			var tilt := rng.randf_range(-0.10, 0.10)
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
			var up_dir := basis * Vector3(0.0, 1.0, 0.0)
			var base := p + Vector3(0.0, 0.06, 0.0)
			var mid := base + up_dir * (height * 0.5)
			var sc := Vector3(1.0, height, 1.0)
			mm_culm.set_instance_transform(i, Transform3D(basis.scaled(sc), mid))
			# two leaf clusters per culm
			for k in 2:
				var along := 0.70 + 0.24 * float(k)
				var lpos := base + up_dir * (height * along)
				var lscale := rng.randf_range(1.35, 2.30) * (1.0 - 0.18 * float(k))
				var lb := Basis(Vector3.UP, yaw + float(k) * 1.7).scaled(Vector3(lscale, lscale * 1.25, lscale))
				mm_leaf.set_instance_transform(li, Transform3D(lb, lpos))
				var sh := rng.randf_range(0.82, 1.14)
				mm_leaf.set_instance_color(li, Color(sh, sh * rng.randf_range(0.94, 1.06), sh * 0.92))
				li += 1
			made += 1
			i += 1
	mm_culm.visible_instance_count = i
	mm_leaf.visible_instance_count = li

	var culm_mat := Mats.painted(Color(0.118, 0.148, 0.086), 0.92, 0.0)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.092, 0.140, 0.074)
	leaf_mat.roughness = 0.94
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mmi_c := MultiMeshInstance3D.new()
	mmi_c.name = "BambooCulms"
	mmi_c.multimesh = mm_culm
	mmi_c.material_override = culm_mat
	mmi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi_c)
	var mmi_l := MultiMeshInstance3D.new()
	mmi_l.name = "BambooCrowns"
	mmi_l.multimesh = mm_leaf
	mmi_l.material_override = leaf_mat
	mmi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi_l)

# --------------------------------------------------------------- power line

static func _power_line(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "PowerLine"
	root.add_child(g)
	var wood := Mats.painted(Color(0.170, 0.136, 0.100), 0.95, 0.0)
	var wire := MeshFactory.mat(Color(0.106, 0.112, 0.118), 0.55, 0.62)
	var insul := Mats.painted(Color(0.360, 0.352, 0.320), 0.70, 0.10)
	var steel := Mats.steel()

	var tops: Array = []
	for k in 5:
		var z := -128.0 + float(k) * 64.0
		var base := Vector3(-192.0, 0.0, z)
		MeshFactory.cylinder(g, 0.16, 0.25, 11.6, base + Vector3(0.0, 5.8, 0.0), wood, Vector3(0.008 * float(k % 2), 0.0, 0.0), 8, "Pole")
		MeshFactory.box(g, Vector3(2.9, 0.14, 0.14), base + Vector3(0.0, 10.95, 0.0), wood, Vector3.ZERO, "Crossarm")
		MeshFactory.box(g, Vector3(0.14, 0.14, 2.3), base + Vector3(-0.55, 10.30, 0.0), wood, Vector3.ZERO, "Brace")
		for sx in [-1.0, 0.0, 1.0]:
			MeshFactory.cylinder(g, 0.09, 0.11, 0.22, base + Vector3(sx * 1.20, 11.12, 0.0), insul, Vector3.ZERO, 6, "Insulator")
		if k == 2:
			MeshFactory.cylinder(g, 0.45, 0.45, 1.25, base + Vector3(0.85, 9.30, 0.0), steel, Vector3.ZERO, 10, "Transformer")
			MeshFactory.box(g, Vector3(0.06, 1.10, 0.06), base + Vector3(0.85, 9.30, 0.50), steel, Vector3.ZERO, "Drop")
		tops.append(base + Vector3(0.0, 11.24, 0.0))

	# three conductors per span, sagging in the middle
	for k in 4:
		var a: Vector3 = tops[k]
		var b: Vector3 = tops[k + 1]
		for sx in [-1.20, 0.0, 1.20]:
			var p0 := a + Vector3(sx, 0.0, 0.0)
			var p1 := b + Vector3(sx, 0.0, 0.0)
			var pv := (p0 + p1) * 0.5 + Vector3(0.0, -1.05, 0.0)
			_beam(g, p0, pv, 0.05, wire, "Wire")
			_beam(g, pv, p1, 0.05, wire, "Wire")

# --------------------------------------------------------------- foreground

static func _foreground(root: Node3D, dusk: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "ApronEdge"
	root.add_child(g)
	_well(g, Vector3(-174.0, 0.0, 34.0), 0.35)
	_jars(g, Vector3(-172.0, 0.0, 88.0), -0.4, rng)
	_racks(g, Vector3(-176.0, 0.0, -10.0), 0.18, rng)
	_haystacks(g, Vector3(-180.0, 0.0, 74.0), 0.0, rng)
	_cart(g, Vector3(176.0, 0.0, 86.0), -0.55)
	_stone_lantern(g, Vector3(176.0, 0.0, 14.0), 0.0, dusk)

static func _well(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.name = "Well"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var stone := Mats.painted(Color(0.268, 0.266, 0.240), 0.96, 0.0)
	var wood := Mats.painted(Color(0.176, 0.134, 0.096), 0.94, 0.0)
	var dark := Mats.painted(Color(0.086, 0.086, 0.080), 0.94, 0.0)
	var tile := Mats.painted(Color(0.094, 0.102, 0.096), 0.82, 0.10)

	MeshFactory.cylinder(g, 1.36, 1.52, 1.15, Vector3(0.0, 0.575, 0.0), stone, Vector3.ZERO, 16, "Ring")
	MeshFactory.torus(g, 1.24, 1.56, Vector3(0.0, 1.16, 0.0), dark, Vector3.ZERO, "Rim")
	MeshFactory.cylinder(g, 1.10, 1.10, 0.06, Vector3(0.0, 0.96, 0.0), MeshFactory.mat(Color(0.048, 0.076, 0.078), 0.30, 0.12), Vector3.ZERO, 14, "Water")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.17, 2.30, 0.17), Vector3(sx * 1.18, 1.55, 0.0), wood, Vector3.ZERO, "Post")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(1.75, 0.14, 2.30), Vector3(sx * 0.72, 2.86, 0.0), tile, Vector3(0.0, 0.0, sx * -0.42), "WellRoof")
	MeshFactory.box(g, Vector3(0.30, 0.16, 2.40), Vector3(0.0, 3.18, 0.0), wood, Vector3.ZERO, "WellRidge")
	MeshFactory.cylinder(g, 0.11, 0.11, 2.00, Vector3(0.0, 2.30, 0.0), wood, Vector3(0.0, 0.0, PI * 0.5), 8, "Winch")
	MeshFactory.box(g, Vector3(0.04, 1.05, 0.04), Vector3(0.0, 1.72, 0.0), Mats.painted(Color(0.320, 0.284, 0.196), 0.95, 0.0), Vector3.ZERO, "Rope")
	MeshFactory.cylinder(g, 0.22, 0.18, 0.34, Vector3(0.0, 1.10, 0.0), wood, Vector3.ZERO, 10, "Bucket")
	MeshFactory.box(g, Vector3(0.05, 0.34, 0.05), Vector3(1.30, 2.56, 0.42), dark, Vector3.ZERO, "LanternHook")
	MeshFactory.box(g, Vector3(0.26, 0.34, 0.26), Vector3(1.30, 2.28, 0.42), Mats.warm_window(1.2), Vector3.ZERO, "WellLantern")

static func _jars(parent: Node3D, pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "JarStack"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var clay := Mats.painted(Color(0.300, 0.196, 0.130), 0.90, 0.0)
	var clay_dark := Mats.painted(Color(0.206, 0.140, 0.098), 0.92, 0.0)
	var wood := Mats.painted(Color(0.190, 0.152, 0.108), 0.94, 0.0)
	var straw := Mats.painted(Color(0.300, 0.262, 0.148), 0.95, 0.0)

	MeshFactory.box(g, Vector3(3.10, 0.14, 2.20), Vector3(0.0, 0.07, 0.0), wood, Vector3.ZERO, "Pallet")
	for i in 6:
		var dx := -1.05 + float(i % 3) * 1.05
		var dz := -0.55 + (1.10 if i >= 3 else 0.0)
		var m := clay if i % 2 == 0 else clay_dark
		MeshFactory.sphere(g, 0.44, Vector3(dx, 0.55, dz), m, Vector3(1.0, 0.94, 1.0), 12, "Jar")
		MeshFactory.cylinder(g, 0.17, 0.24, 0.36, Vector3(dx, 0.98, dz), m, Vector3.ZERO, 10, "JarNeck")
		MeshFactory.torus(g, 0.17, 0.24, Vector3(dx, 1.14, dz), m, Vector3.ZERO, "JarRim")
	# a tilted jar and a crate of straw
	MeshFactory.sphere(g, 0.42, Vector3(1.55, 0.36, 0.75), clay_dark, Vector3(1.0, 0.92, 1.0), 12, "JarDown")
	MeshFactory.box(g, Vector3(1.30, 0.75, 1.05), Vector3(-1.75, 0.45, -0.20), wood, Vector3(0.0, 0.22, 0.0), "Crate")
	MeshFactory.box(g, Vector3(1.14, 0.30, 0.94), Vector3(-1.73, 0.92, -0.18), straw, Vector3(0.0, 0.22, 0.0), "Straw")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.90, Vector3(0.30, 0.45, 1.35), Mats.painted(Color(0.220, 0.216, 0.200), 0.90, 0.10), Vector3(0.0, rng.randf_range(0.0, 1.0), PI * 0.5), 10, "Drum")

static func _racks(parent: Node3D, pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "DryingRacks"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var bamboo := Mats.painted(Color(0.296, 0.256, 0.148), 0.93, 0.0)
	var rice := Mats.painted(Color(0.330, 0.286, 0.150), 0.95, 0.0)
	var wood := Mats.painted(Color(0.168, 0.132, 0.096), 0.94, 0.0)

	for k in 2:
		var cz := -2.6 + float(k) * 5.2
		for sx in [-1.0, 1.0]:
			_beam(g, Vector3(sx * 1.05, 0.05, cz), Vector3(sx * 0.42, 2.55, cz), 0.10, wood, "AFrame")
		MeshFactory.box(g, Vector3(2.30, 0.10, 0.10), Vector3(0.0, 2.42, cz), wood, Vector3.ZERO, "AFrameTop")
	for k in 3:
		var y := 1.55 + float(k) * 0.40
		MeshFactory.cylinder(g, 0.055, 0.055, 8.40, Vector3(0.0, y, 0.0), bamboo, Vector3(PI * 0.5, 0.0, 0.0), 6, "Rail")
	# hanging bundles of cut rice
	for k in 7:
		var bz := -3.5 + float(k) * 1.15
		var by := 1.42 + rng.randf_range(-0.10, 0.10)
		MeshFactory.sphere(g, 0.34, Vector3(rng.randf_range(-0.55, 0.55), by, bz), rice, Vector3(0.80, 1.30, 0.80), 8, "Bundle")
	MeshFactory.box(g, Vector3(2.4, 0.08, 2.0), Vector3(0.0, 0.04, 0.0), Mats.concrete(), Vector3.ZERO, "RackFloor")

static func _haystacks(parent: Node3D, pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "Haystacks"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var straw := Mats.painted(Color(0.318, 0.276, 0.150), 0.95, 0.0)
	var straw_dark := Mats.painted(Color(0.238, 0.202, 0.112), 0.96, 0.0)
	var wood := Mats.painted(Color(0.166, 0.130, 0.094), 0.94, 0.0)

	for k in 2:
		var dx := -3.2 + float(k) * 6.4
		var h := 3.4 + float(k) * 0.7
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.15
		cone.height = h
		cone.radial_segments = 11
		cone.rings = 1
		MeshFactory.mesh(g, cone, straw, Vector3(dx, h * 0.5 + 0.35, 0.0), Vector3(0.0, rng.randf_range(0.0, TAU), 0.0), Vector3.ONE, "Stack")
		MeshFactory.cylinder(g, 2.16, 2.28, 0.55, Vector3(dx, 0.28, 0.0), straw_dark, Vector3.ZERO, 11, "StackSkirt")
		MeshFactory.box(g, Vector3(0.12, 1.30, 0.12), Vector3(dx, h * 0.5 + 0.35, 0.0), wood, Vector3(0.0, 0.0, 0.0), "StackPole")
		MeshFactory.box(g, Vector3(2.60, 0.10, 0.10), Vector3(dx, h * 0.42, 0.0), wood, Vector3.ZERO, "StackArm")
	# a tarp thrown over the near stack
	MeshFactory.box(g, Vector3(2.4, 0.10, 2.4), Vector3(-3.2, 1.35, 0.0), Mats.canvas(), Vector3(0.10, 0.40, 0.06), "Tarp")

static func _cart(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.name = "OxCart"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var wood := Mats.painted(Color(0.198, 0.158, 0.112), 0.94, 0.0)
	var wood_dark := Mats.painted(Color(0.132, 0.104, 0.076), 0.95, 0.0)
	var straw := Mats.painted(Color(0.310, 0.268, 0.146), 0.95, 0.0)
	var iron := Mats.painted(Color(0.130, 0.132, 0.130), 0.60, 0.55)

	MeshFactory.box(g, Vector3(1.95, 0.20, 3.50), Vector3(0.0, 1.02, 0.0), wood, Vector3.ZERO, "Bed")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.12, 0.52, 3.30), Vector3(sx * 0.92, 1.36, 0.0), wood_dark, Vector3.ZERO, "Side")
		MeshFactory.box(g, Vector3(0.14, 0.14, 2.90), Vector3(sx * 0.34, 0.94, 2.85), wood, Vector3(0.30, 0.0, 0.0), "Shaft")
	MeshFactory.box(g, Vector3(1.90, 0.14, 0.14), Vector3(0.0, 0.94, 1.75), wood_dark, Vector3.ZERO, "FrontRail")
	MeshFactory.cylinder(g, 0.09, 0.09, 2.55, Vector3(0.0, 0.95, 0.15), iron, Vector3(0.0, 0.0, PI * 0.5), 8, "Axle")
	for sx in [-1.0, 1.0]:
		MeshFactory.cylinder(g, 1.10, 1.10, 0.16, Vector3(sx * 1.24, 1.10, 0.15), wood, Vector3(0.0, 0.0, PI * 0.5), 14, "Wheel")
		MeshFactory.torus(g, 1.00, 1.16, Vector3(sx * 1.24, 1.10, 0.15), iron, Vector3(0.0, 0.0, PI * 0.5), "Tyre")
		MeshFactory.cylinder(g, 0.16, 0.16, 0.22, Vector3(sx * 1.24, 1.10, 0.15), iron, Vector3(0.0, 0.0, PI * 0.5), 8, "Hub")
	MeshFactory.box(g, Vector3(1.80, 0.85, 3.10), Vector3(0.0, 1.72, -0.10), straw, Vector3.ZERO, "Load")
	MeshFactory.box(g, Vector3(1.50, 0.55, 2.60), Vector3(0.0, 2.30, -0.10), straw, Vector3(0.0, 0.16, 0.0), "LoadTop")
	MeshFactory.box(g, Vector3(0.16, 0.16, 1.90), Vector3(0.0, 1.28, 3.60), wood, Vector3(0.16, 0.0, 0.0), "Tongue")

static func _stone_lantern(parent: Node3D, pos: Vector3, yaw: float, dusk: float) -> void:
	var g := Node3D.new()
	g.name = "StoneLantern"
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var stone := Mats.painted(Color(0.262, 0.260, 0.236), 0.96, 0.0)
	var stone_dark := Mats.painted(Color(0.158, 0.158, 0.146), 0.97, 0.0)

	MeshFactory.cylinder(g, 0.62, 0.72, 0.34, Vector3(0.0, 0.17, 0.0), stone_dark, Vector3.ZERO, 8, "LanternBase")
	MeshFactory.cylinder(g, 0.20, 0.26, 1.45, Vector3(0.0, 1.06, 0.0), stone, Vector3.ZERO, 8, "LanternShaft")
	MeshFactory.box(g, Vector3(0.86, 0.20, 0.86), Vector3(0.0, 1.86, 0.0), stone, Vector3.ZERO, "LanternShelf")
	MeshFactory.box(g, Vector3(0.62, 0.66, 0.62), Vector3(0.0, 2.28, 0.0), Mats.warm_window(1.1), Vector3.ZERO, "LanternLight")
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 0.86
	roof.height = 0.62
	roof.radial_segments = 4
	roof.rings = 1
	MeshFactory.mesh(g, roof, stone_dark, Vector3(0.0, 2.92, 0.0), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, "LanternRoof")
	MeshFactory.sphere(g, 0.14, Vector3(0.0, 3.32, 0.0), stone, Vector3.ONE, 8, "LanternFinial")
	_lamp(g, Vector3(0.0, 2.30, 0.0), Color(1.0, 0.74, 0.42), 1.5 * dusk, 12.0)

# --------------------------------------------------------------------- mist

static func _mist(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "MistBanks"
	root.add_child(g)
	var puff := MeshFactory.tex("res://textures/smoke.png")

	# [centre, radii, peak alpha]
	var banks: Array = [
		[Vector3(0.0, 12.0, 392.0), Vector3(540.0, 20.0, 150.0), 0.105],
		[Vector3(-360.0, 22.0, 620.0), Vector3(430.0, 30.0, 170.0), 0.095],
		[Vector3(255.0, 9.0, 305.0), Vector3(300.0, 13.0, 110.0), 0.075],
		[Vector3(120.0, 17.0, 780.0), Vector3(520.0, 34.0, 190.0), 0.090],
		[Vector3(-150.0, 32.0, 940.0), Vector3(600.0, 46.0, 210.0), 0.080],
		[Vector3(-520.0, 8.0, 300.0), Vector3(260.0, 15.0, 120.0), 0.070],
		[Vector3(-40.0, 40.0, 700.0), Vector3(900.0, 26.0, 220.0), 0.050],
		[Vector3(430.0, 6.0, 120.0), Vector3(210.0, 9.0, 120.0), 0.060]
	]
	for spec in banks:
		var c: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		var a: float = spec[2]
		for shell in 3:
			var grow := 1.0 + float(shell) * 0.26
			var alpha := a * (1.0 - float(shell) * 0.44)
			var m := StandardMaterial3D.new()
			m.albedo_texture = puff
			m.albedo_color = Color(0.855, 0.885, 0.895, alpha)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_receive_shadows = true
			m.uv1_scale = Vector3(2.0 + float(shell), 1.0, 1.0)
			var mi := MeshFactory.sphere(g, 1.0, c, m, Vector3(s.x * grow, s.y * grow, s.z * grow), 14, "Mist")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ helpers

static func _pine(parent: Node3D, pos: Vector3, height: float, trunk_mat: Material, crown_mat: Material, yaw: float) -> void:
	var trunk_h := height * 0.30
	MeshFactory.cylinder(parent, 0.13, 0.24, trunk_h, pos + Vector3(0.0, trunk_h * 0.5, 0.0), trunk_mat, Vector3.ZERO, 6, "PineTrunk")
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = height * 0.30
	crown.height = height * 0.78
	crown.radial_segments = 7
	crown.rings = 1
	MeshFactory.mesh(parent, crown, crown_mat, pos + Vector3(0.0, trunk_h + height * 0.36, 0.0), Vector3(0.0, yaw, 0.0), Vector3.ONE, "PineCrown")

static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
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
