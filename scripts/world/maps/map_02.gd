extends RefCounted
## Map 02 — Mediterranean coastal airfield.
##
## Reads as: a whitewashed village with a bell tower on a limestone headland,
## a fishing cove full of painted caiques, a domed chapel on a cliff point, a
## reef lighthouse, olive terraces, dry-stone walls and cypress spires.
## Everything is procedural; this module only adds geometry on top of the
## shared airfield (terrain, apron, runway, hangars, sandbags).
##
## Every free-standing prop is anchored with ground_h(), a replica of
## EnvBuilder._terrain_mesh()'s height field, so nothing floats or sinks.

const VILLAGE_X := -186.0
const VILLAGE_Z := 322.0
const VILLAGE_Y := 6.5

const CHAPEL_X := 34.0
const CHAPEL_Z := 328.0
const CHAPEL_Y := 4.6

# ------------------------------------------------------------------ palette
const C_LIME := Color(0.775, 0.748, 0.672)
const C_LIME_WARM := Color(0.700, 0.665, 0.578)
const C_TERRA := Color(0.615, 0.280, 0.155)
const C_TERRA_DK := Color(0.430, 0.185, 0.110)
const C_STONE := Color(0.605, 0.575, 0.500)
const C_STONE_DK := Color(0.400, 0.385, 0.335)
const C_WET := Color(0.255, 0.250, 0.235)
const C_CYPRESS := Color(0.050, 0.090, 0.052)
const C_OLIVE := Color(0.255, 0.295, 0.170)
const C_BLUE := Color(0.170, 0.320, 0.430)
const C_WOOD := Color(0.235, 0.160, 0.100)
const C_NET := Color(0.170, 0.180, 0.145)
const C_ROAD := Color(0.660, 0.600, 0.470)

# ================================================================ theme patch
static func patch() -> Dictionary:
	return {
		"name": "地中海 · 海岸",
		"sky_top": Color(0.115, 0.320, 0.660),
		"sky_horizon": Color(0.745, 0.815, 0.855),
		"star": 0.0,
		"cloud": 0.26,
		"sun_dir": Vector3(0.60, 0.46, -0.655).normalized(),
		"sun_color": Color(1.0, 0.905, 0.755),
		"sun_energy": 3.55,
		"fog_color": Color(0.690, 0.760, 0.825),
		"fog_density": 0.00007,
		"ambient": 2.15,
		"daylight": 1.0,
		"ground": Color(0.500, 0.435, 0.245),
		"ground_rough": 0.965,
		"ground_tex": "res://textures/dry_grass_albedo.png",
		"veg": "cypress",
		"snow": false,
		"water": true,
		"searchlights": 0,
		"wall": Color(0.790, 0.768, 0.700),
		"roof": Color(0.600, 0.285, 0.165),
		"landmark": "none",
	}

# ==================================================================== decorate
static func decorate(root: Node3D, th: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Map02Coast"
	root.add_child(g)
	_headland(g)
	_chapel_cliff(g)
	_harbor(g)
	_lighthouse(g)
	_midground(g)
	_apron_edge(g, th)
	_flying_boat(g)
	_far_boats(g)
	_shore_rocks(g)

# =========================================================== terrain sampling
static var _noise: FastNoiseLite = null
static var _hs: PackedFloat32Array = PackedFloat32Array()
static var _hs_ready: bool = false

static func _sampler() -> FastNoiseLite:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.0022
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 4
		_noise = n
	return _noise

static func _analytic_h(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var nv := _sampler().get_noise_2d(x, z)
	var coast := smoothstep(300.0, 390.0, d)
	return nv * 7.0 * smoothstep(120.0, 290.0, d) - coast * 11.0

static func _build_grid() -> void:
	if _hs_ready:
		return
	_hs_ready = true
	var n := 57
	_hs.resize(n * n)
	for iz in n:
		for ix in n:
			var x := -450.0 + 900.0 * float(ix) / 56.0
			var z := -450.0 + 900.0 * float(iz) / 56.0
			_hs[iz * n + ix] = _analytic_h(x, z)

## Visible ground height (the shared terrain mesh sits 0.06 below y=0).
static func ground_h(x: float, z: float) -> float:
	_build_grid()
	var step := 900.0 / 56.0
	var fx := (x + 450.0) / step
	var fz := (z + 450.0) / step
	if fx < 0.0 or fz < 0.0 or fx >= 56.0 or fz >= 56.0:
		return _analytic_h(x, z) - 0.06
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var u := fx - float(ix)
	var v := fz - float(iz)
	var stride := 57
	var h0 := _hs[iz * stride + ix]
	var h1 := _hs[iz * stride + ix + 1]
	var h2 := _hs[(iz + 1) * stride + ix]
	var h3 := _hs[(iz + 1) * stride + ix + 1]
	var h := 0.0
	if u + v <= 1.0:
		h = h0 + u * (h1 - h0) + v * (h2 - h0)
	else:
		h = h1 * (1.0 - v) + h2 * (1.0 - u) + h3 * (u + v - 1.0)
	return h - 0.06

## Walk out from the airfield until the ground drops under the waterline.
static func _shore_at(dx: float, dz: float) -> Vector3:
	var d := Vector2(dx, dz).normalized()
	var r := 296.0
	while r < 440.0:
		if ground_h(d.x * r, d.y * r) < -0.42:
			return Vector3(d.x * r, 0.0, d.y * r)
		r += 1.5
	return Vector3(d.x * 360.0, 0.0, d.y * 360.0)

## Highest visible terrain height sampled around (cx, cz) within `half` metres.
static func _max_ground(cx: float, cz: float, half: float) -> float:
	var m := ground_h(cx, cz)
	for i in 8:
		var a := TAU * float(i) / 8.0
		m = maxf(m, ground_h(cx + cos(a) * half, cz + sin(a) * half))
		m = maxf(m, ground_h(cx + cos(a) * half * 0.55, cz + sin(a) * half * 0.55))
	return m

## Floor height for a point given in the local frame of a yawed group at origin.
static func _floor_at(origin: Vector3, yaw: float, lx: float, lz: float) -> float:
	var wx: float = origin.x + cos(yaw) * lx + sin(yaw) * lz
	var wz := origin.z - sin(yaw) * lx + cos(yaw) * lz
	return maxf(ground_h(wx, wz), 0.02) + 0.12

# ================================================================== materials
static func _lime() -> StandardMaterial3D:
	return Mats.painted(C_LIME, 0.94, 0.0)

static func _lime_warm() -> StandardMaterial3D:
	return Mats.painted(C_LIME_WARM, 0.95, 0.0)

static func _tile() -> StandardMaterial3D:
	return Mats.painted(C_TERRA, 0.90, 0.0)

static func _tile_dk() -> StandardMaterial3D:
	return Mats.painted(C_TERRA_DK, 0.92, 0.0)

static func _stone() -> StandardMaterial3D:
	return Mats.painted(C_STONE, 0.97, 0.0)

static func _stone_dk() -> StandardMaterial3D:
	return Mats.painted(C_STONE_DK, 0.98, 0.0)

static func _wood() -> StandardMaterial3D:
	return Mats.painted(C_WOOD, 0.92, 0.02)

static func _blue() -> StandardMaterial3D:
	return Mats.painted(C_BLUE, 0.86, 0.02)

static func _dark_open() -> StandardMaterial3D:
	return Mats.painted(Color(0.085, 0.080, 0.072), 0.95, 0.0)

static func _road() -> StandardMaterial3D:
	return Mats.painted(C_ROAD, 0.99, 0.0)

static func _plinth(parent: Node3D, x: float, z: float, w: float, d: float, top: float, bottom: float, mat: Material) -> void:
	MeshFactory.box(parent, Vector3(w, top - bottom, d), Vector3(x, (top + bottom) * 0.5, z), mat, Vector3.ZERO, "Plinth")

# ==================================================================== village
static func _headland(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "VillageHeadland"
	n.position = Vector3(VILLAGE_X, 0.0, VILLAGE_Z)
	n.rotation.y = atan2(VILLAGE_X, VILLAGE_Z)
	g.add_child(n)

	# stepped limestone cliff: widest at the waterline, narrow deck on top
	MeshFactory.box(n, Vector3(108, 10.0, 80), Vector3(0, -11.0, 0), _stone_dk(), Vector3(0, 0.05, 0), "CliffFoot")
	MeshFactory.box(n, Vector3(100, 6.0, 74), Vector3(0, -3.0, 0), _stone(), Vector3(0, -0.04, 0), "CliffMid")
	MeshFactory.box(n, Vector3(101, 1.4, 75), Vector3(0, -0.55, 0), MeshFactory.mat(C_WET, 0.0, 0.55), Vector3(0, 0.02, 0), "WetBand")
	MeshFactory.box(n, Vector3(86, 3.2, 64), Vector3(0, 1.6, 0), _stone(), Vector3(0, 0.03, 0), "CliffTop")
	MeshFactory.box(n, Vector3(89, 0.55, 66), Vector3(0, 3.2, 0), _stone_dk(), Vector3(0, -0.06, 0), "Strata")
	MeshFactory.box(n, Vector3(74, 3.2, 54), Vector3(0, 4.9, 0), _stone(), Vector3(0, 0.01, 0), "Deck")
	MeshFactory.box(n, Vector3(74.6, 0.14, 54.6), Vector3(0, 6.52, 0), Mats.painted(Color(0.700, 0.670, 0.585), 0.96, 0.0), Vector3.ZERO, "Piazza")

	# boulders at the foot of the cliff
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 7:
		var a := rng.randf_range(0.4, 2.7)
		var r := rng.randf_range(48.0, 60.0)
		var s := rng.randf_range(2.2, 4.4)
		MeshFactory.sphere(n, 1.0, Vector3(cos(a) * r, -1.6, sin(a) * r), _stone(), Vector3(s * 1.5, s * 0.8, s * 1.2), 7, "CliffRock")

	# houses: dense whitewashed wall of cubes, terracotta roofs
	var houses := [
		[-30.0, -15.0, 11.0, 7.2, 9.0, 0.04],
		[-30.0, 0.0, 10.0, 8.6, 9.0, -0.03],
		[-30.0, 15.0, 11.0, 6.8, 9.0, 0.05],
		[-18.0, -16.0, 11.0, 6.4, 8.0, -0.06],
		[-18.0, 3.0, 11.0, 7.6, 9.0, 0.03],
		[-18.0, 17.0, 10.0, 8.2, 8.0, -0.04],
		[14.0, -16.0, 11.0, 6.6, 8.0, -0.05],
		[14.0, 17.0, 11.0, 7.8, 8.0, 0.04],
		[28.0, -14.0, 10.0, 7.4, 9.0, -0.02],
		[28.0, 1.0, 11.0, 6.2, 9.0, 0.05],
		[28.0, 16.0, 10.0, 8.0, 8.0, -0.03],
	]
	for h in houses:
		_house(n, float(h[0]), float(h[1]), float(h[2]), float(h[3]), float(h[4]), float(h[5]), VILLAGE_Y)

	_church(n, -1.0, -14.0, VILLAGE_Y)

	# piazza furniture: well, cypresses, two palms, bougainvillea
	_well(n, 3.0, 3.0, VILLAGE_Y)
	for cp in [[-7.0, 9.0, 11.5, 1.15], [9.0, 10.0, 9.0, 0.95], [-26.0, 7.0, 10.0, 1.0], [22.0, 9.0, 12.0, 1.1], [10.0, -7.0, 8.0, 0.85], [-9.0, -6.0, 8.5, 0.9]]:
		_cypress(n, float(cp[0]), float(cp[1]), VILLAGE_Y, float(cp[2]), float(cp[3]))
	_palm(n, 20.0, 4.0, VILLAGE_Y, 9.5, 0.4)
	_palm(n, -9.0, 12.0, VILLAGE_Y, 8.6, 2.1)
	for bp in [[-25.0, -10.0], [19.0, -12.0], [-12.0, 8.0], [25.0, 8.0], [-1.0, -8.0]]:
		MeshFactory.sphere(n, 1.0, Vector3(float(bp[0]), VILLAGE_Y + 2.2, float(bp[1])), Mats.painted(Color(0.560, 0.150, 0.400), 0.9, 0.0), Vector3(1.7, 1.0, 1.5), 7, "Bougainvillea")

	# low parapet along the seaward edge
	MeshFactory.box(n, Vector3(73.0, 0.85, 0.5), Vector3(0, VILLAGE_Y + 0.42, 26.2), _lime_warm(), Vector3.ZERO, "Parapet")
	MeshFactory.box(n, Vector3(73.0, 0.85, 0.5), Vector3(0, VILLAGE_Y + 0.42, -26.2), _lime_warm(), Vector3.ZERO, "Parapet")

	# two caiques hauled up under the headland
	_boat(n, 12.0, 40.0, -0.32, 1.2, Color(0.880, 0.870, 0.820), 0.95)
	_boat(n, -16.0, 44.0, -0.32, 1.9, Color(0.170, 0.310, 0.430), 0.85)

static func _house(parent: Node3D, x: float, z: float, w: float, h: float, d: float, yaw: float, base_y: float) -> void:
	var n := Node3D.new()
	n.name = "House"
	n.position = Vector3(x, base_y, z)
	n.rotation.y = yaw
	parent.add_child(n)
	var wall := _lime() if int(absf(x * 3.0 + z * 5.0)) % 3 != 1 else _lime_warm()
	MeshFactory.box(n, Vector3(w, h, d), Vector3(0, h * 0.5, 0), wall, Vector3.ZERO, "Body")
	MeshFactory.box(n, Vector3(w + 0.16, 0.6, d + 0.16), Vector3(0, 0.3, 0), _stone_dk(), Vector3.ZERO, "Foot")
	# low-pitch terracotta roof with generous eaves
	var rh := 0.72
	var ang := atan2(rh, w * 0.5)
	var sl := (w * 0.5 + 0.65) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(sl, 0.28, d + 1.5), Vector3(s * w * 0.25, h + rh * 0.5, 0), _tile(), Vector3(0, 0, -s * ang), "Roof")
	MeshFactory.box(n, Vector3(0.42, 0.26, d + 1.6), Vector3(0, h + rh, 0), _tile_dk(), Vector3.ZERO, "Ridge")
	# openings face the airfield (-Z of the village frame)
	var fz := -d * 0.5 - 0.05
	MeshFactory.box(n, Vector3(1.1, 2.1, 0.14), Vector3(0, 1.05, fz - 0.01), _wood(), Vector3.ZERO, "Door")
	MeshFactory.box(n, Vector3(1.5, 0.2, 0.22), Vector3(0, 2.2, fz - 0.02), _lime_warm(), Vector3.ZERO, "Lintel")
	MeshFactory.box(n, Vector3(0.9, 0.95, 0.1), Vector3(-w * 0.30, h * 0.62, fz), _blue(), Vector3.ZERO, "Window")
	MeshFactory.box(n, Vector3(0.9, 0.95, 0.1), Vector3(w * 0.30, h * 0.62, fz), _blue(), Vector3.ZERO, "Window")
	MeshFactory.box(n, Vector3(0.6, 1.1, 0.6), Vector3(w * 0.28, h + rh + 0.3, d * 0.18), _stone_dk(), Vector3.ZERO, "Chimney")

static func _church(parent: Node3D, x: float, z: float, base_y: float) -> void:
	var n := Node3D.new()
	n.name = "Chiesa"
	n.position = Vector3(x, base_y, z)
	parent.add_child(n)
	var lime := _lime()
	var tile := _tile()
	# nave
	MeshFactory.box(n, Vector3(12.0, 8.4, 10.0), Vector3(0, 4.2, 0), lime, Vector3.ZERO, "Nave")
	MeshFactory.box(n, Vector3(12.4, 0.55, 10.4), Vector3(0, 0.27, 0), _stone_dk(), Vector3.ZERO, "NaveFoot")
	var rh := 2.3
	var ang := atan2(rh, 6.0)
	var sl := (6.0 + 0.75) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(sl, 0.36, 10.6), Vector3(s * 3.0, 8.4 + rh * 0.5, 0), tile, Vector3(0, 0, -s * ang), "NaveRoof")
	MeshFactory.box(n, Vector3(0.5, 0.3, 10.8), Vector3(0, 8.4 + rh, 0), _tile_dk(), Vector3.ZERO, "NaveRidge")
	# apse and its half dome
	MeshFactory.cylinder(n, 2.3, 2.5, 6.4, Vector3(7.0, 3.2, 0), lime, Vector3.ZERO, 10, "Apse")
	MeshFactory.sphere(n, 2.4, Vector3(7.0, 6.4, 0), tile, Vector3(1.0, 0.6, 1.0), 10, "ApseDome")
	# facade toward the field
	MeshFactory.box(n, Vector3(1.6, 2.7, 0.16), Vector3(0, 1.35, -5.06), _wood(), Vector3.ZERO, "Door")
	MeshFactory.cylinder(n, 0.95, 0.95, 0.14, Vector3(0, 6.2, -5.02), _dark_open(), Vector3(PI * 0.5, 0, 0), 12, "RoseWindow")
	MeshFactory.box(n, Vector3(0.5, 3.4, 3.4), Vector3(0, 9.6, -5.0), lime, Vector3.ZERO, "Gable")
	# bell tower
	var tx := -8.0
	MeshFactory.box(n, Vector3(4.2, 16.0, 4.2), Vector3(tx, 8.0, 0), lime, Vector3.ZERO, "Tower")
	MeshFactory.box(n, Vector3(4.5, 0.5, 4.5), Vector3(tx, 0.25, 0), _stone_dk(), Vector3.ZERO, "TowerFoot")
	MeshFactory.box(n, Vector3(4.6, 0.45, 4.6), Vector3(tx, 16.2, 0), _lime_warm(), Vector3.ZERO, "Cornice")
	# belfry: dark void framed by four white piers
	MeshFactory.box(n, Vector3(3.4, 2.9, 3.4), Vector3(tx, 17.7, 0), _dark_open(), Vector3.ZERO, "Belfry")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(n, Vector3(0.6, 2.9, 0.6), Vector3(tx + sx * 1.9, 17.7, sz * 1.9), lime, Vector3.ZERO, "Pier")
	MeshFactory.box(n, Vector3(4.8, 0.4, 4.8), Vector3(tx, 19.3, 0), _lime_warm(), Vector3.ZERO, "BelfryCap")
	MeshFactory.cylinder(n, 0.10, 3.0, 1.5, Vector3(tx, 20.25, 0), tile, Vector3(0, PI * 0.25, 0), 4, "TowerRoof")
	MeshFactory.box(n, Vector3(0.14, 1.5, 0.14), Vector3(tx, 21.9, 0), _dark_open(), Vector3.ZERO, "Cross")
	MeshFactory.box(n, Vector3(0.14, 0.14, 0.85), Vector3(tx, 22.2, 0), _dark_open(), Vector3.ZERO, "Cross")
	# bell
	MeshFactory.sphere(n, 0.34, Vector3(tx, 17.2, 0), Mats.painted(Color(0.420, 0.330, 0.170), 0.55, 0.7), Vector3(1.0, 1.2, 1.0), 8, "Bell")

static func _well(parent: Node3D, x: float, z: float, base_y: float) -> void:
	MeshFactory.cylinder(parent, 1.05, 1.15, 1.0, Vector3(x, base_y + 0.5, z), _stone(), Vector3.ZERO, 12, "Well")
	MeshFactory.cylinder(parent, 1.12, 1.12, 0.16, Vector3(x, base_y + 1.02, z), _stone_dk(), Vector3.ZERO, 12, "WellRim")
	for sx in [-1.1, 1.1]:
		MeshFactory.box(parent, Vector3(0.16, 1.9, 0.16), Vector3(x + sx, base_y + 1.95, z), _wood(), Vector3.ZERO, "WellPost")
	MeshFactory.box(parent, Vector3(2.6, 0.14, 0.14), Vector3(x, base_y + 2.85, z), _wood(), Vector3.ZERO, "WellBeam")
	MeshFactory.box(parent, Vector3(2.9, 0.16, 1.7), Vector3(x, base_y + 3.02, z), _tile(), Vector3(0, 0, 0.06), "WellRoof")

# ============================================================ cliff chapel
static func _chapel_cliff(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "ChapelPoint"
	n.position = Vector3(CHAPEL_X, 0.0, CHAPEL_Z)
	n.rotation.y = atan2(CHAPEL_X, CHAPEL_Z)
	g.add_child(n)
	# lift the whole point clear of whatever the shared terrain noise does here
	var dy := (_max_ground(CHAPEL_X, CHAPEL_Z, 26.0) + 3.2) - CHAPEL_Y
	var deck := maxf(CHAPEL_Y + dy, 3.0)
	dy = deck - CHAPEL_Y
	MeshFactory.box(n, Vector3(72, dy + 9.0, 44), Vector3(0, (dy - 19.0) * 0.5, 0), _stone_dk(), Vector3(0, 0.06, 0), "PointFoot")
	MeshFactory.box(n, Vector3(64, 5.4, 38), Vector3(0, -2.3 + dy, 0), _stone(), Vector3(0, -0.05, 0), "PointMid")
	if dy < 1.5:
		MeshFactory.box(n, Vector3(65, 1.3, 39), Vector3(0, -0.5, 0), MeshFactory.mat(C_WET, 0.0, 0.55), Vector3(0, 0.02, 0), "PointWet")
	MeshFactory.box(n, Vector3(56, 4.6, 32), Vector3(0, 1.7 + dy, 0), _stone(), Vector3(0, 0.03, 0), "PointTop")
	MeshFactory.box(n, Vector3(58, 0.5, 34), Vector3(0, 3.75 + dy, 0), _stone_dk(), Vector3(0, -0.05, 0), "PointStrata")
	MeshFactory.box(n, Vector3(46, 0.6, 26), Vector3(0, deck - 0.3, 0), _stone(), Vector3(0, 0.02, 0), "PointDeck")
	_chapel(n, 0.0, deck, 1.5)
	# white perimeter wall and cypresses
	MeshFactory.box(n, Vector3(30, 0.9, 0.45), Vector3(0, deck + 0.45, 12.6), _lime_warm(), Vector3.ZERO, "LowWall")
	MeshFactory.box(n, Vector3(0.45, 0.9, 18), Vector3(-15.2, deck + 0.45, 3.5), _lime_warm(), Vector3.ZERO, "LowWall")
	for cp in [[-8.0, 8.0, 9.5, 0.9], [-4.0, 9.5, 12.0, 1.0], [3.5, 10.0, 10.5, 0.95], [8.5, 7.5, 8.0, 0.8], [-12.0, 6.0, 7.0, 0.75]]:
		_cypress(n, float(cp[0]), float(cp[1]), deck, float(cp[2]), float(cp[3]))
	# stone stair cut into the seaward face
	for i in 5:
		MeshFactory.box(n, Vector3(2.6, 0.45, 0.6), Vector3(-6.0, deck - 0.25 - float(i) * 0.75, 16.4 + float(i) * 0.55), _stone_dk(), Vector3.ZERO, "Step")

static func _chapel(parent: Node3D, x: float, base_y: float, z: float) -> void:
	var n := Node3D.new()
	n.name = "Chapel"
	n.position = Vector3(x, base_y, z)
	n.rotation.y = 0.12
	parent.add_child(n)
	var lime := _lime()
	MeshFactory.box(n, Vector3(6.6, 4.4, 9.2), Vector3(0, 2.2, 0), lime, Vector3.ZERO, "Nave")
	MeshFactory.box(n, Vector3(6.9, 0.4, 9.5), Vector3(0, 0.2, 0), _stone_dk(), Vector3.ZERO, "Foot")
	# barrel vault
	MeshFactory.cylinder(n, 3.3, 3.3, 9.2, Vector3(0, 4.4, 0), lime, Vector3(PI * 0.5, 0, 0), 14, "Vault")
	# apse dome
	MeshFactory.cylinder(n, 2.3, 2.4, 2.6, Vector3(0, 1.3, -5.0), lime, Vector3.ZERO, 10, "Apse")
	MeshFactory.cylinder(n, 2.35, 2.35, 1.2, Vector3(0, 3.1, -5.0), lime, Vector3.ZERO, 10, "Drum")
	MeshFactory.sphere(n, 2.35, Vector3(0, 4.35, -5.0), _blue(), Vector3(1.0, 0.9, 1.0), 12, "Dome")
	MeshFactory.box(n, Vector3(0.09, 0.8, 0.09), Vector3(0, 6.85, -5.0), _dark_open(), Vector3.ZERO, "Cross")
	MeshFactory.box(n, Vector3(0.45, 0.09, 0.09), Vector3(0, 7.02, -5.0), _dark_open(), Vector3.ZERO, "Cross")
	# facade with a bell gable over the vault
	MeshFactory.box(n, Vector3(1.3, 2.2, 0.14), Vector3(0, 1.1, 4.62), _blue(), Vector3.ZERO, "Door")
	MeshFactory.box(n, Vector3(2.5, 2.0, 0.36), Vector3(0, 8.0, 4.6), lime, Vector3.ZERO, "BellGable")
	MeshFactory.box(n, Vector3(1.05, 1.35, 0.4), Vector3(0, 8.0, 4.62), _dark_open(), Vector3.ZERO, "BellVoid")
	MeshFactory.sphere(n, 0.27, Vector3(0, 7.85, 4.66), Mats.painted(Color(0.420, 0.330, 0.170), 0.55, 0.7), Vector3(1.0, 1.2, 1.0), 8, "Bell")
	MeshFactory.box(n, Vector3(2.85, 0.24, 0.52), Vector3(0, 9.05, 4.6), _tile(), Vector3(0, 0, 0.0), "GableCap")
	MeshFactory.box(n, Vector3(0.11, 0.7, 0.11), Vector3(0, 9.5, 4.6), _dark_open(), Vector3.ZERO, "GableCross")
	MeshFactory.box(n, Vector3(0.42, 0.11, 0.11), Vector3(0, 9.66, 4.6), _dark_open(), Vector3.ZERO, "GableCross")

# =============================================================== fishing cove
static func _harbor(g: Node3D) -> void:
	var dx := 0.242
	var dz := 0.970
	var shore := _shore_at(dx, dz)
	var n := Node3D.new()
	n.name = "FishingCove"
	n.position = shore
	n.rotation.y = atan2(dx, dz)
	g.add_child(n)

	# stone quay along the beach
	MeshFactory.box(n, Vector3(34, 1.7, 3.6), Vector3(0, 0.30, 0.8), _stone(), Vector3.ZERO, "Quay")
	MeshFactory.box(n, Vector3(34.4, 0.34, 3.9), Vector3(0, 1.22, 0.8), _stone_dk(), Vector3.ZERO, "QuayCap")
	for i in 5:
		var qx := -13.0 + float(i) * 6.5
		MeshFactory.cylinder(n, 0.17, 0.20, 0.75, Vector3(qx, 1.55, 2.0), Mats.painted(Color(0.30, 0.285, 0.250), 0.6, 0.6), Vector3.ZERO, 8, "Bollard")
	# jetty reaching into the cove
	MeshFactory.box(n, Vector3(3.6, 1.5, 26), Vector3(4.5, 0.20, 14.5), _stone(), Vector3.ZERO, "Jetty")
	MeshFactory.box(n, Vector3(3.9, 0.3, 26.2), Vector3(4.5, 1.05, 14.5), _stone_dk(), Vector3.ZERO, "JettyCap")
	MeshFactory.box(n, Vector3(9.0, 1.5, 4.2), Vector3(4.5, 0.20, 28.5), _stone(), Vector3.ZERO, "JettyHead")
	for i in 4:
		MeshFactory.cylinder(n, 0.16, 0.19, 0.72, Vector3(4.5 + (float(i) - 1.5) * 2.1, 1.4, 30.0), Mats.painted(Color(0.30, 0.285, 0.250), 0.6, 0.6), Vector3.ZERO, 8, "Bollard")
	# boat sheds on the beach, each on its own footing level
	var hyaw := n.rotation.y
	_shed(n, -14.0, -4.5, 9.0, 4.6, 6.4, 0.10, _floor_at(shore, hyaw, -14.0, -4.5))
	_shed(n, 13.5, -5.5, 7.5, 4.0, 5.6, -0.08, _floor_at(shore, hyaw, 13.5, -5.5))
	# nets drying on frames on the beach behind the quay
	for fxv in [-5.0, 1.5]:
		var fx := float(fxv)
		MeshFactory.box(n, Vector3(0.14, 2.4, 0.14), Vector3(fx - 1.6, 1.3, -2.2), _wood(), Vector3.ZERO, "NetPost")
		MeshFactory.box(n, Vector3(0.14, 2.4, 0.14), Vector3(fx + 1.6, 1.3, -2.2), _wood(), Vector3.ZERO, "NetPost")
		MeshFactory.box(n, Vector3(3.4, 1.7, 0.07), Vector3(fx, 1.75, -2.2), Mats.painted(C_NET, 0.98, 0.0), Vector3.ZERO, "Net")
	# crates and a coil of rope
	for i in 3:
		MeshFactory.box(n, Vector3(1.1, 0.7, 0.9), Vector3(-17.0 + float(i) * 1.1, 1.79, 1.6), _wood(), Vector3(0, 0.2 * float(i), 0), "Crate")
	MeshFactory.cylinder(n, 0.55, 0.55, 0.24, Vector3(-2.0, 1.5, 2.2), Mats.painted(Color(0.480, 0.400, 0.260), 0.95, 0.0), Vector3.ZERO, 10, "RopeCoil")

	# painted caiques moored on the jetty
	_boat(n, 8.6, 20.0, -0.30, 0.02, Color(0.880, 0.870, 0.820), 1.05)
	_boat(n, 8.4, 27.5, -0.30, 0.06, Color(0.170, 0.310, 0.430), 0.92)
	_boat(n, -1.0, 22.5, -0.30, 3.10, Color(0.660, 0.300, 0.180), 1.00)
	_boat(n, 12.0, 33.5, -0.30, -0.10, Color(0.740, 0.580, 0.220), 0.88)
	_boat(n, -4.5, 32.0, -0.30, 2.90, Color(0.360, 0.460, 0.360), 0.80)

static func _shed(parent: Node3D, x: float, z: float, w: float, h: float, d: float, yaw: float, floor_y: float) -> void:
	var n := Node3D.new()
	n.name = "Shed"
	n.position = Vector3(x, floor_y, z)
	n.rotation.y = yaw
	parent.add_child(n)
	_plinth(n, 0.0, 0.0, w + 1.4, d + 1.4, 0.1, -3.4, _stone_dk())
	MeshFactory.box(n, Vector3(w, h, d), Vector3(0, h * 0.5 + 0.1, 0), _lime(), Vector3.ZERO, "Body")
	var rh := 0.95
	var ang := atan2(rh, w * 0.5)
	var sl := (w * 0.5 + 0.7) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(sl, 0.26, d + 1.3), Vector3(s * w * 0.25, h + 0.1 + rh * 0.5, 0), _tile(), Vector3(0, 0, -s * ang), "Roof")
	MeshFactory.box(n, Vector3(0.36, 0.24, d + 1.4), Vector3(0, h + 0.1 + rh, 0), _tile_dk(), Vector3.ZERO, "Ridge")
	var fz := d * 0.5 + 0.12
	MeshFactory.box(n, Vector3(w * 0.74, h * 0.74, 0.16), Vector3(0, h * 0.37 + 0.1, fz), _wood(), Vector3.ZERO, "Door")
	for i in 5:
		MeshFactory.box(n, Vector3(0.1, h * 0.72, 0.1), Vector3(-w * 0.34 + float(i) * (w * 0.68 / 4.0), h * 0.37 + 0.1, fz + 0.1), _stone_dk(), Vector3.ZERO, "DoorRib")
	MeshFactory.box(n, Vector3(w * 0.9, 0.22, 0.5), Vector3(0, h * 0.78 + 0.1, fz + 0.2), _tile_dk(), Vector3(0, 0, 0.12), "Awning")

## Painted caique built from a lofted chine hull.
static func _boat(parent: Node3D, x: float, z: float, y: float, yaw: float, hull_col: Color, s: float) -> void:
	var n := Node3D.new()
	n.name = "Caique"
	n.position = Vector3(x, y, z)
	n.rotation.y = yaw
	parent.add_child(n)
	var blen := 9.0 * s
	var wid := 2.5 * s
	var dep := 1.5 * s
	var stations := [
		[-0.50, 0.92, 0.78],
		[-0.32, 1.16, 0.96],
		[-0.06, 1.24, 1.00],
		[0.18, 1.10, 0.94],
		[0.38, 0.74, 0.78],
		[0.50, 0.12, 0.52],
	]
	var rings: Array = []
	for st in stations:
		var tz: float = float(st[0]) * blen
		var hw: float = float(st[1]) * wid * 0.5
		var dp: float = float(st[2]) * dep
		var ring: Array = []
		ring.append(Vector3(-hw, 0.0, tz))
		ring.append(Vector3(-hw * 0.92, -dp * 0.44, tz))
		ring.append(Vector3(-hw * 0.52, -dp * 0.86, tz))
		ring.append(Vector3(0.0, -dp, tz))
		ring.append(Vector3(hw * 0.52, -dp * 0.86, tz))
		ring.append(Vector3(hw * 0.92, -dp * 0.44, tz))
		ring.append(Vector3(hw, 0.0, tz))
		rings.append(ring)
	var hull := MeshFactory.loft(rings, true, true)
	MeshFactory.mesh(n, hull, MeshFactory.mat(hull_col, 0.0, 0.62), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Hull")
	# white sheer stripe and deck
	MeshFactory.box(n, Vector3(wid * 1.02, 0.15, blen * 0.72), Vector3(0, -0.05, -blen * 0.06), MeshFactory.mat(Color(0.900, 0.890, 0.850), 0.0, 0.60), Vector3.ZERO, "Sheer")
	MeshFactory.box(n, Vector3(wid * 0.86, 0.08, blen * 0.80), Vector3(0, 0.04, -blen * 0.02), Mats.painted(Color(0.520, 0.420, 0.280), 0.9, 0.0), Vector3.ZERO, "Deck")
	# wheelhouse with a dark glazing band
	MeshFactory.box(n, Vector3(wid * 0.62, 1.0 * s, blen * 0.20), Vector3(0, 0.55 * s, -blen * 0.16), _lime(), Vector3.ZERO, "Wheelhouse")
	MeshFactory.box(n, Vector3(wid * 0.66, 0.42 * s, blen * 0.06), Vector3(0, 0.72 * s, -blen * 0.10), _dark_open(), Vector3.ZERO, "Glazing")
	# mast, boom, stays
	var wood := Mats.painted(Color(0.310, 0.225, 0.145), 0.92, 0.0)
	MeshFactory.cylinder(n, 0.065, 0.10, 5.4 * s, Vector3(0, 2.6 * s, blen * 0.04), wood, Vector3.ZERO, 6, "Mast")
	MeshFactory.box(n, Vector3(0.09, 0.09, 2.8 * s), Vector3(0, 3.1 * s, blen * 0.04 - 1.2 * s), wood, Vector3(0, 0.05, 0), "Boom")
	MeshFactory.box(n, Vector3(0.03, 0.03, 4.3 * s), Vector3(0.18 * s, 2.6 * s, blen * 0.30), _dark_open(), Vector3(0.42, -0.30, 0), "Stay")
	# nets and fenders
	MeshFactory.sphere(n, 0.62 * s, Vector3(0, 0.30 * s, -blen * 0.32), Mats.painted(C_NET, 0.98, 0.0), Vector3(1.5, 0.55, 1.2), 7, "Nets")
	for sz in [-0.12, 0.14]:
		MeshFactory.sphere(n, 0.18 * s, Vector3(wid * 0.52, -0.16 * s, blen * float(sz)), Mats.painted(Color(0.85, 0.72, 0.40), 0.9, 0.0), Vector3(1, 1.4, 1), 6, "Fender")

# ================================================================= lighthouse
static func _lighthouse(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "ReefLight"
	n.position = Vector3(212.0, 0.0, 386.0)
	n.rotation.y = atan2(212.0, 386.0) + 0.4
	g.add_child(n)
	# reef
	MeshFactory.box(n, Vector3(30, 8.0, 24), Vector3(0, -8.0, 0), _stone_dk(), Vector3(0, 0.12, 0), "ReefFoot")
	MeshFactory.box(n, Vector3(23, 5.5, 18), Vector3(0, -2.2, 0), _stone(), Vector3(0, -0.08, 0), "ReefMid")
	MeshFactory.box(n, Vector3(24, 1.2, 19), Vector3(0, -0.5, 0), MeshFactory.mat(C_WET, 0.0, 0.55), Vector3(0, 0.04, 0), "ReefWet")
	MeshFactory.box(n, Vector3(15, 3.2, 12), Vector3(0, 1.6, 0), _stone(), Vector3(0, 0.02, 0), "ReefTop")
	# tower
	var lime := _lime()
	MeshFactory.cylinder(n, 2.7, 3.1, 1.3, Vector3(0, 3.85, 0), lime, Vector3.ZERO, 14, "Base")
	MeshFactory.cylinder(n, 1.65, 2.45, 10.5, Vector3(0, 9.75, 0), lime, Vector3.ZERO, 14, "Shaft")
	MeshFactory.cylinder(n, 2.05, 2.16, 1.6, Vector3(0, 9.8, 0), Mats.painted(Color(0.560, 0.150, 0.110), 0.85, 0.0), Vector3.ZERO, 14, "Band")
	MeshFactory.cylinder(n, 1.76, 1.86, 1.2, Vector3(0, 13.8, 0), Mats.painted(Color(0.520, 0.140, 0.105), 0.85, 0.0), Vector3.ZERO, 14, "Band2")
	# gallery, railing, lantern
	MeshFactory.cylinder(n, 2.6, 2.6, 0.32, Vector3(0, 15.16, 0), _stone_dk(), Vector3.ZERO, 14, "Gallery")
	MeshFactory.torus(n, 2.34, 2.52, Vector3(0, 16.05, 0), _dark_open(), Vector3(PI * 0.5, 0, 0), "Rail")
	for i in 10:
		var a := TAU * float(i) / 10.0
		MeshFactory.box(n, Vector3(0.07, 0.78, 0.07), Vector3(cos(a) * 2.44, 15.7, sin(a) * 2.44), _dark_open(), Vector3.ZERO, "RailPost")
	MeshFactory.cylinder(n, 1.38, 1.38, 1.5, Vector3(0, 16.85, 0), MeshFactory.glass(Color(0.95, 0.88, 0.62, 0.55)), Vector3.ZERO, 12, "Lantern")
	MeshFactory.cylinder(n, 0.42, 0.42, 1.4, Vector3(0, 16.8, 0), MeshFactory.mat(Color(1.0, 0.86, 0.55), 0.0, 0.4, Color(1.0, 0.78, 0.42), 2.6), Vector3.ZERO, 10, "Lamp")
	MeshFactory.cylinder(n, 0.10, 2.15, 1.4, Vector3(0, 18.3, 0), Mats.painted(Color(0.400, 0.170, 0.110), 0.8, 0.1), Vector3.ZERO, 12, "Cap")
	MeshFactory.cylinder(n, 0.05, 0.07, 1.1, Vector3(0, 19.55, 0), _dark_open(), Vector3.ZERO, 6, "Rod")
	# keeper's hut on the reef top
	MeshFactory.box(n, Vector3(5.4, 2.9, 4.4), Vector3(5.4, 4.6, 0.6), lime, Vector3.ZERO, "Hut")
	MeshFactory.box(n, Vector3(5.9, 0.3, 4.9), Vector3(5.4, 6.15, 0.6), _tile(), Vector3(0, 0, 0.10), "HutRoof")
	MeshFactory.box(n, Vector3(1.1, 1.9, 0.12), Vector3(5.4, 3.65, 2.86), _wood(), Vector3.ZERO, "HutDoor")
	MeshFactory.box(n, Vector3(1.0, 0.9, 0.1), Vector3(7.1, 4.9, 2.86), _blue(), Vector3.ZERO, "HutWindow")

# ================================================================= mid ground
static func _midground(g: Node3D) -> void:
	_track(g)
	# dry-stone terraces
	_dry_wall(g, Vector3(-188.0, 0, 226.0), Vector3(-104.0, 0, 244.0), 0.95)
	_dry_wall(g, Vector3(-70.0, 0, 208.0), Vector3(-16.0, 0, 234.0), 0.85)
	_dry_wall(g, Vector3(122.0, 0, 218.0), Vector3(186.0, 0, 246.0), 0.9)
	_dry_wall(g, Vector3(-142.0, 0, 206.0), Vector3(-196.0, 0, 232.0), 0.8)
	# olive grove
	var olives := [
		[-214.0, 208.0, 1.05], [-196.0, 232.0, 0.9], [-176.0, 214.0, 1.15],
		[-158.0, 246.0, 0.85], [-132.0, 224.0, 1.0], [-112.0, 256.0, 0.95],
		[-92.0, 216.0, 1.1], [-58.0, 244.0, 0.9], [-30.0, 214.0, 1.0],
		[6.0, 246.0, 0.85], [118.0, 232.0, 1.05], [146.0, 262.0, 0.95],
		[166.0, 218.0, 1.1], [196.0, 250.0, 0.9], [216.0, 214.0, 1.0],
		[-236.0, 262.0, 0.95], [244.0, 268.0, 0.9], [-40.0, 268.0, 1.05],
	]
	for o in olives:
		_olive(g, float(o[0]), float(o[1]), float(o[2]))
	# cypress rows framing the track and the point
	var cypress := [
		[24.0, 226.0, 9.5, 0.95], [30.0, 236.0, 11.5, 1.05], [36.0, 248.0, 10.0, 0.9],
		[42.0, 260.0, 12.5, 1.0], [48.0, 274.0, 9.0, 0.85], [54.0, 288.0, 11.0, 0.95],
		[-66.0, 232.0, 10.5, 0.95], [-72.0, 246.0, 12.0, 1.05], [-78.0, 260.0, 9.0, 0.9],
		[152.0, 238.0, 11.0, 1.0], [160.0, 252.0, 9.5, 0.9], [168.0, 266.0, 12.0, 1.0],
	]
	for c in cypress:
		_cypress(g, float(c[0]), float(c[1]), ground_h(float(c[0]), float(c[1])), float(c[2]), float(c[3]))
	# limestone outcrops
	var rocks := [
		[-246.0, 236.0, 2.4], [-206.0, 262.0, 1.7], [-96.0, 262.0, 2.0],
		[88.0, 268.0, 1.6], [132.0, 274.0, 2.2], [228.0, 240.0, 1.9],
		[-20.0, 292.0, 2.6], [176.0, 292.0, 1.5], [-170.0, 286.0, 1.8],
	]
	for r in rocks:
		var ry := ground_h(float(r[0]), float(r[1]))
		MeshFactory.sphere(g, 1.0, Vector3(float(r[0]), ry + float(r[2]) * 0.3, float(r[1])), _stone(), Vector3(float(r[2]) * 1.6, float(r[2]) * 0.85, float(r[2]) * 1.3), 7, "Outcrop")
	# a second, smaller islet village on the far side keeps the horizon busy
	_far_hamlet(g)

## Dusty track from the runway threshold down to the cove.
static func _track(g: Node3D) -> void:
	var path := [
		Vector2(38.0, 202.0), Vector2(48.0, 228.0), Vector2(58.0, 254.0),
		Vector2(68.0, 280.0), Vector2(76.0, 304.0), Vector2(82.0, 326.0),
	]
	var mat := _road()
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var dx := b.x - a.x
		var dz := b.y - a.y
		var seg := sqrt(dx * dx + dz * dz)
		var ha := ground_h(a.x, a.y)
		var hb := ground_h(b.x, b.y)
		var yaw := atan2(dx, dz)
		var pitch := -atan2(hb - ha, seg)
		MeshFactory.box(g, Vector3(5.4, 0.10, seg + 0.8), Vector3((a.x + b.x) * 0.5, (ha + hb) * 0.5 + 0.06, (a.y + b.y) * 0.5), mat, Vector3(pitch, yaw, 0), "Track")

static func _dry_wall(g: Node3D, a: Vector3, b: Vector3, h: float) -> void:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var length := d.length()
	if length < 1.0:
		return
	var count := int(maxf(2.0, round(length / 5.5)))
	var yaw := atan2(d.x, d.y)
	var mat := _stone()
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var x := lerpf(a.x, b.x, t)
		var z := lerpf(a.z, b.z, t)
		var y := ground_h(x, z)
		var seg := length / float(count) + 0.5
		MeshFactory.box(g, Vector3(seg, h, 0.55), Vector3(x, y + h * 0.5, z), mat, Vector3(0, yaw, 0), "Wall")
		MeshFactory.box(g, Vector3(seg, 0.16, 0.66), Vector3(x, y + h + 0.06, z), _stone_dk(), Vector3(0, yaw, 0), "Cap")

static func _far_hamlet(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "FarHamlet"
	n.position = Vector3(-430.0, 0.0, -300.0)
	n.rotation.y = 0.9
	g.add_child(n)
	MeshFactory.box(n, Vector3(64, 6.0, 46), Vector3(0, -1.0, 0), _stone(), Vector3.ZERO, "HamletRock")
	for h in [[-18.0, -6.0, 10.0, 6.0, 8.0], [-2.0, -8.0, 12.0, 7.0, 8.0], [16.0, -4.0, 9.0, 5.5, 8.0], [-12.0, 10.0, 10.0, 6.5, 7.0], [10.0, 11.0, 11.0, 6.0, 8.0]]:
		var bc := _lime() if int(absf(float(h[0]))) % 2 == 0 else _lime_warm()
		MeshFactory.box(n, Vector3(float(h[2]), float(h[3]), float(h[4])), Vector3(float(h[0]), 2.0 + float(h[3]) * 0.5, float(h[1])), bc, Vector3.ZERO, "HamletHouse")
		MeshFactory.box(n, Vector3(float(h[2]) + 1.4, 0.5, float(h[4]) + 1.4), Vector3(float(h[0]), 2.0 + float(h[3]) + 0.2, float(h[1])), _tile(), Vector3(0, 0, 0.12), "HamletRoof")
	MeshFactory.box(n, Vector3(3.4, 14.0, 3.4), Vector3(-2.0, 9.0, 6.0), _lime(), Vector3.ZERO, "HamletTower")
	MeshFactory.box(n, Vector3(3.8, 0.4, 3.8), Vector3(-2.0, 16.1, 6.0), _lime_warm(), Vector3.ZERO, "HamletCornice")
	for cp in [[-24.0, 6.0, 9.0], [-8.0, 16.0, 11.0], [24.0, 6.0, 10.0], [4.0, 16.0, 8.5]]:
		_cypress(n, float(cp[0]), float(cp[1]), 2.0, float(cp[2]), 0.9)

# ================================================================ vegetation
static func _cypress(parent: Node3D, x: float, z: float, base_y: float, h: float, r: float) -> void:
	var leaf := Mats.painted(C_CYPRESS, 0.95, 0.0)
	MeshFactory.cylinder(parent, 0.14, 0.26, h * 0.12, Vector3(x, base_y + h * 0.06, z), Mats.painted(Color(0.215, 0.170, 0.115), 0.96, 0.0), Vector3.ZERO, 6, "CypressTrunk")
	MeshFactory.cylinder(parent, r * 0.72, r, h * 0.56, Vector3(x, base_y + h * 0.30, z), leaf, Vector3.ZERO, 7, "CypressLow")
	MeshFactory.cylinder(parent, 0.05, r * 0.78, h * 0.58, Vector3(x, base_y + h * 0.72, z), leaf, Vector3.ZERO, 7, "CypressHigh")

static func _palm(parent: Node3D, x: float, z: float, base_y: float, h: float, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "Palm"
	n.position = Vector3(x, base_y, z)
	n.rotation.y = yaw
	parent.add_child(n)
	var trunk := Mats.painted(Color(0.250, 0.200, 0.140), 0.96, 0.0)
	var leaf := Mats.painted(Color(0.075, 0.195, 0.085), 0.92, 0.0)
	var lean := Vector3(0.09, 0.0, 0.05)
	MeshFactory.cylinder(n, 0.20, 0.33, h, Vector3(lean.x * h * 0.5, h * 0.5, lean.z * h * 0.5), trunk, lean, 7, "PalmTrunk")
	var top := Vector3(lean.x * h, h, lean.z * h)
	for k in 8:
		var a := TAU * float(k) / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		MeshFactory.box(n, Vector3(0.26, 0.05, 3.3), top + dir * 1.0 + Vector3(0, 0.06, 0), leaf, Vector3(0.48, PI * 0.5 - a, 0), "Frond")
		MeshFactory.box(n, Vector3(0.17, 0.04, 2.1), top + dir * 1.95 + Vector3(0, -0.32, 0), leaf, Vector3(0.85, PI * 0.5 - a, 0), "Frond")
	for k in 3:
		var a2 := TAU * float(k) / 3.0
		MeshFactory.sphere(n, 0.16, top + Vector3(cos(a2) * 0.36, -0.24, sin(a2) * 0.36), Mats.painted(Color(0.300, 0.240, 0.100), 0.9, 0.0), Vector3.ONE, 6, "Date")

static func _olive(g: Node3D, x: float, z: float, s: float) -> void:
	var y := ground_h(x, z)
	var leaf := Mats.painted(C_OLIVE, 0.94, 0.0)
	MeshFactory.cylinder(g, 0.16 * s, 0.30 * s, 2.4 * s, Vector3(x, y + 1.2 * s, z), Mats.painted(Color(0.230, 0.195, 0.150), 0.96, 0.0), Vector3(0.06, 0, -0.05), 6, "OliveTrunk")
	MeshFactory.sphere(g, 1.0, Vector3(x - 0.45 * s, y + 3.0 * s, z), leaf, Vector3(1.9 * s, 1.05 * s, 1.8 * s), 7, "OliveCrown")
	MeshFactory.sphere(g, 1.0, Vector3(x + 0.85 * s, y + 2.8 * s, z + 0.4 * s), leaf, Vector3(1.35 * s, 0.85 * s, 1.3 * s), 7, "OliveCrown")

static func _agave(g: Node3D, x: float, z: float, s: float) -> void:
	var y := ground_h(x, z)
	var mat := Mats.painted(Color(0.290, 0.355, 0.280), 0.93, 0.0)
	MeshFactory.sphere(g, 1.0, Vector3(x, y + 0.32 * s, z), mat, Vector3(1.35 * s, 0.45 * s, 1.35 * s), 8, "AgaveCore")
	for k in 6:
		var a := TAU * float(k) / 6.0
		MeshFactory.box(g, Vector3(0.11 * s, 0.11 * s, 1.4 * s), Vector3(x + cos(a) * 0.85 * s, y + 0.5 * s, z + sin(a) * 0.85 * s), mat, Vector3(0.8, PI * 0.5 - a, 0), "AgaveLeaf")

static func _pear(g: Node3D, x: float, z: float, s: float) -> void:
	var y := ground_h(x, z)
	var mat := Mats.painted(Color(0.240, 0.300, 0.215), 0.95, 0.0)
	MeshFactory.sphere(g, 1.0, Vector3(x, y + 0.55 * s, z), mat, Vector3(1.1 * s, 0.8 * s, 1.0 * s), 7, "Pear")
	MeshFactory.sphere(g, 1.0, Vector3(x + 0.7 * s, y + 0.9 * s, z - 0.3 * s), mat, Vector3(0.7 * s, 0.6 * s, 0.65 * s), 6, "Pear")
	MeshFactory.sphere(g, 1.0, Vector3(x - 0.6 * s, y + 0.85 * s, z + 0.35 * s), mat, Vector3(0.65 * s, 0.55 * s, 0.6 * s), 6, "Pear")

# ============================================================== apron edge
static func _apron_edge(g: Node3D, th: Dictionary) -> void:
	var dl := float(th.get("daylight", 1.0))
	# seaplane workshop on the east edge, whitewashed with a tiled roof
	_hut(g, 174.0, 48.0, 11.5, 5.4, 8.4, -0.07, -1.0)
	# operations hut on the west edge
	_hut(g, -174.0, 34.0, 9.5, 4.4, 7.2, 0.09, 1.0)
	# wooden lean-to beside the workshop
	var y := ground_h(163.0, 62.0)
	MeshFactory.box(g, Vector3(4.6, 0.1, 5.4), Vector3(163.0, y + 0.06, 62.0), _road(), Vector3.ZERO, "LeanToPad")
	for sx in [-2.1, 2.1]:
		for sz in [-2.4, 2.4]:
			MeshFactory.cylinder(g, 0.09, 0.11, 2.6, Vector3(163.0 + sx, y + 1.3, 62.0 + sz), _wood(), Vector3.ZERO, 6, "LeanToPost")
	MeshFactory.box(g, Vector3(5.0, 0.14, 5.8), Vector3(163.0, y + 2.7, 62.0), Mats.painted(Color(0.480, 0.300, 0.190), 0.9, 0.0), Vector3(0, 0, 0.06), "LeanToRoof")
	# drums, crates, amphorae
	var drum := Mats.painted(Color(0.330, 0.320, 0.185), 0.7, 0.35)
	for i in 5:
		MeshFactory.cylinder(g, 0.32, 0.32, 0.9, Vector3(166.0 + float(i % 3) * 0.78, ground_h(166.0, 26.0) + 0.45, 26.0 + float(i / 3) * 0.9), drum, Vector3.ZERO, 10, "Drum")
	var crate := _wood()
	for i in 4:
		MeshFactory.box(g, Vector3(1.1, 0.75, 0.85), Vector3(-164.0 - float(i % 2) * 1.2, ground_h(-164.0, 54.0) + 0.38, 54.0 + float(i / 2) * 1.0), crate, Vector3(0, 0.15 * float(i), 0), "Crate")
	for i in 3:
		var ax := -166.0 - float(i) * 1.5
		var ady := ground_h(ax, 30.0)
		MeshFactory.cylinder(g, 0.30, 0.22, 0.7, Vector3(ax, ady + 0.35, 30.0), Mats.painted(Color(0.520, 0.330, 0.220), 0.9, 0.0), Vector3(0, 0, 0.12 * float(i)), 8, "Amphora")
		MeshFactory.sphere(g, 0.30, Vector3(ax, ady + 0.72, 30.0), Mats.painted(Color(0.520, 0.330, 0.220), 0.9, 0.0), Vector3(1.0, 0.5, 1.0), 8, "AmphoraLip")
	# drying nets on frames
	for fxv in [-176.0, -170.0]:
		var fx := float(fxv)
		var ny := ground_h(fx, 66.0)
		MeshFactory.box(g, Vector3(0.13, 2.5, 0.13), Vector3(fx - 1.7, ny + 1.25, 64.0), _wood(), Vector3.ZERO, "NetPost")
		MeshFactory.box(g, Vector3(0.13, 2.5, 0.13), Vector3(fx - 1.7, ny + 1.25, 68.0), _wood(), Vector3.ZERO, "NetPost")
		MeshFactory.box(g, Vector3(0.06, 1.8, 3.9), Vector3(fx - 1.7, ny + 1.6, 66.0), Mats.painted(C_NET, 0.98, 0.0), Vector3.ZERO, "Net")
	# laundry line from the ops hut corner out to a post
	var cloth := [Color(0.78, 0.74, 0.66), Color(0.52, 0.62, 0.70), Color(0.68, 0.40, 0.34), Color(0.86, 0.82, 0.62)]
	var lp := Vector2(-169.2, 37.6)
	var lq := Vector2(-166.0, 44.0)
	var ld := lq - lp
	var lyaw := atan2(ld.x, ld.y)
	var llen := ld.length()
	var ly := maxf(ground_h(lp.x, lp.y), ground_h(lq.x, lq.y)) + 3.0
	MeshFactory.box(g, Vector3(0.13, 3.3, 0.13), Vector3(lq.x, ly - 1.6, lq.y), _wood(), Vector3.ZERO, "LaundryPost")
	MeshFactory.box(g, Vector3(0.06, 0.06, llen), Vector3((lp.x + lq.x) * 0.5, ly, (lp.y + lq.y) * 0.5), _dark_open(), Vector3(0, lyaw, 0), "Line")
	for i in 4:
		var t := 0.30 + float(i) * 0.17
		MeshFactory.box(g, Vector3(0.05, 0.95, 0.8), Vector3(lerpf(lp.x, lq.x, t), ly - 0.5, lerpf(lp.y, lq.y, t)), MeshFactory.mat(cloth[i], 0.0, 0.92), Vector3(0, lyaw, 0), "Cloth")
	# windsock at the runway end
	_windsock(g, 178.0, 116.0)
	# prickly pear and agave along the apron fringe
	for p in [[158.0, 92.0, 1.1], [166.0, 78.0, 0.9], [-160.0, 96.0, 1.0], [-168.0, 12.0, 1.15], [172.0, 6.0, 0.95], [-162.0, -22.0, 1.05]]:
		_pear(g, float(p[0]), float(p[1]), float(p[2]))
	for a in [[156.0, 104.0, 1.2], [170.0, 100.0, 1.0], [-166.0, 78.0, 1.1], [-156.0, -8.0, 0.95]]:
		_agave(g, float(a[0]), float(a[1]), float(a[2]))
	# palms framing the apron — the strongest Mediterranean cue at close range
	for pp in [[162.0, 66.0, 10.5, 0.5], [168.0, 70.0, 8.8, 2.4], [-160.0, 76.0, 11.2, 1.1], [-166.0, 70.0, 9.4, 3.4], [170.0, -10.0, 10.0, 2.0], [-164.0, -48.0, 9.6, 0.9]]:
		var px := float(pp[0])
		var pz := float(pp[1])
		_palm(g, px, pz, ground_h(px, pz), float(pp[2]), float(pp[3]))
	# one shaded work lamp inside the workshop door
	if dl < 0.9:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.50)
		l.light_energy = 1.6
		l.omni_range = 12.0
		l.position = Vector3(165.0, 3.2, 48.0)
		g.add_child(l)

static func _hut(g: Node3D, x: float, z: float, w: float, h: float, d: float, yaw: float, face: float) -> void:
	var floor_y := maxf(ground_h(x, z), 0.02) + 0.10
	var n := Node3D.new()
	n.name = "Hut"
	n.position = Vector3(x, floor_y, z)
	n.rotation.y = yaw
	g.add_child(n)
	_plinth(n, 0.0, 0.0, w + 1.6, d + 1.6, 0.06, -3.2, _stone_dk())
	MeshFactory.box(n, Vector3(w, h, d), Vector3(0, h * 0.5, 0), _lime(), Vector3.ZERO, "Body")
	MeshFactory.box(n, Vector3(w + 0.14, 0.55, d + 0.14), Vector3(0, 0.27, 0), _stone_dk(), Vector3.ZERO, "Foot")
	var rh := 1.05
	var ang := atan2(rh, w * 0.5)
	var sl := (w * 0.5 + 0.75) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(sl, 0.3, d + 1.5), Vector3(s * w * 0.25, h + rh * 0.5, 0), _tile(), Vector3(0, 0, -s * ang), "Roof")
	MeshFactory.box(n, Vector3(0.44, 0.28, d + 1.6), Vector3(0, h + rh, 0), _tile_dk(), Vector3.ZERO, "Ridge")
	var fx := face * (w * 0.5 + 0.06)
	MeshFactory.box(n, Vector3(0.16, 2.2, 1.5), Vector3(fx, 1.1, 0.0), _wood(), Vector3.ZERO, "Door")
	MeshFactory.box(n, Vector3(0.22, 0.22, 2.0), Vector3(fx, 2.3, 0.0), _lime_warm(), Vector3.ZERO, "Lintel")
	MeshFactory.box(n, Vector3(0.12, 0.95, 0.95), Vector3(fx, h * 0.66, 2.5), _blue(), Vector3.ZERO, "Window")
	MeshFactory.box(n, Vector3(0.12, 0.95, 0.95), Vector3(fx, h * 0.66, -2.5), _blue(), Vector3.ZERO, "Window")
	MeshFactory.box(n, Vector3(0.6, 1.2, 0.6), Vector3(-w * 0.3, h + rh + 0.35, d * 0.2), _stone_dk(), Vector3.ZERO, "Chimney")
	# a vine over the door
	var vine := Mats.painted(Color(0.085, 0.185, 0.075), 0.95, 0.0)
	MeshFactory.sphere(n, 1.0, Vector3(fx + face * 0.2, h + 0.2, -1.7), vine, Vector3(0.9, 0.7, 1.6), 6, "Vine")
	MeshFactory.sphere(n, 1.0, Vector3(fx + face * 0.2, h - 0.4, 1.9), vine, Vector3(0.7, 0.6, 1.2), 6, "Vine")

static func _windsock(g: Node3D, x: float, z: float) -> void:
	var y := ground_h(x, z)
	MeshFactory.cylinder(g, 0.10, 0.14, 5.6, Vector3(x, y + 2.8, z), Mats.painted(Color(0.80, 0.78, 0.72), 0.8, 0.1), Vector3.ZERO, 8, "SockPole")
	var ring := MeshFactory.torus(g, 0.34, 0.42, Vector3(x, y + 5.4, z), Mats.painted(Color(0.80, 0.78, 0.72), 0.8, 0.1), Vector3(PI * 0.5, 0, 0), "SockRing")
	ring.name = "SockRing"
	MeshFactory.box(g, Vector3(0.06, 0.06, 0.5), Vector3(x, y + 5.4, z + 0.25), _dark_open(), Vector3.ZERO, "SockArm")
	var sock := MeshFactory.cylinder(g, 0.20, 0.36, 2.2, Vector3(x, y + 5.28, z + 1.55), Mats.painted(Color(0.840, 0.400, 0.180), 0.9, 0.0), Vector3(PI * 0.5, 0, 0), 10, "Sock")
	sock.name = "Sock"
	MeshFactory.cylinder(g, 0.24, 0.29, 0.5, Vector3(x, y + 5.26, z + 1.95), Mats.painted(Color(0.880, 0.870, 0.830), 0.9, 0.0), Vector3(PI * 0.5, 0, 0), 10, "SockBand")

# =============================================================== flying boat
static func _flying_boat(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "FlyingBoat"
	var base := maxf(ground_h(186.0, -52.0), maxf(ground_h(172.0, -52.0), ground_h(201.0, -52.0)))
	n.position = Vector3(186.0, base + 0.05, -52.0)
	n.rotation.y = -0.18
	g.add_child(n)
	var skin := Mats.painted(Color(0.620, 0.640, 0.630), 0.46, 0.42)
	var dark := Mats.painted(Color(0.170, 0.180, 0.185), 0.55, 0.45)
	var hull_y := 2.05
	# planing hull (stations run aft to fore, like the shared aircraft loft)
	var stations := [
		[-11.0, 0.42, 0.72],
		[-9.0, 0.82, 1.05],
		[-6.0, 1.22, 1.40],
		[-2.0, 1.52, 1.62],
		[2.0, 1.60, 1.66],
		[6.0, 1.42, 1.50],
		[8.6, 0.92, 1.15],
		[10.4, 0.28, 0.70],
	]
	var rings: Array = []
	for st in stations:
		var tz: float = float(st[0])
		var hw: float = float(st[1])
		var dp: float = float(st[2])
		var ring: Array = []
		ring.append(Vector3(-hw, 0.0, tz))
		ring.append(Vector3(-hw * 0.90, -dp * 0.42, tz))
		ring.append(Vector3(-hw * 0.55, -dp * 0.84, tz))
		ring.append(Vector3(0.0, -dp, tz))
		ring.append(Vector3(hw * 0.55, -dp * 0.84, tz))
		ring.append(Vector3(hw * 0.90, -dp * 0.42, tz))
		ring.append(Vector3(hw, 0.0, tz))
		rings.append(ring)
	MeshFactory.mesh(n, MeshFactory.loft(rings, true, true), skin, Vector3(0, hull_y, 0), Vector3.ZERO, Vector3.ONE, "Hull")
	# deck and cabin
	MeshFactory.box(n, Vector3(2.9, 0.12, 19.0), Vector3(0, hull_y + 0.05, -1.6), skin, Vector3.ZERO, "Deck")
	MeshFactory.box(n, Vector3(2.9, 1.9, 7.6), Vector3(0, hull_y + 1.0, -2.6), skin, Vector3.ZERO, "Cabin")
	MeshFactory.box(n, Vector3(2.6, 0.5, 6.4), Vector3(0, hull_y + 2.0, -2.4), skin, Vector3.ZERO, "CabinTop")
	for i in 4:
		MeshFactory.box(n, Vector3(2.95, 0.34, 0.5), Vector3(0, hull_y + 1.3, -5.2 + float(i) * 1.7), _dark_open(), Vector3.ZERO, "Porthole")
	# bow turret
	MeshFactory.sphere(n, 1.05, Vector3(0, hull_y + 0.95, 3.6), skin, Vector3(1.0, 0.62, 1.0), 10, "Turret")
	MeshFactory.cylinder(n, 0.07, 0.09, 1.9, Vector3(0, hull_y + 1.05, 5.0), dark, Vector3(PI * 0.5, 0, 0), 6, "TurretGun")
	# wings with dihedral
	for side in [-1.0, 1.0]:
		var wrings: Array = []
		for i in 5:
			var t := float(i) / 4.0
			var wx: float = lerpf(1.3, 15.0, t) * side
			var chord := lerpf(5.2, 2.5, t)
			var thick := lerpf(0.95, 0.38, t)
			var le := Vector3(wx, hull_y + 1.35 + t * 0.55, 2.0 - t * 0.5)
			wrings.append(MeshFactory.airfoil_ring(le, Vector3(0, 0, -1), Vector3.UP, chord, thick))
		MeshFactory.mesh(n, MeshFactory.loft(wrings, true, true), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Wing")
	# four nacelles with props
	for ex in [-10.0, -5.2, 5.2, 10.0]:
		var exf := float(ex)
		var lean := 0.55 * absf(exf) / 10.0
		var ey := hull_y + 1.9 + lean
		MeshFactory.cylinder(n, 0.68, 0.78, 3.4, Vector3(exf, ey, 0.5), skin, Vector3(PI * 0.5, 0, 0), 12, "Nacelle")
		MeshFactory.cylinder(n, 0.34, 0.52, 0.9, Vector3(exf, ey, 2.55), skin, Vector3(PI * 0.5, 0, 0), 10, "Spinner")
		MeshFactory.box(n, Vector3(0.16, 2.9, 0.10), Vector3(exf, ey, 2.85), dark, Vector3(0, 0, 0.4), "Prop")
		MeshFactory.box(n, Vector3(0.16, 2.9, 0.10), Vector3(exf, ey, 2.85), dark, Vector3(0, 0, 2.5), "Prop")
	# tail
	MeshFactory.box(n, Vector3(4.6, 0.22, 2.0), Vector3(0, hull_y + 1.75, -9.4), skin, Vector3.ZERO, "Stabilizer")
	MeshFactory.box(n, Vector3(0.22, 3.4, 2.6), Vector3(0, hull_y + 3.1, -9.6), skin, Vector3(0.12, 0, 0), "Fin")
	MeshFactory.box(n, Vector3(0.30, 0.9, 1.1), Vector3(0, hull_y + 4.6, -9.9), dark, Vector3.ZERO, "FinTip")
	# beaching gear
	var wheel := Mats.painted(Color(0.060, 0.060, 0.060), 0.9, 0.0)
	for gxv in [-1.5, 1.5]:
		var gx := float(gxv)
		MeshFactory.box(n, Vector3(0.16, 1.1, 0.16), Vector3(gx * 0.6, 0.8, -3.2), dark, Vector3(0, 0, gx * 0.18), "Strut")
		MeshFactory.cylinder(n, 0.52, 0.52, 0.34, Vector3(gx * 0.75, 0.52, -3.2), wheel, Vector3(0, 0, PI * 0.5), 12, "Wheel")
	# engine covers and a bow line
	MeshFactory.sphere(n, 1.0, Vector3(-10.0, hull_y + 2.5, 0.4), Mats.canvas(), Vector3(0.85, 0.6, 1.6), 8, "Cover")
	MeshFactory.sphere(n, 1.0, Vector3(10.0, hull_y + 2.5, 0.4), Mats.canvas(), Vector3(0.85, 0.6, 1.6), 8, "Cover")

# ================================================================= far water
static func _far_boats(g: Node3D) -> void:
	_far_boat(g, 300.0, 640.0, 0.5, Color(0.930, 0.905, 0.830))
	_far_boat(g, -176.0, 690.0, -0.3, Color(0.760, 0.360, 0.230))
	_far_boat(g, 566.0, 238.0, 1.2, Color(0.930, 0.905, 0.830))

static func _far_boat(g: Node3D, x: float, z: float, yaw: float, sail: Color) -> void:
	var n := Node3D.new()
	n.name = "SailBoat"
	n.position = Vector3(x, -0.5, z)
	n.rotation.y = yaw
	g.add_child(n)
	MeshFactory.box(n, Vector3(2.2, 0.85, 8.4), Vector3(0, 0.42, 0), Mats.painted(Color(0.870, 0.860, 0.830), 0.7, 0.05), Vector3.ZERO, "Hull")
	MeshFactory.cylinder(n, 0.09, 0.13, 11.0, Vector3(0, 5.6, 0), Mats.painted(Color(0.560, 0.520, 0.440), 0.8, 0.05), Vector3.ZERO, 6, "Mast")
	var sm := MeshFactory.mat(sail, 0.0, 0.86)
	MeshFactory.box(n, Vector3(0.07, 7.2, 3.4), Vector3(0.15, 6.4, -1.7), sm, Vector3(0, 0.05, 0), "Sail")
	MeshFactory.box(n, Vector3(0.07, 4.8, 2.1), Vector3(0.15, 4.4, 2.9), sm, Vector3(0, 0.04, 0), "Jib")

# ================================================================ shore rocks
static func _shore_rocks(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2020
	var count := 0
	for _attempt in 320:
		if count >= 26:
			break
		var a := rng.randf_range(0.0, TAU)
		var r := 334.0 + rng.randf_range(-10.0, 24.0)
		var x := sin(a) * r
		var z := cos(a) * r
		if Vector2(x - VILLAGE_X, z - VILLAGE_Z).length() < 66.0:
			continue
		if Vector2(x - CHAPEL_X, z - CHAPEL_Z).length() < 46.0:
			continue
		if Vector2(x - 86.0, z - 352.0).length() < 34.0:
			continue
		if Vector2(x - 212.0, z - 386.0).length() < 26.0:
			continue
		var h := ground_h(x, z)
		var s := rng.randf_range(1.6, 4.4)
		MeshFactory.sphere(g, 1.0, Vector3(x, h + s * 0.24, z), _stone(), Vector3(s * rng.randf_range(1.0, 1.8), s * rng.randf_range(0.45, 0.95), s * rng.randf_range(0.9, 1.5)), 7, "ShoreRock")
		count += 1
