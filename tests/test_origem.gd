extends RefCounted
# De onde vem cada coisa que se ganha lutando (tarefa A25): a pista antes de vencer, o nome e a chance depois.

var p: Principal
var j: Jogador
var _tela: Vector2i

func _abrir(toque := false) -> void:
	_tela = Engine.get_main_loop().root.size
	if toque:
		Engine.get_main_loop().root.size = Vector2i(1600, 720)
		Toque.usando = true
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	Jogo.receitas = Descobertas.todas()
	await _quadros(2)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

# Fora do jogo aberto: só o que a pessoa já venceu.
func _venceu(quem: Array) -> void:
	Jogo.concluidos = []
	Jogo.progressao = Progressao.new()
	for e: String in quem:
		Jogo.progressao.marcar("matou:" + e)

func _limpar() -> void:
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.concluidos = []

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print("   ", nome, ": ", veio)
	return valor

func _vem(id: String, de: String) -> bool:
	return Origem.de(StringName(id)).any(func(o: Dictionary) -> bool: return o["quem"] == de)

func _textos(no: Node) -> String:
	return "\n".join(no.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.visible).map(func(l: Label) -> String: return l.text))

func _dungeons() -> Array:
	return Dados.masmorras().filter(func(m: String) -> bool: return not Dados.masmorra(m).get("fora_do_jogo", false))

func test_tudo_que_se_ganha_lutando_diz_de_onde_vem() -> bool:
	var faltam := []
	for e: String in Animal.ESPECIES:
		var info := Animal.linha(e)
		var tem := ["carne", "pele"].filter(func(id: String) -> bool: return info[id] > 0)
		tem += info.get("solta", {}).keys() + info.get("sorteia", []) + info.get("raros", {}).keys()
		if info.has("so_dele"):
			tem.append(info["so_dele"])
		if e == "golem":
			tem += Golem.MINERIOS.values()
		for id: String in tem:
			if not _vem(id, e):
				faltam.append([id, e])
	for m: String in _dungeons():
		var d := Dados.masmorra(m)
		var tem: Array = d["chefe"].get("solta", {}).keys() + d["altar"]["raro"].keys()
		for raridade: String in ["raro", "unico"]:
			tem += Dados.saque(m)[raridade].map(func(l: Array) -> String: return l[0])
		for id: String in tem:
			if not _vem(id, "chefe_" + m):
				faltam.append([id, m])
	for id: StringName in [&"madeira", &"assada", &"trofeu_lobo", &"canteiro"]:  # estes não
		if not Origem.de(id).is_empty():
			faltam.append([id, "não vem de ninguém"])
	return _certo("sem origem", faltam.is_empty(), faltam)

func test_a_pista_e_curta_e_nao_entrega_o_nome() -> bool:
	var certo := true
	var nomes := []
	for e: String in Animal.ESPECIES:
		nomes += Array((e + "_" + String(Animal.linha(e).get("chefe", ""))).to_lower().replace("_", " ").split(" "))
	for m: String in _dungeons():
		nomes += Array(String(Dados.masmorra(m)["nome"]).to_lower().split(" "))
	nomes = nomes.filter(func(n: String) -> bool: return n.length() > 3 and n != "serra")  # a serra é o lugar, e o jogo já chama ela assim
	var ja := {}
	for id: String in Dados.itens:
		for o in Origem.de(StringName(id)):
			var pista := Origem.pista(o)
			certo = _certo("%s de %s" % [id, o["quem"]], pista.begins_with("De ") or pista.begins_with("Do ") or pista.begins_with("Da "), pista) and certo
			certo = _certo("comprida", pista.length() in range(25, 91), pista) and certo
			for n: String in nomes:
				certo = _certo("entrega " + n, not n in Array(pista.to_lower().replace(",", "").replace(":", "").split(" ")), pista) and certo
			var dono: String = o["quem"] + ("_bau" if o["bau"] else "")
			certo = _certo("repetida", ja.get(pista, dono) == dono, [pista, dono, ja.get(pista)]) and certo
			ja[pista] = dono
	return certo

func test_antes_a_pista_e_depois_o_nome_com_a_chance() -> bool:
	_venceu([])
	var antes := Origem.linhas(&"coracao_golem")
	var certo := _certo("antes", antes.size() == 1 and antes[0]["quanto"] == "" and not "Golem" in antes[0]["texto"], antes)
	_limpar()
	_venceu(["golem"])
	var depois := Origem.linhas(&"coracao_golem")
	certo = _certo("depois", depois[0] == {"texto": "Golem", "quanto": "sempre"}, depois) and certo
	certo = _certo("a pista do outro", depois.size() == 2 and depois[1]["quanto"] == "" and depois[1]["texto"] == Dados.masmorra("gelada")["pista"], depois) and certo
	_limpar()
	_venceu(["lobo"])
	certo = _certo("a do Diário", Origem.linhas(&"casaco") == [{"texto": "Lobo", "quanto": Raros.por_cento(Raros.de("lobo")["casaco"])}], Origem.linhas(&"casaco")) and certo
	certo = _certo("duas peles", Origem.linhas(&"pele")[0] == {"texto": "Lobo", "quanto": "sempre 2"}, Origem.linhas(&"pele")) and certo
	_limpar()
	_venceu(["goblin", "slime_rei", "cavaleiro", "chefe_mina"])
	certo = _certo("sorteio", Origem.linhas(&"carvao_pedra")[0] == {"texto": "Goblin", "quanto": "40%"}, Origem.linhas(&"carvao_pedra")) and certo
	certo = _certo("trampolim", Origem.linhas(&"trampolim") == [{"texto": "Slime rei", "quanto": "na 1ª vez, depois 35%"}], Origem.linhas(&"trampolim")) and certo
	certo = _certo("escudo", Origem.linhas(&"escudo_do_cavaleiro") == [{"texto": "Cavaleiro esquecido", "quanto": "na 1ª vez"}], Origem.linhas(&"escudo_do_cavaleiro")) and certo
	certo = _certo("baú", Origem.linhas(&"malho_da_mina") == [{"texto": "Rei da mina", "quanto": "no baú dele"}], Origem.linhas(&"malho_da_mina")) and certo
	certo = _certo("altar", Origem.linhas(&"lanterna_do_rei") == [{"texto": "Rei da mina", "quanto": "na revanche, 20%"}], Origem.linhas(&"lanterna_do_rei")) and certo
	certo = _certo("do chefe", Origem.linhas(&"cristal_mina")[0] == {"texto": "Rei da mina", "quanto": "sempre 3"}, Origem.linhas(&"cristal_mina")) and certo
	_limpar()
	return certo

func test_mais_de_um_e_lista_curta_com_o_que_mais_rende_em_cima() -> bool:
	_venceu(["coelho", "ogro", "lobo", "cervo", "javali", "raposa", "cabra"])
	var todos := Origem.linhas(&"pele")
	var certo := _certo("três", todos.size() == 3 and todos[0] == {"texto": "Ogro", "quanto": "sempre 3"} and todos[1]["quanto"] == "sempre 2", todos)
	_limpar()
	_venceu([])
	var nada := Origem.linhas(&"pele")
	certo = _certo("a pista é a de quem se acha primeiro", nada.size() == 1 and nada[0]["texto"] == Animal.linha("coelho")["pista"], nada) and certo
	_limpar()
	return certo

func test_so_de_briga_e_o_que_nao_se_acha_nem_se_faz() -> bool:
	var certo := true
	for id: StringName in [&"pele", &"carne", &"coracao_golem", &"couro_ogro", &"teia", &"gosma", &"adubo", &"cristal_mina", &"seda_da_rainha", &"escama_dragao"]:
		certo = _certo(id, Origem.so_de_briga(id)) and certo
	for id: StringName in [&"pedra", &"cobre", &"cipo", &"graveto", &"lingote_ferro", &"lingote_cobre", &"bronze", &"tocha", &"cristal", &"remedio", &"muda_mata", &"semente_milho", &"madeira"]:
		certo = _certo(id, not Origem.so_de_briga(id)) and certo
	return certo

func test_a_ficha_mostra_e_troca_quando_vence() -> bool:
	await _abrir()
	p.mochila.abrir()
	var f := p.mochila.ficha
	f.mostrar(&"coracao_golem")
	var antes := _textos(f)
	Jogo.progressao.marcar("matou:golem")
	f.mostrar(&"coracao_golem")
	var depois := _textos(f)
	var certo := _certo("antes", "De onde vem" in antes and Animal.linha("golem")["pista"] in antes and not "\nGolem" in antes, antes)
	certo = _certo("depois", "\nGolem\nsempre" in depois and not Animal.linha("golem")["pista"] in depois, depois) and certo
	f.mostrar(&"cobre")
	certo = _certo("cobre também se cava", "Também vem" in _textos(f), _textos(f)) and certo
	f.mostrar(&"madeira")
	certo = _certo("madeira", not "vem" in _textos(f), _textos(f)) and certo
	_fechar()
	return certo

# O cartão é o que se vê sem apontar pra nada: vale pro dedo e pro controle.
func test_a_receita_diz_onde_se_acha_o_que_falta() -> bool:
	var certo := true
	for toque: bool in [false, true]:
		await _abrir(toque)
		j.inventario.slots.fill(null)
		p.mochila.abrir()
		p.mochila.abas.current_tab = 1
		await _quadros(2)
		var cartao := func(id: String) -> CartaoReceita: return p.mochila.cartoes[p.mochila.cartoes.find_custom(func(c: CartaoReceita) -> bool: return c.receita["id"] == id)]
		var c: CartaoReceita = cartao.call("coracao_de_pedra")
		var pista: String = Animal.linha("golem")["pista"]
		certo = _certo("pista", c.origem.is_visible_in_tree() and pista.substr(1) in c.origem.text and not "Lingote" in c.origem.text, c.origem.text) and certo
		certo = _certo("cabe", c.origem.get_line_count() == c.origem.get_visible_line_count() and p.mochila.rolagem.size.x >= c.size.x, [c.size, p.mochila.rolagem.size]) and certo
		certo = _certo("cerca não", not cartao.call("cerca").origem.visible) and certo
		Jogo.progressao.marcar("matou:golem")
		p.mochila._atualizar()
		certo = _certo("nome", "Golem (sempre)" in c.origem.text, c.origem.text) and certo
		j.inventario.adicionar(&"coracao_golem", 2)
		j.inventario.adicionar(&"pele", 2)
		p.mochila._atualizar()
		certo = _certo("não falta mais", not c.origem.visible, c.origem.text) and certo
		_fechar()
	return certo

func test_a_quest_tambem_diz() -> bool:
	await _abrir()
	Jogo.concluidos.append_array(["ferramentas", "fogo", "pedra", "mesa"])
	j.inventario.slots.fill(null)
	var ficha := FichaDoNo.new()
	p.add_child(ficha)
	ficha.abrir("cama")
	var falta := _textos(ficha)
	j.inventario.adicionar(&"pele", 3)
	ficha.abrir("cama")
	var tem := _textos(ficha)
	_fechar()
	return _certo("falta", Animal.linha("coelho")["pista"] in falta, falta) and _certo("tem", not Animal.linha("coelho")["pista"] in tem, tem)

# Tudo vencido, e nada vencido: a ficha de cada item cabe na tela do celular, do lado dele.
func test_cabe_na_ficha_do_celular() -> bool:
	await _abrir(true)
	var certo := true
	p.mochila.abrir()
	var tela := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
	var f := p.mochila.ficha
	for vencido: bool in [false, true]:
		if vencido:
			for e: String in Animal.ESPECIES:
				Jogo.progressao.marcar("matou:" + e)
			for m: String in _dungeons():
				Jogo.progressao.marcar("matou:chefe_" + m)
		for id: String in Dados.itens:
			if Origem.de(StringName(id)).is_empty():
				continue
			j.inventario.slots[9] = {"id": StringName(id), "n": 1}
			p.mochila._atualizar()
			p.mochila.escolha.marcar(p.mochila.slots[9])
			await _quadros(2)
			var inteira := f.visible and tela.encloses(f.get_global_rect())
			for l: Label in f.find_children("*", "Label", true, false):
				inteira = inteira and f.get_global_rect().grow(1).encloses(l.get_global_rect()) and (l.get_line_count() == l.get_visible_line_count() or l.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS)
			certo = _certo("%s, vencido %s" % [id, vencido], inteira, [f.get_global_rect(), _textos(f)]) and certo
	_fechar()
	return certo
