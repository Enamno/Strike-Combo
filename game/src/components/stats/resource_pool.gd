## Valor numérico que se gasta y se regenera (stamina, mana, postura, vida).
##
## Es lógica pura (no es un Node), así se puede testear sin escena.
## La regeneración avanza llamando a tick(delta) cada frame (lo hace StatsComponent).
class_name ResourcePool
extends RefCounted

signal changed(current: float, maximum: float)
signal depleted                                ## Llegó a 0 o menos
signal exhausted_changed(is_exhausted: bool)

var config: PoolConfig
var current: float
var is_exhausted := false

## Modificadores externos (p. ej. del equipamiento). No alteran el PoolConfig compartido.
var max_bonus := 0.0          ## Suma al máximo (postura extra por armadura)

## Multiplicadores de regeneración por origen (p. ej. &"equipment", &"block"). Se multiplican entre sí.
var _regen_modifiers := {}

var maximum: float:
	get:
		return config.maximum + max_bonus

var _regen_cooldown := 0.0


func _init(pool_config: PoolConfig) -> void:
	config = pool_config
	current = config.maximum * config.start_ratio


func get_ratio() -> float:
	return clampf(current / maximum, 0.0, 1.0)


func is_depleted() -> bool:
	return current <= 0.0


## ¿Se puede pagar una acción que cuesta 'amount'?
func can_spend(amount: float) -> bool:
	if is_exhausted:
		return false
	if config.allow_overdraw:
		return current > 0.0
	return current >= amount


## Gasta por una acción del propio personaje (atacar, correr, lanzar hechizo).
## Devuelve false si no alcanza; en ese caso no gasta nada.
func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	_set_current(current - amount)
	_regen_cooldown = config.regen_delay
	return true


## Reduce sin comprobaciones (daño recibido, daño a la postura).
func reduce(amount: float) -> void:
	_set_current(current - amount)
	_regen_cooldown = config.regen_delay


func restore(amount: float) -> void:
	_set_current(current + amount)


func refill() -> void:
	_set_current(maximum)


## Cambia el bonus al máximo. Si estaba lleno, sigue lleno con el nuevo máximo.
func set_max_bonus(value: float) -> void:
	var was_full := current >= maximum
	max_bonus = value
	current = maximum if was_full else minf(current, maximum)
	changed.emit(current, maximum)


func set_regen_modifier(source: StringName, multiplier: float) -> void:
	_regen_modifiers[source] = multiplier


func clear_regen_modifier(source: StringName) -> void:
	_regen_modifiers.erase(source)


func get_regen_multiplier() -> float:
	var result := 1.0
	for multiplier in _regen_modifiers.values():
		result *= multiplier
	return result


func tick(delta: float) -> void:
	if _regen_cooldown > 0.0:
		_regen_cooldown -= delta
		return
	if config.regen_rate <= 0.0 or current >= maximum:
		return

	var rate := config.regen_rate * get_regen_multiplier()
	if is_exhausted:
		rate *= config.exhausted_regen_multiplier
	_set_current(current + rate * delta)


func _set_current(value: float) -> void:
	var min_value := -config.overdraw_limit if config.allow_overdraw else 0.0
	var new_value := clampf(value, min_value, maximum)
	if is_equal_approx(new_value, current):
		return

	var was_above_zero := current > 0.0
	current = new_value
	changed.emit(current, maximum)

	if was_above_zero and current <= 0.0:
		depleted.emit()
		if config.exhausts:
			_set_exhausted(true)
	elif is_exhausted and current >= maximum * config.exhaustion_recover_ratio:
		_set_exhausted(false)


func _set_exhausted(value: bool) -> void:
	if is_exhausted == value:
		return
	is_exhausted = value
	exhausted_changed.emit(is_exhausted)
