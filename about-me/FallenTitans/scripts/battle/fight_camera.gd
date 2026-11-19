class_name FightCamera
extends Camera3D
## Dynamic 2.5D fighting-game camera: frames both fighters, zooms with their
## separation, rises with airborne fighters, clamps to the stage, handles
## screen shake, zoom punches and cinematic overrides from the UltimateDirector.

var fighters: Array = []
var stage_bounds: float = 10.5
var shake: float = 0.0
var punch: float = 0.0
var cine_active: bool = false
var cine_pos: Vector3 = Vector3.ZERO
var cine_look: Vector3 = Vector3.ZERO
var _look: Vector3 = Vector3(0, 1.3, 0)
var _pos: Vector3 = Vector3(0, 2.4, 10)
var rng := RandomNumberGenerator.new()
var intro_orbit: float = 0.0
# anime close-up push-ins on heavy hits / specials
var focus_point: Vector3 = Vector3.ZERO
var focus_strength: float = 0.0
var focus_time: float = 0.0
var focus_dur: float = 0.3
var focus_roll: float = 0.0


func _ready() -> void:
	fov = 36.0
	near = 0.1
	far = 400.0
	current = true
	rng.randomize()


func add_shake(v: float) -> void:
	shake = minf(1.2, shake + v)


func zoom_punch(v: float) -> void:
	punch = maxf(punch, v)


## Short dramatic push-in toward a world point (strength 0..1), with optional dutch roll (deg).
func focus(point: Vector3, strength: float, duration: float, roll: float = 0.0) -> void:
	if focus_time > 0.0 and strength < focus_strength:
		return
	focus_point = point
	focus_strength = clampf(strength, 0.0, 1.0)
	focus_dur = maxf(duration, 0.05)
	focus_time = focus_dur
	focus_roll = roll


func set_cinematic(pos: Vector3, look: Vector3) -> void:
	if not cine_active:
		cine_active = true
	cine_pos = pos
	cine_look = look


func clear_cinematic() -> void:
	cine_active = false


func snap() -> void:
	_compute()
	global_position = _pos
	look_at(_look, Vector3.UP)


func _compute() -> void:
	if fighters.size() < 2:
		return
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	var mid := (a.position.x + b.position.x) * 0.5
	var sep := absf(a.position.x - b.position.x)
	var top := maxf(a.position.y, b.position.y)
	var dist := clampf(6.2 + sep * 0.62 + top * 0.35, 7.0, 12.5) - punch * 2.0
	var half_view := dist * tan(deg_to_rad(fov * 0.5)) * 1.6
	var cx := clampf(mid, -stage_bounds + half_view * 0.55, stage_bounds - half_view * 0.55)
	if stage_bounds - half_view * 0.55 < -stage_bounds + half_view * 0.55:
		cx = 0.0
	_pos = Vector3(cx, 2.0 + top * 0.55 + dist * 0.05, dist)
	_look = Vector3(cx, 1.25 + top * 0.6, 0)
	if intro_orbit > 0.0:
		_pos += Vector3(sin(intro_orbit * 2.0) * 3.0, intro_orbit * 1.5, -intro_orbit * 3.0)


func update_camera(delta: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	var rate := 6.0
	if cine_active:
		target_pos = cine_pos
		target_look = cine_look
		rate = 5.0
	else:
		_compute()
		target_pos = _pos
		target_look = _look
	var env := 0.0
	if focus_time > 0.0 and not cine_active:
		focus_time = maxf(0.0, focus_time - delta)
		var kf := focus_time / focus_dur
		env = focus_strength * minf(1.0, (1.0 - kf) * 7.0) * minf(1.0, kf * 2.2)
		var close := focus_point + Vector3(0, 0.35, 4.6)
		target_pos = target_pos.lerp(close, env)
		target_look = target_look.lerp(focus_point, env)
		rate = lerpf(rate, 14.0, env)
	var k := 1.0 - exp(-rate * delta)
	global_position = global_position.lerp(target_pos, k)
	_look_cur = _look_cur.lerp(target_look, k)
	var off := Vector3.ZERO
	if shake > 0.0:
		off = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.35
		shake = maxf(0.0, shake - delta * 2.8)
	punch = maxf(0.0, punch - delta * 3.0)
	look_at(_look_cur + off, Vector3.UP)
	if env > 0.0 and focus_roll != 0.0:
		rotate_object_local(Vector3(0, 0, 1), deg_to_rad(focus_roll) * env / maxf(focus_strength, 0.01))
	global_position += off * 0.5


var _look_cur: Vector3 = Vector3(0, 1.3, 0)
