extends Node
## SaveManager - persistent JSON save at user://save.json.
## Autoload name: SaveManager

const SAVE_PATH := "user://save.json"

var data: Dictionary = {}

func _ready() -> void:
	_default()
	load_file()

func _default() -> void:
	data = {
		"coins": 0,
		"unlocked_characters": ["knight"],
		"unlocked_maps": ["forest"],
		"selected_character": "knight",
		"selected_map": "forest",
		"shop": {"hp": 0, "damage": 0, "xp": 0, "luck": 0, "reroll": 0},
		"settings": {"music": 0.7, "sfx": 0.9, "language": "ar"},
		"stats": {"runs": 0, "wins": 0, "best_time": 0.0, "total_kills": 0},
	}

func load_file() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for key in parsed.keys():
			if typeof(parsed[key]) == TYPE_DICTIONARY and typeof(data.get(key)) == TYPE_DICTIONARY:
				for sub in parsed[key].keys():
					data[key][sub] = parsed[key][sub]
			else:
				data[key] = parsed[key]

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

# ---------- coins ----------
func get_coins() -> int:
	return int(data.get("coins", 0))

func add_coins(v: int) -> void:
	data["coins"] = get_coins() + v
	EventBus.coins_changed.emit(get_coins())
	save()

func spend_coins(v: int) -> bool:
	if get_coins() < v:
		return false
	data["coins"] = get_coins() - v
	EventBus.coins_changed.emit(get_coins())
	save()
	return true

# ---------- unlocks ----------
func is_character_unlocked(id: String) -> bool:
	return id == "knight" or (data.unlocked_characters as Array).has(id)

func unlock_character(id: String) -> void:
	if not is_character_unlocked(id):
		(data.unlocked_characters as Array).push_back(id)
	save()

func is_map_unlocked(id: String) -> bool:
	return id == "forest" or (data.unlocked_maps as Array).has(id)

func unlock_map(id: String) -> void:
	if not is_map_unlocked(id):
		(data.unlocked_maps as Array).push_back(id)
	save()

# ---------- shop ----------
func shop_level(id: String) -> int:
	return int(data.shop.get(id, 0))

func set_shop_level(id: String, level: int) -> void:
	data.shop[id] = level
	save()

# ---------- settings ----------
func get_setting(key: String, default: Variant) -> Variant:
	return data.settings.get(key, default)

func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save()

# ---------- stats ----------
func get_stat(key: String) -> Variant:
	return data.stats.get(key, 0)

func set_stat(key: String, value: Variant) -> void:
	data.stats[key] = value
	save()

func wipe() -> void:
	_default()
	save()
