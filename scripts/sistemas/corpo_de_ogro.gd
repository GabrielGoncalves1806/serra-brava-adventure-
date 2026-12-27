extends Bipede
class_name CorpoDeOgro
# As poses do ogro: pesado, de passo que balança o corpo todo. Em casa, encarando, os três golpes, e a queda dele, que é longa. Quem manda no tempo é o Ataque, e no resto o jeito que o Ogro diz.
# O porrete aponta pra cima na mão: em `arma`, x = PI é na linha do antebraço, pra baixo.

const DE_PE := {"corpo": Vector3(0.10, 0, 0), "cabeca": Vector3(-0.08, 0, 0), "braco_d": Vector3(0.0, 0, -0.14), "braco_e": Vector3(0.0, 0, 0.14), "cotovelo": Vector3(-0.50, -0.40, 0), "arma": Vector3(2.32, 0, 0), "rosto": Vector3(0.03, 1, 0.3)}
const SENTADO := {"quadril": Vector3(0, -0.56, -0.20), "corpo": Vector3(0.14, 0, 0), "pes": Vector3(0.16, 0, 0.62), "braco_d": Vector3(-0.30, 0, -0.40), "cotovelo": Vector3(-0.30, -0.75, 0), "arma": Vector3(2.05, 0, 0), "braco_e": Vector3(-0.55, 0, 0.16)}
const FOLGA_DO_PORRETE := 2.6   # m em volta da pele: erguido, passa muito da pose de repouso
const JOELHO_S := 0.95          # a queda: de joelhos aqui
const TOMBA_S := 1.5            # e começa a tombar de cara
const CHAO_S := 2.05

var toques := 0                 # quantas vezes um pé bateu no chão, andando
var _mira := 0.0
var _mira_em := 0.0
var _no_ar_antes := [false, false]
var _pinheiro := Vector2.ZERO
var _pinheiro_v := Vector2.ZERO

func _init() -> void:
	super()
	c.merge(DE_PE, true)  # nasce já com o porrete na mão, e não chegando nela
	troca = [2.0, 3.7]
	joelho_abre = 0.35
	segura = Vector3(0, 0.36, 0)
	andar["passo"].merge({"volta": [0.60, 0.44], "chao": 0.63, "alto": 0.075, "sobe": 0.022, "pesc": 0.04}, true)
	andar["trote"].merge({"volta": [0.95, 0.30], "chao": 0.50, "alto": 0.10, "sobe": -0.030, "salta": 0.0, "dobra": 0.15, "pesc": 0.10}, true)
	andar["galope"].merge({"volta": [0.70, 0.38], "chao": 0.30, "alto": 0.14, "sobe": -0.040, "salta": 0.01, "dobra": 0.30, "pesc": 0.18}, true)

func modelo() -> String:
	return "ogro"

func montar(pai: Node3D) -> void:
	super(pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(FOLGA_DO_PORRETE)

func passar(dt: float, onde: Transform3D, vel: Vector3, chao: Callable) -> void:
	super(dt, onde, vel, chao)
	for i in 2:
		var ar := not pernas[i].no_chao()
		toques += int(_anda and _no_ar_antes[i] and not ar)
		_no_ar_antes[i] = ar

func _pose(d: Dictionary) -> void:
	alvo = DE_PE.merged(d, true)

# Parado, respira fundo e olha em volta. Andando à toa, o porrete vai no ombro.
func _calmo() -> void:
	_mira_em -= _passo
	if _mira_em <= 0.0:
		_mira = sorte.randf_range(-0.6, 0.6) if sorte.randf() < 0.6 else 0.0
		_mira_em = sorte.randf_range(1.6, 4.0)
	var anda := smoothstep(0.15, 0.7, veloz)
	var corre := smoothstep(1.8, 3.0, veloz)
	var passeia := anda * (1.0 - corre)
	_pose({"corpo": Vector3(0.10 + 0.03 * sin(_folego) * (1.0 - anda) + 0.16 * corre, 0, 0), "cabeca": Vector3(-0.08 - 0.10 * corre, _mira * (1.0 - anda), 0),
		"braco_d": Vector3(-0.42 * passeia, 0, -0.14 - 0.10 * passeia), "cotovelo": Vector3(-0.50 - 1.55 * passeia - 0.10 * corre, -0.40 - 0.20 * corre, 0), "arma": Vector3(2.32 - 0.62 * passeia - 0.45 * corre, 0, 0),
		"balanca": Vector3(0.15 + 0.45 * corre, 0.75, 0), "rosto": Vector3(0.03 + 0.20 * corre, 1, 0.3 + 0.6 * corre)})
	pressa = 7.0

# ---------- em casa ----------

func _senta(_r: float) -> void:
	alvo = DE_PE.merged(SENTADO, true)
	alvo.merge({"corpo": Vector3(0.16 + sin(_t * 1.5) * 0.02, 0, 0), "cabeca": Vector3(0.06, sin(_t * 0.5) * 0.35, 0), "rosto": Vector3(0.02, 0.8, 0)}, true)
	pressa = 5.0

# Cochila sentado: a cabeça cai, ele ronca com a barriga.
func _dorme(_r: float) -> void:
	var sopro := sin(_t * 1.2)
	alvo = DE_PE.merged(SENTADO, true)
	alvo.merge({"quadril": SENTADO["quadril"] + Vector3(0, sopro * 0.015, 0), "corpo": Vector3(0.34 + sopro * 0.05, 0, 0.09), "cabeca": Vector3(0.40 + sopro * 0.06, 0, 0.16), "rosto": Vector3(0.10 + 0.10 * maxf(0.0, sopro), 0.06, -0.2)}, true)
	pressa = 4.5

# A barriga, com gosto.
func _coca(_r: float) -> void:
	var r := sin(_t * 11.0)
	pega_em[1] = "barriga"
	_pose({"corpo": Vector3(-0.06, 0, 0), "cabeca": Vector3(-0.15, -0.3, 0.12), "pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.52, 1.34 + r * 0.055, 1.14), "braco_e": Vector3(-0.5, 0, 0.75), "punho_e": Vector3(0.0, -0.5, -0.6), "braco_d": Vector3(0.1, 0, -0.25), "cotovelo": Vector3(-0.2, -1.2, 0),
		"arma": Vector3(2.45, 0, 0), "rosto": Vector3(0.10, 0.45, -0.3)})
	pressa = 9.0

# ---------- com gente ----------

func _alerta(_r: float) -> void:
	_pose({"corpo": Vector3(-0.03, 0, 0), "cabeca": Vector3(-0.20, sin(_t * 1.6) * 0.35, 0.12), "rosto": Vector3(0.0, 1.15, 0.0)})
	pressa = 5.0

# Encarando: inteiro, bate o porrete no chão do lado. Quanto mais raiva, mais depressa.
func _ameaca(raiva: float) -> void:
	var bate := pow(0.5 + 0.5 * sin(_t * (5.5 + 5.0 * raiva)), 2.0)
	_pose({"quadril": Vector3(0, 0.02 - 0.09 * raiva, 0), "corpo": Vector3(0.05 + 0.22 * raiva, 0, 0.05), "cabeca": Vector3(-0.05 - 0.22 * raiva, 0, sin(_t * 30.0) * 0.03 * raiva), "pes": Vector3(0.08 + 0.05 * raiva, 0, 0),
		"braco_d": Vector3(-0.30 - 0.80 * bate, 0, -0.42), "cotovelo": Vector3(-0.35 - 0.25 * bate, -1.05, 0), "arma": Vector3(3.10 - 0.45 * bate, 0, 0), "braco_e": Vector3(0.20, 0, 0.55), "rosto": Vector3(0.12 + 0.30 * raiva * bate, 1.0, 1.0)})
	pressa = 9.0

# A mão em concha na orelha, e o corpo vai de um lado pro outro.
func _procura(_r: float) -> void:
	var v := sin(_t * 1.5)
	pega_em[1] = "cabeca"
	_pose({"corpo": Vector3(0.18, v * 0.40, 0), "cabeca": Vector3(-0.08, v * 0.40, 0), "pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.74, 2.16, 0.36), "braco_e": Vector3(-1.4, 0, 0.7), "rosto": Vector3(0.05, 0.75, 0.8)})
	pressa = 6.0

func _urro(_r: float) -> void:
	_pose({"quadril": Vector3(0, -0.12, 0), "corpo": Vector3(-0.30, 0, 0), "cabeca": Vector3(-0.42, 0, sin(_t * 23.0) * 0.08), "pes": Vector3(0.14, 0, 0), "braco_d": Vector3(-0.5, 0, -1.40), "cotovelo": Vector3(-0.80, -1.0, 0), "arma": Vector3(1.85, 0, 0),
		"braco_e": Vector3(-0.5, 0, 1.40), "rosto": Vector3(0.62 + 0.06 * sin(_t * 31.0), 0.85, 1.2)})
	treme = 0.03
	pressa = 14.0

# ---------- os golpes ----------

# Sobe com as duas mãos até ficar enorme, e segura lá em cima. Bate, afunda, e faz força pra soltar com uma só: a barriga, onde fica o olho do guarda da ruína, tem que aparecer.
func _porretada(fase_golpe: int, p: float) -> void:
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		_pose({"quadril": Vector3(0, 0.02 * s, -0.12 * s), "corpo": Vector3(0.10 - 0.42 * s, 0, 0), "cabeca": Vector3(0.16 * s, 0, 0), "braco_d": Vector3(-2.55 * s, 0, 0.50 * s), "braco_e": Vector3(-2.60 * s, 0, -0.55 * s), "cotovelo": Vector3(-0.50 - 0.05 * s, -0.50, 0),
			"arma": Vector3(2.32 + 0.35 * s, 0, 0), "pega": Vector3(0, 0, s), "pes": Vector3(0.10 * s, 0.14 * s, 0), "rosto": Vector3(0.40 * s, 1.1, 1.2)})
		treme = 0.03 * smoothstep(0.7, 1.0, p)
		pressa = 12.0
		return
	var descansa := fase_golpe == Ataque.Fase.DESCANSA
	var solta := smoothstep(0.78, 1.0, p) if descansa else 0.0
	var puxa := (sin(_t * 9.0) * 0.5 + 0.5) * smoothstep(0.15, 0.35, p) * (1.0 - solta) if descansa else 0.0
	_pose({"quadril": Vector3(0, (-0.30 + 0.10 * puxa) * (1.0 - solta), 0.10 - 0.28 * puxa), "corpo": Vector3(lerpf(0.86 - 0.30 * puxa, 0.2, solta), sin(_t * 9.0) * 0.08 * puxa, 0), "cabeca": Vector3(-0.35, sin(_t * 4.5) * 0.25 * puxa, 0),
		"braco_d": Vector3(lerpf(-1.55 + 0.20 * puxa, -0.5, solta), 0, -0.12 if descansa else 0.42), "braco_e": Vector3(-0.15 + 0.25 * puxa, 0, 0.75 - 0.5 * solta) if descansa else Vector3(-1.55, 0, -0.45), "cotovelo": Vector3(-0.10, -0.90 if descansa else -0.15, 0), "arma": Vector3(2.98 - 0.10 * puxa - 0.4 * solta, 0, 0), "pega": Vector3(0, 0, 0.0 if descansa else 1.0),
		"pes": Vector3(0.10, 0.24, 0), "rosto": Vector3(0.15 + 0.25 * puxa if descansa else 0.55, 0.5 if descansa and puxa > 0.4 else 1.0, 1.0 - 0.6 * solta)})
	pressa = 36.0 if fase_golpe == Ataque.Fase.BATE else 14.0

# Torce o corpo todo pra trás, o porrete aberto do lado, e vira varrendo. O pé fica: quem gira é o tronco.
func _varrida(fase_golpe: int, p: float) -> void:
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		_pose({"quadril": Vector3(-0.08 * s, -0.20 * s, 0), "corpo": Vector3(0.20, -1.05 * s, 0), "cabeca": Vector3(-0.10, 0.85 * s, 0), "braco_d": Vector3(0, -0.35 * s, -1.45 * s), "cotovelo": Vector3(-0.20, -1.40 * s, 0), "arma": Vector3(3.02, 0, 0),
			"braco_e": Vector3(-0.7 * s, 0, 0.3), "pes": Vector3(0.16 * s, -0.12 * s, 0), "rosto": Vector3(0.20 * s, 1.05, 1.2)})
		treme = 0.03 * smoothstep(0.7, 1.0, p)
		pressa = 12.0
		return
	var descansa := fase_golpe == Ataque.Fase.DESCANSA
	var v := 1.0 if descansa else p
	var tonto := sin(_t * 7.0) * 0.14 * (1.0 - p) if descansa else 0.0
	_pose({"quadril": Vector3(tonto * 0.5, -0.20, 0), "corpo": Vector3(0.28, lerpf(-1.0, 1.25, v), tonto), "cabeca": Vector3(-0.10, lerpf(0.7, -0.5, v), tonto), "braco_d": Vector3(0, lerpf(-0.3, 1.0, v), -1.35), "cotovelo": Vector3(-0.10, -0.70, 0), "arma": Vector3(3.14, 0, 0),
		"braco_e": Vector3(0.5, 0, 0.7), "pes": Vector3(0.16, -0.10, 0), "rosto": Vector3(0.10 if descansa else 0.50, 0.7 if descansa else 1.0, 0.2 if descansa else 1.2)})
	pressa = 36.0 if fase_golpe == Ataque.Fase.BATE else 14.0

# Abaixa o ombro e raspa o pé, que nem touro; dispara; e para ofegando.
func _investida(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			var raspa := maxf(0.0, sin(_t * 12.0)) * (1.0 - smoothstep(0.75, 0.9, p)) * smoothstep(0.1, 0.3, p)
			_pose({"quadril": Vector3(0, -0.26, -0.16), "corpo": Vector3(0.72, -0.45, 0), "cabeca": Vector3(-0.55, 0.42, 0), "braco_e": Vector3(-0.9, 0, 0.45), "braco_d": Vector3(0.7, 0, -0.45), "cotovelo": Vector3(-0.2, -1.6, 0), "arma": Vector3(3.35, 0, 0),
				"pes": Vector3(0.06, 0.24, 0), "chuta": Vector3(0.06 * raspa, -0.30 * raspa, 0), "rosto": Vector3(0.10, 1.0, 1.3)})
			pressa = 12.0
		Ataque.Fase.BATE:
			_pose({"quadril": Vector3(0, -0.16, 0), "corpo": Vector3(0.62, -0.50, 0), "cabeca": Vector3(-0.50, 0.45, 0), "braco_e": Vector3(-1.0, 0, 0.35), "braco_d": Vector3(0.9, 0, -0.45), "cotovelo": Vector3(-0.2, -1.7, 0), "arma": Vector3(3.35, 0, 0), "balanca": Vector3(0.2, 0.1, 0), "rosto": Vector3(0.50, 1.0, 1.3)})
			pressa = 34.0
		_:
			var ofega := sin(_t * 9.0) * 0.05
			_pose({"quadril": Vector3(0, -0.10 + ofega * 0.3, 0), "corpo": Vector3(0.42 + ofega, 0, 0), "cabeca": Vector3(-0.05 + ofega, 0, 0), "braco_d": Vector3(-0.3, 0, -0.16), "cotovelo": Vector3(-0.3, -0.3, 0), "arma": Vector3(2.87, 0, 0), "braco_e": Vector3(-0.35, 0, 0.1), "pes": Vector3(0.06, 0.10, 0), "rosto": Vector3(0.28 + ofega * 2.0, 0.6, -0.3)})
			pressa = 13.0

# ---------- a queda ----------

func _tombado() -> bool:
	return _caiu > TOMBA_S

# Cambaleia, cai de joelhos, e depois de cara. O relógio é o mesmo da QuedaDoOgro, que faz o barulho.
func _cai() -> void:
	var joelho := smoothstep(0.45, JOELHO_S, _caiu)
	var deita := clampf((_caiu - TOMBA_S) / (CHAO_S - TOMBA_S), 0.0, 1.0)
	deita *= deita
	var zonzo := sin(_caiu * 13.0) * 0.14 * (1.0 - joelho)
	alvo = DE_PE.merged({"quadril": Vector3(zonzo * 0.4, -0.42 * joelho + 0.16 * deita, 0.10 * joelho + 0.30 * deita), "corpo": Vector3(lerpf(-0.35, 0.22, joelho) - 0.12 * deita, zonzo, zonzo * 0.5), "cabeca": Vector3(lerpf(-0.5, 0.30, joelho) - 0.45 * deita, 0.5 * deita, 0.12),
		"braco_d": Vector3(0.1 - 2.4 * deita, 0, -0.55), "braco_e": Vector3(0.1 - 2.2 * deita, 0, 0.45), "cotovelo": Vector3(-0.3, -0.35, 0), "arma": Vector3(3.0, 0, 0), "pes": Vector3(0.05, 0, -0.50 * joelho), "tomba": Vector3(1.34 * deita, 0, 0),
		"rosto": Vector3(0.30, lerpf(0.7, 0.06, joelho), -0.8)}, true)
	pressa = 9.0 if _caiu < TOMBA_S else 26.0

# ---------- o que ele carrega ----------

func _arma() -> void:
	var mao: Transform3D = _g[_bracos[0]["mao"]]
	var i: int = osso["porrete"]
	_g[i] = Transform3D(mao.basis * Basis.from_euler(c["arma"]), mao * _sai[i])

func _na_arma() -> Transform3D:
	return _g[osso["porrete"]]

func _enfeites() -> void:
	var o: Vector3 = c["orelha"]
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		var tique := sin(_tique[k] * 40.0) * 0.25 * smoothstep(0.0, 0.2, _tique[k])
		_junta(osso["orelha_" + ("e" if k == 0 else "d")], Basis.from_euler(Vector3(o.x, lado * (o.y + tique) + _lag.y * 0.8, lado * (o.z + _lag.x * 0.9))))
	_junta(osso["coque"], Basis.from_euler(Vector3(_lag.x * 0.5, 0, _lag.y * 0.6)))
	# o pinheirinho verga pro lado contrário, e volta balançando
	var puxa := Vector2(clampf(-_bob * 3.0 - _sacode * 9.0, -0.35, 0.35), clampf(_virou * 0.10 + _rola * 1.2, -0.35, 0.35))
	_pinheiro_v += ((puxa - _pinheiro) * 120.0 - _pinheiro_v * 7.0) * _dt
	_pinheiro += _pinheiro_v * _dt
	_junta(osso["pinheiro"], Basis.from_euler(Vector3(_pinheiro.x, 0, _pinheiro.y)))
