extends RefCounted
# A mina (tarefa W20): o robô vai da entrada ao chefe empurrando vagonete, virando trilho e acendendo lanterna, sem saber a resposta de antemão.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const Robo := preload("res://tests/robo_de_dungeon.gd")
const JOGADAS := 8

var t := Dungeon.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func test_o_robo_atravessa_a_mina() -> bool:
	for k in JOGADAS:
		t.montar(k * 31 + 7, k % 4, {}, "mina")
		var fim := Robo.new(t).jogar(k)
		t.limpar()
		if fim != "":
			push_error("semente %d: %s" % [k * 31 + 7, fim])
			return false
	return true

# Uma sala da mina com este desenho, em qualquer das primeiras sementes.
func _com(desenho: String) -> int:
	for semente in range(1, 60):
		var k := Planta.gerar("mina", semente).salas.find_custom(func(s: Planta.Sala) -> bool: return s.desenho == desenho)
		if k >= 0:
			t.montar(semente, semente % 4, {}, "mina")
			return k
	return -1

func _da_sala(k: int, classe: Variant) -> Array:
	return t.d.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m.sala == k and is_instance_of(m, classe))

func _rodar(v: Vagonete, passos := 1500) -> void:
	for passo in passos:
		if v.caminho.is_empty():
			return
		v.andar(Dungeon.DT)

# A primeira sala ensina: a grade do salão só sobe com o vagonete em cima da placa.
func test_a_entrada_fecha_ate_a_placa() -> bool:
	var d := t.montar(5, 1, {}, "mina")
	var v: Vagonete = _da_sala(Planta.ENTRADA, Vagonete)[0]
	var certo := [t.salas_de(t.chao()).size() == 1, v.texto_acao() != ""]
	v.interagir(t.j)
	t.olhar()
	certo.append_array([not v.caminho.is_empty(), t.salas_de(t.chao()).size() == 1])
	t.j._pular_pra(Trilha.meio(d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 0, -4))))
	_rodar(v)
	t.olhar()
	certo.append_array([d.estado.feitas.has(Planta.ENTRADA), v.texto_acao() == "", t.salas_de(t.chao()).has(Planta.CENTRO)])
	var salvo := t.salvo()
	var onde := v.celula
	t.limpar()
	d = t.montar(5, 1, salvo)
	v = _da_sala(Planta.ENTRADA, Vagonete)[0]
	certo.append_array([v.celula == onde, t.mundo.barra(onde), v.texto_acao() == ""])
	t.olhar()
	certo.append(t.salas_de(t.chao()).has(Planta.CENTRO))
	t.limpar()
	return _deu(certo)

# Como o trilho nasce, o vagonete vai pro lugar errado e volta sozinho. Ninguém fica sem ele.
func test_o_desvio() -> bool:
	for desenho: String in ["o desvio", "dois desvios"]:
		var k := _com(desenho)
		var v: Vagonete = _da_sala(k, Vagonete)[0]
		var casa := v.celula
		t.ir(t.dentro(k))
		t.j._pular_pra(Trilha.meio(Robo.new(t).canto_livre(k)))
		v.interagir(t.j)
		var certo := [ChaveDoTrilho.rodando(t.d.vivas, k), not t.mundo.barra(casa), _da_sala(k, ChaveDoTrilho)[0].texto_acao() == ""]
		_rodar(v)
		certo.append_array([v.celula == casa, t.mundo.barra(casa), not t.d.estado.feitas.has(k), v.texto_acao() != ""])
		for c: ChaveDoTrilho in _da_sala(k, ChaveDoTrilho):
			c.interagir(t.j)
		v.interagir(t.j)
		_rodar(v)
		certo.append_array([t.d.estado.feitas.has(k), v.celula != casa, t.d.vivas.salas[k].chave != null or t.d.planta.salas[k].guarda == ""])
		t.limpar()
		if not _deu(certo, desenho):
			return false
	return true

# Ele para na frente de quem está no trilho, e segue quando a pessoa sai.
func test_o_vagonete_nao_atropela() -> bool:
	var d := t.montar(5, 0, {}, "mina")
	var v: Vagonete = _da_sala(Planta.ENTRADA, Vagonete)[0]
	v.interagir(t.j)
	var no_meio: Vector3i = v.caminho[3]
	t.j._pular_pra(Trilha.meio(no_meio))
	for passo in 600:
		v.andar(Dungeon.DT)
	var certo := [v.position.distance_to(t.j.corpo.position) > 0.9, not v.caminho.is_empty(), not d.estado.feitas.has(Planta.ENTRADA)]
	t.j._pular_pra(Trilha.meio(d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, 0, -4))))
	_rodar(v)
	certo.append(d.estado.feitas.has(Planta.ENTRADA))
	t.limpar()
	return _deu(certo)

func test_as_lanternas_apagam() -> bool:
	var k := _com("lanternas apagadas")
	var todas := _da_sala(k, LanternaApagada)
	var certo := [todas.size() == 3]
	todas[0].interagir(t.j)
	todas[1].interagir(t.j)
	certo.append_array([todas[0].acesa(), not todas[2].acesa(), not t.d.estado.feitas.has(k)])
	for l: LanternaApagada in todas:
		l.passar(LanternaApagada.DURA_S + 0.1)
	certo.append_array([not todas[0].acesa(), todas[0].texto_acao() != ""])
	todas[2].interagir(t.j)
	certo.append(not t.d.estado.feitas.has(k))
	todas[0].interagir(t.j)
	todas[1].interagir(t.j)
	certo.append(t.d.estado.feitas.has(k))
	for l: LanternaApagada in todas:
		l.passar(60.0)
	certo.append(todas.all(func(l: LanternaApagada) -> bool: return l.acesa()))
	t.limpar()
	return _deu(certo)

# A cara dela: escora de pé em toda porta, minério na parede, chão de terra batida, e nada disso no caminho.
func test_a_cara_da_mina() -> bool:
	var d := t.montar(9, 2, {}, "mina")
	var quantos := {}
	var c := d.caixa
	for x in range(int(c.position.x), int(c.end.x)):
		for y in range(int(c.position.y), int(c.end.y)):
			for z in range(int(c.position.z), int(c.end.z)):
				var id := t.mundo.bloco(Vector3i(x, y, z))
				quantos[id] = quantos.get(id, 0) + 1
	var certo := [quantos.get(Mundo.Bloco.RUINA, 0) == 0, quantos.get(Mundo.Bloco.LAMA, 0) > 500, quantos.get(Formas.PILAR, 0) > 60, quantos.get(Formas.VIGA, 0) > 10, quantos.get(Formas.VIGA + 1, 0) > 10,
		quantos.get(Mundo.Bloco.COBRE, 0) > 5, quantos.get(Mundo.Bloco.FERRO, 0) > 2, quantos.get(Mundo.Bloco.CARVAO, 0) > 10]
	certo.append(d.planta.portas.all(func(p: Planta.Vao) -> bool: return t.mundo.bloco(d.no_mundo(Alvenaria.centro_do_vao(p) + Vector3i(p.lado.x, 0, p.lado.y) * 2)) == Mundo.Bloco.AR))
	t.limpar()
	return _deu(certo)

# A pedra dela é só deste mundo: quem abre outra partida na mesma ilha, sem fechar o jogo, não pode achar blocos dela.
func test_a_mina_nao_vaza_pro_mundo_seguinte() -> bool:
	t.montar(5, 1, {}, "mina")
	t.limpar()
	var limpo := Dungeon.chato()
	var certo := [limpo.blocos.count(Mundo.Bloco.LAMA) == 0, limpo.blocos.count(Mundo.Bloco.PEDRA) == Mundo.AREA * Dungeon.CHAO]
	limpo.free()
	return _deu(certo)
