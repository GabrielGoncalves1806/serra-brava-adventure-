extends RefCounted
# A regra da água (tarefa G1). Um rio reto em x = 50, chão firme em volta, tudo na altura da água.

const N := Mundo.NIVEL_AGUA
const Z := 60

var m: Mundo
var a: Agua

func _montar() -> void:
	m = Mundo.new()
	for x in range(30, 90):
		for z in range(40, 80):
			for y in range(20, N):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AGUA if x == 50 else Mundo.Bloco.TERRA
	m._base = m.blocos.duplicate()
	Jogo.mundo = m
	a = Agua.new()
	a.montar(m)

func _limpar() -> void:
	a.free()
	m.free()
	Jogo.mundo = null

func _abrir(p: Vector3i) -> void:
	m.definir_bloco(p, Mundo.Bloco.AR)

func _vala(de: int, ate: int) -> void:
	for x in range(ate, de - 1, -1):
		_abrir(Vector3i(x, N, Z))

func _assentar() -> int:
	for k in 200:
		if a.parada():
			return k
		a.passo()
	return 200

func _linha(de: int, ate: int, y := N) -> Array:
	return range(de, ate + 1).map(func(x: int) -> int: return m.agua(Vector3i(x, y, Z)))

func _igual(nome: String, tem: Variant, quer: Variant) -> bool:
	if tem != quer:
		print(nome, ": ", tem, " em vez de ", quer)
	return tem == quer

func test_vala_enche_um_bloco_por_passo_e_para_no_setimo() -> bool:
	_montar()
	_vala(51, 60)
	var certo := _igual("antes do passo", _linha(51, 53), [0, 0, 0])
	a.passo()
	certo = _igual("um passo", _linha(51, 53), [7, 0, 0]) and certo
	a.passo()
	certo = _igual("dois passos", _linha(51, 53), [7, 6, 0]) and certo
	_assentar()
	certo = _igual("assentada", _linha(50, 60), [Mundo.FONTE, 7, 6, 5, 4, 3, 2, 1, 0, 0, 0]) and certo
	certo = a.parada() and certo
	_limpar()
	return certo

func test_cai_primeiro_e_la_embaixo_espalha_mais_sete() -> bool:
	_montar()
	_vala(51, 58)
	for y in [N - 1, N - 2, N - 3]:
		_abrir(Vector3i(53, y, Z))
	for x in range(54, 66):
		_abrir(Vector3i(x, N - 3, Z))
	_assentar()
	var certo := _igual("em cima", _linha(51, 56), [7, 6, 5, 0, 0, 0])
	certo = _igual("na queda", [m.agua(Vector3i(53, N - 1, Z)), m.agua(Vector3i(53, N - 2, Z))], [Mundo.CAINDO, Mundo.CAINDO]) and certo
	certo = _igual("embaixo", _linha(53, 61, N - 3), [Mundo.CAINDO, 7, 6, 5, 4, 3, 2, 1, 0]) and certo
	_limpar()
	return certo

func test_buraco_no_fundo_do_rio_enche() -> bool:
	_montar()
	_abrir(Vector3i(50, N - 1, Z))
	_assentar()
	var certo := _igual("buraco", m.agua(Vector3i(50, N - 1, Z)), Mundo.CAINDO)
	certo = _igual("rio", m.agua(Vector3i(50, N, Z)), Mundo.FONTE) and certo
	_limpar()
	return certo

func test_tampou_seca_e_o_rio_fica() -> bool:
	_montar()
	_vala(51, 58)
	_abrir(Vector3i(54, N - 1, Z))
	_assentar()
	m.definir_bloco(Vector3i(51, N, Z), Mundo.Bloco.TERRA)
	var levou := _assentar()
	var certo := _igual("vala", _linha(50, 58), [Mundo.FONTE, 0, 0, 0, 0, 0, 0, 0, 0])
	certo = _igual("buraco", m.agua(Vector3i(54, N - 1, Z)), 0) and certo
	certo = _igual("anotada", m.corrente.size(), 0) and certo
	certo = _igual("secou aos poucos", levou > 2, true) and certo
	_limpar()
	return certo

func test_no_aberto_vai_pro_lado_do_buraco() -> bool:
	_montar()
	for x in range(52, 65):
		for z in range(Z - 6, Z + 7):
			_abrir(Vector3i(x, N, z))
	_abrir(Vector3i(57, N - 1, Z))
	_abrir(Vector3i(51, N, Z))  # a entrada: cai em (52, Z), e o buraco está 5 pra frente
	_assentar()
	var certo := _igual("caminho", _linha(54, 57), [4, 3, 2, 1])
	certo = _igual("buraco", m.agua(Vector3i(57, N - 1, Z)), Mundo.CAINDO) and certo
	certo = _igual("do lado do caminho", [m.agua(Vector3i(55, N, Z - 1)), m.agua(Vector3i(55, N, Z + 1))], [0, 0]) and certo
	certo = _igual("do lado da entrada", [m.agua(Vector3i(52, N, Z - 1)), m.agua(Vector3i(52, N, Z + 1))], [0, 0]) and certo
	certo = _igual("depois do buraco", m.agua(Vector3i(58, N, Z)), 0) and certo
	_limpar()
	return certo

func test_rio_se_fecha_e_beirada_vira_corrente() -> bool:
	_montar()
	var meio := Vector3i(50, N, Z)
	m.definir_bloco(meio, Mundo.Bloco.TERRA)
	_assentar()
	_abrir(meio)
	_assentar()
	var certo := _igual("entre duas fontes", m.agua(meio), Mundo.FONTE)
	certo = _igual("igual ao gerado", m.diferencas.size() + m.corrente.size(), 0) and certo
	_abrir(meio + Vector3i.RIGHT)
	_assentar()
	certo = _igual("uma fonte só do lado", m.agua(meio + Vector3i.RIGHT), 7) and certo
	_limpar()
	return certo

func test_o_que_esta_fincado_segura() -> bool:
	_montar()
	_vala(51, 57)
	var cerca := ObjetoMundo.new()
	m.ocupados[Vector3i(53, N, Z)] = cerca
	_assentar()
	var certo := _igual("vala com cerca", _linha(51, 55), [7, 6, 0, 0, 0])
	cerca.free()
	_limpar()
	return certo

func test_salvar_no_meio_continua_igual() -> bool:
	_montar()
	_vala(51, 60)
	_abrir(Vector3i(56, N - 1, Z))
	a.passo()
	a.passo()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify({"mundo": m.salvar(), "agua": a.salvar()}))
	_assentar()
	var quer := _linha(50, 60) + _linha(50, 60, N - 1)
	_limpar()
	_montar()
	m.carregar(salvo["mundo"])
	a.carregar(salvo["agua"])
	var certo := _igual("como estava", _linha(50, 54), [Mundo.FONTE, 7, 6, 0, 0])
	_assentar()
	certo = _igual("terminou igual", _linha(50, 60) + _linha(50, 60, N - 1), quer) and certo
	_limpar()
	return certo

func test_salvar_antes_do_primeiro_passo_nao_esquece() -> bool:
	_montar()
	_vala(51, 53)
	var salvo: Dictionary = JSON.parse_string(JSON.stringify({"mundo": m.salvar(), "agua": a.salvar()}))
	_limpar()
	_montar()
	m.carregar(salvo["mundo"])
	a.carregar(salvo["agua"])
	_assentar()
	var certo := _igual("vala", _linha(51, 53), [7, 6, 5])
	_limpar()
	return certo

# O save de antes não tem corrente nem fila: toda água é fonte, e o que estava seco continua seco até mexerem do lado.
func test_partida_antiga_abre_igual() -> bool:
	_montar()
	var velha: Array = []
	for x in range(51, 56):
		velha.append_array([Mundo.indice(Vector3i(x, N, Z)), Mundo.Bloco.AGUA if x == 51 else Mundo.Bloco.AR])
	m.carregar({"diferencas": velha})
	a.carregar({})
	var certo := _igual("parada ao abrir", a.parada(), true)
	for k in 10:
		a.passo()
	certo = _igual("ao abrir", _linha(50, 55), [Mundo.FONTE, Mundo.FONTE, 0, 0, 0, 0]) and certo
	_abrir(Vector3i(51, N, Z + 1))
	_assentar()
	certo = _igual("mexeu do lado", [m.agua(Vector3i(51, N, Z + 1)), m.agua(Vector3i(52, N, Z)), m.agua(Vector3i(53, N, Z))], [Mundo.FONTE, 7, 6]) and certo
	_limpar()
	return certo

func test_nao_suja_o_chao_e_anda_em_pedacos() -> bool:
	_montar()
	for x in range(51, 88):
		for z in range(41, 79):
			_abrir(Vector3i(x, N, z))
	var chao: Array[int] = [0]
	var conta := func(_p: Vector3i) -> void: chao[0] += 1
	Eventos.bloco_mudou.connect(conta)
	var por_quadro: Array[int] = [0]
	m.agua_mudou.connect(func(_p: Vector3i) -> void: por_quadro[0] += 1)
	var pior := 0
	for k in 600:
		por_quadro[0] = 0
		a._physics_process(1 / 60.0)
		pior = maxi(pior, por_quadro[0])
	Eventos.bloco_mudou.disconnect(conta)
	var certo := _igual("bloco_mudou", chao[0], 0)
	certo = _igual("terminou", a.parada(), true) and certo
	certo = _igual("chegou no sétimo", [m.agua(Vector3i(57, N, Z)), m.agua(Vector3i(58, N, Z))], [1, 0]) and certo
	# cada célula mexe no máximo em si, embaixo e nos quatro lados
	certo = _igual("limite por quadro", pior <= Agua.POR_QUADRO * 6, true) and certo
	_limpar()
	return certo

func test_quebrar_deixa_a_agua_entrar_sozinha() -> bool:
	_montar()
	var j := Jogador.new()
	j.montar(m)
	j.corpo.position = Vector3(53.5, N + 1, Z + 0.5)
	Jogo.jogador = j
	Jogo.drops = Drops.new()
	Jogo.inventario = j.inventario
	var p := Vector3i(51, N, Z)
	for k in 3:
		j.acoes.golpear({"bloco": p, "normal": Vector3i.UP, "objeto": null})
	var certo := _igual("quebrou", m.bloco(p), Mundo.Bloco.AR)
	_assentar()
	certo = _igual("entrou", m.agua(p), 7) and certo
	Jogo.drops.free()
	j.free()
	Jogo.jogador = null
	_limpar()
	return certo
