extends Node2D
## World - battle scene root: baked ground, decor, YSort, player, spawner, HUD, dialogs, day/night.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const CARD_SCRIPT := preload("res://scripts/ui/level_up.gd")
const PAUSE_SCRIPT := preload("res://scripts/ui/pause_menu.gd")
const RESULTS_SCRIPT := preload("res://scripts/ui/results.gd")
const HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/ui/joystick.gd")

var player: Node2D = null
var _modulate: CanvasModulate
var _overlay: CanvasLayer
var _cards_open: Node = null
var _results_open: bool = false
var _sway_mat: ShaderMaterial

func _ready() -> void:
        print("[T] world: ready")
        AudioManager.play_music("music_game")
        EventBus.level_up.connect(func(_lv): _open_cards(false))
        EventBus.chest_picked.connect(func(): _open_cards(true))
        EventBus.run_ended.connect(_on_run_ended)
        EventBus.boss_died.connect(_on_boss_died)
        EventBus.hit_stop_requested.connect(_hit_stop)
        _sway_mat = ShaderMaterial.new()
        _sway_mat.shader = load("res://shaders/wind_sway.gdshader")
        _build_map()
        _build_entities()
        _build_ui()

func _exit_tree() -> void:
        Pools.clear()
        Enemy.PROJ_LAYER = null
        FX.I = null
        Spawner.I = null
        Engine.time_scale = 1.0

# ---------- build ----------

func _build_map() -> void:
        print("[T] world: build_map")
        var ground := Sprite2D.new()
        ground.texture = SpriteDB.ground(GameManager.map.id)
        ground.centered = false
        ground.position = Vector2.ZERO
        ground.z_index = -10
        add_child(ground)
        _modulate = CanvasModulate.new()
        _modulate.color = GameManager.map.tint
        add_child(_modulate)
        var ysort := Node2D.new()
        ysort.name = "YSort"
        ysort.y_sort_enabled = true
        add_child(ysort)
        var rng := RandomNumberGenerator.new()
        rng.seed = hash(GameManager.map.id)
        var decor_count: int = int(GameManager.map.decor_per_thousand * 3.7)
        var decor_list: Array = GameManager.map.decor
        for i in range(decor_count):
                if decor_list.is_empty():
                        break
                var tex_name: String = decor_list[rng.randi() % decor_list.size()]
                var s := Sprite2D.new()
                s.texture = SpriteDB.decor(tex_name)
                if s.texture == null:
                        continue
                s.position = Vector2(rng.randf_range(40.0, 1880.0), rng.randf_range(40.0, 1880.0))
                if s.position.distance_to(Vector2(960, 960)) < 90.0:
                        continue
                s.scale = Vector2(2.4, 2.4)
                if tex_name.begins_with("prop_tree") or tex_name == "prop_tuft" or tex_name.begins_with("prop_flower") or tex_name == "prop_bush":
                        s.material = _sway_mat
                ysort.add_child(s)

func _build_entities() -> void:
        print("[T] world: build_entities")
        var pickups := Node2D.new()
        pickups.name = "Pickups"
        add_child(pickups)
        var projectiles := Node2D.new()
        projectiles.name = "Projectiles"
        add_child(projectiles)
        Enemy.PROJ_LAYER = projectiles
        var fx := FX.new()
        fx.name = "FX"
        add_child(fx)
        player = PLAYER_SCENE.instantiate()
        get_node("YSort").add_child(player)
        player.position = Vector2(960, 960)
        Player.BOUNDS = Rect2(40, 40, 1840, 1840)
        var spawner := Spawner.new()
        spawner.name = "Spawner"
        add_child(spawner)
        var cam := CameraRig.new()
        cam.name = "CameraRig"
        add_child(cam)
        cam.position = player.position

func _build_ui() -> void:
        print("[T] world: build_ui")
        var ui := CanvasLayer.new()
        ui.name = "UI"
        ui.process_mode = Node.PROCESS_MODE_ALWAYS
        add_child(ui)
        var vign := ColorRect.new()
        vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vign.set_anchors_preset(Control.PRESET_FULL_RECT)
        vign.size = get_viewport().get_visible_rect().size
        get_viewport().size_changed.connect(func(): vign.size = get_viewport().get_visible_rect().size)
        vign.material = ShaderMaterial.new()
        vign.material.shader = load("res://shaders/vignette.gdshader")
        vign.material.set_shader_parameter("tint_color", Color(0.07, 0.04, 0.14, 0.5))
        ui.add_child(vign)
        var hud: Control = HUD_SCRIPT.new()
        hud.name = "HUD"
        ui.add_child(hud)
        hud.setup(player)
        var joy: Control = JOYSTICK_SCRIPT.new()
        joy.name = "Joystick"
        ui.add_child(joy)
        _overlay = CanvasLayer.new()
        _overlay.name = "Overlay"
        _overlay.process_mode = Node.PROCESS_MODE_ALWAYS
        add_child(_overlay)

# ---------- flow ----------

func _process(delta: float) -> void:
        if GameManager.run_active:
                GameManager.add_time(delta)
                var t: float = GameManager.time_elapsed
                var k: float = clampf((t - 240.0) / 420.0, 0.0, 1.0)
                _modulate.color = GameManager.map.tint.lerp(Color(0.82, 0.7, 0.66), k)

func _unhandled_input(event: InputEvent) -> void:
        if event.is_action_pressed("pause"):
                toggle_pause()

func toggle_pause() -> void:
        if get_tree().paused or _results_open:
                return
        get_tree().paused = true
        EventBus.game_paused.emit(true)
        var pm := PAUSE_SCRIPT.new()
        pm.setup(self)
        _overlay.add_child(pm)

func resume_from_pause() -> void:
        get_tree().paused = false
        EventBus.game_paused.emit(false)

func _open_cards(free: bool) -> void:
        if _cards_open != null or _results_open:
                return
        if not free and GameManager.levels_pending > 0:
                GameManager.levels_pending -= 1
        get_tree().paused = true
        EventBus.game_paused.emit(true)
        var s := CARD_SCRIPT.new()
        s.closed.connect(_on_cards_closed)
        _overlay.add_child(s)
        s.open(free)
        _cards_open = s

func _on_cards_closed() -> void:
        _cards_open = null
        if GameManager.levels_pending > 0:
                _open_cards(false)
        else:
                get_tree().paused = false
                EventBus.game_paused.emit(false)

func _on_run_ended(victory: bool) -> void:
        if _results_open:
                return
        if victory:
                Engine.time_scale = 0.3
                await get_tree().create_timer(1.6, true, false, true).timeout
                Engine.time_scale = 1.0
        else:
                await get_tree().create_timer(1.1).timeout
        get_tree().paused = true
        EventBus.game_paused.emit(true)
        _results_open = true
        var r := RESULTS_SCRIPT.new()
        r.setup(self, victory)
        _overlay.add_child(r)

func retry_run() -> void:
        resume_from_pause()
        GameManager.start_run(GameManager.character.id, GameManager.map.id)
        get_tree().change_scene_to_file("res://scenes/game.tscn")

func go_menu() -> void:
        resume_from_pause()
        GameManager.run_active = false
        get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_boss_died(boss_id: String) -> void:
        if Spawner.I != null:
                Spawner.I.on_boss_died()
        if boss_id == "ancient_dragon":
                GameManager.end_run(true)
        else:
                if player != null and is_instance_valid(player):
                        player.heal(25.0)
                var origin: Vector2 = player.position if player != null and is_instance_valid(player) else Vector2(960, 960)
                for i in range(8):
                        if Spawner.I != null:
                                Spawner.I.drop_coin(origin + Vector2(randf_range(-70, 70), randf_range(-70, 70)))

func _hit_stop(duration: float) -> void:
        Engine.time_scale = 0.05
        await get_tree().create_timer(duration, true, false, true).timeout
        Engine.time_scale = 1.0
