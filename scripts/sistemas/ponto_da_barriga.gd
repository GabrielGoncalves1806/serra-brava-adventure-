extends PontoFraco
class_name PontoDaBarriga
# O ponto fraco da Aranha-rainha: a marca laranja da barriga, que só se vê com ela de costas. O desenho já está na pele e acende com ela; aqui ficam só o clarão e a luz.

func montar(pai: Node3D, pivo: Vector3) -> void:
	super(pai, pivo)
	for no in get_children():
		if no is MeshInstance3D and no != _clarao:
			no.visible = false
	_clarao.position = Vector3.ZERO
	_luz.position = Vector3.DOWN * dados()["raio"]   # contado da barriga: com ela de costas, é pra cima

func _vestir() -> void:
	super()
	_globo.visible = false
	for m in _palpebras:
		m.visible = false
