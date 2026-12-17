class_name PlanetBuilder
extends WorldPart
## Turns a Universe.Body into ground you can stand on.

var main: Main

var _eughe: Eughe = null

func _build_body(b) -> void:
	if b.kind == "torus":
		_build_torus(b)
		return
	var p := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = b.radius
	sm.height = b.radius * 2.0
	sm.radial_segments = 48
	sm.rings = 28
	mi.mesh = sm
	mi.material_override = main.looks._planet_material(b.kind, b.color, b.name)
	p.add_child(mi)
	main.sky._register_planet_lod(b, mi)
	var col := CollisionShape3D.new()
	var hole_specs: Array = []   # [dir, cut radius in metres]
	if main.mines.MINE_DIRS.has(b.name):
		hole_specs.append([main.mines.MINE_DIRS[b.name], 4.8])
	if main.COLONY_DIRS.has(b.name):
		hole_specs.append([main.COLONY_DIRS[b.name], 4.8])
	if b.name == "Big Computer":
		hole_specs.append([main.MAINFRAME_DIR, 4.8])
	if hole_specs.size() > 0:
		# Holed planet (mine mouths, colony mouths): BOTH the collider and
		# the VISIBLE mesh are a shell with every mouth cut out.
		# cut holes of near-CONSTANT radius regardless of planet size
		# (a fixed angle made huge walk-through gaps on big planets)
		for hs in hole_specs:
			hs.append(cos(float(hs[1]) / b.radius))
		var faces := sm.get_faces()
		var kept := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var centroid := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
			var cn := centroid.normalized()
			var cut := false
			for hs in hole_specs:
				if cn.dot(hs[0]) > float(hs[2]):
					cut = true
					break
			if cut:
				continue   # cut this mouth
			kept.append(faces[i])
			kept.append(faces[i + 1])
			kept.append(faces[i + 2])
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(kept)
		col.shape = shape
		mi.mesh = _mesh_from_faces(kept)   # visual hole matches
	else:
		var cs := SphereShape3D.new()
		# ocean worlds: the WATER has no collider -- you sink through the
		# whole sea until the sand floor catches you
		cs.radius = b.radius * 0.62 if b.kind == "ocean" else b.radius
		col.shape = cs
	if b.kind == "ocean":
		# the SAND FLOOR: a real opaque seabed where the collider lives
		var sand := MeshInstance3D.new()
		var sam := SphereMesh.new()
		sam.radius = b.radius * 0.625
		sam.height = sam.radius * 2.0
		sam.radial_segments = 48
		sam.rings = 24
		sand.mesh = sam
		sand.material_override = main.looks._rocky_material(Color("#cbb475"), 0.0, 5.0)
		p.add_child(sand)
		# CLOUDS: a thin drifting shell over the water
		var cl9 := MeshInstance3D.new()
		var clm9 := SphereMesh.new()
		clm9.radius = b.radius * 1.13
		clm9.height = clm9.radius * 2.0
		clm9.radial_segments = 48
		clm9.rings = 24
		cl9.mesh = clm9
		var csh9 := Shader.new()
		csh9.code = "shader_type spatial;\nrender_mode cull_disabled;\n" \
			+ preload("res://scripts/ui/title.gd")._TP_NOISE + """
void fragment(){
	vec3 n = normalize(vn);
	float cv = fbm(n * 5.0 + vec3(TIME * 0.012, 0.0, TIME * 0.007));
	float cl = smoothstep(0.52, 0.72, cv);
	ALBEDO = vec3(0.96, 0.98, 1.0);
	ALPHA = cl * 0.75;
	ROUGHNESS = 1.0;
}
"""
		var cmt9 := ShaderMaterial.new()
		cmt9.shader = csh9
		cmt9.render_priority = 2   # clouds draw AFTER the water: no
								   # transparency-sort flicker with it
		cl9.material_override = cmt9
		p.add_child(cl9)
	if b.kind == "ocean":
		# FISHIES: thirty of them, orbiting the deep on their own tilted
		# rings, nose-first, forever
		var frng := RandomNumberGenerator.new()
		frng.seed = 4242
		for fi9 in 30:
			var pivot := Node3D.new()
			p.add_child(pivot)
			pivot.rotation = Vector3(frng.randf() * TAU, frng.randf() * TAU,
				frng.randf() * TAU)
			var fish9 := Node3D.new()
			pivot.add_child(fish9)
			var forb: float = b.radius * frng.randf_range(0.66, 0.96)
			fish9.position = Vector3(forb, 0, 0)
			var fcol9: Color = [Color("#ffcf40"), Color("#ff6a6a"),
				Color("#7df9ff"), Color("#66ff99"), Color("#ff66aa"),
				Color("#b388ff")][fi9 % 6]
			var fsc := frng.randf_range(0.8, 2.6)
			var fbody9 := MeshInstance3D.new()
			var fcm9 := CapsuleMesh.new()
			fcm9.radius = 0.14 * fsc
			fcm9.height = 0.8 * fsc
			fbody9.mesh = fcm9
			fbody9.rotation_degrees = Vector3(0, 0, 90)
			fbody9.scale = Vector3(1.0, 0.55, 1.0)
			fbody9.material_override = Destructible.make_material(fcol9, 1.1)
			fish9.add_child(fbody9)
			var ftail9 := MeshInstance3D.new()
			var ftm9 := BoxMesh.new()
			ftm9.size = Vector3(0.05, 0.3, 0.3) * fsc
			ftail9.mesh = ftm9
			ftail9.position = Vector3(0.5 * fsc, 0, 0)
			ftail9.rotation_degrees = Vector3(0, 90, 0)
			ftail9.material_override = Destructible.make_material(
				fcol9.darkened(0.2), 0.9)
			fish9.add_child(ftail9)
			# swim: the pivot turns forever; nose leads (-X of orbit)
			fish9.rotation_degrees = Vector3(0, 180, 0)
			var ftw := pivot.create_tween().set_loops()
			ftw.tween_property(pivot, "rotation:y", TAU,
				frng.randf_range(70.0, 220.0) / fsc).as_relative()
	if b.kind == "ocean":
		# MEGAFAUNA: three big things share the deep with the fishies
		var mrng := RandomNumberGenerator.new()
		mrng.seed = 777
		# 1. THE WHALE: twenty meters of slow blue patience
		var wpiv := Node3D.new()
		p.add_child(wpiv)
		wpiv.rotation = Vector3(0.4, 1.1, 0.2)
		var whale9 := Node3D.new()
		wpiv.add_child(whale9)
		whale9.position = Vector3(b.radius * 0.8, 0, 0)
		whale9.rotation_degrees = Vector3(0, 180, 0)
		var wb9 := MeshInstance3D.new()
		var wcm9 := CapsuleMesh.new()
		wcm9.radius = 3.4
		wcm9.height = 20.0
		wb9.mesh = wcm9
		wb9.rotation_degrees = Vector3(0, 0, 90)
		wb9.scale = Vector3(1.0, 0.7, 1.0)
		wb9.material_override = Destructible.make_material(Color("#3a6fae"), 0.8)
		whale9.add_child(wb9)
		var wbe9 := MeshInstance3D.new()
		var wbc9 := CapsuleMesh.new()
		wbc9.radius = 2.2
		wbc9.height = 14.0
		wbe9.mesh = wbc9
		wbe9.rotation_degrees = Vector3(0, 0, 90)
		wbe9.position = Vector3(0.8, -1.6, 0)
		wbe9.material_override = Destructible.make_material(Color("#cfd8e2"), 0.6)
		whale9.add_child(wbe9)
		var wt9 := MeshInstance3D.new()
		var wtm9 := BoxMesh.new()
		wtm9.size = Vector3(0.5, 0.6, 6.4)
		wt9.mesh = wtm9
		wt9.position = Vector3(11.6, 0, 0)
		wt9.material_override = Destructible.make_material(Color("#2a5288"), 0.7)
		whale9.add_child(wt9)
		var wtw9 := wpiv.create_tween().set_loops()
		wtw9.tween_property(wpiv, "rotation:y", TAU, 420.0).as_relative()
		# 2. THE SERPENT: a fourteen-segment arc snaking its own ring
		var spiv := Node3D.new()
		p.add_child(spiv)
		spiv.rotation = Vector3(1.9, 0.3, 0.8)
		for si9 in 14:
			var sseg := MeshInstance3D.new()
			var scm9 := CapsuleMesh.new()
			scm9.radius = 1.5 - 0.08 * float(si9)
			scm9.height = 4.6
			sseg.mesh = scm9
			sseg.material_override = Destructible.make_material(
				Color("#3a8f5a") if si9 % 2 == 0 else Color("#2a6f42"), 0.8)
			spiv.add_child(sseg)
			var sang: float = float(si9) * (4.2 / (b.radius * 0.74))
			var srad: float = b.radius * 0.74 + sin(float(si9) * 0.8) * 1.6
			sseg.position = Vector3(cos(sang) * srad, sin(float(si9) * 0.6) * 2.2,
				sin(sang) * srad)
			sseg.rotation.y = -sang + PI * 0.5
			sseg.rotation_degrees.x = 90.0
		var stw9 := spiv.create_tween().set_loops()
		stw9.tween_property(spiv, "rotation:y", -TAU, 240.0).as_relative()
		# 3. THE CROWN JELLY: a six-meter bell drifting the shallows
		var jpiv := Node3D.new()
		p.add_child(jpiv)
		jpiv.rotation = Vector3(2.6, 0.9, 1.4)
		var jelly9 := Node3D.new()
		jpiv.add_child(jelly9)
		jelly9.position = Vector3(b.radius * 0.9, 0, 0)
		var jb9 := MeshInstance3D.new()
		var jbm9 := SphereMesh.new()
		jbm9.radius = 3.0
		jbm9.height = 4.0
		jbm9.is_hemisphere = true
		jb9.mesh = jbm9
		var jmat9 := StandardMaterial3D.new()
		jmat9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		jmat9.albedo_color = Color(1.0, 0.5, 0.85, 0.4)
		jmat9.emission_enabled = true
		jmat9.emission = Color(1.0, 0.4, 0.8) * 0.5
		jb9.material_override = jmat9
		jelly9.add_child(jb9)
		for jt9 in 8:
			var tent9 := MeshInstance3D.new()
			var jtm9 := BoxMesh.new()
			jtm9.size = Vector3(0.16, 5.0, 0.16)
			tent9.mesh = jtm9
			tent9.position = Vector3(cos(TAU * float(jt9) / 8.0) * 1.7, -2.6,
				sin(TAU * float(jt9) / 8.0) * 1.7)
			tent9.material_override = Destructible.make_material(
				Color("#ff9ad9"), 0.7)
			jelly9.add_child(tent9)
		var jtw9 := jpiv.create_tween().set_loops()
		jtw9.tween_property(jpiv, "rotation:y", TAU, 520.0).as_relative()
	if b.kind != "gas":
		p.add_child(col)   # gas giants have NO surface. you fall in.
	else:
		col.free()   # orphaned colliders leak Jolt RIDs at exit
		# INSIDE a gas giant it is actually gas now: three nested haze
		# shells (backface) thicken toward a blind opaque core
		for gs9 in [[0.985, 0.45], [0.8, 0.75], [0.55, 1.0]]:
			var haze := MeshInstance3D.new()
			var hzm := SphereMesh.new()
			hzm.radius = b.radius * float(gs9[0])
			hzm.height = hzm.radius * 2.0
			hzm.radial_segments = 32
			hzm.rings = 16
			haze.mesh = hzm
			var hmat9 := StandardMaterial3D.new()
			hmat9.cull_mode = BaseMaterial3D.CULL_FRONT
			hmat9.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hmat9.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hmat9.albedo_color = Color(b.color.r, b.color.g, b.color.b,
				float(gs9[1]))
			haze.material_override = hmat9
			p.add_child(haze)
	p.set_meta("body_name", b.name)   # the apple cinematic needs to find these
	main.add_child(p)
	p.global_position = b.center
	b.node = p   # movers (Harold) drag their visuals along

	if b.kind in ["home", "life", "sand", "pi"]:
		_add_aurora(b)   # polar lights on the pretty planets
	if b.kind == "wireframe":
		main.looks._wireframe_overlay(p, sm)   # real polygon edges over a dark sphere
	if b.kind == "blackhole":
		_accretion(b)
	if b.kind == "sun":
		var ol := OmniLight3D.new()
		ol.light_energy = 4.0
		ol.omni_range = 4000.0
		ol.light_color = b.color.lerp(Color.WHITE, 0.25)   # blue stars glow blue
		p.add_child(ol)
		# corona: a licking rim of flame around the disc, always moving
		var cor := MeshInstance3D.new()
		var corm := SphereMesh.new()
		corm.radius = b.radius * 1.38
		corm.height = b.radius * 2.76
		corm.radial_segments = 48
		corm.rings = 24
		cor.mesh = corm
		var csh2 := Shader.new()
		csh2.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_back;\nvarying vec3 vn;\nuniform vec3 base : source_color;\n" \
			+ PlanetLooks._NOISE_GLSL + """
void vertex(){
	vn = NORMAL;
	VERTEX += NORMAL * (fbm(NORMAL * 3.0 + vec3(TIME * 0.3)) - 0.35) * length(VERTEX) * 0.22;
}
void fragment(){
	vec3 n = normalize(vn);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.3);
	float lick = fbm(n * 6.0 + vec3(0.0, TIME * 0.5, TIME * 0.3));
	ALBEDO = vec3(0.0);
	EMISSION = base * rim * (0.8 + lick * 2.6) * 3.8;
	ALPHA = clamp(rim * (0.45 + lick * 1.0), 0.0, 1.0);
}
"""
		var cmat2 := ShaderMaterial.new()
		cmat2.shader = csh2
		cmat2.set_shader_parameter("base", b.color)
		cor.material_override = cmat2
		p.add_child(cor)
		# rim fire: a billboard ring of flame that ALWAYS faces you --
		# transparent over the disc, so the fire lives only AROUND the
		# star, licking outward from its edge
		var fire := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(b.radius * 6.0, b.radius * 6.0)
		fire.mesh = fq
		var fsh := Shader.new()
		fsh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled;\nuniform vec3 base : source_color;\n" \
			+ PlanetLooks._NOISE_GLSL + """
void vertex(){
	// billboard: the quad turns to face every camera, always
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment(){
	vec2 pp = UV * 2.0 - 1.0;
	float r = length(pp);
	// seamless angular noise: sample on a circle so there's no wrap line
	vec3 np = vec3(pp.x / max(r, 0.001) * 2.0, pp.y / max(r, 0.001) * 2.0, r * 3.0 - TIME * 0.9);
	float lick = fbm(np) + fbm(np * 2.3 + 7.0) * 0.5;
	// flames: root at the disc edge (r=0.334), noisy tips reaching out
	float tip = 0.36 + lick * 0.4;
	float body = smoothstep(tip, 0.34, r);
	float hole = smoothstep(0.328, 0.345, r);   // NOTHING over the disc
	float a = body * hole;
	vec3 hot = mix(vec3(1.0, 0.95, 0.7), base, 0.35);
	vec3 cool = mix(vec3(1.0, 0.35, 0.05), base, 0.3);
	ALBEDO = vec3(0.0);
	EMISSION = mix(hot, cool, smoothstep(0.34, 0.75, r)) * a * 2.6;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
		var fmat2 := ShaderMaterial.new()
		fmat2.shader = fsh
		fmat2.set_shader_parameter("base", b.color)
		fire.material_override = fmat2
		p.add_child(fire)
		# the GLARE: a huge soft halo + four diffraction spikes, always
		# facing you. THIS is what makes it read as a star from anywhere
		# in the system instead of a glowing ball
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(b.radius * 16.0, b.radius * 16.0)
		halo.mesh = hq
		var hsh := Shader.new()
		hsh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 base : source_color;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment(){
	vec2 pp = UV * 2.0 - 1.0;
	float r = length(pp);
	// soft blinding core glow, wide falloff
	float glow = pow(clamp(1.0 - r, 0.0, 1.0), 3.5) * 2.2
		+ pow(clamp(1.0 - r, 0.0, 1.0), 9.0) * 3.0;
	// four glare spikes, slowly breathing
	float sp = 0.0;
	float breathe = 0.85 + 0.15 * sin(TIME * 0.7);
	sp += pow(max(0.0, 1.0 - abs(pp.y) * 26.0), 2.0) * max(0.0, 1.0 - abs(pp.x)) * breathe;
	sp += pow(max(0.0, 1.0 - abs(pp.x) * 26.0), 2.0) * max(0.0, 1.0 - abs(pp.y)) * breathe;
	vec3 col = mix(vec3(1.0), base, clamp(r * 1.6, 0.0, 0.85));
	float a = clamp(glow + sp * 0.9, 0.0, 1.0);
	ALBEDO = vec3(0.0);
	EMISSION = col * a * 2.2;
	ALPHA = a;
}
"""
		var hmat := ShaderMaterial.new()
		hmat.shader = hsh
		hmat.set_shader_parameter("base", b.color)
		halo.material_override = hmat
		p.add_child(halo)
	# Saturn + Uranus wear their rings (Uranus' famously sideways)
	if b.name in ["Saturn", "Uranus"]:
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = b.radius * 1.35
		rm.outer_radius = b.radius * 2.1
		ring.mesh = rm
		ring.scale = Vector3(1, 0.04, 1)   # squashed torus = flat ring disc
		var rmat := StandardMaterial3D.new()
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(0.9, 0.85, 0.7, 0.35) if b.name == "Saturn" \
			else Color(0.7, 0.9, 0.9, 0.25)
		rmat.emission_enabled = true
		rmat.emission = rmat.albedo_color
		rmat.emission_energy_multiplier = 0.4
		ring.material_override = rmat
		if b.name == "Uranus":
			ring.rotation_degrees = Vector3(0, 0, 82)   # rolls on its side
		else:
			ring.rotation_degrees = Vector3(12, 0, 0)
		p.add_child(ring)

	main.content._populate(b)

## Polar auroras: thin undulating light curtains LEVITATING high above
## each pole (like the real thing) -- green skirts, violet-red crowns,
## slow waves. Scales with the planet (and the world-size multiplier).
func _add_aurora(b) -> void:
	for pole in [1.0, -1.0]:
		for ring in [[0.34, 0.0], [0.24, 2.7]]:   # two curtains for depth
			var curtain := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = b.radius * float(ring[0])
			cm.bottom_radius = b.radius * float(ring[0]) * 1.06
			cm.height = b.radius * 0.12
			cm.cap_top = false
			cm.cap_bottom = false
			cm.radial_segments = 96
			cm.rings = 6
			curtain.mesh = cm
			var sh := Shader.new()
			sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float seed;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void vertex(){
	// the whole curtain slowly undulates like a ribbon in solar wind
	float a = UV.x * 6.28318;
	VERTEX.x += sin(a*3.0 + TIME*0.22 + seed) * 0.035 * length(VERTEX.xz);
	VERTEX.z += cos(a*2.0 - TIME*0.17 + seed) * 0.035 * length(VERTEX.xz);
	VERTEX.y += sin(a*4.0 + TIME*0.13 + seed*2.0) * 0.12 * abs(VERTEX.y);
}
void fragment(){
	float x = UV.x * 140.0;
	// vertical ray columns that drift and flicker slowly
	float col_id = floor(x);
	float r1 = h(vec2(col_id, seed));
	float ray = 0.25 + 0.75 * pow(0.5 + 0.5*sin(x*0.9 + TIME*(0.15+r1*0.2) + r1*6.28), 3.0);
	float v = UV.y;
	// bright thin base, long faint tail upward (curtain look)
	float band = smoothstep(0.0, 0.06, v) * pow(1.0 - v, 1.8);
	// real aurora colours: green skirt -> violet/red crown
	vec3 lowc = vec3(0.10, 0.95, 0.35);
	vec3 hic  = vec3(0.55, 0.15, 0.60);
	vec3 col = mix(lowc, hic, pow(v, 1.4));
	ALBEDO = col;
	ALPHA = band * ray * 0.22;
	EMISSION = col * band * ray * 2.2;
}"""
			var mat := ShaderMaterial.new()
			mat.shader = sh
			mat.set_shader_parameter("seed", randf() * 100.0 + float(ring[1]))
			curtain.material_override = mat
			main.add_child(curtain)
			# levitates ABOVE the surface, in the sky over the pole
			curtain.global_position = b.center + Vector3.UP * pole * (b.radius * 1.14)
			if pole < 0.0:
				curtain.rotation_degrees = Vector3(180, 0, 0)

## Rebuild a lit, UV-mapped mesh from raw triangle soup (used for the
## see-through mined-planet shells). Spherical UVs so surface shaders work.
func _mesh_from_faces(faces: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in faces.size():
		var v := faces[i]
		var n := v.normalized()
		st.set_normal(n)
		st.set_uv(Vector2(atan2(n.z, n.x) / TAU + 0.5, acos(clampf(n.y, -1.0, 1.0)) / PI))
		st.add_vertex(v)
	return st.commit()

## EUGHE, dressed. The core, the continents and the moon are built by
## the ordinary body loop; this is everything standing on them.
##
## The ice is the whole point of the core. Grey rock, and growing out of
## it a forest of rainbow scapes big enough to be weather: giants taller
## than the planet is wide, a canopy of mid spires under them and drifts
## of small ones across the ground, so that standing down there the sky
## is not sky -- it is ice, breathing, changing colour, all the way up.
##
## And one spike sharper and taller than any of them, with an Echegel on
## the end of it. He came off a continent edge about a mile up and his
## trajectory ended here, and the precision has never sat right.
func _build_eughe() -> void:
	var core = Universe.body_named("Eughe")
	if core != null:
		_build_ice_scape(core)
	# the continents are Eughe's terrain, so Eughe builds them -- they
	# are not in the body list for the planet loop to find
	for sh in Universe.eughe_shelves:
		_build_slime_continent(sh)
	var moon = Universe.body_named("Ex23 Florgus")
	if moon != null:
		# THE CORPSE. Nothing else is out here and nothing else ever was.
		var corpse := Echegel.new()
		corpse.dead = true
		corpse.setup("Ex23 Florgus", 99)
		main.add_child(corpse)
		var md := Vector3(0.24, 0.86, 0.45).normalized()
		corpse.global_transform = Transform3D(main._basis_from_up(md),
			moon.center + md * (moon.radius + 0.45))

## THE ICE SCAPES. Three tiers of them, dense enough to close over the
## sky, all sharing one breathing rainbow material.
func _build_ice_scape(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var ice := Eughe.ice_material()
	# [count, min height, max height, base radius as a fraction of height]
	#
	# PROPORTION. Four hundred and ninety-six of these at up to 96m on a
	# 58m planet, a tenth as wide as they were tall, turned Eughe into a
	# sea urchin -- and at ground level they were packed tightly enough
	# that the camera stood INSIDE one and the whole screen went the
	# colour of that crystal. A third as many, half as tall and three
	# times as thick: formations you walk among and look up through,
	# with ground between them.
	#
	# EVERY tier gets a collider. The small ones were left out to save
	# nodes and they are exactly the ones at head height, so the ice you
	# actually walk into was the ice you walked through.
	# GROUND COVERAGE IS THE CONSTRAINT, and it is easy to get wrong on a
	# world this small: Eughe's whole surface is about 42,000 square
	# metres. Eighteen giants at a 21m base carpet 60% of that on their
	# own, and the mid tier covered the rest -- there was nowhere to
	# stand that was not inside a crystal, which is why the ground view
	# was one flat sheet of whatever colour you were standing in.
	#
	# Ten giants at an 8m base cover about 5%. They are 1:6 tall to
	# wide, so they are shards rather than needles, and a fifty-metre
	# one twenty metres away still fills the sky -- which is the point.
	# Ninety percent of the ground stays walkable.
	# TALL AND MANY, ON SMALL FEET. What fills the sky from the ground is
	# how many crystal BODIES are overhead; what makes the place
	# unwalkable is how much of the ground their BASES take. Those are
	# different numbers, and the first version got them confused: 18
	# giants on 21m feet covered 60% of the planet. Thirty-two giants on
	# 8m feet cover 15%, and from down there it is a forest.
	var tiers := [[32, 42.0, 64.0, 0.16],
		[40, 14.0, 28.0, 0.20],
		[70, 3.0, 9.0, 0.28]]
	for tier in tiers:
		for i in int(tier[0]):
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1),
				rng.randf_range(-1, 1)).normalized()
			var h: float = rng.randf_range(float(tier[1]), float(tier[2]))
			var spike := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			# A CRYSTAL IS A PRISM. Six flat faces, a blunt faceted cap,
			# and sides that barely taper -- tapering to a point makes a
			# spine, and a planet covered in those is a sea urchin
			# whatever size you draw them.
			var br: float = h * float(tier[3]) * rng.randf_range(0.8, 1.2)
			cm.bottom_radius = br
			cm.top_radius = br * rng.randf_range(0.42, 0.72)
			cm.height = h
			cm.radial_segments = 6
			spike.mesh = cm
			spike.material_override = ice
			main.add_child(spike)
			# ITS OWN COLOUR. Per-instance phase, so this crystal is a
			# different solid hue from the one beside it, and each of
			# them keeps shifting at its own pace.
			spike.set_instance_shader_parameter("hue_off", rng.randf())
			spike.set_instance_shader_parameter("hue_rate",
				rng.randf_range(0.5, 1.7))
			spike.global_transform = Transform3D(main._basis_from_up(d),
				b.center + d * (b.radius + h * 0.44))
			spike.rotate_object_local(Vector3.RIGHT,
				rng.randf_range(-0.16, 0.16))
			spike.rotate_object_local(Vector3.FORWARD,
				rng.randf_range(-0.16, 0.16))
			# A FORMATION, NOT A SPIRE. Crystals grow in clusters: two to
			# four shorter prisms leaning out of the same root, each its
			# own colour, so what you walk up to is an outcrop.
			if h > 8.0:
				for k in 2 + rng.randi() % 3:
					var sh2 := MeshInstance3D.new()
					var cm2 := CylinderMesh.new()
					var h2: float = h * rng.randf_range(0.3, 0.7)
					var br2: float = br * rng.randf_range(0.28, 0.48)
					cm2.bottom_radius = br2
					cm2.top_radius = br2 * rng.randf_range(0.45, 0.75)
					cm2.height = h2
					cm2.radial_segments = 6
					sh2.mesh = cm2
					sh2.material_override = ice
					spike.add_child(sh2)
					sh2.set_instance_shader_parameter("hue_off", rng.randf())
					sh2.set_instance_shader_parameter("hue_rate",
						rng.randf_range(0.5, 1.7))
					var bsb := StaticBody3D.new()
					var bcs := CollisionShape3D.new()
					var bshp := CylinderShape3D.new()
					bshp.radius = cm2.bottom_radius * 0.7
					bshp.height = h2
					bcs.shape = bshp
					bsb.add_child(bcs)
					sh2.add_child(bsb)
					var a2 := TAU * rng.randf()
					# HUGGING the parent. Blades thrown out to 1.5 trunk radii
					# with their own radius on top were the real ground
					# cover -- three per crystal, and together they took
					# more of the planet than every trunk put together.
					sh2.position = Vector3(cos(a2) * br * rng.randf_range(0.5, 0.9),
						-h * 0.5 + h2 * 0.44, sin(a2) * br * rng.randf_range(0.5, 0.9))
					sh2.rotation_degrees = Vector3(
						cos(a2) * rng.randf_range(6, 26), rng.randf_range(0, 60),
						-sin(a2) * rng.randf_range(6, 26))
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var shp := CylinderShape3D.new()
			shp.radius = cm.bottom_radius * 0.65
			shp.height = h
			cs.shape = shp
			sb.add_child(cs)
			spike.add_child(sb)
	# THE SHARPEST ONE, and what is on it.
	var sd := Vector3(0.42, 0.7, -0.58).normalized()
	var tall := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.04
	tm.bottom_radius = 9.0
	tm.height = 84.0
	tm.radial_segments = 9
	tall.mesh = tm
	tall.material_override = ice
	main.add_child(tall)
	tall.set_instance_shader_parameter("hue_off", 0.12)
	tall.set_instance_shader_parameter("hue_rate", 0.7)
	tall.global_transform = Transform3D(main._basis_from_up(sd),
		b.center + sd * (b.radius + 39.0))
	var tsb := StaticBody3D.new()
	var tcs := CollisionShape3D.new()
	var tshp := CylinderShape3D.new()
	tshp.radius = 6.0
	tshp.height = 84.0
	tcs.shape = tshp
	tsb.add_child(tcs)
	tall.add_child(tsb)
	var stuck := Echegel.new()
	stuck.dead = true
	stuck.setup("Eughe", 7)
	main.add_child(stuck)
	stuck.global_transform = Transform3D(main._basis_from_up(sd),
		b.center + sd * (b.radius + 80.0))

## A SLIME CONTINENT. Not a sphere with a green texture and not a slab:
## a piece of shell that curves around Eughe, generated in the core's
## own frame, so its node sits AT the core and simply turns. That is
## what makes a landmass hug the planet instead of flying off on a
## tangent, and it is why anyone standing on it rotates rather than
## slides.
func _build_slime_continent(b) -> void:
	var built: Array = Eughe.build_continent(b)
	var host = Universe.body_named("Eughe")
	var p := StaticBody3D.new()
	p.add_to_group("slime_continent")
	var mi := MeshInstance3D.new()
	mi.mesh = built[0]
	mi.material_override = Eughe.slime_material()
	p.add_child(mi)
	for hull in built[1]:
		var col := CollisionShape3D.new()
		col.shape = hull
		p.add_child(col)
	main.add_child(p)
	p.global_position = host.center if host != null else b.center
	b.node = p
	main.sky._register_planet_lod(b, mi)
	if _eughe != null:
		_eughe.register_continent(b, p)
	# the locals ride their own continent: parented, so they swing with
	# it and nothing has to carry them by hand
	# a couple per continent: there are twenty-eight of these now, and
	# five apiece was eighty-six of them wandering about
	for i in 1 + randi() % 2:
		var e := Echegel.new()
		e.setup(str(b.name), i)
		p.add_child(e)
		var ld: Vector3 = built[2][randi() % maxi(1, built[2].size())] \
			if not built[2].is_empty() else b.dir0
		e.global_position = (host.center if host != null else b.center) \
			+ ld * (b.orbit_r + b.thick * 0.5 + 1.0)

func _build_torus(b) -> void:
	var p := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = b.major - b.radius
	tm.outer_radius = b.major + b.radius
	tm.rings = 64
	tm.ring_segments = 32
	mi.mesh = tm
	mi.material_override = main.looks._surface_material("rock", b.color)
	p.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(tm.get_faces())
	col.shape = shape
	p.add_child(col)
	main.add_child(p)
	p.global_position = b.center
	b.node = p   # movers (Harold) drag their visuals along
	# crates all around the tube -- outside, inside the hole, everywhere
	for i in 40:
		var theta := randf() * TAU
		var phi := randf() * TAU
		var ring_dir := Vector3(cos(theta), 0, sin(theta))
		var tube_dir := (ring_dir * cos(phi) + Vector3.UP * sin(phi)).normalized()
		var s := randf_range(1.2, 2.4)
		var d := Destructible.new()
		d.setup(Vector3(s, s, s), main.mines._palette[randi() % main.mines._palette.size()], 1, 14)
		main.add_child(d)
		var pos: Vector3 = b.center + ring_dir * b.major + tube_dir * (b.radius + s * 0.5)
		d.global_transform = Transform3D(main._basis_from_up(tube_dir), pos)

func _accretion(b) -> void:
	# A cool multi-band accretion disk: several tilted, colour-graded rings.
	var specs := [
		[1.25, 1.7, Color("#fff2c0"), 8.0],
		[1.7, 2.3, Color("#ff9a1a"), 6.0],
		[2.3, 3.1, Color("#ff4d1a"), 4.0],
		[3.1, 4.2, Color("#7a1aff"), 2.5],
	]
	for s in specs:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = b.radius * float(s[0])
		tm.outer_radius = b.radius * float(s[1])
		tm.rings = 64
		ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = s[2]
		m.emission_energy_multiplier = float(s[3])
		m.albedo_color = s[2]
		ring.material_override = m
		ring.rotation_degrees = Vector3(78, 0, 6)
		main.add_child(ring)
		ring.global_position = b.center
	# faint photon halo
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = b.radius * 1.08
	hm.height = b.radius * 2.16
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(1.0, 0.7, 0.3, 0.15)
	hmat.emission_enabled = true
	hmat.emission = Color("#ffb060")
	hmat.emission_energy_multiplier = 1.5
	halo.material_override = hmat
	main.add_child(halo)
	halo.global_position = b.center
