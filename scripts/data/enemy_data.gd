class_name EnemyData
extends Resource
## Data-driven definition of one enemy type or boss.

var id: String
var name_en: String
var name_ar: String
var sheet: String          # sprite sheet id in SpriteDB
var hp: float = 10.0
var speed: float = 25.0
var damage: float = 5.0
var xp: int = 1
var behavior: String = "chase"   # chase|hop|sine|ranged|charger|ghost|summoner
var weight: float = 10.0        # spawn weight
var unlock_time: float = 0.0    # seconds into the run before it appears
var scale: float = 1.0
var coin_chance: float = 0.05
var color: Color = Color.WHITE  # particle / tint accent
var is_boss: bool = false
var boss_patterns: Array = []   # array of pattern names for boss.gd
var boss_interval: float = 4.5  # seconds between boss attacks
