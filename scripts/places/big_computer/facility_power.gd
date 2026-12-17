class_name FacilityPower
extends Part
## The reactor budget, blackouts and the fault boxes.

var site: MainframeComplex

var _fault_boxes: Dictionary = {}   # sys -> {mat, pos}
var _fault_t := 300.0

class FaultBox extends StaticBody3D:
	var host = null
	var sys: String = ""
	func use() -> void:
		if host != null:
			host.power._fault_fix(sys)

func _fault_fix(sys: String) -> void:
	if not site._faults.get(sys, false):
		site._hud_flash("this system is fine")
		Sfx.play("denied", -18.0)
		return
	if Inventory.res_count("irid") < 2:
		site._hud_flash("repair needs 2 iridium")
		Sfx.play("denied", -14.0)
		return
	Inventory.remove_res("irid", 2)
	site._faults[sys] = false
	_fault_light(sys)
	Sfx.play("smelt", -8.0)
	site._hud_flash("%s REPAIRED" % sys.to_upper())

func _fault_light(sys: String) -> void:
	if not _fault_boxes.has(sys):
		return
	var m: StandardMaterial3D = _fault_boxes[sys]["mat"]
	var bad: bool = site._faults[sys]
	var c := Color("#ff2a2a") if bad else Color("#2bff6a")
	m.albedo_color = c
	m.emission = c
	m.emission_energy_multiplier = 2.6 if bad else 1.2

func _fault_roll(delta: float) -> void:
	_fault_t -= delta
	if _fault_t > 0.0:
		return
	_fault_t = randf_range(240.0, 420.0)
	var healthy: Array = []
	for sys in site._faults:
		if not site._faults[sys]:
			healthy.append(sys)
	if healthy.is_empty():
		return
	var sys: String = healthy[randi() % healthy.size()]
	site._faults[sys] = true
	_fault_light(sys)
	if site._on_site():
		Sfx.play("denied", -10.0)
	site._hud_flash("FAULT: %s OFFLINE -- repair box on the hull outside (2 iridium)"
		% sys.to_upper())

## one exterior repair box: hull plate + glowing status cube + label
func _fault_box(sys: String, pos: Vector3, label: String) -> void:
	var up9 := (pos - site._C).normalized()
	var bb := site.kit._bup(up9)
	var fb9 := FaultBox.new()
	fb9.host = site
	fb9.sys = sys
	var plate9 := MeshInstance3D.new()
	plate9.mesh = Surfaces.box_mesh(Vector3(1.6, 0.3, 1.6))
	plate9.material_override = Surfaces.metal(Color("#2c3242"))
	fb9.add_child(plate9)
	var cube := MeshInstance3D.new()
	cube.mesh = Surfaces.box_mesh(Vector3(0.6, 0.6, 0.6))
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material_override = cmat
	cube.position = Vector3(0, 0.6, 0)
	fb9.add_child(cube)
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(Vector3(1.7, 1.4, 1.7))
	cs.position = Vector3(0, 0.5, 0)
	fb9.add_child(cs)
	site.add_child(fb9)
	fb9.global_transform = Transform3D(bb, pos)
	var lb := Label3D.new()
	lb.text = label
	lb.font_size = 20
	lb.pixel_size = 0.006
	lb.modulate = Color("#ffb000")
	lb.outline_size = 8
	lb.outline_modulate = Color(0, 0, 0, 0.9)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	site.add_child(lb)
	lb.global_position = pos + up9 * 1.6
	_fault_boxes[sys] = {"mat": cmat, "pos": pos}
	_fault_light(sys)

## THE BREAKER. false = every facility light dies, the core goes cold,
## the A.I. goes mute, every sound stops, every service refuses.
func _set_power(on: bool) -> void:
	if site._powered == on:
		return
	site._powered = on
	for key in site._fmat_cache:
		var m: StandardMaterial3D = site._fmat_cache[key]
		m.emission_energy_multiplier = float(m.get_meta("lit_emit")) if on else 0.0
		m.albedo_color = (m.get_meta("lit_col") as Color) if on \
			else (m.get_meta("lit_col") as Color).darkened(0.82)
	for bl in site._blinks:
		var bm9 := bl["mat"] as StandardMaterial3D
		if not on:
			bm9.emission_energy_multiplier = 0.0
			bm9.albedo_color = bm9.emission * 0.05
	if site._core_mat != null:
		site._core_mat.emission_energy_multiplier = 1.5 if on else 0.0
		site._core_mat.albedo_color = Color("#fff2cf") if on else Color("#141210")
	if site._ai_mat != null:
		site._ai_mat.set_shader_parameter("talking", 0.0)
	if site._ai_sp != null and not on:
		site._ai_sp.stop()
	if site._radio_sp != null and not on:
		site._radio_on = false
		site.comms._radio_apply()
	if site._spectro_cache != null and not on:
		site._spectro_cache.set_shader_parameter("live", 0.0)
	# every speaker in the building obeys the breaker
	for ch9 in site.get_children():
		if ch9 is AudioStreamPlayer3D:
			(ch9 as AudioStreamPlayer3D).stream_paused = not on
	Sfx.play("denied" if not on else "learn", -10.0)
	site._hud_flash("BIG COMPUTER: POWER LOST -- feed the reactor" if not on
		else "BIG COMPUTER: power restored")

## every act of service pulls a real slug from the reactor
func _draw_power(cost: float) -> bool:
	if Game.facility_power < cost + 10.0:
		site._hud_flash("not enough power (%d needed). feed the reactor"
			% int(cost))
		Sfx.play("denied", -14.0)
		return false
	Game.facility_power -= cost
	return true
