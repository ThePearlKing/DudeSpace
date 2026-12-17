class_name PlayerFinder
extends Part
## The locator gadget.

var player: Player

## The locator: single-instance targets ping alone, mine entrance pings the
## nearest one on this planet, swarm targets (invaders, rifts) ping ALL of
## them at once. 45s green HUD waypoints.
## Lock the locator onto a PLANET picked on the map: 30s ping that
## keeps tracking even if the planet moves (looking at you, Harold).
func locate_planet(b) -> void:
	Game.locator_planet = str(b.name)
	Game.locator_targets = [b.center]
	Game.locator_label = str(b.name).to_upper()
	Game.locator_lie = 1.0
	Game.locator_until = Game.playtime + 30.0
	Sfx.play("click", -10.0)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.flash("LOCATOR: " + Game.locator_label)

func locate(mode: int) -> void:
	Game.locator_planet = ""   # a category ping releases the planet lock
	Game.locator_mode = mode
	var label := ""
	var targets: Array = []
	match Game.locator_mode:
		0:
			label = "SPACE INVADERS"
			for n in get_tree().get_nodes_in_group("invader"):
				targets.append(n.global_position)
		1:
			label = "SHADOW TEMPLE"
			targets = [Zones.SHADOW_POS]
		2:
			label = "UFO"
			var u = get_tree().get_first_node_in_group("ufo")
			if u:
				targets = [u.global_position]
		4:
			label = "MINE ENTRANCE"
			if Main.here != null:
				var best4 := 1e18
				for mpos in Main.here.mines.mine_positions():
					var d5: float = player.global_position.distance_squared_to(mpos)
					if d5 < best4:
						best4 = d5
						targets = [mpos]
		5:
			label = "CONNECT 4 ARENA"
			var c4 = get_tree().get_first_node_in_group("connect4")
			if c4:
				targets = [c4.global_position]
		3:
			label = "TIME RIFT"
			if Main.here != null:
				for r in Main.here.rifts._rifts:
					targets.append(r)
		7:
			label = "NEXUS STATION"
			var nxl = get_tree().get_first_node_in_group("nexus")
			if nxl != null and nxl is Node3D:
				targets = [nxl.global_position]
		6:
			label = "NOODLE GOD"
			var nwl = get_tree().get_first_node_in_group("noodle_watcher")
			if nwl != null and nwl is Node3D:
				targets = [nwl.global_position]
	if Game.locator_mode == 8:
		# the spot you died on, if you have. Asked for, never volunteered.
		label = "LAST DEATH"
		if Game.has_last_death:
			targets = [Game.last_death]
	var hud = get_tree().get_first_node_in_group("hud")
	if targets.is_empty():
		Game.locator_until = -1.0
		Sfx.play("denied", -16.0)
		if hud:
			hud.flash("LOCATOR: no %s found" % ("death on record" if
				Game.locator_mode == 8 else label))
		return
	Game.locator_targets = targets
	Game.locator_label = label
	# the god reads FALSE: the locator insists it's 4x farther than it is.
	# instruments agree it is enormous. instruments refuse to agree where.
	Game.locator_lie = 4.0 if Game.locator_mode == 6 else 1.0
	Game.locator_until = Game.playtime + 45.0
	Sfx.play("click", -10.0)
	if hud:
		if targets.size() > 1:
			hud.flash("LOCATOR: %s x%d" % [label, targets.size()])
		else:
			hud.flash("LOCATOR: " + label)
