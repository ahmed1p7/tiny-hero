extends Node
## SpriteDB autoload - loads sheets, builds SpriteFrames, exposes atlas textures.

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
	var sheet_tex: Texture2D = load(path)
	var cell: int = layout["cell"]
	var cols: int = layout["cols"]
	var anims: Dictionary = layout.get("anims", {"idle": [2, 0, 0], "walk": [4, 1, 0]})
	var sf := SpriteFrames.new()
	for anim in anims.keys():
		var count: int = anims[anim][0]
		var row: int = anims[anim][1]
		var col0: int = anims[anim][2]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, 10.0 if anim == "walk" else 5.0)
		sf.set_animation_loop(anim, true)
		for i in range(count):
			var col := col0 + i
			if col >= cols:
				break
			var at := AtlasTexture.new()
			at.atlas = sheet_tex
			at.region = Rect2(col * cell, row * cell, cell, cell)
			sf.add_frame(anim, at)
	_frames[id] = sf

func frames(id: String) -> SpriteFrames:
	return _frames.get(id)

func texture(name: String) -> Texture2D:
	var p := name
	if not p.begins_with("res://"):
		p = SPR + p + ".png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

## Sub-region of a named atlas (fx.png / ui.png). grid = px per atlas cell.
func atlas_tex(atlas_name: String, col: int, row: int, cell: int) -> Texture2D:
	var full := texture(atlas_name)
	if full == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = full
	at.region = Rect2(col * cell, row * cell, cell, cell)
	return at

## Bullet/VFX sprite from fx.png (32px grid).
func fx_tex(index: int) -> Texture2D:
	return atlas_tex("fx", index, 0, 32)

func fx_row1(index: int) -> Texture2D:
	return atlas_tex("fx", index, 1, 32)

func fx_row2(index: int) -> Texture2D:
	return atlas_tex("fx", index, 2, 32)

## Weapon pickup sprite (16px sub-cell inside fx.png row 3/4).
func weapon_tex(fx_index: int) -> Texture2D:
	var full := texture("fx")
	if full == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = full
	var row := 3 if fx_index < 16 else 4
	at.region = Rect2((fx_index % 16) * 32 + 8, row * 32 + 8, 16, 16)
	return at

## UI sprites from ui.png (32px grid).
func ui_tex(col: int, row: int, w: int = 32, h: int = 32, ox: int = 0, oy: int = 0) -> Texture2D:
	var full := texture("ui")
	if full == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = full
	at.region = Rect2(col * 32 + ox, row * 32 + oy, w, h)
	return at

func icon_tex(kind: String) -> Texture2D:
	var map := {"coin": 0, "gem": 1, "heart": 2, "skull": 3, "key": 4, "star": 5, "lock": 6}
	return ui_tex(map.get(kind, 0), 2, 16, 16)
