class_name FacilityBridge
extends Part
## Planet control, and the A.I. that answers there.

var site: MainframeComplex

var _clk_idx := 1            # planet clock state (OVERCLOCK lever)
var _ai_line := 0

const AI_LINES := [
	"i am the dude a i.",
	"the dudes built me to run the big computer. then they went up.",
	"up. and OUT.",
	"i kept the lights on. four hundred years.",
	"specimen four is not a shape. it is a memory with corners.",
	"there is a white place past the edge. they are in it. or they are it.",
	"the noodle knows the rest. ask the noodle.",
]

## the cockpit SHELL at the antipode: spherical-cap floor + ceiling,
## octagon walls, four ring doorways. Dressing arrives in the cockpit
## pass -- this guarantees the rings land somewhere sealed.
func _cockpit_shell() -> void:
	site.kit._cap_tiles(3, site._rF - 0.25, 5.2, MainframeComplex.DARK)
	site.kit._cap_tiles(3, site._rF + 8.25, 5.2, MainframeComplex.DARK)
	for w in 8:
		var wang := TAU * float(w) / 8.0
		var latv := site._e1 * cos(wang) + site._e2 * sin(wang)
		var dirw := (-site._u0 * cos(15.0 / site._rF) + latv * sin(15.0 / site._rF)).normalized()
		var tz := (-latv + dirw * dirw.dot(latv)).normalized()
		var wb := Basis(dirw.cross(tz), dirw, tz).orthonormalized()
		var wxf := Transform3D(wb, site._C + dirw * (site._rF + 4.0))
		if w % 2 == 0:
			# ring doorway wall: flanks + header, 2.4x3.0 opening
			site.kit._plate(Vector3(5.5, 9.0, 0.6), wxf, Vector3(3.95, 0, 0), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(5.5, 9.0, 0.6), wxf, Vector3(-3.95, 0, 0), MainframeComplex.STEEL, 0.0)
			site.kit._plate(Vector3(2.4, 5.5, 0.6), wxf, Vector3(0, 1.75, 0), MainframeComplex.STEEL, 0.0)
			site.kit._sign("PLANET CONTROL", wb,
				site._C + dirw * (site._rF + 3.7), Vector3(0, 0, -0.9), 180.0)
		else:
			site.kit._plate(Vector3(13.4, 9.0, 0.6), wxf, Vector3.ZERO, MainframeComplex.STEEL, 0.0)

## PLANET CONTROL: a giant starship-bridge cockpit filling the antipode
## -- NOT an airplane nose. A live globe of the planet floats over the
## central dais, the OVERCLOCK lever stands under it, and eight console
## banks + wall screens wrap the whole room.
func _cockpit_dress() -> void:
	var ab0 := site.kit._fr(PI)
	var au := -site._u0
	# central dais + rail ring
	var dais := MeshInstance3D.new()
	var dm9 := CylinderMesh.new()
	dm9.top_radius = 4.0
	dm9.bottom_radius = 4.4
	dm9.height = 0.5
	dais.mesh = dm9
	dais.material_override = Surfaces.metal(Color("#20262e"))
	site.add_child(dais)
	dais.global_transform = Transform3D(ab0, site._C + au * (site._rF + 0.25))
	var drail := MeshInstance3D.new()
	var drm := TorusMesh.new()
	drm.inner_radius = 4.35
	drm.outer_radius = 4.55
	drail.mesh = drm
	drail.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.5)
	site.add_child(drail)
	drail.global_transform = Transform3D(ab0, site._C + au * (site._rF + 0.55))
	# THE GLOBE: the planet's own live shader, floating and turning
	var pmat: Material = null
	if site._b != null and site._b.node != null:
		for pc in (site._b.node as Node).get_children():
			if pc is MeshInstance3D:
				pmat = (pc as MeshInstance3D).material_override
				break
	var globe := MeshInstance3D.new()
	var gbm := SphereMesh.new()
	gbm.radius = 2.2
	gbm.height = 4.4
	globe.mesh = gbm
	globe.material_override = pmat if pmat != null \
		else site.kit._femissive(MainframeComplex.AMBER, 1.4)
	site.add_child(globe)
	globe.global_transform = Transform3D(ab0, site._C + au * (site._rF + 4.4))
	site._spins.append({"node": globe, "rate": 0.25})
	var gring := MeshInstance3D.new()
	var grm9 := TorusMesh.new()
	grm9.inner_radius = 2.7
	grm9.outer_radius = 2.85
	gring.mesh = grm9
	gring.material_override = site.kit._femissive(MainframeComplex.AMBER, 1.9)
	site.add_child(gring)
	gring.global_transform = Transform3D(ab0, site._C + au * (site._rF + 4.4))
	gring.rotate_object_local(Vector3(1, 0, 0), 0.35)
	site._core_rings.append({"node": gring, "spin": 0.5})
	# THE OVERCLOCK LEVER on the dais, under the globe
	var lped := MeshInstance3D.new()
	var lpm2 := CylinderMesh.new()
	lpm2.top_radius = 0.4
	lpm2.bottom_radius = 0.55
	lpm2.height = 1.1
	lped.mesh = lpm2
	lped.material_override = Surfaces.metal(Color("#12161c"))
	site.add_child(lped)
	lped.global_transform = Transform3D(ab0, site._C + au * (site._rF + 1.05))
	lped.translate_object_local(Vector3(2.4, 0, 0))
	var lever := MeshInstance3D.new()
	var lvm := BoxMesh.new()
	lvm.size = Vector3(0.1, 0.9, 0.1)
	lever.mesh = lvm
	lever.material_override = site.kit._femissive(Color("#ff4444"), 1.6)
	site.add_child(lever)
	lever.global_transform = Transform3D(ab0, site._C + au * (site._rF + 2.0))
	lever.translate_object_local(Vector3(2.4, 0, 0))
	var trig := Area3D.new()
	var tcs := CollisionShape3D.new()
	var tss := SphereShape3D.new()
	tss.radius = 1.4
	tcs.shape = tss
	trig.add_child(tcs)
	site.add_child(trig)
	trig.global_transform = Transform3D(ab0, site._C + au * (site._rF + 1.6))
	trig.translate_object_local(Vector3(2.4, 0, 0))
	trig.body_entered.connect(func(bod):
		if site._clk_cool > 0.0 or not bod.is_in_group("player"):
			return
		site._clk_cool = 1.2
		_clk_idx = (_clk_idx + 1) % 3
		var spd: float = [0.3, 1.0, 3.0][_clk_idx]
		if pmat != null and pmat is ShaderMaterial:
			(pmat as ShaderMaterial).set_shader_parameter("clk", spd)
		lever.rotation = Vector3.ZERO
		lever.rotate_object_local(Vector3(0, 0, 1), [-0.5, 0.0, 0.5][_clk_idx])
		Sfx.play("click", -8.0)
		if Main.here != null and Main.here._hud != null:
				Main.here._hud.flash("PLANET CLOCK x%.1f" % spd))
	site.kit._sign("OVERCLOCK", ab0, site._C + au * (site._rF + 3.0), Vector3(2.4, 0, 0), 180.0)
	var oinf := Label3D.new()
	oinf.text = "PLANET SHADER CLOCK: x0.3 / x1 / x3"
	oinf.font_size = 20
	oinf.pixel_size = 0.006
	oinf.modulate = MainframeComplex.AMBER.darkened(0.15)
	oinf.outline_size = 8
	oinf.outline_modulate = Color(0, 0, 0, 0.9)
	site.add_child(oinf)
	oinf.global_transform = Transform3D(
		ab0 * Basis(Vector3(0, 1, 0), PI),
		Transform3D(ab0, site._C + au * (site._rF + 2.55))
		.translated_local(Vector3(2.4, 0, 0)).origin)
	# eight console banks wrapping the dais, buttons everywhere
	for cbk in 8:
		var cang := TAU * float(cbk) / 8.0 + PI / 8.0
		var latc := site._e1 * cos(cang) + site._e2 * sin(cang)
		var dirc := (-site._u0 * cos(8.5 / site._rF) + latc * sin(8.5 / site._rF)).normalized()
		var tzc := (-latc + dirc * dirc.dot(latc)).normalized()
		var cbb := Basis(dirc.cross(tzc), dirc, tzc).orthonormalized()
		site.kit._plate(Vector3(2.8, 1.05, 1.1), Transform3D(cbb, site._C + dirc * (site._rF + 0.52)),
			Vector3.ZERO, Color("#12161c"), 0.0)
		var cpan := MeshInstance3D.new()
		cpan.mesh = IcosaColony._cham_mesh(2.6, 0.05, 0.95, 0.22)
		cpan.material_override = site.kit._femissive(MainframeComplex.AMBER.darkened(0.1), 1.5)
		site.add_child(cpan)
		cpan.global_transform = Transform3D(cbb * Basis(Vector3(1, 0, 0), -0.5),
			site._C + dirc * (site._rF + 1.16))
		for bt in 8:
			var dot := MeshInstance3D.new()
			var dm2 := BoxMesh.new()
			dm2.size = Vector3(0.12, 0.05, 0.12)
			dot.mesh = dm2
			var dmat := StandardMaterial3D.new()
			dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var dc: Color = [Color("#66ff99"), MainframeComplex.AMBER, Color("#ff4444"),
				Color("#7df9ff")][(cbk + bt) % 4]
			dmat.albedo_color = dc
			dmat.emission_enabled = true
			dmat.emission = dc
			dot.material_override = dmat
			site.add_child(dot)
			dot.global_transform = Transform3D(cbb, site._C + dirc * (site._rF + 1.1))
			dot.translate_object_local(Vector3(-1.05 + 0.3 * float(bt),
				0, 0.28 if bt % 2 == 0 else 0.05))
			site._blinks.append({"mat": dmat, "phase": float(cbk) * 0.7 + float(bt) * 0.35})
	# wall screens on the four solid walls: two data-rain, two signal
	for w in [1, 3, 5, 7]:
		var wang := TAU * float(w) / 8.0
		var latv := site._e1 * cos(wang) + site._e2 * sin(wang)
		var dirw := (-site._u0 * cos(14.4 / site._rF) + latv * sin(14.4 / site._rF)).normalized()
		var tzw := (-latv + dirw * dirw.dot(latv)).normalized()
		var wb2 := Basis(dirw.cross(tzw), dirw, tzw).orthonormalized()
		var scr := MeshInstance3D.new()
		var sqm2 := QuadMesh.new()
		sqm2.size = Vector2(6.5, 3.4)
		scr.mesh = sqm2
		if w % 4 == 1:
			scr.material_override = site.kit._data_mat()
		else:
			var sm2 := site.comms._radio_screen_mat()
			sm2.set_shader_parameter("hue", Vector3(1.0, 0.69, 0.0))
			sm2.set_shader_parameter("live", 1.0)
			scr.material_override = sm2
		site.add_child(scr)
		scr.global_transform = Transform3D(wb2, site._C + dirw * (site._rF + 3.8))
	# overhead light ring
	var oring := MeshInstance3D.new()
	var orm := TorusMesh.new()
	orm.inner_radius = 5.6
	orm.outer_radius = 6.0
	oring.mesh = orm
	oring.material_override = site.kit._femissive(Color("#f2ead8"), 2.0)
	site.add_child(oring)
	oring.global_transform = Transform3D(ab0, site._C + au * (site._rF + 7.4))
	site.comms._chatter(Transform3D(ab0, site._C + au * (site._rF + 1.2)).origin, 201, -9.0)
	site.comms._chatter(Transform3D(ab0, site._C + au * (site._rF + 1.2)) \
		.translated_local(Vector3(-7.0, 0, 6.0)).origin, 202, -12.0)

## THE DUDE A.I. -- the machine that ran this place for four hundred
## years. A wall-sized terminal face that blinks and talks, cable
## conduits converging on it, and two operator consoles nobody sits at.
func _dress_ai() -> void:
	var aA := 2.685
	var fb9 := site.kit._fr(aA)
	var fup := site.kit._pdir(aA)
	# the FACE: a 10x5 screen on the +X SIDE wall -- the end walls carry
	# the ring doorways to PLANET CONTROL, and the A.I. does not block
	# the way to anywhere
	var face := MeshInstance3D.new()
	var fqm := QuadMesh.new()
	fqm.size = Vector2(10.0, 5.0)
	face.mesh = fqm
	site._ai_mat = _ai_face_mat()
	face.material_override = site._ai_mat
	site.add_child(face)
	face.global_transform = Transform3D(fb9, site._C + fup * (site._rF + 3.6))
	face.rotate_object_local(Vector3(0, 1, 0), PI * 0.5)
	face.translate_object_local(Vector3(0, 0, -6.9))
	# background visuals flanking the face: two data-rain panels
	for bx9 in [-1.0, 1.0]:
		var bgp := MeshInstance3D.new()
		var bqm9 := QuadMesh.new()
		bqm9.size = Vector2(2.6, 5.0)
		bgp.mesh = bqm9
		bgp.material_override = site.kit._data_mat()
		site.add_child(bgp)
		bgp.global_transform = Transform3D(fb9, site._C + fup * (site._rF + 3.6))
		bgp.rotate_object_local(Vector3(0, 1, 0), PI * 0.5)
		bgp.translate_object_local(Vector3(bx9 * 6.6, 0, 0.1))
	# the TERMINAL: a desk console in front of the face. F wakes the
	# A.I. -- it speaks THROUGH the face, one line at a time, in order.
	site.kit._plate(Vector3(1.1, 1.05, 2.6), Transform3D(fb9, site._C + fup * (site._rF + 0.52)),
		Vector3(-4.4, 0, 0), Color("#12161c"), 0.0)
	var tpan := MeshInstance3D.new()
	tpan.mesh = IcosaColony._cham_mesh(0.95, 0.05, 2.4, 0.22)
	tpan.material_override = site.kit._femissive(Color("#2a8f4a"), 1.6)
	site.add_child(tpan)
	tpan.global_transform = Transform3D(fb9 * Basis(Vector3(0, 0, 1), 0.5),
		site._C + fup * (site._rF + 1.16))
	tpan.translate_object_local(Vector3(-4.2, 0, 0))
	var term := AiTerminal.new()
	term.host = site
	var tcs9 := CollisionShape3D.new()
	var tbs9 := BoxShape3D.new()
	tbs9.size = Vector3(1.4, 1.6, 2.8)
	tcs9.shape = tbs9
	term.add_child(tcs9)
	site.add_child(term)
	term.global_transform = Transform3D(fb9, site._C + fup * (site._rF + 0.9))
	term.translate_object_local(Vector3(-4.4, 0, 0))
	var tl9 := Label3D.new()
	tl9.text = "TERMINAL [F]"
	tl9.font_size = 20
	tl9.pixel_size = 0.005
	tl9.modulate = Color("#66ff99")
	tl9.outline_size = 8
	tl9.outline_modulate = Color(0, 0, 0, 0.9)
	site.add_child(tl9)
	tl9.global_transform = Transform3D(fb9 * Basis(Vector3(0, 1, 0), PI * 0.5),
		Transform3D(fb9, site._C + fup * (site._rF + 1.75))
		.translated_local(Vector3(-4.4, 0, 0)).origin)
	site._ai_sp = AudioStreamPlayer3D.new()
	site._ai_sp.volume_db = -4.0
	site._ai_sp.max_distance = 40.0
	site.add_child(site._ai_sp)
	site._ai_sp.global_transform = Transform3D(fb9, site._C + fup * (site._rF + 3.4))
	site._ai_sp.translate_object_local(Vector3(-6.5, 0, 0))
	# SUBTITLES: the line prints under the face while it speaks
	site._ai_lbl = Label3D.new()
	site._ai_lbl.text = ""
	site._ai_lbl.font_size = 30
	site._ai_lbl.pixel_size = 0.008
	site._ai_lbl.modulate = Color("#66ff99")
	site._ai_lbl.outline_size = 10
	site._ai_lbl.outline_modulate = Color(0, 0, 0, 0.9)
	site._ai_lbl.width = 900
	site._ai_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	site.add_child(site._ai_lbl)
	site._ai_lbl.global_transform = Transform3D(fb9 * Basis(Vector3(0, 1, 0), PI * 0.5),
		Transform3D(fb9, site._C + fup * (site._rF + 0.9))
		.translated_local(Vector3(-6.3, 0, 0)).origin)
	# cable conduits converging on the face along the floor
	for cv in 5:
		var cz: float = -5.6 + 2.8 * float(cv)
		var cvxf := Transform3D(site.kit._fr(aA), site._C + site.kit._pdir(aA) * (site._rF + 0.06))
		site.kit._deco_box(Vector3(11.0, 0.1, 0.22), cvxf, Vector3(-1.2, 0, cz * 0.9),
			[Color("#66ff99"), MainframeComplex.AMBER, Color("#7df9ff"), MainframeComplex.AMBER,
			Color("#ff6a6a")][cv], 1.2)
	# two operator consoles facing the face
	for cs9 in [-1.0, 1.0]:
		var ca := aA + 6.0 / site._rF
		var cbb := site.kit._fr(ca)
		var cuu := site.kit._pdir(ca)
		site.kit._plate(Vector3(2.6, 1.05, 1.1), Transform3D(cbb, site._C + cuu * (site._rF + 0.52)),
			Vector3(cs9 * 3.2, 0, 0), Color("#12161c"), 0.0)
		var cpan := MeshInstance3D.new()
		cpan.mesh = IcosaColony._cham_mesh(2.4, 0.05, 0.95, 0.22)
		cpan.material_override = site.kit._femissive(
			Color("#2a8f4a"), 1.5)
		site.add_child(cpan)
		cpan.global_transform = Transform3D(cbb * Basis(Vector3(1, 0, 0), -0.5),
			site._C + cuu * (site._rF + 1.16))
		cpan.translate_object_local(Vector3(cs9 * 3.2, 0, 0))
	site.comms._chatter(Transform3D(site.kit._fr(aA), site._C + site.kit._pdir(aA) * (site._rF + 1.4)).origin, 191, -8.0)

class AiTerminal extends StaticBody3D:
	var host = null
	func use() -> void:
		if host != null:
			host.bridge._ai_speak()

func _ai_speak() -> void:
	if not site._powered:
		site._hud_flash("the terminal is dead. the A.I. sleeps with the power")
		Sfx.play("denied", -16.0)
		return
	if site._ai_sp == null or site._ai_sp.playing:
		return
	var w = HumanVoice.render(AI_LINES[_ai_line], RadioLib.ALIEN_HOSTS[1])
	if site._ai_lbl != null:
		site._ai_lbl.text = AI_LINES[_ai_line]
	_ai_line = (_ai_line + 1) % AI_LINES.size()
	site._ai_sp.stream = w
	site._ai_sp.play()
	if site._ai_mat != null:
		site._ai_mat.set_shader_parameter("talking", 1.0)

## the A.I face: terminal-green eyes that blink and a mouth bar that
## moves like speech
func _ai_face_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform float talking = 0.0;
void fragment(){
	vec2 uv = UV;
	float t = TIME;
	vec3 col = vec3(0.015, 0.045, 0.025);
	float blink = step(0.06, fract(t * 0.21));
	float ey1 = smoothstep(0.10, 0.075, distance(uv * vec2(2.0, 1.0),
		vec2(0.70, 0.40)));
	float ey2 = smoothstep(0.10, 0.075, distance(uv * vec2(2.0, 1.0),
		vec2(1.30, 0.40)));
	float mw = step(abs(uv.x - 0.5), 0.17);
	float mh = 0.015 + talking * 0.05 * abs(sin(t * 6.4) + 0.6 * sin(t * 11.7));
	float mo = mw * step(abs(uv.y - 0.70), mh);
	vec3 g = vec3(0.30, 1.0, 0.45);
	col += g * (ey1 + ey2) * blink + g * mo * 0.85;
	float scan = 0.5 + 0.5 * sin(uv.y * 90.0 - t * 7.0);
	ALBEDO = col * (0.8 + 0.2 * scan);
	EMISSION = col * 1.8;
}
"""
	var m9 := ShaderMaterial.new()
	m9.shader = sh
	return m9
