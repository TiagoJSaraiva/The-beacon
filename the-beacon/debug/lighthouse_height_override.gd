class_name LighthouseHeightOverride
extends Node
## Aplica a altura do térreo pedida para o modo debug (decisão 0040): no executável, a do arquivo
## `LighthouseHeightFile`; pelo editor, `editor_scale`. Leva o farol à altura nova e acompanha o
## que fica fora dele: o jogador, que nasce na cabine, os volumes de nevoeiro de cima, a altura
## da cabine das carrancas e a caixa onde a navmesh é assada. Fora do modo debug, não faz nada.

## Multiplicador da altura do térreo ao rodar pelo editor (no executável vale o arquivo). Deixe
## em 1 na cena salva: os testes de cena usam este valor.
@export_range(0.5, 3.0, 0.05) var editor_scale: float = 1.0
@export var lighthouse: Lighthouse
@export var player: Player
@export var fog_visuals: FogVisuals
@export var figurehead: FigureheadDirector
@export var navigation: NavigationRegion3D

## Linha para o topo do painel de debug: a altura usada e os avisos. Vazia com o farol padrão e
## sem avisos.
var summary: String = ""


## Lê o multiplicador pedido, trava nos limites da escada e aplica. Chame antes de assar a navmesh.
func apply() -> void:
	if not DebugMode.is_active():
		return
	var warnings := PackedStringArray()
	var requested: float = _requested_scale(warnings)
	var scale: float = LighthouseHeightRules.clamp_scale(lighthouse.height.stair_shape(), requested)
	if not is_equal_approx(scale, requested):
		warnings.append("×%.3f fora dos limites, travado em ×%.3f" % [requested, scale])
	for warning: String in warnings:
		push_warning("Altura do térreo: " + warning)
	if not is_equal_approx(scale, 1.0):
		_apply_height(LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT * scale)
	if warnings.is_empty() and is_equal_approx(scale, 1.0):
		summary = ""
		return
	summary = _describe(scale)
	if not warnings.is_empty():
		summary += " (" + "; ".join(warnings) + ")"


## Devolve o multiplicador pedido: o do arquivo no executável, criando o modelo se faltar, ou
## `editor_scale` pelo editor. Arquivo ilegível vale 1 e entra em `warnings`.
func _requested_scale(warnings: PackedStringArray) -> float:
	if OS.has_feature("editor"):
		return editor_scale
	var path: String = LighthouseHeightFile.path()
	if not LighthouseHeightFile.ensure_template(path):
		warnings.append("não consegui criar " + path)
	var scale: float = LighthouseHeightFile.read_scale(path)
	if is_nan(scale):
		warnings.append("valor inválido em " + path + ", usando 1")
		return LighthouseHeightFile.DEFAULT_SCALE
	return scale


## Leva o farol ao piso da cabine em `height` metros e desloca junto o que fica fora dele.
func _apply_height(height: float) -> void:
	var delta: float = lighthouse.height.apply(height)
	player.position.y += delta
	fog_visuals.follow_ground_floor(delta)
	figurehead.cabin_from_height += delta
	navigation.navigation_mesh = navigation_mesh_for(navigation.navigation_mesh, delta)


## Devolve uma cópia de `mesh` (a da cena é compartilhada entre as recargas da noite) para o piso
## da cabine `delta` metros mais alto: a caixa de assar cresce para cima e a partição passa a ser
## em camadas.
static func navigation_mesh_for(mesh: NavigationMesh, delta: float) -> NavigationMesh:
	var copy := mesh.duplicate() as NavigationMesh
	var box: AABB = copy.filter_baking_aabb
	box.size.y += delta
	copy.filter_baking_aabb = box
	# Com a escada passando sobre si mesma (voltas a mais), a partição watershed deixava trechos da
	# rampa sem ligação entre si em algumas alturas; a em camadas liga em todas as testadas.
	copy.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_LAYERS
	return copy


## Devolve a descrição da altura e da escada com o multiplicador `scale`.
func _describe(scale: float) -> String:
	var stairs: LighthouseHeightRules.StairShape = lighthouse.height.stair_shape()
	return (
		"Térreo: %.1f m (×%.2f) · escada %.3f voltas, %.0f°"
		% [
			lighthouse.height.ground_floor_height,
			scale,
			stairs.turns,
			LighthouseHeightRules.slope_degrees(stairs),
		]
	)
