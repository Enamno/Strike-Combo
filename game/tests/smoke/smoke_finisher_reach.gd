## Prueba de humo del alcance de los combos en pelea real: el avance de los golpes deja al
## jugador pegado al bandido (~0,6 m) y aun así los 3 golpes, remate incluido, deben pegar.
## (Antes el giro del mandoble pasaba por fuera de un enemigo pegado.)
## También espada + escudo y escudo solo (puños): el remate es el empujón de escudo.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_finisher_reach.gd
extends SceneTree

## [mano derecha, mano izquierda] ("" = vacía). Con escudo, el remate es el empujón.
const SETUPS := [
	["res://data/weapons/sword.tres", ""],
	["res://data/weapons/greatsword.tres", ""],
	["res://data/weapons/sword.tres", "res://data/weapons/wooden_shield.tres"],
	["", "res://data/weapons/wooden_shield.tres"],
]
const COMBOS := 2

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies/UnarmedBandit").free()
	arena.get_node("Dummies").free()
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
	enemy.recover_below_stamina = 0.0   # no se aleja a recuperarse: sigue pegado
	player.hurtbox.invulnerable = true
	var attack: Node = player.state_machine.get_node("Attack")
	var hits_per_step := [0, 0, 0]
	enemy.hurtbox.hit_received.connect(func(_i: DamageInfo, _s: Node3D, _d: float, _b: bool) -> void:
		hits_per_step[attack.get_step_index()] += 1)
	await _wait(10)

	for setup in SETUPS:
		var name := _equip(player, setup)
		hits_per_step.fill(0)
		var finishers := 0   # remates ejecutados
		for combo in COMBOS:
			# Cada combo empieza con el bandido pegado y con postura: un remate que lo repele
			# lo deja lejos, y el jugador quieto ya no avanza al golpear.
			await _wait_until(func() -> bool: return not enemy.is_in_state(&"Displaced"), 300)
			enemy.stats.health.refill()
			enemy.stats.poise.refill()
			enemy.global_position = player.global_position + Vector3(0.0, 0.0, -1.6)
			var last_step := -1
			# Clic cada 15 cuadros mirando al bandido: un combo completo, como un jugador real
			for frame in 3 * 170:
				if frame % 15 == 0:
					player.stats.stamina.refill()
					enemy.stats.stamina.refill()
					player.look_at(Vector3(enemy.global_position.x, player.global_position.y, enemy.global_position.z), Vector3.UP)
					_press("attack_light")
				await process_frame
				var step: int = attack.get_step_index() if player.is_in_state(&"Attack") else -1
				if step == 2 and last_step != 2:
					finishers += 1
				if step == -1 and last_step == 2:
					break   # terminó el combo
				last_step = step
			await _wait_until(func() -> bool: return not player.is_in_state(&"Attack"), 300)   # que termine el último
		_check(finishers > 0, "%s: llega al remate" % name)
		_check(hits_per_step[2] >= finishers, "%s: todos los remates pegan (%d de %d; golpes por paso %s)" % [
				name, hits_per_step[2], finishers, hits_per_step])

	if _errors.is_empty():
		print("SMOKE OK: los remates pegan en pelea real (bandido pegado)")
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


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _wait_until(condition: Callable, max_frames: int) -> void:
	for i in max_frames:
		if condition.call():
			return
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)


## Equipa [derecha, izquierda] y devuelve un nombre para los mensajes.
func _equip(player: Player, setup: Array) -> String:
	var names: Array[String] = []
	for i in 2:
		var slot := EquipmentSlot.Slot.MAIN_HAND if i == 0 else EquipmentSlot.Slot.OFF_HAND
		player.equipment.unequip(slot)
	for i in 2:
		var slot := EquipmentSlot.Slot.MAIN_HAND if i == 0 else EquipmentSlot.Slot.OFF_HAND
		if setup[i] != "":
			var item := load(setup[i]) as EquipmentData
			player.equipment.equip(item, slot)
			names.append(item.display_name)
	return " + ".join(names) if not names.is_empty() else "Puños"
