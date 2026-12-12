extends Node
## GameManager autoload - run state machine + meta.

enum Mode { CAMPAIGN, SURVIVAL, DAILY }

var mode: int = Mode.CAMPAIGN
var run_active: bool = false
var char_id: String = "knight"
var world_idx: int = 0
var floor_idx: int = 0
var gold: int = 0
var run_seed: int = 0
var daily_modifier: String = ""
var move_vector: Vector2 = Vector2.ZERO
var run_gems: int = 0
var survival_wave: int = 0

func _ready() -> void:
	EventBus.sfx_requested.connect(func(_k): pass)

func lang() -> String:
	return DB.lang()

# ---------------- run lifecycle
func start_run(p_char: String, p_mode: int = Mode.CAMPAIGN) -> void:
	char_id = p_char
	mode = p_mode
	run_active = true
	gold = 25
	run_gems = 0
	survival_wave = 0
	world_idx = 0
	floor_idx = 0
	match p_mode:
		Mode.CAMPAIGN:
			run_seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
			daily_modifier = ""
		Mode.SURVIVAL:
			run_seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
			daily_modifier = ""
		Mode.DAILY:
			var d := Time.get_date_dict_from_system()
			run_seed = d["year"] * 10000 + d["month"] * 100 + d["day"]
			daily_modifier = daily_modifier_for(run_seed)

func end_run(victory: bool) -> void:
	if not run_active:
		return
	run_active = false
	var gems := run_gems
	if victory and mode == Mode.CAMPAIGN:
		gems += 30
		SaveManager.set_record("campaign_clears", SaveManager.record("campaign_clears") + 1)
	if mode == Mode.SURVIVAL:
		gems += 5 + survival_wave * 2
		SaveManager.set_record("survival_best", survival_wave)
	if mode == Mode.DAILY:
		SaveManager.data["records"]["daily_done"] = str(Time.get_date_dict_from_system())
		SaveManager.save()
	SaveManager.add_gems(gems)
	EventBus.run_ended.emit(victory, gems, gold)

func hero_level() -> int:
	return SaveManager.char_level(char_id)

func hero_data() -> Dictionary:
	return DB.char_by_id(char_id)

func max_hp() -> float:
	return ContentCharacters.max_hp(hero_data(), hero_level())

func hero_armor() -> float:
	return ContentCharacters.armor(hero_data(), hero_level())

func skill_cd() -> float:
	return ContentCharacters.skill_cd(hero_data(), hero_level())

# ---------------- currencies
func add_gold(v: int) -> void:
	gold = maxi(0, gold + v)
	EventBus.gold_changed.emit(gold)

func spend_gold(v: int) -> bool:
	if gold < v:
		return false
	add_gold(-v)
	return true

func add_run_gems(v: int) -> void:
	run_gems += v

# ---------------- progression
func world() -> Dictionary:
	return DB.worlds[mini(world_idx, DB.worlds.size() - 1)]

func advance_floor() -> bool:
	## Returns false when the whole campaign is done.
	floor_idx += 1
	if floor_idx >= int(world()["floors"]):
		world_idx += 1
		floor_idx = 0
		if world_idx >= DB.worlds.size():
			return false
	EventBus.minimap_dirty.emit()
	return true

func is_boss_floor() -> bool:
	## Last floor of each world is the boss floor.
	return floor_idx == int(world()["floors"]) - 1

func difficulty() -> float:
	return float(world()["difficulty"]) * (1.0 + 0.12 * floor_idx)

# ---------------- daily
func daily_modifier_for(seed_val: int) -> String:
	var mods := ["fast_enemies", "low_hp", "glass_cannon", "treasure_rush"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	return mods[rng.randi() % mods.size()]

func modifier_applies(mod: String) -> bool:
	return daily_modifier == mod and mode == Mode.DAILY

# ---------------- scene layer registry (set by game.gd)
var _bullet_layer: Node2D = null
var _enemy_layer: Node2D = null

func register_layers(bullets: Node2D, enemies: Node2D) -> void:
	_bullet_layer = bullets
	_enemy_layer = enemies

func bullet_layer() -> Node2D:
	return _bullet_layer

func enemy_layer() -> Node2D:
	return _enemy_layer
