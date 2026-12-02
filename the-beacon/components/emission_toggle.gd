class_name EmissionToggle
extends RefCounted
## Apaga e devolve o brilho próprio (emissão) das malhas abaixo de um nó, como as lâmpadas de uma
## luminária ou as luzes de um painel, que sem isso continuam visíveis no escuro com a energia
## cortada. Troca o material de cada superfície emissiva por uma cópia sem emissão e devolve o
## anterior ao religar; os materiais originais (compartilhados por outras instâncias) não mudam.

var _surfaces: Array[EmissiveSurface] = []
var _lit: bool = true


## Guarda as superfícies emissivas de `root` e dos nós abaixo dele, já com a cópia apagada.
## Superfícies que mudarem de material depois disso não entram.
func _init(root: Node) -> void:
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node: Node in meshes:
		_collect(node as MeshInstance3D)


## Acende (true) ou apaga (false) a emissão guardada. Repetir o estado atual não faz nada.
func set_lit(lit: bool) -> void:
	if lit == _lit:
		return
	_lit = lit
	for surface: EmissiveSurface in _surfaces:
		surface.apply(lit)


## Diz se a emissão está acesa.
func is_lit() -> bool:
	return _lit


## Diz quantas superfícies emissivas foram encontradas.
func surface_count() -> int:
	return _surfaces.size()


## Guarda o `material_override` da malha, se ele brilhar, ou cada superfície que brilhar. O
## `material_override` vale por cima das superfícies: com ele, elas não aparecem.
func _collect(mesh: MeshInstance3D) -> void:
	if mesh.material_override != null:
		if _is_emissive(mesh.material_override):
			_surfaces.append(EmissiveSurface.new(mesh, EmissiveSurface.WHOLE_MESH))
		return
	for index: int in mesh.get_surface_override_material_count():
		if _is_emissive(mesh.get_active_material(index)):
			_surfaces.append(EmissiveSurface.new(mesh, index))


## Diz se o material é um material padrão com emissão ligada.
func _is_emissive(material: Material) -> bool:
	var base := material as BaseMaterial3D
	return base != null and base.emission_enabled


## Uma superfície emissiva: o material de antes e a cópia sem emissão.
class EmissiveSurface:
	extends RefCounted

	const WHOLE_MESH := -1

	var mesh: MeshInstance3D
	var index: int
	var previous: Material
	var dark: BaseMaterial3D

	## Guarda o material ativo de `index` (ou o `material_override`, com `WHOLE_MESH`) e cria a
	## cópia apagada.
	func _init(on_mesh: MeshInstance3D, surface_index: int) -> void:
		mesh = on_mesh
		index = surface_index
		if index == WHOLE_MESH:
			previous = mesh.material_override
			dark = mesh.material_override.duplicate()
		else:
			previous = mesh.get_surface_override_material(index)
			dark = mesh.get_active_material(index).duplicate()
		dark.emission_enabled = false

	## Põe a cópia apagada ou devolve o material de antes (null devolve o da malha).
	func apply(lit: bool) -> void:
		var material: Material = previous if lit else dark
		if not is_instance_valid(mesh):
			return
		if index == WHOLE_MESH:
			mesh.material_override = material
		else:
			mesh.set_surface_override_material(index, material)
