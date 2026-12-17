class_name FacilityLab
extends Part
## The lab and SPECIMEN 4.

var site: MainframeComplex

## THE LAB COMPLEX: three chained rooms burrowing away from the deck
## -- LAB (benches, SPECIMEN 4), RESEARCH (desks, data walls), and
## CONTAINMENT (glass cell with a socket you can store the specimen
## in). Floors/walls follow the sphere laterally so nothing tilts.
var _spec_xf: Transform3D

var _sock_full := false

class TetraSpecimen extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.lab._tetra_take(self)

class TetraButton extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.lab._tetra_respawn()

class TetraSocket extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.lab._tetra_socket_use()

## frame at arc angle a, SIGNED lateral offset x meters, height h
func _lat(a: float, x: float, h: float) -> Transform3D:
	var b := x / site._rF
	return Transform3D(site.kit._sbas(a, b), site._C + site.kit._sdir(a, b) * (site._rF + h))

func _room_lab(a: float, s: float) -> void:
	# shared shell: floor/ceiling strips + z walls following the sphere
	for k in 7:
		var lx: float = s * (5.5 + 4.35 * float(k))
		site.kit._plate(Vector3(4.6, 0.5, 9.6), _lat(a, lx, -0.25), Vector3.ZERO, MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(4.6, 0.5, 9.6), _lat(a, lx, 5.25), Vector3.ZERO, MainframeComplex.DARK, 0.0)
		site.kit._plate(Vector3(4.6, 5.5, 0.5), _lat(a, lx, 2.5), Vector3(0, 0, 4.55), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(4.6, 5.5, 0.5), _lat(a, lx, 2.5), Vector3(0, 0, -4.55), MainframeComplex.STEEL, 0.0)
		if k % 2 == 0:
			site.kit._deco_box(Vector3(0.5, 0.08, 3.0), _lat(a, lx, 4.85), Vector3.ZERO,
				Color("#f2ead8"), 2.0)
	# partitions with doorways + the far end wall
	for px in [14.15, 23.65]:
		site.kit._plate(Vector3(0.5, 5.5, 3.6), _lat(a, s * px, 2.5), Vector3(0, 0, 3.0), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(0.5, 5.5, 3.6), _lat(a, s * px, 2.5), Vector3(0, 0, -3.0), MainframeComplex.STEEL, 0.0)
		site.kit._plate(Vector3(0.5, 2.5, 2.4), _lat(a, s * px, 4.25), Vector3.ZERO, MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(0.5, 5.5, 9.6), _lat(a, s * 32.55, 2.5), Vector3.ZERO, MainframeComplex.STEEL, 0.0)
	site.kit._sign("RESEARCH", site.kit._sbas(a, s * 14.15 / site._rF),
		site._C + site.kit._sdir(a, s * 14.15 / site._rF) * (site._rF + 3.55), Vector3(s * -0.7, 0, 0),
		90.0 if s < 0.0 else -90.0)
	site.kit._sign("CONTAINMENT", site.kit._sbas(a, s * 23.65 / site._rF),
		site._C + site.kit._sdir(a, s * 23.65 / site._rF) * (site._rF + 3.55), Vector3(s * -0.7, 0, 0),
		90.0 if s < 0.0 else -90.0)
	# ---- LAB: benches, glassware, SPECIMEN 4 on its pedestal ----
	for bz in [-2.4, 2.4]:
		site.kit._plate(Vector3(6.4, 1.0, 1.2), _lat(a, s * 9.6, 0.5), Vector3(0, 0, bz),
			Color("#20262e"), 0.0)
		for bx in 3:
			var flask := MeshInstance3D.new()
			var fm9 := SphereMesh.new()
			fm9.radius = 0.16 + 0.06 * float(bx % 2)
			fm9.height = fm9.radius * 2.0
			flask.mesh = fm9
			flask.material_override = site.kit._femissive(
				[Color("#66ff99"), Color("#ff66aa"), Color("#7df9ff")][bx], 1.7)
			site.add_child(flask)
			flask.global_transform = _lat(a, s * (7.6 + 2.0 * float(bx)), 1.18)
			flask.translate_object_local(Vector3(0, 0, bz))
	var ped := MeshInstance3D.new()
	var pdm := CylinderMesh.new()
	pdm.top_radius = 0.55
	pdm.bottom_radius = 0.7
	pdm.height = 0.9
	ped.mesh = pdm
	ped.material_override = Surfaces.metal(MainframeComplex.STEEL)
	site.add_child(ped)
	ped.global_transform = _lat(a, s * 8.85, 0.45)
	var ring := MeshInstance3D.new()
	var rgm := TorusMesh.new()
	rgm.inner_radius = 0.55
	rgm.outer_radius = 0.72
	ring.mesh = rgm
	ring.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.9)
	site.add_child(ring)
	ring.global_transform = _lat(a, s * 8.85, 1.35)
	_spec_xf = _lat(a, s * 8.85, 1.75)
	_spawn_specimen()
	# the RESPAWN button on the pedestal flank
	var tbn := TetraButton.new()
	tbn.host = site
	var bmi := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.26, 0.26, 0.26)
	bmi.mesh = bbm
	bmi.material_override = site.kit._femissive(Color("#ff4444"), 1.9)
	tbn.add_child(bmi)
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(0.3, 0.3, 0.3)
	bcs.shape = bbs
	tbn.add_child(bcs)
	site.add_child(tbn)
	tbn.global_transform = _lat(a, s * 8.85, 0.62)
	tbn.translate_object_local(Vector3(0, 0, 0.85))
	var blb := Label3D.new()
	blb.text = "RESPAWN"
	blb.font_size = 18
	blb.pixel_size = 0.005
	blb.modulate = Color("#ff8888")
	blb.outline_size = 6
	blb.outline_modulate = Color(0, 0, 0, 0.9)
	blb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	site.add_child(blb)
	blb.global_transform = _lat(a, s * 8.85, 0.95)
	blb.translate_object_local(Vector3(0, 0, 0.95))
	site.kit._sign("SPECIMEN 4: TETRAHEDRON", site.kit._sbas(a, s * 8.85 / site._rF),
		site._C + site.kit._sdir(a, s * 8.85 / site._rF) * (site._rF + 3.6), Vector3(0, 0, -4.2), 0.0)
	site.kit._sign("DO NOT TOUCH. IT REMEMBERS.", site.kit._sbas(a, s * 8.85 / site._rF),
		site._C + site.kit._sdir(a, s * 8.85 / site._rF) * (site._rF + 3.1), Vector3(0, 0, -4.2), 0.0)
	# ---- RESEARCH: desks, instruments, data walls, the notes ----
	for dz in [-2.6, 2.6]:
		site.kit._plate(Vector3(2.8, 1.0, 1.2), _lat(a, s * 18.9, 0.5), Vector3(0, 0, dz),
			Color("#20262e"), 0.0)
	var mtube := MeshInstance3D.new()
	var mtm := CylinderMesh.new()
	mtm.top_radius = 0.07
	mtm.bottom_radius = 0.1
	mtm.height = 0.55
	mtube.mesh = mtm
	mtube.material_override = Surfaces.metal(Color("#4a5266"))
	site.add_child(mtube)
	mtube.global_transform = _lat(a, s * 18.9, 1.3)
	mtube.translate_object_local(Vector3(0.4, 0, -2.6))
	var meye := MeshInstance3D.new()
	var mem := SphereMesh.new()
	mem.radius = 0.12
	mem.height = 0.24
	meye.mesh = mem
	meye.material_override = site.kit._femissive(Color("#7df9ff"), 1.8)
	site.add_child(meye)
	meye.global_transform = _lat(a, s * 18.9, 1.62)
	meye.translate_object_local(Vector3(0.4, 0, -2.6))
	for dw in [-1.0, 1.0]:
		var dscr := MeshInstance3D.new()
		var dqm := QuadMesh.new()
		dqm.size = Vector2(2.6, 1.5)
		dscr.mesh = dqm
		dscr.material_override = site.kit._data_mat()
		site.add_child(dscr)
		dscr.global_transform = _lat(a, s * 18.9, 3.1)
		dscr.translate_object_local(Vector3(0, 0, dw * 4.25))
		if dw > 0.0:
			dscr.rotate_object_local(Vector3(0, 1, 0), PI)
	site.kit._sign("DAY 74201: STILL HUMMING", site.kit._sbas(a, s * 18.9 / site._rF),
		site._C + site.kit._sdir(a, s * 18.9 / site._rF) * (site._rF + 2.6), Vector3(0, 0, -4.2), 0.0)
	site.comms._chatter(_lat(a, s * 18.9, 1.5).origin, 181, -12.0)
	# ---- CONTAINMENT: hazard ring, glass cell, the SOCKET ----
	var hz9 := MeshInstance3D.new()
	var hzm9 := TorusMesh.new()
	hzm9.inner_radius = 2.0
	hzm9.outer_radius = 2.2
	hz9.mesh = hzm9
	hz9.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.5)
	site.add_child(hz9)
	hz9.global_transform = _lat(a, s * 28.1, 0.06)
	var cped := MeshInstance3D.new()
	var cpm := CylinderMesh.new()
	cpm.top_radius = 0.7
	cpm.bottom_radius = 0.9
	cpm.height = 1.1
	cped.mesh = cpm
	cped.material_override = Surfaces.metal(Color("#12161c"))
	site.add_child(cped)
	cped.global_transform = _lat(a, s * 28.1, 0.55)
	var cell := MeshInstance3D.new()
	var clm := CylinderMesh.new()
	clm.top_radius = 1.3
	clm.bottom_radius = 1.3
	clm.height = 3.0
	cell.mesh = clm
	var clmat := StandardMaterial3D.new()
	clmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clmat.albedo_color = Color(1.0, 0.85, 0.5, 0.12)
	clmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cell.material_override = clmat
	site.add_child(cell)
	cell.global_transform = _lat(a, s * 28.1, 2.0)
	var sck := TetraSocket.new()
	sck.host = site
	var smi := MeshInstance3D.new()
	var stm9 := TorusMesh.new()
	stm9.inner_radius = 0.4
	stm9.outer_radius = 0.55
	smi.mesh = stm9
	smi.material_override = site.kit._femissive(Color("#7df9ff"), 1.8)
	sck.add_child(smi)
	var scs := CollisionShape3D.new()
	var sbs := BoxShape3D.new()
	sbs.size = Vector3(1.2, 0.7, 1.2)
	scs.shape = sbs
	sck.add_child(scs)
	site.add_child(sck)
	sck.global_transform = _lat(a, s * 28.1, 1.25)
	site._sock_tetra = MeshInstance3D.new()
	site._sock_tetra.mesh = MainframeComplex._tetra_mesh(0.42)
	site._sock_tetra.material_override = site.kit._femissive(
		MainframeComplex.AMBER.lightened(0.25), 2.2)
	site._sock_tetra.visible = false
	site.add_child(site._sock_tetra)
	site._sock_tetra.global_transform = _lat(a, s * 28.1, 2.0)
	site.comms._chatter(_lat(a, s * 28.1, 1.5).origin, 182, -14.0)

func _spawn_specimen() -> void:
	if site._specimen != null and is_instance_valid(site._specimen):
		return
	var sp := TetraSpecimen.new()
	sp.host = site
	var mi := MeshInstance3D.new()
	mi.mesh = MainframeComplex._tetra_mesh(0.42)
	mi.material_override = site.kit._femissive(MainframeComplex.AMBER.lightened(0.25), 2.2)
	sp.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.85, 0.85, 0.85)
	cs.shape = bs
	sp.add_child(cs)
	site.add_child(sp)
	sp.global_transform = _spec_xf
	site._specimen = sp

func _tetra_take(sp: Node3D) -> void:
	Inventory.add_res("ytetra", 1)
	Sfx.play("coin", -6.0)
	site._hud_flash("YELLOW TETRAHEDRON acquired")
	if site._specimen == sp:
		site._specimen = null
	sp.queue_free()

func _tetra_respawn() -> void:
	if site._specimen != null and is_instance_valid(site._specimen):
		site._hud_flash("SPECIMEN 4 already present")
		Sfx.play("denied", -16.0)
		return
	_spawn_specimen()
	Sfx.play("place", -6.0)
	site._hud_flash("SPECIMEN 4 respawned")

func _tetra_socket_use() -> void:
	if _sock_full:
		_sock_full = false
		site._sock_tetra.visible = false
		Inventory.add_res("ytetra", 1)
		Sfx.play("coin", -8.0)
		site._hud_flash("YELLOW TETRAHEDRON retrieved")
	elif Inventory.res_count("ytetra") > 0:
		Inventory.remove_res("ytetra", 1)
		_sock_full = true
		site._sock_tetra.visible = true
		Sfx.play("place", -6.0)
		site._hud_flash("specimen contained")
	else:
		Sfx.play("denied", -14.0)
		site._hud_flash("no specimen in inventory")
