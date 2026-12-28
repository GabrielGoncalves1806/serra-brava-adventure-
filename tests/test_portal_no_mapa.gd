extends RefCounted
# O portal no mapa, na jornada e na dica (tarefa A30).

const Campo := preload("res://tests/campo_da_farm.gd")

func test_aparece_com_o_nome_e_some_quebrado() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	var j := campo.p.jogador
	var mini := Minimapa.new(j)
	campo.p.add_child(mini)
	var feitos := {}
	var ouve := func(condicao: String, _n: int) -> void: feitos[condicao] = true
	Eventos.fez.connect(ouve)
	var a := campo.construir(&"portal", Vector3i(6, 0, 4))
	j._pular_pra(a.position + Vector3(0, 0, 4))
	var marcadores: int = Jogo.mapa.marcadores.size()
	var certo := [Jogo.portais.marcas().size() == 1, Jogo.portais.marcas()[0]["nome"] == Portais.de(a).nome, Jogo.portais.marcas()[0]["ligado"], mini.portais().size() == 1]
	certo.append(Jogo.progressao.passo_feito("portal", 0) and not Jogo.progressao.passo_feito("portal", 1))
	Jogo.construcao.quebrar(a.celula)  # o mesmo posto de novo não vale por dois
	a = campo.construir(&"portal", Vector3i(6, 0, 4))
	certo.append(not Jogo.concluidos.has("portal"))
	j.inventario.slots[0] = {"id": &"portal", "n": 1}
	j.selecionar(0)
	for d: Array in Dicas.PASSOS:
		Jogo.progressao.marcar("dica:" + d[0])
	var dicas := Dicas.new(j)
	certo.append(dicas._qual() == Dicas.PORTAL)
	Jogo.fabrica.desligar(a, true)
	certo.append_array([not mini.portais()[0]["ligado"], LinhaDaRede.de(a).contains("alavanca")])
	Jogo.fabrica.desligar(a, false)
	var b := campo.construir(&"portal", Vector3i(16, 0, 14))
	var g := campo.construir(&"gerador", Vector3i(2, 0, 10))
	(Jogo.fabrica.peca(g) as Maquina).inserir(&"madeira", 9)
	Jogo.fabrica.ligar(g, a)
	for k in 4:
		Jogo.fabrica.passo(0.05)
	Jogo.travessia.levar(j, j.corpo.position, 0.0)  # travessia que não é de portal não conta
	while Jogo.travessia.ativa():
		await Engine.get_main_loop().process_frame
	certo.append(not feitos.has("usou:portal"))
	j._pular_pra(a.position + Vector3(0, 0, 1.5))
	certo.append(Jogo.portais.atravessar(j, a, b) == "")
	while Jogo.travessia.ativa():
		await Engine.get_main_loop().process_frame
	certo.append(feitos.has("usou:portal") and Jogo.concluidos.has("portal") and dicas._qual() != Dicas.PORTAL)
	dicas.free()
	certo.append(LinhaDaRede.de(b).contains("outro lado") and LinhaDaRede.de(a).contains("gera"))
	j._pular_pra(b.position + Vector3(200, 0, 0))
	certo.append(mini.portais().is_empty())  # longe, só no mapa
	Jogo.construcao.quebrar(a.celula)
	certo.append_array([Jogo.portais.marcas().size() == 1, Jogo.mapa.marcadores.size() == marcadores, not JSON.stringify(Jogo.mapa.salvar()).contains(Portais.de(b).nome)])
	Eventos.fez.disconnect(ouve)
	campo.fechar()
	return Campo.certo(certo)
