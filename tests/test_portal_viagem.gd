extends RefCounted
# A viagem de verdade (tarefa A29): casa, Ilha do Farol, Ilha Partida e uma caverna, só com energia em casa, salvando e abrindo no meio.

const Viajante := preload("res://tests/viajante.gd")

var v := Viajante.new()

# O lugar mais perto em que ele cabe de pé, com a frente livre: {p, giro}.
func _lugar(perto: Vector3i, longe := 14) -> Dictionary:
	for r in range(2, longe):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				for y: int in [0, 1, -1, 2, -2]:
					for giro in 2 if maxi(absi(x), absi(z)) == r else 0:
						var p := perto + Vector3i(x, y, z)
						if Jogo.construcao.pode_colocar(&"portal", p, giro) == "":
							return {"p": p, "giro": giro}
	return {}

func _por(perto: Vector3i, longe := 14) -> Estrutura:
	var onde := _lugar(perto, longe)
	if onde.is_empty():
		return null
	Jogo.construcao.colocar(&"portal", onde["p"], onde["giro"])
	return Jogo.construcao.em(onde["p"])

func _ir(de: Estrutura, pra: Estrutura) -> bool:
	v.j._pular_pra(Portais.saida(de))
	var disse: String = Jogo.portais.atravessar(v.j, de, pra)
	if disse != "":
		print("   não foi: ", disse)
		return false
	while Jogo.travessia.ativa():
		await Engine.get_main_loop().process_frame
	var certo := v.chao_certo()
	await v.quadros(30)
	var aqui := Vector3i((v.j.corpo.position + Vector3.UP * 0.2).floor())
	certo.append_array([v.j.corpo.position.distance_to(pra.position) < 5.0, v.j.corpo.no_chao, not Jogo.mundo.barra(aqui), not Jogo.mundo.barra(aqui + Vector3i.UP), Jogo.portais.destino(de) == pra])
	return v.diz(certo)

func _passos(n := 5) -> void:
	for k in n:
		Jogo.fabrica.passo(0.05)

func test_tres_ilhas_e_uma_caverna_com_save_no_meio() -> bool:
	v.abrir()
	var certo := []
	var casa := _por(Vector3i(v.j.corpo.position.floor()))
	var g := Vector3i.ZERO
	for x in range(-9, 10):  # um gerador por perto, com lenha
		for z in range(-9, 10):
			var c := casa.celula + Vector3i(x, 0, z)
			if g == Vector3i.ZERO and c.distance_to(casa.celula) > 3 and Jogo.construcao.pode_colocar(&"gerador", c) == "":
				g = c
	Jogo.construcao.colocar(&"gerador", g, 0)
	(Jogo.fabrica.peca(Jogo.construcao.em(g)) as Maquina).inserir(&"madeira", 60)
	Jogo.fabrica.ligar(Jogo.construcao.em(g), casa)
	_passos()
	var la := {}
	for id: String in ["farol", "partida"]:
		var onde := v.pe_em(id)
		Jogo.arquipelago.garantir(id)
		la[id] = _por(Vector3i(onde.floor()), 20)
		certo.append(la[id] != null and Ilhas.em(la[id].position)["id"] == id and Portais.de(la[id]).nome == Portais.DA_ILHA[id])
	var funda: Estrutura = null
	for p: Vector3i in Terreno.da(Viajante.SEMENTE).cavernas.pisos:
		if funda == null and p.x % 3 == 0 and Jogo.mundo.fundo(Vector3(p)) > 8.0:
			for giro in 2:
				if funda == null and Jogo.construcao.pode_colocar(&"portal", p, giro) == "":
					Jogo.construcao.colocar(&"portal", p, giro)
					funda = Jogo.construcao.em(p)
	certo.append(funda != null and Portais.de(funda).nome == "Portal da caverna")
	if certo.has(false):
		v.fechar()
		return v.diz(certo)
	certo.append(await _ir(casa, la["farol"]))
	certo.append(await _ir(la["farol"], casa))        # lá não tem energia: vale a de casa
	certo.append(Jogo.portais.problema(la["farol"], la["partida"]).contains("energia"))  # e entre dois sem energia, nada
	certo.append(await _ir(casa, la["partida"]))
	Jogo.portais.batizar(v.j, la["partida"], "Baía")
	Jogo.portais.chave(v.j, la["partida"], true)
	Jogo.fabrica.desligar(la["farol"], true)
	certo.append(Salvar.salvar() == OK)
	var celulas := [casa.celula, la["farol"].celula, la["partida"].celula, funda.celula]
	v.fechar()
	v.abrir()
	Jogo.fabrica.passo(0.05)
	_passos()
	var ps := celulas.map(func(c: Vector3i) -> Estrutura: return Jogo.construcao.no_canto(c))
	certo.append_array([Jogo.portais.lista.size() == 4, ps.all(func(e: Estrutura) -> bool: return Portais.e_portal(e)), Jogo.arquipelago.prontas.has("farol") and Jogo.arquipelago.prontas.has("partida")])
	if certo.has(false):
		v.fechar()
		return v.diz(certo)
	certo.append_array([Portais.de(ps[2]).nome == "Baía", Jogo.portais.destino(ps[0]) == ps[2], Jogo.portais.destino(ps[2]) == ps[0], ps[1].desligada, not ps[0].desligada])
	certo.append(Ilhas.em(v.j.corpo.position).get("id") == "partida")  # acordou onde salvou, do lado do portal
	certo.append(Jogo.portais.problema(ps[0], ps[1]) != "")
	Jogo.fabrica.desligar(ps[1], false)
	certo.append(await _ir(ps[2], ps[0]))
	certo.append(await _ir(ps[0], ps[3]))             # pra dentro da caverna
	certo.append(Jogo.mundo.fundo(v.j.corpo.position + Vector3.UP) > 2.0 and v.p._clima.embaixo > 0.1)
	certo.append(await _ir(ps[3], ps[0]))
	Jogo.construcao.quebrar(ps[2].celula)
	certo.append(Jogo.portais.lista.size() == 3 and Jogo.portais.destino(ps[0]) == ps[3])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	v.fechar()
	return v.diz(certo)
