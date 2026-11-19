class_name CharacterBuilder
extends RefCounted
## Procedural 3D anime/comic hero generator.
## Builds sculpted, vertex-colored meshes in code (lofted muscle tubes, a
## deformed skull with jaw, swept hair spikes, layered cape sheets, plates)
## onto the CharacterRig joint hierarchy, shaded with anime_cel.gdshader and a
## thin keyframe ink outline. Per-character costumes live in CharacterDesigns.
##
## Local conventions (same as Poses/CharacterRig): the fighter faces +X, the
## near side is +Z, limbs hang down -Y from their joints. Tube angle 0 = front
## (+X), PI/2 = near side (+Z), PI = back.

const ANIME := preload("res://shaders/anime_cel.gdshader")
const OUTLINE := preload("res://shaders/anime_outline.gdshader")
const SIDES := 14

var rig: CharacterRig
var d: CharacterData
var b: float = 1.0
var hs: float = 1.0
var _mats: Dictionary = {}
var _outline: ShaderMaterial

# ---- body layout knobs (set by designs before build_body) ----
var build: String = "hero"          # hero | hulk | lean | slim
var col_torso: Variant = Color.WHITE
var col_pelvis: Variant = Color.WHITE
var col_uarm: Variant = Color.WHITE
var col_farm: Variant = Color.WHITE
var col_hand: Variant = Color.WHITE
var col_thigh: Variant = Color.WHITE
var col_shin: Variant = Color.WHITE
var col_foot: Variant = Color.WHITE
var col_neck: Variant = Color.WHITE
var col_head: Variant = Color.WHITE
var kind_torso: String = "cloth"
var kind_arm: String = "cloth"
var kind_farm: String = "cloth"
var kind_hand: String = "skin"
var kind_leg: String = "cloth"
var kind_foot: String = "cloth"
var kind_head: String = "skin"
var head_shape: String = "human"    # human | big | mask | helmet
var face: bool = true               # nose / mouth / ears
var limb_scale: float = 1.0
var chest_scale: float = 1.0
var waist_scale: float = 1.0
var leg_scale: float = 1.0
var shoulder_w: float = 0.25

# derived after build_body
var head_c: Vector3 = Vector3.ZERO
var head_r: Vector3 = Vector3.ONE


static func build_for(r: CharacterRig, data: CharacterData) -> void:
	var cb := CharacterBuilder.new()
	cb.rig = r
	cb.d = data
	cb.b = data.bulk
	cb.hs = data.head_size
	cb._init_defaults()
	CharacterDesigns.apply(cb)


func _init_defaults() -> void:
	var ink := Color(0.05, 0.03, 0.08).lerp(d.color_primary.darkened(0.85), 0.25)
	_outline = ShaderMaterial.new()
	_outline.shader = OUTLINE
	_outline.set_shader_parameter("ink_color", ink)
	_outline.set_shader_parameter("outline_width", 0.007)
	col_torso = d.color_primary
	col_pelvis = d.color_primary
	col_uarm = d.color_primary
	col_farm = d.color_primary
	col_hand = d.color_skin
	col_thigh = d.color_primary
	col_shin = d.color_primary
	col_foot = d.color_secondary
	col_neck = d.color_skin
	col_head = d.color_skin


# =============================================================== materials
## Material for vertex-colored meshes (base white) or flat primitives (base = col).
func mat(kind: String, base: Color = Color.WHITE) -> ShaderMaterial:
	var key := kind + base.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := make_material(d, base, kind, _outline)
	rig.mats.append(m)
	_mats[key] = m
	return m


static func make_material(data: CharacterData, base: Color, kind: String, outline: ShaderMaterial = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ANIME
	m.set_shader_parameter("base_color", base)
	var rim := data.aura_color.lightened(0.25)
	var rim2 := Color.from_hsv(fposmod(data.aura_color.h + 0.5, 1.0), 0.55, 1.0)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("rim2_color", rim2)
	match kind:
		"skin":
			m.set_shader_parameter("shadow_tint", Color(0.82, 0.58, 0.6))
			m.set_shader_parameter("gradient_strength", 0.1)
			m.set_shader_parameter("rim_strength", 1.0)
		"hair":
			m.set_shader_parameter("shadow_tint", Color(0.55, 0.45, 0.72))
			m.set_shader_parameter("hair_band", 0.9)
			m.set_shader_parameter("rim_strength", 1.5)
		"metal":
			m.set_shader_parameter("shadow_tint", Color(0.42, 0.45, 0.62))
			m.set_shader_parameter("core_shadow", 0.6)
			m.set_shader_parameter("spec_strength", 0.9)
			m.set_shader_parameter("spec_size", 0.09)
			m.set_shader_parameter("rim_strength", 1.6)
		"dark":
			m.set_shader_parameter("shadow_tint", Color(0.55, 0.55, 0.8))
			m.set_shader_parameter("self_light", 1.25)
			m.set_shader_parameter("rim_strength", 1.9)
			m.set_shader_parameter("rim_width", 0.36)
		"glow":
			m.set_shader_parameter("shadow_tint", Color(1, 1, 1))
			m.set_shader_parameter("core_shadow", 1.0)
			m.set_shader_parameter("self_light", 2.6)
			m.set_shader_parameter("rim_strength", 0.0)
			m.set_shader_parameter("rim2_strength", 0.0)
		"ink":
			m.set_shader_parameter("shadow_tint", Color(0.8, 0.8, 0.9))
			m.set_shader_parameter("rim_strength", 0.0)
			m.set_shader_parameter("rim2_strength", 0.0)
		_:
			m.set_shader_parameter("shadow_tint", Color(0.58, 0.5, 0.78))
	if outline != null and kind != "glow" and kind != "ink":
		m.next_pass = outline
	return m


# =============================================================== mesh generation
static func _c(col: Variant, t: float, a: float) -> Color:
	if col is Callable:
		return (col as Callable).call(t, a)
	return col


static func _commit(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Lofted tube along local Y. prof rows: [y, rx, rz, (xoff), (zoff)].
## col: Color or Callable(t: 0..1 along profile, angle) -> Color.
static func tube(prof: Array, col: Variant, sides: int = SIDES, caps: bool = true) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var rows := prof.size()
	for i in rows:
		var pr: Array = prof[i]
		var y: float = pr[0]
		var rx: float = pr[1]
		var rz: float = pr[2]
		var xo: float = pr[3] if pr.size() > 3 else 0.0
		var zo: float = pr[4] if pr.size() > 4 else 0.0
		var i0 := maxi(0, i - 1)
		var i1 := mini(rows - 1, i + 1)
		var pa: Array = prof[i0]
		var pb: Array = prof[i1]
		var dy: float = float(pb[0]) - float(pa[0])
		var dr: float = ((float(pb[1]) + float(pb[2])) - (float(pa[1]) + float(pa[2]))) * 0.5
		var slope := 0.0
		if absf(dy) > 0.0001:
			slope = -dr / dy
		var t := float(i) / float(maxi(1, rows - 1))
		for k in sides:
			var a := TAU * float(k) / float(sides)
			var ca := cos(a)
			var sa := sin(a)
			v.append(Vector3(xo + ca * rx, y, zo + sa * rz))
			n.append(Vector3(ca * rz, slope * (rx + rz) * 0.5, sa * rx).normalized())
			c.append(_c(col, t, a))
	for i in rows - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var p0 := i * sides + k
			var p1 := i * sides + k2
			var p2 := (i + 1) * sides + k
			var p3 := (i + 1) * sides + k2
			idx.append_array([p0, p2, p1, p1, p2, p3])
	if caps:
		for end in [0, rows - 1]:
			var pr2: Array = prof[end]
			var other: Array = prof[1 if end == 0 else rows - 2]
			var up := 1.0 if float(pr2[0]) > float(other[0]) else -1.0
			var xo2: float = pr2[3] if pr2.size() > 3 else 0.0
			var zo2: float = pr2[4] if pr2.size() > 4 else 0.0
			var ci := v.size()
			v.append(Vector3(xo2, float(pr2[0]) + up * minf(float(pr2[1]), float(pr2[2])) * 0.35, zo2))
			n.append(Vector3(0, up, 0))
			c.append(_c(col, 0.0 if end == 0 else 1.0, 0.0))
			for k in sides:
				idx.append_array([ci, end * sides + k, end * sides + (k + 1) % sides])
	return _commit(v, n, c, idx)


## Deformable ellipsoid. deform: Callable(u: unit-sphere point, p: scaled point) -> Vector3.
## Normals are rebuilt numerically from the deformed grid.
static func blob(radii: Vector3, col: Variant, deform: Callable = Callable(), lat: int = 14, lon: int = 20) -> ArrayMesh:
	var grid: Array = []
	var units: Array = []
	for i in lat + 1:
		var phi := PI * float(i) / float(lat)
		var y := cos(phi)
		var rr := sin(phi)
		var row: Array = []
		var urow: Array = []
		for j in lon:
			var th := TAU * float(j) / float(lon)
			var u := Vector3(rr * cos(th), y, rr * sin(th))
			var p := u * radii
			if deform.is_valid():
				p = deform.call(u, p)
			row.append(p)
			urow.append(u)
		grid.append(row)
		units.append(urow)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for i in lat + 1:
		for j in lon:
			var p: Vector3 = grid[i][j]
			var u: Vector3 = units[i][j]
			var pe: Vector3 = grid[i][(j + 1) % lon]
			var pw: Vector3 = grid[i][(j - 1 + lon) % lon]
			var pn: Vector3 = grid[maxi(0, i - 1)][j]
			var ps: Vector3 = grid[mini(lat, i + 1)][j]
			var nn := (pe - pw).cross(ps - pn)
			if nn.length() < 0.000001:
				nn = Vector3(u.x / radii.x, u.y / radii.y, u.z / radii.z)
			nn = nn.normalized()
			var radial := Vector3(u.x / radii.x, u.y / radii.y, u.z / radii.z)
			if nn.dot(radial) < 0.0:
				nn = -nn
			v.append(p)
			n.append(nn)
			c.append(_c(col, u.y * 0.5 + 0.5, TAU * float(j) / float(lon)))
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var p0 := i * lon + j
			var p1 := i * lon + j2
			var p2 := (i + 1) * lon + j
			var p3 := (i + 1) * lon + j2
			idx.append_array([p0, p2, p1, p1, p2, p3])
	return _commit(v, n, c, idx)


## Tapered tube swept along a polyline (hair spikes, claws, horns, ears, chains).
static func sweep(pts: PackedVector3Array, radii: PackedFloat32Array, col: Variant, sides: int = 6, flat: float = 1.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var cnt := pts.size()
	for i in cnt:
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == cnt - 1:
			t = pts[cnt - 1] - pts[cnt - 2]
		else:
			t = pts[i + 1] - pts[i - 1]
		t = t.normalized()
		var side := t.cross(Vector3(0.0, 0.0, 1.0))
		if side.length() < 0.05:
			side = t.cross(Vector3.UP)
		side = side.normalized()
		var up := side.cross(t).normalized()
		var tt := float(i) / float(maxi(1, cnt - 1))
		for k in sides:
			var a := TAU * float(k) / float(sides)
			var dir := side * cos(a) + up * sin(a) * flat
			v.append(pts[i] + dir * radii[i])
			n.append(dir.normalized())
			c.append(_c(col, tt, a))
	for i in cnt - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			idx.append_array([i * sides + k, (i + 1) * sides + k, i * sides + k2, i * sides + k2, (i + 1) * sides + k, (i + 1) * sides + k2])
	var ci := v.size()
	v.append(pts[0])
	n.append((pts[0] - pts[1]).normalized())
	c.append(_c(col, 0.0, 0.0))
	for k in sides:
		idx.append_array([ci, k, (k + 1) % sides])
	return _commit(v, n, c, idx)


## Quadratic-bezier spike from root along dir with a bend, tapering to a point.
static func spike(root: Vector3, dir: Vector3, length: float, width: float, bend: Vector3, col: Variant, seg: int = 5, flat: float = 0.7) -> ArrayMesh:
	var p1 := root + dir.normalized() * length * 0.5 + bend * length * 0.25
	var p2 := root + dir.normalized() * length + bend * length * 0.6
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for i in seg + 1:
		var t := float(i) / float(seg)
		var a := root.lerp(p1, t)
		var bb := p1.lerp(p2, t)
		pts.append(a.lerp(bb, t))
		rad.append(width * (1.0 - t) * (1.0 - t * 0.15) + 0.0005)
	return sweep(pts, rad, col, 6, flat)


## Hanging cloth sheet (capes, coat tails, banners). rows: [y, half_width, wrap_depth, xoff].
## The sheet bows backward (-X) by wrap_depth at its center; hem can be tattered.
static func sheet(rows: Array, col: Variant, cols_n: int = 10, tatter: float = 0.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var rn := rows.size()
	for i in rn:
		var r: Array = rows[i]
		var y: float = r[0]
		var hw: float = r[1]
		var wrap: float = r[2]
		var xo: float = r[3] if r.size() > 3 else 0.0
		var t := float(i) / float(maxi(1, rn - 1))
		for j in cols_n + 1:
			var u := -1.0 + 2.0 * float(j) / float(cols_n)
			var yy := y
			if i == rn - 1 and tatter > 0.0:
				yy -= absf(sin(u * 9.0)) * tatter
			v.append(Vector3(xo - wrap * (1.0 - u * u), yy, u * hw))
			var nrm := Vector3(-1.0, 0.0, u * wrap * 2.0 / maxf(hw, 0.01)).normalized()
			n.append(nrm)
			c.append(_c(col, t, u))
	for i in rn - 1:
		for j in cols_n:
			var p0 := i * (cols_n + 1) + j
			var p1 := p0 + 1
			var p2 := p0 + cols_n + 1
			var p3 := p2 + 1
			idx.append_array([p0, p2, p1, p1, p2, p3])
	return _commit(v, n, c, idx)


# =============================================================== placement helpers
func add(parent: Node3D, mesh: Mesh, kind: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, base: Color = Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(kind, base)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


func joint(parent: Node3D, jname: String, pos: Vector3) -> Node3D:
	return rig._joint(parent, jname, pos)


func j(jname: String) -> Node3D:
	return rig.j[jname]


## Point on the head surface in head-joint space from a direction (x fwd, y up, z near).
func head_point(dir: Vector3, inset: float = 0.9) -> Vector3:
	var u := dir.normalized()
	return head_c + u * head_r * inset


# =============================================================== the body
func build_body() -> void:
	var w := b
	var ch := chest_scale
	var ws := waist_scale
	var lm := limb_scale * w
	var lg := leg_scale * w
	match build:
		"hulk":
			ch *= 1.28
			ws *= 1.08
			lm *= 1.3
			lg *= 1.15
		"lean":
			ch *= 0.9
			ws *= 0.86
			lm *= 0.88
			lg *= 0.92
		"slim":
			ch *= 0.84
			ws *= 0.82
			lm *= 0.8
			lg *= 0.86
	rig.body = joint(rig.proc_root, "body", Vector3.ZERO)
	rig.hips = joint(rig.body, "hips", Vector3(0, 1.0, 0))
	rig.torso = joint(rig.hips, "torso", Vector3.ZERO)

	# pelvis + torso (V-taper hero proportions)
	add(rig.hips, tube([[0.1, 0.13 * ws * w, 0.155 * ws * w], [0.0, 0.142 * ws * w, 0.172 * ws * w],
		[-0.09, 0.138 * ws * w, 0.168 * ws * w], [-0.15, 0.1 * w, 0.125 * w]], col_pelvis), kind_torso)
	add(rig.torso, tube([[-0.02, 0.128 * ws * w, 0.152 * ws * w], [0.12, 0.13 * ws * w, 0.158 * ws * w],
		[0.28, 0.15 * ch * w, 0.198 * ch * w, 0.012], [0.42, 0.168 * ch * w, 0.232 * ch * w, 0.024],
		[0.55, 0.156 * ch * w, 0.252 * ch * w, 0.012], [0.65, 0.12 * ch * w, 0.222 * ch * w],
		[0.73, 0.075 * w, 0.12 * w]], col_torso), kind_torso)
	# pec / ab definition lines on bare or tight suits come from shading; neck:
	add(rig.torso, tube([[0.66, 0.062 * w, 0.064 * w], [0.88, 0.055 * w, 0.058 * w]], col_neck, 10), kind_head if head_shape != "human" else "skin")

	# head
	rig.head = joint(rig.torso, "head", Vector3(0, 0.8, 0))
	head_c = Vector3(0.012, 0.135 * hs, 0)
	head_r = Vector3(0.112, 0.13, 0.1) * hs
	var shape := head_shape
	var hr := head_r
	var deform := func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		if shape == "big":
			if u.y > -0.2:
				q *= 1.0 + (u.y + 0.2) * 0.55
			if u.x < 0.0:
				q.x *= 1.0 + (-u.x) * 0.35
		if u.y < 0.0:
			q.z *= 1.0 - 0.36 * (-u.y)
			if u.x > 0.2:
				q.x *= 1.0 - 0.06 * (-u.y)
		if u.x < 0.0:
			q.x *= 1.1
		if shape == "human" and u.x > 0.45 and u.y > 0.15 and u.y < 0.45:
			q.x += 0.008 * hr.x * 10.0 * (1.0 - absf(u.z) * 2.0)
		return q
	add(rig.head, blob(hr, col_head, deform, 16, 22), kind_head, head_c)
	if face:
		add(rig.head, blob(Vector3(0.016, 0.022, 0.014) * hs, col_head), kind_head, head_c + Vector3(0.108, -0.01, 0) * hs)
		for s in [1.0, -1.0]:
			add(rig.head, blob(Vector3(0.016, 0.03, 0.01) * hs, col_head), kind_head, head_c + Vector3(-0.01, -0.005, s * 0.098) * hs)
		add(rig.head, blob(Vector3(0.004, 0.003, 0.03) * hs, Color(0.25, 0.08, 0.1)), "ink", head_c + Vector3(0.1, -0.072, 0) * hs)

	# arms
	for side in ["n", "f"]:
		var sz := shoulder_w * w * ch if side == "n" else -shoulder_w * w * ch
		var sh := joint(rig.torso, "arm_" + side, Vector3(0, 0.6, sz))
		add(sh, blob(Vector3(0.1, 0.095, 0.1) * lm, col_uarm), kind_arm, Vector3(0, -0.02, 0))
		add(sh, tube([[0.0, 0.085 * lm, 0.085 * lm], [-0.07, 0.088 * lm, 0.083 * lm], [-0.17, 0.08 * lm, 0.074 * lm, 0.008],
			[-0.3, 0.058 * lm, 0.056 * lm]], col_uarm, 12), kind_arm)
		var el := joint(sh, "fore_" + side, Vector3(0, -0.31, 0))
		add(el, tube([[0.02, 0.06 * lm, 0.058 * lm], [-0.07, 0.07 * lm, 0.064 * lm, 0.006], [-0.2, 0.056 * lm, 0.05 * lm],
			[-0.29, 0.044 * lm, 0.04 * lm]], col_farm, 12), kind_farm)
		var hand := joint(el, "hand_" + side, Vector3(0, -0.31, 0))
		add(hand, blob(Vector3(0.058, 0.068, 0.052) * lm, col_hand), kind_hand, Vector3(0.005, -0.01, 0))
		add(hand, blob(Vector3(0.022, 0.03, 0.02) * lm, col_hand), kind_hand, Vector3(0.04 * lm, 0.01, (0.035 if side == "n" else -0.035) * lm))
		if side == "n":
			rig.hand_n = hand
		else:
			rig.hand_f = hand

	# legs
	for side in ["n", "f"]:
		var hz := 0.105 * w * ws if side == "n" else -0.105 * w * ws
		var hp := joint(rig.hips, "thigh_" + side, Vector3(0, -0.05, hz))
		add(hp, tube([[0.05, 0.1 * lg, 0.108 * lg], [-0.1, 0.11 * lg, 0.112 * lg, 0.01], [-0.28, 0.094 * lg, 0.093 * lg, 0.005],
			[-0.44, 0.068 * lg, 0.07 * lg]], col_thigh, 12), kind_leg)
		var kn := joint(hp, "shin_" + side, Vector3(0, -0.45, 0))
		add(kn, tube([[0.03, 0.07 * lg, 0.07 * lg], [-0.12, 0.08 * lg, 0.072 * lg, -0.012], [-0.3, 0.058 * lg, 0.054 * lg],
			[-0.42, 0.047 * lg, 0.045 * lg]], col_shin, 12), kind_leg)
		var foot := func(u: Vector3, p: Vector3) -> Vector3:
			var q := p
			if u.y < -0.3:
				q.y = -0.3 * 0.055
			if u.x > 0.0:
				q.y *= 1.0 - u.x * 0.35
			return q
		add(kn, blob(Vector3(0.135, 0.055, 0.062) * w, col_foot, foot, 10, 16), kind_foot, Vector3(0.065, -0.455, 0))


# =============================================================== reusable costume parts
func eyes(kind: String, col: Color) -> void:
	var h := rig.head
	for s in [1.0, -1.0]:
		var base := head_c + Vector3(0.1, 0.018, s * 0.043) * hs
		match kind:
			"normal":
				add(h, blob(Vector3(0.012, 0.02, 0.025) * hs, Color(0.97, 0.97, 0.95)), "ink", base, Vector3(0, 0, -8))
				add(h, blob(Vector3(0.01, 0.017, 0.013) * hs, col), "glow", base + Vector3(0.004, -0.001, s * 0.002) * hs)
				add(h, blob(Vector3(0.006, 0.009, 0.007) * hs, Color(0.02, 0.02, 0.04)), "ink", base + Vector3(0.009, -0.001, s * 0.002) * hs)
				add(h, blob(Vector3(0.007, 0.006, 0.03) * hs, Color(0.06, 0.04, 0.08)), "ink", base + Vector3(0.006, 0.018, 0) * hs, Vector3(s * 10.0, 0, -14))
				add(h, blob(Vector3(0.006, 0.005, 0.03) * hs, Color(0.08, 0.05, 0.08)), "ink", base + Vector3(0.008, 0.036, 0) * hs, Vector3(s * 14.0, 0, -10))
			"glow", "slit":
				var tall := 0.012 if kind == "glow" else 0.007
				add(h, blob(Vector3(0.012, tall + 0.006, 0.032) * hs, Color(0.03, 0.02, 0.05)), "ink", base, Vector3(s * 16.0, 0, 0))
				add(h, blob(Vector3(0.008, tall, 0.027) * hs, col), "glow", base + Vector3(0.006, 0, 0) * hs, Vector3(s * 16.0, 0, 0))
			"white":
				add(h, blob(Vector3(0.012, 0.03, 0.034) * hs, col), "glow", base + Vector3(0.004, 0.004, 0) * hs, Vector3(s * 22.0, 0, -6))
			"lens":
				add(h, blob(Vector3(0.012, 0.026, 0.032) * hs, Color(0.04, 0.04, 0.06)), "metal", base + Vector3(0.006, 0.004, 0) * hs, Vector3(s * 12.0, 0, -6))
				add(h, blob(Vector3(0.006, 0.01, 0.014) * hs, col), "glow", base + Vector3(0.014, 0.006, 0) * hs)


func hair_cap(col: Color, back_len: float = 0.0, fringe: float = 0.35) -> void:
	var hr := head_r
	var fr := fringe
	var bl := back_len
	var deform := func(u: Vector3, p: Vector3) -> Vector3:
		var q := p * 1.07
		# keep the face and jaw clear: pull everything below the hairline inside the skull
		if u.x > 0.2 and u.y < fr:
			q *= 0.78
		elif u.y < -0.05 and u.x > -0.55:
			q *= 0.7
		elif u.y < -0.05:
			q.z *= 0.8
			q.y -= bl * hr.y * 6.0 * (-u.y)
		return q
	add(rig.head, blob(hr, col, deform, 14, 20), "hair", head_c + Vector3(-0.006, 0.01, 0) * hs)


## Spike rooted on the head surface. dir in head space; bend added near the tip.
func hair_spike(on: Vector3, dir: Vector3, length: float, width: float, col: Color, bend: Vector3 = Vector3.ZERO) -> void:
	var root := head_point(on, 0.92)
	add(rig.head, spike(root, dir, length * hs, width * hs, bend, col), "hair")


func headband(cloth: Color, plate: Color, slant: float = 0.0, scratched: bool = false) -> void:
	var hb := Node3D.new()
	rig.head.add_child(hb)
	hb.position = head_c + Vector3(0, 0.05 * hs, 0)
	hb.rotation_degrees = Vector3(slant, 0, -8)
	add(hb, tube([[0.022 * hs, head_r.x * 1.08, head_r.z * 1.1], [-0.022 * hs, head_r.x * 1.1, head_r.z * 1.12]], cloth, 18, false), "cloth")
	var pm := add(hb, blob(Vector3(0.018, 0.034, 0.075) * hs, plate, Callable(), 8, 14), "metal", Vector3(head_r.x * 1.12, 0, 0))
	pm.scale = Vector3(1, 1, 1)
	# engraved leaf swirl
	var sw := PackedVector3Array()
	var sr := PackedFloat32Array()
	for i in 9:
		var a := float(i) * 0.75
		var rr := 0.004 + float(i) * 0.0022
		sw.append(Vector3(head_r.x * 1.12 + 0.017 * hs, sin(a) * rr * hs, cos(a) * rr * hs))
		sr.append(0.0022 * hs)
	add(hb, sweep(sw, sr, Color(0.15, 0.15, 0.2), 4), "ink")
	if scratched:
		add(hb, blob(Vector3(0.004, 0.003, 0.06) * hs, Color(0.1, 0.1, 0.12)), "ink", Vector3(head_r.x * 1.12 + 0.017 * hs, 0, 0), Vector3(25, 0, 0))
	# tails
	for s in [1.0, -1.0]:
		add(hb, spike(Vector3(-head_r.x, 0, s * 0.02), Vector3(-0.6, -1.0, s * 0.3), 0.22 * hs, 0.02 * hs, Vector3(-0.3, 0, 0), cloth, 4, 0.3), "cloth")


func cape(outer: Color, inner: Color, length: float = 1.25, top_w: float = 0.26, bot_w: float = 0.55, tatter: float = 0.0, wrap: float = 0.12) -> void:
	var cp := joint(rig.torso, "cape", Vector3(-0.15 * b * chest_scale, 0.66, 0))
	rig.cape = cp
	var half := length * 0.5
	var rows_a := [[0.04, top_w * b, wrap, 0.0], [-half * 0.5, lerpf(top_w, bot_w, 0.25) * b, wrap * 0.8, -0.03], [-half, lerpf(top_w, bot_w, 0.5) * b, wrap * 0.6, -0.05]]
	add(cp, sheet(rows_a, outer), "cloth")
	add(cp, sheet(rows_a, inner), "cloth", Vector3(0.012, 0, 0), Vector3.ZERO, Vector3(1, 1, 0.98))
	var c2 := joint(cp, "cape2", Vector3(-0.05, -half, 0))
	var rows_b := [[0.02, lerpf(top_w, bot_w, 0.5) * b, wrap * 0.6, 0.0], [-half * 0.5, lerpf(top_w, bot_w, 0.75) * b, wrap * 0.45, -0.02], [-half, bot_w * b, wrap * 0.3, -0.04]]
	add(c2, sheet(rows_b, outer, 10, tatter), "cloth")
	add(c2, sheet(rows_b, inner, 10, tatter), "cloth", Vector3(0.012, 0, 0), Vector3.ZERO, Vector3(1, 1, 0.98))
	# shoulder clasp
	add(rig.torso, tube([[0.7, 0.13 * b, 0.25 * b * chest_scale], [0.6, 0.16 * b, 0.27 * b * chest_scale]], outer, 16, false), "cloth", Vector3(-0.03, 0, 0))


func high_collar(col: Color, height: float = 0.2, flare: float = 1.0, kind: String = "cloth") -> void:
	add(rig.torso, tube([[0.64, 0.105 * b, 0.13 * b], [0.64 + height * 0.6, 0.11 * b * flare, 0.14 * b * flare], [0.64 + height, 0.125 * b * flare, 0.155 * b * flare]], col, 16, false), kind, Vector3(-0.012, 0, 0))


func robe_skirt(col: Variant, length: float = 0.8, flare: float = 1.0, kind: String = "cloth") -> void:
	add(rig.hips, tube([[0.06, 0.15 * b, 0.18 * b], [-0.2, 0.18 * b * flare, 0.22 * b * flare], [-length * 0.6, 0.22 * b * flare, 0.27 * b * flare],
		[-length, 0.25 * b * flare, 0.3 * b * flare]], col, 16, false), kind)


func belt(col: Color, buckle: Color = Color(-1, 0, 0), kind: String = "cloth") -> void:
	add(rig.hips, tube([[0.1, 0.138 * b * waist_scale, 0.162 * b * waist_scale], [0.05, 0.14 * b * waist_scale, 0.165 * b * waist_scale]], col, 16, false), kind)
	if buckle.r >= 0.0:
		add(rig.hips, blob(Vector3(0.015, 0.03, 0.045) * b, buckle), "metal", Vector3(0.14 * b * waist_scale, 0.075, 0))


func shoulder_pads_sharp(col: Color, kind: String = "metal", size: float = 1.0) -> void:
	for side in ["n", "f"]:
		var s := 1.0 if side == "n" else -1.0
		var sh := j("arm_" + side)
		add(sh, blob(Vector3(0.13, 0.055, 0.12) * b * size, col, func(u: Vector3, p: Vector3) -> Vector3:
			var q := p
			if u.y < 0.0:
				q.y *= 0.4
			return q), kind, Vector3(-0.005, 0.05, s * 0.025))
		add(sh, spike(Vector3(0.0, 0.06, s * 0.08) * b, Vector3(-0.2, 0.6, s * 1.0), 0.14 * b * size, 0.05 * b * size, Vector3(0, 0.3, 0), col, 4, 0.5), kind)


func claws(col: Color, count: int = 3, length: float = 0.24) -> void:
	for side in ["n", "f"]:
		var h := j("hand_" + side)
		for i in count:
			var z := (float(i) - float(count - 1) * 0.5) * 0.04
			add(h, spike(Vector3(0.04, -0.05, z), Vector3(0.6, -1.0, z * 3.0), length, 0.022, Vector3(0.8, 0.2, 0), col, 5, 0.6), "metal")


func gauntlet_spikes(col: Color, count: int = 3) -> void:
	for side in ["n", "f"]:
		var el := j("fore_" + side)
		var s := 1.0 if side == "n" else -1.0
		for i in count:
			add(el, spike(Vector3(-0.03, -0.06 - float(i) * 0.07, s * 0.05), Vector3(-0.6, 0.15, s * 0.8), 0.13, 0.025, Vector3(-0.2, 0.3, 0), col, 4, 1.0), "metal")


func chain_harness(col: Color) -> void:
	var lnk := TorusMesh.new()
	lnk.inner_radius = 0.012
	lnk.outer_radius = 0.026
	lnk.rings = 10
	lnk.ring_segments = 6
	for diag in [1.0, -1.0]:
		for i in 11:
			var t := float(i) / 10.0
			var p := Vector3(0.17 * b * chest_scale * (1.0 - absf(t - 0.5) * 0.4) , lerpf(0.62, 0.05, t), lerpf(0.2, -0.16, t) * diag * b)
			add(rig.torso, lnk, "metal", p, Vector3(90.0 * float(i % 2), 30, diag * 40.0), Vector3.ONE, col)
	add(rig.torso, blob(Vector3(0.03, 0.05, 0.05) * b, col), "metal", Vector3(0.19 * b * chest_scale, 0.34, 0))


func coat_tails(col: Color, length: float = 0.75) -> void:
	add(rig.torso, tube([[-0.02, 0.138 * b, 0.165 * b], [0.3, 0.16 * b, 0.21 * b, 0.012], [0.55, 0.165 * b, 0.262 * b, 0.012], [0.66, 0.13 * b, 0.235 * b]], col, 16, false), "cloth")
	add(rig.hips, tube([[0.08, 0.15 * b, 0.18 * b], [-0.3, 0.18 * b, 0.21 * b], [-length, 0.2 * b, 0.24 * b, -0.03]], col, 16, false), "cloth")
	for s in [1.0, -1.0]:
		add(rig.torso, blob(Vector3(0.012, 0.13, 0.05) * b, col.darkened(0.25)), "cloth", Vector3(0.155 * b, 0.55, s * 0.08 * b), Vector3(s * -12.0, 0, -12))


func mustache(col: Color, size: float = 1.0) -> void:
	for s in [1.0, -1.0]:
		var root := head_c + Vector3(0.105, -0.045, s * 0.008) * hs
		add(rig.head, spike(root, Vector3(0.2, -0.45, s * 1.0), 0.07 * hs * size, 0.014 * hs * size, Vector3(-0.2, -0.6, 0), col, 5, 0.6), "hair")


func beard(col: Color) -> void:
	var hr := head_r
	add(rig.head, blob(Vector3(0.085, 0.07, 0.09) * hs, col, func(u: Vector3, p: Vector3) -> Vector3:
		var q := p
		if u.x < -0.2:
			q *= 0.7
		return q), "hair", head_c + Vector3(0.04, -0.075, 0) * hs)
	mustache(col, 0.8)


func weapon_sword(blade: Color, handle: Color) -> void:
	var h := rig.hand_n
	add(h, tube([[0.1, 0.014, 0.014], [-0.1, 0.014, 0.014]], handle, 8), "cloth", Vector3(0, -0.01, 0), Vector3(0, 0, 90))
	add(h, blob(Vector3(0.03, 0.006, 0.04), Color(0.2, 0.2, 0.25)), "metal", Vector3(0.1, -0.01, 0), Vector3(0, 0, 90))
	add(h, tube([[0.0, 0.007, 0.022], [0.8, 0.006, 0.018], [0.92, 0.001, 0.004]], blade, 6), "metal", Vector3(0.1, -0.01, 0), Vector3(0, 0, -90))
