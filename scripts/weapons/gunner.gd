extends Node3D
class_name Gunner
## First-person gunner: mouse lays the mount, LMB fires, 1/2/3 swaps the gun.

var game = null

var rig: Node3D = null
var yaw_node: Node3D = null
var pitch_node: Node3D = null
var cam: Camera3D = null
var cam_anchor: Node3D = null
var barrels: Array = []
var muzzles: Array = []

var preset_id := "twin35"
var preset: Dictionary = {}
var heat := 0.0
var overheated := false
var ammo := 420
var reloading := false
var reload_t := 0.0
var fire_accum := 0.0
var barrel_idx := 0
var recoil: Array = []
var cam_kick := 0.0
var shake := 0.0
var zoomed := false
var trigger := false
var fire_request := false
var yaw := 0.0
var pitch := deg_to_rad(18.0)
var target = null
var locked_target = null
var lead_point := Vector3.ZERO
var target_dist := 0.0
var shots_fired := 0
var can_control := true
var control_locked_reason := ""
var zoom_amt := 0.0
var sway_t := 0.0
var shots_since_puff := 0
var swap_flash := 0.0
var debug_zoom := false

const BASE_FOV := 72.0
const ZOOM_FOV := 24.0

func _ready() -> void:
	cam = Camera3D.new()
	cam.name = "GunnerCam"
	cam.fov = BASE_FOV
	cam.near = 0.05
	cam.far = 9000.0
	cam.current = true
	add_child(cam)
	_mount(preset_id)
	if not App.is_capture():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_control(enabled: bool, reason := "") -> void:
	can_control = enabled
	control_locked_reason = reason
	if not enabled:
		trigger = false
		fire_accum = 0.0

func camera() -> Camera3D:
	return cam

func aim_dir() -> Vector3:
	if cam == null:
		return Vector3.FORWARD
	return -cam.global_transform.basis.z

func _unhandled_input(event: InputEvent) -> void:
	if not can_control:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			fire_request = true
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		var sens := 0.00185 * App.sensitivity
		if Input.is_key_pressed(KEY_SHIFT):
			sens *= 0.32
		sens *= lerpf(1.0, 0.42, zoom_amt)
		yaw -= motion.relative.x * sens
		pitch -= motion.relative.y * sens
		pitch = clampf(pitch, deg_to_rad(-4.0), deg_to_rad(86.0))
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		match key:
			KEY_1, KEY_KP_1: switch_gun("twin35")
			KEY_2, KEY_KP_2: switch_gun("quad35")
			KEY_3, KEY_KP_3: switch_gun("s57")
			KEY_Q: switch_gun(GunData.next_id(preset_id, -1))
			KEY_E: switch_gun(GunData.next_id(preset_id, 1))
			KEY_R: start_reload()
			KEY_TAB: _cycle_lock(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)

func switch_gun(id: String) -> void:
	if id == preset_id or not can_control:
		return
	Sfx.play("ui_click", -6.0, 0.7)
	swap_flash = 1.0
	_mount(id)
	if game != null and game.hud != null:
		game.hud.toast("%s 已就位" % preset.get("name", id))

func _mount(id: String) -> void:
	if cam != null and cam.get_parent() != null:
		cam.get_parent().remove_child(cam)
	if rig != null:
		rig.queue_free()
	rig = Node3D.new()
	rig.name = "GunRig"
	add_child(rig)
	var built := GunModels.build(id, rig)
	yaw_node = built["yaw"]
	pitch_node = built["pitch"]
	cam_anchor = built["cam_anchor"]
	barrels = built["barrels"]
	muzzles = built["muzzles"]
	cam_anchor.add_child(cam)
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	cam.make_current()
	# small instrument light so the mount reads at night
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.76, 0.83, 0.96)
	fill.light_energy = 1.1
	fill.omni_range = 5.5
	fill.shadow_enabled = false
	fill.position = Vector3(0, 0.15, 0.5)
	cam_anchor.add_child(fill)

	preset_id = id
	preset = GunData.get_preset(id)
	ammo = int(preset.mag)
	heat = 0.0
	overheated = false
	reloading = false
	reload_t = 0.0
	fire_accum = 0.0
	fire_request = false
	barrel_idx = 0
	recoil.clear()
	for i in barrels.size():
		recoil.append(0.0)
	yaw_node.rotation.y = yaw
	pitch_node.rotation.x = pitch

func _process(delta: float) -> void:
	sway_t += delta
	swap_flash = move_toward(swap_flash, 0.0, delta * 4.0)
	if yaw_node == null or pitch_node == null:
		return

	# smooth mount motion (a heavy mount has a little inertia)
	var k := 1.0 - exp(-delta * 26.0)
	yaw_node.rotation.y = lerp_angle(yaw_node.rotation.y, yaw, k)
	pitch_node.rotation.x = lerpf(pitch_node.rotation.x, pitch, k)

	zoomed = can_control and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or debug_zoom)
	zoom_amt = move_toward(zoom_amt, 1.0 if zoomed else 0.0, delta * 4.5)

	trigger = can_control and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	# heat / reload
	heat = maxf(0.0, heat - float(preset.cool_rate) * delta)
	if overheated and heat <= 32.0:
		overheated = false
		if game != null and game.hud != null:
			game.hud.toast("炮管冷却完毕")
	if reloading:
		reload_t -= delta
		if reload_t <= 0.0:
			reloading = false
			ammo = int(preset.mag)
			heat = maxf(0.0, heat - 18.0)
			Sfx.play("ui_click", -8.0, 1.15)

	if (trigger or fire_request) and reloading == false and not overheated:
		if fire_request:
			fire_accum = maxf(fire_accum, 1.0)
		_try_fire(delta)
	else:
		fire_accum = 0.0
		if ammo <= 0 and not reloading:
			start_reload()
	fire_request = false

	# barrel recoil
	for i in barrels.size():
		if i >= recoil.size():
			break
		recoil[i] = move_toward(recoil[i], 0.0, delta * 1.9)
		var b: Dictionary = barrels[i]
		var node: Node3D = b["node"]
		node.position.z = float(b["z"]) + recoil[i]

	# camera recoil, shake and idle sway
	cam_kick = move_toward(cam_kick, 0.0, delta * 2.3)
	shake = move_toward(shake, 0.0, delta * 2.4)
	var fov := lerpf(BASE_FOV, ZOOM_FOV, ease(zoom_amt, 0.35))
	cam.fov = lerpf(cam.fov, fov, delta * 8.0) + cam_kick * 6.0
	var s := shake * shake
	var sway := Vector3(sin(sway_t * 0.55) * 0.0025, sin(sway_t * 0.83 + 1.3) * 0.0018, 0.0)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.012 * s
	cam.position = sway + sh
	cam.rotation = Vector3(pitch_node.rotation.x + cam_kick * 0.055, 0.0, sin(sway_t * 0.37) * 0.0025 + randf_range(-1, 1) * 0.004 * s)

	_update_target()

func start_reload() -> void:
	if reloading or ammo >= int(preset.mag):
		return
	reloading = true
	reload_t = float(preset.reload)
	Sfx.play("ui_click", -5.0, 0.82)
	if game != null and game.hud != null:
		game.hud.toast("装填中……")

func reload_progress() -> float:
	if not reloading:
		return 1.0
	return clampf(1.0 - reload_t / float(preset.reload), 0.0, 1.0)

func _try_fire(delta: float) -> void:
	if ammo <= 0:
		start_reload()
		return
	var rps := GunData.total_rps(preset)
	fire_accum += rps * delta
	var guard := 0
	while fire_accum >= 1.0 and ammo > 0 and guard < 10:
		fire_accum -= 1.0
		guard += 1
		_fire_one()

func _fire_one() -> void:
	if barrels.is_empty():
		return
	var idx := barrel_idx % barrels.size()
	barrel_idx = (barrel_idx + 1) % barrels.size()
	var b: Dictionary = barrels[idx]
	var marker: Marker3D = b["marker"]
	if marker == null or cam == null:
		return
	var muzzle_pos := marker.global_position
	var fwd := -cam.global_transform.basis.z
	var aim_pt := cam.global_position + fwd * 2200.0
	var dir := (aim_pt - muzzle_pos).normalized()
	var spread := deg_to_rad(float(preset.spread)) * (1.0 + heat / 100.0 * 0.9)
	dir = _spread_dir(dir, spread)
	var speed := float(preset.velocity) * randf_range(0.985, 1.015)
	var fuse := 2.9
	if target != null and is_instance_valid(target) and not target.dead:
		fuse = clampf(target_dist / speed + 0.10, 0.22, 6.0)
	if game != null:
		game.spawn_shell(muzzle_pos, dir * speed, float(preset.damage), float(preset.burst_radius), fuse, int(preset.caliber))
		if game.fx != null:
			game.fx.muzzle_flash(muzzle_pos, dir, int(preset.caliber), idx)
			shots_since_puff += 1
			if shots_since_puff >= 7 and heat > 35.0:
				shots_since_puff = 0
				game.fx.smoke_puff(muzzle_pos + dir * 0.6, 0.9, 2.5)
			if idx == 0 or randf() < 0.25:
				game.fx.eject_casing(muzzle_pos - dir * 0.5, dir)
	# feedback
	var vol := -1.0 if int(preset.caliber) < 50 else 0.0
	var key := "cannon35" if int(preset.caliber) < 50 else "cannon57"
	Sfx.play(key, vol, randf_range(0.94, 1.06))
	recoil[idx] = minf(recoil[idx] + float(preset.recoil) * 1.25, float(preset.recoil) * 2.4)
	cam_kick = minf(cam_kick + float(preset.recoil) * 2.6, 0.55)
	shake = minf(shake + 0.42, 1.8)
	shots_fired += 1
	ammo -= 1
	heat = minf(100.0, heat + float(preset.heat_per_shot))
	if heat >= 100.0 and not overheated:
		overheated = true
		Sfx.play("alarm", -10.0, 1.3)
		if game != null and game.hud != null:
			game.hud.toast("炮管过热！等待冷却")

func _spread_dir(dir: Vector3, angle: float) -> Vector3:
	if angle <= 0.00001:
		return dir
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.RIGHT
	var right := dir.cross(up).normalized()
	var up2 := right.cross(dir).normalized()
	var a := randf() * TAU
	var r := sqrt(randf()) * tan(angle)
	return (dir + right * cos(a) * r + up2 * sin(a) * r).normalized()

func _update_target() -> void:
	if game == null or cam == null:
		return
	var cam_pos := cam.global_position
	var fwd := -cam.global_transform.basis.z
	if locked_target != null:
		if not is_instance_valid(locked_target) or locked_target.dead:
			locked_target = null
		else:
			target = locked_target
			target_dist = cam_pos.distance_to(target.global_position)
			lead_point = _lead_point(target.global_position, target.velocity, _first_muzzle())
			return
	var best = null
	var best_score := INF
	var list: Array = game.all_targets()
	for item in list:
		if item == null or not is_instance_valid(item) or item.dead:
			continue
		var to: Vector3 = item.global_position - cam_pos
		var dist := to.length()
		if dist < 30.0 or dist > 4600.0:
			continue
		var ang := rad_to_deg(fwd.angle_to(to.normalized()))
		if ang > 32.0:
			continue
		var sc := ang + dist * 0.0012
		if sc < best_score:
			best_score = sc
			best = item
	target = best
	if target != null and is_instance_valid(target):
		target_dist = cam_pos.distance_to(target.global_position)
		lead_point = _lead_point(target.global_position, target.velocity, _first_muzzle())
	else:
		target_dist = 0.0
		lead_point = cam_pos + fwd * 2200.0

func _cycle_lock(dir: int) -> void:
	if game == null or cam == null:
		return
	var cam_pos := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var arr: Array = []
	for item in game.all_targets():
		if item != null and is_instance_valid(item) and not item.dead:
			arr.append(item)
	if arr.is_empty():
		locked_target = null
		if game.hud != null:
			game.hud.toast("没有可锁定的目标")
		return
	arr.sort_custom(func(a, b) -> bool:
		var da: float = fwd.angle_to((a.global_position - cam_pos).normalized())
		var db: float = fwd.angle_to((b.global_position - cam_pos).normalized())
		return da < db)
	var idx := arr.find(locked_target)
	if idx < 0:
		idx = 0 if dir > 0 else arr.size() - 1
	else:
		idx = (idx + dir + arr.size()) % arr.size()
	locked_target = arr[idx]
	if game.hud != null:
		game.hud.toast("锁定 · " + String(locked_target.display_name()))

func _first_muzzle() -> Vector3:
	if muzzles.size() > 0 and muzzles[0] != null:
		return (muzzles[0] as Marker3D).global_position
	return cam.global_position if cam != null else global_position

func _lead_point(tp: Vector3, tv: Vector3, muzzle: Vector3) -> Vector3:
	var p := tp
	var speed := float(preset.velocity)
	for i in 6:
		var t := muzzle.distance_to(p) / speed
		p = tp + tv * t + Vector3(0.0, 4.905 * t * t, 0.0)
	return p

func hud_state() -> Dictionary:
	return {
		"preset": preset,
		"ammo": ammo,
		"heat": heat,
		"overheated": overheated,
		"reloading": reloading,
		"reload_progress": reload_progress(),
		"zoom": zoom_amt,
		"target": target,
		"target_dist": target_dist,
		"lead_point": lead_point,
		"camera": cam,
		"shake": shake,
	}
