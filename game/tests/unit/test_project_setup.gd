## Verifica que la configuración base del proyecto carga correctamente.
extends "res://tests/test_case.gd"

const REQUIRED_ACTIONS := [
	"move_forward", "move_back", "move_left", "move_right",
	"jump", "sprint", "toggle_mouse", "attack_light", "block", "dodge",
]


func test_acciones_de_input_definidas() -> void:
	for action in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action), "falta la acción '%s'" % action)


func test_escena_del_jugador_carga() -> void:
	var scene: PackedScene = load("res://src/entities/player/player.tscn")
	assert_true(scene != null, "player.tscn no carga")
	var player := scene.instantiate()
	assert_true(player is Player, "la raíz de player.tscn debe ser Player")
	assert_true(player.get_node_or_null("CameraRig") is CameraRig, "falta CameraRig")
	var stats := player.get_node_or_null("StatsComponent") as StatsComponent
	assert_true(stats != null and stats.data != null, "falta StatsComponent con datos")
	player.free()


func test_escena_principal_carga() -> void:
	var main_path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_true(load(main_path) is PackedScene, "la escena principal no carga")
