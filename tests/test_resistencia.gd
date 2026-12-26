extends RefCounted
# O bloco que resiste parece que resiste (tarefa L89): racha por etapas, soa mais grave, e a ferramenta que não dá conta só tine.

const P := Vector3i(128, 51, 125)
const DT := 1.0 / 60.0
var p: Principal
var j: Jogador

func _abrir(mao: StringName, bloco: int) -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for x in range(-3, 4):
		for z in range(-6, 4):
			for y in range(-1, 4):
				Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(128.5, 50, 127.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	j.inventario.slots[0] = {"id": mao, "n": 1}
	j.selecionar(0)
	Jogo.mundo.definir_bloco(P, bloco)

func _bater() -> String:
	var problema := j.acoes.golpear({"bloco": P, "normal": Vector3i.BACK, "objeto": null}, j)
	j._physics_process(DT)
	return problema

func test_racha_mais_a_cada_golpe_e_some_quando_quebra() -> bool:
	var certo := true
	for mao: StringName in [&"picareta4", &"picareta2"]:
		await _abrir(mao, Mundo.Bloco.PEDRA)
		j._physics_process(DT)
		var etapas := [j.rachadura.etapa if j.rachadura.visible else 0]
		while Jogo.mundo.solido(P) and etapas.size() < 20:
			_bater()
			etapas.append(j.rachadura.etapa if j.rachadura.visible else 0)
		var sobe := range(1, etapas.size() - 1).all(func(i: int) -> bool: return etapas[i] > etapas[i - 1])
		if not sobe or etapas[0] != 0 or etapas[-1] != 0 or etapas.size() != Regua.golpes("pedra", mao) + 1:
			print(mao, " rachou assim: ", etapas)
			certo = false
		p.free()
	return certo

func test_parou_de_bater_o_bloco_fecha() -> bool:
	await _abrir(&"picareta1", Mundo.Bloco.PEDRA)
	for i in 4:
		_bater()
	var certo := j.rachadura.visible and j.rachadura.position == Vector3(P) + Vector3.ONE * 0.5
	Jogo.tempo += Acoes.RECUPERA_S
	j._physics_process(DT)
	certo = certo and not j.rachadura.visible
	p.free()
	return certo

func test_a_que_nao_da_conta_nao_racha_e_diz_qual_serve() -> bool:
	await _abrir(&"picareta1", Mundo.Bloco.COBRE)
	var disse := ""
	for i in 5:
		disse = _bater()
	var certo := disse == "Precisa de picareta de pedra" and not j.rachadura.visible and Jogo.mundo.bloco(P) == Mundo.Bloco.COBRE and Jogo.drops.lista().is_empty()
	p.free()
	return certo

# Quanto mais aguenta, mais grave; e só o golpe que deixa por um fio estala.
func test_o_som_diz_quanto_falta() -> bool:
	var certo := Sons.peso(0) == 1.0 and Sons.peso(2) == 1.0 and Sons.peso(5) < 1.0 and Sons.peso(9) < Sons.peso(5) and Sons.peso(24) == Sons.peso(12) and Sons.peso(12) > 0.7
	for golpes: int in [3, 5, 9, 12]:
		var estalou := range(1, golpes + 1).filter(func(i: int) -> bool: return Sons.estala(golpes, float(i) / golpes))
		if estalou != [golpes - 1]:
			print("em ", golpes, " golpes estalou nos ", estalou)
			certo = false
	return certo and not Sons.estala(2, 0.5) and not Sons.estala(0, 0.0)
