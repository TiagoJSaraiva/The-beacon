extends GdUnitTestSuite
## Movimento livre da câmera de segurança no modo de controle do debug.

const EPSILON := Vector3(0.001, 0.001, 0.001)


func test_forward_follows_the_yaw_and_stays_level() -> void:
	# Olhando para +X e um pouco para baixo.
	var pose := Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-30.0), -PI / 2.0, 0.0)), Vector3.ZERO
	)
	var moved: Transform3D = CameraNudgeRules.moved(pose, Vector3(0.0, 0.0, 1.0), 0.5, 4.0)
	assert_vector(moved.origin).is_equal_approx(Vector3(2.0, 0.0, 0.0), EPSILON)
	var right: Transform3D = CameraNudgeRules.moved(pose, Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	assert_vector(right.origin).is_equal_approx(Vector3(0.0, 0.0, 1.0), EPSILON)
	var up: Transform3D = CameraNudgeRules.moved(pose, Vector3(0.0, 1.0, 0.0), 1.0, 2.0)
	assert_vector(up.origin).is_equal_approx(Vector3(0.0, 2.0, 0.0), EPSILON)
	assert_bool(moved.basis.is_equal_approx(pose.basis)).is_true()


func test_turning_changes_yaw_and_pitch_without_roll() -> void:
	var pose := Transform3D.IDENTITY
	var turned: Transform3D = CameraNudgeRules.turned(pose, Vector2(1.0, 1.0), 1.0, 30.0)
	assert_float(rad_to_deg(CameraNudgeRules.yaw_of(turned.basis))).is_equal_approx(-30.0, 0.01)
	assert_float(rad_to_deg(CameraNudgeRules.pitch_of(turned.basis))).is_equal_approx(30.0, 0.01)
	# Sem rolar: o eixo para a direita continua horizontal.
	assert_float(turned.basis.x.y).is_equal_approx(0.0, 0.001)


func test_pitch_stops_at_the_limit() -> void:
	var turned: Transform3D = CameraNudgeRules.turned(
		Transform3D.IDENTITY, Vector2(0.0, 1.0), 10.0, 90.0
	)
	assert_float(rad_to_deg(CameraNudgeRules.pitch_of(turned.basis))).is_equal_approx(
		CameraNudgeRules.MAX_PITCH_DEGREES, 0.01
	)


func test_fov_changes_within_limits() -> void:
	assert_float(CameraNudgeRules.changed_fov(60.0, 1.0, 0.5, 20.0, 20.0, 120.0)).is_equal(70.0)
	assert_float(CameraNudgeRules.changed_fov(60.0, -1.0, 10.0, 20.0, 20.0, 120.0)).is_equal(20.0)


func test_description_has_an_aim_point_ahead() -> void:
	var text: String = CameraNudgeRules.describe("DoorCamera", Transform3D.IDENTITY, 60.0)
	assert_str(text).contains("DoorCamera").contains("alvo (0.00, 0.00, -10.00)")
