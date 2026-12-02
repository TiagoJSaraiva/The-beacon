class_name FuelGaugeRules
extends RefCounted
## Regra do ponteiro do medidor de meia-lua: o nível de combustível vira um giro entre a marca de
## vazio e a de cheio.


## Devolve o giro do ponteiro, em graus, para o nível `ratio` (0 a 1, travado nessa faixa): `empty`
## em 0 e `full` em 1, em linha reta entre eles.
static func needle_degrees(ratio: float, empty: float, full: float) -> float:
	return lerpf(empty, full, clampf(ratio, 0.0, 1.0))
