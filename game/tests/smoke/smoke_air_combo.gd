## Prueba de humo del combo aéreo: cada swing en el aire lo deja suspendido lo que dura el swing;
## encadenando golpes sigue arriba y al dejar de atacar cae. En el suelo no cambia nada.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_air_combo.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()   # prueba aislada
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	await _wait(15)

	# --- Swing en el aire: queda suspendido ---
	player.velocity.y = player.jump_velocity
	await _wait(10)
	_check(not player.is_on_floor(), "debe estar en el aire")
	_press("attack_light")
	await _wait(3)
	_check(_state(player) == &"Attack", "debe atacar en el aire")
	_check(player.is_suspended(), "el swing debe suspenderlo")
	var height := player.global_position.y
	var facing := player.get_facing_direction()
	player._camera_rig.rotation.y += PI * 0.5   # mira a otro lado en pleno combo

	# --- Encadena el 2º golpe: sigue arriba durante todo el combo ---
	await _wait(30)
	_press("attack_light")   # se guarda y arranca al terminar el 1er swing
	await _wait(int(player.swing_time * 60) + 10)   # ya va por el 2º swing
	_check(_state(player) == &"Attack" and player.get_node("StateMachine/Attack").get_step_index() == 1, "debe encadenar el 2º golpe en el aire")
	_check(is_equal_approx(player.global_position.y, height), "encadenando no debe caer (%.2f → %.2f)" % [height, player.global_position.y])

	_check(player.get_facing_direction().is_equal_approx(facing), "el 2º golpe aéreo sigue hacia donde empezó el combo")

	# --- Al dejar de atacar: cae con la gravedad ---
	await _wait(int(player.swing_time * 60) + 20)
	_check(player.global_position.y < height, "tras la suspensión debe caer")
	_check(player.is_on_floor() or player.get_facing_direction().is_equal_approx(facing), "cayendo tampoco gira")
	await _wait(120)
	_check(player.is_on_floor() and not player.is_suspended(), "debe volver al suelo")
	_check(not player.get_facing_direction().is_equal_approx(facing), "en el suelo vuelve a girar")

	if _errors.is_empty():
		print("SMOKE OK: combo aéreo funcionando")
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
