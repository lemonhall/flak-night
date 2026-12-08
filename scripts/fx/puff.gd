extends MeshInstance3D
## Expanding, fading smoke puff used for flak and explosions.

var mat: StandardMaterial3D = null
var age := 0.0
var life := 7.0
var start_scale := 2.0
var end_scale := 14.0
var rise := 1.1
var drift := Vector3.ZERO
var base_alpha := 0.55

func _ready() -> void:
	scale = Vector3.ONE * start_scale
	drift = Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	var s := randf_range(0.75, 1.25)
	end_scale *= s

func _process(delta: float) -> void:
	age += delta
	var t := clampf(age / life, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(start_scale, end_scale, sqrt(t))
	position += (drift + Vector3(0.0, rise, 0.0)) * delta
	if mat != null:
		var fade_in := smoothstep(0.0, 0.10, t)
		mat.albedo_color.a = base_alpha * fade_in * (1.0 - t) * (1.0 - t * 0.35)
	if age >= life:
		queue_free()
