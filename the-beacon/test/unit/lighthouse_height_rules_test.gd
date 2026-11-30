extends GdUnitTestSuite
## Altura do térreo ajustável: escada que termina no mesmo ponto, voltas a mais, limites do
## multiplicador e objetos rentes à parede.

const BASE := LighthouseHeightRules.BASE_GROUND_FLOOR_HEIGHT


func test_scale_one_keeps_the_scene_staircase() -> void:
	var base: LighthouseHeightRules.StairShape = _scene_stairs()
	var shape: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(base, BASE)
	assert_float(shape.end_height).is_equal_approx(8.4, 0.0001)
	assert_float(shape.radius_shrink).is_equal_approx(0.778, 0.0001)
	assert_float(shape.turns).is_equal_approx(1.045, 0.0001)
	var slope: float = LighthouseHeightRules.slope_degrees(shape)
	assert_float(slope).is_between(
		LighthouseHeightRules.MIN_STAIR_SLOPE_DEGREES, LighthouseHeightRules.MAX_STAIR_SLOPE_DEGREES
	)


func test_top_follows_the_floor_and_radii_follow_the_wall() -> void:
	var shape: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(
		_scene_stairs(), BASE * 1.5
	)
	assert_float(shape.end_height).is_equal_approx(8.4 + BASE * 0.5, 0.0001)
	# A parede interna encolhe 1 m do chão ao piso; a escada encolhe o trecho que ela vence.
	assert_float(shape.radius_shrink).is_equal_approx(shape.end_height / (BASE * 1.5), 0.001)


func test_steep_staircase_gains_whole_turns_and_keeps_the_arrival_angle() -> void:
	var base: LighthouseHeightRules.StairShape = _scene_stairs()
	var shape: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(
		base, BASE * 2.8
	)
	assert_float(shape.turns).is_greater(base.turns)
	assert_float(fmod(shape.turns - base.turns, 1.0)).is_equal_approx(0.0, 0.0001)
	assert_float(LighthouseHeightRules.slope_degrees(shape)).is_less_equal(
		LighthouseHeightRules.MAX_STAIR_SLOPE_DEGREES
	)
	# Uma volta a menos já passaria do máximo: a volta a mais era necessária.
	shape.turns -= 1.0
	assert_float(LighthouseHeightRules.slope_degrees(shape)).is_greater(
		LighthouseHeightRules.MAX_STAIR_SLOPE_DEGREES
	)


func test_moderate_height_keeps_the_turns() -> void:
	var shape: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(
		_scene_stairs(), BASE * 1.5
	)
	assert_float(shape.turns).is_equal_approx(1.045, 0.0001)


func test_scale_is_clamped_between_min_slope_and_max_scale() -> void:
	var base: LighthouseHeightRules.StairShape = _scene_stairs()
	var low: float = LighthouseHeightRules.min_scale(base)
	assert_float(low).is_between(0.5, 1.0)
	var at_low: LighthouseHeightRules.StairShape = LighthouseHeightRules.stair_for_height(
		base, BASE * low
	)
	assert_float(LighthouseHeightRules.slope_degrees(at_low)).is_equal_approx(
		LighthouseHeightRules.MIN_STAIR_SLOPE_DEGREES, 0.01
	)
	assert_float(LighthouseHeightRules.clamp_scale(base, 0.1)).is_equal_approx(low, 0.0001)
	assert_float(LighthouseHeightRules.clamp_scale(base, 9.0)).is_equal(
		LighthouseHeightRules.MAX_SCALE
	)
	assert_float(LighthouseHeightRules.clamp_scale(base, 1.5)).is_equal(1.5)


func test_wall_object_keeps_its_gap_to_the_wall() -> void:
	var direction := Vector2(1.0, 1.0).normalized()
	var gap: float = -0.1
	var radius: float = LighthouseHeightRules.wall_radius_at(4.0, BASE) + gap
	var position := Vector3(direction.x * radius, 4.0, direction.y * radius)
	var moved: Vector3 = LighthouseHeightRules.moved_on_wall(position, 6.0, BASE * 1.5)
	var moved_flat := Vector2(moved.x, moved.z)
	assert_float(moved.y).is_equal(6.0)
	assert_float(moved_flat.normalized().dot(direction)).is_equal_approx(1.0, 0.0001)
	assert_float(moved_flat.length()).is_equal_approx(
		LighthouseHeightRules.wall_radius_at(6.0, BASE * 1.5) + gap, 0.0001
	)


func test_polygon_rises_from_the_cabin_floor_up() -> void:
	var polygon := PackedVector2Array([Vector2(7, 0), Vector2(6, 10.8), Vector2(6, 13.8)])
	var raised: PackedVector2Array = LighthouseHeightRules.raised_polygon(polygon, 2.0)
	assert_vector(raised[0]).is_equal(Vector2(7, 0))
	assert_vector(raised[1]).is_equal_approx(Vector2(6, 12.8), Vector2(0.0001, 0.0001))
	assert_vector(raised[2]).is_equal_approx(Vector2(6, 15.8), Vector2(0.0001, 0.0001))


## Devolve a escada como está na cena do farol.
func _scene_stairs() -> LighthouseHeightRules.StairShape:
	return LighthouseHeightRules.StairShape.new(4.9, 6.5, 0.778, 0.0, 8.4, 1.045)
