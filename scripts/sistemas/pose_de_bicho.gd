extends RefCounted
class_name PoseDeBicho
# O corpo de um bicho de quatro patas durante o golpe. Só desenho: quem manda no tempo é o Ataque.

const CHEGA := 22.0       # quão rápido vai pra pose nova
const VOLTA := 9.0        # e de volta pro normal

var peso := 0.0           # 0 = anda normal, 1 = só a pose
var inclina := 0.0        # rad, positivo = peito pra baixo
var sobe := 0.0           # m
var recua := 0.0          # m, pra trás
var cabeca := 0.0
var abre := 0.0           # rad: as patas da frente pros lados
var _no_ar := 0.0         # 1 = patas esticadas, 0 = plantadas
var _pata := 0.0          # a que raspa o chão
var _t := 0.0

# Lê o momento do golpe e chega mais perto da pose dele.
func passar(ataque: Ataque, dt: float) -> void:
	_t += dt
	var ativo := ataque.ativo()
	var alvo := {"inclina": 0.0, "sobe": 0.0, "recua": 0.0, "cabeca": -0.08, "abre": 0.0, "_no_ar": 0.0, "_pata": 0.0}
	if ativo:
		alvo.merge(call("_" + ataque.golpe["jeito"], ataque.fase, ataque.p), true)
	var u := 1.0 - exp(-(CHEGA if ativo else VOLTA) * dt)
	for nome: String in alvo:
		set(nome, lerpf(get(nome), alvo[nome], u))
	peso = move_toward(peso, 1.0 if ativo else 0.0, dt * (12.0 if ativo else 5.0))

func _bote(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var prende := smoothstep(0.8, 1.0, p)
			return {"inclina": 0.42 + sin(_t * 55.0) * 0.035 * p, "sobe": -0.13 - 0.05 * prende, "recua": 0.08 + 0.24 * prende, "cabeca": -0.8, "abre": 0.4}
		Ataque.Fase.BATE:
			return {"inclina": lerpf(-0.5, 0.15, p), "sobe": 0.12 + sin(p * PI) * 0.3, "cabeca": -0.15, "_no_ar": 1.0}
	return {"inclina": 0.12 * (1.0 - p), "sobe": -0.14 * (1.0 - p * p), "cabeca": 0.55 + sin(_t * 13.0) * 0.12}

func _chifrada(fase: int, p: float) -> Dictionary:
	match fase:
		Ataque.Fase.AVISA:
			var prende := smoothstep(0.85, 1.0, p)
			return {"inclina": 0.2, "sobe": -0.05, "recua": 0.05 + 0.2 * prende, "cabeca": 0.55, "abre": 0.25, "_pata": (0.5 + 0.5 * sin(_t * 19.0)) * (1.0 - prende)}
		Ataque.Fase.BATE:
			return {"inclina": lerpf(0.1, -0.5, p), "sobe": 0.05, "cabeca": lerpf(0.4, -1.0, p)}
	return {"inclina": 0.06, "sobe": -0.06 * (1.0 - p), "cabeca": 0.4 + sin(_t * 9.0) * 0.18}

# partes: as peças do Animal; modelo já vem com o balanço de andar.
func vestir(modelo: Node3D, partes: Dictionary) -> void:
	var atras := Basis(Vector3.UP, modelo.rotation.y).z * -recua * peso
	modelo.position = Vector3(atras.x, lerpf(modelo.position.y, sobe, peso), atras.z)
	if peso <= 0.0:
		return
	modelo.rotation.x += inclina * peso
	partes["cabeca"].rotation.x = lerpf(partes["cabeca"].rotation.x, cabeca, peso)
	for i in 4:
		var perna: Node3D = partes["perna_%d" % (i + 1)]
		var da_frente := i < 2
		var fim := lerpf(_plantada(perna.position, da_frente), -1.25 if da_frente else 1.25, _no_ar)
		if i == 0:
			fim += lerpf(-0.75, 0.55, _pata) if _pata > 0.02 else 0.0
		perna.rotation.x = lerpf(perna.rotation.x, fim, peso)
		perna.rotation.z = signf(perna.position.x) * abre * peso if da_frente else 0.0

# O quanto a pata abre pra o pé ficar no chão com o corpo abaixado: as da frente pra frente, as de trás pra trás.
func _plantada(pivo: Vector3, da_frente: bool) -> float:
	var alto := pivo.y * cos(inclina) - pivo.z * sin(inclina) + sobe
	var abre := acos(clampf(alto / pivo.y, 0.25, 1.0))
	return (-abre if da_frente else abre) - inclina
