## Componente que da vida, stamina, mana y postura a cualquier personaje.
## Se agrega como hijo (jugador, enemigos, muñeco de prueba) y se le asigna un StatsData.
## Los atributos (Attributes) definen el daño, la armadura y los críticos.
class_name StatsComponent
extends Node

@export var data: StatsData
## Si se asigna, los máximos y regeneraciones de los pools salen de los atributos
## (Constitución, Sabiduría, Carisma). Si es null se usan atributos en 0 solo para el
## daño, y los pools salen tal cual de 'data' (muñecos de práctica).
@export var attributes: Attributes

## Segundos sin dar ni recibir daño para que la vida y el maná se regeneren.
const OUT_OF_COMBAT_TIME := 5.0

var health: ResourcePool
var stamina: ResourcePool
var mana: ResourcePool
var poise: ResourcePool

## Armadura extra del equipo. La asigna EquipmentComponent.

## Efectos temporales activos (Furia, Piel de hierro...).
var effects := ActiveEffects.new()

var _combat_timer := 0.0
var _pools_from_attributes := false
var _initialized := false


func _ready() -> void:
	setup()


## Crea los pools a partir de 'data'. Se puede llamar de nuevo para reiniciar los valores.
func setup() -> void:
	if data == null:
		push_error("StatsComponent: falta asignar 'data' (StatsData).")
		return
	_combat_timer = 0.0
	effects.clear()
	if not _initialized:   # se decide una vez: ¿tiene atributos propios?
		_initialized = true
		_pools_from_attributes = attributes != null
		# Copia propia: el equipo de cada personaje modifica sus atributos (el .tres se comparte)
		attributes = attributes.duplicate() if attributes else Attributes.new()
	if not _pools_from_attributes:
		health = ResourcePool.new(data.health)
		stamina = ResourcePool.new(data.stamina)
		mana = ResourcePool.new(data.mana)
		poise = ResourcePool.new(data.poise)
		return
	health = ResourcePool.new(_derive(data.health, attributes.max_health(), attributes.health_regen()))
	stamina = ResourcePool.new(_derive(data.stamina, attributes.max_stamina(), attributes.stamina_regen()))
	mana = ResourcePool.new(_derive(data.mana, attributes.max_mana(), attributes.mana_regen()))
	poise = ResourcePool.new(_derive(data.poise, attributes.max_posture(), attributes.posture_regen()))


## Recalcula máximos y regeneración tras cambiar los atributos (p. ej. al repartir puntos).
func refresh_pools() -> void:
	set_equipment_points(attributes.equipment_points)


## Pone los puntos del equipo (arma + armadura) y actualiza máximos y regeneración.
## Un pool que estaba lleno sigue lleno; si no, conserva lo que tenía (con el nuevo tope).
func set_equipment_points(points: Dictionary) -> void:
	attributes.equipment_points = points
	if not _pools_from_attributes or health == null:
		return
	_update_pool(health, attributes.max_health(), attributes.health_regen())
	_update_pool(stamina, attributes.max_stamina(), attributes.stamina_regen())
	_update_pool(mana, attributes.max_mana(), attributes.mana_regen())
	_update_pool(poise, attributes.max_posture(), attributes.posture_regen())


static func _update_pool(pool: ResourcePool, maximum: float, regen: float) -> void:
	var was_full := pool.current >= pool.maximum
	pool.config.maximum = maximum
	pool.config.regen_rate = regen
	if was_full:
		pool.refill()
	else:
		pool.restore(0.0)   # recorta al nuevo máximo


## Copia de la config de 'data' con máximo y regeneración de los atributos
## (el resto: retrasos, sobregiro, agotamiento, sigue saliendo de 'data').
static func _derive(base: PoolConfig, maximum: float, regen: float) -> PoolConfig:
	var config: PoolConfig = base.duplicate()
	config.maximum = maximum
	config.regen_rate = regen
	return config


func _physics_process(delta: float) -> void:
	if health == null:
		return
	_combat_timer -= delta
	var healing := effects.healing(delta)   # Regeneración: también en combate
	if healing > 0.0:
		health.restore(healing)
	effects.tick(delta)
	stamina.tick(delta)
	poise.tick(delta)
	if not is_in_combat():   # vida y maná: solo fuera de combate
		health.tick(delta)
		mana.tick(delta)
	else:   # en combate, la pasiva puede dejar parte de la regeneración (Sangre caliente)
		var passive := _passive()
		if passive and passive.combat_health_regen_ratio() > 0.0:
			health.restore(health.config.regen_rate * passive.combat_health_regen_ratio() * delta)


## En combate durante OUT_OF_COMBAT_TIME s tras dar o recibir daño.
func is_in_combat() -> bool:
	return _combat_timer > 0.0


func mark_in_combat() -> void:
	_combat_timer = OUT_OF_COMBAT_TIME


# --- Ataque ---

## ORDEN DEL DAÑO (igual para todos los personajes):
##   1. Base         daño físico / mágico del atributo
##   2-3. Arma y equipamiento: puntos por estadística de todas las piezas, sumados y aplicados
##        una vez con la fórmula simétrica (ver Attributes.equipment_points)
##   4. Efectos      × (1 + suma de % de mejoras y debilitamientos)
##   5. Habilidades  × % de la habilidad activa (golpe básico = 100 %), luego × pasiva (en Hurtbox)
##   6. Crítico      × daño crítico, al final (DamageInfo.apply_critical, en Hurtbox)
##   → Defensas del objetivo: A² / (A + D)
## Dentro de una etapa los % se suman; las etapas se multiplican entre sí.

## Ataque base (etapas 1-3): daño físico con arma y equipo. También es el costo de stamina del golpe.
func get_attack_power() -> float:
	return attributes.physical_damage()


## Golpe físico saliente (etapas 1-4). Tira el crítico, pero se aplica al final.
func roll_damage(attack: AttackData) -> DamageInfo:
	mark_in_combat()   # se llama al conectar un golpe
	var info := DamageInfo.create(attack, get_attack_power() * effects.damage_multiplier(),
			attributes.physical_penetration())
	if attack:
		info.damage_scale = attack.damage_multiplier   # tras la armadura (ver mitigate)
		info.posture_multiplier *= attack.posture_multiplier
	if attack and effects.consume_ignore_block():   # solo golpes básicos (Rompeguardias)
		info.ignores_block = true
	if randf() < attributes.crit_chance():
		info.is_critical = true
		info.crit_multiplier = attributes.crit_damage()
	return info


## Daño mágico saliente (etapas 1-5): daño mágico con equipo × efectos × % de la habilidad.
## Con penetración mágica. Sin crítico.
func roll_magic_damage(power_multiplier := 1.0) -> DamageInfo:
	mark_in_combat()
	var info := DamageInfo.create(null, attributes.magic_damage() * effects.magic_damage_multiplier() * power_multiplier,
			attributes.magic_penetration())
	info.type = DamageInfo.Type.MAGIC
	return info


# --- Defensa ---

func get_physical_armor() -> float:
	return attributes.physical_armor() * effects.armor_multiplier()


## Daño que llega tras la defensa: A² / (A + D), con penetración.
## Físico usa la armadura física; mágico, la defensa mágica (Sabiduría).
## info.armor_ignore quita una fracción de la defensa antes (Estocada perforante).
func mitigate(info: DamageInfo) -> float:
	var defense := attributes.magic_defense() if info.type == DamageInfo.Type.MAGIC else get_physical_armor()
	defense *= 1.0 - info.armor_ignore
	return StatFormulas.mitigate(info.amount, defense, info.penetration) * info.damage_scale


## Aplica daño ya mitigado. La postura baja lo mismo que la vida (× posture_multiplier,
## que depende de lo que hace el personaje: ver Character.get_posture_loss_multiplier):
## más armadura = más difícil de romper.
## Los efectos activos pueden subir el daño recibido o evitar la pérdida de postura.
## Los escudos protegen la vida, no la postura. Un golpe mortal puede evitarse con la
## pasiva (Último aliento).
## health_ratio: parte que llega a la vida (el bloqueo solo protege la vida; la postura
## baja con el daño completo). Devuelve el daño a la vida (antes de escudos).
func apply_damage(damage: float, posture_multiplier := 1.0, health_ratio := 1.0) -> float:
	mark_in_combat()
	damage *= effects.damage_taken_multiplier()
	if not effects.prevents_posture_loss():
		poise.reduce(damage * posture_multiplier)
	damage *= health_ratio
	var to_health := effects.absorb(damage)
	if to_health >= health.current:
		var passive := _passive()
		if passive and passive.on_lethal_damage(self):
			to_health = maxf(0.0, health.current - 1.0)
	health.reduce(to_health)
	return damage


# --- Stamina (con la pasiva Voluntad de hierro, lo que falta se paga con vida) ---

## ¿Alcanza para pagar 'amount' de stamina? Pagar con vida nunca mata.
func can_pay_stamina(amount: float) -> bool:
	if stamina.can_spend(amount):
		return true
	var passive := _passive()
	return passive != null and passive.pays_stamina_with_health() \
			and stamina.current + health.current - 1.0 >= amount


## Paga stamina; si no alcanza y la pasiva lo permite, el resto sale de la vida.
func pay_stamina(amount: float) -> bool:
	if stamina.spend(amount):
		return true
	if not can_pay_stamina(amount):
		return false
	var missing := amount - stamina.current
	stamina.reduce(stamina.current)
	health.reduce(missing)
	return true


func _passive() -> PassiveAbility:
	return PassiveAbility.of(owner) if owner else null


func is_dead() -> bool:
	return health != null and health.is_depleted()
