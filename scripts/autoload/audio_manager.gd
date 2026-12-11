extends Node
## AudioManager - pooled SFX players + looping chiptune music.
## Autoload name: AudioManager

const SFX_NAMES := ["hit", "hurt", "die", "pickup", "coin", "levelup", "card",
        "shoot", "explosion", "lightning", "chest", "boss", "evolve", "ui"]
const MUSIC_NAMES := ["music_menu", "music_game"]

var sfx: Dictionary = {}
var music: Dictionary = {}
var _sfx_players: Array = []
var _music_player: AudioStreamPlayer
var _current_track: String = ""

func _ready() -> void:
        for n: String in SFX_NAMES:
                var p: String = "res://assets/audio/" + n + ".wav"
                if ResourceLoader.exists(p):
                        sfx[n] = load(p)
        for n: String in MUSIC_NAMES:
                var p: String = "res://assets/audio/" + n + ".wav"
                if ResourceLoader.exists(p):
                        music[n] = load(p)
        for i in range(10):
                var pl := AudioStreamPlayer.new()
                pl.bus = "Master"
                add_child(pl)
                _sfx_players.append(pl)
        _music_player = AudioStreamPlayer.new()
        _music_player.bus = "Master"
        add_child(_music_player)
        _music_player.finished.connect(_on_music_finished)
        apply_volumes()
        EventBus.sfx_requested.connect(play_sfx)
        EventBus.music_requested.connect(play_music)
        EventBus.music_stopped.connect(stop_music)

func _on_music_finished() -> void:
        if _music_player.stream != null:
                _music_player.play()

func play_sfx(name: String, pitch_jitter: float = 0.08) -> void:
        if not sfx.has(name):
                return
        var vol: float = SaveManager.get_setting("sfx", 0.9)
        if vol <= 0.01:
                return
        var pl: AudioStreamPlayer = null
        for p in _sfx_players:
                if not p.playing:
                        pl = p
                        break
        if pl == null:
                pl = _sfx_players[0]
        pl.stream = sfx[name]
        pl.volume_db = linear_to_db(clampf(vol, 0.001, 1.0))
        pl.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
        pl.play()

func play_music(track: String) -> void:
        if track == _current_track and _music_player.playing:
                return
        if not music.has(track):
                return
        _current_track = track
        _music_player.stream = music[track]
        _music_player.volume_db = linear_to_db(clampf(SaveManager.get_setting("music", 0.7), 0.001, 1.0))
        _music_player.play()

func stop_music() -> void:
        _music_player.stop()
        _current_track = ""

## Stops every pooled SFX player - used when leaving scenes quickly or on
## app exit so no stream playback is still "in use" during teardown.
## Clearing the stream reference releases the internal AudioStreamPlayback.
func stop_all_sfx() -> void:
        for p in _sfx_players:
                p.stop()
                p.stream = null

func apply_volumes() -> void:
        var mv: float = SaveManager.get_setting("music", 0.7)
        if _music_player != null:
                _music_player.volume_db = linear_to_db(clampf(mv, 0.001, 1.0)) if mv > 0.01 else -80.0
                if mv <= 0.01:
                        _music_player.stop()

func set_music_volume(v: float) -> void:
        SaveManager.set_setting("music", v)
        apply_volumes()

func set_sfx_volume(v: float) -> void:
        SaveManager.set_setting("sfx", v)
