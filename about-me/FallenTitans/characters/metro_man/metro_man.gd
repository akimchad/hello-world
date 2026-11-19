extends CharacterData
## Metro Man - Hyper-Speed / Overwhelming Powerhouse.


func _init() -> void:
	id = "metro_man"
	display_name = "Metro Man"
	real_name = "Metro Man (Music Man)"
	archetype = "Hyper-Speed / Overwhelming Powerhouse"
	bio = "Metro City's flawless defender: faster than light, stronger than steel, and quietly wondering whether he'd rather be making music."
	win_quote = "And that's how it's done, Metro City."
	max_health = 1020.0
	power = 1.05
	walk_speed = 3.9
	back_speed = 3.2
	jump_velocity = 13.0
	gravity = 32.0
	hover = true
	stat_power = 9
	stat_speed = 10
	stat_defense = 7
	stat_range = 6
	stat_technique = 5
	style = "brawler"
	ai_profile = "rushdown"
	height_scale = 1.07
	bulk = 1.2
	color_primary = Color(0.96, 0.96, 0.98)
	color_secondary = Color(0.18, 0.42, 0.95)
	color_accent = Color(1.0, 0.82, 0.2)
	color_skin = Color(0.95, 0.78, 0.65)
	color_hair = Color(0.32, 0.2, 0.12)
	aura_color = Color(0.4, 0.75, 1.0)
	accessories = PackedStringArray(["hair_pompadour", "cape:secondary", "emblem:accent", "boots", "gloves", "belt:accent"])
	build_default_normals()
	set_props(light, {"startup": 4})
	specials = [
		mv("afterimage_combo", "Super-Speed Afterimage Combo", MoveData.Behavior.DASH_STRIKE, {
			"description": "Moves so fast he leaves afterimages, landing five hits in a blink.",
			"anim": "jab", "startup": 8, "active": 20, "recovery": 20, "dash_speed": 16.0, "hits": 5, "hit_interval": 4,
			"damage": 110.0, "chip": 0.15, "hitstun": 18, "knockback": Vector2(1.5, 0), "hitbox_offset": Vector2(0.7, 1.3), "hitbox_size": Vector2(1.2, 1.2),
			"hitstop": 3, "sfx_text": "FWOOSH!", "fx_color": Color(0.5, 0.8, 1.0), "speed_lines": true}),
		mv("laser_sweep", "Laser Vision Sweep", MoveData.Behavior.BEAM, {
			"description": "Twin laser-vision sweep from high to low. Works in the air.",
			"anim": "beam_eyes", "startup": 12, "active": 28, "recovery": 20, "air_ok": true, "visual": "eyes",
			"beam_length": 14.0, "beam_angle": 15.0, "beam_sweep": -25.0, "proj_size": Vector2(0.3, 0.4),
			"damage": 90.0, "hits": 6, "hit_interval": 5, "chip": 0.12, "hitstun": 14, "knockback": Vector2(0.8, 0),
			"hitstop": 2, "sfx_text": "ZZZT!", "fx_color": Color(0.35, 0.7, 1.0)}),
		mv("sonic_clap", "Sonic Boom Clap", MoveData.Behavior.PROJECTILE, {
			"description": "Claps hard enough to launch a sonic boom down the screen.",
			"anim": "clap", "startup": 12, "active": 4, "recovery": 22, "visual": "clap_wave",
			"proj_speed": 14.0, "proj_size": Vector2(1.0, 1.8), "proj_lifetime": 60, "proj_offset": Vector2(1.0, 1.4),
			"damage": 75.0, "chip": 0.12, "hitstun": 22, "knockback": Vector2(4.0, 2.0), "hitstop": 5,
			"sfx_text": "KA-CLAP!", "fx_color": Color(0.8, 0.9, 1.0)}),
	]
	ultimate = mv("ult", "Midlife Crisis Epiphany", MoveData.Behavior.DASH_STRIKE, {
		"description": "Freezes time, casually reads a book, and delivers 50 unseen strikes that all detonate when time resumes.",
		"anim": "jab", "startup": 8, "active": 14, "recovery": 26, "dash_speed": 20.0, "damage": 30.0,
		"hitbox_offset": Vector2(0.8, 1.3), "hitbox_size": Vector2(1.3, 1.3), "fx_color": Color(0.5, 0.8, 1.0), "speed_lines": true})
	ultimate_name = "Midlife Crisis Epiphany"
	ultimate_quote = "Sorry, I was in the middle of a chapter."
	ultimate_damage = 350.0
	ultimate_beats = [
		{"type": "time_freeze", "frames": 12},
		{"type": "caption", "frames": 70, "text": "*casually reads a book*", "cam": "front", "anim": "write", "dpose": "hitstun"},
		{"type": "rush", "frames": 75, "hits": 50, "dmg": 5.0, "cam": "close", "sfx": "", "anims": ["jab", "cross", "kick", "hook", "uppercut"]},
		{"type": "move_to", "frames": 30, "side": -1.0, "dist": 2.5, "anim": "write", "cam": "wide", "text": "...and time resumes."},
		{"type": "time_freeze", "frames": 6, "off": true},
		{"type": "explosion", "frames": 30, "radius": 5.0, "dmg": 4.0, "color": Color(0.6, 0.85, 1.0), "cam": "wide", "sfx": "BA-BA-BA-BOOOM!"},
	]
