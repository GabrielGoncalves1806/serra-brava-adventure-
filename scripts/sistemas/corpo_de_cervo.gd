extends Quadrupede
class_name CorpoDeCervo
# As poses do cervo: leve, de pescoço erguido. Pasta com o focinho na grama e de vez em quando ergue a cabeça e escuta; foge aos saltos, com o rabo branco em pé.

var _olha_em := 0.0
var _mira := 0.0

func _init() -> void:
	super()
	andar["passo"].merge({"volta": [0.72, 0.60], "alto": 0.085, "sobe": 0.018, "dobra": 0.05, "pesc": 0.14, "rabo": 0.0}, true)
	andar["trote"].merge({"volta": [1.1, 0.42], "alto": 0.13, "sobe": -0.040, "dobra": 0.08, "pesc": 0.05, "rabo": 1.2}, true)
	andar["galope"].merge({"volta": [1.35, 0.16], "chao": 0.27, "alto": 0.17, "sobe": -0.050, "salta": 0.13, "dobra": 0.80, "pesc": 0.24, "rabo": 2.5}, true)

func modelo() -> String:
	return "cervo"

func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.8, 0.8) if sorte.randf() < 0.7 else 0.0
		_olha_em = sorte.randf_range(1.0, 2.8)
	var quieto := 1.0 - smoothstep(0.2, 1.0, veloz)
	alvo.merge({"olha": _mira * quieto, "torce": _mira * 0.08 * quieto, "abana": sin(_t * 11.0) * 0.7 * maxf(0.0, sin(_t * 0.8) - 0.6) * 2.0, "orelha": 0.55 * smoothstep(3.0, 4.5, veloz), "teso": smoothstep(3.0, 4.5, veloz)}, true)

# Mastiga com o focinho na grama; ergue a cabeça, escuta, e volta.
func _pasta(_r: float) -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.7, 0.7)
		_olha_em = sorte.randf_range(1.0, 2.0)
	var come := smoothstep(-0.55, -0.25, sin(_t * 0.62 + 1.2))
	alvo.merge({"alto": -0.045 * come, "inclina": 0.17 * come, "avanca": 0.02 * come, "pesc": 1.98 * come, "cab": lerpf(0.02, 1.02 + 0.05 * sin(_t * 6.0), come), "olha": lerpf(_mira, 0.22 * sin(_t * 0.9), come), "abre": 0.05 * come, "frente": 0.08 * come,
		"boca": maxf(0.0, sin(_t * 8.0)) * 0.10, "orelha": lerpf(-0.2, 0.25, come), "abana": sin(_t * 12.0) * 0.8 * maxf(0.0, sin(_t * 0.7))}, true)
	pressa = 5.0
