## Efectos temporales: Furia, Piel de hierro, Rompeguardias (ActiveEffects + StatsComponent).
extends "res://tests/test_case.gd"


func _make_stats() -> StatsComponent:
	var stats := StatsComponent.new()
	stats.data = load("res://data/stats/player_stats.tres")
	stats.attributes = Attributes.new()
	stats.setup()
	return stats


func _fury() -> StatusEffect:
	return (load("res://data/abilities/strength/fury.tres") as BuffAbility).effect


func test_furia_sube_dano_y_dano_recibido() -> void:
	var stats := _make_stats()
	var base := stats.roll_damage(null).amount
	stats.effects.apply(_fury(), 10.0)
	var info := stats.roll_damage(null)
	if not info.is_critical:
		assert_almost_eq(info.amount, base * 1.3, 0.001, "+30% con Amabilidad 10")
	var before := stats.health.current
	stats.apply_damage(10.0)
	assert_almost_eq(before - stats.health.current, 12.0, 0.001, "recibe +20%")
	stats.free()


func test_amabilidad_escala_la_potencia() -> void:
	var effects := ActiveEffects.new()
	effects.apply(_fury(), 20.0)
	assert_almost_eq(effects.damage_multiplier(), 1.6, 0.001, "Amabilidad 20 = doble potencia")


func test_efecto_expira() -> void:
	var effects := ActiveEffects.new()
	effects.apply(_fury(), 10.0)
	effects.tick(7.9)
	assert_true(effects.has(_fury()), "sigue activo antes de 8 s")
	effects.tick(0.2)
	assert_false(effects.has(_fury()), "termina a los 8 s")
	assert_eq(effects.damage_multiplier(), 1.0, "sin efectos = ×1")


func test_reaplicar_renueva_sin_acumular() -> void:
	var effects := ActiveEffects.new()
	effects.apply(_fury(), 10.0)
	effects.tick(5.0)
	effects.apply(_fury(), 10.0)
	assert_almost_eq(effects.get_remaining(_fury()), 8.0, 0.001, "duración renovada")
	assert_almost_eq(effects.damage_multiplier(), 1.3, 0.001, "no se acumula")


func test_piel_de_hierro() -> void:
	var stats := _make_stats()
	var armor := stats.get_physical_armor()
	var skin := (load("res://data/abilities/strength/iron_skin.tres") as BuffAbility).effect
	stats.effects.apply(skin, 10.0)
	assert_almost_eq(stats.get_physical_armor(), armor * 1.5, 0.001, "+50% armadura")
	var posture := stats.poise.current
	stats.apply_damage(10.0, 2.0)
	assert_eq(stats.poise.current, posture, "no pierde postura")
	stats.free()


func test_rompeguardias_solo_primer_golpe_basico() -> void:
	var stats := _make_stats()
	var breaker := (load("res://data/abilities/strength/guard_breaker.tres") as BuffAbility).effect
	stats.effects.apply(breaker, 10.0)
	assert_false(stats.roll_damage(null).ignores_block, "una habilidad no lo gasta")
	assert_true(stats.roll_damage(AttackData.new()).ignores_block, "el golpe básico atraviesa")
	assert_false(stats.roll_damage(AttackData.new()).ignores_block, "solo uno")
	assert_false(stats.effects.has(breaker), "se consume")
	stats.free()


func test_fuentes_distintas_se_acumulan() -> void:
	var effects := ActiveEffects.new()
	var ally_a := RefCounted.new()
	var ally_b := RefCounted.new()
	effects.apply(_fury(), 10.0, ally_a)
	effects.apply(_fury(), 10.0, ally_b)
	assert_eq(effects.count(_fury()), 2, "una entrada por fuente")
	assert_almost_eq(effects.damage_multiplier(), 1.6, 0.001, "30% + 30%")
	effects.apply(_fury(), 10.0, ally_a)
	assert_eq(effects.count(_fury()), 2, "la misma fuente renueva, no suma")
	effects.tick(8.1)
	assert_false(effects.has(_fury()), "cada una expira por su cuenta")


func test_escudo_absorbe_y_se_agota() -> void:
	var stats := _make_stats()
	var shield := (load("res://data/abilities/constitution/flesh_shield.tres") as BuffAbility).effect
	stats.effects.apply(shield, 10.0)
	var health := stats.health.current
	stats.apply_damage(20.0)
	assert_eq(stats.health.current, health, "el escudo absorbe 20 de 30")
	stats.apply_damage(20.0)
	assert_almost_eq(stats.health.current, health - 10.0, 0.001, "pasan 10")
	assert_false(stats.effects.has(shield), "escudo agotado = efecto terminado")
	stats.free()


func test_regeneracion_cura_en_combate() -> void:
	var stats := _make_stats()
	var regen := (load("res://data/abilities/constitution/regeneration.tres") as BuffAbility).effect
	stats.health.reduce(50.0)
	stats.effects.apply(regen, 10.0)
	var health := stats.health.current
	for i in 60:
		stats.mark_in_combat()   # sin la regeneración normal (fuera de combate)
		stats._physics_process(0.1)
	assert_almost_eq(stats.health.current, health + 30.0, 0.5, "30 de vida en 6 s")
	stats.free()
