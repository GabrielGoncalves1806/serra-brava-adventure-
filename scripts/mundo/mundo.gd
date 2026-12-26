extends Node
class_name Mundo

signal recarregado
signal agua_mudou(p: Vector3i)  # entrou, secou ou mudou de força; o chão não muda
signal desocupou(p: Vector3i)   # o que estava fincado ali saiu

const TAM := Vector3i(256, 64, 256)
const MEIO := 128  # x e z do começo
const CHUNK := 16
const NIVEL_AGUA := 32
const CAINDO := 8  # força da água que vem de cima
const FONTE := 9   # rio, mar e poço: não acaba
const LAGO := 10   # parada como a fonte, mas posta pela bomba
const DE_BOMBA := 16  # somado à força de tudo que veio dela

const ESCURO := 6.5     # metros de rocha em cima: daí pra baixo a luz do dia não chega (é o mesmo do shader)
const SEM_SOL := 4      # camada de desenho do que está lá: o sol não toca nela, tocha e fogo sim

enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA, NEVE, LAMA, TABUA, TIJOLO, CARVAO }

# Estado atual, na ordem de indice(). Leitura direta é pra quem percorre muito (malha).
var blocos := PackedByteArray()
var diferencas: Dictionary = {}  # índice -> id, só o que não é igual ao gerado
var corrente: Dictionary = {}    # índice -> força, com DE_BOMBA se for o caso; água que não está aqui é fonte
var ocupados: Dictionary = {}    # Vector3i -> ObjetoMundo (árvore, cerca, graveto...)
var biomas := PackedByteArray()  # Terreno.Bioma de cada coluna, x + z * TAM.x
var rio: Dictionary = {}         # Vector2i(x, z) -> Vector2i da correnteza, como o gerador fez
var _base := PackedByteArray()

func _init() -> void:
	_base.resize(TAM.x * TAM.y * TAM.z)
	blocos = _base.duplicate()

func _ready() -> void:
	if is_inside_tree():
		add_to_group("persistente")

func iniciar(gerado: PackedByteArray, novo_rio := {}, novos_biomas := PackedByteArray()) -> void:
	rio = novo_rio
	biomas = novos_biomas
	_base = gerado
	blocos = gerado.duplicate()
	diferencas.clear()
	corrente.clear()

static func dentro(p: Vector3i) -> bool:
	return p.x >= 0 and p.x < TAM.x and p.y >= 0 and p.y < TAM.y and p.z >= 0 and p.z < TAM.z

static func indice(p: Vector3i) -> int:
	return p.x + p.z * TAM.x + p.y * TAM.x * TAM.z

static func lugar(i: int) -> Vector3i:
	return Vector3i(i % TAM.x, i / (TAM.x * TAM.z), i / TAM.x % TAM.z)

func bloco(p: Vector3i) -> int:
	if dentro(p):
		return blocos[indice(p)]
	if p.y < 0 and dentro(Vector3i(p.x, 0, p.z)):
		return Bloco.PEDRA
	return Bloco.AR

func definir_bloco(p: Vector3i, id: int) -> void:
	if not dentro(p):
		return
	var i := indice(p)
	if blocos[i] == id:
		return
	corrente.erase(i)
	_trocar(i, id)
	Eventos.bloco_mudou.emit(p)

func _trocar(i: int, id: int) -> void:
	blocos[i] = id
	if _base[i] == id:
		diferencas.erase(i)
	else:
		diferencas[i] = id

# A força da água ali: 0 = não tem, 1 (rasa) a 7, CAINDO, FONTE ou LAGO.
func agua(p: Vector3i) -> int:
	return corrente.get(indice(p), FONTE) & ~DE_BOMBA if bloco(p) == Bloco.AGUA else 0

# O lago e o que escorre dele. Não gira roda: senão a roda ligava a bomba que enche o lago que gira a roda.
func da_bomba(p: Vector3i) -> bool:
	return bloco(p) == Bloco.AGUA and corrente.get(indice(p), 0) & DE_BOMBA != 0

# Até onde ela sobe dentro da célula.
func altura_da_agua(p: Vector3i) -> float:
	if agua(p + Vector3i.UP) > 0 and agua(p) > 0:
		return 1.0
	return MalhaChunk.ALTURA_AGUA * mini(agua(p), CAINDO) / CAINDO

# Pra onde a corrente vai: do mais cheio pro mais vazio, e pra onde ela cai.
func rumo(p: Vector3i) -> Vector2:
	var daqui := agua(p)
	var soma := Vector2.ZERO
	if daqui == 0 or daqui >= FONTE:
		return soma
	for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var dela := agua(p + d)
		if dela > 0:
			soma += Vector2(d.x, d.z) * (daqui - mini(dela, CAINDO))
		elif bloco(p + d) == Bloco.AR and agua(p + d + Vector3i.DOWN) > 0:
			soma += Vector2(d.x, d.z) * CAINDO
	return soma.normalized()

# Só em célula sem bloco sólido. 0 seca.
func por_agua(p: Vector3i, forca: int, bomba := false) -> void:
	var i := indice(p)
	if forca in [0, FONTE]:
		corrente.erase(i)
	else:
		corrente[i] = forca | (DE_BOMBA if bomba else 0)
	_trocar(i, Bloco.AR if forca == 0 else Bloco.AGUA)
	agua_mudou.emit(p)

func solido(p: Vector3i) -> bool:
	var id := bloco(p)
	return id != Bloco.AR and id != Bloco.AGUA

func bioma(p: Vector3) -> int:
	var x := floori(p.x)
	var z := floori(p.z)
	if biomas.is_empty():
		return Terreno.Bioma.CAMPO  # mundo montado à mão, sem ilha
	return biomas[x + z * TAM.x] if x >= 0 and z >= 0 and x < TAM.x and z < TAM.z else Terreno.Bioma.MAR

# Quantos metros de rocha tem em cima. 0 = vê o céu. A luz entra um pouco pelos lados, como no shader.
func fundo(p: Vector3) -> float:
	var menor := INF
	for d: Vector2 in [Vector2.ZERO, Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
		menor = minf(menor, altura(floori(p.x + d.x), floori(p.z + d.y)) - p.y)
		if menor <= 0.5:
			return 0.0
	return menor

# A camada de desenho do que fica em p.
func camada(p: Vector3) -> int:
	return SEM_SOL if fundo(p) >= ESCURO else 1

# Dá ao que se desenha em `no` a camada do lugar p. Pode chamar sempre: só trabalha quando muda de célula.
func sombrear(no: Node3D, p: Vector3) -> void:
	var celula := Vector3i(p.floor())
	if no.get_meta("celula", Vector3i.MIN) == celula:
		return
	no.set_meta("celula", celula)
	var qual := camada(p)
	if no.get_meta("camada", 1) != qual:
		no.set_meta("camada", qual)
		for g: GeometryInstance3D in no.find_children("*", "GeometryInstance3D", true, false):
			g.layers = qual

# Onde se começa e se acorda.
func comeco() -> Vector3:
	return Vector3(MEIO + 0.5, altura(MEIO, MEIO), MEIO + 0.5)

# Pra onde o rio ou a corrente dele vai aqui, num eixo só. ZERO = água parada (mar, nascente, lago), de bomba, ou não é água.
func correnteza(p: Vector3i) -> Vector3i:
	if da_bomba(p):
		return Vector3i.ZERO
	var vai := rumo(p)
	if vai != Vector2.ZERO:
		return Vector3i(int(signf(vai.x)), 0, 0) if absf(vai.x) >= absf(vai.y) else Vector3i(0, 0, int(signf(vai.y)))
	if p.y != NIVEL_AGUA or bloco(p) != Bloco.AGUA:
		return Vector3i.ZERO
	var d: Vector2i = rio.get(Vector2i(p.x, p.z), Vector2i.ZERO)
	return Vector3i(d.x, 0, d.y)

# O que o corpo não atravessa: bloco sólido, objeto sólido ou a borda do mapa.
func barra(p: Vector3i) -> bool:
	if p.x < 0 or p.x >= TAM.x or p.z < 0 or p.z >= TAM.z:
		return true
	return solido(p) or (ocupados.has(p) and ocupados[p].tapa(p))

# Segura o que se apoia, tapa a câmera e para o golpe: bloco ou peça da casa.
func firme(p: Vector3i) -> bool:
	return solido(p) or ocupados.get(p) is Peca and ocupados[p].tapa(p)

# Tem peça da casa em cima?
func coberto(p: Vector3) -> bool:
	var c := Vector3i(p.floor())
	for y in range(1, 24):
		if ocupados.get(c + Vector3i(0, y, 0)) is Peca:
			return true
	return false

func altura(x: int, z: int) -> int:
	for y in range(TAM.y - 1, -1, -1):
		if solido(Vector3i(x, y, z)):
			return y + 1
	return 0  # só rocha abaixo do mapa

func id_save() -> StringName:
	return &"mundo"

func salvar() -> Dictionary:
	var lista: Array[int] = []
	for i in diferencas:
		lista.append(i)
		lista.append(diferencas[i])
	var forcas: Array[int] = []
	for i in corrente:
		forcas.append(i)
		forcas.append(corrente[i])
	return {"diferencas": lista, "corrente": forcas}

func carregar(d: Dictionary) -> void:
	blocos = _base.duplicate()
	diferencas.clear()
	corrente.clear()
	var lista: Array = d.get("diferencas", [])
	for k in range(0, lista.size() - 1, 2):
		blocos[int(lista[k])] = int(lista[k + 1])
		diferencas[int(lista[k])] = int(lista[k + 1])
	var forcas: Array = d.get("corrente", [])
	for k in range(0, forcas.size() - 1, 2):
		corrente[int(forcas[k])] = int(forcas[k + 1])
	recarregado.emit()
