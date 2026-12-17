class_name FacilityRooms
extends Part
## What each room has in it.

var site: MainframeComplex

## one server rack: cabinet, four glowing slits, TWO blinking status
## lights -- every server in the building blinks
func _rack(fbR: Basis, upR: Vector3, rbase: float, off: Vector3,
		fs: float, ph: float) -> void:
	site.kit._plate(Vector3(1.3, 3.4, 1.0), Transform3D(fbR, site._C + upR * (rbase + 1.7)),
		off, Color("#12161c"), 0.0)
	for sl in 4:
		site.kit._deco_box(Vector3(0.06, 0.07, 0.8),
			Transform3D(fbR, site._C + upR * (rbase + 0.7 + 0.65 * float(sl))),
			off + Vector3(-fs * 0.66, 0, 0), Color("#66ff99"), 1.8)
	# EIGHT square status lights per rack -- two columns of four, eight
	# colors, staggered phases. A server wall THINKS out loud.
	for db9 in 8:
		var rdot := MeshInstance3D.new()
		var rdm := BoxMesh.new()
		rdm.size = Vector3(0.13, 0.13, 0.09)
		rdot.mesh = rdm
		var rdmat := StandardMaterial3D.new()
		rdmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var rdc: Color = [MainframeComplex.AMBER, Color("#66ff99"), Color("#ff4444"),
			Color("#7df9ff"), Color("#ff7ce9"), Color("#b388ff"),
			Color("#ffe066"), Color("#7dff5a")][db9]
		rdmat.albedo_color = rdc
		rdmat.emission_enabled = true
		rdmat.emission = rdc
		rdot.material_override = rdmat
		site.add_child(rdot)
		rdot.global_transform = Transform3D(fbR,
			site._C + upR * (rbase + 2.62 + 0.24 * float(db9 % 4)))
		rdot.translate_object_local(off + Vector3(-fs * 0.66, 0,
			0.3 - 0.6 * float(db9 / 4)))
		site._blinks.append({"mat": rdmat, "phase": ph + float(db9) * 0.29})

func _dress_tape(r: Dictionary) -> void:
	# reel-to-reel tape banks: cabinets with two spinning reels each
	for rz in [-3.0, 0.0, 3.0]:
		for rs in [-1.0, 1.0]:
			if rz == 0.0 and rs < 0.0:
				continue   # keep the doorway walk-in clear
			var off := Vector3(float(r["cx"]) + rs * 3.4, 0, rz)
			site.kit._plate(Vector3(1.6, 3.0, 1.0), Transform3D(r["fb"] as Basis,
				site._C + (r["up"] as Vector3) * (site._rF + 1.5)), off, Color("#12161c"), 0.0)
			for rr in [-0.4, 0.4]:
				var reel := MeshInstance3D.new()
				var rm9 := TorusMesh.new()
				rm9.inner_radius = 0.12
				rm9.outer_radius = 0.3
				reel.mesh = rm9
				reel.material_override = Surfaces.metal(Color("#4a5266"))
				site.add_child(reel)
				reel.global_transform = Transform3D(r["fb"] as Basis,
					site._C + (r["up"] as Vector3) * (site._rF + 2.2))
				reel.translate_object_local(off + Vector3(rr, 0, -rs * 0.56))
				reel.rotate_object_local(Vector3(1, 0, 0), PI * 0.5)
				site._spins.append({"node": reel, "rate": 2.0 + rr})
	site.comms._chatter(Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.5)).origin, 131, -10.0)

func _dress_farm(r: Dictionary) -> void:
	# hydroponic noodle troughs: fluid-glow broth, noodle coils growing
	for tz in [-3.0, 3.0]:
		var off := Vector3(float(r["cx"]), 0, tz)
		site.kit._plate(Vector3(7.6, 0.9, 1.6), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.45)), off, Color("#20262e"), 0.0)
		var broth := MeshInstance3D.new()
		var bqm := BoxMesh.new()
		bqm.size = Vector3(7.3, 0.06, 1.3)
		broth.mesh = bqm
		broth.material_override = DatamoshStudio._fluid_material(Color("#ff8a2a"))
		site.add_child(broth)
		broth.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.93))
		broth.translate_object_local(off)
		for nx in 4:
			var coil := MeshInstance3D.new()
			var cm9 := TorusMesh.new()
			cm9.inner_radius = 0.1
			cm9.outer_radius = 0.24
			coil.mesh = cm9
			coil.material_override = Surfaces.plaster(Color("#f2e3b0"))
			site.add_child(coil)
			coil.global_transform = Transform3D(r["fb"] as Basis,
				site._C + (r["up"] as Vector3) * (site._rF + 1.0))
			coil.translate_object_local(off + Vector3(-2.7 + 1.8 * float(nx), 0, 0))
		site.kit._deco_box(Vector3(7.6, 0.08, 0.5), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 3.9)), off, Color("#ffe9c9"), 2.4)

func _dress_storage(r: Dictionary) -> void:
	for st in [[Vector3(-2.6, 0, -2.8), 2], [Vector3(-2.6, 0, 1.8), 3],
			[Vector3(2.4, 0, -2.2), 1], [Vector3(2.4, 0, 2.6), 2],
			[Vector3(-2.6, 0, 3.4), 1]]:
		var base: Vector3 = st[0]
		for lv in int(st[1]):
			site.kit._plate(Vector3(1.4, 1.4, 1.4), Transform3D(r["fb"] as Basis,
				site._C + (r["up"] as Vector3) * (site._rF + 0.7 + 1.42 * float(lv))),
				Vector3(float(r["cx"]) + base.x, 0, base.z), Color("#242a32"), 0.0)
			site.kit._deco_box(Vector3(1.44, 0.1, 1.44), Transform3D(r["fb"] as Basis,
				site._C + (r["up"] as Vector3) * (site._rF + 1.32 + 1.42 * float(lv))),
				Vector3(float(r["cx"]) + base.x, 0, base.z), MainframeComplex.AMBER, 1.2)

func _dress_workshop(r: Dictionary) -> void:
	# workbench, tool wall, and a drone torso somebody never finished
	site.kit._plate(Vector3(6.4, 1.0, 1.4), Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 0.5)),
		Vector3(float(r["cx"]), 0, -3.4), Color("#20262e"), 0.0)
	for tx in 5:
		site.kit._deco_box(Vector3(0.12, 0.5 + 0.2 * float(tx % 3), 0.12),
			Transform3D(r["fb"] as Basis, site._C + (r["up"] as Vector3) * (site._rF + 2.4)),
			Vector3(float(r["cx"]) - 2.0 + 1.0 * float(tx), 0, -4.2),
			Color("#4a5266"), 0.0)
	var tors := MeshInstance3D.new()
	var tm9 := BoxMesh.new()
	tm9.size = Vector3(0.42, 0.3, 0.42)
	tors.mesh = tm9
	tors.material_override = Surfaces.metal(MainframeComplex.STEEL)
	site.add_child(tors)
	tors.global_transform = Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.15))
	tors.translate_object_local(Vector3(float(r["cx"]), 0, -3.4))
	site.comms._chatter(Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.0)).origin, 151, -12.0)

func _dress_medbay(r: Dictionary) -> void:
	for bz in [-2.2, 2.2]:
		site.kit._plate(Vector3(2.6, 0.7, 1.4), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.35)),
			Vector3(float(r["cx"]) - 1.6, 0, bz), Color("#cfd8d4"), 0.0)
		site.kit._deco_box(Vector3(2.4, 0.12, 1.2), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.76)),
			Vector3(float(r["cx"]) - 1.6, 0, bz), Color("#f2ead8"), 0.5)
	# the cross, in glowing white -- meaningful, universal
	site.kit._deco_box(Vector3(0.3, 1.2, 0.1), Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 3.0)),
		Vector3(float(r["cx"]) + 4.2, 0, 0), Color("#f2ead8"), 2.2)
	site.kit._deco_box(Vector3(1.2, 0.3, 0.1), Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 3.0)),
		Vector3(float(r["cx"]) + 4.2, 0, 0), Color("#f2ead8"), 2.2)
	site.kit._plate(Vector3(5.0, 0.1, 0.6), Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.15)),
		Vector3(float(r["cx"]), 0, 3.9), Color("#20262e"), 0.0)
	for fx in 3:
		var flask := MeshInstance3D.new()
		var fm9 := SphereMesh.new()
		fm9.radius = 0.14
		fm9.height = 0.28
		flask.mesh = fm9
		flask.material_override = site.kit._femissive(
			[Color("#66ff99"), Color("#7df9ff"), Color("#ff66aa")][fx], 1.6)
		site.add_child(flask)
		flask.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 1.35))
		flask.translate_object_local(Vector3(float(r["cx"]) - 1.8 + 1.8 * float(fx), 0, 3.9))

func _dress_gym(r: Dictionary) -> void:
	# grav rings to hop through and dumbbell stacks -- dude fitness
	for gz in [-2.6, 0.0, 2.6]:
		var gr9 := MeshInstance3D.new()
		var gm9 := TorusMesh.new()
		gm9.inner_radius = 0.7
		gm9.outer_radius = 1.0
		gr9.mesh = gm9
		gr9.material_override = site.kit._femissive(Color("#7df9ff"), 1.6)
		site.add_child(gr9)
		gr9.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 1.6))
		gr9.translate_object_local(Vector3(float(r["cx"]) - 2.0, 0, gz))
		gr9.rotate_object_local(Vector3(0, 0, 1), PI * 0.5)
		site._spins.append({"node": gr9, "rate": 0.5 + 0.3 * absf(gz)})
	for dx in 3:
		site.kit._plate(Vector3(0.9, 0.35, 0.35), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.18)),
			Vector3(float(r["cx"]) + 3.6, 0, -3.4 + 1.1 * float(dx)),
			Color("#31384a"), 0.0)

func _dress_archive(r: Dictionary) -> void:
	for sz in [-3.3, -1.7, 1.7, 3.3]:
		site.kit._plate(Vector3(7.0, 3.2, 0.5), Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 1.6)),
			Vector3(float(r["cx"]), 0, sz), Color("#242a32"), 0.0)
		for sh in 3:
			site.kit._deco_box(Vector3(6.6, 0.07, 0.56), Transform3D(r["fb"] as Basis,
				site._C + (r["up"] as Vector3) * (site._rF + 0.8 + 0.9 * float(sh))),
				Vector3(float(r["cx"]), 0, sz), Color("#8a7a4a"), 0.6)
	site.comms._chatter(Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.5)).origin, 171, -14.0)

func _dress_kitchen(r: Dictionary) -> void:
	site.kit._plate(Vector3(6.6, 1.0, 1.3), Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 0.5)),
		Vector3(float(r["cx"]), 0, 3.6), Color("#20262e"), 0.0)
	var pot := MeshInstance3D.new()
	var pm9 := CylinderMesh.new()
	pm9.top_radius = 0.8
	pm9.bottom_radius = 0.7
	pm9.height = 0.9
	pot.mesh = pm9
	pot.material_override = Surfaces.metal(Color("#4a5266"))
	site.add_child(pot)
	pot.global_transform = Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.45))
	pot.translate_object_local(Vector3(float(r["cx"]) - 1.5, 0, 3.6))
	var soup := MeshInstance3D.new()
	var sm9 := CylinderMesh.new()
	sm9.top_radius = 0.72
	sm9.bottom_radius = 0.72
	sm9.height = 0.06
	soup.mesh = sm9
	soup.material_override = DatamoshStudio._fluid_material(Color("#ff8a2a"))
	site.add_child(soup)
	soup.global_transform = Transform3D(r["fb"] as Basis,
		site._C + (r["up"] as Vector3) * (site._rF + 1.88))
	soup.translate_object_local(Vector3(float(r["cx"]) - 1.5, 0, 3.6))
	for bw in 4:
		var bwl := MeshInstance3D.new()
		var bm9 := CylinderMesh.new()
		bm9.top_radius = 0.3
		bm9.bottom_radius = 0.18
		bm9.height = 0.22
		bwl.mesh = bm9
		bwl.material_override = Surfaces.plaster(Color("#e8e2d4"))
		site.add_child(bwl)
		bwl.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 1.15))
		bwl.translate_object_local(Vector3(float(r["cx"]) + 1.2 + 0.8 * float(bw % 2),
			0, 3.6 - 0.4 * float(bw)))

func _dress_trophy(r: Dictionary) -> void:
	# three trophies the dudes actually earned: a noodle, a tetrahedron,
	# an icosahedron. Every shape here MEANS something.
	var shapes: Array = []
	var tn := TorusMesh.new()
	tn.inner_radius = 0.14
	tn.outer_radius = 0.32
	shapes.append(tn)
	shapes.append(MainframeComplex._tetra_mesh(0.34))
	var ic9 := SphereMesh.new()
	ic9.radius = 0.32
	ic9.height = 0.64
	ic9.radial_segments = 5
	ic9.rings = 3
	shapes.append(ic9)
	for pz in 3:
		var off := Vector3(float(r["cx"]) + (-3.4 if pz == 1 else 0.0), 0,
			-2.8 + 2.8 * float(pz))
		var ped := MeshInstance3D.new()
		var pdm := CylinderMesh.new()
		pdm.top_radius = 0.4
		pdm.bottom_radius = 0.55
		pdm.height = 1.1
		ped.mesh = pdm
		ped.material_override = Surfaces.metal(Color("#20262e"))
		site.add_child(ped)
		ped.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 0.55))
		ped.translate_object_local(off)
		var tro := MeshInstance3D.new()
		tro.mesh = shapes[pz]
		tro.material_override = site.kit._femissive(Color("#ffd700"), 1.8)
		site.add_child(tro)
		tro.global_transform = Transform3D(r["fb"] as Basis,
			site._C + (r["up"] as Vector3) * (site._rF + 1.55))
		tro.translate_object_local(off)
		site._spins.append({"node": tro, "rate": 0.6})

func _room_map(fb: Basis, up: Vector3, cx: float) -> void:
	# a STATIC hologram of the actual Dude system, built from the live
	# Universe registry -- real relative positions, and YOU ARE HERE
	var ped := MeshInstance3D.new()
	var pdm := CylinderMesh.new()
	pdm.top_radius = 1.3
	pdm.bottom_radius = 1.6
	pdm.height = 0.8
	ped.mesh = pdm
	ped.material_override = Surfaces.metal(Color("#20262e"))
	site.add_child(ped)
	ped.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.4))
	ped.translate_object_local(Vector3(cx, 0, 0))
	var ring := MeshInstance3D.new()
	var rgm := TorusMesh.new()
	rgm.inner_radius = 1.5
	rgm.outer_radius = 1.66
	ring.mesh = rgm
	ring.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.6)
	site.add_child(ring)
	ring.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.84))
	ring.translate_object_local(Vector3(cx, 0, 0))
	# TRUE-layout hologram: real relative positions, planet sizes to
	# scale against each other, each mini planet wearing its REAL
	# surface material, and a transparent projection ray feeding each
	# one from the pedestal
	var holo := Transform3D(fb, site._C + up * (site._rF + 2.5))
	var maxd := 1.0
	var maxr := 1.0
	var dude_bodies: Array = []
	for db in Universe.bodies:
		if (db.center as Vector3).length() < 13500.0 * Universe.world_scale:
			dude_bodies.append(db)
			maxd = maxf(maxd, (db.center as Vector3).length())
			maxr = maxf(maxr, float(db.radius))
	var k := 3.0 / maxd
	var k2 := 0.42 / maxr
	var apex := Transform3D(fb, site._C + up * (site._rF + 0.9))\
		.translated_local(Vector3(cx, 0, 0)).origin
	var raymat := StandardMaterial3D.new()
	raymat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	raymat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	raymat.albedo_color = Color(0.5, 0.85, 1.0, 0.09)
	raymat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for db in dude_bodies:
		var pmat9: Material = null
		if db.node != null:
			for pc9 in (db.node as Node).get_children():
				if pc9 is MeshInstance3D:
					pmat9 = (pc9 as MeshInstance3D).material_override
					break
		var g := MeshInstance3D.new()
		var gm9 := SphereMesh.new()
		gm9.radius = maxf(float(db.radius) * k2, 0.05)
		gm9.height = gm9.radius * 2.0
		g.mesh = gm9
		g.material_override = pmat9 if pmat9 != null else \
			site.kit._femissive((db.color as Color).lightened(0.15), 1.4)
		site.add_child(g)
		g.global_transform = holo
		g.translate_object_local(Vector3(cx, 0.6, 0) + (db.center as Vector3) * k)
		site._spins.append({"node": g, "rate": 0.4})
		# the projection ray: a thin transparent beam from the pedestal
		var rayv := g.global_position - apex
		var raylen := rayv.length()
		if raylen > 0.2:
			var ray := MeshInstance3D.new()
			var rym := CylinderMesh.new()
			rym.top_radius = 0.035
			rym.bottom_radius = 0.012
			rym.height = raylen
			ray.mesh = rym
			ray.material_override = raymat
			site.add_child(ray)
			var ry := rayv.normalized()
			var rx9 := ry.cross(up)
			if rx9.length() < 0.01:
				rx9 = ry.cross(fb.x)
			rx9 = rx9.normalized()
			ray.global_transform = Transform3D(
				Basis(rx9, ry, rx9.cross(ry)).orthonormalized(),
				apex + ry * raylen * 0.5)
		if db.name == "Big Computer":
			var mk := MeshInstance3D.new()
			var mkm := TorusMesh.new()
			mkm.inner_radius = gm9.radius + 0.1
			mkm.outer_radius = gm9.radius + 0.2
			mk.mesh = mkm
			mk.material_override = site.kit._femissive(MainframeComplex.AMBER, 2.2)
			site.add_child(mk)
			mk.global_transform = g.global_transform
			var yah := Label3D.new()
			yah.text = "YOU ARE HERE"
			yah.font_size = 30
			yah.pixel_size = 0.006
			yah.modulate = MainframeComplex.AMBER
			yah.outline_size = 8
			yah.outline_modulate = Color(0, 0, 0, 0.9)
			yah.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			site.add_child(yah)
			yah.global_position = g.global_position + up * 0.55
	site.kit._sign("SYSTEM MAP // TO SCALE", fb, site._C + up * (site._rF + 3.7),
		Vector3(cx, 0, -4.2), 0.0)

func _room_cargo(fb: Basis, up: Vector3, cx: float) -> void:
	# crate stacks in neat rows -- somebody inventoried these once
	for st in [[Vector3(-2.4, 0, -2.6), 2], [Vector3(-2.4, 0, 0.4), 1],
			[Vector3(-2.4, 0, 2.8), 3], [Vector3(2.2, 0, -2.2), 1],
			[Vector3(2.2, 0, 1.6), 2]]:
		var base: Vector3 = st[0]
		for lv in int(st[1]):
			site.kit._plate(Vector3(1.4, 1.4, 1.4),
				Transform3D(fb, site._C + up * (site._rF + 0.7 + 1.42 * float(lv))),
				Vector3(cx + base.x, 0, base.z), Color("#242a32"), 0.0)
			site.kit._deco_box(Vector3(1.44, 0.1, 1.44),
				Transform3D(fb, site._C + up * (site._rF + 1.32 + 1.42 * float(lv))),
				Vector3(cx + base.x, 0, base.z), MainframeComplex.AMBER, 1.2)
	site.kit._sign("CARGO BAY // MANIFEST LOST", fb, site._C + up * (site._rF + 3.7),
		Vector3(cx, 0, 4.2), 180.0)

func _console(fb: Basis, up: Vector3, s: float) -> void:
	var bxf := Transform3D(fb, site._C + up * (site._rF + 0.52))
	site.kit._plate(Vector3(1.1, 1.05, 2.4), bxf, Vector3(s * 4.35, 0, 0), Color("#12161c"), 0.0)
	var pan := MeshInstance3D.new()
	pan.mesh = IcosaColony._cham_mesh(0.95, 0.05, 2.45, 0.22)
	pan.material_override = site.kit._femissive(MainframeComplex.AMBER.darkened(0.15), 1.5)
	site.add_child(pan)
	pan.global_transform = Transform3D(
		fb * Basis(Vector3(0, 0, 1), deg_to_rad(-s * 28.0)),
		site._C + up * (site._rF + 1.14))
	pan.translate_object_local(Vector3(s * 4.15, 0, 0))
	for bd in 3:
		var dot := MeshInstance3D.new()
		var dm9 := BoxMesh.new()
		dm9.size = Vector3(0.1, 0.03, 0.1)
		dot.mesh = dm9
		var dmat := StandardMaterial3D.new()
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var dc: Color = [Color("#66ff99"), MainframeComplex.AMBER, Color("#ff4444")][bd]
		dmat.albedo_color = dc
		dmat.emission_enabled = true
		dmat.emission = dc
		dot.material_override = dmat
		dot.position = Vector3(0.25, 0.05, -0.7 + 0.7 * float(bd))
		pan.add_child(dot)
		site._blinks.append({"mat": dmat, "phase": randf() * TAU})

## ==================== THE HOLLOW: things worth flying to ============
## The void between the facility and the crust is a place now: salvage
## pods with one-time loot, crust taps that drip uranium, a derelict
## freighter, and a shrine that knows about the monoliths. Every POI
## carries a blinking beacon so a jetpack can hunt them by light.

## the NOODLE BOWL ROOM, at the very bottom of the network
func _noodle_room(dir: Vector3, r: float, door_from: Vector3) -> Vector3:
	var bb := site.kit._bup(dir)
	var xf0 := Transform3D(bb, site._C + dir * r)
	var back := (door_from - xf0.origin).normalized()
	var norms: Array = [Vector3(1, 0, 0), Vector3(-1, 0, 0),
		Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var bestf := 0
	var bestd := -2.0
	for f in 4:
		if (bb * (norms[f] as Vector3)).dot(back) > bestd:
			bestd = (bb * (norms[f] as Vector3)).dot(back)
			bestf = f
	site.kit._plate(Vector3(9.7, 0.5, 9.7), xf0, Vector3(0, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(9.7, 0.5, 9.7), xf0, Vector3(0, 4.35, 0), MainframeComplex.DARK, 0.0)
	for f in 4:
		var nl: Vector3 = norms[f]
		var side := Vector3(0, 0, 1) if absf(nl.x) > 0.5 else Vector3(1, 0, 0)
		var woff: Vector3 = nl * 4.6 + Vector3(0, 2.05, 0)
		if f == bestf:
			site.kit._plate(Vector3(0.5, 4.6, 3.3) if absf(nl.x) > 0.5
				else Vector3(3.3, 4.6, 0.5), xf0, woff + side * 3.2, MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 4.6, 3.3) if absf(nl.x) > 0.5
				else Vector3(3.3, 4.6, 0.5), xf0, woff - side * 3.2, MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(0.5, 1.6, 2.6) if absf(nl.x) > 0.5
				else Vector3(2.6, 1.6, 0.5), xf0, woff + Vector3(0, 1.55, 0),
				MainframeComplex.STEEL, 0.0)
		else:
			site.kit._plate(Vector3(0.5, 4.6, 9.7) if absf(nl.x) > 0.5
				else Vector3(9.7, 4.6, 0.5), xf0, woff, MainframeComplex.STEEL, 0.0)
	var bowl := MeshInstance3D.new()
	var bwm2 := CylinderMesh.new()
	bwm2.top_radius = 1.6
	bwm2.bottom_radius = 0.9
	bwm2.height = 1.0
	bowl.mesh = bwm2
	bowl.material_override = Surfaces.plaster(Color("#e8e2d4"))
	site.add_child(bowl)
	bowl.global_transform = xf0.translated_local(Vector3(0, 0.5, 0))
	var sauce := MeshInstance3D.new()
	var scm := CylinderMesh.new()
	scm.top_radius = 1.45
	scm.bottom_radius = 1.45
	scm.height = 0.08
	sauce.mesh = scm
	sauce.material_override = DatamoshStudio._fluid_material(Color("#ff8a2a"))
	site.add_child(sauce)
	sauce.global_transform = xf0.translated_local(Vector3(0, 1.02, 0))
	for nd in 3:
		var nood := MeshInstance3D.new()
		var ndm := TorusMesh.new()
		ndm.inner_radius = 0.25 + 0.22 * float(nd)
		ndm.outer_radius = 0.45 + 0.22 * float(nd)
		nood.mesh = ndm
		nood.material_override = Surfaces.plaster(Color("#f2e3b0"))
		site.add_child(nood)
		nood.global_transform = xf0.translated_local(
			Vector3(0, 1.14 + 0.05 * float(nd), 0))
		nood.rotate_object_local(Vector3(1, 0, 0), 0.06 * float(nd))
	for ch2 in [-0.3, 0.3]:
		var stick := MeshInstance3D.new()
		var stm3 := BoxMesh.new()
		stm3.size = Vector3(0.06, 0.06, 1.6)
		stick.mesh = stm3
		stick.material_override = Surfaces.plaster(Color("#8a5a2a"))
		site.add_child(stick)
		stick.global_transform = xf0.translated_local(Vector3(ch2, 1.35, 0.4))
		stick.rotate_object_local(Vector3(0, 1, 0), ch2)
	site.tunnels._escape_gate(xf0, Vector3(0, 1.3, 3.4))
	site.kit._sign("NOODLE BOWL ROOM", bb, xf0.origin + (bb * Vector3(0, 1, 0)) * 3.4,
		Vector3(0, 0, 0), 180.0)
	var nl9 := MeshInstance3D.new()
	var nlm := CylinderMesh.new()
	nlm.top_radius = 1.0
	nlm.bottom_radius = 1.0
	nlm.height = 0.08
	nl9.mesh = nlm
	nl9.material_override = site.kit._femissive(Color("#fff3d0"), 2.0)
	site.add_child(nl9)
	nl9.global_transform = xf0.translated_local(Vector3(0, 4.0, 0))
	site._net_probes.append(xf0.origin)
	return xf0.translated_local((norms[bestf] as Vector3) * 4.2).origin

## ==================== THE GOLD SUITE (undercroft) ====================
## SPECIAL DUDES ONLY -- relocated from under the bunks, and BIGGER:
## a 15x13 gold hall off the undercroft ring with four oversized bunks.
func _gold_suite() -> void:
	var GOLD := Color("#ffd700")
	var ac := 4.6
	var fb := site.kit._fr(ac)
	var up := site.kit._pdir(ac)
	var xf0 := Transform3D(fb, site._C + up * MainframeComplex.R_LOW)
	site.kit._plate(Vector3(15.4, 0.5, 13.2), xf0, Vector3(-10.2, -0.25, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(15.4, 0.5, 13.2), xf0, Vector3(-10.2, 5.75, 0), MainframeComplex.DARK, 0.0)
	var wxf := Transform3D(fb, site._C + up * (MainframeComplex.R_LOW + 2.75))
	site.kit._plate(Vector3(0.5, 6.5, 5.4), wxf, Vector3(-3.15, 0, 3.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 6.5, 5.4), wxf, Vector3(-3.15, 0, -3.9), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 2.5, 2.4), wxf, Vector3(-3.15, 2.0, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 6.5, 4.6), wxf, Vector3(-17.65, 0, 4.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 6.5, 4.6), wxf, Vector3(-17.65, 0, -4.3), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 3.9, 4.0), wxf, Vector3(-17.65, 1.3, 0), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(15.0, 6.5, 0.5), wxf, Vector3(-10.2, 0, 6.35), MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(15.0, 6.5, 0.5), wxf, Vector3(-10.2, 0, -6.35), MainframeComplex.STEEL, 0.0)
	# gold trim + chandelier ring + rug
	for gw in [[Vector3(14.4, 0.14, 0.14), Vector3(-10.2, -1.3, 6.0)],
			[Vector3(14.4, 0.14, 0.14), Vector3(-10.2, -1.3, -6.0)],
			[Vector3(0.14, 0.14, 12.6), Vector3(-17.3, -1.3, 0)]]:
		site.kit._deco_box(gw[0], wxf, gw[1], GOLD, 1.7)
	var chand := MeshInstance3D.new()
	var chm := TorusMesh.new()
	chm.inner_radius = 2.0
	chm.outer_radius = 2.25
	chand.mesh = chm
	chand.material_override = site.kit._femissive(GOLD, 2.0)
	site.add_child(chand)
	chand.global_transform = xf0.translated_local(Vector3(-10.2, 4.8, 0))
	site._spins.append({"node": chand, "rate": 0.3})
	var rug := MeshInstance3D.new()
	var rugm := CylinderMesh.new()
	rugm.top_radius = 3.2
	rugm.bottom_radius = 3.2
	rugm.height = 0.06
	rug.mesh = rugm
	rug.material_override = site.kit._femissive(Color("#4a1a2e"), 0.2)
	site.add_child(rug)
	rug.global_transform = xf0.translated_local(Vector3(-10.2, 0.03, 0))
	# FOUR oversized gold bunks with grav rings and reading pearls
	for vb in [[-14.2, 3.6], [-14.2, -3.6], [-6.2, 3.6], [-6.2, -3.6]]:
		var gr2 := MeshInstance3D.new()
		var gr2m := TorusMesh.new()
		gr2m.inner_radius = 1.1
		gr2m.outer_radius = 1.7
		gr2.mesh = gr2m
		gr2.material_override = site.kit._femissive(GOLD, 1.8)
		site.add_child(gr2)
		gr2.global_transform = xf0.translated_local(
			Vector3(float(vb[0]), 0.14, float(vb[1])))
		var vbk := MeshInstance3D.new()
		vbk.mesh = IcosaColony._cham_mesh(4.6, 0.55, 2.6, 0.45)
		vbk.material_override = site.kit._femissive(Color("#3a2436"), 0.3)
		site.add_child(vbk)
		vbk.global_transform = xf0.translated_local(
			Vector3(float(vb[0]), 0.95, float(vb[1])))
		var plw := MeshInstance3D.new()
		var plwm := SphereMesh.new()
		plwm.radius = 0.45
		plwm.height = 0.55
		plw.mesh = plwm
		plw.material_override = site.kit._femissive(GOLD.lightened(0.3), 0.7)
		site.add_child(plw)
		plw.global_transform = xf0.translated_local(
			Vector3(float(vb[0]) + 1.6, 1.4, float(vb[1])))
	var vl := MeshInstance3D.new()
	var vlm := CylinderMesh.new()
	vlm.top_radius = 1.2
	vlm.bottom_radius = 1.2
	vlm.height = 0.08
	vl.mesh = vlm
	vl.material_override = site.kit._femissive(Color("#fff3d0"), 2.0)
	site.add_child(vl)
	vl.global_transform = xf0.translated_local(Vector3(-10.2, 5.4, 0))
	site.kit._sign("SPECIAL DUDES ONLY", fb, site._C + up * (MainframeComplex.R_LOW + 3.6),
		Vector3(-2.6, 0, 0), 90.0)
	# the gold-panel breach lives HERE now: a missing wall panel behind
	# the far-left bunk drops into the computer tunnels
	site._e_pts["gold"] = xf0.translated_local(Vector3(-18.6, 1.0, 0)).origin
	site.tunnels._stash(xf0, Vector3(-10.2, 0.45, 4.8), "gold_stash",
		{"coins": 500, "ultima": 2}, "the special dudes tipped well",
		Color("#ffd700"))
	site._net_probes.append(xf0.translated_local(Vector3(-10.2, 1.0, 0)).origin)
