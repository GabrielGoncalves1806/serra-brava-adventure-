extends Quadrupede
class_name CorpoDeRaposa
# As poses da raposa: passo miúdo e ligeiro, orelha que não para, e o rabão que vai atrás. Fuça, escuta, e mergulha de cabeça no capim atrás de rato; espreita a carne rente ao chão, e senta pra comer.

const MERGULHO_S := 2.6      # o mergulho inteiro: escuta, junta, voa, enfia a cabeça, e sai

var _olha_em := 0.0
var _mira := 0.0

func _init() -> void:
	super()
	andar["passo"].merge({"volta": [1.05, 0.72], "alto": 0.055, "sobe": 0.016, "pesc": 0.22, "rabo": 0.10}, true)
	andar["trote"].merge({"volta": [1.5, 0.50], "alto": 0.10, "sobe": -0.030, "pesc": 0.20, "rabo": 0.25}, true)
	andar["galope"].merge({"volta": [1.75, 0.20], "alto": 0.15, "sobe": -0.055, "salta": 0.06, "dobra": 1.35, "pesc": 0.36, "rabo": 0.45}, true)

func modelo() -> String:
	return "raposa"

func _calmo() -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.8, 0.8) if sorte.randf() < 0.7 else 0.0
		_olha_em = sorte.randf_range(0.6, 1.8)
	var quieto := 1.0 - smoothstep(0.2, 1.0, veloz)
	alvo.merge({"olha": _mira * quieto, "torce": _mira * 0.22 * quieto, "pesc": 0.04, "orelha": 0.45 * smoothstep(2.5, 4.0, veloz), "abana": sin(_t * 1.4) * 0.35 * quieto, "boca": 0.18 * smoothstep(3.0, 4.5, veloz)}, true)
	pressa = 10.0

# Fuçando: focinho no chão, de um lado pro outro, e a cabeça que sobe de estalo pra escutar.
func _pasta(_r: float) -> void:
	_olha_em -= _passo
	if _olha_em <= 0.0:
		_mira = sorte.randf_range(-0.7, 0.7)
		_olha_em = sorte.randf_range(0.7, 1.5)
	var fuca := smoothstep(-0.35, -0.1, sin(_t * 0.9 + 0.8))
	alvo.merge({"alto": -0.05 * fuca, "inclina": 0.20 * fuca, "pesc": lerpf(-0.10, 1.10, fuca), "cab": lerpf(0.0, 0.72 + 0.07 * maxf(0.0, sin(_t * 17.0)), fuca), "olha": lerpf(_mira, 0.35 * sin(_t * 1.8), fuca), "torce": lerpf(_mira * 0.35, 0.0, fuca), "orelha": lerpf(-0.2, 0.2, fuca), "abana": sin(_t * 1.7) * 0.5, "rabo": 0.10}, true)
	pressa = 9.0

func _alerta(_r: float) -> void:
	alvo.merge({"alto": 0.02, "inclina": -0.06, "pesc": -0.28, "orelha": -0.2, "rabo": 0.10, "olho": 1.15, "pata": smoothstep(0.2, 0.45, _ha), "lado": -0.012}, true)
	pressa = 13.0

# Vem buscar a carne: barriga no chão, cabeça baixa, o rabo esticado atrás.
func _espreita(_r: float) -> void:
	alvo.merge({"alto": -0.17, "inclina": 0.05, "pesc": 0.62, "cab": -0.12, "orelha": -0.15, "rabo": 0.45, "teso": 0.5, "olho": 1.1, "abana": sin(_t * 5.0) * 0.15, "flex": 0.04}, true)
	pressa = 8.0

# Com a carne na boca: cabeça alta, pra não pisar nela.
func _leva(_r: float) -> void:
	alvo.merge({"pesc": -0.16, "cab": 0.02, "boca": 0.34, "orelha": 0.5, "rabo": 0.3}, true)
	pressa = 12.0

func _come(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 5.5))
	alvo.merge({"alto": -0.07, "inclina": 0.26, "pesc": 1.15, "cab": 0.62 - 0.22 * puxa, "torce": sin(_t * 5.5) * 0.30, "boca": 0.10 + 0.28 * maxf(0.0, sin(_t * 11.0)), "orelha": 0.25, "abana": sin(_t * 3.0) * 0.6, "frente": 0.05}, true)
	pressa = 12.0

# O mergulho no capim: torce a cabeça escutando, junta, voa de arco e enterra o focinho, com o rabo em pé.
func _mergulha(_r: float) -> void:
	var p := fposmod(_ha, MERGULHO_S) / MERGULHO_S
	if p < 0.34:
		alvo.merge({"pesc": -0.10, "cab": 0.42, "torce": 0.5 * signf(sin(_t * 3.1)), "orelha": -0.25, "olho": 1.15, "pata": 0.6 * smoothstep(0.08, 0.2, p)}, true)
		pressa = 12.0
	elif p < 0.48:
		var s := smoothstep(0.34, 0.44, p)
		alvo.merge({"alto": -0.17 * s, "inclina": -0.10 * s, "flex": 0.22 * s, "pesc": 0.30, "orelha": -0.2, "rabo": 0.2, "tras": 0.05}, true)
		pressa = 16.0
	elif p < 0.66:
		var u := inverse_lerp(0.48, 0.66, p)
		no_ar = true
		alvo.merge({"alto": 0.10 + 1.15 * 4.0 * u * (1.0 - u) * 0.62, "inclina": lerpf(-0.95, 1.15, u), "flex": lerpf(-0.25, 0.30, u), "pesc": lerpf(0.1, 0.7, u), "cab": lerpf(0.0, 0.5, u), "orelha": 0.7, "rabo": 0.8}, true)
		pressa = 34.0
	else:
		var sai := smoothstep(0.88, 1.0, p)
		alvo.merge({"alto": -0.09 * (1.0 - sai), "inclina": 0.55 * (1.0 - sai), "pesc": 1.05 * (1.0 - sai), "cab": 0.75 * (1.0 - sai), "olha": sin(_t * 15.0) * 0.28 * (1.0 - sai), "orelha": 0.6, "rabo": 1.05 * (1.0 - sai), "abana": sin(_t * 9.0) * 0.7}, true)
		pressa = 18.0
