extends Node
## GameManager - one run's state: hero, map, level, xp, owned abilities, stats.
## Autoload name: GameManager

var run_active: bool = false
var character: CharacterData
var map: MapData
var time_elapsed: float = 0.0
var kills: int = 0
var coins_this_run: int = 0
var level: int = 1
var xp: int = 0
var xp_next: int = 8
var abilities: Dictionary = {}       # ability id -> level
var rerolls_left: int = 2
var levels_pending: int = 0
var new_record: bool = false
var move_vector: Vector2 = Vector2.ZERO
var stats: Dictionary = {}
## Procedural map seed - a fresh world layout for every round.
var run_seed: int = 0

func _ready() -> void:
        pass

func start_run(char_id: String, map_id: String) -> void:
        character = DB.characters[char_id]
        map = DB.maps[map_id]
        run_active = true
        time_elapsed = 0.0
        kills = 0
        coins_this_run = 0
        level = 1
        xp = 0
        xp_next = _xp_needed(1)
        abilities = {}
        levels_pending = 0
        run_seed = hash("%d_%s_%d" % [Time.get_unix_time_from_system(), map_id, randi()])
        # Rerolls come from the *computed* stats (default 2 + shop upgrades),
        # not from the raw shop bonus alone - that used to read 0 at round start.
        recalc_stats()
        rerolls_left = int(stats.get("rerolls", 2.0))
        grant_ability(character.start_ability)
        EventBus.run_started.emit()
        EventBus.xp_changed.emit(level, xp, xp_next)
        EventBus.coins_changed.emit(SaveManager.get_coins())
        EventBus.kills_changed.emit(0)
        EventBus.rerolls_changed.emit(rerolls_left)

func end_run(victory: bool) -> void:
        if not run_active:
                return
        run_active = false
        new_record = time_elapsed > float(SaveManager.data.stats.get("best_time", 0.0)) and time_elapsed > 20.0
        var s: Dictionary = SaveManager.data.stats
        s["runs"] = int(s.get("runs", 0)) + 1
        if victory:
                s["wins"] = int(s.get("wins", 0)) + 1
        s["total_kills"] = int(s.get("total_kills", 0)) + kills
        if time_elapsed > float(s.get("best_time", 0.0)):
                s["best_time"] = time_elapsed
        SaveManager.save()
        EventBus.run_ended.emit(victory)

func add_time(delta: float) -> void:
        time_elapsed += delta
        EventBus.time_changed.emit(time_elapsed)

func add_kill() -> void:
        kills += 1
        EventBus.kills_changed.emit(kills)

func add_run_coin(v: int) -> void:
        SaveManager.add_coins(v)
        coins_this_run += v

# ---------- XP / levelling ----------

func add_xp(v: int) -> void:
        if not run_active:
                return
        xp += int(v as float * stats.get("xp_mult", 1.0))
        while xp >= xp_next:
                xp -= xp_next
                level += 1
                xp_next = _xp_needed(level)
                levels_pending += 1
                EventBus.level_up.emit(level)
        EventBus.xp_changed.emit(level, xp, xp_next)

func _xp_needed(lv: int) -> int:
        return int(4 + lv * 3.0 + pow(lv, 1.85))

# ---------- abilities ----------

func grant_ability(id: String) -> void:
        if not DB.abilities.has(id):
                return
        var a: AbilityData = DB.abilities[id]
        var new_level: int = abilities.get(id, 0) + 1
        abilities[id] = new_level
        recalc_stats()
        EventBus.ability_granted.emit(id, new_level)
        # Evolution must be checked for EVERY owned ability, not just the one
        # just granted: if the passive requirement arrives after the active
        # skill is already at max level, the pair still has to evolve.
        for aid in abilities.keys():
                if DB.abilities.has(aid):
                        _check_evolution(DB.abilities[aid])

func _check_evolution(a: AbilityData) -> void:
        if a.kind != "active" or a.evolve_to == "":
                return
        if abilities.get(a.id, 0) >= a.max_level and has_ability(a.evolve_req):
                abilities.erase(a.id)
                abilities[a.evolve_to] = 1
                recalc_stats()
                EventBus.evolution_occurred.emit(a.evolve_to)

func has_ability(id: String) -> bool:
        return abilities.has(id)

func ability_level(id: String) -> int:
        return abilities.get(id, 0)

func active_count() -> int:
        var n := 0
        for id in abilities.keys():
                if DB.abilities[id].kind == "active":
                        n += 1
        return n

func passive_count() -> int:
        var n := 0
        for id in abilities.keys():
                if DB.abilities[id].kind == "passive":
                        n += 1
        return n

func use_reroll() -> bool:
        if rerolls_left <= 0:
                return false
        rerolls_left -= 1
        EventBus.rerolls_changed.emit(rerolls_left)
        return true

# ---------- card pool ----------

func card_pool() -> Array:
        var pool: Array = []
        for id in DB.abilities.keys():
                var a: AbilityData = DB.abilities[id]
                if a.is_evolved:
                        continue
                var lvl: int = abilities.get(id, 0)
                if lvl == 0:
                        if a.kind == "active" and active_count() >= 6:
                                continue
                        if a.kind == "passive" and passive_count() >= 6:
                                continue
                        pool.append(a)
                elif lvl < a.max_level:
                        pool.append(a)
        return pool

func pick_cards(count: int) -> Array:
        var pool := card_pool()
        var picked: Array = []
        var luck: float = stats.get("luck", 0.0)
        # try to include at least one new ability when possible
        var newbies := pool.filter(func(a): return abilities.get(a.id, 0) == 0)
        if newbies.size() > 0 and randf() < 0.72:
                picked.append(_weighted_pick(newbies, luck))
                pool = pool.filter(func(a): return not (a in picked))
        while picked.size() < count and pool.size() > 0:
                var a := _weighted_pick(pool, luck)
                picked.append(a)
                pool = pool.filter(func(x): return x != a)
        return picked

func _weighted_pick(pool: Array, luck: float) -> AbilityData:
        var weights: Array = []
        for a in pool:
                var w := 1.0
                match a.rarity:
                        "rare":
                                w = 0.5
                        "epic":
                                w = 0.24
                        "legendary":
                                w = 0.09
                if a.rarity != "common":
                        w *= (1.0 + luck * 1.5)
                weights.append(w)
        var total := 0.0
        for w in weights:
                total += w
        var roll := randf() * total
        for i in range(weights.size()):
                roll -= weights[i]
                if roll <= 0.0:
                        return pool[i]
        return pool[pool.size() - 1]

# ---------- stats ----------

func _base_stat(key: String) -> float:
        # meta shop bonuses
        var v := 0.0
        for item in DB.shop_items:
                var lv := SaveManager.shop_level(item["id"])
                if lv > 0 and item["stat"].has(key):
                        v += float(item["stat"][key]) * lv
        return v

func recalc_stats() -> void:
        var s := {
                "damage_mult": 1.0, "cooldown_mult": 1.0, "speed": 90.0,
                "max_hp": 100.0, "regen": 0.0, "magnet": 42.0, "area_mult": 1.0,
                "luck": 0.0, "xp_mult": 1.0, "crit_chance": 0.05, "rerolls": 2.0,
        }
        # character base
        if character != null:
                s["speed"] = character.speed
                s["max_hp"] = character.hp
                for k in character.bonuses.keys():
                        s[k] = s.get(k, 0.0) + float(character.bonuses[k])
        # meta shop bonuses
        for k in ["damage_mult", "max_hp", "xp_mult", "luck", "rerolls"]:
                s[k] = s.get(k, 0.0) + _base_stat(k)
        # passive cards: value at level L = growth[k] * L
        var speed_bonus := 0.0
        var magnet_bonus := 0.0
        var area_bonus: float = s["area_mult"] - 1.0
        for id in abilities.keys():
                var a: AbilityData = DB.abilities[id]
                if a.kind != "passive":
                        continue
                var lv: int = abilities[id]
                for k in a.base.keys():
                        var per: float = float(a.growth.get(k, a.base[k]))
                        match k:
                                "damage_mult", "max_hp", "regen", "luck":
                                        s[k] = s.get(k, 0.0) + per * lv
                                "cooldown_mult":
                                        s[k] = clamp(s[k] + per * lv, 0.35, 1.0)
                                "speed_mult":
                                        speed_bonus += per * lv
                                "magnet_mult":
                                        magnet_bonus += per * lv
                                "area_mult":
                                        area_bonus += per * lv
                                _:
                                        s[k] = s.get(k, 0.0) + per * lv
        s["speed"] = s["speed"] * (1.0 + speed_bonus)
        s["magnet"] = s["magnet"] * (1.0 + magnet_bonus)
        s["area_mult"] = 1.0 + area_bonus
        s["crit_chance"] = clamp(0.05 + s["luck"] * 0.5, 0.05, 0.5)
        stats = s
        EventBus.stats_changed.emit()

func get_stat(key: String, fallback: Variant = null) -> Variant:
        if stats.has(key):
                return stats[key]
        return fallback
