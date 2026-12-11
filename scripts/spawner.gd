class_name Spawner
extends Node
## Wave director: difficulty curve, spawn ring, separation grid, events, elites, bosses.

static var I: Spawner = null

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/boss.tscn")
const MAX_ENEMIES: int = 300

var active: Array = []
var _grid: Dictionary = {}
var _frame: int = 0
var _next_spawn: float = 0.5
var _next_event: float = 70.0
var _event_flip: int = 0
var _next_elite: float = 75.0
var _bosses_done: int = 0
var _boss_alive: Node2D = null
var _ysort: Node2D = null
var _pickups_layer: Node2D = null

func _ready() -> void:
        I = self
        _ysort = get_parent().get_node_or_null("YSort")
        _pickups_layer = get_parent().get_node_or_null("Pickups")

func _exit_tree() -> void:
        if I == self:
                I = null

func active_count() -> int:
        return active.size()

func _physics_process(delta: float) -> void:
        if not GameManager.run_active:
                return
        var t: float = GameManager.time_elapsed
        _frame += 1
        if _frame % 2 == 0:
                _separate()
        _tick_spawns(t)
        _tick_bosses(t)

func hp_mult() -> float:
        return (1.0 + GameManager.time_elapsed / 60.0 * 0.07) * GameManager.map.hp_mult

func speed_mult() -> float:
        return GameManager.map.speed_mult * (1.0 + clampf(GameManager.time_elapsed / 600.0, 0.0, 1.0) * 0.15)

# ---------- spawning ----------

func _tick_spawns(t: float) -> void:
        var alive_target: int = int(minf(MAX_ENEMIES - 4, 8.0 + t * 0.5))
        var interval: float = maxf(0.22, 1.1 - t * 0.0013)
        if _boss_alive != null and is_instance_valid(_boss_alive):
                interval *= 2.2
        if active.size() < alive_target and t >= _next_spawn:
                _next_spawn = t + interval
                _spawn_ring(1, false)
        if t >= _next_event:
                _next_event = t + 55.0
                _run_event(t)
        if t >= _next_elite:
                _next_elite = t + 45.0
                _spawn_ring(1, true)

func _pick_enemy(t: float) -> EnemyData:
        var pool: Array = []
        for e in GameManager.map.enemies:
                var d: EnemyData = DB.enemies[e["id"]]
                if d.unlock_time <= t:
                        pool.append(d)
        if pool.is_empty():
                return DB.enemies["slime"]
        var total := 0.0
        for d in pool:
                total += d.weight
        var roll := randf() * total
        for d in pool:
                roll -= d.weight
                if roll <= 0.0:
                        return d
        return pool[pool.size() - 1]

func _spawn_ring(count: int, elite: bool) -> void:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        for i in range(count):
                var d: EnemyData = _pick_enemy(GameManager.time_elapsed)
                var angle := randf() * TAU
                var pos: Vector2 = player.position + Vector2(cos(angle), sin(angle)) * 420.0
                pos = pos.clamp(Player.BOUNDS.position, Player.BOUNDS.end)
                spawn_enemy(d, pos, elite)

func _acquire_enemy() -> Node2D:
        return Pools.acquire("enemy", _ysort, func(): return ENEMY_SCENE.instantiate())

func spawn_enemy(d: EnemyData, pos: Vector2, elite: bool) -> void:
        if active.size() >= MAX_ENEMIES:
                return
        var e := _acquire_enemy() as Node2D
        e.setup(d, elite, pos, hp_mult(), speed_mult())
        active.append(e)

func spawn_minion(id: String, pos: Vector2) -> void:
        if active.size() >= MAX_ENEMIES:
                return
        if not DB.enemies.has(id):
                return
        var e := _acquire_enemy() as Node2D
        e.setup(DB.enemies[id], false, pos, hp_mult() * 0.5, speed_mult())
        active.append(e)

func notify_dead(e: Node2D) -> void:
        active.erase(e)

# ---------- events ----------

func _run_event(t: float) -> void:
        _event_flip += 1
        if _event_flip % 2 == 1:
                _event_bat_swarm(t)
        else:
                _event_ring_surround()

func _event_bat_swarm(_t: float) -> void:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        var side: float = -1.0 if randf() < 0.5 else 1.0
        var d: EnemyData = DB.enemies["bat"]
        if d.unlock_time > GameManager.time_elapsed:
                d = DB.enemies["slime"]
        for i in range(22):
                var pos := Vector2(player.position.x + side * (400.0 + randf() * 60.0),
                                player.position.y - 200.0 + i * 18.0)
                pos = pos.clamp(Player.BOUNDS.position, Player.BOUNDS.end)
                var e := _acquire_enemy() as Node2D
                e.setup(d, false, pos, hp_mult() * 0.6, speed_mult())
                active.append(e)

func _event_ring_surround() -> void:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        var d: EnemyData = _pick_enemy(GameManager.time_elapsed)
        for i in range(20):
                var angle: float = TAU * i / 20.0
                var pos: Vector2 = player.position + Vector2(cos(angle), sin(angle)) * 230.0
                pos = pos.clamp(Player.BOUNDS.position, Player.BOUNDS.end)
                var e := _acquire_enemy() as Node2D
                e.setup(d, false, pos, hp_mult() * 0.7, speed_mult())
                active.append(e)

# ---------- bosses ----------

func _tick_bosses(t: float) -> void:
        if _boss_alive != null and is_instance_valid(_boss_alive):
                return
        var times := [150.0, 300.0, 450.0]
        if _bosses_done == 3 and t >= 600.0:
                _spawn_boss("ancient_dragon")
                _bosses_done = 4
        elif _bosses_done < 3 and t >= times[_bosses_done]:
                _spawn_boss(GameManager.map.boss_id)
                _bosses_done += 1

func _spawn_boss(boss_id: String) -> void:
        var player := get_tree().get_first_node_in_group("player") as Node2D
        if player == null:
                return
        var b := BOSS_SCENE.instantiate() as Node2D
        _ysort.add_child(b)
        var pos: Vector2 = player.position + Vector2(0, -200.0)
        b.setup(DB.enemies[boss_id], pos, 1.0)
        _boss_alive = b

func on_boss_died() -> void:
        _boss_alive = null

# ---------- drops ----------

func drop_gem(pos: Vector2, value: int) -> void:
        Pickup.spawn(_pickups_layer, "gem", pos, value)

func drop_coin(pos: Vector2) -> void:
        Pickup.spawn(_pickups_layer, "coin", pos, 1)

func drop_chest(pos: Vector2) -> void:
        Pickup.spawn(_pickups_layer, "chest", pos, 0)

# ---------- separation grid ----------

func _separate() -> void:
        _grid.clear()
        for e in active:
                if not e.active or e.data.behavior == "ghost":
                        continue
                var k := Vector2(int(e.position.x / 48), int(e.position.y / 48))
                if not _grid.has(k):
                        _grid[k] = []
                (_grid[k] as Array).append(e)
        for e in active:
                if not e.active or e.data.behavior == "ghost":
                        continue
                var cx := int(e.position.x / 48)
                var cy := int(e.position.y / 48)
                for ox in range(-1, 2):
                        for oy in range(-1, 2):
                                var arr: Array = _grid.get(Vector2(cx + ox, cy + oy), [])
                                for o in arr:
                                        if o == e:
                                                continue
                                        var d: Vector2 = e.position - o.position
                                        var l: float = d.length()
                                        if l < 15.0 and l > 0.01:
                                                e.position += (d / l) * (15.0 - l) * 0.4
