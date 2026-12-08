class_name Mats
extends RefCounted
## Shared environment / hardware materials.

static var _cache: Dictionary = {}

static func _cached(key: String, build: Callable) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var m: StandardMaterial3D = build.call()
	_cache[key] = m
	return m

static func snow_ground() -> StandardMaterial3D:
	return _cached("snow_ground", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = MeshFactory.tex("res://textures/snow_albedo.png")
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/snow_normal.png")
		m.normal_scale = 0.55
		m.roughness_texture = MeshFactory.tex("res://textures/snow_rough.png")
		m.roughness = 0.92
		m.uv1_scale = Vector3(420, 420, 1)
		m.texture_repeat = true
		return m)

static func concrete() -> StandardMaterial3D:
	return _cached("concrete", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = MeshFactory.tex("res://textures/concrete_albedo.png")
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/concrete_normal.png")
		m.normal_scale = 0.6
		m.roughness = 0.86
		m.uv1_scale = Vector3(16, 16, 1)
		m.texture_repeat = true
		return m)

static func asphalt() -> StandardMaterial3D:
	return _cached("asphalt", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = MeshFactory.tex("res://textures/concrete_albedo.png")
		m.albedo_color = Color(0.42, 0.42, 0.43)
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/concrete_normal.png")
		m.normal_scale = 0.4
		m.roughness = 0.92
		m.uv1_scale = Vector3(40, 40, 1)
		m.texture_repeat = true
		return m)

static func painted(color: Color, rough := 0.62, metal := 0.25) -> StandardMaterial3D:
	var key := "paint|%s|%.2f|%.2f" % [color.to_html(), rough, metal]
	return _cached(key, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/metal_normal.png")
		m.normal_scale = 0.25
		m.uv1_scale = Vector3(3, 3, 1)
		return m)

static func gun_metal() -> StandardMaterial3D:
	return painted(Color(0.135, 0.15, 0.13), 0.52, 0.62)

static func gun_dark() -> StandardMaterial3D:
	return painted(Color(0.075, 0.082, 0.075), 0.48, 0.7)

static func steel() -> StandardMaterial3D:
	return painted(Color(0.36, 0.37, 0.38), 0.38, 0.9)

static func canvas() -> StandardMaterial3D:
	return _cached("canvas", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.18, 0.19, 0.14)
		m.roughness = 0.95
		return m)

static func snow_cap() -> StandardMaterial3D:
	return _cached("snow_cap", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.56, 0.61, 0.69)
		m.roughness = 0.95
		return m)

static func dark_building() -> StandardMaterial3D:
	return _cached("dark_building", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.115, 0.12, 0.125)
		m.roughness = 0.82
		m.metallic = 0.15
		return m)

static func warm_window(energy := 1.4) -> StandardMaterial3D:
	return _cached("window_%0.1f" % energy, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.72, 0.38)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.72, 0.35)
		m.emission_energy_multiplier = energy
		m.roughness = 0.3
		return m)

static func tree_dark() -> StandardMaterial3D:
	return _cached("tree_dark", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.045, 0.06, 0.05)
		m.roughness = 1.0
		return m)

static func rock() -> StandardMaterial3D:
	return _cached("rock", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.17, 0.18)
		m.roughness = 0.95
		return m)

static func ground_material(color: Color, rough := 0.95, normal_scale := 0.4, tex_path := "") -> StandardMaterial3D:
	var key := "ground|%s|%.2f|%s" % [color.to_html(), rough, tex_path]
	return _cached(key, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		if tex_path != "":
			m.albedo_texture = MeshFactory.tex(tex_path)
			m.albedo_color = color
		else:
			m.albedo_color = color
		m.roughness = rough
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/concrete_normal.png")
		m.normal_scale = normal_scale
		m.uv1_scale = Vector3(260, 260, 1)
		m.texture_repeat = true
		return m)

static func water() -> StandardMaterial3D:
	return _cached("water", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.025, 0.070, 0.105)
		m.metallic = 0.55
		m.roughness = 0.12
		m.normal_enabled = true
		m.normal_texture = MeshFactory.tex("res://textures/concrete_normal.png")
		m.normal_scale = 0.08
		m.uv1_scale = Vector3(160, 160, 1)
		m.texture_repeat = true
		return m)
