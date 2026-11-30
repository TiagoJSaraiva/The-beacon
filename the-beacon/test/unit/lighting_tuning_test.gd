extends GdUnitTestSuite
## Valores da aba Luz: lidos da cena, aplicados às luzes por grupo e ao ambiente da câmera.


func after_test() -> void:
	LightingTuning.session = null


func test_reads_scene_values() -> void:
	var lights: InteriorLights = auto_free(InteriorLights.new())
	lights.light_scale = 0.3
	var environment := Environment.new()
	environment.ambient_light_energy = 0.1
	environment.tonemap_exposure = 1.2
	var tuning: LightingTuning = LightingTuning.from_scene(lights, environment)
	assert_float(tuning.light_scale).is_equal_approx(0.3, 0.001)
	assert_float(tuning.ambient_energy).is_equal_approx(0.1, 0.001)
	assert_float(tuning.exposure).is_equal_approx(1.2, 0.001)
	assert_float(tuning.lower_scale).is_equal(1.0)
	assert_bool(tuning.equals(tuning.copy())).is_true()


func test_applies_to_lights_and_environment() -> void:
	var lights: InteriorLights = auto_free(InteriorLights.new())
	var lower := Node3D.new()
	var upper := Node3D.new()
	lights.add_child(lower)
	lights.add_child(upper)
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.0
	lower.add_child(lamp)
	add_child(lights)
	var tuning := LightingTuning.new()
	tuning.light_scale = 0.5
	tuning.lower_scale = 3.0
	tuning.ambient_energy = 0.25
	tuning.exposure = 2.0

	tuning.apply_to_lights(lights, lower, upper)
	var environment := Environment.new()
	tuning.apply_to_environment(environment)
	assert_float(lamp.light_energy).is_equal_approx(1.5, 0.001)
	assert_float(environment.ambient_light_energy).is_equal_approx(0.25, 0.001)
	assert_float(environment.tonemap_exposure).is_equal_approx(2.0, 0.001)
	var changed: LightingTuning = tuning.copy()
	changed.exposure = 1.0
	assert_bool(tuning.equals(changed)).is_false()
