extends Node2D
## World - battle scene root: TileMapLayer terrain (procedural, seeded per
## round), clustered decor + landmarks, YSort, player, spawner, HUD, dialogs,
## a full day/dusk/night cycle and per-map ambient life.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const CARD_SCRIPT := preload("res://scripts/ui/level_up.gd")
const PAUSE_SCRIPT := preload("res://scripts/ui/pause_menu.gd")
const RESULTS_SCRIPT := preload("res://scripts/ui/results.gd")
const HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/ui/joystick.gd")

const WORLD_CENTER := Vector2(MapGen.WORLD_SIZE, MapGen.WORLD_SIZE) * 0.5

var player: Node2D = null
var _modulate: CanvasModulate
var _overlay: CanvasLayer
var _cards_open: Node = null
var _results_open: bool = false
var _sway_mat: ShaderMaterial
var _ysort: Node2D
var _gen: MapGen
var _camera: Camera2D
var _vignette_mat: ShaderMaterial
var _night_factor: float = 0.0
var _low_quality: bool = false
var _fireflies: CPUParticles2D
var _butterflies: CPUParticles2D
var _beams: Array = []
var _fog: Array = []
var _aurora: Array = []
var _t: float = 0.0

func _ready() -> void:
        print("[T] world: ready")
        _low_quality = SaveManager.get_setting("quality", "high") == "low"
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
        _setup_ambient()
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
        _gen = MapGen.new()
        _gen.generate(GameManager.map, GameManager.run_seed)
        _build_tile_layers()

func _build_tile_layers() -> void:
        var atlas_path: String = TilesetBuilder.ATLAS_PATH % GameManager.map.id
        if not ResourceLoader.exists(atlas_path):
                # Fallback to the legacy baked ground texture.
                var ground := Sprite2D.new()
                ground.texture = SpriteDB.ground(GameManager.map.id)
                ground.centered = false
                ground.z_index = -10
                add_child(ground)
        else:
                var ground_layer := TileMapLayer.new()
                ground_layer.name = "Ground"
                ground_layer.tile_set = TilesetBuilder.build_ground(GameManager.map.id)
                ground_layer.z_index = -10
                add_child(ground_layer)
                for c in _gen.ground_cells.keys():
                        ground_layer.set_cell(c, 0, _gen.ground_cells[c])
                if GameManager.map.id == "desert" and not _low_quality:
                        var heat := ShaderMaterial.new()
                        heat.shader = load("res://shaders/heat_wave.gdshader")
                        ground_layer.material = heat
                var water_layer := TileMapLayer.new()
                water_layer.name = "Water"
                water_layer.tile_set = TilesetBuilder.build_water(GameManager.map.id)
                water_layer.z_index = -9
                add_child(water_layer)
                for c in _gen.water_cells.keys():
                        water_layer.set_cell(c, 0, _gen.water_cells[c])
                if not _low_quality:
                        var shimmer := ShaderMaterial.new()
                        shimmer.shader = load("res://shaders/water_shimmer.gdshader")
                        water_layer.material = shimmer
        _modulate = CanvasModulate.new()
        _modulate.color = GameManager.map.tint
        add_child(_modulate)
        _ysort = Node2D.new()
        _ysort.name = "YSort"
        _ysort.y_sort_enabled = true
        add_child(_ysort)
        _place_decor()

func _place_decor() -> void:
        print("[T] world: decor count %d" % _gen.decor.size())
        var shadow_tex: Texture2D = SpriteDB.texture("vfx_shadow")
        for d in _gen.decor:
                var tex: Texture2D = SpriteDB.decor(d["tex"])
                if tex == null:
                        continue
                var s := Sprite2D.new()
                s.texture = tex
                s.position = d["pos"]
                s.scale = Vector2.ONE * d["scale"]
                # anchor the feet on the point so Y-sorting feels right
                s.offset = Vector2(0, tex.get_height() * 0.5 - 2.0)
                if d["sway"]:
                        s.material = _sway_mat
                if d["shadow"] > 0.0 and shadow_tex != null:
                        var sh := Sprite2D.new()
                        sh.texture = shadow_tex
                        sh.position = Vector2(0, -2.0)
                        sh.scale = Vector2(tex.get_width() / 16.0 * d["shadow"] * 0.28, tex.get_height() / 40.0 * 0.9)
                        s.add_child(sh)
                _ysort.add_child(s)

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
        _ysort.add_child(player)
        player.position = WORLD_CENTER
        Player.BOUNDS = Rect2(80, 80, MapGen.WORLD_SIZE - 160, MapGen.WORLD_SIZE - 160)
        CameraRig.WORLD_RECT = Rect2(0, 0, MapGen.WORLD_SIZE, MapGen.WORLD_SIZE)
        var spawner := Spawner.new()
        spawner.name = "Spawner"
        add_child(spawner)
        var cam := CameraRig.new()
        cam.name = "CameraRig"
        add_child(cam)
        cam.position = player.position
        _camera = cam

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
        _vignette_mat = vign.material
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

# ---------- ambient life ----------

func _setup_ambient() -> void:
        match GameManager.map.id:
                "forest":
                        _butterflies = _camera_particles(10, Color("#f7e26b"), 14.0, 5.0, Vector2(0, 3), Vector2(0, -1), "vfx_spark", 0.55)
                        _fireflies = _camera_particles(12, Color("#d9f7a0"), 4.0, 5.0, Vector2(0, 1), Vector2(0, -1), "vfx_spark", 0.4)
                        _fireflies.emitting = false
                        if not _low_quality:
                                _add_fog(3)
                                _add_sun_beams(4)
                "desert":
                        _camera_particles(22, Color("#e8d19a"), 34.0, 4.0, Vector2(2, 0), Vector2(1, 0), "vfx_spark", 0.5)
                "ice":
                        _camera_particles(40, Color.WHITE, 26.0, 6.0, Vector2(0, 6), Vector2(0, 1), "vfx_spark", 0.7)
                        if not _low_quality:
                                _add_aurora(2)

## Particles that live in camera space so they always surround the player.
func _camera_particles(amount: int, color: Color, vel: float, life: float, grav: Vector2, dir: Vector2, tex_name: String, scale: float) -> CPUParticles2D:
        var p := CPUParticles2D.new()
        p.local_coords = true
        p.amount = amount if not _low_quality else maxi(2, amount / 3)
        p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
        p.emission_rect_extents = Vector2(240, 400)
        p.one_shot = false
        p.explosiveness = 0.0
        p.direction = dir
        p.spread = 180.0
        p.gravity = grav
        p.initial_velocity_min = maxf(2.0, vel * 0.25)
        p.initial_velocity_max = maxf(6.0, vel)
        p.scale_amount_min = scale * 0.6
        p.scale_amount_max = scale * 1.4
        p.lifetime = maxf(2.0, life)
        p.lifetime_randomness = 0.4
        p.self_modulate = color
        var tex: Texture2D = SpriteDB.texture(tex_name)
        if tex != null:
                p.texture = tex
        _camera.add_child(p)
        return p

func _add_fog(count: int) -> void:
        for i in range(count):
                var f := Sprite2D.new()
                f.texture = SpriteDB.texture("light_gradient")
                f.modulate = Color(0.9, 0.92, 1.0, 0.045)
                f.scale = Vector2(9.0, 7.0) * randf_range(0.8, 1.3)
                f.z_index = -4
                f.position = Vector2(randf_range(-500, 500), randf_range(-500, 500))
                add_child(f)
                _fog.append({"node": f, "dir": Vector2(randf_range(-6, 6), randf_range(-3, 3))})

func _add_sun_beams(count: int) -> void:
        var trees: Array = _gen.decor.filter(func(d): return String(d["tex"]) == "prop_tree" or String(d["tex"]) == "prop_tree2")
        for i in range(mini(count, trees.size())):
                var t: Dictionary = trees[_rng_pick(trees, i)]
                var b := Sprite2D.new()
                b.texture = SpriteDB.texture("light_gradient")
                b.modulate = Color(1.0, 0.95, 0.8, 0.10)
                b.scale = Vector2(3.2, 4.6)
                b.rotation = 0.42
                b.z_index = 20
                b.position = t["pos"] + Vector2(-24, -60)
                add_child(b)
                _beams.append(b)

func _rng_pick(arr: Array, i: int) -> int:
        # spread picks across the list without adjacent repeats
        return (i * 7 + 3) % maxi(1, arr.size())

func _add_aurora(count: int) -> void:
        for i in range(count):
                var a := Sprite2D.new()
                a.texture = SpriteDB.texture("light_gradient")
                a.modulate = Color(0.45, 0.9, 0.75, 0.0)
                a.scale = Vector2(5.5, 2.6)
                a.position = Vector2(-160 + i * 320, -210)
                var mat := CanvasItemMaterial.new()
                mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
                a.material = mat
                _camera.add_child(a)
                _aurora.append(a)

# ---------- day / night ----------

func _process(delta: float) -> void:
        _t += delta
        if GameManager.run_active:
                GameManager.add_time(delta)
                var t: float = GameManager.time_elapsed
                _modulate.color = _day_color(t)
                _night_factor = _night_amount(t)
                if _vignette_mat != null:
                        _vignette_mat.set_shader_parameter("tint_color", Color(0.07, 0.04, 0.14, 0.5 + _night_factor * 0.16))
                if player != null and is_instance_valid(player):
                        player.night_light = _night_factor
                _update_ambient(delta)

func _day_color(t: float) -> Color:
        var keys := [0.0, 130.0, 250.0, 340.0, 460.0, 600.0]
        var cols := [
                GameManager.map.tint,
                GameManager.map.tint * Color(0.99, 0.97, 0.93),
                GameManager.map.dusk_tint,
                GameManager.map.night_tint,
                GameManager.map.night_tint,
                GameManager.map.night_tint.lerp(GameManager.map.dusk_tint, 0.2),
        ]
        for i in range(keys.size() - 1):
                if t >= keys[i] and t <= keys[i + 1]:
                        var k: float = (t - keys[i]) / maxf(0.001, keys[i + 1] - keys[i])
                        return cols[i].lerp(cols[i + 1], k)
        return cols[cols.size() - 1]

func _night_amount(t: float) -> float:
        if t < 230.0:
                return 0.0
        return clampf((t - 230.0) / 110.0, 0.0, 1.0)

func _update_ambient(delta: float) -> void:
        if _fireflies != null:
                _fireflies.emitting = _night_factor > 0.55
        if _butterflies != null:
                _butterflies.emitting = _night_factor < 0.4
        for f in _fog:
                var node: Sprite2D = f["node"]
                node.position += f["dir"] * delta
                node.position = node.position.clamp(Vector2(-600, -600), Vector2(MapGen.WORLD_SIZE + 600, MapGen.WORLD_SIZE + 600))
        for b in _beams:
                b.modulate.a = lerp(0.10, 0.02, _night_factor)
        for a in _aurora:
                a.modulate.a = _night_factor * (0.16 + 0.05 * sin(_t * 0.7))
                a.position.x = sin(_t * (0.11 + 0.02 * a.position.y)) * 40.0 + (-160.0 + 320.0 * float(_aurora.find(a)))

# ---------- flow ----------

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
                var origin: Vector2 = player.position if player != null and is_instance_valid(player) else WORLD_CENTER
                for i in range(8):
                        if Spawner.I != null:
                                Spawner.I.drop_coin(origin + Vector2(randf_range(-70, 70), randf_range(-70, 70)))

func _hit_stop(duration: float) -> void:
        Engine.time_scale = 0.05
        await get_tree().create_timer(duration, true, false, true).timeout
        Engine.time_scale = 1.0
