extends Node3D
## FLAK NIGHT gameplay: night airfield, gunner, waves of aircraft, Santa easter egg.

var aircraft: Array[Aircraft] = []
var ground_units: Array = []
var score := 0
var base_hp := 150.0
var base_max := 150.0
var wave := 0
var stage := 0
var pending_wave := 0
var boss_ac = null
var victory := false
var wave_sub := ""
var wave_active := false
var spawn_queue: Array = []
var wave_time := 0.0
var intermission := 5.0
var game_over := false
var paused := false

var gunner: Gunner
var hud: HUD
var fx: FX
var world_env: WorldEnvironment
var moon: DirectionalLight3D
var airfield_root: Node3D
var snow: GPUParticles3D

var santa_count := 0
var santa_mode := false
var santa_timer := 0.0
var santa_wait := 45.0
var wave_bearing := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_build_stage_world(0)

	fx = FX.new()
	fx.name = "FX"
	fx.game = self
	add_child(fx)

	gunner = Gunner.new()
	gunner.name = "Gunner"
	gunner.game = self
	add_child(gunner)

	hud = HUD.new()
	hud.name = "HUD"
	hud.game = self
	hud.gunner = gunner
	add_child(hud)

	Sfx.play_music("music_combat", 2.0)
	Sfx.start_wind()
	santa_wait = randf_range(30.0, 50.0)
	start_wave(0)

	if App.is_capture():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		gunner.set_control(false)
		call_deferred("_run_capture")
	elif App.autoplay:
		call_deferred("_run_autoplay")
	elif App.bombtest:
		call_deferred("_run_bombtest")
	elif App.pausetest:
		call_deferred("_run_pausetest")
	elif App.wavetest:
		call_deferred("_run_wavetest")
	elif App.santatest:
		call_deferred("_run_santatest")
	elif App.groundtest:
		call_deferred("_run_groundtest")
	elif App.stagetest:
		call_deferred("_run_stagetest")

func _build_stage_world(index: int) -> void:
	if world_env != null:
		world_env.queue_free()
	if moon != null:
		moon.queue_free()
	if airfield_root != null:
		airfield_root.queue_free()
	world_env = EnvBuilder.create_environment(App.quality, index)
	add_child(world_env)
	moon = EnvBuilder.create_moon(index)
	add_child(moon)
	airfield_root = Node3D.new()
	airfield_root.name = "Airfield"
	add_child(airfield_root)
	var built := EnvBuilder.build_airfield(airfield_root, App.quality, index)
	snow = built["snow"]

func _process(delta: float) -> void:
	if paused or game_over:
		return
	wave_time += delta

	if not santa_mode:
		# spawn queue
		while spawn_queue.size() > 0 and float(spawn_queue[0]["t"]) <= wave_time:
			var s: Dictionary = spawn_queue.pop_front()
			if bool(s.get("ground", false)):
				spawn_ground_unit()
			else:
				spawn_aircraft(String(s["kind"]), float(s["alt"]), int(s.get("boss", 0)), int(s.get("stage", stage)))

		# wave completion
		if wave_active and spawn_queue.is_empty():
			var alive := 0
			for ac in all_targets():
				if ac.kind != "santa" and not ac.is_egg:
					alive += 1
			if alive == 0:
				wave_active = false
				if wave >= 9:
					_stage_clear()
				else:
					intermission = 6.0
					pending_wave = wave + 1
					var bonus := 150 * (stage * 10 + wave + 1)
					score += bonus
					base_hp = minf(base_max, base_hp + 8.0)
					hud.show_banner("空域清空", "STAGE %d · WAVE %d 完成   +%d   维修 +8" % [stage + 1, wave + 1, bonus])
					Sfx.play("horn", -8.0, 1.05)

		if not wave_active and not game_over:
			intermission -= delta
			if intermission <= 0.0:
				start_wave(pending_wave)

	# boss bar
	if boss_ac != null and is_instance_valid(boss_ac) and not boss_ac.dead:
		if hud != null:
			hud.update_boss(boss_ac)
	else:
		boss_ac = null
		if hud != null:
			hud.hide_boss()

	# stage easter egg: one per stage, not during boss waves
	if not santa_mode and wave >= 2 and wave != 4 and wave != 9 and santa_count < 1:
		santa_timer += delta
		if santa_timer > santa_wait:
			santa_timer = 0.0
			spawn_stage_egg()

	# clean list
	for i in range(aircraft.size() - 1, -1, -1):
		if not is_instance_valid(aircraft[i]):
			aircraft.remove_at(i)

	if snow != null and gunner != null and gunner.camera() != null:
		snow.global_position = gunner.camera().global_position

func start_wave(index: int) -> void:
	wave = index
	wave_active = true
	wave_time = 0.0
	spawn_queue.clear()
	boss_ac = null
	if hud != null:
		hud.hide_boss()
	var w: Dictionary = Waves.get_wave(stage, index)
	wave_bearing = randf() * TAU
	var bearing_deg := int(rad_to_deg(wave_bearing)) % 360
	if bearing_deg < 0:
		bearing_deg += 360
	wave_sub = "%s  ·  方位 %03d" % [String(w.get("sub", "")), bearing_deg]
	var t := 0.0
	for unit in w["units"]:
		t += float(unit.get("delay", 0.0))
		for i in int(unit["count"]):
			spawn_queue.append({
				"t": t, "kind": String(unit["kind"]), "alt": float(unit["alt"]),
				"ground": bool(unit.get("ground", false)),
				"boss": int(unit.get("boss", 0)), "stage": stage,
			})
			t += randf_range(2.2, 3.4)
	if hud != null:
		hud.show_banner("STAGE %02d · WAVE %02d" % [stage + 1, index + 1], wave_sub)
		if index == 0 and stage == 0:
			hud.toast("右键开镜 · 瞄准青色提前点")
	Sfx.play("horn", -6.0)
	# swing the mount toward the incoming bearing so the player sees the raid
	if gunner != null and not App.is_capture() and not App.autoplay:
		gunner.yaw = atan2(cos(wave_bearing), sin(wave_bearing))
		gunner.pitch = deg_to_rad(34.0)

func spawn_aircraft(kind: String, alt: float, p_boss := 0, p_stage := -1) -> Aircraft:
	var bearing := wave_bearing + randf_range(-0.16, 0.16)
	var inward := Vector3(-cos(bearing), 0.0, -sin(bearing))
	var side := Vector3(-sin(bearing), 0.0, cos(bearing))
	var cross_dist := randf_range(360.0, 460.0) if p_boss > 0 else randf_range(500.0, 650.0)
	var half_span := 300.0 if p_boss > 0 else 520.0
	var cross_center := inward * cross_dist
	cross_center.y = alt
	var entry := cross_center - side * half_span
	entry.y = alt
	var exit := cross_center + side * half_span
	exit.y = alt * 0.95
	var egress := exit - inward * 1100.0
	egress.y = alt * 1.1
	var ac := Aircraft.new()
	ac.setup(kind, self, p_boss, stage if p_stage < 0 else p_stage)
	ac.position = entry
	ac.bomb_target = Vector3.ZERO
	ac.retreat_index = 1
	add_child(ac)
	ac.set_path([exit, egress])
	aircraft.append(ac)
	ac.escaped.connect(_on_aircraft_escaped)
	if p_boss > 0:
		boss_ac = ac
		if hud != null:
			hud.show_boss(ac)
		Sfx.play("alarm", -4.0, 0.75)
		hud.show_banner("警告 · BOSS" if p_boss == 2 else "警告 · 精英目标", ac.display_name())
	return ac

func spawn_ground_unit() -> void:
	# ground raids come across the open runway side, not from behind the hangars
	var pos := Vector3(randf_range(-220.0, 220.0), 0.0, randf_range(280.0, 360.0))
	var gu := GroundUnit.new()
	gu.setup(self, pos, Vector3.ZERO)
	add_child(gu)
	ground_units.append(gu)
	if hud != null:
		hud.toast("地面装甲车接近 —— 压低炮口")

func ground_fire(gu: GroundUnit, muzzle_pos: Vector3) -> void:
	if game_over or paused:
		return
	base_hp -= 1.0
	if hud != null:
		hud.damage_flash(0.18)
	if gunner != null:
		gunner.shake = minf(gunner.shake + 0.35, 1.5)
	Sfx.play_at("cannon35", muzzle_pos, -8.0, 0.62, 90.0)
	if fx != null:
		fx.smoke_puff(Vector3(randf_range(-14, 14), 0.5, randf_range(-14, 14)), 1.1, 1.8)
	if base_hp <= 0.0:
		base_hp = 0.0
		_game_over()

func on_ground_damaged(gu: GroundUnit, amount: float, pos: Vector3) -> void:
	if fx != null:
		fx.hit_sparks(pos, amount > 60.0)
	if hud != null:
		hud.hit_marker()

func on_ground_killed(gu: GroundUnit) -> void:
	ground_units.erase(gu)
	score += 320
	if hud != null:
		hud.add_kill("装甲车   +320", Color(1.0, 0.8, 0.5))
		hud.toast("装甲车被击毁")

func _clear_for_santa() -> void:
	spawn_queue.clear()
	for ac in aircraft:
		if is_instance_valid(ac) and ac.kind != "santa":
			ac.queue_free()
	aircraft.clear()
	for gu in ground_units:
		if is_instance_valid(gu):
			gu.queue_free()
	ground_units.clear()
	boss_ac = null
	if hud != null:
		hud.hide_boss()
		wave_active = false
		intermission = 999.0
		hud.show_banner("空袭暂停", "夜空中只剩下铃铛声……")

func _exit_santa_mode() -> void:
	if not santa_mode:
		return
	santa_mode = false
	Sfx.stop_santa_bells()
	wave_active = false
	wave_time = 0.0
	pending_wave = wave
	intermission = 4.0
	santa_timer = 0.0

func spawn_stage_egg() -> void:
	var egg := Waves.egg(stage)
	if String(egg.get("type", "santa")) == "santa":
		spawn_santa(String(egg.get("name", "圣诞老人")), int(egg.get("score", 5000)))
	else:
		santa_count += 1
		_spawn_egg_aircraft(egg)

func _spawn_egg_aircraft(egg: Dictionary) -> void:
	santa_mode = true
	_clear_for_santa()
	var bearing := randf() * TAU
	var start := Vector3(cos(bearing) * 650.0, 300.0, sin(bearing) * 650.0)
	var mid := Vector3(cos(bearing + 0.75) * 400.0, 280.0, sin(bearing + 0.75) * 400.0)
	var end := Vector3(cos(bearing + 1.6) * 900.0, 340.0, sin(bearing + 1.6) * 900.0)
	var ac := Aircraft.new()
	ac.setup(String(egg.get("kind", "jet")), self, 0, stage)
	ac.position = start
	ac.display_override = String(egg.get("name", "彩蛋"))
	ac.is_egg = true
	ac.max_hp = 800.0 + float(stage) * 180.0
	ac.hp = ac.max_hp
	ac.score_value = int(egg.get("score", 3000))
	ac.speed = 55.0
	add_child(ac)
	ac.body.scale *= Vector3(1.15, 1.15, 1.15)
	ac.hit_radius *= 1.15
	ac.set_path([mid, end])
	aircraft.append(ac)
	ac.escaped.connect(_on_aircraft_escaped)
	_tint_egg(ac, egg.get("color", Color(1.0, 0.8, 0.3)), String(egg.get("name", "")).contains("幽灵"))
	if gunner != null and not App.is_capture() and not App.autoplay:
		var to := mid - gunner.camera().global_position
		gunner.yaw = atan2(-to.x, -to.z)
		gunner.pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.05, 1.25)
	Sfx.play("sparkle", -3.0, 0.9)
	if hud != null:
		hud.toast("%s 出现了 —— 彩蛋 +%d" % [ac.display_override, ac.score_value])

func _tint_egg(ac: Aircraft, color: Color, ghost: bool) -> void:
	var stack: Array = [ac.body]
	while stack.size() > 0:
		var n: Node3D = stack.pop_back()
		for c in n.get_children():
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				var m := mi.get_active_material(0)
				if m is StandardMaterial3D:
					var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
					d.albedo_color = color
					d.emission_enabled = true
					d.emission = color
					d.emission_energy_multiplier = 2.4
					if ghost:
						d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						d.albedo_color.a = 0.58
						d.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mi.set_surface_override_material(0, d)
			if c is Node3D:
				stack.append(c)
	var halo := ac.get_node_or_null("Halo") as MeshInstance3D
	if halo != null and halo.mesh != null and halo.mesh.material is StandardMaterial3D:
		var hm: StandardMaterial3D = (halo.mesh.material as StandardMaterial3D).duplicate()
		hm.albedo_color = Color(color.r, color.g, color.b, 0.28)
		halo.mesh.material = hm
		halo.scale *= 1.5

func _stage_clear() -> void:
	var cleared := stage
	stage += 1
	wave = 0
	pending_wave = 0
	wave_active = false
	santa_count = 0
	santa_timer = 0.0
	santa_wait = randf_range(30.0, 48.0)
	boss_ac = null
	if hud != null:
		hud.hide_boss()
	base_hp = minf(base_max, base_hp + 20.0)
	if stage >= Waves.STAGE_COUNT:
		_victory()
		return
	stage = mini(stage, Waves.STAGE_COUNT - 1)
	_build_stage_world(stage)
	intermission = 8.0
	var bonus := 500 * (cleared + 1)
	score += bonus
	if hud != null:
		hud.show_banner("STAGE %02d CLEAR" % (cleared + 1), "下一关：%s   +%d   维修 +20" % [Waves.stage_name(stage), bonus])
	Sfx.play("horn", -4.0, 1.1)

func _victory() -> void:
	if game_over:
		return
	game_over = true
	victory = true
	santa_mode = false
	Sfx.stop_santa_bells()
	if gunner != null:
		gunner.set_control(false, "victory")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	App.record_score(score)
	if hud != null:
		hud.show_victory(score, App.best_score)
	Sfx.stop_music(1.5)
	Sfx.play("horn", -2.0, 1.2)

func spawn_santa(egg_name := "圣诞老人", egg_score := 5000) -> void:
	santa_mode = true
	santa_count += 1
	_clear_for_santa()
	var bearing := randf() * TAU
	var start := Vector3(cos(bearing) * 650.0, 280.0, sin(bearing) * 650.0)
	var mid := Vector3(cos(bearing + 0.75) * 400.0, 260.0, sin(bearing + 0.75) * 400.0)
	var end := Vector3(cos(bearing + 1.6) * 900.0, 320.0, sin(bearing + 1.6) * 900.0)
	var ac := Aircraft.new()
	ac.setup("santa", self)
	ac.position = start
	ac.display_override = egg_name
	ac.is_egg = true
	ac.score_value = egg_score
	ac.max_hp = 2200.0 + float(stage) * 220.0
	ac.hp = ac.max_hp
	add_child(ac)
	ac.set_path([mid, end])
	aircraft.append(ac)
	ac.escaped.connect(_on_aircraft_escaped)
	Sfx.start_santa_bells()
	if gunner != null and not App.is_capture() and not App.autoplay:
		var to := mid - gunner.camera().global_position
		gunner.yaw = atan2(-to.x, -to.z)
		gunner.pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.05, 1.25)
	hud.toast("%s 来了 —— 专心打他" % egg_name)

func _on_aircraft_escaped(ac: Aircraft) -> void:
	aircraft.erase(ac)
	if ac.kind == "santa" or ac.is_egg:
		if ac.kind == "santa":
			Sfx.stop_santa_bells()
		_exit_santa_mode()
		if hud != null:
			hud.toast("刚才那是…… 什么东西？")
		return
	base_hp -= 4.0
	if hud != null:
		hud.toast("敌机突破防线   -4%")
		hud.damage_flash(0.5)
	if base_hp <= 0.0:
		base_hp = 0.0
		_game_over()

func on_aircraft_damaged(ac: Aircraft, amount: float, pos: Vector3) -> void:
	if fx != null:
		fx.hit_sparks(pos, amount > 60.0)
	if hud != null:
		hud.hit_marker()
	if ac.kind == "santa" and fx != null:
		Sfx.play_at("sparkle", pos, -2.0, randf_range(0.9, 1.2), 90.0)

func on_aircraft_killed(ac: Aircraft) -> void:
	aircraft.erase(ac)
	if ac.kind != "santa":
		score += ac.score_value
	if ac.boss_tier > 0:
		boss_ac = null
		if hud != null:
			hud.hide_boss()
			hud.show_banner("BOSS 击落", "%s   +%d" % [ac.display_name(), ac.score_value])
	if ac.is_egg and ac.kind != "santa":
		_exit_santa_mode()
		if hud != null:
			hud.show_banner(ac.display_override, "彩蛋击落   +%d" % ac.score_value)
	if hud != null:
		hud.add_kill("%s   +%d" % [ac.display_name(), ac.score_value], Color(1.0, 0.82, 0.5))
	if ac.kind == "bomber" and hud != null and ac.boss_tier == 0:
		hud.toast("重轰炸机坠毁")

func on_santa_down(ac: Aircraft) -> void:
	Sfx.stop_santa_bells()
	_exit_santa_mode()
	score += ac.score_value
	if hud != null:
		hud.show_banner("圣诞快乐？", "你击落了%s……   +%d" % [ac.display_name(), ac.score_value])
		hud.add_kill("SANTA   +%d" % ac.score_value, Color(1.0, 0.45, 0.45))
	Sfx.play("sparkle", -2.0, 0.9)
	if fx != null:
		for i in 8:
			fx.explosion(ac.global_position + Vector3(randf_range(-10, 10), randf_range(-6, 6), randf_range(-10, 10)), 0.6)

func all_targets() -> Array:
	var out: Array = []
	for ac in aircraft:
		if is_instance_valid(ac) and not ac.dead:
			out.append(ac)
	for gu in ground_units:
		if is_instance_valid(gu) and not gu.dead:
			out.append(gu)
	return out

func on_shell_hit(shell: Shell, collider: Object, pos: Vector3, shape_idx := -1) -> void:
	if collider is Area3D:
		var parent := (collider as Area3D).get_parent()
		if parent != null and parent.has_method("take_damage"):
			var part := "body"
			if parent.has_method("part_for_shape"):
				part = String(parent.part_for_shape(shape_idx))
			parent.take_damage(shell.damage, pos, part)
			return
	if fx != null:
		fx.hit_sparks(pos)

func on_deer_killed(ac: Aircraft, index: int, total: int) -> void:
	score += 200
	if ac != null and index >= 0 and index < ac.santa_deer.size():
		var node: Node3D = ac.santa_deer[index]
		if node != null and fx != null:
			fx.explosion(node.global_position, 0.55)
			fx.smoke_puff(node.global_position, 1.8, 4.0)
			Sfx.play_at("sparkle", node.global_position, -2.0, 1.1, 80.0)
	if hud != null:
		hud.hit_marker()
		hud.toast("击落一只麋鹿   %d / 12" % total)
		hud.add_kill("麋鹿   +200", Color(1.0, 0.75, 0.55))
	if total >= 12 and hud != null:
		hud.show_banner("驯鹿全灭", "雪橇开始下坠……")

func shell_proximity(pos: Vector3, radius: float) -> Node3D:
	for ac in all_targets():
		var d: float = ac.global_position.distance_to(pos)
		if d <= radius + float(ac.hit_radius) * 0.45:
			return ac
	return null

func on_flak_burst(pos: Vector3, radius: float, damage: float) -> void:
	for ac in all_targets():
		var d: float = ac.global_position.distance_to(pos)
		if d < radius + float(ac.hit_radius):
			var f := clampf(1.0 - d / maxf(radius + float(ac.hit_radius), 1.0), 0.15, 1.0)
			ac.take_damage(damage * 0.55 * f, pos)

func spawn_shell(pos: Vector3, vel: Vector3, dmg: float, radius: float, fuse_time: float, caliber: int) -> void:
	if fx != null:
		fx.spawn_shell(pos, vel, dmg, radius, fuse_time, caliber)

func spawn_bomb(pos: Vector3, vel: Vector3) -> void:
	var b := Node3D.new()
	b.set_script(load("res://scripts/air/bomb.gd"))
	b.set("game", self)
	add_child(b)
	b.global_position = pos
	b.setup(self, vel, 10.0)

func on_bomb_impact(pos: Vector3, damage: float) -> void:
	if fx != null:
		fx.explosion(pos, 1.8)
	if hud != null:
		hud.damage_flash(1.0)
		hud.flash(0.35)
	shake_from(pos, 2.4)
	Sfx.play("alarm", -4.0, 0.85)
	if pos.distance_to(Vector3.ZERO) < 300.0:
		base_hp -= damage
		if base_hp <= 0.0:
			base_hp = 0.0
			_game_over()

func shake_from(pos: Vector3, amount: float) -> void:
	if gunner == null or gunner.camera() == null:
		return
	var d := pos.distance_to(gunner.camera().global_position)
	var f := clampf(1.0 - d / 2600.0, 0.0, 1.0)
	gunner.shake = minf(gunner.shake + amount * f * 1.6, 2.6)

func _game_over() -> void:
	if game_over:
		return
	game_over = true
	santa_mode = false
	Sfx.stop_santa_bells()
	if gunner != null:
		gunner.set_control(false, "game over")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	App.record_score(score)
	if hud != null:
		hud.show_game_over(score, App.best_score)
	Sfx.stop_music(1.5)
	Sfx.play("alarm", 0.0, 0.7)

func toggle_pause() -> void:
	if game_over:
		return
	paused = not paused
	get_tree().paused = paused
	if gunner != null:
		gunner.set_control(not paused)
	if hud != null:
		if paused:
			hud.show_pause()
		else:
			hud.hide_overlay()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if App.is_capture():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			toggle_pause()
			get_viewport().set_input_as_handled()

func _run_stagetest() -> void:
	await get_tree().create_timer(0.6).timeout
	print("STAGETEST start stage=%d wave=%d name=%s" % [stage, wave, Waves.stage_name(stage)])
	start_wave(3)
	var queued_tanks := 0
	for s in spawn_queue:
		if bool(s.get("ground", false)):
			queued_tanks += 1
	print("STAGETEST wave4 ground_units_queued=", queued_tanks)
	start_wave(4)
	await get_tree().create_timer(0.3).timeout
	var boss = boss_ac
	print("STAGETEST boss=", boss != null, " name=", boss.display_name() if boss != null else "-", " hp=", boss.hp if boss != null else 0)
	if boss != null:
		boss.take_damage(999999.0, boss.global_position, "body")
	await get_tree().create_timer(0.2).timeout
	print("STAGETEST boss_after=", boss_ac)
	_stage_clear()
	print("STAGETEST after_clear stage=%d wave=%d name=%s" % [stage, wave, Waves.stage_name(stage)])
	intermission = 0.01
	await get_tree().create_timer(0.25).timeout
	print("STAGETEST next_wave wave=%d active=%s planes=%d" % [wave, str(wave_active), aircraft.size()])
	stage = 1
	wave = 2
	santa_count = 0
	santa_timer = 0.0
	santa_wait = 0.01
	await get_tree().create_timer(0.3).timeout
	print("STAGETEST egg mode=", santa_mode, " planes=", aircraft.size())
	if aircraft.size() > 0:
		var e = aircraft[aircraft.size() - 1]
		print("STAGETEST egg name=", e.display_name(), " is_egg=", e.is_egg, " hp=", e.hp)
	santa_mode = false
	stage = 9
	wave = 9
	_stage_clear()
	print("STAGETEST victory=", victory, " game_over=", game_over)
	get_tree().quit()

func _run_santatest() -> void:
	await get_tree().create_timer(1.2).timeout
	print("SANTATEST pre mode=", santa_mode, " planes=", aircraft.size())
	spawn_santa()
	print("SANTATEST post mode=", santa_mode, " count=", santa_count, " planes=", aircraft.size(), " bells=", Sfx.santa_bells_playing())
	await get_tree().create_timer(1.2).timeout
	var ac: Aircraft = aircraft[aircraft.size() - 1]
	ac._escape()
	await get_tree().create_timer(0.5).timeout
	print("SANTATEST exit mode=", santa_mode, " count=", santa_count, " bells=", Sfx.santa_bells_playing())
	spawn_santa()
	print("SANTATEST second mode=", santa_mode, " count=", santa_count, " planes=", aircraft.size(), " bells=", Sfx.santa_bells_playing())
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()

func _run_groundtest() -> void:
	await get_tree().create_timer(1.0).timeout
	spawn_ground_unit()
	if ground_units.is_empty():
		print("GROUNDTEST no unit")
		get_tree().quit()
		return
	var gu: GroundUnit = ground_units[0]
	wave_active = true
	spawn_queue.clear()
	print("GROUNDTEST start dist=%.0f pos=%s" % [gu.global_position.length(), str(gu.global_position)])
	for i in 6:
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(gu):
			break
		print("GROUNDTEST t=%d dist=%.0f pos=%s" % [i + 1, gu.global_position.length(), str(gu.global_position)])
	get_tree().quit()

func _run_wavetest() -> void:
	gunner.set_control(false)
	var last_wave := -1
	var last_tick := -1
	var elapsed := 0.0
	while elapsed < 75.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		var sec := int(elapsed)
		if sec % 10 == 0 and sec != last_tick:
			last_tick = sec
			print("WAVETEST tick t=%d wave=%d planes=%d base=%.0f" % [sec, wave + 1, aircraft.size(), base_hp])
		if wave != last_wave:
			last_wave = wave
			print("WAVETEST t=%.1f wave=%d planes=%d base=%.0f" % [elapsed, wave + 1, aircraft.size(), base_hp])
		if game_over:
			break
	print("WAVETEST end wave=%d base=%.0f planes=%d" % [wave + 1, base_hp, aircraft.size()])
	get_tree().quit()

func _run_pausetest() -> void:
	await get_tree().create_timer(1.0).timeout
	toggle_pause()
	print("PAUSETEST paused=", get_tree().paused, " overlay=", hud.overlay != null)
	await get_tree().create_timer(0.6, true).timeout
	toggle_pause()
	print("PAUSETEST unpaused=", get_tree().paused)
	await get_tree().create_timer(0.5).timeout
	print("PAUSETEST ok")
	get_tree().quit()

func _run_bombtest() -> void:
	gunner.set_control(false)
	for i in aircraft.size() - 1:
		aircraft[i].queue_free()
	aircraft.clear()
	spawn_queue.clear()
	wave_active = false
	var ac := Aircraft.new()
	ac.setup("bomber", self)
	ac.position = Vector3(0, 700, -1500)
	ac.bomb_target = Vector3.ZERO
	add_child(ac)
	ac.set_path([Vector3(0, 620, 0), Vector3(0, 620, 1600)])
	aircraft.append(ac)
	await get_tree().create_timer(24.0).timeout
	print("BOMBTEST base=", base_hp, " game_over=", game_over, " planes=", aircraft.size())
	get_tree().quit()

func _run_autoplay() -> void:
	gunner.set_control(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 3:
		spawn_aircraft("jet", 620.0)
	spawn_aircraft("bomber", 860.0)
	var elapsed := 0.0
	var fire_t := 0.0
	var shots_before := gunner.shots_fired
	var switched := false
	var santa_test := false
	while elapsed < 26.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		elapsed += dt
		fire_t += dt
		if elapsed > 2.0 and not santa_test:
			santa_test = true
			var s := Aircraft.new()
			s.setup("santa", self)
			s.position = Vector3(-80, 95, -270)
			s.speed = 0.0
			add_child(s)
			s.set_path([Vector3(120, 95, -270), Vector3(900, 95, -270)])
			s.escaped.connect(_on_aircraft_escaped)
			aircraft.append(s)
			print("AUTOPLAY santa spawned")
		if elapsed > 6.0 and not switched:
			switched = true
			gunner.switch_gun("twin35")
			print("AUTOPLAY switched to twin, preset=", gunner.preset_id)
		elif elapsed > 14.0 and gunner.preset_id == "twin35":
			gunner.switch_gun("s57")
			print("AUTOPLAY switched to 57, preset=", gunner.preset_id)
		var tgt = gunner.target
		if tgt == null or not is_instance_valid(tgt) or tgt.dead:
			for ac in all_targets():
				if ac.kind != "santa":
					tgt = ac
					break
		if tgt != null and is_instance_valid(tgt):
			var lead := gunner._lead_point(tgt.global_position, tgt.velocity, gunner._first_muzzle())
			_aim_at(lead)
			if fire_t > 0.12:
				fire_t = 0.0
				gunner._fire_one()
		if game_over:
			break
	print("AUTOPLAY score=", score, " base=", base_hp, " wave=", wave, " planes=", aircraft.size(), " shots=", gunner.shots_fired - shots_before)
	get_tree().quit()

# ------------------------------------------------------------------ captures
func _run_capture() -> void:
	if App.capture_mode.begins_with("map"):
		var n := int(App.capture_mode.trim_prefix("map")) - 1
		await _pose_map(n)
		await get_tree().create_timer(0.1).timeout
		await RenderingServer.frame_post_draw
		var mim := get_viewport().get_texture().get_image()
		mim.save_png(App.capture_out)
		print("CAPTURED ", App.capture_out, " ", mim.get_size())
		get_tree().quit()
		return
	if App.capture_mode == "start":
		await get_tree().create_timer(0.4).timeout
		gunner.set_control(false)
		gunner.yaw = atan2(cos(wave_bearing), sin(wave_bearing))
		gunner.pitch = deg_to_rad(34.0)
		await get_tree().create_timer(6.0).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.save_png(App.capture_out)
		print("CAPTURED ", App.capture_out, " ", im.get_size())
		get_tree().quit()
		return
	await get_tree().create_timer(0.7).timeout
	spawn_queue.clear()
	wave_active = false
	for ac in aircraft:
		if is_instance_valid(ac):
			ac.queue_free()
	aircraft.clear()
	for gu in ground_units:
		if is_instance_valid(gu):
			gu.queue_free()
	ground_units.clear()
	match App.capture_mode:
		"action":
			await _pose_action()
		"santa":
			_pose_santa()
		"ground":
			await _pose_ground()
		"wing":
			await _pose_wing()
		"s57":
			await _pose_s57()
		"boss":
			await _pose_boss()
		"plane":
			_pose_plane()
		"optics":
			await _pose_game()
			await get_tree().create_timer(0.2).timeout
			gunner.debug_zoom = true
			await get_tree().create_timer(1.4).timeout
		"pause":
			await _pose_game()
			await get_tree().create_timer(0.1).timeout
			hud.show_pause()
		"over":
			await _pose_game()
			await get_tree().create_timer(0.1).timeout
			score = 12350
			hud.show_game_over(score, App.best_score)
		_:
			await _pose_game()
	await get_tree().create_timer(0.06 if App.capture_mode in ["action", "game", "ground", "wing"] else 1.0).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(App.capture_out)
	print("CAPTURED ", App.capture_out, " ", img.get_size())
	get_tree().quit()

func _capture_aircraft(kind: String, pos: Vector3, heading: Vector3) -> Aircraft:
	var ac := Aircraft.new()
	ac.setup(kind, self)
	ac.speed = 0.0
	ac.position = pos
	add_child(ac)
	ac.set_path([heading, heading + (heading - pos).normalized() * 2600.0])
	aircraft.append(ac)
	ac.escaped.connect(_on_aircraft_escaped)
	return ac

func _aim_at(point: Vector3) -> void:
	var dir := (point - gunner.camera().global_position).normalized()
	gunner.yaw = atan2(-dir.x, -dir.z)
	gunner.pitch = asin(clampf(dir.y, -1.0, 1.0))

func _pose_game() -> void:
	gunner.set_control(true)
	wave = 4
	wave_sub = "轰炸机需要优先击落"
	score = 18450
	base_hp = 72.0
	var p1 := Vector3(-95.0, 115.0, -185.0)
	var p2 := Vector3(150.0, 140.0, -330.0)
	_capture_aircraft("bomber", p1, p1 + Vector3(180, 0, 30))
	_capture_aircraft("jet", p2, p2 + Vector3(-160, 0, 60))
	_aim_at(p1 + Vector3(0.0, 5.0, 0.0))
	gunner.zoom_amt = 0.0
	gunner.switch_gun("quad35")
	hud.show_banner("第 5 波", "轰炸机需要优先击落")
	hud.toast("右键使用光学瞄准镜")
	await get_tree().create_timer(0.25).timeout
	fx.flak_burst(Vector3(-300.0, 200.0, -520.0), 5.0, 35)
	await get_tree().create_timer(0.45).timeout
	for i in 3:
		gunner._fire_one()
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(0.02).timeout
	gunner._fire_one()
	hud.toast("")

func _pose_action() -> void:
	gunner.set_control(true)
	wave = 7
	wave_sub = "轰炸机与护航"
	score = 36200
	base_hp = 64.0
	gunner.switch_gun("quad35")
	var p1 := Vector3(-62.0, 52.0, -88.0)
	var p2 := Vector3(72.0, 64.0, -118.0)
	_capture_aircraft("jet", p1, p1 + Vector3(120, 0, 8))
	_capture_aircraft("jet", p2, p2 + Vector3(-110, 0, 10))
	_capture_aircraft("bomber", Vector3(10.0, 95.0, -190.0), Vector3(160.0, 95.0, -150.0))
	_aim_at(p1 + Vector3(20, 1, 2))
	await get_tree().create_timer(0.45).timeout
	fx.flak_burst(p1 + Vector3(10, 4, 4), 5.0, 35)
	fx.flak_burst(p2 + Vector3(-8, 5, 0), 4.0, 35)
	fx.flak_burst(p1 + Vector3(22, 8, -2), 4.0, 35)
	await get_tree().create_timer(0.55).timeout
	for i in 4:
		gunner._fire_one()
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(0.02).timeout
	gunner._fire_one()
	hud.show_banner("", "")
	hud.toast("")

func _pose_santa() -> void:
	gunner.set_control(true)
	var start := Vector3(-28.0, 28.0, -110.0)
	var ac := _capture_aircraft("santa", start, start + Vector3(95.0, 20.0, -45.0))
	_aim_at(ac.global_position + Vector3(0, 2.0, 0))
	for idx in [2, 5, 9]:
		ac.take_damage(999.0, ac.santa_deer[idx].global_position, "deer%d" % idx)
	hud.show_banner("?", "铃铛声……")

func _pose_ground() -> void:
	gunner.set_control(true)
	wave = 3
	wave_sub = "三架喷气机 + 地面突袭"
	score = 14200
	base_hp = 118.0
	gunner.switch_gun("quad35")
	var gu := GroundUnit.new()
	gu.setup(self, Vector3(-120, 0, 220), Vector3.ZERO)
	add_child(gu)
	ground_units.append(gu)
	_aim_at(Vector3(-120, 2.0, 220))
	gu.fire_t = 0.05
	gunner._cycle_lock(1)
	await get_tree().create_timer(0.4).timeout
	hud.show_banner("", "")
	hud.toast("")

func _pose_map(index: int) -> void:
	for ac in aircraft:
		if is_instance_valid(ac):
			ac.queue_free()
	aircraft.clear()
	spawn_queue.clear()
	wave_active = false
	stage = clampi(index, 0, Waves.STAGE_COUNT - 1)
	_build_stage_world(stage)
	wave = 0
	wave_sub = Waves.stage_tag(stage)
	gunner.set_control(true)
	gunner.yaw = [0.0, PI, -0.72, PI, PI, PI, PI, 0.0, -0.72, 1.93][stage]
	gunner.pitch = deg_to_rad(10.0)
	if hud != null:
		hud.show_banner("", "")
		hud.toast("%s  ·  %s" % [Waves.stage_name(stage), Waves.stage_tag(stage)])
	await get_tree().create_timer(0.6).timeout

func _pose_boss() -> void:
	gunner.set_control(true)
	stage = 0
	wave = 4
	start_wave(4)
	await get_tree().create_timer(0.7).timeout
	if boss_ac != null and is_instance_valid(boss_ac):
		_aim_at(boss_ac.global_position)
	await get_tree().create_timer(0.5).timeout

func _pose_s57() -> void:
	gunner.set_control(true)
	var ev := InputEventKey.new()
	ev.keycode = KEY_3
	ev.pressed = true
	gunner._unhandled_input(ev)
	await get_tree().create_timer(0.5).timeout
	var ac := _capture_aircraft("prop", Vector3(-70, 75, -190), Vector3(-20, 75, -300))
	_aim_at(ac.global_position)
	for i in 3:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = true
		gunner._unhandled_input(mb)
		await get_tree().create_timer(0.5).timeout
	hud.show_banner("", "")

func _pose_wing() -> void:
	gunner.set_control(true)
	gunner.switch_gun("quad35")
	var wac := _capture_aircraft("jet", Vector3(-5, 13, -30), Vector3(0, 13, -100))
	_aim_at(wac.global_position)
	await get_tree().create_timer(0.20).timeout
	wac.take_damage(90.0, wac.global_position + Vector3(7, 0, 0), "wingR")
	await get_tree().create_timer(0.35).timeout

func _pose_plane() -> void:
	gunner.set_control(true)
	var ac := _capture_aircraft("prop", Vector3(-3.0, 9.0, -20.0), Vector3(0.0, 9.0, -100.0))
	ac.rotation.y = 2.1
	_aim_at(ac.global_position)
