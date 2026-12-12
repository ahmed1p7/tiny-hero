extends Node
## SaveManager autoload - persistent meta (gems, hero unlocks/levels, settings).
## New save file (v2 game): user://chaos_stone_save.json - old Tiny Hero save untouched.

const SAVE_PATH := "user://chaos_stone_save.json"

var data: Dictionary = {
	"gems": 0,
	"chars": {"knight": {"unlocked": true, "level": 1}},
	"settings": {"language": "ar", "music": true, "sfx": true, "quality": "high",
		"server_url": "", "player_name": "Player"},
	"records": {"survival_best": 0, "campaign_clears": 0, "daily_done": ""},
	"seen_version": "",
}

func _ready() -> void:
	load_save()

func load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_merge(parsed)
			f.close()

func _merge(parsed: Dictionary) -> void:
	for k in parsed.keys():
		if data.has(k) and data[k] is Dictionary and parsed[k] is Dictionary:
			_deep_merge(data[k], parsed[k])
		else:
			data[k] = parsed[k]

func _deep_merge(dst: Dictionary, src: Dictionary) -> void:
	for k in src.keys():
		if dst.has(k) and dst[k] is Dictionary and src[k] is Dictionary:
			_deep_merge(dst[k], src[k])
		else:
			dst[k] = src[k]

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

# ---------------- settings
func get_setting(key: String, fallback: Variant) -> Variant:
	return data["settings"].get(key, fallback)

func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()

# ---------------- meta
func gems() -> int:
	return int(data["gems"])

func add_gems(v: int) -> void:
	data["gems"] = maxi(0, gems() + v)
	save()

func spend_gems(v: int) -> bool:
	if gems() < v:
		return false
	add_gems(-v)
	return true

# ---------------- characters
func char_state(id: String) -> Dictionary:
	return data["chars"].get(id, {"unlocked": false, "level": 1})

func unlock_char(id: String, price: int) -> bool:
	var st := char_state(id)
	if st["unlocked"]:
		return true
	if spend_gems(price):
		data["chars"][id] = {"unlocked": true, "level": 1}
		save()
		return true
	return false

func char_level(id: String) -> int:
	return int(char_state(id)["level"])

func upgrade_char(id: String, cost: int) -> bool:
	var st := char_state(id)
	if not st["unlocked"] or int(st["level"]) >= 8:
		return false
	if spend_gems(cost):
		st["level"] = int(st["level"]) + 1
		data["chars"][id] = st
		save()
		return true
	return false

func upgrade_cost(level: int) -> int:
	return 60 + 40 * int(level)   # lvl1->2: 100 ... lvl7->8: 340

# ---------------- records
func record(key: String) -> int:
	return int(data["records"].get(key, 0))

func set_record(key: String, value: int) -> bool:
	if value > record(key):
		data["records"][key] = value
		save()
		return true
	return false

func player_name() -> String:
	return str(get_setting("player_name", "Player"))
