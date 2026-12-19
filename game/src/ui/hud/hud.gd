## HUD del jugador: barras de vida, stamina, mana y postura, aviso de agotamiento,
## barra de habilidades (AbilityBar) y la pantalla oscura de la Ceguera.
class_name Hud
extends CanvasLayer

@export var player: Player
## Ceguera: color que cubre el mundo (las barras siguen visibles).
@export var blind_color := Color.BLACK
@export var blind_fade_in := 0.15    ## Segundos en oscurecerse
@export var blind_fade_out := 0.5    ## Segundos en volver a ver

var _blind_overlay: ColorRect

@onready var _health_bar: StatBar = %HealthBar
@onready var _stamina_bar: StatBar = %StaminaBar
@onready var _mana_bar: StatBar = %ManaBar
@onready var _poise_bar: StatBar = %PoiseBar
@onready var _exhausted_label: Label = %ExhaustedLabel
@onready var _equipment_label: Label = %EquipmentLabel


func _ready() -> void:
	_exhausted_label.visible = false
	_create_blind_overlay()
	if player == null:
		push_error("Hud: falta asignar 'player'.")
		return
	if not player.is_node_ready():
		await player.ready
	_bind(player.stats)
	(%AbilityBar as AbilityBar).bind(player)
	(%AbilityMenu as AbilityMenu).bind(player)
	(%ComboMenu as ComboMenu).bind(player)
	(%CharacterMenu as CharacterMenu).bind(player)
	player.equipment.equipment_changed.connect(func(_s: EquipmentSlot.Slot, _i: EquipmentData) -> void: _update_equipment_label())
	_update_equipment_label()


func _bind(stats: StatsComponent) -> void:
	_health_bar.bind(stats.health)
	_stamina_bar.bind(stats.stamina)
	_mana_bar.bind(stats.mana)
	_poise_bar.bind(stats.poise)
	stats.stamina.exhausted_changed.connect(_on_exhausted_changed)


## Ej.: "Peso 20 / 60 (33 %) · Armadura 40"
func _update_equipment_label() -> void:
	var equipment := player.equipment
	var summary := equipment.summary
	_equipment_label.text = "Peso %d / %d (%d %%) · Armadura %d" % [
		summary.total_weight, equipment.carry_capacity,
		roundi(summary.load_ratio * 100.0), roundi(player.stats.get_physical_armor()),
	]


## Capa de ceguera: primer hijo, así queda detrás de las barras y la barra de habilidades.
func _create_blind_overlay() -> void:
	_blind_overlay = ColorRect.new()
	_blind_overlay.name = "BlindOverlay"
	_blind_overlay.color = blind_color
	_blind_overlay.modulate.a = 0.0
	_blind_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_blind_overlay)
	move_child(_blind_overlay, 0)


func _process(delta: float) -> void:
	if player == null or player.stats == null:
		return
	var blinded := player.stats.effects.is_blinded()
	var rate := 1.0 / (blind_fade_in if blinded else blind_fade_out)
	_blind_overlay.modulate.a = move_toward(_blind_overlay.modulate.a, 1.0 if blinded else 0.0, rate * delta)


func _on_exhausted_changed(is_exhausted: bool) -> void:
	_exhausted_label.visible = is_exhausted
