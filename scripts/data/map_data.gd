class_name MapData
extends Resource
## Battle map definition.

var id: String
var name_en: String
var name_ar: String
var desc_en: String
var desc_ar: String
var thumb: String          # thumbnail texture name
var price: int = 0          # meta coins to unlock (0 = free)
var ground_tex: String     # legacy baked ground texture (fallback only)
var tint: Color = Color(1, 1, 1)          # ambient canvas tint (day mood)
var dusk_tint: Color = Color(1.02, 0.82, 0.68)      # golden hour
var night_tint: Color = Color(0.52, 0.56, 0.82)    # late-run night
var decor: Array = []                      # decor texture names used by clusters
var decor_per_thousand: int = 8            # cluster density multiplier
var landmarks: Array = []                  # big landmark texture names
var enemies: Array = []                    # [{id, weight}]
var boss_id: String = "spider_queen"
var speed_mult: float = 1.0
var hp_mult: float = 1.0

func name_for(lang: String) -> String:
        return name_ar if lang == "ar" else name_en

func desc_for(lang: String) -> String:
        return desc_ar if lang == "ar" else desc_en
