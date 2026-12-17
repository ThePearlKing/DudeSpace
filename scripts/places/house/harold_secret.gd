class_name HaroldSecret
extends Part
## Harold's bookshelf, the riddle wall and what is behind it.

var house: House

const RIDDLE_ITEMS := ["ultima", "prism", "circle", "noodle", "uranium"]

const RIDDLES := [
	"I AM THE LAST THING THE MOUNTAIN SAYS\nBEFORE IT SAYS NOTHING.\nSHIPS DRINK MY LIGHT.\nBRING ME.",
	"I TAKE ONE TRUTH\nAND TELL IT SEVEN WAYS.\nNONE OF THEM LIE.\nBRING ME.",
	"I BEGIN NOWHERE. I END NOWHERE.\nI AM WORTH MORE THAN BOTH.\nBRING ME.",
	"THE EYE ABOVE WOULD FORGIVE YOU\nANYTHING FOR ONE OF ME.\nCOOK ME FIRST.\nBRING ME.",
	"I AM PATIENT. I GLOW\nWITHOUT ASKING A FIRE.\nCOUNT YOUR FINGERS AFTER.\nBRING ME.",
]

var _hshelf: StaticBody3D = null
var _hshelf_open := false
var _hwall: StaticBody3D = null
var _hwall_home := Vector3.ZERO
var _hriddle_want := ""
var _halcove := Vector3.ZERO

class SecretBook extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.harold._harold_open_shelf()

class RiddleSlot extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.harold._harold_try_slot()

class LimeTetra extends StaticBody3D:
	func use() -> void:
		# clipped through the wall somehow? the stone does not care how
		# clever you are -- no answer, no prize
		if not Game.lime_wall_open:
			Sfx.play("denied", -14.0)
			var hud0 = get_tree().get_first_node_in_group("hud")
			if hud0:
				hud0.flash("it will not move while the wall stands")
			return
		Inventory.add_res("ltetra", 1)
		Game.lime_taken = true
		Save.save_progress()
		Sfx.play("learn", -6.0)
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			hud.flash("the LIME TETRAHEDRON. his spare. he always kept a spare")
		queue_free()

func _hbook_row(parent: Node3D, at: Vector3, w: float,
		rng: RandomNumberGenerator, gap0 := 99.0, gap1 := 99.0) -> void:
	var x9 := -w * 0.5
	while x9 < w * 0.5 - 0.06:
		var bw := rng.randf_range(0.05, 0.1)
		var bh := rng.randf_range(0.28, 0.42)
		if x9 + bw > gap0 and x9 < gap1:
			x9 = gap1 + rng.randf_range(0.01, 0.03)
			continue
		var bk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(bw, bh, 0.24)
		bk.mesh = bm
		# no decorative book is ever RED: red belongs to exactly one
		# book in this house, and that one opens a wall
		bk.material_override = house.shell._wallmat(Color.from_hsv(
			0.08 + rng.randf() * 0.75,
			rng.randf_range(0.25, 0.5), rng.randf_range(0.25, 0.55)), 0.02)
		parent.add_child(bk)
		bk.position = at + Vector3(x9 + bw * 0.5, bh * 0.5, 0)
		x9 += bw + rng.randf_range(0.005, 0.03)

func _hshelf_unit(at: Vector3, rng: RandomNumberGenerator,
		gap_row := -1) -> StaticBody3D:
	# a full bookcase: frame, four shelves, books crammed in
	var un := StaticBody3D.new()
	var wood := Color("#4a3b28")
	for fr in [[Vector3(2.4, 0.1, 0.5), Vector3(0, 0.05, 0)],
			[Vector3(2.4, 0.1, 0.5), Vector3(0, 3.15, 0)],
			[Vector3(0.1, 3.2, 0.5), Vector3(-1.15, 1.6, 0)],
			[Vector3(0.1, 3.2, 0.5), Vector3(1.15, 1.6, 0)],
			[Vector3(2.4, 3.2, 0.08), Vector3(0, 1.6, 0.24)]]:
		var fmi := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = fr[0] as Vector3
		fmi.mesh = fbm
		fmi.material_override = house.shell._wallmat(wood, 0.03)
		un.add_child(fmi)
		fmi.position = fr[1] as Vector3
	for sh in 3:
		var sm9 := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(2.2, 0.07, 0.44)
		sm9.mesh = sbm
		sm9.material_override = house.shell._wallmat(wood.lightened(0.12), 0.03)
		un.add_child(sm9)
		sm9.position = Vector3(0, 0.85 + 0.75 * float(sh), 0)
		if sh == gap_row:
			_hbook_row(un, Vector3(0, 0.9 + 0.75 * float(sh), 0.02), 2.15,
				rng, 0.555, 0.675)
		else:
			_hbook_row(un, Vector3(0, 0.9 + 0.75 * float(sh), 0.02), 2.15, rng)
	_hbook_row(un, Vector3(0, 0.14, 0.02), 2.15, rng)
	# collision hugs the FRAME (top, bottom, sides, back) so a look-ray
	# reaches the shelves themselves -- one book in this house answers
	for cspec in [[Vector3(2.4, 0.12, 0.5), Vector3(0, 0.05, 0)],
			[Vector3(2.4, 0.12, 0.5), Vector3(0, 3.15, 0)],
			[Vector3(0.12, 3.2, 0.5), Vector3(-1.15, 1.6, 0)],
			[Vector3(0.12, 3.2, 0.5), Vector3(1.15, 1.6, 0)],
			[Vector3(2.4, 3.2, 0.1), Vector3(0, 1.6, 0.24)],
			[Vector3(2.2, 0.08, 0.44), Vector3(0, 0.85, 0)],
			[Vector3(2.2, 0.08, 0.44), Vector3(0, 1.6, 0)],
			[Vector3(2.2, 0.08, 0.44), Vector3(0, 2.35, 0)]]:
		var cs9 := CollisionShape3D.new()
		var cb9 := BoxShape3D.new()
		cb9.size = cspec[0] as Vector3
		cs9.shape = cb9
		cs9.position = cspec[1] as Vector3
		un.add_child(cs9)
	house._iroot.add_child(un)
	un.global_position = at
	return un

func _build_harold_secret(c: Vector3, sz: Vector3, fy: float) -> void:
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var worn := Color("#8f8574")
	var wood := Color("#4a3b28")
	# the -X wall, rebuilt by hand with a 2.3-wide doorway at z = -2.0
	# (the room skipped that face for us)
	var dz0 := -3.15
	var dz1 := -0.85
	house.rooms._solid(c + Vector3(-hx, 0, (dz0 - hz) * 0.5),
		Vector3(1, sz.y, hz + dz0), worn)
	house.rooms._solid(c + Vector3(-hx, 0, (dz1 + hz) * 0.5),
		Vector3(1, sz.y, hz - dz1), worn)
	var hdh := sz.y - 2.9   # header: doorway top to ceiling
	house.rooms._solid(c + Vector3(-hx, sz.y * 0.5 - hdh * 0.5, (dz0 + dz1) * 0.5),
		Vector3(1, hdh, dz1 - dz0), worn)
	# age: dust patches on the walls, a cracked plank leaning by the door
	for dp in 5:
		house.rooms._deco(c + Vector3(rng.randf_range(-hx + 1.5, hx - 1.5),
			rng.randf_range(fy - c.y + 0.4, sz.y * 0.4),
			hz - 0.55), Vector3(rng.randf_range(0.8, 1.7), rng.randf_range(0.5, 1.1), 0.06),
			Color("#5c5449"), 0.0)
	house.rooms._deco(c + Vector3(hx - 1.1, fy - c.y + 1.15, hz - 0.9),
		Vector3(0.28, 2.3, 0.1), wood.darkened(0.2), 0.0)
	# THE LIBRARY: two honest bookcases, and the one that lies
	# backs to the WALL, books to the ROOM (they shipped reversed: 98
	# books all politely facing the plaster)
	_hshelf_unit(c + Vector3(-hx + 0.85, fy - c.y, 2.2), rng) \
		.rotation_degrees.y = -90.0
	_hshelf_unit(c + Vector3(2.2, fy - c.y, -hz + 0.85), rng) \
		.rotation_degrees.y = 180.0
	_hshelf = _hshelf_unit(c + Vector3(-hx + 0.85, fy - c.y, -2.0), rng, 1)
	_hshelf.rotation_degrees.y = -90.0
	# the book that is not a book: bound in red, sitting too proud
	if Game.harold_shelf_open:
		_hshelf_open = true
		_hshelf.position += Vector3(0, 0, 2.7)
	var bk := SecretBook.new()
	bk.host = house
	var bmi := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.1, 0.36, 0.26)
	bmi.mesh = bbm
	bmi.material_override = house.shell._wallmat(Color("#7a1f1f"), 0.12)
	bk.add_child(bmi)
	var bcs := CollisionShape3D.new()
	var bcb := BoxShape3D.new()
	# collider a whisker prouder than the mesh: the look-ray must find
	# THE BOOK, not the shelf board it stands on
	bcb.size = Vector3(0.16, 0.44, 0.56)
	bcs.shape = bcb
	bk.add_child(bcs)
	_hshelf.add_child(bk)
	# shoulder to shoulder in the middle row: same height, same depth,
	# flush with its neighbours. Only the COLOR tells.
	bk.position = Vector3(0.615, 1.815, 0.02)
	# THE PASSAGE: corridor west, then the shaft
	var cx := c + Vector3(-hx - 2.2, 0, -2.0)   # corridor center
	# NO SOFTLOCKS: a switch inside the passage opens the shelf-door
	# from behind, whatever state the world loaded in
	var lev := SecretBook.new()
	lev.host = house
	var lmi9 := MeshInstance3D.new()
	var lbm9 := BoxMesh.new()
	lbm9.size = Vector3(0.12, 0.3, 0.2)
	lmi9.mesh = lbm9
	lmi9.material_override = house.shell._wallmat(Color("#7a1f1f"), 0.4)
	lev.add_child(lmi9)
	var lcs9 := CollisionShape3D.new()
	var lcb9 := BoxShape3D.new()
	lcb9.size = Vector3(0.3, 0.5, 0.4)
	lcs9.shape = lcb9
	lev.add_child(lcs9)
	house._iroot.add_child(lev)
	lev.global_position = cx + Vector3(1.9, fy - c.y + 1.5, 1.0)
	house.rooms._solid(cx + Vector3(0, fy - c.y - 0.5, 0), Vector3(4.4, 1, 2.3), worn, 0.08,
		Surfaces.STONE)
	house.rooms._solid(cx + Vector3(0, fy - c.y + 3.4, 0), Vector3(4.4, 1, 2.3), worn, 0.08,
		Surfaces.STONE)
	house.rooms._solid(cx + Vector3(0, fy - c.y + 1.45, -1.65), Vector3(4.4, 4.9, 1), worn,
		0.08, Surfaces.STONE)
	house.rooms._solid(cx + Vector3(0, fy - c.y + 1.45, 1.65), Vector3(4.4, 4.9, 1), worn,
		0.08, Surfaces.STONE)
	# corridor ribs: stone arches marching toward the shaft
	for rb9 in [-1.4, 0.0, 1.4]:
		house.rooms._deco(cx + Vector3(rb9, fy - c.y + 2.75, 0), Vector3(0.35, 0.3, 2.3),
			Color("#4e4840"), 0.0)
		for rbz in [-1.05, 1.05]:
			house.rooms._deco(cx + Vector3(rb9, fy - c.y + 1.45, rbz),
				Vector3(0.35, 2.9, 0.25), Color("#4e4840"), 0.0)
	# the SPIRAL: a stone shaft, a center pole, steps winding down 10m
	var shc := c + Vector3(-hx - 6.6, 0, -2.0)   # shaft center (top)
	var sdepth := 11.0
	var stone := Color("#6a6258")
	# the shaft walls STOP at the riddle room's ceiling: full-depth
	# slabs used to knife straight through the room's north end and
	# stand between the doorway and the riddle
	var swh := 14.3   # fy+4.0 down to the room ceiling top
	for sw in [[Vector3(1, swh, 5.6), Vector3(-2.8, 4.0 - swh * 0.5, 0)],
			[Vector3(5.6, swh, 1), Vector3(0, 4.0 - swh * 0.5, -2.8)],
			[Vector3(5.6, swh, 1), Vector3(0, 4.0 - swh * 0.5, 2.8)]]:
		house.rooms._solid(shc + Vector3(0, fy - c.y, 0) + (sw[1] as Vector3), sw[0] as Vector3,
			stone, 0.02, Surfaces.STONE)
	# +X face: solid below the corridor mouth (down to the same ceiling
	# line), header above it, side strips beside it
	house.rooms._solid(shc + Vector3(2.8, fy - c.y - 5.15, 0),
		Vector3(1, 10.3, 5.6), stone, 0.02)
	house.rooms._solid(shc + Vector3(2.8, fy - c.y + 3.4, 0), Vector3(1, 1.2, 5.6), stone, 0.02)
	for zs in [-2.1, 2.1]:
		house.rooms._solid(shc + Vector3(2.8, fy - c.y + 1.45, zs), Vector3(1, 3.0, 1.4),
			stone, 0.02)
	# shaft cap + entry landing + FLOOR at the bottom of the fall
	house.rooms._solid(shc + Vector3(0, fy - c.y + 3.9, 0), Vector3(6.6, 1, 6.6), worn)
	house.rooms._solid(shc + Vector3(1.5, fy - c.y - 0.1, 0), Vector3(2.6, 0.2, 2.3),
		stone, 0.02)
	var pole := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 0.3
	pcm.bottom_radius = 0.3
	pcm.height = sdepth + 4.0
	pole.mesh = pcm
	pole.material_override = house.shell._wallmat(Color("#57504a"), 0.02)
	house._iroot.add_child(pole)
	pole.global_position = shc + Vector3(0, fy - c.y - sdepth * 0.5 + 1.6, 0)
	var nst := 22
	for st in nst:
		var sa := TAU * float(st) / 10.0 + PI * 0.5
		var sy := fy - c.y - (sdepth / float(nst)) * float(st)
		var stp := StaticBody3D.new()
		var smi := MeshInstance3D.new()
		var sbm2 := BoxMesh.new()
		sbm2.size = Vector3(1.9, 0.16, 0.85)
		smi.mesh = sbm2
		smi.material_override = house.shell._wallmat(Color("#7d756a"), 0.02)
		stp.add_child(smi)
		var scs := CollisionShape3D.new()
		var scb := BoxShape3D.new()
		scb.size = Vector3(1.9, 0.16, 0.85)
		scs.shape = scb
		stp.add_child(scs)
		house._iroot.add_child(stp)
		stp.global_position = shc + Vector3(cos(sa) * 1.25, sy, sin(sa) * 1.25)
		stp.rotation.y = -sa + PI * 0.5
	# THE RIDDLE ROOM, at the bottom of everything
	var rc := shc + Vector3(0, fy - c.y - sdepth - 1.6, -5.6)
	var psurf := house._isurf
	house._isurf = Surfaces.STONE
	house.rooms._iroom(rc, Vector3(9.0, 3.6, 9.0), Color("#5c554c"), 0.03, [5, 3])
	# the east face is hand-built AROUND the secret wall's opening --
	# the room helper's own east wall used to stand BEHIND the sinking
	# wall, sealing the alcove it was supposed to reveal
	house.rooms._solid(rc + Vector3(4.5, 0, -3.25), Vector3(1, 3.6, 2.5),
		Color("#5c554c"), 0.03, Surfaces.STONE)
	house.rooms._solid(rc + Vector3(4.5, 0, 3.25), Vector3(1, 3.6, 2.5),
		Color("#5c554c"), 0.03, Surfaces.STONE)
	house._isurf = psurf
	# NOTHING down here is flat plastic: stone pilasters in the corners
	# and side walls (never in front of the riddle), a cornice line,
	# floor slab seams, cracks
	for pil in [Vector3(-4.0, 0, -4.0), Vector3(4.0, 0, -4.0),
			Vector3(-4.0, 0, 4.0), Vector3(4.0, 0, 4.0),
			Vector3(-4.0, 0, 0)]:
		house.rooms._solid(rc + pil, Vector3(0.55, 3.6, 0.55), Color("#4e4840"), 0.02,
			Surfaces.STONE)
	for cnz in [-1.0, 1.0]:
		house.rooms._deco(rc + Vector3(0, 1.55, cnz * 4.15), Vector3(8.6, 0.22, 0.22),
			Color("#443e37"), 0.0)
		house.rooms._deco(rc + Vector3(cnz * 4.15, 1.55, 0), Vector3(0.22, 0.22, 8.6),
			Color("#443e37"), 0.0)
	var srng := RandomNumberGenerator.new()
	srng.seed = 5150
	for sl9 in 6:
		house.rooms._deco(rc + Vector3(srng.randf_range(-3.4, 3.4), -1.78,
			srng.randf_range(-3.4, 3.4)),
			Vector3(srng.randf_range(1.2, 2.6), 0.05, 0.08),
			Color("#4a443c"), 0.0)
		house.rooms._deco(rc + Vector3(srng.randf_range(-3.9, 3.9),
			srng.randf_range(-1.0, 1.2), -3.94),
			Vector3(0.06, srng.randf_range(0.5, 1.4), 0.06),
			Color("#48423a"), 0.0)
	# the +Z face carries the way in from the shaft: a doorway, not a wall
	house.rooms._solid(rc + Vector3(-3.35, 0, 4.5), Vector3(2.3, 3.6, 1), Color("#5c554c"), 0.03)
	house.rooms._solid(rc + Vector3(3.35, 0, 4.5), Vector3(2.3, 3.6, 1), Color("#5c554c"), 0.03)
	house.rooms._solid(rc + Vector3(0, 1.35, 4.5), Vector3(4.4, 0.9, 1), Color("#5c554c"), 0.03)
	house.rooms._solid(Vector3(shc.x, rc.y - 1.8, shc.z), Vector3(5.6, 1, 5.6),
		Color("#5c554c"), 0.03)
	# the BOTTOM CHAMBER: its own walls from ceiling to floor around
	# the landing, open only through the doorway into the room
	# NO cap over the shaft column -- the spiral falls straight through
	# into this chamber (the first cap sealed the staircase shut)
	for cw in [[Vector3(1, 3.6, 6.4), Vector3(shc.x - 2.8, rc.y, shc.z + 0.4)],
			[Vector3(1, 3.6, 6.4), Vector3(shc.x + 2.8, rc.y, shc.z + 0.4)],
			[Vector3(5.6, 3.6, 1), Vector3(shc.x, rc.y, shc.z + 2.8)]]:
		house.rooms._solid(cw[1] as Vector3, cw[0] as Vector3, Color("#5c554c"), 0.03,
			Surfaces.STONE)
	# ring ledges down the shaft: the descent reads as MASONRY, courses
	# of stone all the way down, not four plastic planes
	for lg9 in 4:
		var ly9 := fy - c.y - 2.2 - 2.6 * float(lg9)
		for lspec in [[Vector3(4.6, 0.24, 0.3), Vector3(0, ly9, -2.15)],
				[Vector3(4.6, 0.24, 0.3), Vector3(0, ly9, 2.15)],
				[Vector3(0.3, 0.24, 4.6), Vector3(-2.15, ly9, 0)],
				[Vector3(0.3, 0.24, 4.6), Vector3(2.15, ly9, 0)]]:
			house.rooms._deco(shc + (lspec[1] as Vector3), lspec[0] as Vector3,
				Color("#4e4840"), 0.0)
	# candles never burned down. nobody asks why
	for cd in [Vector3(-3.6, -1.4, 3.6), Vector3(3.6, -1.4, 3.6)]:
		house.rooms._deco(rc + cd, Vector3(0.12, 0.5, 0.12), Color("#d8c8ae"), 0.1)
		house.rooms._deco(rc + cd + Vector3(0, 0.32, 0), Vector3(0.06, 0.14, 0.06),
			Color("#ffb84d"), 2.2)
	var ridx := int(absi(Game.world_seed)) % 5
	# the ANSWER locks to the words on the wall at build time -- the
	# two can never disagree, whatever the seed does later
	_hriddle_want = RIDDLE_ITEMS[ridx]
	var rl := Label3D.new()
	rl.text = RIDDLES[ridx]
	rl.font_size = 40
	rl.pixel_size = 0.008
	rl.modulate = Color("#c8ffB0")
	rl.outline_size = 10
	rl.outline_modulate = Color(0, 0, 0, 0.9)
	house._iroot.add_child(rl)
	# CARVED INTO the far wall, facing the door: flush against the -Z
	# face, right way round, first thing you see walking in
	rl.global_position = rc + Vector3(0, 0.4, -3.85)
	# the slot: a stone plinth with a hungry square
	var slot9 := RiddleSlot.new()
	slot9.host = house
	var pmi := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(1.0, 1.2, 1.0)
	pmi.mesh = pbm
	pmi.material_override = house.shell._wallmat(Color("#57504a"), 0.02)
	slot9.add_child(pmi)
	pmi.position = Vector3(0, 0.6, 0)
	var hmi := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.42, 0.1, 0.42)
	hmi.mesh = hbm
	hmi.material_override = house.shell._wallmat(Color("#c8ffb0"), 1.2)
	slot9.add_child(hmi)
	hmi.position = Vector3(0, 1.22, 0)
	var pcs := CollisionShape3D.new()
	var pcb := BoxShape3D.new()
	pcb.size = Vector3(1.2, 1.6, 1.2)
	pcs.shape = pcb
	pcs.position = Vector3(0, 0.8, 0)
	slot9.add_child(pcs)
	house._iroot.add_child(slot9)
	# right beneath the words that name its price
	slot9.global_position = rc + Vector3(0, -1.8, -2.7)
	# THE WALL that knows the answer (east face), and what waits behind
	_hwall = StaticBody3D.new()
	var wmi := MeshInstance3D.new()
	var wbm := BoxMesh.new()
	wbm.size = Vector3(1, 3.4, 4.0)
	wmi.mesh = wbm
	wmi.material_override = house.shell._wallmat(Color("#655d52"), 0.02)
	_hwall.add_child(wmi)
	var wcs := CollisionShape3D.new()
	var wcb := BoxShape3D.new()
	wcb.size = Vector3(1, 3.4, 4.0)
	wcs.shape = wcb
	_hwall.add_child(wcs)
	house._iroot.add_child(_hwall)
	_hwall.global_position = rc + Vector3(4.0, 0, 0)
	_hwall_home = _hwall.position
	# the alcove beyond it
	var ac9 := rc + Vector3(6.4, 0, 0)
	for aw in [[Vector3(3.8, 1, 4.4), Vector3(0, -1.8, 0)],
			[Vector3(3.8, 1, 4.4), Vector3(0, 1.8, 0)],
			[Vector3(3.8, 3.6, 1), Vector3(0, 0, -2.2)],
			[Vector3(3.8, 3.6, 1), Vector3(0, 0, 2.2)],
			[Vector3(1, 3.6, 4.4), Vector3(1.9, 0, 0)]]:
		house.rooms._solid(ac9 + (aw[1] as Vector3), aw[0] as Vector3, Color("#5c554c"), 0.02)
	_halcove = ac9
	if Game.lime_wall_open:
		_hwall.position += Vector3(0, -3.3, 0)
	if not Game.lime_taken:
		_spawn_lime()

## the prize, standing in its alcove (build-time and cheat-reset both)
func _spawn_lime() -> void:
	var ac9 := _halcove
	var lt := LimeTetra.new()
	var lmi := MeshInstance3D.new()
	lmi.mesh = MainframeComplex._tetra_mesh(0.5)
	lmi.material_override = Destructible.make_material(Color("#b6ff3f"), 1.8)
	lt.add_child(lmi)
	lmi.position = Vector3(0, 1.5, 0)
	var lcs := CollisionShape3D.new()
	var lcb := BoxShape3D.new()
	lcb.size = Vector3(1.2, 1.6, 1.2)
	lcs.shape = lcb
	lcs.position = Vector3(0, 1.2, 0)
	lt.add_child(lcs)
	var lped := MeshInstance3D.new()
	var lpm := CylinderMesh.new()
	lpm.top_radius = 0.4
	lpm.bottom_radius = 0.5
	lpm.height = 1.0
	lped.mesh = lpm
	lped.material_override = house.shell._wallmat(Color("#57504a"), 0.02)
	lt.add_child(lped)
	lped.position = Vector3(0, 0.5, 0)
	house._iroot.add_child(lt)
	lt.global_position = ac9 + Vector3(0, -1.8, 0)
	var ltw := lt.create_tween().set_loops()
	ltw.tween_property(lmi, "rotation:y", TAU, 9.0).as_relative()

## cheat support: un-solve the riddle LIVE -- wall back up, prize back
func harold_reset() -> void:
	if _hwall != null and is_instance_valid(_hwall):
		_hwall.position = _hwall_home
	var has_lt := false
	if house._iroot != null:
		for ch9 in house._iroot.get_children():
			if ch9 is LimeTetra:
				has_lt = true
	if not has_lt and _halcove != Vector3.ZERO:
		_spawn_lime()

func _harold_open_shelf() -> void:
	if _hshelf_open or _hshelf == null:
		return
	_hshelf_open = true
	Game.harold_shelf_open = true
	Sfx.play("click", -8.0)
	Sfx.play("rumble", -10.0)
	var tw := create_tween()
	tw.tween_property(_hshelf, "position",
		_hshelf.position + Vector3(0, 0, 2.7), 2.2) \
		.set_trans(Tween.TRANS_SINE)

func _harold_try_slot() -> void:
	if Game.lime_wall_open:
		return   # the open wall says everything
	var want: String = _hriddle_want if _hriddle_want != "" \
		else str(RIDDLE_ITEMS[int(absi(Game.world_seed)) % 5])
	var hud = get_tree().get_first_node_in_group("hud")
	# the slot judges what is IN YOUR HAND -- it used to rummage the
	# whole backpack and quietly accept while you held the wrong thing
	print("RIDDLE dbg: held=", Inventory.slot_id(Inventory.selected),
		" want=", want, " seed=", Game.world_seed)
	if Inventory.res_count(want) <= 0:
		Sfx.play("denied", -14.0)
		if hud:
			hud.flash("wrong. read the wall again")
		return
	Inventory.remove_res(want, 1)
	Game.lime_wall_open = true
	Save.save_progress()   # survives ANY exit from this exact second
	Sfx.play("rumble", -6.0)
	Sfx.play("learn", -8.0)
	if _hwall != null and is_instance_valid(_hwall):
		var tw := create_tween()
		tw.tween_property(_hwall, "position",
			_hwall.position + Vector3(0, -3.3, 0), 3.0) \
			.set_trans(Tween.TRANS_SINE)
