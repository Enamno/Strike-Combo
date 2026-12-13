## Barra de habilidades del HUD: 4 activas (teclas 1-4) + 1 pasiva (P),
## con una barra de carga encima mientras se lanza una habilidad y, más arriba, los
## efectos activos (EffectIconView).
class_name AbilityBar
extends VBoxContainer

var _abilities: AbilityComponent
var _character: Character
var _slots: Array[AbilitySlotView] = []
var _passive_slot: AbilitySlotView
var _cast_bar: ProgressBar
var _name_label: Label
var _effects_row: HBoxContainer
var _effect_views: Array[EffectIconView] = []


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)

	_effects_row = HBoxContainer.new()   # efectos activos, encima de todo
	_effects_row.add_theme_constant_override("separation", 4)
	_effects_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_effects_row)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_name_label)

	_cast_bar = ProgressBar.new()
	_cast_bar.custom_minimum_size = Vector2(0, 8)
	_cast_bar.show_percentage = false
	_cast_bar.max_value = 1.0
	add_child(_cast_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for slot in AbilityComponent.SLOT_COUNT:
		var view := AbilitySlotView.new()
		view.key_text = str(slot + 1)
		row.add_child(view)
		_slots.append(view)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(10, 0)
	row.add_child(gap)
	_passive_slot = AbilitySlotView.new()
	_passive_slot.key_text = "P"
	row.add_child(_passive_slot)


func bind(character: Character) -> void:
	_character = character
	_abilities = character.abilities


func _process(_delta: float) -> void:
	if _abilities == null:
		return
	var cast_state := _character.state_machine.current_state as CastState
	for slot in AbilityComponent.SLOT_COUNT:
		var view := _slots[slot]
		var remaining := _abilities.get_cooldown_remaining(slot)
		view.ability = _abilities.get_active(slot)
		view.cooldown_seconds = remaining
		var total: float = view.ability.get_cooldown(_character.stats.attributes) if view.ability else 0.0
		view.cooldown_ratio = clampf(remaining / total, 0.0, 1.0) if total > 0.0 else 0.0
		view.usable = _abilities.can_use(slot)
		view.highlighted = cast_state != null and cast_state.get_slot() == slot
		view.queue_redraw()
	_passive_slot.ability = _abilities.passive
	_passive_slot.queue_redraw()
	_update_effects()

	_cast_bar.modulate.a = 1.0 if cast_state else 0.0
	_name_label.text = cast_state.get_ability().display_name if cast_state and cast_state.get_ability() else ""
	if cast_state:
		_cast_bar.value = cast_state.get_progress()


## Un cuadro por efecto activo (mejoras primero, luego debilitaciones).
func _update_effects() -> void:
	var entries := _character.stats.effects.get_entries()
	entries.sort_custom(func(a, b) -> bool: return not a.effect.is_debuff and b.effect.is_debuff)
	while _effect_views.size() < entries.size():
		var view := EffectIconView.new()
		_effects_row.add_child(view)
		_effect_views.append(view)
	for i in _effect_views.size():
		var view := _effect_views[i]
		view.visible = i < entries.size()
		if view.visible:
			view.effect = entries[i].effect
			view.remaining = entries[i].remaining
			view.queue_redraw()
