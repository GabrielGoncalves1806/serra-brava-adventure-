extends Bipede
class_name CorpoDeCavaleiro
# As poses do cavaleiro esquecido: em casa, de guarda, os dois golpes, e a rendição. Quem manda no tempo é o Ataque, e no resto o jeito que o Cavaleiro diz.
# A espada aponta pra cima na mão: em `arma`, x = PI é na linha do antebraço, pra baixo. O escudo gira solto no braço: `guarda` 0 é pendurado do lado de fora, 1 é na frente do peito, virado pra quem ele encara.

const DE_PE := {"corpo": Vector3(0.05, 0, 0), "braco_d": Vector3(-0.12, 0, -0.16), "braco_e": Vector3(-0.08, 0, 0.18), "cotovelo": Vector3(-0.40, -0.55, 0), "arma": Vector3(3.05, 0, 0), "rosto": Vector3(0.0, 1, 0.1)}
const SENTADO := {"quadril": Vector3(0, -0.72, -0.16), "corpo": Vector3(0.24, 0, 0), "pes": Vector3(0.10, 0, 0.52), "braco_e": Vector3(-0.75, 0, 0.30), "cotovelo": Vector3(-0.70, -0.60, 0)}
const NO_PEITO := Vector3(0.09, 1.20, 0.40)   # a mão do escudo, de guarda
const TRANCO_S := 0.22

var guarda := 0.0            # de 0 a 1, de agora
var tranco := 0.0            # bateram no escudo
var sem_escudo := false      # deu ele pra quem o venceu
var _quer_guarda := 0.0
var _reta := 0.0             # 1 = a lâmina aponta pra `_lamina`, no corpo dele, seja onde for que a mão vá parar
var _quer_reta := 0.0
var _lamina := Quaternion()
var _mira := 0.0
var _mira_em := 0.0
var _barba := Vector2.ZERO
var _barba_v := Vector2.ZERO

func _init() -> void:
	super()
	c.merge(DE_PE, true)
	pega_em = ["peito", "peito"]
	segura = Vector3(0, -0.10, 0)
	andar["passo"].merge({"volta": [0.72, 0.46], "chao": 0.62, "alto": 0.085, "sobe": 0.020, "pesc": 0.03}, true)

func modelo() -> String:
	return "cavaleiro"

func montar(pai: Node3D) -> void:
	super(pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(1.6)   # a espada erguida

func bateram() -> void:
	tranco = 1.0

func posar(novo: String, ataque: Ataque, raiva: float, dt: float) -> void:
	_quer_guarda = 0.0
	_quer_reta = 0.0
	super(novo, ataque, raiva, dt)
	tranco = maxf(0.0, tranco - dt / TRANCO_S)
	_reta = lerpf(_reta, _quer_reta, 1.0 - exp(-10.0 * dt))
	guarda = lerpf(guarda, _quer_guarda, 1.0 - exp(-(20.0 if _quer_guarda > guarda else 11.0) * dt))

func _pose(d: Dictionary) -> void:
	alvo = DE_PE.merged(d, true)

# O braço do escudo na frente do peito, por cima da pose que já está em `alvo`.
func _escudar(quanto := 1.0, onde := NO_PEITO) -> void:
	_quer_guarda = quanto
	alvo.merge({"pega": Vector3(0, quanto, alvo.get("pega", Vector3.ZERO).z), "alvo_e": onde + Vector3(0, 0, -0.10 * sin(tranco * PI)), "braco_e": Vector3(-0.7, 0, 0.5)}, true)

# Pra onde a lâmina aponta, contado do corpo: x negativo tomba pra trás, z negativo pra esquerda dele.
func _apontar(giro: Vector3) -> void:
	_quer_reta = 1.0
	_lamina = Quaternion(Basis.from_euler(giro))

func _calmo() -> void:
	_mira_em -= _passo
	if _mira_em <= 0.0:
		_mira = sorte.randf_range(-0.6, 0.6) if sorte.randf() < 0.6 else 0.0
		_mira_em = sorte.randf_range(1.6, 4.0)
	var anda := smoothstep(0.15, 0.7, veloz)
	_pose({"corpo": Vector3(0.05 + 0.015 * sin(_folego) * (1.0 - anda) + 0.06 * anda, 0, 0), "cabeca": Vector3(0, _mira * (1.0 - anda), 0), "balanca": Vector3(0.5, 0.6, 0)})

# ---------- em casa ----------

# No chão, na frente do fogo: a espada deitada no colo, a cabeça vai e vem devagar.
func _senta(_r: float) -> void:
	alvo = DE_PE.merged(SENTADO, true)
	alvo.merge({"corpo": Vector3(0.24 + sin(_t * 1.3) * 0.02, 0, 0), "cabeca": Vector3(0.10, sin(_t * 0.45) * 0.30, 0), "pega": Vector3(1, 0, 0), "alvo_d": Vector3(-0.27, 0.80, 0.42), "braco_d": Vector3(-0.70, 0, -0.35), "rosto": Vector3(0.0, 0.8, -0.2)}, true)
	_apontar(Vector3(0.12, 0, -1.50))
	pressa = 5.0

# Levanta a espada contra a luz do fogo, e vira ela devagar, vendo o fio.
func _afia(_r: float) -> void:
	_senta(0.0)
	alvo.merge({"corpo": Vector3(0.16, 0, 0), "cabeca": Vector3(-0.12, -0.22, 0.05), "alvo_d": Vector3(-0.26, 1.12, 0.40), "braco_d": Vector3(-0.9, 0, -0.5), "rosto": Vector3(0.0, 0.6, 0.3)}, true)
	_apontar(Vector3(0.10, sin(_t * 0.9) * 0.9, 0.10))

# ---------- com gente ----------

func _alerta(_r: float) -> void:
	_pose({"corpo": Vector3(-0.02, 0, 0), "cabeca": Vector3(-0.10, sin(_t * 1.6) * 0.3, 0), "rosto": Vector3(0, 1.15, -0.2)})
	pressa = 6.0

# Encarando: cumprimenta com a espada na frente do rosto, e só depois fecha a guarda.
func _ameaca(raiva: float) -> void:
	if raiva < 0.45:
		_pose({"corpo": Vector3(-0.04, 0, 0), "pega": Vector3(1, 0, 0), "alvo_d": Vector3(-0.07, 1.36, 0.30), "braco_d": Vector3(-1.0, 0, -0.4), "rosto": Vector3(0, 1, 0.4)})
		_apontar(Vector3(-0.05, PI / 2.0, 0))
		pressa = 9.0
	else:
		_guarda(raiva)

# De lado, o escudo na frente e a espada pronta atrás. É esta a pose que diz "aqui não passa".
func _guarda(_r: float) -> void:
	_pose({"quadril": Vector3(0, -0.075 + 0.010 * sin(_folego), 0), "corpo": Vector3(0.12 - 0.10 * sin(tranco * PI), -0.34, 0), "cabeca": Vector3(-0.04, 0.32, 0), "pes": Vector3(0.05, 0.16, 0), "braco_d": Vector3(-0.30, 0, -0.55), "cotovelo": Vector3(-1.35, -0.9, 0),
		"arma": Vector3(2.05, 0, 0.12), "balanca": Vector3(0.1, 0, 0), "rosto": Vector3(0.0, 0.95, 0.9)})
	_escudar()
	pressa = 12.0

func _procura(_r: float) -> void:
	var v := sin(_t * 1.8)
	_guarda(0.0)
	alvo.merge({"corpo": Vector3(0.08, v * 0.45, 0), "cabeca": Vector3(-0.05, v * 0.4, 0)}, true)
	pressa = 7.0

func _enrolado(_r: float) -> void:
	var v := sin(_t * 13.0)
	_pose({"quadril": Vector3(v * 0.02, -0.05, 0), "corpo": Vector3(0.16, v * 0.14, v * 0.08), "cabeca": Vector3(-0.15, -v * 0.2, v * 0.1), "braco_d": Vector3(-0.1, 0, 0.05), "braco_e": Vector3(-0.1, 0, -0.05), "arma": Vector3(3.0, 0, 0), "rosto": Vector3(0.2, 1.1, 0.8)})
	pressa = 13.0

# ---------- os golpes ----------

# A espada sobe pra trás da cabeça e fica; corta de cima, atravessado; e ele fica curvado, de escudo caído, buscando ar.
func _corte(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.42, p)
			_pose({"quadril": Vector3(0, -0.05, -0.08 * s), "corpo": Vector3(0.10 - 0.24 * s, -0.34 - 0.36 * s, 0), "cabeca": Vector3(0.05, 0.32 + 0.30 * s, 0), "pes": Vector3(0.06, 0.18, 0), "braco_d": Vector3(-0.30 - 2.35 * s, 0, -0.55 + 0.10 * s),
				"cotovelo": Vector3(-1.35 + 0.65 * s, -0.9, 0), "arma": Vector3(2.05 + 0.45 * s, 0, 0.12), "rosto": Vector3(0.18 * s, 1.1, 1.2)})
			_escudar()
			treme = 0.02 * smoothstep(0.7, 1.0, p)
			pressa = 14.0
		Ataque.Fase.BATE:
			_pose({"quadril": Vector3(0, -0.16, 0.12), "corpo": Vector3(0.40, lerpf(-0.3, 0.75, p), 0), "cabeca": Vector3(-0.25, lerpf(0.2, -0.45, p), 0), "pes": Vector3(0.06, 0.10, 0.06), "braco_d": Vector3(lerpf(-2.3, -0.75, p), 0, lerpf(-0.5, 0.45, p)), "cotovelo": Vector3(-0.12, -0.7, 0),
				"arma": Vector3(3.0, 0, 0), "braco_e": Vector3(0.35, 0, 0.75), "rosto": Vector3(0.45, 1, 1.3)})
			pressa = 38.0
		_:
			_cansado(p, 0.75)

# Encolhe atrás do escudo e raspa o pé; vem com o corpo inteiro nele; e passa do ponto, tropeçando.
func _trombada(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.35, p)
			var raspa := maxf(0.0, sin(_t * 12.0)) * (1.0 - smoothstep(0.78, 0.9, p)) * s
			_pose({"quadril": Vector3(0, -0.075 - 0.17 * s, -0.14 * s), "corpo": Vector3(0.12 + 0.34 * s, -0.34 - 0.26 * s, 0), "cabeca": Vector3(-0.04 - 0.30 * s, 0.32 + 0.22 * s, 0), "pes": Vector3(0.05, 0.22, 0), "chuta": Vector3(0.05 * raspa, -0.22 * raspa, 0),
				"braco_d": Vector3(0.45 * s, 0, -0.50), "cotovelo": Vector3(-0.9, -0.9, 0), "arma": Vector3(3.2, 0, 0), "rosto": Vector3(0.05, 0.9, 1.3)})
			_escudar(1.0, NO_PEITO + Vector3(-0.02, 0.02, -0.12 * s))
			pressa = 13.0
		Ataque.Fase.BATE:
			_pose({"quadril": Vector3(0, -0.14, 0), "corpo": Vector3(0.52, -0.50, 0), "cabeca": Vector3(-0.42, 0.45, 0), "braco_d": Vector3(0.75, 0, -0.45), "cotovelo": Vector3(-0.5, -0.9, 0), "arma": Vector3(3.2, 0, 0), "balanca": Vector3(0.2, 0, 0), "rosto": Vector3(0.45, 1, 1.3)})
			_escudar(1.0, NO_PEITO + Vector3(-0.02, 0.06, 0.12))
			pressa = 32.0
		_:
			_cansado(p, 0.0)

# A guarda aberta: é aqui que se bate. O escudo pende, a ponta da espada no chão, o peito sobe e desce.
func _cansado(p: float, torto: float) -> void:
	var volta := smoothstep(0.80, 1.0, p)
	var ofega := sin(_t * 8.0)
	var zonzo := sin(_t * 6.0) * 0.16 if tonto else 0.0
	_pose({"quadril": Vector3(zonzo * 0.4, -0.13 * (1.0 - volta), 0.05), "corpo": Vector3(lerpf(0.50 + 0.05 * ofega, 0.12, volta), lerpf(torto * 0.6, -0.2, volta) + zonzo, zonzo), "cabeca": Vector3(-0.12 + 0.05 * ofega, 0.1 * zonzo, zonzo), "pes": Vector3(0.07, 0.10, 0),
		"braco_d": Vector3(-0.55, 0, -0.10 - 0.3 * volta), "cotovelo": Vector3(lerpf(-0.20, -1.0, volta), -0.15, 0), "arma": Vector3(lerpf(2.95, 2.2, volta), 0, 0), "braco_e": Vector3(0.25, 0, 0.55 - 0.3 * volta), "rosto": Vector3(0.22 + 0.08 * ofega, 0.7, -0.4)})
	pressa = 13.0

# ---------- a rendição ----------

# Um joelho no chão, as duas mãos na espada fincada, a cabeça baixa. Ele não cai: quem conta o tempo é o CavaleiroEmPaz.
func _cai() -> void:
	var u := smoothstep(0.1, 0.7, _caiu)
	var ofega := sin(_t * 5.0) * 0.03
	alvo = DE_PE.merged({"quadril": Vector3(0, -0.43 * u, -0.02), "corpo": Vector3(0.20 * u + ofega, 0, 0), "cabeca": Vector3(0.42 * u, 0, 0), "pes": Vector3(0.02, 0.24 * u, 0), "pega": Vector3(u, 0, 0), "alvo_d": Vector3(-0.06, 1.17, 0.44), "braco_d": Vector3(-0.8, 0, -0.2), "braco_e": Vector3(-0.35, 0, 0.42), "cotovelo": Vector3(-0.4, -0.75, 0),
		"rosto": Vector3(0.12, 0.35, -0.4)}, true)
	if u > 0.2:
		_apontar(Vector3(PI, 0, 0))   # fincada
	pressa = 9.0

func levantar() -> void:
	_caiu = -1.0

# ---------- o que ele carrega ----------

func _arma() -> void:
	var mao: Transform3D = _g[_bracos[0]["mao"]]
	var i: int = osso["espada"]
	var giro := mao.basis * Basis.from_euler(c["arma"])
	if _reta > 0.01:
		giro = Basis(Quaternion(giro.orthonormalized()).slerp(_lamina, _reta))
	_g[i] = Transform3D(giro, mao * _sai[i])

func _na_arma() -> Transform3D:
	return _g[osso["espada"]]

func _enfeites() -> void:
	var ante: Transform3D = _g[osso["ante_e"]]
	var i: int = osso["escudo"]
	var na_frente := Basis.from_euler(Vector3(0, c["corpo"].y + 0.30, 0)) * Basis(Vector3.UP, -PI / 2.0)
	var solto := Quaternion(ante.basis.orthonormalized())
	var mao: Vector3 = _g[_bracos[1]["mao"]].origin
	var meio: Vector3 = (ante * _sai[i]).lerp(mao.lerp(ante.origin, 0.30) + na_frente.x * 0.075, guarda)
	_g[i] = Transform3D(Basis(solto.slerp(Quaternion(na_frente.orthonormalized()), guarda)).scaled(Vector3.ONE * (0.001 if sem_escudo else 1.0)), meio)
	# a barba e a pluma ficam pra trás quando a cabeça mexe
	var puxa := Vector2(clampf(_lag.x * 0.9 - c["cabeca"].x * 0.7 - c["corpo"].x * 0.6, -0.5, 0.5), clampf(_lag.y, -0.4, 0.4))
	_barba_v += ((puxa - _barba) * 110.0 - _barba_v * 9.0) * _dt
	_barba += _barba_v * _dt
	_junta(osso["barba_1"], Basis.from_euler(Vector3(_barba.x * 0.6, 0, _barba.y * 0.5)))
	_junta(osso["barba_2"], Basis.from_euler(Vector3(_barba.x * 0.6, 0, _barba.y * 0.6)))
	_junta(osso["pluma_1"], Basis.from_euler(Vector3(_lag.x * 0.5, _lag.y * 0.4, _lag.y * 0.5)))
	_junta(osso["pluma_2"], Basis.from_euler(Vector3(_lag.x * 0.9 + 0.04 * sin(_t * 2.0), _lag.y * 0.5, _lag.y * 0.6)))
	_junta(osso["saia"], Basis())
