extends RefCounted

func test_bloco_e_normal_em_6_direcoes() -> bool:
	var mira := Mira.new()
	mira.mundo = Mundo.new()
	var centro := Vector3i(64, 30, 64)
	var certo := true
	for d: Vector3i in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var bloco := centro + d * 4
		mira.mundo.definir_bloco(bloco, Mundo.Bloco.PEDRA)
		mira.mundo.definir_bloco(bloco + d, Mundo.Bloco.PEDRA)  # o de trás não pode ganhar
		var r := mira.raio(Vector3(centro) + Vector3(0.5, 0.4, 0.6), Vector3(d), 6.0)
		if r.get("bloco") != bloco or r.get("normal") != -d:
			print(d, " -> ", r)
			certo = false
	mira.mundo.free()
	return certo

func test_diagonal_longe_e_vazio() -> bool:
	var mira := Mira.new()
	mira.mundo = Mundo.new()
	mira.mundo.definir_bloco(Vector3i(67, 30, 66), Mundo.Bloco.PEDRA)
	var origem := Vector3(64.5, 30.5, 64.5)
	var certo: bool = mira.raio(origem, Vector3(3, 0, 2), 6.0).get("bloco") == Vector3i(67, 30, 66)
	certo = certo and mira.raio(origem, Vector3(3, 0, 2), 2.0).is_empty()
	certo = certo and mira.raio(origem, Vector3.UP, 6.0).is_empty() and mira.raio(origem, Vector3.ZERO, 6.0).is_empty()
	mira.mundo.free()
	return certo

func test_objeto_na_frente_do_bloco() -> bool:
	var mira := Mira.new()
	mira.mundo = Mundo.new()
	mira.mundo.definir_bloco(Vector3i(68, 30, 64), Mundo.Bloco.PEDRA)
	var o := ObjetoMundo.new()
	o.configurar("arvore", Vector3i(66, 30, 64))
	o.fincar(mira.mundo)
	var certo: bool = mira.raio(Vector3(64.5, 30.5, 64.5), Vector3.RIGHT, 6.0).get("objeto") == o
	o.free()
	mira.mundo.free()
	return certo
