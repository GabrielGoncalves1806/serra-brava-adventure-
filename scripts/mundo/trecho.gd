extends RefCounted
class_name Trecho
# Um retângulo do mundo com blocos próprios, fora da ilha de casa: uma ilha nova, ou um pedaço de mar em que alguém mexeu.
# Quem joga muda estes blocos: se o gerador guardar a ilha pra depois, entregue uma cópia.

var origem: Vector2i         # o canto de menor x e z, múltiplo de Mundo.CHUNK
var lado: Vector2i           # em x e em z, também
var blocos: PackedByteArray  # como o da ilha de casa, contando da origem: x + z * lado.x + y * lado.x * lado.y
var topo: PackedByteArray    # de cada coluna, x + z * lado.x: y do bloco de cima quando nasceu; 0 = água
var bioma: PackedByteArray   # Terreno.Bioma de cada coluna
var rio: Dictionary = {}     # Vector2i do mundo -> Vector2i da correnteza

func _init(de: Vector2i, tamanho: Vector2i) -> void:
	origem = de
	lado = tamanho

func area() -> int:
	return lado.x * lado.y

func coluna(x: int, z: int) -> int:
	return x - origem.x + (z - origem.y) * lado.x

func indice(p: Vector3i) -> int:
	return p.x - origem.x + (p.z - origem.y) * lado.x + p.y * lado.x * lado.y

# Um pedaço de mar, igual ao que se vê em volta.
static func de_mar(c: Vector2i) -> Trecho:
	var t := Trecho.new(c * Mundo.CHUNK, Vector2i.ONE * Mundo.CHUNK)
	var camada := t.area()
	t.blocos.resize(camada * (Mundo.NIVEL_AGUA - Ilhas.FUNDO + 1))
	t.blocos.fill(Mundo.Bloco.PEDRA)
	t.blocos.resize(camada * Mundo.TAM.y)  # o que cresce vem AR
	for i in camada:
		for y in range(Mundo.NIVEL_AGUA - Ilhas.FUNDO + 1, Mundo.NIVEL_AGUA + 1):
			t.blocos[i + camada * y] = Arredores.do_mar(t.origem.x + i % Mundo.CHUNK, y, t.origem.y + i / Mundo.CHUNK)
	t.topo.resize(camada)
	t.bioma.resize(camada)  # 0 = MAR
	return t
