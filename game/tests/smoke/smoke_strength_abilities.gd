## Prueba de humo de las habilidades de área de Fuerza contra el Bandido (con la IA calmada):
## Golpe aplastante (120% daño), Torbellino (alrededor), Golpe al suelo (daño + retroceso)
## y Grito de guerra (retroceso sin daño).
## Uso: godot --headless --path game --script res://tests/smoke/smoke_strength_abilities.gd
extends SceneTree

var _errors: Array[String] = []
var _player: Player
var _bandit: Enemy


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	arena.get_node("Dummies").free()   # solo el Bandido: los muñecos estorban a la Embestida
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

	# --- Golpe aplastante: 120% del daño ---
	await _prepare(Vector3(0, 0, -1.6))
	var health := _bandit.stats.health.current
	await _cast("strength/crushing_blow", 45)
	var lost := health - _bandit.stats.health.current
	_check(lost > 0.0, "el golpe aplastante daña")

	# --- Torbellino: alcanza a un enemigo que está detrás ---
	await _prepare(Vector3(0, 0, 1.8))
	health = _bandit.stats.health.current
	await _cast("strength/whirlwind", 25)
	_check(_bandit.stats.health.current < health, "el torbellino golpea alrededor (detrás)")

	# --- Golpe al suelo: daño y retroceso aunque tenga postura ---
	await _prepare(Vector3(0, 0, -3.0))
	health = _bandit.stats.health.current
	await _cast("strength/ground_slam", 33)
	_check(_bandit.stats.health.current < health, "el golpe al suelo daña")
	_check(_bandit.is_in_state(&"Flinch"), "el golpe al suelo provoca retroceso")

	# --- Grito de guerra: retroceso sin daño ---
	await _wait(110)
	await _prepare(Vector3(0, 0, -3.0))
	health = _bandit.stats.health.current
	await _cast("strength/war_cry", 28)
	_check(is_equal_approx(_bandit.stats.health.current, health), "el grito no hace daño")
	_check(_bandit.is_in_state(&"Flinch"), "el grito provoca retroceso")

	# --- Embestida: carga hasta el Bandido (a 3 m), lo golpea con retroceso y se detiene ---
	await _wait(110)
	await _prepare(Vector3(0, 0, -3.0))
	health = _bandit.stats.health.current
	var start := _player.global_position
	await _cast("strength/charge", 30)
	_check(_bandit.stats.health.current < health, "la embestida daña al primero que toca")
	_check(_bandit.is_in_state(&"Flinch"), "la embestida provoca retroceso")
	var moved := start.distance_to(_player.global_position)
	_check(moved > 1.0 and moved < 3.0, "se detiene al chocar (avanzó %.2f m)" % moved)
	_check(not _player.is_in_state(&"Charge"), "la carga termina")

	# --- Embestida sin nadie delante: recorre 4 m (0 puntos) ---
	await _wait(110)
	await _prepare(Vector3(0, 0, 6.0))   # Bandido detrás
	start = _player.global_position
	await _cast("strength/charge", 40)
	moved = start.distance_to(_player.global_position)
	_check(absf(moved - 4.0) < 0.3, "recorre 4 m (avanzó %.2f m)" % moved)

	# --- Pasivas: combo de 3 golpes básicos contra el Bandido ---
	_player.equipment.unequip(EquipmentSlot.Slot.OFF_HAND)   # solo espada: el Empujón de escudo pega menos a propósito
	var dealt: Array[float] = []
	_bandit.hurtbox.hit_received.connect(func(_i, _s, damage, _b): dealt.append(damage))

	# Impulso: cada golpe del combo hace más que el anterior
	await _combo("momentum", dealt)
	_check(dealt.size() >= 3 and dealt[1] > dealt[0] and dealt[2] > dealt[1],
		"Impulso: daño creciente en el combo %s" % [dealt])
	var normal := dealt[0] if dealt.size() > 0 else 0.0

	# Sed de sangre: los golpes curan
	_player.stats.health.reduce(50.0)
	var player_health := _player.stats.health.current
	await _combo("bloodthirst", dealt, false)
	_check(_player.stats.health.current > player_health, "Sed de sangre cura al golpear")

	# Ejecutor: más daño con el Bandido bajo de vida
	await _combo("executioner", dealt)
	var full_hit := dealt[0] if dealt.size() > 0 else 0.0
	_check(is_equal_approx(full_hit, normal), "Ejecutor: daño normal con vida llena")
	await _combo("executioner", dealt, true, 0.2)
	_check(dealt.size() > 0 and dealt[0] > normal, "Ejecutor: más daño con poca vida")

	if _errors.is_empty():
		print("SMOKE OK: habilidades de Fuerza funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


## Coloca al Bandido respecto del jugador (el jugador mira hacia -Z), con todo lleno y sin atacar.
func _prepare(relative: Vector3) -> void:
	for stats in [_player.stats, _bandit.stats]:
		stats.health.refill()
		stats.stamina.refill()
		stats.poise.refill()
	_player.abilities.reset_cooldowns()
	_bandit._attack_cooldown_left = 30.0
	_bandit.global_position = _player.global_position + relative
	_bandit.velocity = Vector3.ZERO
	await _wait(2)


func _cast(ability_path: String, frames: int) -> void:
	_player.abilities.equip_active(0, load("res://data/abilities/%s.tres" % ability_path))
	_press("ability_1")
	await _wait(frames)


## Equipa la pasiva y hace un combo de 3 golpes con el Bandido delante (daños en 'dealt').
func _combo(passive: String, dealt: Array[float], refill := true, bandit_health_ratio := 1.0) -> void:
	await _wait(110)
	var player_health := _player.stats.health.current
	await _prepare(Vector3(0, 0, -1.4))
	if not refill:
		_player.stats.health.reduce(_player.stats.health.current - player_health)
	if bandit_health_ratio < 1.0:
		_bandit.stats.health.reduce(_bandit.stats.health.current * (1.0 - bandit_health_ratio))
	_player.abilities.equip_passive(load("res://data/abilities/strength/%s.tres" % passive))
	dealt.clear()
	for i in 8:   # pulsa seguido para que el combo encadene (se guarda desde la fase activa)
		_press("attack_light")
		await _wait(20)
	await _wait(40)
	_player.abilities.equip_passive(null)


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
