extends Quadrupede
class_name CorpoDeCabra
# As poses da cabra-montesa: passo firme e curto, queixo sempre mastigando. Pra marrada ela abaixa a cabeça, raspa a pata, recua, e vai de chifre.

var _olha_em := 0.0
var _mira := 0.0

func _init() -> void:
	super()
	andar["passo"].merge({"volta": [0.85, 0.62], "alto": 0.095, "sobe": 0.020, "dobra": 0.05, "pesc": 0.10, "rabo": 0.0}, true)
	andar["trote"].merge({"volta": [1.25, 0.46], "alto": 0.13, "sobe": -0.040, "dobra": 0.08, "pesc": 0.08, "rabo": 0.3}, true)
	andar["galope"].merge({"volta": [1.55, 0.18], "chao": 0.28, "alto": 0.17, "sobe": -0.055, "salta": 0.09, "dobra": 0.80, "pesc": 0.20, "rabo": 0.6}, true)

func modelo() -> String:
	return "cabra"

func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.7, 0.7) if sorte.randf() < 0.6 else 0.0
		_olha_em = sorte.randf_range(1.2, 3.0)
	var quieto := 1.0 - smoothstep(0.2, 1.0, veloz)
	alvo.merge({"olha": _mira * quieto, "torce": _mira * 0.12 * quieto, "boca": quieto * maxf(0.0, sin(_t * 6.5)) * 0.14, "abana": sin(_t * 13.0) * 0.7 * maxf(0.0, sin(_t * 0.7) - 0.4), "orelha": 0.3 * smoothstep(2.0, 3.5, veloz)}, true)

# Arranca o capim do chão, ergue a cabeça e mastiga de lado, olhando pra nada.
func _pasta(_r: float) -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.6, 0.6)
		_olha_em = sorte.randf_range(1.4, 2.6)
	var come := smoothstep(-0.2, 0.15, sin(_t * 0.55 + 0.4))
	alvo.merge({"alto": -0.05 * come, "inclina": 0.20 * come, "pesc": 1.45 * come, "cab": lerpf(0.02 + 0.03 * sin(_t * 6.0), 0.85 + 0.10 * sin(_t * 5.0), come), "olha": lerpf(_mira, 0.2 * sin(_t), come), "torce": lerpf(0.10 * sin(_t * 6.0), 0.0, come), "boca": lerpf(maxf(0.0, sin(_t * 6.0)) * 0.22, 0.10, come),
		"frente": 0.07 * come, "abre": 0.05 * come, "abana": sin(_t * 12.0) * 0.6 * maxf(0.0, sin(_t * 0.6))}, true)
	pressa = 6.0

func _alerta(_r: float) -> void:
	alvo.merge({"alto": 0.02, "inclina": -0.06, "pesc": -0.16, "orelha": -0.3, "teso": 0.8, "rabo": 0.8, "olho": 1.15}, true)
	pressa = 12.0

# Encarando: peito erguido, sacode os chifres de lado e bate a pata, cada vez mais.
func _ameaca(r: float) -> void:
	alvo.merge({"alto": 0.01, "inclina": -0.02 + 0.10 * r, "pesc": lerpf(-0.10, 0.45, r), "cab": lerpf(0.10, 0.55, r) + 0.05 * sin(_t * 3.0), "torce": sin(_t * (3.0 + 4.0 * r)) * 0.22, "orelha": 0.5, "rabo": 1.0, "teso": 1.0, "fole": 1.8,
		"pata": maxf(0.0, sin(_t * 7.0)) * 0.55 * r, "abre": 0.03}, true)
	treme = 0.010 * r
	pressa = 9.0

func _procura(_r: float) -> void:
	alvo.merge({"pesc": -0.05, "olha": sin(_t * 2.0) * 0.8, "orelha": -0.2, "teso": 0.5}, true)
	pressa = 9.0

# A marrada: chifre no chão, raspa três vezes, recua o corpo todo; vai de testa, e no fim joga a cabeça pra cima.
func _marrada(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		1:
			var prende := smoothstep(0.76, 0.96, p)
			var raspa := 0.5 + 0.5 * sin(p * TAU * 3.0 - PI / 2.0)
			alvo.merge({"alto": -0.06 - 0.05 * prende, "inclina": 0.20, "avanca": -0.05 - 0.24 * prende, "pesc": 0.98, "cab": 1.05, "orelha": 0.9, "rabo": 1.3, "teso": 1.0, "abre": 0.05, "tras": 0.05,
				"pata": (0.25 + 0.65 * raspa) * (1.0 - prende) * smoothstep(0.05, 0.15, p), "raspa": (0.12 - 0.28 * raspa) * (1.0 - prende), "flex": 0.12 * prende}, true)
			treme = 0.004 + 0.026 * prende
			pressa = 17.0
		2:
			alvo.merge({"alto": -0.02, "inclina": lerpf(0.18, -0.08, p), "avanca": 0.10, "pesc": lerpf(1.0, 0.20, smoothstep(0.7, 1.0, p)), "cab": lerpf(1.05, -0.35, smoothstep(0.72, 1.0, p)), "orelha": 1.0, "rabo": 1.4, "flex": -0.12}, true)
			pressa = 30.0
		3:
			var cai := (1.0 - p) * (1.0 - p)
			alvo.merge({"alto": -0.04 * cai, "pesc": -0.05, "cab": 0.12, "torce": sin(_t * 15.0) * 0.30 * (1.0 - smoothstep(0.3, 0.8, p)), "orelha": 0.4, "fole": 2.2, "boca": 0.10}, true)
			pressa = 12.0
