## Prueba de humo del cuerpo visible: la ropa y las armas siguen al equipo, el maniquí queda
## oculto, se puede cambiar de cuerpo sin perder nada y las acciones animan y terminan.
## Uso: godot --headless --path game --script res://tests/smoke/smoke_character_model.gd
extends SceneTree

const TEST_SETTINGS := "user://appearance_test.cfg"

var _errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://src/entities/player/player_appearance.gd").settings_path = TEST_SETTINGS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	var arena: Node = load("res://scenes/levels/test_arena.tscn").instantiate()
	arena.get_node("Enemies").free()
	arena.get_node("Dummies").free()
	root.add_child(arena)
	var player: Player = arena.get_node("Player")
	var model := player.body.model
	await _wait(10)

	_check(model.sex == CharacterModel.Sex.MALE, "por defecto, cuerpo de hombre")
	_check(not player.body.get_node("Hips/Chest/Torso").visible, "el maniquí no se ve")
	_check(_shows(model, "Ranger_Body") and not _shows(model, "Peasant_Body"), "con pechera, lleva el traje")
	_check(model._held.has("r") and model.has_shield(), "muestra la espada y el escudo iniciales")

	_check(_shows(model, "Cape") and _shows(model, "Medium_Helm") == false and _shows(model, "Heavy_Helm"), "casco de hierro y capa a la vista")
	var debug: EquipmentDebug = arena.find_children("*", "EquipmentDebug", true, false)[0]
	for look: Array in [[0, "Ranger_Head_Hood"], [1, "Medium_Helm"], [2, "Heavy_Chest"]]:
		debug.equip_set(look[0])
		await _wait(3)
		_check(_shows(model, look[1]), "conjunto %d muestra %s" % look)
	_check(not _shows(model, "Ranger_Body") and _shows(model, "Head"), "la coraza reemplaza al traje y la cara queda visible")

	player.equipment.unequip_armor()
	await _wait(3)
	_check(_shows(model, "Peasant_Body") and not _shows(model, "Ranger_Body"), "sin armadura, ropa de pueblo")
	_check(_shows(model, "Hair_SimpleParted"), "sin casco se ve el pelo")

	player.equipment.equip(load("res://data/weapons/greatsword.tres"), EquipmentSlot.Slot.MAIN_HAND)
	await _wait(3)
	_check(model._two_hand.active and not model.has_shield(), "el mandoble se toma con dos manos y sin escudo")

	var menu: CharacterMenu = arena.get_node("Hud/CharacterMenu")
	menu.open()
	menu._sex_button.pressed.emit()
	menu.close()
	await _wait(3)
	_check(model.sex == CharacterModel.Sex.FEMALE and _shows(model, "Hair_Long"), "el menú cambia a cuerpo de mujer")
	_check(model._held.has("r") and model._held.r.is_inside_tree(), "conserva el arma al cambiar de cuerpo")
	_check(PlayerAppearance.load_sex() == CharacterModel.Sex.FEMALE, "recuerda el cuerpo elegido")

	player.body.play_attack(Mannequin.ArmSide.RIGHT, player.get_combo_steps()[0].attack, 1.0)
	await _wait_seconds(0.4)
	_check(model._action_weight > 0.9, "el golpe se anima")
	await _wait_seconds(1.2)
	_check(is_zero_approx(model._action_weight), "y al terminar vuelve a la pose normal")

	# Retroceso: la animación ocupa todo el tiempo sin control y termina con él
	player.force_flinch(null)
	await _wait_seconds(player.flinch_duration * 0.8)
	_check(player.is_in_state(&"Flinch") and model._action_weight > 0.9, "sigue trastabillando durante el retroceso")
	while player.is_in_state(&"Flinch"):
		await process_frame
	await _wait_seconds(0.3)
	_check(is_zero_approx(model._action_weight), "al recuperar el control ya no queda animación de golpe")

	# En el aire, golpea con el torso y lleva las piernas recogidas
	player.velocity.y = 6.5
	await _wait_seconds(0.25)
	player.state_machine.transition_to(&"Attack")
	await _wait_seconds(0.4)
	_check(not player.is_on_floor() and model._action_weight > 0.9 and model._legs_weight < 0.1 and model._tuck > 0.9,
			"el golpe aéreo no planta las piernas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))

	if _errors.is_empty():
		print("SMOKE OK: cuerpo visible (ropa, armas, cuerpos y animaciones)")
	else:
		for e in _errors:
			print("SMOKE FALLA: ", e)
	quit(0 if _errors.is_empty() else 1)


func _shows(model: CharacterModel, piece: String) -> bool:
	var node := model._skeleton.get_node_or_null(piece) as MeshInstance3D
	return node != null and node.visible


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
