## Tests del control de masas: duración con tenacidad y Rencor, potencia, duros/suaves.
extends "res://tests/test_case.gd"


func _control(type: CrowdControl.Type, duration: float, strength := 0.0) -> CrowdControl:
	var control := CrowdControl.new()
	control.type = type
	control.duration = duration
	control.strength = strength
	return control


func test_base_sin_rencor_ni_tenacidad() -> void:
	assert_almost_eq(_control(CrowdControl.Type.STUN, 1.0).effective_duration(10.0, 0.0), 1.0, 0.001, "1 s")


func test_tenacidad_reduce_la_duracion() -> void:
	assert_almost_eq(_control(CrowdControl.Type.STUN, 1.0).effective_duration(10.0, 100.0), 0.5, 0.001, "tenacidad 100 = mitad")


func test_retroceso_ignora_la_tenacidad() -> void:
	assert_almost_eq(_control(CrowdControl.Type.FLINCH, 1.0).effective_duration(10.0, 100.0), 1.0, 0.001, "retroceso igual")


func test_rencor_escala_duracion_si_no_hay_potencia() -> void:
	assert_almost_eq(_control(CrowdControl.Type.STUN, 1.0).effective_duration(20.0, 0.0), 2.0, 0.001, "Rencor 20 = doble")


func test_rencor_escala_potencia_y_no_duracion() -> void:
	var slow := _control(CrowdControl.Type.SLOW, 3.0, 30.0)
	assert_almost_eq(slow.effective_strength(20.0), 60.0, 0.001, "potencia ×2")
	assert_almost_eq(slow.effective_duration(20.0, 0.0), 3.0, 0.001, "duración fija")


func test_duros_y_suaves() -> void:
	assert_true(_control(CrowdControl.Type.LAUNCH, 1.0).is_hard(), "levantamiento es duro")
	assert_false(_control(CrowdControl.Type.ROOT, 1.0).is_hard(), "inmovilización es suave")
