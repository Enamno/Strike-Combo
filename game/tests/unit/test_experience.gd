## Tests de la experiencia: rango del monstruo, curva de las piezas, forja y reparto por participación.
extends "res://tests/test_case.gd"


func test_curva_exponencial() -> void:
	assert_almost_eq(ItemInstance.experience_to_next(1), 100.0, 0.01, "1→2: 10 comunes")
	assert_true(ItemInstance.experience_to_next(19) > 2000.0, "19→20 pide dedicación")
	assert_true(ItemInstance.experience_to_next(10) > ItemInstance.experience_to_next(9), "crece")


func test_lista_para_forjar_y_forja() -> void:
	var item := ItemInstance.new(load("res://data/weapons/sword.tres"))
	item.add_experience(60.0)
	assert_false(item.is_ready_to_forge(), "aún no completa el nivel")
	assert_false(item.forge(), "no se forja sin completar")
	item.add_experience(500.0)
	assert_almost_eq(item.experience, 100.0, 0.01, "se detiene en el tope del nivel")
	assert_true(item.is_ready_to_forge(), "lista para forjar")
	assert_true(item.forge(), "forja")
	assert_eq(item.level, 2, "sube a nivel 2")
	assert_almost_eq(item.experience, 0.0, 0.01, "empieza el nivel de cero")


func test_nivel_maximo_no_acumula() -> void:
	var item := ItemInstance.new(load("res://data/weapons/sword.tres"))
	item.level = ItemInstance.MAX_LEVEL
	item.add_experience(1000.0)
	assert_almost_eq(item.experience, 0.0, 0.01, "nivel 20: sin experiencia")
	assert_false(item.is_ready_to_forge(), "nivel 20: no se forja")


func test_rango_define_la_experiencia() -> void:
	assert_true(MonsterRank.experience(MonsterRank.Rank.WORLD_BOSS) > MonsterRank.experience(MonsterRank.Rank.BOSS), "jefe de mundo > jefe")
	assert_almost_eq(MonsterRank.experience(MonsterRank.Rank.COMMON), 10.0, 0.01, "común")


func test_reparto_por_participacion() -> void:
	var a := Node.new()
	var b := Node.new()
	var tracker := ContributionTracker.new()
	tracker.record(a, EquipmentSlot.Slot.MAIN_HAND, 30.0)
	tracker.record(a, ContributionTracker.ARMOR, 10.0)
	tracker.record(b, EquipmentSlot.Slot.MAIN_HAND, 60.0)
	var shares := tracker.distribute(100.0)
	assert_almost_eq(shares[a][EquipmentSlot.Slot.MAIN_HAND], 30.0, 0.01, "arma de A: 30%")
	assert_almost_eq(shares[a][ContributionTracker.ARMOR], 10.0, 0.01, "armaduras de A: 10%")
	assert_almost_eq(shares[b][EquipmentSlot.Slot.MAIN_HAND], 60.0, 0.01, "B: 60%")
	a.free()
	b.free()


func test_sin_participacion_no_reparte() -> void:
	assert_true(ContributionTracker.new().distribute(100.0).is_empty(), "nadie participó")


# --- Nivel del personaje ------------------------------------------------------

func test_personaje_sube_solo_de_nivel() -> void:
	var progress := CharacterLevel.new()
	progress.add_experience(CharacterLevel.experience_to_next(1) + 5.0)
	assert_eq(progress.level, 2, "sube sin forjar")
	assert_almost_eq(progress.experience, 5.0, 0.01, "lo que sobra pasa al siguiente nivel")
	progress.add_experience(1_000_000.0)
	assert_eq(progress.level, CharacterLevel.MAX_LEVEL, "varios niveles de una vez, hasta el 40")
	assert_almost_eq(progress.experience, 0.0, 0.01, "en el nivel máximo no acumula")


func test_puntos_por_nivel() -> void:
	var progress := CharacterLevel.new()
	progress.level = CharacterLevel.MAX_LEVEL
	assert_eq(progress.total_points(), 160, "nivel 40: 160 puntos")
	var attributes := Attributes.new()
	attributes.strength = 80
	assert_eq(progress.unspent_points(attributes), 80, "quedan 80 por repartir")


func test_casillas_de_combo_por_nivel() -> void:
	var progress := CharacterLevel.new()
	assert_eq(progress.combo_slots(), 3, "nivel 1: 3 casillas")
	progress.level = 19
	assert_eq(progress.combo_slots(), 3, "nivel 19: aún 3")
	progress.level = 20
	assert_eq(progress.combo_slots(), 4, "nivel 20: 4.ª casilla")
	progress.level = 39
	assert_eq(progress.combo_slots(), 4, "nivel 39: aún 4")
	progress.level = 40
	assert_eq(progress.combo_slots(), 5, "nivel 40: 5.ª casilla")
