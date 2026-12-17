class_name HouseRooms
extends Part
## The inside, and the furniture that comes with it.

var house: House

func _iroom(center: Vector3, size: Vector3, c: Color, e := 0.12, skip: Array = []) -> void:
	var half := size * 0.5
	var wi := -1
	for wspec in [
		[Vector3(size.x, 1, size.z), Vector3(0, -half.y, 0)],
		[Vector3(size.x, 1, size.z), Vector3(0, half.y, 0)],
		[Vector3(1, size.y, size.z), Vector3(-half.x, 0, 0)],
		[Vector3(1, size.y, size.z), Vector3(half.x, 0, 0)],
		[Vector3(size.x, size.y, 1), Vector3(0, 0, -half.z)],
		[Vector3(size.x, size.y, 1), Vector3(0, 0, half.z)],
	]:
		wi += 1
		if wi in skip:
			continue
		var body := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = wspec[0]
		mi.mesh = m
		mi.material_override = house.shell._wallmat(c, e, house._isurf)
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = wspec[0]
		col.shape = bs
		body.add_child(col)
		house._iroot.add_child(body)
		body.global_position = center + wspec[1]
	# big flat walls are boring: baseboards, crown molding, and panel
	# seams give them real detail (geometry, not grime)
	var trim := Surfaces.wood(c.darkened(0.35)) if house._isurf == Surfaces.PLASTER \
		else Surfaces.metal(c.darkened(0.3))
	for ring in [[-half.y + 0.14, 0.24], [half.y - 0.14, 0.18]]:
		for wallside in 4:
			var bar := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			var along_x := wallside < 2
			bm2.size = Vector3(size.x - 1.0, ring[1], 0.1) if along_x \
				else Vector3(0.1, ring[1], size.z - 1.0)
			bar.mesh = bm2
			bar.material_override = trim
			house._iroot.add_child(bar)
			var off := (half.z - 0.55) if along_x else (half.x - 0.55)
			var sgn2 := -1.0 if wallside % 2 == 0 else 1.0
			bar.global_position = center + (Vector3(0, ring[0], sgn2 * off) \
				if along_x else Vector3(sgn2 * off, ring[0], 0))
	# vertical seams every few meters on the long walls
	var nseam := int(size.x / 3.0)
	for si in range(1, nseam):
		for zs in [-1.0, 1.0]:
			var seam := MeshInstance3D.new()
			var smz := BoxMesh.new()
			smz.size = Vector3(0.07, size.y - 0.6, 0.06)
			seam.mesh = smz
			seam.material_override = trim
			house._iroot.add_child(seam)
			seam.global_position = center + Vector3(-half.x + float(si) * 3.0,
				0, zs * (half.z - 0.53))
	var light := OmniLight3D.new()
	light.light_energy = 1.4
	light.omni_range = maxf(size.x, size.z) * 1.3
	house._iroot.add_child(light)
	light.global_position = center + Vector3(0, half.y - 1.0, 0)

func _build_interior() -> void:
	house._iroot = Node3D.new()
	get_tree().current_scene.add_child.call_deferred(house._iroot)
	await get_tree().process_frame
	var c := house.room_center()
	var sz := house.room_size()
	var warm := Color("#d8c8ae") if not (house.kind in ["factory", "box", "tower"]) else Color("#9aa0a8")
	if house.harolds:
		warm = Color("#8f8574")   # centuries of dust do this
	house._isurf = Surfaces.METAL if house.kind in ["factory", "box", "tower", "moonbase"] else Surfaces.PLASTER
	# the basement supplies its own floor (the one with the HOLE in it)
	_iroom(c, sz, warm, 0.12,
		[0] if house.kind == "basement" else ([1] if house.kind == "moonbase" \
		else ([2] if house.harolds else [])))
	var fy := c.y - sz.y * 0.5
	# every home: a visible ceiling light fixture and a wall trim band
	# (moonbase hub is open dome overhead -- its lights hang in the wings)
	if house.kind == "moonbase":
		for lx in [-9.0, 9.0]:
			_deco(c + Vector3(lx, sz.y * 0.5 - 0.55, 0), Vector3(1.2, 0.12, 1.2),
				Color("#fff2c8"), 1.8)
	else:
		_deco(c + Vector3(0, sz.y * 0.5 - 0.35, 0), Vector3(1.4, 0.12, 1.4),
			Color("#fff2c8"), 1.8)
	_deco(c + Vector3(0, fy - c.y + 1.1, sz.z * 0.5 - 0.45),
		Vector3(sz.x - 0.8, 0.14, 0.06), warm.darkened(0.3))
	match house.kind:
		"two_story":
			# upper slab + a REAL staircase: steps, stringer, landing
			# that actually meets the slab, railing on the open edge
			_solid(c + Vector3(-sz.x * 0.15, 0.0, 0),
				Vector3(sz.x * 0.7, 0.4, sz.z - 1.0), warm.darkened(0.15))
			_stairs(c + Vector3(sz.x * 0.5 - 1.4, fy - c.y, sz.z * 0.5 - 1.6),
				Vector3(2.2, 0, -0.95), 10, sz.y * 0.5, warm.darkened(0.25))
			# landing bridge: from the stair top ONTO the slab edge
			_solid(c + Vector3(sz.x * 0.35 - 0.6, 0.0, sz.z * 0.5 - 1.6 - 0.95 * 9.0 - 1.1),
				Vector3(sz.x * 0.32, 0.4, 2.6), warm.darkened(0.15))
			# railing along the slab's open edge -- STOPPING before the
			# landing so the stair top stays walkable
			for rz in 4:
				_deco(c + Vector3(sz.x * 0.2, 0.8, 0.2 + float(rz) * 1.6),
					Vector3(0.08, 1.2, 0.08), warm.darkened(0.4))
			_deco(c + Vector3(sz.x * 0.2, 1.4, 2.6), Vector3(0.1, 0.08, 5.2),
				warm.darkened(0.4))
			# fireplace on the ground floor
			_fireplace(c + Vector3(-sz.x * 0.5 + 0.7, fy - c.y + 0.9, 0))
			_wood_floor(Vector3(c.x, fy + 0.2, c.z), Vector2(sz.x - 1.2, sz.z - 1.2))
			_wood_floor(Vector3(c.x - sz.x * 0.15, c.y + 0.21, c.z),
				Vector2(sz.x * 0.7 - 0.2, sz.z - 1.2))
			_counter(c + Vector3(-sz.x * 0.3, 0.26, -sz.z * 0.35), 2.4)
			_rug(Vector3(c.x - 1.5, fy + 0.28, c.z + 1.5), Vector2(3.2, 2.4), Color("#5a8a5a"))
			_plant(c + Vector3(-sz.x * 0.5 + 1.0, fy - c.y + 0.26, sz.z * 0.5 - 1.0))
		"basement":
			# the cellar below (the upper room is already built,
			# floorless, by the generic pass above)
			house._isurf = Surfaces.STONE
			_iroom(c + Vector3(0, -sz.y, 0), sz, Color("#8a8272"), 0.06, [1])  # cellar, no ceiling
			house._isurf = Surfaces.PLASTER
			var hole := Rect2(2.5, 1.0, 3.0, 4.0)                # x0,z0,w,h
			_hole_floor(Vector3(c.x, fy, c.z), Vector2(sz.x, sz.z), hole,
				warm.darkened(0.15))
			_wood_floor(Vector3(c.x - 2.5, fy + 0.2, c.z), Vector2(sz.x - 6.0, sz.z - 1.0))
			# ONE straight flight, REVERSED: you step into the hole at its
			# far edge and walk down toward the middle of the cellar --
			# full drop, never meets a wall, no orphan landings
			var cellar_floor := -sz.y * 1.5 + 0.3
			_stairs(c + Vector3(4.0, cellar_floor, -1.3),
				Vector3(0, 0, 0.5), 13, sz.y, Color("#6a6255"), 0.12, -0.3)
			# railing around the open hole so nobody just falls in
			_deco(c + Vector3(2.35, fy - c.y + 0.8, 3.0), Vector3(0.08, 1.1, 4.2),
				warm.darkened(0.4))
			_deco(c + Vector3(4.0, fy - c.y + 0.8, 0.85), Vector3(3.4, 1.1, 0.08),
				warm.darkened(0.4))
			# cellar dressing along the WALLS only -- nothing parked in the
			# middle of the room to trip over. The rug has no collision, so
			# placing things on top of it works fine.
			_deco(c + Vector3(0, -sz.y - 0.6 + sz.y * 0.5, 0), Vector3(0.5, 0.1, 0.5),
				Color("#fff2c8"), 1.6)
			_fireplace(c + Vector3(-sz.x * 0.5 + 0.7, fy - c.y + 0.9, 0))
			_counter(c + Vector3(-sz.x * 0.5 + 1.2, fy - c.y + 0.2, -sz.z * 0.35), 3.0)
			_plant(c + Vector3(sz.x * 0.5 - 1.0, fy - c.y + 0.2, sz.z * 0.5 - 1.0))
			_rug(Vector3(c.x - 2.0, fy + 0.28, c.z), Vector2(3.4, 2.4), Color("#8a3a3a"))
			# one barrel, IN the corner, bothering nobody
			_deco(c + Vector3(-sz.x * 0.5 + 0.9, -sz.y * 1.5 + 1.0, -sz.z * 0.5 + 0.9),
				Vector3(0.7, 1.4, 0.7), Color("#4a4438"))
		"tower":
			# floors every 5 units. slabs leave a stair bay along -X;
			# a switchback staircase LIVES in that bay and actually
			# reaches each slab. railings included. elevator energy.
			var nf := int(sz.y / 5.0)
			for f in range(1, nf):
				_solid(c + Vector3(1.5, -sz.y * 0.5 + float(f) * 5.0, 0),
					Vector3(sz.x - 5.0, 0.4, sz.z - 1.0), Color("#7a8090"))
				# glowing floor-number strip at each landing
				_deco(c + Vector3(-sz.x * 0.5 + 0.6, -sz.y * 0.5 + float(f) * 5.0 + 1.6,
					-sz.z * 0.35), Vector3(0.06, 0.5, 0.5), Color("#7bffb0"), 1.2)
			for f2 in range(0, nf - 1):
				var base_y := fy - c.y + float(f2) * 5.0
				# straight run up the -X bay, landing at the slab edge
				_stairs(c + Vector3(-sz.x * 0.5 + 1.2, base_y, sz.z * 0.5 - 1.4),
					Vector3(2.0, 0, -0.72), 10, 5.0, Color("#5a6070"))
				# top landing: meets the last step AND the slab edge
				_solid(c + Vector3(-sz.x * 0.5 + 2.6, base_y + 5.0,
					sz.z * 0.5 - 1.4 - 0.72 * 9.0 - 1.1),
					Vector3(4.4, 0.4, 2.4), Color("#7a8090"))
			# tiled checker lobby floor, corporate as anything
			for tz in range(0, int(sz.z - 3.0)):
				for tx in range(0, int(sz.x - 3.0)):
					if (tx + tz) % 2 == 0:
						continue
					_deco(c + Vector3(-sz.x * 0.5 + 2.0 + float(tx),
						fy - c.y + 0.035, -sz.z * 0.5 + 2.0 + float(tz)),
						Vector3(0.96, 0.05, 0.96), Color("#3c4452"))
			# lobby carpet strip + a plant per landing (corporate law)
			_deco(c + Vector3(1.5, fy - c.y + 0.22, sz.z * 0.5 - 3.0),
				Vector3(4.0, 0.05, 2.2), Color("#7a2a2a"))
			for f3 in range(1, nf):
				_plant(c + Vector3(sz.x * 0.5 - 1.2,
					-sz.y * 0.5 + float(f3) * 5.0 + 0.26, sz.z * 0.5 - 1.2))
			# core columns
			for cxz in [[-1.5, -1.5], [1.5, 1.5], [-1.5, 1.5], [1.5, -1.5]]:
				_deco(c + Vector3(cxz[0] * 1.6, 0, cxz[1] * 1.6),
					Vector3(0.5, sz.y - 0.6, 0.5), Color("#5a6070"))
		"factory":
			# work lines, gantry, ceiling pipes, support columns, catwalk
			_solid(c + Vector3(0, -sz.y * 0.5 + 0.06, 0),
				Vector3(sz.x - 4.0, 0.05, 2.0), Color("#c9a83a"), 0.3)
			_solid(c + Vector3(0, sz.y * 0.5 - 1.2, 0),
				Vector3(sz.x - 2.0, 0.5, 0.5), Color("#5a5f68"))
			for px in [-0.3, 0.3]:
				_deco(c + Vector3(sz.x * px, sz.y * 0.5 - 0.6, 0),
					Vector3(0.35, 0.35, sz.z - 2.0), Color("#8a5a2a"))
			for cx2 in [-0.35, 0.35]:
				for cz2 in [-0.35, 0.35]:
					_deco(c + Vector3(sz.x * cx2, 0, sz.z * cz2),
						Vector3(0.6, sz.y - 0.6, 0.6), Color("#4a4f58"))
			# CATWALK NETWORK: raised grid, rails, two access stairs --
			# a factory without catwalks is just a warehouse
			var cw := Color("#6a6f78")
			var cwy := 2.6
			_solid(c + Vector3(0, cwy, -sz.z * 0.5 + 1.2),
				Vector3(sz.x - 4.0, 0.25, 1.8), cw)
			_solid(c + Vector3(0, cwy, sz.z * 0.5 - 1.2),
				Vector3(sz.x - 4.0, 0.25, 1.8), cw)
			_solid(c + Vector3(-sz.x * 0.5 + 1.2, cwy, 0),
				Vector3(1.8, 0.25, sz.z - 4.0), cw)
			_solid(c + Vector3(0, cwy, 0), Vector3(1.8, 0.25, sz.z - 4.0), cw)
			for rz2 in [-sz.z * 0.5 + 0.4, sz.z * 0.5 - 0.4]:
				_deco(c + Vector3(0, cwy + 0.6, rz2),
					Vector3(sz.x - 4.0, 0.07, 0.07), cw.darkened(0.2))
			_stairs(c + Vector3(sz.x * 0.35, -sz.y * 0.5 + 0.3, -sz.z * 0.5 + 2.6),
				Vector3(0, 0, 0.6), 6, cwy + sz.y * 0.5 - 0.3, cw.darkened(0.15))
			_stairs(c + Vector3(-sz.x * 0.35, -sz.y * 0.5 + 0.3, sz.z * 0.5 - 2.6),
				Vector3(0, 0, -0.6), 6, cwy + sz.y * 0.5 - 0.3, cw.darkened(0.15))
		"moonbase":
			# one sealed hull, divided into hub + two wings by walls
			# with real doorways: hallway energy, zero leaks to space
			var mgray := Color("#9aa0a8")
			for dx in [-5.0, 5.0]:
				# piers either side of a centered doorway + header
				for zs3 in [-1.0, 1.0]:
					_solid(c + Vector3(dx, 0, zs3 * (sz.z * 0.25 + 0.6)),
						Vector3(0.5, sz.y - 0.2, sz.z * 0.5 - 1.2), mgray)
				_solid(c + Vector3(dx, sz.y * 0.5 - 0.7, 0),
					Vector3(0.5, 1.2, 2.6), mgray)
			# corridor light strips over each doorway
			for dx2 in [-5.0, 5.0]:
				_deco(c + Vector3(dx2, sz.y * 0.5 - 1.35, 0),
					Vector3(0.6, 0.06, 2.2), Color("#fff2c8"), 1.4)
			# the ROOF IS A DOME: the generic ceiling is skipped for the
			# moonbase; flat panels cover only the wings, and the hub gets
			# a big dome you can actually SEE from inside (cull off),
			# showing the sky like the window it is
			for wx in [-1.0, 1.0]:
				_solid(c + Vector3(wx * (5.0 + (sz.x * 0.5 - 5.0) * 0.5),
					sz.y * 0.5, 0), Vector3(sz.x * 0.5 - 5.0, 0.4, sz.z), mgray)
			var odome := MeshInstance3D.new()
			var odm := SphereMesh.new()
			odm.radius = 5.6
			odm.height = 4.5
			odm.is_hemisphere = true
			var omat2 := StandardMaterial3D.new()
			omat2.albedo_color = Color(1.0, 0.55, 0.15, 0.6)
			omat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			omat2.emission_enabled = true
			omat2.emission = Color(1.0, 0.5, 0.12)
			omat2.emission_energy_multiplier = 0.8
			omat2.cull_mode = BaseMaterial3D.CULL_DISABLED
			odome.mesh = odm
			odome.material_override = omat2
			odome.extra_cull_margin = 8.0
			house._iroot.add_child(odome)
			odome.global_position = c + Vector3(0, sz.y * 0.5 - 0.1, 0)
			house._mb_dome_in = odome
			# The dome is a SHELL, not a solid. A convex hull is filled
			# in, so standing inside one means standing inside solid
			# geometry -- physics resolves that by shoving you OUT, which
			# is how you could fly through the glass. This is a faceted
			# ring of thick panels instead: from the inside it is a wall,
			# and it is far too thick to tunnel through with a jetpack.
			var dbody := StaticBody3D.new()
			house._iroot.add_child(dbody)
			dbody.global_position = odome.global_position
			var rings := 4
			for ring in rings:
				var v0 := float(ring) / float(rings)
				var v1 := float(ring + 1) / float(rings)
				var y0 := v0 * 4.5
				var y1 := v1 * 4.5
				var r0 := 5.6 * sqrt(maxf(0.0, 1.0 - v0 * v0))
				var r1 := 5.6 * sqrt(maxf(0.0, 1.0 - v1 * v1))
				var rm := (r0 + r1) * 0.5
				var ym := (y0 + y1) * 0.5
				var slope := atan2(y1 - y0, r0 - r1)
				var seglen := sqrt(pow(r0 - r1, 2.0) + pow(y1 - y0, 2.0)) + 0.5
				var segs := 14
				for k in segs:
					var aa := TAU * float(k) / float(segs)
					var pcol := CollisionShape3D.new()
					var pbox := BoxShape3D.new()
					pbox.size = Vector3(TAU * rm / float(segs) + 0.4, 0.6, seglen)
					pcol.shape = pbox
					pcol.position = Vector3(cos(aa) * rm, ym, sin(aa) * rm)
					pcol.rotation = Vector3(0, -aa, 0)
					pcol.rotate_object_local(Vector3.RIGHT, -slope)
					dbody.add_child(pcol)
			# and a cap over the very top, where the panels meet
			var capc := CollisionShape3D.new()
			var capb := BoxShape3D.new()
			capb.size = Vector3(3.0, 0.6, 3.0)
			capc.shape = capb
			capc.position = Vector3(0, 4.5, 0)
			dbody.add_child(capc)
			# wing dressing: bunk west, console east, floor decals
			_deco(c + Vector3(-9.5, fy - c.y + 0.55, 2.5),
				Vector3(1.1, 0.5, 2.2), Color("#5a7aa0"))
			_deco(c + Vector3(9.5, fy - c.y + 0.5, -2.5),
				Vector3(2.2, 1.0, 0.7), Color("#2a2f38"))
			_deco(c + Vector3(9.5, fy - c.y + 1.15, -2.5),
				Vector3(1.8, 0.5, 0.1), Color("#7bffb0"), 1.3)
			_deco(c + Vector3(0, fy - c.y + 0.04, 0), Vector3(5.5, 0.05, 5.5),
				Color("#7a8088"))
			_deco(c + Vector3(0, fy - c.y + 0.08, 0), Vector3(1.5, 0.05, 1.5),
				Color("#ffa040"), 0.8)
		"box":
			pass   # a blank canvas. bring your own everything.
		_:
			# small house: wood floor, kitchen corner, plants, a hearth
			_wood_floor(Vector3(c.x, fy + 0.2, c.z), Vector2(sz.x - 1.2, sz.z - 1.2))
			_counter(c + Vector3(-sz.x * 0.5 + 1.2, fy - c.y + 0.26, -sz.z * 0.35), 3.2)
			_rug(Vector3(c.x, fy + 0.28, c.z + 1.0), Vector2(3.6, 2.6), Color("#3a5a8a"))
			_plant(c + Vector3(sz.x * 0.5 - 1.0, fy - c.y + 0.26, sz.z * 0.5 - 1.0))
			_plant(c + Vector3(sz.x * 0.5 - 1.0, fy - c.y + 0.26, -sz.z * 0.5 + 1.0))
			_fireplace(c + Vector3(-sz.x * 0.5 + 0.7, fy - c.y + 0.9, 0))
	# EXIT door pad, back wall
	var out := Gate.new().configure({
		"action": "house_exit", "label": "LEAVE HOUSE",
		"color": Color("#ffe066")})
	house._iroot.add_child(out)
	out.global_position = c + Vector3(0, fy - c.y + 1.0, sz.z * 0.5 - 1.4)
	out.set_meta("house", house)
	house.exit_pad = out.global_position   # humans walk HERE to leave
	if house.harolds:
		house.harold._build_harold_secret(c, sz, fy)

## ---------------------------------------------------- HAROLD'S SECRET
## The old man's house is a library with a lie in it. One book is not a
## book. Behind the shelf: a doorway, a spiral stair, and at the bottom
## a riddle asked by somebody who already knows you will get it wrong
## the first four times. Solve it and the wall gives up the LIME
## TETRAHEDRON -- his spare. He always kept a spare.

## A wood floor: warm overlay plus darker plank seams. Rooms stop
## looking like the inside of a shipping box.
func _wood_floor(center: Vector3, size: Vector2) -> void:
	var fl := MeshInstance3D.new()
	var fm2 := BoxMesh.new()
	fm2.size = Vector3(size.x, 0.06, size.y)
	fl.mesh = fm2
	fl.material_override = Surfaces.wood(Color("#a07848"))
	house._iroot.add_child(fl)
	fl.global_position = center + Vector3(0, 0.03, 0)
	var n := int(size.y / 1.2)
	for i in n:
		_deco(center + Vector3(0, 0.07, -size.y * 0.5 + 0.6 + float(i) * 1.2),
			Vector3(size.x, 0.012, 0.05), Color("#7a5830"))

## A floor slab with a rectangular stairwell HOLE: four strips.
## hole = (x0, z0, x1, z1) relative to center.
func _hole_floor(center: Vector3, size: Vector2, hole: Rect2, c: Color) -> void:
	var hx0 := hole.position.x
	var hz0 := hole.position.y
	var hx1 := hole.end.x
	var hz1 := hole.end.y
	var half := size * 0.5
	if hx0 > -half.x:
		_solid(center + Vector3((hx0 - half.x) * 0.5, 0, 0),
			Vector3(hx0 + half.x, 0.4, size.y), c)
	if hx1 < half.x:
		_solid(center + Vector3((hx1 + half.x) * 0.5, 0, 0),
			Vector3(half.x - hx1, 0.4, size.y), c)
	if hz0 > -half.y:
		_solid(center + Vector3((hx0 + hx1) * 0.5, 0, (hz0 - half.y) * 0.5),
			Vector3(hx1 - hx0, 0.4, hz0 + half.y), c)
	if hz1 < half.y:
		_solid(center + Vector3((hx0 + hx1) * 0.5, 0, (hz1 + half.y) * 0.5),
			Vector3(hx1 - hx0, 0.4, half.y - hz1), c)

## A soft rug: fabric, warm, zero collision. Room glue.
func _rug(gpos: Vector3, size: Vector2, col: Color) -> void:
	var r := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(size.x, 0.04, size.y)
	r.mesh = m
	r.material_override = Surfaces.fabric(col)
	house._iroot.add_child(r)
	r.global_position = gpos + Vector3(0, 0.06, 0)

## A potted plant. Every good room has one. It knows things.
func _plant(gpos: Vector3) -> void:
	_deco(gpos, Vector3(0.34, 0.4, 0.34), Color("#8a5a34"))
	var bush := MeshInstance3D.new()
	var bmz := SphereMesh.new()
	bmz.radius = 0.32
	bmz.height = 0.55
	bush.mesh = bmz
	bush.material_override = house.shell._wallmat(Color("#3f7d3f"), 0.08)
	house._iroot.add_child(bush)
	bush.global_position = gpos + Vector3(0, 0.5, 0)

## A kitchen counter run: cabinets, top, a sink block.
func _counter(gpos: Vector3, length: float) -> void:
	_deco(gpos + Vector3(0, 0.45, 0), Vector3(length, 0.9, 0.7), Color("#6a5434"))
	_deco(gpos + Vector3(0, 0.94, 0), Vector3(length + 0.1, 0.08, 0.8),
		Color("#c9c4b8"))
	_deco(gpos + Vector3(length * 0.25, 1.0, 0), Vector3(0.5, 0.1, 0.4),
		Color("#8a8f98"))

## A real staircase: N steps climbing `rise` along `step_vec` (x,z per
## step), each with collision. The last step tops out AT the rise.
func _stairs(base: Vector3, step_vec: Vector3, steps: int, rise: float,
		col: Color, ramp_lift := 0.12, overhang := 0.2) -> void:
	for st in steps:
		var t := float(st + 1) / float(steps)
		_solid(base + Vector3(0, rise * t - 0.2, step_vec.z * float(st)),
			Vector3(2.2, 0.42, absf(step_vec.z) + 0.35), col)
	# the part that makes them a SLOPE: an invisible ramp lying over the
	# steps, so walking up is walking, not parkour. ramp_lift/overhang
	# tune how proud it sits -- a ramp that outgrows its stairwell pokes
	# an invisible lip through the floor above.
	var run := step_vec.z * float(steps - 1)
	var length := sqrt(run * run + rise * rise) + overhang
	var ramp := StaticBody3D.new()
	var rcol := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(2.2, 0.12, length)
	rcol.shape = rbs
	ramp.add_child(rcol)
	house._iroot.add_child(ramp)
	ramp.global_position = base + Vector3(0, rise * 0.5 + ramp_lift, run * 0.5)
	ramp.rotation.x = atan2(rise, -run) if run < 0.0 else -atan2(rise, run)

## Cosmetic block (no collision): trim, beams, railings, clutter.
func _deco(gpos: Vector3, size: Vector3, c: Color, e := 0.08) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = house.shell._wallmat(c, e)
	house._iroot.add_child(mi)
	mi.global_position = gpos

## A fireplace: stone surround, dark hearth, ember glow. Cozy tech.
func _fireplace(gpos: Vector3) -> void:
	_deco(gpos, Vector3(0.6, 1.8, 1.6), Color("#8a8272"))
	_deco(gpos + Vector3(0.12, -0.35, 0), Vector3(0.5, 0.9, 1.0), Color("#181410"))
	_deco(gpos + Vector3(0.2, -0.6, 0), Vector3(0.3, 0.25, 0.7), Color("#ff7a2a"), 2.2)

func _solid(gpos: Vector3, size: Vector3, c: Color, e := 0.08,
		surf := Surfaces.PLASTER) -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = house.shell._wallmat(c, e, surf)
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	body.add_child(col)
	house._iroot.add_child(body)
	body.global_position = gpos

# --------------------------------------------------------------- ports
