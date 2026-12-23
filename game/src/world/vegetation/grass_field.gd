## Cubre de pasto 3D un rectángulo centrado en este nodo, dejando libres calles y edificios.
## Se reparte en cuadros: los lejanos no se dibujan, para cuidar el rendimiento.
class_name GrassField
extends Node3D

const GROUP := &"grass_field"   ## GraphicsQuality ajusta el pasto por este grupo
const SHADER := preload("res://src/world/vegetation/grass_blade.gdshader")
const CELL := 10.0          ## Lado de cada cuadro (m)
const BLADES := 5           ## Briznas por mata
const VIEW_DISTANCE := 42.0 ## Distancia por defecto; la cambia set_quality()

@export var area := Vector2(136.0, 136.0)
## Matas por metro cuadrado: el valor que más pesa en el rendimiento.
@export var density := 26.0
@export var blade_height := 0.28
## Nodos cuyos hijos ocupan suelo (edificios, calles, parcelas): ahí no crece pasto.
@export var keep_clear: Array[Node3D] = []

var _blocked: Array[Rect2] = []
var _cells: Array[MultiMeshInstance3D] = []
var _material: ShaderMaterial


func _ready() -> void:
	add_to_group(GROUP)
	for parent in keep_clear:
		for child in parent.get_children():
			if child is Node3D:
				_blocked.append(_footprint(child))
	var random := RandomNumberGenerator.new()
	random.seed = 1   # siempre el mismo pasto
	var mesh := _build_tuft(random)
	for x in ceili(area.x / CELL):
		for z in ceili(area.y / CELL):
			_add_cell(Vector2(x, z) * CELL - area / 2.0, mesh, random)


## Hasta qué distancia se ve el pasto (m) y qué fracción de las matas se dibuja (0 a 1).
func set_quality(distance: float, amount: float) -> void:
	_material.set_shader_parameter("fade_start", distance * 0.62)
	_material.set_shader_parameter("fade_end", distance)
	for cell in _cells:
		cell.visibility_range_end = distance + CELL
		cell.multimesh.visible_instance_count = roundi(cell.multimesh.instance_count * amount)


## True si en ese punto del mundo (x, z) no debe crecer pasto.
func is_blocked(point: Vector2) -> bool:
	for rect in _blocked:
		if rect.has_point(point):
			return true
	return false


func _footprint(node: Node3D) -> Rect2:
	var box := AABB()
	if node is BlockoutBuilding:
		box = AABB(-node.size / 2.0, node.size)
	elif node is MeshInstance3D:
		box = node.get_aabb()
	box = node.global_transform * box
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _add_cell(corner: Vector2, mesh: Mesh, random: RandomNumberGenerator) -> void:
	var center := corner + Vector2.ONE * CELL / 2.0
	var transforms: Array[Transform3D] = []
	var limit := area / 2.0
	for i in roundi(CELL * CELL * density):
		var at := corner + Vector2(random.randf(), random.randf()) * CELL
		var tuft_size := random.randf_range(0.6, 1.3)
		var angle := random.randf() * TAU
		if at.x > limit.x or at.y > limit.y or is_blocked(at + Vector2(global_position.x, global_position.z)):
			continue
		var tuft_basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * tuft_size)
		transforms.append(Transform3D(tuft_basis, Vector3(at.x - center.x, 0.0, at.y - center.y)))
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var cell := MultiMeshInstance3D.new()
	cell.multimesh = multimesh
	cell.position = Vector3(center.x, 0.0, center.y)
	cell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cell.visibility_range_end = VIEW_DISTANCE + CELL
	add_child(cell)
	_cells.append(cell)


## Mata: varias briznas de 3 triángulos, inclinadas hacia afuera.
func _build_tuft(random: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BLADES:
		var turn := Basis(Vector3.UP, TAU * i / BLADES + random.randf_range(-0.5, 0.5))
		var root := turn * Vector3(0.0, 0.0, random.randf_range(0.02, 0.12))
		var tall := blade_height * random.randf_range(0.6, 1.1)
		var lean := random.randf_range(0.05, 0.14)
		var side := turn * Vector3(0.014, 0.0, 0.0)
		var middle := root + turn * Vector3(0.0, tall * 0.55, lean * 0.35)
		var tip := root + turn * Vector3(0.0, tall, lean)
		var points := [root - side, root + side, middle + side * 0.8, root - side, middle + side * 0.8, middle - side * 0.8,
				middle - side * 0.8, middle + side * 0.8, tip]
		var heights := [0.0, 0.0, 0.55, 0.0, 0.55, 0.55, 0.55, 0.55, 1.0]
		for p in points.size():
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(0.5, heights[p]))
			tool.add_vertex(points[p])
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	tool.set_material(_material)
	return tool.commit()
