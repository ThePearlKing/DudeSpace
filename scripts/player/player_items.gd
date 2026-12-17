class_name PlayerItems
extends Part
## Right-click: what each held item does when used.

var player: Player

func _use_selected() -> void:
	if player._ui_open() or Game.dead or Game.mode != Game.Mode.ON_FOOT:
		return
	var slot := Inventory.selected
	var id: String = Inventory.slot_id(slot)
	# right-click a PET (crosshair ON it) with anything that isn't
	# food/cage -> stay / follow
	if id not in ["catfood", "cage", "caged_animal", "caged_human"]:
		var sp2 := player.get_world_3d().direct_space_state
		var fp2 := player._camera.global_position
		var qp2 := PhysicsRayQueryParameters3D.create(fp2, fp2 - player._camera.global_transform.basis.z * 7.0)
		qp2.exclude = [player.get_rid()]
		var hp2 := sp2.intersect_ray(qp2)
		if hp2:
			var pn: Node = hp2.collider
			while pn:
				if pn is Animal and pn.is_in_group("pet"):
					pn.toggle_stay()
					return
				pn = pn.get_parent()
	if id == "":
		return
	if id == "dudemap":
		for mf in get_tree().get_nodes_in_group("mainframe"):
			if mf is MainframeComplex:
				mf.services.map_use()
				return
		return
	if id == "locator":
		var lui = get_tree().get_first_node_in_group("locator_ui")
		if lui and lui.has_method("open"):
			lui.open()
		return
	# the wiring tools
	if id == "wiretool":
		player.wiring._tool_connect("power")
		return
	if id == "funneltool":
		player.wiring._tool_connect("item")
		return
	var body := Universe.nearest(player.global_position)
	var ahead := player.global_position - player.global_transform.basis.z * 3.0
	var up := (ahead - body.center).normalized()
	var place := body.center + up * body.radius
	# a SPACE STATION DECK under the crosshair hosts machines directly
	var deck := player.builder._deck_under_crosshair()
	if deck != null:
		up = deck.global_transform.basis.y
		place = player._deck_hit + up * 0.0
	elif Game.zone != "":
		# indoors: machines go where you LOOK, snapped down to the
		# floor or a catwalk deck -- never embedded in a wall
		up = Vector3.UP
		var isp := player.get_world_3d().direct_space_state
		var f0 := player._camera.global_position
		var iq := PhysicsRayQueryParameters3D.create(f0,
			f0 - player._camera.global_transform.basis.z * 10.0)
		iq.exclude = [player.get_rid()]
		var ih := isp.intersect_ray(iq)
		if ih:
			var drop := PhysicsRayQueryParameters3D.create(
				ih.position + Vector3.UP * 0.3, ih.position + Vector3.DOWN * 8.0)
			drop.exclude = [player.get_rid()]
			var gh := isp.intersect_ray(drop)
			if gh and gh.normal.dot(Vector3.UP) > 0.7:
				place = gh.position
			else:
				Sfx.play("denied")   # that's a wall. walls hold paintings.
				return
		else:
			place = player.global_position - player.global_transform.basis.z * 3.0
	match id:
		"biprop":
			# liquid oxygen and glycerin: a serious pour of rocket fuel
			Inventory.fuel = minf(Inventory.fuel_max, Inventory.fuel + 250.0)
			Inventory.remove_res("biprop", 1)
			Sfx.play("place")
			var hudbp = get_tree().get_first_node_in_group("hud")
			if hudbp:
				hudbp.flash("+250 rocket fuel  (%.0f / %.0f)" % [
					Inventory.fuel, Inventory.fuel_max])
			return
		"coolcell":
			# slot it into a reactor: the loop comes back to full and
			# runs colder from here on
			var rc := player.wiring._machine_under_crosshair()
			if rc != null and rc is EMachines.NuclearReactor:
				rc.coolant = 100.0
				rc.cooled = int(rc.get("cooled")) + 1 if "cooled" in rc else 1
				Inventory.remove_res("coolcell", 1)
				Sfx.play("place")
				var hudc = get_tree().get_first_node_in_group("hud")
				if hudc:
					hudc.flash("coolant cell installed — loop refilled, %d cell(s) fitted"
						% int(rc.cooled))
			else:
				Sfx.play("denied")
				var hudc2 = get_tree().get_first_node_in_group("hud")
				if hudc2:
					hudc2.flash("aim at a nuclear reactor to fit the cell")
			return
		"plasmatorch":
			# cuts one ore block clean out of the rock, whatever it is
			var sp5 := player.get_world_3d().direct_space_state
			var f5 := player._camera.global_position
			var q5 := PhysicsRayQueryParameters3D.create(f5,
				f5 - player._camera.global_transform.basis.z * 6.0)
			q5.exclude = [player.get_rid()]
			var h5 := sp5.intersect_ray(q5)
			var cut := false
			if h5:
				var n5: Node = h5.collider
				while n5 != null:
					if n5 is Destructible:
						n5.destroy((n5.global_position - player.global_position).normalized())
						cut = true
						break
					n5 = n5.get_parent()
			Sfx.play("shoot" if cut else "denied", -8.0)
			if cut:
				var hudt = get_tree().get_first_node_in_group("hud")
				if hudt:
					hudt.flash("plasma cut")
			return
		"arcade":
			# a hand-sized cabinet: nine parts, not the hundred the real
			# one is made of. Holding a machine must not cost a frame.
			player.hands._hm_box(Vector3(0.17, 0.3, 0.16), Vector3(0, 0.02, 0),
				Color("#2a2338"), 0.12)
			player.hands._hm_box(Vector3(0.15, 0.09, 0.02), Vector3(0, 0.11, 0.08),
				Color("#0e0d14"), 0.05)
			player.hands._hm_box(Vector3(0.13, 0.07, 0.01), Vector3(0, 0.11, 0.092),
				Color("#4fa4ff"), 1.6)
			player.hands._hm_box(Vector3(0.17, 0.035, 0.03), Vector3(0, 0.17, 0.07),
				Color("#ffe9a8"), 1.4)
			player.hands._hm_box(Vector3(0.17, 0.02, 0.09), Vector3(0, 0.03, 0.07),
				Color("#1a1626"), 0.1)
			player.hands._hm_cyl(0.008, 0.03, Vector3(-0.05, 0.05, 0.08),
				Color("#c8ccd4"), 0.4)
			player.hands._hm_box(Vector3(0.014, 0.014, 0.014), Vector3(-0.05, 0.068, 0.08),
				Color("#e43b44"), 0.6)
			for bx9 in [-0.01, 0.02, 0.05]:
				player.hands._hm_box(Vector3(0.016, 0.008, 0.016), Vector3(bx9, 0.045, 0.075),
					Color("#feae34"), 0.7)
			for nx9 in [-1.0, 1.0]:
				player.hands._hm_box(Vector3(0.008, 0.24, 0.008), Vector3(nx9 * 0.085, 0.05, 0.08),
					Color("#26c2cd") if nx9 < 0.0 else Color("#e14bd6"), 2.2)
		"discmaker":
			player.hands._hm_box(Vector3(0.22, 0.2, 0.18), Vector3.ZERO, Color("#3f3a56"), 0.12)
			player.hands._hm_box(Vector3(0.14, 0.012, 0.02), Vector3(0, 0.03, 0.092),
				Color("#08080c"), 0.03)
			player.hands._hm_box(Vector3(0.18, 0.03, 0.14), Vector3(0, 0.115, 0),
				Color("#2a2735"), 0.1)
			player.hands._hm_cyl(0.02, 0.012, Vector3(0, 0.135, 0), Color("#4fa4ff"), 1.4)
			player.hands._hm_box(Vector3(0.012, 0.012, 0.012), Vector3(0.08, 0.03, 0.095),
				Color("#3aff6a"), 2.0)
		"floppy", "floppy_data":
			# a three and a half inch disc: shell, shutter, label
			var shell_col := Color("#3a3f4a") if id == "floppy" else Color("#2a4a72")
			player.hands._hm_box(Vector3(0.19, 0.19, 0.02), Vector3.ZERO, shell_col, 0.15)
			player.hands._hm_box(Vector3(0.085, 0.06, 0.026), Vector3(0.03, 0.08, 0),
				Color("#c8ccd4"), 0.35)
			player.hands._hm_box(Vector3(0.03, 0.05, 0.028), Vector3(0.055, 0.08, 0),
				Color("#8d97a5"), 0.3)
			player.hands._hm_box(Vector3(0.15, 0.075, 0.024), Vector3(0, -0.04, 0.002),
				Color("#e8e2d0") if id == "floppy" else Color("#fee761"), 0.25)
			if id == "floppy_data":
				for ly in 3:
					player.hands._hm_box(Vector3(0.1, 0.006, 0.026),
						Vector3(-0.01, -0.02 - float(ly) * 0.018, 0.003),
						Color("#3a3446"), 0.1)
			player.hands._hm_box(Vector3(0.02, 0.02, 0.024), Vector3(-0.075, -0.075, 0),
				Color("#1a1a20"), 0.1)
		"arcboard", "arcsmooth":
			# a board: substrate, chips, an edge connector, traces
			var bc := Color("#1e4a2a") if id == "arcboard" else Color("#1e3a5a")
			player.hands._hm_box(Vector3(0.24, 0.15, 0.012), Vector3.ZERO, bc, 0.15)
			for cx9 in [-0.06, 0.03]:
				player.hands._hm_box(Vector3(0.07, 0.05, 0.016), Vector3(cx9, 0.02, 0.006),
					Color("#15151c"), 0.1)
				for pin in 4:
					player.hands._hm_box(Vector3(0.008, 0.008, 0.014),
						Vector3(cx9 - 0.03 + float(pin) * 0.02, -0.012, 0.006),
						Color("#c8ccd4"), 0.4)
			for tr in 3:
				player.hands._hm_box(Vector3(0.2, 0.004, 0.014),
					Vector3(0, -0.03 - float(tr) * 0.015, 0.006),
					Color("#3aff6a") if id == "arcboard" else Color("#4fa4ff"), 1.2)
			for gold in 8:
				player.hands._hm_box(Vector3(0.012, 0.02, 0.014),
					Vector3(-0.09 + float(gold) * 0.026, -0.072, 0.004),
					Color("#ffd23f"), 0.6)
		"chemmanual":
			Game.chem_manual = true
			if get_tree().get_first_node_in_group("manual_ui") == null:
				get_tree().current_scene.add_child(ManualUI.new())
			Sfx.play("learn", -8.0)
			return
		"chest", "furnace", "coinifier", "autominer", "autominer2", "autominer3", \
		"crusher", "alloyfurn", "alloyfurn2", "alloyfurn3", \
		"benchlab", "chemlab", "chemlab2", "chemlab3", "electrolyser", "electrolyser2", \
		"ultimabatt", \
		"separator", "separator2", "cryoplant", "cryoplant2", "spawnbeacon", \
		"generator", "coaldrill", "bioreactor", "rtg", "creativegen", "prisreactor", "nreactor", "capacitor", "efurnace", "eseller", "netanalyser", \
		"tv", "tvbig", "camtv", "modsynth", "modsynth2", "modsynth3":
			# PREVIEW FIRST: a ghost shows exactly where it lands
			player.builder._start_ghost("tvish", id)
			return
		"atm", "ecomputer", "scomputer", "ultracap", "elight", "lightbox", "switch", "teleporter", "extender", "bench", "nterm", "radio":
			# PREVIEW FIRST, like everything else you can put down
			player.builder._start_ghost("tvish", id)
			return
		"__never__":
			if Universe.inside_body(player.global_position):
				Sfx.play("denied")
				var hudi = get_tree().get_first_node_in_group("hud")
				if hudi:
					hudi.flash("can't place machines inside a planet")
				return
			if id in ["coaldrill", "autominer"] and Game.zone != "":
				Sfx.play("denied")   # nothing to drill in a pocket dimension
				return
			var n: Node3D
			match id:
				"chest": n = Chest.new()
				"furnace": n = Furnace.new()
				"coinifier": n = Coinifier.new()
				"autominer": n = AutoMiner.new()
				"spawnbeacon": n = SpawnBeacon.new()
				"generator": n = EMachines.Generator.new()
				"coaldrill": n = EMachines.CoalDrill.new()
				"bioreactor": n = EMachines.Bioreactor.new()
				"rtg": n = EMachines.RTG.new()
				"netanalyser": n = EMachines.NetworkAnalyser.new()
				"creativegen": n = EMachines.CreativeGen.new()
				"prisreactor": n = EMachines.PrismReactor.new()
				"nreactor": n = EMachines.NuclearReactor.new()
				"capacitor": n = EMachines.Capacitor.new()
				"efurnace": n = EMachines.EFurnace.new()
				"eseller": n = EMachines.ESeller.new()
				"atm": n = ATM.new()
				"ecomputer": n = Computers.EComputer.new()
				"scomputer": n = Computers.SorterComputer.new()
				"ultracap": n = EMachines.UltraCapacitor.new()
				"elight": n = EMachines.ELight.new()
				"lightbox": n = EMachines.LightBox.new()
				"switch": n = EMachines.Switch.new()
				"bench": n = Bench.new()
				"nterm": n = NeuralinkTerminal.new()
				"radio": n = RadioTower.new()
				"teleporter": n = EMachines.Teleporter.new()
				"extender": n = EMachines.Extender.new()
				"tv":
					n = TVSet.TV.new()
				"tvbig":
					var tvb := TVSet.TV.new()
					tvb.big = true
					n = tvb
				"camtv": n = TVSet.SpyCam.new()
			player.get_parent().add_child(n)
			n.set_meta("placed_id", id)
			n.set_meta("owner", Net.my_name())
			n.global_transform = Transform3D(player._basis_from_up(up), place)
			Net.broadcast_place(id, n.global_position, up)
			# spawn beacons place DORMANT -- press F to claim one
			Inventory.clear_slot(slot)
			Sfx.play("place")
		"waypoint":
			var wnode := Waypoint.new()
			# aiming at a rocket? the waypoint rides IT
			var wsp := player.get_world_3d().direct_space_state
			var wf := player._camera.global_position
			var wq := PhysicsRayQueryParameters3D.create(wf, wf - player._camera.global_transform.basis.z * 10.0)
			wq.exclude = [player.get_rid()]
			var wh := wsp.intersect_ray(wq)
			var wrk: Node = null
			if wh:
				var wn: Node = wh.collider
				while wn:
					if wn is Rocket:
						wrk = wn
						break
					wn = wn.get_parent()
			if wrk:
				wrk.add_child(wnode)
				wnode.set_meta("placed_id", "waypoint")
				wnode.set_meta("owner", Net.my_name())
				wnode.global_position = wh.position
			else:
				player.get_parent().add_child(wnode)
				wnode.set_meta("placed_id", "waypoint")
				wnode.set_meta("owner", Net.my_name())
				wnode.global_transform = Transform3D(player._basis_from_up(up), place)
			Net.broadcast_place("waypoint", wnode.global_position, up)
			Inventory.remove_res("waypoint", 1)
			Sfx.play("place")
		"rocket", "rocket2":
			if Game.zone == "flat" or Universe.inside_body(player.global_position):
				# pockets, colony interiors, facilities, mines: no pads
				Sfx.play("denied")
				var hudr = get_tree().get_first_node_in_group("hud")
				if hudr:
					hudr.flash("can't place rockets in here")
				return
			var rk := Rocket.new()
			rk.mk2 = id == "rocket2"
			player.get_parent().add_child(rk)
			rk.set_meta("placed_id", id)
			rk.set_meta("owner", Net.my_name())
			# deep space: park it floating right in front of you
			var nb2 = Universe.nearest(player.global_position)
			if Game.zone == "" and player.global_position.distance_to(nb2.center) > nb2.radius + 40.0:
				up = player.global_transform.basis.y
				rk.global_transform = Transform3D(player._rocket_basis(up),
					player.global_position - player.global_transform.basis.z * 10.0)
			else:
				rk.global_transform = Transform3D(player._rocket_basis(up), place + up * 3.0)
			if Inventory.hyper_rockets > 0:   # this hull still has its drive
				Inventory.hyper_rockets -= 1
				rk.hyperdrive = true
			# rockets serialize their NOSE as "up", same as the world save
			Net.broadcast_place(id, rk.global_position, -rk.global_transform.basis.z)
			Inventory.clear_slot(slot)
			Sfx.play("place")
		"fuel":
			var r := player._nearest_in("rocket", 8.0)
			if r:
				# Rocket 2.0: double-size tank AND canisters load double
				var fmult: float = 2.0 if (r is Rocket and r.mk2) else 1.0
				Inventory.fuel = minf(Inventory.fuel_max * fmult,
					Inventory.fuel + 50.0 * fmult)
				Inventory.clear_slot(slot)
				Sfx.play("smelt")
				Inventory.changed.emit()
			else:
				Sfx.play("denied")
		"hyperdrive":
			# ship equipment: install it ON a nearby rocket
			var rh := player._nearest_in("rocket", 8.0)
			if rh and rh is Rocket and not rh.hyperdrive:
				rh.hyperdrive = true
				Inventory.clear_slot(slot)
				Sfx.play("learn")
			else:
				Sfx.play("denied")
		"engine_mk2":
			# the Mk2 is a GLOBAL fit: right-click near any ship installs
			# it for good (holding it used to do nothing at all)
			var rm2 := player._nearest_in("rocket", 8.0)
			var hudm = get_tree().get_first_node_in_group("hud")
			if Inventory.engine_mk2:
				Sfx.play("denied")
				if hudm:
					hudm.flash("the Mk2 is already fitted -- every burn is +60%")
			elif rm2 and rm2 is Rocket:
				Inventory.engine_mk2 = true
				Inventory.clear_slot(slot)
				Sfx.play("learn")
				if hudm:
					hudm.flash("ENGINE MK2 fitted: +60% thrust, forever")
			else:
				Sfx.play("denied")
				if hudm:
					hudm.flash("stand next to a rocket to fit the Mk2")
		"nucengine":
			# mk2-only ship part
			var rn := player._nearest_in("rocket", 8.0)
			if rn and rn is Rocket and rn.mk2 and not rn.nuclear:
				rn.nuclear = true
				Inventory.clear_slot(slot)
				Sfx.play("learn")
			elif rn and rn is Rocket and not rn.mk2:
				Sfx.play("denied")
				var hud9 = get_tree().get_first_node_in_group("hud")
				if hud9:
					hud9.flash("the Nuclear Engine only fits a Rocket 2.0")
			else:
				Sfx.play("denied")
		"coil":
			var cm := player.wiring._machine_under_crosshair()
			if cm and cm is Machine and not cm.has_coil:
				cm.add_coil()
				Inventory.clear_slot(slot)
				Sfx.play("learn")
			else:
				Sfx.play("denied")
		"backpack", "backpack2", "ubackpack":
			var ui := get_tree().get_first_node_in_group("storage_ui")
			if ui and ui.has_method("open_backpack"):
				ui.open_backpack(id)
		"permapple":
			_apple_prompt(slot)
		"cage":
			var an := player._nearest_in("animal", 6.0)
			var hu := player._nearest_in("earth_human", 6.0)
			if an and an is Animal:
				# store its GENOME -- the exact same creature comes back
				# out, even after saving and quitting
				Inventory.caged_data.append({
					"g": an.genome, "tamed": an.tamed,
					"ground": an._ground_only, "bug": an._bug,
				})
				an.queue_free()
				Inventory.clear_slot(slot)
				Inventory.give("caged_animal", 1)
				Sfx.play("place")
			elif hu and hu is EarthHuman:
				# humans fit in cages too. same guy comes back out --
				# name, face, shirt, grudges, everything
				hu._release_seat()
				Inventory.caged_data.append({"human": hu.capture()})
				IconLib._pool.erase("caged_human")   # the box has a new face
				hu.queue_free()
				Inventory.clear_slot(slot)
				Inventory.give("caged_human", 1)
				Sfx.play("place")
			else:
				Sfx.play("denied")
		"caged_animal":
			var body2 := Universe.nearest(player.global_position)
			# pop the newest ANIMAL box (humans travel under their own item)
			var d2: Dictionary = {}
			for ci in range(Inventory.caged_data.size() - 1, -1, -1):
				if not Inventory.caged_data[ci].has("human"):
					d2 = Inventory.caged_data[ci]
					Inventory.caged_data.remove_at(ci)
					break
			var out := Animal.new()
			if not d2.is_empty():
				out.setup(body2, bool(d2.get("ground", false)), bool(d2.get("bug", false)), int(d2.get("g", -1)))
				player.get_parent().add_child(out)
				if bool(d2.get("tamed", false)):
					out.tame()
			else:
				out.setup(body2)
				player.get_parent().add_child(out)
			out.global_position = place + up * 1.0
			out.flat_home = Game.zone == "flat"   # released indoors: floor pet
			Inventory.clear_slot(slot)
			Inventory.give("cage", 1)   # the cage survives
			Sfx.play("place")
		"caged_human":
			var bodyh := Universe.nearest(player.global_position)
			var dh: Dictionary = {}
			for ci in range(Inventory.caged_data.size() - 1, -1, -1):
				if Inventory.caged_data[ci].has("human"):
					dh = Inventory.caged_data[ci]
					Inventory.caged_data.remove_at(ci)
					break
			var outh := EarthHuman.new()
			if dh.has("human"):
				outh.saved = dh["human"]
			outh.setup(bodyh)
			player.get_parent().add_child(outh)
			outh.global_position = place + up * 1.0
			Inventory.clear_slot(slot)
			Inventory.give("cage", 1)   # the cage survives
			Sfx.play("place")
		"housekit":
			var hopts: Array = []
			for k in House.KINDS:
				hopts.append({"id": k, "label": {"small": "Small House",
					"two_story": "Two-Story House", "box": "Compact Box",
					"basement": "House w/ Basement", "factory": "Factory House",
					"tower": "Skyscraper", "moonbase": "Moonbase",
					"station": "Space Station Platform (SPACE only)"}[k]})
			hopts.append({"id": "demolish", "label": "DELETE (click a house)"})
			var pui := PickUI.new().configure("HOUSE TYPE", hopts,
				func(kind: String) -> void:
					if kind == "demolish":
						player._hwreck_mode = true
						player._door_mode = false
						player._wreck_mode = false
						var hudh = get_tree().get_first_node_in_group("hud")
						if hudh:
							hudh.flash("DELETE — click any house or machine. ONE click. the red box shows what dies (right-click cancels)")
					else:
						player.builder._start_ghost("house", kind))
			get_tree().current_scene.add_child(pui)
		"furnkit":
			var fopts: Array = []
			for k2 in Furniture.KINDS:
				var lbl2: String = k2.capitalize()
				if k2 == "doorframe":
					lbl2 = "Door Frame (place INSIDE, on a wall)"
				fopts.append({"id": k2, "label": lbl2})
			fopts.append({"id": "door", "label": "Door Tool (click two door frames)"})
			fopts.append({"id": "wreck", "label": "DESTROY (click any furniture)"})
			var pui2 := PickUI.new().configure("FURNITURE (2 plantfiber)", fopts,
				func(kind: String) -> void:
					if kind == "door":
						player.builder._door_tool()
					elif kind == "wreck":
						player._wreck_mode = true
						player._door_mode = false
						var hudw = get_tree().get_first_node_in_group("hud")
						if hudw:
							hudw.flash("DESTROY — click furniture to break it (right-click cancels)")
					else:
						player.builder._start_ghost("furn", kind))
			get_tree().current_scene.add_child(pui2)
		"blastcharge":
			# a mining charge: same physics as a grenade, thrown gently,
			# and it opens ore beds instead of arguments
			var bc := Grenade.new()
			player.get_parent().add_child(bc)
			bc.global_position = player._camera.global_position \
				- player._camera.global_transform.basis.z * 1.0
			bc.vel = -player._camera.global_transform.basis.z * 9.0 \
				+ player.global_transform.basis.y * 2.0
			Inventory.remove_res("blastcharge", 1)
			Sfx.play("click", -12.0)
		"grenade":
			var gr := Grenade.new()
			player.get_parent().add_child(gr)
			gr.global_position = player._camera.global_position - player._camera.global_transform.basis.z * 1.0
			gr.vel = -player._camera.global_transform.basis.z * 18.0 + player.global_transform.basis.y * 4.0
			Inventory.remove_res("grenade", 1)
			Sfx.play("click", -14.0)
		"nchip":
			# brain surgery, field edition: nearest head within reach
			var hu2 := player._nearest_in("earth_human", 6.0)
			var an3 := player._nearest_in("animal", 6.0)
			if hu2 and hu2 is EarthHuman:
				hu2.chipped = true
				hu2.add_chip_visual()
				Inventory.clear_slot(slot)
				Sfx.play("learn")
			elif an3 and an3 is Animal:
				an3.set_meta("chipped", true)
				Inventory.clear_slot(slot)
				Sfx.play("learn")
			else:
				Sfx.play("denied")
		"catfood":
			var an2 := player._nearest_in("animal", 6.0)
			if an2 and an2 is Animal and not an2.tamed:
				an2.tame()
				Inventory.clear_slot(slot)
			else:
				Sfx.play("denied")
		_:
			Inventory.use_item(slot)

## The apple deserves ceremony: game pauses, mouse frees, and the run
## ends only on an explicit, deliberate click.
func _apple_prompt(slot: int) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(460, 200)
	panel.size = Vector2(460, 200)
	panel.position = Vector2(-230, -100)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1a0808")
	sb.border_color = Color("#8b0000")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 14)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 22)
	panel.add_child(pad)
	pad.add_child(col)
	var q := Label.new()
	q.text = "Eat the apple?"
	q.add_theme_font_size_override("font_size", 26)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(q)
	var warn := Label.new()
	warn.text = "(Warning: this will end your run)"
	warn.add_theme_font_size_override("font_size", 14)
	warn.modulate = Color("#ff5a5a")
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(warn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var eat := Button.new()
	eat.text = "Eat it"
	eat.custom_minimum_size = Vector2(160, 46)
	eat.modulate = Color("#ff8080")
	row.add_child(eat)
	var no := Button.new()
	no.text = "No"
	no.custom_minimum_size = Vector2(160, 46)
	row.add_child(no)

	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var closer := func(eaten: bool) -> void:
		layer.queue_free()
		get_tree().paused = false
		if eaten:
			Inventory.clear_slot(slot)
			if str(Inventory.equip.get("charm", "")) == "charm":
				Game.permadeath()   # the charm eats the death quietly
			else:
				# no charm, no mercy: roll the sendoff
				get_tree().current_scene.add_child(AppleCinematic.new())
		elif not Game.dead:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# two yeses to die: the first press only asks harder
	var armed := [false]
	eat.pressed.connect(func() -> void:
		if armed[0]:
			closer.call(true)
		else:
			armed[0] = true
			q.text = "Are you sure?"
			eat.text = "Yes"
			eat.modulate = Color("#ff4040")
			Sfx.play("denied", -12.0))
	no.pressed.connect(func() -> void: closer.call(false))
