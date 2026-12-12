extends RefCounted
class_name ContentWeapons
## 24 weapons, 4 categories x 6. Rarity 0..4 (white/green/blue/purple/red).
##
## Fields:
##   cat: gun | melee | magic | misc
##   dmg, rof (shots per second), cost (energy per shot; melee 0)
##   spread (radians), count (pellets per shot), speed (px/s)
##   pierce (enemies pierced), special: reflect|explode|boomerang|freeze|burn|shock|poison|homing|snake
##   fx: bullet atlas index (see art_fx BULLETS order)

static func build() -> Array:
	var out: Array = []
	var W := func(id, ar, en, cat, dmg, rof, cost, spread, count, speed, pierce, special, fx, sfx="shoot_pistol"):
		out.push_back({
			"id": id, "name": [ar, en], "cat": cat, "dmg": dmg, "rof": rof,
			"cost": cost, "spread": spread, "count": count, "speed": speed,
			"pierce": pierce, "special": special, "fx": fx, "sfx": sfx,
		})

	# ---------------- guns ----------------
	W.call("pistol", "مسدس قديم", "Old Pistol", "gun", 6.0, 4.0, 0.0, 0.05, 1, 300.0, 0, "", 0)
	W.call("smg", "رشاش خفيف", "Light SMG", "gun", 4.0, 9.0, 0.0, 0.16, 1, 320.0, 0, "", 0, "shoot_laser")
	W.call("shotgun", "بندقية خرطوش", "Scatter Shotgun", "gun", 3.5, 1.6, 3.0, 0.42, 5, 260.0, 0, "", 0, "shoot_shotgun")
	W.call("sniper", "قناص الشفق", "Dusk Sniper", "gun", 18.0, 0.9, 6.0, 0.0, 1, 520.0, 3, "", 1, "shoot_laser")
	W.call("rocket", "قاذف الصواريخ", "Rocket Launcher", "gun", 22.0, 0.7, 12.0, 0.03, 1, 240.0, 0, "explode", 4, "shoot_rocket")
	W.call("lasergun", "بندقية الليزر", "Laser Rifle", "gun", 9.0, 5.0, 2.0, 0.0, 1, 460.0, 1, "", 5, "shoot_laser")
	# ---------------- melee ----------------
	W.call("sword", "سيف الحديد", "Iron Sword", "melee", 10.0, 2.6, 0.0, 0.0, 1, 0.0, 0, "reflect", 6, "slash")
	W.call("axe", "فأس الجبار", "War Axe", "melee", 16.0, 1.5, 0.0, 0.0, 1, 0.0, 0, "reflect", 7, "slash")
	W.call("spear", "رمح الطاووس", "Long Spear", "melee", 12.0, 2.0, 0.0, 0.0, 1, 0.0, 0, "", 8, "stab")
	W.call("hammer", "مطرقة الثلج", "Frost Hammer", "melee", 20.0, 1.0, 0.0, 0.0, 1, 0.0, 0, "reflect freeze", 9, "slash")
	W.call("dagger", "خنجر الظل", "Shadow Dagger", "melee", 7.0, 4.2, 0.0, 0.0, 1, 0.0, 0, "", 10, "stab")
	W.call("katana", "كتانا العاصفة", "Storm Katana", "melee", 9.0, 3.4, 0.0, 0.0, 1, 0.0, 0, "reflect shock", 11, "slash")
	# ---------------- magic ----------------
	W.call("wand", "عصا الجليد", "Frost Wand", "magic", 7.0, 3.0, 3.0, 0.08, 1, 280.0, 0, "freeze", 10, "shoot_magic")
	W.call("tome", "كتاب اللهب", "Flame Tome", "magic", 9.0, 2.2, 4.0, 0.05, 1, 260.0, 0, "burn", 3, "shoot_magic")
	W.call("orb", "كرة الفوضى", "Chaos Orb", "magic", 11.0, 1.8, 5.0, 0.0, 1, 220.0, 2, "explode", 2, "shoot_magic")
	W.call("froststaff", "عصا الصقيع", "Blizzard Staff", "magic", 6.0, 4.5, 4.0, 0.25, 2, 300.0, 0, "freeze", 16, "shoot_magic")
	W.call("lightrod", "قضيب الصاعقة", "Lightning Rod", "magic", 8.0, 3.6, 5.0, 0.1, 1, 400.0, 1, "shock", 1, "shoot_laser")
	W.call("lotus", "لوتس السم", "Poison Lotus", "magic", 5.0, 3.0, 4.0, 0.12, 1, 240.0, 0, "poison", 9, "shoot_magic")
	# ---------------- misc ----------------
	W.call("fishgun", "مدفع السمكة", "Fish Gun", "misc", 8.0, 2.5, 2.0, 0.07, 1, 300.0, 0, "", 16, "shoot_pistol")
	W.call("banana", "موزة البومرانج", "Boomerang Banana", "misc", 9.0, 2.0, 2.0, 0.0, 1, 320.0, 1, "boomerang", 12, "shoot_pistol")
	W.call("pan", "مقلاة الحرب", "War Pan", "misc", 14.0, 1.8, 0.0, 0.0, 1, 0.0, 0, "reflect", 17, "slash")
	W.call("umbrella", "مظلة المطر الذهبي", "Golden Umbrella", "misc", 12.0, 2.2, 0.0, 0.0, 1, 0.0, 0, "reflect shield", 6, "slash")
	W.call("seeder", "قاذف البذور", "Seed Shooter", "misc", 6.0, 3.5, 2.0, 0.2, 2, 280.0, 0, "poison", 13, "shoot_magic")
	W.call("catcannon", "مدفع القط", "Cat Cannon", "misc", 10.0, 2.0, 3.0, 0.02, 1, 380.0, 0, "homing", 12, "shoot_rocket")
	return out

## Rarity name/color index per tier.
static func RARITY_COLORS() -> Array:
	return [Color(0.92, 0.92, 0.95), Color(0.4, 0.85, 0.45), Color(0.4, 0.62, 0.95),
			Color(0.65, 0.45, 0.95), Color(0.95, 0.3, 0.35)]

## Apply rarity scaling: +18% dmg and +8% rof per tier above base.
static func scaled(weapon: Dictionary, rarity: int) -> Dictionary:
	var w := weapon.duplicate()
	w["rarity"] = rarity
	w["dmg"] = weapon["dmg"] * (1.0 + 0.18 * rarity)
	w["rof"] = weapon["rof"] * (1.0 + 0.08 * rarity)
	return w

## Merge two weapons: same id & rarity 0..3 -> next rarity of same weapon.
static func can_merge(a: Dictionary, b: Dictionary) -> bool:
	return a["id"] == b["id"] and a["rarity"] == b["rarity"] and a["rarity"] < 4
