## Menú de opciones gráficas (tecla O): Automática, Alta, Media o Baja.
## El cambio se aplica al instante y se recuerda. Pausa el juego como los demás menús.
class_name GraphicsMenu
extends Control

const DESCRIPTIONS := {
	GraphicsQuality.Level.AUTO: "Ajusta la calidad sola para mantener 60 FPS",
	GraphicsQuality.Level.HIGH: "Todo el pasto, sombras lejanas y sombras de contacto",
	GraphicsQuality.Level.MEDIUM: "Menos pasto y sombras más cercanas",
	GraphicsQuality.Level.LOW: "Poco pasto y menor resolución, para equipos modestos",
}

var quality: GraphicsQuality

var _buttons := {}
var _status: Label


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	quality = GraphicsQuality.new()
	quality.name = "GraphicsQuality"
	add_child(quality)
	quality.changed.connect(_refresh)
	_build()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open() -> void:
	if get_tree().paused:   # otro menú abierto
		return
	_refresh()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("graphics_menu"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("toggle_mouse"):   # Esc también cierra
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		_status.text = "%d FPS   ·   Escalón de calidad %d de %d   ·   Resolución 3D %d %%" % [
			roundi(Engine.get_frames_per_second()), GraphicsQuality.STEPS.size() - quality.step,
			GraphicsQuality.STEPS.size(), roundi(GraphicsQuality.STEPS[quality.step].resolution * 100.0),
		]


func _refresh() -> void:
	for level: GraphicsQuality.Level in _buttons:
		_buttons[level].set_pressed_no_signal(level == quality.level)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)   # más claro que en otros menús: deja ver el cambio
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.11, 0.14, 0.97)
	style.border_color = Color(0.45, 0.4, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	list.add_child(_label("Opciones gráficas   ·   O o Esc para cerrar", 20, Color.WHITE))
	var group := ButtonGroup.new()
	for level: GraphicsQuality.Level in DESCRIPTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var button := Button.new()
		button.text = GraphicsQuality.LEVEL_NAMES[level]
		button.toggle_mode = true
		var chosen := StyleBoxFlat.new()
		chosen.bg_color = Color(0.5, 0.36, 0.14)
		chosen.set_corner_radius_all(4)
		button.add_theme_stylebox_override("pressed", chosen)
		button.button_group = group
		button.custom_minimum_size = Vector2(130, 38)
		button.pressed.connect(quality.set_level.bind(level))
		row.add_child(button)
		row.add_child(_label(DESCRIPTIONS[level], 15, Color(0.8, 0.8, 0.8)))
		list.add_child(row)
		_buttons[level] = button
	_status = _label("", 14, Color(0.95, 0.8, 0.5))
	list.add_child(_status)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
