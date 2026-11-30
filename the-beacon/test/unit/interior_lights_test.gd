extends GdUnitTestSuite
## Força das luzes do farol: escala a energia (geral e por grupo) e o alcance de cada luz a partir
## dos valores da cena, sem acumular.


func test_scales_from_the_scene_energy() -> void:
	var lights: InteriorLights = auto_free(InteriorLights.new())
	var group := Node3D.new()
	lights.add_child(group)
	var lamp := OmniLight3D.new()
	lamp.light_energy = 2.0
	group.add_child(lamp)
	lights.light_scale = 0.5
	add_child(lights)
	assert_float(lamp.light_energy).is_equal_approx(1.0, 0.001)

	lights.light_scale = 0.25
	assert_float(lamp.light_energy).is_equal_approx(0.5, 0.001)
	lights.light_scale = 1.0
	assert_float(lamp.light_energy).is_equal_approx(2.0, 0.001)


func test_group_and_range_scale_from_the_scene_values() -> void:
	var lights: InteriorLights = auto_free(InteriorLights.new())
	var lower := Node3D.new()
	var upper := Node3D.new()
	lights.add_child(lower)
	lights.add_child(upper)
	var low_lamp := OmniLight3D.new()
	low_lamp.light_energy = 2.0
	low_lamp.omni_range = 4.0
	lower.add_child(low_lamp)
	var high_lamp := OmniLight3D.new()
	high_lamp.light_energy = 2.0
	upper.add_child(high_lamp)
	lights.light_scale = 0.5
	add_child(lights)

	lights.set_group_scale(lower, 2.0)
	assert_float(low_lamp.light_energy).is_equal_approx(2.0, 0.001)
	assert_float(high_lamp.light_energy).is_equal_approx(1.0, 0.001)
	assert_float(lights.group_scale(upper)).is_equal(1.0)

	lights.range_scale = 1.5
	lights.range_scale = 0.5
	assert_float(low_lamp.omni_range).is_equal_approx(2.0, 0.001)
	lights.set_group_scale(lower, 1.0)
	assert_float(low_lamp.light_energy).is_equal_approx(1.0, 0.001)
