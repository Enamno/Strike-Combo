## Genera la versión "pintada" (color y relieve) de cada carpeta de assets/textures.
## Volver a correrlo al agregar texturas o cambiar los valores. Necesita ventana (usa la GPU):
##   godot --path game --script res://src/debug/texture_painter/texture_painter.gd
extends SceneTree

const FOLDER := "res://assets/textures"
const SHADER := preload("res://src/debug/texture_painter/painterly.gdshader")
const QUALITY := 0.92
const COLOR_SETTINGS := {"radius": 5, "contrast": 0.8, "saturation": 1.1}
const NORMAL_SETTINGS := {"radius": 4, "contrast": 1.0, "saturation": 1.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for texture_name in DirAccess.get_directories_at(FOLDER):
		var base := "%s/%s/%s" % [FOLDER, texture_name, texture_name]
		await _paint(base + "_diff.jpg", base + "_diff_painted.jpg", COLOR_SETTINGS)
		await _paint(base + "_nor_gl.jpg", base + "_nor_gl_painted.jpg", NORMAL_SETTINGS)
		print("Pintada: ", texture_name)
	quit()


func _paint(from: String, to: String, settings: Dictionary) -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(from))
	image.generate_mipmaps()   # el último mipmap es el color promedio
	var viewport := SubViewport.new()
	viewport.size = image.get_size()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("source", ImageTexture.create_from_image(image))
	for key: String in settings:
		material.set_shader_parameter(key, settings[key])
	var rect := ColorRect.new()
	rect.size = image.get_size()
	rect.material = material
	viewport.add_child(rect)
	root.add_child(viewport)
	for i in 3:
		await process_frame
	var result := viewport.get_texture().get_image()
	result.convert(Image.FORMAT_RGB8)
	result.save_jpg(ProjectSettings.globalize_path(to), QUALITY)
	viewport.free()
