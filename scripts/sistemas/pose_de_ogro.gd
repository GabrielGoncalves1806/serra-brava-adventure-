extends RefCounted
class_name PoseDeOgro
# As juntas do ogro. Só desenho: quem manda no tempo é o Ataque, e no resto o jeito que o Ogro diz.
# Uma pose diz o ângulo (x, y, z em rad) de cada junta que muda; x negativo leva braço e perna pra frente. "quadril" é m, não ângulo.
# O braço direito, o do porrete, é o de -X. No porrete, x = 1.57 é na linha do antebraço.

const DE_PE := {"quadril": Vector3.ZERO, "corpo": Vector3(0.1, 0, 0), "cabeca": Vector3(-0.08, 0, 0),
	"braco_d": Vector3(0.0, 0, -0.16), "ante_d": Vector3(-0.55, 0, 0), "porrete": Vector3(0.75, 0, 0),
	"braco_e": Vector3(0.0, 0, 0.16), "ante_e": Vector3(-0.4, 0, 0),
	"coxa_d": Vector3.ZERO, "canela_d": Vector3.ZERO, "coxa_e": Vector3.ZERO, "canela_e": Vector3.ZERO}
const SENTADO := {"quadril": Vector3(0, -0.6, -0.25), "corpo": Vector3(0.1, 0, 0), "coxa_d": Vector3(-1.62, -0.38, 0), "canela_d": Vector3(0.42, 0, 0),
	"coxa_e": Vector3(-1.62, 0.38, 0), "canela_e": Vector3(0.42, 0, 0), "braco_d": Vector3(-0.25, 0, -0.42), "ante_d": Vector3(-0.35, 0, 0), "porrete": Vector3(0.45, -0.35, 0),
	"braco_e": Vector3(-0.55, 0, 0.2), "ante_e": Vector3(-0.75, 0, -0.3)}

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _pes: Dictionary = {}   # onde cada junta nasce
var _t := 0.0
var _modelo_y := 0.0

func montar(partes: Dictionary) -> void:
	_partes = partes
	for nome: String in partes:
		_pes[nome] = partes[nome].position

func passar(ataque: Ataque, jeito: String, raiva: float, ritmo: float, passo: float, dt: float) -> void:
	_t += dt
	var alvo := DE_PE.duplicate()
	var pressa := 7.0
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p, passo), true)
		pressa = {Ataque.Fase.AVISA: 11.0, Ataque.Fase.BATE: 34.0}.get(ataque.fase, 13.0)
	elif jeito != "":
		alvo.merge(call("_" + jeito, raiva), true)
		pressa = 14.0 if jeito == "urro" else 4.5
	elif ritmo > 0.05:
		alvo.merge(_anda(passo, ritmo), true)
		pressa = 12.0
	else:
		alvo["corpo"] += Vector3(sin(_t * 1.7) * 0.03, 0, 0)  # respira
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = _agora[nome].lerp(alvo[nome], u)

func vestir(modelo: Node3D, inclina: float, treme: float) -> void:
	for nome: String in _partes:
		_partes[nome].rotation = _agora[nome]
	var q: Vector3 = _agora["quadril"]
	for nome: String in ["corpo", "coxa_d", "coxa_e"]:
		_partes[nome].position = _pes[nome] + q
	_partes["corpo"].rotation.x += -sin(inclina * PI) * 0.5
	_partes["cabeca"].rotation.z += sin(treme * 60.0) * treme * 0.5
	modelo.position = Vector3.ZERO
	modelo.rotation.x = 0.0
	modelo.rotation.z = 0.0

# Gingado: o peso vai de uma perna pra outra. Calmo, o porrete vai no ombro.
func _anda(passo: float, ritmo: float) -> Dictionary:
	var a := sin(passo)
	var largo := 0.3 + 0.35 * ritmo
	var calmo := ritmo < 0.5
	return {"quadril": Vector3(a * 0.09, absf(cos(passo)) * 0.09 - 0.05, 0), "corpo": Vector3(0.12 + 0.16 * ritmo, a * 0.14, -a * 0.07), "cabeca": Vector3(-0.1 - 0.1 * ritmo, -a * 0.12, 0),
		"coxa_d": Vector3(a * largo, 0, 0), "canela_d": Vector3(maxf(0.0, cos(passo)) * 0.7, 0, 0),
		"coxa_e": Vector3(-a * largo, 0, 0), "canela_e": Vector3(maxf(0.0, -cos(passo)) * 0.7, 0, 0),
		"braco_e": Vector3(a * largo * 1.1, 0, 0.18), "ante_e": Vector3(-0.5, 0, 0),
		"braco_d": Vector3(-0.35 if calmo else -a * 0.35, 0, -0.2), "ante_d": Vector3(-2.0 if calmo else -0.7, 0, 0), "porrete": Vector3(0.1 if calmo else 0.8, 0, 0)}

func _alerta(_raiva: float) -> Dictionary:
	return {"corpo": Vector3(-0.02, 0, 0), "cabeca": Vector3(-0.2, sin(_t * 1.6) * 0.35, 0.12)}

# Encarando: em pé, inteiro, bate o porrete no chão do lado. Quanto mais raiva, mais depressa.
func _ameaca(raiva: float) -> Dictionary:
	var bate := pow(0.5 + 0.5 * sin(_t * (5.5 + 5.0 * raiva)), 2.0)
	return {"quadril": Vector3(0, 0.03 - 0.06 * raiva, 0), "corpo": Vector3(0.05 + 0.2 * raiva, 0, 0.05), "cabeca": Vector3(-0.05 - 0.2 * raiva, 0, sin(_t * 30.0) * 0.03 * raiva),
		"braco_d": Vector3(-0.35 - 0.75 * bate, 0, -0.45), "ante_d": Vector3(-0.5, 0, 0), "porrete": Vector3(1.55 - 0.35 * bate, 0, 0),
		"braco_e": Vector3(0.25, 0, 0.55), "ante_e": Vector3(-1.1, 0, 0)}

# A mão em cima dos olhos, olhando pra um lado e pro outro.
func _procura(_raiva: float) -> Dictionary:
	return {"corpo": Vector3(0.2, sin(_t * 1.5) * 0.4, 0), "cabeca": Vector3(-0.05, sin(_t * 1.5) * 0.4, 0),
		"braco_e": Vector3(-1.75, -0.35, 0.1), "ante_e": Vector3(-1.75, 0, 0)}

func _senta(_raiva: float) -> Dictionary:
	var r := SENTADO.duplicate()
	r["corpo"] = Vector3(0.16 + sin(_t * 1.5) * 0.03, 0, 0)
	r["cabeca"] = Vector3(0.1, sin(_t * 0.5) * 0.3, 0)
	return r

# Cochila sentado: a cabeça cai, ele ronca com a barriga.
func _dorme(_raiva: float) -> Dictionary:
	var r := SENTADO.duplicate()
	var sopro := sin(_t * 1.2)
	r["corpo"] = Vector3(0.34 + sopro * 0.06, 0, 0.1)
	r["cabeca"] = Vector3(0.45 + sopro * 0.05, 0, 0.16)
	r["quadril"] = SENTADO["quadril"] + Vector3(0, sopro * 0.02, 0)
	return r

func _coca(_raiva: float) -> Dictionary:
	return {"corpo": Vector3(-0.06, 0, 0), "cabeca": Vector3(-0.15, -0.3, 0.12),
		"braco_e": Vector3(-0.35, 0, 0.3 + sin(_t * 11.0) * 0.05), "ante_e": Vector3(-1.25 + sin(_t * 11.0) * 0.16, -1.1, 0),
		"braco_d": Vector3(0.1, 0, -0.25), "ante_d": Vector3(-0.2, 0, 0), "porrete": Vector3(1.2, 0, 0)}

func _urro(_raiva: float) -> Dictionary:
	var v := sin(_t * 42.0) * 0.03
	return {"quadril": Vector3(0, -0.1, 0), "corpo": Vector3(-0.32 + v, 0, 0), "cabeca": Vector3(-0.55 - v, 0, sin(_t * 23.0) * 0.08),
		"braco_d": Vector3(-0.5, 0, -1.45), "ante_d": Vector3(-0.75, 0, 0), "porrete": Vector3(0.3, 0, 0), "braco_e": Vector3(-0.5, 0, 1.45), "ante_e": Vector3(-1.0, 0, 0),
		"coxa_d": Vector3(-0.2, 0, -0.18), "coxa_e": Vector3(-0.2, 0, 0.18), "canela_d": Vector3(0.3, 0, 0), "canela_e": Vector3(0.3, 0, 0)}

func _porretada(fase: int, p: float, _passo: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:  # sobe com as duas mãos até ficar enorme, e segura lá em cima
			var s := smoothstep(0.0, 0.5, p)
			var treme := sin(_t * 50.0) * 0.03 * smoothstep(0.7, 1.0, p)
			return {"quadril": Vector3(0, 0.05 * s, -0.14 * s), "corpo": Vector3(0.1 - 0.42 * s + treme, 0, 0), "cabeca": Vector3(0.1 * s, 0, 0),
				"braco_d": Vector3(-2.75 * s, 0, 0.2 * s), "ante_d": Vector3(-0.55 - 0.15 * s, 0, 0), "porrete": Vector3(0.75 + 0.35 * s + treme, 0, 0),
				"braco_e": Vector3(-2.65 * s, 0, -0.35 * s), "ante_e": Vector3(-0.75 * s, 0, 0), "coxa_d": Vector3(0.16 * s, 0, 0), "coxa_e": Vector3(-0.28 * s, 0, 0), "canela_e": Vector3(0.3 * s, 0, 0)}
	var solta := smoothstep(0.78, 1.0, p) if fase == Ataque.Fase.DESCANSA else 0.0
	var puxa := (sin(_t * 9.0) * 0.5 + 0.5) * smoothstep(0.15, 0.35, p) * (1.0 - solta) if fase == Ataque.Fase.DESCANSA else 0.0
	return {"quadril": Vector3(0, -0.32 + 0.1 * puxa, 0.12 - 0.3 * puxa), "corpo": Vector3(0.82 - 0.3 * puxa, sin(_t * 9.0) * 0.08 * puxa, 0), "cabeca": Vector3(-0.35, sin(_t * 4.5) * 0.25 * puxa, 0),
		"braco_d": Vector3(-1.95 + 0.25 * puxa, 0, 0.26), "ante_d": Vector3(-0.1, 0, 0), "porrete": Vector3(1.6 - 0.1 * puxa, 0, 0),
		"braco_e": Vector3(-1.85 + 0.25 * puxa, 0, -0.42), "ante_e": Vector3(-0.35, 0, 0),
		"coxa_d": Vector3(0.45, 0, 0), "canela_d": Vector3(0.35, 0, 0), "coxa_e": Vector3(-0.75, 0, 0), "canela_e": Vector3(0.95, 0, 0)}

func _varrida(fase: int, p: float, _passo: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:  # torce o corpo todo pra trás, o porrete aberto do lado
		var s := smoothstep(0.0, 0.5, p)
		var treme := sin(_t * 50.0) * 0.03 * smoothstep(0.7, 1.0, p)
		return {"quadril": Vector3(-0.08 * s, -0.2 * s, 0), "corpo": Vector3(0.2, -1.05 * s + treme, 0), "cabeca": Vector3(-0.1, 0.85 * s, 0),
			"braco_d": Vector3(0, -0.35 * s, -1.5 * s), "ante_d": Vector3(-0.2, 0, 0), "porrete": Vector3(1.45, 0, 0),
			"braco_e": Vector3(-0.7 * s, 0, 0.3), "ante_e": Vector3(-1.4 * s, 0, 0), "coxa_d": Vector3(0.1, 0, -0.25 * s), "coxa_e": Vector3(-0.25 * s, 0, 0.2 * s), "canela_d": Vector3(0.3 * s, 0, 0), "canela_e": Vector3(0.4 * s, 0, 0)}
	var v := p if fase == Ataque.Fase.BATE else 1.0
	var tonto := sin(_t * 7.0) * 0.14 * (1.0 - p) if fase == Ataque.Fase.DESCANSA else 0.0
	return {"quadril": Vector3(tonto * 0.5, -0.22, 0), "corpo": Vector3(0.28, lerpf(-1.0, 1.25, v), tonto), "cabeca": Vector3(-0.1, lerpf(0.7, -0.5, v), tonto),
		"braco_d": Vector3(0, lerpf(-0.3, 1.0, v), -1.35), "ante_d": Vector3(-0.1, 0, 0), "porrete": Vector3(1.57, 0, 0),
		"braco_e": Vector3(0.5, 0, 0.7), "ante_e": Vector3(-0.7, 0, 0), "coxa_d": Vector3(0.1, 0, -0.25), "coxa_e": Vector3(-0.3, 0, 0.2), "canela_d": Vector3(0.3, 0, 0), "canela_e": Vector3(0.4, 0, 0)}

func _investida(fase: int, p: float, passo: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:  # abaixa o ombro e raspa o pé, que nem touro
			var raspa := maxf(0.0, sin(_t * 12.0)) * (1.0 - smoothstep(0.75, 0.9, p))
			return {"quadril": Vector3(0, -0.34, -0.2), "corpo": Vector3(0.75, -0.5, 0), "cabeca": Vector3(-0.6, 0.45, 0),
				"braco_e": Vector3(-0.9, 0, 0.5), "ante_e": Vector3(-1.6, 0, 0), "braco_d": Vector3(0.7, 0, -0.5), "ante_d": Vector3(-0.2, 0, 0), "porrete": Vector3(1.8, 0, 0),
				"coxa_d": Vector3(0.5 - 0.7 * raspa, 0, 0), "canela_d": Vector3(0.5, 0, 0), "coxa_e": Vector3(-0.7, 0, 0), "canela_e": Vector3(0.9, 0, 0)}
		Ataque.Fase.BATE:
			var a := sin(passo * 2.2)
			return {"quadril": Vector3(0, -0.2 + absf(a) * 0.12, 0), "corpo": Vector3(0.7, -0.55, 0), "cabeca": Vector3(-0.55, 0.45, 0),
				"braco_e": Vector3(-1.0, 0, 0.4), "ante_e": Vector3(-1.7, 0, 0), "braco_d": Vector3(0.9, 0, -0.5), "ante_d": Vector3(-0.2, 0, 0), "porrete": Vector3(1.8, 0, 0),
				"coxa_d": Vector3(a, 0, 0), "canela_d": Vector3(0.7, 0, 0), "coxa_e": Vector3(-a, 0, 0), "canela_e": Vector3(0.7, 0, 0)}
	var ofega := sin(_t * 9.0) * 0.06
	return {"quadril": Vector3(0, -0.12 + ofega * 0.3, 0), "corpo": Vector3(0.45 + ofega, 0, 0), "cabeca": Vector3(-0.05 + ofega, 0, 0), "braco_d": Vector3(-0.3, 0, -0.2), "ante_d": Vector3(-0.3, 0, 0), "porrete": Vector3(1.3, 0, 0),
		"braco_e": Vector3(-0.35, 0, 0.1), "ante_e": Vector3(-0.3, 0, 0), "coxa_e": Vector3(-0.3, 0, 0), "canela_e": Vector3(0.4, 0, 0)}

# De 0 a 1: cambaleia, cai de joelhos, e depois de cara (quem deita o modelo é a QuedaDoOgro).
func morrer(p: float, dt: float) -> void:
	var joelho := smoothstep(0.28, 0.5, p)
	var alvo := DE_PE.duplicate()
	alvo.merge({"quadril": Vector3(0, -0.5 * joelho, 0), "corpo": Vector3(lerpf(-0.4, 0.25, joelho), sin(p * 20.0) * 0.12 * (1.0 - joelho), 0), "cabeca": Vector3(lerpf(-0.6, 0.35, joelho), 0, 0.15),
		"braco_d": Vector3(0.2, 0, -0.5), "braco_e": Vector3(0.2, 0, 0.5), "ante_e": Vector3(-0.3, 0, 0), "porrete": Vector3(1.5, 0, 0),
		"coxa_d": Vector3(-0.15 * joelho, 0, 0), "coxa_e": Vector3(-0.15 * joelho, 0, 0), "canela_d": Vector3(1.55 * joelho, 0, 0), "canela_e": Vector3(1.55 * joelho, 0, 0)}, true)
	for nome: String in alvo:
		_agora[nome] = _agora[nome].lerp(alvo[nome], 1.0 - exp(-9.0 * dt))
