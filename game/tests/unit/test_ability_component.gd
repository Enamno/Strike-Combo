## Tests de AbilityComponent: espacios, enfriamientos, costos y requisitos de arma.
extends "res://tests/test_case.gd"


func _make_component() -> AbilityComponent:
	var stats := StatsComponent.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.attributes = Attributes.new()
	var component := AbilityComponent.new()
	component.stats = stats
	component.add_child(stats)
	stats.setup()
	return component


func _make_ability(resource := AbilityData.CostResource.MANA, amount := 30.0) -> AbilityData:
	var ability := AbilityData.new()
	ability.display_name = "Prueba"
	ability.cost_resource = resource
	ability.cost_amount = amount
	ability.cooldown = 5.0
	return ability


func test_activa_en_espacio_y_pasiva_aparte() -> void:
	var c := _make_component()
	var passive := _make_ability()
	passive.kind = AbilityData.Kind.PASSIVE
	assert_true(c.equip_active(0, _make_ability()), "activa en el espacio 1")
	assert_false(c.equip_active(1, passive), "una pasiva no va en un espacio activo")
	assert_false(c.equip_active(4, _make_ability()), "solo hay 4 espacios")
	assert_true(c.equip_passive(passive), "pasiva en su espacio")
	assert_false(c.equip_passive(_make_ability()), "una activa no va en el espacio pasivo")
	c.free()


func test_costo_y_enfriamiento() -> void:
	var c := _make_component()
	c.equip_active(0, _make_ability())
	assert_true(c.can_use(0), "lista para usar")
	var mana := c.stats.mana.current
	assert_true(c.pay_cost(0), "paga")
	assert_eq(c.stats.mana.current, mana - 30.0, "gasta 30 de maná")
	c.start_cooldown(0)
	assert_false(c.can_use(0), "en enfriamiento")
	c._physics_process(5.0)
	assert_true(c.can_use(0), "termina el enfriamiento")
	c.free()


func test_sin_recurso_no_se_usa() -> void:
	var c := _make_component()
	c.equip_active(0, _make_ability(AbilityData.CostResource.MANA, 1000.0))
	assert_false(c.can_use(0), "no alcanza el maná")
	c.equip_active(1, _make_ability(AbilityData.CostResource.HEALTH, c.stats.health.current))
	assert_false(c.can_use(1), "pagar con vida nunca mata")
	c.free()


func test_requisito_de_arma_sin_equipo() -> void:
	var c := _make_component()
	var ability := _make_ability(AbilityData.CostResource.NONE, 0.0)
	ability.required_categories = [HandItemData.Category.STAFF]
	c.equip_active(0, ability)
	assert_false(c.can_use(0), "a puños no cumple 'bastón'")
	ability.required_categories = [HandItemData.Category.UNARMED]
	assert_true(c.can_use(0), "a puños cumple 'sin arma'")
	c.free()


func test_mover_no_duplica_ni_reinicia_enfriamiento() -> void:
	var c := _make_component()
	var ability := _make_ability()
	c.equip_active(0, ability)
	c.start_cooldown(0)
	c.equip_active(2, ability)
	assert_eq(c.get_active(0), null, "se movió: ya no está en el espacio 1")
	assert_eq(c.find_slot(ability), 2, "ahora está en el espacio 3")
	assert_true(c.get_cooldown_remaining(2) > 0.0, "moverla no reinicia el enfriamiento")
	c.free()


func test_catalogo_incluye_golpe_de_energia() -> void:
	var actives := AbilityLibrary.load_kind(AbilityData.Kind.ACTIVE)
	var names := actives.map(func(a: AbilityData) -> String: return a.display_name)
	assert_true("Golpe de energía" in names, "el catálogo carga data/abilities/")
	assert_true(AbilityLibrary.load_kind(AbilityData.Kind.PASSIVE).all(func(a: AbilityData) -> bool: return a.is_passive()), "pasivas filtradas")


func test_coste_mixto_paga_ambos() -> void:
	var c := _make_component()
	var ability := _make_ability(AbilityData.CostResource.STAMINA, 6.0)
	ability.extra_cost_resource = AbilityData.CostResource.MANA
	ability.extra_cost_amount = 6.0
	c.equip_active(0, ability)
	var stamina := c.stats.stamina.current
	var mana := c.stats.mana.current
	assert_true(c.pay_cost(0), "paga")
	assert_eq(c.stats.stamina.current, stamina - 6.0, "6 de stamina")
	assert_eq(c.stats.mana.current, mana - 6.0, "6 de maná")
	ability.extra_cost_amount = 1000.0
	assert_false(c.can_pay(ability), "si falta uno de los dos, no se usa")
	c.free()
