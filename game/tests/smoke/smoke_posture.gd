## Prueba de humo de la postura: con postura los golpes no interrumpen; sin postura
## queda vulnerable (no bloquea) y cada golpe provoca un retroceso sin acciones.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_posture.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()   # sin enemigos: prueba aislada y repetible
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	var source: Node3D = arena.get_node("Dummies/TrainingDummy1")
	var hit := DamageInfo.create(AttackData.new(), 10.0)
	await _wait(15)

	# --- Con postura: el golpe hace daño pero no interrumpe ---
	player.hurtbox.receive_hit(hit, source)
	await _wait(2)
	_check(_state(player) == &"Move", "con postura no hay retroceso")
	_check(not player.is_vulnerable, "aún no es vulnerable")

	# --- Postura en 0: vulnerable, pero sin aturdimiento ---
	player.stats.poise.reduce(1000.0)
	await _wait(2)
	_check(player.is_vulnerable, "sin postura queda vulnerable")
	_check(_state(player) == &"Move", "romper la postura no aturde")

	Input.action_press("block")
	await _wait(5)
	_check(_state(player) != &"Block", "vulnerable no puede bloquear")
	Input.action_release("block")

	# --- Golpe estando vulnerable: retroceso, sin acciones ---
	var start := player.global_position
	player.hurtbox.receive_hit(hit, source)
	await _wait(2)
	_check(_state(player) == &"Flinch", "golpe sin postura provoca retroceso")
	_press("attack_light")
	await _wait(3)
	_check(_state(player) == &"Flinch", "durante el retroceso no puede atacar")
	await _wait(40)
	_check(_state(player) == &"Move", "el retroceso termina")
	_check(player.global_position.distance_to(start) > 0.3, "el retroceso lo empuja")

	# --- Recupera el 50 % de postura: deja de ser vulnerable ---
	player.stats.poise.restore(player.stats.poise.maximum * 0.5)
	_check(not player.is_vulnerable, "al 50 % de postura deja de ser vulnerable")

	if _errors.is_empty():
		print("SMOKE OK: postura funcionando")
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
