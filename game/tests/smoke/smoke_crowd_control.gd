## Prueba de humo del control de masas: Aturdimiento, Levantamiento, Derribo, Repulsión, Atracción, Sueño, Miedo y Provocación. El aturdimiento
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
	player.equipment.unequip_armor()   # sin sorteo de armadura: valores exactos
	enemy.equipment.unequip_armor()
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
	enemy.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 8.0), player)   # ×4 cabe en la postura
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

	# --- Repulsión: 3 m lejos del lanzador en 1 s ---
	var knockback := CrowdControl.new()
	knockback.type = CrowdControl.Type.KNOCKBACK
	knockback.duration = 1.0
	knockback.strength = 3.0
	var dist_before := _flat_distance(enemy, player)
	enemy.apply_crowd_control(knockback, player)
	await _wait(30)
	_check(enemy.is_in_state(&"Displaced"), "debe quedar repelido")
	await _wait(35)
	var pushed := _flat_distance(enemy, player) - dist_before
	_check(not enemy.is_in_state(&"Displaced"), "tras 1 s vuelve a actuar")
	_check(absf(pushed - 3.0) < 0.3, "debe alejarse ~3 m (%.2f)" % pushed)

	# --- Atracción: hacia el lanzador, sin pasar de 1,2 m ---
	player.global_position = enemy.global_position + Vector3(0, 0, 3)
	await _wait(2)
	var pull := CrowdControl.new()
	pull.type = CrowdControl.Type.PULL
	pull.duration = 1.0
	pull.strength = 10.0
	enemy.apply_crowd_control(pull, player)
	await _wait(65)
	var after_pull := _flat_distance(enemy, player)
	_check(absf(after_pull - DisplacedState.PULL_STOP_DISTANCE) < 0.3, "queda a ~1,2 m del lanzador (%.2f)" % after_pull)

	# --- Sueño: sin acciones; un golpe lo despierta ---
	player.global_position = enemy.global_position + Vector3(0, 0, 6)
	await _wait(5)
	var sleep := CrowdControl.new()
	sleep.type = CrowdControl.Type.SLEEP
	sleep.duration = 3.0
	enemy.apply_crowd_control(sleep, player)
	await _wait(60)
	_check(enemy.is_in_state(&"Asleep"), "sigue dormido tras 1 s (dura 3 s)")
	enemy.hurtbox.receive_hit(DamageInfo.create(AttackData.new(), 1.0), player)
	await _wait(2)
	_check(not enemy.is_in_state(&"Asleep"), "un golpe lo despierta")

	# --- Miedo: huye del lanzador 1 s ---
	await _wait(70)   # que termine el retroceso del golpe
	player.global_position = enemy.global_position + Vector3(0, 0, 6)
	await _wait(2)
	var fear := CrowdControl.new()
	fear.type = CrowdControl.Type.FEAR
	fear.duration = 1.0
	var before_fear := _flat_distance(enemy, player)
	enemy.apply_crowd_control(fear, player)
	await _wait(50)
	_check(enemy.is_in_state(&"Feared"), "debe huir asustado")
	_check(_flat_distance(enemy, player) > before_fear + 1.5, "se aleja del lanzador (%.2f → %.2f)" % [before_fear, _flat_distance(enemy, player)])
	await _wait(15)
	_check(not enemy.is_in_state(&"Feared"), "tras 1 s vuelve a actuar")

	# --- Caída: bajo la altura segura no pasa nada; más alto, daño verdadero + derribo ---
	player.global_position = enemy.global_position + Vector3(0, 0, 20)   # lejos: que no ataque en el aire
	await _wait(90)
	var safe := enemy.fall_safe_height()
	enemy.stats.health.refill()   # llena: que la regeneración no cambie la vida
	var hp := enemy.stats.health.current
	enemy.global_position.y += safe - 0.5
	await _land(enemy)
	_check(is_equal_approx(enemy.stats.health.current, hp) and not enemy.is_in_state(&"Knockdown"), "caída segura: sin daño")
	# Exceso bajo el mínimo (0,3 < 0,5 m): daño, pero sin derribo
	enemy.stats.health.refill()
	hp = enemy.stats.health.current
	enemy.global_position.y += safe + 0.3
	await _land(enemy)
	_check(enemy.stats.health.current < hp and not enemy.is_in_state(&"Knockdown"), "0,3 m sobre lo seguro: daño sin derribo")
	enemy.stats.health.refill()
	hp = enemy.stats.health.current
	enemy.global_position.y += safe + 3.0
	await _land(enemy)
	var expected := 3.0 * enemy.fall_damage_per_meter * enemy.stats.health.maximum
	var lost := hp - enemy.stats.health.current
	_check(absf(lost - expected) < expected * 0.15, "caída de 3 m sobre lo seguro: ~%.1f de daño (%.1f)" % [expected, lost])
	_check(enemy.is_in_state(&"Knockdown"), "la caída con daño lo derriba")

	# --- Remate del combo: Repulsión solo si el objetivo no tiene postura ---
	await _wait(120)   # que se levante del derribo por caída
	var finisher: AttackData = preload("res://data/attacks/basic_finisher.tres")
	enemy.stats.poise.refill()
	enemy.hurtbox.receive_hit(DamageInfo.create(finisher, 1.0), player)
	await _wait(2)
	_check(not enemy.is_in_state(&"Displaced"), "con postura el remate no repele")
	await _wait(80)
	enemy.stats.poise.reduce(enemy.stats.poise.current)   # sin postura: vulnerable
	await _wait(2)
	enemy.hurtbox.receive_hit(DamageInfo.create(finisher, 1.0), player)
	await _wait(2)
	_check(enemy.is_in_state(&"Displaced"), "sin postura el remate lo repele")
	enemy.stats.poise.refill()

	# --- Provocación (al jugador): camina hacia el lanzador y lo ataca solo, sin input ---
	await _wait(120)   # que se levante
	enemy.stats.health.refill()
	player.stats.stamina.refill()
	player.global_position = enemy.global_position + Vector3(0, 0, 5)
	await _wait(2)
	var taunt := CrowdControl.new()
	taunt.type = CrowdControl.Type.TAUNT
	taunt.duration = 3.0
	_check(player.apply_crowd_control(taunt, enemy), "la provocación debe aplicarse")
	await _wait(2)
	_check(player.is_in_state(&"Taunted"), "el jugador queda provocado")
	var enemy_hp := enemy.stats.health.current
	var attacked := false
	for i in 170:
		await physics_frame
		attacked = attacked or player.is_in_state(&"Attack")
	_check(attacked, "el provocado ataca al lanzador")
	_check(enemy.stats.health.current < enemy_hp, "los golpes llegan al lanzador")
	await _wait(150)   # termina la provocación (y el combo en curso)
	for i in 120:   # el bandido puede seguir pegándole (retroceso): esperar a que se recupere
		if not player.is_taunted() and player.is_in_state(&"Move"):
			break
		await physics_frame
	_check(not player.is_taunted() and player.is_in_state(&"Move"), "al terminar vuelve al control normal (%s)" % player.state_machine.current_state.name)

	if _errors.is_empty():
		print("SMOKE OK: control de masas funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


## Espera a que deje el suelo y vuelva a tocarlo (máx. 3 s), más 2 frames.
func _land(character: Character) -> void:
	for i in 180:
		await physics_frame
		if i > 5 and character.is_on_floor():
			break
	await _wait(2)


func _flat_distance(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x, a.global_position.z).distance_to(Vector2(b.global_position.x, b.global_position.z))


func _wait(physics_frames: int) -> void:
	for i in physics_frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
