## Ejecuta todos los tests de res://tests/unit/ (archivos test_*.gd).
## Uso: godot --headless --path game --script res://tests/test_runner.gd
extends SceneTree

const UNIT_DIR := "res://tests/unit/"


func _initialize() -> void:
	var passed := 0
	var failed := 0

	for file in DirAccess.get_files_at(UNIT_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue

		var script: GDScript = load(UNIT_DIR + file)
		print("\n[%s]" % file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("  FALLA no compila: ", file)
			continue

		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue

			var test_case = script.new()   # instancia nueva por test: sin estado compartido
			test_case.call(method.name)

			if test_case.failures.is_empty():
				passed += 1
				print("  OK    ", method.name)
			else:
				failed += 1
				print("  FALLA ", method.name)
				for msg in test_case.failures:
					print("        - ", msg)

	print("\nResultado: %d OK, %d fallidos" % [passed, failed])
	quit(1 if failed > 0 else 0)
