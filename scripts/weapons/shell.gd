extends Node3D
class_name Shell
## 35/57mm tracer with gravity, raycast hit detection and proximity fuse.

var velocity := Vector3.ZERO
var damage := 20.0
var radius := 6.0
var fuse := 3.0
var age := 0.0
var travelled := 0.0
var max_range := 4200.0
var game = null
var caliber := 35
var dead := false

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 3.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshFactory.tex("res://textures/tracer.png")
	mat.albedo_color = Color(3.6, 2.0, 0.8, 1.0)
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
	add_child(mi)
	if caliber >= 50:
		mi.scale = Vector3.ONE * 1.5

func setup(pos: Vector3, vel: Vector3, dmg: float, rad: float, fuse_time: float, cal: int) -> void:
	global_position = pos
	velocity = vel
	damage = dmg
	radius = rad
	fuse = fuse_time
	caliber = cal

func _physics_process(delta: float) -> void:
	if dead:
		return
	age += delta
	if age >= fuse:
		_burst()
		return
	var prev := global_position
	velocity.y -= 9.81 * delta
	var next := prev + velocity * delta
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(prev, next, 2)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.hit_from_inside = true
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var collider = hit.get("collider")
		global_position = hit.get("position", next)
		if game != null:
			game.on_shell_hit(self, collider, global_position, int(hit.get("shape", -1)))
		_burst()
		return
	global_position = next
	travelled += prev.distance_to(next)
	if game != null:
		var ac = game.shell_proximity(global_position, radius + 2.5)
		if ac != null:
			_burst()
			return
	if travelled > max_range:
		_burst()

func _burst() -> void:
	if dead:
		return
	dead = true
	if game != null:
		game.on_flak_burst(global_position, radius, damage)
		if game.fx != null:
			game.fx.flak_burst(global_position, radius, caliber)
	queue_free()
