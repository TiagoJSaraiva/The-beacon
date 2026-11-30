class_name CameraNudgeRules
extends RefCounted
## Movimento livre de uma câmera de segurança no modo de controle do debug: anda no plano da
## direção para onde ela olha, sobe e desce na vertical, gira para os lados e inclina para cima e
## para baixo, sem rolar, e muda o campo de visão.

## Inclinação máxima para cima e para baixo, em graus: em 90° o giro para os lados se perde.
const MAX_PITCH_DEGREES := 89.0
## Distância do ponto à frente da câmera que a descrição sugere para o marcador `target`.
const AIM_DISTANCE := 10.0


## Devolve a pose movida por `move` (x para a direita, y para cima, z para a frente, cada um de −1
## a 1) durante `delta` segundos a `speed` metros por segundo. A frente e a direita ficam no plano
## horizontal, seguindo só o giro para os lados.
static func moved(pose: Transform3D, move: Vector3, delta: float, speed: float) -> Transform3D:
	var yaw: float = yaw_of(pose.basis)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var step: Vector3 = (right * move.x + Vector3.UP * move.y + forward * move.z) * speed * delta
	return Transform3D(pose.basis, pose.origin + step)


## Devolve a pose girada por `turn` (x para a direita, y para cima, cada um de −1 a 1) durante
## `delta` segundos a `degrees_per_second`. A inclinação fica entre ±`MAX_PITCH_DEGREES` e a
## câmera não rola.
static func turned(
	pose: Transform3D, turn: Vector2, delta: float, degrees_per_second: float
) -> Transform3D:
	var step: float = deg_to_rad(degrees_per_second) * delta
	var yaw: float = yaw_of(pose.basis) - turn.x * step
	var limit: float = deg_to_rad(MAX_PITCH_DEGREES)
	var pitch: float = clampf(pitch_of(pose.basis) + turn.y * step, -limit, limit)
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), pose.origin)


## Devolve o campo de visão mudado por `direction` (−1 fecha, 1 abre) durante `delta` segundos a
## `degrees_per_second`, entre `min_fov` e `max_fov`.
static func changed_fov(
	fov: float,
	direction: float,
	delta: float,
	degrees_per_second: float,
	min_fov: float,
	max_fov: float
) -> float:
	return clampf(fov + direction * degrees_per_second * delta, min_fov, max_fov)


## Devolve o giro para os lados da direção em que a base olha (−Z), em radianos; 0 olha para −Z.
static func yaw_of(basis: Basis) -> float:
	var forward: Vector3 = -basis.z
	return atan2(-forward.x, -forward.z)


## Devolve a inclinação da direção em que a base olha, em radianos; positiva para cima.
static func pitch_of(basis: Basis) -> float:
	return asin(clampf(-basis.z.y, -1.0, 1.0))


## Devolve a pose e o campo de visão numa linha, para levar à cena: a posição, o giro e a
## inclinação em graus e um ponto `AIM_DISTANCE` à frente, onde pôr o marcador `target` (a câmera
## mira nele ao carregar).
static func describe(name: String, pose: Transform3D, fov: float) -> String:
	var at: Vector3 = pose.origin
	var aim: Vector3 = at - pose.basis.z.normalized() * AIM_DISTANCE
	return (
		(
			"%s: posição (%.2f, %.2f, %.2f) · giro %.1f° · inclinação %.1f° · fov %.1f°"
			+ " · alvo (%.2f, %.2f, %.2f)"
		)
		% [
			name,
			at.x,
			at.y,
			at.z,
			rad_to_deg(yaw_of(pose.basis)),
			rad_to_deg(pitch_of(pose.basis)),
			fov,
			aim.x,
			aim.y,
			aim.z,
		]
	)
