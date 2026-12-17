class_name FacilityKit
extends Part
## Curved floors, plates, signs and materials everything else is built from.

var site: MainframeComplex

## the DATA WALL shader: scrolling glyph blocks, scanlines, alive
var _data_mat_cache: ShaderMaterial = null

func _mesh_from_faces(faces: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in faces.size():
		var v := faces[i]
		var n := v.normalized()
		st.set_normal(n)
		st.set_uv(Vector2(atan2(n.z, n.x) / TAU + 0.5,
			acos(clampf(n.y, -1.0, 1.0)) / PI))
		st.add_vertex(v)
	return st.commit()

func _femissive(c: Color, emit: float) -> StandardMaterial3D:
	var key := c.to_html(true) + ("_%.2f" % emit)
	if site._fmat_cache.has(key):
		return site._fmat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = emit
	m.metallic = 0.1
	m.roughness = 0.6
	m.set_meta("lit_emit", emit)
	m.set_meta("lit_col", c)
	site._fmat_cache[key] = m
	return m

func _pdir(a: float) -> Vector3:
	return (site._u0 * cos(a) + site._e1 * sin(a)).normalized()

func _tang(a: float) -> Vector3:
	return (-site._u0 * sin(a) + site._e1 * cos(a)).normalized()

func _fr(a: float) -> Basis:
	return Basis(site._e2, _pdir(a), _tang(a)).orthonormalized()

func _bup(up: Vector3) -> Basis:
	var x := up.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = up.cross(Vector3(1, 0, 0))
	x = x.normalized()
	return Basis(x, up, x.cross(up).normalized()).orthonormalized()

## spherical helpers: direction / frame at arc angle a, lateral angle b
func _sdir(a: float, beta: float) -> Vector3:
	return (_pdir(a) * cos(beta) + site._e2 * sin(beta)).normalized()

func _sbas(a: float, beta: float) -> Basis:
	var upv := _sdir(a, beta)
	var ex := (-_pdir(a) * sin(beta) + site._e2 * cos(beta)).normalized()
	return Basis(ex, upv, ex.cross(upv)).orthonormalized()

## one spherical floor tile (curves with gravity in BOTH axes)
func _stile(a: float, beta: float, size: Vector3, rad: float,
		col: Color) -> void:
	_plate(size, Transform3D(_sbas(a, beta), site._C + _sdir(a, beta) * rad),
		Vector3.ZERO, col, 0.0)

## floor/ceiling as chained ARC STRIPS: every big room curves with
## gravity exactly like the deck. len_z is the FULL span to cover --
## strips are laid edge to edge so the floor always reaches the walls
## (short floors were the mystery door-steps).
func _arc_floor(a_c: float, width: float, len_z: float, rad: float,
		xoff: float) -> void:
	var n := maxi(1, int(ceil((len_z - 0.4) / 4.3)))
	var stp := ((len_z - 4.6) / float(n - 1)) / rad if n > 1 else 0.0
	for k in n:
		var a := a_c + stp * (float(k) - float(n - 1) * 0.5)
		_plate(Vector3(width, 0.5, 4.6),
			Transform3D(_fr(a), site._C + _pdir(a) * rad), Vector3(xoff, 0, 0),
			MainframeComplex.DARK, 0.0)

## visible plate with an EXPLICIT material (maze walls etc)
func _plate_m(size: Vector3, xf: Transform3D, off: Vector3,
		mat: Material) -> void:
	var sb := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Surfaces.box_mesh(size)
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(size)
	sb.add_child(cs)
	site.add_child(sb)
	sb.global_transform = xf
	sb.translate_object_local(off)

## SECOND arc family: frames curving along e2 (lateral). X = lateral
## tangent, Y = radial up, Z = e1. Right-handed by construction.
func _pdx(b: float) -> Vector3:
	return (site._u0 * cos(b) + site._e2 * sin(b)).normalized()

func _fx(b: float) -> Basis:
	var upb := _pdx(b)
	var tb := (-site._u0 * sin(b) + site._e2 * cos(b)).normalized()
	return Basis(tb, upb, site._e1).orthonormalized()

## fam 0: X = e2 lateral, Z = arc tangent (the _fr family unchanged).
## fam 1: X = e1 lateral, Y radial, Z = MINUS the arc tangent -- keeps
## X as "sideways" in both families so every builder shares math.
func _abas9(fam: int, a: float) -> Basis:
	if fam == 0:
		return _fr(a)
	var upb := _pdx(a)
	var tb := (-site._u0 * sin(a) + site._e2 * cos(a)).normalized()
	return Basis(site._e1, upb, -tb).orthonormalized()

func _aup9(fam: int, a: float) -> Vector3:
	return _pdir(a) if fam == 0 else _pdx(a)

static func _awrap(d: float) -> float:
	return fposmod(d + PI, TAU) - PI

## _arc_floor generalised to either arc family
func _arc_floor_f(fam: int, a_c: float, width: float, len_z: float,
		rad: float, xoff: float) -> void:
	var n := maxi(1, int(ceil((len_z - 0.4) / 4.3)))
	var stp := ((len_z - 4.6) / float(n - 1)) / rad if n > 1 else 0.0
	for k in n:
		var a := a_c + stp * (float(k) - float(n - 1) * 0.5)
		_plate(Vector3(width, 0.5, 4.6),
			Transform3D(_abas9(fam, a), site._C + _aup9(fam, a) * rad),
			Vector3(xoff, 0, 0), MainframeComplex.DARK, 0.0)

## a plate frame whose floor follows the sphere in BOTH directions:
## grid of tilted tiles around direction dc (used for the cockpit cap)
func _cap_tiles(half_n: int, rad: float, pitch: float, mat_col: Color) -> void:
	for i in range(-half_n, half_n + 1):
		for j in range(-half_n, half_n + 1):
			var dirv := (-site._u0 + site._e1 * (float(i) * pitch / rad)
				+ site._e2 * (float(j) * pitch / rad)).normalized()
			var ex := (site._e2 - dirv * dirv.dot(site._e2)).normalized()
			var tb := Basis(ex, dirv, ex.cross(dirv)).orthonormalized()
			_plate(Vector3(pitch + 0.7, 0.5, pitch + 0.7),
				Transform3D(tb, site._C + dirv * rad), Vector3.ZERO, mat_col, 0.0)

func _data_mat() -> ShaderMaterial:
	if _data_mat_cache != null:
		return _data_mat_cache
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 uv = UV;
	float t = TIME;
	vec2 g = floor(uv * vec2(14.0, 7.0) + vec2(0.0, floor(t * 7.0)));
	float h = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
	float on = step(0.55, fract(h + t * 0.23));
	vec3 base9 = mix(vec3(0.0, 0.05, 0.02), vec3(0.08, 1.0, 0.35), on * h);
	vec3 warm = vec3(1.0, 0.62, 0.1) * step(0.93, h) * on;
	float scan = 0.5 + 0.5 * sin(uv.y * 46.0 - t * 10.0);
	vec3 col = base9 + warm;
	ALBEDO = col * (0.7 + 0.3 * scan);
	EMISSION = col * (1.1 + 0.5 * scan);
}
"""
	_data_mat_cache = ShaderMaterial.new()
	_data_mat_cache.shader = sh
	return _data_mat_cache

func _glass_plate(size: Vector3, xf: Transform3D, off: Vector3) -> void:
	var gl9 := StaticBody3D.new()
	var gmi9 := MeshInstance3D.new()
	var gbm9 := BoxMesh.new()
	gbm9.size = size
	gmi9.mesh = gbm9
	var gmat9 := StandardMaterial3D.new()
	gmat9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat9.albedo_color = Color(1.0, 0.85, 0.5, 0.13)
	gmi9.material_override = gmat9
	gl9.add_child(gmi9)
	var gcs9 := CollisionShape3D.new()
	var gbs9 := BoxShape3D.new()
	gbs9.size = size
	gcs9.shape = gbs9
	gl9.add_child(gcs9)
	site.add_child(gl9)
	gl9.global_transform = xf
	gl9.translate_object_local(off)

## bulkhead collar sealing a tunnel kink: a thick 4-plate donut whose
## hole matches the tube cross-section
func _collar(p: Vector3, da: Vector3, db: Vector3, w: float, h: float) -> void:
	var up9 := (p - site._C).normalized()
	var z9 := (da + db)
	z9 = da if z9.length() < 0.3 else z9.normalized()
	var x9 := up9.cross(z9).normalized()
	var y9 := z9.cross(x9).normalized()
	var xf := Transform3D(Basis(x9, y9, z9).orthonormalized(), p)
	_plate(Vector3(w + 2.6, 0.5, 3.2), xf, Vector3(0, -0.55, 0), MainframeComplex.STEEL, 0.0)
	_plate(Vector3(w + 2.6, 0.5, 3.2), xf, Vector3(0, h + 0.75, 0), MainframeComplex.STEEL, 0.0)
	_plate(Vector3(0.5, h + 2.1, 3.2), xf, Vector3(w * 0.5 + 0.8, h * 0.5 + 0.1, 0), MainframeComplex.STEEL, 0.0)
	_plate(Vector3(0.5, h + 2.1, 3.2), xf, Vector3(-w * 0.5 - 0.8, h * 0.5 + 0.1, 0), MainframeComplex.STEEL, 0.0)

func _sign(txt: String, bas: Basis, pos: Vector3, off: Vector3,
		yaw_deg: float) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = 44
	l.pixel_size = 0.01
	l.modulate = MainframeComplex.AMBER
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.9)
	site.add_child(l)
	l.global_transform = Transform3D(
		bas * Basis(Vector3(0, 1, 0), deg_to_rad(yaw_deg)),
		Transform3D(bas, pos).translated_local(off).origin)

func _ghost(size: Vector3, xf: Transform3D, off: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(size)
	sb.add_child(cs)
	site.add_child(sb)
	sb.global_transform = xf
	sb.translate_object_local(off)

func _plate(size: Vector3, xf: Transform3D, off: Vector3,
		col: Color, emit: float) -> void:
	if site.tunnels._hits_gate(size, xf, off):
		site._gate_skips += 1
		return
	var sb := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Surfaces.box_mesh(size)
	mi.material_override = Surfaces.metal(col) if emit <= 0.3 \
		else _femissive(col, emit)
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(size)
	sb.add_child(cs)
	site.add_child(sb)
	sb.global_transform = xf
	sb.translate_object_local(off)

func _deco_box(size: Vector3, xf: Transform3D, off: Vector3,
		col: Color, emit: float) -> void:
	if site.tunnels._hits_gate(size, xf, off):
		site._gate_skips += 1
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Surfaces.box_mesh(size)
	mi.material_override = Surfaces.metal(col) if emit <= 0.3 \
		else _femissive(col, emit)
	site.add_child(mi)
	mi.global_transform = xf
	mi.translate_object_local(off)
