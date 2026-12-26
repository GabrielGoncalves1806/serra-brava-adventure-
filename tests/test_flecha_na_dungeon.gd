extends RefCounted
# A flecha dentro da dungeon (tarefa L115): o chefe só a sente de olho aberto, não muda o jeito por causa dela, e quem não sai da sala não serve de alvo pra quem está fora.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const DT := Dungeon.DT

var t := Dungeon.new()
var chefe: Ogro
var acertos: Array = []

func _entrar(longe := 5.0) -> void:
	var d := t.montar(3)
	Jogo.flechas = Flechas.new()
	Jogo.flechas.montar(t.mundo)
	Jogo.flechas.quebra = 0.0
	var grande: int = d.planta.portas_de(Planta.CHEFE)[0]
	d.estado.abertas[grande] = true
	t.ir(t.dentro(Planta.CENTRO))
	chefe = d.vivas.salas[Planta.CHEFE].bichos[0]
	t.j._pular_pra(chefe.corpo.position + Vector3(longe, 0, 0))
	t.olhar()
	acertos.clear()
	Eventos.acertou.connect(_contar)

func _sair() -> void:
	Eventos.acertou.disconnect(_contar)
	Jogo.flechas.free()
	Jogo.flechas = null
	t.limpar()

func _contar(_bicho: Animal, dano: float, _forca: float, _cansado: bool) -> void:
	acertos.append(dano)

func _deu(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo, " ", acertos)
	return not certo.has(false)

# Uma flecha de verdade, solta de onde a pessoa está, até bater.
func _flechar() -> void:
	var de := t.j.corpo.position + Vector3.UP * 1.5
	Jogo.flechas.atirar(t.j, &"flecha", de, Flechas.mirar(de, chefe.caixa().get_center(), 1.0), 1.0)
	for i in 40:
		if Jogo.flechas.voando().is_empty():
			break
		Jogo.flechas.passo(DT)

func _passo() -> void:
	t.j.status.vida = 100.0
	Jogo.tempo += DT
	chefe._physics_process(DT)

func _esperar(aberto: bool) -> bool:
	for i in 1500:
		_passo()
		if chefe.ponto.aberto == aberto:
			return true
	return false

func _no_chao() -> int:
	return Jogo.drops.lista().reduce(func(n: int, d: Drop) -> int: return n + (d.n if d.id == &"flecha" else 0), 0)

func test_de_olho_fechado_nada_e_aberto_machuca() -> bool:
	_entrar()
	var cheia := chefe.vida
	var certo := [not chefe.ponto.aberto]
	for k in 3:
		_flechar()
	certo.append_array([chefe.vida == cheia, acertos.is_empty(), _no_chao() == 3])  # resvalou, e a flecha está no chão
	certo.append(_esperar(true))
	t.j._pular_pra(chefe.corpo.position + Vector3(4, 0, 0))
	_flechar()
	certo.append_array([acertos == [5.0], is_equal_approx(chefe.vida, cheia - 5.0), _no_chao() == 3])  # esta ficou nele
	_sair()
	return _deu(certo)

# Um minuto de flecha, de olho aberto e fechado: ele não sara, não larga a briga e não passa a correr.
func test_a_flecha_nao_muda_o_jeito_do_chefe() -> bool:
	_entrar()
	var certo := []
	var menor := chefe.vida
	var rapido := 0.0
	for i in int(60.0 / DT):
		if i % 80 == 0:
			chefe.flechado(5.0, t.j.corpo.position, Flechas.LEVE)
		var de := chefe.corpo.position
		_passo()
		if chefe.ataque.fase == Ataque.Fase.NADA:
			rapido = maxf(rapido, Fauna._distancia(de, chefe.corpo.position) / DT)
		if chefe.vida > menor + 0.01:
			certo.append(false)
		menor = minf(menor, chefe.vida)
	var pressa: float = maxf(chefe.dados()["corrida"], chefe.dados()["furia"]["corrida"])
	certo.append_array([menor < chefe.vida_cheia(), chefe._nao_chega <= 0.0, chefe._some <= 0.0, rapido <= pressa + 0.6])
	if certo.has(false):
		print("vida ", menor, " de ", chefe.vida_cheia(), ", ", rapido, " m/s")
	_sair()
	return _deu(certo)

# De fora da sala, quem não sai dela não alcança: o goblin passa a jogar pedra, em vez de ficar parado na porta.
func test_de_fora_da_sala_ninguem_fica_parado_na_porta() -> bool:
	_entrar()
	var g := Jogo.fauna.criar("goblin", chefe.corpo.position) as Goblin
	g.cerca = AABB(chefe.corpo.position - Vector3(3, 0, 3), Vector3(6, 4, 6))
	var fora := Pessoa.new()
	fora.corpo = CorpoVoxel.new()
	fora.corpo.position = chefe.corpo.position + Vector3(9, 0, 0)
	var dentro := Pessoa.new()
	dentro.corpo = CorpoVoxel.new()
	dentro.corpo.position = chefe.corpo.position + Vector3(2, 0, 0)
	var certo := [not g._alcanca(fora), g._alcanca(dentro)]
	for p: Pessoa in [fora, dentro]:
		p.corpo.free()
		p.free()
	_sair()
	return _deu(certo)

# De cima, o teto da sala não se desenha; a flecha continua batendo nele.
func test_o_teto_escondido_segura_a_flecha() -> bool:
	_entrar()
	t.mundo.corte = t.j.corpo.position.y + 2.5
	var de := t.j.corpo.position + Vector3.UP * 1.5
	Jogo.flechas.atirar(t.j, &"flecha", de, Vector3(0.05, 1, 0).normalized(), 1.0)
	var alto := de.y
	for i in 200:
		if Jogo.flechas.voando().is_empty():
			break
		Jogo.flechas.passo(DT)
		if not Jogo.flechas.voando().is_empty():
			alto = maxf(alto, Jogo.flechas.voando()[0].position.y)
	var certo := [Jogo.drops.lista().size() == 1, alto < Dungeon.CHAO]
	if certo.has(false):
		print("subiu a ", alto - de.y, " m; no chão ", Jogo.drops.lista().size())
	t.mundo.corte = INF
	_sair()
	return _deu(certo)
