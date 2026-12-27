extends RefCounted
class_name Funil
# Junta o que está solto no chão em volta. Entregar ao que está atrás dele é com o Transporte.

const CABE := 20        # somando tudo
const LONGE := 3.0      # m, no plano
const ALTO := 2.0       # e pra cima ou pra baixo
const PUXA_S := 0.5

var celula: Vector3i
var dir: Vector3i       # pra onde a boca olha; entrega do outro lado
var tem: Dictionary = {}
var trabalhando := false  # juntou ou entregou há pouco
var _em := 0.0

func _init(onde: Vector3i, giro: int) -> void:
	celula = onde
	dir = Esteira.DIRECOES[giro % 4]

# Só do chão.
func aceita(_id: StringName) -> bool:
	return false

func inserir(_id: StringName, n: int) -> int:
	return n

func tirar(id: StringName, n: int) -> int:
	var vai := clampi(n, 0, tem.get(id, 0))
	if vai > 0:
		tem[id] -= vai
		if tem[id] == 0:
			tem.erase(id)
	return vai

func proximo() -> StringName:
	return &"" if tem.is_empty() else tem.keys()[0]

func conteudo() -> Dictionary:
	return tem.duplicate()

# true = é hora de entregar um.
func juntar(dt: float) -> bool:
	_em += dt
	if _em < PUXA_S:
		return false
	_em = minf(_em - PUXA_S, PUXA_S)
	var vaga := CABE
	for id: StringName in tem:
		vaga -= tem[id]
	trabalhando = not tem.is_empty()
	var meio := Vector3(celula) + Vector3.ONE * 0.5
	for d in Jogo.drops.lista():
		if vaga <= 0:
			break
		var falta := d.position - meio
		if d.fincado or absf(falta.y) > ALTO or Vector2(falta.x, falta.z).length() > LONGE:
			continue
		var vai := mini(d.n, vaga)
		tem[d.id] = int(tem.get(d.id, 0)) + vai
		vaga -= vai
		d.n -= vai
		trabalhando = true
		if d.n <= 0:
			d.queue_free()
	return true

func motivo(_ligado: bool) -> String:
	return "" if trabalhando else "Nada solto por perto"

func salvar() -> Dictionary:
	return {"tem": tem}

func carregar(d: Dictionary) -> void:
	tem.clear()
	for id: String in d.get("tem", {}):
		tem[StringName(id)] = int(d["tem"][id])
