extends Node3D
## Ejected brass case with simple fake physics.

var vel := Vector3.ZERO
var spin := Vector3.ZERO
var age := 0.0
var life := 4.5

func _process(delta: float) -> void:
	age += delta
	vel.y -= 12.0 * delta
	position += vel * delta
	rotation += spin * delta
	if position.y < 0.26:
		position.y = 0.26
		vel.y = absf(vel.y) * 0.32
		vel.x *= 0.7
		vel.z *= 0.7
		spin *= 0.6
	if age > life:
		queue_free()
