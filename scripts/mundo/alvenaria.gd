extends RefCounted
class_name Alvenaria
# Vira a Planta em pedra: que bloco vai em cada célula, e onde ficam as portas e o que tem dentro de cada sala. Só conta.
# Aqui tudo está em blocos, contando do canto da casa (0, 0) da planta; y 0 é onde se pisa. Quem gira e põe no mundo é a Masmorra.

const PASSO := 14                     # da casa: 11 de miolo e 3 de parede
const ALTO := {"centro": 8, "chefe": 9}
const BAIXA := 5                      # as outras
const CASCA := 2                      # de pedra em volta de tudo: é até onde vai o selo
const ESCADA := 4                     # de altura, por dentro
const VAO := {Planta.Liga.MESTRA: Vector2i(2, 5)}  # metade da largura, e a altura
const VAO_COMUM := Vector2i(1, 3)
# A cara de cada tema: de que é a parede e o chão, e quantos em mil blocos da parede são minério (some com o selo: depois do chefe é de quem o venceu).
const TEMAS := {"": {"parede": Mundo.Bloco.RUINA, "chao": Mundo.Bloco.RUINA},
	"mina": {"parede": Mundo.Bloco.PEDRA, "chao": Mundo.Bloco.LAMA, "veios": 34, "escoras": true},
	"mata": {"parede": Mundo.Bloco.TERRA, "chao": Mundo.Bloco.LAMA, "degrau": Mundo.Bloco.TRONCO},
	"gelada": {"parede": Mundo.Bloco.GELO, "chao": Mundo.Bloco.NEVE, "ponte": Mundo.Bloco.GELO, "quente": Mundo.Bloco.QUEIMADA, "brasa": Mundo.Bloco.BRASA}}
const VEIOS := [Mundo.Bloco.CARVAO, Mundo.Bloco.COBRE, Mundo.Bloco.CARVAO, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO]

var planta: Planta
var desce := 0                        # degraus até lá em cima
var tema: Dictionary
var blocos: Dictionary = {}           # Vector3i -> Bloco
var pecas: Array[Dictionary] = []     # {o_que: a letra do desenho, onde: Vector3i, sala}

func _init(da: Planta, degraus: int) -> void:
	planta = da
	desce = degraus
	tema = TEMAS[Dados.masmorra(da.id).get("tema", "")]
	var vazios: Array[AABB] = []
	for k in planta.salas.size():
		vazios.append_array(faixas(planta, k) if k != Planta.ENTRADA or not planta.caracol else _tronco())
	for p in planta.portas:
		vazios.append(vao(p))
	var com_chao := vazios.size() + (0 if planta.caracol else 1)  # as salas, os vãos e o pé da escada; os degraus são da pedra da parede
	var degraus_dela: Array[AABB] = []
	if not planta.caracol:
		degraus_dela = _escada()
	vazios.append_array(degraus_dela)
	for c in vazios:
		_encher(c, CASCA, Mundo.Bloco.PEDRA)
	for c in vazios:
		_encher(c, 1, tema["parede"])
	for k in com_chao:
		_encher(_piso(vazios[k]), 0, tema["chao"])
	for c in vazios:
		_encher(c, 0, Mundo.Bloco.AR)
	if tema.has("quente"):
		_aquecer()
	if planta.livre:  # a ponte: o ar da sala de baixo passou por cima do chão dela
		for k in com_chao:
			_encher(_piso(vazios[k]), 0, tema.get("ponte", tema["chao"]), Mundo.Bloco.AR)
	if planta.caracol:
		for c in Caracol.degraus(celulas_do_tronco(planta), desce):
			blocos[c + planta.pe] = tema["degrau"]
	if tema.has("veios"):
		_por_veios(vazios)
	for k in planta.salas.size():
		_rechear(k)
	if tema.has("escoras"):
		for p in planta.portas:
			_portal(p)

static func alto(tipo: String) -> int:
	return ALTO.get(tipo, BAIXA)

# A caixa da sala, do chão mais baixo ao teto. Na de forma livre sobra pedra dentro: o ar mesmo são as `faixas`.
static func miolo(da: Planta, k: int) -> AABB:
	var s := da.salas[k]
	if da.livre:
		return AABB(s.onde, ChaoDaSala.de(s.desenho, s.giro).tam)
	var lado := s.lado * PASSO - 3
	return AABB(s.onde, Vector3(lado, alto(s.tipo), lado))

# O ar de dentro da sala, em caixas. O pé de cada uma é onde se pisa.
static func faixas(da: Planta, k: int) -> Array[AABB]:
	if not da.livre:
		return [miolo(da, k)]
	var lista: Array[AABB] = []
	for f in ChaoDaSala.de(da.salas[k].desenho, da.salas[k].giro).faixas:
		lista.append(AABB(f.position + Vector3(da.salas[k].onde), f.size))
	return lista

# O ar do vão entre duas salas: três células de fundo, com a porta na do meio.
static func vao(p: Planta.Vao) -> AABB:
	var tem: Vector2i = VAO.get(p.liga, VAO_COMUM)
	var meio := centro_do_vao(p)
	var meia := Vector3i(tem.x if p.lado.x == 0 else 1, 0, tem.x if p.lado.y == 0 else 1)
	return AABB(meio - meia, meia * 2 + Vector3i(1, tem.y, 1))

static func centro_do_vao(p: Planta.Vao) -> Vector3i:
	return p.onde

# O primeiro degrau, no chão, encostado na sala da entrada.
static func pe_da_escada(da: Planta) -> Vector3i:
	return da.pe

# A sala da entrada, subindo até a rua.
func _tronco() -> Array[AABB]:
	var lista := faixas(planta, Planta.ENTRADA)
	for k in lista.size():
		lista[k].size.y = desce + 1 + ESCADA
	return lista

# As células dela, contadas do eixo do tronco.
static func celulas_do_tronco(da: Planta) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	for f in faixas(da, Planta.ENTRADA):
		for x in range(int(f.position.x), int(f.end.x)):
			for z in range(int(f.position.z), int(f.end.z)):
				lista.append(Vector2i(x - da.pe.x, z - da.pe.z))
	return lista

func _escada() -> Array[AABB]:
	var pe := pe_da_escada(planta)
	var lista: Array[AABB] = [AABB(pe + Vector3i(-1, 0, -3), Vector3(3, VAO_COMUM.y, 3))]
	for k in range(1, desce + 1):
		lista.append(AABB(pe + Vector3i(-1, k, k - 1), Vector3(3, ESCADA, 1)))
	return lista

static func _piso(c: AABB) -> AABB:
	return AABB(c.position + Vector3.DOWN, Vector3(c.size.x, 1, c.size.z))

# so_no_lugar_de = só troca as células que têm este bloco.
func _encher(c: AABB, folga: int, id: int, so_no_lugar_de := -1) -> void:
	c = c.grow(folga)
	for x in range(int(c.position.x), int(c.end.x)):
		for y in range(int(c.position.y), int(c.end.y)):
			for z in range(int(c.position.z), int(c.end.z)):
				if so_no_lugar_de < 0 or blocos[Vector3i(x, y, z)] == so_no_lugar_de:
					blocos[Vector3i(x, y, z)] = id

# As salas com `quente` são de rocha queimada, com a brasa à vista em manchas do chão e aqui e ali na parede. No ninho a mancha fica na beirada: no meio ela taparia a marca do golpe.
func _aquecer() -> void:
	for k in planta.salas.size():
		var forma := ChaoDaSala.de(planta.salas[k].desenho, planta.salas[k].giro)
		if not forma.quente:
			continue
		var meio := planta.salas[k].onde + forma.tam / 2
		for c in faixas(planta, k):
			_encher(c, 1, tema["quente"], tema["parede"])
			_encher(_piso(c), 0, tema["quente"], tema["chao"])
			for x in range(int(c.position.x) - 1, int(c.end.x) + 1):
				for z in range(int(c.position.z) - 1, int(c.end.z) + 1):
					var calor := _mancha(x / 3.4, z / 3.4) + (0.08 if planta.salas[k].guarda == "mestra" else 0.0)
					if calor > 0.62 and (planta.salas[k].tipo != "chefe" or Vector2(x - meio.x, z - meio.z).length() > 9.5):
						for y in range(int(c.position.y) - 1, int(c.position.y) + (3 if posmod(x * 7 + z * 13, 5) == 0 else 0)):
							if blocos[Vector3i(x, y, z)] == tema["quente"]:
								blocos[Vector3i(x, y, z)] = tema["brasa"]

# Ruído suave de 0 a 1, sempre o mesmo no mesmo lugar da planta.
static func _mancha(x: float, z: float) -> float:
	var i := floori(x)
	var j := floori(z)
	var dado := func(a: int, b: int) -> float: return posmod(a * 7349 + b * 9151 + a * b * 31, 1000) / 1000.0
	var u := smoothstep(0.0, 1.0, x - i)
	return lerpf(lerpf(dado.call(i, j), dado.call(i + 1, j), u), lerpf(dado.call(i, j + 1), dado.call(i + 1, j + 1), u), smoothstep(0.0, 1.0, z - j))

func _rechear(k: int) -> void:
	var s := planta.salas[k]
	var forma := ChaoDaSala.de(s.desenho, s.giro) if planta.livre else null
	var linhas := girado(s.desenho, s.giro) if forma == null else forma.linhas
	var topo := alto(s.tipo) if forma == null else forma.tam.y
	var postes: Array[Vector3i] = []
	for z in linhas.size():
		for x: int in linhas[z].length():
			var letra: String = linhas[z][x]
			var onde := s.onde + Vector3i(x, 0 if forma == null else maxi(forma.chao(x, z), 0), z)
			match letra:
				".", " ":
					pass
				"#":
					for y in range(onde.y, s.onde.y + topo):
						blocos[Vector3i(onde.x, y, onde.z)] = tema["parede"]
				"o":
					blocos[onde] = tema["parede"]
				"E":
					postes.append(onde)
				"w", "x":   # água até 2 do fundo da sala; no `x` o gelo sobe (LagoQueCongela)
					for y in range(onde.y, s.onde.y + 2):
						blocos[Vector3i(onde.x, y, onde.z)] = Mundo.Bloco.AGUA
					if letra == "x":
						pecas.append({"o_que": letra, "onde": onde, "sala": k})
				"^":
					for y in 2:
						blocos[onde + Vector3i.UP * y] = Formas.PARAPEITO
					if blocos[onde + Vector3i.DOWN * 2] == Mundo.Bloco.AR:  # na ponte ela pende da beirada: laje embaixo taparia a vista do fundo
						blocos[onde + Vector3i.DOWN] = Mundo.Bloco.AR
				_:
					pecas.append({"o_que": letra, "onde": onde, "sala": k})
	_escorar(postes, topo - 1)

# Minério na parede, até onde a mão alcança. A sorte sai do lugar: a mesma planta dá sempre os mesmos.
func _por_veios(vazios: Array[AABB]) -> void:
	for c in vazios:
		for x in range(int(c.position.x) - 1, int(c.end.x) + 1):
			for z in range(int(c.position.z) - 1, int(c.end.z) + 1):
				for y in range(int(c.position.y), int(c.position.y) + 4):
					var p := Vector3i(x, y, z)
					var dado := posmod(x * 7349 + y * 9151 + z * 5281 + x * z * 31, 1000)
					if dado < tema["veios"] and blocos[p] == tema["parede"]:
						blocos[p] = VEIOS[dado % VEIOS.size()]

# Pilar do chão ao teto em cada poste, e viga de um poste a outro da mesma fileira.
func _escorar(postes: Array[Vector3i], topo: int) -> void:
	for a in postes:
		for y in topo:
			blocos[a + Vector3i(0, y, 0)] = Formas.PILAR
	for a in postes:
		for eixo: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]:
			for longe in range(1, 24):
				if postes.has(a + eixo * longe):
					for k in longe + 1:
						_viga(a + eixo * k + Vector3i(0, topo, 0), eixo)
					break

func _viga(p: Vector3i, eixo: Vector3i) -> void:
	if blocos[p] == Mundo.Bloco.AR:
		blocos[p] = Formas.VIGA if eixo.x != 0 else Formas.VIGA + 1

# A moldura de madeira de um vão, dos dois lados dele, encostada na parede de cada sala.
func _portal(porta: Planta.Vao) -> void:
	var tem: Vector2i = VAO.get(porta.liga, VAO_COMUM)
	var pro_lado := Vector3i(absi(porta.lado.y), 0, absi(porta.lado.x))
	for fora: int in [-2, 2]:
		var meio := centro_do_vao(porta) + Vector3i(porta.lado.x, 0, porta.lado.y) * fora
		for lado: int in [-1, 1]:
			for y in tem.y:
				blocos[meio + pro_lado * lado * (tem.x + 1) + Vector3i(0, y, 0)] = Formas.PILAR
		for k in range(-tem.x - 1, tem.x + 2):
			_viga(meio + pro_lado * k + Vector3i(0, tem.y, 0), pro_lado)

# O mesmo bloco com a planta girada: só a viga tem lado.
static func virado(id: int, giro: int) -> int:
	return Formas.VIGA + (id - Formas.VIGA + giro) % 2 if id in [Formas.VIGA, Formas.VIGA + 1] else id

# As linhas do desenho, giradas em quartos de volta.
static func girado(nome: String, giro: int) -> PackedStringArray:
	var linhas := PackedStringArray()
	for d: Dictionary in Dados.salas():
		if d["nome"] == nome:
			linhas = PackedStringArray(d["desenho"])
	for vez in giro:
		var novas := PackedStringArray()
		for z in linhas.size():
			var l := ""
			for x in linhas.size():
				l += linhas[linhas.size() - 1 - x][z]
			novas.append(l)
		linhas = novas
	return linhas
