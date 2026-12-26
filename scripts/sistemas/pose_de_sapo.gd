extends RefCounted
class_name PoseDeSapo
# O corpo do sapo gigante. Só desenho: quem manda no tempo é o Ataque, e no resto o jeito que o Sapo diz.
# boca = rad que o queixo desce; papo = tamanho; estica = as pernas de trás, 0 dobradas e 1 esticadas; frente = as da frente, rad.

const DE_PE := {"sobe": 0.0, "recua": 0.0, "inclina": 0.0, "torce": 0.0, "cabeca": 0.0, "olha": 0.0, "boca": 0.0, "papo": 1.0, "incha": 1.0, "estica": 0.0, "frente": 0.0}
const AFUNDA := 0.42   # m: boiando, só o olho fica de fora

var _agora: Dictionary = DE_PE.duplicate()
var _partes: Dictionary
var _ar := 0.0
var _t := randf() * 9.0

func montar(partes: Dictionary) -> void:
	_partes = partes

func passar(ataque: Ataque, jeito: String, raiva: float, ar: float, na_agua: bool, coaxa: float, dt: float) -> void:
	_t += dt
	_ar = ar
	var alvo := DE_PE.duplicate()
	var pressa := 8.0
	alvo["papo"] = 1.0 + 0.06 * sin(_t * 3.0) + 0.9 * coaxa
	if na_agua:
		alvo["sobe"] = sin(_t * 1.7) * 0.03 - 0.12
	if ataque.ativo():
		alvo["sobe"] = 0.14 if na_agua else 0.0  # sai da água pra bater: é a pose que avisa
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p), true)
		pressa = {Ataque.Fase.AVISA: 12.0, Ataque.Fase.BATE: 40.0}.get(ataque.fase, 12.0)
	elif jeito == "boia":
		alvo["sobe"] = -AFUNDA + sin(_t * 1.4) * 0.03 if na_agua else -0.06
		alvo["olha"] = sin(_t * 0.6) * 0.3
	elif jeito != "":
		alvo.merge(call("_" + jeito, raiva), true)
	var u := 1.0 - exp(-pressa * dt)
	for nome: String in alvo:
		_agora[nome] = lerpf(_agora[nome], alvo[nome], u)

func vestir(modelo: Node3D, apanhou: float, treme: float) -> void:
	var frente := Basis(Vector3.UP, modelo.rotation.y).z
	modelo.position = frente * -_agora["recua"] + Vector3.UP * (_agora["sobe"] + _ar * 0.55 + sin(apanhou * PI) * 0.12)
	modelo.rotation.x = _agora["inclina"] - _ar * 0.3 - sin(apanhou * PI) * 0.3
	modelo.rotation.z = _agora["torce"] + sin(treme * 60.0) * treme * 0.4
	_partes["corpo"].scale = Vector3.ONE * _agora["incha"]
	_partes["papo"].scale = Vector3.ONE * _agora["papo"]
	_partes["cabeca"].rotation = Vector3(_agora["cabeca"] - _agora["boca"] * 0.45, _agora["olha"], 0)
	_partes["queixo"].rotation = Vector3(_agora["cabeca"] + _agora["boca"] * 0.55, _agora["olha"], 0)
	var estica := maxf(_agora["estica"], _ar)
	for i in 2:
		var lado := i * 2 - 1
		_partes["perna_%d" % (i + 1)].rotation = Vector3(_agora["frente"] - _ar * 1.1 - _agora["inclina"], 0, lado * 0.12 * _agora["incha"])
		_partes["perna_%d" % (i + 3)].rotation = Vector3(estica * 1.15 - _agora["inclina"] * 0.8, lado * -0.25 * estica, 0)

func _alerta(_raiva: float) -> Dictionary:
	return {"sobe": 0.06, "cabeca": -0.16, "papo": 1.1}

# Encarando: o papo enche até quase estourar.
func _ameaca(raiva: float) -> Dictionary:
	return {"sobe": 0.05 + 0.05 * raiva, "inclina": -0.1 - 0.12 * raiva, "papo": 1.35 + 0.65 * raiva + 0.08 * sin(_t * 20.0), "incha": 1.05 + 0.1 * raiva, "cabeca": 0.08}

func _procura(_raiva: float) -> Dictionary:
	return {"olha": sin(_t * 2.6) * 0.6, "sobe": 0.03}

# A língua: senta pra trás, enche o papo e vai abrindo a boca; dá o bote com a cabeça; e fica de boca aberta até ela voltar.
func _lingua(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.4, p)
			var prende := smoothstep(0.62, 0.8, p)
			return {"inclina": -0.24 * s, "recua": 0.1 * s + 0.14 * prende, "papo": 1.0 + 0.9 * s - 0.5 * prende, "boca": 0.35 * s + 0.6 * prende, "incha": 1.0 + 0.1 * s, "torce": sin(_t * 38.0) * 0.02 * s}
		Ataque.Fase.BATE:
			return {"inclina": 0.14, "recua": -0.18, "boca": 0.95, "papo": 0.9, "cabeca": -0.05}
	return {"boca": 0.7 * (1.0 - smoothstep(0.55, 0.9, p)), "inclina": 0.06 * (1.0 - p), "olha": sin(_t * 9.0) * 0.12 * (1.0 - p)}

# A barrigada: agacha fundo, salta com as pernas esticadas e se esparrama.
func _barrigada(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.5, p)
			return {"sobe": -0.14 * s, "inclina": -0.3 * s, "recua": 0.16 * s, "papo": 1.0 + 0.5 * s, "incha": 1.0 + 0.14 * s, "torce": sin(_t * 42.0) * 0.03 * smoothstep(0.6, 1.0, p)}
		Ataque.Fase.BATE:
			return {"sobe": sin(minf(1.0, p * 1.25) * PI) * 1.0, "inclina": lerpf(-0.35, 0.3, p), "estica": 1.0, "frente": -1.2, "boca": 0.25}
	var fim := smoothstep(0.5, 1.0, p)
	return {"sobe": -0.16 * (1.0 - fim), "incha": 1.0 + 0.12 * (1.0 - fim), "frente": -0.7 * (1.0 - fim), "estica": 0.4 * (1.0 - fim), "olha": sin(_t * 12.0) * 0.25 * (1.0 - fim)}
