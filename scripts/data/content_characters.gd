class_name ContentCharacters
extends RefCounted
## Playable characters definitions.

const S = "res://assets/sprites/"

func build() -> Array:
	var out: Array = []

	var k := CharacterData.new()
	k.id = "knight"
	k.name_en = "Knight"
	k.name_ar = "الفارس"
	k.desc_en = "A balanced warrior. Starts with the Sword. Ultimate: Whirlwind."
	k.desc_ar = "محارب متوازن. يبدأ بسيف. المهارة القصوى: الإعصار."
	k.sheet = "knight"
	k.portrait = S + "portrait_knight.png"
	k.price = 0
	k.start_ability = "sword"
	k.ultimate_id = "ult_whirl"
	k.hp = 110.0
	k.speed = 92.0
	k.bonuses = {"damage_mult": 0.05}
	out.push_back(k)

	var m := CharacterData.new()
	m.id = "mage"
	m.name_en = "Mage"
	m.name_ar = "الساحر"
	m.desc_en = "A glass cannon. Starts with the Fireball. Ultimate: Meteor Storm. +15% area and damage, -15% health."
	m.desc_ar = "مدفع هش. يبدأ بكرة النار. المهارة القصوى: عاصفة النيازك. +15% مساحة وضرر، -15% صحة."
	m.sheet = "mage"
	m.portrait = S + "portrait_mage.png"
	m.price = 500
	m.start_ability = "fireball"
	m.ultimate_id = "ult_meteor"
	m.hp = 80.0
	m.speed = 90.0
	m.bonuses = {"damage_mult": 0.15, "area_mult": 0.15, "max_hp": -15.0}
	out.push_back(m)

	var h := CharacterData.new()
	h.id = "hunter"
	h.name_en = "Hunter"
	h.name_ar = "الصياد"
	h.desc_en = "Fast and deadly. Starts with Arrows. Ultimate: Arrow Rain. +15% move speed, +10% attack speed."
	h.desc_ar = "سريع وفتاك. يبدأ بالسهام. المهارة القصوى: مطر السهام. +15% سرعة حركة، +10% سرعة هجوم."
	h.sheet = "hunter"
	h.portrait = S + "portrait_hunter.png"
	h.price = 800
	h.start_ability = "arrows"
	h.ultimate_id = "ult_rain"
	h.hp = 95.0
	h.speed = 105.0
	h.bonuses = {"speed_mult": 0.15, "cooldown_mult": -0.10}
	out.push_back(h)

	return out
