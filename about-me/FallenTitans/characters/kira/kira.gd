extends CharacterData
## Light Yagami / Kira (with Ryuk) - Puppet / Trap Tactician.


func _init() -> void:
	id = "kira"
	display_name = "Kira"
	real_name = "Light Yagami (with Ryuk)"
	archetype = "Puppet / Trap Tactician"
	bio = "A prodigy who found a Shinigami's notebook and decided to become the god of a new world. Ryuk floats behind him, apple in hand, enjoying the show."
	win_quote = "Just as planned."
	max_health = 920.0
	power = 0.92
	defense = 0.95
	walk_speed = 3.1
	back_speed = 2.8
	jump_velocity = 11.0
	stat_power = 5
	stat_speed = 6
	stat_defense = 4
	stat_range = 8
	stat_technique = 10
	style = "caster"
	ai_profile = "puppet"
	bulk = 0.92
	color_primary = Color(0.58, 0.47, 0.36)
	color_secondary = Color(0.9, 0.9, 0.88)
	color_accent = Color(0.75, 0.08, 0.1)
	color_skin = Color(0.97, 0.84, 0.74)
	color_hair = Color(0.48, 0.3, 0.16)
	color_eyes = Color(1.0, 0.1, 0.1)
	aura_color = Color(0.9, 0.08, 0.1)
	accessories = PackedStringArray(["hair_messy", "tie:accent", "notebook", "ryuk"])
	build_default_normals()
	specials = [
		mv("ryuk_claw", "Ryuk Shadow Claw Swipe", MoveData.Behavior.SUMMON, {
			"description": "Ryuk appears behind the opponent and rakes them with his claws.",
			"anim": "summon", "startup": 12, "active": 8, "recovery": 20, "visual": "ryuk",
			"summon_offset": Vector2(1.0, 0.0), "summon_delay": 16, "proj_size": Vector2(1.2, 1.8),
			"damage": 85.0, "chip": 0.12, "hitstun": 24, "knockback": Vector2(3.0, 6.0), "knockdown": true, "hitstop": 6,
			"sfx_text": "HYUK HYUK!", "fx_color": Color(0.65, 0.15, 0.85)}),
		mv("apple_trap", "Apple Toss Trap", MoveData.Behavior.TRAP, {
			"description": "Tosses an apple that sits on the floor. Step on it and Ryuk comes for his snack.",
			"anim": "toss", "startup": 10, "active": 2, "recovery": 16, "visual": "apple",
			"proj_speed": 6.0, "proj_rise": 6.0, "proj_gravity": 20.0, "proj_lifetime": 300, "proj_size": Vector2(0.7, 0.7), "proj_offset": Vector2(0.6, 1.4),
			"damage": 60.0, "chip": 0.1, "hitstun": 26, "knockback": Vector2(2.0, 8.0), "launch": true, "hitstop": 6,
			"sfx_text": "CHOMP!", "fx_color": Color(0.9, 0.1, 0.15)}),
		mv("shinigami_eyes", "Shinigami Eyes Counter", MoveData.Behavior.COUNTER, {
			"description": "Sees the attacker's true name. Any hit during the stance is answered by Ryuk.",
			"anim": "counter", "startup": 4, "active": 30, "recovery": 18, "visual": "ryuk",
			"damage": 90.0, "hitstun": 24, "knockback": Vector2(3.5, 6.0), "knockdown": true, "hitstop": 8,
			"sfx_text": "I SEE YOUR NAME!", "fx_color": Color(1.0, 0.1, 0.1)}),
	]
	ultimate = mv("ult", "Delete! Delete! Delete!", MoveData.Behavior.STRIKE, {
		"description": "Locks eyes, then furiously writes the opponent's name in the Death Note while Ryuk laughs. A heart-attack shockwave follows.",
		"anim": "point", "startup": 12, "active": 6, "recovery": 30, "damage": 30.0,
		"hitbox_offset": Vector2(3.5, 1.3), "hitbox_size": Vector2(6.5, 2.0), "fx_color": Color(1, 0.1, 0.1)})
	ultimate_name = "Delete! Delete! Delete!"
	ultimate_quote = "I am justice!"
	ultimate_damage = 320.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "DELETE! DELETE! DELETE!", "color": Color(0.85, 0.05, 0.08)},
		{"type": "write", "frames": 110, "words": ["DELETE!", "DELETE!!", "DELETE!!!", "HYUK HYUK!"], "dmg": 6.0, "cam": "front", "sfx": "BA-DUMP!"},
		{"type": "nightmare", "frames": 10},
		{"type": "wait", "frames": 30, "cam": "wide", "text": "40 seconds later...", "dpose": "knockdown"},
		{"type": "nightmare", "frames": 4, "off": true},
	]
