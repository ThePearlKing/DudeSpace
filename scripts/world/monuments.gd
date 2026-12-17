class_name Monuments
extends WorldPart
## The monolith chain: the steles, their glyphs, and who has risen.

var main: Main

## The ANCIENT of Harold: the stele again -- but softened. Tapering
## tiers with 45-degree diamond transition layers (nothing reads as a
## plain cube), and a crown only a little wider than the waist and
## SHORT, so the silhouette is a worn monolith, not a T. The waist
## carries a genuinely carved tetrahedral socket: the front plate is a
## custom mesh with the triangular mouth cut through it, three planar
## walls sinking to a black apex. Six pictograms ring the mouth.
## It does nothing. Yet.
var _h_monolith: Monolith = null

var _earth_monolith: Monolith = null

## a monolith was fed (locally or by a peer): raise the next stele,
## refresh every tracker strip
## instant (no animation) sync of everything monolith-stage-driven --
## used right after a save restores the stage
func _monolith_snap() -> void:
	if Game.monolith_stage == 0:
		# fresh chain: Harold stands on the surface, Earth sleeps below
		if _h_monolith != null and _h_monolith._root != null:
			_h_monolith._root.visible = true
			_h_monolith._root.global_position = \
				(_h_monolith.body.center as Vector3) + _h_monolith.dir \
				* float(_h_monolith.body.radius)
			_h_monolith._busy = false
		if _earth_monolith != null and _earth_monolith._root != null:
			_earth_monolith.risen = false
			_earth_monolith._root.global_position = \
				(_earth_monolith.body.center as Vector3) \
				+ _earth_monolith.dir \
				* (float(_earth_monolith.body.radius) - Monolith.RISE_DEPTH)
	if Game.monolith_stage >= 1:
		if _h_monolith != null and _h_monolith._root != null:
			_h_monolith._root.visible = false
			_h_monolith._root.global_position = _h_monolith.body.center \
				+ _h_monolith.dir * (float(_h_monolith.body.radius)
				- Monolith.RISE_DEPTH)
		if _earth_monolith != null and not _earth_monolith.risen:
			_earth_monolith.risen = true
			if _earth_monolith._root != null:
				_earth_monolith._root.global_position = \
					(_earth_monolith.body.center as Vector3) \
					+ _earth_monolith.dir * float(_earth_monolith.body.radius)
	if main.edge._boundary_mesh != null:
		main.edge._boundary_mesh.visible = Game.monolith_stage >= 8
	# THE UNIVERSE FROM OUTSIDE: a ball of night. Front faces only, so
	# it is invisible from within -- but stand in the white void and
	# look back, and there it is: black, full of stars, everything you
	# know inside it.
# (night veil removed -- the star ball + white shell do this with
	# real geometry now)
	for tr9 in get_tree().get_nodes_in_group("mono_tracker"):
		if tr9.has_method("refresh"):
			tr9.refresh()

func _on_monolith_advanced() -> void:
	if main.edge._boundary_mesh != null:
		main.edge._boundary_mesh.visible = Game.monolith_stage >= 8 and not main.sky_show._shatter_seq
	if Game.monolith_stage >= 1 and _earth_monolith != null \
			and not _earth_monolith.risen:
		_earth_monolith.rise()
	for cm9 in get_tree().get_nodes_in_group("chain_stele"):
		if cm9 is Monolith and cm9.stage <= Game.monolith_stage \
				and not cm9.risen:
			cm9.rise()
	for tr9 in get_tree().get_nodes_in_group("mono_tracker"):
		if tr9.has_method("refresh"):
			tr9.refresh()

func _h_monument(b, hrng: RandomNumberGenerator) -> void:
	# the YELLOW monolith: link 0 of the chain. Feeding it SPECIMEN 4
	# starts everything. Already fed on an older save? It sits sunk.
	_h_monolith = Monolith.new()
	main.add_child(_h_monolith)
	_h_monolith.stage = 0
	_build_monument(b, main._h_dir(hrng), _h_monolith)
	if Game.monolith_stage > 0:
		_h_monolith._root.visible = false
		_h_monolith._root.global_position = (b.center as Vector3) \
			+ _h_monolith.dir * (float(b.radius) - Monolith.RISE_DEPTH)

## THE MONUMENT, shared by every link of the chain: identical stone
## everywhere -- tiers, diamonds, the tetrahedral socket, the glyph
## ring, the crown pictogram. Only the crown's LOCATION HINT differs
## per stele (and Earth's is a placeholder until the lime source is
## decided).
func _build_monument(b, dir: Vector3, mono: Monolith) -> void:
	# chips + weathering roll from the monument's own seeded dice so
	# every stele weathers identically-in-kind but uniquely-in-detail
	var hrng := RandomNumberGenerator.new()
	hrng.seed = 618 + mono.stage * 77
	var bas := main._basis_from_up(dir)
	var root := Node3D.new()
	main.add_child(root)
	root.global_transform = Transform3D(bas, (b.center as Vector3)
		+ dir * float(b.radius))
	mono.body = b
	mono.dir = dir
	mono._root = root
	var stone := Surfaces.stone(Color("#8a7f70"))
	var dark := Surfaces.stone(Color("#6b6154"))
	# tiers: [size, position, yaw_degrees] -- diamonds break the cubic
	# monotony; the waist sits back so its face never fills the mouth
	for spec in [[Vector3(11.0, 2.4, 7.0), Vector3(0, 0.8, 0), 0.0],
			[Vector3(8.0, 2.0, 5.5), Vector3(0, 2.9, 0), 0.0],
			[Vector3(5.6, 0.7, 5.6), Vector3(0, 4.2, 0), 45.0],
			[Vector3(5.0, 4.5, 1.6), Vector3(0, 6.35, -1.1), 0.0],
			[Vector3(4.2, 0.6, 4.2), Vector3(0, 8.85, 0), 45.0],
			[Vector3(6.0, 1.6, 3.0), Vector3(0, 9.9, 0), 0.0],
			[Vector3(3.6, 0.9, 2.4), Vector3(0, 11.1, 0), 0.0]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		mi.mesh = bm
		mi.material_override = dark if float(spec[2]) > 0.0 else stone
		mi.position = spec[1]
		mi.rotation_degrees.y = float(spec[2])
		var shp := BoxShape3D.new()
		shp.size = spec[0]
		main._rockify(mi, shp)
		root.add_child(mi)
	# weathered chips: it has STOOD here
	for i in 5:
		var ch := MeshInstance3D.new()
		var chm := BoxMesh.new()
		chm.size = Vector3(hrng.randf_range(0.5, 1.2), hrng.randf_range(0.3, 0.7),
			hrng.randf_range(0.5, 1.0))
		ch.mesh = chm
		ch.material_override = dark
		ch.position = Vector3(hrng.randf_range(-4.5, 4.5), 0.3, hrng.randf_range(2.8, 4.4))
		ch.rotation = Vector3(hrng.randf_range(-0.3, 0.3), hrng.randf() * TAU, 0)
		root.add_child(ch)
	# THE SOCKET: the waist's front is a custom plate with the triangular
	# mouth REALLY cut through it -- ring plate, side skirts back to the
	# structural box, cavity walls to a black apex. True tetrahedron.
	var st8 := SurfaceTool.new()
	st8.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 24
	var hx := 2.5
	var hy := 2.25
	var rt := 1.0
	var cy := 6.35
	var zf := 1.8
	# skirts run all the way back to the structural box, which now sits
	# ENTIRELY behind the cavity apex -- nothing left to block the view
	var zback := -0.28
	var apex := Vector3(0, cy, -0.2)
	var stC := Color(0.541, 0.498, 0.439)
	# cut faces: cleaner, cooler grey than the weathered outside -- fresh
	# stone where the tool went through, still fading to black at the apex
	var mouth := Color(0.4, 0.38, 0.35)
	var deep := Color(0.022, 0.022, 0.025)
	var rectp: Array = []
	var holep: Array = []
	for i in N:
		var th := deg_to_rad(90.0 + 360.0 * float(i) / float(N))
		var dv := Vector2(cos(th), sin(th))
		var rr := minf(hx / maxf(0.001, absf(dv.x)), hy / maxf(0.001, absf(dv.y)))
		rectp.append(Vector3(dv.x * rr, cy + dv.y * rr, zf))
		# regular-triangle radius along this ray (vertex at 90 degrees)
		var loc := fposmod(th - deg_to_rad(90.0), TAU / 3.0)
		var rtri := rt * cos(PI / 3.0) / cos(loc - PI / 3.0)
		holep.append(Vector3(dv.x * rtri, cy + dv.y * rtri, zf))
	var addv := func(p: Vector3, col: Color, nrm: Vector3) -> void:
		st8.set_normal(nrm)
		st8.set_color(col)
		st8.add_vertex(p)
	for i in N:
		var j := (i + 1) % N
		# face plate ring: the mouth is genuinely IN the plate
		addv.call(rectp[i], stC, Vector3.BACK)
		addv.call(holep[i], stC, Vector3.BACK)
		addv.call(rectp[j], stC, Vector3.BACK)
		addv.call(rectp[j], stC, Vector3.BACK)
		addv.call(holep[i], stC, Vector3.BACK)
		addv.call(holep[j], stC, Vector3.BACK)
		# cavity wall sinking to the apex
		var wn: Vector3 = ((holep[j] as Vector3) - holep[i]).cross(apex - holep[i]).normalized()
		if wn.z < 0.0:
			wn = -wn
		addv.call(holep[i], mouth, wn)
		addv.call(holep[j], mouth, wn)
		addv.call(apex, deep, wn)
		# skirt back to the structural box
		var rb := Vector3(rectp[i].x, rectp[i].y, zback)
		var jb := Vector3(rectp[j].x, rectp[j].y, zback)
		var rn := Vector3(rectp[i].x, rectp[i].y - cy, 0).normalized()
		addv.call(rectp[i], stC, rn)
		addv.call(rb, stC, rn)
		addv.call(rectp[j], stC, rn)
		addv.call(rectp[j], stC, rn)
		addv.call(rb, stC, rn)
		addv.call(jb, stC, rn)
	var plate := MeshInstance3D.new()
	plate.mesh = st8.commit()
	# the plate wears the SAME stone grain as the rest of the monument --
	# vertex colors carry the cavity's depth fade, the fbm carries the rock
	var psh2 := Shader.new()
	psh2.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 vpos;
varying vec4 vcol;
float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x);
	float b = mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x);
	float c = mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x);
	float d = mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}
float fbm(vec3 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 4; i++) {
		v += vnoise(p) * amp;
		p *= 2.1;
		amp *= 0.5;
	}
	return v;
}
void vertex() {
	vpos = VERTEX;
	vcol = COLOR;
}
void fragment() {
	float n = fbm(vpos * 4.0);
	vec3 col = vcol.rgb * (0.72 + 0.4 * n);
	float seam = smoothstep(0.46, 0.5, abs(fract(fbm(vpos * 2.4) * 3.0) - 0.5));
	col *= 0.82 + 0.18 * seam;
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""
	var pmat := ShaderMaterial.new()
	pmat.shader = psh2
	plate.material_override = pmat
	# solid hitbox over the whole carved front -- you don't fit in the
	# mouth anyway, so the collider ignores the carving
	var pbody := Monolith.MonoSocket.new()
	pbody.host = mono
	var pcs := CollisionShape3D.new()
	var pbs := BoxShape3D.new()
	pbs.size = Vector3(hx * 2.0, hy * 2.0, zf - zback)
	pcs.shape = pbs
	pcs.position = Vector3(0, cy, (zf + zback) * 0.5)
	pbody.add_child(pcs)
	plate.add_child(pbody)
	root.add_child(plate)
	# six pictograms ringing the mouth
	# ring nudged up + tightened so the bottom glyph clears the diamond
	# tier instead of sinking into it
	for g in 6:
		var ga := TAU * float(g) / 6.0 + 0.26
		_h_glyph(root, g, Vector3(cos(ga) * 1.5, cy + 0.2 + sin(ga) * 1.5, 1.84))
	# and up TOP, alone on the big crown tier. NOBODY carved these --
	# the stele reflects what it points at; the glyphs are a magical
	# relation to the location of each piece. Harold's faces the
	# machine planet; Earth's shows a little house, because the lime
	# piece waits under a roof on Earth.
	_h_glyph(root, 6 if mono.stage == 0 else (7 if mono.stage == 1 else 8),
		Vector3(0, 9.9, 1.55))

## One carved pictogram, flat on the monument face, drawn with thin
## engraved bars. 0: the stalker-thulhus (tentacles going down). 1: the
## black hole with its ring. 2: an icosahedron down its five-fold axis.
## 3: the triangle -- the THING. 4: the noodle god (the eye, four
## reaching arms). 5: the fork.
func _h_glyph(root: Node3D, kind: int, at: Vector3) -> void:
	var ink := Surfaces.stone(Color("#332a1f"))
	var g := Node3D.new()
	g.position = at
	root.add_child(g)
	var bar := func(sz: Vector2, pos: Vector2, rot: float) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(sz.x, sz.y, 0.05)
		mi.mesh = bm
		mi.material_override = ink
		mi.position = Vector3(pos.x, pos.y, 0)
		mi.rotation_degrees.z = rot
		g.add_child(mi)
	var ring := func(r_in: float, r_out: float, tilt: float) -> void:
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_in
		tm.outer_radius = r_out
		mi.mesh = tm
		mi.material_override = ink
		mi.rotation_degrees = Vector3(90, 0, tilt)
		g.add_child(mi)
	match kind:
		0:
			# the stalker-thulhus: the ring of flesh, the eye-dot, the
			# tentacles going down
			ring.call(0.18, 0.24, 0.0)
			bar.call(Vector2(0.08, 0.08), Vector2.ZERO, 0.0)
			for si in 3:
				bar.call(Vector2(0.05, 0.3), Vector2(-0.12 + 0.12 * float(si), -0.36), 18.0 - 14.0 * float(si))
				bar.call(Vector2(0.05, 0.18), Vector2(-0.14 + 0.12 * float(si), -0.52), -20.0 + 16.0 * float(si))
		1:
			# the hole and its ring
			ring.call(0.1, 0.2, 0.0)
			bar.call(Vector2(0.62, 0.05), Vector2.ZERO, -18.0)
			bar.call(Vector2(0.4, 0.04), Vector2(0, -0.07), -18.0)
		2:
			# an ACTUAL icosahedron in 3D perspective: the real solid's
			# projected vertices, all 30 edges -- hidden edges etched
			# thinner, front edges deep, like a proper technical carving
			for ed in [
				[0.380, -0.001, 0.169, -0.288, true],
				[0.380, -0.001, 0.171, 0.126, false],
				[0.380, -0.001, 0.170, -0.261, false],
				[0.380, -0.001, 0.169, 0.083, true],
				[0.380, -0.001, 0.170, 0.339, true],
				[-0.169, 0.288, 0.171, 0.126, false],
				[-0.169, 0.288, -0.169, -0.083, false],
				[-0.169, 0.288, -0.170, 0.261, true],
				[-0.169, 0.288, -0.380, 0.001, false],
				[-0.169, 0.288, 0.170, 0.339, false],
				[-0.170, -0.339, 0.169, -0.288, true],
				[-0.170, -0.339, -0.169, -0.083, false],
				[-0.170, -0.339, 0.170, -0.261, false],
				[-0.170, -0.339, -0.380, 0.001, false],
				[-0.170, -0.339, -0.171, -0.126, true],
				[0.169, -0.288, 0.170, -0.261, false],
				[0.169, -0.288, 0.169, 0.083, true],
				[0.169, -0.288, -0.171, -0.126, true],
				[0.171, 0.126, -0.169, -0.083, false],
				[0.171, 0.126, 0.170, -0.261, false],
				[0.171, 0.126, 0.170, 0.339, false],
				[-0.169, -0.083, 0.170, -0.261, false],
				[-0.169, -0.083, -0.380, 0.001, false],
				[-0.170, 0.261, -0.380, 0.001, true],
				[-0.170, 0.261, 0.169, 0.083, true],
				[-0.170, 0.261, -0.171, -0.126, true],
				[-0.170, 0.261, 0.170, 0.339, true],
				[-0.380, 0.001, -0.171, -0.126, true],
				[0.169, 0.083, -0.171, -0.126, true],
				[0.169, 0.083, 0.170, 0.339, true],
			]:
				var a4 := Vector2(float(ed[0]), float(ed[1]))
				var b4 := Vector2(float(ed[2]), float(ed[3]))
				bar.call(Vector2(a4.distance_to(b4), 0.045 if bool(ed[4]) else 0.022),
					(a4 + b4) * 0.5, rad_to_deg((b4 - a4).angle()))
		3:
			# the pyramid
			# exact endpoints: the sides MEET the base corners instead of
			# skidding past them
			var tA := Vector2(0, 0.3)
			var tB := Vector2(-0.28, -0.2)
			var tC := Vector2(0.28, -0.2)
			for pr in [[tA, tB], [tB, tC], [tC, tA]]:
				var a5: Vector2 = pr[0]
				var b5: Vector2 = pr[1]
				bar.call(Vector2(a5.distance_to(b5) - 0.01, 0.05), (a5 + b5) * 0.5,
					rad_to_deg((b5 - a5).angle()))
		4:
			# the noodle god: the eye and its four reaching arms
			ring.call(0.16, 0.22, 0.0)
			bar.call(Vector2(0.1, 0.1), Vector2.ZERO, 45.0)
			for ri in 4:
				var ra := TAU * float(ri) / 4.0 + TAU / 8.0
				bar.call(Vector2(0.14, 0.04), Vector2(cos(ra), sin(ra)) * 0.34, rad_to_deg(ra))
		5:
			# the fork. it is coming.
			bar.call(Vector2(0.06, 0.42), Vector2(0, -0.22), 0.0)
			bar.call(Vector2(0.34, 0.05), Vector2(0, 0.02), 0.0)
		6:
			# BIG COMPUTER: the machine planet itself -- a circle whose
			# FACE is etched with motherboard traces. Everything stays
			# inside the disc: stepped lines, right-angle bends, square
			# pads where they end. Reads as a planet wearing a circuit.
			ring.call(0.3, 0.38, 0.0)
			# trace 1: long horizontal across the upper face, pad at each end
			bar.call(Vector2(0.34, 0.035), Vector2(-0.02, 0.14), 0.0)
			bar.call(Vector2(0.055, 0.055), Vector2(-0.21, 0.14), 0.0)
			bar.call(Vector2(0.055, 0.055), Vector2(0.17, 0.14), 0.0)
			# trace 2: enters left, steps DOWN, runs to a centre pad
			bar.call(Vector2(0.16, 0.035), Vector2(-0.14, 0.0), 0.0)
			bar.call(Vector2(0.1, 0.035), Vector2(-0.06, -0.05), 90.0)
			bar.call(Vector2(0.12, 0.035), Vector2(0.0, -0.1), 0.0)
			bar.call(Vector2(0.055, 0.055), Vector2(0.08, -0.1), 0.0)
			# trace 3: lower right, steps up into the fat pad
			bar.call(Vector2(0.14, 0.035), Vector2(0.12, -0.22), 0.0)
			bar.call(Vector2(0.09, 0.035), Vector2(0.19, -0.18), 90.0)
			bar.call(Vector2(0.07, 0.07), Vector2(0.19, -0.1), 0.0)
			# lone pads: the glowing vias of the motherboard face
			bar.call(Vector2(0.045, 0.045), Vector2(-0.18, -0.2), 0.0)
			bar.call(Vector2(0.045, 0.045), Vector2(0.02, 0.26), 0.0)
			for pi3 in 3:
				bar.call(Vector2(0.05, 0.24), Vector2(-0.14 + 0.14 * float(pi3), 0.16), 0.0)
		8:
			# PLACEHOLDER: a ring holding a single silent bar. The stele
			# has not decided what it points at yet.
			ring.call(0.3, 0.38, 0.0)
			bar.call(Vector2(0.3, 0.05), Vector2.ZERO, 0.0)
		7:
			# HAROLD'S HOUSE: the lime piece hides under a roof. Ground
			# line, two walls, a gable, a door, and the crooked chimney
			# he never fixed.
			bar.call(Vector2(0.4, 0.035), Vector2(0, -0.3), 0.0)
			bar.call(Vector2(0.035, 0.3), Vector2(-0.17, -0.14), 0.0)
			bar.call(Vector2(0.035, 0.3), Vector2(0.17, -0.14), 0.0)
			bar.call(Vector2(0.27, 0.035), Vector2(-0.085, 0.12), 50.0)
			bar.call(Vector2(0.27, 0.035), Vector2(0.085, 0.12), -50.0)
			bar.call(Vector2(0.035, 0.14), Vector2(0.06, -0.24), 0.0)
			bar.call(Vector2(0.045, 0.12), Vector2(-0.11, 0.17), 8.0)
