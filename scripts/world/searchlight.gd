extends Node3D
## Sweeping searchlight. Expects a child named "Yaw"/"Pitch" hierarchy.

var base_yaw := 0.0
var sweep := 0.45
var speed := 0.11
var t := 0.0

func _ready() -> void:
	t = randf() * 30.0

func _process(delta: float) -> void:
	t += delta
	var yaw_node := get_node_or_null("Yaw") as Node3D
	if yaw_node == null:
		return
	yaw_node.rotation.y = base_yaw + sin(t * speed) * sweep + sin(t * speed * 0.37) * 0.12
	var pitch := yaw_node.get_node_or_null("Pitch") as Node3D
	if pitch != null:
		pitch.rotation.x = deg_to_rad(58.0) + sin(t * speed * 0.73 + 0.9) * 0.12
