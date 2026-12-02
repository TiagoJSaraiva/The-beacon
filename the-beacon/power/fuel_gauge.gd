class_name FuelGauge
extends Node3D
## Medidor de combustível de meia-lua, como o de um carro, só de leitura (GDD 1.2.21: informação no
## cenário, sem HUD). Repete o nível de um gerador longe dele; não conhece o gerador: recebe o
## nível por método. O ponteiro gira entre a marca E (vazio, à esquerda) e a F (cheio, à direita).

## Giro do ponteiro com o tanque vazio, em graus (positivo vira para a esquerda, olhando de frente).
@export var empty_degrees: float = 70.0
## Giro do ponteiro com o tanque cheio, em graus.
@export var full_degrees: float = -70.0

@onready var _needle_pivot: Node3D = %NeedlePivot


## Gira o ponteiro para o nível dado (0 a 1).
func show_fuel_ratio(ratio: float) -> void:
	_needle_pivot.rotation_degrees.z = FuelGaugeRules.needle_degrees(
		ratio, empty_degrees, full_degrees
	)
