extends GdUnitTestSuite
## Valores da aba Ajustes: cópia, comparação, aplicação na mesa e a linha para o console.


func after_test() -> void:
	AdjustmentsTuning.session = null


func test_copy_equals_and_differs() -> void:
	var tuning := AdjustmentsTuning.new()
	var other: AdjustmentsTuning = tuning.copy()
	assert_bool(tuning.equals(other)).is_true()
	other.chair_distance = 1.1
	assert_bool(tuning.equals(other)).is_false()


func test_applies_chair_distance_and_monitor_scale() -> void:
	var chair: Node3D = auto_free(Node3D.new())
	chair.position = Vector3(0.2, 0.0, 0.85)
	var monitor: Node3D = auto_free(Node3D.new())
	var tuning := AdjustmentsTuning.new()
	tuning.chair_distance = 1.3
	tuning.monitor_scale = 1.8

	tuning.apply_to_desk(chair, monitor)
	# A cadeira só se afasta da mesa: o resto da posição não muda.
	assert_vector(chair.position).is_equal_approx(Vector3(0.2, 0.0, 1.3), Vector3.ONE * 0.001)
	assert_vector(monitor.scale).is_equal_approx(Vector3.ONE * 1.8, Vector3.ONE * 0.001)


func test_describe_says_where_each_value_lives() -> void:
	var text: String = AdjustmentsTuning.new().describe()
	assert_str(text).contains("Player.seated_head_height")
	assert_str(text).contains("Desk/Chair")
	assert_str(text).contains("Desk/Monitor")
	assert_str(text).contains("prompt_stroke_px")
