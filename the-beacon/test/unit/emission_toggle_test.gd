extends GdUnitTestSuite
## Apagar e devolver a emissão das malhas abaixo de um nó, sem mexer nos materiais originais.


func test_turns_emission_off_and_back_without_touching_the_original() -> void:
	var root: Node3D = auto_free(Node3D.new())
	var glowing := _mesh_with(_material(true))
	var plain := _mesh_with(_material(false))
	root.add_child(glowing)
	root.add_child(plain)
	var original: StandardMaterial3D = glowing.mesh.surface_get_material(0)

	var toggle := EmissionToggle.new(root)
	assert_int(toggle.surface_count()).is_equal(1)

	toggle.set_lit(false)
	var active: BaseMaterial3D = glowing.get_active_material(0)
	assert_bool(active.emission_enabled).is_false()
	assert_bool(original.emission_enabled).is_true()
	assert_object(plain.get_surface_override_material(0)).is_null()

	toggle.set_lit(true)
	assert_object(glowing.get_surface_override_material(0)).is_null()
	assert_object(glowing.get_active_material(0)).is_same(original)


func test_material_override_is_switched_as_a_whole() -> void:
	var root: Node3D = auto_free(Node3D.new())
	var glowing := _mesh_with(_material(false))
	var override := _material(true)
	glowing.material_override = override
	root.add_child(glowing)

	var toggle := EmissionToggle.new(root)
	toggle.set_lit(false)
	assert_bool((glowing.material_override as BaseMaterial3D).emission_enabled).is_false()
	toggle.set_lit(true)
	assert_object(glowing.material_override).is_same(override)


func test_nothing_emissive_does_nothing() -> void:
	var root: Node3D = auto_free(Node3D.new())
	root.add_child(_mesh_with(_material(false)))
	var toggle := EmissionToggle.new(root)
	toggle.set_lit(false)
	assert_int(toggle.surface_count()).is_equal(0)
	assert_bool(toggle.is_lit()).is_false()


func _mesh_with(material: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	return mesh


func _material(emissive: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.emission_enabled = emissive
	return material
