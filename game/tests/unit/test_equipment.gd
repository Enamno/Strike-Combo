## Tests del equipamiento: totales, defensa, peso y su efecto en las stats.
extends "res://tests/test_case.gd"


func _armor(slot: EquipmentSlot.Slot, weight: float, defense: float, poise: float) -> ArmorData:
	var armor := ArmorData.new()
	armor.slot = slot
	armor.weight = weight
	armor.defense = defense
	armor.poise_bonus = poise
	return armor


func test_suma_totales() -> void:
	var items := [
		_armor(EquipmentSlot.Slot.HELMET, 4.0, 8.0, 5.0),
		_armor(EquipmentSlot.Slot.CHEST, 6.0, 12.0, 8.0),
		null,   # espacio vacío
	]
	var summary := EquipmentStats.calculate(items, 50.0)
	assert_almost_eq(summary.total_weight, 10.0, 0.001, "peso")
	assert_almost_eq(summary.total_defense, 20.0, 0.001, "defensa")
	assert_almost_eq(summary.total_poise_bonus, 13.0, 0.001, "postura")
	assert_almost_eq(summary.load_ratio, 0.2, 0.001, "carga")


func test_armas_pesan_pero_no_dan_defensa() -> void:
	var sword := load("res://data/weapons/sword.tres") as WeaponData
	var summary := EquipmentStats.calculate([sword], 50.0)
	assert_almost_eq(summary.total_weight, sword.weight, 0.001, "peso de la espada")
	assert_almost_eq(summary.total_defense, 0.0, 0.001, "sin defensa")


func test_defensa_reduce_el_dano() -> void:
	var stats := StatsComponent.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.setup()
	stats.bonus_armor = 10.0   # armadura total = 10 base + 10 del equipo
	var info := DamageInfo.create(AttackData.new(), 20.0)
	var dealt := stats.apply_damage(stats.mitigate(info))
	assert_almost_eq(dealt, 10.0, 0.001, "20² / (20 + 20)")
	assert_almost_eq(stats.health.current, 90.0, 0.001, "vida restante")
	stats.free()


func test_bonus_de_postura_mantiene_lleno() -> void:
	var config := PoolConfig.new()
	config.maximum = 50.0
	var poise := ResourcePool.new(config)
	poise.set_max_bonus(10.0)
	assert_almost_eq(poise.maximum, 60.0, 0.001, "nuevo máximo")
	assert_almost_eq(poise.current, 60.0, 0.001, "si estaba lleno, sigue lleno")


func test_equipo_inicial_del_jugador() -> void:
	var player: Player = load("res://src/entities/player/player.tscn").instantiate()
	var equipment: EquipmentComponent = player.get_node("EquipmentComponent")
	assert_true(equipment.starting_main_hand is WeaponData, "espada en la derecha")
	assert_true(equipment.starting_off_hand is ShieldData, "escudo en la izquierda")
	var slots := {}
	for armor in equipment.starting_armor:
		assert_false(slots.has(armor.slot), "dos piezas en el mismo espacio: %s" % armor.display_name)
		slots[armor.slot] = true
	assert_eq(slots.size(), 5, "5 piezas de armadura")
	player.free()


# --- Reglas de las manos ------------------------------------------------------

const MAIN := EquipmentSlot.Slot.MAIN_HAND
const OFF := EquipmentSlot.Slot.OFF_HAND
const SWORD := preload("res://data/weapons/sword.tres")
const SHIELD := preload("res://data/weapons/wooden_shield.tres")
const GREATSWORD := preload("res://data/weapons/greatsword.tres")


func _with_equipment(test: Callable) -> void:
	var equipment := EquipmentComponent.new()   # sin stats ni sockets: solo reglas
	test.call(equipment)
	equipment.free()


func test_todo_es_opcional() -> void:
	_with_equipment(func(eq: EquipmentComponent) -> void:
		assert_true(eq.is_empty(MAIN) and eq.is_empty(OFF), "empieza vacío")
		eq.equip(SWORD)
		eq.unequip(MAIN)
		assert_true(eq.is_empty(MAIN), "se puede quitar el arma"))


func test_dos_armas_de_una_mano() -> void:
	_with_equipment(func(eq: EquipmentComponent) -> void:
		assert_true(eq.equip(SWORD, MAIN), "espada en la derecha")
		assert_true(eq.equip(SWORD, OFF), "espada en la izquierda")
		assert_eq(eq.get_item(MAIN), SWORD, "sigue en la derecha"))


func test_dos_manos_libera_la_izquierda() -> void:
	_with_equipment(func(eq: EquipmentComponent) -> void:
		eq.equip(SWORD, MAIN)
		eq.equip(SHIELD, OFF)
		eq.equip(GREATSWORD, MAIN)
		assert_true(eq.is_empty(OFF), "el mandoble quita el escudo")
		assert_true(eq.has_two_handed_weapon(), "mandoble equipado"))


func test_equipar_izquierda_quita_dos_manos() -> void:
	_with_equipment(func(eq: EquipmentComponent) -> void:
		eq.equip(GREATSWORD, MAIN)
		eq.equip(SHIELD, OFF)
		assert_true(eq.is_empty(MAIN), "el escudo quita el mandoble")
		assert_eq(eq.get_item(OFF), SHIELD, "escudo puesto"))


func test_restricciones_de_mano() -> void:
	_with_equipment(func(eq: EquipmentComponent) -> void:
		assert_false(eq.can_equip(SHIELD, MAIN), "el escudo no va en la derecha")
		assert_false(eq.can_equip(GREATSWORD, OFF), "el mandoble no va en la izquierda")
		assert_true(eq.can_equip(SWORD, OFF), "la espada sí va en la izquierda"))


# --- Piezas concretas (ItemInstance) -----------------------------------------

func test_puntos_por_nivel_segun_manos() -> void:
	var greatsword := ItemInstance.new(load("res://data/weapons/greatsword.tres"))
	var sword := ItemInstance.new(load("res://data/weapons/sword.tres"))
	var helmet := ItemInstance.new(_armor(EquipmentSlot.Slot.HELMET, 1.0, 1.0, 0.0))
	for item in [greatsword, sword, helmet]:
		item.level = 20
	assert_eq(greatsword.unspent_points(), 38, "dos manos: +2 por nivel")
	assert_eq(sword.unspent_points(), 19, "una mano: +1 por nivel")
	assert_eq(helmet.unspent_points(), 19, "armadura: +1 por nivel")


func test_repartir_puntos_suma_a_la_base() -> void:
	var item := ItemInstance.new(load("res://data/weapons/greatsword.tres"))
	assert_false(item.add_point(&"physical_damage"), "nivel 1: sin puntos")
	item.level = 2
	assert_true(item.add_point(&"physical_damage"), "pone 1 punto")
	assert_true(item.add_point(&"physical_damage"), "pone el 2º punto")
	assert_false(item.add_point(&"physical_damage"), "ya no quedan")
	assert_eq(item.points_in(&"physical_damage"), 6, "base 4 + 2")
	var summary := EquipmentStats.calculate([item], 50.0)
	assert_eq(summary.stat_points[&"physical_damage"], 6, "el resumen usa los puntos de la pieza")


func test_tope_de_20_por_stat() -> void:
	var item := ItemInstance.new(load("res://data/weapons/greatsword.tres"))
	item.level = 20
	while item.add_point(&"physical_damage"):
		pass
	assert_eq(item.points_in(&"physical_damage"), ItemInstance.MAX_STAT_POINTS, "tope 20")
	assert_eq(item.unspent_points(), 38 - 16, "sobran los puntos que no entraron")


func test_dos_piezas_iguales_con_builds_distintas() -> void:
	var data := load("res://data/weapons/sword.tres") as WeaponData
	var a := ItemInstance.new(data)
	var b := ItemInstance.new(data)
	a.level = 2
	a.add_point(&"max_health")
	assert_eq(b.points_in(&"max_health"), data.stat_points.get(&"max_health", 0), "b no cambia")
	assert_eq(data.stat_points.get(&"max_health", 0) + 1, a.points_in(&"max_health"), "a sí")
