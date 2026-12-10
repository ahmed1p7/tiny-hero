class_name ContentShop
extends RefCounted
## Meta shop permanent upgrades (bought with coins, saved forever).

const S = "res://assets/sprites/"

func build() -> Array:
	var out: Array = []
	out.push_back({
		"id": "hp", "icon": S + "icon_p_vitality.png",
		"max_level": 5, "cost": [80, 160, 240, 320, 400],
		"name_en": "Tough Skin", "name_ar": "جلد صلب",
		"desc_en": "+12 max health per level.",
		"desc_ar": "+12 صحة قصوى لكل مستوى.",
		"stat": {"max_hp": 12.0}})
	out.push_back({
		"id": "damage", "icon": S + "icon_p_might.png",
		"max_level": 5, "cost": [100, 200, 300, 400, 500],
		"name_en": "Warrior Blood", "name_ar": "دم المحارب",
		"desc_en": "+4% attack damage per level.",
		"desc_ar": "+4% ضرر الهجوم لكل مستوى.",
		"stat": {"damage_mult": 0.04}})
	out.push_back({
		"id": "xp", "icon": S + "gem.png",
		"max_level": 5, "cost": [120, 240, 360, 480, 600],
		"name_en": "Hungry Mind", "name_ar": "عقل متعطش",
		"desc_en": "+8% experience gain per level.",
		"desc_ar": "+8% كسب خبرة لكل مستوى.",
		"stat": {"xp_mult": 0.08}})
	out.push_back({
		"id": "luck", "icon": S + "icon_p_luck.png",
		"max_level": 5, "cost": [150, 300, 450, 600, 750],
		"name_en": "Golden Charm", "name_ar": "تميمة ذهبية",
		"desc_en": "+4% luck per level (rarer cards, more coins).",
		"desc_ar": "+4% حظ لكل مستوى (بطاقات أندر وعملات أكثر).",
		"stat": {"luck": 0.04}})
	out.push_back({
		"id": "reroll", "icon": S + "icon_reroll.png",
		"max_level": 3, "cost": [200, 400, 700],
		"name_en": "Extra Rerolls", "name_ar": "إعادة إضافية",
		"desc_en": "+1 card reroll per run, per level.",
		"desc_ar": "+1 إعادة اختيار للبطاقات في كل جولة، لكل مستوى.",
		"stat": {"rerolls": 1.0}})
	return out
