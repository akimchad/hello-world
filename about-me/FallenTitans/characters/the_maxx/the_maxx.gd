extends CharacterData
## The Maxx - Heavy Grappler / Brawler.


func _init() -> void:
	id = "the_maxx"
	display_name = "The Maxx"
	real_name = "The Maxx"
	archetype = "Heavy Grappler / Brawler"
	bio = "A homeless hulk in a purple suit who slips between a grimy city alley and the Outback, a dreamscape where he is the mighty protector of the Leopard Queen."
	win_quote = "Looks like the Outback wins again."
	max_health = 1100.0
	power = 1.1
	defense = 1.05
	walk_speed = 2.9
	back_speed = 2.4
	jump_velocity = 11.0
	gravity = 35.0
	weight = 1.4
	reach = 1.15
	stat_power = 9
	stat_speed = 4
	stat_defense = 8
	stat_range = 6
	stat_technique = 4
	style = "claw"
	ai_profile = "grappler"
	height_scale = 1.12
	bulk = 1.5
	head_size = 0.95
	color_primary = Color(0.46, 0.2, 0.62)
	color_secondary = Color(0.46, 0.2, 0.62)
	color_accent = Color(1.0, 0.82, 0.15)
	color_skin = Color(0.46, 0.2, 0.62)
	color_hair = Color(0.3, 0.12, 0.42)
	color_eyes = Color(1, 1, 1)
	aura_color = Color(1.0, 0.75, 0.2)
	accessories = PackedStringArray(["eyes_white", "claws:accent", "maxx_jaw", "cowl_ears:primary"])
	build_default_normals()
	set_props(heavy, {"damage": 80.0, "sfx_text": "SKRASH!"})
	specials = [
		mv("leaping_claw", "Outback Leaping Claw Slam", MoveData.Behavior.DIVE, {
			"description": "Leaps high and comes down claws-first. Overhead. Works in the air.",
			"anim": "dive", "startup": 12, "active": 26, "recovery": 20, "dash_speed": 13.0, "air_ok": true,
			"damage": 110.0, "chip": 0.15, "hitstun": 24, "knockback": Vector2(3.0, 5.0), "knockdown": true, "height": MoveData.Height.HIGH,
			"hitbox_offset": Vector2(0.7, 0.9), "hitbox_size": Vector2(1.3, 1.3), "hitstop": 7, "sfx_text": "SHRANG!", "fx_color": Color(1.0, 0.8, 0.2), "shake": 0.25}),
		mv("vine_grab", "Jungle Vine Grab", MoveData.Behavior.PULL, {
			"description": "Lashes out an Outback vine that snares the opponent and drags them into grab range.",
			"anim": "cast_one", "startup": 14, "active": 4, "recovery": 24, "proj_speed": 16.0, "proj_lifetime": 30, "proj_size": Vector2(0.6, 0.5),
			"visual": "vine", "damage": 50.0, "chip": 0.1, "hitstun": 30, "knockback": Vector2(0.5, 0), "hitstop": 5,
			"sfx_text": "SNAKK!", "fx_color": Color(0.4, 0.9, 0.3)}),
		mv("berserker_lariat", "Unstoppable Berserker Lariat", MoveData.Behavior.DASH_STRIKE, {
			"description": "A spinning, armored multi-hit lariat that bulldozes through two attacks.",
			"anim": "lariat", "startup": 10, "active": 22, "recovery": 22, "dash_speed": 9.0, "hits": 4, "hit_interval": 5, "armor_hits": 2,
			"damage": 120.0, "chip": 0.15, "hitstun": 18, "knockback": Vector2(2.0, 0), "hitbox_offset": Vector2(0.4, 1.3), "hitbox_size": Vector2(2.0, 0.9),
			"hitstop": 4, "sfx_text": "WHAM!", "fx_color": Color(1.0, 0.8, 0.3)}),
	]
	ultimate = mv("ult", "The Outback Unleashed", MoveData.Behavior.DASH_STRIKE, {
		"description": "Rips open a comic-panel rift into the Outback; a swarm of Isz pile on before a giant claw smash.",
		"anim": "claw", "startup": 10, "active": 14, "recovery": 28, "dash_speed": 12.0, "damage": 40.0,
		"hitbox_offset": Vector2(1.0, 1.3), "hitbox_size": Vector2(1.4, 1.4), "fx_color": Color(1, 0.8, 0.2)})
	ultimate_name = "The Outback Unleashed"
	ultimate_quote = "Welcome to MY world."
	ultimate_damage = 360.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "THE OUTBACK UNLEASHED", "color": Color(1.0, 0.7, 0.15)},
		{"type": "tint", "frames": 4, "color": Color(1.0, 0.75, 0.25), "amount": 0.55},
		{"type": "giant", "frames": 30, "kind": "rift", "color": Color(1.0, 0.6, 0.15), "cam": "wide", "sfx": "RRRRIP!"},
		{"type": "summon", "frames": 72, "kind": "isz", "count": 12, "hits": 9, "dmg": 4.0, "cam": "close", "sfx": ["NIBBLE!", "ISZ!", "CHOMP!", "SKREE!"]},
		{"type": "move_to", "frames": 6, "side": -1.0, "anim": "claw"},
		{"type": "explosion", "frames": 30, "radius": 4.0, "dmg": 3.0, "color": Color(1.0, 0.8, 0.25), "cam": "wide", "anim": "claw", "sfx": "SKRAKA-THOOM!"},
	]
