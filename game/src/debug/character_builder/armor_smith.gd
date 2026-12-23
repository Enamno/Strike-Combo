## Fabrica piezas de armadura a la medida de un cuerpo: toma su malla, la alisa, recorta una
## zona, la separa de la piel y le da borde. Como conserva los pesos de los huesos, cada
## placa sigue al esqueleto sin animarla aparte. Lo usa character_builder.gd.
##
## Las zonas se describen con un "campo": función de la posición (en reposo, brazos en cruz)
## que es positiva dentro de la pieza y cero en su borde.
class_name ArmorSmith
extends RefCounted

const RIM_OUT := 0.004     ## Reborde que sobresale en los bordes de las placas
const RIM_IN := 0.012      ## Grosor aparente hacia dentro
const EDGE_COLOR := Color(1.0, 1.0, 1.0)
const FACE_COLOR := Color(0.72, 0.72, 0.72)   ## Las caras, algo más oscuras que los bordes gastados


## Malla editable: vértices soldados por posición, pesos por hueso y triángulos.
class Shape:
	var points: Array[Vector3] = []
	var weights: Array[Dictionary] = []   # nombre de hueso -> peso
	var normals: Array[Vector3] = []
	var triangles := PackedInt32Array()

	func add(point: Vector3, weight: Dictionary) -> int:
		points.append(point)
		weights.append(weight)
		return points.size() - 1

	func update_normals() -> void:
		normals.clear()
		normals.resize(points.size())
		normals.fill(Vector3.ZERO)
		for i in range(0, triangles.size(), 3):
			var a := triangles[i]
			var b := triangles[i + 1]
			var c := triangles[i + 2]
			var normal := (points[c] - points[a]).cross(points[b] - points[a])
			for v in [a, b, c]:
				normals[v] += normal
		for i in normals.size():
			normals[i] = normals[i].normalized()


static func from_mesh(mesh: Mesh, skin: Skin) -> Shape:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var bone_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per_vertex := bones.size() / vertices.size()
	var shape := Shape.new()
	var known := {}
	var remap := PackedInt32Array()
	for i in vertices.size():
		var key := Vector3i((vertices[i] * 20000.0).round())
		if not known.has(key):
			var weight := {}
			for j in per_vertex:
				var amount := bone_weights[i * per_vertex + j]
				if amount > 0.0:
					var bone := skin.get_bind_name(bones[i * per_vertex + j])
					weight[bone] = weight.get(bone, 0.0) + amount
			known[key] = shape.add(vertices[i], weight)
		remap.append(known[key])
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size(), 3):
		var a := remap[indices[i]]
		var b := remap[indices[i + 1]]
		var c := remap[indices[i + 2]]
		if a != b and b != c and a != c:
			shape.triangles.append_array([a, b, c])
	shape.update_normals()
	return shape


## Rejilla cerrada en 'columns' que recorre 'at(u, v)' con u, v en 0..1.
static func grid(columns: int, rows: int, at: Callable, weight_at: Callable, closed := true) -> Shape:
	var shape := Shape.new()
	var across := columns if closed else columns + 1
	for row in rows + 1:
		for column in across:
			var u := float(column) / columns
			var v := float(row) / rows
			shape.add(at.call(u, v), weight_at.call(u, v))
	for row in rows:
		for column in columns:
			var a := row * across + column
			var b := row * across + (column + 1) % across
			shape.triangles.append_array([a, b, a + across, b, b + across, a + across])
	shape.update_normals()
	return shape


## Alisa sin encoger (Taubin): borra músculos y pliegues, conserva el volumen.
static func smooth(source: Shape, iterations: int) -> Shape:
	var shape := Shape.new()
	shape.points = source.points.duplicate()
	shape.weights = source.weights
	shape.triangles = source.triangles
	var neighbors: Array[Dictionary] = []
	for i in shape.points.size():
		neighbors.append({})
	for i in range(0, shape.triangles.size(), 3):
		for j in 3:
			var a := shape.triangles[i + j]
			var b := shape.triangles[i + (j + 1) % 3]
			neighbors[a][b] = true
			neighbors[b][a] = true
	for i in iterations * 2:
		var strength := 0.5 if i % 2 == 0 else -0.52
		var moved := shape.points.duplicate()
		for p in shape.points.size():
			if neighbors[p].is_empty():
				continue
			var middle := Vector3.ZERO
			for other: int in neighbors[p]:
				middle += shape.points[other]
			moved[p] = shape.points[p].lerp(middle / neighbors[p].size(), strength)
		shape.points = moved
	shape.update_normals()
	return shape


## Conserva la parte donde field(punto) > 0, con el borde cortado limpio.
static func cut(source: Shape, field: Callable) -> Shape:
	var values := PackedFloat32Array()
	for point in source.points:
		values.append(field.call(point))
	var shape := Shape.new()
	var kept := {}      # vértice original o arista cortada -> vértice nuevo
	for i in range(0, source.triangles.size(), 3):
		var polygon := PackedInt32Array()
		for j in 3:
			var a := source.triangles[i + j]
			var b := source.triangles[i + (j + 1) % 3]
			if values[a] > 0.0:
				if not kept.has(a):
					kept[a] = shape.add(source.points[a], source.weights[a])
					shape.normals.append(source.normals[a])
				polygon.append(kept[a])
			if (values[a] > 0.0) != (values[b] > 0.0):
				var edge := Vector2i(mini(a, b), maxi(a, b))
				if not kept.has(edge):
					var t := values[edge.x] / (values[edge.x] - values[edge.y])
					kept[edge] = shape.add(source.points[edge.x].lerp(source.points[edge.y], t),
							_mix(source.weights[edge.x], source.weights[edge.y], t))
					shape.normals.append(source.normals[edge.x].lerp(source.normals[edge.y], t).normalized())
				polygon.append(kept[edge])
		for j in range(1, polygon.size() - 1):
			shape.triangles.append_array([polygon[0], polygon[j], polygon[j + 1]])
	return shape


## Separa la pieza de la piel. 'distance' es un número o una función de la posición.
static func lift(shape: Shape, distance: Variant) -> Shape:
	for i in shape.points.size():
		shape.points[i] += shape.normals[i] * (distance.call(shape.points[i]) if distance is Callable else distance)
	shape.update_normals()
	return shape


## Agrega la pieza a 'tool'. El dibujo se proyecta en metros según hacia dónde mira cada cara.
static func forge(tool: SurfaceTool, shape: Shape, skin: Skin, rim := true) -> void:
	var binds := {}
	for i in skin.get_bind_count():
		binds[String(skin.get_bind_name(i))] = i
	var edges := {}
	for i in range(0, shape.triangles.size(), 3):
		var corners := [shape.triangles[i], shape.triangles[i + 1], shape.triangles[i + 2]]
		_face(tool, shape, binds, corners, corners.map(func(v: int) -> Vector3: return shape.points[v]),
				corners.map(func(v: int) -> Vector3: return shape.normals[v]), [FACE_COLOR, FACE_COLOR, FACE_COLOR])
		for j in 3:
			var edge := Vector2i(corners[j], corners[(j + 1) % 3])
			if edges.has(Vector2i(edge.y, edge.x)):
				edges.erase(Vector2i(edge.y, edge.x))
			else:
				edges[edge] = true
	if not rim:
		return
	for edge: Vector2i in edges:   # aristas de un solo triángulo = borde de la placa
		var corners := [edge.x, edge.y]
		var outer := corners.map(func(v: int) -> Vector3: return shape.points[v])
		var lip := corners.map(func(v: int) -> Vector3: return shape.points[v] + shape.normals[v] * RIM_OUT)
		var inner := corners.map(func(v: int) -> Vector3: return shape.points[v] - shape.normals[v] * RIM_IN)
		var out_normals := corners.map(func(v: int) -> Vector3: return shape.normals[v])
		var side: Vector3 = (outer[1] - outer[0]).cross(out_normals[0]).normalized()
		for strip: Array in [[outer, lip, out_normals], [lip, inner, [side, side]]]:
			var n: Array = strip[2]
			_face(tool, shape, binds, [edge.y, edge.x, edge.x], [strip[0][1], strip[0][0], strip[1][0]], [n[1], n[0], n[0]], [EDGE_COLOR, EDGE_COLOR, EDGE_COLOR])
			_face(tool, shape, binds, [edge.y, edge.x, edge.y], [strip[0][1], strip[1][0], strip[1][1]], [n[1], n[0], n[1]], [EDGE_COLOR, EDGE_COLOR, EDGE_COLOR])


static func _face(tool: SurfaceTool, shape: Shape, binds: Dictionary, sources: Array, points: Array, normals: Array, colors: Array) -> void:
	var facing: Vector3 = (normals[0] + normals[1] + normals[2]).abs()
	for i in 3:
		var p: Vector3 = points[i]
		tool.set_normal(normals[i])
		tool.set_color(colors[i])
		if facing.x > facing.y and facing.x > facing.z:
			tool.set_uv(Vector2(p.z, -p.y))
		elif facing.y > facing.z:
			tool.set_uv(Vector2(p.x, p.z))
		else:
			tool.set_uv(Vector2(p.x, -p.y))
		var weight: Dictionary = shape.weights[sources[i]]
		var bones: Array = weight.keys()
		bones.sort_custom(func(a: String, b: String) -> bool: return weight[a] > weight[b])
		bones.resize(4)
		var total := 0.0
		for bone: Variant in bones:
			total += weight[bone] if bone != null else 0.0
		tool.set_bones(PackedInt32Array(bones.map(func(b: Variant) -> int: return binds[b] if b != null else 0)))
		tool.set_weights(PackedFloat32Array(bones.map(func(b: Variant) -> float: return weight[b] / total if b != null else 0.0)))
		tool.add_vertex(p)


static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var result := {}
	for bone in a:
		result[bone] = a[bone] * (1.0 - t)
	for bone in b:
		result[bone] = result.get(bone, 0.0) + b[bone] * t
	return result
