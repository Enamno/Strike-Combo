## Tests de Attributes (estadísticas derivadas) y StatFormulas.
extends "res://tests/test_case.gd"


func _maxed() -> Attributes:
	var a := Attributes.new()
	a.strength = 20; a.dexterity = 20; a.constitution = 20
	a.intelligence = 20; a.wisdom = 20; a.charisma = 20
	return a


func test_valores_base() -> void:
	var a := Attributes.new()
	assert_almost_eq(a.physical_damage(), 10.0, 0.001, "daño físico")
	assert_almost_eq(a.crit_chance(), 0.0, 0.001, "prob. crítico")
	assert_almost_eq(a.crit_damage(), 1.5, 0.001, "daño crítico")
	assert_almost_eq(a.attack_speed(), 1.0, 0.001, "vel. ataque")
	assert_almost_eq(a.max_health(), 100.0, 0.001, "salud")
	assert_almost_eq(a.max_posture(), 50.0, 0.001, "postura")
	assert_almost_eq(a.max_mana(), 100.0, 0.001, "maná")
	assert_almost_eq(a.stamina_regen(), 35.0, 0.001, "esperanza")


func test_valores_con_20_puntos() -> void:
	var a := _maxed()
	assert_almost_eq(a.physical_damage(), 30.0, 0.001, "daño físico")
	assert_almost_eq(a.crit_chance(), 0.5, 0.001, "prob. crítico")
	assert_almost_eq(a.crit_damage(), 2.0, 0.001, "daño crítico")
	assert_almost_eq(a.attack_speed(), 3.0, 0.001, "vel. ataque")
	assert_almost_eq(a.move_speed(), 1.5, 0.001, "vel. movimiento")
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
	a.strength = 35
	assert_almost_eq(a.physical_damage(), 30.0, 0.001, "máximo 20 puntos")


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
	stats.attributes.dexterity = 10
	stats.data = load("res://data/stats/player_stats.tres")
	stats.setup()
	var info := stats.roll_damage(AttackData.new(), 5.0)   # sin Fuerza: 0 % de crítico
	assert_almost_eq(info.amount, 15.0, 0.001, "10 daño físico + 5 del arma")
	assert_almost_eq(info.penetration, 10.0, 0.001, "penetración por Destreza")
	assert_false(info.is_critical, "sin Fuerza no hay crítico")
	stats.free()


func test_inspector_muestra_estadisticas_calculadas() -> void:
	var a := Attributes.new()
	a.strength = 4
	assert_almost_eq(a.get("fue_daño_físico"), 14.0, 0.001, "daño físico en el inspector")
	assert_almost_eq(a.get("fue_prob_crítico_%"), 10.0, 0.001, "prob. crítico en %")
	var names := a.get_property_list().map(func(p: Dictionary) -> String: return p.name)
	assert_true("car_esperanza_stamina_s" in names, "las 24 estadísticas aparecen en la lista")
