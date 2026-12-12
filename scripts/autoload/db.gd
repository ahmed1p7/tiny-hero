extends Node
## DB autoload - content database + string helper. Order: SaveManager, DB, SpriteDB, ...

var strings: Dictionary = {}
var characters: Array = []
var weapons: Array = []
var enemies: Array = []
var bosses: Array = []
var worlds: Array = []
var sheet_layout: Dictionary = {}

func _ready() -> void:
	strings = ContentStrings.build()
	characters = ContentCharacters.build()
	weapons = ContentWeapons.build()
	enemies = ContentEnemies.build()
	bosses = ContentEnemies.build_bosses()
	worlds = ContentWorlds.build()
	_build_sheet_layout()

func _build_sheet_layout() -> void:
	# heroes: 8x3 (idle 0-3, attack 4-5, hurt 6-7 | walk 0-7 | roll 0-3, dead 4-5, skill 6-7)
	for id in ["knight", "ranger", "wizard", "engineer"]:
		sheet_layout[id] = {
			"cell": 16, "cols": 8, "rows": 3,
			"anims": {"idle": [4, 0, 0], "attack": [2, 0, 4], "hurt": [2, 0, 6],
				"walk": [8, 1, 0], "roll": [4, 2, 0], "dead": [2, 2, 4], "skill": [2, 2, 6]},
		}
	# enemies: single row 8 cells (walk 0-3, attack 4-5, hurt 6)
	for e in enemies:
		sheet_layout[e["sheet"]] = {
			"cell": 16, "cols": 8, "rows": 1,
			"anims": {"walk": [4, 0, 0], "attack": [2, 0, 4], "hurt": [2, 0, 6]},
		}
	# bosses: 1 row, 5 cells (idle 0-1, attack 2-3, hurt 4)
	for b in bosses:
		sheet_layout[b["sheet"]] = {
			"cell": b["cell"], "cols": 5, "rows": 1,
			"anims": {"idle": [2, 0, 0], "attack": [2, 0, 2], "hurt": [1, 0, 4]},
		}

func lang_idx() -> int:
	return 0 if lang() == "ar" else 1

func l(key: String) -> String:
	var lang := "ar"
	if SaveManager != null:
		lang = str(SaveManager.get_setting("language", "ar"))
	if not strings.has(key):
		return key
	return strings[key][0] if lang == "ar" else strings[key][1]

func lang() -> String:
	return str(SaveManager.get_setting("language", "ar")) if SaveManager != null else "ar"

func weapon_by_id(id: String) -> Dictionary:
	for w in weapons:
		if w["id"] == id:
			return w
	return {}

func enemy_by_id(id: String) -> Dictionary:
	for e in enemies:
		if e["id"] == id:
			return e
	return {}

func boss_by_id(id: String) -> Dictionary:
	for b in bosses:
		if b["id"] == id:
			return b
	return {}

func char_by_id(id: String) -> Dictionary:
	for c in characters:
		if c["id"] == id:
			return c
	return {}
