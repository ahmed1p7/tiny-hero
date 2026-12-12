extends Node
## AudioManager autoload - pooled SFX + looping music with dynamic boss switch.

var _sfx_pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer = null
var _current_track: String = ""

const SFX_DIR := "res://assets/audio/"
const SFX_KEYS := [
	"shoot_pistol", "shoot_shotgun", "shoot_laser", "shoot_magic", "shoot_rocket",
	"slash", "stab", "hit_impact", "hit_crit", "explosion_small", "explosion_big",
	"enemy_die", "boss_roar", "boss_phase", "pickup_coin", "pickup_weapon", "pickup_gem",
	"chest_open", "door_open", "door_locked", "freeze", "burn", "shock", "roll",
	"player_hurt", "player_die", "heal", "skill_cast", "skill_shield", "skill_arrow",
	"skill_fireball", "skill_turret", "ui_click", "ui_hover", "levelup", "shop_buy",
	"revive", "step_dirt", "step_snow", "step_metal",
]
const QUIET := {"step_dirt": 0.35, "step_snow": 0.35, "step_metal": 0.35,
	"ui_hover": 0.4, "ui_click": 0.6, "pickup_coin": 0.7}

func _ready() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.push_back(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	EventBus.sfx_requested.connect(play)
	EventBus.music_requested.connect(play_music)

func _exit_tree() -> void:
	# Stop every stream before the process quits: a player that is still playing
	# keeps its AudioStreamPlayback alive (Ogg playback objects + the .ogg resource
	# itself), which Godot then reports as "ObjectDB instances leaked at exit" and
	# "N resources still in use at exit".
	_release_streams()

func play(key: String) -> void:
	if not SaveManager.get_setting("sfx", true):
		return
	if not SFX_KEYS.has(key):
		return
	var path := SFX_DIR + key + ".wav"
	if not ResourceLoader.exists(path):
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = load(path)
			p.volume_db = linear_to_db(float(QUIET.get(key, 1.0)))
			p.play()
			return
	# all busy: steal the first
	_sfx_pool[0].stream = load(path)
	_sfx_pool[0].play()

func play_music(track: String) -> void:
	if _current_track == track and _music.playing:
		return
	_current_track = track
	if track == "" or not SaveManager.get_setting("music", true):
		_music.stop()
		return
	var path := SFX_DIR + track + ".ogg"
	if not ResourceLoader.exists(path):
		path = SFX_DIR + track + ".wav"
	if not ResourceLoader.exists(path):
		return
	_music.stream = load(path)
	if _music.stream is AudioStreamOggVorbis:
		_music.stream.loop = true
	elif _music.stream is AudioStreamWAV:
		_music.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_music.volume_db = -6.0
	_music.play()

func stop_music() -> void:
	_current_track = ""
	_music.stop()

func stop_all_sfx() -> void:
	for p in _sfx_pool:
		p.stop()

func _release_streams() -> void:
	stop_music()
	stop_all_sfx()
	# Dropping the stream refs lets the audio server free the playback objects
	# and release the .ogg resources before shutdown.
	_music.stream = null
	for p in _sfx_pool:
		p.stream = null
