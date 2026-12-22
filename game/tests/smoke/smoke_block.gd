## Prueba de humo del bloqueo: frontal absorbe, por la espalda no, y sin stamina se rompe la guardia.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_block.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()   # sin enemigos: prueba aislada y repetible
	# Atributos del jugador en 0: la prueba no depende de los valores que se ajusten en el editor
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	var front: Node3D = arena.get_node("Dummies/TrainingDummy1")   # frente al jugador (-Z)
	var behind := Node3D.new()
	arena.add_child(behind)
	behind.global_position = player.global_position + Vector3(0, 0, 5)
	await _wait(15)

	var attack := AttackData.new()
	var hit := DamageInfo.create(attack, 15.0)   # cabe en la postura base (20) sin romperla

	# --- Mantener clic derecho = bloquear (con espada + escudo) ---
	Input.action_press("block")
	await _wait(5)
	_check(_state(player) == &"Block", "clic derecho debe bloquear")

	var health := player.stats.health.current
	var stamina := player.stats.stamina.current
	var after_armor := player.stats.mitigate(hit)
	player.hurtbox.receive_hit(hit, front)
	_check(is_equal_approx(health - player.stats.health.current, after_armor * 0.4),
			"el escudo (60 %) solo deja pasar el 40 % a la vida")
	_check(is_equal_approx(stamina - player.stats.stamina.current, after_armor),
			"bloquear cuesta el daño completo tras la armadura en stamina")

	health = player.stats.health.current
	player.hurtbox.receive_hit(hit, behind)
	_check(player.stats.health.current < health, "un golpe por la espalda no se bloquea")
	await _wait(2)
	_check(_state(player) == &"Flinch", "un golpe por la espalda saca del bloqueo (retroceso)")
	await _wait(110)   # termina el retroceso; con el clic derecho mantenido vuelve a bloquear
	_check(_state(player) == &"Block", "tras el retroceso vuelve a bloquear")

	# --- Guardia rota: con poca stamina, un golpe frontal la agota ---
	# (con postura llena, para que no se rompa antes la postura: también paga el daño completo)
	player.stats.poise.refill()
	player.stats.stamina.reduce(player.stats.stamina.current - 5.0)
	player.hurtbox.receive_hit(hit, front)
	_check(_state(player) == &"Stagger", "sin stamina, la guardia se rompe")
	Input.action_release("block")

	# --- Sin armas también se bloquea, pero no absorbe nada (solo la armadura natural) ---
	await _wait(200)
	player.equipment.unequip(EquipmentSlot.Slot.MAIN_HAND)
	player.equipment.unequip(EquipmentSlot.Slot.OFF_HAND)
	player.stats.health.refill()
	player.stats.stamina.refill()
	player.stats.poise.refill()
	Input.action_press("block")
	await _wait(5)
	_check(_state(player) == &"Block", "sin armas también bloquea")
	health = player.stats.health.current
	stamina = player.stats.stamina.current
	after_armor = player.stats.mitigate(hit)
	player.hurtbox.receive_hit(hit, front)
	var taken := health - player.stats.health.current
	_check(is_equal_approx(taken, after_armor), "sin armas no absorbe nada (recibió %s)" % taken)
	_check(is_equal_approx(stamina - player.stats.stamina.current, after_armor), "y paga el daño en stamina")
	Input.action_release("block")

	if _errors.is_empty():
		print("SMOKE OK: bloqueo funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _state(player: Player) -> StringName:
	return player.state_machine.current_state.name


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
