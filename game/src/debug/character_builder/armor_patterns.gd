## Patrones de las piezas que no traen los paquetes: malla y placas de hierro (pesada),
## casco de cuero (media) y capa. Todo se mide desde las articulaciones, así el mismo
## patrón le queda a cualquier cuerpo.
class_name ArmorPatterns
extends RefCounted

const CAPE_BONES := 4
const CAPE_LENGTH := 0.98

var _skeleton: Skeleton3D
var _skin: Skin
var _body: ArmorSmith.Shape    # apenas alisado: malla y guantes
var _plate: ArmorSmith.Shape   # muy alisado: placas
var _shoe: ArmorSmith.Shape
var _head_box: AABB            # cráneo, sin cuello


func _init(skeleton: Skeleton3D, skin: Skin, body: Mesh, shoe: Mesh, shoe_skin: Skin) -> void:
	_skeleton = skeleton
	_skin = skin
	var raw := ArmorSmith.from_mesh(body, skin)
	_body = ArmorSmith.smooth(raw, 6)
	_plate = ArmorSmith.smooth(raw, 45)
	_shoe = ArmorSmith.smooth(ArmorSmith.from_mesh(shoe, shoe_skin), 12)
	var from := joint("Head").y + 0.09
	var first := true
	for point in raw.points:
		if point.y > from and absf(point.x) < 0.15:
			_head_box = AABB(point, Vector3.ZERO) if first else _head_box.expand(point)
			first = false


## Pieza -> [material, malla]. Todas usan el mismo skin que el cuerpo, salvo la capa.
func build() -> Dictionary:
	return {
		"Heavy_Mail": ["mail", _mail()], "Heavy_Chest": ["steel", _chest()], "Heavy_Arms": ["steel", _arms()],
		"Heavy_Gloves": ["leather", _gloves()], "Heavy_Coif": ["mail", _coif()], "Heavy_Helm": ["steel", _helm()],
		"Heavy_Legs_Mail": ["mail", _legs_mail()], "Heavy_Legs": ["steel", _legs()], "Heavy_Feet": ["steel", _feet()],
		"Heavy_Boots": ["leather", _boots()], "Medium_Helm": ["leather", _cap()], "Cape_Mantle": ["cloth", _mantle()],
	}


func joint(bone: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin


func _piece(shapes: Array, rim := true) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shape: ArmorSmith.Shape in shapes:
		ArmorSmith.forge(tool, shape, _skin, rim)
	tool.index()
	tool.generate_tangents()
	return tool.commit()


func _plate_of(field: Callable, distance: Variant) -> ArmorSmith.Shape:
	return ArmorSmith.lift(ArmorSmith.cut(_plate, field), distance)


# --- Torso y brazos -------------------------------------------------------------

func _from_neck(p: Vector3) -> float:
	return Vector2(p.x, p.z - joint("neck_01").z - 0.01).length()


func _mail() -> ArrayMesh:
	var hem := joint("pelvis").y - 0.06
	var neck := joint("neck_01").y
	var wrist := joint("hand_l").x - 0.01
	var hips := joint("spine_01").y
	var shape := ArmorSmith.cut(_body, func(p: Vector3) -> float:
			return minf(minf(p.y - hem, wrist - absf(p.x)), maxf(neck + 0.03 - p.y, absf(p.x) - 0.13)))
	return _piece([ArmorSmith.lift(shape, func(p: Vector3) -> float:   # el faldón cae sobre el pantalón
			return 0.008 + 0.022 * clampf((hips - p.y) / 0.12, 0.0, 1.0))], false)


func _chest() -> ArrayMesh:
	var waist := joint("spine_02").y - 0.005
	var neck := joint("neck_01").y
	var side := joint("upperarm_l").x
	var shapes := [_plate_of(func(p: Vector3) -> float:   # peto y espaldar
			var armhole := side - 0.012 - absf(p.x) if p.y > neck - 0.17 else 1.0
			return minf(minf(minf(p.y - waist, neck + 0.01 - p.y), armhole), _from_neck(p) - 0.088 if p.y > neck - 0.09 else 1.0),
			func(p: Vector3) -> float: return 0.02 + 0.014 * maxf(0.0, 1.0 - absf(p.x) / 0.07) * (1.0 if p.z > 0.0 else 0.0))]
	for i in 3:   # láminas del vientre, cada una sobre la siguiente
		var top := waist + 0.022 - i * 0.052
		shapes.append(_plate_of(func(p: Vector3) -> float: return minf(top - p.y, p.y - top + 0.066) if absf(p.x) < 0.24 else -1.0,
				0.017 + i * 0.007 + (0.006 if i == 2 else 0.0)))
	shapes.append(_plate_of(func(p: Vector3) -> float:   # gola
			return minf(minf(p.y - neck + 0.035, neck + 0.035 - p.y), 0.13 - _from_neck(p)), 0.017))
	var thigh := joint("thigh_l")
	shapes.append(_plate_of(func(p: Vector3) -> float:   # escarcelas: cuelgan sobre los muslos
			var around := (absf(p.x) - thigh.x) * 0.75 + (p.z - thigh.z) * 0.66
			return minf(minf(thigh.y + 0.005 - p.y, p.y - thigh.y + 0.17), minf(around - 0.03, absf(p.x) - 0.035)), 0.034))
	return _piece(shapes)


func _arms() -> ArrayMesh:
	var shoulder := joint("upperarm_l")
	var elbow := joint("lowerarm_l").x
	var wrist := joint("hand_l").x
	var tube := func(from: float, to: float, distance: Variant, bottom := -1.0) -> ArmorSmith.Shape:
		return _plate_of(func(p: Vector3) -> float:
				return minf(minf(absf(p.x) - from, to - absf(p.x)), p.y - shoulder.y - bottom), distance)
	var length := elbow - shoulder.x
	return _piece([
		tube.call(shoulder.x - 0.045, shoulder.x + length * 0.36, func(p: Vector3) -> float:   # hombrera
				return 0.03 + 0.012 * clampf((p.y - shoulder.y) / 0.06, 0.0, 1.0), -0.035),
		tube.call(shoulder.x + length * 0.3, shoulder.x + length * 0.55, 0.021, -0.04),
		tube.call(shoulder.x + length * 0.5, elbow - 0.055, 0.014),
		tube.call(elbow - 0.05, elbow + 0.05, func(p: Vector3) -> float:   # codal
				return 0.017 + 0.014 * maxf(0.0, 1.0 - absf(absf(p.x) - elbow) / 0.05)),
		tube.call(elbow + 0.055, wrist - 0.015, 0.014),
		tube.call(wrist - 0.02, wrist + 0.035, func(p: Vector3) -> float: return 0.012 + maxf(0.0, wrist - absf(p.x)) * 0.5),
		tube.call(wrist + 0.03, wrist + 0.1, 0.009, 0.004),   # dorso de la mano
	])


func _gloves() -> ArrayMesh:
	var wrist := joint("hand_l").x
	return _piece([ArmorSmith.lift(ArmorSmith.cut(_body, func(p: Vector3) -> float: return absf(p.x) - wrist + 0.03), 0.003)], false)


# --- Cabeza ---------------------------------------------------------------------

func _coif() -> ArrayMesh:
	var neck := joint("neck_01").y
	var chin := joint("Head").y
	return _piece([ArmorSmith.lift(ArmorSmith.cut(_body, func(p: Vector3) -> float:
			var face := chin + 0.005 - p.y if p.z > 0.0 else chin + 0.1 - p.y
			return minf(minf(p.y - neck + 0.04, face), 0.125 - _from_neck(p))), 0.009)], false)


## Cúpula alrededor del cráneo que baja recta hasta 'bottom'.
func _dome(gap: float, bottom: float, crest: float) -> ArmorSmith.Shape:
	var center := _head_box.get_center()
	var radius := Vector2(_head_box.size.x, _head_box.size.z) * 0.5 + Vector2(gap, gap)
	var middle := joint("Head").y + 0.115
	var top := _head_box.end.y + gap + 0.004
	var at := func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var y := lerpf(top, middle, 1.0 - cos(v / 0.6 * PI * 0.5)) if v < 0.6 else lerpf(middle, bottom, (v - 0.6) / 0.4)
		var scale := sqrt(maxf(0.0, 1.0 - pow((y - middle) / (top - middle), 2.0))) if v < 0.6 else 1.0
		var back := clampf(-cos(angle), 0.0, 1.0)
		if v > 0.6:   # se cierra hacia el mentón y se abre en la nuca
			scale += (0.2 * back - 0.1 * (1.0 - back)) * pow((v - 0.6) / 0.4, 1.6)
		var point := Vector3(center.x + sin(angle) * radius.x * scale, y, center.z + cos(angle) * radius.y * scale)
		var ridge := crest * maxf(0.0, 1.0 - absf(point.x) / 0.022)
		return point + Vector3(0.0, ridge * (1.0 - scale * 0.7), signf(cos(angle)) * ridge * scale) * (1.0 if v < 0.6 else 0.0)
	return ArmorSmith.grid(72, 40, at, func(_u: float, _v: float) -> Dictionary: return {"Head": 1.0})


## Yelmo abierto: carrilleras, nasal corto y cubrenuca. La cara queda a la vista.
func _helm() -> ArrayMesh:
	var head := joint("Head").y
	var brow := head + 0.137
	var shell := ArmorSmith.cut(_dome(0.02, head - 0.035, 0.012), func(p: Vector3) -> float:
			if p.z < 0.0:
				return 1.0
			var opening := minf(0.058 - absf(p.x), brow + absf(p.x) * 0.15 - p.y)
			var nasal := minf(0.011 - absf(p.x), p.y - head - 0.085)
			return maxf(-opening, nasal))
	var band := ArmorSmith.lift(ArmorSmith.cut(_dome(0.02, head - 0.035, 0.0), func(p: Vector3) -> float:
			return minf(brow + 0.028 - p.y, p.y - brow - 0.004)), 0.004)   # banda de la frente
	return _piece([shell, band])


func _cap() -> ArrayMesh:
	var head := joint("Head").y
	var edge := func(p: Vector3) -> float:   # sobre las cejas; cubre orejas y nuca
		return p.y - lerpf(head + 0.14, head + 0.012, smoothstep(0.045, -0.02, p.z))
	var dome := _dome(0.014, head - 0.02, 0.006)
	var shell := ArmorSmith.cut(dome, edge)
	var trim := ArmorSmith.lift(ArmorSmith.cut(dome, func(p: Vector3) -> float: return minf(edge.call(p), 0.022 - edge.call(p))), 0.004)
	var strap := ArmorSmith.lift(ArmorSmith.cut(dome, func(p: Vector3) -> float: return minf(0.014 - absf(p.x), edge.call(p))), 0.004)
	return _piece([shell, trim, strap])


# --- Piernas --------------------------------------------------------------------

func _legs_mail() -> ArrayMesh:
	var top := joint("spine_01").y - 0.01
	var ankle := joint("foot_l").y + 0.06
	return _piece([ArmorSmith.lift(ArmorSmith.cut(_body, func(p: Vector3) -> float:
			return minf(top - p.y, p.y - ankle) if absf(p.x) < 0.3 else -1.0), 0.007)], false)


## Placa de la pierna entre dos alturas. 'cover' < 0 la deja abierta por detrás y por dentro.
func _leg_plate(from: float, to: float, distance: Variant, cover := 1.0) -> ArmorSmith.Shape:
	var hip := joint("thigh_l")
	var knee := joint("calf_l")
	var ankle := joint("foot_l")
	return _plate_of(func(p: Vector3) -> float:
			var axis := hip.lerp(knee, clampf((hip.y - p.y) / (hip.y - knee.y), 0.0, 1.0)) if p.y > knee.y \
					else knee.lerp(ankle, clampf((knee.y - p.y) / (knee.y - ankle.y), 0.0, 1.0))
			var around := (absf(p.x) - axis.x) * 0.55 + (p.z - axis.z) * 0.83
			return minf(minf(p.y - from, to - p.y), minf(around + cover, absf(p.x) - 0.012)) if absf(p.x) < 0.3 else -1.0, distance)


func _legs() -> ArrayMesh:
	var hip := joint("thigh_l").y
	var knee := joint("calf_l").y
	return _piece([
		_leg_plate(knee + 0.045, hip - 0.1, 0.017, 0.02),   # quijote
		_leg_plate(knee - 0.055, knee + 0.065, func(p: Vector3) -> float:   # rodillera
				return 0.018 + 0.02 * maxf(0.0, 1.0 - absf(p.y - knee) / 0.06), 0.005),
	])


func _feet() -> ArrayMesh:
	var knee := joint("calf_l").y
	var ankle := joint("foot_l").y
	var shapes := [_leg_plate(ankle + 0.045, knee - 0.06, 0.02)]   # greba
	for i in 4:   # escarpe: láminas del empeine a la punta
		var from := joint("foot_l").z - 0.03 + i * 0.052
		shapes.append(ArmorSmith.lift(ArmorSmith.cut(_shoe, func(p: Vector3) -> float:
				return minf(minf(p.z - from, from + 0.066 - p.z if i < 3 else 1.0), minf(p.y - 0.018, ankle + 0.055 - p.y))), 0.012 - i * 0.002))
	return _piece(shapes)


## Zapato bajo la armadura: la caña quedaría asomando por la greba.
func _boots() -> ArrayMesh:
	var top := joint("foot_l").y + 0.08
	return _piece([ArmorSmith.lift(ArmorSmith.cut(_shoe, func(p: Vector3) -> float: return top - p.y), 0.002)], false)


# --- Capa -----------------------------------------------------------------------

func _mantle() -> ArrayMesh:
	var neck := joint("neck_01").y
	var side := joint("upperarm_l").x
	return _piece([_plate_of(func(p: Vector3) -> float:
			var drop := 0.055 if p.z > -0.03 else 0.12
			return minf(minf(minf(p.y - neck + drop, neck + 0.02 - p.y), side + 0.01 - absf(p.x)), _from_neck(p) - 0.075), 0.042)])


func cape_joint(index: int) -> Vector3:
	return Vector3(0.0, joint("neck_01").y - 0.05 - CAPE_LENGTH / CAPE_BONES * index, joint("spine_03").z - 0.235)


## Paño que cuelga de los hombros, repartido entre los huesos "cape_1".."cape_4".
func cape(skin: Skin) -> ArrayMesh:
	var top := joint("neck_01").y - 0.02
	var half := joint("upperarm_l").x + 0.005
	var back := cape_joint(0).z
	var at := func(u: float, v: float) -> Vector3:
		var side := u * 2.0 - 1.0
		var width := lerpf(half, half + 0.13, v)
		var folds := sin(side * 13.0) * 0.016 * smoothstep(0.05, 0.7, v)
		var wrap := 0.13 * side * side * (1.0 - 0.85 * smoothstep(0.0, 0.3, v))   # abraza los hombros
		return Vector3(side * width, top - 0.03 * side * side * (1.0 - v) - v * (CAPE_LENGTH - 0.03), back + wrap + folds)
	var weight := func(_u: float, v: float) -> Dictionary:
		var place := v * CAPE_BONES
		var bone := clampi(int(place) + 1, 1, CAPE_BONES)
		var blend := clampf(place - (bone - 1), 0.0, 1.0)
		var before := "spine_03" if bone == 1 else "cape_%d" % (bone - 1)
		var share := smoothstep(-0.5, 0.5, blend) if bone > 1 else smoothstep(0.0, 0.4, blend)
		return {before: 1.0 - share, "cape_%d" % bone: share}
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	ArmorSmith.forge(tool, ArmorSmith.grid(28, 24, at, weight, false), skin, false)
	tool.index()
	tool.generate_tangents()
	return tool.commit()
