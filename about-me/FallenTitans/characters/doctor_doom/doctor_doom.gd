extends CharacterData
## Doctor Doom (Victor Von Doom) - Defensive Zoner / Armored Tactician.


func _init() -> void:
	id = "doctor_doom"
	display_name = "Doctor Doom"
	real_name = "Victor Von Doom"
	archetype = "Defensive Zoner / Armored Tactician"
	bio = "Monarch of Latveria, sorcerer, scientist and the greatest mind on Earth - by his own reckoning. His armor channels both technology and the mystic arts."
	win_quote = "Kneel before Doom!"
	max_health = 1080.0
	power = 1.0
	defense = 1.1
	walk_speed = 2.8
	back_speed = 2.6
	jump_velocity = 11.5
	gravity = 30.0
	hover = true
	stat_power = 7
	stat_speed = 4
	stat_defense = 9
	stat_range = 9
	stat_technique = 8
	style = "armored"
	ai_profile = "zoner"
	height_scale = 1.04
	bulk = 1.2
	color_primary = Color(0.56, 0.59, 0.64)
	color_secondary = Color(0.1, 0.38, 0.18)
	color_accent = Color(0.8, 0.65, 0.2)
	color_skin = Color(0.56, 0.59, 0.64)
	color_hair = Color(0.1, 0.38, 0.18)
	color_eyes = Color(1.0, 0.15, 0.1)
	aura_color = Color(0.35, 1.0, 0.45)
	accessories = PackedStringArray(["doom_mask:primary", "hood:secondary", "cape:secondary", "belt:accent", "shoulder_pads:primary"])
	build_default_normals()
	set_props(heavy, {"sfx_text": "KLANG!"})
	specials = [
		mv("plasma_beam", "Plasma Beam", MoveData.Behavior.BEAM, {
			"description": "Finger-lasers fused into one long plasma beam. Works in the air.",
			"anim": "cast", "startup": 14, "active": 30, "recovery": 22, "air_ok": true, "visual": "hand",
			"beam_length": 15.0, "proj_size": Vector2(0.35, 0.5), "damage": 105.0, "hits": 6, "hit_interval": 5, "chip": 0.12,
			"hitstun": 14, "knockback": Vector2(1.2, 0), "hitstop": 3, "sfx_text": "VRRRZZZT!", "fx_color": Color(0.4, 1.0, 0.5)}),
		mv("molecular_shield", "Molecular Shield Counter", MoveData.Behavior.COUNTER, {
			"description": "Raises a molecular shield: reflects projectiles and punishes strikes with a force burst.",
			"anim": "counter", "startup": 4, "active": 28, "recovery": 16, "counter_reflect": true,
			"damage": 70.0, "hitstun": 24, "knockback": Vector2(5.0, 4.0), "knockdown": true, "hitstop": 7,
			"sfx_text": "DOOM DEFLECTS!", "fx_color": Color(0.4, 1.0, 0.5)}),
		mv("crimson_bands", "Mystical Crimson Bands", MoveData.Behavior.PROJECTILE, {
			"description": "Fires the Crimson Bands of Cyttorak: binds the opponent in place for a follow-up.",
			"anim": "cast_one", "startup": 14, "active": 4, "recovery": 22, "visual": "bands",
			"proj_speed": 9.0, "proj_size": Vector2(1.0, 1.0), "proj_lifetime": 100, "status": "bind", "status_frames": 70,
			"damage": 50.0, "chip": 0.1, "hitstun": 40, "knockback": Vector2(0.2, 0), "hitstop": 5,
			"sfx_text": "SHNNK!", "fx_color": Color(0.95, 0.15, 0.25)}),
		mv("foot_dive", "Foot Dive", MoveData.Behavior.DIVE, {
			"description": "The legendary boot from the heavens. Overhead. Works in the air.",
			"anim": "foot_dive", "startup": 8, "active": 30, "recovery": 18, "dash_speed": 15.0, "air_ok": true,
			"damage": 90.0, "chip": 0.15, "hitstun": 22, "knockback": Vector2(3.0, 4.0), "knockdown": true, "height": MoveData.Height.HIGH,
			"hitbox_offset": Vector2(0.6, 0.5), "hitbox_size": Vector2(1.0, 1.0), "hitstop": 6, "sfx_text": "FOOT DIVE!", "fx_color": Color(0.4, 1.0, 0.5)}),
	]
	ultimate = mv("ult", "Doom's Decree", MoveData.Behavior.STRIKE, {
		"description": "Traps the foe in an arcane Latverian sigil, calls a Doombot missile barrage, then fires a point-blank cosmic blast.",
		"anim": "cast", "startup": 12, "active": 6, "recovery": 30, "damage": 40.0,
		"hitbox_offset": Vector2(3.0, 1.3), "hitbox_size": Vector2(6.0, 2.0), "fx_color": Color(0.4, 1.0, 0.5)})
	ultimate_name = "Doom's Decree"
	ultimate_quote = "Doom is inevitable."
	ultimate_damage = 340.0
	ultimate_beats = [
		{"type": "panels", "frames": 55, "text": "DOOM'S DECREE", "color": Color(0.12, 0.45, 0.2)},
		{"type": "sigil", "frames": 50, "color": Color(0.4, 1.0, 0.5), "lift": 0.8, "dmg": 1.0, "cam": "close", "anim": "cast_up"},
		{"type": "missiles", "frames": 64, "count": 10, "dmg": 4.0, "cam": "wide", "sfx": ["BOOM!", "KABOOM!", "DOOMBOT!"], "anim": "summon", "text": "Doombots - FIRE!"},
		{"type": "move_to", "frames": 6, "side": -1.0, "dist": 1.2, "anim": "cast"},
		{"type": "orb", "frames": 48, "radius": 1.4, "color": Color(0.6, 1.0, 0.7), "dmg": 4.0, "cam": "close", "anim": "cast", "sfx": "COSMIC BLAST!"},
	]
