class_name Damage


static func compute(amount: float, type: SimTypes.DamageType, target: EnemyDef) -> float:
	return amount * target.resistances.get(type, 1.0)
