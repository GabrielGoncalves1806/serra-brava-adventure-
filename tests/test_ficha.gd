extends RefCounted
# A ficha do item (tarefa L90): todo número que ela mostra é o que acontece no jogo, e ela aparece inteira em cada tela.

const P := Vector3i(128, 51, 125)
const DT := 1.0 / 60.0
const BLOCO_DE := {"pedra": Mundo.Bloco.PEDRA, "carvao": Mundo.Bloco.CARVAO, "cobre": Mundo.Bloco.COBRE, "estanho": Mundo.Bloco.ESTANHO, "ferro": Mundo.Bloco.FERRO}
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
	await _quadros(2)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	Jogo.receitas = Descobertas.todas()
	for x in range(-3, 4):
		for z in range(-6, 4):
			for y in range(-1, 5):
				Jogo.mundo.definir_bloco(Vector3i(128 + x, 50 + y, 128 + z), Mundo.Bloco.TIJOLO if y < 0 else Mundo.Bloco.AR)
	j._pular_pra(Vector3(128.5, 50, 127.5))
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Input.action_release("quebrar")
	Jogo.pausar(false)
	Engine.get_main_loop().root.size = _tela

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _na_mao(id: StringName) -> void:
	j.inventario.slots[0] = {"id": id, "n": 1}
	j.selecionar(0)

func _valor(id: StringName, nome: String) -> float:
	for n in Ficha.numeros(id):
		if n["nome"] == nome:
			return n["valor"]
	return -1.0

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print(lista)
	return not lista.has(false)

func test_os_golpes_da_ficha_sao_os_que_ele_da() -> bool:
	await _abrir()
	var certo := true
	for t in range(1, 5):
		var pic := StringName("picareta%d" % t)
		_na_mao(pic)
		for dureza: String in BLOCO_DE:
			Jogo.mundo.definir_bloco(P, BLOCO_DE[dureza])
			var n := 0.0
			while Jogo.mundo.solido(P):
				n += 1.0
				if j.acoes.golpear({"bloco": P, "normal": Vector3i.BACK, "objeto": null}, j) != "":
					n = INF
					break
			var diz := _valor(pic, Dados.nome(Ficha.DUREZAS["pick"][dureza]))
			if diz != n:
				print(pic, " em ", dureza, ": a ficha diz ", diz, " e levou ", n)
				certo = false
		Jogo.mundo.definir_bloco(P, Mundo.Bloco.AR)
		for par: Array in [["machado%d" % t, "arvore", "Árvore"], ["picareta%d" % t, "cristal_luz", Dados.nome(&"cristal")]]:
			_na_mao(StringName(par[0]))
			var o := ObjetoMundo.new()
			o.configurar(par[1], P)
			o.fincar(Jogo.mundo)
			var n := 0.0
			while o.vida > 0:
				n += 1.0
				if o.golpear(j.mao(), j) != "":
					n = INF
					break
			if n == INF:
				o.arrancar()
			if _valor(j.mao(), par[2]) != n:
				print(par, ": a ficha diz ", _valor(j.mao(), par[2]), " e levou ", n)
				certo = false
	_fechar()
	return certo

func test_dano_alcance_e_ritmo_sao_os_da_luta() -> bool:
	await _abrir()
	var certo := true
	for arma: StringName in [&"espada_cobre", &"espada_bronze", &"espada_ferro", &"lanca"]:
		_na_mao(arma)
		var a := Jogo.fauna.criar("ogro", Vector3(128.5, 50, 125.5))
		var antes := a.vida
		j.acoes.golpear({"bloco": P, "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, j)
		var tirou := antes - a.vida
		a.corpo.position = j.corpo.position + Vector3.FORWARD * (_valor(arma, "Alcance") + a.corpo.largura / 2.0 - 0.05)
		j.camera_rig._yaw = 0.0
		j.golpe.item = arma
		j.golpe.mirado = a
		var pega := j.golpe.pegos().has(a)
		a.corpo.position += Vector3.FORWARD * 0.1
		var passa := j.golpe.pegos().has(a)
		a.queue_free()
		Jogo.fauna.bichos.erase(a)
		j.golpe.parar()
		j._espera_golpe = 0.0
		var de := j.golpe.numero
		j.alvo = {}
		j.camera_rig._pitch = 1.2
		Input.action_press("quebrar")
		for i in 60 * 12:
			j._physics_process(DT)
		Input.action_release("quebrar")
		var ritmo := (j.golpe.numero - de) / 12.0
		if not is_equal_approx(tirou, _valor(arma, "Dano")) or not pega or passa or absf(ritmo - _valor(arma, "Ritmo")) > 0.12:
			print(arma, ": tirou ", tirou, ", pega ", pega, passa, ", bateu ", ritmo, " por segundo; a ficha diz ", Ficha.numeros(arma))
			certo = false
	_fechar()
	return certo

# O arco e as flechas (tarefa L112): o ritmo é o de quem solta na força toda e puxa de novo na hora; a distância, a de um tiro reto.
func test_o_arco_e_as_flechas_fazem_o_que_dizem() -> bool:
	await _abrir()
	Jogo.flechas.set_physics_process(false)
	Jogo.flechas.quebra = 0.0
	for x in range(120, 137):
		for z in range(90, 130):
			Jogo.mundo.definir_bloco(Vector3i(x, 49, z), Mundo.Bloco.TERRA)
	var certo := []
	for id: StringName in [&"flecha", &"flecha_cobre"]:
		var a := Jogo.fauna.criar("ogro", Vector3(128.5, 50, 118.5))
		var antes := a.vida
		var de := Vector3(128.5, 51.5, 126.5)
		Jogo.flechas.atirar(j, id, de, Flechas.mirar(de, a.caixa().get_center(), 1.0), 1.0)
		for i in 60:
			Jogo.flechas.passo(DT)
		certo.append(is_equal_approx(antes - a.vida, _valor(id, "Dano")))
		Jogo.fauna.sumir(a)
	for caso: Array in [[1.0, "Voa reto"], [0.5, "Meio puxado"]]:
		var f := Jogo.flechas.atirar(j, &"flecha", Vector3(128.5, 51.5, 126.5), Vector3.FORWARD, caso[0])
		for i in 200:
			if Jogo.flechas.voando().is_empty():
				break
			Jogo.flechas.passo(DT)
		certo.append(absf(126.5 - f.position.z - _valor(&"arco", caso[1])) < 1.0)
	_na_mao(&"arco")
	j.inventario.adicionar(&"flecha", 40)
	var tiros := j.arco.numero
	for i in 60 * 12:
		if j.arco.puxada >= 1.0:
			Input.action_release("quebrar")
		else:
			Input.action_press("quebrar")
		j._physics_process(DT)
	Input.action_release("quebrar")
	certo.append(absf((j.arco.numero - tiros) / 12.0 - _valor(&"arco", "Ritmo")) < 0.12)
	certo.append(_valor(&"flecha", "Volta") == 9.0 and Flechas.QUEBRA == 0.1)
	j.inventario.adicionar(&"flecha_cobre", 5)
	certo.append(Ficha.em_uso(&"flecha", j) == &"flecha_cobre" and Ficha.tipo(&"arco") == "arco" and Ficha.nivel(&"arco") == 0)
	_fechar()
	return _certo(certo)

func test_o_escudo_e_o_casaco_seguram_o_que_dizem() -> bool:
	await _abrir()
	var certo := []
	var bote: Dictionary = Animal.ESPECIES["lobo"]["golpe"]
	for id: StringName in [&"escudo_madeira", &"escudo_ferro"]:
		j.inventario.slots[Inventario.SEGUNDA] = {"id": id, "n": 1}
		j.estamina = j.estamina_max
		j.camera_rig._yaw = 0.0
		var n := -1
		var deu := Escudo.Defesa.SEGUROU
		while deu == Escudo.Defesa.SEGUROU and n < 30:
			n += 1
			j.escudo.erguido = true
			j.escudo._ha = 1.0
			deu = j.escudo.receber(bote, j.corpo.position + Vector3.FORWARD)
			if n == 0:
				certo.append(is_equal_approx(100.0 * (1.0 - j.escudo.passou / bote["dano"]), _valor(id, "Segura")))
		certo.append(float(n) == _valor(id, "Aguenta"))
	var s := Status.new()
	s.calor = 80.0
	s.sentir(1.0, true, false, false, true)
	certo.append(s.calor >= 80.0 and Ficha.numeros(&"casaco")[0]["texto"] == "segura todo")
	_fechar()
	return _certo(certo)

func test_compara_com_o_que_ele_usa() -> bool:
	await _abrir()
	var certo := []
	certo.append(Ficha.em_uso(&"picareta3", j) == &"")
	j.inventario.slots[4] = {"id": &"picareta2", "n": 1}
	j.inventario.slots[5] = {"id": &"espada_cobre", "n": 1}
	j.inventario.slots[8] = {"id": &"espada_ferro", "n": 1}
	certo.append(Ficha.em_uso(&"picareta3", j) == &"picareta2")
	certo.append(Ficha.em_uso(&"espada_bronze", j) == &"espada_ferro")
	j.selecionar(5)
	certo.append(Ficha.em_uso(&"espada_bronze", j) == &"espada_cobre")  # a da mão manda
	certo.append(Ficha.em_uso(&"espada_cobre", j) == &"" and Ficha.em_uso(&"madeira", j) == &"")
	var melhor := Ficha.numeros(&"picareta3").map(func(n: Dictionary) -> int: return Ficha.compara(n, &"picareta2"))
	var pior := Ficha.numeros(&"picareta2").map(func(n: Dictionary) -> int: return Ficha.compara(n, &"picareta3"))
	certo.append(not melhor.has(0) and not melhor.has(-1))  # menos golpes, e o ferro que antes não dava
	certo.append(not pior.has(0) and not pior.has(1))
	certo.append(Ficha.numeros(&"espada_bronze").map(func(n: Dictionary) -> int: return Ficha.compara(n, &"espada_cobre")) == [1, 0, 0])
	_fechar()
	return _certo(certo)

# Texto cortado: letra que não coube, ou ficha que passou da beirada.
func _inteira(f: Control, onde: String) -> bool:
	var tela := Rect2(Vector2.ZERO, Engine.get_main_loop().root.get_visible_rect().size)
	var certo := tela.encloses(f.get_global_rect())
	for l: Label in f.find_children("*", "Label", true, false):
		certo = certo and f.get_global_rect().grow(1).encloses(l.get_global_rect()) and (l.get_line_count() == l.get_visible_line_count() or l.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS)
	if not certo:
		print(onde, ": não coube, ", f.get_global_rect())
	return certo

func test_no_dedo_aparece_com_o_item_marcado_e_cabe() -> bool:
	await _abrir(true)
	var certo := true
	p.mochila.abrir()
	await _quadros(2)
	certo = not p.mochila.ficha.visible
	j.inventario.slots[1] = {"id": &"espada_cobre", "n": 1}
	for id: String in Dados.itens:
		j.inventario.slots[0] = {"id": StringName(id), "n": 1}
		p.mochila._atualizar()
		p.mochila.escolha.marcar(p.mochila.slots[0])
		await _quadros(2)
		var f := p.mochila.ficha
		if not f.visible or f.item != StringName(id) or not _inteira(f, id):
			print(id, ": a ficha não apareceu direito, ", f.visible, " ", f.item)
			certo = false
		var frase := Ficha.curta(StringName(id))
		var ditas := f.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == frase and l.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS)
		if frase == "" or frase.length() > 48 or ditas.is_empty():
			print(id, ": sem a frase inteira de pra que serve: ", frase)
			certo = false
		if not Origem.so_de_briga(StringName(id)):  # o que se acha por aí não conta de que bicho também vem: sozinho, fica esquisito
			for l: Dictionary in Origem.linhas(StringName(id)):
				if f.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return x.text.begins_with(l["texto"])):
					print(id, ": diz de quem também vem")
					certo = false
		if f.get_global_rect().intersects(p.mochila.slots[0].get_global_rect()) or f.get_global_rect().intersects(p.mochila._retrato.get_global_rect()):
			print(id, ": a ficha tapa o item ou o boneco")
			certo = false
		p.mochila.escolha.limpar()
	await _quadros(2)
	certo = certo and not p.mochila.ficha.visible  # desmarcou: some
	_fechar()
	return certo

# Ele gosta de descobrir: a frase dá a pista, e nunca o nome do que talvez ainda não achou.
func test_a_frase_nao_entrega_segredo() -> bool:
	var certo := true
	for id: String in Dados.itens:
		var frase := Ficha.curta(StringName(id)).to_lower()
		for segredo: String in ["dragão", "rainha", "rei da mina", "sineta", "trompa", "isca", "ogro", "golem", "mímico", "goblin", "portal", "outono", "cânion", "ravina"]:
			if frase.contains(segredo) and not Dados.nome(StringName(id)).to_lower().contains(segredo):
				print(id, ": entrega ", segredo, ": ", frase)
				certo = false
	return certo

func test_no_mouse_segue_o_slot_apontado_e_some_com_item_preso() -> bool:
	await _abrir()
	var certo := []
	var f := p.mochila.ficha
	p.mochila.abrir()
	await _quadros(2)
	j.inventario.slots[7] = {"id": &"picareta4", "n": 1}
	p.mochila._atualizar()
	certo.append(p.mochila.escolha == null and p.tela_maquina.escolha == null)  # marcar é só do dedo
	certo.append(p.mochila.slots[7].item == &"picareta4" and p.mochila.slots[7].tooltip_text == "")
	for id: String in Dados.itens:
		f.mostrar(StringName(id))
		await _quadros(1)
		f.mostrar(StringName(id))
		f.reset_size()
		f.position = Vector2(20, 20)
		certo.append(_inteira(f, id))
	p.mochila.slots[7].clicado.emit(false, false)
	await _quadros(2)
	certo.append(not f.visible)
	_fechar()
	return _certo(certo)

func test_a_oficina_e_o_bau_no_dedo_mostram_os_numeros() -> bool:
	await _abrir(true)
	var certo := []
	j.inventario.slots[0] = {"id": &"picareta2", "n": 1}
	j.inventario.adicionar(&"lingote_cobre", 9)
	j.inventario.adicionar(&"madeira", 9)
	p.mochila.abrir()
	p.mochila.abas.current_tab = 1
	await _quadros(2)
	var cartao := func(id: String) -> CartaoReceita: return p.mochila.cartoes[p.mochila.cartoes.find_custom(func(c: CartaoReceita) -> bool: return c.receita["id"] == id)]
	certo.append(cartao.call("picareta4")._perto_de == &"picareta2" and cartao.call("picareta4")._numeros.visible and not cartao.call("tocha")._numeros.visible)
	cartao.call("picareta3").botao.pressed.emit()
	certo.append(cartao.call("picareta4")._perto_de == &"picareta3")
	p.mochila.fechar()
	Jogo.construcao.colocar(&"bau", Vector3i(130, 50, 127), 0)
	var bau := Jogo.construcao.em(Vector3i(130, 50, 127))
	Jogo.fabrica.peca(bau).inserir(&"espada_ferro", 1)
	Eventos.peca_aberta.emit(bau)
	await _quadros(2)
	var f := p.tela_maquina.ficha
	certo.append(not f.visible)
	p.tela_maquina.escolha.marcar(p.tela_maquina.dentro[0])
	await _quadros(2)
	certo.append(f.visible and f.item == &"espada_ferro" and _inteira(f, "baú"))
	p.tela_maquina.escolha.limpar()
	await _quadros(2)
	certo.append(not f.visible)
	_fechar()
	return _certo(certo)

# Até onde vai a luz de cada um, na mão e na cintura (tarefa L102).
func test_a_luz_vai_ate_onde_a_ficha_diz() -> bool:
	await _abrir()
	var certo := []
	for id: StringName in [&"tocha", &"lampiao"]:
		_na_mao(id)
		await _quadros(2)
		certo.append(j._tocha._luz.omni_range == _valor(id, "Luz na mão"))
	j.inventario.slots[0] = null
	j.inventario.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	Eventos.inventario_mudou.emit()
	await _quadros(2)
	certo.append(j._tocha._luz.omni_range == _valor(&"lampiao", "Na cintura") and _valor(&"tocha", "Na cintura") == -1.0)
	certo.append(Ficha.em_uso(&"tocha", j) == &"lampiao" and Ficha.compara(Ficha.numeros(&"tocha")[0], &"lampiao") == -1)
	p.mochila.abrir()
	p.mochila.ficha.mostrar(&"lampiao")
	await _quadros(2)
	certo.append(_inteira(p.mochila.ficha, "lampião"))
	_fechar()
	return _certo(certo)

# Quanto cada armadura segura, e quantas pancadas se aguenta com ela (tarefa L105): o mesmo que acontece apanhando.
func test_a_armadura_segura_o_que_a_ficha_diz() -> bool:
	await _abrir()
	var certo := []
	var mordida: Dictionary = Animal.ESPECIES["lobo"]["golpe"]
	var porretada: Dictionary = Animal.ESPECIES["ogro"]["golpes"]["porretada"]
	for id: StringName in [&"armadura_couro", &"armadura_ferro", &"armadura_ogro", &"armadura_escama"]:
		j.inventario.slots[Inventario.ARMADURA] = {"id": id, "n": 1}
		for par: Array in [["Do lobo", mordida], ["Do ogro", porretada]]:
			j.status.vida = 100.0
			var n := 0
			while j.status.vida > 0.001 and n < 99:
				j.receber(par[1], j.corpo.position + Vector3.FORWARD)
				n += 1
				if n == 1:
					certo.append(is_equal_approx(100.0 * (1.0 - (100.0 - j.status.vida) / par[1]["dano"]), _valor(id, "Segura")))
			certo.append(float(n) == _valor(id, par[0]))
	# compara com a que ele veste, e não com a melhor da mochila
	j.status.vida = 100.0
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_couro", "n": 1}
	j.inventario.slots[9] = {"id": &"armadura_ogro", "n": 1}
	certo.append(Ficha.em_uso(&"armadura_ferro", j) == &"armadura_couro" and Ficha.em_uso(&"armadura_couro", j) == &"")
	certo.append(Ficha.numeros(&"armadura_ferro").map(func(n: Dictionary) -> int: return Ficha.compara(n, &"armadura_couro")) == [1, 1, 1])
	certo.append(Ficha.nivel(&"armadura_ogro") == 3 and Ficha.nivel(&"armadura_escama") == 4 and Ficha.em_uso(&"espada_ferro", j) == &"")
	_fechar()
	return _certo(certo)

# As peças dizem quanto seguram, quanto dá o conjunto, e só se comparam com a do mesmo lugar (tarefa L156).
func test_a_peca_diz_o_que_segura() -> bool:
	await _abrir()
	var certo := []
	for qual: String in Armadura.CONJUNTOS:
		for id in Armadura.as_tres(qual):
			certo.append_array([is_equal_approx(_valor(id, "Segura"), Dados.item(id)["defende"] * 100.0), is_equal_approx(_valor(id, "As três"), Armadura.do_conjunto(qual) * 100.0), Ficha.numeros(id).size() == 3, Ficha.serve(id) != "", Ficha.curta(id).length() <= 48])
	j.inventario.slots[Inventario.CABECA] = {"id": &"capacete_couro", "n": 1}
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"colete_ogro", "n": 1}
	certo.append(Ficha.em_uso(&"capacete_ferro", j) == &"capacete_couro" and Ficha.em_uso(&"colete_ferro", j) == &"colete_ogro" and Ficha.em_uso(&"calca_ferro", j) == &"" and Ficha.em_uso(&"colete_ogro", j) == &"")
	certo.append(Ficha.compara(Ficha.numeros(&"capacete_ferro")[0], &"capacete_couro") == 1 and Ficha.compara(Ficha.numeros(&"colete_ferro")[0], &"colete_ogro") == -1)
	p.mochila.abrir()
	for id: StringName in [&"colete_ferro", &"calca_escama"]:
		p.mochila.ficha.mostrar(id)
		await _quadros(2)
		certo.append(_inteira(p.mochila.ficha, String(id)))
	_fechar()
	return _certo(certo)
