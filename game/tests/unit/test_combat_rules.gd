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


func test_dos_armas_alternan_manos() -> void:
	var steps := ComboSequence.build(SWORD, SWORD)
	assert_eq(_hands(steps), [MAIN, OFF, MAIN], "D, I y remate con la derecha (3 golpes en total)")
	assert_eq(steps[1].attack, SWORD.combo[1], "la izquierda da el 2.º golpe del combo (revés)")
	assert_eq(steps[-1].attack.combo_window, 0.0, "termina en el golpe final")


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
	var steps := ComboSequence.build_unarmed(FISTS, true)
	assert_eq(_hands(steps), [MAIN, OFF, MAIN], "directo D, directo I, gancho ascendente D")
	assert_eq(steps[2].attack.motion, AttackData.Motion.UPPERCUT, "el remate es un gancho ascendente")


func test_con_escudo_solo_golpea_la_derecha() -> void:
	var steps := ComboSequence.build_unarmed(FISTS, false)
	assert_eq(_hands(steps), [MAIN, MAIN, MAIN], "la izquierda sostiene el escudo")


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
