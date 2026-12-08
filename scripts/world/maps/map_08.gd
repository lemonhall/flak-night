extends RefCounted
## MAP 08 — 冰原极夜 / ARCTIC NIGHT ICE FIELD.
##
## A weather station dropped onto a frozen sea-ice plain. EnvBuilder lays the
## airfield (terrain, apron, runway, hangars, tower, fuel farm, emplacement,
## searchlights, snow) and then calls decorate(). This module dresses the ice
## so the horizon reads at 200-800 m instead of ending at the apron edge:
##
##   * a graded ice road running west off the apron to a station on stilts
##   * wind-carved sastrugi, black-ice ponds with rubble rims, long pressure cracks
##   * four pressure-ridge walls (west, east, far north, south past the runway)
##   * a lit weather hut: pitched roof, chimney plume, anemometer, radiation
##     shield, snow stake, fuel drums, skis, drift fence
##   * a 54 m lattice radio mast with guy wires, dishes and obstruction beacons
##   * quarried ice-block stack, cargo sled, cable reel, marker poles, a snowcat
##   * far iceberg silhouettes on the northern horizon
##   * green aurora curtains across the sky (emissive translucent quads)
##
## Everything is procedural; only the shared textures are reused.

# ---------------------------------------------------------------- palette

const ICE_PALE := Color(0.56, 0.69, 0.78)
const ICE_MID := Color(0.38, 0.51, 0.62)
const ICE_DEEP := Color(0.16, 0.25, 0.34)
const SNOW_TINT := Color(0.78, 0.86, 0.93)

# ------------------------------------------------------------------- theme

static func patch() -> Dictionary:
	return {
		"name": "冰原极夜",
		"sky_top": Color(0.0012, 0.0040, 0.0092),
		"sky_horizon": Color(0.0130, 0.0480, 0.0530),
		"star": 1.0,
		"cloud": 0.10,
		"sun_dir": Vector3(0.18, 0.30, -0.94),
		"sun_color": Color(0.56, 0.74, 0.94),
		"sun_energy": 1.05,
		"fog_color": Color(0.022, 0.052, 0.062),
		"fog_density": 0.00040,
		"ambient": 0.86,
		"daylight": 0.0,
		"ground": Color(0.58, 0.70, 0.76),
		"ground_rough": 0.55,
		"veg": "none",
		"snow": true,
		"water": false,
		"searchlights": 2,
		"wall": Color(0.125, 0.152, 0.168),
		"roof": Color(0.088, 0.108, 0.122),
		"landmark": "none",
	}

# ---------------------------------------------------------------- decorate

static func decorate(root: Node3D, th: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8008
	var daylight: float = clampf(float(th.get("daylight", 0.0)), 0.0, 1.0)
	var night: float = clampf(1.0 - daylight * 0.90, 0.0, 1.0)

	var ice: Array = []
	var snow: Array = []

	_ice_road(root)
	_ice_ponds(root, ice, snow, rng)
	_ice_cracks(root, rng)
	_sastrugi(snow, rng)
	_pressure_ridges(ice, snow, rng)
	_ice_floes(ice, snow, rng)
	_icebergs(ice, snow)
	_slab_batch(root, "PressureIce", ice, 0.44, 0.12)
	_slab_batch(root, "SnowRubble", snow, 0.93, 0.0)

	_weather_station(root, night)
	_radio_mast(root, night)
	_drift_fence(root)
	_marker_line(root)
	_fuel_cache(root)
	_snowcat(root, Vector3(-206.0, 0.0, 136.0), 1.42, night)
	_foreground(root, rng, night)
	_aurora(root)

# ------------------------------------------------------------------ ground

static func _ice_road(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "IceRoad"
	root.add_child(g)
	var pts: Array = [
		Vector3(-168.0, 0.0, 118.0),
		Vector3(-196.0, 0.0, 112.0),
		Vector3(-222.0, 0.0, 104.0),
		Vector3(-244.0, 0.0, 100.0),
		Vector3(-280.0, 0.0, 82.0),
		Vector3(-324.0, 0.0, 58.0),
		Vector3(-378.0, 0.0, 28.0),
	]
	var bed := Mats.ground_material(Color(0.28, 0.35, 0.42), 0.70, 0.5, "")
	var rut := Mats.ground_material(Color(0.13, 0.18, 0.24), 0.52, 0.5, "")
	for i in range(0, pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d: Vector3 = b - a
		var span: float = d.length()
		if span < 0.5:
			continue
		var yaw: float = atan2(d.x, d.z)
		var mid: Vector3 = (a + b) * 0.5
		MeshFactory.box(g, Vector3(9.4, 0.05, span + 1.6), mid + Vector3(0.0, 0.010, 0.0), bed, Vector3(0.0, yaw, 0.0), "RoadBed")
		var nx: float = cos(yaw)
		var nz: float = -sin(yaw)
		for side in [-1.0, 1.0]:
			var o: float = float(side) * 2.3
			MeshFactory.box(g, Vector3(1.5, 0.05, span + 1.6), mid + Vector3(nx * o, 0.021, nz * o), rut, Vector3(0.0, yaw, 0.0), "Rut")
	# ploughed snow shoulders
	for i in range(0, pts.size() - 1):
		var a2: Vector3 = pts[i]
		var b2: Vector3 = pts[i + 1]
		var d2: Vector3 = b2 - a2
		var span2: float = d2.length()
		if span2 < 0.5:
			continue
		var yaw2: float = atan2(d2.x, d2.z)
		var mid2: Vector3 = (a2 + b2) * 0.5
		for side2 in [-1.0, 1.0]:
			var o2: float = float(side2) * 4.8
			MeshFactory.box(g, Vector3(1.6, 0.34, span2 + 2.0),
				mid2 + Vector3(cos(yaw2) * o2, 0.14, -sin(yaw2) * o2),
				Mats.snow_cap(), Vector3(0.0, yaw2, 0.0), "Shoulder")

static func _ice_ponds(root: Node3D, ice: Array, snow: Array, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "IcePonds"
	root.add_child(g)
	var sheet := Mats.painted(Color(0.14, 0.29, 0.38), 0.07, 0.44)
	var specs: Array = [
		[Vector3(-198.0, 0.0, 28.0), 15.0, 9.0],
		[Vector3(-244.0, 0.0, -36.0), 22.0, 12.0],
		[Vector3(212.0, 0.0, -64.0), 18.0, 11.0],
		[Vector3(248.0, 0.0, 96.0), 26.0, 14.0],
		[Vector3(-108.0, 0.0, 258.0), 30.0, 16.0],
		[Vector3(152.0, 0.0, 272.0), 24.0, 13.0],
	]
	for item in specs:
		var p: Vector3 = item[0]
		var rx: float = item[1]
		var rz: float = item[2]
		var disc := MeshFactory.cylinder(g, 1.0, 1.0, 0.045, Vector3(p.x, 0.014, p.z), sheet, Vector3.ZERO, 26, "BlackIce")
		disc.scale = Vector3(rx, 1.0, rz)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# pressure rubble pushed up along the broken edge
		var lumps: int = 12
		for k in range(lumps):
			var ang: float = TAU * float(k) / float(lumps) + rng.randf_range(-0.16, 0.16)
			var lp: Vector3 = Vector3(p.x + cos(ang) * rx * 1.02, 0.05, p.z + sin(ang) * rz * 1.02)
			if rng.randf() < 0.28:
				continue
			var sc: Vector3 = Vector3(rng.randf_range(1.3, 3.2), rng.randf_range(0.30, 0.80), rng.randf_range(1.0, 2.4))
			snow.append(_spec(lp, Vector3(0.0, ang, rng.randf_range(-0.2, 0.2)), sc, SNOW_TINT.lerp(ICE_PALE, rng.randf_range(0.0, 0.55))))
			if rng.randf() < 0.5:
				ice.append(_spec(lp + Vector3(0.0, -0.16, 0.0), Vector3(0.0, ang + 0.4, rng.randf_range(-0.3, 0.3)),
					Vector3(sc.x * 0.8, 0.55, sc.z * 0.8), ICE_MID.lerp(ICE_DEEP, rng.randf_range(0.0, 0.6))))

static func _ice_cracks(root: Node3D, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.name = "IceCracks"
	root.add_child(g)
	var crack := Mats.painted(Color(0.055, 0.105, 0.155), 0.35, 0.20)
	var specs: Array = [
		[Vector3(-208.0, 0.0, 146.0), 0.55, 96.0],
		[Vector3(196.0, 0.0, 152.0), -0.42, 120.0],
		[Vector3(-268.0, 0.0, 34.0), 1.15, 150.0],
		[Vector3(248.0, 0.0, 24.0), 1.62, 132.0],
		[Vector3(-330.0, 0.0, -108.0), 0.28, 178.0],
		[Vector3(286.0, 0.0, -148.0), -0.85, 164.0],
		[Vector3(-156.0, 0.0, 222.0), 0.06, 84.0],
		[Vector3(96.0, 0.0, 236.0), 1.35, 108.0],
	]
	for item in specs:
		var p: Vector3 = item[0]
		var yaw: float = item[1]
		var length: float = item[2]
		MeshFactory.box(g, Vector3(rng.randf_range(0.14, 0.30), 0.02, length), p + Vector3(0.0, 0.018, 0.0), crack, Vector3(0.0, yaw, 0.0), "Crack")
		# branching hairline
		MeshFactory.box(g, Vector3(0.12, 0.02, length * 0.42),
			p + Vector3(cos(yaw) * length * 0.18, 0.019, -sin(yaw) * length * 0.18),
			crack, Vector3(0.0, yaw + rng.randf_range(0.5, 1.1), 0.0), "Crack")

static func _sastrugi(snow: Array, rng: RandomNumberGenerator) -> void:
	var guard := 0
	var placed := 0
	while placed < 54 and guard < 400:
		guard += 1
		var ang: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(168.0, 470.0)
		var p: Vector3 = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if absf(p.x) < 154.0 and absf(p.z) < 144.0:
			continue
		if absf(p.z - 168.0) < 34.0 and absf(p.x) < 286.0:
			continue
		var yaw: float = rng.randf_range(0.0, TAU)
		snow.append(_spec(p + Vector3(0.0, rng.randf_range(0.05, 0.30), 0.0), Vector3(0.0, yaw, rng.randf_range(-0.05, 0.05)),
			Vector3(rng.randf_range(5.0, 20.0), rng.randf_range(0.22, 0.75), rng.randf_range(1.2, 3.4)),
			SNOW_TINT.darkened(rng.randf_range(0.0, 0.20))))
		placed += 1

# --------------------------------------------------------- pressure ridges

static func _pressure_ridges(ice: Array, snow: Array, rng: RandomNumberGenerator) -> void:
	# west wall, tight against the ice road's far end
	_ridge_specs(ice, snow, Vector3(-432.0, 0.0, -300.0), Vector3(0.12, 0.0, 1.0), 620.0, 9.0, 7.0, rng)
	# east wall, running the other way
	_ridge_specs(ice, snow, Vector3(336.0, 0.0, 300.0), Vector3(0.10, 0.0, -1.0), 640.0, 8.0, 7.0, rng)
	# far northern horizon band
	_ridge_specs(ice, snow, Vector3(-880.0, 0.0, -640.0), Vector3(1.0, 0.0, 0.06), 1760.0, 20.0, 22.0, rng)
	# short southern wall past the runway
	_ridge_specs(ice, snow, Vector3(-40.0, 0.0, 420.0), Vector3(1.0, 0.0, 0.10), 720.0, 12.0, 9.0, rng)

static func _ridge_specs(ice: Array, snow: Array, start: Vector3, dir: Vector3, length: float, height: float, step: float, rng: RandomNumberGenerator) -> void:
	var d: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	var side: Vector3 = Vector3(-d.z, 0.0, d.x)
	var count: int = maxi(2, int(length / step))
	for i in range(count):
		var t: float = (float(i) + 0.5) / float(count)
		var base: Vector3 = start + d * (t * length)
		var bulge: float = 0.60 + 0.40 * sin(t * PI)
		var h: float = height * bulge * rng.randf_range(0.72, 1.18)
		var w: float = rng.randf_range(5.0, 10.5)
		var thick: float = rng.randf_range(2.4, 4.8)
		var off: float = rng.randf_range(-3.2, 3.2)
		var pos: Vector3 = base + side * off + Vector3(0.0, h * 0.5 - 2.6, 0.0)
		var rot: Vector3 = Vector3(rng.randf_range(-0.15, 0.15), atan2(d.x, d.z) + rng.randf_range(-0.55, 0.55), rng.randf_range(-0.22, 0.22))
		var col: Color = ICE_PALE.lerp(ICE_DEEP, rng.randf_range(0.0, 0.85))
		ice.append(_spec(pos, rot, Vector3(w, h, thick), col))
		snow.append(_spec(pos + Vector3(0.0, h * 0.5 + 0.03, 0.0), rot, Vector3(w * 0.94, 0.42, thick * 0.92), SNOW_TINT))
		# shattered blocks shed at the foot of the wall
		if rng.randf() < 0.72:
			var bp: Vector3 = base + side * (off + rng.randf_range(-8.0, 8.0)) + Vector3(0.0, 0.28, 0.0)
			ice.append(_spec(bp, Vector3(rng.randf_range(-0.40, 0.40), rng.randf_range(0.0, TAU), rng.randf_range(-0.45, 0.45)),
				Vector3(rng.randf_range(1.4, 3.6), rng.randf_range(0.55, 1.7), rng.randf_range(1.1, 2.8)), col.darkened(0.26)))
		if rng.randf() < 0.34:
			var bp2: Vector3 = base + side * (off + rng.randf_range(-10.0, 10.0)) + Vector3(0.0, 0.16, 0.0)
			snow.append(_spec(bp2, Vector3(0.0, rng.randf_range(0.0, TAU), 0.0),
				Vector3(rng.randf_range(2.0, 5.0), rng.randf_range(0.25, 0.60), rng.randf_range(1.6, 3.6)), SNOW_TINT.darkened(0.08)))

static func _ice_floes(ice: Array, snow: Array, rng: RandomNumberGenerator) -> void:
	var guard := 0
	var placed := 0
	while placed < 34 and guard < 500:
		guard += 1
		var ang: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(170.0, 430.0)
		var p: Vector3 = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if absf(p.x) < 156.0 and absf(p.z) < 146.0:
			continue
		if absf(p.z - 168.0) < 34.0 and absf(p.x) < 286.0:
			continue
		var w: float = rng.randf_range(1.8, 5.2)
		var h: float = rng.randf_range(0.35, 1.35)
		var d: float = rng.randf_range(1.4, 4.0)
		var rot: Vector3 = Vector3(rng.randf_range(-0.10, 0.10), rng.randf_range(0.0, TAU), rng.randf_range(-0.14, 0.14))
		var col: Color = ICE_PALE.lerp(ICE_DEEP, rng.randf_range(0.10, 0.90))
		ice.append(_spec(p + Vector3(0.0, h * 0.5 - 0.12, 0.0), rot, Vector3(w, h, d), col))
		if rng.randf() < 0.55:
			snow.append(_spec(p + Vector3(0.0, h * 0.5 - 0.02, 0.0), rot, Vector3(w * 0.86, 0.16, d * 0.86), SNOW_TINT))
		placed += 1

static func _icebergs(ice: Array, snow: Array) -> void:
	var specs: Array = [
		[Vector3(-620.0, 0.0, -820.0), 74.0, 46.0, 0.35],
		[Vector3(-330.0, 0.0, -960.0), 96.0, 58.0, -0.20],
		[Vector3(120.0, 0.0, -1010.0), 120.0, 72.0, 0.55],
		[Vector3(560.0, 0.0, -900.0), 88.0, 54.0, 0.10],
		[Vector3(880.0, 0.0, -640.0), 70.0, 40.0, -0.45],
		[Vector3(1020.0, 0.0, -180.0), 64.0, 34.0, 0.62],
		[Vector3(-980.0, 0.0, 220.0), 82.0, 38.0, -0.30],
		[Vector3(-860.0, 0.0, -420.0), 58.0, 30.0, 0.18],
	]
	for item in specs:
		var p: Vector3 = item[0]
		var w: float = item[1]
		var h: float = item[2]
		var yaw: float = item[3]
		ice.append(_spec(p + Vector3(0.0, h * 0.34 - 8.0, 0.0), Vector3(0.0, yaw, 0.06), Vector3(w, h, w * 0.72), ICE_MID.lerp(ICE_DEEP, 0.35)))
		ice.append(_spec(p + Vector3(w * 0.34, h * 0.16 - 8.0, w * 0.10), Vector3(0.0, yaw + 0.5, -0.10), Vector3(w * 0.46, h * 0.62, w * 0.40), ICE_PALE.lerp(ICE_MID, 0.3)))
		snow.append(_spec(p + Vector3(0.0, h * 0.34 + h * 0.46 - 8.0, 0.0), Vector3(0.0, yaw, 0.06), Vector3(w * 0.96, h * 0.20, w * 0.70), SNOW_TINT))

# ------------------------------------------------------------- batch helper

static func _spec(pos: Vector3, rot: Vector3, scl: Vector3, col: Color) -> Array:
	return [pos, rot, scl, col]

static func _euler_basis(r: Vector3) -> Basis:
	return Basis(Vector3.UP, r.y) * Basis(Vector3.RIGHT, r.x) * Basis(Vector3(0.0, 0.0, 1.0), r.z)

static func _slab_batch(root: Node3D, nm: String, specs: Array, rough: float, metal: float) -> void:
	if specs.size() == 0:
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = specs.size()
	for i in range(specs.size()):
		var item: Array = specs[i]
		var p: Vector3 = item[0]
		var r: Vector3 = item[1]
		var s: Vector3 = item[2]
		var c: Color = item[3]
		var b: Basis = _euler_basis(r).scaled(s)
		mm.set_instance_transform(i, Transform3D(b, p))
		mm.set_instance_color(i, c)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mmi)

# ----------------------------------------------------------- weather hut

static func _weather_station(root: Node3D, night: float) -> void:
	var g := Node3D.new()
	g.name = "IceStation"
	g.position = Vector3(-252.0, 0.0, 92.0)
	g.rotation.y = 0.42
	root.add_child(g)

	var steel := Mats.steel()
	var timber := Mats.painted(Color(0.255, 0.196, 0.148), 0.90, 0.02)
	var dark := Mats.painted(Color(0.105, 0.115, 0.120), 0.88, 0.05)
	var trim := Mats.painted(Color(0.150, 0.175, 0.180), 0.80, 0.12)
	var snow := Mats.snow_cap()
	var panel := MeshFactory.glass(Color(0.28, 0.44, 0.52, 0.45))

	# --- stilts and deck
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var x: float = float(sx) * 3.9
			var z: float = float(sz) * 2.7
			MeshFactory.cylinder(g, 0.17, 0.20, 1.30, Vector3(x, 0.65, z), steel, Vector3.ZERO, 6, "Pile")
			MeshFactory.cylinder(g, 0.34, 0.34, 0.16, Vector3(x, 1.26, z), steel, Vector3.ZERO, 6, "PileCap")
	for sx2 in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.16, 0.30, 5.6), Vector3(float(sx2) * 3.9, 1.10, 0.0), trim, Vector3.ZERO, "Beam")
	MeshFactory.box(g, Vector3(9.4, 0.28, 6.9), Vector3(0.0, 1.32, 0.0), Mats.concrete(), Vector3.ZERO, "Deck")
	MeshFactory.box(g, Vector3(9.0, 0.42, 6.5), Vector3(0.0, 0.98, 0.0), dark, Vector3.ZERO, "Skirt")

	# --- body
	MeshFactory.box(g, Vector3(8.6, 3.0, 6.0), Vector3(0.0, 2.96, 0.0), timber, Vector3.ZERO, "Hut")
	MeshFactory.box(g, Vector3(8.8, 0.30, 6.2), Vector3(0.0, 1.55, 0.0), dark, Vector3.ZERO, "BaseBand")
	for i in range(7):
		var bx: float = -3.5 + float(i) * 1.17
		MeshFactory.box(g, Vector3(0.13, 2.86, 0.14), Vector3(bx, 2.96, 3.06), trim, Vector3.ZERO, "Batten")
	for i in range(3):
		var bz: float = -1.9 + float(i) * 1.9
		MeshFactory.box(g, Vector3(0.14, 2.86, 0.13), Vector3(4.36, 2.96, bz), trim, Vector3.ZERO, "Batten")

	# --- pitched roof (eaves just over the wall head at 4.46, ridge at 5.52)
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		var pitch := 0.21
		MeshFactory.box(g, Vector3(4.90, 0.20, 6.8), Vector3(s * 2.35, 5.02, 0.0), dark, Vector3(0.0, 0.0, s * -pitch), "Roof")
		MeshFactory.box(g, Vector3(4.70, 0.14, 6.7), Vector3(s * 2.35, 5.17, 0.0), snow, Vector3(0.0, 0.0, s * -pitch), "RoofSnow")
		MeshFactory.box(g, Vector3(4.90, 0.16, 0.26), Vector3(s * 2.35, 4.90, 3.32), trim, Vector3(0.0, 0.0, s * -pitch), "Fascia")
	MeshFactory.box(g, Vector3(0.44, 0.26, 7.0), Vector3(0.0, 5.52, 0.0), trim, Vector3.ZERO, "Ridge")
	MeshFactory.box(g, Vector3(0.42, 0.10, 6.9), Vector3(0.0, 5.68, 0.0), snow, Vector3.ZERO, "RidgeSnow")

	# --- chimney + plume
	MeshFactory.cylinder(g, 0.24, 0.26, 3.00, Vector3(2.95, 6.10, 1.55), dark, Vector3.ZERO, 10, "Chimney")
	MeshFactory.cylinder(g, 0.34, 0.34, 0.14, Vector3(2.95, 7.66, 1.55), steel, Vector3.ZERO, 10, "ChimneyCap")
	MeshFactory.cylinder(g, 0.30, 0.34, 0.16, Vector3(2.95, 7.80, 1.55), snow, Vector3.ZERO, 10, "ChimneySnow")
	_plume(g, Vector3(2.95, 8.05, 1.55), 0.55)

	# --- door, lamp, windows
	MeshFactory.box(g, Vector3(1.05, 2.10, 0.10), Vector3(0.95, 2.62, 3.06), dark, Vector3.ZERO, "Door")
	MeshFactory.box(g, Vector3(1.25, 0.14, 0.16), Vector3(0.95, 3.72, 3.08), trim, Vector3.ZERO, "DoorHead")
	for sx3 in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.12, 2.14, 0.16), Vector3(0.95 + float(sx3) * 0.58, 2.62, 3.08), trim, Vector3.ZERO, "DoorJamb")
	MeshFactory.sphere(g, 0.055, Vector3(0.52, 2.58, 3.14), steel, Vector3.ONE, 8, "Handle")
	MeshFactory.box(g, Vector3(0.34, 0.16, 0.24), Vector3(0.95, 3.94, 3.30), MeshFactory.mat(Color(1.0, 0.94, 0.80), 0.0, 0.40, Color(1.0, 0.82, 0.54), 7.0), Vector3.ZERO, "DoorLamp")
	MeshFactory.box(g, Vector3(1.35, 0.88, 0.10), Vector3(-2.45, 3.25, 3.06), Mats.warm_window(2.0), Vector3.ZERO, "Window")
	MeshFactory.box(g, Vector3(1.55, 1.06, 0.06), Vector3(-2.45, 3.25, 3.02), trim, Vector3.ZERO, "WindowFrame")
	MeshFactory.box(g, Vector3(0.10, 0.88, 1.35), Vector3(4.34, 3.25, -1.15), Mats.warm_window(1.7), Vector3.ZERO, "Window")
	MeshFactory.box(g, Vector3(0.06, 1.06, 1.55), Vector3(4.30, 3.25, -1.15), trim, Vector3.ZERO, "WindowFrame")
	MeshFactory.box(g, Vector3(1.10, 0.86, 0.08), Vector3(2.90, 3.30, 3.05), panel, Vector3.ZERO, "WindowDark")
	_lamp(g, Vector3(0.95, 3.80, 3.70), Color(1.0, 0.78, 0.46), 2.6 * night, 17.0)

	# --- porch and steps
	MeshFactory.box(g, Vector3(3.4, 0.16, 1.7), Vector3(0.95, 1.62, 3.95), Mats.snow_cap(), Vector3.ZERO, "PorchSnow")
	MeshFactory.box(g, Vector3(3.4, 0.10, 1.7), Vector3(0.95, 1.52, 3.95), timber, Vector3.ZERO, "Porch")
	for k in range(3):
		MeshFactory.box(g, Vector3(1.6, 0.12, 0.44), Vector3(0.95, 1.34 - float(k) * 0.34, 4.85 + float(k) * 0.40), timber, Vector3.ZERO, "Step")
	for sx4 in [-1.0, 1.0]:
		MeshFactory.cylinder(g, 0.055, 0.065, 1.10, Vector3(0.95 + float(sx4) * 1.62, 2.22, 4.62), steel, Vector3.ZERO, 6, "RailPost")
	MeshFactory.box(g, Vector3(3.3, 0.07, 0.07), Vector3(0.95, 2.76, 4.62), steel, Vector3.ZERO, "Rail")

	# --- roof antenna
	MeshFactory.cylinder(g, 0.045, 0.060, 6.20, Vector3(-3.30, 7.30, -1.10), steel, Vector3.ZERO, 6, "Antenna")
	MeshFactory.box(g, Vector3(1.10, 0.05, 0.05), Vector3(-3.30, 9.40, -1.10), steel, Vector3.ZERO, "AntennaArm")
	MeshFactory.sphere(g, 0.16, Vector3(-3.30, 10.44, -1.10), MeshFactory.mat(Color(1.0, 0.22, 0.14), 0.0, 0.40, Color(1.0, 0.12, 0.06), 7.0), Vector3.ONE, 8, "Beacon")
	_beam(g, Vector3(-3.30, 9.90, -1.10), Vector3(-6.60, 0.00, -4.20), 0.028, Mats.steel(), 4, "Stay")

	# --- anemometer mast
	var am := Node3D.new()
	am.name = "Anemometer"
	am.position = Vector3(-5.40, 0.0, 2.60)
	g.add_child(am)
	MeshFactory.cylinder(am, 0.05, 0.075, 5.40, Vector3(0.0, 2.70, 0.0), steel, Vector3.ZERO, 6, "Pole")
	for k in range(3):
		var a: float = TAU * float(k) / 3.0
		var dirx: float = cos(a)
		var dirz: float = sin(a)
		MeshFactory.box(am, Vector3(0.52, 0.035, 0.035), Vector3(dirx * 0.26, 5.34, dirz * 0.26), steel, Vector3(0.0, -a, 0.0), "Arm")
		MeshFactory.sphere(am, 0.085, Vector3(dirx * 0.52, 5.34, dirz * 0.52), dark, Vector3.ONE, 8, "Cup")
	MeshFactory.box(am, Vector3(0.16, 0.16, 0.16), Vector3(0.0, 5.42, 0.0), dark, Vector3.ZERO, "Hub")
	for k2 in range(4):
		MeshFactory.box(am, Vector3(0.14, 0.03, 0.05), Vector3(0.0, 4.20 - float(k2) * 0.26, 0.0), steel, Vector3(0.0, float(k2) * 0.4, 0.0), "Vane")

	# --- radiation shield (louvred screen)
	var sh := Node3D.new()
	sh.name = "Screen"
	sh.position = Vector3(-2.90, 0.0, 4.30)
	g.add_child(sh)
	MeshFactory.box(sh, Vector3(1.05, 0.06, 1.05), Vector3(0.0, 2.06, 0.0), snow, Vector3.ZERO, "ScreenSnow")
	for k3 in range(5):
		MeshFactory.box(sh, Vector3(1.02, 0.055, 1.02), Vector3(0.0, 1.90 - float(k3) * 0.17, 0.0), Mats.painted(Color(0.62, 0.64, 0.63), 0.86, 0.05), Vector3.ZERO, "Louvre")
	for sx5 in [-1.0, 1.0]:
		MeshFactory.cylinder(sh, 0.045, 0.05, 1.10, Vector3(float(sx5) * 0.40, 0.55, 0.40), steel, Vector3.ZERO, 6, "Leg")

	# --- snow depth stake with paint bands
	MeshFactory.cylinder(g, 0.045, 0.055, 4.00, Vector3(3.50, 2.00, 4.50), steel, Vector3.ZERO, 6, "Stake")
	for k4 in range(6):
		MeshFactory.cylinder(g, 0.052, 0.052, 0.22, Vector3(3.50, 0.50 + float(k4) * 0.62, 4.50),
			Mats.painted(Color(0.52, 0.10, 0.08) if k4 % 2 == 0 else Color(0.72, 0.72, 0.68), 0.80, 0.05), Vector3.ZERO, 6, "StakeBand")

	# --- drums, skis, shovel
	for k5 in range(3):
		MeshFactory.cylinder(g, 0.30, 0.30, 0.92, Vector3(5.30, 0.32, -2.20 + float(k5) * 0.72),
			Mats.painted(Color(0.24, 0.30, 0.24), 0.62, 0.35), Vector3(PI * 0.5, 0.0, 0.0), 12, "Drum")
	MeshFactory.box(g, Vector3(1.10, 0.12, 0.12), Vector3(5.30, 0.66, -1.48), steel, Vector3.ZERO, "DrumRack")
	for k6 in range(2):
		MeshFactory.box(g, Vector3(0.10, 0.05, 1.85), Vector3(-4.35 + float(k6) * 0.20, 0.52, 4.05),
			Mats.painted(Color(0.42, 0.34, 0.22), 0.90, 0.02), Vector3(0.10, 0.35, 0.24), "Ski")
	MeshFactory.cylinder(g, 0.035, 0.035, 1.30, Vector3(2.55, 0.62, 4.45), trim, Vector3(0.30, 0.0, 0.18), 6, "ShovelShaft")
	MeshFactory.box(g, Vector3(0.36, 0.42, 0.05), Vector3(2.68, 0.20, 4.62), steel, Vector3(0.30, 0.0, 0.18), "ShovelBlade")

# -------------------------------------------------------------- radio mast

static func _radio_mast(root: Node3D, night: float) -> void:
	var g := Node3D.new()
	g.name = "RadioMast"
	g.position = Vector3(296.0, 0.0, -286.0)
	root.add_child(g)

	var steel := Mats.steel()
	var rust := Mats.painted(Color(0.30, 0.19, 0.13), 0.86, 0.30)
	var snow := Mats.snow_cap()
	var red := MeshFactory.mat(Color(1.0, 0.20, 0.12), 0.0, 0.40, Color(1.0, 0.10, 0.05), 8.0)

	var height := 54.0
	var base_w := 2.9
	var top_w := 0.90

	# concrete footings
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			MeshFactory.box(g, Vector3(1.30, 0.70, 1.30), Vector3(float(sx) * base_w, 0.30, float(sz) * base_w),
				Mats.concrete(), Vector3.ZERO, "Footing")

	# four tapering legs
	for sx2 in [-1.0, 1.0]:
		for sz2 in [-1.0, 1.0]:
			_beam(g, Vector3(float(sx2) * base_w, 0.0, float(sz2) * base_w),
				Vector3(float(sx2) * top_w, height, float(sz2) * top_w), 0.15, steel, 6, "Leg")

	# horizontal rings
	var levels: Array = [0.0, 14.0, 28.0, 42.0, height]
	for li in range(levels.size()):
		var y: float = levels[li]
		var w: float = lerpf(base_w, top_w, y / height)
		MeshFactory.box(g, Vector3(w * 2.0, 0.12, 0.12), Vector3(0.0, y, w), steel, Vector3.ZERO, "Ring")
		MeshFactory.box(g, Vector3(w * 2.0, 0.12, 0.12), Vector3(0.0, y, -w), steel, Vector3.ZERO, "Ring")
		MeshFactory.box(g, Vector3(0.12, 0.12, w * 2.0), Vector3(w, y, 0.0), steel, Vector3.ZERO, "Ring")
		MeshFactory.box(g, Vector3(0.12, 0.12, w * 2.0), Vector3(-w, y, 0.0), steel, Vector3.ZERO, "Ring")

	# X bracing on the two long faces
	for bi in range(levels.size() - 1):
		var y0: float = levels[bi]
		var y1: float = levels[bi + 1]
		var w0: float = lerpf(base_w, top_w, y0 / height)
		var w1: float = lerpf(base_w, top_w, y1 / height)
		var flip: float = 1.0 if bi % 2 == 0 else -1.0
		for sz3 in [-1.0, 1.0]:
			var s3: float = float(sz3)
			_beam(g, Vector3(-w0, y0, s3 * w0), Vector3(w1 * flip, y1, s3 * w1), 0.070, rust, 4, "Brace")
			_beam(g, Vector3(w0, y0, s3 * w0), Vector3(-w1 * flip, y1, s3 * w1), 0.070, rust, 4, "Brace")

	# working platforms
	for py in [14.0, 42.0]:
		var pw: float = lerpf(base_w, top_w, float(py) / height)
		MeshFactory.box(g, Vector3(pw * 2.0 + 0.9, 0.14, pw * 2.0 + 0.9), Vector3(0.0, float(py) + 0.10, 0.0),
			Mats.painted(Color(0.16, 0.18, 0.19), 0.80, 0.25), Vector3.ZERO, "Deck")
		for k in range(4):
			var a: float = TAU * float(k) / 4.0 + 0.78
			MeshFactory.cylinder(g, 0.045, 0.045, 1.05, Vector3(cos(a) * (pw + 0.42), float(py) + 0.68, sin(a) * (pw + 0.42)), steel, Vector3.ZERO, 5, "RailPost")
	for k2 in range(4):
		var a2: float = TAU * float(k2) / 4.0 + 0.78
		var p2: Vector3 = Vector3(cos(a2) * 1.62, 43.68, sin(a2) * 1.62)
		var p3: Vector3 = Vector3(cos(a2 + PI * 0.5) * 1.62, 43.68, sin(a2 + PI * 0.5) * 1.62)
		_beam(g, p2, p3, 0.030, steel, 4, "Rail")

	# dish and horn
	MeshFactory.sphere(g, 1.70, Vector3(0.95, 44.60, 0.55), Mats.painted(Color(0.50, 0.53, 0.55), 0.55, 0.40), Vector3(1.0, 0.30, 1.0), 16, "Dish")
	MeshFactory.cylinder(g, 0.10, 0.10, 1.30, Vector3(0.95, 44.60, 0.55), steel, Vector3(0.9, 0.0, 0.0), 6, "DishArm")
	MeshFactory.sphere(g, 0.86, Vector3(-0.70, 30.20, -0.60), Mats.painted(Color(0.46, 0.49, 0.51), 0.60, 0.35), Vector3(1.0, 0.55, 1.0), 12, "DishLow")

	# obstruction beacons
	for by in [14.0, 42.0, height]:
		MeshFactory.sphere(g, 0.24, Vector3(lerpf(base_w, top_w, float(by) / height), float(by) + 0.42, 0.0), red, Vector3.ONE, 8, "Beacon")

	# climbing ladder
	for sx3 in [-1.0, 1.0]:
		_beam(g, Vector3(float(sx3) * 0.34, 0.0, 3.30), Vector3(float(sx3) * 0.34, 41.0, 1.35), 0.040, steel, 4, "Ladder")
	for k3 in range(11):
		var t3: float = float(k3) / 10.0
		var lx: float = 0.34
		var lz: float = lerpf(3.30, 1.35, t3)
		var ly: float = t3 * 41.0
		MeshFactory.box(g, Vector3(lx * 2.0, 0.035, 0.035), Vector3(0.0, ly, lz), steel, Vector3.ZERO, "Rung")

	# guy wires to three anchors
	for k4 in range(3):
		var ga: float = TAU * float(k4) / 3.0 + 0.42
		var anchor: Vector3 = Vector3(cos(ga) * 27.0, 0.0, sin(ga) * 27.0)
		MeshFactory.box(g, Vector3(1.5, 0.75, 1.5), anchor + Vector3(0.0, 0.32, 0.0), Mats.concrete(), Vector3.ZERO, "Anchor")
		_beam(g, Vector3(cos(ga) * 0.95, height - 3.0, sin(ga) * 0.95), anchor + Vector3(0.0, 0.65, 0.0), 0.032, steel, 4, "Guy")

	# equipment hut at the base
	var hut := Node3D.new()
	hut.name = "MastHut"
	hut.position = Vector3(6.20, 0.0, 5.20)
	hut.rotation.y = -0.35
	g.add_child(hut)
	MeshFactory.box(hut, Vector3(4.20, 2.60, 3.40), Vector3(0.0, 1.30, 0.0), Mats.painted(Color(0.20, 0.24, 0.25), 0.80, 0.15), Vector3.ZERO, "Hut")
	MeshFactory.box(hut, Vector3(4.30, 0.26, 3.50), Vector3(0.0, 0.14, 0.0), Mats.painted(Color(0.10, 0.12, 0.13), 0.85, 0.10), Vector3.ZERO, "Skirt")
	MeshFactory.box(hut, Vector3(4.60, 0.20, 3.80), Vector3(0.0, 2.70, 0.0), Mats.painted(Color(0.12, 0.14, 0.15), 0.82, 0.15), Vector3.ZERO, "Roof")
	MeshFactory.box(hut, Vector3(4.60, 0.14, 3.80), Vector3(0.0, 2.84, 0.0), snow, Vector3.ZERO, "RoofSnow")
	MeshFactory.box(hut, Vector3(1.10, 0.70, 0.10), Vector3(-1.10, 1.76, 1.72), Mats.warm_window(1.6), Vector3.ZERO, "Window")
	MeshFactory.box(hut, Vector3(0.90, 1.90, 0.10), Vector3(1.05, 0.98, 1.72), Mats.painted(Color(0.14, 0.16, 0.17), 0.80, 0.20), Vector3.ZERO, "Door")
	MeshFactory.cylinder(hut, 0.10, 0.12, 3.40, Vector3(-1.80, 4.10, -1.20), steel, Vector3.ZERO, 6, "Aerial")
	for k5 in range(3):
		MeshFactory.box(hut, Vector3(0.10, 0.10, 2.20), Vector3(0.0, 0.10, 2.40 + float(k5) * 0.30), steel, Vector3.ZERO, "Conduit")
	_lamp(g, Vector3(5.30, 2.60, 3.90), Color(1.0, 0.80, 0.50), 1.5 * night, 12.0)

# --------------------------------------------------------------- small props

static func _drift_fence(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "DriftFence"
	g.position = Vector3(-244.0, 0.0, 126.0)
	g.rotation.y = 0.12
	root.add_child(g)
	var post := Mats.painted(Color(0.26, 0.22, 0.17), 0.92, 0.02)
	var slat := Mats.painted(Color(0.32, 0.28, 0.22), 0.94, 0.0)
	for i in range(9):
		var x: float = -13.0 + float(i) * 3.25
		MeshFactory.cylinder(g, 0.075, 0.095, 2.60, Vector3(x, 1.30, 0.0), post, Vector3.ZERO, 6, "Post")
	for k in range(5):
		var y: float = 0.46 + float(k) * 0.44
		MeshFactory.box(g, Vector3(26.4, 0.17, 0.05), Vector3(0.0, y, 0.07), slat, Vector3(0.0, 0.0, 0.02), "Slat")
	MeshFactory.box(g, Vector3(26.6, 0.10, 0.30), Vector3(0.0, 2.46, 0.05), Mats.snow_cap(), Vector3.ZERO, "FenceSnow")

static func _marker_line(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "MarkerLine"
	root.add_child(g)
	var pole := Mats.painted(Color(0.34, 0.26, 0.18), 0.90, 0.02)
	var flag := Mats.painted(Color(0.62, 0.26, 0.08), 0.75, 0.05)
	var pts: Array = [
		Vector3(-182.0, 0.0, 124.0),
		Vector3(-206.0, 0.0, 119.0),
		Vector3(-232.0, 0.0, 110.0),
		Vector3(-262.0, 0.0, 98.0),
		Vector3(-296.0, 0.0, 84.0),
		Vector3(-336.0, 0.0, 62.0),
		Vector3(-388.0, 0.0, 30.0),
	]
	for item in pts:
		var p: Vector3 = item
		var lean: float = 0.05
		MeshFactory.cylinder(g, 0.045, 0.060, 4.20, p + Vector3(0.0, 2.10, 0.0), pole, Vector3(lean, 0.0, lean * 0.7), 6, "Marker")
		MeshFactory.box(g, Vector3(0.30, 0.34, 0.03), p + Vector3(0.20, 3.92, 0.15), flag, Vector3(0.0, 0.6, 0.1), "Flag")
		MeshFactory.box(g, Vector3(0.14, 0.42, 0.14), p + Vector3(0.0, 3.98, 0.0), Mats.painted(Color(0.72, 0.72, 0.68), 0.80, 0.05), Vector3(0.0, 0.0, 0.05), "Band")

static func _fuel_cache(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "FuelCache"
	g.position = Vector3(-176.0, 0.0, -24.0)
	g.rotation.y = 0.28
	root.add_child(g)
	var drum := Mats.painted(Color(0.22, 0.27, 0.22), 0.62, 0.38)
	var rust := Mats.painted(Color(0.34, 0.20, 0.13), 0.86, 0.25)
	var steel := Mats.steel()
	MeshFactory.box(g, Vector3(6.4, 0.20, 4.6), Vector3(0.0, 0.10, 0.0), Mats.concrete(), Vector3.ZERO, "Pad")
	for i in range(3):
		for j in range(2):
			var x: float = -1.90 + float(i) * 1.85
			var z: float = -1.05 + float(j) * 2.10
			MeshFactory.cylinder(g, 0.30, 0.30, 0.90, Vector3(x, 0.32, z), drum, Vector3(PI * 0.5, 0.0, 0.0), 12, "Drum")
			MeshFactory.cylinder(g, 0.31, 0.31, 0.07, Vector3(x, 0.32, z - 0.30), steel, Vector3(PI * 0.5, 0.0, 0.0), 12, "DrumBand")
	MeshFactory.cylinder(g, 0.30, 0.30, 0.90, Vector3(1.05, 0.78, -1.05), rust, Vector3.ZERO, 12, "DrumUp")
	MeshFactory.box(g, Vector3(0.60, 0.10, 0.60), Vector3(1.05, 1.24, -1.05), Mats.snow_cap(), Vector3.ZERO, "DrumSnow")
	# hose reel
	MeshFactory.cylinder(g, 0.36, 0.36, 0.30, Vector3(2.55, 0.52, 1.30), steel, Vector3(0.0, 0.0, PI * 0.5), 12, "Reel")
	MeshFactory.torus(g, 0.30, 0.44, Vector3(2.55, 0.52, 1.30), Mats.painted(Color(0.10, 0.11, 0.11), 0.85, 0.10), Vector3(0.0, 0.0, PI * 0.5), "HoseCoil")
	MeshFactory.box(g, Vector3(0.10, 0.90, 0.10), Vector3(2.55, 0.90, 1.30), steel, Vector3.ZERO, "ReelStand")

static func _snowcat(root: Node3D, pos: Vector3, yaw: float, night: float) -> void:
	var g := Node3D.new()
	g.name = "Snowcat"
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	var body := Mats.painted(Color(0.26, 0.28, 0.25), 0.78, 0.20)
	var dark := Mats.painted(Color(0.085, 0.095, 0.100), 0.72, 0.30)
	var steel := Mats.steel()
	for sx in [-1.0, 1.0]:
		var s: float = float(sx)
		MeshFactory.box(g, Vector3(0.80, 1.00, 4.70), Vector3(s * 1.34, 0.54, 0.0), dark, Vector3.ZERO, "Track")
		MeshFactory.box(g, Vector3(0.60, 0.34, 4.30), Vector3(s * 1.34, 0.28, 0.0), Mats.painted(Color(0.14, 0.15, 0.16), 0.90, 0.15), Vector3.ZERO, "Skirt")
		for wz in [-1.55, 1.55]:
			var wzf: float = float(wz)
			MeshFactory.cylinder(g, 0.44, 0.44, 0.74, Vector3(s * 1.34, 0.62, wzf), dark, Vector3(0.0, 0.0, PI * 0.5), 10, "Sprocket")
			MeshFactory.box(g, Vector3(0.78, 0.10, 0.30), Vector3(s * 1.34, 1.06, wzf), steel, Vector3.ZERO, "Fender")
	MeshFactory.box(g, Vector3(2.60, 1.05, 5.10), Vector3(0.0, 1.42, 0.0), body, Vector3.ZERO, "Hull")
	MeshFactory.box(g, Vector3(2.30, 1.35, 2.40), Vector3(0.0, 2.28, -0.90), body, Vector3.ZERO, "Cab")
	MeshFactory.box(g, Vector3(2.10, 0.78, 0.10), Vector3(0.0, 2.44, 0.28), MeshFactory.glass(Color(0.26, 0.40, 0.46, 0.5)), Vector3.ZERO, "Glass")
	for sx2 in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.08, 0.72, 1.90), Vector3(float(sx2) * 1.16, 2.44, -0.90), MeshFactory.glass(Color(0.26, 0.40, 0.46, 0.5)), Vector3.ZERO, "SideGlass")
	MeshFactory.box(g, Vector3(2.50, 0.14, 2.60), Vector3(0.0, 3.02, -0.90), Mats.snow_cap(), Vector3.ZERO, "CabSnow")
	MeshFactory.cylinder(g, 0.10, 0.12, 1.30, Vector3(-1.00, 3.20, 0.60), dark, Vector3.ZERO, 6, "Stack")
	for sx3 in [-1.0, 1.0]:
		MeshFactory.box(g, Vector3(0.42, 0.24, 0.10), Vector3(float(sx3) * 0.82, 1.62, 2.58),
			MeshFactory.mat(Color(1.0, 0.92, 0.76), 0.0, 0.40, Color(1.0, 0.85, 0.60), 6.0), Vector3.ZERO, "Headlight")
	MeshFactory.box(g, Vector3(0.10, 0.10, 3.0), Vector3(-1.30, 2.20, -0.20), steel, Vector3.ZERO, "Rack")
	MeshFactory.cylinder(g, 0.30, 0.30, 0.86, Vector3(-1.30, 2.60, 0.60), Mats.painted(Color(0.24, 0.30, 0.24), 0.62, 0.35), Vector3.ZERO, 10, "RoofDrum")
	MeshFactory.cylinder(g, 0.035, 0.035, 3.40, Vector3(1.10, 4.10, -1.90), steel, Vector3(0.06, 0.0, 0.05), 5, "Whip")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.58)
	l.light_energy = 1.4 * night
	l.omni_range = 9.0
	l.shadow_enabled = false
	l.position = Vector3(0.0, 1.6, 2.9)
	g.add_child(l)

static func _foreground(root: Node3D, rng: RandomNumberGenerator, night: float) -> void:
	# cargo sled with lashed crates, east apron edge
	var s := Node3D.new()
	s.name = "CargoSled"
	s.position = Vector3(184.0, 0.0, 132.0)
	s.rotation.y = -0.46
	root.add_child(s)
	var runner := Mats.painted(Color(0.24, 0.20, 0.16), 0.88, 0.05)
	var bed := Mats.painted(Color(0.30, 0.26, 0.19), 0.92, 0.02)
	for sx in [-1.0, 1.0]:
		MeshFactory.box(s, Vector3(0.16, 0.20, 5.20), Vector3(float(sx) * 0.92, 0.14, 0.0), runner, Vector3(0.0, 0.0, 0.0), "Runner")
		MeshFactory.box(s, Vector3(0.20, 0.30, 0.40), Vector3(float(sx) * 0.92, 0.34, 2.50), runner, Vector3(-0.55, 0.0, 0.0), "RunnerTip")
	for i in range(5):
		MeshFactory.box(s, Vector3(2.10, 0.10, 0.14), Vector3(0.0, 0.34, -2.10 + float(i) * 1.05), bed, Vector3.ZERO, "Deck")
	for i2 in range(4):
		var sz: float = -1.75 + float(i2) * 1.15
		MeshFactory.box(s, Vector3(1.70, 0.70, 0.92), Vector3(rng.randf_range(-0.10, 0.10), 0.76, sz), bed, Vector3(0.0, rng.randf_range(-0.06, 0.06), 0.0), "Crate")
	MeshFactory.box(s, Vector3(1.90, 0.10, 0.10), Vector3(0.0, 1.22, -0.60), Mats.painted(Color(0.18, 0.19, 0.16), 0.92, 0.0), Vector3.ZERO, "Lash")
	MeshFactory.box(s, Vector3(1.90, 0.10, 0.10), Vector3(0.0, 1.22, 0.92), Mats.painted(Color(0.18, 0.19, 0.16), 0.92, 0.0), Vector3.ZERO, "Lash")
	MeshFactory.box(s, Vector3(2.00, 0.09, 3.20), Vector3(0.0, 1.16, 0.10), Mats.canvas(), Vector3(0.0, 0.0, 0.03), "Tarp")

	# quarried ice-block stack, east of the apron
	var q := Node3D.new()
	q.name = "IceQuarry"
	q.position = Vector3(206.0, 0.0, 46.0)
	q.rotation.y = 0.80
	root.add_child(q)
	var block := Mats.painted(Color(0.52, 0.66, 0.76), 0.42, 0.10)
	var blue := Mats.painted(Color(0.30, 0.46, 0.58), 0.30, 0.14)
	var layout: Array = [
		[Vector3(-1.05, 0.30, -0.10), Vector3(1.30, 0.58, 1.05), 0.0],
		[Vector3(0.55, 0.30, -0.10), Vector3(1.30, 0.58, 1.05), 0.0],
		[Vector3(-0.30, 0.88, -0.05), Vector3(1.34, 0.58, 1.10), 0.04],
		[Vector3(1.72, 0.30, 0.92), Vector3(1.20, 0.56, 1.00), -0.07],
		[Vector3(-1.90, 0.30, 1.10), Vector3(1.24, 0.52, 1.02), 0.10],
	]
	for item in layout:
		var p: Vector3 = item[0]
		var sz2: Vector3 = item[1]
		var yaw: float = item[2]
		MeshFactory.box(q, sz2, p, block, Vector3(0.0, yaw, 0.0), "IceBlock")
		MeshFactory.box(q, Vector3(sz2.x * 1.02, 0.07, sz2.z * 1.02), p + Vector3(0.0, sz2.y * 0.5, 0.0), Mats.snow_cap(), Vector3(0.0, yaw, 0.0), "IceSnow")
	MeshFactory.box(q, Vector3(1.10, 0.05, 0.70), Vector3(-0.30, 1.20, -0.05), blue, Vector3(0.0, 0.06, 0.0), "Lid")
	MeshFactory.cylinder(q, 0.035, 0.035, 1.40, Vector3(1.70, 0.90, 0.92), Mats.steel(), Vector3(0.42, 0.20, 0.10), 5, "Saw")
	MeshFactory.box(q, Vector3(0.08, 0.62, 0.08), Vector3(-1.55, 0.32, 1.85), Mats.painted(Color(0.34, 0.26, 0.18), 0.90, 0.02), Vector3(0.0, 0.0, 0.12), "Bar")
	MeshFactory.box(q, Vector3(0.60, 0.06, 0.06), Vector3(-1.55, 0.90, 1.85), Mats.painted(Color(0.34, 0.26, 0.18), 0.90, 0.02), Vector3(0.0, 0.3, 0.12), "BarHandle")

	# cable reel, north-west apron edge
	var c := Node3D.new()
	c.name = "CableReel"
	c.position = Vector3(168.0, 0.0, -44.0)
	c.rotation.y = 0.22
	root.add_child(c)
	for sx2 in [-1.0, 1.0]:
		MeshFactory.cylinder(c, 0.95, 0.95, 0.12, Vector3(float(sx2) * 0.55, 0.98, 0.0), Mats.painted(Color(0.22, 0.20, 0.16), 0.90, 0.02), Vector3(0.0, 0.0, PI * 0.5), 16, "Cheek")
	MeshFactory.cylinder(c, 0.68, 0.68, 1.00, Vector3(0.0, 0.98, 0.0), Mats.painted(Color(0.12, 0.13, 0.13), 0.80, 0.10), Vector3(0.0, 0.0, PI * 0.5), 14, "Spool")
	MeshFactory.box(c, Vector3(0.14, 0.98, 0.14), Vector3(-1.05, 0.45, 0.0), Mats.steel(), Vector3.ZERO, "Stand")
	MeshFactory.box(c, Vector3(0.14, 0.98, 0.14), Vector3(1.05, 0.45, 0.0), Mats.steel(), Vector3.ZERO, "Stand")
	MeshFactory.torus(c, 0.60, 0.74, Vector3(1.30, 0.10, 0.55), Mats.painted(Color(0.10, 0.11, 0.11), 0.85, 0.10), Vector3(PI * 0.5, 0.0, 0.0), "Coil")

	# scattered drums and a tarped pile on the west edge
	var d := Node3D.new()
	d.name = "EdgeJunk"
	d.position = Vector3(-174.0, 0.0, 62.0)
	d.rotation.y = -0.30
	root.add_child(d)
	for i in range(3):
		var a: float = TAU * float(i) / 3.0
		MeshFactory.cylinder(d, 0.30, 0.30, 0.90, Vector3(cos(a) * 1.15, 0.32, sin(a) * 1.15),
			Mats.painted(Color(0.22, 0.27, 0.22), 0.62, 0.38), Vector3(PI * 0.5, a, 0.0), 12, "Drum")
	MeshFactory.box(d, Vector3(2.60, 0.90, 2.10), Vector3(0.0, 0.46, 3.10), Mats.painted(Color(0.24, 0.26, 0.22), 0.94, 0.0), Vector3.ZERO, "Pile")
	MeshFactory.box(d, Vector3(2.70, 0.10, 2.20), Vector3(0.0, 0.94, 3.10), Mats.snow_cap(), Vector3.ZERO, "PileSnow")
	MeshFactory.box(d, Vector3(0.60, 0.52, 0.44), Vector3(0.90, 0.26, 4.30), Mats.painted(Color(0.32, 0.22, 0.14), 0.85, 0.05), Vector3(0.0, 0.4, 0.0), "Crate")
	var work := OmniLight3D.new()
	work.light_color = Color(1.0, 0.80, 0.52)
	work.light_energy = 1.0 * night
	work.omni_range = 8.0
	work.shadow_enabled = false
	work.position = Vector3(1.8, 1.4, 1.0)
	d.add_child(work)

# ------------------------------------------------------------------ aurora

static func _aurora(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Aurora"
	root.add_child(g)
	var tex := _aurora_gradient()
	var green := _aurora_mat(tex, Color(0.24, 1.0, 0.58, 0.55))
	var teal := _aurora_mat(tex, Color(0.30, 0.88, 0.94, 0.30))
	var violet := _aurora_mat(tex, Color(0.62, 0.34, 0.92, 0.18))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_curtain_band(g, quad, green, Vector3(40.0, 540.0, -1550.0), 2400.0, 430.0, -0.05)
	_curtain_band(g, quad, teal, Vector3(-300.0, 760.0, -1500.0), 1700.0, 300.0, 0.07)
	_curtain_band(g, quad, violet, Vector3(1500.0, 520.0, 420.0), 1400.0, 330.0, -0.10)
	_curtain_band(g, quad, teal, Vector3(-1430.0, 480.0, -520.0), 1400.0, 300.0, 0.05)
	# low airglow haze so the aurora meets the horizon
	var haze := _aurora_mat(MeshFactory.tex("res://textures/smoke.png"), Color(0.14, 0.55, 0.46, 0.10))
	var glow := MeshFactory.mesh(g, quad, haze, Vector3(0.0, 210.0, -1480.0), Vector3.ZERO, Vector3(3400.0, 260.0, 1.0), "Airglow")
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _curtain_band(parent: Node3D, quad: QuadMesh, mat: Material, centre: Vector3, span: float, height: float, lean: float) -> void:
	var phi: float = atan2(-centre.x, -centre.z)
	var dir: Vector3 = Vector3(cos(phi), 0.0, -sin(phi))
	var count: int = 7
	for i in range(count):
		var t: float = float(i) / float(count - 1) - 0.5
		var p: Vector3 = centre + dir * (t * span)
		var w: float = span / float(count) * 1.70
		var h: float = height * (0.74 + 0.40 * sin(float(i) * 0.92 + 1.25))
		p.y += height * 0.10 * sin(float(i) * 1.7 + 0.4)
		var q := MeshFactory.mesh(parent, quad, mat, p, Vector3(0.0, phi, lean), Vector3(w, h, 1.0), "Curtain")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# vertical ray structure inside the band
	for j in range(6):
		var t2: float = float(j) / 5.0 - 0.5
		var p2: Vector3 = centre + dir * (t2 * span * 1.02)
		var h2: float = height * (0.92 + 0.46 * float(j % 3))
		p2.y += h2 * 0.16
		var q2 := MeshFactory.mesh(parent, quad, mat, p2, Vector3(0.0, phi, lean * 1.4), Vector3(span * 0.052, h2 * 1.30, 1.0), "Ray")
		q2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _aurora_mat(tex: Texture2D, colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = colour
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m

static func _aurora_gradient() -> Texture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.14))
	grad.add_point(0.42, Color(1.0, 1.0, 1.0, 0.32))
	grad.add_point(0.80, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.93, Color(1.0, 1.0, 1.0, 0.55))
	var t := GradientTexture2D.new()
	t.gradient = grad
	t.width = 8
	t.height = 128
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	return t

# ------------------------------------------------------------------ helpers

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

static func _beam(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material, sides: int, nm: String) -> void:
	var d: Vector3 = b - a
	var length: float = d.length()
	if length < 0.0001:
		return
	var mi := MeshFactory.cylinder(parent, radius, radius, length, (a + b) * 0.5, material, Vector3.ZERO, sides, nm)
	var dir: Vector3 = d / length
	if dir.dot(Vector3.UP) < -0.9995:
		mi.basis = Basis(Vector3.RIGHT, PI)
	elif dir.dot(Vector3.UP) > 0.9995:
		mi.basis = Basis()
	else:
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func _plume(parent: Node3D, pos: Vector3, scale: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := MeshFactory.unshaded_billboard(MeshFactory.tex("res://textures/smoke.png"), Color(0.62, 0.70, 0.78, 0.20))
	for i in range(4):
		var t: float = float(i) / 3.0
		var s: float = scale * (0.9 + t * 1.9)
		var puff := MeshFactory.mesh(parent, quad, mat, pos + Vector3(0.30 * t, 0.35 + t * 2.4, -0.20 * t),
			Vector3.ZERO, Vector3(s, s * 1.25, 1.0), "Plume")
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
