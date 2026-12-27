extends RefCounted
class_name Esteira
# Um segmento: leva um item por vez até a ponta. Passar adiante é com a Fabrica.

const VELOCIDADE := 1.8  # m/s
const DIRECOES: Array[Vector3i] = [Vector3i.BACK, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.LEFT]  # por giro

var item: StringName = &""
var andou := 0.0   # 0 = acabou de entrar, 1 = na ponta
var dir := Vector3i.BACK
var veio := Vector3i.FORWARD  # de que lado o item entrou, pro desenho

func _init(giro := 0) -> void:
	dir = DIRECOES[giro % 4]
	veio = -dir

func aceita(_id: StringName) -> bool:
	return item == &""

func inserir(id: StringName, n: int) -> int:
	if item != &"" or n < 1:
		return n
	item = id
	andou = 0.0
	veio = -dir
	return n - 1

func tirar(id: StringName, n: int) -> int:
	if item != id or n < 1:
		return 0
	item = &""
	return 1

func proximo() -> StringName:
	return item if andou >= 1.0 else &""

func conteudo() -> Dictionary:
	return {} if item == &"" else {item: 1}

# Pra que lados o item que está nela pode sair.
func saidas() -> Array[Vector3i]:
	return [dir]

func avancar(dt: float) -> void:
	if item != &"":
		andou = minf(1.0, andou + dt * VELOCIDADE)

func salvar() -> Dictionary:
	return {"item": item, "andou": andou, "veio": [veio.x, veio.y, veio.z]}

func carregar(d: Dictionary) -> void:
	item = StringName(d.get("item", ""))
	andou = d.get("andou", 0.0)
	var v: Array = d.get("veio", [-dir.x, -dir.y, -dir.z])
	veio = Vector3i(int(v[0]), int(v[1]), int(v[2]))
