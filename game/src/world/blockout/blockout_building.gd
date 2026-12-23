## Edificio provisorio hueco: 4 paredes, techo y una puerta abierta en el frente (+Z local).
## Sirve para probar tamaños y distancias del mapa; luego se cambia por el modelo definitivo.
## Las piezas se generan solas al cambiar un valor en el inspector (no se guardan en la escena).
@tool
class_name BlockoutBuilding
extends StaticBody3D

const WALL := 0.3          ## Grosor de paredes y techo
const TRIM := 0.25         ## Ancho del marco de la puerta
const LIP := 0.03          ## Cuánto asoma el marco sobre el hueco (evita planos coincidentes que parpadean)
const SIGN_GAP := 0.12     ## Separación del letrero respecto a la pared

@export var title := "Edificio":
	set(value):
		title = value
		_queue_rebuild()
## Ancho (X), alto (Y) y fondo (Z), por fuera.
@export var size := Vector3(10.0, 5.0, 8.0):
	set(value):
		size = value
		_queue_rebuild()
## Ancho y alto de la puerta.
@export var door := Vector2(2.4, 3.0):
	set(value):
		door = value
		_queue_rebuild()
@export var color := Color(0.7, 0.65, 0.55):
	set(value):
		color = value
		_queue_rebuild()

## Materiales opcionales: sin ellos se usa el color liso.
@export var wall_material: Material:
	set(value):
		wall_material = value
		_queue_rebuild()
@export var roof_material: Material:
	set(value):
		roof_material = value
		_queue_rebuild()
## Marco de la puerta, tabla del letrero y piso (sin material no se ponen).
@export var trim_material: Material:
	set(value):
		trim_material = value
		_queue_rebuild()

var _pieces: Array[Node] = []
var _queued := false

static var _sign_font: FontFile


func _ready() -> void:
	_rebuild()


func _queue_rebuild() -> void:
	if is_node_ready() and not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_queued = false
	for piece in _pieces:
		piece.queue_free()
	_pieces.clear()

	var material := wall_material if wall_material else _flat(color)
	var half := size / 2.0
	var side := (size.x - door.x) / 2.0   # pared a cada lado de la puerta
	var front := half.z - WALL / 2.0
	_add_box(Vector3(size.x, size.y, WALL), Vector3(0.0, half.y, -front), material)
	for direction: float in [-1.0, 1.0]:
		_add_box(Vector3(WALL, size.y, size.z), Vector3(direction * (half.x - WALL / 2.0), half.y, 0.0), material)
		_add_box(Vector3(side, size.y, WALL), Vector3(direction * (door.x + side) / 2.0, half.y, front), material)
	_add_box(Vector3(door.x, size.y - door.y, WALL), Vector3(0.0, (size.y + door.y) / 2.0, front), material)

	var roof := roof_material if roof_material else _flat(color.darkened(0.45))
	_add_box(Vector3(size.x + 0.8, WALL, size.z + 0.8), Vector3(0.0, size.y + WALL / 2.0, 0.0), roof)
	if trim_material:
		_add_trim()
	_add_sign()


func _add_box(box_size: Vector3, at: Vector3, material: Material) -> void:
	_add_visual(box_size, at, material)
	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	_add_piece(collision)


func _add_visual(box_size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = at
	_add_piece(visual)


func _add_sign() -> void:
	var label := Label3D.new()
	label.text = title
	label.font = _get_sign_font()
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.font_size = 128
	label.outline_size = 24
	label.pixel_size = 0.006
	label.position = Vector3(0.0, _sign_height(), size.z / 2.0 + SIGN_GAP)
	_add_piece(label)


func _add_piece(piece: Node) -> void:
	add_child(piece)
	_pieces.append(piece)


## Marco de madera alrededor de la puerta, tabla detrás del letrero y piso (sin colisión).
func _add_trim() -> void:
	var front := size.z / 2.0
	for direction: float in [-1.0, 1.0]:
		_add_box(Vector3(TRIM + LIP, door.y, WALL), Vector3(direction * (door.x + TRIM - LIP) / 2.0, door.y / 2.0, front), trim_material)
	_add_box(Vector3(door.x + TRIM * 2.0, TRIM + LIP, WALL), Vector3(0.0, door.y + (TRIM - LIP) / 2.0, front), trim_material)
	_add_box(Vector3(title.length() * 0.5 + 0.8, 0.95, 0.1), Vector3(0.0, _sign_height(), front + 0.05), trim_material)
	_add_visual(Vector3(size.x - WALL, 0.03, size.z - 0.02), Vector3(0.0, 0.015, 0.0), trim_material)


func _sign_height() -> float:
	return (size.y + door.y) / 2.0 + 0.1


func _flat(flat_color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = flat_color
	return material


## Fuente con mipmaps: el letrero se lee bien de lejos, sin pixelarse.
static func _get_sign_font() -> Font:
	if _sign_font == null:
		var base := ThemeDB.fallback_font as FontFile
		if base == null:
			return ThemeDB.fallback_font
		_sign_font = base.duplicate()
		_sign_font.generate_mipmaps = true
	return _sign_font
