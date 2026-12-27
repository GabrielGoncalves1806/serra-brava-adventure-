extends RefCounted
# A borboleta e o vagalume (tarefa H14): cada um na sua hora, em cima de grama, e dá pra pegar com a mão. Partida inteira montada.

const DT := 1.0 / 30.0

var p: Principal
var b: Bichinhos
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar(fracao: float) -> void:
	Jogo.semente = 12345
	Jogo.tempo = fracao * float(Dados.const_("dia_segundos"))
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	p.objetos.terminar()
	for no: Node in [Jogo.fauna, Jogo.tocas, Jogo.covil, Jogo.bichinhos]:
		no.set_physics_process(false)
		no.set_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	b = Jogo.bichinhos
	b.sorte.seed = 4
	j = Jogo.jogador

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(s: float) -> void:
	for i in int(s / DT):
		b._process(DT)

func test_borboleta_de_dia_e_vagalume_de_noite() -> bool:
	var certo := []
	for caso: Array in [[0.3, Bichinhos.BORBOLETA, Bichinhos.VAGALUME], [0.8, Bichinhos.VAGALUME, Bichinhos.BORBOLETA]]:
		_montar(caso[0])
		_passar(20.0)
		certo.append_array([b.quantos(caso[1]) >= 4, b.quantos(caso[1]) <= Bichinhos.QUANTOS[caso[1]], b.quantos(caso[2]) == 0])
		for u: Bichinhos.Um in b._todos[caso[1]]:
			var chao := b._chao(floori(u.p.x), floori(u.p.z))
			certo.append(u.p.is_finite() and u.p.y > chao - 0.6 and u.p.y < chao + 6.0 and not Jogo.mundo.barra(Vector3i(u.p.floor())) and Fauna._distancia(u.p, j.corpo.position) < Bichinhos.SOME_A[caso[1]] + 4.0)
		Jogo.tempo += 0.45 * float(Dados.const_("dia_segundos"))   # virou a hora: vão embora
		_passar(4.0)
		certo.append(b.quantos(caso[1]) == 0)
		_limpar()
	return _deu(certo)

# De noite, parado, olhando pra frente: sempre tem uns poucos acesos à vista, perto o bastante pra notar, e nunca uma chuva deles.
func test_o_vagalume_se_nota() -> bool:
	_montar(0.8)
	_passar(6.0)
	var frente := j.camera_rig.direcao(Vector2(0, -1))
	var soma := 0.0
	var mais := 0
	for vez in 30:
		_passar(0.4)
		var a_vista: int = b._todos[Bichinhos.VAGALUME].filter(func(u: Bichinhos.Um) -> bool:
			var falta := (u.p - j.corpo.position) * Vector3(1, 0, 1)
			return falta.length() < 12.0 and falta.normalized().dot(frente) > 0.75 and Bichinhos.luz(b._t, u.fase) * u.tam > 0.4).size()
		soma += a_vista / 30.0
		mais = maxi(mais, a_vista)
	_limpar()
	return _deu([soma >= 4.0, mais <= 16], "na média %.1f, no máximo %d" % [soma, mais])

func test_embaixo_da_terra_nao_tem() -> bool:
	_montar(0.8)
	_passar(8.0)
	var certo := [b.quantos(Bichinhos.VAGALUME) > 0]
	j.corpo.position.y = 6.0
	_passar(4.0)
	certo.append(b.quantos(Bichinhos.VAGALUME) == 0)
	_limpar()
	return _deu(certo)

# Um na frente da pessoa, a esta distância.
func _na_frente(qual: int, longe: float) -> Bichinhos.Um:
	b._todos = [[], []]
	var u := Bichinhos.Um.new()
	u.p = j.corpo.position + Vector3.UP * 1.3 + j.camera_rig.direcao(Vector2(0, -1)) * longe
	u.pra = u.p
	u.tam = 1.0
	b._todos[qual].append(u)
	return u

func test_a_mao_pega_o_que_esta_na_frente() -> bool:
	_montar(0.8)
	var veio := {}
	var anota := func(o_que: String, n: int) -> void: veio[o_que] = veio.get(o_que, 0) + n
	Eventos.fez.connect(anota)
	var certo := []
	_na_frente(Bichinhos.VAGALUME, 3.0)
	certo.append(b.perto(j) == null)   # longe demais
	_na_frente(Bichinhos.VAGALUME, -1.0)
	certo.append(b.perto(j) == null)   # nas costas
	for qual in 2:
		_na_frente(qual, 1.0)
		j.alvo = {}
		var no := j.interacao.alvo()
		certo.append(no != null and no.texto_acao() == "Pegar " + Bichinhos.NOME[qual])
		j.interacao.interagir()
		certo.append_array([j.inventario.contar(Bichinhos.ITEM[qual]) == 1, b.quantos(qual) == 0, veio.get("pegou:" + Bichinhos.ITEM[qual], 0) == 1, j.interacao.alvo() == null])
	# na briga a mão é da briga
	_na_frente(Bichinhos.VAGALUME, 1.0)
	var lobo := Jogo.fauna.criar("lobo", j.corpo.position + Vector3(4, 0, 0))
	certo.append(b.perto(j) != null)
	lobo.atencao.enfurecer()
	certo.append(b.perto(j) == null)
	Eventos.fez.disconnect(anota)
	_limpar()
	return _deu(certo)

func test_mochila_cheia_nao_perde_o_bicho() -> bool:
	_montar(0.3)
	for i in j.inventario.slots.size():
		j.inventario.slots[i] = {"id": &"pedra", "n": Inventario.pilha(&"pedra")}
	_na_frente(Bichinhos.BORBOLETA, 1.0)
	j.alvo = {}
	b.perto(j)
	b.pegar(j)
	var certo := [b.quantos(Bichinhos.BORBOLETA) == 1, j.inventario.contar(&"borboleta") == 0]
	_limpar()
	return _deu(certo)

func test_o_pote_vai_no_chao_na_parede_e_volta_pra_mao() -> bool:
	_montar(0.3)
	var certo := []
	var y := 50
	for x in range(60, 66):
		for z in range(60, 66):
			Jogo.mundo.definir_bloco(Vector3i(x, y - 1, z), Mundo.Bloco.TERRA)
	Jogo.mundo.definir_bloco(Vector3i(64, y + 1, 62), Mundo.Bloco.PEDRA)
	for id: StringName in [&"pote_vagalume", &"pote_borboleta"]:
		Jogo.construcao.colocar(id, Vector3i(61, y, 61), 0)
		var e := Jogo.construcao.em(Vector3i(61, y, 61))
		certo.append(e != null and e.texto_acao() == "Pegar " + String(e.dados()["nome"]))
		certo.append(e.find_children("*", "OmniLight3D", true, false).size() == (1 if id == &"pote_vagalume" else 0))
		e.interagir(j)
		certo.append(j.inventario.contar(id) == 1)
		await Engine.get_main_loop().process_frame
	for r: String in ["pote_vagalume", "pote_borboleta"]:
		var receita: Dictionary = Dados.receitas().filter(func(q: Dictionary) -> bool: return q["id"] == r)[0]
		var inv := Inventario.new()
		for id: String in receita["custo"]:
			inv.adicionar(StringName(id), int(receita["custo"][id]))
		certo.append(Craft.fabricar(receita, inv, []) and inv.contar(StringName(r)) == 1)
	_limpar()
	return _deu(certo)
