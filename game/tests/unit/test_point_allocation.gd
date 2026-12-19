## Tests del reparto de puntos de nivel (borrador hasta confirmar; lo confirmado es permanente).
extends "res://tests/test_case.gd"


func test_atributo_de_a_4_y_estadistica_de_a_1() -> void:
	var attributes := Attributes.new()
	var draft := PointAllocation.new(attributes, 8)
	assert_true(draft.add_attribute(&"strength"), "+4 a Fuerza")
	assert_eq(draft.preview.strength, 4, "el borrador sube")
	assert_eq(attributes.strength, 0, "el original no cambia hasta confirmar")
	assert_true(draft.add_stat(&"max_health"), "+1 a salud")
	assert_eq(draft.remaining(), 3, "quedan 3")
	assert_false(draft.add_attribute(&"dexterity"), "no alcanza para otro atributo (necesita 4)")


func test_deshacer_solo_lo_del_borrador() -> void:
	var attributes := Attributes.new()
	attributes.strength = 8
	attributes.set_stat_points(&"max_health", 2)
	var draft := PointAllocation.new(attributes, 4)
	assert_false(draft.remove_attribute(&"strength"), "lo confirmado no se quita")
	assert_false(draft.remove_stat(&"max_health"), "los sueltos confirmados tampoco")
	draft.add_attribute(&"strength")
	assert_true(draft.remove_attribute(&"strength"), "lo del borrador sí se deshace")
	assert_eq(draft.remaining(), 4, "devuelve los puntos")


func test_tope_de_20_por_estadistica() -> void:
	var attributes := Attributes.new()
	attributes.set_stat_points(&"physical_damage", 18)
	var draft := PointAllocation.new(attributes, 40)
	assert_true(draft.add_attribute(&"strength"), "Fuerza 4: daño físico 19")
	assert_true(draft.add_attribute(&"strength"), "Fuerza 8: daño físico 20")
	assert_false(draft.add_attribute(&"strength"), "daño físico pasaría de 20")
	assert_false(draft.add_stat(&"physical_damage"), "daño físico ya en 20")
	assert_true(draft.add_stat(&"physical_armor"), "otra estadística sí")


func test_confirmar_es_permanente() -> void:
	var attributes := Attributes.new()
	var draft := PointAllocation.new(attributes, 8)
	draft.add_attribute(&"constitution")
	draft.add_stat(&"crit_chance")
	draft.confirm()
	assert_eq(attributes.constitution, 4, "Constitución confirmada")
	assert_eq(attributes.get_stat_points(&"crit_chance"), 1, "suelto confirmado")
	assert_eq(draft.remaining(), 3, "quedan 3 tras confirmar 5")
	assert_false(draft.remove_attribute(&"constitution"), "ya no se puede deshacer")


func test_descartar() -> void:
	var attributes := Attributes.new()
	var draft := PointAllocation.new(attributes, 4)
	draft.add_stat(&"max_mana")
	draft.discard()
	assert_eq(draft.remaining(), 4, "descartar devuelve todo")
	assert_eq(attributes.get_stat_points(&"max_mana"), 0, "y no toca el original")
