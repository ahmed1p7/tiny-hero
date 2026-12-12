extends Node2D
## One dungeon room: baked floor/wall texture, doors, enemies, chest/shop props.
## Local origin = room center. Interior 11x11 tiles (32px), walls ring -> 13x13 total.

signal cleared()
signal door_used(dir: String)
signal interact_used(kind: String, pos: Vector2)

const TILE := 32
const HALF := 13 * TILE / 2            # 208
const INNER := 11 * TILE / 2           # 176

var room_data: Dictionary = {}          # {id, gx, gy, kind, doors, visited, cleared}
var world: Dictionary = {}
var world_idx: int = 0
var difficulty := 1.0
var walkable_rect := Rect2(-INNER + 10, -INNER + 10, INNER * 2 - 20, INNER * 2 - 20)
var locked := false
var enemies_spawned := 0
var max_enemies := 6
var enemies_alive := 0
var spawn_points: Array = []
var rng := RandomNumberGenerator.new()
var _door_bodies := {}                  # dir -> StaticBody2D (locked bars)
var _door_zones := {}                   # dir -> Area2D
var _door_visuals := {}                 # dir -> Sprite2D (closed slab, shown while locked)
var _interactables: Array = []
var _chest_open := false

func build(p_room: Dictionary, p_world: Dictionary, p_world_idx: int, p_difficulty: float) -> void:
	room_data = p_room
	world = p_world
	world_idx = p_world_idx
	difficulty = p_difficulty
	add_to_group("current_room")
	rng.seed = hash(str(p_room["id"]) + str(GameManager.run_seed))
	_baked_room_visual()
	_build_doors()
	_build_props()
	EventBus.minimap_dirty.emit()

# ---------------------------------------------------------------- visuals
func _baked_room_visual() -> void:
	var atlas := SpriteDB.texture("tileset_%s" % str(world["tileset"]))
	var px := Image.create(HALF * 2, HALF * 2, false, Image.FORMAT_RGBA8)
	var at_img := atlas.get_image() if atlas != null else null
	if at_img == null:
		push_warning("room: missing tileset texture, using flat fallback")
		at_img = Image.create(TILE, TILE * 8, false, Image.FORMAT_RGBA8)
		at_img.fill(Color(0.2, 0.18, 0.26))
	# walls first (backdrop behind everything is wall color)
	px.fill(Color(0.08, 0.07, 0.11))
	# floor 11x11 with random variants; accent tiles (row 7) along the inner edge
	for ty in range(11):
		for tx in range(11):
			var v := rng.randi_range(0, 7)
			if tx == 0 or tx == 10 or ty == 0 or ty == 10:
				v = 7                       # darker border tiles frame the room
			var src := Rect2i(v * TILE, 0, TILE, TILE)
			var dst := Vector2i((tx - 5) * TILE + HALF, (ty - 5) * TILE + HALF)
			px.blit_rect(at_img.get_region(src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)), dst)
	# corner accents from the atlas accent row (floor variant row is 0-1 only)
	for c in [[Vector2i(0, 0), 0], [Vector2i(10, 0), 1], [Vector2i(0, 10), 2], [Vector2i(10, 10), 3]]:
		px.blit_rect(at_img.get_region(Rect2i(c[1] * TILE, TILE * 7, TILE, TILE)),
			Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
			Vector2i((c[0].x - 5) * TILE + HALF, (c[0].y - 5) * TILE + HALF))
	# wall ring: top caps on the outer band, front faces on the inner band,
	# so every side reads as a solid 1-tile wall exactly like the N side did.
	for i in range(13):
		var wall_src := Rect2i(rng.randi_range(0, 3) * TILE, TILE * 2, TILE, TILE)
		var wall_top_src := Rect2i(rng.randi_range(0, 3) * TILE, TILE * 3, TILE, TILE)
		# N (top cap above the image top is clipped away harmlessly)
		px.blit_rect(at_img.get_region(wall_top_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
			Vector2i((i - 6) * TILE + HALF, -TILE))
		px.blit_rect(at_img.get_region(wall_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
			Vector2i((i - 6) * TILE + HALF, 0))
		# S
		px.blit_rect(at_img.get_region(wall_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
			Vector2i((i - 6) * TILE + HALF, HALF + INNER))
		px.blit_rect(at_img.get_region(wall_top_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
			Vector2i((i - 6) * TILE + HALF, HALF + INNER + TILE))
		# W / E columns (skip corners, already covered by the N/S rows)
		if i > 0 and i < 12:
			px.blit_rect(at_img.get_region(wall_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
				Vector2i(0, (i - 6) * TILE + HALF))
			px.blit_rect(at_img.get_region(wall_src), Rect2i(Vector2i.ZERO, Vector2i(TILE, TILE)),
				Vector2i(HALF + INNER, (i - 6) * TILE + HALF))
	var spr := Sprite2D.new()
	var tex := ImageTexture.create_from_image(px)
	spr.texture = tex
	spr.z_index = -5
	add_child(spr)
	# decor sprites inside room (props from atlas rows 5-6)
	for i in range(rng.randi_range(3, 6)):
		var prop_idx := rng.randi_range(0, 7)
		var prop := Sprite2D.new()
		prop.texture = _atlas_tile(atlas, prop_idx, 5 + (prop_idx % 2))
		var p := Vector2(rng.randf_range(-INNER + 40, INNER - 40), rng.randf_range(-INNER + 40, INNER - 40))
		if p.distance_to(Vector2.ZERO) < 70:
			p += Vector2(80, 80)
		prop.position = p
		prop.z_index = 1
		prop.scale = Vector2(2, 2)
		add_child(prop)
	# torches near top wall + subtle lights
	for tx in range(2):
		var torch := Sprite2D.new()
		torch.texture = _atlas_tile(atlas, 0, 5)
		torch.position = Vector2(-70 + tx * 140, -INNER + 26)
		torch.z_index = 2
		torch.scale = Vector2(2, 2)
		add_child(torch)
		if SaveManager.get_setting("quality", "high") == "high":
			var light := PointLight2D.new()
			light.texture = _glow_tex()
			light.position = torch.position + Vector2(0, -6)
			light.energy = 0.9
			light.color = Color(1.0, 0.8, 0.55)
			light.texture_scale = 1.6
			add_child(light)
	# dark atmosphere
	var modulate_rect := ColorRect.new()
	modulate_rect.color = Color(0.03, 0.02, 0.06, 0.22)
	modulate_rect.size = Vector2(HALF * 2, HALF * 2)
	modulate_rect.position = Vector2(-HALF, -HALF)
	modulate_rect.z_index = 80
	modulate_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modulate_rect)
	# vignette
	var vg := Sprite2D.new()
	vg.texture = SpriteDB.fx_row2(2)
	vg.scale = Vector2(30, 30)
	vg.modulate = Color(0, 0, 0, 0)
	add_child(vg)

func _atlas_tile(atlas: Texture2D, col: int, row: int) -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(col * TILE, row * TILE, TILE, TILE)
	return at

func _glow_tex() -> Texture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 128
	gt.height = 128
	return gt

# ---------------------------------------------------------------- doors & walls
func _build_doors() -> void:
	# wall collision: 4 solid sides, each split into two segments leaving a
	# 64px center gap where the door passage is.
	var wall_body := StaticBody2D.new()
	wall_body.collision_layer = 2
	var sides := {"N": Vector2(0, -HALF + TILE / 2), "S": Vector2(0, HALF - TILE / 2),
		"W": Vector2(-HALF + TILE / 2, 0), "E": Vector2(HALF - TILE / 2, 0)}
	for d in sides.keys():
		var vertical: bool = (d == "N" or d == "S")
		var seg_w := (HALF * 2 - 64.0) / 2.0
		for sgn in [-1.0, 1.0]:
			var cs := CollisionShape2D.new()
			var rs := RectangleShape2D.new()
			rs.size = Vector2(seg_w, TILE) if vertical else Vector2(TILE, seg_w)
			cs.shape = rs
			var off: float = (64.0 / 2.0 + seg_w / 2.0) * sgn
			cs.position = sides[d] + (Vector2(off, 0) if vertical else Vector2(0, off))
			wall_body.add_child(cs)
	add_child(wall_body)
	# door visuals + zones per connection (open passage art, frame on both sides)
	var atlas := SpriteDB.texture("tileset_%s" % str(world["tileset"]))
	for d in room_data["doors"].keys():
		var positions := {"N": Vector2(0, -HALF + TILE), "S": Vector2(0, HALF - TILE),
			"E": Vector2(HALF - TILE, 0), "W": Vector2(-HALF + TILE, 0)}
		var door := Node2D.new()
		door.position = positions[d]
		door.z_index = 3
		var open_spr := Sprite2D.new()
		open_spr.texture = _atlas_tile(atlas, 1, 4)     # dark open passage
		door.add_child(open_spr)
		for fsgn in [-1.0, 1.0]:
			var fr := Sprite2D.new()
			fr.texture = _atlas_tile(atlas, 2, 4)       # door frame post
			fr.position = Vector2(fsgn * 30, 0) if (d == "N" or d == "S") else Vector2(0, fsgn * 30)
			door.add_child(fr)
		var closed := Sprite2D.new()
		closed.texture = _atlas_tile(atlas, 0, 4)       # closed slab (shown while locked)
		closed.visible = false
		door.add_child(closed)
		add_child(door)
		_door_visuals[d] = closed
		var zone := Area2D.new()
		zone.position = positions[d]
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(56, 46) if (d == "N" or d == "S") else Vector2(46, 56)
		cs.shape = r
		zone.add_child(cs)
		zone.body_entered.connect(func(body): _on_door_zone(d, body))
		add_child(zone)
		_door_zones[d] = zone
	# lock bars (visible when locked)
	for d in room_data["doors"].keys():
		var bar := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(64, TILE) if (d == "N" or d == "S") else Vector2(TILE, 64)
		cs.shape = r
		bar.add_child(cs)
		bar.position = {"N": Vector2(0, -HALF + TILE), "S": Vector2(0, HALF - TILE),
			"E": Vector2(HALF - TILE, 0), "W": Vector2(-HALF + TILE, 0)}[d]
		bar.visible = false
		add_child(bar)
		_door_bodies[d] = bar

var _door_cooldown := {}                  # dir -> frame id (re-trigger guard)

func _on_door_zone(d: String, body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if body is CharacterBody2D and (body.get("downed") or body.get("dead")):
		return
	# NOTE: do NOT bail out when the room is locked -- game.gd._use_door() is the
	# one that shows the "kill all enemies" toast / plays the locked sfx.
	# Silently returning here was the reason walking into a door "did nothing".
	if _door_cooldown.get(d, -1) == Engine.get_physics_frames():
		return
	_door_cooldown[d] = Engine.get_physics_frames()
	# Deferred: body_entered runs inside the physics flush, and the
	# room rebuild in game.gd._use_door() cannot touch Area2D nodes while
	# queries are still being flushed ("Can't change this state while flushing
	# queries" error spam on every door touch).
	door_used.emit.call_deferred(d)

# ---------------------------------------------------------------- props
func _build_props() -> void:
	match str(room_data["kind"]):
		"treasure":
			_spawn_chest()
		"shop":
			_spawn_shop()
		"start":
			pass
		"boss":
			pass
		_:
			pass

func _spawn_chest() -> void:
	var chest := Node2D.new()
	var body := Sprite2D.new()
	# draw chest from fx crate? use decor barrel tinted gold
	body.texture = _atlas_tile(SpriteDB.texture("tileset_%s" % str(world["tileset"])), 1, 5)
	body.scale = Vector2(1.6, 1.6)
	body.modulate = Color(1.3, 1.05, 0.6)
	chest.position = Vector2(0, -30)
	chest.z_index = 5
	chest.add_child(body)
	var zone := Area2D.new()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(50, 50)
	cs.shape = r
	zone.add_child(cs)
	zone.body_entered.connect(func(b):
		if b.is_in_group("player") and not _chest_open and Net.is_host():
			_chest_open = true
			interact_used.emit("chest", chest.position))
	chest.add_child(zone)
	add_child(chest)
	_interactables.append(chest)

func _spawn_shop() -> void:
	# 3 weapon pedestals + healing fountain
	for i in range(3):
		var offer := _shop_offer(i)
		var ped := Node2D.new()
		ped.position = Vector2(-80 + i * 80, -40)
		ped.z_index = 5
		var w := Sprite2D.new()
		w.texture = SpriteDB.weapon_tex(int(offer["fx"]))
		w.modulate = ContentWeapons.RARITY_COLORS()[int(offer["rarity"])]
		w.scale = Vector2(1.5, 1.5)
		ped.add_child(w)
		var lbl := Label.new()
		lbl.text = "%d G" % offer["price"]
		lbl.position = Vector2(-16, 14)
		lbl.add_theme_font_size_override("font_size", 9)
		ped.add_child(lbl)
		var zone := Area2D.new()
		var cs := CollisionShape2D.new()
		var rr := RectangleShape2D.new()
		rr.size = Vector2(46, 40)
		cs.shape = rr
		zone.add_child(cs)
		var offer_copy := offer
		zone.body_entered.connect(func(b):
			if b.is_in_group("player") and Net.is_host():
				interact_used.emit("shop:" + JSON.stringify(offer_copy), ped.position))
		ped.add_child(zone)
		add_child(ped)
		_interactables.append(ped)
	# fountain
	var f := Node2D.new()
	f.position = Vector2(0, 80)
	f.z_index = 5
	var fs := Sprite2D.new()
	fs.texture = _atlas_tile(SpriteDB.texture("tileset_%s" % str(world["tileset"])), 4, 6)
	fs.scale = Vector2(1.6, 1.6)
	fs.modulate = Color(0.8, 1.0, 1.3)
	f.add_child(fs)
	var fz := Area2D.new()
	var fcs := CollisionShape2D.new()
	var fr := RectangleShape2D.new()
	fr.size = Vector2(50, 50)
	fcs.shape = fr
	fz.add_child(fcs)
	fz.body_entered.connect(func(b):
		if b.is_in_group("player") and Net.is_host():
			interact_used.emit("fountain", f.position))
	f.add_child(fz)
	add_child(f)
	_interactables.append(f)

func _shop_offer(i: int) -> Dictionary:
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = hash(str(room_data["id"]) + str(i) + str(GameManager.run_seed))
	var pool := ContentWeapons.build()
	var w: Dictionary = pool[rng2.randi_range(0, pool.size() - 1)]
	var rarity := 0
	var roll := rng2.randf()
	if roll > 0.94: rarity = 3
	elif roll > 0.8: rarity = 2
	elif roll > 0.5: rarity = 1
	var scaled := ContentWeapons.scaled(w, rarity)
	scaled["price"] = 18 + 22 * rarity + int(10 * difficulty)
	return scaled

# ---------------------------------------------------------------- combat
func populate(is_boss: bool) -> void:
	## Called by game.gd on room enter (host only decides; clients mirror via net).
	max_enemies = 4 + int(difficulty) * 2 + Net.player_count()
	max_enemies = mini(max_enemies, 10)
	spawn_points = []
	for i in range(30):
		var p := Vector2(rng.randf_range(-INNER + 50, INNER - 50), rng.randf_range(-INNER + 50, INNER - 50))
		if p.distance_to(Vector2.ZERO) > 80:
			spawn_points.append(p)
	match str(room_data["kind"]):
		"start":
			locked = false
			room_data["cleared"] = true
		"combat":
			locked = true
			_spawn_wave()
		"treasure", "shop":
			locked = false
			room_data["cleared"] = true
		"boss":
			locked = true
			_spawn_boss()
	EventBus.minimap_dirty.emit()
	_apply_door_locks()

## Bars and closed slabs appear on every door while the room is locked and
## vanish once it opens, so the exit state is readable at a glance.
func _apply_door_locks() -> void:
	for d in _door_bodies.keys():
		var bar: Node2D = _door_bodies[d]
		if is_instance_valid(bar):
			bar.visible = locked
		var slab: Node2D = _door_visuals.get(d)
		if slab != null and is_instance_valid(slab):
			slab.visible = locked

func _spawn_wave() -> void:
	var pool: Array = DB.enemies.filter(func(e): return int(e["world"]) == world_idx)
	var n := 3 + int(difficulty) + Net.player_count() - 1
	n = mini(n, max_enemies)
	for i in range(n):
		var content: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		var pos: Vector2 = spawn_points[rng.randi_range(0, spawn_points.size() - 1)]
		content = content.duplicate()
		if rng.randf() < 0.08 + difficulty * 0.04:
			content["elite"] = true
		spawn_enemy_at(content, pos, difficulty, true)

func _spawn_boss() -> void:
	var boss_data: Dictionary = DB.boss_by_id(str(world["boss"]))
	var boss: Node2D = load("res://scripts/game/boss.gd").new()
	boss.setup(boss_data, world_idx, difficulty * (1.0 + 0.15 * GameManager.floor_idx), self)
	boss.position = Vector2(0, -40)
	GameManager.enemy_layer().add_child(boss)
	enemies_alive += 1
	enemies_spawned += 1

func spawn_enemy_at(content: Dictionary, pos: Vector2, diff: float, count: bool = true) -> Node2D:
	var e: Node2D = load("res://scripts/game/enemy.gd").new()
	e.setup(content, world_idx, diff, self, enemies_spawned + 1)
	e.global_position = pos + Vector2(0, -20)
	GameManager.enemy_layer().add_child(e)
	if count:
		enemies_alive += 1
		enemies_spawned += 1
	return e

func on_enemy_died(_e: Node2D, _net_id: int = 0) -> void:
	enemies_alive = maxi(0, enemies_alive - 1)
	if enemies_alive <= 0 and locked:
		_unlock()
		# second wave in later floors
		if str(room_data["kind"]) == "combat" and difficulty > 1.6 and enemies_spawned < max_enemies:
			locked = true
			_apply_door_locks()
			get_tree().create_timer(0.8).timeout.connect(func(): _spawn_wave())

func on_boss_died() -> void:
	room_data["cleared"] = true
	_unlock()
	cleared.emit()

func _unlock() -> void:
	locked = false
	room_data["cleared"] = true
	EventBus.sfx_requested.emit("door_open")
	EventBus.toast_requested.emit(DB.l("room_clear"))
	_apply_door_locks()
	for d in _door_bodies.values():
		if is_instance_valid(d):
			d.visible = false
	cleared.emit()

func alive_enemies() -> int:
	return enemies_alive

func door_at(dir: String) -> bool:
	return room_data["doors"].has(dir)

func entry_position(from_dir: String) -> Vector2:
	var pos := {"N": Vector2(0, -INNER + 50), "S": Vector2(0, INNER - 50),
		"E": Vector2(INNER - 50, 0), "W": Vector2(-INNER + 50, 0)}
	return pos.get(from_dir, Vector2.ZERO)
