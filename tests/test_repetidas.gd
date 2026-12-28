extends RefCounted
# As construções iguais num desenho só, na qualidade Leve (tarefa J29).

const Campo := preload("res://tests/campo_da_farm.gd")

var campo: Campo
var antes: int

func _abrir(nivel := Qualidade.LEVE) -> Repetidas:
	antes = Opcoes.pegar("qualidade")
	campo = Campo.new()
	await campo.abrir()
	Opcoes.mudar("qualidade", nivel)  # depois: a Principal relê as opções ao abrir
	Eventos.qualidade_mudou.emit()
	return Jogo.construcao.repetidas

func _fechar() -> void:
	campo.fechar()
	Opcoes.mudar("qualidade", antes)

func _espera(n := 4) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

# Onde o monte desenha esta malha.
func _no_monte(r: Repetidas, malha: Mesh) -> Array[Transform3D]:
	var lista: Array[Transform3D] = []
	for g: MultiMeshInstance3D in r.find_children("*", "MultiMeshInstance3D", true, false):
		if g.is_queued_for_deletion() or g.multimesh.mesh != malha:
			continue
		var b := g.multimesh.buffer
		for k in range(0, b.size(), 12):
			lista.append(Transform3D(Basis(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10])), Vector3(b[k + 3], b[k + 7], b[k + 11])))
	return lista

func _desenha_sozinha(e: Estrutura) -> bool:
	return e._malha.layers != 0

func test_as_iguais_vao_pro_monte_cada_uma_no_seu_lugar() -> bool:
	var r := await _abrir()
	var baus: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"bau", Vector3i(2 + k * 2, 0, 2), k))
	var so := campo.construir(&"fornalha", Vector3i(2, 0, 6))
	await _espera()
	var onde := _no_monte(r, baus[0]._malha.mesh)
	var certo := [onde.size() == 3, _desenha_sozinha(so)]
	for e: Estrutura in baus:
		certo.append(not _desenha_sozinha(e) and e._malha.visible)
		certo.append(onde.any(func(t: Transform3D) -> bool: return t.is_equal_approx(e._malha.global_transform)))
	_fechar()
	return Campo.certo(certo)

func test_o_mastro_so_entra_com_fio_e_o_braco_nunca() -> bool:
	var r := await _abrir()
	var qs: Array = range(2).map(func(k: int) -> Estrutura: return campo.construir(&"quebrador", Vector3i(4 + k * 3, 0, 4)))
	await _espera()
	var mastro := Obras.mastro(false)
	var isolador := Modelos.malha("isolador")
	var certo := [_no_monte(r, qs[0]._malha.mesh).size() == 2, _no_monte(r, mastro).is_empty(), _no_monte(r, isolador).is_empty()]
	var g := campo.construir(&"gerador", Vector3i(5, 0, 8))
	for q: Estrutura in qs:
		Jogo.fabrica.ligar(g, q)
	await _espera(8)
	certo.append_array([_no_monte(r, mastro).size() == 2, _no_monte(r, isolador).size() >= 2])
	var vivo: QuebradorVivo = qs[0].find_children("*", "QuebradorVivo", true, false)[0]
	certo.append(vivo._braco.layers != 0 and vivo._braco.is_visible_in_tree())
	_fechar()
	return Campo.certo(certo)

func test_quem_apanha_treme_sozinha_e_volta() -> bool:
	var r := await _abrir()
	var baus: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"bau", Vector3i(2 + k * 2, 0, 2)))
	await _espera()
	var malha: Mesh = baus[0]._malha.mesh
	baus[1]._apanhar(0.2)
	await _espera(2)
	var certo := [_desenha_sozinha(baus[1]), not _desenha_sozinha(baus[0]), _no_monte(r, malha).size() == 2]
	await _espera(90)
	certo.append_array([not _desenha_sozinha(baus[1]), _no_monte(r, malha).size() == 3])
	_fechar()
	return Campo.certo(certo)

func test_quem_sai_ou_muda_de_forma_sai_do_monte() -> bool:
	var r := await _abrir()
	var baus: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"bau", Vector3i(2 + k * 2, 0, 2)))
	var retas: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"esteira", Vector3i(4, 0, 4 + k)))
	await _espera()
	var malha: Mesh = baus[0]._malha.mesh
	var reta: Mesh = retas[0]._malha.mesh
	var certo := [_no_monte(r, malha).size() == 3, _no_monte(r, reta).size() == 3]
	Jogo.construcao.quebrar(baus[2].celula)
	campo.construir(&"esteira", Vector3i(5, 0, 4), 3)  # chega de lado na primeira: ela vira curva
	await _espera()
	certo.append_array([_no_monte(r, malha).size() == 2, retas[0]._malha.mesh != reta, _desenha_sozinha(retas[0]), _no_monte(r, reta).size() == 2 + int(not _desenha_sozinha(Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 4))))])
	Jogo.construcao.quebrar(baus[1].celula)  # sobrou um: volta a ser só ele
	await _espera()
	certo.append_array([_no_monte(r, malha).is_empty(), _desenha_sozinha(baus[0])])
	_fechar()
	return Campo.certo(certo)

# No celular cada desenho só recebe 8 luzes: no meio de muita tocha, junto, elas perderiam clarão.
func test_com_luz_demais_em_volta_nao_se_juntam() -> bool:
	var r := await _abrir()
	var baus: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"bau", Vector3i(2 + k * 2, 0, 2)))
	var malha: Mesh = baus[0]._malha.mesh
	var certo := []
	for k in Repetidas.LUZES + 1:
		await _espera()
		certo.append(_no_monte(r, malha).size() == 3)
		campo.construir(&"tocha", Vector3i(2 + k, 0, 4))
	await _espera()
	certo.append_array([_no_monte(r, malha).is_empty(), baus.all(_desenha_sozinha)])
	Jogo.construcao.quebrar(Campo.Q + Vector3i(2, 0, 4))
	await _espera()
	certo.append(_no_monte(r, malha).size() == 3)
	_fechar()
	return Campo.certo(certo)

# Dentro da rocha a camada é outra, e pedaços longe um do outro não se juntam.
func test_nem_a_caverna_nem_o_pedaco_vizinho_se_misturam() -> bool:
	var r := await _abrir()
	var a := campo.construir(&"bau", Vector3i(2, 0, 2))
	var longe := campo.construir(&"bau", Vector3i(2 + Repetidas.LADO, 0, 2))
	var b := campo.construir(&"bau", Vector3i(4, 0, 2))
	await _espera()
	var certo := [r._pedaco(a) != r._pedaco(longe), _desenha_sozinha(longe), not _desenha_sozinha(a)]
	b.set_meta("camada", Mundo.SEM_SOL)
	b.mudou.emit(b)
	await _espera()
	certo.append_array([_desenha_sozinha(a), b._malha.layers == Mundo.SEM_SOL])
	_fechar()
	return Campo.certo(certo)

func test_na_alta_cada_uma_e_a_sua_e_trocar_no_meio_vale_na_hora() -> bool:
	var r := await _abrir(Qualidade.ALTA)
	var baus: Array = range(3).map(func(k: int) -> Estrutura: return campo.construir(&"bau", Vector3i(2 + k * 2, 0, 2)))
	await _espera()
	var malha: Mesh = baus[0]._malha.mesh
	var certo := [_no_monte(r, malha).is_empty(), baus.all(_desenha_sozinha)]
	for passo: Array in [[Qualidade.LEVE, 3, false], [Qualidade.ALTA, 0, true]]:
		Opcoes.mudar("qualidade", passo[0])
		Eventos.qualidade_mudou.emit()
		await _espera()
		certo.append_array([_no_monte(r, malha).size() == passo[1], baus.all(func(e: Estrutura) -> bool: return _desenha_sozinha(e) == passo[2])])
	_fechar()
	return Campo.certo(certo)
