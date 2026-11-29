class_name HighlightRenderer
extends Node3D
## Desenha o contorno de destaque em espaço de tela (GDD 1.2.21), à maneira do "Highlight" do
## Roblox Studio. Uma câmera auxiliar, num SubViewport do tamanho do buffer 3D, desenha só as
## cópias de malha da camada `highlight_mask` (criadas pelo `OutlineHighlight` do objeto em foco);
## um quad na câmera do jogador lê essa máscara e traça o contorno em volta da silhueta.
## Enquanto nenhum objeto está em foco, a máscara não é desenhada e o quad fica escondido.

## Câmera do jogador, de onde a câmera da máscara copia pose e lente.
@export var camera: Camera3D
@export var outline_color: Color = Color.WHITE
## Largura do traço, em pixels, numa tela de 1080 de altura; nas outras ela escala junto.
@export_range(0.5, 8.0, 0.1) var outline_px: float = 3.0
## Cor do interior do objeto em foco; o alfa zero deixa só o contorno.
@export var fill_color: Color = Color(1.0, 1.0, 1.0, 0.0)

var _material: ShaderMaterial

@onready var _mask_viewport: SubViewport = %Mask
@onready var _mask_camera: Camera3D = %MaskCamera
@onready var _quad: MeshInstance3D = %Quad


## Liga a máscara ao shader de composição e começa desligado.
func _ready() -> void:
	_material = _quad.material_override as ShaderMaterial
	_material.set_shader_parameter(&"mask_tex", _mask_viewport.get_texture())
	_mask_camera.cull_mask = HighlightRules.MASK_LAYER
	_set_active(false)


## Mantém a máscara casada com a câmera do jogador enquanto há um objeto em foco.
func _process(_delta: float) -> void:
	var active: bool = get_tree().get_first_node_in_group(HighlightRules.ACTIVE_GROUP) != null
	_set_active(active)
	if active and camera != null:
		_sync_with_camera()


## Liga ou desliga a passada da máscara e o quad de composição.
func _set_active(active: bool) -> void:
	_quad.visible = active
	_mask_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	)


## Copia pose e lente da câmera do jogador para a da máscara, ajusta o tamanho da máscara ao
## buffer 3D e repassa as cores e a espessura ao shader.
func _sync_with_camera() -> void:
	_mask_camera.global_transform = camera.global_transform
	_mask_camera.fov = camera.fov
	_mask_camera.near = camera.near
	_mask_camera.far = camera.far
	var window: Window = get_window()
	var size: Vector2i = HighlightRules.buffer_size(window.size, window.scaling_3d_scale)
	if _mask_viewport.size != size:
		_mask_viewport.size = size
	_material.set_shader_parameter(&"thickness_px", HighlightRules.thickness_px(size.y, outline_px))
	_material.set_shader_parameter(&"outline_color", outline_color)
	_material.set_shader_parameter(&"fill_color", fill_color)
