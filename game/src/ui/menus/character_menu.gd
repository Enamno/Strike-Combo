## Pantalla de personaje (tecla C).
##
## Izquierda: nivel, experiencia y reparto de puntos. Cada atributo tiene "+" (+4: sube sus 4
## estadísticas en 1) y "−" (deshace solo lo del borrador); "▸" despliega sus 4 estadísticas,
## que también tienen "+"/"−" (de a 1 punto). Nada cambia hasta "Confirmar": lo confirmado es
## permanente (reasignar requerirá un objeto especial, más adelante).
## Derecha: equipo (7 espacios), habilidades equipadas y combo actual (solo vista).
## Mientras está abierta el juego se pausa y el mouse queda libre.
class_name CharacterMenu
extends Control

const GOLD := Color(1, 0.85, 0.4)
const GREY := Color(0.75, 0.75, 0.75)
const GREEN := Color(0.6, 0.9, 0.6)

var _sex_button: Button
var player: Player
var allocation: PointAllocation

var _level_label: Label
var _xp_bar: ProgressBar
var _points_label: Label
var _attribute_list: VBoxContainer
var _expanded := {}   ## atributo -> true si muestra sus estadísticas
var _equipment_label: Label
var _abilities_label: Label
var _combo_label: Label
var _confirm_button: Button
var _discard_button: Button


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
	allocation = PointAllocation.new(player.stats.attributes, player.progression.unspent_points(player.stats.attributes))
	_refresh()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Al cerrar sin confirmar, el borrador se descarta.
func close() -> void:
	allocation = null
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("character_menu"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("toggle_mouse"):   # Esc también cierra
		close()
		get_viewport().set_input_as_handled()


# --- Acciones -----------------------------------------------------------------

func confirm() -> void:
	allocation.confirm(player.stats)
	_refresh()


func discard() -> void:
	allocation.discard()
	_refresh()


## Cambia entre cuerpo de hombre y de mujer (solo aspecto) y lo recuerda.
func _toggle_sex() -> void:
	var is_male := player.body.model.sex == CharacterModel.Sex.MALE
	var sex := CharacterModel.Sex.FEMALE if is_male else CharacterModel.Sex.MALE
	PlayerAppearance.apply(player.body.model, sex)
	PlayerAppearance.save_sex(sex)
	_refresh()


func toggle_expanded(attribute: StringName) -> void:
	_expanded[attribute] = not _expanded.get(attribute, false)
	_refresh.call_deferred()   # diferido: el botón pulsado se reconstruye


func _change(action: Callable) -> void:
	action.call()
	_refresh.call_deferred()


# --- Contenido ----------------------------------------------------------------

func _refresh() -> void:
	if player == null or allocation == null:
		return
	var progress := player.progression
	_level_label.text = "Nivel %d / %d" % [progress.level, CharacterLevel.MAX_LEVEL]
	if progress.is_max_level():
		_xp_bar.max_value = 1.0
		_xp_bar.value = 1.0
	else:
		_xp_bar.max_value = CharacterLevel.experience_to_next(progress.level)
		_xp_bar.value = progress.experience
	_xp_bar.tooltip_text = "Experiencia: %d / %d" % [roundi(_xp_bar.value), roundi(_xp_bar.max_value)]
	var remaining := allocation.remaining()
	_points_label.text = "Puntos por repartir: %d" % remaining
	_points_label.add_theme_color_override("font_color", GOLD if remaining > 0 else GREY)
	_confirm_button.disabled = not allocation.has_changes()
	_discard_button.disabled = not allocation.has_changes()
	_fill_attributes()
	_sex_button.text = "Cuerpo: %s   (cambiar)" % ("Mujer" if player.body.model.sex == CharacterModel.Sex.FEMALE else "Hombre")
	_fill_summary()


func _fill_attributes() -> void:
	for child in _attribute_list.get_children():
		_attribute_list.remove_child(child)
		child.queue_free()
	var preview := allocation.preview
	for row in Attributes.layout():
		var attribute: StringName = row[0]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var expand := _small_button("▾" if _expanded.get(attribute, false) else "▸", toggle_expanded.bind(attribute))
		line.add_child(expand)
		var name_label := _label(row[1], 16, Color.WHITE)
		name_label.custom_minimum_size = Vector2(130, 0)
		line.add_child(name_label)
		var value := _label("%d" % preview.get(attribute), 16, GREEN if allocation.can_remove_attribute(attribute) else Color.WHITE)
		value.custom_minimum_size = Vector2(36, 0)
		line.add_child(value)
		line.add_child(_small_button("−", _change.bind(allocation.remove_attribute.bind(attribute)),
				not allocation.can_remove_attribute(attribute)))
		line.add_child(_small_button("+", _change.bind(allocation.add_attribute.bind(attribute)),
				not allocation.can_add_attribute(attribute)))
		_attribute_list.add_child(line)
		if _expanded.get(attribute, false):
			for stat in row[2]:
				_attribute_list.add_child(_stat_line(stat))


## [nombre visible, método, escala]
func _stat_line(stat: Array) -> HBoxContainer:
	var method: StringName = stat[1]
	var preview := allocation.preview
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var indent := Control.new()
	indent.custom_minimum_size = Vector2(34, 0)
	line.add_child(indent)
	var name_label := _label(stat[0], 14, GREY)
	name_label.custom_minimum_size = Vector2(190, 0)
	line.add_child(name_label)
	var points := _label("%d pts" % preview.effective_points(method), 14,
			GREEN if allocation.can_remove_stat(method) else GREY)
	points.custom_minimum_size = Vector2(56, 0)
	line.add_child(points)
	var value := _label(_format(preview.call(method) * stat[2]), 14, Color.WHITE)
	value.custom_minimum_size = Vector2(64, 0)
	line.add_child(value)
	line.add_child(_small_button("−", _change.bind(allocation.remove_stat.bind(method)), not allocation.can_remove_stat(method)))
	line.add_child(_small_button("+", _change.bind(allocation.add_stat.bind(method)), not allocation.can_add_stat(method)))
	return line


func _fill_summary() -> void:
	var lines: Array[String] = []
	for slot in EquipmentSlot.Slot.values():
		var item := player.equipment.get_item(slot)
		lines.append("%s: %s" % [EquipmentSlot.DISPLAY_NAMES[slot], item.display_name if item else "—"])
	_equipment_label.text = "\n".join(lines)

	lines = []
	for slot in AbilityComponent.SLOT_COUNT:
		var ability := player.abilities.get_active(slot)
		lines.append("%d: %s" % [slot + 1, ability.display_name if ability else "—"])
	var passive := player.abilities.passive
	lines.append("Pasiva: %s" % (passive.display_name if passive else "—"))
	_abilities_label.text = "\n".join(lines)

	var names: Array[String] = []
	for step in player.get_combo_steps():
		var hit: AttackData = step.attack
		names.append(hit.display_name + (" ★" if hit.is_finisher() else ""))
	_combo_label.text = "%s\n(%d de %d casillas · J para editar)" % [
			" → ".join(names) if not names.is_empty() else "—", names.size(), player.progression.combo_slots()]


static func _format(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else "%.2f" % value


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
	panel.custom_minimum_size = Vector2(980, 600)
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
	var header := HBoxContainer.new()
	var title := _label("Personaje   ·   C o Esc para cerrar", 20, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_sex_button = Button.new()
	_sex_button.pressed.connect(_toggle_sex)
	header.add_child(_sex_button)
	root.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	root.add_child(body)

	# Izquierda: nivel y puntos
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	_level_label = _label("", 18, GOLD)
	left.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 14)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	left.add_child(_xp_bar)
	_points_label = _label("", 16, GOLD)
	left.add_child(_points_label)
	left.add_child(_label("+ en un atributo = 4 puntos (sus 4 estadísticas +1) · ▸ para repartir de a 1 · máx. 20 por estadística", 12, GREY))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_attribute_list = VBoxContainer.new()
	_attribute_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_attribute_list)
	left.add_child(scroll)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	left.add_child(buttons)
	_discard_button = Button.new()
	_discard_button.text = "Deshacer"
	_discard_button.pressed.connect(discard)
	buttons.add_child(_discard_button)
	_confirm_button = Button.new()
	_confirm_button.text = "Confirmar (permanente)"
	_confirm_button.pressed.connect(confirm)
	buttons.add_child(_confirm_button)

	# Derecha: resumen
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(340, 0)
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	right.add_child(_label("Equipo", 16, GOLD))
	_equipment_label = _label("", 14, Color.WHITE)
	right.add_child(_equipment_label)
	right.add_child(_label("Habilidades (K para cambiar)", 16, GOLD))
	_abilities_label = _label("", 14, Color.WHITE)
	right.add_child(_abilities_label)
	right.add_child(_label("Combo", 16, GOLD))
	_combo_label = _label("", 14, Color.WHITE)
	_combo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_combo_label)


func _small_button(text: String, action: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(28, 0)
	button.disabled = disabled
	button.pressed.connect(action)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
