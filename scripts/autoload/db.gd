extends Node
## DB - central content database + localization + input registration.
## Autoload name: DB

var abilities: Dictionary = {}      # id -> AbilityData
var enemies: Dictionary = {}        # id -> EnemyData
var characters: Dictionary = {}     # id -> CharacterData
var maps: Dictionary = {}            # id -> MapData
var shop_items: Array = []          # array of shop Dictionaries
var sheet_layout: Dictionary = {}   # sheet id -> {cell, cols, rows}
var _strings: ContentStrings = null

const RARITY_COLORS := {
        "common": Color("#f7f3e8"), "rare": Color("#7ec4e8"),
        "epic": Color("#9b59d0"), "legendary": Color("#f7d154"),
}

func _init() -> void:
        _register_input()

func _ready() -> void:
        for a in ContentAbilities.new().build():
                abilities[a.id] = a
        for e in ContentEnemies.new().build():
                enemies[e.id] = e
        for c in ContentCharacters.new().build():
                characters[c.id] = c
        for m in ContentMaps.new().build():
                maps[m.id] = m
        shop_items = ContentShop.new().build()
        _strings = ContentStrings.new()

        # 32px entities: 8 cols x 4 rows (idle x4, walk x6, attack x2 + hurt x2)
        for id in ["knight", "mage", "hunter", "slime", "bat", "skeleton", "orc", "ghost", "warlock"]:
                sheet_layout[id] = {
                        "cell": 32, "cols": 8, "rows": 4,
                        "anims": {"idle": [4, 0, 0], "walk": [6, 1, 0], "attack": [2, 2, 0], "hurt": [2, 2, 2]},
                }
        # bosses: 2x2 sheets - spider/golem/giant at 96px, dragon at 128px
        for id in ["spider_queen", "sand_golem", "frost_giant"]:
                sheet_layout[id] = {"cell": 96, "cols": 2, "rows": 2, "anims": {"idle": [2, 0, 0], "attack": [2, 1, 0]}}
        sheet_layout["ancient_dragon"] = {"cell": 128, "cols": 2, "rows": 2, "anims": {"idle": [2, 0, 0], "attack": [2, 1, 0]}}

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
