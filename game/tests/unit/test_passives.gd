## Pasivas (Fuerza, Destreza): ganchos de PassiveAbility sin escena (se llaman directo).
extends "res://tests/test_case.gd"

const DIR := "res://data/abilities/strength/"


func _basic_hit(amount := 10.0) -> DamageInfo:
	return DamageInfo.create(AttackData.new(), amount)


func test_son_pasivas() -> void:
	for name in ["momentum", "crush_posture", "bloodthirst", "executioner"]:
		var ability := load(DIR + name + ".tres") as PassiveAbility
		assert_true(ability != null and ability.is_passive(), "%s es pasiva" % name)


func test_aplastar_postura_solo_golpes_basicos() -> void:
	var passive := load(DIR + "crush_posture.tres") as PassiveAbility
	var info := _basic_hit()
	passive.modify_outgoing(info, null, null)
	assert_almost_eq(info.posture_multiplier, 1.5, 0.001, "+50% postura")
	var skill := DamageInfo.create(null, 10.0)
	passive.modify_outgoing(skill, null, null)
	assert_eq(skill.posture_multiplier, 1.0, "las habilidades no")


func test_hoja_certera_penetracion_en_golpes_basicos() -> void:
	var passive := load("res://data/abilities/dexterity/true_edge.tres") as PassiveAbility
	var info := _basic_hit()
	passive.modify_outgoing(info, null, null)
	assert_eq(info.penetration, 5.0, "+5 de penetración")
	var skill := DamageInfo.create(null, 10.0)
	passive.modify_outgoing(skill, null, null)
	assert_eq(skill.penetration, 0.0, "las habilidades no")
