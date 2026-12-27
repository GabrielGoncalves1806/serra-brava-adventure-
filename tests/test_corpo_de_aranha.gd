extends RefCounted
# O corpo inteiro da aranha (tarefa H19): oito pés que plantam, o fio que sai da barriga, e as da frente erguidas no aviso. A luta e a tocaia são do test_aranha.gd.

const DT := 1.0 / 60.0
const PE := 34

var fauna: Fauna
var j: Jogador
var m: Mundo

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _montar() -> void:
	m = Mundo.new()
	for x in 128:
		for z in 128:
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 160.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = Vector3(20.5, PE, 20.5)
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	fauna._lobo_em = 99999.0
	Jogo.fauna = fauna

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _ela(especie := "aranha") -> Aranha:
	var a: Aranha = fauna.criar(especie, Vector3(40.5, PE, 40.5))
	a._modelo.rotation.y = 0.0
	return a

func _corpo(a: Aranha) -> CorpoDeAranha:
	return a._vivo as CorpoDeAranha

# A ponta deste pé no mundo, pelo osso como ele está desenhado.
func _ponta(a: Aranha, k: int) -> Vector3:
	var q := _corpo(a).patas[k]
	return a.no_mundo() * (_corpo(a)._g[q.ossos[2]] * q.ponta)

# O ponto mais baixo da pele como ela está dobrada agora, contado do chão.
func _mais_baixo(a: Aranha) -> float:
	var tudo := _corpo(a).corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var casas := _corpo(a).corpo.casas()
	var menor := INF
	for i in pontos.size():
		var p := Vector3.ZERO
		var soma := 0.0
		for k in range(i * 4, i * 4 + 4):
			var peso := fposmod(dela[k], 1.0)
			p += _corpo(a)._g[int(dela[k])] * (pontos[i] - casas[int(dela[k])]) * peso
			soma += peso
		menor = minf(menor, p.y / soma)
	return menor

func _andar(a: Aranha, v: Vector3, gira: float, passos: int, cada := Callable()) -> void:
	for i in passos:
		a._modelo.rotation.y += gira * DT
		a.position += v.rotated(Vector3.UP, a._modelo.rotation.y) * DT
		a._animar(DT)
		if cada.is_valid():
			cada.call()

func test_uma_pele_so() -> bool:
	_montar()
	var a := _ela()
	var malhas := a._modelo.find_children("*", "MeshInstance3D", true, false)
	var faces: int = (malhas[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3
	var certo := [malhas.size() == 1, faces < 2000, _corpo(a).patas.size() == 8]
	_limpar()
	return _deu(certo, "malhas %d faces %d" % [malhas.size(), faces])

# Devagar, correndo, virando e parada girando: pé apoiado fica onde pisou, e nenhum passa a vida no ar.
func test_o_pe_no_chao_nao_escorrega() -> bool:
	var certo := []
	for caso: Array in [["aranha", 1.6, 0.0], ["aranha", 4.4, 0.0], ["aranha", 1.6, 1.6], ["aranha", 0.0, 1.2], ["aranhinha", 4.0, 0.5]]:
		_montar()
		var a := _ela(caso[0])
		_andar(a, Vector3(0, 0, caso[1]), caso[2], 40)
		var antes := {}
		var medido := {"pior": 0.0, "no_ar": 0, "fora": 0.0, "pisou": [0, 0, 0, 0, 0, 0, 0, 0]}
		_andar(a, Vector3(0, 0, caso[1]), caso[2], 150, func() -> void:
			var no_ar := 0
			for k in 8:
				var q := _corpo(a).patas[k]
				if q.u < 1.0 or q.solta > 0.0:   # solta: parada, às vezes lava a cara com as da frente
					no_ar += int(q.u < 1.0)
					antes.erase(k)
					continue
				var p := _ponta(a, k)
				if antes.has(k):
					medido["pior"] = maxf(medido["pior"], p.distance_to(antes[k]))
				else:
					medido["pisou"][k] += 1
				medido["fora"] = maxf(medido["fora"], absf(p.y - PE))
				antes[k] = p
			medido["no_ar"] = maxi(medido["no_ar"], no_ar))
		var deu := [medido["pior"] < 0.02, medido["no_ar"] <= 5, medido["fora"] < 0.03, medido["pisou"].min() >= 2]
		certo.append(_deu(deu, "%s: %s" % [caso, medido]))
		_limpar()
	return _deu(certo)

# No aviso do bote as da frente sobem bem acima da cabeça, o segundo par a meio caminho, e as quatro de trás seguram o peso: é a pose que se lê de longe.
func test_no_aviso_ergue_as_da_frente() -> bool:
	_montar()
	var a := _ela()
	_andar(a, Vector3.ZERO, 0.0, 30)
	a.ataque.golpe = Animal.ESPECIES["aranha"]["golpes"]["bote"]
	a.ataque.fase = Ataque.Fase.AVISA
	a.ataque.p = 0.7
	_andar(a, Vector3.ZERO, 0.0, 40)
	var alto := [_ponta(a, 0).y - PE, _ponta(a, 1).y - PE]
	var fundo := _mais_baixo(a)
	var baixo := range(4, 8).map(func(k: int) -> float: return absf(_ponta(a, k).y - PE))
	a.ataque.largar()
	_limpar()
	return _deu([alto.min() > 0.75, baixo.max() < 0.05, fundo > -0.03], "alto %s baixo %s fundo %.3f" % [alto, baixo, fundo])   # e a barriga não entra no chão

# Pendurada, nenhum pé fica no chão, e o fio sai da ponta da barriga; subindo, de entre as mãos.
func test_no_fio_ela_pende_da_barriga() -> bool:
	_montar()
	var a := _ela()
	a.morar(Vector3(40.5, PE, 40.5), 4.0)
	a._modelo.rotation.y = 0.0
	for i in 60:
		a._animar(DT)
	var fio := _corpo(a).ponta_do_fio()
	var barriga := a.no_mundo() * _corpo(a)._g[_corpo(a).osso["rabicho"]].origin
	var cabeca := a.no_mundo() * _corpo(a)._g[_corpo(a).osso["cabeca"]].origin
	var certo := [fio.distance_to(barriga) < 0.25, barriga.y > cabeca.y + 0.3, _corpo(a).patas.all(func(q: CorpoDeAranha.Pata) -> bool: return q.solta > 0.9)]
	a._alto = Aranha.Alto.SOBE
	for i in 60:
		a._animar(DT)
	fio = _corpo(a).ponta_do_fio()
	cabeca = a.no_mundo() * _corpo(a)._g[_corpo(a).osso["cabeca"]].origin
	certo.append(fio.y > cabeca.y + 0.15)
	_limpar()
	return _deu(certo)

func test_vencida_vira_de_costas() -> bool:
	_montar()
	var a := _ela()
	_andar(a, Vector3.ZERO, 0.0, 20)
	var c := _corpo(a)
	c.derrubar(1.0)
	for i in 30:
		c.posar("", null, 0.0, DT)
		c.passar(DT, a.no_mundo(), Vector3.ZERO, a._chao_em)
	var certo := [c._g[c.osso["peito"]].basis.y.y < -0.7, c.patas.all(func(q: CorpoDeAranha.Pata) -> bool: return (c._g[q.ossos[2]] * q.ponta).y > 0.3)]
	_limpar()
	return _deu(certo)
