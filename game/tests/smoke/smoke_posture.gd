## Prueba de humo de la postura: con postura los golpes no interrumpen; sin postura
## queda vulnerable (no bloquea) y cada golpe provoca un retroceso sin acciones.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_posture.gd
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
	var source: Node3D = arena.get_node("Dummies/TrainingDummy1")
	var hit := DamageInfo.create(AttackData.new(), 10.0)
	await _wait(15)

	# --- Con postura: el golpe hace daño pero no interrumpe ---
	var health_before := player.stats.health.current
	var poise_before := player.stats.poise.current
	player.hurtbox.receive_hit(hit, source)
	var health_lost := health_before - player.stats.health.current
	var poise_lost := poise_before - player.stats.poise.current
	_check(is_equal_approx(poise_lost, health_lost * 1.5), "sin acción la postura baja un 50 %% más (%s vs %s)" % [poise_lost, health_lost])
	await _wait(2)
	_check(_state(player) == &"Move", "con postura no hay retroceso")
	_check(not player.is_vulnerable, "aún no es vulnerable")

	# --- Atacando: el doble; bloqueando: normal ---
	_check(player.posture_loss_attacking == 2.0 and player.posture_loss_blocking == 1.0, "multiplicadores atacando ×2 / bloqueando ×1")
	player.stats.poise.refill()

	# --- Postura en 0: vulnerable, pero sin aturdimiento ---
	player.stats.poise.reduce(1000.0)
	await _wait(2)
	_check(player.is_vulnerable, "sin postura queda vulnerable")
	_check(_state(player) == &"Move", "romper la postura no aturde")

	Input.action_press("block")
	await _wait(5)
	_check(_state(player) == &"Block", "sin postura también puede bloquear")
	player.stats.stamina.refill()
	var guard_source := Node3D.new()
	arena.add_child(guard_source)
	guard_source.global_position = player.global_position + player.get_facing_direction() * 1.5
	player.hurtbox.receive_hit(hit, guard_source)
	await _wait(2)
	_check(_state(player) == &"Block", "un golpe bloqueado sin postura no provoca retroceso")
	player.stats.stamina.reduce(player.stats.stamina.current)
	await _wait(2)
	_check(_state(player) != &"Block", "sin stamina no puede bloquear")
	Input.action_release("block")
	player.stats.stamina.refill()
	await _wait(2)

	# --- Golpe estando vulnerable: retroceso, sin acciones ---
	var start := player.global_position
	player.hurtbox.receive_hit(hit, source)
	await _wait(2)
	_check(_state(player) == &"Flinch", "golpe sin postura provoca retroceso")
	_press("attack_light")
	await _wait(3)
	_check(_state(player) == &"Flinch", "durante el retroceso no puede atacar")
	await _wait(110)
	_check(_state(player) == &"Move", "el retroceso termina")
	_check(player.global_position.distance_to(start) > 0.3, "el retroceso lo empuja")

	# --- Recupera el 50 % de postura: deja de ser vulnerable ---
	player.stats.poise.restore(player.stats.poise.maximum * 0.5)
	_check(not player.is_vulnerable, "al 50 % de postura deja de ser vulnerable")

	# --- El golpe que rompe la postura también provoca retroceso ---
	player.stats.poise.refill()
	player.stats.poise.reduce(player.stats.poise.maximum - 1.0)
	await _wait(2)
	_check(not player.is_vulnerable, "con 1 de postura aún no es vulnerable")
	player.hurtbox.receive_hit(hit, source)
	await _wait(2)
	_check(player.is_vulnerable, "el golpe deja la postura en 0")
	_check(_state(player) == &"Flinch", "el golpe que rompe la postura provoca retroceso")

	# --- Golpe por la espalda: retroceso aunque tenga postura; de frente, no ---
	await _wait(110)
	player.stats.poise.refill()
	player._set_vulnerable(false)
	var attacker := Node3D.new()
	arena.add_child(attacker)
	var facing := player.get_facing_direction()
	attacker.global_position = player.global_position + facing * 1.5   # de frente
	player.hurtbox.receive_hit(hit, attacker)
	await _wait(2)
	_check(_state(player) == &"Move", "golpe de frente con postura: sin retroceso")
	player.stats.poise.refill()
	attacker.global_position = player.global_position - facing * 1.5   # por la espalda
	player.hurtbox.receive_hit(hit, attacker)
	await _wait(2)
	_check(not player.is_vulnerable, "por la espalda la postura sigue sin romperse")
	_check(_state(player) == &"Flinch", "golpe por la espalda: siempre retroceso")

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
