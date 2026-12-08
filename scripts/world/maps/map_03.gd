extends RefCounted
## Map 03 — dusk desert airfield on a plateau of pyramids.
##
## Reads as: three limestone pyramids with surviving casing courses and one
## pale capstone, three queens' pyramids, a sphinx-like colossus half buried in
## drift sand, a mudbrick pylon gate flanked by obelisks (one fallen), a palm
## oasis hamlet with a minaret, ribbed canvas hangars, sandbag revetments, a
## supply convoy trailing dust along the desert track, and a warm dust haze that
## swallows the horizon.
##
## Everything is procedural. This module only adds geometry on top of the shared
## airfield. Free-standing props are anchored with _h(), a replica of
## EnvBuilder._terrain_mesh()'s height field (the water == false branch:
## noise * 34 * smoothstep(480, 1400, distance), mesh sitting 0.06 low).

# ------------------------------------------------------------------- palette
const C_GROUND := Color(0.575, 0.430, 0.255)
const C_STONE := Color(0.470, 0.405, 0.300)
const C_STONE_LT := Color(0.660, 0.595, 0.460)
const C_STONE_DK := Color(0.300, 0.258, 0.190)
const C_ROCK := Color(0.505, 0.448, 0.338)
const C_MUD := Color(0.505, 0.398, 0.272)
const C_MUD_DK := Color(0.360, 0.278, 0.185)
const C_CANVAS := Color(0.700, 0.640, 0.508)
const C_CANVAS_DK := Color(0.455, 0.410, 0.322)
const C_WOOD := Color(0.300, 0.220, 0.145)
const C_METAL := Color(0.285, 0.278, 0.258)
const C_DRAB := Color(0.290, 0.278, 0.196)
const C_LEAF := Color(0.135, 0.190, 0.098)
const C_TRUNK := Color(0.315, 0.255, 0.180)
const C_OPEN := Color(0.070, 0.062, 0.052)
const C_SCRUB := Color(0.245, 0.222, 0.140)

# ------------------------------------------------------------------- landmark
## x, z, base edge, height, yaw, casing courses, capstone fraction
const PYRAMIDS := [
	[700.0, -1000.0, 236.0, 156.0, 0.0, 4, 0.0],
	[960.0, -1120.0, 196.0, 146.0, 0.0, 3, 0.215],
	[480.0, -1240.0, 124.0, 84.0, 0.14, 2, 0.0],
]
## x, z, base edge, height — a row of queens east of the great pyramid
const QUEENS := [
	[860.0, -920.0, 58.0, 34.0],
	[930.0, -920.0, 50.0, 30.0],
	[995.0, -920.0, 44.0, 26.0],
]
const SFX_X := 470.0
const SFX_Z := -770.0
const GATE_X := 300.0
const GATE_Z := -352.0
const CAMP_X := 352.0
const CAMP_Z := -292.0
const HAMLET_X := -290.0
const HAMLET_Z := 190.0

# ================================================================ theme patch
static func patch() -> Dictionary:
	return {
		"name": "埃及 · 暮色",
		"sky_top": Color(0.055, 0.105, 0.238),
		"sky_horizon": Color(0.885, 0.472, 0.198),
		"star": 0.14,
		"cloud": 0.24,
		"sun_dir": Vector3(0.90, 0.215, -0.38).normalized(),
		"sun_color": Color(1.0, 0.615, 0.330),
		"sun_energy": 2.35,
		"fog_color": Color(0.612, 0.400, 0.235),
		"fog_density": 0.00021,
		"ambient": 1.55,
		"daylight": 0.42,
		"ground": C_GROUND,
		"ground_rough": 0.97,
		"ground_tex": "res://textures/sand_albedo.png",
		"veg": "palms",
		"snow": false,
		"water": false,
		"searchlights": 2,
		"wall": Color(0.505, 0.430, 0.315),
		"roof": Color(0.330, 0.265, 0.175),
		"landmark": "none",
	}

# ==================================================================== decorate
static func decorate(root: Node3D, th: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Map03Desert"
	root.add_child(g)
	_dunes(g)
	_pyramid_field(g)
	_sphinx(g)
	_obelisk_gate(g)
	_valley_temple(g)
	_causeway(g)
	_dig_camp(g)
	_hamlet(g)
	_canvas_hangars(g)
	_revetments(g)
	_perimeter(g)
	_tracks(g)
	_convoy(g)
	_apron_edge(g, th)

# =========================================================== terrain sampling
static var _noise: FastNoiseLite = null

static func _sampler() -> FastNoiseLite:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.0022
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 4
		_noise = n
	return _noise

## Visible ground height, matching the shared terrain mesh.
static func _h(x: float, z: float) -> float:
	var d := sqrt(x * x + z * z)
	var nv := _sampler().get_noise_2d(x, z)
	return nv * 34.0 * smoothstep(480.0, 1400.0, d) - 0.06

static func _hmin(cx: float, cz: float, half: float) -> float:
	var m := _h(cx, cz)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var hx := _h(cx + cos(a) * half, cz + sin(a) * half)
		var hz := _h(cx + cos(a) * half * 0.55, cz + sin(a) * half * 0.55)
		m = minf(m, minf(hx, hz))
	return m

static func _hmax(cx: float, cz: float, half: float) -> float:
	var m := _h(cx, cz)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var hx := _h(cx + cos(a) * half, cz + sin(a) * half)
		var hz := _h(cx + cos(a) * half * 0.55, cz + sin(a) * half * 0.55)
		m = maxf(m, maxf(hx, hz))
	return m

static func _no_shadow(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ================================================================== materials
static func _sand() -> StandardMaterial3D:
	return Mats.ground_material(C_GROUND, 0.97, 0.5, "res://textures/sand_albedo.png")

static func _rock() -> StandardMaterial3D:
	return Mats.ground_material(C_ROCK, 0.96, 0.42, "res://textures/rock_albedo.png")

static func _stone() -> StandardMaterial3D:
	return Mats.painted(C_STONE, 0.95, 0.0)

static func _stone_lt() -> StandardMaterial3D:
	return Mats.painted(C_STONE_LT, 0.93, 0.0)

static func _stone_dk() -> StandardMaterial3D:
	return Mats.painted(C_STONE_DK, 0.97, 0.0)

static func _mud() -> StandardMaterial3D:
	return Mats.painted(C_MUD, 0.96, 0.0)

static func _mud_dk() -> StandardMaterial3D:
	return Mats.painted(C_MUD_DK, 0.97, 0.0)

static func _canvas() -> StandardMaterial3D:
	return Mats.painted(C_CANVAS, 0.95, 0.0)

static func _canvas_dk() -> StandardMaterial3D:
	return Mats.painted(C_CANVAS_DK, 0.95, 0.0)

static func _wood() -> StandardMaterial3D:
	return Mats.painted(C_WOOD, 0.93, 0.0)

static func _metal() -> StandardMaterial3D:
	return Mats.painted(C_METAL, 0.55, 0.55)

static func _drab() -> StandardMaterial3D:
	return Mats.painted(C_DRAB, 0.74, 0.18)

static func _dark() -> StandardMaterial3D:
	return Mats.painted(C_OPEN, 0.98, 0.0)

static func _leaf() -> StandardMaterial3D:
	return Mats.painted(C_LEAF, 0.92, 0.0)

static func _trunk() -> StandardMaterial3D:
	return Mats.painted(C_TRUNK, 0.95, 0.0)

static func _gold() -> StandardMaterial3D:
	return MeshFactory.mat(Color(0.86, 0.66, 0.28), 0.85, 0.22, Color(1.0, 0.62, 0.24), 0.55)

static func _warm() -> StandardMaterial3D:
	return MeshFactory.mat(Color(1.0, 0.88, 0.62), 0.0, 0.35, Color(1.0, 0.78, 0.42), 2.4)

static var _haze_cache: Dictionary = {}

static func _haze(alpha: float) -> StandardMaterial3D:
	var key := "%.3f" % alpha
	if _haze_cache.has(key):
		return _haze_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.84, 0.63, 0.42, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	_haze_cache[key] = m
	return m

static func _lamp(parent: Node3D, pos: Vector3, energy: float, reach: float, col: Color) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)

# ============================================================== pyramid field
## Four-sided frustum with an axis-aligned rectangular footprint.
## The scale sits on the same node as the yaw-free 45 deg mesh rotation, so the
## mesh is scaled first and rotated afterwards: w and d are true edge lengths.
static func _taper(parent: Node3D, pos: Vector3, w: float, d: float, hgt: float, top_ratio: float, mat: Material, nm: String) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_ratio
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 4
	cm.rings = 1
	MeshFactory.mesh(parent, cm, mat, pos + Vector3(0, hgt * 0.5, 0), Vector3(0, PI * 0.25, 0), Vector3(w * 0.70711, hgt, d * 0.70711), nm)

static func _pyramid_field(g: Node3D) -> void:
	for row in PYRAMIDS:
		_pyramid(g, row)
	for row in QUEENS:
		var q := Node3D.new()
		q.name = "QueenPyramid"
		q.position = Vector3(float(row[0]), 0.0, float(row[1]))
		q.rotation.y = 0.21
		g.add_child(q)
		_pyramid_body(q, float(row[2]), float(row[3]), _hmin(float(row[0]), float(row[1]), float(row[2]) * 0.7) - 3.0, 1, 0.0)
	_rubble(g)
	_mastabas(g)

static func _pyramid(g: Node3D, row: Array) -> void:
	var x := float(row[0])
	var z := float(row[1])
	var w := float(row[2])
	var hgt := float(row[3])
	var yaw := float(row[4])
	var bands := int(row[5])
	var cap := float(row[6])
	var base_y := _hmin(x, z, w * 0.62) - 5.0
	var wrap := Node3D.new()
	wrap.name = "Pyramid"
	wrap.position = Vector3(x, base_y, z)
	wrap.rotation.y = yaw
	g.add_child(wrap)
	_pyramid_body(wrap, w, hgt, 0.0, bands, cap)
	# grade in the pyramid's own frame: the base is buried, so every prop that
	# should sit on the sand has to know where the sand actually is
	var gy := _h(x, z) - base_y
	# drift sand piled against the base hides the terrain seam
	var drift := MeshFactory.sphere(wrap, 1.0, Vector3(0, gy - 2.0, 0), _sand(), Vector3(w * 0.60, 7.0, w * 0.60), 16, "BaseDrift")
	_no_shadow(drift)
	# a dark looter trench cut into the north face at grade
	MeshFactory.box(wrap, Vector3(8.0, 10.0, 6.0), Vector3(0, gy + 2.0, -w * 0.5 + 3.5), _stone_dk(), Vector3.ZERO, "Trench")
	# fallen casing blocks at the foot
	var rng := RandomNumberGenerator.new()
	rng.seed = int(w) + 17
	for i in 7:
		var a := rng.randf_range(-2.6, -0.6)
		var r := w * rng.randf_range(0.42, 0.62)
		var bs := rng.randf_range(2.2, 5.4)
		_far_box(wrap, Vector3(cos(a) * r, gy + bs * 0.22, sin(a) * r), Vector3(bs, bs * 0.55, bs * 1.3), rng.randf_range(0.0, TAU))

static func _pyramid_body(parent: Node3D, w: float, hgt: float, y_off: float, bands: int, cap: float) -> void:
	var holder := Node3D.new()
	holder.name = "Unit"
	holder.position = Vector3(0, y_off, 0)
	holder.scale = Vector3(w * 0.70711, hgt, w * 0.70711)
	parent.add_child(holder)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 4
	cone.rings = 1
	_no_shadow(MeshFactory.mesh(holder, cone, _rock(), Vector3(0, 0.5, 0), Vector3(0, PI * 0.25, 0), Vector3.ONE, "Body"))
	# surviving casing courses: thin ledges a hair proud of the slope
	for i in bands:
		var yf := 0.10 + float(i) * 0.155
		var th := 0.008
		var c := CylinderMesh.new()
		c.top_radius = (1.0 - yf - th) * 1.012
		c.bottom_radius = (1.0 - yf) * 1.012
		c.height = th
		c.radial_segments = 4
		c.rings = 1
		_no_shadow(MeshFactory.mesh(holder, c, _stone_lt(), Vector3(0, yf + th * 0.5, 0), Vector3(0, PI * 0.25, 0), Vector3.ONE, "Course"))
	if cap > 0.0:
		var cf := 1.0 - cap
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.0
		c2.bottom_radius = (1.0 - cf) * 1.004
		c2.height = cap
		c2.radial_segments = 4
		c2.rings = 1
		_no_shadow(MeshFactory.mesh(holder, c2, _stone_lt(), Vector3(0, cf + cap * 0.5, 0), Vector3(0, PI * 0.25, 0), Vector3.ONE, "Capstone"))
		# the pyramidion glint on the very tip
		_no_shadow(MeshFactory.sphere(holder, 0.012, Vector3(0, 0.995, 0), _gold(), Vector3(1.0, 0.6, 1.0), 6, "Gilt"))

static func _far_box(parent: Node3D, pos: Vector3, size: Vector3, yaw: float) -> void:
	_no_shadow(MeshFactory.box(parent, size, pos, _stone_lt(), Vector3(0, yaw, 0), "Block"))

static func _rubble(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for i in 14:
		var a := rng.randf_range(0.35, 2.85)
		var r := rng.randf_range(150.0, 250.0)
		var x := 700.0 + cos(a) * r
		var z := -1000.0 + sin(a) * r
		var s := rng.randf_range(2.4, 6.8)
		var y := _h(x, z)
		_no_shadow(MeshFactory.box(g, Vector3(s, s * rng.randf_range(0.35, 0.7), s * rng.randf_range(0.9, 1.8)), Vector3(x, y + s * 0.18, z), _stone_lt(), Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.0, TAU), rng.randf_range(-0.1, 0.1)), "Rubble"))
	# the stripped quarry shelf east of the great pyramid
	for i in 5:
		var qx := 880.0 + float(i) * 34.0
		var qz := -880.0 + float(i) * 12.0
		_no_shadow(MeshFactory.box(g, Vector3(26.0, 3.0, 20.0), Vector3(qx, _h(qx, qz) - 0.4, qz), _stone_dk(), Vector3(0, 0.2 * float(i), 0), "QuarryCut"))

static func _mastabas(g: Node3D) -> void:
	for spec in [[412.0, -880.0, 0.3], [452.0, -912.0, 0.1], [496.0, -948.0, -0.2], [540.0, -986.0, 0.45]]:
		var x := float(spec[0])
		var z := float(spec[1])
		var y := _hmax(x, z, 16.0) - 0.6
		var n := Node3D.new()
		n.position = Vector3(x, y, z)
		n.rotation.y = float(spec[2])
		g.add_child(n)
		_no_shadow(MeshFactory.box(n, Vector3(30.0, 12.0, 17.0), Vector3(0, 1.4, 0), _stone(), Vector3.ZERO, "Mastaba"))
		_taper(n, Vector3(0, 7.2, 0), 29.0, 16.0, 2.4, 0.86, _stone_lt(), "MastabaCap")
		_no_shadow(MeshFactory.box(n, Vector3(3.0, 2.2, 0.5), Vector3(0, 2.2, 8.6), _stone_dk(), Vector3.ZERO, "MastabaDoor"))

# ===================================================================== sphinx
static func _sphinx(g: Node3D) -> void:
	var n := Node3D.new()
	n.name = "Sphinx"
	n.position = Vector3(SFX_X, _hmax(SFX_X, SFX_Z, 62.0) - 4.0, SFX_Z)
	n.rotation.y = 1.02
	g.add_child(n)
	var st := _stone()
	# quarried terrace; grade sits at local y = 5 and the apron drops 20 m
	_no_shadow(MeshFactory.box(n, Vector3(58.0, 24.0, 152.0), Vector3(0, -7.0, 0), _stone_dk(), Vector3.ZERO, "Terrace"))
	# body: chest high, haunches low, rounded back
	MeshFactory.box(n, Vector3(30.0, 26.0, 84.0), Vector3(0, 18.0, -4.0), st, Vector3.ZERO, "Body")
	MeshFactory.sphere(n, 1.0, Vector3(0, 18.0, -34.0), st, Vector3(16.0, 13.0, 20.0), 12, "Haunch")
	MeshFactory.sphere(n, 1.0, Vector3(0, 19.0, 18.0), st, Vector3(16.5, 15.0, 22.0), 12, "Chest")
	# forelegs stretched forward, paws
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(8.0, 10.0, 46.0), Vector3(sx * 8.0, 10.0, 44.0), st, Vector3.ZERO, "Foreleg")
		MeshFactory.box(n, Vector3(9.0, 6.0, 14.0), Vector3(sx * 8.0, 8.0, 66.0), _stone_lt(), Vector3.ZERO, "Paw")
		for t in 3:
			MeshFactory.box(n, Vector3(1.6, 2.0, 4.4), Vector3(sx * 8.0 + (float(t) - 1.0) * 2.6, 6.4, 73.0), _stone_dk(), Vector3.ZERO, "Toe")
	# head with a nemes headdress
	MeshFactory.box(n, Vector3(15.0, 16.0, 15.0), Vector3(0, 38.0, 40.0), _stone_lt(), Vector3.ZERO, "Head")
	MeshFactory.box(n, Vector3(22.0, 20.0, 17.0), Vector3(0, 36.0, 34.0), st, Vector3.ZERO, "Nemes")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(5.0, 18.0, 4.5), Vector3(sx * 12.5, 29.0, 38.0), st, Vector3(0, 0, sx * 0.06), "Lappet")
	# face plane, brow band, false beard
	MeshFactory.box(n, Vector3(11.0, 10.0, 1.2), Vector3(0, 37.0, 47.6), _stone_dk(), Vector3.ZERO, "Face")
	MeshFactory.box(n, Vector3(15.4, 1.6, 1.6), Vector3(0, 43.4, 46.4), _stone_lt(), Vector3.ZERO, "Brow")
	MeshFactory.box(n, Vector3(2.6, 8.0, 2.4), Vector3(0, 29.0, 46.0), _stone_lt(), Vector3.ZERO, "Beard")
	# the sand drift that famously buries the flanks
	var drift := MeshFactory.sphere(n, 1.0, Vector3(0, 12.0, -18.0), _sand(), Vector3(19.0, 11.0, 46.0), 14, "Drift")
	_no_shadow(drift)
	MeshFactory.sphere(n, 1.0, Vector3(0, 8.0, 58.0), _sand(), Vector3(20.0, 7.0, 18.0), 12, "Drift")

# ================================================================ obelisk gate
static func _obelisk_gate(g: Node3D) -> void:
	var base := _hmax(GATE_X, GATE_Z, 46.0) - 1.0
	var n := Node3D.new()
	n.name = "ObeliskGate"
	n.position = Vector3(GATE_X, base, GATE_Z)
	n.rotation.y = -0.22
	g.add_child(n)
	# paved forecourt, thick enough to bridge whatever the dunes do here
	MeshFactory.box(n, Vector3(84.0, 22.0, 56.0), Vector3(0, -10.0, 6.0), _stone_dk(), Vector3.ZERO, "Paving")
	# two tapering pylon towers with a doorway between them
	for sx in [-1.0, 1.0]:
		var px: float = sx * 17.0
		_taper(n, Vector3(px, 0.2, 0.0), 15.0, 26.0, 20.0, 0.74, _mud(), "Pylon")
		MeshFactory.box(n, Vector3(16.4, 1.0, 27.4), Vector3(px, 20.4, 0.0), _mud_dk(), Vector3.ZERO, "PylonCap")
		# vertical grooves that read as masonry at distance
		for i in 3:
			MeshFactory.box(n, Vector3(0.5, 16.0, 0.6), Vector3(px - 4.6 + float(i) * 4.6, 10.0, 13.4), _mud_dk(), Vector3.ZERO, "Groove")
		MeshFactory.box(n, Vector3(19.0, 1.6, 30.0), Vector3(px, 0.9, 0.0), _stone_dk(), Vector3.ZERO, "PylonFoot")
	# gate void and lintel
	MeshFactory.box(n, Vector3(19.0, 11.0, 5.0), Vector3(0, 5.5, 0.0), _dark(), Vector3.ZERO, "GateVoid")
	MeshFactory.box(n, Vector3(24.0, 2.2, 6.6), Vector3(0, 12.0, 0.2), _stone_lt(), Vector3.ZERO, "Lintel")
	# winged sun disc on the lintel face
	MeshFactory.cylinder(n, 1.1, 1.1, 0.7, Vector3(0, 12.0, 3.6), _gold(), Vector3(PI * 0.5, 0, 0), 14, "SunDisc")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(6.0, 1.2, 0.4), Vector3(sx * 4.0, 12.0, 3.6), _stone_lt(), Vector3(0, 0, sx * 0.14), "Wing")
	# the upright obelisk
	_upright_obelisk(n, 6.0, 20.0, 27.0)
	_upright_obelisk(n, -6.0, 20.0, 24.0)
	# its fallen twin, snapped in two
	MeshFactory.box(n, Vector3(2.8, 2.8, 17.0), Vector3(26.0, 1.6, 22.0), _stone_lt(), Vector3(0, 0.62, 0.04), "FallenObelisk")
	MeshFactory.box(n, Vector3(2.8, 2.8, 6.0), Vector3(36.0, 1.8, 28.6), _stone_lt(), Vector3(0, 0.7, 0.06), "FallenTip")
	MeshFactory.cylinder(n, 0.0, 1.6, 2.2, Vector3(24.4, 2.6, 20.4), _gold(), Vector3(0, 0.62, 0), 4, "FallenPyramidion")
	# drifted sand banked against the pylons
	MeshFactory.sphere(n, 1.0, Vector3(0, 0.4, 12.0), _sand(), Vector3(30.0, 3.4, 10.0), 12, "Leesand")

static func _upright_obelisk(parent: Node3D, x: float, z: float, hgt: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = 0.04
	parent.add_child(n)
	MeshFactory.box(n, Vector3(5.0, 1.2, 5.0), Vector3(0, 0.6, 0), _stone_dk(), Vector3.ZERO, "ObeliskBase")
	_taper(n, Vector3(0, 1.1, 0), 2.7, 2.7, hgt, 0.66, _stone_lt(), "Shaft")
	MeshFactory.cylinder(n, 0.0, 1.26, 1.9, Vector3(0, 1.1 + hgt + 0.9, 0), _gold(), Vector3(0, PI * 0.25, 0), 4, "Pyramidion")
	MeshFactory.box(n, Vector3(1.4, 4.6, 0.26), Vector3(0, 12.0, 0.80), _stone_dk(), Vector3.ZERO, "Cartouche")

# ============================================================== valley temple
static func _valley_temple(g: Node3D) -> void:
	var x := 790.0
	var z := -760.0
	var y := _hmax(x, z, 30.0) - 1.0
	var n := Node3D.new()
	n.name = "ValleyTemple"
	n.position = Vector3(x, y, z)
	n.rotation.y = 0.05
	g.add_child(n)
	MeshFactory.box(n, Vector3(46.0, 26.0, 34.0), Vector3(0, -12.0, 0), _stone_dk(), Vector3.ZERO, "Platform")
	MeshFactory.box(n, Vector3(40.0, 7.0, 28.0), Vector3(0, 4.0, 0), _stone(), Vector3.ZERO, "Walls")
	MeshFactory.box(n, Vector3(42.0, 0.9, 30.0), Vector3(0, 7.8, 0), _stone_lt(), Vector3.ZERO, "Cornice")
	for i in 4:
		var cx := -6.3 + float(i) * 4.2
		MeshFactory.cylinder(n, 1.15, 1.3, 6.4, Vector3(cx, 4.4, 15.0), _stone_lt(), Vector3.ZERO, 10, "Column")
		MeshFactory.cylinder(n, 1.6, 1.6, 0.5, Vector3(cx, 7.7, 15.0), _stone_dk(), Vector3.ZERO, 10, "Capital")
	MeshFactory.box(n, Vector3(7.0, 8.0, 3.0), Vector3(0, 4.0, 14.6), _dark(), Vector3.ZERO, "TempleDoor")
	for i in 4:
		MeshFactory.box(n, Vector3(8.0, 0.8, 1.2), Vector3(-14.0 + float(i) * 9.3, 8.4, 14.4), _stone_lt(), Vector3(0, 0.05, 0), "Ledge")

# ============================================================ causeway and road
static func _causeway(g: Node3D) -> void:
	_raised_road(g, 800.0, -780.0, 948.0, -1012.0, 13.0, _stone(), 10)

static func _raised_road(g: Node3D, ax: float, az: float, bx: float, bz: float, width: float, mat: Material, segs: int) -> void:
	var dx := bx - ax
	var dz := bz - az
	var yaw := atan2(dx, dz)
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var x0 := lerpf(ax, bx, t0)
		var z0 := lerpf(az, bz, t0)
		var x1 := lerpf(ax, bx, t1)
		var z1 := lerpf(az, bz, t1)
		var y0 := _h(x0, z0)
		var y1 := _h(x1, z1)
		var seg := sqrt((x1 - x0) * (x1 - x0) + (z1 - z0) * (z1 - z0))
		var mid := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
		var pitch := -atan2(y1 - y0, seg)
		_no_shadow(MeshFactory.box(g, Vector3(width, 3.4, seg + 0.8), mid + Vector3(0, 1.0, 0), mat, Vector3(pitch, yaw, 0), "Causeway"))
		for sx in [-1.0, 1.0]:
			var ox := cos(yaw) * float(sx) * width * 0.5
			var oz := -sin(yaw) * float(sx) * width * 0.5
			_no_shadow(MeshFactory.box(g, Vector3(0.8, 1.7, seg + 0.8), mid + Vector3(ox, 3.2, oz), _stone_dk(), Vector3(pitch, yaw, 0), "Parapet"))

static func _tracks(g: Node3D) -> void:
	_track(g, [Vector2(196.0, -170.0), Vector2(232.0, -226.0), Vector2(268.0, -300.0), Vector2(296.0, -392.0), Vector2(372.0, -470.0), Vector2(470.0, -640.0), Vector2(600.0, -830.0)], 7.0)
	_track(g, [Vector2(-176.0, 118.0), Vector2(-214.0, 146.0), Vector2(-256.0, 172.0), Vector2(-286.0, 190.0)], 5.0)
	_track(g, [Vector2(232.0, -226.0), Vector2(300.0, -206.0), Vector2(342.0, -164.0)], 5.0)

static func _track(g: Node3D, path: Array, width: float) -> void:
	var mat := Mats.ground_material(Color(0.505, 0.372, 0.212), 0.98, 0.35, "res://textures/sand_albedo.png")
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var dx := b.x - a.x
		var dz := b.y - a.y
		var seg := sqrt(dx * dx + dz * dz)
		var yaw := atan2(dx, dz)
		var ya := _h(a.x, a.y)
		var yb := _h(b.x, b.y)
		var mid := Vector3((a.x + b.x) * 0.5, (ya + yb) * 0.5 + 0.05, (a.y + b.y) * 0.5)
		var pitch := -atan2(yb - ya, seg)
		var mi := MeshFactory.box(g, Vector3(width, 0.09, seg + 1.2), mid, mat, Vector3(pitch, yaw, 0), "Track")
		_no_shadow(mi)

# ================================================================= dig camp
static func _dig_camp(g: Node3D) -> void:
	var base := _h(CAMP_X, CAMP_Z)
	var n := Node3D.new()
	n.name = "DigCamp"
	n.position = Vector3(CAMP_X, base, CAMP_Z)
	n.rotation.y = -0.5
	g.add_child(n)
	_tent(n, -14.0, 6.0, 7.0, 4.4, 10.0, 0.06)
	_tent(n, 2.0, 12.0, 5.4, 3.4, 7.6, -0.12)
	_tent(n, 16.0, 4.0, 6.2, 3.8, 8.4, 0.3)
	# excavation pit with a timber headframe and a spoil heap
	MeshFactory.box(n, Vector3(13.0, 3.0, 13.0), Vector3(0, -1.3, -14.0), _stone_dk(), Vector3.ZERO, "Pit")
	MeshFactory.box(n, Vector3(11.0, 0.3, 11.0), Vector3(0, -2.6, -14.0), _dark(), Vector3.ZERO, "PitVoid")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(0.35, 7.0, 0.35), Vector3(sx * 4.2, 3.5, -14.0), _wood(), Vector3.ZERO, "Frame")
	MeshFactory.box(n, Vector3(9.0, 0.35, 0.35), Vector3(0, 6.9, -14.0), _wood(), Vector3.ZERO, "FrameHead")
	MeshFactory.box(n, Vector3(0.25, 4.2, 0.25), Vector3(0, 4.6, -14.0), _metal(), Vector3.ZERO, "Hoist")
	MeshFactory.sphere(n, 1.0, Vector3(0.4, 1.0, -14.0), _drab(), Vector3(0.5, 0.65, 0.45), 8, "Bucket")
	MeshFactory.sphere(n, 1.0, Vector3(-9.0, 1.2, -18.0), _sand(), Vector3(7.0, 2.4, 6.0), 10, "Spoil")
	# crates, ladders, a surveyor's tripod
	for i in 4:
		MeshFactory.box(n, Vector3(1.4, 0.9, 1.0), Vector3(6.0 + float(i % 2) * 1.5, 0.45 + float(i / 2) * 0.9, -6.0 + float(i / 2) * 1.1), _wood(), Vector3(0, 0.2 * float(i), 0), "Crate")
	MeshFactory.box(n, Vector3(0.7, 6.0, 0.14), Vector3(-6.0, 3.0, -9.4), _wood(), Vector3(0.1, 0, 0), "Ladder")
	for i in 5:
		MeshFactory.box(n, Vector3(0.7, 0.1, 0.42), Vector3(-6.0, 1.0 + float(i) * 1.0, -9.4), _wood(), Vector3.ZERO, "Rung")
	for k in 3:
		var a := TAU * float(k) / 3.0
		MeshFactory.box(n, Vector3(0.08, 3.4, 0.08), Vector3(20.0 + cos(a) * 0.6, 1.7, -6.0 + sin(a) * 0.6), _metal(), Vector3(cos(a) * 0.16, 0, sin(a) * 0.16), "TripodLeg")
	MeshFactory.box(n, Vector3(0.9, 0.5, 0.7), Vector3(20.0, 3.5, -6.0), _metal(), Vector3.ZERO, "Theodolite")
	# a canvas flysheet and the camp lamp
	MeshFactory.box(n, Vector3(9.0, 0.12, 7.0), Vector3(9.0, 3.2, 10.0), _canvas_dk(), Vector3(0, 0.2, 0.05), "Fly")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(0.14, 3.2, 0.14), Vector3(9.0 + sx * 4.2, 1.6, 13.2), _wood(), Vector3.ZERO, "FlyPost")
	_lamp(n, Vector3(9.0, 2.8, 10.0), 2.2, 16.0, Color(1.0, 0.74, 0.42))
	MeshFactory.sphere(n, 0.16, Vector3(9.0, 2.85, 10.0), _warm(), Vector3.ONE, 8, "LampGlass")

static func _tent(parent: Node3D, x: float, z: float, w: float, h: float, d: float, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "Tent"
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = yaw
	parent.add_child(n)
	var ang := atan2(h, w * 0.5)
	var slope := (w * 0.5 + 0.35) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(slope, 0.16, d), Vector3(s * w * 0.25, h * 0.5, 0), _canvas(), Vector3(0, 0, -s * ang), "TentRoof")
	MeshFactory.box(n, Vector3(0.3, 0.18, d + 0.2), Vector3(0, h, 0), _canvas_dk(), Vector3.ZERO, "Ridge")
	var fz := d * 0.5 + 0.02
	MeshFactory.box(n, Vector3(w * 0.52, h * 0.72, 0.1), Vector3(0, h * 0.36, fz), _dark(), Vector3.ZERO, "TentDoor")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(0.1, 0.1, 1.4), Vector3(sx * w * 0.5, 0.05, fz), _wood(), Vector3.ZERO, "Peg")
	MeshFactory.box(n, Vector3(0.06, 1.6, 0.06), Vector3(w * 0.5, h * 0.55, fz - 0.6), _metal(), Vector3(0, 0, -0.5), "Pole")

# ==================================================================== hamlet
static func _hamlet(g: Node3D) -> void:
	var base := _hmin(HAMLET_X, HAMLET_Z, 48.0) - 0.05
	var n := Node3D.new()
	n.name = "OasisHamlet"
	n.position = Vector3(HAMLET_X, base, HAMLET_Z)
	n.rotation.y = 0.62
	g.add_child(n)
	# the pool: a water sheet at grade inside a mud bank
	MeshFactory.cylinder(n, 13.0, 13.0, 0.30, Vector3(4.0, -0.05, -6.0), Mats.water(), Vector3.ZERO, 24, "Pool")
	MeshFactory.torus(n, 12.8, 16.2, Vector3(4.0, 0.30, -6.0), _mud(), Vector3.ZERO, "PoolBank")
	for i in 9:
		var a := TAU * float(i) / 9.0 + 0.3
		MeshFactory.sphere(n, 1.0, Vector3(4.0 + cos(a) * 14.2, 0.40, -6.0 + sin(a) * 14.2), _mud(), Vector3(2.2, 0.70, 1.8), 8, "PoolEdge")
	# flat-roofed mudbrick houses, one with a dome
	var houses := [
		[-30.0, 6.0, 13.0, 5.4, 11.0, 0.05],
		[-30.0, 20.0, 11.0, 4.4, 9.0, -0.04],
		[-16.0, 22.0, 12.0, 6.2, 10.0, 0.03],
		[-40.0, 22.0, 9.0, 5.0, 8.0, 0.08],
		[24.0, 18.0, 12.0, 5.6, 10.0, 0.0],
		[26.0, 32.0, 10.0, 4.6, 8.0, -0.05],
		[-4.0, 34.0, 14.0, 6.0, 9.0, 0.04],
	]
	for row in houses:
		_mud_house(n, float(row[0]), float(row[1]), float(row[2]), float(row[3]), float(row[4]), float(row[5]), int(absf(float(row[0]))) % 2 == 0)
	_mosque(n, 12.0, 46.0)
	# courtyard wall with a gate gap
	for seg in [[Vector3(-46.0, 0.0, -2.0), Vector3(-46.0, 0.0, 34.0)], [Vector3(-46.0, 0.0, 34.0), Vector3(-8.0, 0.0, 34.0)], [Vector3(6.0, 0.0, 34.0), Vector3(40.0, 0.0, 34.0)], [Vector3(40.0, 0.0, 34.0), Vector3(40.0, 0.0, 4.0)]]:
		_mud_wall(n, seg[0], seg[1])
	# shadoof over the pool
	var sx := -9.0
	var sz := -18.0
	MeshFactory.box(n, Vector3(0.6, 5.4, 0.6), Vector3(sx, 2.7, sz), _wood(), Vector3(0, 0.2, 0.05), "ShadoofPost")
	MeshFactory.box(n, Vector3(0.28, 0.28, 8.0), Vector3(sx + 1.4, 5.2, sz + 3.0), _wood(), Vector3(0.22, 0.0, 0.0), "ShadoofBeam")
	MeshFactory.sphere(n, 0.5, Vector3(sx + 2.9, 3.4, sz + 6.4), _wood(), Vector3(1.0, 1.1, 1.0), 8, "ShadoofBasket")
	MeshFactory.sphere(n, 0.7, Vector3(sx + 0.2, 5.6, sz - 1.4), _mud_dk(), Vector3(1.0, 0.9, 1.0), 8, "ShadoofWeight")
	# palms around the water
	for spec in [[-18.0, -22.0, 13.0, 0.4], [-6.0, -26.0, 11.0, 1.9], [8.0, -30.0, 14.5, 3.1], [22.0, -16.0, 12.0, 4.4], [24.0, -2.0, 9.5, 5.2], [-24.0, -10.0, 10.5, 2.6], [-2.0, -30.0, 9.0, 0.9], [16.0, -30.0, 11.5, 4.0]]:
		_palm(n, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]))
	# goats' pen and a dung heap
	for i in 6:
		var a := TAU * float(i) / 6.0
		MeshFactory.box(n, Vector3(0.16, 1.1, 0.16), Vector3(34.0 + cos(a) * 5.0, 0.55, -14.0 + sin(a) * 5.0), _wood(), Vector3.ZERO, "PenPost")
	MeshFactory.sphere(n, 1.0, Vector3(36.0, 0.4, -18.0), _mud_dk(), Vector3(3.2, 1.0, 2.6), 8, "Dung")
	# drying laundry and one warm doorway
	_lamp(n, Vector3(-12.0, 2.4, 7.0), 1.4, 12.0, Color(1.0, 0.72, 0.40))

static func _mud_house(parent: Node3D, x: float, z: float, w: float, h: float, d: float, yaw: float, domed: bool) -> void:
	var n := Node3D.new()
	n.name = "MudHouse"
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = yaw
	parent.add_child(n)
	MeshFactory.box(n, Vector3(w + 0.5, 1.6, d + 0.5), Vector3(0, -0.5, 0), _mud_dk(), Vector3.ZERO, "Foot")
	MeshFactory.box(n, Vector3(w, h, d), Vector3(0, h * 0.5, 0), _mud(), Vector3.ZERO, "Body")
	# parapet
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(0.4, 0.7, d), Vector3(sx * w * 0.5, h + 0.35, 0), _mud(), Vector3.ZERO, "Parapet")
	for sz in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(w, 0.7, 0.4), Vector3(0, h + 0.35, sz * d * 0.5), _mud(), Vector3.ZERO, "Parapet")
	# protruding palm joists
	for i in 5:
		MeshFactory.box(n, Vector3(0.22, 0.22, d + 1.6), Vector3(-w * 0.36 + float(i) * (w * 0.18), h + 0.06, 0), _trunk(), Vector3.ZERO, "Joist")
	# door, window, shade awning
	var fz := d * 0.5 + 0.05
	MeshFactory.box(n, Vector3(1.3, 2.2, 0.16), Vector3(0, 1.1, fz), _dark(), Vector3.ZERO, "Door")
	MeshFactory.box(n, Vector3(0.9, 0.85, 0.14), Vector3(w * 0.28, h * 0.62, fz), _dark(), Vector3.ZERO, "Window")
	MeshFactory.box(n, Vector3(2.6, 0.16, 1.8), Vector3(0, 2.6, fz + 0.8), _canvas_dk(), Vector3(0.16, 0, 0), "Awning")
	# whitewash band and weathering
	MeshFactory.box(n, Vector3(w + 0.04, 0.35, d + 0.04), Vector3(0, h - 0.3, 0), _canvas_dk(), Vector3.ZERO, "Frieze")
	if domed:
		MeshFactory.cylinder(n, 2.0, 2.3, 1.4, Vector3(w * 0.22, h + 0.7, d * 0.18), _mud(), Vector3.ZERO, 12, "Drum")
		MeshFactory.sphere(n, 2.2, Vector3(w * 0.22, h + 1.4, d * 0.18), _mud_dk(), Vector3(1.0, 0.85, 1.0), 12, "Dome")

static func _mosque(parent: Node3D, x: float, z: float) -> void:
	var n := Node3D.new()
	n.name = "Mosque"
	n.position = Vector3(x, 0.0, z)
	parent.add_child(n)
	MeshFactory.box(n, Vector3(16.0, 7.0, 13.0), Vector3(0, 3.5, 0), _mud(), Vector3.ZERO, "Hall")
	MeshFactory.box(n, Vector3(16.4, 0.5, 13.4), Vector3(0, 7.2, 0), _mud_dk(), Vector3.ZERO, "Cornice")
	MeshFactory.cylinder(n, 6.6, 6.9, 1.6, Vector3(0, 8.1, 0), _mud(), Vector3.ZERO, 14, "Drum")
	MeshFactory.sphere(n, 7.0, Vector3(0, 8.6, 0), _canvas_dk(), Vector3(1.0, 0.72, 1.0), 14, "Dome")
	MeshFactory.cylinder(n, 0.1, 0.5, 1.4, Vector3(0, 13.9, 0), _gold(), Vector3.ZERO, 8, "Finial")
	MeshFactory.box(n, Vector3(3.0, 3.4, 0.3), Vector3(0, 2.0, 6.6), _dark(), Vector3.ZERO, "Door")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(1.3, 1.6, 0.2), Vector3(sx * 4.6, 4.6, 6.55), _dark(), Vector3.ZERO, "Window")
	# square minaret with a timber balcony and a warm lamp
	var tz := 10.0
	MeshFactory.box(n, Vector3(3.6, 19.0, 3.6), Vector3(-10.0, 9.5, tz), _mud(), Vector3.ZERO, "Minaret")
	MeshFactory.box(n, Vector3(4.0, 0.6, 4.0), Vector3(-10.0, 19.2, tz), _mud_dk(), Vector3.ZERO, "MinaretCap")
	MeshFactory.box(n, Vector3(5.4, 0.4, 5.4), Vector3(-10.0, 15.6, tz), _wood(), Vector3.ZERO, "Balcony")
	for i in 8:
		var a := TAU * float(i) / 8.0
		MeshFactory.box(n, Vector3(0.1, 0.9, 0.1), Vector3(-10.0 + cos(a) * 2.5, 15.0, tz + sin(a) * 2.5), _wood(), Vector3.ZERO, "Rail")
	MeshFactory.box(n, Vector3(1.5, 1.5, 1.5), Vector3(-10.0, 17.0, tz), _dark(), Vector3.ZERO, "BalconyVoid")
	MeshFactory.cylinder(n, 0.0, 2.9, 2.6, Vector3(-10.0, 20.8, tz), _mud_dk(), Vector3(0, PI * 0.25, 0), 4, "MinaretRoof")
	MeshFactory.sphere(n, 0.22, Vector3(-10.0, 22.4, tz), _gold(), Vector3.ONE, 8, "Crescent")

static func _mud_wall(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var dx := b.x - a.x
	var dz := b.z - a.z
	var ln := sqrt(dx * dx + dz * dz)
	var yaw := atan2(dx, dz)
	MeshFactory.box(parent, Vector3(0.7, 2.2, ln), Vector3((a.x + b.x) * 0.5, 1.1, (a.z + b.z) * 0.5), _mud_dk(), Vector3(0, yaw, 0), "Wall")
	MeshFactory.box(parent, Vector3(0.95, 0.22, ln), Vector3((a.x + b.x) * 0.5, 2.3, (a.z + b.z) * 0.5), _mud(), Vector3(0, yaw, 0), "WallCap")

# ==================================================================== palms
static func _palm(parent: Node3D, x: float, z: float, hgt: float, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "DatePalm"
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = yaw
	parent.add_child(n)
	var lean := 0.10 * sin(yaw * 1.7)
	MeshFactory.cylinder(n, 0.21, 0.40, hgt, Vector3(sin(lean) * hgt * 0.5, cos(lean) * hgt * 0.5, 0.0), _trunk(), Vector3(0, 0, -lean), 8, "Trunk")
	# ringed trunk segments
	for i in 5:
		var t := 0.16 + float(i) * 0.17
		MeshFactory.cylinder(n, 0.235, 0.255, 0.14, Vector3(sin(lean) * hgt * t, cos(lean) * hgt * t, 0.0), Mats.painted(Color(0.260, 0.205, 0.140), 0.96, 0.0), Vector3(0, 0, -lean), 8, "Ring")
	var top := Vector3(sin(lean) * hgt, cos(lean) * hgt, 0.0)
	for k in 7:
		var a := TAU * float(k) / 7.0 + 0.2
		var dir := Vector3(cos(a), 0.0, sin(a))
		MeshFactory.box(n, Vector3(0.30, 0.06, 3.6), top + dir * 1.15 + Vector3(0, 0.10, 0.0), _leaf(), Vector3(0.46, PI * 0.5 - a, 0), "Frond")
		MeshFactory.box(n, Vector3(0.20, 0.05, 2.3), top + dir * 2.10 + Vector3(0, -0.36, 0.0), _leaf(), Vector3(0.86, PI * 0.5 - a, 0), "FrondTip")
	for k in 2:
		var a2 := TAU * float(k) / 2.0 + 0.6
		MeshFactory.sphere(n, 0.30, top + Vector3(cos(a2) * 0.42, -0.30, sin(a2) * 0.42), Mats.painted(Color(0.330, 0.235, 0.100), 0.9, 0.0), Vector3(1.0, 1.4, 1.0), 8, "Dates")

# =========================================================== canvas hangars
static func _canvas_hangars(g: Node3D) -> void:
	_canvas_hangar(g, 216.0, -196.0, 0.10, 9.2, 34.0)
	_canvas_hangar(g, 304.0, -128.0, -0.16, 8.4, 30.0)

static func _canvas_hangar(g: Node3D, x: float, z: float, yaw: float, rad: float, length: float) -> void:
	var n := Node3D.new()
	n.name = "CanvasHangar"
	n.position = Vector3(x, _h(x, z), z)
	n.rotation.y = yaw
	g.add_child(n)
	var shell := CylinderMesh.new()
	shell.top_radius = 1.0
	shell.bottom_radius = 1.0
	shell.height = 1.0
	shell.radial_segments = 22
	shell.rings = 1
	shell.cap_top = true
	shell.cap_bottom = true
	MeshFactory.mesh(n, shell, _canvas(), Vector3(0, rad * 0.42, 0), Vector3(PI * 0.5, 0, 0), Vector3(rad, length, rad), "Shell")
	# rib hoops
	for i in 6:
		var tz := -0.40 * length + float(i) * (0.80 * length / 5.0)
		MeshFactory.torus(n, rad * 0.985, rad * 1.04, Vector3(0, rad * 0.42, tz), _canvas_dk(), Vector3(PI * 0.5, 0, 0), "Rib")
	# a faded pennant stripe down the crown
	MeshFactory.box(n, Vector3(0.9, 0.12, length * 0.94), Vector3(0, rad * 1.40, 0), Mats.painted(Color(0.560, 0.180, 0.130), 0.9, 0.0), Vector3.ZERO, "Stripe")
	# arched mouth, side flaps, guy stakes
	MeshFactory.box(n, Vector3(rad * 1.12, rad * 1.02, 0.5), Vector3(0, rad * 0.50, length * 0.5 + 0.15), _dark(), Vector3.ZERO, "Mouth")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(n, Vector3(0.3, rad * 1.15, 0.35), Vector3(sx * rad * 0.60, rad * 0.58, length * 0.5 + 0.32), _canvas_dk(), Vector3(0, 0, sx * 0.16), "Flap")
		for i in 3:
			var tz2 := -0.30 * length + float(i) * (0.30 * length)
			MeshFactory.box(n, Vector3(0.12, 1.1, 0.12), Vector3(sx * rad * 1.18, 0.5, tz2), _wood(), Vector3(0, 0, sx * 0.5), "Stake")
	# sandbagged skirt seals the canvas to the desert
	for i in 9:
		var bz := -0.42 * length + float(i) * (0.84 * length / 8.0)
		for sx in [-1.0, 1.0]:
			MeshFactory.box(n, Vector3(0.95, 0.3, 0.5), Vector3(sx * rad * 0.99, 0.16, bz), _canvas_dk(), Vector3(0, 0.06 * float(i), 0), "Bag")
			MeshFactory.box(n, Vector3(0.95, 0.3, 0.5), Vector3(sx * rad * 0.96, 0.46, bz + 0.1), _canvas_dk(), Vector3(0, -0.05 * float(i), 0), "Bag")
	# a warm lamp just inside the mouth
	_lamp(n, Vector3(0, 2.4, length * 0.30), 1.6, 18.0, Color(1.0, 0.74, 0.44))

# ============================================================== revetments
static func _revetments(g: Node3D) -> void:
	_revetment(g, 228.0, 62.0, 0.4, 7.6, 1181)
	_revetment(g, 240.0, -26.0, -0.5, 7.2, 2273)
	_revetment(g, -234.0, 44.0, 2.6, 7.6, 3319)
	_revetment(g, -226.0, -72.0, 3.1, 7.0, 4457)
	# camo net over the eastern pit
	var net := Mats.painted(Color(0.240, 0.250, 0.170), 0.98, 0.0)
	MeshFactory.box(g, Vector3(15.0, 0.12, 13.0), Vector3(228.0, 4.2, 62.0), net, Vector3(0.10, 0.4, 0.06), "CamoNet")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.16, 4.2, 0.16), Vector3(228.0 + sx * 7.0, 2.1, 62.0 + sz * 6.0), _wood(), Vector3.ZERO, "NetPost")

static func _revetment(g: Node3D, x: float, z: float, yaw: float, radius: float, seedv: int) -> void:
	var n := Node3D.new()
	n.name = "Revetment"
	n.position = Vector3(x, _h(x, z), z)
	n.rotation.y = yaw
	g.add_child(n)
	var bag := BoxMesh.new()
	bag.size = Vector3(0.88, 0.30, 0.46)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bag
	mm.instance_count = 132
	var rng := RandomNumberGenerator.new()
	rng.seed = seedv
	var count := 0
	for layer in 3:
		var rr := radius + float(layer) * 0.06
		var seg := 44
		for i in seg:
			if count >= 132:
				break
			var a := 0.30 + 2.55 * float(i) / float(seg - 1)
			var basis := Basis.looking_at(Vector3(-sin(a), 0.0, cos(a)), Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
			basis = basis * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
			var p := Vector3(cos(a) * rr, 0.42 + float(layer) * 0.30 + rng.randf_range(-0.015, 0.015), sin(a) * rr)
			mm.set_instance_transform(count, Transform3D(basis, p))
			var sh := rng.randf_range(0.84, 1.12)
			mm.set_instance_color(count, Color(0.375 * sh, 0.330 * sh, 0.248 * sh))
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
	n.add_child(mmi)
	# ammo niche and a couple of crates inside the crescent
	MeshFactory.box(n, Vector3(3.4, 1.6, 2.2), Vector3(-1.4, 0.8, -1.0), _mud_dk(), Vector3(0, 0.2, 0), "Niche")
	MeshFactory.box(n, Vector3(1.2, 0.8, 0.9), Vector3(2.0, 0.4, -0.6), _drab(), Vector3(0, -0.3, 0), "Crate")

# ================================================================ perimeter
static func _perimeter(g: Node3D) -> void:
	_fence(g, 202.0, -138.0, 202.0, 46.0, 1.5)
	_fence(g, 202.0, 62.0, 202.0, 128.0, 1.5)
	_fence(g, -204.0, -118.0, -204.0, 34.0, 1.5)
	_fence(g, -204.0, 50.0, -204.0, 128.0, 1.5)
	# gate posts and a striped barrier
	for sz in [46.0, 62.0]:
		MeshFactory.box(g, Vector3(0.6, 3.2, 0.6), Vector3(202.0, _h(202.0, sz) + 1.6, sz), _mud_dk(), Vector3.ZERO, "GatePost")
	MeshFactory.box(g, Vector3(0.4, 0.4, 16.0), Vector3(202.0, _h(202.0, 54.0) + 1.1, 54.0), Mats.painted(Color(0.700, 0.640, 0.520), 0.85, 0.0), Vector3.ZERO, "Barrier")
	for i in 4:
		MeshFactory.box(g, Vector3(0.42, 0.42, 1.4), Vector3(202.0, _h(202.0, 54.0) + 1.1, 46.8 + float(i) * 4.4), Mats.painted(Color(0.600, 0.170, 0.120), 0.85, 0.0), Vector3.ZERO, "BarrierStripe")
	# windsock at the apron corner
	_windsock(g, 188.0, 112.0)

static func _fence(g: Node3D, x0: float, z0: float, x1: float, z1: float, height: float) -> void:
	var dx := x1 - x0
	var dz := z1 - z0
	var ln := sqrt(dx * dx + dz * dz)
	if ln < 1.0:
		return
	var yaw := atan2(dx, dz)
	var posts := int(maxf(3.0, round(ln / 9.0))) + 1
	var post := BoxMesh.new()
	post.size = Vector3(0.12, 1.0, 0.12)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = post
	mm.instance_count = posts
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3(1.0, height, 1.0))
	for i in posts:
		var t := float(i) / float(posts - 1)
		var px: float = lerpf(x0, x1, t)
		var pz := lerpf(z0, z1, t)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(px, _h(px, pz) + height * 0.5, pz)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FencePosts"
	mmi.multimesh = mm
	mmi.material_override = _wood()
	g.add_child(mmi)
	# three strained wires, one box each
	for k in 3:
		var wy := _h((x0 + x1) * 0.5, (z0 + z1) * 0.5) + height * (0.44 + 0.24 * float(k))
		MeshFactory.box(g, Vector3(0.035, 0.035, ln), Vector3((x0 + x1) * 0.5, wy, (z0 + z1) * 0.5), _metal(), Vector3(0, yaw, 0), "Wire")

static func _windsock(g: Node3D, x: float, z: float) -> void:
	var y := _h(x, z)
	MeshFactory.cylinder(g, 0.09, 0.13, 5.6, Vector3(x, y + 2.8, z), _metal(), Vector3.ZERO, 8, "SockPole")
	MeshFactory.torus(g, 0.32, 0.40, Vector3(x, y + 5.4, z), _metal(), Vector3(PI * 0.5, 0, 0), "SockRing")
	MeshFactory.cylinder(g, 0.19, 0.34, 2.2, Vector3(x, y + 5.3, z + 1.5), Mats.painted(Color(0.800, 0.400, 0.170), 0.9, 0.0), Vector3(PI * 0.5, 0, 0), 10, "Sock")
	MeshFactory.cylinder(g, 0.23, 0.27, 0.5, Vector3(x, y + 5.28, z + 1.9), Mats.painted(Color(0.860, 0.840, 0.780), 0.9, 0.0), Vector3(PI * 0.5, 0, 0), 10, "SockBand")

# ================================================================ apron edge
static func _apron_edge(g: Node3D, th: Dictionary) -> void:
	var dl := float(th.get("daylight", 0.4))
	# fuel dump on the east apron edge
	var fy := _h(178.0, 42.0)
	MeshFactory.box(g, Vector3(12.0, 0.3, 9.0), Vector3(178.0, fy + 0.12, 42.0), _stone_dk(), Vector3.ZERO, "DrumPad")
	var drum := Mats.painted(Color(0.320, 0.300, 0.180), 0.72, 0.32)
	for i in 8:
		var dx := 174.5 + float(i % 4) * 1.5
		var dz := 38.5 + float(i / 4) * 1.8
		MeshFactory.cylinder(g, 0.34, 0.34, 0.95, Vector3(dx, fy + 0.62, dz), drum, Vector3.ZERO, 12, "Drum")
		MeshFactory.cylinder(g, 0.36, 0.36, 0.1, Vector3(dx, fy + 1.02, dz), _metal(), Vector3.ZERO, 12, "DrumRim")
	# jerrycan wall and crates
	for i in 6:
		MeshFactory.box(g, Vector3(0.36, 0.48, 0.18), Vector3(183.0 + float(i % 3) * 0.4, fy + 0.25 + float(i / 3) * 0.5, 47.0), _drab(), Vector3(0, 0.1 * float(i), 0), "Jerrycan")
	for i in 4:
		MeshFactory.box(g, Vector3(1.5, 0.9, 1.1), Vector3(180.0, fy + 0.46 + float(i / 2) * 0.92, 52.0 + float(i / 2) * 1.2), _wood(), Vector3(0, 0.14 * float(i), 0), "Crate")
	# palm-frond shade shelter (angarib) for the gun crew
	_shade(g, 186.0, 86.0)
	# canvas water bowser and a toolbox bench
	var by := _h(190.0, 20.0)
	MeshFactory.box(g, Vector3(1.7, 1.1, 3.4), Vector3(190.0, by + 1.0, 20.0), _canvas_dk(), Vector3(0, 0.3, 0), "Bowser")
	MeshFactory.box(g, Vector3(1.9, 0.14, 3.6), Vector3(190.0, by + 1.6, 20.0), _wood(), Vector3(0, 0.3, 0), "BowserLid")
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		MeshFactory.cylinder(g, 0.42, 0.42, 0.28, Vector3(190.0 + cos(0.3) * sxf * 0.9, by + 0.42, 20.0 - sin(0.3) * sxf * 0.9), _dark(), Vector3(0, 0, PI * 0.5), 10, "BowserWheel")
	# cordite boxes stacked by the wire
	for i in 5:
		MeshFactory.box(g, Vector3(0.9, 0.5, 0.6), Vector3(-176.0 - float(i % 3) * 0.95, _h(-176.0, 66.0) + 0.3 + float(i / 3) * 0.52, 66.0), _drab(), Vector3(0, 0.2 * float(i), 0), "AmmoBox")
	# three close date palms at the apron corner — strongest near cue
	for spec in [[196.0, 104.0, 13.0, 0.6], [186.0, 118.0, 11.0, 2.2], [-186.0, 112.0, 12.0, 4.1], [-172.0, -96.0, 10.0, 1.3]]:
		_palm(g, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]))
	# scrub and rock clumps along the sand fringe
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in 26:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(150.0, 380.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if absf(x) < 172.0 and absf(z) < 132.0:
			continue
		if absf(x) < 285.0 and z > 136.0 and z < 200.0:
			continue
		if i % 3 == 0:
			_scrub(g, x, z, rng.randf_range(0.8, 1.7))
		else:
			var s := rng.randf_range(0.7, 2.6)
			_no_shadow(MeshFactory.sphere(g, 1.0, Vector3(x, _h(x, z) + s * 0.2, z), _rock(), Vector3(s * 1.5, s * 0.7, s * 1.2), 7, "Boulder"))
	# a dead tamarisk or two for silhouette variety
	_dead_tree(g, 214.0, 108.0, 6.4)
	_dead_tree(g, -196.0, -116.0, 5.2)
	if dl < 0.9:
		_lamp(g, Vector3(178.0, fy + 2.6, 44.0), 1.8, 14.0, Color(1.0, 0.76, 0.45))
		MeshFactory.sphere(g, 0.14, Vector3(178.0, fy + 2.6, 44.0), _warm(), Vector3.ONE, 8, "DumpLamp")

static func _shade(g: Node3D, x: float, z: float) -> void:
	var y := _h(x, z)
	var n := Node3D.new()
	n.name = "Angarib"
	n.position = Vector3(x, y, z)
	n.rotation.y = 0.3
	g.add_child(n)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(n, 0.10, 0.14, 2.9, Vector3(sx * 2.4, 1.45, sz * 1.9), _trunk(), Vector3.ZERO, 6, "Post")
	MeshFactory.box(n, Vector3(6.2, 0.16, 4.8), Vector3(0, 2.95, 0), _leaf(), Vector3(0, 0, 0.04), "Thatch")
	MeshFactory.box(n, Vector3(6.6, 0.1, 1.4), Vector3(0, 2.72, 2.6), _leaf(), Vector3(-0.3, 0, 0.04), "Eave")
	MeshFactory.box(n, Vector3(5.4, 0.1, 2.6), Vector3(0, 0.05, 0.4), _canvas_dk(), Vector3.ZERO, "Mat")
	MeshFactory.box(n, Vector3(2.8, 0.9, 0.9), Vector3(0.4, 0.5, -2.6), _wood(), Vector3(0, 0.2, 0), "Bench")
	MeshFactory.cylinder(n, 0.12, 0.12, 0.4, Vector3(-2.2, 0.2, -2.2), _metal(), Vector3.ZERO, 8, "TeaPot")
	# a couple of water jars
	for i in 2:
		MeshFactory.cylinder(n, 0.30, 0.22, 0.7, Vector3(1.8 + float(i) * 0.8, 0.35, -1.6), Mats.painted(Color(0.520, 0.330, 0.220), 0.9, 0.0), Vector3(0, 0, 0.06), 8, "Jar")

static func _scrub(g: Node3D, x: float, z: float, s: float) -> void:
	var y := _h(x, z)
	var mat := Mats.painted(C_SCRUB, 0.98, 0.0)
	MeshFactory.sphere(g, 1.0, Vector3(x, y + 0.32 * s, z), mat, Vector3(0.95 * s, 0.5 * s, 0.85 * s), 7, "Scrub")
	MeshFactory.sphere(g, 1.0, Vector3(x + 0.55 * s, y + 0.26 * s, z - 0.35 * s), mat, Vector3(0.6 * s, 0.38 * s, 0.55 * s), 6, "Scrub")

static func _dead_tree(g: Node3D, x: float, z: float, hgt: float) -> void:
	var y := _h(x, z)
	var mat := Mats.painted(Color(0.205, 0.180, 0.140), 0.97, 0.0)
	MeshFactory.cylinder(g, 0.12, 0.30, hgt, Vector3(x, y + hgt * 0.5, z), mat, Vector3(0.05, 0, -0.04), 6, "DeadTrunk")
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.4
		MeshFactory.box(g, Vector3(0.13, 0.13, hgt * 0.62), Vector3(x + cos(a) * 1.1, y + hgt * 0.78, z + sin(a) * 1.1), mat, Vector3(0.9, PI * 0.5 - a, 0), "DeadBranch")

# ================================================================== convoy
static func _dunes(g: Node3D) -> void:
	var specs := [
		[40.0, 620.0, 640.0, 320.0, 27.0],
		[-560.0, 540.0, 480.0, 330.0, 24.0],
		[600.0, 620.0, 520.0, 360.0, 30.0],
		[-720.0, -60.0, 460.0, 400.0, 26.0],
		[720.0, -300.0, 380.0, 320.0, 20.0],
		[-380.0, -330.0, 300.0, 260.0, 16.0],
		[180.0, -430.0, 340.0, 230.0, 13.0],
		[-180.0, -400.0, 300.0, 220.0, 12.0],
		[300.0, 340.0, 180.0, 120.0, 7.0],
		[-360.0, 360.0, 200.0, 130.0, 8.0],
		[520.0, 240.0, 220.0, 140.0, 9.0],
	]
	for s in specs:
		var cx := float(s[0])
		var cz := float(s[1])
		var rx := float(s[2])
		var rz := float(s[3])
		var hh := float(s[4])
		if not _dune_ok(cx, cz, rx, rz, hh):
			continue
		var y := _h(cx, cz) - hh * 0.42
		var mi := MeshFactory.sphere(g, 1.0, Vector3(cx, y, cz), _sand(), Vector3(rx, hh, rz), 18, "Dune")
		_no_shadow(mi)
		# a second lobe breaks the ellipsoid read
		var mi2 := MeshFactory.sphere(g, 1.0, Vector3(cx + rx * 0.62, y - hh * 0.25, cz + rz * 0.30), _sand(), Vector3(rx * 0.55, hh * 0.72, rz * 0.62), 14, "DuneSpur")
		_no_shadow(mi2)

static func _dune_ok(cx: float, cz: float, rx: float, rz: float, hh: float) -> bool:
	var y0 := -hh * 0.42
	var probes := [
		Vector2(-165.0, -125.0), Vector2(165.0, -125.0), Vector2(-165.0, 125.0), Vector2(165.0, 125.0),
		Vector2(-260.0, 145.0), Vector2(260.0, 145.0), Vector2(-260.0, 192.0), Vector2(260.0, 192.0),
		Vector2(0.0, 0.0), Vector2(0.0, 168.0),
	]
	for p in probes:
		var pv: Vector2 = p
		var dx := (pv.x - cx) / rx
		var dz := (pv.y - cz) / rz
		var q := 1.0 - dx * dx - dz * dz
		if q <= 0.0:
			continue
		if y0 + hh * sqrt(q) > 0.25:
			return false
	return true

# =================================================================== convoy
static func _convoy(g: Node3D) -> void:
	_truck(g, 258.0, -252.0, 0.95, true)
	_truck(g, 276.0, -276.0, 0.92, false)
	_truck(g, 244.0, -230.0, 1.02, false)
	# dust boiling up behind the column
	for spec in [[236.0, -214.0, 15.0, 0.10], [252.0, -238.0, 12.0, 0.13], [268.0, -262.0, 9.0, 0.16], [286.0, -288.0, 7.0, 0.18]]:
		_dust(g, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]))
	# crew unloading by the lead truck
	MeshFactory.box(g, Vector3(1.1, 0.8, 0.8), Vector3(264.0, _h(264.0, -246.0) + 0.4, -246.0), _drab(), Vector3(0, 0.4, 0), "Pack")

static func _truck(g: Node3D, x: float, z: float, yaw: float, lit: bool) -> void:
	var n := Node3D.new()
	n.name = "Truck"
	n.position = Vector3(x, _h(x, z), z)
	n.rotation.y = yaw
	g.add_child(n)
	var body := _drab()
	MeshFactory.box(n, Vector3(2.3, 1.9, 2.2), Vector3(0, 1.5, -2.2), body, Vector3.ZERO, "Cab")
	MeshFactory.box(n, Vector3(2.4, 0.7, 1.9), Vector3(0, 2.7, -2.3), body, Vector3.ZERO, "CabTop")
	MeshFactory.box(n, Vector3(2.5, 2.5, 4.4), Vector3(0, 1.9, 1.2), body, Vector3.ZERO, "Bed")
	MeshFactory.box(n, Vector3(2.32, 0.8, 4.1), Vector3(0, 3.4, 1.2), _canvas_dk(), Vector3.ZERO, "Canvas")
	MeshFactory.box(n, Vector3(2.45, 0.16, 4.5), Vector3(0, 3.86, 1.2), _wood(), Vector3.ZERO, "BedRails")
	for sx in [-1.15, 1.15]:
		for sz in [-2.9, 0.3, 2.1]:
			MeshFactory.cylinder(n, 0.55, 0.55, 0.36, Vector3(sx, 0.55, sz), Mats.painted(Color(0.055, 0.052, 0.048), 0.9, 0.0), Vector3(0, 0, PI * 0.5), 12, "Wheel")
	MeshFactory.box(n, Vector3(2.36, 0.5, 0.2), Vector3(0, 0.85, -3.3), _metal(), Vector3.ZERO, "Bumper")
	MeshFactory.box(n, Vector3(0.5, 0.3, 0.12), Vector3(-0.7, 1.5, -3.34), _warm(), Vector3.ZERO, "Headlight")
	MeshFactory.box(n, Vector3(0.5, 0.3, 0.12), Vector3(0.7, 1.5, -3.34), _warm(), Vector3.ZERO, "Headlight")
	MeshFactory.box(n, Vector3(0.22, 0.18, 0.1), Vector3(-0.95, 1.5, 3.42), Mats.painted(Color(0.500, 0.100, 0.080), 0.6, 0.0), Vector3.ZERO, "TailLight")
	if lit:
		_lamp(n, Vector3(0, 1.3, -4.4), 2.4, 22.0, Color(1.0, 0.80, 0.50))

static func _dust(g: Node3D, x: float, z: float, s: float, alpha: float) -> void:
	var y := _h(x, z)
	MeshFactory.sphere(g, 1.0, Vector3(x, y + s * 0.55, z), _haze(alpha), Vector3(s * 1.30, s * 0.70, s * 1.10), 10, "Dust")
	MeshFactory.sphere(g, 1.0, Vector3(x + s * 0.55, y + s * 0.95, z - s * 0.35), _haze(alpha * 0.75), Vector3(s * 0.85, s * 0.55, s * 0.75), 10, "Dust")
