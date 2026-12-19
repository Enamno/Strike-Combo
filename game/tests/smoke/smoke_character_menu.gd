## Prueba de humo de la pantalla de personaje: C la abre (pausa), muestra nivel y puntos,
## reparte con los botones +/−, nada cambia hasta Confirmar, lo confirmado es permanente
## y sube la vida máxima. Cerrar sin confirmar descarta el borrador.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_character_menu.gd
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
	var menu: CharacterMenu = arena.get_node("Hud/CharacterMenu")
	await _wait(10)
	player.progression.level = 2   # 8 puntos
	var attributes := player.stats.attributes
	var health_before := player.stats.health.maximum

	_press("character_menu")
	await _wait(2)
	_check(menu.visible and paused, "C abre la pantalla y pausa")
	_check(menu._level_label.text.begins_with("Nivel 2"), "muestra el nivel (%s)" % menu._level_label.text)
	_check(menu.allocation.remaining() == 8, "nivel 2: 8 puntos por repartir")

	# Botón + de Constitución (fila del atributo)
	var plus := _find_button(menu, "Constitución", "+")
	_check(plus != null, "hay botón + en Constitución")
	if plus:
		plus.pressed.emit()
		await _wait(2)
	_check(menu.allocation.preview.constitution == 4, "el + sube 4 en el borrador")
	_check(attributes.constitution == 0, "el original no cambia antes de confirmar")

	# Desplegar y +1 suelto en una estadística
	menu.toggle_expanded(&"constitution")
	await _wait(2)
	var stat_plus := _find_button(menu, "Salud", "+")
	_check(stat_plus != null, "al desplegar aparecen las estadísticas con +")
	if stat_plus:
		stat_plus.pressed.emit()
		await _wait(2)
	_check(menu.allocation.remaining() == 3, "quedan 3 (4 + 1 gastados)")

	menu.confirm()
	await _wait(2)
	_check(attributes.constitution == 4 and attributes.get_stat_points(&"max_health") == 1, "confirmado en los atributos reales")
	_check(player.stats.health.maximum > health_before, "sube la vida máxima (%.0f → %.0f)" % [health_before, player.stats.health.maximum])
	_check(not menu.allocation.can_remove_attribute(&"constitution"), "lo confirmado no se puede quitar")

	# Borrador sin confirmar: se descarta al cerrar
	menu.allocation.add_stat(&"max_mana")
	_press("character_menu")
	await _wait(2)
	_check(not menu.visible and not paused, "C la cierra y quita la pausa")
	_check(attributes.get_stat_points(&"max_mana") == 0, "cerrar sin confirmar descarta")
	_press("character_menu")
	await _wait(2)
	_check(menu.allocation.remaining() == 3, "al reabrir quedan los 3 sin gastar")
	_press("character_menu")
	await _wait(2)

	if _errors.is_empty():
		print("SMOKE OK: pantalla de personaje funcionando")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


## Botón con 'text' en la misma fila que una etiqueta que empieza con 'row_label'.
func _find_button(menu: CharacterMenu, row_label: String, text: String) -> Button:
	for line in menu._attribute_list.get_children():
		var matches := false
		for child in line.get_children():
			if child is Label and (child as Label).text.begins_with(row_label):
				matches = true
		if matches:
			for child in line.get_children():
				if child is Button and (child as Button).text == text:
					return child
	return null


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
