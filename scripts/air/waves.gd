class_name Waves
extends RefCounted
## Ten stages, ten waves each. Waves 5 and 10 are the mini boss and the big boss.

const STAGE_COUNT := 10
const WAVES_PER_STAGE := 10

const STAGES := [
	{"name": "雪原前哨", "tag": "第 1 夜 · 试探性空袭"},
	{"name": "铁幕航线", "tag": "第 2 夜 · 运输线被盯上"},
	{"name": "白夜海峡", "tag": "第 3 夜 · 海雾里的引擎声"},
	{"name": "冻土风暴", "tag": "第 4 夜 · 暴风雪掩护"},
	{"name": "午夜列车", "tag": "第 5 夜 · 装甲纵队出动"},
	{"name": "极光陷阱", "tag": "第 6 夜 · 雷达全是假目标"},
	{"name": "黑冰要塞", "tag": "第 7 夜 · 敌人的前线机场"},
	{"name": "断崖雷达", "tag": "第 8 夜 · 切断引导"},
	{"name": "最后航线", "tag": "第 9 夜 · 总攻前夜"},
	{"name": "圣诞夜", "tag": "第 10 夜 · 雪停之后"},
]

const WAVE_NAMES := ["侦察", "狼群", "喷气", "重装", "小 BOSS", "双轰", "风暴", "压制", "蜂群", "大 BOSS"]

const EGGS := [
	{"type": "santa", "name": "圣诞老人", "score": 5000, "color": Color(0.9, 0.35, 0.25)},
	{"type": "aircraft", "kind": "jet", "name": "黄金王牌", "score": 3000, "color": Color(1.0, 0.78, 0.20)},
	{"type": "aircraft", "kind": "bomber", "name": "幽灵堡垒", "score": 3600, "color": Color(0.35, 1.0, 0.62)},
	{"type": "aircraft", "kind": "prop", "name": "白夜之眼", "score": 2600, "color": Color(0.70, 0.92, 1.0)},
	{"type": "santa", "name": "铃铛回响", "score": 5200, "color": Color(0.9, 0.35, 0.25)},
	{"type": "aircraft", "kind": "bomber", "name": "黄金堡垒", "score": 4200, "color": Color(1.0, 0.74, 0.18)},
	{"type": "aircraft", "kind": "jet", "name": "幽灵截击机", "score": 3400, "color": Color(0.42, 1.0, 0.80)},
	{"type": "aircraft", "kind": "prop", "name": "雪原信使", "score": 2800, "color": Color(0.85, 0.95, 1.0)},
	{"type": "aircraft", "kind": "bomber", "name": "黑冰幽灵", "score": 4800, "color": Color(0.50, 0.85, 1.0)},
	{"type": "santa", "name": "最后的圣诞", "score": 6000, "color": Color(0.9, 0.35, 0.25)},
]

static func stage_name(index: int) -> String:
	return String(STAGES[clampi(index, 0, STAGES.size() - 1)]["name"])

static func stage_tag(index: int) -> String:
	return String(STAGES[clampi(index, 0, STAGES.size() - 1)]["tag"])

static func egg(index: int) -> Dictionary:
	return EGGS[clampi(index, 0, EGGS.size() - 1)].duplicate(true)

static func get_wave(stage_index: int, wave_index: int) -> Dictionary:
	var s := clampi(stage_index, 0, STAGE_COUNT - 1)
	var w := clampi(wave_index, 0, WAVES_PER_STAGE - 1)
	var extra := int(s / 3)
	var boss_tier := 1
	if s >= 9 and w == 9:
		boss_tier = 3
	var units: Array = []
	match w:
		0:
			units = [{"kind": "prop", "count": 2 + (1 if extra >= 2 else 0), "alt": 420.0, "delay": 0.0}]
		1:
			units = [
				{"kind": "prop", "count": 2, "alt": 360.0, "delay": 0.0},
				{"kind": "jet", "count": 1 + mini(extra, 2), "alt": 780.0, "delay": 7.0},
			]
		2:
			units = [{"kind": "jet", "count": 2 + mini(extra, 2), "alt": 820.0, "delay": 1.0}]
		3:
			units = [
				{"kind": "bomber", "count": 1, "alt": 850.0, "delay": 0.0},
				{"kind": "jet", "count": 2, "alt": 720.0, "delay": 6.0},
				{"kind": "tank", "count": 1, "alt": 0.0, "delay": 10.0, "ground": true},
			]
		4:
			units = [
				{"kind": "jet", "count": 1, "alt": 820.0, "delay": 0.0, "boss": boss_tier},
				{"kind": "jet", "count": 2, "alt": 760.0, "delay": 7.0},
				{"kind": "prop", "count": 1, "alt": 380.0, "delay": 12.0},
			]
		5:
			units = [
				{"kind": "bomber", "count": 1, "alt": 880.0, "delay": 0.0},
				{"kind": "prop", "count": 2, "alt": 400.0, "delay": 9.0},
				{"kind": "jet", "count": 1 + mini(extra, 2), "alt": 780.0, "delay": 4.0},
			]
		6:
			units = [
				{"kind": "jet", "count": 3, "alt": 850.0, "delay": 1.0},
				{"kind": "tank", "count": 2, "alt": 0.0, "delay": 9.0, "ground": true},
			]
		7:
			units = [
				{"kind": "bomber", "count": 1, "alt": 900.0, "delay": 0.0},
				{"kind": "jet", "count": 2, "alt": 740.0, "delay": 6.0},
				{"kind": "prop", "count": 1, "alt": 380.0, "delay": 12.0},
			]
		8:
			units = [
				{"kind": "jet", "count": 3, "alt": 800.0, "delay": 1.0},
				{"kind": "prop", "count": 2, "alt": 350.0, "delay": 9.0},
				{"kind": "tank", "count": 1, "alt": 0.0, "delay": 12.0, "ground": true},
			]
		_:
			units = [
				{"kind": "bomber", "count": 1, "alt": 800.0, "delay": 0.0, "boss": boss_tier},
				{"kind": "jet", "count": 2, "alt": 760.0, "delay": 8.0},
				{"kind": "tank", "count": 2, "alt": 0.0, "delay": 12.0, "ground": true},
			]
	return {
		"name": WAVE_NAMES[w],
		"sub": "%s · %s" % [stage_tag(s), WAVE_NAMES[w]],
		"units": units,
		"boss": w == 4 or w == 9,
	}

static func wave_name(stage_index: int, wave_index: int) -> String:
	return "STAGE %02d · WAVE %02d · %s" % [stage_index + 1, wave_index + 1, WAVE_NAMES[clampi(wave_index, 0, 9)]]
