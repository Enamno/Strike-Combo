## Barra que muestra un ResourcePool (vida, stamina, mana, postura).
## Se conecta con bind(pool) y se actualiza sola mediante señales.
class_name StatBar
extends ProgressBar

@export var label_text := ""
@export var fill_color := Color.WHITE
@export var exhausted_color := Color(0.9, 0.45, 0.1)   ## Color cuando el recurso está agotado

var _pool: ResourcePool
var _fill_style := StyleBoxFlat.new()
var _label := Label.new()


func _ready() -> void:
	show_percentage = false
	_setup_style()
	_setup_label()


func bind(pool: ResourcePool) -> void:
	if _pool:
		_pool.changed.disconnect(_on_changed)
		_pool.exhausted_changed.disconnect(_on_exhausted_changed)
	_pool = pool
	max_value = pool.maximum
	pool.changed.connect(_on_changed)
	pool.exhausted_changed.connect(_on_exhausted_changed)
	_on_changed(pool.current, pool.maximum)
	_on_exhausted_changed(pool.is_exhausted)


func _on_changed(current: float, maximum: float) -> void:
	max_value = maximum   # el máximo puede cambiar con el equipo (p. ej. postura)
	value = maxf(current, 0.0)
	_label.text = "%s  %d / %d" % [label_text, ceili(current), maximum]


func _on_exhausted_changed(is_exhausted: bool) -> void:
	_fill_style.bg_color = exhausted_color if is_exhausted else fill_color


func _setup_style() -> void:
	_fill_style.bg_color = fill_color
	_fill_style.set_corner_radius_all(3)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	background.set_corner_radius_all(3)
	add_theme_stylebox_override("fill", _fill_style)
	add_theme_stylebox_override("background", background)


func _setup_label() -> void:
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_label)
