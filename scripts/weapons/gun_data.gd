class_name GunData
extends RefCounted
## Weapon presets. rpm is per barrel; total rate = rpm/60 * barrels.

const PRESETS := {
	"twin35": {
		"name": "35mm 双联高炮",
		"short": "TWIN 35",
		"barrels": 2,
		"rpm": 520.0,
		"velocity": 1050.0,
		"damage": 34.0,
		"spread": 0.30,
		"heat_per_shot": 2.0,
		"cool_rate": 26.0,
		"mag": 420,
		"reload": 4.6,
		"recoil": 0.048,
		"fuse": 3000.0,
		"burst_radius": 9.0,
		"caliber": 35,
		"desc": "均衡 · 高射速",
	},
	"quad35": {
		"name": "35mm 四联高炮",
		"short": "QUAD 35",
		"barrels": 4,
		"rpm": 470.0,
		"velocity": 1020.0,
		"damage": 26.0,
		"spread": 0.46,
		"heat_per_shot": 1.55,
		"cool_rate": 24.0,
		"mag": 760,
		"reload": 6.8,
		"recoil": 0.038,
		"fuse": 2900.0,
		"burst_radius": 8.0,
		"caliber": 35,
		"desc": "弹幕 · 火力覆盖",
	},
	"s57": {
		"name": "57mm 单管高炮",
		"short": "57 MM",
		"barrels": 1,
		"rpm": 160.0,
		"velocity": 940.0,
		"damage": 200.0,
		"spread": 0.16,
		"heat_per_shot": 12.0,
		"cool_rate": 26.0,
		"mag": 60,
		"reload": 3.8,
		"recoil": 0.26,
		"fuse": 3200.0,
		"burst_radius": 15.0,
		"caliber": 57,
		"desc": "重锤 · 近炸破片",
	},
}

static func get_preset(id: String) -> Dictionary:
	var p: Dictionary = PRESETS.get(id, PRESETS["twin35"])
	return p.duplicate(true)

static func order() -> Array:
	return ["twin35", "quad35", "s57"]

static func next_id(id: String, dir: int) -> String:
	var arr := order()
	var idx := arr.find(id)
	if idx < 0:
		idx = 0
	return arr[(idx + dir + arr.size()) % arr.size()]

static func total_rps(p: Dictionary) -> float:
	return float(p.rpm) / 60.0 * float(p.barrels)
