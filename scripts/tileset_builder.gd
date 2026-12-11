class_name TilesetBuilder
extends RefCounted
## Builds the runtime TileSet resources for the TileMapLayer ground and water
## layers from the generated atlases (assets/sprites/tileset_<map>.png).
##
## Atlas layout (32px tiles, 16 cols x 8 rows):
##   row 0      cols 0-7 primary variants, cols 8-15 detailed variants
##   row 1      cols 0-7 dark rim variants, cols 8-15 primary spares
##   row 2 / 3  secondary-terrain blob tiles (variant A / B)
##   row 4 / 5  water blob tiles (variant A / B)
##   rows 6 / 7 accents / reserved
##
## Autotiling: map_gen.gd implements the classic 16-blob neighbour-bit lookup
## (top/right/bottom/left) and picks the matching transition tile directly -
## deterministic, no fuzzy terrain matching needed. Godot 4.3 does not expose
## TileSetAtlasSource's terrain registration (add_terrain & co arrive in 4.4),
## so the terrain metadata is left out; the visual result is identical.

const TILE := 32
const ATLAS_PATH := "res://assets/sprites/tileset_%s.png"

static func _make_source(map_id: String) -> TileSetAtlasSource:
	var src := TileSetAtlasSource.new()
	src.texture = load(ATLAS_PATH % map_id) as Texture2D
	src.texture_region_size = Vector2i(TILE, TILE)
	return src

static func _make_tileset(src: TileSetAtlasSource) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	return ts

## Ground layer TileSet (primary variants, rim, secondary blobs).
static func build_ground(map_id: String) -> TileSet:
	var src := _make_source(map_id)
	var ts := _make_tileset(src)
	# rows 0-1: primary variants / details / rim (plain tiles)
	for y in range(2):
		for x in range(16):
			src.create_tile(Vector2i(x, y))
	# rows 2-3: secondary terrain blob transitions
	for y in [2, 3]:
		for x in range(16):
			src.create_tile(Vector2i(x, y))
	return ts

## Water layer TileSet (blob transitions + shore rims, rows 4-5).
static func build_water(map_id: String) -> TileSet:
	var src := _make_source(map_id)
	var ts := _make_tileset(src)
	for y in [4, 5]:
		for x in range(16):
			src.create_tile(Vector2i(x, y))
	return ts
