class_name FacilityAquarium
extends Part
## The aquariums and everything swimming in them.

var site: MainframeComplex

## tank water: screen-space wave distortion + blue fog tint
var _water_cache: ShaderMaterial = null

func _grand_aquarium(ac: float) -> void:
	var fb := site.kit._abas9(1, ac)
	var up := site.kit._aup9(1, ac)
	var mk9 := func(size: Vector3, off: Vector3) -> void:
		site.kit._plate(size, Transform3D(fb, site._C + up * (site._rF + 3.25)), off, MainframeComplex.STEEL, 0.0)
	site.kit._plate(Vector3(16.4, 0.5, 14.6), Transform3D(fb, site._C + up * (site._rF - 0.25)),
		Vector3(11.4, 0, 0), MainframeComplex.DARK, 0.0)
	site.kit._plate(Vector3(16.4, 0.5, 14.6), Transform3D(fb, site._C + up * (site._rF + 6.75)),
		Vector3(11.4, 0, 0), MainframeComplex.DARK, 0.0)
	mk9.call(Vector3(0.5, 7.0, 5.5), Vector3(3.55, 0, 4.55))
	mk9.call(Vector3(0.5, 7.0, 5.5), Vector3(3.55, 0, -4.55))
	mk9.call(Vector3(0.5, 3.5, 2.4), Vector3(3.55, 1.75, 0))
	mk9.call(Vector3(0.5, 7.0, 14.6), Vector3(19.35, 0, 0))
	mk9.call(Vector3(16.4, 7.0, 0.5), Vector3(11.4, 0, 7.3))
	mk9.call(Vector3(16.4, 7.0, 0.5), Vector3(11.4, 0, -7.3))
	site.kit._sign("GRAND AQUARIUM", fb, site._C + up * (site._rF + 3.9), Vector3(2.9, 0, 0), -90.0)
	# the TANK fills the far two-thirds: fluid back wall, glass front,
	# water volume, sand
	var back := MeshInstance3D.new()
	var bqm := QuadMesh.new()
	bqm.size = Vector2(14.0, 6.6)
	back.mesh = bqm
	back.material_override = DatamoshStudio._fluid_material(Color("#2a9df4"))
	site.add_child(back)
	back.global_transform = Transform3D(fb, site._C + up * (site._rF + 3.3))
	back.rotate_object_local(Vector3(0, 1, 0), -PI * 0.5)
	back.translate_object_local(Vector3(0, 0, -19.1))
	var glass := StaticBody3D.new()
	var gmi := MeshInstance3D.new()
	var gbm := BoxMesh.new()
	gbm.size = Vector3(0.14, 6.8, 14.4)
	gmi.mesh = gbm
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(0.5, 0.8, 1.0, 0.18)
	gmi.material_override = gmat
	glass.add_child(gmi)
	var gcs := CollisionShape3D.new()
	var gbs := BoxShape3D.new()
	gbs.size = gbm.size
	gcs.shape = gbs
	glass.add_child(gcs)
	site.add_child(glass)
	glass.global_transform = Transform3D(fb, site._C + up * (site._rF + 3.4))
	glass.translate_object_local(Vector3(11.9, 0, 0))
	var wat := MeshInstance3D.new()
	var wbm := BoxMesh.new()
	wbm.size = Vector3(7.2, 6.6, 14.2)
	wat.mesh = wbm
	wat.material_override = _water_mat()
	site.add_child(wat)
	wat.global_transform = Transform3D(fb, site._C + up * (site._rF + 3.3))
	wat.translate_object_local(Vector3(15.6, 0, 0))
	var sand := MeshInstance3D.new()
	var sdm := BoxMesh.new()
	sdm.size = Vector3(7.2, 0.4, 14.2)
	sand.mesh = sdm
	sand.material_override = Surfaces.metal(Color("#c8b06a"))
	site.add_child(sand)
	sand.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.2))
	sand.translate_object_local(Vector3(15.6, 0, 0))
	# BIG fish: same skeleton as the small ones, twice the size
	for fi in 4:
		var fish := Node3D.new()
		site.add_child(fish)
		var fcol: Color = [Color("#ffcf40"), Color("#ff6a6a"),
			Color("#66ff99"), Color("#b388ff")][fi]
		var fbody := MeshInstance3D.new()
		var fcm := CapsuleMesh.new()
		fcm.radius = 0.42
		fcm.height = 2.3
		fbody.mesh = fcm
		fbody.rotation_degrees = Vector3(90, 0, 0)
		fbody.scale = Vector3(0.55, 1.0, 1.0)
		fbody.material_override = site.kit._femissive(fcol, 1.2)
		fish.add_child(fbody)
		var dorsal := MeshInstance3D.new()
		var dfm := BoxMesh.new()
		dfm.size = Vector3(0.07, 0.6, 0.7)
		dorsal.mesh = dfm
		dorsal.position = Vector3(0, 0.58, -0.1)
		dorsal.material_override = site.kit._femissive(fcol.darkened(0.25), 0.9)
		fish.add_child(dorsal)
		var tail := MeshInstance3D.new()
		var tfm := BoxMesh.new()
		tfm.size = Vector3(0.1, 0.85, 0.85)
		tail.mesh = tfm
		tail.position = Vector3(0, 0, -1.45)
		tail.material_override = site.kit._femissive(fcol.darkened(0.15), 1.0)
		fish.add_child(tail)
		site._fish.append({"node": fish, "tail": tail, "fb": fb, "up": up,
			"x": 15.6, "phase": float(fi) * 1.9, "zr": 6.0,
			"yb": 1.6 + 1.1 * float(fi % 3)})
	# THE WHALE of the tank: 5m of slow blue bulk, one lazy lap
	var whale := Node3D.new()
	site.add_child(whale)
	var wbody := MeshInstance3D.new()
	var wcm := CapsuleMesh.new()
	wcm.radius = 0.85
	wcm.height = 5.0
	wbody.mesh = wcm
	wbody.rotation_degrees = Vector3(90, 0, 0)
	wbody.scale = Vector3(0.7, 1.0, 1.0)
	wbody.material_override = site.kit._femissive(Color("#3a6fae"), 0.9)
	whale.add_child(wbody)
	var wtail := MeshInstance3D.new()
	var wtm := BoxMesh.new()
	wtm.size = Vector3(1.6, 0.14, 1.0)
	wtail.mesh = wtm
	wtail.position = Vector3(0, 0, -2.9)
	wtail.material_override = site.kit._femissive(Color("#2a5288"), 0.9)
	whale.add_child(wtail)
	var wbel := MeshInstance3D.new()
	var wbm2 := CapsuleMesh.new()
	wbm2.radius = 0.55
	wbm2.height = 3.6
	wbel.mesh = wbm2
	wbel.rotation_degrees = Vector3(90, 0, 0)
	wbel.position = Vector3(0, -0.4, 0.2)
	wbel.material_override = site.kit._femissive(Color("#cfd8e2"), 0.7)
	whale.add_child(wbel)
	site._fish.append({"node": whale, "tail": wtail, "fb": fb, "up": up,
		"x": 15.6, "phase": 4.7, "zr": 5.2, "yb": 3.6})
	# ANGLERFISH: lives in the dark bottom corner, lure burning
	var ang := Node3D.new()
	site.add_child(ang)
	var abody := MeshInstance3D.new()
	var acm := CapsuleMesh.new()
	acm.radius = 0.32
	acm.height = 1.1
	abody.mesh = acm
	abody.rotation_degrees = Vector3(90, 0, 0)
	abody.scale = Vector3(0.7, 1.1, 1.0)
	abody.material_override = site.kit._femissive(Color("#1c2026"), 0.4)
	ang.add_child(abody)
	var lrod := MeshInstance3D.new()
	var lrm := CylinderMesh.new()
	lrm.top_radius = 0.02
	lrm.bottom_radius = 0.02
	lrm.height = 0.55
	lrod.mesh = lrm
	lrod.position = Vector3(0, 0.42, 0.35)
	lrod.rotation_degrees = Vector3(35, 0, 0)
	lrod.material_override = Surfaces.metal(Color("#0e1116"))
	ang.add_child(lrod)
	var lure := MeshInstance3D.new()
	var lum := SphereMesh.new()
	lum.radius = 0.09
	lum.height = 0.18
	lure.mesh = lum
	lure.material_override = site.kit._femissive(Color("#b7ffe0"), 2.6)
	lure.position = Vector3(0, 0.62, 0.55)
	ang.add_child(lure)
	site._fish.append({"node": ang, "tail": lrod, "fb": fb, "up": up,
		"x": 17.2, "phase": 2.2, "zr": 3.0, "yb": 0.9})
	# WEIRD creatures: three jellyfish, an eel, an icosahedron urchin
	for ji in 3:
		var jelly := Node3D.new()
		site.add_child(jelly)
		var bell := MeshInstance3D.new()
		var blm := SphereMesh.new()
		blm.radius = 0.38
		blm.height = 0.5
		blm.is_hemisphere = true
		bell.mesh = blm
		var jmat := StandardMaterial3D.new()
		jmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		jmat.albedo_color = Color(1.0, 0.55, 0.9, 0.45)
		jmat.emission_enabled = true
		jmat.emission = Color(1.0, 0.4, 0.85) * 0.6
		bell.material_override = jmat
		jelly.add_child(bell)
		for tn in 5:
			var tent := MeshInstance3D.new()
			var ttm := BoxMesh.new()
			ttm.size = Vector3(0.03, 0.6, 0.03)
			tent.mesh = ttm
			tent.position = Vector3(cos(TAU * float(tn) / 5.0) * 0.2, -0.35,
				sin(TAU * float(tn) / 5.0) * 0.2)
			tent.material_override = site.kit._femissive(
				Color("#ff9ad9"), 0.8)
			jelly.add_child(tent)
		site._creatures.append({"node": jelly, "kind": 0, "fb": fb, "up": up,
			"phase": float(ji) * 2.4, "x": 14.2 + 1.4 * float(ji)})
	var eel := Node3D.new()
	site.add_child(eel)
	var esegs: Array = []
	for si in 6:
		var es9 := MeshInstance3D.new()
		var esm := CapsuleMesh.new()
		esm.radius = 0.09
		esm.height = 0.5
		es9.mesh = esm
		es9.rotation_degrees = Vector3(90, 0, 0)
		es9.material_override = site.kit._femissive(
			Color("#7dff5a") if si % 2 == 0 else Color("#4aa32a"), 1.1)
		eel.add_child(es9)
		esegs.append(es9)
	site._creatures.append({"node": eel, "kind": 1, "fb": fb, "up": up,
		"phase": 0.7, "x": 15.2, "segs": esegs})
	# MANTA: two wings that actually beat, gliding a wide circle
	var manta := Node3D.new()
	site.add_child(manta)
	var mbody := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(0.7, 0.16, 1.3)
	mbody.mesh = mbm
	mbody.material_override = site.kit._femissive(Color("#31384a"), 0.8)
	manta.add_child(mbody)
	var wings: Array = []
	for wsd in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wgm := BoxMesh.new()
		wgm.size = Vector3(1.5, 0.06, 1.0)
		wing.mesh = wgm
		wing.position = Vector3(wsd * 1.05, 0, -0.05)
		wing.material_override = site.kit._femissive(Color("#48536e"), 0.8)
		manta.add_child(wing)
		wings.append(wing)
	var mtail := MeshInstance3D.new()
	var mtm2 := BoxMesh.new()
	mtm2.size = Vector3(0.05, 0.05, 1.4)
	mtail.mesh = mtm2
	mtail.position = Vector3(0, 0, -1.3)
	mtail.material_override = site.kit._femissive(Color("#31384a"), 0.7)
	manta.add_child(mtail)
	site._creatures.append({"node": manta, "kind": 2, "fb": fb, "up": up,
		"phase": 1.1, "x": 15.6, "wings": wings})
	# a SCHOOL of twelve tiny fish that moves as one silver cloud
	var school := Node3D.new()
	site.add_child(school)
	for sfi in 12:
		var tf := MeshInstance3D.new()
		var tfc := CapsuleMesh.new()
		tfc.radius = 0.05
		tfc.height = 0.24
		tf.mesh = tfc
		tf.rotation_degrees = Vector3(90, 0, 0)
		tf.position = Vector3(fmod(float(sfi) * 0.71, 1.4) - 0.7,
			fmod(float(sfi) * 0.43, 1.0) - 0.5,
			fmod(float(sfi) * 1.13, 1.6) - 0.8)
		tf.material_override = site.kit._femissive(
			Color("#cfe0ec") if sfi % 3 else Color("#9fc2dc"), 1.4)
		school.add_child(tf)
	site._creatures.append({"node": school, "kind": 3, "fb": fb, "up": up,
		"phase": 0.4, "x": 15.0})
	var urch := MeshInstance3D.new()
	var um := SphereMesh.new()
	um.radius = 0.5
	um.height = 1.0
	um.radial_segments = 5
	um.rings = 3
	urch.mesh = um
	urch.material_override = site.kit._femissive(Color("#7df9ff"), 1.6)
	site.add_child(urch)
	urch.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.85))
	urch.translate_object_local(Vector3(16.8, 0, -4.5))
	site._spins.append({"node": urch, "rate": 0.4})
	site.comms._chatter(Transform3D(fb, site._C + up * (site._rF + 1.4))
		.translated_local(Vector3(8.0, 0, 0)).origin, 251, -14.0)

func _room_aquarium(fb: Basis, up: Vector3, cx: float, s: float) -> void:
	# a full-wall tank: fluid-glow backdrop, glass front, live fish.
	# Somebody fed them for two hundred years. Nobody knows who.
	var back := MeshInstance3D.new()
	var bqm := QuadMesh.new()
	bqm.size = Vector2(8.4, 3.6)
	back.mesh = bqm
	back.material_override = DatamoshStudio._fluid_material(Color("#2a9df4"))
	site.add_child(back)
	back.global_transform = Transform3D(fb, site._C + up * (site._rF + 2.1))
	back.translate_object_local(Vector3(s * 13.3, 0, 0))
	back.rotate_object_local(Vector3(0, 1, 0), -s * PI * 0.5)
	var glass := StaticBody3D.new()
	var gmi := MeshInstance3D.new()
	var gbm := BoxMesh.new()
	gbm.size = Vector3(0.12, 3.8, 8.6)
	gmi.mesh = gbm
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(0.5, 0.8, 1.0, 0.18)
	gmi.material_override = gmat
	glass.add_child(gmi)
	var gcs := CollisionShape3D.new()
	var gbs := BoxShape3D.new()
	gbs.size = gbm.size
	gcs.shape = gbs
	glass.add_child(gcs)
	site.add_child(glass)
	glass.global_transform = Transform3D(fb, site._C + up * (site._rF + 2.15))
	glass.translate_object_local(Vector3(s * 11.5, 0, 0))
	var sand := MeshInstance3D.new()
	var sdm := BoxMesh.new()
	sdm.size = Vector3(1.9, 0.3, 8.6)
	sand.mesh = sdm
	sand.material_override = Surfaces.metal(Color("#c8b06a"))
	site.add_child(sand)
	sand.global_transform = Transform3D(fb, site._C + up * (site._rF + 0.15))
	sand.translate_object_local(Vector3(s * 12.5, 0, 0))
	for fi in 5:
		# a real fish: body, wagging tail fin, dorsal fin -- swims with
		# its NOSE forward, tail beating
		var fish := Node3D.new()
		site.add_child(fish)
		var fcol: Color = [Color("#ffcf40"), Color("#ff6a6a"), Color("#7df9ff"),
			Color("#66ff99"), Color("#ff66aa")][fi]
		var fbody := MeshInstance3D.new()
		var fcm := CapsuleMesh.new()
		fcm.radius = 0.1
		fcm.height = 0.52
		fbody.mesh = fcm
		fbody.rotation_degrees = Vector3(90, 0, 0)
		fbody.scale = Vector3(0.55, 1.0, 1.0)
		fbody.material_override = site.kit._femissive(fcol, 1.2)
		fish.add_child(fbody)
		var dorsal := MeshInstance3D.new()
		var dfm := BoxMesh.new()
		dfm.size = Vector3(0.02, 0.14, 0.16)
		dorsal.mesh = dfm
		dorsal.position = Vector3(0, 0.14, -0.02)
		dorsal.material_override = site.kit._femissive(fcol.darkened(0.25), 0.9)
		fish.add_child(dorsal)
		var tail := MeshInstance3D.new()
		var tfm := BoxMesh.new()
		tfm.size = Vector3(0.03, 0.2, 0.2)
		tail.mesh = tfm
		tail.position = Vector3(0, 0, -0.34)
		tail.material_override = site.kit._femissive(fcol.darkened(0.15), 1.0)
		fish.add_child(tail)
		site._fish.append({"node": fish, "tail": tail, "fb": fb, "up": up,
			"x": s * 12.5, "phase": float(fi) * 1.7, "zr": 3.6,
			"yb": 1.0 + 0.5 * float(fi % 3)})
	# THE WATER: a transparent volume filling the tank that wobbles what
	# you see through it and drowns it in blue fog
	var wat := MeshInstance3D.new()
	var wbm := BoxMesh.new()
	wbm.size = Vector3(1.75, 3.7, 8.5)
	wat.mesh = wbm
	wat.material_override = _water_mat()
	site.add_child(wat)
	wat.global_transform = Transform3D(fb, site._C + up * (site._rF + 2.15))
	wat.translate_object_local(Vector3(s * 12.45, 0, 0))
	site.kit._sign("AQUARIUM // FEEDING: AUTOMATED", fb, site._C + up * (site._rF + 3.7),
		Vector3(cx, 0, 4.2), 180.0)

func _water_mat() -> ShaderMaterial:
	if _water_cache != null:
		return _water_cache
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
void fragment(){
	float t = TIME;
	vec2 w = vec2(sin(t * 1.4 + SCREEN_UV.y * 34.0 + SCREEN_UV.x * 11.0),
		cos(t * 1.1 + SCREEN_UV.x * 28.0)) * 0.007;
	vec3 bg = texture(scr, clamp(SCREEN_UV + w, vec2(0.001), vec2(0.999))).rgb;
	vec3 fogc = vec3(0.08, 0.30, 0.55);
	vec3 col = mix(bg, fogc, 0.34);
	float shimmer = 0.05 * sin(t * 2.2 + SCREEN_UV.y * 60.0);
	ALBEDO = col + shimmer * fogc;
}
"""
	_water_cache = ShaderMaterial.new()
	_water_cache.shader = sh
	return _water_cache
