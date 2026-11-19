extends CharacterData
## Madara Uchiha - Boss-Tier All-Rounder / Heavy Zoner.


func _init() -> void:
	id = "madara"
	display_name = "Madara"
	real_name = "Madara Uchiha"
	archetype = "Boss-Tier All-Rounder / Heavy Zoner"
	bio = "Legendary co-founder of the Hidden Leaf and the Uchiha's greatest warrior. Fire, Susanoo and meteors - he fights armies alone and expects to win."
	win_quote = "Wake up to reality."
	max_health = 1100.0
	power = 1.1
	defense = 1.05
	walk_speed = 3.1
	back_speed = 2.7
	jump_velocity = 12.0
	reach = 1.1
	stat_power = 10
	stat_speed = 6
	stat_defense = 8
	stat_range = 9
	stat_technique = 7
	style = "ninja"
	ai_profile = "zoner"
	height_scale = 1.06
	bulk = 1.12
	color_primary = Color(0.66, 0.12, 0.1)
	color_secondary = Color(0.15, 0.12, 0.18)
	color_accent = Color(0.78, 0.78, 0.8)
	color_skin = Color(0.95, 0.82, 0.72)
	color_hair = Color(0.07, 0.06, 0.09)
	aura_color = Color(0.35, 0.5, 1.0)
	accessories = PackedStringArray(["hair_long", "armor_plates:primary", "skirt:secondary", "gunbai:accent", "eyes_red", "boots:secondary"])
	build_default_normals()
	set_props(heavy, {"damage": 80.0})
	specials = [
		mv("destroyer_flame", "Majestic Destroyer Flame", MoveData.Behavior.PROJECTILE, {
			"description": "Exhales a towering wall of fire that rolls across the arena.",
			"anim": "hand_sign", "startup": 20, "active": 4, "recovery": 28, "visual": "fire_wall",
			"proj_speed": 8.0, "proj_size": Vector2(2.2, 3.0), "proj_lifetime": 110, "proj_offset": Vector2(1.4, 1.5), "hits": 5, "hit_interval": 6,
			"damage": 140.0, "chip": 0.18, "hitstun": 18, "knockback": Vector2(2.0, 0), "hitstop": 3,
			"sfx_text": "MAJESTIC DESTROYER FLAME!", "fx_color": Color(1.0, 0.45, 0.1)}),
		mv("ribcage_counter", "Susanoo Ribcage Counter", MoveData.Behavior.COUNTER, {
			"description": "A Susanoo ribcage absorbs the blow and a spectral fist answers.",
			"anim": "counter", "startup": 4, "active": 26, "recovery": 18, "visual": "ribcage",
			"damage": 85.0, "hitstun": 24, "knockback": Vector2(5.0, 5.0), "knockdown": true, "hitstop": 8,
			"sfx_text": "", "fx_color": Color(0.4, 0.5, 1.0)}),
		mv("limbo_clone", "Limbo Invisible Clone Knockback", MoveData.Behavior.SUMMON, {
			"description": "An invisible Limbo shadow strikes from behind the opponent, launching them.",
			"anim": "point", "startup": 10, "active": 8, "recovery": 18, "visual": "limbo",
			"summon_offset": Vector2(1.0, 0.0), "summon_delay": 12, "proj_size": Vector2(1.2, 1.8),
			"damage": 90.0, "chip": 0.12, "hitstun": 26, "knockback": Vector2(6.0, 7.0), "launch": true, "hitstop": 6,
			"sfx_text": "LIMBO!", "fx_color": Color(0.35, 0.15, 0.55)}),
	]
	ultimate = mv("ult", "Tengai Shinsei - Shattered Heaven", MoveData.Behavior.STRIKE, {
		"description": "Weaves hand signs with his Susanoo and pulls a meteor from the sky - then a second one right on top of the first.",
		"anim": "hand_sign", "startup": 12, "active": 6, "recovery": 30, "damage": 40.0,
		"hitbox_offset": Vector2(3.0, 1.3), "hitbox_size": Vector2(6.0, 2.0), "fx_color": Color(1, 0.5, 0.15)})
	ultimate_name = "Tengai Shinsei"
	ultimate_quote = "Even if you dodge the first one... how about the second?"
	ultimate_damage = 380.0
	ultimate_beats = [
		{"type": "giant", "frames": 40, "kind": "susanoo", "color": Color(0.35, 0.5, 1.0), "scale": 1.15, "cam": "giant", "sfx": "SUSANOO!", "anim": "hand_sign"},
		{"type": "panels", "frames": 50, "text": "TENGAI SHINSEI", "color": Color(0.7, 0.12, 0.1)},
		{"type": "caption", "frames": 30, "text": "Shattered Heaven.", "cam": "meteor", "anim": "cast_up"},
		{"type": "meteor", "frames": 120, "count": 2, "dmg": 8.0, "cam": "meteor", "sfx": "KRA-THOOOM!", "anim": "cast_up"},
		{"type": "wait", "frames": 20, "cam": "wide"},
	]
