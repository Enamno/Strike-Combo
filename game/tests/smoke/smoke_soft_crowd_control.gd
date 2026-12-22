## Prueba de humo de los controles suaves: Ralentización, Inmovilización, Silencio, Desarme
## y Ceguera (retroceso + la IA falla todos sus golpes + pantalla oscura al jugador).
## Uso: godot --headless --path game --script res://tests/smoke/smoke_soft_crowd_control.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Dummies").free()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	var enemy: Enemy = arena.get_node("Enemies/Bandit")
	enemy.equipment.unequip_armor()
	var hud: Hud = arena.get_node("Hud")
	enemy.stats.attributes = Attributes.new()
	player.global_position = enemy.global_position + Vector3(0, 0, 20)   # lejos: que no pelee
	await _wait(10)

	# --- Ralentización: −30% de velocidad ---
	var slow := _cc(CrowdControl.Type.SLOW, 2.0, 30.0)
	enemy.apply_crowd_control(slow, player)
	_check(is_equal_approx(enemy.stats.effects.move_speed_multiplier(), 0.7), "ralentizado al 70%% (%.2f)" % enemy.stats.effects.move_speed_multiplier())
	enemy.apply_crowd_control(slow, player)
	_check(is_equal_approx(enemy.stats.effects.move_speed_multiplier(), 0.7), "la misma fuente lo renueva, no lo acumula")
	await _wait(125)
	_check(is_equal_approx(enemy.stats.effects.move_speed_multiplier(), 1.0), "termina a los 2 s")

	# --- Inmovilización: el enemigo no avanza hacia el jugador, pero sigue libre ---
	player.global_position = enemy.global_position + Vector3(0, 0, 6)   # a la vista: lo persigue
	await _wait(2)
	enemy.apply_crowd_control(_cc(CrowdControl.Type.ROOT, 1.0), player)
	var start := enemy.global_position
	await _wait(40)
	_check(Vector2(enemy.global_position.x - start.x, enemy.global_position.z - start.z).length() < 0.05, "inmovilizado no camina")
	_check(enemy.is_in_state(&"Chase"), "inmovilizado sigue libre (no es control duro)")
	player.global_position = enemy.global_position + Vector3(0, 0, 20)
	await _wait(30)

	# --- Silencio: sin habilidades ---
	player.stats.mana.refill()
	player.apply_crowd_control(_cc(CrowdControl.Type.SILENCE, 1.0), enemy)
	_check(not player.abilities.can_use(0), "silenciado no puede usar habilidades")
	await _wait(65)
	_check(player.abilities.can_use(0), "al terminar el silencio vuelve a poder")

	# --- Desarme: sin golpes básicos; bloquea con los brazos ---
	player.apply_crowd_control(_cc(CrowdControl.Type.DISARM, 1.0), enemy)
	_check(not player.can_start_attack(), "desarmado no ataca")
	_check(player.equipment.get_block_slot() == -1, "desarmado bloquea sin armas")
	await _wait(65)
	_check(player.can_start_attack() and player.equipment.get_block_slot() != -1, "al terminar vuelve a usar sus armas")

	# --- Ceguera a la IA: retroceso y falla todos sus golpes ---
	enemy.apply_crowd_control(_cc(CrowdControl.Type.BLIND, 6.0), player)
	await _wait(2)
	_check(enemy.is_in_state(&"Flinch"), "la ceguera provoca retroceso")
	player.global_position = enemy.global_position + Vector3(0, 0, 1.5)   # que lo ataque
	player.stats.health.refill()   # llena: la regeneración no puede tapar un golpe
	var hp := player.stats.health.current
	var enemy_attacked := false
	for i in 300:
		await physics_frame
		enemy_attacked = enemy_attacked or enemy.is_in_state(&"Attack")
	_check(enemy_attacked, "el enemigo ciego ataca")
	_check(player.stats.health.current >= hp, "y falla todos sus golpes")
	player.global_position = enemy.global_position + Vector3(0, 0, 20)
	await _wait(60)

	# --- Ceguera al jugador: retroceso y pantalla oscura que luego vuelve ---
	var overlay := hud.get_node("BlindOverlay") as ColorRect
	player.apply_crowd_control(_cc(CrowdControl.Type.BLIND, 1.0), enemy)
	await _wait(2)
	_check(player.is_in_state(&"Flinch"), "el jugador ciego sufre retroceso")
	await _wait(20)
	_check(overlay.modulate.a > 0.95, "pantalla oscura (%.2f)" % overlay.modulate.a)
	await _wait(90)
	_check(overlay.modulate.a < 0.05, "vuelve a ver (%.2f)" % overlay.modulate.a)

	if _errors.is_empty():
		print("SMOKE OK: controles suaves funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _cc(type: CrowdControl.Type, duration: float, strength := 0.0) -> CrowdControl:
	var control := CrowdControl.new()
	control.type = type
	control.duration = duration
	control.strength = strength
	return control


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
