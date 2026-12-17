class_name PlayerWeapons
extends Part
## Punching, shooting and what buffs it.

var player: Player

func _fire() -> void:
	# left-click with a wiring tool: CUT the cable you're aiming at,
	# otherwise cancel the current selection
	if Inventory.slot_id(Inventory.selected) in ["wiretool", "funneltool"]:
		# hop THROUGH whatever is in the way (pads, props) hunting a cable
		var space2 := player.get_world_3d().direct_space_state
		var from2 := player._camera.global_position
		var excl: Array = [player.get_rid()]
		for hop in 5:
			var q2 := PhysicsRayQueryParameters3D.create(from2, from2 - player._camera.global_transform.basis.z * 10.0)
			q2.exclude = excl
			var hit2 := space2.intersect_ray(q2)
			if not hit2:
				break
			if hit2.collider is Machine.CableBody:
				var cb: Machine.CableBody = hit2.collider
				if is_instance_valid(cb.owner_m) and cb.owner_m.disconnect_wire(cb.dst_m, cb.kind_s):
					Inventory.give("wire", 1)
					Sfx.play("explode", -18.0)
					return
			excl.append(hit2.collider.get_rid())
		player.wiring._cancel_wire()
		return
	if Inventory.slot_id(Inventory.selected) == "orbitwand":
		var sw := player.get_world_3d().direct_space_state
		var fw := player._camera.global_position
		var qw := PhysicsRayQueryParameters3D.create(fw, fw - player._camera.global_transform.basis.z * 140.0)
		qw.exclude = [player.get_rid()]
		var hw := sw.intersect_ray(qw)
		if hw:
			var tn: Node = hw.collider
			while tn:
				if tn is Enemy or tn is Animal:
					player._launch_orbit(tn)
					return
				tn = tn.get_parent()
		Sfx.play("denied")
		return
	var w := Inventory.current_weapon()
	if str(w.get("id", Inventory.slot_id(Inventory.selected))) == "cheeselauncher" \
			or Inventory.slot_id(Inventory.selected) == "cheeselauncher":
		var sp9 := player.get_world_3d().direct_space_state
		var q9 := PhysicsRayQueryParameters3D.create(player._camera.global_position,
			player._camera.global_position - player._camera.global_transform.basis.z * 150.0)
		q9.exclude = [player.get_rid()]
		var h9 := sp9.intersect_ray(q9)
		if h9:
			var tgt: Node = h9.collider
			while tgt != null and not (tgt is Enemy or tgt is Stalker \
					or tgt is BigStalker):
				tgt = tgt.get_parent()
			if tgt != null:
				# CHEESED. no corpse, no coins -- just cheese.
				var n9 := 2 + randi() % 3
				for k9 in n9:
					var d9 := ItemDrop.new()
					d9.setup("cheese", 1)
					player.get_parent().add_child(d9)
					d9.global_position = (tgt as Node3D).global_position \
						+ Vector3(randf_range(-1, 1), randf_range(0, 1.5),
						randf_range(-1, 1))
				Destructible.spawn_debris(player.get_parent(),
					(tgt as Node3D).global_position,
					Vector3(2, 2, 2), Color("#ffd94d"), Vector3.UP)
				Sfx.play("eat", -8.0)
				tgt.queue_free()
		Sfx.play("shoot", -16.0)
		return
	var from := player._camera.global_position
	var dir := -player._camera.global_transform.basis.z
	var to := from + dir * float(w["range"])
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	var end := to
	if hit:
		end = hit.position
		var c = hit.collider
		# the knife HARVESTS flora instead of smashing it
		if Inventory.slot_id(Inventory.selected) == "knife" and c.has_method("harvest"):
			c.harvest()
		elif c.has_meta("net_peer"):
			Net.hit_player(int(c.get_meta("net_peer")), float(w["dmg"]))
		elif c.has_method("take_damage"):
			c.take_damage(float(w["dmg"]), dir)
		elif c.has_method("destroy"):
			c.destroy(dir)
	_tracer(from - player._camera.global_transform.basis.y * 0.25, end, w["color"])
	Sfx.play("shoot", -14.0)
	player._shake = 0.12
	player._punch = 1.0
	if player._body and player._body.visible:
		player._body.punch()   # third-person jab too
	Net.punch()   # and everyone else sees the swing

func _tracer(a: Vector3, b: Vector3, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 6.0
	mat.albedo_color = color
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	mi.mesh = im
	player.get_parent().add_child(mi)
	# method callable on mi: auto-disconnects if the scene frees it first
	get_tree().create_timer(0.05).timeout.connect(mi.queue_free)

## every leg/thruster buff in one place -- walking AND jetpack
func _buff_mult() -> float:
	var m := 1.0
	if Game.playtime < Game.suit_boost_until:
		m *= 1.35
	if Game.playtime < Game.sugar_rush_until:
		m *= 1.25
	return m
