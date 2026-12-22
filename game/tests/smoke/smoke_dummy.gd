## Prueba de humo del muñeco y el HUD: golpear daña al muñeco y el HUD refleja los recursos.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_dummy.gd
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
	var dummy: TrainingDummy = arena.get_node("Dummies/TrainingDummy1")
	var hud: Hud = arena.get_node("Hud")

	# Coloca al jugador justo frente al muñeco (el jugador mira hacia -Z)
	player.global_position = dummy.global_position + Vector3(0, 0, 1.6)
	await _wait(15)

	_check(is_equal_approx(player.stats.mana.current, player.stats.mana.maximum), "el maná empieza lleno")

	_press("attack_light")
	await _wait(50)

	var dummy_max := dummy.stats.health.maximum
	_check(dummy.stats.health.current < dummy_max, "el golpe debe dañar al muñeco")
	var mana_bar: StatBar = hud.get_node("%ManaBar")
	_check(is_equal_approx(mana_bar.value, player.stats.mana.current), "la barra de mana debe actualizarse")

	# --- Sin armas: los puños también golpean ---
	await _wait(90)
	player.equipment.unequip(EquipmentSlot.Slot.MAIN_HAND)
	player.equipment.unequip(EquipmentSlot.Slot.OFF_HAND)
	player.global_position = dummy.global_position + Vector3(0, 0, 1.0)
	await _wait(10)
	_check(player.equipment.get_weapon(EquipmentSlot.Slot.MAIN_HAND) != null, "sin armas debe haber puño derecho")
	var health_before := dummy.stats.health.current
	_press("attack_light")
	await _wait(50)
	_check(dummy.stats.health.current < health_before, "el puñetazo debe dañar al muñeco")

	if _errors.is_empty():
		print("SMOKE OK: muñeco y HUD funcionando")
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


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
