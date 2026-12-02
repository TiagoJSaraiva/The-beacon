class_name Jerrycan
extends RigidBody3D
## Galão de combustível com física (decisão 0017). Fica no slot do tanque, na mão do
## jogador ou solto no mundo. Na mão, o corpo some: o jogador só exibe uma cópia visual.

## Jogador interagiu com o galão (de mãos livres); o farol decide o que fazer.
signal pick_up_requested

enum Place { SLOT, HAND, WORLD }

var state: JerrycanState = JerrycanState.new(PowerConfig.new().jerrycan_capacity)
var place: Place = Place.SLOT
## Só com a mangueira estourada o galão pode ser pegado; antes disso o raio de interação passa
## por ele, sem tecla nem contorno. Quem decide é o farol.
var available: bool = false

@onready var _shape: CollisionShape3D = %Shape
@onready var _pick_point: Interactable = %PickPoint


## Faz o ponto de pegar respeitar `available`.
func _ready() -> void:
	_pick_point.usable_check = _can_pick_up


## Solto no mundo e apoiado no topo de uma máquina marcada (`PushOffTop`), desliza para a borda
## pelo menos na velocidade do empurrão.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var push: Vector3 = PushOffTop.push_from_contacts(state)
	if push.is_zero_approx():
		return
	var direction: Vector3 = push.normalized()
	var along: float = state.linear_velocity.dot(direction)
	if along < push.length():
		state.linear_velocity += direction * (push.length() - along)


## Recria o estado do galão, cheio, com a capacidade da dificuldade.
func configure(power: PowerConfig) -> void:
	state = JerrycanState.new(power.jerrycan_capacity)


## Passa o galão para a mão: congela o corpo, esconde e tira a colisão e o ponto de pegar.
func take_in_hand() -> void:
	place = Place.HAND
	freeze = true
	visible = false
	_set_solid(false)


## Solta o galão no mundo em `at`, com a física ligada e a velocidade do arremesso.
func drop(at: Vector3, throw_velocity: Vector3) -> void:
	place = Place.WORLD
	global_position = at
	visible = true
	_set_solid(true)
	freeze = false
	linear_velocity = throw_velocity
	angular_velocity = Vector3.ZERO


## Assenta o galão parado na transformação dada, a do slot.
func dock(at: Transform3D) -> void:
	place = Place.SLOT
	freeze = true
	global_transform = at
	visible = true
	_set_solid(true)


## Liga ou desliga a colisão e o ponto de pegar.
func _set_solid(solid: bool) -> void:
	# Pode ser chamado durante a física (raio de interação): adia a troca da colisão.
	_shape.set_deferred("disabled", not solid)
	_pick_point.enabled = solid


## Diz se o galão pode ser pegado agora, por quem quer que interaja.
func _can_pick_up(_user: Node3D) -> bool:
	return available


## Pede para pegar o galão. Quem decide o que acontece é o farol.
func _on_pick_point_interacted() -> void:
	pick_up_requested.emit()
