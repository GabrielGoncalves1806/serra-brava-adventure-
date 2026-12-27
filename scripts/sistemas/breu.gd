extends RefCounted
class_name Breu
# Quem mora na caverna onde goblin não mora: trio de morcegos no teto, e golem encostado na parede das salas de baixo. Sempre nas mesmas salas, em cada ilha.
# Valem as regras das Tocas: longe da entrada, nascem fora da vista, luz acesa ou construção na sala impede, quem caiu demora a voltar, e tudo junto não passa de `Tocas.MAXIMO`.

const GOLEM := [0.0, 0.5, 0.75]       # por andar: das salas vazias, quantas têm um
const MORCEGO := [0.75, 0.9, 0.9]     # e das que sobram, quantas têm um trio
const LONGE_DA_BOCA := [36.0, 0.0, 0.0]
const TRIO := 3
const JUNTOS := {"morcego": 3, "golem": 1}  # vivos ao mesmo tempo
const FINGE := [[Mundo.Bloco.CARVAO], [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO], [Mundo.Bloco.FERRO, Mundo.Bloco.FERRO, Mundo.Bloco.ESTANHO]]  # de que minério, por andar
const TETO_ATE := 9
const ENTRE := 1.3                    # m de um morcego a outro

class Ninho extends Tocas.Toca:
	var especie := ""
	var minerio := 0

var lista: Array[Ninho] = []
var _tocas: Tocas
var _mundo: Mundo

func _init(tocas: Tocas, mundo: Mundo) -> void:
	_tocas = tocas
	_mundo = mundo
	for especie: String in JUNTOS:
		Modelos.partes(especie)  # monta o corpo agora, e não na hora em que aparecem

func morar(especie: String, lugar: Vector3, raio: float, minerio := 0) -> void:
	var n := Ninho.new()
	n.especie = especie
	n.lugar = lugar
	n.raio = raio
	n.quantos = TRIO if especie == "morcego" else 1
	n.vivos = n.quantos
	n.minerio = minerio
	lista.append(n)

# vazias = as salas sem goblin: {pos, raio, andar, longe = m da boca mais perto}
func das_salas(vazias: Array[Dictionary], semente: int) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(semente * 131 + 7)
	for s in vazias:
		var andar: int = s["andar"]
		var dado := sorte.randf()
		var outro := sorte.randf()
		var qual: int = FINGE[andar][sorte.randi() % FINGE[andar].size()]
		if dado < GOLEM[andar]:
			morar("golem", s["pos"], s["raio"], qual)
		elif outro < MORCEGO[andar] and s["longe"] > LONGE_DA_BOCA[andar]:
			morar("morcego", s["pos"], s["raio"])
	_garantir("golem", vazias)
	_garantir("morcego", vazias)

# Toda ilha tem ao menos um de cada, se sobrou sala: na mais funda e mais longe da entrada que o outro não precise.
func _garantir(especie: String, vazias: Array[Dictionary]) -> void:
	if lista.any(func(n: Ninho) -> bool: return n.especie == especie):
		return
	var livres := vazias.filter(func(s: Dictionary) -> bool:
		var de_quem := lista.filter(func(n: Ninho) -> bool: return n.lugar == s["pos"])
		return de_quem.is_empty() or lista.filter(func(n: Ninho) -> bool: return n.especie == de_quem[0].especie).size() > 1)
	if livres.is_empty():
		return
	livres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["andar"] * 1000.0 + a["longe"] > b["andar"] * 1000.0 + b["longe"])
	var s: Dictionary = livres[0]
	lista = lista.filter(func(n: Ninho) -> bool: return n.lugar != s["pos"])
	morar(especie, s["pos"], s["raio"], FINGE[s["andar"]][0])

func passo(gente: Array[Pessoa]) -> void:
	for n in lista:
		_tocas.cuidar(n, gente)
		if n.bichos.is_empty() and n.vivos > 0 and _tocas.da_pra_nascer(n, gente):
			_povoar(n)

func _povoar(n: Ninho) -> void:
	var vivos := Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == n.especie and not a.cerca.has_volume()).size()
	if vivos + n.vivos > JUNTOS[n.especie]:
		return
	n.tenta_em = Jogo.tempo + Tocas.TENTA_A_CADA
	var chao := Trilha.chao(_mundo, Vector3i(_tocas._livre_perto(n.lugar).floor()), ceili(n.raio * 1.6), 400).keys()
	chao = chao.filter(func(c: Vector3i) -> bool: return Fauna._distancia(Trilha.meio(c), n.lugar) < n.raio + 1.0)
	chao.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return hash(a) < hash(b))  # o mesmo canto sempre
	Jogo.fauna._bandos += 1
	if n.especie == "golem":
		_por_golem(n, chao)
	else:
		_por_morcegos(n, chao)
	for a in n.bichos:
		a.bando = Jogo.fauna._bandos
		a.lider = a == n.bichos[0]
		a.morreu.connect(_tocas.caiu.bind(n))

# De costas pra uma parede, com espaço na frente.
func _por_golem(n: Ninho, chao: Array) -> void:
	for c: Vector3i in chao:
		for d in Trilha.LADOS:
			if not _mundo.barra(c + d) or not _mundo.barra(c + d + Vector3i.UP) or _mundo.barra(c - d) or _mundo.barra(c - d * 2) or _mundo.barra(c + Vector3i(0, 2, 0)):
				continue
			if _tocas._tem_gente(Trilha.meio(c)) or _mundo.coberto(Trilha.meio(c)):
				break
			var g: Golem = Jogo.fauna.criar("golem", Trilha.meio(c))
			g.fingir(n.minerio, atan2(-d.x, -d.z))
			Jogo.fauna.talvez_dourado(g)
			n.bichos.append(g)
			return

func _por_morcegos(n: Ninho, chao: Array) -> void:
	var pontos: Array[Vector3] = []
	for c: Vector3i in chao:
		var alto := 0
		while alto < TETO_ATE and not _mundo.barra(c + Vector3i(0, alto, 0)):
			alto += 1
		var p := Trilha.meio(c) + Vector3.UP * alto
		if alto < 3 or alto >= TETO_ATE or _mundo.coberto(Trilha.meio(c)) or pontos.any(func(q: Vector3) -> bool: return Fauna._distancia(p, q) < ENTRE) or _tocas._tem_gente(p + Vector3.DOWN * 2.0):
			continue
		pontos.append(p)
		if pontos.size() == n.vivos:
			break
	if pontos.size() < n.vivos:
		return
	for p in pontos:
		var b: Morcego = Jogo.fauna.talvez_dourado(Jogo.fauna.criar("morcego", p + Vector3.DOWN))
		b.pendurar_em(p)
		n.bichos.append(b)
