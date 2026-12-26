extends RefCounted
# O barco (L57): sai cedo no jogo, só anda na água, leva e deixa em terra, fica onde parou e vai no save. E o mar aberto não se atravessa a nado.

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	Salvar.caminho = "user://barco_%d.json" % OS.get_process_id()
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	for fim: String in [".json", ".tmp"]:
		var a := Salvar.caminho.get_basename() + fim
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Jogo.semente = 0
	Jogo.tempo = 0.0

# A praia pra leste: a última coluna de terra andando do meio da ilha.
func _praia() -> int:
	var x := 254
	while Jogo.mundo.bloco(Vector3i(x, 32, 128)) == Mundo.Bloco.AGUA or Jogo.mundo.altura(x, 128) < 33:
		x -= 1
	return x

func _remar(p: Principal, pra: Vector3, segundos: float) -> void:
	for k in int(segundos * 60):
		p.jogador.barco.remar(pra, 1.0 / 60.0)
		p.jogador.corpo.position = p.jogador.barco.assento()

func test_se_faz_cedo_e_custa_menos_que_uma_ponte() -> bool:
	var r: Dictionary = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["id"] == "barco")[0]
	var madeira: int = r["custo"]["madeira"]
	return _certo([r["estacao"] == "", r["requer_objetivo"] == "", r["custo"].keys().all(func(id: String) -> bool: return id in ["madeira", "cipo"]), madeira <= 12, Dados.icone(&"barco") != null])

func test_vai_na_agua_e_so_nela() -> bool:
	var p := _abrir()
	var j := p.jogador
	var x := _praia()
	j.inventario.slots[0] = {"id": &"barco", "n": 2}
	j.selecionado = 0
	Eventos.inventario_mudou.emit()
	j.corpo.position = Vector3(128.5, Jogo.mundo.altura(128, 128), 128.5)
	var certo := [j.acoes.colocar({}, j) != "", Jogo.barcos.lista.is_empty(), j.inventario.contar(&"barco") == 2]
	j.corpo.position = Vector3(x + 0.5, Jogo.mundo.altura(x, 128), 128.5)
	j.camera_rig._yaw = -PI / 2.0  # pra leste, pro mar
	certo.append_array([j.acoes.colocar({}, j) == "", Jogo.barcos.lista.size() == 1, j.inventario.contar(&"barco") == 1])
	var b: Barco = Jogo.barcos.lista[0]
	certo.append_array([Jogo.mundo.bloco(Vector3i(floori(b.position.x), 32, floori(b.position.z))) == Mundo.Bloco.AGUA, j.interacao.alvo() == b])
	j.interacao.interagir()
	certo.append(j.barco == b)
	_remar(p, Vector3.LEFT, 6.0)  # contra a praia: encosta e não sobe
	certo.append(Jogo.mundo.bloco(Vector3i(floori(b.position.x), 32, floori(b.position.z))) == Mundo.Bloco.AGUA)
	j.interacao.interagir()
	certo.append_array([j.barco == null, Jogo.mundo.solido(Vector3i(j.corpo.position.floor()) + Vector3i.DOWN), not Jogo.mundo.barra(Vector3i(j.corpo.position.floor()))])
	certo.append(Jogo.barcos.lista == [b] and is_instance_valid(b))
	_fechar(p)
	return _certo(certo)

func test_atravessa_nao_deixa_descer_no_fundo_e_fica_onde_parou() -> bool:
	var p := _abrir()
	var j := p.jogador
	var b := Jogo.barcos.por(Vector2(_praia() + 4, 128.5), 0.0)
	j.corpo.position = b.position
	j.embarcar(b)
	_remar(p, Vector3.RIGHT, 12.0)
	var certo := [b.position.x > 310.0, j.corpo.position.distance_to(b.position) < 2.0]
	j.interacao.interagir()
	certo.append(j.barco == b)  # aqui é fundo
	# uma terra de mentira no caminho
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in range(26, 34):
				Jogo.mundo.definir_bloco(Vector3i(floori(b.position.x) + 8 + x, y, floori(b.position.z) + z), Mundo.Bloco.TERRA)
	_remar(p, Vector3.RIGHT, 4.0)
	j.interacao.interagir()
	certo.append_array([j.barco == null, j.corpo.position.y >= 34.0])
	var onde := b.position
	# salva com ele parado lá, e reabre
	certo.append(Salvar.salvar() == OK)
	var gravado: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Salvar.caminho))
	certo.append(int(gravado["versao"]) == Salvar.COM_MAR)
	Jogo.barcos.carregar({})
	certo.append_array([Jogo.barcos.lista.is_empty(), Salvar.carregar(), Jogo.barcos.lista.size() == 1, Jogo.barcos.lista[0].position.distance_to(onde) < 0.01, j.barco == null])
	_fechar(p)
	return _certo(certo)

func test_salva_com_gente_dentro() -> bool:
	var p := _abrir()
	var j := p.jogador
	j.embarcar(Jogo.barcos.por(Vector2(400.5, 400.5), 1.0))
	Jogo.barcos.por(Vector2(300.5, 400.5), 0.0)
	Salvar.salvar()
	j.renascer()  # desmaiou: acorda em casa, e o barco fica
	var certo := [j.barco == null, Jogo.barcos.lista.size() == 2, j.corpo.position.distance_to(Jogo.mundo.comeco()) < 1.0, Salvar.carregar()]
	certo.append_array([j.barco != null, Jogo.barcos.lista.size() == 2])
	certo.append(j.barco != null and Vector2(j.barco.position.x, j.barco.position.z).distance_to(Vector2(400.5, 400.5)) < 0.01)
	_fechar(p)
	return _certo(certo)

# Só com barco parado longe a partida deixa de abrir no jogo de antes.
func test_o_save_sabe_que_ele_esta_fora_de_casa() -> bool:
	var em_casa := {"barcos": {"lista": [[250.0, 128.0, 0.0]], "a_bordo": -1}}
	var fora := {"barcos": {"lista": [[250.0, 128.0, 0.0], [300.0, 128.0, 0.0]], "a_bordo": -1}}
	return _certo([not Salvar._saiu_de_casa(em_casa), Salvar._saiu_de_casa(fora), not Salvar._saiu_de_casa({})])

# A nado se cansa e se afoga antes da ilha mais perto; e quem para de nadar não afunda.
func test_nadar_no_mar_aberto_nao_chega_longe() -> bool:
	var p := _abrir()
	var j := p.jogador
	j.corpo.position = Vector3(300.5, 32.0, 128.5)
	for k in 60:
		j.corpo.mover(Vector3.ZERO, 1.0 / 60.0)
	var certo := [absf(j.corpo.position.y - Nado.BOIA) < 0.4]
	var de := j.corpo.position.x
	var passou := 0.0
	while j.status.vida > 0.0 and passou < 120.0:
		j.corpo.mover(Vector3.RIGHT * Nado.passar(j, 7.0, 1.0 / 60.0), 1.0 / 60.0)
		passou += 1.0 / 60.0
	certo.append_array([j.status.vida <= 0.0, j.corpo.position.x - de > 15.0, j.corpo.position.x - de < 55.0])
	# e na beira da praia, onde dá pé, nada disso
	j.status.vida = 100.0
	j.estamina = 5.0
	j.corpo.position = Vector3(254.5, 32.0, 128.5)
	certo.append_array([is_equal_approx(Nado.passar(j, 7.0, 0.1), 7.0), j.estamina == 5.0])
	_fechar(p)
	return _certo(certo)

# Com alguma coisa atrás dele: olhando pro barco se entra nele; olhando por cima, se pega a coisa.
func test_o_barco_na_mira_ganha_do_que_esta_atras() -> bool:
	var p := _abrir()
	var j := p.jogador
	j.corpo.position = Vector3(300.8, 33.0, 128.5)
	var b := Jogo.barcos.por(Vector2(302.2, 128.5), 0.0)
	Jogo.construcao.colocar(&"bau", Vector3i(303, 33, 128), 0)
	var bau := Jogo.construcao.em(Vector3i(303, 33, 128))
	j.alvo = {"bloco": Vector3i(303, 33, 128), "normal": Vector3i.ZERO, "objeto": bau}
	var olho := j.corpo.position + Jogador.OLHOS
	j.raio = {"origem": olho, "dir": (b.position + Vector3.UP * 0.4 - olho).normalized(), "ate": 9.0}
	var certo := [bau.texto_acao() != "", j.interacao.alvo() == b]
	j.raio = {"origem": olho, "dir": Vector3(1, 0.05, 0).normalized(), "ate": 9.0}
	certo.append(j.interacao.alvo() == bau)
	j.alvo = {}
	certo.append(j.interacao.alvo() == b)
	_fechar(p)
	return _certo(certo)

# De qualquer ponto da costa em que dê pra pôr o barco, dá pra entrar nele.
func test_sempre_se_alcanca_o_barco_que_se_pos() -> bool:
	var p := _abrir()
	var j := p.jogador
	j.selecionado = 0
	var certo := []
	var pos := 0
	for k in 48:
		var rumo := Vector2.from_angle(k * TAU / 48.0)
		var r := 127.0
		while r > 80.0 and Jogo.mundo.altura(floori(128.5 + rumo.x * r), floori(128.5 + rumo.y * r)) < 33:
			r -= 0.5
		var c := Vector2i(floori(128.5 + rumo.x * r), floori(128.5 + rumo.y * r))
		j.corpo.position = Vector3(c.x + 0.5, Jogo.mundo.altura(c.x, c.y), c.y + 0.5)
		j.camera_rig._yaw = atan2(-rumo.x, -rumo.y)
		j.alvo = {}
		for sobe: float in [-1.2, -0.8, -0.4]:
			var olho := j.corpo.position + Jogador.OLHOS
			j.raio = {"origem": olho, "dir": Vector3(rumo.x * cos(sobe), sin(sobe), rumo.y * cos(sobe)), "ate": 9.0}
			j.inventario.slots[0] = {"id": &"barco", "n": 1}
			Eventos.inventario_mudou.emit()
			if j.acoes.colocar({}, j) == "" and not Jogo.barcos.lista.is_empty():
				pos += 1
				certo.append(j.interacao.alvo() == Jogo.barcos.lista[0])
			Jogo.barcos.carregar({})
	certo.append(pos > 100)
	if certo.has(false):
		print("   pôs ", pos, " vezes")
	_fechar(p)
	return certo.count(false) == 0
