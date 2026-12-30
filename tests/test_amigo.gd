extends RefCounted
# O amigo na tela: liso com a rede ruim, no lugar certo, com a roupa e o golpe dele, e sem tocar em nada da ilha.

const Dois := preload("res://tests/dois_jogos.gd")
const Q := 1.0 / 60.0

func _abrir() -> Principal:
	Junto.sair()
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _amigo(p: Principal) -> Amigo:
	var a := Amigo.new()
	a.montar(Jogo.mundo)
	p.add_child(a)
	a.set_process(false)
	return a

func _pacote(t: int, onde: Vector3, com := {}) -> Dictionary:
	return {"t": t, "p": onde, "g": 0.0, "b": Amigo.ANDA | Amigo.CORRE, "v": 100, "q": 0, "m": Vector2.ZERO}.merged(com, true)

# Corre reto a 7 m/s, com 40 ms de atraso que varia, um em cada sete perdido, e um buraco de 300 ms no meio.
func test_rede_ruim_nao_faz_ele_tremer() -> bool:
	var p := _abrir()
	var a := _amigo(p)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	var no_ar: Array = []
	for k in 90:
		var t := 1000 + k * 66
		if sorte.randf() < 1.0 / 7.0 or t > 3500 and t < 3800:
			continue
		no_ar.append([t + 40 + sorte.randi_range(0, 60), _pacote(t, Vector3(100.0 + t * 0.007, 50, 100))])
	var antes := Vector3.INF
	var maior := 0.0
	var volta := 0.0
	var parados := 0
	for q in 330:
		var agora := 1000 + int(q * 1000.0 / 60.0)
		for x: Array in no_ar.duplicate():
			if x[0] <= agora:
				a.chegou(x[1], agora)
				no_ar.erase(x)
		a.passar(Q, agora)
		if antes != Vector3.INF and a.visible and agora > 1400:
			var passo := a.corpo.position.x - antes.x
			maior = maxf(maior, passo)
			volta = minf(volta, passo)
			parados += int(passo < 0.02)
		antes = a.corpo.position if a.visible else Vector3.INF
	var certo := [maior < 0.36, volta > -0.01, parados < 22]  # 0,117 é o passo de quem corre; o buraco sozinho são uns 11 quadros
	if certo.has(false):
		print("tremida: ", certo, " maior ", maior, " volta ", volta, " parados ", parados)
	_fechar(p)
	return not certo.has(false)

func test_portal_aparece_la_sem_deslizar() -> bool:
	var p := _abrir()
	var a := _amigo(p)
	for k in 20:
		a.chegou(_pacote(1000 + k * 66, Vector3(100, 50, 100) if k < 10 else Vector3(180, 50, 60)), 1000 + k * 66)
	var vistos := {}
	for q in 80:
		a.passar(Q, 1200 + q * 16)
		vistos[a.corpo.position.x] = true
	_fechar(p)
	return vistos.keys() == [100.0, 180.0]

# Os relógios dos dois aparelhos não andam iguais: depois de uma hora ele continua liso, sem ficar sem pacote.
func test_relogio_torto_nao_acumula() -> bool:
	var p := _abrir()
	var a := _amigo(p)
	for ppm: float in [100.0, -100.0]:
		a._pacotes.clear()
		var agora := 0.0
		for k in 50000:
			agora = k * 66.0 * (1.0 + ppm / 1000000.0)
			a.chegou(_pacote(k * 66 + 1, Vector3(k, 50, 0)), int(agora) + 9000)
		var x: float = a.lugar(int(agora) + 9000)["p"].x
		if absf(x - (49999.0 - Amigo.ATRASO_MS / 66.0)) > 1.0:
			print("relógio: ", ppm, " ficou em ", x)
			_fechar(p)
			return false
	_fechar(p)
	return true

func test_pacote_torto_ou_velho_nao_entra() -> bool:
	var p := _abrir()
	var a := _amigo(p)
	a.chegou(_pacote(1000, Vector3.ONE), 1000)
	for torto: Dictionary in [{}, _pacote(900, Vector3.ONE), _pacote(1100, Vector3.INF), _pacote(1100, Vector3.ONE, {"g": NAN}), _pacote(1100, Vector3.ONE, {"p": "x"}), _pacote(1100, Vector3.ONE, {"b": 1.5})]:
		a.chegou(torto, 1100)
	var certo := [a._pacotes.size() == 1]
	# o que vem do lado também pode vir torto, e só não faz nada
	a.chegou(_pacote(1200, Vector3.ONE, {"golpe": [1, "nada", 99, 0.4], "rola": "x", "arco": [1], "defesa": [1, 77], "barco": 9, "veio": 3}), 1200)
	a.passar(Q, 1400)
	a.vestir_como({"mao": "coisa que não existe", "segunda": "", "casaco": false, "veste": {"armadura": "também não", "x": 3}})
	certo.append(a.mao() == &"" and not a.golpe.ativo() and a.barco == null)
	_fechar(p)
	return not certo.has(false)

func test_a_pose_e_a_roupa_sao_as_dele() -> bool:
	var p := _abrir()
	var eu := Jogo.jogador
	var a := _amigo(p)
	eu.inventario.slots[0] = {"id": &"espada_ferro", "n": 1}
	eu.inventario.slots[Inventario.SEGUNDA] = {"id": &"tocha", "n": 1}
	eu.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_ferro", "n": 1}
	eu.selecionar(0)
	var minha := Jogo.inventario.salvar()
	a.vestir_como(JSON.parse_string(JSON.stringify(Amigo.vestido_de(eu))))
	var certo := [a.boneco.ferramenta.mesh == Modelos.item(&"espada_ferro"), a.boneco.vestes.id == &"armadura_ferro", a.alumia()]
	eu.golpe.comecar(&"espada_ferro", null)
	eu.status.vida = 62.0
	a.chegou(Amigo.retratar(eu), 5000)
	a.passar(Q, 5200)
	certo.append(a.golpe.ativo() and a.golpe.jeito == eu.golpe.jeito and a.status.vida == 62.0)
	certo.append(a.corpo.position.is_equal_approx(eu.corpo.position))
	for i in 80:
		a.passar(Q, 5200 + i * 16)
	certo.append(not a.golpe.ativo())
	# não entra no save, nem na minha mochila
	certo.append(not a.is_in_group("persistente") and not a.status.is_in_group("persistente") and Jogo.jogador == eu)
	certo.append(Jogo.inventario.salvar() == minha and p.get_viewport().get_camera_3d() == eu.camera_rig.camera)
	if certo.has(false):
		print("pose: ", certo)
	_fechar(p)
	return not certo.has(false)

func test_a_plaquinha_segue_a_cabeca_e_some_quando_deve() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var a := _amigo(p)
	a.nome = "Ana"
	j.camera_rig._yaw = 0.0
	await Engine.get_main_loop().process_frame
	var camera := j.camera_rig.camera
	var frente := -camera.global_basis.z
	var poe := func(metros: float, vida := 80) -> Dictionary:
		a._pacotes.clear()
		a.chegou(_pacote(1000, camera.global_position + frente * metros - Vector3.UP * 1.6, {"v": vida}), 1000)
		a.passar(Q, 1200)
		return NomeDoAmigo.medir(a, camera)
	var perto: Dictionary = poe.call(6.0)
	var longe: Dictionary = poe.call(38.0, 20)
	var certo := [perto.get("nome") == "Ana" and perto.get("vida") == 80.0 and perto.get("tamanho") == 1.0, longe.get("vida") == 20.0 and longe.get("tamanho", 1.0) < 0.7]
	certo.append(absf(perto["onde"].x - p.get_viewport().get_visible_rect().size.x / 2.0) < 30.0 and perto["onde"].y < longe["onde"].y)
	certo.append((poe.call(90.0) as Dictionary).is_empty() and (poe.call(-5.0) as Dictionary).is_empty())
	# com um menu aberto, nenhuma
	poe.call(6.0)
	Junto.corpos.amigos[7] = a
	var placas: NomeDoAmigo = p.find_children("*", "NomeDoAmigo", true, false)[0]
	placas._process(Q)
	certo.append(placas.na_tela.size() == 1)
	Jogo.pausado = true
	placas._process(Q)
	certo.append(placas.na_tela.is_empty())
	Jogo.pausado = false
	Junto.corpos.amigos.clear()
	if certo.has(false):
		print("plaquinha: ", certo, perto, longe)
	_fechar(p)
	return not certo.has(false)

# Dois jogos: cada um vê o outro onde ele está, com a roupa dele, e ele some quando sai.
func test_um_ve_o_outro_andar() -> bool:
	var dois := Dois.new()
	var p := _abrir()
	var j := Jogo.jogador
	j.inventario.slots[0] = {"id": &"picareta2", "n": 1}
	j.selecionar(0)
	var certo := [dois.hospedar()]
	Jogo.visitantes.de("ana")["mochila"].slots[0] = {"id": &"espada_cobre", "n": 1}  # ela já veio, e deixou a espada aqui
	dois.abrir("visita_e_anda", {"nome": "Ana", "numero": "ana", "fica": 1.5})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	var de := Vector3.INF
	var andou := 0.0
	var mao: StringName = &""
	while Junto.corpos.amigos.size() == 1 and dois.rodando():
		var a: Amigo = Junto.corpos.amigos.values()[0]
		j._pular_pra(j.corpo.position)
		if a.visible:
			de = a.corpo.position if de == Vector3.INF else de
			andou = maxf(andou, de.distance_to(a.corpo.position))
			mao = a.mao()
		OS.delay_msec(4)
		await Engine.get_main_loop().process_frame
	var dele: Dictionary = await dois.contou()
	certo.append(andou > 3.0 and mao == &"espada_cobre")
	certo.append(dele.get("viu_amigo") == 1.0 and dele.get("mao_dele") == "picareta2" and dele.get("nome_dele") == Junto.meu_nome() and dele.get("erro", 99.0) < 1.0)
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.is_empty()))
	if certo.has(false):
		print("andar: ", certo, " andou ", andou, " mão ", mao, " ", dele.keys(), " ", dele.get("viu_amigo"), dele.get("mao_dele"), dele.get("erro"), dele.get("acabou"))
	dois.fechar()
	_fechar(p)
	return not certo.has(false)
