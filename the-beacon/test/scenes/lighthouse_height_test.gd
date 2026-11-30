extends GdUnitTestSuite
## Com o térreo mais alto (×1,5, a mesma volta; ×2,5, uma volta a mais), a escada em caracol
## termina no patamar novo, no mesmo ponto sob o alçapão, e a navmesh continua levando da porta à
## cabine.

const LIGHTHOUSE := "res://lighthouse/lighthouse.tscn"
## Ponto no piso da cabine, longe do vão do alçapão, na altura da cena.
const CABIN_POINT := Vector3(3.0, 10.8, 2.5)


func test_taller_ground_floor_keeps_the_way_up() -> void:
	await _check_way_up(1.5, 0.0)


func test_much_taller_ground_floor_adds_a_turn_and_keeps_the_way_up() -> void:
	await _check_way_up(2.5, 1.0)


## Leva o térreo a `scale` vezes a altura da cena e confere as voltas a mais da escada, o ponto de
## chegada, o patamar e os caminhos da porta à cabine.
func _check_way_up(scale: float, extra_turns: float) -> void:
	var lighthouse: Lighthouse = auto_free(load(LIGHTHOUSE).instantiate())
	add_child(lighthouse)
	var stairs: SpiralStaircase = lighthouse.find_child("SpiralStaircase")
	var landing: CSGBox3D = lighthouse.find_child("LadderLanding")
	var top_before: Vector3 = stairs.to_global(stairs.point_at(1.0))
	var landing_before: float = landing.global_position.y
	var turns_before: float = stairs.turns

	var height: float = LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT * scale
	var delta: float = lighthouse.height.apply(height)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(stairs.turns).is_equal_approx(turns_before + extra_turns, 0.0001)
	var top_after: Vector3 = stairs.to_global(stairs.point_at(1.0))
	var top_shift: float = Vector2(top_after.x, top_after.z).distance_to(
		Vector2(top_before.x, top_before.z)
	)
	assert_float(top_shift).is_less(0.01)
	assert_float(top_after.y).is_equal_approx(top_before.y + delta, 0.01)
	assert_float(landing.global_position.y).is_equal_approx(landing_before + delta, 0.01)

	var map: RID = await _bake_navigation(delta)
	var entry: Vector3 = lighthouse.drowned_entry_point()
	var below: Vector3 = lighthouse.drowned_targets()[DrownedBrain.Target.TRAPDOOR_BELOW]
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, entry, below, true)
	assert_float(path[path.size() - 1].distance_to(below)).is_less(1.0)
	var cabin: Vector3 = CABIN_POINT + Vector3.UP * delta
	var path_up: PackedVector3Array = NavigationServer3D.map_get_path(map, below, cabin, true)
	assert_float(path_up[path_up.size() - 1].distance_to(cabin)).is_less(0.5)


## Assa a navmesh do farol como o `Game` com a altura mudada `delta` e devolve o mapa dela, já
## sincronizado.
func _bake_navigation(delta: float) -> RID:
	var game: Node = load("res://game/game.tscn").instantiate()
	var game_region := game.find_child("Navigation") as NavigationRegion3D
	var mesh: NavigationMesh = LighthouseHeightOverride.navigation_mesh_for(
		game_region.navigation_mesh, delta
	)
	game.free()
	var region: NavigationRegion3D = auto_free(NavigationRegion3D.new())
	region.navigation_mesh = mesh
	add_child(region)
	region.bake_navigation_mesh(false)
	# O mapa de navegação só incorpora a região nova depois de alguns quadros de física.
	for _frame: int in 10:
		await get_tree().physics_frame
	return region.get_world_3d().navigation_map
