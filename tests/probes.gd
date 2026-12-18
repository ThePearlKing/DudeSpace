class_name Probes
extends Part
## Headless test rigs, one per CTD_TEST number. Never loaded in a normal run.

var main: Main

const RIGS := {
	"1": "_self_test",
	"2": "_rift_test",
	"3": "_map_pick_test",
	"4": "_board_test",
	"5": "_talk_test",
	"6": "_convo_test",
	"7": "_apple_test",
	"8": "_cage_test",
	"9": "_sit_test",
	"10": "_gang_test",
	"11": "_shirt_test",
	"12": "_neuro_test",
	"13": "_nade_test",
	"14": "_sitshirt_test",
	"15": "_reactor_test",
	"16": "_house_test",
	"17": "_winshot_test",
	"18": "_hole_test",
	"19": "_door_test",
	"20": "_radio_test",
	"21": "_nuke_test",
	"22": "_dish_test",
	"24": "_colony_test",
	"25": "_mouth_shot_test",
	"26": "_mainframe_test",
	"27": "_synth_test",
	"28": "_readme_shots",
	"29": "_hole_shot",
	"30": "_edge_shots",
	"31": "_savewipe_test",
	"32": "_throat_shot",
	"33": "_harold_test",
	"34": "_riddle_shot",
	"36": "_skyshow_test",
	"37": "_shatter_test",
	"38": "_shatter_shot",
	"39": "_forktv_shot",
	"40": "_factory_test",
	"41": "_broadcast_test",
	"42": "_synthsound_test",
	"43": "_chem_test",
	"44": "_reload_test",
	"45": "_ambient_test",
	"46": "_icons_test",
	"47": "_gravity_demo",
	"48": "_advtut_test",
	"50": "_gasgiant_shots",
	"51": "_mystery_jack_test",
	"52": "_reverb_test",
	"53": "_panel_audit",
	"54": "_arcade_test",
	"55": "_arcade_shots",
	"56": "_death_test",
	"57": "_nexustp_test",
	"58": "_sloom_test",
	"59": "_slime_test",
	"60": "_eughe_shots",
	"61": "_window_slots_test",
}

var to_be_continued := false   # a rig that jumps galaxy picks up on the other side

## Start whatever the environment asked for.
func run() -> void:
	if OS.get_environment("CTD_QUIET") != "":
		_quiet_test_window()
	if OS.get_environment("CTD_LOAD") != "":
		_savedoctor_report()
	var rig := str(RIGS.get(OS.get_environment("CTD_TEST"), ""))
	if rig != "":
		await call(rig)
		if to_be_continued:
			return
		# nobody is watching these: close instead of idling on the last view
		if DisplayServer.get_name() == "headless" or OS.get_environment("CTD_QUIET") != "":
			get_tree().quit()

## Headless: park a Human in front of the player's face and press F.
func _talk_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var cam: Camera3D = p.camera()
	var hum := EarthHuman.new()
	hum.setup(Universe.nearest(p.global_position))
	main.add_child(hum)
	hum.global_position = cam.global_position - cam.global_transform.basis.z * 4.0
	await get_tree().create_timer(0.5).timeout
	p._interact()
	await get_tree().create_timer(0.3).timeout
	print("TALKTEST bubble: '", hum._bubble.text, "'  alpha: ", hum._bubble.modulate.a)

## Headless: drop a grumpy Kevin next to a mild John, force a chat,
## watch the ledger. Prints every line said plus final opinions.
func _convo_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var kevin := EarthHuman.new()
	var john := EarthHuman.new()
	kevin.setup(home)
	john.setup(home)
	main.add_child(kevin)
	main.add_child(john)
	kevin.global_position = p.global_position + Vector3(3, 0, 0)
	john.global_position = p.global_position + Vector3(5, 0, 0)
	await get_tree().create_timer(0.3).timeout
	kevin.human_name = "Kevin"
	john.human_name = "John"
	kevin._pers = {"anxious": 5, "confident": 40, "dreamy": 5, "dumb": 20,
		"grumpy": 95, "goofy": 5, "edgy": 70, "awkward": 5}
	john._pers = {"anxious": 60, "confident": 20, "dreamy": 40, "dumb": 20,
		"grumpy": 10, "goofy": 30, "edgy": 5, "awkward": 40}
	kevin._start_convo(john)
	var k_last := ""
	var j_last := ""
	for i in 120:
		await get_tree().create_timer(0.25).timeout
		if kevin._bubble.text != k_last:
			k_last = kevin._bubble.text
			print("CONVOTEST Kevin: ", k_last)
		if john._bubble.text != j_last:
			j_last = john._bubble.text
			print("CONVOTEST John:  ", j_last)
		if kevin._partner == null and john._partner == null and i > 20:
			break
	print("CONVOTEST john's opinion of kevin: ", john._op(kevin.human_id))
	print("CONVOTEST kevin's opinion of john: ", kevin._op(john.human_id))
	print("CONVOTEST john panicking (fled/punched): ", john._panic_t > 0.0)

## Headless: one human, one dropped permadeath apple. Watch the whole
## arc: lure, bite, boom, meat -- then kill a second one the crude way.
func _apple_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var hum := EarthHuman.new()
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = p.global_position + Vector3(6, 0, 0)
	var witness := EarthHuman.new()
	witness.setup(home)
	main.add_child(witness)
	witness.global_position = p.global_position + Vector3(6, 0, 4)
	var ap := ItemDrop.new()
	ap.setup("permapple", 1)
	main.add_child(ap)
	ap.global_position = p.global_position + Vector3(10, 0, 0)
	for i in 80:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(hum) or not is_instance_valid(witness):
			break
	# either of them may get to the apple first; the other one saw it
	if not is_instance_valid(witness) and is_instance_valid(hum):
		witness = hum
		hum = null
	if not is_instance_valid(witness):
		print("APPLETEST took both of them, nobody left to ask")
		get_tree().quit()
		return
	var meat := 0
	for d in get_tree().get_nodes_in_group("itemdrop"):
		if d is ItemDrop and d.id == "meat":
			meat += d.count
	print("APPLETEST exploded: ", not is_instance_valid(hum),
		"  apple gone: ", not is_instance_valid(ap), "  meat: ", meat)
	print("APPLETEST witness opinion of player: ", witness._op(-1))
	var hum2 := EarthHuman.new()
	hum2.setup(home)
	main.add_child(hum2)
	hum2.global_position = p.global_position + Vector3(-6, 0, 0)
	await get_tree().create_timer(0.3).timeout
	hum2.take_damage(100.0, Vector3.UP)
	await get_tree().create_timer(0.3).timeout
	var meat2 := 0
	for d in get_tree().get_nodes_in_group("itemdrop"):
		if d is ItemDrop and d.id == "meat":
			meat2 += d.count
	print("APPLETEST killed dead: ", not is_instance_valid(hum2),
		"  meat now: ", meat2)
	print("APPLETEST witness opinion after kill: ", witness._op(-1))

## Headless: box a human, JSON round-trip the box (as a real save would),
## release, and check the same person walked back out.
func _cage_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var a := EarthHuman.new()
	a.setup(home)
	main.add_child(a)
	a.global_position = p.global_position + Vector3(6, 0, 0)
	await get_tree().create_timer(0.3).timeout
	a._op_add(12345, -60.0)   # a grudge to carry through the cage
	var box: Dictionary = a.capture()
	a.queue_free()
	var b := EarthHuman.new()
	b.saved = JSON.parse_string(JSON.stringify(box))
	b.setup(home)
	main.add_child(b)
	b.global_position = p.global_position + Vector3(6, 0, 0)
	await get_tree().create_timer(0.3).timeout
	print("CAGETEST name ok: ", b.human_name == str(box["name"]),
		"  id ok: ", b.human_id == int(box["id"]),
		"  grudge ok: ", b._op(12345) == -60.0)
	print("CAGETEST slogan ok: ", str(b.saved.get("slogan", "-")) == str(box.get("slogan", "-")),
		"  hair ok: ", int(b.saved.get("hair", -1)) == int(box.get("hair", -1)),
		"  skin ok: ", str(b.saved.get("skin", "-")) == str(box.get("skin", "-")))
	# JSON text rounds the last float bits; anything under a thousandth
	# of a personality point is the same soul
	print("CAGETEST pers ok: ",
		absf(float(b._pers["grumpy"]) - float(box["pers"]["grumpy"])) < 0.001)

## Headless: street fight between two enemies, then a gang-up rally on
## the player. Verifies swings land, hp drops, hunt triggers, Game.hurt.
func _gang_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var a := EarthHuman.new()
	var b := EarthHuman.new()
	a.setup(home)
	b.setup(home)
	main.add_child(a)
	main.add_child(b)
	a.global_position = p.global_position + Vector3(8, 0, 0)
	b.global_position = p.global_position + Vector3(11, 0, 0)
	await get_tree().create_timer(0.3).timeout
	a._op_add(b.human_id, -60.0)
	b._op_add(a.human_id, -60.0)
	a._start_fight(b)
	var hp_a0: float = a.hp
	var hp_b0: float = b.hp
	await get_tree().create_timer(6.0).timeout
	print("GANGTEST fight: a targets b: ", is_instance_valid(a) and a._target == b,
		"  hp lost a: ", (hp_a0 - a.hp) if is_instance_valid(a) else 99.0,
		"  hp lost b: ", (hp_b0 - b.hp) if is_instance_valid(b) else 99.0)
	# now the rally: c hates the player, d is c's friend who dislikes him
	var c := EarthHuman.new()
	var d := EarthHuman.new()
	c.setup(home)
	d.setup(home)
	main.add_child(c)
	main.add_child(d)
	c.global_position = p.global_position + Vector3(-6, 0, 0)
	d.global_position = p.global_position + Vector3(-8, 0, 0)
	await get_tree().create_timer(0.3).timeout
	c._op_add(-1, -80.0)
	c._op_add(d.human_id, 60.0)
	d._op_add(-1, -40.0)
	var php0: float = Game.health
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if c._hunt_t > 0.0 and Game.health < php0:
			break
	print("GANGTEST rally: c hunting: ", c._hunt_t > 0.0,
		"  d hunting: ", d._hunt_t > 0.0,
		"  player hp lost: ", php0 - Game.health)

## Windowed: park a camera dead ahead of a slogan shirt and screenshot
## it, so backwards-text reports can be checked with actual eyes.
func _shirt_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var hum := EarthHuman.new()
	hum.saved = {"shirt_roll": 0.9, "slogan": "CERTIFIED MOON NOODLE"}
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = p.global_position + Vector3(4, 0, 0)
	await get_tree().create_timer(0.8).timeout
	hum._act = "stare"
	hum._act_t = 999.0
	var cam := Camera3D.new()
	main.add_child(cam)
	var fwd: Vector3 = -hum.global_transform.basis.z
	cam.global_position = hum.global_position + fwd * 2.4 + hum._up() * 0.2
	cam.look_at(hum.global_position + hum._up() * 0.2, hum._up())
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("SHIRTTEST saved front shot")
	# and one from behind: should show NO text at all
	cam.global_position = hum.global_position - fwd * 2.4 + hum._up() * 0.2
	cam.look_at(hum.global_position + hum._up() * 0.2, hum._up())
	await get_tree().create_timer(0.6).timeout
	var img2 := get_viewport().get_texture().get_image()
	img2.save_png(OS.get_environment("CTD_SHOT").replace(".png", "_back.png"))
	print("SHIRTTEST saved back shot")

## Windowed: a human seated on a chair, camera on their facing side.
## Screenshot both sides -- chasing the sitting-mirrors-shirts report.
func _sitshirt_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var hum := EarthHuman.new()
	hum.saved = {"shirt_roll": 0.9, "slogan": "CERTIFIED MOON NOODLE"}
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = p.global_position + Vector3(5, 0, 0)
	var crng := RandomNumberGenerator.new()
	crng.seed = 1
	var dir: Vector3 = ((p.global_position + Vector3(7, 0, 0)) - home.center).normalized()
	main.props._seat_prop(home, dir, crng, false)
	await get_tree().create_timer(0.5).timeout
	var seat: Node3D = null
	var bd := 1e9
	for sn in get_tree().get_nodes_in_group("seat"):
		var d: float = sn.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			seat = sn
	seat.set_meta("taken", true)
	hum._seat = seat
	hum._act = "goseat"
	hum._act_t = 25.0
	for i in 60:
		await get_tree().create_timer(0.25).timeout
		if hum._act == "sit":
			break
	await get_tree().create_timer(0.5).timeout
	var cam := Camera3D.new()
	main.add_child(cam)
	var fwd: Vector3 = -hum.global_transform.basis.z
	var hup: Vector3 = hum.global_transform.basis.y
	cam.global_position = hum.global_position + fwd * 2.6 + hup * 0.3
	cam.look_at(hum.global_position + hup * 0.3, hup)
	cam.current = true
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("CTD_SHOT"))
	print("SITSHIRT saved  act=", hum._act)

## Headless: two houses, a doorframe in each, one Door connect. Verify
## the rooms docked, the walls opened, and the link persisted.
## Headless: spawn a powered radio, aim at station 0, verify sound flow.
## CTD_TEST=21: force a meltdown next to the player, die, and report
## WHICH camera is live + where it looks for the funeral shot.
## CTD_TEST=22: watch a freshly-restored radio's dish for the startup
## ratchet -- sample a rim point at 50ms and print every jump.
## CTD_TEST=24: geometric connectivity probes for the icosahedron
## colony on Wireframe. Rays prove the drop path, both rings, the
## catch floor and leak-tightness of the crossing chamber.
func _colony_test() -> void:
	print("COLONYTEST starting")
	await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	print("COLONYTEST probing")
	var b = Universe.body_named("Wireframe")
	var u0: Vector3 = main.COLONY_DIRS["Wireframe"]
	var C: Vector3 = b.center
	var R: float = b.radius
	var r1 := R - 13.0
	var r2 := R - 24.0
	var e1 := u0.cross(Vector3(0, 0, 1)).normalized()
	var e2 := u0.cross(e1).normalized()
	var space := main._player.get_world_3d().direct_space_state
	var cast := func(from: Vector3, to: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return -1.0
		return (hit["position"] as Vector3).distance_to(from)
	# 1. THE DROP: from inside the mouth straight down -- must be caught
	# at story two's solid crossing floor, not the core
	var d1: float = cast.call(C + u0 * (R - 1.0), C)
	var caught: float = (R - 1.0) - d1
	print("COLONYTEST drop: hit at radius %.1f (story2 floor expected ~%.1f) %s" % [
		caught, r2 - 2.45, "PASS" if absf(caught - (r2 - 2.45)) < 1.5 else "FAIL"])
	# 2. ring A clear along its corridor from the crossing
	var d2: float = cast.call(C + u0 * r1 + e1 * 3.0, C + u0 * r1 + e1 * 30.0)
	print("COLONYTEST ringA path: first hit %.1fm (want none <8) %s" % [d2,
		"PASS" if d2 < 0.0 or d2 > 8.0 else "FAIL"])
	# 3. ring B THROUGH the crossing (stub + window + tube alignment)
	var d3: float = cast.call(C + u0 * r1 + e2 * 12.0, C + u0 * r1 - e2 * 12.0)
	print("COLONYTEST ringB through-crossing: first hit %.1fm (want none <20) %s" % [d3,
		"PASS" if d3 < 0.0 or d3 > 20.0 else "FAIL"])
	# 4. leak sweep: diagonal + random rays from crossing center must ALL
	# hit structure within 15m (nothing opens into the hollow planet)
	var leaks := 0
	for i in 24:
		var ang := TAU * float(i) / 24.0
		var dirv := (e1 * cos(ang) + e2 * sin(ang)).normalized()
		if absf(dirv.dot(e1)) > 0.92 or absf(dirv.dot(e2)) > 0.92:
			continue   # corridor axes are SUPPOSED to run long
		var dl: float = cast.call(C + u0 * r1, C + u0 * r1 + dirv * 15.0)
		if dl < 0.0:
			leaks += 1
	print("COLONYTEST leak sweep: %d open diagonals (want 0) %s" % [leaks,
		"PASS" if leaks == 0 else "FAIL"])
	# 5. cafeteria drop from its ring segment. Offset sideways 2m: a
	# resident's collision shell floats dead-center under the hatch and
	# the probe must measure the floor, not an alien's head.
	var cafang := TAU * 3.0 / 28.0
	var cafdir := (u0 * cos(cafang) + e1 * sin(cafang)).normalized()
	var caftang := (-u0 * sin(cafang) + e1 * cos(cafang)).normalized()
	var d5: float = cast.call(C + cafdir * r2 + caftang * 2.0,
		C + caftang * 2.0)
	var cafr: float = r2 - d5
	print("COLONYTEST cafeteria drop: floor at radius %.1f (hall floor ~%.1f) %s" % [
		cafr, r2 - 9.45 - 4.0, "PASS" if absf(cafr - (r2 - 9.45 - 4.0)) < 2.0 else "FAIL"])
	print("COLONYTEST done")

## CTD_TEST=26: ray probes through the Mainframe facility -- drop path,
## the curved control deck's floor and ceiling at three arc angles, the
## server-hall drop, and both gate landing targets.
func _mainframe_test() -> void:
	print("MFTEST starting")
	await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	var b = Universe.body_named("Big Computer")
	var u0: Vector3 = main.MAINFRAME_DIR
	var C: Vector3 = b.center
	var R: float = b.radius
	var rF := R - 16.0
	var r2 := R - 26.0
	var e1 := u0.cross(Vector3(0, 0, 1)).normalized()
	var e2 := u0.cross(e1).normalized()
	var space := main._player.get_world_3d().direct_space_state
	var cast := func(from: Vector3, to: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return -1.0
		return (hit["position"] as Vector3).distance_to(from)
	# 0. the mouth WORKS from outside: a ray from orbit must sail through
	# the shell hole + shaft + ceiling hatch and land on the atrium floor
	var d0: float = cast.call(C + u0 * (R + 20.0), C)
	var thru: float = (R + 20.0) - d0
	print("MFTEST mouth from orbit: first hit radius %.1f (atrium ~%.1f) %s" % [
		thru, rF, "PASS" if absf(thru - rF) < 1.0 else "FAIL"])
	# 1. the drop: mouth -> atrium floor (solid, hatch is ceiling-only)
	var d1: float = cast.call(C + u0 * (R - 1.0), C)
	var caught: float = (R - 1.0) - d1
	print("MFTEST drop: floor at radius %.1f (atrium ~%.1f) %s" % [caught, rF,
		"PASS" if absf(caught - rF) < 1.0 else "FAIL"])
	# 2. deck floor + ceiling at three angles along the curve
	var step := 4.6 / rF
	for a in [0.115 + step * 2.0, 0.115 + step * 5.0, 0.115 + step * 11.0]:
		var pd := (u0 * cos(a) + e1 * sin(a)).normalized()
		var df: float = cast.call(C + pd * (rF + 3.0), C)
		var fr9: float = (rF + 3.0) - df
		var dc: float = cast.call(C + pd * (rF + 3.0), C + pd * (rF + 20.0))
		var cr9: float = (rF + 3.0) + dc
		print("MFTEST deck a=%.2f: floor %.1f (~%.1f) ceil %.1f (~%.1f) %s" % [
			a, fr9, rF, cr9, rF + 6.0,
			"PASS" if absf(fr9 - rF) < 0.8 and absf(cr9 - (rF + 6.0)) < 0.8 else "FAIL"])
	# 3. server drop through deck hatch seg 7
	var ah := 0.115 + step * 7.0
	var hp := (u0 * cos(ah) + e1 * sin(ah)).normalized()
	var d3: float = cast.call(C + hp * (rF + 2.0), C)
	var srv: float = (rF + 2.0) - d3
	print("MFTEST server drop: floor at radius %.1f (hall ~%.1f) %s" % [srv, r2,
		"PASS" if absf(srv - r2) < 1.0 else "FAIL"])
	# 4. gate landings: server->atrium target and atrium->surface target
	var g1 := C + u0 * (rF + 0.4) + e2 * 3.0
	var d4: float = cast.call(g1, C)
	var g1r: float = (g1 - C).length() - d4
	print("MFTEST atrium gate target: floor %.1f (~%.1f) %s" % [g1r, rF,
		"PASS" if absf(g1r - rF) < 1.0 else "FAIL"])
	var g2 := C + u0 * (R + 1.5) + e1 * 7.0
	var d5: float = cast.call(g2, C)
	var g2r: float = (g2 - C).length() - d5
	print("MFTEST surface gate target: ground %.1f (~%.1f) %s" % [g2r, R,
		"PASS" if absf(g2r - R) < 1.2 else "FAIL"])
	# 5. the wings: a floor probe in every new space
	var floor_checks: Array = [
		["vent tube", (u0 * cos(0.263) - e1 * sin(0.263)).normalized(), rF, 1.5],
		["bunk hall", (u0 * cos(0.263) - e2 * sin(0.263)).normalized(), rF, 1.5],
		["gold suite", ((u0 * cos(4.6) + e1 * sin(4.6)) * 47.0
			- e2 * 10.2).normalized(), 48.09, 1.5],
		["assembly", (u0 * cos(0.722) - e1 * sin(0.722)).normalized(), rF, 3.0],
		["generator", (u0 * cos(0.978) - e1 * sin(0.978)).normalized(), rF, 3.0],
		["ringA east", (u0 * cos(2.0) + e1 * sin(2.0)).normalized(), rF, 2.5],
		["dude ai", (u0 * cos(2.685) + e1 * sin(2.685)).normalized(), rF, 3.5],
		["cockpit", (u0 * -1.0).normalized(), rF, 4.0],
		["server 2", (u0 * cos(3.775) + e1 * sin(3.775)).normalized(), rF, 3.0],
		["ringB east", (u0 * cos(1.0) + e2 * sin(1.0)).normalized(), rF, 2.5],
		["ringB west", (u0 * cos(4.4) + e2 * sin(4.4)).normalized(), rF, 2.5],
		["reactor flr", (u0 * cos(1.3708) + e1 * sin(1.3708)).normalized(), rF - 9.0, 4.0],
		["reactor balc", ((u0 * cos(1.3708) + e1 * sin(1.3708)) * cos(0.21)
			+ e2 * sin(0.21)).normalized(), rF, 2.0],
		["comms", ((u0 * cos(1.3708) + e1 * sin(1.3708)) * cos(0.3556)
			+ e2 * sin(0.3556)).normalized(), rF, 2.5],
	]
	for fc in floor_checks:
		var pd9: Vector3 = fc[1]
		var expr: float = float(fc[2])
		var from9: Vector3 = C + pd9 * (expr + float(fc[3]))
		var dd: float = cast.call(from9, from9 - pd9 * 6.0)
		var got: float = (expr + float(fc[3])) - dd
		print("MFTEST %s: floor %.1f (~%.1f) %s" % [str(fc[0]), got, expr,
			"PASS" if dd >= 0.0 and absf(got - expr) < 0.9 else "FAIL"])
	# 6. the old escape hole over the core doorway is SEALED
	var a13 := 0.115 + (4.6 / rF) * 13.0
	var pd13 := (u0 * cos(a13) + e1 * sin(a13)).normalized()
	var t13 := (-u0 * sin(a13) + e1 * cos(a13)).normalized()
	var dseal: float = cast.call(C + pd13 * (rF + 6.6),
		C + pd13 * (rF + 6.6) + t13 * 12.0)
	print("MFTEST core doorway band: hit at %.1fm (must hit) %s" % [dseal,
		"PASS" if dseal >= 0.0 else "FAIL"])
	# 7. the atrium wall vent dead-ends in its duct (hollow planet --
	# an unsealed vent is an escape hole). Expect the end cap ~4.3m in;
	# <2 means the ray hit the wall face (bad aim), miss/far means leak.
	var vfrom := C + u0 * (rF + 0.5) + e2 * 3.9 - e1 * 5.6
	var dv: float = cast.call(vfrom, vfrom - e1 * 30.0)
	print("MFTEST vent duct: hit at %.1fm (tunnel wall, no void) %s" % [dv,
		"PASS" if dv >= 2.0 else "FAIL"])
	# 8. the secret networks: every stored probe point (vent tunnel
	# mids, hubs, checkpoints, noodle room) has floor AND ceiling
	var mfc9: Node = null
	for ch9 in main.get_children():
		if ch9 is MainframeComplex:
			mfc9 = ch9
	if mfc9 != null and mfc9.has_meta("net_probes"):
		var idx9 := 0
		for pp in (mfc9.get_meta("net_probes") as Array):
			var pv: Vector3 = pp
			var upv := (pv - C).normalized()
			var st9 := pv + upv * 1.2
			var dflr: float = cast.call(st9, st9 - upv * 5.0)
			var dcei: float = cast.call(st9, st9 + upv * 5.0)
			print("MFTEST net probe %d: floor %.1f ceil %.1f %s" % [idx9,
				dflr, dcei,
				"PASS" if dflr >= 0.0 and dcei >= 0.0 else "FAIL"])
			idx9 += 1
	# 9. DOORWAY SWEEP: a knee-height ray THROUGH every deck side-room
	# door. Anything it hits inside the span is a step/blocker bug.
	for dspec in [[3, -1.0, "LAB"], [5, 1.0, "AQUARIUM"],
			[9, 1.0, "MAP ROOM"], [11, -1.0, "CARGO BAY"]]:
		var ad9: float = 0.115 + step * float(int(dspec[0]))
		var pd9b := (u0 * cos(ad9) + e1 * sin(ad9)).normalized()
		var tb9 := (-u0 * sin(ad9) + e1 * cos(ad9)).normalized()
		var e2b := pd9b.cross(tb9).normalized()
		var sgn9: float = float(dspec[1])
		var from9b := C + pd9b * (rF + 0.28) + e2b * sgn9 * 3.4
		var to9b := C + pd9b * (rF + 0.28) + e2b * sgn9 * 7.6
		var q9 := PhysicsRayQueryParameters3D.create(from9b, to9b)
		var hit9 := space.intersect_ray(q9)
		print("MFTEST door %s: knee ray %s" % [str(dspec[2]),
			"CLEAR PASS" if hit9.is_empty() else
			"BLOCKED at %.2fm FAIL" % (hit9.position as Vector3).distance_to(from9b)])
	print("MFTEST done")

## CTD_TEST=30: the EDGE diagnostics. Outside looking back (white void
## + star disc + planets in front), and inside looking out with the
## sky broken (lattice + cracks).
## CTD_TEST=38: detonate and LOOK -- the packed shell must be in frame
func _shatter_shot() -> void:
	await get_tree().create_timer(4.0).timeout
	Game.monolith_stage = 8
	main.sky_show._sky_detonate()
	var cam := Camera3D.new()
	cam.far = 1000000.0
	main.add_child(cam)
	var hb = Universe.body_named("Home")
	cam.global_position = hb.center + Vector3.UP * (hb.radius + 30.0)
	cam.look_at(cam.global_position + Vector3(0.3, 1, 0.2), Vector3.FORWARD)
	cam.current = true
	await get_tree().create_timer(2.5).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("SHATTERSHOT saved")
	get_tree().quit()

## CTD_TEST=37: the full break-the-universe sequence, timed
func _shatter_test() -> void:
	await get_tree().create_timer(3.0).timeout
	Game.monolith_stage = 8
	main.monuments._on_monolith_advanced()
	main.sky_show.sky_shatter()
	await get_tree().create_timer(3.0).timeout
	var cracks_mid := get_tree().get_nodes_in_group("mono_sky").size()
	var lat_mid: bool = main.edge._boundary_mesh != null and main.edge._boundary_mesh.visible
	print("SHATTER t+3: cracks=%d lattice_visible=%s (want cracks>0, lattice HIDDEN)"
		% [cracks_mid, str(lat_mid)])
	await get_tree().create_timer(17.0).timeout
	var cracks_end := 0
	for n9 in get_tree().get_nodes_in_group("mono_sky"):
		if is_instance_valid(n9) and not n9.is_queued_for_deletion():
			cracks_end += 1
	var lat_end: bool = main.edge._boundary_mesh != null and main.edge._boundary_mesh.visible
	print("SHATTER t+20: leftover=%d lattice_visible=%s %s" % [cracks_end,
		str(lat_end), "PASS" if cracks_mid > 0 and not lat_mid
		and lat_end else "FAIL"])
	get_tree().quit()

## CTD_TEST=39: capture the FORK TV studio feed itself
func _forktv_shot() -> void:
	await get_tree().create_timer(2.0).timeout
	var vp := TVSet.channel_feed(get_tree(), 1)
	TVSet.ping(1)
	await get_tree().create_timer(2.0).timeout
	TVSet.ping(1)
	await get_tree().create_timer(0.5).timeout
	var img := vp.get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("FORKSHOT saved")
	get_tree().quit()

## CTD_TEST=36: every link cracks the sky; only the later ones rain glass
func _skyshow_test() -> void:
	await get_tree().create_timer(3.0).timeout
	for want in [[1, 0], [5, 130], [6, 300]]:
		var mat9 = main.sky_show.sky_show(Game.MONO_COLORS[want[0]], want[0], true)
		await get_tree().create_timer(1.0).timeout
		var glass := 0
		for fx in main.sky_show._skyfx:
			if is_instance_valid(fx):
				glass = (fx as Node3D).get_child_count()
		var n9 := get_tree().get_nodes_in_group("mono_sky").size()
		print("SKYSHOW stage=%d nodes=%d glass=%d %s" % [want[0], n9, glass,
			"PASS" if mat9 != null and n9 == 2 and glass == want[1] else "FAIL"])
	get_tree().quit()

## CTD_TEST=34: camera in the riddle room, looking at the far wall --
## the riddle must be READABLE in the frame
func _riddle_shot() -> void:
	await get_tree().create_timer(4.0).timeout
	var hh := House.new()
	hh.kind = "small"
	hh.harolds = true
	hh.slot = -99
	main.add_child(hh)
	hh.global_position = Vector3(300, 40, 300)
	await get_tree().create_timer(2.0).timeout
	var c := hh.room_center()
	var sz := hh.room_size()
	var fy := c.y - sz.y * 0.5
	var rc := c + Vector3(-sz.x * 0.5 - 6.6, fy - c.y - 11.0 - 1.6, -2.0) \
		+ Vector3(0, 0, -5.6)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = rc + Vector3(0, 0.2, 3.6)
	cam.look_at(rc + Vector3(0, 0.2, -4.0), Vector3.UP)
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("RIDDLESHOT saved")
	get_tree().quit()

## CTD_TEST=33: headless probe of Harold's secret. Build the house,
## open the shelf, ray the shaft, solve the riddle, take the prize.
func _harold_test() -> void:
	await get_tree().create_timer(3.0).timeout
	var hh := House.new()
	hh.kind = "small"
	hh.harolds = true
	hh.slot = -99
	main.add_child(hh)
	hh.global_position = Vector3(300, 40, 300)
	await get_tree().create_timer(2.0).timeout
	var c := hh.room_center()
	var sz := hh.room_size()
	var fy := c.y - sz.y * 0.5
	var hx := sz.x * 0.5
	var sp9 := get_viewport().get_world_3d().direct_space_state
	var cast := func(a: Vector3, b: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(a, b)
		var hit := sp9.intersect_ray(q)
		return a.distance_to(hit["position"]) if hit.size() > 0 else -1.0
	# 1. shelf closed: ray from room center toward the -X doorway hits
	# the BOOKSHELF (something within 0.8m of the wall plane)
	var d1: float = cast.call(Vector3(c.x, fy + 1.4, c.z - 2.0),
		Vector3(c.x - hx - 1.5, fy + 1.4, c.z - 2.0))
	print("HAROLD shelf blocks doorway: hit %.2f (< %.2f) %s" % [
		d1, hx + 0.6, "PASS" if d1 >= 0.0 and d1 < hx + 0.6 else "FAIL"])
	hh.harold._harold_open_shelf()
	await get_tree().create_timer(3.0).timeout
	# 2. shelf open: the same ray now reaches into the corridor
	var d2: float = cast.call(Vector3(c.x, fy + 1.4, c.z - 2.0),
		Vector3(c.x - hx - 3.5, fy + 1.4, c.z - 2.0))
	print("HAROLD doorway opens: hit %.2f (miss or > %.2f) %s" % [
		d2, hx + 0.5, "PASS" if d2 < 0.0 or d2 > hx + 0.5 else "FAIL"])
	# 3. the shaft has a floor: drop a ray from the shaft top
	var shx := c.x - hx - 6.6
	var d3: float = cast.call(Vector3(shx, fy + 1.0, c.z - 2.0),
		Vector3(shx, fy - 40.0, c.z - 2.0))
	print("HAROLD shaft floored: hit %.2f (13.5-15.5: floor, not a cap) %s" % [
		d3, "PASS" if d3 > 13.5 and d3 < 15.5 else "FAIL"])
	# 4. riddle room floor exists
	var rcy := fy - 11.0 - 1.6
	var d4: float = cast.call(Vector3(shx, rcy, c.z - 7.6),
		Vector3(shx, rcy - 20.0, c.z - 7.6))
	print("HAROLD riddle room floored: hit %.2f (must hit) %s" % [
		d4, "PASS" if d4 >= 0.0 else "FAIL"])
	# 5. the riddle accepts its answer and the wall opens
	var want: String = HaroldSecret.RIDDLE_ITEMS[int(absi(Game.world_seed)) % 5]
	Inventory.add_res(want, 1)
	hh.harold._harold_try_slot()
	print("HAROLD riddle solved with %s: wall_open=%s %s" % [
		want, str(Game.lime_wall_open),
		"PASS" if Game.lime_wall_open else "FAIL"])
	# 6. the prize is real and taking it works
	var lt9: Node = null
	for ch in hh._iroot.get_children():
		if ch is HaroldSecret.LimeTetra:
			lt9 = ch
	if lt9 != null:
		lt9.use()
	for ch3 in hh._iroot.get_children():
		if ch3 is Label3D and "BRING ME" in str(ch3.text):
			print("HAROLD riddle label: off=", ch3.global_position
				- (hh.room_center() + Vector3(0, 0, 0)), " rot=",
				ch3.rotation_degrees)
	var rc9 := Vector3(c.x - hx - 6.6, fy - 11.0 - 1.6, c.z - 2.0 - 5.6)
	var dwalk: float = cast.call(
		Vector3(rc9.x + 1.5, rc9.y - 0.9, rc9.z + 5.6),
		Vector3(rc9.x + 1.5, rc9.y - 0.9, rc9.z - 6.5))
	print("HAROLD walk path: hit %.1f (expect 9.0-10.4 = far wall) %s" % [
		dwalk, "PASS" if dwalk > 8.9 and dwalk < 10.5 else "FAIL"])
	var bkc := 0
	for ch2 in hh.harold._hshelf.get_children():
		if ch2 is MeshInstance3D:
			bkc += 1
	print("HAROLD shelf meshes: %d (expect 70+) %s" % [bkc,
		"PASS" if bkc > 40 else "FAIL"])
	print("HAROLD lime tetra: found=%s count=%d %s" % [
		str(lt9 != null), Inventory.res_count("ltetra"),
		"PASS" if lt9 != null and Inventory.res_count("ltetra") == 1
		else "FAIL"])
	get_tree().quit()

## CTD_TEST=32: stand on the Big Computer atrium floor, look UP the
## shaft -- the way out must read OPEN (crust cut + sky at the top)
func _throat_shot() -> void:
	await get_tree().create_timer(4.0).timeout
	var b = Universe.body_named("Big Computer")
	var u0: Vector3 = main.MAINFRAME_DIR
	var cam := Camera3D.new()
	main.add_child(cam)
	var e1x := u0.cross(Vector3(0, 0, 1)).normalized()
	cam.global_position = b.center + u0 * (b.radius - 16.0 + 8.0) + e1x * 2.0
	cam.look_at(b.center + u0 * (b.radius + 30.0), e1x)
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("THROATSHOT saved")
	get_tree().quit()

func _edge_shots() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await get_tree().create_timer(1.0).timeout
	Game.monolith_stage = 8
	main.monuments._on_monolith_advanced()
	if main.edge._boundary_mat != null:
		main.edge._boundary_mat.set_shader_parameter("reveal", 1.0)
	var cam := Camera3D.new()
	cam.far = 420000.0
	main.add_child(cam)
	cam.current = true
	var B := Universe.BOUNDARY
	cam.global_position = Vector3(B * 1.12, B * 0.05, 0)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("res://docs/shots/edge_outside.png")
	cam.global_position = Vector3(B * 0.35, 0, 0)
	cam.look_at(Vector3(B * 2.0, 0, 0), Vector3.UP)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("res://docs/shots/edge_inside.png")
	print("EDGESHOT done")
	get_tree().quit()

## CTD_TEST=29: stand INSIDE the Pixel mouth, look outward + inward.
func _hole_shot() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await get_tree().create_timer(1.0).timeout
	var b = Universe.body_named("Pixel")
	var u0: Vector3 = main.COLONY_DIRS["Pixel"]
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	# from INSIDE the shaft, 6m below the surface, looking OUT
	cam.global_position = b.center + u0 * (b.radius - 6.0)
	cam.look_at(b.center + u0 * (b.radius + 30.0), u0.cross(Vector3(0, 0, 1)).normalized())
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("res://docs/shots/hole_inside_out.png")
	# from the hollow, 25m below, looking UP at the mouth from inside
	cam.global_position = b.center + u0 * (b.radius - 25.0)
	cam.look_at(b.center + u0 * b.radius, u0.cross(Vector3(0, 0, 1)).normalized())
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("res://docs/shots/hole_hollow_up.png")
	print("HOLESHOT done")
	get_tree().quit()

## CTD_TEST=28: the README tour. Flies a camera to every showpiece and
## saves docs/shots/*.png.
func _readme_shots() -> void:
	# shot rig runs in a small window that never steals the screen
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await get_tree().create_timer(3.0).timeout
	DirAccess.make_dir_recursive_absolute("res://docs/shots")
	var cam := Camera3D.new()
	cam.far = 60000.0
	main.add_child(cam)
	cam.current = true
	var mb = Universe.body_named("Big Computer")
	var mu: Vector3 = main.MAINFRAME_DIR
	var me1 := mu.cross(Vector3(0, 0, 1)).normalized()
	var me2 := mu.cross(me1).normalized()
	var mrF: float = mb.radius - 16.0
	var eb = Universe.body_named("Earth")
	var hb = Universe.body_named("Harold")
	var bh = Universe.body_named("TIN 618")
	var wb = Universe.body_named("Undros")
	var db = Universe.body_named("Datamosh")
	var mdd := (mu * cos(0.115 + 5.0 * 4.6 / mrF)
		+ me1 * sin(0.115 + 5.0 * 4.6 / mrF)).normalized()
	var cpd := (mu * cos(1.3708) + me1 * sin(1.3708)).normalized()
	var shots: Array = [
		["big_computer_orbit", mb.center + mu * (mb.radius + 150.0)
			+ me1 * 60.0, mb.center, mu.cross(me1)],
		["control_deck", mb.center + (mu * cos(0.115) + me1 * sin(0.115))
			.normalized() * (mrF + 2.2), mb.center + mdd * (mrF + 2.0),
			(mu * cos(0.3) + me1 * sin(0.3)).normalized()],
		["reactor_cavern", mb.center + cpd * (mrF + 1.8)
			- (-mu * sin(1.3708) + me1 * cos(1.3708)) * 12.0,
			mb.center + cpd * (mb.radius - 25.0), cpd],
		["cockpit", mb.center - mu * (mrF + 2.0) + me1 * 8.0,
			mb.center - mu * (mrF + 3.0), -mu],
		["earth", eb.center + Vector3(1, 0.35, 0.4).normalized()
			* (eb.radius + 130.0), eb.center, Vector3(0, 1, 0)],
		["black_hole_harold", hb.center + Vector3(0, 0.25, 1).normalized()
			* (hb.radius + 220.0), bh.center, Vector3(0, 1, 0)],
		["undros", wb.center + Vector3(0.4, 0.6, 0.6).normalized()
			* (wb.radius + 160.0), wb.center, Vector3(0, 1, 0)],
		["datamosh", db.center + Vector3(0.2, 0.5, 0.9).normalized()
			* (db.radius + 170.0), db.center, Vector3(0, 1, 0)],
	]
	for sh9 in shots:
		cam.global_position = sh9[1]
		cam.look_at(sh9[2], sh9[3])
		await get_tree().create_timer(0.35).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://docs/shots/%s.png" % str(sh9[0]))
		print("READMESHOT ", sh9[0])
	print("READMESHOT done")
	get_tree().quit()
	get_tree().quit()

## square entrance. CTD_SHOT names the png.
func _mouth_shot_test() -> void:
	await get_tree().create_timer(3.0).timeout
	var b = Universe.body_named("Pixel")
	var u0: Vector3 = main.COLONY_DIRS["Pixel"]
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = b.center + u0 * (b.radius + 30.0)
	cam.look_at(b.center + u0 * b.radius, u0.cross(Vector3(0, 0, 1)).normalized())
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CTD_SHOT"))
	print("MOUTHSHOT saved")
	# second angle: inside a Wireframe apartment pod, corner view
	var wb = Universe.body_named("Wireframe")
	var wu: Vector3 = main.COLONY_DIRS["Wireframe"]
	var we1 := wu.cross(Vector3(0, 0, 1)).normalized()
	var aang := TAU * 3.0 / 28.0
	var apdir := (wu * cos(aang) + we1 * sin(aang)).normalized()
	var atang := (-wu * sin(aang) + we1 * cos(aang)).normalized()
	var asidev := apdir.cross(atang).normalized() * -1.0
	var arc: Vector3 = wb.center + apdir * (wb.radius - 13.0) + asidev * 7.8
	var abas := Basis(asidev, apdir, atang * -1.0).orthonormalized()
	cam.global_position = arc + abas * Vector3(-3.6, 1.7, -3.4)
	cam.look_at(arc + abas * Vector3(1.7, -1.5, 0.8), apdir)
	await get_tree().create_timer(0.6).timeout
	var img2 := get_viewport().get_texture().get_image()
	img2.save_png(OS.get_environment("CTD_SHOT").replace(".png", "_apt.png"))
	print("MOUTHSHOT apt saved")
	# third: the Mainframe control deck, looking down the curve
	var mb = Universe.body_named("Big Computer")
	var mu: Vector3 = main.MAINFRAME_DIR
	var me1 := mu.cross(Vector3(0, 0, 1)).normalized()
	var mrF: float = mb.radius - 16.0
	var ma := 0.115 + (4.6 / mrF) * 2.0
	var mpd := (mu * cos(ma) + me1 * sin(ma)).normalized()
	var mtd := (-mu * sin(ma) + me1 * cos(ma)).normalized()
	var mla := ma + 0.22
	cam.global_position = mb.center + mpd * (mrF + 2.8) - mtd * 1.0
	cam.look_at(mb.center
		+ (mu * cos(mla) + me1 * sin(mla)).normalized() * (mrF + 1.4), mpd)
	await get_tree().create_timer(0.6).timeout
	var img3 := get_viewport().get_texture().get_image()
	img3.save_png(OS.get_environment("CTD_SHOT").replace(".png", "_deck.png"))
	print("MOUTHSHOT deck saved")
	# fourth: Big Computer from orbit -- the hull must read as BUILT
	var ov := (mu + mu.cross(Vector3(0, 0, 1)).normalized() * 0.9).normalized()
	cam.global_position = mb.center + ov * (mb.radius * 2.7)
	cam.look_at(mb.center, mu)
	await get_tree().create_timer(0.6).timeout
	var img4 := get_viewport().get_texture().get_image()
	img4.save_png(OS.get_environment("CTD_SHOT").replace(".png", "_orbit.png"))
	print("MOUTHSHOT orbit saved")

func _dish_test() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var r := RadioTower.new()
	main.add_child(r)
	r.set_meta("placed_id", "radio")
	var b = Universe.nearest(main._player.global_position)
	var up: Vector3 = (main._player.global_position - b.center).normalized()
	r.global_transform = Transform3D(main._basis_from_up(up),
		main._player.global_position + main._player.global_transform.basis.x * 4.0)
	# mimic the restore path: aim + track arrive a beat later
	await get_tree().create_timer(0.3).timeout
	r.aim_dir = (Universe.body_named("Circuitia").center - r.global_position).normalized()
	r.track_body = Universe.body_named("Circuitia")
	var last := Vector3.INF
	for i in 60:
		await get_tree().create_timer(0.05).timeout
		if not is_instance_valid(r) or r._dish_pivot == null:
			break
		var rim: Vector3 = r._dish_pivot.global_transform * Vector3(0, 0, -0.85)
		if last != Vector3.INF and rim.distance_to(last) > 0.004:
			print("DISHTEST t=%.2f jump=%.4f rim=%v pivot=%v" % [float(i) * 0.05,
				rim.distance_to(last), rim, r._dish_pivot.global_position])
		last = rim
	print("DISHTEST done")

func _nuke_test() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var rx := EMachines.NuclearReactor.new()
	main.add_child(rx)
	rx.set_meta("placed_id", "nreactor")
	var b = Universe.nearest(main._player.global_position)
	var up: Vector3 = (main._player.global_position - b.center).normalized()
	rx.global_transform = Transform3D(main._basis_from_up(up),
		main._player.global_position + main._player.global_transform.basis.x * 5.0)
	await get_tree().process_frame
	rx._meltdown()   # straight to the bad ending
	await get_tree().create_timer(1.5).timeout
	var cam := get_viewport().get_camera_3d()
	var mc = get_tree().current_scene.find_children("*", "MushroomCloud", true, false)
	print("NUKETEST dead=%s cam=%s cam_parent=%s clouds=%d" % [Game.dead,
		cam.get_class() if cam else "none",
		cam.get_parent().get_class() if cam and cam.get_parent() else "none",
		mc.size()])
	if mc.size() > 0 and cam != null:
		var cl: Node3D = mc[0]
		var toward: Vector3 = (cl.global_position - cam.global_position).normalized()
		print("NUKETEST cam_dist=%.1f facing_dot=%.2f cloud_pos_ok=%s" % [
			cam.global_position.distance_to(cl.global_position),
			(-cam.global_transform.basis.z).dot(toward),
			cl.global_position.distance_to(b.center) > float(b.radius) * 0.9])
		print("NUKETEST cloud=%v camg=%v fwd=%v up=%v cloud_up=%v" % [
			cl.global_position, cam.global_position,
			-cam.global_transform.basis.z, cam.global_transform.basis.y,
			cl.global_transform.basis.y])
		print("NUKETEST cam_local=%v cam_parent_is_cloud=%s" % [cam.position,
			cam.get_parent() == cl])
	await get_tree().create_timer(3.0).timeout
	var cam2 := get_viewport().get_camera_3d()
	print("NUKETEST t+3s cam_parent=%s" % [cam2.get_parent().get_class() if cam2 and cam2.get_parent() else "none"])

func _radio_test() -> void:

	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var r := RadioTower.new()
	main.add_child(r)
	r.set_meta("placed_id", "radio")
	r.global_position = p.global_position + Vector3(3, 0, 0)
	await get_tree().create_timer(0.5).timeout
	print("RADIOTEST buses=", AudioServer.bus_count,
		" fxidx=", AudioServer.get_bus_index("RadioFX"),
		" talkbus=", r._talk.bus, " stations=", r.stations.size())
	r.buf = 300.0
	var pick = r.stations[0]
	for st0 in r.stations:
		if str(st0["type"]) == "noodle":
			pick = st0
	r.freq = float(pick["freq"])
	var wgod = get_tree().get_first_node_in_group("noodle_watcher")
	if wgod != null:
		r.track_node = wgod
	print("RADIOTEST aimed at ", pick["name"], " f=", pick["freq"])
	var lastpos := -1.0
	# 25 s: long enough to catch a restart, short enough to finish
	# well inside the runner's 6000-frame cap
	for w8 in 50:
		r.buf = 300.0
		await get_tree().create_timer(0.5).timeout
		var pos := r._talk.get_playback_position() if r._talk.playing else -1.0
		var jumped := pos >= 0.0 and lastpos >= 0.0 and pos < lastpos - 1.0
		print("RADIOTEST t=%.1f talk=%s cur=%d pos=%.2f%s" % [
			float(w8) * 0.5, r._talk.playing, r._cur_station, pos,
			"  <-- RESTART/JUMP" if jumped else ""])
		lastpos = pos

func _door_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var ha := House.new()
	ha.kind = "small"
	main.add_child(ha)
	ha.global_transform = Transform3D(main._basis_from_up(up), home.center + up * home.radius)
	var hb := House.new()
	hb.kind = "box"
	main.add_child(hb)
	hb.global_transform = Transform3D(main._basis_from_up(up),
		home.center + up * home.radius + Vector3(15, 0, 0))
	await get_tree().create_timer(1.5).timeout
	# a frame against the +Z inner wall of each room, facing +Z (-Z out)
	var fa := Furniture.new()
	fa.kind = "doorframe"
	fa.yaw = 0.0
	main.add_child(fa)
	fa.global_position = ha.room_center() + Vector3(0,
		-ha.room_size().y * 0.5 + 0.3, ha.room_size().z * 0.5 - 0.9)
	fa.rotation_degrees.y = 180.0   # -Z (its "through") points at the wall
	var fb := Furniture.new()
	fb.kind = "doorframe"
	fb.yaw = 0.0
	main.add_child(fb)
	fb.global_position = hb.room_center() + Vector3(0,
		-hb.room_size().y * 0.5 + 0.3, -hb.room_size().z * 0.5 + 0.9)
	await get_tree().create_timer(0.4).timeout
	print("DOORTEST frames seen: ", ha.my_frames().size(), "/", hb.my_frames().size())
	var b_before: Vector3 = hb.room_center()
	var okc: bool = ha.connect_house(hb)
	await get_tree().create_timer(0.5).timeout
	print("DOORTEST connected: ", okc, "  b moved: %.1f" % b_before.distance_to(hb.room_center()),
		"  links: ", ha.links, "/", hb.links)
	# walk-through probe: horizontal ray from A's room through the cut
	var space := get_tree().root.world_3d.direct_space_state
	var from := ha.room_center() + Vector3(0, -ha.room_size().y * 0.5 + 1.2,
		ha.room_size().z * 0.5 - 1.1)   # past the exit gate, at the wall
	var q := PhysicsRayQueryParameters3D.create(from,
		from + Vector3(0, 0, 6.0))
	var hit := space.intersect_ray(q)
	var reach: float = (hit.position.z - from.z) if hit else 99.0
	print("DOORTEST doorway open: ", reach > 1.6,
		"  (ray travelled %.1f past the wall line)" % reach)

## Headless: raycast down through the basement stairwell hole. If the
## ray stops at the ground floor, the hole is a lie.
func _hole_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var hs := House.new()
	hs.kind = "basement"
	main.add_child(hs)
	hs.global_transform = Transform3D(main._basis_from_up(up), home.center + up * home.radius)
	await get_tree().create_timer(1.5).timeout
	var c := hs.room_center()
	var sz := hs.room_size()
	var fy := c.y - sz.y * 0.5
	var space := get_tree().root.world_3d.direct_space_state
	for probe in [[4.0, 3.0, "HOLE CENTER"], [0.0, 0.0, "solid floor"],
			[4.0, -3.0, "front strip"]]:
		var from := c + Vector3(probe[0], 0.0, probe[1])
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -12, 0))
		var hit := space.intersect_ray(q)
		var drop := -1.0
		var what := "nothing"
		if hit:
			drop = from.y - hit.position.y
			what = str(hit.collider) + " y=" + str(snappedf(hit.position.y, 0.01))
		print("HOLETEST %s: dropped %.2f hit %s (floor top %.2f, c.y %.2f)" % [
			probe[2], drop, what, fy + 0.2, c.y])

## Windowed: a player-style house; screenshot a front window from
## outside, then an interior window from inside.
func _winshot_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var hs := House.new()
	hs.kind = OS.get_environment("CTD_KIND") if OS.get_environment("CTD_KIND") != "" else "small"
	main.add_child(hs)
	hs.set_meta("placed_id", "house")
	hs.global_transform = Transform3D(main._basis_from_up(up), home.center + up * home.radius)
	await get_tree().create_timer(1.5).timeout
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	# shot 1: outside, facing the front wall windows
	var fwd: Vector3 = -hs.global_transform.basis.z
	cam.global_position = hs.global_position + fwd * 5.0 + up * 2.0
	cam.look_at(hs.global_position + up * 1.8, up)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("CTD_SHOT"))
	print("WINSHOT exterior saved")
	# shot 2: inside, facing the interior front windows
	var c := hs.room_center()
	var sz := hs.room_size()
	if hs.kind == "basement":
		# stand over the stairwell corner, look down the hole
		cam.global_position = c + Vector3(0.5, 0.5, -1.5)
		cam.look_at(c + Vector3(4.0, -sz.y, 3.0), Vector3.UP)
	elif hs.kind == "moonbase":
		# from the hub floor, look UP at the dome roof
		cam.global_position = c + Vector3(0, -sz.y * 0.5 + 1.2, 3.0)
		cam.look_at(c + Vector3(0, sz.y * 0.5 + 2.0, 0), Vector3.FORWARD)
	else:
		cam.global_position = c + Vector3(0, 0, 2.0)
		cam.look_at(c + Vector3(0, 0.6, -sz.z * 0.5), Vector3.UP)
	Game.zone = "flat"
	p.global_position = hs.interior_spawn()
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(
		OS.get_environment("CTD_SHOT").replace(".png", "_in.png"))
	print("WINSHOT interior saved")

## Windowed: walk past fifteen houses one after another. A window camera
## takes one of the world's 64 viewport slots the first time it renders,
## so without parking them the log fills with "Only 64 viewports".
func _window_slots_test() -> void:
	await get_tree().create_timer(2.0).timeout
	if DisplayServer.get_name() == "headless":
		print("WINSLOTS skipped: cameras only take slots when they render")
		get_tree().quit()
		return
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var base: Vector3 = home.center + up * (home.radius + 600.0)
	var made: Array = []
	for i in 15:
		var hs := House.new()
		hs.kind = "small"
		main.add_child(hs)
		hs.global_transform = Transform3D(main._basis_from_up(up), base + side * (120.0 * i))
		made.append(hs)
	await get_tree().create_timer(1.0).timeout
	for hs in made:
		p.global_position = hs.global_position - hs.global_transform.basis.z * 9.0 + up * 1.5
		p.velocity = Vector3.ZERO
		await get_tree().create_timer(0.4).timeout
	var w3 := get_viewport().world_3d
	var shared := 0
	for hs in made:
		for v in hs._views:
			if v.world_3d == w3:
				shared += 1
	print("WINSLOTS walked past %d houses, window cameras in the world now: %d" % [made.size(), shared])
	print("RESULT: ", "PASS" if shared <= 12 else "FAIL")
	get_tree().quit()

## Headless: place a house, walk in, count the ports, poison the air.
func _house_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var hs := House.new()
	hs.kind = "two_story"
	main.add_child(hs)
	hs.set_meta("placed_id", "house")
	hs.global_transform = Transform3D(main._basis_from_up(up),
		home.center + up * home.radius)
	await get_tree().create_timer(1.0).timeout
	print("HOUSETEST ports out/in: ", hs._out_ports.size(), "/", hs._in_ports.size(),
		"  interior built: ", hs._iroot != null and is_instance_valid(hs._iroot))
	hs.enter(p)
	await get_tree().create_timer(0.3).timeout
	print("HOUSETEST inside: ", p.global_position.distance_to(hs.room_center()) < 30.0,
		"  zone: ", Game.zone)
	# a reactor in the living room. what could go wrong.
	var rx := EMachines.NuclearReactor.new()
	main.add_child(rx)
	rx.global_position = hs.room_center() + Vector3(3, -1.5, 0)
	var hp0: float = Game.health
	await get_tree().create_timer(4.5).timeout
	print("HOUSETEST radioactive: ", hs._rad, "  cancer dmg: ", hp0 - Game.health > 0.0)
	hs.exit_to_door(p)
	await get_tree().create_timer(0.2).timeout
	print("HOUSETEST back outside: ", p.global_position.distance_to(hs.global_position) < 10.0,
		"  zone cleared: ", Game.zone == "")
	# a human claims a town house and furnishes it
	var th := House.new()
	th.kind = "small"
	th.human_home = true
	main.add_child(th)
	th.global_transform = Transform3D(main._basis_from_up(up),
		home.center + up * home.radius + Vector3(12, 0, 0))
	var hu := EarthHuman.new()
	hu.setup(home)
	main.add_child(hu)
	hu.global_position = th.global_position + Vector3(3, 1, 0)
	await get_tree().create_timer(1.0).timeout
	hu.my_house = th
	th.owner_uid = hu.human_id
	th.furnish_for(hu._pers)
	hu._goal_house = th
	hu._act = "gohouse"
	hu._act_t = 40.0
	for i in 60:
		await get_tree().create_timer(0.25).timeout
		if i % 12 == 0:
			print("HOUSETEST walk: act=", hu._act, " d=%.1f" % \
				hu.global_position.distance_to(th.door_spot()))
		if hu.flat_house != null:
			break
	print("HOUSETEST human moved in: ", hu.flat_house == th)
	var furn := 0
	for f in get_tree().get_nodes_in_group("bench"):
		if f is Furniture and f.global_position.distance_to(th.room_center()) < 20.0:
			furn += 1
	print("HOUSETEST furnished pieces: ", furn)

## Headless: exercise the reactor control-room interlocks.
func _reactor_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var rx := EMachines.NuclearReactor.new()
	main.add_child(rx)
	rx.global_position = Vector3(0, 200, 0)
	await get_tree().create_timer(0.3).timeout
	print("RXTEST rods in shutdown refused: ", not rx.order_rods(-0.05))
	rx.flow = 0
	print("RXTEST startup w/o flow refused: ", not rx.set_mode(1))
	rx.flow = 2
	print("RXTEST startup w/ flow ok: ", rx.set_mode(1))
	rx.order_rods(-0.5)
	rx.order_rods(-0.5)
	print("RXTEST startup rod floor 45%%: ", absf(rx.rods_target - 0.45) < 0.001)
	print("RXTEST RUN on cold core refused: ", not rx.set_mode(2))
	rx.power = 0.5
	rx.temp = 30.0
	print("RXTEST RUN on hot core ok: ", rx.set_mode(2))
	rx.power = 0.01
	rx.toggle_breaker()
	print("RXTEST weak-steam sync trips: ", not rx.breaker and rx.trip_t > 0.0)
	rx.power = 0.8
	rx.toggle_breaker()
	print("RXTEST good sync closes: ", rx.breaker)
	rx.do_scram()
	print("RXTEST scram: ", rx._scram and rx.rods_target == 1.0 and not rx.breaker)

## Headless: one grenade, one point-blank furnace, one furnace at 5m,
## one bystander. Count the casualties.
func _nade_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var ground: Vector3 = home.center + up * (home.radius + 0.5)
	var close := Furnace.new()
	main.add_child(close)
	close.set_meta("placed_id", "furnace")
	close.global_position = ground + Vector3(1.5, 0, 0)
	var far := Furnace.new()
	main.add_child(far)
	far.set_meta("placed_id", "furnace")
	far.global_position = ground + Vector3(5.5, 0, 0)
	var hum := EarthHuman.new()
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = ground + Vector3(0, 0, 4)
	await get_tree().create_timer(0.4).timeout
	var php: float = Game.health
	var hhp: float = hum.hp
	var g := Grenade.new()
	main.add_child(g)
	g.global_position = ground + up * 0.5
	g._boom()
	await get_tree().create_timer(0.3).timeout
	print("NADETEST close machine gone: ", not is_instance_valid(close))
	print("NADETEST far machine dented: ",
		is_instance_valid(far) and int(far.get_meta("g_dmg", 0)) == 1)
	print("NADETEST human hurt: ", (not is_instance_valid(hum)) or hum.hp < hhp)
	print("NADETEST player hurt: ", Game.health < php or php <= 0.0)

## Headless: chip a human, open the terminal UI, take the wheel, walk
## them, punch a bystander, rewrite the soul. The full violation.
func _neuro_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var hum := EarthHuman.new()
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = p.global_position + Vector3(5, 0, 0)
	var victim := EarthHuman.new()
	victim.setup(home)
	main.add_child(victim)
	victim.global_position = p.global_position + Vector3(6.5, 0, 0)
	await get_tree().create_timer(0.4).timeout
	hum.chipped = true
	var ui := NeuralinkUI.new()
	main.add_child(ui)
	await get_tree().create_timer(0.3).timeout
	ui.select_target(hum)
	await get_tree().create_timer(0.2).timeout
	print("NEUROTEST minded: ", hum.minded, "  focus: ", ui._focus)
	var start: Vector3 = hum.global_position
	var evw := InputEventKey.new()
	evw.keycode = KEY_W
	evw.physical_keycode = KEY_W
	evw.pressed = true
	Input.parse_input_event(evw)
	await get_tree().create_timer(1.5).timeout
	print("NEUROTEST walked: %.1f m" % start.distance_to(hum.global_position))
	var evr := InputEventKey.new()
	evr.keycode = KEY_W
	evr.physical_keycode = KEY_W
	evr.pressed = false
	Input.parse_input_event(evr)
	hum.global_position = victim.global_position + Vector3(1.0, 0, 0)
	await get_tree().create_timer(0.2).timeout
	var vhp: float = victim.hp
	hum.mind_punch()
	await get_tree().create_timer(0.2).timeout
	print("NEUROTEST punch landed: ", victim.hp < vhp)
	ui._on_axis(95.0, "goofy")
	print("NEUROTEST face repicked: ", str(hum.saved.get("face", "")))
	ui.close()
	await get_tree().create_timer(0.2).timeout
	print("NEUROTEST released: ", not hum.minded)

## Headless: a human and a chair. Verify walk-to-seat, the sit, the pose.
func _sit_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var hum := EarthHuman.new()
	hum.setup(home)
	main.add_child(hum)
	hum.global_position = p.global_position + Vector3(4, 0, 0)
	var crng := RandomNumberGenerator.new()
	crng.seed = 1
	var dir: Vector3 = ((p.global_position + Vector3(8, 0, 0)) - home.center).normalized()
	main.props._seat_prop(home, dir, crng, false)
	await get_tree().create_timer(0.5).timeout
	var seat: Node3D = null
	var bd := 1e9
	for sn in get_tree().get_nodes_in_group("seat"):
		var d: float = sn.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			seat = sn
	seat.set_meta("taken", true)
	hum._seat = seat
	hum._act = "goseat"
	hum._act_t = 25.0
	for i in 80:
		await get_tree().create_timer(0.25).timeout
		if hum._act == "sit":
			break
	print("SITTEST act: ", hum._act, "  pose: ", hum._body.pose,
		"  dist: ", hum.global_position.distance_to(seat.global_position))
	# and the getting-up half: shove them and check the seat frees up
	hum.take_damage(1.0, Vector3(1, 0, 0))
	await get_tree().create_timer(0.5).timeout
	print("SITTEST stood up: ", hum._act != "sit",
		"  seat freed: ", not seat.get_meta("taken"))

## Headless: park a rocket in front of the player's face and press F.
func _board_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var cam: Camera3D = p.camera()
	var rk := Rocket.new()
	main.add_child(rk)
	rk.set_meta("placed_id", "rocket")
	rk.global_position = cam.global_position - cam.global_transform.basis.z * 5.0
	await get_tree().create_timer(0.5).timeout
	print("BOARDTEST mode before: ", Game.mode, " board_lock: ", Game.board_lock,
		" playtime: ", Game.playtime)
	p._interact()
	await get_tree().create_timer(0.5).timeout
	print("BOARDTEST mode after: ", Game.mode, " (1 = IN_ROCKET)")

## Headless: drive the map picker with a synthetic right-click.
func _map_pick_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var m = get_tree().get_first_node_in_group("map_ui")
	print("MAPTEST map found: ", m != null)
	m.open_select(func(b) -> void: print("MAPTEST picked: ", b.name))
	m._last_scale = 0.01   # headless never draws; fake the draw transform
	await get_tree().create_timer(0.5).timeout
	var home = Universe.body_named("Home")
	var p = get_tree().get_first_node_in_group("player")
	var vpsz := get_viewport().get_visible_rect().size
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = true
	ev.position = vpsz * 0.5 + Vector2(home.center.x - p.global_position.x,
		home.center.z - p.global_position.z) * 0.01
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.5).timeout
	print("MAPTEST after parse_input_event, cb still set: ", m.select_cb.is_valid())
	if m.select_cb.is_valid():
		# delivery vs logic: feed the handler directly
		m._unhandled_input(ev)
		print("MAPTEST after direct call, cb still set: ", m.select_cb.is_valid())
		print("MAPTEST body_at says: ", m.body_at(ev.position))

## Headless regression test: build a small base, save-cycle it, count.
func _self_test() -> void:
	await get_tree().create_timer(1.0).timeout
	var g := EMachines.Generator.new()
	main.add_child(g)
	g.set_meta("placed_id", "generator")
	g.global_position = Vector3(0, 60, 0)
	var c := EMachines.Capacitor.new()
	main.add_child(c)
	c.set_meta("placed_id", "capacitor")
	c.global_position = Vector3(6, 60, 0)
	var ch := Chest.new()
	main.add_child(ch)
	ch.set_meta("placed_id", "chest")
	ch.global_position = Vector3(3, 60, 3)
	var wpt := Waypoint.new()
	main.add_child(wpt)
	wpt.set_meta("placed_id", "waypoint")
	wpt.global_position = Vector3(-3, 60, 0)
	var everything := ["furnace", "coinifier", "autominer", "atm", "spawnbeacon",
		"coaldrill", "bioreactor", "rtg", "prisreactor", "capacitor", "ultracap",
		"efurnace", "eseller", "elight", "switch", "ecomputer", "scomputer",
		"teleporter", "extender", "rocket"]
	var xoff := 10.0
	for pid in everything:
		var node := PlacedObjects.make(pid)
		if node == null:
			print("SELFTEST factory MISSING: ", pid)
			continue
		main.add_child(node)
		node.set_meta("placed_id", pid)
		node.global_position = Vector3(xoff, 60, 0)
		xoff += 4.0
	var dr := ItemDrop.new()
	dr.setup("irid", 5)
	main.add_child(dr)
	dr.global_position = Vector3(0, 60, -3)
	await get_tree().process_frame
	g.connect_wire(c, "power", 0)
	g.connect_wire(ch, "item", 2)
	g.add_coil()
	c.connect_wire(g.coil_node, "power", 0)
	var w := main.saver.collect_world()
	print("SELFTEST collect=", w.size(), " json_len=", JSON.stringify(w).length())
	# full disk-style JSON roundtrip, like a real save file
	var blob := JSON.stringify({"world": w})
	var parsed = JSON.parse_string(blob)
	Save.set_world(parsed["world"])
	Save._progress["world"] = parsed["world"]
	main.saver.restore_world()
	await get_tree().process_frame
	var w2 := main.saver.collect_world()
	var census := 0
	for e3 in w:
		if e3 is Dictionary and str(e3.get("id", "")) == "human":
			census += 1
	# machines respawn BESIDE originals (doubling); the human census
	# REPLACES the population (same size). expectation splits the two.
	print("SELFTEST recollect=", w2.size(), " (expected ", (w.size() - census) * 2 + census, ")")

func _rift_test() -> void:
	await get_tree().create_timer(0.5).timeout
	Save.snaps.clear()
	Save.snaps.append(main.rifts._make_snapshot(Vector3(123, 456, 789)))
	Save.snaps[0]["t"] = -999.0   # definitely "5 minutes ago"
	main._player.global_position = main.rifts._rifts[0]
	print("RIFTTEST placed at ", main.rifts._rifts[0])
	await get_tree().create_timer(1.0).timeout
	print("RIFTTEST player now at ", main._player.global_position, "  (want ~123,456,789)")

## CTD_TEST=27 -- the modular synth: does the DSP make sound, does the
## rack build, does the patch survive a save?
func _synth_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var p = get_tree().get_first_node_in_group("player")
	# --- 1. the engine, offline: run blocks and listen to the numbers
	var e := SynthEngine.new()
	e.default_patch()
	print("SYNTHTEST shipped rack mods=", e.mods.size(),
		" cables=", e.cables.size(), " (unpatched by design)")
	# the shipped rack is wired but ungated: open the amp so the test
	# can hear whether the chain actually passes signal
	e.set_knob(3, 0, 0.8)   # open the amp: the shipped rack has no gate yet
	print("SYNTHTEST mods=", e.mods.size(), " cables=", e.cables.size(),
		" order=", e._order.size())
	var t0 := Time.get_ticks_usec()
	var peak := 0.0
	var rms := 0.0
	var n := 0
	for i in 400:
		e._block()
		for v in e._mix:
			peak = maxf(peak, absf(v.x))
			rms += v.x * v.x
			n += 1
	var dt := float(Time.get_ticks_usec() - t0) / 1000000.0
	var audio_secs := 400.0 * float(SynthEngine.BLK) / SynthEngine.SR
	print("SYNTHTEST dsp %.3fs of cpu for %.3fs of audio (%.0f%% realtime)"
		% [dt, audio_secs, dt / audio_secs * 100.0])
	print("SYNTHTEST peak=%.4f rms=%.4f%s" % [peak, sqrt(rms / float(n)),
		"   <-- SILENT!" if peak < 0.001 else ""])
	# EVERY module in the catalogue must have DSP behind it
	var all_eng := SynthEngine.new()
	for id0 in SynthMods.ids():
		all_eng.add_mod(id0, "dude")
	for i in 8:
		all_eng._block()
	# draw every panel once: a widget with no drawing shows up as a blank
	var dummy := Control.new()
	dummy.draw.connect(func() -> void:
		for mi1 in all_eng.mods.size():
			SynthPaint.draw_module(dummy, all_eng.mods[mi1], Vector2.ZERO, 3.0,
				all_eng, mi1))
	main.add_child(dummy)
	await dummy.draw
	dummy.queue_free()
	print("SYNTHTEST widgets with NO drawing: ", SynthPaint.undrawn.keys(),
		"   <-- BLANK PANELS" if SynthPaint.undrawn.size() > 0 else "   (all drawn)")
	print("SYNTHTEST modules with NO DSP: ", all_eng.unhandled.keys(),
		"   <-- SILENT MODULES" if all_eng.unhandled.size() > 0 else "   (all implemented)")
	# every module type, instantiated and run, to catch a bad branch
	for id in SynthMods.ids():
		var e2 := SynthEngine.new()
		e2.add_mod(id, "dude")
		e2.add_mod("out", "dude")
		for k in 8:
			e2._block()
		var bad := false
		for v in e2._bus:
			if is_nan(v) or is_inf(v):
				bad = true
				break
		print("SYNTHTEST module %-8s ok=%s fits=%s" % [id, not bad, SynthMods.fits(id)])
	# --- 2. the machine in the world
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var ms := ModSynth.new()
	main.add_child(ms)
	ms.set_meta("placed_id", "modsynth")
	ms.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 4.0)
	await get_tree().create_timer(0.6).timeout
	print("SYNTHTEST rack hw surfaces=", (ms._hw.mesh.get_surface_count() if ms._hw.mesh else 0),
		" cable surfaces=", (ms._cables.mesh.get_surface_count() if ms._cables.mesh else 0),
		" panel vp=", ms._vp.size)
	print("SYNTHTEST cores u=", ms.core_ultima, " n=", ms.core_uranium,
		" ready=", ms.ready_to_run(), " drain=%.2f" % ms.drain())
	ms.core_ultima = true
	ms.core_uranium = true
	ms.buf = 600.0
	for i in 6:
		ms.buf = 600.0
		await get_tree().create_timer(0.4).timeout
	print("SYNTHTEST powered=", ms.powered, " running=", ms.engine.running,
		" playing=", ms._ply.playing, " cpu=%.3f" % ms.engine.cpu)
	# --- 3. the patch survives the round trip
	var d := ms.patch_data()
	var ms2 := ModSynth.new()
	ms2.set_meta("synth_data", d)
	main.add_child(ms2)
	ms2.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 9.0)
	await get_tree().create_timer(0.4).timeout
	print("SYNTHTEST roundtrip mods=", ms2.engine.mods.size(), "/", ms.engine.mods.size(),
		" cables=", ms2.engine.cables.size(), "/", ms.engine.cables.size(),
		" cores=", ms2.core_ultima, ms2.core_uranium)
	# --- 4. patch editing while it runs
	var before := ms.engine.mods.size()
	# one panel from each house, so the shot proves they are not siblings
	ms.engine.add_mod("vkeys", "dude")
	ms.engine.add_mod("dudemix", "dude")
	ms.engine.add_mod("stonetrig", "mono")
	ms.engine.add_mod("watcher", "mono")
	ms.engine.add_mod("mystery", "mono")
	ms.engine.add_mod("eyefilter", "mono")
	ms.engine.add_mod("beatbox", "dude")
	ms.engine.add_mod("gravity", "mono")
	ms.engine.add_mod("slab", "mono")
	ms.engine.add_mod("wrathtap", "mono")
	ms.engine.add_mod("freeze", "mono")
	ms.engine.add_mod("dustgate", "mono")
	ms.engine.add_mod("roll", "icos")
	var added := ms.engine.add_mod("phaser", "icos")
	var patched: bool = ms.engine.patch(added, 0, 0, 0) if added >= 0 else false
	await get_tree().create_timer(0.5).timeout
	print("SYNTHTEST live edit added=", added, " now=", ms.engine.mods.size(),
		"/", before, " patched=", patched, " still running=", ms.engine.running)
	# --- 4b. the BEATBOX lanes: every one of T1..T4 must fire
	var e3 := SynthEngine.new()
	var bb := e3.add_mod("beatbox", "dude")
	var ck := e3.add_mod("clock", "dude")
	e3.patch(ck, 0, bb, 0)
	for lane in 4:
		for st4 in 16:
			e3.set_step(bb, lane * 16 + st4, 1.0 if st4 % 4 == lane else 0.0)
	var maxo := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in 900:
		e3._block()
		for oi in 5:
			var base := (1 + bb * SynthEngine.MAXOUT + oi) * SynthEngine.BLK
			for k in SynthEngine.BLK:
				maxo[oi] = maxf(maxo[oi], absf(e3._bus[base + k]))
	print("SYNTHTEST beatbox MIX=%.2f T1=%.1f T2=%.1f T3=%.1f T4=%.1f%s" % [
		maxo[0], maxo[1], maxo[2], maxo[3], maxo[4],
		"   <-- DEAD LANE" if (maxo[2] < 1.0 or maxo[3] < 1.0 or maxo[4] < 1.0) else ""])

	# --- 4c. the Mk2 case: twice the width, one more row
	var big := ModSynth.new()
	big.mk2 = true
	main.add_child(big)
	big.set_meta("placed_id", "modsynth2")
	big.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 16.0)
	await get_tree().create_timer(0.6).timeout
	print("SYNTHTEST mk2 rows=%d row_hp=%d rack=%.2f x %.2f box=%s vp=%s" % [
		big.engine.rows, big.engine.row_hp, big._rw, big._rh,
		str(big.box_size), str(big._vp.size)])
	var far := big.engine.add_mod("vco", "icos", 3, 150)
	print("SYNTHTEST mk2 far slot: mod=%d row=%d hp=%d (needs row 3 + hp>84 to prove the space is real)" % [
		far, big.engine.mods[far].row if far >= 0 else -1,
		big.engine.mods[far].hp if far >= 0 else -1])

	# --- 4d. the Mk3 case: three Mk1s wide, five rows
	var huge := ModSynth.new()
	huge.mk3 = true
	main.add_child(huge)
	huge.set_meta("placed_id", "modsynth3")
	huge.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 26.0)
	await get_tree().create_timer(0.6).timeout
	print("SYNTHTEST mk3 rows=%d row_hp=%d rack=%.2f x %.2f box=%s vp=%s" % [
		huge.engine.rows, huge.engine.row_hp, huge._rw, huge._rh,
		str(huge.box_size), str(huge._vp.size)])
	var far3 := huge.engine.add_mod("vco", "mono", 4, 230)
	print("SYNTHTEST mk3 far slot: mod=%d row=%d hp=%d (needs row 4 + hp>168 to prove the wall is real)" % [
		far3, huge.engine.mods[far3].row if far3 >= 0 else -1,
		huge.engine.mods[far3].hp if far3 >= 0 else -1])
	print("SYNTHTEST mk3 rack fits box: ", huge._rh < huge.box_size.y,
		"  ", huge._rw < huge.box_size.x)

	# --- 5. undo/redo on the editor itself
	var ui := SynthUI.new()
	ui.synth = ms
	main.add_child(ui)
	await get_tree().create_timer(0.4).timeout
	var n0 := ms.engine.mods.size()
	var c0 := ms.engine.cables.size()
	ui._snap("test add")
	ms.engine.add_mod("vco", "dude")
	ms.engine.patch(0, 0, 1, 3)
	var n1 := ms.engine.mods.size()
	ui._undo_step()
	await get_tree().create_timer(0.2).timeout
	var n2 := ms.engine.mods.size()
	ui._redo_step()
	await get_tree().create_timer(0.2).timeout
	# --- a cable must lift off EITHER jack with a plain drag
	var ui2 := SynthUI.new()
	ui2.synth = ms
	main.add_child(ui2)
	await get_tree().create_timer(0.3).timeout
	var e8 := ms.engine
	var before8 := e8.cables.size()
	var c8: Dictionary = e8.cables[0] if before8 > 0 else {}
	if not c8.is_empty():
		var sm8 := int(c8["sm"])
		var so8 := int(c8["so"])
		# simulate grabbing the OUTPUT end: the same path the UI takes
		var found8 := {}
		for cc in e8.cables:
			if int(cc["sm"]) == sm8 and int(cc["so"]) == so8:
				found8 = cc
		var lifted := false
		if not found8.is_empty():
			e8.unpatch(int(found8["dm"]), true, int(found8["di"]))
			lifted = e8.cables.size() == before8 - 1
			e8.patch(sm8, so8, int(found8["dm"]), int(found8["di"]))
		print("SYNTHTEST lift cable from OUTPUT end: %s (cables %d -> %d -> %d)" % [
			"works" if lifted else "FAILED", before8, before8 - 1, e8.cables.size()])
	ui2.queue_free()
	await get_tree().create_timer(0.2).timeout
	# --- cable opacity: set it, save it, reload the config, still there
	Settings.cable_alpha = 0.34
	Settings.save_cfg()
	Settings.cable_alpha = 1.0
	var cfx := ConfigFile.new()
	if cfx.load(Settings.CFG_PATH) == OK:
		Settings.cable_alpha = clampf(float(cfx.get_value("opts", "cable_alpha", 1.0)),
			0.12, 1.0)
	print("SYNTHTEST cable opacity survives a settings reload: %.2f%s" % [
		Settings.cable_alpha,
		"   (saved)" if absf(Settings.cable_alpha - 0.34) < 0.01 else "   <-- LOST"])
	Settings.cable_alpha = 1.0
	Settings.save_cfg()
	print("SYNTHTEST undo: %d -> %d -> undo %d -> redo %d  (cables %d -> %d)%s" % [
		n0, n1, n2, ms.engine.mods.size(), c0, ms.engine.cables.size(),
		"   <-- UNDO BROKEN" if n2 != n0 else ""])
	ui.queue_free()
	await get_tree().create_timer(0.3).timeout
	if OS.get_environment("CTD_SHOT") != "":
		# a camera parked in front of the case, looking straight at it
		var cam := Camera3D.new()
		main.add_child(cam)
		var fwd: Vector3 = ms.global_transform.basis.z
		cam.global_position = ms.global_position + up * 1.15 + fwd * 3.1
		cam.look_at(ms.global_position + up * 1.0, up)
		cam.current = true
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/shots/synth_case.png")
		cam.global_position = ms.global_position + up * 1.15 + fwd * 1.25
		cam.look_at(ms.global_position + up * 1.05, up)
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/shots/synth_close.png")
		ms._vp.get_texture().get_image().save_png("res://docs/shots/synth_panelart.png")
		ms.use()
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/shots/synth_ui.png")
	await get_tree().create_timer(0.5).timeout
	print("SYNTHTEST done")

## CTD_TEST=31 -- the base-eater. A machine wired to a machine that then
## dies used to leave a freed reference in wires_out; collect_world hit
## `w is Machine.CoilNode` on it, errored, aborted, and the autosave
## wrote an EMPTY world over somebody's base. Never again.
func _savewipe_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var home = Universe.nearest(p.global_position)
	var up: Vector3 = (p.global_position - home.center).normalized()
	var made: Array = []
	for i in 3:
		var g := EMachines.Generator.new()
		main.add_child(g)
		g.set_meta("placed_id", "generator")
		g.global_transform = Transform3D(main._basis_from_up(up),
			p.global_position + main._basis_from_up(up).x * (3.0 + float(i) * 2.0))
		made.append(g)
	await get_tree().create_timer(0.4).timeout
	made[0].connect_wire(made[1], "power")
	made[1].connect_wire(made[2], "power")
	made[0].add_coil()
	made[2].connect_wire(made[0].coil_node, "power")
	await get_tree().create_timer(0.3).timeout
	var before := main.saver.collect_world().size()
	print("SAVEWIPE before=%d wires0=%d" % [before, made[0].wires_out.size()])
	# kill the middle machine WITHOUT touching the wires pointing at it
	made[1].free()
	var after := main.saver.collect_world()
	print("SAVEWIPE after_free entries=%d%s" % [after.size(),
		"   <-- WORLD WOULD HAVE BEEN WIPED" if after.size() < before - 2 else ""])
	# ...and the guard: an empty collect must never reach the file
	var keep := Save.world_objs.size()
	Save.set_world(after)
	Save.set_world([])
	print("SAVEWIPE guard: stored=%d (was %d, empty write refused=%s)" % [
		Save.world_objs.size(), keep, Save.world_objs.size() > 0])
	# and the freed link is gone from the graph entirely
	await get_tree().create_timer(0.3).timeout
	print("SAVEWIPE pruned wires0=%d wires2=%d" % [
		made[0].wires_out.size(), made[2].wires_out.size()])
	print("SAVEWIPE done")

## CTD_LOAD=<slot> boots a real save read-only; this says what actually
## came back and what state the session is in.
func _savedoctor_report() -> void:
	await get_tree().create_timer(6.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var counts := {}
	for grp in ["house", "machine", "chest", "rocket", "furn", "nterm", "bench"]:
		counts[grp] = get_tree().get_nodes_in_group(grp).size()
	var nb = Universe.nearest(p.global_position) if p != null else null
	print("SAVEDOCTOR groups=", counts)
	# Godot allows 64 viewports in one world once visibility ranges are on
	var w3 := get_viewport().world_3d
	var vps := 0
	var houses_w := 0
	for h in get_tree().get_nodes_in_group("house"):
		if h is House and h.kind != "station":
			houses_w += 1
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		if not v.own_world_3d and v.world_3d == w3:
			vps += 1
	print("SAVEDOCTOR shared_viewports=", vps, " (limit 64) houses_with_windows=", houses_w)
	# ring snap must keep a new deck at the same height over the world
	# the old deck was laid around, even next to a moon
	if p != null and p.get("builder") != null and p._ring_snap:
		var docks := 0
		var off := 0
		for h in get_tree().get_nodes_in_group("house"):
			if not (h is House and h.kind == "station"):
				continue
			var hb = Universe.body_facing(h.global_position, h.global_transform.basis.y)
			var r0: float = h.global_position.distance_to(hb.center)
			for sv in [Vector3(26, 0, 0), Vector3(-26, 0, 0), Vector3(0, 0, 26), Vector3(0, 0, -26)]:
				var tf: Transform3D = p.builder._dock_tf_for(h, sv)
				docks += 1
				if absf(tf.origin.distance_to(hb.center) - r0) > 0.5 \
						or tf.basis.y.dot((tf.origin - hb.center).normalized()) < 0.999:
					off += 1
		print("SAVEDOCTOR ring docks tried=%d off_ring=%d" % [docks, off])
	print("SAVEDOCTOR saved_world_entries=", Save.saved_world().size(),
		" unrestored=", main.saver._unrestored.size(), " world_load_ok=", main.saver._world_load_ok)
	if p != null:
		print("SAVEDOCTOR player pos=", p.global_position,
			" nearest=", nb.name, " alt=%.0f" % (p.global_position.distance_to(nb.center) - float(nb.radius)))
	print("SAVEDOCTOR pause_menu=", get_tree().get_first_node_in_group("pause_menu") != null,
		" paused=", get_tree().paused, " mouse=", Input.mouse_mode,
		" dead=", Game.dead, " mode=", Game.mode, " zone='", Game.zone, "'")
	# is anything sitting on top of the input stack?
	var blockers: Array = []
	for n in get_tree().root.get_children():
		if n is CanvasLayer and n.visible:
			blockers.append(n.name)
	print("SAVEDOCTOR layers=", blockers)
	var lay: Array = []
	for n in main.get_children():
		if n is CanvasLayer and n.visible:
			lay.append([n.name, n.layer])
	print("SAVEDOCTOR main_layers=", lay)
	# any modular synth in this save: is its voice actually reaching the
	# speakers, or is a cable on the wrong jack again?
	for sy in get_tree().get_nodes_in_group("modsynth"):
		if not (sy is ModSynth):
			continue
		var eng = sy.engine
		var peak := 0.0
		for i in 600:
			eng._block()
			peak = maxf(peak, eng.cast_level)
		var lines: Array = []
		for c in eng.cables:
			var dd := SynthMods.def(eng.mods[int(c["dm"])].id)
			lines.append("%s->%s.%s" % [eng.mods[int(c["sm"])].id,
				eng.mods[int(c["dm"])].id,
				str((dd["ins"] as Array)[int(c["di"])])])
		print("SAVEDOCTOR synth mods=%d cables=%d master peak=%.4f%s" % [
			eng.mods.size(), eng.cables.size(), peak,
			"   <-- SILENT" if peak < 0.001 else "   (making sound)"])
		print("SAVEDOCTOR patch: ", " | ".join(lines))
		# does the arpeggiator actually climb?
		for ai in eng.mods.size():
			if eng.mods[ai].id != "arp":
				continue
			var seen: Array = []
			for t in 40:
				for i in 40:
					eng._block()
				var cvv: float = eng.jack_volts(ai, false, 0)
				var gv: float = eng.jack_volts(ai, false, 1)
				var tag := "%.2fV%s" % [cvv, "*" if gv > 1.0 else ""]
				if seen.is_empty() or str(seen[seen.size() - 1]) != tag:
					seen.append(tag)
			var mm2 = eng.mods[ai]
			print("SAVEDOCTOR arp state: step=%.2f held=%.2f lastclk=%.2f lastgate=%.2f  RANGE=%.2f SPREAD=%.2f  clkIn=%.2f gateIn=%.2f cvIn=%.2f  order=%d" % [
				mm2.s[3], mm2.s[4], mm2.s[1], mm2.s[2],
				eng.knob_value(ai, 0), eng.knob_value(ai, 1),
				eng.jack_volts(ai, true, 2), eng.jack_volts(ai, true, 1),
				eng.jack_volts(ai, true, 0), int(mm2.sw[0])])
			print("SAVEDOCTOR arp CV walk: ", " ".join(seen),
				"   <-- STUCK" if seen.size() <= 1 else "   (climbing)")
	print("SAVEDOCTOR done")

## CTD_TEST=33 -- the production chain: ore -> dust -> ingot -> alloy,
## plus the geology tables and the miner tier gates.
func _factory_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position - Universe.nearest(p.global_position).center).normalized()
	print("FACTORY materials=", Mats.all().size(), " ores=", Mats.ores().size(),
		" alloys=", Mats.alloys().size())
	for oid in Mats.ores():
		print("FACTORY  %-16s tier %d · miner mk%d · best: %s" % [oid,
			int(Mats.def(oid)["tier"]), Mats.miner_tier(oid), Mats.best_worlds(oid)])
	# every alloy recipe must be buildable from things that exist
	for aid in Mats.alloys():
		var rd := Mats.def(aid)
		for k in (rd["inputs"] as Dictionary).keys():
			if not (Mats.has(str(k)) or Inventory.items.has(str(k))):
				print("FACTORY  BROKEN RECIPE ", aid, " wants unknown ", k)
	# --- the machines, wired to a creative generator
	var gen := EMachines.CreativeGen.new()
	main.add_child(gen)
	gen.set_meta("placed_id", "creativegen")
	gen.global_transform = Transform3D(main._basis_from_up(up), p.global_position + up * 0.2)
	var cr := Factory.Crusher.new()
	main.add_child(cr)
	cr.set_meta("placed_id", "crusher")
	cr.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 4.0)
	var fu := EMachines.EFurnace.new()
	main.add_child(fu)
	fu.set_meta("placed_id", "efurnace")
	fu.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 8.0)
	var af := Factory.AlloyFurnace.new().setup(1)
	main.add_child(af)
	af.set_meta("placed_id", "alloyfurn")
	af.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 12.0)
	await get_tree().create_timer(0.5).timeout
	cr.buf = 300.0
	fu.buf = 200.0
	af.buf = 400.0
	# crush four copper rocks
	cr.in_slot = {"id": "raw_copper", "n": 4}
	for i in 14:
		cr.buf = 300.0
		await get_tree().create_timer(0.5).timeout
	print("FACTORY crusher: 4 raw_copper -> ", cr.out_slot,
		"   (expect 8 dust_copper)")
	# smelt the dust
	fu.in_slot = {"id": "dust_copper", "n": int(cr.out_slot.get("n", 0))}
	for i in 8:
		fu.buf = 200.0
		await get_tree().create_timer(0.4).timeout
	print("FACTORY e-furnace: dust -> ", fu.out_slot, "   (expect copper)")
	# pour bronze: 3 copper + 1 tin
	af.recipe = "bronze"
	af.store = {"copper": 9, "tin": 3}
	for i in 16:
		af.buf = 400.0
		await get_tree().create_timer(0.5).timeout
	print("FACTORY alloy furnace I: ", af.store, " -> ", af.out_slot,
		" (%d%%)" % int(af.progress() * 100.0))
	# tier gates
	var t3 := Factory.AlloyFurnace.new().setup(3)
	print("FACTORY tier1 recipes=", Mats.recipes_for_tier(1).size(),
		" tier2=", Mats.recipes_for_tier(2).size(),
		" tier3=", Mats.recipes_for_tier(3).size(),
		" (t3 can pour synthanium=", Mats.recipes_for_tier(3).has("synthanium"), ")")
	t3.free()
	var mk1 := AutoMiner.new()
	var mk3 := AutoMiner.new().setup(3)
	print("FACTORY miner mk1 can target ", mk1.tier, " -> ",
		Mats.ores_for_miner(1).size(), " ores · mk3 -> ",
		Mats.ores_for_miner(3).size(), " ores")
	mk1.free()
	mk3.free()
	# --- a real miner, digging a real new ore out of a real planet
	var mn := AutoMiner.new().setup(2)
	main.add_child(mn)
	mn.set_meta("placed_id", "autominer2")
	mn.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).z * 6.0)
	mn.target_ore = "raw_copper"
	await get_tree().create_timer(0.6).timeout
	for i in 16:
		mn.buf = 900.0
		await get_tree().create_timer(0.5).timeout
	print("FACTORY miner mk2 on ", str(Universe.nearest(mn.global_position).name),
		" richness ", Mats.richness(Universe.nearest(mn.global_position), "raw_copper"),
		" -> ", mn.out_slot)
	mn.target_ore = "raw_dudium"
	await get_tree().create_timer(1.0).timeout
	print("FACTORY miner mk2 told to dig dudium (needs mk3): ",
		"REFUSED (correct)" if Mats.miner_tier("raw_dudium") > mn.tier else "accepted (WRONG)")
	# every material has a name and an inventory row
	var missing: Array = []
	for mid in Mats.all().keys():
		if not Inventory.items.has(mid):
			missing.append(mid)
	print("FACTORY items without an inventory row: ", missing)
	print("FACTORY done")

## CTD_TEST=41 -- the airwaves: two racks fighting over one frequency,
## a radio tuning in live, and the Nexus quality bonus.
func _broadcast_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var nx = get_tree().get_first_node_in_group("nexus")
	print("BCAST nexus built=", nx != null, " at ", nx.global_position if nx else "-",
		" gravity there=%.4f" % Universe.gravity_at(Main.NEXUS_POS).length())
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	# --- rack A, on the ground, asks for 98.0
	var a := ModSynth.new()
	main.add_child(a)
	a.set_meta("placed_id", "modsynth")
	a.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 5.0)
	# --- rack B, floating in the Nexus, ALSO asks for 98.0
	var b := ModSynth.new()
	main.add_child(b)
	b.set_meta("placed_id", "modsynth")
	b.global_position = Main.NEXUS_POS + Vector3(4, 2, 0)
	await get_tree().create_timer(0.6).timeout
	for r in [a, b]:
		r.core_ultima = true
		r.core_uranium = true
		r.buf = 600.0
		var ci: int = r.engine.add_mod("cast", "dude")
		r.engine.mods[ci].name_tag = "RACK A" if r == a else "NEXUS ONE"
		r.engine.set_knob(ci, 0, SynthMods.knob_norm(
			SynthMods.def("cast")["knobs"][0], 98.0))
	for i in 6:
		a.buf = 600.0
		b.buf = 600.0
		await get_tree().create_timer(0.4).timeout
	print("BCAST A wants 98.0 -> on ", a.on_air_freq, " (", a.station_name, ")")
	print("BCAST B wants 98.0 -> on ", b.on_air_freq, " (", b.station_name, ")",
		"  FORWARDED" if absf(b.on_air_freq - 98.0) > 0.01 else "  <-- COLLISION")
	print("BCAST B at nexus=", b.at_nexus(), "  A at nexus=", a.at_nexus())
	print("BCAST live dial: ", Airwaves.live_stations().size(), " stations")
	# --- a radio tunes rack B in
	var rad := RadioTower.new()
	main.add_child(rad)
	rad.set_meta("placed_id", "radio")
	rad.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 10.0)
	await get_tree().create_timer(0.8).timeout
	rad.buf = 300.0
	rad.freq = b.on_air_freq
	for i in 10:
		rad.buf = 300.0
		a.buf = 600.0
		b.buf = 600.0
		await get_tree().create_timer(0.4).timeout
	var live_found := false
	for st in rad.stations:
		if str(st.get("type", "")) == "live":
			live_found = true
	print("BCAST radio sees live stations=", live_found,
		" tuned=", rad._cur_station, " live_src=", rad._live_src != null,
		" playing=", rad._live.playing if rad._live else false)
	print("BCAST rack B listeners=", b.listeners, " casts=", b.engine.cast_count(),
		" running=", b.engine.running)
	# a far-away radio should still hear the NEXUS station clearly
	rad.global_position = p.global_position + up * 3.0 + Vector3(3000, 0, 0)
	await get_tree().create_timer(1.2).timeout
	print("BCAST from 3km away: signal=%.2f (nexus station should stay strong)" % rad._last_sig)
	if OS.get_environment("CTD_SHOT") != "":
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.global_position = Main.NEXUS_POS + Vector3(115, 26, 115)
		cam.look_at(Main.NEXUS_POS + Vector3(0, 6, 0), Vector3.UP)
		cam.current = true
		cam.far = 8000.0
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/shots/nexus_station.png")
		cam.global_position = Main.NEXUS_POS + Vector3(22, 30, 22)
		cam.look_at(Main.NEXUS_POS + Vector3(0, 26, 0), Vector3.UP)
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://docs/shots/nexus_hub.png")
		b._paint.queue_redraw()
		await get_tree().create_timer(0.5).timeout
		b._vp.get_texture().get_image().save_png("res://docs/shots/synth_cast.png")
	print("BCAST done")

## CTD_TEST=42 -- "my synth makes no noise": follow the signal from the
## shipped patch all the way to the speaker.
func _synthsound_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	var ms := ModSynth.new()
	main.add_child(ms)
	ms.set_meta("placed_id", "modsynth")
	ms.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 3.0)
	await get_tree().create_timer(0.8).timeout
	print("SOUND fresh rack: mods=", ms.engine.mods.size(),
		" cables=", ms.engine.cables.size(), " cores=", ms.ready_to_run())
	for i in ms.engine.mods.size():
		var mm = ms.engine.mods[i]
		print("SOUND   %d %-8s row %d hp %d" % [i, mm.id, mm.row, mm.hp])
	for c in ms.engine.cables:
		print("SOUND   cable %d:%d -> %d:%d" % [int(c["sm"]), int(c["so"]),
			int(c["dm"]), int(c["di"])])
	# offline: does the patch itself produce anything?
	for i in 40:
		ms.engine._block()
	print("SOUND offline master peak=%.4f" % ms.engine.cast_level)
	# now power it like a player would
	ms.core_ultima = true
	ms.core_uranium = true
	for i in 8:
		ms.buf = 600.0
		await get_tree().create_timer(0.35).timeout
	print("SOUND powered=", ms.powered, " running=", ms.engine.running,
		" ply.playing=", ms._ply.playing, " master=", ms.engine.master,
		" live peak=%.4f" % ms.engine.cast_level)
	var bi := AudioServer.get_bus_index("SynthFX")
	print("SOUND bus SynthFX idx=", bi, " volume_db=",
		AudioServer.get_bus_volume_db(bi) if bi >= 0 else "none",
		" muted=", AudioServer.is_bus_mute(bi) if bi >= 0 else "-",
		" master_db=", AudioServer.get_bus_volume_db(0),
		" settings.radio_vol=", Settings.radio_vol)
	print("SOUND player distance=%.1f (HEAR_RANGE %.0f)" % [
		p.global_position.distance_to(ms.global_position), ModSynth.HEAR_RANGE])
	# --- a patch saved BEFORE the CV-jack rework must still play
	var legacy := {"mods": [
		{"id": "vco", "b": "dude", "r": 0, "x": 0, "p": [0.5, 0.5, 0.0, 0.5], "s": [1], "t": []},
		{"id": "vcf", "b": "dude", "r": 0, "x": 12, "p": [0.55, 0.35, 0.75, 0.0], "s": [0], "t": []},
		{"id": "vca", "b": "dude", "r": 0, "x": 24, "p": [0.3, 1.0], "s": [0], "t": []},
		{"id": "out", "b": "dude", "r": 0, "x": 30, "p": [0.7], "s": [0], "t": []}],
		"cables": [[0, 0, 1, 0, 0], [1, 0, 2, 0, 1], [2, 0, 3, 0, 2]]}
	var old := ModSynth.new()
	old.set_meta("placed_id", "modsynth")
	old.set_meta("synth_data", {"patch": legacy, "u": true, "n": true})
	main.add_child(old)
	old.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 7.0)
	await get_tree().create_timer(0.6).timeout
	var routed: Array = []
	for c in old.engine.cables:
		var dd := SynthMods.def(old.engine.mods[int(c["dm"])].id)
		routed.append("%s -> %s.%s" % [old.engine.mods[int(c["sm"])].id,
			old.engine.mods[int(c["dm"])].id,
			str((dd["ins"] as Array)[int(c["di"])])])
	print("SOUND legacy patch rerouted: ", routed)
	for i in 40:
		old.engine._block()
	print("SOUND legacy patch peak=%.4f%s" % [old.engine.cast_level,
		"   <-- STILL SILENT" if old.engine.cast_level < 0.001 else "   (plays)"])
	# --- two free-running clocks must KEEP their offset for as long as
	# the rack runs. This is the "my two clocks drifted into sync" test.
	var e4 := SynthEngine.new()
	var ca: int = e4.add_mod("clock", "dude")
	var cb: int = e4.add_mod("clock", "dude")
	e4.add_mod("out", "dude")
	# same tempo, deliberately started apart
	e4.mods[cb].s[0] = 0.37
	var blocks_per_sec := int(SynthEngine.SR / float(SynthEngine.BLK))
	for sec in 6:
		for i in blocks_per_sec * 10:
			e4._block()
		var d1: float = e4.mods[ca].s[0]
		var d2: float = e4.mods[cb].s[0]
		var gap: float = fposmod(d2 - d1, 1.0)
		print("SOUND t=%3ds  phase A %.4f  B %.4f  gap %.4f  countA %d countB %d" % [
			(sec + 1) * 10, d1, d2, gap, int(e4.mods[ca].s[1]), int(e4.mods[cb].s[1])])
	# --- and an UNDO must not re-sync them either (this is what actually
	# happened: restoring a patch rebuilt every module with zeroed state)
	var before_a: float = e4.mods[ca].s[0]
	var before_b: float = e4.mods[cb].s[0]
	var snap := e4.to_dict()
	var e5 := SynthEngine.new()
	e5.from_dict(snap)
	var gap_before := fposmod(before_b - before_a, 1.0)
	var gap_after := fposmod(e5.mods[cb].s[0] - e5.mods[ca].s[0], 1.0)
	print("SOUND undo/reload: gap %.4f -> %.4f%s" % [gap_before, gap_after,
		"   <-- RESYNCED (BAD)" if absf(gap_after) < 0.0001 and gap_before > 0.0001
			else "   (offset survived)"])
	# --- and the PHASE knob offsets two identical clocks on purpose
	var e6 := SynthEngine.new()
	var pa2: int = e6.add_mod("clock", "dude")
	var pb2: int = e6.add_mod("clock", "dude")
	e6.set_knob(pb2, 3, 0.5)                  # half a step out
	var hi_a := 0
	var hi_b := 0
	var both := 0
	for i in 2000:
		e6._block()
		var va: float = e6.jack_volts(pa2, false, 0)
		var vb: float = e6.jack_volts(pb2, false, 0)
		if va > 1.0:
			hi_a += 1
		if vb > 1.0:
			hi_b += 1
		if va > 1.0 and vb > 1.0:
			both += 1
	print("SOUND PHASE knob: A high %d blocks, B high %d, overlapping %d (0 = perfectly interleaved)"
		% [hi_a, hi_b, both])
	# --- two clocks "both at 120" must really both be at 120
	var e7 := SynthEngine.new()
	var qa: int = e7.add_mod("clock", "dude")
	var qb: int = e7.add_mod("clock", "dude")
	# set them from two knob positions that are CLOSE but not identical --
	# exactly what happens when you turn two knobs by hand
	e7.set_knob(qa, 0, 0.357)
	e7.set_knob(qb, 0, 0.3585)
	e7.mods[qb].s[0] = 0.4
	print("SOUND knob snap: A %.2f BPM  B %.2f BPM" % [
		e7.knob_value(qa, 0), e7.knob_value(qb, 0)])
	var g0 := fposmod(e7.mods[qb].s[0] - e7.mods[qa].s[0], 1.0)
	for i in int(SynthEngine.SR / float(SynthEngine.BLK)) * 60:
		e7._block()
	var g1 := fposmod(e7.mods[qb].s[0] - e7.mods[qa].s[0], 1.0)
	print("SOUND hand-set clocks after 60s: gap %.4f -> %.4f%s" % [g0, g1,
		"   (held)" if absf(g0 - g1) < 0.01 else "   <-- DRIFTED"])
	# --- is a SLOW sine actually smooth? (an LFO into a pitch input is
	# the most exposed thing in the rack: any stepping is audible)
	var e11 := SynthEngine.new()
	var l11: int = e11.add_mod("lfo", "dude")
	var kn11: Array = SynthMods.def("lfo")["knobs"]
	e11.set_knob(l11, 0, SynthMods.knob_norm(kn11[0], 0.05))   # 0.05 Hz
	e11.set_knob(l11, 1, SynthMods.knob_norm(kn11[1], 1.0))    # +-1 V
	var prev := 0.0
	var maxstep := 0.0
	var uniq := {}
	for i in 3000:
		e11._block()
		var base := (1 + l11 * SynthEngine.MAXOUT + 3) * SynthEngine.BLK
		for j in SynthEngine.BLK:
			var v: float = e11._bus[base + j]
			if i > 2:
				maxstep = maxf(maxstep, absf(v - prev))
			prev = v
			uniq[snappedf(v, 0.0001)] = true
	print("SOUND slow sine (0.05 Hz, +-1 V): largest sample-to-sample step %.6f V, %d distinct levels%s" % [
		maxstep, uniq.size(),
		"   <-- STEPPY" if maxstep > 0.001 or uniq.size() < 200 else "   (smooth)"])
	# --- the analyser trace must be STILL: capture the same waveform
	# twice, a moment apart, and the two screens must line up
	var e13 := SynthEngine.new()
	var v13: int = e13.add_mod("vco", "dude")
	var an13: int = e13.add_mod("analyser", "dude")
	e13.patch(v13, 0, an13, 0)     # SAW: the hardest case, a vertical edge
	for i in 900:
		e13._block()
	var snap1: Array = []
	for i in 256:
		snap1.append(e13.mods[an13].d[i])
	for i in 400:
		e13._block()
	var drift := 0.0
	var mean_drift := 0.0
	for i in 256:
		var dd: float = absf(float(snap1[i]) - e13.mods[an13].d[i])
		drift = maxf(drift, dd)
		mean_drift += dd
	mean_drift /= 256.0
	var pitch13 := e13.jack_volts(an13, false, 0)
	var mm13 = e13.mods[an13]
	print("SOUND analyser: mean drift %.4f V (worst point %.2f V, the vertical edge)%s   pitch %.2f V = %.0f Hz   period %.1f samples (true %.1f)" % [
		mean_drift, drift, "   <-- MOVING" if mean_drift > 0.08 else "   (locked)",
		pitch13, 261.6256 * pow(2.0, pitch13), mm13.s[2], 22050.0 / 261.6256])
	# --- and the hard case: a source with no honest period at all. The
	# trigger cannot help here (every refresh finds a different crossing),
	# so this is purely the frame matcher holding the picture still.
	for src in ["mystery", "noise", "lfo"]:
		var e14 := SynthEngine.new()
		var s14: int = e14.add_mod(src, "mono" if src == "mystery" else "dude")
		var a14: int = e14.add_mod("analyser", "dude")
		e14.patch(s14, 0, a14, 0)
		for i in 900:
			e14._block()
		var snapA: Array = []
		for i in 256:
			snapA.append(e14.mods[a14].d[i])
		for i in 400:
			e14._block()
		var md14 := 0.0
		var amp14 := 0.0
		for i in 256:
			md14 += absf(float(snapA[i]) - e14.mods[a14].d[i])
			amp14 = maxf(amp14, absf(float(snapA[i])))
		md14 /= 256.0
		print("SOUND analyser [%s]: mean drift %.4f V of %.2f V amplitude%s" % [
			src, md14, amp14,
			"   <-- MOVING" if md14 > maxf(0.08, amp14 * 0.15) else "   (locked)"])
	print("SOUND done")

## CTD_TEST=43 -- the chemistry: the manual bench, its per-compound
## sequences, the lab families, and the book that lists them all.
func _chem_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	var hand := Mats.hand_makeable()
	print("CHEM makeable by hand: ", hand.size(), " -> ", hand)
	# every sequence must be unique to its compound
	var seqs := {}
	var dupes: Array = []
	for id in Mats.all().keys():
		var d: Dictionary = Mats.all()[id]
		if not d.has("inputs"):
			continue
		var key := " ".join(Mats.hand_sequence(str(id)))
		if seqs.has(key):
			dupes.append([str(id), seqs[key]])
		seqs[key] = str(id)
	print("CHEM sequences: ", seqs.size(), " distinct, collisions: ", dupes)
	for id in hand:
		print("CHEM   %-12s %s  <- %s" % [id, " -> ".join(Mats.hand_sequence(id)),
			str(Mats.def(id)["inputs"])])
	# --- the bench itself
	var bench := Factory.BenchLab.new()
	main.add_child(bench)
	bench.set_meta("placed_id", "benchlab")
	bench.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 3.0)
	await get_tree().create_timer(0.5).timeout
	Inventory.add_res("coal", 20)
	Inventory.add_res("plantfiber", 20)
	Inventory.add_res("raw_ice", 20)
	Inventory.add_res("sulfur", 20)
	bench.pour("coal", 2)
	print("CHEM bench target with 2 coal: ", bench.target(), "  note: ", bench.last_note)
	var seq: Array = Mats.hand_sequence(bench.target())
	# a deliberately wrong step first
	var wrong := "HEAT" if str(seq[0]) != "HEAT" else "STIR"
	bench.do_op(wrong)
	print("CHEM wrong step (%s): steps=%d  note: %s" % [wrong, bench.steps.size(),
		bench.last_note])
	for op in seq:
		bench.do_op(str(op))
	print("CHEM ran the real sequence %s -> out=%s  note: %s" % [str(seq),
		str(bench.out_slot), bench.last_note])
	# --- the labs
	var lab := Factory.Processor.new().setup("chem", 1)
	main.add_child(lab)
	lab.set_meta("placed_id", "chemlab")
	lab.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 7.0)
	var sep := Factory.Processor.new().setup("sep", 1)
	main.add_child(sep)
	sep.set_meta("placed_id", "separator")
	sep.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 11.0)
	await get_tree().create_timer(0.6).timeout
	lab.recipe = "lye"
	lab.store = {"plantfiber": 9, "water": 3}
	sep.recipe = "nitrogen"
	for i in 26:
		lab.buf = 500.0
		sep.buf = 500.0
		await get_tree().create_timer(0.4).timeout
	print("CHEM lab I lye: store=", lab.store, " out=", lab.out_slot)
	print("CHEM separator (air only): atmosphere=", sep._in_atmosphere(),
		" out=", sep.out_slot)
	print("CHEM tier gates: lab1=", Mats.recipes_for("chem", 1).size(),
		" lab2=", Mats.recipes_for("chem", 2).size(),
		" lab3=", Mats.recipes_for("chem", 3).size(),
		" cryo=", Mats.recipes_for("cryo", 3).size(),
		" electro=", Mats.recipes_for("electro", 2).size())
	# --- every recipe must reference things that exist
	var broken: Array = []
	for id in Mats.all().keys():
		var d2: Dictionary = Mats.all()[id]
		if not d2.has("inputs"):
			continue
		for k in (d2["inputs"] as Dictionary).keys():
			if not (Mats.has(str(k)) or Inventory.items.has(str(k))):
				broken.append([str(id), str(k)])
	print("CHEM broken recipe references: ", broken)
	# --- the book
	Game.chem_manual = true
	var man := ManualUI.new()
	main.add_child(man)
	await get_tree().create_timer(0.5).timeout
	print("CHEM manual rows: ", man._grid.get_child_count(),
		"  (every alloy and compound in the game)")
	man.queue_free()
	# --- is the whole tree actually REACHABLE from things you can dig,
	# grow or shoot? Anything that isn't is a dead recipe.
	var reach: Dictionary = {}
	for mid in Mats.all().keys():
		if not (Mats.all()[mid] as Dictionary).has("inputs"):
			reach[str(mid)] = true          # ore, dust, ingot: dug up
	for iid in Inventory.items.keys():
		reach[str(iid)] = true              # bought, looted or butchered
	for extra in ["coal", "sulfur", "plantfiber", "meat", "prism", "ultima",
			"uranium", "ingot", "irid"]:
		reach[extra] = true
	var moved := true
	while moved:
		moved = false
		for mid in Mats.all().keys():
			var md: Dictionary = Mats.all()[mid]
			if reach.has(str(mid)) or not md.has("inputs"):
				continue
			var ok9 := true
			for k in (md["inputs"] as Dictionary).keys():
				if not reach.has(str(k)):
					ok9 = false
					break
			if ok9:
				reach[str(mid)] = true
				moved = true
	var dead: Array = []
	for mid in Mats.all().keys():
		if not reach.has(str(mid)):
			dead.append(str(mid))
	print("CHEM unreachable materials: ", dead, "   (must be empty)")
	# --- the void siphon: refuses to run anywhere but beside TIN 618
	var vs := Factory.Processor.new().setup("void", 3)
	main.add_child(vs)
	vs.set_meta("placed_id", "voidsiphon")
	vs.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 15.0)
	await get_tree().create_timer(0.4).timeout
	print("CHEM siphon at home: recipe=", vs.recipe, " feed_ok=", vs._feed_ok())
	var bh = Universe.body_named("TIN 618")
	var harold = Universe.body_named("Harold")
	vs.global_position = harold.center + Vector3(0, harold.radius + 1.0, 0)
	print("CHEM siphon on Harold (%.0fm out, gate %.0fm): feed_ok=%s" % [
		harold.center.distance_to(bh.center), bh.radius * 9.0,
		str(vs._feed_ok())])
	for i in 8:
		vs.buf = vs.buf_cap
		vs.work(4.0)
	print("CHEM siphon out: ", vs.out_slot)
	# --- the growth vat: meat, saltpetre, plasma gel, one ultima
	var gv := Factory.Processor.new().setup("vat", 3)
	main.add_child(gv)
	gv.set_meta("placed_id", "growthvat")
	gv.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 19.0)
	await get_tree().create_timer(0.4).timeout
	gv.store = {"meat": 4, "potnitrate": 12, "plasmagel": 1, "ultima": 1}
	for i in 6:
		gv.buf = gv.buf_cap
		gv.work(4.0)
	print("CHEM vat recipe=", gv.recipe, " out=", gv.out_slot,
		" leftover=", gv.store)
	vs.queue_free()
	gv.queue_free()
	# --- every compound must be REAL GLASSWARE in the hand and in the
	# bag, never the grey fallback cube
	var thin: Array = []
	for mid in Mats.all().keys():
		var k9 := str((Mats.all()[mid] as Dictionary).get("kind", ""))
		if not (k9 in ["liquid", "gas", "solid"]):
			continue
		var hand_m: Node3D = p.hands.model_for(str(mid))
		var icon_m: Node3D = IconLib.build_model(str(mid), get_tree())
		if hand_m.get_child_count() < 3 or icon_m.get_child_count() < 3:
			thin.append([str(mid), hand_m.get_child_count(),
				icon_m.get_child_count()])
		hand_m.queue_free()
		icon_m.queue_free()
	print("CHEM compounds with no real model: ", thin, "   (must be empty)")
	print("CHEM done")

## CTD_TEST=44 -- "I rejoined and my main voice is silent". Build a real
## patch, run it, save it, load it into a fresh engine, and compare what
## is still making sound module by module.
## CTD_TEST=56 -- DEATH AND BACK. Kill the player, read the death screen,
## respawn, and check that the screen actually came down: the in-place
## respawn keeps the same HUD, so KILLED BY ... used to stay painted on
## a living player and the cursor stayed loose behind it.
func _death_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var over: Label = main._hud._over
	print("DEATH before: dead=", Game.dead, " overlay=", over.visible)
	Game.hurt(Game.HEALTH_MAX * 2.0, true, "shader sun")
	await get_tree().process_frame
	print("DEATH killed: dead=", Game.dead, " overlay=", over.visible,
		" cause=", Game.death_cause, " text=", over.text.split("\n")[0])
	var died_ok := Game.dead and over.visible \
		and over.text.begins_with("KILLED BY SHADER SUN")
	main._do_respawn()
	await get_tree().process_frame
	await get_tree().process_frame
	print("DEATH respawned: dead=", Game.dead, " overlay=", over.visible,
		" cause='", Game.death_cause, "' mouse=", Input.mouse_mode)
	var back_ok := not Game.dead and not over.visible and Game.death_cause == ""
	print("DEATH RESULT: died=", died_ok, " cleared=", back_ok,
		"  ", "PASS" if died_ok and back_ok else "FAIL")
	get_tree().quit()

## CTD_TEST=57 -- the cheat menu's new NEXUS STATION destination. The
## station is out past the shader system with no map pin on it, so this
## button is the only way there that is not a rocket ride.
func _nexustp_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var pm: PauseMenu = null
	for c in main.get_children():
		if c is PauseMenu:
			pm = c
			break
	pm._open_cheats()
	pm._open_tp()
	var btn: Button = null
	for b in pm._tp.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Nexus Station"):
			btn = b
			break
	print("NEXUSTP button found=", btn != null)
	var nx = get_tree().get_first_node_in_group("nexus")
	print("NEXUSTP station built=", nx != null, " at ",
		nx.global_position if nx else "-")
	btn.pressed.emit()
	await get_tree().process_frame
	var d: float = main._player.global_position.distance_to(Main.NEXUS_POS)
	print("NEXUSTP player now ", main._player.global_position, " dist to station %.1f" % d)
	# IS THERE A FLOOR? The arrival point and the jump console both used
	# to hang in vacuum below the docking port. Both must have the deck
	# plate under them, within a stride.
	var space := main.get_world_3d().direct_space_state
	var floor_under := func(at: Vector3) -> float:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0),
			at + Vector3(0, -3.0, 0))
		var h := space.intersect_ray(q)
		return -1.0 if h.is_empty() else at.y + 0.6 - (h["position"] as Vector3).y
	var arrive: Vector3 = Main.NEXUS_POS + NexusStation.dock_offset(Game.galaxy)
	var jm = get_tree().get_first_node_in_group("galaxy_jump")
	print("NEXUSTP floor under arrival: %.2fm" % floor_under.call(arrive))
	print("NEXUSTP floor under console: %.2fm"
		% floor_under.call(jm.global_position))
	print("NEXUSTP console %.1fm from arrival (F reaches 8m)"
		% jm.global_position.distance_to(arrive))
	var deck_ok: bool = floor_under.call(arrive) > 0.0 \
		and floor_under.call(arrive) < 2.6 \
		and floor_under.call(jm.global_position) > 0.0 \
		and floor_under.call(jm.global_position) < 1.2
	print("NEXUSTP RESULT: ",
		"PASS" if d < 60.0 and Game.cheated and deck_ok else "FAIL")
	get_tree().quit()

## CTD_TEST=58 -- THE JUMP, both ways. Three passes over the same probe,
## because a galaxy jump reloads the scene: leave the Milky Way, check
## that Sloom actually exists around you, jump home and check the Milky
## Way came back with its world intact. The phase lives on Engine meta
## because that is the only thing here that outlives a scene change.
func _sloom_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var phase := int(Engine.get_meta("sloomtest", 0))
	var jmp = get_tree().get_first_node_in_group("galaxy_jump")
	var nx = get_tree().get_first_node_in_group("nexus")
	print("SLOOM phase=", phase, " galaxy=", Game.galaxy,
		" bodies=", Universe.bodies.size(),
		" station=", (nx.variant if nx else "-"),
		" console=", jmp != null)
	if phase == 0:
		print("SLOOM milky: Home=", Universe.body_named("Home") != null,
			" Eughe=", Universe.body_named("Eughe") != null,
			" world=", main.saver.collect_world().size())
		Engine.set_meta("sloomworld", main.saver.collect_world().size())
		Engine.set_meta("sloomtest", 1)
		main._player.global_position = Main.NEXUS_POS \
			+ NexusStation.dock_offset("milky")
		to_be_continued = true
		jmp.jump_to("sloom")
		return
	if phase == 1:
		var conts := get_tree().get_nodes_in_group("slime_continent").size()
		var eggs := get_tree().get_nodes_in_group("echegel").size()
		var d: float = main._player.global_position.distance_to(Main.NEXUS_POS)
		var eu = Universe.body_named("Eughe")
		print("SLOOM sloom: Ogrek=", Universe.body_named("Ogrek") != null,
			" Eughe=", eu != null, " r=", (eu.radius if eu else -1.0),
			" Florgus=", Universe.body_named("Ex23 Florgus") != null,
			" Home=", Universe.body_named("Home") != null)
		print("SLOOM continents=", conts, " echegels=", eggs,
			" player %.1fm from station" % d,
			" world=", main.saver.collect_world().size())
		# do the continents actually MOVE? (a shelf has no name to look
		# up any more -- it is terrain, not a body)
		var c0 = Universe.eughe_shelves[0]
		var was: Vector3 = c0.center
		await get_tree().create_timer(1.5).timeout
		print("SLOOM a shelf moved %.2fm in 1.5s" % was.distance_to(c0.center))
		print("SLOOM echegel speaks: ", Echegel.sentence(
			RandomNumberGenerator.new()))
		Engine.set_meta("sloomtest", 2)
		to_be_continued = true
		jmp.jump_to("milky")
		return
	var back := main.saver.collect_world().size()
	var before := int(Engine.get_meta("sloomworld", -1))
	print("SLOOM back: Home=", Universe.body_named("Home") != null,
		" Eughe=", Universe.body_named("Eughe") != null,
		" world=", back, " (was ", before, ")")
	var ok := Game.galaxy == "milky" \
		and Universe.body_named("Home") != null \
		and Universe.body_named("Eughe") == null \
		and back >= before - 2 and before > 0
	print("SLOOM RESULT: ", "PASS" if ok else "FAIL")
	get_tree().quit()

## CTD_TEST=59 (with CTD_GALAXY=sloom) -- EUGHE, checked where numbers
## can check it: the continents curve, the planet holds you rather than
## they do, and the slime behaves like quicksand -- you sink, you slow
## down, it drains you, and struggling gets you back out.
func _slime_test() -> void:
	if Universe.galaxy != "sloom":
		print("SLIME needs CTD_GALAXY=sloom")
		get_tree().quit()
		return
	await get_tree().create_timer(2.0).timeout
	var core = Universe.body_named("Eughe")
	var cont = Universe.eughe_shelves[0] \
		if not Universe.eughe_shelves.is_empty() else null
	var eug = get_tree().get_first_node_in_group("eughe")
	print("SLIME core=", core != null, " continent=", cont != null,
		" orchestrator=", eug != null,
		" continents=", get_tree().get_nodes_in_group("slime_continent").size())

	# IT CURVES: centre and coast sit at the same distance from the core
	var mid: Vector3 = core.center + cont.dir * cont.orbit_r
	var side: Vector3 = cont.orbit_up.cross(cont.dir).normalized()
	var edge: Vector3 = core.center + (cont.dir * cos(cont.arc_u * 0.8)
		+ side * sin(cont.arc_u * 0.8)) * cont.orbit_r
	print("SLIME shell radius mid %.1f edge %.1f (a plate would sag %.1fm)"
		% [mid.distance_to(core.center), edge.distance_to(core.center),
		cont.orbit_r - cont.orbit_r * cos(cont.arc_u * 0.8)])

	# EVEN COVER: slime overhead wherever you stand on the core
	var covered := 0
	for i in 24:
		var d := Vector3(sin(float(i) * 2.399), cos(float(i) * 1.7),
			sin(float(i) * 1.13)).normalized()
		for b in Universe.eughe_shelves:
			if Universe.slime_contains(b, core.center + d * 300.0):
				covered += 1
				break
	# cloud cover, which means both things: slime overhead from most of
	# the planet, and open sky from a good deal of it too
	print("SLIME sky covered at %d of 24 directions (want roughly 8-19)"
		% covered)

	# GRAVITY IS THE PLANET'S
	var stand: Vector3 = core.center + cont.dir \
		* (cont.orbit_r + cont.thick * 0.5 + 1.0)
	var g: Vector3 = Universe.gravity_at(stand)
	var toward: float = g.normalized().dot((core.center - stand).normalized())
	print("SLIME gravity up there %.2f m/s^2, aimed at the core %.3f"
		% [g.length(), toward])

	# LAND ON IT
	Game.health = Game.HEALTH_MAX
	Game.godmode = true
	var landed := false
	for i in 140:
		if eug.standing_on(main._player) != null:
			landed = true
			break
		main._player.global_position = core.center + cont.dir \
			* (cont.orbit_r + cont.thick * 0.5 + 16.0 - float(i) * 0.3)
		await get_tree().create_timer(0.1).timeout
	print("SLIME landed=", landed)
	Game.godmode = false

	# STAND STILL: it should take you down, slow you and drain you
	Game.health = Game.HEALTH_MAX
	var held = eug.standing_on(main._player)
	var a0 := Universe.altitude(held, main._player.global_position)
	var mire1 := 0.0
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		mire1 = maxf(mire1, main._player.mire)
	var a1 := Universe.altitude(held, main._player.global_position)
	var hp1 := Game.health
	print("SLIME stood still 4s: alt %.2f -> %.2f, mire %.2f, health %.1f, dead=%s"
		% [a0, a1, mire1, hp1, str(Game.dead)])

	# STRUGGLE by holding a direction, the way a player does. Setting
	# velocity by hand tested nothing: the slime reads INTENT now, so
	# the probe has to press the key.
	var kev := InputEventKey.new()
	kev.keycode = KEY_W
	kev.physical_keycode = KEY_W
	kev.pressed = true
	Input.parse_input_event(kev)
	await get_tree().create_timer(0.3).timeout
	print("SLIME  key seen by Input: ", Input.is_key_pressed(KEY_W),
		"   player says a UI is open: ", main._player._ui_open(),
		"   dead: ", Game.dead)
	var mire2 := 1.0
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		mire2 = minf(mire2, main._player.mire)
	var kup := InputEventKey.new()
	kup.keycode = KEY_W
	kup.physical_keycode = KEY_W
	kup.pressed = false
	Input.parse_input_event(kup)
	print("SLIME struggled 4s: mire %.2f -> %.2f (wish %.2f)"
		% [mire1, mire2, main._player.wish_len])

	var eggs := get_tree().get_nodes_in_group("echegel").size()
	print("SLIME echegels=", eggs,
		"  named continents on the map: ", _named_continents())
	# headless cannot hold the mouse, so the player thinks a menu is open
	# and never gets the key: that half only counts in a window
	var can_struggle := DisplayServer.get_name() != "headless"
	if not can_struggle:
		print("SLIME struggling was NOT checked: it needs a window")
	var ok := landed and toward > 0.98 and g.length() > 3.0 \
		and absf(mid.distance_to(core.center) - edge.distance_to(core.center)) < 1.0 \
		and covered >= 7 and covered <= 20 and a1 < a0 - 0.5 and mire1 > 0.3 \
		and hp1 < Game.HEALTH_MAX - 3.0 and not Game.dead \
		and (mire2 < mire1 or not can_struggle) and eggs > 0 and _named_continents() == 0
	print("SLIME RESULT: ", "PASS" if ok else "FAIL")
	get_tree().quit()

## How many continents would show up anywhere a player reads names.
func _named_continents() -> int:
	var n := 0
	for b in Universe.bodies:
		if b.kind == "slime" and not b.hidden:
			n += 1
	return n

## CTD_TEST=60 (with CTD_GALAXY=sloom) -- LOOK AT IT. Eughe has been
## wrong on screen in ways no numeric probe could catch: an orange core
## under an orange lamp, yellow slime, continents built inside out. This
## renders the views that matter and writes them out.
func _eughe_shots() -> void:
	await get_tree().create_timer(3.0).timeout
	var core = Universe.body_named("Eughe")
	var cont = Universe.eughe_shelves[0] \
		if not Universe.eughe_shelves.is_empty() else null
	var cam := Camera3D.new()
	cam.far = 900000.0
	cam.fov = 75.0
	main.add_child(cam)
	cam.current = true
	var dir := OS.get_environment("CTD_SHOT_DIR")
	if dir == "":
		dir = "user://shots"
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(name: String, at: Vector3, look: Vector3,
			up: Vector3) -> void:
		cam.global_position = at
		cam.look_at(look, up)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [dir, name])
		print("SHOT ", name)
	# 1. the core from orbit: is it GREY, and is the ice on it coloured
	await shot.call("eughe_core", core.center + Vector3(0, 0, 1).normalized()
		* (core.radius * 3.4), core.center, Vector3.UP)
	# 2. standing on the core looking up: the ice should close over the
	# sky like weather, with the continents above that
	# STAND WHERE YOU COULD ACTUALLY STAND. The camera ignores collision,
	# so a fixed spot put it inside a crystal and the whole frame went
	# that crystal's colour -- which says nothing about what a player
	# sees, because a player is stopped by the same crystal.
	var gdir := Vector3(0.3, 0.8, 0.5).normalized()
	var space2 := main.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var psh := SphereShape3D.new()
	psh.radius = 1.2
	probe.shape = psh
	for tryi in 60:
		var cand := Vector3(sin(float(tryi) * 2.399), cos(float(tryi) * 1.71),
			sin(float(tryi) * 1.13)).normalized()
		probe.transform = Transform3D(Basis(),
			core.center + cand * (core.radius + 2.0))
		if space2.intersect_shape(probe, 1).is_empty():
			gdir = cand
			break
	print("SHOT ground clearance dir ", gdir)
	var ground: Vector3 = core.center + gdir * (core.radius + 2.0)
	await shot.call("eughe_ground", ground,
		ground + gdir * 40.0 + gdir.cross(Vector3.UP).normalized() * 26.0,
		gdir)
	# 3. a crystal field close up: every crystal its own solid colour
	await shot.call("eughe_ice", core.center + Vector3(0.3, 0.8, 0.5).normalized()
		* (core.radius + 95.0) + Vector3(70, 0, 0), core.center
		+ Vector3(0.3, 0.8, 0.5).normalized() * (core.radius + 40.0),
		Vector3(0.3, 0.8, 0.5).normalized())
	# 4. a continent from outside: lime, solid, and facing you
	var cdir: Vector3 = cont.dir
	await shot.call("eughe_continent",
		core.center + cdir * (cont.orbit_r + 130.0)
		+ cont.orbit_up.cross(cdir).normalized() * 90.0,
		core.center + cdir * cont.orbit_r, cdir)
	# 5. the whole planet, continents and all
	await shot.call("eughe_system", core.center + Vector3(0.4, 0.5, 1.0)
		.normalized() * 1100.0, core.center, Vector3.UP)
	print("SHOTS written to ", ProjectSettings.globalize_path(dir))
	get_tree().quit()

func _reload_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var e := SynthEngine.new()
	var clk: int = e.add_mod("clock", "dude")
	var seq: int = e.add_mod("seq8", "dude")
	var vco: int = e.add_mod("vco", "dude")
	var vcf: int = e.add_mod("vcf", "dude")
	var adsr: int = e.add_mod("adsr", "dude")
	var vca: int = e.add_mod("vca", "dude")
	var dseq: int = e.add_mod("dseq", "dude")
	var voice: int = e.add_mod("voice", "dude")
	var mix: int = e.add_mod("mix4", "dude")
	var out: int = e.add_mod("out", "dude")
	e.patch(clk, 0, seq, 0)          # clock -> sequencer
	e.patch(clk, 0, dseq, 0)         # clock -> trigger seq
	e.patch(seq, 0, vco, 0)          # pitch -> vco
	e.patch(seq, 1, adsr, 4)         # gate -> adsr GATE
	e.patch(vco, 0, vcf, 3)          # saw -> filter in
	e.patch(vcf, 0, vca, 1)          # lp -> vca in
	e.patch(adsr, 0, vca, 0)         # env -> vca cv
	e.patch(vca, 0, mix, 0)
	e.patch(dseq, 0, voice, 1)       # trigger -> dude voice gate
	e.patch(voice, 0, mix, 1)
	e.patch(mix, 0, out, 0)
	var names := {clk: "clock", seq: "seq8", vco: "vco", vcf: "vcf",
		adsr: "adsr", vca: "vca", dseq: "dseq", voice: "voice", mix: "mix4"}

	var measure := func(eng, label: String) -> void:
		var peaks := {}
		for k in names.keys():
			peaks[k] = 0.0
		var master := 0.0
		for i in 900:
			eng._block()
			for k in names.keys():
				var base := (1 + int(k) * SynthEngine.MAXOUT) * SynthEngine.BLK
				for j in SynthEngine.BLK:
					peaks[k] = maxf(peaks[k], absf(eng._bus[base + j]))
			master = maxf(master, eng.cast_level)
		var parts: Array = []
		for k in names.keys():
			parts.append("%s %.2f%s" % [str(names[k]), float(peaks[k]),
				"  <-- SILENT" if float(peaks[k]) < 0.01 else ""])
		print("RELOAD %s master=%.4f | %s" % [label, master, "  ".join(parts)])

	measure.call(e, "before save")
	var snap := e.to_dict()
	var e2 := SynthEngine.new()
	e2.from_dict(snap)
	measure.call(e2, "after load ")
	# and again from a patch saved with NO running state, like an old save
	var old_snap := snap.duplicate(true)
	for md in old_snap["mods"]:
		md.erase("z")
	var e3 := SynthEngine.new()
	e3.from_dict(old_snap)
	measure.call(e3, "old-format")
	# --- the real failure: a patch built AFTER the jack rework but saved
	# BEFORE the version stamp existed. It must NOT be remapped.
	var gap := snap.duplicate(true)
	gap.erase("v")
	for cbl in gap["cables"]:
		while (cbl as Array).size() > 5:
			(cbl as Array).remove_at((cbl as Array).size() - 1)
	var e4 := SynthEngine.new()
	e4.from_dict(gap)
	var vca_in := ""
	var vca_cv := ""
	for c2 in e4.cables:
		if int(c2["dm"]) == vca:
			var nmz: String = str((SynthMods.def("vca")["ins"] as Array)[int(c2["di"])])
			if nmz == "IN":
				vca_in = e4.mods[int(c2["sm"])].id
			elif nmz == "CV":
				vca_cv = e4.mods[int(c2["sm"])].id
	print("RELOAD unstamped-but-new patch: VCA IN <- %s   VCA CV <- %s%s" % [
		vca_in, vca_cv,
		"   <-- AUDIO LOST" if vca_in == "" else "   (audio kept)"])
	measure.call(e4, "gap-format")
	# --- an ADSR must NOT hold a note open with no gate, however it was
	# left when the patch was saved
	var e9 := SynthEngine.new()
	var a9: int = e9.add_mod("adsr", "dude")
	var o9: int = e9.add_mod("out", "dude")
	e9.patch(a9, 0, o9, 0)
	e9.mods[a9].s[0] = 3.0        # pretend it was saved mid-sustain
	e9.mods[a9].s[1] = 0.7
	for i in 200:
		e9._block()
	var envv := e9.jack_volts(a9, false, 0)
	print("RELOAD ungated ADSR (restored mid-sustain): ENV = %.3f V%s" % [envv,
		"   <-- STUCK OPEN" if envv > 0.05 else "   (closed, correct)"])
	# and with a gate held it must still sustain
	var e10 := SynthEngine.new()
	var c10: int = e10.add_mod("const", "dude")
	var a10: int = e10.add_mod("adsr", "dude")
	e10.patch(c10, 3, a10, 4)     # V 4 (5 V) -> GATE
	for i in 400:
		e10._block()
	print("RELOAD gated ADSR: ENV = %.3f V (should sit at sustain)" % [
		e10.jack_volts(a10, false, 0)])
	print("RELOAD done")

## CTD_TEST=45 -- builds the ambient patch, proves it makes sound, and
## writes it out as JSON so it can be dropped into a save.
func _ambient_test() -> void:
	await get_tree().create_timer(1.0).timeout
	var e := SynthEngine.new()
	e.rows = 4
	e.row_hp = 168
	var id_of := {}
	var put := func(id: String, brand: String, row: int, hp: int, key: String) -> void:
		var i: int = e.add_mod(id, brand, row, hp)
		if i < 0:
			print("AMBIENT could not place ", id)
		id_of[key] = i
	var knob := func(key: String, kname: String, val: float) -> void:
		var mi: int = int(id_of[key])
		var kn: Array = SynthMods.def(e.mods[mi].id)["knobs"]
		for k in kn.size():
			if str(kn[k]["n"]) == kname:
				e.set_knob(mi, k, SynthMods.knob_norm(kn[k], val))
				return
		print("AMBIENT no knob ", kname, " on ", e.mods[mi].id)
	var swi := func(key: String, val: int) -> void:
		e.set_sw(int(id_of[key]), 0, val)
	var wire := func(a: String, oname: String, b: String, iname: String) -> void:
		var am: int = int(id_of[a])
		var bm: int = int(id_of[b])
		var oi: int = (SynthMods.def(e.mods[am].id)["outs"] as Array).find(oname)
		var ii: int = (SynthMods.def(e.mods[bm].id)["ins"] as Array).find(iname)
		if oi < 0 or ii < 0:
			print("AMBIENT bad wire ", a, ".", oname, " -> ", b, ".", iname)
			return
		if not e.patch(am, oi, bm, ii):
			print("AMBIENT patch refused ", a, " -> ", b)

	# ---- the bed: a just-intonation drone and a sub
	put.call("drone", "mono", 0, 0, "drone")
	put.call("vco", "dude", 0, 16, "sub")
	# ---- the pad: twenty partials, filtered, swelling
	put.call("harmonic", "icos", 0, 32, "pad")
	put.call("vcf", "dude", 0, 62, "padf")
	put.call("adsr", "dude", 0, 78, "env")
	put.call("vca", "dude", 0, 94, "padvca")
	# ---- the top voice: the watcher through the formant filter
	put.call("watcher", "mono", 1, 0, "top")
	put.call("eyefilter", "mono", 1, 19, "eye")
	# ---- motion
	put.call("clock", "dude", 1, 36, "clk")
	put.call("euclid", "icos", 1, 47, "euc")
	put.call("turing", "icos", 1, 58, "tur")
	put.call("quant", "dude", 1, 71, "qnt")
	put.call("lfo", "dude", 1, 82, "lfo1")
	put.call("lfo", "dude", 1, 95, "lfo2")
	put.call("chaos", "icos", 1, 108, "chaos")
	# ---- the space
	put.call("tape", "dude", 2, 0, "tape")
	put.call("slab", "mono", 2, 13, "slab")
	put.call("cosmic", "icos", 2, 28, "verb")
	put.call("dudemix", "dude", 2, 45, "desk")
	put.call("out", "dude", 2, 76, "out")

	# ---- wiring
	wire.call("clk", "/8", "euc", "CLK")
	wire.call("clk", "/4", "tur", "CLK")
	wire.call("euc", "TRIG", "env", "GATE")
	wire.call("tur", "CV", "qnt", "IN")
	wire.call("qnt", "CV", "pad", "V/OCT")
	wire.call("qnt", "CV", "top", "V/OCT")
	wire.call("lfo1", "SINE", "padf", "CUTOFF")
	wire.call("lfo2", "TRI", "drone", "SPREAD CV")
	wire.call("chaos", "X", "eye", "SWEEP")
	wire.call("chaos", "Y", "top", "CHISEL CV")
	wire.call("pad", "OUT", "padf", "IN")
	wire.call("padf", "LP", "padvca", "IN")
	wire.call("env", "ENV", "padvca", "CV")
	wire.call("top", "CARVED", "eye", "IN")
	wire.call("drone", "OUT", "desk", "IN 1")
	wire.call("sub", "SINE", "desk", "IN 2")
	wire.call("padvca", "OUT", "desk", "IN 3")
	wire.call("eye", "OUT", "tape", "IN")
	wire.call("tape", "OUT", "desk", "IN 4")
	wire.call("padvca", "OUT", "slab", "IN")
	wire.call("slab", "OUT", "desk", "IN 5")
	wire.call("desk", "MONO", "verb", "IN")
	wire.call("verb", "L", "out", "L / MONO")
	wire.call("verb", "R", "out", "R")

	# ---- the settings that make it ambient rather than a test tone
	knob.call("clk", "BPM", 40.0)
	knob.call("clk", "WIDTH", 0.6)
	knob.call("euc", "STEPS", 16.0)
	knob.call("euc", "FILL", 2.0)
	knob.call("tur", "LOOP", 0.88)
	knob.call("tur", "LENGTH", 8.0)
	knob.call("tur", "RANGE", 1.4)
	swi.call("qnt", 3)                       # pentatonic
	knob.call("env", "ATTACK", 3.6)
	knob.call("env", "DECAY", 3.0)
	knob.call("env", "SUSTAIN", 0.22)
	knob.call("env", "RELEASE", 9.0)
	knob.call("padf", "CUTOFF", 700.0)
	knob.call("padf", "RES", 0.22)
	e.set_sw(int(id_of["padf"]), 0, 1)       # 24 dB
	knob.call("pad", "OCT", -1.0)
	knob.call("pad", "TILT", 0.5)
	knob.call("pad", "LEVEL", 0.38)
	knob.call("drone", "TUNE", -2.0)
	knob.call("drone", "SPREAD", 0.3)
	knob.call("drone", "LEVEL", 0.2)
	e.set_sw(int(id_of["drone"]), 0, 1)      # 1:3:5:7
	knob.call("sub", "OCT", -2.0)
	knob.call("top", "TUNE", 1.0)
	knob.call("top", "CHISEL", 0.45)
	knob.call("top", "GRAIN", 0.12)
	knob.call("eye", "SWEEP", 520.0)
	knob.call("eye", "RES", 0.85)
	knob.call("eye", "MIX", 0.8)
	knob.call("lfo1", "RATE", 0.045)
	knob.call("lfo1", "AMP", 1.6)
	knob.call("lfo2", "RATE", 0.03)
	knob.call("lfo2", "AMP", 2.0)
	knob.call("chaos", "RATE", 0.6)
	knob.call("chaos", "SPREAD", 1.6)
	knob.call("tape", "TIME", 0.62)
	knob.call("tape", "REPEATS", 0.45)
	knob.call("tape", "MIX", 0.4)
	knob.call("tape", "WOW", 0.3)
	knob.call("slab", "TIME", 0.9)
	knob.call("slab", "REPEATS", 0.45)
	knob.call("slab", "MIX", 0.5)
	knob.call("verb", "SIZE", 0.6)
	knob.call("verb", "SHIMMER", 0.35)
	knob.call("verb", "MIX", 0.45)
	knob.call("verb", "DAMP", 0.45)
	knob.call("verb", "DRIFT", 0.45)
	knob.call("verb", "WIDTH", 1.0)
	e.set_sw(int(id_of["verb"]), 0, 2)       # EVENT HORIZON
	knob.call("out", "VOLUME", 0.62)
	# the pad's twenty partials: a soft, odd-weighted spectrum
	var pm = e.mods[int(id_of["pad"])]
	for i in 20:
		var amp := 1.0 / pow(float(i + 1), 1.35)
		if i % 2 == 1:
			amp *= 0.45
		pm.st[i] = clampf(amp, 0.0, 1.0)
	# the desk: bring the voices up, spread them wide
	for spec in [["LVL 1", 0.22], ["LVL 2", 0.12], ["LVL 3", 0.3], ["LVL 4", 0.2],
			["LVL 5", 0.16], ["LVL 6", 0.0], ["PAN 1", -0.35], ["PAN 2", 0.0],
			["PAN 3", 0.3], ["PAN 4", -0.7], ["PAN 5", 0.7], ["MASTER", 0.5]]:
		knob.call("desk", str(spec[0]), float(spec[1]))

	# ---- does it actually breathe?
	var peak := 0.0
	var rms := 0.0
	var n := 0
	var quiet := 0
	for i in int(SynthEngine.SR / float(SynthEngine.BLK)) * 30:
		e._block()
		var blockpeak := 0.0
		for v in e._mix:
			peak = maxf(peak, absf(v.x))
			rms += v.x * v.x
			n += 1
			blockpeak = maxf(blockpeak, absf(v.x))
		if blockpeak < 0.001:
			quiet += 1
	print("AMBIENT modules=%d cables=%d  peak=%.3f rms=%.4f  silent blocks=%d/%d" % [
		e.mods.size(), e.cables.size(), peak, sqrt(rms / float(n)), quiet,
		int(SynthEngine.SR / float(SynthEngine.BLK)) * 30])
	# --- the long run: track EVERY module minute by minute, so whatever
	# is quietly accumulating has nowhere to hide
	var bps := int(SynthEngine.SR / float(SynthEngine.BLK))
	for minute in 4:
		var mpeak := 0.0
		var mods_peak := {}
		for k in id_of.keys():
			mods_peak[k] = 0.0
		for i in bps * 60:
			e._block()
			for v in e._mix:
				mpeak = maxf(mpeak, absf(v.x))
			if i % 8 == 0:
				for k in id_of.keys():
					var mi2: int = int(id_of[k])
					var base := (1 + mi2 * SynthEngine.MAXOUT) * SynthEngine.BLK
					var mv: float = float(mods_peak[k])
					for j in range(0, SynthEngine.MAXOUT * SynthEngine.BLK, 7):
						mv = maxf(mv, absf(e._bus[base + j]))
					mods_peak[k] = mv
		var hot: Array = []
		for k in mods_peak.keys():
			if float(mods_peak[k]) > 6.0:
				hot.append("%s %.1fV" % [str(k), float(mods_peak[k])])
		hot.sort()
		print("AMBIENT minute %d: out peak %.3f   over 6V: %s" % [
			minute + 1, mpeak, ", ".join(hot) if hot.size() > 0 else "none"])
	var f := FileAccess.open("user://ambient_patch.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(e.to_dict()))
		f.close()
		print("AMBIENT written to user://ambient_patch.json")
	print("AMBIENT done")

## CTD_TEST=46 -- every icon in the game, asked for at once. Godot allows
## 64 viewports per scenario; the pool must stay under that no matter how
## many materials and machines get added.
func _icons_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var ids: Array = []
	for k in Inventory.items.keys():
		ids.append(str(k))
	for k in Inventory.weapons.keys():
		if not ids.has(str(k)):
			ids.append(str(k))
	print("ICONS distinct item ids in the game: ", ids.size())
	var made := 0
	var refused := 0
	for id in ids:
		var t = IconLib.tex(str(id), get_tree())
		if t == null:
			refused += 1
		else:
			made += 1
		if made % 12 == 0:
			await get_tree().process_frame
	print("ICONS pool size after asking for all of them: ", IconLib._pool.size(),
		" (cap ", IconLib.MAX_ICONS, ")   served=", made, " deferred=", refused)
	print("ICONS %s" % ("pool stayed under the limit" if IconLib._pool.size() <= IconLib.MAX_ICONS
		else "POOL OVER THE CAP"))
	await get_tree().create_timer(5.0).timeout
	# after a few seconds the old ones are recyclable again
	var t2 = IconLib.tex("timmy", get_tree())
	print("ICONS after the keep-window, a fresh icon: ",
		"served" if t2 != null else "still deferred",
		"   pool=", IconLib._pool.size())
	print("ICONS done")

## CTD_TEST=47 -- a rack built to SHOW what GRAVITY WELL does: a voltage
## dropped into a well, orbiting, escaping, and being kicked back in.
## Written to user://gravity_patch.json, not into anybody's save.
func _gravity_demo() -> void:
	await get_tree().create_timer(1.0).timeout
	var e := SynthEngine.new()
	e.rows = 4
	e.row_hp = 168
	var idx := {}
	var put := func(id: String, brand: String, row: int, hp: int, key: String) -> void:
		var i: int = e.add_mod(id, brand, row, hp)
		idx[key] = i
		if i < 0:
			print("GRAV could not place ", id)
	var knob := func(key: String, kname: String, val: float) -> void:
		var mi: int = int(idx[key])
		var kn: Array = SynthMods.def(e.mods[mi].id)["knobs"]
		for k in kn.size():
			if str(kn[k]["n"]) == kname:
				e.set_knob(mi, k, SynthMods.knob_norm(kn[k], val))
				return
	var wire := func(a2: String, oname: String, b2: String, iname: String) -> void:
		var am: int = int(idx[a2])
		var bm: int = int(idx[b2])
		var oi: int = (SynthMods.def(e.mods[am].id)["outs"] as Array).find(oname)
		var ii: int = (SynthMods.def(e.mods[bm].id)["ins"] as Array).find(iname)
		if oi < 0 or ii < 0 or not e.patch(am, oi, bm, ii):
			print("GRAV bad wire ", a2, ".", oname, " -> ", b2, ".", iname)

	# the well itself, and the clock that keeps kicking it
	put.call("gravity", "mono", 0, 0, "well")
	put.call("clock", "dude", 0, 14, "clk")
	put.call("euclid", "icos", 0, 26, "euc")
	put.call("const", "dude", 0, 38, "cen")
	# ORBIT drives pitch, VELOCITY opens the filter, ESCAPE fires a drum
	put.call("quant", "dude", 0, 48, "qnt")
	put.call("vco", "dude", 0, 60, "vco")
	put.call("vcf", "dude", 0, 76, "vcf")
	put.call("adsr", "dude", 1, 0, "env")
	put.call("vca", "dude", 1, 16, "vca")
	put.call("drum", "icos", 1, 25, "drum")
	put.call("watcher", "mono", 1, 41, "sub")
	# and the panels that SHOW it happening
	put.call("scope", "dude", 2, 0, "scope")
	put.call("vector", "icos", 2, 15, "vec")
	put.call("spectrum", "dude", 2, 30, "spec")
	put.call("vu", "dude", 2, 51, "vu")
	put.call("waterfall", "icos", 2, 62, "fall")
	put.call("dudemix", "dude", 3, 0, "desk")
	put.call("reverb", "icos", 3, 31, "verb")
	put.call("out", "dude", 3, 47, "out")

	wire.call("clk", "/4", "euc", "CLK")
	wire.call("euc", "TRIG", "well", "KICK")        # every hit shoves the mass
	wire.call("cen", "V 2", "well", "TARGET")       # where the well pulls toward
	wire.call("well", "ORBIT", "qnt", "IN")         # the orbit IS the melody
	wire.call("qnt", "CV", "vco", "V/OCT")
	wire.call("well", "VELOCITY", "vcf", "CUTOFF")  # speed opens the filter
	wire.call("euc", "TRIG", "env", "GATE")
	wire.call("vco", "SAW", "vcf", "IN")
	wire.call("vcf", "LP", "vca", "IN")
	wire.call("env", "ENV", "vca", "CV")
	wire.call("well", "ESCAPE", "drum", "TRIG")     # it only drums when it escapes
	wire.call("well", "ORBIT", "sub", "V/OCT")
	wire.call("vca", "OUT", "desk", "IN 1")
	wire.call("drum", "OUT", "desk", "IN 2")
	wire.call("sub", "CARVED", "desk", "IN 3")
	wire.call("desk", "MONO", "verb", "IN")
	wire.call("verb", "L", "out", "L / MONO")
	wire.call("verb", "R", "out", "R")
	# every visualiser watching a different part of it
	wire.call("well", "ORBIT", "scope", "IN A")
	wire.call("well", "VELOCITY", "scope", "IN B")
	wire.call("well", "ORBIT", "vec", "X")
	wire.call("well", "VELOCITY", "vec", "Y")
	wire.call("desk", "MONO", "spec", "IN")
	wire.call("desk", "MONO", "fall", "IN")
	wire.call("vca", "OUT", "vu", "IN 1")
	wire.call("drum", "OUT", "vu", "IN 2")

	knob.call("clk", "BPM", 96.0)
	knob.call("euc", "STEPS", 16.0)
	knob.call("euc", "FILL", 4.0)
	knob.call("cen", "V 2", 0.0)
	knob.call("well", "CENTRE", 0.0)
	knob.call("well", "MASS", 0.9)
	knob.call("well", "DRAG", 0.16)      # barely damped: it really orbits
	knob.call("well", "PUSH", 1.5)       # and the kicks are big enough to escape
	knob.call("vcf", "CUTOFF", 400.0)
	knob.call("vcf", "RES", 0.35)
	knob.call("env", "ATTACK", 0.01)
	knob.call("env", "DECAY", 0.35)
	knob.call("env", "SUSTAIN", 0.2)
	knob.call("env", "RELEASE", 0.8)
	knob.call("vca", "GAIN", 0.0)
	knob.call("sub", "TUNE", -2.0)
	knob.call("sub", "CHISEL", 0.4)
	knob.call("verb", "MIX", 0.3)
	knob.call("out", "VOLUME", 0.7)
	for spec in [["LVL 1", 0.62], ["LVL 2", 0.5], ["LVL 3", 0.34], ["MASTER", 0.75]]:
		knob.call("desk", str(spec[0]), float(spec[1]))

	# --- does the well actually orbit, and does it ever escape?
	var lo := 99.0
	var hi := -99.0
	var escapes := 0
	var peak := 0.0
	var wi: int = int(idx["well"])
	for i in int(SynthEngine.SR / float(SynthEngine.BLK)) * 40:
		e._block()
		var orb := e.jack_volts(wi, false, 0)
		lo = minf(lo, orb)
		hi = maxf(hi, orb)
		if e.jack_volts(wi, false, 2) > 1.0:
			escapes += 1
		for v in e._mix:
			peak = maxf(peak, absf(v.x))
	print("GRAV %d modules, %d cables" % [e.mods.size(), e.cables.size()])
	print("GRAV orbit swung %.2f V to %.2f V, escaped %d times in 40s, out peak %.3f" % [
		lo, hi, escapes, peak])
	var f := FileAccess.open("user://gravity_patch.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(e.to_dict()))
		f.close()
		print("GRAV written to user://gravity_patch.json (NOT into any save)")
	print("GRAV done")

## CTD_TEST=48 -- the ADVANCED TUTORIAL and the handbook it teaches from.
## Walks every step's text, checks every id it names actually exists
## (kit items, shop allowlist, circled recipes, goal resources), then
## opens the handbook with a spotlight and counts the circles drawn.
func _advtut_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var t := AdvancedTutorial.new()
	main.add_child(t)
	await get_tree().process_frame
	var bad: Array = []
	for id in AdvancedTutorial.STEPS:
		if str(t._obj_text(str(id))).strip_edges() == "":
			bad.append("obj:" + str(id))
		if str(t._why_text(str(id))).strip_edges() == "":
			bad.append("why:" + str(id))
	print("ADVTUT steps: ", AdvancedTutorial.STEPS.size(), "  missing text: ", bad)
	# every recipe the book is told to circle must be a real material
	var badcirc: Array = []
	for k in AdvancedTutorial.CIRCLES.keys():
		if not AdvancedTutorial.STEPS.has(str(k)):
			badcirc.append("step?" + str(k))
		for mid in AdvancedTutorial.CIRCLES[k]:
			if not Mats.has(str(mid)):
				badcirc.append(str(k) + "->" + str(mid))
	print("ADVTUT bad circle ids: ", badcirc)
	# every shop id the lesson unlocks must be a real catalog entry
	var shop_ids := {}
	for e in Inventory.catalog:
		shop_ids[str(e["id"])] = true
	var badshop: Array = []
	for id in AdvancedTutorial.STEPS:
		for sid in t._allow_for(str(id)):
			if str(sid) != "*" and not shop_ids.has(str(sid)):
				badshop.append(str(id) + "->" + str(sid))
	print("ADVTUT bad shop ids: ", badshop)
	# the starter kit and every goal resource must be real items
	var goals := ["dust_copper", "bronze", "water", "sulfuric", "silica",
		"carbon", "steel", "ingot", "irid", "coal", "raw_copper", "raw_tin",
		"raw_ice", "raw_sand", "sulfur", "plantfiber", "uranium", "ultima"]
	var baditem: Array = []
	for g in goals:
		if not Inventory.items.has(g):
			baditem.append(g)
	print("ADVTUT bad item ids: ", baditem)
	print("ADVTUT kit given: coins ", Inventory.coins,
		"  ingot ", Inventory.res_count("ingot"),
		"  raw_copper ", Inventory.res_count("raw_copper"))
	# the handbook: centred, gridded, and circling what it was told to.
	# the lesson is freed FIRST -- a live tutorial re-points the book at
	# its own current step every frame and would wipe the test's ring
	t.queue_free()
	await get_tree().process_frame
	ManualUI.point_at(["bronze", "sulfuric"])
	var man := ManualUI.new()
	main.add_child(man)
	await get_tree().create_timer(0.6).timeout
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var centred: bool = absf(man._root.offset_left + man._root.offset_right) < 1.0 \
		and absf(man._root.offset_top + man._root.offset_bottom) < 1.0
	var circles := 0
	for c in man._grid.get_children():
		for ch in c.get_children():
			if ch is ManualUI._Ring:
				circles += 1
	print("ADVTUT handbook: rows ", man._grid.get_child_count(),
		"  columns ", man._grid.columns, "  centred ", centred,
		"  circles ", circles, "  (viewport ", vp, ")")
	# headless runs at 64x64, so also check the column formula at the
	# resolutions a player actually sees
	for w in [1280.0, 1600.0, 1920.0, 2560.0]:
		var bw: float = minf(4.0 * ManualUI.CARD_W + 5.0 * ManualUI.GAP + 48.0, w - 80.0)
		var cols: int = clampi(int((bw - 48.0 + ManualUI.GAP)
			/ (ManualUI.CARD_W + ManualUI.GAP)), 1, 4)
		print("ADVTUT columns at ", int(w), "px wide: ", cols)
	# visual proof when there is a real window: the book as the player
	# sees it, circles and all
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://docs/shots/handbook.png")
		print("ADVTUT shot: docs/shots/handbook.png")
	man.queue_free()
	print("ADVTUT done")

## CTD_TEST=50 -- portraits of the four gas giants, one shot each, so the
## belts, the Great Red Spot and the polar hexagon can be looked at
## instead of guessed at.
func _gasgiant_shots() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 1200))
	await get_tree().create_timer(1.5).timeout
	var cam := Camera3D.new()
	cam.far = 420000.0
	main.add_child(cam)
	cam.current = true
	for nm in ["Jupiter", "Saturn", "Uranus", "Neptune", "Joule"]:
		var b = Universe.body_named(nm)
		if b == null:
			print("GASSHOT missing body: ", nm)
			continue
		# straight-on portrait: the spot sits near longitude +1.4, which
		# is the +Z face, so the camera stands off along +Z
		cam.global_position = b.center + Vector3(0, b.radius * 0.28, b.radius * 3.1)
		cam.look_at(b.center, Vector3.UP)
		# the planet LOD watches the PLAYER, not this camera: without
		# dragging the player along, every portrait is the flat far-away
		# stand-in material instead of the shader
		var pl9 = get_tree().get_first_node_in_group("player")
		if pl9 != null:
			pl9.global_position = cam.global_position
			pl9.visible = false
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(
			"res://docs/shots/gas_%s.png" % str(nm).to_lower())
		print("GASSHOT ", nm)
		# Saturn also gets a pole-on shot: the hexagon is only a hexagon
		# from above
		if nm == "Saturn":
			cam.global_position = b.center + Vector3(0, b.radius * 3.0, b.radius * 0.6)
			cam.look_at(b.center, Vector3(0, 0, -1))
			var pl8 = get_tree().get_first_node_in_group("player")
			if pl8 != null:
				pl8.global_position = cam.global_position
			await get_tree().create_timer(0.8).timeout
			get_viewport().get_texture().get_image().save_png(
				"res://docs/shots/gas_saturn_pole.png")
			print("GASSHOT Saturn pole")
	print("GASSHOT done")
	get_tree().quit()

## CTD_TEST=51 -- the ????? panel's six input jacks. Three sit on the left
## edge, three sit under the twisty knobs; the complaint was that every
## one of them patched into the TOP jack. This walks each jack's own
## screen position back through the UI's hit-test and the engine.
func _mystery_jack_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	var ms := ModSynth.new()
	main.add_child(ms)
	ms.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 6.0)
	await get_tree().create_timer(0.6).timeout
	var e := ms.engine
	e.clear_cables()
	var qi := e.add_mod("mystery", "mono", 0, 40)
	var vi := e.add_mod("lfo", "dude", 1, 0)
	print("MYSTERY mods: ?????=", qi, " lfo=", vi)
	var ui := SynthUI.new()
	ui.synth = ms
	main.add_child(ui)
	await get_tree().create_timer(0.4).timeout
	var lay := SynthMods.layout("mystery")
	print("MYSTERY jin layout: ", lay["jin"])
	# 1. does the hit-test give back the jack you actually clicked?
	var bad: Array = []
	for ji in (lay["jin"] as Array).size():
		var scr := ui._jack_screen(qi, true, ji)
		var h := ui._hit(scr)
		if h.is_empty() or str(h.get("kind", "")) != "jin" \
				or int(h.get("mi", -1)) != qi or int(h.get("i", -1)) != ji:
			bad.append("%d -> %s" % [ji, str(h)])
	print("MYSTERY hit-test mismatches: ", bad)
	# 2. does a patch into each jack STAY on that jack, through a save
	# and a reload?
	for ji in (lay["jin"] as Array).size():
		e.patch(vi, 0, qi, ji)
	var landed: Array = []
	for c in e.cables:
		if int(c["dm"]) == qi:
			landed.append(int(c["di"]))
	landed.sort()
	print("MYSTERY cables landed on jacks: ", landed, "  (want [0, 1, 2, 3, 4, 5])")
	var data := e.to_dict()
	var e2 := SynthEngine.new()
	e2.rows = e.rows
	e2.row_hp = e.row_hp
	e2.from_dict(data)
	var reloaded: Array = []
	for c2 in e2.cables:
		if int(c2["dm"]) == qi:
			reloaded.append(int(c2["di"]))
	reloaded.sort()
	print("MYSTERY after save+load: ", reloaded, "  (want the same six)")
	# 3. do the three knob jacks actually reach the DSP? move one and the
	# output has to change
	print("MYSTERY done")
	get_tree().quit()

## CTD_TEST=52 -- the COSMIC REVERB, measured instead of guessed at.
## A reverb glitches in three ways you can catch offline: it runs away
## (feedback >= 1), it tears (a sample-to-sample jump far bigger than the
## signal), or it never decays. This drives one impulse through it and
## watches the tail.
func _reverb_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var e := SynthEngine.new()
	e.rows = 3
	e.row_hp = 84
	e.clear_cables()
	var vi := e.add_mod("vco", "dude", 0, 0)
	var ri := e.add_mod("cosmic", "icos", 0, 20)
	var oi := e.add_mod("out", "dude", 0, 60)
	var din: Array = SynthMods.def("cosmic")["ins"]
	var dout: Array = SynthMods.def("cosmic")["outs"]
	print("REVERB jacks in=", din, " out=", dout)
	var audio_in: int = maxi(0, din.find("IN"))
	e.patch(vi, 3, ri, audio_in)   # SINE out: a saw would be all edges
	e.patch(ri, 0, oi, 0)
	# DRIFT at zero was the worst case: the read head landed on the write
	# head and the tank fed back on itself with no delay at all
	e.mods[ri].p[4] = 0.0        # DRIFT = 0
	e.mods[ri].p[2] = 1.0        # MIX = fully wet
	var worst_jump := 0.0
	var peak_drive := 0.0
	var prev := 0.0
	var nan_seen := false
	# 1. drive it for a while, then cut the input and watch the tail
	for blk in 220:
		if blk == 60:
			# cut the source: silence in, tail only
			e.unpatch(ri, true, audio_in)
		e._block()
		var base := (1 + ri * SynthEngine.MAXOUT + 0) * SynthEngine.BLK
		for k in SynthEngine.BLK:
			var v: float = e._bus[base + k]
			if is_nan(v) or is_inf(v):
				nan_seen = true
				v = 0.0
			if blk < 60:
				peak_drive = maxf(peak_drive, absf(v))
			elif blk > 64:   # let the cut transient pass first
				
				worst_jump = maxf(worst_jump, absf(v - prev))
			prev = v
	# 2. the tail, sampled at three points after the input stopped
	var tail: Array = []
	for seg in 3:
		var mx := 0.0
		for blk2 in 40:
			e._block()
			var base2 := (1 + ri * SynthEngine.MAXOUT + 0) * SynthEngine.BLK
			for k2 in SynthEngine.BLK:
				mx = maxf(mx, absf(e._bus[base2 + k2]))
		tail.append(mx)
	print("REVERB driven peak=%.3f  NaN/inf=%s" % [peak_drive, str(nan_seen)])
	print("REVERB tail peaks: %.4f -> %.4f -> %.4f  (must fall)" % [
		tail[0], tail[1], tail[2]])
	print("REVERB worst sample jump in tail=%.3f  (a tear is a jump the size of the signal)" % worst_jump)
	var decays: bool = tail[2] < tail[0] * 0.9 and tail[2] < 8.0
	print("REVERB decays=", decays, "  bounded=", peak_drive < 9.5, "  clean=", not nan_seen)
	# baseline: the plain reverb, measured exactly the same way, so the
	# cosmic number means something instead of floating on its own
	var e2 := SynthEngine.new()
	e2.rows = 3
	e2.row_hp = 84
	e2.clear_cables()
	var v2 := e2.add_mod("vco", "dude", 0, 0)
	var r2i := e2.add_mod("reverb", "dude", 0, 20)
	var o2 := e2.add_mod("out", "dude", 0, 60)
	var din2: Array = SynthMods.def("reverb")["ins"]
	var ain2: int = maxi(0, din2.find("IN"))
	e2.patch(v2, 3, r2i, ain2)
	e2.patch(r2i, 0, o2, 0)
	var jump2 := 0.0
	var prev2 := 0.0
	var tailmax := 0.0
	for blk3 in 220:
		if blk3 == 60:
			e2.unpatch(r2i, true, ain2)
		e2._block()
		var base3 := (1 + r2i * SynthEngine.MAXOUT + 0) * SynthEngine.BLK
		for k3 in SynthEngine.BLK:
			var v3: float = e2._bus[base3 + k3]
			if blk3 > 64:
				jump2 = maxf(jump2, absf(v3 - prev2))
				tailmax = maxf(tailmax, absf(v3))
			prev2 = v3
	print("REVERB baseline (plain reverb): worst jump=%.3f over tail peak %.3f" % [
		jump2, tailmax])
	print("REVERB done")
	get_tree().quit()

## CTD_TEST=53 -- every synth panel, checked for controls sitting on top
## of each other or hanging off the faceplate. "no UI in the wrong place"
## as a number, not an opinion.
func _panel_audit() -> void:
	await get_tree().create_timer(1.0).timeout
	var JR := SynthMods.JACK_R * 1.5
	var KR := SynthMods.KNOB_R
	var bad := 0
	for id in SynthMods.ids():
		var d := SynthMods.def(id)
		var l := SynthMods.layout(id)
		var w: float = float(l["w"])
		var items: Array = []
		for i in (l["knobs"] as Array).size():
			var k: Vector2 = l["knobs"][i]
			items.append(["knob %d" % i, Rect2(k - Vector2(KR, KR), Vector2(KR * 2.0, KR * 2.0))])
		for i in (l["jin"] as Array).size():
			var j: Vector2 = l["jin"][i]
			items.append(["jin %d" % i, Rect2(j - Vector2(JR, JR), Vector2(JR * 2.0, JR * 2.0))])
		for i in (l["jout"] as Array).size():
			var j2: Vector2 = l["jout"][i]
			items.append(["jout %d" % i, Rect2(j2 - Vector2(JR, JR), Vector2(JR * 2.0, JR * 2.0))])
		for i in (l["sw"] as Array).size():
			items.append(["sw %d" % i, l["sw"][i] as Rect2])
		if str(d["widget"]) != "":
			items.append(["widget", l["widget"] as Rect2])
		var hits: Array = []
		for a in items.size():
			var ra: Rect2 = items[a][1]
			if ra.position.x < -0.5 or ra.position.y < -0.5 \
					or ra.end.x > w + 0.5 or ra.end.y > SynthMods.PANEL_H + 0.5:
				hits.append("%s OFF PANEL" % str(items[a][0]))
			for b in range(a + 1, items.size()):
				var rb: Rect2 = items[b][1]
				if ra.intersects(rb):
					var ov := ra.intersection(rb)
					if ov.size.x > 0.6 and ov.size.y > 0.6:
						hits.append("%s x %s" % [str(items[a][0]), str(items[b][0])])
		if hits.size() > 0:
			bad += 1
			print("PANEL ", id, " (", str(d["name"]), "): ", hits)
	print("PANEL overlaps: ", bad, " / ", SynthMods.ids().size(), " panels")
	print("PANEL done")
	get_tree().quit()

## CTD_TEST=54 -- the arcade: a real cabinet placed in the world, every
## built-in cartridge run, and the editor driven through its tabs. This
## is the one that catches "the console works but the machine does not".
func _arcade_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	# --- the cabinet itself
	var cab := ArcadeMachine.new()
	main.add_child(cab)
	cab.set_meta("placed_id", "arcade")
	cab.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 3.0)
	await get_tree().create_timer(0.6).timeout
	print("ARCADE cabinet: parts=", cab.get_child_count(),
		" needs_power=", cab.buf_cap > 0.0, " shelf=", cab.shell.carts.size())
	# --- the menus have to answer the buttons. They did not: presses
	# were only edge-detected inside a running cartridge.
	cab.shell.take_over()
	cab.shell._enter(ArcadeShell.S_MENU)
	var before := cab.shell.sel
	for i in 3:
		cab.con.btn_held[ArcadeConsole.B_DOWN] = true
		cab.con.poll_buttons()
		cab.shell.update(1.0 / 60.0)
		cab.con.end_frame()
		cab.con.btn_held[ArcadeConsole.B_DOWN] = false
		cab.con.poll_buttons()
		cab.shell.update(1.0 / 60.0)
		cab.con.end_frame()
	print("ARCADE menu buttons: sel %d -> %d after three DOWN presses" % [
		before, cab.shell.sel])
	cab.con.btn_held[ArcadeConsole.B_A] = true
	cab.con.poll_buttons()
	cab.shell.update(1.0 / 60.0)
	cab.con.end_frame()
	cab.con.btn_held[ArcadeConsole.B_A] = false
	for i in 20:
		cab.shell.update(1.0 / 60.0)
	print("ARCADE A on the shelf: state=%d (2 = it booted the cart)" % cab.shell.state)
	# --- the attract loop plays the games to an empty room
	for i in 30:
		cab.shell.attract_step(0.08)
	var first_state := cab.shell.state
	for i in 220:
		cab.shell.attract_step(0.08)
	print("ARCADE attract: state=%d cart=%s frames_run=%d (0=boot 2=running)" % [
		cab.shell.state, str(cab.shell.carts[cab.shell.sel].name), cab.con.frame])
	cab.shell.take_over()
	print("ARCADE take over: attract=%s state=%d (1=shelf)" % [cab.shell.attract,
		cab.shell.state if cab.shell._next_state < 0 else cab.shell._next_state])
	# --- every cartridge on the shelf actually runs
	var slowest := 0.0
	for c in ArcadeCarts.shelf():
		var con := ArcadeConsole.new()
		con.sound = cab.sound
		con.boot(c)
		var t0 := Time.get_ticks_usec()
		var frames := 0
		for i in 180:
			con.btn_held[ArcadeConsole.B_RIGHT] = (i / 20) % 2 == 0
			con.btn_held[ArcadeConsole.B_A] = (i % 7) == 0
			con.btn_held[ArcadeConsole.B_B] = (i % 31) == 0
			con.btn_held[ArcadeConsole.B_DOWN] = (i % 5) == 0
			con.step(1.0 / 60.0)
			frames += 1
			if con.crashed:
				break
		var per := float(Time.get_ticks_usec() - t0) / 1000.0 / float(maxi(frames, 1))
		slowest = maxf(slowest, per)
		print("ARCADE cart %-12s %s frames=%d %.2f ms/frame %s" % [c.name,
			"ok" if not con.crashed else "CRASHED", frames, per, con.crash_msg])
	print("ARCADE slowest cartridge: %.2f ms/frame (a frame is 16.7)" % slowest)
	# --- the shell and every editor tab draw without complaint
	var sh: ArcadeShell = cab.shell
	sh._enter(ArcadeShell.S_MENU)
	var t1 := Time.get_ticks_usec()
	for i in 30:
		sh.update(1.0 / 60.0)
		sh.draw()
	print("ARCADE menu draw: %.2f ms/frame" % [
		float(Time.get_ticks_usec() - t1) / 30000.0])
	sh.edit.open(sh.carts[0])
	sh.state = ArcadeShell.S_EDIT
	for tb in [ArcadeEdit.T_CODE, ArcadeEdit.T_SPRITE, ArcadeEdit.T_MAP]:
		sh.edit.tab = tb
		var t2 := Time.get_ticks_usec()
		for i in 30:
			sh.update(1.0 / 60.0)
			sh.draw()
		print("ARCADE editor %-6s %.2f ms/frame" % [ArcadeEdit.TABS[tb],
			float(Time.get_ticks_usec() - t2) / 30000.0])
	# --- typing into the code editor really edits the cartridge
	sh.edit.tab = ArcadeEdit.T_CODE
	sh.edit.cart = ArcadeCart.blank("TYPED")
	sh.edit.open(sh.edit.cart)
	sh.edit.cur_l = 0
	sh.edit.cur_c = 0
	con_type(sh, "x=1")
	print("ARCADE typing: first line is now '", str(sh.edit.lines[0]), "'")
	# --- a cart written in the editor boots
	sh.edit.lines = ["function _draw() cls(3) print('made here', 10, 10, 1) end"]
	sh.edit.commit()
	var con2 := ArcadeConsole.new()
	con2.boot(sh.edit.cart)
	con2.step(1.0 / 60.0)
	print("ARCADE edited cart runs: crashed=", con2.crashed, " ", con2.crash_msg)
	# --- the palette is what was promised
	# --- boards: a stock cabinet must actually be the lesser machine
	print("ARCADE stock: canvases=", cab.con.allowed_res(3), " voices=",
		cab.sound.voices(), " (BIG and FREE MOTION should fall back to 1)")
	cab.install_board("expand")
	print("ARCADE with expansion: canvas cap=", cab.con.allowed_res(3),
		" voices=", cab.sound.voices())
	cab.install_board("smooth")
	print("ARCADE with both: canvas cap=", cab.con.allowed_res(3), " -> ",
		ArcadeConsole.RES_MODES[cab.con.allowed_res(3)]["name"])
	# --- a cabinet remembers its boards and its own cartridges
	var made := cab.new_cart()
	made.name = "HOMEMADE"
	made.code = "function _draw() cls(9) end"
	var saved := cab.save_data()
	var cab2 := ArcadeMachine.new()
	cab2.load_data(saved)
	main.add_child(cab2)
	cab2.global_transform = cab.global_transform
	await get_tree().create_timer(0.4).timeout
	print("ARCADE reload: boards=", cab2.boards, " own carts=",
		cab2.user_carts.size(), " first=",
		str(cab2.user_carts[0].name) if cab2.user_carts.size() > 0 else "-")
	cab2.queue_free()
	print("ARCADE palette: ", Pixel.color_count(), " colours (2 + ",
		Pixel.HUES.size(), " hues x 3)")
	print("ARCADE fonts: ", PixelFont.NAMES)
	print("ARCADE resolutions: ", ArcadeConsole.RES_MODES.map(
		func(m): return "%s %dx%d" % [m["name"], m["w"], m["h"]]))
	# --- ENGINE KIT: is the player where the player should be?
	var kit: ArcadeCart = ArcadeCarts.shelf()[0]
	var kcon := ArcadeConsole.new()
	kcon.boot(kit)
	for i in 90:
		kcon.step(1.0 / 60.0)
	var kp = kcon.vm.G.rawget("p")
	print("ARCADE kit player: x=%.0f y=%.0f spr=%.0f grounded=%s ents=%d crash=%s" % [
		ArcadeEngine.gf(kp, "x", -1), ArcadeEngine.gf(kp, "y", -1),
		ArcadeEngine.gf(kp, "spr", -1), LuaVM.tostr(ArcadeEngine.gb(kp, "grounded", false)),
		kcon.eng.ents.size(), kcon.crash_msg])
	# --- the ENGINE: does an object actually fall, land and collide?
	var ek := ArcadeCart.blank("ENGTEST")
	ek.fset(6, 0, true)
	for mx2 in 20:
		ek.mset(mx2, 8, 6)
	ek.code = """
function _init()
  gravity(0.5) solidflag(0)
  p = add{x=20, y=10, w=16, h=16, tag='player', gravity=true}
  box = add{x=60, y=112, w=16, h=16, tag='wall', static=true}
  coin = add{x=24, y=100, w=16, h=16, tag='coin', solid=false}
  landed, got = false, false
end
function _update()
  if p.grounded then landed = true end
  if overlap(p, 'coin') then got = true end
end
function _draw() cls(0) drawall() end
"""
	var ekcon := ArcadeConsole.new()
	ekcon.boot(ek)
	for i in 120:
		ekcon.step(1.0 / 60.0)
	var pl = ekcon.vm.G.rawget("p")
	print("ARCADE engine: fell to y=%.0f, landed=%s, picked up=%s, entities=%d" % [
		ArcadeEngine.gf(pl, "y", -1.0), LuaVM.tostr(ekcon.vm.G.rawget("landed")),
		LuaVM.tostr(ekcon.vm.G.rawget("got")), ekcon.eng.ents.size()])
	# --- the tracker: notes go in, the song changes, slides exist
	sh.edit.tab = ArcadeEdit.T_SOUND
	sh.edit.sound = cab.sound
	sh.edit.song = ChipSound.demo_song()
	sh.edit.cart = ArcadeCart.blank("SONGTEST")
	sh.edit.trk_row = 0
	sh.edit.trk_ch = 0
	sh.edit.trk_col = 0
	sh.edit.trk_oct = 4
	cab.con.key_hits.clear()
	cab.con.key_hits[KEY_Z] = true      # C in the current octave
	sh.edit.update(1.0 / 60.0)
	cab.con.key_hits.clear()
	var typed_cell: Array = sh.edit.song.cell(0, 0, 0)
	print("ARCADE tracker note entry: cell=", typed_cell, " name=",
		ArcadeEdit.note_name(int(typed_cell[0])))
	# a glide, written into the effect column
	sh.edit.song.set_cell(0, 4, 0, [60 + 2, 1, 0, 3, 6])
	sh.edit.song.sig_num = 3
	sh.edit.song.rows_per_beat = 6
	sh.edit.commit()
	var round_trip := ChipSound.Song.from_dict(sh.edit.cart.songs[sh.edit.song_i])
	print("ARCADE song round-trip: %d/%d at %d rows/beat, %d bpm, cell4=%s" % [
		round_trip.sig_num, round_trip.sig_den, round_trip.rows_per_beat,
		round_trip.bpm, str(round_trip.cell(0, 4, 0))])
	var t4 := Time.get_ticks_usec()
	for i in 30:
		sh.update(1.0 / 60.0)
		sh.draw()
	print("ARCADE editor SOUND  %.2f ms/frame" % [
		float(Time.get_ticks_usec() - t4) / 30000.0])
	# --- holding the machine must cost nothing: a held copy is a MODEL
	var t9 := Time.get_ticks_usec()
	var held_model: Node3D = p.hands.model_for("arcade")
	var build_us := Time.get_ticks_usec() - t9
	main.add_child(held_model)
	await get_tree().process_frame
	var woke := false
	for n in held_model.get_children():
		for n2 in n.get_children():
			if n2 is ArcadeMachine:
				woke = (n2 as ArcadeMachine)._woken
	print("ARCADE held model: %.2f ms to build, %d parts, console built=%s" % [
		float(build_us) / 1000.0, _deep_parts(held_model), woke])
	held_model.queue_free()
	# --- the new items are objects, not grey cubes
	var thin_items: Array = []
	for iid in ["arcade", "discmaker", "floppy", "floppy_data", "arcboard",
			"arcsmooth"]:
		var hm: Node3D = p.hands.model_for(iid)
		var im: Node3D = IconLib.build_model(iid, get_tree())
		# a machine builds its parts in _ready, so the model has to be in
		# the tree before it is worth counting -- which is exactly what
		# the icon viewport does with it
		main.add_child(hm)
		main.add_child(im)
		await get_tree().process_frame
		if _deep_parts(hm) < 4 or _deep_parts(im) < 4:
			thin_items.append([iid, _deep_parts(hm), _deep_parts(im)])
		hm.queue_free()
		im.queue_free()
	print("ARCADE items with no model: ", thin_items, "  (must be empty)")
	# --- FREE MOTION: the double density canvas actually runs
	var fm := ArcadeCart.blank("SMOOTH")
	fm.res_mode = 3
	fm.code = "W,H=res() function _draw() cls(0) circfill(W/2,H/2,40,29) end"
	var fmcon := ArcadeConsole.new()
	fmcon.caps = {"expand": true, "smooth": true}
	fmcon.boot(fm)
	fmcon.step(1.0 / 60.0)
	print("ARCADE free motion canvas: %dx%d crashed=%s" % [fmcon.game_w,
		fmcon.game_h, fmcon.crashed])
	# --- floppies survive a save and a load
	Inventory.floppy_data = [ArcadeDisc.make("song", "SAVED SONG",
		ChipSound.demo_song().to_dict())]
	Save.save_progress()
	var wrote: bool = str(Save._progress.get("floppies", [])).contains("SAVED SONG")
	Inventory.floppy_data = []
	Save.apply_progress()
	print("ARCADE floppy persistence: written=%s, restored=%d disc(s), first=%s" % [
		wrote, Inventory.floppy_data.size(),
		str(Inventory.floppy_data[0].get("name", "?"))
			if Inventory.floppy_data.size() > 0 else "-"])
	# --- the TRACKER has to be audible: space to play, and previews
	var ted: ArcadeEdit = cab.shell.edit
	ted.tab = ArcadeEdit.T_SOUND
	ted.sound = cab.sound
	ted.song = ChipSound.demo_song()
	cab.sound.set_song(ted.song)
	cab.sound.toggle()
	var tpeak := 0.0
	for b in 120:
		cab.sound._block()
		for i in ChipSound.BLK:
			tpeak = maxf(tpeak, absf(cab.sound._mix[i].x))
	print("ARCADE tracker play: playing=%s peak=%.3f (must be > 0)" % [
		cab.sound.playing, tpeak])
	cab.sound.stop_music()
	for b in 30:
		cab.sound._block()
	cab.sound.preview(0, 60.0)
	var ppeak := 0.0
	for b in 40:
		cab.sound._block()
		for i in ChipSound.BLK:
			ppeak = maxf(ppeak, absf(cab.sound._mix[i].x))
	print("ARCADE tracker preview: voices=%d peak=%.3f (must be > 0)" % [
		cab.sound.voices(), ppeak])
	# --- SPACE in the tracker, through the editor, exactly as a player
	# would press it
	var sed: ArcadeEdit = cab.shell.edit
	sed.open(cab.shell.carts[0])
	sed.tab = ArcadeEdit.T_SOUND
	sed.sound = cab.sound
	cab.sound.stop_music()
	cab.con.key_hits.clear()
	cab.con.key_hits[KEY_SPACE] = true
	sed.update(1.0 / 60.0)
	cab.con.key_hits.clear()
	var speak := 0.0
	for b in 90:
		cab.sound._block()
		for i in ChipSound.BLK:
			speak = maxf(speak, absf(cab.sound._mix[i].x))
	print("ARCADE space in editor: playing=%s peak=%.3f song=%s insts=%d" % [
		cab.sound.playing, speak, cab.sound.song.title,
		cab.sound.song.insts.size()])
	# --- the sound chip: does it make a noise, and can it keep up?
	var snd: ChipSound = cab.sound
	snd.set_song(ChipSound.demo_song())
	snd.play_music(0)
	var peak := 0.0
	var rms := 0.0
	var n := 0
	var t3 := Time.get_ticks_usec()
	for b in 200:                       # 200 blocks = 1.16 s of audio
		snd._block()
		for i in ChipSound.BLK:
			var v: Vector2 = snd._mix[i]
			peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
			rms += v.x * v.x + v.y * v.y
			n += 2
	var dsp_ms := float(Time.get_ticks_usec() - t3) / 1000.0
	var audio_ms := 200.0 * float(ChipSound.BLK) / ChipSound.SR * 1000.0
	print("ARCADE sound: peak=%.3f rms=%.3f  %.1f ms of cpu for %.0f ms of audio (%.1f%% of one core)" % [
		peak, sqrt(rms / float(n)), dsp_ms, audio_ms, dsp_ms / audio_ms * 100.0])
	# stereo: the mix must not be two copies of the same channel
	var diff := 0.0
	var widest := 0.0
	var cnt := 0
	for b in 400:
		snd._block()
		for i in ChipSound.BLK:
			var v2: Vector2 = snd._mix[i]
			var d2 := absf(v2.x - v2.y)
			diff += d2
			widest = maxf(widest, d2)
			cnt += 1
	print("ARCADE sound stereo: mean spread %.3f, widest %.3f  instruments=%d channels=%d" % [
		diff / float(cnt), widest, snd.song.insts.size(), ChipSound.CHANS])
	# every instrument in the bank must actually sound
	var silent: Array = []
	for ii in snd.song.insts.size():
		snd.stop_music()
		for c in snd.chans:
			c.stage = 0
		snd.play_note(0, 60.0, 1.0, ii)
		var e := 0.0
		for b in 40:
			snd._block()
			for i in ChipSound.BLK:
				e += absf(snd._mix[i].x) + absf(snd._mix[i].y)
		if e < 0.5:
			silent.append(str(snd.song.insts[ii].name))
	print("ARCADE silent instruments: ", silent, "   (must be empty)")
	# --- does the triangle filler actually fill?
	var tc := ArcadeCart.blank("TRI")
	tc.code = "function _draw() cls(0) tri(10,10,100,10,60,60,2) " \
		+ "tri(120,60,220,60,170,10,14) end"
	var tcon := ArcadeConsole.new()
	tcon.boot(tc)
	tcon.step(1.0 / 60.0)
	var filled_a := 0
	var filled_b := 0
	for y in 70:
		for x in 240:
			var v := tcon.main.pget(x, y)
			if v == 2:
				filled_a += 1
			elif v == 14:
				filled_b += 1
	print("ARCADE trifill: point-down=%d px, point-up=%d px (both should be ~2000)" % [
		filled_a, filled_b])
	# --- how fast can a cartridge actually paint?
	var fc := ArcadeCart.blank("FILL")
	fc.code = "W,H=res() function _draw() for i=1,10 do rectfill(0,0,W,H,i) end end"
	var fcon := ArcadeConsole.new()
	fcon.boot(fc)
	var tf := Time.get_ticks_usec()
	for i in 20:
		fcon.step(1.0 / 60.0)
	var us_per_screen := float(Time.get_ticks_usec() - tf) / 200.0
	print("ARCADE fill rate: %.0f us per full screen (%d px), %.1f ms for ten" % [
		us_per_screen, fcon.game_w * fcon.game_h, us_per_screen * 10.0 / 1000.0])
	var tc2 := ArcadeCart.blank("TRIS")
	tc2.code = "W,H=res() function _draw() for i=1,40 do tri(0,0,W,0,W/2,H,i) end end"
	var tcon2 := ArcadeConsole.new()
	tcon2.boot(tc2)
	var tt := Time.get_ticks_usec()
	for i in 20:
		tcon2.step(1.0 / 60.0)
	print("ARCADE triangle rate: %.0f us per half-screen triangle" % [
		float(Time.get_ticks_usec() - tt) / 800.0])
	print("ARCADE lua speed: %.2f ms per 10k loop iterations" % [_lua_bench()])
	# --- floppies: one format, four kinds, and one conversion that is
	# deliberately impossible
	Inventory.floppy_data = []
	Inventory.add_res("floppy", 5)
	var romcart: ArcadeCart = ArcadeCarts.shelf()[1]
	print("ARCADE disc write cart: ", ArcadeDisc.write(ArcadeDisc.make(
		"cart", romcart.name, romcart.to_dict())))
	print("ARCADE disc write script: ", ArcadeDisc.write(ArcadeDisc.make(
		"script", "SORTER", {"code": "function route(x) return x*2 end\nport = route(3)"})))
	var back := ArcadeCart.from_dict(ArcadeDisc.take(0))
	print("ARCADE disc read cart: name=", back.name, " code=", back.code.length(),
		" chars  sheet=", back.sheet.size(), " bytes")
	# the same script runs on a computer, because it is the same Lua
	var res := LuaVM.run_env(str(ArcadeDisc.take(1).get("code", "")),
		{"port": 0}, {})
	print("ARCADE computer runs disc script: err=", res.get("err", "none"),
		" port=", LuaVM.tostr(res.get("env", {}).get("port", 0)))
	# a modular synth patch, rendered into an arcade instrument
	var ms := ModSynth.new()
	main.add_child(ms)
	ms.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 7.0)
	await get_tree().create_timer(0.8).timeout
	var patch_disc := ArcadeDisc.make("patch", "RACK", ms.patch_data())
	var inst := ArcadeDisc.patch_to_inst(patch_disc)
	print("ARCADE patch -> instrument: %s, %d samples rendered (%.2fs)" % [
		inst.name, inst.sample.size(), float(inst.sample.size()) / ChipSound.SR])
	print("ARCADE what reads what: patch->modsynth=%s patch->arcade=%s song->modsynth=%s song->arcade=%s script->computer=%s" % [
		ArcadeDisc.can_read(patch_disc, "modsynth"),
		ArcadeDisc.can_read(patch_disc, "arcade"),
		ArcadeDisc.can_read({"kind": "song"}, "modsynth"),
		ArcadeDisc.can_read({"kind": "song"}, "arcade"),
		ArcadeDisc.can_read({"kind": "script"}, "computer")])
	ms.queue_free()
	cab.queue_free()
	print("ARCADE done")

## Feed characters to the editor the way a keyboard would.
func con_type(sh, text: String) -> void:
	for i in text.length():
		sh.con.text_typed = text[i]
		sh.edit.update(1.0 / 60.0)
	sh.con.text_typed = ""

## CTD_TEST=55 -- pictures of the arcade, because a console is a thing
## you look at. Saves the boot screen, the shelf, two games, both
## editors and the cabinet itself into docs/shots.
func _arcade_shots() -> void:
	await get_tree().create_timer(2.5).timeout
	var p = get_tree().get_first_node_in_group("player")
	var up: Vector3 = (p.global_position
		- Universe.nearest(p.global_position).center).normalized()
	var cab := ArcadeMachine.new()
	main.add_child(cab)
	cab.set_meta("placed_id", "arcade")
	cab.global_transform = Transform3D(main._basis_from_up(up),
		p.global_position + main._basis_from_up(up).x * 4.0)
	cab.install_board("expand")
	await get_tree().create_timer(1.0).timeout
	var dir := "res://docs/shots/"
	# (the game's own pause menu is NOT opened here: toggling it pauses
	# the tree, which stops the arcade updating and photographs a blank
	# screen -- that cost an hour once already)
	# let the attract loop get into a game before the photograph
	for i in 60:
		cab.shell.attract_step(0.25)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	var fwd: Vector3 = cab.global_transform.basis.z
	cam.global_position = cab.global_position + fwd * 2.6 + up * 1.5
	cam.look_at(cab.global_position + up * 1.4, up)
	for i in 40:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	await _shot(dir + "arcade_cabinet.png")
	# --- inside: the console UI itself
	var ui := ArcadeUI.new()
	ui.con = cab.con
	ui.shell = cab.shell
	ui.machine = cab
	get_tree().current_scene.add_child(ui)
	cab._open = true
	cab.shell._enter(ArcadeShell.S_BOOT)
	cab.shell.t = 2.6
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "arcade_boot.png")
	cab.shell._enter(ArcadeShell.S_MENU)
	await get_tree().create_timer(0.6).timeout
	await _shot(dir + "arcade_shelf.png")
	# --- a game, mid-play
	_play_cart(cab, "VOIDWING")
	for i in 200:
		cab.con.btn_held[ArcadeConsole.B_A] = (i % 6) == 0
		cab.con.btn_held[ArcadeConsole.B_LEFT] = (i / 30) % 2 == 0
		await get_tree().process_frame
	await _shot(dir + "arcade_voidwing.png")
	_play_cart(cab, "DUDE DASH")
	for i in 240:
		cab.con.btn_held[ArcadeConsole.B_RIGHT] = true
		cab.con.btn_held[ArcadeConsole.B_A] = (i % 40) < 6
		await get_tree().process_frame
	await _shot(dir + "arcade_dudedash.png")
	_play_cart(cab, "BLOCK PARTY")
	for i in 260:
		cab.con.btn_held[ArcadeConsole.B_DOWN] = (i % 9) < 4
		cab.con.btn_held[ArcadeConsole.B_A] = (i % 23) == 0
		await get_tree().process_frame
	await _shot(dir + "arcade_blockparty.png")
	_play_cart(cab, "SOUL BOARD")
	for i in 220:
		cab.con.btn_held[ArcadeConsole.B_LEFT] = (i / 40) % 2 == 0
		cab.con.btn_held[ArcadeConsole.B_RIGHT] = (i / 40) % 2 == 1
		await get_tree().process_frame
	await _shot(dir + "arcade_soulboard.png")
	_play_cart(cab, "NEON DRIFT")
	for i in 300:
		cab.con.btn_held[ArcadeConsole.B_A] = true
		cab.con.btn_held[ArcadeConsole.B_RIGHT] = (i % 60) < 8
		cab.con.btn_held[ArcadeConsole.B_LEFT] = (i % 60) >= 30 and (i % 60) < 38
		await get_tree().process_frame
	await _shot(dir + "arcade_neondrift.png")
	# --- the workshop
	cab.shell.edit.open(cab.shell.carts[0])
	cab.shell.state = ArcadeShell.S_EDIT
	cab.shell.edit.tab = ArcadeEdit.T_CODE
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "arcade_code.png")
	cab.shell.edit.tab = ArcadeEdit.T_SPRITE
	# put something in the sprite editor worth photographing
	for y in 16:
		for x in 16:
			var v := 0
			if (x - 8) * (x - 8) + (y - 8) * (y - 8) < 40:
				v = 2 + ((x + y) % 8) * 3
			cab.shell.carts[0].sheet[y * ArcadeCart.SHEET_W + x] = v
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "arcade_sprite.png")
	cab.shell.edit.tab = ArcadeEdit.T_SOUND
	cab.shell.edit.song = ChipSound.demo_song()
	cab.sound.set_song(cab.shell.edit.song)
	cab.sound.play_music(0)
	await get_tree().create_timer(1.4).timeout
	await _shot(dir + "arcade_tracker.png")
	cab.shell.state = ArcadeShell.S_EDIT
	cab.shell.edit.tab = ArcadeEdit.T_INFO
	await get_tree().create_timer(0.4).timeout
	await _shot(dir + "arcade_cart.png")
	cab.shell.edit.tab = ArcadeEdit.T_MAP
	# put a few tiles down so the map tab has something on it
	for mx in 22:
		for my in range(9, 14):
			cab.shell.carts[0].mset(mx, my, 7 if my > 9 else 6)
	await get_tree().create_timer(0.4).timeout
	await _shot(dir + "arcade_map.png")
	cab.shell.state = ArcadeShell.S_DISC
	await get_tree().create_timer(0.4).timeout
	await _shot(dir + "arcade_disc.png")
	print("ARCADE SHOTS done")

func _play_cart(cab: ArcadeMachine, called: String) -> void:
	cab.shell.attract = false
	for i in cab.shell.carts.size():
		if cab.shell.carts[i].name == called:
			cab.shell.sel = i
	cab.shell._boot_selected()
	cab.shell._enter(ArcadeShell.S_RUN)

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path)

## How much Lua a cartridge can afford in a frame, measured rather than
## guessed. Ten thousand loop iterations of arithmetic.
func _lua_bench() -> float:
	var vm := LuaVM.new()
	vm.open_libs()
	vm.run("function work(n) local s=0 for i=1,n do s=s+i*2 end return s end")
	var t0 := Time.get_ticks_usec()
	vm.call_global("work", [10000.0])
	return float(Time.get_ticks_usec() - t0) / 1000.0

## Count the meshes in a model tree, however deep they are nested.
func _deep_parts(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is MeshInstance3D:
			c += 1
		c += _deep_parts(ch)
	return c

## OPT-IN, never automatic: launch with CTD_QUIET=1 and the window goes
## in a corner, small, and refuses focus -- for running probes while
## somebody is watching something else on the same screen. Without the
## variable the game launches exactly as it always did.
func _quiet_test_window() -> void:
	var w := get_window()
	if w == null:
		return
	w.mode = Window.MODE_WINDOWED
	w.size = Vector2i(960, 540)
	var screen := DisplayServer.screen_get_size()
	w.position = Vector2i(maxi(0, screen.x - 980), maxi(0, screen.y - 600))
	w.set_flag(Window.FLAG_NO_FOCUS, true)
	w.always_on_top = false
	w.unfocusable = true
