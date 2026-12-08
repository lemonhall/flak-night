extends MeshInstance3D
## One-shot expanding flash sprite.

var mat: StandardMaterial3D = null
var age := 0.0
var life := 0.18
var start_scale := 1.0
var end_scale := 2.0

func _ready() -> void:
	scale = Vector3.ONE * start_scale

func _process(delta: float) -> void:
	age += delta
	var t := clampf(age / life, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(start_scale, end_scale, sqrt(t))
	if mat != null:
		mat.albedo_color.a = 1.0 - t
	if age >= life:
		queue_free()
