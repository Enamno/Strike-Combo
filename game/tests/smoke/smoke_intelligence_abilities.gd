## Prueba de humo de las habilidades y pasivas de Inteligencia (Bandido con la IA calmada).
## No hay orbes en el juego todavía: se usa una copia de la espada con categoría ORB.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_intelligence_abilities.gd
extends SceneTree

const DIR := "res://data/abilities/intelligence/"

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
	var sword: WeaponData = load("res://data/weapons/sword.tres")
	var orb: WeaponData = sword.duplicate()
	orb.category = HandItemData.Category.ORB

	# --- Requisito de arma: con espada no sale la Bola de fuego ---
	_player.equipment.equip(sword, EquipmentSlot.Slot.MAIN_HAND)
	await _prepare(Vector3(0, 0, -6.0))
	_player.abilities.equip_active(0, load(DIR + "fireball.tres"))
	_check(not _player.abilities.can_use(0), "Bola de fuego necesita orbe, bastón o guantes")

	# --- Onda cortante (espada): atraviesa ---
	await _cast("shockwave", 50)
	_check(_hits.size() == 1, "Onda cortante golpea con espada")

	_player.equipment.equip(orb, EquipmentSlot.Slot.MAIN_HAND)

	# --- Bola de fuego: explota ---
	await _prepare(Vector3(0, 0, -6.0))
	await _cast("fireball", 70)
	_check(_hits.size() == 1, "Bola de fuego daña al explotar")

	# --- Rayo: instantáneo a 15 m ---
	await _prepare(Vector3(0, 0, -15.0))
	await _cast("lightning", 40)
	_check(_hits.size() == 1, "Rayo alcanza a 15 m")

	# --- Nova de escarcha: daño + ralentiza ---
	await _prepare(Vector3(0, 0, 2.0))
	await _cast("frost_nova", 35)
	_check(_hits.size() == 1, "Nova daña alrededor")
	_check(_bandit.get_speed_multiplier() < 0.75, "Nova ralentiza")

	# --- Parpadeo: 8 m al instante ---
	await _prepare(Vector3(8, 0, 0))
	var start := _player.global_position
	_player.global_position = Vector3(-12, 0, 12)   # zona despejada (hay un bloque en 0, -8)
	await _wait(2)
	start = _player.global_position
	await _cast("blink", 3)
	var moved := start.distance_to(_player.global_position)
	var expected := _player.stats.attributes.move_speed() * 0.2   # 8 m con 40; el escudo (−2) lo acorta
	_check(absf(moved - expected) < 0.3, "Parpadeo recorre %.2f m (%.2f)" % [expected, moved])

	# --- Sobrecarga arcana y Barrera arcana ---
	await _prepare(Vector3(8, 0, 0))
	await _cast("arcane_surge", 3)
	_check(is_equal_approx(_player.stats.effects.magic_damage_multiplier(), 1.3), "Sobrecarga +30% daño mágico")
	await _cast("arcane_barrier", 25)
	_check(is_equal_approx(_player.stats.effects.shield_amount(), 30.0), "Barrera: escudo 30 (3 × daño mágico 10)")

	# --- Pasivas ---
	# Magia de sangre: los costos de maná se pagan con vida
	await _prepare(Vector3(8, 0, 0))
	_player.abilities.equip_passive(load(DIR + "blood_magic.tres"))
	var mana := _player.stats.mana.current
	var health := _player.stats.health.current
	await _cast("arcane_surge", 3)
	_check(_player.stats.mana.current == mana and _player.stats.health.current < health, "Magia de sangre paga con vida")

	# Hoja encantada: golpe básico + daño mágico extra
	await _prepare(Vector3(0, 0, -1.4))
	_player.equipment.equip(sword, EquipmentSlot.Slot.MAIN_HAND)
	_player.abilities.equip_passive(load(DIR + "enchanted_blade.tres"))
	_press("attack_light")
	await _wait(50)
	_check(_hits.size() == 2, "Hoja encantada: golpe + daño mágico (%d golpes)" % _hits.size())

	# Canalizador: se mueve a velocidad normal lanzando
	_player.abilities.equip_passive(load(DIR + "channeler.tres"))
	_check(is_equal_approx(_player.abilities.owner_passive().casting_move_multiplier(), 1.0), "Canalizador")

	_player.abilities.equip_passive(null)
	if _errors.is_empty():
		print("SMOKE OK: habilidades de Inteligencia funcionando")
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
