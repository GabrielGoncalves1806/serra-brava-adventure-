extends RefCounted
class_name PoseDeMorcego
# O corpo do morcego. Só desenho: quem manda no tempo é o Ataque, e no resto o jeito que o Morcego diz.
# vira = 1 de cabeça pra baixo; fecha = 1 embrulhado nas asas; asa e ponta = rad pra cima; bate = quanto as asas batem; inclina = positivo é de cara pra baixo.

const DE_PE := {"vira": 0.0, "fecha": 0.0, "asa": 0.1, "ponta": -0.1, "bate": 1.0, "inclina": 0.35, "torce": 0.0, "cabeca": -0.3, "olha": 0.0, "sobe": 0.0, "incha": 1.0, "leva": 0.0}

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _passo := 0.0
var _t := randf() * 9.0

func montar(partes: Dictionary) -> void:
	_partes = partes

func passar(ataque: Ataque, jeito: String, raiva: float, ritmo: float, passo: float, pendurado: bool, dt: float) -> void:
	_t += dt
	_passo = passo
	var alvo := DE_PE.duplicate()
	var pressa := 9.0
	alvo["inclina"] = 0.2 + 0.55 * ritmo
	alvo["cabeca"] = -0.15 - 0.5 * ritmo
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p, ataque.tonto > 0), true)
		pressa = {Ataque.Fase.AVISA: 15.0, Ataque.Fase.BATE: 40.0}.get(ataque.fase, 12.0)
	elif pendurado:
		alvo.merge({"vira": 1.0, "fecha": 1.0, "bate": 0.0, "inclina": 0.0, "cabeca": 0.0, "torce": sin(_t * 1.1) * 0.05, "incha": 1.0 + 0.04 * sin(_t * 1.8)}, true)
		if jeito == "alerta":  # abriu o olho: a cabeça sai de dentro das asas
			alvo.merge({"fecha": 0.72, "cabeca": -0.35, "olha": sin(_t * 2.4) * 0.5}, true)
		elif jeito == "ameaca":  # abre as asas ainda pendurado, e balança
			alvo.merge({"fecha": 0.25 * (1.0 - raiva), "asa": 0.35 + 0.35 * raiva, "ponta": 0.1, "cabeca": -0.5, "torce": sin(_t * 7.0) * 0.16, "bate": 0.12 + 0.3 * raiva}, true)
			pressa = 11.0
	elif jeito == "procura":
		alvo["olha"] = sin(_t * 3.4) * 0.8
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = lerpf(_agora[nome], alvo[nome], u)

# altura = a do corpo: pendurado, o pé fica lá em cima.
func vestir(modelo: Node3D, altura: float, apanhou: float, treme: float) -> void:
	var vira: float = _agora["vira"]
	var fecha: float = _agora["fecha"]
	var bate: float = sin(_passo) * _agora["bate"]
	var frente := Basis(Vector3.UP, modelo.rotation.y)
	modelo.basis = frente * Basis(Vector3.BACK, _agora["torce"] + vira * PI + sin(treme * 60.0) * treme * 0.6) * Basis(Vector3.RIGHT, _agora["inclina"] - sin(apanhou * PI) * 0.9)
	# gira em volta da barriga, e não do pé
	modelo.position = Vector3.UP * (lerpf(0.3, altura - 0.29, vira) - bate * 0.05 + _agora["sobe"]) - modelo.basis * Vector3(0, 0.3, 0) + frente.z * _agora["leva"]
	_partes["corpo"].scale = Vector3.ONE * _agora["incha"]
	_partes["cabeca"].rotation = Vector3(_agora["cabeca"], _agora["olha"], 0)
	for lado: String in ["_d", "_e"]:
		var s := 1.0 if lado == "_e" else -1.0
		var sobe: float = lerpf(_agora["asa"] + bate * 0.85, -0.12, fecha)
		_partes["asa" + lado].rotation = Vector3(0, -s * (0.25 - 0.2 * bate) * (1.0 - fecha) - s * 0.8 * fecha, s * sobe)
		_partes["ponta" + lado].rotation = Vector3(0, -s * 1.95 * fecha, s * lerpf(_agora["ponta"] + sin(_passo - 1.1) * _agora["bate"] * 0.55, 0.0, fecha))

# O aviso: para no ar, empina, abre tudo e treme. Mergulha de cabeça com as asas pra trás. Depois, zonzo e baixinho.
func _mergulho(fase: int, p: float, tonto: bool) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.25, p)
			var prende := smoothstep(0.55, 0.75, p)
			return {"inclina": -0.45 * s - 0.2 * prende, "asa": 0.45 * s + 0.35 * prende, "ponta": 0.25 * s, "bate": 0.45 * (1.0 - s) + 0.1, "cabeca": 0.2 * s, "sobe": 0.12 * s + 0.12 * prende, "leva": -0.25 * prende, "incha": 1.0 + 0.12 * s, "torce": sin(_t * 44.0) * 0.05 * s}
		Ataque.Fase.BATE:
			return {"inclina": 1.25, "asa": -0.15, "ponta": -0.7, "bate": 0.0, "cabeca": -1.0, "leva": 0.1}
	if tonto:
		return {"inclina": 0.1, "asa": -0.5, "ponta": -0.4, "bate": 0.12, "cabeca": 0.3, "olha": sin(_t * 8.0) * 0.6, "torce": sin(_t * 5.0) * 0.25}
	return {"inclina": 0.1, "asa": -0.1, "bate": 0.7, "cabeca": 0.15, "olha": sin(_t * 10.0) * 0.45 * (1.0 - p), "torce": sin(_t * 7.0) * 0.3 * (1.0 - p)}
