extends RefCounted
# Com a tela de carregar na frente a partida abre em passos, e o que sai é a mesma ilha (tarefa K2-2).

const SEMENTE := 12345

func _quadros(n: int) -> void:
	for k in n:
		await Engine.get_main_loop().process_frame

func _raiz() -> Window:
	return (Engine.get_main_loop() as SceneTree).root

func _nova() -> Principal:
	Jogo.semente = SEMENTE
	Jogo.tempo = 0.0
	var p := Principal.new()
	_raiz().add_child(p)
	return p

# Espera a tela sair, olhando a cada quadro se alguma coisa andou antes da hora.
func _em_passos(vistas := {}) -> Principal:
	var tela := Carregando.abrir(_raiz())
	var p := _nova()
	var quadros := 0
	var andou := false
	var ate := Time.get_ticks_msec() + 120000
	Engine.max_fps = 60  # sem janela ele giraria à toa, disputando com a conta que está na outra linha
	while Carregando.atual != null and Time.get_ticks_msec() < ate:
		await _quadros(1)
		quadros += 1
		vistas[tela._parte] = true
		if Carregando.atual != null:
			andou = andou or not Engine.get_main_loop().paused or (p.jogador != null and p.jogador.corpo.is_physics_processing() and p.jogador.can_process()) or p.pausa != null and p.pausa.can_process()
	Engine.max_fps = 0
	vistas["quadros"] = quadros
	vistas["andou"] = andou
	vistas["cheio"] = p.visao.montado() and p.objetos.montado() and p.relva.montado() and Jogo.mapa.montado() and p.get_children().filter(func(n: Node) -> bool: return n is Grutas)[0].montado()
	return p

# Tudo que vai pro save, os blocos, e o que está de pé. A que abriu de uma vez ainda ia encher o que está longe, jogando: enche aqui, e tem que dar no mesmo.
func _retrato(p: Principal) -> Dictionary:
	p.encher_em_volta()
	var sistemas := {}
	for no in Engine.get_main_loop().get_nodes_in_group("persistente"):
		sistemas[String(no.id_save())] = JSON.stringify(no.salvar())
	return {"sistemas": sistemas, "blocos": hash(Jogo.mundo.blocos), "objetos": _em_ordem(p.objetos._vivos), "chao": _em_ordem(p.visao._chao), "mato": _em_ordem(p.relva._tufos), "nos": p.get_children().map(func(n: Node) -> String: return n.get_class() + str(n.get_script())),
		"minas": Jogo.masmorras.lista.map(func(m: Masmorra) -> Array: return [m.planta.id, m.canto, m.giro]), "ravinas": Jogo.ravinas.lista.map(func(r: Ravina) -> String: return str(r.salvar()))}

# Em que ordem cada pedaço ficou pronto não importa.
func _em_ordem(d: Dictionary) -> Array:
	var lista := d.keys()
	lista.sort()
	return lista

func _iguais(a: Dictionary, b: Dictionary, nome: String) -> bool:
	var certo := true
	for chave: String in a:
		if chave != "sistemas" and a[chave] != b[chave]:
			print("    %s: %s mudou" % [nome, chave])
			certo = false
	for id: String in a["sistemas"]:
		if a["sistemas"][id] != b["sistemas"].get(id):
			print("    %s: o save de %s mudou\n      %s\n      %s" % [nome, id, a["sistemas"][id].left(200), str(b["sistemas"].get(id)).left(200)])
			certo = false
	return certo and a["sistemas"].size() == b["sistemas"].size()

func _limpar() -> void:
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))

# A ilha nova, com a mina e a ravina nascendo; e depois ela gravada, com coisa mexida, reaberta dos dois jeitos.
func test_a_ilha_em_passos_e_a_mesma() -> bool:
	Berco.ligado = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	var p := _nova()
	var de_uma_vez := _retrato(p)
	var certo := [Jogo.masmorras.lista.size() == 1, Jogo.ravinas.lista.size() == 1, not Engine.get_main_loop().paused]
	p.free()
	var vistas := {}
	p = await _em_passos(vistas)
	certo.append(_iguais(de_uma_vez, _retrato(p), "nova"))
	certo.append(vistas["quadros"] >= 5 and not vistas["andou"])
	certo.append(["terreno", "lugares"].all(func(q: String) -> bool: return vistas.has(q)))
	certo.append(vistas["cheio"])
	certo.append(not Engine.get_main_loop().paused and not Jogo.pausado and p.pausa.can_process() and not _raiz().disable_3d)
	var onde := Vector3i(140, Jogo.mundo.altura(140, 120), 120)
	Jogo.mundo.definir_bloco(onde, Mundo.Bloco.TIJOLO)
	Jogo.inventario.adicionar(&"pedra", 7)
	Jogo.tempo = 321.0
	Salvar.salvar()
	p.free()
	p = _nova()
	de_uma_vez = _retrato(p)
	certo.append(Jogo.mundo.bloco(onde) == Mundo.Bloco.TIJOLO and Jogo.tempo == 321.0)
	p.free()
	p = await _em_passos()
	certo.append(_iguais(de_uma_vez, _retrato(p), "gravada"))
	p.free()
	_limpar()
	if certo.has(false):
		print("    ", certo)
	return not certo.has(false)

# Quem cria a Principal direto não espera quadro nenhum.
func test_sem_a_tela_esta_tudo_pronto_na_hora() -> bool:
	var p := _nova()
	var certo := p.jogador != null and p.pausa != null and Jogo.arquipelago.aberta and not Jogo.pausado and p.visao._chao.size() > 10
	p.free()
	_limpar()
	return certo

# Fechou o app no meio: não sobra tarefa pendurada, nem jogo pausado, nem partida gravada pela metade.
func test_sair_no_meio_nao_estraga_nada() -> bool:
	Berco.ligado = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	var certo := true
	for espera: int in [1, 3, 8]:
		var tela := Carregando.abrir(_raiz())
		var p := _nova()
		await _quadros(espera)
		Salvar._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		p.free()
		tela.free()
		await _quadros(3)
		certo = certo and not Engine.get_main_loop().paused and not _raiz().disable_3d and not FileAccess.file_exists(Salvar.caminho) and Carregando.atual == null
	_limpar()
	return certo

# Partida boa no disco, e o app vai pro fundo e fecha com ela carregando pela metade, em várias alturas: o arquivo sai byte a byte igual. `ligado`: mesmo se o salvamento automático estivesse ligado por engano.
func test_interromper_nao_toca_na_partida_gravada() -> bool:
	Berco.ligado = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	var p := _nova()
	Jogo.inventario.adicionar(&"pedra", 7)
	Jogo.tempo = 321.0
	Salvar.salvar()
	p.free()
	var boa := FileAccess.get_file_as_bytes(Salvar.caminho)
	var certo := [boa.size() > 1000]
	var alturas := {}
	for ligado: bool in [false, true]:
		for quando: Array in [["terreno", 0.0], ["mata", 0.3], ["partida", 0.5], ["partida", 0.57], ["lugares", 0.6], ["chao", 0.85]]:
			var tela := Carregando.abrir(_raiz())
			p = _nova()
			var ate := Time.get_ticks_msec() + 60000
			while Carregando.atual != null and tela._de < quando[1] and Time.get_ticks_msec() < ate:
				await _quadros(1)
			certo.append(Carregando.atual == tela)  # ainda carregando
			alturas[tela._parte] = true
			Salvar.automatico = ligado
			for aviso: int in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
				Salvar._notification(aviso)
			certo.append(FileAccess.get_file_as_bytes(Salvar.caminho) == boa)
			p.free()
			tela.free()
			await _quadros(1)
			certo.append(FileAccess.get_file_as_bytes(Salvar.caminho) == boa and not Salvar.automatico)
	certo.append(alturas.size() >= 3)
	p = await _em_passos()  # e ela ainda abre, inteira
	certo.append(Jogo.inventario.contar(&"pedra") == 7 and Jogo.tempo >= 321.0)
	certo.append(Salvar.salvar() == OK)  # com a tela fora, volta a gravar
	p.free()
	_limpar()
	if certo.has(false):
		print("    ", alturas.keys(), certo)
	return not certo.has(false)
