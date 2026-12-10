extends Node
## SpriteDB - loads sprite sheets and builds SpriteFrames at runtime.
## Sheets: 16px entities = 4 cols x 3 rows (row0 idle x2, row1 walk x4, row2 attack x2)
##         32px bosses  = 2 cols x 2 rows (row0 idle x2, row1 attack x2)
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
	var rows: int = layout["rows"]
	var anims := {"idle": 2, "walk": 4, "attack": 2}
	if rows == 2:
		anims = {"idle": 2, "attack": 2}
	var sf := SpriteFrames.new()
	for anim in anims.keys():
		sf.add_animation(anim)
		sf.set_animation_speed(anim, 6.0 if anim == "walk" else 4.0)
		sf.set_animation_loop(anim, true)
		var row: int = 0 if anim == "idle" else (1 if anim == "walk" or rows == 2 else 2)
		for i in range(anims[anim]):
			if i >= cols:
				continue
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(i * cell, row * cell, cell, cell)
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
