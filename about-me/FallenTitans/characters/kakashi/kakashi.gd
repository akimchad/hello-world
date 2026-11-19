extends CharacterData
## Kakashi Hatake - Technical Counter / Copy Ninja.


func _init() -> void:
	id = "kakashi"
	display_name = "Kakashi"
	real_name = "Kakashi Hatake"
	archetype = "Technical Counter / Copy Ninja"
	bio = "The Copy Ninja of the Hidden Leaf. Over a thousand copied jutsu, a lightning blade of his own invention and the space-time warp of Kamui."
	win_quote = "Sorry I'm late. I got lost on the path of life."
	max_health = 980.0
	power = 1.0
	walk_speed = 3.5
	back_speed = 3.0
	jump_velocity = 12.3
	stat_power = 7
	stat_speed = 8
	stat_defense = 6
	stat_range = 7
	stat_technique = 9
	style = "ninja"
	ai_profile = "allround"
	height_scale = 1.03
	bulk = 1.0
	color_primary = Color(0.15, 0.18, 0.32)
	color_secondary = Color(0.32, 0.42, 0.22)
	color_accent = Color(0.12, 0.14, 0.26)
	color_skin = Color(0.96, 0.84, 0.74)
	color_hair = Color(0.86, 0.87, 0.92)
	aura_color = Color(0.45, 0.75, 1.0)
	accessories = PackedStringArray(["hair_silver", "headband_slant:#1d2440", "mask_lower:primary", "vest:secondary", "boots"])
	build_default_normals()
	specials = [
		mv("raikiri", "Lightning Blade (Raikiri)", MoveData.Behavior.DASH_STRIKE, {
			"description": "A chirping blade of lightning driven straight through the opponent.",
			"anim": "thrust", "startup": 12, "active": 14, "recovery": 22, "dash_speed": 18.0,
			"damage": 115.0, "chip": 0.15, "hitstun": 24, "knockback": Vector2(6.0, 4.0), "knockdown": true,
			"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.0, 0.8), "hitstop": 7,
			"sfx_text": "RAIKIRI!", "fx_color": Color(0.6, 0.85, 1.0), "speed_lines": true, "shake": 0.2}),
		mv("mud_wall_dragon", "Earth Style: Mud Wall + Water Dragon", MoveData.Behavior.WALL_PROJECTILE, {
			"description": "Raises a mud wall that eats projectiles, then fires a three-hit water dragon over it.",
			"anim": "hand_sign", "startup": 14, "active": 16, "recovery": 24, "visual": "water_dragon",
			"proj_spread": 14, "proj_speed": 11.0, "proj_size": Vector2(1.3, 1.3), "proj_offset": Vector2(1.6, 1.8),
			"proj_lifetime": 150, "hits": 3, "hit_interval": 6,
			"damage": 100.0, "chip": 0.15, "hitstun": 20, "knockback": Vector2(3.0, 2.0), "hitstop": 4,
			"sfx_text": "WATER DRAGON!", "fx_color": Color(0.3, 0.6, 1.0)}),
		mv("kamui_vortex", "Kamui Space-Time Vortex", MoveData.Behavior.PULL, {
			"description": "A slow Kamui distortion that warps the opponent and drags them inward.",
			"anim": "point", "startup": 16, "active": 4, "recovery": 22, "visual": "kamui",
			"proj_speed": 7.0, "proj_size": Vector2(1.2, 1.2), "proj_lifetime": 60,
			"damage": 60.0, "chip": 0.12, "hitstun": 34, "knockback": Vector2(0.3, 0), "hitstop": 5,
			"sfx_text": "KAMUI!", "fx_color": Color(0.5, 0.35, 0.95)}),
	]
	ultimate = mv("ult", "Dual Mangekyou: Kamui Shuriken", MoveData.Behavior.DASH_STRIKE, {
		"description": "Manifests Susanoo and hurls swirling black-hole Kamui shuriken that warp space around the opponent.",
		"anim": "thrust", "startup": 10, "active": 14, "recovery": 26, "dash_speed": 16.0, "damage": 40.0,
		"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.2, 1.3), "fx_color": Color(0.5, 0.75, 1.0)})
	ultimate_name = "Kamui Shuriken"
	ultimate_quote = "Lend me your power, Obito."
	ultimate_damage = 340.0
	ultimate_beats = [
		{"type": "move_to", "frames": 6, "side": -1.0, "dist": 5.0, "anim": "hand_sign"},
		{"type": "giant", "frames": 40, "kind": "susanoo", "color": Color(0.3, 0.85, 0.75), "cam": "giant", "sfx": "SUSANOO!"},
		{"type": "panels", "frames": 50, "text": "KAMUI SHURIKEN", "color": Color(0.2, 0.5, 0.6)},
		{"type": "vortex", "frames": 75, "count": 3, "dmg": 6.0, "cam": "close", "sfx": ["WARP!", "KAMUI!", "WRRRMMM!"], "anim": "point"},
		{"type": "explosion", "frames": 26, "radius": 3.5, "dmg": 2.0, "color": Color(0.5, 0.35, 0.95), "cam": "wide"},
	]
