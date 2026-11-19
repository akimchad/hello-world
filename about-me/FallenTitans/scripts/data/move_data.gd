class_name MoveData
extends Resource
## One attack: frame data, hitbox, damage and the behavior that drives any
## special logic (projectiles, beams, counters, teleports, summons...).
## All frame values are in 60 Hz frames. Distances in meters, speeds in m/s.

enum Behavior {
	STRIKE,          ## in-place hit with optional lunge
	DASH_STRIKE,     ## travels forward with the hitbox out
	LAUNCHER,        ## rising anti-air that launches into a juggle
	DIVE,            ## hop (if grounded) then dive diagonally down-forward
	PROJECTILE,      ## fires Projectile(s)
	BEAM,            ## long instant multi-hit beam attached to the fighter
	SHOCKWAVE,       ## low ground wave projectile
	COMMAND_GRAB,    ## unblockable grab
	PULL,            ## chain / vine / vortex projectile that yanks the target in
	COUNTER,         ## parry stance; retaliates when struck
	TELEPORT,        ## vanish and reappear behind the opponent, then strike
	SWAP,            ## instantly swap positions (Amenotejikara)
	SUMMON,          ## puppet / clone that attacks from a position around the opponent
	TRAP,            ## object placed on the floor that triggers on contact
	HAZARD,          ## lingering damage zone at the opponent's feet
	WALL_PROJECTILE, ## raises a projectile-blocking wall then fires a projectile
}

enum Height { MID, HIGH, LOW, UNBLOCKABLE }

@export var id: String = ""
@export var display_name: String = ""
@export var input_hint: String = ""
@export_multiline var description: String = ""
@export var behavior: Behavior = Behavior.STRIKE
@export var anim: String = "jab"

@export_group("Frame Data")
@export var startup: int = 6
@export var active: int = 3
@export var recovery: int = 10
@export var hits: int = 1
@export var hit_interval: int = 4
@export var hitstun: int = 16
@export var blockstun: int = 10
@export var hitstop: int = 4

@export_group("Damage")
@export var damage: float = 40.0
@export var chip: float = 0.0
@export var meter_gain: float = 8.0
@export var height: Height = Height.MID
@export var knockback: Vector2 = Vector2(2.5, 0.0)
@export var launch: bool = false
@export var knockdown: bool = false
@export var guard_break: bool = false
@export var status: String = ""
@export var status_frames: int = 0

@export_group("Hitbox")
@export var hitbox_offset: Vector2 = Vector2(0.85, 1.3)
@export var hitbox_size: Vector2 = Vector2(0.9, 0.5)

@export_group("Movement")
@export var lunge: float = 0.0
@export var dash_speed: float = 0.0
@export var rise_speed: float = 0.0
@export var armor_hits: int = 0
@export var invuln_frames: int = 0
@export var air_ok: bool = false
@export var air_only: bool = false

@export_group("Projectile / Beam / Summon")
@export var visual: String = ""
@export var proj_speed: float = 9.0
@export var proj_size: Vector2 = Vector2(0.6, 0.6)
@export var proj_lifetime: int = 90
@export var proj_gravity: float = 0.0
@export var proj_rise: float = 0.0
@export var proj_count: int = 1
@export var proj_spread: int = 6
@export var proj_homing: float = 0.0
@export var proj_offset: Vector2 = Vector2(0.8, 1.3)
@export var beam_length: float = 12.0
@export var beam_angle: float = 0.0
@export var beam_sweep: float = 0.0
@export var summon_offset: Vector2 = Vector2(1.2, 0.0)
@export var summon_delay: int = 18
@export var pull_strength: float = 12.0
@export var counter_teleport: bool = false
@export var counter_reflect: bool = false

@export_group("Presentation")
@export var sfx_text: String = ""
@export var fx_color: Color = Color(1.0, 0.85, 0.3)
@export var shake: float = 0.0
@export var speed_lines: bool = false


func total_frames() -> int:
	return startup + active + recovery


func is_projectile_behavior() -> bool:
	return behavior in [Behavior.PROJECTILE, Behavior.SHOCKWAVE, Behavior.PULL, Behavior.WALL_PROJECTILE]


## Builds the HitInfo this move applies when it connects.
func make_hit(attacker: Node, power: float = 1.0) -> HitInfo:
	var h := HitInfo.new()
	h.attacker = attacker
	h.move = self
	h.damage = damage * power
	h.chip = chip
	h.hitstun = hitstun
	h.blockstun = blockstun
	h.knockback = knockback
	h.launch = launch
	h.knockdown = knockdown
	h.height = height
	h.hitstop = hitstop
	h.meter_gain = meter_gain
	h.sfx_text = sfx_text
	h.fx_color = fx_color
	h.status = status
	h.status_frames = status_frames
	h.guard_break = guard_break
	h.shake = shake
	h.is_grab = behavior == Behavior.COMMAND_GRAB
	return h
