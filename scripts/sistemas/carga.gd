extends MeshInstance3D
class_name Carga
# O item que vai em cima da esteira. Só lê onde ele está.

const TAMANHO := 0.42
const LONA := 0.31

var _dona: Estrutura
var _mostra: StringName = &""

func _init(dona: Estrutura) -> void:
	_dona = dona

func _process(_dt: float) -> void:
	var e := Jogo.fabrica.peca(_dona) as Esteira if Jogo.fabrica != null else null  # quem acabou de sair ainda desenha um quadro, com outra peça já no lugar
	visible = e != null and e.item != &""
	if not visible:
		return
	if e.item != _mostra:
		_mostra = e.item
		mesh = Modelos.item(e.item)
		scale = Vector3.ONE * TAMANHO / mesh.get_aabb().get_longest_axis_size()
	# entra pelo lado de onde veio, passa pelo meio e sai pela frente
	var onde := Vector3(e.veio) * (0.5 - e.andou) if e.andou < 0.5 else Vector3(e.saidas()[0]) * (e.andou - 0.5)
	position = onde + Vector3(0, LONA - mesh.get_aabb().position.y * scale.y, 0)
	rotation.y = atan2(e.dir.x, e.dir.z)
