class_name FacilityTunnels
extends Part
## Vents, hidden tunnels, caches, airlocks and the ways out.

var site: MainframeComplex

var _algates: Array = []   # airlock no-go volumes (AABB), claimed at build
var _cur_run := ""         # which network run is being laid (diagnostics)

class VoidCache extends StaticBody3D:
	var host = null
	var key: String = ""
	var loot: Dictionary = {}
	var line: String = ""
	func use() -> void:
		if host != null:
			host.tunnels._cache_open(self)

func _cache_open(c: VoidCache) -> void:
	if Game.void_loot.has(c.key):
		site._hud_flash("already emptied")
		Sfx.play("denied", -16.0)
		return
	Game.void_loot[c.key] = true
	for id in c.loot:
		if id == "coins":
			Inventory.coins += int(c.loot[id])
		else:
			Inventory.add_res(str(id), int(c.loot[id]))
	Sfx.play("coin", -6.0)
	site._hud_flash(c.line if c.line != "" else "salvage claimed")

func _poi_beacon(pos: Vector3, col: Color, phase: float) -> void:
	var b9 := MeshInstance3D.new()
	var bm9 := SphereMesh.new()
	bm9.radius = 0.3
	bm9.height = 0.6
	b9.mesh = bm9
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = col
	bmat.emission_enabled = true
	bmat.emission = col
	b9.material_override = bmat
	site.add_child(b9)
	b9.global_position = pos
	site._blinks.append({"mat": bmat, "phase": phase})

func _void_pois() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	var rdir := site.kit._pdir(1.3708)   # keep everything off the reactor's back
	# --- four SALVAGE PODS: cracked supply drums the dudes never caught
	var pi9 := 0
	while pi9 < 4:
		var d9 := (site._u0 * rng.randf_range(-1.0, 1.0)
			+ site._e1 * rng.randf_range(-1.0, 1.0)
			+ site._e2 * rng.randf_range(-1.0, 1.0)).normalized()
		if absf(d9.dot(rdir)) > 0.86:
			continue
		var pr := 70.5 + 2.0 * float(pi9 % 2)
		var pb := site.kit._bup(d9)
		var pxf := Transform3D(pb, site._C + d9 * pr)
		var drum := MeshInstance3D.new()
		var dm9 := CylinderMesh.new()
		dm9.top_radius = 1.1
		dm9.bottom_radius = 1.1
		dm9.height = 2.6
		drum.mesh = dm9
		drum.material_override = Surfaces.metal(Color("#3d4456"))
		site.add_child(drum)
		drum.global_transform = pxf
		drum.rotate_object_local(Vector3(0, 0, 1),
			0.5 + 0.4 * float(pi9))
		var crack := MeshInstance3D.new()
		var ckm := BoxMesh.new()
		ckm.size = Vector3(0.12, 2.2, 0.5)
		crack.mesh = ckm
		crack.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.6)
		site.add_child(crack)
		crack.global_transform = pxf.translated_local(Vector3(1.0, 0.2, 0))
		var vc := VoidCache.new()
		vc.host = site
		vc.key = "pod%d" % pi9
		vc.loot = [{"coins": 220}, {"ingot": 6}, {"ultima": 2},
			{"coins": 140, "wire": 4}][pi9]
		vc.line = "salvage pod cracked open"
		var vcs := CollisionShape3D.new()
		var vbs := BoxShape3D.new()
		vbs.size = Vector3(2.4, 2.8, 2.4)
		vcs.shape = vbs
		vc.add_child(vcs)
		site.add_child(vc)
		vc.global_transform = pxf
		_poi_beacon(pxf.origin + d9 * 2.2, MainframeComplex.AMBER, float(pi9) * 0.9)
		site._net_probes.append(pxf.origin)
		pi9 += 1
	# --- four CRUST TAPS at the antenna roots: the veins drip fuel
	for an9 in 4:
		var aang := TAU * float(an9) / 4.0 + 0.5
		var adir := (site._u0 * cos(1.15)
			+ (site._e1 * cos(aang) + site._e2 * sin(aang)) * sin(1.15)).normalized()
		var ar9: float = float(site._b.radius) - 3.4
		var ab9 := site.kit._bup(adir)
		var axf := Transform3D(ab9, site._C + adir * ar9)
		site.kit._plate(Vector3(3.0, 0.4, 3.0), axf, Vector3(0, -1.0, 0), MainframeComplex.STEEL, 0.0)
		var root9 := MeshInstance3D.new()
		var rm9 := CylinderMesh.new()
		rm9.top_radius = 0.7
		rm9.bottom_radius = 0.5
		rm9.height = 2.6
		root9.mesh = rm9
		root9.material_override = Surfaces.metal(Color("#31384a"))
		site.add_child(root9)
		root9.global_transform = axf.translated_local(Vector3(0, 0.6, 0))
		var vein := MeshInstance3D.new()
		var vm9 := SphereMesh.new()
		vm9.radius = 0.4
		vm9.height = 0.8
		vein.mesh = vm9
		vein.material_override = site.kit._femissive(Color("#7dff5a"), 2.2)
		site.add_child(vein)
		vein.global_transform = axf.translated_local(Vector3(0.9, 0.1, 0))
		var tap := VoidCache.new()
		tap.host = site
		tap.key = "tap%d" % an9
		tap.loot = {"uranium": 2, "wire": 2}
		tap.line = "crust tap bled dry -- uranium and wire"
		var tcs := CollisionShape3D.new()
		var tbs := BoxShape3D.new()
		tbs.size = Vector3(2.2, 2.2, 2.2)
		tcs.shape = tbs
		tap.add_child(tcs)
		site.add_child(tap)
		tap.global_transform = axf
		_poi_beacon(axf.origin - adir * 2.0, Color("#7dff5a"),
			float(an9) * 1.3)
	# --- the DERELICT FREIGHTER: a dead hauler adrift since the dudes
	# went up. Walk its hold, take what is left.
	var fd := (site._u0 * -0.3 + site._e1 * 0.75 - site._e2 * 0.6).normalized()
	if absf(fd.dot(rdir)) < 0.86:
		var fxf := Transform3D(site.kit._bup(fd), site._C + fd * 72.0)
		site.kit._plate(Vector3(4.0, 3.2, 9.0), fxf, Vector3(0, 4.6, 0), Color("#2c3242"), 0.0)
		site.kit._plate(Vector3(3.4, 0.4, 8.4), fxf, Vector3(0, -0.2, 0), Color("#2c3242"), 0.0)
		site.kit._plate(Vector3(0.4, 2.8, 8.4), fxf, Vector3(1.7, 1.4, 0), Color("#2c3242"), 0.0)
		site.kit._plate(Vector3(0.4, 2.8, 8.4), fxf, Vector3(-1.7, 1.4, 0), Color("#2c3242"), 0.0)
		site.kit._plate(Vector3(3.4, 2.8, 0.4), fxf, Vector3(0, 1.4, 4.2), Color("#2c3242"), 0.0)
		var eng := MeshInstance3D.new()
		var em9 := CylinderMesh.new()
		em9.top_radius = 1.2
		em9.bottom_radius = 0.8
		em9.height = 1.8
		eng.mesh = em9
		eng.material_override = Surfaces.metal(Color("#1c2026"))
		site.add_child(eng)
		eng.global_transform = fxf.translated_local(Vector3(0, 1.4, -5.1))
		eng.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
		for cx9 in [[-0.9, -2.0, 1], [0.8, 0.4, 2], [-0.6, 2.2, 1]]:
			for lv9 in int(cx9[2]):
				site.kit._plate(Vector3(1.3, 1.3, 1.3), fxf,
					Vector3(float(cx9[0]), 0.65 + 1.32 * float(lv9),
					float(cx9[1])), Color("#242a32"), 0.0)
		var fvc := VoidCache.new()
		fvc.host = site
		fvc.key = "freighter"
		fvc.loot = {"coins": 400, "irid": 4, "ultima": 3}
		fvc.line = "the hauler's manifest closes at last"
		var fcs := CollisionShape3D.new()
		var fbs := BoxShape3D.new()
		fbs.size = Vector3(1.5, 1.5, 1.5)
		fcs.shape = fbs
		fvc.add_child(fcs)
		site.add_child(fvc)
		fvc.global_transform = fxf.translated_local(Vector3(0.8, 0.7, 0.4))
		site.kit._sign("HAULER 7 // 400 YEARS ADRIFT", site.kit._bup(fd),
			fxf.origin + fd * 5.4, Vector3.ZERO, 0.0)
		_poi_beacon(fxf.origin + fd * 6.2, Color("#ff6a6a"), 0.4)
		site._net_probes.append(fxf.translated_local(Vector3(0, 0.5, 0)).origin)
	# --- the VOID SHRINE: a floating tetrahedron that remembers
	var sd := (-site._u0 * 0.55 - site._e1 * 0.5 + site._e2 * 0.68).normalized()
	var sxf := Transform3D(site.kit._bup(sd), site._C + sd * 71.0)
	site.kit._plate(Vector3(2.6, 0.4, 2.6), sxf, Vector3(0, -0.2, 0), Color("#12161c"), 0.0)
	var st9 := MeshInstance3D.new()
	st9.mesh = MainframeComplex._tetra_mesh(0.6)
	st9.material_override = site.kit._femissive(Color("#ffd23f"), 2.0)
	site.add_child(st9)
	st9.global_transform = sxf.translated_local(Vector3(0, 1.6, 0))
	site._spins.append({"node": st9, "rate": 0.5})
	var shr := VoidCache.new()
	shr.host = site
	shr.key = "voidshrine"
	shr.loot = {"ultima": 1}
	shr.line = "the shrine hums: FEED THE STONE ON HAROLD"
	var scs9 := CollisionShape3D.new()
	var sbs9 := BoxShape3D.new()
	sbs9.size = Vector3(2.0, 2.6, 2.0)
	scs9.shape = sbs9
	shr.add_child(scs9)
	site.add_child(shr)
	shr.global_transform = sxf
	_poi_beacon(sxf.origin + sd * 2.4, Color("#ffd23f"), 1.7)
	site._net_probes.append(sxf.origin)

## ==================== THE SECRET NETWORKS ====================
## Built LAST, through space nothing else occupies. Vents: steel crawl
## tunnels linking room wall-grilles, dipping under the floors. Data
## tunnels: big data-rain corridors between junction hubs deep in the
## hollow planet, entered through four hidden breaches, with ESCAPE
## checkpoints and the noodle bowl at the very bottom.

## a GREAT-CIRCLE tunnel between two world points. Chained pitched
## segments sealed by overlap; dip sinks the middle below both ends.
## kind 0 = steel vent, 1 = data tunnel. Returns the mid transform.
func _gc_tunnel(pa: Vector3, pb: Vector3, w: float, h: float,
		kind: int, dip: float = 0.0) -> Transform3D:
	var r1 := (pa - site._C).length()
	var r2c := (pb - site._C).length()
	var d1 := (pa - site._C).normalized()
	var d2 := (pb - site._C).normalized()
	var ang := d1.angle_to(d2)
	var nx := d1.cross(d2).normalized()
	var arclen: float = maxf(ang * (r1 + r2c) * 0.5, 1.0)
	var steps := maxi(2, int(ceil(arclen / 3.9)))
	var slen := arclen / float(steps)
	var mid := Transform3D()
	for i in steps:
		var t := (float(i) + 0.5) / float(steps)
		var rt := lerpf(r1, r2c, t) - dip * sin(PI * t)
		var ta: float = maxf(t - 0.5 / float(steps), 0.0)
		var tb: float = minf(t + 0.5 / float(steps), 1.0)
		var dr := (lerpf(r1, r2c, tb) - dip * sin(PI * tb)) \
			- (lerpf(r1, r2c, ta) - dip * sin(PI * ta))
		var pitch := atan2(dr, slen * (tb - ta) * float(steps))
		var dirt := d1.rotated(nx, ang * t)
		var bb := Basis(nx, dirt, nx.cross(dirt)).orthonormalized()
		var xf := Transform3D(bb * Basis(Vector3(1, 0, 0), -pitch),
			site._C + dirt * rt)
		if i == steps / 2:
			mid = xf
		var wallm := site.kit._data_mat() if kind == 1 else null
		if kind == 3:
			# CORE VIEW ring: the floor is GLASS -- the core glows below
			site.kit._glass_plate(Vector3(w + 0.8, 0.4, slen + 1.0), xf, Vector3(0, -0.2, 0))
		else:
			site.kit._plate(Vector3(w + 0.8, 0.4, slen + 1.0), xf, Vector3(0, -0.2, 0),
				MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(w + 0.8, 0.4, slen + 1.0), xf, Vector3(0, h + 0.2, 0),
			MainframeComplex.DARK, 0.0)
		for ws9 in [1.0, -1.0]:
			if kind == 1:
				site.kit._plate_m(Vector3(0.4, h + 0.9, slen + 1.0), xf,
					Vector3(ws9 * (w * 0.5 + 0.2), h * 0.5, 0), wallm)
			else:
				site.kit._plate(Vector3(0.4, h + 0.9, slen + 1.0), xf,
					Vector3(ws9 * (w * 0.5 + 0.2), h * 0.5, 0), MainframeComplex.STEEL, 0.0)
		if kind == 0 and i % 3 == 1:
			site.kit._deco_box(Vector3(0.05, 0.1, slen + 1.0), xf,
				Vector3(w * 0.5 + 0.05, 0.6, 0), Color("#66ff99"), 1.1)
		if kind == 1 and i % 4 == 2:
			site.kit._deco_box(Vector3(w + 0.6, 0.06, 0.5), xf,
				Vector3(0, h - 0.1, 0), Color("#66ff99"), 1.6)
	return mid

## a spinning fan filling a vent tunnel at the given frame
func _vent_fan(xf: Transform3D, rad9: float) -> void:
	var fring9 := MeshInstance3D.new()
	var frm9 := TorusMesh.new()
	frm9.inner_radius = rad9 - 0.08
	frm9.outer_radius = rad9 + 0.06
	fring9.mesh = frm9
	fring9.material_override = Surfaces.metal(MainframeComplex.STEEL)
	site.add_child(fring9)
	fring9.global_transform = xf.translated_local(Vector3(0, 1.1, 0))
	fring9.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	var hub := Node3D.new()
	site.add_child(hub)
	hub.global_transform = xf.translated_local(Vector3(0, 1.1, 0))
	hub.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	for vbl in 4:
		var vblade := MeshInstance3D.new()
		var vbm := BoxMesh.new()
		vbm.size = Vector3(rad9 * 0.82, 0.05, 0.16)
		vblade.mesh = vbm
		vblade.rotation_degrees = Vector3(0, 90.0 * float(vbl), 0)
		vblade.translate_object_local(Vector3(rad9 * 0.5, 0, 0))
		vblade.material_override = Surfaces.metal(Color("#4a5266"))
		hub.add_child(vblade)
	site._spins.append({"node": hub, "rate": 5.5})

## a junction hub: box room deep in the void. doors = 4 bools (+X -X
## +Z -Z of _bup(dir)). Returns the four face endpoints (tucked inside).
func _hub(dir: Vector3, r: float, doors: Array) -> Array:
	var bb := site.kit._bup(dir)
	var xf0 := Transform3D(bb, site._C + dir * r)
	site.kit._plate(Vector3(8.6, 0.5, 8.6), xf0, Vector3(0, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate_m(Vector3(8.6, 0.5, 8.6), xf0, Vector3(0, 3.85, 0), site.kit._data_mat())
	var norms: Array = [Vector3(1, 0, 0), Vector3(-1, 0, 0),
		Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var pts: Array = []
	for f in 4:
		var nl: Vector3 = norms[f]
		var side := Vector3(0, 0, 1) if absf(nl.x) > 0.5 else Vector3(1, 0, 0)
		var woff: Vector3 = nl * 4.1 + Vector3(0, 1.8, 0)
		if doors[f]:
			site.kit._plate_m(Vector3(0.5, 4.6, 2.7) if absf(nl.x) > 0.5
				else Vector3(2.7, 4.6, 0.5), xf0, woff + side * 2.75, site.kit._data_mat())
			site.kit._plate_m(Vector3(0.5, 4.6, 2.7) if absf(nl.x) > 0.5
				else Vector3(2.7, 4.6, 0.5), xf0, woff - side * 2.75, site.kit._data_mat())
			site.kit._plate_m(Vector3(0.5, 1.2, 2.8) if absf(nl.x) > 0.5
				else Vector3(2.8, 1.2, 0.5), xf0, woff + Vector3(0, 1.7, 0),
				site.kit._data_mat())
		else:
			site.kit._plate_m(Vector3(0.5, 4.6, 8.6) if absf(nl.x) > 0.5
				else Vector3(8.6, 4.6, 0.5), xf0, woff, site.kit._data_mat())
		pts.append(xf0.translated_local(nl * 2.6).origin)
	var jl := MeshInstance3D.new()
	var jlm := CylinderMesh.new()
	jlm.top_radius = 0.7
	jlm.bottom_radius = 0.7
	jlm.height = 0.08
	jl.mesh = jlm
	jl.material_override = site.kit._femissive(Color("#66ff99"), 1.9)
	site.add_child(jl)
	jl.global_transform = xf0.translated_local(Vector3(0, 3.5, 0))
	site.comms._chatter(xf0.translated_local(Vector3(0, 1.2, 0)).origin,
		220 + int(r), -9.0)
	site._net_probes.append(xf0.origin)
	return pts

## a CHECKPOINT: dead-end room off a hub with an ESCAPE gate
func _checkpoint(from_pt: Vector3, away: Vector3, idx: int) -> void:
	var dirc := ((from_pt - site._C) + away * 10.0).normalized()
	var rc := (from_pt - site._C).length() - 1.0
	var bb := site.kit._bup(dirc)
	var xf0 := Transform3D(bb, site._C + dirc * rc)
	# door faces back toward the hub
	var back := (from_pt - xf0.origin).normalized()
	var norms: Array = [Vector3(1, 0, 0), Vector3(-1, 0, 0),
		Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var bestf := 0
	var bestd := -2.0
	for f in 4:
		var wd := (bb * (norms[f] as Vector3)).dot(back)
		if wd > bestd:
			bestd = wd
			bestf = f
	site.kit._plate(Vector3(5.6, 0.5, 5.6), xf0, Vector3(0, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(5.6, 0.5, 5.6), xf0, Vector3(0, 3.15, 0), MainframeComplex.DARK, 0.0)
	for f in 4:
		var nl: Vector3 = norms[f]
		var side := Vector3(0, 0, 1) if absf(nl.x) > 0.5 else Vector3(1, 0, 0)
		var woff: Vector3 = nl * 2.6 + Vector3(0, 1.45, 0)
		if f == bestf:
			site.kit._plate(Vector3(0.5, 3.9, 1.6) if absf(nl.x) > 0.5
				else Vector3(1.6, 3.9, 0.5), xf0, woff + side * 2.0, MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 3.9, 1.6) if absf(nl.x) > 0.5
				else Vector3(1.6, 3.9, 0.5), xf0, woff - side * 2.0, MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 1.1, 2.6) if absf(nl.x) > 0.5
				else Vector3(2.6, 1.1, 0.5), xf0, woff + Vector3(0, 1.4, 0),
				MainframeComplex.STEEL, 0.0)
		else:
			site.kit._plate(Vector3(0.5, 3.9, 5.6) if absf(nl.x) > 0.5
				else Vector3(5.6, 3.9, 0.5), xf0, woff, MainframeComplex.STEEL, 0.0)
	_escape_gate(xf0, Vector3(0, 1.3, 0))
	var cl := MeshInstance3D.new()
	var clm2 := CylinderMesh.new()
	clm2.top_radius = 0.5
	clm2.bottom_radius = 0.5
	clm2.height = 0.08
	cl.mesh = clm2
	cl.material_override = site.kit._femissive(Color("#ff8a2a"), 1.8)
	site.add_child(cl)
	cl.global_transform = xf0.translated_local(Vector3(0, 2.8, 0))
	# the connecting stub
	_gc_tunnel(from_pt, xf0.translated_local(
		(norms[bestf] as Vector3) * 2.2).origin, 2.6, 2.9, 1)
	site._net_probes.append(xf0.origin)

## a vent's approach: a STRAIGHT stub in the grille's own frame (so the
## tunnel mouth sits square on the wall vent, never tilted into the
## room), then the dive point down to the cruise band
func _vent_stub(A: Dictionary) -> Vector3:
	var p1: Vector3 = A["p"]
	var b9: Basis = A["b"]
	var ln := 4.2
	var xf := Transform3D(b9, p1 + (b9 * Vector3(0, 0, 1)) * (ln * 0.5))
	site.kit._plate(Vector3(3.4, 0.4, ln + 0.9), xf, Vector3(0, -0.2, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(3.4, 0.4, ln + 0.9), xf, Vector3(0, 2.8, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 3.3, ln + 0.9), xf, Vector3(1.5, 1.3, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 3.3, ln + 0.9), xf, Vector3(-1.5, 1.3, 0), MainframeComplex.STEEL, 0.0)
	site.kit._deco_box(Vector3(0.05, 0.1, ln), xf, Vector3(1.28, 0.6, 0),
		Color("#66ff99"), 1.1)
	# EVERY vent door gets its fan: ring + four blades turning in the
	# throat of the stub, same rig as the atrium duct's
	var fring := MeshInstance3D.new()
	var frm9 := TorusMesh.new()
	frm9.inner_radius = 0.95
	frm9.outer_radius = 1.08
	fring.mesh = frm9
	fring.material_override = Surfaces.metal(MainframeComplex.STEEL)
	site.add_child(fring)
	fring.global_transform = xf
	fring.translate_object_local(Vector3(0, 1.3, 0))
	fring.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	var fhub := Node3D.new()
	site.add_child(fhub)
	fhub.global_transform = xf
	fhub.translate_object_local(Vector3(0, 1.3, 0))
	fhub.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
	for fbl in 4:
		var fblade := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(0.9, 0.05, 0.24)
		fblade.mesh = fbm
		fblade.rotation_degrees = Vector3(0, 90.0 * float(fbl), 0)
		fblade.position = Vector3.ZERO
		fblade.translate_object_local(Vector3(0.55, 0, 0))
		fblade.material_override = Surfaces.metal(Color("#2a3038"))
		fhub.add_child(fblade)
	site._spins.append({"node": fhub, "rate": 4.0})
	return p1 + (b9 * Vector3(0, 0, 1)) * ln

func _vent_legs(A: Dictionary, band: float) -> Array:
	var p2 := _vent_stub(A)
	var o: Vector3 = A["o"]
	var d3 := ((p2 - site._C) + o * 7.5).normalized()
	var p3 := site._C + d3 * band
	return [p2, p3]

## one whole vent: grille stub -> steep dive -> deep cruise -> rise
func _vent_run(A: Dictionary, B: Dictionary, band: float, fan: bool) -> void:
	var la := _vent_legs(A, band)
	var lb := _vent_legs(B, band)
	for lg9 in [[A, la], [B, lb]]:
		var lg: Array = lg9[1]
		var stub_dir: Vector3 = ((lg9[0] as Dictionary)["b"] as Basis) \
			* Vector3(0, 0, 1)
		_gc_tunnel(lg[0], lg[1], 2.6, 2.6, 0)
		site.kit._collar(lg[0], stub_dir,
			((lg[1] as Vector3) - (lg[0] as Vector3)).normalized(), 2.7, 2.8)
	var mid := _gc_tunnel(la[1], lb[1], 2.6, 2.6, 0)
	site.kit._collar(la[1], ((la[1] as Vector3) - (la[0] as Vector3)).normalized(),
		((lb[1] as Vector3) - (la[1] as Vector3)).normalized(), 2.6, 2.6)
	site.kit._collar(lb[1], ((lb[1] as Vector3) - (lb[0] as Vector3)).normalized(),
		((la[1] as Vector3) - (lb[1] as Vector3)).normalized(), 2.6, 2.6)
	if fan:
		_vent_fan(mid, 1.25)
	site._net_probes.append(mid.origin + mid.basis.y * 0.1)

class Stash extends StaticBody3D:
	var host = null
	var key: String = ""          # "" = per-session (resets every boot)
	var loot: Dictionary = {}
	var line: String = ""
	var _used := false
	func use() -> void:
		if host != null:
			host.tunnels._stash_open(self)

func _stash_open(c: Stash) -> void:
	if (c.key != "" and Game.void_loot.has(c.key)) or c._used:
		site._hud_flash("empty")
		Sfx.play("denied", -16.0)
		return
	c._used = true
	if c.key != "":
		Game.void_loot[c.key] = true
	for id in c.loot:
		if id == "coins":
			Inventory.coins += int(c.loot[id])
		else:
			Inventory.add_res(str(id), int(c.loot[id]))
	Sfx.play("coin", -6.0)
	site._hud_flash(c.line if c.line != "" else "claimed")

## a lootable box: glowing seam so it reads as OPENABLE
func _stash(xf: Transform3D, off: Vector3, key: String, loot: Dictionary,
		line: String, col: Color = Color("#ffd166")) -> void:
	var st9 := Stash.new()
	st9.host = site
	st9.key = key
	st9.loot = loot
	st9.line = line
	var bmi := MeshInstance3D.new()
	bmi.mesh = Surfaces.box_mesh(Vector3(1.1, 0.9, 0.8))
	bmi.material_override = Surfaces.metal(Color("#2c3242"))
	st9.add_child(bmi)
	var seam := MeshInstance3D.new()
	seam.mesh = Surfaces.box_mesh(Vector3(1.14, 0.08, 0.84))
	seam.material_override = site.kit._femissive(col, 1.8)
	seam.position = Vector3(0, 0.2, 0)
	st9.add_child(seam)
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(Vector3(1.2, 1.0, 0.9))
	st9.add_child(cs)
	site.add_child(st9)
	st9.global_transform = xf
	st9.translate_object_local(off)

## every room earns its keep
func _stashes() -> void:
	var f0 := func(a: float, lat: float, h: float) -> Transform3D:
		return Transform3D(site.kit._sbas(a, lat / site._rF), site._C + site.kit._sdir(a, lat / site._rF) * (site._rF + h))
	# deck side rooms
	_stash(f0.call(site._a0 + site._step * 11.0, -9.6 * 1.0, 0.45), Vector3(2.6, 0, 3.4),
		"cargo_stash", {"coins": 260, "ingot": 5}, "a crate nobody inventoried")
	_stash(f0.call(site._a0 + site._step * 3.0, -18.9, 0.45), Vector3(0, 0, 3.6),
		"lab_stash", {"ultima": 1, "prism": 2}, "sample case: contents remember")
	# ring A rooms
	var r0 := func(fam: int, ac: float, sd: float) -> Transform3D:
		return Transform3D(site.kit._abas9(fam, ac), site._C + site.kit._aup9(fam, ac) * (site._rF + 0.45))
	_stash(r0.call(0, 1.75, 1.0), Vector3(8.3, 0, -3.6),
		"tape_stash", {"coins": 180}, "one reel was still readable")
	_stash(r0.call(0, 2.02, -1.0), Vector3(-8.3, 0, 0), "",
		{"noodle": 3}, "noodle harvest -- the farm regrows")
	_stash(r0.call(0, 4.35, -1.0), Vector3(-8.3, 0, -3.4),
		"storage_stash", {"wire": 8, "coal": 6}, "spare spool and fuel")
	_stash(r0.call(0, 4.75, 1.0), Vector3(8.3, 0, 3.6),
		"workshop_stash", {"ingot": 4, "wire": 4}, "the toolbox forgives")
	# ring B rooms
	_stash(r0.call(1, 0.75, -1.0), Vector3(-8.3, 0, -3.6), "",
		{"cooked_meat": 3}, "medbay rations -- restocked daily")
	_stash(r0.call(1, 1.5, 1.0), Vector3(8.3, 0, -3.6),
		"gym_stash", {"coins": 120}, "locker room coins. do not ask")
	_stash(r0.call(1, 2.3, -1.0), Vector3(-8.3, 0, 0),
		"archive_stash", {"coins": 200}, "a first edition, sold to nobody")
	_stash(r0.call(1, 4.0, 1.0), Vector3(8.3, 0, -3.4), "",
		{"noodle": 2}, "the pot never quite empties")
	# big rooms + below
	_stash(Transform3D(site.kit._fr(3.775), site._C + site.kit._pdir(3.775) * (site._rF + 0.45)),
		Vector3(7.0, 0, 6.0), "srv2_stash", {"wire": 10, "irid": 2},
		"maintenance box behind the racks")
	_stash(Transform3D(site.kit._fr(2.685), site._C + site.kit._pdir(2.685) * (site._rF + 0.45)),
		Vector3(5.5, 0, -9.0), "ai_stash", {"ultima": 2},
		"the A.I. kept these safe. for you, apparently")
	var vb9 := site.kit._bup(site.kit._sdir(-0.35, 0.0))
	_stash(Transform3D(vb9, site._C + site.kit._sdir(-0.35, 0.0) * 52.45),
		Vector3(-4.6, 0, -4.6), "vault_stash", {"ultima": 3},
		"vault dividend")
	_stash(Transform3D(site.kit._fr(0.6), site._C + site.kit._pdir(0.6) * (MainframeComplex.R_LOW + 0.45)),
		Vector3(-7.9, 0, 3.4), "pump_stash", {"irid": 3},
		"pump spares, iridium grade")
	_stash(Transform3D(site.kit._fr(5.3), site._C + site.kit._pdir(5.3) * (MainframeComplex.R_LOW + 0.45)),
		Vector3(7.9, 0, -3.4), "sump_stash", {"coins": 320},
		"dredged from the sump. still sticky")
	# comms + booth
	var gam2 := 22.05 / site._rF
	var cb9 := site.kit._fr(1.3708).rotated((site.kit._fr(1.3708) * Vector3(0, 0, 1)).normalized(), -gam2)
	var cup9 := (cb9 * Vector3(0, 1, 0)).normalized()
	_stash(Transform3D(cb9, site._C + cup9 * (site._rF + 0.45)), Vector3(-4.0, 0, 4.0),
		"comms_stash", {"wire": 5}, "spare tuner parts")

## An AIRLOCK: a sliding door between the facility and the hollow void
## of the planet. F opens it from EITHER side; it slides, waits, and
## seals itself again. The outside face burns bright so a dude lost in
## the dark of the hollow can find the way back in.
class Airlock extends StaticBody3D:
	var _open := false
	var _busy := false
	func use() -> void:
		if _busy:
			return
		_busy = true
		_open = not _open
		Sfx.play("click", -10.0)
		var tw := create_tween()
		tw.tween_property(self, "position:x", 2.35 if _open else 0.0, 1.1) \
			.set_trans(Tween.TRANS_SINE)
		await tw.finished
		_busy = false
		if _open:
			# airlocks SEAL THEMSELVES. always. quickly.
			await get_tree().create_timer(3.0).timeout
			if _open and not _busy:
				use()

func _airlock(xf: Transform3D) -> void:
	var root := Node3D.new()
	site.add_child(root)
	root.global_transform = xf
	var mk := func(size: Vector3, pos: Vector3, col: Color, emit: float) -> void:
		var sb := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = Surfaces.metal(col) if emit <= 0.3 \
			else site.kit._femissive(col, emit)
		sb.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		root.add_child(sb)
		sb.position = pos
	# frame posts + header, glowing hard on the OUTSIDE (+Z) edge
	mk.call(Vector3(0.4, 3.2, 0.7), Vector3(-1.3, 1.4, 0), MainframeComplex.STEEL, 0.0)
	mk.call(Vector3(0.4, 3.2, 0.7), Vector3(1.3, 1.4, 0), MainframeComplex.STEEL, 0.0)
	mk.call(Vector3(3.0, 0.4, 0.7), Vector3(0, 3.0, 0), MainframeComplex.STEEL, 0.0)
	for gspec in [[Vector3(0.12, 3.3, 0.12), Vector3(-1.35, 1.4, 0.4)],
			[Vector3(0.12, 3.3, 0.12), Vector3(1.35, 1.4, 0.4)],
			[Vector3(2.9, 0.12, 0.12), Vector3(0, 3.12, 0.4)]]:
		var gd := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = gspec[0]
		gd.mesh = gb
		gd.material_override = site.kit._femissive(Color("#7df9ff"), 2.6)
		root.add_child(gd)
		gd.position = gspec[1]
	# the beacon over the outside face -- visible across the hollow
	var bcn := MeshInstance3D.new()
	var bcm := SphereMesh.new()
	bcm.radius = 0.22
	bcm.height = 0.44
	bcn.mesh = bcm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color("#7df9ff")
	bmat.emission_enabled = true
	bmat.emission = Color("#7df9ff")
	bcn.material_override = bmat
	root.add_child(bcn)
	bcn.position = Vector3(0, 3.55, 0.45)
	site._blinks.append({"mat": bmat, "phase": randf() * TAU})
	for als9 in [[Vector3(0, 4.1, 0.45), 0.0],
			[Vector3(0, 4.1, -0.45), 180.0]]:
		var alb := Label3D.new()
		alb.text = "AIRLOCK\nJETPACK REQUIRED"
		alb.font_size = 24
		alb.pixel_size = 0.007
		alb.modulate = Color("#7df9ff")
		alb.outline_size = 8
		alb.outline_modulate = Color(0, 0, 0, 0.9)
		alb.rotation_degrees = Vector3(0, float(als9[1]), 0)
		root.add_child(alb)
		alb.position = als9[0] as Vector3
	# claim door + runway as NO-GO for everything built after us --
	# stored as an ORIENTED box (AABB slop on these tilted frames was
	# flagging tubes passing harmlessly underneath)
	_algates.append({"inv": xf.affine_inverse(),
		"lo": Vector3(-1.7, 0.05, -0.6), "hi": Vector3(1.7, 3.0, 8.3)})
	# outside landing RUNWAY with GLOWING guard rails down both sides --
	# the far end stays open: that is the jump
	mk.call(Vector3(3.4, 0.4, 7.5), Vector3(0, -0.2, 4.05), MainframeComplex.STEEL, 0.0)
	# floor glow: a bright center line + edge strips down the whole
	# runway -- spot it from across the hollow by its lit deck alone
	for fg9 in [[Vector3(0.22, 0.05, 7.4), Vector3(0, 0.03, 4.05)],
			[Vector3(0.1, 0.05, 7.4), Vector3(1.45, 0.03, 4.05)],
			[Vector3(0.1, 0.05, 7.4), Vector3(-1.45, 0.03, 4.05)]]:
		var fgm := MeshInstance3D.new()
		var fgb := BoxMesh.new()
		fgb.size = fg9[0]
		fgm.mesh = fgb
		fgm.material_override = site.kit._femissive(Color("#7df9ff"), 2.6)
		root.add_child(fgm)
		fgm.position = fg9[1]
	for rs9 in [-1.0, 1.0]:
		mk.call(Vector3(0.12, 1.1, 7.5), Vector3(rs9 * 1.64, 0.55, 4.05),
			MainframeComplex.STEEL, 0.0)
		for rg9 in [[Vector3(0.14, 0.1, 7.5), Vector3(rs9 * 1.64, 1.12, 4.05)],
				[Vector3(0.14, 0.08, 7.5), Vector3(rs9 * 1.64, 0.55, 4.05)]]:
			var rgm9 := MeshInstance3D.new()
			var rgb9 := BoxMesh.new()
			rgb9.size = rg9[0]
			rgm9.mesh = rgb9
			rgm9.material_override = site.kit._femissive(
				Color("#7df9ff"), 2.4)
			root.add_child(rgm9)
			rgm9.position = rg9[1]
	# THE DOOR: slides right into the wall pocket. F from either side.
	var door := Airlock.new()
	var dmi := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(2.25, 2.85, 0.3)
	dmi.mesh = dbm
	dmi.material_override = site.kit._femissive(Color("#31384a"), 0.5)
	door.add_child(dmi)
	var dstripe := MeshInstance3D.new()
	var dsm := BoxMesh.new()
	dsm.size = Vector3(1.7, 0.14, 0.34)
	dstripe.mesh = dsm
	dstripe.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.8)
	door.add_child(dstripe)
	dstripe.position = Vector3(0, 0.6, 0)
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = dbm.size
	dcs.shape = dbs
	door.add_child(dcs)
	root.add_child(door)
	door.position = Vector3(0, 1.4, 0)

class SurfBtn extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.tunnels._surf_bail()

func _surf_bail() -> void:
	var pl = get_tree().get_first_node_in_group("player")
	if pl != null:
		pl.respawn_at(site._lobby_land + (site._lobby_land - site._C).normalized() * 0.4,
			(site._lobby_land - site._C).normalized())
		Sfx.play("warp", -10.0)

## a BAIL button beside a tunnel entrance: F sends you to the lobby
func _surface_btn(pt: Vector3) -> void:
	var up9 := (pt - site._C).normalized()
	var bb := site.kit._bup(up9)
	var btn := SurfBtn.new()
	btn.host = site
	var bmi := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.34, 0.34, 0.18)
	bmi.mesh = bbm
	bmi.material_override = site.kit._femissive(Color("#66ff99"), 1.9)
	btn.add_child(bmi)
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(0.4, 0.4, 0.3)
	bcs.shape = bbs
	btn.add_child(bcs)
	site.add_child(btn)
	btn.global_transform = Transform3D(bb, pt + up9 * 1.5)
	var bl := Label3D.new()
	bl.text = "LOBBY [F]"
	bl.font_size = 18
	bl.pixel_size = 0.005
	bl.modulate = Color("#66ff99")
	bl.outline_size = 8
	bl.outline_modulate = Color(0, 0, 0, 0.9)
	bl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	site.add_child(bl)
	bl.global_position = pt + up9 * 2.1

func _escape_gate(xf: Transform3D, off: Vector3) -> void:
	var ep := Gate.new().configure({
		"target": site._lobby_land, "zone": "",
		"label": "EXIT", "color": Color("#ff8a2a"), "cube": true})
	site.add_child(ep)
	ep.global_transform = xf
	ep.translate_object_local(off)

func _hits_gate(size: Vector3, xf: Transform3D, off: Vector3) -> bool:
	if not site._nogo_on or _algates.is_empty():
		return false
	var bx := xf.translated_local(off)
	var c9 := bx.origin
	for gi9 in _algates.size():
		var g9: Dictionary = _algates[gi9]
		var inv: Transform3D = g9["inv"]
		var lo: Vector3 = (g9["lo"] as Vector3) - Vector3(0.3, 0.3, 0.3)
		var hi: Vector3 = (g9["hi"] as Vector3) + Vector3(0.3, 0.3, 0.3)
		var inside := false
		for sx9 in [-0.5, 0.0, 0.5]:
			for sy9 in [-0.5, 0.0, 0.5]:
				for sz9 in [-0.5, 0.0, 0.5]:
					var w9 := bx * Vector3(size.x * float(sx9),
						size.y * float(sy9), size.z * float(sz9))
					var l9 := inv * w9
					if l9.x > lo.x and l9.x < hi.x and l9.y > lo.y \
							and l9.y < hi.y and l9.z > lo.z and l9.z < hi.z:
						inside = true
		if inside:
			if OS.get_environment("CTD_TEST") != "":
				print("MFTEST gate hit: lock ", gi9, " run=", _cur_run,
					" r=%.1f" % (c9 - site._C).length())
			return true
	return false

func _networks() -> void:
	# nothing in the late web may cross an airlock's claimed volume
	site._nogo_on = true
	# ---- THE VENTS v2: grille stub -> steep dive -> cruise in one of
	# three radius bands (58 / 54.5 / 51.5) so no vent ever crosses
	# another, with bulkhead collars sealing every kink ----
	var vpairs: Array = [
		["medbay", 1, "gym", 0, 51.5, true],
		["gym", 1, "archive", 0, 58.8, false],
		["archive", 1, "tape", 1, 58.8, false],
		["tape", 0, "farm", 0, 58.8, true],
		["workshop", 1, "storage", 0, 58.8, false],
		["kitchen", 1, "trophy", 0, 58.8, false],
		["workshop", 0, "kitchen", 0, 58.8, true],
	]
	for vp9 in vpairs:
		_cur_run = str(vp9[0]) + "->" + str(vp9[2])
		_vent_run((site._vp[vp9[0]] as Array)[int(vp9[1])],
			(site._vp[vp9[2]] as Array)[int(vp9[3])], float(vp9[4]), bool(vp9[5]))
	# the old duct->medbay run is DEAD: its dive legs ran straight
	# through the lobby airlock's runway. The atrium duct goes back to
	# being a capped dead-end crawl (fan and all).
	site.kit._plate(Vector3(2.6, 3.4, 0.4), Transform3D(site._duct_bas, site._duct_end),
		Vector3(0, 1.3, 0.4), MainframeComplex.STEEL, 0.0)
	_cur_run = "tunnels"
	# ---- THE COMPUTER TUNNELS: six hub junction boxes deep in the
	# hollow (all below radius 49 -- verified clear of every room and
	# every vent), wired as a branching web. The ONLY ways down are the
	# four hidden ELEVATORS behind the breaches. ----
	var hubs: Array = [
		[site.kit._sdir(0.75, 0.45), 45.5],
		[site.kit._sdir(1.9, -0.7), 43.5],
		[site.kit._sdir(2.9, 0.9), 45.0],
		[(site.kit._pdx(4.6) + site._e1 * 0.5).normalized(), 41.0],
		[(site.kit._pdx(1.6) + site._e1 * -0.75).normalized(), 42.0],
		[(-site._u0 + site._e1 * 0.4 + site._e2 * -0.5).normalized(), 40.5],
	]
	var edges: Array = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [0, 2]]
	var used: Array = []
	var doorf: Array = []
	for i9 in hubs.size():
		used.append([false, false, false, false])
		doorf.append([false, false, false, false])
	var face_pick := func(hi: int, toward: Vector3) -> int:
		var hd: Vector3 = (hubs[hi] as Array)[0]
		var hb9 := site.kit._bup(hd)
		var v := (toward - site._C).normalized()
		v = (v - hd * hd.dot(v)).normalized()
		var norms: Array = [Vector3(1, 0, 0), Vector3(-1, 0, 0),
			Vector3(0, 0, 1), Vector3(0, 0, -1)]
		var bi := -1
		var bd := -2.0
		for f in 4:
			if (used[hi] as Array)[f]:
				continue
			var d9 := (hb9 * (norms[f] as Vector3)).dot(v)
			if d9 > bd:
				bd = d9
				bi = f
		(used[hi] as Array)[bi] = true
		(doorf[hi] as Array)[bi] = true
		return bi
	var plan: Array = []
	for e9 in edges:
		var ha: int = e9[0]
		var hbb: int = e9[1]
		var pa9: Vector3 = site._C + ((hubs[ha] as Array)[0] as Vector3) \
			* float((hubs[ha] as Array)[1])
		var pb9: Vector3 = site._C + ((hubs[hbb] as Array)[0] as Vector3) \
			* float((hubs[hbb] as Array)[1])
		plan.append([ha, face_pick.call(ha, pb9), hbb, face_pick.call(hbb, pa9)])
	var ndir := (-site._u0 - site._e1 * 0.6 + site._e2 * 0.6).normalized()
	var nface: int = face_pick.call(5, site._C + ndir * 40.0)
	var exs: Array = [
		["srv", 0], ["cargo", 0], ["gold", 3], ["ai", 2]]
	var eplan: Array = []
	for ex in exs:
		eplan.append([str(ex[0]), int(ex[1]),
			int(face_pick.call(int(ex[1]), site._e_pts[ex[0]]))])
	var chk: Array = []
	for hi9 in [1, 3, 4]:
		for f9 in 4:
			if not (used[hi9] as Array)[f9]:
				(used[hi9] as Array)[f9] = true
				(doorf[hi9] as Array)[f9] = true
				chk.append([hi9, f9])
				break
	var fpts: Array = []
	for i9 in hubs.size():
		fpts.append(_hub((hubs[i9] as Array)[0],
			float((hubs[i9] as Array)[1]), doorf[i9]))
	for pe in plan:
		_gc_tunnel((fpts[pe[0]] as Array)[pe[1]],
			(fpts[pe[2]] as Array)[pe[3]], 3.4, 3.2, 1, 1.5)
	var ndoor := site.fittings._noodle_room(ndir, 40.0, site._C
		+ ((hubs[5] as Array)[0] as Vector3) * 40.5)
	_gc_tunnel((fpts[5] as Array)[nface], ndoor, 3.4, 3.2, 1, 1.0)
	var ci := 0
	for cf in chk:
		var hi: int = cf[0]
		var f: int = cf[1]
		var hd: Vector3 = (hubs[hi] as Array)[0]
		var wnorm := site.kit._bup(hd) * ([Vector3(1, 0, 0), Vector3(-1, 0, 0),
			Vector3(0, 0, 1), Vector3(0, 0, -1)][f] as Vector3)
		_checkpoint((fpts[hi] as Array)[f], wnorm, ci)
		ci += 1
	# ---- the four entrances: STEEP OPEN CORRIDORS (no cabins to get
	# stuck behind), each with a LOBBY bail button just inside the
	# breach so you can always back out before committing to the deep
	for ep9 in eplan:
		_gc_tunnel(site._e_pts[ep9[0]], (fpts[int(ep9[1])] as Array)[int(ep9[2])],
			3.0, 2.9, 1)
		_surface_btn(site._e_pts[ep9[0]])
	site.set_meta("net_probes", site._net_probes)

## cabin frame behind each hidden breach
func _entry_cab_xf(key: String) -> Transform3D:
	match key:
		"srv":
			var ah := site._a0 + site._step * float(MainframeComplex.HATCH_SEG)
			var hb := site.kit._fr(ah)
			return Transform3D(hb, Transform3D(hb, site._C + site.kit._pdir(ah) * site._r2)
				.translated_local(Vector3(-7.0, 0, -9.2)).origin)
		"cargo":
			var ac9 := site._a0 + site._step * 11.0
			var fb := site.kit._fr(ac9)
			return Transform3D(fb * Basis(Vector3(0, 1, 0), PI * 0.5),
				Transform3D(fb, site._C + site.kit._pdir(ac9) * site._rF)
				.translated_local(Vector3(-15.6, 0, -2.6)).origin)
		"gold":
			var b4 := -(site._a0 + site._step * 4.0)
			var fb4 := site.kit._fx(b4)
			return Transform3D(fb4 * Basis(Vector3(0, 1, 0), -PI * 0.5),
				Transform3D(fb4, site._C + site.kit._pdx(b4) * (site._rF - 7.0))
				.translated_local(Vector3(7.9, 0, -3.1)).origin)
		_:
			var fb9 := site.kit._fr(2.8033)
			return Transform3D(fb9 * Basis(Vector3(0, 1, 0), PI * 0.5),
				Transform3D(fb9, site._C + site.kit._pdir(2.8033) * site._rF)
				.translated_local(Vector3(-9.4, 0, 0)).origin)
