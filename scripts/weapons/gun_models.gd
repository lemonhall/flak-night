class_name GunModels
extends RefCounted
## Procedural 35mm twin / 35mm quad / 57mm AA mounts.
## Hulls are lofted rounded boxes so they do not read as plain cubes.

static func build(id: String, rig: Node3D) -> Dictionary:
	var base := Node3D.new()
	base.name = "Base"
	rig.add_child(base)
	_common_base(base)

	var yaw := Node3D.new()
	yaw.name = "Yaw"
	yaw.position = Vector3(0, 1.0, 0)
	rig.add_child(yaw)

	var pitch := Node3D.new()
	pitch.name = "Pitch"
	pitch.position = Vector3(0, 0.88, -0.1)
	yaw.add_child(pitch)

	var barrels: Array = []
	match id:
		"quad35":
			_build_quad(yaw, pitch, barrels)
		"s57":
			_build_57(yaw, pitch, barrels)
		_:
			_build_twin(yaw, pitch, barrels)

	var cam := Node3D.new()
	cam.name = "CamAnchor"
	match id:
		"quad35": cam.position = Vector3(0.55, 1.55, 2.60)
		"s57": cam.position = Vector3(0.42, 1.50, 2.35)
		_: cam.position = Vector3(0.50, 1.55, 2.45)
	yaw.add_child(cam)

	var muzzles: Array = []
	for b in barrels:
		muzzles.append(b["marker"])
	return {
		"yaw": yaw,
		"pitch": pitch,
		"cam_anchor": cam,
		"barrels": barrels,
		"muzzles": muzzles,
	}

# ------------------------------------------------------------------ shared
static func _common_base(base: Node3D) -> void:
	MeshFactory.box(base, Vector3(5.0, 0.20, 5.0), Vector3(0, 0.10, 0), Mats.gun_dark(), Vector3.ZERO, "Deck")
	MeshFactory.box(base, Vector3(4.6, 0.03, 4.6), Vector3(0, 0.215, 0), Mats.painted(Color(0.09, 0.10, 0.095), 0.8, 0.2), Vector3.ZERO, "DeckPlate")
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var dir := Vector3(cos(a), 0, sin(a))
		MeshFactory.box(base, Vector3(2.9, 0.14, 0.26), dir * 1.35 + Vector3(0, 0.32, 0), Mats.gun_metal(), Vector3(0, -a, 0), "Outrigger")
		MeshFactory.cylinder(base, 0.28, 0.34, 0.1, dir * 2.7 + Vector3(0, 0.05, 0), Mats.steel(), Vector3.ZERO, 10, "Pad")
		MeshFactory.cylinder(base, 0.09, 0.13, 0.28, dir * 2.7 + Vector3(0, 0.22, 0), Mats.steel(), Vector3.ZERO, 8, "Jack")
	MeshFactory.cylinder(base, 0.52, 0.82, 0.95, Vector3(0, 0.62, 0), Mats.gun_metal(), Vector3.ZERO, 22, "Pedestal")
	MeshFactory.cylinder(base, 0.40, 0.40, 0.14, Vector3(0, 1.10, 0), Mats.gun_dark(), Vector3.ZERO, 22, "Race")
	for i in 8:
		var a := TAU * i / 8.0
		MeshFactory.cylinder(base, 0.035, 0.035, 0.05, Vector3(cos(a) * 0.86, 0.62, sin(a) * 0.86), Mats.steel(), Vector3(PI * 0.5, 0, 0), 6, "Bolt")
	MeshFactory.cylinder(base, 0.05, 0.05, 1.5, Vector3(0.62, 0.72, 0.30), Mats.painted(Color(0.04, 0.04, 0.04), 0.9, 0.05), Vector3(0.2, 0, 0.28), 6, "Cable")
	MeshFactory.box(base, Vector3(0.55, 0.3, 0.28), Vector3(-1.55, 0.36, 1.55), Mats.painted(Color(0.16, 0.19, 0.13), 0.75, 0.25), Vector3(0, 0.4, 0), "Toolbox")
	MeshFactory.box(base, Vector3(1.0, 0.02, 0.6), Vector3(1.4, 0.23, 1.4), Mats.snow_cap(), Vector3.ZERO, "BaseSnow")
	# gunner step and handrail behind the mount
	MeshFactory.box(base, Vector3(2.2, 0.09, 0.7), Vector3(0, 0.26, 1.95), Mats.gun_dark(), Vector3.ZERO, "Step")
	for side in [-1.0, 1.0]:
		MeshFactory.cylinder(base, 0.03, 0.03, 0.95, Vector3(side * 1.0, 0.72, 2.2), Mats.steel(), Vector3.ZERO, 6, "RailPost")
	MeshFactory.cylinder(base, 0.03, 0.03, 2.0, Vector3(0, 1.18, 2.2), Mats.steel(), Vector3(0, 0, PI * 0.5), 6, "Rail")

static func _rounded_ring(y: float, hx: float, hz: float, r: float, seg := 3) -> Array:
	var pts: Array = []
	var corners := [
		Vector2(hx - r, hz - r), Vector2(-hx + r, hz - r),
		Vector2(-hx + r, -hz + r), Vector2(hx - r, -hz + r),
	]
	var starts := [0.0, PI * 0.5, PI, PI * 1.5]
	for c in 4:
		for i in seg + 1:
			var a: float = starts[c] + (PI * 0.5) * float(i) / float(seg)
			pts.append(Vector3(corners[c].x + cos(a) * r, y, corners[c].y + sin(a) * r))
	return pts

static func _turret_shell(parent: Node3D, hx: float, hz: float, height: float, mat: Material, nm := "Hull") -> void:
	var rings: Array = []
	rings.append(_rounded_ring(0.0, hx * 0.88, hz * 0.88, 0.16))
	rings.append(_rounded_ring(height * 0.18, hx, hz, 0.20))
	rings.append(_rounded_ring(height * 0.72, hx * 0.98, hz * 0.96, 0.19))
	rings.append(_rounded_ring(height, hx * 0.78, hz * 0.74, 0.14))
	var mesh := MeshFactory.loft(rings, false, true)
	MeshFactory.mesh(parent, mesh, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, nm)
	# weld seams / ribs
	for i in 3:
		var z := -hz * 0.55 + i * hz * 0.55
		MeshFactory.box(parent, Vector3(hx * 1.92, 0.03, 0.03), Vector3(0, height * 0.42, z), Mats.painted(Color(0.10, 0.11, 0.09), 0.8, 0.3), Vector3.ZERO, "Seam")

static func _seat(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var pad := Mats.painted(Color(0.075, 0.07, 0.062), 0.95, 0.02)
	MeshFactory.cylinder(g, 0.05, 0.07, 0.42, Vector3(0, 0.21, 0), Mats.steel(), Vector3.ZERO, 8, "Post")
	MeshFactory.box(g, Vector3(0.48, 0.07, 0.46), Vector3(0, 0.45, 0), pad, Vector3.ZERO, "Cushion")
	MeshFactory.box(g, Vector3(0.48, 0.46, 0.06), Vector3(0, 0.69, 0.21), pad, Vector3(-0.16, 0, 0), "Back")
	MeshFactory.box(g, Vector3(0.56, 0.035, 0.52), Vector3(0, 0.41, 0), Mats.gun_dark(), Vector3.ZERO, "SeatFrame")
	MeshFactory.box(g, Vector3(0.4, 0.04, 0.3), Vector3(0, 0.12, -0.28), Mats.steel(), Vector3.ZERO, "Footrest")

static func _wheel(parent: Node3D, pos: Vector3, rot: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation = rot
	parent.add_child(g)
	MeshFactory.torus(g, 0.15, 0.21, Vector3.ZERO, Mats.gun_dark(), Vector3.ZERO, "Rim")
	MeshFactory.box(g, Vector3(0.42, 0.025, 0.03), Vector3.ZERO, Mats.steel(), Vector3.ZERO, "SpokeA")
	MeshFactory.box(g, Vector3(0.03, 0.025, 0.42), Vector3.ZERO, Mats.steel(), Vector3.ZERO, "SpokeB")
	MeshFactory.cylinder(g, 0.035, 0.035, 0.16, Vector3(0, 0.12, 0), Mats.gun_dark(), Vector3.ZERO, 8, "Hub")
	MeshFactory.cylinder(g, 0.02, 0.02, 0.16, Vector3(0.17, 0.05, 0), Mats.steel(), Vector3(0, 0, 0.6), 6, "Handle")

static func _ammo(parent: Node3D, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	parent.add_child(g)
	var olive := Mats.painted(Color(0.17, 0.19, 0.13), 0.72, 0.28)
	MeshFactory.box(g, size, Vector3(0, size.y * 0.5, 0), olive, Vector3.ZERO, "AmmoBox")
	MeshFactory.box(g, Vector3(size.x + 0.03, 0.05, size.z + 0.03), Vector3(0, size.y + 0.02, 0), Mats.painted(Color(0.22, 0.24, 0.16), 0.7, 0.25), Vector3.ZERO, "Lid")
	MeshFactory.box(g, Vector3(0.05, size.y * 0.9, 0.06), Vector3(-size.x * 0.35, size.y * 0.5, size.z * 0.5 + 0.03), Mats.steel(), Vector3.ZERO, "Latch")
	MeshFactory.box(g, Vector3(0.05, size.y * 0.9, 0.06), Vector3(size.x * 0.35, size.y * 0.5, size.z * 0.5 + 0.03), Mats.steel(), Vector3.ZERO, "Latch")
	MeshFactory.box(g, Vector3(0.16, 0.12, 0.72), Vector3(0, size.y * 0.72, -size.z * 0.5 - 0.3), Mats.gun_dark(), Vector3(0.18, 0, 0), "Feed")
	MeshFactory.box(g, Vector3(size.x * 0.9, 0.02, size.z * 0.9), Vector3(0, size.y + 0.06, 0), Mats.snow_cap(), Vector3.ZERO, "Snow")
	MeshFactory.box(g, Vector3(size.x + 0.02, 0.06, 0.05), Vector3(0, size.y * 0.55, size.z * 0.5 + 0.02), Mats.painted(Color(0.55, 0.48, 0.18), 0.8, 0.2), Vector3.ZERO, "Stencil")

static func _make_barrel(parent: Node3D, x: float, y: float, z: float, length: float, radius: float) -> Dictionary:
	var node := Node3D.new()
	node.name = "Barrel"
	node.position = Vector3(x, y, z)
	parent.add_child(node)
	MeshFactory.box(node, Vector3(radius * 3.2, radius * 3.2, 0.62), Vector3(0, 0, -0.12), Mats.gun_dark(), Vector3.ZERO, "Breech")
	# recoil sleeve with ribs
	MeshFactory.cylinder(node, radius * 1.95, radius * 1.95, 1.05, Vector3(0, 0, -0.85), Mats.gun_dark(), Vector3(PI * 0.5, 0, 0), 16, "Sleeve")
	for i in 3:
		MeshFactory.cylinder(node, radius * 2.15, radius * 2.15, 0.06, Vector3(0, 0, -0.55 - i * 0.28), Mats.gun_metal(), Vector3(PI * 0.5, 0, 0), 16, "SleeveRib")
	# barrel tube, slightly tapered
	MeshFactory.cylinder(node, radius * 0.88, radius * 1.06, length, Vector3(0, 0, -length * 0.5 - 0.5), Mats.gun_metal(), Vector3(PI * 0.5, 0, 0), 18, "Tube")
	# cooling rings near the breech
	for i in 4:
		MeshFactory.cylinder(node, radius * 1.12, radius * 1.12, 0.05, Vector3(0, 0, -1.45 - i * 0.16), Mats.gun_dark(), Vector3(PI * 0.5, 0, 0), 16, "CoolRing")
	# muzzle brake with side slots
	MeshFactory.cylinder(node, radius * 1.55, radius * 1.55, 0.42, Vector3(0, 0, -length - 0.62), Mats.gun_dark(), Vector3(PI * 0.5, 0, 0), 16, "Brake")
	for i in 3:
		MeshFactory.box(node, Vector3(radius * 3.3, 0.035, 0.11), Vector3(0, 0, -length - 0.62 - 0.12 + i * 0.12), Mats.painted(Color(0.02, 0.02, 0.02), 0.9, 0.4), Vector3.ZERO, "BrakeSlot")
	MeshFactory.cylinder(node, radius * 1.18, radius * 1.18, 0.1, Vector3(0, 0, -length - 0.42), Mats.steel(), Vector3(PI * 0.5, 0, 0), 16, "Collar")
	# gas / recoil spring above the tube
	MeshFactory.cylinder(node, 0.035, 0.035, 1.2, Vector3(0, radius * 1.75, -1.0), Mats.steel(), Vector3(PI * 0.5, 0, 0), 8, "SpringRod")
	var marker := Marker3D.new()
	marker.name = "Muzzle"
	marker.position = Vector3(0, 0, -length - 0.86)
	node.add_child(marker)
	return {"node": node, "marker": marker, "z": z}

static func _shield(parent: Node3D, z: float, width: float, height: float, y: float, mat: Material) -> void:
	MeshFactory.box(parent, Vector3(width, height, 0.07), Vector3(0, y, z), mat, Vector3(-0.22, 0, 0), "Shield")
	MeshFactory.box(parent, Vector3(width * 0.86, 0.05, 0.10), Vector3(0, y + height * 0.5 - 0.05, z + 0.06), Mats.steel(), Vector3.ZERO, "ShieldLip")
	for side in [-1.0, 1.0]:
		MeshFactory.box(parent, Vector3(0.55, height * 0.92, 0.06), Vector3(side * (width * 0.5 + 0.2), y - 0.02, z + 0.16), mat, Vector3(-0.2, side * 0.55, 0), "ShieldWing")

# -------------------------------------------------------------------- twin
static func _build_twin(yaw: Node3D, pitch: Node3D, barrels: Array) -> void:
	var olive := Mats.painted(Color(0.245, 0.26, 0.205), 0.55, 0.2)
	var olive_dark := Mats.painted(Color(0.145, 0.16, 0.125), 0.65, 0.18)
	_turret_shell(yaw, 1.10, 0.78, 0.78, olive, "Hull")
	MeshFactory.cylinder(yaw, 0.12, 0.12, 0.9, Vector3(0.5, 0.86, 0.35), Mats.canvas(), Vector3(0, 0, PI * 0.5), 10, "TarpRoll")
	MeshFactory.box(yaw, Vector3(0.3, 0.18, 0.28), Vector3(-0.55, 0.87, 0.45), olive_dark, Vector3.ZERO, "ToolboxTop")
	_shield(yaw, -0.98, 2.2, 0.50, 0.66, olive)
	_seat(yaw, Vector3(-1.55, 0.42, 1.42), 0.16)
	_seat(yaw, Vector3(1.55, 0.42, 1.42), -0.16)
	_wheel(yaw, Vector3(-1.32, 0.66, 0.16), Vector3(0, PI * 0.5, 0))
	_wheel(yaw, Vector3(1.32, 0.66, 0.16), Vector3(0, PI * 0.5, 0))
	_ammo(yaw, Vector3(-1.12, 0.02, -0.34), Vector3(0.48, 0.60, 0.92))
	_ammo(yaw, Vector3(1.12, 0.02, -0.34), Vector3(0.48, 0.60, 0.92))
	# rear stowage and control handles
	MeshFactory.box(yaw, Vector3(0.38, 0.2, 0.16), Vector3(0, 0.9, 0.62), Mats.gun_dark(), Vector3.ZERO, "Instrument")
	MeshFactory.box(yaw, Vector3(0.26, 0.12, 0.02), Vector3(0, 0.93, 0.53), MeshFactory.mat(Color(0.1, 0.2, 0.12), 0.0, 0.4, Color(0.3, 0.8, 0.4), 1.4), Vector3.ZERO, "Gauge")
	MeshFactory.cylinder(yaw, 0.02, 0.03, 0.34, Vector3(-0.34, 0.78, 0.55), Mats.steel(), Vector3(0.4, 0, 0), 6, "Handle")
	MeshFactory.cylinder(yaw, 0.02, 0.03, 0.34, Vector3(0.34, 0.78, 0.55), Mats.steel(), Vector3(0.4, 0, 0), 6, "Handle")

	MeshFactory.box(pitch, Vector3(1.2, 0.34, 0.95), Vector3(0, 0, 0.10), Mats.gun_dark(), Vector3.ZERO, "Cradle")
	MeshFactory.cylinder(pitch, 0.13, 0.13, 1.66, Vector3(0, 0, 0.32), Mats.steel(), Vector3(0, 0, PI * 0.5), 14, "Trunnion")
	MeshFactory.cylinder(pitch, 0.24, 0.24, 0.07, Vector3(0.66, 0, 0.1), Mats.gun_dark(), Vector3(0, 0, PI * 0.5), 16, "ElevGear")
	MeshFactory.box(pitch, Vector3(0.14, 0.26, 0.5), Vector3(-0.70, 0.28, -0.10), Mats.gun_dark(), Vector3.ZERO, "SightBracket")
	MeshFactory.cylinder(pitch, 0.09, 0.09, 0.34, Vector3(-0.70, 0.42, -0.2), MeshFactory.glass(), Vector3(PI * 0.5, 0, 0), 14, "SightGlass")
	MeshFactory.box(pitch, Vector3(1.36, 0.04, 0.14), Vector3(0, 0.05, -1.9), Mats.gun_dark(), Vector3.ZERO, "BarrelClamp")
	for side in [-1.0, 1.0]:
		var b := _make_barrel(pitch, side * 0.235, 0.045, -0.45, 3.55, 0.068)
		barrels.append(b)

# -------------------------------------------------------------------- quad
static func _build_quad(yaw: Node3D, pitch: Node3D, barrels: Array) -> void:
	var olive := Mats.painted(Color(0.235, 0.25, 0.195), 0.55, 0.2)
	var olive_dark := Mats.painted(Color(0.135, 0.15, 0.115), 0.65, 0.18)
	_turret_shell(yaw, 1.32, 0.86, 0.84, olive, "Hull")
	MeshFactory.cylinder(yaw, 0.14, 0.14, 1.2, Vector3(0.6, 0.92, 0.45), Mats.canvas(), Vector3(0, 0, PI * 0.5), 10, "TarpRoll")
	MeshFactory.box(yaw, Vector3(0.34, 0.2, 0.3), Vector3(-0.65, 0.94, 0.5), olive_dark, Vector3.ZERO, "ToolboxTop")
	_shield(yaw, -1.08, 2.6, 0.50, 0.62, olive)
	_seat(yaw, Vector3(-1.82, 0.42, 1.55), 0.16)
	_seat(yaw, Vector3(1.82, 0.42, 1.55), -0.16)
	_wheel(yaw, Vector3(-1.50, 0.70, 0.18), Vector3(0, PI * 0.5, 0))
	_wheel(yaw, Vector3(1.50, 0.70, 0.18), Vector3(0, PI * 0.5, 0))
	_ammo(yaw, Vector3(-1.58, 0.02, -0.36), Vector3(0.54, 0.68, 1.02))
	_ammo(yaw, Vector3(1.58, 0.02, -0.36), Vector3(0.54, 0.68, 1.02))
	# rear locker and spent-case basket
	MeshFactory.box(yaw, Vector3(0.8, 0.3, 0.28), Vector3(-1.0, 0.22, 1.02), olive_dark, Vector3.ZERO, "Locker")
	MeshFactory.box(yaw, Vector3(0.46, 0.42, 0.5), Vector3(0.9, 0.42, 0.92), Mats.gun_dark(), Vector3.ZERO, "CaseBasket")
	for i in 3:
		MeshFactory.box(yaw, Vector3(0.04, 0.04, 0.46), Vector3(0.72 + i * 0.09, 0.62, 0.92), Mats.steel(), Vector3.ZERO, "BasketRib")
	# stowed spare barrel, tarp roll, antenna, cable drum
	MeshFactory.cylinder(yaw, 0.06, 0.06, 2.3, Vector3(-1.3, 0.86, 0.72), Mats.gun_metal(), Vector3(PI * 0.5, 0.1, 0), 10, "SpareBarrel")
	MeshFactory.cylinder(yaw, 0.13, 0.13, 1.15, Vector3(-0.2, 0.93, 0.62), Mats.canvas(), Vector3(0, 0, PI * 0.5), 10, "TarpRoll")
	MeshFactory.cylinder(yaw, 0.012, 0.012, 1.35, Vector3(1.25, 1.05, 0.72), Mats.steel(), Vector3(0, 0, 0.04), 6, "Antenna")
	MeshFactory.cylinder(yaw, 0.19, 0.19, 0.16, Vector3(1.1, 0.52, 1.0), Mats.gun_dark(), Vector3(PI * 0.5, 0, 0), 14, "CableDrum")
	# control handles and instrument
	MeshFactory.box(yaw, Vector3(0.4, 0.22, 0.18), Vector3(0, 0.94, 0.68), Mats.gun_dark(), Vector3.ZERO, "Instrument")
	MeshFactory.box(yaw, Vector3(0.28, 0.13, 0.02), Vector3(0, 0.97, 0.58), MeshFactory.mat(Color(0.1, 0.2, 0.12), 0.0, 0.4, Color(0.3, 0.8, 0.4), 1.6), Vector3.ZERO, "Gauge")
	MeshFactory.cylinder(yaw, 0.022, 0.032, 0.36, Vector3(-0.36, 0.82, 0.6), Mats.steel(), Vector3(0.4, 0, 0), 6, "Handle")
	MeshFactory.cylinder(yaw, 0.022, 0.032, 0.36, Vector3(0.36, 0.82, 0.6), Mats.steel(), Vector3(0.4, 0, 0), 6, "Handle")

	MeshFactory.box(pitch, Vector3(2.0, 0.4, 1.02), Vector3(0, 0, 0.10), Mats.gun_dark(), Vector3.ZERO, "Cradle")
	MeshFactory.cylinder(pitch, 0.14, 0.14, 2.55, Vector3(0, 0, 0.36), Mats.steel(), Vector3(0, 0, PI * 0.5), 14, "Trunnion")
	MeshFactory.box(pitch, Vector3(0.14, 0.26, 0.5), Vector3(-1.14, 0.30, -0.12), Mats.gun_dark(), Vector3.ZERO, "SightBracket")
	MeshFactory.cylinder(pitch, 0.09, 0.09, 0.34, Vector3(-1.14, 0.44, -0.22), MeshFactory.glass(), Vector3(PI * 0.5, 0, 0), 14, "SightGlass")
	MeshFactory.box(pitch, Vector3(1.9, 0.05, 0.14), Vector3(0, 0.06, -1.8), Mats.gun_dark(), Vector3.ZERO, "BarrelClamp")
	for i in 4:
		var x := -0.63 + i * 0.42
		var b := _make_barrel(pitch, x, 0.05, -0.42, 3.35, 0.064)
		barrels.append(b)

# --------------------------------------------------------------------- 57
static func _build_57(yaw: Node3D, pitch: Node3D, barrels: Array) -> void:
	var olive := Mats.painted(Color(0.245, 0.255, 0.215), 0.55, 0.2)
	var olive_dark := Mats.painted(Color(0.15, 0.165, 0.14), 0.65, 0.2)
	_turret_shell(yaw, 1.06, 0.82, 0.86, olive, "Hull")
	_shield(yaw, -1.02, 2.2, 0.55, 0.70, olive_dark)
	_seat(yaw, Vector3(0.98, 0.54, 0.64), -0.08)
	_wheel(yaw, Vector3(-1.24, 0.68, 0.18), Vector3(0, PI * 0.5, 0))
	_ammo(yaw, Vector3(-1.20, 0.02, -0.34), Vector3(0.5, 0.64, 1.0))
	_ammo(yaw, Vector3(1.28, 0.02, -0.48), Vector3(0.5, 0.64, 0.9))
	MeshFactory.box(yaw, Vector3(0.8, 0.3, 0.3), Vector3(0, 0.56, 0.86), Mats.gun_dark(), Vector3.ZERO, "Loader")
	MeshFactory.box(yaw, Vector3(0.36, 0.2, 0.16), Vector3(0, 0.92, 0.66), Mats.gun_dark(), Vector3.ZERO, "Instrument")
	MeshFactory.cylinder(yaw, 0.022, 0.032, 0.36, Vector3(0.3, 0.80, 0.6), Mats.steel(), Vector3(0.4, 0, 0), 6, "Handle")

	MeshFactory.box(pitch, Vector3(0.62, 0.5, 1.0), Vector3(0, 0, 0.15), Mats.gun_dark(), Vector3.ZERO, "Breech")
	MeshFactory.cylinder(pitch, 0.12, 0.12, 0.8, Vector3(0, 0, 0.62), Mats.steel(), Vector3(PI * 0.5, 0, 0), 12, "RecoilRodA")
	MeshFactory.cylinder(pitch, 0.095, 0.095, 1.8, Vector3(-0.24, 0.20, -0.2), Mats.gun_metal(), Vector3(PI * 0.5, 0, 0), 12, "RecoilCyl")
	MeshFactory.cylinder(pitch, 0.095, 0.095, 1.8, Vector3(0.24, 0.20, -0.2), Mats.gun_metal(), Vector3(PI * 0.5, 0, 0), 12, "RecoilCyl")
	MeshFactory.box(pitch, Vector3(0.14, 0.26, 0.5), Vector3(-0.66, 0.36, -0.1), Mats.gun_dark(), Vector3.ZERO, "SightBracket")
	MeshFactory.cylinder(pitch, 0.09, 0.09, 0.34, Vector3(-0.66, 0.50, -0.2), MeshFactory.glass(), Vector3(PI * 0.5, 0, 0), 14, "SightGlass")
	var b := _make_barrel(pitch, 0.0, 0.0, -0.55, 4.35, 0.10)
	barrels.append(b)
