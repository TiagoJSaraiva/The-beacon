class_name PoweredLights
extends Node3D
## Grupo de luzes que depende de uma fonte de energia: sem energia, todas as `Light3D` abaixo
## deste nó apagam, e o brilho próprio das luminárias (a lâmpada emissiva do modelo) também.
## Quem decide a fonte é o dono, por `set_powered` (estado de funcionamento trocado por sinal,
## GDD 16.3). Não mexe na energia das luzes: isso é do `InteriorLights`.

var _powered: bool = true
# Criado na primeira chamada, depois de as luminárias abaixo estarem na árvore.
var _emission: EmissionToggle


## Guarda o estado e acende ou apaga as luzes abaixo deste nó e a emissão das luminárias.
func set_powered(powered: bool) -> void:
	_powered = powered
	for node: Node in find_children("*", "Light3D", true, false):
		(node as Light3D).visible = powered
	if _emission == null:
		_emission = EmissionToggle.new(self)
	_emission.set_lit(powered)


## Diz se o grupo está com energia.
func is_powered() -> bool:
	return _powered
