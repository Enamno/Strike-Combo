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


func test_golpe_de_energia_cargado() -> void:
	var ability := load("res://data/abilities/intelligence/energy_strike.tres") as EnergyStrike
	assert_true(ability != null, "energy_strike.tres carga")
	assert_eq(ability.cost_resource, AbilityData.CostResource.MANA, "cuesta maná")
	assert_eq(ability.cost_amount, 20.0, "20 de maná")


func test_armas_tienen_categoria() -> void:
	assert_eq((load("res://data/weapons/sword.tres") as HandItemData).category, Category.SWORD, "espada")
	assert_eq((load("res://data/weapons/greatsword.tres") as HandItemData).category, Category.GREATSWORD, "mandoble")
	assert_eq((load("res://data/weapons/wooden_shield.tres") as HandItemData).category, Category.SHIELD, "escudo")
	assert_eq((load("res://data/weapons/fists.tres") as HandItemData).category, Category.UNARMED, "puños")
