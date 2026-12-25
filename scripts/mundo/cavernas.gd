extends RefCounted
class_name Cavernas
# Salas em três andares, ligadas por túneis em que dá pra andar, e bocas que descem da superfície.
# Só o plano: quem abre os blocos é o Gerador. Nas bocas, o próprio terreno é rebaixado.

const TAM := Mundo.TAM.x
const AREA := TAM * TAM
const TETO := 4               # rocha que sobra até a superfície
const SOB_AGUA := 28          # embaixo de mar, rio e poça, não passa disto
const LONGE_DO_COMECO := 17.0
const CONTORNO := 27.0        # por onde o túnel desvia do começo
const LIMITE := 98.0          # nada mais longe do centro que isto
const DESCE := 0.42           # blocos por metro: dá pra subir andando
const ALTO := 3               # do túnel, contando de onde se pisa
# por andar: chão, salas, raio (de, até), altura (de, até), distância entre elas
const ANDARES := [[23, 9, 4.5, 6.5, 4, 6, 34.0], [14, 7, 5.5, 7.5, 5, 7, 38.0], [5, 5, 7.0, 9.5, 5, 7, 42.0]]
const TENTATIVAS := 70        # de achar uma rampa que não corte o chão de outro túnel
const ONDE_ABRE := [Terreno.Bioma.CAMPO, Terreno.Bioma.CAMPO, Terreno.Bioma.SERRA, Terreno.Bioma.SERRA, Terreno.Bioma.MATA]

var vazios: Dictionary = {}       # índice do bloco -> andar (0 raso, 1 médio, 2 fundo)
var pisos: Array[Vector3i] = []   # onde se pisa lá dentro
var bocas: Array[Dictionary] = [] # {pos: Vector3i, rumo: Vector2, pra dentro}
var tetos: Array[Vector3i] = []   # a célula vazia logo abaixo do teto, onde sobra altura
var limpas: Dictionary = {}       # colunas em volta das bocas: nada nasce ali
var rampas: Dictionary = {}       # colunas a céu aberto na frente das bocas
var salas: Array[Array] = []      # por andar: {pos: Vector3, raio, alto}; pos.y é onde se pisa
var terreno: Terreno
var _sorte := RandomNumberGenerator.new()

func _init(novo: Terreno, vez := 0) -> void:
	terreno = novo
	_sorte.seed = hash(novo.semente * 31 + 8 + vez * 7919)
	for a: Array in ANDARES:
		salas.append(_espalhar(a))
	# primeiro cada andar, que tem um piso só e por isso nunca se corta; depois as rampas, desviando do que já existe
	for andar: Array in salas:
		for k in range(1, andar.size()):  # cada sala na mais perto que já está ligada
			_furar_tudo(Tuneis.amostras(Tuneis.reto(andar[k]["pos"], _mais_perto(andar[k]["pos"], andar.slice(0, k))["pos"]), _sorte), false)
		for s: Dictionary in andar:
			_cavar_sala(s)
	for n in range(1, salas.size()):
		var daqui := salas[n].duplicate()
		daqui.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _falta(a, salas[n - 1]) < _falta(b, salas[n - 1]))
		for s: Dictionary in daqui.slice(0, 3):
			_furar_tudo(Tuneis.rampa(s["pos"], salas[n - 1], self, _sorte, s["raio"] + 1.0), false)
	_abrir_bocas()
	_limpar_rampas()
	_achar_pisos()

static func raio(p: Vector3) -> float:
	return Vector2(p.x - Terreno.MEIO, p.z - Terreno.MEIO).length()

static func coluna(p: Vector3) -> int:
	return floori(p.x) + floori(p.z) * TAM

func _espalhar(a: Array) -> Array:
	var lista: Array = []
	for tentativa in 400:
		if lista.size() == a[1]:
			break
		var p := Vector3.ZERO
		var giro := _sorte.randf() * TAU
		var longe := sqrt(_sorte.randf_range(0.09, 0.85)) * LIMITE
		p = Vector3(Terreno.MEIO + cos(giro) * longe, a[0], Terreno.MEIO + sin(giro) * longe)
		if terreno.topo[coluna(p)] > 0 and lista.all(func(s: Dictionary) -> bool: return Vector2(s["pos"].x - p.x, s["pos"].z - p.z).length() > a[6]):
			lista.append({"pos": p, "raio": _sorte.randf_range(a[2], a[3]), "alto": _sorte.randi_range(a[4], a[5])})
	return lista

func _mais_perto(p: Vector3, lista: Array) -> Dictionary:
	var melhor: Dictionary = lista[0]
	for s: Dictionary in lista:
		if Vector2(s["pos"].x - p.x, s["pos"].z - p.z).length() < Vector2(melhor["pos"].x - p.x, melhor["pos"].z - p.z).length():
			melhor = s
	return melhor

func _falta(s: Dictionary, lista: Array) -> float:
	var outra: Vector3 = _mais_perto(s["pos"], lista)["pos"]
	return Vector2(outra.x - s["pos"].x, outra.z - s["pos"].z).length()

# Procura o lugar em que o morro mais sobe pra dentro: ali a boca vira uma porta, e não um buraco no chão.
func _abrir_bocas() -> void:
	for k_boca in ONDE_ABRE.size() + 4:
		if k_boca >= ONDE_ABRE.size() and bocas.size() >= 4:
			return
		var bioma: int = ONDE_ABRE[k_boca % ONDE_ABRE.size()]
		var melhor := {}
		for tentativa in 160:
			var giro := _sorte.randf() * TAU
			var longe := _sorte.randf_range(30.0, 62.0 if bioma == Terreno.Bioma.CAMPO else 90.0)
			var p := Vector3(Terreno.MEIO + cos(giro) * longe, 0, Terreno.MEIO + sin(giro) * longe)
			if terreno.bioma[coluna(p)] != bioma or terreno.topo[coluna(p)] > Terreno.NIVEL + 9:
				continue
			if bocas.any(func(b: Dictionary) -> bool: return Vector2(b["pos"].x - p.x, b["pos"].z - p.z).length() < 30.0):
				continue
			for k in 8:
				var rumo := Vector2.from_angle(k * TAU / 8)
				var sobe := _subida(p, rumo)
				if sobe > melhor.get("sobe", -1):
					melhor = {"sobe": sobe, "p": p, "rumo": rumo}
		if melhor.is_empty():
			continue
		var p: Vector3 = melhor["p"]
		var rumo: Vector2 = melhor["rumo"]
		p.y = terreno.topo[coluna(p)] + 1
		var dentro := p + Vector3(rumo.x, -DESCE, rumo.y) * 12.0
		var descida := Tuneis.rampa(dentro, salas[0], self, _sorte, 0.0, p)
		descida.reverse()  # a rampa vem da sala pra cá
		_furar_tudo(Tuneis.amostras([p, dentro], _sorte), true)
		_furar_tudo(descida, true)
		bocas.append({"pos": Vector3i(floori(p.x), terreno.topo[coluna(p)] + 1, floori(p.z)), "rumo": rumo})

# Quanto o chão ganha de altura nos 9 m seguintes, ou -1 se tem água no caminho ou se é perto do começo.
func _subida(p: Vector3, rumo: Vector2) -> int:
	for k in range(-3, 20, 2):
		var q := p + Vector3(rumo.x, 0, rumo.y) * k
		var i := coluna(q)
		if terreno.topo[i] == 0 or terreno.margem[i] < 9.0 or raio(q) < CONTORNO or terreno.bioma[i] == Terreno.Bioma.PANTANO:
			return -1
	return terreno.topo[coluna(p + Vector3(rumo.x, 0, rumo.y) * 9.0)] - terreno.topo[coluna(p)]

func _furar_tudo(caminho: Array, boca: bool) -> void:
	for p: Vector3 in caminho:
		_furar(Vector2(p.x, p.z), roundi(p.y), boca)

func _furar(p: Vector2, pe: int, boca: bool) -> void:
	var largo := 1.95
	for x in range(floori(p.x - largo), floori(p.x + largo) + 1):
		for z in range(floori(p.y - largo), floori(p.y + largo) + 1):
			var d := Vector2(x + 0.5, z + 0.5).distance_to(p)
			if d > largo:
				continue
			var i := x + z * TAM
			var alto := pe + ALTO - (1 if d > 1.4 else 0)
			if boca and terreno.topo[i] > 0 and terreno.topo[i] < alto + 2:  # ainda não tem morro em cima: é a rampa, a céu aberto
				terreno.topo[i] = mini(terreno.topo[i], pe - 1)
				rampas[i] = true
				continue
			_esvaziar(x, z, pe, alto, 2 if boca else TETO)

# A rampa pode ter descido onde já era túnel: o que ficou acima do chão novo é só ar livre.
func _limpar_rampas() -> void:
	for i: int in rampas:
		for y in range(terreno.topo[i] - 1, terreno.topo[i] + 12):
			vazios.erase(i + y * AREA)

func _cavar_sala(s: Dictionary) -> void:
	var c: Vector3 = s["pos"]
	var r: float = s["raio"]
	for x in range(floori(c.x - r) - 1, ceili(c.x + r) + 2):
		for z in range(floori(c.z - r) - 1, ceili(c.z + r) + 2):
			var fora := Vector2(x + 0.5 - c.x, z + 0.5 - c.z)
			var beira := r * (0.82 + 0.36 * Gerador._noise(terreno.semente + 90, x / 4.0, z / 4.0))
			if fora.length() > beira:
				continue
			var pe := int(c.y) + (1 if Gerador._noise(terreno.semente + 91, x / 5.0, z / 5.0) > 0.62 else 0)
			var teto := int(c.y) + 2 + int((s["alto"] - 2) * sqrt(1.0 - pow(fora.length() / beira, 2)))
			_esvaziar(x, z, pe, maxi(teto, pe + 2))

func _esvaziar(x: int, z: int, de: int, ate: int, teto := TETO) -> void:
	if x < 2 or z < 2 or x > TAM - 3 or z > TAM - 3 or Vector2(x + 0.5 - Terreno.MEIO, z + 0.5 - Terreno.MEIO).length() < LONGE_DO_COMECO:
		return
	var i := x + z * TAM
	ate = mini(ate, SOB_AGUA if terreno.topo[i] == 0 else terreno.topo[i] - teto)
	for y in range(maxi(de, 3), ate + 1):
		vazios[i + y * AREA] = 0 if y >= 19 else (1 if y >= 11 else 2)

func _achar_pisos() -> void:
	for b: Dictionary in bocas:
		for x in range(-6, 7):
			for z in range(-6, 7):
				if x * x + z * z <= 36:
					limpas[b["pos"].x + x + (b["pos"].z + z) * TAM] = true
	for i: int in vazios:
		if not vazios.has(i + AREA) and vazios.has(i - 2 * AREA) and vazios.has(i - 3 * AREA) and not rampas.has(i % AREA):
			tetos.append(Vector3i(i % TAM, i / AREA, (i / TAM) % TAM))
		if not vazios.has(i - AREA) and vazios.has(i + AREA):
			pisos.append(Vector3i(i % TAM, i / AREA, (i / TAM) % TAM))

# Dá pra ir a pé de qualquer boca a qualquer outra e a (quase) todo canto lá de baixo?
func inteira() -> bool:
	if bocas.size() < 4:
		return false
	var onde := {}  # onde se pisa: lá dentro e nas rampas
	for p in pisos:
		onde[p.x + p.z * TAM + p.y * AREA] = true
	for i: int in rampas:
		onde[i + (terreno.topo[i] + 1) * AREA] = true
	for b: Dictionary in bocas:
		onde[b["pos"].x + b["pos"].z * TAM + b["pos"].y * AREA] = true
	var comeco: Vector3i = bocas[0]["pos"]
	var fila := PackedInt32Array([comeco.x + comeco.z * TAM + comeco.y * AREA])
	var visto := {fila[0]: true}
	var k := 0
	while k < fila.size():
		var a := fila[k]
		k += 1
		for d: int in [1, -1, TAM, -TAM]:
			for sobe: int in [0, AREA, -AREA]:
				var b := a + d + sobe
				if not visto.has(b) and onde.has(b) and (sobe == 0 or _cabe_em_pe(a if sobe > 0 else b)):
					visto[b] = true
					fila.append(b)
	var chega := 0
	for p in pisos:
		chega += 1 if visto.has(p.x + p.z * TAM + p.y * AREA) else 0
	return chega > pisos.size() * 0.96 and bocas.all(func(b: Dictionary) -> bool:
		return visto.has(b["pos"].x + b["pos"].z * TAM + b["pos"].y * AREA))

# Pra subir ou descer um degrau, precisa de 3 de altura no lado de baixo.
func _cabe_em_pe(i: int) -> bool:
	return vazios.has(i + 2 * AREA) or i / AREA + 2 > terreno.topo[i % AREA]

# No miolo de uma sala, onde sobra espaço pra passar em volta.
func na_sala(p: Vector3i) -> bool:
	return salas[vazios[p.x + p.z * TAM + p.y * AREA]].any(func(s: Dictionary) -> bool:
		return Vector2(p.x + 0.5 - s["pos"].x, p.z + 0.5 - s["pos"].z).length() < s["raio"] - 0.5 and p.y <= s["pos"].y + 1)

func encostado(i: int) -> bool:
	return not vazios.has(i + 1) or not vazios.has(i - 1) or not vazios.has(i + TAM) or not vazios.has(i - TAM)
