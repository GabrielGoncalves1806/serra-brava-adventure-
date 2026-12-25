extends RefCounted
# O ar de cada bioma, e a mata que não é segura nem de dia (tarefa I3).

const MEIO := Vector3(128.5, 34, 128.5)
const DIA := 60.0

var fauna: Fauna

# Mundo plano: mata pra x >= 140, campo no resto.
func _montar(tempo := DIA, onde := MEIO) -> void:
	var m := Mundo.new()
	m.biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.biomas.fill(Terreno.Bioma.CAMPO)
	for x in range(60, 200):
		for z in range(60, 200):
			for y in [31, 32, 33]:
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.TERRA
			if x >= 140:
				m.biomas[x + z * Mundo.TAM.x] = Terreno.Bioma.MATA
	Jogo.mundo = m
	Jogo.tempo = tempo
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	Jogo.jogador = Jogador.new()
	Jogo.jogador.montar(m)
	Jogo.inventario = Jogo.jogador.inventario
	Jogo.jogador.corpo.position = onde
	fauna = Fauna.new()
	fauna.sorte.seed = 11
	fauna.montar(m)
	fauna._nasce_em = 99999.0
	Jogo.fauna = fauna

func _limpar() -> void:
	Jogo.fauna = null
	fauna.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _passar(segundos: float) -> void:
	for i in int(segundos * 20):
		Jogo.tempo += 0.05
		Jogo.jogador.status.vida = 100.0
		fauna._physics_process(0.05)
		for a: Animal in fauna.bichos.duplicate():
			a._physics_process(0.05)

func _lobos() -> Array:
	return fauna.bichos.filter(func(a: Animal) -> bool: return a is Lobo)

func test_a_luz_muda_devagar() -> bool:
	_montar()
	var c := Clima.new()
	c.passar(0.0)
	var no_campo := c.sol
	Jogo.jogador.corpo.position = Vector3(150.5, 34, 128.5)
	c.passar(0.1)
	var certo := no_campo == 1.0 and c.sol > 0.85  # não pisca
	for i in 80:
		c.passar(0.1)
	certo = certo and c.sol < 0.6 and c.nevoa_ate < 130.0
	var na_mata := c.sol
	Jogo.jogador.corpo.position = MEIO
	for i in 80:
		c.passar(0.1)
	certo = certo and absf(c.sol - 1.0) < 0.02 and na_mata < c.sol
	c.free()
	_limpar()
	return certo

func test_lobo_de_dia_so_na_mata() -> bool:
	_montar(DIA, Vector3(170.5, 34, 128.5))
	_passar(70.0)
	var na_mata := _lobos().size()
	var fora := _lobos().filter(func(l: Lobo) -> bool: return Jogo.mundo.bioma(l.corpo.position) != Terreno.Bioma.MATA).size()
	_limpar()
	_montar(DIA, Vector3(80.5, 34, 128.5))
	_passar(40.0)
	var no_campo := _lobos().size()
	_limpar()
	if na_mata < 1 or na_mata > 2 or fora > 0 or no_campo > 0:
		print("de dia: na mata ", na_mata, " (fora dela ", fora, "), no campo ", no_campo)
		return false
	return true

# Ele ataca dentro da mata, e desiste quando a gente sai pro sol.
func test_lobo_nao_sai_da_mata_de_dia() -> bool:
	_montar(DIA, Vector3(160.5, 34, 128.5))
	fauna._lobo_em = 99999.0
	var l: Lobo = fauna.criar("lobo", Vector3(170.5, 34, 128.5))
	_passar(1.0)
	var certo := l.estado == Animal.Estado.ATACA
	Jogo.jogador.corpo.position = Vector3(110.5, 34, 128.5)
	l.corpo.position = Vector3(120.5, 34, 128.5)
	_passar(1.0)
	certo = certo and (not is_instance_valid(l) or l.is_queued_for_deletion() or l.estado == Animal.Estado.FOGE)
	_limpar()
	return certo

func test_avisa_uma_vez_por_bioma() -> bool:
	_montar()
	Jogo.construcao.montar(Jogo.mundo)
	Jogo.progressao = Progressao.new()
	Engine.get_main_loop().root.add_child(Jogo.progressao)
	var avisos := []
	var ouvir := func(t: String) -> void: avisos.append(t)
	Eventos.aviso.connect(ouvir)
	var c := Clima.new()
	for volta in 3:
		for x: float in [150.5, 128.5]:
			Jogo.jogador.corpo.position = Vector3(x, 34, 128.5)
			for i in 40:
				c.passar(0.1)
	var certo: bool = avisos.size() == 1 and avisos[0].begins_with("Mata")
	if not certo:
		print(avisos)
	Eventos.aviso.disconnect(ouvir)
	c.free()
	Jogo.progressao.free()
	Jogo.progressao = null
	Jogo.concluidos = []
	_limpar()
	return certo
