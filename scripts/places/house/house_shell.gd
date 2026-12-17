class_name HouseShell
extends Part
## The outside: walls, roofs, the moonbase and the station.

var house: House

var _rails := {}   # side -> rail node (station kind)

## Shared edges lose their rails: walk one seamless floor.
func _merge_rails() -> void:
	if house.kind != "station":
		return
	var sides := {"x+": Vector3(26, 0, 0), "x-": Vector3(-26, 0, 0),
		"z+": Vector3(0, 0, 26), "z-": Vector3(0, 0, -26)}
	var opp := {"x+": "x-", "x-": "x+", "z+": "z-", "z-": "z+"}
	for h in get_tree().get_nodes_in_group("house"):
		if h == house or not (h is House) or h.kind != "station" \
				or not is_instance_valid(h):
			continue
		for sk in sides:
			var expect: Vector3 = house.global_position + house.global_transform.basis * sides[sk]
			if h.global_position.distance_to(expect) < 4.5:
				_drop_rail(sk)
				h.shell._drop_rail(opp[sk])

func _drop_rail(sk: String) -> void:
	if _rails.has(sk) and is_instance_valid(_rails[sk]):
		_rails[sk].queue_free()
		_rails.erase(sk)

## SPACE STATION PLATFORM: no interior, no gravity, no planet -- just a
## big honest deck floating in the void. Its top face is tagged so
## houses and machines can be built ON it.
func _build_station() -> void:
	var steel := Surfaces.metal(Color("#7d838c"))
	var dark := Surfaces.metal(Color("#3a4048"))
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(26, 1.2, 26)
	deck.mesh = dm
	deck.material_override = steel
	house.add_child(deck)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(26, 1.2, 26)
	col.shape = cs
	house.add_child(col)
	house.set_meta("station_deck", true)
	# deck plating seams
	for gx in range(-2, 3):
		var seam := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.12, 0.06, 26)
		seam.mesh = sm
		seam.position = Vector3(float(gx) * 5.2, 0.63, 0)
		seam.material_override = dark
		house.add_child(seam)
	# UNDERSIDE: this is a SPACE station -- no legs, nothing to stand
	# on. Machinery belly instead: core module, pipe runs, tanks,
	# radiator fins, thruster pods, antenna, running lights.
	var hull := Surfaces.metal(Color("#565c66"))
	var core := MeshInstance3D.new()
	var corem := CylinderMesh.new()
	corem.top_radius = 3.4
	corem.bottom_radius = 2.6
	corem.height = 2.2
	core.mesh = corem
	core.position = Vector3(0, -1.7, 0)
	core.material_override = hull
	house.add_child(core)
	# pipe runs crossing the belly
	for pspec in [[Vector3(0, -0.75, 5.5), 0.0], [Vector3(0, -0.75, -6.5), 0.0],
			[Vector3(6.0, -0.95, 0), 90.0], [Vector3(-5.0, -0.95, 0), 90.0]]:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.22
		pm.bottom_radius = 0.22
		pm.height = 22.0
		pipe.mesh = pm
		pipe.position = pspec[0]
		pipe.rotation_degrees = Vector3(90, float(pspec[1]), 0)
		pipe.material_override = dark
		house.add_child(pipe)
	# equipment modules: boxy machinery bays with vent slats and feed
	# pipes into the deck -- reads as PLANT, not decoration
	for espec2 in [[Vector3(-7.5, -1.35, -7.0), Vector3(4.2, 1.5, 2.6), 0.0],
			[Vector3(8.2, -1.25, 7.6), Vector3(3.2, 1.3, 2.2), 35.0],
			[Vector3(-8.0, -1.15, 6.5), Vector3(2.6, 1.1, 3.0), 0.0]]:
		var bay := Node3D.new()
		bay.position = espec2[0]
		bay.rotation_degrees.y = float(espec2[2])
		house.add_child(bay)
		var bsz: Vector3 = espec2[1]
		var box := MeshInstance3D.new()
		var bxm := BoxMesh.new()
		bxm.size = bsz
		box.mesh = bxm
		box.material_override = Surfaces.metal(Color("#8d95a2"))
		bay.add_child(box)
		# vent slats down the long face
		for vi in 4:
			var slat := MeshInstance3D.new()
			var slm := BoxMesh.new()
			slm.size = Vector3(bsz.x * 0.7, 0.1, 0.06)
			slat.mesh = slm
			slat.position = Vector3(0, -bsz.y * 0.28 + float(vi) * 0.22,
				bsz.z * 0.5 + 0.02)
			slat.material_override = dark
			bay.add_child(slat)
		# feed pipes up into the deck
		for px4 in [-bsz.x * 0.3, bsz.x * 0.3]:
			var fp := MeshInstance3D.new()
			var fpm := CylinderMesh.new()
			fpm.top_radius = 0.14
			fpm.bottom_radius = 0.14
			fpm.height = 1.0
			fp.mesh = fpm
			fp.position = Vector3(px4, bsz.y * 0.5 + 0.4, 0)
			fp.material_override = dark
			bay.add_child(fp)
	# reaction wheel: fat spinning-mass disc in a yoke
	var rw := MeshInstance3D.new()
	var rwm := CylinderMesh.new()
	rwm.top_radius = 1.3
	rwm.bottom_radius = 1.3
	rwm.height = 0.5
	rw.mesh = rwm
	rw.position = Vector3(6.5, -1.6, -7.5)
	rw.rotation_degrees = Vector3(0, 0, 90)
	rw.material_override = Surfaces.metal(Color("#6a7280"))
	house.add_child(rw)
	var yoke := MeshInstance3D.new()
	var ykm := BoxMesh.new()
	ykm.size = Vector3(0.3, 1.2, 3.0)
	yoke.mesh = ykm
	yoke.position = Vector3(6.5, -1.0, -7.5)
	yoke.material_override = dark
	house.add_child(yoke)
	# ribbed conduit tray running the belly edge
	var tray := MeshInstance3D.new()
	var trm := BoxMesh.new()
	trm.size = Vector3(16.0, 0.25, 0.7)
	tray.mesh = trm
	tray.position = Vector3(0, -0.78, 11.0)
	tray.material_override = dark
	house.add_child(tray)
	for ri in range(-3, 4):
		var rib := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(0.18, 0.4, 0.9)
		rib.mesh = rbm
		rib.position = Vector3(float(ri) * 2.4, -0.8, 11.0)
		rib.material_override = Surfaces.metal(Color("#6a7280"))
		house.add_child(rib)
	# corner thruster pods (nozzle down: station-keeping)
	for tx in [-10.5, 10.5]:
		for tz in [-10.5, 10.5]:
			var pod := MeshInstance3D.new()
			var pdm := CylinderMesh.new()
			pdm.top_radius = 0.55
			pdm.bottom_radius = 0.8
			pdm.height = 1.3
			pod.mesh = pdm
			pod.position = Vector3(tx, -1.2, tz)
			pod.material_override = hull
			house.add_child(pod)
			var noz := MeshInstance3D.new()
			var nzm := CylinderMesh.new()
			nzm.top_radius = 0.5
			nzm.bottom_radius = 0.28
			nzm.height = 0.5
			noz.mesh = nzm
			noz.position = Vector3(tx, -2.05, tz)
			noz.material_override = Destructible.make_material(Color("#2a2f38"), 0.15)
			house.add_child(noz)
	# comms antenna hanging down off-center
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.06
	mm.bottom_radius = 0.1
	mm.height = 3.4
	mast.mesh = mm
	mast.position = Vector3(4.5, -2.9, -4.5)
	mast.material_override = dark
	house.add_child(mast)
	var dish := MeshInstance3D.new()
	var dsm := SphereMesh.new()
	dsm.radius = 0.55
	dsm.height = 0.5
	dish.mesh = dsm
	dish.position = Vector3(4.5, -4.6, -4.5)
	dish.material_override = Surfaces.metal(Color("#8d95a2"))
	house.add_child(dish)
	# red running lights on the belly
	for lspec in [Vector3(0, -2.9, 0), Vector3(-10.5, -2.1, 10.5), Vector3(10.5, -2.1, -10.5)]:
		var rl := MeshInstance3D.new()
		var rlm := SphereMesh.new()
		rlm.radius = 0.16
		rlm.height = 0.32
		rl.mesh = rlm
		rl.position = lspec
		rl.material_override = Destructible.make_material(Color("#ff3a2a"), 2.6)
		house.add_child(rl)
	# greeble boxes: conduit junctions, service hatches
	for gspec in [[Vector3(3.0, -0.9, -9.5), Vector3(1.6, 0.6, 1.1)],
			[Vector3(-9.8, -0.8, 2.5), Vector3(1.1, 0.5, 2.2)],
			[Vector3(9.0, -0.85, -2.0), Vector3(2.4, 0.55, 1.3)],
			[Vector3(-2.5, -0.9, 9.8), Vector3(1.2, 0.6, 1.6)]]:
		var gb := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = gspec[1]
		gb.mesh = gbm
		gb.position = gspec[0]
		gb.material_override = dark
		house.add_child(gb)
	# guard rails: ACTUAL railings -- posts every couple meters, a top
	# bar at hip height and a mid bar. One container per side so docked
	# neighbours can drop the shared edge and merge floors seamlessly.
	for espec in [["z+", Vector3(0, 0, 12.9), 0.0],
			["z-", Vector3(0, 0, -12.9), 0.0],
			["x+", Vector3(12.9, 0, 0), 90.0],
			["x-", Vector3(-12.9, 0, 0), 90.0]]:
		var rail := Node3D.new()
		rail.position = espec[1]
		rail.rotation_degrees.y = float(espec[2])
		house.add_child(rail)
		for barspec in [[1.15, 0.09], [0.68, 0.06]]:
			var bar := MeshInstance3D.new()
			var bm3 := BoxMesh.new()
			bm3.size = Vector3(26, float(barspec[1]), float(barspec[1]))
			bar.mesh = bm3
			bar.position = Vector3(0, float(barspec[0]), 0)
			bar.material_override = dark
			rail.add_child(bar)
		for px3 in range(-5, 6):
			var post := MeshInstance3D.new()
			var pm3 := BoxMesh.new()
			pm3.size = Vector3(0.08, 1.15, 0.08)
			post.mesh = pm3
			post.position = Vector3(float(px3) * 2.6, 0.58, 0)
			post.material_override = dark
			rail.add_child(post)
		_rails[espec[0]] = rail
	call_deferred("_merge_rails")
	for bx in [-12.4, 12.4]:
		for bz in [-12.4, 12.4]:
			var bcn := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.22
			bm.height = 0.44
			bcn.mesh = bm
			bcn.position = Vector3(bx, 1.5, bz)
			bcn.material_override = Destructible.make_material(Color("#ffcf40"), 2.2)
			house.add_child(bcn)

# ------------------------------------------------------------- exterior

func _wallmat(c: Color, e := 0.05, surf := Surfaces.PLASTER) -> Material:
	if e > 0.5:
		return Destructible.make_material(c, e)   # glowing things stay glowing
	return Surfaces.mat(surf, c)

func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, e := 0.05) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.position = pos
	mi.material_override = _wallmat(c, e)
	parent.add_child(mi)
	return mi

func _build_exterior() -> void:
	var wall := Color("#c9b8a0")
	var roofc := Color("#7a4a3a")
	match house.kind:
		"box":
			wall = Color("#8a8f96")
		"factory":
			wall = Color("#7a7f88")
			roofc = Color("#4a4f58")
		"tower":
			wall = Color("#3a4452")
		"two_story":
			wall = Color("#d8cbb2")
	var w := 5.0
	var h := 3.4
	match house.kind:
		"two_story":
			h = 6.2
		"factory":
			w = 8.0
			h = 4.5
		"tower":
			w = 4.0
			h = 11.0
		"box":
			w = 3.4
			h = 3.0
		"moonbase":
			w = 7.0
			h = 3.0
	house._w = w
	# FOUNDATION: a deep plug so the house never floats on curvature
	var found := _box(house, Vector3(w + 0.6, 6.0, w + 0.6), Vector3(0, -3.0, 0),
		wall.darkened(0.35))
	house._found = found
	house._fit_foundation.call_deferred()
	# moonbase sits on an engineered metal plug -- bases aren't built on dirt
	found.material_override = Surfaces.metal(Color("#5a6068")) if house.kind == "moonbase" \
		else Surfaces.stone(wall.darkened(0.35))
	# main shell (the moonbase is all domes; it skips the cottage)
	if house.kind != "moonbase":
		_box(house, Vector3(w, h, w), Vector3(0, h * 0.5, 0), wall)
	if house.kind == "tower":
		# glassy bands up the shaft
		for f in int(h / 3.0):
			_box(house, Vector3(w + 0.08, 0.9, w + 0.08),
				Vector3(0, 1.6 + float(f) * 3.0, 0), Color("#6fb6dd"), 0.6)
		_box(house, Vector3(w * 0.5, 1.4, w * 0.5), Vector3(0, h + 0.7, 0), wall.darkened(0.2))
	elif house.kind == "factory":
		# sawtooth roof + stack
		for i in 3:
			_box(house, Vector3(w, 1.2, w / 3.0),
				Vector3(0, h + 0.6, -w / 3.0 + float(i) * (w / 3.0)), roofc)
		var stack := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.3
		sm.bottom_radius = 0.42
		sm.height = 3.0
		stack.mesh = sm
		stack.position = Vector3(w * 0.3, h + 1.5, w * 0.3)
		stack.material_override = _wallmat(Color("#5a5f68"))
		house.add_child(stack)
	elif house.kind == "box":
		# it LOOKS like a machine because it basically is one: grilles,
		# a status stripe, corner trim. no windows. boxes don't gaze.
		var grille := Destructible.make_material(Color("#5a5f66"), 0.08)
		for gy in [0.8, 1.4, 2.0]:
			var gb := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(w * 0.7, 0.12, 0.06)
			gb.mesh = gm
			gb.position = Vector3(0, gy, w * 0.5 + 0.03)
			gb.material_override = grille
			house.add_child(gb)
		_box(house, Vector3(0.6, 0.25, 0.05), Vector3(w * 0.28, 2.5, -w * 0.5 - 0.03),
			Color("#7bffb0"), 1.4)
	elif house.kind == "moonbase":
		pass   # domes are their own roof
	elif true:
		# pitched roof (two slabs)
		for sgn in [-1.0, 1.0]:
			var slab := _box(house, Vector3(w + 0.6, 0.22, w * 0.62),
				Vector3(0, h + w * 0.15, sgn * w * 0.24), roofc)
			slab.rotation_degrees.x = sgn * 32.0   # apex UP. a roof, not a funnel
		# ridge beam capping the apex
		_box(house, Vector3(w + 0.7, 0.16, 0.3), Vector3(0, h + w * 0.31, 0),
			roofc.darkened(0.25))
	if house.kind == "moonbase":
		_moonbase_exterior(w)
	# per-kind exterior dressing: the part that makes it look DESIGNED
	match house.kind:
		"small", "basement":
			# chimney, corner posts, doorstep
			_box(house, Vector3(0.5, 1.6, 0.5), Vector3(w * 0.3, h + 0.7, w * 0.28),
				Color("#8a6a4a"))
			for cxe in [-1.0, 1.0]:
				for cze in [-1.0, 1.0]:
					_box(house, Vector3(0.22, h, 0.22),
						Vector3(cxe * w * 0.5, h * 0.5, cze * w * 0.5),
						wall.darkened(0.3))
			_box(house, Vector3(1.6, 0.18, 0.8), Vector3(0, 0.09, -w * 0.5 - 0.35),
				wall.darkened(0.4))
		"two_story":
			# floor divider band + a little balcony rail up top
			_box(house, Vector3(w + 0.1, 0.22, w + 0.1), Vector3(0, h * 0.5, 0),
				wall.darkened(0.35))
			_box(house, Vector3(1.8, 0.08, 0.5), Vector3(0, h * 0.55, -w * 0.5 - 0.25),
				wall.darkened(0.3))
			for bx in [-0.8, 0.0, 0.8]:
				_box(house, Vector3(0.06, 0.5, 0.06),
					Vector3(bx, h * 0.55 + 0.28, -w * 0.5 - 0.45), wall.darkened(0.4))
			_box(house, Vector3(1.8, 0.06, 0.06),
				Vector3(0, h * 0.55 + 0.55, -w * 0.5 - 0.45), wall.darkened(0.4))
		"tower":
			# entrance canopy + rooftop antenna cluster + base plinth
			_box(house, Vector3(2.2, 0.12, 1.2), Vector3(0, 2.5, -w * 0.5 - 0.55),
				Color("#1c2430"))
			_box(house, Vector3(w + 1.0, 0.5, w + 1.0), Vector3(0, 0.25, 0),
				wall.darkened(0.25))
			for ax in [[-0.6, 1.4], [0.4, 2.0], [0.9, 1.1]]:
				var ant := MeshInstance3D.new()
				var am2 := CylinderMesh.new()
				am2.top_radius = 0.02
				am2.bottom_radius = 0.05
				am2.height = ax[1]
				ant.mesh = am2
				ant.position = Vector3(ax[0], h + 1.4 + ax[1] * 0.5, 0.3)
				ant.material_override = _wallmat(Color("#aab0b8"), 0.4)
				house.add_child(ant)
			var beacon := MeshInstance3D.new()
			var bem := SphereMesh.new()
			bem.radius = 0.09
			bem.height = 0.18
			beacon.mesh = bem
			beacon.position = Vector3(0.4, h + 3.5, 0.3)
			beacon.material_override = _wallmat(Color("#ff4040"), 3.0)
			house.add_child(beacon)
		"factory":
			# side tank, intake pipes, hazard stripes by the door
			var tank := MeshInstance3D.new()
			var tkm := CylinderMesh.new()
			tkm.top_radius = 0.9
			tkm.bottom_radius = 0.9
			tkm.height = 2.6
			tank.mesh = tkm
			tank.position = Vector3(w * 0.5 + 1.0, 1.3, w * 0.2)
			tank.material_override = _wallmat(Color("#8a8f98"))
			house.add_child(tank)
			var pipe := MeshInstance3D.new()
			var ppm := CylinderMesh.new()
			ppm.top_radius = 0.16
			ppm.bottom_radius = 0.16
			ppm.height = 1.6
			pipe.mesh = ppm
			pipe.rotation_degrees.z = 90.0
			pipe.position = Vector3(w * 0.5 + 0.4, 2.2, w * 0.2)
			pipe.material_override = _wallmat(Color("#6a6f78"))
			house.add_child(pipe)
			for hi3 in 4:
				_box(house, Vector3(0.3, 0.3, 0.04),
					Vector3(-1.2 + float(hi3) * 0.32, 0.6, -w * 0.5 - 0.03),
					Color("#ffd166") if hi3 % 2 == 0 else Color("#1c1c24"))
	# door (dark inset) on -Z face
	house._door_pos = Vector3(0, 1.1, -w * 0.5 - 0.05)
	_box(house, Vector3(1.2, 2.2, 0.12), house._door_pos, Color("#3a2c20"), 0.02)
	house._tag = Label3D.new()
	house._tag.font_size = 30
	house._tag.no_depth_test = true
	house._tag.render_priority = 8
	house._tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	house._tag.position = Vector3(0, h + 1.6, 0)
	house._tag.modulate = Color(1, 1, 1, 0.75)
	house._tag.outline_size = 5
	house.add_child(house._tag)
	house.refresh_tag()
	# collider for the shell (also the interact hitbox)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(w, h, w)
	col.shape = cs
	col.position = Vector3(0, h * 0.5, 0)
	house.add_child(col)

## Moonbase shell: gray domes, orange dome windows, an airlock snout.
func _moonbase_exterior(w: float) -> void:
	var gray := Surfaces.metal(Color("#9aa0a8"))
	# THE dome: the whole hab is one big orange dome, like an actual
	# moonbase. it doubles as the screen showing the inside.
	var main_dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = w * 0.62
	dm.height = w * 0.62
	dm.is_hemisphere = true
	main_dome.mesh = dm
	main_dome.position = Vector3(0, 0.1, 0)
	var oplace := StandardMaterial3D.new()
	oplace.albedo_color = Color(1.0, 0.55, 0.15, 0.85)
	oplace.emission_enabled = true
	oplace.emission = Color(1.0, 0.45, 0.1)
	oplace.emission_energy_multiplier = 0.5
	main_dome.material_override = oplace
	house.add_child(main_dome)
	house._mb_dome_out = main_dome
	var ring := MeshInstance3D.new()
	var rm2 := CylinderMesh.new()
	rm2.top_radius = w * 0.64
	rm2.bottom_radius = w * 0.66
	rm2.height = 0.5
	ring.mesh = rm2
	ring.position = Vector3(0, 0.25, 0)
	ring.material_override = gray
	house.add_child(ring)
	for sd in [[-w * 0.55, w * 0.34], [w * 0.55, 0.3 * w]]:
		var d2 := MeshInstance3D.new()
		var dm2 := SphereMesh.new()
		dm2.radius = sd[1]
		dm2.height = sd[1]
		dm2.is_hemisphere = true
		d2.mesh = dm2
		d2.position = Vector3(sd[0], 0.1, 0.2)
		d2.material_override = gray
		house.add_child(d2)
	# the AIRLOCK: cylindrical snout with a round hatch, front and center
	var snout := MeshInstance3D.new()
	var sn := CylinderMesh.new()
	sn.top_radius = 1.0
	sn.bottom_radius = 1.0
	sn.height = 1.6
	snout.mesh = sn
	snout.rotation_degrees.x = 90.0
	snout.position = Vector3(0, 1.1, -w * 0.5 - 0.6)
	snout.material_override = Surfaces.metal(Color("#7a8088"))
	house.add_child(snout)
	var hatch := MeshInstance3D.new()
	var hm2 := CylinderMesh.new()
	hm2.top_radius = 0.7
	hm2.bottom_radius = 0.7
	hm2.height = 0.12
	hatch.mesh = hm2
	hatch.rotation_degrees.x = 90.0
	hatch.position = Vector3(0, 1.1, -w * 0.5 - 1.45)
	hatch.material_override = Surfaces.portal(Color("#ffa040"))
	house.add_child(hatch)

# ------------------------------------------------------------- interior
