class_name HitInfo
extends RefCounted
## Everything the defender needs to resolve one hit.

enum Result { MISS, BLOCKED, HIT, COUNTERED, ARMORED }

var attacker: Node = null
var move: MoveData = null
var damage: float = 0.0
var chip: float = 0.0
var hitstun: int = 16
var blockstun: int = 10
var knockback: Vector2 = Vector2(2.5, 0.0)
var launch: bool = false
var knockdown: bool = false
var height: int = MoveData.Height.MID
var hitstop: int = 4
var meter_gain: float = 8.0
var sfx_text: String = ""
var fx_color: Color = Color(1, 0.85, 0.3)
var status: String = ""
var status_frames: int = 0
var guard_break: bool = false
var shake: float = 0.0
var is_grab: bool = false
var is_projectile: bool = false
var is_ultimate: bool = false
var ignore_scaling: bool = false
## world-space x of the thing that hit (fighter or projectile), used for push direction
var source_x: float = 0.0
var hit_position: Vector3 = Vector3.ZERO
