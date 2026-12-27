extends RefCounted
class_name Tocaias
# Onde moram os bichos de tocaia: a mesma árvore da mata e a mesma poça do pântano, sempre, em cada ilha. Quem chega perto encontra ela lá; quem venceu tem sossego por uns dias.

const QUADRA := 24            # m: no máximo uma em cada quadrado destes
const PARTE := {"aranha": 0.55, "sapo": 0.8}  # das quadras que têm lugar, quantas têm bicho
const NASCE := [17.0, 40.0]   # m de quem está mais perto
const ENTRE := 15.0           # m entre uma e outra
const LONGE_DE_CASA := 18.0   # m do que alguém construiu
const OLHA_A_CADA := 1.0
const DIAS := 2.0             # até voltar outra no lugar da que caiu
const GALHO := 3.2            # m do chão

var _fauna: Fauna
var _mundo: Mundo
var _objetos: Objetos
var _olha_em := 0.0
var _lugares: Dictionary = {}  # [espécie, quadra] -> Vector3, ou INF: não tem nenhuma
var _caiu: Dictionary = {}     # o mesmo -> Jogo.tempo em que pode voltar

func _init(fauna: Fauna, mundo: Mundo, objetos: Objetos) -> void:
	_fauna = fauna
	_mundo = mundo
	_objetos = objetos

static func de_tocaia(a: Animal) -> bool:
	return a is Aranha or a is Sapo or a is Morcego or a is Golem

func passo(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0 or not _objetos.montado():
		return
	_olha_em = OLHA_A_CADA
	var onde := _fauna._pessoa_para_nascer().corpo.position
	for especie: String in PARTE:
		_povoar(especie, onde)

func _povoar(especie: String, onde: Vector3) -> void:
	var vivos := _fauna.bichos.filter(func(a: Animal) -> bool: return a.especie == especie and not a.cerca.has_volume())
	if vivos.size() >= Ilhas.mora(especie, onde):
		return
	var alcance := ceili(NASCE[1] / QUADRA)
	var aqui := quadra(onde)
	for x in range(-alcance, alcance + 1):
		for z in range(-alcance, alcance + 1):
			var q := aqui + Vector2i(x, z)
			var p := lugar(especie, q)
			if p == Vector3.INF or Jogo.tempo < _caiu.get([especie, q], -INF):
				continue
			var longe := Fauna._distancia(p, Jogo.mais_perto(p).corpo.position)
			if longe < NASCE[0] or longe > NASCE[1] or vivos.any(func(a: Animal) -> bool: return Fauna._distancia(a.casa, p) < ENTRE) or not livre(especie, p):
				continue
			_nascer(especie, p, q)
			return

static func quadra(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / QUADRA), floori(p.z / QUADRA))

# O lugar de um destes nesta quadra; INF = nenhum. O mesmo sempre, na mesma ilha.
func lugar(especie: String, q: Vector2i) -> Vector3:
	var chave := [especie, q]
	if not _lugares.has(chave):
		if not _pedacos(q).keys().any(func(c: Vector2i) -> bool: return _objetos._por_chunk.has(c)):  # ilha que ainda não foi levantada
			return Vector3.INF
		_lugares[chave] = _escolher(especie, q) if _sorteio(especie, q, 0) < PARTE[especie] else Vector3.INF
	return _lugares[chave]

static func _sorteio(especie: String, q: Vector2i, k: int) -> float:
	return float(posmod(hash([Jogo.semente, especie, q.x, q.y, k]), 100003)) / 100003.0

func _escolher(especie: String, q: Vector2i) -> Vector3:
	return _poca(q) if especie == "sapo" else _arvore(q)

# Água do brejo, com margem perto: do mar e do meio do rio ele não gosta.
func _poca(q: Vector2i) -> Vector3:
	for k in 60:
		var c := Vector2i(q.x * QUADRA + int(_sorteio("sapo", q, 100 + k) * QUADRA), q.y * QUADRA + int(_sorteio("sapo", q, 200 + k) * QUADRA))
		var p := Vector3(c.x + 0.5, Mundo.NIVEL_AGUA, c.y + 0.5)
		if _mundo.bioma(p) == Terreno.Bioma.PANTANO and _tem_agua(c) and range(8).any(func(g: int) -> bool: return not _tem_agua(Vector2i((Vector2(c) + Vector2.from_angle(g * TAU / 8.0) * 3.0).round()))):
			return p
	return Vector3.INF

func _tem_agua(c: Vector2i) -> bool:
	return _mundo.bloco(Vector3i(c.x, Mundo.NIVEL_AGUA, c.y)) == Mundo.Bloco.AGUA and not _mundo.barra(Vector3i(c.x, Mundo.NIVEL_AGUA + 1, c.y))

func _arvore(q: Vector2i) -> Vector3:
	var melhor := Vector3.INF
	var menor := INF
	for c in _pedacos(q):
		for i: int in _objetos._por_chunk.get(c, []):
			var o: Dictionary = _objetos._originais[i]
			var p := Vector3(o["pos"]) + Vector3(0.5, 0, 0.5)
			if o["tipo"] != "arvore_mata" or quadra(p) != q or _mundo.bioma(p) != Terreno.Bioma.MATA:
				continue
			var nota := _sorteio("", Vector2i(o["pos"].x, o["pos"].z), 1)
			if nota < menor:
				menor = nota
				melhor = p
	return melhor

static func _pedacos(q: Vector2i) -> Dictionary:
	var quais := {}
	for x in range(0, QUADRA, 8):
		for z in range(0, QUADRA, 8):
			quais[Mundo.pedaco(q.x * QUADRA + x, q.y * QUADRA + z)] = true
	return quais

# Ainda dá pra morar aqui: a árvore está de pé, ou a poça tem água, não tem construção nem fogo por perto, e ninguém está olhando.
func livre(especie: String, p: Vector3) -> bool:
	var inteiro := _tem_agua(Vector2i(floori(p.x), floori(p.z))) if especie == "sapo" else _objetos.copa_em(Vector3i(p.floor())) != ""
	if not inteiro or _fauna.a_vista(p + Vector3.UP * 1.5):
		return false
	if _fauna.fogo_perto(p, LONGE_DE_CASA) != null or _mundo.selado(Vector3i(p.floor())):
		return false
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		if Fauna._distancia(e.position, p) < LONGE_DE_CASA:
			return false
	return not _tem_obra(p)

# Bloco posto por alguém: olha as colunas em volta, de 3 em 3.
func _tem_obra(p: Vector3) -> bool:
	for x in range(-12, 13, 3):
		for z in range(-12, 13, 3):
			var y := _mundo.altura(floori(p.x) + x, floori(p.z) + z)
			if Formas.de_obra(_mundo.bloco(Vector3i(floori(p.x) + x, y - 1, floori(p.z) + z))):
				return true
	return false

func _nascer(especie: String, p: Vector3, q: Vector2i) -> void:
	var a := _fauna.talvez_dourado(_fauna.criar(especie, p))
	var c := Vector3i(p.floor())
	if a is Aranha:
		(a as Aranha).morar(p, GALHO, func() -> bool: return _objetos.copa_em(c) != "")
	a.casa = p
	a.quintal = 9.0
	a.morreu.connect(func(_quem: Animal) -> void: _caiu[[especie, q]] = Jogo.tempo + DIAS * float(Dados.const_("dia_segundos")))
