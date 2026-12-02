class_name CameraControl
extends CanvasLayer
## Modo de controle das câmeras de segurança no modo debug (decisão 0041). Mirando o monitor da
## mesa, `debug_camera` (U) pega a câmera do canal aberto: o jogador fica travado e a imagem dela
## aparece grande na tela. As ações de andar movem a câmera no plano em que ela olha, `jump` e
## `debug_camera_down` sobem e descem, `sprint` acelera, as setas giram, PageUp e PageDown mudam o
## campo de visão e `debug_camera_reset` volta à pose da cena. `interact` (E) passa o monitor ao
## próximo canal e pega a câmera dele, sem sair do modo. U, `pause` ou `ui_cancel` saem. Ao sair ou
## trocar, a pose da câmera largada vai para o console. As poses mudadas valem até fechar o jogo,
## também nas noites seguintes (`_session_poses`).

## Pede para travar (true) ou liberar (false) os controles do jogador.
signal active_changed(active: bool)

const MOVE_SPEED := 3.0
## Multiplica a velocidade de andar com `sprint` apertado.
const FAST_MULTIPLIER := 4.0
const TURN_DEGREES_PER_SECOND := 45.0
const FOV_DEGREES_PER_SECOND := 20.0
const MIN_FOV := 20.0
const MAX_FOV := 120.0
const KEYS_HINT := (
	"WASD anda · Espaço/Ctrl sobe/desce · Shift rápido · setas giram · PageUp/PageDown fov"
	+ " · Backspace volta à cena · E troca a câmera · U sai"
)

## Pose e campo de visão de cada câmera mudada nesta execução do jogo, pelo nome do nó.
static var _session_poses: Dictionary[StringName, Transform3D] = {}
static var _session_fovs: Dictionary[StringName, float] = {}

@export var player: Player
@export var lighthouse: Lighthouse
@export var exterior: Exterior

var active: bool = false

var _camera: SecurityCamera

@onready var _view: TextureRect = %View
@onready var _info: Label = %Info


## Começa escondido e, no modo debug, devolve às câmeras as poses mudadas antes de a noite
## recarregar.
func _ready() -> void:
	visible = false
	set_process(false)
	if not DebugMode.is_active():
		return
	for camera: SecurityCamera in exterior.channel_cameras():
		if _session_poses.has(camera.name):
			camera.set_pose(_session_poses[camera.name])
			camera.set_fov(_session_fovs[camera.name])


## Move, gira e muda o campo de visão da câmera pelas ações apertadas e mostra a pose.
func _process(delta: float) -> void:
	var walk: Vector2 = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	var rise: float = Input.get_axis("debug_camera_down", "jump")
	var speed: float = MOVE_SPEED * (FAST_MULTIPLIER if Input.is_action_pressed("sprint") else 1.0)
	var pose: Transform3D = CameraNudgeRules.moved(
		_camera.global_transform, Vector3(walk.x, rise, walk.y), delta, speed
	)
	var turn: Vector2 = Input.get_vector(
		"debug_camera_look_left",
		"debug_camera_look_right",
		"debug_camera_look_down",
		"debug_camera_look_up"
	)
	pose = CameraNudgeRules.turned(pose, turn, delta, TURN_DEGREES_PER_SECOND)
	_camera.set_pose(pose)
	var zoom: float = Input.get_axis("debug_camera_zoom_in", "debug_camera_zoom_out")
	_camera.set_fov(
		CameraNudgeRules.changed_fov(
			_camera.fov, zoom, delta, FOV_DEGREES_PER_SECOND, MIN_FOV, MAX_FOV
		)
	)
	# O monitor pode pedir outra câmera no meio do modo (a tela saiu do enquadramento).
	_camera.set_live(true)
	_info.text = CameraNudgeRules.describe(_camera.name, pose, _camera.fov) + "\n" + KEYS_HINT


## Fora do modo, U com o monitor em foco entra; dentro dele, U, `pause` ou `ui_cancel` saem,
## `interact` troca para a câmera do próximo canal, `debug_camera_reset` volta à pose da cena e
## `debug_menu` é ignorado. Só no modo debug.
func _unhandled_input(event: InputEvent) -> void:
	if not DebugMode.is_active():
		return
	if not active:
		if event.is_action_pressed("debug_camera") and _aimed_camera() != null:
			get_viewport().set_input_as_handled()
			start(_aimed_camera())
		return
	if (
		event.is_action_pressed("debug_camera")
		or event.is_action_pressed("pause")
		or event.is_action_pressed("ui_cancel")
	):
		get_viewport().set_input_as_handled()
		stop()
	elif event.is_action_pressed("debug_menu"):
		# Abrir e fechar o painel liberaria o jogador com o modo ainda ligado.
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_switch_to_next_channel()
	elif event.is_action_pressed("debug_camera_reset"):
		get_viewport().set_input_as_handled()
		_camera.set_pose(_camera.scene_pose())
		_camera.set_fov(_camera.scene_fov())


## Passa a controlar `camera`: mostra a imagem dela, deixa-a renderizando e emite
## `active_changed`.
func start(camera: SecurityCamera) -> void:
	if active:
		return
	active = true
	_take(camera)
	visible = true
	set_process(true)
	active_changed.emit(true)


## Sai do modo: guarda a pose da câmera para as próximas noites, escreve-a no console, devolve ao
## monitor a escolha da câmera que renderiza e emite `active_changed`.
func stop() -> void:
	if not active:
		return
	active = false
	set_process(false)
	visible = false
	_remember_pose()
	exterior.show_live_channel(lighthouse.monitor.channels.live_channel())
	_camera = null
	active_changed.emit(false)


## Passa a controlar `camera`: mostra a imagem dela e a deixa renderizando.
func _take(camera: SecurityCamera) -> void:
	_camera = camera
	_view.texture = camera.get_feed()
	camera.set_live(true)


## Guarda a pose e o campo de visão da câmera controlada para as próximas noites e os escreve no
## console.
func _remember_pose() -> void:
	_session_poses[_camera.name] = _camera.global_transform
	_session_fovs[_camera.name] = _camera.fov
	print(CameraNudgeRules.describe(_camera.name, _camera.global_transform, _camera.fov))


## Guarda a pose da câmera atual, passa o monitor ao próximo canal (ele avisa a câmera que deve
## renderizar) e pega a câmera desse canal.
func _switch_to_next_channel() -> void:
	_remember_pose()
	lighthouse.monitor.next_channel()
	_take(exterior.channel_cameras()[lighthouse.monitor.channels.current])


## Devolve a câmera do canal aberto se o jogador mira o monitor; senão, null. Com os controles
## travados, o jogador não tem nada em foco.
func _aimed_camera() -> SecurityCamera:
	if not lighthouse.monitor.is_switch_point(player.interaction.focused_target()):
		return null
	return exterior.channel_cameras()[lighthouse.monitor.channels.current]
