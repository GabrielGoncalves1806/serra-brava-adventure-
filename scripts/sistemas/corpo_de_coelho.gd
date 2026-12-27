extends Quadrupede
class_name CorpoDeCoelho
# As poses do coelho: anda e foge aos pulos, as duas de trás juntas. Parado, o nariz não para; de vez em quando senta e escuta.

var _olha_em := 0.0
var _mira := 0.0

func _init() -> void:
	super()
	andar["passo"].merge({"toca": [0.48, 0.55, 0.0, 0.03], "chao": 0.33, "volta": [1.0, 0.42], "alto": 0.12, "sobe": -0.05, "salta": 0.28, "dobra": 1.0, "pesc": 0.05, "rabo": 0.2}, true)
	andar["trote"].merge({"toca": [0.48, 0.55, 0.0, 0.03], "chao": 0.30, "volta": [1.0, 0.38], "alto": 0.16, "sobe": -0.07, "salta": 0.42, "dobra": 1.3, "pesc": 0.05, "rabo": 0.3}, true)
	andar["galope"].merge({"toca": [0.46, 0.53, 0.0, 0.04], "chao": 0.27, "volta": [1.15, 0.20], "alto": 0.20, "sobe": -0.10, "salta": 0.56, "dobra": 1.7, "pesc": 0.15, "rabo": 0.4}, true)

func modelo() -> String:
	return "coelho"

func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.7, 0.7) if sorte.randf() < 0.6 else 0.0
		_olha_em = sorte.randf_range(0.7, 2.0)
	var quieto := 1.0 - smoothstep(0.2, 0.9, veloz)
	alvo.merge({"olha": _mira * quieto, "torce": _mira * 0.15 * quieto, "cab": 0.04 + sin(_t * 26.0) * 0.012 * quieto, "orelha": 0.10 + 0.95 * smoothstep(2.2, 3.6, veloz), "fole": 2.0}, true)
	pressa = 11.0

# Rói a grama; de vez em quando senta nas patas de trás, de mão no peito e orelha em pé.
func _pasta(_r: float) -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.8, 0.8)
		_olha_em = sorte.randf_range(0.6, 1.4)
	var senta := smoothstep(0.45, 0.65, sin(_t * 0.55))
	var roi := 1.0 - senta
	alvo.merge({"inclina": lerpf(0.10, -0.85, senta), "alto": lerpf(-0.04, 0.17, senta), "avanca": lerpf(0.0, -0.10, senta), "pesc": lerpf(0.75, -0.25, senta), "cab": lerpf(0.62 + sin(_t * 14.0) * 0.05, -0.04 + sin(_t * 26.0) * 0.012, senta), "olha": lerpf(sin(_t * 1.3) * 0.2, _mira, senta),
		"boca": roi * maxf(0.0, sin(_t * 14.0)) * 0.10, "orelha": lerpf(0.45, -0.10, senta), "maos": senta, "fole": 2.0}, true)
	pressa = 8.0
