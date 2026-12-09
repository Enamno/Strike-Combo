## Un espacio de la barra de habilidades: ícono (o iniciales), tecla, enfriamiento
## (se oscurece de arriba hacia abajo con los segundos que faltan) y si se puede usar.
class_name AbilitySlotView
extends Control

const SIZE := Vector2(60, 60)

var key_text := ""
var ability: AbilityData
var cooldown_ratio := 0.0       ## 1 = recién empezado, 0 = listo
var cooldown_seconds := 0.0
var usable := true
var highlighted := false        ## Se está lanzando


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var font := get_theme_default_font()
	draw_rect(rect, Color(0.08, 0.08, 0.1, 0.8))

	if ability:
		if ability.icon:
			draw_texture_rect(ability.icon, rect.grow(-4), false)
		else:
			_draw_centered(font, _initials(ability.display_name), rect.get_center() + Vector2(0, 6), 18, Color.WHITE)
		if not usable and cooldown_ratio <= 0.0:   # falta recurso o el arma no cumple
			draw_rect(rect, Color(0.5, 0.1, 0.1, 0.45))
		if cooldown_ratio > 0.0:
			draw_rect(Rect2(0, 0, size.x, size.y * cooldown_ratio), Color(0, 0, 0, 0.65))
			_draw_centered(font, "%.1f" % cooldown_seconds, rect.get_center() + Vector2(0, 6), 16, Color(1, 1, 1))

	var border := Color(1, 0.85, 0.3) if highlighted else Color(0.6, 0.6, 0.65)
	draw_rect(rect, border, false, 2.0)
	if key_text != "":
		draw_string_outline(font, Vector2(4, 14), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		draw_string(font, Vector2(4, 14), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


func _draw_centered(font: Font, text: String, center: Vector2, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(center.x - width / 2.0, center.y)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color.BLACK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## "Bola de fuego" -> "BF"
static func _initials(text: String) -> String:
	var result := ""
	for word in text.split(" ", false):
		if word.length() > 2 or result.is_empty():
			result += word[0].to_upper()
	return result.left(3)
