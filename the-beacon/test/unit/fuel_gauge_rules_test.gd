extends GdUnitTestSuite
## Giro do ponteiro do medidor de meia-lua.


func test_empty_and_full_point_at_the_marks() -> void:
	assert_float(FuelGaugeRules.needle_degrees(0.0, 70.0, -70.0)).is_equal_approx(70.0, 0.001)
	assert_float(FuelGaugeRules.needle_degrees(1.0, 70.0, -70.0)).is_equal_approx(-70.0, 0.001)


func test_half_points_straight_up() -> void:
	assert_float(FuelGaugeRules.needle_degrees(0.5, 70.0, -70.0)).is_equal_approx(0.0, 0.001)
	assert_float(FuelGaugeRules.needle_degrees(0.25, 70.0, -70.0)).is_equal_approx(35.0, 0.001)


func test_out_of_range_stays_on_the_scale() -> void:
	assert_float(FuelGaugeRules.needle_degrees(-0.5, 70.0, -70.0)).is_equal_approx(70.0, 0.001)
	assert_float(FuelGaugeRules.needle_degrees(1.4, 70.0, -70.0)).is_equal_approx(-70.0, 0.001)
