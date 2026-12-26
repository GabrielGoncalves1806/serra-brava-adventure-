extends RefCounted
# Quem desmaia deixa o corpo no lugar, com metade de cada pilha dentro (D137 e D138 do plano, tarefa L72). Nada se perde, em lugar nenhum.

const TINHA := {&"madeira": 41, &"pedra": 7, &"lingote_ferro": 20, &"fruta": 1, &"espada_ferro": 1, &"escudo_madeira": 1, &"casaco": 1, &"tocha": 5}

var p: Principal
var j: Jogador
var avisos: Array[String] = []

func _ouvir(texto: String) -> void:
	avisos.append(texto)

func _abrir() -> void:
	Jogo.semente = 777
	Jogo.tempo = 60.0
	Salvar.caminho = "user://caido_%d.json" % OS.get_process_id()
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	j = p.jogador
	avisos.clear()
	Eventos.aviso.connect(_ouvir)

func _fechar() -> void:
	Eventos.aviso.disconnect(_ouvir)
	p.free()
	for fim: String in [".json", ".tmp"]:
		var a := Salvar.caminho.get_basename() + fim
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _diz(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo, avisos)
	return not certo.has(false)

func _encher() -> void:
	for i in j.inventario.slots.size():
		j.inventario.slots[i] = null
	for id: StringName in [&"madeira", &"pedra", &"lingote_ferro", &"fruta", &"espada_ferro"]:
		j.inventario.adicionar(id, TINHA[id])
	j.inventario.slots[Inventario.CASACO] = {"id": &"casaco", "n": 1}
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"tocha", "n": 5}
	j.inventario.adicionar(&"escudo_madeira", 1)

# Tudo o que existe: nele, nos corpos e no chão.
func _soma() -> Dictionary:
	var tudo := {}
	for s: Variant in j.inventario.slots:
		if s != null:
			tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	for c: Caido in Jogo.caidos.lista:
		for s: Dictionary in c.tem:
			tudo[s["id"]] = tudo.get(s["id"], 0) + s["n"]
	for d in Jogo.drops.lista():
		tudo[d.id] = tudo.get(d.id, 0) + d.n
	return tudo

func _desmaiar(onde: Vector3) -> Caido:
	j._pular_pra(onde)
	j.status.vida = 0.0
	j.renascer()
	return Jogo.caidos.lista.back()

# Vai até perto dele como quem anda ou nada, e aperta o E.
func _buscar(c: Caido, de: Vector3) -> void:
	j._pular_pra(de)
	j.alvo = {}
	j.raio = {"origem": de + Jogador.OLHOS, "dir": (c.position - de - Jogador.OLHOS).normalized(), "ate": 9.0}
	if j.interacao.alvo() == c:
		j.interacao.interagir()

func _limpar(c: Vector3i, raio: int, alto: int) -> void:
	for x in range(-raio, raio + 1):
		for z in range(-raio, raio + 1):
			for y in alto:
				var o: ObjetoMundo = Jogo.mundo.ocupados.get(c + Vector3i(x, y, z))
				if o != null:
					o.destruido.emit(o)
					o.arrancar()
				Jogo.mundo.definir_bloco(c + Vector3i(x, y, z), Mundo.Bloco.AR)
			Jogo.mundo.definir_bloco(c + Vector3i(x, -1, z), Mundo.Bloco.PEDRA)

func test_metade_fica_no_corpo_e_um_toque_pega_tudo() -> bool:
	_abrir()
	_encher()
	var onde := Vector3(150.5, Jogo.mundo.altura(150, 128), 128.5)
	var c := _desmaiar(onde)
	var dentro := {}
	for s: Dictionary in c.tem:
		dentro[s["id"]] = s["n"]
	var certo := [Jogo.caidos.lista.size() == 1, dentro == {&"madeira": 20, &"pedra": 3, &"lingote_ferro": 10, &"tocha": 2}, c.casaco,
		_soma() == TINHA, Jogo.drops.lista().is_empty(), c.position.distance_to(onde) < 3.0, avisos.back().contains(" m, pro ")]
	_buscar(c, onde)
	certo.append_array([Jogo.caidos.lista.is_empty(), _soma() == TINHA, Jogo.caidos.marcas().is_empty()])
	# sem nada pra deixar, não fica corpo
	for i in j.inventario.slots.size():
		j.inventario.slots[i] = null
	j.renascer()
	certo.append(Jogo.caidos.lista.is_empty())
	_fechar()
	return _diz(certo)

func test_mochila_cheia_deixa_o_resto_e_dois_corpos_ficam() -> bool:
	_abrir()
	_encher()
	var a := Vector3(150.5, Jogo.mundo.altura(150, 128), 128.5)
	var b := Vector3(100.5, Jogo.mundo.altura(100, 128), 128.5)
	_desmaiar(a)
	_desmaiar(b)
	var certo := [Jogo.caidos.lista.size() == 2, Jogo.caidos.marcas().size() == 2, _soma() == TINHA]
	# o save leva os dois
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Jogo.caidos.salvar()))
	Jogo.caidos.carregar({})  # partida de antes disto
	certo.append(Jogo.caidos.lista.is_empty())
	Jogo.caidos.carregar(guardado)
	certo.append_array([Jogo.caidos.lista.size() == 2, _soma() == TINHA, Jogo.caidos.lista[0].casaco, Jogo.caidos.lista[0].position.distance_to(a) < 3.0])
	# mochila tomada: só cabe onde já tem do mesmo
	for i in Inventario.TAMANHO:
		if j.inventario.slots[i] == null or j.inventario.slots[i]["id"] == &"madeira":
			j.inventario.slots[i] = {"id": &"terra", "n": 99}
	var antes := _soma()
	var c: Caido = Jogo.caidos.lista[0]
	_buscar(c, a)
	certo.append_array([Jogo.caidos.lista.size() == 2, _soma() == antes, c.tem.any(func(s: Dictionary) -> bool: return s["id"] == &"madeira" and s["n"] == 20), avisos.back().contains("cheia")])
	j.inventario.slots[0] = null
	antes = _soma()
	_buscar(c, a)
	certo.append_array([_soma() == antes, j.inventario.contar(&"madeira") == 20])
	_fechar()
	return _diz(certo)

func test_no_mar_boia_e_se_alcanca_nadando_ou_do_barco() -> bool:
	_abrir()
	_encher()
	var onde := Vector3(330.5, Nado.BOIA, 128.5)
	var c := _desmaiar(onde)
	var certo := [Jogo.mundo.mar_aberto(onde), absf(c.position.y - Mundo.NIVEL_AGUA) < 1.0, _soma() == TINHA]
	_buscar(c, onde + Vector3(1.5, 0, 0))
	certo.append_array([Jogo.caidos.lista.is_empty(), _soma() == TINHA])
	# remando: o corpo fica na água, do lado do barco, e de dentro dele se pega
	var b := Jogo.barcos.por(Vector2(330.5, 128.5), 0.0)
	j.embarcar(b)
	j.status.vida = 0.0
	j.renascer()
	c = Jogo.caidos.lista.back()
	certo.append_array([j.barco == null, _soma() == TINHA, Vector2(c.position.x, c.position.z).distance_to(Vector2(330.5, 128.5)) > 1.4, absf(c.position.y - Mundo.NIVEL_AGUA) < 1.0])
	j.embarcar(b)
	certo.append(j.interacao.alvo() == c)
	j.interacao.interagir()
	certo.append_array([Jogo.caidos.lista.is_empty(), j.barco == b, _soma() == TINHA])
	_fechar()
	return _diz(certo)

# No ar, na beirada, na caverna fechada, com água até o teto, em cima da cama.
func test_lugar_dificil_fica_ao_alcance() -> bool:
	_abrir()
	var m := Jogo.mundo
	var certo := []
	var alto := Vector3i(160, m.altura(160, 128) + 8, 128)
	_limpar(alto, 2, 5)
	_encher()
	var c := _desmaiar(Vector3(alto) + Vector3(2.9, 0, 0.5))  # um pé na beirada
	certo.append_array([c.position.y == alto.y, c.position.x < alto.x + 3.0, _soma() == TINHA])
	_buscar(c, Vector3(alto) + Vector3(0.5, 0, 0.5))
	certo.append(Jogo.caidos.lista.is_empty())
	c = _desmaiar(Vector3(alto) + Vector3(6.5, 6, 0.5))  # despencando
	certo.append(c.position.y < alto.y and m.barra(Vector3i(c.position.floor()) + Vector3i.DOWN))
	_buscar(c, c.position)
	certo.append(Jogo.caidos.lista.is_empty())
	# uma sala fechada embaixo da terra, seca e depois cheia d'água
	var sala := Vector3i(150, 14, 128)
	for vez in 2:
		for x in range(-3, 4):
			for z in range(-3, 4):
				for y in range(-1, 5):
					var parede: bool = absi(x) == 3 or absi(z) == 3 or y in [-1, 4]
					m.definir_bloco(sala + Vector3i(x, y, z), Mundo.Bloco.PEDRA if parede else (Mundo.Bloco.AGUA if vez == 1 else Mundo.Bloco.AR))
		c = _desmaiar(Vector3(sala) + Vector3(0.5, 0, 0.5))
		certo.append_array([c.position.y >= sala.y and c.position.y < sala.y + 4, not m.solido(Vector3i(c.position.floor())), absf(c.position.x - sala.x - 0.5) < 2.5])
		_buscar(c, Vector3(sala) + Vector3(0.5, 1.0 * vez, 0.5))
		certo.append_array([Jogo.caidos.lista.is_empty(), _soma() == TINHA])
	# em cima da cama, e a cama continua servindo
	_limpar(alto, 3, 5)
	Jogo.construcao.colocar(&"cama", alto, 0)
	c = _desmaiar(Vector3(alto) + Vector3(0.5, 1, 0.5))
	certo.append_array([c.position.y >= alto.y, not m.barra(Vector3i(c.position.floor())), _soma() == TINHA])
	# tapado depois, ele sai de dentro do bloco; tirado o chão, ele desce
	for x in range(-1, 2):
		for z in range(-1, 2):
			m.definir_bloco(Vector3i(c.position.floor()) + Vector3i(x, 0, z), Mundo.Bloco.PEDRA)
	c.conferir()
	certo.append(not m.barra(Vector3i(c.position.floor())))
	_buscar(c, c.position)
	certo.append_array([Jogo.caidos.lista.is_empty(), _soma() == TINHA])
	_fechar()
	return _diz(certo)

func test_em_outra_ilha_vai_e_volta_no_save() -> bool:
	_abrir()
	_encher()
	Jogo.arquipelago.garantir("farol")
	var centro: Vector2 = Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "farol")[0]["centro"]
	var onde := Vector3(floorf(centro.x) + 6.5, 0, floorf(centro.y) + 6.5)
	onde.y = Jogo.mundo.altura(floori(onde.x), floori(onde.z))
	var c := _desmaiar(onde)
	var era := c.position
	var certo := [Ilhas.em(c.position).get("id") == "farol", _soma() == TINHA, avisos.back().contains("Farol"), Salvar.salvar() == OK,
		Salvar.fora_de_casa({"caidos": Jogo.caidos.salvar()}).size() == 1]
	# abre do zero: só o corpo está lá, e a ilha tem que vir com ele
	p.free()
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	certo.append_array([Jogo.arquipelago.prontas.has("farol"), Jogo.caidos.lista.size() == 1, _soma() == TINHA])
	c = Jogo.caidos.lista[0]
	c.conferir()
	certo.append(c.position.distance_to(era) < 0.01)
	_fechar()
	return _diz(certo)

# O que está na mira ganha do corpo que só está perto; o corpo na mira ganha do que está atrás. Quem está longe não pega.
func test_nao_atrapalha_o_que_esta_em_volta() -> bool:
	_abrir()
	_encher()
	var chao := Vector3i(160, Jogo.mundo.altura(160, 128) + 8, 128)
	_limpar(chao, 5, 5)
	var c := _desmaiar(Vector3(chao) + Vector3(0.5, 0, 0.5))
	Jogo.construcao.colocar(&"bau", chao + Vector3i(3, 0, 0), 0)
	var bau := Jogo.construcao.em(chao + Vector3i(3, 0, 0))
	j._pular_pra(Vector3(chao) + Vector3(2.5, 0, 1.5))
	var olho := j.corpo.position + Jogador.OLHOS
	j.alvo = {"bloco": bau.celula, "normal": Vector3i.ZERO, "objeto": bau}
	j.raio = {"origem": olho, "dir": (bau.position + Vector3.UP * 0.5 - olho).normalized(), "ate": 9.0}
	var certo := [j.interacao.alvo() == bau]
	j.raio["dir"] = (c.position + Vector3.UP * 0.2 - olho).normalized()
	certo.append(j.interacao.alvo() == c)
	j.alvo = {}
	j.raio["dir"] = Vector3.UP
	certo.append(j.interacao.alvo() == c)
	j._pular_pra(Vector3(chao) + Vector3(-4.5, 0, 0.5))
	certo.append_array([j.interacao.alvo() == null, Jogo.mundo.ocupados.values().all(func(o: Variant) -> bool: return o != c)])
	_fechar()
	return _diz(certo)
