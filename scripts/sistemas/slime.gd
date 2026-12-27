extends Animal
class_name Slime
# A gosma do campo e do pântano. Só anda aos pulos, não corre atrás de ninguém por muito tempo, e cai em cima de quem provoca.
# O grande, vencido, estoura em pequenos (`vira`, em ESPECIES). O corpo, que achata e estica, é o CorpoDeSlime.

const SALTO_S := 0.86      # um pulo inteiro: junta, voa e se ajeita
const JUNTA := 0.3         # até aqui do pulo está no chão, juntando
const CAI := 0.72          # e daqui em diante, no chão de novo
const NASCE_S := 0.16      # quanto o pequeno voa pra fora do grande
const RESPIRA := 1.3       # s de sossego de quem acabou de nascer

var _salto := 0.0          # 0 a 1, de um pulo

func _montar_modelo() -> void:
	super()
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
			var pra := foge.rotated(Vector3.UP, lerpf(-1.25, 1.25, i / maxf(1.0, quantos - 1.0)))
			var onde := corpo.position + pra * 0.3
			var filho := fauna.criar(especie_dele, onde if not corpo.mundo.barra(Vector3i((onde + pra * corpo.largura * 0.5).floor())) else corpo.position) as Slime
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
			filho.ataque._folga = RESPIRA + i * 0.5
