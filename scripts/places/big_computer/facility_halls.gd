class_name FacilityHalls
extends Part
## Ring hallways, the bunk wing and the rooms hung off them.

var site: MainframeComplex

## ---- BUNK WING: barracks hallway + the gold deck below ----
func _bunk_wing() -> void:
	var rV := site._rF - 7.0
	for i in 5:
		var b := -(site._a0 + site._step * float(i))
		var fb := site.kit._fx(b)
		var up := site.kit._pdx(b)
		var flxf := Transform3D(fb, site._C + up * (site._rF - 0.25))
		site.kit._plate(Vector3(5.0, 0.5, 3.8), flxf, Vector3.ZERO, MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(5.0, 0.5, 3.8),
			Transform3D(fb, site._C + up * (site._rF + 3.45)), Vector3.ZERO, MainframeComplex.DARK, 0.0)
		var wxf := Transform3D(fb, site._C + up * (site._rF + 1.6))
		for zs in [1.0, -1.0]:
			# alcove opening framed by posts + a top band
			site.kit._plate(Vector3(1.2, 3.7, 0.4), wxf, Vector3(1.9, 0, zs * 1.9), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(1.2, 3.7, 0.4), wxf, Vector3(-1.9, 0, zs * 1.9), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(2.6, 1.8, 0.4), wxf, Vector3(0, 0.95, zs * 1.9), MainframeComplex.STEEL, 0.0)
			# the alcove pocket
			site.kit._plate(Vector3(3.4, 0.5, 2.4), flxf, Vector3(0, 0, zs * 2.9), MainframeComplex.DARK, 0.0)
			site.kit._plate(Vector3(3.4, 0.5, 2.4),
				Transform3D(fb, site._C + up * (site._rF + 2.35)), Vector3(0, 0, zs * 2.9), MainframeComplex.DARK, 0.0)
			site.kit._plate(Vector3(0.4, 2.6, 2.4),
				Transform3D(fb, site._C + up * (site._rF + 1.05)), Vector3(1.7, 0, zs * 2.9), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.4, 2.6, 2.4),
				Transform3D(fb, site._C + up * (site._rF + 1.05)), Vector3(-1.7, 0, zs * 2.9), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(3.4, 2.6, 0.4),
				Transform3D(fb, site._C + up * (site._rF + 1.05)), Vector3(0, 0, zs * 4.0), MainframeComplex.STEEL, 0.0)
			# the bunk: bigger deck, grav ring, reading light
			var gring := MeshInstance3D.new()
			var grm := TorusMesh.new()
			grm.inner_radius = 0.6
			grm.outer_radius = 1.0
			gring.mesh = grm
			gring.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.6)
			site.add_child(gring)
			gring.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.14))
			gring.translate_object_local(Vector3(0, 0, zs * 3.0))
			var bunk := MeshInstance3D.new()
			bunk.mesh = IcosaColony._cham_mesh(2.4, 0.3, 1.6, 0.3)
			bunk.material_override = site.kit._femissive(MainframeComplex.STEEL, 0.25)
			site.add_child(bunk)
			bunk.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.6))
			bunk.translate_object_local(Vector3(0, 0, zs * 3.0))
			site.kit._deco_box(Vector3(0.5, 0.06, 0.5),
				Transform3D(fb, site._C + up * (site._rF + 2.28)),
				Vector3(0, 0, zs * 2.9), Color("#f2ead8"), 1.7)
		# OUTER SHELL: belt-and-braces backing behind and above the
		# alcoves -- no sight line into the hollow planet anywhere
		site.kit._plate(Vector3(5.0, 4.6, 0.5), Transform3D(fb, site._C + up * (site._rF + 1.85)),
			Vector3(0, 0, 4.45), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(5.0, 4.6, 0.5), Transform3D(fb, site._C + up * (site._rF + 1.85)),
			Vector3(0, 0, -4.45), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(5.0, 0.5, 3.1), Transform3D(fb, site._C + up * (site._rF + 2.85)),
			Vector3(0, 0, 2.95), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(5.0, 0.5, 3.1), Transform3D(fb, site._C + up * (site._rF + 2.85)),
			Vector3(0, 0, -2.95), MainframeComplex.STEEL, 0.0)
		# corridor conduits + every-other ceiling light
		site.kit._deco_box(Vector3(5.0, 0.1, 0.08), wxf, Vector3(0, 1.3, 1.66), MainframeComplex.AMBER, 1.5)
		site.kit._deco_box(Vector3(5.0, 0.1, 0.08), wxf, Vector3(0, 1.3, -1.66), MainframeComplex.AMBER, 1.5)
		if i % 2 == 0:
			site.kit._deco_box(Vector3(2.6, 0.08, 0.5),
				Transform3D(fb, site._C + up * (site._rF + 3.15)), Vector3.ZERO,
				Color("#f2ead8"), 2.0)
	# the corridor no longer dead-ends: a doorway through to ring B west
	# (kitchen, trophy hall, the cockpit beyond)
	var bend := -(site._a0 + site._step * 4.0)
	var cxf9 := Transform3D(site.kit._fx(bend), site._C + site.kit._pdx(bend) * (site._rF + 1.6))
	site.kit._plate(Vector3(0.4, 3.9, 0.95), cxf9, Vector3(-2.65, 0, 1.475), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 3.9, 0.95), cxf9, Vector3(-2.65, 0, -1.475), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 1.05, 2.0), cxf9, Vector3(-2.65, 1.425, 0), MainframeComplex.STEEL, 0.0)
	# collar: the ring hallway is taller and wider than the bunk
	# corridor -- plate over the size difference so the joint is sealed
	site.kit._plate(Vector3(0.4, 1.6, 6.4), cxf9, Vector3(-2.65, 2.75, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 5.5, 1.2), cxf9, Vector3(-2.65, 0.65, 2.55), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.4, 5.5, 1.2), cxf9, Vector3(-2.65, 0.65, -2.55), MainframeComplex.STEEL, 0.0)
	# (the SPECIAL DUDES deck moved DOWN into the undercroft ring -- see
	# _gold_suite. The chute is sealed; special dudes ride the elevator
	# like everyone else, they just step out into gold.)
	site.fittings._gold_suite()

## ==================== THE RINGS: planet-wide hallways ====================
## Two great-circle hallway rings cross at the atrium and at the antipode
## cockpit. Ring A follows the deck's arc family (_fr, lateral = e2),
## ring B the bunk family (_fx, lateral = e1). 6m wide, 4.5 tall.

## hallway segments from a_from to a_to. doors: [[a_center, side], ...]
## -- segments overlapping a door centre skip that side's wall (the
## room's own doorway wall stands 10cm behind the gap).
func _hall(fam: int, a_from: float, a_to: float, doors: Array) -> void:
	var m := (a_to - a_from) * site._rF
	var n := maxi(1, int(ceil((m - 0.4) / 4.3)))
	var st2 := ((m - 4.6) / float(n - 1)) / site._rF if n > 1 else 0.0
	for k in n:
		var a := a_from + 2.3 / site._rF + st2 * float(k)
		var fb := site.kit._abas9(fam, a)
		var up := site.kit._aup9(fam, a)
		site.kit._plate(Vector3(6.6, 0.5, 5.0), Transform3D(fb, site._C + up * (site._rF - 0.25)),
			Vector3.ZERO, MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(6.6, 0.5, 5.0), Transform3D(fb, site._C + up * (site._rF + 4.75)),
			Vector3.ZERO, MainframeComplex.DARK, 0.0)
		var wxf := Transform3D(fb, site._C + up * (site._rF + 2.25))
		for ws in [1.0, -1.0]:
			var door := false
			for d in doors:
				if float(d[1]) == ws and absf(FacilityKit._awrap(a - float(d[0]))) * site._rF < 2.4:
					door = true
			if not door:
				site.kit._plate(Vector3(0.5, 5.5, 5.0), wxf, Vector3(ws * 3.05, 0, 0), MainframeComplex.STEEL, 0.0)
				site.kit._deco_box(Vector3(0.06, 0.16, 5.0), wxf,
					Vector3(ws * 2.72, -1.3, 0), MainframeComplex.AMBER, 1.6)
		# rib + every-other ceiling light
		site.kit._deco_box(Vector3(0.2, 4.5, 0.2), wxf, Vector3(2.62, 0, 2.3), MainframeComplex.STEEL, 0.0)
		site.kit._deco_box(Vector3(0.2, 4.5, 0.2), wxf, Vector3(-2.62, 0, 2.3), MainframeComplex.STEEL, 0.0)
		site.kit._deco_box(Vector3(5.44, 0.2, 0.2), wxf, Vector3(0, 2.15, 2.3), MainframeComplex.STEEL, 0.0)
		if k % 2 == 0:
			site.kit._deco_box(Vector3(0.5, 0.08, 3.0),
				Transform3D(fb, site._C + up * (site._rF + 4.35)), Vector3.ZERO,
				Color("#f2ead8"), 2.2)

## a standard side room hanging off a ring hallway at angle ac, side s.
## Interior ~9m lateral x 9.6 arc x 4.5 tall, 2.4x3.0 doorway. Returns
## {fb, up, cx} for the dressing pass.
func _ring_room(fam: int, ac: float, s: float, name: String,
		vholes: int = 0) -> Dictionary:
	var fb := site.kit._abas9(fam, ac)
	var up := site.kit._aup9(fam, ac)
	site.kit._plate(Vector3(9.7, 0.5, 9.6), Transform3D(fb, site._C + up * (site._rF - 0.25)),
		Vector3(s * 8.3, 0, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(9.7, 0.5, 9.6), Transform3D(fb, site._C + up * (site._rF + 4.75)),
		Vector3(s * 8.3, 0, 0), MainframeComplex.DARK, 0.0)
	var wxf := Transform3D(fb, site._C + up * (site._rF + 2.25))
	# near wall with the doorway
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(s * 3.55, 0, 3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(s * 3.55, 0, -3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 2.0, 2.4), wxf, Vector3(s * 3.55, 1.75, 0), MainframeComplex.STEEL, 0.0)
	# far wall -- solid, or carrying 1-2 enterable wall vents (1.2x2.2,
	# amber grille frame) that feed the secret vent network
	var vent_pts: Array = []
	if vholes == 0:
		site.kit._plate(Vector3(0.5, 5.5, 9.6), wxf, Vector3(s * 13.05, 0, 0), MainframeComplex.STEEL, 0.0)
	else:
		var zs9: Array = [0.0] if vholes == 1 else [-2.8, 2.8]
		if vholes == 1:
			site.kit._plate(Vector3(0.5, 5.5, 3.35), wxf, Vector3(s * 13.05, 0, 3.125), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 5.5, 3.35), wxf, Vector3(s * 13.05, 0, -3.125), MainframeComplex.STEEL, 0.0)
		else:
			site.kit._plate(Vector3(0.5, 5.5, 3.0), wxf, Vector3(s * 13.05, 0, 0), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 5.5, 0.7), wxf, Vector3(s * 13.05, 0, 4.45), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 5.5, 0.7), wxf, Vector3(s * 13.05, 0, -4.45), MainframeComplex.STEEL, 0.0)
		for z9 in zs9:
			var zf: float = float(z9)
			# a WALK-IN vent: 2.6 x 2.6 opening flush with the floor.
			# nothing to step over, nothing clipping your hitbox.
			site.kit._plate(Vector3(0.5, 2.65, 2.6), wxf, Vector3(s * 13.05, 1.425, zf), MainframeComplex.STEEL, 0.0)
			site.kit._deco_box(Vector3(0.08, 2.7, 0.08), wxf, Vector3(s * 12.78, -0.9, zf - 1.36), MainframeComplex.AMBER, 1.3)
			site.kit._deco_box(Vector3(0.08, 2.7, 0.08), wxf, Vector3(s * 12.78, -0.9, zf + 1.36), MainframeComplex.AMBER, 1.3)
			site.kit._deco_box(Vector3(0.08, 0.08, 2.85), wxf, Vector3(s * 12.78, 0.48, zf), MainframeComplex.AMBER, 1.3)
			vent_pts.append({"p": Transform3D(fb, site._C + up * (site._rF - 0.25)) \
				.translated_local(Vector3(s * 13.3, 0, zf)).origin,
				"o": (fb * Vector3(s, 0, 0)).normalized(),
				"b": Basis(fb * Vector3(0, 0, 1), up, fb * Vector3(s, 0, 0))
				.orthonormalized()})
	site.kit._plate(Vector3(9.5, 5.5, 0.5), wxf, Vector3(s * 8.3, 0, 4.55), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(9.5, 5.5, 0.5), wxf, Vector3(s * 8.3, 0, -4.55), MainframeComplex.STEEL, 0.0)
	var rl := MeshInstance3D.new()
	var rlm := CylinderMesh.new()
	rlm.top_radius = 0.8
	rlm.bottom_radius = 0.8
	rlm.height = 0.08
	rl.mesh = rlm
	rl.material_override = site.kit._femissive(Color("#f2ead8"), 1.9)
	site.add_child(rl)
	rl.global_transform = Transform3D(fb, site._C + up * (site._rF + 4.45))
	rl.translate_object_local(Vector3(s * 8.3, 0, 0))
	site.kit._sign(name, fb, site._C + up * (site._rF + 3.6), Vector3(s * 2.7, 0, 0),
		90.0 if s < 0.0 else -90.0)
	return {"fb": fb, "up": up, "cx": s * 8.3, "vents": vent_pts}

## a big room sitting ON a ring: the hallway enters through a doorway in
## each end wall. half_arc/half_lat in meters, h interior height.
func _big_room(fam: int, ac: float, half_arc: float, half_lat: float,
		h: float, name: String, holes: Array = []) -> Dictionary:
	var fb := site.kit._abas9(fam, ac)
	var up := site.kit._aup9(fam, ac)
	site.kit._arc_floor_f(fam, ac, half_lat * 2.0 + 0.6, half_arc * 2.0 + 0.8,
		site._rF - 0.25, 0.0)
	site.kit._arc_floor_f(fam, ac, half_lat * 2.0 + 0.6, half_arc * 2.0 + 0.8,
		site._rF + h + 0.25, 0.0)
	# curved side walls, strip by strip
	var m := half_arc * 2.0
	var n := maxi(1, int(ceil((m - 0.4) / 4.3)))
	var st2 := ((m - 4.6) / float(n - 1)) / site._rF if n > 1 else 0.0
	for k in n:
		var a := ac + st2 * (float(k) - float(n - 1) * 0.5)
		var wxk := Transform3D(site.kit._abas9(fam, a), site._C + site.kit._aup9(fam, a) * (site._rF + h * 0.5))
		for sd9 in [1.0, -1.0]:
			var hole9 := false
			for hh in holes:
				if int(hh[0]) == k and float(hh[1]) == sd9:
					hole9 = true
			if hole9:
				# hidden 2.4x2.6 breach -- a wall panel somebody removed
				site.kit._plate(Vector3(0.5, h + 1.0, 1.1), wxk,
					Vector3(sd9 * (half_lat + 0.25), 0, 1.75), MainframeComplex.STEEL, 0.0)
				site.kit._plate(Vector3(0.5, h + 1.0, 1.1), wxk,
					Vector3(sd9 * (half_lat + 0.25), 0, -1.75), MainframeComplex.STEEL, 0.0)
				site.kit._plate(Vector3(0.5, h - 2.1, 2.4), wxk,
					Vector3(sd9 * (half_lat + 0.25), 1.55, 0), MainframeComplex.STEEL, 0.0)
			else:
				site.kit._plate(Vector3(0.5, h + 1.0, 4.6), wxk,
					Vector3(sd9 * (half_lat + 0.25), 0, 0), MainframeComplex.STEEL, 0.0)
		if k % 2 == 0:
			site.kit._deco_box(Vector3(1.0, 0.08, 3.0),
				Transform3D(site.kit._abas9(fam, a), site._C + site.kit._aup9(fam, a) * (site._rF + h - 0.15)),
				Vector3.ZERO, Color("#f2ead8"), 2.2)
	# end walls with ring doorways
	for es in [1.0, -1.0]:
		var ae: float = ac + es * half_arc / site._rF
		var eb := site.kit._abas9(fam, ae)
		var eu := site.kit._aup9(fam, ae)
		var exf := Transform3D(eb, site._C + eu * (site._rF + h * 0.5))
		var fl := half_lat + 0.3 - 1.2
		site.kit._plate(Vector3(fl, h + 1.0, 0.5), exf, Vector3(1.2 + fl * 0.5, 0, 0), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(fl, h + 1.0, 0.5), exf, Vector3(-1.2 - fl * 0.5, 0, 0), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(2.4, h - 2.5, 0.5), exf, Vector3(0, 1.75, 0), MainframeComplex.STEEL, 0.0)
		site.kit._sign(name, eb, site._C + eu * (site._rF + 3.7), Vector3(0, 0, es * 0.8),
			0.0 if es > 0.0 else 180.0)
	return {"fb": fb, "up": up}

## ring A: east from the reactor, around the antipode, back in through
## the generator/assembly wing. Ring B: both directions out of the
## atrium, meeting at the cockpit, swallowing the old bunk end cap.
func _rings() -> void:
	# --- ring A east: reactor far wall -> DUDE A.I -> cockpit ---
	_hall(0, 1.621, 2.47, [[1.75, 1.0], [2.02, -1.0]])
	var tr := _ring_room(0, 1.75, 1.0, "TAPE ARCHIVE", 2)
	site.fittings._dress_tape(tr)
	var nf := _ring_room(0, 2.02, -1.0, "NOODLE FARM", 1)
	site.fittings._dress_farm(nf)
	site._vp["tape"] = tr["vents"]
	site._vp["farm"] = nf["vents"]
	var ai := _big_room(0, 2.685, 13.3, 7.0, 7.0, "DUDE A.I.", [[5, -1.0]])
	site.services._svc_node(Transform3D(site.kit._fr(2.685), site._C + site.kit._pdir(2.685) * site._rF),
		Vector3(3.4, 0, 3.4), "bounty",
		"A.I. CONTRACTS: BIG HAULS, BIG COIN. 80 POWER", Color("#66ff99"))
	site.set_meta("ai_room_a", 2.685)
	site.bridge._dress_ai()
	site._e_pts["ai"] = Transform3D(site.kit._fr(2.8033), site._C + site.kit._pdir(2.8033) * (site._rF - 0.25))\
		.translated_local(Vector3(-8.5, 0, 0)).origin
	# --- ring A west: cockpit -> server hall 2 -> generator wing ---
	_hall(0, 3.383, 3.63, [])
	var s2 := _big_room(0, 3.775, 9.0, 8.0, 6.5, "SERVER HALL 2")
	site.set_meta("server2_a", 3.775)
	# the second server farm, opposite side of the planet from the first
	for rr in 7:
		var a_r: float = 3.775 + (-6.6 + 2.2 * float(rr)) / site._rF
		for rx in [-5.5, -1.8, 1.8, 5.5]:
			site.fittings._rack(site.kit._fr(a_r), site.kit._pdir(a_r), site._rF, Vector3(float(rx), 0, 0),
				signf(float(rx)), float(rr) * 0.7 + float(rx) * 0.27)
	site.comms._chatter(Transform3D(site.kit._fr(3.775), site._C + site.kit._pdir(3.775) * (site._rF + 2.0)).origin,
		211, -6.0)
	site.comms._chatter(Transform3D(site.kit._fr(3.72), site._C + site.kit._pdir(3.72) * (site._rF + 2.0)) \
		.translated_local(Vector3(5.0, 0, 0)).origin, 212, -7.0)
	# aT: exact centre of hall segment 1 -- the second top-floor airlock
	# sits here, opposite side of the planet from the atrium's
	var aT := 3.92 + 2.3 / site._rF + (((5.172 - 3.92) * site._rF - 4.6) / 17.0) / site._rF
	_hall(0, 3.92, 5.172, [[4.35, -1.0], [4.75, 1.0], [aT, 1.0]])
	var tfb := site.kit._fr(aT)
	site.tunnels._airlock(Transform3D(tfb * Basis(Vector3(0, 1, 0), PI * 0.5),
		Transform3D(tfb, site._C + site.kit._pdir(aT) * site._rF)
		.translated_local(Vector3(3.05, 0, 0)).origin))
	var tawx := Transform3D(tfb, site._C + site.kit._pdir(aT) * (site._rF + 2.25))
	site.kit._plate(Vector3(0.5, 5.5, 1.2), tawx, Vector3(3.05, 0, 1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 1.2), tawx, Vector3(3.05, 0, -1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 1.95, 3.1), tawx, Vector3(3.05, 1.8, 0), MainframeComplex.STEEL, 0.0)
	var st9 := _ring_room(0, 4.35, -1.0, "STORAGE", 1)
	site.fittings._dress_storage(st9)
	var wk := _ring_room(0, 4.75, 1.0, "WORKSHOP", 2)
	site.fittings._dress_workshop(wk)
	site._vp["storage"] = st9["vents"]
	site._vp["workshop"] = wk["vents"]
	# --- ring A northwest: assembly -> atrium (the old crawl tube is
	# now a real hallway; ventilation becomes a secret system) ---
	# aN: segment-4 centre -- the LOBBY's airlock, twenty meters from
	# the atrium's back door, +side facing true void
	var aN := 5.682 + 2.3 / site._rF + (((6.185 - 5.682) * site._rF - 4.6) / 7.0) \
		/ site._rF * 4.0
	_hall(0, 5.682, 6.185, [[aN, 1.0]])
	var nfb := site.kit._fr(aN)
	site.tunnels._airlock(Transform3D(nfb * Basis(Vector3(0, 1, 0), PI * 0.5),
		Transform3D(nfb, site._C + site.kit._pdir(aN) * site._rF)
		.translated_local(Vector3(3.05, 0, 0)).origin))
	var nawx := Transform3D(nfb, site._C + site.kit._pdir(aN) * (site._rF + 2.25))
	site.kit._plate(Vector3(0.5, 5.5, 1.2), nawx, Vector3(3.05, 0, 1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 1.2), nawx, Vector3(3.05, 0, -1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 1.95, 3.1), nawx, Vector3(3.05, 1.8, 0), MainframeComplex.STEEL, 0.0)
	site.kit._sign("AIRLOCK", nfb, site._C + site.kit._pdir(aN) * (site._rF + 3.6),
		Vector3(2.5, 0, 0), -90.0)
	# --- ring B east: atrium +X -> medbay/gym/archive -> cockpit ---
	# aE: exact centre of ring B east segment 15 -- the FIRST top-floor
	# airlock lives here, facing real void (its old atrium spot opened
	# into the northwest hallway with the elevator parked on top of it)
	var aE := 0.098 + 2.3 / site._rF + (((2.897 - 0.098) * site._rF - 4.6) / 40.0) \
		/ site._rF * 15.0
	_hall(1, 0.098, 2.897, [[0.75, -1.0], [1.5, 1.0], [1.92, 1.0],
		[2.3, -1.0], [aE, -1.0]])
	var efb := site.kit._abas9(1, aE)
	site.tunnels._airlock(Transform3D(efb * Basis(Vector3(0, 1, 0), -PI * 0.5),
		Transform3D(efb, site._C + site.kit._aup9(1, aE) * site._rF)
		.translated_local(Vector3(-3.05, 0, 0)).origin))
	var eawx := Transform3D(efb, site._C + site.kit._aup9(1, aE) * (site._rF + 2.25))
	site.kit._plate(Vector3(0.5, 5.5, 1.2), eawx, Vector3(-3.05, 0, 1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 1.2), eawx, Vector3(-3.05, 0, -1.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 1.95, 3.1), eawx, Vector3(-3.05, 1.8, 0), MainframeComplex.STEEL, 0.0)
	var mb := _ring_room(1, 0.75, -1.0, "MEDBAY", 2)
	site.fittings._dress_medbay(mb)
	var gy := _ring_room(1, 1.5, 1.0, "GYMNASIUM", 2)
	site.fittings._dress_gym(gy)
	site.water._grand_aquarium(1.92)
	var ar := _ring_room(1, 2.3, -1.0, "ARCHIVE", 2)
	site.fittings._dress_archive(ar)
	site._vp["medbay"] = mb["vents"]
	site._vp["gym"] = gy["vents"]
	site._vp["archive"] = ar["vents"]
	# --- ring B west: cockpit -> kitchen/trophy hall -> bunk wing ---
	_hall(1, 3.383, 5.831, [[4.0, 1.0], [4.8, -1.0]])
	var kt := _ring_room(1, 4.0, 1.0, "KITCHEN", 2)
	site.fittings._dress_kitchen(kt)
	var tp := _ring_room(1, 4.8, -1.0, "TROPHY HALL", 1)
	site.fittings._dress_trophy(tp)
	site._vp["kitchen"] = kt["vents"]
	site._vp["trophy"] = tp["vents"]
	site.bridge._cockpit_shell()
	site.bridge._cockpit_dress()

## One Death-Star side room off deck segment i, on side s. Shell +
## door aligned to the deck doorway, then themed contents.
func _side_room(i: int, s: float, kind: String) -> void:
	var a := site._a0 + site._step * float(i)
	var fb := site.kit._fr(a)
	var up := site.kit._pdir(a)
	var cx := s * 9.6
	var wxf := Transform3D(fb, site._C + up * (site._rF + 2.5))
	if kind != "LAB":
		# standard one-room shell (flat floor is fine at this depth)
		site.kit._plate(Vector3(8.6, 0.5, 9.6), Transform3D(fb, site._C + up * (site._rF - 0.25)),
			Vector3(cx, 0, 0), MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(8.6, 0.5, 9.6), Transform3D(fb, site._C + up * (site._rF + 5.25)),
			Vector3(cx, 0, 0), MainframeComplex.DARK, 0.0)
		if kind == "CARGO BAY":
			site.kit._plate(Vector3(0.5, 5.5, 2.8), wxf, Vector3(s * 13.65, 0, 0), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 5.5, 3.4), wxf, Vector3(s * 13.65, 0, 3.1), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 5.5, 1.0), wxf, Vector3(s * 13.65, 0, -4.3), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 2.65, 2.4), wxf, Vector3(s * 13.65, 1.425, -2.6), MainframeComplex.STEEL, 0.0)
			site._e_pts["cargo"] = Transform3D(fb, site._C + up * (site._rF - 0.25)) \
				.translated_local(Vector3(s * 14.9, 0, -2.6)).origin
		else:
			site.kit._plate(Vector3(0.5, 5.5, 9.6), wxf, Vector3(s * 13.65, 0, 0), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(8.6, 5.5, 0.5), wxf, Vector3(cx, 0, 4.55), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(8.6, 5.5, 0.5), wxf, Vector3(cx, 0, -4.55), MainframeComplex.STEEL, 0.0)
		var rl := MeshInstance3D.new()
		var rlm := CylinderMesh.new()
		rlm.top_radius = 0.8
		rlm.bottom_radius = 0.8
		rlm.height = 0.08
		rl.mesh = rlm
		rl.material_override = site.kit._femissive(Color("#f2ead8"), 1.9)
		site.add_child(rl)
		rl.global_transform = Transform3D(fb, site._C + up * (site._rF + 4.95))
		rl.translate_object_local(Vector3(cx, 0, 0))
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(s * 5.55, 0, 3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 3.6), wxf, Vector3(s * 5.55, 0, -3.0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 1.4, 2.4), wxf, Vector3(s * 5.55, 2.05, 0), MainframeComplex.STEEL, 0.0)
	match kind:
		"LAB":
			site.lab._room_lab(a, signf(cx))
		"AQUARIUM":
			site.water._room_aquarium(fb, up, cx, s)
		"MAP ROOM":
			site.fittings._room_map(fb, up, cx)
		"CARGO BAY":
			site.fittings._room_cargo(fb, up, cx)

## ---- SERVICE WING: assembly hall + generator hall, now fronted by
## the ring's northwest hallway (the crawl tube is gone -- ventilation
## became a separate secret system) ----
func _service_wing() -> void:
	# ASSEMBLY HALL
	var ah2 := -(site._a0 + site._step * 6.0 + (2.5 + 7.5) / site._rF)
	var hb2 := site.kit._fr(ah2)
	var hup2 := site.kit._pdir(ah2)
	site.kit._arc_floor(ah2, 22.6, 15.4, site._rF - 0.25, 0.0)
	site.kit._arc_floor(ah2, 22.6, 15.4, site._rF + 9.25, 0.0)
	var awx2 := Transform3D(hb2, site._C + hup2 * (site._rF + 4.5))
	# +Z wall: a REAL 2.4x3.0 doorway to the northwest hallway (the old
	# crawl-hatch entrance is history)
	site.kit._plate(Vector3(10.1, 9.5, 0.5), awx2, Vector3(6.25, 0, 7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(10.1, 9.5, 0.5), awx2, Vector3(-6.25, 0, 7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(2.4, 6.25, 0.5), awx2, Vector3(0, 1.625, 7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(10.0, 9.5, 0.5), awx2, Vector3(6.3, 0, -7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(10.0, 9.5, 0.5), awx2, Vector3(-6.3, 0, -7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(2.6, 6.25, 0.5), awx2, Vector3(0, 1.625, -7.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 9.5, 14.6), awx2, Vector3(11.3, 0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 9.5, 14.6), awx2, Vector3(-11.3, 0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(7.0, 0.7, 5.0), Transform3D(hb2, site._C + hup2 * (site._rF + 0.35)),
		Vector3(-5.0, 0, 2.0), Color("#20262e"), 0.0)
	var hd := MeshInstance3D.new()
	var hdm := BoxMesh.new()
	hdm.size = Vector3(1.7, 1.7, 1.7)
	hd.mesh = hdm
	hd.material_override = Surfaces.metal(MainframeComplex.STEEL)
	site.add_child(hd)
	hd.global_transform = Transform3D(hb2, site._C + hup2 * (site._rF + 1.6))
	hd.translate_object_local(Vector3(-5.0, 0, 2.0))
	var hpanel := MeshInstance3D.new()
	var hpm2 := BoxMesh.new()
	hpm2.size = Vector3(1.1, 1.1, 0.1)
	hpanel.mesh = hpm2
	hpanel.material_override = site.kit._femissive(MainframeComplex.AMBER.darkened(0.3), 0.9)
	site.add_child(hpanel)
	hpanel.global_transform = Transform3D(hb2, site._C + hup2 * (site._rF + 1.5))
	hpanel.translate_object_local(Vector3(-3.9, 0, 2.9))
	hpanel.rotate_object_local(Vector3(0, 1, 0), 0.6)
	for rl2 in [-3.0, 3.0]:
		site.kit._deco_box(Vector3(0.35, 0.35, 13.6),
			Transform3D(hb2, site._C + hup2 * (site._rF + 8.4)), Vector3(rl2, 0, 0),
			MainframeComplex.STEEL, 0.0)
	site.kit._deco_box(Vector3(6.6, 0.4, 0.4), Transform3D(hb2, site._C + hup2 * (site._rF + 8.1)),
		Vector3(0, 0, -1.5), MainframeComplex.STEEL, 0.0)
	site.kit._deco_box(Vector3(0.08, 2.6, 0.08), Transform3D(hb2, site._C + hup2 * (site._rF + 6.7)),
		Vector3(0, 0, -1.5), Color("#4a5266"), 0.0)
	site.kit._deco_box(Vector3(0.5, 0.5, 0.5), Transform3D(hb2, site._C + hup2 * (site._rF + 5.2)),
		Vector3(0, 0, -1.5), MainframeComplex.AMBER, 1.2)
	for cs2 in [[7.5, -4.0, 2], [7.5, 0.5, 1], [7.5, 4.0, 3]]:
		for lv2 in int(cs2[2]):
			site.kit._plate(Vector3(1.4, 1.4, 1.4),
				Transform3D(hb2, site._C + hup2 * (site._rF + 0.7 + 1.42 * float(lv2))),
				Vector3(float(cs2[0]), 0, float(cs2[1])), Color("#242a32"), 0.0)
			site.kit._deco_box(Vector3(1.44, 0.1, 1.44),
				Transform3D(hb2, site._C + hup2 * (site._rF + 1.32 + 1.42 * float(lv2))),
				Vector3(float(cs2[0]), 0, float(cs2[1])), MainframeComplex.AMBER, 1.2)
	for lb2 in [-3.5, 3.5]:
		site.kit._deco_box(Vector3(4.0, 0.08, 0.6),
			Transform3D(hb2, site._C + hup2 * (site._rF + 8.85)), Vector3(lb2, 0, 3.0),
			Color("#f2ead8"), 2.2)
	site.kit._sign("ASSEMBLY", hb2, site._C + hup2 * (site._rF + 6.4), Vector3(0, 0, 6.9), 180.0)
	site.services._svc_node(Transform3D(hb2, site._C + hup2 * site._rF),
		Vector3(4.6, 0, 4.2), "print",
		"FABRICATOR: PARTS PACK. 60 POWER", Color("#7df9ff"))
	site.kit._sign("GENERATOR", hb2, site._C + hup2 * (site._rF + 4.6), Vector3(0, 0, -6.9), 0.0)
	site.comms._chatter(Transform3D(hb2, site._C + hup2 * (site._rF + 2.0)).origin, 31, -10.0)
	# GENERATOR HALL
	var ag2 := ah2 - (7.3 + 8.55) / site._rF
	var gb2 := site.kit._fr(ag2)
	var gup2 := site.kit._pdir(ag2)
	site.kit._arc_floor(ag2, 16.6, 17.4, site._rF - 0.25, 0.0)
	site.kit._arc_floor(ag2, 16.6, 17.4, site._rF + 8.25, 0.0)
	var gwx2 := Transform3D(gb2, site._C + gup2 * (site._rF + 4.0))
	site.kit._plate(Vector3(7.0, 8.5, 0.5), gwx2, Vector3(4.8, 0, 8.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(7.0, 8.5, 0.5), gwx2, Vector3(-4.8, 0, 8.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(2.6, 5.25, 0.5), gwx2, Vector3(0, 1.875, 8.3), MainframeComplex.STEEL, 0.0)
	# -Z wall: doorway continuing the ring hallway west
	site.kit._plate(Vector3(7.1, 8.5, 0.5), gwx2, Vector3(4.75, 0, -8.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(7.1, 8.5, 0.5), gwx2, Vector3(-4.75, 0, -8.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(2.4, 5.25, 0.5), gwx2, Vector3(0, 1.625, -8.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 8.5, 16.6), gwx2, Vector3(8.3, 0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 8.5, 16.6), gwx2, Vector3(-8.3, 0, 0), MainframeComplex.STEEL, 0.0)
	for pp in [[-3.5, -2.5], [3.5, -2.5], [0.0, 3.5]]:
		var poff := Vector3(float(pp[0]), 0, float(pp[1]))
		site.kit._plate(Vector3(2.6, 0.6, 2.6), Transform3D(gb2, site._C + gup2 * (site._rF + 0.3)),
			poff, Color("#12161c"), 0.0)
		var pil := MeshInstance3D.new()
		var pim2 := CylinderMesh.new()
		pim2.top_radius = 0.95
		pim2.bottom_radius = 0.95
		pim2.height = 5.4
		pil.mesh = pim2
		var pmat := StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.albedo_color = MainframeComplex.AMBER.darkened(0.4)
		pmat.emission_enabled = true
		pmat.emission = MainframeComplex.AMBER
		pil.material_override = pmat
		site.add_child(pil)
		pil.global_transform = Transform3D(gb2, site._C + gup2 * (site._rF + 3.3))
		pil.translate_object_local(poff)
		site._pulses.append({"mat": pmat, "phase": float(pp[0]) + float(pp[1])})
		var pcb := StaticBody3D.new()
		var pcc := CollisionShape3D.new()
		var pcs := CylinderShape3D.new()
		pcs.radius = 1.15
		pcs.height = 5.4
		pcc.shape = pcs
		pcb.add_child(pcc)
		site.add_child(pcb)
		pcb.global_transform = Transform3D(gb2, site._C + gup2 * (site._rF + 3.3))
		pcb.translate_object_local(poff)
		var pring := MeshInstance3D.new()
		var prm := TorusMesh.new()
		prm.inner_radius = 1.4
		prm.outer_radius = 1.6
		pring.mesh = prm
		pring.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.5)
		site.add_child(pring)
		pring.global_transform = Transform3D(gb2, site._C + gup2 * (site._rF + 0.08))
		pring.translate_object_local(poff)
		site.kit._deco_box(Vector3(0.18, 1.6, 0.18),
			Transform3D(gb2, site._C + gup2 * (site._rF + 6.9)), poff, Color("#4a5266"), 0.0)
	site.kit._sign("GENERATOR HALL", gb2, site._C + gup2 * (site._rF + 5.6), Vector3(0, 0, 8.0), 180.0)
	site.services._svc_node(Transform3D(gb2, site._C + gup2 * site._rF),
		Vector3(5.2, 0, 4.6), "boost",
		"SUIT OVERCLOCK: 5 MIN FAST LEGS. 40 POWER", Color("#b388ff"))
	site.comms._chatter(Transform3D(gb2, site._C + gup2 * (site._rF + 2.0)).origin, 47, -8.0)
