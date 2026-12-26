extends RefCounted
class_name PoseDeGoblin
# As juntas do goblin. Só desenho: quem manda no tempo é o Ataque, e no resto o jeito que o Goblin diz.
# Uma pose diz o ângulo (x, y, z em rad) de cada junta que muda; x negativo leva braço e perna pra frente. "quadril" é m, não ângulo.
# O braço direito, o da arma, é o de -X. "arma" x = 1.5 aponta pra frente com o braço caído, e 3 segue o braço.
# "orelha" vale pras duas, espelhada: x cai pra frente, y dobra pra trás, z sobe.

const DE_PE := {"quadril": Vector3.ZERO, "corpo": Vector3(0.16, 0, 0), "cabeca": Vector3(-0.12, 0, 0), "orelha": Vector3.ZERO,
	"braco_d": Vector3(-0.25, 0, -0.18), "braco_e": Vector3(-0.15, 0, 0.2), "arma": Vector3(1.2, 0, 0), "perna_d": Vector3.ZERO, "perna_e": Vector3.ZERO}
const SOBRE_O_CORPO := ["corpo", "perna_d", "perna_e"]

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _pes: Dictionary = {}   # onde o corpo e as pernas nascem
var _t := randf() * 9.0     # cada um no seu compasso

func montar(partes: Dictionary) -> void:
	_partes = partes
	for nome: String in SOBRE_O_CORPO:
		_pes[nome] = partes[nome].position

func passar(ataque: Ataque, jeito: String, raiva: float, ritmo: float, passo: float, dt: float) -> void:
	_t += dt
	var alvo := DE_PE.duplicate()
	var pressa := 9.0
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p), true)
		pressa = {Ataque.Fase.AVISA: 15.0, Ataque.Fase.BATE: 45.0}.get(ataque.fase, 14.0)
	else:
		if ritmo > 0.05:
			alvo.merge(_anda(passo, ritmo), true)
			pressa = 16.0
		if jeito != "":
			alvo.merge(call("_" + jeito, raiva), true)
			pressa = 16.0
		elif ritmo <= 0.05:
			alvo["corpo"] += Vector3(sin(_t * 2.6) * 0.04, 0, 0)  # respira, e olha em volta
			alvo["cabeca"] += Vector3(0, sin(_t * 0.9) * 0.35, 0)
			alvo["orelha"] = Vector3(0, 0, maxf(0.0, sin(_t * 1.7) - 0.8) * 1.6)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = _agora[nome].lerp(alvo[nome], u)

func vestir(modelo: Node3D, inclina: float, treme: float) -> void:
	for nome: String in ["corpo", "cabeca", "braco_d", "braco_e", "perna_d", "perna_e"]:
		_partes[nome].rotation = _agora[nome]
	_partes["faca"].rotation = _agora["arma"]
	_partes["porrete"].rotation = _agora["arma"]
	var o: Vector3 = _agora["orelha"]
	_partes["orelha_e"].rotation = Vector3(o.x, o.y, o.z)
	_partes["orelha_d"].rotation = Vector3(o.x, -o.y, -o.z)
	for nome: String in SOBRE_O_CORPO:
		_partes[nome].position = _pes[nome] + _agora["quadril"]
	_partes["corpo"].rotation.x -= sin(inclina * PI) * 0.7
	_partes["cabeca"].rotation.z += sin(treme * 60.0) * treme
	modelo.position = Vector3(0, sin(inclina * PI) * 0.15, 0)
	modelo.rotation.x = 0.0
	modelo.rotation.z = 0.0

# Passinho miúdo e ligeiro; correndo, vai todo inclinado, com a arma no alto.
func _anda(passo: float, ritmo: float) -> Dictionary:
	var a := sin(passo)
	var corre := smoothstep(0.55, 0.9, ritmo)
	return {"quadril": Vector3(0, absf(cos(passo)) * (0.02 + 0.05 * corre), 0), "corpo": Vector3(0.2 + 0.25 * corre, a * 0.18, -a * 0.08), "cabeca": Vector3(-0.15 - 0.22 * corre, -a * 0.15, a * 0.06),
		"orelha": Vector3(0, 0.35 * corre, 0.12 * cos(passo * 2.0) - 0.1 * corre),
		"perna_d": Vector3(a * (0.5 + 0.5 * corre), 0, 0), "perna_e": Vector3(-a * (0.5 + 0.5 * corre), 0, 0),
		"braco_e": Vector3(a * 0.6 - 0.4 * corre, 0, 0.25 + 0.35 * corre), "braco_d": Vector3(lerpf(-a * 0.4, -2.3 + a * 0.2, corre), 0, -0.25), "arma": Vector3(1.2 + 0.5 * corre, 0, 0)}

# ---------- em casa ----------

func _senta(_raiva: float) -> Dictionary:
	return {"quadril": Vector3(0, -0.27, 0), "corpo": Vector3(0.22 + sin(_t * 1.8) * 0.03, 0, 0), "cabeca": Vector3(0.05, sin(_t * 0.7) * 0.4, 0), "perna_d": Vector3(-1.45, -0.35, 0), "perna_e": Vector3(-1.45, 0.35, 0),
		"braco_d": Vector3(-0.6, 0, -0.2), "braco_e": Vector3(-0.6, 0, 0.2), "arma": Vector3(1.0, 0, 0)}

# A mão na boca, puxando com os dentes.
func _roi(_raiva: float) -> Dictionary:
	var puxa := maxf(0.0, sin(_t * 7.0))
	var r := _senta(0.0)
	r.merge({"cabeca": Vector3(0.2 - 0.35 * puxa, 0.1, 0.12), "braco_d": Vector3(-1.75, 0.75, 0), "braco_e": Vector3(-1.6, -0.7, 0), "arma": Vector3(1.5, 0, -0.9), "orelha": Vector3(0, 0, 0.25 * puxa)}, true)
	return r

# O pé, não: a orelha.
func _coca(_raiva: float) -> Dictionary:
	var r := sin(_t * 24.0) * 0.16
	return {"corpo": Vector3(0.2, 0, -0.14), "cabeca": Vector3(-0.05, 0, 0.34 + r * 0.3), "braco_e": Vector3(-0.5, 0, 2.55 + r), "orelha": Vector3(0, r * 1.5, -0.15), "perna_e": Vector3(0, 0, 0.14)}

func _ri(_raiva: float) -> Dictionary:
	var h := absf(sin(_t * 13.0))
	return {"quadril": Vector3(0, 0.02 * h, 0), "corpo": Vector3(-0.28 + 0.16 * h, 0, 0), "cabeca": Vector3(-0.42 + 0.26 * h, 0, sin(_t * 6.0) * 0.1), "orelha": Vector3(0, 0, 0.35 - 0.3 * h),
		"braco_e": Vector3(-0.95, -0.75, 0.1), "braco_d": Vector3(-1.45, 0, -0.35), "arma": Vector3(1.6, 0, 0)}

# ---------- com gente ----------

# Ouviu: estica o pescoço e levanta as orelhas.
func _alerta(_raiva: float) -> Dictionary:
	return {"quadril": Vector3(0, 0.03, 0), "corpo": Vector3(0.02, 0, 0), "cabeca": Vector3(-0.2, 0, 0.22), "orelha": Vector3(-0.2, 0, 0.6), "braco_e": Vector3(-0.3, 0, 0.35)}

# Encarando: ri e aponta; quanto mais atiçado, mais pula e sacode a arma.
func _ameaca(raiva: float) -> Dictionary:
	var pulo := absf(sin(_t * (6.0 + 4.0 * raiva)))
	var r := _ri(raiva)
	r.merge({"quadril": Vector3(0, 0.03 + (0.05 + 0.16 * raiva) * pulo, 0), "corpo": Vector3(0.1 - 0.2 * raiva, 0, sin(_t * 5.0) * 0.12), "braco_d": Vector3(-1.5 - 1.3 * raiva * pulo, 0, -0.3), "arma": Vector3(2.7, 0, 0),
		"braco_e": Vector3(-0.4 - 1.6 * raiva, 0, 0.5), "perna_d": Vector3(0, 0, -0.2), "perna_e": Vector3(0, 0, 0.2)}, true)
	return r

func _procura(_raiva: float) -> Dictionary:
	return {"corpo": Vector3(0.45, sin(_t * 2.4) * 0.5, 0), "cabeca": Vector3(-0.4, sin(_t * 2.4) * 0.5, 0), "orelha": Vector3(-0.2, 0, 0.45), "braco_e": Vector3(-2.2, -0.45, 0)}

# De costas pra pessoa, dobrado, sacudindo o traseiro e dando tapa nele.
func _rebola(_raiva: float) -> Dictionary:
	var v := sin(_t * 15.0)
	return {"quadril": Vector3(v * 0.05, -0.02, 0), "corpo": Vector3(1.05, v * 0.22, v * 0.2), "cabeca": Vector3(0.35, v * 0.2, 0), "orelha": Vector3(0, 0, 0.3 * v), "perna_d": Vector3(0.06, 0, -0.24), "perna_e": Vector3(0.06, 0, 0.24),
		"braco_e": Vector3(0.75 + 0.35 * maxf(0.0, v), 0, 0.2), "braco_d": Vector3(-0.7, 0, -0.5)}

func _pula(_raiva: float) -> Dictionary:
	var h := absf(sin(_t * 9.0))
	var lado := sin(_t * 9.0)
	return {"quadril": Vector3(0, 0.24 * h, 0), "corpo": Vector3(-0.05, 0, lado * 0.12), "cabeca": Vector3(-0.2, 0, -lado * 0.2), "orelha": Vector3(0, 0, 0.55 - 0.9 * h), "perna_d": Vector3(-0.5 * h, 0, -0.35 * h), "perna_e": Vector3(-0.5 * h, 0, 0.35 * h),
		"braco_d": Vector3(-2.7 + 0.4 * lado, 0, -0.4), "braco_e": Vector3(-2.7 - 0.4 * lado, 0, 0.4), "arma": Vector3(2.9, 0, 0)}

# ---------- com medo ----------

func _susto(_raiva: float) -> Dictionary:
	return {"quadril": Vector3(0, 0.16, 0), "corpo": Vector3(-0.35, 0, 0), "cabeca": Vector3(-0.25, 0, 0), "orelha": Vector3(0, 0, 0.95), "braco_d": Vector3(-1.2, 0, -1.3), "braco_e": Vector3(-1.2, 0, 1.3), "perna_d": Vector3(-0.35, 0, -0.35), "perna_e": Vector3(-0.35, 0, 0.35)}

# Correndo com os braços pro alto, de orelha murcha. As pernas vêm do andar.
func _apavora(_raiva: float) -> Dictionary:
	var v := sin(_t * 21.0)
	return {"corpo": Vector3(0.12, v * 0.12, 0), "cabeca": Vector3(-0.35, 0, v * 0.12), "orelha": Vector3(0, 0.75, -0.55), "braco_d": Vector3(-2.75 + 0.3 * v, 0, -0.35), "braco_e": Vector3(-2.75 - 0.3 * v, 0, 0.35), "arma": Vector3(2.2, 0, 0)}

func _foge_rindo(_raiva: float) -> Dictionary:
	var h := absf(sin(_t * 13.0))
	return {"corpo": Vector3(0.1, 0, 0), "cabeca": Vector3(-0.45 + 0.2 * h, 0, 0), "orelha": Vector3(0, 0, 0.4 - 0.5 * h), "braco_d": Vector3(-2.6, 0, -0.3), "arma": Vector3(2.8, 0, 0)}

# Agachado, tremendo, as mãos na cabeça.
func _encolhe(_raiva: float) -> Dictionary:
	var v := sin(_t * 38.0) * 0.035
	return {"quadril": Vector3(v * 0.4, -0.17, 0), "corpo": Vector3(0.75 + v, 0, v), "cabeca": Vector3(0.3, 0, v * 2.0), "orelha": Vector3(0.3, 0.5, -1.0), "braco_d": Vector3(-2.75, 0.3, 0.12 + v), "braco_e": Vector3(-2.75, -0.3, -0.12 + v), "arma": Vector3(0.6, 0, 0.9),
		"perna_d": Vector3(-0.5, 0, -0.2), "perna_e": Vector3(-0.5, 0, 0.2)}

# Torto pro lado, só com a cabeça de fora; as orelhas vão e vêm.
func _espia(_raiva: float) -> Dictionary:
	var s := sin(_t * 1.3)
	return {"quadril": Vector3(0, -0.05, 0), "corpo": Vector3(0.35, 0, 0.3 + 0.06 * s), "cabeca": Vector3(-0.3, 0, 0.3), "orelha": Vector3(0, 0.1, 0.15 + 0.35 * s), "braco_d": Vector3(-0.9, 0.5, 0), "braco_e": Vector3(-1.0, -0.5, 0)}

# ---------- os golpes ----------

# A faca: agacha, puxa pra trás e pula com ela na frente. Errou, fica de braço esticado olhando pra mão.
func _facada(fase: int, p: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.45, p)
		var v := sin(_t * 48.0) * 0.05 * smoothstep(0.6, 1.0, p)
		return {"quadril": Vector3(0, -0.11 * s, -0.09 * s), "corpo": Vector3(0.3 * s + v, 0.75 * s, 0), "cabeca": Vector3(-0.35 * s, -0.6 * s, 0), "orelha": Vector3(0, 0.55 * s, 0.25 * s), "braco_d": Vector3(-2.5 * s, 0, -0.75 * s), "arma": Vector3(2.5, 0, 0),
			"braco_e": Vector3(-1.35 * s, 0, 0.3), "perna_d": Vector3(0.45 * s, 0, -0.1), "perna_e": Vector3(-0.5 * s, 0, 0.1)}
	var fim := smoothstep(0.35, 1.0, p) if fase == Ataque.Fase.DESCANSA else 0.0
	return {"quadril": Vector3(0, 0.12 * sin(p * PI) if fase == Ataque.Fase.BATE else -0.06, 0.05), "corpo": Vector3(0.65 - 0.4 * fim, -0.55 + 0.4 * fim, 0), "cabeca": Vector3(-0.5 + 0.3 * fim, 0.45, 0.2 * fim), "orelha": Vector3(0, 0.6 - 0.5 * fim, 0),
		"braco_d": Vector3(-2.15 + 1.2 * fim, 0, 0), "arma": Vector3(3.05 - 1.2 * fim, 0, 0), "braco_e": Vector3(0.7, 0, 0.5), "perna_d": Vector3(0.7 - 0.6 * fim, 0, 0), "perna_e": Vector3(-0.8 + 0.7 * fim, 0, 0)}

# O porrete: sobe com as duas mãos na ponta do pé e desce pesado demais pra ele, que tropeça junto.
func _paulada(fase: int, p: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var v := sin(_t * 44.0) * 0.05 * smoothstep(0.6, 1.0, p)
		return {"quadril": Vector3(0, 0.05 * s, -0.05 * s), "corpo": Vector3(-0.45 * s + v, 0, 0), "cabeca": Vector3(0.1 * s, 0, 0), "orelha": Vector3(0, 0, 0.5 * s), "braco_d": Vector3(-2.95 * s, 0, 0.22 * s), "braco_e": Vector3(-2.95 * s, 0, -0.32 * s), "arma": Vector3(2.35 + v, 0, 0),
			"perna_d": Vector3(0.1, 0, -0.22 * s), "perna_e": Vector3(-0.1, 0, 0.22 * s)}
	var fim := smoothstep(0.45, 1.0, p) if fase == Ataque.Fase.DESCANSA else 0.0
	var puxa := sin(_t * 12.0) * 0.12 * (1.0 - fim) if fase == Ataque.Fase.DESCANSA else 0.0
	return {"quadril": Vector3(0, -0.08, 0.06), "corpo": Vector3(0.95 - 0.7 * fim + puxa, 0, 0), "cabeca": Vector3(-0.5, puxa, 0), "orelha": Vector3(0, 0.3, -0.3), "braco_d": Vector3(-1.85 + 0.9 * fim, 0, 0.2), "braco_e": Vector3(-1.85 + 0.9 * fim, 0, -0.3), "arma": Vector3(3.0 - fim, 0, 0),
		"perna_d": Vector3(0.35, 0, -0.1), "perna_e": Vector3(-0.45, 0, 0.1)}
