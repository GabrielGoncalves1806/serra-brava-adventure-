extends RefCounted
# O corpo inteiro do golem (tarefa H10): encolhido é uma pedra, em pé é um bicho, e vencido cada pedra cai pra um lado. A luta e o sono são do test_golem.gd.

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

func _golem(onde := Vector3(40.5, PE, 40.5)) -> Golem:
	var g: Golem = fauna.criar("golem", onde)
	g.fingir(Mundo.Bloco.COBRE, 0.0)
	return g

# A caixa da pele como ela está agora, contada do pé dele. Cada ponto é inteiro de um osso.
func _caixa_da_pele(g: Golem) -> AABB:
	var tudo := g._vivo.corpo.pele.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var casas := g._vivo.corpo.casas()
	var caixa := AABB()
	for i in pontos.size():
		var osso := int(dela[i * 4])
		var p := g._vivo._g[osso] * (pontos[i] - casas[osso])
		caixa = AABB(p, Vector3.ZERO) if i == 0 else caixa.expand(p)
	return caixa

func _passar(g: Golem, s: float) -> void:
	for i in int(s / DT):
		g._animar(DT)

func _tamanho(g: Golem, junta: String) -> float:
	return g._vivo.corpo.agora(junta).basis.get_scale().y

# O olho mais aberto num tempo maior que uma piscada: quando ele pisca é sorteado.
func _olho(g: Golem) -> float:
	var aberto := 0.0
	for i in 24:
		g._animar(DT)
		aberto = maxf(aberto, _tamanho(g, "olhos"))
	return aberto

# Dormindo cabe na caixa de quem está encolhido, com o olho apagado; espiando, o olho acende; de pé, cresce.
func test_encolhido_e_uma_pedra() -> bool:
	_montar()
	var g := _golem()
	_passar(g, 1.0)
	var c := _caixa_da_pele(g)
	var certo := [c.size.x < 1.4, c.size.z < 1.3, c.end.y < 1.2, c.position.y > -0.08, _tamanho(g, "olhos") < 0.01, _tamanho(g, "pedra") < 0.01]
	g.sono = Golem.Sono.ESPIA
	_passar(g, 1.0)
	certo.append_array([_olho(g) > 0.2, _caixa_da_pele(g).end.y < 1.2])
	g.sono = Golem.Sono.LEVANTA
	for i in int(Golem.LEVANTA_S / DT):
		g._sono_s = i * DT
		g._animar(DT)
	g.sono = Golem.Sono.DE_PE
	_passar(g, 0.6)
	certo.append_array([_caixa_da_pele(g).end.y > 1.5, _olho(g) > 0.5, _tamanho(g, "fresta") > 0.5])
	if certo.has(false):
		print("encolhido ", c, " de pé ", _caixa_da_pele(g))
	_limpar()
	return _deu(certo)

func test_o_pe_preso_nao_escorrega() -> bool:
	_montar()
	var certo := []
	for caso: Array in [[1.5, 0.0, DT], [1.9, 0.6, DT], [1.9, 0.6, 1.0 / 25.0]]:
		var g := _golem(Vector3(40.5, PE, 30.5))
		g.sono = Golem.Sono.DE_PE
		var preso := {}
		var desliza := 0.0
		var passos := 0
		var dt: float = caso[2]
		for k in int(5.0 / dt):
			var quer := Vector3(0, 0, caso[0]).rotated(Vector3.UP, k * dt * caso[1])
			g.corpo.mover(quer, dt)
			g._virar(quer, dt)
			g.position = g.corpo.position
			g._animar(dt)
			for i in 2:
				var q: CorpoVivo.Perna = g._vivo.pernas[i]
				var bola := g.no_mundo() * g._vivo.corpo.agora(g._vivo.corpo.nomes()[q.ossos[3]]).origin
				if k * dt < 1.5 or not q.no_chao():  # no começo ainda está se desdobrando
					passos += int(preso.has(i))
					preso.erase(i)
				elif preso.has(i):
					desliza = maxf(desliza, Vector2(bola.x - preso[i].x, bola.z - preso[i].z).length())
				else:
					preso[i] = bola
		certo.append(desliza < 0.02 and passos >= 6)
		if not certo[-1]:
			print(caso, " desliza ", desliza, " passos ", passos)
		fauna.sumir(g)
	_limpar()
	return _deu(certo)

# As duas mãos sobem acima da cabeça, descem até o chão, e a cabeça fica baixa pra picareta. Na pedrada, a pedra aparece na mão e some quando voa.
func test_os_golpes() -> bool:
	_montar()
	var g := _golem()
	g.sono = Golem.Sono.DE_PE
	_passar(g, 1.0)
	var cabeca: float = g._vivo.corpo.agora("cabeca").origin.y
	var golpear := func(qual: String, fase: int, p: float) -> void:
		g.ataque.golpe = g.dados()["golpes"][qual]
		for i in 40:
			g.ataque.fase = fase as Ataque.Fase
			g.ataque.p = p
			g._animar(DT)
	golpear.call("soco", Ataque.Fase.AVISA, 0.9)
	var certo := [g._vivo.corpo.agora("mao_e").origin.y > 1.8, g._vivo.corpo.agora("mao_d").origin.y > 1.8]
	golpear.call("soco", Ataque.Fase.DESCANSA, 0.3)
	certo.append_array([g._vivo.corpo.agora("mao_e").origin.y < 0.45, g._vivo.corpo.agora("mao_e").origin.z > 0.4, g._vivo.corpo.agora("cabeca").origin.y < cabeca - 0.15])
	golpear.call("pedrada", Ataque.Fase.AVISA, 0.9)
	certo.append_array([_tamanho(g, "pedra") > 0.5, g._vivo.corpo.agora("mao_d").origin.y > 1.6])
	golpear.call("pedrada", Ataque.Fase.BATE, 0.5)
	certo.append(_tamanho(g, "pedra") < 0.01)
	if certo.has(false):
		print("mão ", g._vivo.corpo.agora("mao_e").origin, " cabeça ", cabeca)
	_limpar()
	return _deu(certo)
