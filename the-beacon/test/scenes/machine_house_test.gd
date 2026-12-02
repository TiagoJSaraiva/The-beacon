extends GdUnitTestSuite
## Casa de máquinas no farol: quebrada, o ponto de conserto é alcançado pelo raio de interação
## real, de frente para a carcaça (que já ficou com o ponto dentro da colisão dela).

const LIGHTHOUSE := "res://lighthouse/lighthouse.tscn"


func test_broken_machine_house_is_repaired_through_the_real_ray() -> void:
	var runner := scene_runner(LIGHTHOUSE)
	var lighthouse: Lighthouse = runner.scene()
	await runner.simulate_frames(2)
	var house: MachineHouse = lighthouse.machine_house
	var repair_point: Interactable = house.find_child("RepairPoint")
	var front: Vector3 = _front_face_center(house)

	var eye: Vector3 = front + house.global_basis.z * 1.2 + Vector3.UP * 0.7
	assert_object(await RayAim.focus_from(lighthouse, eye, front)).is_null()

	house.break_down()
	assert_object(await RayAim.focus_from(lighthouse, eye, front)).is_same(repair_point)


## Devolve o meio da face da frente (+Z) da colisão da carcaça, onde quer que ela esteja escalada.
func _front_face_center(house: MachineHouse) -> Vector3:
	var shape_node: CollisionShape3D = house.find_child("Housing").find_child("CollisionShape3D")
	var box: BoxShape3D = shape_node.shape
	return shape_node.global_transform * Vector3(0.0, 0.0, box.size.z * 0.5)
