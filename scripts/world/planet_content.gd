class_name PlanetContent
extends WorldPart
## Decides what lives on each planet.

var main: Main

## a harvestable Euclid succulent: F (or a whack) takes its fruit --
## a few coins' worth and something to eat. One harvest per plant.
class CactusPlant extends StaticBody3D:
	var harvested := false
	func use() -> void:
		take_damage(1.0, Vector3.ZERO)
	func take_damage(_d: float, _from: Vector3) -> void:
		if harvested:
			return
		harvested = true
		Sfx.play("eat", -10.0)
		Inventory.add_coins(2 + randi() % 5)
		if randi() % 5 < 3:   # 60%: ONE fruit. 40%: none. No fruit farms.
			var drop := ItemDrop.new()
			drop.setup("sucfruit", 1)
			get_parent().add_child(drop)
			drop.global_position = global_position \
				+ global_transform.basis.y * 1.2
		# HARVESTED means harvested: the plant comes apart
		Destructible.spawn_debris(get_parent(), global_position
			+ global_transform.basis.y * 0.8,
			Vector3(1.2, 1.8, 1.2), Color("#e8702a"), 
			global_transform.basis.y)
		queue_free()

func _populate(b) -> void:
	if str(b.name) == "Euclid":
		# EXOTIC FLORA, clustered: little stands of branching orange
		# growths. Each plant forks into curving branches, and every
		# branch ends in something FLOWERLIKE but wrong -- a whorl of
		# thin curved spines around a glowing heart, filament stalks
		# with bead tips leaning out of it. Some splayed wide, some
		# still furled shut.
		var erng := RandomNumberGenerator.new()
		erng.seed = 3141
		for ci9 in 26:
			var cd9 := Vector3(erng.randf_range(-1, 1),
				erng.randf_range(-1, 1),
				erng.randf_range(-1, 1)).normalized()
			if absf(cd9.y) > 0.85:
				continue   # poles belong to the temple and the pyramid
			var ct1 := cd9.cross(Vector3.UP)
			if ct1.length() < 0.01:
				ct1 = cd9.cross(Vector3.RIGHT)
			ct1 = ct1.normalized()
			var ct2 := cd9.cross(ct1).normalized()
			for pi9 in 3 + erng.randi() % 3:
				var pd9 := (cd9 + (ct1 * erng.randf_range(-1.0, 1.0)
					+ ct2 * erng.randf_range(-1.0, 1.0))
					* (4.5 / float(b.radius))).normalized()
				var pb9 := main._basis_from_up(pd9)
				var root9 := Node3D.new()
				main.add_child(root9)
				root9.global_transform = Transform3D(pb9,
					b.center + pd9 * float(b.radius))
				root9.rotate_object_local(Vector3.UP, erng.randf() * TAU)
				var sh9 := erng.randf_range(1.0, 2.3)
				var stem := MeshInstance3D.new()
				var stm := CylinderMesh.new()
				stm.top_radius = 0.03
				stm.bottom_radius = 0.06
				stm.height = sh9
				stm.radial_segments = 5
				stem.mesh = stm
				stem.material_override = Destructible.make_material(
					Color("#ff7a2a"), 0.5)
				root9.add_child(stem)
				stem.position = Vector3(0, sh9 * 0.5, 0)
				var nbr := 2 + erng.randi() % 3
				for bk9 in nbr + 1:
					# branch 0 is the crown; the rest fork off the stem
					var bh9 := sh9 if bk9 == 0 \
						else sh9 * erng.randf_range(0.45, 0.8)
					var byaw := erng.randf() * TAU
					var btilt := 0.0 if bk9 == 0 \
						else erng.randf_range(0.5, 1.0)
					var bnode := Node3D.new()
					root9.add_child(bnode)
					bnode.position = Vector3(0, bh9, 0)
					bnode.rotation = Vector3(0, byaw, 0)
					var blen := 0.0
					if bk9 > 0:
						blen = erng.randf_range(0.45, 0.9)
						var br9 := MeshInstance3D.new()
						var brm := CylinderMesh.new()
						brm.top_radius = 0.02
						brm.bottom_radius = 0.035
						brm.height = blen
						brm.radial_segments = 5
						br9.mesh = brm
						br9.material_override = Destructible.make_material(
							Color("#ff8c3d"), 0.5)
						bnode.add_child(br9)
						br9.rotation = Vector3(0, 0, -btilt)
						br9.position = Vector3(sin(btilt) * blen * 0.5,
							cos(btilt) * blen * 0.5, 0)
					var head9 := Node3D.new()
					bnode.add_child(head9)
					head9.position = Vector3(sin(btilt) * blen,
						cos(btilt) * blen, 0)
					# THE BLOOM: curved spine whorl + heart + filaments
					var heart := MeshInstance3D.new()
					var hm9 := SphereMesh.new()
					hm9.radius = 0.08
					hm9.height = 0.16
					heart.mesh = hm9
					heart.material_override = Destructible.make_material(
						Color("#ffe066"), 2.0)
					head9.add_child(heart)
					var splay := erng.randf_range(0.25, 1.25)  # furled..wide
					var nsp := 6 + erng.randi() % 4
					for sk9 in nsp:
						var sa9 := TAU * float(sk9) / float(nsp)
						var sp9 := MeshInstance3D.new()
						var spm := CylinderMesh.new()
						spm.bottom_radius = 0.022
						spm.top_radius = 0.003
						spm.height = erng.randf_range(0.24, 0.4)
						spm.radial_segments = 4
						sp9.mesh = spm
						sp9.material_override = Destructible.make_material(
							Color("#ffd23f"), 1.3)
						head9.add_child(sp9)
						sp9.position = Vector3(cos(sa9) * 0.05, 0.03,
							sin(sa9) * 0.05)
						sp9.rotation = Vector3(sin(sa9) * splay, 0,
							-cos(sa9) * splay)
					for fk9 in 2 + erng.randi() % 2:
						var fa9 := erng.randf() * TAU
						var fil := MeshInstance3D.new()
						var fim := CylinderMesh.new()
						fim.top_radius = 0.006
						fim.bottom_radius = 0.006
						fim.height = 0.3
						fim.radial_segments = 3
						fil.mesh = fim
						fil.material_override = Destructible.make_material(
							Color("#ffb84d"), 0.9)
						head9.add_child(fil)
						fil.position = Vector3(cos(fa9) * 0.03, 0.16,
							sin(fa9) * 0.03)
						fil.rotation = Vector3(sin(fa9) * 0.35, 0,
							-cos(fa9) * 0.35)
						var bead := MeshInstance3D.new()
						var bem := SphereMesh.new()
						bem.radius = 0.03
						bem.height = 0.06
						bead.mesh = bem
						bead.material_override = Destructible.make_material(
							Color("#fff2a0"), 2.2)
						fil.add_child(bead)
						bead.position = Vector3(0, 0.16, 0)
	if str(b.name) == "Euclid":
		# CACTUS-LIKE SUCCULENTS around the flowering stands: fat
		# orange lobed columns, mostly bare -- only the odd one carries
		# a small yellow nub, so the flowers stay the rare thing
		var srng9 := RandomNumberGenerator.new()
		srng9.seed = 2718
		for ci9 in 26:
			var cd9 := Vector3(srng9.randf_range(-1, 1),
				srng9.randf_range(-1, 1),
				srng9.randf_range(-1, 1)).normalized()
			if absf(cd9.y) > 0.85:
				continue
			var ct1 := cd9.cross(Vector3.UP)
			if ct1.length() < 0.01:
				ct1 = cd9.cross(Vector3.RIGHT)
			ct1 = ct1.normalized()
			var ct2 := cd9.cross(ct1).normalized()
			for si9 in 3 + srng9.randi() % 3:
				var sd9 := (cd9 + (ct1 * srng9.randf_range(-1.4, 1.4)
					+ ct2 * srng9.randf_range(-1.4, 1.4))
					* (14.0 / float(b.radius))).normalized()
				var sb9 := main._basis_from_up(sd9)
				var sroot := CactusPlant.new()
				var ch9 := srng9.randf_range(1.6, 3.4)
				if srng9.randf() < 0.15:
					ch9 = srng9.randf_range(4.2, 5.6)   # the tall ones
				var cr9 := srng9.randf_range(0.3, 0.5)
				var scs9 := CollisionShape3D.new()
				var scap9 := CapsuleShape3D.new()
				scap9.radius = cr9 + 0.1
				scap9.height = ch9
				scs9.shape = scap9
				scs9.position = Vector3(0, ch9 * 0.5, 0)
				sroot.add_child(scs9)
				main.add_child(sroot)
				sroot.global_transform = Transform3D(sb9,
					b.center + sd9 * float(b.radius))
				sroot.rotate_object_local(Vector3.UP, srng9.randf() * TAU)
				var ccol := Color("#e8702a").darkened(
					srng9.randf_range(0.0, 0.18))
				var col9 := MeshInstance3D.new()
				var cap9 := CapsuleMesh.new()
				cap9.radius = cr9
				cap9.height = ch9
				cap9.radial_segments = 10
				col9.mesh = cap9
				col9.material_override = Destructible.make_material(ccol, 0.3)
				sroot.add_child(col9)
				# base SUNK: the rounded bottom hides in the ground, so
				# no cactus balances on a curve like a circus act
				col9.position = Vector3(0, ch9 * 0.5 - 0.4, 0)
				# arms: the classic cactus silhouette, zero to two
				for ak9 in srng9.randi() % 3:
					var aa9 := srng9.randf() * TAU
					var arm := MeshInstance3D.new()
					var am9 := CapsuleMesh.new()
					am9.radius = cr9 * 0.55
					am9.height = srng9.randf_range(0.8, 1.5)
					am9.radial_segments = 8
					arm.mesh = am9
					arm.material_override = Destructible.make_material(ccol, 0.3)
					sroot.add_child(arm)
					arm.position = Vector3(cos(aa9) * (cr9 + 0.15),
						ch9 * srng9.randf_range(0.4, 0.7),
						sin(aa9) * (cr9 + 0.15))
					arm.rotation = Vector3(sin(aa9) * 0.6, 0, -cos(aa9) * 0.6)
				# GREEN PRICKS: thin spines bristling off the column
				for pk9 in 10 + srng9.randi() % 7:
					var pa9 := srng9.randf() * TAU
					var ph9 := srng9.randf_range(0.2, ch9 - 0.2)
					var prick := MeshInstance3D.new()
					var prm9 := CylinderMesh.new()
					prm9.bottom_radius = 0.015
					prm9.top_radius = 0.002
					prm9.height = srng9.randf_range(0.18, 0.3)
					prm9.radial_segments = 3
					prick.mesh = prm9
					prick.material_override = Destructible.make_material(
						Color("#3fae4a"), 0.7)
					sroot.add_child(prick)
					prick.position = Vector3(cos(pa9) * cr9, ph9,
						sin(pa9) * cr9)
					prick.rotation = Vector3(sin(pa9) * 1.45, 0,
						-cos(pa9) * 1.45)
				if srng9.randf() < 0.3:
					var nub := MeshInstance3D.new()
					var nm9 := SphereMesh.new()
					nm9.radius = 0.11
					nm9.height = 0.17
					nub.mesh = nm9
					nub.material_override = Destructible.make_material(
						Color("#ffd23f"), 1.4)
					sroot.add_child(nub)
					nub.position = Vector3(0, ch9 + 0.06, 0)
	if str(b.name) == "Requiem":
		# THE GRAVEYARD PROPER: not just needles. Spike clusters, yes --
		# but between them leaning gravestone slabs, bone-rib cages
		# arcing out of the ground, pale boulder gardens, and rings of
		# small shards like something burst upward. The crown (28
		# degrees around +Y) stays CLEAR for what will stand there.
		var qrng := RandomNumberGenerator.new()
		qrng.seed = 8008
		var qcap := cos(deg_to_rad(28.0))
		var qdir := func() -> Vector3:
			while true:
				var d9 := Vector3(qrng.randf_range(-1, 1),
					qrng.randf_range(-1, 1),
					qrng.randf_range(-1, 1)).normalized()
				if d9.y <= qcap:
					return d9
			return Vector3.DOWN
		var placed := 0
		while placed < 120:
			var cd9: Vector3 = qdir.call()
			var cluster := 3 + qrng.randi() % 4
			for ci9 in cluster:
				var cdir9 := (cd9 + Vector3(qrng.randf_range(-0.06, 0.06),
					qrng.randf_range(-0.06, 0.06),
					qrng.randf_range(-0.06, 0.06))).normalized()
				if cdir9.y > qcap:
					continue
				main.props._r_spike(b, cdir9, qrng)
				placed += 1
		# GRAVESTONES: tall thin slabs, each leaning its own way
		for gi9 in 36:
			var gd9: Vector3 = qdir.call()
			var gb9 := main._basis_from_up(gd9)
			var slab := MeshInstance3D.new()
			var sbm9 := BoxMesh.new()
			sbm9.size = Vector3(qrng.randf_range(1.6, 3.0),
				qrng.randf_range(4.0, 9.0), qrng.randf_range(0.6, 1.1))
			slab.mesh = sbm9
			slab.material_override = Surfaces.stone(Color("#7d7568")
				.darkened(qrng.randf_range(0.0, 0.25)))
			var sshp := BoxShape3D.new()
			sshp.size = sbm9.size
			main._rockify(slab, sshp)
			main.add_child(slab)
			slab.global_transform = Transform3D(gb9,
				b.center + gd9 * (float(b.radius) + sbm9.size.y * 0.32))
			slab.rotate_object_local(Vector3.UP, qrng.randf() * TAU)
			slab.rotate_object_local(Vector3(1, 0, 0),
				qrng.randf_range(-0.35, 0.35))
			slab.rotate_object_local(Vector3(0, 0, 1),
				qrng.randf_range(-0.3, 0.3))
		# RIB CAGES: rows of paired bone arcs leaning toward each other
		for ri9 in 12:
			var rd9: Vector3 = qdir.call()
			var rb9 := main._basis_from_up(rd9)
			var nrib := 4 + qrng.randi() % 3
			for k9 in nrib:
				for sgn9 in [-1.0, 1.0]:
					var rib := MeshInstance3D.new()
					var rcm9 := CylinderMesh.new()
					rcm9.bottom_radius = 0.45
					rcm9.top_radius = 0.12
					rcm9.height = qrng.randf_range(5.0, 8.0)
					rcm9.radial_segments = 6
					rib.mesh = rcm9
					rib.material_override = Surfaces.stone(Color("#a29a8c"))
					var rshp := CylinderShape3D.new()
					rshp.radius = 0.35
					rshp.height = rcm9.height
					main._rockify(rib, rshp)
					main.add_child(rib)
					rib.global_transform = Transform3D(rb9,
						b.center + rd9 * (float(b.radius)
						+ rcm9.height * 0.3))
					rib.translate_object_local(Vector3(sgn9 * 2.6, 0,
						float(k9) * 2.2 - float(nrib) * 1.1))
					rib.rotate_object_local(Vector3(0, 0, 1),
						sgn9 * qrng.randf_range(0.5, 0.75))
		# BOULDER GARDENS: pale rounded stones leaning together
		for bi9 in 22:
			var bd9: Vector3 = qdir.call()
			var bb9 := main._basis_from_up(bd9)
			for bj9 in 3 + qrng.randi() % 3:
				var bo9 := MeshInstance3D.new()
				var bom9 := SphereMesh.new()
				var br9 := qrng.randf_range(1.2, 3.4)
				bom9.radius = br9
				bom9.height = br9 * qrng.randf_range(1.3, 1.8)
				bo9.mesh = bom9
				bo9.material_override = Surfaces.stone(Color("#8d867c")
					.darkened(qrng.randf_range(0.0, 0.2)))
				var bshp9 := SphereShape3D.new()
				bshp9.radius = br9 * 0.9
				main._rockify(bo9, bshp9)
				main.add_child(bo9)
				bo9.global_transform = Transform3D(bb9,
					b.center + bd9 * (float(b.radius) + br9 * 0.3))
				bo9.translate_object_local(Vector3(
					qrng.randf_range(-4.0, 4.0), 0,
					qrng.randf_range(-4.0, 4.0)))
				bo9.rotate_object_local(Vector3(1, 0, 0),
					qrng.randf_range(-0.4, 0.4))
		# SHARD RINGS: circles of small teeth, like something got out
		for si9 in 10:
			var sd9: Vector3 = qdir.call()
			var sb9 := main._basis_from_up(sd9)
			var nsh9 := 7 + qrng.randi() % 4
			for k9 in nsh9:
				var sa9 := TAU * float(k9) / float(nsh9)
				var th9 := MeshInstance3D.new()
				var thm9 := CylinderMesh.new()
				thm9.bottom_radius = 0.5
				thm9.top_radius = 0.04
				thm9.height = qrng.randf_range(1.6, 3.2)
				thm9.radial_segments = 5
				th9.mesh = thm9
				th9.material_override = Surfaces.stone(Color("#97907f"))
				main.add_child(th9)
				th9.global_transform = Transform3D(sb9,
					b.center + sd9 * (float(b.radius) + thm9.height * 0.3))
				th9.translate_object_local(Vector3(cos(sa9) * 5.0, 0,
					sin(sa9) * 5.0))
				th9.rotate_object_local(Vector3(-sin(sa9), 0, cos(sa9)),
					-0.35)
	# Coin value per crate rises far from Home, so late-game gear forces
	# you out to the dangerous planets. (value, target crate count)
	match b.kind:
		"tutorial":
			# crates = startup capital, exactly like a real fresh planet
			main.mines._register_crates(b, 35, 10)
			# a REAL mine, same as every mined planet: shaft, chamber,
			# respawning veins, exit gate. NOTHING is pre-built -- the
			# tutorial teaches earning and buying every machine yourself.
			main.mines._build_mine(b, main.mines.MINE_DIRS["Tutoria"], "raw_ingot", 2, Color("#a24bff"), 20)
		"tutorial_moon":
			main.mines._register_crates(b, 20, 4)
		"tutorial_rocket":
			main.mines._register_crates(b, 25, 5)
		"home":
			main.mines._register_crates(b, 60, 2)     # cheap: enough for a rocket + basics
			main.mines._spawn_mine_clues(b)
		"circuit":
			main.mines._register_crates(b, 40, 9)
			for i in 4:
				_place_on_surface(b, Circuit.new(), main._surface_dir(), func(n): n.build())
			_spawn_enemies(b, 5, 1)
			main.mines._spawn_res_nodes(b, 8, "raw_irid", 2)
			main.mines._build_mine(b, main.mines.MINE_DIRS["Circuitia"], "raw_ingot", 8, Color("#a24bff"))
		"dude":
			# Big Computer: the facility IS the content. No mine, no
			# enemies -- dead quiet. Salvage crates only.
			main.mines._register_crates(b, 24, 6)
		"logic":
			main.mines._register_crates(b, 30, 16)
			for i in 2:
				_place_on_surface(b, LogicDiagram.new(), main._surface_dir(), func(n): n.build())
			_spawn_enemies(b, 6, 2)
			main.mines._spawn_res_nodes(b, 10, "raw_irid", 2)
			main.mines._build_mine(b, main.mines.MINE_DIRS["Logica"], "raw_irid", 4, Color("#2a8f6a"))
		"pi":
			var ps := PiStructure.new()
			main.add_child(ps)
			ps.global_position = b.center
			ps.build(b.radius)
			main.mines._register_crates(b, 24, 26)
			_spawn_enemies(b, 6, 3)
			var shrine := Gate.new().configure({
				"action": "pishrine", "label": "PI SHRINE",
				"color": Color("#ff8c1a")})
			main.add_child(shrine)
			var sdir := main._surface_dir()
			# gate sits ON TOP of the dais so F always has a clear shot at it
			shrine.global_transform = Transform3D(main._basis_from_up(sdir), b.center + sdir * (b.radius + 1.9))
			# --- a proper ROUND shrine around the gate ---
			# stacked stone dais BELOW the gate: three shrinking discs
			var tiers := [[5.0, 0.7, -1.9], [3.8, 0.6, -1.2], [2.6, 0.6, -0.6]]
			for tr in tiers:
				var disc := MeshInstance3D.new()
				var dm := CylinderMesh.new()
				dm.top_radius = tr[0]
				dm.bottom_radius = tr[0] + 0.3
				dm.height = tr[1]
				disc.mesh = dm
				disc.material_override = Destructible.make_material(Color("#c9a45e"), 0.15)
				shrine.add_child(disc)
				disc.position = Vector3(0, tr[2] + tr[1] * 0.5, 0)
			# ring of round pillars with glowing caps
			for pi2 in 6:
				var pang := TAU * float(pi2) / 6.0
				var pil := MeshInstance3D.new()
				var pm3 := CylinderMesh.new()
				pm3.top_radius = 0.28
				pm3.bottom_radius = 0.34
				pm3.height = 4.2
				pil.mesh = pm3
				pil.material_override = Destructible.make_material(Color("#b8924e"), 0.1)
				shrine.add_child(pil)
				pil.position = Vector3(cos(pang) * 4.2, 0.5, sin(pang) * 4.2)
				var cap := MeshInstance3D.new()
				var cm3 := SphereMesh.new()
				cm3.radius = 0.4
				cm3.height = 0.8
				cap.mesh = cm3
				cap.material_override = Destructible.make_material(Color("#ff8c1a"), 2.2)
				shrine.add_child(cap)
				cap.position = Vector3(cos(pang) * 4.2, 2.9, sin(pang) * 4.2)
			# the floating golden pi, visible from orbit
			var pig := Label3D.new()
			pig.text = "π"
			pig.font_size = 400
			pig.pixel_size = 0.03
			pig.modulate = Color("#ffd166")
			pig.outline_modulate = Color("#7a3c00")
			pig.outline_size = 36
			pig.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			shrine.add_child(pig)
			pig.position = Vector3(0, 6.5, 0)
			var slight := OmniLight3D.new()
			slight.light_color = Color("#ffb04a")
			slight.light_energy = 2.5
			slight.omni_range = 26.0
			shrine.add_child(slight)
			slight.position = Vector3(0, 3.0, 0)
			main.mines._spawn_res_nodes(b, 12, "raw_irid", 3)
			main.mines._build_mine(b, main.mines.MINE_DIRS["Pi"], "raw_irid", 5, Color("#2a8f6a"))
		"sand":
			# no crate stacks littering the desert -- the living economy
			# here is the succulents
			_euclid_landmarks(b)   # Euclid is safe: no evil aliens
		"life":
			main.mines._register_crates(b, 10, 7)
			_spawn_flora(b)
			# Verdant digs COAL: the mine carries it, and dirt mounds on
			# the surface have lumps sticking out
			main.mines._build_mine(b, main.mines.MINE_DIRS["Verdant"], "coal", 3, Color("#26262c"))
			main.mines._spawn_res_nodes(b, 8, "coal", 2)
		"pixel", "datamosh", "wob", "wireframe", "contrast":
			main.mines._register_crates(b, 18, 40)
			# prism shards: ONLY grow under shader light
			for i in 14:
				var pr := Destructible.new()
				var ph := randf_range(1.8, 4.5)
				pr.setup(Vector3(randf_range(0.5, 0.9), ph, randf_range(0.5, 0.9)),
					Color("#ff7ce9"), 2, 5, 4.0, 0.0, "prism", 1)
				main.add_child(pr)
				main.props._prismify(pr)
				var pd := main._surface_dir()
				pr.global_transform = Transform3D(main._basis_from_up(pd), b.center + pd * (b.radius + ph * 0.5))
			_spawn_enemies(b, 6, 5)   # shooters + flyers guard the shards
		"blind":
			main.mines._register_crates(b, 12, 30)
		"earth":
			for i9 in main._n(30):
				# Earth grows fiber too -- bring the knife
				var ep9 := Plant.new()
				main.add_child(ep9)
				var epd9 := main._surface_dir()
				ep9.global_transform = Transform3D(main._basis_from_up(epd9), b.center + epd9 * b.radius)
			# the most famous planet in the universe, populated by its
			# dumbest species. trees, lakescape greens, wandering Humans.
			# earth trees only -- no alien Verdant flora here. brown bark,
			# green canopy, planted in loose woods
			var woods: Array = []
			for i in 3:
				woods.append(main._surface_dir())
			for i in main._n(40):
				var td: Vector3
				if i < main._n(28):
					var w: Vector3 = woods[i % woods.size()]
					td = (w + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12),
						randf_range(-0.12, 0.12))).normalized()
				else:
					td = main._surface_dir()
				main.props._earth_tree(b, td)
			for i in main._n(12):
				var hum := EarthHuman.new()
				hum.setup(b)
				main.add_child(hum)
				var hd := main._surface_dir()
				hum.global_transform = Transform3D(main._basis_from_up(hd),
					b.center + hd * (b.radius + 1.2))
			# FOUR cities, each with its own vibe, linked by a railway
			# ring. city LAYOUT gets its OWN world-seeded dice: the
			# shared stream drifts with density settings, but a city is
			# an address. it stays put.
			var crng := RandomNumberGenerator.new()
			crng.seed = hash(str(Game.world_seed) + "::cities")
			Game.earth_body = b
			Game.earth_cities = []
			var vibes: Array = [
				{"vibe": "goofy", "name": "Accident", "tint": Color("#ffb347"),
					"arch": "goofy"},
				{"vibe": "grumpy", "name": "Gary", "tint": Color("#50505a"),
					"arch": "concrete"},
				{"vibe": "dreamy", "name": "Heliopolis", "tint": Color("#9ad0ff"),
					"arch": "ancient"},
				{"vibe": "confident", "name": "Meridian City", "tint": Color("#ffd166"),
					"arch": "glass"},
			]
			for ci in 4:
				var centre := Vector3.ZERO
				while centre.length() < 0.1:
					centre = Vector3(crng.randf_range(-1, 1),
						crng.randf_range(-1, 1), crng.randf_range(-1, 1))
				centre = centre.normalized()
				Game.earth_cities.append({"dir": centre,
					"vibe": vibes[ci]["vibe"], "name": vibes[ci]["name"],
					"tint": vibes[ci]["tint"]})
				for i in main._n(8):
					var bd := (centre + Vector3(crng.randf_range(-0.16, 0.16),
						crng.randf_range(-0.16, 0.16), crng.randf_range(-0.16, 0.16))).normalized()
					match str(vibes[ci]["arch"]):
						"glass":
							main.props._glass_tower(b, bd)
						"ancient":
							main.props._ancient_building(b, bd)
						"goofy":
							main.props._goofy_building(b, bd)
						_:
							main.props._city_building(b, bd, vibes[ci]["tint"])
				for i in main._n(16):
					var ch := EarthHuman.new()
					ch.setup(b)
					ch.home_city = ci
					main.add_child(ch)
					var cd := (centre + Vector3(crng.randf_range(-0.2, 0.2),
						crng.randf_range(-0.2, 0.2), crng.randf_range(-0.2, 0.2))).normalized()
					ch.global_transform = Transform3D(main._basis_from_up(cd),
						b.center + cd * (b.radius + 1.2))
				# street furniture: benches and the odd lone chair.
				for i in 4:
					main.props._seat_prop(b, (centre + Vector3(crng.randf_range(-0.18, 0.18),
						crng.randf_range(-0.18, 0.18),
						crng.randf_range(-0.18, 0.18))).normalized(), crng, true)
				for i in 2:
					main.props._seat_prop(b, (centre + Vector3(crng.randf_range(-0.18, 0.18),
						crng.randf_range(-0.18, 0.18),
						crng.randf_range(-0.18, 0.18))).normalized(), crng, false)
			# the railway ring: every city linked to the next one over
			for ci in 4:
				main.props._rail(b, Game.earth_cities[ci]["dir"],
					Game.earth_cities[(ci + 1) % 4]["dir"])
			# welcome signs: TWO per city, standing right where each
			# railway leaves town -- on the outskirts, never inside a
			# building (the old fixed offset could land in one)
			for ci in 4:
				var cdir: Vector3 = Game.earth_cities[ci]["dir"]
				for nb in [(ci + 1) % 4, (ci + 3) % 4]:
					var ndir: Vector3 = Game.earth_cities[int(nb)]["dir"]
					var saxis := cdir.cross(ndir)
					if saxis.length() < 0.001:
						continue
					var sdir := cdir.rotated(saxis.normalized(), 0.22)
					main.props._city_sign(b, sdir, str(vibes[ci]["name"]),
						str(vibes[ci]["arch"]), ndir)
			# hamlets: little clusters of unclaimed human houses out in
			# the country. dudes can't enter; humans move in, furnish
			# them to taste, and have people over
			for ti in 4:
				# every city gets a hamlet in its countryside: close
				# enough to visit, far enough to never overlap
				var cty2: Dictionary = Game.earth_cities[ti]
				var cdir: Vector3 = cty2["dir"]
				var ring_r := crng.randf_range(55.0, 95.0) / float(b.radius)
				var ring_a := crng.randf() * TAU
				var t1 := cdir.cross(Vector3.UP)
				if t1.length() < 0.01:
					t1 = cdir.cross(Vector3.RIGHT)
				t1 = t1.normalized()
				var t2 := cdir.cross(t1).normalized()
				var tc := (cdir + (t1 * cos(ring_a) + t2 * sin(ring_a)) \
					* tan(ring_r)).normalized()
				# three houses on a little ring, ~14m apart: a hamlet,
				# not a house pileup
				var ht1 := tc.cross(Vector3.UP)
				if ht1.length() < 0.01:
					ht1 = tc.cross(Vector3.RIGHT)
				ht1 = ht1.normalized()
				var ht2 := tc.cross(ht1).normalized()
				for hi in 3:
					var ha := TAU * float(hi) / 3.0 + crng.randf_range(-0.3, 0.3)
					var hr := 9.0 / float(b.radius)
					var hd3 := (tc + (ht1 * cos(ha) + ht2 * sin(ha)) \
						* tan(hr)).normalized()
					var hh2 := House.new()
					hh2.kind = "small"
					hh2.human_home = true
					# Harold's house hides in ONE seeded spot among all
					# twelve town houses -- a different town and door
					# every world, never just "the first one you check"
					if ti * 3 + hi == int(absi(Game.world_seed * 13 + 5)) % 12:
						hh2.harolds = true
						hh2.human_home = false
					# town houses live in a NEGATIVE pocket-lot band so
					# they can never share an interior with a restored
					# player house carrying the same saved slot number
					hh2.slot = -(ti * 10 + hi + 1)
					main.add_child(hh2)
					hh2.global_transform = Transform3D(main._basis_from_up(hd3),
						b.center + hd3 * b.radius)
					hh2.rotate_object_local(Vector3.UP, crng.randf() * TAU)
				for hi2 in 3:
					var hu4 := EarthHuman.new()
					hu4.setup(b)
					main.add_child(hu4)
					var hud := (tc + Vector3(crng.randf_range(-0.06, 0.06),
						crng.randf_range(-0.06, 0.06), crng.randf_range(-0.06, 0.06))).normalized()
					hu4.global_transform = Transform3D(main._basis_from_up(hud),
						b.center + hud * (b.radius + 1.2))
			for i in main._n(8):
				main.props._earth_mountain(b, main._surface_dir())
			main.props._add_shell(b, Color.WHITE, 1.06, true)   # drifting cloud deck
		"luna":
			# barren. gray. historic. no loot -- the Moon has nothing to sell
			for i in main._n(16):
				main.props._crater(b, main._surface_dir(), randf_range(1.5, 4.5), Color("#a8a8ac"))
			main.props._moon_flag(b)
		"ice":
			# XERO: pale craters and translucent ice spires catching the
			# light -- and ultima veins twice as fat as Crystalia's
			main.mines._build_mine(b, main.mines.MINE_DIRS["Xero"], "ultima", 2, Color("#7df9ff"), 12)
			for i in main._n(10):
				main.props._crater(b, main._surface_dir(), randf_range(1.5, 4.0), Color("#4aa8f0"))
			for i in 12:
				var sp := Destructible.new()
				var sh := randf_range(1.8, 4.5)
				sp.setup(Vector3(randf_range(0.6, 1.1), sh, randf_range(0.6, 1.1)),
					Color("#7cd0ff"), 2, 4, 1.8)
				main.add_child(sp)
				var sd := main._surface_dir()
				sp.global_transform = Transform3D(main._basis_from_up(sd),
					b.center + sd * (b.radius + sh * 0.5))
			_spawn_rocks(b, 8, Color("#9cd2f2"))
		"mercury":
			# scorched crater field: baked boulders to smash, coal in the dark ones
			# and a uranium shaft -- Sol pays for the trip
			main.mines._build_mine(b, main.mines.MINE_DIRS["Mercury"], "uranium", 2, Color("#9aff2a"), 18)
			for i in main._n(12):
				main.props._crater(b, main._surface_dir(), randf_range(1.0, 3.0), Color("#8a7d70"))
			_spawn_rocks(b, 14, Color("#7d7168"))
			main.mines._spawn_res_nodes(b, 10, "coal", 2)
			main.mines._spawn_res_nodes(b, 5, "uranium", 1)   # sun-baked pitchblende
		"harold":
			# HAROLD: dusty, rocky, quietly interesting. No craters --
			# he's had enough impacts for one lifetime. Geology is SEEDED:
			# spikes, highlands and mounds sit in the same spots every run,
			# like Earth's fixed features.
			var hrng := RandomNumberGenerator.new()
			hrng.seed = 618
			_spawn_rocks(b, 90, Color("#83786c"))   # rubble EVERYWHERE
			for i in main._n(14):
				# dust drifts: soft half-buried mounds
				var dm4 := MeshInstance3D.new()
				var dmm := SphereMesh.new()
				var dr := hrng.randf_range(2.0, 5.5)
				dmm.radius = dr
				dmm.height = dr * 0.6
				dm4.mesh = dmm
				dm4.material_override = Surfaces.stone(Color("#988c7d"))
				var msh2 := SphereShape3D.new()
				msh2.radius = dr * 0.82
				main._rockify(dm4, msh2)
				main.add_child(dm4)
				var dd := main._h_dir(hrng)
				dm4.global_transform = Transform3D(main._basis_from_up(dd),
					b.center + dd * (b.radius - dr * 0.25))
			for i in main._n(8):
				# hoodoos: wind-carved stacked spires
				var hd := main._h_dir(hrng)
				var hb := main._basis_from_up(hd)
				var hy := 0.0
				for st9 in 3 + hrng.randi() % 3:
					var seg := MeshInstance3D.new()
					var sgm := BoxMesh.new()
					var sw9 := hrng.randf_range(1.0, 2.0) * (1.0 - float(st9) * 0.16)
					sgm.size = Vector3(sw9, hrng.randf_range(0.8, 1.6), sw9)
					seg.mesh = sgm
					seg.material_override = Surfaces.stone(
						Color("#7d7266").lightened(hrng.randf() * 0.12))
					var hsh := BoxShape3D.new()
					hsh.size = sgm.size
					main._rockify(seg, hsh)
					main.add_child(seg)
					seg.global_transform = Transform3D(hb,
						b.center + hd * (b.radius + hy + sgm.size.y * 0.5))
					seg.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
					hy += sgm.size.y * 0.92
			for i in main._n(6):
				# windswept ridges half-buried in the dust
				var rg := MeshInstance3D.new()
				var rgm := BoxMesh.new()
				rgm.size = Vector3(hrng.randf_range(6.0, 12.0), hrng.randf_range(1.0, 2.0),
					hrng.randf_range(1.4, 2.6))
				rg.mesh = rgm
				rg.material_override = Surfaces.stone(Color("#6f655a"))
				var rsh := BoxShape3D.new()
				rsh.size = rgm.size
				main._rockify(rg, rsh)
				main.add_child(rg)
				var rd9 := main._h_dir(hrng)
				rg.global_transform = Transform3D(main._basis_from_up(rd9),
					b.center + rd9 * (b.radius + 0.3))
				rg.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
			for i in main._n(10):
				# highlands: broad raised slabs -- terrain that climbs
				var md := main._h_dir(hrng)
				var mb := main._basis_from_up(md)
				var mh := 0.0
				for lyr in 2 + hrng.randi() % 2:
					var slab := MeshInstance3D.new()
					var slm := BoxMesh.new()
					var sw2 := hrng.randf_range(9.0, 18.0) * (1.0 - float(lyr) * 0.28)
					slm.size = Vector3(sw2, hrng.randf_range(1.6, 3.0), sw2 * hrng.randf_range(0.7, 1.0))
					slab.mesh = slm
					slab.material_override = Surfaces.stone(
						Color("#7d7266").lightened(float(lyr) * 0.07))
					var ssh := BoxShape3D.new()
					ssh.size = slm.size
					main._rockify(slab, ssh)
					main.add_child(slab)
					slab.global_transform = Transform3D(mb,
						b.center + md * (b.radius + mh + slm.size.y * 0.35))
					slab.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
					mh += slm.size.y * 0.8
			# BIOME FIELD: seeded noise over the sphere (seed 618, same
			# every run). Sampled COARSE so regions come out as fat blobs,
			# not strings. The mesa is gone (it looked like a snake);
			# instead: spike forests, boulder gardens, shard flats, dunes.
			var bnoise := FastNoiseLite.new()
			bnoise.seed = 618
			bnoise.frequency = 1.0
			var spikes_left := main._n(150)
			var boulders_left := main._n(40)
			var shards_left := main._n(34)
			var dunes_left := main._n(34)
			for i in 3400:
				if spikes_left <= 0 and boulders_left <= 0 \
						and shards_left <= 0 and dunes_left <= 0:
					break
				var cd := main._h_dir(hrng)
				var nv := bnoise.get_noise_3d(cd.x * 1.4, cd.y * 1.4, cd.z * 1.4)
				if nv > 0.18 and spikes_left > 0:
					# spike FOREST: blobby dense patches of needle clusters
					var cluster := 4 + hrng.randi() % 3
					spikes_left -= cluster
					for ci in cluster:
						var cdir: Vector3 = (cd + Vector3(
							hrng.randf_range(-0.07, 0.07), hrng.randf_range(-0.07, 0.07),
							hrng.randf_range(-0.07, 0.07))).normalized()
						main.props._h_spike(b, cdir, b.radius, hrng)
				elif nv < -0.5 and boulders_left > 0:
					# boulder garden: fat rounded stones leaning together
					boulders_left -= 1
					var gb2 := main._basis_from_up(cd)
					for bi2 in 3 + hrng.randi() % 3:
						var bo := MeshInstance3D.new()
						var bom := SphereMesh.new()
						var br2 := hrng.randf_range(1.2, 3.2)
						bom.radius = br2
						bom.height = br2 * hrng.randf_range(1.3, 1.9)
						bo.mesh = bom
						bo.material_override = Surfaces.stone(
							Color("#786d60").lightened(hrng.randf() * 0.1))
						var bsh := SphereShape3D.new()
						bsh.radius = br2 * 0.9
						main._rockify(bo, bsh)
						main.add_child(bo)
						bo.global_transform = Transform3D(gb2,
							b.center + cd * (b.radius + br2 * 0.35))
						bo.position += gb2 * Vector3(hrng.randf_range(-4.0, 4.0), 0,
							hrng.randf_range(-4.0, 4.0))
						bo.rotate_object_local(Vector3.RIGHT, hrng.randf_range(-0.4, 0.4))
				elif nv >= -0.5 and nv < -0.34 and shards_left > 0:
					# shard flats: broken tilted plates, shattered pavement
					shards_left -= 1
					var pb2 := main._basis_from_up(cd)
					for pi2 in 4 + hrng.randi() % 4:
						var pl := MeshInstance3D.new()
						var plm := BoxMesh.new()
						plm.size = Vector3(hrng.randf_range(2.4, 5.0),
							hrng.randf_range(0.35, 0.6), hrng.randf_range(2.0, 4.2))
						pl.mesh = plm
						pl.material_override = Surfaces.stone(Color("#6a6156"))
						var psh := BoxShape3D.new()
						psh.size = plm.size
						main._rockify(pl, psh)
						main.add_child(pl)
						pl.global_transform = Transform3D(pb2,
							b.center + cd * (b.radius + 0.1))
						pl.position += pb2 * Vector3(hrng.randf_range(-5.0, 5.0), 0,
							hrng.randf_range(-5.0, 5.0))
						pl.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
						pl.rotate_object_local(Vector3.RIGHT, hrng.randf_range(-0.35, 0.35))
						pl.rotate_object_local(Vector3.BACK, hrng.randf_range(-0.35, 0.35))
				elif nv > 0.04 and nv < 0.14 and dunes_left > 0:
					# dune belts: long soft waves of dust lying on the ground
					dunes_left -= 1
					var db2 := main._basis_from_up(cd)
					var du := MeshInstance3D.new()
					var dum := CapsuleMesh.new()
					dum.radius = hrng.randf_range(1.4, 2.4)
					dum.height = hrng.randf_range(9.0, 16.0)
					du.mesh = dum
					du.material_override = Surfaces.stone(Color("#9a8e7f"))
					var dsh := CapsuleShape3D.new()
					dsh.radius = dum.radius
					dsh.height = dum.height
					main._rockify(du, dsh)
					main.add_child(du)
					du.global_transform = Transform3D(db2,
						b.center + cd * (b.radius - dum.radius * 0.45))
					du.rotate_object_local(Vector3.UP, hrng.randf() * TAU)
					du.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			main.mines._spawn_res_nodes(b, 8, "coal", 2)
			main.mines._spawn_res_nodes(b, 5, "uranium", 1)
			# one bench, facing the black hole. he sits sometimes.
			var bhh = Universe.body_named("TIN 618")
			if bhh != null:
				var bd9 := main._h_dir(hrng)
				var bb9 := main._basis_from_up(bd9)
				var bpos: Vector3 = b.center + bd9 * b.radius
				var bench := Bench.new()
				bench.is_bench = true
				var tow: Vector3 = bb9.inverse() * (bhh.center - bpos)
				bench.yaw = atan2(tow.x, tow.z)
				main.add_child(bench)
				bench.global_transform = Transform3D(bb9, bpos)
			main.monuments._h_monument(b, hrng)
		"venus":
			# the pressure-cooker: glowing fissures, sulfur crusting everything
			for i in main._n(7):
				main.props._venus_vent(b, main._surface_dir())
			main.props._add_shell(b, Color(0.9, 0.75, 0.4, 0.35), 1.09, false)
			main.mines._spawn_res_nodes(b, 12, "sulfur", 3)
			_spawn_enemies(b, 4, 2)   # even the locals are hostile. it's venus.
		"mars":
			# rust, ruins of exploration, and iridium under the dust --
			# the RICHEST iridium veins anywhere are down this shaft
			main.mines._build_mine(b, main.mines.MINE_DIRS["Mars"], "raw_irid", 3, Color("#2a8f6a"), 14)
			for i in main._n(8):
				main.props._crater(b, main._surface_dir(), randf_range(1.2, 3.5), Color("#a5502f"))
			main.mines._spawn_res_nodes(b, 10, "raw_irid", 2)
			main.props._mars_rover(b)
		"gas":
			pass   # no surface, no loot. just clouds all the way down.
		"lava":
			# Sanus: the wealth is IN the ground, guarded by the sky.
			# deposits here are half-melted -- glowing slag you crack open
			main.mines._spawn_res_nodes(b, 10, "ultima", 2, Color("#ff5a1a"), 2.2)
			main.mines._spawn_res_nodes(b, 8, "raw_irid", 3, Color("#b8300a"), 1.4)
			_spawn_rocks(b, 10, Color("#2a0c06"))   # cooled slag boulders
		"volcanic":
			# Extroma: geologically furious, economically generous -- its
			# uranium shaft out-yields everything in the Dude system
			main.mines._build_mine(b, main.mines.MINE_DIRS["Extroma"], "uranium", 3, Color("#9aff2a"), 22)
			for i in main._n(9):
				main.props._volcano(b, main._surface_dir())
			for i in main._n(8):
				main.props._boiling_spring(b, main._surface_dir())
			main.mines._spawn_res_nodes(b, 8, "coal", 3)
			main.mines._spawn_res_nodes(b, 6, "raw_irid", 2)
			main.mines._spawn_res_nodes(b, 10, "uranium", 2)   # the volcanic gut glows green
			main.mines._spawn_res_nodes(b, 10, "sulfur", 3)   # sulfur crusts the springs
		"varnisol":
			# Varnisol: the gentle one. Pine woods, a big lake, wildlife.
			main.mines._spawn_res_nodes(b, 7, "coal", 2)   # forest coal under the pines
			for i in main._n(40):
				# knife-harvestable undergrowth: plant fiber grows here
				var vp := Plant.new()
				main.add_child(vp)
				var vpd := main._surface_dir()
				vp.global_transform = Transform3D(main._basis_from_up(vpd),
					b.center + vpd * b.radius)
			var grove := main._surface_dir()
			for i in main._n(34):
				var pd := (grove + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2),
					randf_range(-0.2, 0.2))).normalized() if i < main._n(24) else main._surface_dir()
				main.props._pine(b, pd)
			main.props._earth_lake(b, (grove + Vector3(0.3, 0.0, 0.25)).normalized())
			for i in main._n(3):
				main.props._earth_lake(b, main._surface_dir())
			for i in main._n(6):
				main.props._earth_mountain(b, main._surface_dir())
			for i in main._n(26):
				# LAND animals only, and they are EVERYWHERE on the planet
				var an := Animal.new()
				an.setup(b, true)
				an.ground_locked = true   # Varnisol fauna NEVER leaves the dirt
				main.add_child(an)
				var ad := main._surface_dir()
				an.global_transform = Transform3D(main._basis_from_up(ad),
					b.center + ad * (b.radius + 1.5))
				main.props._varnisolify(an)
		"crystal":
			# ultima crystals: guarded, far, worth the trip
			for i in 22:
				var cr := Destructible.new()
				var h := randf_range(2.5, 6.0)
				cr.setup(Vector3(randf_range(0.8, 1.4), h, randf_range(0.8, 1.4)),
					Color("#7df9ff"), 3, 5, 3.0, 0.0, "ultima", 1)
				main.add_child(cr)
				var cd := main._surface_dir()
				cr.global_transform = Transform3D(main._basis_from_up(cd), b.center + cd * (b.radius + h * 0.5))
			main.mines._register_crates(b, 12, 30)
			_spawn_enemies(b, 10, 6)   # heavily guarded
			# nerfed: was 2 ultima x 26 veins -- it printed ultima
			main.mines._build_mine(b, main.mines.MINE_DIRS["Crystalia"], "ultima", 1, Color("#7df9ff"), 14)
		_:
			pass

## Plain breakable boulders: no ore, a little pocket change, pure geology.
func _spawn_rocks(b, count: int, col: Color) -> void:
	for i in main._n(count):
		var nd := Destructible.new()
		nd.rock = true
		var s := randf_range(1.0, 2.4)
		nd.setup(Vector3(s, s * randf_range(0.7, 1.2), s), col, 2, 3, 0.1)
		main.add_child(nd)
		var d := main._surface_dir()
		# half-buried: deposits GROW out of the ground, they don't balance on it
		nd.global_transform = Transform3D(main._basis_from_up(d), b.center + d * (b.radius + s * 0.08))

func _spawn_enemies(b, count: int, level: int) -> void:
	for i in main._n(count):
		var e := Enemy.new()
		e.setup(level, b)
		main.add_child(e)
		var dir := main._surface_dir()
		e.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * (b.radius + 2.0))

func _spawn_flora(b) -> void:
	# FORESTS: dense clusters around a few centres; the rest scattered.
	var forests: Array = []
	for i in 4:
		forests.append(main._surface_dir())
	for i in main._n(130):
		var pl := Plant.new()
		main.add_child(pl)
		var d: Vector3
		if i < 80:
			# forest member: perturb around a forest centre
			var f: Vector3 = forests[i % forests.size()]
			d = (f + Vector3(randf_range(-0.14, 0.14), randf_range(-0.14, 0.14), randf_range(-0.14, 0.14))).normalized()
		else:
			d = main._surface_dir()
		pl.global_transform = Transform3D(main._basis_from_up(d), b.center + d * b.radius)
	var shroom_dirs: Array = []
	for i in 55:
		var mu := Mushroom.new()
		main.add_child(mu)
		var d2 := main._surface_dir()
		shroom_dirs.append(d2)
		mu.global_transform = Transform3D(main._basis_from_up(d2), b.center + d2 * b.radius)
	# animals: LAND ones live in the forests, FLIERS fill the skies elsewhere
	for i in 30:
		var an := Animal.new()
		var d3: Vector3
		if i < 20:
			var f2: Vector3 = forests[i % forests.size()]
			d3 = (f2 + Vector3(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1), randf_range(-0.1, 0.1))).normalized()
			an.setup(b, true)    # grounded: walkers + tiny hoppers
		else:
			d3 = main._surface_dir()
			an.setup(b, false)   # flier
		main.add_child(an)
		an.global_transform = Transform3D(main._basis_from_up(d3), b.center + d3 * (b.radius + 1.0))
	# tiny bugs scuttling around the mushrooms
	for i in 14:
		var bug := Animal.new()
		bug.setup(b, true, true)
		main.add_child(bug)
		var md: Vector3 = shroom_dirs[randi() % shroom_dirs.size()]
		md = (md + Vector3(randf_range(-0.02, 0.02), randf_range(-0.02, 0.02), randf_range(-0.02, 0.02))).normalized()
		bug.global_transform = Transform3D(main._basis_from_up(md), b.center + md * (b.radius + 0.4))
	# a few Permadeath Apples hidden among the plants
	for i in 3:
		var pa := PermaApple.new()
		main.add_child(pa)
		var d := main._surface_dir()
		pa.global_transform = Transform3D(main._basis_from_up(d), b.center + d * (b.radius + 1.5))

func _euclid_landmarks(b) -> void:
	# North pole: a TINY temple. Doctor-Who rules: small outside,
	# cathedral inside. No signs.
	var np: Vector3 = b.center + Vector3.UP * b.radius
	var tiers := [Vector3(8, 1.6, 8), Vector3(6, 1.6, 6), Vector3(4, 2.4, 4)]
	var y := 0.0
	for t in tiers:
		var step := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = t
		step.mesh = m
		step.material_override = Destructible.make_material(Color("#d8c48a"), 0.08)
		main.add_child(step)
		step.global_transform = Transform3D(main._basis_from_up(Vector3.UP), np + Vector3.UP * (y + t.y * 0.5))
		y += t.y
	for ci in 4:
		var ang := TAU * float(ci) / 4.0 + PI / 4.0
		var colmn := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.3
		cm2.bottom_radius = 0.4
		cm2.height = 3.0
		colmn.mesh = cm2
		colmn.material_override = Destructible.make_material(Color("#c9b47e"), 0.05)
		main.add_child(colmn)
		colmn.global_transform = Transform3D(main._basis_from_up(Vector3.UP),
			np + Vector3(cos(ang) * 5.5, 1.5, sin(ang) * 5.5))
	# a small red button block by the base. figure it out.
	main.temple._temple_np = np
	main.temple._temple_B = main._basis_from_up(Vector3.UP)
	main.temple._temple_btn = Gate.new().configure({
		"action": "terminal", "label": "DOOR TERMINAL", "color": Color("#c22")})
	main.add_child(main.temple._temple_btn)
	main.temple._temple_btn.global_transform = Transform3D(main.temple._temple_B, np + Vector3(0, 0, 8.0))
	Zones.build_temple_interior(main, np + Vector3(0, 2, 20),
		Universe.make_flat_body(Zones.TEMPLE_POS))

	# South pole: the sealed pyramid. Mind Core opens it. Zero-g inside.
	var sp: Vector3 = b.center + Vector3.DOWN * b.radius
	# the pyramid wears SANDSTONE BRICKS: staggered courses, mortar
	# seams, sun-baked grain -- and its base runs deep into the planet
	# so the curvature can never make it look like it is balancing
	var pyr := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 26.2
	cm.height = 34.0
	cm.radial_segments = 4
	pyr.mesh = cm
	var bsh := Shader.new()
	bsh.code = """shader_type spatial;
varying vec2 buv;
void vertex(){ buv = UV; }
float h2(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment(){
	vec2 uv = buv * vec2(28.0, 18.0);
	float row = floor(uv.y);
	uv.x += fract(row * 0.5);   // staggered courses
	vec2 c = floor(uv);
	vec2 f = fract(uv);
	float mortar = smoothstep(0.0, 0.06, f.x) * smoothstep(1.0, 0.94, f.x)
		* smoothstep(0.0, 0.09, f.y) * smoothstep(1.0, 0.91, f.y);
	float tone = 0.82 + 0.18 * h2(c);
	vec3 sand = vec3(0.71, 0.58, 0.33) * tone;
	vec3 seam = vec3(0.45, 0.36, 0.22);
	ALBEDO = mix(seam, sand, mortar);
	ROUGHNESS = 0.95;
}"""
	var bmat9 := ShaderMaterial.new()
	bmat9.shader = bsh
	pyr.material_override = bmat9
	main.add_child(pyr)
	pyr.global_transform = Transform3D(main._basis_from_up(Vector3.DOWN),
		sp + Vector3.DOWN * 9.0)
	main.temple._pyramid_exit = sp + Vector3.DOWN * 2.0
	# THE DOOR: one framed opening at the base. Sealed by a slab until
	# the Mind Core has been activated; then F slides it into the sand.
	var dxf := Transform3D(main._basis_from_up(Vector3.DOWN), sp + Vector3.DOWN * 2.0)
	var dyaw := PI / 4.0   # centered on one of the four faces
	var ddir := Vector3(cos(dyaw), 0, sin(dyaw))
	for fp9 in [[Vector3(0.6, 5.0, 0.8), Vector3(-2.2, 2.5, 0)],
			[Vector3(0.6, 5.0, 0.8), Vector3(2.2, 2.5, 0)],
			[Vector3(5.0, 0.6, 0.8), Vector3(0, 5.0, 0)]]:
		var fr9 := MeshInstance3D.new()
		fr9.mesh = Surfaces.box_mesh(fp9[0] as Vector3)
		fr9.material_override = Surfaces.stone(Color("#8a7038"))
		main.add_child(fr9)
		fr9.global_transform = dxf
		fr9.rotate_object_local(Vector3.UP, dyaw)
		fr9.translate_object_local(Vector3(0, 0, 14.0))
		fr9.translate_object_local(fp9[1] as Vector3)
	var pgate := Gate.new().configure({
		"target": Zones.pyramid_spawn(), "zone": "flat", "zone_g": 9.0,
		"label": "ENTER", "color": Color("#ffcf40"),
		"requires": "mindcore"})
	main.add_child(pgate)
	pgate.global_transform = dxf
	pgate.rotate_object_local(Vector3.UP, dyaw)
	pgate.translate_object_local(Vector3(0, 0.5, 13.9))
	# the interior is a POCKET REALM, Euclid-temple rules: the inside
	# is bigger than the outside and shaped like the outside
	Zones.build_pyramid_interior(main,
		dxf.translated_local(Vector3(0, 0, 0)).origin
		+ (dxf.basis * Basis(Vector3.UP, dyaw) * Vector3(0, 0, 1)) * 17.0
		+ (dxf.basis * Vector3(0, 1, 0)) * 1.0)
	var pdl := Label3D.new()
	pdl.text = "PYRAMID DOOR [F]"
	pdl.font_size = 26
	pdl.pixel_size = 0.008
	pdl.modulate = Color("#ffcf40")
	pdl.outline_size = 8
	pdl.outline_modulate = Color(0, 0, 0, 0.9)
	pdl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	main.add_child(pdl)
	pdl.global_transform = dxf
	pdl.rotate_object_local(Vector3.UP, dyaw)
	pdl.translate_object_local(Vector3(0, 5.8, 14.6))
	# inside the pyramid: the MENGER SHRINE. F + prism shards = enchant.
	var shrine := MengerShrine.new()
	main.add_child(shrine)
	shrine.global_transform = Transform3D(main._basis_from_up(Vector3.DOWN),
		sp + Vector3.DOWN * 4.6)

func _place_on_surface(b, node: Node3D, dir: Vector3, after: Callable) -> void:
	main.add_child(node)
	node.global_transform = Transform3D(main._basis_from_up(dir), b.center + dir * b.radius)
	after.call(node)
