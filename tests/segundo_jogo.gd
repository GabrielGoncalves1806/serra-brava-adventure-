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
	if ordem.has("numero"):
		Opcoes.mudar("numero_junto", ordem["numero"])
	if ordem.has("viaja"):
		Pedidos.viaja.assign(ordem["viaja"].split(","))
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

func ate(serve: Callable, segundos := 40.0) -> bool:
	var limite := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < limite and not serve.call():
		await get_tree().process_frame
	return serve.call()

# Diz a quem hospeda que acabou a parte daqui (dois_jogos.pronto).
func _pronto() -> void:
	FileAccess.open(ordem["saida"] + ".pronto", FileAccess.WRITE).close()

func _fica() -> float:
	return float(ordem.get("fica", "1"))

# ---- roteiros

# Entra, fica até dizerem que pode ir (dois_jogos.dispensar) e sai pela porta.
func visita() -> void:
	Junto.entrar(ordem.get("onde", "127.0.0.1"), int(ordem["porta"]))
	if await ate(func() -> bool: return viu["conectou"] or viu["acabou"] != ""):
		await ate(func() -> bool: return viu["acabou"] != "" or FileAccess.file_exists(ordem["saida"] + ".sai"), _fica())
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
	await ate(func() -> bool: return absf(Jogo.tempo - float(ordem["hora"])) < 4.0)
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
	await ate(func() -> bool: return Junto.corpos.amigos.size() == 1)
	var parado := Jogo.jogador.corpo.position
	Input.action_press("mover_frente")
	await ate(func() -> bool: return parado.distance_to(Jogo.jogador.corpo.position) > 6.0, 20.0)
	Input.action_release("mover_frente")
	await get_tree().create_timer(_fica()).timeout  # quem hospeda o desenha um pouco atrás
	viu["andei"] = parado.distance_to(Jogo.jogador.corpo.position)
	viu["viu_amigo"] = Junto.corpos.amigos.size()
	for a: Amigo in Junto.corpos.amigos.values():
		viu["mao_dele"] = String(a.mao())
		viu["nome_dele"] = a.nome
		viu["erro"] = a.corpo.position.distance_to(a._pacotes[-1]["p"])
	p.free()

# Engasga assim que entra, como um celular montando a ilha, e olha se o ENet passou a jogar fora o que não tem garantia.
func visita_e_engasga() -> void:
	Junto.conectou.connect(func() -> void: OS.delay_msec(1500), CONNECT_ONE_SHOT)
	Junto.entrar("127.0.0.1", int(ordem["porta"]))
	await ate(func() -> bool: return viu["conectou"])
	var menor := 32.0  # de 32 posições, quantas saem
	var fim := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < fim and Junto.visitando():
		menor = minf(menor, Junto._peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE))
		await get_tree().process_frame
	viu["menor"] = menor
	Junto.sair()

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

# Cava do lado dele, trocando de mão e batendo no mesmo quadro, e depois pede o que não pode.
func visita_e_cava() -> void:
	var respostas := []
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: respostas.append(motivo))
	# assim que entra, antes de a ilha dele ficar de pé: nada se faz, mas a resposta vem
	Junto.conectou.connect(func() -> void:
		Junto.pedidos.ultimo += 1
		Junto.pedidos._peco.rpc_id(1, Junto.pedidos.ultimo, {"tipo": "quebrar", "item": "tocha", "celula": Vector3i(128, 30, 128), "face": Vector3i.UP}), CONNECT_ONE_SHOT)
	Junto.corpos._manda_em = Time.get_ticks_msec() + 600000  # e como se todas as posições se perdessem: ele só diz onde está ao montar
	var p := await _montar()
	if p == null:
		return
	var j := Jogo.jogador
	await ate(func() -> bool: return respostas.size() == 1)
	viu["cedo"] = respostas[0] if respostas.size() == 1 else str(respostas)
	var pede := func(pedido: Callable) -> String:
		var antes := respostas.size()
		var deu: String = pedido.call()
		if deu != "":
			return deu
		await ate(func() -> bool: return respostas.size() > antes)
		return respostas[-1] if respostas.size() > antes else "sem resposta"
	var pe := Vector3i(j.corpo.position.floor())
	var chao := Vector3i.MIN
	for lado: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.FORWARD, Vector3i.BACK, Vector3i(2, 0, 0), Vector3i(0, 0, 2)]:
		var c := pe + lado + Vector3i.DOWN
		if chao == Vector3i.MIN and Jogo.mundo.bloco(c) in [Mundo.Bloco.TERRA, Mundo.Bloco.GRAMA] and not Jogo.mundo.solido(c + Vector3i.UP) and not Jogo.mundo.ocupados.has(c + Vector3i.UP):
			chao = c
	viu["chao"] = [chao.x, chao.y, chao.z]
	var alvo := {"bloco": chao, "normal": Vector3i.UP, "objeto": null}
	viu["com_espada"] = await pede.call(func() -> String: return j.acoes.golpear(alvo, j))
	viu["golpes"] = Regua.golpes("terra", &"tocha")
	viu["cavou"] = []
	for i in Regua.golpes("terra", &"tocha"):
		viu["cavou"].append(await pede.call(func() -> String:
			j.selecionar(1)
			return j.acoes.golpear(alvo, j)))
	viu["longe"] = await pede.call(func() -> String: return j.acoes.golpear(alvo.merged({"bloco": chao + Vector3i(12, 0, 0)}, true), j))
	viu["fechado"] = await pede.call(func() -> String: return j.acoes.colocar(alvo, j))
	# o mesmo pedido de novo, com o número que já foi: nem resposta
	var fundo := Traducao.pra_rede({"tipo": &"quebrar", "quem": j, "item": j.mao(), "celula": chao + Vector3i.DOWN, "face": Vector3i.UP})
	var antes := respostas.size()
	for i in 20:
		Junto.pedidos._peco.rpc_id(1, Junto.pedidos.ultimo, fundo)
	viu["torto"] = await pede.call(func() -> String:
		Junto.pedidos.ultimo += 1
		Junto.pedidos._peco.rpc_id(1, Junto.pedidos.ultimo, {"tipo": "quebrar", "item": "tocha", "celula": "aqui"})
		return "")
	viu["repetidos"] = respostas.size() - antes - 1  # os pedidos chegam na ordem: com a resposta do torto, os repetidos já passaram
	viu["pediu"] = Junto.pedidos.ultimo
	p.free()
	viu["depois_de_sair"] = Junto.pedidos.ultimo

# Com o que quem hospeda pôs na mochila dele. null = não chegou.
func _com_a_mochila() -> Principal:
	var p := await _montar()
	if p != null and not await ate(func() -> bool: return Jogo.inventario.contar(&"pedra") + Jogo.inventario.contar(&"assada") > 0):
		p.free()
		return null
	return p

# Sem pedido no ar, e com a última mochila já aqui.
func _assentar() -> void:
	await ate(func() -> bool: return Junto.pedidos.respondido == Junto.pedidos.ultimo and Junto.mochilas.vista == Junto.pedidos.ultimo)

# Mil mexidas ao acaso, sem esperar resposta nenhuma.
func visita_e_arruma() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var i := Jogo.jogador.interacao
	var sorte := RandomNumberGenerator.new()
	sorte.seed = int(ordem.get("sorte", "1"))
	var recusou := [0]
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: recusou[0] += int(motivo != ""))
	var ate_onde := Jogo.inventario.slots.size() - 1
	for vez in 1000:
		var a := sorte.randi_range(0, ate_onde)
		var b := sorte.randi_range(0, ate_onde)
		match sorte.randi_range(0, 9):
			0, 1, 2, 3:
				i.arrumar(&"clique", a)
			4:
				i.arrumar(&"direito", a)
			5:
				i.arrumar(&"fileira", a)
			6:
				i.arrumar(&"mover", a, b)
			7:
				i.levar(null, {"slot": a}, {"slot": b}, Jogo.inventario.no(a), sorte.randi_range(0, 5))
			8:
				i.arrumar(&"devolver")
			9:
				i.arrumar(&"guardar_o_preso")
		if vez % 5 == 0:
			await get_tree().process_frame
	await _assentar()
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)  # a última coisa que quem hospeda põe
	await _assentar()
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	viu["pediu"] = Junto.pedidos.ultimo
	viu["recusou"] = recusou[0]
	p.free()

# Pega a pilha com o mouse e fica com ela na mão, até cair.
func visita_e_segura() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	for k in Jogo.inventario.slots.size():
		if Jogo.inventario.no(k) == &"pedra" and Jogo.inventario.preso == null:
			Jogo.jogador.interacao.arrumar(&"clique", k)
	await get_tree().create_timer(100.0).timeout  # quem hospeda o mata antes

func visita_e_mostra() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	viu["pos"] = [j.corpo.position.x, j.corpo.position.y, j.corpo.position.z]
	viu["vida"] = j.status.vida
	viu["fome"] = j.status.fome
	viu["prato"] = String(j.status.prato)
	viu["mao"] = String(j.mao())
	viu["cama"] = str(Jogo.sono.cama)
	await _assentar()
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	p.free()

# Muda de lugar, de mão, de fome e de cama, e só vai embora quando quem hospeda já sabe de tudo.
func visita_e_muda() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.status.set_process(false)
	j.set_physics_process(false)
	j._pular_pra(Vector3(float(ordem["x"]), float(ordem["y"]), float(ordem["z"])))
	j.status.vida = 61.0
	j.status.fome = 33.0
	j.status.prato = &"torta_fruta"
	j.status.prato_por = 200.0
	Jogo.sono.cama = Vector3i(140, 40, 120)
	j.selecionar(2)
	Junto.mochilas._conto_em = 0
	await ate(func() -> bool: return FileAccess.file_exists(ordem["saida"] + ".sai"), 60.0)
	p.free()

# Morde duas vezes no mesmo quadro, e a segunda não vale. Depois morde o que já não tem.
func visita_e_come() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.status.set_process(false)
	j.selecionar(3)
	j.status.fome = 20.0
	viu["pediu_antes"] = Junto.pedidos.ultimo
	viu["duas"] = [j.interacao.comer(), j.interacao.comer()]
	viu["na_hora"] = j.status.fome
	viu["pediu"] = Junto.pedidos.ultimo
	await _assentar()
	viu["fome"] = j.status.fome
	viu["resta"] = Jogo.inventario.contar(&"assada")
	# o que está na mão aqui já não está na mochila de verdade
	Jogo.inventario.slots[4] = {"id": &"assada", "n": 1}
	j.selecionar(4)
	j.interacao.comer()
	await _assentar()
	viu["fome_recusada"] = j.status.fome
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	p.free()

# Cava e põe bloco de tudo que é jeito, inclusive onde não pode, e no fim conta como a ilha ficou aqui.
func visita_e_mexe_nos_blocos() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	var a := j.acoes
	var b := Vector3i(int(ordem["x"]), int(ordem["y"]), int(ordem["z"]))
	j._pular_pra(Vector3(b) + Vector3(0.5, 0, 0.5))
	j.set_physics_process(false)
	var respostas := {}
	Junto.pedidos.respondeu.connect(func(n: int, motivo: String) -> void: respostas[n] = motivo)
	var tudo := func() -> void: await ate(func() -> bool: return Junto.pedidos.respondido == Junto.pedidos.ultimo)
	Junto.conferencia.esquecer()  # ela consertaria sozinha o que se perdesse
	await ate(func() -> bool: return Junto.corpos.amigos.size() == 1)
	await ate(func() -> bool: return Jogo.inventario.contar(&"flecha") > 0)  # quem hospeda já o vê aqui
	# uma fileira de cinco, sem esperar resposta: cada um encosta no que acabou de pôr
	j.selecionar(4)
	viu["fila"] = [a.colocar({"bloco": b + Vector3i(2, -1, 0), "normal": Vector3i.UP, "objeto": null}, j)]
	for k in 4:
		viu["fila"].append(a.por_na_fila(a.posto, Vector3i(0, 0, 1), j.mao(), a.jeito_posto, j))
	viu["na_hora"] = range(5).all(func(k: int) -> bool: return Jogo.mundo.bloco(b + Vector3i(2, 0, k)) == Mundo.Bloco.TIJOLO)
	await tudo.call()
	# onde tem alguém que só quem hospeda vê: aqui parece que deu, e volta atrás
	viu["em_cima"] = a.colocar({"bloco": b + Vector3i(-2, -1, 0), "normal": Vector3i.UP, "objeto": null}, j)
	viu["parecia"] = Jogo.mundo.bloco(b + Vector3i(-2, 0, 0)) == Mundo.Bloco.TIJOLO
	var n := Junto.pedidos.ultimo
	await tudo.call()
	viu["recusou"] = respostas.get(n, "")
	await ate(func() -> bool: return Jogo.mundo.bloco(b + Vector3i(-2, 0, 0)) == Mundo.Bloco.AR)
	viu["voltou"] = Jogo.mundo.bloco(b + Vector3i(-2, 0, 0)) == Mundo.Bloco.AR
	# o mesmo bloco que quem hospeda também está cavando
	j.selecionar(1)
	var chao := b + Vector3i(0, -1, 2)
	for k in 30:
		if Jogo.mundo.bloco(chao) == Mundo.Bloco.AR:
			break
		a.golpear({"bloco": chao, "normal": Vector3i.UP, "objeto": null}, j)
		await tudo.call()
	viu["cavou"] = Jogo.mundo.bloco(chao) == Mundo.Bloco.AR
	j.interacao.arrumar(&"mover", 1, 20)  # acabei
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await _assentar()
	viu["blocos"] = str(hash(Jogo.mundo.blocos))
	viu["corrente"] = _corrente()
	viu["respostas"] = str(respostas)
	viu["tijolos"] = Jogo.inventario.contar(&"tijolo_pedra")
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	p.free()

static func _corrente() -> String:
	var quais := Jogo.mundo.corrente.keys()
	quais.sort()
	return str(hash(quais.map(func(i: int) -> Array: return [i, Jogo.mundo.corrente[i]]))) + "/" + str(quais.size())

# Fica parado no meio de um monte de coisa que cai, disputa com quem hospeda e depois larga umas de volta.
func visita_e_cata() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j._pular_pra(Vector3(float(ordem["x"]), float(ordem["y"]), float(ordem["z"])))
	j.set_physics_process(false)
	_pronto()
	var vistos := {}
	var avisos := []
	Eventos.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	await ate(func() -> bool:
		for d in Jogo.drops.lista():
			vistos[d.numero] = true
		return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await _assentar()
	viu["vistos"] = vistos.size()
	viu["avisos"] = avisos.filter(func(t: String) -> bool: return t.begins_with("+")).size()
	viu["ferro"] = Jogo.inventario.contar(&"ferro")
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	# agora larga três, um por um, virado pro outro lado
	var respostas := []
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: respostas.append(motivo))
	j.selecionar(6)
	j.camera_rig._yaw = float(ordem["yaw"])
	for k in 3:
		j.interacao.largar()
	viu["na_mao"] = Jogo.inventario.contar(&"tijolo_pedra")
	await _assentar()
	viu["largou"] = respostas
	viu["ficou"] = Jogo.inventario.contar(&"tijolo_pedra")
	j._pular_pra(j.corpo.position + Vector3(0, 0, -3.5))  # senão pega de volta
	await ate(func() -> bool: return Jogo.drops.lista().filter(func(d: Drop) -> bool: return d.id == &"tijolo_pedra").size() == 3)
	await get_tree().create_timer(1.0).timeout  # caem
	viu["no_chao"] = Jogo.drops.lista().map(func(d: Drop) -> Array: return [d.numero, String(d.id), d.n, d.position.x, d.position.y, d.position.z, d.fincado, d.raridade])
	p.free()

# Derruba, colhe, constrói, abre e planta, e diz como tudo ficou deste lado. Os lugares vêm de quem hospeda: "x,y,z" cada um.
func visita_e_vive() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	var a := j.acoes
	var m := Jogo.mundo
	j.set_physics_process(false)
	var onde := {}
	for nome: String in ["arvore", "graveto", "terra", "casa", "muda", "ferida"]:
		var n: PackedStringArray = ordem[nome].split(",")
		onde[nome] = Vector3i(int(n[0]), int(n[1]), int(n[2]))
	var tudo := func() -> void: await ate(func() -> bool: return Junto.pedidos.respondido == Junto.pedidos.ultimo)
	var vai := func(c: Vector3i) -> void:  # anda até lá, e quem hospeda fica sabendo
		j._pular_pra(Vector3(c) + Vector3(0.5, 0, 2.2))
		await get_tree().create_timer(0.4).timeout
	var no := func(c: Vector3i) -> ObjetoMundo: return m.ocupados.get(c)
	var pede := func(tipo: StringName, c: Vector3i) -> String:
		return Pedidos.aplicar({"tipo": tipo, "quem": j, "item": j.mao(), "celula": c, "alvo": {"objeto": no.call(c)}}, j.interacao._aplicar_pedido)
	viu["ferida"] = (no.call(onde["ferida"]) as ObjetoMundo).vida_restante() if no.call(onde["ferida"]) != null else -1.0
	# derruba a árvore
	await vai.call(onde["arvore"])
	j.selecionar(2)
	viu["golpes"] = 0
	while no.call(onde["arvore"]) != null and viu["golpes"] < 60:
		viu["golpes"] += 1
		a.golpear({"bloco": onde["arvore"], "normal": Vector3i.ZERO, "objeto": no.call(onde["arvore"])}, j)
		await tudo.call()
		await get_tree().create_timer(0.08).timeout
	# pega o graveto
	await vai.call(onde["graveto"])
	pede.call(&"interagir", onde["graveto"])
	await ate(func() -> bool: return no.call(onde["graveto"]) == null)
	viu["graveto"] = no.call(onde["graveto"]) == null
	# ara, semeia, espera quem hospeda adiantar a hora e colhe
	await vai.call(onde["terra"])
	j.selecionar(3)
	var chao: Vector3i = onde["terra"] + Vector3i.DOWN
	Pedidos.aplicar({"tipo": &"arar", "quem": j, "item": j.mao(), "celula": chao, "face": Vector3i.UP, "alvo": {}}, j.interacao._aplicar_pedido)
	await ate(func() -> bool: return no.call(onde["terra"]) is Estrutura)
	j.selecionar(4)
	pede.call(&"semear", onde["terra"])
	await ate(func() -> bool: return no.call(onde["terra"]) != null and (no.call(onde["terra"]) as Estrutura).cultura == "cenoura")
	viu["semeou"] = (no.call(onde["terra"]) as Estrutura).cultura
	await ate(func() -> bool: return (no.call(onde["terra"]) as Estrutura).crescimento() >= 1.0)
	pede.call(&"interagir", onde["terra"])
	await ate(func() -> bool: return (no.call(onde["terra"]) as Estrutura).cultura == "")
	viu["colheu"] = (no.call(onde["terra"]) as Estrutura).cultura == ""
	# uma porta e uma tocha: põe, abre, tira
	await vai.call(onde["casa"])
	var ali: Vector3i = onde["casa"]
	j.selecionar(5)
	viu["porta"] = a.colocar({"bloco": ali + Vector3i.DOWN, "normal": Vector3i.UP, "objeto": null}, j)
	viu["na_mao"] = Jogo.inventario.contar(&"porta")
	await ate(func() -> bool: return no.call(ali) is Porta)
	pede.call(&"interagir", ali)
	await ate(func() -> bool: return no.call(ali) is Porta and (no.call(ali) as Porta).aberta)
	viu["abriu"] = no.call(ali) is Porta and (no.call(ali) as Porta).aberta
	j.selecionar(1)
	a.colocar({"bloco": ali + Vector3i(2, -1, 0), "normal": Vector3i.UP, "objeto": null}, j)
	await ate(func() -> bool: return no.call(ali + Vector3i(2, 0, 0)) != null)
	viu["tocha"] = no.call(ali + Vector3i(2, 0, 0)) != null
	pede.call(&"interagir", ali + Vector3i(2, 0, 0))
	await ate(func() -> bool: return no.call(ali + Vector3i(2, 0, 0)) == null)
	viu["sem_tocha"] = no.call(ali + Vector3i(2, 0, 0)) == null
	# planta uma muda
	await vai.call(onde["muda"])
	j.selecionar(6)
	viu["muda"] = a.colocar({"bloco": onde["muda"] + Vector3i.DOWN, "normal": Vector3i.UP, "objeto": null}, j)
	await ate(func() -> bool: return no.call(onde["muda"]) != null)
	# e o que ainda não vale: o baú de quem hospeda
	await tudo.call()
	viu["bau"] = Pedidos.aplicar({"tipo": &"interagir", "quem": j, "item": j.mao(), "alvo": {"objeto": Jogo.construcao.todas().filter(func(e: Estrutura) -> bool: return e.tipo == "bau")[0]}}, j.interacao._aplicar_pedido)
	await _assentar()
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await _assentar()
	viu["como"] = _como_esta()
	viu["tem"] = MochilasNaRede.retratar(Jogo.inventario)
	p.free()

# Só escuta: o que fez, o que outro fez perto e longe, a página, a mochila cheia e a mesa.
func visita_e_escuta() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	var veio := []
	var avisos := []
	var paginas := []
	var mesas := []
	Junto.conta.veio.connect(func(o_que: String) -> void: veio.append(o_que))
	Eventos.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	Eventos.pagina_lida.connect(func(n: int) -> void: paginas.append(n))
	Eventos.estacao_aberta.connect(func(qual: StringName) -> void: mesas.append(String(qual)))
	var onde := {}
	for nome: String in ["arvore", "graveto", "outro", "pagina", "mesa"]:
		var n: PackedStringArray = ordem[nome].split(",")
		onde[nome] = Vector3i(int(n[0]), int(n[1]), int(n[2]))
	var tudo := func() -> void: await ate(func() -> bool: return Junto.pedidos.respondido == Junto.pedidos.ultimo)
	var vai := func(c: Vector3i) -> void:
		j._pular_pra(Vector3(c) + Vector3(0.5, 0, 2.2))
		await get_tree().create_timer(0.5).timeout
	var pega := func(c: Vector3i) -> void:
		Pedidos.aplicar({"tipo": &"interagir", "quem": j, "item": j.mao(), "celula": c, "alvo": {"objeto": Jogo.mundo.ocupados.get(c)}}, j.interacao._aplicar_pedido)
		await tudo.call()
		await get_tree().create_timer(0.3).timeout
	# o que eu mesmo bato, eu já ouvi
	await vai.call(onde["arvore"])
	j.selecionar(2)
	veio.clear()
	for k in 3:
		j.acoes.golpear({"bloco": onde["arvore"], "normal": Vector3i.ZERO, "objeto": Jogo.mundo.ocupados.get(onde["arvore"])}, j)
	await tudo.call()
	await get_tree().create_timer(0.4).timeout
	viu["meu"] = veio.duplicate()
	await vai.call(onde["graveto"])
	veio.clear()
	await pega.call(onde["graveto"])
	viu["peguei"] = veio.duplicate()
	await vai.call(onde["pagina"])
	await pega.call(onde["pagina"])
	viu["paginas"] = paginas
	Jogo.pausar(false)
	# a mesa abre aqui, e se fabrica nela
	await vai.call(onde["mesa"])
	j.alvo = {"bloco": onde["mesa"], "normal": Vector3i.ZERO, "objeto": Jogo.mundo.ocupados.get(onde["mesa"])}
	j.interacao.interagir(j)
	viu["mesas"] = mesas
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == ordem["receita"])[0]
	var disse := []
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: disse.append(motivo), CONNECT_ONE_SHOT)
	viu["fabricou"] = j.interacao.fabricar(receita)
	await _assentar()
	viu["ela_disse"] = disse
	viu["tem_dela"] = Jogo.inventario.contar(StringName(receita["saida"]))
	# agora quem hospeda bate perto e depois longe, e enche a minha mochila
	veio.clear()
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	viu["dele_perto"] = veio.duplicate()
	veio.clear()
	await ate(func() -> bool: return Jogo.inventario.contar(&"tabua") > 1500)
	viu["dele_longe"] = veio.duplicate()
	avisos.clear()
	await vai.call(onde["outro"])
	await pega.call(onde["outro"])
	viu["avisos"] = avisos
	p.free()

# Tenta a cama de quem já deitou, deita na sua, levanta, deita de novo e dorme até amanhecer.
func visita_e_dorme() -> void:
	var avisos := []
	Eventos.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	j.status.set_process(false)
	j.status.vida = 40.0
	await ate(func() -> bool: return avisos.any(func(s: String) -> bool: return s.contains("deitou")))
	await _usar_a_cama(ordem["minha"])
	viu["na_minha"] = j.dormindo
	await _usar_a_cama(ordem["dela"])
	await ate(func() -> bool: return Jogo.sono.apagou(), 20.0)
	viu["escuro"] = 0.0
	while Jogo.sono.apagou():
		viu["escuro"] = maxf(viu["escuro"], Jogo.sono.escuro())
		await get_tree().process_frame
	viu["claro"] = Jogo.sono.escuro()
	viu["em_pe"] = not j.dormindo
	viu["dia"] = Relogio.dia()
	viu["noite"] = Relogio.e_noite()
	viu["sarou"] = j.status.vida - 40.0
	viu["cama"] = "%d,%d,%d" % [Jogo.sono.cama.x, Jogo.sono.cama.y, Jogo.sono.cama.z]
	viu["avisos"] = avisos
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await _assentar()
	viu["tempo"] = Jogo.tempo
	viu["como"] = _como_esta()
	p.free()

# Deita, levanta quando mandam e fica acordada.
func visita_e_deita() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	Jogo.jogador.set_physics_process(false)
	await _usar_a_cama(ordem["dela"])
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	Jogo.sono.levantar(Jogo.jogador)
	await ate(func() -> bool: return false, 60.0)

func _usar_a_cama(celula: String) -> void:
	var n := celula.split(",")
	var c := Vector3i(int(n[0]), int(n[1]), int(n[2]))
	var j := Jogo.jogador
	var e := Jogo.construcao.em(c)
	j._pular_pra(e.position + Vector3(1.5, 0, 0))
	await get_tree().create_timer(0.4).timeout
	Pedidos.aplicar({"tipo": &"interagir", "quem": j, "item": j.mao(), "alvo": {"objeto": e}}, j.interacao._aplicar_pedido)
	await ate(func() -> bool: return Junto.pedidos.respondido == Junto.pedidos.ultimo)
	await get_tree().create_timer(0.3).timeout

# Fabrica com o que ganhou, veste, abre uma mesa, mente um pouco e segue uma missão só dela.
func visita_e_aprende() -> void:
	var avisos := []
	var acabaram := []
	Eventos.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	Eventos.objetivo_concluido.connect(func(id: String) -> void: acabaram.append(id))
	var p := await _montar()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	viu["dica_dele"] = Jogo.progressao.feito("dica:jornada")
	viu["seguia"] = Jogo.progressao.seguindo()
	await ate(func() -> bool: return Jogo.receitas.has("machado1") and Jogo.receitas.has("picareta1") and Jogo.inventario.contar(&"carvao_pedra") > 0)
	for qual: String in ["machado1", "picareta1"]:
		j.interacao.fabricar(Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == qual)[0])
	await _assentar()
	await ate(func() -> bool: return acabaram.has("ferramentas"))
	Eventos.estacao_aberta.emit(&"mason")
	Jogo.pausar(false)
	for mentira: String in ["matou:ogro", "vestiu:coisa_que_nao_existe", "dica:arco"]:
		Junto.jornada._fiz.rpc_id(1, mentira)
	Jogo.progressao.marcar("dica:arco")
	var outra := Dados.objetivos().filter(func(n: Dictionary) -> bool: return n["ramo"] != Caminhos.TRONCO and Caminhos.estado(n, Jogo.concluidos) == Caminhos.Estado.ABERTO)
	Jogo.progressao.seguir(outra[0]["id"] if not outra.is_empty() else "")
	viu["segue"] = Jogo.progressao.seguindo()
	await get_tree().create_timer(MochilasNaRede.CONTA_MS / 1000.0 + 0.5).timeout  # é de tanto em tanto que ela conta
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"assada") > 0)
	await get_tree().create_timer(0.5).timeout
	viu["acabaram"] = acabaram
	viu["avisos"] = avisos
	viu["jornada"] = _a_jornada()
	p.free()

# A da ilha, sem a ordem em que cada coisa foi anotada.
static func _a_jornada() -> Dictionary:
	var d: Dictionary = JSON.parse_string(JSON.stringify(JornadaNaRede._como_esta()))
	for nome: String in JornadaNaRede.LISTAS:
		d[nome].sort()
	return d

# Anda pra longe, marca um lugar, apaga outro, e manda uns pedidos tortos.
func visita_e_mapeia() -> void:
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	j._pular_pra(Vector3(215.5, Jogo.mundo.altura(215, 128), 128.5))
	await ate(func() -> bool: return Jogo.mapa.visto(215, 128) and Jogo.mapa.visto(45, 128))  # lá, e onde quem hospeda foi
	Jogo.mapa.criar(j, j.corpo.position, "Da Ana", 3)
	var buraco: Dictionary = Jogo.mapa.marcadores.filter(func(m: Dictionary) -> bool: return m["nome"] == "Buraco")[0]
	Jogo.mapa.apagar(j, buraco["id"])
	await _assentar()
	var tortos := [0]
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: tortos[0] += int(motivo != ""))
	for dados: Dictionary in [{"cor": "azul"}, {"lugar": Vector3(NAN, 0, 0), "nome": "x", "cor": 1}, {"nome": "x", "cor": 1}, {"lugar": Vector3(140, 40, 128), "nome": "x", "cor": 1, "id": 7}, {"lugar": Vector3(9, 9, 9)}]:
		Junto.pedidos.ultimo += 1
		Junto.pedidos._peco.rpc_id(1, Junto.pedidos.ultimo, {"tipo": &"marcador", "item": j.mao(), "como": &"mudar" if dados.size() == 1 and dados.has("lugar") else &"criar", "id": Jogo.mapa.marcadores[0]["id"], "dados": dados})
	await _assentar()
	viu["tortos"] = tortos[0]
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await ate(func() -> bool: return Jogo.mapa.marcadores.any(func(m: Dictionary) -> bool: return m["nome"] == "Base"), 5.0)
	viu["mapa"] = Jogo.mapa.salvar()
	p.free()

# Desmaia com a mochila aberta e um item no mouse, e depois acha o corpo de quem hospeda.
func visita_e_desmaia() -> void:
	var avisos := []
	Eventos.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	var p := await _com_a_mochila()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	var n: PackedStringArray = ordem["onde_cai"].split(",")
	var ali := Vector3(int(n[0]) + 0.5, int(n[1]), int(n[2]) + 0.5)
	j._pular_pra(ali)
	await get_tree().create_timer(0.5).timeout
	p.mochila.abrir()
	j.interacao.arrumar(&"clique", Jogo.inventario.slots.find_custom(func(s: Variant) -> bool: return s != null and s["id"] == &"madeira"))
	var na_mao: bool = Jogo.inventario.preso != null
	var tempo := Jogo.tempo
	j.status.vida = 0.0
	await get_tree().create_timer(0.5).timeout
	viu["fechou"] = na_mao and not p.mochila.visible and not Jogo.pausado
	viu["andava"] = Jogo.tempo > tempo
	viu["acordou_longe"] = j.corpo.position.distance_to(ali) > 5.0
	viu["vida"] = roundf(j.status.vida)
	await ate(func() -> bool: return Jogo.caidos.lista.size() == 1)
	viu["meu"] = Jogo.caidos.lista[0].texto_acao()
	_pronto()
	await ate(func() -> bool: return Jogo.caidos.lista.size() == 1 and Jogo.caidos.lista[0].de != "")
	var c: Caido = Jogo.caidos.lista[0]
	viu["dele"] = c.texto_acao()
	j._pular_pra(c.position + Vector3(1.0, 0, 0))
	await get_tree().create_timer(0.5).timeout
	Pedidos.aplicar({"tipo": &"interagir", "alvo": {"objeto": c}, "item": j.mao(), "quem": j}, j.interacao._aplicar_pedido)
	viu["sumiu"] = await ate(func() -> bool: return Jogo.caidos.lista.is_empty(), 10.0)
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0)
	await _assentar()
	viu["tem"] = {"madeira": Jogo.inventario.contar(&"madeira"), "cobre": Jogo.inventario.contar(&"cobre"), "pedra": Jogo.inventario.contar(&"pedra"), "machado2": Jogo.inventario.contar(&"machado2")}
	viu["avisos"] = avisos
	p.free()

# Cumprem uma missão com ela na ilha: ela pega o seu, tenta de novo sem esperar a resposta, e vai embora com outro por pegar.
func visita_e_resgata() -> void:
	var festejou := []
	var ja_esperava := [false]
	Eventos.objetivo_concluido.connect(func(id: String) -> void:
		festejou.append(id)
		ja_esperava[0] = Jogo.progressao.esperam().has(id))
	var p := await _montar()
	if p == null:
		return
	var j := Jogo.jogador
	j.set_physics_process(false)
	var respostas := []
	Junto.pedidos.respondeu.connect(func(_n: int, motivo: String) -> void: respostas.append(motivo))
	await ate(func() -> bool: return not festejou.is_empty())
	viu["ja_esperava"] = ja_esperava[0]
	for vez: String in ["ferramentas", "ferramentas", "matar o ogro"]:
		j.interacao.resgatar(vez)
	await _assentar()
	await ate(func() -> bool: return Jogo.progressao.esperam().is_empty())
	viu["festejou"] = festejou.duplicate()
	viu["respostas"] = respostas
	viu["depois"] = Jogo.progressao.esperam()
	viu["madeira"] = Jogo.inventario.contar(&"madeira")
	_pronto()
	await ate(func() -> bool: return Jogo.inventario.contar(&"carvao_pedra") > 0 and not Jogo.progressao.esperam().is_empty())
	viu["no_fim"] = Jogo.progressao.esperam()
	p.free()

# O que está fincado na ilha, sem a ordem nem a hora em que cada coisa foi anotada.
static func _como_esta() -> Dictionary:
	var o: Dictionary = Jogo.objetos.salvar()
	var ordena := func(lista: Array) -> Array:
		var textos := lista.map(func(x: Variant) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(x))))
		textos.sort()
		return textos
	return {"removidos": ordena.call(o["removidos"].map(func(par: Array) -> int: return par[0])), "frutas": ordena.call(o["frutas"].map(func(par: Array) -> Array: return [par[0], snappedf(par[1], 0.01)])),
		"feridos": ordena.call(Jogo.objetos.feridos().map(func(par: Array) -> Array: return [par[0], snappedf(par[1], 0.01)])),
		"construcoes": ordena.call(Jogo.construcao.salvar()["lista"]), "pomar": ordena.call(Jogo.pomar.salvar()["lista"])}

# Abre a ilha, espera alguém entrar e fica mais um pouco; quem manda parar antes é quem chamou, matando.
func hospeda() -> void:
	Junto.hospedar(int(ordem["porta"]))
	await ate(func() -> bool: return Junto.gente.size() == 2, 60.0)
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
