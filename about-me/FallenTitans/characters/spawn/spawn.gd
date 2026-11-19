extends CharacterData
## Spawn (Al Simmons) - Mid-Range Zoner / Mix-up Demon.


func _init() -> void:
	id = "spawn"
	display_name = "Spawn"
	real_name = "Al Simmons"
	archetype = "Mid-Range Zoner / Mix-up Demon"
	bio = "A murdered soldier returned from Hell as a Hellspawn. His living K7-Leetha symbiote suit, chains and cape answer to his will - and to his rage."
	win_quote = "Hell's got a vacancy. Want it?"
	max_health = 1020.0
	power = 1.02
	walk_speed = 3.3
	back_speed = 2.8
	jump_velocity = 12.0
	stat_power = 7
	stat_speed = 7
	stat_defense = 6
	stat_range = 8
	stat_technique = 7
	style = "demon"
	ai_profile = "allround"
	height_scale = 1.04
	bulk = 1.15
	color_primary = Color(0.08, 0.08, 0.1)
	color_secondary = Color(0.75, 0.06, 0.08)
	color_accent = Color(0.3, 1.0, 0.35)
	color_skin = Color(0.08, 0.08, 0.1)
	color_hair = Color(0.08, 0.08, 0.1)
	color_eyes = Color(0.35, 1.0, 0.4)
	aura_color = Color(0.3, 1.0, 0.35)
	accessories = PackedStringArray(["eyes_white:#5cff6a", "cape:secondary", "spikes:accent", "chains", "gloves:secondary", "belt:#e8e2d0", "collar:secondary"])
	build_default_normals()
	specials = [
		mv("hell_chain", "Living Hell-Chain Snare", MoveData.Behavior.PULL, {
			"description": "Hurls a living barbed chain that snares the opponent and drags them in.",
			"anim": "cast_one", "startup": 13, "active": 4, "recovery": 22, "visual": "chain",
			"proj_speed": 18.0, "proj_size": Vector2(0.6, 0.5), "proj_lifetime": 28,
			"damage": 55.0, "chip": 0.1, "hitstun": 34, "knockback": Vector2(0.5, 0), "hitstop": 5,
			"sfx_text": "SHNNK!", "fx_color": Color(0.85, 0.85, 0.95)}),
		mv("necroplasm", "Necroplasm Hellfire Blast", MoveData.Behavior.PROJECTILE, {
			"description": "A two-hit ball of green necroplasmic hellfire.",
			"anim": "cast", "startup": 13, "active": 4, "recovery": 22, "visual": "necroplasm",
			"proj_speed": 11.0, "proj_size": Vector2(0.9, 0.9), "proj_lifetime": 90, "hits": 2, "hit_interval": 8,
			"damage": 90.0, "chip": 0.15, "hitstun": 20, "knockback": Vector2(3.0, 0), "hitstop": 5,
			"sfx_text": "HELLFIRE!", "fx_color": Color(0.3, 1.0, 0.35)}),
		mv("cape_teleport", "Symbiote Cape Shield & Teleport", MoveData.Behavior.TELEPORT, {
			"description": "Wraps himself in his cape, vanishes and reappears behind the opponent with a claw rake.",
			"anim": "claw", "startup": 14, "active": 5, "recovery": 18,
			"damage": 70.0, "chip": 0.12, "hitstun": 22, "knockback": Vector2(3.0, 0),
			"hitbox_offset": Vector2(0.8, 1.3), "hitbox_size": Vector2(1.2, 1.0), "hitstop": 6,
			"sfx_text": "SHRAKK!", "fx_color": Color(0.85, 0.1, 0.12)}),
	]
	ultimate = mv("ult", "Welcome to Hell", MoveData.Behavior.DASH_STRIKE, {
		"description": "Wraps the foe in barbed chains, drags them into Malebolgia's abyss of skulls and green necroplasm, then detonates a hellfire pillar.",
		"anim": "claw", "startup": 10, "active": 14, "recovery": 26, "dash_speed": 14.0, "damage": 40.0,
		"hitbox_offset": Vector2(1.0, 1.3), "hitbox_size": Vector2(1.3, 1.3), "fx_color": Color(0.3, 1.0, 0.35)})
	ultimate_name = "Welcome to Hell"
	ultimate_quote = "I've been there. Your turn."
	ultimate_damage = 345.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "WELCOME TO HELL", "color": Color(0.7, 0.06, 0.08)},
		{"type": "chains", "frames": 40, "dmg": 1.0, "lift": 0.4, "cam": "close", "sfx": "SHNKK!", "anim": "cast"},
		{"type": "tint", "frames": 4, "color": Color(0.5, 1.0, 0.4), "amount": 0.55},
		{"type": "giant", "frames": 30, "kind": "demon", "color": Color(0.3, 1.0, 0.35), "cam": "giant", "sfx": "MALEBOLGIA!"},
		{"type": "summon", "frames": 55, "kind": "skulls", "count": 10, "hits": 6, "dmg": 3.0, "color": Color(0.3, 1.0, 0.3), "cam": "close", "sfx": ["SKREEE!", "BURN!"]},
		{"type": "pillar", "frames": 50, "color": Color(0.3, 1.0, 0.35), "height": 14.0, "lift": 4.0, "dmg": 4.0, "cam": "wide", "sfx": "HELLFIRE!", "anim": "cast_up"},
	]
