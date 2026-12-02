extends GdUnitTestSuite
## Com o nevoeiro tomando o farol, uma carranca surge longe do jogador; com ele perto e à
## vista, ela pula e cega. Ela só surge no chão por onde se anda, nunca no telhado nem no topo
## das máquinas.

const GAME := "res://game/game.tscn"


func test_figurehead_spawns_away_and_blinds_up_close() -> void:
	var runner := scene_runner(GAME)
	var fog: FogSystem = runner.find_child("FogSystem")
	var director: FigureheadDirector = runner.find_child("FigureheadDirector")
	var player: Player = runner.find_child("Player")
	# A navmesh é assada depois do primeiro frame.
	await runner.simulate_frames(10)

	monitor_signals(director)
	fog.start()
	fog.state.advance = 1.0
	await assert_signal(director).wait_until(2000).is_emitted("appeared")
	var figurehead: Figurehead = director.find_child("Figurehead", true, false)
	assert_object(figurehead).is_not_null()
	var distance: float = figurehead.global_position.distance_to(player.eye_transform().origin)
	assert_float(distance).is_greater_equal(director.tracker.config.min_spawn_distance)

	var eye: Transform3D = player.eye_transform()
	figurehead.global_position = player.global_position - eye.basis.z.slide(Vector3.UP) * 2.0
	await assert_signal(director).wait_until(2000).is_emitted(
		"player_blinded", [director.tracker.config.blind_seconds]
	)


func test_figureheads_only_spawn_on_floor_connected_to_the_door() -> void:
	var runner := scene_runner(GAME)
	var fog: FogSystem = runner.find_child("FogSystem")
	var director: FigureheadDirector = runner.find_child("FigureheadDirector")
	var lighthouse: Lighthouse = runner.find_child("Lighthouse")
	await runner.simulate_frames(10)
	# Muitas vagas e sem intervalo: várias aparições em poucos quadros. Sem o filtro, cerca de 40%
	# dos pontos sorteados caíam no telhado do farol.
	var config := FigureheadConfig.new()
	config.max_simultaneous = 25
	config.spawn_interval_seconds = 0.0
	config.trigger_range = 0.0
	director.configure(config)

	monitor_signals(director)
	fog.start()
	fog.state.advance = 1.0
	# Na rodada completa, com a máquina carregada, a navmesh pode demorar a ficar pronta: espera a
	# primeira aparição antes de contar.
	await assert_signal(director).wait_until(3000).is_emitted("appeared")
	await runner.simulate_frames(40)
	var spawned: Array[Node] = director.find_children("*", "Figurehead", false, false)
	assert_int(spawned.size()).is_greater(10)
	var map: RID = lighthouse.get_world_3d().navigation_map
	var door: Vector3 = NavigationServer3D.map_get_closest_point(
		map, lighthouse.drowned_entry_point()
	)
	var roof_y: float = lighthouse.find_child("Roof").global_position.y
	for node: Node in spawned:
		var point: Vector3 = (node as Figurehead).global_position
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, point, door, true)
		assert_bool(FigureheadSpawnRules.reaches_anchor(path, door, 0.5)).is_true()
		assert_float(point.y).is_less(roof_y)
