## Prueba de humo de las habilidades y pasivas de Constitución (Bandido con la IA calmada).
## Uso: godot --headless --path game --script res://tests/smoke/smoke_constitution_abilities.gd
extends SceneTree

const DIR := "res://data/abilities/constitution/"

var _errors: Array[String] = []
var _player: Player
var _bandit: Enemy


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	arena.get_node("Dummies").free()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	_player = arena.get_node("Player")
	_bandit = arena.get_node("Enemies/Bandit")
	_player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	_bandit.equipment.unequip_armor()
	_bandit.block_chance = 0.0
	_bandit.dodge_chance = 0.0
	await _wait(15)
	var stamina := _player.stats.stamina

	# --- Segundo aliento: +30 stamina, cuesta maná ---
	await _prepare(Vector3(8, 0, 0))
	stamina.reduce(50.0)
	var before := stamina.current
	await _cast("second_wind", 5)
	_check(stamina.current >= before + 29.0, "Segundo aliento recupera 30 de stamina")

	# --- Pacto de sangre: paga 15 de vida y llena la stamina ---
	await _prepare(Vector3(8, 0, 0))
	stamina.reduce(80.0)
	var health := _player.stats.health.current
	await _cast("blood_pact", 5)
	_check(is_equal_approx(stamina.current, stamina.maximum), "Pacto de sangre llena la stamina")
	_check(absf(_player.stats.health.current - (health - 15.0)) < 0.5, "Pacto de sangre cuesta 15 de vida")

	# --- Inamovible: recupera postura y evita el retroceso ---
	await _prepare(Vector3(8, 0, 0))
	_player.stats.poise.reduce(_player.stats.poise.maximum * 0.8)
	before = _player.stats.poise.current
	await _cast("immovable", 5)
	_check(_player.stats.poise.current >= before + _player.stats.poise.maximum * 0.48, "Inamovible recupera 50% de postura")
	_player.force_flinch(_bandit)
	await _wait(2)
	_check(not _player.is_in_state(&"Flinch"), "Inamovible evita el retroceso")

	# --- Golpe de hombro: quita mucha postura ---
	await _prepare(Vector3(0, 0, -1.6))
	before = _bandit.stats.poise.current
	health = _bandit.stats.health.current
	await _cast("shoulder_bash", 30)
	var hp_lost := health - _bandit.stats.health.current
	var posture_lost := before - _bandit.stats.poise.current
	_check(hp_lost > 0.0 and posture_lost > hp_lost * 3.0, "Golpe de hombro: postura ×4 (%.1f vs %.1f)" % [posture_lost, hp_lost])

	# --- Temblor: alcanza alrededor (detrás) ---
	await _prepare(Vector3(0, 0, 2.0))
	health = _bandit.stats.health.current
	await _cast("tremor", 40)
	_check(_bandit.stats.health.current < health, "Temblor golpea alrededor")

	# --- Aguante: recibe menos daño ---
	await _prepare(Vector3(8, 0, 0))
	await _cast("endurance", 5)
	_check(is_equal_approx(_player.stats.effects.damage_taken_multiplier(), 0.7), "Aguante −30% daño recibido")

	# --- Pasivas ---
	_player.stats.effects.clear()
	# Voluntad de hierro: atacar sin stamina paga con vida
	_player.abilities.equip_passive(load(DIR + "iron_will.tres"))
	stamina.reduce(stamina.current)
	stamina.is_exhausted = false
	health = _player.stats.health.current
	_check(_player.can_start_attack(), "Voluntad de hierro: puede atacar sin stamina")
	_check(_player.stats.pay_stamina(10.0) and _player.stats.health.current < health, "paga con vida")

	# Último aliento: sobrevive a un golpe mortal una vez
	await _prepare(Vector3(8, 0, 0))
	_player.abilities.equip_passive(load(DIR + "last_stand.tres"))
	_player.stats.apply_damage(9999.0)
	_check(is_equal_approx(_player.stats.health.current, 1.0), "Último aliento deja con 1 de vida")
	_player.stats.health.refill()
	_player.stats.apply_damage(9999.0)
	_check(_player.stats.is_dead(), "Último aliento no salva dos veces seguidas")

	_player.abilities.equip_passive(null)
	if _errors.is_empty():
		print("SMOKE OK: habilidades de Constitución funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _prepare(relative: Vector3) -> void:
	await _wait(80)
	for stats in [_player.stats, _bandit.stats]:
		stats.health.refill()
		stats.stamina.refill()
		stats.mana.refill()
		stats.poise.refill()
		stats.effects.clear()
	_player.abilities.reset_cooldowns()
	_player.state_machine.transition_to(_player.idle_state)
	_bandit._attack_cooldown_left = 30.0
	_bandit.global_position = _player.global_position + relative
	_bandit.velocity = Vector3.ZERO
	await _wait(2)


func _cast(ability: String, frames: int) -> void:
	_player.abilities.equip_active(0, load(DIR + ability + ".tres"))
	_press("ability_1")
	await _wait(frames)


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
