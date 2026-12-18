class_name HouseWindows
extends Part
## Windows that show the other side for real.

var house: House

## An empty world for window cameras nobody is near. Godot gives a world
## 64 viewport slots once anything in it has a visibility range, and a
## camera that has rendered there keeps its slot until it changes world.
## Without this, every house you walk past keeps its slots for the rest
## of the session, and a town of six-window houses runs out.
static var parking: World3D

static func parked_world() -> World3D:
	if parking == null:
		parking = World3D.new()
	return parking

func _build_windows() -> void:
	await get_tree().process_frame
	var c := house.room_center()
	var sz := house.room_size()
	var w := 5.0 if house.kind != "factory" else 8.0
	if house.kind == "tower":
		w = 4.0
	if house.kind == "box":
		w = 3.4
	if house.kind == "moonbase":
		# the DOME pair: outside dome shows the hub (orange-tinted,
		# warped over the hemisphere); inside dome shows the sky the
		# same warped way. windows, but round.
		var ev := _mk_view(Vector2i(256, 200))
		var iv := _mk_view(Vector2i(320, 240))
		var ecam: Camera3D = ev[1]
		ecam.global_position = c + Vector3(0, sz.y * 0.5 - 0.9, 0.01)
		ecam.look_at(c + Vector3(0, -sz.y * 0.5, 0), Vector3.FORWARD)
		var icam: Camera3D = iv[1]
		icam.fov = 95.0   # wide: the dome shows a lot of sky
		var upv: Vector3 = house.global_transform.basis.y
		icam.global_position = house.global_position + upv * 5.5
		icam.look_at(icam.global_position + upv, -house.global_transform.basis.z)
		if house._mb_dome_out:
			var em := StandardMaterial3D.new()
			em.albedo_texture = ev[0].get_texture()
			em.albedo_color = Color(1.0, 0.62, 0.25, 0.62)   # SEE-THROUGH orange
			em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.uv1_triplanar = true
			var orad: float = 5.0
			if house._mb_dome_out.mesh is SphereMesh:
				orad = (house._mb_dome_out.mesh as SphereMesh).radius
			em.uv1_scale = Vector3.ONE * (1.0 / (orad * 2.0))
			em.uv1_offset = Vector3.ONE * 0.5
			house._mb_dome_out.material_override = em
		if house._mb_dome_in:
			var im := StandardMaterial3D.new()
			im.albedo_texture = iv[0].get_texture()
			im.albedo_color = Color(1.0, 0.62, 0.25, 0.85)
			im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			im.cull_mode = BaseMaterial3D.CULL_DISABLED   # visible from BELOW
			# TRIPLANAR: project the sky image straight down onto the dome
			# instead of smearing it around the polar UVs (the warp)
			im.uv1_triplanar = true
			im.uv1_scale = Vector3.ONE * (1.0 / 11.2)
			im.uv1_offset = Vector3.ONE * 0.5
			house._mb_dome_in.material_override = im
		return
	if house.kind == "box":
		# the skylight pair: roof glass <-> ceiling glass, one camera
		# at each end, looking through like the hole was real
		_win_pair(Vector3(0, 3.05, 0), Vector3(0, -90, 0),
			Vector3(c.x, c.y + sz.y * 0.5 - 0.62, c.z), Vector3(0, 90, 0),
			house.global_transform.basis.y,            # outward = up
			Vector3.DOWN,                        # into the room = down
			Vector2(w - 0.5, w - 0.5), Vector2(sz.x - 1.6, sz.z - 1.6), false)
		return
	var floors := 1
	match house.kind:
		"two_story": floors = 2
		"tower": floors = 3
	var ifloors := floors if house.kind != "tower" else mini(int(sz.y / 5.0), floors)
	for f in mini(floors, ifloors):
		var wy := 1.7 + float(f) * (3.0 if house.kind != "two_story" else 2.9)
		var fy2 := c.y - sz.y * 0.5 + 1.6 + float(f) * 5.0
		if house.kind == "two_story":
			fy2 = c.y - sz.y * 0.5 + 1.6 + float(f) * (sz.y * 0.5)
		var fwd: Vector3 = -house.global_transform.basis.z   # house front normal
		var back: Vector3 = house.global_transform.basis.z
		# two small front windows flanking the door, exact twins inside
		var zoff := 0.02 if house.kind != "tower" else -0.12   # clear of the bands
		for fxs in [-1.0, 1.0]:
			_win_pair(Vector3(fxs * w * 0.28, wy, -w * 0.5 + zoff),
				Vector3.ZERO,
				Vector3(c.x + fxs * sz.x * 0.28, fy2 + 1.4, c.z - (sz.z * 0.5 - 0.62)),
				Vector3(0, 180, 0),
				fwd, Vector3(0, 0, 1),
				Vector2(1.1, 1.0), Vector2(1.8, 1.4))
		# one wide back window
		_win_pair(Vector3(-w * 0.18, wy, w * 0.5 - zoff), Vector3(0, 180, 0),
			Vector3(c.x - sz.x * 0.18, fy2 + 0.5, c.z + (sz.z * 0.5 - 0.62)),
			Vector3.ZERO,
			back, Vector3(0, 0, -1),
			Vector2(2.0, 1.5), Vector2(2.8, 1.8))

func _mk_view(px: Vector2i) -> Array:
	var vp := SubViewport.new()
	vp.size = px
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# starts parked: see `parking`. House brings it into the real world
	# when you are close enough to see the glass.
	vp.world_3d = parked_world()
	house.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 78.0
	cam.cull_mask = 0xFFFFF & ~(1 << 9)   # windows see people, not hands
	house._views.append(vp)
	return [vp, cam]

## A matched window PAIR, portal-style: the outside pane renders from a
## camera standing AT the inside window looking into the room; the
## inside pane renders from a camera AT the outside window looking out.
## Same spot, same axis, both directions. Like glass. Imagine.
func _win_pair(ext_local: Vector3, ext_rot_deg: Vector3,
		int_gpos: Vector3, int_rot_deg: Vector3,
		out_dir: Vector3, in_dir: Vector3,
		ext_size: Vector2, int_size: Vector2, cavity := true) -> void:
	var ev := _mk_view(Vector2i(224, 170))   # feeds the EXTERIOR pane
	var iv := _mk_view(Vector2i(320, 240))   # feeds the INTERIOR pane
	# exterior pane's camera: at the interior window, looking into the room
	var ecam: Camera3D = ev[1]
	ecam.global_position = int_gpos + in_dir * 0.15
	ecam.look_at(int_gpos + in_dir * 2.0,
		Vector3.UP if absf(in_dir.y) < 0.9 else Vector3.FORWARD)
	# interior pane's camera: at the exterior window, looking outward
	var egpos := house.global_transform * ext_local
	var icam: Camera3D = iv[1]
	icam.global_position = egpos + out_dir * 0.15
	icam.look_at(egpos + out_dir * 2.0,
		house.global_transform.basis.y if absf(out_dir.dot(house.global_transform.basis.y)) < 0.9 \
		else -house.global_transform.basis.z)
	# the two units
	var eu := Node3D.new()
	house.add_child(eu)
	eu.position = ext_local
	eu.rotation_degrees = ext_rot_deg
	if ext_rot_deg.y == -90.0 and ext_local.y > 2.0:
		eu.rotation_degrees = Vector3(90, 0, 0)   # flat, glass facing UP
	_win_frame_on(eu, ev[0].get_texture(), ext_size, cavity)
	var iu := Node3D.new()
	house._iroot.add_child(iu)
	iu.global_position = int_gpos
	iu.rotation_degrees = int_rot_deg
	if absf(in_dir.y) > 0.9:
		iu.rotation_degrees = Vector3(-90, 0, 0)   # ceiling glass faces DOWN
	_win_frame_on(iu, iv[0].get_texture(), int_size, cavity)

func _win_frame_on(u: Node3D, tex: Texture2D, wsize: Vector2, cavity := true) -> void:
	_win_frame(u, tex, wsize, cavity)

## One window UNIT: recessed cavity, frame, sill -- a window with
## actual depth, whose glass happens to be a live screen.
func _win_unit(parent: Node3D, pos: Vector3, yaw: float, tex: Texture2D,
		wsize: Vector2) -> void:
	var u := Node3D.new()
	parent.add_child(u)
	u.position = pos
	u.rotation_degrees.y = yaw
	_win_frame(u, tex, wsize)

func _win_frame(u: Node3D, tex: Texture2D, wsize: Vector2, cavity := true) -> void:
	var frame_c := Color("#4a3c2c") if not (house.kind in ["tower", "factory", "box"]) \
		else Color("#2c3038")
	var fm: Material = Surfaces.wood(frame_c)
	# the recess: a dark cavity sunk INTO the wall (0.10..0.30 deep --
	# every element gets its own depth plane, nothing coplanar)
	if cavity:
		var cav := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(wsize.x, wsize.y, 0.2)
		cav.mesh = cm
		cav.position = Vector3(0, 0, 0.2)
		cav.material_override = Destructible.make_material(Color("#101014"), 0.02)
		u.add_child(cav)
	# frame borders, slightly proud of the wall
	for spec in [
		[Vector3(wsize.x + 0.16, 0.08, 0.12), Vector3(0, wsize.y * 0.5 + 0.04, 0)],
		[Vector3(wsize.x + 0.16, 0.08, 0.12), Vector3(0, -wsize.y * 0.5 - 0.04, 0)],
		[Vector3(0.08, wsize.y + 0.16, 0.12), Vector3(wsize.x * 0.5 + 0.04, 0, 0)],
		[Vector3(0.08, wsize.y + 0.16, 0.12), Vector3(-wsize.x * 0.5 - 0.04, 0, 0)],
	]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		bar.mesh = bm
		bar.position = spec[1]
		bar.material_override = fm
		u.add_child(bar)
	# the sill: a ledge under the glass, like windows have
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(wsize.x + 0.24, 0.06, 0.2)
	sill.mesh = sm
	sill.position = Vector3(0, -wsize.y * 0.5 - 0.1, -0.05)
	sill.material_override = fm
	u.add_child(sill)
	# center mullion: the cross-bar that says "window", not "screen"
	var mull := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.05, wsize.y, 0.05)
	mull.mesh = mm
	mull.position = Vector3(0, 0, -0.09)
	mull.material_override = fm
	u.add_child(mull)
	# the glass, recessed into the cavity: technically a screen. shh.
	var pane := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = wsize
	pane.mesh = qm
	pane.position = Vector3(0, 0, -0.09)
	pane.rotation_degrees.y = 180.0
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = tex
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.material_override = pm
	u.add_child(pane)


# ----------------------------------------------------------- use / tick
