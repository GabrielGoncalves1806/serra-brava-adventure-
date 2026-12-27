extends Bipede
class_name CorpoDoRei
# O Rei da mina e o carrinho dele, numa pele só. Ele está em pé no fundo do carrinho: toda a conta do Bipede é feita como se o carrinho estivesse parado, e no fim tudo que é dele acompanha o carrinho.
# O balanço do carrinho em cada golpe tem que continuar o mesmo: é no osso "corpo" que a lanterna, o ponto fraco, se prende. A mola dele e o tranco são só desenho, e pequenos.
# A picareta nasce de cabeça pra cima com o braço caído: com o braço erguido ou esticado, `arma` x perto de PI é que põe a cabeça dela na ponta.

const DE_PE := {"corpo": Vector3(0.04, 0, 0), "braco_d": Vector3(-0.35, 0, -0.42), "braco_e": Vector3(-0.75, 0, 0.45), "cotovelo": Vector3(-1.65, -0.85, 0), "arma": Vector3(2.05, 0, 0.55), "rosto": Vector3(0.16, 1, 0.5)}
const NA_BEIRA := {"pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.84, 1.39, 0.40)}   # a mão esquerda na beira do carrinho
const NA_FRENTE := {"pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.46, 1.40, 1.02)}
const NA_COROA := {"pega": Vector3(0, 1, 0), "alvo_e": Vector3(0.50, 2.44, 0.10), "braco_e": Vector3(-1.2, 0, 1.5)}
const MANTO := ["manto_1", "manto_2", "manto_3"]
const RODA := 0.325         # m
const SOME := 0.001
const JOGA_S := 0.42

var bateu := false          # o golpe acabou de frente numa pedra
var bravo := false          # da metade da vida em diante
var inclina := 0.0          # a pancada que levou, e a tremida dela
var tremida := 0.0
var solto: Array[Transform3D] = []   # vencido: onde estão o carrinho, ele e a coroa, contados do pé dele. Vazio = cada um no seu lugar
var _carro := Vector3.ZERO  # o giro do carrinho de agora
var _alvo_carro := Vector3.ZERO
var _molejo := Vector2.ZERO   # x pra frente, y de lado
var _molejo_v := Vector2.ZERO
var _pulo := 0.0            # m que o carrinho salta
var _pulo_v := 0.0
var _rolou := 0.0
var _tranco := Vector3.ZERO # quanto ele fica pra trás do carrinho
var _corre := 0.0           # m/s, pra frente
var _virando := 0.0
var _rumo_dele := 0.0
var _com_banana := false
var _joga := 0.0
var _torta := 0.0           # a coroa: 0 no lugar, 1 caindo no olho
var _torta_v := 0.0
var _torta_quer := 0.0
var _manto := Esqueleto.Corrente.new(["manto_1", "manto_2", "manto_3"] as Array[String], 90.0, 38.0)
var _dele: PackedInt32Array = []   # os ossos que não são do carrinho
var _rodas: PackedInt32Array = []

func _init() -> void:
	super()
	c.merge(DE_PE, true)
	pega_em = ["corpo", "corpo"]
	segura = Vector3(0, 0.44, 0)

func modelo() -> String:
	return "rei_da_mina"

func montar(pai: Node3D) -> void:
	super(pai)
	corpo.pele.custom_aabb = corpo.pele.mesh.get_aabb().grow(2.2)
	_k2 = 0.9     # a perna dele, e não a altura do carrinho
	_k = sqrt(_k2)
	for k in 4:
		_rodas.append(osso["roda_%d" % (k + 1)])
	for i in _piv.size():
		if i != osso["corpo"] and not i in _rodas:
			_dele.append(i)

func quieto() -> bool:
	return false

func plantar(onde: Transform3D, _chao_dele: Callable) -> void:
	_rumo_dele = onde.basis.get_euler().y
	super(Transform3D.IDENTITY, _fundo)

func _fundo(_x: float, _z: float, _y: float) -> float:
	return 0.0

func passar(dt: float, onde: Transform3D, vel: Vector3, _chao_dele: Callable) -> void:
	if dt <= 0.0:
		return
	_rolar(minf(dt, QUADRO), onde, vel)
	super(dt, Transform3D.IDENTITY, Vector3.ZERO, _fundo)

# O carrinho: a roda gira o que ele andou, a mola cede quando ele arranca, freia e vira, e quem está dentro fica pra trás.
func _rolar(dt: float, onde: Transform3D, vel: Vector3) -> void:
	var antes := _corre
	var anda := (onde.basis.inverse() * vel).z
	_corre = lerpf(_corre, anda, 1.0 - exp(-20.0 * dt))
	_rolou += anda * dt / RODA
	var rumo := onde.basis.get_euler().y
	_virando = lerpf(_virando, clampf(wrapf(rumo - _rumo_dele, -PI, PI) / dt, -4.0, 4.0), 1.0 - exp(-10.0 * dt))
	_rumo_dele = rumo
	var puxa := clampf((_corre - antes) / dt, -45.0, 45.0)
	var de_lado := clampf(_virando * _corre, -14.0, 14.0)
	var partes := ceili(dt / 0.012)
	var h := dt / partes
	for n in partes:
		_molejo_v += ((Vector2(-puxa * 0.0011, de_lado * 0.0028) - _molejo) * 260.0 - _molejo_v * 9.0) * h
		_molejo += _molejo_v * h
		_pulo_v -= 14.0 * h
		_pulo += _pulo_v * h
		if _pulo < 0.0:
			_pulo_v = -_pulo_v * 0.25 if _pulo_v < -0.5 else 0.0
			_pulo = 0.0
		_torta_v += ((_torta_quer - _torta) * 120.0 - _torta_v * 9.0) * h
		_torta += _torta_v * h
	_molejo = _molejo.clampf(-0.05, 0.05)
	_tranco = _tranco.lerp(Vector3(-puxa * 0.016, clampf(-_virando * 0.10, -0.3, 0.3), de_lado * 0.020), 1.0 - exp(-9.0 * dt))

func girar_rodas(quanto: float) -> void:
	_rolou += quanto

func ritmo() -> float:
	return clampf(absf(_corre) / 6.0, 0.0, 1.0)

# A mão esquerda arremessa, no meio do que estiver fazendo.
func jogou() -> void:
	_joga = JOGA_S

func _pose(d: Dictionary, carro := Vector3.ZERO) -> void:
	alvo = DE_PE.merged(d, true)
	_alvo_carro = carro

func posar(novo: String, ataque: Ataque, raiva: float, dt: float) -> void:
	_com_banana = false
	_alvo_carro = Vector3.ZERO
	_torta_quer = 0.0
	pega_em[1] = "corpo"
	super(novo, ataque, raiva, dt)
	_joga = maxf(0.0, _joga - dt)
	if _joga > 0.0 and _caiu < 0.0:
		var p := 1.0 - _joga / JOGA_S
		_com_banana = p < 0.45
		alvo.merge({"pega": Vector3.ZERO, "braco_e": Vector3(-2.9 if p < 0.45 else -1.1, 0, 0.35), "cotovelo": Vector3(alvo["cotovelo"].x, -0.7 if p < 0.45 else -0.1, 0)}, true)
		pressa = maxf(pressa, 24.0)
	var u := {Ataque.Fase.AVISA: 11.0, Ataque.Fase.BATE: 30.0, Ataque.Fase.DESCANSA: 12.0}.get(ataque.fase, 7.0) as float if ataque != null and ataque.ativo() else 12.0 if jeito == "ri" else 7.0
	_carro = _carro.lerp(_alvo_carro, 1.0 - exp(-u * dt))

# ---------- sem golpe ----------

# A mão na beira, a picareta de pé, olhando em volta. Rodando, se inclina pra frente e aponta com ela.
func _calmo() -> void:
	var r := ritmo()
	_pose({"corpo": Vector3(0.04 + 0.20 * r + 0.025 * sin(_folego), sin(_t * 1.3) * 0.08, 0), "cabeca": Vector3(-0.12 * r, sin(_t * 1.3) * 0.16 * (1.0 - r), sin(_t * 0.9) * 0.05), "braco_d": Vector3(-0.35 - 0.75 * r, 0, -0.42), "cotovelo": Vector3(-1.65 + 0.75 * r, -0.85, 0),
		"arma": Vector3(2.05 + 0.25 * r, 0, 0.55), "orelha": Vector3(0, 0.45 * r, 0), "rosto": Vector3(0.16 + 0.10 * r, 1, 0.5 + 0.4 * r)}.merged(NA_BEIRA), Vector3(sin(_t * 21.0) * 0.012, 0, sin(_t * 17.0) * 0.016) * r)
	pressa = 8.0

# A gargalhada, de cabeça pra trás e barriga sacudindo, com a picareta no alto; ele pula, e o carrinho pula junto. Da metade da vida em diante, é de raiva.
func _ri(_r: float) -> void:
	var ha := absf(sin(_t * 16.0))
	_pose({"corpo": Vector3(-0.24 + ha * 0.14, 0, 0), "cabeca": Vector3(-0.32 + ha * 0.18, 0, sin(_t * 5.0) * 0.12), "braco_d": Vector3(-2.5 - ha * 0.15, 0, -0.45), "arma": Vector3(2.9, 0, 0), "orelha": Vector3(0, 0, 0.4 - 0.35 * ha),
		"braco_e": Vector3(-2.5 + ha * 0.15, 0, 0.55) if bravo else Vector3(-0.55, -0.35, 0.55), "cotovelo": Vector3(-0.4, -0.5 if bravo else -1.55, 0), "rosto": Vector3(0.62 - 0.30 * ha, 1.15 if bravo else 0.45, 1.0 if bravo else -0.1)})
	pula = maxf(0.0, sin(_t * 8.0) - 0.35) * 0.10
	if pula <= 0.0 and _pulo <= 0.0 and sin(_t * 8.0) > 0.0 and _ha > 0.2:
		_pulo_v = 0.55
	_torta_quer = 0.25 * ha
	pressa = 14.0

func _alerta(_r: float) -> void:
	_pose({"corpo": Vector3(0.10, 0, 0), "cabeca": Vector3(-0.12, 0, 0.18), "orelha": Vector3(-0.2, 0, 0.6), "rosto": Vector3(0.05, 1.2, -0.3)}.merged(NA_BEIRA))
	pressa = 12.0

func _procura(_r: float) -> void:
	_pose({"corpo": Vector3(0.14, sin(_t * 1.5) * 0.35, 0), "cabeca": Vector3(-0.05, sin(_t * 1.5) * 0.55, 0), "rosto": Vector3(0.10, 1.1, 0.4)}.merged(NA_BEIRA))

# Encarando: bate o cabo na beira, de sobrancelha baixa.
func _ameaca(raiva: float) -> void:
	var bate := pow(0.5 + 0.5 * sin(_t * 7.0), 3.0) * raiva
	_pose({"corpo": Vector3(0.18 + 0.06 * raiva, 0, 0), "cabeca": Vector3(-0.10, 0, sin(_t * 2.0) * 0.08), "braco_d": Vector3(-0.75 - 0.45 * bate, 0, -0.35), "cotovelo": Vector3(-1.2, -0.85, 0), "rosto": Vector3(0.22, 1, 1)}.merged(NA_BEIRA))
	pressa = 11.0

# ---------- os golpes ----------

# A picareta sobe com as duas mãos, ele na ponta do pé, e para lá em cima; desce na frente do carrinho, crava, e ele puxa até soltar.
func _picaretada(fase_golpe: int, p: float) -> void:
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var prende := smoothstep(0.65, 1.0, p)
		var tremor := sin(_t * 50.0) * 0.03 * prende
		_pose({"corpo": Vector3(-0.36 * s + tremor, 0, 0), "cabeca": Vector3(0.24 * s, 0, 0), "ponta": Vector3(s, 0, 0), "braco_d": Vector3(-2.8 * s, 0, 0.12 * s), "braco_e": Vector3(-2.7 * s, 0, -0.2 * s), "cotovelo": Vector3(-0.6, -0.7, 0), "arma": Vector3(lerpf(1.6, 3.5, s), 0, 0),
			"pega": Vector3(0, 0, s), "orelha": Vector3(0, 0.3 * s, 0.3 * s), "rosto": Vector3(0.16 + 0.34 * s, 1.1, 1)}, Vector3(-0.1 * s + tremor, 0, 0))
		pressa = 12.0
		return
	var puxa := (sin(_t * 9.0) * 0.5 + 0.5) * smoothstep(0.1, 0.3, p) * (1.0 - smoothstep(0.8, 1.0, p)) if fase_golpe == Ataque.Fase.DESCANSA else 0.0
	_pose({"corpo": Vector3(0.66 - 0.24 * puxa, 0, 0), "cabeca": Vector3(-0.38 + 0.10 * puxa, sin(_t * 4.0) * 0.2 * puxa, 0), "quadril": Vector3(0, -0.04, 0.10 - 0.08 * puxa), "braco_d": Vector3(-1.45 + 0.2 * puxa, 0, 0.2), "braco_e": Vector3(-1.4 + 0.2 * puxa, 0, -0.3), "cotovelo": Vector3(-0.15, -0.3, 0),
		"arma": Vector3(2.75, 0, 0), "pega": Vector3(0, 0, 1), "orelha": Vector3(0, 0.25 * puxa, -0.2), "rosto": Vector3(0.30 if fase_golpe == Ataque.Fase.BATE else 0.06 + 0.20 * (1.0 - puxa), 1.0 - 0.6 * puxa, 1)}, Vector3(0.15 - 0.07 * puxa, 0, 0))
	_torta_quer = 0.55 * (1.0 - smoothstep(0.7, 1.0, p)) if fase_golpe == Ataque.Fase.DESCANSA else 0.0
	pressa = 30.0 if fase_golpe == Ataque.Fase.BATE else 13.0

# Recua chacoalhando, e vem com a picareta em riste, agarrado na beira da frente. Bateu: fica zonzo, com o carrinho empinado e a coroa no olho.
func _disparada(fase_golpe: int, p: float) -> void:
	match fase_golpe:
		Ataque.Fase.AVISA:
			var tremor := sin(_t * 38.0) * (0.015 + 0.035 * p)
			var s := smoothstep(0.0, 0.4, p)
			_pose({"corpo": Vector3(-0.30 * s, 0, 0), "cabeca": Vector3(0.24 * s, 0, tremor), "braco_d": Vector3(-2.3, 0, -0.4), "cotovelo": Vector3(-0.5, -0.7, 0), "arma": Vector3(2.4, 0, 0), "orelha": Vector3(0, 0, 0.35), "rosto": Vector3(0.12 + 0.30 * p, 1.1, 1)}.merged(NA_BEIRA), Vector3(-0.08 * p + tremor, 0, tremor * 0.6))
			pressa = 11.0
		Ataque.Fase.BATE:
			_pose({"corpo": Vector3(0.45, 0, 0), "cabeca": Vector3(-0.44, 0, sin(_t * 23.0) * 0.03), "braco_d": Vector3(-1.75, 0, 0.1), "cotovelo": Vector3(-0.1, -0.6, 0), "arma": Vector3(3.0, 0, 0), "orelha": Vector3(0, 0.75, 0.1), "rosto": Vector3(0.50, 1.1, 1)}.merged(NA_FRENTE), Vector3(0.05 + sin(_t * 47.0) * 0.02, 0, sin(_t * 31.0) * 0.03))
			pressa = 24.0
		_:
			_zonzo(p)

func _zonzo(p: float) -> void:
	var zonzo := sin(_t * 6.0) * (1.0 - smoothstep(0.75, 1.0, p))
	pressa = 12.0
	if not bateu:  # só perdeu o fôlego
		_pose({"corpo": Vector3(0.24 + 0.05 * sin(_t * 9.0), 0, zonzo * 0.08), "cabeca": Vector3(0.10, 0, zonzo * 0.12), "braco_d": Vector3(-0.3, 0, -0.4), "cotovelo": Vector3(-0.8, -0.85, 0), "arma": Vector3(1.2, 0, 0), "orelha": Vector3(0.2, 0, -0.35), "rosto": Vector3(0.34 + 0.10 * sin(_t * 9.0), 0.7, 0)}.merged(NA_BEIRA))
		return
	var ajeita := smoothstep(0.62, 0.70, p)   # empurra a coroa de volta
	_torta_quer = 1.0 - smoothstep(0.70, 0.82, p)
	_pose({"corpo": Vector3(-0.30, zonzo * 0.25, zonzo * 0.2), "cabeca": Vector3(0.22 - 0.2 * ajeita, zonzo * 0.5, zonzo * 0.35), "braco_d": Vector3(0.3, 0, -1.2), "braco_e": Vector3(0.3, 0, 1.2), "cotovelo": Vector3(-0.6, -0.6, 0), "arma": Vector3(1.5, 0, 0), "orelha": Vector3(0.2, 0.2 * zonzo, -0.4), "rosto": Vector3(0.40, 0.35 + 0.65 * ajeita, -1.0 + 2.0 * ajeita)},
		Vector3(-0.16 * (1.0 - smoothstep(0.7, 1.0, p)), 0, zonzo * 0.05))
	if ajeita > 0.0:
		pega_em[1] = "coroa"
		alvo.merge(NA_COROA.merged({"pega": Vector3(0, ajeita, 0)}, true), true)

# A esquerda tira a dinamite, ele olha pra ela e ri, e joga.
func _dinamite(fase_golpe: int, p: float) -> void:
	if fase_golpe == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.45, p)
		_com_banana = true
		_pose({"corpo": Vector3(-0.18 * s, 0.45 * s, 0), "cabeca": Vector3(-0.05 * s, -0.15 * s, -0.12 * s), "braco_e": Vector3(-2.9 * s, 0, 0.35), "cotovelo": Vector3(-1.65, -0.35 - 0.5 * s * (1.0 - s), 0), "orelha": Vector3(0, 0, 0.3 * s), "rosto": Vector3(0.20 + 0.25 * s, 1.15, 0.6)})
		pressa = 12.0
	else:
		var ri := absf(sin(_t * 12.0)) * smoothstep(0.15, 0.35, p) if fase_golpe == Ataque.Fase.BATE else 0.0
		_pose({"corpo": Vector3(0.36 - 0.10 * ri, -0.36, 0), "cabeca": Vector3(-0.22 - 0.10 * ri, 0.2, sin(_t * 12.0) * 0.08), "braco_e": Vector3(-1.75, 0, 0.25), "cotovelo": Vector3(-1.65, -0.1, 0), "rosto": Vector3(0.45 - 0.25 * ri, 0.7, 0.3)})
		pressa = 26.0 if p < 0.2 else 13.0

# Vencido: no ar, se debate; no chão, de barriga pra cima, larga tudo.
func _cai() -> void:
	var ar := 1.0 - smoothstep(0.75, 1.0, _caiu)
	var bate := sin(_caiu * 23.0) * ar
	_com_banana = false
	_alvo_carro = Vector3.ZERO
	_pose({"cabeca": Vector3(-0.25 + 0.3 * ar, 0.35 * (1.0 - ar), 0), "braco_d": Vector3(-1.2 * ar + bate, 0, -1.35), "braco_e": Vector3(-1.2 * ar - bate, 0, 1.35), "cotovelo": Vector3(-0.35, -0.5, 0), "arma": Vector3(1.6, 0, -0.5), "orelha": Vector3(0, 0.2, 0.5 * ar - 0.3),
		"rosto": Vector3(0.55 * ar + 0.25, 1.2 if ar > 0.5 else 0.08, -1)})
	pressa = 18.0

# ---------- por cima da pose ----------

func _tronco(dt: float) -> void:
	_g[osso["corpo"]] = Transform3D(Basis(), _piv[osso["corpo"]])
	var dela: Vector3 = c["corpo"]
	c["corpo"] = dela + _tranco - Vector3(sin(inclina * PI) * 0.4, 0, 0)
	super(dt)
	c["corpo"] = dela

func _arma() -> void:
	var i: int = osso["picareta"]
	var mao: Transform3D = _g[_bracos[0]["mao"]]
	_g[i] = Transform3D(mao.basis * Basis.from_euler(c["arma"]), mao * _sai[i])

func _na_arma() -> Transform3D:
	return _g[osso["picareta"]]

func _enfeites() -> void:
	var o: Vector3 = c["orelha"]
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var l := "_e" if k == 0 else "_d"
		var tique := sin(_tique[k] * 32.0) * _tique[k] * 0.7
		_junta(osso["orelha" + l], Basis.from_euler(Vector3(o.x + _lag.x * 0.4, s * (o.y - _lag.y * s * 0.5), s * (o.z + _lag.x * 0.6 + tique))))
		_junta(osso["ponta" + l], Basis.from_euler(Vector3(_lag.x * 0.5, s * (o.y * 0.5 - _lag.y * s * 0.7), s * (o.z * 0.4 + _lag.x))))
	_junta(osso["coroa"], Basis.from_euler(Vector3(_torta * 0.52 - _lag.x * 0.12, 0, _torta * 0.24 + sin(tremida * 60.0) * tremida * 0.6)))
	_g[osso["coroa"]].origin += _g[_o_cabeca].basis * Vector3(0.04, -0.10, 0.13) * _torta
	_junta(osso["banana"], Basis.from_euler(Vector3(0, 0, sin(_t * 30.0) * 0.12)) * Basis.from_scale(Vector3.ONE * (1.0 if _com_banana else SOME)))

# A última: o manto, e tudo que é dele vai com o carrinho.
func _cauda(dt: float) -> void:
	var voa := clampf(_corre / 11.0, -0.2, 1.0)
	var onda := sin(_t * 13.0) * 0.16 * voa
	var peito: Vector3 = _g[_o_peito].basis.get_euler()
	_manto.passar(PackedVector2Array([Vector2(0.75 * voa + peito.x * 0.4, 0), Vector2(0.40 * voa + onda, onda * 0.4), Vector2(0.15 * voa - onda * 1.6, -onda * 0.5)]), Vector2(_tranco.x, _virando * 0.06) * dt * 4.0, 1.0, dt)
	for k in 3:
		_junta(osso[MANTO[k]], Basis.from_euler(Vector3(maxf(_manto.x[k].x, -0.10), _manto.x[k].y, 0)))
	var eixo := _piv[osso["corpo"]]
	var gira := Basis.from_euler(_carro + Vector3(_molejo.x, 0, _molejo.y))
	var carro := Transform3D(gira, eixo + Vector3.UP * _pulo)
	var ele := carro * Transform3D(Basis(), -eixo)
	var coroa := _g[osso["coroa"]]
	if not solto.is_empty():
		carro = solto[0] * Transform3D(Basis(), eixo)
		ele = solto[1]
	for i in _dele:
		_g[i] = ele * _g[i]
	if not solto.is_empty():
		_g[osso["coroa"]] = coroa if solto[2] == Transform3D.IDENTITY else solto[2]
	_g[osso["corpo"]] = carro
	for i in _rodas:
		var cubo := carro * _sai[i]
		if solto.is_empty():  # a roda fica no trilho enquanto o carrinho só balança em cima dela
			cubo.y = eixo.y + maxf(0.0, cubo.y - eixo.y - 0.03)
		_g[i] = Transform3D((carro.basis if not solto.is_empty() else Basis()) * Basis(Vector3.RIGHT, _rolou), cubo)
