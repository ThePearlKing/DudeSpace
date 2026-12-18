class_name PlayerBuilder
extends Part
## Placing, aligning, joining and demolishing: the ghost preview and the build tools.

var player: Player

var _ghost_cat := ""        # "house" | "furn"

# machine/TV/camera ids that place through the ghost. Holding one in
# hand = the preview is ALREADY up; RMB plants it, LMB tucks it away
# until you switch slots.
const AUTO_GHOST_IDS: Array[String] = ["chest", "furnace", "coinifier",
	"autominer", "autominer2", "autominer3", "crusher",
	"alloyfurn", "alloyfurn2", "alloyfurn3",
	"benchlab", "chemlab", "chemlab2", "chemlab3", "electrolyser", "electrolyser2",
	"separator", "separator2", "cryoplant", "cryoplant2", "ultimabatt",
	"voidsiphon", "growthvat", "arcade", "discmaker",
	"spawnbeacon", "generator", "coaldrill", "bioreactor",
	"rtg", "creativegen", "prisreactor", "nreactor", "capacitor",
	"efurnace", "eseller", "netanalyser", "tv", "tvbig", "camtv", "modsynth", "modsynth2", "modsynth3",
	"atm", "ecomputer", "scomputer", "ultracap", "elight", "lightbox", "switch",
	"teleporter", "extender", "bench", "nterm", "radio"]

var _ghost_dock = null            # station preview's dock tf -- placement USES IT
var _hwreck_hl: MeshInstance3D = null   # red preview box over the doomed target
var _hwreck_target = null

## The Door tool: OUTSIDE, pick house A (with a free frame), then
## house B. They dock into one build, hallway and all.
## DOOR TOOL v2: works like the wiring tool. Arm it, then LEFT-CLICK a
## door frame, then click a second frame -- a hologram over the first
## frame previews the merged layout (green = docks, red = why not).
func _door_tool() -> void:
	player._door_mode = true
	player._wreck_mode = false
	if player._door_frame != null and not is_instance_valid(player._door_frame):
		player._door_frame = null
	Sfx.play("click", -12.0)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.flash("frame A still armed — click frame B" if player._door_frame != null \
			else "DOOR TOOL — click the first door frame (Esc puts it away)")

## The station platform you're aiming at, if any (12m reach).
func _deck_under_crosshair() -> House:
	var space := player.get_world_3d().direct_space_state
	var from := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from,
		from - player._camera.global_transform.basis.z * 12.0)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n is House and n.kind == "station":
				player._deck_hit = hit.position
				return n
			n = n.get_parent()
	return null

func _frame_under_crosshair() -> Node3D:
	var space := player.get_world_3d().direct_space_state
	var from := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from,
		from - player._camera.global_transform.basis.z * 9.0)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n.is_in_group("doorframe"):
				return n
			n = n.get_parent()
	return null

func _door_click() -> void:
	player._cooldown = 0.3   # the same click must not also punch
	var hud = get_tree().get_first_node_in_group("hud")
	var fr := _frame_under_crosshair()
	if fr == null:
		Sfx.play("denied", -18.0)
		return
	if bool(fr.get_meta("linked", false)):
		Sfx.play("denied")
		if hud:
			hud.flash("that frame already has a door")
		return
	if player._door_frame == null or not is_instance_valid(player._door_frame):
		player._door_frame = fr
		Sfx.play("click", -10.0)
		var ha = House.house_at(fr.global_position)
		if ha != null:
			_door_holo(fr, [[ha, Color("#7be8ff")]], Vector3.ZERO, 2.5)
		if hud:
			hud.flash("frame A armed — click frame B")
		return
	if fr == player._door_frame:
		Sfx.play("click", -18.0)
		return
	var ha2 = House.house_at(player._door_frame.global_position)
	var hb = House.house_at(fr.global_position)
	if ha2 == null or hb == null:
		Sfx.play("denied")
		if hud:
			hud.flash("DOOR: %s frame isn't inside a room" % \
				("first" if ha2 == null else "second"))
		return
	var ck: Dictionary = ha2.dock_check(player._door_frame, hb, fr)
	if not bool(ck["ok"]):
		Sfx.play("denied")
		if hud:
			hud.flash("DOOR: " + str(ck["reason"]))
		_door_holo(player._door_frame, [[ha2, Color("#7be8ff")], [hb, Color("#ff5964")]],
			ck["delta"], 2.5)
		return
	# valid: flash the merged layout GREEN, then dock for real
	_door_holo(player._door_frame, [[ha2, Color("#7be8ff")], [hb, Color("#4dff9a")]],
		ck["delta"], 1.4)
	ha2.connect_frames(player._door_frame, hb, fr)
	player._door_frame = null
	player._door_mode = false
	if hud:
		hud.flash("DOORWAY CUT — houses merged")

func _furn_under_crosshair() -> Furniture:
	var space := player.get_world_3d().direct_space_state
	var from := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from,
		from - player._camera.global_transform.basis.z * 9.0)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n is Furniture:
				return n
			n = n.get_parent()
	return null

## What the DELETE tool would eat: any house or ANY machine (chests,
## electric, radio -- everything that extends Machine).
func _delete_target_under_crosshair() -> Node3D:
	var space := player.get_world_3d().direct_space_state
	var from := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from,
		from - player._camera.global_transform.basis.z * 60.0)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n is House or n is Machine:
				return n
			n = n.get_parent()
	return null

func _delete_size(t: Node3D) -> Vector3:
	if t is House:
		match t.kind:
			"station": return Vector3(26.4, 1.7, 26.4)
			"moonbase": return Vector3(16.0, 6.0, 12.0)
			"two_story": return Vector3(5.8, 6.6, 5.8)
			"factory": return Vector3(8.6, 5.0, 8.6)
			"tower": return Vector3(4.6, 18.4, 4.6)
			"box": return Vector3(4.0, 3.4, 4.0)
			_: return Vector3(5.8, 3.9, 5.8)
	if t is Machine:
		return t.box_size + Vector3(0.4, 1.2, 0.4)   # stacks poke above the box
	return Vector3(1.6, 1.6, 1.6)

func _delete_center(t: Node3D) -> Vector3:
	if t is House and t.kind == "station":
		return t.global_position
	var sz := _delete_size(t)
	return t.global_position + t.global_transform.basis.y * (sz.y * 0.45)

## Red hologram over whatever the DELETE tool is aimed at, so a
## misclick is impossible: you always see what dies before it does.
func _update_hwreck_preview() -> void:
	var t: Node3D = _delete_target_under_crosshair() if player._hwreck_mode else null
	if t != null and not is_instance_valid(t):
		t = null
	# freed objects compare equal to null in GDScript, so ANY null-based
	# staleness check silently never fires. The only honest question is
	# is_instance_valid -- if a box exists but its target doesn't, the
	# box goes NOW.
	if _hwreck_hl != null and not is_instance_valid(_hwreck_target):
		if is_instance_valid(_hwreck_hl):
			_hwreck_hl.queue_free()
		_hwreck_hl = null
		_hwreck_target = null
	if t != _hwreck_target:
		_hwreck_target = t
		if _hwreck_hl and is_instance_valid(_hwreck_hl):
			_hwreck_hl.queue_free()
		_hwreck_hl = null
		if t != null:
			_hwreck_hl = MeshInstance3D.new()
			var bm3 := BoxMesh.new()
			bm3.size = _delete_size(t)
			_hwreck_hl.mesh = bm3
			var m3 := StandardMaterial3D.new()
			m3.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m3.cull_mode = BaseMaterial3D.CULL_DISABLED
			m3.albedo_color = Color(1.0, 0.14, 0.1, 0.26)
			_hwreck_hl.material_override = m3
			get_tree().current_scene.add_child(_hwreck_hl)
	if _hwreck_hl != null and t != null:
		_hwreck_hl.global_transform = Transform3D(
			t.global_transform.basis, _delete_center(t))
		# breathing pulse so it reads as a warning, not decoration
		var mm := _hwreck_hl.material_override as StandardMaterial3D
		mm.albedo_color.a = 0.18 + 0.12 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))

## DELETE tool: ONE click, no confirm -- the preview box IS the
## confirmation. Houses refund the kit; machines refund themselves.
func _hwreck_click() -> void:
	player._cooldown = 0.3
	var t := _delete_target_under_crosshair()
	if t == null:
		Sfx.play("denied", -18.0)
		return
	if not Net.can_break(str(t.get_meta("owner", ""))):
		Sfx.play("denied")
		return
	if t is House:
		if not Game.creative:
			Inventory.give("housekit", 1)
		Destructible.spawn_debris(t.get_parent(), t.global_position,
			Vector3(2.2, 2.2, 2.2), Color("#c9b8a0"), Vector3.UP)
		Sfx.play("explode", -10.0)
		t.queue_free()
	elif t is Machine:
		t._on_destroyed(Vector3.UP)   # refunds itself + slots, drops cables
	# the box dies WITH the target, not a few frames later
	if _hwreck_hl and is_instance_valid(_hwreck_hl):
		_hwreck_hl.queue_free()
	_hwreck_hl = null
	_hwreck_target = null

func _wreck_click() -> void:
	player._cooldown = 0.3
	var hud = get_tree().get_first_node_in_group("hud")
	var f := _furn_under_crosshair()
	if f == null:
		# not furniture? maybe a TV or camera -- those break too
		var space9 := player.get_world_3d().direct_space_state
		var q9 := PhysicsRayQueryParameters3D.create(player._camera.global_position,
			player._camera.global_position - player._camera.global_transform.basis.z * 9.0)
		q9.exclude = [player.get_rid()]
		var hit9 := space9.intersect_ray(q9)
		if hit9 and (hit9.collider is TVSet.TV or hit9.collider is TVSet.SpyCam):
			hit9.collider.take_damage(999.0, Vector3.ZERO)
			Sfx.play("explode", -16.0)
			return
		Sfx.play("denied", -18.0)
		return
	if not Net.can_break(str(f.get_meta("owner", ""))):
		Sfx.play("denied")
		return
	if f.kind == "doorframe" and bool(f.get_meta("linked", false)):
		_collapse_door(f)
		if hud:
			hud.flash("door connection collapsed — doorways walled up")
	else:
		if not Game.creative:
			Inventory.give("plantfiber", 2)
		Destructible.spawn_debris(player.get_parent(),
			f.global_position + Vector3(0, 0.8, 0),
			Vector3(1.0, 1.0, 1.0), Color("#7a5a34"), Vector3.UP)
		f.queue_free()
	Sfx.play("explode", -14.0)

## Destroying a LINKED doorframe collapses the whole connection: the
## link is severed, BOTH frames go, and each doorway is walled back up.
func _collapse_door(f: Furniture) -> void:
	var partner: Furniture = null
	for o in get_tree().get_nodes_in_group("doorframe"):
		if o != f and o is Furniture and is_instance_valid(o) \
				and bool(o.get_meta("linked", false)) \
				and o.global_position.distance_to(f.global_position) < 9.5:
			partner = o
			break
	var ha = House.house_at(f.global_position)
	var hb = House.house_at(partner.global_position) if partner != null else null
	if ha != null and hb != null:
		ha.links.erase(hb.slot)
		hb.links.erase(ha.slot)
	var frames: Array = [f]
	if partner != null:
		frames.append(partner)
	for fr in frames:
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
		player.get_parent().add_child(plug)
		plug.global_transform = Transform3D(fr.global_transform.basis,
			fr.global_position + Vector3(0, 1.5, 0) \
			- fr.global_transform.basis.z * 0.4)
		Inventory.give("plantfiber", 2)
		fr.queue_free()

## A tabletop HOLOGRAM floating over the frame: every room of each
## complex as a translucent box, set 1+ drawn at its DOCKED position.
func _door_holo(anchor: Node3D, sets: Array, delta_b: Vector3, secs: float) -> void:
	var root := Node3D.new()
	player.get_parent().add_child(root)
	root.global_position = anchor.global_position + Vector3(0, 2.5, 0)
	var sc := 0.02
	var origin: Vector3 = anchor.global_position
	for si in sets.size():
		var hh0 = sets[si][0]
		var colr: Color = sets[si][1]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(colr.r, colr.g, colr.b, 0.4)
		mat.emission_enabled = true
		mat.emission = colr
		mat.emission_energy_multiplier = 0.8
		for h in hh0.complex():
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = h.room_size() * sc
			mi.mesh = bm
			mi.material_override = mat
			root.add_child(mi)
			var off: Vector3 = h.room_center() - origin
			if si > 0:
				off += delta_b
			mi.position = off * sc
	get_tree().create_timer(secs).timeout.connect(func() -> void:
		if is_instance_valid(root):
			root.queue_free())

## A previewed machine's REAL footprint: ask the world spawner for one
## and read its box (box_size is set in _init, before anything spawns).
func _machine_ghost_size(kind: String) -> Vector3:
	match kind:
		"bench": return Vector3(1.9, 1.1, 0.7)
		"nterm": return Vector3(1.1, 1.7, 0.6)
	if Main.here != null:
		var probe = PlacedObjects.make(kind)
		if probe != null:
			var sz := Vector3(1.4, 1.4, 1.4)
			if "box_size" in probe:
				sz = probe.box_size
			probe.free()
			return sz
	return Vector3(1.4, 1.4, 1.4)

## Every preview says which way it will FACE. +Z is the front of every
## placeable in this game (screens, panels, doors, dish bases), so the
## ghost wears a lit front plate, an arrow poking out of it, and the
## word FRONT. Rotate with R and the marker turns with it.
func _add_ghost_front(sz: Vector3) -> void:
	if player._ghost == null:
		return
	var zf := sz.z * 0.5
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(sz.x * 0.88, sz.y * 0.88, 0.02)
	plate.mesh = pm
	plate.position = Vector3(0, 0, zf + 0.012)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.35, 0.95, 1.0, 0.30)
	plate.material_override = pmat
	player._ghost.add_child(plate)
	var arrow := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.0
	am.bottom_radius = minf(0.26, maxf(0.09, sz.x * 0.16))
	am.height = minf(0.5, maxf(0.2, sz.z * 0.5 + 0.2))
	am.radial_segments = 4
	arrow.mesh = am
	arrow.rotation_degrees = Vector3(90, 45, 0)
	arrow.position = Vector3(0, minf(sz.y * 0.5, 0.55), zf + am.height * 0.55)
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.albedo_color = Color(0.2, 1.0, 0.55, 0.85)
	arrow.material_override = amat
	player._ghost.add_child(arrow)
	var lbl := Label3D.new()
	lbl.text = "FRONT"
	lbl.font_size = 44
	lbl.pixel_size = 0.0016
	lbl.modulate = Color(0.55, 1.0, 0.75, 0.95)
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0, 0, 0, 0.8)
	lbl.no_depth_test = true
	lbl.position = Vector3(0, minf(sz.y * 0.5, 0.55) - 0.28, zf + 0.06)
	player._ghost.add_child(lbl)

func _start_ghost(cat: String, kind: String) -> void:
	if cat == "house" and Game.zone != "":
		Sfx.play("denied")   # a house inside a house is asking for trouble
		return
	if kind == "station" and Game.zone != "":
		Sfx.play("denied")
		return
	if kind == "station":
		var hudg = get_tree().get_first_node_in_group("hud")
		if hudg:
			hudg.flash("RING SNAP %s — [T] toggles · hold CTRL to place free (no dock)" % ("ON" if player._ring_snap else "OFF"))
	_ghost_cat = cat
	player._ghost_kind = kind
	player._ghost_hushed = ""
	player._ghost = MeshInstance3D.new()
	var bm := BoxMesh.new()
	if cat == "tvish":
		# TRUE dimensions: the ghost is the exact footprint
		bm.size = Vector3(2.74, 2.0, 0.5) if kind == "tvbig" \
			else (Vector3(1.3, 1.2, 0.45) if kind == "tv" \
			else (Vector3(0.44, 0.7, 0.55) if kind == "camtv"
				else _machine_ghost_size(kind)))
	elif cat == "house":
		var w := 5.0
		var hh := 3.4
		match kind:
			"station":
				w = 26.0
				hh = 1.2
			"two_story": hh = 6.2
			"factory":
				w = 8.0
				hh = 4.5
			"tower":
				w = 4.0
				hh = 18.0
			"box":
				w = 3.4
				hh = 3.0
		bm.size = Vector3(w, hh, w)
	elif cat == "furn":
		match kind:
			"carpet":
				bm.size = Vector3(4.4, 0.08, 3.2)
			"bench":
				bm.size = Vector3(1.9, 1.1, 0.7)
			"sofa":
				bm.size = Vector3(2.4, 1.2, 0.9)
			"bed":
				bm.size = Vector3(1.3, 0.8, 2.4)
			"catwalk":
				bm.size = Vector3(5.4, 2.3, 2.0)
			"moonbase":
				bm.size = Vector3(7.0, 3.5, 7.0)
			"table":
				bm.size = Vector3(1.6, 0.95, 1.0)
			"doorframe":
				bm.size = Vector3(2.1, 2.9, 0.25)
			_:
				bm.size = Vector3(0.7, 1.1, 0.7)
	player._ghost.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.4, 1.0, 0.6, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	player._ghost.material_override = gm
	player.get_parent().add_child(player._ghost)
	_add_ghost_front(bm.size)

## Docked transform for a station piece joining near_st. Sides are
## ranked by where you stand -- and standing dead-center (on a STACKED
## deck the probe is centered) falls back to where you LOOK. Sides
## already holding a station are skipped; all four taken -> null.
func _station_dock_tf(near_st: House, probe: Vector3):
	var gb: Basis = near_st.global_transform.basis
	var rel: Vector3 = gb.inverse() * (probe - near_st.global_position)
	var lookw: Vector3 = gb.inverse() * (-player._camera.global_transform.basis.z)
	var sx := rel.x if absf(rel.x) > 0.8 else lookw.x * 26.0
	var sz := rel.z if absf(rel.z) > 0.8 else lookw.z * 26.0
	var vx := Vector3(26.0 * (1.0 if sx >= 0.0 else -1.0), 0, 0)
	var vz := Vector3(0, 0, 26.0 * (1.0 if sz >= 0.0 else -1.0))
	var cands: Array = [vx, vz, -vz, -vx] if absf(sx) >= absf(sz) \
		else [vz, vx, -vx, -vz]
	for side_v in cands:
		var tf := _dock_tf_for(near_st, side_v)
		var free := true
		for h in get_tree().get_nodes_in_group("house"):
			if h is House and h != near_st and h.kind == "station" \
					and is_instance_valid(h):
				var lrel: Vector3 = gb.inverse() * (h.global_position - tf.origin)
				if absf(lrel.y) < 2.0 and absf(lrel.x) < 20.0 and absf(lrel.z) < 20.0:
					free = false
					break
		if free:
			return tf
	return null

## The raw dock math for ONE side. With ring snap the piece is ROTATED
## around the planet by the exact panel angle (2*atan(13/r)) so the
## edges kiss and a chain of decks closes into a ring instead of
## shearing off on a tangent.
func _dock_tf_for(near_st: House, side_v: Vector3) -> Transform3D:
	var gb: Basis = near_st.global_transform.basis
	if player._ring_snap:
		var b = Universe.body_facing(near_st.global_position, gb.y)
		if b != null:
			var np: Vector3 = near_st.global_position
			var r := np.distance_to(b.center)
			var sd: Vector3 = (gb * side_v).normalized()
			var u: Vector3 = (np - b.center).normalized()
			var ax: Vector3 = sd.cross(u)
			if r > 27.0 and ax.length() > 0.3:
				var rot := Basis(ax.normalized(), -2.0 * atan(13.0 / r))
				return Transform3D((rot * gb).orthonormalized(),
					b.center + rot * (np - b.center))
	return Transform3D(gb, near_st.global_position + gb * side_v)

## Holding a placeable = seeing where it lands. No click to "enter"
## the preview -- it lives on the item itself.
func _auto_ghost() -> void:
	var id: String = Inventory.slot_id(Inventory.selected)
	if player._ghost != null:
		# ghost belongs to an item no longer in hand: fold it up
		if _ghost_cat == "tvish" and id != player._ghost_kind:
			_cancel_ghost()
		return
	if id != player._ghost_hushed:
		player._ghost_hushed = ""
	if id == "" or id == player._ghost_hushed or not AUTO_GHOST_IDS.has(id):
		return
	if player._ui_open() or Game.dead or Game.cam_aiming 			or player._wreck_mode or player._hwreck_mode or player._door_mode:
		return
	_start_ghost("tvish", id)

func _update_ghost() -> void:
	if player._ghost == null:
		return
	if _ghost_cat == "house" and player._ghost_kind == "station":
		# stations preview UNDER YOUR FEET -- and near another station,
		# the preview SNAPS to the docked position so you see exactly
		# where the decks will join before you click
		var upS := player.global_transform.basis.y
		var foot := player.global_position - upS * 1.6
		var near_g: House = null
		var ngd := 45.0
		if not Input.is_key_pressed(KEY_CTRL):   # CTRL: place free, no dock
			for h in get_tree().get_nodes_in_group("house"):
				if h is House and h.kind == "station" and is_instance_valid(h):
					var d: float = h.global_position.distance_to(foot)
					if d < ngd:
						ngd = d
						near_g = h
		_ghost_dock = null
		if near_g != null:
			var dock = _station_dock_tf(near_g, foot)
			if dock != null:
				_ghost_dock = dock   # what you SEE is what gets placed
				player._ghost.global_transform = Transform3D(dock.basis,
					dock.origin + dock.basis.y * 0.6)
			else:
				# every edge taken: preview floats free underfoot
				player._ghost.global_transform = Transform3D(player._basis_from_up(upS), foot)
				player._ghost.rotate_object_local(Vector3.UP, player._ghost_yaw)
		else:
			player._ghost.global_transform = Transform3D(player._basis_from_up(upS), foot)
			player._ghost.rotate_object_local(Vector3.UP, player._ghost_yaw)
		player._ghost.visible = true
		return
	var sp := player.get_world_3d().direct_space_state
	var f := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(f, f - player._camera.global_transform.basis.z * 22.0)
	q.exclude = [player.get_rid()]
	var hit := sp.intersect_ray(q)
	if hit:
		var up2: Vector3 = (hit.position - Universe.nearest(hit.position).center).normalized()
		if Game.zone != "":
			up2 = Vector3.UP
		if _ghost_cat == "furn":
			# furniture stands on FLOORS: if you aimed at a wall, drop
			# the point to the ground beneath it
			var q2 := PhysicsRayQueryParameters3D.create(
				hit.position + up2 * 0.3, hit.position - up2 * 8.0)
			q2.exclude = [player.get_rid()]
			var hit2 := sp.intersect_ray(q2)
			if hit2:
				hit.position = hit2.position
		player._ghost.global_transform = Transform3D(player._basis_from_up(up2),
			hit.position + up2 * (player._ghost.mesh.size.y * 0.5))
		player._ghost.rotate_object_local(Vector3.UP, player._ghost_yaw)
		player._ghost.visible = true
	elif player._ghost_kind == "camtv":
		# cameras are anti-grav: aim at open air and the ghost hangs
		# right there, 4m out. Aim at a surface and it mounts instead.
		var upA := player.global_transform.basis.y
		player._ghost.global_transform = Transform3D(player._basis_from_up(upA),
			f - player._camera.global_transform.basis.z * 4.0)
		player._ghost.rotate_object_local(Vector3.UP, player._ghost_yaw)
		player._ghost.visible = true
	else:
		player._ghost.visible = false

func _confirm_ghost() -> void:
	if player._ghost == null or not player._ghost.visible:
		return
	var tf := player._ghost.global_transform
	var base_pos: Vector3 = tf.origin - tf.basis.y * (player._ghost.mesh.size.y * 0.5)
	if _ghost_cat == "house" and player._ghost_kind == "station":
		# SPACE ONLY, and stations SNAP to each other edge-to-edge
		var hudn = get_tree().get_first_node_in_group("hud")
		var sbasis := tf.basis
		var spos := base_pos
		if _ghost_dock != null:
			# the placement IS the preview -- same transform, no re-deriving
			sbasis = _ghost_dock.basis
			spos = _ghost_dock.origin
		else:
			var nb3 = Universe.nearest(base_pos)
			# NEXT TO planets is the whole point (orbit!) -- just not
			# inside the terrain. planet gravity still applies; the
			# station simply adds none of its own.
			if base_pos.distance_to(nb3.center) < float(nb3.radius) + 6.0:
				Sfx.play("denied")
				if hudn:
					hudn.flash("clear the terrain first — a few meters up will do")
				_cancel_ghost()
				return
			sbasis = player._basis_from_up(player.global_transform.basis.y)
		var sn := House.new()
		sn.kind = "station"
		player.get_parent().add_child(sn)
		sn.set_meta("placed_id", "house")
		sn.set_meta("owner", Net.my_name())
		sn.global_transform = Transform3D(sbasis, spos)
		if not Game.creative:
			Inventory.remove_res("housekit", 1)
		Sfx.play("place")
		_cancel_ghost()
		return
	if _ghost_cat == "tvish":
		var tn: Node3D
		match player._ghost_kind:
			"tv":
				tn = TVSet.TV.new()
			"tvbig":
				var tb := TVSet.TV.new()
				tb.big = true
				tn = tb
			"camtv":
				tn = TVSet.SpyCam.new()
			_:
				# every other previewed placeable is a real machine: the
				# world spawner already knows how to build each one
				if Universe.inside_body(base_pos):
					Sfx.play("denied")
					var hudm = get_tree().get_first_node_in_group("hud")
					if hudm:
						hudm.flash("can't place machines inside a planet")
					_cancel_ghost()
					return
				if Main.here != null:
					tn = PlacedObjects.make(player._ghost_kind)
				if tn == null:
					Sfx.play("denied")
					_cancel_ghost()
					return
		player.get_parent().add_child(tn)
		tn.set_meta("placed_id", player._ghost_kind)
		tn.set_meta("owner", Net.my_name())
		tn.global_transform = Transform3D(tf.basis, base_pos)
		# a screen turns to greet its owner; a machine sits square
		if player._ghost_kind in ["tv", "tvbig", "camtv"]:
			var flat9 := (player.global_position - tn.global_position) \
				- tf.basis.y * (player.global_position - tn.global_position).dot(tf.basis.y)
			if flat9.length() > 0.1:
				tn.look_at(tn.global_position - flat9, tf.basis.y)
		if not Game.creative:
			Inventory.remove_res(player._ghost_kind, 1)
		Sfx.play("place")
		_cancel_ghost()
		return
	if _ghost_cat == "house":
		var hn := House.new()
		hn.kind = player._ghost_kind
		player.get_parent().add_child(hn)
		hn.set_meta("placed_id", "house")
		hn.set_meta("owner", Net.my_name())
		# aiming at a station deck? the house BUILDS ON IT, aligned
		var hdeck := _deck_under_crosshair()
		if hdeck != null:
			hn.global_transform = Transform3D(hdeck.global_transform.basis,
				player._deck_hit + hdeck.global_transform.basis.y * 0.6)
		else:
			# the preview IS the placement: no surprise rotation
			hn.global_transform = Transform3D(tf.basis, base_pos)
		if not Game.creative:
			Inventory.remove_res("housekit", 1)
		Sfx.play("place")
	else:
		if player._ghost_kind in ["catwalk", "doorframe"] and Game.zone == "":
			Sfx.play("denied")   # indoor equipment. read the label.
			_cancel_ghost()
			return
		if not Game.creative:
			if Inventory.res_count("plantfiber") < 2:
				Sfx.play("denied")
				_cancel_ghost()
				return
			Inventory.remove_res("plantfiber", 2)
		if player._ghost_kind == "doorframe":
			var hh2 = House.house_at(base_pos)
			if hh2 != null:
				var rel: Vector3 = base_pos - hh2.room_center()
				var side := ""
				var outv := Vector3.ZERO
				if absf(rel.x) > absf(rel.z):
					side = "x+" if rel.x > 0.0 else "x-"
					outv = Vector3(signf(rel.x), 0, 0)
				else:
					side = "z+" if rel.z > 0.0 else "z-"
					outv = Vector3(0, 0, signf(rel.z))
				for fr2 in hh2.all_frames():
					var r3: Vector3 = fr2.global_position - hh2.room_center()
					var s2: String = ("x+" if r3.x > 0.0 else "x-") \
						if absf(r3.x) > absf(r3.z) \
						else ("z+" if r3.z > 0.0 else "z-")
					if s2 == side:
						Sfx.play("denied")
						var hud3 = get_tree().get_first_node_in_group("hud")
						if hud3:
							hud3.flash("ONE door frame per wall")
						_cancel_ghost()
						return
				# snap: the frame faces OUT through its wall (docking
				# throws the hallway out the local -Z)
				tf = Transform3D(Basis(Vector3.UP, atan2(-outv.x, -outv.z)), tf.origin)
		var fn := Furniture.new()
		fn.kind = player._ghost_kind
		player.get_parent().add_child(fn)
		fn.set_meta("placed_id", "furn")
		fn.set_meta("owner", Net.my_name())
		fn.global_transform = Transform3D(tf.basis, base_pos)
		Sfx.play("place")
	_cancel_ghost()

## Put the preview away and KEEP it away until the held item changes.
func hush_ghost() -> void:
	if player._ghost != null:
		player._ghost_hushed = player._ghost_kind
	_cancel_ghost()

func _cancel_ghost() -> void:
	_ghost_dock = null
	if player._ghost and is_instance_valid(player._ghost):
		player._ghost.queue_free()
	player._ghost = null
	_ghost_cat = ""
