## Prueba de humo de lo que sale de los atributos: evasión con toque de Shift,
## correr manteniendo Shift, velocidad de ataque y regeneración fuera de combate.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_attributes.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()   # sin enemigos: prueba aislada y repetible
	# Atributos del jugador en 0: la prueba no depende de los valores que se ajusten en el editor
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena.get_node("Player"))


func _run(player: Player) -> void:
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	await _wait(15)
	_check(is_equal_approx(player.stats.health.maximum, player.stats.attributes.max_health()), "vida máxima desde Constitución")

	# --- El golpe del arma usa la Fuerza del que la empuña (no atributos en 0) ---
	player.stats.attributes.strength = 40   # daño físico 20
	var hitbox: Hitbox = player.equipment.get_weapon(EquipmentSlot.Slot.MAIN_HAND).hitbox
	var dummy: Node = player.get_parent().get_node("Dummies").get_child(0)
	var dealt := [0.0]
	dummy.hurtbox.hit_received.connect(func(_i, _s, damage: float, _b) -> void: dealt[0] = damage, CONNECT_ONE_SHOT)
	hitbox.activate(AttackData.new())
	hitbox._try_hit(dummy.hurtbox)
	hitbox.deactivate()
	var expected_hit := StatFormulas.mitigate(player.get_attack_cost(), dummy.stats.get_physical_armor())
	_check(dealt[0] >= expected_hit - 0.01, "el arma usa la Fuerza del jugador (daño %s, esperado ≥ %s)" % [dealt[0], expected_hit])
	player.stats.attributes.strength = 0

	# --- Toque de Shift: evasión hacia atrás, cuesta según la distancia ---
	var start := player.global_position
	var stamina := player.stats.stamina.current
	_press("sprint")
	await _wait(2)
	_check(_state(player) == &"Evade", "un toque de Shift evade")
	_check(absf(stamina - player.stats.stamina.current - player.get_evade_cost()) < 1.0, "la evasión cuesta 4 por metro (con peso)")
	await _wait(20)
	var moved := player.global_position - start
	_check(moved.z > 2.0 and moved.z < 3.0, "evade ~2,5 m hacia atrás (movió %s)" % moved)
	_check(not player.hurtbox.invulnerable, "la evasión no da invencibilidad")

	# --- Mantener Shift: correr a 1,75 × caminar ---
	await _wait(30)
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await _wait(40)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var expected := player.walk_speed * player.sprint_multiplier * player.get_speed_multiplier()
	_check(absf(speed - expected) < 0.3, "correr = 1,75 × caminar (vel %s, esperada %s)" % [speed, expected])
	_check(_state(player) == &"Move", "mantener Shift no evade")
	Input.action_release("move_forward")
	Input.action_release("sprint")

	# --- Velocidad de ataque 3x (Destreza 20): el golpe dura un tercio ---
	await _wait(30)
	player.stats.attributes.dexterity = 80
	_press("attack_light")
	await _wait(2)
	_check(_state(player) == &"Attack", "ataca")
	await _wait(40)   # golpe: 1 s normal (60 frames) → 0,33 s a 3x (20 frames)
	_check(_state(player) == &"Move", "con 3x de velocidad el golpe termina antes")
	player.stats.attributes.dexterity = 0

	# --- Vida: solo se regenera fuera de combate (5 s sin dar ni recibir daño) ---
	player.stats.apply_damage(20.0)
	var health := player.stats.health.current
	await _wait(120)
	_check(is_equal_approx(player.stats.health.current, health), "en combate no regenera vida")
	await _wait(240)
	_check(player.stats.health.current > health, "fuera de combate regenera vida")

	if _errors.is_empty():
		print("SMOKE OK: atributos funcionando")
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


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _state(player: Player) -> StringName:
	return player.state_machine.current_state.name


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
