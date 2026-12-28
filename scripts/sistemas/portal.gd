extends RefCounted
class_name Portal
# O que um portal guarda: o nome, pra qual dos outros ele está virado e quanto a tampa já abriu. Quem sabe dos outros é o Portais.

const NENHUM := Vector3i(0, -1, 0)
const ABRE_S := 2.4    # s com a força cheia; com menos, demora mais
const FECHA_S := 1.2

var nome := ""
var destino := NENHUM  # a célula do outro
var aberto := 0.0      # 0 = tampa fechada, 1 = toda aberta
var trabalhando := false

# passo: 0 = não dá pra ir a lugar nenhum; daí a 1, a força que chega. Quem calcula é Portais.passo.
func processar(dt: float, passo: float) -> void:
	trabalhando = passo > 0.0
	aberto = move_toward(aberto, 1.0 if trabalhando else 0.0, dt * (passo / ABRE_S if trabalhando else 1.0 / FECHA_S))

# A língua das peças da Fabrica: ele não guarda item nenhum.
func aceita(_id: StringName) -> bool:
	return false

func inserir(_id: StringName, n: int) -> int:
	return n

func tirar(_id: StringName, _n: int) -> int:
	return 0

func proximo() -> StringName:
	return &""

func conteudo() -> Dictionary:
	return {}

func salvar() -> Dictionary:
	var d := {"nome": nome}
	if destino != NENHUM:
		d["destino"] = [destino.x - Mundo.MEIO, destino.y, destino.z - Mundo.MEIO]
	return d

func carregar(d: Dictionary) -> void:
	nome = str(d.get("nome", ""))
	var p: Array = d.get("destino", [])
	destino = Vector3i(int(p[0]) + Mundo.MEIO, int(p[1]), int(p[2]) + Mundo.MEIO) if p.size() == 3 else NENHUM
