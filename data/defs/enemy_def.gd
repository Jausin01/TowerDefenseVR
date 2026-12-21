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
## Modelo animado (ver EnemyModel). Sem ele, o inimigo é feito de formas simples.
@export var model: PackedScene
## Casas percorridas em um ciclo de "anda".
@export var stride := 1.0
## Tamanho do modelo em relação ao de um herói.
@export var size := 1.0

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

@export_group("Transformação")
## A outra forma. Vazio = não se transforma.
@export var transforms_into: EnemyDef
## Fração da vida em que a transformação começa.
@export var transform_at := 0.5
## Quanto tempo fica parado, ainda na forma antiga, até virar a outra.
@export var transform_seconds := 1.2

@export_group("Divisão")
## Em quem se desfaz ao morrer. Vazio = só morre.
@export var splits_into: EnemyDef
@export var split_count := 0
## Casas entre um e outro, para trás de onde caiu.
@export var split_gap := 0.7
