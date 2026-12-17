## Efectos temporales activos en un personaje. Lo tiene cada StatsComponent (stats.effects).
## El mismo efecto de la MISMA fuente se renueva (duración y potencia, no se acumula);
## de fuentes distintas (p. ej. dos aliados lanzando Furia) se acumula.
class_name ActiveEffects
extends RefCounted

signal changed

## Un efecto en curso.
class Entry:
	var effect: StatusEffect
	var source: Object       ## Quién lo aplicó (null = sin fuente)
	var remaining := 0.0
	var power := 1.0          ## Amabilidad / 10 al aplicarse
	var block_hits := 0       ## Golpes que atraviesan el bloqueo que le quedan
	var shield := 0.0         ## Escudo que le queda

var _entries: Array[Entry] = []


## Aplica un efecto, o lo renueva si ya lo tenía de esa misma fuente.
## kindness = potencia de quien lo lanza: Amabilidad (mejoras) o Rencor (debilitaciones).
## duration: si es >= 0 reemplaza la del efecto (controles de masas: ya incluye la tenacidad).
func apply(effect: StatusEffect, kindness := 10.0, source: Object = null, duration := -1.0) -> void:
	var entry := _find(effect, source)
	if entry == null:
		entry = Entry.new()
		entry.effect = effect
		entry.source = source
		_entries.append(entry)
	entry.remaining = duration if duration >= 0.0 else effect.duration
	entry.power = kindness / 10.0
	entry.block_hits = effect.ignore_block_hits
	entry.shield = effect.shield * entry.power
	changed.emit()


func tick(delta: float) -> void:
	var expired := false
	for entry in _entries.duplicate():
		entry.remaining -= delta
		if entry.remaining <= 0.0:
			_entries.erase(entry)
			expired = true
	if expired:
		changed.emit()


## Vida que curan los efectos en este frame (sin pasarse de lo que les queda).
## Llamar ANTES de tick().
func healing(delta: float) -> float:
	var total := 0.0
	for entry in _entries:
		total += entry.effect.health_per_second * entry.power * minf(delta, maxf(0.0, entry.remaining))
	return total


## Los escudos absorben el daño (el más antiguo primero). Devuelve el daño que pasa.
## Un escudo agotado termina su efecto.
func absorb(damage: float) -> float:
	for entry in _entries.duplicate():
		if damage <= 0.0:
			break
		if entry.effect.shield > 0.0:
			var taken := minf(entry.shield, damage)
			entry.shield -= taken
			damage -= taken
			if entry.shield <= 0.0:
				_entries.erase(entry)
				changed.emit()
	return damage


## Escudo total que queda.
func shield_amount() -> float:
	var total := 0.0
	for entry in _entries:
		total += entry.shield
	return total


func prevents_flinch() -> bool:
	return _entries.any(func(e: Entry) -> bool: return e.effect.no_flinch)


func clear() -> void:
	if not _entries.is_empty():
		_entries.clear()
		changed.emit()


## ¿Lo tiene de alguna fuente?
func has(effect: StatusEffect) -> bool:
	return count(effect) > 0


## De cuántas fuentes lo tiene.
func count(effect: StatusEffect) -> int:
	return _entries.filter(func(e: Entry) -> bool: return e.effect == effect).size()


## Lo que le queda al que más dura (de cualquier fuente).
func get_remaining(effect: StatusEffect) -> float:
	var remaining := 0.0
	for entry in _entries:
		if entry.effect == effect:
			remaining = maxf(remaining, entry.remaining)
	return remaining


func damage_multiplier() -> float:
	return _multiplier(&"physical_damage_percent")


func magic_damage_multiplier() -> float:
	return _multiplier(&"magic_damage_percent")


func damage_taken_multiplier() -> float:
	return _multiplier(&"damage_taken_percent")


func armor_multiplier() -> float:
	return _multiplier(&"armor_percent")


func attack_speed_multiplier() -> float:
	return _multiplier(&"attack_speed_percent")


func move_speed_multiplier() -> float:
	return 0.0 if is_rooted() else _multiplier(&"move_speed_percent")


func is_rooted() -> bool:
	return _any(&"rooted")


func is_silenced() -> bool:
	return _any(&"silenced")


func is_disarmed() -> bool:
	return _any(&"disarmed")


func is_blinded() -> bool:
	return _any(&"blinded")


func _any(property: StringName) -> bool:
	return _entries.any(func(e: Entry) -> bool: return e.effect.get(property))


func evade_cost_multiplier() -> float:
	return _multiplier(&"evade_cost_percent")


func prevents_posture_loss() -> bool:
	return _entries.any(func(e: Entry) -> bool: return e.effect.no_posture_loss)


## Gasta un golpe que atraviesa el bloqueo, si queda alguno. El efecto termina al agotarse.
func consume_ignore_block() -> bool:
	for entry in _entries:
		if entry.block_hits > 0:
			entry.block_hits -= 1
			if entry.block_hits == 0 and entry.effect.ignore_block_hits > 0:
				_entries.erase(entry)
				changed.emit()
			return true
	return false


## Suma los % de todos los efectos (escalados) y los aplica como porcentaje simple.
func _multiplier(property: StringName) -> float:
	var percent := 0.0
	for entry in _entries:
		percent += float(entry.effect.get(property)) * entry.power
	return maxf(0.0, 1.0 + percent / 100.0)


func _find(effect: StatusEffect, source: Object) -> Entry:
	for entry in _entries:
		if entry.effect == effect and entry.source == source:
			return entry
	return null


## Efectos en curso (copia), en el orden en que se aplicaron. Para el HUD.
func get_entries() -> Array[Entry]:
	return _entries.duplicate()
