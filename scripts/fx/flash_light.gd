extends OmniLight3D
## Short lived explosion / muzzle light.

var age := 0.0
var life := 0.2
var peak := 12.0
var start_range := 20.0

func _process(delta: float) -> void:
	age += delta
	var t := clampf(age / life, 0.0, 1.0)
	light_energy = peak * pow(1.0 - t, 2.2)
	omni_range = start_range * (0.4 + 0.6 * (1.0 - t))
	if age >= life:
		queue_free()
