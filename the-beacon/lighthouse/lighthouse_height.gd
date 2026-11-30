class_name LighthouseHeight
extends Node
## Muda a altura do térreo do farol em tempo de execução (modo debug, decisão 0040): sobe a casca
## e tudo da cabine para cima, leva para a altura nova o que está preso na parede do térreo e
## refaz a escada em caracol, que termina no mesmo ponto sob o alçapão (regras em
## `LighthouseHeightRules`). Os nós listados ficam dentro do farol, sob pais sem transformação:
## as posições deles são as do farol.

## Contornos girados da casca: os vértices do piso da cabine para cima sobem.
@export var shell_polygons: Array[CSGPolygon3D] = []
## Sobem junto com o piso da cabine.
@export var raised_nodes: Array[Node3D] = []
## Presos na parede do térreo, com a altura proporcional à do térreo (fendas acima da porta,
## arandelas da escada).
@export var wall_nodes_scaled: Array[Node3D] = []
## Presos na parede do térreo, na mesma altura (arandelas do térreo).
@export var wall_nodes_kept: Array[Node3D] = []
@export var stairs: SpiralStaircase
@export var machine_house: MachineHouse

## Altura atual do piso da cabine, em metros.
var ground_floor_height: float = LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT


## Devolve a forma atual da escada em caracol.
func stair_shape() -> LighthouseHeightRules.StairShape:
	return LighthouseHeightRules.StairShape.new(
		stairs.inner_radius,
		stairs.outer_radius,
		stairs.radius_shrink,
		stairs.start_height,
		stairs.end_height,
		stairs.turns
	)


## Leva o piso da cabine para `height` metros e devolve quanto ele subiu (negativo se desceu).
## Chame uma vez, com o farol ainda na altura da cena; o valor não é conferido contra os limites
## (ver `LighthouseHeightRules.clamp_scale`). A escada é refeita no fim do frame.
func apply(height: float) -> float:
	var base: float = LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT
	var delta: float = height - base
	for polygon: CSGPolygon3D in shell_polygons:
		polygon.polygon = LighthouseHeightRules.raised_polygon(polygon.polygon, delta)
	for node: Node3D in raised_nodes:
		node.position.y += delta
	for node: Node3D in wall_nodes_scaled:
		node.position = LighthouseHeightRules.moved_on_wall(
			node.position, node.position.y * height / base, height
		)
	for node: Node3D in wall_nodes_kept:
		node.position = LighthouseHeightRules.moved_on_wall(node.position, node.position.y, height)
	_rebuild_stairs(height)
	machine_house.raise_cabin_parts(base - machine_house.position.y, delta)
	ground_floor_height = height
	return delta


## Troca os parâmetros da escada pelos da altura `height`; ela se refaz uma vez, adiada. Os
## segmentos da rampa crescem com as voltas, para cada um cobrir o mesmo arco.
func _rebuild_stairs(height: float) -> void:
	var base: LighthouseHeightRules.StairShape = stair_shape()
	var shape: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(
		base, height
	)
	stairs.segments = ceili(stairs.segments * shape.turns / base.turns)
	stairs.radius_shrink = shape.radius_shrink
	stairs.end_height = shape.end_height
	stairs.turns = shape.turns
