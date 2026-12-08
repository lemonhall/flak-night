extends RefCounted
## MAP 07 — 寒夜雷达站 / Cold Night Radar Station.
##
## A steppe airfield at the coldest hour of the night. The horizon belongs to an
## early-warning radar station: a 34 m four-leg lattice tower carrying a 9.8 m
## parabolic dish, red obstruction beacons, a turning pedestal, a control cabin
## with two lit windows, a generator shed with its exhaust stack, a short mast
## with a second dish, and a wire compound cut out of the birch scrub. A ploughed
## track runs in from the apron through the west gate, marked with striped snow
## poles, so the eye can follow the road out to the tower.
##
## Closer in: three log bunkers dug into birch pockets along the western treeline,
## a zig-zag snow trench system with duckboards, spoil berms and sandbag nests, a
## wire perimeter with snow-capped posts, a birch grove along the apron edge,
## Czech hedgehogs outside the wire, a timber watchtower at the south-west
## corner, and working clutter at both apron ends.
##
## Far out: a dark spruce treeline standing on the horizon and a low snow ridge
## behind it, all of it rimmed by a high cold moon.
##
## Everything is procedural; only the shared textures are reused. Every prop is
## anchored with ground_h(), a replica of the height field the shared terrain
## mesh is built from, so nothing floats above or sinks into the snow.

# ---------------------------------------------------------------- placement
## The station sits just west of the runway centre line, 544 m out, so a gunner
## facing the runway sees it in the left of frame without it crossing the
## approach.
const STATION := Vector3(-195.0, 0.0, 508.0)
const STATION_CLEAR := 62.0

# ------------------------------------------------------------------ palette
const C_STEEL := Color(0.250, 0.262, 0.272)
const C_STEEL_DK := Color(0.118, 0.125, 0.132)
const C_DISH := Color(0.470, 0.500, 0.520)
const C_DISH_DK := Color(0.180, 0.192, 0.200)
const C_LOG := Color(0.150, 0.122, 0.094)
const C_EARTH := Color(0.128, 0.122, 0.108)
const C_SPOIL := Color(0.190, 0.182, 0.163)
const C_TIMBER := Color(0.205, 0.172, 0.132)
const C_TIMBER_DK := Color(0.120, 0.100, 0.078)
const C_BIRCH := Color(0.560, 0.560, 0.520)
const C_BARK := Color(0.085, 0.082, 0.078)
const C_BRANCH := Color(0.135, 0.132, 0.128)
const C_RUST := Color(0.255, 0.152, 0.085)
const C_DRUM := Color(0.220, 0.235, 0.198)
const C_CRATE := Color(0.245, 0.258, 0.180)
const C_DARK := Color(0.040, 0.042, 0.045)
const C_BAG := Color(0.300, 0.282, 0.226)
const C_ROAD := Color(0.400, 0.432, 0.478)
const C_RUT := Color(0.238, 0.256, 0.288)
const C_BEACON := Color(1.0, 0.130, 0.080)

# ================================================================ theme patch
static func patch() -> Dictionary:
	return {
		"name": "寒夜雷达站",
		"sky_top": Color(0.0018, 0.0042, 0.0115),
		"sky_horizon": Color(0.019, 0.030, 0.052),
		"star": 1.0,
		"cloud": 0.22,
		"sun_dir": Vector3(0.235, 0.470, -0.850),
		"sun_color": Color(0.580, 0.710, 1.0),
		"sun_energy": 1.12,
		"fog_color": Color(0.026, 0.040, 0.064),
		"fog_density": 0.00022,
		"ambient": 0.95,
		"daylight": 0.0,
		"ground": Color(0.600, 0.660, 0.730),
		"ground_rough": 0.93,
		"veg": "birch",
		"snow": true,
		"water": false,
		"searchlights": 3,
		"wall": Color(0.118, 0.125, 0.132),
		"roof": Color(0.082, 0.088, 0.096),
		"landmark": "none",
	}

# ==================================================================== decorate
static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707

	var daylight := clampf(float(th.get("daylight", 0.0)), 0.0, 1.0)
	var night := 1.0 - daylight * 0.60
	var snowy := bool(th.get("snow", true))

	# the station, the bunkers and the watchtower all own a clearing in the scrub
	_clear_trees(root, STATION, STATION_CLEAR)
	_clear_trees(root, Vector3(-252.0, 0.0, -78.0), 23.0)
	_clear_trees(root, Vector3(-268.0, 0.0, 16.0), 25.0)
	_clear_trees(root, Vector3(-246.0, 0.0, 78.0), 24.0)
	_clear_trees(root, Vector3(-198.0, 0.0, -196.0), 12.0)

	# horizon: the landmark, the track that leads to it, the distant treeline
	_radar_station(root, th, night)
	_access_road(root, snowy, rng)
	_snow_ridge(root)
	_treeline(root, rng)

	# mid-ground: the field's edge
	_perimeter_fence(root, snowy)
	_snow_trenches(root)
	_log_bunkers(root, rng, snowy, night)
	# _birch_grove(root, rng)
	_birch_grove(root, rng)
	_hedgehogs(root, rng)
	_watchtower(root, night)

	# foreground: the working ends of the apron
	_apron_clutter(root, rng, night, snowy)

# ============================================================ terrain sampling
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
	return _sampler().get_noise_2d(x, z) * 34.0 * smoothstep(480.0, 1400.0, d)

## Visible ground height. The shared terrain is a 56x56 grid over 6000 m, so the
## real surface is the interpolated height of one grid cell, minus the -0.06 the
## Ground node is dropped by.
static func ground_h(x: float, z: float) -> float:
	var step := 6000.0 / 56.0
	var gx := floorf((x + 3000.0) / step)
	var gz := floorf((z + 3000.0) / step)
	var x0 := -3000.0 + gx * step
	var z0 := -3000.0 + gz * step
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

## True where a solid prop would foul the runway or the gun position.
static func _blocked(p: Vector3) -> bool:
	if absf(p.x) < 156.0 and absf(p.z) < 146.0:
		return true
	if absf(p.z - 168.0) < 30.0 and absf(p.x) < 280.0:
		return true
	return false

# ================================================================ mesh helpers
static var _unit_box: BoxMesh = null
static var _unit_cyl: CylinderMesh = null
static var _unit_cone: CylinderMesh = null
static var _dish_material: StandardMaterial3D = null

static func _box_unit() -> BoxMesh:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	return _unit_box

static func _cyl_unit() -> CylinderMesh:
	if _unit_cyl == null:
		_unit_cyl = CylinderMesh.new()
		_unit_cyl.top_radius = 1.0
		_unit_cyl.bottom_radius = 1.0
		_unit_cyl.height = 1.0
		_unit_cyl.radial_segments = 7
		_unit_cyl.rings = 1
	return _unit_cyl

## A unit cone (apex at +Y, base radius 1) used for spruce silhouettes.
static func _cone_unit() -> CylinderMesh:
	if _unit_cone == null:
		_unit_cone = CylinderMesh.new()
		_unit_cone.top_radius = 0.0
		_unit_cone.bottom_radius = 1.0
		_unit_cone.height = 1.0
		_unit_cone.radial_segments = 7
		_unit_cone.rings = 1
	return _unit_cone

## The dish shell is a single-sided cone, so it has to render both faces.
static func _dish_mat() -> StandardMaterial3D:
	if _dish_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = C_DISH
		m.metallic = 0.38
		m.roughness = 0.62
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_dish_material = m
	return _dish_material

static func _mm(parent: Node3D, mesh: Mesh, xs: Array, material: Material, nm: String, shadows := true) -> void:
	if xs.size() == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		var t: Transform3D = xs[i]
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

## A box placed with yaw only, its size baked into the basis.
static func _xf_box(pos: Vector3, size: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(size), pos)

## An upright cylinder (unit radius and height) placed with yaw only.
static func _xf_cyl(pos: Vector3, radius: float, height: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(radius, height, radius)), pos)

## A unit cylinder stretched between two points. Also works for square beams when
## the unit box is passed to _mm().
static func _beam(a: Vector3, b: Vector3, radius: float) -> Transform3D:
	var d := b - a
	var span := d.length()
	if span < 0.0005:
		return Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), a)
	var y := d / span
	var ref := Vector3.UP
	if absf(y.dot(Vector3.UP)) > 0.985:
		ref = Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Transform3D(Basis(x, y, z).scaled(Vector3(radius, span, radius)), (a + b) * 0.5)

static func _lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)

## Shrink the shared birch layer out of a clearing. env_builder builds its tree
## instances before decorate() runs, so overlapping trunks are scaled to nothing
## rather than moved. Only the tree layers are touched: they are the only
## MultiMeshes built from a CylinderMesh with a full tree-population count.
static func _clear_trees(root: Node3D, centre: Vector3, radius: float) -> void:
	var hidden := Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -900.0, 0.0))
	for child in root.get_children():
		if not (child is MultiMeshInstance3D):
			continue
		var mmi := child as MultiMeshInstance3D
		if mmi == null:
			continue
		var mm := mmi.multimesh
		if mm == null:
			continue
		if not (mm.mesh is CylinderMesh):
			continue
		if mm.instance_count < 100:
			continue
		for i in mm.instance_count:
			var p := mm.get_instance_transform(i).origin
			if Vector2(p.x - centre.x, p.z - centre.z).length() < radius:
				mm.set_instance_transform(i, hidden)

# ================================================================ radar station
static func _radar_station(root: Node3D, th: Dictionary, night: float) -> void:
	var snowy := bool(th.get("snow", true))
	var to_field := Vector2(-STATION.x, -STATION.z).normalized()
	var g := Node3D.new()
	g.name = "RadarStation"
	g.position = Vector3(STATION.x, ground_h(STATION.x, STATION.z), STATION.z)
	g.rotation.y = atan2(to_field.x, to_field.y)
	root.add_child(g)

	var steel := Mats.painted(C_STEEL, 0.54, 0.62)
	var steel_dk := Mats.painted(C_STEEL_DK, 0.62, 0.50)
	var wall := Mats.painted(th["wall"], 0.74, 0.16)
	var roof := Mats.painted(th["roof"], 0.60, 0.30)
	var snow := Mats.snow_cap()
	var concrete := Mats.concrete()
	var grime := Mats.painted(Color(0.088, 0.094, 0.100), 0.92, 0.06)
	var beacon := MeshFactory.mat(C_BEACON, 0.0, 0.40, Color(1.0, 0.075, 0.045), 8.0)

	# ------------------------------------------------ graded compound
	MeshFactory.box(g, Vector3(34.0, 0.30, 34.0), Vector3(0.0, 0.15, 0.0), concrete, Vector3.ZERO, "Pad")
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.4
		var p := Vector3(cos(a) * 11.5, 0.0, sin(a) * 10.5)
		if absf(p.x) < 5.0 and p.z > 2.0:
			continue
		MeshFactory.sphere(g, 1.0, Vector3(p.x, 0.28, p.z), snow,
			Vector3(2.6, 0.16, 2.0), 9, "PadSnow")
	MeshFactory.box(g, Vector3(5.2, 0.06, 12.8), Vector3(0.0, 0.33, 10.6),
		Mats.painted(C_RUT, 0.94, 0.0), Vector3.ZERO, "Lane")
	MeshFactory.box(g, Vector3(9.6, 0.46, 9.6), Vector3(0.0, 0.36, 0.0), concrete, Vector3.ZERO, "Plinth")
	MeshFactory.box(g, Vector3(9.9, 0.14, 9.9), Vector3(0.0, 0.62, 0.0), grime, Vector3.ZERO, "PlinthCap")

	# ------------------------------------------------ lattice tower
	var legs: Array = []
	var braces: Array = []
	var bays := 6
	var y0 := 0.62
	var y1 := 34.0
	var base_half := 7.6
	var top_half := 2.15
	var cxs: Array = [-1.0, 1.0, 1.0, -1.0]
	var czs: Array = [-1.0, -1.0, 1.0, 1.0]
	for i in bays:
		var t0 := float(i) / float(bays)
		var t1 := float(i + 1) / float(bays)
		var h0 := lerpf(y0, y1, t0)
		var h1 := lerpf(y0, y1, t1)
		var w0 := lerpf(base_half, top_half, t0)
		var w1 := lerpf(base_half, top_half, t1)
		for k in 4:
			var sx: float = cxs[k]
			var sz: float = czs[k]
			legs.append(_beam(Vector3(sx * w0, h0, sz * w0), Vector3(sx * w1, h1, sz * w1), 0.26))
		for f in 4:
			var n := (f + 1) % 4
			var ax: float = cxs[f]
			var az: float = czs[f]
			var bx: float = cxs[n]
			var bz: float = czs[n]
			var p0a := Vector3(ax * w0, h0, az * w0)
			var p0b := Vector3(bx * w0, h0, bz * w0)
			var p1a := Vector3(ax * w1, h1, az * w1)
			var p1b := Vector3(bx * w1, h1, bz * w1)
			braces.append(_beam(p1a, p1b, 0.078))
			if i == 0:
				braces.append(_beam(p0a, p0b, 0.095))
			if (i + f) % 2 == 0:
				braces.append(_beam(p0a, p1b, 0.062))
			else:
				braces.append(_beam(p0b, p1a, 0.062))

	# small footings under each leg
	for k in 4:
		var sx: float = cxs[k]
		var sz: float = czs[k]
		MeshFactory.box(g, Vector3(1.9, 0.9, 1.9), Vector3(sx * 7.6, 0.42, sz * 7.6), concrete, Vector3.ZERO, "Footing")
		MeshFactory.box(g, Vector3(2.0, 0.12, 2.0), Vector3(sx * 7.6, 0.90, sz * 7.6), snow, Vector3.ZERO, "FootingSnow")

	# head platform, railing and the service landing halfway up
	MeshFactory.box(g, Vector3(7.9, 0.30, 7.9), Vector3(0.0, 34.15, 0.0), steel_dk, Vector3.ZERO, "Deck")
	MeshFactory.box(g, Vector3(7.4, 0.08, 7.4), Vector3(0.0, 34.34, 0.0), steel, Vector3.ZERO, "DeckPlate")
	MeshFactory.box(g, Vector3(2.4, 0.24, 7.6), Vector3(0.0, 34.10, 0.0), grime, Vector3.ZERO, "DeckBeam")
	var rail_r := 3.85
	for f in 4:
		var n := (f + 1) % 4
		var ax: float = cxs[f]
		var az: float = czs[f]
		var bx: float = cxs[n]
		var bz: float = czs[n]
		for hy in [34.95, 35.55]:
			braces.append(_beam(Vector3(ax * rail_r, hy, az * rail_r), Vector3(bx * rail_r, hy, bz * rail_r), 0.048))
		braces.append(_beam(Vector3(ax * rail_r, 34.30, az * rail_r), Vector3(ax * rail_r, 35.60, az * rail_r), 0.055))
		for k in 2:
			var tt := 0.34 + 0.33 * float(k)
			var pa := Vector3(ax * rail_r, 34.95, az * rail_r)
			var pb := Vector3(bx * rail_r, 34.95, bz * rail_r)
			var mid := pa.lerp(pb, tt)
			braces.append(_beam(Vector3(mid.x, 34.30, mid.z), mid, 0.045))

	# service landing at 17.4 m, hung off the +Z face
	MeshFactory.box(g, Vector3(4.8, 0.20, 2.3), Vector3(0.0, 17.40, 4.10), steel_dk, Vector3.ZERO, "Landing")
	for sx in [-1.0, 1.0]:
		braces.append(_beam(Vector3(sx * 2.30, 17.30, 5.20), Vector3(sx * 2.30, 18.30, 5.20), 0.045))
		braces.append(_beam(Vector3(sx * 2.30, 18.30, 2.95), Vector3(sx * 2.30, 18.30, 5.20), 0.045))
	MeshFactory.box(g, Vector3(4.9, 0.08, 2.4), Vector3(0.0, 17.54, 4.10), snow, Vector3.ZERO, "LandingSnow")

	# ------------------------------------------------ pedestal and dish
	MeshFactory.cylinder(g, 0.95, 1.10, 2.30, Vector3(0.0, 35.55, 0.0), steel_dk, Vector3.ZERO, 14, "Pedestal")
	MeshFactory.cylinder(g, 1.18, 1.18, 0.26, Vector3(0.0, 36.72, 0.0), steel, Vector3.ZERO, 14, "SlewRing")
	MeshFactory.box(g, Vector3(1.70, 0.95, 1.70), Vector3(0.0, 37.15, 0.0), steel_dk, Vector3.ZERO, "Gearbox")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.34, 1.30, 0.90), Vector3(sx * 0.95, 37.60, 0.0), steel, Vector3(0, 0, sx * 0.12), "Yoke")
	MeshFactory.cylinder(g, 0.22, 0.22, 1.90, Vector3(0.0, 37.55, 0.0), steel, Vector3(0, 0, PI * 0.5), 10, "Pivot")

	var dish := Node3D.new()
	dish.name = "Dish"
	dish.position = Vector3(0.0, 39.40, 0.0)
	dish.rotation = Vector3(-0.30, 2.10, 0.0)
	g.add_child(dish)

	var shell := CylinderMesh.new()
	shell.top_radius = 0.45
	shell.bottom_radius = 4.90
	shell.height = 1.55
	shell.radial_segments = 32
	shell.rings = 1
	shell.cap_top = true
	shell.cap_bottom = false
	MeshFactory.mesh(dish, shell, _dish_mat(), Vector3(0.0, 0.0, 0.75), Vector3(-PI * 0.5, 0.0, 0.0), Vector3.ONE, "Shell")
	MeshFactory.torus(dish, 4.80, 5.02, Vector3(0.0, 0.0, 1.50), steel, Vector3(PI * 0.5, 0.0, 0.0), "Rim")
	MeshFactory.cylinder(dish, 0.62, 0.72, 0.34, Vector3(0.0, 0.0, 0.10), Mats.painted(C_DISH_DK, 0.70, 0.45), Vector3(-PI * 0.5, 0.0, 0.0), 18, "Hub")
	MeshFactory.cylinder(dish, 0.26, 0.30, 1.15, Vector3(0.0, 0.0, 3.32), steel_dk, Vector3(-PI * 0.5, 0.0, 0.0), 12, "FeedHorn")
	MeshFactory.cylinder(dish, 0.06, 0.26, 0.55, Vector3(0.0, 0.0, 4.10), steel_dk, Vector3(-PI * 0.5, 0.0, 0.0), 10, "FeedCone")

	var dish_parts: Array = []
	for i in 14:
		var a := TAU * float(i) / 14.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		dish_parts.append(_beam(dir * 0.55 + Vector3(0.0, 0.0, 0.02), dir * 4.62 + Vector3(0.0, 0.0, 0.06), 0.075))
	for i in 3:
		var a2 := TAU * float(i) / 3.0 + 0.5
		var rim := Vector3(cos(a2) * 4.55, sin(a2) * 4.55, 1.34)
		dish_parts.append(_beam(rim, Vector3(0.0, 0.0, 3.24), 0.070))
	for i in 16:
		var a3 := TAU * float(i) / 16.0
		var p := Vector3(cos(a3) * 4.94, sin(a3) * 4.94, 1.50)
		dish_parts.append(Transform3D(Basis(Vector3.UP, a3).scaled(Vector3(0.30, 0.60, 0.16)), p))
	_mm(dish, _box_unit(), dish_parts, steel, "DishFrame")
	MeshFactory.sphere(dish, 0.24, Vector3(0.0, 4.98, 1.44), beacon, Vector3.ONE, 8, "DishBeacon")

	# mast-top beacon and two on the head platform
	MeshFactory.sphere(g, 0.26, Vector3(0.0, 36.95, 0.0), beacon, Vector3.ONE, 8, "TopBeacon")
	for sx in [-1.0, 1.0]:
		MeshFactory.sphere(g, 0.20, Vector3(sx * 3.70, 35.10, 3.70), beacon, Vector3.ONE, 8, "DeckBeacon")
		MeshFactory.cylinder(g, 0.05, 0.05, 0.75, Vector3(sx * 3.70, 34.75, 3.70), steel, Vector3.ZERO, 6, "BeaconPost")

	_mm(g, _cyl_unit(), legs, steel, "TowerLegs")
	_mm(g, _box_unit(), braces, steel_dk, "TowerBraces")

	# ------------------------------------------------ control cabin
	var cab := Node3D.new()
	cab.name = "ControlCabin"
	cab.position = Vector3(-11.0, 0.30, 12.0)
	cab.rotation.y = 0.10
	g.add_child(cab)
	MeshFactory.box(cab, Vector3(9.6, 3.40, 5.6), Vector3(0.0, 1.70, 0.0), wall, Vector3.ZERO, "Body")
	MeshFactory.box(cab, Vector3(9.7, 0.55, 5.7), Vector3(0.0, 0.28, 0.0), grime, Vector3.ZERO, "Skirt")
	MeshFactory.box(cab, Vector3(10.2, 0.26, 6.2), Vector3(0.0, 3.50, 0.0), roof, Vector3.ZERO, "Roof")
	MeshFactory.box(cab, Vector3(10.3, 0.20, 6.3), Vector3(0.0, 3.68, 0.0), snow, Vector3.ZERO, "RoofSnow")
	MeshFactory.box(cab, Vector3(9.9, 0.10, 5.9), Vector3(0.0, 3.40, 0.0), steel_dk, Vector3.ZERO, "Eave")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(cab, Vector3(1.55, 0.95, 0.12), Vector3(sx * 2.70, 2.20, 2.84), Mats.warm_window(1.9), Vector3.ZERO, "Window")
		MeshFactory.box(cab, Vector3(1.75, 1.10, 0.08), Vector3(sx * 2.70, 2.20, 2.90), steel_dk, Vector3.ZERO, "WindowFrame")
	MeshFactory.box(cab, Vector3(5.6, 0.16, 0.70), Vector3(0.0, 3.06, 3.15), roof, Vector3.ZERO, "WinHood")
	MeshFactory.box(cab, Vector3(1.05, 2.05, 0.14), Vector3(4.30, 1.05, 1.40), grime, Vector3.ZERO, "Door")
	MeshFactory.box(cab, Vector3(1.35, 0.30, 0.90), Vector3(4.30, 2.72, 1.40), roof, Vector3.ZERO, "DoorHood")
	MeshFactory.sphere(cab, 0.16, Vector3(4.28, 2.42, 1.72), Mats.warm_window(2.4), Vector3.ONE, 8, "DoorLamp")
	MeshFactory.cylinder(cab, 0.18, 0.20, 1.60, Vector3(-3.40, 4.10, -1.60), Mats.steel(), Vector3.ZERO, 8, "Flue")
	MeshFactory.cylinder(cab, 0.26, 0.26, 0.12, Vector3(-3.40, 4.94, -1.60), snow, Vector3.ZERO, 8, "FlueSnow")
	MeshFactory.cylinder(cab, 0.06, 0.08, 4.20, Vector3(-4.20, 5.20, 1.60), Mats.steel(), Vector3.ZERO, 6, "Whip")
	_lamp(cab, Vector3(4.30, 2.15, 2.35), Color(1.0, 0.76, 0.44), 2.30 * night, 17.0)

	# cable tray from the tower base to the cabin
	MeshFactory.box(g, Vector3(0.60, 0.34, 6.20), Vector3(-5.40, 0.48, 7.40), steel_dk, Vector3(0.0, 0.32, 0.0), "CableTray")
	MeshFactory.box(g, Vector3(0.34, 0.30, 4.10), Vector3(1.60, 0.46, 6.90), grime, Vector3(0.0, -0.55, 0.0), "CableDuct")

	# ------------------------------------------------ generator shed
	var shed := Node3D.new()
	shed.name = "GeneratorShed"
	shed.position = Vector3(11.6, 0.30, -11.6)
	shed.rotation.y = -0.22
	g.add_child(shed)
	MeshFactory.box(shed, Vector3(5.6, 2.90, 4.4), Vector3(0.0, 1.45, 0.0), Mats.painted(Color(0.150, 0.155, 0.148), 0.86, 0.10), Vector3.ZERO, "Body")
	MeshFactory.box(shed, Vector3(6.0, 0.22, 4.8), Vector3(0.0, 2.98, 0.0), roof, Vector3.ZERO, "Roof")
	MeshFactory.box(shed, Vector3(6.1, 0.18, 4.9), Vector3(0.0, 3.14, 0.0), snow, Vector3.ZERO, "RoofSnow")
	for i in 4:
		MeshFactory.box(shed, Vector3(0.55, 0.85, 0.10), Vector3(-1.80 + float(i) * 1.20, 1.75, -2.24), steel_dk, Vector3.ZERO, "Vent")
	MeshFactory.box(shed, Vector3(1.10, 1.95, 0.12), Vector3(1.70, 0.98, 2.24), grime, Vector3.ZERO, "Door")
	MeshFactory.cylinder(shed, 0.16, 0.16, 3.40, Vector3(-2.10, 4.20, -1.30), Mats.painted(C_RUST, 0.82, 0.30), Vector3.ZERO, 8, "Exhaust")
	MeshFactory.cylinder(shed, 0.24, 0.20, 0.20, Vector3(-2.10, 5.85, -1.30), Mats.painted(C_DARK, 0.9, 0.2), Vector3.ZERO, 8, "ExhaustCap")
	for i in 2:
		MeshFactory.cylinder(shed, 0.42, 0.42, 1.10, Vector3(3.60 + float(i) * 0.95, 0.55, 1.30), Mats.painted(C_DRUM, 0.78, 0.30), Vector3.ZERO, 12, "Drum")
		MeshFactory.cylinder(shed, 0.44, 0.44, 0.07, Vector3(3.60 + float(i) * 0.95, 1.14, 1.30), snow, Vector3.ZERO, 12, "DrumSnow")

	# secondary dish on a short mast at the compound corner
	var mast := Node3D.new()
	mast.name = "CommsMast"
	mast.position = Vector3(12.0, 0.30, 6.4)
	g.add_child(mast)
	MeshFactory.cylinder(mast, 0.10, 0.16, 6.20, Vector3(0.0, 3.10, 0.0), steel, Vector3.ZERO, 8, "Mast")
	var stays: Array = []
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.4
		stays.append(_beam(Vector3(0.0, 4.60, 0.0), Vector3(cos(a) * 3.20, 0.10, sin(a) * 3.20), 0.038))
		MeshFactory.box(mast, Vector3(0.60, 0.16, 0.60), Vector3(cos(a) * 3.20, 0.06, sin(a) * 3.20), snow, Vector3.ZERO, "StayFoot")
	_mm(mast, _cyl_unit(), stays, steel_dk, "MastStays")
	MeshFactory.sphere(mast, 1.30, Vector3(0.0, 6.30, 0.55), Mats.painted(C_DISH, 0.62, 0.35),
		Vector3(1.0, 1.0, 0.30), 16, "SmallDish")
	MeshFactory.cylinder(mast, 0.06, 0.06, 1.10, Vector3(0.0, 6.30, 1.35), steel_dk, Vector3(-PI * 0.5, 0.0, 0.0), 6, "SmallFeed")
	MeshFactory.sphere(mast, 0.18, Vector3(0.0, 7.65, 0.0), beacon, Vector3.ONE, 8, "MastBeacon")

	# ------------------------------------------------ compound wire
	var half := 17.0
	var runs: Array = [
		[Vector2(-half, -half), Vector2(half, -half)],
		[Vector2(half, -half), Vector2(half, half)],
		[Vector2(-half, half), Vector2(-half, -half)],
		[Vector2(-half, half), Vector2(-3.7, half)],
		[Vector2(3.7, half), Vector2(half, half)],
	]
	var posts: Array = []
	var caps: Array = []
	for r in runs:
		var ra: Vector2 = r[0]
		var rb: Vector2 = r[1]
		_fence_points(posts, caps, ra, rb, 5.6, snowy)
	var post_local: Array = []
	for p in posts:
		var v: Vector2 = p
		post_local.append(_xf_box(Vector3(v.x, 1.20, v.y), Vector3(0.11, 2.40, 0.11)))
	_mm(g, _box_unit(), post_local, steel_dk, "CompoundPosts")
	var cap_local: Array = []
	for p in caps:
		var v2: Vector2 = p
		cap_local.append(_xf_box(Vector3(v2.x, 2.44, v2.y), Vector3(0.20, 0.07, 0.20)))
	_mm(g, _box_unit(), cap_local, snow, "CompoundCaps")
	var wire := Mats.painted(Color(0.24, 0.25, 0.26), 0.70, 0.45)
	for r in runs:
		var wa: Vector2 = r[0]
		var wb: Vector2 = r[1]
		var wmid := (wa + wb) * 0.5
		var wspan := (wb - wa).length()
		var wyaw := atan2(wb.x - wa.x, wb.y - wa.y)
		for hy in [0.55, 1.15, 1.85]:
			MeshFactory.box(g, Vector3(0.035, 0.035, wspan), Vector3(wmid.x, hy, wmid.y), wire, Vector3(0.0, wyaw, 0.0), "Wire")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.16, 2.70, 0.16), Vector3(sx * 3.70, 1.35, half), steel_dk, Vector3.ZERO, "GatePost")
		MeshFactory.box(g, Vector3(0.24, 0.10, 0.24), Vector3(sx * 3.70, 2.74, half), snow, Vector3.ZERO, "GatePostSnow")
	MeshFactory.box(g, Vector3(7.4, 0.10, 0.10), Vector3(0.0, 2.30, half), steel_dk, Vector3.ZERO, "GateHead")

# ================================================================ access road
static func _access_road(root: Node3D, snowy: bool, rng: RandomNumberGenerator) -> void:
	var pts: Array = [
		Vector3(-164.0, 0.0, 92.0),
		Vector3(-190.0, 0.0, 100.0),
		Vector3(-214.0, 0.0, 106.0),
		Vector3(-246.0, 0.0, 112.0),
		Vector3(-286.0, 0.0, 122.0),
		Vector3(-302.0, 0.0, 158.0),
		Vector3(-304.0, 0.0, 214.0),
		Vector3(-292.0, 0.0, 296.0),
		Vector3(-266.0, 0.0, 382.0),
		Vector3(-232.0, 0.0, 452.0),
		Vector3(-206.0, 0.0, 494.0),
	]
	var strips: Array = []
	var ruts: Array = []
	var pole_xf: Array = []
	var band_xf: Array = []
	var marks: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var span := d.length()
		if span < 0.5:
			continue
		var yaw := atan2(d.x, d.z)
		var mid := (a + b) * 0.5
		var side := Vector3(-d.z, 0.0, d.x).normalized()
		strips.append(_xf_box(Vector3(mid.x, -0.028, mid.z), Vector3(5.6, 0.06, span + 1.2), yaw))
		for s in [-1.0, 1.0]:
			var rp := mid + side * (float(s) * 1.16)
			ruts.append(_xf_box(Vector3(rp.x, 0.004, rp.z), Vector3(0.46, 0.03, span), yaw))
		if i % 2 == 0:
			for s2 in [-1.0, 1.0]:
				var pp := a + side * (float(s2) * 3.55)
				pole_xf.append(_xf_cyl(Vector3(pp.x, 1.05, pp.z), 0.055, 2.10))
				band_xf.append(Transform3D(Basis().scaled(Vector3(0.075, 0.34, 0.075)), Vector3(pp.x, 1.72, pp.z)))
				band_xf.append(Transform3D(Basis().scaled(Vector3(0.075, 0.30, 0.075)), Vector3(pp.x, 1.22, pp.z)))
			marks.append(Vector3(a.x, 0.0, a.z))
	_mm(root, _box_unit(), strips, Mats.painted(C_ROAD, 0.95, 0.0), "Track", false)
	_mm(root, _box_unit(), ruts, Mats.painted(C_RUT, 0.94, 0.0), "Ruts", false)
	_mm(root, _cyl_unit(), pole_xf, Mats.painted(Color(0.62, 0.62, 0.58), 0.90, 0.0), "Poles")
	_mm(root, _box_unit(), band_xf, Mats.painted(Color(0.40, 0.075, 0.062), 0.88, 0.05), "PoleBands")

	# blown snow heaped on the lee side of the track
	if snowy:
		for m in marks:
			var mp: Vector3 = m
			if rng.randf() < 0.45:
				continue
			var off := Vector3(rng.randf_range(-3.4, 3.4), 0.0, rng.randf_range(-3.4, 3.4))
			MeshFactory.sphere(root, 1.0, Vector3(mp.x + off.x, -0.02, mp.z + off.z), Mats.snow_cap(),
				Vector3(rng.randf_range(2.2, 4.4), rng.randf_range(0.22, 0.44), rng.randf_range(1.6, 3.0)), 9, "TrackDrift")

# ============================================================ perimeter fence
static func _fence_points(posts: Array, caps: Array, a: Vector2, b: Vector2, step: float, snowy: bool) -> void:
	var d := b - a
	var span := d.length()
	if span < 1.0:
		return
	var n := int(round(span / step))
	if n < 1:
		n = 1
	for i in n + 1:
		var p := a + d * (float(i) / float(n))
		posts.append(p)
		if snowy:
			caps.append(p)

static func _perimeter_fence(root: Node3D, snowy: bool) -> void:
	var g := Node3D.new()
	g.name = "Perimeter"
	root.add_child(g)

	var post_mat := Mats.painted(Color(0.148, 0.138, 0.116), 0.94, 0.04)
	var wire_mat := Mats.painted(Color(0.255, 0.265, 0.270), 0.62, 0.50)
	var snow := Mats.snow_cap()

	# west run is split for the gate the station track passes through
	var runs: Array = [
		[Vector2(-212.0, -212.0), Vector2(-212.0, 96.0)],
		[Vector2(-212.0, 116.0), Vector2(-212.0, 238.0)],
		[Vector2(212.0, -212.0), Vector2(212.0, 238.0)],
		[Vector2(-212.0, -212.0), Vector2(212.0, -212.0)],
		[Vector2(-212.0, 238.0), Vector2(212.0, 238.0)],
	]
	var pts: Array = []
	var caps: Array = []
	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		_fence_points(pts, caps, a, b, 8.0, snowy)

	var post_xf: Array = []
	var cap_xf: Array = []
	for p in pts:
		var v: Vector2 = p
		var hh := ground_h(v.x, v.y)
		post_xf.append(Transform3D(Basis().scaled(Vector3(0.135, 2.30, 0.135)), Vector3(v.x, hh + 1.15, v.y)))
	for p in caps:
		var v2: Vector2 = p
		var hh2 := ground_h(v2.x, v2.y)
		cap_xf.append(Transform3D(Basis().scaled(Vector3(0.26, 0.075, 0.26)), Vector3(v2.x, hh2 + 2.34, v2.y)))
	_mm(g, _box_unit(), post_xf, post_mat, "Posts")
	_mm(g, _box_unit(), cap_xf, snow, "PostCaps")

	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var mid := (a + b) * 0.5
		var span := (b - a).length()
		var yaw := atan2(b.x - a.x, b.y - a.y)
		for hy in [0.60, 1.20, 1.90]:
			MeshFactory.box(g, Vector3(0.04, 0.04, span), Vector3(mid.x, hy, mid.y), wire_mat, Vector3(0.0, yaw, 0.0), "Wire")

	# storm damage: two posts bent, one down with its wire slack
	MeshFactory.box(g, Vector3(0.135, 2.30, 0.135), Vector3(-212.0, 1.05, 44.0), post_mat, Vector3(0.0, 0.0, 0.26), "BentPost")
	MeshFactory.box(g, Vector3(0.26, 0.075, 0.26), Vector3(-212.6, 2.16, 44.0), snow, Vector3(0.0, 0.0, 0.26), "BentCap")
	MeshFactory.box(g, Vector3(0.135, 2.30, 0.135), Vector3(-212.0, 1.02, 52.0), post_mat, Vector3(0.16, 0.0, 0.0), "BentPost")
	MeshFactory.box(g, Vector3(0.135, 2.34, 0.135), Vector3(-213.4, 0.16, 60.0), post_mat, Vector3(0.0, 0.5, PI * 0.5), "FallenPost")

	# west gate: two concrete posts, the leaves swung inward, a striped boom
	var gate := Node3D.new()
	gate.name = "WestGate"
	gate.position = Vector3(-212.0, 0.0, 106.0)
	gate.rotation.y = -0.24
	root.add_child(gate)
	for s in [-1.0, 1.0]:
		MeshFactory.cylinder(gate, 0.22, 0.28, 2.80, Vector3(0.0, 1.40, float(s) * 5.4), Mats.concrete(), Vector3.ZERO, 10, "GatePost")
		MeshFactory.cylinder(gate, 0.26, 0.26, 0.12, Vector3(0.0, 2.84, float(s) * 5.4), snow, Vector3.ZERO, 10, "GateCap")
	for s2 in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0.0, 0.0, float(s2) * 5.4)
		leaf.rotation.y = float(s2) * 1.05
		gate.add_child(leaf)
		for hy in [0.75, 1.55]:
			MeshFactory.box(leaf, Vector3(0.06, 0.06, 4.80), Vector3(0.0, hy, float(s2) * -2.40), wire_mat, Vector3.ZERO, "GateBar")
		MeshFactory.box(leaf, Vector3(0.06, 1.00, 0.06), Vector3(0.0, 1.15, float(s2) * -4.65), wire_mat, Vector3.ZERO, "GateStile")
		MeshFactory.box(leaf, Vector3(0.06, 0.06, 4.80), Vector3(0.0, 1.15, float(s2) * -2.40), wire_mat, Vector3(0.0, 0.0, 0.62), "GateBrace")
	MeshFactory.box(gate, Vector3(0.14, 0.14, 7.20), Vector3(0.40, 1.02, 0.0), Mats.painted(Color(0.55, 0.52, 0.44), 0.86, 0.05), Vector3.ZERO, "Boom")
	for k in 4:
		MeshFactory.box(gate, Vector3(0.15, 0.15, 0.55), Vector3(0.40, 1.02, -2.7 + float(k) * 1.8),
			Mats.painted(Color(0.42, 0.075, 0.060), 0.88, 0.05), Vector3.ZERO, "BoomBand")

# ================================================================== trenches
static func _snow_trenches(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Trenches"
	root.add_child(g)

	var kit := {
		"floors": [],
		"berms": [],
		"spoils": [],
		"caps": [],
		"boards": [],
	}
	var bags: Array = []
	var floor_mat := Mats.painted(Color(0.105, 0.105, 0.112), 0.97, 0.0)
	var spoil_mat := Mats.painted(C_SPOIL, 0.97, 0.0)
	var cap_mat := Mats.painted(Color(0.62, 0.67, 0.74), 0.90, 0.0)
	var board_mat := Mats.painted(Color(0.230, 0.190, 0.145), 0.94, 0.0)
	var snow := Mats.snow_cap()
	var timber := Mats.painted(C_TIMBER, 0.93, 0.0)

	var west: Array = [
		Vector3(-168.0, 0.0, -150.0),
		Vector3(-180.0, 0.0, -112.0),
		Vector3(-170.0, 0.0, -70.0),
		Vector3(-184.0, 0.0, -26.0),
		Vector3(-172.0, 0.0, 16.0),
		Vector3(-180.0, 0.0, 60.0),
	]
	var east: Array = [
		Vector3(176.0, 0.0, -140.0),
		Vector3(168.0, 0.0, -96.0),
		Vector3(180.0, 0.0, -50.0),
		Vector3(170.0, 0.0, -2.0),
		Vector3(178.0, 0.0, 44.0),
	]
	# the far line, on the north edge behind the runway: the one the gunner can
	# actually see from the emplacement
	var north: Array = [
		Vector3(-96.0, 0.0, 219.0),
		Vector3(-62.0, 0.0, 226.0),
		Vector3(-24.0, 0.0, 218.0),
		Vector3(16.0, 0.0, 225.0),
		Vector3(54.0, 0.0, 219.0),
		Vector3(92.0, 0.0, 226.0),
	]
	for line in [west, east, north]:
		var pts: Array = line
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			_trench_segment(kit, a, b)
		_sandbag_nest(g, bags, pts[0], 2.5)
		_sandbag_nest(g, bags, pts[pts.size() - 1], 2.1)

	# a log-roofed dugout sunk into the west line, and its chimney above snow
	var dug := Node3D.new()
	dug.name = "Dugout"
	dug.position = Vector3(-181.0, ground_h(-181.0, -48.0), -48.0)
	dug.rotation.y = 0.42
	g.add_child(dug)
	MeshFactory.box(dug, Vector3(4.6, 0.10, 3.4), Vector3(0.0, 0.05, 0.0), floor_mat, Vector3.ZERO, "Floor")
	for i in 6:
		MeshFactory.box(dug, Vector3(4.9, 0.16, 0.42), Vector3(0.0, 0.22 + float(i) * 0.16, -1.6 + float(i) * 0.62),
			timber, Vector3.ZERO, "LogRoof")
	MeshFactory.box(dug, Vector3(5.1, 0.30, 4.0), Vector3(0.0, 1.18, 0.0), snow, Vector3.ZERO, "RoofSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(dug, Vector3(0.9, 1.25, 3.6), Vector3(sx * 2.55, 0.62, 0.0), spoil_mat, Vector3.ZERO, "DugoutBerm")
		MeshFactory.box(dug, Vector3(1.0, 0.16, 3.7), Vector3(sx * 2.55, 1.30, 0.0), snow, Vector3.ZERO, "BermSnow")
	MeshFactory.box(dug, Vector3(1.30, 1.55, 0.14), Vector3(0.0, 0.78, 1.72), Mats.painted(C_DARK, 0.98, 0.0), Vector3.ZERO, "Doorway")
	MeshFactory.box(dug, Vector3(1.10, 1.35, 0.08), Vector3(0.0, 0.72, 1.78), Mats.canvas(), Vector3.ZERO, "Curtain")
	MeshFactory.cylinder(dug, 0.09, 0.11, 2.10, Vector3(-1.70, 1.90, -1.30), Mats.steel(), Vector3.ZERO, 6, "DugChimney")
	MeshFactory.cylinder(dug, 0.16, 0.16, 0.10, Vector3(-1.70, 2.96, -1.30), snow, Vector3.ZERO, 6, "ChimneySnow")
	_lamp(dug, Vector3(0.0, 0.90, 2.10), Color(1.0, 0.70, 0.38), 1.30, 7.0)

	var floors: Array = kit["floors"]
	var berms: Array = kit["berms"]
	var spoils: Array = kit["spoils"]
	var caps: Array = kit["caps"]
	var boards: Array = kit["boards"]
	_mm(g, _box_unit(), floors, floor_mat, "TrenchFloors", false)
	_mm(g, _box_unit(), berms, snow, "TrenchBerms")
	_mm(g, _box_unit(), spoils, spoil_mat, "TrenchSpoil", false)
	_mm(g, _box_unit(), caps, cap_mat, "TrenchBermCaps", false)
	_mm(g, _box_unit(), boards, board_mat, "Duckboards")
	_mm(g, _box_unit(), bags, _bag_material(), "Sandbags")

static func _bag_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = C_BAG
	m.roughness = 0.97
	return m

## One leg of the zig-zag: a cut floor, two spoil berms with snow caps, and a
## line of duckboards. Everything is appended as instances, so a whole trench
## system costs six draw calls.
static func _trench_segment(kit: Dictionary, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var span := d.length()
	if span < 0.8:
		return
	var floors: Array = kit["floors"]
	var berms: Array = kit["berms"]
	var spoils: Array = kit["spoils"]
	var caps: Array = kit["caps"]
	var boards: Array = kit["boards"]
	var mid := (a + b) * 0.5
	var yaw := atan2(d.x, d.z)
	var side := Vector3(-d.z, 0.0, d.x).normalized()
	var base := ground_h(mid.x, mid.z)

	floors.append(_xf_box(Vector3(mid.x, base + 0.06, mid.z), Vector3(2.85, 0.08, span + 0.6), yaw))
	for s in [-1.0, 1.0]:
		var p := mid + side * (float(s) * 1.78)
		berms.append(_xf_box(Vector3(p.x, base + 0.48, p.z), Vector3(1.24, 1.00, span + 1.0), yaw))
		spoils.append(_xf_box(Vector3(p.x, base + 0.08, p.z), Vector3(1.36, 0.26, span + 1.1), yaw))
		caps.append(_xf_box(Vector3(p.x, base + 1.02, p.z), Vector3(1.10, 0.10, span + 0.9), yaw))

	var n := int(span / 0.95)
	if n < 1:
		n = 1
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p2 := a.lerp(b, t)
		boards.append(_xf_box(Vector3(p2.x, base + 0.14, p2.z), Vector3(2.15, 0.09, 0.42), yaw))

static func _sandbag_nest(parent: Node3D, bags: Array, centre: Vector3, radius: float) -> void:
	var base := ground_h(centre.x, centre.z)
	for layer in 3:
		var rr := radius + float(layer) * 0.06
		var seg := 26
		for i in seg:
			var ang := TAU * float(i) / float(seg)
			if absf(angle_difference(ang, PI * 0.5)) < 0.38:
				continue
			var p := Vector3(centre.x + cos(ang) * rr, base + 0.20 + float(layer) * 0.29, centre.z + sin(ang) * rr)
			var tangent := Vector3(-sin(ang), 0.0, cos(ang))
			var basis := Basis.looking_at(tangent, Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
			basis = basis.scaled(Vector3(0.90, 1.0, 0.50))
			bags.append(Transform3D(basis, p))
	# the gun that belongs to the nest
	var mg := Node3D.new()
	mg.position = Vector3(centre.x, base + 0.12, centre.z)
	mg.rotation.y = atan2(-centre.x, -centre.z)
	parent.add_child(mg)
	MeshFactory.box(mg, Vector3(0.30, 0.28, 1.30), Vector3(0.0, 0.42, 0.0), Mats.gun_dark(), Vector3(0.0, 0.0, 0.0), "MGReceiver")
	MeshFactory.cylinder(mg, 0.07, 0.08, 1.10, Vector3(0.0, 0.50, 1.10), Mats.gun_dark(), Vector3(PI * 0.5, 0.0, 0.0), 8, "MGBarrel")
	for s in [-1.0, 1.0]:
		MeshFactory.cylinder(mg, 0.05, 0.06, 0.62, Vector3(s * 0.28, 0.22, -0.30), Mats.gun_dark(), Vector3(0.0, 0.0, s * 0.30), 6, "Bipod")
	MeshFactory.box(mg, Vector3(0.42, 0.30, 0.34), Vector3(0.60, 0.14, -0.62), Mats.painted(C_CRATE, 0.92, 0.0), Vector3.ZERO, "AmmoBox")

# ================================================================== bunkers
static func _log_bunkers(root: Node3D, rng: RandomNumberGenerator, snowy: bool, night: float) -> void:
	var specs: Array = [
		[Vector3(-252.0, 0.0, -78.0), PI * 0.5 + 0.05],
		[Vector3(-268.0, 0.0, 16.0), PI * 0.5 - 0.07],
		[Vector3(-246.0, 0.0, 78.0), PI * 0.5 + 0.03],
	]
	for i in specs.size():
		var spec: Array = specs[i]
		var pos: Vector3 = spec[0]
		var yaw: float = spec[1]
		_build_bunker(root, pos, yaw, snowy, night, i == 1, rng)

static func _build_bunker(root: Node3D, pos: Vector3, yaw: float, snowy: bool, night: float, lit: bool, rng: RandomNumberGenerator) -> void:
	var logs: Array = []
	var g := Node3D.new()
	g.name = "LogBunker"
	g.position = Vector3(pos.x, ground_h(pos.x, pos.z), pos.z)
	g.rotation.y = yaw
	root.add_child(g)

	var timber := Mats.painted(C_TIMBER, 0.92, 0.0)
	var earth := Mats.painted(C_EARTH, 0.98, 0.0)
	var snow := Mats.snow_cap()
	var dark := Mats.painted(C_DARK, 0.98, 0.0)

	var half_w := 5.6
	var half_d := 2.9
	var door_w := 1.05

	# earth bank over the back and sides; the log box is cut into it
	MeshFactory.box(g, Vector3(14.0, 3.30, 5.6), Vector3(0.0, 1.05, -5.10), earth, Vector3.ZERO, "Berm")
	MeshFactory.box(g, Vector3(14.4, 0.34, 6.0), Vector3(0.0, 2.80, -5.10), snow, Vector3.ZERO, "BermSnow")
	for sx in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(5.2, 2.60, 4.2), Vector3(sx * 8.30, 0.85, -3.10), earth, Vector3(0.0, sx * 0.20, 0.0), "BermWing")
		MeshFactory.box(g, Vector3(5.5, 0.30, 4.4), Vector3(sx * 8.30, 2.20, -3.10), snow, Vector3(0.0, sx * 0.20, 0.0), "WingSnow")

	# log box: seven courses of horizontal logs, split at the doorway
	for course in 7:
		var y := 0.22 + float(course) * 0.31
		var r := 0.155
		logs.append(_beam(Vector3(-half_w, y, -half_d), Vector3(half_w, y, -half_d), r))
		logs.append(_beam(Vector3(-half_w, y, -half_d), Vector3(-half_w, y, half_d), r))
		logs.append(_beam(Vector3(half_w, y, -half_d), Vector3(half_w, y, half_d), r))
		var gap := door_w + 0.15
		logs.append(_beam(Vector3(-half_w, y, half_d), Vector3(-gap, y, half_d), r))
		logs.append(_beam(Vector3(gap, y, half_d), Vector3(half_w, y, half_d), r))

	# roof: cross logs laid on the top course, a turf layer, snow
	for i in 13:
		var x := -half_w + 0.30 + float(i) * 0.86
		logs.append(_beam(Vector3(x, 2.30, -half_d - 0.35), Vector3(x, 2.30, half_d + 0.35), 0.145))
	MeshFactory.box(g, Vector3(half_w * 2.0 + 0.9, 0.34, half_d * 2.0 + 1.1), Vector3(0.0, 2.50, 0.0), earth, Vector3.ZERO, "RoofTurf")
	MeshFactory.box(g, Vector3(half_w * 2.0 + 1.0, 0.30, half_d * 2.0 + 1.2), Vector3(0.0, 2.72, 0.0), snow, Vector3.ZERO, "RoofSnow")

	# doorway: dark cut, canvas curtain, log lintel, sandbag step
	MeshFactory.box(g, Vector3(door_w * 1.9, 2.15, 0.20), Vector3(0.0, 1.08, half_d + 0.02), dark, Vector3.ZERO, "Doorway")
	MeshFactory.box(g, Vector3(door_w * 1.7, 1.95, 0.07), Vector3(0.0, 1.02, half_d + 0.14), Mats.canvas(), Vector3.ZERO, "Curtain")
	MeshFactory.box(g, Vector3(door_w * 3.0, 0.26, 0.42), Vector3(0.0, 2.28, half_d + 0.12), timber, Vector3.ZERO, "Lintel")
	MeshFactory.box(g, Vector3(1.90, 0.26, 0.90), Vector3(0.0, 0.13, half_d + 0.75), Mats.painted(C_BAG, 0.97, 0.0), Vector3.ZERO, "Step")
	MeshFactory.box(g, Vector3(1.80, 0.22, 0.80), Vector3(0.0, 0.38, half_d + 1.20), Mats.painted(C_BAG, 0.97, 0.0), Vector3.ZERO, "Step")

	# stove flue through the roof with a snow collar, and a firing slit on +X
	MeshFactory.cylinder(g, 0.15, 0.17, 2.30, Vector3(3.90, 3.60, -0.55), Mats.steel(), Vector3.ZERO, 8, "Flue")
	MeshFactory.cylinder(g, 0.25, 0.25, 0.10, Vector3(3.90, 4.78, -0.55), snow, Vector3.ZERO, 8, "FlueSnow")
	MeshFactory.box(g, Vector3(0.16, 0.42, 1.30), Vector3(half_w + 0.18, 1.48, 0.55), dark, Vector3.ZERO, "Slit")
	MeshFactory.box(g, Vector3(0.20, 0.10, 1.42), Vector3(half_w + 0.24, 1.72, 0.55), timber, Vector3.ZERO, "SlitHood")

	# drifted snow against the walls and the lee corner
	if snowy:
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.6
			MeshFactory.sphere(g, 1.0, Vector3(cos(a) * 7.2, 0.0, sin(a) * 3.9), snow,
				Vector3(rng.randf_range(2.2, 3.8), rng.randf_range(0.24, 0.44), rng.randf_range(1.4, 2.6)), 9, "Drift")

	# a single hooded lamp over the middle bunker's door
	if lit:
		MeshFactory.box(g, Vector3(0.34, 0.16, 0.46), Vector3(0.0, 2.48, half_d + 0.55), dark, Vector3.ZERO, "LampHood")
		MeshFactory.box(g, Vector3(0.24, 0.07, 0.32), Vector3(0.0, 2.38, half_d + 0.55), Mats.warm_window(2.2), Vector3.ZERO, "LampGlow")
		_lamp(g, Vector3(0.0, 2.30, half_d + 1.15), Color(1.0, 0.72, 0.40), 1.9 * night, 11.0)
	_mm(g, _cyl_unit(), logs, Mats.painted(C_LOG, 0.95, 0.0), "BunkerLogs")


# ================================================================ birch grove
static func _birch_grove(root: Node3D, rng: RandomNumberGenerator) -> void:
	var spots: Array = []
	_scatter(spots, Vector3(-252.0, 0.0, -80.0), 10.0, 26.0, 8, rng)
	_scatter(spots, Vector3(-266.0, 0.0, 14.0), 11.0, 27.0, 9, rng)
	_scatter(spots, Vector3(-244.0, 0.0, 80.0), 10.0, 24.0, 7, rng)
	_scatter(spots, Vector3(-252.0, 0.0, 306.0), 9.0, 24.0, 7, rng)
	_scatter(spots, Vector3(198.0, 0.0, -104.0), 9.0, 26.0, 9, rng)

	if spots.size() == 0:
		return
	var trunks: Array = []
	var scars: Array = []
	var branches: Array = []
	var crowns: Array = []
	var caps: Array = []

	for s in spots:
		var p: Vector3 = s
		var y := ground_h(p.x, p.z)
		var h := rng.randf_range(8.6, 13.4)
		var r := rng.randf_range(0.15, 0.24)
		var lean := rng.randf_range(-0.055, 0.055)
		var yaw := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)
		trunks.append(Transform3D(basis.scaled(Vector3(r, h, r)), Vector3(p.x, y + h * 0.5, p.z)))
		var top := Vector3(p.x, y, p.z) + basis * Vector3(0.0, h, 0.0)

		# dark scars on the white bark
		for k in 4:
			var f := rng.randf_range(0.14, 0.86)
			var sp := Vector3(p.x, y, p.z) + basis * Vector3(0.0, h * f, 0.0)
			scars.append(Transform3D(basis.scaled(Vector3(r * 1.06, rng.randf_range(0.14, 0.34), r * 1.06)), sp))

		# five thin branches, heavier at the top
		for k2 in 5:
			var f2 := 0.60 + 0.075 * float(k2) + rng.randf_range(-0.03, 0.03)
			var start := Vector3(p.x, y, p.z) + basis * Vector3(0.0, h * f2, 0.0)
			var ang := rng.randf_range(0.0, TAU)
			var reach := rng.randf_range(1.6, 3.4) * (1.0 - f2 * 0.35)
			var tip := start + Vector3(cos(ang) * reach, rng.randf_range(0.7, 2.1), sin(ang) * reach)
			branches.append(_beam(start, tip, 0.042))
			if k2 >= 3:
				caps.append(Transform3D(Basis().scaled(Vector3(0.46, 0.16, 0.62)), tip))

		# the crown: three small, dark, snow-dusted masses
		for k3 in 3:
			var ang2 := yaw + TAU * float(k3) / 3.0 + rng.randf_range(-0.4, 0.4)
			var off := Vector3(cos(ang2) * 1.25, 0.0, sin(ang2) * 1.25)
			var cp := top + off + Vector3(0.0, rng.randf_range(-0.5, 0.7), 0.0)
			var cs := rng.randf_range(1.5, 2.5)
			crowns.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(cs, cs * rng.randf_range(0.55, 0.85), cs)), cp))
			caps.append(Transform3D(Basis().scaled(Vector3(cs * 0.55, cs * 0.20, cs * 0.55)), cp + Vector3(0.0, cs * 0.42, 0.0)))

	_mm(root, _cyl_unit(), trunks, Mats.painted(C_BIRCH, 0.90, 0.0), "BirchTrunks")
	_mm(root, _cyl_unit(), scars, Mats.painted(C_BARK, 0.96, 0.0), "BirchScars")
	_mm(root, _box_unit(), branches, Mats.painted(C_BRANCH, 0.95, 0.0), "BirchBranches")
	_mm(root, _box_unit(), crowns, Mats.painted(Color(0.085, 0.105, 0.092), 0.97, 0.0), "BirchCrowns")
	_mm(root, _box_unit(), caps, Mats.snow_cap(), "BirchSnow")

static func _scatter(out: Array, centre: Vector3, rmin: float, rmax: float, count: int, rng: RandomNumberGenerator) -> void:
	var guard := 0
	var placed := 0
	while placed < count and guard < count * 20:
		guard += 1
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(rmin, rmax)
		var p := Vector3(centre.x + cos(a) * r, 0.0, centre.z + sin(a) * r)
		if _blocked(p):
			continue
		out.append(p)
		placed += 1

# ================================================================ hedgehogs
static func _hedgehogs(root: Node3D, rng: RandomNumberGenerator) -> void:
	var beams: Array = []
	var spots: Array = []
	for i in 7:
		spots.append(Vector3(-150.0 + float(i) * 46.0 + rng.randf_range(-9.0, 9.0), 0.0, -224.0 + rng.randf_range(-10.0, 6.0)))
	for i in 5:
		spots.append(Vector3(226.0 + rng.randf_range(-6.0, 12.0), 0.0, -110.0 + float(i) * 46.0))
	for s in spots:
		var p: Vector3 = s
		var y := ground_h(p.x, p.z)
		var yaw := rng.randf_range(0.0, TAU)
		var dirs: Array = [
			Vector3(1.0, 0.86, 0.10),
			Vector3(-0.55, 0.86, 0.92),
			Vector3(0.40, 0.86, -0.95),
		]
		for d in dirs:
			var v: Vector3 = d
			var dir := Basis(Vector3.UP, yaw) * v.normalized()
			beams.append(_beam(Vector3(p.x, y + 0.05, p.z) - dir * 1.30, Vector3(p.x, y + 0.05, p.z) + dir * 1.30, 0.105))
	_mm(root, _box_unit(), beams, Mats.painted(Color(0.135, 0.140, 0.145), 0.72, 0.55), "Hedgehogs")

# ================================================================ watchtower
static func _watchtower(root: Node3D, night: float) -> void:
	var pos := Vector3(-198.0, 0.0, -196.0)
	var g := Node3D.new()
	g.name = "Watchtower"
	g.position = Vector3(pos.x, ground_h(pos.x, pos.z), pos.z)
	g.rotation.y = 0.55
	root.add_child(g)

	var timber := Mats.painted(C_TIMBER, 0.92, 0.0)
	var timber_dk := Mats.painted(C_TIMBER_DK, 0.94, 0.0)
	var snow := Mats.snow_cap()
	var steel := Mats.steel()

	var legs: Array = []
	var braces: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var a := Vector3(sx * 1.90, 0.20, sz * 1.90)
			var b := Vector3(sx * 1.05, 11.40, sz * 1.05)
			legs.append(_beam(a, b, 0.14))
			MeshFactory.box(g, Vector3(0.9, 0.5, 0.9), Vector3(sx * 1.90, 0.20, sz * 1.90), Mats.concrete(), Vector3.ZERO, "Pad")
	_mm(g, _box_unit(), legs, timber, "TowerLegs")
	for hy in [2.6, 5.6, 8.6]:
		var w := lerpf(1.90, 1.05, (hy - 0.2) / 11.2)
		for sx in [-1.0, 1.0]:
			braces.append(_beam(Vector3(sx * w, hy, -w), Vector3(sx * w, hy, w), 0.055))
			braces.append(_beam(Vector3(-w, hy, sx * w), Vector3(w, hy, sx * w), 0.055))
		braces.append(_beam(Vector3(-w, hy, -w), Vector3(w, hy + 0.9, w), 0.045))
		braces.append(_beam(Vector3(w, hy, -w), Vector3(-w, hy + 0.9, w), 0.045))

	MeshFactory.box(g, Vector3(3.6, 0.24, 3.6), Vector3(0.0, 11.46, 0.0), timber_dk, Vector3.ZERO, "Deck")
	MeshFactory.box(g, Vector3(3.7, 0.07, 3.7), Vector3(0.0, 11.60, 0.0), snow, Vector3.ZERO, "DeckSnow")
	# the look-out railing: two rails on each of the four faces, then the corner
	# posts and the snow roof over the top
	var deck := 1.72
	var corners: Array = [Vector3(-deck, 0.0, -deck), Vector3(deck, 0.0, -deck), Vector3(deck, 0.0, deck), Vector3(-deck, 0.0, deck)]
	for f in 4:
		var a0: Vector3 = corners[f]
		var b0: Vector3 = corners[(f + 1) % 4]
		for hy2 in [11.95, 12.50]:
			braces.append(_beam(a0 + Vector3(0.0, hy2, 0.0), b0 + Vector3(0.0, hy2, 0.0), 0.045))
		braces.append(_beam(a0 + Vector3(0.0, 11.70, 0.0), a0 + Vector3(0.0, 12.55, 0.0), 0.050))
	_mm(g, _box_unit(), braces, timber_dk, "TowerBraces")

	for sx3 in [-1.0, 1.0]:
		for sz3 in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(0.14, 2.30, 0.14), Vector3(sx3 * 1.66, 12.80, sz3 * 1.66), timber_dk, Vector3.ZERO, "Post")
	MeshFactory.box(g, Vector3(4.3, 0.16, 4.3), Vector3(0.0, 14.02, 0.0), timber, Vector3.ZERO, "Roof")
	MeshFactory.box(g, Vector3(4.4, 0.16, 4.4), Vector3(0.0, 14.16, 0.0), snow, Vector3.ZERO, "RoofSnow")
	MeshFactory.box(g, Vector3(4.0, 0.10, 4.0), Vector3(0.0, 13.86, 0.0), steel, Vector3.ZERO, "RoofFrame")
	MeshFactory.box(g, Vector3(2.1, 1.10, 0.10), Vector3(0.0, 12.40, 1.70), Mats.warm_window(1.7), Vector3.ZERO, "Glazing")
	MeshFactory.box(g, Vector3(0.10, 1.10, 2.1), Vector3(-1.66, 12.40, 0.0), Mats.warm_window(1.2), Vector3.ZERO, "Glazing")
	_lamp(g, Vector3(0.0, 12.20, 0.90), Color(1.0, 0.74, 0.42), 2.10 * night, 14.0)

	# ladder and a snow-mounded base
	MeshFactory.box(g, Vector3(0.10, 10.9, 0.10), Vector3(1.05, 5.70, 2.15), timber_dk, Vector3(0.06, 0.0, 0.0), "LadderRail")
	MeshFactory.box(g, Vector3(0.10, 10.9, 0.10), Vector3(1.55, 5.70, 2.15), timber_dk, Vector3(0.06, 0.0, 0.0), "LadderRail")
	for i in 14:
		MeshFactory.box(g, Vector3(0.60, 0.07, 0.10), Vector3(1.30, 0.75 + float(i) * 0.74, 2.16), timber_dk, Vector3.ZERO, "Rung")
	MeshFactory.sphere(g, 1.0, Vector3(0.0, 0.05, 0.0), snow, Vector3(3.3, 0.35, 3.1), 10, "BaseDrift")

# ================================================================ apron junk
static func _apron_clutter(root: Node3D, rng: RandomNumberGenerator, night: float, snowy: bool) -> void:
	var snow := Mats.snow_cap()
	var drum := Mats.painted(C_DRUM, 0.78, 0.30)
	var crate := Mats.painted(C_CRATE, 0.92, 0.0)
	var steel := Mats.steel()
	var rust := Mats.painted(C_RUST, 0.80, 0.25)

	# ---- west end: generator on a sled, a stove tent, drums, a cable reel
	var w := Node3D.new()
	w.name = "WestClutter"
	w.position = Vector3(-174.0, 0.0, 126.0)
	w.rotation.y = 0.35
	root.add_child(w)
	for s in [-1.0, 1.0]:
		MeshFactory.box(w, Vector3(3.60, 0.12, 0.16), Vector3(0.0, 0.16, float(s) * 0.85), Mats.painted(C_TIMBER_DK, 0.94, 0.0), Vector3.ZERO, "SledRunner")
	MeshFactory.box(w, Vector3(3.20, 0.14, 1.90), Vector3(0.0, 0.28, 0.0), Mats.painted(C_TIMBER, 0.93, 0.0), Vector3.ZERO, "SledDeck")
	MeshFactory.box(w, Vector3(2.40, 1.15, 1.55), Vector3(0.0, 0.94, 0.0), Mats.canvas(), Vector3.ZERO, "Generator")
	if snowy:
		MeshFactory.box(w, Vector3(2.50, 0.12, 1.65), Vector3(0.0, 1.56, 0.0), snow, Vector3.ZERO, "GeneratorSnow")
	MeshFactory.cylinder(w, 0.09, 0.09, 0.85, Vector3(0.85, 1.90, -0.55), rust, Vector3.ZERO, 6, "GenPipe")

	for i in 4:
		var p := Vector3(-2.60 + float(i % 2) * 0.95, 0.55, 2.10 + (0.0 if i < 2 else 0.90))
		MeshFactory.cylinder(w, 0.42, 0.42, 1.10, p, drum, Vector3(0.0, rng.randf_range(0.0, TAU), 0.0), 12, "Drum")
		if snowy:
			MeshFactory.cylinder(w, 0.44, 0.44, 0.06, p + Vector3(0.0, 0.57, 0.0), snow, Vector3.ZERO, 12, "DrumSnow")
	MeshFactory.cylinder(w, 0.42, 0.42, 1.10, Vector3(3.30, 0.42, 1.90), rust, Vector3(0.0, 0.8, PI * 0.5), 12, "DrumDown")

	MeshFactory.box(w, Vector3(1.30, 0.72, 1.00), Vector3(-3.40, 0.38, -1.20), crate, Vector3(0.0, 0.22, 0.0), "Crate")
	MeshFactory.box(w, Vector3(1.10, 0.62, 0.90), Vector3(-3.34, 1.04, -1.16), crate, Vector3(0.0, -0.16, 0.0), "Crate")
	MeshFactory.box(w, Vector3(1.14, 0.08, 0.94), Vector3(-3.34, 1.39, -1.16), snow, Vector3(0.0, -0.16, 0.0), "CrateSnow")

	MeshFactory.cylinder(w, 0.90, 0.90, 0.62, Vector3(2.90, 0.92, -1.60), Mats.painted(C_TIMBER_DK, 0.94, 0.0), Vector3(0.0, 0.0, PI * 0.5), 16, "Reel")
	MeshFactory.cylinder(w, 0.32, 0.32, 0.70, Vector3(2.90, 0.92, -1.60), steel, Vector3(0.0, 0.0, PI * 0.5), 10, "ReelHub")
	MeshFactory.box(w, Vector3(1.90, 0.14, 1.05), Vector3(2.90, 0.10, -1.60), Mats.painted(C_TIMBER, 0.95, 0.0), Vector3.ZERO, "ReelBase")

	# stove tent: ridge, canvas, a flue with smoke-black top, warm slit
	var tent := Node3D.new()
	tent.name = "Tent"
	tent.position = Vector3(1.40, 0.0, 4.30)
	tent.rotation.y = -0.30
	w.add_child(tent)
	MeshFactory.box(tent, Vector3(3.40, 1.70, 2.60), Vector3(0.0, 0.85, 0.0), Mats.canvas(), Vector3.ZERO, "Body")
	for s2 in [-1.0, 1.0]:
		MeshFactory.box(tent, Vector3(1.85, 0.14, 2.90), Vector3(float(s2) * 0.90, 1.86, 0.0), Mats.canvas(), Vector3(0.0, 0.0, float(s2) * -0.42), "Ridge")
	MeshFactory.box(tent, Vector3(0.10, 0.10, 3.00), Vector3(0.0, 2.26, 0.0), Mats.steel(), Vector3.ZERO, "RidgePole")
	MeshFactory.box(tent, Vector3(1.20, 1.25, 0.08), Vector3(0.0, 0.72, 1.32), Mats.painted(C_DARK, 0.97, 0.0), Vector3.ZERO, "Flap")
	MeshFactory.box(tent, Vector3(0.90, 0.42, 0.06), Vector3(0.0, 0.86, 1.37), Mats.warm_window(1.6), Vector3.ZERO, "TentGlow")
	MeshFactory.cylinder(tent, 0.10, 0.12, 1.60, Vector3(-1.30, 2.35, -0.60), rust, Vector3.ZERO, 6, "TentFlue")
	_lamp(tent, Vector3(0.0, 0.95, 1.70), Color(1.0, 0.68, 0.36), 1.60 * night, 10.0)

	# ---- east end: log stack, crates, a net heap, a leaning ladder
	var e := Node3D.new()
	e.name = "EastClutter"
	e.position = Vector3(170.0, 0.0, 118.0)
	e.rotation.y = -0.40
	root.add_child(e)
	var log_g := Mats.painted(C_TIMBER, 0.93, 0.0)
	for i in 3:
		MeshFactory.cylinder(e, 0.19, 0.22, 3.60, Vector3(0.0, 0.22, -0.55 + float(i) * 0.50), log_g, Vector3(0.0, 0.0, PI * 0.5), 9, "Log")
	for i in 2:
		MeshFactory.cylinder(e, 0.19, 0.22, 3.60, Vector3(0.0, 0.62, -0.30 + float(i) * 0.50), log_g, Vector3(0.0, 0.0, PI * 0.5), 9, "Log")
	MeshFactory.cylinder(e, 0.19, 0.22, 3.40, Vector3(0.0, 1.02, -0.05), log_g, Vector3(0.0, 0.0, PI * 0.5), 9, "Log")
	MeshFactory.box(e, Vector3(3.7, 0.10, 1.50), Vector3(0.0, 1.24, -0.05), snow, Vector3.ZERO, "LogSnow")

	for i in 3:
		MeshFactory.box(e, Vector3(1.25, 0.70, 0.95), Vector3(2.80, 0.36 + float(i) * 0.72, -1.60 + float(i % 2) * 0.30),
			crate, Vector3(0.0, 0.10 * float(i), 0.0), "Crate")
	MeshFactory.box(e, Vector3(0.14, 0.72, 0.99), Vector3(2.80, 0.72, -1.55), steel, Vector3.ZERO, "Strap")
	MeshFactory.sphere(e, 1.0, Vector3(2.70, 0.10, 1.30), Mats.painted(Color(0.145, 0.150, 0.120), 0.97, 0.0),
		Vector3(1.55, 0.30, 1.20), 9, "NetHeap")
	MeshFactory.cylinder(e, 0.42, 0.42, 1.10, Vector3(4.10, 0.55, 0.10), drum, Vector3.ZERO, 12, "Drum")
	if snowy:
		MeshFactory.cylinder(e, 0.44, 0.44, 0.06, Vector3(4.10, 1.12, 0.10), snow, Vector3.ZERO, 12, "DrumSnow")

	for s3 in [-0.16, 0.16]:
		MeshFactory.box(e, Vector3(0.10, 3.40, 0.10), Vector3(-2.70 + s3, 1.70, 1.90), Mats.painted(C_TIMBER_DK, 0.94, 0.0),
			Vector3(0.22, 0.0, 0.0), "LadderRail")
	for i in 8:
		MeshFactory.box(e, Vector3(0.46, 0.07, 0.07), Vector3(-2.70, 0.45 + float(i) * 0.40, 2.05 + float(i) * 0.09),
			Mats.painted(C_TIMBER_DK, 0.94, 0.0), Vector3.ZERO, "Rung")

	# a spare barrel and a crate half buried at the apron lip
	MeshFactory.cylinder(root, 0.42, 0.42, 1.10, Vector3(158.0, 0.36, 132.0), rust, Vector3(0.2, 0.3, 0.55), 12, "Barrel")
	MeshFactory.box(root, Vector3(1.20, 0.60, 0.85), Vector3(-160.0, 0.18, 138.0), crate, Vector3(0.0, 0.6, 0.24), "Crate")
	MeshFactory.sphere(root, 1.0, Vector3(-158.0, 0.0, 136.0), snow, Vector3(2.2, 0.30, 1.7), 9, "CrateDrift")

# ================================================================= treeline
static func _treeline(root: Node3D, rng: RandomNumberGenerator) -> void:
	var cones: Array = []
	var caps: Array = []
	for i in 118:
		var a := rng.randf_range(-1.16, 1.16)
		var r := rng.randf_range(700.0, 1180.0)
		_add_conifer(cones, caps, Vector3(sin(a) * r, 0.0, cos(a) * r), rng)
	for i in 48:
		var side := 1.0 if i % 2 == 0 else -1.0
		var a2 := side * rng.randf_range(1.28, 2.62)
		var r2 := rng.randf_range(640.0, 1010.0)
		_add_conifer(cones, caps, Vector3(sin(a2) * r2, 0.0, cos(a2) * r2), rng)
	_mm(root, _cone_unit(), cones, Mats.painted(Color(0.042, 0.054, 0.048), 0.98, 0.0), "Treeline")
	_mm(root, _cone_unit(), caps, Mats.painted(Color(0.150, 0.175, 0.195), 0.97, 0.0), "TreelineSnow")

static func _add_conifer(cones: Array, caps: Array, p: Vector3, rng: RandomNumberGenerator) -> void:
	if _blocked(p):
		return
	var h := rng.randf_range(9.0, 19.0)
	var rad := rng.randf_range(2.6, 4.8)
	var y := ground_h(p.x, p.z) - 0.5
	var yaw := rng.randf_range(0.0, TAU)
	var basis := Basis(Vector3.UP, yaw)
	cones.append(Transform3D(basis.scaled(Vector3(rad, h, rad)), Vector3(p.x, y + h * 0.5, p.z)))
	caps.append(Transform3D(basis.scaled(Vector3(rad * 0.47, h * 0.45, rad * 0.47)), Vector3(p.x, y + h * 0.775, p.z)))

# =============================================================== snow ridge
static func _snow_ridge(root: Node3D) -> void:
	var rock := Mats.painted(Color(0.100, 0.125, 0.172), 1.0, 0.0)
	var specs: Array = [
		[Vector3(-160.0, -36.0, 1540.0), Vector3(820.0, 104.0, 300.0)],
		[Vector3(900.0, -40.0, 1280.0), Vector3(560.0, 78.0, 260.0)],
		[Vector3(-1020.0, -42.0, 1160.0), Vector3(640.0, 86.0, 280.0)],
		[Vector3(1520.0, -46.0, -140.0), Vector3(420.0, 70.0, 540.0)],
		[Vector3(-1440.0, -48.0, -300.0), Vector3(470.0, 76.0, 500.0)],
		[Vector3(-620.0, -44.0, 1780.0), Vector3(700.0, 92.0, 320.0)],
	]
	for s in specs:
		var p: Vector3 = s[0]
		var sc: Vector3 = s[1]
		MeshFactory.sphere(root, 1.0, p, rock, sc, 18, "Ridge")
