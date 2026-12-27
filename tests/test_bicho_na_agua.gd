extends RefCounted
# Bicho de terra que cai na água boia e sai pra beira (tarefa H13). Quem sabe nadar, voa ou finge de pedra fica como estava.

const MEIO := Vector3(64.5, 34, 64.5)
const DT := 1.0 / 60.0
const DE_FORA := ["sapo", "morcego", "golem", "rei_da_mina", "dragao", "aranha_rainha"]  # nada, voa, é de pedra, ou não sai da dungeon

var fauna: Fauna
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

# Um rio de 5 blocos de largura, de x 66 a 70.
func _montar(fundo: int) -> void:
	var m := Mundo.new()
	for x in 128:
		for z in 128:
			for y in [30, 31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AGUA if absi(x - 68) <= 2 and y >= 34 - fundo else Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(m)
	Jogo.inventario = j.inventario
	j.corpo.position = MEIO + Vector3(-40, 0, 0)
	fauna = Fauna.new()
	fauna.sorte.seed = 3
	fauna.montar(m)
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

func test_quem_cai_na_agua_sai_sozinho() -> bool:
	var ruins := []
	for fundo: int in [1, 2]:
		_montar(fundo)
		for especie: String in Animal.ESPECIES:
			if especie in DE_FORA:
				continue
			var a := fauna.criar(especie, MEIO + Vector3(4.0, -fundo, 0))
			a.casa = MEIO + Vector3(-4, 0, 0)
			if a is Mimico:
				(a as Mimico).fechado = false
			var seco := 0.0
			var levou := 0.0
			while levou < 10.0 and seco < 1.0:   # um segundo inteiro em terra: saiu mesmo
				a._physics_process(DT)
				Jogo.tempo += DT
				levou += DT
				seco = 0.0 if a._molha(a.corpo.position) or not a.corpo.no_chao and seco == 0.0 else seco + DT
			if seco < 1.0 or levou > 6.0:
				ruins.append("%s em %d de água: %.1f s" % [especie, fundo, levou])
			fauna.sumir(a)
		_limpar()
	return _deu([ruins.is_empty()], str(ruins))

# Seco não conta como caído: nem em terra, nem em caverna embaixo de lago, nem quem mora numa sala.
func test_em_terra_ninguem_nada() -> bool:
	_montar(2)
	var a := fauna.criar("lobo", MEIO)
	var certo := [not a.caiu_na_agua()]
	a.corpo.position = Vector3(68.5, 32, 64.5)
	certo.append(a.caiu_na_agua())
	a.cerca = AABB(Vector3(60, 30, 60), Vector3(12, 8, 12))
	certo.append(not a.caiu_na_agua())
	a.cerca = AABB()
	for y in [27, 28, 29]:
		Jogo.mundo.definir_bloco(Vector3i(68, y, 64), Mundo.Bloco.AR)
	a.corpo.position = Vector3(68.5, 27, 64.5)
	certo.append(not a.caiu_na_agua())
	var s := fauna.criar("sapo", Vector3(68.5, 32, 64.5))
	certo.append(not s.caiu_na_agua())
	_limpar()
	return _deu(certo)
