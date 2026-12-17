class_name PeerAvatars
extends WorldPart
## Other players on LAN: their bodies, their rockets, and mirroring what they build and break.

var main: Main

# ------------------------------------------------- LAN player avatars
## peer id -> {root, human, rocket_node, speed, jet, grounded, in_rocket}
var _remote_avatars: Dictionary = {}

## Build (or rebuild) a peer's avatar from their real character data:
## body color, shader skin, painted face, worn armor.
func _make_avatar(id: int) -> void:
	var keep_tf := Transform3D()
	var had := false
	if _remote_avatars.has(id) and is_instance_valid(_remote_avatars[id]["root"]):
		keep_tf = _remote_avatars[id]["root"].global_transform
		had = true
		_remote_avatars[id]["root"].queue_free()
	_remote_avatars.erase(id)
	_spawn_avatar(id)
	if had:
		_remote_avatars[id]["root"].global_transform = keep_tf

func _spawn_avatar(id: int) -> void:
	var info: Dictionary = Net.player_infos.get(id, {})
	var ch: Dictionary = info.get("character", {})
	var root := Node3D.new()
	main.add_child(root)
	var body := Human.new()
	root.add_child(body)
	var face: Texture2D = null
	var paint: PackedByteArray = info.get("paint", PackedByteArray())
	if paint.size() > 0:
		var img := Image.new()
		if img.load_png_from_buffer(paint) == OK:
			face = ImageTexture.create_from_image(img)
	body.build(Color.html(str(ch.get("color", "3aa0ff"))), str(ch.get("shader", "none")), face,
		ch.get("fx", {}) if ch.get("fx", {}) is Dictionary else {})
	var eq = info.get("equip", null)
	if eq is Dictionary:
		body.dress(eq)
	var tag := Label3D.new()
	tag.text = str(Net.player_names.get(id, "dude"))
	tag.font_size = 26
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 2.4, 0)
	root.add_child(tag)
	# hitbox so weapons can land on them (friendly fire permitting)
	var hb := StaticBody3D.new()
	hb.set_meta("net_peer", id)
	hb.collision_layer = 2   # raycast-only: you can't stand on a player
	hb.collision_mask = 0
	var hbc := CollisionShape3D.new()
	var hcs := CapsuleShape3D.new()
	hcs.radius = 0.55
	hcs.height = 2.0
	hbc.shape = hcs
	hbc.position = Vector3(0, 1.0, 0)
	hb.add_child(hbc)
	root.add_child(hb)
	_remote_avatars[id] = {"root": root, "human": body, "rocket_node": null,
		"speed": 0.0, "jet": false, "grounded": true, "in_rocket": false}
	if OS.get_environment("CTD_NET") != "":
		print("NETTEST avatar spawned for peer ", id)

func _on_net_identity(id: int) -> void:
	_make_avatar(id)

func _on_net_punch(id: int) -> void:
	if _remote_avatars.has(id):
		var h = _remote_avatars[id]["human"]
		if is_instance_valid(h):
			h.punch()

func _on_net_pos(id: int, pos: Vector3, up: Vector3, fwd: Vector3, state: Dictionary) -> void:
	if not _remote_avatars.has(id) or not is_instance_valid(_remote_avatars[id]["root"]):
		_spawn_avatar(id)
	var e: Dictionary = _remote_avatars[id]
	var av: Node3D = e["root"]
	# death screen = gone from the world: burst once, hide until respawn
	if bool(state.get("dead", false)):
		if av.visible:
			Destructible.spawn_debris(main, pos + Vector3(0, 1, 0),
				Vector3(0.9, 1.8, 0.5), Color("#c04040"), Vector3.UP)
			Sfx.play("explode", -14.0)
			av.visible = false
		return
	av.visible = true
	e["jet"] = bool(state.get("jet", false))
	e["in_rocket"] = bool(state.get("rocket", false))
	e["warp"] = float(state.get("warp", 1.0))
	# flying friends show as a rocket, not a floating body
	_sync_peer_rocket(e, id, bool(state.get("mk2", false)))
	# player origin = capsule CENTRE; the avatar model's origin is its FEET
	var foot := pos - up.normalized() * (0.0 if e["in_rocket"] else 1.0)
	# INTERPOLATION TARGET, not a teleport: packets land at 10Hz; the
	# avatar chases the predicted position every frame in
	# _animate_avatars. Half-lerp-on-receive was both the stutter AND
	# the trailing-behind.
	var nowp := Time.get_ticks_msec() / 1000.0
	var dtp := clampf(nowp - float(e.get("pkt_t", nowp - 0.1)), 0.033, 0.3)
	var old_t: Vector3 = e.get("target", foot)
	e["tvel"] = (foot - old_t) / dtp
	e["target"] = foot
	e["pkt_t"] = nowp
	var x := up.cross(fwd)
	if x.length() > 0.001 and fwd.length() > 0.001:
		e["tbasis"] = Basis(x.normalized(), up.normalized(),
			-fwd.normalized()).orthonormalized()
	if av.global_position.distance_to(foot) > 40.0:
		av.global_position = foot   # true teleports snap
		e["tvel"] = Vector3.ZERO
	e["speed"] = lerpf(float(e["speed"]), (e["tvel"] as Vector3).length(), 0.5)
	var b = Universe.nearest(pos)
	e["grounded"] = pos.distance_to(b.center) < b.radius + 2.2

## Everyone else's dudes actually LIVE: walk cycles, idle breathing,
## jetpack flames, tucked legs mid-air. Runs every frame, not per packet.
func _animate_avatars(delta: float) -> void:
	for id in _remote_avatars:
		var e: Dictionary = _remote_avatars[id]
		var h = e["human"]
		if not is_instance_valid(h):
			continue
		# chase the predicted position: target + velocity * packet age.
		# smooth at every frame rate, no trailing, no 10Hz stutter.
		var av9: Node3D = e["root"]
		if is_instance_valid(av9) and e.has("target"):
			var age := clampf(Time.get_ticks_msec() / 1000.0 \
				- float(e.get("pkt_t", 0.0)), 0.0, 0.25)
			var pred: Vector3 = (e["target"] as Vector3) \
				+ (e.get("tvel", Vector3.ZERO) as Vector3) * age
			av9.global_position = av9.global_position.lerp(pred,
				minf(1.0, delta * 14.0))
			if e.has("tbasis"):
				av9.global_transform.basis = av9.global_transform.basis \
					.orthonormalized().slerp(e["tbasis"], minf(1.0, delta * 10.0))
		h.visible = not e["in_rocket"]
		if e["in_rocket"]:
			continue
		h.set_jetpack(e["jet"], e["jet"] and not e["grounded"])
		h.animate(float(e["speed"]), bool(e["grounded"]), delta,
			e["jet"] and not e["grounded"])

func peer_in_rocket(id: int) -> bool:
	return _remote_avatars.has(id) \
		and bool(_remote_avatars[id].get("in_rocket", false))

func peer_warp(id: int) -> float:
	if _remote_avatars.has(id):
		return float(_remote_avatars[id].get("warp", 1.0))
	return 1.0

## The pilot's rocket-display transform, for seating passengers ON the
## ship instead of on the pilot's head. Null while they're on foot.
func peer_rocket_tf(id: int):
	if not _remote_avatars.has(id):
		return null
	var rn = _remote_avatars[id].get("rocket_node")
	if rn != null and is_instance_valid(rn):
		return (rn as Node3D).global_transform
	return null

## While a peer flies, their avatar node carries a rocket model.
func _sync_peer_rocket(e: Dictionary, id: int, mk2: bool) -> void:
	var want: bool = e["in_rocket"]
	var node = e["rocket_node"]
	if want and (node == null or not is_instance_valid(node)):
		node = _build_peer_rocket(id, mk2)
		e["root"].add_child(node)
		e["rocket_node"] = node
	elif not want and node != null and is_instance_valid(node):
		node.queue_free()
		e["rocket_node"] = null

## Lightweight rocket lookalike: hull, cone, fins, engine glow. The body
## is a raycast-only collider so a friend can press F to hop on (mk2).
func _build_peer_rocket(id: int, mk2: bool) -> Node3D:
	var root := Node3D.new()
	var hull_col := Color("#7df9ff") if mk2 else Color("#d8d8e0")
	var hull := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.9
	hm.bottom_radius = 1.1
	hm.height = 5.0
	hull.mesh = hm
	hull.rotation_degrees = Vector3(-90, 0, 0)   # nose along -Z
	hull.material_override = Destructible.make_material(hull_col, 0.4)
	root.add_child(hull)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.9
	cm.height = 1.6
	cone.mesh = cm
	cone.rotation_degrees = Vector3(-90, 0, 0)
	cone.position = Vector3(0, 0, -3.3)
	cone.material_override = Destructible.make_material(Color("#ff5964"), 0.6)
	root.add_child(cone)
	for ang in [0.0, 120.0, 240.0]:
		var fin := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.12, 1.2, 1.4)
		fin.mesh = fm
		var a := deg_to_rad(ang)
		fin.position = Vector3(cos(a) * 1.1, sin(a) * 1.1, 2.0)
		fin.rotation_degrees = Vector3(0, 0, ang)
		fin.material_override = Destructible.make_material(hull_col.darkened(0.3), 0.2)
		root.add_child(fin)
	var glow := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.7
	gm.height = 1.4
	glow.mesh = gm
	glow.position = Vector3(0, 0, 2.8)
	glow.material_override = Destructible.make_material(Color("#ffb347"), 3.0)
	root.add_child(glow)
	var body := StaticBody3D.new()
	body.set_meta("net_pilot", id)
	body.set_meta("net_mk2", mk2)
	body.collision_layer = 2
	body.collision_mask = 0
	var bc := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 1.3
	cs.height = 6.5
	bc.shape = cs
	bc.rotation_degrees = Vector3(90, 0, 0)
	body.add_child(bc)
	root.add_child(body)
	return root

func _on_net_left(id: int) -> void:
	if _remote_avatars.has(id):
		if is_instance_valid(_remote_avatars[id]["root"]):
			_remote_avatars[id]["root"].queue_free()
		_remote_avatars.erase(id)

## Another peer placed something: mirror it into this world.
func net_place(pid: String, pos: Vector3, up: Vector3) -> void:
	var n := PlacedObjects.make(pid)
	if n == null:
		return
	main.add_child(n)
	n.set_meta("placed_id", pid)
	n.set_meta("owner", Net.remote_owner)
	if n is Rocket:
		var z := -up
		var x := up.cross(Vector3(0, 1, 0))
		if x.length() < 0.01:
			x = up.cross(Vector3(1, 0, 0))
		x = x.normalized()
		n.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z).orthonormalized(), pos)
	else:
		n.global_transform = Transform3D(main._basis_from_up(up), pos)

## Another peer removed a placed thing near this position: mirror, silently
## (no refund here -- the peer who broke it got that).
func net_remove(pos: Vector3) -> void:
	for grp in ["machine", "rocket", "waypoint", "spawn"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and is_instance_valid(n) \
					and n.global_position.distance_to(pos) < 1.2:
				Destructible.spawn_debris(main, n.global_position,
					Vector3(1.0, 1.0, 1.0), Color("#8890a0"), Vector3.UP)
				n.queue_free()
				return

## Another peer smashed a destructible near this position: mirror, without
## paying out resources twice.
func net_break(pos: Vector3) -> void:
	for n in get_tree().get_nodes_in_group("destructible"):
		if n is Destructible and is_instance_valid(n) \
				and n.global_position.distance_to(pos) < 1.0:
			n.net_destroy()
			return

# -------------------------------------------------- world persistence
