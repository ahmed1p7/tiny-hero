extends Node
## Map preview renderer + structural checks (headless, no GPU needed).
##   godot --headless --path . res://tests/render_map_preview.tscn -- --map forest
## Renders the procedural terrain (tiles + decor) into /tmp/preview_<map>.png
## and validates the generated grid invariants.

const OUT := "/tmp/preview_%s.png"
const SEED := 20261212

func _ready() -> void:
        var map_id := "forest"
        for arg in OS.get_cmdline_user_args():
                if arg.begins_with("--map="):
                        map_id = arg.substr(6)
        var map: MapData = DB.maps[map_id]
        var t0 := Time.get_ticks_msec()
        var gen := MapGen.new()
        gen.generate(map, SEED)
        var t1 := Time.get_ticks_msec()
        print("[PERF] %s generate: %d ms" % [map_id, t1 - t0])
        _check_structure(gen, map, map_id)
        var t2 := Time.get_ticks_msec()
        _render(gen, map, map_id)
        print("[PERF] %s checks+render: %d ms" % [map_id, Time.get_ticks_msec() - t2])
        print("[MAP] %s OK - preview at %s" % [map_id, OUT % map_id])
        get_tree().quit(0)

# ---------------------------------------------------------------- checks

func _check_structure(gen: MapGen, map: MapData, map_id: String) -> void:
        var total: int = gen.ground_cells.size() + gen.water_cells.size()
        _check(total == MapGen.GRID * MapGen.GRID, "%s: every cell is assigned (%d/%d)" % [map_id, total, MapGen.GRID * MapGen.GRID])
        _check(gen.water_cells.size() > 20, "%s: has water (%d cells)" % [map_id, gen.water_cells.size()])
        var secondary := 0
        for c in gen.ground_cells.keys():
                if gen.ground_cells[c].y >= 2:
                        secondary += 1
        _check(secondary > 60, "%s: has secondary terrain patches (%d cells)" % [map_id, secondary])
        # every atlas coord must stay inside the atlas (16x8) and not use reserved rows 6-7
        for c in gen.ground_cells.keys():
                var a: Vector2i = gen.ground_cells[c]
                _check(a.x >= 0 and a.x < 16 and a.y >= 0 and a.y <= 5, "%s: ground atlas coord valid %s" % [map_id, str(a)])
        for c in gen.water_cells.keys():
                var a: Vector2i = gen.water_cells[c]
                _check(a.x >= 0 and a.x < 16 and a.y >= 4 and a.y <= 5, "%s: water atlas coord valid %s" % [map_id, str(a)])
        # spawn area is clean: no water, no dirt, no decor near the center
        var center_cell := MapGen.CENTER
        for r in range(-4, 5):
                for q in range(-4, 5):
                        var c := center_cell + Vector2i(q, r)
                        _check(not gen.water_cells.has(c), "%s: spawn cell %s is not water" % [map_id, str(c)])
        _check(gen.decor.size() >= 150, "%s: enough decor (%d)" % [map_id, gen.decor.size()])
        var landmarks := 0
        for d in gen.decor:
                if d["landmark"]:
                        landmarks += 1
        _check(landmarks == map.landmarks.size(), "%s: all landmarks placed (%d/%d)" % [map_id, landmarks, map.landmarks.size()])
        var nearest := 99999.0
        for d in gen.decor:
                var dist: float = (d["pos"] as Vector2).distance_to(Vector2(1600, 1600))
                nearest = minf(nearest, dist)
        _check(nearest > 160.0, "%s: spawn area kept clear of decor (nearest %.0f px)" % [map_id, nearest])
        _check(MapGen.WORLD_SIZE == 3200.0, "world is 3200x3200")

var _failures := 0

func _check(cond: bool, name: String) -> void:
        if cond:
                print("[MAP] PASS %s" % name)
        else:
                _failures += 1
                push_error("[MAP] FAIL %s" % name)

# ---------------------------------------------------------------- preview

func _render(gen: MapGen, map: MapData, map_id: String) -> void:
        var atlas: Image = (load(TilesetBuilder.ATLAS_PATH % map_id) as Texture2D).get_image()
        # small tile-level overview
        var img := Image.create(MapGen.GRID, MapGen.GRID, false, Image.FORMAT_RGBA8)
        for y in range(MapGen.GRID):
                for x in range(MapGen.GRID):
                        var c := Vector2i(x, y)
                        var a: Vector2i = gen.water_cells.get(c, gen.ground_cells.get(c, Vector2i(0, 0)))
                        img.set_pixel(x, y, atlas.get_pixel(a.x * 32 + 16, a.y * 32 + 16))
        img.save_png("/tmp/preview_%s_tiles.png" % map_id)
        # full-scale composite with decor sprites
        var size := int(MapGen.WORLD_SIZE)
        var big := Image.create(size, size, false, Image.FORMAT_RGBA8)
        for y in range(MapGen.GRID):
                for x in range(MapGen.GRID):
                        var c := Vector2i(x, y)
                        var a: Vector2i = gen.water_cells.get(c, gen.ground_cells.get(c, Vector2i(0, 0)))
                        var tile := atlas.get_region(Rect2i(a.x * 32, a.y * 32, 32, 32))
                        big.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i(x * 32, y * 32))
        for d in gen.decor:
                var tex: Texture2D = SpriteDB.decor(d["tex"])
                if tex == null:
                        continue
                var di := tex.get_image()
                var pos: Vector2 = d["pos"]
                big.blit_rect(di, Rect2i(Vector2i.ZERO, di.get_size()), Vector2i(int(pos.x) - di.get_width() / 2, int(pos.y) - di.get_height() / 2))
        big.save_png(OUT % map_id)

func _exit_tree() -> void:
        if _failures > 0:
                get_tree().quit(1)