class_name PlayerHands
extends Part
## What you see yourself holding, and the model behind every item.

var player: Player

const HAND_JAB := Vector3(0.26, -0.30, -1.55)

## Every placeable machine you hold IS the machine -- the real model,
## shrunk to hand size, turned so its face points screen-left. No more
## mystery cubes that look nothing like what you're about to place.
const HELD_MACHINE_IDS := ["chest", "furnace", "coinifier", "autominer",
	"spawnbeacon", "generator", "coaldrill", "bioreactor", "rtg", "creativegen", "prisreactor",
	"capacitor", "ultracap", "efurnace", "eseller", "atm", "ecomputer",
	"scomputer", "elight", "lightbox", "switch", "teleporter", "extender",
	"nreactor", "waypoint", "rocket", "rocket2", "netanalyser",
	"tv", "tvbig", "camtv"]

func _update_hand(delta: float) -> void:
	if not player._hand:
		return
	player._punch = maxf(0.0, player._punch - delta / 0.22)      # ~0.22s total
	var e := 1.0 - player._punch                          # progress 0..1
	# fast snap out (first 35%), smoother pull back
	var reach := (e / 0.35) if e < 0.35 else (1.0 - (e - 0.35) / 0.65)
	reach = clampf(reach, 0.0, 1.0)
	reach = reach * reach * (3.0 - 2.0 * reach)    # smoothstep
	player._hand.position = Player.HAND_REST.lerp(HAND_JAB, reach)
	player._hand.rotation.x = -reach * 0.5
	_update_held()

func _update_held_layers() -> void:
	if player._hand != null:
		player._set_layers(player._hand, 1 << 9)

func _update_held() -> void:
	if not player._held:
		return
	for c in player._held.get_children():
		c.queue_free()
	var id: String = Inventory.slot_id(Inventory.selected)
	if id == "" or id == "fists":
		player._held.visible = false
		if player._body and is_instance_valid(player._body):
			player._body.set_held(null)
			player._apply_body_vis()
		return
	player._held.visible = true
	_make_held_model(id)
	if int(Inventory.enchant.get(id, 0)) > 0:
		_ench_shine(player._held)
	# mirror the model into the third-person hand
	if player._body and is_instance_valid(player._body):
		player._body.set_held(player._held.duplicate(), Inventory.weapons.has(id))
		# the body's copy joins the body layer: cameras see it, YOU don't
		# (no phantom second AK floating in first person)
		player._apply_body_vis()

## Build the SAME model the hand would hold, as a free-standing node.
## Icons and dropped items borrow it so nothing is ever a mystery cube.
	_update_held_layers()

## THE armor model: one source of truth worn by the hand, the icon and
## the floor drop alike. Prism and ultima pieces keep their true glow.
func _armor_model(id: String) -> void:
	var c: Color = Inventory.armors[id]["color"]
	var mat: Material = Destructible.make_material(c, 0.35)
	if id.begins_with("prism_"):
		mat = Human._prism_material()
	elif id.begins_with("ultima_"):
		mat = Surfaces.portal(Color("#7df9ff"))
	var aslot := str(Inventory.armors[id]["slot"])
	var mk := func(size: Vector3, pos: Vector3) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.position = pos
		mi.material_override = mat
		player._held.add_child(mi)
	match aslot:
		"head":
			# dome + brim, open face
			var dome := MeshInstance3D.new()
			var dm := SphereMesh.new()
			dm.radius = 0.2
			dm.height = 0.24
			dm.is_hemisphere = true
			dome.mesh = dm
			dome.material_override = mat
			dome.position = Vector3(0, 0.02, 0)
			player._held.add_child(dome)
			mk.call(Vector3(0.42, 0.05, 0.42), Vector3(0, 0.0, 0))
		"chest":
			mk.call(Vector3(0.34, 0.3, 0.07), Vector3(0, 0.05, -0.05))
			mk.call(Vector3(0.34, 0.3, 0.07), Vector3(0, 0.05, 0.08))
			mk.call(Vector3(0.12, 0.07, 0.16), Vector3(-0.2, 0.22, 0.0))
			mk.call(Vector3(0.12, 0.07, 0.16), Vector3(0.2, 0.22, 0.0))
		"legs":
			mk.call(Vector3(0.13, 0.34, 0.13), Vector3(-0.09, 0, 0))
			mk.call(Vector3(0.13, 0.34, 0.13), Vector3(0.09, 0, 0))
			mk.call(Vector3(0.32, 0.09, 0.15), Vector3(0, 0.2, 0))
		"boots":
			mk.call(Vector3(0.13, 0.14, 0.24), Vector3(-0.09, -0.05, -0.03))
			mk.call(Vector3(0.13, 0.14, 0.24), Vector3(0.09, -0.05, -0.03))
			mk.call(Vector3(0.13, 0.06, 0.1), Vector3(-0.09, -0.09, -0.14))
			mk.call(Vector3(0.13, 0.06, 0.1), Vector3(0.09, -0.09, -0.14))

func model_for(id: String) -> Node3D:
	var keep := player._held
	var out := Node3D.new()
	player._held = out
	_make_held_model(id)
	player._held = keep
	return out

# --- tiny in-hand models -------------------------------------------------

func _hm_box(sz: Vector3, pos: Vector3, col: Color, emit: float = 0.4) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = sz
	mi.mesh = m
	mi.material_override = Destructible.make_material(col, emit)
	mi.position = pos
	player._held.add_child(mi)
	return mi

func _hm_cyl(r: float, h: float, pos: Vector3, col: Color, emit: float = 0.4, top_r: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if top_r < 0.0 else top_r
	m.height = h
	mi.mesh = m
	mi.material_override = Destructible.make_material(col, emit)
	mi.position = pos
	player._held.add_child(mi)
	return mi

func _held_machine(id: String) -> bool:
	if not HELD_MACHINE_IDS.has(id):
		return false
	if Main.here == null:
		return false
	var mach := PlacedObjects.make(id)
	if mach == null:
		return false
	mach.process_mode = Node.PROCESS_MODE_DISABLED   # a model, not a machine
	player._held.add_child(mach)
	_strip_held(mach)
	mach.scale = Vector3.ONE * 0.14
	mach.position = Vector3(0, -0.16, 0)
	mach.rotation_degrees = Vector3(0, -90, 0)   # face turned to the left
	return true

## Kill everything about the copy that isn't looks: collision (it would
## eat your own F-ray), labels, sensor areas.
func _strip_held(n: Node) -> void:
	if n is CollisionObject3D:
		n.collision_layer = 0
		n.collision_mask = 0
	if n is Area3D:
		n.monitoring = false
	if n is Label3D:
		n.visible = false
	for c in n.get_children():
		_strip_held(c)

func _ench_shine(n: Node) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_overlay = Inventory.ench_overlay()
	for c9 in n.get_children():
		_ench_shine(c9)

func _make_held_model(id: String) -> void:
	if _held_machine(id):
		return
	var col := _held_color(id)
	var dark := Color("#2a2a30")
	if Inventory.armors.has(id):
		# ARMOR IN HAND: the piece itself, tinted its own color -- no
		# item may remain a cube
		var ac9: Color = Inventory.armors[id]["color"]
		if id.ends_with("helmet"):
			_hm_cyl(0.16, 0.13, Vector3(0, 0.03, 0), ac9, 0.5, 0.14)
			_hm_cyl(0.18, 0.03, Vector3(0, -0.05, 0), ac9, 0.4, 0.18)
		elif id.ends_with("chest"):
			_hm_box(Vector3(0.3, 0.34, 0.08), Vector3(0, 0, 0.03), ac9, 0.5)
			_hm_box(Vector3(0.3, 0.34, 0.08), Vector3(0, 0, -0.03), ac9, 0.4)
			_hm_box(Vector3(0.1, 0.06, 0.16), Vector3(-0.16, 0.16, 0), ac9, 0.5)
			_hm_box(Vector3(0.1, 0.06, 0.16), Vector3(0.16, 0.16, 0), ac9, 0.5)
		elif id.ends_with("legs"):
			_hm_box(Vector3(0.11, 0.34, 0.12), Vector3(-0.08, -0.05, 0), ac9, 0.5)
			_hm_box(Vector3(0.11, 0.34, 0.12), Vector3(0.08, -0.05, 0), ac9, 0.5)
			_hm_box(Vector3(0.28, 0.1, 0.13), Vector3(0, 0.15, 0), ac9, 0.4)
		else:
			_hm_box(Vector3(0.1, 0.12, 0.2), Vector3(-0.08, -0.06, 0), ac9, 0.5)
			_hm_box(Vector3(0.1, 0.12, 0.2), Vector3(0.08, -0.06, 0), ac9, 0.5)
		if int(Inventory.enchant.get(id, 0)) > 0:
			_ench_shine(player._held)
		return
	if id == "grenade":
		var gb9 := MeshInstance3D.new()
		var gs9 := SphereMesh.new()
		gs9.radius = 0.11
		gs9.height = 0.2
		gb9.mesh = gs9
		gb9.material_override = Destructible.make_material(Color("#3a4a3a"), 0.3)
		player._held.add_child(gb9)
		_hm_box(Vector3(0.16, 0.03, 0.03), Vector3(0, 0.09, 0), Color("#2a2a30"), 0.4)
		_hm_cyl(0.02, 0.05, Vector3(0.05, 0.13, 0), Color("#c8c8d0"), 0.5)
		return
	if id == "coil":
		_hm_cyl(0.07, 0.2, Vector3.ZERO, Color("#8a5a2a"), 0.4)
		for cr9 in 4:
			var crr := MeshInstance3D.new()
			var crt := TorusMesh.new()
			crt.inner_radius = 0.075
			crt.outer_radius = 0.095
			crr.mesh = crt
			crr.material_override = Destructible.make_material(Color("#e8a050"), 0.7)
			crr.position = Vector3(0, -0.07 + float(cr9) * 0.05, 0)
			player._held.add_child(crr)
		return
	if id == "magnet":
		_hm_box(Vector3(0.06, 0.2, 0.06), Vector3(-0.07, 0, 0), Color("#c03030"), 0.5)
		_hm_box(Vector3(0.06, 0.2, 0.06), Vector3(0.07, 0, 0), Color("#3050c0"), 0.5)
		_hm_box(Vector3(0.2, 0.06, 0.06), Vector3(0, -0.13, 0), Color("#8a8f98"), 0.4)
		return
	if id == "cage":
		for cx9 in [-0.09, 0.0, 0.09]:
			_hm_box(Vector3(0.02, 0.24, 0.02), Vector3(cx9, 0, 0.09), Color("#b8bcc8"), 0.4)
			_hm_box(Vector3(0.02, 0.24, 0.02), Vector3(cx9, 0, -0.09), Color("#b8bcc8"), 0.4)
		_hm_box(Vector3(0.22, 0.02, 0.22), Vector3(0, 0.12, 0), Color("#8a8f98"), 0.4)
		_hm_box(Vector3(0.22, 0.02, 0.22), Vector3(0, -0.12, 0), Color("#8a8f98"), 0.4)
		return
	if id in Monolith.ITEM_IDS:
		# a chain tetrahedron in your hand, glowing its own color
		var tmi := MeshInstance3D.new()
		tmi.mesh = MainframeComplex._tetra_mesh(0.2)
		tmi.material_override = Destructible.make_material(
			Game.MONO_COLORS[Monolith.ITEM_IDS.find(id)], 1.8)
		player._held.add_child(tmi)
		return
	if Inventory.weapons.has(id):
		match id:
			"ak47":
				var wood := Color("#7a4a22")
				var metal := Color("#23252a")
				_hm_box(Vector3(0.09, 0.13, 0.34), Vector3(0, 0.01, 0.1), metal, 0.15)      # receiver
				_hm_box(Vector3(0.08, 0.11, 0.22), Vector3(0, 0.1, 0.42), wood, 0.1)        # stock (slopes up-back)
				_hm_box(Vector3(0.08, 0.05, 0.14), Vector3(0, -0.02, 0.31), wood, 0.1)      # grip wrist
				_hm_box(Vector3(0.06, 0.14, 0.07), Vector3(0, -0.12, 0.2), wood, 0.1)       # pistol grip
				var mag := _hm_box(Vector3(0.055, 0.2, 0.09), Vector3(0, -0.14, 0.02), metal, 0.15)
				mag.rotation_degrees = Vector3(-18, 0, 0)                                    # curved-forward mag
				_hm_box(Vector3(0.08, 0.08, 0.24), Vector3(0, 0.0, -0.16), wood, 0.1)       # handguard
				_hm_cyl(0.022, 0.34, Vector3(0, 0.02, -0.4), metal, 0.2).rotation_degrees = Vector3(90, 0, 0)  # barrel
				_hm_cyl(0.018, 0.05, Vector3(0, 0.02, -0.52), metal, 0.2).rotation_degrees = Vector3(90, 0, 0) # muzzle brake
				_hm_box(Vector3(0.02, 0.07, 0.02), Vector3(0, 0.07, -0.44), metal, 0.15)    # front sight post
				return
			"zapper":
				# stubby SMG: boxy body, twin short barrels, big vents
				_hm_box(Vector3(0.11, 0.13, 0.3), Vector3(0, 0, 0.1), dark, 0.2)
				_hm_cyl(0.022, 0.26, Vector3(0.025, 0.03, -0.14), col, 1.1).rotation_degrees = Vector3(90, 0, 0)
				_hm_cyl(0.022, 0.26, Vector3(-0.025, 0.03, -0.14), col, 1.1).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.12, 0.03, 0.1), Vector3(0, 0.09, 0.08), col, 0.9)
				_hm_box(Vector3(0.06, 0.16, 0.09), Vector3(0, -0.13, 0.2), dark, 0.1)
				_hm_box(Vector3(0.05, 0.12, 0.06), Vector3(0, -0.1, 0.02), col.darkened(0.4), 0.5)
			"knife":
				_hm_box(Vector3(0.07, 0.09, 0.22), Vector3(0, -0.02, 0.18), Color("#4a3020"), 0.1)
				_hm_box(Vector3(0.025, 0.11, 0.42), Vector3(0, 0.02, -0.14), Color("#d8d8e2"), 0.7)
			"voidhammer":
				_hm_cyl(0.035, 0.6, Vector3(0, 0, 0.05), Color("#3a2a4a"), 0.2).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.3, 0.2, 0.2), Vector3(0, 0, -0.32), col, 1.4)
			"cheeselauncher":
				# a fat yellow tube that smells faintly of dairy
				_hm_cyl(0.09, 0.5, Vector3(0, 0.02, -0.1), Color("#ffd94d"), 0.7, 0.11).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.12, 0.14, 0.2), Vector3(0, -0.08, 0.12), Color("#c8a52e"), 0.4)
				_hm_cyl(0.11, 0.06, Vector3(0, 0.02, -0.36), Color("#8a6f1e"), 0.5)
			"massdriver":
				# THE ANSWER: twin heavy rails on a coil stack, orange
				# core burning between them, stock built like furniture
				_hm_box(Vector3(0.14, 0.16, 0.62), Vector3(0, -0.02, -0.1), Color("#23262c"), 0.6)
				_hm_box(Vector3(0.05, 0.06, 0.7), Vector3(-0.07, 0.08, -0.16), Color("#3a3f48"), 0.4)
				_hm_box(Vector3(0.05, 0.06, 0.7), Vector3(0.07, 0.08, -0.16), Color("#3a3f48"), 0.4)
				_hm_box(Vector3(0.04, 0.04, 0.66), Vector3(0, 0.08, -0.16), Color("#ff3d00"), 2.4)
				for rc9 in 3:
					var ring9 := MeshInstance3D.new()
					var rtm9 := TorusMesh.new()
					rtm9.inner_radius = 0.075
					rtm9.outer_radius = 0.105
					ring9.mesh = rtm9
					ring9.material_override = Destructible.make_material(Color("#ff8c42"), 1.2)
					ring9.rotation_degrees = Vector3(90, 0, 0)
					ring9.position = Vector3(0, 0.08, -0.34 + float(rc9) * 0.17)
					player._held.add_child(ring9)
				_hm_box(Vector3(0.06, 0.14, 0.16), Vector3(0, -0.14, 0.14), Color("#2a2a30"), 0.3)
			"rail":
				_hm_box(Vector3(0.2, 0.22, 0.5), Vector3(0, 0, 0.1), dark, 0.2)
				_hm_cyl(0.05, 0.8, Vector3(0, 0.02, -0.4), col, 1.0).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.08, 0.2, 0.1), Vector3(0, -0.18, 0.25), dark, 0.1)
			"raygun":
				_hm_box(Vector3(0.12, 0.14, 0.3), Vector3(0, 0, 0.1), dark, 0.2)
				_hm_cyl(0.04, 0.4, Vector3(0, 0.02, -0.2), col, 1.2).rotation_degrees = Vector3(90, 0, 0)
				_hm_cyl(0.11, 0.04, Vector3(0, 0.02, -0.38), col, 1.6).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.07, 0.18, 0.09), Vector3(0, -0.14, 0.2), dark, 0.1)
			_:
				# generic gun: body + barrel + grip, tinted per weapon
				_hm_box(Vector3(0.14, 0.16, 0.4), Vector3(0, 0, 0.12), dark, 0.2)
				_hm_cyl(0.035, 0.55, Vector3(0, 0.03, -0.25), col, 0.9).rotation_degrees = Vector3(90, 0, 0)
				_hm_box(Vector3(0.07, 0.2, 0.1), Vector3(0, -0.16, 0.26), dark, 0.1)
		return
	if Inventory.armors.has(id):
		_armor_model(id)
		return
	match id:
		"nchip":
			# the neuralink chip: a proper little implant, not a pebble --
			# rounded disc, gold pin ring, glowing trace cross
			var chip := _hm_cyl(0.11, 0.035, Vector3(0, 0, 0), Color("#e8ecf2"), 0.25)
			chip.rotation_degrees = Vector3(90, 0, 0)
			for pang in [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]:
				var pin := _hm_cyl(0.008, 0.05, Vector3(cos(deg_to_rad(pang)) * 0.08,
					0, sin(deg_to_rad(pang)) * 0.08 - 0.0), Color("#c8a030"), 0.4)
				pin.rotation_degrees = Vector3(0, 0, 0)
			_hm_box(Vector3(0.12, 0.012, 0.015), Vector3(0, 0.022, 0), Color("#7be8ff"), 2.0)
			_hm_box(Vector3(0.015, 0.012, 0.12), Vector3(0, 0.022, 0), Color("#7be8ff"), 2.0)
			_hm_box(Vector3(0.04, 0.014, 0.04), Vector3(0, 0.028, 0), Color("#2a2f38"), 0.3)
		"housekit":
			# rolled blueprint + the little demo house from the box art
			_hm_cyl(0.05, 0.42, Vector3(-0.14, 0.02, 0), Color("#7cb8ff"), 0.5).rotation_degrees = Vector3(0, 0, 90)
			_hm_box(Vector3(0.22, 0.16, 0.22), Vector3(0.1, -0.05, 0), Color("#c9b8a0"), 0.2)
			var kroof := MeshInstance3D.new()
			var krm := CylinderMesh.new()
			krm.top_radius = 0.0
			krm.bottom_radius = 0.17
			krm.height = 0.14
			krm.radial_segments = 4
			kroof.mesh = krm
			kroof.position = Vector3(0.1, 0.1, 0)
			kroof.rotation_degrees.y = 45.0
			kroof.material_override = Destructible.make_material(Color("#7a4a3a"), 0.15)
			player._held.add_child(kroof)
			_hm_box(Vector3(0.05, 0.08, 0.01), Vector3(0.1, -0.09, 0.11), Color("#4a3a28"), 0.1)
		"furnkit":
			# the placer: wooden mallet + a pocket chair sample
			var khandle := _hm_cyl(0.03, 0.3, Vector3(-0.12, -0.02, 0), Color("#7a5a34"), 0.2)
			khandle.rotation_degrees = Vector3(0, 0, 12)
			_hm_box(Vector3(0.16, 0.09, 0.09), Vector3(-0.15, 0.14, 0), Color("#5a4428"), 0.2)
			_hm_box(Vector3(0.12, 0.02, 0.1), Vector3(0.12, 0.0, 0), Color("#7a5a34"), 0.25)
			_hm_box(Vector3(0.12, 0.11, 0.02), Vector3(0.12, 0.06, 0.05), Color("#7a5a34"), 0.25)
			for klx in [-0.045, 0.045]:
				_hm_box(Vector3(0.02, 0.07, 0.02), Vector3(0.12 + klx, -0.05, 0), Color("#3a3a3e"), 0.1)
		"cage", "caged_animal", "caged_human":
			var cm2 := IconLib.build_model(id, get_tree())
			cm2.scale = Vector3(0.55, 0.55, 0.55)
			player._held.add_child(cm2)
		"jetpack", "jetpack2", "jetpack3":
			var jmat: Material = null
			if id == "jetpack3":
				jmat = Human._prism_material()
			elif id == "jetpack2":
				jmat = Surfaces.portal(Color("#16394a"))   # dim portal glow
			for fx in [-0.11, 0.11]:
				var tk := _hm_cyl(0.09, 0.4, Vector3(fx, 0, 0), col, 0.6)
				var tip := _hm_cyl(0.09, 0.08, Vector3(fx, 0.24, 0), col.lightened(0.3), 0.9, 0.0)
				if jmat != null:
					tk.material_override = jmat
					tip.material_override = jmat
			_hm_box(Vector3(0.3, 0.16, 0.06), Vector3(0, -0.05, 0.1), dark, 0.2)
		"jetfuel", "fuel":
			var cc := Color("#ffd166") if id == "jetfuel" else Color("#ff8844")
			_hm_cyl(0.12, 0.36, Vector3(0, 0, 0), cc, 0.6)
			_hm_cyl(0.05, 0.08, Vector3(0, 0.22, 0), Color("#888890"), 0.3)
		"jetfuel4":
			for gx in [[-0.08, -0.08], [-0.08, 0.08], [0.08, -0.08], [0.08, 0.08]]:
				_hm_cyl(0.075, 0.4, Vector3(gx[0], 0, gx[1]), Color("#ffb347"), 0.6)
				_hm_cyl(0.03, 0.06, Vector3(gx[0], 0.23, gx[1]), Color("#888890"), 0.3)
		"tankxl":
			_hm_cyl(0.16, 0.42, Vector3(0, 0, 0), Color("#ffa040"), 0.6)
			_hm_cyl(0.06, 0.1, Vector3(0, 0.26, 0), Color("#888890"), 0.3)
		"spawnbeacon":
			_hm_box(Vector3(0.4, 0.04, 0.4), Vector3(0, -0.06, 0), Color("#1a2a20"), 0.2)
			_hm_box(Vector3(0.3, 0.05, 0.3), Vector3(0, -0.02, 0), Color("#2bff6a"), 1.4)
		"locator":
			_hm_box(Vector3(0.26, 0.34, 0.1), Vector3(0, 0, 0), Color("#8a9099"), 0.25)
			_hm_box(Vector3(0.18, 0.14, 0.02), Vector3(0, 0.05, -0.06), Color("#2bff6a"), 2.0)
			_hm_box(Vector3(0.05, 0.05, 0.02), Vector3(-0.07, -0.1, -0.06), Color("#33343a"), 0.1)
			_hm_box(Vector3(0.05, 0.05, 0.02), Vector3(0.02, -0.1, -0.06), Color("#33343a"), 0.1)
			_hm_cyl(0.012, 0.3, Vector3(0.1, 0.3, 0), Color("#b8bcc8"), 0.4)
			var tip2 := MeshInstance3D.new()
			var tm2 := SphereMesh.new()
			tm2.radius = 0.03
			tm2.height = 0.06
			tip2.mesh = tm2
			tip2.position = Vector3(0.1, 0.45, 0)
			tip2.material_override = Destructible.make_material(Color("#ff4444"), 3.0)
			player._held.add_child(tip2)
		"orbitwand":
			_hm_cyl(0.025, 0.5, Vector3(0, 0, 0.05), Color("#3a2a4a"), 0.3).rotation_degrees = Vector3(90, 0, 0)
			var ring := MeshInstance3D.new()
			var rm2 := TorusMesh.new()
			rm2.inner_radius = 0.07
			rm2.outer_radius = 0.11
			ring.mesh = rm2
			ring.position = Vector3(0, 0, -0.28)
			ring.material_override = Destructible.make_material(Color("#9a6bff"), 2.0)
			player._held.add_child(ring)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.05
			om.height = 0.1
			orb.mesh = om
			orb.position = Vector3(0, 0, -0.28)
			orb.material_override = Destructible.make_material(Color("#d0b8ff"), 3.0)
			player._held.add_child(orb)
		"wire":
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.09
			tm.outer_radius = 0.16
			t.mesh = tm
			t.material_override = Destructible.make_material(Color("#4cc9f0"), 0.8)
			player._held.add_child(t)
		"wiretool":
			# lineman's pliers with a wire spool on the hip of the handle
			_hm_box(Vector3(0.05, 0.05, 0.24), Vector3(-0.035, 0, 0.14), Color("#c03a3a"), 0.2).rotation_degrees = Vector3(0, 6, 0)
			_hm_box(Vector3(0.05, 0.05, 0.24), Vector3(0.035, 0, 0.14), Color("#c03a3a"), 0.2).rotation_degrees = Vector3(0, -6, 0)
			_hm_box(Vector3(0.04, 0.06, 0.14), Vector3(-0.02, 0, -0.08), Color("#8a8a94"), 0.3).rotation_degrees = Vector3(0, -8, 0)
			_hm_box(Vector3(0.04, 0.06, 0.14), Vector3(0.02, 0, -0.08), Color("#8a8a94"), 0.3).rotation_degrees = Vector3(0, 8, 0)
			var spool := _hm_cyl(0.08, 0.1, Vector3(0, -0.1, 0.2), Color("#5ad0ff"), 0.8)
			spool.rotation_degrees = Vector3(0, 0, 90)
		"funneltool":
			# a funnel on a grip: wide cone, spout, orange service handle
			_hm_cyl(0.16, 0.16, Vector3(0, 0.08, -0.1), Color("#ffa040"), 0.5, 0.05)
			_hm_cyl(0.035, 0.16, Vector3(0, -0.07, -0.1), Color("#c87830"), 0.4)
			_hm_box(Vector3(0.06, 0.07, 0.2), Vector3(0, -0.02, 0.12), Color("#2a2a30"), 0.2)
		"charm":
			var gem := _hm_box(Vector3(0.12, 0.16, 0.1), Vector3(0, -0.02, 0), Color("#b56cff"), 2.5)
			gem.rotation_degrees = Vector3(45, 0, 45)
			var loop := MeshInstance3D.new()
			var lm2 := TorusMesh.new()
			lm2.inner_radius = 0.05
			lm2.outer_radius = 0.08
			loop.mesh = lm2
			loop.position = Vector3(0, 0.14, 0)
			loop.material_override = Destructible.make_material(Color("#ffd166"), 0.6)
			player._held.add_child(loop)
		"warpshard":
			var sh := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.14, 0.34, 0.1)
			sh.mesh = pm
			sh.rotation_degrees = Vector3(0, 0, 12)
			sh.material_override = Destructible.make_material(Color("#7cf9ff"), 2.5)
			player._held.add_child(sh)
		"cage", "caged_animal":
			_hm_box(Vector3(0.34, 0.04, 0.34), Vector3(0, -0.16, 0), dark, 0.2)
			_hm_box(Vector3(0.34, 0.04, 0.34), Vector3(0, 0.16, 0), dark, 0.2)
			for bx in [-0.15, -0.05, 0.05, 0.15]:
				_hm_cyl(0.012, 0.32, Vector3(bx, 0, -0.15), Color("#b0b0b8"), 0.3)
				_hm_cyl(0.012, 0.32, Vector3(bx, 0, 0.15), Color("#b0b0b8"), 0.3)
			if id == "caged_animal":
				_hm_box(Vector3(0.16, 0.12, 0.16), Vector3(0, -0.08, 0), Color("#7d9c4a"), 0.4)
		"catfood":
			_hm_cyl(0.11, 0.16, Vector3(0, 0, 0), Color("#e8956a"), 0.4)
			_hm_box(Vector3(0.16, 0.02, 0.1), Vector3(0, 0.09, 0), Color("#c8c8d0"), 0.5)
		"noodle":
			_hm_cyl(0.15, 0.12, Vector3(0, -0.04, 0), Color("#e8e0d0"), 0.3, 0.11)
			for nx in [-0.06, 0.0, 0.06]:
				_hm_cyl(0.015, 0.16, Vector3(nx, 0.08, 0), Color("#ffcf40"), 0.8).rotation_degrees = Vector3(0, 0, nx * 120.0)
		"ward":
			_hm_cyl(0.05, 0.4, Vector3(0, 0, 0), Color("#5a3020"), 0.2)
			_hm_box(Vector3(0.2, 0.08, 0.06), Vector3(0, 0.14, 0), Color("#ff6aa0"), 1.2)
			_hm_box(Vector3(0.14, 0.08, 0.06), Vector3(0, 0.0, 0), Color("#ff6aa0"), 0.9)
		"permapple":
			var ap := MeshInstance3D.new()
			var am2 := SphereMesh.new()
			am2.radius = 0.14
			am2.height = 0.26
			ap.mesh = am2
			ap.material_override = Destructible.make_material(Color("#8b0000"), 1.2)
			player._held.add_child(ap)
			_hm_cyl(0.015, 0.08, Vector3(0, 0.16, 0), Color("#4a3020"), 0.2)
		"banana":
			for i2 in 3:
				var seg := _hm_box(Vector3(0.07, 0.07, 0.14), Vector3(0, -0.02 + float(i2) * 0.035, -0.1 + float(i2) * 0.11), Color("#ffe135"), 0.5)
				seg.rotation_degrees = Vector3(-24.0 + float(i2) * 24.0, 0, 0)
		"shroom":
			_hm_cyl(0.05, 0.14, Vector3(0, -0.06, 0), Color("#e8e0d0"), 0.3)
			var cap2 := MeshInstance3D.new()
			var cm2 := SphereMesh.new()
			cm2.radius = 0.13
			cm2.height = 0.14
			cm2.is_hemisphere = true
			cap2.mesh = cm2
			cap2.position = Vector3(0, 0.01, 0)
			cap2.material_override = Destructible.make_material(Color("#d13a3a"), 0.6)
			player._held.add_child(cap2)
		"meat", "cooked_meat":
			var mc := Color("#c05050") if id == "meat" else Color("#8a4a2a")
			_hm_box(Vector3(0.14, 0.12, 0.2), Vector3(0, 0, -0.04), mc, 0.3)
			_hm_cyl(0.025, 0.16, Vector3(0, 0, 0.14), Color("#e8e0d0"), 0.3).rotation_degrees = Vector3(90, 0, 0)
		"salad":
			_hm_cyl(0.15, 0.1, Vector3(0, -0.05, 0), Color("#3a5a2a"), 0.3, 0.12)
			for sx2 in [-0.06, 0.0, 0.06]:
				_hm_box(Vector3(0.07, 0.05, 0.07), Vector3(sx2, 0.03, sx2 * 0.5), Color("#7ddc5a"), 0.6)
		"backpack", "backpack2", "ubackpack":
			var bc2 := Color("#7d9c4a") if id == "backpack" else (Color("#ff7ce9") if id == "backpack2" else Color("#c86bff"))
			_hm_box(Vector3(0.26, 0.32, 0.14), Vector3(0, 0, 0), bc2, 0.4)
			_hm_box(Vector3(0.18, 0.12, 0.06), Vector3(0, 0.04, -0.1), bc2.darkened(0.3), 0.3)
			for sx3 in [-0.09, 0.09]:
				_hm_box(Vector3(0.04, 0.3, 0.02), Vector3(sx3, 0, 0.09), Color("#3a3a30"), 0.2)
		"hyperdrive":
			var hd := MeshInstance3D.new()
			var hm2 := TorusMesh.new()
			hm2.inner_radius = 0.09
			hm2.outer_radius = 0.16
			hd.mesh = hm2
			hd.material_override = Destructible.make_material(Color("#c86bff"), 2.0)
			player._held.add_child(hd)
			_hm_cyl(0.05, 0.2, Vector3(0, 0, 0), Color("#3a2a4a"), 0.8).rotation_degrees = Vector3(90, 0, 0)
		"engine_mk2":
			_hm_cyl(0.14, 0.2, Vector3(0, 0.06, 0), Color("#ff8c42"), 0.5, 0.08)
			_hm_cyl(0.16, 0.12, Vector3(0, -0.1, 0), Color("#2a2a30"), 0.9, 0.2)
		"nucengine":
			_hm_cyl(0.14, 0.22, Vector3(0, 0.05, 0), Color("#2a2a30"), 0.9, 0.2)
			_hm_cyl(0.1, 0.1, Vector3(0, -0.12, 0), Color("#444a52"), 0.6, 0.05)
			_hm_cyl(0.17, 0.05, Vector3(0, 0.02, 0), Color("#5aff3a"), 2.0)
		"rcs":
			_hm_box(Vector3(0.18, 0.18, 0.18), Vector3.ZERO, Color("#8fe8ff"), 0.5)
			for rd in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0.12, 0), Vector3(0, -0.12, 0)]:
				_hm_cyl(0.03, 0.07, rd, Color("#2a2a30"), 0.6, 0.05).rotation_degrees = \
					Vector3(0, 0, 90) if absf(rd.x) > 0.0 else Vector3.ZERO
		"ultima":
			# THE crystal, wearing THE ultima effect: the same boiling
			# portal material as every ultima vein in every mine
			for cs9 in [[0.05, 0.3, Vector3.ZERO, 0.0],
					[0.035, 0.2, Vector3(0.07, -0.02, 0.02), 24.0],
					[0.03, 0.16, Vector3(-0.06, -0.03, -0.02), -20.0]]:
				var uc := _hm_cyl(float(cs9[0]), float(cs9[1]),
					cs9[2] as Vector3, Color("#7df9ff"), 2.2, 0.005)
				uc.material_override = Surfaces.portal(Color("#7df9ff"))
				uc.rotation_degrees = Vector3(0, 0, float(cs9[3]))
		"prism":
			# the prism shard wears THE prism effect -- same material as
			# the prism deposits -- with three colored facets riding it
			var pc := _hm_cyl(0.05, 0.3, Vector3.ZERO, Color("#ffffff"), 1.4, 0.005)
			pc.material_override = Human._prism_material()
			pc.rotation_degrees = Vector3(0, 0, 8.0)
			_hm_box(Vector3(0.02, 0.16, 0.02), Vector3(0.05, 0.0, 0.0),
				Color("#ff5566"), 2.0)
			_hm_box(Vector3(0.02, 0.14, 0.02), Vector3(-0.04, -0.02, 0.03),
				Color("#66ff99"), 2.0)
			_hm_box(Vector3(0.02, 0.12, 0.02), Vector3(0.0, -0.04, -0.05),
				Color("#7cc8ff"), 2.0)
		"uranium":
			# dull rock, wrong green light leaking from the cracks
			_hm_box(Vector3(0.16, 0.13, 0.14), Vector3.ZERO, Color("#3a3f38"), 0.1)
			_hm_box(Vector3(0.17, 0.02, 0.02), Vector3(0, 0.02, 0.0),
				Color("#5aff3a"), 2.4)
			_hm_box(Vector3(0.02, 0.12, 0.02), Vector3(0.04, 0, 0.055),
				Color("#5aff3a"), 2.4)
		"sulfur":
			for sy9 in [[Vector3(0.12, 0.1, 0.12), Vector3.ZERO],
					[Vector3(0.08, 0.07, 0.08), Vector3(0.06, 0.07, 0.02)],
					[Vector3(0.06, 0.05, 0.06), Vector3(-0.06, 0.06, -0.03)]]:
				_hm_box(sy9[0] as Vector3, sy9[1] as Vector3,
					Color("#e8d44f"), 0.5)
		"ingot":
			_hm_box(Vector3(0.2, 0.07, 0.09), Vector3.ZERO, Color("#b8bcc8"), 0.3)
			_hm_box(Vector3(0.16, 0.02, 0.07), Vector3(0, 0.045, 0),
				Color("#d5d9e2"), 0.5)
		"irid":
			_hm_box(Vector3(0.2, 0.07, 0.09), Vector3.ZERO, Color("#8a6cff"), 0.7)
			_hm_box(Vector3(0.16, 0.02, 0.07), Vector3(0, 0.045, 0),
				Color("#b09aff"), 1.1)
		"raw_ingot":
			_hm_box(Vector3(0.15, 0.12, 0.13), Vector3.ZERO, Color("#6f6a63"), 0.1)
			_hm_box(Vector3(0.05, 0.04, 0.05), Vector3(0.04, 0.05, 0.03),
				Color("#b8bcc8"), 0.6)
			_hm_box(Vector3(0.04, 0.03, 0.04), Vector3(-0.05, 0.02, -0.04),
				Color("#b8bcc8"), 0.6)
		"raw_irid":
			_hm_box(Vector3(0.15, 0.12, 0.13), Vector3.ZERO, Color("#57505e"), 0.1)
			_hm_box(Vector3(0.05, 0.04, 0.05), Vector3(0.04, 0.05, 0.03),
				Color("#8a6cff"), 1.0)
			_hm_box(Vector3(0.04, 0.03, 0.04), Vector3(-0.05, 0.02, -0.04),
				Color("#8a6cff"), 1.0)
		"semicircle":
			var scm := MeshInstance3D.new()
			var scmesh := TorusMesh.new()
			scmesh.inner_radius = 0.1
			scmesh.outer_radius = 0.16
			scm.mesh = scmesh
			scm.material_override = Destructible.make_material(Color("#ffd166"), 0.8)
			scm.rotation_degrees = Vector3(0, 0, 90)
			scm.scale = Vector3(1, 1, 0.5)   # half a ring, honestly cut
			player._held.add_child(scm)
		"meat":
			_hm_box(Vector3(0.16, 0.09, 0.11), Vector3.ZERO, Color("#c04a4a"), 0.2)
			_hm_box(Vector3(0.05, 0.1, 0.12), Vector3(0.09, 0, 0),
				Color("#e8dcd0"), 0.2)
		"biprop":
			# liquid oxygen and glycerin in one squat pressure bottle
			_hm_cyl(0.055, 0.2, Vector3(0, 0.02, 0), Color("#8fb8d8"), 0.35)
			_hm_cyl(0.058, 0.05, Vector3(0, -0.06, 0), Color("#ff8844"), 0.6)
			_hm_cyl(0.02, 0.05, Vector3(0, 0.14, 0), Color("#c8ccd4"), 0.4)
		"coolcell":
			# a finned cartridge, cold blue down the middle
			_hm_cyl(0.045, 0.24, Vector3.ZERO, Color("#c3ccd6"), 0.4)
			_hm_cyl(0.03, 0.26, Vector3.ZERO, Color("#7be8ff"), 1.6)
			for fy in [-0.07, 0.0, 0.07]:
				_hm_cyl(0.075, 0.012, Vector3(0, fy, 0), Color("#9aa8bc"), 0.3)
		"plasmatorch":
			# grip, neck, and the arc at the tip
			_hm_box(Vector3(0.06, 0.14, 0.06), Vector3(0, -0.06, 0.02),
				Color("#3a3f4a"), 0.2)
			_hm_cyl(0.028, 0.22, Vector3(0, 0.06, -0.05), Color("#c8ccd4"), 0.5)
			_hm_cyl(0.016, 0.05, Vector3(0, 0.06, -0.18), Color("#c86bff"), 2.4)
		"arcade":
			# a hand-sized cabinet: nine parts, not the hundred the real
			# one is made of. Holding a machine must not cost a frame.
			_hm_box(Vector3(0.17, 0.3, 0.16), Vector3(0, 0.02, 0),
				Color("#2a2338"), 0.12)
			_hm_box(Vector3(0.15, 0.09, 0.02), Vector3(0, 0.11, 0.08),
				Color("#0e0d14"), 0.05)
			_hm_box(Vector3(0.13, 0.07, 0.01), Vector3(0, 0.11, 0.092),
				Color("#4fa4ff"), 1.6)
			_hm_box(Vector3(0.17, 0.035, 0.03), Vector3(0, 0.17, 0.07),
				Color("#ffe9a8"), 1.4)
			_hm_box(Vector3(0.17, 0.02, 0.09), Vector3(0, 0.03, 0.07),
				Color("#1a1626"), 0.1)
			_hm_cyl(0.008, 0.03, Vector3(-0.05, 0.05, 0.08),
				Color("#c8ccd4"), 0.4)
			_hm_box(Vector3(0.014, 0.014, 0.014), Vector3(-0.05, 0.068, 0.08),
				Color("#e43b44"), 0.6)
			for bx9 in [-0.01, 0.02, 0.05]:
				_hm_box(Vector3(0.016, 0.008, 0.016), Vector3(bx9, 0.045, 0.075),
					Color("#feae34"), 0.7)
			for nx9 in [-1.0, 1.0]:
				_hm_box(Vector3(0.008, 0.24, 0.008), Vector3(nx9 * 0.085, 0.05, 0.08),
					Color("#26c2cd") if nx9 < 0.0 else Color("#e14bd6"), 2.2)
		"discmaker":
			_hm_box(Vector3(0.22, 0.2, 0.18), Vector3.ZERO, Color("#3f3a56"), 0.12)
			_hm_box(Vector3(0.14, 0.012, 0.02), Vector3(0, 0.03, 0.092),
				Color("#08080c"), 0.03)
			_hm_box(Vector3(0.18, 0.03, 0.14), Vector3(0, 0.115, 0),
				Color("#2a2735"), 0.1)
			_hm_cyl(0.02, 0.012, Vector3(0, 0.135, 0), Color("#4fa4ff"), 1.4)
			_hm_box(Vector3(0.012, 0.012, 0.012), Vector3(0.08, 0.03, 0.095),
				Color("#3aff6a"), 2.0)
		"floppy", "floppy_data":
			# A three-and-a-half inch disc, built like one: a coloured
			# shell with a chamfered corner, a sprung metal shutter, the
			# hub showing through, a write-protect window, and a label
			# you have written on if the disc has anything on it.
			var shell: Color = ArcadeDisc.item_color(id)
			var written: bool = id == "floppy_data"
			_hm_box(Vector3(0.2, 0.2, 0.022), Vector3.ZERO, shell, 0.18)
			_hm_box(Vector3(0.19, 0.19, 0.026), Vector3(0, 0, 0.001),
				shell.lightened(0.12), 0.2)
			# the corner they cut off so you cannot put it in upside down
			_hm_box(Vector3(0.035, 0.035, 0.03), Vector3(0.083, 0.083, 0),
				shell.darkened(0.55), 0.1).rotation_degrees = Vector3(0, 0, 45)
			# shutter: brushed metal, with the slot cut in it
			_hm_box(Vector3(0.088, 0.062, 0.03), Vector3(0.028, 0.082, 0),
				Color("#c8ccd4"), 0.4)
			_hm_box(Vector3(0.03, 0.05, 0.034), Vector3(0.052, 0.082, 0),
				Color("#4a4f5a"), 0.15)
			_hm_box(Vector3(0.088, 0.008, 0.032), Vector3(0.028, 0.11, 0),
				Color("#8d97a5"), 0.3)
			# the hub, seen through the middle of the shell
			_hm_cyl(0.022, 0.026, Vector3(-0.005, -0.005, 0),
				Color("#2a2a30"), 0.1).rotation_degrees = Vector3(90, 0, 0)
			_hm_cyl(0.011, 0.03, Vector3(-0.005, -0.005, 0),
				Color("#9aa4b2"), 0.3).rotation_degrees = Vector3(90, 0, 0)
			# write-protect window, bottom left
			_hm_box(Vector3(0.018, 0.018, 0.03), Vector3(-0.082, -0.082, 0),
				Color("#101014"), 0.05)
			# the label: paper, a colour flash matching the shell, and
			# ruled lines that only a written disc has anything on
			_hm_box(Vector3(0.15, 0.082, 0.028), Vector3(0, -0.032, 0.002),
				Color("#eae4d4") if written else Color("#d8d2c2"), 0.22)
			_hm_box(Vector3(0.15, 0.016, 0.03), Vector3(0, 0.001, 0.003),
				shell.lightened(0.25), 0.45)
			if written:
				for ly in 3:
					_hm_box(Vector3(0.1 - float(ly) * 0.018, 0.006, 0.032),
						Vector3(-0.018 + float(ly) * 0.009,
							-0.03 - float(ly) * 0.018, 0.004),
						Color("#2a2735"), 0.08)
		"arcboard", "arcsmooth":
			# a board: substrate, chips, an edge connector, traces
			var bc := Color("#1e4a2a") if id == "arcboard" else Color("#1e3a5a")
			_hm_box(Vector3(0.24, 0.15, 0.012), Vector3.ZERO, bc, 0.15)
			for cx9 in [-0.06, 0.03]:
				_hm_box(Vector3(0.07, 0.05, 0.016), Vector3(cx9, 0.02, 0.006),
					Color("#15151c"), 0.1)
				for pin in 4:
					_hm_box(Vector3(0.008, 0.008, 0.014),
						Vector3(cx9 - 0.03 + float(pin) * 0.02, -0.012, 0.006),
						Color("#c8ccd4"), 0.4)
			for tr in 3:
				_hm_box(Vector3(0.2, 0.004, 0.014),
					Vector3(0, -0.03 - float(tr) * 0.015, 0.006),
					Color("#3aff6a") if id == "arcboard" else Color("#4fa4ff"), 1.2)
			for gold in 8:
				_hm_box(Vector3(0.012, 0.02, 0.014),
					Vector3(-0.09 + float(gold) * 0.026, -0.072, 0.004),
					Color("#ffd23f"), 0.6)
		"chemmanual":
			# a book. Closed, in your hand, until you open it
			_hm_box(Vector3(0.17, 0.23, 0.035), Vector3.ZERO, Color("#c8a227"), 0.25)
			_hm_box(Vector3(0.16, 0.215, 0.04), Vector3(0.008, 0, 0),
				Color("#e8e2d0"), 0.1)
			_hm_box(Vector3(0.02, 0.23, 0.042), Vector3(-0.078, 0, 0),
				Color("#8a6a15"), 0.3)
		"waypoint":
			_hm_cyl(0.015, 0.3, Vector3(0, 0.05, 0), Color("#b8bcc8"), 0.3)
			_hm_box(Vector3(0.1, 0.06, 0.01), Vector3(0.05, 0.16, 0),
				Color("#ffd166"), 1.4)
		"cheese":
			var wg := MeshInstance3D.new()
			var wgm := PrismMesh.new()
			wgm.size = Vector3(0.16, 0.12, 0.22)
			wg.mesh = wgm
			wg.material_override = Destructible.make_material(Color("#ffd94d"), 0.6)
			wg.rotation_degrees = Vector3(0, 0, 90)
			player._held.add_child(wg)
			for hx9 in [Vector3(0.03, 0.02, 0.05), Vector3(-0.02, -0.02, -0.03),
					Vector3(0.01, 0.04, -0.06)]:
				var hole := MeshInstance3D.new()
				var hm0 := SphereMesh.new()
				hm0.radius = 0.022
				hm0.height = 0.044
				hole.mesh = hm0
				hole.material_override = Destructible.make_material(
					Color("#c8a52e"), 0.2)
				hole.position = hx9
				player._held.add_child(hole)
		"sucfruit":
			var fr9 := MeshInstance3D.new()
			var frm9 := SphereMesh.new()
			frm9.radius = 0.11
			frm9.height = 0.18
			fr9.mesh = frm9
			fr9.material_override = Destructible.make_material(
				Color("#ff9a4d"), 0.8)
			player._held.add_child(fr9)
			for ck9 in 4:
				var ca9 := TAU * float(ck9) / 4.0
				_hm_cyl(0.012, 0.07, Vector3(cos(ca9) * 0.05, 0.1,
					sin(ca9) * 0.05), Color("#ffd23f"), 1.0)
		"plantfiber":
			for fx2 in [-0.04, 0.0, 0.04]:
				_hm_cyl(0.012, 0.3, Vector3(fx2, 0, fx2), Color("#4caf50"), 0.5).rotation_degrees = Vector3(0, 0, fx2 * 200.0)
		"circle":
			# a perfect gold ring, held like the treasure it sells for
			var cring := MeshInstance3D.new()
			var ctm := TorusMesh.new()
			ctm.inner_radius = 0.14
			ctm.outer_radius = 0.28
			cring.mesh = ctm
			cring.rotation_degrees = Vector3(90, 0, 0)
			cring.material_override = Destructible.make_material(Color("#ffd94a"), 0.9)
			player._held.add_child(cring)
		"coal":
			# a fist of glossy black lumps, not a grey mystery cube
			for lofs in [Vector3(0, -0.03, 0), Vector3(0.09, 0.02, 0.05),
					Vector3(-0.08, 0.04, -0.04), Vector3(0.01, 0.1, -0.07),
					Vector3(-0.03, 0.08, 0.07)]:
				var lump := _hm_box(Vector3(0.13, 0.1, 0.11), lofs, Color("#101014"), 0.03)
				lump.rotation_degrees = Vector3(lofs.x * 260.0, lofs.y * 340.0, lofs.z * 300.0)
		_:
			if Mats.has(id) and str(Mats.def(id).get("kind", "")) in \
					["liquid", "gas", "solid"]:
				_hm_chem(id)
			elif Inventory.placeables.has(id):
				# mini machine: coloured body, dark base, glow dot
				_hm_box(Vector3(0.36, 0.3, 0.36), Vector3(0, 0.02, 0), col, 0.5)
				_hm_box(Vector3(0.42, 0.08, 0.42), Vector3(0, -0.17, 0), dark, 0.15)
				_hm_box(Vector3(0.08, 0.08, 0.02), Vector3(0, 0.06, -0.19), col.lightened(0.5), 2.0)
			else:
				_hm_box(Vector3(0.42, 0.42, 0.42), Vector3.ZERO, col, 0.6)

## CHEMISTRY IN HAND. Every compound is glassware you can recognise
## across the room: a flask for a liquid, a pressure bottle for a gas, a
## clamp jar for a solid -- and the four that earned their own shape.
func _hm_chem(id: String) -> void:
	var c: Color = Mats.def(id).get("color", Color("#c0c0c0"))
	match id:
		"toothpaste", "ulti_toothpaste", "ultra_toothpaste", "omega_toothpaste":
			_hm_box(Vector3(0.07, 0.19, 0.045), Vector3(0, 0.01, 0), c, 0.35)
			_hm_box(Vector3(0.085, 0.02, 0.012), Vector3(0, 0.1, 0),
				c.darkened(0.4), 0.2)
			_hm_box(Vector3(0.055, 0.012, 0.05), Vector3(0, 0.04, 0),
				c.lightened(0.5), 0.9)
			_hm_cyl(0.022, 0.04, Vector3(0, -0.11, 0), c.darkened(0.55), 0.2)
			return
		"timmy":
			var core := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 0.07
			cm.height = 0.14
			cm.radial_segments = 4
			cm.rings = 2
			core.mesh = cm
			core.material_override = Destructible.make_material(c, 2.2)
			player._held.add_child(core)
			for rr in [Vector3.ZERO, Vector3(90, 0, 0), Vector3(0, 0, 90)]:
				var ring := MeshInstance3D.new()
				var rm := TorusMesh.new()
				rm.inner_radius = 0.09
				rm.outer_radius = 0.105
				ring.mesh = rm
				ring.rotation_degrees = rr
				ring.material_override = Destructible.make_material(
					Color("#7df9ff"), 1.6)
				player._held.add_child(ring)
			return
		"liqblackhole":
			_hm_cyl(0.07, 0.18, Vector3(0, -0.01, 0), Color("#2a2438"), 0.1, 0.055)
			var ev := MeshInstance3D.new()
			var em := SphereMesh.new()
			em.radius = 0.045
			em.height = 0.09
			ev.mesh = em
			ev.material_override = Destructible.make_material(Color("#05030a"), 0.0)
			ev.position = Vector3(0, -0.01, 0)
			player._held.add_child(ev)
			var acc := MeshInstance3D.new()
			var am := TorusMesh.new()
			am.inner_radius = 0.05
			am.outer_radius = 0.068
			acc.mesh = am
			acc.position = Vector3(0, -0.01, 0)
			acc.material_override = Destructible.make_material(Color("#c86bff"), 2.4)
			player._held.add_child(acc)
			_hm_box(Vector3(0.04, 0.03, 0.04), Vector3(0, 0.1, 0),
				Color("#8a8f9a"), 0.3)
			return
		"dna4d":
			for k in 7:
				var t9 := float(k) / 6.0
				var a9 := t9 * TAU * 1.2
				var y9 := -0.11 + t9 * 0.22
				var b1 := MeshInstance3D.new()
				var bm := SphereMesh.new()
				bm.radius = 0.022
				bm.height = 0.044
				b1.mesh = bm
				b1.position = Vector3(cos(a9) * 0.05, y9, sin(a9) * 0.05)
				b1.material_override = Destructible.make_material(c, 1.2)
				player._held.add_child(b1)
				var b2 := MeshInstance3D.new()
				b2.mesh = bm
				b2.position = Vector3(-cos(a9) * 0.05, y9, -sin(a9) * 0.05)
				b2.material_override = Destructible.make_material(
					Color("#7be8ff"), 1.2)
				player._held.add_child(b2)
				if k % 2 == 0:
					_hm_box(Vector3(0.1, 0.008, 0.008), Vector3(0, y9, 0),
						Color("#e8f0d8"), 0.6).rotation_degrees = \
						Vector3(0, -rad_to_deg(a9), 0)
			return
	match str(Mats.def(id).get("kind", "")):
		"liquid":
			# round-bottom flask: bulb of product, glass neck, stopper
			var bulb := MeshInstance3D.new()
			var bmm := SphereMesh.new()
			bmm.radius = 0.075
			bmm.height = 0.15
			bulb.mesh = bmm
			bulb.position = Vector3(0, -0.03, 0)
			bulb.material_override = Destructible.make_material(c, 0.9)
			player._held.add_child(bulb)
			_hm_cyl(0.03, 0.09, Vector3(0, 0.07, 0), Color("#b8ccd8"), 0.25, 0.024)
			_hm_box(Vector3(0.036, 0.022, 0.036), Vector3(0, 0.125, 0),
				Color("#5a4a3a"), 0.15)
		"gas":
			# pressure bottle: steel shell, lit window, valve and gauge
			_hm_cyl(0.06, 0.18, Vector3(0, -0.01, 0), Color("#8d97a5"), 0.15, 0.055)
			_hm_cyl(0.045, 0.09, Vector3(0, -0.01, 0), c, 1.6)
			_hm_cyl(0.02, 0.045, Vector3(0, 0.11, 0), Color("#c8722f"), 0.3, 0.015)
			_hm_cyl(0.022, 0.012, Vector3(0.045, 0.09, 0), Color("#e8e2d0"),
				0.5).rotation_degrees = Vector3(0, 0, 90)
		_:
			# clamp-lid jar with the compound heaped inside
			_hm_cyl(0.07, 0.15, Vector3(0, -0.02, 0), Color("#aebfcc"), 0.1)
			for k in 4:
				var a8 := TAU * float(k) / 4.0
				var gr := MeshInstance3D.new()
				var gm := SphereMesh.new()
				gm.radius = 0.03
				gm.height = 0.05
				gm.radial_segments = 4
				gm.rings = 2
				gr.mesh = gm
				gr.position = Vector3(cos(a8) * 0.028, -0.045 + (0.02 if k % 2 else 0.0),
					sin(a8) * 0.028)
				gr.material_override = Destructible.make_material(c, 0.7)
				player._held.add_child(gr)
			_hm_cyl(0.075, 0.025, Vector3(0, 0.065, 0), Color("#6f7f93"), 0.2)
			_hm_box(Vector3(0.022, 0.055, 0.012), Vector3(0, 0.035, 0.072),
				Color("#c8ccd4"), 0.3)

func _held_color(id: String) -> Color:
	if Inventory.weapons.has(id):
		return Inventory.weapons[id]["color"]
	if Inventory.items.has(id):
		return Inventory.items[id]["color"]
	match id:
		"rocket": return Color("#ff5964")
		"fuel", "jetfuel", "jetfuel4": return Color("#ffd166")
		"jetpack": return Color("#4cc9f0")
		"rcs": return Color("#8fe8ff")
		"spawnbeacon": return Color("#2bff6a")
		"ward", "noodle": return Color("#ff6aa0")
		"tankxl": return Color("#ffa040")
	return Color("#c0c0c0")
