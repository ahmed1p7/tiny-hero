extends RefCounted
class_name ContentWorlds
## 3 worlds, each: 2 dungeon floors (last room = boss in floor 2... boss floor separate).
## Structure: world -> floors[ {rooms, is_boss} ]

static func build() -> Array:
	return [
		{  # world 1: forest & snow
			"id": "forest", "name_key": "w1", "tileset": "forest", "music": "world_forest",
			"floors": 2, "rooms_per_floor": [4, 3], "difficulty": 1.0, "boss": "mandragora",
		},
		{  # world 2: castles & caverns
			"id": "castle", "name_key": "w2", "tileset": "castle", "music": "world_castle",
			"floors": 2, "rooms_per_floor": [5, 3], "difficulty": 1.5, "boss": "skeleton_king",
		},
		{  # world 3: tech & chaos
			"id": "tech", "name_key": "w3", "tileset": "tech", "music": "world_tech",
			"floors": 2, "rooms_per_floor": [5, 3], "difficulty": 2.1, "boss": "varkolyn_leader",
		},
	]
