class_name MapGen
extends RefCounted
## Procedural battle-map generator (one seed per round).
##
## Produces:
##   ground_cells : Vector2i cell -> Vector2i atlas coords (TileMapLayer "Ground")
##   water_cells  : Vector2i cell -> Vector2i atlas coords (TileMapLayer "Water")
##   decor        : Array of {tex, pos, scale, sway, shadow, landmark}
##
## Terrain uses classic 4-bit autotiling ("blob" tiles): for every cell of a
## material, the 4 orthogonal neighbours decide which atlas tile shows the
## transition rim (grass fringe around dirt, sandy shore around water).

const WORLD_SIZE := 3200.0
const CELL := 32
const GRID := int(WORLD_SIZE / CELL)          # 100 x 100 cells
const CENTER := Vector2i(50, 50)
const SPAWN_CLEAR := 6                        # cells kept clean around spawn

var ground_cells: Dictionary = {}
var water_cells: Dictionary = {}
var decor: Array = []
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()

func generate(map: MapData, run_seed: int) -> void:
        ground_cells.clear()
        water_cells.clear()
        decor.clear()
        _rng.seed = run_seed
        _noise.seed = run_seed
        _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
        _noise.frequency = 0.02

        var secondary := {}    # dirt patches / packed paths
        var water := {}        # lakes / rivers / frozen sea
        var rim := {}          # dark border ring cells

        _build_terrain(map, secondary, water)
        _build_border(map, rim, water)
        _assign_atlas(map, secondary, water, rim)
        _place_decor(map, water, secondary)

# ---------------------------------------------------------------- terrain

func _build_terrain(map: MapData, secondary: Dictionary, water: Dictionary) -> void:
        var patch := FastNoiseLite.new()
        patch.seed = _rng.randi()
        patch.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
        patch.frequency = 0.045
        var shade := FastNoiseLite.new()
        shade.seed = _rng.randi()
        shade.frequency = 0.012
        _shade_noise = shade

        # natural patches of the secondary material (dirt / packed snow)
        for y in range(GRID):
                for x in range(GRID):
                        var c := Vector2i(x, y)
                        if _near_center(c, SPAWN_CLEAR + 2) or _on_border(c, 2):
                                continue
                        var v: float = patch.get_noise_2d(x * 0.55, y * 0.55)
                        if v > 0.34 and (v + patch.get_noise_2d(x * 0.2, y * 0.2)) > 0.4:
                                secondary[c] = true

        # lakes
        var lakes := 3
        if map.id == "desert":
                lakes = 2
        for i in range(lakes):
                var center := _ring_cell(20, 42, SPAWN_CLEAR + 6)
                var r: float = _rng.randf_range(4.5, 7.5)
                for y in range(center.y - 9, center.y + 10):
                        for x in range(center.x - 9, center.x + 10):
                                var c := Vector2i(x, y)
                                if not _inside(c, 3):
                                        continue
                                var d: float = Vector2(x - center.x, y - center.y).length()
                                var rag: float = _noise.get_noise_2d(x * 0.5, y * 0.5) * 1.8
                                if d <= r + rag:
                                        secondary.erase(c)
                                        water[c] = true

        # one river (forest + ice): a wandering vertical waterway
        if map.id != "desert":
                var rx: float = _rng.randf_range(22.0, 78.0)
                var drift: float = _rng.randf_range(-1.5, 1.5)
                for y in range(6, GRID - 6):
                        rx += drift + _noise.get_noise_2d(y * 0.18, 0.0) * 2.4
                        drift = clampf(drift + _rng.randf_range(-0.4, 0.4), -2.2, 2.2)
                        rx = clampf(rx, 8.0, float(GRID) - 9.0)
                        var c := Vector2i(int(rx), y)
                        if _near_center(c, SPAWN_CLEAR + 3):
                                continue
                        secondary.erase(c)
                        water[c] = true
                        var wide := Vector2i(int(rx) + 1, y)
                        if not _near_center(wide, SPAWN_CLEAR + 3) and _rng.randf() < 0.7:
                                secondary.erase(wide)
                                water[wide] = true

        # winding dirt roads crossing the map
        var roads := 2
        if map.id == "ice":
                roads = 1
        for i in range(roads):
                var ry: float = _rng.randf_range(18.0, 82.0)
                var rdrift: float = 0.0
                for x in range(4, GRID - 4):
                        ry += rdrift + _noise.get_noise_2d(x * 0.16, 5.0) * 2.0
                        rdrift = clampf(rdrift + _rng.randf_range(-0.35, 0.35), -1.8, 1.8)
                        ry = clampf(ry, 6.0, float(GRID) - 7.0)
                        var c := Vector2i(x, int(ry))
                        if _near_center(c, SPAWN_CLEAR + 2) or water.has(c):
                                continue
                        secondary[c] = true
                        var below := Vector2i(x, int(ry) + 1)
                        if not _near_center(below, SPAWN_CLEAR + 2) and not water.has(below) and _rng.randf() < 0.85:
                                secondary[below] = true

var _shade_noise: FastNoiseLite = null

# ---------------------------------------------------------------- border ring

func _build_border(map: MapData, rim: Dictionary, water: Dictionary) -> void:
        # dark rim ring, 2 cells deep
        for y in range(GRID):
                for x in range(GRID):
                        if _on_border(Vector2i(x, y), 2):
                                rim[Vector2i(x, y)] = true
        # the frozen map is surrounded by a frozen sea (water ring on the very edge)
        if map.id == "ice":
                for y in range(GRID):
                        for x in range(GRID):
                                if _on_border(Vector2i(x, y), 1):
                                        rim.erase(Vector2i(x, y))
                                        water[Vector2i(x, y)] = true

# ---------------------------------------------------------------- atlas cells

func _assign_atlas(map: MapData, secondary: Dictionary, water: Dictionary, rim: Dictionary) -> void:
        for y in range(GRID):
                for x in range(GRID):
                        var c := Vector2i(x, y)
                        if water.has(c):
                                water_cells[c] = _blob_atlas(c, water, 4)
                        elif secondary.has(c):
                                ground_cells[c] = _blob_atlas(c, secondary, 2)
                        elif rim.has(c):
                                ground_cells[c] = Vector2i(_rng.randi() % 8, 1)
                        else:
                                # coherent shade bands from the low-frequency noise
                                var shade_v: float = _shade_noise.get_noise_2d(x, y)
                                var col := int(clampf((shade_v + 1.0) * 3.99, 0.0, 7.0))
                                if _rng.randf() < 0.07:
                                        col += 8   # detailed variant column
                                ground_cells[c] = Vector2i(col, 0)

## Classic blob lookup: bits are set when the same material continues on that side.
func _blob_atlas(c: Vector2i, set: Dictionary, row: int) -> Vector2i:
        var combo := 0
        if set.has(c + Vector2i(0, -1)):
                combo += 1
        if set.has(c + Vector2i(1, 0)):
                combo += 2
        if set.has(c + Vector2i(0, 1)):
                combo += 4
        if set.has(c + Vector2i(-1, 0)):
                combo += 8
        var flip := 1 if ((c.x + c.y) & 1) == 1 else 0
        return Vector2i(combo, row + flip)

# ---------------------------------------------------------------- decor

func _place_decor(map: MapData, water: Dictionary, secondary: Dictionary) -> void:
        var landmarks: Array = map.landmarks
        for i in range(landmarks.size()):
                var cell := _ring_cell(24, 44, 4)
                for attempt in range(8):
                        if not water.has(cell) and not _near_center(cell, SPAWN_CLEAR + 4):
                                break
                        cell = _ring_cell(24, 44, 4)
                decor.append({
                        "tex": landmarks[i], "pos": Vector2(cell) * CELL, "scale": _rng.randf_range(1.9, 2.1),
                        "sway": false, "shadow": 5.0, "landmark": true,
                })

        # clustered vegetation / rocks
        var clusters := 34
        if map.id == "desert":
                clusters = 20
        elif map.id == "ice":
                clusters = 25
        for i in range(clusters):
                var center: Vector2
                if _rng.randf() < 0.58:
                        center = _edge_point(4.0, 15.0)
                else:
                        center = _ring_point(13.0, 30.0)
                var count := _rng.randi_range(7, 16)
                if map.id == "desert":
                        count = _rng.randi_range(4, 9)
                elif map.id == "ice":
                        count = _rng.randi_range(5, 11)
                for j in range(count):
                        var pos := center + Vector2(_rng.randfn(0.0, 1.0) * 3.4, _rng.randfn(0.0, 1.0) * 3.4) * CELL
                        _try_place_decor(map, pos, water, secondary, false)

        # flowers / small accents scattered lightly on open ground
        for i in range(130):
                var pos := _ring_point(10.0, 46.0)
                _try_place_decor(map, pos, water, secondary, true)

        # border walls: dense forest wall, sparse rocks, ice spike rows
        _place_border_wall(map, water)

        # clean the spawn area from anything tall
        var cut := Vector2(CENTER.x, CENTER.y) * CELL
        var keep: Array = []
        for d in decor:
                var p: Vector2 = d["pos"]
                if p.distance_to(cut) < float(SPAWN_CLEAR) * CELL - 10.0:
                        continue
                keep.append(d)
        decor = keep

func _try_place_decor(map: MapData, pos: Vector2, water: Dictionary, secondary: Dictionary, small: bool) -> void:
        var c := _cell_of(pos)
        if not _inside(c, 2) or water.has(c):
                return
        if _near_center(c, SPAWN_CLEAR):
                return
        var tex_list: Array = map.decor
        if tex_list.is_empty():
                return
        var tex: String = tex_list[_rng.randi() % tex_list.size()]
        if small:
                tex = _small_variant(tex)
        # keep big props off the roads
        if not small and secondary.has(c) and _rng.randf() < 0.7:
                return
        var sway := tex.begins_with("prop_tree") or tex.begins_with("prop_flower") or tex == "prop_tuft" or tex == "prop_bush"
        var scale: float = _rng.randf_range(2.1, 2.7) if not small else _rng.randf_range(1.9, 2.5)
        decor.append({
                "tex": tex, "pos": pos, "scale": scale, "sway": sway,
                "shadow": 1.6 if not small else 0.0, "landmark": false,
        })

func _small_variant(tex: String) -> String:
        match tex:
                "prop_tree", "prop_tree2", "prop_bush":
                        return "prop_flower_r" if _rng.randf() < 0.5 else "prop_tuft"
                "prop_cactus", "prop_cactus2":
                        return "prop_skullpile" if _rng.randf() < 0.4 else "prop_rock2"
                "prop_icepike", "prop_icepike2", "prop_crystal":
                        return "prop_crystal" if _rng.randf() < 0.5 else "prop_rock2"
                _:
                        return tex

func _place_border_wall(map: MapData, water: Dictionary) -> void:
        match map.id:
                "forest":
                        for y in range(0, GRID, 1):
                                for x in [1, GRID - 2]:
                                        _wall_tree(Vector2(x, y))
                                        if _rng.randf() < 0.7:
                                                _wall_tree(Vector2(x, y) + Vector2(_rng.randfn(0.0, 1.0) * 0.8, _rng.randfn(0.0, 1.0) * 0.9))
                        for x in range(0, GRID, 1):
                                for y in [1, GRID - 2]:
                                        _wall_tree(Vector2(x, y))
                                        if _rng.randf() < 0.7:
                                                _wall_tree(Vector2(x, y) + Vector2(_rng.randfn(0.0, 1.0) * 0.9, _rng.randfn(0.0, 1.0) * 0.8))
                "desert":
                        for y in range(2, GRID - 2, 3):
                                for x in [1, GRID - 3]:
                                        _border_prop(Vector2(x, y), ["prop_rock2", "prop_deadtree", "prop_rock"])
                        for x in range(2, GRID - 2, 3):
                                for y in [1, GRID - 3]:
                                        _border_prop(Vector2(x, y), ["prop_rock", "prop_skullpile", "prop_rock2"])
                "ice":
                        for y in range(0, GRID, 2):
                                for x in [2, GRID - 3]:
                                        _border_prop(Vector2(x, y), ["prop_icepike", "prop_icepike2", "prop_crystal"])
                        for x in range(0, GRID, 2):
                                for y in [2, GRID - 3]:
                                        _border_prop(Vector2(x, y), ["prop_icepike", "prop_crystal"])

func _wall_tree(cell_f: Vector2) -> void:
        var pos := cell_f * CELL + Vector2(_rng.randfn(0.0, 1.0) * 10.0, _rng.randfn(0.0, 1.0) * 10.0)
        var c := _cell_of(pos)
        if not _inside(c, 1) or _near_center(c, SPAWN_CLEAR):
                return
        var tex := "prop_tree" if _rng.randf() < 0.7 else "prop_tree2"
        decor.append({
                "tex": tex, "pos": pos, "scale": _rng.randf_range(2.5, 3.1), "sway": true,
                "shadow": 2.0, "landmark": false,
        })

func _border_prop(cell_f: Vector2, choices: Array) -> void:
        var pos := cell_f * CELL + Vector2(_rng.randfn(0.0, 1.0) * 8.0, _rng.randfn(0.0, 1.0) * 8.0)
        var c := _cell_of(pos)
        if not _inside(c, 1) or _near_center(c, SPAWN_CLEAR):
                return
        decor.append({
                "tex": choices[_rng.randi() % choices.size()], "pos": pos,
                "scale": _rng.randf_range(2.2, 2.8), "sway": false,
                "shadow": 1.6, "landmark": false,
        })

# ---------------------------------------------------------------- helpers

func _ring_cell(min_cells: int, max_cells: int, clear: int) -> Vector2i:
        var p := _ring_point(float(min_cells), float(max_cells))
        var c := _cell_of(p)
        var tries := 0
        while _near_center(c, clear) and tries < 12:
                p = _ring_point(float(min_cells), float(max_cells))
                c = _cell_of(p)
                tries += 1
        return c

func _ring_point(min_cells: float, max_cells: float) -> Vector2:
        var a := _rng.randf() * TAU
        var r := _rng.randf_range(min_cells, max_cells)
        return Vector2(CENTER.x, CENTER.y) * CELL + Vector2(cos(a), sin(a)) * (r * CELL)

func _edge_point(min_cells: float, max_cells: float) -> Vector2:
        var side := _rng.randi() % 4
        var t := _rng.randf()
        var edge_offset := _rng.randf_range(min_cells, max_cells)
        var x: float
        var y: float
        match side:
                0:
                        x = t * WORLD_SIZE
                        y = edge_offset * CELL
                1:
                        x = t * WORLD_SIZE
                        y = WORLD_SIZE - edge_offset * CELL
                2:
                        x = edge_offset * CELL
                        y = t * WORLD_SIZE
                _:
                        x = WORLD_SIZE - edge_offset * CELL
                        y = t * WORLD_SIZE
        return Vector2(x, y)

func _cell_of(pos: Vector2) -> Vector2i:
        return Vector2i(int(pos.x / CELL), int(pos.y / CELL))

func _inside(c: Vector2i, margin: int) -> bool:
        return c.x >= margin and c.y >= margin and c.x < GRID - margin and c.y < GRID - margin

func _on_border(c: Vector2i, depth: int) -> bool:
        return c.x < depth or c.y < depth or c.x >= GRID - depth or c.y >= GRID - depth

func _near_center(c: Vector2i, cells: int) -> bool:
        return absi(c.x - CENTER.x) <= cells and absi(c.y - CENTER.y) <= cells

func absi(v: int) -> int:
        return v if v >= 0 else -v
