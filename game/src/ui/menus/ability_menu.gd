## Menú de habilidades (tecla K): todas las habilidades del juego, en pestañas
## Activas / Pasivas, agrupadas por atributo. Se pueden equipar en cualquier momento.
##
## - Activas: elige una y haz clic en un espacio de abajo (o presiona 1-4).
##   "Equipar" la pone en el primer espacio libre. Clic derecho en un espacio lo vacía.
## - Pasivas: elige una y presiona "Equipar" (o clic en el espacio P). Solo 1 a la vez.
## - Mientras está abierto el juego se pausa y el mouse queda libre.
class_name AbilityMenu
extends Control

var player: Player

var _selected: AbilityData
var _tabs: TabContainer
var _details_name: Label
var _details_text: ScaledTextLabel
var _equip_button: Button
var _slot_buttons: Array[Button] = []
var _passive_button: Button
var _list_group := ButtonGroup.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona con el juego en pausa
	visible = false
	_build()


func _ready() -> void:
	# Ya dentro de la escena: ocupar toda la pantalla (en _init aún no hay tamaño de referencia)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func bind(target: Player) -> void:
	player = target
	player.abilities.ability_equipped.connect(func(_s: int, _a: AbilityData) -> void: _refresh_slots())


func open() -> void:
	if player == null or get_tree().paused:   # otro menú abierto
		return
	_fill_lists()
	_select(null)
	_refresh_slots()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ability_menu"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("toggle_mouse"):   # Esc también cierra
		close()
		get_viewport().set_input_as_handled()
	elif visible:
		for slot in AbilityComponent.SLOT_COUNT:
			if event.is_action_pressed("ability_%d" % (slot + 1)):
				_equip_in_slot(slot)
				get_viewport().set_input_as_handled()
				return


# --- Acciones -----------------------------------------------------------------

func _select(ability: AbilityData) -> void:
	_selected = ability
	_equip_button.disabled = ability == null
	if ability == null:
		_details_name.text = "Elige una habilidad"
		_details_text.text = ""
		return
	_details_name.text = ability.display_name
	_details_text.text = _describe(ability)


func _equip_in_slot(slot: int) -> void:
	if _selected and not _selected.is_passive():
		player.abilities.equip_active(slot, _selected)


## "Equipar": activa en el primer espacio libre (o el 1 si están llenos); pasiva en su espacio.
func _on_equip_pressed() -> void:
	if _selected == null:
		return
	if _selected.is_passive():
		player.abilities.equip_passive(_selected)
		return
	var slot := player.abilities.find_slot(_selected)
	if slot == -1:
		slot = player.abilities.actives.find(null)
	_equip_in_slot(maxi(slot, 0))


func _on_slot_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_equip_in_slot(slot)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			player.abilities.equip_active(slot, null)


func _on_passive_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _selected and _selected.is_passive():
			player.abilities.equip_passive(_selected)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			player.abilities.equip_passive(null)


# --- Contenido ----------------------------------------------------------------

func _fill_lists() -> void:
	_fill_list(_tabs.get_node("Activas/List"), AbilityLibrary.load_kind(AbilityData.Kind.ACTIVE))
	_fill_list(_tabs.get_node("Pasivas/List"), AbilityLibrary.load_kind(AbilityData.Kind.PASSIVE))


func _fill_list(list: VBoxContainer, abilities: Array[AbilityData]) -> void:
	for child in list.get_children():
		child.queue_free()
	if abilities.is_empty():
		list.add_child(_label("(todavía no hay habilidades de este tipo)", 14, Color(0.7, 0.7, 0.7)))
		return
	var current_attribute := ""
	for ability in abilities:
		if ability.attribute != current_attribute:
			current_attribute = ability.attribute
			list.add_child(_label(AbilityLibrary.ATTRIBUTE_NAMES.get(current_attribute, current_attribute), 15, Color(1, 0.85, 0.4)))
		var button := Button.new()
		button.text = "   " + ability.display_name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.button_group = _list_group
		button.pressed.connect(_select.bind(ability))
		list.add_child(button)


func _refresh_slots() -> void:
	if player == null:
		return
	for slot in AbilityComponent.SLOT_COUNT:
		var ability := player.abilities.get_active(slot)
		_slot_buttons[slot].text = "%d\n%s" % [slot + 1, ability.display_name if ability else "—"]
	var passive := player.abilities.passive
	_passive_button.text = "Pasiva\n%s" % (passive.display_name if passive else "—")


func _describe(ability: AbilityData) -> String:
	var lines: Array[String] = []
	if ability.description != "":
		lines.append(ability.describe(player.stats))
		lines.append("")
	lines.append("Atributo: %s" % AbilityLibrary.ATTRIBUTE_NAMES.get(ability.attribute, ability.attribute))
	if not ability.is_passive():
		var attributes := player.stats.attributes
		lines.append("Costo: %s" % _cost_text(ability))
		lines.append("Enfriamiento: %.1f s" % ability.get_cooldown(attributes))
		lines.append("Emisión: %s" % ("instantánea" if ability.cast_time <= 0.0 else "%.2f s" % ability.get_cast_time(attributes)))
	if not ability.required_categories.is_empty():
		var names: Array[String] = []
		for category in ability.required_categories:
			names.append(HandItemData.Category.keys()[category].capitalize())
		lines.append("Requiere: %s" % ", ".join(names))
	return "\n".join(lines)


func _cost_text(ability: AbilityData) -> String:
	var costs := ability.get_costs()
	if costs.is_empty():
		return "ninguno"
	var resource_names := ["", "stamina", "maná", "vida", "postura"]
	var parts: Array[String] = []
	for pair in costs:
		parts.append("%d de %s" % [roundi(pair[1]), resource_names[pair[0]]])
	return " + ".join(parts)


# --- Construcción de la interfaz -----------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	var center := CenterContainer.new()   # centra el panel en cualquier resolución
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel.custom_minimum_size = Vector2(860, 540)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.11, 0.14, 0.97)
	style.border_color = Color(0.45, 0.4, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(_label("Habilidades   ·   K o Esc para cerrar", 20, Color.WHITE))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(_i: int) -> void: _select(null))
	body.add_child(_tabs)
	for tab_name in ["Activas", "Pasivas"]:
		var scroll := ScrollContainer.new()
		scroll.name = tab_name
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var list := VBoxContainer.new()
		list.name = "List"
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		_tabs.add_child(scroll)

	var details := VBoxContainer.new()
	details.custom_minimum_size = Vector2(300, 0)
	details.add_theme_constant_override("separation", 8)
	body.add_child(details)
	_details_name = _label("", 18, Color(1, 0.85, 0.4))
	details.add_child(_details_name)
	_details_text = ScaledTextLabel.new()
	_details_text.add_theme_font_size_override("normal_font_size", 14)
	_details_text.add_theme_color_override("default_color", Color(0.9, 0.9, 0.9))
	_details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(_details_text)
	_equip_button = Button.new()
	_equip_button.text = "Equipar"
	_equip_button.pressed.connect(_on_equip_pressed)
	details.add_child(_equip_button)

	root.add_child(_label("Equipadas — clic izquierdo: poner la elegida · clic derecho: quitar · teclas 1-4 también equipan", 13, Color(0.75, 0.75, 0.75)))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	root.add_child(slots)
	for slot in AbilityComponent.SLOT_COUNT:
		var button := _slot_button()
		button.gui_input.connect(_on_slot_input.bind(slot))
		slots.add_child(button)
		_slot_buttons.append(button)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	slots.add_child(gap)
	_passive_button = _slot_button()
	_passive_button.gui_input.connect(_on_passive_input)
	slots.add_child(_passive_button)


func _slot_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(150, 56)
	button.clip_text = true
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
