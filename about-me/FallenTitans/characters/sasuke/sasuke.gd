extends CharacterData
## Sasuke Uchiha - Sword / Lightning Speedster.


func _init() -> void:
	id = "sasuke"
	display_name = "Sasuke"
	real_name = "Sasuke Uchiha"
	archetype = "Sword / Lightning Speedster"
	bio = "Last loyal son of the Uchiha. Wields the Kusanagi blade, the Chidori, and the Rinnegan's power to swap places with anything in sight."
	win_quote = "You're not even worth my hatred."
	max_health = 980.0
	power = 1.02
	walk_speed = 3.6
	back_speed = 3.1
	jump_velocity = 12.5
	reach = 1.3
	stat_power = 7
	stat_speed = 9
	stat_defense = 5
	stat_range = 7
	stat_technique = 8
	style = "sword"
	ai_profile = "allround"
	bulk = 0.98
	color_primary = Color(0.92, 0.92, 0.95)
	color_secondary = Color(0.12, 0.12, 0.2)
	color_accent = Color(0.48, 0.28, 0.68)
	color_skin = Color(0.96, 0.84, 0.74)
	color_hair = Color(0.08, 0.08, 0.14)
	aura_color = Color(0.6, 0.35, 1.0)
	accessories = PackedStringArray(["hair_duck", "sword", "belt:accent", "eyes_red", "boots:secondary"])
	build_default_normals()
	set_props(light, {"anim": "slash", "fx_color": Color(0.6, 0.8, 1.0)})
	specials = [
		mv("chidori_dash", "Chidori Dash", MoveData.Behavior.DASH_STRIKE, {
			"description": "A screaming lightning-charged thrust that crosses the screen instantly.",
			"anim": "thrust", "startup": 12, "active": 14, "recovery": 22, "dash_speed": 19.0,
			"damage": 115.0, "chip": 0.15, "hitstun": 24, "knockback": Vector2(6.0, 4.0), "knockdown": true,
			"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.0, 0.8), "hitstop": 7,
			"sfx_text": "CHIDORI!", "fx_color": Color(0.5, 0.75, 1.0), "speed_lines": true, "shake": 0.2}),
		mv("fireball", "Fire Style: Fireball Jutsu", MoveData.Behavior.PROJECTILE, {
			"description": "The Uchiha's signature great fireball. Big, slow and two hits.",
			"anim": "hand_sign", "startup": 16, "active": 4, "recovery": 24, "visual": "fireball",
			"proj_speed": 10.0, "proj_size": Vector2(1.3, 1.3), "proj_lifetime": 100, "proj_offset": Vector2(1.0, 1.6), "hits": 2, "hit_interval": 8,
			"damage": 100.0, "chip": 0.15, "hitstun": 20, "knockback": Vector2(3.0, 0), "hitstop": 5,
			"sfx_text": "GOKAKYU!", "fx_color": Color(1.0, 0.45, 0.1)}),
		mv("amenotejikara", "Amenotejikara", MoveData.Behavior.SWAP, {
			"description": "Instantly swaps positions with the opponent and leaves them staggered.",
			"anim": "point", "startup": 6, "active": 2, "recovery": 14,
			"sfx_text": "SWAP!", "fx_color": Color(0.6, 0.35, 1.0)}),
	]
	ultimate = mv("ult", "Indra's Arrow / Susanoo", MoveData.Behavior.STRIKE, {
		"description": "Manifests the purple Perfect Susanoo and looses a screen-splitting lightning arrow.",
		"anim": "slash", "startup": 10, "active": 6, "recovery": 28, "lunge": 4.0, "damage": 40.0,
		"hitbox_offset": Vector2(2.0, 1.3), "hitbox_size": Vector2(3.5, 1.6), "fx_color": Color(0.6, 0.35, 1.0)})
	ultimate_name = "Indra's Arrow"
	ultimate_quote = "I'll carry the hatred of the world alone."
	ultimate_damage = 345.0
	ultimate_beats = [
		{"type": "move_to", "frames": 6, "side": -1.0, "dist": 6.0, "anim": "hand_sign"},
		{"type": "giant", "frames": 45, "kind": "susanoo", "color": Color(0.6, 0.35, 1.0), "scale": 1.2, "cam": "giant", "sfx": "SUSANOO!"},
		{"type": "panels", "frames": 50, "text": "INDRA'S ARROW", "color": Color(0.45, 0.2, 0.8)},
		{"type": "arrow", "frames": 60, "color": Color(0.7, 0.45, 1.0), "dmg": 6.0, "cam": "wide", "sfx": "INDRA!", "anim": "point"},
		{"type": "explosion", "frames": 26, "radius": 4.0, "dmg": 2.0, "color": Color(0.65, 0.4, 1.0), "cam": "wide"},
	]
