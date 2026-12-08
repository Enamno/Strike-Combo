## Simulación de balance: duelos 1v1 IA contra IA entre 6 personajes, cada uno con
## UN atributo al máximo (80 puntos = 20 en cada una de sus 4 estadísticas) y el resto en 0.
## Todos usan la misma IA (Enemy) y el mismo equipo (espada + escudo + casco + pecho).
## Todos contra todos, ROUNDS duelos por pareja; los duelos corren en paralelo, separados.
##
## Uso (rápido, sin esperar tiempo real):
##   godot --headless --fixed-fps 60 --path game --script res://tests/sim/balance_duel.gd
## Opciones (tras --): rounds=N, naked (sin equipo, a puños), debug
extends SceneTree

var ROUNDS := 20                  ## Duelos por pareja (cambiar con: -- rounds=N)
var _debug := false               ## -- debug: imprime el estado del primer duelo
var _naked := false               ## -- naked: sin armas ni armaduras (puños, solo estadísticas)
const MAX_SECONDS := 120.0        ## Duelo sin ganador en este tiempo = empate
const SPACING := 60.0             ## Distancia entre duelos simultáneos
const ENEMY_SCENE := preload("res://src/entities/enemies/enemy.tscn")
const ATTRIBUTES: Array[StringName] = [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]
const NAMES := {&"strength": "Fuerza", &"dexterity": "Destreza", &"constitution": "Constitución",
	&"intelligence": "Inteligencia", &"wisdom": "Sabiduría", &"charisma": "Carisma"}

var _wins := {}
var _losses := {}
var _draws := {}
var _vs := {}          ## "a|b" -> victorias de a sobre b
var _durations: Array[float] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("rounds="):
			ROUNDS = int(arg.get_slice("=", 1))
		elif arg == "debug":
			_debug = true
		elif arg == "naked":
			_naked = true
	for a in ATTRIBUTES:
		_wins[a] = 0; _losses[a] = 0; _draws[a] = 0
	_run.call_deferred()


func _run() -> void:
	var pairs: Array = []
	for i in ATTRIBUTES.size():
		for j in range(i + 1, ATTRIBUTES.size()):
			pairs.append([ATTRIBUTES[i], ATTRIBUTES[j]])

	for round_index in ROUNDS:
		var world := _make_world(pairs.size())
		var duels: Array = []
		for k in pairs.size():
			# Alterna quién empieza a cada lado para no favorecer a nadie
			var flip := round_index % 2 == 1
			var a: StringName = pairs[k][1] if flip else pairs[k][0]
			var b: StringName = pairs[k][0] if flip else pairs[k][1]
			duels.append(_spawn_duel(world, k, a, b))
		await _fight(duels)
		world.queue_free()
		await process_frame
		print("Ronda %d/%d lista" % [round_index + 1, ROUNDS])

	_report()
	quit()


func _make_world(count: int) -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SPACING * count + 40.0, 1.0, 80.0)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(SPACING * (count - 1) * 0.5, -0.5, 0.0)
	world.add_child(floor_body)
	return world


func _spawn_duel(world: Node3D, index: int, a: StringName, b: StringName) -> Dictionary:
	var center := Vector3(SPACING * index, 0.0, 0.0)
	var fighter_a := _spawn(world, a, center + Vector3(-2.5, 0.0, 0.0))
	var fighter_b := _spawn(world, b, center + Vector3(2.5, 0.0, 0.0))
	fighter_a.forced_target = fighter_b
	fighter_b.forced_target = fighter_a
	return {"a": a, "b": b, "fa": fighter_a, "fb": fighter_b, "done": false}


func _spawn(world: Node3D, attribute: StringName, at: Vector3) -> Enemy:
	var fighter: Enemy = ENEMY_SCENE.instantiate()
	var attributes := Attributes.new()
	attributes.set(attribute, Attributes.MAX_ATTRIBUTE_POINTS)
	fighter.get_node("StatsComponent").attributes = attributes   # antes de _ready
	if _naked:   # sin equipo: pelean con los puños (bono 0) y bloquean con los brazos
		var equipment: EquipmentComponent = fighter.get_node("EquipmentComponent")
		equipment.starting_main_hand = null
		equipment.starting_off_hand = null
		equipment.starting_armor = []
	fighter.display_name = NAMES[attribute]
	fighter.detection_range = 1000.0
	fighter.respawn_delay = 9999.0   # no reaparece: el duelo termina con la primera muerte
	fighter.position = at
	world.add_child(fighter)
	return fighter


func _fight(duels: Array) -> void:
	var elapsed := 0.0
	var pending := duels.size()
	while pending > 0 and elapsed < MAX_SECONDS:
		await physics_frame
		elapsed += 1.0 / Engine.physics_ticks_per_second
		if _debug and fmod(elapsed, 2.0) < 1.0 / Engine.physics_ticks_per_second:
			var d0: Dictionary = duels[0]
			print("t=%.0f %s %s hp=%.0f pos=%s | %s %s hp=%.0f pos=%s" % [elapsed, d0.a, d0.fa.state_machine.current_state.name, d0.fa.stats.health.current, d0.fa.global_position.snapped(Vector3.ONE * 0.1), d0.b, d0.fb.state_machine.current_state.name, d0.fb.stats.health.current, d0.fb.global_position.snapped(Vector3.ONE * 0.1)])
		for duel in duels:
			if duel.done:
				continue
			var dead_a: bool = duel.fa.is_dead()
			var dead_b: bool = duel.fb.is_dead()
			if dead_a or dead_b:
				duel.done = true
				pending -= 1
				_durations.append(elapsed)
				if dead_a and dead_b:
					_draw(duel.a, duel.b)
				else:
					_win(duel.b if dead_a else duel.a, duel.a if dead_a else duel.b)
				duel.fa.forced_target = null
				duel.fb.forced_target = null
				duel.fa.process_mode = Node.PROCESS_MODE_DISABLED
				duel.fb.process_mode = Node.PROCESS_MODE_DISABLED
	for duel in duels:
		if not duel.done:
			_draw(duel.a, duel.b)


func _win(winner: StringName, loser: StringName) -> void:
	_wins[winner] += 1
	_losses[loser] += 1
	var key := "%s|%s" % [winner, loser]
	_vs[key] = _vs.get(key, 0) + 1


func _draw(a: StringName, b: StringName) -> void:
	_draws[a] += 1
	_draws[b] += 1


func _report() -> void:
	var games := ROUNDS * (ATTRIBUTES.size() - 1)
	var order := ATTRIBUTES.duplicate()
	order.sort_custom(func(x, y): return _wins[x] > _wins[y])
	print("\n=== RESULTADO (%d duelos por personaje, %d por pareja, %s) ===" % [games, ROUNDS, "sin equipo, a puños" if _naked else "espada, escudo, casco y pecho"])
	print("%-14s %5s %5s %5s %7s" % ["Atributo", "Gana", "Pierde", "Empata", "% gana"])
	for a in order:
		print("%-14s %5d %5d %5d %6.0f%%" % [NAMES[a], _wins[a], _losses[a], _draws[a], 100.0 * _wins[a] / games])
	print("\n=== CARA A CARA (victorias fila contra columna) ===")
	var header := "%-14s" % ""
	for b in order:
		header += " %5s" % NAMES[b].substr(0, 5)
	print(header)
	for a in order:
		var line := "%-14s" % NAMES[a]
		for b in order:
			line += "     -" if a == b else " %5d" % _vs.get("%s|%s" % [a, b], 0)
		print(line)
	_durations.sort()
	if not _durations.is_empty():
		print("\nDuración del duelo: mediana %.1f s, mín %.1f s, máx %.1f s" % [
			_durations[_durations.size() / 2], _durations[0], _durations[-1]])
