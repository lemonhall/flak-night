extends RefCounted
## MAP 09 — Pacific volcanic island at dusk.
##
## Reads as: a black basalt volcano with a glowing crater and a drifting ash
## plume standing on the sunset side of the field, a thatched village of stilt
## huts with a smoking fire and a canoe pier on pilings, a rusted landing craft
## beached on the north-east reef, coral heads and wet basalt boulders along a
## pale sand shore, and a dense palm / banyan fringe around the apron.
##
## Everything is procedural. This module only adds geometry on top of the shared
## airfield (terrain, apron, runway, hangars, emplacement, searchlights, the
## generic volcano landmark). Every free-standing prop is anchored with _gh(),
## a replica of EnvBuilder._terrain_mesh()'s water-theme height field, so
## nothing floats or sinks.
##
## Group nodes never tilt and sit at y = 0, so a local y is also a world y.

# --------------------------------------------------------------- constants

const SEA_Y := -0.55
## Same origin EnvBuilder._build_landmark() uses for the "volcano" landmark.
const VOLCANO := Vector3(900.0, -20.0, -1200.0)
## Azimuth of the village / pier bay (0 = +Z, PI/2 = +X).
const VILLAGE_AZ := 4.12
const WRECK_AZ := 0.62

# ================================================================== theme

static func patch() -> Dictionary:
	return {
		"name": "太平洋 · 熔岩黄昏",
		"sky_top": Color(0.045, 0.105, 0.235),
		"sky_horizon": Color(0.645, 0.300, 0.215),
		"star": 0.16,
		"cloud": 0.40,
		"sun_dir": Vector3(0.560, 0.145, -0.815).normalized(),
		"sun_color": Color(1.0, 0.565, 0.300),
		"sun_energy": 1.95,
		"fog_color": Color(0.315, 0.185, 0.150),
		"fog_density": 0.00026,
		"ambient": 1.30,
		"daylight": 0.52,
		"ground": Color(0.115, 0.170, 0.085),
		"ground_rough": 0.96,
		"ground_tex": "res://textures/jungle_albedo.png",
		"veg": "palms",
		"snow": false,
		"water": true,
		"searchlights": 2,
		"wall": Color(0.185, 0.195, 0.150),
		"roof": Color(0.150, 0.135, 0.110),
		"landmark": "volcano",
	}

# =============================================================== decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Map09Pacific"
	root.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	_sea_glitter(g, th)
	_offshore_islands(g)
	_volcano_detail(g, rng)
	_coral_shore(g, rng)
	_village(g, rng)
	_pier(g)
	_wreck(g)
	_jungle(g, rng)
	_apron_edge(g, th)

# ===================================================== terrain sampling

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

## Visible ground height (the shared terrain mesh sits 0.06 below y = 0).
static func _gh(x: float, z: float) -> float:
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

## Walk outward until the ground drops under the surf line.
static func _shore_pt(az: float) -> Vector3:
	var dx := sin(az)
	var dz := cos(az)
	var r := 296.0
	while r < 470.0:
		if _gh(dx * r, dz * r) < -1.25:
			break
		r += 2.0
	return Vector3(dx * r, 0.0, dz * r)

## Lowest ground inside a 7 m pad, so a hut never hangs off a slope.
static func _pad_h(x: float, z: float) -> float:
	var m := _gh(x, z)
	m = minf(m, _gh(x + 7.0, z))
	m = minf(m, _gh(x - 7.0, z))
	m = minf(m, _gh(x, z + 7.0))
	m = minf(m, _gh(x, z - 7.0))
	return m

## Highest flat patch in a sector: the village needs level, dry ground.
static func _find_site(az: float, r0: float, r1: float, spread: float) -> Vector3:
	var best := Vector3(sin(az) * r0, 0.0, cos(az) * r0)
	var best_h := -999.0
	var lanes := 7
	for ai in lanes:
		var off := -spread + spread * 2.0 * float(ai) / float(lanes - 1)
		var a := az + off
		var r := r0
		while r <= r1:
			var x := sin(a) * r
			var z := cos(a) * r
			var h := _pad_h(x, z)
			if h > best_h:
				best_h = h
				best = Vector3(x, 0.0, z)
			r += 4.0
	return best


# ============================================================ materials

static func _wood() -> StandardMaterial3D:
	return Mats.painted(Color(0.255, 0.180, 0.115), 0.93, 0.0)

static func _wood_lt() -> StandardMaterial3D:
	return Mats.painted(Color(0.395, 0.300, 0.195), 0.92, 0.0)

static func _thatch() -> StandardMaterial3D:
	return Mats.painted(Color(0.400, 0.315, 0.175), 0.97, 0.0)

static func _thatch_dk() -> StandardMaterial3D:
	return Mats.painted(Color(0.275, 0.208, 0.118), 0.98, 0.0)

static func _pandanus() -> StandardMaterial3D:
	return Mats.painted(Color(0.330, 0.298, 0.190), 0.96, 0.0)

static func _sand() -> StandardMaterial3D:
	return Mats.painted(Color(0.720, 0.660, 0.505), 0.96, 0.0)

static func _sand_dark() -> StandardMaterial3D:
	return Mats.painted(Color(0.520, 0.470, 0.360), 0.95, 0.0)

static func _sand_wet() -> StandardMaterial3D:
	return Mats.painted(Color(0.420, 0.382, 0.300), 0.55, 0.05)

static func _basalt() -> StandardMaterial3D:
	return Mats.painted(Color(0.090, 0.086, 0.082), 0.92, 0.02)

static func _rust() -> StandardMaterial3D:
	return Mats.painted(Color(0.290, 0.150, 0.085), 0.88, 0.25)

static func _rust_dark() -> StandardMaterial3D:
	return Mats.painted(Color(0.150, 0.090, 0.060), 0.92, 0.20)

static func _jungle_leaf() -> StandardMaterial3D:
	return Mats.painted(Color(0.070, 0.150, 0.070), 0.94, 0.0)

static func _jungle_dk() -> StandardMaterial3D:
	return Mats.painted(Color(0.040, 0.095, 0.048), 0.96, 0.0)

static func _palm_leaf() -> StandardMaterial3D:
	return Mats.painted(Color(0.085, 0.200, 0.085), 0.92, 0.0)

static func _foam() -> StandardMaterial3D:
	return MeshFactory.mat(Color(0.90, 0.92, 0.88), 0.0, 0.42, Color(1.0, 0.86, 0.70), 0.55)

static func _coral() -> StandardMaterial3D:
	return Mats.painted(Color(0.520, 0.320, 0.255), 0.90, 0.0)

static func _coral_pale() -> StandardMaterial3D:
	return Mats.painted(Color(0.700, 0.560, 0.470), 0.92, 0.0)

static func _dark_in() -> StandardMaterial3D:
	return MeshFactory.mat(Color(0.045, 0.042, 0.038), 0.0, 0.95)

# ============================================================== helpers

## Box stretched between two points (local space of `parent`).
static func _beam(parent: Node3D, a: Vector3, b: Vector3, w: float, material: Material, nm := "Beam") -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.01:
		return
	var yaw := atan2(d.x, d.z)
	var pitch := -asin(clampf(d.y / ln, -1.0, 1.0))
	MeshFactory.box(parent, Vector3(w, w, ln), (a + b) * 0.5, material, Vector3(pitch, yaw, 0.0), nm)

## Tapered cylinder stretched between two points (palm trunks, roots, posts).
static func _cyl_between(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, sides: int,
		material: Material, nm := "Seg") -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.01:
		return
	var pitch := acos(clampf(d.y / ln, -1.0, 1.0))
	var yaw := atan2(d.x, d.z)
	MeshFactory.cylinder(parent, r_b, r_a, ln, (a + b) * 0.5, material, Vector3(pitch, yaw, 0.0), sides, nm)

## Flat quad with a billboard additive material.
static func _halo(parent: Node3D, pos: Vector3, size: float, tint: Color, nm := "Halo") -> void:
	var tex: Texture2D = MeshFactory.tex("res://textures/flare.png")
	if tex == null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	MeshFactory.mesh(parent, q, MeshFactory.additive(tex, tint), pos, Vector3.ZERO, Vector3(1.0, 1.05, 1.0), nm)

## Ground height for props that stand on or beside the apron slab.
static func _apron_y(x: float, z: float) -> float:
	return maxf(_gh(x, z), 0.02)

## Trodden path between two world points, following the terrain.
static func _path(g: Node3D, a: Vector3, b: Vector3, width: float, material: Material, nm: String) -> void:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var seg := d.length()
	if seg < 0.5:
		return
	var steps := maxi(2, int(seg / 7.0))
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var p0 := Vector2(lerpf(a.x, b.x, t0), lerpf(a.z, b.z, t0))
		var p1 := Vector2(lerpf(a.x, b.x, t1), lerpf(a.z, b.z, t1))
		var h0 := _gh(p0.x, p0.y)
		var h1 := _gh(p1.x, p1.y)
		var l := (p1 - p0).length()
		var yaw := atan2(p1.x - p0.x, p1.y - p0.y)
		var pitch := -atan2(h1 - h0, maxf(l, 0.01))
		MeshFactory.box(g, Vector3(width, 0.10, l + 1.0),
			Vector3((p0.x + p1.x) * 0.5, (h0 + h1) * 0.5 + 0.07, (p0.y + p1.y) * 0.5),
			material, Vector3(pitch, yaw, 0.0), nm)

# ========================================================== sunset water

## Broken sun path glittering on the swell, leading the eye to the volcano.
static func _sea_glitter(g: Node3D, th: Dictionary) -> void:
	var sd: Vector3 = th["sun_dir"]
	var az := atan2(sd.x, sd.z)
	var sx := sin(az)
	var sz := cos(az)
	var px := sz
	var pz := -sx
	for i in 16:
		var t := float(i) / 15.0
		var r := lerpf(330.0, 860.0, t)
		var half_w := lerpf(2.4, 26.0, t * t)
		var len_m := lerpf(9.0, 46.0, t)
		var side := sin(float(i) * 2.41 + 0.7) * half_w * 1.5
		var jitter := sin(float(i) * 5.13) * 0.4
		var e := MeshFactory.mat(Color(1.0, 0.58, 0.30), 0.0, 0.25,
			Color(1.0, 0.52, 0.24), lerpf(0.55, 0.14, t))
		MeshFactory.box(g, Vector3(half_w, 0.02, len_m),
			Vector3(sx * r + px * side, SEA_Y + 0.05 + jitter * 0.01, sz * r + pz * side),
			e, Vector3(0.0, az, 0.0), "SunGlitter")

# ======================================================= far island chain

static func _offshore_islands(g: Node3D) -> void:
	_island(g, 5.52, 1480.0, 310.0, 54.0, 0.4)
	_island(g, 3.02, 1750.0, 235.0, 38.0, 1.1)
	_island(g, 0.98, 2060.0, 365.0, 64.0, 2.3)
	_island(g, 2.02, 2320.0, 210.0, 30.0, 1.7)

static func _island(g: Node3D, az: float, dist: float, radius: float, height: float, spin: float) -> void:
	var n := Node3D.new()
	n.name = "Island"
	n.position = Vector3(sin(az) * dist, 0.0, cos(az) * dist)
	n.rotation.y = az + spin
	g.add_child(n)
	var rock := MeshFactory.mat(Color(0.072, 0.092, 0.082), 0.0, 0.98)
	var jungle := MeshFactory.mat(Color(0.058, 0.112, 0.066), 0.0, 0.97)
	# pale shelf so the waterline reads at 1.5 km
	MeshFactory.sphere(n, 1.0, Vector3(0, -1.6, 0), _sand_dark(),
		Vector3(radius, 3.4, radius * 0.82), 12, "IsleShelf")
	MeshFactory.sphere(n, 1.0, Vector3(0, height * 0.16, 0), rock,
		Vector3(radius * 0.86, height, radius * 0.70), 12, "IsleRock")
	MeshFactory.sphere(n, 1.0, Vector3(-radius * 0.10, height * 0.44, 0), jungle,
		Vector3(radius * 0.64, height * 0.84, radius * 0.54), 10, "IsleJungle")
	MeshFactory.sphere(n, 1.0, Vector3(radius * 0.44, height * 0.16, radius * 0.12), jungle,
		Vector3(radius * 0.34, height * 0.58, radius * 0.32), 9, "IsleSpur")
	MeshFactory.sphere(n, 1.0, Vector3(-radius * 0.48, height * 0.10, -radius * 0.18), rock,
		Vector3(radius * 0.30, height * 0.44, radius * 0.28), 9, "IsleSpur")

# ========================================================= volcano detail

static func _volcano_detail(g: Node3D, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.name = "VolcanoDetail"
	n.position = VOLCANO
	g.add_child(n)
	var rock := MeshFactory.mat(Color(0.068, 0.074, 0.068), 0.0, 0.98)
	var jungle := MeshFactory.mat(Color(0.042, 0.088, 0.050), 0.0, 0.97)
	var lava := MeshFactory.mat(Color(1.0, 0.42, 0.12), 0.0, 0.55, Color(1.0, 0.30, 0.06), 7.0)
	var lava_dk := MeshFactory.mat(Color(0.55, 0.13, 0.04), 0.0, 0.85, Color(0.90, 0.16, 0.03), 2.0)

	# jungle skirt: the cone must not look like a bare survey model
	for i in 12:
		var a := TAU * float(i) / 12.0 + 0.17
		var r := rng.randf_range(430.0, 615.0)
		var h := rng.randf_range(10.0, 38.0)
		MeshFactory.sphere(n, 1.0, Vector3(sin(a) * r, h * 0.18, cos(a) * r), jungle,
			Vector3(rng.randf_range(95.0, 170.0), h, rng.randf_range(85.0, 145.0)), 9, "Skirt")

	# lava runs on the flank that faces the airfield
	for i in 4:
		var a := -1.25 + float(i) * 0.62 + rng.randf_range(-0.05, 0.05)
		var top := Vector3(sin(a) * 134.0, 299.0, cos(a) * 134.0)
		var mid_r := rng.randf_range(248.0, 330.0)
		var mid := Vector3(sin(a + 0.05) * mid_r, rng.randf_range(198.0, 236.0), cos(a + 0.05) * mid_r)
		var bot_r := rng.randf_range(415.0, 520.0)
		var bot := Vector3(sin(a + 0.10) * bot_r, rng.randf_range(58.0, 96.0), cos(a + 0.10) * bot_r)
		_beam(n, top, mid, rng.randf_range(12.0, 19.0), lava, "LavaRun")
		_beam(n, mid, bot, rng.randf_range(7.0, 11.0), lava_dk, "LavaRun")
		MeshFactory.sphere(n, 1.0, top, lava, Vector3(20.0, 6.0, 20.0), 8, "LavaLip")

	# crater bowl, stacked so the glow survives at 1.5 km
	MeshFactory.sphere(n, 1.0, Vector3(0, 315.0, 0), lava_dk,
		Vector3(152.0, 22.0, 152.0), 14, "CraterGlow")
	MeshFactory.sphere(n, 1.0, Vector3(0, 322.0, 0),
		MeshFactory.mat(Color(1.0, 0.55, 0.18), 0.0, 0.35, Color(1.0, 0.40, 0.10), 9.0),
		Vector3(84.0, 15.0, 84.0), 12, "CraterCore")
	_halo(n, Vector3(0, 338.0, 0), 330.0, Color(1.0, 0.42, 0.14, 0.24), "CraterHalo")
	_halo(n, Vector3(0, 336.0, 0), 620.0, Color(1.0, 0.34, 0.12, 0.10), "CraterHaze")

	# ash plume drifting downwind
	var ash := MeshFactory.mat(Color(0.115, 0.105, 0.100), 0.0, 1.0)
	var ash_warm := MeshFactory.mat(Color(0.235, 0.148, 0.108), 0.0, 1.0)
	for i in 7:
		var t := float(i) / 6.0
		var p := Vector3(70.0 + t * 330.0, 356.0 + t * 470.0, -46.0 + t * 128.0)
		p += Vector3(rng.randf_range(-26.0, 26.0), 0.0, rng.randf_range(-26.0, 26.0))
		var s := lerpf(46.0, 120.0, t)
		var m: StandardMaterial3D = ash_warm if i < 2 else ash
		MeshFactory.sphere(n, 1.0, p, m, Vector3(s, s * 0.72, s), 9, "Plume")

	# parasitic vent on the lower shoulder
	var vent := Node3D.new()
	vent.name = "Vent"
	vent.position = Vector3(548.0, 0.0, 196.0)
	n.add_child(vent)
	MeshFactory.cylinder(vent, 24.0, 210.0, 224.0, Vector3(0, 112.0, 0), rock, Vector3.ZERO, 12, "VentCone")
	MeshFactory.sphere(vent, 1.0, Vector3(0, 218.0, 0), lava_dk, Vector3(32.0, 8.0, 32.0), 10, "VentGlow")
	_beam(vent, Vector3(12.0, 208.0, 4.0), Vector3(46.0, 96.0, 26.0), 9.0, lava_dk, "VentLava")

# ========================================================= shore / coral

static func _coral_shore(g: Node3D, rng: RandomNumberGenerator) -> void:
	var azs := [0.30, 1.55, 2.15, 2.95, 3.55, 4.78, 5.30, 5.85]
	for i in azs.size():
		var az := float(azs[i])
		_rock_cluster(g, _shore_pt(az), az, 3, rng)
	_beach(g, VILLAGE_AZ - 0.26, rng)
	_coral_heads(g, 3.58, rng)
	_coral_heads(g, 5.16, rng)

static func _rock_cluster(g: Node3D, p: Vector3, az: float, count: int, rng: RandomNumberGenerator) -> void:
	var tx := cos(az)
	var tz := -sin(az)
	var ox := sin(az)
	var oz := cos(az)
	for k in count:
		var d := rng.randf_range(-15.0, 15.0)
		var push := rng.randf_range(-8.0, 5.0)
		var bx := p.x + tx * d + ox * push
		var bz := p.z + tz * d + oz * push
		var gy := _gh(bx, bz)
		var s := rng.randf_range(1.9, 4.7)
		MeshFactory.sphere(g, 1.0, Vector3(bx, gy + s * 0.36, bz), _basalt(),
			Vector3(s * rng.randf_range(1.1, 1.9), s * rng.randf_range(0.55, 0.95), s * rng.randf_range(0.9, 1.5)),
			7, "Basalt")
		if k < 2:
			MeshFactory.cylinder(g, s * 1.55, s * 1.55, 0.05, Vector3(bx, SEA_Y + 0.04, bz),
				_foam(), Vector3.ZERO, 12, "Surf")
			MeshFactory.sphere(g, 1.0, Vector3(bx, SEA_Y + 0.16, bz), _sand_wet(),
				Vector3(s * 1.45, 0.42, s * 1.25), 6, "WetSand")

static func _beach(g: Node3D, az: float, rng: RandomNumberGenerator) -> void:
	var p := _shore_pt(az)
	var n := Node3D.new()
	n.name = "Beach"
	n.position = p
	n.rotation.y = az
	g.add_child(n)
	MeshFactory.sphere(n, 1.0, Vector3(0, -1.3, -8.0), _sand_wet(), Vector3(56.0, 3.2, 30.0), 14, "SandWet")
	MeshFactory.sphere(n, 1.0, Vector3(0, 0.15, -18.0), _sand(), Vector3(50.0, 1.8, 24.0), 14, "SandDry")
	MeshFactory.box(n, Vector3(92.0, 0.05, 3.0), Vector3(0, SEA_Y + 0.07, 20.5), _foam(), Vector3.ZERO, "FoamLine")
	# driftwood at the tide line
	for i in 3:
		var lx := rng.randf_range(-30.0, 30.0)
		var lz := rng.randf_range(3.0, 13.0)
		var gy := maxf(_gh(p.x + sin(az) * lz + cos(az) * lx, p.z + cos(az) * lz - sin(az) * lx), SEA_Y - 0.10)
		MeshFactory.cylinder(n, 0.22, 0.30, rng.randf_range(3.4, 6.2),
			Vector3(lx, gy + 0.26, lz), _wood_lt(),
			Vector3(PI * 0.5, 0.0, rng.randf_range(-0.25, 0.25)), 7, "Driftwood")

static func _coral_heads(g: Node3D, az: float, rng: RandomNumberGenerator) -> void:
	var p := _shore_pt(az)
	for i in 7:
		var a := az + rng.randf_range(-0.16, 0.16)
		var r := rng.randf_range(-20.0, 46.0)
		var bx := p.x + sin(a) * r
		var bz := p.z + cos(a) * r
		var s := rng.randf_range(1.8, 4.2)
		var gy := _gh(bx, bz)
		if gy < SEA_Y - 0.45:
			continue
		MeshFactory.sphere(g, 1.0, Vector3(bx, gy + s * 0.10, bz), _coral(),
			Vector3(s, s * rng.randf_range(0.4, 0.8), s * 0.9), 8, "Coral")
		MeshFactory.sphere(g, 1.0, Vector3(bx + s * 0.4, gy + s * 0.18, bz - s * 0.2), _coral_pale(),
			Vector3(s * 0.5, s * 0.4, s * 0.45), 7, "Coral")

# =============================================================== village

static func _village(g: Node3D, rng: RandomNumberGenerator) -> void:
	var site := _find_site(VILLAGE_AZ, 238.0, 298.0, 0.12)
	var site_az := atan2(site.x, site.z)
	var n := Node3D.new()
	n.name = "Village"
	n.position = site
	n.rotation.y = site_az
	g.add_child(n)

	_hut(n, -10.0, -6.0, -0.35, 5.6, 4.6, 1.30)
	_hut(n, 8.0, -9.0, 0.55, 5.0, 4.2, 1.15)
	_hut(n, 13.0, 8.5, 1.35, 4.6, 4.0, 0.95)
	_long_house(n, -3.0, 14.0, 0.06)

	_fire_pit(n, 1.5, 2.0, rng)
	_drying_rack(n, -15.0, 6.5, 0.5)
	_coconut_pile(n, 6.0, 3.0, rng)
	_coconut_pile(n, -9.0, 5.5, rng)

	# carved posts guarding the path down to the water
	_tiki(n, -1.5, 22.0, 2.9)
	_tiki(n, 3.5, 23.4, 2.6)

	# track from the clearing to the pier
	var start := Vector3(site.x + sin(site_az) * 23.0, 0.0, site.z + cos(site_az) * 23.0)
	var shore := _shore_pt(VILLAGE_AZ)
	_path(g, start, shore, 3.4, _sand_dark(), "VillagePath")

static func _hut(parent: Node3D, lx: float, lz: float, yaw: float, w: float, d: float, deck_h: float) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := _gh(wp.x, wp.z)
	var h := Node3D.new()
	h.name = "Hut"
	h.position = Vector3(lx, gy + 0.05, lz)
	h.rotation.y = yaw
	parent.add_child(h)
	# over a low shore the stilts just grow, so a hut never floods
	var stilt := clampf(maxf(deck_h, (SEA_Y + 0.90) - gy), 0.40, 3.4)

	# stilts, then the plank deck they carry
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.cylinder(h, 0.10, 0.14, stilt, Vector3(sx * w * 0.44, stilt * 0.5, sz * d * 0.44),
				_wood(), Vector3.ZERO, 6, "Stilt")
	MeshFactory.box(h, Vector3(w + 0.8, 0.16, d + 0.8), Vector3(0, stilt, 0), _wood(), Vector3.ZERO, "Deck")

	# woven pandanus walls
	var wall_h := 2.45
	MeshFactory.box(h, Vector3(w, wall_h, d), Vector3(0, stilt + 0.08 + wall_h * 0.5, 0),
		_pandanus(), Vector3.ZERO, "Walls")
	MeshFactory.box(h, Vector3(w + 0.10, 0.28, d + 0.10), Vector3(0, stilt + 0.10, 0),
		_thatch_dk(), Vector3.ZERO, "Foot")

	# thatched roof: flared eave, cone, cap, finial
	var rr := maxf(w, d) * 0.86
	var eave_y := stilt + 0.08 + wall_h
	MeshFactory.cylinder(h, rr * 0.97, rr * 1.10, 0.36, Vector3(0, eave_y + 0.16, 0), _thatch_dk(),
		Vector3.ZERO, 8, "Eave")
	MeshFactory.cylinder(h, 0.0, rr, 2.45, Vector3(0, eave_y + 1.40, 0), _thatch(), Vector3.ZERO, 8, "Roof")
	MeshFactory.cylinder(h, 0.0, rr * 0.42, 1.15, Vector3(0, eave_y + 3.12, 0), _thatch(), Vector3.ZERO, 8, "RoofCap")
	MeshFactory.cylinder(h, 0.05, 0.09, 0.95, Vector3(0, eave_y + 3.60, 0), _wood(), Vector3.ZERO, 6, "Finial")

	# doorway and its lamp
	MeshFactory.box(h, Vector3(1.05, 1.95, 0.14), Vector3(0, stilt + 1.06, d * 0.5 + 0.03), _dark_in(),
		Vector3.ZERO, "Door")
	MeshFactory.box(h, Vector3(0.26, 0.30, 0.10), Vector3(0.86, stilt + 2.02, d * 0.5 + 0.08),
		Mats.warm_window(1.15), Vector3.ZERO, "Lamp")

	# ladder up the seaward face
	for sx in [-0.32, 0.32]:
		MeshFactory.box(h, Vector3(0.09, stilt + 0.55, 0.09), Vector3(sx, (stilt + 0.55) * 0.5, d * 0.5 + 0.72),
			_wood(), Vector3.ZERO, "LadderRail")
	for i in 4:
		MeshFactory.box(h, Vector3(0.86, 0.07, 0.10),
			Vector3(0.0, 0.22 + float(i) * (stilt + 0.10) * 0.32, d * 0.5 + 0.72), _wood_lt(),
			Vector3.ZERO, "Rung")

static func _long_house(parent: Node3D, lx: float, lz: float, yaw: float) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := _gh(wp.x, wp.z)
	var h := Node3D.new()
	h.name = "LongHouse"
	h.position = Vector3(lx, gy + 0.05, lz)
	h.rotation.y = yaw
	parent.add_child(h)
	var w := 15.0
	var d := 8.4
	var platform := clampf(maxf(0.85, (SEA_Y + 1.00) - gy), 0.85, 3.2)
	var wall_h := 2.9
	var rh := 2.55

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 0.0, 1.0]:
			MeshFactory.cylinder(h, 0.15, 0.19, platform + 0.15, Vector3(sx * w * 0.42, (platform + 0.15) * 0.5, sz * d * 0.42),
				_wood(), Vector3.ZERO, 6, "Post")
			MeshFactory.cylinder(h, 0.11, 0.15, wall_h + 0.9, Vector3(sx * w * 0.48, platform + (wall_h + 0.9) * 0.5, sz * d * 0.46),
				_wood(), Vector3.ZERO, 6, "WallPost")
	MeshFactory.box(h, Vector3(w + 1.8, 0.20, d + 1.8), Vector3(0, platform, 0), _wood(), Vector3.ZERO, "Deck")
	MeshFactory.box(h, Vector3(w, wall_h, d), Vector3(0, platform + 0.12 + wall_h * 0.5, 0),
		_pandanus(), Vector3.ZERO, "Walls")

	var ang := atan2(rh, d * 0.5)
	var slen := (d * 0.5 + 1.0) / cos(ang)
	for s in [-1.0, 1.0]:
		MeshFactory.box(h, Vector3(w + 2.0, 0.44, slen),
			Vector3(0, platform + 0.12 + wall_h + rh * 0.5, s * d * 0.25), _thatch(),
			Vector3(s * ang, 0.0, 0.0), "Thatch")
	MeshFactory.box(h, Vector3(w + 2.2, 0.30, 0.60), Vector3(0, platform + 0.12 + wall_h + rh + 0.10, 0),
		_thatch_dk(), Vector3.ZERO, "Ridge")
	# gable ends
	for s in [-1.0, 1.0]:
		MeshFactory.box(h, Vector3(0.30, rh * 0.9, d * 0.9), Vector3(s * w * 0.5, platform + 0.12 + wall_h + rh * 0.45, 0),
			_pandanus(), Vector3.ZERO, "Gable")
	# entry with a lit interior and carved tabs
	MeshFactory.box(h, Vector3(2.2, 2.3, 0.16), Vector3(0, platform + 1.30, d * 0.5 + 0.03), _dark_in(),
		Vector3.ZERO, "Doorway")
	MeshFactory.box(h, Vector3(1.5, 1.1, 0.10), Vector3(0, platform + 1.85, d * 0.5 + 0.10),
		Mats.warm_window(1.4), Vector3.ZERO, "Interior")
	for i in 4:
		MeshFactory.box(h, Vector3(0.22, 1.0, 0.16), Vector3(-3.6 + float(i) * 2.4, platform + 2.55, d * 0.5 + 0.16),
			_thatch_dk(), Vector3.ZERO, "Tab")

static func _fire_pit(parent: Node3D, lx: float, lz: float, rng: RandomNumberGenerator) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := maxf(_gh(wp.x, wp.z), SEA_Y + 0.12)
	var n := Node3D.new()
	n.name = "FirePit"
	n.position = Vector3(lx, gy, lz)
	parent.add_child(n)
	for i in 8:
		var a := TAU * float(i) / 8.0
		MeshFactory.sphere(n, 1.0, Vector3(cos(a) * 1.55, 0.20, sin(a) * 1.55), _basalt(),
			Vector3(rng.randf_range(0.42, 0.62), rng.randf_range(0.30, 0.42), rng.randf_range(0.42, 0.62)),
			7, "HearthStone")
	MeshFactory.cylinder(n, 1.25, 1.35, 0.12, Vector3(0, 0.10, 0), _sand_dark(), Vector3.ZERO, 12, "Ash")
	MeshFactory.sphere(n, 1.0, Vector3(0, 0.20, 0), MeshFactory.mat(Color(1.0, 0.32, 0.08), 0.0, 0.5,
		Color(1.0, 0.28, 0.05), 4.0), Vector3(1.05, 0.20, 1.05), 10, "Embers")
	for i in 3:
		var t := float(i) / 2.0
		MeshFactory.sphere(n, 1.0, Vector3(0.3 + t * 0.5, 2.2 + t * 2.6, 0.2 + t * 0.7),
			MeshFactory.mat(Color(0.16, 0.15, 0.145), 0.0, 1.0),
			Vector3(0.8 + t * 0.9, 1.1 + t * 1.0, 0.8 + t * 0.9), 8, "Smoke")
	# cooking tripod
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.4
		_beam(n, Vector3(cos(a) * 1.5, 0.2, sin(a) * 1.5), Vector3(0, 2.5, 0), 0.09, _wood(), "Tripod")
	MeshFactory.cylinder(n, 0.42, 0.30, 0.42, Vector3(0, 1.85, 0), _rust_dark(), Vector3.ZERO, 10, "Pot")
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.58, 0.26)
	fire.light_energy = 2.4
	fire.omni_range = 15.0
	fire.position = Vector3(0, 0.85, 0)
	fire.shadow_enabled = false
	n.add_child(fire)

static func _drying_rack(parent: Node3D, lx: float, lz: float, yaw: float) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := maxf(_gh(wp.x, wp.z), SEA_Y + 0.12)
	var n := Node3D.new()
	n.name = "DryingRack"
	n.position = Vector3(lx, gy, lz)
	n.rotation.y = yaw
	parent.add_child(n)
	for sx in [-2.6, 2.6]:
		MeshFactory.cylinder(n, 0.09, 0.11, 2.5, Vector3(sx, 1.25, 0), _wood(), Vector3.ZERO, 6, "Post")
	for i in 3:
		var y := 1.35 + float(i) * 0.5
		MeshFactory.box(n, Vector3(5.6, 0.07, 0.07), Vector3(0, y, 0), _wood_lt(), Vector3.ZERO, "Rail")
		for k in 6:
			var x := -2.4 + float(k) * 0.95
			MeshFactory.sphere(n, 1.0, Vector3(x, y - 0.24, 0.02),
				MeshFactory.mat(Color(0.62, 0.60, 0.55), 0.35, 0.55),
				Vector3(0.10, 0.24, 0.06), 6, "Fish")
	# smoke box under the rack
	MeshFactory.box(n, Vector3(1.5, 0.6, 1.0), Vector3(0, 0.30, 0.9), _wood_lt(), Vector3.ZERO, "SmokeBox")
	MeshFactory.sphere(n, 1.0, Vector3(0, 0.42, 0.9), MeshFactory.mat(Color(1.0, 0.34, 0.10), 0.0, 0.6,
		Color(1.0, 0.30, 0.06), 2.2), Vector3(0.62, 0.16, 0.42), 8, "Embers")

static func _coconut_pile(parent: Node3D, lx: float, lz: float, rng: RandomNumberGenerator) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := maxf(_gh(wp.x, wp.z), SEA_Y + 0.12)
	var husk := Mats.painted(Color(0.330, 0.260, 0.130), 0.95, 0.0)
	for i in 7:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.0, 1.1)
		MeshFactory.sphere(parent, 0.20, Vector3(lx + cos(a) * r, gy + 0.18 + rng.randf_range(0.0, 0.22), lz + sin(a) * r),
			husk, Vector3(1.0, 0.9, 1.0), 7, "Coconut")

static func _tiki(parent: Node3D, lx: float, lz: float, h: float) -> void:
	var wp := parent.to_global(Vector3(lx, 0.0, lz))
	var gy := maxf(_gh(wp.x, wp.z), SEA_Y + 0.12)
	var n := Node3D.new()
	n.name = "Tiki"
	n.position = Vector3(lx, gy, lz)
	n.rotation.y = 0.35 + lx * 0.02
	parent.add_child(n)
	MeshFactory.cylinder(n, 0.22, 0.30, h, Vector3(0, h * 0.5, 0), _thatch_dk(), Vector3.ZERO, 7, "Post")
	MeshFactory.box(n, Vector3(0.46, 0.62, 0.32), Vector3(0, h + 0.24, 0), _thatch_dk(), Vector3.ZERO, "Head")
	MeshFactory.box(n, Vector3(0.11, 0.11, 0.06), Vector3(-0.12, h + 0.34, 0.17),
		MeshFactory.mat(Color(0.90, 0.86, 0.72), 0.0, 0.6, Color(0.9, 0.85, 0.7), 0.6), Vector3.ZERO, "ShellEye")
	MeshFactory.box(n, Vector3(0.11, 0.11, 0.06), Vector3(0.12, h + 0.34, 0.17),
		MeshFactory.mat(Color(0.90, 0.86, 0.72), 0.0, 0.6, Color(0.9, 0.85, 0.7), 0.6), Vector3.ZERO, "ShellEye")
	MeshFactory.box(n, Vector3(0.26, 0.09, 0.07), Vector3(0, h + 0.04, 0.17), _dark_in(), Vector3.ZERO, "Mouth")

# ================================================================== pier

static func _pier(g: Node3D) -> void:
	var p := _shore_pt(VILLAGE_AZ)
	var n := Node3D.new()
	n.name = "Pier"
	n.position = p
	n.rotation.y = VILLAGE_AZ
	g.add_child(n)
	var deck_y := 1.15
	var half_w := 1.95

	# pilings drop to whatever the seabed is under each one
	for i in 5:
		var lz := -7.0 + float(i) * 7.4
		for sx in [-1.0, 1.0]:
			var lp := Vector3(sx * (half_w - 0.35), 0.0, lz)
			var wp := n.to_global(lp)
			var gy := _gh(wp.x, wp.z)
			var top := deck_y - 0.10
			var bot := minf(gy - 0.6, SEA_Y - 1.0)
			MeshFactory.cylinder(n, 0.17, 0.21, top - bot, Vector3(lp.x, (top + bot) * 0.5, lz),
				_wood(), Vector3.ZERO, 7, "Piling")

	# cross beams and planks
	for i in 5:
		var lz := -7.0 + float(i) * 7.4
		MeshFactory.box(n, Vector3(half_w * 2.0 + 0.5, 0.22, 0.24), Vector3(0, deck_y - 0.18, lz),
			_wood(), Vector3.ZERO, "Beam")
	for i in 19:
		var lz := -7.4 + float(i) * 1.62
		MeshFactory.box(n, Vector3(half_w * 2.0, 0.11, 1.42), Vector3(0, deck_y, lz),
			_wood_lt(), Vector3.ZERO, "Plank")

	# hand rails, seaward end open for mooring
	for sx in [-1.0, 1.0]:
		for i in 5:
			var lz := -7.0 + float(i) * 6.2
			MeshFactory.box(n, Vector3(0.10, 1.05, 0.10), Vector3(sx * half_w, deck_y + 0.52, lz),
				_wood(), Vector3.ZERO, "RailPost")
		MeshFactory.box(n, Vector3(0.09, 0.09, 25.0), Vector3(sx * half_w, deck_y + 1.02, 4.6),
			_wood_lt(), Vector3.ZERO, "Rail")

	# lantern at the head
	MeshFactory.cylinder(n, 0.10, 0.13, 3.2, Vector3(half_w + 0.4, deck_y + 1.6, 20.0), _wood(),
		Vector3.ZERO, 6, "LampPost")
	MeshFactory.box(n, Vector3(0.42, 0.42, 0.42), Vector3(half_w + 0.4, deck_y + 3.35, 20.0),
		MeshFactory.mat(Color(1.0, 0.78, 0.48), 0.0, 0.4, Color(1.0, 0.72, 0.38), 3.2), Vector3.ZERO, "Lantern")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.40)
	l.light_energy = 1.6
	l.omni_range = 12.0
	l.position = Vector3(half_w + 0.4, deck_y + 3.2, 20.0)
	l.shadow_enabled = false
	n.add_child(l)

	# cargo waiting on the deck
	MeshFactory.box(n, Vector3(1.1, 0.8, 0.9), Vector3(0.5, deck_y + 0.45, 3.0), _wood_lt(), Vector3(0, 0.2, 0), "Crate")
	MeshFactory.box(n, Vector3(0.9, 0.7, 0.8), Vector3(-0.3, deck_y + 0.42, 3.6), _wood_lt(), Vector3(0, -0.3, 0), "Crate")
	for i in 3:
		MeshFactory.sphere(n, 1.0, Vector3(-1.2, deck_y + 0.35, 8.0 + float(i) * 0.8),
			Mats.painted(Color(0.42, 0.36, 0.20), 0.9, 0.0), Vector3(0.38, 0.30, 0.38), 8, "Basket")

	_canoe(n, Vector3(5.6, SEA_Y + 0.34, 17.0), 0.20, -0.04)
	_beam(n, Vector3(0.0, deck_y + 0.9, 21.4), Vector3(4.9, SEA_Y + 0.62, 17.4), 0.06, _rust_dark(), "MooringLine")

## Outrigger canoe: hull, iako spars and the float.
static func _canoe(parent: Node3D, pos: Vector3, yaw: float, roll: float) -> void:
	var n := Node3D.new()
	n.name = "Canoe"
	n.position = pos
	n.rotation = Vector3(0.0, yaw, roll)
	parent.add_child(n)
	var hull_mat := Mats.painted(Color(0.290, 0.205, 0.130), 0.93, 0.0)
	MeshFactory.capsule(n, 0.46, 7.2, Vector3(0, 0.10, 0), hull_mat, Vector3(PI * 0.5, 0.0, 0.0), "Hull")
	MeshFactory.box(n, Vector3(1.04, 0.10, 6.2), Vector3(0, 0.22, 0), _wood_lt(), Vector3.ZERO, "Gunwale")
	for i in 3:
		MeshFactory.box(n, Vector3(0.92, 0.07, 0.26), Vector3(0, 0.30, -1.9 + float(i) * 1.9),
			_wood_lt(), Vector3.ZERO, "Thwart")
	for sz in [-1.5, 1.5]:
		MeshFactory.box(n, Vector3(2.9, 0.11, 0.11), Vector3(1.55, 0.34, sz), _wood_lt(), Vector3.ZERO, "Iako")
	MeshFactory.cylinder(n, 0.16, 0.16, 5.4, Vector3(3.0, 0.12, 0), hull_mat, Vector3(PI * 0.5, 0.0, 0.0), 8, "Float")
	MeshFactory.box(n, Vector3(0.10, 0.55, 0.10), Vector3(3.0, 0.32, -1.5), _wood_lt(), Vector3.ZERO, "FloatStrut")
	MeshFactory.box(n, Vector3(0.10, 0.55, 0.10), Vector3(3.0, 0.32, 1.5), _wood_lt(), Vector3.ZERO, "FloatStrut")
	# paddle lying across the thwarts
	MeshFactory.box(n, Vector3(0.09, 0.06, 2.6), Vector3(-0.2, 0.40, 0.4), _wood_lt(), Vector3(0, 0.5, 0), "Paddle")

# ================================================================= wreck

static func _wreck(g: Node3D) -> void:
	var p := _shore_pt(WRECK_AZ)
	var n := Node3D.new()
	n.name = "Wreck"
	n.position = p
	n.rotation.y = WRECK_AZ + 0.35
	g.add_child(n)

	MeshFactory.sphere(n, 1.0, Vector3(0, -1.3, -3.0), _sand_wet(), Vector3(21.0, 2.4, 17.0), 12, "WreckSand")
	MeshFactory.sphere(n, 1.0, Vector3(-2.0, 0.05, -6.0), _sand(), Vector3(16.0, 1.3, 12.0), 12, "WreckSand")

	var h := Node3D.new()
	h.name = "Hull"
	h.position = Vector3(0, 0.75, 0)
	h.rotation = Vector3(-0.09, 0.0, 0.26)
	n.add_child(h)
	var rust := _rust()
	var inner := _rust_dark()

	MeshFactory.box(h, Vector3(4.8, 2.5, 13.0), Vector3(0, 1.25, 0), rust, Vector3.ZERO, "HullSide")
	MeshFactory.box(h, Vector3(4.1, 1.3, 11.8), Vector3(0, 1.55, 0), inner, Vector3.ZERO, "Hold")
	# rib frames standing proud of the rotted plating
	for i in 6:
		var z := -5.4 + float(i) * 2.15
		MeshFactory.box(h, Vector3(5.05, 0.16, 0.30), Vector3(0, 2.42, z), rust, Vector3.ZERO, "Rib")
		MeshFactory.box(h, Vector3(0.20, 2.3, 0.26), Vector3(-2.45, 1.30, z), inner, Vector3.ZERO, "RibWeb")
		MeshFactory.box(h, Vector3(0.20, 2.3, 0.26), Vector3(2.45, 1.30, z), inner, Vector3.ZERO, "RibWeb")
	# bow ramp, dropped and half buried
	MeshFactory.box(h, Vector3(4.4, 0.28, 4.2), Vector3(0, 0.30, 8.1), rust, Vector3(0.42, 0.0, 0.0), "Ramp")
	MeshFactory.box(h, Vector3(0.22, 0.22, 4.0), Vector3(-2.0, 0.62, 7.9), inner, Vector3(0.42, 0.0, 0.0), "RampRail")
	MeshFactory.box(h, Vector3(0.22, 0.22, 4.0), Vector3(2.0, 0.62, 7.9), inner, Vector3(0.42, 0.0, 0.0), "RampRail")
	# stern ramp winch, gun tub and a leaning stack
	MeshFactory.cylinder(h, 0.55, 0.55, 0.90, Vector3(0, 1.05, -5.9), rust, Vector3(PI * 0.5, 0, 0), 10, "Winch")
	MeshFactory.cylinder(h, 1.30, 1.30, 0.85, Vector3(1.05, 2.75, 2.6), inner, Vector3.ZERO, 12, "GunTub")
	MeshFactory.cylinder(h, 0.10, 0.14, 1.5, Vector3(1.05, 2.9, 2.6), Mats.steel(), Vector3.ZERO, 6, "TubPost")
	MeshFactory.cylinder(h, 0.34, 0.30, 2.2, Vector3(-1.0, 2.9, -1.6), rust, Vector3(0.0, 0.0, 0.42), 10, "Stack")
	# rust holes / weed clumps at the waterline
	for i in 5:
		var z := -5.0 + float(i) * 2.6
		MeshFactory.sphere(h, 1.0, Vector3(-2.5 + float(i % 2) * 0.3, 0.35, z), Mats.painted(Color(0.075, 0.115, 0.070), 0.95, 0.0),
			Vector3(0.35, 0.30, 0.60), 6, "Weed")
	# surf breaking over the reef it grounded on
	MeshFactory.cylinder(n, 9.5, 9.5, 0.05, Vector3(1.0, SEA_Y + 0.04, 9.0), _foam(), Vector3.ZERO, 14, "Surf")
	MeshFactory.box(n, Vector3(22.0, 0.04, 2.6), Vector3(0, SEA_Y + 0.05, 12.5), _foam(), Vector3.ZERO, "Surf")

# ================================================================= jungle

static func _jungle(g: Node3D, rng: RandomNumberGenerator) -> void:
	# palms: village, beach and apron fringe
	for spec in [[-196.0, -96.0, 12.5, 0.4], [-212.0, -142.0, 10.8, 2.1], [-176.0, -158.0, 13.2, 4.0],
			[-238.0, -108.0, 11.4, 1.2], [-206.0, -178.0, 9.6, 5.2], [166.0, 92.0, 11.8, 0.9],
			[-168.0, 104.0, 10.4, 3.1], [158.0, -168.0, 12.6, 2.6]]:
		_palm(g, float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]))

	# two broad banyans give the palm line a second silhouette
	_banyan(g, -252.0, -46.0, 1.15)
	_banyan(g, 222.0, 214.0, 0.95)

	# undergrowth and banana clumps around the village and apron fringe
	for spec in [[-186.0, -132.0, 1.0], [-224.0, -78.0, 1.3], [-176.0, -92.0, 0.9],
			[-232.0, -164.0, 1.1], [158.0, 118.0, 0.95], [-160.0, 62.0, 1.0],
			[176.0, 62.0, 1.15], [190.0, -120.0, 1.2], [-204.0, 44.0, 0.9],
			[236.0, -184.0, 1.25]]:
		_bush(g, float(spec[0]), float(spec[1]), float(spec[2]), rng)

	for spec in [[-190.0, -110.0, 0.9], [-198.0, -120.0, 0.8], [-216.0, -128.0, 1.0],
			[-180.0, -140.0, 0.85], [172.0, 88.0, 0.95]]:
		_banana(g, float(spec[0]), float(spec[1]), float(spec[2]))

static func _palm(g: Node3D, x: float, z: float, h: float, yaw: float) -> void:
	var gy := maxf(_gh(x, z), SEA_Y + 0.05)
	var n := Node3D.new()
	n.name = "Palm"
	n.position = Vector3(x, gy, z)
	n.rotation.y = yaw
	g.add_child(n)
	var trunk := Mats.painted(Color(0.255, 0.205, 0.145), 0.95, 0.0)
	var leaf := _palm_leaf()
	var lean_x := 0.075
	var lean_z := 0.045
	var top := Vector3(lean_x * h, h, lean_z * h)

	# trunk in three tapering lengths, each segment thinner than the last
	for i in 3:
		var t0 := float(i) / 3.0
		var t1 := float(i + 1) / 3.0
		var r0 := lerpf(0.34, 0.19, t0)
		var r1 := lerpf(0.34, 0.19, t1)
		var p0 := Vector3(lean_x * h * t0, h * t0, lean_z * h * t0)
		var p1 := Vector3(lean_x * h * t1, h * t1, lean_z * h * t1)
		_cyl_between(n, p0, p1, r0, r1, 8, trunk, "Trunk")
	# dead frond skirt under the crown
	for k in 5:
		var a := TAU * float(k) / 5.0 + 0.4
		MeshFactory.box(n, Vector3(0.22, 0.04, 1.7),
			top + Vector3(cos(a) * 0.55, -0.55, sin(a) * 0.55),
			Mats.painted(Color(0.235, 0.185, 0.105), 0.97, 0.0),
			Vector3(1.15, PI * 0.5 - a, 0.0), "DeadFrond")
	# two tiers of live fronds
	for k in 8:
		var a := TAU * float(k) / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		MeshFactory.box(n, Vector3(0.28, 0.05, 3.5), top + dir * 1.05 + Vector3(0.0, 0.06, 0.0),
			leaf, Vector3(0.50, PI * 0.5 - a, 0.0), "Frond")
		MeshFactory.box(n, Vector3(0.18, 0.04, 2.2), top + dir * 2.05 + Vector3(0.0, -0.34, 0.0),
			leaf, Vector3(0.88, PI * 0.5 - a, 0.0), "Frond")
	for k in 3:
		var a2 := TAU * float(k) / 3.0
		MeshFactory.sphere(n, 0.17, top + Vector3(cos(a2) * 0.38, -0.26, sin(a2) * 0.38),
			Mats.painted(Color(0.315, 0.250, 0.105), 0.9, 0.0), Vector3.ONE, 7, "Coconut")

static func _banyan(g: Node3D, x: float, z: float, s: float) -> void:
	var gy := maxf(_gh(x, z), SEA_Y + 0.05)
	var n := Node3D.new()
	n.name = "Banyan"
	n.position = Vector3(x, gy, z)
	n.rotation.y = 1.1
	g.add_child(n)
	var bark := Mats.painted(Color(0.235, 0.205, 0.170), 0.96, 0.0)
	var leaf := Mats.painted(Color(0.060, 0.135, 0.062), 0.94, 0.0)
	MeshFactory.cylinder(n, 0.9 * s, 1.5 * s, 6.0 * s, Vector3(0, 3.0 * s, 0), bark, Vector3.ZERO, 9, "Trunk")
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.3
		_beam(n, Vector3(cos(a) * 0.7 * s, 2.4 * s, sin(a) * 0.7 * s),
			Vector3(cos(a) * 4.2 * s, 0.0, sin(a) * 4.2 * s), 0.42 * s, bark, "Buttress")
	MeshFactory.sphere(n, 1.0, Vector3(0, 7.4 * s, 0), leaf, Vector3(7.4 * s, 3.0 * s, 6.8 * s), 9, "Crown")
	MeshFactory.sphere(n, 1.0, Vector3(4.0 * s, 6.4 * s, 1.4 * s), leaf, Vector3(4.4 * s, 2.1 * s, 4.0 * s), 8, "Crown")
	MeshFactory.sphere(n, 1.0, Vector3(-3.6 * s, 6.6 * s, -1.8 * s), leaf, Vector3(4.0 * s, 2.0 * s, 3.6 * s), 8, "Crown")
	# aerial roots hanging from the outer crown
	for k in 5:
		var a := TAU * float(k) / 5.0 + 0.9
		var r := 3.6 * s
		MeshFactory.cylinder(n, 0.06, 0.10, 3.4 * s, Vector3(cos(a) * r, 4.6 * s, sin(a) * r),
			bark, Vector3.ZERO, 5, "AerialRoot")

static func _bush(g: Node3D, x: float, z: float, s: float, rng: RandomNumberGenerator) -> void:
	var gy := maxf(_gh(x, z), SEA_Y + 0.05)
	var n := Node3D.new()
	n.name = "Bush"
	n.position = Vector3(x, gy, z)
	n.rotation.y = rng.randf_range(0.0, TAU)
	g.add_child(n)
	var leaf := _jungle_leaf()
	var leaf_dk := _jungle_dk()
	MeshFactory.sphere(n, 1.0, Vector3(0, 0.62 * s, 0), leaf, Vector3(1.85 * s, 0.95 * s, 1.65 * s), 8, "Clump")
	MeshFactory.sphere(n, 1.0, Vector3(0.9 * s, 0.45 * s, 0.6 * s), leaf_dk, Vector3(1.15 * s, 0.70 * s, 1.0 * s), 7, "Clump")
	MeshFactory.sphere(n, 1.0, Vector3(-0.8 * s, 0.40 * s, -0.7 * s), leaf_dk, Vector3(1.0 * s, 0.60 * s, 0.95 * s), 7, "Clump")
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.6
		MeshFactory.box(n, Vector3(0.10 * s, 0.06 * s, 1.7 * s),
			Vector3(cos(a) * 1.1 * s, 0.85 * s, sin(a) * 1.1 * s), leaf,
			Vector3(0.75, PI * 0.5 - a, 0.0), "Fern")

static func _banana(g: Node3D, x: float, z: float, s: float) -> void:
	var gy := maxf(_gh(x, z), SEA_Y + 0.05)
	var n := Node3D.new()
	n.name = "Banana"
	n.position = Vector3(x, gy, z)
	n.rotation.y = 0.9
	g.add_child(n)
	var stem := Mats.painted(Color(0.280, 0.300, 0.150), 0.90, 0.0)
	var leaf := Mats.painted(Color(0.115, 0.245, 0.095), 0.92, 0.0)
	MeshFactory.cylinder(n, 0.10 * s, 0.20 * s, 2.1 * s, Vector3(0, 1.05 * s, 0), stem, Vector3.ZERO, 6, "Stem")
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.35
		var dir := Vector3(cos(a), 0.0, sin(a))
		MeshFactory.box(n, Vector3(0.55 * s, 0.05 * s, 1.9 * s),
			Vector3(dir.x * 0.85 * s, 2.15 * s - 0.18 * s * float(k % 2), dir.z * 0.85 * s),
			leaf, Vector3(0.55, PI * 0.5 - a, 0.0), "Leaf")
		MeshFactory.box(n, Vector3(0.34 * s, 0.04 * s, 1.1 * s),
			Vector3(dir.x * 1.6 * s, 1.95 * s - 0.30 * s * float(k % 2), dir.z * 1.6 * s),
			leaf, Vector3(0.95, PI * 0.5 - a, 0.0), "Leaf")

# ============================================================ apron fringe

static func _apron_edge(g: Node3D, th: Dictionary) -> void:
	var dl := float(th.get("daylight", 0.6))

	# east fringe: salvage yard under a palm-thatch lean-to
	var ey := _apron_y(160.0, 88.0)
	var n := Node3D.new()
	n.name = "SalvageYard"
	n.position = Vector3(160.0, ey, 88.0)
	n.rotation.y = -0.35
	g.add_child(n)
	for sx in [-2.8, 2.8]:
		for sz in [-2.6, 2.6]:
			MeshFactory.cylinder(n, 0.11, 0.14, 2.9, Vector3(sx, 1.45, sz), _wood(), Vector3.ZERO, 6, "LeanToPost")
	MeshFactory.box(n, Vector3(6.6, 0.16, 6.4), Vector3(0, 2.95, 0), _thatch(), Vector3(0.04, 0.0, 0.05), "LeanToThatch")
	MeshFactory.box(n, Vector3(1.5, 0.7, 0.35), Vector3(-1.4, 0.42, 1.9), _wood_lt(), Vector3(0, 0.2, 0), "Bench")
	# drums, crates, palm logs, a rope coil
	var drum := Mats.painted(Color(0.300, 0.310, 0.190), 0.72, 0.32)
	for i in 5:
		MeshFactory.cylinder(n, 0.32, 0.32, 0.92, Vector3(3.9 + float(i % 3) * 0.05, 0.46 + float(i / 3) * 0.92, -2.0 + float(i % 3) * 0.76),
			drum, Vector3.ZERO, 10, "Drum")
	for i in 4:
		MeshFactory.box(n, Vector3(1.15, 0.78, 0.88), Vector3(-3.9 - float(i % 2) * 1.25, 0.40 + float(i / 2) * 0.80, 0.4),
			_wood_lt(), Vector3(0, 0.16 * float(i), 0), "Crate")
	for i in 3:
		MeshFactory.cylinder(n, 0.34, 0.36, 3.6, Vector3(-0.4, 0.34 + float(i) * 0.62, -3.6),
			_wood(), Vector3(0.0, 0.10 * float(i), PI * 0.5), 8, "PalmLog")
	MeshFactory.torus(n, 0.34, 0.52, Vector3(2.2, 0.10, 2.6), Mats.painted(Color(0.330, 0.300, 0.220), 0.95, 0.0),
		Vector3(PI * 0.5, 0.0, 0.0), "RopeCoil")

	# west fringe: ammunition and cable reels
	var wy := _apron_y(-158.0, 74.0)
	var w := Node3D.new()
	w.name = "WestYard"
	w.position = Vector3(-158.0, wy, 74.0)
	w.rotation.y = 0.42
	g.add_child(w)
	for i in 5:
		MeshFactory.box(w, Vector3(1.2, 0.70, 0.80), Vector3(float(i % 3) * 1.3, 0.36 + float(i / 3) * 0.72, float(i % 2) * 0.9),
			_wood_lt(), Vector3(0, 0.12 * float(i), 0), "AmmoBox")
	for i in 2:
		var cx := float(i) * 2.4
		MeshFactory.cylinder(w, 0.92, 0.92, 0.55, Vector3(-1.4 + cx, 0.48, -2.4), _wood(), Vector3(0, 0, PI * 0.5), 12, "CableReel")
		MeshFactory.cylinder(w, 0.32, 0.32, 0.62, Vector3(-1.4 + cx, 0.48, -2.4), _rust_dark(), Vector3(0, 0, PI * 0.5), 8, "CableHub")
	MeshFactory.box(w, Vector3(3.2, 0.14, 2.0), Vector3(1.0, 0.95, 1.6), Mats.canvas(), Vector3(0.10, 0.2, 0), "Tarp")
	for sx in [-1.4, 1.4]:
		MeshFactory.cylinder(w, 0.08, 0.10, 1.0, Vector3(1.0 + sx, 0.45, 1.6), _wood(), Vector3.ZERO, 6, "TarpPost")
	if dl < 0.95:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.76, 0.46)
		lamp.light_energy = 1.5
		lamp.omni_range = 11.0
		lamp.position = Vector3(1.0, 2.4, 1.6)
		lamp.shadow_enabled = false
		w.add_child(lamp)

	# a stack of coconut husks and a machete stump on the apron lip
	var cy := _apron_y(152.0, 40.0)
	for i in 6:
		MeshFactory.sphere(g, 0.24, Vector3(152.0 + float(i % 3) * 0.42, cy + 0.20 + float(i / 3) * 0.30, 40.0 + float(i % 2) * 0.36),
			Mats.painted(Color(0.340, 0.270, 0.140), 0.95, 0.0), Vector3(1.0, 0.85, 1.0), 7, "Husk")
	MeshFactory.cylinder(g, 0.38, 0.44, 0.80, Vector3(153.6, cy + 0.40, 44.0), _wood(), Vector3.ZERO, 8, "Stump")
	MeshFactory.box(g, Vector3(0.06, 0.05, 0.62), Vector3(153.6, cy + 0.82, 44.1), Mats.steel(), Vector3(0.0, 0.7, 0.0), "Machete")

	_windsock(g, 174.0, 120.0)

	# two torches lighting the track that leaves the apron for the village
	for spec in [[-152.0, 112.0], [-163.0, 96.0]]:
		var tx := float(spec[0])
		var tz := float(spec[1])
		var ty := _apron_y(tx, tz)
		MeshFactory.cylinder(g, 0.09, 0.12, 2.7, Vector3(tx, ty + 1.35, tz), _wood(), Vector3.ZERO, 6, "TorchPost")
		MeshFactory.sphere(g, 1.0, Vector3(tx, ty + 2.85, tz), MeshFactory.mat(Color(1.0, 0.52, 0.16), 0.0, 0.5,
			Color(1.0, 0.45, 0.12), 3.4), Vector3(0.26, 0.42, 0.26), 8, "TorchFlame")

static func _windsock(g: Node3D, x: float, z: float) -> void:
	var y := _apron_y(x, z)
	var pole := Mats.painted(Color(0.780, 0.760, 0.700), 0.85, 0.08)
	MeshFactory.cylinder(g, 0.10, 0.14, 5.6, Vector3(x, y + 2.8, z), pole, Vector3.ZERO, 8, "SockPole")
	MeshFactory.torus(g, 0.34, 0.44, Vector3(x, y + 5.4, z), pole, Vector3(PI * 0.5, 0.0, 0.0), "SockRing")
	MeshFactory.box(g, Vector3(0.06, 0.06, 0.5), Vector3(x, y + 5.4, z + 0.25), _dark_in(), Vector3.ZERO, "SockArm")
	MeshFactory.cylinder(g, 0.20, 0.38, 2.3, Vector3(x, y + 5.28, z + 1.60),
		Mats.painted(Color(0.780, 0.360, 0.160), 0.92, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 10, "Sock")
	MeshFactory.cylinder(g, 0.24, 0.30, 0.52, Vector3(x, y + 5.26, z + 2.05),
		Mats.painted(Color(0.870, 0.860, 0.820), 0.92, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 10, "SockBand")
