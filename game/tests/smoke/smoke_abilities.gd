## Prueba de humo de las habilidades: tecla 1 lanza, la emisión mueve lento, paga el costo,
## sale al terminar y entra en enfriamiento; un retroceso durante la emisión la interrumpe.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_abilities.gd
extends SceneTree

var _errors: Array[String] = []
var _cast_count := 0
var _interrupt_count := 0


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()   # sin enemigos: prueba aislada y repetible
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	var abilities := player.abilities
	abilities.ability_cast.connect(func(_s, _a): _cast_count += 1)
	abilities.cast_interrupted.connect(func(_s, _a): _interrupt_count += 1)

	var ability := AbilityData.new()
	ability.display_name = "Prueba"
	ability.cost_resource = AbilityData.CostResource.MANA
	ability.cost_amount = 20.0
	ability.cast_time = 1.0
	ability.cooldown = 3.0
	abilities.equip_active(0, ability)
	await _wait(15)

	# --- Tecla 1: empieza la emisión y paga el costo ---
	var mana := player.stats.mana.current
	_press("ability_1")
	await _wait(2)
	_check(_state(player) == &"Cast", "la tecla 1 lanza la habilidad")
	_check(is_equal_approx(player.stats.mana.current, mana - 20.0), "paga 20 de maná al empezar")

	# --- Durante la emisión se mueve lento ---
	Input.action_press("move_left")
	await _wait(30)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var normal := player.walk_speed * player.get_speed_multiplier()
	_check(speed > 0.1 and speed < normal * 0.5, "se mueve lento al lanzar (%s de %s)" % [speed, normal])
	Input.action_release("move_left")

	# --- Sale al terminar la emisión y entra en enfriamiento ---
	await _wait(35)
	_check(_cast_count == 1, "la habilidad sale al terminar la emisión")
	_check(_state(player) == &"Move", "vuelve a Move")
	_check(abilities.get_cooldown_remaining(0) > 0.0, "en enfriamiento")
	var slot_view: AbilitySlotView = (arena.get_node("Hud/AbilityBar") as AbilityBar)._slots[0]
	_check(slot_view.ability == ability, "la barra del HUD muestra la habilidad")
	_check(slot_view.cooldown_ratio > 0.5, "la barra del HUD muestra el enfriamiento")
	_press("ability_1")
	await _wait(2)
	_check(_state(player) == &"Move", "en enfriamiento no se lanza")

	# --- Retroceso durante la emisión: no sale, enfriamiento igual ---
	abilities.reset_cooldowns()
	_press("ability_1")
	await _wait(10)
	player.stats.poise.reduce(1000.0)   # vulnerable: el golpe provoca retroceso
	player.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 10.0), arena.get_node("Dummies/TrainingDummy1"))
	await _wait(2)
	_check(_state(player) == &"Flinch", "el retroceso interrumpe la emisión")
	_check(_interrupt_count == 1, "avisa la interrupción")
	_check(_cast_count == 1, "interrumpida no sale")
	_check(abilities.get_cooldown_remaining(0) > 0.0, "interrumpida también entra en enfriamiento")

	# --- Golpe de energía: daña al muñeco que está enfrente ---
	await _wait(110)   # termina el retroceso
	player.stats.poise.refill()
	player._set_vulnerable(false)
	player.stats.mana.refill()
	abilities.equip_active(0, load("res://data/abilities/intelligence/energy_strike.tres"))
	var dummy: TrainingDummy = arena.get_node("Dummies/TrainingDummy1")
	player.global_position = dummy.global_position + Vector3(0, 0, 1.6)   # el jugador mira hacia -Z
	await _wait(10)
	var dummy_health := dummy.stats.health.current
	_press("ability_1")
	await _wait(40)   # emisión de 0,5 s
	_check(dummy.stats.health.current < dummy_health, "el golpe de energía daña al muñeco")

	if _errors.is_empty():
		print("SMOKE OK: habilidades funcionando")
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
