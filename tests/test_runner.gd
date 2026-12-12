extends Node
## Chaos Stone test suite - headless CI gate.
## godot --headless --path . res://tests/test_runner.tscn

var _failures: int = 0

func _ready() -> void:
        await get_tree().process_frame
        print("[TEST] === Chaos Stone test suite ===")
        _test_content_integrity()
        _test_sheet_layouts()
        _test_floor_gen()
        _test_weapons()
        _test_game_manager()
        _test_save_manager()
        _test_room_spawn()
        _test_boss_phases()
        _test_update_checker()
        await _test_ui_landscape_and_buttons()
        await get_tree().process_frame
        # Stop music + sfx early and give the audio server a moment to release
        # its playback objects: quitting with audio still playing leaks Ogg
        # resources (Godot engine issue #76745) and floods the CI log.
        get_tree().paused = true
        AudioManager.stop_music()
        AudioManager.stop_all_sfx()
        await get_tree().create_timer(0.4).timeout
        if _failures == 0:
                print("[TEST] ALL PASS (12/12)")
                get_tree().quit(0)
        else:
                print("[TEST] FAILED: %d check(s)" % _failures)
                get_tree().quit(1)

# 10 ------------------------------------------------- landscape UI + input
# The v2.0.1 regression: decorative ColorRect/TextureRect overlays sat on top of
# buttons with MOUSE_FILTER_STOP and ate every touch, so buttons never fired.
# These tests click the real buttons through the viewport input pipeline.
func _test_ui_landscape_and_buttons() -> void:
        _test_ui_landscape()
        await _test_menu_buttons()
        await _test_hud_buttons()

func _walk_all(node: Node) -> Array:
        var out := []
        for ch in node.get_children():
                out.append(ch)
                out.append_array(_walk_all(ch))
        return out

func _test_ui_landscape() -> void:
        _check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640 and int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 360, "ui: landscape resolution 640x360 in project settings")
        var txt := FileAccess.get_file_as_string("res://project.godot")
        _check("window/handheld/orientation=0" in txt, "ui: project orientation is landscape")
        var ex := FileAccess.get_file_as_string("res://export_presets.cfg")
        _check("screen/supports_landscape=true" in ex and "screen/supports_portrait=false" in ex, "ui: android export supports landscape only")

func _test_menu_buttons() -> void:
        var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
        add_child(menu)
        await get_tree().process_frame
        await get_tree().process_frame
        # every child of a Button must ignore the mouse so the button itself receives it
        var bad := 0
        var buttons := 0
        for c in _walk_all(menu):
                if c is Button:
                        buttons += 1
                        for ch in c.get_children():
                                if ch is Control and (ch as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
                                        bad += 1
        _check(buttons >= 5, "menu: has buttons (got %d)" % buttons)
        _check(bad == 0, "menu: no overlay steals button input")
        var play: Button = null
        for c in _walk_all(menu):
                if c is Button and (c as Button).text == DB.l("play"):
                        play = c
        _check(play != null, "menu: play button found")
        if play != null:
                var center := play.global_position + play.size * 0.5
                var mb := InputEventMouseButton.new()
                mb.button_index = MOUSE_BUTTON_LEFT
                mb.pressed = true
                mb.position = center
                get_viewport().push_input(mb, true)
                await get_tree().process_frame
                var mr := InputEventMouseButton.new()
                mr.button_index = MOUSE_BUTTON_LEFT
                mr.pressed = false
                mr.position = center
                get_viewport().push_input(mr, true)
                await get_tree().process_frame
                await get_tree().process_frame
                var switched := false
                for c in _walk_all(menu):
                        if c is Button and (c as Button).text == DB.l("back"):
                                switched = true
                _check(switched, "menu: play click opens character select")
        menu.queue_free()
        await get_tree().process_frame

func _test_hud_buttons() -> void:
        GameManager.start_run("knight", GameManager.Mode.CAMPAIGN)
        var game: Node = load("res://scenes/game.tscn").instantiate()
        add_child(game)
        await get_tree().process_frame
        await get_tree().process_frame
        var btns := get_tree().get_nodes_in_group("touch_btn")
        _check(btns.size() == 3, "hud: 3 action buttons (got %d)" % btns.size())
        var bad := 0
        for b in btns:
                for ch in b.get_children():
                        if ch is Control and (ch as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
                                bad += 1
        _check(bad == 0, "hud: button overlays ignore input")
        var atk: Control = null
        for b in btns:
                if str(b.get_meta("action", "")) == "attack":
                        atk = b
        if atk != null:
                var t := InputEventScreenTouch.new()
                t.index = 1
                t.pressed = true
                t.position = atk.global_position + atk.size * 0.5
                get_viewport().push_input(t, true)
                await get_tree().process_frame
                _check(Input.is_action_pressed("fire"), "hud: attack touch presses fire")
                t.pressed = false
                t.position = atk.global_position + atk.size * 0.5
                get_viewport().push_input(t, true)
                await get_tree().process_frame
                _check(not Input.is_action_pressed("fire"), "hud: attack release stops firing")
        game.queue_free()
        await get_tree().process_frame

func _check(cond: bool, name: String) -> void:
        if cond:
                print("[TEST] PASS %s" % name)
        else:
                _failures += 1
                push_error("[TEST] FAIL %s" % name)

# 1 ------------------------------------------------------------------ content
func _test_content_integrity() -> void:
        _check(DB.weapons.size() == 24, "content: 24 weapons (got %d)" % DB.weapons.size())
        _check(DB.enemies.size() == 12, "content: 12 enemies (got %d)" % DB.enemies.size())
        _check(DB.bosses.size() == 3, "content: 3 bosses (got %d)" % DB.bosses.size())
        _check(DB.characters.size() == 4, "content: 4 heroes (got %d)" % DB.characters.size())
        _check(DB.worlds.size() == 3, "content: 3 worlds (got %d)" % DB.worlds.size())
        var cats := {}
        for w in DB.weapons:
                cats[w["cat"]] = true
        _check(cats.size() == 4, "content: 4 weapon categories")
        var wworlds := {}
        for e in DB.enemies:
                wworlds[int(e["world"])] = true
        _check(wworlds.size() == 3, "content: enemies cover all 3 worlds")

# 2 ------------------------------------------------------------ sheet layouts
func _test_sheet_layouts() -> void:
        for id: String in DB.sheet_layout.keys():
                var path := "res://assets/sprites/%s.png" % id
                if not ResourceLoader.exists(path):
                        _check(false, "sheets: %s missing" % id)
                        continue
                var tex := load(path) as Texture2D
                var lay: Dictionary = DB.sheet_layout[id]
                var want := Vector2i(int(lay["cols"]) * int(lay["cell"]), int(lay["rows"]) * int(lay["cell"]))
                var got := Vector2i(tex.get_width(), tex.get_height())
                _check(got == want, "sheets: %s %dx%d (declared %dx%d)" % [id, got.x, got.y, want.x, want.y])

# 3 -------------------------------------------------------------- floor gen
func _test_floor_gen() -> void:
        for wi in range(DB.worlds.size()):
                var world: Dictionary = DB.worlds[wi]
                for fi in range(int(world["floors"])):
                        var f := FloorGen.generate(world, fi, 12345 + wi * 7 + fi)
                        _check(f["rooms"].size() == int(world["rooms_per_floor"][fi]),
                                "floor w%d f%d: %d rooms" % [wi, fi, f["rooms"].size()])
                        # connectivity: BFS from start reaches every room
                        var seen := {str(f["start"]): true}
                        var queue: Array = [str(f["start"])]
                        while queue.size() > 0:
                                var cur: String = queue.pop_front()
                                for r in f["rooms"]:
                                        if str(r["id"]) == cur:
                                                for nb in r["doors"].values():
                                                        if not seen.has(str(nb)):
                                                                seen[str(nb)] = true
                                                                queue.append(str(nb))
                        _check(seen.size() == f["rooms"].size(),
                                "floor w%d f%d: all rooms reachable (%d/%d)" % [wi, fi, seen.size(), f["rooms"].size()])
                        # boss room exists & bidirectional doors
                        var boss_count := 0
                        for r in f["rooms"]:
                                if r["kind"] == "boss":
                                        boss_count += 1
                                for d in r["doors"].keys():
                                        var other := str(r["doors"][d])
                                        var back := false
                                        for r2 in f["rooms"]:
                                                if str(r2["id"]) == other:
                                                        back = r2["doors"].values().has(r["id"])
                                        _check(back, "floor w%d f%d: door %s->%s bidirectional" % [wi, fi, r["id"], other])
                        _check(boss_count == 1, "floor w%d f%d: exactly 1 boss room" % [wi, fi])

# 4 ---------------------------------------------------------------- weapons
func _test_weapons() -> void:
        var base := DB.weapon_by_id("sword")
        var scaled := ContentWeapons.scaled(base, 3)
        _check(absf(float(scaled["dmg"]) - float(base["dmg"]) * 1.54) < 0.01, "weapons: rarity 3 dmg +54%")
        _check(ContentWeapons.can_merge(scaled, scaled), "weapons: same weapon merges")
        _check(not ContentWeapons.can_merge(scaled, ContentWeapons.scaled(base, 2)), "weapons: different rarity no merge")
        var reflect_count := 0
        for w in DB.weapons:
                if str(w["special"]).contains("reflect"):
                        reflect_count += 1
        _check(reflect_count >= 5, "weapons: >=5 melee/bullet-reflect weapons (got %d)" % reflect_count)
        var melee_all_free := true
        for w in DB.weapons:
                if w["cat"] == "melee" and float(w["cost"]) != 0.0:
                        melee_all_free = false
        _check(melee_all_free, "weapons: melee costs no energy")

# 5 ------------------------------------------------------------ game manager
func _test_game_manager() -> void:
        var gems_before := SaveManager.gems()
        GameManager.start_run("knight", GameManager.Mode.CAMPAIGN)
        _check(GameManager.run_active, "run: active after start")
        _check(GameManager.gold > 0, "run: starting gold > 0")
        _check(not GameManager.is_boss_floor(), "run: floor 0 is not boss floor")
        GameManager.advance_floor()
        _check(GameManager.is_boss_floor(), "run: last floor of world is boss floor")
        var floors_visited := 1
        for i in range(9):
                GameManager.add_gold(10)
                if not GameManager.advance_floor():
                        break
                floors_visited += 1
        _check(floors_visited == 5, "run: campaign advances through 6 floors (visited %d)" % floors_visited)
        GameManager.end_run(true)
        _check(SaveManager.gems() >= gems_before + 30, "run: victory grants gems")
        _check(not GameManager.run_active, "run: ended cleanly")

# 6 ------------------------------------------------------------ save manager
func _test_save_manager() -> void:
        SaveManager.add_gems(500)
        var before := SaveManager.gems()
        SaveManager.spend_gems(100)
        _check(SaveManager.gems() == before - 100, "save: spend gems")
        var r := SaveManager.record("survival_best")
        SaveManager.set_record("survival_best", 99)
        _check(SaveManager.record("survival_best") == 99, "save: record set")
        _check(SaveManager.set_record("survival_best", 10) == false, "save: record not lowered")
        SaveManager.set_record("survival_best", r)
        _check(UpdateChecker.is_newer("v2.1.0", "v2.0.0"), "update: v2.1.0 > v2.0.0")
        _check(not UpdateChecker.is_newer("v2.0.0", "v2.0.0"), "update: same version not newer")

# 7 ------------------------------------------------------------- room spawn
func _test_room_spawn() -> void:
        # fake layers so spawns land somewhere
        var layer := Node2D.new()
        add_child(layer)
        GameManager.register_layers(layer, layer)
        var world: Dictionary = DB.worlds[0]
        var room: Node2D = load("res://scripts/game/room.gd").new()
        var rdata := {"id": "t0", "gx": 0, "gy": 0, "kind": "combat", "doors": {}, "cleared": false}
        room.build(rdata, world, 0, 1.2)
        add_child(room)
        room.populate(false)
        _check(room.alive_enemies() > 0, "room: combat spawns enemies (%d)" % room.alive_enemies())
        _check(room.locked, "room: locked until cleared")
        # kill everything -> unlocks
        for e in get_tree().get_nodes_in_group("enemies"):
                e.die(true)
        await get_tree().process_frame
        _check(not room.locked, "room: unlocked after clear")
        room.queue_free()
        layer.queue_free()

# 8 ------------------------------------------------------------- boss phases
func _test_boss_phases() -> void:
        var layer := Node2D.new()
        add_child(layer)
        GameManager.register_layers(layer, layer)
        var room: Node2D = load("res://scripts/game/room.gd").new()
        var rdata := {"id": "b0", "gx": 0, "gy": 0, "kind": "boss", "doors": {}, "cleared": false}
        room.build(rdata, DB.worlds[2], 2, 1.0)
        add_child(room)
        room.populate(false)
        var bosses := get_tree().get_nodes_in_group("boss")
        _check(bosses.size() == 1, "boss: spawns in boss room")
        var boss = bosses[0]
        _check(int(boss.phase) == 1, "boss: starts phase 1")
        boss.take_hit(float(boss.max_hp) * 0.6)
        _check(int(boss.phase) == 2, "boss: phase 2 at 50 pct hp")
        _check(boss.hp > 0.0 and not boss.dead, "boss: alive after hit")
        boss.queue_free()
        room.queue_free()
        layer.queue_free()

# 9 ----------------------------------------------------------- net helpers
func _test_update_checker() -> void:
        _check(Net.relay_url() != "", "net: relay url configurable")
        _check(Net.is_host(), "net: offline counts as host (authoritative)")
