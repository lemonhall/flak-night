extends CanvasLayer
class_name HUD

var game = null
var gunner: Gunner = null

var root: Control
var post_layer: CanvasLayer
var post: ColorRect
var post_mat: ShaderMaterial
var optic: ColorRect
var optic_mat: ShaderMaterial
var reticle: Control

var wave_label: Label
var wave_sub: Label
var score_label: Label
var best_label: Label
var base_fill: ColorRect
var base_text: Label
var gun_label: Label
var gun_desc: Label
var ammo_label: Label
var heat_fill: ColorRect
var reload_label: Label
var hint_label: Label
var toast_label: Label
var banner_label: Label
var banner_sub: Label
var feed: VBoxContainer
var overlay: Control
var overlay_title: Label
var overlay_sub: Label
var overlay_box: VBoxContainer
var overlay_dim: ColorRect
var boss_name: Label
var boss_bg: ColorRect
var boss_fill: ColorRect

var font_cn: SystemFont
var font_num: SystemFont

var banner_t := 0.0
var toast_t := 0.0
var flash_t := 0.0
var damage_t := 0.0
var hint_t := 12.0
var overlay_open := false

const GREEN := Color(0.78, 0.96, 0.84)
const AMBER := Color(1.0, 0.78, 0.44)
const RED := Color(1.0, 0.36, 0.30)
const DIM := Color(0.62, 0.72, 0.66, 0.62)

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font_cn = SystemFont.new()
	font_cn.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Segoe UI"])
	font_num = SystemFont.new()
	font_num.font_names = PackedStringArray(["Bahnschrift SemiCondensed", "Bahnschrift", "Consolas", "Segoe UI"])

	post_layer = CanvasLayer.new()
	post_layer.layer = 5
	add_child(post_layer)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("vignette_strength", 0.82)
	post_mat.set_shader_parameter("grain_amount", 0.022)
	post_mat.set_shader_parameter("aberration", 0.0014)
	post.material = post_mat
	post_layer.add_child(post)

	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	optic = ColorRect.new()
	optic.set_anchors_preset(Control.PRESET_FULL_RECT)
	optic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	optic_mat = ShaderMaterial.new()
	optic_mat.shader = load("res://shaders/optic.gdshader")
	optic.material = optic_mat
	optic.visible = false
	root.add_child(optic)

	reticle = Control.new()
	reticle.set_anchors_preset(Control.PRESET_FULL_RECT)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.set_script(load("res://scripts/ui/reticle.gd"))
	root.add_child(reticle)
	reticle.set("hud", self)

	_build_text()

func _build_text() -> void:
	wave_label = _mk_label("WAVE 01", 26, GREEN, font_num)
	wave_label.position = Vector2(54, 42)
	wave_label.size = Vector2(700, 34)
	wave_sub = _mk_label("", 17, DIM, font_cn)
	wave_sub.position = Vector2(56, 76)
	wave_sub.size = Vector2(700, 26)

	score_label = _mk_label("000000", 46, GREEN, font_num)
	score_label.position = Vector2(54, 112)
	score_label.size = Vector2(600, 60)
	best_label = _mk_label("BEST 000000", 15, DIM, font_num)
	best_label.position = Vector2(56, 172)
	best_label.size = Vector2(400, 24)

	var base_title := _mk_label("基地完好度", 16, DIM, font_cn)
	base_title.position = Vector2(1432, 46)
	base_title.size = Vector2(420, 24)
	base_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(1488, 78)
	bar_bg.size = Vector2(374, 8)
	bar_bg.color = Color(0.10, 0.13, 0.11, 0.75)
	root.add_child(bar_bg)
	base_fill = ColorRect.new()
	base_fill.position = Vector2(1488, 78)
	base_fill.size = Vector2(374, 8)
	base_fill.color = GREEN
	root.add_child(base_fill)
	base_text = _mk_label("100%", 18, GREEN, font_num)
	base_text.position = Vector2(1432, 94)
	base_text.size = Vector2(420, 26)
	base_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	boss_name = _mk_label("", 20, RED, font_cn)
	boss_name.position = Vector2(660, 18)
	boss_name.size = Vector2(600, 28)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.visible = false
	boss_bg = ColorRect.new()
	boss_bg.position = Vector2(700, 52)
	boss_bg.size = Vector2(520, 7)
	boss_bg.color = Color(0.16, 0.06, 0.06, 0.85)
	boss_bg.visible = false
	root.add_child(boss_bg)
	boss_fill = ColorRect.new()
	boss_fill.position = Vector2(700, 52)
	boss_fill.size = Vector2(520, 7)
	boss_fill.color = RED
	boss_fill.visible = false
	root.add_child(boss_fill)

	gun_label = _mk_label("35mm 双联高炮", 25, GREEN, font_cn)
	gun_label.position = Vector2(54, 916)
	gun_label.size = Vector2(700, 34)
	gun_desc = _mk_label("均衡 · 高射速", 15, DIM, font_cn)
	gun_desc.position = Vector2(56, 950)
	gun_desc.size = Vector2(500, 24)
	ammo_label = _mk_label("弹链 420 / 420", 20, AMBER, font_num)
	ammo_label.position = Vector2(54, 982)
	ammo_label.size = Vector2(500, 30)
	var heat_bg := ColorRect.new()
	heat_bg.position = Vector2(56, 1022)
	heat_bg.size = Vector2(260, 5)
	heat_bg.color = Color(0.10, 0.12, 0.10, 0.8)
	root.add_child(heat_bg)
	heat_fill = ColorRect.new()
	heat_fill.position = Vector2(56, 1022)
	heat_fill.size = Vector2(0, 5)
	heat_fill.color = GREEN
	root.add_child(heat_fill)
	reload_label = _mk_label("", 16, AMBER, font_cn)
	reload_label.position = Vector2(330, 1010)
	reload_label.size = Vector2(500, 24)

	hint_label = _mk_label("鼠标瞄准 · 左键开火 · 右键瞄准 · TAB 切换目标 · 1/2/3 换炮 · R 装填 · ESC 暂停", 15, DIM, font_cn)
	hint_label.position = Vector2(0, 1040)
	hint_label.size = Vector2(1920, 26)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	banner_label = _mk_label("", 52, GREEN, font_cn)
	banner_label.position = Vector2(0, 236)
	banner_label.size = Vector2(1920, 70)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub = _mk_label("", 20, DIM, font_cn)
	banner_sub.position = Vector2(0, 308)
	banner_sub.size = Vector2(1920, 32)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	toast_label = _mk_label("", 20, AMBER, font_cn)
	toast_label.position = Vector2(0, 380)
	toast_label.size = Vector2(1920, 32)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	feed = VBoxContainer.new()
	feed.position = Vector2(1480, 330)
	feed.size = Vector2(390, 400)
	feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed.add_theme_constant_override("separation", 4)
	root.add_child(feed)

func _mk_label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l

func _process(delta: float) -> void:
	if game == null or gunner == null:
		return
	var w: int = int(game.wave) + 1
	var s: int = int(game.stage) + 1
	wave_label.text = "STAGE %02d  WAVE %02d/10" % [s, w]
	wave_sub.text = String(game.wave_sub)
	score_label.text = _fmt(int(game.score))
	best_label.text = "BEST " + _fmt(int(App.best_score))

	var bf: float = clampf(float(game.base_hp) / maxf(float(game.base_max), 1.0), 0.0, 1.0)
	base_fill.size.x = 374.0 * bf
	base_fill.color = GREEN if bf > 0.5 else (AMBER if bf > 0.25 else RED)
	base_text.text = "%d%%" % int(bf * 100.0)
	base_text.add_theme_color_override("font_color", base_fill.color)

	var st: Dictionary = gunner.hud_state()
	var preset: Dictionary = st["preset"]
	gun_label.text = String(preset["name"])
	gun_desc.text = String(preset.get("desc", ""))
	ammo_label.text = "弹链 %d / %d" % [int(st["ammo"]), int(preset["mag"])]
	var heat: float = float(st["heat"])
	heat_fill.size.x = 260.0 * clampf(heat / 100.0, 0.0, 1.0)
	heat_fill.color = GREEN if heat < 55.0 else (AMBER if heat < 85.0 else RED)
	if bool(st["reloading"]):
		reload_label.text = "装填 %d%%" % int(float(st["reload_progress"]) * 100.0)
	elif bool(st["overheated"]):
		reload_label.text = "过热"
		reload_label.add_theme_color_override("font_color", RED)
	else:
		reload_label.text = ""
	if not bool(st["overheated"]):
		reload_label.add_theme_color_override("font_color", AMBER)

	optic.visible = (not overlay_open) and float(st["zoom"]) > 0.12
	optic.modulate.a = clampf(float(st["zoom"]) * 1.35, 0.0, 1.0)

	banner_t = maxf(0.0, banner_t - delta)
	banner_label.modulate.a = clampf(banner_t, 0.0, 1.0)
	banner_sub.modulate.a = clampf(banner_t, 0.0, 1.0)
	toast_t = maxf(0.0, toast_t - delta)
	toast_label.modulate.a = clampf(toast_t, 0.0, 1.0)
	flash_t = maxf(0.0, flash_t - delta * 3.0)
	damage_t = maxf(0.0, damage_t - delta * 1.3)
	post_mat.set_shader_parameter("flash_amount", flash_t * 0.55)
	post_mat.set_shader_parameter("damage", damage_t * 0.55)
	post_mat.set_shader_parameter("saturation", 1.06 - damage_t * 0.25)

func _fmt(v: int) -> String:
	var s := str(v)
	while s.length() < 6:
		s = "0" + s
	return s

func show_banner(title: String, sub := "") -> void:
	banner_label.text = title
	banner_sub.text = sub
	banner_t = 3.4

func toast(text: String) -> void:
	toast_label.text = text
	toast_t = 2.4

func hit_marker() -> void:
	reticle.set("hit_t", 0.14)

func flash(amount := 1.0) -> void:
	flash_t = maxf(flash_t, amount)

func damage_flash(amount := 1.0) -> void:
	damage_t = maxf(damage_t, amount)

func add_kill(text: String, color := AMBER) -> void:
	var l := _mk_label(text, 18, color, font_cn)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size = Vector2(390, 24)
	l.reparent(feed, false)
	var tw := create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.queue_free())

func show_pause() -> void:
	_show_overlay("暂 停", "夜战仍在继续", [
		{"label": "继续作战", "cb": func() -> void: game.toggle_pause()},
		{"label": "重新开始", "cb": func() -> void: get_tree().paused = false; get_tree().reload_current_scene()},
		{"label": "返回菜单", "cb": func() -> void: get_tree().paused = false; App.goto_menu()},
	])

func show_boss(ac) -> void:
	if ac == null:
		return
	boss_name.text = String(ac.display_name())
	boss_name.visible = true
	boss_bg.visible = true
	boss_fill.visible = true
	boss_fill.size.x = 520.0

func update_boss(ac) -> void:
	if ac == null or not is_instance_valid(ac):
		hide_boss()
		return
	var f := clampf(float(ac.hp) / maxf(float(ac.max_hp), 1.0), 0.0, 1.0)
	boss_fill.size.x = 520.0 * f
	boss_fill.color = RED if f < 0.35 else AMBER

func hide_boss() -> void:
	if boss_name != null:
		boss_name.visible = false
	if boss_bg != null:
		boss_bg.visible = false
	if boss_fill != null:
		boss_fill.visible = false

func show_victory(score: int, best: int) -> void:
	_show_overlay("全关卡通关", "十个关卡全部清空 · 最终得分 %s   历史最佳 %s" % [_fmt(score), _fmt(best)], [
		{"label": "再来一次", "cb": func() -> void: get_tree().paused = false; get_tree().reload_current_scene()},
		{"label": "返回菜单", "cb": func() -> void: get_tree().paused = false; App.goto_menu()},
	])

func show_game_over(score: int, best: int) -> void:
	_show_overlay("基地失守", "最终得分 %s   历史最佳 %s" % [_fmt(score), _fmt(best)], [
		{"label": "再来一次", "cb": func() -> void: get_tree().paused = false; get_tree().reload_current_scene()},
		{"label": "返回菜单", "cb": func() -> void: get_tree().paused = false; App.goto_menu()},
	])

func hide_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	overlay_open = false
	reticle.visible = true
	hint_label.visible = true

func _show_overlay(title: String, sub: String, buttons: Array) -> void:
	hide_overlay()
	overlay_open = true
	reticle.visible = false
	hint_label.visible = false
	banner_t = 0.0
	toast_t = 0.0
	optic.visible = false
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	overlay_dim = ColorRect.new()
	overlay_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_dim.color = Color(0.005, 0.008, 0.012, 0.86)
	overlay.add_child(overlay_dim)
	var box := VBoxContainer.new()
	box.position = Vector2(660, 330)
	box.size = Vector2(600, 420)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	overlay.add_child(box)

	var t := _mk_overlay_label(title, 54, GREEN, font_cn)
	box.add_child(t)
	var s := _mk_overlay_label(sub, 19, DIM, font_cn)
	box.add_child(s)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	box.add_child(spacer)
	for b in buttons:
		var btn := Button.new()
		btn.text = String(b["label"])
		btn.custom_minimum_size = Vector2(360, 58)
		btn.add_theme_font_override("font", font_cn)
		btn.add_theme_font_size_override("font_size", 22)
		btn.add_theme_color_override("font_color", GREEN)
		btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.06, 0.09, 0.075, 0.88)
		normal.border_width_left = 2
		normal.border_width_right = 2
		normal.border_width_top = 2
		normal.border_width_bottom = 2
		normal.border_color = Color(0.35, 0.55, 0.42, 0.55)
		normal.corner_radius_top_left = 2
		normal.corner_radius_top_right = 2
		normal.corner_radius_bottom_left = 2
		normal.corner_radius_bottom_right = 2
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.11, 0.17, 0.13, 0.95)
		hover.border_color = Color(0.55, 0.85, 0.62, 0.9)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		var cb: Callable = b["cb"]
		btn.pressed.connect(func() -> void:
			Sfx.play("ui_click", -6.0)
			cb.call())
		box.add_child(btn)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _mk_overlay_label(text: String, size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(600, 40)
	return l
