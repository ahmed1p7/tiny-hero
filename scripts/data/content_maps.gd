class_name ContentMaps
extends RefCounted
## Map definitions.

const S = "res://assets/sprites/"

func build() -> Array:
        var out: Array = []

        var f := MapData.new()
        f.id = "forest"
        f.name_en = "Whispering Forest"
        f.name_ar = "الغابة الهمّاسة"
        f.desc_en = "Green woods full of slimes and bats. A cozy place to die."
        f.desc_ar = "غابة خضراء مليئة بالهلام والخفافيش."
        f.thumb = S + "map_forest.png"
        f.price = 0
        f.ground_tex = "ground_forest"
        f.tint = Color(1.0, 1.0, 0.96)
        f.decor = ["prop_tree", "prop_tree2", "prop_rock", "prop_bush", "prop_flower_r", "prop_flower_b", "prop_tuft"]
        f.decor_per_thousand = 9
        f.landmarks = ["lm_forest_tree", "lm_forest_obelisk", "lm_forest_ruins", "lm_forest_gate", "lm_forest_shroom"]
        f.dusk_tint = Color(1.06, 0.88, 0.72)
        f.night_tint = Color(0.44, 0.52, 0.78)
        f.enemies = [
                {"id": "slime", "weight": 42}, {"id": "bat", "weight": 26},
                {"id": "skeleton", "weight": 22}, {"id": "orc", "weight": 14},
                {"id": "ghost", "weight": 12}, {"id": "warlock", "weight": 8}]
        f.boss_id = "spider_queen"
        out.push_back(f)

        var d := MapData.new()
        d.id = "desert"
        d.name_en = "Scorched Desert"
        d.name_ar = "الصحراء المحترقة"
        d.desc_en = "Fast orc packs under a merciless sun."
        d.desc_ar = "مجموعات غيلان سريعة تحت شمس لا ترحم."
        d.thumb = S + "map_desert.png"
        d.price = 300
        d.ground_tex = "ground_desert"
        d.tint = Color(1.06, 0.98, 0.88)
        d.decor = ["prop_cactus", "prop_cactus2", "prop_rock2", "prop_skullpile", "prop_deadtree"]
        d.decor_per_thousand = 6
        d.landmarks = ["lm_desert_ruins", "lm_desert_obelisk", "lm_desert_gate", "lm_desert_cave"]
        d.dusk_tint = Color(1.18, 0.78, 0.58)
        d.night_tint = Color(0.40, 0.46, 0.70)
        d.enemies = [
                {"id": "slime", "weight": 26}, {"id": "bat", "weight": 20},
                {"id": "skeleton", "weight": 24}, {"id": "orc", "weight": 26},
                {"id": "ghost", "weight": 10}, {"id": "warlock", "weight": 8}]
        d.boss_id = "sand_golem"
        d.speed_mult = 1.1
        out.push_back(d)

        var i := MapData.new()
        i.id = "ice"
        i.name_en = "Frozen Hollow"
        i.name_ar = "الجوف المتجمد"
        i.desc_en = "Sluggish but armored horrors in the biting cold."
        i.desc_ar = "أهوال بطيئة مدرّعة في برد قارص."
        i.thumb = S + "map_ice.png"
        i.price = 600
        i.ground_tex = "ground_ice"
        i.tint = Color(0.92, 0.97, 1.08)
        i.decor = ["prop_icepike", "prop_icepike2", "prop_crystal", "prop_rock", "prop_deadtree"]
        i.decor_per_thousand = 7
        i.landmarks = ["lm_ice_cave", "lm_ice_monolith", "lm_ice_gate"]
        i.dusk_tint = Color(0.86, 0.84, 1.05)
        i.night_tint = Color(0.38, 0.48, 0.92)
        i.enemies = [
                {"id": "slime", "weight": 24}, {"id": "bat", "weight": 16},
                {"id": "skeleton", "weight": 20}, {"id": "orc", "weight": 18},
                {"id": "ghost", "weight": 24}, {"id": "warlock", "weight": 18}]
        i.boss_id = "frost_giant"
        i.hp_mult = 1.3
        i.speed_mult = 0.92
        out.push_back(i)

        return out
