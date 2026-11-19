extends CharacterData
## Itachi Uchiha - Counter / Illusionist Zoner.


func _init() -> void:
	id = "itachi"
	display_name = "Itachi"
	real_name = "Itachi Uchiha"
	archetype = "Counter / Illusionist Zoner"
	bio = "A prodigy of the Uchiha who bore the clan's sins alone. Master of genjutsu: Tsukuyomi, Amaterasu's black flames and an army of crows."
	win_quote = "Forgive me... this is the last time."
	max_health = 940.0
	power = 1.0
	walk_speed = 3.2
	back_speed = 3.0
	jump_velocity = 12.0
	stat_power = 7
	stat_speed = 7
	stat_defense = 5
	stat_range = 8
	stat_technique = 10
	style = "ninja"
	ai_profile = "counter"
	bulk = 0.98
	color_primary = Color(0.08, 0.08, 0.1)
	color_secondary = Color(0.08, 0.08, 0.1)
	color_accent = Color(0.85, 0.06, 0.1)
	color_skin = Color(0.95, 0.83, 0.73)
	color_hair = Color(0.07, 0.07, 0.1)
	aura_color = Color(0.9, 0.1, 0.12)
	accessories = PackedStringArray(["cloak:secondary", "clouds", "hair_ponytail", "headband:#202030", "eyes_red"])
	build_default_normals()
	specials = [
		mv("crow_counter", "Crow Clone Teleport Counter", MoveData.Behavior.COUNTER, {
			"description": "The Itachi you hit was a crow clone. He bursts into crows and strikes from behind.",
			"anim": "counter", "startup": 4, "active": 26, "recovery": 18, "counter_teleport": true, "visual": "crows",
			"damage": 90.0, "hitstun": 26, "knockback": Vector2(4.0, 5.0), "knockdown": true, "hitstop": 8,
			"sfx_text": "TOO SLOW.", "fx_color": Color(0.9, 0.1, 0.12)}),
		mv("amaterasu", "Amaterasu", MoveData.Behavior.HAZARD, {
			"description": "Sets the opponent's position ablaze with persistent black flames that burn for seconds.",
			"anim": "point", "startup": 18, "active": 4, "recovery": 20, "visual": "amaterasu",
			"proj_size": Vector2(1.3, 1.9), "proj_lifetime": 210, "hits": 7, "hit_interval": 30, "status": "burn", "status_frames": 120,
			"damage": 105.0, "chip": 0.2, "hitstun": 10, "knockback": Vector2(0.4, 0), "hitstop": 2,
			"sfx_text": "AMATERASU!", "fx_color": Color(0.55, 0.1, 0.85)}),
		mv("magatama", "Yasaka Magatama Beads", MoveData.Behavior.PROJECTILE, {
			"description": "Three spinning Susanoo magatama fired in sequence.",
			"anim": "cast_one", "startup": 12, "active": 14, "recovery": 18, "visual": "magatama",
			"proj_speed": 14.0, "proj_size": Vector2(0.6, 0.6), "proj_lifetime": 80, "proj_count": 3, "proj_spread": 6,
			"damage": 40.0, "chip": 0.15, "hitstun": 16, "knockback": Vector2(1.5, 0), "hitstop": 3,
			"sfx_text": "", "fx_color": Color(0.85, 0.3, 1.0)}),
	]
	ultimate = mv("ult", "Tsukuyomi", MoveData.Behavior.STRIKE, {
		"description": "One look. The opponent is trapped in an inverted red-and-black nightmare where Itachi clones pierce them for 72 hours.",
		"anim": "point", "startup": 12, "active": 6, "recovery": 30, "damage": 30.0,
		"hitbox_offset": Vector2(2.5, 1.4), "hitbox_size": Vector2(4.5, 1.4), "fx_color": Color(0.9, 0.1, 0.12)})
	ultimate_name = "Tsukuyomi"
	ultimate_quote = "You lack hatred."
	ultimate_damage = 340.0
	ultimate_beats = [
		{"type": "nightmare", "frames": 14, "cam": "close"},
		{"type": "panels", "frames": 55, "text": "TSUKUYOMI", "color": Color(0.8, 0.04, 0.06)},
		{"type": "caption", "frames": 40, "text": "For the next 72 hours...", "cam": "wide", "dpose": "hitstun"},
		{"type": "summon", "frames": 75, "kind": "clones", "count": 9, "hits": 12, "dmg": 6.0, "color": Color(0.9, 0.1, 0.1), "cam": "close", "sfx": ["PIERCE!", "SHNK!", "SHUNK!"]},
		{"type": "shatter", "frames": 26, "dmg": 2.0, "cam": "wide"},
	]
