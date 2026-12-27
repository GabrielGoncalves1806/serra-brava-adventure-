extends Quadrupede
class_name CorpoDeLobo
# As poses do lobo: calmo, alerta, ameaça, fareja, procura, deita, uiva, o bote e a queda. Quem manda no tempo do golpe é o Ataque.

var _vira_em := 0.0
var _mira := 0.0

func modelo() -> String:
	return "lobo"

func _calmo() -> void:
	_vira_em -= _passo
	if _vira_em <= 0.0:  # de vez em quando repara em alguma coisa
		_mira = sorte.randf_range(-0.6, 0.6) if sorte.randf() < 0.6 else 0.0
		_vira_em = sorte.randf_range(1.2, 3.2)
	var quieto := 1.0 - smoothstep(0.2, 1.0, veloz)
	alvo["olha"] = _mira * quieto
	alvo["torce"] = _mira * 0.12 * quieto
	alvo["pesc"] = 0.05
	alvo["boca"] = maxf(0.0, 0.10 + sin(_folego * 1.0) * 0.05) * smoothstep(3.0, 4.5, veloz) * 1.6
	alvo["orelha"] = 0.35 * smoothstep(3.0, 4.5, veloz)
	alvo["abana"] = sin(_t * 0.9) * 0.25 * quieto

# Notou: congela, cresce, orelha pra frente, e uma pata fica no ar.
func _alerta(_r: float) -> void:
	alvo.merge({"alto": 0.012, "inclina": -0.07, "pesc": -0.30, "cab": 0.02, "orelha": -0.18, "rabo": 0.35, "teso": 0.8, "fole": 0.4, "olho": 1.12, "avanca": 0.015, "pata": smoothstep(0.25, 0.5, _ha), "lado": -0.02}, true)
	pressa = 11.0

# Encarando: peito baixo, cabeça na linha do dorso, dente de fora, pelo em pé. Com a raiva, abaixa e treme mais.
func _ameaca(r: float) -> void:
	var rosna := 0.5 + 0.5 * sin(_t * 5.3) * sin(_t * 2.1)
	alvo.merge({"alto": -0.03 - 0.075 * r, "inclina": 0.13 + 0.15 * r, "avanca": -0.02 - 0.05 * r, "pesc": 0.62 + 0.16 * r, "cab": 0.06 - 0.06 * r, "boca": 0.16 + 0.10 * rosna + 0.14 * r, "orelha": 0.75 + 0.3 * r,
		"rabo": 0.75 + 0.35 * r, "teso": 1.0, "crista": 1.0, "olho": 0.72, "frente": 0.05 + 0.07 * r, "abre": 0.035 + 0.035 * r, "torce": sin(_t * 1.7) * 0.05, "fole": 1.6}, true)
	treme = 0.010 + 0.022 * r
	pressa = 8.0

# Sumiu: anda baixo, para a cabeça num lado, no outro, e escuta.
func _procura(_r: float) -> void:
	_vira_em -= _passo
	if _vira_em <= 0.0:
		_mira = -signf(_mira if _mira != 0.0 else 1.0) * sorte.randf_range(0.45, 0.9)
		_vira_em = sorte.randf_range(0.45, 0.8)
	alvo.merge({"alto": -0.03, "inclina": 0.07, "pesc": 0.42, "cab": 0.20 + sin(_t * 11.0) * 0.02, "olha": _mira, "torce": _mira * 0.22, "orelha": -0.15, "rabo": 0.25, "teso": 0.6, "crista": 0.5}, true)
	pressa = 9.0

# Focinho no chão, varrendo, em fungadas curtas.
func _fareja(_r: float) -> void:
	var funga := maxf(0.0, sin(_t * 19.0)) * smoothstep(-0.2, 0.4, sin(_t * 2.3))
	alvo.merge({"alto": -0.05, "inclina": 0.24, "pesc": 1.24, "cab": 0.80 + 0.07 * funga, "olha": sin(_t * 1.5) * 0.42, "torce": sin(_t * 1.5 + 0.6) * 0.10, "orelha": 0.25, "rabo": 0.10, "abana": sin(_t * 1.9) * 0.4, "frente": 0.03, "fole": 1.5, "olho": 0.85}, true)
	pressa = 6.0

# Primeiro os cotovelos, depois a garupa. Cochila, e de vez em quando ergue a cabeça e olha em volta.
func _deita(_r: float) -> void:
	var tras := smoothstep(0.45, 0.9, _ha)
	var repara := smoothstep(0.1, 0.5, sin(_t * 0.55 + 0.6))
	alvo.merge({"alto": lerpf(-0.20, -0.425, tras), "inclina": lerpf(0.34, -0.01, tras), "frente": 0.21, "tras": 0.20 * tras, "deitado": smoothstep(0.3, 0.9, _ha), "abre": 0.015,
		"pesc": lerpf(0.72, 0.12, repara), "cab": lerpf(0.10, 0.02, repara), "olha": sin(_t * 0.8) * 0.6 * repara, "olho": lerpf(0.28, 1.0, repara), "orelha": lerpf(0.35, -0.1, repara), "rabo": 0.12, "abana": 1.1, "fole": 1.5}, true)
	pressa = 6.0

# Junta o ar com a cabeça baixa, joga o focinho pro céu e sustenta; no fim a voz cai e a cabeça desce.
func _uiva(_r: float) -> void:
	var sobe := smoothstep(0.14, 0.62, _ha)
	var acaba := smoothstep(2.9, 3.4, _ha)
	var voz := sobe * (1.0 - acaba)
	alvo.merge({"inclina": lerpf(0.06, -0.13, voz), "alto": lerpf(-0.03, 0.0, voz), "pesc": lerpf(0.34, -0.62 + sin(_t * 1.9) * 0.04, voz), "cab": lerpf(0.30, -1.02 + sin(_t * 2.4) * 0.05, voz), "boca": (0.36 + sin(_t * 3.1) * 0.05) * voz,
		"orelha": voz * 0.95, "olho": lerpf(1.0, 0.12, voz), "rabo": -0.12, "fole": lerpf(2.6, 0.5, voz), "tras": 0.03 * voz}, true)
	treme = 0.006 * voz
	pressa = 7.0

# O bote. No aviso ele vira mola: o corpo inteiro cola no chão, de pernas abertas e rabo esticado pra trás, e no fim recua. A ameaça é alta e de rabo em pé: de longe, é a altura que diz qual é qual.
func _bote(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		1:
			var prende := smoothstep(0.78, 0.97, p)
			alvo.merge({"alto": -0.29 - 0.02 * prende, "inclina": 0.10 - 0.06 * prende, "avanca": -0.08 - 0.16 * prende, "pesc": 0.50 - 0.1 * prende, "cab": -0.20, "boca": 0.55, "orelha": 1.05, "rabo": 0.50, "teso": 1.0, "crista": 1.0, "olho": 1.1,
				"frente": 0.20, "abre": 0.13, "tras": 0.12, "flex": 0.05 + 0.24 * prende, "lado": sin(_t * 21.0) * 0.016 * (1.0 - prende)}, true)
			treme = 0.008 + 0.03 * prende
			pressa = 19.0
		2:
			no_ar = p < 0.86
			alvo.merge({"alto": 0.10 + sin(p * PI) * 0.26, "inclina": lerpf(-0.42, 0.24, p), "avanca": 0.05, "pesc": 0.50, "cab": lerpf(-0.30, 0.0, p), "boca": 0.95 if p < 0.7 else 0.0, "orelha": 1.05, "rabo": 0.9, "crista": 1.0, "flex": lerpf(-0.30, 0.05, p), "olho": 1.1}, true)
			pressa = 42.0
		3:
			var cai := (1.0 - p) * (1.0 - p)
			var sacode := smoothstep(0.12, 0.25, p) * (1.0 - smoothstep(0.5, 0.75, p))
			alvo.merge({"alto": -0.17 * cai, "inclina": 0.22 * cai, "flex": 0.14 * cai, "pesc": 0.45, "cab": 0.16 * (1.0 - p), "olha": sin(_t * 27.0) * 0.40 * sacode, "torce": sin(_t * 27.0 + 0.9) * 0.30 * sacode, "boca": 0.05 + 0.18 * p,
				"orelha": 0.5, "rabo": 0.35, "crista": 1.0 - 0.6 * p, "frente": 0.06 * cai, "abre": 0.03 * cai}, true)
			pressa = 20.0
