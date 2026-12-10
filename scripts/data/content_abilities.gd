class_name ContentAbilities
extends RefCounted
## All ability card definitions: 8 active skills, 8 evolutions, 8 passives.
## Add a new skill here + a script in scripts/abilities/ - no core code changes needed.

const S = "res://assets/sprites/"

func build() -> Array:
	var out: Array = []

	# ---------------- ACTIVE SKILLS ----------------
	out.push_back(_a("sword", "active", "Sword", "السيف",
		"A trusty blade that automatically slashes enemies in front of you.",
		"سيف أمين يهاجم الأعداء أمامك تلقائياً.",
		S + "icon_sword.png", "common", 5, 0.9,
		{"damage": 12.0, "radius": 44.0},
		{"damage": 5.0, "radius": 4.0}))

	out.push_back(_a("fireball", "active", "Fireball", "كرة النار",
		"A homing fireball that explodes on impact, burning all nearby foes.",
		"كرة نار تتبع أقرب عدو وتنفجر عند الارتطام.",
		S + "icon_fireball.png", "rare", 5, 1.6,
		{"damage": 18.0, "blast": 38.0, "speed": 180.0},
		{"damage": 8.0, "blast": 5.0}))

	out.push_back(_a("arrows", "active", "Arrows", "السهام",
		"Fires piercing arrows at the nearest enemy.",
		"يطلق سهاماً ثاقبة نحو أقرب عدو.",
		S + "icon_arrows.png", "common", 5, 1.2,
		{"damage": 8.0, "count": 1.0, "pierce": 1.0, "speed": 320.0},
		{"damage": 4.0, "count": 0.5, "pierce": 0.5}))

	out.push_back(_a("lightning", "active", "Lightning", "البرق",
		"Lightning bolts strike random enemies and chain to nearby foes.",
		"صواعق تضرب أعداء عشوائيين وتنتقل بينهم.",
		S + "icon_lightning.png", "epic", 5, 2.0,
		{"damage": 15.0, "strikes": 1.0, "chain": 1.0},
		{"damage": 7.0, "strikes": 0.5, "chain": 0.5}))

	out.push_back(_a("orbit", "active", "Orbit Shield", "درع دوّار",
		"Mystic orbs circle you, smashing anything they touch.",
		"أجرام سحرية تدور حولك وتسحق كل من تلمسه.",
		S + "icon_orbit.png", "rare", 5, 0.0,
		{"damage": 10.0, "orbs": 1.0, "radius": 34.0, "spin": 2.2},
		{"damage": 5.0, "orbs": 0.5, "radius": 4.0}))

	out.push_back(_a("axe", "active", "Throwing Axe", "الفأس القاذفة",
		"A heavy axe hurled skyward that crashes down on enemies.",
		"فأس ثقيل يُقذف نحو السماء ثم يهبط على الأعداء.",
		S + "icon_axe.png", "rare", 5, 1.5,
		{"damage": 26.0},
		{"damage": 12.0}))

	out.push_back(_a("ice", "active", "Frost Ring", "حلقة الصقيع",
		"A freezing wave erupts from you, chilling enemies to a crawl.",
		"موجة تجميد تنبعث منك وتبطئ الأعداء.",
		S + "icon_ice.png", "common", 5, 3.0,
		{"damage": 10.0, "radius": 56.0, "slow": 0.45, "slow_time": 2.0},
		{"damage": 5.0, "radius": 9.0}))

	out.push_back(_a("poison", "active", "Poison Trail", "أثر السم",
		"Leaves toxic pools behind you that melt enemies over time.",
		"يترك برك سمية خلفك تصهر الأعداء مع الوقت.",
		S + "icon_poison.png", "common", 5, 2.4,
		{"damage": 7.0, "size": 22.0, "life": 4.0},
		{"damage": 3.0, "size": 4.0}))

	# ---------------- EVOLUTIONS ----------------
	out.push_back(_a("sword_ev", "active", "Iron Wave", "الموجة الفولاذية",
		"EVOLVED: a huge steel slash that also launches a cutting wave.",
		"مُطور: ضربة فولاذية هائلة تطلق موجة قاطعة.",
		S + "icon_sword_ev.png", "legendary", 1, 0.75,
		{"damage": 22.0, "radius": 60.0, "wave_damage": 26.0, "wave_speed": 270.0},
		{}))
	out.push_back(_a("fireball_ev", "active", "Meteor", "النيزك",
		"EVOLVED: meteors rain from the sky in massive explosions.",
		"مُطور: نيازك تمطر من السماء بانفجارات هائلة.",
		S + "icon_fireball_ev.png", "legendary", 1, 1.3,
		{"damage": 36.0, "blast": 58.0, "count": 2.0},
		{}))
	out.push_back(_a("arrows_ev", "active", "Arrow Storm", "عاصفة الأسهم",
		"EVOLVED: arrows fire in every direction at once.",
		"مُطور: سهام تنطلق في كل الاتجاهات دفعة واحدة.",
		S + "icon_arrows_ev.png", "legendary", 1, 0.95,
		{"damage": 11.0, "count": 7.0, "pierce": 4.0, "speed": 340.0},
		{}))
	out.push_back(_a("lightning_ev", "active", "Judgment", "صاعقة القصاص",
		"EVOLVED: relentless thunder chains across the battlefield.",
		"مُطور: رعد لا يرحم يتسلسل عبر ساحة المعركة.",
		S + "icon_lightning_ev.png", "legendary", 1, 1.5,
		{"damage": 24.0, "strikes": 3.0, "chain": 5.0},
		{}))
	out.push_back(_a("orbit_ev", "active", "Aegis Orbit", "درع إيجيس",
		"EVOLVED: four blazing orbs guard you day and night.",
		"مُطور: أربعة أجرام ملتهبة تحرسك ليل نهار.",
		S + "icon_orbit_ev.png", "legendary", 1, 0.0,
		{"damage": 20.0, "orbs": 4.0, "radius": 46.0, "spin": 3.4},
		{}))
	out.push_back(_a("axe_ev", "active", "Reaper Axes", "مناجل الحاصد",
		"EVOLVED: two cursed axes orbit you forever, reaping all.",
		"مُطور: فأسان ملعونان يدوران حولك للأبد يحصدان كل شيء.",
		S + "icon_axe_ev.png", "legendary", 1, 0.0,
		{"damage": 32.0, "orbs": 2.0, "radius": 70.0, "spin": 3.0},
		{}))
	out.push_back(_a("ice_ev", "active", "Frost Nova", "انفجار الصقيع",
		"EVOLVED: a great nova freezes everything around you solid.",
		"مُطور: انفجار عظيم يجمّد كل شيء حولك.",
		S + "icon_ice_ev.png", "legendary", 1, 2.2,
		{"damage": 22.0, "radius": 84.0, "slow": 0.25, "slow_time": 3.0},
		{}))
	out.push_back(_a("poison_ev", "active", "Plague Swamp", "مستنقع الطاعون",
		"EVOLVED: vast plague pools that pull enemies into the rot.",
		"مُطور: برك طاعون واسعة تسحب الأعداء إلى العفن.",
		S + "icon_poison_ev.png", "legendary", 1, 1.7,
		{"damage": 13.0, "size": 36.0, "life": 5.0, "pull": 40.0},
		{}))

	# link evolutions
	var pairs := {
		"sword": ["sword_ev", "p_might"],
		"fireball": ["fireball_ev", "p_area"],
		"arrows": ["arrows_ev", "p_haste"],
		"lightning": ["lightning_ev", "p_luck"],
		"orbit": ["orbit_ev", "p_vitality"],
		"axe": ["axe_ev", "p_boots"],
		"ice": ["ice_ev", "p_regen"],
		"poison": ["poison_ev", "p_magnet"],
	}
	for a in out:
		if pairs.has(a.id):
			a.evolve_to = pairs[a.id][0]
			a.evolve_req = pairs[a.id][1]
		if a.id.ends_with("_ev") or a.id in ["ult_whirl", "ult_meteor", "ult_rain"]:
			a.is_evolved = a.id.ends_with("_ev")

	# ---------------- PASSIVES ----------------
	out.push_back(_p("p_might", "Might", "القوة", "+8% attack damage per level.",
		"زيادة ضرر الهجوم بنسبة 8% لكل مستوى.",
		S + "icon_p_might.png", "common", 5, {"damage_mult": 0.08}))
	out.push_back(_p("p_haste", "Haste", "السرعة الهجومية", "+7% attack speed per level.",
		"زيادة سرعة الهجوم بنسبة 7% لكل مستوى.",
		S + "icon_p_haste.png", "common", 5, {"cooldown_mult": -0.07}))
	out.push_back(_p("p_boots", "Swift Boots", "حذاء الخفة", "+6% movement speed per level.",
		"زيادة سرعة الحركة بنسبة 6% لكل مستوى.",
		S + "icon_p_boots.png", "common", 5, {"speed_mult": 0.06}))
	out.push_back(_p("p_vitality", "Vitality", "الحياة", "+15 max health per level.",
		"زيادة الصحة القصوى 15 لكل مستوى.",
		S + "icon_p_vitality.png", "common", 5, {"max_hp": 15.0}))
	out.push_back(_p("p_regen", "Regeneration", "التجدد", "Restore +0.5 health per second per level.",
		"استعادة 0.5 من الصحة كل ثانية لكل مستوى.",
		S + "icon_p_regen.png", "rare", 5, {"regen": 0.5}))
	out.push_back(_p("p_magnet", "Magnet", "المغناطيس", "+20% pickup range per level.",
		"زيادة مدى الالتقاط 20% لكل مستوى.",
		S + "icon_p_magnet.png", "common", 5, {"magnet_mult": 0.20}))
	out.push_back(_p("p_area", "Aura Size", "هالة الاتساع", "+9% area of effect per level.",
		"زيادة مساحة التأثير 9% لكل مستوى.",
		S + "icon_p_area.png", "rare", 5, {"area_mult": 0.09}))
	out.push_back(_p("p_luck", "Luck", "الحظ", "+7% luck: better card rarities and more coins.",
		"زيادة الحظ 7%: بطاقات أندر وعملات أكثر.",
		S + "icon_p_luck.png", "rare", 5, {"luck": 0.07}))

	return out

static func _a(id: String, kind: String, n_en: String, n_ar: String, d_en: String, d_ar: String, icon: String, rarity: String, max_lv: int, cd: float, base: Dictionary, growth: Dictionary) -> AbilityData:
	var a := AbilityData.new()
	a.id = id
	a.kind = kind
	a.name_en = n_en
	a.name_ar = n_ar
	a.desc_en = d_en
	a.desc_ar = d_ar
	a.icon_path = icon
	a.rarity = rarity
	a.max_level = max_lv
	a.cooldown = cd
	a.base = base
	a.growth = growth
	return a

static func _p(id: String, n_en: String, n_ar: String, d_en: String, d_ar: String, icon: String, rarity: String, max_lv: int, stats: Dictionary) -> AbilityData:
	var a := _a(id, "passive", n_en, n_ar, d_en, d_ar, icon, rarity, max_lv, 0.0, stats, stats)
	a.growth = {}
	for k in stats.keys():
		a.growth[k] = stats[k]
	return a
