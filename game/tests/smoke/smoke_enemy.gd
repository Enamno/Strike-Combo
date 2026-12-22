## Prueba de humo del enemigo: persigue y ataca, bloquea cuando el jugador ataca,
## se aleja a recuperarse sin stamina, y muere y reaparece.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_enemy.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Dummies").free()   # solo jugador y enemigo
	# Atributos del jugador en 0: la prueba no depende de los valores que se ajusten en el editor
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	var enemy: Enemy = arena.get_node("Enemies/Bandit")
	enemy.equipment.unequip_armor()
	enemy.block_chance = 0.0
	enemy.dodge_chance = 0.0

	# --- Persigue y ataca ---
	player.global_position = enemy.global_position + Vector3(0, 0, 5)
	var health := player.stats.health.current
	await _wait_until(func() -> bool: return enemy.is_in_state(&"Attack"), 300)
	_check(enemy.is_in_state(&"Attack"), "debe acercarse y atacar")
	await _wait_until(func() -> bool: return player.stats.health.current < health, 120)
	_check(player.stats.health.current < health, "su ataque debe dañar al jugador")

	# --- Reacciona bloqueando cuando el jugador ataca ---
	await _wait_until(func() -> bool: return enemy.is_in_state(&"Chase"), 400)   # combo de 3 golpes: hasta 5 s
	player.stats.health.refill()
	player.stats.stamina.refill()
	enemy.stats.stamina.refill()
	enemy.block_chance = 1.0
	enemy.start_attack_cooldown()
	enemy._attack_cooldown_left = 10.0   # que no ataque durante esta parte
	player.stats.poise.refill()
	await _wait_until(func() -> bool: return player.is_in_state(&"Move"), 180)   # que salga del aturdimiento
	player.global_position = enemy.global_position + enemy.get_facing_direction() * 1.5
	await _wait(5)
	_press("attack_light")
	await _wait_until(func() -> bool: return enemy.is_in_state(&"Block"), 60)
	_check(enemy.is_in_state(&"Block"), "debe bloquear al ver atacar al jugador")
	enemy.block_chance = 0.0

	# --- Sin stamina se aleja a recuperarse ---
	await _wait(90)
	enemy.stats.stamina.reduce(1000.0)
	await _wait_until(func() -> bool: return enemy.is_in_state(&"Recover"), 120)
	_check(enemy.is_in_state(&"Recover"), "agotado debe alejarse a recuperarse")

	# --- Destello al recibir un golpe ---
	enemy.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 1.0), player)
	_check(enemy.body._material.emission_energy_multiplier > 0.0, "el cuerpo brilla al recibir un golpe")
	await _wait(20)
	_check(is_zero_approx(enemy.body._material.emission_energy_multiplier), "el destello se apaga")

	# --- Muere y reaparece ---
	enemy.stats.health.reduce(1000.0)
	await _wait(2)
	_check(enemy.is_in_state(&"Dead"), "con vida 0 debe morir")
	var weapon := player.equipment.get_instance(EquipmentSlot.Slot.MAIN_HAND)
	_check(weapon != null and weapon.experience > 0.0, "el arma que participó debe ganar experiencia")
	_check(is_equal_approx(player.progression.experience, enemy.experience_reward()),
			"el personaje recibe la experiencia completa, aparte del arma (%.1f)" % player.progression.experience)
	_check(enemy.hurtbox.invulnerable, "muerto no recibe golpes")
	await _wait_until(func() -> bool: return not enemy.is_in_state(&"Dead"), int(enemy.respawn_delay * 60) + 60)
	_check(not enemy.is_dead() and enemy.stats.health.current == enemy.stats.health.maximum, "debe reaparecer con la vida llena")

	if _errors.is_empty():
		print("SMOKE OK: enemigo funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _wait_until(condition: Callable, max_frames: int) -> void:
	for i in max_frames:
		if condition.call():
			return
		await physics_frame


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
