class_name Waves
extends RefCounted
## Wave table. After the authored ten waves the game turns endless.

const LIST := [
	{"name": "试探", "sub": "两架螺旋桨攻击机", "units": [{"kind": "prop", "count": 2, "alt": 420.0, "delay": 0.0}]},
	{"name": "狼群", "sub": "两架低空目标", "units": [{"kind": "prop", "count": 2, "alt": 380.0, "delay": 3.0}]},
	{"name": "喷气", "sub": "快速目标出现", "units": [{"kind": "jet", "count": 2, "alt": 800.0, "delay": 0.0}, {"kind": "prop", "count": 1, "alt": 350.0, "delay": 8.0}]},
	{"name": "高速", "sub": "两架喷气战斗机", "units": [{"kind": "jet", "count": 2, "alt": 900.0, "delay": 2.0}, {"kind": "tank", "count": 1, "alt": 0.0, "delay": 9.0, "ground": true}]},
	{"name": "重轰", "sub": "轰炸机需要优先击落", "units": [{"kind": "bomber", "count": 1, "alt": 900.0, "delay": 0.0}, {"kind": "jet", "count": 2, "alt": 750.0, "delay": 7.0}]},
	{"name": "双轰", "sub": "轰炸机与低空目标", "units": [{"kind": "bomber", "count": 1, "alt": 850.0, "delay": 0.0}, {"kind": "prop", "count": 2, "alt": 400.0, "delay": 10.0}]},
	{"name": "风暴", "sub": "三架喷气机 + 地面突袭", "units": [{"kind": "jet", "count": 3, "alt": 850.0, "delay": 1.5}, {"kind": "tank", "count": 2, "alt": 0.0, "delay": 8.0, "ground": true}]},
	{"name": "压制", "sub": "轰炸机与护航", "units": [{"kind": "bomber", "count": 1, "alt": 950.0, "delay": 0.0}, {"kind": "jet", "count": 2, "alt": 700.0, "delay": 5.0}]},
	{"name": "蜂群", "sub": "高密度空袭", "units": [{"kind": "jet", "count": 4, "alt": 800.0, "delay": 1.0}]},
	{"name": "最后", "sub": "两架重轰 + 三架护航 + 装甲车", "units": [{"kind": "bomber", "count": 2, "alt": 950.0, "delay": 0.0}, {"kind": "jet", "count": 3, "alt": 900.0, "delay": 4.0}, {"kind": "tank", "count": 2, "alt": 0.0, "delay": 6.0, "ground": true}]},
]

static func get_wave(index: int) -> Dictionary:
	if index < LIST.size():
		return LIST[index]
	# endless: scale count and mix
	var extra := index - LIST.size()
	var jets := 4 + extra
	var bombers := 1 + int(extra / 2.0)
	return {
		"name": "无尽 %d" % (index + 1),
		"sub": "空袭仍在继续",
		"units": [
			{"kind": "jet", "count": mini(jets, 9), "alt": 820.0 + float(extra % 3) * 60.0, "delay": 1.0},
			{"kind": "bomber", "count": mini(bombers, 4), "alt": 1250.0, "delay": 6.0},
			{"kind": "prop", "count": mini(2 + extra % 3, 5), "alt": 380.0, "delay": 10.0},
		],
	}

static func wave_name(index: int) -> String:
	var w := get_wave(index)
	return "第 %d 波 · %s" % [index + 1, w.get("name", "")]
