extends RefCounted
class_name ChamaViva
# O fogo do dragão que se leva de um braseiro da geleira. Enquanto dura, ele ocupa a segunda mão como se fosse um item: por isso aparece em toda visão, e quem leva fogo fica sem escudo.
# Derrete a parede fina de gelo (GeloDoVao). O vento e a água apagam. Não vai pra mochila nem pro save.

const ITEM := &"fogo_de_dragao"
const DURA_S := 25.0
const FRACA_S := 5.0         # no fim ele fraqueja: é o aviso
const OLHA_A_CADA := 0.4     # s, pra saber se ainda está na dungeon

var resta := 0.0
var _olha_em := 0.0
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

func acesa() -> bool:
	return resta > 0.0

func pegar() -> void:
	var nova := not acesa()
	resta = DURA_S
	_olha_em = OLHA_A_CADA
	Sons.tocar("acende_lanterna", _quem.corpo.position + Vector3.UP)
	if nova:
		_quem._ao_mudar_mao()

func apagar() -> void:
	if not acesa():
		return
	resta = 0.0
	Sons.tocar("apaga_lanterna", _quem.corpo.position + Vector3.UP)
	_quem._ao_mudar_mao()

func passar(dt: float) -> void:
	if not acesa():
		return
	resta -= dt
	_olha_em -= dt
	if resta <= 0.0 or _quem.corpo.na_agua() or _quem.dormindo or _olha_em <= 0.0 and _longe():
		resta = maxf(resta, 0.001)
		apagar()

# Longe do gelo ela não vive: o fogo dele não sai da dungeon.
func _longe() -> bool:
	_olha_em = OLHA_A_CADA
	return Jogo.masmorras == null or Jogo.masmorras.em(Vector3i(_quem.corpo.position.floor())) == null

# De 0 a 1: quanto ela clareia agora. No fim, some e volta.
func forca() -> float:
	return 0.25 if resta < FRACA_S and fmod(resta * 4.0, 1.0) < 0.35 else 1.0
