## Editor de combos (tecla J): arma el combo del clic izquierdo con golpes sueltos.
##
## - Arriba se elige el arma (una por clase de peso: lo que llevas en las manos, o los puños).
## - Lista de golpes disponibles para esa clase (los básicos del arma + los aprendidos).
##   Clic en un golpe lo elige; "Agregar" lo pone al final (o clic en una casilla para ponerlo ahí).
## - Casillas: clic en una casilla con golpe (sin golpe elegido) y luego en otra = intercambiar.
##   Clic derecho vacía la casilla (los siguientes se corren). Las casillas 4 y 5 se abren
##   con el nivel (20 y 40).
## - Reglas (ComboLoadout): termina en un remate y nada va después. "Guardar" solo si es válido.
## - Mientras está abierto el juego se pausa y el mouse queda libre.
class_name ComboMenu
extends Control

const MAX_SLOTS := 5
const CLASS_NAMES := {
	HandItemData.WeightClass.LIGHT: "ligera",
	HandItemData.WeightClass.MEDIUM: "media",
	HandItemData.WeightClass.HEAVY: "pesada",
}
const FINISHER_MARK := "  ★ remate"

var player: Player

var _weapons: Array[WeaponData] = []   ## Una por clase de peso
var _weapon: WeaponData
var _draft: Array = []                 ## Combo que se está armando (sin huecos)
var _selected_hit: AttackData
var _picked_slot := -1                 ## Casilla elegida para intercambiar

var _weapon_picker: OptionButton
var _hit_list: VBoxContainer
var _hit_group := ButtonGroup.new()
var _slot_buttons: Array[Button] = []
var _status: Label
var _add_button: Button
var _save_button: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona con el juego en pausa
	visible = false
	_build()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func bind(target: Player) -> void:
	player = target


func open() -> void:
	if player == null or get_tree().paused:   # otro menú abierto
		return
	_fill_weapons()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("combo_menu"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("toggle_mouse"):   # Esc también cierra
		close()
		get_viewport().set_input_as_handled()


func unlocked_slots() -> int:
	return player.progression.combo_slots() if player and player.progression else CharacterLevel.BASE_COMBO_SLOTS


# --- Acciones -----------------------------------------------------------------

func select_weapon(index: int) -> void:
	_weapon = _weapons[index] if index >= 0 and index < _weapons.size() else null
	_draft = _current_combo() if _weapon else []
	_fill_hits()
	_select_hit(null)
	_refresh()


func _select_hit(hit: AttackData) -> void:
	_selected_hit = hit
	_picked_slot = -1
	_refresh()


## "Agregar": el golpe elegido al final del combo.
func add_selected() -> void:
	if _selected_hit and _draft.size() < unlocked_slots():
		_draft.append(_selected_hit)
		_refresh()


func remove_slot(slot: int) -> void:
	if slot < _draft.size():
		_draft.remove_at(slot)
		_picked_slot = -1
		_refresh()


## Clic izquierdo en una casilla: pone el golpe elegido o intercambia dos casillas.
func click_slot(slot: int) -> void:
	if slot >= unlocked_slots():
		return
	if _selected_hit:
		if slot < _draft.size():
			_draft[slot] = _selected_hit
		else:
			_draft.append(_selected_hit)   # sin huecos: va a la primera casilla libre
	elif slot < _draft.size():
		if _picked_slot == -1:
			_picked_slot = slot
		else:
			var other: AttackData = _draft[_picked_slot]
			_draft[_picked_slot] = _draft[slot]
			_draft[slot] = other
			_picked_slot = -1
	_refresh()


func clear_draft() -> void:
	_draft.clear()
	_picked_slot = -1
	_refresh()


func save() -> String:
	var error := player.combo_loadout.set_combo(_weapon, _draft, unlocked_slots(), _shield())
	_refresh(error if error != "" else "Combo guardado")
	return error


func reset_to_basic() -> void:
	player.combo_loadout.clear_combo(_weapon.weight_class())
	_draft = _basic_combo()
	_refresh("Volvió al combo básico")


func _on_slot_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			click_slot(slot)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_slot(slot)


# --- Contenido ----------------------------------------------------------------

## Armas con combo que lleva puestas (una por clase de peso); sin armas, los puños.
func _fill_weapons() -> void:
	_weapons.clear()
	var equipment := player.equipment
	if not equipment.has_any_weapon():
		_weapons.append(equipment.unarmed_weapon)
	else:
		for slot in [EquipmentSlot.Slot.MAIN_HAND, EquipmentSlot.Slot.OFF_HAND]:
			var weapon := equipment.get_item(slot) as WeaponData
			if ComboLoadout.has_combo(weapon) and not weapon.combo.is_empty() \
					and _weapons.all(func(w: WeaponData) -> bool: return w.weight_class() != weapon.weight_class()):
				_weapons.append(weapon)
	_weapon_picker.clear()
	for weapon in _weapons:
		_weapon_picker.add_item("%s (clase %s)" % [weapon.display_name, CLASS_NAMES.get(weapon.weight_class(), "?")])
	select_weapon(0)


func _fill_hits() -> void:
	for child in _hit_list.get_children():
		child.queue_free()
	if _weapon == null:
		_hit_list.add_child(_label("(no llevas armas con combo)", 14, Color(0.7, 0.7, 0.7)))
		return
	for hit: AttackData in player.combo_loadout.available_hits(_weapon, _shield()):
		var button := Button.new()
		button.text = _hit_name(hit) + (FINISHER_MARK if hit.is_finisher() else "")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.button_group = _hit_group
		button.pressed.connect(_select_hit.bind(hit))
		_hit_list.add_child(button)


## message: texto a mostrar; si no hay, se muestra si el combo armado es válido.
func _refresh(message := "") -> void:
	if player == null:
		return
	var slots := unlocked_slots()
	for slot in MAX_SLOTS:
		var button := _slot_buttons[slot]
		button.disabled = slot >= slots
		if slot >= slots:
			button.text = "%d\nNivel %d" % [slot + 1, CharacterLevel.COMBO_SLOT_LEVELS[slot - CharacterLevel.BASE_COMBO_SLOTS]]
		elif slot < _draft.size():
			var hit: AttackData = _draft[slot]
			button.text = "%d%s\n%s" % [slot + 1, " ★" if hit.is_finisher() else "", _hit_name(hit)]
		else:
			button.text = "%d\n—" % (slot + 1)
		button.modulate = Color(1, 0.85, 0.4) if slot == _picked_slot else Color.WHITE
	var error := ComboLoadout.validate(_draft, slots) if _weapon else "Sin arma"
	_save_button.disabled = error != ""
	_add_button.disabled = _selected_hit == null or _draft.size() >= slots
	if message != "":
		_status.text = message
	elif error != "":
		_status.text = "⚠ " + error
	else:
		_status.text = "Combo válido (%d golpes)" % _draft.size()
	_status.add_theme_color_override("font_color", Color(1, 0.55, 0.45) if error != "" else Color(0.6, 0.9, 0.6))


func _hit_name(hit: AttackData) -> String:
	return hit.display_name if hit.display_name != "" else hit.resource_path.get_file().get_basename()


# --- Construcción de la interfaz -----------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 500)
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
	root.add_child(_label("Combos   ·   J o Esc para cerrar", 20, Color.WHITE))

	var weapon_row := HBoxContainer.new()
	weapon_row.add_child(_label("Arma: ", 15, Color(0.85, 0.85, 0.85)))
	_weapon_picker = OptionButton.new()
	_weapon_picker.item_selected.connect(select_weapon)
	weapon_row.add_child(_weapon_picker)
	root.add_child(weapon_row)

	root.add_child(_label("Golpes disponibles (★ = remate: cierra el combo)", 15, Color(1, 0.85, 0.4)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hit_list = VBoxContainer.new()
	_hit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_hit_list)
	root.add_child(scroll)

	root.add_child(_label("Combo — clic izq.: poner el golpe elegido · sin golpe elegido: clic en dos casillas para intercambiar · clic der.: quitar", 13, Color(0.75, 0.75, 0.75)))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	root.add_child(slots)
	for slot in MAX_SLOTS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 56)
		button.clip_text = true
		button.gui_input.connect(_on_slot_input.bind(slot))
		slots.add_child(button)
		_slot_buttons.append(button)

	_status = _label("", 15, Color.WHITE)
	root.add_child(_status)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	root.add_child(buttons)
	_add_button = _action_button("Agregar al final", add_selected, buttons)
	_action_button("Vaciar", clear_draft, buttons)
	_action_button("Combo básico", reset_to_basic, buttons)
	_save_button = _action_button("Guardar", func() -> void: save(), buttons)


func _action_button(text: String, action: Callable, parent: Control) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


# --- Escudo -------------------------------------------------------------------

## Escudo en la izquierda, si el arma editada es la de la derecha (o los puños): su
## Empujón es un golpe disponible y es el remate del combo básico.
func _shield() -> ShieldData:
	var equipment := player.equipment
	var main := equipment.get_item(EquipmentSlot.Slot.MAIN_HAND)
	if _weapon == null or (main != null and main != _weapon):
		return null
	return equipment.get_shield()


## Combo básico tal como se usa: con escudo, el remate es el del escudo.
func _basic_combo() -> Array:
	var hits := _weapon.combo.duplicate()
	var shield := _shield()
	if shield and shield.finisher and not hits.is_empty() and (hits[-1] as AttackData).is_finisher():
		hits[-1] = shield.finisher
	return hits


## Combo propio si lo hay; si no, el básico (con el remate del escudo si corresponde).
func _current_combo() -> Array:
	var loadout := player.combo_loadout
	return loadout.get_combo(_weapon).duplicate() if loadout.has_custom(_weapon) else _basic_combo()
