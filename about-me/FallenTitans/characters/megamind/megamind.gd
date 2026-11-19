extends CharacterData
## Megamind - Gadget Zoner / Trap Setup.


func _init() -> void:
	id = "megamind"
	display_name = "Megamind"
	real_name = "Megamind"
	archetype = "Gadget Zoner / Trap Setup"
	bio = "The blue, big-brained master of all villainy (and occasional heroism). Armed with a dehydration gun, an army of Brainbots and an unrivaled sense of showmanship."
	win_quote = "Presentation is everything!"
	max_health = 930.0
	power = 0.95
	walk_speed = 3.1
	back_speed = 2.9
	jump_velocity = 11.0
	stat_power = 5
	stat_speed = 6
	stat_defense = 4
	stat_range = 9
	stat_technique = 9
	style = "gadget"
	ai_profile = "zoner"
	bulk = 0.95
	head_size = 1.55
	color_primary = Color(0.1, 0.1, 0.14)
	color_secondary = Color(0.08, 0.08, 0.1)
	color_accent = Color(0.12, 0.12, 0.18)
	color_skin = Color(0.35, 0.6, 0.98)
	color_hair = Color(0.2, 0.35, 0.7)
	color_eyes = Color(0.3, 1.0, 0.5)
	aura_color = Color(0.3, 0.65, 1.0)
	accessories = PackedStringArray(["collar:accent", "cape:#111118", "gun", "belt:#9aa6b8", "gloves:#1c1c26"])
	build_default_normals()
	specials = [
		mv("dehydration_gun", "Dehydration Gun", MoveData.Behavior.PROJECTILE, {
			"description": "Zaps the opponent into a tiny blue cube! Cubes can't attack, block or jump for a while.",
			"anim": "cast_one", "startup": 12, "active": 4, "recovery": 24, "visual": "dehydrate",
			"proj_speed": 15.0, "proj_size": Vector2(0.6, 0.5), "proj_lifetime": 70, "status": "cube", "status_frames": 140,
			"damage": 30.0, "hitstun": 12, "knockback": Vector2(0.5, 0), "hitstop": 6,
			"sfx_text": "FWOOMP!", "fx_color": Color(0.3, 0.7, 1.0)}),
		mv("brainbot_swarm", "Brainbot Swarm Drone", MoveData.Behavior.PROJECTILE, {
			"description": "Releases two slow, homing Brainbots that hang in the air and hunt the opponent.",
			"anim": "summon", "startup": 14, "active": 14, "recovery": 18, "visual": "brainbot",
			"proj_speed": 4.0, "proj_homing": 0.08, "proj_lifetime": 180, "proj_count": 2, "proj_spread": 12,
			"proj_size": Vector2(0.6, 0.6), "proj_offset": Vector2(0.6, 1.9),
			"damage": 45.0, "chip": 0.1, "hitstun": 20, "knockback": Vector2(2.0, 0), "hitstop": 4,
			"sfx_text": "BZZT!", "fx_color": Color(0.4, 0.7, 1.0)}),
		mv("de_gun", "De-Gun Plasma Blast", MoveData.Behavior.PROJECTILE, {
			"description": "A fast, heavy plasma shot from the De-Gun.",
			"anim": "cast_one", "startup": 10, "active": 4, "recovery": 20, "visual": "plasma",
			"proj_speed": 18.0, "proj_size": Vector2(0.6, 0.6), "proj_lifetime": 70,
			"damage": 80.0, "chip": 0.12, "hitstun": 20, "knockback": Vector2(4.0, 0), "hitstop": 5,
			"sfx_text": "PEW!", "fx_color": Color(0.3, 0.6, 1.0)}),
	]
	ultimate = mv("ult", "PRESENTATION!", MoveData.Behavior.STRIKE, {
		"description": "A giant holographic Megamind rises from black-and-blue smoke with rock pyrotechnics, followed by an orbital death-ray strike.",
		"anim": "cast_up", "startup": 12, "active": 6, "recovery": 30, "damage": 30.0,
		"hitbox_offset": Vector2(3.0, 1.3), "hitbox_size": Vector2(6.0, 2.0), "fx_color": Color(0.3, 0.65, 1.0)})
	ultimate_name = "PRESENTATION!"
	ultimate_quote = "All that's left is the PRESENTATION!"
	ultimate_damage = 330.0
	ultimate_beats = [
		{"type": "smoke", "frames": 30, "color": Color(0.2, 0.5, 1.0), "cam": "wide", "anim": "cast_up"},
		{"type": "giant", "frames": 45, "kind": "hologram", "color": Color(0.3, 0.75, 1.0), "cam": "giant", "sfx": "BEHOLD!"},
		{"type": "panels", "frames": 50, "text": "PRESENTATION!", "color": Color(0.2, 0.45, 0.95)},
		{"type": "fireworks", "frames": 60, "dmg": 3.0, "cam": "wide", "sfx": ["BWAAANG!", "RAWK!", "KA-POW!"], "anim": "cast_up"},
		{"type": "beam", "frames": 50, "from_sky": true, "width": 0.9, "color": Color(0.4, 0.8, 1.0), "dmg": 5.0, "cam": "high", "sfx": "DEATH RAY!"},
		{"type": "explosion", "frames": 26, "radius": 4.0, "dmg": 2.0, "color": Color(0.4, 0.75, 1.0), "cam": "wide"},
	]
