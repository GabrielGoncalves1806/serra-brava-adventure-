extends Bipede
class_name CorpoDeGolem
# As poses do golem. Cada pedra é inteira de um osso, e nenhuma dobra: encolhido, cada uma vai pro lugar dela em PEDRA, e juntas viram uma pedra só.
# Quem diz se ele dorme, espia ou se levanta é o Golem, em `dormir`; o tempo dos golpes é do Ataque.

const DE_PE := {"corpo": Vector3(0.06, 0, 0), "braco_d": Vector3(-0.10, 0, -0.08), "braco_e": Vector3(-0.10, 0, 0.08), "cotovelo": Vector3(-0.25, -0.25, 0), "rosto": Vector3(0.02, 1, 0)}
# encolhido: onde fica cada osso, contado do pé dele, e o giro. Quem não está aqui vai com o de trás
const PEDRA := {
	"quadril": [Vector3(0, 0.22, -0.08), Vector3.ZERO], "cintura": [Vector3(0, 0.32, -0.06), Vector3.ZERO], "peito": [Vector3(0, 0.47, -0.08), Vector3.ZERO], "cabeca": [Vector3(0, 0.44, -0.12), Vector3.ZERO], "olhos": [Vector3(0, 0.68, 0.375), Vector3(-0.10, 0, 0)],
	"braco_e": [Vector3(0.40, 0.60, 0.0), Vector3(0, 0, -0.10)], "ante_e": [Vector3(0.45, 0.53, 0.14), Vector3.ZERO], "mao_e": [Vector3(0.23, 0.36, 0.36), Vector3(0, -0.35, 0)],
	"braco_d": [Vector3(-0.40, 0.60, 0.0), Vector3(0, 0, 0.10)], "ante_d": [Vector3(-0.45, 0.53, 0.14), Vector3.ZERO], "mao_d": [Vector3(-0.23, 0.36, 0.36), Vector3(0, 0.35, 0)],
	"coxa_e": [Vector3(0.24, 0.30, -0.16), Vector3.ZERO], "canela_e": [Vector3(0.27, 0.23, -0.05), Vector3.ZERO], "pe_e": [Vector3(0.28, 0.13, -0.08), Vector3.ZERO],
	"coxa_d": [Vector3(-0.24, 0.30, -0.16), Vector3.ZERO], "canela_d": [Vector3(-0.27, 0.23, -0.05), Vector3.ZERO], "pe_d": [Vector3(-0.28, 0.13, -0.08), Vector3.ZERO],
}
const SOME := 0.001

var _dobra := 1.0      # 1 = encolhido, 0 = de pé
var _abre := 0.0       # os olhos
var _racha := 0.0      # a fresta acesa
var _incha := 0.0
var _olha := 0.0
var _abalo := 0.0
var _com_pedra := false
var _pedra: Array[Transform3D] = []

func _init() -> void:
	super()
	c.merge(DE_PE, true)
	troca = [3.4, 5.0]
	joelho_abre = 0.45
	estica = 1.4       # são pedras soltas: entre uma e outra cabe um vão
	andar["passo"].merge({"volta": [0.72, 0.42], "chao": 0.62, "alto": 0.085, "sobe": 0.040, "pesc": 0.0}, true)
	andar["trote"].merge({"volta": [0.90, 0.42], "chao": 0.52, "alto": 0.10, "sobe": -0.030, "salta": 0.0, "dobra": 0.10}, true)

func modelo() -> String:
	return "golem"

func montar(pai: Node3D) -> void:
	super(pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(1.3)
	for i in _piv.size():
		var nome: String = corpo.nomes()[i]
		if PEDRA.has(nome):
			_pedra.append(Transform3D(Basis.from_euler(PEDRA[nome][1]), PEDRA[nome][0]))
		else:
			_pedra.append(_pedra[_pai[i]] * Transform3D(Basis(), _sai[i]))

func quieto() -> bool:
	return super() and (_dobra > 0.99 or _dobra < 0.01)

# p = quanto já levantou; respira = 0 a 1, no meio do suspiro; olha = pra que lado está a pessoa (rad)
func dormir(sono: int, p: float, respira: float, olha: float, dt: float) -> void:
	var dobra := 1.0
	var abre := 0.0
	var racha := respira * 0.5
	_abalo = 0.0
	match sono:
		Golem.Sono.ESPIA:
			abre = 0.42 * (0.0 if fmod(_t, 3.3) < 0.13 else 1.0)  # pisca
		Golem.Sono.LEVANTA:
			dobra = 1.0 - smoothstep(0.35, 0.95, p)
			abre = 0.42 + 0.58 * p
			racha = p
			_abalo = sin(_t * 70.0) * 0.03 * (1.0 - smoothstep(0.7, 1.0, p))
		Golem.Sono.DE_PE:
			dobra = 0.0
			abre = 1.0
			racha = 0.85 + 0.15 * sin(_t * 3.0)
	_dobra = lerpf(_dobra, dobra, 1.0 - exp(-(20.0 if sono == Golem.Sono.LEVANTA else 5.0) * dt))
	_abre = lerpf(_abre, abre, 1.0 - exp(-18.0 * dt))
	_racha = lerpf(_racha, racha, 1.0 - exp(-8.0 * dt))
	_incha = respira * 0.035 * _dobra
	_olha = lerpf(_olha, olha, 1.0 - exp(-4.0 * dt))

func _pose(d: Dictionary) -> void:
	alvo = DE_PE.merged(d, true)

func posar(novo: String, ataque: Ataque, raiva: float, dt: float) -> void:
	_com_pedra = false
	super(novo, ataque, raiva, dt)

func _calmo() -> void:
	var anda := smoothstep(0.1, 0.8, veloz)
	_pose({"corpo": Vector3(0.06 + 0.10 * anda + 0.015 * sin(_folego) * (1.0 - anda), 0, 0), "cabeca": Vector3(0, _olha * 0.6, 0), "braco_d": Vector3(-0.10, 0, -0.08 - 0.05 * anda), "braco_e": Vector3(-0.10, 0, 0.08 + 0.05 * anda), "balanca": Vector3(0.7, 0.7, 0)})
	pressa = 8.0

func _ameaca(raiva: float) -> void:
	var bate := pow(0.5 + 0.5 * sin(_t * 6.0), 3.0) * raiva
	_pose({"corpo": Vector3(0.12 + 0.10 * raiva, 0, 0), "cabeca": Vector3(-0.05, _olha * 0.6, 0), "braco_d": Vector3(-0.35 - 0.5 * bate, 0, -0.38), "braco_e": Vector3(-0.35 - 0.5 * bate, 0, 0.38), "cotovelo": Vector3(-0.5, -0.5, 0), "pes": Vector3(0.05, 0, 0), "rosto": Vector3(0.25 * raiva, 1, 0)})
	pressa = 9.0

func _procura(_r: float) -> void:
	_pose({"corpo": Vector3(0.08, sin(_t * 1.5) * 0.35, 0), "cabeca": Vector3(0, sin(_t * 1.5) * 0.6, 0)})
	pressa = 6.0

# Preso na teia, força os braços pra fora.
func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.6))
	_pose({"corpo": Vector3(0.12, sin(_t * 9.0) * 0.10, sin(_t * 9.0) * 0.04), "cabeca": Vector3(-0.05, -sin(_t * 9.0) * 0.15, 0), "braco_d": Vector3(-0.15, 0, 0.06 - 0.22 * puxa), "braco_e": Vector3(-0.15, 0, -0.06 + 0.22 * puxa), "rosto": Vector3(0.25 * puxa, 1, 0)})
	treme = 0.02 * puxa
	pressa = 10.0

# ---------- os golpes ----------

# Junta as duas mãos, ergue lá no alto, inclina pra trás e para; desce tudo; e fica com elas presas no chão, de cabeça baixa.
func _soco(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.45, p)
			var prende := smoothstep(0.68, 0.8, p)
			_pose({"corpo": Vector3(0.06 - 0.40 * s - 0.10 * prende, 0, 0), "cabeca": Vector3(0.22 * s, 0, 0), "quadril": Vector3(0, 0.02 * s, -0.10 * s), "braco_d": Vector3(-2.75 * s, 0, 0.58 * s), "braco_e": Vector3(-2.75 * s, 0, -0.58 * s), "cotovelo": Vector3(-0.35, -0.35, 0), "pes": Vector3(0.05 * s, 0.05 * s, 0), "rosto": Vector3(0.35 * s, 1, 0)})
			treme = 0.03 * prende
			pressa = 11.0
		Ataque.Fase.BATE:
			_pose({"corpo": Vector3(0.90, 0, 0), "quadril": Vector3(0, -0.12, 0.22), "braco_d": Vector3(-1.20, 0, 0.22), "braco_e": Vector3(-1.20, 0, -0.22), "cotovelo": Vector3(-0.05, -0.05, 0), "cabeca": Vector3(-0.50, 0, 0), "pes": Vector3(0.05, 0.08, 0), "rosto": Vector3(0.40, 1, 0)})
			pressa = 38.0
		_:
			_preso(p)

# Preso no chão, puxa e não sai; a cabeça fica baixa, na altura da picareta.
func _preso(p: float) -> void:
	var solta := smoothstep(0.72, 1.0, p)
	var puxa := sin(_t * 9.0) * 0.05 * (1.0 - solta)
	var zonzo := 1.0 if tonto else 0.0
	_pose({"corpo": Vector3(lerpf(0.86, 0.06, solta) + puxa, 0, sin(_t * 5.0) * 0.14 * zonzo), "quadril": Vector3(0, -0.12 * (1.0 - solta), 0.20 * (1.0 - solta) - puxa), "braco_d": Vector3(lerpf(-1.20, -0.1, solta) + puxa, 0, lerpf(0.22, -0.08, solta)), "braco_e": Vector3(lerpf(-1.20, -0.1, solta) + puxa, 0, lerpf(-0.22, 0.08, solta)),
		"cotovelo": Vector3(lerpf(-0.05, -0.25, solta), lerpf(-0.05, -0.25, solta), 0), "cabeca": Vector3(-0.38 * (1.0 - solta), sin(_t * 6.0) * lerpf(0.12, 0.5, zonzo), 0), "pes": Vector3(0.05, 0.08 * (1.0 - solta), 0), "rosto": Vector3(0.10, 1, 0)})
	pressa = 9.0

# Arranca uma pedra do chão com uma mão, leva pra trás da cabeça e joga.
func _pedrada(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			_com_pedra = p > 0.16
			if p < 0.3:
				_pose({"corpo": Vector3(0.70, 0.25, 0), "quadril": Vector3(0, -0.12, 0.08), "braco_d": Vector3(-0.85, 0, 0.05), "cotovelo": Vector3(-0.05, -0.3, 0), "braco_e": Vector3(0.3, 0, 0.3), "cabeca": Vector3(-0.35, 0, 0), "pes": Vector3(0.05, 0.05, 0)})
			else:
				var prende := smoothstep(0.65, 0.8, p)
				_pose({"corpo": Vector3(-0.22 - 0.10 * prende, -0.45, 0), "cabeca": Vector3(0.10, 0.42, 0), "braco_d": Vector3(-2.75, 0, -0.10), "cotovelo": Vector3(-0.55 - 0.3 * prende, -0.1, 0), "braco_e": Vector3(-1.25, 0, 0.1), "pes": Vector3(0.05, 0.08, 0), "rosto": Vector3(0.20, 1, 0)})
				treme = 0.03 * prende
			pressa = 11.0
		Ataque.Fase.BATE:
			_pose({"corpo": Vector3(0.50, 0.45, 0), "quadril": Vector3(0, -0.03, 0.14), "braco_d": Vector3(-1.25, 0, 0.1), "cotovelo": Vector3(-0.05, -0.3, 0), "braco_e": Vector3(0.4, 0, 0.25), "cabeca": Vector3(-0.35, -0.35, 0), "pes": Vector3(0.05, -0.08, 0), "rosto": Vector3(0.40, 1, 0)})
			pressa = 36.0
		_:
			_pose({"corpo": Vector3(0.06 + 0.3 * (1.0 - p), 0.3 * (1.0 - p), sin(_t * 5.0) * (0.14 if tonto else 0.0)), "braco_d": Vector3(-0.7 * (1.0 - p) - 0.1, 0, -0.08)})
			pressa = 9.0

# ---------- por cima da pose ----------

func _enfeites() -> void:
	var i: int = osso["fresta"]
	_junta(i, Basis.from_scale(Vector3(maxf(SOME, _racha), lerpf(1.0, 0.8, _dobra), 1.0 if _racha > 0.04 else SOME)))
	_junta(_o_olhos, Basis.from_scale(Vector3(1.0 if _abre > 0.04 else SOME, maxf(SOME, _abre * (1.0 - 0.94 * sin(PI * clampf(_pisca / 0.15, 0.0, 1.0)))), 1)))

func _arma() -> void:
	var i: int = osso["pedra"]
	var mao: Transform3D = _g[_bracos[0]["mao"]]
	_g[i] = Transform3D(mao.basis * (1.0 if _com_pedra else SOME), mao * _sai[i])

# A última: encolhe cada pedra pro lugar dela.
func _cauda(_dt_: float) -> void:
	if _dobra < 0.001:
		return
	var treme_tudo := Vector3(_abalo, 0, 0)
	for i in _g.size():
		var de_pe := _g[i]
		var alvo_dela := _pedra[i]
		var tamanho := de_pe.basis.get_scale()
		alvo_dela.origin = alvo_dela.origin * (1.0 + _incha) + treme_tudo
		var t := Transform3D(de_pe.basis.orthonormalized(), de_pe.origin).interpolate_with(alvo_dela, _dobra)
		_g[i] = Transform3D(t.basis.scaled_local(tamanho), t.origin)
	_g[_o_olhos].origin.x += _olha * 0.05 * _dobra
