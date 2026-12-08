extends Node3D
class_name Aircraft

signal destroyed(ac)
signal escaped(ac)

var kind := "jet"
var hp := 100.0
var max_hp := 100.0
var speed := 150.0
var turn_rate := 0.65
var hit_radius := 6.0
var bomb_capacity := 0
var score_value := 100
var game = null
var boss_tier := 0
var stage_index := 0
var is_egg := false
var display_override := ""

var velocity := Vector3.ZERO
var waypoints: Array = []
var wp_index := 0
var bomb_target := Vector3.ZERO
var has_bombed := false
var dead := false
var dead_time := 0.0
var retreating := false
var retreat_index := 2
var t := 0.0
var bank := 0.0

var body: Node3D
var props: Array = []
var lights: Array = []
var exhausts: Array = []
var collision: Area3D
var shape_parts: Array = []
var wing_nodes := {}
var wing_hp := {"L": 0.0, "R": 0.0}
var tail_hp := 0.0
var wing_broken := false
var tail_broken := false
var tumbling := false
var tumble_t := 0.0
var santa_deer: Array = []
var deer_alive: Array = []
var deer_killed := 0
var engine_sound: AudioStreamPlayer3D
var smoke_fx: GPUParticles3D
var fire_fx: GPUParticles3D

func setup(p_kind: String, p_game: Node, p_boss := 0, p_stage := 0) -> void:
	kind = p_kind
	game = p_game
	boss_tier = p_boss
	stage_index = p_stage
	match kind:
		"bomber":
			max_hp = 500.0
			speed = 65.0
			turn_rate = 0.22
			bomb_capacity = 3
			score_value = 420
		"prop":
			max_hp = 170.0
			speed = 55.0
			turn_rate = 0.38
			bomb_capacity = 1
			score_value = 170
		"santa":
			max_hp = 1700.0
			speed = 25.0
			turn_rate = 0.30
			score_value = 2500
		_:
			max_hp = 100.0
			speed = 75.0
			turn_rate = 0.60
			score_value = 130
	max_hp *= 1.0 + float(p_stage) * 0.16
	speed *= 1.0 + float(p_stage) * 0.02
	score_value += p_stage * 30
	if p_boss > 0:
		max_hp *= 4.0 + float(p_boss) * 2.0
		score_value *= 6
		speed *= 0.94
	hp = max_hp

func _ready() -> void:
	var built := AirModels.build(kind, self)
	body = built["body"]
	props = built["props"]
	lights = built["lights"]
	exhausts = built["exhausts"]
	hit_radius = float(built["hit_radius"])
	# night readability: slightly oversized silhouettes
	if kind == "santa":
		body.scale = body.scale * Vector3(2.5, 2.5, 2.5)
		hit_radius = maxf(hit_radius, 38.0)
	else:
		body.scale = Vector3(2.0, 2.0, 2.0)
		hit_radius *= 1.6
	if boss_tier > 0:
		body.scale *= Vector3.ONE * (1.8 + float(boss_tier) * 0.12)
		hit_radius *= 1.25 + float(boss_tier) * 0.10
	wing_nodes = {"L": body.get_node_or_null("WingL"), "R": body.get_node_or_null("WingR")}
	wing_hp = {"L": max_hp * 0.38, "R": max_hp * 0.38}
	tail_hp = max_hp * 0.45
	santa_deer = built.get("deer", [])
	deer_alive.clear()
	for i in santa_deer.size():
		deer_alive.append(true)

	collision = Area3D.new()
	collision.name = "HitArea"
	collision.collision_layer = 2
	collision.collision_mask = 0
	collision.monitoring = false
	add_child(collision)
	_build_collision_shapes()

	engine_sound = AudioStreamPlayer3D.new()
	engine_sound.bus = "SFX"
	var key := "jet"
	if kind == "prop" or kind == "bomber":
		key = "prop"
	elif kind == "santa":
		key = "bells"
	engine_sound.stream = Sfx.stream(key)
	engine_sound.unit_size = 110.0
	engine_sound.max_distance = 4000.0
	engine_sound.volume_db = -14.0 if key == "jet" else -11.0
	add_child(engine_sound)
	if engine_sound.stream != null:
		engine_sound.play()

	# a soft local fill so the silhouette reads against the night sky
	var fill := OmniLight3D.new()
	fill.shadow_enabled = false
	if kind == "santa":
		fill.light_color = Color(1.0, 0.80, 0.55)
		fill.light_energy = 10.0
		fill.omni_range = 64.0
		fill.position = Vector3(0, 4.5, 0)
	else:
		fill.light_color = Color(0.72, 0.82, 1.0)
		fill.light_energy = 3.2
		fill.omni_range = maxf(14.0, hit_radius * 3.2)
		fill.position = Vector3(0, 3.5, 0)
	add_child(fill)

	# soft recognition halo so a distant contact is visible at night
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var hmat := MeshFactory.additive(MeshFactory.tex("res://textures/tracer.png"), Color(0.55, 0.75, 1.0, 0.16) if kind != "santa" else Color(1.0, 0.7, 0.4, 0.28))
	quad.material = hmat
	halo.mesh = quad
	halo.scale = Vector3.ONE * (64.0 if kind == "santa" else 11.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func _add_shape(part: String, shape: Shape3D, pos: Vector3, s: float) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos * s
	cs.scale = Vector3.ONE * s
	collision.add_child(cs)
	shape_parts.append(part)

func _build_collision_shapes() -> void:
	var s := body.scale.x
	match kind:
		"santa":
			for z in [0.0, -9.0, -18.0]:
				var sp := SphereShape3D.new()
				sp.radius = 4.4
				_add_shape("body", sp, Vector3(0, 2.2, z), s)
			for i in santa_deer.size():
				var deer: Node3D = santa_deer[i]
				var ds := SphereShape3D.new()
				ds.radius = 1.4
				_add_shape("deer%d" % i, ds, deer.position + Vector3(0, 1.2, 0), s)
		"bomber":
			var bs := SphereShape3D.new()
			bs.radius = 3.8
			_add_shape("body", bs, Vector3.ZERO, s)
			for side in [-1.0, 1.0]:
				var wb := BoxShape3D.new()
				wb.size = Vector3(7.6, 0.9, 4.8)
				_add_shape("wingL" if side < 0.0 else "wingR", wb, Vector3(side * 7.4, 0.2, 0.5), s)
			var tb := BoxShape3D.new()
			tb.size = Vector3(5.0, 1.0, 3.0)
			_add_shape("tail", tb, Vector3(0, 0.7, 10.8), s)
		"prop":
			var ps := SphereShape3D.new()
			ps.radius = 2.4
			_add_shape("body", ps, Vector3.ZERO, s)
			for side in [-1.0, 1.0]:
				var wb := BoxShape3D.new()
				wb.size = Vector3(4.0, 0.6, 2.8)
				_add_shape("wingL" if side < 0.0 else "wingR", wb, Vector3(side * 3.3, 0.1, 0.4), s)
			var tb := BoxShape3D.new()
			tb.size = Vector3(2.6, 0.6, 2.0)
			_add_shape("tail", tb, Vector3(0, 0.3, 4.2), s)
		_:
			var js := SphereShape3D.new()
			js.radius = 2.6
			_add_shape("body", js, Vector3.ZERO, s)
			for side in [-1.0, 1.0]:
				var wb := BoxShape3D.new()
				wb.size = Vector3(5.4, 0.6, 3.4)
				_add_shape("wingL" if side < 0.0 else "wingR", wb, Vector3(side * 3.2, 0.1, 0.6), s)
			var tb := BoxShape3D.new()
			tb.size = Vector3(3.2, 0.8, 2.6)
			_add_shape("tail", tb, Vector3(0, 0.4, 5.9), s)

func part_for_shape(index: int) -> String:
	if index >= 0 and index < shape_parts.size():
		return String(shape_parts[index])
	return "body"

func set_path(points: Array) -> void:
	waypoints = points
	wp_index = 0
	if waypoints.is_empty():
		return
	var d: Vector3 = waypoints[0] - global_position
	if d.length() > 0.5:
		look_at(waypoints[0], Vector3.UP)

func _process(delta: float) -> void:
	t += delta
	# blinking navigation lights
	for l in lights:
		if bool(l.get("blink", false)):
			var ph := fmod(t + float(l.get("phase", 0.0)), 1.15)
			var mat: StandardMaterial3D = l["mat"]
			mat.emission_energy_multiplier = 22.0 if ph < 0.10 else 0.5
	# propellers
	for p in props:
		p.rotation.z += delta * 34.0
	# afterburner flicker
	for e in exhausts:
		if is_instance_valid(e):
			e.scale = Vector3(1.0, randf_range(0.85, 1.2), 1.0)

func display_name() -> String:
	if display_override != "":
		return display_override
	var base := "喷气战斗机"
	match kind:
		"bomber": base = "重轰炸机"
		"prop": base = "攻击机"
		"santa": base = "圣诞老人"
		_: base = "喷气战斗机"
	if boss_tier > 0:
		return "BOSS · " + base
	return base

func _physics_process(delta: float) -> void:
	if tumbling:
		tumble_t += delta
		velocity.y -= 9.81 * delta
		global_position += velocity * delta
		if body != null:
			body.rotation.z += delta * 3.1
			body.rotation.x += delta * 1.2
		if tumble_t > 2.0:
			tumbling = false
			_die()
		return
	if dead:
		_wreck(delta)
		return
	if waypoints.is_empty():
		return
	if wp_index >= waypoints.size():
		_escape()
		return
	var wp: Vector3 = waypoints[wp_index]
	var to := wp - global_position
	if to.length() < 300.0:
		wp_index += 1
		if wp_index >= waypoints.size():
			_escape()
			return
		# once the aircraft has crossed the field it stops being a wave threat:
		# report it now, but let it fly away as scenery instead of blocking the next wave
		if wp_index >= retreat_index and not retreating and kind != "santa":
			retreating = true
			escaped.emit(self)
		wp = waypoints[wp_index]
		to = wp - global_position
	if to.length_squared() < 1.0:
		return
	var desired := to.normalized()
	var fwd := -global_transform.basis.z
	var turn := fwd.slerp(desired, clampf(turn_rate * delta, 0.0, 1.0)).normalized()
	var right := turn.cross(Vector3.UP)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(turn).normalized()
	var target_basis := Basis(right, up, -turn)
	global_transform.basis = global_transform.basis.slerp(target_basis, clampf(delta * 2.8, 0.0, 1.0)).orthonormalized()
	global_position += -global_transform.basis.z * speed * delta
	velocity = -global_transform.basis.z * speed

	# banking (visual only)
	var turn_sign := fwd.cross(turn).dot(Vector3.UP)
	bank = move_toward(bank, clampf(-turn_sign * 7.0, -1.0, 1.0), delta * 2.5)
	if body != null:
		body.rotation.z = lerpf(body.rotation.z, bank, delta * 4.0)

	# bomb release when close to the airfield
	if bomb_capacity > 0 and not has_bombed and game != null:
		var flat := Vector2(global_position.x - bomb_target.x, global_position.z - bomb_target.z).length()
		if flat < 1250.0 and global_position.y > 120.0:
			has_bombed = true
			for i in bomb_capacity:
				var off := Vector3(randf_range(-6, 6), -2.0, randf_range(-6, 6))
				game.spawn_bomb(global_position + off, velocity)

func _escape() -> void:
	if dead:
		return
	if not retreating:
		retreating = true
		escaped.emit(self)
	queue_free()

func take_damage(amount: float, hit_pos: Vector3, part := "body") -> void:
	if dead:
		return
	if part.begins_with("deer"):
		var idx := int(part.substr(4))
		if idx >= 0 and idx < deer_alive.size() and bool(deer_alive[idx]):
			deer_alive[idx] = false
			deer_killed += 1
			var node: Node3D = santa_deer[idx]
			if node != null:
				node.visible = false
			if game != null:
				game.on_deer_killed(self, idx, deer_killed)
			if deer_killed >= 12:
				_start_tumble(Vector3(0, -13, 0))
		return
	if part == "wingL" or part == "wingR":
		var side := "L" if part == "wingL" else "R"
		wing_hp[side] -= amount
		if wing_hp[side] <= 0.0 and not wing_broken:
			_break_wing(side)
	elif part == "tail":
		tail_hp -= amount
		if tail_hp <= 0.0 and not tail_broken:
			_break_tail()
	hp -= amount
	if game != null:
		game.on_aircraft_damaged(self, amount, hit_pos)
	if hp <= max_hp * 0.62:
		_ensure_smoke()
	if hp <= max_hp * 0.30:
		_ensure_fire()
	if hp <= 0.0 and not tumbling:
		_die()

func _start_tumble(vel: Vector3) -> void:
	if tumbling or dead:
		return
	tumbling = true
	tumble_t = 0.0
	velocity = vel
	if engine_sound != null:
		engine_sound.stop()
	_ensure_smoke()

func _break_wing(side: String) -> void:
	wing_broken = true
	var node: Node3D = wing_nodes.get(side)
	if node != null:
		node.visible = false
	var sgn := -1.0 if side == "L" else 1.0
	if game != null:
		game.fx.explosion(global_position + Vector3(sgn * 5.0, 0, 0), 0.8)
		game.fx.smoke_puff(global_position + Vector3(sgn * 5.0, 0, 0), 2.4, 4.0)
		if game.hud != null:
			game.hud.toast("机翼打断！")
	_start_tumble(Vector3(sgn * 6.0, -9.0, randf_range(-6, 6)))

func _break_tail() -> void:
	tail_broken = true
	var fin := body.get_node_or_null("Fin")
	if fin != null:
		fin.visible = false
	if game != null:
		game.fx.explosion(global_position + Vector3(0, 0, 4), 0.7)
		if game.hud != null:
			game.hud.toast("尾翼打断！")
	_start_tumble(Vector3(randf_range(-7, 7), -10.0, -6.0))

func _die() -> void:
	if dead:
		return
	dead = true
	collision.collision_layer = 0
	if engine_sound != null:
		engine_sound.stop()
	_ensure_smoke()
	_ensure_fire()
	velocity = -global_transform.basis.z * speed * 0.55 + Vector3(0, -6.0, 0)
	destroyed.emit(self)
	if game != null:
		game.on_aircraft_killed(self)
	if kind == "santa":
		if game != null:
			game.fx.explosion(global_position, 2.2)
			game.on_santa_down(self)
			for i in 7:
				game.fx.explosion(global_position + Vector3(randf_range(-8, 8), randf_range(-4, 4), randf_range(-8, 8)), 0.7)
			queue_free()
			return
	if game != null:
		game.fx.explosion(global_position, 1.7 if kind == "bomber" else 1.0)

func _wreck(delta: float) -> void:
	dead_time += delta
	velocity.y -= 9.81 * delta
	global_position += velocity * delta
	if body != null:
		body.rotation.z += delta * 1.8
		body.rotation.x += delta * 0.55
	if global_position.y < 3.0 or dead_time > 14.0:
		if game != null:
			game.fx.explosion(global_position, 1.4 if kind == "bomber" else 0.8)
		queue_free()

func _ensure_smoke() -> void:
	if smoke_fx != null:
		return
	smoke_fx = _make_trail(Color(0.30, 0.31, 0.33, 0.55), 34, 4.5, 2.4)
	add_child(smoke_fx)

func _ensure_fire() -> void:
	if fire_fx != null:
		return
	fire_fx = _make_trail(Color(1.0, 0.45, 0.12, 0.9), 22, 0.55, 1.2)
	fire_fx.position = Vector3(0, 0, 1.0)
	add_child(fire_fx)

func _make_trail(color: Color, amount: int, lifetime: float, puff: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	p.position = Vector3(0, 0, 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0.4)
	pm.spread = 24.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = puff * 0.6
	pm.scale_max = puff
	pm.color = color
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	if color.r > 0.8:
		mat.albedo_texture = MeshFactory.tex("res://textures/flash.png")
		mat.albedo_color = Color(3.0, 1.2, 0.4, 0.9)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		mat.albedo_texture = MeshFactory.tex("res://textures/smoke.png")
		mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	return p
