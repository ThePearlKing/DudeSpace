class_name Hazards
extends WorldPart
## Suns, gas giants, black holes and lava.

var main: Main

var _arc_t: float = 3.0    # next Sanus lava arc
var _burn_t: float = 0.0

## Sanus lava arc: a burst of molten blobs near the player. Fx cleans
## itself up; standing near the strike hurts A LOT.
class _ArcFx extends Node3D:
	var life := 1.2
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()

## Fire erupts from a random surface point near the player: a fast,
## unpredictable particle jet arcing back down under gravity.
func _spawn_lava_arc(b, player_pos: Vector3) -> void:
	var up: Vector3 = (player_pos - b.center).normalized()
	var tang := up.cross(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)))
	if tang.length() < 0.01:
		tang = up.cross(Vector3.RIGHT)
	tang = tang.normalized()
	# anywhere around you, not at you -- unpredictable like the worms
	var strike: Vector3 = b.center + (up + tang * randf_range(0.0, 0.5)).normalized() * b.radius
	var fx := _ArcFx.new()
	fx.life = 2.4
	main.add_child(fx)
	fx.global_position = strike
	var parts := GPUParticles3D.new()
	parts.amount = 140
	parts.one_shot = true
	parts.explosiveness = 0.9
	parts.lifetime = 1.4
	var pm2 := ParticleProcessMaterial.new()
	pm2.direction = Vector3(randf_range(-0.5, 0.5), 1.0, randf_range(-0.5, 0.5))
	pm2.spread = 22.0
	pm2.initial_velocity_min = 26.0
	pm2.initial_velocity_max = 58.0
	pm2.gravity = -up * 24.0   # arcs bend back to the ground
	pm2.scale_min = 0.12
	pm2.scale_max = 0.4
	pm2.color = Color("#ff5a1a")
	parts.process_material = pm2
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.5
	pmesh.height = 1.0
	pmesh.radial_segments = 6
	pmesh.rings = 3
	pmesh.material = Destructible.make_material(Color("#ff7a2a"), 4.0)
	parts.draw_pass_1 = pmesh
	fx.add_child(parts)
	parts.emitting = true
	Sfx.play("explode", -14.0)
	var p = get_tree().get_first_node_in_group("player")
	if p and p.global_position.distance_to(strike) < 8.0:
		Game.hurt(35.0)   # the flying molten rock is its own announcement

# ------------------------------------------- Sol system surface features

## Black holes, suns, gas giants, lava.
func tick(delta: float, pos: Vector3) -> void:
	# --- TIN 618 time dilation. No death screen: you just... slow. Forever. ---
	var bh := Universe.body_named("TIN 618")
	if bh:
		var d := pos.distance_to(bh.center)
		var horizon := bh.radius
		# dilation hugs the event horizon -- not a system-wide field
		var influence := horizon * 2.2
		if d < influence:
			var t := clampf((d - horizon) / (influence - horizon), 0.0, 1.0)
			Game.dilation = maxf(0.005, pow(t, 1.8))
			if d < horizon * 1.3:
				Game.trapped = true   # silently. it's like that when you come back.
		else:
			Game.dilation = 1.0
	Engine.time_scale = Game.dilation * Game.timewarp

	# --- suns burn. You do not walk on a star. You do not park in one. ---
	if not Game.dead:
		for b in Universe.bodies:
			if b.kind != "sun":
				continue
			var sd: float = pos.distance_to(b.center)
			if sd < b.radius * 1.05:
				# TOUCHED the star: absorbed. instantly.
				if main._hud:
					main._hud.sun_fire()
					main._hud.flash("ABSORBED BY %s" % str(b.name).to_upper())
				Game.hurt(100000.0, true, str(b.name))   # star deaths vaporize your items
			elif sd < b.radius * 1.6:
				Game.hurt(50.0 * delta, true)
				if _burn_t <= 0.0:
					_burn_t = 2.0
					if main._hud:
						main._hud.flash("BURNING")
	# --- gas giants: clouds all the way down. no message needed --
	# the sky ate you, you were there. Rockets don't survive it either.
	for b in Universe.bodies:
		if b.kind != "gas":
			continue
		var gd: float = pos.distance_to(b.center)
		if not Game.dead:
			if gd < b.radius * 0.75:
				Game.hurt(100000.0, true, str(b.name) + "'s clouds")
			elif gd < b.radius:
				Game.hurt(22.0 * delta, false, str(b.name) + "'s clouds")
		for r in get_tree().get_nodes_in_group("rocket"):
			if r is Rocket and is_instance_valid(r) and not r.piloted \
					and r.global_position.distance_to(b.center) < b.radius * 0.75:
				Destructible.spawn_debris(main, r.global_position,
					Vector3(1.6, 3.0, 1.6), Color("#d8d8e0"), Vector3.UP)
				Net.broadcast_remove(r.global_position)
				r.queue_free()
	# --- Sanus spits lava at visitors. The loot is priced accordingly. ---
	if not Game.dead:
		var sb = Universe.body_named("Sanus")
		if sb and pos.distance_to(sb.center) < sb.radius + 90.0:
			_arc_t -= delta
			if _arc_t <= 0.0:
				_arc_t = randf_range(0.4, 1.4)   # constant, erratic, everywhere
				_spawn_lava_arc(sb, pos)
	_burn_t = maxf(0.0, _burn_t - delta)
