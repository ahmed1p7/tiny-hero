extends Control
## Main menu: title, modes, character select/upgrade, settings, co-op lobby, how-to.
## Landscape 640x360 layout. All decorative overlays use MOUSE_FILTER_IGNORE
## so they never steal touches from the buttons underneath.

const GAME_SCENE := "res://scenes/game.tscn"
const VW := 640
const VH := 360

var _panel: Control = null
var _pending_mode: int = GameManager.Mode.CAMPAIGN
var _font: Font = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic-Regular.ttf"):
		_font = load("res://assets/fonts/NotoSansArabic-Regular.ttf")
	_build_main()
	UpdateChecker.check()
	UpdateChecker.update_available.connect(_show_update)

func _font_size(l: Control, s: int) -> void:
	l.add_theme_font_size_override("font_size", s)
	if _font != null:
		l.add_theme_font_override("font", _font)

func _ignore(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _bg_rect() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(VW, VH)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg

func _btn(text: String, x: float, y: float, w: float, cb: Callable, accent: Color = Color(0.86, 0.7, 0.3), big: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, y)
	b.size = Vector2(w, 44 if big else 38)
	b.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	_font_size(b, 15 if big else 13)
	var h := 44 if big else 38
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.13, 0.22, 0.9)
	bg.size = Vector2(w, h)
	bg.z_index = -1
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.7))
	b.pressed.connect(func():
		EventBus.sfx_requested.emit("ui_click")
		cb.call())
	add_child(b)
	var edge := ColorRect.new()
	edge.color = accent
	edge.position = Vector2(x, y + h - 3)
	edge.size = Vector2(w, 3)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)
	return b

func _title_label(text: String, y: float, size: int, col: Color = Color(1, 0.95, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(VW, size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size(l, size)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _side_label(text: String, x: float, y: float, w: float, size: int, col: Color, align: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(x, y)
	l.size = Vector2(w, size + 8)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size(l, size)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _clear_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null

func _swap_screen(build: Callable) -> void:
	for c in get_children():
		c.queue_free()
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	build.call()
	_panel = null

# ---------------------------------------------------------------- main screen
func _build_main() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	var deco := TextureRect.new()
	deco.texture = SpriteDB.icon_tex("gem")
	deco.position = Vector2(296, 288)
	deco.modulate = Color(1, 1, 1, 0.25)
	deco.scale = Vector2(4, 4)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deco)
	_title_label(DB.l("game_title"), 12, 26, Color(1, 0.85, 0.4))
	_title_label(DB.l("tagline"), 46, 10, Color(0.8, 0.8, 0.95))
	# left column: game modes
	_btn(DB.l("play"), 64, 84, 250, func(): _pending_mode = GameManager.Mode.CAMPAIGN; _swap_screen(_build_chars), Color(0.95, 0.7, 0.25), true)
	_btn(DB.l("survival"), 64, 140, 250, func(): _pending_mode = GameManager.Mode.SURVIVAL; _swap_screen(_build_chars))
	_btn(DB.l("daily"), 64, 186, 250, func(): _pending_mode = GameManager.Mode.DAILY; _swap_screen(_build_chars))
	_btn(DB.l("coop"), 64, 232, 250, _build_lobby, Color(0.4, 0.7, 0.95))
	# right column: meta
	_btn(DB.l("characters"), 330, 96, 250, _swap_screen.bind(_build_chars), Color(0.7, 0.5, 0.95))
	_btn(DB.l("settings"), 330, 144, 250, _swap_screen.bind(_build_settings))
	_btn(DB.l("how_to"), 330, 192, 250, _swap_screen.bind(_build_howto))
	# corners
	_side_label("v" + UpdateChecker.current_version().lstrip("v"), 8, 344, 120, 9, Color(0.5, 0.5, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
	_side_label("%d %s" % [SaveManager.gems(), DB.l("gems_earned").split(" ")[0]], 450, 344, 182, 9, Color(0.5, 0.95, 1), HORIZONTAL_ALIGNMENT_RIGHT)

func _show_update(version: String, _url: String) -> void:
	var l := _title_label("%s %s" % [DB.l("update_available"), version], 64, 10, Color(0.4, 1, 0.6))
	var tw := l.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)

# ---------------------------------------------------------------- character select
func _build_chars() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("select_hero"), 8, 16)
	_title_label("%d gems" % SaveManager.gems(), 28, 9, Color(0.5, 0.95, 1))
	var chars: Array = DB.characters
	var pos := [Vector2(12, 44), Vector2(168, 44), Vector2(324, 44), Vector2(480, 44)]
	for i in range(chars.size()):
		var cd: Dictionary = chars[i]
		var st := SaveManager.char_state(str(cd["id"]))
		_char_card(cd, pos[i], bool(st["unlocked"]), int(st["level"]))
	# start button
	_btn("%s (%s)" % [DB.l("play"), DB.l(GameManager.world()["name_key"] if _pending_mode == GameManager.Mode.CAMPAIGN else "survival")],
			190, 180, 260, func(): _start_with(GameManager.char_id), Color(0.95, 0.7, 0.25), true)
	_btn(DB.l("back"), 250, 232, 140, _build_main)
	# hint
	_title_label(DB.l("howto_2"), 300, 9, Color(0.7, 0.75, 0.9))

func _char_card(cd: Dictionary, pos: Vector2, unlocked: bool, level: int) -> void:
	var card := Control.new()
	card.position = pos
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.11, 0.19, 0.95)
	bg.size = Vector2(140, 124)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)
	var frame_col: Color = ContentWeapons.RARITY_COLORS()[mini(level - 1, 4)] if unlocked else Color(0.3, 0.3, 0.35)
	var frame := ColorRect.new()
	frame.color = frame_col
	frame.size = Vector2(140, 3)
	frame.position = Vector2(0, 121)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	var portrait := TextureRect.new()
	portrait.texture = SpriteDB.texture("portrait_" + str(cd["id"]))
	portrait.position = Vector2(6, 6)
	portrait.scale = Vector2(2, 2)
	portrait.modulate = Color(1, 1, 1) if unlocked else Color(0.35, 0.35, 0.4)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(portrait)
	var name_l := Label.new()
	name_l.text = str(cd["name"][DB.lang_idx()])
	name_l.position = Vector2(72, 8)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size(name_l, 12)
	card.add_child(name_l)
	var lvl_l := Label.new()
	lvl_l.text = "%s %d" % [DB.l("level"), level] if unlocked else DB.l("locked")
	lvl_l.position = Vector2(72, 26)
	lvl_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size(lvl_l, 9)
	lvl_l.add_theme_color_override("font_color", Color(1, 0.85, 0.4) if unlocked else Color(0.6, 0.6, 0.7))
	card.add_child(lvl_l)
	var skill_l := Label.new()
	skill_l.text = DB.l(str(cd["skill_desc"]))
	skill_l.position = Vector2(6, 74)
	skill_l.size = Vector2(130, 46)
	skill_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size(skill_l, 8)
	skill_l.add_theme_color_override("font_color", Color(0.75, 0.8, 0.95))
	card.add_child(skill_l)
	# action: select / unlock / upgrade
	if unlocked:
		var sel := Button.new()
		sel.text = DB.l("next") if GameManager.char_id == cd["id"] else DB.l("upgrade") + " (%d)" % SaveManager.upgrade_cost(level)
		sel.position = Vector2(72, 44)
		sel.size = Vector2(64, 22)
		_font_size(sel, 8)
		sel.pressed.connect(func():
			EventBus.sfx_requested.emit("ui_click")
			if GameManager.char_id == cd["id"] or level >= 8:
				if level < 8:
					SaveManager.upgrade_char(str(cd["id"]), SaveManager.upgrade_cost(level))
				GameManager.char_id = str(cd["id"])
				_build_chars()
			else:
				GameManager.char_id = str(cd["id"])
				_build_chars())
		card.add_child(sel)
	else:
		var unl := Button.new()
		unl.text = "%s %d" % [DB.l("unlock"), int(cd["price"])]
		unl.position = Vector2(72, 44)
		unl.size = Vector2(64, 22)
		_font_size(unl, 8)
		unl.pressed.connect(func():
			EventBus.sfx_requested.emit("ui_click")
			if SaveManager.unlock_char(str(cd["id"]), int(cd["price"])):
				EventBus.sfx_requested.emit("levelup")
				_build_chars()
			else:
				EventBus.toast_requested.emit(DB.l("locked") + " - gems"))
		card.add_child(unl)

func _start_with(char_id: String) -> void:
	GameManager.char_id = char_id
	SaveManager.set_setting("last_char", char_id)
	GameManager.start_run(char_id, _pending_mode)
	get_tree().change_scene_to_file(GAME_SCENE)

# ---------------------------------------------------------------- co-op lobby
func _build_lobby() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("coop"), 8, 16)
	_title_label("2 - 4 " + DB.l("characters"), 30, 9, Color(0.7, 0.75, 0.9))
	_title_label(DB.l("howto_1"), 46, 8, Color(0.55, 0.6, 0.75))
	_btn(DB.l("host_game") + " (LAN)", 64, 70, 250, _do_host_lan, Color(0.4, 0.7, 0.95), true)
	_btn(DB.l("host_game") + " (Online)", 64, 126, 250, _do_host_relay, Color(0.4, 0.7, 0.95))
	_btn(DB.l("join_game") + " (LAN)", 330, 70, 250, _build_join_lan, Color(0.6, 0.85, 0.5))
	_btn(DB.l("join_game") + " (Online)", 330, 126, 250, _build_join_relay, Color(0.6, 0.85, 0.5))
	_btn(DB.l("back"), 250, 188, 140, _build_main)

func _do_host_lan() -> void:
	Net.host_game("lan")
	_lobby_room_ui()

func _do_host_relay() -> void:
	Net.host_game("relay")
	_lobby_room_ui()

func _lobby_room_ui() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("coop"), 6, 14)
	var code_l := _title_label(DB.l("room_code") + ": ----", 28, 20, Color(1, 0.85, 0.4))
	var players_l := _title_label("", 66, 11)
	var wait_l := _title_label(DB.l("waiting_players"), 130, 10, Color(0.6, 0.65, 0.8))
	Net.player_list_changed.connect(func(ps):
		players_l.text = "\n".join(PackedStringArray(ps.map(func(p): return str(p["name"]) + (" [" + DB.l("host_game") + "]" if p["host"] else "")))))
	Net.lobby_state.connect(func(info):
		code_l.text = DB.l("room_code") + ": " + str(info["code"]))
	# poll code into label now
	await get_tree().create_timer(0.5).timeout
	code_l.text = DB.l("room_code") + ": " + Net.room_code
	players_l.text = "\n".join(PackedStringArray(Net.players.map(func(p): return str(p["name"]) + (" [" + DB.l("host_game") + "]" if p["host"] else ""))))
	if Net.role != Net.Role.OFFLINE:
		_btn(DB.l("start_coop"), 190, 250, 260, func():
			if Net.player_count() >= 1:
				_start_coop(), Color(0.95, 0.7, 0.25), true)
		_btn(DB.l("back"), 250, 306, 140, func():
			Net.reset()
			_build_lobby())

func _start_coop() -> void:
	SaveManager.set_setting("last_char", GameManager.char_id)
	GameManager.start_run(GameManager.char_id, GameManager.Mode.CAMPAIGN)
	if Net.is_host():
		Net.send_game({"t": "ev", "k": "start", "chars": _char_map()})
	get_tree().change_scene_to_file(GAME_SCENE)

func _char_map() -> Dictionary:
	var out := {}
	for p in Net.players:
		out[str(p["id"])] = GameManager.char_id if p["id"] == Net.my_id else "knight"
	return out

func _build_join_lan() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("join_game") + " LAN", 8, 15)
	var list := _side_label("", 330, 30, 300, 10, Color(0.7, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
	Net.start_discovery()
	Net.game_discovered.connect(func(code, host_name, ip, port):
		list.text += "\n%s (%s) [%s]" % [host_name, code, ip]
		_btn("%s - %s" % [host_name, code], 330, 64 + list.text.split("\n").size() * 40.0, 250,
				func(): Net.join_lan(ip, port), Color(0.6, 0.85, 0.5)))
	_side_label(DB.l("enter_ip"), 64, 150, 250, 10, Color(0.6, 0.65, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	var ip_edit := LineEdit.new()
	ip_edit.placeholder_text = "192.168.1.5"
	ip_edit.position = Vector2(64, 164)
	ip_edit.size = Vector2(250, 30)
	add_child(ip_edit)
	_btn(DB.l("join_game"), 64, 204, 250, func(): Net.join_lan(ip_edit.text.strip_edges()), Color(0.6, 0.85, 0.5), true)
	_btn(DB.l("back"), 64, 258, 250, func():
		Net.stop_discovery()
		_build_lobby())

func _build_join_relay() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("join_game") + " Online", 8, 15)
	_title_label(DB.l("room_code") + ":", 44, 10, Color(0.6, 0.65, 0.8))
	var code_edit := LineEdit.new()
	code_edit.placeholder_text = "0000"
	code_edit.position = Vector2(190, 58)
	code_edit.size = Vector2(260, 32)
	add_child(code_edit)
	_btn(DB.l("join_game"), 190, 100, 260, func(): Net.join_relay(code_edit.text.strip_edges()), Color(0.6, 0.85, 0.5), true)
	var status := _title_label("", 160, 11, Color(0.7, 0.9, 0.6))
	Net.player_list_changed.connect(func(ps):
		status.text = "\n".join(PackedStringArray(ps.map(func(p): return str(p["name"])))))
	_btn(DB.l("back"), 250, 302, 140, _build_lobby)

# ---------------------------------------------------------------- settings & howto
func _build_settings() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("settings"), 8, 16)
	_btn("%s: %s" % [DB.l("language"), SaveManager.get_setting("language", "ar")], 64, 60, 250,
			func():
				SaveManager.set_setting("language", "en" if SaveManager.get_setting("language", "ar") == "ar" else "ar")
				_build_settings())
	_btn("%s: %s" % [DB.l("music"), DB.l("on") if SaveManager.get_setting("music", true) else DB.l("off")], 64, 108, 250,
			func():
				SaveManager.set_setting("music", not bool(SaveManager.get_setting("music", true)))
				_build_settings())
	_btn("%s: %s" % [DB.l("sfx"), DB.l("on") if SaveManager.get_setting("sfx", true) else DB.l("off")], 64, 156, 250,
			func():
				SaveManager.set_setting("sfx", not bool(SaveManager.get_setting("sfx", true)))
				_build_settings())
	_btn("%s: %s" % [DB.l("quality"), str(SaveManager.get_setting("quality", "high"))], 64, 204, 250,
			func():
				SaveManager.set_setting("quality", "low" if str(SaveManager.get_setting("quality", "high")) == "high" else "high")
				_build_settings())
	# player name
	_side_label("Name", 330, 56, 250, 9, Color(0.6, 0.65, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	var name_edit := LineEdit.new()
	name_edit.text = str(SaveManager.get_setting("player_name", "Player"))
	name_edit.position = Vector2(330, 70)
	name_edit.size = Vector2(250, 30)
	add_child(name_edit)
	name_edit.text_changed.connect(func(t): SaveManager.set_setting("player_name", t))
	# server url
	_side_label(DB.l("enter_ip") + " (relay)", 330, 108, 250, 9, Color(0.6, 0.65, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	var url_edit := LineEdit.new()
	url_edit.text = str(SaveManager.get_setting("server_url", ""))
	url_edit.placeholder_text = "ws://your-server:8080"
	url_edit.position = Vector2(330, 122)
	url_edit.size = Vector2(250, 30)
	add_child(url_edit)
	url_edit.text_changed.connect(func(t): SaveManager.set_setting("server_url", t))
	_btn(DB.l("back"), 250, 300, 140, _build_main)

func _build_howto() -> void:
	for c in get_children():
		c.queue_free()
	add_child(_bg_rect())
	_title_label(DB.l("how_to"), 8, 16)
	var lines := [DB.l("howto_1"), DB.l("howto_2"), DB.l("howto_3"), DB.l("howto_4"), DB.l("howto_5")]
	var y := 54.0
	for line in lines:
		_title_label(line, y, 11, Color(0.85, 0.88, 1))
		y += 40
	_btn(DB.l("back"), 250, 288, 140, _build_main)
