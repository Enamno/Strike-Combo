## Prueba de humo del combate: carga la arena, simula input real y verifica el resultado.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_combat.gd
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
	await _wait(15)   # deja que el personaje caiga al suelo

	# --- Combo completo: 3 golpes encadenados en la fase activa de cada uno ---
	_press("attack_light")
	await _wait(2)
	_check_almost(player.stats.stamina.current, player.stats.stamina.maximum - 11.0, "costo del golpe al empezar (10 daño + 1 espada)")
	await _wait(22)   # ~0.4 s: fase activa del golpe 1 (0,35-0,45 s)
	_check(_state(player) == &"Attack", "el clic debe iniciar el ataque")
	_press("attack_light")
	await _wait(60)   # golpe 2 (empieza al terminar el 1, a 1 s) en fase activa
	_press("attack_light")
	await _wait(40)   # golpe 3 iniciado (a los 2 s)
	_check(_state(player) == &"Attack", "debe seguir atacando")
	_check(player.state_machine.get_node("Attack").get_step_index() == 2, "el combo llega al tercer golpe")

	# --- Un 4º clic no debe hacer nada: el combo es limitado ---
	_press("attack_light")
	await _wait(66)
	_check(_state(player) == &"Move", "al terminar el combo vuelve a Move")

	# --- Esquiva con i-frames ---
	var before := player.stats.stamina.current
	_press("dodge")
	await _wait(6)
	_check(_state(player) == &"Dodge", "Ctrl debe iniciar la esquiva")
	_check(player.hurtbox.invulnerable, "debe ser invulnerable al inicio de la esquiva")
	_check_almost(player.stats.stamina.current, before - player.get_dodge_cost(), "costo de la esquiva (con peso)")
	await _wait(40)
	_check(_state(player) == &"Move", "vuelve a Move tras esquivar")
	_check(not player.hurtbox.invulnerable, "la invulnerabilidad termina")

	# --- Salto: sin control en el aire, pero se puede atacar ---
	await _wait(60)
	Input.action_press("jump")
	await _wait(2)
	Input.action_release("jump")
	_check(not player.is_on_floor(), "debe estar en el aire tras saltar")
	Input.action_press("move_right")
	await _wait(5)
	var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_check(horizontal_speed < 0.1, "en el aire no debe poder moverse (vel: %s)" % horizontal_speed)
	Input.action_release("move_right")
	_press("attack_light")
	await _wait(3)
	_check(_state(player) == &"Attack", "debe poder atacar en el aire")

	# --- Dos espadas: la derecha da los golpes y la izquierda remata (D, D, I) ---
	await _wait(120)
	var sword := load("res://data/weapons/sword.tres") as WeaponData
	player.equipment.equip(sword, EquipmentSlot.Slot.OFF_HAND)
	await _wait(2)
	_check(player.equipment.get_weapon(EquipmentSlot.Slot.OFF_HAND) != null, "espada en la izquierda")
	var attack_state = player.state_machine.get_node("Attack")
	_press("attack_light")
	await _wait(40)
	_check(attack_state.current_hand == EquipmentSlot.Slot.MAIN_HAND, "el primer golpe es con la derecha")
	_press("attack_light")
	await _wait(70)   # el golpe 2 empieza a los 100 frames
	_check(attack_state.current_hand == EquipmentSlot.Slot.MAIN_HAND, "el segundo golpe también es con la derecha")
	player.stats.stamina.refill()   # las pruebas anteriores la gastaron
	var reached_finisher := false
	for i in 16:   # clics seguidos hasta el remate (en la anticipación se ignoran)
		_press("attack_light")
		await _wait(15)
		if player.is_in_state(&"Attack") and attack_state.get_step_index() == 2:
			reached_finisher = true
			break
	_check(reached_finisher, "llega al remate")
	_check(attack_state.current_hand == EquipmentSlot.Slot.OFF_HAND, "el remate es con la izquierda")

	if _errors.is_empty():
		print("SMOKE OK: combate funcionando")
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


func _check_almost(actual: float, expected: float, message: String) -> void:
	if absf(actual - expected) > 1.0:   # margen por la regeneración de 1-2 frames
		_errors.append("%s (esperado %s, obtenido %s)" % [message, expected, actual])
