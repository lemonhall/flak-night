class_name AirModels
extends RefCounted
## Procedural aircraft: jet fighter, four-engine bomber, prop attacker, Santa sled.

static func build(kind: String, root: Node3D) -> Dictionary:
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var out := {"body": body, "props": [], "lights": [], "exhausts": [], "deer": [], "hit_radius": 6.0, "engines": []}
	match kind:
		"bomber":
			_bomber(body, out)
			out["hit_radius"] = 13.0
		"prop":
			_prop(body, out)
			out["hit_radius"] = 6.5
		"santa":
			_santa(body, out)
			out["hit_radius"] = 14.0
		_:
			_jet(body, out)
			out["hit_radius"] = 5.5
	return out

static func _metal(color: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.35
	m.roughness = 0.50
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.055 + emission
	m.rim_enabled = true
	m.rim = 0.45
	m.rim_tint = 0.7
	return m

static func _nav_light(body: Node3D, pos: Vector3, color: Color, blink := false, pass_data := {}) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 14.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshFactory.sphere(body, 0.17, pos, mat, Vector3.ONE, 8, "NavLight")
	var lights: Array = pass_data.get("lights", [])
	lights.append({"mesh": mi, "mat": mat, "blink": blink, "phase": randf() * 1.2})

static func _wing(body: Node3D, side: float, spec: Dictionary, mat: Material, sections := 5) -> void:
	var rings := []
	for i in sections + 1:
		var t := float(i) / float(sections)
		var x := lerpf(float(spec["root_x"]), float(spec["tip_x"]), t) * side
		var z := lerpf(float(spec["root_le"]), float(spec["tip_le"]), t)
		var chord := lerpf(float(spec["root_chord"]), float(spec["tip_chord"]), t)
		var thick := lerpf(float(spec["root_thick"]), float(spec["tip_thick"]), t)
		var y := lerpf(float(spec["root_y"]), float(spec["tip_y"]), t)
		rings.append(MeshFactory.airfoil_ring(Vector3(x, y, z), Vector3(0, 0, 1), Vector3.UP, chord, thick))
	var mesh := MeshFactory.loft(rings, true, true)
	MeshFactory.mesh(body, mesh, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "WingR" if side > 0.0 else "WingL")

static func _fin(body: Node3D, x: float, z: float, height: float, root_chord: float, tip_chord: float, cant: float, mat: Material) -> void:
	var rings := []
	for i in 5:
		var t := float(i) / 4.0
		var y := height * t
		var xx := x + cant * t
		var le_z := z + 0.42 * height * t
		var chord := lerpf(root_chord, tip_chord, t)
		var thick := lerpf(0.24, 0.06, t)
		rings.append(MeshFactory.airfoil_ring(Vector3(xx, y, le_z), Vector3(0, 0, 1), Vector3(1, 0, 0), chord, thick))
	var mesh := MeshFactory.loft(rings, true, true)
	MeshFactory.mesh(body, mesh, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Fin")

static func _fuselage(body: Node3D, rings_data: Array, mat: Material) -> void:
	var rings := []
	for rd in rings_data:
		rings.append(MeshFactory.ellipse_ring(Vector3(0, 0, float(rd[0])), float(rd[1]), float(rd[2]), 18))
	var mesh := MeshFactory.loft(rings, true, true)
	MeshFactory.mesh(body, mesh, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Fuselage")

static func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, nm := "Rod") -> MeshInstance3D:
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return null
	var mi := MeshFactory.cylinder(parent, radius, radius, length, (a + b) * 0.5, mat, Vector3.ZERO, 6, nm)
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized())
	return mi

# ------------------------------------------------------------------- jet
static func _jet(body: Node3D, out: Dictionary) -> void:
	var skin := _metal(Color(0.30, 0.315, 0.33), 0.03)
	var dark := _metal(Color(0.16, 0.17, 0.18))
	_fuselage(body, [
		[-7.2, 0.06, 0.06],
		[-6.9, 0.28, 0.24],
		[-6.2, 0.42, 0.36],
		[-5.0, 0.58, 0.50],
		[-3.8, 0.72, 0.62],
		[-2.4, 0.80, 0.72],
		[0.0, 0.82, 0.78],
		[2.5, 0.76, 0.74],
		[4.6, 0.62, 0.64],
		[6.2, 0.50, 0.52],
		[7.0, 0.42, 0.44],
	], skin)
	# canopy
	MeshFactory.sphere(body, 1.0, Vector3(0, 0.72, -3.3), MeshFactory.glass(Color(0.16, 0.22, 0.26, 0.62)), Vector3(0.40, 0.32, 1.15), 20, "Canopy")
	MeshFactory.box(body, Vector3(0.06, 0.06, 2.1), Vector3(0, 0.96, -3.2), dark, Vector3.ZERO, "CanopyRail")
	# wings
	_wing(body, 1.0, {"root_x": 0.55, "tip_x": 4.9, "root_le": -0.9, "tip_le": 2.0, "root_chord": 3.6, "tip_chord": 0.95, "root_thick": 0.52, "tip_thick": 0.10, "root_y": 0.0, "tip_y": 0.18}, skin, 6)
	_wing(body, -1.0, {"root_x": 0.55, "tip_x": 4.9, "root_le": -0.9, "tip_le": 2.0, "root_chord": 3.6, "tip_chord": 0.95, "root_thick": 0.52, "tip_thick": 0.10, "root_y": 0.0, "tip_y": 0.18}, skin, 6)
	# horizontal tail
	_wing(body, 1.0, {"root_x": 0.0, "tip_x": 2.5, "root_le": 5.3, "tip_le": 6.2, "root_chord": 1.9, "tip_chord": 0.8, "root_thick": 0.22, "tip_thick": 0.08, "root_y": 0.05, "tip_y": 0.05}, skin, 3)
	_wing(body, -1.0, {"root_x": 0.0, "tip_x": 2.5, "root_le": 5.3, "tip_le": 6.2, "root_chord": 1.9, "tip_chord": 0.8, "root_thick": 0.22, "tip_thick": 0.08, "root_y": 0.05, "tip_y": 0.05}, skin, 3)
	# twin canted fins
	_fin(body, 0.62, 5.0, 1.9, 1.9, 0.7, 0.55, skin)
	_fin(body, -0.62, 5.0, 1.9, 1.9, 0.7, -0.55, skin)
	# engines
	var glow := MeshFactory.mat(Color(0.9, 0.45, 0.15), 0.0, 0.4, Color(1.0, 0.45, 0.12), 7.0)
	for side in [-1.0, 1.0]:
		MeshFactory.cylinder(body, 0.30, 0.34, 1.2, Vector3(side * 0.55, 0.0, 6.9), dark, Vector3(PI * 0.5, 0, 0), 16, "Nozzle")
		MeshFactory.cylinder(body, 0.26, 0.26, 0.06, Vector3(side * 0.55, 0.0, 7.52), glow, Vector3(PI * 0.5, 0, 0), 16, "NozzleGlow")
		var flame := MeshFactory.cylinder(body, 0.055, 0.22, 1.7, Vector3(side * 0.55, 0.0, 8.0), _flame_mat(), Vector3(PI * 0.5, 0, 0), 12, "Flame")
		out["exhausts"].append(flame)
	# wingtip lights
	_nav_light(body, Vector3(4.95, 0.22, 2.1), Color(1.0, 0.12, 0.08), false, out)
	_nav_light(body, Vector3(-4.95, 0.22, 2.1), Color(0.10, 1.0, 0.25), false, out)
	_nav_light(body, Vector3(0.0, 1.85, 5.9), Color(1.0, 1.0, 1.0), true, out)
	# pitot
	MeshFactory.cylinder(body, 0.02, 0.02, 1.0, Vector3(0, 0.0, -7.7), Mats.steel(), Vector3(PI * 0.5, 0, 0), 6, "Pitot")
	# subtle panel bands
	MeshFactory.box(body, Vector3(1.66, 0.02, 0.12), Vector3(0, 0.79, 1.2), dark, Vector3.ZERO, "Panel")
	MeshFactory.box(body, Vector3(1.5, 0.02, 0.1), Vector3(0, 0.74, 3.0), dark, Vector3.ZERO, "Panel")

static func _flame_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.2, 0.40, 0.12, 0.42)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m

# ---------------------------------------------------------------- bomber
static func _bomber(body: Node3D, out: Dictionary) -> void:
	var skin := _metal(Color(0.235, 0.245, 0.255), 0.03)
	var dark := _metal(Color(0.13, 0.14, 0.15))
	_fuselage(body, [
		[-13.5, 0.12, 0.1],
		[-12.6, 0.75, 0.7],
		[-11.0, 1.15, 1.05],
		[-8.0, 1.45, 1.35],
		[-4.0, 1.60, 1.55],
		[1.0, 1.58, 1.55],
		[6.0, 1.35, 1.40],
		[10.0, 1.0, 1.10],
		[13.0, 0.55, 0.75],
	], skin)
	# cockpit glass
	MeshFactory.box(body, Vector3(1.5, 0.55, 1.0), Vector3(0, 1.55, -10.4), MeshFactory.glass(Color(0.2, 0.28, 0.3, 0.55)), Vector3(-0.15, 0, 0), "Cockpit")
	MeshFactory.box(body, Vector3(1.2, 0.32, 0.6), Vector3(0, 1.55, -12.0), MeshFactory.glass(Color(0.2, 0.28, 0.3, 0.5)), Vector3.ZERO, "NoseGlass")
	# wings
	for side in [1.0, -1.0]:
		_wing(body, side, {"root_x": 1.0, "tip_x": 16.0, "root_le": -3.0, "tip_le": 3.0, "root_chord": 6.0, "tip_chord": 2.0, "root_thick": 1.0, "tip_thick": 0.25, "root_y": 0.0, "tip_y": 0.55}, skin, 7)
		# four engine nacelles under the wing
		for ex in [4.6, 9.4]:
			var x: float = float(ex) * float(side)
			_nacelle(body, x, -0.55, -1.4, 4.6, 1.0, dark, out)
	# tail
	_wing(body, 1.0, {"root_x": 0.0, "tip_x": 6.0, "root_le": 10.2, "tip_le": 11.6, "root_chord": 3.2, "tip_chord": 1.4, "root_thick": 0.4, "tip_thick": 0.12, "root_y": 0.1, "tip_y": 0.1}, skin, 4)
	_wing(body, -1.0, {"root_x": 0.0, "tip_x": 6.0, "root_le": 10.2, "tip_le": 11.6, "root_chord": 3.2, "tip_chord": 1.4, "root_thick": 0.4, "tip_thick": 0.12, "root_y": 0.1, "tip_y": 0.1}, skin, 4)
	_fin(body, 0.0, 9.6, 4.4, 3.6, 1.5, 0.0, skin)
	# bomb bay
	MeshFactory.box(body, Vector3(1.8, 0.1, 4.2), Vector3(0, -1.5, -2.0), dark, Vector3.ZERO, "BombBay")
	# lights
	_nav_light(body, Vector3(16.1, 0.6, 3.2), Color(1.0, 0.12, 0.08), false, out)
	_nav_light(body, Vector3(-16.1, 0.6, 3.2), Color(0.10, 1.0, 0.25), false, out)
	_nav_light(body, Vector3(0, 4.5, 12.3), Color(1, 1, 1), true, out)
	_nav_light(body, Vector3(0, -1.7, -6.0), Color(1.0, 0.3, 0.1), false, out)

static func _nacelle(body: Node3D, x: float, y: float, z: float, length: float, radius: float, mat: Material, out: Dictionary) -> void:
	var rings := []
	for i in 6:
		var t := float(i) / 5.0
		var zz := z - length * t
		var r := radius * (1.0 - 0.18 * t)
		rings.append(MeshFactory.ellipse_ring(Vector3(x, y, zz), r, r, 14))
	var mesh := MeshFactory.loft(rings, true, true)
	MeshFactory.mesh(body, mesh, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Nacelle")
	# intake
	MeshFactory.cylinder(body, radius * 0.82, radius * 0.82, 0.12, Vector3(x, y, z - length - 0.05), MeshFactory.mat(Color(0.02, 0.02, 0.025), 0, 0.6), Vector3(PI * 0.5, 0, 0), 14, "Intake")
	# propeller
	var prop := Node3D.new()
	prop.position = Vector3(x, y, z - length - 0.35)
	body.add_child(prop)
	var blade_mat := _metal(Color(0.10, 0.10, 0.11))
	for i in 4:
		var blade := MeshFactory.box(prop, Vector3(0.11, 2.2, 0.04), Vector3.ZERO, blade_mat, Vector3(0, 0, 0), "Blade")
		blade.position = Vector3(0, 1.1, 0)
		blade.rotation.z = i * PI * 0.5
	out["props"].append(prop)
	var disc := MeshFactory.cylinder(body, radius * 1.75, radius * 1.75, 0.02, Vector3(x, y, z - length - 0.36), _prop_disc_mat(), Vector3(PI * 0.5, 0, 0), 20, "PropDisc")

static func _prop_disc_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.45, 0.48, 0.10)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# ----------------------------------------------------------------- prop plane
static func _prop(body: Node3D, out: Dictionary) -> void:
	var skin := _metal(Color(0.255, 0.27, 0.215), 0.03)
	var dark := _metal(Color(0.14, 0.15, 0.16))
	_fuselage(body, [
		[-5.6, 0.06, 0.06],
		[-5.2, 0.55, 0.5],
		[-4.4, 0.78, 0.72],
		[-3.0, 0.85, 0.82],
		[-1.2, 0.80, 0.78],
		[2.0, 0.60, 0.64],
		[4.6, 0.42, 0.48],
		[5.4, 0.18, 0.22],
	], skin)
	# engine cowl
	MeshFactory.cylinder(body, 0.86, 0.92, 1.0, Vector3(0, 0, -5.3), dark, Vector3(PI * 0.5, 0, 0), 18, "Cowl")
	MeshFactory.cylinder(body, 0.72, 0.72, 0.08, Vector3(0, 0, -5.82), MeshFactory.mat(Color(0.02, 0.02, 0.02), 0, 0.7), Vector3(PI * 0.5, 0, 0), 18, "Intake")
	# canopy
	MeshFactory.sphere(body, 1.0, Vector3(0, 0.78, -2.4), MeshFactory.glass(Color(0.18, 0.24, 0.2, 0.6)), Vector3(0.42, 0.36, 1.1), 18, "Canopy")
	# wings
	for side in [1.0, -1.0]:
		_wing(body, side, {"root_x": 0.5, "tip_x": 6.2, "root_le": -1.4, "tip_le": 0.6, "root_chord": 3.1, "tip_chord": 1.1, "root_thick": 0.45, "tip_thick": 0.12, "root_y": 0.1, "tip_y": 0.35}, skin, 4)
		_wing(body, side, {"root_x": 0.0, "tip_x": 2.4, "root_le": 3.4, "tip_le": 4.1, "root_chord": 1.6, "tip_chord": 0.7, "root_thick": 0.18, "tip_thick": 0.06, "root_y": 0.1, "tip_y": 0.1}, skin, 3)
	_fin(body, 0.0, 3.3, 1.7, 1.7, 0.6, 0.0, skin)
	# prop
	var prop := Node3D.new()
	prop.position = Vector3(0, 0, -6.1)
	body.add_child(prop)
	for i in 3:
		var blade := MeshFactory.box(prop, Vector3(0.13, 2.3, 0.05), Vector3(0, 1.15, 0), dark, Vector3(0, 0, i * TAU / 3.0), "Blade")
	out["props"].append(prop)
	MeshFactory.cylinder(body, 1.75, 1.75, 0.02, Vector3(0, 0, -6.12), _prop_disc_mat(), Vector3(PI * 0.5, 0, 0), 20, "PropDisc")
	# nav lights
	_nav_light(body, Vector3(6.25, 0.4, 0.65), Color(1.0, 0.12, 0.08), false, out)
	_nav_light(body, Vector3(-6.25, 0.4, 0.65), Color(0.10, 1.0, 0.25), false, out)
	_nav_light(body, Vector3(0, 1.75, 3.6), Color(1, 1, 1), true, out)
	# exhaust stubs
	MeshFactory.cylinder(body, 0.08, 0.1, 0.5, Vector3(0.55, 0.05, -4.9), dark, Vector3(0.2, 0, 0.2), 8, "Exhaust")
	MeshFactory.cylinder(body, 0.08, 0.1, 0.5, Vector3(-0.55, 0.05, -4.9), dark, Vector3(0.2, 0, -0.2), 8, "Exhaust")

# ------------------------------------------------------------------- santa
static func _santa(body: Node3D, out: Dictionary) -> void:
	body.scale = Vector3(1.45, 1.45, 1.45)
	var red := MeshFactory.mat(Color(0.62, 0.055, 0.045), 0.1, 0.45, Color(0.6, 0.03, 0.02), 0.35)
	var red_dark := MeshFactory.mat(Color(0.34, 0.03, 0.03), 0.05, 0.55)
	var gold := MeshFactory.mat(Color(0.85, 0.62, 0.18), 0.85, 0.28, Color(0.9, 0.62, 0.15), 0.3)
	var white := MeshFactory.mat(Color(0.86, 0.86, 0.84), 0.0, 0.75)
	var skin := MeshFactory.mat(Color(0.78, 0.55, 0.42), 0.0, 0.6)
	var brown := MeshFactory.mat(Color(0.30, 0.19, 0.10), 0.0, 0.8, Color(0.38, 0.22, 0.10), 0.22)
	var black := MeshFactory.mat(Color(0.03, 0.03, 0.035), 0.0, 0.7)

	# sled body
	MeshFactory.box(body, Vector3(2.3, 0.95, 3.4), Vector3(0, 1.05, 0.4), red, Vector3.ZERO, "SledBody")
	MeshFactory.box(body, Vector3(2.05, 0.85, 0.18), Vector3(0, 1.45, 2.05), red_dark, Vector3(-0.08, 0, 0), "SledBack")
	MeshFactory.box(body, Vector3(2.05, 0.95, 0.2), Vector3(0, 1.35, -1.28), red, Vector3(0.22, 0, 0), "SledFront")
	MeshFactory.box(body, Vector3(2.42, 0.10, 3.5), Vector3(0, 1.55, 0.4), gold, Vector3.ZERO, "GoldRail")
	MeshFactory.box(body, Vector3(0.1, 0.42, 3.4), Vector3(1.16, 1.3, 0.4), gold, Vector3.ZERO, "GoldSideR")
	MeshFactory.box(body, Vector3(0.1, 0.42, 3.4), Vector3(-1.16, 1.3, 0.4), gold, Vector3.ZERO, "GoldSideL")
	# runners
	for side in [-1.0, 1.0]:
		MeshFactory.box(body, Vector3(0.13, 0.12, 4.6), Vector3(side * 0.95, 0.18, 0.2), gold, Vector3.ZERO, "Runner")
		MeshFactory.box(body, Vector3(0.13, 0.12, 1.4), Vector3(side * 0.95, 0.45, -2.2), gold, Vector3(-0.5, 0, 0), "RunnerCurl")
		MeshFactory.cylinder(body, 0.08, 0.08, 1.0, Vector3(side * 0.95, 0.75, 0.4), gold, Vector3(0, 0, 0.1), 8, "RunnerPost")
		MeshFactory.cylinder(body, 0.08, 0.08, 1.0, Vector3(side * 0.95, 0.75, -1.6), gold, Vector3(0, 0, 0.1), 8, "RunnerPost")
	# santa
	MeshFactory.capsule(body, 0.42, 1.15, Vector3(0, 2.05, 1.05), red, Vector3.ZERO, "SantaBody")
	MeshFactory.sphere(body, 0.25, Vector3(0, 2.62, 1.02), skin, Vector3.ONE, 16, "SantaHead")
	MeshFactory.sphere(body, 0.24, Vector3(0, 2.5, 0.84), white, Vector3(1.05, 1.2, 0.75), 14, "Beard")
	MeshFactory.sphere(body, 0.1, Vector3(0, 2.72, 0.84), white, Vector3(1.4, 0.7, 0.7), 10, "Moustache")
	MeshFactory.cylinder(body, 0.0, 0.27, 0.55, Vector3(0, 2.95, 1.02), red, Vector3(0.18, 0, 0), 12, "Hat")
	MeshFactory.sphere(body, 0.10, Vector3(0.03, 3.22, 0.97), white, Vector3.ONE, 10, "HatPom")
	MeshFactory.box(body, Vector3(0.9, 0.16, 0.5), Vector3(0, 1.62, 1.25), black, Vector3.ZERO, "Belt")
	MeshFactory.box(body, Vector3(0.2, 0.18, 0.08), Vector3(0, 1.62, 1.5), gold, Vector3.ZERO, "Buckle")
	# arms reaching to the reins
	_rod(body, Vector3(0.32, 2.1, 0.95), Vector3(0.5, 2.0, -0.35), 0.10, red, "ArmR")
	_rod(body, Vector3(-0.32, 2.1, 0.95), Vector3(-0.5, 2.0, -0.35), 0.10, red, "ArmL")
	# legs
	MeshFactory.box(body, Vector3(0.22, 0.5, 0.6), Vector3(0.28, 1.5, 0.25), red_dark, Vector3(0.3, 0, 0), "LegR")
	MeshFactory.box(body, Vector3(0.22, 0.5, 0.6), Vector3(-0.28, 1.5, 0.25), red_dark, Vector3(0.3, 0, 0), "LegL")
	MeshFactory.box(body, Vector3(0.26, 0.18, 0.42), Vector3(0.28, 1.28, -0.02), black, Vector3.ZERO, "BootR")
	MeshFactory.box(body, Vector3(0.26, 0.18, 0.42), Vector3(-0.28, 1.28, -0.02), black, Vector3.ZERO, "BootL")
	# gift sack
	MeshFactory.sphere(body, 0.52, Vector3(0, 1.55, 1.95), brown, Vector3(0.9, 1.0, 0.9), 14, "Sack")
	MeshFactory.sphere(body, 0.18, Vector3(0, 2.05, 1.95), brown, Vector3(1.1, 0.7, 1.1), 10, "SackKnot")
	# lantern on the front
	MeshFactory.sphere(body, 0.13, Vector3(0, 1.85, -1.35), MeshFactory.mat(Color(1, 0.8, 0.45), 0, 0.4, Color(1, 0.7, 0.35), 6.0), Vector3.ONE, 10, "Lantern")
	# fairy lights along the rails
	for i in 9:
		var z := -1.2 + i * 0.42
		var lx := 1.2 if i % 2 == 0 else -1.2
		MeshFactory.sphere(body, 0.055, Vector3(lx, 1.58, z), MeshFactory.mat(Color(1, 0.8, 0.4), 0, 0.4, Color(1.0, 0.75, 0.35), 4.0), Vector3.ONE, 8, "FairyLight")

	# twelve reindeer, two columns of six
	var reindeer_mat := brown
	for row in 6:
		for col in 2:
			var x := 0.78 if col == 0 else -0.78
			var z := -4.6 - row * 2.95
			var y := 0.0
			var deer := _reindeer(body, Vector3(x, y, z), reindeer_mat, white, black, row == 0 and col == 0)
			out["deer"].append(deer)
	# reins from hands to the lead pair
	var hand := Vector3(0, 2.02, -0.4)
	_rod(body, hand, Vector3(0.78, 2.1, -4.0), 0.025, gold, "Rein1")
	_rod(body, hand, Vector3(-0.78, 2.1, -4.0), 0.025, gold, "Rein2")
	_rod(body, Vector3(0.78, 2.1, -5.8), Vector3(0.78, 2.1, -19.0), 0.018, gold, "ReinL")
	_rod(body, Vector3(-0.78, 2.1, -5.8), Vector3(-0.78, 2.1, -19.0), 0.018, gold, "ReinR")
	out["hit_radius"] = 14.0
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 3.5
	lamp.omni_range = 22.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, 2.4, 0)
	body.add_child(lamp)
	_nav_light(body, Vector3(1.22, 1.62, 1.8), Color(1.0, 0.15, 0.1), false, out)
	_nav_light(body, Vector3(-1.22, 1.62, 1.8), Color(0.1, 1.0, 0.3), false, out)

static func _reindeer(body: Node3D, pos: Vector3, fur: Material, white: Material, black: Material, rudolph: bool) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	body.add_child(g)
	# body
	MeshFactory.capsule(g, 0.38, 1.7, Vector3(0, 1.25, 0), fur, Vector3(PI * 0.5, 0, 0), "DeerBody")
	# neck
	_rod(g, Vector3(0, 1.35, -0.7), Vector3(0, 1.95, -1.15), 0.16, fur, "Neck")
	# head
	MeshFactory.sphere(g, 0.24, Vector3(0, 2.05, -1.3), fur, Vector3(1.0, 0.9, 1.25), 12, "DeerHead")
	# snout
	MeshFactory.box(g, Vector3(0.2, 0.18, 0.42), Vector3(0, 1.95, -1.55), fur, Vector3.ZERO, "Snout")
	# ears
	MeshFactory.box(g, Vector3(0.08, 0.22, 0.12), Vector3(0.2, 2.22, -1.22), fur, Vector3(0, 0, 0.25), "EarR")
	MeshFactory.box(g, Vector3(0.08, 0.22, 0.12), Vector3(-0.2, 2.22, -1.22), fur, Vector3(0, 0, -0.25), "EarL")
	# antlers
	for side in [-1.0, 1.0]:
		var a := Vector3(side * 0.14, 2.24, -1.26)
		var b := Vector3(side * 0.30, 2.65, -1.30)
		_rod(g, a, b, 0.035, white, "Antler")
		_rod(g, b, Vector3(side * 0.46, 2.80, -1.18), 0.025, white, "Antler")
		_rod(g, Vector3(side * 0.22, 2.48, -1.29), Vector3(side * 0.42, 2.62, -1.46), 0.022, white, "Antler")
	# legs (tucked in flight)
	for lx in [-0.26, 0.26]:
		for lz in [-0.55, 0.62]:
			_rod(g, Vector3(lx, 1.05, lz), Vector3(lx, 0.55, lz + 0.35), 0.055, fur, "Leg")
	# tail
	MeshFactory.sphere(g, 0.11, Vector3(0, 1.38, 0.85), white, Vector3.ONE, 8, "Tail")
	# harness
	MeshFactory.box(g, Vector3(0.82, 0.08, 0.08), Vector3(0, 1.5, -0.72), MeshFactory.mat(Color(0.7, 0.5, 0.12), 0.8, 0.4), Vector3.ZERO, "Harness")
	if rudolph:
		MeshFactory.sphere(g, 0.11, Vector3(0, 1.95, -1.78), MeshFactory.mat(Color(1, 0.1, 0.08), 0, 0.35, Color(1.0, 0.06, 0.04), 9.0), Vector3.ONE, 10, "RudolphNose")
	return g
