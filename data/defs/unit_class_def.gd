class_name UnitClassDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var cost := 0
## Tamanho em casas da grade.
@export var footprint := Vector2i(2, 2)
@export var portrait: Texture2D
## Modelo animado (ver HeroModel). Sem ele, o herói é feito de formas simples.
@export var model: PackedScene
## De onde sai o ataque do modelo, já em escala: distância à frente do herói e altura.
@export var muzzle := Vector2(0.0, 2.1)
## Fração do total gasto devolvida ao vender.
@export var sell_ratio := 0.7

@export_group("Ataque")
@export var attack_range := 0.0
## 0 = não ataca.
@export var damage := 0.0
@export var damage_type := SimTypes.DamageType.PHYSICAL
## Segundos entre ataques.
@export var cooldown := 1.0
@export var splash_radius := 0.0

@export_group("Coragem")
@export var max_courage := 100.0
## Coragem recuperada por segundo, fora do terror.
@export var courage_regen := 0.0
## Segundos sem agir depois que a coragem zera.
@export var panic_duration := 0.0
@export var support_radius := 0.0
## Coragem por segundo dada às outras unidades no raio.
@export var support_courage := 0.0

## Um Array de UpgradeDef por caminho, em ordem de nível.
@export var upgrade_paths: Array[Array] = []
