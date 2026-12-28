extends RefCounted
class_name Braco
# Máquina que age na célula da frente, no seu ritmo. Só a conta: quem chama processar é a Fabrica.

const GOLPE_S := 1.2  # s entre um golpe e outro; a mão bate a cada 0,42
const OLHA_S := 0.5   # parado, de quanto em quanto tempo olha de novo pra frente

var celula: Vector3i
var dir: Vector3i
var trabalhando := false
var andou := 0.0      # s desde o último golpe
var ritmo := GOLPE_S
var _olha_em := 0.0

func _init(onde: Vector3i, giro: int) -> void:
	celula = onde
	dir = Esteira.DIRECOES[giro % 4]
	_olha_em = OLHA_S * (absi(hash(onde)) % 10) / 10.0  # cada uma no seu compasso: todas batendo no mesmo quadro engasga

func frente() -> Vector3i:
	return celula + dir

# "" = tem o que fazer ali agora.
func problema() -> String:
	return ""

func _agir() -> void:
	pass

func processar(dt: float, ligado: bool) -> void:
	if not ligado:
		trabalhando = false
		return
	if not trabalhando:
		_olha_em -= dt
		if _olha_em > 0.0:
			return
		_olha_em = OLHA_S
		trabalhando = problema() == ""
		andou = 0.0
		if not trabalhando:
			return
	andou += dt
	while trabalhando and andou >= ritmo:
		andou -= ritmo
		if problema() == "":  # pode ter mudado desde o último golpe
			_agir()
		trabalhando = problema() == ""

# "" = trabalhando.
func motivo(ligado: bool) -> String:
	return problema() if ligado else "Sem energia. Traga um fio até ele"

# Nada de dungeon, nem antes nem depois do chefe.
func _de_dungeon(p: Vector3i) -> bool:
	return Jogo.mundo.selado(p) or Jogo.masmorras != null and Jogo.masmorras.em(p) != null
