## Tests de AttackTimeline (fases del golpe y ventana de combo) y de los datos de la espada.
extends "res://tests/test_case.gd"

const Phase := AttackTimeline.Phase


func _make_attack() -> AttackData:
	var attack := AttackData.new()
	attack.startup_time = 0.2
	attack.active_time = 0.1
	attack.recovery_time = 0.4
	attack.combo_window = 0.2
	return attack


func test_fases_en_orden() -> void:
	var timeline := AttackTimeline.new(_make_attack())
	assert_eq(timeline.phase, Phase.STARTUP, "empieza en startup")
	timeline.advance(0.25)
	assert_eq(timeline.phase, Phase.ACTIVE, "a los 0.25 s está activo")
	timeline.advance(0.1)
	assert_eq(timeline.phase, Phase.RECOVERY, "a los 0.35 s está en recuperación")
	timeline.advance(0.4)
	assert_true(timeline.is_finished(), "a los 0.75 s terminó")


func test_ignora_input_durante_startup() -> void:
	var timeline := AttackTimeline.new(_make_attack())
	timeline.advance(0.1)
	assert_false(timeline.accepts_buffered_input(), "presionar en startup no cuenta (anti-spam)")


func test_guarda_input_en_fase_activa() -> void:
	var timeline := AttackTimeline.new(_make_attack())
	timeline.advance(0.25)
	assert_true(timeline.accepts_buffered_input())


func test_ventana_de_combo() -> void:
	var timeline := AttackTimeline.new(_make_attack())
	timeline.advance(0.35)   # 0.05 s dentro de la recuperación
	assert_true(timeline.is_in_combo_window(), "ventana abierta")
	timeline.advance(0.2)    # 0.25 s dentro de la recuperación
	assert_false(timeline.is_in_combo_window(), "ventana cerrada")
	assert_false(timeline.accepts_buffered_input(), "ya no guarda input")


func test_esquiva_solo_cancela_la_recuperacion() -> void:
	var timeline := AttackTimeline.new(_make_attack())
	timeline.advance(0.25)
	assert_false(timeline.can_cancel_into_dodge(), "no se cancela el golpe activo")
	timeline.advance(0.1)
	assert_true(timeline.can_cancel_into_dodge(), "sí la recuperación")


func test_espada_tiene_combo_de_tres() -> void:
	var sword := load("res://data/weapons/sword.tres") as WeaponData
	assert_true(sword != null, "sword.tres no carga")
	assert_eq(sword.combo.size(), 3, "golpes en el combo")
	assert_eq(sword.combo[2].combo_window, 0.0, "el último golpe no encadena")
