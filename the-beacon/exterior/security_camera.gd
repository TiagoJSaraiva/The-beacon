class_name SecurityCamera
extends Node3D
## Câmera de segurança externa (GDD 1.2.17). Renderiza num SubViewport próprio; o monitor
## no farol exibe a textura. O nevoeiro aparece pelos volumes do FogVisuals.

@export var target: Node3D
@export var resolution: Vector2i = Vector2i(320, 240)
## Campo de visão vertical, em graus.
@export_range(1.0, 179.0, 0.1) var fov: float = 60.0
## Camadas de render que a câmera enxerga; as do mar deixam de fora o anel de nevoeiro em volta do
## farol. Nenhuma vê a cópia do corpo do jogador sem cabeça (camada 3), só a inteira (camada 4),
## nem as cópias da máscara do contorno de destaque (camada 5).
@export_flags_3d_render var cull_mask: int = 0xFFFEB
## Câmera feita para vigiar a rota dos barcos: só nela o rádio ouve os barcos. A da porta
## também alcança o mar distante pelo enquadramento, mas não serve para isso.
@export var shows_boat_route: bool = false

# Pose e campo de visão depois de mirar o alvo, para o modo de câmera do debug voltar a eles.
var _scene_pose: Transform3D
var _scene_fov: float

@onready var _viewport: SubViewport = %Viewport
@onready var _camera: Camera3D = %Camera


## Aplica a resolução, o campo de visão e as camadas visíveis, mira o alvo, copia a pose para a
## câmera dentro do SubViewport e guarda a pose e o campo de visão da cena.
func _ready() -> void:
	_viewport.size = resolution
	_camera.fov = fov
	_camera.cull_mask = cull_mask
	if target != null:
		look_at(target.global_position)
	# O SubViewport quebra a herança de transform: a câmera recebe a pose do marcador.
	_camera.global_transform = global_transform
	_scene_pose = global_transform
	_scene_fov = fov


## Leva a câmera (o marcador e a câmera do SubViewport) para a pose global `pose`.
func set_pose(pose: Transform3D) -> void:
	global_transform = pose
	_camera.global_transform = pose


## Muda o campo de visão vertical, em graus.
func set_fov(value: float) -> void:
	fov = value
	_camera.fov = value


## Devolve a pose global de quando a câmera ficou pronta, já mirando o alvo.
func scene_pose() -> Transform3D:
	return _scene_pose


## Devolve o campo de visão de quando a câmera ficou pronta.
func scene_fov() -> float:
	return _scene_fov


## Liga ou desliga a renderização da imagem. Desligada, a câmera guarda a última imagem e não
## gasta a GPU; o enquadramento (`get_camera`) continua valendo.
func set_live(live: bool) -> void:
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	)


## Devolve a câmera que renderiza a imagem, para saber o que está no enquadramento.
func get_camera() -> Camera3D:
	return _camera


## Devolve a imagem da câmera, para exibir num monitor.
func get_feed() -> ViewportTexture:
	return _viewport.get_texture()
