extends RefCounted
class_name PoseDePesca
# O corpo com a linha fora, nas duas visões: a vara apontada pra boia, a fisgada que puxa os braços, e a puxada pra trás. E a vara que verga.

const VARA := &"vara_pesca"
const SOBE := 6.0           # por segundo
const DESCE := 5.0
const NIVEIS := 8           # quantas curvas da vara ficam prontas
const PONTA := 1.64         # m do pé à ponta, no modelo
const CURVA := 0.95         # rad, a ponta com ela toda vergada
const PEGA := [0.13, 0.42]  # onde a direita e a esquerda seguram
# Lugares na 3ª pessoa: frente +Z, direita -X, chão 0.
const MAO := Vector3(-0.13, 1.06, 0.36)
const TRONCO := 0.22        # rad que ele se vira
const DEITA := 0.62         # rad que a vara desce da vertical, esperando
# E na 1ª, no espaço da câmera.
const DE_PERTO := Vector3(0.33, -0.36, -0.78)

static var _curvas: Dictionary = {}  # id -> [malhas, da reta à mais vergada]

var peso := 0.0             # 0 = pose de sempre
var verga := 0.0            # 0 a 1
var deita := DEITA          # rad da vertical, pra frente
var recuo := 0.0            # o corpo indo pra trás na puxada
var _relogio := 0.0

func passar(dt: float, p: Pesca) -> void:
	_relogio += dt
	var quer := p != null and p.ativo()
	peso = move_toward(peso, float(quer), dt * (SOBE if quer else DESCE))
	if p == null or peso <= 0.0:
		verga = 0.0
		return
	var alvo := DEITA + 0.03 * sin(_relogio * 1.4)
	var curva := 0.06
	var tras := 0.0
	match p.fase:
		Pesca.Fase.VOA:  # leva pra trás do ombro e chicoteia
			var u := p.ha / Pesca.VOA_S
			alvo = lerpf(-0.75, 1.15, smoothstep(0.0, 0.3, u)) if u < 0.45 else lerpf(1.15, DEITA, smoothstep(0.45, 1.0, u))
			curva = 0.55 * (1.0 - smoothstep(0.15, 0.6, u))
		Pesca.Fase.BELISCA:
			curva = 0.12 + 0.2 * maxf(0.0, 1.0 - fmod(p.ha, 0.6) / 0.25)
		Pesca.Fase.FISGOU:
			alvo = DEITA + 0.3 + 0.05 * sin(_relogio * 40.0)
			curva = 0.95
		Pesca.Fase.VOLTA:
			var u := p.ha / Pesca.VOLTA_S
			alvo = lerpf(DEITA + 0.3, -0.35, smoothstep(0.0, 0.35, u)) if u < 0.6 else lerpf(-0.35, DEITA * 0.4, smoothstep(0.6, 1.0, u))
			curva = (0.95 if p.presa != &"" else 0.35) * (1.0 - smoothstep(0.1, 0.6, u))
			tras = sin(minf(u, 1.0) * PI)
	deita = lerpf(deita, alvo, 1.0 - exp(-22.0 * dt))
	verga = lerpf(verga, curva, 1.0 - exp(-26.0 * dt))
	recuo = lerpf(recuo, tras, 1.0 - exp(-16.0 * dt))

func quanto() -> float:
	return smoothstep(0.0, 1.0, peso)

# O nível de curva de agora.
func nivel() -> int:
	return roundi(clampf(verga, 0.0, 1.0) * (NIVEIS - 1)) if peso > 0.0 else 0

# Onde a ponta está, no espaço do modelo, com esta curva.
func ponta() -> Vector3:
	return _curvar(Vector3(0.05, PONTA, 0), nivel() / float(NIVEIS - 1))

# A vara com esta curva, pra +X, que é o lado da boia. Pronta na primeira vez.
static func malha(id: StringName, qual: int) -> ArrayMesh:
	if qual == 0:
		return Modelos.item(id)
	if not _curvas.has(id):
		_curvas[id] = {}
	if not _curvas[id].has(qual):
		var reta := Modelos.item(id)
		var torta: ArrayMesh = null
		for s in reta.get_surface_count():
			var arr := reta.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i] = _curvar(v[i], qual / float(NIVEIS - 1))
			arr[Mesh.ARRAY_VERTEX] = v
			torta = torta if torta != null else ArrayMesh.new()
			torta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			torta.surface_set_material(s, reta.surface_get_material(s))
		_curvas[id][qual] = torta
	return _curvas[id][qual]

# Do cabo pra cima ela gira aos poucos, mais perto da ponta.
static func _curvar(p: Vector3, quanto_dela: float) -> Vector3:
	var de := 0.35
	if p.y <= de or quanto_dela <= 0.0:
		return p
	var u := (p.y - de) / (PONTA - de)
	var a := CURVA * quanto_dela * u * u
	var meio := Vector3(CURVA * quanto_dela * u * u * u / 3.0, 0, 0) * (PONTA - de)
	return Vector3(p.x * cos(a), p.y - (PONTA - de) * a * a * u / 10.0 - p.x * sin(a), p.z) + meio

# ---------- 1ª pessoa: a mão no canto, a vara saindo pra frente e pra cima

func de_perto(m: MaoDePerto) -> void:
	_trocar(m._item)
	var q := quanto()
	if q <= 0.0:
		return
	m._braco.position = m._braco.position.lerp(DE_PERTO + Vector3(0, 0.13, 0.12) * recuo + Vector3(0, -0.02, -0.05) * verga * (1.0 - recuo), q)
	var d := deita + 0.22
	var cabo := Vector3(-0.16, cos(d), -sin(d)).normalized()
	var giro := PoseDeLuta._giro([0.0, "", cabo, Vector3(0, -sin(d), -cos(d))])
	m._pulso.quaternion = m._pulso.quaternion.slerp(m._braco.quaternion.inverse() * giro * m._em_pe.inverse(), q)

func _trocar(o: MeshInstance3D) -> void:
	var agora := malha(VARA, nivel())
	if o.mesh != agora:
		o.mesh = agora

# ---------- 3ª pessoa

func vestir(b: Boneco) -> void:
	_trocar(b.ferramenta)
	var q := quanto()
	if q <= 0.0:
		return
	b.tronco.rotation = b.tronco.rotation.lerp(Vector3(0.10 - 0.34 * recuo, TRONCO, 0), q)
	b.cabeca.rotation = b.cabeca.rotation.lerp(Vector3(0.06 + 0.2 * recuo, -TRONCO * 0.9, 0), q)
	var cabo := Vector3(0, cos(deita), sin(deita))
	var fio := Vector3(0, -sin(deita), cos(deita))  # a barriga da curva olha pra frente e pra baixo
	var mao := MAO + Vector3(0, 0.16 * recuo + 0.05 * (deita - DEITA) * -1.0, -0.10 * recuo + 0.10 * verga * (1.0 - recuo))
	var maos := [mao + cabo * (PEGA[1] - PEGA[0]), mao]
	var no_tronco := (b.corpo.transform * b.tronco.transform).affine_inverse()
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		PoseDeLuta.alcancar(b.bracos[i], b.cotovelos[i], Boneco.BRACO[0], Boneco.BRACO[1], no_tronco * (maos[i] as Vector3), no_tronco.basis * Vector3(fora * .8, -.7, -.3), -1.0, q)
	var no_pulso := (b.corpo.transform * b.tronco.transform * b.bracos[1].transform * b.cotovelos[1].transform).basis.orthonormalized().inverse()
	b.mao.quaternion = b.mao.quaternion.slerp(Quaternion(no_pulso * Basis(PoseDeLuta._giro([0.0, "", cabo, fio])) * Boneco.PEGADA.inverse()), q)
