extends Node
## DB - central content database + localization + input registration.
## Autoload name: DB

var abilities: Dictionary = {}      # id -> AbilityData
var enemies: Dictionary = {}        # id -> EnemyData
var characters: Dictionary = {}     # id -> CharacterData
var maps: Dictionary = {}            # id -> MapData
var shop_items: Array = []          # array of shop Dictionaries
var sheet_layout: Dictionary = {}   # sheet id -> {cell, cols, rows}
var _strings: RefCounted = null

const RARITY_COLORS := {
        "common": Color("#f7f3e8"), "rare": Color("#7ec4e8"),
        "epic": Color("#9b59d0"), "legendary": Color("#f7d154"),
}

func _init() -> void:
        _register_input()

func _ready() -> void:
        var ContentAbilities := load("res://scripts/data/content_abilities.gd").new()
        for a in ContentAbilities.build():
                abilities[a.id] = a
        var ContentEnemies := load("res://scripts/data/content_enemies.gd").new()
        for e in ContentEnemies.build():
                enemies[e.id] = e
        var ContentCharacters := load("res://scripts/data/content_characters.gd").new()
        for c in ContentCharacters.build():
                characters[c.id] = c
        var ContentMaps := load("res://scripts/data/content_maps.gd").new()
        for m in ContentMaps.build():
                maps[m.id] = m
        var ContentShop := load("res://scripts/data/content_shop.gd").new()
        shop_items = ContentShop.build()
        _strings = load("res://scripts/data/content_strings.gd").new()

        for id in ["knight", "mage", "hunter", "slime", "bat", "skeleton", "orc", "ghost", "warlock"]:
                sheet_layout[id] = {"cell": 16, "cols": 4, "rows": 3}
        for id in ["spider_queen", "sand_golem", "frost_giant", "ancient_dragon"]:
                sheet_layout[id] = {"cell": 32, "cols": 2, "rows": 2}

func l(key: String) -> String:
        var lang := "ar"
        if SaveManager != null:
                lang = SaveManager.get_setting("language", "ar")
        if _strings == null:
                return key
        return _strings.get_str(key, lang)

func is_ar() -> bool:
        return SaveManager.get_setting("language", "ar") == "ar"

func rarity_color(rarity: String) -> Color:
        return RARITY_COLORS.get(rarity, Color.WHITE)

func align() -> int:
        return HORIZONTAL_ALIGNMENT_RIGHT if is_ar() else HORIZONTAL_ALIGNMENT_LEFT

func _register_input() -> void:
        var defs := {
                "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
                "move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
                "pause": [KEY_ESCAPE, KEY_P], "ultimate": [KEY_SPACE, KEY_Q],
        }
        for action in defs.keys():
                if not InputMap.has_action(action):
                        InputMap.add_action(action)
                for k in defs[action]:
                        var ev := InputEventKey.new()
                        ev.physical_keycode = k
                        InputMap.action_add_event(action, ev)
