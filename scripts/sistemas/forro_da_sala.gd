extends MeshInstance3D
class_name ForroDaSala
# A raiz que forra uma sala da árvore oca. A conta é cara pra um celular: roda fora da linha principal, e a malha entra quando fica pronta. Sem janela, faz na hora.

var _tarefa := -1
var _molde: Molde

func forrar(celulas: Dictionary, vaos: Dictionary, alto: float) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if DisplayServer.get_name() == "headless":
		mesh = Mata.forro(celulas, vaos, alto, position).malha_que_some()
		return
	var canto := position
	_tarefa = WorkerThreadPool.add_task(func() -> void: _molde = Mata.forro(celulas, vaos, alto, canto))

func _process(_dt: float) -> void:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		_acabar()
		mesh = _molde.malha_que_some()
		_molde = null
	if _tarefa < 0:
		set_process(false)

func _acabar() -> void:
	WorkerThreadPool.wait_for_task_completion(_tarefa)
	_tarefa = -1

func _exit_tree() -> void:
	if _tarefa >= 0:
		_acabar()
