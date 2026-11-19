class_name CharacterDesigns
extends RefCounted
## Hand-crafted procedural costume designs for every fighter.
## Each design sets body proportions and region colors on the CharacterBuilder,
## builds the anatomical body, then layers hair, faces, armor, capes and props.
## Colors come from the CharacterData palette so alternate (mirror-match)
## palettes still work.


static func apply(cb: CharacterBuilder) -> void:
	match cb.d.id:
		"invincible": invincible(cb)
		"thragg": thragg(cb)
		"the_maxx": the_maxx(cb)
		"homelander": homelander(cb)
		"butcher": butcher(cb)
		"kira": kira(cb)
		"doctor_doom": doctor_doom(cb)
		"metro_man": metro_man(cb)
		"megamind": megamind(cb)
		"spawn": spawn(cb)
		"naruto": naruto(cb)
		"sasuke": sasuke(cb)
		"itachi": itachi(cb)
		"madara": madara(cb)
		"kakashi": kakashi(cb)
		_: generic(cb)


static func generic(cb: CharacterBuilder) -> void:
	cb.build_body()
	cb.eyes("normal", cb.d.color_eyes)
	cb.hair_cap(cb.d.color_hair)


# ---------------------------------------------------------------- Invincible
static func invincible(cb: CharacterBuilder) -> void:
	var d := cb.d
	var yel := d.color_primary
	var blu := d.color_secondary
	cb.build = "hero"
	# yellow/blue split suit: blue yoke across shoulders + blue side panels
	cb.col_torso = func(t: float, a: float) -> Color:
		if t > 0.78:
			return blu
		if absf(sin(a)) > 0.86 and t > 0.25:
			return blu
		return yel
	cb.col_pelvis = blu
	cb.col_uarm = func(t: float, _a: float) -> Color: return blu if t < 0.3 else yel
	cb.col_farm = blu
	cb.col_hand = blu
	cb.kind_hand = "cloth"
	cb.col_thigh = yel
	cb.col_shin = func(t: float, _a: float) -> Color: return yel if t < 0.15 else blu
	cb.col_foot = blu
	cb.build_body()
	# blue cowl over the upper head, amber glowing eyes
	var hr := cb.head_r
	cb.add(cb.rig.head, CharacterBuilder.blob(hr * 1.045, blu, func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		if u.y < -0.05:
			q *= 0.85
		return q, 14, 20), "cloth", cb.head_c + Vector3(0, 0.004, 0))
	cb.eyes("glow", Color(1.0, 0.72, 0.15))
	cb.hair_cap(d.color_hair, 0.0, 0.55)
	for i in 7:
		var a := -60.0 + i * 20.0
		cb.hair_spike(Vector3(0.3, 1.0, sin(deg_to_rad(a)) * 0.7), Vector3(0.6, 0.7, sin(deg_to_rad(a)) * 0.5), 0.12, 0.035, d.color_hair, Vector3(0.4, -0.3, 0))
	cb.shoulder_pads_sharp(blu, "cloth", 0.8)
	cb.belt(Color(0.08, 0.08, 0.1), yel)


# ---------------------------------------------------------------- Thragg
static func thragg(cb: CharacterBuilder) -> void:
	var d := cb.d
	var white := d.color_primary
	var red := d.color_secondary
	cb.build = "hulk"
	cb.chest_scale = 0.92
	cb.col_torso = func(t: float, a: float) -> Color:
		if t > 0.82:
			return red
		if cos(a) > 0.82 and t > 0.1:
			return red
		return white
	cb.col_pelvis = red
	cb.col_uarm = white
	cb.col_farm = white
	cb.col_hand = red
	cb.kind_hand = "cloth"
	cb.col_thigh = white
	cb.col_shin = red
	cb.col_foot = red
	cb.build_body()
	cb.eyes("normal", Color(0.3, 0.3, 0.35))
	# white swept-back mane and a fierce mustache
	cb.hair_cap(d.color_hair, 0.08, 0.6)
	for i in 6:
		var z := (i - 2.5) * 0.28
		cb.hair_spike(Vector3(-0.3, 0.8, z), Vector3(-1.0, 0.25, z * 0.4), 0.22, 0.06, d.color_hair, Vector3(-0.2, -0.6, 0))
	cb.mustache(d.color_hair, 1.5)
	cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.004, 0.06, 0.006) * cb.hs, Color(0.55, 0.12, 0.14)), "ink", cb.head_c + Vector3(0.108, 0.02, -0.05) * cb.hs, Vector3(0, 0, -18))
	cb.cape(red, red.darkened(0.35), 1.4, 0.3, 0.7, 0.0, 0.15)
	cb.belt(Color(0.12, 0.1, 0.1), Color(0.85, 0.75, 0.4))
	cb.shoulder_pads_sharp(white, "metal", 0.9)


# ---------------------------------------------------------------- The Maxx
static func the_maxx(cb: CharacterBuilder) -> void:
	var d := cb.d
	var purple := d.color_primary
	var yel := d.color_accent
	cb.build = "hulk"
	cb.chest_scale = 1.15
	cb.limb_scale = 1.12
	cb.head_shape = "mask"
	cb.face = false
	for k in ["col_torso", "col_pelvis", "col_uarm", "col_farm", "col_thigh", "col_shin", "col_foot", "col_neck", "col_head", "col_hand"]:
		cb.set(k, purple)
	cb.kind_head = "cloth"
	cb.kind_hand = "cloth"
	cb.build_body()
	cb.rig.posture = {"lean": 18.0, "head": -14.0, "hip_y": -0.06, "arm_n": 8.0, "arm_f": 8.0}
	cb.eyes("white", Color(1, 1, 1))
	# the big mask ears / horns
	for s in [1.0, -1.0]:
		cb.hair_spike(Vector3(-0.1, 0.75, s * 0.6), Vector3(-0.25, 1.0, s * 0.35), 0.3, 0.07, purple, Vector3(-0.3, 0.1, s * 0.1))
	# grinning teeth
	var teeth := Color(0.97, 0.94, 0.8)
	cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.012, 0.022, 0.07) * cb.hs, teeth), "skin", cb.head_c + Vector3(0.1, -0.06, 0) * cb.hs)
	for i in 6:
		cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.003, 0.02, 0.002) * cb.hs, Color(0.2, 0.1, 0.2)), "ink", cb.head_c + Vector3(0.112, -0.06, (i - 2.5) * 0.022) * cb.hs)
	cb.claws(yel, 3, 0.3)
	# yellow arm stripes
	for side in ["n", "f"]:
		cb.add(cb.j("fore_" + side), CharacterBuilder.tube([[-0.2, 0.06 * cb.b * 1.3, 0.056 * cb.b * 1.3], [-0.24, 0.058 * cb.b * 1.3, 0.054 * cb.b * 1.3]], yel, 12, false), "cloth")


# ---------------------------------------------------------------- Homelander
static func homelander(cb: CharacterBuilder) -> void:
	var d := cb.d
	var navy := d.color_primary
	var red := d.color_secondary
	var gold := d.color_accent
	cb.build = "hero"
	cb.col_torso = navy
	cb.col_pelvis = navy
	cb.col_uarm = navy
	cb.col_farm = navy
	cb.col_hand = navy
	cb.kind_hand = "cloth"
	cb.col_shin = func(t: float, _a: float) -> Color: return navy if t < 0.25 else red
	cb.col_foot = red
	cb.build_body()
	cb.eyes("normal", Color(0.25, 0.5, 1.0))
	var gold_hair := Color(d.color_hair.r, d.color_hair.g * 0.88, d.color_hair.b * 0.45)
	cb.hair_cap(gold_hair, 0.0, 0.5)
	for i in 4:
		cb.hair_spike(Vector3(0.6, 0.8, 0.3 - i * 0.2), Vector3(0.5, 0.5, -0.8), 0.13, 0.05, gold_hair, Vector3(0.2, -0.5, -0.2))
	cb.cape(red, red.darkened(0.3), 1.35, 0.27, 0.62)
	# golden eagle across chest and shoulders
	for s in [1.0, -1.0]:
		cb.add(cb.rig.torso, CharacterBuilder.spike(Vector3(0.17 * cb.b, 0.56, 0.0), Vector3(0.05, 0.25, s * 1.0), 0.28 * cb.b, 0.045, Vector3(0, -0.4, 0), gold, 5, 0.4), "metal")
		cb.add(cb.j("arm_" + ("n" if s > 0 else "f")), CharacterBuilder.blob(Vector3(0.12, 0.04, 0.11) * cb.b, gold), "metal", Vector3(0, 0.06, s * 0.02))
	cb.add(cb.rig.torso, CharacterBuilder.blob(Vector3(0.02, 0.06, 0.04) * cb.b, gold), "metal", Vector3(0.18 * cb.b, 0.5, 0))
	cb.belt(gold, gold, "metal")


# ---------------------------------------------------------------- Billy Butcher
static func butcher(cb: CharacterBuilder) -> void:
	var d := cb.d
	var shirt := d.color_primary
	var coat := d.color_secondary
	cb.build = "hero"
	cb.col_torso = shirt
	cb.col_pelvis = Color(0.15, 0.15, 0.2)
	cb.col_uarm = coat
	cb.col_farm = coat
	cb.col_thigh = Color(0.15, 0.15, 0.2)
	cb.col_shin = Color(0.15, 0.15, 0.2)
	cb.col_foot = Color(0.1, 0.08, 0.07)
	cb.build_body()
	cb.eyes("normal", Color(0.3, 0.22, 0.15))
	cb.hair_cap(d.color_hair, 0.0, 0.5)
	for i in 5:
		cb.hair_spike(Vector3(0.5, 0.85, (i - 2) * 0.3), Vector3(0.7, 0.5, (i - 2) * 0.2), 0.07, 0.03, d.color_hair, Vector3(0.3, -0.3, 0))
	cb.beard(d.color_hair)
	cb.coat_tails(coat, 0.85)
	cb.high_collar(coat, 0.1, 1.15)
	var cb_col := Color(0.75, 0.12, 0.1)
	cb.add(cb.rig.hand_f, CharacterBuilder.tube([[0.0, 0.016, 0.016], [-0.8, 0.016, 0.016]], cb_col, 8), "metal", Vector3(0.03, 0.02, 0), Vector3(0, 0, 8))
	cb.add(cb.rig.hand_f, CharacterBuilder.spike(Vector3(0.0, -0.78, 0), Vector3(1, 0.2, 0), 0.15, 0.016, Vector3(0, 0.5, 0), cb_col, 4), "metal", Vector3(0.03, 0.02, 0), Vector3(0, 0, 8))


# ---------------------------------------------------------------- Kira (Light Yagami) + Ryuk
static func kira(cb: CharacterBuilder) -> void:
	var d := cb.d
	var suit := d.color_primary
	var shirt := d.color_secondary
	var tie := d.color_accent
	cb.build = "slim"
	cb.col_torso = func(t: float, a: float) -> Color:
		if cos(a) > 0.93 and t > 0.45:
			return tie if cos(a) > 0.985 else shirt
		return suit
	cb.col_pelvis = suit.darkened(0.15)
	cb.col_uarm = suit
	cb.col_farm = suit
	cb.col_thigh = suit.darkened(0.15)
	cb.col_shin = suit.darkened(0.15)
	cb.col_foot = Color(0.12, 0.08, 0.06)
	cb.build_body()
	cb.eyes("normal", Color(0.55, 0.3, 0.15))
	cb.hair_cap(d.color_hair, 0.05, 0.45)
	for i in 5:
		var z := (i - 2) * 0.32
		cb.hair_spike(Vector3(0.75, 0.55, z), Vector3(0.45, -0.9, z * 0.3), 0.1, 0.04, d.color_hair, Vector3(0.2, 0, 0))
	cb.high_collar(suit, 0.07, 1.1)
	cb.add(cb.rig.hand_f, CharacterBuilder.blob(Vector3(0.11, 0.14, 0.02), Color(0.05, 0.05, 0.06)), "ink", Vector3(0.06, -0.05, 0), Vector3(0, 0, 70))
	cb.add(cb.rig.hand_f, CharacterBuilder.blob(Vector3(0.1, 0.13, 0.012), Color(0.95, 0.95, 0.9)), "skin", Vector3(0.06, -0.05, 0.014), Vector3(0, 0, 70))
	cb.rig._build_ryuk()


# ---------------------------------------------------------------- Doctor Doom
static func doctor_doom(cb: CharacterBuilder) -> void:
	var d := cb.d
	var metal := d.color_primary
	var green := d.color_secondary
	var gold := d.color_accent
	cb.build = "hero"
	cb.chest_scale = 1.08
	cb.head_shape = "mask"
	cb.face = false
	cb.col_torso = func(t: float, a: float) -> Color:
		if absf(sin(a)) < 0.62 and cos(a) > 0.0 and t < 0.8:
			return green
		return metal
	cb.kind_torso = "metal"
	cb.col_pelvis = green
	cb.col_uarm = metal
	cb.col_farm = metal
	cb.kind_arm = "metal"
	cb.kind_farm = "metal"
	cb.col_hand = metal
	cb.kind_hand = "metal"
	cb.col_thigh = metal
	cb.col_shin = metal
	cb.kind_leg = "metal"
	cb.col_foot = metal
	cb.kind_foot = "metal"
	cb.col_head = metal
	cb.kind_head = "metal"
	cb.build_body()
	# silver articulated mask: brow, cheek plates, rivets, mouth grille, red optics
	var hc := cb.head_c
	var hs := cb.hs
	cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.02, 0.022, 0.09) * hs, metal), "metal", hc + Vector3(0.1, 0.045, 0) * hs)
	for s in [1.0, -1.0]:
		cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.025, 0.05, 0.035) * hs, metal.lightened(0.1)), "metal", hc + Vector3(0.09, -0.04, s * 0.055) * hs, Vector3(s * -15.0, 0, 0))
		for r in 2:
			cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.006, 0.006, 0.006) * hs, gold), "metal", hc + Vector3(0.105, -0.01 - r * 0.05, s * 0.075) * hs)
	for i in 4:
		cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.004, 0.025, 0.003) * hs, Color(0.05, 0.05, 0.07)), "ink", hc + Vector3(0.114, -0.075, (i - 1.5) * 0.016) * hs)
	cb.eyes("slit", d.color_eyes)
	# green hood + cloak
	var hood_r := cb.head_r * 1.32
	cb.add(cb.rig.head, CharacterBuilder.blob(hood_r, green, func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		q.x = minf(q.x, 0.075 * hs)
		if u.y < -0.5:
			q.z *= 1.25
		return q, 14, 20), "cloth", hc + Vector3(-0.03, 0.015, 0) * hs)
	cb.cape(green, green.darkened(0.4), 1.5, 0.3, 0.62, 0.0, 0.16)
	cb.robe_skirt(green, 0.42, 1.0)
	cb.belt(gold, gold, "metal")
	cb.shoulder_pads_sharp(metal, "metal", 0.85)


# ---------------------------------------------------------------- Metro Man
static func metro_man(cb: CharacterBuilder) -> void:
	var d := cb.d
	var white := d.color_primary
	var blue := d.color_secondary
	var gold := d.color_accent
	cb.build = "hero"
	cb.chest_scale = 1.1
	cb.col_torso = white
	cb.col_pelvis = white
	cb.col_uarm = white
	cb.col_farm = blue
	cb.col_hand = blue
	cb.kind_hand = "cloth"
	cb.col_thigh = white
	cb.col_shin = blue
	cb.col_foot = blue
	cb.build_body()
	cb.eyes("normal", Color(0.3, 0.55, 1.0))
	cb.hair_cap(d.color_hair, 0.0, 0.5)
	cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.09, 0.05, 0.075) * cb.hs, d.color_hair), "hair", cb.head_c + Vector3(0.05, 0.13, 0) * cb.hs, Vector3(0, 0, -20))
	cb.cape(blue, blue.darkened(0.35), 1.3, 0.26, 0.6)
	cb.add(cb.rig.torso, CharacterBuilder.blob(Vector3(0.02, 0.08, 0.08) * cb.b, gold, func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		if u.y < 0.0:
			q.z *= 1.0 + u.y * 0.8
		return q, 10, 14), "metal", Vector3(0.185 * cb.b * 1.1, 0.48, 0))
	cb.belt(gold, gold, "metal")


# ---------------------------------------------------------------- Megamind
static func megamind(cb: CharacterBuilder) -> void:
	var d := cb.d
	var suit := d.color_primary
	cb.build = "slim"
	cb.head_shape = "big"
	cb.col_torso = suit
	cb.col_pelvis = suit
	cb.col_uarm = suit
	cb.col_farm = suit
	cb.col_hand = Color(0.1, 0.1, 0.14)
	cb.kind_hand = "cloth"
	cb.col_thigh = suit
	cb.col_shin = suit
	cb.col_foot = suit.darkened(0.3)
	cb.build_body()
	cb.eyes("normal", d.color_eyes)
	# villain goatee
	cb.add(cb.rig.head, CharacterBuilder.spike(cb.head_c + Vector3(0.09, -0.09, 0) * cb.hs, Vector3(0.3, -1, 0), 0.06, 0.018, Vector3(0.3, 0, 0), Color(0.08, 0.08, 0.12)), "hair")
	# spiky high collar
	for i in 7:
		var z := (i - 3) * 0.06
		cb.add(cb.rig.torso, CharacterBuilder.spike(Vector3(-0.08, 0.66, z) * Vector3(1, 1, cb.b), Vector3(-0.25, 1.0, z * 2.2), 0.42, 0.06, Vector3(-0.3, 0.2, z), suit.lightened(0.05), 5, 0.3), "cloth")
	cb.cape(Color(0.07, 0.07, 0.1), Color(0.18, 0.1, 0.35), 1.3, 0.24, 0.55)
	# de-gun
	var gun := Color(0.3, 0.35, 0.45)
	cb.add(cb.rig.hand_n, CharacterBuilder.tube([[0.0, 0.035, 0.035], [-0.28, 0.03, 0.03], [-0.3, 0.05, 0.05]], gun, 10), "metal", Vector3(0.03, -0.02, 0))
	cb.add(cb.rig.hand_n, CharacterBuilder.blob(Vector3(0.05, 0.05, 0.05), Color(0.3, 0.85, 1.0)), "glow", Vector3(0.03, -0.33, 0))
	cb.belt(Color(0.55, 0.6, 0.7), Color(0.3, 0.8, 1.0), "metal")


# ---------------------------------------------------------------- Spawn
static func spawn(cb: CharacterBuilder) -> void:
	var d := cb.d
	var black := d.color_primary
	var red := d.color_secondary
	var green := d.color_accent
	cb.build = "hero"
	cb.chest_scale = 1.06
	cb.head_shape = "mask"
	cb.face = false
	cb.col_torso = func(t: float, a: float) -> Color:
		if cos(a) > 0.9 and t > 0.3 and t < 0.85:
			return Color(0.92, 0.92, 0.9)
		return black
	cb.kind_torso = "dark"
	cb.col_pelvis = black
	cb.col_uarm = black
	cb.kind_arm = "dark"
	cb.col_farm = func(t: float, _a: float) -> Color: return red if t > 0.35 else black
	cb.col_hand = red
	cb.kind_hand = "cloth"
	cb.col_thigh = black
	cb.kind_leg = "dark"
	cb.col_shin = func(t: float, _a: float) -> Color: return red if t > 0.3 else black
	cb.col_foot = red
	for k in ["col_head", "col_neck"]:
		cb.set(k, black)
	cb.kind_head = "dark"
	cb.build_body()
	cb.eyes("slit", green)
	# mask mouth seam
	cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.004, 0.06, 0.004) * cb.hs, Color(0.2, 0.2, 0.25)), "ink", cb.head_c + Vector3(0.112, -0.02, 0) * cb.hs)
	cb.cape(red, green.darkened(0.25), 1.6, 0.34, 0.85, 0.16, 0.18)
	cb.chain_harness(Color(0.72, 0.74, 0.8))
	cb.gauntlet_spikes(Color(0.9, 0.9, 0.95), 3)
	cb.high_collar(red, 0.16, 1.25)
	# skull belt buckle
	cb.belt(Color(0.2, 0.2, 0.24), Color(0.93, 0.9, 0.82), "metal")


# ---------------------------------------------------------------- Naruto
static func naruto(cb: CharacterBuilder) -> void:
	var d := cb.d
	var orange := d.color_primary
	var black := d.color_secondary
	cb.build = "lean"
	cb.col_torso = func(t: float, a: float) -> Color:
		if t > 0.72:
			return black
		if cos(a) > 0.97 and t > 0.25:
			return Color(0.95, 0.95, 0.95)
		return orange
	cb.col_pelvis = orange
	cb.col_uarm = func(t: float, _a: float) -> Color: return black if t < 0.25 else orange
	cb.col_farm = orange
	cb.col_thigh = orange
	cb.col_shin = func(t: float, _a: float) -> Color: return orange if t < 0.5 else black
	cb.col_foot = black
	cb.build_body()
	cb.eyes("normal", d.color_eyes)
	# whisker marks
	for s in [1.0, -1.0]:
		for i in 3:
			cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.003, 0.0025, 0.022) * cb.hs, Color(0.25, 0.12, 0.08)), "ink", cb.head_c + Vector3(0.1, -0.025 - i * 0.012, s * 0.06) * cb.hs, Vector3(0, s * 25.0, -8))
	# spiky blonde hair
	cb.hair_cap(d.color_hair, 0.05, 0.5)
	var spikes := [
		[Vector3(0.2, 1, 0), Vector3(0.2, 1, 0), 0.2], [Vector3(-0.2, 1, 0.3), Vector3(-0.4, 1, 0.5), 0.2], [Vector3(-0.2, 1, -0.3), Vector3(-0.4, 1, -0.5), 0.2],
		[Vector3(-0.6, 0.6, 0), Vector3(-1, 0.5, 0), 0.22], [Vector3(-0.5, 0.4, 0.6), Vector3(-0.8, 0.2, 0.8), 0.2], [Vector3(-0.5, 0.4, -0.6), Vector3(-0.8, 0.2, -0.8), 0.2],
		[Vector3(0.1, 0.7, 0.7), Vector3(0, 0.6, 1), 0.18], [Vector3(0.1, 0.7, -0.7), Vector3(0, 0.6, -1), 0.18], [Vector3(0.5, 0.8, 0.4), Vector3(0.5, 1, 0.6), 0.16],
		[Vector3(0.5, 0.8, -0.4), Vector3(0.5, 1, -0.6), 0.16], [Vector3(0.75, 0.55, 0.25), Vector3(0.6, -0.6, 0.3), 0.12], [Vector3(0.75, 0.55, -0.25), Vector3(0.6, -0.6, -0.3), 0.12],
		[Vector3(0.8, 0.5, 0), Vector3(0.7, -0.5, 0), 0.11], [Vector3(-0.8, 0.0, 0), Vector3(-1, -0.3, 0), 0.16],
	]
	for sp in spikes:
		cb.hair_spike(sp[0], sp[1], sp[2], 0.055, d.color_hair, Vector3(0, -0.15, 0))
	cb.headband(d.color_accent, Color(0.78, 0.8, 0.86))


# ---------------------------------------------------------------- Sasuke
static func sasuke(cb: CharacterBuilder) -> void:
	var d := cb.d
	var white := d.color_primary
	var navy := d.color_secondary
	var purple := d.color_accent
	cb.build = "lean"
	cb.col_torso = func(t: float, a: float) -> Color:
		if cos(a) > 0.8 and t > 0.35:
			return d.color_skin
		return white
	cb.col_pelvis = navy
	cb.col_uarm = white
	cb.col_farm = white
	cb.col_thigh = navy
	cb.col_shin = navy
	cb.col_foot = Color(0.1, 0.1, 0.14)
	cb.build_body()
	cb.eyes("normal", Color(0.95, 0.08, 0.1))
	# dark ducktail: back spikes sweeping up and back, long side bangs
	cb.hair_cap(d.color_hair, 0.05, 0.42)
	for i in 7:
		var z := (i - 3) * 0.25
		cb.hair_spike(Vector3(-0.7, 0.5 + absf(z) * 0.1, z), Vector3(-1.0, 0.65, z * 0.6), 0.24 - absf(z) * 0.08, 0.06, d.color_hair, Vector3(-0.2, 0.4, 0))
	for s in [1.0, -1.0]:
		cb.hair_spike(Vector3(0.6, 0.4, s * 0.75), Vector3(0.2, -1.0, s * 0.15), 0.16, 0.035, d.color_hair, Vector3(0.15, 0, 0))
	cb.hair_spike(Vector3(0.8, 0.55, 0.1), Vector3(0.4, -1.0, 0.1), 0.12, 0.03, d.color_hair, Vector3(0.1, 0, 0))
	cb.high_collar(white, 0.13, 1.15)
	# thick purple rope belt
	cb.add(cb.rig.hips, CharacterBuilder.tube([[0.12, 0.16 * cb.b, 0.19 * cb.b], [0.0, 0.165 * cb.b, 0.195 * cb.b]], purple, 16, false), "cloth")
	cb.add(cb.rig.hips, CharacterBuilder.spike(Vector3(0.12, 0.0, 0.08), Vector3(0.3, -1, 0.2), 0.3, 0.03, Vector3(0, 0, 0), purple, 4), "cloth")
	cb.robe_skirt(navy, 0.5, 0.95)
	cb.weapon_sword(Color(0.85, 0.88, 0.95), Color(0.2, 0.1, 0.3))


# ---------------------------------------------------------------- Itachi
static func itachi(cb: CharacterBuilder) -> void:
	var d := cb.d
	var black := d.color_primary
	var red := d.color_accent
	cb.build = "lean"
	cb.col_torso = black
	cb.kind_torso = "dark"
	cb.col_pelvis = black
	cb.col_uarm = black
	cb.kind_arm = "dark"
	cb.col_farm = black
	cb.col_thigh = Color(0.12, 0.12, 0.18)
	cb.col_shin = Color(0.12, 0.12, 0.18)
	cb.col_foot = Color(0.08, 0.08, 0.1)
	cb.build_body()
	cb.eyes("normal", Color(0.95, 0.06, 0.08))
	for s in [1.0, -1.0]:
		cb.add(cb.rig.head, CharacterBuilder.blob(Vector3(0.003, 0.025, 0.003) * cb.hs, Color(0.4, 0.2, 0.2)), "ink", cb.head_c + Vector3(0.102, -0.01, s * 0.055) * cb.hs, Vector3(s * 10, 0, 10))
	# long straight bangs and a low ponytail
	cb.hair_cap(d.color_hair, 0.06, 0.45)
	for s in [1.0, -1.0]:
		cb.hair_spike(Vector3(0.6, 0.45, s * 0.75), Vector3(0.15, -1.0, s * 0.1), 0.22, 0.035, d.color_hair, Vector3(0.1, 0, 0))
	cb.hair_spike(Vector3(-0.8, -0.3, 0), Vector3(-0.3, -1.0, 0), 0.3, 0.03, d.color_hair, Vector3(-0.2, 0, 0))
	cb.headband(Color(0.12, 0.12, 0.18), Color(0.75, 0.78, 0.84), 0.0, true)
	# Akatsuki cloak: high collar, long robe, red clouds with white rims
	cb.high_collar(black, 0.24, 1.2, "dark")
	cb.robe_skirt(black, 0.95, 1.05, "dark")
	var spots := [[cb.rig.torso, Vector3(0.17, 0.42, 0.12)], [cb.rig.torso, Vector3(0.05, 0.25, -0.22)], [cb.rig.torso, Vector3(-0.14, 0.52, 0.15)],
		[cb.rig.hips, Vector3(0.21, -0.45, 0.1)], [cb.rig.hips, Vector3(-0.1, -0.6, -0.25)], [cb.rig.hips, Vector3(0.12, -0.75, -0.2)]]
	for sp in spots:
		var parent: Node3D = sp[0]
		var p: Vector3 = sp[1]
		var n := Vector3(p.x, 0, p.z).normalized()
		var rot := Vector3(0, -rad_to_deg(atan2(n.z, n.x)), 0)
		cb.add(parent, CharacterBuilder.blob(Vector3(0.012, 0.05, 0.085), Color(0.97, 0.97, 0.97)), "ink", p * Vector3(cb.b, 1, cb.b), rot)
		cb.add(parent, CharacterBuilder.blob(Vector3(0.014, 0.04, 0.072), red), "cloth", p * Vector3(cb.b, 1, cb.b) + n * 0.004, rot)


# ---------------------------------------------------------------- Madara
static func madara(cb: CharacterBuilder) -> void:
	var d := cb.d
	var armor := d.color_primary
	var robe := d.color_secondary
	cb.build = "hero"
	cb.col_torso = robe
	cb.col_pelvis = robe
	cb.col_uarm = robe
	cb.col_farm = robe
	cb.col_thigh = robe
	cb.col_shin = robe
	cb.col_foot = Color(0.12, 0.1, 0.12)
	cb.build_body()
	cb.eyes("normal", Color(0.95, 0.06, 0.08))
	# enormous spiky mane down the back + bangs over one eye
	cb.hair_cap(d.color_hair, 0.1, 0.5)
	for i in 13:
		var z := (i - 6) * 0.15
		var spike_len := 0.55 + (1.0 - absf(z)) * 0.3
		cb.hair_spike(Vector3(-0.6, 0.4 - absf(z) * 0.2, z), Vector3(-0.55, -1.0, z * 0.9), spike_len, 0.075, d.color_hair, Vector3(-0.25, 0.1, z * 0.2))
	for i in 5:
		var z2 := (i - 2) * 0.35
		cb.hair_spike(Vector3(-0.2, 0.9, z2), Vector3(-0.8, 0.4, z2), 0.22, 0.06, d.color_hair, Vector3(0, -0.4, 0))
	cb.hair_spike(Vector3(0.7, 0.6, -0.4), Vector3(0.35, -1.0, -0.15), 0.2, 0.05, d.color_hair, Vector3(0.1, 0, 0))
	cb.hair_spike(Vector3(0.7, 0.6, 0.35), Vector3(0.25, -1.0, 0.3), 0.14, 0.04, d.color_hair, Vector3(0.1, 0, 0))
	# segmented red armor: chest plate, shoulder guards, plated skirt
	cb.add(cb.rig.torso, CharacterBuilder.tube([[0.18, 0.162 * cb.b, 0.21 * cb.b, 0.015], [0.42, 0.18 * cb.b, 0.245 * cb.b, 0.028], [0.56, 0.168 * cb.b, 0.262 * cb.b, 0.014]], armor, 16, false), "metal")
	for side in ["n", "f"]:
		var s := 1.0 if side == "n" else -1.0
		cb.add(cb.j("arm_" + side), CharacterBuilder.blob(Vector3(0.14, 0.1, 0.12) * cb.b, armor, func(u: Vector3, p: Vector3) -> Vector3:
			var q := p
			if u.y < -0.2:
				q.y = -0.2 * 0.1 * cb.b
			return q, 10, 14), "metal", Vector3(0, -0.02, s * 0.03))
	for i in 6:
		var a := TAU * float(i) / 6.0
		cb.add(cb.rig.hips, CharacterBuilder.blob(Vector3(0.09, 0.2, 0.025) * cb.b, armor), "metal", Vector3(cos(a) * 0.18 * cb.b, -0.2, sin(a) * 0.2 * cb.b), Vector3(0, -rad_to_deg(a), cos(a) * -8.0))
	cb.robe_skirt(robe, 0.6, 1.0)
	cb.high_collar(robe, 0.14, 1.15)
	# gunbai war fan on the back
	var gb := cb.joint(cb.rig.torso, "gunbai", Vector3(-0.24 * cb.b, 0.35, -0.05))
	cb.add(gb, CharacterBuilder.tube([[0.0, 0.016, 0.016], [1.0, 0.016, 0.016]], Color(0.35, 0.2, 0.1), 8), "cloth", Vector3.ZERO, Vector3(0, 0, 25))
	cb.add(gb, CharacterBuilder.blob(Vector3(0.26, 0.26, 0.025), d.color_accent), "metal", Vector3(-0.42, 0.95, 0), Vector3(0, 0, 25))
	cb.add(gb, CharacterBuilder.blob(Vector3(0.12, 0.12, 0.03), Color(0.85, 0.1, 0.12)), "cloth", Vector3(-0.42, 0.95, 0.008), Vector3(0, 0, 25))


# ---------------------------------------------------------------- Kakashi
static func kakashi(cb: CharacterBuilder) -> void:
	var d := cb.d
	var navy := d.color_primary
	var vest := d.color_secondary
	cb.build = "lean"
	cb.col_torso = navy
	cb.col_pelvis = navy
	cb.col_uarm = navy
	cb.col_farm = navy
	cb.col_hand = Color(0.12, 0.12, 0.18)
	cb.kind_hand = "cloth"
	cb.col_thigh = navy
	cb.col_shin = func(t: float, _a: float) -> Color: return navy if t < 0.4 else Color(0.85, 0.85, 0.88)
	cb.col_foot = Color(0.1, 0.1, 0.14)
	cb.build_body()
	cb.eyes("normal", Color(0.15, 0.15, 0.2))
	# face mask over nose and mouth
	var hs := cb.hs
	cb.add(cb.rig.head, CharacterBuilder.blob(cb.head_r * 1.03, navy, func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		if u.y > -0.05:
			q *= 0.86
		return q, 14, 20), "cloth", cb.head_c + Vector3(0.003, -0.004, 0))
	# tall silver hair slanting to one side
	cb.hair_cap(d.color_hair, 0.0, 0.5)
	for i in 9:
		var z := (i - 4) * 0.22
		var x := -0.35 + float(i % 3) * 0.3
		cb.hair_spike(Vector3(x, 0.85, z), Vector3(x * 0.8, 1.0, -0.6 + z * 0.5), 0.26 - absf(z) * 0.05, 0.06, d.color_hair, Vector3(0, -0.15, -0.45))
	cb.headband(Color(0.12, 0.14, 0.26), Color(0.78, 0.8, 0.86), -22.0)
	# green flak vest with scroll pockets
	cb.add(cb.rig.torso, CharacterBuilder.tube([[0.0, 0.142 * cb.b, 0.17 * cb.b], [0.3, 0.165 * cb.b, 0.215 * cb.b, 0.012], [0.5, 0.17 * cb.b, 0.255 * cb.b, 0.016], [0.66, 0.13 * cb.b, 0.232 * cb.b]], vest, 16, false), "cloth")
	for s in [1.0, -1.0]:
		for r in 2:
			cb.add(cb.rig.torso, CharacterBuilder.blob(Vector3(0.03, 0.06, 0.05) * cb.b, vest.darkened(0.12)), "cloth", Vector3(0.165 * cb.b, 0.25 + r * 0.14, s * 0.08 * cb.b))
	cb.high_collar(vest, 0.1, 1.2)
