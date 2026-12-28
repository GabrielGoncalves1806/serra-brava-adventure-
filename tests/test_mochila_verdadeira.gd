extends RefCounted
# A mochila de quem visita é guardada por quem hospeda: ele mexe na hora, e as duas acabam iguais. Nada some nem dobra, nem quando ele cai com item no mouse.

const Dois := preload("res://tests/dois_jogos.gd")

var _cai_ms := Junto.cai_ms
var _cala_ms := Junto.cala_ms

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	Jogo.concluidos = Dados.objetivos_arr.map(func(n: Dictionary) -> String: return n["id"])  # prêmio de quest mudaria a soma
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Junto.sair()
	Junto.cai_ms = _cai_ms
	Junto.cala_ms = _cala_ms
	Jogo.em_rede = false
	Jogo.pausar(false)
	Jogo.semente = 0
	Jogo.tempo = 0.0

# Vestida e cheia, com a de viajante nas costas e coisa dentro dela.
func _encher(m: Inventario) -> void:
	for par: Array in [[0, &"espada_cobre", 1], [1, &"tocha", 7], [2, &"picareta2", 1], [3, &"assada", 5], [8, &"pedra", 99], [9, &"pedra", 40], [10, &"tabua", 99], [11, &"terra", 12], [12, &"lampiao", 1], [13, &"capa_de_morcego", 1],
			[14, &"bloco_tronco", 30], [15, &"ferro", 9], [16, &"pe_de_coelho", 1], [Inventario.CASACO, &"casaco", 1], [Inventario.ARMADURA, &"armadura_couro", 1], [Inventario.BOTA, &"bota_de_mola", 1], [Inventario.COSTAS, Inventario.DAS_COSTAS, 1]]:
		m.slots[par[0]] = {"id": par[1], "n": par[2]}
	for i in Inventario.BOLSO:
		m.slots[i] = {"id": [&"tabua", &"terra", &"ferro", &"pedra", &"bloco_tronco", &"tocha"][i - Inventario.BOLSO[0]], "n": 20 + i}

# A armadura inteira de antes conta como as três peças dela: ao fechar a mochila ela se reparte, dos dois lados.
static func _soma(tem: Array) -> Dictionary:
	var tudo := {}
	for s: Variant in tem:
		if s != null:
			for id in Armadura.repartida(StringName(s[0])):
				tudo[String(id)] = int(tudo.get(String(id), 0)) + int(s[1])
	return tudo

static func _por_json(tem: Array) -> Array:
	return JSON.parse_string(JSON.stringify(tem))

# O amigo entrou e está de pé: o número dele aqui, ou 0.
func _chegou(dois: Dois) -> int:
	if not await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1):
		return 0
	return Junto.corpos.amigos.keys()[0]

func test_mil_mexidas_e_as_duas_iguais() -> bool:
	var p := _abrir()
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_arruma", {"nome": "Ana", "sorte": 11})
	var id: int = await _chegou(dois)
	certo.append(id != 0)
	if id != 0:
		var minha := MochilasNaRede.retratar(Jogo.inventario)
		var m := Junto.mochilas.de(id)
		_encher(m)
		var devia := _soma(MochilasNaRede.retratar(m))
		# e quem hospeda mexe na dele no meio: o que ele pega do chão, o que um golpe gasta
		for vez in 24:
			await dois.passar(0.1)
			var n := vez % 4 + 1
			var coube := n - m.adicionar(&"ferro", n)
			devia["ferro"] += coube
			if vez % 3 == 0 and m.remover(&"terra", 1):
				devia["terra"] -= 1
		certo.append(await dois.ate(func() -> bool: return dois.pronto()))
		# abre lugar e põe o carvão: é o sinal de que quem hospeda já não mexe
		var sai := m.contar(&"tabua")
		m.remover(&"tabua", sai)
		devia["tabua"] -= sai
		if devia["tabua"] == 0:
			devia.erase("tabua")
		certo.append(await dois.ate(func() -> bool: return Jogo.drops.lista().is_empty()))  # o que caiu de mochila cheia ele pega de volta
		certo.append(sai > 0 and m.adicionar(&"carvao_pedra", 1) == 0)
		devia["carvao_pedra"] = 1
		var dele: Dictionary = await dois.contou()
		var aqui := _por_json(MochilasNaRede.retratar(m))
		certo.append_array([dele.get("tem") == aqui, _soma(aqui) == devia, dele.get("pediu", 0.0) > 200.0, MochilasNaRede.retratar(Jogo.inventario) == minha])
		if certo.has(false):
			print("mil: ", certo, " pediu ", dele.get("pediu"), " recusou ", dele.get("recusou"), " ", dele.get("acabou"), "\n aqui ", aqui, "\n la   ", dele.get("tem"), "\n devia ", devia, "\n soma  ", _soma(aqui))
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# Caiu com a pilha no mouse. Ao voltar, com outro número de conexão, é a mesma mochila, e não outra emprestada.
func test_cai_com_item_no_mouse_e_volta() -> bool:
	var p := _abrir()
	var dois := Dois.new()
	Junto.cala_ms = 2000
	Junto.cai_ms = 5000
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_segura", {"nome": "Ana", "numero": "abc123"})
	var id: int = await _chegou(dois)
	certo.append(id != 0)
	if id != 0:
		var m := Junto.mochilas.de(id)
		_encher(m)
		var devia := _soma(MochilasNaRede.retratar(m))
		certo.append(await dois.ate(func() -> bool: return m.preso != null))
		dois.matar()
		certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 1))
		certo.append(m.preso == null and _soma(MochilasNaRede.retratar(m)) == devia)
		Junto.cai_ms = _cai_ms
		dois.abrir("visita_e_mostra", {"nome": "Ana", "numero": "abc123"})
		var outro: int = await _chegou(dois)
		certo.append(outro != 0 and outro != id and Junto.mochilas.de(outro) == m)
		var dele: Dictionary = await dois.contou()
		certo.append(dele.get("tem") == _por_json(MochilasNaRede.retratar(m)) and _soma(MochilasNaRede.retratar(m)) == devia)
	if certo.has(false):
		print("cai: ", certo)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

func test_come_uma_de_cada_vez() -> bool:
	var p := _abrir()
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_come", {"nome": "Ana"})
	var id: int = await _chegou(dois)
	certo.append(id != 0)
	if id != 0:
		var m := Junto.mochilas.de(id)
		m.slots[3] = {"id": &"assada", "n": 5}
		var dele: Dictionary = await dois.contou()
		var enche: float = Status.COMIDA["assada"]["fome"]
		certo.append(dele.get("duas") == ["", ""] and dele.get("na_hora") == 20.0 and dele.get("pediu", 0.0) - dele.get("pediu_antes", 0.0) == 1.0)
		certo.append(is_equal_approx(dele.get("fome", 0.0), 20.0 + enche) and dele.get("resta") == 4.0 and m.contar(&"assada") == 4)
		certo.append(dele.get("fome_recusada") == dele.get("fome") and dele.get("tem") == _por_json(MochilasNaRede.retratar(m)))
		if certo.has(false):
			dele.erase("tem")
			print("come: ", certo, dele, m.contar(&"assada"))
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

func _amigo(p: Principal) -> Amigo:
	var a := Amigo.new()
	a.inventario = Visita.emprestada()
	a.verdadeira = true
	a.montar(Jogo.mundo)
	p.add_child(a)
	a.set_process(false)
	a._pular_pra(Jogo.jogador.corpo.position + Vector3(0, 0, 2))
	Jogo.pessoas.append(a)
	Jogo.em_rede = true
	return a

func _arruma(a: Amigo, como: String, slot := 0, pra := 0) -> String:
	return Junto.pedidos.atender({"tipo": "arrumar", "item": "x", "como": como, "slot": slot, "pra": pra}, a)

# O que não coube cai no pé de quem fechou a tela, seja quem for.
func test_mochila_cheia_ao_fechar() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var a := _amigo(p)
	var certo := []
	for quem: Jogador in [a, j]:
		var m := quem.inventario
		for i in Inventario.TAMANHO:
			m.slots[i] = {"id": &"tabua", "n": 99}
		m.preso = {"id": &"pedra", "n": 7}
	certo.append(_arruma(a, "guardar_o_preso") == "" and a.inventario.preso == {"id": &"pedra", "n": 7} and Jogo.drops.get_child_count() == 0)
	certo.append(_arruma(a, "devolver") == "" and a.inventario.preso == null and Jogo.drops.get_child_count() == 1)
	certo.append(j.interacao.arrumar(&"guardar_o_preso") == "" and j.inventario.preso != null and Jogo.drops.get_child_count() == 1)
	certo.append(j.interacao.arrumar(&"devolver") == "" and j.inventario.preso == null and Jogo.drops.get_child_count() == 2)
	for torto: Array in [["clique", -1, 0], ["clique", 999, 0], ["mover", 0, 999], ["sumir", 0, 0]]:
		certo.append(_arruma(a, torto[0], torto[1], torto[2]) == "Pedido inválido")
	if certo.has(false):
		print("cheia: ", certo)
	_fechar(p)
	return not certo.has(false)

# Quem hospeda está com a mochila aberta e um item no mouse, ou com uma parte marcada no dedo: o amigo mexendo sem parar não cancela nada, nem apaga o recado da tela.
func test_ele_mexe_e_a_minha_tela_nem_sente() -> bool:
	var certo := []
	for dedo: bool in [false, true]:
		Toque.usando = dedo
		var p := _abrir()
		var j := Jogo.jogador
		var a := _amigo(p)
		_encher(a.inventario)
		j.inventario.slots[9] = {"id": &"pedra", "n": 40}
		p.mochila.abrir()
		await Engine.get_main_loop().process_frame
		if dedo:
			p.mochila.escolha.marcar(p.mochila.slots[9], 12)
		else:
			j.interacao.arrumar(&"direito", 9)
		p.mochila._dica.text = "recado"
		var minha := MochilasNaRede.retratar(j.inventario)
		var avisos := [0]
		var conta := func() -> void: avisos[0] += 1
		Eventos.inventario_mudou.connect(conta)
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 3
		var era := MochilasNaRede.retratar(a.inventario)
		for vez in 300:
			_arruma(a, ["clique", "direito", "fileira", "mover", "devolver"][vez % 5], sorte.randi_range(0, 44), sorte.randi_range(0, 44))
			if vez % 30 == 0:
				Junto.pedidos.atender({"tipo": "levar", "item": String(a.mao()), "de": {"slot": 9}, "pra": {"slot": 20}, "que": String(a.inventario.no(9)), "n": 1}, a)
				await Engine.get_main_loop().process_frame
		Eventos.inventario_mudou.disconnect(conta)
		certo.append(MochilasNaRede.retratar(a.inventario) != era and _soma(MochilasNaRede.retratar(a.inventario)) == _soma(era))
		certo.append(avisos[0] == 0 and MochilasNaRede.retratar(j.inventario) == minha and p.mochila._dica.text == "recado")
		if dedo:
			certo.append(p.mochila.escolha.marcado == p.mochila.slots[9] and p.mochila.escolha.quantos == 12)
		p.mochila.fechar()
		_fechar(p)
		Toque.usando = false
	if certo.has(false):
		print("tela: ", certo)
	return not certo.has(false)

# Sozinho, pelo pedido ou direto na mochila, dá no mesmo.
func test_sozinho_nada_muda() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var solta := Inventario.do_jogador()
	_encher(j.inventario)
	_encher(solta)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 21
	var certo := true
	for vez in 600:
		var a := sorte.randi_range(0, 44)
		var b := sorte.randi_range(0, 44)
		match vez % 4:
			0:
				certo = certo and j.interacao.arrumar(&"clique", a) == solta.clicar(a)
			1:
				certo = certo and j.interacao.arrumar(&"direito", a) == solta.clicar(a, true)
			2:
				certo = certo and j.interacao.arrumar(&"fileira", a) == solta.trocar_de_fileira(a)
			3:
				certo = certo and j.interacao.arrumar(&"mover", a, b) == solta.levar(a, solta, b, Inventario.PILHA)
		certo = certo and MochilasNaRede.retratar(j.inventario) == MochilasNaRede.retratar(solta)
	_fechar(p)
	return certo
