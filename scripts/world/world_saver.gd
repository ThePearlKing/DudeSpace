class_name WorldSaver
extends WorldPart
## Everything you placed, to a list and back.

var main: Main

var _save_t: float = 5.0
var _world_load_ok := false   # only a CLEAN restore may overwrite the save
var _unrestored: Array = []   # entries we couldn't spawn: carried forward, never deleted
var _caged: Array = []   # actual Animal nodes riding along in cages

## Serialize every PLAYER-PLACED thing (machines, chests, beacons,
## parked rockets) including contents, energy, scripts, and the wire
## graph (as indices into this same list).
func collect_world() -> Array:
	var nodes: Array = []
	for grp in ["machine", "chest", "spawn", "autominer", "rocket", "waypoint", "itemdrop", "bench", "nterm", "house"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n) and (n.has_meta("placed_id") or n is ItemDrop) and not nodes.has(n):
				if n is Rocket and n.piloted:
					continue   # in-flight rocket saves via its own path
				nodes.append(n)
	var idx := {}
	for i in nodes.size():
		idx[nodes[i]] = i
	var out: Array = []
	for n in nodes:
		var up: Vector3 = n.global_transform.basis.y
		if n is Rocket:
			up = -n.global_transform.basis.z   # nose = surface up for rockets
		if n is ItemDrop:
			out.append({"id": "itemdrop", "drop_id": n.id, "n": n.count,
				"pos": [n.global_position.x, n.global_position.y, n.global_position.z],
				"up": [up.x, up.y, up.z]})
			continue
		# WHICH WAY IT FACED. Saving only 'up' meant every machine, TV
		# and camera came back on rejoin pointing wherever _basis_from_up
		# happened to land -- the synth case turned its back on the room.
		var fwdz: Vector3 = n.global_transform.basis.z
		var e := {
			"id": str(n.get_meta("placed_id")),
			"pos": [n.global_position.x, n.global_position.y, n.global_position.z],
			"up": [up.x, up.y, up.z],
			"fwd": [fwdz.x, fwdz.y, fwdz.z],
			"owner": str(n.get_meta("owner", "")),
		}
		if n is Machine:
			e["buf"] = n.buf
			e["slot_in"] = n.in_slot
			e["slot_out"] = n.out_slot
			var wo: Array = []
			for k in n.wires_out.size():
				var w = n.wires_out[k]
				# VALIDITY FIRST. A freed node blows up on `is`, and that
				# error aborts collect_world entirely -- which is how a
				# whole base once got saved as an empty world. Never ask
				# a dead reference what type it is.
				if not is_instance_valid(w):
					continue
				if w is Machine.CoilNode and is_instance_valid(w.host) and idx.has(w.host):
					wo.append([idx[w.host], -1])   # -1 = "that machine's coil"
				elif idx.has(w):
					wo.append([idx[w], int(n.wire_ports[k]) if k < n.wire_ports.size() else k + 1])
			var fo: Array = []
			for k2 in n.funnels_out.size():
				var f = n.funnels_out[k2]
				if not is_instance_valid(f):
					continue
				if idx.has(f):
					fo.append([idx[f], int(n.funnel_ports[k2]) if k2 < n.funnel_ports.size() else k2 + 1])
			e["wires"] = wo
			e["funnels"] = fo
			e["coil"] = n.has_coil
			if "tname" in n:
				e["tname"] = n.tname
			if "on" in n:
				e["sw_on"] = n.on
			if "script_src" in n:
				e["script"] = n.script_src
		if n is Chest:
			e["storage"] = n.storage
		if n is House:
			e["kind"] = n.kind
			e["hslot"] = n.slot
			e["hh"] = n.human_home
			e["howner"] = n.owner_uid
			e["howner_n"] = n.owner_name
			e["hroom_n"] = n.roommate_name
			e["hoff"] = [n.room_offset.x, n.room_offset.y, n.room_offset.z]
			e["hlinks"] = n.links.duplicate()
			# yaw relative to the restore basis: docked/ring stations kept
			# rotating on rejoin because only 'up' survived the save
			var hrefb: Basis = main._basis_from_up(up)
			var hzz: Vector3 = hrefb.inverse() * n.global_transform.basis.z
			e["hyaw"] = atan2(hzz.x, hzz.z)
			# the FULL forward too: near the poles _basis_from_up's
			# reference axis flips on float rounding and hyaw replays in
			# the wrong frame -- hfwd needs no reference at all
			var hbz: Vector3 = n.global_transform.basis.z
			e["hfwd"] = [hbz.x, hbz.y, hbz.z]
		if n is Furniture:
			e["fkind"] = n.kind
			# ACTUAL orientation, as yaw relative to the restore basis --
			# rejoining used to randomize it and doorframes went sideways
			var refb: Basis = main._basis_from_up(up)
			var zz: Vector3 = refb.inverse() * n.global_transform.basis.z
			e["fyaw"] = atan2(zz.x, zz.z)
		if n is Factory.BenchLab:
			e["bottles"] = n.bottles.duplicate()
		if n is ArcadeMachine:
			e["arcade"] = n.save_data()
		if n is Factory.AlloyFurnace or n is Factory.Processor:
			e["recipe"] = n.recipe
			e["charge"] = n.store.duplicate()
		if n is ModSynth:
			e["synth"] = n.patch_data()
		if n is RadioTower:
			e["rfreq"] = n.freq
			e["raim"] = [n.aim_dir.x, n.aim_dir.y, n.aim_dir.z]
			e["rtrack"] = "@noodle" if n.track_node != null \
				else (str(n.track_body.name) if n.track_body != null else "")
		if n is Waypoint:
			e["wcol"] = n.col_i
			e["won"] = n.enabled
		if n is Rocket:
			e["hyper"] = n.hyperdrive
		out.append(e)
	# the census: every living human rides the world save -- same souls
	# on rejoin, same grudges, same shirts
	for h in get_tree().get_nodes_in_group("earth_human"):
		if h is EarthHuman and is_instance_valid(h) and not h._dead:
			out.append({"id": "human",
				"pos": [h.global_position.x, h.global_position.y, h.global_position.z],
				"data": h.capture()})
	# data we couldn't spawn survives untouched -- at the END, because
	# every wire above is a position in this list
	out.append_array(_unrestored)
	return out

func restore_world() -> void:
	_world_load_ok = false
	_unrestored = []
	var entries := Save.saved_world()
	var made: Array = []
	# a saved census replaces the freshly generated population wholesale
	var has_census := false
	for e0 in entries:
		if e0 is Dictionary and str(e0.get("id", "")) == "human":
			has_census = true
			break
	if has_census:
		for h0 in get_tree().get_nodes_in_group("earth_human"):
			h0.queue_free()
	for e in entries:
		if str(e.get("id", "")) == "human":
			var hm := EarthHuman.new()
			hm.saved = e.get("data", {})
			var hp4 = e.get("pos", [0, 0, 0])
			var hpos := Vector3(float(hp4[0]), float(hp4[1]), float(hp4[2]))
			hm.setup(Universe.nearest(hpos))
			main.add_child(hm)
			var hup := (hpos - Universe.nearest(hpos).center).normalized()
			hm.global_transform = Transform3D(main._basis_from_up(hup), hpos)
			made.append(hm)
			continue
		var n := PlacedObjects.make(str(e.get("id", "")))
		made.append(n)
		if n == null:
			_unrestored.append(e)   # unknown/broken id: keep its data verbatim
			continue
		if n is ItemDrop:
			n.setup(str(e.get("drop_id", "coal")), int(e.get("n", 1)))
		if n is House:
			n.kind = str(e.get("kind", "small"))
			n.slot = int(e.get("hslot", -1))
			n.human_home = bool(e.get("hh", false))
			n.owner_uid = int(e.get("howner", 0))
			n.owner_name = str(e.get("howner_n", ""))
			n.roommate_name = str(e.get("hroom_n", ""))
			var ho = e.get("hoff", [0, 0, 0])
			n.room_offset = Vector3(float(ho[0]), float(ho[1]), float(ho[2]))
			for lv in e.get("hlinks", []):
				n.links.append(int(lv))
		if n is Furniture:
			n.kind = str(e.get("fkind", "bench"))
		if n is Factory.BenchLab:
			var bt = e.get("bottles", {})
			if bt is Dictionary:
				for k in bt.keys():
					n.bottles[str(k)] = int(bt[k])
		if n is ArcadeMachine:
			var ad = e.get("arcade", {})
			if ad is Dictionary:
				n.load_data(ad)
		if n is Factory.AlloyFurnace or n is Factory.Processor:
			n.recipe = str(e.get("recipe", n.recipe))
			var chg = e.get("charge", {})
			if chg is Dictionary:
				for k in chg.keys():
					n.store[str(k)] = int(chg[k])
		if n is ModSynth:
			n.set_meta("synth_data", e.get("synth", {}))
		if n is RadioTower:
			n.freq = float(e.get("rfreq", 98.0))
			var ra = e.get("raim", [0, 1, 0])
			n.aim_dir = Vector3(float(ra[0]), float(ra[1]), float(ra[2])).normalized()
			var rtn := str(e.get("rtrack", ""))
			if rtn == "@noodle":
				var nw = get_tree().get_first_node_in_group("noodle_watcher")
				if nw != null and nw is Node3D:
					n.track_node = nw
			elif rtn != "":
				n.track_body = Universe.body_named(rtn)
		if n is Waypoint:
			n.col_i = int(e.get("wcol", 0))
			n.enabled = bool(e.get("won", true))
		main.add_child(n)
		n.set_meta("placed_id", e["id"])
		n.set_meta("owner", str(e.get("owner", "")))
		var p = e.get("pos", [0, 0, 0])
		var u = e.get("up", [0, 1, 0])
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var up := Vector3(float(u[0]), float(u[1]), float(u[2])).normalized()
		if n is Rocket:
			var z := -up
			var x := up.cross(Vector3(0, 1, 0))
			if x.length() < 0.01:
				x = up.cross(Vector3(1, 0, 0))
			x = x.normalized()
			n.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z).orthonormalized(), pos)
			n.hyperdrive = bool(e.get("hyper", false))
		else:
			n.global_transform = Transform3D(main._basis_from_up(up), pos)
			# the saved facing, replayed: flatten it against this spot's
			# up and rebuild the basis around it
			var gf = e.get("fwd", null)
			if gf is Array and (gf as Array).size() == 3 \
					and not (n is House) and not (n is Furniture):
				var gz := Vector3(float(gf[0]), float(gf[1]), float(gf[2]))
				gz = gz - up * gz.dot(up)
				if gz.length() > 0.01:
					gz = gz.normalized()
					n.global_transform = Transform3D(
						Basis(up.cross(gz).normalized(), up, gz).orthonormalized(), pos)
			if n is Furniture:
				n.rotate_object_local(Vector3.UP, float(e.get("fyaw", 0.0)))
			if n is House:
				var hf = e.get("hfwd", null)
				var fz := Vector3.ZERO
				if hf is Array and hf.size() == 3:
					fz = Vector3(float(hf[0]), float(hf[1]), float(hf[2]))
					fz = (fz - up * fz.dot(up)).normalized()
				if fz.length() > 0.5:
					n.global_transform = Transform3D(
						Basis(up.cross(fz).normalized(), up, fz).orthonormalized(), pos)
				else:
					n.rotate_object_local(Vector3.UP, float(e.get("hyaw", 0.0)))
		if n is Machine:
			n.buf = float(e.get("buf", 0.0))
			var si = e.get("slot_in", null)
			if si is Dictionary:
				n.in_slot = {"id": str(si.get("id", "")), "n": int(si.get("n", 0))}
			var so = e.get("slot_out", null)
			if so is Dictionary:
				n.out_slot = {"id": str(so.get("id", "")), "n": int(so.get("n", 0))}
			if "script_src" in n and e.has("script"):
				n.script_src = str(e["script"])
			if bool(e.get("coil", false)):
				n.add_coil()
			if e.has("tname") and "tname" in n:
				n.tname = str(e["tname"])
			if e.has("sw_on") and "on" in n:
				n.on = bool(e["sw_on"])
				if n.has_method("_apply_visual"):
					n._apply_visual()
				if n.has_method("_refresh_state_lbl"):
					n._refresh_state_lbl()
		if n is Chest and e.has("storage"):
			n.storage = Save.parse_slots(e["storage"], 20)
	# second pass: rebuild the wire graph (visual arrows included)
	for i in entries.size():
		var n2 = made[i]
		if n2 == null or not n2 is Machine:
			continue
		for wi in entries[i].get("wires", []):
			var widx: int = int(wi[0]) if wi is Array else int(wi)
			var wport: int = int(wi[1]) if wi is Array and wi.size() > 1 else 0
			var dst = made[widx] if widx < made.size() else null
			if dst != null and wport == -1 and dst is Machine and dst.coil_node != null:
				n2.connect_wire(dst.coil_node, "power", 0)
			elif dst != null:
				n2.connect_wire(dst, "power", wport)
		for fi in entries[i].get("funnels", []):
			var fidx: int = int(fi[0]) if fi is Array else int(fi)
			var fport: int = int(fi[1]) if fi is Array and fi.size() > 1 else 0
			var dst2 = made[fidx] if fidx < made.size() else null
			if dst2 != null:
				n2.connect_wire(dst2, "item", fport)
	_world_load_ok = true   # reached the end: this session may save the world

	# third pass: saved house links get their doorways and hallways
	# re-cut -- the data always survived rejoins, the holes didn't
	var relinked := {}
	for n5 in made:
		if not (n5 is House):
			continue
		for lv2 in n5.links:
			var partner: House = null
			for n6 in made:
				if n6 is House and n6.slot == int(lv2):
					partner = n6
					break
			if partner == null:
				continue
			var pk := "%d_%d" % [mini(n5.slot, partner.slot), maxi(n5.slot, partner.slot)]
			if relinked.has(pk):
				continue
			relinked[pk] = true
			n5.call_deferred("relink", partner)

func stash_animal(a: Animal) -> void:
	_caged.append(a)

func unstash_animal() -> Animal:
	while not _caged.is_empty():
		var a = _caged.pop_back()
		if is_instance_valid(a):
			return a
	return null

# ------------------------------------------------------------ the temple

## Autosave, every five seconds.
func tick(delta: float) -> void:
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = 5.0
		save_now()

## The one way a running world reaches the disk: autosave, quitting to
## the title and closing the window all come through here.
func save_now() -> void:
	var pet = get_tree().get_first_node_in_group("pet")
	if pet != null and is_instance_valid(pet):
		Save.set_pet(true, pet.genome, pet.staying)
	else:
		Save.set_pet(false)
	if _world_load_ok:
		Save.set_world(collect_world())
	# the FLOWN ship, not whichever parked hull joined the group first
	var ship := main._piloted_rocket() if Game.mode == Game.Mode.IN_ROCKET else null
	if ship != null:
		Save.set_player_pos(ship.global_position, true, ship.hyperdrive, ship.mk2,
			ship.vel, ship.hyper_charge, ship.nuclear, ship.edge_won)
	else:
		Save.set_player_pos(main._active_pos(), Game.mode == Game.Mode.IN_ROCKET)
	Save.save_progress()
