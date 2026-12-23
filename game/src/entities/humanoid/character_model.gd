## Cuerpo visible de un personaje: modelo con esqueleto, ropa y animaciones.
##
## Solo dibuja. Los golpes los sigue llevando el Mannequin (invisible), así que el alcance y
## el balance no dependen de la animación: aquí cada clip se estira o encoge para que el
## arma pase justo durante la fase activa del golpe.
##
## Capas de la animación, de abajo hacia arriba:
##   caminar/correr según la velocidad → salto → guardia (torso) → acción → manos cerradas
##
## La ropa sigue al equipo: cada pieza puesta muestra sus prendas; sin pieza, ropa de pueblo.
class_name CharacterModel
extends Node3D

enum Sex { MALE, FEMALE }

const SCENES := {
	Sex.MALE: preload("res://assets/models/characters/male.scn"),
	Sex.FEMALE: preload("res://assets/models/characters/female.scn"),
}
const ANIMATIONS := preload("res://assets/animations/humanoid.res")
const SKELETON := "Skeleton3D"

## Momento del clip en que el arma va golpeando [inicio, fin] y hasta dónde usarlo
## (los tiempos salen del informe de character_builder.gd).
const STRIKES := {
	"slash_a": [0.2, 0.3, 1.1], "slash_b": [0.2, 0.3, 1.2], "slash_c": [0.58, 0.72, 1.6],
	"jab": [0.12, 0.2, 0.7], "cross": [0.16, 0.24, 0.8], "hook": [0.2, 0.28, 0.9],
	"shield_bash": [0.03, 0.2, 0.8],
}
const NOTHING := -1
const LIGHT := ArmorData.Tier.LIGHT
const MEDIUM := ArmorData.Tier.MEDIUM
const HEAVY := ArmorData.Tier.HEAVY
## Prendas por espacio de equipo, según el peso de la pieza puesta (NOTHING = sin pieza).
## Ligera = tela; media = las mismas prendas en cuero y con refuerzos; pesada = malla y placas.
const CLOTHES := {
	EquipmentSlot.Slot.HELMET: {
		NOTHING: ["Hair", "Head"], LIGHT: ["Ranger_Head_Hood", "Face"],
		MEDIUM: ["Medium_Helm", "Head"], HEAVY: ["Heavy_Helm", "Heavy_Coif", "Head"]},
	EquipmentSlot.Slot.CHEST: {
		NOTHING: ["Peasant_Body", "Peasant_Arms", "Hands"], LIGHT: ["Ranger_Body", "Ranger_Arms"],
		MEDIUM: ["Ranger_Body", "Ranger_Body_Belts", "Ranger_Arms", "Ranger_Arms_Bracer", "Ranger_Acc_Pauldron"],
		HEAVY: ["Heavy_Mail", "Heavy_Chest", "Heavy_Arms", "Heavy_Gloves"]},
	EquipmentSlot.Slot.KNEES: {
		NOTHING: ["Peasant_Legs"], LIGHT: ["Ranger_Legs"],
		MEDIUM: ["Ranger_Legs", "Ranger_Feet_Knee"], HEAVY: ["Heavy_Legs_Mail", "Heavy_Legs"]},
	EquipmentSlot.Slot.BOOTS: {
		NOTHING: ["Peasant_Feet"], LIGHT: ["Ranger_Feet_Boots"],
		MEDIUM: ["Ranger_Feet_Boots"], HEAVY: ["Heavy_Boots", "Heavy_Feet"]},
	EquipmentSlot.Slot.CAPE: {
		NOTHING: [], LIGHT: ["Cape", "Cape_Mantle"], MEDIUM: ["Cape", "Cape_Mantle"], HEAVY: ["Cape", "Cape_Mantle"]},
}
const LEATHER := preload("res://assets/models/characters/ranger_leather.tres")
const ALWAYS := ["Eyes", "Eyebrows"]
const GUARD_TIME := 0.4     ## Instante de "sword_block" que se usa como guardia
const FADE_IN := 0.1
const FADE_OUT := 0.2
const FLASH_ALPHA := 0.65

var sex := Sex.MALE
var hair := "Hair_SimpleParted"
var cloth_tint := Color.WHITE   ## Tiñe la ropa (distingue a los bandidos)

var _root: Node3D
var _skeleton: Skeleton3D
var _tree: AnimationTree
var _graph: AnimationNodeBlendTree
var _worn := {}             # EquipmentSlot.Slot -> ArmorData.Tier (o NOTHING)
var _held := {}             # "r"/"l" -> Node3D con la copia visible del arma
var _attachments := {}      # nombre -> Node3D donde se cuelga cada cosa
var _flash_material := StandardMaterial3D.new()
var _flash_tween: Tween
var _two_hand: TwoHandGrip
var _cape: CapeSway
var _tinted := {}           # material original -> copia teñida

# Acción en curso: el tiempo del clip se obtiene de _keys = [[segundo real, segundo del clip], ...]
var _keys: Array = []
var _elapsed := 0.0
var _hold := false          # se queda en la última pose hasta stop_action()
var _slot := 0              # las acciones alternan entre dos nodos para fundirse entre sí
var _slot_blend := 0.0
var _action_weight := 0.0
var _guard_weight := 0.0
var _guarding := false
var _air_weight := 0.0
var _turn := 0.0            # giro extra del modelo (esquiva y golpe giratorio)
var _spin := Vector3.ZERO   # [inicio, fin, sentido] del giro completo


func _ready() -> void:
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.albedo_color.a = 0.0
	_build()


## Cambia cuerpo y peinado (los mantiene vestidos y armados igual).
func set_appearance(new_sex: Sex, new_hair: String) -> void:
	if new_sex == sex and new_hair == hair:
		return
	sex = new_sex
	hair = new_hair
	if is_node_ready():
		_build()


## Viste un espacio con una pieza de ese peso (NOTHING = sin pieza).
func set_worn(slot: EquipmentSlot.Slot, tier: int) -> void:
	_worn[slot] = tier
	_refresh_clothes()


## Muestra en la mano una copia de lo que cuelga del Mannequin (null = mano vacía).
func set_held(side: String, item: Node3D) -> void:
	if _held.has(side):
		_held[side].queue_free()
		_held.erase(side)
	if item:
		var copy := Node3D.new()
		copy.set_meta("shield", item is Weapon and not item.data is WeaponData)
		copy.set_meta("two_handed", item is Weapon and item.data is WeaponData and item.data.is_two_handed())
		for child in item.get_children():
			if child is MeshInstance3D:
				var mesh: MeshInstance3D = child.duplicate()
				mesh.visible = true
				copy.add_child(mesh)
				child.visible = false
		if copy.get_child_count() == 0:   # los puños no tienen malla
			copy.free()
		else:
			_held[side] = copy
			_hang(side)
	_refresh_stance()


func has_shield() -> bool:
	return _held.has("l") and _held.l.get_meta("shield", false)


# --- Acciones -----------------------------------------------------------------

func play_attack(right: bool, attack: AttackData, speed: float) -> void:
	var clip := "slash_a"
	match attack.motion:
		AttackData.Motion.SWING:
			clip = "slash_a" if attack.swing_from_degrees < attack.swing_to_degrees else "slash_b"
		AttackData.Motion.OVERHEAD:
			clip = "slash_c"
		AttackData.Motion.UPPERCUT:
			clip = "hook"
		AttackData.Motion.THRUST:
			clip = "shield_bash" if not right and has_shield() else ("cross" if right else "jab")
	var strike: Array = STRIKES[clip]
	var startup := attack.startup_time / speed
	var hit_end := startup + attack.active_time / speed
	if not right and ANIMATIONS.has_animation(clip + "_left"):
		clip += "_left"
	_play(clip, [[0.0, 0.0], [startup, strike[0]], [hit_end, strike[1]], [hit_end + attack.recovery_time / speed, strike[2]]])
	if attack.motion == AttackData.Motion.SPIN:
		_spin = Vector3(startup * 0.6, hit_end + 0.1 / speed, 1.0 if right else -1.0)


## Golpe recibido: se encoge rápido y se recompone durante el resto del retroceso.
func play_hit(duration: float) -> void:
	_play("hit", [[0.0, 0.0], [0.1, 0.16], [duration, 0.33]])


## Sale despedido (repulsión, levantamiento): queda en el aire hasta el final.
func play_fling(duration: float) -> void:
	_play("knockback", [[0.0, 0.0], [0.2, 0.2], [duration, 0.42]])


func play_stagger(duration: float) -> void:
	_play("stagger", [[0.0, 0.0], [minf(0.5, duration * 0.5), 0.5], [duration, 1.07]])


func play_death() -> void:
	_play("death", [[0.0, 0.0], [1.5, 2.4]], true)


## Cae de espaldas, queda tendido y se levanta.
func play_knockdown(lying: float, get_up: float) -> void:
	_play("get_up", [[0.0, 0.0], [lying, 0.0], [lying + get_up, 1.5]])


## Rueda hacia 'direction' (en el espacio del cuerpo).
func play_roll(direction: Vector3, duration: float) -> void:
	_turn = atan2(-direction.x, -direction.z)
	_play("roll", [[0.0, 0.05], [duration, 1.1]])


func play_cast(duration: float) -> void:
	_play("cast", [[0.0, 0.0], [maxf(duration, 0.05), 0.5]], true, true)


func play_cast_release() -> void:
	_play("cast_release", [[0.0, 0.0], [0.4, 0.5]], false, true)


func stop_action() -> void:
	_keys = []
	_hold = false


func set_guard(active: bool) -> void:
	_guarding = active


func flash(color: Color, duration: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_material.albedo_color = Color(color, FLASH_ALPHA)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_material, "albedo_color:a", 0.0, duration)


func _play(clip: String, keys: Array, hold := false, upper_body := false) -> void:
	_slot = 1 - _slot
	(_graph.get_node("clip_%d" % _slot) as AnimationNodeAnimation).animation = clip
	(_graph.get_node("action") as AnimationNodeBlend2).filter_enabled = upper_body
	_keys = keys
	_elapsed = 0.0
	_hold = hold
	_spin = Vector3.ZERO
	if clip != "roll":
		_turn = 0.0
	if _action_weight < 0.05:   # nada que fundir: parte directo en el nodo nuevo
		_slot_blend = _slot


## Lo llama el Mannequin cada cuadro con la velocidad en el espacio del cuerpo.
func update(delta: float, local_velocity: Vector3, airborne: bool) -> void:
	var running := false
	if not _keys.is_empty():
		_elapsed += delta
		running = _hold or _elapsed < _keys[-1][0]
		_tree["parameters/seek_%d/seek_request" % _slot] = _clip_time()
		if not running:
			_keys = []
	_action_weight = move_toward(_action_weight, 1.0 if running else 0.0, delta / (FADE_IN if running else FADE_OUT))
	_slot_blend = move_toward(_slot_blend, _slot, delta / FADE_IN)
	_guard_weight = move_toward(_guard_weight, 1.0 if _guarding else 0.0, delta / FADE_IN)
	_air_weight = move_toward(_air_weight, 1.0 if airborne else 0.0, delta / 0.15)

	var speed := Vector2(local_velocity.x, local_velocity.z).length()
	var backwards := local_velocity.z > 0.3 * speed and speed > 0.2
	_tree["parameters/move/blend_position"] = minf(speed, 7.0)
	_tree["parameters/pace/scale"] = (-1.0 if backwards else 1.0) * maxf(1.0, speed / 7.0)
	_tree["parameters/air/blend_amount"] = _air_weight
	_tree["parameters/guard/blend_amount"] = _guard_weight * (1.0 - _action_weight)
	if not has_shield():
		_tree["parameters/guard_seek/seek_request"] = GUARD_TIME   # hoja en alto, quieta
	_tree["parameters/swap/blend_amount"] = _slot_blend
	_tree["parameters/action/blend_amount"] = _action_weight
	_root.rotation.y = PI + _model_turn(local_velocity, speed, backwards, delta)
	_cape.velocity = local_velocity.rotated(Vector3.UP, -_root.rotation.y)


## Las piernas apuntan hacia donde camina aunque el cuerpo mire a otro lado (bloqueo, emisión).
func _model_turn(velocity: Vector3, speed: float, backwards: bool, delta: float) -> float:
	if _spin != Vector3.ZERO and not _keys.is_empty():
		return TAU * _spin.z * smoothstep(_spin.x, _spin.y, _elapsed)
	var target := 0.0
	if _action_weight > 0.05 and _turn != 0.0:
		return _turn * _action_weight
	if speed > 0.5 and _action_weight < 0.5:
		target = atan2(-velocity.x, -velocity.z)
		if backwards:
			target = wrapf(target + PI, -PI, PI)
		target = clampf(target, -1.0, 1.0)
	return lerp_angle(_root.rotation.y - PI, target, clampf(delta * 10.0, 0.0, 1.0))


func _clip_time() -> float:
	for i in range(1, _keys.size()):
		if _elapsed <= _keys[i][0]:
			return remap(_elapsed, _keys[i - 1][0], _keys[i][0], _keys[i - 1][1], _keys[i][1]) \
					if _keys[i][0] > _keys[i - 1][0] else _keys[i][1]
	return _keys[-1][1]


# --- Construcción ---------------------------------------------------------------

func _build() -> void:
	for side: String in _held:   # las armas se conservan al cambiar de cuerpo
		if _held[side].get_parent():
			_held[side].get_parent().remove_child(_held[side])
	if _root:
		_root.free()
	_root = SCENES[sex].instantiate()
	_root.rotation.y = PI   # el modelo mira a +Z; el juego, a -Z
	add_child(_root)
	_skeleton = _root.get_node(SKELETON)
	for piece: MeshInstance3D in _pieces():
		piece.material_overlay = _flash_material
	_build_attachments()
	_build_tree()
	for side: String in _held:
		_hang(side)
	_refresh_clothes()
	_refresh_stance()


func _pieces() -> Array[Node]:
	return _skeleton.find_children("*", "MeshInstance3D", false, false)


func _refresh_clothes() -> void:
	if _skeleton == null:
		return
	var shown := {}   # prenda -> peso de la pieza a la que pertenece
	for piece: String in ALWAYS:
		shown[piece] = NOTHING
	for slot: EquipmentSlot.Slot in CLOTHES:
		var tier: int = _worn.get(slot, NOTHING)
		for piece: String in CLOTHES[slot][tier]:
			shown[piece] = tier
	for piece: MeshInstance3D in _pieces():
		if piece.name.begins_with("Hair"):
			piece.visible = "Hair" in shown and (piece.name == hair)
		elif piece.name == &"Hands":   # la camisa del hombre deja los antebrazos a la vista
			piece.visible = "Hands" in shown and sex == Sex.MALE
		else:
			var key := _garment(piece.name)
			piece.visible = key in shown
			if piece.visible:
				piece.material_override = _material_for(piece, shown[key])


## Nombre común de una prenda: los paquetes escriben algunas distinto en cada cuerpo.
func _garment(piece: String) -> String:
	if piece.to_lower().begins_with("ranger_feet_knee"):
		return "Ranger_Feet_Knee"
	return piece.trim_suffix("s") if piece.begins_with("Ranger_Acc") else piece


## Cuero para las piezas medias del traje, y el tinte propio del personaje (null = el original).
func _material_for(piece: MeshInstance3D, tier: int) -> Material:
	var suit := piece.name.begins_with("Ranger")
	if not suit and not piece.name.begins_with("Peasant"):
		return null
	var material: BaseMaterial3D = LEATHER if suit and tier == MEDIUM else piece.mesh.surface_get_material(0)
	if cloth_tint == Color.WHITE:
		return material
	if not _tinted.has(material):
		_tinted[material] = material.duplicate()
		_tinted[material].albedo_color = cloth_tint
	return _tinted[material]


## Puntos donde cuelgan las armas. Se calculan de la pose de reposo (brazos en cruz, palmas
## hacia abajo): la hoja (-Y del arma) sale por el lado del pulgar; el escudo, por el dorso.
func _build_attachments() -> void:
	_attachments.clear()
	_two_hand = TwoHandGrip.new()
	_skeleton.add_child(_two_hand)
	_cape = CapeSway.new()
	_skeleton.add_child(_cape)
	for side: String in ["r", "l"]:
		var hand := _rest("hand_" + side)
		var knuckles := _rest("middle_01_" + side).origin
		var along := (knuckles - hand.origin).normalized()
		var thumb := _rest("index_01_" + side).origin - _rest("pinky_01_" + side).origin
		thumb = (thumb - along * thumb.dot(along)).normalized()
		var palm := Vector3.DOWN
		palm = (palm - along * palm.dot(along) - thumb * palm.dot(thumb)).normalized()
		var blade := thumb.rotated(palm, 0.0)
		var grip := Transform3D(Basis(blade.cross(-along).normalized() * -1.0, -blade, along), knuckles - along * 0.01 + palm * 0.03)
		grip.basis.x = grip.basis.y.cross(grip.basis.z)
		_attach("grip_" + side, "hand_" + side, hand.affine_inverse() * grip)
		_two_hand.set("right_grip" if side == "r" else "left_grip", hand.affine_inverse() * grip)

		var forearm := _rest("lowerarm_" + side)
		var arm := (hand.origin - forearm.origin).normalized()
		var plate := Transform3D(Basis(), hand.origin)
		plate.basis.y = -arm
		plate.basis.z = (Vector3.UP - arm * Vector3.UP.dot(arm)).normalized()
		plate.basis.x = plate.basis.y.cross(plate.basis.z)
		_attach("forearm_" + side, "lowerarm_" + side, forearm.affine_inverse() * plate)


func _rest(bone: String) -> Transform3D:
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone(bone))
	return Transform3D(rest.basis.orthonormalized(), rest.origin)


func _attach(attachment_name: String, bone: String, offset: Transform3D) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = offset
	attachment.add_child(holder)
	_attachments[attachment_name] = holder


func _hang(side: String) -> void:
	var place := "forearm_" if _held[side].get_meta("shield", false) else "grip_"
	_attachments[place + side].add_child(_held[side])


## Pose de reposo y manos cerradas según lo que lleva.
func _refresh_stance() -> void:
	if _graph == null:
		return
	var armed := not _held.is_empty()
	(_graph.get_node("move") as AnimationNodeBlendSpace1D).get_blend_point_node(0).animation = "sword_idle" if armed else "idle"
	(_graph.get_node("guard_clip") as AnimationNodeAnimation).animation = "shield_idle" if has_shield() else "sword_block"
	_tree["parameters/fist_r/blend_amount"] = 1.0 if _held.has("r") else 0.0
	var two_handed: bool = _held.has("r") and _held.r.get_meta("two_handed", false)
	_tree["parameters/fist_l/blend_amount"] = 1.0 if _held.has("l") or two_handed else 0.0
	_two_hand.active = two_handed


func _build_tree() -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.add_animation_library("", ANIMATIONS)
	_root.add_child(player)

	_graph = AnimationNodeBlendTree.new()
	var move := AnimationNodeBlendSpace1D.new()
	move.min_space = 0.0
	move.max_space = 7.0
	move.sync = true
	for point: Array in [["idle", 0.0], ["walk", 1.6], ["jog", 4.0], ["sprint", 7.0]]:
		move.add_blend_point(_clip(point[0]), point[1], -1, point[0])
	_graph.add_node("move", move)
	_graph.add_node("pace", AnimationNodeTimeScale.new())
	_graph.connect_node("pace", 0, "move")
	_layer("air", "pace", _add_clip("air_clip", "jump"))

	_add_clip("guard_clip", "shield_idle")
	_graph.add_node("guard_seek", AnimationNodeTimeSeek.new())
	_graph.connect_node("guard_seek", 0, "guard_clip")
	_layer("guard", "air", "guard_seek", _bones_under("spine_01"))
	for i in 2:
		_add_clip("clip_%d" % i, "slash_a")
		_graph.add_node("seek_%d" % i, AnimationNodeTimeSeek.new())
		_graph.connect_node("seek_%d" % i, 0, "clip_%d" % i)
	_layer("swap", "seek_0", "seek_1")
	_layer("action", "guard", "swap", _bones_under("spine_01"))
	(_graph.get_node("action") as AnimationNodeBlend2).filter_enabled = false
	_layer("fist_r", "action", _add_clip("fist_clip_r", "sword_idle"), _bones_under("hand_r", false))
	_layer("fist_l", "fist_r", _add_clip("fist_clip_l", "sword_idle"), _bones_under("hand_l", false))
	_graph.connect_node("output", 0, "fist_l")

	_tree = AnimationTree.new()
	_tree.tree_root = _graph
	_root.add_child(_tree)
	_tree.root_node = NodePath("..")
	_tree.anim_player = NodePath("../AnimationPlayer")
	_tree.active = true


func _clip(animation: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = animation
	return node


func _add_clip(node_name: String, animation: String) -> String:
	_graph.add_node(node_name, _clip(animation))
	return node_name


## Mezcla 'over' sobre 'below'. Con 'bones', solo afecta a esos huesos.
func _layer(layer_name: String, below: String, over: String, bones: Array[String] = []) -> void:
	var blend := AnimationNodeBlend2.new()
	if not bones.is_empty():
		blend.filter_enabled = true
		for bone in bones:
			blend.set_filter_path(NodePath(SKELETON + ":" + bone), true)
	_graph.add_node(layer_name, blend)
	_graph.connect_node(layer_name, 0, below)
	_graph.connect_node(layer_name, 1, over)


func _bones_under(bone: String, include_self := true) -> Array[String]:
	var found: Array[String] = []
	var top := _skeleton.find_bone(bone)
	for i in _skeleton.get_bone_count():
		var ancestor := i
		while ancestor != -1 and ancestor != top:
			ancestor = _skeleton.get_bone_parent(ancestor)
		if ancestor == top and (include_self or i != top):
			found.append(_skeleton.get_bone_name(i))
	return found
