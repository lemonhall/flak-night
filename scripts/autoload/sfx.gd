extends Node
## Small procedural-audio playback manager: pooled 2D/3D players, music crossfade.

const SOUNDS := {
	"cannon35": "res://audio/cannon_35.wav",
	"cannon35b": "res://audio/cannon_35_b.wav",
	"cannon57": "res://audio/cannon_57.wav",
	"explosion_small": "res://audio/explosion_small.wav",
	"explosion_big": "res://audio/explosion_big.wav",
	"flak": "res://audio/flak.wav",
	"hit_metal": "res://audio/hit_metal.wav",
	"ricochet": "res://audio/ricochet.wav",
	"jet": "res://audio/jet_loop.wav",
	"prop": "res://audio/prop_loop.wav",
	"wind": "res://audio/wind_loop.wav",
	"bells": "res://audio/bells.wav",
	"jingle_bells": "res://audio/jingle_bells.wav",
	"music_menu": "res://audio/music_menu.wav",
	"music_combat": "res://audio/music_combat.wav",
	"ui_click": "res://audio/ui_click.wav",
	"alarm": "res://audio/alarm.wav",
	"horn": "res://audio/horn.wav",
	"whoosh": "res://audio/whoosh.wav",
	"sparkle": "res://audio/sparkle.wav",
}

const LOOPING := ["jet", "prop", "wind", "bells", "jingle_bells", "music_menu", "music_combat"]

var _cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _players3d: Array[AudioStreamPlayer3D] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_active: AudioStreamPlayer
var _music_key := ""
var _music_tween: Tween
var _amb: AudioStreamPlayer
var _santa_bells: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_buses()

	for i in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)

	for i in 26:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.max_distance = 6000.0
		p.unit_size = 70.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players3d.append(p)

	_music_a = AudioStreamPlayer.new()
	_music_a.bus = "Music"
	_music_a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_a)
	_music_b = AudioStreamPlayer.new()
	_music_b.bus = "Music"
	_music_b.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_b)
	_music_active = _music_a

	_amb = AudioStreamPlayer.new()
	_amb.bus = "Ambience"
	_amb.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_amb)

	_santa_bells = AudioStreamPlayer.new()
	_santa_bells.bus = "Music"
	_santa_bells.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_santa_bells)

func _ensure_buses() -> void:
	for bus_name in ["SFX", "Music", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), -3.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -9.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -11.0)

func stream(key: String) -> AudioStream:
	if _cache.has(key):
		return _cache[key]
	var path: String = SOUNDS.get(key, "")
	if path == "":
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamWAV and LOOPING.has(key):
		var w: AudioStreamWAV = s
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.data.size() / 2)
	_cache[key] = s
	return s

func play(key: String, vol_db := 0.0, pitch := 1.0) -> void:
	var s := stream(key)
	if s == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

func play_2d_varied(key: String, vol_db := 0.0, pitch_spread := 0.06) -> void:
	play(key, vol_db, 1.0 + _rng.randf_range(-pitch_spread, pitch_spread))

func play_at(key: String, pos: Vector3, vol_db := 0.0, pitch := 1.0, unit := 70.0) -> AudioStreamPlayer3D:
	var s := stream(key)
	if s == null:
		return null
	for p in _players3d:
		if not p.playing:
			p.stream = s
			p.global_position = pos
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.unit_size = unit
			p.play()
			return p
	return null

func play_at_varied(key: String, pos: Vector3, vol_db := 0.0, pitch_spread := 0.06, unit := 70.0) -> void:
	play_at(key, pos, vol_db, 1.0 + _rng.randf_range(-pitch_spread, pitch_spread), unit)

func play_music(key: String, fade := 1.6) -> void:
	if key == _music_key and _music_active.playing:
		return
	var s := stream(key)
	if s == null:
		return
	_music_key = key
	var old := _music_active
	var next := _music_b if _music_active == _music_a else _music_a
	next.stream = s
	next.volume_db = -40.0
	next.play()
	_music_active = next
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(next, "volume_db", 0.0, fade)
	_music_tween.tween_property(old, "volume_db", -40.0, fade)
	_music_tween.chain().tween_callback(func() -> void: old.stop())

func stop_music(fade := 1.2) -> void:
	_music_key = ""
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_active, "volume_db", -40.0, fade)
	_music_tween.tween_callback(func() -> void: _music_active.stop())

func start_santa_bells() -> void:
	if _santa_bells == null:
		return
	var s := stream("jingle_bells")
	if s == null:
		s = stream("bells")
	if s == null:
		return
	if _santa_bells.playing:
		return
	_santa_bells.stream = s
	_santa_bells.volume_db = 0.0
	_santa_bells.play()
	set_bus_volume("Music", -18.0)

func stop_santa_bells() -> void:
	if _santa_bells != null:
		_santa_bells.stop()
	set_bus_volume("Music", -9.0)

func santa_bells_playing() -> bool:
	return _santa_bells != null and _santa_bells.playing

func start_wind() -> void:
	if _amb.playing:
		return
	var s := stream("wind")
	if s == null:
		return
	_amb.stream = s
	_amb.volume_db = -6.0
	_amb.play()

func stop_wind() -> void:
	_amb.stop()

func set_bus_volume(bus_name: String, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)

func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	for p in _players3d:
		p.stop()
		p.stream = null
	for p in [_music_a, _music_b, _amb, _santa_bells]:
		if p != null:
			p.stop()
			p.stream = null
	_cache.clear()
