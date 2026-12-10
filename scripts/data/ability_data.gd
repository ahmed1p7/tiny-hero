class_name AbilityData
extends Resource
## Data-driven definition of one ability card (active skill or passive stat).

var id: String
var kind: String          # "active" | "passive"
var name_en: String
var name_ar: String
var desc_en: String
var desc_ar: String
var icon_path: String
var rarity: String        # "common" | "rare" | "epic" | "legendary"
var max_level: int = 5
var evolve_to: String = ""      # if this active is maxed and evolve_req owned -> replaced by this id
var evolve_req: String = ""      # passive id needed for evolution
var is_evolved: bool = false
var cooldown: float = 1.0
var base: Dictionary = {}        # ability parameters (damage, count, speed ...)
var growth: Dictionary = {}       # per level bonus added on top of base (base + growth*(level-1))

func stat(key: String, level: int) -> float:
	var v: float = base.get(key, 0.0)
	if level > 1:
		v += growth.get(key, 0.0) * float(level - 1)
	return v

func name_for(lang: String) -> String:
	return name_ar if lang == "ar" else name_en

func desc_for(lang: String) -> String:
	return desc_ar if lang == "ar" else desc_en
