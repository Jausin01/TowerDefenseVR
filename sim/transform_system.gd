class_name TransformSystem
## Inimigos que mudam de forma ao perder parte da vida. A vida continua a mesma.


## Antes de andar: quem terminou já anda na forma nova.
static func advance(enemies: Array[EnemyState]) -> void:
	for enemy in enemies:
		if not enemy.is_transforming():
			continue
		enemy.transform_ticks -= 1
		if not enemy.is_transforming():
			enemy.def = enemy.def.transforms_into
			enemy.reset_raise_timer()


## Depois dos ataques, com quem sobreviveu.
static func begin(enemies: Array[EnemyState], events: Array[Dictionary]) -> void:
	for enemy in enemies:
		if enemy.def.transforms_into == null or enemy.is_transforming() or enemy.hp > enemy.max_hp * enemy.def.transform_at:
			continue
		enemy.transform_ticks = maxi(1, roundi(enemy.def.transform_seconds * SimTypes.TICK_RATE))
		events.append({kind = &"transform", enemy_id = enemy.id})
