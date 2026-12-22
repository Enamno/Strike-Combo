## Tests del equipamiento: sorteo de armaduras, puntos de las piezas y reglas de las manos.
extends "res://tests/test_case.gd"


func _armor(tier: ArmorData.Tier, attributes: Array[StringName] = [&"strength"]) -> ArmorData:
	var armor := ArmorData.new()
	armor.slot = EquipmentSlot.Slot.HELMET
	armor.tier = tier
	armor.attributes = attributes
	return armor


func _sum(points: Dictionary) -> int:
	var total := 0
	for stat in points:
		total += points[stat]
	return total


func test_sorteo_da_un_punto_neto() -> void:
	var rng := RandomNumberGenerator.new()
	for tier in [ArmorData.Tier.LIGHT, ArmorData.Tier.MEDIUM, ArmorData.Tier.HEAVY]:
		for i in 200:
			rng.seed = i
			var points := _armor(tier).roll(rng)
			assert_eq(_sum(points), 1, "1 punto neto (tier %d)" % tier)


func test_sorteo_respeta_las_reglas() -> void:
	var rng := RandomNumberGenerator.new()
	var stats := Attributes.stats_of(&"strength")
	for i in 300:
		rng.seed = i
		var points := _armor(ArmorData.Tier.HEAVY).roll(rng)
		var positives := 0
		var negatives := 0
		var positive_stats := 0
		for stat in points:
			assert_true(stats.has(stat), "solo stats del atributo")
			assert_ne(points[stat], 0, "sin stats en 0 (un stat no recibe + y − a la vez)")
			if points[stat] > 0:
				positives += points[stat]
				positive_stats += 1
			else:
				negatives -= points[stat]
		assert_eq(positives, 4, "pesada +4")
		assert_eq(negatives, 3, "pesada −3")
		assert_true(positive_stats <= ArmorData.MAX_POSITIVE_STATS, "positivos en 3 stats como mucho")


func test_casco_elige_entre_fuerza_e_inteligencia() -> void:
	var helmet := load("res://data/armor/iron_helmet.tres") as ArmorData
	var strength := Attributes.stats_of(&"strength")
	var intelligence := Attributes.stats_of(&"intelligence")
	var seen := {}
	var rng := RandomNumberGenerator.new()
	for i in 100:
		rng.seed = i
		var stats: Array = helmet.roll(rng).keys()
		var in_strength := stats.all(func(s: StringName) -> bool: return strength.has(s))
		var in_intelligence := stats.all(func(s: StringName) -> bool: return intelligence.has(s))
		assert_true(in_strength or in_intelligence, "un solo atributo por pieza")
		seen[in_strength] = true
	assert_eq(seen.size(), 2, "salen ambos atributos")


func test_la_pieza_concreta_guarda_su_sorteo() -> void:
	var instance := ItemInstance.new(_armor(ArmorData.Tier.MEDIUM))
	assert_eq(_sum(instance.rolled_points), 1, "sorteada al obtenerla")
	var summary := EquipmentStats.calculate([instance])
	assert_eq(summary.stat_points, instance.get_stat_points(), "el resumen usa el sorteo")


func test_negativos_bajan_el_stat() -> void:
	var a := Attributes.new()
	var base := a.move_speed()
	a.equipment_points = {&"move_speed": -3}
	assert_true(a.move_speed() < base, "−3 velocidad de movimiento la baja")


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
	var helmet := ItemInstance.new(_armor(ArmorData.Tier.LIGHT))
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
	var summary := EquipmentStats.calculate([item])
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
