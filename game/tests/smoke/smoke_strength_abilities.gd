## Prueba de humo de las habilidades de área de Fuerza contra el Bandido (con la IA calmada):
## Golpe aplastante (2× daño y postura), Torbellino (alrededor), Golpe al suelo (daño + retroceso)
## y Grito de guerra (retroceso sin daño).
## Uso: godot --headless --path game --script res://tests/smoke/smoke_strength_abilities.gd
extends SceneTree

var _errors: Array[String] = []
var _player: Player
var _bandit: Enemy


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	_player = arena.get_node("Player")
	_bandit = arena.get_node("Enemies/Bandit")
	_bandit.block_chance = 0.0
	_bandit.dodge_chance = 0.0
	await _wait(15)

	# --- Golpe aplastante: doble daño y doble postura que un golpe normal de la misma fuerza ---
	await _prepare(Vector3(0, 0, -1.6))
	var health := _bandit.stats.health.current
	var poise := _bandit.stats.poise.current
	await _cast("strength/crushing_blow", 45)
	var lost := health - _bandit.stats.health.current
	_check(lost > 0.0, "el golpe aplastante daña")
	_check(poise - _bandit.stats.poise.current > lost * 1.5, "quita más postura que vida (×2)")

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
