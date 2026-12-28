extends RefCounted
# Aviso, som de pegar, página e tela vão pra quem fez, e não pra quem hospeda. Som e lasca de longe ninguém ouve, e o que a pessoa mesma bateu não volta em dobro.

const Dois := preload("res://tests/dois_jogos.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")

func test_cada_um_ouve_o_que_e_seu() -> bool:
	var t := Coisas.new()
	var p: Principal = t._abrir()
	var j := Jogo.jogador
	j.set_physics_process(false)
	var b := Vector3i(150, Jogo.mundo.altura(150, 128), 128)
	t._terreiro(b)
	Jogo.construcao.colocar(&"oficina", b + Vector3i(0, 0, -3), 0)
	var gravetos: Array = t._perto("graveto", 2)
	var pagina: ObjetoMundo = null
	for i: int in Jogo.objetos._originais:
		if pagina == null and String(Jogo.objetos._originais[i]["tipo"]).begins_with("pagina_"):
			Jogo.objetos.terminar()
			pagina = Jogo.objetos.em(Jogo.objetos._originais[i]["pos"])
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == "tabua")[0]
	Jogo.receitas["tabua"] = true
	var certo := [gravetos.size() == 2 and pagina != null]
	var dois := Dois.new()
	certo.append(dois.hospedar())
	dois.abrir("visita_e_escuta", {"nome": "Ana", "arvore": t._texto(t._perto("arvore", 1)[0].celula), "graveto": t._texto(gravetos[0].celula), "outro": t._texto(gravetos[1].celula), "pagina": t._texto(pagina.celula) if pagina != null else "0,0,0",
		"mesa": t._texto(b + Vector3i(0, 0, -3)), "receita": receita["id"]})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("conta: ", certo)
		dois.fechar()
		t._fechar(p)
		return false
	var avisos := []
	var paginas := []
	var telas := []
	var ouve := func(texto: String) -> void: avisos.append(texto)
	var le := func(n: int) -> void: paginas.append(n)
	var abre := func(_q: Variant) -> void: telas.append(1)
	Eventos.aviso.connect(ouve)
	Eventos.pagina_lida.connect(le)
	Eventos.estacao_aberta.connect(abre)
	var a: Amigo = Junto.corpos.amigos.values()[0]
	var m := a.inventario
	m.slots[2] = {"id": &"machado2", "n": 1}
	for id: String in receita["custo"]:
		m.adicionar(StringName(id), int(receita["custo"][id]))
	m.adicionar(&"pedra", 1)
	var numero := int(pagina.tipo.trim_prefix("pagina_"))
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	# bate perto dela
	Jogo.mundo.definir_bloco(b + Vector3i(1, 0, 0), Mundo.Bloco.PEDRA)
	j.inventario.slots[0] = {"id": &"picareta2", "n": 1}
	j.selecionar(0)
	j._pular_pra(Vector3(b) + Vector3(0.5, 0, 0.5))
	j.acoes.golpear({"bloco": b + Vector3i(1, 0, 0), "normal": Vector3i.UP, "objeto": null}, j)
	await dois.passar(0.6)
	m.adicionar(&"carvao_pedra", 1)
	await dois.passar(0.6)
	# e longe
	var la := Vector3i(60, Jogo.mundo.altura(60, 128), 128)
	Jogo.mundo.definir_bloco(la, Mundo.Bloco.PEDRA)
	j._pular_pra(Vector3(la) + Vector3(2.5, 0, 0.5))
	j.acoes.golpear({"bloco": la, "normal": Vector3i.UP, "objeto": null}, j)
	await dois.passar(0.6)
	for i: int in m.guardam():
		m.slots[i] = {"id": &"tabua", "n": 99}
	var dele: Dictionary = await dois.contou()
	Eventos.aviso.disconnect(ouve)
	Eventos.pagina_lida.disconnect(le)
	Eventos.estacao_aberta.disconnect(abre)
	certo.append(not dele.get("meu", ["golpe_madeira"]).has("golpe_madeira") and not dele.get("meu", ["lasca"]).has("lasca"))
	certo.append(dele.get("peguei", []).has("pegar"))
	certo.append(dele.get("paginas") == [float(numero)] and paginas.is_empty() and Jogo.progressao.feito("pagina:%d" % numero))
	certo.append(dele.get("mesas") == ["workshop"] and telas.is_empty() and dele.get("fabricou") == "" and dele.get("tem_dela", 0.0) >= 1.0)
	certo.append(dele.get("dele_perto", []).has("golpe_pedra") and dele.get("dele_perto", []).has("lasca") and dele.get("dele_longe", ["x"]).is_empty())
	certo.append(dele.get("avisos", []).has("Mochila cheia") and not avisos.has("Mochila cheia"))
	if certo.has(false):
		print("conta: ", certo, " aqui ", avisos, paginas, telas, " receita ", receita["id"], " ", dele)
	dois.fechar()
	t._fechar(p)
	return not certo.has(false)
