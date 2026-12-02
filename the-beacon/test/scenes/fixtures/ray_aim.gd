class_name RayAim
extends RefCounted
## Mira de teste: põe um `InteractionRay` real no olho dado, olhando para o alvo, e devolve o
## interativo que ele encontra depois de alguns quadros de física.

const REACH := 2.2
const SETTLE_FRAMES := 4


static func focus_from(parent: Node3D, eye: Vector3, target: Vector3) -> Interactable:
	var ray := InteractionRay.new()
	ray.target_position = Vector3.FORWARD * REACH
	parent.add_child(ray)
	ray.global_position = eye
	ray.look_at(target)
	for _frame: int in SETTLE_FRAMES:
		await parent.get_tree().physics_frame
	var focused: Interactable = ray.focused_target()
	ray.queue_free()
	return focused
