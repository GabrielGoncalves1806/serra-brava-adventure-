extends RefCounted
# A tela de jogar junto: os cartões, o que ela não deixa, o teclado do celular, e a ilha aberta na pausa.

const Dois := preload("res://tests/dois_jogos.gd")

func _raiz() -> Window:
	return Engine.get_main_loop().root

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _abrir_tela() -> TelaJunto:
	Junto.sair()
	Junto.recado = ""
	Opcoes.mudar("nome_junto", "Nina")
	Opcoes.mudar("endereco_junto", "")
	var t := TelaJunto.new()
	_raiz().add_child(t)
	t.abrir()
	return t

func _fechar_tela(t: TelaJunto) -> void:
	t.sair()
	t.free()
	Opcoes.mudar("nome_junto", "")
	Opcoes.mudar("endereco_junto", "")

func _ilha(nome: String, com := {}) -> Dictionary:
	return {"ilha": nome, "quem": "Beto", "n": 1, "cabem": 4, "versao": Salvar.do_jogo, "porta": 24570, "forte": true, "visto": Time.get_ticks_msec() + 60000}.merged(com, true)

func _botoes(no: Node) -> Array:
	return no.find_children("*", "Button", true, false).map(func(b: Button) -> Array: return [b.text, b.disabled])

func _apertar(no: Node, texto: String) -> bool:
	for b: Button in no.find_children("*", "Button", true, false):
		if b.text == texto and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return true
	return false

func test_cada_ilha_num_cartao_e_o_computador_primeiro() -> bool:
	var t := _abrir_tela()
	Junto._anuncio.achadas["10.0.0.3"] = _ilha("Do celular", {"forte": false})
	Junto._anuncio.achadas["10.0.0.9"] = _ilha("Do computador")
	Junto._anuncio.achadas["10.0.0.1"] = _ilha("Velha", {"versao": "outra", "forte": false})
	Junto._anuncio.achadas["10.0.0.2"] = _ilha("Lotada", {"n": 4, "forte": false})
	await _quadros(2)
	var nomes := t.cartoes.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text).filter(func(s: String) -> bool: return not s.begins_with("ilha de"))
	var certo := [nomes == ["Do computador", "Velha", "Lotada", "Do celular"], _botoes(t.cartoes) == [["Entrar", false], ["Outra versão", true], ["Cheia", true], ["Entrar", false]]]
	Junto._anuncio.achadas.erase("10.0.0.9")
	await _quadros(2)
	certo.append(t.cartoes.get_child_count() == 3)
	if certo.has(false):
		print("cartões: ", certo, nomes, _botoes(t.cartoes))
	_fechar_tela(t)
	return not certo.has(false) and not Junto.is_processing()

func test_sem_nome_ou_com_endereco_torto_nao_sai_do_lugar() -> bool:
	var t := _abrir_tela()
	var certo := []
	for torto: String in ["", "abc", "10.0.0", "10.0.0.300", "10.0.0.2:80", "10.0.0.2:1:2", "::1"]:
		t.endereco.text = torto
		t.por_endereco()
		certo.append(t.recado.text == TelaJunto.TORTO and not Junto.ligado())
	t.nome.text = "   "
	t.endereco.text = "127.0.0.1"
	t.por_endereco()
	certo.append(t.recado.text == TelaJunto.SEM_NOME and not Junto.ligado())
	if certo.has(false):
		print("torto: ", certo)
	_fechar_tela(t)
	return not certo.has(false)

func test_o_teclado_do_celular_nao_tapa_o_campo() -> bool:
	var era := Toque.usando
	Toque.usando = true
	var t := _abrir_tela()
	await _quadros(3)
	var certo := []
	for tapa: float in [0.0, 0.5, 0.62]:
		t.teclado = func() -> float: return tapa
		for c: LineEdit in [t.nome, t.endereco]:
			c.grab_focus()
			await _quadros(2)
			var r := c.get_global_rect()
			certo.append(r.end.y <= t.size.y * (1.0 - tapa) and r.position.y >= 0.0)
	t.teclado = func() -> float: return 0.0
	await _quadros(2)
	certo.append((t._placa.get_parent() as Control).position.y == 0.0)
	if certo.has(false):
		print("teclado: ", certo)
	_fechar_tela(t)
	Toque.usando = era
	return not certo.has(false)

func test_entra_por_endereco_e_a_ilha_abre() -> bool:
	var dois := Dois.new()
	dois.abrir("hospeda_a_ilha", {"nome": "Beto", "fica": 40})
	var t := _abrir_tela()
	var pronta := [false]
	t.pronta.connect(func() -> void: pronta[0] = true)
	t.endereco.text = "127.0.0.1:%d" % dois.porta
	Junto.chama_ms = 1500
	var limite := Time.get_ticks_msec() + 40000
	while not pronta[0] and Time.get_ticks_msec() < limite:
		if not t._indo:
			t.por_endereco()
		await dois.ate(func() -> bool: return pronta[0] or not t._indo, 5.0)
	Junto.chama_ms = 6000
	var certo := [pronta[0], not Jogo.mando, Jogo.semente == 4321]
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	_raiz().add_child(p)
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1, 10.0))
	p.pausa.alternar()
	var textos := _botoes(p.pausa).map(func(b: Array) -> String: return b[0])
	certo.append(textos.has("Sair da ilha") and textos.has("Sair do jogo") and not p.pausa._saidas[Pausa.AMIGO].visible and not p.pausa.ilha.visible and p.pausa._titulo.text == "Menu")
	p.pausa.alternar()
	if certo.has(false):
		print("por endereço: ", certo, t.recado.text)
	t.free()
	p.free()
	dois.fechar()
	Opcoes.mudar("nome_junto", "")
	Opcoes.mudar("endereco_junto", "")
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return not certo.has(false) and Jogo.mando

func test_quem_nao_acha_fica_sabendo() -> bool:
	var t := _abrir_tela()
	Junto.chama_ms = 300
	t.endereco.text = "127.0.0.1:%d" % randi_range(20000, 60000)
	t.por_endereco()
	var indo := t._indo
	var dois := Dois.new()
	await dois.ate(func() -> bool: return not t._indo, 5.0)
	Junto.chama_ms = 6000
	var certo := indo and t.recado.text == Junto.NAO_ACHEI and Junto.is_processing() and Jogo.mando
	_fechar_tela(t)
	return certo

# Entrou, e a ilha nunca vem: não fica esperando pra sempre.
func test_ilha_que_nao_vem_devolve_a_lista() -> bool:
	var dois := Dois.new()
	dois.abrir("hospeda", {"nome": "Beto", "fica": 40})  # aberto, mas sem ilha nenhuma
	var t := _abrir_tela()
	t.endereco.text = "127.0.0.1:%d" % dois.porta
	Junto.chama_ms = 800
	for vez in 25:
		t.por_endereco()
		if await dois.ate(func() -> bool: return Junto.visitando(), 1.0):
			break
	Junto.chama_ms = 6000
	var entrou := Junto.visitando() and t._indo
	t._process(TelaJunto.VEM_S + 1.0)
	var certo := entrou and not t._indo and not Junto.ligado() and t.recado.text == TelaJunto.PELA_METADE and Jogo.mando
	dois.fechar()
	_fechar_tela(t)
	return certo

func test_abrir_tirar_e_fechar_na_pausa() -> bool:
	Junto.sair()
	Opcoes.mudar("nome_junto", "")
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	_raiz().add_child(p)
	Opcoes.mudar("nome_junto", "")  # a partida relê as opções do arquivo ao abrir
	var dois := Dois.new()
	p.pausa.ilha.porta = dois.porta
	p.pausa.alternar()
	var certo := [not p.pausa.ilha.visible, p.pausa._titulo.text == "Pausado", _apertar(p.pausa, Pausa.AMIGO), p.pausa.ilha.visible]
	certo.append(_apertar(p.pausa, "Abrir a ilha") and not Junto.ligado())  # sem nome, não abre
	p.pausa.ilha.nome.text = "Beto"
	Opcoes.mudar("nome_junto", "Beto")
	certo.append(_apertar(p.pausa, "Abrir a ilha") and Junto.estado == Junto.Estado.HOSPEDA)
	dois.abrir("visita", {"nome": "Ana", "fica": 30})
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 2))
	await _quadros(2)
	certo.append(p.pausa._titulo.text == "Menu" and not Engine.get_main_loop().paused)
	certo.append(_apertar(p.pausa.ilha, "Tirar") and Junto._saindo.is_empty() and _apertar(p.pausa.ilha, "Certeza?") and not Junto._saindo.is_empty())
	certo.append(await dois.ate(func() -> bool: return Junto.gente.size() == 1, 5.0))
	await _quadros(2)
	certo.append(p.pausa._titulo.text == "Pausado" and Engine.get_main_loop().paused)
	certo.append(_apertar(p.pausa.ilha, "Fechar a ilha") and not Junto.ligado() and not p.pausa.ilha.visible and p.pausa._saidas[Pausa.AMIGO].visible)
	if certo.has(false):
		print("pausa: ", certo)
	dois.fechar()
	p.pausa.alternar()
	p.free()
	Opcoes.mudar("nome_junto", "")
	Jogo.semente = 0
	Jogo.tempo = 0.0
	return not certo.has(false)
