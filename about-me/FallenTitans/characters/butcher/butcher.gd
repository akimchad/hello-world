extends CharacterData
## Billy Butcher - Dirty Brawler / Temp-V Hybrid.


func _init() -> void:
	id = "butcher"
	display_name = "Billy Butcher"
	real_name = "William \"Billy\" Butcher"
	archetype = "Dirty Brawler / Temp-V Hybrid"
	bio = "A foul-mouthed ex-special forces operative with a crowbar, a grudge against every supe alive, and a vial of Temp-V for when fighting fair stops working."
	win_quote = "Diabolical."
	max_health = 960.0
	power = 1.08
	walk_speed = 3.3
	back_speed = 2.7
	jump_velocity = 11.0
	stat_power = 7
	stat_speed = 6
	stat_defense = 5
	stat_range = 6
	stat_technique = 8
	style = "brawler"
	ai_profile = "allround"
	bulk = 1.12
	color_primary = Color(0.18, 0.18, 0.22)
	color_secondary = Color(0.13, 0.11, 0.1)
	color_accent = Color(0.75, 0.1, 0.1)
	color_skin = Color(0.93, 0.76, 0.64)
	color_hair = Color(0.12, 0.09, 0.07)
	aura_color = Color(1.0, 0.75, 0.15)
	accessories = PackedStringArray(["coat:secondary", "beard", "hair_messy", "crowbar"])
	build_default_normals()
	set_props(light, {"damage": 34.0})
	set_props(heavy, {"anim": "swing", "sfx_text": "KRUNCH!", "damage": 76.0})
	specials = [
		mv("crowbar_swing", "Crowbar Brutal Swing", MoveData.Behavior.STRIKE, {
			"description": "A two-handed crowbar haymaker that floors the opponent.",
			"anim": "swing", "startup": 12, "active": 5, "recovery": 20, "lunge": 2.0,
			"damage": 105.0, "chip": 0.15, "hitstun": 26, "knockback": Vector2(4.0, 5.0), "knockdown": true,
			"hitbox_offset": Vector2(1.1, 1.4), "hitbox_size": Vector2(1.4, 1.0), "hitstop": 8, "sfx_text": "KRUNCH!", "fx_color": Color(1.0, 0.85, 0.5), "shake": 0.2}),
		mv("shotgun", "Sawed-Off Shotgun Blast", MoveData.Behavior.PROJECTILE, {
			"description": "Point-blank buckshot. Short range, massive damage.",
			"anim": "shotgun", "startup": 10, "active": 4, "recovery": 26, "visual": "shotgun",
			"proj_speed": 22.0, "proj_size": Vector2(1.4, 0.9), "proj_lifetime": 11, "proj_offset": Vector2(1.0, 1.45),
			"damage": 115.0, "chip": 0.15, "hitstun": 24, "knockback": Vector2(6.0, 3.0), "knockdown": true, "hitstop": 7,
			"sfx_text": "BLAMM!", "fx_color": Color(1.0, 0.6, 0.15), "shake": 0.2}),
		mv("temp_v_burst", "Temp-V Golden Heat Vision", MoveData.Behavior.BEAM, {
			"description": "Temp-V kicks in: a short, brutal burst of golden heat vision.",
			"anim": "beam_eyes", "startup": 15, "active": 24, "recovery": 22, "visual": "eyes",
			"beam_length": 7.5, "proj_size": Vector2(0.3, 0.45), "damage": 95.0, "hits": 5, "hit_interval": 5, "chip": 0.12,
			"hitstun": 14, "knockback": Vector2(1.0, 0), "hitstop": 3, "sfx_text": "ZZRAKK!", "fx_color": Color(1.0, 0.75, 0.1)}),
	]
	ultimate = mv("ult", "Scorched Earth", MoveData.Behavior.DASH_STRIKE, {
		"description": "Injects Temp-V, clashes point-blank with golden eye-beams, then finishes with a crowbar execution.",
		"anim": "swing", "startup": 10, "active": 14, "recovery": 26, "dash_speed": 13.0, "damage": 40.0,
		"hitbox_offset": Vector2(1.0, 1.3), "hitbox_size": Vector2(1.3, 1.3), "fx_color": Color(1, 0.75, 0.15)})
	ultimate_name = "Scorched Earth"
	ultimate_quote = "Oi, supe. Remember me?"
	ultimate_damage = 330.0
	ultimate_beats = [
		{"type": "caption", "frames": 30, "text": "*INJECTS TEMP-V*", "cam": "front", "anim": "point"},
		{"type": "aura", "frames": 4, "color": Color(1.0, 0.75, 0.15)},
		{"type": "panels", "frames": 50, "text": "SCORCHED EARTH", "color": Color(1.0, 0.7, 0.1)},
		{"type": "beam", "frames": 55, "eyes": true, "twin": true, "width": 0.26, "color": Color(1.0, 0.75, 0.1), "dmg": 4.0, "cam": "close", "sfx": "BURN!", "anim": "beam_eyes"},
		{"type": "rush", "frames": 40, "hits": 6, "dmg": 3.0, "cam": "close", "sfx": ["KRUNCH!", "CRACK!", "WHACK!"], "anims": ["swing", "slash", "hook"]},
		{"type": "explosion", "frames": 26, "radius": 2.6, "dmg": 2.0, "color": Color(1.0, 0.6, 0.2), "cam": "wide", "anim": "swing", "sfx": "KRAKK!"},
	]
