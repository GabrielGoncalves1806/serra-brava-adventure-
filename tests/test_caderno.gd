extends RefCounted
# O caderno de bichos no Diário (tarefa J5): o que ele esconde, o que mostra, e o aviso de que tem coisa nova lá.

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print(nome, ": ", veio)
	return valor

func _montar() -> void:
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()

func _limpar() -> void:
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.concluidos = []

func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)

func test_so_mostra_depois_de_vencer_o_primeiro() -> bool:
	_montar()
	var c := CadernoDeBichos.new()
	c.atualizar()
	var antes := _textos(c)
	Jogo.progressao.marcar("matou:goblin")
	c.atualizar()
	var depois := _textos(c)
	var certo := _certo("antes", antes.count("???") == CadernoDeBichos.especies().size() and not "8%" in antes, antes)
	certo = _certo("depois", "Goblin" in depois and depois.count("???") == antes.count("???") - 1, depois) and certo
	for id: String in Raros.de("goblin"):  # a porcentagem escrita é a do sorteio
		certo = _certo(id, Dados.nome(StringName(id)) in depois and Raros.por_cento(Raros.de("goblin")[id]) in depois, depois) and certo
	certo = _certo("conta", depois.any(func(t: String) -> bool: return t.begins_with("Bichos vencidos: 1 de ")), depois) and certo
	c.free()
	_limpar()
	return certo

func test_o_raro_sai_da_sombra_quando_cai() -> bool:
	_montar()
	Jogo.progressao.marcar("matou:lobo")
	var antes := CadernoDeBichos.achou("lobo", "casaco")
	Jogo.progressao.marcar("raro:lobo:casaco")
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Jogo.progressao.salvar()))
	_limpar()
	_montar()
	Jogo.progressao.carregar(guardado)
	var certo := not antes and CadernoDeBichos.achou("lobo", "casaco") and CadernoDeBichos.venceu("lobo")
	_limpar()
	return certo

func test_avisa_uma_vez_que_tem_bicho_novo() -> bool:
	_montar()
	var avisos := []
	var ouve := func(texto: String) -> void: avisos.append(texto)
	Eventos.aviso.connect(ouve)
	for i in 2:
		Raros.apresentar("sapo")
		Jogo.progressao.marcar("matou:sapo")
	Raros.apresentar("dragao")  # chefe não tem raro: não vai pro caderno
	Eventos.aviso.disconnect(ouve)
	_limpar()
	return _certo("avisos", avisos == ["Novo no Diário: Sapo"], avisos)

func test_todo_bicho_do_caderno_tem_desenho() -> bool:
	var certo := true
	for e: String in CadernoDeBichos.especies():
		certo = _certo(e, Dados.icone(StringName("ui_" + e)) != null) and certo
	return certo
