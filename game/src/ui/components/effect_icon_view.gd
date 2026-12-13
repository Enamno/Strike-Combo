## Cuadro de un efecto activo en el HUD: ícono (o iniciales), segundos restantes y
## un oscurecido que crece con el tiempo que pasó. Borde verde = mejora, rojo = debilitación.
class_name EffectIconView
extends Control

const SIZE := Vector2(34, 34)
const BUFF_COLOR := Color(0.35, 0.85, 0.4)
const DEBUFF_COLOR := Color(0.95, 0.3, 0.3)

var effect: StatusEffect
var remaining := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if effect == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	var font := get_theme_default_font()
	draw_rect(rect, Color(0.08, 0.08, 0.1, 0.85))
	if effect.icon:
		draw_texture_rect(effect.icon, rect.grow(-3), false)
	else:
		_draw_centered(font, _initials(effect.display_name), rect.get_center() + Vector2(0, 5), 13)
	var elapsed := 1.0 - clampf(remaining / effect.duration, 0.0, 1.0) if effect.duration > 0.0 else 0.0
	draw_rect(Rect2(0, 0, size.x, size.y * elapsed), Color(0, 0, 0, 0.5))
	draw_string_outline(font, Vector2(2, size.y - 3), "%.0f" % ceilf(remaining),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	draw_string(font, Vector2(2, size.y - 3), "%.0f" % ceilf(remaining), HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	draw_rect(rect, DEBUFF_COLOR if effect.is_debuff else BUFF_COLOR, false, 2.0)


func _draw_centered(font: Font, text: String, center: Vector2, font_size: int) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, Vector2(center.x - width / 2.0, center.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color.BLACK)
	draw_string(font, Vector2(center.x - width / 2.0, center.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


static func _initials(text: String) -> String:
	var result := ""
	for word in text.split(" ", false):
		if word.length() > 2 or result.is_empty():
			result += word[0].to_upper()
	return result.substr(0, 2)
