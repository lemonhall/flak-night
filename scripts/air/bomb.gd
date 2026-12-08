extends Node3D
## Falling bomb dropped by bombers. Damages the base on impact.

var velocity := Vector3.ZERO
var game = null
var age := 0.0
var impact_damage := 14.0

func _ready() -> void:
	var mat := MeshFactory.mat(Color(0.16, 0.17, 0.14), 0.6, 0.45)
	var body := MeshFactory.cylinder(self, 0.16, 0.20, 0.9, Vector3.ZERO, mat, Vector3.ZERO, 10, "Bomb")
	MeshFactory.cylinder(self, 0.0, 0.16, 0.32, Vector3(0, 0.6, 0), mat, Vector3.ZERO, 10, "Nose")
	for i in 4:
		var a := i * PI * 0.5
		MeshFactory.box(self, Vector3(0.42, 0.28, 0.02), Vector3(cos(a) * 0.2, -0.42, sin(a) * 0.2), mat, Vector3(0, -a, 0), "Fin")

func setup(p_game: Node, vel: Vector3, damage: float) -> void:
	game = p_game
	velocity = vel
	impact_damage = damage

func _physics_process(delta: float) -> void:
	age += delta
	velocity.y -= 9.81 * delta
	global_position += velocity * delta
	rotation.x += delta * 1.2
	if global_position.y <= 1.2 or age > 16.0:
		if game != null:
			game.on_bomb_impact(global_position, impact_damage)
		queue_free()
