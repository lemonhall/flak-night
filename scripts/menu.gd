extends Node3D
## Main menu: night airfield diorama, title, settings.

var env: WorldEnvironment
var cam: Camera3D
var t := 0.0
var post_layer: CanvasLayer
var post: ColorRect
var post_mat: ShaderMaterial
var quality_btn: Button
var sens_btn: Button
var font_cn: SystemFont
var font_num: SystemFont
var ui_root: Control

func _ready() -> void:
	if (App.capture_mode != "" and App.capture_mode != "menu") or App.autoplay or App.bombtest or App.pausetest or App.wavetest or App.santatest or App.groundtest or App.stagetest:
		call_deferred("_go_game")
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font_cn = SystemFont.new()
	font_cn.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Segoe UI"])
	font_num = SystemFont.new()
	font_num.font_names = PackedStringArray(["Bahnschrift SemiCondensed", "Bahnschrift", "Consolas"])

	env = EnvBuilder.create_environment(App.quality, 0, true)
	add_child(env)
	add_child(EnvBuilder.create_moon(0))
	EnvBuilder.build_airfield(self, App.quality, 0)
	_build_guns()
	_build_camera()
	_build_ui()
	_build_post()

	Sfx.play_music("music_menu", 2.5)
	Sfx.start_wind()

	if App.capture_mode == "menu":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		call_deferred("_capture")

func _build_guns() -> void:
	var rig := Node3D.new()
	rig.name = "MenuGun"
	add_child(rig)
	var g := GunModels.build("quad35", rig)
	var yaw: Node3D = g["yaw"]
	var pitch: Node3D = g["pitch"]
	yaw.rotation.y = 0.52
	pitch.rotation.x = 0.36

	var rig2 := Node3D.new()
	rig2.position = Vector3(-46, 0, 30)
	rig2.rotation.y = -0.9
	add_child(rig2)
	var g2 := GunModels.build("twin35", rig2)
	(g2["yaw"] as Node3D).rotation.y = 0.9
	(g2["pitch"] as Node3D).rotation.x = 0.5

	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.84, 0.62)
	warm.light_energy = 7.5
	warm.omni_range = 22.0
	warm.position = Vector3(4.0, 3.2, 4.6)
	add_child(warm)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.42, 0.60, 1.0)
	rim.light_energy = 4.5
	rim.omni_range = 26.0
	rim.position = Vector3(-7.0, 4.0, -4.0)
	add_child(rim)

	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.66)
	key.light_energy = 22.0
	key.spot_range = 30.0
	key.spot_angle = 38.0
	key.spot_attenuation = 1.0
	key.shadow_enabled = false
	key.position = Vector3(4.8, 3.8, 5.4)
	add_child(key)
	key.look_at(Vector3(0, 1.7, 0), Vector3.UP)

func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "MenuCam"
	cam.fov = 52.0
	cam.near = 0.05
	cam.far = 9000.0
	add_child(cam)
	cam.current = true
	cam.position = Vector3(7.4, 2.35, 4.3)
	cam.look_at(Vector3(-0.9, 1.72, 0.0), Vector3.UP)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 34.0
	attrs.dof_blur_far_transition = 28.0
	attrs.dof_blur_amount = 0.07
	attrs.dof_blur_near_enabled = false
	cam.attributes = attrs

func _process(delta: float) -> void:
	t += delta
	if cam == null:
		return
	var base := Vector3(7.4, 2.35, 4.3)
	cam.position = base + Vector3(sin(t * 0.11) * 0.26, sin(t * 0.17) * 0.05, cos(t * 0.09) * 0.20)
	cam.look_at(Vector3(-0.9, 1.70, 0.0), Vector3.UP)

func _build_post() -> void:
	post_layer = CanvasLayer.new()
	post_layer.layer = 5
	add_child(post_layer)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("vignette_strength", 1.05)
	post_mat.set_shader_parameter("grain_amount", 0.028)
	post_mat.set_shader_parameter("aberration", 0.0018)
	post_mat.set_shader_parameter("saturation", 1.02)
	post.material = post_mat
	post_layer.add_child(post)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(ui_root)

	var title := _label("FLAK NIGHT", 92, Color(0.90, 0.97, 0.90), font_num)
	title.position = Vector2(92, 96)
	title.size = Vector2(1000, 108)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.07, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)

	var cn := _label("夜 战 高 炮", 34, Color(0.72, 0.95, 0.80), font_cn)
	cn.position = Vector2(96, 216)
	cn.size = Vector2(600, 46)

	var tag := _label("1943 · 北纬 51° · 22:47 · 空袭警报", 16, Color(0.55, 0.68, 0.62, 0.8), font_cn)
	tag.position = Vector2(98, 270)
	tag.size = Vector2(800, 26)

	var rule := ColorRect.new()
	rule.position = Vector2(98, 310)
	rule.size = Vector2(470, 2)
	rule.color = Color(0.45, 0.75, 0.55, 0.55)
	ui_root.add_child(rule)

	var desc := _label("双联 35mm · 四联 35mm · 57mm  可换炮夜战", 18, Color(0.60, 0.72, 0.66, 0.75), font_cn)
	desc.position = Vector2(98, 334)
	desc.size = Vector2(900, 30)

	var best := _label("BEST  " + _pad(int(App.best_score)), 20, Color(0.78, 0.96, 0.84, 0.85), font_num)
	best.position = Vector2(1440, 100)
	best.size = Vector2(390, 30)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var box := VBoxContainer.new()
	box.position = Vector2(96, 650)
	box.size = Vector2(360, 340)
	box.add_theme_constant_override("separation", 12)
	ui_root.add_child(box)

	_mk_button(box, "开 始 出 击", Callable(self, "_on_start"), true)
	quality_btn = _mk_button(box, "画质：" + App.quality_name() + "（下局）", func() -> void:
		App.cycle_quality()
		quality_btn.text = "画质：" + App.quality_name() + "（下局）")
	sens_btn = _mk_button(box, "鼠标灵敏度：" + _sens_text(), func() -> void:
		App.cycle_sensitivity()
		sens_btn.text = "鼠标灵敏度：" + _sens_text())
	_mk_button(box, "退 出", func() -> void:
		get_tree().quit())

	var hint := _label("彩蛋：平安夜前后，留意天上的铃铛声。", 15, Color(0.55, 0.68, 0.62, 0.55), font_cn)
	hint.position = Vector2(98, 1000)
	hint.size = Vector2(1000, 26)
	var ver := _label("GODOT 4.7  ·  v2.1  ·  10 STAGES / 10 MAPS", 13, Color(0.45, 0.55, 0.50, 0.45), font_num)
	ver.position = Vector2(1560, 1002)
	ver.size = Vector2(280, 24)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _mk_button(parent: Control, text: String, cb: Callable, primary := false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(360, 56)
	btn.add_theme_font_override("font", font_cn)
	btn.add_theme_font_size_override("font_size", 21)
	btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.58) if primary else Color(0.88, 0.98, 0.90))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.012, 0.028, 0.020, 0.78) if primary else Color(0.012, 0.028, 0.020, 0.62)
	normal.border_width_left = 3
	normal.border_width_top = 1
	normal.border_color = Color(0.92, 0.72, 0.38, 0.95) if primary else Color(0.42, 0.66, 0.50, 0.65)
	normal.content_margin_left = 18
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.10, 0.16, 0.12, 0.85)
	hover.border_color = Color(0.75, 1.0, 0.82, 0.95)
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.16, 0.24, 0.18, 0.95)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void:
		Sfx.play("ui_click", -6.0)
		cb.call())
	btn.mouse_entered.connect(func() -> void: Sfx.play("ui_click", -18.0, 1.55))
	parent.add_child(btn)
	return btn

func _label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(l)
	return l

func _pad(v: int) -> String:
	var s := str(v)
	while s.length() < 6:
		s = "0" + s
	return s

func _on_start() -> void:
	App.goto_game()

func _go_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _sens_text() -> String:
	return "%.1f" % App.sensitivity

func _capture() -> void:
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(App.capture_out)
	print("CAPTURED ", App.capture_out, " ", img.get_size())
	get_tree().quit()
