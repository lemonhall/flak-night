extends Node
## Global app state: settings, score persistence, command-line capture hooks.

const CFG_PATH := "user://flaknight.cfg"

var sensitivity := 1.0
var quality := 2
var best_score := 0
var last_score := 0

var capture_mode := ""
var capture_out := ""
var autoplay := false
var bombtest := false
var pausetest := false
var wavetest := false
var santatest := false
var groundtest := false
var stagetest := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_parse_args()
	_load()
	if capture_mode != "":
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		DisplayServer.window_set_position(Vector2i(40, 30))
		Engine.max_fps = 60

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			capture_mode = a.trim_prefix("--capture=")
		elif a.begins_with("--out="):
			capture_out = a.trim_prefix("--out=")
		elif a == "--autoplay":
			autoplay = true
		elif a == "--bombtest":
			bombtest = true
		elif a == "--pausetest":
			pausetest = true
		elif a == "--wavetest":
			wavetest = true
		elif a == "--santatest":
			santatest = true
		elif a == "--groundtest":
			groundtest = true
		elif a == "--stagetest":
			stagetest = true
	if capture_mode != "" and capture_out == "":
		capture_out = ProjectSettings.globalize_path("res://shots/%s.png" % capture_mode)

func is_capture() -> bool:
	return capture_mode != ""

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) == OK:
		sensitivity = float(cf.get_value("input", "sensitivity", sensitivity))
		quality = int(cf.get_value("video", "quality", quality))
		best_score = int(cf.get_value("score", "best", best_score))

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("input", "sensitivity", sensitivity)
	cf.set_value("video", "quality", quality)
	cf.set_value("score", "best", best_score)
	cf.save(CFG_PATH)

func record_score(s: int) -> void:
	last_score = s
	if s > best_score:
		best_score = s
		save_settings()

func quality_name() -> String:
	match quality:
		0: return "低"
		1: return "中"
		_: return "高"

func cycle_quality() -> void:
	quality = (quality + 1) % 3
	save_settings()

func cycle_sensitivity() -> void:
	var steps := [0.6, 0.8, 1.0, 1.25, 1.5, 1.8, 2.2]
	var idx := 0
	for i in steps.size():
		if absf(sensitivity - steps[i]) < 0.01:
			idx = i
	sensitivity = steps[(idx + 1) % steps.size()]
	save_settings()

func goto_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func goto_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _exit_tree() -> void:
	# drop static resource caches so the engine can shut down cleanly
	MeshFactory._mat_cache.clear()
	MeshFactory._tex_cache.clear()
	Mats._cache.clear()
