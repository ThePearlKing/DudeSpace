class_name SkyShow
extends WorldPart
## The monolith ceremonies: the cracking sky and the shatter.

var main: Main

## THE SKY SHOW: the universe itself cracking. A crack dome and two
## shells of giant triangles CENTERED ON YOU -- they follow the camera
## every frame like a skybox, so the broken sky is everywhere you go,
## for the whole six-minute afterglow. Planets still occlude them:
## the universe cracks BEHIND the world.
var _skyfx: Array = []   # nodes that track the player like a skybox

var _sky_tweens: Array = []   # every looped show tween -- killed on clear,
							  # or they step freed targets forever

## THE SHATTER: the boundary breaks. White flash, then the sky-shell
## bursts into giant glass shards that tumble inward and fade. The
## eighth activation's finale -- previewable from the cheat menu.
var _shatter_seq := false

func mono_sky_clear() -> void:
	for tw9 in _sky_tweens:
		if tw9 != null and (tw9 as Tween).is_valid():
			(tw9 as Tween).kill()
	_sky_tweens.clear()
	for n in get_tree().get_nodes_in_group("mono_sky"):
		if is_instance_valid(n):
			n.queue_free()
	_skyfx.clear()

func mono_sky_demo(stage: int) -> void:
	sky_show(Game.MONO_COLORS[clampi(stage, 0, 7)], clampi(stage, 0, 7), false)

func sky_shatter() -> void:
	# PHASE 1 -- THE BUILD-UP. The lattice stays hidden until the blast.
	_shatter_seq = true
	if main.edge._boundary_mesh != null:
		main.edge._boundary_mesh.visible = false
	var ckm := sky_show(Color(1.0, 0.97, 0.9), 7, false)
	Sfx.play("nuke", -30.0)
	var esc := create_tween()
	_sky_tweens.append(esc)
	esc.tween_method(func(v: float) -> void:
		if ckm != null:
			ckm.set_shader_parameter("boost", 1.0 + 2.6 * v * v)
			ckm.set_shader_parameter("speed", 0.35 + 5.0 * v * v),
		0.0, 1.0, 17.0)
	if _skyfx.size() > 0:
		# the shard sky spins up from a drift to a churn
		var shell9: Node3D = _skyfx.back()
		var acc := create_tween()
		_sky_tweens.append(acc)
		acc.tween_property(shell9, "rotation:y", TAU * 1.5, 17.0) \
			.as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var boom := create_tween()
	boom.tween_interval(6.0)
	boom.tween_callback(func() -> void: Sfx.play("nuke", -22.0))
	boom.tween_interval(5.0)
	boom.tween_callback(func() -> void: Sfx.play("nuke", -15.0))
	boom.tween_interval(3.5)
	boom.tween_callback(func() -> void: Sfx.play("nuke", -11.0))
	var det := create_tween()
	det.tween_interval(17.0)
	det.tween_callback(_sky_detonate)

func _sky_detonate() -> void:
	Game.god_restrain(40.0)
	_shatter_seq = false
	mono_sky_clear()
	var flash := CanvasLayer.new()
	flash.layer = 60
	flash.add_to_group("mono_sky")
	main.add_child(flash)
	var fr := ColorRect.new()
	fr.color = Color(1, 1, 1, 0.0)
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.add_child(fr)
	var ftw := create_tween()
	ftw.tween_property(fr, "color:a", 0.9, 0.5)
	ftw.tween_property(fr, "color:a", 0.0, 2.0)
	ftw.tween_callback(flash.queue_free)
	# the sound of a universe losing its lid: the full nuke waveform,
	# sub punch and rolling rumble, at full voice
	Sfx.play("nuke", -8.0)
	# the ECHO: the same blast rolling back off everything, three times,
	# quieter each return -- and when the roar dies, the choir of the
	# OUTSIDE, heard through the new hole where the sky used to be
	var ech := create_tween()
	ech.tween_interval(1.3)
	ech.tween_callback(func() -> void: Sfx.play("nuke", -17.0))
	ech.tween_interval(1.5)
	ech.tween_callback(func() -> void: Sfx.play("nuke", -24.0))
	ech.tween_interval(1.7)
	ech.tween_callback(func() -> void: Sfx.play("nuke", -30.0))
	ech.tween_interval(1.0)
	ech.tween_callback(func() -> void:
		var gp := AudioStreamPlayer.new()
		gp.stream = main.edge._god_chord()
		gp.volume_db = -7.0
		main.add_child(gp)
		gp.play()
		var gtw := create_tween()
		gtw.tween_interval(13.0)
		gtw.tween_callback(gp.queue_free))
	# and out of the wreckage, the dying scaffold FADES IN -- the bars
	# were always there; now you get to see them
	if main.edge._boundary_mesh != null:
		# ABRUPT: the lattice is just THERE the instant the sky goes
		main.edge._boundary_mesh.visible = true
		for fm in main.edge._boundary_fade_mats:
			(fm as StandardMaterial3D).albedo_color.a = 0.12
			(fm as StandardMaterial3D).emission_energy_multiplier = 1.1
		if Game.monolith_stage < 8:
			# PREVIEW: the lattice shows off, then goes back to hiding
			var rtw := create_tween()
			rtw.tween_interval(12.0)
			rtw.tween_method(func(v: float) -> void:
				for fm in main.edge._boundary_fade_mats:
					(fm as StandardMaterial3D).albedo_color.a = 0.12 * v
					(fm as StandardMaterial3D).emission_energy_multiplier = 1.1 * v,
				1.0, 0.0, 5.0)
			rtw.tween_callback(func() -> void:
				if main.edge._boundary_mesh != null and Game.monolith_stage < 8:
					main.edge._boundary_mesh.visible = false)
	# THE FULL SHELL, for one breath: the border appears PACKED --
	# hundreds of triangles tiling the whole sphere, connected, flush --
	# then every one of them strays off on its own line and most of
	# them simply stop existing. What stays is the broken scaffold.
	var brng := RandomNumberGenerator.new()
	brng.seed = 424242
	var bshell := Node3D.new()
	bshell.add_to_group("mono_sky")
	main.add_child(bshell)
	bshell.global_position = Vector3.ZERO
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.25, 0.6, 1.0, 0.55)
	bmat.emission_enabled = true
	bmat.emission = Color(0.25, 0.6, 1.0)
	bmat.emission_energy_multiplier = 1.6
	bmat.render_priority = -3
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b_lrad := Universe.BOUNDARY - 900.0
	# a TRUE geodesic shell: an icosphere (frequency 8, 1280 faces) so
	# every triangle SHARES its edges with its neighbours -- one perfect
	# unbroken ball of triangles, dead still. Then it falls apart.
	var phi9 := (1.0 + sqrt(5.0)) * 0.5
	var iv9: Array = [Vector3(-1, phi9, 0), Vector3(1, phi9, 0),
		Vector3(-1, -phi9, 0), Vector3(1, -phi9, 0),
		Vector3(0, -1, phi9), Vector3(0, 1, phi9),
		Vector3(0, -1, -phi9), Vector3(0, 1, -phi9),
		Vector3(phi9, 0, -1), Vector3(phi9, 0, 1),
		Vector3(-phi9, 0, -1), Vector3(-phi9, 0, 1)]
	var ifc9: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10],
		[0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6],
		[7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var FQ := 8
	var mk_plate := func(pa: Vector3, pb: Vector3, pc: Vector3) -> void:
		var cen := ((pa + pb + pc) / 3.0)
		var fn9 := (pb - pa).cross(pc - pa).normalized()
		var st9 := SurfaceTool.new()
		st9.begin(Mesh.PRIMITIVE_TRIANGLES)
		for eg in [[pa, pb], [pb, pc], [pc, pa]]:
			var e0: Vector3 = (eg[0] as Vector3) - cen
			var e1: Vector3 = (eg[1] as Vector3) - cen
			var sd := fn9.cross(e1 - e0).normalized() \
				* (e1 - e0).length() * 0.022
			st9.add_vertex(e0 - sd)
			st9.add_vertex(e0 + sd)
			st9.add_vertex(e1 + sd)
			st9.add_vertex(e0 - sd)
			st9.add_vertex(e1 + sd)
			st9.add_vertex(e1 - sd)
		var plate := Node3D.new()
		bshell.add_child(plate)
		plate.position = cen
		var pm9 := MeshInstance3D.new()
		pm9.mesh = st9.commit()
		pm9.material_override = bmat
		pm9.extra_cull_margin = 16384.0
		plate.add_child(pm9)
		# each shard dies on its own clock, up to ~3s apart
		var pfd := pm9.create_tween()
		pfd.tween_interval(1.2 + brng.randf() * 1.5)
		pfd.tween_property(pm9, "transparency", 1.0,
			4.5 + brng.randf() * 2.5)
		pfd.tween_callback(pm9.hide)
		# the FALL: perfectly still for a breath, then off it goes
		var dirn := cen.normalized()
		var txn := dirn.cross(Vector3(0, 1, 0))
		if txn.length() < 0.01:
			txn = dirn.cross(Vector3(1, 0, 0))
		txn = txn.normalized()
		var tzn := txn.cross(dirn).normalized()
		var away := (dirn * (0.8 if brng.randf() < 0.5 else -0.45)
			+ txn * brng.randf_range(-0.6, 0.6)
			+ tzn * brng.randf_range(-0.6, 0.6)).normalized()
		var sc9 := plate.create_tween()
		sc9.tween_interval(1.4 + brng.randf_range(0.0, 1.2))
		sc9.tween_property(plate, "position",
			away * Universe.BOUNDARY * brng.randf_range(0.2, 0.55),
			brng.randf_range(5.0, 9.0)) \
			.as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var tb9 := plate.create_tween()
		tb9.tween_interval(1.4 + brng.randf_range(0.0, 1.2))
		tb9.tween_property(plate, "rotation",
			Vector3(brng.randf_range(-2.0, 2.0), brng.randf_range(-2.0, 2.0),
				brng.randf_range(-1.0, 1.0)), 8.0).as_relative()
	for f9 in ifc9:
		var A9 := (iv9[(f9 as Array)[0]] as Vector3).normalized()
		var B9 := (iv9[(f9 as Array)[1]] as Vector3).normalized()
		var C9 := (iv9[(f9 as Array)[2]] as Vector3).normalized()
		var pt := func(i9: int, j9: int) -> Vector3:
			var w0 := 1.0 - float(i9) / float(FQ)
			var w2 := float(j9) / float(FQ)
			var w1 := 1.0 - w0 - w2
			return (A9 * w0 + B9 * w1 + C9 * w2).normalized() * b_lrad
		for i9 in FQ:
			for j9 in i9 + 1:
				mk_plate.call(pt.call(i9, j9), pt.call(i9 + 1, j9),
					pt.call(i9 + 1, j9 + 1))
				if j9 < i9:
					mk_plate.call(pt.call(i9, j9), pt.call(i9 + 1, j9 + 1),
						pt.call(i9, j9 + 1))
	var bf9 := create_tween()
	_sky_tweens.append(bf9)
	bf9.tween_interval(12.0)
	bf9.tween_callback(func() -> void:
		if is_instance_valid(bshell):
			bshell.queue_free())
	var rng9 := RandomNumberGenerator.new()
	rng9.seed = 8888
	var shroot := Node3D.new()
	shroot.add_to_group("mono_sky")
	main.add_child(shroot)
	for i in 700:
		var d9 := Vector3(rng9.randf_range(-1, 1), rng9.randf_range(-1, 1),
			rng9.randf_range(-1, 1)).normalized()
		var shard := MeshInstance3D.new()
		var pm9 := PrismMesh.new()
		pm9.size = Vector3(rng9.randf_range(2200.0, 5200.0),
			rng9.randf_range(2600.0, 6200.0), 90.0)
		shard.mesh = pm9
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(0.55, 0.75, 1.0, 0.5)
		smat.emission_enabled = true
		smat.emission = Color(0.55, 0.75, 1.0)
		shard.material_override = smat
		shard.extra_cull_margin = 16384.0
		shroot.add_child(shard)
		shard.global_position = d9 * (Universe.BOUNDARY - 200.0)
		shard.rotation = Vector3(rng9.randf() * TAU, rng9.randf() * TAU, 0)
		var fall := create_tween()
		fall.tween_property(shard, "global_position",
			d9 * (Universe.BOUNDARY * rng9.randf_range(0.55, 0.8)),
			rng9.randf_range(9.0, 16.0)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(smat, "albedo_color:a", 0.0,
			rng9.randf_range(9.0, 16.0))
		var spin9 := create_tween().set_loops()
		_sky_tweens.append(spin9)
		spin9.tween_property(shard, "rotation",
			Vector3(TAU * rng9.randf_range(0.2, 0.7),
			TAU * rng9.randf_range(0.2, 0.7), 0), 8.0).as_relative()
	var cln := create_tween()
	cln.tween_interval(18.0)
	cln.tween_callback(func() -> void:
		# the shard spins are in _sky_tweens: kill them BEFORE their
		# targets free, or they step corpses forever
		for tw9 in _sky_tweens:
			if tw9 != null and (tw9 as Tween).is_valid():
				(tw9 as Tween).kill()
		_sky_tweens.clear()
		if is_instance_valid(shroot):
			shroot.queue_free())

## the shard EXPLOSION of a monolith sky show -- separable from the
## cracks so the stone can drop first and the sky burst after
func _sky_plates(skyp: Node3D, col: Color, stage: int) -> void:
	if not is_instance_valid(skyp):
		return
	var rngs := RandomNumberGenerator.new()
	rngs.seed = 991 + stage * 31
	var nplates := 84 + 14 * stage
	var srad := Universe.BOUNDARY - 3000.0
	var side := Universe.BOUNDARY * 0.048
	var rim_mat := StandardMaterial3D.new()
	rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim_mat.albedo_color = Color(col.r, col.g, col.b, 0.5)
	rim_mat.emission_enabled = true
	rim_mat.emission = col
	rim_mat.emission_energy_multiplier = 1.5
	rim_mat.render_priority = -4
	for i in nplates:
		var ky := 1.0 - 2.0 * (float(i) + 0.5) / float(nplates)
		var kr := sqrt(maxf(0.0, 1.0 - ky * ky))
		var kphi := PI * (1.0 + sqrt(5.0)) * float(i)
		var dir9 := Vector3(cos(kphi) * kr, ky, sin(kphi) * kr)
		var tx := dir9.cross(Vector3(0, 1, 0))
		if tx.length() < 0.01:
			tx = dir9.cross(Vector3(1, 0, 0))
		tx = tx.normalized()
		var tz := tx.cross(dir9).normalized()
		var plate := Node3D.new()
		skyp.add_child(plate)
		plate.position = dir9 * srad
		plate.transform.basis = Basis(tx, dir9, tz).orthonormalized()
		plate.rotate_object_local(Vector3(0, 1, 0), rngs.randf() * TAU)
		plate.rotate_object_local(Vector3(1, 0, 0),
			deg_to_rad(rngs.randf_range(4.0, 34.0))
			* (-1.0 if rngs.randf() < 0.65 else 1.0))
		var s9 := side * rngs.randf_range(0.55, 1.25)
		for e9 in 3:
			var va := Vector3(cos(TAU * (float(e9) + 0.25) / 3.0), 0,
				sin(TAU * (float(e9) + 0.25) / 3.0)) * s9 * 0.577
			var vb := Vector3(cos(TAU * (float(e9) + 1.25) / 3.0), 0,
				sin(TAU * (float(e9) + 1.25) / 3.0)) * s9 * 0.577
			var ed := MeshInstance3D.new()
			var em9 := BoxMesh.new()
			em9.size = Vector3(va.distance_to(vb) * 1.02, s9 * 0.02, s9 * 0.02)
			ed.mesh = em9
			ed.material_override = rim_mat
			ed.extra_cull_margin = 16384.0
			plate.add_child(ed)
			ed.position = (va + vb) * 0.5
			ed.rotation.y = -atan2((vb - va).z, (vb - va).x)
		var tum := plate.create_tween().set_loops()
		tum.tween_property(plate, "rotation",
			Vector3(TAU * rngs.randf_range(0.2, 0.6),
				TAU * rngs.randf_range(0.3, 0.8),
				TAU * rngs.randf_range(0.1, 0.4)),
			18.0 + 20.0 * rngs.randf()).as_relative()
		# the RUSH: each shard tears off radially -- half dive inward,
		# half flee outward -- fast, and gone
		var rsign := 1.0 if rngs.randf() < 0.5 else -1.0
		var rush := plate.create_tween()
		rush.tween_property(plate, "position",
			dir9 * rsign * Universe.BOUNDARY * rngs.randf_range(0.3, 0.7),
			8.0 + 3.0 * rngs.randf()) \
			.as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# the whole field fades away as it rushes; the cracks stay behind
	var pfade := create_tween()
	_sky_tweens.append(pfade)
	pfade.tween_interval(1.5)
	pfade.tween_property(rim_mat, "albedo_color:a", 0.0, 7.5)
	pfade.parallel().tween_property(rim_mat,
		"emission_energy_multiplier", 0.0, 7.5)
	pfade.tween_callback(func() -> void:
		if is_instance_valid(skyp):
			skyp.queue_free())

## FALLING GLASS: full transparent triangles raining out of the sky --
## the pink link sheds plenty, the cyan link sheds TONS: the universe
## is one feed away from done and it shows
func _sky_fall(skyp: Node3D, col: Color, stage: int) -> void:
	if not is_instance_valid(skyp):
		return
	var count := 0
	if stage == 5:
		count = 130
	elif stage >= 6:
		count = 300
	if count == 0:
		return
	var rngf := RandomNumberGenerator.new()
	rngf.seed = 5151 + stage
	for i in count:
		var d9 := Vector3(rngf.randf_range(-1, 1), rngf.randf_range(-1, 1),
			rngf.randf_range(-1, 1)).normalized()
		var shard := MeshInstance3D.new()
		var pm9 := PrismMesh.new()
		pm9.size = Vector3(rngf.randf_range(1800.0, 4600.0),
			rngf.randf_range(2200.0, 5400.0), 80.0)
		shard.mesh = pm9
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(col.r, col.g, col.b, 0.45)
		smat.emission_enabled = true
		smat.emission = col
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shard.material_override = smat
		shard.extra_cull_margin = 16384.0
		skyp.add_child(shard)
		shard.global_position = d9 * (Universe.BOUNDARY - 1500.0)
		shard.rotation = Vector3(rngf.randf() * TAU, rngf.randf() * TAU, 0)
		var dur := rngf.randf_range(9.0, 17.0)
		var fall := shard.create_tween()
		fall.tween_property(shard, "global_position",
			d9 * (Universe.BOUNDARY * rngf.randf_range(0.45, 0.75)), dur) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(smat, "albedo_color:a", 0.0, dur)
		fall.tween_callback(shard.queue_free)
		var spin := shard.create_tween().set_loops()
		spin.tween_property(shard, "rotation",
			Vector3(TAU * rngf.randf_range(0.2, 0.6),
				TAU * rngf.randf_range(0.2, 0.6), 0), 8.0).as_relative()

func sky_show(col: Color, stage: int, linger: bool,
		burst_delay: float = 0.0) -> ShaderMaterial:
	mono_sky_clear()
	# CRACKS: a dome at cosmic distance, always around you
	var crack := MeshInstance3D.new()
	var ckm := SphereMesh.new()
	ckm.radius = Universe.BOUNDARY - 900.0
	ckm.height = ckm.radius * 2.0
	ckm.radial_segments = 64
	ckm.rings = 32
	crack.mesh = ckm
	var ckmat := ShaderMaterial.new()
	ckmat.shader = Monolith._crack_shader()
	ckmat.render_priority = -6   # behind world transparents, above veil
	ckmat.set_shader_parameter("ccol", Vector3(col.r, col.g, col.b))
	# density is PROGRESS: each link cracks the sky harder than the last
	ckmat.set_shader_parameter("intensity",
		0.12 + 0.88 * float(stage + 1) / 8.0)
	crack.material_override = ckmat
	crack.extra_cull_margin = 16384.0
	crack.add_to_group("mono_sky")
	main.add_child(crack)
	crack.global_position = Vector3.ZERO
	# not mercy, not approval -- the game simply holds the god off your
	# back while the sky performs, because getting smacked mid-ceremony
	# is bad theater. He is not glad. He is just not allowed.
	Game.god_restrain(400.0 if linger else 34.0)
	var cktw := create_tween()
	_sky_tweens.append(cktw)
	cktw.tween_method(func(v: float) -> void:
		if is_instance_valid(crack):
			ckmat.set_shader_parameter("fade", v), 0.0, 1.0, 0.1)
	# SHATTERED GLASS, on its own fuse: immediately by default, or
	# delayed so the burst lands after whatever deserves to go first
	var skyp := Node3D.new()
	skyp.add_to_group("mono_sky")
	main.add_child(skyp)
	skyp.global_position = Vector3.ZERO
	_skyfx.append(skyp)
	# NO boundary-glass triangles here: those are pieces of the actual
	# barrier and only the EIGHTH breaks it -- if link one shed them,
	# the lore would have the universe half-won at yellow. Links shed
	# only their falling glass rain (pink plenty, cyan tons).
	if burst_delay > 0.0:
		var bdt := skyp.create_tween()
		bdt.tween_interval(burst_delay)
		bdt.tween_callback(_sky_fall.bind(skyp, col, stage))
	else:
		_sky_fall(skyp, col, stage)
	var wheel := skyp.create_tween().set_loops()
	wheel.tween_property(skyp, "rotation:y", TAU, 480.0).as_relative()
	# lifecycle: demo = 30s and gone; the real thing lingers six minutes
	var hold := 26.0 if linger else 4.0
	var fade9 := 360.0 if linger else 24.0
	var life := create_tween()
	_sky_tweens.append(life)
	life.tween_interval(hold)
	life.tween_callback(func() -> void:
		var f2 := create_tween()
		_sky_tweens.append(f2)
		f2.tween_method(func(v: float) -> void:
			if is_instance_valid(crack):
				ckmat.set_shader_parameter("fade", v), 1.0, 0.0, fade9)
		pass)   # the shard burst fades itself; only the cracks linger
	life.tween_interval(fade9 + 2.0)
	life.tween_callback(func() -> void:
		for tw9 in _sky_tweens:
			if tw9 != null and (tw9 as Tween).is_valid():
				(tw9 as Tween).kill()
		_sky_tweens.clear()
		if is_instance_valid(crack):
			crack.queue_free()
		if is_instance_valid(skyp):
			skyp.queue_free()
		_skyfx.clear())
	return ckmat

## The cracked sky follows you like a skybox.
func tick(pos: Vector3) -> void:
	# the cracked sky follows you like a skybox
	for fx in _skyfx:
		if is_instance_valid(fx):
			(fx as Node3D).global_position = pos
