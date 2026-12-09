extends Node3D
class_name GroundUnit
## Armored car that advances on the gun and rakes it with tracer fire.

var game = null
var hp := 260.0
var max_hp := 260.0
var dead := false
var speed := 12.0
var stop_dist := 75.0
var fire_t := 2.5
var t := 0.0
var hit_radius := 5.5
var kind := "tank"
var is_egg := false
var target_pos := Vector3.ZERO
var velocity := Vector3.ZERO

var collision: Area3D
var turret: Node3D
var muzzle: Marker3D
var lights: Array = []

func setup(p_game, p_position: Vector3, p_target: Vector3) -> void:
	game = p_game
	position = p_position
	target_pos = p_target

func _ready() -> void:
	var body := Node3D.new()
	body.name = "Body"
	body.scale = Vector3(1.8, 1.8, 1.8)
	add_child(body)
	var hull := MeshFactory.mat(Color(0.16, 0.18, 0.13), 0.25, 0.62)
	var dark := MeshFactory.mat(Color(0.055, 0.06, 0.06), 0.2, 0.8)
	MeshFactory.box(body, Vector3(3.2, 0.95, 5.6), Vector3(0, 1.05, 0), hull, Vector3.ZERO, "Hull")
	MeshFactory.box(body, Vector3(2.4, 0.55, 2.0), Vector3(0, 1.75, 0.2), hull, Vector3.ZERO, "Deck")
	# tracks and wheels
	for side in [-1.0, 1.0]:
		MeshFactory.box(body, Vector3(0.7, 0.85, 5.8), Vector3(side * 1.55, 0.55, 0), dark, Vector3.ZERO, "Track")
		for z in [-2.0, -0.7, 0.7, 2.0]:
			MeshFactory.cylinder(body, 0.36, 0.36, 0.75, Vector3(side * 1.55, 0.5, z), Mats.steel(), Vector3(0, 0, PI * 0.5), 12, "Wheel")
	# turret and gun
	turret = Node3D.new()
	turret.position = Vector3(0, 1.95, 0.1)
	body.add_child(turret)
	MeshFactory.box(turret, Vector3(2.0, 0.65, 2.2), Vector3(0, 0.1, 0), hull, Vector3.ZERO, "Turret")
	MeshFactory.cylinder(turret, 0.11, 0.13, 3.2, Vector3(0, 0.05, -2.2), Mats.gun_dark(), Vector3(PI * 0.5, 0, 0), 10, "Barrel")
	muzzle = Marker3D.new()
	muzzle.position = Vector3(0, 0.05, -3.85)
	turret.add_child(muzzle)
	# headlights + snow
	for side in [-1.0, 1.0]:
		MeshFactory.box(body, Vector3(0.34, 0.2, 0.1), Vector3(side * 0.9, 1.0, -2.82), MeshFactory.mat(Color(1, 0.9, 0.65), 0, 0.35, Color(1.0, 0.82, 0.5), 1.2), Vector3.ZERO, "Headlight")
	MeshFactory.box(body, Vector3(2.6, 0.02, 1.4), Vector3(0, 1.6, 0.6), Mats.snow_cap(), Vector3.ZERO, "Snow")
	MeshFactory.box(body, Vector3(0.12, 1.5, 0.12), Vector3(0.9, 2.55, 0.8), Mats.steel(), Vector3.ZERO, "Antenna")
	MeshFactory.sphere(body, 0.24, Vector3(0, 2.75, 0.9), MeshFactory.mat(Color(1, 0.1, 0.08), 0.0, 0.4, Color(1.0, 0.05, 0.03), 3.0), Vector3.ONE, 10, "Beacon")
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.86, 0.6)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, 1.5, -2.0)
	body.add_child(lamp)

	collision = Area3D.new()
	collision.collision_layer = 2
	collision.collision_mask = 0
	collision.monitoring = false
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 4.0
	cs.shape = sp
	cs.position = Vector3(0, 1.1, 0)
	collision.add_child(cs)
	add_child(collision)

func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	var to := target_pos - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > stop_dist:
		var dir := to.normalized()
		global_position += dir * speed * delta
		rotation.y = atan2(-dir.x, -dir.z)
	if turret != null:
		var aim := target_pos - turret.global_position
		aim.y = 0.0
		var want := atan2(-aim.x, -aim.z)
		turret.rotation.y = lerp_angle(turret.rotation.y, want - rotation.y, delta * 3.0)
	if dist < 1200.0:
		fire_t -= delta
		if fire_t <= 0.0:
			fire_t = randf_range(2.0, 3.2)
			if game != null:
				game.ground_fire(self, muzzle.global_position)

func take_damage(amount: float, hit_pos: Vector3, _part := "body") -> void:
	if dead:
		return
	hp -= amount
	if game != null:
		game.on_ground_damaged(self, amount, hit_pos)
	if hp <= 0.0:
		_die()

func part_for_shape(_index: int) -> String:
	return "body"

func display_name() -> String:
	return "装甲车"

func _die() -> void:
	if dead:
		return
	dead = true
	if collision != null:
		collision.collision_layer = 0
	if game != null:
		game.on_ground_killed(self)
		if game.fx != null:
			game.fx.explosion(global_position + Vector3(0, 1.4, 0), 1.3)
	queue_free()
