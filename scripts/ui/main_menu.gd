extends Control
## Main menu: title, modes, character select/upgrade, settings, co-op lobby, how-to.

const GAME_SCENE := "res://scenes/game.tscn"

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

func _btn(text: String, y: float, cb: Callable, accent: Color = Color(0.86, 0.7, 0.3), big: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(40, y)
	b.size = Vector2(280, 44 if big else 38)
	b.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	_font_size(b, 15 if big else 13)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.13, 0.22, 0.9)
	bg.size = b.size
	bg.z_index = -1
	b.add_child(bg)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.7))
	b.pressed.connect(func():
		EventBus.sfx_requested.emit("ui_click")
		cb.call())
	add_child(b)
	var edge := ColorRect.new()
	edge.color = accent
	edge.position = Vector2(40, y + (44 if big else 38) - 3)
	edge.size = Vector2(280, 3)
	edge.z_index = 0
	add_child(edge)
	return b

func _title_label(text: String, y: float, size: int, col: Color = Color(1, 0.95, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(360, size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	add_child(_panel)
	build.call()
	_panel = null

# ---------------------------------------------------------------- main screen
func _build_main() -> void:
	for c in get_children():
		c.queue_free()
	# bg
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	var deco := TextureRect.new()
	deco.texture = SpriteDB.icon_tex("gem")
	deco.position = Vector2(160, 150)
	deco.modulate = Color(1, 1, 1, 0.25)
	deco.scale = Vector2(4, 4)
	add_child(deco)
	_title_label(DB.l("game_title"), 34, 30, Color(1, 0.85, 0.4))
	_title_label(DB.l("tagline"), 76, 11, Color(0.8, 0.8, 0.95))
	_title_label("v" + UpdateChecker.current_version().lstrip("v"), 96, 9, Color(0.5, 0.5, 0.65))
	_title_label("%d %s" % [SaveManager.gems(), DB.l("gems_earned").split(" ")[0]], 620, 11, Color(0.5, 0.95, 1))
	var y := 170.0
	_btn(DB.l("play"), y, func(): _pending_mode = GameManager.Mode.CAMPAIGN; _swap_screen(_build_chars), Color(0.95, 0.7, 0.25), true); y += 54
	_btn(DB.l("survival"), y, func(): _pending_mode = GameManager.Mode.SURVIVAL; _swap_screen(_build_chars)); y += 48
	_btn(DB.l("daily"), y, func(): _pending_mode = GameManager.Mode.DAILY; _swap_screen(_build_chars)); y += 48
	_btn(DB.l("coop"), y, _build_lobby, Color(0.4, 0.7, 0.95)); y += 48
	_btn(DB.l("characters"), y, _swap_screen.bind(_build_chars), Color(0.7, 0.5, 0.95)); y += 48
	_btn(DB.l("settings"), y, _swap_screen.bind(_build_settings)); y += 48
	_btn(DB.l("how_to"), y, _swap_screen.bind(_build_howto))

func _show_update(version: String, _url: String) -> void:
	var l := _title_label("%s %s" % [DB.l("update_available"), version], 600, 10, Color(0.4, 1, 0.6))
	var tw := l.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)

# ---------------------------------------------------------------- character select
func _build_chars() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("select_hero"), 26, 17)
	_title_label("%d gems" % SaveManager.gems(), 52, 10, Color(0.5, 0.95, 1))
	var chars: Array = DB.characters
	var pos := [Vector2(28, 78), Vector2(192, 78), Vector2(28, 210), Vector2(192, 210)]
	for i in range(chars.size()):
		var cd: Dictionary = chars[i]
		var st := SaveManager.char_state(str(cd["id"]))
		_char_card(cd, pos[i], bool(st["unlocked"]), int(st["level"]))
	# start button
	_btn("%s (%s)" % [DB.l("play"), DB.l(GameManager.world()["name_key"] if _pending_mode == GameManager.Mode.CAMPAIGN else "survival")],
		356, func(): _start_with(GameManager.char_id), Color(0.95, 0.7, 0.25), true)
	_btn(DB.l("back"), 412, _build_main)
	# hint
	_title_label(DB.l("howto_2"), 470, 10, Color(0.7, 0.75, 0.9))

func _char_card(cd: Dictionary, pos: Vector2, unlocked: bool, level: int) -> void:
	var card := Control.new()
	card.position = pos
	add_child(card)
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.11, 0.19, 0.95)
	bg.size = Vector2(140, 124)
	card.add_child(bg)
	var frame_col: Color = ContentWeapons.RARITY_COLORS()[mini(level - 1, 4)] if unlocked else Color(0.3, 0.3, 0.35)
	var frame := ColorRect.new()
	frame.color = frame_col
	frame.size = Vector2(140, 3)
	frame.position = Vector2(0, 121)
	card.add_child(frame)
	var portrait := TextureRect.new()
	portrait.texture = SpriteDB.texture("portrait_" + str(cd["id"]))
	portrait.position = Vector2(6, 6)
	portrait.scale = Vector2(2, 2)
	portrait.modulate = Color(1, 1, 1) if unlocked else Color(0.35, 0.35, 0.4)
	card.add_child(portrait)
	var name_l := Label.new()
	name_l.text = str(cd["name"][DB.lang_idx()])
	name_l.position = Vector2(72, 8)
	_font_size(name_l, 12)
	card.add_child(name_l)
	var lvl_l := Label.new()
	lvl_l.text = "%s %d" % [DB.l("level"), level] if unlocked else DB.l("locked")
	lvl_l.position = Vector2(72, 26)
	_font_size(lvl_l, 9)
	lvl_l.add_theme_color_override("font_color", Color(1, 0.85, 0.4) if unlocked else Color(0.6, 0.6, 0.7))
	card.add_child(lvl_l)
	var skill_l := Label.new()
	skill_l.text = DB.l(str(cd["skill_desc"]))
	skill_l.position = Vector2(6, 74)
	skill_l.size = Vector2(130, 46)
	skill_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("coop"), 26, 17)
	_title_label("2 - 4 " + DB.l("characters"), 50, 9, Color(0.7, 0.75, 0.9))
	_title_label(DB.l("howto_1"), 66, 8, Color(0.55, 0.6, 0.75))
	_btn(DB.l("host_game") + " (LAN)", 100, _do_host_lan, Color(0.4, 0.7, 0.95), true)
	_btn(DB.l("host_game") + " (Online)", 148, _do_host_relay, Color(0.4, 0.7, 0.95))
	_btn(DB.l("join_game") + " (LAN)", 196, _build_join_lan, Color(0.6, 0.85, 0.5))
	_btn(DB.l("join_game") + " (Online)", 244, _build_join_relay, Color(0.6, 0.85, 0.5))
	_btn(DB.l("back"), 292, _build_main)

func _do_host_lan() -> void:
	Net.host_game("lan")
	_lobby_room_ui()

func _do_host_relay() -> void:
	Net.host_game("relay")
	_lobby_room_ui()

func _lobby_room_ui() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("coop"), 24, 15)
	var code_l := _title_label(DB.l("room_code") + ": ----", 70, 20, Color(1, 0.85, 0.4))
	var players_l := _title_label("", 120, 12)
	var wait_l := _title_label(DB.l("waiting_players"), 160, 11, Color(0.6, 0.65, 0.8))
	Net.player_list_changed.connect(func(ps):
		players_l.text = "\n".join(PackedStringArray(ps.map(func(p): return str(p["name"]) + (" [" + DB.l("host_game") + "]" if p["host"] else "")))))
	Net.lobby_state.connect(func(info):
		code_l.text = DB.l("room_code") + ": " + str(info["code"]))
	# poll code into label now
	await get_tree().create_timer(0.5).timeout
	code_l.text = DB.l("room_code") + ": " + Net.room_code
	players_l.text = "\n".join(PackedStringArray(Net.players.map(func(p): return str(p["name"]) + (" [" + DB.l("host_game") + "]" if p["host"] else ""))))
	if Net.role != Net.Role.OFFLINE:
		_btn(DB.l("start_coop"), 380, func():
			if Net.player_count() >= 1:
				_start_coop(), Color(0.95, 0.7, 0.25), true)
		_btn(DB.l("back"), 436, func():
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
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("join_game") + " LAN", 24, 15)
	var list := _title_label("", 60, 11, Color(0.7, 0.9, 0.6))
	Net.start_discovery()
	Net.game_discovered.connect(func(code, host_name, ip, port):
		list.text += "\n%s (%s) [%s]" % [host_name, code, ip]
		_btn("%s - %s" % [host_name, code], list.text.split("\n").size() * 22.0 + 80.0,
			func(): Net.join_lan(ip, port), Color(0.6, 0.85, 0.5)))
	_title_label(DB.l("enter_ip"), 340, 10, Color(0.6, 0.65, 0.8))
	var ip_edit := LineEdit.new()
	ip_edit.placeholder_text = "192.168.1.5"
	ip_edit.position = Vector2(40, 360)
	ip_edit.size = Vector2(280, 34)
	add_child(ip_edit)
	_btn(DB.l("join_game"), 404, func(): Net.join_lan(ip_edit.text.strip_edges()), Color(0.6, 0.85, 0.5), true)
	_btn(DB.l("back"), 460, func():
		Net.stop_discovery()
		_build_lobby())

func _build_join_relay() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("join_game") + " Online", 24, 15)
	var code_edit := LineEdit.new()
	code_edit.placeholder_text = "0000"
	code_edit.position = Vector2(40, 70)
	code_edit.size = Vector2(280, 34)
	add_child(code_edit)
	_btn(DB.l("join_game"), 116, func(): Net.join_relay(code_edit.text.strip_edges()), Color(0.6, 0.85, 0.5), true)
	var status := _title_label("", 160, 11, Color(0.7, 0.9, 0.6))
	Net.player_list_changed.connect(func(ps):
		status.text = "\n".join(PackedStringArray(ps.map(func(p): return str(p["name"])))))
	_btn(DB.l("back"), 460, _build_lobby)

# ---------------------------------------------------------------- settings & howto
func _build_settings() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("settings"), 26, 17)
	_btn("%s: %s" % [DB.l("language"), SaveManager.get_setting("language", "ar")], 90,
		func():
			SaveManager.set_setting("language", "en" if SaveManager.get_setting("language", "ar") == "ar" else "ar")
			_build_settings())
	_btn("%s: %s" % [DB.l("music"), DB.l("on") if SaveManager.get_setting("music", true) else DB.l("off")], 140,
		func():
			SaveManager.set_setting("music", not bool(SaveManager.get_setting("music", true)))
			_build_settings())
	_btn("%s: %s" % [DB.l("sfx"), DB.l("on") if SaveManager.get_setting("sfx", true) else DB.l("off")], 190,
		func():
			SaveManager.set_setting("sfx", not bool(SaveManager.get_setting("sfx", true)))
			_build_settings())
	_btn("%s: %s" % [DB.l("quality"), str(SaveManager.get_setting("quality", "high"))], 240,
		func():
			SaveManager.set_setting("quality", "low" if str(SaveManager.get_setting("quality", "high")) == "high" else "high")
			_build_settings())
	# player name
	_title_label("Name", 296, 10, Color(0.6, 0.65, 0.8))
	var name_edit := LineEdit.new()
	name_edit.text = str(SaveManager.get_setting("player_name", "Player"))
	name_edit.position = Vector2(40, 312)
	name_edit.size = Vector2(280, 32)
	add_child(name_edit)
	name_edit.text_changed.connect(func(t): SaveManager.set_setting("player_name", t))
	# server url
	_title_label(DB.l("enter_ip") + " (relay)", 352, 10, Color(0.6, 0.65, 0.8))
	var url_edit := LineEdit.new()
	url_edit.text = str(SaveManager.get_setting("server_url", ""))
	url_edit.placeholder_text = "ws://your-server:8080"
	url_edit.position = Vector2(40, 368)
	url_edit.size = Vector2(280, 32)
	add_child(url_edit)
	url_edit.text_changed.connect(func(t): SaveManager.set_setting("server_url", t))
	_btn(DB.l("back"), 430, _build_main)

func _build_howto() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.11)
	bg.size = Vector2(360, 640)
	add_child(bg)
	_title_label(DB.l("how_to"), 26, 17)
	var lines := [DB.l("howto_1"), DB.l("howto_2"), DB.l("howto_3"), DB.l("howto_4"), DB.l("howto_5")]
	var y := 70.0
	for line in lines:
		_title_label(line, y, 11, Color(0.85, 0.88, 1))
		y += 40
	_btn(DB.l("back"), 400, _build_main)
