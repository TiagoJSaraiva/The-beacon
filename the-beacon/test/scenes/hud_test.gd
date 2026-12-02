extends GdUnitTestSuite
## Tecla de interagir da HUD: aparece e some com o foco e leva o traço com a grossura e o desfoque
## pedidos, numa margem que cabe os dois. O traço em si só se confere vendo.

const HUD := "res://ui/hud/hud.tscn"


func test_prompt_stroke_follows_the_values_and_the_prompt_toggles() -> void:
	var runner := scene_runner(HUD)
	var hud: Hud = runner.scene()
	var group: CanvasGroup = hud.find_child("PromptGroup")
	var material: ShaderMaterial = group.material
	await runner.simulate_frames(2)
	assert_bool(group.visible).is_false()
	assert_float(material.get_shader_parameter("stroke_px")).is_equal_approx(
		hud.prompt_stroke_px, 0.001
	)

	hud.set_prompt_stroke(5.0, 2.5)
	assert_float(material.get_shader_parameter("stroke_px")).is_equal_approx(5.0, 0.001)
	assert_float(material.get_shader_parameter("blur_px")).is_equal_approx(2.5, 0.001)
	assert_float(group.fit_margin).is_greater_equal(7.5)

	hud.set_prompt_stroke(-1.0, -1.0)
	assert_float(hud.prompt_stroke_px).is_equal(0.0)
	assert_float(hud.prompt_stroke_blur_px).is_equal(0.0)

	hud.show_prompt(true)
	assert_bool(group.visible).is_true()
	hud.show_prompt(false)
	assert_bool(group.visible).is_false()
