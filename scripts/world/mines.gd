class_name Mines
extends WorldPart
## Ore, crates and the mine shafts, and how they all grow back.

var main: Main

var _crate_beds: Array = []
var _regen_t: float = 6.0
var _ore_t: float = 4.0
var _mines: Array = []   # per-planet mine registry

var MINE_DIRS := {
	"Home": Vector3(0.6, 0.45, -0.66).normalized(),
	"Circuitia": Vector3(-0.5, 0.7, 0.4).normalized(),
	"Logica": Vector3(0.8, -0.3, 0.5).normalized(),
	"Pi": Vector3(-0.3, -0.8, 0.5).normalized(),
	"Verdant": Vector3(0.7, 0.2, 0.7).normalized(),
	"Crystalia": Vector3(-0.6, 0.5, -0.6).normalized(),
	"Mercury": Vector3(0.4, 0.6, 0.7).normalized(),
	"Mars": Vector3(-0.7, 0.4, -0.6).normalized(),
	"Extroma": Vector3(0.5, -0.6, 0.6).normalized(),
	"Xero": Vector3(-0.4, 0.7, 0.6).normalized(),
	"Tutoria": Tutorial.ORE_DIR.normalized(),   # the tutorial's teaching mine
}

var _palette := [
	Color("#ff5964"), Color("#ffd166"), Color("#06d6a0"),
	Color("#4cc9f0"), Color("#b388ff"), Color("#ff8c42"),
]

## Off-world resource nodes (mid-game: raw iridium etc).
## Resource deposits look like WHAT THEY ARE: boulders in the resource's
## colour -- glowing only when the ore itself glows. No more green towers.
const RES_LOOK := {
	"coal":      {"col": Color("#1e1e22"), "emit": 0.1},
	"raw_ingot": {"col": Color("#a24bff"), "emit": 0.8},
	"raw_irid":  {"col": Color("#2a8f6a"), "emit": 0.8},
	"ultima":    {"col": Color("#7df9ff"), "emit": 2.2},
	"uranium":   {"col": Color("#5aff3a"), "emit": 2.5},
	"sulfur":    {"col": Color("#e8d44a"), "emit": 0.5},
}

func _spawn_res_nodes(b, count: int, res: String, per: int,
		col_override: Color = Color.BLACK, emit_override: float = -1.0) -> void:
	count = main._n(count)
	var look: Dictionary = RES_LOOK.get(res, {"col": Color("#2a8f6a"), "emit": 1.0})
	if col_override != Color.BLACK:
		look = {"col": col_override, "emit": emit_override if emit_override >= 0.0 else 1.0}
	for i in count:
		var nd := Destructible.new()
		nd.rock = true
		var s := randf_range(1.2, 2.2)
		nd.setup(Vector3(s, s * randf_range(0.8, 1.3), s), look["col"], 2, 4,
			float(look["emit"]), 0.0, res, per)
		main.add_child(nd)
		(func() -> void:
			_dress_ore(nd, res, s)).call_deferred()
		var d := main._surface_dir()
		# half-buried: deposits GROW out of the ground, they don't balance on it
		nd.global_transform = Transform3D(main._basis_from_up(d), b.center + d * (b.radius + s * 0.08))

## Every ore is ITS OWN THING: unique rock skin + embedded features,
## not a tinted cube. Ultima and prism boil with their glows; uranium is
## pitchblende -- near-black with sickly green veins.
## Ore deposits are CRYSTAL FORMATIONS: clusters of angular prisms
## growing out of the ground, tinted like the terrain they grew from.
## You spot them by shape and a low inner glow -- not traffic-cone paint.
func _dress_ore(nd: Node3D, res: String, s: float) -> void:
	if not is_instance_valid(nd):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(nd.global_position.x * 13.0 + nd.global_position.z * 7.0)) + 3
	var b = Universe.nearest(nd.global_position)
	var surf: Color = b.color if b != null else Color("#5a5a5e")
	var scol := surf.darkened(0.22)
	var look: Dictionary = RES_LOOK.get(res, {"col": Color("#c0c0c0")})
	var glow: Color = look["col"]
	# green worlds keep coal in DIRT: a soil mound with glossy black
	# lumps sticking out, instead of crystal shards
	var dirt_coal: bool = res == "coal" and b != null \
		and str(b.kind) in ["life", "varnisol", "earth"]
	# NO boulder: the old base rock is flattened into a flush terrain
	# pad, so the crystals rise straight out of the ground
	var rock_mat := Surfaces.stone(Color("#5a4630") if dirt_coal else scol)
	for ch in nd.get_children():
		if ch is MeshInstance3D:
			ch.material_override = rock_mat
			ch.scale = Vector3(1.15, 0.22 if dirt_coal else 0.16, 1.15)
			ch.position.y -= s * (0.24 if dirt_coal else 0.28)
	if dirt_coal:
		var gloss := StandardMaterial3D.new()
		gloss.albedo_color = Color("#0c0c10")
		gloss.roughness = 0.15
		gloss.metallic = 0.35
		for i in rng.randi_range(5, 7):
			var lump := MeshInstance3D.new()
			var lm := BoxMesh.new()
			var ls := s * rng.randf_range(0.2, 0.38)
			lm.size = Vector3(ls, ls, ls)
			lump.mesh = lm
			lump.material_override = gloss
			lump.position = Vector3(rng.randf_range(-0.45, 0.45) * s,
				rng.randf_range(0.0, 0.2) * s, rng.randf_range(-0.45, 0.45) * s)
			lump.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
			nd.add_child(lump)
		return
	# shards: surface-tinted crystal prisms with a faint ore-colored
	# inner light (ultima/prism keep their true materials -- they ARE glow)
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = scol.lightened(0.14)
	shard_mat.roughness = 0.28
	shard_mat.metallic = 0.18
	shard_mat.emission_enabled = true
	shard_mat.emission = glow
	shard_mat.emission_energy_multiplier = 0.24
	var smat: Material = shard_mat
	if res == "ultima":
		smat = Surfaces.portal(Color("#7df9ff"))
	elif res == "prism":
		smat = Human._prism_material()
	for i in rng.randi_range(4, 7):
		var spk := MeshInstance3D.new()
		var pm := PrismMesh.new()
		var hgt := s * rng.randf_range(0.7, 1.9)
		pm.size = Vector3(s * rng.randf_range(0.2, 0.34), hgt,
			s * rng.randf_range(0.2, 0.34))
		spk.mesh = pm
		spk.material_override = smat
		spk.position = Vector3(rng.randf_range(-0.42, 0.42) * s, hgt * 0.18,
			rng.randf_range(-0.42, 0.42) * s)
		spk.rotation = Vector3(rng.randf_range(-0.42, 0.42), rng.randf() * TAU,
			rng.randf_range(-0.42, 0.42))
		nd.add_child(spk)

func _register_crates(b, count: int, value: int) -> void:
	count = main._n(count)
	var grp := "brk_" + str(b.name)
	_crate_beds.append({"body": b, "value": value, "group": grp, "target": count})
	_scatter_crates(b, count, value, grp)

func _scatter_crates(b, count: int, value: int, grp: String) -> void:
	for i in count:
		var d := Destructible.new()
		var kind := randi() % 3
		var size: Vector3
		match kind:
			0:
				var s := randf_range(1.2, 2.6)
				size = Vector3(s, s, s)
			1:
				size = Vector3(randf_range(1.4, 2.8), randf_range(3.0, 7.0), randf_range(1.4, 2.8))
			_:
				size = Vector3(randf_range(2.4, 4.5), randf_range(0.7, 1.4), randf_range(2.4, 4.5))
		d.setup(size, _palette[randi() % _palette.size()], 1, value)
		main.add_child(d)
		d.add_to_group(grp)
		var dir := main._surface_dir()
		d.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * (b.radius + size.y * 0.5))

func _regen_crates(delta: float) -> void:
	_regen_t -= delta
	if _regen_t > 0.0:
		return
	_regen_t = 6.0
	for bed in _crate_beds:
		var have := get_tree().get_nodes_in_group(bed["group"]).size()
		if have < int(bed["target"]):
			_scatter_crates(bed["body"], mini(int(bed["target"]) - have, 12), int(bed["value"]), bed["group"])

## The mine on Home gets clue ARROWS. Other planets have mines too --
## no arrows there, just an open hole you can SEE INTO. Figure it out.
func _spawn_mine_clues(b) -> void:
	var dir: Vector3 = MINE_DIRS["Home"]
	_build_mine(b, dir, "raw_ingot", 6, Color("#a24bff"))
	var mine_pos: Vector3 = b.center + dir * b.radius
	for i in 9:
		var d := main._surface_dir()
		var pos: Vector3 = b.center + d * b.radius
		var to_mine: Vector3 = mine_pos - pos
		var tangent := to_mine - d * to_mine.dot(d)
		if tangent.length() < 2.0:
			continue
		_arrow(pos + d * 0.15, d, tangent.normalized())

## A full mine: open see-through mouth, shaft into the planet, ore
## chamber with a furnace, exit gate that drops you BESIDE the hole.
func _build_mine(b, dir: Vector3, res_id: String, res_n: int, ore_col: Color, ore_count: int = 26) -> void:
	var C: Vector3 = b.center
	var R: float = b.radius
	var B := main._basis_from_up(dir)
	var cham_y := R - 21.0

	# glowing rim marking the mouth
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.4
	tm.outer_radius = 4.6
	rim.mesh = tm
	rim.material_override = Destructible.make_material(Color("#6a3aa0"), 1.2)
	main.add_child(rim)
	rim.global_transform = Transform3D(B, C + dir * (R + 0.3))

	# shaft: 4 walls, open top and bottom -- wide enough to jetpack out
	var shaft_specs := [
		[Vector3(0.6, 17, 8.6), Vector3(4.3, 0, 0)],
		[Vector3(0.6, 17, 8.6), Vector3(-4.3, 0, 0)],
		[Vector3(8.6, 17, 0.6), Vector3(0, 0, 4.3)],
		[Vector3(8.6, 17, 0.6), Vector3(0, 0, -4.3)],
	]
	for sspec in shaft_specs:
		_mine_box(B, C + B * (Vector3(sspec[1].x, R - 6.5, sspec[1].z)), sspec[0], Color("#241436"), 0.2)

	# APRON: flush collision ring around the mouth. The mesh cut is
	# ragged triangles stretching past the square shaft; this invisible
	# floor stops jumps at the crack from slipping into the hollow
	var aout: float = clampf(4.8 + R * 0.14, 10.0, 30.0)
	var aw := aout - 4.45
	var amid := (aout + 4.45) * 0.5
	for aspec in [[Vector3(aout * 2.0, 0.5, aw), Vector3(0, 0, amid)],
			[Vector3(aout * 2.0, 0.5, aw), Vector3(0, 0, -amid)],
			[Vector3(aw, 0.5, 8.9), Vector3(amid, 0, 0)],
			[Vector3(aw, 0.5, 8.9), Vector3(-amid, 0, 0)]]:
		var ab9 := StaticBody3D.new()
		var acs := CollisionShape3D.new()
		var abs9 := BoxShape3D.new()
		abs9.size = aspec[0]
		acs.shape = abs9
		ab9.add_child(acs)
		main.add_child(ab9)
		ab9.global_transform = Transform3D(B, C + dir * (R - 0.27))
		ab9.translate_object_local(aspec[1])

	# chamber: floor, walls, ceiling with an 8x8 hole where the shaft lands
	_mine_box(B, C + B * Vector3(0, cham_y - 6.0, 0), Vector3(36, 1, 36), Color("#241436"), 0.15)
	for w in [[Vector3(1, 12, 36), Vector3(17.5, 0, 0)], [Vector3(1, 12, 36), Vector3(-17.5, 0, 0)],
			[Vector3(36, 12, 1), Vector3(0, 0, 17.5)], [Vector3(36, 12, 1), Vector3(0, 0, -17.5)]]:
		_mine_box(B, C + B * (Vector3(w[1].x, cham_y, w[1].z)), w[0], Color("#241436"), 0.1)
	for cspec in [[Vector3(36, 1, 14.0), Vector3(0, 6, 11.0)], [Vector3(36, 1, 14.0), Vector3(0, 6, -11.0)],
			[Vector3(14.0, 1, 8.0), Vector3(11.0, 6, 0)], [Vector3(14.0, 1, 8.0), Vector3(-11.0, 6, 0)]]:
		_mine_box(B, C + B * (Vector3(cspec[1].x, cham_y + cspec[1].y, cspec[1].z)), cspec[0], Color("#241436"), 0.1)
	# glowing beam marking the way out
	var beam := MeshInstance3D.new()
	var bm2 := CylinderMesh.new()
	bm2.top_radius = 0.15
	bm2.bottom_radius = 0.15
	bm2.height = 20.0
	beam.mesh = bm2
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(1.0, 0.88, 0.4, 0.25)
	bmat.emission_enabled = true
	bmat.emission = Color("#ffe066")
	bmat.emission_energy_multiplier = 1.5
	beam.material_override = bmat
	main.add_child(beam)
	beam.global_transform = Transform3D(B, C + dir * (R - 12.0))

	# light it
	for ly in [R - 8.0, cham_y]:
		var l := OmniLight3D.new()
		l.light_energy = 1.8
		l.omni_range = 40.0
		main.add_child(l)
		l.global_position = C + dir * ly

	# collar: the cut faces gape wider than the shaft -- seal the gap
	for cspec9 in [[Vector3(14.0, 9.0, 0.6), Vector3(0, 0, 3.4)],
			[Vector3(14.0, 9.0, 0.6), Vector3(0, 0, -3.4)],
			[Vector3(0.6, 9.0, 14.0), Vector3(3.4, 0, 0)],
			[Vector3(0.6, 9.0, 14.0), Vector3(-3.4, 0, 0)]]:
		var colb := StaticBody3D.new()
		var colcs := CollisionShape3D.new()
		var colbs := BoxShape3D.new()
		colbs.size = cspec9[0]
		colcs.shape = colbs
		colb.add_child(colcs)
		main.add_child(colb)
		colb.global_transform = Transform3D(B, C + dir * (R - 2.5))
		colb.translate_object_local(cspec9[1])
	var mine := {
		"body": b, "dir": dir, "B": B, "cham_y": cham_y,
		"group": "mine_" + str(b.name), "res": res_id, "res_n": res_n,
		"color": ore_col, "count": ore_count,
	}
	_mines.append(mine)
	_spawn_chamber_ore(mine, ore_count)
	# CAVE DRESSING: stalactites off the ceiling, stalagmites off the
	# floor, rubble -- and in the Dude system (Verdant excepted) the
	# shafts are TECHY: steel support ribs and glowing conduit strips.
	var techy: bool = b.center.length() < 12000.0 and str(b.kind) != "life"
	var drng := RandomNumberGenerator.new()
	drng.seed = int(b.radius * 77.0) + str(b.name).length()
	var rockc := Color("#3a2f48")
	for i in 26:
		var px := drng.randf_range(-15.0, 15.0)
		var pz := drng.randf_range(-15.0, 15.0)
		if absf(px) < 5.0 and absf(pz) < 5.0:
			continue   # the shaft landing stays clear
		var hang := drng.randf() < 0.5
		var tip := MeshInstance3D.new()
		var tcm := CylinderMesh.new()
		var trr := drng.randf_range(0.25, 0.55)
		tcm.top_radius = trr if hang else 0.0
		tcm.bottom_radius = 0.0 if hang else trr
		tcm.height = drng.randf_range(1.2, 3.6)
		tcm.radial_segments = 7
		tip.mesh = tcm
		tip.material_override = Surfaces.stone(rockc.lightened(drng.randf() * 0.18))
		main.add_child(tip)
		var ty := (cham_y + 5.4 - tcm.height * 0.5) if hang \
			else (cham_y - 5.4 + tcm.height * 0.5)
		tip.global_transform = Transform3D(B, C + B * Vector3(px, ty, pz))
	for i in 10:
		var rb9 := MeshInstance3D.new()
		var rbm9 := BoxMesh.new()
		var rs9 := drng.randf_range(0.4, 1.1)
		rbm9.size = Vector3(rs9, rs9 * 0.7, rs9)
		rb9.mesh = rbm9
		rb9.material_override = Surfaces.stone(rockc.lightened(drng.randf() * 0.12))
		main.add_child(rb9)
		rb9.global_transform = Transform3D(B, C + B * Vector3(
			drng.randf_range(-15.0, 15.0), cham_y - 5.3, drng.randf_range(-15.0, 15.0)))
		rb9.rotate_object_local(Vector3.UP, drng.randf() * TAU)
	if techy:
		var steel9 := Surfaces.metal(Color("#4a505c"))
		for i in 8:
			# steel support ribs pinned along the walls
			var along := drng.randf_range(-14.0, 14.0)
			var wall9 := i % 4
			var wx: float = [16.6, -16.6, along, along][wall9]
			var wz: float = [along, along, 16.6, -16.6][wall9]
			var rib := MeshInstance3D.new()
			var ribm := BoxMesh.new()
			ribm.size = Vector3(0.6, 11.5, 0.6)
			rib.mesh = ribm
			rib.material_override = steel9
			main.add_child(rib)
			rib.global_transform = Transform3D(B, C + B * Vector3(wx, cham_y, wz))
		for espec9 in [[Vector3(0, 5.55, 16.1), Vector3(32, 0.1, 0.3)],
				[Vector3(0, 5.55, -16.1), Vector3(32, 0.1, 0.3)],
				[Vector3(16.1, 5.55, 0), Vector3(0.3, 0.1, 32)],
				[Vector3(-16.1, 5.55, 0), Vector3(0.3, 0.1, 32)]]:
			# conduit glow strips tracing the ceiling edges
			var strip := MeshInstance3D.new()
			var stm9 := BoxMesh.new()
			stm9.size = espec9[1]
			strip.mesh = stm9
			strip.material_override = Destructible.make_material(Color("#5adfff"), 1.8)
			main.add_child(strip)
			strip.global_transform = Transform3D(B,
				C + B * (Vector3(espec9[0].x, cham_y + espec9[0].y, espec9[0].z)))
	# no free furnace. bring your own machines.
	# exit drops you BESIDE the mouth, not back down the hole
	var out := Gate.new().configure({
		"target": C + dir * (R + 1.5) + B.x * 9.0, "zone": "",
		"label": "MINE EXIT", "color": Color("#ffe066")})
	main.add_child(out)
	out.global_transform = Transform3D(B, C + B * Vector3(0, cham_y - 5.5, -14))

func _mine_box(B: Basis, pos: Vector3, size: Vector3, c: Color, emit: float) -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	# stone shader, not flat plastic -- caves are made of rock
	mi.material_override = Surfaces.stone(c.lightened(0.12)) if emit <= 0.25 \
		else Destructible.make_material(c, emit)
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = size
	col.shape = cs
	body.add_child(col)
	main.add_child(body)
	body.global_transform = Transform3D(B, pos)

## Rich chamber ore for one mine (what it drops depends on the planet).
func _spawn_chamber_ore(m: Dictionary, n: int) -> void:
	var b = m["body"]
	var B: Basis = m["B"]
	var cham_y: float = m["cham_y"]
	for i in n:
		var ore := Destructible.new()
		var s := randf_range(1.4, 2.6)
		ore.setup(Vector3(s, s, s), m["color"], 2, 5, 1.8, 0.0, str(m["res"]), int(m["res_n"]))
		main.add_child(ore)
		var res_name := str(m["res"])
		(func() -> void:
			_dress_ore(ore, res_name, s)).call_deferred()
		ore.add_to_group(str(m["group"]))
		ore.add_to_group("mine_ore")
		ore.global_transform = Transform3D(B,
			b.center + B * Vector3(randf_range(-15, 15), cham_y - 5.5 + s * 0.5, randf_range(-15, 15)))

func _regen_ore(delta: float) -> void:
	_ore_t -= delta
	if _ore_t > 0.0:
		return
	_ore_t = 4.0
	for m in _mines:
		var cap := int(m.get("count", 26))
		var have := get_tree().get_nodes_in_group(str(m["group"])).size()
		if have < cap:
			_spawn_chamber_ore(m, mini(cap - have, 8))

func _arrow(pos: Vector3, up: Vector3, fwd: Vector3) -> void:
	var x := up.cross(fwd).normalized()
	var node := Node3D.new()
	main.add_child(node)
	node.global_transform = Transform3D(Basis(x, up, fwd).orthonormalized(), pos)
	var mat := Destructible.make_material(Color("#ffe066"), 4.0)
	var shaft := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.12, 1.8)
	shaft.mesh = bm
	shaft.material_override = mat
	shaft.position = Vector3(0, 0, -0.2)
	node.add_child(shaft)
	var head := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.0
	hm.bottom_radius = 0.6
	hm.height = 1.0
	hm.radial_segments = 4
	head.mesh = hm
	head.rotation_degrees = Vector3(90, 0, 0)   # point the cone along +Z
	head.position = Vector3(0, 0, 1.2)
	head.material_override = mat
	node.add_child(head)

## Every mine entrance in the universe (for the locator).
func mine_positions() -> Array:
	var out: Array = []
	for pname in MINE_DIRS:
		var b = Universe.body_named(pname)
		if b != null:
			out.append(b.center + MINE_DIRS[pname].normalized() * b.radius)
	return out
