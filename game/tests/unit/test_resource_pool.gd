## Tests de ResourcePool: gasto, regeneración, sobregiro y agotamiento.
extends "res://tests/test_case.gd"


func _make_stamina() -> ResourcePool:
	var config := PoolConfig.new()
	config.maximum = 100.0
	config.regen_rate = 10.0
	config.regen_delay = 1.0
	config.allow_overdraw = true
	config.overdraw_limit = 30.0
	config.exhausts = true
	config.exhaustion_recover_ratio = 0.3
	config.exhausted_regen_multiplier = 0.5
	return ResourcePool.new(config)


func test_empieza_lleno() -> void:
	var pool := _make_stamina()
	assert_almost_eq(pool.current, 100.0)


func test_gastar_reduce() -> void:
	var pool := _make_stamina()
	assert_true(pool.spend(20.0), "debería poder gastar")
	assert_almost_eq(pool.current, 80.0)


func test_no_regenera_durante_el_retraso() -> void:
	var pool := _make_stamina()
	pool.spend(50.0)
	pool.tick(0.5)
	assert_almost_eq(pool.current, 50.0, 0.001, "no debe regenerar antes del delay")


func test_regenera_despues_del_retraso() -> void:
	var pool := _make_stamina()
	pool.spend(50.0)
	pool.tick(1.0)   # consume el delay
	pool.tick(1.0)   # 1 s regenerando a 10/s
	assert_almost_eq(pool.current, 60.0)


func test_no_supera_el_maximo() -> void:
	var pool := _make_stamina()
	pool.restore(500.0)
	assert_almost_eq(pool.current, 100.0)


func test_sobregiro_permite_quedar_negativo() -> void:
	var pool := _make_stamina()
	pool.spend(90.0)
	assert_true(pool.spend(25.0), "con sobregiro, 10 de stamina alcanza para iniciar la acción")
	assert_almost_eq(pool.current, -15.0)


func test_sobregiro_respeta_el_limite() -> void:
	var pool := _make_stamina()
	pool.spend(99.0)
	pool.spend(500.0)
	assert_almost_eq(pool.current, -30.0)


func test_agotado_no_puede_gastar() -> void:
	var pool := _make_stamina()
	pool.spend(100.0)
	assert_true(pool.is_exhausted, "debería quedar agotado")
	assert_false(pool.spend(1.0), "agotado no puede gastar")


func test_agotado_regenera_mas_lento() -> void:
	var pool := _make_stamina()
	pool.spend(100.0)        # queda en 0 y agotado
	pool.tick(1.0)           # delay
	pool.tick(1.0)           # 10/s * 0.5
	assert_almost_eq(pool.current, 5.0)


func test_sale_del_agotamiento_al_umbral() -> void:
	var pool := _make_stamina()
	pool.spend(100.0)
	pool.restore(29.0)
	assert_true(pool.is_exhausted, "bajo el 30% sigue agotado")
	pool.restore(1.0)
	assert_false(pool.is_exhausted, "al 30% se recupera")


func test_sin_sobregiro_exige_el_costo_completo() -> void:
	var config := PoolConfig.new()
	config.maximum = 100.0
	var mana := ResourcePool.new(config)
	mana.spend(80.0)
	assert_false(mana.spend(30.0), "solo quedan 20")
	assert_almost_eq(mana.current, 20.0, 0.001, "un gasto fallido no debe descontar")


func test_datos_del_jugador_cargan() -> void:
	var data := load("res://data/stats/player_stats.tres") as StatsData
	assert_true(data != null, "player_stats.tres no carga")
	assert_true(data.stamina.allow_overdraw, "la stamina del jugador debe permitir sobregiro")
