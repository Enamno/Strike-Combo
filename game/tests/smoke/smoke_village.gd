## Prueba de humo del pueblo: el jugador camina por la calle principal y puede entrar
## por la puerta de cada edificio, pero no atravesar la pared de atrás.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_village.gd
extends SceneTree

const BUILDINGS := 6

var _errors: Array[String] = []


func _initialize() -> void:
	var village: Node = load("res://scenes/levels/village.tscn").instantiate()
	root.add_child(village)
	_run.call_deferred(village)


func _run(village: Node) -> void:
	var player: Player = village.get_node("Player")
	await _wait(20)
	_check(player.is_on_floor(), "el jugador aparece sobre el suelo")
	var start := player.global_position
	Input.action_press("move_forward")
	await _wait(60)
	Input.action_release("move_forward")
	_check(player.global_position.z < start.z - 1.0, "avanza por la calle hacia la plaza")

	var buildings := village.get_node("Buildings").get_children()
	_check(buildings.size() == BUILDINGS, "hay %d edificios" % BUILDINGS)
	for building: BlockoutBuilding in buildings:
		var half := building.size.z / 2.0
		var forward := building.global_basis.z
		var motion := forward * 4.0
		var front := Transform3D(player.global_basis, building.to_global(Vector3(0.0, 0.1, half + 2.0)))
		var back := Transform3D(player.global_basis, building.to_global(Vector3(0.0, 0.1, -half - 2.0)))
		_check(not player.test_move(front, -motion), "%s: se entra por la puerta" % building.title)
		_check(player.test_move(back, motion), "%s: la pared de atrás bloquea" % building.title)

	var grass: GrassField = village.get_node("Grass")
	_check(grass.get_child_count() > 0, "hay pasto")
	for point: Vector2 in [Vector2(0, 40), Vector2(0, 0), Vector2(0, -24), Vector2(-10, 24), Vector2(34, 44)]:
		_check(grass.is_blocked(point), "sin pasto en %s" % point)
	_check(not grass.is_blocked(Vector2(50, 0)), "crece pasto en el terreno libre")

	if _errors.is_empty():
		print("SMOKE OK: pueblo recorrible y edificios con entrada")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
