extends RefCounted
class_name ContentCharacters
## 4 playable heroes. Skills + 8-level meta progression.

static func build() -> Array:
	var out: Array = []
	# id, name ar/en, sheet, hp, armor, speed, energy_regen, skill, skill_cd, price (gems)
	out.push_back({
		"id": "knight", "name": ["الفارس", "Knight"], "sheet": "knight",
		"hp": 130.0, "armor": 2.0, "speed": 105.0, "energy_regen": 6.0,
		"skill": "shield", "skill_cd": 8.0, "price": 0,
		"skill_desc": "knight_s",
		"per_level": {"hp": 8.0, "armor": 0.25, "cd": -0.35},
	})
	out.push_back({
		"id": "ranger", "name": ["الرامي", "Ranger"], "sheet": "ranger",
		"hp": 100.0, "armor": 0.0, "speed": 118.0, "energy_regen": 7.0,
		"skill": "volley", "skill_cd": 6.0, "price": 150,
		"skill_desc": "ranger_s",
		"per_level": {"hp": 6.0, "armor": 0.2, "cd": -0.3},
	})
	out.push_back({
		"id": "wizard", "name": ["الساحر", "Wizard"], "sheet": "wizard",
		"hp": 95.0, "armor": 0.0, "speed": 100.0, "energy_regen": 9.0,
		"skill": "fireball", "skill_cd": 7.0, "price": 250,
		"skill_desc": "wizard_s",
		"per_level": {"hp": 5.0, "armor": 0.15, "cd": -0.4},
	})
	out.push_back({
		"id": "engineer", "name": ["المهندس", "Engineer"], "sheet": "engineer",
		"hp": 110.0, "armor": 1.0, "speed": 100.0, "energy_regen": 6.5,
		"skill": "turret", "skill_cd": 12.0, "price": 400,
		"skill_desc": "engineer_s",
		"per_level": {"hp": 6.0, "armor": 0.2, "cd": -0.5},
	})
	return out

## Skill cooldown at a given hero level (1..8).
static func skill_cd(char: Dictionary, level: int) -> float:
	var per: Dictionary = char["per_level"]
	return maxf(2.0, char["skill_cd"] + per["cd"] * (level - 1))

## Max HP at a given hero level.
static func max_hp(char: Dictionary, level: int) -> float:
	return char["hp"] + char["per_level"]["hp"] * (level - 1)

## Armor (flat damage block) at a given hero level.
static func armor(char: Dictionary, level: int) -> float:
	return char["armor"] + char["per_level"]["armor"] * (level - 1)
