class_name CharacterData
extends Resource
## Playable hero definition.

var id: String
var name_en: String
var name_ar: String
var desc_en: String
var desc_ar: String
var sheet: String          # sprite sheet id
var portrait: String       # portrait texture name
var price: int = 0          # meta coins to unlock (0 = free/starter)
var start_ability: String   # id of the starting active ability
var ultimate_id: String     # "ult_whirl" | "ult_meteor" | "ult_rain"
var hp: float = 100.0
var speed: float = 90.0
var bonuses: Dictionary = {}   # e.g. {"damage_mult":0.1, "area_mult":0.05}

func name_for(lang: String) -> String:
	return name_ar if lang == "ar" else name_en

func desc_for(lang: String) -> String:
	return desc_ar if lang == "ar" else desc_en
