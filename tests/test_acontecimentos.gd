extends RefCounted
# O que a árvore de caminhos conta acontece de verdade no jogo (tarefa L80): cada coisa é feita como a pessoa faz, e o aviso chega uma vez.

var p: Principal
var j: Jogador
var veio: Dictionary = {}

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	Jogo.covil.set_physics_process(false)
	Jogo.tocas.set_physics_process(false)
	await _quadros(3)
	veio = {}
	Eventos.fez.connect(_ouvir)

func _ouvir(condicao: String, quantos: int) -> void:
	veio[condicao] = veio.get(condicao, 0) + quantos

func _fechar() -> void:
	Eventos.fez.disconnect(_ouvir)
	p.free()
	Jogo.pausar(false)
	Jogo.concluidos = []
	Jogo.tempo = 0.0

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _pegadas() -> Pegadas:
	return p.get_children().filter(func(n: Node) -> bool: return n is Pegadas)[0]

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista, " ", veio)
	return not lista.has(false)

func test_bicho_que_cai() -> bool:
	await _abrir()
	var certo := []
	for especie: String in ["coelho", "lobo", "javali", "goblin", "ogro", "aranha", "sapo"]:
		var a := Jogo.fauna.criar(especie, j.corpo.position + Vector3(4, 0, 0))
		a.apanhar(1.0, j.corpo.position)
		certo.append(not veio.has("matou:" + especie))
		a.apanhar(9999.0, j.corpo.position)
		certo.append(veio.get("matou:" + especie, 0) == 1)
	certo.append(veio.get("venceu", 0) == 6)  # coelho não briga
	var presa := Jogo.fauna.criar("coelho", j.corpo.position + Vector3(4, 0, 0))
	presa.apanhar(9999.0, j.corpo.position, 1.0, false)  # foi o lobo que comeu
	certo.append(veio["matou:coelho"] == 1)
	_fechar()
	return _certo(certo)

# Caça com o arco (tarefa L112): só conta quando a flecha derruba.
func test_bicho_flechado() -> bool:
	await _abrir()
	Jogo.flechas.set_physics_process(false)
	var a := Jogo.fauna.criar("cervo", j.corpo.position + Vector3(0, 0, -6))
	a.set_physics_process(false)
	a.vida = 7.0
	var certo := []
	for vez in 2:
		var de := j.corpo.position + Vector3.UP * 1.5
		Jogo.flechas.atirar(j, &"flecha", de, Flechas.mirar(de, a.caixa().get_center(), 1.0), 1.0)
		for i in 60:
			Jogo.flechas.passo(1.0 / 60.0)
		certo.append(veio.get("flechou:cervo", 0) == vez)
	certo.append(veio.get("matou:cervo", 0) == 1 and Jogo.progressao.feito("dica:arco"))
	_fechar()
	return _certo(certo)

func test_escudo() -> bool:
	await _abrir()
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_madeira", "n": 1}
	var golpe := {"dano": 9.0}
	var de := j.corpo.position + j.escudo.frente() * 2.0
	j.escudo.receber(golpe, de)
	var certo := [veio.is_empty()]  # abaixado não conta
	j.escudo.erguido = true
	j.escudo._ha = 2.0
	j.escudo.receber(golpe, de)
	certo.append(veio == {"defendeu": 1})
	j.escudo._ha = 0.1
	j.escudo._fora = 1.0
	j.escudo._aperto = 0.1
	j.escudo.receber(golpe, de)
	certo.append(veio == {"defendeu": 2, "aparou": 1})
	j.escudo.receber({"dano": 30.0, "esmaga": true}, de)  # abriu a guarda: não segurou
	certo.append(veio == {"defendeu": 2, "aparou": 1})
	_fechar()
	return _certo(certo)

func test_dormir_e_navegar_e_o_save_nao_conta_de_novo() -> bool:
	await _abrir()
	Jogo.sono._amanhecer()
	var certo := [veio.get("dormiu", 0) == 1]
	var b := Jogo.barcos.por(Vector2(j.corpo.position.x, j.corpo.position.z), 0.0)
	b.interagir(j)
	certo.append(j.barco == b and veio.get("navegou", 0) == 1)
	certo.append(Salvar.salvar() == OK)
	veio = {}
	certo.append(Salvar.carregar() and j.barco != null and veio.is_empty())
	_fechar()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	return _certo(certo)

func test_mapa() -> bool:
	await _abrir()
	var certo := [not veio.has("descobriu")]
	Jogo.mapa.criar(j, j.corpo.position, "Casa", 1)
	certo.append(veio.get("marcou", 0) == 1)
	Jogo.mapa.mudar(j, Jogo.mapa.marcadores[0]["id"], {"cor": 2})
	Jogo.mapa.apagar(j, Jogo.mapa.marcadores[0]["id"])
	certo.append(veio["marcou"] == 1)
	var antes := Jogo.mapa.quantas_quadras()
	var x := Mundo.MEIO + 40
	j._pular_pra(Vector3(x + 0.5, Jogo.mundo.altura(x, Mundo.MEIO), Mundo.MEIO + 0.5))
	await _quadros(3)
	certo.append(veio.get("descobriu", 0) == Jogo.mapa.quantas_quadras() - antes and veio["descobriu"] > 50)
	_fechar()
	return _certo(certo)

func test_horta_muda_e_obra() -> bool:
	await _abrir()
	var y := 50
	for x in range(60, 80):
		for z in range(60, 80):
			Jogo.mundo.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	Jogo.construcao.colocar(&"canteiro", Vector3i(62, y, 62), 0)
	var c := Jogo.construcao.em(Vector3i(62, y, 62))
	c.plantar("cenoura", Jogo.tempo)
	c.interagir(j)
	var certo := [not veio.has("colheu")]
	Jogo.tempo += 100.0
	c.interagir(j)
	c.interagir(j)
	certo.append(veio.get("colheu", 0) == 1)
	Jogo.pomar.plantar(&"muda_arbusto", Vector3i(70, y, 70))
	certo.append(veio.get("plantou_muda", 0) == 1 and not veio.has("cresceu_muda"))
	Jogo.tempo += 20.0 * float(Dados.const_("dia_segundos"))
	Jogo.pomar.crescer()
	Jogo.pomar.crescer()
	certo.append(veio.get("cresceu_muda", 0) == 1)
	j._pular_pra(Vector3(66.5, y, 66.5))
	j.inventario.slots[0] = {"id": &"tijolo_pedra", "n": 2}
	j.inventario.slots[1] = {"id": &"terra", "n": 2}
	for i in 2:
		j.selecionar(i)
		j.acoes.colocar({"bloco": Vector3i(68 + i, y - 1, 65), "normal": Vector3i.UP, "objeto": null}, j)
	certo.append(j.inventario.contar(&"tijolo_pedra") == 1 and j.inventario.contar(&"terra") == 1 and veio.get("ergueu", 0) == 1 and veio.get("ergueu:parede", 0) == 1)
	_fechar()
	return _certo(certo)

func test_onde_pisou_e_o_que_vestiu() -> bool:
	await _abrir()
	var olha := _pegadas()
	olha.olhar()
	var certo := [veio.is_empty()]
	j.inventario.slots[Inventario.CASACO] = {"id": &"casaco", "n": 1}
	olha.olhar()
	certo.append(veio == {"vestiu:casaco": 1})
	j.inventario.slots[Inventario.CINTURA] = {"id": &"lampiao", "n": 1}
	olha.olhar()
	certo.append(veio.get("vestiu:lampiao", 0) == 1)
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"armadura_ferro", "n": 1}
	olha.olhar()
	certo.append(veio.get("vestiu:armadura", 0) == 1 and veio.get("vestiu:armadura_ferro", 0) == 1 and not veio.has("vestiu:armadura_couro"))
	veio.clear()
	j.inventario.slots[Inventario.ARMADURA] = {"id": &"colete_ogro", "n": 1}  # uma peça já é armadura; o conjunto, só com as três
	olha.olhar()
	certo.append(veio.has("vestiu:armadura") and not veio.has("vestiu:armadura_ogro"))
	j.inventario.slots[Inventario.CABECA] = {"id": &"capacete_ogro", "n": 1}
	j.inventario.slots[Inventario.CALCA] = {"id": &"calca_ogro", "n": 1}
	olha.olhar()
	certo.append(veio.has("vestiu:armadura_ogro"))
	j._pular_pra(Terreno.da(Jogo.semente).cavernas.salas[0][0]["pos"])
	olha.olhar()
	certo.append(veio.has("entrou:caverna"))
	for ilha: Dictionary in Ilhas.lista(Jogo.semente):
		var meio := Vector3(ilha["centro"].x + 0.5, 60, ilha["centro"].y + 0.5)
		var id: String = ilha["id"]
		j.corpo.position = meio + Vector3(ilha["raio"] + 20.0, 0, 0)
		olha.olhar()
		certo.append(not veio.has("chegou:" + id))  # ainda no mar
		var b := Jogo.barcos.por(Vector2(meio.x, meio.z), 0.0)
		j.barco = b
		j.corpo.position = meio
		olha.olhar()
		certo.append(not veio.has("chegou:" + id) and veio.has("chegou:baia") == (id == "partida" or veio.has("chegou:partida")))
		j.barco = null
		olha.olhar()
		certo.append(veio.get("chegou:" + id, 0) == 1)
	_fechar()
	return _certo(certo)
