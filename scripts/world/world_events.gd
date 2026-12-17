class_name WorldEvents
extends WorldPart
## Things that turn up on their own: invaders, stalkers, the saucer, new neighbours.

var main: Main

var _ufo: UFO
var _ufo_day: int = -1
var _pop_t: float = 30.0

## Slowly restock destroyed crates on every planet.
var _stalker_cd := 0.0

## The stalker-thulhus answer wrath. Above 40 they gather (three of
## them, one at a time); below 25 they fold away. They only ever watch.
var _stalker_scan_t := 0.0

var _big_cd := 0.0
var _big_seen := false

## Births, immigration, whatever it is: keep the planet peopled.
func _repopulate() -> void:
	if Game.earth_body == null or Game.earth_cities.is_empty() \
			or main._player == null or Game.earth_pop_target <= 0:
		return
	var b = Game.earth_body
	var ppos: Vector3 = main._player.global_position
	if Game.zone != "" and Game.has_proxy:
		ppos = Game.player_proxy   # indoors still counts as present
	if ppos.distance_to(b.center) > float(b.radius) + 250.0:
		return   # nobody's watching: the sim is paused, so is the stork
	var n := 0
	for h in get_tree().get_nodes_in_group("earth_human"):
		if h is EarthHuman and not h._dead:
			n += 1
	if n >= Game.earth_pop_target:
		return
	var ci := randi() % Game.earth_cities.size()
	var city: Dictionary = Game.earth_cities[ci]
	var cd: Vector3 = (city["dir"] + Vector3(randf_range(-0.15, 0.15),
		randf_range(-0.15, 0.15), randf_range(-0.15, 0.15))).normalized()
	var hm := EarthHuman.new()
	hm.saved = {"age": randf_range(0.0, 800.0)}   # young. new in town.
	hm.setup(b)
	hm.home_city = ci
	main.add_child(hm)
	hm.global_transform = Transform3D(main._basis_from_up(cd),
		b.center + cd * (float(b.radius) + 1.2))

func _update_stalkers(delta: float) -> void:
	if Game.tutorial_session or Game.dead:
		return
	_stalker_cd -= delta
	# census at 2Hz: wrath doesn't change fast enough to justify a
	# per-frame group scan
	_stalker_scan_t -= delta
	if _stalker_scan_t > 0.0:
		return
	_stalker_scan_t = 0.5
	var live: Array = []
	for st in get_tree().get_nodes_in_group("stalker"):
		if is_instance_valid(st):
			live.append(st)
	var no_stalk: bool = Game.monolith_stage >= 8 or Game.zone != "" \
		or Game.playtime < Game.god_restrained_until \
		or (main._player != null
		and Game.zone == ""
		and main._player.global_position.length() > Universe.BOUNDARY)
	if no_stalk:
		for st9 in live:
			if st9.has_method("depart"):
				st9.depart()
		return
	var bigs9 := get_tree().get_nodes_in_group("big_stalker")
	if bigs9.is_empty():
		if _big_seen:
			_big_seen = false
			_big_cd = 240.0
	else:
		_big_seen = true
	_big_cd = maxf(0.0, _big_cd - 0.5)
	if Game.wrath >= 55.0:
		# deep wrath: the BIG one surfaces (one at a time is plenty),
		# and a slain one stays dead four minutes before another comes
		if bigs9.is_empty() and _big_cd <= 0.0 and main._player != null:
			var big := BigStalker.new()
			main.add_child(big)
			var upB: Vector3 = main._player.global_transform.basis.y
			var sideB: Vector3 = upB.cross(Vector3(randf_range(-1, 1),
				randf_range(-1, 1), randf_range(-1, 1))).normalized()
			if sideB.length() < 0.5:
				sideB = upB.cross(Vector3.RIGHT).normalized()
			big.global_position = main._player.global_position \
				+ sideB * 220.0 + upB * randf_range(40.0, 80.0)
	if Game.wrath >= 40.0:
		if live.size() < 3 and _stalker_cd <= 0.0 and main._player != null:
			_stalker_cd = 7.0
			var stk := Stalker.new()
			main.add_child(stk)
			var up9: Vector3 = main._player.global_transform.basis.y
			var side9: Vector3 = up9.cross(Vector3(randf_range(-1, 1), randf_range(-1, 1),
				randf_range(-1, 1))).normalized()
			if side9.length() < 0.5:
				side9 = up9.cross(Vector3.RIGHT).normalized()
			stk.global_position = main._player.global_position \
				+ side9 * 45.0 + up9 * randf_range(4.0, 12.0)
	elif Game.wrath < 25.0:
		for st2 in live:
			st2.depart()

func _spawn_invaders() -> void:
	# Deep-space voids, far from any planet (zero gravity out here).
	# a few fixed classics + a whole scattered fleet, everywhere you fly
	var spots: Array = [
		Vector3(0, 13000, 9000), Vector3(16000, 3000, -9000), Vector3(-11000, -13000, 7000),
	]
	for i in 22:
		var cand := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() \
			* randf_range(2500.0, 26000.0)
		var nb = Universe.nearest(cand)
		if cand.distance_to(nb.center) > nb.radius + 800.0:
			spots.append(cand)
	for s in spots:
		var inv := Invader.new()
		main.add_child(inv)
		inv.global_position = s
		inv.build(Color("#8cff5a"))
	# Clawde crabs -- valuable but breaking them angers the gods.
	for s in [Vector3(700, -300, 1200), Vector3(-900, 500, -600),
			Vector3(2200, 1400, -2600), Vector3(-2600, -1100, 2400)]:
		var crab := ClawdeCrab.new()
		main.add_child(crab)
		crab.global_position = s
		crab.build()

## Trial button inside the hall: NOW the pyramids come. Never on top of you.
## Wrath maxed: spawn the descending noodle god above the player.
## Max wrath: no chasing monster anymore. JUDGMENT comes from the sky --
## the watcher's own tendril takes you. Appease below 40 before it
## closes and it lets go.
func noodle_wrath_event() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		Game.wrath_event_over(true)
		return
	var j := NoodleWatcher.JudgmentFx.new()
	j.target = p
	main.add_child(j)
	j.global_position = p.global_position
	Sfx.play_at("rumble", p.global_position, 8.0)

## Cheat: drag the trader here, whatever day it is. He is not happy.
func summon_ufo() -> void:
	if _ufo and is_instance_valid(_ufo):
		_ufo.queue_free()
	_ufo = UFO.new()
	main.add_child(_ufo)
	var pos := main._active_pos()
	var up := Universe.surface_up(Universe.nearest(pos), pos)
	_ufo.global_position = pos + up * 60.0 + Vector3(40, 0, 0)
	if main._hud:
		main._hud.flash("the saucer arrives, annoyed. \"this isn't tuesday.\"")
	Sfx.play("warp")

# ---------------------------------------------------------- rifts + time

## Stalkers, newcomers and the saucer market, on their own clocks.
func tick(delta: float) -> void:
	_update_stalkers(delta)
	# demographics: when the census dips, someone new steps off the rail
	# into a city. only while a player is around to live in
	_pop_t -= delta
	if _pop_t <= 0.0:
		_pop_t = randf_range(20.0, 40.0)
		_repopulate()
	# --- the UFO market: Tuesdays (and some Saturdays), new spot each time ---
	var day := Game.day_index()
	if day != _ufo_day:
		_ufo_day = day
		if _ufo and is_instance_valid(_ufo):
			_ufo.queue_free()
			_ufo = null
		if Game.is_ufo_day():
			_ufo = UFO.new()
			main.add_child(_ufo)
			var rng := RandomNumberGenerator.new()
			rng.seed = day * 977
			_ufo.global_position = Vector3(
				rng.randf_range(-6000, 6000), rng.randf_range(-2000, 3000),
				rng.randf_range(-6000, 6000)) * Universe.world_scale
			if main._hud:
				main._hud.flash("a saucer slid into the system. it's %s." % Game.weekday_name())
