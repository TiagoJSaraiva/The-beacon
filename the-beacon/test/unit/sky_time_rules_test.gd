extends GdUnitTestSuite


func test_sky_runs_from_start_to_end_across_midnight() -> void:
	assert_float(SkyTimeRules.sky_hour(0.0, 21.0, 5.5)).is_equal_approx(21.0, 0.001)
	assert_float(SkyTimeRules.sky_hour(1.0, 21.0, 5.5)).is_equal_approx(5.5, 0.001)
	# Meio da noite: 21h + 4,25 h = 1h15.
	assert_float(SkyTimeRules.sky_hour(0.5, 21.0, 5.5)).is_equal_approx(1.25, 0.001)


func test_sky_advances_in_a_straight_line() -> void:
	var quarter: float = SkyTimeRules.sky_hour(0.25, 21.0, 5.5)
	var three_quarters: float = SkyTimeRules.sky_hour(0.75, 21.0, 5.5)
	assert_float(quarter).is_equal_approx(23.125, 0.001)
	assert_float(three_quarters).is_equal_approx(3.375, 0.001)


func test_progress_is_clamped_to_the_night() -> void:
	assert_float(SkyTimeRules.sky_hour(-0.5, 21.0, 5.5)).is_equal_approx(21.0, 0.001)
	assert_float(SkyTimeRules.sky_hour(2.0, 21.0, 5.5)).is_equal_approx(5.5, 0.001)


func test_sky_range_that_does_not_cross_midnight() -> void:
	assert_float(SkyTimeRules.sky_hour(0.5, 2.0, 4.0)).is_equal_approx(3.0, 0.001)
