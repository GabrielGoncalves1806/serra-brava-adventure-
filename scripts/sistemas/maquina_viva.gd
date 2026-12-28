extends Node3D
class_name MaquinaViva
# O que se mexe numa máquina. Só anda com ela à vista: a conta é da Fabrica, e não depende disto.

const ATE := 45.0    # m
const FOLGA := 2.5   # m em volta dela: a lança e a árvore que cai passam da célula

var _dona: Estrutura

func a_vista() -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return true
	var meio := global_position + Vector3.UP
	var falta := meio - camera.global_position
	if falta.length() > ATE:
		return false
	return falta.length() < FOLGA * 2.0 or camera.is_position_in_frustum(meio) \
		or camera.is_position_in_frustum(meio - camera.global_basis.x * FOLGA * signf(falta.dot(camera.global_basis.x)))
