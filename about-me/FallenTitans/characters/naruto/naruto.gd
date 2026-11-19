extends CharacterData
## Naruto Uzumaki - Rushdown / Clone Mix-up.


func _init() -> void:
	id = "naruto"
	display_name = "Naruto"
	real_name = "Naruto Uzumaki"
	archetype = "Rushdown / Clone Mix-up"
	bio = "The knucklehead ninja of the Hidden Leaf and host of the Nine-Tailed Fox, Kurama. Never gives up, never goes back on his word."
	win_quote = "I never go back on my word - that's my ninja way!"
	max_health = 1000.0
	power = 1.0
	walk_speed = 3.7
	back_speed = 3.0
	jump_velocity = 12.5
	stat_power = 7
	stat_speed = 8
	stat_defense = 6
	stat_range = 6
	stat_technique = 7
	style = "ninja"
	ai_profile = "rushdown"
	bulk = 1.0
	color_primary = Color(1.0, 0.5, 0.1)
	color_secondary = Color(0.1, 0.1, 0.16)
	color_accent = Color(0.12, 0.2, 0.5)
	color_skin = Color(0.98, 0.8, 0.64)
	color_hair = Color(1.0, 0.85, 0.2)
	color_eyes = Color(0.2, 0.5, 1.0)
	aura_color = Color(1.0, 0.75, 0.15)
	accessories = PackedStringArray(["hair_spiky", "headband:accent", "whiskers", "boots:secondary", "belt:secondary"])
	build_default_normals()
	specials = [
		mv("clone_barrage", "Shadow Clone Barrage", MoveData.Behavior.SUMMON, {
			"description": "A shadow clone pops in behind the opponent and lays into them. Great for cross-up pressure.",
			"anim": "hand_sign", "startup": 12, "active": 16, "recovery": 20, "visual": "clone",
			"summon_offset": Vector2(1.0, 0.0), "summon_delay": 14, "proj_size": Vector2(1.2, 1.8), "hits": 3, "hit_interval": 5,
			"damage": 90.0, "chip": 0.12, "hitstun": 20, "knockback": Vector2(2.0, 0), "hitstop": 4,
			"sfx_text": "KAGE BUNSHIN!", "fx_color": Color(1.0, 0.6, 0.15)}),
		mv("rasengan_dash", "Rasengan Dash", MoveData.Behavior.DASH_STRIKE, {
			"description": "Charges a spinning Rasengan and drives it into the opponent. Multi-hit, knockdown.",
			"anim": "rasengan", "startup": 12, "active": 16, "recovery": 22, "dash_speed": 15.0, "hits": 3, "hit_interval": 4,
			"damage": 115.0, "chip": 0.15, "hitstun": 22, "knockback": Vector2(7.0, 5.0), "knockdown": true,
			"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.0, 0.9), "hitstop": 6,
			"sfx_text": "RASENGAN!", "fx_color": Color(0.4, 0.7, 1.0), "speed_lines": true, "shake": 0.2}),
		mv("rasenshuriken", "Wind Style: Rasenshuriken", MoveData.Behavior.PROJECTILE, {
			"description": "Hurls a screaming wind-blade shuriken that shreds on contact for five hits.",
			"anim": "cast_up", "startup": 18, "active": 4, "recovery": 24, "visual": "rasenshuriken",
			"proj_speed": 9.0, "proj_size": Vector2(1.3, 1.3), "proj_lifetime": 110, "proj_offset": Vector2(1.0, 1.7), "hits": 5, "hit_interval": 5,
			"damage": 130.0, "chip": 0.15, "hitstun": 16, "knockback": Vector2(1.5, 0), "hitstop": 3,
			"sfx_text": "RASENSHURIKEN!", "fx_color": Color(0.7, 0.9, 1.0)}),
	]
	ultimate = mv("ult", "Kurama Link: Tailed Beast Bomb", MoveData.Behavior.DASH_STRIKE, {
		"description": "Enters Nine-Tails Chakra Mode, launches an aerial clone combo and blasts a massive Tailed Beast Bomb.",
		"anim": "rasengan", "startup": 10, "active": 16, "recovery": 26, "dash_speed": 17.0, "damage": 40.0,
		"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.2, 1.3), "fx_color": Color(1, 0.75, 0.15), "speed_lines": true})
	ultimate_name = "Kurama Link: Tailed Beast Bomb"
	ultimate_quote = "Let's go, Kurama!"
	ultimate_damage = 350.0
	ultimate_beats = [
		{"type": "aura", "frames": 4, "color": Color(1.0, 0.75, 0.15)},
		{"type": "panels", "frames": 55, "text": "TAILED BEAST BOMB", "color": Color(1.0, 0.55, 0.1)},
		{"type": "lift", "frames": 26, "height": 6.0, "cam": "sky", "dmg": 1.0, "sfx": "UZU!", "anim": "kick"},
		{"type": "summon", "frames": 50, "kind": "clones", "count": 6, "hits": 8, "dmg": 3.0, "color": Color(1.0, 0.7, 0.2), "cam": "close", "sfx": ["MA!", "KI!", "UZUMAKI!", "NARUTO!"]},
		{"type": "slam", "frames": 18, "dmg": 1.0, "radius": 2.4, "cam": "wide", "sfx": "RENDAN!"},
		{"type": "giant", "frames": 30, "kind": "kurama", "color": Color(1.0, 0.6, 0.15), "cam": "giant", "sfx": "GRRROOOAR!"},
		{"type": "orb", "frames": 60, "radius": 2.4, "color": Color(0.55, 0.2, 1.0), "dmg": 5.0, "cam": "wide", "anim": "cast_up", "sfx": "BIJUDAMA!"},
	]
