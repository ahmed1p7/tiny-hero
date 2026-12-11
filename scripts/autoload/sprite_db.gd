extends Node
## SpriteDB - loads sprite sheets and builds SpriteFrames at runtime.
## Layout comes from DB.sheet_layout: {cell, cols, rows, anims}
##   anims: {name -> [frame_count, row, first_col]}
##   e.g. entities: idle x4 (row 0), walk x6 (row 1), attack x2 + hurt x2 (row 2)
##        bosses:   idle x2 (row 0), attack x2 (row 1)
## Autoload name: SpriteDB

var _frames: Dictionary = {}
const SPR := "res://assets/sprites/"

func _ready() -> void:
	for id in DB.sheet_layout.keys():
		_build_entity(id)

func _build_entity(id: String) -> void:
	var layout: Dictionary = DB.sheet_layout[id]
	var path := SPR + id + ".png"
	if not ResourceLoader.exists(path):
		push_warning("SpriteDB: missing sheet " + path)
		return
	var sheet: Texture2D = load(path)
	var cell: int = layout["cell"]
	var cols: int = layout["cols"]
	var anims: Dictionary = layout.get("anims", {
		"idle": [2, 0, 0], "walk": [4, 1, 0], "attack": [2, 2, 0],
	})
	var sf := SpriteFrames.new()
	for anim in anims.keys():
		var count: int = anims[anim][0]
		var row: int = anims[anim][1]
		var col0: int = anims[anim][2]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, 8.0 if anim == "walk" else 4.0)
		sf.set_animation_loop(anim, true)
		for i in range(count):
			var col := col0 + i
			if col >= cols:
				break
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(col * cell, row * cell, cell, cell)
			sf.add_frame(anim, at)
	_frames[id] = sf

func frames(id: String) -> SpriteFrames:
	if _frames.has(id):
		return _frames[id]
	return null

func texture(name: String) -> Texture2D:
	# Accepts either a bare texture name ("prop_tree") or a full res:// path
	# ("res://assets/sprites/portrait_knight.png").
	var p := name
	if not p.begins_with("res://"):
		p = SPR + p + ".png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

func icon(ability_id: String) -> Texture2D:
	return texture("icon_" + ability_id)

func ground(map_id: String) -> Texture2D:
	return texture("ground_" + map_id)

func decor(name: String) -> Texture2D:
	return texture(name)

func has_texture(name: String) -> bool:
	return ResourceLoader.exists(SPR + name + ".png")
