class_name House
extends StaticBody3D
## A house: small on the outside, a whole flat-gravity room on the
## inside (TARDIS school of architecture, same tech as the temples).
##
## The exterior sinks a real foundation into the planet so nothing
## floats on curvy ground. On the wall: 3 POWER ports and 3 ITEM ports,
## each its own labeled box with its own hitbox -- wire or funnel into
## them outside and the twin port inside the house carries it through.
## A window on the outside shows the interior in miniature (live: the
## furniture, the humans, the player). A window on the inside shows the
## actual outside world (planets, creatures, the noodle god, all of it).
##
## Kinds: small · two_story · box · basement · factory · tower.
## Any machine works inside except drills (nothing to drill up there).
## Reactors and RTGs make the place RADIOACTIVE (cancer is a mechanic).
## A generator indoors fills the room with smoke. Read a book instead.

## The parts this is made of. Each one is a plain child node that holds
## its own state and reaches the rest through `house`.
var shell: HouseShell = Part.of(self, HouseShell.new(), "house")
var rooms: HouseRooms = Part.of(self, HouseRooms.new(), "house")
var harold: HaroldSecret = Part.of(self, HaroldSecret.new(), "house")
var windows: HouseWindows = Part.of(self, HouseWindows.new(), "house")


const KINDS := ["small", "two_story", "box", "basement", "factory", "tower", "moonbase", "station"]

## A wall port: a light-gray socket box, barely proud of the wall,
## little square panels on every face. NOT an extender -- a PORTAL:
## whatever lands in it (power or items) teleports to its twin in the
## exact home it belongs to.
class Port extends Machine:
	var twin = null
	var is_power := true
	var home_label := ""

	func _init() -> void:
		title = ""   # sockets don't introduce themselves
		box_color = Color("#c8cbd0")
		box_size = Vector3(0.52, 0.52, 0.24)
		buf_cap = 200.0
		shows_out = false

	func _ready() -> void:
		super._ready()
		# inset squares on all sides, like it was stamped, not built
		var sq := BoxMesh.new()
		sq.size = Vector3(0.24, 0.24, 0.035)
		var scol := Color("#8ecf9f") if is_power else Color("#e0a860")
		var pmat := Surfaces.portal(scol)
		for spec in [[sq, Vector3(0, 0.26, 0.11)], [sq, Vector3(0, 0.26, -0.11)]]:
			var mi0 := MeshInstance3D.new()
			mi0.mesh = spec[0]
			mi0.position = spec[1]
			mi0.material_override = pmat
			add_child(mi0)
		var sq2 := BoxMesh.new()
		sq2.size = Vector3(0.035, 0.24, 0.1)
		for sx0 in [0.25, -0.25]:
			var mi1 := MeshInstance3D.new()
			mi1.mesh = sq2
			mi1.position = Vector3(sx0, 0.26, 0)
			mi1.material_override = pmat
			add_child(mi1)
		var sq3 := BoxMesh.new()
		sq3.size = Vector3(0.24, 0.035, 0.1)
		var mi2 := MeshInstance3D.new()
		mi2.mesh = sq3
		mi2.position = Vector3(0, 0.51, 0)
		mi2.material_override = pmat
		add_child(mi2)

	func work(delta: float) -> void:
		if twin == null or not is_instance_valid(twin):
			return
		if is_power:
			# energy steps through the wall like it isn't there
			var t: float = minf(buf, 80.0 * delta)
			if t > 0.0 and twin.buf < twin.buf_cap:
				t = minf(t, twin.buf_cap - twin.buf)
				buf -= t
				twin.buf += t
		else:
			if str(in_slot["id"]) != "" and str(twin.out_slot["id"]) == "":
				twin.out_slot = in_slot.duplicate()
				in_slot = {"id": "", "n": 0}

	func accepts(id: String) -> bool:
		return not is_power

	## No machine screen, no slots UI: it's a SOCKET. Wire into it.
	func use() -> void:
		Sfx.play("click", -22.0)

	var num: int = 0

	func info_text() -> String:
		return "%s PORTAL %d\n→ %s" % ["POWER" if is_power else "ITEM", num, home_label]

const BASE := Vector3(60000, 24000, -60000)   # pocket-interior estate
const SLOT_SPACING := 800.0
var kind: String = "small"
var slot: int = -1              # which pocket lot this house owns
var human_home: bool = false    # town house: humans only, no dudes
var harolds: bool = false       # THE house: old, worn, and hiding something
var owner_uid: int = 0          # claiming human's id (human homes)
var owner_name: String = ""     # claiming human's NAME (for the sign)
var roommate_name: String = ""  # a friend who moved in. rent is emotional
var _iroot: Node3D              # interior nodes live under here
var _in_ports: Array = []       # interior port machines
var _out_ports: Array = []      # exterior port machines
var _win_out_mesh: MeshInstance3D    # exterior window pane
var _win_in_mesh: MeshInstance3D     # interior window pane
var _views: Array = []          # every window viewport (paused when unseen)
var _views_live = null          # last state applied to _views (null = never)
var _views_n := 0
var _mb_dome_out: MeshInstance3D = null   # moonbase: orange dome (exterior)
var _mb_dome_in: MeshInstance3D = null    # moonbase: dome ceiling (interior)
var _isurf: int = Surfaces.PLASTER   # this interior's wall surface
var _haz_t := 0.0
var _rad := false
var _smoke := false
var _smoke_node: GPUParticles3D
var _door_pos := Vector3.ZERO   # local door spot (exterior)
var _w := 5.0                   # exterior footprint (set at build)

## Where a polite visitor should WALK to: just outside the front door.
func door_spot() -> Vector3:
	return global_position - global_transform.basis.z * (_w * 0.5 + 1.3) \
		+ global_transform.basis.y * 0.6

var _tag: Label3D

## What this home is called, on the sign and on every portal.
func display_name() -> String:
	if harolds:
		return "Harold's house"
	if human_home:
		if owner_name == "":
			return "Nobody's house"
		if roommate_name != "":
			return "%s & %s's house" % [owner_name, roommate_name]
		return "%s's house" % owner_name
	return "%s #%d" % [kind.capitalize().replace("_", "-"), slot]

func refresh_tag() -> void:
	if _tag == null:
		return
	_tag.text = display_name() + ("" if human_home else "  [F]")

static var _next_slot := 0
var room_offset: Vector3 = Vector3.ZERO   # pocket-space shift after door-merges
var links: Array = []                     # slots of houses docked to this one

func base_center() -> Vector3:
	return BASE + Vector3(float(slot) * SLOT_SPACING, 0, 0)

func room_center() -> Vector3:
	return base_center() + room_offset

func interior_spawn() -> Vector3:
	return room_center() + Vector3(0, -room_size().y * 0.5 + 1.5, room_size().z * 0.5 - 3.0)

func room_size() -> Vector3:
	match kind:
		"two_story":
			return Vector3(14, 10, 14)
		"box":
			return Vector3(12, 12, 12)
		"basement":
			return Vector3(14, 5.5, 14)
		"station":
			return Vector3(26, 1.2, 26)   # the deck IS the whole thing
		"factory":
			return Vector3(26, 9, 26)
		"tower":
			return Vector3(16, 20, 16)
		"moonbase":
			return Vector3(26, 4.5, 10)   # hub + two wings, one sealed hull
		_:
			return Vector3(13, 5.5, 13)

func _ready() -> void:
	add_to_group("house")
	if slot == -1:
		slot = _next_slot   # -1 = unassigned; deep negatives are town lots
	_next_slot = maxi(_next_slot, slot + 1)
	if kind == "station":
		shell._build_station()
		return
	shell._build_exterior()
	rooms._build_interior()
	_build_ports()
	windows._build_windows()

# ------------------------------------------------------------- station

## 3 power + 3 item ports: each an Extender machine OUTSIDE, hard-wired
## to a twin INSIDE. Wire/funnel to the box on the wall; the house wall
## stops mattering. Each box has its own body, its own hitbox.
func _build_ports() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var c := room_center()
	var sz := room_size()
	for i in 6:
		var is_power := i < 3
		var outp := Port.new()
		outp.is_power = is_power
		outp.home_label = display_name()
		outp.set_meta("house_port", true)
		get_tree().current_scene.add_child(outp)
		# tidy: power 1-2-3 stacked on the LEFT wall, item 1-2-3 on the
		# RIGHT wall. no interleaving, no guessing.
		var side := -1.0 if is_power else 1.0
		var w := 5.0 if kind != "factory" else 8.0
		if kind == "tower":
			w = 4.0
		if kind == "box":
			w = 3.4
		if kind == "moonbase":
			w = 7.0
		outp.global_transform = global_transform
		if kind == "moonbase":
			# the big orange dome (r = w*0.62) swallowed the old wall
			# positions -- mount the trios on the FRONT of each little
			# metal dome instead, stacked and reachable
			outp.global_position = global_position \
				+ global_transform.basis.x * (side * w * 0.55) \
				+ global_transform.basis.z * (0.34 * w + 0.3) \
				+ global_transform.basis.y * (0.7 + float(i % 3) * 0.85)
			outp.rotate_object_local(Vector3.UP, PI)
		else:
			outp.global_position = global_position \
				+ global_transform.basis.x * (side * (w * 0.5 + 0.08)) \
				+ global_transform.basis.y * (0.7 + float(i % 3) * 0.85)
			outp.rotate_object_local(Vector3.UP, PI * 0.5 * side)
		_port_number(outp, i % 3 + 1)
		_out_ports.append(outp)
		var inp := Port.new()
		inp.is_power = is_power
		inp.home_label = display_name() + " (inside)"
		inp.set_meta("house_port", true)
		get_tree().current_scene.add_child(inp)
		# inside mirrors it: power trio left of the back wall, item trio
		# right, numbered to match their outside twins
		inp.global_position = c + Vector3(
			(-sz.x * 0.25 if is_power else sz.x * 0.25) \
				+ float(i % 3 - 1) * 1.2,
			-sz.y * 0.5 + 1.0, -sz.z * 0.5 + 0.6)   # ON the back wall
		_port_number(inp, i % 3 + 1)
		_in_ports.append(inp)
		# the pairing: outside pours into inside. no wires, no visuals,
		# no lines to the far side of the solar system
		outp.twin = inp

# ------------------------------------------------------------- windows

func use() -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	# human homes: you may VISIT (see the residents, judge the decor),
	# you just can't claim the place
	enter(p)

func enter(p: Node3D) -> void:
	Game.zone = "flat"
	Game.zone_g = 9.0
	p.global_position = interior_spawn()
	p.velocity = Vector3.ZERO
	Sfx.play("click", -12.0)

var exit_pad := Vector3.ZERO   # interior LEAVE HOUSE button position
var _found: MeshInstance3D = null   # foundation plug (shortened on decks)

## On a station deck the 6m foundation plug would hang out the platform's
## belly -- shrink it to just bite the 1.2m deck.
func _fit_foundation() -> void:
	if _found == null or not is_instance_valid(_found) or kind == "station":
		return
	for h in get_tree().get_nodes_in_group("house"):
		if h is House and h.kind == "station" and is_instance_valid(h):
			var lrel: Vector3 = h.global_transform.basis.inverse() \
				* (global_position - h.global_position)
			if absf(lrel.x) < 13.5 and absf(lrel.z) < 13.5 \
					and lrel.y > -0.5 and lrel.y < 5.0:
				_found.scale = Vector3(1, 0.25, 1)
				_found.position = Vector3(0, -0.72, 0)
				return

func exit_to_door(p: Node3D) -> void:
	Game.zone = ""
	p.global_position = global_position + global_transform.basis.y * 1.2 \
		- global_transform.basis.z * 2.0
	p.velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	_haz_t -= delta
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	var inside: bool = p.global_position.distance_to(room_center()) < room_size().length()
	var nearby: bool = p.global_position.distance_to(global_position) < 30.0
	if inside:
		# while you're in here, the world outside carries on around the
		# HOUSE, not around a point 60km away in a pocket dimension
		Game.player_proxy = global_position
		Game.has_proxy = true
	# the name over the roof: big, on top of everything, only nearby
	if _tag:
		_tag.visible = p.global_position.distance_to(global_position) < 45.0
	# window rendering only when someone can see the glass
	var live := inside or nearby
	if live != _views_live or _views.size() != _views_n:
		_views_live = live
		_views_n = _views.size()   # windows are built a frame late
		var w3: World3D = get_viewport().world_3d
		for v in _views:
			if is_instance_valid(v):
				# out of range the camera is parked, which frees its slot
				# in the real world (HouseWindows.parking)
				v.world_3d = w3 if live else HouseWindows.parked_world()
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live \
					else SubViewport.UPDATE_DISABLED
	if _haz_t <= 0.0:
		_haz_t = 2.0
		_scan_hazards()
	if inside:
		if _rad:
			Game.hurt(1.2, false, "radiation poisoning")   # cancer, the slow kind
			if randf() < 0.5:
				Sfx.play("click", -16.0)   # the geiger disagrees with your choices
		if _smoke:
			Game.hurt(0.6)   # generator smoke: lungs disagree too

## What did you PUT in there. Reactors and RTGs irradiate the room;
## a generator fills it with smoke.
func _scan_hazards() -> void:
	_rad = false
	_smoke = false
	var c := room_center()
	var r := room_size().length()
	for m in get_tree().get_nodes_in_group("machine"):
		if not (m is Node3D) or not is_instance_valid(m):
			continue
		if m.global_position.distance_to(c) > r:
			continue
		if m is EMachines.NuclearReactor or m is EMachines.RTG:
			_rad = true
		if m is EMachines.Generator:
			_smoke = true
	if _smoke and _smoke_node == null:
		_smoke_node = GPUParticles3D.new()
		_smoke_node.amount = 40
		_smoke_node.lifetime = 3.0
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 60.0
		pm.initial_velocity_min = 0.4
		pm.initial_velocity_max = 1.2
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.4
		pm.scale_max = 1.2
		pm.color = Color(0.25, 0.25, 0.28, 0.5)
		_smoke_node.process_material = pm
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.material = Destructible.make_material(Color(0.2, 0.2, 0.22), 0.0)
		_smoke_node.draw_pass_1 = mesh
		_iroot.add_child(_smoke_node)
		_smoke_node.global_position = c
	if _smoke_node:
		_smoke_node.emitting = _smoke

## Stamp a number on a port so outside 3 is obviously inside 3.
func _port_number(prt: Node3D, n: int) -> void:
	prt.num = n
	var lbl := Label3D.new()
	lbl.text = str(n)
	lbl.font_size = 30
	lbl.pixel_size = 0.006
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 0.72, 0)
	lbl.modulate = Color("#e8f0e8")
	lbl.outline_size = 6
	prt.add_child(lbl)

## A claiming human decorates to taste. The furniture is real: their
## guests will sit on it, and you can watch through the window.
func furnish_for(pers: Dictionary) -> void:
	var picks: Array = ["carpet"]
	if float(pers.get("dreamy", 25.0)) > 50.0:
		picks.append("bed")
	if float(pers.get("goofy", 25.0)) > 50.0:
		picks.append("sofa")
	if float(pers.get("grumpy", 25.0)) > 50.0:
		picks.append("chair")
	picks.append(Furniture.KINDS[randi() % Furniture.KINDS.size()])
	var c := room_center()
	var sz := room_size()
	for i in picks.size():
		var f := Furniture.new()
		f.kind = str(picks[i])
		get_tree().current_scene.add_child(f)
		f.global_position = c + Vector3(
			randf_range(-sz.x * 0.3, sz.x * 0.3),
			-sz.y * 0.5 + 0.55,
			randf_range(-sz.z * 0.3, sz.z * 0.3))

# ------------------------------------------------- door-merge machinery

## Every unlinked doorframe standing inside this house's rooms.
## The house whose room contains a pocket-space point (or null).
static func house_at(p: Vector3) -> House:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	for h in tree.get_nodes_in_group("house"):
		if h is House and is_instance_valid(h):
			var sz: Vector3 = h.room_size()
			var rel: Vector3 = p - h.room_center()
			# a "room" includes everything the kind actually builds: the
			# basement's cellar hangs a full room-height BELOW the bounds
			var ylo: float = -sz.y * (2.4 if h.kind == "basement" else 1.2)
			if absf(rel.x) < sz.x * 0.75 and absf(rel.z) < sz.z * 0.75 \
					and rel.y > ylo and rel.y < sz.y * 1.2:
				return h
	return null

## Every frame in this room, linked or not (wall-occupancy checks).
func all_frames() -> Array:
	var out: Array = []
	var c := room_center()
	var r := room_size().length()
	for f in get_tree().get_nodes_in_group("doorframe"):
		if f is Furniture and is_instance_valid(f) \
				and f.global_position.distance_to(c) < r:
			out.append(f)
	return out

func my_frames() -> Array:
	var out: Array = []
	var c := room_center()
	var r := room_size().length()
	for f in get_tree().get_nodes_in_group("doorframe"):
		if f is Furniture and is_instance_valid(f) \
				and not bool(f.get_meta("linked", false)) \
				and f.global_position.distance_to(c) < r:
			out.append(f)
	return out

## Move this house's ENTIRE interior world (rooms, ports, furniture,
## machines, humans, players) by a pocket-space delta.
func shift_rooms(delta: Vector3) -> void:
	var c := room_center()
	var r := room_size().length() + 6.0
	room_offset += delta
	if _iroot and is_instance_valid(_iroot):
		for ch in _iroot.get_children():
			if ch is Node3D:
				ch.global_position += delta
	for prt in _in_ports:
		if is_instance_valid(prt):
			prt.global_position += delta
	for grp in ["machine", "chest", "bench", "itemdrop", "earth_human",
			"doorframe", "seat", "player"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and is_instance_valid(n) \
					and n.global_position.distance_to(c) < r \
					and not (_iroot and n.get_parent() == _iroot):
				n.global_position += delta

## Move a whole complex RIGIDLY: rotate about pivot, then translate --
## touching every node EXACTLY once. Per-house moves double-shifted
## anything sitting in two houses' scan radii (linked frames, hallway
## furniture) and tore docked pairs apart on the second dock.
static func move_complex(houses: Array, pivot: Vector3, ang: float, delta: Vector3) -> void:
	var rot := Basis(Vector3.UP, ang)
	var seen := {}
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for h in houses:
		if h._iroot and is_instance_valid(h._iroot):
			for ch in h._iroot.get_children():
				if ch is Node3D:
					seen[ch.get_instance_id()] = ch
		for prt in h._in_ports:
			if is_instance_valid(prt):
				seen[prt.get_instance_id()] = prt
		var c: Vector3 = h.room_center()
		var r: float = h.room_size().length() + 6.0
		for grp in ["machine", "chest", "bench", "itemdrop", "earth_human",
				"doorframe", "player"]:
			for n in tree.get_nodes_in_group(grp):
				if n is Node3D and is_instance_valid(n) \
						and n.global_position.distance_to(c) < r \
						and not (h._iroot and n.get_parent() == h._iroot):
					seen[n.get_instance_id()] = n
	for id2 in seen:
		var n2: Node3D = seen[id2]
		n2.global_position = pivot + rot * (n2.global_position - pivot) + delta
		n2.global_transform.basis = rot * n2.global_transform.basis
	for h in houses:
		var c2: Vector3 = h.room_center()
		h.room_offset += (pivot + rot * (c2 - pivot) + delta) - c2

## Rotate this house's ENTIRE interior world (rooms, ports, furniture,
## machines, humans, players) about a pocket-space pivot. Used by the
## door dock to turn a complex so its frame FACES the other one.
func rotate_rooms(pivot: Vector3, ang: float) -> void:
	var rot := Basis(Vector3.UP, ang)
	var c := room_center()
	var r := room_size().length() + 6.0
	if _iroot and is_instance_valid(_iroot):
		for ch in _iroot.get_children():
			if ch is Node3D:
				ch.global_position = pivot + rot * (ch.global_position - pivot)
				ch.global_transform.basis = rot * ch.global_transform.basis
	for prt in _in_ports:
		if is_instance_valid(prt):
			prt.global_position = pivot + rot * (prt.global_position - pivot)
			prt.global_transform.basis = rot * prt.global_transform.basis
	for grp in ["machine", "chest", "bench", "itemdrop", "earth_human",
			"doorframe", "player"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and is_instance_valid(n) \
					and n.global_position.distance_to(c) < r \
					and not (_iroot and n.get_parent() == _iroot):
				n.global_position = pivot + rot * (n.global_position - pivot)
				n.global_transform.basis = rot * n.global_transform.basis
	var newc := pivot + rot * (c - pivot)
	room_offset += newc - c

## The whole docked complex this house belongs to (BFS over links).
func complex() -> Array:
	var seen := {slot: self}
	var queue := [self]
	while not queue.is_empty():
		var h = queue.pop_back()
		for other in get_tree().get_nodes_in_group("house"):
			if other is House and is_instance_valid(other) \
					and not seen.has(other.slot) and other.slot in h.links:
				seen[other.slot] = other
				queue.append(other)
	return seen.values()

## Would the moved cluster collide with any house OUTSIDE the moving set?
func _area_free(delta: Vector3, moving: Array) -> bool:
	for h in moving:
		var c: Vector3 = h.room_center() + delta
		var r: float = maxf(h.room_size().x, h.room_size().z) * 0.5 + 0.2
		for other in get_tree().get_nodes_in_group("house"):
			if other is House and is_instance_valid(other) and not moving.has(other):
				var orr: float = maxf(other.room_size().x, other.room_size().z) * 0.5 + 0.2
				# docked neighbours are SUPPOSED to touch: skip linked pairs
				if other.slot in h.links:
					continue
				if c.distance_to(other.room_center()) < r + orr:
					return false
	return true

## Cut a doorway through the wall nearest the frame: the wall body is
## replaced by three segments leaving a walkable gap.
func cut_doorway(frame: Node3D) -> void:
	var best: StaticBody3D = null
	var bd := 4.5
	if _iroot == null or not is_instance_valid(_iroot):
		return
	for ch in _iroot.get_children():
		if ch is StaticBody3D and ch.get_child_count() >= 2:
			# walls only (tall boxes), ranked by how close the frame
			# stands to the wall's PLANE, not its center
			var cc2: CollisionShape3D = null
			for k in ch.get_children():
				if k is CollisionShape3D:
					cc2 = k
			if cc2 == null or not (cc2.shape is BoxShape3D):
				continue
			var bsz: Vector3 = cc2.shape.size
			if bsz.y < 2.0 or (bsz.x < 2.0 and bsz.z < 2.0):
				continue
			# LOCAL space: rotated houses' walls carry rotated bases,
			# world-axis math found (and rebuilt) the wrong planes
			var rel_l: Vector3 = ch.global_transform.basis.inverse() \
				* (frame.global_position - ch.global_position)
			var plane_d: float = absf(rel_l.z) if bsz.x > bsz.z else absf(rel_l.x)
			if plane_d < bd and absf(rel_l.y) < bsz.y:
				bd = plane_d
				best = ch
	if best == null:
		return
	var col: CollisionShape3D = null
	for cc in best.get_children():
		if cc is CollisionShape3D:
			col = cc
	if col == null or not (col.shape is BoxShape3D):
		return
	var wsz: Vector3 = col.shape.size
	var wpos := best.global_position
	var wb: Basis = best.global_transform.basis
	var mat: Material = null
	for mm in best.get_children():
		if mm is MeshInstance3D:
			mat = mm.material_override
	best.queue_free()
	# everything below happens in the WALL'S OWN frame, then transforms
	# out -- rotated walls rebuild rotated, gap where the frame stands
	var frel: Vector3 = wb.inverse() * (frame.global_position - wpos)
	var along_x := wsz.x > wsz.z
	var gapw := 2.0
	var gaph := 2.7
	var fl: float = frel.x if along_x else frel.z
	var span: float = wsz.x if along_x else wsz.z
	var lw: float = span * 0.5 + fl - gapw * 0.5
	var rw: float = span * 0.5 - fl - gapw * 0.5
	var hdr_y: float = -wsz.y * 0.5 + gaph + (wsz.y - gaph) * 0.5
	for seg in [
		[lw, (-span * 0.5 + lw * 0.5), wsz.y, 0.0],
		[rw, (span * 0.5 - rw * 0.5), wsz.y, 0.0],
		[gapw, fl, wsz.y - gaph, hdr_y],
	]:
		if seg[0] < 0.15 or seg[2] < 0.15:
			continue
		var b2 := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var m2 := BoxMesh.new()
		m2.size = Vector3(seg[0], seg[2], wsz.z) if along_x \
			else Vector3(wsz.x, seg[2], seg[0])
		mi.mesh = m2
		mi.material_override = mat
		b2.add_child(mi)
		var c2 := CollisionShape3D.new()
		var bs2 := BoxShape3D.new()
		bs2.size = m2.size
		c2.shape = bs2
		b2.add_child(c2)
		_iroot.add_child(b2)
		var lofs := Vector3(float(seg[1]), float(seg[3]), 0.0) if along_x \
			else Vector3(0.0, float(seg[3]), float(seg[1]))
		b2.global_transform = Transform3D(wb, wpos + wb * lofs)

## The little hallway between two cut walls, plus the outside tunnel.
	# trim (baseboards, crown, seams) never had collision, but a bar
	# drawn ACROSS the opening still reads as a blocked door -- clear any
	# decorative mesh crossing the doorway column
	var f_along: Vector3 = frame.global_transform.basis.x
	var f_out: Vector3 = -frame.global_transform.basis.z
	for ch2 in _iroot.get_children():
		if ch2 is MeshInstance3D and ch2.mesh is BoxMesh \
				and ch2.get_child_count() == 0:
			var rel2: Vector3 = ch2.global_position - frame.global_position
			var perp: float = absf(rel2.dot(f_out))
			var along: float = absf(rel2.dot(f_along))
			var bsz2: Vector3 = (ch2.mesh as BoxMesh).size
			var bhalf: float = maxf(bsz2.x, bsz2.z) * 0.5
			if perp < 0.8 and along < bhalf + 1.1 \
					and rel2.y > -0.5 and rel2.y < 3.2:
				# SPLIT like the wall: two shorter pieces flank the
				# opening (a piece under 0.15m isn't worth drawing)
				var axis_is_x: bool = bsz2.x >= bsz2.z
				var center_along: float = rel2.dot(f_along)
				var lo: float = center_along - bhalf
				var hi: float = center_along + bhalf
				for seg2 in [[lo, -1.1], [1.1, hi]]:
					var a0: float = float(seg2[0])
					var a1: float = float(seg2[1])
					if a1 - a0 < 0.15:
						continue
					var piece := MeshInstance3D.new()
					var pbm2 := BoxMesh.new()
					pbm2.size = Vector3(a1 - a0, bsz2.y, bsz2.z) if axis_is_x \
						else Vector3(bsz2.x, bsz2.y, a1 - a0)
					piece.mesh = pbm2
					piece.material_override = ch2.material_override
					_iroot.add_child(piece)
					piece.global_position = frame.global_position \
						+ f_along * ((a0 + a1) * 0.5) \
						+ f_out * rel2.dot(f_out) + Vector3(0, rel2.y, 0)
				ch2.queue_free()

func build_link_visuals(other, fa_n: Node3D = null, fb_n: Node3D = null) -> void:
	var fa_p := Vector3.ZERO
	var fb_p := Vector3.ZERO
	if fa_n != null and fb_n != null:
		# the docked pair is KNOWN -- use it. (the old nearest-pair search
		# could match a frame with ITSELF once the rooms sat adjacent,
		# and the hallway silently never built: door to the void)
		fa_p = fa_n.global_position
		fb_p = fb_n.global_position
	else:
		var bd := 1e9
		for fa in get_tree().get_nodes_in_group("doorframe"):
			if not (fa is Node3D) \
					or fa.global_position.distance_to(room_center()) > room_size().length():
				continue
			for fb in get_tree().get_nodes_in_group("doorframe"):
				if fb == fa or not (fb is Node3D) \
						or fb.global_position.distance_to(other.room_center()) > other.room_size().length():
					continue
				# each frame must BELONG to its own house's side
				if fa.global_position.distance_to(other.room_center()) \
						< fa.global_position.distance_to(room_center()):
					continue
				if fb.global_position.distance_to(room_center()) \
						< fb.global_position.distance_to(other.room_center()):
					continue
				var d: float = fa.global_position.distance_to(fb.global_position)
				if d < bd:
					bd = d
					fa_p = fa.global_position
					fb_p = fb.global_position
		if bd > 16.0:
			return
	var mid := (fa_p + fb_p) * 0.5 + Vector3(0, 1.35, 0)
	var dirv := (fb_p - fa_p)
	dirv.y = 0.0
	# SEAMLESS: bite JUST through each wall (~0.4 per side) -- the old
	# +2.8 ran the tube a meter into both rooms, walling off any ports
	# that lived near the doorway
	var L := dirv.length() + 0.8
	if dirv.length() < 0.1:
		return
	dirv = dirv.normalized()
	var xr := dirv.cross(Vector3.UP).normalized()
	var gray := Surfaces.metal(Color("#8a9098"))
	# side walls are SPLIT around a real opening at the center of each
	# side -- the porthole is a hole in the wall, not a pane buried
	# inside a solid box (which is why nobody ever saw them)
	var hh9 := 0.48
	var specs9: Array = [
		[Vector3(2.6, 0.3, L), Vector3(0, -1.3, 0)],
		[Vector3(2.6, 0.3, L), Vector3(0, 1.55, 0)],
	]
	for sx9 in [-1.3, 1.3]:
		specs9.append([Vector3(0.3, 1.55 - hh9, L), Vector3(sx9, hh9 + (1.55 - hh9) * 0.5, 0)])
		specs9.append([Vector3(0.3, 1.55 - hh9, L), Vector3(sx9, -hh9 - (1.55 - hh9) * 0.5, 0)])
		var segl := L * 0.5 - hh9
		if segl > 0.05:
			specs9.append([Vector3(0.3, hh9 * 2.0, segl), Vector3(sx9, 0.0, hh9 + segl * 0.5)])
			specs9.append([Vector3(0.3, hh9 * 2.0, segl), Vector3(sx9, 0.0, -hh9 - segl * 0.5)])
	for spec in specs9:
		var b3 := StaticBody3D.new()
		var mi3 := MeshInstance3D.new()
		var m3 := BoxMesh.new()
		m3.size = spec[0]
		mi3.mesh = m3
		mi3.material_override = gray
		b3.add_child(mi3)
		var c3 := CollisionShape3D.new()
		var bs3 := BoxShape3D.new()
		bs3.size = spec[0]
		c3.shape = bs3
		b3.add_child(c3)
		_iroot.add_child(b3)
		b3.global_transform = Transform3D(
			Basis(xr, Vector3.UP, dirv).orthonormalized(), mid) \
			* Transform3D(Basis(), spec[1])
	# the outside: a skewed connector between the two shells, with a
	# glowing seam and a label saying WHO is docked to WHOM
	if is_instance_valid(other):
		var a_out := global_position + global_transform.basis.y * 1.4
		var b_out: Vector3 = other.global_position + other.global_transform.basis.y * 1.4
		var seg2 := b_out - a_out
		if seg2.length() > 0.5:
			var tube := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(1.4, 1.4, maxf(seg2.length() - 1.0, 1.2))
			tube.mesh = tm
			tube.material_override = Surfaces.metal(Color("#9aa0a8"))
			tube.add_to_group("house_link_tube")
			tube.set_meta("link_slots", [slot, other.slot])
			get_tree().current_scene.add_child(tube)
			tube.global_position = (a_out + b_out) * 0.5
			var upm: Vector3 = (global_transform.basis.y + other.global_transform.basis.y).normalized()
			if absf(seg2.normalized().dot(upm)) > 0.95:
				upm = global_transform.basis.x
			tube.look_at(tube.global_position + seg2.normalized(), upm)
			var seam := MeshInstance3D.new()
			var sm3 := BoxMesh.new()
			sm3.size = Vector3(1.5, 0.16, tm.size.z + 0.1)
			seam.mesh = sm3
			seam.material_override = Surfaces.portal(Color("#7bffb0"))
			tube.add_child(seam)
			seam.position = Vector3(0, 0.72, 0)
			var linklbl := Label3D.new()
			linklbl.text = "%s  ⇄  %s" % [display_name(), other.display_name()]
			linklbl.font_size = 20
			linklbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			linklbl.no_depth_test = true
			linklbl.outline_size = 6
			linklbl.modulate = Color(0.6, 1.0, 0.75, 0.9)
			tube.add_child(linklbl)
			linklbl.position = Vector3(0, 1.6, 0)
	# PORTHOLES: one round window per hallway side, dead CENTER, glass
	# flush in the wall. The pane renders the actual outside from the
	# matching spot on the exterior connector's skin -- the corridor
	# window and the exterior window are the same hole in the world.
	var seg_dir := dirv
	var ext_lat := Vector3.ZERO
	var ext_mid := Vector3.ZERO
	if is_instance_valid(other):
		var a_o := global_position + global_transform.basis.y * 1.4
		var b_o: Vector3 = other.global_position + other.global_transform.basis.y * 1.4
		var sg := (b_o - a_o)
		if sg.length() > 0.5:
			ext_mid = (a_o + b_o) * 0.5
			ext_lat = sg.normalized().cross(global_transform.basis.y)
			if ext_lat.length() > 0.01:
				ext_lat = ext_lat.normalized()
	for pspec in [-1.0, 1.0]:
		var pside: float = float(pspec)
		var ppos: Vector3 = mid + xr * (1.28 * pside)
		var pbasis := Basis(seg_dir, xr * pside,
			seg_dir.cross(xr * pside)).orthonormalized()
		var rim := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = 0.3
		rt.outer_radius = 0.42
		rim.mesh = rt
		rim.material_override = Surfaces.metal(Color("#6a7078"))
		_iroot.add_child(rim)
		# rim frames the cut opening from inside the corridor
		rim.global_transform = Transform3D(pbasis, mid + xr * (1.14 * pside))
		var pv := windows._mk_view(Vector2i(180, 180))
		var pcam: Camera3D = pv[1]
		if ext_lat != Vector3.ZERO:
			pcam.global_position = ext_mid + ext_lat * (pside * 0.9)
			pcam.look_at(pcam.global_position + ext_lat * pside,
				global_transform.basis.y)
		var glass2 := MeshInstance3D.new()
		var gcm := CylinderMesh.new()
		gcm.top_radius = 0.31
		gcm.bottom_radius = 0.31
		gcm.height = 0.05
		glass2.mesh = gcm
		var gm2 := StandardMaterial3D.new()
		gm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm2.albedo_texture = (pv[0] as SubViewport).get_texture()
		glass2.material_override = gm2
		_iroot.add_child(glass2)
		glass2.global_transform = Transform3D(pbasis, ppos)
		# the exterior half: same porthole, FLAT on the tube's side wall,
		# centered, axis pointing straight out
		if ext_lat != Vector3.ZERO:
			var opb := Basis(seg_dir, ext_lat * pside,
				seg_dir.cross(ext_lat * pside)).orthonormalized()
			var orim := MeshInstance3D.new()
			orim.mesh = rt
			orim.material_override = Surfaces.metal(Color("#565c64"))
			get_tree().current_scene.add_child(orim)
			orim.add_to_group("house_link_tube")
			orim.set_meta("link_slots", [slot, other.slot])
			orim.global_transform = Transform3D(opb, ext_mid + ext_lat * (pside * 0.72))
			var oglass := MeshInstance3D.new()
			oglass.mesh = gcm
			oglass.material_override = Surfaces.portal(Color("#2a4a66"))
			orim.add_child(oglass)

## Rebuild a SAVED connection without moving anything: rejoining kept
## the link data, but walls are rebuilt fresh every session and nothing
## was re-cutting the doorways or hallways. This does.
func relink(other) -> void:
	if other == null or not is_instance_valid(other):
		return
	var bd := 1e9
	var fa_n: Node3D = null
	var fb_n: Node3D = null
	for fa in get_tree().get_nodes_in_group("doorframe"):
		if not (fa is Node3D) \
				or fa.global_position.distance_to(room_center()) > room_size().length():
			continue
		for fb in get_tree().get_nodes_in_group("doorframe"):
			if fb == fa or not (fb is Node3D) \
					or fb.global_position.distance_to(other.room_center()) > other.room_size().length():
				continue
			var d: float = fa.global_position.distance_to(fb.global_position)
			if d < bd:
				bd = d
				fa_n = fa
				fb_n = fb
	if fa_n == null or fb_n == null:
		return
	fa_n.set_meta("linked", true)
	fb_n.set_meta("linked", true)
	cut_doorway(fa_n)
	other.cut_doorway(fb_n)
	build_link_visuals(other, fa_n, fb_n)

## Would docking `other` through these two frames work? Returns
## {ok, reason, delta, moving} -- the door tool asks BEFORE cutting.
func dock_check(fa: Node3D, other, fb: Node3D) -> Dictionary:
	if other == self or other == null or not is_instance_valid(other):
		return {"ok": false, "reason": "same house", "delta": Vector3.ZERO}
	if other.slot in links:
		return {"ok": false, "reason": "already connected", "delta": Vector3.ZERO}
	# doors are ARCHITECTURE, not teleportation: the actual buildings
	# must stand near each other outside
	if global_position.distance_to(other.global_position) > 60.0:
		return {"ok": false,
			"reason": "houses too far apart outside (60m max) -- not a fast-travel network",
			"delta": Vector3.ZERO}
	var fwd_a: Vector3 = -fa.global_transform.basis.z
	fwd_a.y = 0.0
	if fwd_a.length() < 0.1:
		fwd_a = Vector3.FORWARD
	fwd_a = fwd_a.normalized()
	# ROTATION: B's whole complex turns about its frame until that frame
	# faces ours dead-on -- mismatched door directions dock cleanly now
	var fb_out: Vector3 = -fb.global_transform.basis.z
	fb_out.y = 0.0
	var ang := 0.0
	if fb_out.length() > 0.1:
		fb_out = fb_out.normalized()
		var want := -fwd_a
		ang = atan2(want.x, want.z) - atan2(fb_out.x, fb_out.z)
	var target_fb := fa.global_position + fwd_a * 7.5   # a real 6m hallway
	var delta := target_fb - fb.global_position
	delta.y = fa.global_position.y - fb.global_position.y
	var moving: Array = other.complex()
	if moving.has(self):
		return {"ok": false, "reason": "same complex -- that fold is non-euclidean",
			"delta": Vector3.ZERO}
	if not _rot_area_free(moving, fb.global_position, ang, delta):
		return {"ok": false, "reason": "rooms would collide", "delta": delta}
	return {"ok": true, "reason": "", "delta": delta, "moving": moving,
		"ang": ang, "pivot": fb.global_position}

## Area check with B's complex rotated about the pivot, then shifted.
func _rot_area_free(moving: Array, pivot: Vector3, ang: float, delta: Vector3) -> bool:
	var rot := Basis(Vector3.UP, ang)
	for h in moving:
		var c: Vector3 = pivot + rot * (h.room_center() - pivot) + delta
		var r: float = maxf(h.room_size().x, h.room_size().z) * 0.5 + 0.2
		for oth in get_tree().get_nodes_in_group("house"):
			if oth is House and is_instance_valid(oth) and not moving.has(oth):
				if oth.slot in h.links:
					continue
				var orr: float = maxf(oth.room_size().x, oth.room_size().z) * 0.5 + 0.2
				if c.distance_to(oth.room_center()) < r + orr:
					return false
	return true

## THE MERGE, via two specific frames (the door tool's chosen pair).
func connect_frames(fa: Node3D, other, fb: Node3D) -> bool:
	var ck := dock_check(fa, other, fb)
	if not bool(ck["ok"]):
		return false
	House.move_complex(ck["moving"], ck.get("pivot", fb.global_position),
		float(ck.get("ang", 0.0)), ck["delta"])
	links.append(other.slot)
	other.links.append(slot)
	fa.set_meta("linked", true)
	fb.set_meta("linked", true)
	for nm in ["shimmer", "clickpane"]:
		var sh = fa.get_node_or_null(nm)
		if sh:
			sh.queue_free()
		var sh2 = fb.get_node_or_null(nm)
		if sh2:
			sh2.queue_free()
	cut_doorway(fa)
	other.cut_doorway(fb)
	build_link_visuals(other, fa, fb)
	Sfx.play("learn", -6.0)
	return true

## Legacy path (tests, nearest-frame docking): first free frame each.
func connect_house(other) -> bool:
	if other == null or not is_instance_valid(other):
		return false
	var mine := my_frames()
	var theirs: Array = other.my_frames()
	if mine.is_empty() or theirs.is_empty():
		return false
	return connect_frames(mine[0], other, theirs[0])

func _exit_tree() -> void:
	# demolition severs every docking link so neighbours don't keep a
	# phantom slot in their graph (a dead complex should split cleanly):
	# their doorway gets walled back up, their frame comes down, and the
	# exterior connector tube goes with us
	for other in get_tree().get_nodes_in_group("house"):
		if other is House and other != self and is_instance_valid(other):
			if slot in other.links:
				for fr in get_tree().get_nodes_in_group("doorframe"):
					if fr is Node3D and is_instance_valid(fr) \
							and bool(fr.get_meta("linked", false)) \
							and fr.global_position.distance_to(other.room_center()) \
								< other.room_size().length() \
							and fr.global_position.distance_to(room_center()) < 40.0:
						var plug := StaticBody3D.new()
						var pm := MeshInstance3D.new()
						var pbm := BoxMesh.new()
						pbm.size = Vector3(2.4, 3.2, 0.5)
						pm.mesh = pbm
						pm.material_override = Surfaces.plaster(Color("#b8b0a0"))
						plug.add_child(pm)
						var pc2 := CollisionShape3D.new()
						var ps2 := BoxShape3D.new()
						ps2.size = Vector3(2.4, 3.2, 0.5)
						pc2.shape = ps2
						plug.add_child(pc2)
						if other._iroot and is_instance_valid(other._iroot):
							other._iroot.add_child(plug)
							plug.global_transform = Transform3D(
								fr.global_transform.basis,
								fr.global_position + Vector3(0, 1.5, 0) \
								- fr.global_transform.basis.z * 0.4)
						fr.queue_free()
			other.links.erase(slot)
	for tb in get_tree().get_nodes_in_group("house_link_tube"):
		if is_instance_valid(tb) and slot in tb.get_meta("link_slots", []):
			tb.queue_free()
	if _iroot and is_instance_valid(_iroot):
		_iroot.queue_free()
	for prt in _out_ports + _in_ports:
		if is_instance_valid(prt):
			prt.queue_free()
