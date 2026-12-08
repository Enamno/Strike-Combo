## Número (o texto) flotante en el mundo 3D. Sube, se desvanece y se elimina solo.
## Uso: DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.0, 12.0)
##      DamageNumber.spawn_text(get_parent(), posición, "BLOQUEADO", Color.LIGHT_GRAY)
class_name DamageNumber
extends Label3D

const DURATION := 0.7
const RISE := 0.8
const COLOR_DEALT := Color(1.0, 0.9, 0.3)      ## Daño que haces
const COLOR_RECEIVED := Color(1.0, 0.3, 0.3)   ## Daño que recibes
const COLOR_CRITICAL := Color(1.0, 0.5, 0.1)   ## Golpe crítico (con "!")


static func spawn(parent: Node, world_position: Vector3, amount: float, color := COLOR_DEALT, critical := false) -> void:
	if critical:
		spawn_text(parent, world_position, "%d!" % roundi(amount), COLOR_CRITICAL)
	else:
		spawn_text(parent, world_position, str(roundi(amount)), color)


static func spawn_text(parent: Node, world_position: Vector3, text: String, color := COLOR_DEALT) -> void:
	var label := DamageNumber.new()
	label.text = text
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 64
	label.outline_size = 12
	label.pixel_size = 0.005
	parent.add_child(label)
	# Pequeño desvío aleatorio para que los números no se encimen
	label.global_position = world_position + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.1, 0.1))
	label._animate()


func _animate() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + RISE, DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.7).set_delay(DURATION * 0.3)
	tween.chain().tween_callback(queue_free)
