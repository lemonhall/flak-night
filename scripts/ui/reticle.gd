extends Control
## Anti-aircraft sight reticle: crosshair, target brackets, ballistic lead pip.

var hud = null
var hit_t := 0.0
var font: SystemFont

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Consolas", "Segoe UI"])

func _process(delta: float) -> void:
	hit_t = maxf(0.0, hit_t - delta)
	queue_redraw()

func _draw() -> void:
	if hud == null or hud.gunner == null:
		return
	var g = hud.gunner
	var cam: Camera3D = g.camera()
	if cam == null:
		return
	var c := size * 0.5
	var zoom: float = clampf(float(g.zoom_amt), 0.0, 1.0)
	var col := Color(0.72, 1.0, 0.82, 0.92)

	# gun cross
	var gap := 7.0 + zoom * 4.0
	var arm := 15.0
	var w := 1.5
	draw_line(c + Vector2(-gap - arm, 0), c + Vector2(-gap, 0), col, w)
	draw_line(c + Vector2(gap, 0), c + Vector2(gap + arm, 0), col, w)
	draw_line(c + Vector2(0, -gap - arm), c + Vector2(0, -gap), col, w)
	draw_line(c + Vector2(0, gap), c + Vector2(0, gap + arm), col, w)
	draw_circle(c, 1.7, col)

	# mil ladder in the optic
	if zoom > 0.35:
		var a := Color(col.r, col.g, col.b, 0.42 * zoom)
		for i in range(1, 6):
			var dy := i * 36.0
			var half := 5.0 if i % 2 == 0 else 3.0
			draw_line(c + Vector2(-half, dy), c + Vector2(half, dy), a, 1.0)
			draw_line(c + Vector2(-half, -dy), c + Vector2(half, -dy), a, 1.0)
			draw_line(c + Vector2(dy, -half), c + Vector2(dy, half), a, 1.0)
			draw_line(c + Vector2(-dy, -half), c + Vector2(-dy, half), a, 1.0)

	# target bracket
	var target = g.target
	if target != null and is_instance_valid(target) and not target.dead:
		var tp: Vector3 = target.global_position
		if not cam.is_position_behind(tp):
			var sp := cam.unproject_position(tp)
			var dist: float = float(g.target_dist)
			var px_per_rad := size.y / deg_to_rad(cam.fov)
			var s := clampf(float(target.hit_radius) * 2.2 / maxf(dist, 1.0) * px_per_rad, 18.0, 150.0)
			var locked: bool = g.locked_target != null and g.locked_target == target
			var tcol := Color(0.45, 1.0, 0.72, 0.95) if locked else Color(1.0, 0.80, 0.45, 0.92)
			_draw_bracket(sp, s, tcol)
			var label := "%s  %d m" % [target.display_name(), int(dist)]
			draw_string(font, sp + Vector2(-110.0, s + 26.0), label, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 14, Color(1.0, 0.86, 0.58, 0.88))
			if locked:
				draw_string(font, sp + Vector2(-40.0, -s - 10.0), "LOCK", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 13, Color(0.5, 1.0, 0.78, 0.95))
			if dist > 3000.0:
				draw_string(font, sp + Vector2(-60, -s - 12), "OUT OF RANGE", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 13, Color(1, 0.4, 0.3, 0.9))

	# ballistic lead pip
	var lp: Vector3 = g.lead_point
	if not cam.is_position_behind(lp):
		var lpp := cam.unproject_position(lp)
		draw_arc(lpp, 8.0, 0.0, TAU, 28, Color(0.45, 0.88, 1.0, 0.95), 1.6)
		draw_circle(lpp, 1.8, Color(0.7, 0.95, 1.0, 0.95))
		draw_line(c, lpp, Color(0.4, 0.8, 1.0, 0.10), 1.0)

	# hit marker
	if hit_t > 0.0:
		var a := clampf(hit_t / 0.14, 0.0, 1.0)
		var hc := Color(1, 1, 1, a)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				draw_line(c + Vector2(sx * 5, sy * 5), c + Vector2(sx * 13, sy * 13), hc, 2.0)

	# zoom readout
	if zoom > 0.35:
		var d: float = float(g.target_dist)
		var txt := "RNG %s" % ("----" if d <= 0.0 else str(int(d)))
		draw_string(font, c + Vector2(-80, minf(size.y * 0.42, 330)), txt, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 15, Color(0.7, 1.0, 0.82, 0.75))

func _draw_bracket(p: Vector2, s: float, col: Color) -> void:
	var l := s * 0.38
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner: Vector2 = p + Vector2(sx * s, sy * s)
			draw_line(corner, corner + Vector2(-sx * l, 0), col, 1.6)
			draw_line(corner, corner + Vector2(0, -sy * l), col, 1.6)
