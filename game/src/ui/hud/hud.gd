## HUD del jugador: barras de vida, stamina, mana y postura, aviso de agotamiento
## y barra de habilidades (AbilityBar).
class_name Hud
extends CanvasLayer

@export var player: Player

@onready var _health_bar: StatBar = %HealthBar
@onready var _stamina_bar: StatBar = %StaminaBar
@onready var _mana_bar: StatBar = %ManaBar
@onready var _poise_bar: StatBar = %PoiseBar
@onready var _exhausted_label: Label = %ExhaustedLabel
@onready var _equipment_label: Label = %EquipmentLabel


func _ready() -> void:
	_exhausted_label.visible = false
	if player == null:
		push_error("Hud: falta asignar 'player'.")
		return
	if not player.is_node_ready():
		await player.ready
	_bind(player.stats)
	(%AbilityBar as AbilityBar).bind(player)
	(%AbilityMenu as AbilityMenu).bind(player)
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


func _on_exhausted_changed(is_exhausted: bool) -> void:
	_exhausted_label.visible = is_exhausted
