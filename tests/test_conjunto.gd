extends RefCounted
# O que cada peça segura, e o jeito de lutar de quem veste as três (tarefa L154).

const MAL := {"couro": &"teia", "ogro": &"veneno", "escama": &"fogo"}

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	j = p.jogador
	j.set_physics_process(false)
	for i in 3:
		await Engine.get_main_loop().process_frame

func _fechar() -> void:
	p.free()
	Jogo.pausar(false)

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _veste(ids: Array) -> void:
	for i: int in [Inventario.CABECA, Inventario.ARMADURA, Inventario.CALCA]:
		j.inventario.slots[i] = null
	for id: StringName in ids:
		j.inventario.slots[Inventario.lugar_de(id)] = {"id": id, "n": 1}

func test_cada_peca_tira_um_terco_e_as_tres_tiram_tudo() -> bool:
	await _abrir()
	var certo := []
	for qual: String in MAL:
		var geral := Males.geral(MAL[qual])
		for n in 4:
			for outra: String in Armadura.CONJUNTOS:  # peça de outra armadura não ajuda nem atrapalha
				if outra == qual:
					continue
				_veste(Armadura.as_tres(outra).slice(0, 3 - n) + Armadura.as_tres(qual).slice(3 - n))
				j.status.males.limpar()
				j.receber({"dano": 1.0, "mal": MAL[qual]}, j.corpo.position + Vector3.FORWARD)
				certo.append(is_equal_approx(j.status.males.resta.get(geral, 0.0), Males.MALES[geral]["dura"] * (3 - n) / 3.0) and j.status.males.tem(geral) == (n < 3))
	_fechar()
	return _certo(certo)

# Do chão também: o fogo que ficou e a teia. A teia segue prendendo o pé.
func test_vale_pro_que_vem_do_chao() -> bool:
	await _abrir()
	_veste(Armadura.as_tres("escama"))
	j.pegar_mal(&"fogo")
	var certo := [not j.status.males.algum()]
	_veste(Armadura.as_tres("couro"))
	j.teia.grudar(2.0)
	certo.append_array([not j.status.males.algum(), j.teia.preso()])
	j.teia.soltar()
	_veste([])
	j.teia.grudar(2.0)
	certo.append(j.status.males.tem(&"lento"))
	j.teia.soltar()
	_fechar()
	return _certo(certo)

func test_as_tres_de_couro_rolam_quatro_vezes() -> bool:
	await _abrir()
	var vezes := func() -> int:
		j.estamina = j.estamina_max
		var n := 0
		while j.rolamento.pode() and n < 20:
			j.estamina -= j.rolamento.custo()
			n += 1
		return n
	_veste([])
	var certo := [vezes.call() == 3]
	_veste(Armadura.as_tres("couro").slice(0, 2))
	certo.append(vezes.call() == 3)
	_veste(Armadura.as_tres("couro"))
	certo.append(vezes.call() == 4)
	_fechar()
	return _certo(certo)

func _levanta() -> void:
	j.camera_rig._yaw = 0.0
	j.estamina = j.estamina_max
	j.status.vida = 100.0
	j.escudo.erguido = true
	j.escudo._ha = 1.0
	j.escudo._aberta = 0.0

func test_ferro_e_escudo() -> bool:
	await _abrir()
	j.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_ferro", "n": 1}
	var certo := []
	var cansa: float = Dados.item(&"escudo_ferro")["cansa"]
	for n in 4:
		_veste(Armadura.as_tres("ferro").slice(0, n))
		_levanta()
		j.receber({"dano": 10.0}, j.corpo.position + Vector3.FORWARD)
		certo.append(is_equal_approx(j.estamina_max - j.estamina, 10.0 * cansa * (1.0 - n / 6.0)))
		# a que esmaga: abre a guarda de todo mundo, menos de quem está com as três
		_levanta()
		var deu := j.receber({"dano": 34.0, "esmaga": true}, j.corpo.position + Vector3.FORWARD)
		certo.append(deu == (Escudo.Defesa.SEGUROU if n == 3 else Escudo.Defesa.ABRIU) and j.estamina == 0.0 and j.escudo.erguido == (n == 3))
		certo.append(is_equal_approx(100.0 - j.status.vida, 34.0 * (0.5 if n == 3 else 1.0) * (1.0 - j.inventario.defesa())))
	# outra logo atrás, já sem fôlego: abre
	j.escudo._ha = 1.0
	certo.append(j.receber({"dano": 34.0, "esmaga": true}, j.corpo.position + Vector3.FORWARD) == Escudo.Defesa.ABRIU)
	_levanta()  # e pelas costas não há escudo
	certo.append(j.receber({"dano": 34.0, "esmaga": true}, j.corpo.position + Vector3.BACK) == Escudo.Defesa.PASSOU)
	_fechar()
	return _certo(certo)

func test_as_tres_de_ogro_batem_mais_forte() -> bool:
	await _abrir()
	var doeu := []
	for ids: Array in [[], Armadura.as_tres("ogro").slice(0, 2), Armadura.as_tres("ogro")]:
		_veste(ids)
		var lobo: Animal = Jogo.fauna.criar("lobo", j.corpo.position + Vector3(2, 0, 0))
		var era := lobo.vida
		Acoes.acertar(lobo, 5.0, j.corpo.position, 1.0, false, j, &"espada_ferro")
		doeu.append(era - lobo.vida)
		Jogo.fauna.sumir(lobo)
	_fechar()
	return _certo([is_equal_approx(doeu[1], doeu[0]), is_equal_approx(doeu[2], doeu[0] * 1.15), doeu[0] > 0.0], doeu)

# A inteira de antes vale pelas três, até se repartir.
func test_a_inteira_de_antes_vale_o_conjunto() -> bool:
	await _abrir()
	_veste([&"armadura_escama"])
	j.pegar_mal(&"fogo")
	var certo := [not j.status.males.algum()]
	_veste([&"armadura_ogro"])
	certo.append(is_equal_approx(Armadura.bate(j.inventario), 1.15) and Armadura.rola(j.inventario) == 1.0)
	_fechar()
	return _certo(certo)
