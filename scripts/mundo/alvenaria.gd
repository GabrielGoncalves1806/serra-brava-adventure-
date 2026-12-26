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

var planta: Planta
var desce := 0                        # degraus até lá em cima
var blocos: Dictionary = {}           # Vector3i -> Bloco
var pecas: Array[Dictionary] = []     # {o_que: a letra do desenho, onde: Vector3i, sala}

func _init(da: Planta, degraus: int) -> void:
	planta = da
	desce = degraus
	var vazios: Array[AABB] = []
	for k in planta.salas.size():
		vazios.append(miolo(planta, k))
	for p in planta.portas:
		vazios.append(vao(p))
	var degraus_dela := _escada()
	vazios.append_array(degraus_dela)
	for c in vazios:
		_encher(c, CASCA, Mundo.Bloco.PEDRA)
	for c in vazios:
		_encher(c, 1, Mundo.Bloco.RUINA)
	for c in vazios:
		_encher(c, 0, Mundo.Bloco.AR)
	for k in planta.salas.size():
		_rechear(k)

static func alto(tipo: String) -> int:
	return ALTO.get(tipo, BAIXA)

# O ar de dentro da sala.
static func miolo(da: Planta, k: int) -> AABB:
	var s := da.salas[k]
	var lado := s.lado * PASSO - 3
	return AABB(Vector3(s.casa.x * PASSO + 1, 0, s.casa.y * PASSO + 1), Vector3(lado, alto(s.tipo), lado))

# O ar do vão entre duas salas: três células de fundo, com a porta na do meio.
static func vao(p: Planta.Vao) -> AABB:
	var tem: Vector2i = VAO.get(p.liga, VAO_COMUM)
	var meio := centro_do_vao(p)
	var meia := Vector3i(tem.x if p.lado.x == 0 else 1, 0, tem.x if p.lado.y == 0 else 1)
	return AABB(meio - meia, meia * 2 + Vector3i(1, tem.y, 1))

static func centro_do_vao(p: Planta.Vao) -> Vector3i:
	return Vector3i(p.meio.x * 7 - 1, 0, p.meio.y * 7 - 1)

# O primeiro degrau, no chão, encostado na sala da entrada.
static func pe_da_escada(da: Planta) -> Vector3i:
	return Vector3i(da.escada.x * PASSO + 6, 0, da.escada.y * PASSO + 1)

func _escada() -> Array[AABB]:
	var pe := pe_da_escada(planta)
	var lista: Array[AABB] = [AABB(pe + Vector3i(-1, 0, -3), Vector3(3, VAO_COMUM.y, 3))]
	for k in range(1, desce + 1):
		lista.append(AABB(pe + Vector3i(-1, k, k - 1), Vector3(3, ESCADA, 1)))
	return lista

func _encher(c: AABB, folga: int, id: int) -> void:
	c = c.grow(folga)
	for x in range(int(c.position.x), int(c.end.x)):
		for y in range(int(c.position.y), int(c.end.y)):
			for z in range(int(c.position.z), int(c.end.z)):
				blocos[Vector3i(x, y, z)] = id

func _rechear(k: int) -> void:
	var s := planta.salas[k]
	var linhas := girado(s.desenho, s.giro)
	var canto := Vector3i(miolo(planta, k).position)
	for z in linhas.size():
		for x: int in linhas[z].length():
			var letra: String = linhas[z][x]
			var onde := canto + Vector3i(x, 0, z)
			match letra:
				".":
					pass
				"#":
					for y in alto(s.tipo):
						blocos[onde + Vector3i(0, y, 0)] = Mundo.Bloco.RUINA
				"o":
					blocos[onde] = Mundo.Bloco.RUINA
				_:
					pecas.append({"o_que": letra, "onde": onde, "sala": k})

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
