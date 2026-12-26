extends RefCounted
class_name PoseDeGolem
# As juntas do golem. Só desenho. dobra = 1 encolhido, virando pedra; 0 de pé. Cada junta diz o ângulo (rad) e, em `lugar`, quanto sai de onde nasce (m).
# O braço direito é o de -X; x negativo leva o braço pra frente e pra cima.

const DE_PE := {"quadril": Vector3.ZERO, "corpo": Vector3(0.06, 0, 0), "cabeca": Vector3.ZERO, "braco_d": Vector3(-0.1, 0, -0.08), "ante_d": Vector3(-0.25, 0, 0), "braco_e": Vector3(-0.1, 0, 0.08), "ante_e": Vector3(-0.25, 0, 0),
	"perna_d": Vector3.ZERO, "perna_e": Vector3.ZERO}
# encolhido, onde cada peça fica, contado do pai dela
const PEDRA := {"corpo": Vector3(0, 0.2, 0), "cabeca": Vector3(0, 0.46, 0.0), "braco_d": Vector3(-0.3, 0.4, 0.05), "braco_e": Vector3(0.3, 0.4, 0.05),
	"ante_d": Vector3(0.02, 0.02, 0.27), "ante_e": Vector3(-0.02, 0.02, 0.27), "olhos": Vector3(0, 0.16, 0.36), "fresta": Vector3(0, 0.5, 0.33)}

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _pes: Dictionary = {}
var _dobra := 1.0
var _abre := 0.0     # os olhos
var _racha := 0.0    # a fresta acesa
var _incha := 0.0
var _olha := 0.0
var _treme := 0.0
var _t := randf() * 9.0

func montar(partes: Dictionary) -> void:
	_partes = partes
	for nome: String in partes:
		_pes[nome] = partes[nome].position

# p = quanto já levantou; respira = 0 a 1, no meio do suspiro.
func dormir(sono: int, p: float, respira: float, olha: float, dt: float) -> void:
	var dobra := 1.0
	var abre := 0.0
	var racha := respira * 0.5
	_treme = 0.0
	match sono:
		Golem.Sono.ESPIA:
			abre = 0.42 * (0.0 if fmod(_t, 3.3) < 0.13 else 1.0)  # pisca
		Golem.Sono.LEVANTA:
			dobra = 1.0 - smoothstep(0.35, 0.95, p)
			abre = 0.42 + 0.58 * p
			racha = p
			_treme = sin(_t * 70.0) * 0.03 * (1.0 - smoothstep(0.7, 1.0, p))
		Golem.Sono.DE_PE:
			dobra = 0.0
			abre = 1.0
			racha = 0.85 + 0.15 * sin(_t * 3.0)
	_dobra = lerpf(_dobra, dobra, 1.0 - exp(-(20.0 if sono == Golem.Sono.LEVANTA else 5.0) * dt))
	_abre = lerpf(_abre, abre, 1.0 - exp(-18.0 * dt))
	_racha = lerpf(_racha, racha, 1.0 - exp(-8.0 * dt))
	_incha = respira * 0.03 * _dobra
	_olha = lerpf(_olha, olha, 1.0 - exp(-4.0 * dt))

func passar(ataque: Ataque, jeito: String, raiva: float, ritmo: float, passo: float, dt: float) -> void:
	_t += dt
	var alvo := DE_PE.duplicate()
	var pressa := 7.0
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p, ataque.tonto > 0), true)
		pressa = {Ataque.Fase.AVISA: 10.0, Ataque.Fase.BATE: 36.0}.get(ataque.fase, 9.0)
	elif ritmo > 0.05:
		var a := sin(passo)
		alvo.merge({"quadril": Vector3(a * 0.07, absf(cos(passo)) * 0.07 - 0.03, 0), "corpo": Vector3(0.16, a * 0.16, -a * 0.09), "perna_d": Vector3(a * 0.5, 0, 0), "perna_e": Vector3(-a * 0.5, 0, 0),
			"braco_d": Vector3(-a * 0.45 - 0.1, 0, -0.12), "braco_e": Vector3(a * 0.45 - 0.1, 0, 0.12)}, true)
		pressa = 12.0
	elif jeito == "ameaca":
		alvo.merge({"corpo": Vector3(0.12 + 0.1 * raiva, 0, 0), "braco_d": Vector3(-0.3, 0, -0.4), "braco_e": Vector3(-0.3, 0, 0.4)}, true)
	elif jeito == "procura":
		alvo["cabeca"] = Vector3(0, sin(_t * 1.5) * 0.6, 0)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = (_agora[nome] as Vector3).lerp(alvo[nome], u)

func vestir(modelo: Node3D, apanhou: float, treme: float) -> void:
	var de_pe := 1.0 - _dobra
	var q: Vector3 = _agora["quadril"] * de_pe
	for nome: String in _partes:
		var no: Node3D = _partes[nome]
		no.position = (_pes[nome] as Vector3).lerp(PEDRA.get(nome, _pes[nome]), _dobra)
		no.rotation = _agora.get(nome, Vector3.ZERO) * de_pe
	_partes["corpo"].position += q + Vector3(_treme, 0, 0)
	_partes["corpo"].rotation.x -= sin(apanhou * PI) * 0.25
	_partes["corpo"].rotation.z += sin(treme * 60.0) * treme * 0.15
	_partes["corpo"].scale = Vector3.ONE * (1.0 + _incha)
	for lado: String in ["_d", "_e"]:
		_partes["perna" + lado].position += q
		_partes["perna" + lado].scale = Vector3(1, lerpf(1.0, 0.8, _dobra), 1)
	_partes["cabeca"].rotation.y += _olha * 0.6 * de_pe
	_partes["olhos"].position.x += _olha * 0.12 * _dobra
	_partes["olhos"].scale = Vector3(1, maxf(0.001, _abre), 1)
	_partes["olhos"].visible = _abre > 0.04
	_partes["fresta"].scale = Vector3(maxf(0.001, _racha), lerpf(1.0, 0.8, _dobra), 1)
	_partes["fresta"].visible = _racha > 0.04
	modelo.position = Vector3.ZERO
	modelo.rotation.x = 0.0
	modelo.rotation.z = 0.0

# Junta as duas mãos, ergue lá no alto, inclina pra trás e para; desce tudo; e fica com elas presas no chão.
func _soco(fase: int, p: float, tonto: bool) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.45, p)
			var prende := smoothstep(0.68, 0.8, p)
			var bamba := sin(_t * 42.0) * 0.025 * prende
			return {"corpo": Vector3(-0.32 * s - 0.1 * prende, 0, bamba), "cabeca": Vector3(0.2 * s, 0, 0), "quadril": Vector3(0, 0.05 * s, -0.12 * s),
				"braco_d": Vector3(-2.75 * s, 0, 0.32 * s), "ante_d": Vector3(-0.35 * s, 0, 0), "braco_e": Vector3(-2.75 * s, 0, -0.32 * s), "ante_e": Vector3(-0.35 * s, 0, 0)}
		Ataque.Fase.BATE:
			return {"corpo": Vector3(0.75, 0, 0), "quadril": Vector3(0, -0.12, 0.28), "braco_d": Vector3(-1.15, 0, 0.2), "ante_d": Vector3(-0.1, 0, 0), "braco_e": Vector3(-1.15, 0, -0.2), "ante_e": Vector3(-0.1, 0, 0), "cabeca": Vector3(-0.5, 0, 0)}
	return _preso(p, tonto)

# Preso no chão, puxa e não sai; a cabeça fica baixa, na altura da picareta.
func _preso(p: float, tonto: bool) -> Dictionary:
	var solta := smoothstep(0.72, 1.0, p)
	var puxa := sin(_t * 9.0) * 0.05 * (1.0 - solta)
	return {"corpo": Vector3(lerpf(0.72, 0.06, solta) + puxa, 0, sin(_t * 5.0) * (0.14 if tonto else 0.0)), "quadril": Vector3(0, -0.12 * (1.0 - solta), 0.24 * (1.0 - solta)),
		"braco_d": Vector3(lerpf(-1.15, -0.1, solta) + puxa, 0, 0.2 * (1.0 - solta)), "braco_e": Vector3(lerpf(-1.15, -0.1, solta) + puxa, 0, -0.2 * (1.0 - solta)), "cabeca": Vector3(-0.35 * (1.0 - solta), sin(_t * 6.0) * (0.5 if tonto else 0.12), 0)}

# Arranca uma pedra do chão com uma mão, leva pra trás da cabeça e joga.
func _pedrada(fase: int, p: float, tonto: bool) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			if p < 0.3:  # abaixa e arranca
				return {"corpo": Vector3(0.6, 0.25, 0), "quadril": Vector3(0, -0.14, 0.1), "braco_d": Vector3(-0.9, 0, 0.1), "ante_d": Vector3(-0.2, 0, 0)}
			var prende := smoothstep(0.65, 0.8, p)
			return {"corpo": Vector3(-0.25 - 0.1 * prende, -0.45, 0), "cabeca": Vector3(0.1, 0.4, 0), "braco_d": Vector3(-2.9, 0, 0.1), "ante_d": Vector3(-0.6 - 0.3 * prende, 0, sin(_t * 40.0) * 0.03 * prende), "braco_e": Vector3(-1.1, 0, 0.1), "ante_e": Vector3(-0.1, 0, 0)}
		Ataque.Fase.BATE:
			return {"corpo": Vector3(0.45, 0.4, 0), "quadril": Vector3(0, 0, 0.18), "braco_d": Vector3(-1.2, 0, 0.1), "ante_d": Vector3(-0.1, 0, 0), "braco_e": Vector3(0.4, 0, 0.2)}
	return {"corpo": Vector3(0.3 * (1.0 - p), 0.3 * (1.0 - p), sin(_t * 5.0) * (0.14 if tonto else 0.0)), "braco_d": Vector3(-0.7 * (1.0 - p), 0, 0)}
