class_name OutlineHighlight
extends Node
## Contorno de destaque do objeto em foco (GDD 1.2.21): enquanto o `Interactable` está em foco, a
## mesma condição em que a HUD mostra a tecla de interagir, liga cópias das malhas do alvo na
## camada `highlight_mask`, que só a câmera da máscara enxerga, e entra no grupo
## `highlight_active`. O `HighlightRenderer` do jogador traça o contorno a partir delas. Não conhece
## o dono do objeto: só escuta o sinal do interativo.

const MASK_MATERIAL: Material = preload("res://components/highlight_mask.tres")

## Interativo cujo foco acende o contorno.
@export var interactable: Interactable
## Nó do objeto que recebe o contorno: ele e todas as malhas abaixo dele. Costuma ser o modelo ou
## a peça do objeto, porque o interativo é só um volume de mira. Cuidado com malhas que não são
## sólidas (facho, vidro): fora do alvo.
@export var target: Node

# Cópias das malhas do alvo, filhas de cada uma para seguirem seus movimentos; criadas quando o foco
# acende e só alternam a visibilidade depois.
var _copies: Array[MeshInstance3D] = []


## Liga ao interativo, começando sem contorno.
func _ready() -> void:
	if interactable == null or target == null:
		push_warning("%s: OutlineHighlight sem Interactable ou sem alvo." % get_path())
		return
	interactable.focus_changed.connect(_on_interactable_focus_changed)


## Mostra ou esconde o contorno do alvo.
func _apply(on: bool) -> void:
	if on and _copies.is_empty():
		_build_copies()
	for copy: MeshInstance3D in _copies:
		copy.visible = on
	if on:
		add_to_group(HighlightRules.ACTIVE_GROUP)
	else:
		remove_from_group(HighlightRules.ACTIVE_GROUP)


## Cria uma cópia de máscara para cada malha do alvo: as `MeshInstance3D` e as formas CSG raiz,
## que viram uma malha pronta. Malha sem geometria é ignorada; uma forma CSG ainda sem malha (o
## primeiro quadro depois de entrar na cena) deixa a lista vazia, e o próximo foco tenta de novo.
func _build_copies() -> void:
	var sources: Array[Node] = [target]
	sources.append_array(target.find_children("*", "GeometryInstance3D", true, false))
	for source: Node in sources:
		var mesh: Mesh = null
		if source is MeshInstance3D:
			mesh = (source as MeshInstance3D).mesh
		elif source is CSGShape3D and (source as CSGShape3D).is_root_shape():
			mesh = (source as CSGShape3D).bake_static_mesh()
		if mesh != null and mesh.get_surface_count() > 0:
			_add_copy(source, mesh)


## Põe em `source` uma cópia de `mesh` visível só na câmera da máscara, escondida até o foco.
func _add_copy(source: Node, mesh: Mesh) -> void:
	var copy := MeshInstance3D.new()
	copy.mesh = mesh
	copy.layers = HighlightRules.MASK_LAYER
	copy.material_override = MASK_MATERIAL
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.visible = false
	source.add_child(copy)
	_copies.append(copy)


## Acompanha o foco do interativo.
func _on_interactable_focus_changed(focused: bool) -> void:
	_apply(focused)
