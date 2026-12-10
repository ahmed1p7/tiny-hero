extends Node
## EventBus - global signal hub. All cross-scene communication goes through here.
## Autoload name: EventBus

signal sfx_requested(sfx_name: String)
signal music_requested(track_name: String)
signal music_stopped

signal hp_changed(current: float, maximum: float)
signal xp_changed(level: int, current: int, needed: int)
signal coins_changed(coins: int)
signal kills_changed(kills: int)
signal time_changed(time: float)
signal stats_changed

signal enemy_killed(pos: Vector2, xp_value: int, is_elite: bool)
signal level_up(level: int)
signal chest_picked
signal ability_granted(id: String, new_level: int)
signal evolution_occurred(new_id: String)
signal rerolls_changed(count: int)

signal run_started
signal run_ended(victory: bool)
signal game_paused(paused: bool)

signal boss_spawned(boss_id: String)
signal boss_hp_changed(current: float, maximum: float)
signal boss_died(boss_id: String)

signal shake_requested(strength: float)
signal hit_stop_requested(duration: float)
signal damage_dealt(amount: int, crit: bool)

signal language_changed
signal notify_player(message: String)
