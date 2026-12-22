## Tests de AbilityData: reducciones por Inteligencia y requisitos de arma.
extends "res://tests/test_case.gd"

const Category := HandItemData.Category


func _make_ability() -> AbilityData:
	var ability := AbilityData.new()
	ability.cooldown = 10.0
	ability.cast_time = 2.0
	return ability


func test_sin_inteligencia_tiempos_completos() -> void:
	var ability := _make_ability()
	var a := Attributes.new()
	assert_eq(ability.get_cooldown(a), 10.0, "enfriamiento sin reducción")
	assert_eq(ability.get_cast_time(a), 2.0, "emisión sin reducción")


func test_inteligencia_reduce_tiempos() -> void:
	var ability := _make_ability()
	var a := Attributes.new()
	a.intelligence = 80   # 20 en reducción de enfriamiento y en velocidad de emisión
	assert_true(ability.get_cooldown(a) < 10.0, "Inteligencia reduce el enfriamiento")
	assert_true(ability.get_cast_time(a) < 2.0, "Inteligencia reduce la emisión")
	assert_true(ability.get_cooldown(a) > 0.0, "nunca llega a 0")


func test_sin_requisito_sirve_con_cualquier_arma() -> void:
	var ability := _make_ability()
	assert_true(ability.allows_categories([Category.UNARMED]), "sin requisito: a puños")


func test_requisito_de_arma() -> void:
	var ability := _make_ability()
	ability.required_categories = [Category.STAFF, Category.ORB]
	assert_false(ability.allows_categories([Category.SWORD, Category.SHIELD]), "espada y escudo no sirven")
	assert_true(ability.allows_categories([Category.SWORD, Category.ORB]), "un orbe en cualquier mano sirve")


func test_dano_magico_usa_defensa_magica() -> void:
	var target := StatsComponent.new()
	target.data = load("res://data/stats/player_stats.tres")
	var a := Attributes.new()
	a.strength = 80   # mucha armadura física: no protege contra magia
	target.attributes = a
	target.setup()
	var magic := DamageInfo.create(null, 10.0)
	magic.type = DamageInfo.Type.MAGIC
	var physical := DamageInfo.create(null, 10.0)
	assert_eq(target.mitigate(magic), StatFormulas.mitigate(10.0, a.magic_defense()), "mágico contra defensa mágica")
	assert_true(target.mitigate(physical) < target.mitigate(magic), "la armadura física no frena la magia")
	target.free()


func test_multiplicador_de_dano_tras_la_armadura() -> void:
	var target := StatsComponent.new()
	target.data = load("res://data/stats/player_stats.tres")
	var a := Attributes.new()
	a.strength = 80   # mucha armadura
	target.attributes = a
	target.setup()
	var normal := DamageInfo.create(null, 10.0)
	var half := DamageInfo.create(null, 10.0)
	half.damage_scale = 0.5
	assert_almost_eq(target.mitigate(half), target.mitigate(normal) * 0.5, 0.001,
			"×0,5 vale la mitad de un golpe normal aunque haya armadura")
	target.free()


func test_golpe_de_energia_cargado() -> void:
	var ability := load("res://data/abilities/intelligence/energy_strike.tres") as AreaAbility
	assert_true(ability != null, "energy_strike.tres carga")
	assert_eq(ability.cost_resource, AbilityData.CostResource.MANA, "cuesta maná")
	assert_eq(ability.cost_amount, 12.0, "12 de maná")


func test_armas_tienen_categoria() -> void:
	assert_eq((load("res://data/weapons/sword.tres") as HandItemData).category, Category.SWORD, "espada")
	assert_eq((load("res://data/weapons/greatsword.tres") as HandItemData).category, Category.GREATSWORD, "mandoble")
	assert_eq((load("res://data/weapons/wooden_shield.tres") as HandItemData).category, Category.SHIELD, "escudo")
	assert_eq((load("res://data/weapons/fists.tres") as HandItemData).category, Category.UNARMED, "puños")


# --- Balance (eficiencia) -----------------------------------------------------------

func test_eficiencia_de_referencia_es_1() -> void:
	# Tabla de alcances: daño = coste, enfriamiento 6, emisión 0,6.
	for percent in [120.0, 100.0, 80.0, 60.0]:
		var e := AbilityBalance.efficiency(percent, AbilityBalance.Target.UNDIRECTED, percent / 10.0, 6.0, 0.6)
		assert_almost_eq(e, 1.0, 0.001, "referencia %d%%" % percent)


func test_objetivo_multiplica_la_eficiencia() -> void:
	var e := AbilityBalance.efficiency(60.0, AbilityBalance.Target.DIRECTED, 6.0, 6.0, 0.6)
	assert_almost_eq(e, 1.2, 0.001, "dirigido ×1,2")
	e = AbilityBalance.efficiency(60.0, AbilityBalance.Target.DIRECTED, 7.2, 6.0, 0.6)
	assert_almost_eq(e, 1.0, 0.001, "subiendo el coste vuelve a 1")


func test_mas_barata_exige_mas_enfriamiento() -> void:
	var e := AbilityBalance.efficiency(60.0, AbilityBalance.Target.UNDIRECTED, 3.0, 12.0, 0.6)
	assert_almost_eq(e, 1.0, 0.001, "mitad de coste con el doble de enfriamiento")


func test_componentes_se_suman() -> void:
	var ability := AbilityData.new()
	ability.cost_resource = AbilityData.CostResource.STAMINA
	ability.cost_amount = 12.0
	ability.cooldown = 6.0
	ability.cast_time = 0.6
	ability.offense_percent = 50.0
	ability.control_percent = 40.0
	ability.mobility_percent = 30.0
	assert_almost_eq(ability.efficiency(), 1.0, 0.001, "50 + 40 + 30 = 120")
	assert_true(AbilityBalance.is_balanced(ability.efficiency()), "dentro del margen")


func test_gratis_es_infinita() -> void:
	var e := AbilityBalance.efficiency(100.0, AbilityBalance.Target.UNDIRECTED, 0.0, 6.0, 0.6)
	assert_true(is_inf(e), "sin coste = desbalanceada")


# --- Daño escalado y descripción ------------------------------------------------------

func _stats_with(attributes: Attributes) -> StatsComponent:
	var stats := StatsComponent.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.attributes = attributes
	stats.setup()
	return stats


func test_dano_escala_con_la_estadistica() -> void:
	var ability := AreaAbility.new()
	ability.offense_percent = 120.0
	var stats := _stats_with(Attributes.new())   # daño físico 10
	var value: Array = ability.get_scaled_values(stats)["daño"]
	assert_almost_eq(value[0], 12.0, 0.001, "120% de 10")
	stats.set_equipment_points({&"physical_damage": 5})
	value = ability.get_scaled_values(stats)["daño"]
	assert_almost_eq(value[0], 18.0, 0.001, "120% de (10 + 5 puntos del arma)")
	stats.free()


func test_descripcion_muestra_valor_y_porcentaje() -> void:
	var ability := AreaAbility.new()
	ability.offense_percent = 120.0
	ability.description = "Inflige {daño} de daño."
	var stats := _stats_with(Attributes.new())
	var text := ability.describe(stats)
	assert_true(text.contains("]12[/color]"), "muestra 12")
	assert_true(text.contains('hint="120%|daño físico"'), "el % va en el globo")
	assert_false(text.contains("{daño}"), "no queda el marcador")
	stats.free()


func test_sin_dano_no_tiene_valores() -> void:
	var ability := AreaAbility.new()
	ability.damage_kind = AreaAbility.DamageKind.NONE
	var stats := _stats_with(Attributes.new())
	assert_true(ability.get_scaled_values(stats).is_empty(), "Grito de guerra no escala daño")
	stats.free()


func test_coste_mixto_se_suma() -> void:
	var ability := AbilityData.new()
	ability.cost_resource = AbilityData.CostResource.STAMINA
	ability.cost_amount = 6.0
	ability.extra_cost_resource = AbilityData.CostResource.MANA
	ability.extra_cost_amount = 6.0
	ability.cooldown = 6.0
	ability.cast_time = 0.6
	ability.offense_percent = 120.0
	assert_eq(ability.get_costs().size(), 2, "dos costos")
	assert_almost_eq(ability.efficiency(), 1.0, 0.001, "6 + 6 = 12 para 120%")


## Toda habilidad activa del juego debe quedar balanceada (E ≈ 1).
func test_todas_las_habilidades_balanceadas() -> void:
	for ability in AbilityLibrary.load_kind(AbilityData.Kind.ACTIVE):
		assert_true(AbilityBalance.is_balanced(ability.efficiency()),
			"%s: eficiencia %.2f" % [ability.display_name, ability.efficiency()])
