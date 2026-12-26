extends RefCounted
class_name PoseDeAranha
# As oito pernas e o corpo da aranha. Só desenho: quem manda no tempo é o Ataque, e no resto o jeito que o Animal diz.
# ergue = as pernas da frente pro alto, em rad; abre = todas pra cima; junta = todas pra baixo e pra perto; rema = balançam soltas no ar.

const DE_PE := {"sobe": 0.0, "recua": 0.0, "inclina": 0.0, "torce": 0.0, "cabeca": 0.0, "olha": 0.0, "bunda": 0.0, "incha": 1.0, "ergue": 0.0, "abre": 0.0, "rema": 0.0}
const LADOS := [52.0, 17.0, -18.0, -50.0]  # graus de cada par, da frente pra trás, como no modelo

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _pra: Array[Vector3] = []   # pra onde cada perna aponta
var _passo := 0.0
var _ritmo := 0.0
var _t := randf() * 9.0

func montar(partes: Dictionary) -> void:
	_partes = partes
	for i in 8:
		var g := deg_to_rad(LADOS[i / 2])
		_pra.append(Vector3(cos(g) * (1.0 if i % 2 == 0 else -1.0), 0, sin(g)))

func passar(ataque: Ataque, jeito: String, raiva: float, ritmo: float, passo: float, no_ar: bool, dt: float) -> void:
	_t += dt
	_passo = passo
	_ritmo = 0.0 if no_ar else ritmo
	var alvo := DE_PE.duplicate()
	var pressa := 9.0
	if ataque.ativo():
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p), true)
		pressa = {Ataque.Fase.AVISA: 14.0, Ataque.Fase.BATE: 40.0}.get(ataque.fase, 12.0)
	elif no_ar:
		alvo.merge({"inclina": -0.9, "rema": 1.0, "abre": 0.2}, true)
	elif jeito != "":
		alvo.merge(call("_" + jeito, raiva), true)
	else:
		alvo["bunda"] = sin(_t * 2.2) * 0.05
		alvo["olha"] = sin(_t * 0.8) * 0.3
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = lerpf(_agora[nome], alvo[nome], u)

func vestir(modelo: Node3D, apanhou: float, treme: float) -> void:
	var frente := Basis(Vector3.UP, modelo.rotation.y).z
	var quica := absf(sin(_passo)) * 0.05 * _ritmo
	modelo.position = frente * -_agora["recua"] + Vector3.UP * (_agora["sobe"] + quica + sin(apanhou * PI) * 0.15)
	modelo.rotation.x = _agora["inclina"] - sin(apanhou * PI) * 0.4
	modelo.rotation.z = _agora["torce"] + sin(treme * 60.0) * treme * 0.4
	_partes["corpo"].scale = Vector3.ONE * _agora["incha"]
	_partes["corpo"].rotation.x = _agora["bunda"]
	_partes["cabeca"].rotation = Vector3(_agora["cabeca"], _agora["olha"], 0)
	for i in 8:
		var par := i / 2
		var fase := _passo + (PI if (i % 2 == 0) == (par % 2 == 0) else 0.0)  # quatro no chão, quatro no ar
		var gira := sin(fase) * 0.4 * _ritmo
		var sobe: float = maxf(0.0, cos(fase)) * 0.45 * _ritmo + _agora["abre"] + _agora["ergue"] * [1.0, 0.35, 0.0, 0.0][par]
		sobe += sin(_t * 7.0 + i * 1.9) * 0.28 * _agora["rema"]
		if par == 0:
			sobe += sin(_t * 17.0 + i * 2.0) * 0.12 * minf(1.0, _agora["ergue"])
		sobe -= (_agora["inclina"] * _pra[i].z) * (1.0 - _agora["rema"]) * 0.9  # o pé continua no chão com o corpo inclinado
		var lado := i % 2 * 2 - 1
		_partes["perna_%d" % (i + 1)].basis = Basis(Vector3.UP, gira * lado) * Basis(_pra[i].cross(Vector3.UP), sobe)

# ---------- com gente ----------

func _alerta(_raiva: float) -> Dictionary:
	return {"sobe": 0.05, "cabeca": -0.25, "abre": -0.08}

# Encarando: levanta as da frente e balança; quanto mais raiva, mais alto.
func _ameaca(raiva: float) -> Dictionary:
	return {"inclina": -0.12 - 0.2 * raiva, "ergue": 0.7 + 0.7 * raiva, "torce": sin(_t * 6.0) * 0.08, "cabeca": 0.1, "incha": 1.0 + 0.08 * raiva}

func _procura(_raiva: float) -> Dictionary:
	return {"cabeca": 0.15, "olha": sin(_t * 3.0) * 0.7, "sobe": -0.04}

# ---------- os golpes ----------

# No fio: desce de cabeça pra pessoa, balança e abre as pernas. Caindo, junta tudo na frente. No chão, esparrama.
func _queda(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var prende := smoothstep(0.7, 0.85, p)
			return {"inclina": 0.35 + 0.25 * prende, "torce": sin(_t * 5.0) * 0.18 * (1.0 - prende), "ergue": 0.5 + 0.7 * prende, "abre": 0.25 + 0.25 * prende, "rema": 1.0 - 0.6 * prende, "cabeca": -0.35, "incha": 1.0 + 0.1 * prende}
		Ataque.Fase.BATE:
			return {"inclina": 0.25, "ergue": 0.6, "abre": 0.5, "cabeca": -0.3}
	var fim := smoothstep(0.6, 1.0, p)
	return {"sobe": -0.2 * (1.0 - fim), "abre": 0.42 * (1.0 - fim), "cabeca": 0.2, "olha": sin(_t * 11.0) * 0.35 * (1.0 - fim), "torce": sin(_t * 9.0) * 0.06 * (1.0 - fim)}

# O bote: senta nas de trás, com as da frente lá em cima; pula; e fica achatada.
func _bote(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.4, p)
			var prende := smoothstep(0.75, 1.0, p)
			return {"inclina": -0.5 * s, "sobe": -0.05 * s, "recua": 0.08 * s + 0.2 * prende, "ergue": 1.35 * s, "cabeca": 0.3 * s, "torce": sin(_t * 40.0) * 0.03 * s, "incha": 1.0 + 0.1 * s}
		Ataque.Fase.BATE:
			return {"inclina": lerpf(-0.2, 0.3, p), "sobe": sin(p * PI) * 0.45, "ergue": 0.8 * (1.0 - p), "abre": 0.3, "cabeca": -0.2}
	return {"sobe": -0.12 * (1.0 - p), "abre": 0.28 * (1.0 - p), "cabeca": 0.15}
