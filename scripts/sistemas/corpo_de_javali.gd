extends Quadrupede
class_name CorpoDeJavali
# As poses do javali: pesado, de passo curto, sempre fuçando. Na ameaça mostra a presa de cabeça erguida; no aviso da chifrada enfia o focinho no chão e raspa a pata.

var _olha_em := 0.0
var _mira := 0.0

func _init() -> void:
	super()
	andar["passo"].merge({"volta": [1.0, 0.62], "alto": 0.075, "sobe": 0.016, "dobra": 0.06, "pesc": 0.10, "rabo": 0.0}, true)
	andar["trote"].merge({"volta": [1.5, 0.55], "alto": 0.10, "sobe": -0.045, "dobra": 0.10, "pesc": 0.08, "rabo": 0.5}, true)
	andar["galope"].merge({"volta": [2.0, 0.20], "chao": 0.31, "alto": 0.14, "sobe": -0.07, "dobra": 0.75, "pesc": 0.12, "rabo": 1.5}, true)

func modelo() -> String:
	return "javali"

func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.4, 0.4) if sorte.randf() < 0.5 else 0.0
		_olha_em = sorte.randf_range(1.5, 3.5)
	var quieto := 1.0 - smoothstep(0.2, 1.0, veloz)
	alvo.merge({"olha": _mira * quieto, "torce": _mira * 0.1 * quieto, "abana": sin(_t * 7.0) * 0.5 * maxf(0.0, sin(_t * 0.9)), "orelha": 0.25 * smoothstep(2.0, 3.5, veloz), "crista": 0.15}, true)

# Fuça: o focinho empurra a terra, sobe um tico mastigando, e volta.
func _pasta(_r: float) -> void:
	var fuca := smoothstep(-0.3, 0.3, sin(_t * 0.7 + 0.5))
	alvo.merge({"alto": -0.05 * fuca, "inclina": 0.10 * fuca, "avanca": 0.02 * sin(_t * 3.4) * fuca, "pesc": lerpf(0.12, 0.42, fuca), "cab": lerpf(0.10, 0.52 + 0.10 * sin(_t * 3.4), fuca), "olha": sin(_t * 1.1) * 0.25 * fuca,
		"boca": (1.0 - fuca) * maxf(0.0, sin(_t * 9.0)) * 0.14, "abana": sin(_t * 8.0) * 0.6 * maxf(0.0, sin(_t * 0.6)), "orelha": 0.1, "crista": 0.1, "frente": 0.03}, true)
	pressa = 6.0

func _alerta(_r: float) -> void:
	alvo.merge({"alto": 0.015, "inclina": -0.06, "pesc": -0.22, "cab": -0.14, "orelha": -0.25, "teso": 0.8, "crista": 0.6, "fole": 0.4, "rabo": 1.4}, true)
	pressa = 11.0

# De frente pra pessoa: cabeça erguida, presa à mostra, a crina em pé, batendo o queixo.
func _ameaca(r: float) -> void:
	alvo.merge({"alto": 0.01, "inclina": -0.07 - 0.03 * r, "pesc": -0.20 - 0.04 * r, "cab": -0.17 + 0.04 * sin(_t * 2.0), "boca": 0.10 + 0.16 * maxf(0.0, sin(_t * (11.0 + 6.0 * r))), "torce": sin(_t * 1.9) * 0.10, "orelha": 0.40 + 0.22 * r,
		"rabo": 1.9, "teso": 1.0, "crista": 1.0, "abre": 0.03 + 0.02 * r, "fole": 1.8}, true)
	treme = 0.006 + 0.014 * r
	pressa = 8.0

func _procura(_r: float) -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = -signf(_mira if _mira != 0.0 else 1.0) * sorte.randf_range(0.3, 0.6)
		_olha_em = sorte.randf_range(0.5, 0.9)
	alvo.merge({"inclina": 0.04, "pesc": 0.12, "cab": 0.22 + sin(_t * 12.0) * 0.03, "olha": _mira, "torce": _mira * 0.2, "orelha": -0.2, "crista": 0.6, "teso": 0.5}, true)
	pressa = 9.0

# O focinho vai no chão, o peito desce, a corcova vira o ponto mais alto; raspa a pata, e no fim recua.
func _chifrada(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		1:
			var prende := smoothstep(0.80, 0.98, p)
			var raspa := 0.5 + 0.5 * sin(_t * 19.0)
			alvo.merge({"alto": -0.09 - 0.02 * prende, "inclina": 0.26 - 0.05 * prende, "avanca": -0.06 - 0.20 * prende, "pesc": 0.40, "cab": 0.62, "orelha": 1.0, "rabo": 2.0, "teso": 1.0, "crista": 1.0, "abre": 0.05, "tras": 0.04,
				"pata": (0.25 + 0.55 * raspa) * (1.0 - prende) * smoothstep(0.08, 0.2, p), "raspa": (0.10 - 0.24 * raspa) * (1.0 - prende), "flex": 0.10 + 0.14 * prende}, true)
			treme = 0.006 + 0.03 * prende
			pressa = 20.0
		2:
			alvo.merge({"alto": 0.03, "inclina": lerpf(0.14, -0.26, p), "avanca": 0.10, "pesc": lerpf(0.30, -0.62, p), "cab": lerpf(0.45, -0.72, p), "torce": 0.35 * p, "boca": 0.2, "orelha": 1.0, "rabo": 1.8, "crista": 1.0, "flex": -0.18}, true)
			pressa = 34.0
		3:
			var cai := (1.0 - p) * (1.0 - p)
			alvo.merge({"alto": -0.05 * cai, "pesc": 0.18, "cab": 0.24, "olha": sin(_t * 17.0) * 0.30 * smoothstep(0.1, 0.3, p) * (1.0 - smoothstep(0.5, 0.8, p)), "torce": sin(_t * 17.0 + 0.9) * 0.22 * (1.0 - p), "boca": 0.10, "orelha": 0.4, "crista": 1.0 - 0.4 * p, "fole": 2.4}, true)
			pressa = 13.0
