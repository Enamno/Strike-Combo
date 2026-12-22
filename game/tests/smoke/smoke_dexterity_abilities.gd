## Prueba de humo de las habilidades y pasivas de Destreza contra el Bandido (IA calmada).
## Uso: godot --headless --path game --script res://tests/smoke/smoke_dexterity_abilities.gd
extends SceneTree

const DIR := "res://data/abilities/dexterity/"

var _errors: Array[String] = []
var _player: Player
var _bandit: Enemy
var _hits: Array[float] = []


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
	_bandit.hurtbox.hit_received.connect(func(_i, _s, damage, _b): _hits.append(damage))
	await _wait(15)

	# --- Ráfaga de cortes: 5 golpes ---
	await _prepare(Vector3(0, 0, -1.6))
	await _cast("blade_flurry", 70)
	_check(_hits.size() == 5, "Ráfaga: 5 golpes (%d)" % _hits.size())

	# --- Estocada perforante: más daño que un golpe normal por ignorar armadura ---
	await _prepare(Vector3(0, 0, -1.8))
	await _cast("piercing_thrust", 40)
	var normal_hit := StatFormulas.mitigate(_player.stats.get_attack_power(), _bandit.stats.get_physical_armor(),
			_player.stats.attributes.physical_penetration())
	_check(_hits.size() == 1 and _hits[0] > normal_hit, "Estocada ignora armadura %s > %.2f" % [_hits, normal_hit])

	# --- Tajo a los tendones: daño + ralentiza ---
	await _prepare(Vector3(0, 0, -1.6))
	await _cast("hamstring", 30)
	_check(_hits.size() == 1, "Tajo daña")
	_check(_bandit.get_speed_multiplier() < 0.75, "Tajo ralentiza (%.2f)" % _bandit.get_speed_multiplier())

	# --- Cuchillo arrojadizo: alcanza a 8 m ---
	await _prepare(Vector3(0, 0, -8.0))
	await _cast("throwing_knife", 60)
	_check(_hits.size() == 1, "el cuchillo golpea a 8 m")

	# --- Paso sombrío: 6 m sin detenerse ni golpear ---
	await _prepare(Vector3(8, 0, 0))   # Bandido a un lado
	var start := _player.global_position
	await _cast("shadow_step", 30)
	var moved := start.distance_to(_player.global_position)
	_check(absf(moved - 6.0) < 0.3, "Paso sombrío recorre 6 m (%.2f)" % moved)

	# --- Salto atrás y corte: golpea delante y se aleja 4 m ---
	await _prepare(Vector3(0, 0, -1.6))
	start = _player.global_position
	await _cast("leap_back_slash", 30)
	_check(_hits.size() == 1, "Salto atrás: corta al de enfrente")
	moved = start.distance_to(_player.global_position)
	_check(absf(moved - 4.0) < 0.3, "Salto atrás recorre 4 m (%.2f)" % moved)
	_check(_player.global_position.z > start.z + 3.0, "salta hacia atrás (el jugador mira a -Z)")

	# --- Frenesí: +30% velocidad de ataque ---
	await _prepare(Vector3(8, 0, 0))
	await _cast("frenzy", 5)
	_check(is_equal_approx(_player.get_attack_speed_multiplier(), 1.1 * 1.3), "Frenesí +30% vel. ataque (espada: ×1,1)")

	# --- Danza esquiva: evadir gratis ---
	var evade_cost := _player.get_evade_cost()
	await _cast("evasive_dance", 5)
	_check(_player.get_evade_cost() == 0.0 and evade_cost > 0.0, "Danza esquiva: evadir gratis")

	# --- HUD: un cuadro por efecto activo (Frenesí + Danza esquiva) ---
	var icons := arena.find_children("*", "EffectIconView", true, false) \
			.filter(func(v: Control) -> bool: return v.visible)
	_check(icons.size() == 2, "HUD muestra 2 efectos (%d)" % icons.size())

	# --- Pasivas ---
	_player.stats.effects.clear()
	_player.abilities.equip_passive(load(DIR + "light_feet.tres"))
	_check(is_equal_approx(_player.get_evade_cost(), evade_cost * 0.5), "Pies ligeros: evadir a mitad de costo")
	_player.abilities.equip_passive(load(DIR + "flow.tres"))
	_player.state_machine.transition_to(&"Evade")
	await _wait(2)
	_check(is_equal_approx(_player.get_attack_speed_multiplier(), 1.1 * 1.2), "Flujo: +20% vel. ataque al evadir (espada: ×1,1)")
	_player.abilities.equip_passive(null)

	if _errors.is_empty():
		print("SMOKE OK: habilidades de Destreza funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


## Coloca al Bandido respecto del jugador (que mira hacia -Z), todo lleno y sin efectos.
func _prepare(relative: Vector3) -> void:
	await _wait(80)
	for stats in [_player.stats, _bandit.stats]:
		stats.health.refill()
		stats.stamina.refill()
		stats.poise.refill()
		stats.effects.clear()
	_player.abilities.reset_cooldowns()
	_player.state_machine.transition_to(_player.idle_state)
	_bandit._attack_cooldown_left = 30.0
	_bandit.global_position = _player.global_position + relative
	_bandit.velocity = Vector3.ZERO
	await _wait(2)
	_hits.clear()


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
