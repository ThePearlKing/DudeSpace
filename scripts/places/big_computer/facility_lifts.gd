class_name FacilityLifts
extends Part
## Elevators and the levels they reach.

var site: MainframeComplex

var _lifts: Array = []         # elevator stop lists
var _vault_land: Vector3

class LiftBtn extends StaticBody3D:
	var host = null
	var lift: int = 0
	var stop: int = 0
	func use() -> void:
		if host != null:
			host.lifts._lift_go(lift, stop)

## an elevator cabin. xf: floor centre, Y up, +Z the doorway. Doors
## close, you TELEPORT, doors open pre-closed at the other end.
func _lift_cabin(lift: int, stop: int, xf: Transform3D, label: String,
		names: Array) -> void:
	while _lifts.size() <= lift:
		_lifts.append([])
	var root := Node3D.new()
	site.add_child(root)
	root.global_transform = xf
	var mk := func(size: Vector3, pos: Vector3) -> void:
		var sb := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = Surfaces.metal(MainframeComplex.STEEL)
		sb.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		root.add_child(sb)
		sb.position = pos
	mk.call(Vector3(3.0, 0.4, 3.0), Vector3(0, -0.2, 0))
	mk.call(Vector3(3.0, 0.4, 3.0), Vector3(0, 2.9, 0))
	mk.call(Vector3(3.0, 3.1, 0.4), Vector3(0, 1.35, -1.5))
	mk.call(Vector3(0.4, 3.1, 3.4), Vector3(1.5, 1.35, 0.2))
	mk.call(Vector3(0.4, 3.1, 3.4), Vector3(-1.5, 1.35, 0.2))
	mk.call(Vector3(3.0, 0.5, 0.4), Vector3(0, 2.55, 1.5))
	mk.call(Vector3(0.75, 3.1, 0.4), Vector3(1.125, 1.35, 1.5))
	mk.call(Vector3(0.75, 3.1, 0.4), Vector3(-1.125, 1.35, 1.5))
	# the doors: two sliders, default OPEN
	var doors: Array = []
	for di in 2:
		var d := StaticBody3D.new()
		var dm := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = Vector3(0.8, 2.3, 0.14)
		dm.mesh = dbm
		dm.material_override = site.kit._femissive(MainframeComplex.AMBER.darkened(0.35), 0.8)
		d.add_child(dm)
		var dc := CollisionShape3D.new()
		var dbs := BoxShape3D.new()
		dbs.size = Vector3(0.8, 2.3, 0.14)
		dc.shape = dbs
		d.add_child(dc)
		root.add_child(d)
		d.position = Vector3(1.15 * (1.0 if di == 0 else -1.0), 1.15, 1.42)
		doors.append(d)
	var cl := MeshInstance3D.new()
	var clm := CylinderMesh.new()
	clm.top_radius = 0.5
	clm.bottom_radius = 0.5
	clm.height = 0.06
	cl.mesh = clm
	cl.material_override = site.kit._femissive(Color("#f2ead8"), 2.0)
	root.add_child(cl)
	cl.position = Vector3(0, 2.62, 0)
	# it LOOKS like an elevator now: glowing amber door frame + a lit
	# ELEVATOR sign over the opening
	for dfr in [[Vector3(0.16, 2.9, 0.16), Vector3(1.42, 1.35, 1.52)],
			[Vector3(0.16, 2.9, 0.16), Vector3(-1.42, 1.35, 1.52)],
			[Vector3(3.0, 0.16, 0.16), Vector3(0, 2.72, 1.52)]]:
		var fmi := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = dfr[0]
		fmi.mesh = fbm
		fmi.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.7)
		root.add_child(fmi)
		fmi.position = dfr[1]
	var sgn := Label3D.new()
	sgn.text = "ELEVATOR" if label == "ELEVATOR" else "ELEVATOR // " + label
	sgn.font_size = 26
	sgn.pixel_size = 0.007
	sgn.modulate = MainframeComplex.AMBER
	sgn.outline_size = 8
	sgn.outline_modulate = Color(0, 0, 0, 0.9)
	root.add_child(sgn)
	sgn.position = Vector3(0, 3.35, 1.6)
	# buttons on the SIDE wall by the door, stacked tight like a real
	# elevator panel
	var bi := 0
	for sti in names.size():
		if sti == stop:
			continue
		var btn := LiftBtn.new()
		btn.host = site
		btn.lift = lift
		btn.stop = sti
		var bmi := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.1, 0.24, 0.24)
		bmi.mesh = bbm
		bmi.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.9)
		btn.add_child(bmi)
		var bcs := CollisionShape3D.new()
		var bbs := BoxShape3D.new()
		bbs.size = Vector3(0.16, 0.28, 0.28)
		bcs.shape = bbs
		btn.add_child(bcs)
		root.add_child(btn)
		btn.position = Vector3(1.26, 1.05 + 0.34 * float(bi), 0.85)
		var bl := Label3D.new()
		bl.text = str(names[sti])
		bl.font_size = 14
		bl.pixel_size = 0.0038
		bl.modulate = Color("#f2ead8")
		bl.outline_size = 6
		bl.outline_modulate = Color(0, 0, 0, 0.9)
		bl.rotation_degrees = Vector3(0, -90, 0)
		root.add_child(bl)
		bl.position = Vector3(1.24, 1.05 + 0.34 * float(bi), 0.42)
		bi += 1
	(_lifts[lift] as Array).append({"root": root, "doors": doors,
		"pos": xf.origin + xf.basis.y * 1.0, "up": xf.basis.y})

func _doors_set(stop: Dictionary, open: bool, snap: bool) -> void:
	for i in 2:
		var d: Node3D = (stop["doors"] as Array)[i]
		var sx := (1.15 if open else 0.41) * (1.0 if i == 0 else -1.0)
		if snap:
			d.position.x = sx
		else:
			var tw := create_tween()
			tw.tween_property(d, "position:x", sx, 0.4)

func _lift_go(l: int, target: int) -> void:
	if not site._powered:
		site._hud_flash("elevator dead. the facility is dark")
		Sfx.play("denied", -14.0)
		return
	if site._faults.get("elevator", false):
		site._hud_flash("ELEVATOR FAULT -- repair box on the atrium's underside")
		Sfx.play("denied", -14.0)
		return
	if site._lift_busy > 0.0 or l >= _lifts.size():
		return
	var st: Array = _lifts[l]
	if target >= st.size():
		return
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var cur := -1
	for i in st.size():
		if ((st[i] as Dictionary)["pos"] as Vector3) \
				.distance_to(pl.global_position) < 3.4:
			cur = i
	if cur == -1 or cur == target:
		Sfx.play("denied", -16.0)
		return
	site._lift_busy = 2.2
	Sfx.play("click", -8.0)
	_doors_set(st[cur], false, false)
	await get_tree().create_timer(0.5).timeout
	_doors_set(st[target], false, true)
	var upv: Vector3 = (st[target] as Dictionary)["up"]
	if is_instance_valid(pl):
		pl.respawn_at(((st[target] as Dictionary)["pos"] as Vector3)
			- upv * 0.8 + upv * 0.2, upv)
	Sfx.play("warp", -14.0)
	await get_tree().create_timer(0.3).timeout
	_doors_set(st[target], true, false)
	_doors_set(st[cur], true, false)

## ---- LOWER FLOORS: elevator-only rooms + the planetary core ----
func _lower_floors() -> void:
	var mains: Array = ["ATRIUM", "DATA VAULT", "UNDERCROFT", "CORE VIEW"]
	# stop 0: atrium corner cabin
	var abas := site.kit._fr(0.0)
	var a_xf := Transform3D(abas * Basis(Vector3(0, 1, 0), PI * 0.25),
		Transform3D(abas, site._C + site._u0 * site._rF)
		.translated_local(Vector3(-4.3, 0, -4.3)).origin)
	_lift_cabin(0, 0, a_xf, "ELEVATOR", mains)
	# stop 1: DATA VAULT, radius 52 under the northwest hallway
	var vd := site.kit._sdir(-0.35, 0.0)
	var vb := site.kit._bup(vd)
	var vxf := Transform3D(vb, site._C + vd * 52.0)
	site.kit._plate(Vector3(13.0, 0.5, 13.0), vxf, Vector3(0, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(13.0, 0.5, 13.0), vxf, Vector3(0, 5.25, 0), MainframeComplex.DARK, 0.0)
	for vw in [[Vector3(0.5, 6.0, 13.0), Vector3(6.25, 2.5, 0)],
			[Vector3(0.5, 6.0, 13.0), Vector3(-6.25, 2.5, 0)],
			[Vector3(13.0, 6.0, 0.5), Vector3(0, 2.5, 6.25)],
			[Vector3(13.0, 6.0, 0.5), Vector3(0, 2.5, -6.25)]]:
		site.kit._plate(vw[0], vxf, vw[1], MainframeComplex.STEEL, 0.0)
	for rr in 3:
		for rx in [-3.6, 3.6]:
			site.fittings._rack(vb, vd, 52.0, Vector3(float(rx), 0, -3.4 + 3.4 * float(rr)),
				signf(float(rx)), float(rr) + float(rx))
	var vl := MeshInstance3D.new()
	var vlm := CylinderMesh.new()
	vlm.top_radius = 1.0
	vlm.bottom_radius = 1.0
	vlm.height = 0.08
	vl.mesh = vlm
	vl.material_override = site.kit._femissive(Color("#f2ead8"), 2.0)
	site.add_child(vl)
	vl.global_transform = vxf.translated_local(Vector3(0, 4.9, 0))
	site.kit._sign("DATA VAULT", vb, vxf.origin + vd * 3.6, Vector3(0, 0, -5.7), 0.0)
	_vault_land = vxf.translated_local(Vector3(0, 1.2, 3.9)).origin
	# the pipe. nobody knows what it carries. it blocks the way anyway.
	var bpipe := StaticBody3D.new()
	var bpm := MeshInstance3D.new()
	var bpc := CylinderMesh.new()
	bpc.top_radius = 0.55
	bpc.bottom_radius = 0.55
	bpc.height = 12.6
	bpm.mesh = bpc
	bpm.material_override = Surfaces.metal(Color("#5e4a34"))
	bpipe.add_child(bpm)
	var bps := CollisionShape3D.new()
	var bpsc := CylinderShape3D.new()
	bpsc.radius = 0.55
	bpsc.height = 12.6
	bps.shape = bpsc
	bpipe.add_child(bps)
	site.add_child(bpipe)
	bpipe.global_transform = vxf.translated_local(Vector3(0, 0.5, 1.4))
	bpipe.rotate_object_local(Vector3(0, 0, 1), PI * 0.5)
	bpipe.rotate_object_local(Vector3(0, 1, 0), 0.35)
	site.comms._chatter(vxf.translated_local(Vector3(0, 1.4, 0)).origin, 240, -8.0)
	site._net_probes.append(vxf.origin)
	_lift_cabin(0, 1, Transform3D(vb * Basis(Vector3(0, 1, 0), PI),
		vxf.translated_local(Vector3(0, 0, 4.55)).origin), "ELEVATOR", mains)
	# stop 2: the UNDERCROFT -- not a room, a whole LOWER LEVEL: a full
	# 360-degree service ring at radius 47, twelve meters under the main
	# floor, with four working rooms hanging off it
	_lower_ring()
	# stop 3: THE PLANETARY CORE -- a real molten heart at the centre,
	# glass containment, and a glass-floored viewing ring around it
	var core := MeshInstance3D.new()
	var com := SphereMesh.new()
	com.radius = 5.0
	com.height = 10.0
	core.mesh = com
	core.material_override = DatamoshStudio._fluid_material(MainframeComplex.AMBER)
	site.add_child(core)
	core.global_transform = Transform3D(site.kit._fr(0.0), site._C)
	site._spins.append({"node": core, "rate": 0.15})
	var cglow := MeshInstance3D.new()
	var cgm2 := SphereMesh.new()
	cgm2.radius = 3.0
	cgm2.height = 6.0
	cglow.mesh = cgm2
	var cgmat := StandardMaterial3D.new()
	cgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cgmat.albedo_color = Color("#fff2cf")
	cgmat.emission_enabled = true
	cgmat.emission = Color("#ffd27a")
	cglow.material_override = cgmat
	site.add_child(cglow)
	cglow.global_transform = Transform3D(site.kit._fr(0.0), site._C)
	var shell := StaticBody3D.new()
	var shmi := MeshInstance3D.new()
	var shm := SphereMesh.new()
	shm.radius = 7.0
	shm.height = 14.0
	shmi.mesh = shm
	var shmat := StandardMaterial3D.new()
	shmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shmat.albedo_color = Color(1.0, 0.8, 0.45, 0.10)
	shmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shmi.material_override = shmat
	shell.add_child(shmi)
	var shcs := CollisionShape3D.new()
	var shs := SphereShape3D.new()
	shs.radius = 7.0
	shcs.shape = shs
	shell.add_child(shcs)
	site.add_child(shell)
	shell.global_transform = Transform3D(site.kit._fr(0.0), site._C)
	site._core_noise(site._C + site._u0 * 6.0)
	# the ring: three chained arcs of one great circle at r=11 (glass
	# floors), broken only by the elevator cabin at a=0
	var rr9 := 11.0
	for seg3 in [[0.16, 2.15], [2.15, 4.14], [4.14, 6.12]]:
		site.tunnels._gc_tunnel(site._C + site.kit._pdir(float(seg3[0])) * rr9,
			site._C + site.kit._pdir(float(seg3[1])) * rr9, 3.4, 3.2, 3)
	var cvb := Basis(site._e2, site._u0, site._e1).orthonormalized()
	_lift_cabin(0, 3, Transform3D(cvb, site._C + site._u0 * rr9), "CORE VIEW", mains)
	site.kit._sign("CORE VIEW", cvb, site._C + site._u0 * (rr9 + 3.6), Vector3(0, 0, 2.2), 180.0)
	site._net_probes.append(site._C + site.kit._pdir(1.5) * rr9)

func _lring_room(ac: float, sd: float, name: String) -> Dictionary:
	var fb := site.kit._fr(ac)
	var up := site.kit._pdir(ac)
	var xf0 := Transform3D(fb, site._C + up * MainframeComplex.R_LOW)
	site.kit._plate(Vector3(9.7, 0.5, 9.6), xf0, Vector3(sd * 7.9, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(9.7, 0.5, 9.6), xf0, Vector3(sd * 7.9, 4.75, 0), MainframeComplex.DARK, 0.0)
	var wxf := Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 2.25))
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(sd * 3.15, 0, 3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(sd * 3.15, 0, -3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 2.0, 2.4), wxf, Vector3(sd * 3.15, 1.75, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 9.6), wxf, Vector3(sd * 12.65, 0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(9.5, 5.5, 0.5), wxf, Vector3(sd * 7.9, 0, 4.55), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(9.5, 5.5, 0.5), wxf, Vector3(sd * 7.9, 0, -4.55), MainframeComplex.STEEL, 0.0)
	var rl := MeshInstance3D.new()
	var rlm := CylinderMesh.new()
	rlm.top_radius = 0.8
	rlm.bottom_radius = 0.8
	rlm.height = 0.08
	rl.mesh = rlm
	rl.material_override = site.kit._femissive(Color("#f2ead8"), 1.9)
	site.add_child(rl)
	rl.global_transform = Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 4.45))
	rl.translate_object_local(Vector3(sd * 7.9, 0, 0))
	site.kit._sign(name, fb, site._C + up * (MainframeComplex.R_LOW + 3.6), Vector3(sd * 2.4, 0, 0),
		90.0 if sd < 0.0 else -90.0)
	site._net_probes.append(xf0.translated_local(Vector3(sd * 7.9, 1.0, 0)).origin)
	return {"fb": fb, "up": up, "cx": sd * 7.9}

func _lower_ring() -> void:
	# the hallway: full 360 in arc-strip segments, doors where rooms sit
	var doors: Array = [[0.6, -1.0], [2.2, 1.0], [3.9, -1.0], [5.3, 1.0],
		[TAU / 69.0 * 31.5, -1.0], [4.6, -1.0]]
	var m := TAU * MainframeComplex.R_LOW
	var n := int(ceil(m / 4.3))
	var stp := TAU / float(n)
	for k in n:
		var a2 := stp * (float(k) + 0.5)
		var fb := site.kit._fr(a2)
		var up := site.kit._pdir(a2)
		site.kit._plate(Vector3(6.6, 0.5, 4.6), Transform3D(fb, site._C + up * (MainframeComplex.R_LOW - 0.25)),
			Vector3.ZERO, MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(6.6, 0.5, 4.6), Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 4.75)),
			Vector3.ZERO, MainframeComplex.DARK, 0.0)
		var wxf := Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 2.25))
		for ws in [1.0, -1.0]:
			var door := false
			for d in doors:
				if float(d[1]) == ws and absf(FacilityKit._awrap(a2 - float(d[0]))) * MainframeComplex.R_LOW < 2.4:
					door = true
			if not door:
				site.kit._plate(Vector3(0.5, 5.5, 4.6), wxf, Vector3(ws * 3.05, 0, 0), MainframeComplex.STEEL, 0.0)
				site.kit._deco_box(Vector3(0.06, 0.16, 4.6), wxf,
					Vector3(ws * 2.72, -1.3, 0), MainframeComplex.AMBER, 1.6)
		site.kit._deco_box(Vector3(0.2, 4.5, 0.2), wxf, Vector3(2.62, 0, 2.1), MainframeComplex.STEEL, 0.0)
		site.kit._deco_box(Vector3(0.2, 4.5, 0.2), wxf, Vector3(-2.62, 0, 2.1), MainframeComplex.STEEL, 0.0)
		if k % 3 == 0:
			site.kit._deco_box(Vector3(0.5, 0.08, 3.0),
				Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 4.35)), Vector3.ZERO,
				Color("#f2ead8"), 2.2)
	site.kit._sign("UNDERCROFT RING", site.kit._fr(0.25), site._C + site.kit._pdir(0.25) * (MainframeComplex.R_LOW + 3.4),
		Vector3.ZERO, 180.0)
	# the LOWER AIRLOCK: centered EXACTLY in its wall gap, with filler
	# plates sealing the bands the frame leaves beside and above it
	var aA2 := TAU / 69.0 * 31.5   # the skipped wall segment's centre
	var afb := site.kit._fr(aA2)
	site.tunnels._airlock(Transform3D(afb * Basis(Vector3(0, 1, 0), -PI * 0.5),
		Transform3D(afb, site._C + site.kit._pdir(aA2) * MainframeComplex.R_LOW)
		.translated_local(Vector3(-3.05, 0, 0)).origin))
	var awx9 := Transform3D(afb, site._C + site.kit._pdir(aA2) * (MainframeComplex.R_LOW + 2.25))
	site.kit._plate(Vector3(0.5, 5.5, 1.0), awx9, Vector3(-3.05, 0, 1.95), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 1.0), awx9, Vector3(-3.05, 0, -1.95), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 1.95, 3.1), awx9, Vector3(-3.05, 1.8, 0), MainframeComplex.STEEL, 0.0)
	# ---- room 1: PUMP HALL (the old undercroft, now one of four) ----
	var pr := _lring_room(0.6, -1.0, "PUMP HALL")
	for pz in [-3.0, 0.0, 3.0]:
		var uxf := Transform3D(pr["fb"] as Basis,
			site._C + (pr["up"] as Vector3) * MainframeComplex.R_LOW)
		var pipe := MeshInstance3D.new()
		var ppm := CylinderMesh.new()
		ppm.top_radius = 0.5
		ppm.bottom_radius = 0.5
		ppm.height = 8.6
		pipe.mesh = ppm
		pipe.material_override = Surfaces.metal(Color("#4a5266"))
		site.add_child(pipe)
		pipe.global_transform = uxf.translated_local(
			Vector3(float(pr["cx"]), 3.3, pz))
		pipe.rotate_object_local(Vector3(0, 0, 1), PI * 0.5)
		var pump := MeshInstance3D.new()
		var pum := BoxMesh.new()
		pum.size = Vector3(1.6, 1.4, 1.6)
		pump.mesh = pum
		var pmat := StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.albedo_color = MainframeComplex.AMBER.darkened(0.5)
		pmat.emission_enabled = true
		pmat.emission = MainframeComplex.AMBER
		pump.material_override = pmat
		site.add_child(pump)
		pump.global_transform = uxf.translated_local(
			Vector3(float(pr["cx"]) - 3.0, 0.7, pz))
		site._pulses.append({"mat": pmat, "phase": pz})
		var wheel := MeshInstance3D.new()
		var whm := TorusMesh.new()
		whm.inner_radius = 0.28
		whm.outer_radius = 0.42
		wheel.mesh = whm
		wheel.material_override = site.kit._femissive(Color("#ff6a6a"), 1.2)
		site.add_child(wheel)
		wheel.global_transform = uxf.translated_local(
			Vector3(float(pr["cx"]) - 2.1, 0.9, pz))
		wheel.rotate_object_local(Vector3(0, 0, 1), PI * 0.5)
		site._spins.append({"node": wheel, "rate": 0.9})
	site.comms._chatter(Transform3D(pr["fb"] as Basis, site._C + (pr["up"] as Vector3)
		* (MainframeComplex.R_LOW + 1.4)).translated_local(Vector3(float(pr["cx"]), 0, 0)).origin,
		241, -7.0)
	site.tunnels._escape_gate(Transform3D(pr["fb"] as Basis, site._C + (pr["up"] as Vector3)
		* (MainframeComplex.R_LOW + 1.3)), Vector3(float(pr["cx"]) - 3.6, 0, -3.6))
	# ---- room 2: COOLANT TANKS ----
	var cr := _lring_room(2.2, 1.0, "COOLANT TANKS")
	for tz in [[-2.6, -2.4], [-2.6, 2.4], [2.6, 0.0]]:
		var txf := Transform3D(cr["fb"] as Basis,
			site._C + (cr["up"] as Vector3) * MainframeComplex.R_LOW)
		var tank := MeshInstance3D.new()
		var tkm := CylinderMesh.new()
		tkm.top_radius = 1.5
		tkm.bottom_radius = 1.5
		tkm.height = 4.2
		tank.mesh = tkm
		tank.material_override = Surfaces.metal(Color("#31384a"))
		site.add_child(tank)
		tank.global_transform = txf.translated_local(
			Vector3(float(cr["cx"]) + float(tz[0]), 2.1, float(tz[1])))
		var lvl := MeshInstance3D.new()
		var lvm := BoxMesh.new()
		lvm.size = Vector3(0.1, 2.6, 0.3)
		lvl.mesh = lvm
		lvl.material_override = site.kit._femissive(Color("#7df9ff"), 1.7)
		site.add_child(lvl)
		lvl.global_transform = txf.translated_local(
			Vector3(float(cr["cx"]) + float(tz[0]) - 1.58, 1.8, float(tz[1])))
		var tcb := StaticBody3D.new()
		var tcc := CollisionShape3D.new()
		var tcs2 := CylinderShape3D.new()
		tcs2.radius = 1.6
		tcs2.height = 4.2
		tcc.shape = tcs2
		tcb.add_child(tcc)
		site.add_child(tcb)
		tcb.global_transform = txf.translated_local(
			Vector3(float(cr["cx"]) + float(tz[0]), 2.1, float(tz[1])))
	# ---- room 3: PIPE GALLERY ----
	var gr := _lring_room(3.9, -1.0, "PIPE GALLERY")
	for gy in 3:
		for gz9 in [-3.4, 3.4]:
			var gxf := Transform3D(gr["fb"] as Basis,
				site._C + (gr["up"] as Vector3) * (MainframeComplex.R_LOW + 0.9 + 1.3 * float(gy)))
			var pipe2 := MeshInstance3D.new()
			var pp2 := CylinderMesh.new()
			pp2.top_radius = 0.24 + 0.08 * float(gy % 2)
			pp2.bottom_radius = pp2.top_radius
			pp2.height = 8.8
			pipe2.mesh = pp2
			pipe2.material_override = Surfaces.metal(
				[Color("#4a5266"), Color("#5e4a34"), Color("#3a5246")][gy])
			site.add_child(pipe2)
			pipe2.global_transform = gxf.translated_local(
				Vector3(float(gr["cx"]), 0, float(gz9)))
			pipe2.rotate_object_local(Vector3(0, 0, 1), PI * 0.5)
	site.comms._chatter(Transform3D(gr["fb"] as Basis, site._C + (gr["up"] as Vector3)
		* (MainframeComplex.R_LOW + 1.4)).translated_local(Vector3(float(gr["cx"]), 0, 0)).origin,
		242, -10.0)
	# ---- room 4: THE SUMP (fluid-glow pool, grated walkway) ----
	var sr := _lring_room(5.3, 1.0, "THE SUMP")
	var sxf := Transform3D(sr["fb"] as Basis, site._C + (sr["up"] as Vector3) * MainframeComplex.R_LOW)
	var pool := MeshInstance3D.new()
	var plm2 := BoxMesh.new()
	plm2.size = Vector3(7.6, 0.06, 7.6)
	pool.mesh = plm2
	pool.material_override = DatamoshStudio._fluid_material(Color("#2a9df4"))
	site.add_child(pool)
	pool.global_transform = sxf.translated_local(Vector3(float(sr["cx"]), 0.25, 0))
	site.kit._plate(Vector3(2.0, 0.3, 9.4), sxf, Vector3(float(sr["cx"]), 0.55, 0),
		Color("#12161c"), 0.0)
	# ring probes for MFTEST
	site._net_probes.append(Transform3D(site.kit._fr(1.4), site._C + site.kit._pdir(1.4) * MainframeComplex.R_LOW).origin)
	site._net_probes.append(Transform3D(site.kit._fr(4.6), site._C + site.kit._pdir(4.6) * MainframeComplex.R_LOW).origin)
	# the elevator cabin, in the ring beside PUMP HALL's door
	var cb0 := site.kit._fr(0.32)
	_lift_cabin(0, 2, Transform3D(cb0 * Basis(Vector3(0, 1, 0), PI),
		Transform3D(cb0, site._C + site.kit._pdir(0.32) * MainframeComplex.R_LOW).origin), "ELEVATOR",
		["ATRIUM", "DATA VAULT", "UNDERCROFT", "CORE VIEW"])
