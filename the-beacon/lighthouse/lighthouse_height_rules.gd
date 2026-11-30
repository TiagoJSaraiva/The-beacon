class_name LighthouseHeightRules
extends RefCounted
## Regras da altura do térreo ajustável no modo debug (decisão 0040): a escada em caracol que
## termina sempre no mesmo ponto sob o alçapão, as voltas a mais quando ela fica íngreme, os
## limites do multiplicador e a posição rente à parede inclinada do térreo.

## Altura do piso da cabine na cena, de onde partem os multiplicadores.
const BASE_GROUND_FLOOR_HEIGHT := 10.8
## Raio interno da parede no chão e no piso da cabine (`Inner` do `Shell`).
const WALL_RADIUS_AT_GROUND := 6.5
const WALL_RADIUS_AT_CABIN := 5.5
## Inclinação máxima da escada, medida no meio da largura. Passou dela, a escada ganha uma volta.
## Abaixo do `agent_max_slope` da navmesh (40°), para o Afogado continuar subindo.
const MAX_STAIR_SLOPE_DEGREES := 30.0
## Inclinação mínima: abaixo dela o multiplicador é travado. Também garante a altura livre entre
## as voltas e que a escada não desça sobre as máquinas do térreo.
const MIN_STAIR_SLOPE_DEGREES := 10.0
const MAX_SCALE := 3.0
# Limite de voltas a mais, só para o laço nunca rodar sem fim.
const MAX_EXTRA_TURNS := 10
# Passos da busca binária do menor multiplicador.
const SEARCH_STEPS := 40
# Folga para achar os vértices na altura do piso da cabine.
const HEIGHT_EPSILON := 0.001


## Devolve a inclinação média da escada em graus, no meio da largura (a rampa é uma hélice que
## encolhe: o comprimento usa o raio médio entre a base e o topo).
static func slope_degrees(shape: StairShape) -> float:
	var middle_start: float = (shape.inner_radius + shape.outer_radius) * 0.5
	var middle_end: float = middle_start - shape.radius_shrink
	var length: float = shape.turns * TAU * (middle_start + middle_end) * 0.5
	return rad_to_deg(atan2(shape.end_height - shape.start_height, length))


## Devolve a escada para o piso da cabine em `ground_floor_height`, a partir da escada da cena
## (`base`, feita para `BASE_GROUND_FLOOR_HEIGHT`): o topo sobe junto com o piso, a base e o ângulo
## de chegada não mudam, os raios encolhem na proporção da parede, e entram voltas inteiras a mais
## até a inclinação ficar no máximo. Se nem `MAX_EXTRA_TURNS` bastar, devolve com elas.
static func stair_for_height(base: StairShape, ground_floor_height: float) -> StairShape:
	var end: float = base.end_height + ground_floor_height - BASE_GROUND_FLOOR_HEIGHT
	# Com a parede reta entre o chão e o piso, o encolhimento é proporcional à altura vencida.
	var shrink: float = (
		base.radius_shrink
		* (end - base.start_height)
		/ (base.end_height - base.start_height)
		* BASE_GROUND_FLOOR_HEIGHT
		/ ground_floor_height
	)
	var shape := StairShape.new(
		base.inner_radius, base.outer_radius, shrink, base.start_height, end, base.turns
	)
	for _extra: int in MAX_EXTRA_TURNS:
		if slope_degrees(shape) <= MAX_STAIR_SLOPE_DEGREES:
			break
		shape.turns += 1.0
	return shape


## Devolve o menor multiplicador da altura do térreo em que a escada, sem volta a mais, ainda tem
## a inclinação mínima.
static func min_scale(base: StairShape) -> float:
	# Abaixo deste multiplicador o topo da escada fica abaixo da base dela.
	var low: float = (
		1.0 - (base.end_height - base.start_height) / BASE_GROUND_FLOOR_HEIGHT + HEIGHT_EPSILON
	)
	var high: float = 1.0
	if _slope_at_scale(base, high) <= MIN_STAIR_SLOPE_DEGREES:
		return high
	for _step: int in SEARCH_STEPS:
		var middle: float = (low + high) * 0.5
		if _slope_at_scale(base, middle) < MIN_STAIR_SLOPE_DEGREES:
			low = middle
		else:
			high = middle
	return high


## Devolve o multiplicador dentro dos limites: entre `min_scale` e `MAX_SCALE`.
static func clamp_scale(base: StairShape, scale: float) -> float:
	return clampf(scale, min_scale(base), MAX_SCALE)


## Devolve o raio interno da parede do térreo na altura `height`, com o piso da cabine em
## `ground_floor_height` (a parede é reta entre o chão e o piso).
static func wall_radius_at(height: float, ground_floor_height: float) -> float:
	return lerpf(
		WALL_RADIUS_AT_GROUND, WALL_RADIUS_AT_CABIN, clampf(height / ground_floor_height, 0.0, 1.0)
	)


## Devolve a posição de um objeto preso na parede do térreo levado para a altura `new_height`,
## com o piso da cabine em `ground_floor_height`: mantém a direção e a distância até a parede
## que ele tinha no farol da cena.
static func moved_on_wall(
	position: Vector3, new_height: float, ground_floor_height: float
) -> Vector3:
	var flat := Vector2(position.x, position.z)
	var gap: float = flat.length() - wall_radius_at(position.y, BASE_GROUND_FLOOR_HEIGHT)
	var radius: float = wall_radius_at(new_height, ground_floor_height) + gap
	var moved: Vector2 = flat.normalized() * radius
	return Vector3(moved.x, new_height, moved.y)


## Devolve o contorno do `CSGPolygon3D` da casca com os vértices do piso da cabine para cima
## subidos de `delta` metros.
static func raised_polygon(polygon: PackedVector2Array, delta: float) -> PackedVector2Array:
	var raised := PackedVector2Array()
	for point: Vector2 in polygon:
		var lifted: bool = point.y >= BASE_GROUND_FLOOR_HEIGHT - HEIGHT_EPSILON
		raised.append(point + Vector2(0.0, delta) if lifted else point)
	return raised


## Devolve a inclinação da escada sem volta a mais com o térreo no multiplicador `scale`.
static func _slope_at_scale(base: StairShape, scale: float) -> float:
	var shape: StairShape = stair_for_height(base, BASE_GROUND_FLOOR_HEIGHT * scale)
	shape.turns = base.turns
	return slope_degrees(shape)


## Parâmetros da escada em caracol que a altura muda (os mesmos `@export` do `SpiralStaircase`).
class StairShape:
	var inner_radius: float
	var outer_radius: float
	var radius_shrink: float
	var start_height: float
	var end_height: float
	var turns: float

	## Cria a forma com os valores dados.
	func _init(
		inner: float, outer: float, shrink: float, start: float, end: float, turn_count: float
	) -> void:
		inner_radius = inner
		outer_radius = outer
		radius_shrink = shrink
		start_height = start
		end_height = end
		turns = turn_count
