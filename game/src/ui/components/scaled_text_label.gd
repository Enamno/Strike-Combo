## Texto con valores escalados (BBCode de AbilityData.describe).
## Los números salen en naranja; al pasar el mouse encima aparece un globo con el %
## (en naranja) y la estadística de la que sale, p. ej. "120% del daño físico".
class_name ScaledTextLabel
extends RichTextLabel


func _init() -> void:
	bbcode_enabled = true
	fit_content = true
	mouse_filter = Control.MOUSE_FILTER_PASS


## El [hint] trae "120%|daño físico".
func _make_custom_tooltip(for_text: String) -> Object:
	var parts := for_text.split("|")
	if parts.size() != 2:
		return null
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text = "[color=%s]%s[/color] del %s" % [AbilityData.SCALED_COLOR, parts[0], parts[1]]
	return label
