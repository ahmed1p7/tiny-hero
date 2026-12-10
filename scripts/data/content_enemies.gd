class_name ContentEnemies
extends RefCounted
## Enemy + boss definitions.

func build() -> Array:
	var out: Array = []

	# ---------------- REGULAR ENEMIES ----------------
	out.push_back(_e("slime", "Slime", "الهلام", "slime", 8.0, 22.0, 5.0, 1,
		"hop", 42.0, 0.0, 1.0, 0.04, Color("#8ec548")))
	out.push_back(_e("bat", "Bat", "الخفاش", "bat", 6.0, 58.0, 4.0, 1,
		"sine", 26.0, 25.0, 0.9, 0.03, Color("#9b59d0")))
	out.push_back(_e("skeleton", "Skeleton", "الهيكل العظمي", "skeleton", 15.0, 28.0, 8.0, 2,
		"ranged", 22.0, 55.0, 1.0, 0.05, Color("#b7b3c4")))
	out.push_back(_e("orc", "Orc", "الغول", "orc", 34.0, 30.0, 12.0, 4,
		"charger", 14.0, 115.0, 1.15, 0.06, Color("#5a9e3c")))
	out.push_back(_e("ghost", "Ghost", "الشبح", "ghost", 22.0, 24.0, 10.0, 3,
		"ghost", 12.0, 175.0, 1.0, 0.07, Color("#7ec4e8")))
	out.push_back(_e("warlock", "Warlock", "المشعوذ", "warlock", 20.0, 20.0, 8.0, 5,
		"summoner", 8.0, 235.0, 1.0, 0.09, Color("#e884b4")))

	# ---------------- BOSSES ----------------
	var b1 := _e("spider_queen", "Spider Queen", "ملكة العناكب", "spider_queen", 650.0, 26.0, 18.0, 40,
		"boss", 0.0, 0.0, 3.0, 1.0, Color("#9b59d0"))
	b1.is_boss = true
	b1.boss_patterns = ["dash_charge", "radial_burst", "summon_minions"]
	b1.boss_interval = 3.8
	out.push_back(b1)

	var b2 := _e("sand_golem", "Sand Golem", "غول الرمال", "sand_golem", 1400.0, 22.0, 22.0, 60,
		"boss", 0.0, 0.0, 3.0, 1.0, Color("#e8d19a"))
	b2.is_boss = true
	b2.boss_patterns = ["shockwave", "radial_burst", "summon_minions"]
	b2.boss_interval = 3.6
	out.push_back(b2)

	var b3 := _e("frost_giant", "Frost Giant", "عملاق الصقيع", "frost_giant", 2200.0, 24.0, 24.0, 80,
		"boss", 0.0, 0.0, 3.0, 1.0, Color("#cfeef7"))
	b3.is_boss = true
	b3.boss_patterns = ["ice_volley", "radial_burst", "shockwave"]
	b3.boss_interval = 3.4
	out.push_back(b3)

	var b4 := _e("ancient_dragon", "Ancient Dragon", "التنين القديم", "ancient_dragon", 4200.0, 30.0, 30.0, 150,
		"boss", 0.0, 0.0, 3.2, 1.0, Color("#f28d35"))
	b4.is_boss = true
	b4.boss_patterns = ["spiral_shots", "dash_charge", "radial_burst", "summon_minions", "shockwave"]
	b4.boss_interval = 2.8
	out.push_back(b4)

	return out

static func _e(id: String, n_en: String, n_ar: String, sheet: String, hp: float, speed: float, dmg: float, xp: int,
		behavior: String, weight: float, unlock: float, scl: float, coin: float, color: Color) -> EnemyData:
	var d := EnemyData.new()
	d.id = id
	d.name_en = n_en
	d.name_ar = n_ar
	d.sheet = sheet
	d.hp = hp
	d.speed = speed
	d.damage = dmg
	d.xp = xp
	d.behavior = behavior
	d.weight = weight
	d.unlock_time = unlock
	d.scale = scl
	d.coin_chance = coin
	d.color = color
	return d
