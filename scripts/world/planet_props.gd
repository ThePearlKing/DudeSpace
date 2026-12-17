class_name PlanetProps
extends WorldPart
## The individual things content is made of: buildings, trees, spikes, craters, vents.

var main: Main

## Crater: a flattened rim ring + darker floor disc, dug into the shading.
var _crater_spots := {}   # body name -> [[dir, size], ...] placed craters

## a Requiem needle: Harold's spike grown wrong -- taller, paler,
## more of them
func _r_spike(b, cd: Vector3, hrng: RandomNumberGenerator) -> void:
	var sb8 := main._basis_from_up(cd)
	var segs := 4 + hrng.randi() % 3
	var sh8 := 0.0
	var tall := 1.5 if hrng.randf() > 0.12 else 2.4   # some are MONSTERS
	var bw := hrng.randf_range(1.6, 3.0)
	for sg in segs:
		var nk := MeshInstance3D.new()
		var nkm := CylinderMesh.new()
		var frac := 1.0 - float(sg) / float(segs)
		nkm.bottom_radius = bw * frac
		nkm.top_radius = bw * maxf(0.05, frac - 1.0 / float(segs)) * 0.75
		nkm.height = hrng.randf_range(2.6, 5.2) * tall
		nkm.radial_segments = 6
		nk.mesh = nkm
		nk.material_override = Surfaces.stone(
			Color("#8a8378").darkened(float(sg) * 0.05))
		var nsh := CylinderShape3D.new()
		nsh.radius = maxf(0.12, nkm.bottom_radius * 0.8)
		nsh.height = nkm.height
		main._rockify(nk, nsh)
		main.add_child(nk)
		nk.global_transform = Transform3D(sb8,
			b.center + cd * (float(b.radius) + sh8 + nkm.height * 0.5 - 0.4))
		nk.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
		sh8 += nkm.height * 0.94

## A railway between two city centres: plank segments laid along the
## great-circle line, sleepers every few ties. Humans ride it standing,
## because trains are a state of mind.
func _rail(b, d1: Vector3, d2: Vector3) -> void:
	var ang := acos(clampf(d1.dot(d2), -1.0, 1.0))
	if ang < 0.01:
		return
	var steps := maxi(2, int(ang * b.radius / 3.0))
	var dark := Destructible.make_material(Color("#3c3430"), 0.03)
	var light := Destructible.make_material(Color("#6a5a40"), 0.05)
	for i in steps:
		var dir := d1.slerp(d2, float(i) / steps).normalized()
		var nxt := d1.slerp(d2, float(i + 1) / steps).normalized()
		var p0: Vector3 = b.center + dir * (b.radius + 0.12)
		var p1: Vector3 = b.center + nxt * (b.radius + 0.12)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.3, 0.1, p0.distance_to(p1) + 0.3)
		seg.mesh = bm
		seg.material_override = light if i % 3 == 0 else dark
		main.add_child(seg)
		var upr := dir
		var fwd := (p1 - p0).normalized()
		fwd = (fwd - upr * fwd.dot(upr)).normalized()
		var xr := upr.cross(fwd).normalized()
		seg.global_transform = Transform3D(Basis(xr, upr, -fwd).orthonormalized(),
			(p0 + p1) * 0.5)

## Somewhere to sit: a park bench (two seats) or a lone chair (one).
## Humans find these on their own. It is very important to them.
func _seat_prop(b, dir: Vector3, rng: RandomNumberGenerator, bench: bool) -> void:
	var root := Bench.new()
	root.is_bench = bench
	root.yaw = rng.randf() * TAU
	main.add_child(root)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Paint every mesh of a node with the shifting prism rainbow.
func _prismify(n: Node) -> void:
	(func() -> void:
		for ch in n.get_children():
			if ch is MeshInstance3D:
				ch.material_override = Human._prism_material()).call_deferred()

## WELCOME TO <city>: a roadside sign dressed like its city.
func _city_sign(b, dir: Vector3, cname: String, arch: String,
		face_along: Vector3 = Vector3.ZERO) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var board_col := Color("#3a4048")
	var post_col := Color("#5a5f66")
	var text_col := Color.WHITE
	match arch:
		"glass":
			board_col = Color("#101820")
			text_col = Color("#7bffd0")
		"ancient":
			board_col = Color("#c9b47e")
			post_col = Color("#b0a070")
			text_col = Color("#4a3a20")
		"goofy":
			board_col = Color.from_hsv(randf(), 0.6, 0.9)
			post_col = Color.from_hsv(randf(), 0.6, 0.8)
	for px in [-1.75, 1.75]:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.09
		pm.bottom_radius = 0.11
		pm.height = 2.4
		post.mesh = pm
		post.position = Vector3(px, 1.2, 0)
		post.material_override = Destructible.make_material(post_col, 0.05)
		root.add_child(post)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, 1.1, 0.14)
	board.mesh = bm
	board.position = Vector3(0, 2.2, 0)
	if arch == "goofy":
		board.rotation_degrees.z = randf_range(-4.0, 4.0)   # kinda goofy. only kinda.
	board.material_override = Destructible.make_material(board_col,
		0.9 if arch == "glass" else 0.1)
	root.add_child(board)
	# DOUBLE-SIDED: a label on each face, posts moved out past the board
	# ends so neither side's text hides behind a pole
	for lz in [-0.09, 0.09]:
		var lbl := Label3D.new()
		lbl.text = "WELCOME TO\n%s" % cname.to_upper()
		lbl.font_size = 40
		lbl.pixel_size = 0.006
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.modulate = text_col
		lbl.position = Vector3(0, 0, lz)
		if lz < 0.0:
			lbl.rotation_degrees.y = 180.0
		board.add_child(lbl)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	if face_along.length() > 0.01:
		# face SQUARE ACROSS the road (text toward travelers), and step
		# aside so the sign stands NEXT to the rails, never on them
		var tang := (face_along - dir * dir.dot(face_along)).normalized()
		var lb := root.global_transform.basis.inverse() * tang
		root.rotate_object_local(Vector3.UP, atan2(lb.x, lb.z))
		var lat := tang.cross(dir).normalized()
		root.global_position += lat * 3.5
	else:
		root.rotate_object_local(Vector3.UP, randf() * TAU)

## Peak City: glass curtain-wall skyscrapers. Tall, smug, lit like a
## quarterly report that beat expectations.
func _glass_tower(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var h := randf_range(12.0, 26.0)
	var w := randf_range(2.6, 4.2)
	# dark structural core
	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(w, h, w)
	core.mesh = cm
	core.position = Vector3(0, h * 0.5 - 0.3, 0)
	core.material_override = Destructible.make_material(Color("#1c2430"), 0.05)
	root.add_child(core)
	# glass curtain: four slightly-inset glowing faces
	var glass := Destructible.make_material(Color("#6fb6dd"), 0.55)
	for face in 4:
		var pane := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(w * 0.92, h * 0.94, 0.05)
		pane.mesh = pm
		pane.position = Vector3(0, h * 0.5 - 0.3, 0)
		pane.rotation_degrees.y = face * 90.0
		pane.translate_object_local(Vector3(0, 0, w * 0.5 + 0.01))
		pane.material_override = glass
		root.add_child(pane)
	# mullions: horizontal floor lines across the glass
	var mull := Destructible.make_material(Color("#141a22"), 0.02)
	var floors := int(h / 2.2)
	for f2 in floors:
		var band := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(w + 0.12, 0.12, w + 0.12)
		band.mesh = bm2
		band.position = Vector3(0, 1.0 + float(f2) * 2.2, 0)
		band.material_override = mull
		root.add_child(band)
	# spire. of course there's a spire.
	var spire := MeshInstance3D.new()
	var sm2 := CylinderMesh.new()
	sm2.top_radius = 0.02
	sm2.bottom_radius = 0.08
	sm2.height = 2.4
	spire.mesh = sm2
	spire.position = Vector3(0, h + 0.9, 0)
	spire.material_override = Destructible.make_material(Color("#c8ccd4"), 0.8)
	root.add_child(spire)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	root.rotate_object_local(Vector3.UP, randf() * TAU)

## Eldenport: ancient architecture that goes UP -- weathered stone
## tower-houses, tapering story by story, banded and columned, like a
## city that was already old when the planet got its name.
func _ancient_building(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var stone := Destructible.make_material(Color("#d8c49a"), 0.03)
	var worn := Destructible.make_material(Color("#c2ab7e"), 0.02)
	var dark := Destructible.make_material(Color("#a08a5e"), 0.02)
	var stories := randi_range(3, 6)
	var w := randf_range(2.6, 3.6)
	var y := -0.2
	for st in stories:
		var sw := w * (1.0 - float(st) * 0.07)
		var sh := randf_range(2.2, 3.0)
		var lvl := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(sw, sh, sw)
		lvl.mesh = bm
		lvl.position = Vector3(0, y + sh * 0.5, 0)
		lvl.material_override = stone if st % 2 == 0 else worn
		root.add_child(lvl)
		# banded cornice between stories
		var band := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(sw + 0.3, 0.22, sw + 0.3)
		band.mesh = bbm
		band.position = Vector3(0, y + sh, 0)
		band.material_override = dark
		root.add_child(band)
		# slender window slits
		for face in 2:
			var slit := MeshInstance3D.new()
			var slm := BoxMesh.new()
			slm.size = Vector3(0.22, sh * 0.5, 0.06)
			slit.mesh = slm
			slit.position = Vector3(sw * 0.2 * (1 if face == 0 else -1),
				y + sh * 0.55, -sw * 0.5 - 0.02)
			slit.material_override = Destructible.make_material(Color("#4a3a20"), 0.4)
			root.add_child(slit)
		y += sh + 0.22
	# columned porch at the door
	for cx in [-0.9, 0.9]:
		var colm := MeshInstance3D.new()
		var clm := CylinderMesh.new()
		clm.top_radius = 0.16
		clm.bottom_radius = 0.2
		clm.height = 2.2
		colm.mesh = clm
		colm.position = Vector3(cx, 1.1, -w * 0.5 - 0.7)
		colm.material_override = stone
		root.add_child(colm)
	var lintel := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(2.4, 0.35, 1.0)
	lintel.mesh = lbm
	lintel.position = Vector3(0, 2.35, -w * 0.5 - 0.7)
	lintel.material_override = worn
	root.add_child(lintel)
	# small dome cap
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = w * 0.4
	dm.height = w * 0.4
	dm.is_hemisphere = true
	dome.mesh = dm
	dome.position = Vector3(0, y, 0)
	dome.material_override = worn
	root.add_child(dome)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	root.rotate_object_local(Vector3.UP, randf() * TAU)

## Honkton: architecture by committee, where the committee was geese.
## Crooked stacked boxes in loud colors, porthole windows, party-hat
## roofs. Structurally reviewed by nobody. Still standing. Somehow.
func _goofy_building(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var levels := randi_range(2, 4)
	var y := -0.2
	var pw := randf_range(2.6, 3.6)
	for lv in levels:
		var lw := pw * randf_range(0.75, 1.05)
		var lh := randf_range(1.6, 2.6)
		var box := MeshInstance3D.new()
		var bm4 := BoxMesh.new()
		bm4.size = Vector3(lw, lh, lw)
		box.mesh = bm4
		box.position = Vector3(randf_range(-0.18, 0.18), y + lh * 0.5,
			randf_range(-0.18, 0.18))
		box.rotation_degrees.y = randf_range(-6.0, 6.0)   # kinda goofy. only kinda
		box.material_override = Destructible.make_material(
			Color.from_hsv(randf(), randf_range(0.3, 0.55), randf_range(0.65, 0.9)), 0.12)
		root.add_child(box)
		# porthole window: one glowing circle per level
		var port := MeshInstance3D.new()
		var pmz := CylinderMesh.new()
		pmz.top_radius = 0.3
		pmz.bottom_radius = 0.3
		pmz.height = 0.06
		port.mesh = pmz
		port.rotation_degrees.x = 90.0
		port.position = Vector3(0, y + lh * 0.55, -lw * 0.5 - 0.02)
		port.material_override = Destructible.make_material(Color("#fff2a8"), 1.8)
		box.add_child(port)
		y += lh
		pw = lw
	# a hat, most of the time. sometimes restraint wins
	if randf() < 0.6:
		var roof := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.0
		rm.bottom_radius = pw * 0.7
		rm.height = randf_range(1.0, 1.8)
		roof.mesh = rm
		roof.position = Vector3(0, y + rm.height * 0.5, 0)
		roof.material_override = Destructible.make_material(
			Color.from_hsv(randf(), 0.5, 0.85), 0.3)
		root.add_child(roof)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	root.rotate_object_local(Vector3.UP, randf() * TAU)

## A city tower: concrete box, lit windows scattered up its faces, roof
## lip. Humanity's whole architectural output, honestly.
func _city_building(b, dir: Vector3, tint: Color = Color(0.5, 0.5, 0.5)) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var h := randf_range(5.0, 15.0)
	var w := randf_range(2.5, 4.5)
	var d := randf_range(2.5, 4.5)
	var tone := randf_range(0.45, 0.7)
	var tower := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(w, h, d)
	tower.mesh = tm
	tower.position = Vector3(0, h * 0.5 - 0.3, 0)
	tower.material_override = Destructible.make_material(
		Color(tone, tone, tone * 1.04).lerp(tint, 0.25), 0.03)
	root.add_child(tower)
	var lip := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(w + 0.3, 0.25, d + 0.3)
	lip.mesh = lm
	lip.position = Vector3(0, h - 0.2, 0)
	lip.material_override = Destructible.make_material(Color(tone * 0.7, tone * 0.7, tone * 0.72), 0.02)
	root.add_child(lip)
	# lit windows: some floors home, some floors not
	for i in randi_range(6, 14):
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.5, 0.35, 0.06)
		win.mesh = wm
		var face := randi() % 4
		var fx := randf_range(-w * 0.35, w * 0.35)
		var fy := randf_range(0.8, h - 1.0)
		match face:
			0: win.position = Vector3(fx, fy, -d * 0.5 - 0.03)
			1: win.position = Vector3(fx, fy, d * 0.5 + 0.03)
			2:
				win.position = Vector3(-w * 0.5 - 0.03, fy, fx)
				win.rotation_degrees.y = 90
			3:
				win.position = Vector3(w * 0.5 + 0.03, fy, fx)
				win.rotation_degrees.y = 90
		win.material_override = Destructible.make_material(
			Color("#ffe9a8") if randf() < 0.7 else Color("#9adfff"), 1.6)
		root.add_child(win)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	root.rotate_object_local(Vector3.UP, randf() * TAU)

## Earth trees: proper trunk + leafy blobs. Not Verdant's alien flora --
## the boring, beautiful, regular kind.
func _earth_tree(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var polar := absf(dir.y) > 0.68   # up in the snow latitudes
	var h := randf_range(3.0, 5.5)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.3
	tm.height = h
	trunk.mesh = tm
	trunk.position = Vector3(0, h * 0.5, 0)
	trunk.material_override = Destructible.make_material(Color("#6b4a2a"), 0.05)
	root.add_child(trunk)
	for i in 3:
		var leaf := MeshInstance3D.new()
		var lm := SphereMesh.new()
		var r := randf_range(1.0, 1.8)
		lm.radius = r
		lm.height = r * 1.7
		leaf.mesh = lm
		leaf.position = Vector3(randf_range(-0.7, 0.7), h - 0.4 + randf_range(0.0, 1.0),
			randf_range(-0.7, 0.7))
		var leafc := Color("#2f7d32").lerp(Color("#5aa53f"), randf())
		if polar:
			leafc = leafc.lerp(Color("#dfe8f0"), 0.75)   # snow-loaded canopy
		leaf.material_override = Destructible.make_material(leafc, 0.08)
		root.add_child(leaf)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

# ------------------------------------ Tris system surface features

## Small volcano: jagged cone with a glowing throat and a smoke wisp.
func _volcano(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var h := randf_range(4.0, 8.0)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = h * 0.22
	cm.bottom_radius = h * 0.6
	cm.height = h
	cm.radial_segments = 8
	cone.mesh = cm
	cone.position = Vector3(0, h * 0.5 - 0.3, 0)
	cone.material_override = Destructible.make_material(Color("#7a6428"), 0.05)
	root.add_child(cone)
	var throat := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = h * 0.18
	tm.bottom_radius = h * 0.1
	tm.height = 0.3
	throat.mesh = tm
	throat.position = Vector3(0, h - 0.25, 0)
	throat.material_override = Destructible.make_material(Color("#ff5a1a"), 2.5)
	root.add_child(throat)
	var smoke := MeshInstance3D.new()
	var sm5 := SphereMesh.new()
	sm5.radius = h * 0.2
	sm5.height = h * 0.4
	smoke.mesh = sm5
	smoke.position = Vector3(h * 0.06, h + 0.6, 0)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.3, 0.28, 0.26, 0.45)
	smoke.material_override = smat
	root.add_child(smoke)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Boiling spring: milky turquoise pool, mineral rim, rising bubbles.
func _boiling_spring(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var r := randf_range(1.6, 3.2)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = r * 1.2
	rm.bottom_radius = r * 1.25
	rm.height = 0.22
	rim.mesh = rm
	rim.material_override = Destructible.make_material(Color("#d8c890"), 0.1)
	root.add_child(rim)
	var pool := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = r
	pm.bottom_radius = r
	pm.height = 0.14
	pool.mesh = pm
	pool.position = Vector3(0, 0.08, 0)
	pool.material_override = Destructible.make_material(Color("#5ad8c8"), 1.2)
	root.add_child(pool)
	for i in 5:
		var bub := MeshInstance3D.new()
		var bm2 := SphereMesh.new()
		bm2.radius = randf_range(0.08, 0.18)
		bm2.height = bm2.radius * 2.0
		bub.mesh = bm2
		bub.position = Vector3(randf_range(-r * 0.6, r * 0.6),
			randf_range(0.2, 0.7), randf_range(-r * 0.6, r * 0.6))
		bub.material_override = Destructible.make_material(Color("#bff2ea"), 0.8)
		root.add_child(bub)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Pine: straight trunk, three stacked dark-green cones. Varnisol's tree.
func _pine(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var h := randf_range(4.0, 7.0)
	var trunk := MeshInstance3D.new()
	var tm2 := CylinderMesh.new()
	tm2.top_radius = 0.12
	tm2.bottom_radius = 0.2
	tm2.height = h * 0.4
	trunk.mesh = tm2
	trunk.position = Vector3(0, h * 0.2, 0)
	trunk.material_override = Destructible.make_material(Color("#5e4020"), 0.05)
	root.add_child(trunk)
	for i in 3:
		var tier := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.0
		cm2.bottom_radius = h * (0.3 - float(i) * 0.07)
		cm2.height = h * 0.34
		tier.mesh = cm2
		tier.position = Vector3(0, h * 0.35 + float(i) * h * 0.22, 0)
		tier.material_override = Destructible.make_material(
			Color("#1d4a26").lerp(Color("#2f6b34"), randf()), 0.06)
		root.add_child(tier)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

func _crater(b, dir: Vector3, size: float, col: Color) -> void:
	# craters do not spawn inside each other: keep angular distance from
	# every crater already on this body, re-rolling up to 8 spots
	var ckey := str(b.name)
	if not _crater_spots.has(ckey):
		_crater_spots[ckey] = []
	var mouths: Array = []
	if main.mines.MINE_DIRS.has(b.name):
		mouths.append(main.mines.MINE_DIRS[b.name])
	if main.COLONY_DIRS.has(b.name):
		mouths.append(main.COLONY_DIRS[b.name])
	if b.name == "Big Computer":
		mouths.append(main.MAINFRAME_DIR)
	var tries := 0
	while tries < 8:
		var ok := true
		for e in _crater_spots[ckey]:
			var mind: float = (float(e[1]) + size) * 1.15 / float(b.radius)
			if (e[0] as Vector3).angle_to(dir) < mind:
				ok = false
				break
		# NEVER on a mouth: a crater floor disc over a mine hole reads
		# as a wall from both sides
		for mdir in mouths:
			if (mdir as Vector3).angle_to(dir) < (size + 7.0) / float(b.radius):
				ok = false
				break
		if ok:
			break
		dir = main._surface_dir()
		tries += 1
	if tries >= 8:
		return   # crowded planet: skip rather than overlap
	_crater_spots[ckey].append([dir, size])
	var root := Node3D.new()
	main.add_child(root)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = size * 0.7
	tm.outer_radius = size
	rim.mesh = tm
	rim.scale = Vector3(1, 0.35, 1)
	rim.material_override = Destructible.make_material(col.lightened(0.15), 0.05)
	root.add_child(rim)
	var floor_m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = size * 0.72
	cm.bottom_radius = size * 0.72
	cm.height = 0.1
	floor_m.mesh = cm
	floor_m.position = Vector3(0, -0.05, 0)
	floor_m.material_override = Destructible.make_material(col.darkened(0.35), 0.02)
	root.add_child(floor_m)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## The flag. You know the one. Planted by somebody, sometime.
func _moon_flag(b) -> void:
	var dir := Vector3(0.3, 0.9, 0.2).normalized()
	var root := Node3D.new()
	main.add_child(root)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.04
	pm.bottom_radius = 0.04
	pm.height = 2.4
	pole.mesh = pm
	pole.position = Vector3(0, 1.2, 0)
	pole.material_override = Destructible.make_material(Color("#c8c8d0"), 0.3)
	root.add_child(pole)
	var cloth := MeshInstance3D.new()
	var flm := BoxMesh.new()
	flm.size = Vector3(1.1, 0.7, 0.04)
	cloth.mesh = flm
	cloth.position = Vector3(0.57, 2.0, 0)
	cloth.material_override = Destructible.make_material(Color("#d94a3a"), 0.5)
	root.add_child(cloth)
	# footprints leading away from it, going nowhere
	for i in 6:
		var fp := MeshInstance3D.new()
		var fpm := BoxMesh.new()
		fpm.size = Vector3(0.14, 0.02, 0.3)
		fp.mesh = fpm
		fp.position = Vector3(0.6 + float(i) * 0.5, 0.01, 0.4 + sin(float(i) * 1.2) * 0.3)
		fp.material_override = Destructible.make_material(Color("#8a8a90"), 0.02)
		root.add_child(fp)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## An abandoned rover, still faithfully parked. F reads its status.
func _mars_rover(b) -> void:
	var dir := Vector3(-0.5, 0.6, 0.4).normalized()
	var root := Node3D.new()
	main.add_child(root)
	var bodym := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.4, 0.9)
	bodym.mesh = bm
	bodym.position = Vector3(0, 0.55, 0)
	bodym.material_override = Destructible.make_material(Color("#d8d8e0"), 0.3)
	root.add_child(bodym)
	for sx in [-0.55, 0.55]:
		for szp in [-0.35, 0.0, 0.35]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.18
			wm.bottom_radius = 0.18
			wm.height = 0.12
			wheel.mesh = wm
			wheel.rotation_degrees = Vector3(0, 0, 90)
			wheel.position = Vector3(sx, 0.18, szp)
			wheel.material_override = Destructible.make_material(Color("#2a2a30"), 0.1)
			root.add_child(wheel)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.03
	mm.bottom_radius = 0.03
	mm.height = 0.7
	mast.mesh = mm
	mast.position = Vector3(0.35, 1.1, 0)
	mast.material_override = Destructible.make_material(Color("#8a8a94"), 0.2)
	root.add_child(mast)
	var cam := MeshInstance3D.new()
	var cmm := BoxMesh.new()
	cmm.size = Vector3(0.22, 0.12, 0.1)
	cam.mesh = cmm
	cam.position = Vector3(0.35, 1.5, 0)
	cam.material_override = Destructible.make_material(Color("#3a3a44"), 0.3)
	root.add_child(cam)
	var panel := MeshInstance3D.new()
	var pnm := BoxMesh.new()
	pnm.size = Vector3(0.9, 0.03, 0.5)
	panel.mesh = pnm
	panel.position = Vector3(-0.2, 0.8, 0)
	panel.rotation_degrees = Vector3(0, 0, 8)
	panel.material_override = Destructible.make_material(Color("#1a3a6e"), 0.6)
	root.add_child(panel)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Snow-capped mountain: stone cone with a white tip.
func _earth_mountain(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	# mountains belong to their planet: bigger world, bigger ranges
	var sf: float = maxf(1.0, b.radius / 62.0)
	var h := randf_range(6.0, 12.0) * sf
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = h * 0.55
	cm.height = h
	cm.radial_segments = 7   # jagged, not perfect
	cone.mesh = cm
	cone.position = Vector3(0, h * 0.5 - 0.4, 0)
	# polar ranges are snowed in to the roots, not just capped
	var rockc := Color("#dfe6ee") if absf(dir.y) > 0.68 else Color("#5a564e")
	cone.material_override = Destructible.make_material(rockc, 0.05)
	root.add_child(cone)
	var snow := MeshInstance3D.new()
	var sm2 := CylinderMesh.new()
	sm2.top_radius = 0.0
	sm2.bottom_radius = h * 0.18
	sm2.height = h * 0.32
	sm2.radial_segments = 7
	snow.mesh = sm2
	snow.position = Vector3(0, h - h * 0.16 - 0.4, 0)
	snow.material_override = Destructible.make_material(Color("#eef2f6"), 0.2)
	root.add_child(snow)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## A lake: glassy blue disc with a sandy rim, flush with the ground.
func _earth_lake(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	# lakes scale with their world too
	var sf: float = maxf(1.0, b.radius / 62.0)
	var r := randf_range(4.0, 8.0) * sf
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = r * 1.15
	rm.bottom_radius = r * 1.15
	rm.height = 0.08
	rim.mesh = rm
	rim.material_override = Destructible.make_material(Color("#c8b078"), 0.05)
	root.add_child(rim)
	var water := MeshInstance3D.new()
	var wm2 := CylinderMesh.new()
	wm2.top_radius = r
	wm2.bottom_radius = r
	wm2.height = 0.1
	water.mesh = wm2
	water.position = Vector3(0, 0.04, 0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.1, 0.35, 0.6, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.05
	wmat.metallic = 0.4
	water.material_override = wmat
	root.add_child(water)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Venus fissure: a glowing crack venting the heat below.
func _venus_vent(b, dir: Vector3) -> void:
	var root := Node3D.new()
	main.add_child(root)
	for i in 4:
		var seg := MeshInstance3D.new()
		var sm3 := BoxMesh.new()
		sm3.size = Vector3(randf_range(0.4, 0.8), 0.15, randf_range(1.6, 3.0))
		seg.mesh = sm3
		seg.position = Vector3(randf_range(-0.8, 0.8), 0.02, float(i) * 2.2 - 3.3)
		seg.rotation_degrees = Vector3(0, randf_range(-25, 25), 0)
		seg.material_override = Destructible.make_material(Color("#ff6a1a"), 2.2)
		root.add_child(seg)
	root.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)

## Translucent atmosphere shell (venus haze, earth cloud deck).
func _add_shell(b, col: Color, scale_f: float, cloudy: bool) -> void:
	var shell := MeshInstance3D.new()
	var sm4 := SphereMesh.new()
	sm4.radius = b.radius * scale_f
	sm4.height = b.radius * scale_f * 2.0
	sm4.radial_segments = 48
	sm4.rings = 24
	shell.mesh = sm4
	if cloudy:
		var csh := Shader.new()
		csh.code = "shader_type spatial;\nrender_mode blend_mix, cull_back, shadows_disabled;\nvarying vec3 vn;\n" \
			+ PlanetLooks._NOISE_GLSL + """
void vertex(){ vn = NORMAL; }
void fragment(){
	vec3 n = normalize(vn);
	float c = fbm(n * 4.0 + vec3(TIME * 0.006, 0.0, TIME * 0.004));
	ALBEDO = vec3(1.0);
	ALPHA = smoothstep(0.52, 0.72, c) * 0.75;
	ROUGHNESS = 1.0;
}
"""
		var cmat := ShaderMaterial.new()
		cmat.shader = csh
		shell.material_override = cmat
	else:
		var hmat := StandardMaterial3D.new()
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.albedo_color = col
		hmat.roughness = 1.0
		shell.material_override = hmat
	main.add_child(shell)
	shell.global_position = b.center

## One carved rock needle at `alt` along `cd` (base shards only when
## it stands on actual ground).
func _h_spike(b, cd: Vector3, alt: float, hrng: RandomNumberGenerator) -> void:
	var sb8 := main._basis_from_up(cd)
	var segs := 3 + hrng.randi() % 3
	var sh8 := 0.0
	var bw := hrng.randf_range(1.4, 2.6)
	for sg in segs:
		var nk := MeshInstance3D.new()
		var nkm := CylinderMesh.new()
		var frac := 1.0 - float(sg) / float(segs)
		nkm.bottom_radius = bw * frac
		nkm.top_radius = bw * maxf(0.06, frac - 1.0 / float(segs)) * 0.8
		nkm.height = hrng.randf_range(2.2, 4.6)
		nkm.radial_segments = 6
		nk.mesh = nkm
		nk.material_override = Surfaces.stone(
			Color("#6f655a").lightened(float(sg) * 0.06))
		var nsh := CylinderShape3D.new()
		nsh.radius = maxf(0.12, nkm.bottom_radius * 0.8)
		nsh.height = nkm.height
		main._rockify(nk, nsh)
		main.add_child(nk)
		nk.global_transform = Transform3D(sb8,
			b.center + cd * (alt + sh8 + nkm.height * 0.5 - 0.4))
		nk.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
		sh8 += nkm.height * 0.94
	if alt <= float(b.radius) + 0.01:
		for sh9 in 2:
			var lsh := MeshInstance3D.new()
			var lshm := BoxMesh.new()
			lshm.size = Vector3(0.5, hrng.randf_range(1.6, 3.0), 0.5)
			lsh.mesh = lshm
			lsh.material_override = Surfaces.stone(Color("#665c50"))
			var lbs := BoxShape3D.new()
			lbs.size = lshm.size
			main._rockify(lsh, lbs)
			main.add_child(lsh)
			lsh.global_transform = Transform3D(sb8,
				b.center + cd * (alt + lshm.size.y * 0.3))
			lsh.rotate_object_local(Vector3.RIGHT, hrng.randf_range(-0.5, 0.5))
			lsh.rotate_object_local(Vector3.BACK, hrng.randf_range(-0.5, 0.5))
			lsh.position += sb8 * Vector3(hrng.randf_range(-2.2, 2.2), 0,
				hrng.randf_range(-2.2, 2.2))

## Varnisol fauna is WEIRD: the gentle planet grows strange meat.
## Every animal wears something the rest of the universe doesn't --
## a glowing lantern stalk, forked antlers, or a moss pelt with
## bioluminescent spots. Sometimes two of those.
func _varnisolify(an: Animal) -> void:
	# EXOTIC two-tone hide first: alternating parts in a paired palette
	# no other planet uses. These are not verdant's animals.
	var pals: Array = [["#3ae0c8", "#7a2a8f"], ["#e05a9a", "#2a2f6e"],
		["#d8c84a", "#3a6a4a"], ["#ff8a3a", "#2a4a6e"], ["#b8e0e8", "#5a3a2a"]]
	var pal: Array = pals[randi() % pals.size()]
	# every individual gets its own silhouette too: one stretch vector
	# applied to all its parts -- lanky, squat, towering, wide
	var stretch := Vector3(randf_range(0.8, 1.2), randf_range(0.95, 1.6),
		randf_range(0.8, 1.2))
	var mi_i := 0
	for c in an.find_children("*", "MeshInstance3D", true, false):
		if c is MeshInstance3D:
			c.material_override = Destructible.make_material(
				Color(str(pal[mi_i % 2])), 0.3)
			c.scale = c.scale * stretch
			mi_i += 1
	# ALWAYS two distinct adornments: no plain animals on Varnisol
	var p1 := randi() % 5
	var picks: Array = [p1, (p1 + 1 + randi() % 4) % 5]
	for pick in picks:
		match int(pick):
			0:
				# lantern stalk: anglerfish of the pines
				var stalk := MeshInstance3D.new()
				var stm := CylinderMesh.new()
				stm.top_radius = 0.03
				stm.bottom_radius = 0.05
				stm.height = 0.9
				stalk.mesh = stm
				stalk.material_override = Destructible.make_material(Color("#3a4a3a"), 0.1)
				stalk.position = Vector3(0, 1.15, 0)
				stalk.rotation_degrees = Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
				an.add_child(stalk)
				var bulb := MeshInstance3D.new()
				var blm := SphereMesh.new()
				blm.radius = 0.15
				blm.height = 0.3
				bulb.mesh = blm
				bulb.material_override = Destructible.make_material(Color("#8fffe0"), 2.4)
				bulb.position = Vector3(0, 0.52, 0)
				stalk.add_child(bulb)
			1:
				# forked antlers, asymmetric on purpose
				for side in [-1.0, 1.0]:
					var beam := MeshInstance3D.new()
					var bem := CylinderMesh.new()
					bem.top_radius = 0.025
					bem.bottom_radius = 0.05
					bem.height = randf_range(0.55, 0.85)
					beam.mesh = bem
					beam.material_override = Destructible.make_material(Color("#6a5138"), 0.1)
					beam.position = Vector3(side * 0.22, 0.95, -0.1)
					beam.rotation_degrees = Vector3(randf_range(-20, 5), 0, side * randf_range(24, 40))
					an.add_child(beam)
					for tn in 2:
						var tine := MeshInstance3D.new()
						var tnm := CylinderMesh.new()
						tnm.top_radius = 0.012
						tnm.bottom_radius = 0.028
						tnm.height = randf_range(0.25, 0.4)
						tine.mesh = tnm
						tine.material_override = beam.material_override
						tine.position = Vector3(0, 0.1 + 0.22 * float(tn), 0)
						tine.rotation_degrees = Vector3(0, 0, side * randf_range(30, 55))
						beam.add_child(tine)
			2:
				# moss pelt with glow spots: the forest claims its own
				for mi2 in 3:
					var moss := MeshInstance3D.new()
					var mm2 := BoxMesh.new()
					mm2.size = Vector3(randf_range(0.3, 0.55), 0.08, randf_range(0.3, 0.5))
					moss.mesh = mm2
					moss.material_override = Destructible.make_material(Color("#2f5a30"), 0.15)
					moss.position = Vector3(randf_range(-0.25, 0.25), 0.75 + randf_range(0.0, 0.15),
						randf_range(-0.3, 0.3))
					moss.rotation_degrees.y = randf() * 360.0
					an.add_child(moss)
				for gi in 2:
					var spot := MeshInstance3D.new()
					var spm2 := SphereMesh.new()
					spm2.radius = 0.05
					spm2.height = 0.1
					spot.mesh = spm2
					spot.material_override = Destructible.make_material(Color("#a0ff6a"), 2.0)
					spot.position = Vector3(randf_range(-0.3, 0.3), 0.72, randf_range(-0.3, 0.3))
					an.add_child(spot)
			3:
				# quill fan: a peacock tail of thin spines
				for qi in 5:
					var quill := MeshInstance3D.new()
					var qm := CylinderMesh.new()
					qm.top_radius = 0.0
					qm.bottom_radius = 0.035
					qm.height = randf_range(0.6, 0.9)
					quill.mesh = qm
					quill.material_override = Destructible.make_material(
						Color(str(pal[qi % 2])), 0.8)
					quill.position = Vector3(0, 0.7, 0.35)
					quill.rotation_degrees = Vector3(-38.0, 0, -40.0 + 20.0 * float(qi))
					an.add_child(quill)
			4:
				# a single spiral horn: stacked shrinking rings up a cone
				var horn := MeshInstance3D.new()
				var hm9 := CylinderMesh.new()
				hm9.top_radius = 0.0
				hm9.bottom_radius = 0.09
				hm9.height = 0.85
				horn.mesh = hm9
				horn.material_override = Destructible.make_material(Color("#e8e0cc"), 0.4)
				horn.position = Vector3(0, 1.25, -0.15)
				horn.rotation_degrees = Vector3(randf_range(-12, 4), 0, 0)
				an.add_child(horn)
				for hr in 3:
					var band := MeshInstance3D.new()
					var btm := TorusMesh.new()
					btm.inner_radius = 0.05 - 0.012 * float(hr)
					btm.outer_radius = 0.085 - 0.018 * float(hr)
					band.mesh = btm
					band.material_override = Destructible.make_material(
						Color(str(pal[hr % 2])), 0.7)
					band.position = Vector3(0, -0.22 + 0.22 * float(hr), 0)
					horn.add_child(band)
