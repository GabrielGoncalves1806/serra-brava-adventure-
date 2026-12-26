extends RefCounted

func _montar() -> Objetos:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(12345))
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	var o := Objetos.new()
	o.montar(m, 12345)
	return o

func _limpar(o: Objetos) -> void:
	o.free()
	Jogo.drops.free()
	Jogo.mundo.free()

func _primeiro(o: Objetos, tipo: String) -> ObjetoMundo:
	for x: ObjetoMundo in o._vivos.values():
		if x.tipo == tipo:
			return x
	return null

func test_tem_de_tudo_e_no_chao() -> bool:
	var o := _montar()
	var certo := true
	for tipo in ["arvore", "pedra", "arbusto", "graveto", "pedrinha", "cipo"]:
		var x := _primeiro(o, tipo)
		if x == null or not Jogo.mundo.solido(x.celula + Vector3i.DOWN) or Jogo.mundo.solido(x.celula):
			print("Problema com ", tipo)
			certo = false
	_limpar(o)
	return certo

func test_arvore_cai_solta_madeira_e_renasce_em_3_dias() -> bool:
	var o := _montar()
	var arvore := _primeiro(o, "arvore")
	var onde := arvore.celula
	var golpes := 0
	while o.em(onde) != null and golpes < 50:
		arvore.golpear(&"machado1")
		golpes += 1
	var certo := golpes == 12 and not Jogo.mundo.barra(onde)
	var caiu := Jogo.drops.lista().map(func(d: Drop) -> StringName: return d.id)
	certo = certo and caiu.filter(func(id: StringName) -> bool: return id != &"muda_arvore") == [&"madeira", &"cipo"]
	o.renascer()
	certo = certo and o.em(onde) == null
	Jogo.tempo += 3 * 240
	o.renascer()
	certo = certo and o.em(onde) != null and Jogo.mundo.barra(onde)
	_limpar(o)
	return certo

func test_pedra_exige_picareta() -> bool:
	var o := _montar()
	var pedra := _primeiro(o, "pedra")
	var certo := pedra.golpear(&"machado4") != "" and pedra.vida == 24 and pedra.golpear(&"picareta1") == "" and pedra.vida == 22  # uma de 12
	_limpar(o)
	return certo

func test_pegar_e_colher() -> bool:
	var o := _montar()
	var graveto := _primeiro(o, "graveto")
	var onde := graveto.celula
	graveto.interagir(null)
	var certo: bool = Jogo.inventario.contar(&"graveto") == 1 and o.em(onde) == null
	var arbusto := _primeiro(o, "arbusto")
	arbusto.interagir(null)
	certo = certo and arbusto.texto_acao() == "" and Jogo.drops.lista()[0].id == &"fruta"
	Jogo.tempo += 80
	certo = certo and arbusto.texto_acao() != ""
	_limpar(o)
	return certo

func test_removido_continua_removido_depois_de_carregar() -> bool:
	var o := _montar()
	var graveto := _primeiro(o, "graveto")
	var onde := graveto.celula
	var total := o._vivos.size()
	graveto.interagir(null)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(o.salvar()))
	var o2 := Objetos.new()
	o2.montar(Jogo.mundo, 12345)
	o2.carregar(salvo)
	var certo := o2.em(onde) == null and o2._vivos.size() == total - 1
	o2.free()
	_limpar(o)
	return certo
