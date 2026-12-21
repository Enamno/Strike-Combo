## Tests de la secuencia de combo (una o dos armas) y de la elección del bloqueo.
extends "res://tests/test_case.gd"

const MAIN := EquipmentSlot.Slot.MAIN_HAND
const OFF := EquipmentSlot.Slot.OFF_HAND
const SWORD := preload("res://data/weapons/sword.tres")
const SHIELD := preload("res://data/weapons/wooden_shield.tres")
const GREATSWORD := preload("res://data/weapons/greatsword.tres")
const UNARMED := preload("res://data/blocks/unarmed_block.tres")


func _hands(steps: Array[Dictionary]) -> Array:
	return steps.map(func(step: Dictionary) -> int: return step.hand)


# --- Combo -------------------------------------------------------------------

func test_un_arma_usa_su_combo() -> void:
	var steps := ComboSequence.build(SWORD, null)
	assert_eq(steps.size(), 3, "3 golpes de espada")
	assert_eq(_hands(steps), [MAIN, MAIN, MAIN], "todos con la derecha")
	var finisher: AttackData = steps[2].attack
	assert_eq(finisher.motion, AttackData.Motion.OVERHEAD, "el remate es vertical")
	assert_eq(finisher.combo_window, 0.0, "el remate no encadena")
	assert_eq(finisher.crowd_control.type, CrowdControl.Type.KNOCKBACK, "el remate aplica Repulsión")


func test_arma_solo_en_la_izquierda() -> void:
	var steps := ComboSequence.build(null, SWORD)
	assert_eq(_hands(steps), [OFF, OFF, OFF], "ataca con la izquierda")


func test_dos_armas_la_izquierda_remata() -> void:
	var steps := ComboSequence.build(SWORD, SWORD)
	assert_eq(_hands(steps), [MAIN, MAIN, OFF], "la derecha da los golpes y la izquierda remata")
	assert_eq(steps[1].attack, SWORD.combo[1], "2.º golpe: revés de la derecha")
	assert_eq(steps[-1].attack.combo_window, 0.0, "termina en el golpe final")


func test_espada_y_escudo_remata_con_empujon() -> void:
	var steps := ComboSequence.build(SWORD, SHIELD)
	assert_eq(_hands(steps), [MAIN, MAIN, OFF], "tajo y revés con la espada, remate con el escudo")
	var bash: AttackData = steps[-1].attack
	assert_eq(bash, SHIELD.finisher, "el remate es el empujón de escudo")
	assert_true(bash.is_finisher(), "el empujón es un remate")
	assert_eq(bash.crowd_control.type, CrowdControl.Type.KNOCKBACK, "el empujón aplica Repulsión")
	assert_true(bash.damage_multiplier < 1.0 and bash.posture_multiplier > 1.0, "poco daño, mucha postura")


func test_remates_que_lanzan() -> void:
	var spin: AttackData = GREATSWORD.combo[-1]
	assert_eq(GREATSWORD.combo.size(), 3, "mandoble: 3 golpes")
	assert_eq(spin.motion, AttackData.Motion.SPIN, "el remate del mandoble es un giro de 360°")
	assert_eq(spin.crowd_control.type, CrowdControl.Type.LAUNCH, "el giro lanza al aire")
	var fists: WeaponData = preload("res://data/weapons/fists.tres")
	var uppercut: AttackData = fists.combo[-1]
	assert_eq(uppercut.motion, AttackData.Motion.UPPERCUT, "los puños rematan con gancho ascendente")
	assert_eq(uppercut.crowd_control.type, CrowdControl.Type.LAUNCH, "el gancho ascendente lanza al aire")


func test_build_sin_armas_devuelve_vacio() -> void:
	assert_true(ComboSequence.build(null, null).is_empty(), "build() solo arma combos de armas")


const FISTS := preload("res://data/weapons/fists.tres")


func test_punos_alternan_manos() -> void:
	var steps := ComboSequence.build_unarmed(FISTS, null)
	assert_eq(_hands(steps), [MAIN, OFF, MAIN], "directo D, directo I, gancho ascendente D")
	assert_eq(steps[2].attack.motion, AttackData.Motion.UPPERCUT, "el remate es un gancho ascendente")


func test_punos_con_escudo_rematan_con_empujon() -> void:
	var steps := ComboSequence.build_unarmed(FISTS, SHIELD)
	assert_eq(_hands(steps), [MAIN, MAIN, OFF], "directo, directo con la derecha y empujón de escudo")
	assert_eq(steps[-1].attack, SHIELD.finisher, "remata el escudo")


# --- Bloqueo -----------------------------------------------------------------

func _equipment() -> EquipmentComponent:
	var equipment := EquipmentComponent.new()
	equipment.unarmed_block = UNARMED
	return equipment


func test_sin_armas_bloquea_con_los_brazos() -> void:
	var eq := _equipment()
	assert_eq(eq.get_block_stats(), UNARMED, "bloqueo sin armas")
	eq.free()


func test_escudo_es_el_mejor_bloqueo() -> void:
	var eq := _equipment()
	eq.equip(SWORD, MAIN)
	eq.equip(SHIELD, OFF)
	assert_eq(eq.get_block_stats(), SHIELD.block, "usa el escudo")
	eq.free()


func test_arma_bloquea_mejor_que_sin_armas() -> void:
	var eq := _equipment()
	eq.equip(GREATSWORD, MAIN)
	assert_eq(eq.get_block_stats(), GREATSWORD.block, "usa el mandoble")
	assert_true(GREATSWORD.block.damage_reduction > UNARMED.damage_reduction, "absorbe más que los brazos")
	eq.free()


# --- Combos armados con golpes sueltos ---------------------------------------

const SLASH := preload("res://data/attacks/basic_slash.tres")
const BACKHAND := preload("res://data/attacks/basic_backhand.tres")
const FINISHER := preload("res://data/attacks/basic_finisher.tres")
const SPIN := preload("res://data/attacks/greatsword_spin.tres")


func test_reglas_del_combo() -> void:
	assert_eq(ComboLoadout.validate([SLASH, BACKHAND, FINISHER], 3), "", "3 golpes con remate al final")
	assert_eq(ComboLoadout.validate([FINISHER], 3), "", "un remate solo vale")
	assert_ne(ComboLoadout.validate([], 3), "", "vacío no vale")
	assert_ne(ComboLoadout.validate([SLASH, BACKHAND], 3), "", "sin remate no vale")
	assert_ne(ComboLoadout.validate([SLASH, FINISHER, BACKHAND], 3), "", "nada después del remate")
	assert_ne(ComboLoadout.validate([FINISHER, SPIN], 3), "", "solo un remate (el segundo iría después)")
	assert_ne(ComboLoadout.validate([SLASH, BACKHAND, SLASH, FINISHER], 3), "", "4 golpes no caben en 3 casillas")
	assert_eq(ComboLoadout.validate([SLASH, BACKHAND, SLASH, FINISHER], 4), "", "con la 4.ª casilla sí")
	assert_ne(ComboLoadout.validate([SLASH, null, FINISHER], 3), "", "sin casillas vacías en medio")


func test_combo_propio_reemplaza_al_basico() -> void:
	var loadout := ComboLoadout.new()
	var medium := HandItemData.WeightClass.MEDIUM
	assert_ne(loadout.set_combo(SWORD, [SLASH, BACKHAND], 3), "", "rechaza un combo sin remate")
	assert_eq(loadout.get_combo(SWORD), SWORD.combo, "rechazado: sigue el básico")
	assert_ne(loadout.set_combo(SWORD, [BACKHAND, SPIN], 3), "", "el giro aún no se sabe para armas medias")
	assert_true(loadout.learn_hit(medium, SPIN), "un maestro enseña el giro para armas medias")
	assert_false(loadout.learn_hit(medium, SPIN), "ya se sabía")
	assert_eq(loadout.set_combo(SWORD, [BACKHAND, SPIN], 3), "", "ahora acepta revés + giro")
	var steps := ComboSequence.build(SWORD, null, loadout)
	assert_eq(steps.map(func(s: Dictionary) -> AttackData: return s.attack), [BACKHAND, SPIN], "usa el combo propio")
	assert_eq(ComboSequence.build(GREATSWORD, null, loadout).size(), 3, "las pesadas siguen con su básico")
	loadout.clear_combo(medium)
	assert_eq(ComboSequence.build(SWORD, null, loadout).size(), 3, "al borrarlo vuelve al básico")


func test_clases_de_peso() -> void:
	assert_eq(SWORD.weight_class(), HandItemData.WeightClass.MEDIUM, "espada: media")
	assert_eq(GREATSWORD.weight_class(), HandItemData.WeightClass.HEAVY, "espadón: pesada")
	var fists: WeaponData = preload("res://data/weapons/fists.tres")
	assert_eq(fists.weight_class(), HandItemData.WeightClass.LIGHT, "puños: ligera")
	var bow := WeaponData.new()
	bow.category = HandItemData.Category.BOW
	assert_false(ComboLoadout.has_combo(bow), "las de alcance no tienen combo")
	assert_ne(ComboLoadout.new().set_combo(bow, [FINISHER], 3), "", "no se les arma combo")
	for category in HandItemData.Category.values():
		assert_true(HandItemData.WEIGHT_CLASSES.has(category), "toda categoría tiene clase: %s" % HandItemData.Category.keys()[category])
