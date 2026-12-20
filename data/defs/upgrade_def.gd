class_name UpgradeDef
extends Resource
## Um nível de um caminho de upgrade. Os bônus dos níveis comprados se somam.

@export var display_name: String
@export var cost := 0
@export var icon: Texture2D
@export var damage_add := 0.0
@export var range_add := 0.0
@export var cooldown_mult := 1.0
@export var splash_add := 0.0
## Um SimTypes.DamageType, ou -1 para manter o tipo atual.
@export var damage_type_override := -1
@export var support_courage_add := 0.0
@export var support_radius_add := 0.0
@export var max_courage_add := 0.0
