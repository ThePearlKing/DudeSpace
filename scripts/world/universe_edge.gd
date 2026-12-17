class_name UniverseEdge
extends WorldPart
## The end of the universe: boundary lattice, the white, the dark, and what pushes back.

var main: Main

var _threw_back: bool = false
var _outside_white := false
var _void_amb: AudioStreamPlayer = null
var _dark_amb: AudioStreamPlayer = null
var _outzone := 0    # 0 universe · 1 white zone · 2 the dark
var _wcut := 0       # white-edge cutscene: 0 idle · 1 losing · 2 winning
var _wcut_t := 0.0
var _wcut_r: Rocket = null
var _wcut_p0 := Vector3.ZERO
var _wall_fx_t := 0.0
var _boundary_mesh: Node3D = null
var _boundary_mat: ShaderMaterial = null
var _boundary_fade_mats: Array = []
var _void_shells: Array = []   # white shell + star ball: outside-only

## The EDGE OF THE UNIVERSE, visible when you get close: a red warning
## lattice that fades in over the last 2km before the god throws you
## back. Inward faces only.
func _build_boundary() -> void:
	# THE BROKEN SCAFFOLD: ~300 real triangle plates scattered over the
	# boundary sphere -- each one a thin wire OUTLINE, spaced apart,
	# and TILTED on its own axis (many leaning inward off the shell
	# entirely). Not a pattern on a sphere: actual shattered geometry.
	_boundary_mesh = Node3D.new()
	main.add_child(_boundary_mesh)
	_boundary_mesh.global_position = Vector3.ZERO
	_boundary_mesh.visible = Game.monolith_stage >= 8
	var rngb := RandomNumberGenerator.new()
	rngb.seed = 6180
	var mats: Array = []
	for c9 in [Color(0.20, 0.55, 1.0), Color(0.45, 0.30, 1.0),
			Color(0.4, 0.95, 1.0)]:
		var m9 := StandardMaterial3D.new()
		m9.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m9.albedo_color = Color(c9.r, c9.g, c9.b, 0.12)
		m9.emission_enabled = true
		m9.emission = c9
		m9.emission_energy_multiplier = 1.1
		mats.append(m9)
		_boundary_fade_mats.append(m9)
	# TWO shells of shards, Astroneer-artifact style: the sky fills with
	# tilted glowing triangles at two depths, each drifting on a clock
	# so slow you feel it more than see it
	for layer9 in 2:
		var N9 := 380 if layer9 == 0 else 260
		var lrad := (Universe.BOUNDARY - 900.0) if layer9 == 0 \
			else (Universe.BOUNDARY - 7500.0)
		var side := Universe.BOUNDARY * (0.052 if layer9 == 0 else 0.036)
		var ew := side * 0.03
		for i in N9:
			if rngb.randf() < 0.2:
				continue   # a broken shell has holes
			# fibonacci sphere point
			var ky := 1.0 - 2.0 * (float(i) + 0.5) / float(N9)
			var kr := sqrt(maxf(0.0, 1.0 - ky * ky))
			var kphi := PI * (1.0 + sqrt(5.0)) * float(i) + float(layer9) * 2.4
			var dir9 := Vector3(cos(kphi) * kr, ky, sin(kphi) * kr)
			var up9 := dir9
			var tx := up9.cross(Vector3(0, 1, 0))
			if tx.length() < 0.01:
				tx = up9.cross(Vector3(1, 0, 0))
			tx = tx.normalized()
			var tz := tx.cross(up9).normalized()
			var plate := Node3D.new()
			_boundary_mesh.add_child(plate)
			plate.global_position = dir9 * lrad
			plate.global_transform.basis = Basis(tx, up9, tz).orthonormalized()
			# the SHATTER: spin in plane, then LEAN -- up to 40 degrees,
			# biased inward: plates hang off the shell like broken glass
			plate.rotate_object_local(Vector3(0, 1, 0), rngb.randf() * TAU)
			var lean := deg_to_rad(rngb.randf_range(6.0, 40.0)) \
				* (-1.0 if rngb.randf() < 0.65 else 1.0)
			plate.rotate_object_local(Vector3(1, 0, 0), lean)
			# the DRIFT: each shard turns on its own normal, minutes per
			# revolution -- alive, never wobbling
			var dtw := plate.create_tween().set_loops()
			dtw.tween_property(plate, "rotation:y", TAU
				* (1.0 if rngb.randf() < 0.5 else -1.0),
				rngb.randf_range(200.0, 420.0)).as_relative()
			# wire-outline triangle: three thin bars, vertex up
			var mat9: StandardMaterial3D = mats[i % mats.size()]
			var vA := Vector3(0, 0, -side * 0.577)
			var vB := Vector3(-side * 0.5, 0, side * 0.289)
			var vC := Vector3(side * 0.5, 0, side * 0.289)
			for pr9 in [[vA, vB], [vB, vC], [vC, vA]]:
				var pa9: Vector3 = pr9[0]
				var pb9: Vector3 = pr9[1]
				var bar9 := MeshInstance3D.new()
				var bm9 := BoxMesh.new()
				bm9.size = Vector3(ew, ew, pa9.distance_to(pb9))
				bar9.mesh = bm9
				bar9.material_override = mat9
				plate.add_child(bar9)
				bar9.position = (pa9 + pb9) * 0.5
				bar9.look_at_from_position(bar9.global_position,
					plate.to_global(pb9), plate.global_transform.basis.y)
				bar9.extra_cull_margin = 999999.0
	# THE VOID ARCHITECTURE -- no overlays, only real geometry, so
	# depth sorting can never draw anything over a planet:
	# 1. a WHITE SHELL far outside everything (inward faces): the void's
	#    backdrop in every direction.
	# 2. a BLACK STAR BALL sitting exactly at the boundary (inward
	#    faces): from inside it IS the starry sky; from outside its far
	#    inner wall is a disc of night with stars, exactly where the
	#    universe is, with every planet drawn in FRONT of it by plain
	#    depth. Nothing curves around anything.
	var wshell := MeshInstance3D.new()
	var wsm := SphereMesh.new()
	wsm.radius = Universe.BOUNDARY * 1.5
	wsm.height = wsm.radius * 2.0
	wsm.radial_segments = 48
	wsm.rings = 24
	wshell.mesh = wsm
	var bshell := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = Universe.BOUNDARY * 4.0   # SUPER big: 285km of dark
	bsm.height = bsm.radius * 2.0
	bsm.radial_segments = 48
	bsm.rings = 24
	bshell.mesh = bsm
	var bkmat := StandardMaterial3D.new()
	bkmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bkmat.albedo_color = Color(0, 0, 0)
	bkmat.cull_mode = BaseMaterial3D.CULL_FRONT
	bshell.material_override = bkmat
	bshell.extra_cull_margin = 999999.0
	bshell.visible = false
	_void_shells.append(bshell)
	main.add_child(bshell)
	bshell.global_position = Vector3.ZERO
	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(1, 1, 1)
	wmat.cull_mode = BaseMaterial3D.CULL_FRONT
	wshell.material_override = wmat
	wshell.extra_cull_margin = 999999.0
	# OUTSIDE-ONLY: from inside, the sky must be the real infinite
	# starfield skybox -- never a wall the god can stand in front of
	wshell.visible = false
	_void_shells.append(wshell)
	main.add_child(wshell)
	wshell.global_position = Vector3.ZERO
	var starball := MeshInstance3D.new()
	var sbm := SphereMesh.new()
	sbm.radius = Universe.BOUNDARY - 200.0
	sbm.height = sbm.radius * 2.0
	sbm.radial_segments = 64
	sbm.rings = 32
	starball.mesh = sbm
	var ssh := Shader.new()
	ssh.code = """
shader_type spatial;
render_mode unshaded, cull_front;
varying vec3 vn;
void vertex(){ vn = normalize(VERTEX); }
float h31(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void fragment(){
	vec3 n = normalize(vn);
	vec3 cell = floor(n * 240.0);
	float star = step(0.9974, h31(cell));
	float tw = 0.6 + 0.4 * sin(TIME * (1.0 + h31(cell + 1.0) * 3.0)
		+ h31(cell + 2.0) * 6.28);
	ALBEDO = vec3(0.002, 0.003, 0.006) + vec3(1.0) * star * tw;
	EMISSION = vec3(0.9, 0.95, 1.0) * star * tw * 0.7;
}
"""
	var smt := ShaderMaterial.new()
	smt.shader = ssh
	starball.material_override = smt
	starball.extra_cull_margin = 999999.0
	starball.visible = false
	_void_shells.append(starball)
	main.add_child(starball)
	starball.global_position = Vector3.ZERO

## the sound of the space OUTSIDE space: a vast slow choir that was
## here before the universe and will be here after. Detuned voice
## pairs beating against each other, a sub swell breathing underneath,
## and a thin silver shimmer far above.
func _void_ambience() -> AudioStreamWAV:
	var rate := 22050
	var secs := 14.0
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ts := float(i) / float(rate)
		var v := 0.0
		# the choir: four voice-pairs, each pair detuned a few cents so
		# they BEAT slowly -- the classic endless-holy sound
		for vp in [[110.0, 0.09], [165.0, 0.07], [220.0, 0.06], [275.0, 0.05]]:
			var fq: float = vp[0]
			var amp: float = vp[1]
			# the detuned twin must land on an INTEGER cycle count per
			# loop or the seam clicks -- quantize it to the loop length
			var fq2: float = round(fq * 1.006 * secs) / secs
			var breathe := 0.6 + 0.4 * sin(TAU * ts / 14.0
				+ fq * 0.013)
			v += (sin(TAU * fq * ts) + sin(TAU * fq2 * ts)) \
				* amp * 0.5 * breathe
		# the sub swell: the void inhaling
		v += 0.10 * sin(TAU * (578.0 / secs) * ts) * (0.5 + 0.5 * sin(TAU * ts / 7.0))
		# silver shimmer, barely there
		v += 0.018 * sin(TAU * 1760.0 * ts + 3.0 * sin(TAU * ts / 7.0)) \
			* (0.5 + 0.5 * sin(TAU * ts / 7.0 + 2.0))
		var s9 := int(clampf(v, -1.0, 1.0) * 32000.0)
		data[i * 2] = s9 & 0xFF
		data[i * 2 + 1] = (s9 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav

## the sound the universe makes when its god understands the sky is
## gone: one immense chord -- a dark open stack with bells ringing over
## it, swelling for two seconds and dying for ten. Nothing loops.
## crossfade the outer ambiences to match _outzone: the holy choir
## belongs to the white; past it, something deeper and calmer
func _set_out_ambience() -> void:
	if _outzone == 1:
		if _void_amb == null:
			_void_amb = AudioStreamPlayer.new()
			_void_amb.stream = _void_ambience()
			_void_amb.volume_db = -60.0
			main.add_child(_void_amb)
		if not _void_amb.playing:
			_void_amb.play()
		var vt := create_tween()
		vt.tween_property(_void_amb, "volume_db", -7.0, 3.0)
	elif _void_amb != null and _void_amb.playing:
		var vt2 := create_tween()
		vt2.tween_property(_void_amb, "volume_db", -60.0, 2.5)
		vt2.tween_callback(_void_amb.stop)
	if _outzone == 2:
		if _dark_amb == null:
			_dark_amb = AudioStreamPlayer.new()
			_dark_amb.stream = _dark_ambience()
			_dark_amb.volume_db = -60.0
			main.add_child(_dark_amb)
		if not _dark_amb.playing:
			_dark_amb.play()
		var dt := create_tween()
		dt.tween_property(_dark_amb, "volume_db", -5.0, 4.0)
	elif _dark_amb != null and _dark_amb.playing:
		var dt2 := create_tween()
		dt2.tween_property(_dark_amb, "volume_db", -60.0, 2.5)
		dt2.tween_callback(_dark_amb.stop)

## the white-edge cutscene, both endings. The ship strains, the force
## answers. Weak engines get walked home; the nuclear one wins.
func _drive_edge_cutscene(delta: float) -> void:
	var r := _wcut_r
	if r == null or not is_instance_valid(r) or not r.piloted:
		if r != null and is_instance_valid(r):
			r.force_locked = false
			r._cine_shake = 0.0
			r._cine_fov = 0.0
		_wcut = 0
		_wcut_r = null
		return
	Game.timewarp = 1.0   # no fast-forwarding the hand
	_wcut_t += delta
	var t9 := _wcut_t
	var out9 := _wcut_p0.normalized()
	if _wcut == 1:
		# LOSING: 5s pinned at the edge, engines screaming into a hand
		# that does not care -- then flung the whole way home, easing
		# out so the arrival is gentle
		if t9 < 5.0:
			r._cine_shake = 0.12 + t9 * 0.14
			r._cine_fov = t9 * 2.4
			r.vel = r.vel.lerp(Vector3.ZERO, delta * 2.2)
			r.global_position = r.global_position.lerp(_wcut_p0, delta * 2.0)
			if fmod(t9, 1.1) < delta:
				Sfx.play("rumble", -10.0 + t9)
		elif t9 < 14.0:
			var k9 := (t9 - 5.0) / 9.0
			var e9 := k9 * k9 * (3.0 - 2.0 * k9)
			var tgt := Game.spawn_pos + Game.spawn_up * 60.0
			r.global_position = _wcut_p0.lerp(tgt, e9)
			r.vel = (tgt - _wcut_p0) * (6.0 * k9 * (1.0 - k9)) / 9.0
			r._cine_shake = maxf(0.05, 0.8 * (1.0 - k9))
			r._cine_fov = maxf(0.0, 12.0 * (1.0 - k9))
		else:
			r.vel = Vector3.ZERO
			r.force_locked = false
			r._cine_shake = 0.0
			r._cine_fov = 0.0
			if main._hud:
				main._hud.flash("the white zone refused you. all the way home.")
			var nt9 := create_tween()
			nt9.tween_interval(3.4)
			nt9.tween_callback(func() -> void:
				if main._hud:
					main._hud.flash("NUCLEAR ENGINE available -- Rocket 2.0 ship part, bought with uranium. it can win."))
			_wcut = 0
			_wcut_r = null
	else:
		# WINNING: eight seconds of escalating violence -- shake
		# climbing, rumbles arriving faster and louder -- and then the
		# NUCLEAR ENGINE simply wins
		if t9 < 8.0:
			r._cine_shake = 0.15 + t9 * 0.22
			r._cine_fov = t9 * 3.2
			r.vel = r.vel.lerp(Vector3.ZERO, delta * 1.6)
			r.global_position = r.global_position.lerp(_wcut_p0, delta * 1.6)
			if fmod(t9, maxf(0.25, 1.0 - t9 * 0.09)) < delta:
				Sfx.play("rumble", -12.0 + t9 * 1.3)
		else:
			r.edge_won = true
			Game.white_beaten = true
			_white_force_break(r.global_position)
			r.force_locked = false
			r._cine_shake = 0.0
			r._cine_fov = 0.0
			r.vel = out9 * 1500.0
			Sfx.play("warp", -2.0)
			Sfx.play("nuke", -20.0)
			if main._hud:
				main._hud.flash("THE NUCLEAR ENGINE WINS. THE DARK IS YOURS.")
			_wcut = 0
			_wcut_r = null

## the moment the nuclear engine wins: the invisible force becomes
## VISIBLE for one second -- a vast white membrane flashing across the
## whole edge -- then it tears at the breach and dies. Disabled, shown.
func _white_force_break(at: Vector3) -> void:
	# 1. the membrane: the entire force-sphere lights up and bleeds out
	var mem := MeshInstance3D.new()
	var msm := SphereMesh.new()
	msm.radius = Universe.BOUNDARY * 1.47
	msm.height = msm.radius * 2.0
	msm.radial_segments = 48
	msm.rings = 24
	mem.mesh = msm
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.albedo_color = Color(1, 1, 1, 0.0)
	mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mem.material_override = mmat
	mem.extra_cull_margin = 999999.0
	main.add_child(mem)
	mem.global_position = Vector3.ZERO
	var mt := mem.create_tween()
	mt.tween_property(mmat, "albedo_color:a", 0.22, 0.15)
	mt.tween_property(mmat, "albedo_color:a", 0.0, 2.6)
	mt.tween_callback(mem.queue_free)
	# 2. the tear: two shock rings blasting outward from the breach
	var rd := at.normalized()
	var rb := main._basis_from_up(rd)
	for k9 in 2:
		var ring := MeshInstance3D.new()
		var tm9 := TorusMesh.new()
		tm9.inner_radius = 0.9
		tm9.outer_radius = 1.0
		ring.mesh = tm9
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(1, 1, 1, 0.85)
		rmat.emission_enabled = true
		rmat.emission = Color(1, 1, 1)
		rmat.emission_energy_multiplier = 2.0
		ring.material_override = rmat
		ring.extra_cull_margin = 999999.0
		main.add_child(ring)
		ring.global_transform = Transform3D(rb, at)
		ring.scale = Vector3.ONE * 40.0
		var rt9 := ring.create_tween()
		rt9.tween_interval(0.12 * float(k9))
		rt9.tween_property(ring, "scale",
			Vector3.ONE * (5200.0 - 1600.0 * float(k9)), 2.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rt9.parallel().tween_property(rmat, "albedo_color:a", 0.0, 2.2)
		rt9.tween_callback(ring.queue_free)
	# 3. torn scraps of the force, fleeing the hole
	var srng := RandomNumberGenerator.new()
	srng.seed = 777
	for i in 26:
		var sc := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(srng.randf_range(60.0, 180.0),
			srng.randf_range(60.0, 200.0), 4.0)
		sc.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(1, 1, 1, 0.8)
		sc.material_override = smat
		sc.extra_cull_margin = 999999.0
		main.add_child(sc)
		sc.global_position = at
		sc.rotation = Vector3(srng.randf() * TAU, srng.randf() * TAU, 0)
		var dirn := (rd + Vector3(srng.randf_range(-0.9, 0.9),
			srng.randf_range(-0.9, 0.9),
			srng.randf_range(-0.9, 0.9))).normalized()
		var st9 := sc.create_tween()
		st9.tween_property(sc, "global_position",
			at + dirn * srng.randf_range(1500.0, 4200.0),
			srng.randf_range(1.4, 2.6)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		st9.parallel().tween_property(smat, "albedo_color:a", 0.0,
			srng.randf_range(1.4, 2.6))
		st9.tween_callback(sc.queue_free)
	if main._hud:
		var ft9 := create_tween()
		ft9.tween_interval(2.2)
		ft9.tween_callback(func() -> void:
			if main._hud:
				main._hud.flash("the force at the edge is BROKEN. it will not push anyone again"))

func _dark_ambience() -> AudioStreamWAV:
	var rate := 22050
	var secs := 16.0
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ts := float(i) / float(rate)
		var v := 0.0
		# deep drone pair, barely detuned -- an octave up from where it
		# was: 37Hz was felt, not heard. 74Hz is a voice.
		v += 0.16 * sin(TAU * (1176.0 / secs) * ts) \
			* (0.6 + 0.4 * sin(TAU * ts / 16.0))
		v += 0.14 * sin(TAU * (1184.0 / secs) * ts)
		v += 0.08 * sin(TAU * (2352.0 / secs) * ts) \
			* (0.6 + 0.4 * sin(TAU * ts / 16.0 + 1.3))
		# a soft open fifth far above: vast, calm, empty -- not evil
		v += 0.05 * sin(TAU * (3520.0 / secs) * ts) \
			* (0.5 + 0.5 * sin(TAU * ts / 8.0))
		v += 0.04 * sin(TAU * (5280.0 / secs) * ts) \
			* (0.5 + 0.5 * sin(TAU * ts / 8.0 + 2.1))
		var s9 := int(clampf(v, -1.0, 1.0) * 32000.0)
		data[i * 2] = s9 & 0xFF
		data[i * 2 + 1] = (s9 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav

func _god_chord() -> AudioStreamWAV:
	var rate := 22050
	var secs := 12.0
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ts := float(i) / float(rate)
		var env := pow(minf(ts / 2.2, 1.0), 1.6) \
			* exp(-maxf(ts - 2.2, 0.0) * 0.38)
		var v := 0.0
		for pt in [[73.42, 0.20], [110.0, 0.16], [146.83, 0.13],
				[174.61, 0.10], [220.0, 0.08]]:
			var f0: float = pt[0]
			var a0: float = pt[1]
			var vib := 1.0 + 0.004 * sin(TAU * 4.5 * ts + f0)
			v += sin(TAU * f0 * vib * ts) * a0
			v += sin(TAU * f0 * 2.0 * vib * ts) * a0 * 0.35
		v += 0.10 * sin(TAU * 587.3 * ts) * exp(-ts * 0.9)
		v += 0.07 * sin(TAU * 987.8 * ts) * exp(-ts * 1.3)
		v += 0.05 * sin(TAU * 1567.9 * ts) * exp(-ts * 1.7)
		v *= env
		var s9 := int(clampf(v, -1.0, 1.0) * 32000.0)
		data[i * 2] = s9 & 0xFF
		data[i * 2 + 1] = (s9 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

## Everything that happens because of how far out you are.
func tick(delta: float, pos: Vector3) -> void:
	# --- universe edge: the god throws you back in (an unholy act) ---
	# pocket dimensions live OUTSIDE the map on purpose -- the god only
	# polices real space, not the sponge/temples
	# the white/starry split is pure GEOMETRY now (star ball inside the
	# boundary, white shell outside) -- position only decides the choir
	if Game.zone == "":
		var zr9 := pos.length()
		var wr9 := Universe.BOUNDARY * 1.5
		# three zones, hysteresis on both lines: universe / white / dark
		var zprev9 := _outzone
		if _outzone == 0 and zr9 > Universe.BOUNDARY + 50.0:
			_outzone = 1
		elif _outzone == 1 and zr9 < Universe.BOUNDARY - 50.0:
			_outzone = 0
		elif _outzone == 1 and zr9 > wr9 + 100.0:
			_outzone = 2
		elif _outzone == 2 and zr9 < wr9 - 100.0:
			_outzone = 1
		if _outzone != zprev9:
			_set_out_ambience()
		# THE WALL AT THE END OF THE DARK: 3.9x the boundary. Hitting it
		# is an EVENT: thud, flash, shake, bounce.
		var lim9 := Universe.BOUNDARY * 3.9
		_wall_fx_t = maxf(0.0, _wall_fx_t - delta)
		if zr9 > lim9:
			var an9 := main._active_node()
			if an9 != null:
				var rd9: Vector3 = pos.normalized()
				(an9 as Node3D).global_position = rd9 * lim9
				if an9 is Rocket:
					an9.vel = (an9.vel as Vector3).bounce(rd9) * 0.25
					an9._cine_shake = maxf(an9._cine_shake, 0.9)
				elif "velocity" in an9:
					an9.velocity = (an9.velocity as Vector3) \
						.bounce(rd9) * 0.25
				if _wall_fx_t <= 0.0:
					_wall_fx_t = 1.2
					Sfx.play("rumble", -2.0)
					Sfx.play("hurt", -14.0)
					if main.sky._env_ref != null:
						var wtw9 := create_tween()
						wtw9.tween_property(main.sky._env_ref,
							"glow_intensity", 3.4, 0.08)
						wtw9.tween_property(main.sky._env_ref,
							"glow_intensity", 1.9, 0.7)
					if main._hud:
						main._hud.flash("the dark ends here.")
		var outside := _outzone >= 1
		if outside != _outside_white:
			_outside_white = outside
			for sh9 in _void_shells:
				(sh9 as Node3D).visible = outside
			if main.sky._env_ref != null:
				main.sky._env_ref.glow_intensity = 1.9 if outside else 0.8
				main.sky._env_ref.glow_bloom = 0.5 if outside else 0.25
		# THE EDGE OF THE WHITE: nothing weaker than a nuclear engine
		# leaves -- until the day one WINS. After that first full
		# escape the white zone stops pushing anybody, forever.
		if _wcut == 0 and not Game.white_beaten \
				and zr9 > Universe.BOUNDARY * 1.44:
			if Game.mode == Game.Mode.IN_ROCKET:
				var rr9: Rocket = null
				for rrr in get_tree().get_nodes_in_group("rocket"):
					if rrr is Rocket and rrr.piloted:
						rr9 = rrr
						break
				if rr9 != null and not rr9.edge_won:
					_wcut = 2 if rr9.nuclear else 1
					Game.timewarp = 1.0   # cutscenes run in real time
					_wcut_t = 0.0
					_wcut_r = rr9
					_wcut_p0 = rr9.global_position
					rr9.force_locked = true
					Sfx.play("rumble", -6.0)
					if main._hud:
						main._hud.flash("SOMETHING PUSHES BACK")
			elif main._player != null and Game.mode == Game.Mode.ON_FOOT:
				# on foot the force just leans you home, no ceremony
				main._player.velocity -= pos.normalized() * 80.0 * delta
		if _wcut > 0:
			_drive_edge_cutscene(delta)

	# the edge RESISTS first: over the last 1200m the boundary shoves
	# you back toward the center, harder the closer you get. Integrated,
	# the field stops anything slower than ~140 m/s -- come in hot
	# (overdrive, hyperdrive, a good burn) and you punch through to
	# meet the ME. Unless the sky is broken; then it is just space.
	if Game.zone == "" and Game.monolith_stage < 8:
		var edge_d := Universe.BOUNDARY - pos.length()
		if edge_d < 1200.0:
			var node0 := main._active_node()
			if node0 != null and "velocity" in node0:
				var push := clampf(1.0 - edge_d / 1200.0, 0.0, 1.0)
				node0.velocity += -pos.normalized() * push * push * 25.0 \
					* get_physics_process_delta_time()
	if Game.zone == "" and pos.length() > Universe.BOUNDARY \
			and Game.monolith_stage < 8:
		# crossing the edge ANGERS the god -- but the colossal hand only
		# comes when he is already SUPER angry. Once you are OUT, space
		# itself lets you be: no shove follows you (leaving your rocket
		# out there used to catapult you home), only the wrath ledger
		# and, eventually, the hand.
		var node := main._active_node()
		if not _threw_back:
			_threw_back = true
			Game.anger(15.0)
			if Game.wrath >= 70.0 and node != null \
					and Game.playtime >= Game.god_restrained_until:
				var gh := GodHand.new()
				main.add_child(gh)
				gh.begin(node, Vector3.ZERO)
				if main._hud:
					main._hud.flash("the god hurls you back. the sky is not broken yet")
	else:
		_threw_back = false
