class_name EnemyDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var max_hp := 1.0
## Casas por segundo.
@export var speed := 1.0
@export var leak_damage := 1
@export var reward := 0
## Multiplicador de dano por tipo. Tipo ausente = 1.0.
@export var resistances: Dictionary[SimTypes.DamageType, float] = {}

@export_group("Terror")
@export var terror_radius := 0.0
## Coragem drenada por segundo.
@export var terror_drain := 0.0

@export_group("Necromancia")
@export var raise_radius := 0.0
## Segundos entre levantamentos. 0 = não levanta corpos.
@export var raise_interval := 0.0
@export var raised_as: EnemyDef
@export var leaves_corpse := true
