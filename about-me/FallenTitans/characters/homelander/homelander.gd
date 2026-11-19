extends CharacterData
## Homelander - Zoner / Aerial Bully.


func _init() -> void:
	id = "homelander"
	display_name = "Homelander"
	real_name = "Homelander"
	archetype = "Zoner / Aerial Bully"
	bio = "The most powerful supe on Earth and Vought's star-spangled golden boy. Smiles for the cameras; burns everything when they look away."
	win_quote = "I can do whatever I want."
	max_health = 1000.0
	power = 1.05
	walk_speed = 3.2
	back_speed = 2.8
	jump_velocity = 13.0
	gravity = 30.0
	hover = true
	stat_power = 9
	stat_speed = 7
	stat_defense = 7
	stat_range = 9
	stat_technique = 5
	style = "brawler"
	ai_profile = "zoner"
	height_scale = 1.05
	bulk = 1.15
	color_primary = Color(0.1, 0.15, 0.48)
	color_secondary = Color(0.82, 0.08, 0.1)
	color_accent = Color(1.0, 0.78, 0.2)
	color_skin = Color(0.97, 0.82, 0.7)
	color_hair = Color(0.98, 0.85, 0.45)
	aura_color = Color(1.0, 0.15, 0.1)
	accessories = PackedStringArray(["hair_slick", "cape:secondary", "eagle_pads:gold", "belt:gold", "boots"])
	build_default_normals()
	specials = [
		mv("heat_vision", "Sweeping Heat Vision", MoveData.Behavior.BEAM, {
			"description": "Full-screen red laser stare that sweeps from high to low. Works in the air.",
			"anim": "beam_eyes", "startup": 14, "active": 40, "recovery": 22, "air_ok": true, "visual": "eyes",
			"beam_length": 16.0, "beam_angle": 18.0, "beam_sweep": -30.0, "proj_size": Vector2(0.3, 0.4),
			"damage": 120.0, "hits": 8, "hit_interval": 5, "chip": 0.12, "hitstun": 14, "blockstun": 8, "knockback": Vector2(0.8, 0),
			"hitstop": 2, "sfx_text": "ZZZAAAP!", "fx_color": Color(1.0, 0.12, 0.08)}),
		mv("sonic_clap", "Sonic Clap Shockwave", MoveData.Behavior.PROJECTILE, {
			"description": "A thunderclap that throws a short-range wall of compressed air.",
			"anim": "clap", "startup": 12, "active": 4, "recovery": 24, "visual": "clap_wave",
			"proj_speed": 13.0, "proj_size": Vector2(1.2, 2.0), "proj_lifetime": 30, "proj_offset": Vector2(1.0, 1.4),
			"damage": 70.0, "chip": 0.12, "hitstun": 24, "knockback": Vector2(5.0, 2.0), "hitstop": 6,
			"sfx_text": "KLAP!!", "fx_color": Color(0.8, 0.9, 1.0), "shake": 0.15}),
		mv("eye_beam_dive", "Hovering Eye-Beam Dive", MoveData.Behavior.DIVE, {
			"description": "Hovers, then dives at the opponent with his eyes blazing. Overhead.",
			"anim": "dive", "startup": 12, "active": 28, "recovery": 18, "dash_speed": 14.0, "air_ok": true,
			"damage": 100.0, "chip": 0.15, "hitstun": 22, "knockback": Vector2(3.0, 4.0), "knockdown": true, "height": MoveData.Height.HIGH,
			"hitbox_offset": Vector2(0.7, 1.0), "hitbox_size": Vector2(1.2, 1.2), "hitstop": 6, "sfx_text": "WHOOSH!", "fx_color": Color(1.0, 0.2, 0.15)}),
	]
	ultimate = mv("ult", "I Can Do Whatever I Want", MoveData.Behavior.DASH_STRIKE, {
		"description": "Flies the opponent into the stratosphere, blasts them back down with sustained heat vision and lands on them.",
		"anim": "grab", "startup": 9, "active": 16, "recovery": 26, "dash_speed": 18.0, "damage": 40.0,
		"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.2, 1.3), "fx_color": Color(1, 0.2, 0.1)})
	ultimate_name = "I Can Do Whatever I Want"
	ultimate_quote = "You're nothing. I'm the real hero."
	ultimate_damage = 340.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "I CAN DO WHATEVER I WANT", "color": Color(0.82, 0.08, 0.1)},
		{"type": "lift", "frames": 50, "height": 22.0, "cam": "sky", "dmg": 1.0, "sfx": "UP WE GO!", "anim": "grab"},
		{"type": "move_to", "frames": 8, "side": -1.0, "dist": 2.5, "y": 2.0, "anim": "beam_eyes", "cam": "sky"},
		{"type": "beam", "frames": 70, "eyes": true, "twin": true, "width": 0.22, "color": Color(1.0, 0.1, 0.05), "dmg": 5.0, "cam": "high", "sfx": "ZZZAAAAP!", "anim": "beam_eyes"},
		{"type": "slam", "frames": 22, "dmg": 3.0, "radius": 3.4, "cam": "low", "sfx": "KRA-THOOM!"},
		{"type": "move_to", "frames": 24, "side": 0.0, "y": 0.0, "anim": "stomp", "cam": "wide", "text": "...Smile for the cameras."},
	]
