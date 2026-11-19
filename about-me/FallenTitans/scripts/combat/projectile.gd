class_name Projectile
extends Area3D
## Every non-melee hitbox in the game: projectiles, beams, ground waves,
## chains, summons (Ryuk, clones, Limbo), traps (apples), hazards (Amaterasu)
## and walls (Mud Wall). Uses Area3D collision layers:
##   layer 2/3 = P1/P2 hurtboxes, layer 4/5 = P1/P2 projectiles.

enum Mode { PROJECTILE, BEAM, SUMMON, TRAP, HAZARD, WALL }

var mode: int = Mode.PROJECTILE
var owner_fighter: Fighter = null
var move: MoveData = null
var battle: Node = null
var vel: Vector3 = Vector3.ZERO
var life: int = 90
var age: int = 0
var hits_left: int = 1
var hit_cooldown: int = 0
var hit_interval: int = 6
var delay: int = 0
var active_frames: int = 0
var gravity_v: float = 0.0
var homing: float = 0.0
var dir: int = 1
var visual: Node3D = null
var shape: CollisionShape3D
var box: BoxShape3D
var dead: bool = false
var is_pull: bool = false
var blocks_projectiles: bool = false
var low_wave: bool = false
var beam_length: float = 10.0
var beam_angle: float = 0.0
var beam_sweep: float = 0.0
var summon_target: Vector3 = Vector3.ZERO
var visual_kind: String = ""
var damage_mult: float = 1.0


func setup(f: Fighter, m: MoveData, p_mode: int, pos: Vector3, facing: int) -> void:
	owner_fighter = f
	battle = f.battle
	move = m
	mode = p_mode
	dir = facing
	monitoring = true
	monitorable = true
	_set_layers(f.player)
	box = BoxShape3D.new()
	box.size = Vector3(m.proj_size.x, m.proj_size.y, 1.2)
	shape = CollisionShape3D.new()
	shape.shape = box
	add_child(shape)
	position = pos
	life = m.proj_lifetime
	hits_left = maxi(1, m.hits)
	hit_interval = maxi(2, m.hit_interval)
	homing = m.proj_homing
	gravity_v = m.proj_gravity
	vel = Vector3(m.proj_speed * facing, m.proj_rise, 0)
	visual_kind = m.visual
	match mode:
		Mode.BEAM:
			beam_length = m.beam_length
			beam_angle = m.beam_angle
			beam_sweep = m.beam_sweep
			life = m.active
			box.size = Vector3(beam_length, m.proj_size.y, 1.2)
			shape.position = Vector3(beam_length * 0.5, 0, 0)
			visual = FX.beam_visual(m.fx_color, m.proj_size.y * 0.35, m.visual == "eyes")
			visual.scale = Vector3(beam_length, 1, 1)
			add_child(visual)
			_orient_beam()
		Mode.WALL:
			blocks_projectiles = true
			hits_left = 0
			box.size = Vector3(1.0, 2.4, 1.2)
			shape.position = Vector3(0, 1.2, 0)
			visual = FX.projectile_visual("wall", m.fx_color, Vector2(1.0, 2.4))
			visual.position = Vector3(0, -1.2, 0)
			var holder := Node3D.new()
			holder.position = Vector3(0, 1.2, 0)
			holder.add_child(visual)
			visual = holder
			add_child(visual)
			visual.scale = Vector3(1, 0.05, 1)
			var tw := create_tween()
			tw.tween_property(visual, "scale", Vector3.ONE, 0.15)
		_:
			visual = FX.projectile_visual(m.visual, m.fx_color, m.proj_size)
			add_child(visual)
			if facing < 0:
				visual.rotation_degrees.y = 180.0
	if mode == Mode.SUMMON:
		delay = m.summon_delay
		active_frames = maxi(m.active, 6)
		life = delay + active_frames + 10
		visual.visible = false
		vel = Vector3.ZERO
	if mode == Mode.TRAP:
		life = m.proj_lifetime
		vel = Vector3(m.proj_speed * facing, m.proj_rise, 0)
		gravity_v = maxf(m.proj_gravity, 18.0)
	if mode == Mode.HAZARD:
		vel = Vector3.ZERO
		life = m.proj_lifetime
	if m.behavior == MoveData.Behavior.SHOCKWAVE:
		low_wave = true
		position.y = m.proj_size.y * 0.5
	is_pull = m.behavior == MoveData.Behavior.PULL


func _set_layers(player: int) -> void:
	var my_proj := 8 if player == 0 else 16
	var their_hurt := 4 if player == 0 else 2
	var their_proj := 16 if player == 0 else 8
	collision_layer = my_proj
	collision_mask = their_hurt | their_proj


## Reflected by a shield/counter: becomes the other player's projectile.
func reflect(new_owner: Fighter) -> void:
	owner_fighter = new_owner
	_set_layers(new_owner.player)
	vel.x = -vel.x * 1.25
	dir = -dir
	if visual != null:
		visual.rotation_degrees.y += 180.0
	hit_cooldown = 0
	hits_left = maxi(hits_left, 1)
	life = maxi(life, 60)


func _orient_beam() -> void:
	var src := owner_fighter
	if src == null:
		return
	var origin := src.rig.get_eye_global() if move.visual == "eyes" else src.rig.get_hand_global(true)
	if move.anim == "cast" or move.anim == "clap":
		origin = (src.rig.get_hand_global(true) + src.rig.get_hand_global(false)) * 0.5
	origin.z = 0.0
	global_position = origin
	var t := 0.0
	if move.active > 0:
		t = float(age) / float(move.active)
	var ang := beam_angle + beam_sweep * t
	rotation_degrees = Vector3(0, 0 if dir > 0 else 180, ang)


func tick() -> void:
	if dead:
		return
	age += 1
	life -= 1
	if hit_cooldown > 0:
		hit_cooldown -= 1
	if visual != null and visual.has_meta("spin"):
		var sp: float = visual.get_meta("spin")
		visual.rotation.z += sp * 0.016 * dir
	var spin_node: Node = null
	if visual != null:
		spin_node = visual.get_node_or_null("Spin")
	if spin_node != null:
		(spin_node as Node3D).rotation.z += 0.5

	match mode:
		Mode.BEAM:
			if owner_fighter == null or owner_fighter.move != move:
				die(false)
				return
			_orient_beam()
			var m: ShaderMaterial = visual.get_meta("fx_mat")
			m.set_shader_parameter("alpha", 1.0 if life > 4 else float(life) / 4.0)
		Mode.SUMMON:
			if age == 1:
				FX.smoke_puff(global_position + Vector3(0, 1.0, 0), Color(0.05, 0.03, 0.08), move.fx_color, 1.4, 0.5)
			if age == delay:
				visual.visible = true
				pass
			if age > delay + active_frames:
				die(false)
				return
		Mode.TRAP:
			if position.y > 0.15 or vel.y > 0.0:
				vel.y -= gravity_v * 0.016667
			else:
				position.y = 0.15
				vel = Vector3.ZERO
		Mode.HAZARD:
			pass
		Mode.WALL:
			pass
		_:
			if homing > 0.0 and owner_fighter != null and owner_fighter.opponent != null:
				var target_y := owner_fighter.opponent.position.y + 1.2
				vel.y = lerpf(vel.y, (target_y - position.y) * 3.0, homing)
			if gravity_v > 0.0:
				vel.y -= gravity_v * 0.016667
			if low_wave:
				vel.y = 0.0
	position += vel * 0.016667
	position.z = 0.0
	if mode == Mode.PROJECTILE and position.y < 0.1 and gravity_v > 0.0:
		die(true)
		return
	if life <= 0 or absf(position.x) > 30.0:
		die(false)
		return
	_check_overlaps()


## Replaces the generated visual (used for clones, Ryuk, Limbo).
func set_custom_visual(n: Node3D) -> void:
	if visual != null:
		visual.queue_free()
	visual = n
	add_child(n)
	if mode == Mode.SUMMON:
		n.visible = false


func is_hitting_now() -> bool:
	match mode:
		Mode.SUMMON:
			return age > delay and age <= delay + active_frames
		Mode.WALL:
			return false
		Mode.TRAP:
			return vel == Vector3.ZERO
	return true


func _check_overlaps() -> void:
	for a in get_overlapping_areas():
		if dead:
			return
		if a is Projectile:
			var other := a as Projectile
			if other.dead or other.owner_fighter == owner_fighter:
				continue
			if other.blocks_projectiles and mode == Mode.PROJECTILE:
				FX.impact(global_position, move.fx_color, 0.8, "energy", dir)
				die(false)
				return
			if mode == Mode.PROJECTILE and other.mode == Mode.PROJECTILE:
				# projectile clash: both lose one hit
				FX.impact((global_position + other.global_position) * 0.5, Color(1, 1, 1), 1.4, "energy", dir)
				pass
				other.hits_left -= 1
				hits_left -= 1
				if other.hits_left <= 0:
					other.die(false)
				if hits_left <= 0:
					die(false)
					return
			continue
		if not a.has_meta("fighter"):
			continue
		var f: Fighter = a.get_meta("fighter")
		if f == owner_fighter or hit_cooldown > 0 or hits_left <= 0 or not is_hitting_now():
			continue
		if battle != null and battle.has_method("projectile_contact"):
			battle.projectile_contact(self, f)


func on_landed_hit(result: int) -> void:
	hit_cooldown = hit_interval
	hits_left -= 1
	if mode == Mode.TRAP:
		FX.burst(global_position, move.fx_color, 1.2, 0.35)
		die(false)
		return
	if hits_left <= 0 and (mode == Mode.PROJECTILE):
		die(result != HitInfo.Result.MISS)


func die(explode: bool = true) -> void:
	if dead:
		return
	dead = true
	monitoring = false
	if explode and move != null and mode == Mode.PROJECTILE:
		FX.burst(global_position, move.fx_color, maxf(move.proj_size.x, 0.6) * 1.2, 0.3)
	if mode == Mode.WALL and visual != null:
		FX.debris(global_position + Vector3(0, 1, 0), Color(0.45, 0.33, 0.22), 8, 0.25)
	queue_free()
