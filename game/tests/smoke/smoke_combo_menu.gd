## Prueba de humo del editor de combos: J lo abre (pausa), muestra el arma y sus golpes,
## rechaza combos inválidos, intercambia casillas, guarda y el ataque usa el combo nuevo.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_combo_menu.gd
extends SceneTree

const SLASH := preload("res://data/attacks/basic_slash.tres")
const BACKHAND := preload("res://data/attacks/basic_backhand.tres")
const FINISHER := preload("res://data/attacks/basic_finisher.tres")
const BASH := preload("res://data/attacks/shield_bash.tres")   # el jugador de la arena lleva escudo

var _errors: Array[String] = []


func _initialize() -> void:
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()
	arena.get_node("Player/StatsComponent").attributes = Attributes.new()
	root.add_child(arena)
	_run.call_deferred(arena)


func _run(arena: Node) -> void:
	var player: Player = arena.get_node("Player")
	var menu: ComboMenu = arena.get_node("Hud/ComboMenu")
	await _wait(10)
	var weapon := player.equipment.get_item(EquipmentSlot.Slot.MAIN_HAND) as WeaponData
	_check(weapon != null and weapon.combo.has(FINISHER), "el jugador lleva un arma con el combo básico (%s)" % weapon)

	_press("combo_menu")
	await _wait(2)
	_check(menu.visible and paused, "J abre el editor y pausa")
	_check(menu._weapon == weapon, "edita el arma de la mano derecha")
	_check(menu._draft == [SLASH, BACKHAND, BASH], "empieza con el combo actual: con escudo remata el empujón (%s)" % [menu._draft])
	await _wait(1)
	var names: Array = menu._hit_list.get_children().map(func(b: Node) -> String: return (b as Button).text if b is Button else "")
	_check(names.size() == 4, "3 golpes de espada + empujón de escudo, sin repetir (%s)" % [names])
	_check(menu._slot_buttons[3].disabled and menu._slot_buttons[4].disabled, "nivel 1: casillas 4 y 5 cerradas")

	# Sin remate al final: no se puede guardar
	menu.remove_slot(2)
	_check(menu._save_button.disabled, "sin remate no se puede guardar")
	_check(menu.save() != "", "guardar sin remate se rechaza")

	# Remate primero → intercambiar casillas
	menu.clear_draft()
	menu._select_hit(FINISHER)
	menu.add_selected()
	menu._select_hit(SLASH)
	menu.add_selected()
	_check(menu._save_button.disabled, "nada puede ir después del remate")
	menu._select_hit(null)
	menu.click_slot(0)
	menu.click_slot(1)
	_check(menu._draft == [SLASH, FINISHER], "intercambia tajo y remate (%s)" % [menu._draft])
	_check(menu.save() == "", "tajo + remate se guarda")

	_press("combo_menu")
	await _wait(2)
	_check(not menu.visible and not paused, "J lo cierra y quita la pausa")
	var steps := player.get_combo_steps()
	_check(steps.map(func(s: Dictionary) -> AttackData: return s.attack) == [SLASH, FINISHER], "el ataque usa el combo guardado")

	# Con nivel 20 se abre la 4.ª casilla
	player.progression.level = 20
	_press("combo_menu")
	await _wait(2)
	_check(not menu._slot_buttons[3].disabled and menu._slot_buttons[4].disabled, "nivel 20: 4.ª casilla abierta")
	menu.reset_to_basic()
	_check(player.get_combo_steps().size() == 3, "combo básico restablecido")
	_press("combo_menu")
	await _wait(2)

	if _errors.is_empty():
		print("SMOKE OK: editor de combos funcionando")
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
