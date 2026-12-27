extends Node3D
class_name Moitas
# Moita seca que o vento leva pelo cânion, rolando e quicando. Só enfeite: não ocupa lugar, ninguém bate nela, e nada disto vai pro save.

const VENTO := Vector3(0.92, 0.0, 0.39)
const QUANTAS := 2
const NASCE_A := 26.0        # m de quem joga, contra o vento
const SOME_A := 42.0
const RAIO := 0.42
const CORRE := [2.6, 4.6]    # m/s
const ESPERA := [5.0, 16.0]  # s entre uma e outra
const SOBE := 1.4            # m de barranco que ela ainda pula

var _vivas: Array[Dictionary] = []  # {no, corre, vy, some}
var _em := 3.0
static var _feita: ArrayMesh

# Uns arcos de galho fino, um por cima do outro.
static func malha() -> ArrayMesh:
	if _feita == null:
		var m := Molde.new()
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 5
		for k in 11:
			var giro := Basis(Vector3(sorte.randf_range(-1, 1), sorte.randf_range(-1, 1), sorte.randf_range(-1, 1)).normalized(), sorte.randf() * TAU)
			var raio := RAIO * sorte.randf_range(0.62, 1.04)
			var pontos := PackedVector3Array()
			for q in 9:
				var a := TAU * q / 8.0
				pontos.append(giro * (Vector3(cos(a), sin(a), sin(a * 2.0 + k) * 0.16) * raio))
			Torno.fio(m, pontos, 0.017, Color(["#c2975a", "#a87c48", "#8d6539"][k % 3]))
		_feita = m.malha()
	return _feita

static func quantas() -> int:
	return 1 if Particulas.reduzidos() else QUANTAS

func passar(dt: float, sopra: bool) -> void:
	var j := Jogo.jogador
	_em -= dt
	if sopra and _em <= 0.0 and _vivas.size() < quantas():
		_em = randf_range(ESPERA[0], ESPERA[1])
		_nascer(j.corpo.position)
	for m: Dictionary in _vivas.duplicate():
		_rolar(m, dt, j.corpo.position)

func _nascer(perto: Vector3) -> void:
	var p := perto - VENTO * NASCE_A + Vector3(-VENTO.z, 0, VENTO.x) * randf_range(-12.0, 12.0)
	p.y = _chao(p)
	if absf(p.y - perto.y) > 9.0 or Jogo.mundo.bioma(p) != Terreno.Bioma.CANION or Jogo.mundo.agua(Vector3i((p + Vector3.DOWN * 0.5).floor())) > 0:
		return
	var no := MeshInstance3D.new()
	no.mesh = malha()
	no.scale = Vector3.ONE * 0.05
	no.position = p + Vector3.UP * RAIO
	add_child(no)
	_vivas.append({"no": no, "corre": randf_range(CORRE[0], CORRE[1]), "vy": 0.0, "some": 0.0, "nasceu": 0.0})

func _chao(p: Vector3) -> float:
	return Jogo.mundo.altura(floori(p.x), floori(p.z))

func _rolar(m: Dictionary, dt: float, quem: Vector3) -> void:
	var no: MeshInstance3D = m["no"]
	var passo: Vector3 = VENTO * m["corre"] * dt
	var chao := _chao(no.position + passo + VENTO * RAIO) + RAIO
	if chao > no.position.y + SOBE or Jogo.mundo.agua(Vector3i((no.position + passo + Vector3.DOWN * (RAIO + 0.3)).floor())) > 0 or no.position.distance_to(quem) > SOME_A or Jogo.mundo.bioma(no.position) != Terreno.Bioma.CANION:
		m["some"] += dt  # enroscou, caiu na água ou foi embora
		passo = Vector3.ZERO
	no.position += passo
	m["vy"] -= 14.0 * dt
	no.position.y += m["vy"] * dt
	var aqui := _chao(no.position) + RAIO
	if no.position.y < aqui:
		no.position.y = lerpf(no.position.y, aqui, minf(1.0, dt * 14.0)) if aqui - no.position.y > 0.3 else aqui
		m["vy"] = randf_range(0.6, 3.2) if passo != Vector3.ZERO else 0.0  # quica, cada vez de um jeito
	if passo != Vector3.ZERO:
		no.rotate(Vector3(VENTO.z, 0, -VENTO.x).normalized(), m["corre"] * dt / RAIO)
	m["nasceu"] += dt
	no.scale = Vector3.ONE * maxf(0.05, minf(minf(1.0, m["nasceu"] * 1.6), 1.0 - m["some"] * 1.4))
	if m["some"] > 0.7:
		no.queue_free()
		_vivas.erase(m)
