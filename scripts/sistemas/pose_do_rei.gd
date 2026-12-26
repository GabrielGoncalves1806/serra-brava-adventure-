extends RefCounted
class_name PoseDoRei
# As juntas do Rei da mina. Só desenho: quem manda no tempo é o Ataque. Ângulos em rad; x negativo leva o braço pra frente. O carrinho ("corpo") também balança.
# A picareta nasce de cabeça pra cima com o braço caído: com o braço erguido ou esticado, x perto de PI é que põe a cabeça dela na ponta.

const CALMO := {"corpo": Vector3.ZERO, "rei": Vector3(0.04, 0, 0), "cabeca": Vector3.ZERO,
	"braco_d": Vector3(-0.35, 0, -0.5), "ante_d": Vector3(-1.75, 0, 0.2), "picareta": Vector3(1.75, 0, -0.25),
	"braco_e": Vector3(-0.75, 0, 0.55), "ante_e": Vector3(-0.85, 0, -0.3), "banana": Vector3.ZERO}

var _agora: Dictionary = CALMO.duplicate()
var _partes: Dictionary
var _t := 0.0
var _com_banana := false

func montar(partes: Dictionary) -> void:
	_partes = partes

func passar(ataque: Ataque, jeito: String, bateu: bool, ritmo: float, dt: float) -> void:
	_t += dt
	var alvo := CALMO.duplicate()
	var pressa := 7.0
	_com_banana = false
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p, bateu), true)
		pressa = {Ataque.Fase.AVISA: 11.0, Ataque.Fase.BATE: 30.0}.get(ataque.fase, 12.0)
	elif jeito == "ri":
		var ha := absf(sin(_t * 16.0))
		alvo.merge({"rei": Vector3(-0.2 + ha * 0.1, 0, 0), "cabeca": Vector3(-0.35 + ha * 0.16, 0, sin(_t * 5.0) * 0.1), "braco_d": Vector3(-2.5, 0, -0.5), "ante_d": Vector3(-0.4, 0, 0),
			"picareta": Vector3(2.9, 0, 0), "braco_e": Vector3(-0.2, 0, 1.1), "ante_e": Vector3(-1.7, 0, 0)}, true)
		pressa = 12.0
	else:
		alvo["corpo"] = Vector3(sin(_t * 21.0) * 0.012, 0, sin(_t * 17.0) * 0.016) * ritmo
		alvo["rei"] += Vector3(0.16 * ritmo + sin(_t * 2.1) * 0.03, sin(_t * 1.3) * 0.08, 0)
		alvo["cabeca"] = Vector3(-0.1 * ritmo, sin(_t * 1.3) * 0.16, sin(_t * 0.9) * 0.05)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = _agora[nome].lerp(alvo[nome], u)

func vestir(inclina: float, treme: float) -> void:
	for nome: String in _agora:
		_partes[nome].rotation = _agora[nome]
	_partes["rei"].rotation.x -= sin(inclina * PI) * 0.4
	_partes["cabeca"].rotation.z += sin(treme * 60.0) * treme * 0.6
	_partes["banana"].visible = _com_banana

# A picareta sobe com as duas mãos, para lá em cima, e desce na frente do carrinho.
func _picaretada(fase: int, p: float, _bateu: bool) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var treme := sin(_t * 50.0) * 0.03 * smoothstep(0.65, 1.0, p)
		return {"corpo": Vector3(-0.1 * s + treme, 0, 0), "rei": Vector3(-0.32 * s + treme, 0, 0), "cabeca": Vector3(0.15 * s, 0, 0), "braco_d": Vector3(-2.8 * s, 0, 0.12 * s), "ante_d": Vector3(-0.6, 0, 0),
			"picareta": Vector3(lerpf(1.6, 3.5, s), 0, 0), "braco_e": Vector3(-2.7 * s, 0, -0.2 * s), "ante_e": Vector3(-0.7, 0, 0)}
	var puxa := (sin(_t * 9.0) * 0.5 + 0.5) * smoothstep(0.1, 0.3, p) * (1.0 - smoothstep(0.8, 1.0, p)) if fase == Ataque.Fase.DESCANSA else 0.0
	return {"corpo": Vector3(0.15 - 0.07 * puxa, 0, 0), "rei": Vector3(0.62 - 0.22 * puxa, 0, 0), "cabeca": Vector3(-0.3, sin(_t * 4.0) * 0.2 * puxa, 0), "braco_d": Vector3(-1.45 + 0.2 * puxa, 0, 0.2), "ante_d": Vector3(-0.15, 0, 0),
		"picareta": Vector3(2.75, 0, 0), "braco_e": Vector3(-1.4 + 0.2 * puxa, 0, -0.3), "ante_e": Vector3(-0.3, 0, 0)}

# Recua chacoalhando, e vem com a picareta em riste. Bateu: fica zonzo, com o carrinho empinado.
func _disparada(fase: int, p: float, bateu: bool) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var treme := sin(_t * 38.0) * (0.015 + 0.035 * p)
			return {"corpo": Vector3(-0.08 * p + treme, 0, treme * 0.6), "rei": Vector3(-0.28 * smoothstep(0.0, 0.4, p), 0, 0), "cabeca": Vector3(0.2, 0, 0), "braco_d": Vector3(-2.3, 0, -0.4), "ante_d": Vector3(-0.5, 0, 0),
				"picareta": Vector3(2.4, 0, 0), "braco_e": Vector3(-1.0, 0, 0.3), "ante_e": Vector3(-0.7, 0, 0)}
		Ataque.Fase.BATE:
			return {"corpo": Vector3(0.05 + sin(_t * 47.0) * 0.02, 0, sin(_t * 31.0) * 0.03), "rei": Vector3(0.45, 0, 0), "cabeca": Vector3(-0.4, 0, 0), "braco_d": Vector3(-1.75, 0, 0.1), "ante_d": Vector3(-0.1, 0, 0),
				"picareta": Vector3(3.0, 0, 0), "braco_e": Vector3(-1.3, 0, 0.2), "ante_e": Vector3(-0.4, 0, 0)}
	var zonzo := sin(_t * 6.0) * (1.0 - smoothstep(0.75, 1.0, p))
	if not bateu:
		return {"rei": Vector3(0.2, 0, zonzo * 0.08), "cabeca": Vector3(0.15, 0, zonzo * 0.12), "braco_d": Vector3(-0.3, 0, -0.4), "ante_d": Vector3(-0.8, 0, 0), "picareta": Vector3(1.2, 0, 0)}
	return {"corpo": Vector3(-0.16 * (1.0 - smoothstep(0.7, 1.0, p)), 0, zonzo * 0.05), "rei": Vector3(-0.35, zonzo * 0.25, zonzo * 0.2), "cabeca": Vector3(-0.2, zonzo * 0.5, zonzo * 0.35),
		"braco_d": Vector3(0.3, 0, -1.2), "ante_d": Vector3(-0.6, 0, 0), "picareta": Vector3(1.5, 0, 0), "braco_e": Vector3(0.3, 0, 1.2), "ante_e": Vector3(-0.6, 0, 0)}

func _dinamite(fase: int, p: float, _bateu: bool) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.45, p)
		_com_banana = true
		return {"rei": Vector3(-0.18 * s, 0.45 * s, 0), "cabeca": Vector3(0, -0.3 * s, 0), "braco_e": Vector3(-2.9 * s, 0, 0.35), "ante_e": Vector3(-0.35, 0, 0), "banana": Vector3(0, 0, sin(_t * 30.0) * 0.12)}
	return {"rei": Vector3(0.4, -0.4, 0), "cabeca": Vector3(-0.2, 0.2, sin(_t * 12.0) * 0.08), "braco_e": Vector3(-1.2, 0, 0.1), "ante_e": Vector3(-0.1, 0, 0)}
