extends GdUnitTestSuite
## Com o térreo 1,5 vez mais alto, a escada em caracol termina no patamar novo, no mesmo ponto
## sob o alçapão, e a navmesh continua levando da porta à cabine.

const LIGHTHOUSE := "res://lighthouse/lighthouse.tscn"
const SCALE := 1.5
## Ponto no piso da cabine, longe do vão do alçapão, na altura da cena.
const CABIN_POINT := Vector3(3.0, 10.8, 2.5)


func test_taller_ground_floor_keeps_the_way_up() -> void:
	var lighthouse: Lighthouse = auto_free(load(LIGHTHOUSE).instantiate())
	add_child(lighthouse)
	var stairs: SpiralStaircase = lighthouse.find_child("SpiralStaircase")
	var landing: CSGBox3D = lighthouse.find_child("LadderLanding")
	var top_before: Vector3 = stairs.to_global(stairs.point_at(1.0))
	var landing_before: float = landing.global_position.y

	var height: float = LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT * SCALE
	var delta: float = lighthouse.height.apply(height)
	await get_tree().process_frame
	await get_tree().process_frame

	var top_after: Vector3 = stairs.to_global(stairs.point_at(1.0))
	(
		assert_float(
			Vector2(top_after.x, top_after.z).distance_to(Vector2(top_before.x, top_before.z))
		)
		. is_less(0.01)
	)
	assert_float(top_after.y).is_equal_approx(top_before.y + delta, 0.01)
	assert_float(landing.global_position.y).is_equal_approx(landing_before + delta, 0.01)

	var region := NavigationRegion3D.new()
	region.navigation_mesh = _navigation_mesh(height)
	add_child(region)
	auto_free(region)
	region.bake_navigation_mesh(false)
	for _frame: int in 10:
		await get_tree().physics_frame

	var map: RID = region.get_world_3d().navigation_map
	var entry: Vector3 = lighthouse.drowned_entry_point()
	var below: Vector3 = lighthouse.drowned_targets()[DrownedBrain.Target.TRAPDOOR_BELOW]
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, entry, below, true)
	assert_float(path[path.size() - 1].distance_to(below)).is_less(1.0)
	var cabin: Vector3 = CABIN_POINT + Vector3.UP * delta
	var path_up: PackedVector3Array = NavigationServer3D.map_get_path(map, below, cabin, true)
	assert_float(path_up[path_up.size() - 1].distance_to(cabin)).is_less(0.5)


## Devolve uma navmesh com os parâmetros da do `Game`, com a caixa de assar até a cabine.
func _navigation_mesh(height: float) -> NavigationMesh:
	var game_region: NavigationRegion3D = (
		load("res://game/game.tscn").instantiate().find_child("Navigation") as NavigationRegion3D
	)
	var mesh := game_region.navigation_mesh.duplicate() as NavigationMesh
	game_region.owner.free()
	var box: AABB = mesh.filter_baking_aabb
	box.size.y += height - LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT
	mesh.filter_baking_aabb = box
	return mesh
