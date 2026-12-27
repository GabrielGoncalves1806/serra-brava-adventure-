extends RefCounted
class_name Energia
# Quem está ligado em quem, e até onde a energia chega. Só a conta: quem desenha o fio é Fios.

const ALCANCE := 12.0
const PEDACOS := 12
const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]

var _fios: Dictionary = {}     # célula -> {célula da outra ponta: true}, anotado dos dois lados
var _ligadas: Dictionary = {}  # célula de quem tem energia agora
var _molhadas: Dictionary = {} # célula de calha e canteiro com água

# "" = pode.
func pode_ligar(a: Estrutura, b: Estrutura) -> String:
	for e: Estrutura in [a, b]:
		if not e.dados().has("fio"):
			return e.dados().get("sem_fio", "Aí não tem onde prender o fio")
	if a == b:
		return "Prenda a outra ponta em outro lugar"
	if a.ponta().distance_to(b.ponta()) > ALCANCE:
		return "O fio não chega: vai até %d m" % ALCANCE
	for p in curva(a.ponta(), b.ponta()):
		if Jogo.mundo.solido(Vector3i(p.floor())):
			return "Tem chão no meio do caminho"
	return ""

# O caminho do fio, com a barriga que o peso dele faz.
static func curva(a: Vector3, b: Vector3) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var barriga := 0.1 + a.distance_to(b) * 0.055
	for i in PEDACOS + 1:
		var t := i / float(PEDACOS)
		pontos.append(a.lerp(b, t) + Vector3.DOWN * barriga * 4.0 * t * (1.0 - t))
	return pontos

func ligar(a: Estrutura, b: Estrutura) -> void:
	for par: Array in [[a.celula, b.celula], [b.celula, a.celula]]:
		if not _fios.has(par[0]):
			_fios[par[0]] = {}
		_fios[par[0]][par[1]] = true

func ligados(a: Estrutura, b: Estrutura) -> bool:
	return _fios.get(a.celula, {}).has(b.celula)

func tem_fio(e: Estrutura) -> bool:
	return _fios.has(e.celula)

# false = não tinha fio entre as duas.
func soltar(a: Estrutura, b: Estrutura) -> bool:
	return _cortar(a.celula, b.celula)

# Tira a estrutura da rede e devolve quantos fios estavam presos nela.
func tirar(e: Estrutura) -> int:
	var presas: Array = _fios.get(e.celula, {}).keys()
	for outra: Vector3i in presas:
		_cortar(e.celula, outra)
	return presas.size()

func _cortar(a: Vector3i, b: Vector3i) -> bool:
	if not _fios.get(a, {}).has(b):
		return false
	for par: Array in [[a, b], [b, a]]:
		_fios[par[0]].erase(par[1])
		if _fios[par[0]].is_empty():
			_fios.erase(par[0])
	return true

# Cada fio uma vez só: [célula, célula].
func fios() -> Array[Array]:
	var lista: Array[Array] = []
	for a: Vector3i in _fios:
		for b: Vector3i in _fios[a]:
			if a < b:
				lista.append([a, b])
	return lista

func limpar() -> void:
	_fios.clear()
	_ligadas.clear()
	_molhadas.clear()

# Sai de cada fonte e anda pelos fios, e de esteira em esteira, até acabar.
func recalcular(todas: Array, fontes: Array) -> void:
	_ligadas.clear()
	var em := {}  # qualquer célula -> Estrutura
	var fila: Array[Estrutura] = []
	for e: Estrutura in todas:
		for c in e.celulas():
			em[c] = e
	for e: Estrutura in fontes:
		_ligadas[e.celula] = true
		fila.append(e)
	while not fila.is_empty():
		var e: Estrutura = fila.pop_back()
		var vizinhas: Array = _fios.get(e.celula, {}).keys().map(func(c: Vector3i) -> Estrutura: return em.get(c))
		for outra: Estrutura in vizinhas + _encostadas(e, em):
			if outra != null and not _ligadas.has(outra.celula):
				_ligadas[outra.celula] = true
				fila.append(outra)
	_regar(todas, em)

# Da bomba ligada, de calha em calha, até os canteiros. Canteiro não passa água adiante.
func _regar(todas: Array, em: Dictionary) -> void:
	_molhadas.clear()
	var fila: Array = todas.filter(func(e: Estrutura) -> bool: return e.tipo == "bomba" and energizado(e) and Jogo.construcao.molhada(e))
	while not fila.is_empty():
		var e: Estrutura = fila.pop_back()
		for d in LADOS:
			var outra := calha_ao_lado(em, e.celula, d)
			if outra == null and e.tipo == "calha" and em.get(e.celula + d) != null and em[e.celula + d].tipo == "canteiro":
				_molhadas[e.celula + d] = true
			elif outra != null and not _molhadas.has(outra.celula):
				_molhadas[outra.celula] = true
				fila.append(outra)

# A calha ligada na célula por aquele lado: no mesmo nível, ou um degrau pra cima ou pra baixo.
static func calha_ao_lado(em: Dictionary, c: Vector3i, d: Vector3i) -> Estrutura:
	for y: Vector3i in [Vector3i.ZERO, Vector3i.UP, Vector3i.DOWN]:
		var outra: Estrutura = em.get(c + d + y) as Estrutura
		if outra != null and outra.tipo == "calha":
			var canto := c + y if y == Vector3i.UP else c + d  # por onde a água passa de um nível pro outro
			if y == Vector3i.ZERO or not Jogo.mundo.solido(canto):
				return outra
	return null

func molhado(e: Estrutura) -> bool:
	return _molhadas.has(e.celula)

func molhadas() -> Array:
	return _molhadas.keys()

# Esteira passa energia por contato, pra outra esteira e pra máquina, e recebe também.
func _encostadas(e: Estrutura, em: Dictionary) -> Array:
	var lista: Array = []
	for c in e.celulas():
		for d in LADOS:
			var outra: Estrutura = em.get(c + d)
			if outra != null and outra != e and (e.dados().has("corre") and _eletrica(outra) or outra.dados().has("corre") and _eletrica(e)):
				lista.append(outra)
	return lista

func _eletrica(e: Estrutura) -> bool:
	return e.dados().has("usa") or e.dados().has("fonte")

func energizado(e: Estrutura) -> bool:
	return _ligadas.has(e.celula)
