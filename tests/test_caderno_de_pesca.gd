extends RefCounted
# Os peixes no Diário (tarefa X3): em sombra até o primeiro, a chance escrita é a do sorteio, e vai no save.

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)

func test_cada_agua_tem_cartao_e_o_peixe_sai_da_sombra() -> bool:
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()
	var c := CadernoDePesca.new()
	c.atualizar()
	var antes := _textos(c)
	var certo := [antes.count("???") == Peixes.PEIXES.size(), not antes.has("Sardinha"), antes.any(func(t: String) -> bool: return t.contains("0 de %d" % Peixes.PEIXES.size()))]
	for onde: String in Peixes.LUGARES:
		certo.append(antes.has(Peixes.LUGARES[onde]["nome"]) and antes.has(Raros.por_cento(Peixes.LUGARES[onde]["chance"])))
	Jogo.progressao.marcar("pescou:peixe_sardinha")
	Jogo.progressao.marcar("pescou:peixe_lua")
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Jogo.progressao.salvar()))
	Jogo.progressao.free()
	Jogo.progressao = Progressao.new()
	Jogo.progressao.carregar(guardado)
	c.atualizar()
	var depois := _textos(c)
	certo.append(depois.has("Sardinha") and depois.has("Peixe-lua") and depois.count("???") == Peixes.PEIXES.size() - 2)
	c.free()
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.concluidos = []
	return _certo(certo, depois)
