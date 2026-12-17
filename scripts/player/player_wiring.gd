class_name PlayerWiring
extends Part
## The wire and funnel tools.

var player: Player

var _wire_src: Machine = null
var _wire_port: int = 1
var _hover_machine: Machine = null

func _cancel_wire() -> void:
	if _wire_src and is_instance_valid(_wire_src):
		_wire_src.set_selected(false)
		Sfx.play("click", -16.0)
	_wire_src = null

## Wiring/Funnel tool: first right-click selects the SOURCE machine
## (its output, glows white), second connects to the TARGET's input.
## Costs 1 Wire. Click the source again to cancel.
## While a multi-port source is selected, the scroll wheel picks the port.
func _port_picking() -> bool:
	if _wire_src == null or not is_instance_valid(_wire_src):
		return false
	var kind := "power" if Inventory.slot_id(Inventory.selected) == "wiretool" else "item"
	return _wire_src.port_count(kind) > 1

func _cycle_port(dir: int) -> void:
	var kind := "power" if Inventory.slot_id(Inventory.selected) == "wiretool" else "item"
	var maxp: int = _wire_src.port_count(kind)
	_wire_port = ((_wire_port - 1 + dir + maxp) % maxp) + 1
	Sfx.play("click", -18.0)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.flash("%s OUTPUT PORT %d" % [_wire_src.title, _wire_port])

func _tool_connect(kind: String) -> void:
	var m := _machine_under_crosshair()
	if m == null:
		Sfx.play("denied")
		return
	# coils: power-INPUT targets only
	if m is Machine.CoilNode and (kind != "power" or _wire_src == null):
		Sfx.play("denied")
		return
	if _wire_src == null or not is_instance_valid(_wire_src):
		_wire_src = m
		_wire_port = 1
		m.set_selected(true)
		Sfx.play("click")
		if m is Machine and m.port_count(kind) > 1:
			var hud2 := get_tree().get_first_node_in_group("hud")
			if hud2:
				hud2.flash("%s: scroll to pick OUTPUT PORT (1-%d)" % [m.title, m.port_count(kind)])
	elif _wire_src == m:
		m.set_selected(false)
		_wire_src = null
		Sfx.play("click", -14.0)
	else:
		# already connected? the tool CUTS it instead (wire refunded)
		if _wire_src.disconnect_wire(m, kind):
			Inventory.give("wire", 1)
			_wire_src.set_selected(false)
			_wire_src = null
			Sfx.play("explode", -18.0)
			return
		if not (Game.creative or Game.free_craft) \
				and Inventory.res_count("wire") < 1:
			Sfx.play("denied")
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.flash("no Wire. craft some (Electric tab).")
			return
		if not (Game.creative or Game.free_craft):
			Inventory.remove_res("wire", 1)
		var srcm = _wire_src
		var dstm = m
		if kind == "power" and srcm is Machine and dstm is Machine \
				and srcm.gen_rate <= 0.0 and dstm.gen_rate > 0.0:
			# sink -> source is backwards and delivers nothing; flip it so
			# the electricity actually arrives
			srcm = m
			dstm = _wire_src
			var hudf = get_tree().get_first_node_in_group("hud")
			if hudf:
				hudf.flash("wire flipped: power flows %s → %s" % [srcm.title, dstm.title])
		srcm.connect_wire(dstm, kind, _wire_port if srcm.port_count(kind) > 1 else 0)
		_wire_src.set_selected(false)
		_wire_src = null
		Sfx.play("learn")

func _machine_under_crosshair() -> Node3D:
	var space := player.get_world_3d().direct_space_state
	var from := player._camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - player._camera.global_transform.basis.z * 9.0)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit:
		var n: Node = hit.collider
		while n:
			if n is Machine or n is Chest or n is Machine.CoilNode:
				return n
			n = n.get_parent()
	return null

## Holding a wiring tool: highlight whatever machine you're aiming at.
func _update_tool_hover() -> void:
	var held := Inventory.slot_id(Inventory.selected)
	var want := held in ["wiretool", "funneltool"]
	# put the tool away -> selection cancels itself
	if not want and _wire_src != null:
		_cancel_wire()
	var m := _machine_under_crosshair() if want else null
	if _hover_machine != m:
		if _hover_machine and is_instance_valid(_hover_machine):
			_hover_machine.set_hover(false)
		_hover_machine = m
		if _hover_machine:
			_hover_machine.set_hover(true)
	# role glow: BLUE = valid outputs (pick a source), GREEN = valid inputs
	var kind := "power" if held == "wiretool" else "item"
	var picking_target := _wire_src != null and is_instance_valid(_wire_src)
	for n in get_tree().get_nodes_in_group("machine"):
		if not (n is Machine or n is Machine.CoilNode):
			continue
		if not want or n == _wire_src:
			n.set_role_glow(0)
			continue
		if player.global_position.distance_to(n.global_position) > 50.0:
			n.set_role_glow(0)
			continue
		if picking_target:
			n.set_role_glow(2 if n.can_role(kind, true) else 0)
		else:
			n.set_role_glow(1 if n.can_role(kind, false) else 0)
