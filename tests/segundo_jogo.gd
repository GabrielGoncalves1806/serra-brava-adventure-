extends Node
# O outro lado de tests/dois_jogos.gd: faz um roteiro, escreve o que viu e sai.

var ordem := {}
var viu := {"entrou": [], "saiu": [], "acabou": "", "conectou": false, "calou": []}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		ordem[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	for chave: String in ["chama_ms", "cala_ms", "cai_ms"]:
		if ordem.has(chave):
			Junto.set(chave, int(ordem[chave]))
	if ordem.has("versao"):
		Salvar.do_jogo = ordem["versao"]
	Opcoes.mudar("nome_junto", ordem.get("nome", "Amigo"))
	Junto.entrou.connect(func(id: int) -> void: viu["entrou"].append(Junto.gente[id]["nome"]))
	Junto.saiu.connect(func(_id: int, motivo: String) -> void: viu["saiu"].append(motivo))
	Junto.calou.connect(func(_id: int, sim: bool) -> void: viu["calou"].append(sim))
	Junto.conectou.connect(func() -> void: viu["conectou"] = true)
	Junto.acabou.connect(func(motivo: String) -> void: viu["acabou"] = motivo)
	await get_tree().process_frame  # antes disso a raiz não aceita a ilha
	await call(ordem["roteiro"])
	_contar()
	get_tree().quit()

# Escreve ao lado e troca: quem espera nunca lê pela metade.
func _contar() -> void:
	var f := FileAccess.open(ordem["saida"] + ".tmp", FileAccess.WRITE)
	f.store_string(JSON.stringify(viu))
	f.close()
	DirAccess.rename_absolute(ordem["saida"] + ".tmp", ordem["saida"])

func ate(serve: Callable, segundos := 15.0) -> bool:
	var limite := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < limite and not serve.call():
		await get_tree().process_frame
	return serve.call()

func _fica() -> float:
	return float(ordem.get("fica", "1"))

# ---- roteiros

# Entra, fica um pouco e sai pela porta.
func visita() -> void:
	Junto.entrar(ordem.get("onde", "127.0.0.1"), int(ordem["porta"]))
	if await ate(func() -> bool: return viu["conectou"] or viu["acabou"] != ""):
		await ate(func() -> bool: return viu["acabou"] != "", _fica())
	Junto.sair()

# Tiraram ele, e ele tenta de novo.
func visita_duas_vezes() -> void:
	await visita()
	viu["primeira"] = viu["acabou"]
	viu["conectou"] = false
	viu["acabou"] = ""
	await visita()
	viu["entrou_de_novo"] = viu["conectou"]
	viu["conectou"] = true

# Entra, pede a ilha e monta. Devolve null se não deu.
func _montar() -> Principal:
	Junto.entrar(ordem.get("onde", "127.0.0.1"), int(ordem["porta"]))
	if not await ate(func() -> bool: return viu["conectou"]):
		return null
	var veio := [false]
	Junto.ilha.chegou.connect(func(deu: bool) -> void: veio[0] = deu, CONNECT_ONE_SHOT)
	Junto.ilha.pedir()
	if not await ate(func() -> bool: return veio[0]):
		return null
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	get_tree().root.add_child(p)
	await get_tree().process_frame
	return p

func _arquivos() -> int:
	return DirAccess.get_files_at(Salvar.pasta).size() if DirAccess.dir_exists_absolute(Salvar.pasta) else 0

# Recebe, confere, e depois deixa passar dias inteiros à toa: nada pode mudar sozinho aqui.
func visita_a_ilha() -> void:
	const Resumo := preload("res://tests/resumo_da_ilha.gd")
	var p := await _montar()
	if p == null:
		return
	viu["montou"] = Resumo.tirar(p)
	var j := Jogo.jogador
	viu["ferro"] = Jogo.inventario.contar(&"ferro")
	viu["vida"] = roundf(j.status.vida)
	viu["longe"] = j.corpo.position.distance_to(Jogo.mundo.comeco())
	viu["mando"] = Jogo.mando
	viu["em_rede"] = Jogo.em_rede
	Junto.ilha.acertar_hora = false
	Salvar.automatico = true
	for dia in 4:
		Jogo.tempo += 240.0
		for i in 60:
			j.corpo.position += Vector3(0.05, 0, 0)
			await get_tree().physics_frame
	Salvar.salvar()
	viu["bichos"] = Jogo.fauna.bichos.size()
	viu["depois"] = Resumo.tirar(p)
	viu["arquivos"] = _arquivos()
	p.free()

func visita_a_hora() -> void:
	var p := await _montar()
	if p == null:
		return
	await get_tree().create_timer(_fica()).timeout
	viu["tempo"] = Jogo.tempo
	p.free()

func visita_e_cai() -> void:
	var p := await _montar()
	if p == null:
		return
	get_tree().current_scene = p  # é ela que dá lugar ao menu
	await ate(func() -> bool: return get_tree().current_scene is Menu, 20.0)
	var menu := get_tree().current_scene as Menu
	viu["no_menu"] = menu != null
	viu["recado"] = menu.junto.recado.text if menu != null and menu.junto.visible else ""  # na tela, e não só guardado
	viu["mando"] = Jogo.mando
	viu["arquivos"] = _arquivos()

# Anda reto de verdade, com a tecla, e vê quem hospeda parado.
func visita_e_anda() -> void:
	var p := await _montar()
	if p == null:
		return
	var parado := Jogo.jogador.corpo.position
	Input.action_press("mover_frente")
	await get_tree().create_timer(_fica()).timeout
	Input.action_release("mover_frente")
	viu["andei"] = parado.distance_to(Jogo.jogador.corpo.position)
	viu["viu_amigo"] = Junto.corpos.amigos.size()
	for a: Amigo in Junto.corpos.amigos.values():
		viu["mao_dele"] = String(a.mao())
		viu["nome_dele"] = a.nome
		viu["erro"] = a.corpo.position.distance_to(a._pacotes[-1]["p"])
	p.free()

# Dá voltas em quem hospeda, batendo, rolando e pulando: pra foto, filme e medida.
func visita_e_roda() -> void:
	var p := await _montar()
	if p == null:
		return
	var j := Jogo.jogador
	if ordem.get("longe", "0") == "1":
		j._pular_pra(Vector3(196.5, Jogo.mundo.altura(196, 60), 60.5))
	var limite := Time.get_ticks_msec() + int(_fica() * 1000.0)
	var n := 0
	while Time.get_ticks_msec() < limite and viu["acabou"] == "":
		n += 1
		j.camera_rig._yaw = wrapf(n * 0.018, -PI, PI)
		Input.action_press("mover_frente")
		for par: Array in [["correr", 240, 150], ["quebrar", 50, 6], ["rolar", 170, 4], ["pular", 110, 5]]:
			if n % int(par[1]) < int(par[2]):
				Input.action_press(par[0])
			else:
				Input.action_release(par[0])
		await get_tree().physics_frame
	p.free()

# Como se este aparelho tivesse montado uns blocos diferente, em casa e noutra ilha.
func visita_torta() -> void:
	const Resumo := preload("res://tests/resumo_da_ilha.gd")
	var p := await _montar()
	if p == null:
		return
	var trocou := [-1]
	Junto.conferencia.acabou.connect(func(n: int) -> void: trocou[0] = n)
	await ate(func() -> bool: return trocou[0] >= 0, 25.0)
	viu["de_primeira"] = trocou[0]
	trocou[0] = -1
	Jogo.arquipelago.garantir("farol")
	var farol := Jogo.mundo.fora.trecho(int(Ilhas.lista(Jogo.semente)[0]["centro"].x), int(Ilhas.lista(Jogo.semente)[0]["centro"].y))
	for k in 5:
		Jogo.mundo.blocos[Mundo.indice(Vector3i(40 + k * 30, 20, 77))] = Mundo.Bloco.TRONCO
	viu["achou_o_farol"] = farol != null
	if farol != null:
		farol.blocos[farol.indice(Vector3i(farol.origem.x + 20, 12, farol.origem.y + 33))] = Mundo.Bloco.TABUA
	Junto.conferencia.comecar()
	await ate(func() -> bool: return trocou[0] >= 0, 25.0)
	viu["trocados"] = trocou[0]
	viu["blocos"] = str(hash(Jogo.mundo.blocos))
	viu["farol"] = str(hash(farol.blocos)) if farol != null else ""
	p.free()

# Abre a ilha e espera; quem manda parar é quem chamou, matando.
func hospeda() -> void:
	Junto.hospedar(int(ordem["porta"]))
	await get_tree().create_timer(_fica()).timeout
	Junto.sair()

# O mesmo, com uma ilha de verdade aberta.
func hospeda_a_ilha() -> void:
	Jogo.semente = 4321
	Salvar.nome = "Ilha do Beto"
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	get_tree().root.add_child(p)
	await hospeda()
	p.free()
