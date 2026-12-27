extends RefCounted
class_name PoseDeDragao
# Que pose o dragão faz em cada hora. Só conta: quem põe no esqueleto, e dá o passo, o atraso e o balanço, é o CorpoDeDragao. Quem manda no tempo é o Ataque.
# Ângulos em rad: x positivo baixa a cabeça, o pescoço e a frente do corpo, e levanta o rabo; y positivo vira pra esquerda dele. pescoco_1 e pescoco_2 são a metade de baixo e a de cima;
# rabo_1 a rabo_3, da raiz à ponta. sobe = m que o corpo sai da altura de em pé. asas = [quanto abre, de 0 a 1; quanto está pra cima]. folego = quanto o peito enche.
# fogo = [até onde subiu, da barriga à boca; com que força]. olho = quanto fecha. vivo = quanto ele balança sozinho.
# chapada = 1: solta do chão, a pata continua deitada.
# patas_f e patas_t = m que as da frente e as de trás saem do lugar de pisar (x pra fora). pes = 1 solta as patas do chão, e aí voo_f e voo_t dizem onde elas ficam, contado do peito e do quadril.

const EM_PE := {"corpo": Vector3.ZERO, "sobe": Vector3.ZERO, "pescoco_1": Vector3.ZERO, "pescoco_2": Vector3.ZERO, "cabeca": Vector3(0.04, 0, 0), "mandibula": Vector3(0.03, 0, 0),
	"rabo_1": Vector3.ZERO, "rabo_2": Vector3.ZERO, "rabo_3": Vector3.ZERO, "asas": Vector3.ZERO, "folego": Vector3.ZERO, "fogo": Vector3.ZERO, "olho": Vector3.ZERO, "vivo": Vector3.RIGHT,
	"patas_f": Vector3.ZERO, "patas_t": Vector3.ZERO, "pes": Vector3.ZERO, "voo_f": Vector3(0.46, -0.95, 0.35), "voo_t": Vector3(0.46, -0.72, -0.95), "chapada": Vector3.ZERO}
# Vencido: no chão, o pescoço esticado e a asa por cima.
const CAIDO := {"corpo": Vector3(0.05, 0, 0.16), "sobe": Vector3(0, -1.12, 0), "pescoco_1": Vector3(1.05, 0.35, 0), "pescoco_2": Vector3(0.62, 0.3, 0.2), "cabeca": Vector3(-0.55, 0.2, 0.35), "mandibula": Vector3(0.22, 0, 0),
	"rabo_1": Vector3(0.36, 0.3, 0), "rabo_2": Vector3(0.05, 0.5, 0), "rabo_3": Vector3(-0.1, 0.3, 0), "asas": Vector3(0.75, -0.38, 0), "olho": Vector3(1, 0, 0), "vivo": Vector3.ZERO, "patas_f": Vector3(0.35, 0, 0.75), "patas_t": Vector3(0.35, 0, 0.45)}

# A pose inteira de um instante, sem guardar nada: serve pra foto e pra teste. ritmo = 0 parado, 1 correndo.
static func quadro(jeito: String, fase: int, p: float, t: float, ritmo: float) -> Dictionary:
	var alvo := EM_PE.duplicate()
	alvo.merge({"corpo": Vector3(0.05 * ritmo, 0, 0), "pescoco_1": Vector3(0.22 * ritmo, 0, 0), "pescoco_2": Vector3(0.1 * ritmo, 0, 0), "cabeca": Vector3(0.05 - 0.28 * ritmo, 0, 0), "rabo_1": Vector3(0.1 * ritmo, 0, 0)}, true)
	match jeito:
		"sopro": alvo.merge(_sopro(fase, p, t), true)
		"mordida": alvo.merge(_mordida(fase, p, t), true)
		"rabada": alvo.merge(_rabada(fase, p, t), true)
		"soterrado": alvo.merge(_soterrado(p, t), true)
		"ruge": alvo.merge(_ruge(t), true)
		"dorme": alvo.merge(_dorme(t), true)
		"voa": alvo.merge(_voa(t), true)
		"cospe": alvo.merge(_cospe(fase, p, t), true)
		"pouso": alvo.merge(_pouso(fase, p, t), true)
	return alvo

static func _treme(t: float, quanto: float) -> float:
	return sin(t * 47.0) * quanto

# Puxa o ar: o peito enche, o pescoço recolhe em S, e a brasa sobe da barriga à boca. Solta de uma vez, com o corpo inteiro indo atrás; e sobra sem fôlego.
static func _sopro(fase: int, p: float, t: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.6, p)
		var fim := smoothstep(0.72, 1.0, p)
		return {"corpo": Vector3(-0.14 * s - 0.04 * fim, 0, 0), "sobe": Vector3(0, -0.12 * s, -0.16 * s), "pescoco_1": Vector3(-0.55 * s, 0, _treme(t, 0.03 * fim)), "pescoco_2": Vector3(0.62 * s + 0.12 * fim, 0, 0),
			"cabeca": Vector3(0.24 * s + _treme(t, 0.02 * fim), 0, 0), "mandibula": Vector3(0.04 + 0.32 * fim, 0, 0), "asas": Vector3(0.6 * s, 0.5 * s, 0), "rabo_1": Vector3(0.3 * s, 0, 0), "rabo_2": Vector3(0.2 * s, 0, 0),
			"folego": Vector3(0.3 * smoothstep(0.0, 0.85, p), 0, 0), "fogo": Vector3(smoothstep(0.2, 0.98, p), minf(1.0, p * 2.2), 0), "olho": Vector3(0.35 * fim, 0, 0)}
	if fase == Ataque.Fase.BATE:
		var solta := 1.0 - 0.25 * smoothstep(0.5, 1.0, p)
		var varre := smoothstep(0.0, 0.8, p)
		return {"corpo": Vector3(0.13 * solta, 0, 0), "sobe": Vector3(0, -0.16, 0.22 * solta), "pescoco_1": Vector3(0.78 * solta, 0, _treme(t, 0.025)), "pescoco_2": Vector3(0.52 * solta + _treme(t, 0.02), 0, 0), "cabeca": Vector3(lerpf(-0.62, -0.98, varre) * solta, _treme(t + 1.0, 0.02), 0),
			"mandibula": Vector3(0.78, 0, 0), "asas": Vector3(0.42, 0.2, 0), "rabo_1": Vector3(0.34, 0, 0), "rabo_2": Vector3(0.12, 0, 0), "folego": Vector3(0.3 - 0.42 * p, 0, 0), "fogo": Vector3(1.0, 1.35, 0), "olho": Vector3(0.45, 0, 0)}
	var arfa := sin(t * 7.0) * (1.0 - p)
	return {"corpo": Vector3(0.06, 0, 0), "sobe": Vector3(0, -0.1 * (1.0 - p), 0), "pescoco_1": Vector3(0.5 * (1.0 - p) + 0.08 * arfa, 0, 0), "pescoco_2": Vector3(0.34 * (1.0 - p), 0, 0), "cabeca": Vector3(-0.35 * (1.0 - p) - 0.07 * arfa, 0, 0),
		"mandibula": Vector3(0.36 * (1.0 - p) + 0.05, 0, 0), "folego": Vector3(-0.05 + 0.08 * arfa, 0, 0), "fogo": Vector3(1.0 - p, 0.7 * (1.0 - p), 0)}

# Recolhe o pescoço de boca aberta, e a cabeça vai e fecha.
static func _mordida(fase: int, p: float, t: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var fim := smoothstep(0.65, 1.0, p)
		return {"corpo": Vector3(-0.12 * s, 0, 0), "sobe": Vector3(0, -0.12 * s, -0.24 * s), "pescoco_1": Vector3(-0.62 * s, 0, _treme(t, 0.03 * fim)), "pescoco_2": Vector3(0.5 * s, 0, 0), "cabeca": Vector3(0.3 * s, 0, 0), "mandibula": Vector3(0.62 * s, 0, 0),
			"asas": Vector3(0.22 * s, 0.25, 0), "rabo_1": Vector3(0.18 * s, 0, 0), "folego": Vector3(0.08 * s, 0, 0)}
	if fase == Ataque.Fase.BATE:
		return {"corpo": Vector3(0.2, 0, 0), "sobe": Vector3(0, -0.24, 0.42), "pescoco_1": Vector3(1.0, 0, 0), "pescoco_2": Vector3(0.55, 0, 0), "cabeca": Vector3(-0.8, 0, 0), "mandibula": Vector3(0.7 * (1.0 - smoothstep(0.45, 0.75, p)), 0, 0), "asas": Vector3(0.3, 0.45, 0), "rabo_1": Vector3(0.4, 0, 0)}
	var v := 1.0 - smoothstep(0.25, 1.0, p)
	return {"corpo": Vector3(0.13 * v, 0, 0), "sobe": Vector3(0, -0.16 * v, 0.25 * v), "pescoco_1": Vector3(0.8 * v, 0, 0), "pescoco_2": Vector3(0.4 * v, 0, 0), "cabeca": Vector3(-0.55 * v, 0, sin(t * 9.0) * 0.16 * v)}

# Agacha, o rabo recolhe pra um lado como um chicote, e ele dá a volta inteira.
static func _rabada(fase: int, p: float, t: float) -> Dictionary:
	var d := {"asas": Vector3(0.34, 0.3, 0)}
	var curva := 0.0
	var gira := 0.0
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.6, p)
		curva = 1.0 * s + _treme(t, 0.03 * smoothstep(0.6, 1.0, p))
		d.merge({"sobe": Vector3(0, -0.22 * s, 0), "corpo": Vector3(0.05 * s, 0.22 * s, 0.05 * s), "pescoco_1": Vector3(0.15 * s, 0.35 * s, 0), "pescoco_2": Vector3(0, 0.4 * s, 0), "cabeca": Vector3(0, 0.25 * s, 0)}, true)
	elif fase == Ataque.Fase.BATE:
		var u := smoothstep(0.0, 1.0, p)
		curva = lerpf(1.0, -0.75, smoothstep(0.0, 0.45, p))
		gira = -TAU * u
		d.merge({"sobe": Vector3(0, -0.12, 0), "corpo": Vector3(0, -0.15, -0.14), "pescoco_1": Vector3(0.2, -0.4, 0), "pes": Vector3(1.0 if p < 0.98 else 0.0, 0, 0), "voo_f": Vector3(0.82, -1.9, 0.25), "voo_t": Vector3(0.82, -1.82, 0.15), "chapada": Vector3.RIGHT}, true)
	else:
		curva = -0.5 * (1.0 - smoothstep(0.0, 0.6, p))
		d.merge({"sobe": Vector3(0, -0.14 * (1.0 - p), 0)}, true)
	d.merge({"rabo_1": Vector3(0.12, curva * 0.8, 0), "rabo_2": Vector3(0.08, curva * 1.0, 0), "rabo_3": Vector3(0.0, curva * 0.8, 0), "gira": Vector3(0, gira, 0)}, true)
	return d

# O teto caiu em cima: estatelado, de asa aberta no chão, com o peito virado pra quem bate, a cabeça rodando.
static func _soterrado(p: float, t: float) -> Dictionary:
	var fica := 1.0 - smoothstep(0.86, 1.0, p)
	var zonzo := sin(t * 3.0)
	return {"corpo": Vector3(-0.34 * fica, 0, 0.05 * fica), "sobe": Vector3(0, -0.86 * fica, 0), "pescoco_1": Vector3(-0.25 * fica, 0.25 * fica + zonzo * 0.1, 0), "pescoco_2": Vector3(0.75 * fica, 0.3 * fica + zonzo * 0.16, 0.12 * zonzo),
		"cabeca": Vector3(0.15 * fica, zonzo * 0.2, 0.3 * fica + zonzo * 0.2), "mandibula": Vector3(0.3, 0, 0), "asas": Vector3(0.92 * fica, -0.32 * fica + zonzo * 0.02, 0), "olho": Vector3(0.55 * fica, 0, 0), "folego": Vector3(0.06 * sin(t * 5.0), 0, 0),
		"patas_f": Vector3(0.45, 0, 0.62) * fica, "patas_t": Vector3(0.42, 0, 0.42) * fica, "rabo_1": Vector3(0.72 * fica, 0.35 * fica, 0), "rabo_2": Vector3(0.0, 0.5 * fica, 0), "rabo_3": Vector3(0.0, 0.35 + zonzo * 0.12, 0)}

static func _ruge(t: float) -> Dictionary:
	return {"corpo": Vector3(-0.16, 0, 0), "sobe": Vector3(0, -0.06, 0), "pescoco_1": Vector3(-0.2, 0, _treme(t, 0.03)), "pescoco_2": Vector3(0.1, sin(t * 2.4) * 0.3, 0), "cabeca": Vector3(-0.22 + _treme(t, 0.025), 0, 0), "mandibula": Vector3(0.82, 0, 0),
		"asas": Vector3(1.0, 0.55 + sin(t * 8.0) * 0.08, 0), "rabo_1": Vector3(0.25, 0, 0), "rabo_2": Vector3(0.25, 0, 0), "folego": Vector3(0.14, 0, 0), "fogo": Vector3(1.0, 0.5, 0), "olho": Vector3(0.3, 0, 0)}

# Enrolado: a barriga no chão, o pescoço e o rabo dão a volta e se encontram do lado esquerdo.
static func _dorme(t: float) -> Dictionary:
	var ar := sin(t * 0.9)
	return {"corpo": Vector3(0.02, 0.2, 0.05), "sobe": Vector3(0, -1.08, 0), "pescoco_1": Vector3(1.3, 0.55, -0.5), "pescoco_2": Vector3(0.12, 0.6, -1.5), "cabeca": Vector3(-0.12, 0.3, -0.6), "mandibula": Vector3.ZERO,  # deitado, quem vira o pescoço pro lado é o z
		"rabo_1": Vector3(0.3, -1.0, 0), "rabo_2": Vector3(0.1, -1.5, 0), "rabo_3": Vector3(-0.05, -0.9, 0), "folego": Vector3(0.05 * ar, 0, 0), "olho": Vector3(1, 0, 0), "vivo": Vector3(0.15, 0, 0),
		"patas_f": Vector3(-0.1, 0, 0.45), "patas_t": Vector3(0.18, 0, 0.42), "fogo": Vector3(0.35 + 0.1 * ar, 0.3 + 0.12 * ar, 0)}

static func _voa(t: float) -> Dictionary:
	var bate := sin(t * 5.6)
	return {"corpo": Vector3(-0.14, 0, 0), "sobe": Vector3(0, -cos(t * 5.6) * 0.16, 0), "asas": Vector3(1.0, 0.16 + bate * 0.62, 0), "pescoco_1": Vector3(0.42, 0, 0), "pescoco_2": Vector3(0.3, 0, 0), "cabeca": Vector3(-0.45, 0, 0),
		"rabo_1": Vector3(0.12 - bate * 0.08, 0, 0), "rabo_2": Vector3(0.1 - bate * 0.12, 0, 0), "rabo_3": Vector3(0.12 - bate * 0.12, 0, 0), "pes": Vector3(1, 0, 0)}

# De cima, voando: o peito enche, a cabeça recolhe, e desce cuspindo.
static func _cospe(fase: int, p: float, t: float) -> Dictionary:
	var d := _voa(t)
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.55, p)
		d.merge({"corpo": Vector3(-0.3 * s, 0, 0), "pescoco_1": Vector3(0.42 - 0.6 * s, 0, 0), "pescoco_2": Vector3(0.3 + 0.4 * s, 0, 0), "cabeca": Vector3(0.45 * s, 0, _treme(t, 0.03)), "mandibula": Vector3(0.35 * p, 0, 0), "folego": Vector3(0.26 * s, 0, 0), "fogo": Vector3(smoothstep(0.15, 0.95, p), minf(1.0, p * 2.2), 0)}, true)
	elif fase == Ataque.Fase.BATE:
		d.merge({"corpo": Vector3(0.1, 0, 0), "pescoco_1": Vector3(1.0, 0, 0), "pescoco_2": Vector3(0.6, 0, 0), "cabeca": Vector3(-0.3, 0, _treme(t, 0.03)), "mandibula": Vector3(0.75, 0, 0), "folego": Vector3(0.2 - 0.3 * p, 0, 0), "fogo": Vector3(1.0, 1.35, 0)}, true)
	return d

# Mergulha de pata na frente e asa pra cima; depois, agachado do baque, com a asa escorando.
static func _pouso(fase: int, p: float, t: float) -> Dictionary:
	if fase != Ataque.Fase.DESCANSA:
		var d := _voa(t * 1.4)
		d.merge({"corpo": Vector3(0.12 if fase == Ataque.Fase.BATE else -0.34, 0, 0), "asas": Vector3(1.0, 0.8, 0), "voo_f": Vector3(0.62, -1.45, 0.75), "voo_t": Vector3(0.6, -1.3, -0.1)}, true)
		return d
	var s := 1.0 - smoothstep(0.25, 1.0, p)
	return {"sobe": Vector3(0, -0.62 * s, 0), "corpo": Vector3(0.1 * s, 0, 0), "patas_f": Vector3(0.2, 0, 0.12) * s, "patas_t": Vector3(0.2, 0, 0) * s, "asas": Vector3(0.75 * s, -0.12 * s, 0), "pescoco_1": Vector3(0.45 * s, 0, 0), "pescoco_2": Vector3(0.2 * s, 0, 0), "cabeca": Vector3(-0.3 * s, 0, 0), "rabo_1": Vector3(0.5 * s, 0, 0)}
