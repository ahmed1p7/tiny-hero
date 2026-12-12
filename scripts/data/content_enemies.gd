extends RefCounted
class_name ContentEnemies
## 12 enemies across 3 worlds + elite rules + 3 bosses.
## ai: chase | shoot | bomber | summon
## sheet row layout (single row): walk 0-3, attack 4-5, hurt 6

static func build() -> Array:
	var out: Array = []
	var E := func(id, ar, en, sheet, ai, hp, speed, dmg, xp, gold, world, bullet_fx):
		out.push_back({
			"id": id, "name": [ar, en], "sheet": sheet, "ai": ai,
			"hp": hp, "speed": speed, "dmg": dmg, "xp": xp, "gold": gold,
			"world": world, "bullet_fx": bullet_fx,
		})
	# ---- world 1: forest & snow
	E.call("goblin", "عفريت", "Goblin", "goblin", "chase", 24.0, 62.0, 8.0, 2, 3, 0, 0)
	E.call("archer_skel", "رامي عظمي", "Bone Archer", "archer_skel", "shoot", 20.0, 48.0, 6.0, 3, 4, 0, 6)
	E.call("ice_slime", "وحش الثلج", "Frost Slime", "ice_slime", "bomber", 16.0, 75.0, 14.0, 3, 4, 0, 10)
	E.call("shaman", "مشعوذ", "Forest Shaman", "shaman", "summon", 30.0, 40.0, 5.0, 5, 7, 0, 2)
	# ---- world 2: castles & caverns
	E.call("skeleton_knight", "فارس هيكلي", "Skeleton Knight", "skeleton_knight", "chase", 42.0, 66.0, 12.0, 4, 6, 1, 0)
	E.call("necromancer", "استدعاء الأرواح", "Necromancer", "necromancer", "summon", 38.0, 42.0, 7.0, 6, 9, 1, 7)
	E.call("ghost", "شبح", "Ghost", "ghost", "chase", 26.0, 88.0, 10.0, 4, 5, 1, 0)
	E.call("frost_archer", "رامي الصقيع", "Frost Archer", "frost_archer", "shoot", 30.0, 52.0, 9.0, 5, 7, 1, 16)
	# ---- world 3: tech & chaos
	E.call("robot_soldier", "جندي آلي", "Robot Soldier", "robot_soldier", "shoot", 48.0, 56.0, 11.0, 6, 9, 2, 1)
	E.call("drone", "طائرة انتحارية", "Kamikaze Drone", "drone", "bomber", 20.0, 105.0, 18.0, 5, 7, 2, 4)
	E.call("mad_scientist", "طبيب مجنون", "Mad Scientist", "mad_scientist", "summon", 44.0, 46.0, 8.0, 8, 12, 2, 13)
	E.call("alien", "غريب الفوضى", "Chaos Alien", "alien", "chase", 55.0, 72.0, 14.0, 8, 11, 2, 0)
	return out

## Elite: red glow, ~1.8x hp, 1.4x dmg, guaranteed gem.
static func elite_stats(e: Dictionary) -> Dictionary:
	var s := e.duplicate()
	s["hp"] = e["hp"] * 1.8
	s["dmg"] = e["dmg"] * 1.4
	s["elite"] = true
	return s

static func build_bosses() -> Array:
	return [
		{
			"id": "mandragora", "name": ["ماندراغورا", "Mandragora"], "sheet": "mandragora",
			"world": 0, "hp": 420.0, "speed": 0.0, "contact_dmg": 0.0,
			"attacks": ["spiral", "aimed_burst", "summon"], "phase2": ["spiral_fast", "shockwave", "summon"],
			"cell": 48,
		},
		{
			"id": "skeleton_king", "name": ["الملك العظمي", "Skeleton King"], "sheet": "skeleton_king",
			"world": 1, "hp": 560.0, "speed": 34.0, "contact_dmg": 10.0,
			"attacks": ["fan", "dash", "summon"], "phase2": ["fan_wide", "dash", "summon_fast"],
			"cell": 48,
		},
		{
			"id": "varkolyn_leader", "name": ["زعيم فالس", "Varkolyn Leader"], "sheet": "varkolyn_leader",
			"world": 2, "hp": 700.0, "speed": 46.0, "contact_dmg": 12.0,
			"attacks": ["homing_poison", "lasers", "summon"], "phase2": ["lasers3", "homing_poison", "summon"],
			"cell": 64,
		},
	]
