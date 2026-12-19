## Clase base para los tests. Cada archivo en tests/unit/ extiende de esta.
## Los métodos que empiezan con "test_" se ejecutan automáticamente.
extends RefCounted

var failures: Array[String] = []


func assert_true(condition: bool, message := "se esperaba true") -> void:
	if not condition:
		failures.append(message)


func assert_false(condition: bool, message := "se esperaba false") -> void:
	assert_true(not condition, message)


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("%s (esperado: %s, obtenido: %s)" % [message, expected, actual])


func assert_ne(actual: Variant, unexpected: Variant, message := "") -> void:
	if actual == unexpected:
		failures.append("%s (no debía ser: %s)" % [message, unexpected])


func assert_almost_eq(actual: float, expected: float, tolerance := 0.001, message := "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s (esperado: %s ± %s, obtenido: %s)" % [message, expected, tolerance, actual])
