class_name Player
extends CharacterBody3D
## Jogador em primeira pessoa: andar, correr, pular, olhar (mouse ou analógico direito),
## sentar na cadeira da mesa e ser derrubado pela carranca.

signal died(cause: StringName)
signal sprint_blocked_changed(active: bool)
## Soltar o galão da mão em `at`, com a velocidade do arremesso.
signal drop_requested(at: Vector3, throw_velocity: Vector3)

const CAUSE_FALL := &"fall"
const CAUSE_DROWNED := &"drowned"

@export var walk_speed: float = 3.5
@export var sprint_speed: float = 4.125
@export var acceleration: float = 12.0
## Velocidade vertical ao pular: cerca de 0,8 m de altura com a gravidade padrão.
@export var jump_velocity: float = 4.0
@export var mouse_sensitivity: float = 0.0025
## Giro com o analógico direito todo inclinado, antes da escala das configurações.
@export var stick_look_degrees_per_second: float = 150.0
@export_range(10.0, 89.0) var max_pitch_degrees: float = 85.0
@export var seated_head_height: float = 1.15
@export var kneeling_head_height: float = 0.8
@export var head_transition_speed: float = 3.0
## Velocidade com que o galão sai da mão ao ser solto (um arremesso leve).
@export var drop_throw_speed: float = 1.5
## Distância que o galão solto fica de uma parede à frente.
@export var drop_wall_margin: float = 0.25
## Deslocamento do galão em relação à mão direita, nos eixos do corpo.
@export var carried_hand_offset: Vector3 = Vector3(0.18, -0.22, -0.12)
## Desmarcado, o jogador é só uma câmera (sem o corpo da decisão 0033): a lanterna e o galão
## ficam soltos na frente dela, na posição de repouso da cena. Vale ao entrar na árvore.
@export var body_enabled: bool = true

var is_dead: bool = false
var is_seated: bool = false
var is_knocked_down: bool = false
## Ligado, `kill` não mata (painel de debug).
var invulnerable: bool = false
## Multiplica a sensibilidade do mouse e do analógico; vem das configurações do jogador.
var sensitivity_scale: float = 1.0

var _controls_enabled: bool = true
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _standing_head_height: float = 0.0
var _seat_yaw: float = 0.0
var _seat_yaw_limit: float = 0.0
var _knockdown_left: float = 0.0
## Empurrão do topo de uma máquina em que o jogador pisou no último quadro (`PushOffTop`).
var _push: Vector3 = Vector3.ZERO

@onready var interaction: InteractionRay = %InteractionRay
@onready var flashlight: Flashlight = %Flashlight
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _fall_damage: FallDamage = %FallDamage
@onready var _carried_jerrycan: Node3D = %CarriedJerrycan
@onready var _ladder_climber: LadderClimber = %LadderClimber
@onready var _body: PlayerBody = %Body


## Guarda a altura da cabeça em pé, põe a lanterna e o galão nas mãos do corpo (ou desliga o
## corpo, com `body_enabled` desmarcado), liga o pedido de soltar o galão e captura o mouse.
func _ready() -> void:
	_standing_head_height = _head.position.y
	if body_enabled:
		flashlight.follow(_body.left_hand(), _camera)
		_carried_jerrycan.top_level = true
	else:
		_body.visible = false
		_body.process_mode = Node.PROCESS_MODE_DISABLED
	interaction.drop_requested.connect(_request_drop)
	_capture_mouse(true)


## Vira o olhar com o movimento do mouse, se os controles estiverem ligados e o mouse capturado.
func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	_look(motion.relative * mouse_sensitivity * sensitivity_scale)


## Atualiza o corpo e vira o olhar com o analógico direito.
func _process(delta: float) -> void:
	_update_body(delta)
	if not _controls_enabled:
		return
	var stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.is_zero_approx():
		return
	_look(stick * deg_to_rad(stick_look_degrees_per_second) * sensitivity_scale * delta)


## Atualiza a derrubada e a altura da cabeça, lê o input e move o corpo, andando ou agarrado na
## escada de mão. Sentado, não se move: só o pulo levanta. Derrubado, ignora andar,
## pular e soltar o galão. Em pé no topo de uma máquina marcada, é empurrado para a borda.
func _physics_process(delta: float) -> void:
	_update_knockdown(delta)
	_head.position.y = move_toward(
		_head.position.y, _target_head_height(), head_transition_speed * delta
	)

	var input := Vector2.ZERO
	var jump_pressed: bool = false
	if _controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		jump_pressed = Input.is_action_just_pressed("jump")
		var can_drop: bool = interaction.hands_busy and not is_knocked_down
		if can_drop and Input.is_action_just_pressed("drop_item"):
			_request_drop()
	if is_seated:
		# Só o pulo levanta: quem senta andando ainda segura a tecla de movimento, e ela não pode
		# tirá-lo da cadeira. O pulo não sai, porque no quadro seguinte ele já não é "just pressed".
		if jump_pressed:
			is_seated = false
		return

	if is_knocked_down:
		input = Vector2.ZERO
		jump_pressed = false
	# Sem normalizar: o analógico inclinado pela metade anda mais devagar.
	var direction: Vector3 = transform.basis * Vector3(input.x, 0.0, input.y)
	var speed: float = _current_speed()
	if _ladder_climber.is_climbing():
		velocity = _ladder_climber.climb_velocity(
			direction * speed, input.y, _head.rotation.x, is_on_floor(), global_position
		)
		# Agarrado não há queda: a medição recomeça ao soltar a escada.
		_fall_damage.cancel_fall()
	else:
		_walk(direction, speed, jump_pressed, delta)
	move_and_slide()
	_push = PushOffTop.push_under(self)


## Aplica os parâmetros da dificuldade aos componentes do jogador.
func configure(difficulty: DifficultyConfig) -> void:
	_fall_damage.config = difficulty.fall
	flashlight.configure(difficulty.flashlight)


## Liga ou desliga movimento, olhar, interação e lanterna (ex.: enquanto o menu de pausa está
## aberto). Durante a derrubada, a interação continua desligada mesmo com os controles ligados.
func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	_update_interaction_enabled()
	flashlight.input_enabled = enabled
	_capture_mouse(enabled)


## Mostra o galão na mão direita do corpo, que ergue o braço (sem o corpo, na frente da câmera), e
## bloqueia o que exige mãos livres (GDD 1.2.24).
func set_carrying(carrying: bool) -> void:
	_carried_jerrycan.visible = carrying
	if body_enabled:
		_body.set_carrying(carrying)
	interaction.hands_busy = carrying


## Senta com os pés em `seat.origin`, de frente para onde o assento aponta. O olhar vira
## até `yaw_limit_degrees` para cada lado; só o pulo levanta. Ignorado com o jogador já
## sentado, morto ou derrubado.
func sit(seat: Transform3D, yaw_limit_degrees: float) -> void:
	if is_seated or is_dead or is_knocked_down:
		return
	is_seated = true
	velocity = Vector3.ZERO
	global_position = seat.origin
	_seat_yaw = seat.basis.get_euler().y
	_seat_yaw_limit = deg_to_rad(yaw_limit_degrees)
	rotation.y = _seat_yaw
	_head.rotation.x = 0.0


## Leva o jogador sentado para o assento movido, mantendo a direção do olhar (o painel de debug
## muda a distância da cadeira à mesa). Em pé, não faz nada.
func move_seat(seat: Transform3D) -> void:
	if not is_seated:
		return
	global_position = seat.origin


## Derruba o jogador por `seconds`, ou pelo tempo que ainda restar, se for maior: ajoelha, sai da
## cadeira e não anda, não pula, não interage nem solta o galão. O olhar e a lanterna continuam
## livres. Desligar a interação tira o foco e cancela uma barra em andamento.
func knock_down(seconds: float) -> void:
	is_seated = false
	is_knocked_down = true
	_knockdown_left = maxf(_knockdown_left, seconds)
	_update_interaction_enabled()


## Devolve a posição e a direção da câmera, o olho do jogador.
func eye_transform() -> Transform3D:
	return _camera.global_transform


## Mata o jogador uma única vez e trava os controles. Invulnerável, não faz nada.
func kill(cause: StringName) -> void:
	if is_dead or invulnerable:
		return
	is_dead = true
	set_controls_enabled(false)
	died.emit(cause)


## Leva o jogador em pé, parado, até `point`, sem contar como queda (painel de debug).
func teleport(point: Vector3) -> void:
	is_seated = false
	velocity = Vector3.ZERO
	global_position = point
	_fall_damage.cancel_fall()


## Devolve a câmera do olhar do jogador (para o painel de debug trocar o ambiente dela).
func view_camera() -> Camera3D:
	return _camera


## Diz se a corrida está bloqueada por uma queda média.
func is_sprint_blocked() -> bool:
	return _fall_damage.is_sprint_blocked()


## Encerra o bloqueio da corrida por queda (painel de debug).
func clear_sprint_block() -> void:
	_fall_damage.clear_sprint_block()


## Calcula o ponto e a velocidade de saída do galão e emite `drop_requested`. Quem solta de fato
## é o farol.
func _request_drop() -> void:
	var forward: Vector3 = -_camera.global_basis.z
	var at: Vector3 = _carried_jerrycan.global_position
	# Colado numa parede, o galão nasceria dentro dela: recua até a frente do obstáculo.
	var query := PhysicsRayQueryParameters3D.create(
		_camera.global_position, at, CollisionLayers.WORLD | CollisionLayers.BARRIERS
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		at = hit["position"] - forward * drop_wall_margin
	var carried_velocity := Vector3(velocity.x, 0.0, velocity.z)
	drop_requested.emit(at, carried_velocity + forward * drop_throw_speed)


## Aplica a gravidade e o pulo e acelera o horizontal até `direction × speed` (m/s) somado ao
## empurrão do topo de uma máquina, sem mover o corpo. Andar contra o empurrão não o segura.
func _walk(direction: Vector3, speed: float, jump_pressed: bool, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif jump_pressed:
		velocity.y = jump_velocity
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var target: Vector3 = PushOffRules.steer(direction * speed, _push)
	horizontal = horizontal.move_toward(target, acceleration * speed * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


## Gira o corpo no eixo Y e a cabeça no eixo X, em radianos, respeitando os limites do olhar e o
## limite sentado.
func _look(turn: Vector2) -> void:
	rotation.y -= turn.x
	if is_seated:
		rotation.y = SeatRules.clamp_yaw(rotation.y, _seat_yaw, _seat_yaw_limit)
	var max_pitch: float = deg_to_rad(max_pitch_degrees)
	_head.rotation.x = clampf(_head.rotation.x - turn.y, -max_pitch, max_pitch)


## Passa ao corpo a velocidade, o olhar e a pose do jogador e leva o galão carregado à mão
## direita. Sem o corpo, não faz nada.
func _update_body(delta: float) -> void:
	if not body_enabled:
		return
	_body.update_body(_body_pose(), velocity, global_basis, _head.rotation.x, is_on_floor(), delta)
	if _carried_jerrycan.visible:
		# De pé como o corpo (só gira com o jogador), na mão direita.
		_carried_jerrycan.global_transform = Transform3D(
			global_basis, _body.right_hand().global_position + global_basis * carried_hand_offset
		)


## Devolve a pose do corpo: ajoelhado, sentado, agarrado na escada de mão ou em pé.
func _body_pose() -> PlayerBody.Pose:
	if is_knocked_down:
		return PlayerBody.Pose.KNEELING
	if is_seated:
		return PlayerBody.Pose.SEATED
	if _ladder_climber.is_climbing():
		return PlayerBody.Pose.CLIMBING
	return PlayerBody.Pose.STANDING


## Devolve a altura da cabeça para o estado atual: ajoelhado, sentado ou em pé.
func _target_head_height() -> float:
	if is_knocked_down:
		return kneeling_head_height
	if is_seated:
		return seated_head_height
	return _standing_head_height


## Desconta o tempo da derrubada e, quando ele acaba, libera o jogador e a interação.
func _update_knockdown(delta: float) -> void:
	if not is_knocked_down:
		return
	_knockdown_left -= delta
	if _knockdown_left <= 0.0:
		is_knocked_down = false
		_update_interaction_enabled()


## Liga a interação só com os controles ligados e o jogador fora da derrubada.
func _update_interaction_enabled() -> void:
	interaction.input_enabled = _controls_enabled and not is_knocked_down


## Devolve a velocidade de corrida com a tecla segura e sem bloqueio; senão, a de caminhada.
func _current_speed() -> float:
	if Input.is_action_pressed("sprint") and not _fall_damage.is_sprint_blocked():
		return sprint_speed
	return walk_speed


## Captura o mouse para o jogo ou o libera para os menus.
func _capture_mouse(captured: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


## Mata o jogador com a causa de queda.
func _on_fall_damage_fatal_fall() -> void:
	kill(CAUSE_FALL)


## Repassa o bloqueio da corrida para quem está fora do jogador.
func _on_fall_damage_sprint_blocked_changed(active: bool) -> void:
	sprint_blocked_changed.emit(active)
