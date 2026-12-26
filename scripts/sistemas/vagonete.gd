extends MovelDeMasmorra
class_name Vagonete
# O carrinho que se empurra. Corre o trilho até a ponta: parou na placa, a sala está feita; parou em qualquer outro lugar, volta sozinho pra onde estava.

const CORRE := 5.5       # m/s
const VOLTA := 3.2
const ESPERA_S := 0.9    # na ponta errada, antes de voltar
const PERTO := 1.15      # m: não passa por cima de ninguém, espera sair

var caminho: Array[Vector3i] = []  # vazio = parado
var _anda := 0.0         # m já andados
var _voltando := false
var _espera := 0.0
var _casa: Vector3i      # onde ele mora

func _visual() -> void:
	super()
	_casa = celula
	_corpo.mesh = Modelos.malha("vagonete")
	_corpo.rotation.y = _ao_acaso()

# Num save em que a sala já está feita, ele amanhece em cima da placa.
func fincar(mundo: Mundo) -> void:
	if usado():
		var placa := Recheio.onde(masmorra, "P", sala)
		celula = placa
		position = Vector3(placa) + Vector3(0.5, 0, 0.5)
		_corpo.rotation.y = _ao_acaso()
	super(mundo)

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func texto_acao() -> String:
	return "" if usado() or not caminho.is_empty() else "Empurrar o vagonete"

func interagir(_quem: Node = null) -> void:
	if texto_acao() == "":
		return
	caminho = Trilhos.caminho(Recheio.trilho_de(masmorra, sala), celula, ChaveDoTrilho.desvios(masmorra.vivas, sala))
	_anda = 0.0
	_voltando = false
	_mundo.ocupados.erase(celula)
	Sons.tocar("vagonete", position)

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	andar(dt)

func andar(dt: float) -> void:
	if caminho.is_empty():
		return
	if _espera > 0:
		_espera -= dt
		if _espera <= 0:
			_voltando = true
			Sons.tocar("vagonete", position)
		return
	var passo := (VOLTA if _voltando else CORRE) * dt
	var antes := position
	var nova := _onde(_anda + (-passo if _voltando else passo))
	if Jogo.pessoas.any(func(p: Pessoa) -> bool: return is_instance_valid(p) and p.corpo != null and _tapa(p.corpo.position, nova)):
		return
	_anda += -passo if _voltando else passo
	position = nova
	if nova.distance_to(antes) > 0.001:
		_corpo.rotation.y = atan2(nova.x - antes.x, nova.z - antes.z) + (PI if _voltando else 0.0)
	if _voltando and _anda <= 0:
		_parar(_casa)
	elif not _voltando and _anda >= caminho.size() - 1:
		_chegar()

# Tem alguém na frente dele, no rumo em que vai?
func _tapa(quem: Vector3, nova: Vector3) -> bool:
	var falta := (quem - position) * Vector3(1, 0, 1)
	return absf(quem.y - position.y) < 1.2 and falta.length() < PERTO and falta.dot(nova - position) > 0

func _onde(m: float) -> Vector3:
	var k := clampi(floori(m), 0, caminho.size() - 1)
	var a := Vector3(caminho[k]) + Vector3(0.5, 0, 0.5)
	return a.lerp(Vector3(caminho[mini(k + 1, caminho.size() - 1)]) + Vector3(0.5, 0, 0.5), clampf(m - k, 0.0, 1.0))

func _chegar() -> void:
	var fim := caminho[-1]
	Sons.tocar("batida_de_ferro", position)
	if Recheio.trilho_de(masmorra, sala)[fim] == "P":
		_parar(fim)
		masmorra.vivas.fazer(sala)
	else:
		_espera = ESPERA_S

func _parar(onde: Vector3i) -> void:
	caminho = []
	_voltando = false
	celula = onde
	position = Vector3(onde) + Vector3(0.5, 0, 0.5)
	_mundo.ocupados[onde] = self
	_mundo.sombrear(self, position)
