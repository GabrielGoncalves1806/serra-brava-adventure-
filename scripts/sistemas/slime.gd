extends Animal
class_name Slime
# A gosma do campo e do pântano. Só anda aos pulos, não corre atrás de ninguém por muito tempo, e cai em cima de quem provoca.
# O grande, vencido, estoura em pequenos (`vira`, em ESPECIES). O corpo, que achata e estica, é o CorpoDeSlime.

const SALTO_S := 0.86      # um pulo inteiro: junta, voa e se ajeita
const JUNTA := 0.3         # até aqui do pulo está no chão, juntando
const CAI := 0.72          # e daqui em diante, no chão de novo
const NASCE_S := 0.16      # quanto o pequeno voa pra fora do grande
const RESPIRA := 1.3       # s de sossego de quem acabou de nascer
const BOIANDO := 2.4       # m/s pra sair da água
const MARGEM := 12         # m em que procura a beira

var _salto := 0.0          # 0 a 1, de um pulo
var _beira := Vector3.ZERO  # pra que lado é a terra, de quem caiu na água
var _beira_em := 0.0

func _montar_modelo() -> void:
	super()
	if not dados().get("tamanho", 1.0) is Array:  # o rei muda de tamanho sozinho
		_modelo.scale = Vector3.ONE * float(dados().get("tamanho", 1.0))

func _gosma() -> CorpoDeSlime:
	return _vivo as CorpoDeSlime

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	super(nova, onde, da_fauna, mundo)
	_gosma().enfeite = "cogumelo" if mundo.bioma(onde) == Terreno.Bioma.PANTANO else CorpoDeSlime.ENFEITES[get_instance_id() / 7 % 2]

func _decidir(dt: float) -> Vector3:
	return _aos_pulos(super(dt), dt)

func _sumir_dali(dt: float) -> Vector3:
	return _aos_pulos(super(dt), dt)

func _atacar(dt: float) -> Vector3:
	_salto = 0.0
	return super(dt)

# Só sai do lugar no ar, e por isso mais depressa: na média dá o passo que ele queria.
func _aos_pulos(quer: Vector3, dt: float) -> Vector3:
	if quer.length() < 0.1 and _salto <= 0.0 or ataque.ativo():
		return Vector3.ZERO
	var era := _salto
	_salto += dt / SALTO_S
	if era < CAI and _salto >= CAI:
		Sons.tocar("ploft", corpo.position, 1.0 / sqrt(_modelo.scale.x))
	if _salto >= 1.0:
		_salto = 0.0
	return quer / (CAI - JUNTA) if _salto > JUNTA and _salto < CAI else Vector3.ZERO

# Sozinho ele não entra na água. Empurrado pra dentro, boia e vai pra beira mais perto: em volta dele tudo é água, e o desvio de todo bicho não sairia do lugar.
func _desviar(quer: Vector3, dt: float) -> Vector3:
	if not _molha(corpo.position):
		return super(quer, dt)
	_salto = 0.0
	corpo.pular()
	_beira_em -= dt
	if _beira == Vector3.ZERO or _beira_em <= 0.0:
		_beira_em = 0.5
		_beira = _achar_a_beira()
	return _beira * BOIANDO

func _achar_a_beira() -> Vector3:
	for r in range(1, MARGEM + 1):
		for k in 12:
			var pra := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12.0)
			var p := corpo.position + pra * r
			if not _molha(p) and absf(corpo.mundo.altura(floori(p.x), floori(p.z)) - corpo.position.y) < 3.0:
				return pra
	return _ate(casa).normalized() if casa != Vector3.INF else Vector3.ZERO

func _animar_vivo(dt: float) -> void:
	_gosma().pulo = _salto
	super(dt)

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida > 0:
		_gosma().levar(_modelo.basis.orthonormalized().inverse() * _ate(de), forca)
	elif rende:
		_dividir(de)

# Cada pedaço pula pra um lado, já de cara fechada, e respira antes do primeiro bote.
func _dividir(de: Vector3) -> void:
	var foge := _longe_de(de)
	for especie_dele: String in dados().get("vira", {}):
		var quantos: int = dados()["vira"][especie_dele]
		for i in quantos:
			_parir(especie_dele, foge.rotated(Vector3.UP, lerpf(-1.25, 1.25, i / maxf(1.0, quantos - 1.0))), de, 0.3, i)

# Um pequeno que sai dele pra este lado. fora = m do meio dele; vez = qual é, pra não virem todos juntos.
func _parir(qual: String, pra: Vector3, de: Vector3, fora: float, vez: int) -> void:
	var onde := corpo.position + pra * fora
	var filho := fauna.criar(qual, onde if not corpo.mundo.barra(Vector3i((onde + pra * 0.4).floor())) else corpo.position) as Slime
	if _gosma().enfeite in CorpoDeSlime.ENFEITES:
		filho._gosma().enfeite = _gosma().enfeite
	filho.bando = bando if bando != 0 else -int(get_instance_id() % 100000)
	filho.casa = casa
	filho.quintal = quintal
	filho._empurrao = NASCE_S
	filho._empurra_de = onde - pra
	filho._salto = JUNTA + 0.01
	filho._modelo.rotation.y = atan2(-pra.x, -pra.z)
	filho.atencao.ultimo = de
	filho.atencao.enfurecer(false)
	filho.ataque._folga = RESPIRA + vez * 0.5
