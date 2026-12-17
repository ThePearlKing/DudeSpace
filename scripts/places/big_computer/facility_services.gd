class_name FacilityServices
extends Part
## Room service terminals and the map kiosk.

var site: MainframeComplex

var _map_rooms: Array = []     # [name, world pos] in cycle order
var _map_ui: CanvasLayer = null
var _svc_cd: Dictionary = {}
var _svcs: Array = []
var _print_n := 0
var _bounty_res := ""
var _bounty_n := 0
var _bounty_pay := 0
var _bounty_i := -1

const _BOUNTIES: Array = [["uranium", 10, 1350], ["sulfur", 20, 700],
	["irid", 8, 700], ["ultima", 3, 1000], ["prism", 4, 800],
	["meat", 25, 400]]

func _map_take() -> void:
	if Inventory.res_count("dudemap") > 0:
		site._hud_flash("you already carry the map")
		Sfx.play("denied", -16.0)
		return
	Inventory.add_res("dudemap", 1)
	Sfx.play("coin", -8.0)
	site._hud_flash("FACILITY MAP -- use it to plot a course; it dies outside")

## called from the player when USING the held map: cycle rooms, draw
## a holographic path arcing through the facility toward the pick
func map_use() -> void:
	if _map_rooms.is_empty():
		_map_rooms = [
			["ATRIUM", site._C + site._u0 * (site._rF + 1.0)],
			["CONTROL DECK", site._C + site.kit._pdir(site._a0 + site._step * 7.0) * (site._rF + 1.0)],
			["LAB COMPLEX", site._C + site.kit._sdir(site._a0 + site._step * 3.0, -12.0 / site._rF) * (site._rF + 1.0)],
			["GRAND AQUARIUM", site._C + site.kit._aup9(1, 1.92) * (site._rF + 1.0)],
			["MAP ROOM", site._C + site.kit._sdir(site._a0 + site._step * 9.0, 12.0 / site._rF) * (site._rF + 1.0)],
			["SERVER HALL", site._C + site.kit._pdir(site._a0 + site._step * 7.0) * (site._r2 + 1.0)],
			["REACTOR CORE", site._C + site.kit._pdir(1.3708) * (site._rF - 8.0)],
			["COMMUNICATIONS", site._C + site.kit._sdir(1.3708, 22.05 / site._rF) * (site._rF + 1.0)],
			["DUDE A.I.", site._C + site.kit._pdir(2.685) * (site._rF + 1.0)],
			["PLANET CONTROL", site._C - site._u0 * (site._rF + 1.0)],
			["SERVER HALL 2", site._C + site.kit._pdir(3.775) * (site._rF + 1.0)],
			["ASSEMBLY", site._C + site.kit._pdir(-0.722) * (site._rF + 1.0)],
			["GENERATOR", site._C + site.kit._pdir(-0.978) * (site._rF + 1.0)],
			["BUNKS", site._C + site.kit._pdx(-0.3) * (site._rF + 1.0)],
			["KITCHEN", site._C + site.kit._aup9(1, 4.0) * (site._rF + 1.0)],
			["MEDBAY", site._C + site.kit._aup9(1, 0.75) * (site._rF + 1.0)],
		]
	if _map_ui != null:
		_map_close()
		return
	_map_ui = CanvasLayer.new()
	_map_ui.layer = 44
	site.add_child(_map_ui)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_ui.add_child(dim)
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	_map_ui.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)
	var ttl := Label.new()
	ttl.text = "FACILITY MAP — pick a destination"
	ttl.add_theme_font_size_override("font_size", 20)
	vb.add_child(ttl)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)
	for ri9 in _map_rooms.size():
		var btn := Button.new()
		btn.text = str((_map_rooms[ri9] as Array)[0])
		btn.custom_minimum_size = Vector2(240, 40)
		var idx9 := ri9
		btn.pressed.connect(func() -> void:
			_map_route(idx9)
			_map_close())
		grid.add_child(btn)
	var cls := Button.new()
	cls.text = "close"
	cls.pressed.connect(_map_close)
	vb.add_child(cls)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _map_close() -> void:
	if _map_ui != null and is_instance_valid(_map_ui):
		_map_ui.queue_free()
	_map_ui = null
	if not Game.dead:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## the route: a BEAM OF GREEN ARROWS from where YOU stand, running at
## corridor height the whole way (no cutting through walls), then a
## radial arrow chain down/up to the destination's level
func _map_route(sel: int) -> void:
	var pick: Array = _map_rooms[sel]
	site._hud_flash("MAP: -> %s" % str(pick[0]))
	Sfx.play("click", -12.0)
	for m in site._map_holo:
		if is_instance_valid(m):
			(m as Node).queue_free()
	site._map_holo.clear()
	site._map_holo_t = 24.0
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var d1 := ((pl.global_position as Vector3) - site._C).normalized()
	var d2 := ((pick[1] as Vector3) - site._C).normalized()
	var r2c := ((pick[1] as Vector3) - site._C).length()
	var rcorr := site._rF + 1.6
	var ang := d1.angle_to(d2)
	var nx := d1.cross(d2)
	if nx.length() < 0.01:
		nx = d1.cross(site._e2)
	nx = nx.normalized()
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(0.35, 1.0, 0.55, 0.7)
	hmat.emission_enabled = true
	hmat.emission = Color(0.35, 1.0, 0.55)
	hmat.emission_energy_multiplier = 1.4
	var amesh := CylinderMesh.new()
	amesh.top_radius = 0.0
	amesh.bottom_radius = 0.17
	amesh.height = 0.5
	amesh.radial_segments = 6
	var n := maxi(3, int(ang * rcorr / 2.2))
	for i in n + 1:
		var t := float(i) / float(n)
		var dd := d1.rotated(nx, ang * t)
		var dnext := d1.rotated(nx, ang * minf(1.0, t + 1.0 / float(n)))
		var tangent := ((dnext - dd).normalized()
			if i < n else (dnext - d1.rotated(nx, ang * (t - 1.0 / float(n)))).normalized())
		var mk := MeshInstance3D.new()
		mk.mesh = amesh
		mk.material_override = hmat
		site.add_child(mk)
		mk.global_transform = Transform3D(site.kit._bup(tangent), site._C + dd * rcorr)
		site._map_holo.append(mk)
	# the radial tail: arrows pointing at the destination's level
	var steps9 := maxi(1, int(absf(r2c - rcorr) / 2.0))
	var rdir9 := 1.0 if r2c > rcorr else -1.0
	for k9 in steps9:
		var rr9 := rcorr + (absf(r2c - rcorr) * float(k9 + 1)
			/ float(steps9)) * rdir9
		var mk2 := MeshInstance3D.new()
		mk2.mesh = amesh
		mk2.material_override = hmat
		site.add_child(mk2)
		mk2.global_transform = Transform3D(site.kit._bup(d2 * rdir9), site._C + d2 * rr9)
		site._map_holo.append(mk2)

## ==================== STASHES: the complex PAYS now ====================
## One-time loot caches and per-session harvests scattered through the
## rooms -- reasons to actually walk the whole facility mid-late game.

class RoomService extends StaticBody3D:
	var host = null
	var kind: String = ""
	var lbl: Label3D = null
	func use() -> void:
		if host != null:
			host.services._service(kind)

## drop every service pedestal onto the surface it actually stands on --
## laid out by arithmetic, verified by raycast
func _snap_services() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sp9 := site.get_world_3d().direct_space_state
	for sv in _svcs:
		if not is_instance_valid(sv):
			continue
		var up9: Vector3 = ((sv as Node3D).global_position - site._C).normalized()
		var q9 := PhysicsRayQueryParameters3D.create(
			(sv as Node3D).global_position + up9 * 2.2,
			(sv as Node3D).global_position - up9 * 9.0)
		q9.exclude = [(sv as RoomService).get_rid()]
		var hit9 := sp9.intersect_ray(q9)
		if hit9.size() > 0:
			var dely: Vector3 = (hit9["position"] as Vector3) \
				- (sv as Node3D).global_position
			(sv as Node3D).global_position = hit9["position"] as Vector3
			if (sv as RoomService).lbl != null:
				(sv as RoomService).lbl.global_position += dely

func _service(kind: String) -> void:
	var now := Game.playtime
	if kind == "feed":
		# the MAINTENANCE act: coal +90, uranium +300
		if Inventory.res_count("uranium") > 0:
			Inventory.remove_res("uranium", 1)
			Game.facility_power = minf(Game.FACILITY_MAX,
				Game.facility_power + 300.0)
		elif Inventory.res_count("coal") > 0:
			Inventory.remove_res("coal", 1)
			Game.facility_power = minf(Game.FACILITY_MAX,
				Game.facility_power + 90.0)
		else:
			site._hud_flash("the reactor eats coal or uranium. bring some")
			Sfx.play("denied", -14.0)
			return
		Sfx.play("smelt" if Inventory.res_count("coal") >= 0 else "place", -8.0)
		site._hud_flash("reactor fed: %d / %d power" % [int(Game.facility_power),
			int(Game.FACILITY_MAX)])
		return
	if not site._powered:
		site._hud_flash("the facility is DARK. feed the reactor first")
		Sfx.play("denied", -14.0)
		return
	match kind:
		"heal":
			if site._faults.get("medbay", false):
				site._hud_flash("MEDBAY FAULT -- repair box under the medbay hull")
				Sfx.play("denied", -14.0)
				return
			if now < float(_svc_cd.get("heal", 0.0)):
				site._hud_flash("medbay recharging (%.0fs)" %
					(float(_svc_cd["heal"]) - now))
				Sfx.play("denied", -16.0)
				return
			if not site.power._draw_power(30.0):
				return
			_svc_cd["heal"] = now + 60.0
			Game.heal(999.0)
			Sfx.play("learn", -8.0)
			site._hud_flash("medbay: fully healed")
		"fuel":
			if site._faults.get("fueltap", false):
				site._hud_flash("FUEL TAP FAULT -- repair box over the reactor roof")
				Sfx.play("denied", -14.0)
				return
			if now < float(_svc_cd.get("fuel", 0.0)):
				site._hud_flash("fuel tap recharging (%.0fs)" %
					(float(_svc_cd["fuel"]) - now))
				Sfx.play("denied", -16.0)
				return
			if not site.power._draw_power(25.0):
				return
			_svc_cd["fuel"] = now + 120.0
			Inventory.fuel = Inventory.fuel_max
			Inventory.jet_fuel = Inventory.jet_max
			Inventory.changed.emit()
			Sfx.play("place", -8.0)
			site._hud_flash("reactor tap: rocket + jet tanks FULL")
		"noodle":
			if Inventory.res_count("plantfiber") < 2:
				site._hud_flash("the pot wants 2 plant fiber per noodle")
				Sfx.play("denied", -16.0)
				return
			if not site.power._draw_power(10.0):
				return
			Inventory.remove_res("plantfiber", 2)
			Inventory.add_res("noodle", 1)
			Sfx.play("eat", -8.0)
			site._hud_flash("the pot produces an appeasement noodle")
		"charts":
			if Game.charts_unlocked:
				site._hud_flash("the charts are already yours")
				Sfx.play("denied", -18.0)
				return
			if not site.power._draw_power(50.0):
				return
			Game.charts_unlocked = true
			Sfx.play("learn", -6.0)
			site._hud_flash("STAR CHARTS: worlds that appear on no map... now appear on yours")
		"print":
			if now < float(_svc_cd.get("print", 0.0)):
				site._hud_flash("fabricator cycling (%.0fs)" %
					(float(_svc_cd["print"]) - now))
				Sfx.play("denied", -18.0)
				return
			if not site.power._draw_power(60.0):
				return
			_svc_cd["print"] = now + 240.0
			_print_n += 1
			var pool: Array = [["wire", 5], ["coal", 4], ["irid", 1],
				["wire", 6], ["uranium", 1], ["coal", 5]]
			var pick: Array = pool[_print_n % pool.size()]
			Inventory.add_res(str(pick[0]), int(pick[1]))
			Sfx.play("smelt", -8.0)
			site._hud_flash("FABRICATOR: printed %d %s (-60 power)"
				% [int(pick[1]), str(pick[0])])
		"boost":
			if Game.playtime < Game.suit_boost_until:
				site._hud_flash("suit already overclocked (%.0fs left)"
					% (Game.suit_boost_until - Game.playtime))
				Sfx.play("denied", -18.0)
				return
			if not site.power._draw_power(40.0):
				return
			Game.suit_boost_until = Game.playtime + 300.0
			Sfx.play("learn", -8.0)
			site._hud_flash("SUIT OVERCLOCKED: fast legs for five minutes (-40 power)")
		"bounty":
			if _bounty_res == "":
				if now < float(_svc_cd.get("bounty", 0.0)):
					site._hud_flash("the A.I. is drafting the next contract (%.0fs)"
						% (float(_svc_cd["bounty"]) - now))
					Sfx.play("denied", -18.0)
					return
				_bounty_i = (_bounty_i + 1) % _BOUNTIES.size()
				var b9: Array = _BOUNTIES[_bounty_i]
				_bounty_res = str(b9[0])
				_bounty_n = int(b9[1])
				_bounty_pay = int(b9[2])
				Sfx.play("click", -8.0)
				site._hud_flash("A.I. CONTRACT: bring %d %s -> %d coins"
					% [_bounty_n, _bounty_res, _bounty_pay])
				return
			if Inventory.res_count(_bounty_res) < _bounty_n:
				site._hud_flash("contract wants %d %s -- you carry %d"
					% [_bounty_n, _bounty_res,
					Inventory.res_count(_bounty_res)])
				Sfx.play("denied", -18.0)
				return
			if not site.power._draw_power(80.0):
				return
			Inventory.remove_res(_bounty_res, _bounty_n)
			Inventory.add_coins(_bounty_pay)
			Sfx.play("coin", -8.0)
			site._hud_flash("CONTRACT PAID: %d coins. next one in three minutes"
				% _bounty_pay)
			_bounty_res = ""
			_svc_cd["bounty"] = now + 180.0
		"sync":
			if Game.ai_blessed:
				site._hud_flash("already synced. the A.I. remembers you")
				Sfx.play("denied", -18.0)
				return
			if not site.power._draw_power(150.0):
				return
			Game.ai_blessed = true
			Sfx.play("learn", -6.0)
			site._hud_flash("SYNCED: the A.I. routes 10% extra to every sale. forever")

## a service pedestal: colored button + label, F to use
func _svc_node(xf: Transform3D, off: Vector3, kind: String, label: String,
		col: Color) -> void:
	var sv := RoomService.new()
	sv.host = site
	sv.kind = kind
	var ped := MeshInstance3D.new()
	var pdm := CylinderMesh.new()
	pdm.top_radius = 0.42
	pdm.bottom_radius = 0.52
	pdm.height = 1.0
	ped.mesh = pdm
	ped.material_override = Surfaces.metal(Color("#12161c"))
	sv.add_child(ped)
	ped.position = Vector3(0, 0.5, 0)
	var orb := MeshInstance3D.new()
	var om9 := SphereMesh.new()
	om9.radius = 0.26
	om9.height = 0.52
	orb.mesh = om9
	orb.material_override = site.kit._femissive(col, 2.0)
	sv.add_child(orb)
	orb.position = Vector3(0, 1.25, 0)
	var cs := CollisionShape3D.new()
	cs.shape = Surfaces.box_shape(Vector3(1.1, 2.2, 1.1))
	cs.position = Vector3(0, 1.1, 0)
	sv.add_child(cs)
	site.add_child(sv)
	sv.global_transform = xf
	sv.translate_object_local(off)
	var lb := Label3D.new()
	lb.text = label + " [F]"
	lb.font_size = 22
	lb.pixel_size = 0.006
	lb.modulate = col
	lb.outline_size = 8
	lb.outline_modulate = Color(0, 0, 0, 0.9)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	site.add_child(lb)
	lb.global_transform = xf
	lb.translate_object_local(off + Vector3(0, 2.0, 0))
	sv.lbl = lb
	_svcs.append(sv)
