extends Node
## Gameplay unit tests - run headless from the repo root:
##   godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 when everything passes, 1 on any failure.
## Covers the Phase-A fixes plus the basic level-up flow:
##   1. first level-up queues a pending level and fires the signal
##   2. rerolls start at 2 (with a clean shop)
##   3. SKIP heals the player and closes the card screen
##   4. evolution fires in BOTH grant orders (active-first and passive-first)
##   5. no script errors appear in the output (the CI greps the log)
##   6. every entity/boss sprite sheet matches its declared DB.sheet_layout
##      size (guards against duplicated characters / blank walk frames)
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const CARD_SCRIPT := preload("res://scripts/ui/level_up.gd")

var _failures: int = 0
var _level_signal_count: int = 0
var _cards_closed: bool = false

func _ready() -> void:
        # Let the autoloads finish their _ready pass first.
        await get_tree().process_frame
        print("[TEST] === Tiny Hero gameplay tests ===")
        var shop_backup: Dictionary = SaveManager.data.shop.duplicate()
        SaveManager.data.shop = {"hp": 0, "damage": 0, "xp": 0, "luck": 0, "reroll": 0}
        _test_first_level_up()
        _test_rerolls_start_at_two()
        await _test_skip_heals_and_closes()
        _test_evolution_active_first()
        _test_evolution_passive_first()
        _test_sheet_layouts()
        SaveManager.data.shop = shop_backup
        # Give the freed nodes/tweens one more frame so nothing is "still in use",
        # and stop the pooled SFX players (levelup/ui can still be mid-playback).
        await get_tree().process_frame
        AudioManager.stop_all_sfx()
        await get_tree().process_frame
        if _failures == 0:
                print("[TEST] ALL PASS (6/6)")
                get_tree().quit(0)
        else:
                print("[TEST] FAILED: %d check(s)" % _failures)
                get_tree().quit(1)

func _check(cond: bool, name: String) -> void:
        if cond:
                print("[TEST] PASS %s" % name)
        else:
                _failures += 1
                push_error("[TEST] FAIL %s" % name)

func _on_level_signal(_lv: int) -> void:
        _level_signal_count += 1

# ---------------------------------------------------------------- first level-up

func _test_first_level_up() -> void:
        GameManager.start_run("knight", "forest")
        _level_signal_count = 0
        EventBus.level_up.connect(_on_level_signal)
        GameManager.add_xp(GameManager.xp_next)
        EventBus.level_up.disconnect(_on_level_signal)
        _check(_level_signal_count == 1, "first level-up: signal fires once (got %d)" % _level_signal_count)
        _check(GameManager.level == 2, "first level-up: level becomes 2 (got %d)" % GameManager.level)
        _check(GameManager.levels_pending == 1, "first level-up: one pending level (got %d)" % GameManager.levels_pending)

# ---------------------------------------------------------------- rerolls

func _test_rerolls_start_at_two() -> void:
        GameManager.start_run("knight", "forest")
        _check(GameManager.rerolls_left == 2, "rerolls: run starts with 2 (got %d)" % GameManager.rerolls_left)
        _check(GameManager.use_reroll(), "rerolls: first reroll is allowed")
        _check(GameManager.rerolls_left == 1, "rerolls: counter drops to 1 (got %d)" % GameManager.rerolls_left)

# ---------------------------------------------------------------- skip (+heal)

func _test_skip_heals_and_closes() -> void:
        GameManager.start_run("knight", "forest")
        var player := PLAYER_SCENE.instantiate()
        add_child(player)
        await get_tree().process_frame
        player.hp = 40.0
        var cards := CARD_SCRIPT.new()
        _cards_closed = false
        cards.closed.connect(_on_cards_closed)
        add_child(cards)
        # open() used to crash on get_node("PanelContainer/VBoxContainer/Title")
        # because the code-built panel gets an auto-generated node name.
        cards.open(false)
        await get_tree().process_frame
        _check(cards._title != null and cards._title.text.length() > 0, "level-up screen: opens without a null title")
        _check(cards._cards_box.get_child_count() == 3, "level-up screen: shows 3 cards (got %d)" % cards._cards_box.get_child_count())
        cards._on_skip()
        _check(_cards_closed, "skip: 'closed' signal is emitted")
        _check(player.hp == 55.0, "skip: player heals +15 (hp %.1f)" % player.hp)
        player.queue_free()
        cards.queue_free()
        await get_tree().process_frame

func _on_cards_closed() -> void:
        _cards_closed = true

# ---------------------------------------------------------------- evolution orders

func _test_evolution_active_first() -> void:
        GameManager.start_run("knight", "forest")
        # knight starts with sword at level 1; push it to max level first.
        _grant_until_max("sword")
        _check(GameManager.ability_level("sword") == 5, "evolve A: sword at max level")
        _check(not GameManager.has_ability("sword_ev"), "evolve A: no evolution before the passive")
        GameManager.grant_ability("p_might")
        _check(GameManager.has_ability("sword_ev"), "evolve A: passive granted last still evolves")
        _check(not GameManager.has_ability("sword"), "evolve A: base sword is consumed")

func _test_evolution_passive_first() -> void:
        GameManager.start_run("knight", "forest")
        GameManager.grant_ability("p_might")
        _check(GameManager.has_ability("p_might"), "evolve B: passive granted first")
        _grant_until_max("sword")
        _check(GameManager.has_ability("sword_ev"), "evolve B: active reaching max evolves immediately")
        _check(not GameManager.has_ability("sword"), "evolve B: base sword is consumed")

## Grants an ability up to its max level, stopping early once it evolves
## (an evolved base ability is consumed, so its level reads 0 afterwards).
func _grant_until_max(id: String) -> void:
        var guard: int = 0
        while GameManager.ability_level(id) < 5 and not GameManager.has_ability(id + "_ev"):
                guard += 1
                if guard > 20:
                        push_error("[TEST] grant loop ran away for " + id)
                        _failures += 1
                        return
                GameManager.grant_ability(id)

# ---------------------------------------------------------------- sheet layouts

func _test_sheet_layouts() -> void:
        var checked: int = 0
        for id: String in DB.sheet_layout.keys():
                var path := "res://assets/sprites/" + id + ".png"
                if not ResourceLoader.exists(path):
                        _check(false, "sheets: %s is missing its PNG" % id)
                        continue
                var tex := load(path) as Texture2D
                var layout: Dictionary = DB.sheet_layout[id]
                var want := Vector2i(int(layout["cols"]) * int(layout["cell"]), int(layout["rows"]) * int(layout["cell"]))
                var got := Vector2i(tex.get_width(), tex.get_height())
                _check(got == want, "sheets: %s is %dx%d, declared %dx%d" % [id, got.x, got.y, want.x, want.y])
                checked += 1
        _check(checked == DB.sheet_layout.size(), "sheets: every declared sheet exists (%d/%d)" % [checked, DB.sheet_layout.size()])
        # the walk row must stay inside the sheet, otherwise the character
        # flickers to blank frames while moving (the v1.1.0 stutter bug)
        var e: Dictionary = DB.sheet_layout["knight"]
        _check(int(e["anims"]["walk"][1]) * int(e["cell"]) < int(e["rows"]) * int(e["cell"]), "sheets: walk row inside the knight sheet")
