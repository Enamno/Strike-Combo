## Prueba de humo del control de masas: Aturdimiento, Levantamiento y Derribo. El aturdimiento
## deja al objetivo sin acciones (la tenacidad lo acorta); el levantado sube, queda suspendido
## con cada golpe y cae; el derribado queda tendido y se levanta.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_crowd_control.gd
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
	var enemy: Enemy = arena.get_node("Enemies/Bandit")
	enemy.stats.attributes = Attributes.new()
	player.global_position = enemy.global_position + Vector3(0, 0, 20)   # lejos: que no pelee
	await _wait(10)

	var stun := CrowdControl.new()
	stun.type = CrowdControl.Type.STUN
	stun.duration = 1.0

	# --- Aturdido: sin acciones durante 1 s ---
	_check(enemy.apply_crowd_control(stun, player), "debe aplicarse")
	await _wait(2)
	_check(enemy.is_in_state(&"Stagger"), "debe quedar aturdido")
	await _wait(50)
	_check(enemy.is_in_state(&"Stagger"), "sigue aturdido antes de 1 s")
	await _wait(15)
	_check(not enemy.is_in_state(&"Stagger"), "tras 1 s vuelve a actuar")

	# --- Con tenacidad 100: dura la mitad ---
	enemy.stats.attributes.set_stat_points(&"tenacity", 20)   # 20 pts × 5 = 100
	enemy.apply_crowd_control(stun, player)
	await _wait(35)
	_check(not enemy.is_in_state(&"Stagger"), "con tenacidad 100 dura 0,5 s")
	enemy.stats.attributes.set_stat_points(&"tenacity", 0)
	await _wait(10)

	# --- Levantamiento: 1 s en el aire, sin acciones ---
	var ground := enemy.global_position.y
	var launch := CrowdControl.new()
	launch.type = CrowdControl.Type.LAUNCH
	launch.duration = 1.0
	enemy.apply_crowd_control(launch, player)
	await _wait(30)
	_check(enemy.is_in_state(&"Launched"), "debe quedar levantado")
	_check(enemy.global_position.y > ground + 0.8, "debe subir (%.2f m)" % (enemy.global_position.y - ground))
	await _wait(40)
	_check(not enemy.is_in_state(&"Launched") and enemy.is_on_floor(), "tras ~1 s cae y vuelve a actuar")

	# --- Un golpe en el aire lo deja suspendido ---
	enemy.apply_crowd_control(launch, player)
	await _wait(25)
	var health_before := enemy.stats.health.current
	var poise_before := enemy.stats.poise.current
	enemy.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 15.0), player)
	var health_lost := health_before - enemy.stats.health.current
	var poise_lost := poise_before - enemy.stats.poise.current
	_check(health_lost > 0.0 and is_equal_approx(poise_lost, health_lost * 4.0), "en el aire la postura baja ×4 (%.2f vs %.2f)" % [poise_lost, health_lost])
	var height := enemy.global_position.y
	await _wait(15)
	_check(enemy.is_in_state(&"Launched") and is_equal_approx(enemy.global_position.y, height), "golpeado en el aire queda suspendido")
	await _wait(90)
	_check(not enemy.is_in_state(&"Launched"), "luego cae")

	# --- Derribo: tendido 1 s + 0,5 s para levantarse ---
	var knockdown := CrowdControl.new()
	knockdown.type = CrowdControl.Type.KNOCKDOWN
	knockdown.duration = 1.0
	enemy.apply_crowd_control(knockdown, player)
	await _wait(80)
	_check(enemy.is_in_state(&"Knockdown"), "sigue derribado mientras se levanta")
	enemy.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 1.0), player)
	await _wait(2)
	_check(enemy.is_in_state(&"Knockdown"), "un golpe no lo saca del derribo")
	await _wait(15)
	_check(not enemy.is_in_state(&"Knockdown") and is_zero_approx(enemy.body.rotation_degrees.x), "se levanta tras 1,5 s")

	if _errors.is_empty():
		print("SMOKE OK: control de masas funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
