## Prueba de humo de las opciones gráficas: O abre el menú (pausa), cada nivel cambia pasto,
## sombras y resolución, y la elección queda guardada.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_graphics_menu.gd
extends SceneTree

const TEST_SETTINGS := "user://graphics_test.cfg"

var _errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# En tiempo de ejecución: no pisar las preferencias reales del jugador
	var quality_script: GDScript = load("res://src/core/graphics/graphics_quality.gd")
	quality_script.settings_path = TEST_SETTINGS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	var village: Node = load("res://scenes/levels/village.tscn").instantiate()
	root.add_child(village)
	var menu: GraphicsMenu = village.get_node("Hud/GraphicsMenu")
	var sun: DirectionalLight3D = village.get_node("Sun")
	var cell: MultiMeshInstance3D = village.get_node("Grass").get_child(0)
	await _wait(5)
	_check(menu.quality.level == GraphicsQuality.Level.AUTO, "parte en Automática")

	_press("graphics_menu")
	await _wait(2)
	_check(menu.visible and paused, "O abre el menú y pausa")
	menu._buttons[GraphicsQuality.Level.HIGH].pressed.emit()
	var high_shadows := sun.directional_shadow_max_distance
	_check(cell.multimesh.visible_instance_count == cell.multimesh.instance_count, "Alta: todo el pasto")
	menu._buttons[GraphicsQuality.Level.LOW].pressed.emit()
	_check(sun.directional_shadow_max_distance < high_shadows, "Baja: sombras más cercanas")
	_check(cell.multimesh.visible_instance_count < cell.multimesh.instance_count, "Baja: menos pasto")
	_check(root.scaling_3d_scale < 1.0, "Baja: menor resolución 3D")
	_press("graphics_menu")
	await _wait(2)
	_check(not menu.visible and not paused, "O cierra y quita la pausa")

	village.free()
	village = load("res://scenes/levels/village.tscn").instantiate()
	root.add_child(village)
	await _wait(3)
	_check(village.get_node("Hud/GraphicsMenu").quality.level == GraphicsQuality.Level.LOW, "recuerda el nivel elegido")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))

	if _errors.is_empty():
		print("SMOKE OK: opciones gráficas (menú, niveles y guardado)")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
