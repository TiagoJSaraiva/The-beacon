extends GdUnitTestSuite
## Modo de câmera do debug: mirando o monitor, U pega a câmera do canal aberto e trava o jogador;
## andar move a câmera; U sai e devolve os controles. Sem mirar o monitor, U não faz nada.

const GAME := "res://game/game.tscn"
## Distância do jogador ao monitor, na frente da mesa.
const VIEW_DISTANCE := 1.3


func after_test() -> void:
	# A pose mudada vale até fechar o jogo; os outros testes esperam a da cena.
	CameraControl._session_poses.clear()
	CameraControl._session_fovs.clear()


func test_u_on_the_monitor_takes_the_open_channel_camera() -> void:
	var runner := scene_runner(GAME)
	var player: Player = runner.find_child("Player")
	var lighthouse: Lighthouse = runner.find_child("Lighthouse")
	var exterior: Exterior = runner.find_child("Exterior")
	var control: CameraControl = runner.find_child("CameraControl")
	await runner.simulate_frames(5)

	await _tap(runner, "debug_camera")
	assert_bool(control.active).is_false()

	await _aim_at_monitor(runner, player, lighthouse)
	assert_bool(lighthouse.monitor.is_switch_point(player.interaction.focused_target())).is_true()
	await _tap(runner, "debug_camera")
	assert_bool(control.active).is_true()
	assert_bool(player.interaction.input_enabled).is_false()

	var camera: SecurityCamera = exterior.channel_cameras()[lighthouse.monitor.channels.current]
	var start: Vector3 = camera.global_position
	runner.simulate_action_press("move_forward")
	await runner.simulate_frames(20)
	runner.simulate_action_release("move_forward")
	assert_float(camera.global_position.distance_to(start)).is_greater(0.2)

	# E passa ao próximo canal sem sair do modo, e andar move a câmera nova.
	var channel: int = lighthouse.monitor.channels.current
	await _tap(runner, "interact")
	assert_bool(control.active).is_true()
	assert_int(lighthouse.monitor.channels.current).is_not_equal(channel)
	var next_camera: SecurityCamera = exterior.channel_cameras()[
		lighthouse.monitor.channels.current
	]
	var moved_before: Vector3 = camera.global_position
	var next_start: Vector3 = next_camera.global_position
	runner.simulate_action_press("move_forward")
	await runner.simulate_frames(20)
	runner.simulate_action_release("move_forward")
	assert_float(next_camera.global_position.distance_to(next_start)).is_greater(0.2)
	assert_float(camera.global_position.distance_to(moved_before)).is_less(0.01)

	await _tap(runner, "debug_camera")
	assert_bool(control.active).is_false()
	assert_bool(player.interaction.input_enabled).is_true()


## Põe o jogador de pé na frente da mesa, olhando para o ponto de troca de canal do monitor.
func _aim_at_monitor(runner: GdUnitSceneRunner, player: Player, lighthouse: Lighthouse) -> void:
	var switch: Node3D = lighthouse.monitor.find_child("SwitchPoint")
	var front: Vector3 = lighthouse.monitor.global_transform.basis.z
	front = Vector3(front.x, 0.0, front.z).normalized()
	var spot: Vector3 = switch.global_position + front * VIEW_DISTANCE
	player.teleport(Vector3(spot.x, lighthouse.monitor.global_position.y - 0.8, spot.z))
	await runner.simulate_frames(5)
	var head: Node3D = player.find_child("Head")
	var to_switch: Vector3 = switch.global_position - head.global_position
	player.rotation.y = atan2(-to_switch.x, -to_switch.z)
	var flat: float = Vector2(to_switch.x, to_switch.z).length()
	head.rotation.x = atan2(to_switch.y, flat)
	await runner.simulate_frames(5)


## Aperta e solta a ação, com quadros entre os dois.
func _tap(runner: GdUnitSceneRunner, action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)
