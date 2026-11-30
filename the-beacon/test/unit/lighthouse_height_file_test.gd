extends GdUnitTestSuite
## Leitura do arquivo com o multiplicador da altura do térreo.

const TEST_PATH := "user://test_lighthouse_debug.txt"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_template_reads_as_default() -> void:
	assert_float(LighthouseHeightFile.parse_scale(LighthouseHeightFile.TEMPLATE)).is_equal(1.0)


func test_reads_value_with_dot_or_comma() -> void:
	var with_dot: String = "[lighthouse]\nground_floor_height_scale=1.5"
	var with_comma: String = "ground_floor_height_scale = 1,25\n"
	assert_float(LighthouseHeightFile.parse_scale(with_dot)).is_equal(1.5)
	assert_float(LighthouseHeightFile.parse_scale(with_comma)).is_equal(1.25)


func test_ignores_comments_and_missing_key() -> void:
	assert_float(LighthouseHeightFile.parse_scale("; ground_floor_height_scale=2\n")).is_equal(1.0)
	assert_float(LighthouseHeightFile.parse_scale("")).is_equal(1.0)


func test_invalid_value_is_nan() -> void:
	assert_bool(is_nan(LighthouseHeightFile.parse_scale("ground_floor_height_scale=abc"))).is_true()
	assert_bool(is_nan(LighthouseHeightFile.parse_scale("ground_floor_height_scale=-1"))).is_true()


func test_template_is_written_once_and_read_back() -> void:
	assert_float(LighthouseHeightFile.read_scale(TEST_PATH)).is_equal(1.0)
	assert_bool(LighthouseHeightFile.ensure_template(TEST_PATH)).is_true()
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("ground_floor_height_scale=2")
	file.close()
	assert_bool(LighthouseHeightFile.ensure_template(TEST_PATH)).is_true()
	assert_float(LighthouseHeightFile.read_scale(TEST_PATH)).is_equal(2.0)
