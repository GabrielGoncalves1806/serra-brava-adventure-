extends Bipede
class_name CorpoDeGoblin
# As poses do goblin: em casa, provocando, com medo, e os golpes. Quem manda no tempo é o Ataque, e no resto o jeito que o Goblin diz.
# As duas armas, a panela e o topete estão na pele, cada um no seu osso: quem não está em uso encolhe até sumir.

const DE_PE := {"corpo": Vector3(0.16, 0, 0), "cabeca": Vector3(-0.10, 0, 0), "braco_d": Vector3(-0.20, 0, -0.16), "braco_e": Vector3(-0.10, 0, 0.18), "cotovelo": Vector3(-0.55, -0.40, 0), "arma": Vector3(1.55, 0, 0), "rosto": Vector3(0.04, 1, 0.3)}
const SOME := 0.001
const NO_GANCHO := Vector3(0.05, 0.80, 0.235)   # a mão na boca

var arma := "faca"
var lider := false
var _mira := 0.0
var _mira_em := 0.0

func _init() -> void:
	super()
	c.merge(DE_PE, true)  # nasce já com a arma na mão, e não chegando nela

func modelo() -> String:
	return "goblin"

func _pose(d: Dictionary) -> void:
	alvo = DE_PE.merged(d, true)

# Parado: respira, olha em volta, troca o peso de perna. Correndo: todo inclinado, com a arma no alto.
func _calmo() -> void:
	_mira_em -= _passo
	if _mira_em <= 0.0:
		_mira = sorte.randf_range(-0.7, 0.7) if sorte.randf() < 0.65 else 0.0
		_mira_em = sorte.randf_range(0.7, 2.4)
	var corre := smoothstep(2.4, 4.2, veloz)
	var quieto := 1.0 - smoothstep(0.1, 0.8, veloz)
	_pose({"corpo": Vector3(0.16 + 0.16 * corre, 0, 0), "cabeca": Vector3(-0.10 - 0.10 * corre, _mira * quieto, _mira * 0.15 * quieto), "orelha": Vector3(0, 0.40 * corre, 0.10 * quieto - 0.05 * corre),
		"braco_d": Vector3(lerpf(-0.20, -2.15, corre), 0, lerpf(-0.16, -0.35, corre)), "braco_e": Vector3(-0.10, 0, lerpf(0.18, 0.40, corre)), "cotovelo": Vector3(lerpf(-0.55, -0.70, corre), lerpf(-0.40, -0.85, corre), 0),
		"arma": Vector3(lerpf(1.55, 2.5, corre), 0, 0), "balanca": Vector3(lerpf(0.7, 0.25, corre), 1.1, 0), "rosto": Vector3(0.04 + 0.22 * corre, 1, 0.3 + 0.5 * corre)})
	pressa = 11.0

# ---------- em casa ----------

# De bunda no chão, joelho pra cima.
func _senta(_r: float) -> void:
	_pose({"quadril": Vector3(0, -0.225, -0.02), "corpo": Vector3(0.26 + sin(_t * 1.8) * 0.02, 0, 0), "cabeca": Vector3(-0.08, sin(_t * 0.7) * 0.45, 0), "pes": Vector3(0.045, 0, 0.215), "braco_d": Vector3(-0.75, 0, -0.22), "braco_e": Vector3(-0.80, 0, 0.22),
		"cotovelo": Vector3(-0.35, -0.35, 0), "arma": Vector3(1.6, 0, 0), "rosto": Vector3(0.02, 0.85, 0), "orelha": Vector3(0, 0.15, -0.05)})
	pressa = 8.0

# As duas mãos na boca, puxando com os dentes.
func _roi(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 7.0))
	_senta(0.0)
	alvo.merge({"cabeca": Vector3(0.16 - 0.30 * puxa, 0.12 * sin(_t * 1.1), 0.12), "pega": Vector3(1, 1, 0), "alvo_d": NO_GANCHO * Vector3(-1, 1, 1), "alvo_e": NO_GANCHO, "braco_d": Vector3(-0.9, 0, -0.5), "braco_e": Vector3(-0.9, 0, 0.5), "arma": Vector3(1.5, 0, -0.9),
		"orelha": Vector3(0, 0.1, 0.25 * puxa), "rosto": Vector3(0.10 + 0.14 * absf(sin(_t * 7.0)), 0.8, 0.5)}, true)
	pressa = 11.0

# A orelha, com o pé batendo junto.
func _coca(_r: float) -> void:
	var r := sin(_t * 24.0)
	_pose({"corpo": Vector3(0.16, 0, -0.16), "cabeca": Vector3(-0.05, 0.1, 0.34 + r * 0.04), "pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.235, 0.905 + r * 0.022, 0.03), "braco_e": Vector3(-0.6, 0, 1.6), "orelha": Vector3(0, r * 0.22, -0.15),
		"rosto": Vector3(0.16, 0.35, -0.5), "quadril": Vector3(-0.015, 0, 0)})
	pressa = 16.0

# De barriga pra frente, com a mão nela.
func _ri(_r: float) -> void:
	var h := absf(sin(_t * 13.0))
	_pose({"quadril": Vector3(0, 0.012 * h, 0), "corpo": Vector3(-0.30 + 0.16 * h, 0, 0), "cabeca": Vector3(-0.32 + 0.24 * h, 0, sin(_t * 6.0) * 0.12), "orelha": Vector3(0, 0, 0.35 - 0.3 * h), "braco_e": Vector3(-0.45, -0.45, 0.30), "braco_d": Vector3(-0.95, 0, -0.35),
		"cotovelo": Vector3(-0.8, -1.45, 0), "arma": Vector3(1.9, 0, 0), "rosto": Vector3(0.50 - 0.22 * h, 0.4, -0.2)})
	pressa = 17.0

# ---------- com gente ----------

# Ouviu: na ponta do pé, de pescoço esticado e orelha em pé.
func _alerta(_r: float) -> void:
	_pose({"ponta": Vector3(0.7, 0, 0), "corpo": Vector3(0.0, 0, 0), "cabeca": Vector3(-0.16, 0, 0.22), "orelha": Vector3(-0.2, 0, 0.6), "braco_e": Vector3(-0.35, 0, 0.35), "cotovelo": Vector3(-0.7, -0.9, 0), "rosto": Vector3(0.0, 1.2, -0.6)})
	pressa = 14.0

# Encarando: ri e aponta; quanto mais atiçado, mais pula e sacode a arma.
func _ameaca(raiva: float) -> void:
	var s := sin(_t * (6.0 + 4.0 * raiva))
	var h := absf(s)
	pula = maxf(0.0, (0.02 + 0.17 * raiva) * h - 0.015) * smoothstep(0.0, 0.3, _ha)
	_pose({"corpo": Vector3(0.12 - 0.24 * raiva, 0, sin(_t * 5.0) * 0.10), "cabeca": Vector3(-0.20 + 0.16 * h, 0, sin(_t * 6.0) * 0.1), "orelha": Vector3(0, 0, 0.35 - 0.3 * h), "braco_d": Vector3(-1.5 - 1.2 * raiva * h, 0, -0.35), "cotovelo": Vector3(-0.75 + 0.45 * h * raiva, -0.10 - 0.35 * h, 0),
		"arma": Vector3(2.75, 0, 0), "braco_e": Vector3(-1.40 - 0.18 * h, 0, 0.12), "pes": Vector3(0.05, 0, 0), "rosto": Vector3(0.42 - 0.24 * h, 1.05, 0.9)})
	pressa = 16.0

# A mão em concha na orelha, e o corpo vira de um lado pro outro.
func _procura(_r: float) -> void:
	var v := sin(_t * 2.4)
	_pose({"corpo": Vector3(0.42, v * 0.45, 0), "cabeca": Vector3(-0.38, v * 0.5, 0), "orelha": Vector3(-0.2, 0, 0.45), "pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.285, 0.855, -0.045), "braco_e": Vector3(0.3, 0, 1.3), "rosto": Vector3(0.04, 0.75, 0.8), "pes": Vector3(0.03, 0.04, 0)})
	pressa = 13.0

# De costas pra pessoa, dobrado, sacudindo o traseiro e dando tapa nele.
func _rebola(_r: float) -> void:
	var v := sin(_t * 15.0)
	_pose({"quadril": Vector3(v * 0.05, -0.03, -0.07), "corpo": Vector3(1.75, v * 0.20, v * 0.30), "cabeca": Vector3(-0.70, 0.55 + v * 0.1, 0.25), "orelha": Vector3(0, 0, 0.3 * v), "pes": Vector3(0.06, 0, 0),
		"braco_e": Vector3(0.95 + 0.35 * maxf(0.0, v), 0, 0.30), "cotovelo": Vector3(-0.5, -0.65 + 0.5 * maxf(0.0, v), 0), "braco_d": Vector3(-0.8, 0, -0.5), "rosto": Vector3(0.35, 0.5, 0.2)})
	pressa = 22.0

func _pula(_r: float) -> void:
	var lado := sin(_t * 9.0)
	var h := absf(lado)
	pula = maxf(0.0, 0.26 * h - 0.02) * smoothstep(0.0, 0.2, _ha)
	_pose({"corpo": Vector3(0.10 - 0.14 * h, 0, lado * 0.12), "cabeca": Vector3(-0.22, 0, -lado * 0.2), "orelha": Vector3(0, 0, 0.55 - 0.9 * h), "pes": Vector3(0.045, 0, 0), "braco_d": Vector3(-2.7 + 0.4 * lado, 0, -0.45), "braco_e": Vector3(-2.7 - 0.4 * lado, 0, 0.45),
		"cotovelo": Vector3(-0.5, -0.5, 0) * (1.0 - h), "arma": Vector3(2.9, 0, 0), "rosto": Vector3(0.48, 0.9, 0.4)})
	pressa = 19.0

# ---------- com medo ----------

# Pula pra trás de braço aberto.
func _susto(_r: float) -> void:
	pula = 0.15 * sin(PI * minf(1.0, _ha / 0.32))
	_pose({"corpo": Vector3(-0.32, 0, 0), "cabeca": Vector3(-0.15, 0, 0), "orelha": Vector3(0, 0, 0.95), "braco_d": Vector3(-1.1, 0, -1.25), "braco_e": Vector3(-1.1, 0, 1.25), "cotovelo": Vector3(-0.8, -0.8, 0), "pes": Vector3(0.05, 0, 0), "rosto": Vector3(0.55, 1.2, -1)})
	pressa = 20.0

# Correndo com os braços pro alto, de orelha murcha. As pernas vêm do andar.
func _apavora(_r: float) -> void:
	var v := sin(_t * 21.0)
	_pose({"corpo": Vector3(0.12, v * 0.08, 0), "cabeca": Vector3(-0.22, 0, v * 0.12), "orelha": Vector3(0, 0.75, -0.45), "braco_d": Vector3(-2.70 + 0.3 * v, 0, -0.40), "braco_e": Vector3(-2.70 - 0.3 * v, 0, 0.40), "cotovelo": Vector3(-0.35 - 0.3 * v, -0.35 + 0.3 * v, 0),
		"arma": Vector3(2.2, 0, 0), "balanca": Vector3.ZERO, "rosto": Vector3(0.55, 1.2, -1)})
	pressa = 18.0

func _foge_rindo(_r: float) -> void:
	var h := absf(sin(_t * 13.0))
	_calmo()
	alvo.merge({"corpo": Vector3(0.12, 0, 0), "cabeca": Vector3(-0.30 + 0.16 * h, 0.45 * sin(_t * 2.0), 0), "orelha": Vector3(0, 0, 0.4 - 0.5 * h), "braco_d": Vector3(-2.6, 0, -0.35), "arma": Vector3(2.8, 0, 0), "rosto": Vector3(0.5 - 0.2 * h, 0.45, 0.1)}, true)
	pressa = 16.0

# Agachado, tremendo, as mãos na cabeça.
func _encolhe(_r: float) -> void:
	var v := sin(_t * 38.0) * 0.03
	_pose({"quadril": Vector3(v * 0.3, -0.175, -0.05), "corpo": Vector3(0.70 + v, 0, v), "cabeca": Vector3(-0.42, 0, v * 2.0), "orelha": Vector3(0.3, 0.5, -0.85), "pega": Vector3(1, 1, 0), "alvo_d": Vector3(-0.205, 0.985, 0.125), "alvo_e": Vector3(0.205, 0.985, 0.125), "punho_d": Vector3(0, 0, 0.7), "punho_e": Vector3(0, 0, -0.7),
		"braco_d": Vector3(-2.0, 0, -0.9), "braco_e": Vector3(-2.0, 0, 0.9), "arma": Vector3(1.4, 0, 0.9), "pes": Vector3(0.02, 0, 0.03), "ponta": Vector3(0.6, 0, 0), "rosto": Vector3(0.12, 0.55, -1)})
	pressa = 15.0

# Torto pro lado, só com a cabeça de fora; as orelhas vão e vêm.
func _espia(_r: float) -> void:
	var s := sin(_t * 1.3)
	_pose({"quadril": Vector3(-0.02, -0.05, 0), "corpo": Vector3(0.32, 0, 0.32 + 0.06 * s), "cabeca": Vector3(-0.26, 0, 0.25), "orelha": Vector3(0, 0.1, 0.15 + 0.35 * s), "braco_d": Vector3(-0.7, 0.4, -0.1), "braco_e": Vector3(-0.8, -0.4, 0.1), "cotovelo": Vector3(-1.4, -1.4, 0),
		"balanca": Vector3.ZERO, "rosto": Vector3(0.0, 1.15, -0.7)})
	pressa = 11.0

# Preso na teia, de braço colado no corpo, tentando se soltar.
func _enrolado(_r: float) -> void:
	var puxa := maxf(0.0, sin(_t * 2.6))
	var v := sin(_t * 14.0)
	_pose({"quadril": Vector3(v * 0.015 * (1.0 + puxa), -0.03, 0), "corpo": Vector3(0.14 + 0.10 * puxa, v * 0.16, v * (0.05 + 0.08 * puxa)), "cabeca": Vector3(-0.10 - 0.20 * puxa, -v * 0.25, v * 0.14), "orelha": Vector3(0, 0.6, -0.35), "braco_d": Vector3(-0.15, 0, 0.10), "braco_e": Vector3(-0.15, 0, -0.10),
		"cotovelo": Vector3(-0.35, -0.45 - 0.3 * puxa, 0), "arma": Vector3(2.75, 0, 0), "rosto": Vector3(0.20 + 0.35 * puxa, 1.2, -0.8)})
	pressa = 13.0

# ---------- os golpes ----------

# A faca: agacha, puxa pra trás e pula com ela na frente. Errou, fica de braço esticado olhando pra mão.
func _facada(fase_golpe: int, p: float) -> void:
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.45, p)
		var fim := smoothstep(0.6, 1.0, p)
		_pose({"quadril": Vector3(0, -0.115 * s, -0.09 * s - 0.03 * fim), "corpo": Vector3(0.16 + 0.20 * s, -0.62 * s, 0), "cabeca": Vector3(-0.30 * s, 0.56 * s, 0), "orelha": Vector3(0, 0.55 * s, 0.25 * s), "braco_d": Vector3(-2.65 * s, 0, -0.95 * s), "cotovelo": Vector3(-0.45 * s, -0.15, 0),
			"arma": Vector3(2.95, 0, 0), "braco_e": Vector3(-1.55 * s, 0, 0.10), "pes": Vector3(0.03, 0.13 * s, 0), "rosto": Vector3(0.40 * s, 1.1, 1.2)})
		treme = 0.035 * fim
		pressa = 17.0
		return
	var solta := smoothstep(0.35, 1.0, p) if fase_golpe == Ataque.Fase.DESCANSA else 0.0
	no_ar = fase_golpe == Ataque.Fase.BATE and p < 0.85
	_pose({"quadril": Vector3(0, 0.10 * sin(p * PI) if fase_golpe == Ataque.Fase.BATE else -0.07 * (1.0 - solta), 0.05), "corpo": Vector3(0.60 - 0.40 * solta, 0.50 - 0.42 * solta, 0), "cabeca": Vector3(-0.42 + 0.30 * solta, -0.42, 0.2 * solta), "orelha": Vector3(0, 0.6 - 0.5 * solta, 0),
		"braco_d": Vector3(-1.95 + 1.0 * solta, 0, 0), "cotovelo": Vector3(-0.05 - 0.4 * solta, -0.6, 0), "arma": Vector3(3.05 - 1.2 * solta, 0, 0), "braco_e": Vector3(0.7, 0, 0.5), "pes": Vector3(0.02, -0.12 * (1.0 - solta), 0.02),
		"rosto": Vector3(0.50 - 0.45 * solta, 1.0, 1.0 - 1.6 * solta)})
	pressa = 45.0 if fase_golpe == Ataque.Fase.BATE else 16.0

# O porrete: sobe com as duas mãos, na ponta do pé, e desce pesado demais pra ele, que vai junto e depois puxa pra soltar.
func _paulada(fase_golpe: int, p: float) -> void:
	var duas := Vector3(0, 0, 1.0 if arma == "porrete" else 0.0)
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		_pose({"ponta": Vector3(s, 0, 0), "quadril": Vector3(0, 0, -0.03 * s), "corpo": Vector3(0.16 - 0.56 * s, 0, 0), "cabeca": Vector3(0.14 * s, 0, 0), "orelha": Vector3(0, 0, 0.5 * s), "braco_d": Vector3(-2.75 * s, 0, 0.12 * s), "braco_e": Vector3(-2.75 * s, 0, -0.10 * s), "cotovelo": Vector3(-0.45, -0.45, 0),
			"arma": Vector3(2.75, 0, 0), "pega": duas * s, "pes": Vector3(0.05 * s, 0, 0), "rosto": Vector3(0.45 * s, 1.1, 1.1)})
		treme = 0.035 * smoothstep(0.6, 1.0, p)
		pressa = 17.0
		return
	var descansa := fase_golpe == Ataque.Fase.DESCANSA
	var solta := smoothstep(0.45, 1.0, p) if descansa else 0.0
	var puxa := sin(_t * 12.0) * 0.12 * (1.0 - solta) if descansa else 0.0
	_pose({"quadril": Vector3(0, -0.10 * (1.0 - solta), 0.04), "corpo": Vector3(0.95 - 0.75 * solta + puxa, 0, 0), "cabeca": Vector3(-0.45 + 0.3 * solta, puxa, 0), "orelha": Vector3(0, 0.3, -0.3), "braco_d": Vector3(-1.45 + 0.7 * solta, 0, 0.15), "braco_e": Vector3(-1.45 + 0.7 * solta, 0, -0.2),
		"cotovelo": Vector3(-0.10, -0.10, 0), "arma": Vector3(2.75 - 0.9 * solta, 0, 0), "pega": duas * (1.0 - solta), "pes": Vector3(0.03, -0.09 * (1.0 - solta), 0), "rosto": Vector3(0.40 * (1.0 - solta), 0.7 if descansa else 1.0, 0.8 - 1.2 * solta)})
	pressa = 45.0 if fase_golpe == Ataque.Fase.BATE else 16.0

# ---------- o que ele carrega ----------

func _arma() -> void:
	var mao: Transform3D = _g[_bracos[0]["mao"]]
	var giro := mao.basis * Basis.from_euler(c["arma"])
	for nome: String in ["faca", "porrete"]:
		var i: int = osso[nome]
		_g[i] = Transform3D(giro if nome == arma else giro * SOME, mao * _sai[i])

func _na_arma() -> Transform3D:
	return _g[osso[arma]]

func _enfeites() -> void:
	var o: Vector3 = c["orelha"]
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		var l := "e" if k == 0 else "d"
		var tique := sin(_tique[k] * 40.0) * 0.28 * smoothstep(0.0, 0.2, _tique[k])
		_junta(osso["orelha_" + l], Basis.from_euler(Vector3(o.x + _lag.x * 0.3, lado * (o.y + tique) + _lag.y * 0.6, lado * (o.z * 0.75 + _lag.x * 0.55))))
		_junta(osso["ponta_" + l], Basis.from_euler(Vector3(0, lado * o.y * 0.35 + _lag.y * 0.9, lado * (o.z * 0.35 + _lag.x * 1.1 - 0.06))))
	_junta(osso["topete"], Basis.from_euler(Vector3(_lag.x * 0.8, 0, _lag.y * 0.8)) * (SOME if lider else 1.0))
	_junta(osso["panela"], Basis.from_euler(Vector3(-0.06 + _lag.x * 0.12, 0, 0.09 + _lag.y * 0.15)) * (1.0 if lider else SOME))
