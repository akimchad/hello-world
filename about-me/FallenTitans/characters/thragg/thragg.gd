extends CharacterData
## Thragg, Grand Regent of Viltrum - Brutal Heavy Rushdown / Juggernaut.


func _init() -> void:
	id = "thragg"
	display_name = "Thragg"
	real_name = "Grand Regent of Viltrum"
	archetype = "Brutal Heavy Rushdown / Juggernaut"
	bio = "Bred to be the perfect Viltrumite and the empire's undisputed ruler. Every scar is a lesson his enemies did not survive teaching."
	win_quote = "The Empire endures. You do not."
	max_health = 1150.0
	power = 1.12
	defense = 1.15
	walk_speed = 3.0
	back_speed = 2.3
	jump_velocity = 11.5
	gravity = 36.0
	weight = 1.3
	reach = 1.1
	hover = true
	stat_power = 10
	stat_speed = 6
	stat_defense = 9
	stat_range = 5
	stat_technique = 5
	style = "claw"
	ai_profile = "rushdown"
	height_scale = 1.08
	bulk = 1.38
	color_primary = Color(0.94, 0.93, 0.9)
	color_secondary = Color(0.66, 0.05, 0.08)
	color_accent = Color(0.85, 0.75, 0.4)
	color_skin = Color(0.9, 0.78, 0.68)
	color_hair = Color(0.95, 0.95, 0.97)
	aura_color = Color(0.95, 0.2, 0.15)
	accessories = PackedStringArray(["hair_slick", "beard", "scar", "trim:accent", "shoulder_pads:#5a5c66", "boots", "gloves"])
	build_default_normals()
	set_props(heavy, {"armor_hits": 1, "damage": 82.0, "sfx_text": "KRUNCH!"})
	specials = [
		mv("claw_swipe", "Armor-Piercing Claw Swipe", MoveData.Behavior.STRIKE, {
			"description": "A tearing swipe that shreds guards: huge chip damage and blockstun.",
			"anim": "claw", "startup": 9, "active": 4, "recovery": 18, "lunge": 2.5,
			"damage": 95.0, "chip": 0.3, "guard_break": true, "hitstun": 22, "blockstun": 20, "knockback": Vector2(3.0, 0),
			"hitbox_offset": Vector2(1.0, 1.35), "hitbox_size": Vector2(1.2, 0.9), "hitstop": 6, "sfx_text": "SHRRAK!", "fx_color": Color(1.0, 0.25, 0.2), "shake": 0.12}),
		mv("blitz_tackle", "Supersonic Blitz Tackle", MoveData.Behavior.DASH_STRIKE, {
			"description": "Armored shoulder tackle at supersonic speed. Absorbs one hit.",
			"anim": "dash_punch", "startup": 14, "active": 18, "recovery": 22, "dash_speed": 19.0, "armor_hits": 1,
			"damage": 120.0, "chip": 0.15, "hitstun": 26, "knockback": Vector2(7.0, 4.0), "knockdown": true,
			"hitbox_offset": Vector2(0.8, 1.2), "hitbox_size": Vector2(1.0, 1.4), "hitstop": 8, "sfx_text": "KA-BOOM!", "fx_color": Color(1.0, 0.4, 0.2), "speed_lines": true, "shake": 0.3}),
		mv("shockwave_stomp", "Ground Shockwave Stomp", MoveData.Behavior.SHOCKWAVE, {
			"description": "Stomps hard enough to send a low shockwave racing along the ground.",
			"anim": "stomp", "startup": 16, "active": 4, "recovery": 22, "proj_speed": 11.0, "proj_size": Vector2(0.9, 0.9), "proj_lifetime": 60,
			"proj_offset": Vector2(0.9, 0.0), "visual": "ground_wave",
			"damage": 80.0, "chip": 0.15, "hitstun": 22, "knockback": Vector2(2.0, 5.0), "knockdown": true, "height": MoveData.Height.LOW,
			"hitstop": 6, "sfx_text": "THOOM!", "fx_color": Color(1.0, 0.7, 0.3), "shake": 0.2}),
	]
	ultimate = mv("ult", "Viltrumite Supremacy", MoveData.Behavior.DASH_STRIKE, {
		"description": "A relentless mid-air beating that ends in a spine-shattering piledriver.",
		"anim": "grab", "startup": 9, "active": 16, "recovery": 28, "dash_speed": 16.0, "damage": 45.0,
		"hitbox_offset": Vector2(0.9, 1.3), "hitbox_size": Vector2(1.2, 1.4), "fx_color": Color(1, 0.3, 0.2)})
	ultimate_name = "Viltrumite Supremacy"
	ultimate_quote = "Kneel. Viltrum does not bow."
	ultimate_damage = 370.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "VILTRUMITE SUPREMACY", "color": Color(0.85, 0.12, 0.1)},
		{"type": "lift", "frames": 34, "height": 10.0, "cam": "sky", "dmg": 1.0, "sfx": "UP!", "anim": "uppercut"},
		{"type": "rush", "frames": 54, "hits": 12, "dmg": 4.0, "cam": "close", "sfx": ["CRACK!", "SNAP!", "WHUD!", "KRUNCH!"], "anims": ["hook", "claw", "uppercut", "kick"]},
		{"type": "move_to", "frames": 8, "side": -1.0, "y": 1.6, "anim": "grab", "cam": "sky", "text": "This is the price of defiance."},
		{"type": "slam", "frames": 20, "dmg": 5.0, "radius": 3.2, "cam": "low", "sfx": "SPINE-SHATTER!"},
		{"type": "wait", "frames": 22, "cam": "wide", "anim": "stomp"},
	]
