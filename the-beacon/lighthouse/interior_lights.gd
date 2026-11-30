class_name InteriorLights
extends Node3D
## Luzes das luminárias do farol (todas as `Light3D` abaixo deste nó, inclusive dentro das cenas
## instanciadas): multiplica a energia de cada uma por `light_scale` e pela escala do grupo dela
## (`set_group_scale`), e o alcance por `range_scale`, sem perder os valores da cena.

## Força das luzes do interior: 1 é a energia que cada luminária tem na própria cena.
@export_range(0.0, 2.0, 0.05) var light_scale: float = 0.4:
	set(value):
		light_scale = value
		_apply()
## Alcance das luzes do interior: 1 é o alcance que cada luminária tem na própria cena.
@export_range(0.1, 3.0, 0.05) var range_scale: float = 1.0:
	set(value):
		range_scale = value
		_apply()

## Energia e alcance de cada luz como estão na cena, antes das escalas.
var _base_energy: Dictionary[Light3D, float] = {}
var _base_range: Dictionary[Light3D, float] = {}
## Escala de energia de cada grupo (nó abaixo deste) que tem uma; as luzes abaixo dele a recebem.
var _group_scale: Dictionary[Node3D, float] = {}


## Guarda a energia e o alcance de cada luz abaixo deste nó e aplica as escalas.
func _ready() -> void:
	for node: Node in find_children("*", "Light3D", true, false):
		var light := node as Light3D
		_base_energy[light] = light.light_energy
		_base_range[light] = _range_of(light)
	_apply()


## Multiplica a energia das luzes abaixo de `group` por `scale` (1 = sem mudança), além de
## `light_scale`.
func set_group_scale(group: Node3D, scale: float) -> void:
	_group_scale[group] = scale
	_apply()


## Devolve a escala de energia do grupo; 1 se ele nunca recebeu uma.
func group_scale(group: Node3D) -> float:
	return _group_scale.get(group, 1.0)


## Aplica as escalas aos valores guardados de cada luz. Antes do `_ready`, não há luz guardada.
func _apply() -> void:
	for light: Light3D in _base_energy:
		var scale: float = light_scale
		for group: Node3D in _group_scale:
			if group.is_ancestor_of(light):
				scale *= _group_scale[group]
		light.light_energy = _base_energy[light] * scale
		_set_range(light, _base_range[light] * range_scale)


## Devolve o alcance da luz (omni ou spot); 0 para os outros tipos, que não têm alcance.
func _range_of(light: Light3D) -> float:
	if light is OmniLight3D:
		return (light as OmniLight3D).omni_range
	if light is SpotLight3D:
		return (light as SpotLight3D).spot_range
	return 0.0


## Muda o alcance da luz (omni ou spot); os outros tipos ficam como estão.
func _set_range(light: Light3D, value: float) -> void:
	if light is OmniLight3D:
		(light as OmniLight3D).omni_range = value
	elif light is SpotLight3D:
		(light as SpotLight3D).spot_range = value
