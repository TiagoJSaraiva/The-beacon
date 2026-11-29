extends GdUnitTestSuite


func test_thickness_scales_with_buffer_height() -> void:
	assert_float(HighlightRules.thickness_px(1080, 2.0)).is_equal_approx(2.0, 0.001)
	assert_float(HighlightRules.thickness_px(2160, 2.0)).is_equal_approx(4.0, 0.001)
	assert_float(HighlightRules.thickness_px(810, 2.0)).is_equal_approx(1.5, 0.001)


func test_thickness_never_drops_below_one_pixel() -> void:
	assert_float(HighlightRules.thickness_px(200, 2.0)).is_equal_approx(1.0, 0.001)
	assert_float(HighlightRules.thickness_px(0, 2.0)).is_equal_approx(1.0, 0.001)


func test_buffer_size_follows_the_3d_scale() -> void:
	assert_vector(HighlightRules.buffer_size(Vector2i(1600, 900), 1.0)).is_equal(
		Vector2i(1600, 900)
	)
	assert_vector(HighlightRules.buffer_size(Vector2i(1600, 900), 0.75)).is_equal(
		Vector2i(1200, 675)
	)
	# Arredonda para o inteiro mais próximo, como o Godot faz ao criar o buffer.
	assert_vector(HighlightRules.buffer_size(Vector2i(1601, 901), 0.5)).is_equal(Vector2i(801, 451))


func test_buffer_size_is_never_empty() -> void:
	assert_vector(HighlightRules.buffer_size(Vector2i(0, 0), 0.5)).is_equal(Vector2i(1, 1))
