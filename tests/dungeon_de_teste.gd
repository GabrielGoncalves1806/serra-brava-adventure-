extends RefCounted
# Uma dungeon de prova num mundo chato de pedra, com gente, bicho e item no chão. Os testes contam os passos na mão.

const CHAO := 40
const PE := 14
const DT := 1.0 / 60.0

static var _pedra := PackedByteArray()
static var _topo := PackedByteArray()

var mundo: Mundo
var j: Jogador
var d: Masmorra

static func chato() -> Mundo:
	if _pedra.is_empty():
		_pedra.resize(Mundo.AREA * CHAO)
		_pedra.fill(Mundo.Bloco.PEDRA)
		_pedra.resize(Mundo.CASA)
		_topo.resize(Mundo.AREA)
		_topo.fill(CHAO - 1)
	var m := Mundo.new()
	m.iniciar(_pedra, {}, PackedByteArray(), _topo)
	return m

func montar(semente: int, giro := 0, salvo := {}, qual := "prova") -> Masmorra:
	mundo = chato()
	Jogo.mundo = mundo
	Jogo.semente = semente
	Jogo.tempo = 5.0
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(mundo)
	j = Jogador.new()
	Jogo.jogador = j
	j.montar(mundo)
	Jogo.pessoas.append(j)
	Jogo.inventario = j.inventario
	Jogo.fauna = Fauna.new()
	Jogo.fauna.sorte.seed = semente
	Jogo.fauna.montar(mundo)
	Jogo.masmorras = Masmorras.new()
	Jogo.masmorras.montar(mundo)
	if salvo.is_empty() and Dados.masmorra(qual).has("cresce"):
		var achou := Raizame.achar(Lote.new(mundo, Rect2i(30, 30, 196, 196)), qual, semente, func(l: Dictionary) -> float: return -Vector2(l["porta"].x, l["porta"].z).distance_to(Vector2(128, 128)))
		d = Jogo.masmorras.por(achou[0], achou[1])
	elif salvo.is_empty():
		var p := Planta.gerar(qual, semente)
		d = Jogo.masmorras.por(p, {"canto": Vector3i(120, PE, 120), "giro": giro, "desce": CHAO - PE - 1 - Alvenaria.pe_da_escada(p).y})
	else:
		Jogo.masmorras.preparar(salvo)
		mundo.carregar(salvo["mundo"])
		Jogo.masmorras.carregar(salvo["masmorras"])
		d = Jogo.masmorras.lista[0]
	j._pular_pra(Trilha.meio(dentro(Planta.ENTRADA)))
	if salvo.is_empty():  # do save, quem diz onde a pessoa está é o teste, antes de a dungeon olhar
		olhar()
	return d

func limpar() -> void:
	Jogo.masmorras.free()
	Jogo.masmorras = null
	Jogo.fauna.free()
	Jogo.fauna = null
	Jogo.pessoas.clear()
	j.free()
	Jogo.jogador = null
	Jogo.construcao.free()
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.drops = null
	mundo.free()
	Jogo.mundo = null
	Jogo.semente = 0
	Jogo.tempo = 0.0

func salvo() -> Dictionary:
	return JSON.parse_string(JSON.stringify({"masmorras": Jogo.masmorras.salvar(), "mundo": mundo.salvar()}))

# Perto da porta de cima, fora do meio, onde nunca tem nada: a célula de pisar mais perto do centro da sala.
func dentro(sala: int) -> Vector3i:
	var m := d.miolo(sala)
	var meio := Vector3i(m.get_center())
	meio.y = int(m.position.y)
	if d.planta.livre:
		meio = Vector3i(d.meio_da_sala(sala))
	for longe in 6:
		for x in range(-longe, longe + 1):
			for z in range(-longe, longe + 1):
				var c := meio + Vector3i(x, 0, z)
				if not mundo.barra(c) and not mundo.ocupados.has(c) and d.pecas.all(func(p: Dictionary) -> bool: return p["onde"] != c):
					return c
	return meio

func ir(c: Vector3i) -> void:
	j._pular_pra(Trilha.meio(c))
	olhar()

func olhar() -> void:
	d.vivas.olhar()

# Aonde se chega a pé de onde se está: {célula: a anterior}
func chao() -> Dictionary:
	return Trilha.chao(mundo, Vector3i((j.corpo.position + Vector3.UP * 0.1).floor()), 400, 12000)  # a escada dá na rua, e a rua também conta

# Uma mureta em volta da boca da escada: na dungeon comprida, andar pela rua inteira come o limite de `chao`, e o tempo do teste.
func fechar_a_rua() -> void:
	var boca := d.porta_de_fora()
	var novos := {}
	for x in range(-5, 6):
		for z in range(-5, 6):
			for y in 3 if maxi(absi(x), absi(z)) == 5 else 0:
				novos[boca + Vector3i(x, y, z)] = Mundo.Bloco.PEDRA
	mundo.assentar(novos)

func salas_de(ate: Dictionary) -> Dictionary:
	var lista := {}
	for c: Vector3i in ate:
		var s := d.sala_em(Vector3(c) + Vector3.ONE * 0.5)
		if s >= 0 and not lista.has(s):
			lista[s] = c
	return lista

func matar(sala: int) -> void:
	for a: Animal in d.vivas.salas[sala].bichos.duplicate():
		a.apanhar(9999.0, j.corpo.position)
	olhar()

# Uma célula alcançável do lado desta, ou null.
func do_lado(ate: Dictionary, onde: Vector3i) -> Variant:
	for l in Trilha.LADOS:
		if ate.has(onde + l):
			return onde + l
	return null
