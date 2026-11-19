extends CharacterData
## Invincible (Mark Grayson) - All-Rounder Rushdown Brawler.


func _init() -> void:
	id = "invincible"
	display_name = "Invincible"
	real_name = "Mark Grayson"
	archetype = "All-Rounder Rushdown Brawler"
	bio = "Half-Viltrumite son of Omni-Man. Raw power, a stubborn heart, and a refusal to stay down no matter how many times the universe breaks him."
	win_quote = "I'm Invincible. Staying down was never an option."
	max_health = 1000.0
	power = 1.05
	walk_speed = 3.6
	back_speed = 2.9
	jump_velocity = 12.5
	hover = true
	stat_power = 8
	stat_speed = 8
	stat_defense = 6
	stat_range = 4
	stat_technique = 6
	style = "brawler"
	ai_profile = "rushdown"
	bulk = 1.08
	color_primary = Color(1.0, 0.8, 0.1)
	color_secondary = Color(0.1, 0.27, 0.78)
	color_accent = Color(0.08, 0.08, 0.1)
	color_skin = Color(0.96, 0.78, 0.64)
	color_hair = Color(0.08, 0.06, 0.06)
	color_eyes = Color(1.0, 0.72, 0.15)
	aura_color = Color(1.0, 0.85, 0.25)
	accessories = PackedStringArray(["mask_top:secondary", "gloves", "boots", "hair_messy:hair"])
	build_default_normals()
	specials = [
		mv("sonic_dash", "Sonic Boom Dash Punch", MoveData.Behavior.DASH_STRIKE, {
			"description": "Breaks the sound barrier with a fist-first dash that blows the opponent across the screen.",
			"anim": "dash_punch", "startup": 12, "active": 16, "recovery": 20, "dash_speed": 17.0,
			"damage": 110.0, "chip": 0.15, "hitstun": 26, "blockstun": 16, "knockback": Vector2(6.5, 3.0), "knockdown": true,
			"hitbox_offset": Vector2(0.9, 1.35), "hitbox_size": Vector2(1.0, 0.8), "hitstop": 7, "meter_gain": 14.0,
			"sfx_text": "KRAKOOM!", "fx_color": Color(1.0, 0.85, 0.3), "speed_lines": true, "shake": 0.2}),
		mv("viltrumite_uppercut", "Viltrumite Uppercut Launcher", MoveData.Behavior.LAUNCHER, {
			"description": "Invulnerable rising uppercut. Anti-air and juggle starter.",
			"anim": "uppercut", "startup": 6, "active": 10, "recovery": 22, "rise_speed": 9.0, "lunge": 3.0,
			"damage": 90.0, "chip": 0.12, "hitstun": 30, "knockback": Vector2(1.5, 13.0), "launch": true, "invuln_frames": 9,
			"hitbox_offset": Vector2(0.7, 1.6), "hitbox_size": Vector2(0.9, 1.2), "hitstop": 7, "sfx_text": "KRAK!", "fx_color": Color(1.0, 0.9, 0.4), "shake": 0.15}),
		mv("aerial_dive", "Aerial Dive Slam", MoveData.Behavior.DIVE, {
			"description": "Rockets up and dives down fist-first. Overhead. Works in the air.",
			"anim": "dive", "startup": 14, "active": 30, "recovery": 18, "dash_speed": 15.0, "air_ok": true,
			"damage": 105.0, "chip": 0.15, "hitstun": 24, "knockback": Vector2(3.0, 5.0), "knockdown": true, "height": MoveData.Height.HIGH,
			"hitbox_offset": Vector2(0.6, 0.9), "hitbox_size": Vector2(1.1, 1.2), "hitstop": 7, "sfx_text": "THOOM!", "fx_color": Color(1.0, 0.8, 0.2), "shake": 0.25}),
	]
	ultimate = mv("ult", "Think, Mark!", MoveData.Behavior.DASH_STRIKE, {
		"description": "Grabs the opponent, drags them to the upper atmosphere and slams them back down into a crater.",
		"anim": "dash_punch", "startup": 10, "active": 16, "recovery": 26, "dash_speed": 18.0, "damage": 40.0,
		"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.2, 1.2), "fx_color": Color(1, 0.85, 0.3), "speed_lines": true})
	ultimate_name = "Think, Mark!"
	ultimate_quote = "You think you can break me? THINK AGAIN!"
	ultimate_damage = 340.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "THINK, MARK!", "color": Color(1.0, 0.8, 0.1)},
		{"type": "lift", "frames": 40, "height": 14.0, "cam": "sky", "dmg": 1.0, "sfx": "WHOOOSH!", "anim": "grab"},
		{"type": "rush", "frames": 42, "hits": 8, "dmg": 3.0, "cam": "close", "sfx": ["POW!", "WHAM!", "KRAK!", "SMASH!"], "anims": ["jab", "hook", "uppercut", "cross"]},
		{"type": "move_to", "frames": 6, "side": -1.0, "y": 1.2, "anim": "air_hammer", "cam": "sky"},
		{"type": "slam", "frames": 24, "dmg": 4.0, "radius": 3.6, "cam": "high", "sfx": "THOOOOM!"},
		{"type": "wait", "frames": 20, "cam": "wide", "anim": "air_hammer"},
	]
