extends RefCounted
class_name FloorGen
## Dungeon floor graph generator (Soul Knight-style room grid).

## Result: {rooms: [room_dict], start: id, boss: id, grid: {id: Vector2i}}
## room_dict: {id, gx, gy, kind, doors: {dir: id}}

const DIRS := {"N": Vector2i(0, -1), "S": Vector2i(0, 1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}
const OPP := {"N": "S", "S": "N", "E": "W", "W": "E"}

static func generate(world: Dictionary, floor_idx: int, seed_v: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + floor_idx * 1000 + world["floors"] * 31
	var n_rooms: int = int(world["rooms_per_floor"][mini(floor_idx, world["floors"] - 1)])
	var rooms: Array = []
	var at := {}           # Vector2i -> id
	var start_id := "r0"
	rooms.append({"id": start_id, "gx": 3, "gy": 3, "kind": "start", "doors": {}})
	at[Vector2i(3, 3)] = start_id
	# random walk growing from random existing rooms
	var guards := 0
	while rooms.size() < n_rooms and guards < 400:
		guards += 1
		var base: Dictionary = rooms[rng.randi_range(0, rooms.size() - 1)]
		var dir_names := DIRS.keys()
		var dn: String = dir_names[rng.randi_range(0, dir_names.size() - 1)]
		var cell: Vector2i = Vector2i(base["gx"], base["gy"]) + DIRS[dn]
		if absi(cell.x - 3) > 2 or absi(cell.y - 3) > 2:
			continue
		if at.has(cell):
			continue
		# avoid 2x2 blocks for organic layout
		var neighbors := 0
		for d in DIRS.values():
			if at.has(cell + d):
				neighbors += 1
		if neighbors > 1 and rng.randf() < 0.7:
			continue
		var rid := "r%d" % rooms.size()
		rooms.append({"id": rid, "gx": cell.x, "gy": cell.y, "kind": "combat", "doors": {}})
		at[cell] = rid
	# doors FIRST (bidirectional) - farthest computation needs them
	for r in rooms:
		for d in DIRS.keys():
			var nb_cell: Vector2i = Vector2i(r["gx"], r["gy"]) + DIRS[d]
			if at.has(nb_cell):
				r["doors"][d] = at[nb_cell]
	# boss = farthest room from start (BFS)
	var boss_id := _farthest(rooms, start_id)
	_set_kind(rooms, boss_id, "boss")
	# treasure + shop on a combat room (not start, not boss)
	var combat: Array = rooms.filter(func(r): return r["kind"] == "combat")
	if combat.size() > 0:
		_set_kind(rooms, combat[rng.randi_range(0, combat.size() - 1)]["id"], "treasure")
	if combat.size() > 1 and int(world["floors"]) >= 1:
		_set_kind(rooms, combat[rng.randi_range(0, combat.size() - 1)]["id"], "shop")
	return {"rooms": rooms, "start": start_id, "boss": boss_id, "at": at}

static func _set_kind(rooms: Array, id: String, kind: String) -> void:
	for r in rooms:
		if r["id"] == id:
			r["kind"] = kind
			return

static func _farthest(rooms: Array, start_id: String) -> String:
	var adj := _adjacency(rooms)
	var dist := {start_id: 0}
	var queue := [start_id]
	while queue.size() > 0:
		var cur: String = queue.pop_front()
		for nb in adj.get(cur, []):
			if not dist.has(nb):
				dist[nb] = dist[cur] + 1
				queue.append(nb)
	var best := start_id
	for r in rooms:
		if r["id"] != start_id and int(dist.get(r["id"], -1)) > int(dist.get(best, 0)):
			best = r["id"]
	return best

static func _adjacency(rooms: Array) -> Dictionary:
	var out := {}
	for r in rooms:
		out[r["id"]] = r["doors"].values()
	return out
