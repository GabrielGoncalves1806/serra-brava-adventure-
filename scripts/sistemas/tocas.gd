extends Node3D
class_name Tocas
# Onde os bandos moram: salas fechadas e escuras, com uma fogueirinha no meio. As da caverna saem do plano dela; a sala de uma ruína entra por morar().
# Luz de gente acesa na sala, ou qualquer construção nela, e ninguém nasce ali.

const DIAS := 3                    # até quem caiu ser trocado por outro
const MAXIMO := 8                  # vivos ao mesmo tempo, somando todas, e os morcegos e o golem do Breu
const NASCE_ATE := 34.0            # m de quem está mais perto
const NASCE_DE := 9.0
const NO_ESCURO := 26.0            # mais longe que isto, sem luz, ninguém vê ninguém nascer; o túnel reto entre duas salas passa de 30
const MESMO_ANDAR := 8.0           # m de altura entre a pessoa e a sala
const SOME_A := 46.0
const SOME_ANDAR := 14.0
const FECHADO := 3.0               # m de rocha, ou de teto, em cima da cabeça
const LONGE_DA_BOCA := [44.0, 0.0, 0.0]  # por andar: nas rasas, só bem longe da entrada
const PARTE := [0.75, 0.75, 0.5]   # quantas das salas de cada andar
const OLHA_A_CADA := 0.5
const TENTA_A_CADA := 3.0          # s: procurar lugar custa caro

class Toca:
	var lugar: Vector3             # o meio da sala, no chão
	var raio: float
	var quantos: int
	var vivos: int
	var volta_em := 0.0            # Jogo.tempo em que a sala enche de novo
	var tenta_em := 0.0
	var bichos: Array[Animal] = []
	var casa := Vector3.INF        # a célula livre mais perto do meio: é onde fica o fogo
	var fogo: Fogo
	var acampamento: Node3D

	func meio() -> Vector3:
		return lugar if casa == Vector3.INF else casa

var lista: Array[Toca] = []
var _mundo: Mundo
var _objetos: Objetos
var _olha_em := 0.0
var breu: Breu                     # quem mora nas salas que sobraram
var falsos: BausFalsos             # e o baú que não é baú, no que sobrou delas

func montar(mundo: Mundo, objetos: Objetos) -> void:
	_mundo = mundo
	_objetos = objetos
	breu = Breu.new(self, mundo)
	falsos = BausFalsos.new(self, mundo)
	add_to_group("persistente")
	Esqueleto._pronto("goblin")  # monta o corpo agora, e não na hora em que aparecem
	var c := Terreno.da(Jogo.semente).cavernas
	_das_cavernas(c.salas, c.bocas, Jogo.semente, Vector2i.ZERO)
	falsos.das_ruinas(Terreno.da(Jogo.semente).ruinas.lista, Jogo.semente)

# As de uma ilha nova.
func somar(ilha: Ilha) -> void:
	if Ilhas.MORAM[ilha.info["id"]].get("goblin", 0) > 0:
		for j in ilha.janelas:
			_das_cavernas(j["salas"], j["bocas"], j["semente"], j["de"])

# Mais um lugar com bando: o meio da sala, no chão, e o raio dela.
func morar(lugar: Vector3, raio: float, quantos: int) -> void:
	var t := Toca.new()
	t.lugar = lugar
	t.raio = raio
	t.quantos = quantos
	t.vivos = quantos
	t.casa = _livre_perto(lugar)
	lista.append(t)

# As mesmas sempre na mesma ilha. de = onde o plano da caverna começa no mundo.
func _das_cavernas(salas: Array, bocas: Array, semente: int, de: Vector2i) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(semente * 97 + 3)
	var vazias: Array[Dictionary] = []
	for andar in salas.size():
		for s: Dictionary in salas[andar]:
			var mora: bool = sorte.randf() < PARTE[andar]
			var quantos := 3 if andar == 0 else sorte.randi_range(3, 4)
			var na_entrada: bool = bocas.any(func(b: Dictionary) -> bool: return Fauna._distancia(Vector3(b["pos"]), s["pos"]) < LONGE_DA_BOCA[andar])
			var aqui := (s["pos"] as Vector3) + Vector3(de.x, 0, de.y)
			if mora and not na_entrada:
				morar(aqui, s["raio"], quantos)
			else:
				vazias.append({"pos": aqui, "raio": s["raio"], "andar": andar, "longe": bocas.reduce(func(m: float, b: Dictionary) -> float: return minf(m, Fauna._distancia(Vector3(b["pos"]), s["pos"])), INF)})
	breu.das_salas(vazias, semente)
	falsos.das_salas(vazias, semente)

func _physics_process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0 or Jogo.fauna == null or not _objetos.montado():
		return
	_olha_em = OLHA_A_CADA
	var gente := Jogo.fauna._gente()
	if gente.is_empty():
		return
	for t in lista:
		if t.fogo != null:
			t.fogo.acender(t.vivos > 0)
		if cuidar(t, gente):
			continue
		if not gente.any(func(p: Pessoa) -> bool: return _perto(p, t.lugar, SOME_A, SOME_ANDAR)):
			_desmanchar(t)
		elif t.vivos > 0 and da_pra_nascer(t, gente):
			_encher(t)
	breu.passo(gente)
	falsos.passo(gente)

# Quem caiu volta depois de uns dias, e quem ficou longe de todo mundo some. true = tem gente dela viva por aí.
func cuidar(t: Toca, gente: Array[Pessoa]) -> bool:
	if t.vivos < t.quantos and Jogo.tempo >= t.volta_em and t.bichos.is_empty():
		t.vivos = t.quantos
	for g in t.bichos.duplicate():
		if not gente.any(func(p: Pessoa) -> bool: return _perto(p, g.corpo.position, SOME_A, SOME_ANDAR)):
			t.bichos.erase(g)
			Jogo.fauna.sumir(g)
	return not t.bichos.is_empty()

# Alguém chegando, vaga no limite, ninguém olhando, e a sala não é de ninguém?
func da_pra_nascer(t: Toca, gente: Array[Pessoa]) -> bool:
	if Jogo.tempo < t.tenta_em or not gente.any(func(p: Pessoa) -> bool: return _perto(p, t.lugar, NASCE_ATE, MESMO_ANDAR)):
		return false
	var vivos := Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a is Goblin or a is Morcego or a is Golem).size()
	return vivos + t.vivos <= MAXIMO and not _tem_gente(t.meio()) and not ocupada(t) and not _mundo.selado(Vector3i(t.meio().floor()))

func _perto(p: Pessoa, onde: Vector3, metros: float, andar: float) -> bool:
	return absf(p.corpo.position.y - onde.y) < andar and Fauna._distancia(p.corpo.position, onde) < metros

# Alguém acendeu uma luz ou construiu alguma coisa aqui?
func ocupada(t: Toca) -> bool:
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		if absf(e.position.y - t.lugar.y) < 5.0 and Fauna._distancia(e.position, t.lugar) < t.raio + 1.5:
			return true
	return false

func _encher(t: Toca) -> void:
	t.tenta_em = Jogo.tempo + TENTA_A_CADA
	var onde := cantos(t.lugar, t.raio, t.vivos)
	if onde.size() < t.vivos:
		return
	t.casa = _livre_perto(t.lugar)
	_acampar(t)
	Jogo.fauna._bandos += 1
	for i in t.vivos:
		var g: Goblin = Jogo.fauna.talvez_dourado(Jogo.fauna.criar("goblin", onde[i]))
		g.bando = Jogo.fauna._bandos
		g.lider = i == 0
		g.casa = t.casa
		g.quintal = t.raio
		g.fogo = t.casa
		g.morreu.connect(_ao_morrer.bind(t))
		t.bichos.append(g)

func caiu(quem: Animal, t: Toca) -> void:
	t.bichos.erase(quem)
	t.vivos -= 1
	t.volta_em = Jogo.tempo + DIAS * float(Dados.const_("dia_segundos"))

func _ao_morrer(quem: Animal, t: Toca) -> void:
	caiu(quem, t)
	if t.vivos == 0:
		Eventos.aviso.emit("O bando caiu!" if ocupada(t) else "O bando caiu! Uma tocha acesa aqui não deixa eles voltarem")

# Alguém perto demais, ou vendo este lugar, olhe pra onde olhar?
func _tem_gente(p: Vector3) -> bool:
	return Jogo.fauna._gente().any(func(q: Pessoa) -> bool:
		var longe := q.corpo.position.distance_to(p)
		return longe < NASCE_DE or longe < NO_ESCURO and Atencao.ve_daqui(_mundo, q.corpo.position + Vector3.UP * 1.6, p + Vector3.UP))

# `quantos` cantos em que dá pra nascer, sorteados: chão ligado ao meio da sala, com teto, fora da vista e de cima de ninguém.
func cantos(lugar: Vector3, raio: float, quantos: int) -> Array[Vector3]:
	var achados: Array[Vector3] = []
	var chao := Trilha.chao(_mundo, Vector3i(_livre_perto(lugar).floor()), ceili(raio * 1.6), 400).keys()
	while achados.size() < quantos and not chao.is_empty():
		var k := Jogo.fauna.sorte.randi_range(0, chao.size() - 1)
		var p := Trilha.meio(chao[k])
		chao[k] = chao[-1]
		chao.pop_back()
		var longe := Fauna._distancia(p, lugar)
		if longe < 1.3 or longe > raio or _mundo.fundo(p + Vector3.UP) < FECHADO or _mundo.coberto(p):
			continue
		if _tem_gente(p):
			continue
		achados.append(p)
	return achados

# O meio pode ter minério ou cristal em cima: a célula de pisar mais perto.
func _livre_perto(lugar: Vector3) -> Vector3:
	var melhor := lugar
	var menor := INF
	var c := Vector3i((lugar + Vector3.UP * 0.1).floor())
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in [0, 1, -1]:
				var n := c + Vector3i(x, y, z)
				var d := float(x * x + z * z) + absf(y) * 0.5
				if d < menor and not _mundo.barra(n) and not _mundo.barra(n + Vector3i.UP) and _mundo.barra(n + Vector3i.DOWN):
					menor = d
					melhor = Trilha.meio(n)
	return melhor

# Fogueirinha e ossos. Só desenho: não ocupa lugar.
func _acampar(t: Toca) -> void:
	_desmanchar(t)
	t.acampamento = Node3D.new()
	add_child(t.acampamento)
	for m: Array in [["fogueira", Vector3.ZERO, 0.0, 0.8], ["ossada", Vector3(1.3, 0, 0.5), 0.9, 0.6]]:
		var malha := MeshInstance3D.new()
		malha.mesh = Modelos.malha(m[0])
		malha.position = t.casa + m[1]
		malha.rotation.y = m[2]
		malha.scale = Vector3.ONE * m[3]
		t.acampamento.add_child(malha)
	t.fogo = Fogo.da_fogueira()
	t.fogo.position = t.casa
	t.fogo.scale = Vector3.ONE * 0.8
	t.fogo._forca = 1.7  # a sala é escura
	t.acampamento.add_child(t.fogo)
	_mundo.sombrear(t.acampamento, t.casa)

func _desmanchar(t: Toca) -> void:
	if t.acampamento != null:
		t.acampamento.queue_free()
		t.acampamento = null
		t.fogo = null

func id_save() -> StringName:
	return &"tocas"

# Só as que não estão cheias, contadas do meio da ilha, que pode mudar de número quando o mapa crescer.
func salvar() -> Dictionary:
	var faltando := []
	for t: Toca in lista + breu.lista + falsos.lista:
		if t.vivos < t.quantos:
			faltando.append([floori(t.lugar.x) - Mundo.MEIO, floori(t.lugar.y), floori(t.lugar.z) - Mundo.MEIO, t.vivos, t.volta_em])
	return {"faltando": faltando}

func carregar(d: Dictionary) -> void:
	for t: Toca in lista + breu.lista + falsos.lista:
		for g in t.bichos:
			Jogo.fauna.sumir(g)
		t.bichos.clear()
		_desmanchar(t)
		t.vivos = t.quantos
		t.volta_em = 0.0
		t.tenta_em = 0.0
		for f: Array in d.get("faltando", []):
			if int(f[0]) == floori(t.lugar.x) - Mundo.MEIO and int(f[1]) == floori(t.lugar.y) and int(f[2]) == floori(t.lugar.z) - Mundo.MEIO:
				t.vivos = clampi(int(f[3]), 0, t.quantos)
				t.volta_em = f[4]
