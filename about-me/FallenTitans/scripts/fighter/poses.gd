class_name Poses
extends RefCounted
## Pose library for the procedural placeholder rig.
## A pose is a Dictionary of joint angles in degrees (rotation around the
## rig's local Z, i.e. swinging limbs inside the fighting plane) plus a few
## body offsets. Conventions (rig faces +X):
##   lean   + = torso leans forward        head  + = chin down
##   arm_*  + = arm swings forward/up      fore_* + = elbow bends forward
##   thigh_*+ = leg swings forward         shin_* - = knee bends
##   hip_y  = hips height offset (m)       tilt + = whole body falls backward
##   twist  = torso yaw (deg)              lift  = whole-body vertical offset (m)
## Suffix _n = near-side limb, _f = far-side limb.

const KEYS := ["lean", "head", "twist", "arm_n", "fore_n", "arm_f", "fore_f", "thigh_n", "shin_n", "thigh_f", "shin_f", "hip_y", "tilt", "lift"]

const REST := {
	"lean": 0.0, "head": 0.0, "twist": 0.0, "arm_n": 5.0, "fore_n": 10.0, "arm_f": -5.0, "fore_f": 10.0,
	"thigh_n": 4.0, "shin_n": -4.0, "thigh_f": -4.0, "shin_f": -2.0, "hip_y": 0.0, "tilt": 0.0, "lift": 0.0,
}

const STANCE := {
	"lean": 8.0, "head": -4.0, "twist": 15.0, "arm_n": 35.0, "fore_n": 105.0, "arm_f": 20.0, "fore_f": 115.0,
	"thigh_n": 22.0, "shin_n": -28.0, "thigh_f": -16.0, "shin_f": -12.0, "hip_y": -0.06,
}

const CROUCH := {
	"lean": 25.0, "head": 10.0, "arm_n": 50.0, "fore_n": 110.0, "arm_f": 35.0, "fore_f": 120.0,
	"thigh_n": 85.0, "shin_n": -120.0, "thigh_f": 60.0, "shin_f": -110.0, "hip_y": -0.42,
}

const JUMP := {
	"lean": 10.0, "arm_n": 60.0, "fore_n": 90.0, "arm_f": 30.0, "fore_f": 100.0,
	"thigh_n": 70.0, "shin_n": -100.0, "thigh_f": 40.0, "shin_f": -90.0,
}

const FALL := {
	"lean": 0.0, "arm_n": 70.0, "fore_n": 60.0, "arm_f": 50.0, "fore_f": 50.0,
	"thigh_n": 20.0, "shin_n": -40.0, "thigh_f": -10.0, "shin_f": -30.0,
}

const HOVER := {
	"lean": 4.0, "head": -6.0, "arm_n": 18.0, "fore_n": 25.0, "arm_f": 10.0, "fore_f": 25.0,
	"thigh_n": 12.0, "shin_n": -25.0, "thigh_f": -2.0, "shin_f": -18.0,
}

const BLOCK := {
	"lean": -4.0, "head": 8.0, "arm_n": 75.0, "fore_n": 145.0, "arm_f": 65.0, "fore_f": 145.0,
	"thigh_n": 15.0, "shin_n": -20.0, "thigh_f": -20.0, "shin_f": -10.0, "hip_y": -0.08,
}

const CROUCH_BLOCK := {
	"lean": 18.0, "head": 12.0, "arm_n": 78.0, "fore_n": 145.0, "arm_f": 68.0, "fore_f": 145.0,
	"thigh_n": 85.0, "shin_n": -120.0, "thigh_f": 60.0, "shin_f": -110.0, "hip_y": -0.42,
}

const HITSTUN := {
	"lean": -22.0, "head": -25.0, "arm_n": -15.0, "fore_n": 30.0, "arm_f": -30.0, "fore_f": 20.0,
	"thigh_n": 10.0, "shin_n": -15.0, "thigh_f": -25.0, "shin_f": -10.0, "hip_y": -0.05,
}

const AIR_HIT := {
	"lean": -45.0, "head": -30.0, "arm_n": -60.0, "fore_n": 20.0, "arm_f": -80.0, "fore_f": 10.0,
	"thigh_n": 40.0, "shin_n": -30.0, "thigh_f": 10.0, "shin_f": -40.0,
}

const KNOCKDOWN := {
	"tilt": 86.0, "lift": 0.16, "lean": 0.0, "head": -10.0, "arm_n": 140.0, "fore_n": 20.0, "arm_f": 110.0, "fore_f": 30.0,
	"thigh_n": 12.0, "shin_n": -8.0, "thigh_f": 25.0, "shin_f": -40.0,
}

const VICTORY := {
	"lean": -5.0, "head": -15.0, "arm_n": 172.0, "fore_n": 10.0, "arm_f": 20.0, "fore_f": 120.0,
	"thigh_n": 10.0, "shin_n": -5.0, "thigh_f": -10.0, "shin_f": 0.0,
}

const DASH := {
	"lean": 40.0, "arm_n": -40.0, "fore_n": 60.0, "arm_f": -55.0, "fore_f": 50.0,
	"thigh_n": 55.0, "shin_n": -85.0, "thigh_f": -40.0, "shin_f": -30.0, "hip_y": -0.1,
}

## Attack poses: anim name -> [wind-up overrides, strike overrides], applied on top of STANCE.
const ATTACKS := {
	"jab": [{"arm_n": 25.0, "fore_n": 125.0, "lean": 4.0}, {"arm_n": 90.0, "fore_n": 4.0, "lean": 16.0, "twist": 30.0}],
	"cross": [{"arm_f": 15.0, "fore_f": 120.0, "twist": 0.0}, {"arm_f": 90.0, "fore_f": 4.0, "lean": 22.0, "twist": -25.0, "arm_n": 30.0, "fore_n": 120.0}],
	"hook": [{"arm_f": -35.0, "fore_f": 95.0, "lean": -6.0, "twist": 35.0}, {"arm_f": 95.0, "fore_f": 25.0, "lean": 25.0, "twist": -40.0, "thigh_n": 35.0, "shin_n": -30.0}],
	"uppercut": [{"lean": 25.0, "hip_y": -0.25, "arm_n": 0.0, "fore_n": 120.0, "thigh_n": 50.0, "shin_n": -70.0}, {"lean": -12.0, "hip_y": 0.12, "arm_n": 172.0, "fore_n": 8.0, "head": -20.0, "thigh_n": 10.0, "shin_n": -10.0, "thigh_f": -30.0}],
	"kick": [{"thigh_n": 70.0, "shin_n": -110.0, "lean": -10.0}, {"thigh_n": 100.0, "shin_n": -5.0, "lean": -15.0, "thigh_f": -10.0, "arm_n": 20.0, "arm_f": -20.0}],
	"slash": [{"arm_n": 165.0, "fore_n": 20.0, "lean": -10.0, "twist": 30.0}, {"arm_n": 30.0, "fore_n": 0.0, "lean": 30.0, "twist": -30.0}],
	"claw": [{"arm_n": 150.0, "fore_n": 40.0, "arm_f": -20.0}, {"arm_n": 40.0, "fore_n": 10.0, "lean": 30.0, "arm_f": 100.0, "fore_f": 20.0}],
	"low_jab": [{"arm_n": 40.0, "fore_n": 120.0}, {"arm_n": 85.0, "fore_n": 5.0, "lean": 30.0}],
	"sweep": [{"thigh_n": 20.0, "shin_n": -100.0, "lean": 35.0, "hip_y": -0.55}, {"thigh_n": 95.0, "shin_n": -5.0, "thigh_f": 70.0, "shin_f": -130.0, "lean": 35.0, "hip_y": -0.55}],
	"air_knee": [{"thigh_n": 70.0, "shin_n": -100.0}, {"thigh_n": 105.0, "shin_n": -125.0, "lean": 15.0, "arm_n": 40.0}],
	"air_hammer": [{"arm_n": 175.0, "fore_n": 10.0, "arm_f": 175.0, "fore_f": 10.0, "lean": -15.0}, {"arm_n": 70.0, "fore_n": 10.0, "arm_f": 70.0, "fore_f": 10.0, "lean": 30.0}],
	"dash_punch": [{"lean": 30.0, "arm_n": 10.0, "fore_n": 120.0, "hip_y": -0.2}, {"lean": 50.0, "arm_n": 92.0, "fore_n": 0.0, "arm_f": -60.0, "fore_f": 40.0, "thigh_n": 40.0, "shin_n": -60.0, "thigh_f": -50.0, "shin_f": -20.0}],
	"dive": [{"thigh_n": 70.0, "shin_n": -100.0, "thigh_f": 40.0, "shin_f": -90.0, "lean": -10.0}, {"lean": 65.0, "arm_n": 120.0, "fore_n": 0.0, "arm_f": 110.0, "fore_f": 0.0, "thigh_n": -10.0, "shin_n": -10.0, "thigh_f": -30.0, "shin_f": -10.0}],
	"foot_dive": [{"thigh_n": 70.0, "shin_n": -100.0, "lean": -10.0}, {"lean": -25.0, "thigh_n": 120.0, "shin_n": -5.0, "thigh_f": 60.0, "shin_f": -90.0, "arm_n": -40.0, "arm_f": -60.0}],
	"beam_eyes": [{"lean": -5.0, "head": -12.0}, {"lean": 10.0, "head": 10.0, "arm_n": 20.0, "fore_n": 50.0, "arm_f": 10.0, "fore_f": 60.0}],
	"cast": [{"arm_n": 20.0, "fore_n": 130.0, "arm_f": 20.0, "fore_f": 130.0, "lean": -5.0}, {"arm_n": 90.0, "fore_n": 0.0, "arm_f": 85.0, "fore_f": 0.0, "lean": 12.0}],
	"cast_one": [{"arm_n": 30.0, "fore_n": 130.0}, {"arm_n": 92.0, "fore_n": 0.0, "lean": 10.0, "arm_f": 0.0, "fore_f": 60.0}],
	"cast_up": [{"arm_n": 40.0, "fore_n": 120.0}, {"arm_n": 170.0, "fore_n": 0.0, "arm_f": 150.0, "fore_f": 0.0, "lean": -10.0, "head": -20.0}],
	"clap": [{"arm_n": 165.0, "fore_n": 10.0, "arm_f": 160.0, "fore_f": 10.0, "lean": -12.0}, {"arm_n": 90.0, "fore_n": 0.0, "arm_f": 90.0, "fore_f": 0.0, "lean": 18.0}],
	"stomp": [{"thigh_n": 100.0, "shin_n": -95.0, "hip_y": 0.05, "arm_n": -30.0, "arm_f": 40.0, "lean": -5.0}, {"thigh_n": 10.0, "shin_n": -10.0, "hip_y": -0.25, "lean": 20.0, "arm_n": -40.0, "arm_f": -40.0}],
	"grab": [{"arm_n": 60.0, "fore_n": 40.0, "arm_f": 60.0, "fore_f": 40.0, "lean": 10.0}, {"arm_n": 95.0, "fore_n": 10.0, "arm_f": 95.0, "fore_f": 10.0, "lean": 25.0}],
	"counter": [{"arm_n": 70.0, "fore_n": 135.0, "arm_f": 55.0, "fore_f": 140.0, "lean": -10.0, "hip_y": -0.12, "head": 5.0, "thigh_n": 35.0, "shin_n": -40.0}, {"arm_n": 70.0, "fore_n": 135.0, "arm_f": 55.0, "fore_f": 140.0, "lean": -10.0, "hip_y": -0.12, "head": 5.0, "thigh_n": 35.0, "shin_n": -40.0}],
	"summon": [{"arm_n": 120.0, "fore_n": 30.0, "lean": -5.0}, {"arm_n": 140.0, "fore_n": 0.0, "head": -10.0, "lean": -8.0}],
	"write": [{"arm_n": 60.0, "fore_n": 95.0, "arm_f": 55.0, "fore_f": 100.0, "head": 25.0, "lean": 15.0}, {"arm_n": 66.0, "fore_n": 80.0, "arm_f": 55.0, "fore_f": 100.0, "head": 28.0, "lean": 18.0}],
	"lariat": [{"arm_n": -20.0, "arm_f": 90.0, "fore_f": 0.0, "twist": 60.0}, {"arm_n": 90.0, "fore_n": 0.0, "arm_f": 90.0, "fore_f": 0.0, "lean": 20.0, "twist": -70.0}],
	"hand_sign": [{"arm_n": 55.0, "fore_n": 125.0, "arm_f": 55.0, "fore_f": 125.0, "head": 5.0}, {"arm_n": 60.0, "fore_n": 115.0, "arm_f": 60.0, "fore_f": 115.0, "head": 10.0, "lean": 5.0}],
	"swing": [{"arm_n": 170.0, "fore_n": 30.0, "arm_f": 170.0, "fore_f": 30.0, "lean": -15.0, "twist": 40.0}, {"arm_n": 50.0, "fore_n": 0.0, "arm_f": 45.0, "fore_f": 0.0, "lean": 35.0, "twist": -40.0}],
	"shotgun": [{"arm_n": 85.0, "fore_n": 5.0, "arm_f": 75.0, "fore_f": 25.0, "lean": 5.0}, {"arm_n": 108.0, "fore_n": 5.0, "arm_f": 92.0, "fore_f": 25.0, "lean": -15.0, "head": -10.0}],
	"toss": [{"arm_n": -40.0, "fore_n": 60.0, "lean": -5.0}, {"arm_n": 125.0, "fore_n": 10.0, "lean": 10.0}],
	"rasengan": [{"arm_n": 60.0, "fore_n": 60.0, "hip_y": -0.1, "lean": 20.0}, {"arm_n": 92.0, "fore_n": 0.0, "lean": 45.0, "thigh_n": 45.0, "shin_n": -70.0, "thigh_f": -45.0, "shin_f": -20.0}],
	"thrust": [{"arm_n": 20.0, "fore_n": 130.0, "lean": 0.0, "hip_y": -0.15}, {"arm_n": 92.0, "fore_n": 0.0, "lean": 40.0, "thigh_n": 50.0, "shin_n": -60.0, "thigh_f": -45.0}],
	"point": [{"arm_n": 60.0, "fore_n": 60.0}, {"arm_n": 100.0, "fore_n": 0.0, "head": -5.0, "lean": -4.0}],
}


static func merged(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := REST.duplicate()
	for k in base.keys():
		out[k] = base[k]
	for k in over.keys():
		out[k] = over[k]
	return out


static func named(pose_name: String) -> Dictionary:
	match pose_name:
		"stance": return merged(STANCE, {})
		"crouch": return merged(CROUCH, {})
		"jump": return merged(JUMP, {})
		"fall": return merged(FALL, {})
		"hover": return merged(HOVER, {})
		"block": return merged(BLOCK, {})
		"crouch_block": return merged(CROUCH_BLOCK, {})
		"hitstun": return merged(HITSTUN, {})
		"air_hit": return merged(AIR_HIT, {})
		"knockdown": return merged(KNOCKDOWN, {})
		"victory": return merged(VICTORY, {})
		"dash": return merged(DASH, {})
		"rest": return REST.duplicate()
	return merged(STANCE, {})


## phase: 0 = wind-up, 1 = strike
static func attack(anim_name: String, phase: int, crouching: bool = false, airborne: bool = false) -> Dictionary:
	var base: Dictionary = STANCE
	if crouching or anim_name == "low_jab" or anim_name == "sweep":
		base = CROUCH
	elif airborne:
		base = JUMP
	var pair: Array = ATTACKS.get(anim_name, ATTACKS["jab"])
	return merged(base, pair[clampi(phase, 0, 1)])


static func idle(t: float) -> Dictionary:
	var p := merged(STANCE, {})
	var b := sin(t * 3.2)
	p["hip_y"] = -0.06 + b * 0.025
	p["lean"] = 8.0 + b * 2.0
	p["fore_n"] = 105.0 + b * 4.0
	p["fore_f"] = 115.0 - b * 4.0
	p["shin_n"] = -28.0 - b * 4.0
	p["shin_f"] = -12.0 - b * 3.0
	return p


static func walk(t: float, backwards: bool) -> Dictionary:
	var p := merged(STANCE, {})
	var dir := -1.0 if backwards else 1.0
	var s := sin(t * 9.0 * dir)
	var c := cos(t * 9.0 * dir)
	p["thigh_n"] = 10.0 + s * 28.0
	p["thigh_f"] = -6.0 - s * 28.0
	p["shin_n"] = -20.0 - maxf(0.0, -c) * 45.0
	p["shin_f"] = -20.0 - maxf(0.0, c) * 45.0
	p["hip_y"] = -0.05 + absf(c) * 0.04
	p["lean"] = 12.0 if not backwards else 0.0
	p["arm_n"] = 35.0 - s * 10.0
	p["arm_f"] = 20.0 + s * 10.0
	return p


static func lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in KEYS:
		var av: float = a.get(k, REST[k])
		var bv: float = b.get(k, REST[k])
		out[k] = lerpf(av, bv, t)
	return out
