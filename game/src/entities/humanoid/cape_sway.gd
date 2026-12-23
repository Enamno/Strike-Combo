## Mueve los huesos de la capa: cuelga por gravedad, se levanta al avanzar y nunca atraviesa
## la espalda ni las piernas. Es una cuenta simple por hueso, sin simular la tela.
class_name CapeSway
extends SkeletonModifier3D

const BONES := 4
const RADIUS := {"spine_03": 0.2, "spine_01": 0.19, "pelvis": 0.21, "thigh": 0.15, "calf": 0.13}
const RESPONSE := 9.0     ## Rapidez con que la tela sigue al cuerpo
const LIFT := 0.13        ## Cuánto se levanta (rad) por cada m/s
const MAX_LIFT := 1.0

var velocity := Vector3.ZERO   ## En el espacio del modelo (mira a +Z)

var _angles := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])   ## 0 = cuelga recta; positivo = hacia atrás
var _wind := 0.0
var _time := 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var spine := _origin(skeleton, "spine_03") - _origin(skeleton, "pelvis")
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("spine_03")).basis \
			* skeleton.get_bone_global_rest(skeleton.find_bone("spine_03")).basis.inverse()
	var facing := chest.z
	var yaw := atan2(facing.x, facing.z) if Vector2(facing.x, facing.z).length() > 0.4 else 0.0
	# Tendido en el suelo la tela sigue a la espalda en vez de colgar
	var upright := smoothstep(0.35, 0.75, spine.normalized().y)
	var along_spine := atan2(spine.z, spine.y)
	_time += delta
	_wind = lerpf(_wind, clampf(velocity.z * LIFT, 0.0, MAX_LIFT), 1.0 - exp(-4.0 * delta))
	var body := _body_points(skeleton)

	var at := skeleton.get_bone_global_pose(skeleton.find_bone("cape_1")).origin
	for i in BONES:
		var bone := skeleton.find_bone("cape_%d" % (i + 1))
		var length := skeleton.get_bone_rest(skeleton.find_bone("cape_2")).origin.length()
		var turn := Basis(Vector3.UP, yaw * (1.0 - 0.2 * i) * upright)
		var back := -turn.z
		var flutter := sin(_time * (2.0 + _wind * 6.0) - i * 0.9) * (0.015 + 0.09 * _wind)
		var target := lerpf(along_spine, 0.04 + _wind * (0.75 + 0.12 * i) + flutter, upright)
		var angle := lerpf(_angles[i], target, 1.0 - exp(-RESPONSE * delta))
		if upright > 0.0:
			angle = maxf(angle, _clear_angle(at, back, length, body) * upright)
		_angles[i] = angle
		var pose := Transform3D(turn * Basis(Vector3.RIGHT, angle), at)
		skeleton.set_bone_global_pose(bone, pose)
		at += pose.basis * Vector3.DOWN * length


## Inclinación mínima para que el tramo que nace en 'at' pase por detrás del cuerpo.
func _clear_angle(at: Vector3, back: Vector3, length: float, body: Array[Vector4]) -> float:
	var needed := -1.0
	for point in body:
		var below := at.y - point.y
		if below < 0.04 or below > length * 1.15:
			continue
		var behind := (Vector3(point.x, 0.0, point.z) - Vector3(at.x, 0.0, at.z)).dot(back) + point.w
		needed = maxf(needed, atan2(behind, below))
	return minf(needed, 1.35)


## Puntos del cuerpo que la capa debe esquivar: posición y radio.
func _body_points(skeleton: Skeleton3D) -> Array[Vector4]:
	var points: Array[Vector4] = []
	for bone: String in ["spine_03", "spine_01", "pelvis"]:
		var at := _origin(skeleton, bone)
		points.append(Vector4(at.x, at.y, at.z, RADIUS[bone]))
	for side: String in ["_l", "_r"]:
		var hip := _origin(skeleton, "thigh" + side)
		var knee := _origin(skeleton, "calf" + side)
		var ankle := _origin(skeleton, "foot" + side)
		for step: float in [0.33, 0.66, 1.0]:
			var thigh := hip.lerp(knee, step)
			var calf := knee.lerp(ankle, step)
			points.append(Vector4(thigh.x, thigh.y, thigh.z, RADIUS.thigh))
			points.append(Vector4(calf.x, calf.y, calf.z, RADIUS.calf))
	return points


func _origin(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
