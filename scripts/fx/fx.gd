extends Node3D
class_name FX
## Combat effects: muzzle flashes, flak puffs, explosions, sparks, brass.

var game = null
var shell_root: Node3D
var puff_root: Node3D
var puffs: Array = []
var max_puffs := 165
var casings: Array = []
var max_casings := 34
var flashes: Array = []
var flash_cursor := 0
var last_flak_puff_ms := 0
var last_flak_sound_ms := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	shell_root = Node3D.new()
	shell_root.name = "Shells"
	add_child(shell_root)
	puff_root = Node3D.new()
	puff_root.name = "Puffs"
	add_child(puff_root)
	_build_flash_pool()

func _build_flash_pool() -> void:
	var tex := MeshFactory.tex("res://textures/flash.png")
	for i in 10:
		var root := Node3D.new()
		add_child(root)
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.albedo_color = Color(4.0, 2.0, 0.85, 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.disable_receive_shadows = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		root.add_child(mi)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.72, 0.42)
		light.light_energy = 0.0
		light.omni_range = 18.0
		light.shadow_enabled = false
		root.add_child(light)
		flashes.append({"root": root, "sprite": mi, "light": light, "t": 0.0, "life": 0.06, "peak": 12.0})

func _process(delta: float) -> void:
	for f in flashes:
		if f["t"] <= 0.0:
			continue
		f["t"] = float(f["t"]) - delta
		var t: float = clampf(float(f["t"]) / float(f["life"]), 0.0, 1.0)
		var light: OmniLight3D = f["light"]
		light.light_energy = float(f["peak"]) * t * t
		if f["t"] <= 0.0:
			f["sprite"].visible = false
			light.light_energy = 0.0

func muzzle_flash(pos: Vector3, dir: Vector3, caliber: int, barrel_idx: int) -> void:
	if flashes.is_empty():
		return
	flash_cursor = (flash_cursor + 1) % flashes.size()
	var f: Dictionary = flashes[flash_cursor]
	var s := 0.9 if caliber < 50 else 1.7
	var sprite: MeshInstance3D = f["sprite"]
	sprite.visible = true
	sprite.scale = Vector3.ONE * s * rng.randf_range(0.8, 1.25)
	var root: Node3D = f["root"]
	root.global_position = pos + dir * 0.18
	f["life"] = 0.055
	f["t"] = 0.055
	f["peak"] = 20.0 if caliber < 50 else 34.0
	var light: OmniLight3D = f["light"]
	light.light_energy = float(f["peak"])
	light.light_color = Color(1.0, 0.75, 0.45)
	if rng.randf() < 0.25:
		smoke_puff(pos + dir * 1.2, 0.7, 2.2)

func flak_burst(pos: Vector3, radius: float, caliber: int) -> void:
	var s := 1.0 if caliber < 50 else 1.7
	_spawn_light(pos, 10.0 * s, 0.16, 30.0 * s, Color(1.0, 0.62, 0.30))
	_spawn_flash_sprite(pos, 3.0 * s, Color(2.6, 1.1, 0.45), 0.11)
	var now := Time.get_ticks_msec()
	if now - last_flak_puff_ms > 95:
		last_flak_puff_ms = now
		var n := 3 if caliber < 50 else 5
		for i in n:
			var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.8), rng.randf_range(-1, 1)) * radius * 0.7
			smoke_puff(pos + off, 1.9 * s * rng.randf_range(0.8, 1.3), 8.0 * rng.randf_range(0.85, 1.2))
	_sparks(pos, 5, 0.45)
	if now - last_flak_sound_ms > 85:
		last_flak_sound_ms = now
		Sfx.play_at("flak", pos, -6.0, rng.randf_range(0.85, 1.15), 170.0)

func explosion(pos: Vector3, size: float) -> void:
	_spawn_light(pos, 55.0 * size, 0.5, 70.0 * size, Color(1.0, 0.48, 0.18))
	_spawn_flash_sprite(pos, 7.0 * size, Color(4.0, 1.8, 0.6), 0.22)
	for i in int(6 + 3 * size):
		var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1.0), rng.randf_range(-1, 1)) * (1.5 + 1.6 * size)
		smoke_puff(pos + off, 2.0 * size * rng.randf_range(0.7, 1.4), 6.5 * rng.randf_range(0.8, 1.25))
	_sparks(pos, int(18 + 10 * size), 1.1)
	Sfx.play_at("explosion_big" if size > 1.5 else "explosion_small", pos, 3.0, rng.randf_range(0.9, 1.1), 160.0)
	if game != null:
		game.shake_from(pos, 1.1 * size)

func hit_sparks(pos: Vector3, big := false) -> void:
	_sparks(pos, 10 if big else 5, 0.35)
	Sfx.play_at("hit_metal", pos, -8.0, rng.randf_range(0.9, 1.2), 60.0)

func smoke_puff(pos: Vector3, size: float, life: float) -> void:
	if puffs.size() >= max_puffs:
		var old = puffs.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshFactory.tex("res://textures/smoke.png")
	mat.albedo_color = Color(0.62, 0.63, 0.66, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.roughness = 1.0
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.set_script(load("res://scripts/fx/puff.gd"))
	mi.set("mat", mat)
	mi.set("life", life)
	mi.set("start_scale", size)
	mi.set("end_scale", size * rng.randf_range(6.0, 8.0))
	mi.set("base_alpha", rng.randf_range(0.42, 0.62))
	puff_root.add_child(mi)
	puffs.append(mi)

func eject_casing(pos: Vector3, dir: Vector3) -> void:
	if casings.size() >= max_casings:
		var old = casings.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.026
	cyl.height = 0.09
	cyl.radial_segments = 8
	mi.mesh = cyl
	mi.material_override = MeshFactory.mat(Color(0.66, 0.50, 0.20), 0.85, 0.3)
	mi.set_script(load("res://scripts/fx/casing.gd"))
	mi.position = pos
	mi.set("vel", dir * rng.randf_range(1.5, 3.5) + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(1.5, 3.5), rng.randf_range(-1.5, 1.5)))
	mi.set("spin", Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9)))
	add_child(mi)
	casings.append(mi)

func spawn_shell(pos: Vector3, vel: Vector3, dmg: float, radius: float, fuse_time: float, caliber: int) -> void:
	var s := Node3D.new()
	s.set_script(load("res://scripts/weapons/shell.gd"))
	s.set("game", game)
	shell_root.add_child(s)
	s.setup(pos, vel, dmg, radius, fuse_time, caliber)

func _spawn_flash_sprite(pos: Vector3, size: float, color: Color, life: float) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshFactory.tex("res://textures/flash.png")
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.set_script(load("res://scripts/fx/flash_sprite.gd"))
	mi.set("mat", mat)
	mi.set("life", life)
	mi.set("start_scale", size * 0.6)
	mi.set("end_scale", size * 1.5)
	add_child(mi)

func _spawn_light(pos: Vector3, energy: float, life: float, radius: float, color: Color) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	l.shadow_enabled = false
	l.position = pos
	l.set_script(load("res://scripts/fx/flash_light.gd"))
	l.set("life", life)
	l.set("peak", energy)
	l.set("start_range", radius)
	add_child(l)

func _sparks(pos: Vector3, count: int, power: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 6.0 * power
	p.initial_velocity_max = 24.0 * power
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.16
	p.emitting = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshFactory.tex("res://textures/spark.png")
	mat.albedo_color = Color(3.0, 1.6, 0.6, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_receive_shadows = true
	quad.material = mat
	p.mesh = quad
	p.position = pos
	add_child(p)
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)
