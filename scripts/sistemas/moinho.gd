extends RefCounted
class_name Moinho
# As pás que um moinho tem presas, e se o vento chega nelas. Cada pá dá 1 de força.

const PA := &"pa_moinho"
const CABE := 8
const ORDEM := [0, 4, 2, 6, 1, 5, 3, 7]  # em que encaixe do cubo cada uma entra: uma em frente da outra
const EIXO := Vector3(0, 8, 1.95)        # o meio do cubo, a partir do pé da torre
const PONTA := 4.75                      # m do eixo à ponta da pá
const ALTO := 13                         # a célula acima da pá mais alta
const OLHA_S := 2.0                      # de quanto em quanto tempo confere se taparam o vento
const LONGE := 15.0                      # m: até onde se prende a pá, mirando no eixo lá do chão
const PERTO_DO_EIXO := 2.2               # m: a mira não precisa ser na mosca
const SEM_ESPACO := "As pás não têm espaço pra girar"
const SEM_CEU := "Precisa de céu aberto: aqui não pega vento"

var pas := 0
var problema := ""       # "" = pega vento
var trabalhando: bool:
	get: return pas > 0 and problema == ""
var _celula: Vector3i
var _giro: int
var _olha_em := 0.0
var _mudou := false

func _init(onde: Vector3i, giro: int) -> void:
	_celula = onde
	_giro = giro
	_olha_em = OLHA_S * (absi(hash(onde)) % 10) / 10.0

func aceita(id: StringName) -> bool:
	return id == PA and pas < CABE

func inserir(id: StringName, n: int) -> int:
	if n < 1 or not aceita(id):
		return n
	var vai := mini(n, CABE - pas)
	pas += vai
	_mudou = true
	return n - vai

func tirar(id: StringName, n: int) -> int:
	var vai := clampi(n, 0, pas) if id == PA else 0
	pas -= vai
	_mudou = _mudou or vai > 0
	return vai

func proximo() -> StringName:
	return &""

func conteudo() -> Dictionary:
	return {PA: pas} if pas > 0 else {}

func salvar() -> Dictionary:
	return {"pas": pas}

func carregar(d: Dictionary) -> void:
	pas = clampi(int(d.get("pas", 0)), 0, CABE)

# true = a força dele mudou.
func olhar(dt: float) -> bool:
	_olha_em -= dt
	if _olha_em <= 0.0:
		_olha_em = OLHA_S
		var agora := vento(Jogo.mundo, _celula, _giro)
		_mudou = _mudou or agora != problema
		problema = agora
	var mudou := _mudou
	_mudou = false
	return mudou

# O eixo, no mundo.
static func eixo(torre: Estrutura) -> Vector3:
	return torre.position + Basis(Vector3.UP, torre.giro * PI / 2.0) * EIXO

# As células por onde as pás passam. p é o menor canto da torre.
static func varre(p: Vector3i, giro: int) -> Array[Vector3i]:
	var frente := Esteira.DIRECOES[giro % 4]
	var lado := Vector3i(frente.z, 0, -frente.x)
	var meio := p + Vector3i(2, int(EIXO.y), 2) + frente * 2
	var lista: Array[Vector3i] = []
	for u in range(-5, 6):
		for v in range(-5, 5):
			if Vector2(maxf(0.0, absf(u) - 0.5), maxf(0.0, maxf(v, -v - 1))).length() < PONTA:
				lista.append(meio + lado * u + Vector3i(0, v, 0))
	return lista

# "" = pega vento ali.
static func vento(mundo: Mundo, p: Vector3i, giro: int) -> String:
	var dela := mundo.ocupados.get(p) as Estrutura
	var colunas := {}
	for c in varre(p, giro):
		if not Mundo.dentro(c):
			continue
		var o: Variant = mundo.ocupados.get(c)
		if mundo.solido(c) or o != null and (o != dela or dela == null):
			return SEM_ESPACO
		colunas[Vector2i(c.x, c.z)] = true
	for c: Vector2i in colunas:
		if mundo.altura(c.x, c.y) >= p.y + ALTO:
			return SEM_CEU
	return ""

# "" = dá pra pôr um ali: nenhum outro girando no mesmo lugar, e o vento.
static func pode(obras: Construcao, p: Vector3i, giro: int) -> String:
	var meu := varre(p, giro)
	for e: Estrutura in obras.todas():
		if e.tipo == "moinho" and absi(e.celula.x - p.x) < 14 and absi(e.celula.z - p.z) < 14 and varre(e.celula, e.giro).any(func(c: Vector3i) -> bool: return meu.has(c)):
			return "Muito perto do outro moinho: as pás se batem"
	return vento(obras.mundo(), p, giro)

# O moinho em que se está mirando com a pá na mão, ou null.
static func na_mira(j: Jogador) -> Estrutura:
	var olhado := j.alvo.get("objeto") as Estrutura
	if olhado != null and olhado.tipo == "moinho":
		return olhado
	if Jogo.construcao == null or j.raio.is_empty():
		return null
	var melhor: Estrutura = null
	var perto := PERTO_DO_EIXO
	for e: Estrutura in Jogo.construcao.todas():
		if e.tipo != "moinho":
			continue
		var falta: Vector3 = eixo(e) - (j.raio["origem"] as Vector3)
		var ate := falta.dot(j.raio["dir"])
		var erro := (falta - (j.raio["dir"] as Vector3) * ate).length()
		if ate > 0.0 and erro < perto and eixo(e).distance_to(j.corpo.position + Jogador.OLHOS) < LONGE:
			perto = erro
			melhor = e
	return melhor
