## Lleva la mano izquierda a la empuñadura de un arma de dos manos, sea cual sea la
## animación de la derecha. Resuelve el brazo como dos huesos (hombro → codo → muñeca).
class_name TwoHandGrip
extends SkeletonModifier3D

## Empuñaduras respecto de cada mano (las calcula CharacterModel): la hoja sale por -Y.
var right_grip := Transform3D.IDENTITY
var left_grip := Transform3D.IDENTITY
var spacing := 0.17   ## Separación entre las manos (m)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	var shoulder := skeleton.find_bone("upperarm_l")
	var elbow := skeleton.find_bone("lowerarm_l")
	var hand := skeleton.find_bone("hand_l")
	var grip := skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")) * right_grip
	grip.origin += grip.basis.y.normalized() * spacing   # hacia el pomo
	var goal := grip * left_grip.affine_inverse()

	var a := skeleton.get_bone_global_pose(shoulder)
	var b := skeleton.get_bone_global_pose(elbow)
	var c := skeleton.get_bone_global_pose(hand)
	var upper := a.origin.distance_to(b.origin)
	var lower := b.origin.distance_to(c.origin)
	var reach := goal.origin - a.origin
	var distance := clampf(reach.length(), 0.05, upper + lower - 0.005)
	reach = reach.normalized()

	# El codo se mantiene del lado en que lo dejó la animación
	var bend := (b.origin - a.origin) - reach * (b.origin - a.origin).dot(reach)
	if bend.length_squared() < 0.0001:
		bend = Vector3.DOWN - reach * Vector3.DOWN.dot(reach)
	bend = bend.normalized()
	var along := (upper * upper + distance * distance - lower * lower) / (2.0 * distance)
	var side := sqrt(maxf(upper * upper - along * along, 0.0))
	var new_elbow := a.origin + reach * along + bend * side
	var new_hand := a.origin + reach * distance

	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (new_elbow - a.origin).normalized())) * a.basis
	skeleton.set_bone_global_pose(shoulder, a)
	b = skeleton.get_bone_global_pose(elbow)
	c = skeleton.get_bone_global_pose(hand)
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (new_hand - b.origin).normalized())) * b.basis
	skeleton.set_bone_global_pose(elbow, b)
	c = skeleton.get_bone_global_pose(hand)
	c.basis = goal.basis.orthonormalized()
	skeleton.set_bone_global_pose(hand, c)
