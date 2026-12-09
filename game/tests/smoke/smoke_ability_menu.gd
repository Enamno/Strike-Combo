## Prueba de humo del menú de habilidades: K lo abre (pausa), pestañas Activas/Pasivas,
## elegir y equipar con clic o tecla 1-4, K lo cierra.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_ability_menu.gd
extends SceneTree

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	var menu: AbilityMenu = arena.get_node("Hud/AbilityMenu")
	await _wait(10)
	player.abilities.equip_active(0, null)

	_press("ability_menu")
	await _wait(2)
	_check(menu.visible, "K abre el menú")
	_check(paused, "el juego se pausa")
	_check(menu._tabs.get_tab_count() == 2, "pestañas Activas y Pasivas")
	var screen := menu.get_viewport_rect().size
	_check(menu.size.is_equal_approx(screen), "el menú cubre la pantalla (%s vs %s)" % [menu.size, screen])
	var panel := menu._tabs.get_parent().get_parent().get_parent().get_parent() as Control   # body > root > margin > panel
	var panel_center := panel.global_position + panel.size / 2.0
	_check(panel_center.distance_to(screen / 2.0) < 2.0, "el panel queda centrado (%s vs %s)" % [panel_center, screen / 2.0])

	var energy := load("res://data/abilities/intelligence/energy_strike.tres") as AbilityData
	var list: VBoxContainer = menu._tabs.get_node("Activas/List")
	var found := false
	for child in list.get_children():
		if child is Button and child.text.strip_edges() == energy.display_name:
			found = true
			child.pressed.emit()
	_check(found, "el golpe de energía aparece en Activas")
	_check(menu._selected == energy, "al hacer clic queda elegida")

	_press("ability_3")
	await _wait(2)
	_check(player.abilities.get_active(2) == energy, "la tecla 3 la equipa en el espacio 3")
	_check(player.state_machine.current_state.name != &"Cast", "con el menú abierto la tecla no lanza")

	menu._on_equip_pressed()
	_check(player.abilities.find_slot(energy) == 2, "Equipar no la duplica")

	_press("ability_menu")
	await _wait(2)
	_check(not menu.visible and not paused, "K lo cierra y quita la pausa")

	if _errors.is_empty():
		print("SMOKE OK: menú de habilidades funcionando")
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
