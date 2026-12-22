## Prueba de humo del muñeco que ataca: avisa, golpea, el bloqueo lo absorbe
## y romperle la postura durante el aviso cancela el ataque.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_dummy_attack.gd
extends SceneTree

const TELEGRAPH := TrainingDummy.AttackPhase.TELEGRAPH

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
	var dummy: TrainingDummy = arena.get_node("Dummies/TrainingDummy2")
	_check(dummy.attack_enabled, "el muñeco 2 debe tener el ataque activado")

	# Frente a frente: el jugador mira hacia -Z, el muñeco está delante.
	player.global_position = dummy.global_position + Vector3(0, 0, 1.6)
	await _wait(10)

	# --- Sin bloquear: avisa y luego golpea ---
	var health := player.stats.health.current
	await _wait_for_phase(dummy, TELEGRAPH, 120)
	_check(dummy._phase == TELEGRAPH, "debe avisar antes de golpear")
	await _wait(60)
	var unblocked := health - player.stats.health.current
	_check(unblocked > 0.0, "el golpe sin bloquear debe hacer daño")

	# --- Bloqueando: el escudo (60 %) solo deja pasar el 40 % a la vida ---
	Input.action_press("block")
	await _wait_for_phase(dummy, TELEGRAPH, 300)
	health = player.stats.health.current
	var stamina := player.stats.stamina.current
	await _wait(60)
	_check(is_equal_approx(health - player.stats.health.current, unblocked * 0.4), "bloqueando con escudo recibe el 40 %% (%.2f de %.2f)" % [health - player.stats.health.current, unblocked])
	_check(player.stats.stamina.current < stamina + 1.0, "bloquear debe costar stamina")
	Input.action_release("block")

	# --- Romperle la postura durante el aviso cancela el ataque ---
	await _wait_for_phase(dummy, TELEGRAPH, 300)
	dummy.stats.poise.reduce(1000.0)
	await _wait(2)
	_check(dummy._phase != TELEGRAPH, "aturdirlo debe cancelar el aviso")
	health = player.stats.health.current
	await _wait(60)
	_check(is_equal_approx(player.stats.health.current, health), "el ataque cancelado no debe golpear")

	if _errors.is_empty():
		print("SMOKE OK: muñeco que ataca funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _wait_for_phase(dummy: TrainingDummy, phase: int, max_frames: int) -> void:
	for i in max_frames:
		if dummy._phase == phase:
			return
		await physics_frame


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
