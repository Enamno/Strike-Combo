## Tests de la calidad automática: cuándo baja, cuándo sube y cuándo no hace nada.
extends "res://tests/test_case.gd"


## Simula segundos a cierto FPS y tiempo de tarjeta; devuelve la suma de cambios pedidos.
func _simulate(auto: AutoQuality, seconds: float, fps: float, gpu_ms: float) -> int:
	var total := 0
	for i in roundi(seconds * fps):
		total += auto.update(1.0 / fps, gpu_ms)
	return total


func test_baja_si_la_tarjeta_no_alcanza() -> void:
	assert_true(_simulate(AutoQuality.new(), 5.0, 40.0, 24.0) <= -1, "40 FPS con la tarjeta llena: baja")


func test_no_baja_si_frena_el_procesador() -> void:
	assert_eq(_simulate(AutoQuality.new(), 10.0, 40.0, 5.0), 0, "la tarjeta está libre: bajar no ayudaría")


func test_un_tiron_corto_no_cambia_nada() -> void:
	var auto := AutoQuality.new()
	assert_eq(_simulate(auto, 1.2, 40.0, 24.0) + _simulate(auto, 3.0, 60.0, 13.0), 0, "un tirón no baja la calidad")


func test_sube_solo_si_sobra_tarjeta() -> void:
	assert_eq(_simulate(AutoQuality.new(), 20.0, 60.0, 13.0), 0, "60 FPS justos: se queda igual")
	assert_true(_simulate(AutoQuality.new(), 20.0, 60.0, 5.0) >= 1, "60 FPS con holgura: sube")


func test_espera_mas_si_subir_salio_mal() -> void:
	var auto := AutoQuality.new()
	assert_eq(_simulate(auto, 7.2, 60.0, 5.0), 1, "sube")
	assert_eq(_simulate(auto, 3.2, 40.0, 24.0), -1, "salió mal: baja")
	assert_eq(_simulate(auto, 8.0, 60.0, 5.0), 0, "no reintenta tan pronto")
