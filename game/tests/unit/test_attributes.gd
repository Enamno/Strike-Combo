## Tests de Attributes (estadísticas derivadas) y StatFormulas.
extends "res://tests/test_case.gd"


func _maxed() -> Attributes:
	var a := Attributes.new()
	a.strength = 80; a.dexterity = 80; a.constitution = 80
	a.intelligence = 80; a.wisdom = 80; a.charisma = 80
	return a


func test_valores_base() -> void:
	var a := Attributes.new()
	assert_almost_eq(a.physical_damage(), 10.0, 0.001, "daño físico")
	assert_almost_eq(a.crit_chance(), 0.0, 0.001, "prob. crítico")
	assert_almost_eq(a.crit_damage(), 1.5, 0.001, "daño crítico")
	assert_almost_eq(a.attack_speed(), 10.0, 0.001, "vel. ataque")
	assert_almost_eq(a.attack_speed_multiplier(), 1.0, 0.001, "vel. ataque x")
	assert_almost_eq(a.move_speed(), 40.0, 0.001, "vel. movimiento")
	assert_almost_eq(a.move_speed_multiplier(), 1.0, 0.001, "vel. movimiento x")
	assert_almost_eq(a.max_health(), 100.0, 0.001, "salud")
	assert_almost_eq(a.max_posture(), 50.0, 0.001, "postura")
	assert_almost_eq(a.max_mana(), 100.0, 0.001, "maná")
	assert_almost_eq(a.stamina_regen(), 35.0, 0.001, "esperanza")


func test_valores_con_80_puntos_de_atributo() -> void:
	var a := _maxed()
	assert_almost_eq(a.physical_damage(), 30.0, 0.001, "daño físico")
	assert_almost_eq(a.crit_chance(), 0.5, 0.001, "prob. crítico")
	assert_almost_eq(a.crit_damage(), 2.0, 0.001, "daño crítico")
	assert_almost_eq(a.attack_speed(), 30.0, 0.001, "vel. ataque")
	assert_almost_eq(a.attack_speed_multiplier(), 3.0, 0.001, "vel. ataque x")
	assert_almost_eq(a.move_speed(), 60.0, 0.001, "vel. movimiento")
	assert_almost_eq(a.move_speed_multiplier(), 1.5, 0.001, "vel. movimiento x")
	assert_almost_eq(a.physical_penetration(), 20.0, 0.001, "penetración")
	assert_almost_eq(a.evade_distance(), 4.5, 0.001, "evasión")
	assert_almost_eq(a.max_health(), 300.0, 0.001, "salud")
	assert_almost_eq(a.max_posture(), 150.0, 0.001, "postura")
	assert_almost_eq(a.health_regen(), 3.0, 0.001, "regen vida")
	assert_almost_eq(a.cooldown_reduction(), 100.0, 0.001, "enfriamiento")
	assert_almost_eq(a.mana_regen(), 3.0, 0.001, "regen maná")
	assert_almost_eq(a.tenacity(), 100.0, 0.001, "tenacidad")
	assert_almost_eq(a.posture_regen(), 45.0, 0.001, "valor")
	assert_almost_eq(a.stamina_regen(), 105.0, 0.001, "esperanza")


func test_puntos_fuera_de_rango_se_limitan() -> void:
	var a := Attributes.new()
	a.strength = 200
	assert_almost_eq(a.physical_damage(), 30.0, 0.001, "atributo máximo 80 puntos")


func test_ataque_igual_a_defensa_hace_la_mitad() -> void:
	assert_almost_eq(StatFormulas.mitigate(10.0, 10.0), 5.0)


func test_penetracion_resta_defensa() -> void:
	assert_almost_eq(StatFormulas.mitigate(10.0, 30.0, 20.0), 5.0, 0.001, "30 − 20 = 10")
	assert_almost_eq(StatFormulas.mitigate(10.0, 5.0, 20.0), 10.0, 0.001, "defensa no baja de 0")


func test_rendimiento_decreciente() -> void:
	assert_almost_eq(StatFormulas.diminish(60.0, 0.0), 60.0)
	assert_almost_eq(StatFormulas.diminish(60.0, 100.0), 30.0)
	assert_almost_eq(StatFormulas.diminish(60.0, 200.0), 20.0)


func test_golpe_usa_atributos_y_bono_del_arma() -> void:
	var stats := StatsComponent.new()
	stats.attributes = Attributes.new()
	stats.attributes.strength = 40   # = 10 puntos por estadística
	stats.data = load("res://data/stats/player_stats.tres")
	stats.setup()
	stats.set_equipment_points({&"physical_damage": 5})
	var info := stats.roll_damage(AttackData.new())   # sin Destreza: 0 % de crítico
	assert_almost_eq(info.amount, 25.0, 0.001, "20 daño físico + 5 puntos del arma")
	assert_almost_eq(info.penetration, 10.0, 0.001, "penetración por Fuerza")
	assert_false(info.is_critical, "sin Destreza no hay crítico")
	stats.free()


func test_modificador_simetrico_del_equipo() -> void:
	assert_almost_eq(StatFormulas.equipment(20.0, 20.0), 40.0, 0.001, "+20 duplica")
	assert_almost_eq(StatFormulas.equipment(20.0, -20.0), 10.0, 0.001, "−20 reduce a la mitad")


func test_orden_del_dano_equipo_y_critico_al_final() -> void:
	var stats := StatsComponent.new()
	stats.attributes = Attributes.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.setup()
	stats.set_equipment_points({&"physical_damage": 10})   # arma + equipo, ya sumados
	var info := stats.roll_damage(null)
	assert_almost_eq(info.amount, 20.0, 0.001, "10 base + 10 de arma y equipo")
	info.crit_multiplier = 1.5
	info.amount *= 1.2   # % de habilidad / pasiva antes del crítico
	info.apply_critical()
	assert_almost_eq(info.amount, 36.0, 0.001, "20 × 1,2 × 1,5: el crítico va al final")
	stats.free()


func test_puntos_de_equipo_valen_como_puntos_de_nivel() -> void:
	var stats := StatsComponent.new()
	stats.attributes = Attributes.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.setup()
	stats.set_equipment_points({&"max_health": 2, &"attack_speed": -1})
	assert_almost_eq(stats.attributes.max_health(), 120.0, 0.001, "+2 puntos = +20 de salud")
	assert_almost_eq(stats.health.maximum, 120.0, 0.001, "el máximo del pool se actualiza")
	assert_almost_eq(stats.health.current, 120.0, 0.001, "si estaba lleno, sigue lleno")
	assert_almost_eq(stats.attributes.attack_speed(), 100.0 / 11.0, 0.001, "−1: 10² / (10 + 1)")
	stats.free()


func test_atributos_no_se_comparten_entre_personajes() -> void:
	var shared := Attributes.new()
	var a := StatsComponent.new()
	var b := StatsComponent.new()
	for s in [a, b]:
		s.attributes = shared
		s.data = load("res://data/stats/player_stats.tres")
		s.setup()
	a.set_equipment_points({&"physical_damage": 4})
	assert_almost_eq(b.attributes.physical_damage(), 10.0, 0.001, "el equipo de A no afecta a B")
	a.free()
	b.free()


func test_armas_cumplen_su_presupuesto() -> void:
	# Presupuesto: 1 mano cuerpo a cuerpo 4; 2 manos el doble (docs/Balance - Sheet2.pdf)
	var budgets := {"sword": 4, "greatsword": 8, "wooden_shield": 4}
	for weapon in budgets:
		var data: EquipmentData = load("res://data/weapons/%s.tres" % weapon)
		var total := 0
		for stat in data.stat_points:
			total += data.stat_points[stat]
		assert_eq(total, budgets[weapon], "%s suma su presupuesto" % weapon)


func test_inspector_muestra_estadisticas_calculadas() -> void:
	var a := Attributes.new()
	a.strength = 16   # = 4 puntos por estadística
	assert_almost_eq(a.get("fue_calc_daño_físico"), 14.0, 0.001, "daño físico en el inspector")
	assert_almost_eq(a.get("fue_calc_penetración_física"), 4.0, 0.001, "penetración en Fuerza")
	a.dexterity = 16
	assert_almost_eq(a.get("des_calc_prob_crítico_%"), 10.0, 0.001, "prob. crítico (Destreza) en %")
	var names := a.get_property_list().map(func(p: Dictionary) -> String: return p.name)
	assert_true("car_calc_esperanza_stamina_s" in names, "las 24 estadísticas aparecen en la lista")


func test_atributo_sube_de_4_en_4() -> void:
	var a := Attributes.new()
	a.strength = 6
	assert_eq(a.strength, 4, "se ajusta al múltiplo de 4 inferior")
	assert_eq(a.effective_points(&"physical_damage"), 1, "4 puntos de atributo = +1 en cada estadística")
	assert_eq(a.effective_points(&"physical_penetration"), 1, "sube las 4 estadísticas a la vez")


func test_estadistica_suelta_sube_de_1_en_1() -> void:
	var a := Attributes.new()
	a.set_stat_points(&"physical_damage", 3)
	assert_almost_eq(a.physical_damage(), 13.0, 0.001, "3 puntos sueltos en daño físico")
	assert_almost_eq(a.physical_armor(), 10.0, 0.001, "no afecta a las otras estadísticas")
	a.strength = 8
	assert_almost_eq(a.physical_damage(), 15.0, 0.001, "atributo (2) + sueltos (3), misma fórmula")


func test_tope_20_por_estadistica() -> void:
	var a := Attributes.new()
	a.strength = 60   # 15 por estadística
	a.set_stat_points(&"physical_damage", 10)
	assert_eq(a.get_stat_points(&"physical_damage"), 5, "solo caben 5 sueltos sobre los 15 del atributo")
	assert_eq(a.effective_points(&"physical_damage"), 20, "15 + 5 = 20")
	a.strength = 80
	assert_eq(a.strength, 60, "con una estadística al máximo el atributo ya no sube")


func test_sueltos_limitan_el_atributo() -> void:
	var a := Attributes.new()
	a.set_stat_points(&"physical_penetration", 10)
	a.strength = 80
	assert_eq(a.strength, 40, "10 sueltos en penetración: Fuerza llega solo a 40 (10 por estadística)")
	assert_eq(a.effective_points(&"physical_penetration"), 20, "penetración al máximo")
	assert_eq(a.effective_points(&"physical_damage"), 10, "las demás suben con el atributo")


func test_inspector_muestra_total_de_la_estadistica() -> void:
	var a := Attributes.new()
	a.strength = 8
	assert_eq(a.get("fue_pts_daño_físico"), 2, "al subir el atributo la estadística sube sola")
	a.set("fue_pts_daño_físico", 5)
	assert_eq(a.get_stat_points(&"physical_damage"), 3, "5 en total = 2 del atributo + 3 sueltos")
	a.set("fue_pts_daño_físico", 0)
	assert_eq(a.get("fue_pts_daño_físico"), 2, "no baja de lo que aporta el atributo")

func test_puntos_gastados() -> void:
	var a := Attributes.new()
	a.strength = 8
	a.set_stat_points(&"max_health", 3)
	assert_eq(a.total_points(), 11, "8 de atributo + 3 sueltos")
	assert_eq(a.get("nivel_equivalente"), 3, "11 puntos ≈ 3 niveles de 4")


func test_inspector_edita_puntos_no_calculadas() -> void:
	var a := Attributes.new()
	a.set("fue_pts_daño_físico", 2)
	assert_eq(a.get_stat_points(&"physical_damage"), 2, "puntos de estadística editables")
	a.set("fue_puntos", 4)
	assert_eq(a.strength, 4, "puntos de atributo editables")
	a.set("fue_calc_daño_físico", 999.0)
	assert_almost_eq(a.physical_damage(), 13.0, 0.001, "las calculadas no se pueden cambiar")
