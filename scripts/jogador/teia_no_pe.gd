extends RefCounted
class_name TeiaNoPe
# A teia que a Aranha-rainha cospe prende o pé por uns instantes: mal se anda, não se pula nem se rola. Passa sozinha; cada golpe que a pessoa dá arranca um pedaço, e com a tocha na mão some logo.

const LENTO := 0.16
const GOLPE_TIRA := 0.55    # s
const FOGO_TIRA := 6.0      # vezes mais depressa

var resta := 0.0
var _quem: Jogador
var _golpe := 0
var _batida := false        # alguém está soltando, e não só o tempo
var _malha: MeshInstance3D

func _init(quem: Jogador) -> void:
	_quem = quem

func preso() -> bool:
	return resta > 0.0

func grudar(por: float) -> void:
	resta = maxf(resta, por)
	_batida = false
	_quem.status.males.pegar(&"teia")
	_golpe = _quem.golpe.numero
	_quem.rolamento.parar()
	Sons.tocar("estica", _quem.corpo.position)
	if _malha == null and _quem.is_inside_tree():
		_malha = MeshInstance3D.new()
		_malha.mesh = Mata.teia_no_chao()
		_malha.scale = Vector3.ONE * 0.42
		_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_quem.boneco.add_child(_malha)

func soltar() -> void:
	resta = 0.0

# Quanto da velocidade sobra, a cada passo.
func passar(dt: float) -> float:
	if resta > 0.0:
		var com_fogo := _quem.mao() in TeiaDoVao.FOGO or _quem.segunda() in TeiaDoVao.FOGO
		if _quem.golpe.numero != _golpe:
			_golpe = _quem.golpe.numero
			resta -= GOLPE_TIRA
			_batida = true
		resta -= dt * (FOGO_TIRA if com_fogo else 1.0)
		if resta <= 0.0 and (_batida or com_fogo):
			_quem.status.males.soltar(&"teia")
	if _malha != null:
		_malha.visible = resta > 0.0
	return LENTO if resta > 0.0 else 1.0
