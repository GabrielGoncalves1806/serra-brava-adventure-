extends Animal
class_name Ogro
# O grandão da serra. Mora num lugar só, bate numa ordem sorteada (Ritmo) e avisa tudo no chão.
# Na linha dele em ESPECIES: golpes = os três, com os campos de Ataque; sequencia = quanto sai de cada um dos de perto; investida: perto = m em que ainda não
# vem, a_cada = s; furia = abaixo de que parte da vida, e por quanto os tempos se multiplicam; coleira e cura_s.

const URRO_S := 1.25
const FURIA_S := 1.6
const PERTO_DE_CASA := 5.0
const SUBIDO := 3.0        # m: mais alto que isto o porrete não chega
const FLECHADO := 1.55     # levando flecha ele vem correndo, e investe com o dobro da pressa
const BARRIGA := 0.29       # m: a pança de agora sai mais pra frente que a do modelo de peças, de onde vem o lugar do ponto
const PONTO_VIRA := -0.55   # rad: e ali em cima ela é uma ladeira
const TREME_ATE := 18.0    # m em que a câmera sente o peso dele

var golpe_atual := ""
var furia := false
var fogo := Vector3.INF    # pra onde se vira quando senta
var voltando := false      # largou a briga: só para em casa
var _urro := 0.0
var _investe_em := 0.0
var _era := Atencao.Fase.CALMO
var _passada := 0
var _corpo_do_ogro: CorpoDeOgro
var _toques := 0
var _chao: MarcaNoChao
var _z: Label3D            # o "z" de quem dorme
var _ronca := 0.0

func _montar_modelo() -> void:
	super()
	_corpo_do_ogro = _vivo
	_chao = MarcaNoChao.new()
	add_child(_chao)

# O ponto fraco do guarda da ruína é no "corpo": aqui, a pança.
func _junta(parte: String) -> Node3D:
	return super("barriga" if parte == "corpo" else parte)

func _pivo(parte: String) -> Vector3:
	return super(parte) if parte != "corpo" else super("barriga") - Vector3(0, 0, BARRIGA)

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	super(nova, onde, da_fauna, mundo)
	if ponto != null:
		ponto.rotation.x = PONTO_VIRA

func urrando() -> bool:
	return _urro > 0

func dormindo() -> bool:
	return jeito == "dorme"

func repara() -> float:
	return 0.3 if dormindo() else 0.7 if jeito != "" else 1.0

func _decidir(dt: float) -> Vector3:
	_urro -= dt
	_investe_em -= dt * (2.0 if _alvejado > 0 else 1.0)
	var longe := _ate(casa).length() if casa != Vector3.INF else 0.0
	if voltando and longe < PERTO_DE_CASA:
		voltando = false
	if longe > dados()["coleira"] and atencao.fase >= Atencao.Fase.ENCARA:
		_brabo = 0.0
		atencao.desistir()
	if _nao_chega > 0 and not _alcanca(Jogo.mais_perto(corpo.position)):  # atiram nele lá de cima: dá as costas, vai pra casa e sara
		_brabo = 0.0
		if atencao.fase >= Atencao.Fase.ENCARA:
			atencao.desistir()
		_sarar(dt)
		return _passear()
	var quer: Variant = null if voltando else atencao.passo(dt)
	_era = atencao.fase
	if quer == null:
		_sarar(dt)
		return _passear()
	jeito = ""
	return quer

func _alcanca(pessoa: Pessoa) -> bool:
	return pessoa != null and absf(pessoa.corpo.position.y - corpo.position.y) < SUBIDO and not _fora_da_cerca(pessoa)

func _desistir_da_flecha() -> void:
	if _nao_chega <= 0:
		Eventos.aviso.emit("Ele não te alcança aí, e vai sarar. Desça pra brigar")
	super()
	_some = 0.0
	atencao.desistir()

func _urrar(quanto: float) -> void:
	_urro = quanto
	Sons.tocar("urro", corpo.position)
	tremer(corpo.position, 1.6)

func _sarar(dt: float) -> void:
	vida = minf(vida_cheia(), vida + vida_cheia() * dt / dados()["cura_s"])
	furia = furia and vida < vida_cheia() * dados()["furia"]["abaixo"]

func sossegar(_de_quem: Vector3) -> void:
	_avanca = false
	jeito = ""
	voltando = true
	_pensa_em = 0.0

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida > 0 and not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true
		_urro = 0.0
		if not ataque.ativo():
			_urrar(FURIA_S)
		else:
			_urro = -1000.0  # termina o golpe, e urra depois

# Bravo: urra, chega perto e bate o que sair no sorteio. Quem se afasta leva a investida.
func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:  # começou agora
		_era = Atencao.Fase.BRAVO
		ritmo.comecar()
		_investe_em = 0.0
		_urrar(URRO_S)
	if _urro < -900.0:
		_urrar(FURIA_S)
	if _urro > 0 or not ataque.pronto():
		return Vector3.ZERO
	var golpes: Dictionary = dados()["golpes"]
	var alcanca := absf(pessoa.corpo.position.y - corpo.position.y) < SUBIDO
	var corre: Dictionary = golpes["investida"]
	if alcanca and _investe_em <= 0 and falta.length() > corre["perto"] and falta.length() < corre["de"] and Golpe.livre(corpo.mundo, corpo.position + Vector3.UP * 1.2, pessoa.corpo.position + Vector3.UP * 1.2):
		_investe_em = corre["a_cada"]
		_bater("investida")
		return Vector3.ZERO
	var sequencia: Array = dados()["furia"].get("sequencia", dados()["sequencia"]) if furia else dados()["sequencia"]
	var qual := ritmo.proximo(sequencia)
	if falta.length() < golpes[qual]["de"]:
		if alcanca:
			_bater(qual)
		return Vector3.ZERO
	return falta.normalized() * (dados()["furia"]["corrida"] if furia else dados()["corrida"]) * (FLECHADO if _alvejado > 0 else 1.0)

func _bater(qual: String) -> void:
	golpe_atual = qual
	var golpe: Dictionary = dados()["golpes"][qual].duplicate()
	if furia:
		for tempo: String in ["avisa", "descansa"]:
			golpe[tempo] *= dados()["furia"][tempo]
	if qual != "investida" or qual in dados()["furia"].get("sequencia", []):
		ritmo.dar(golpe, qual, furia)
	ataque.comecar(golpe)
	_chao.comecar(self)

func _atacar(dt: float) -> Vector3:
	var antes := ataque.fase
	var quer := super(dt)
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		_acertou_o_chao()
	return quer

# O fim do golpe: o porrete afunda, o corpo freia.
func _acertou_o_chao() -> void:
	if golpe_atual == "varrida":
		return
	var onde: Vector3 = corpo.position + ataque.rumo * (ataque.golpe["longe"] if golpe_atual == "porretada" else 1.0)
	Sons.tocar("porretada" if golpe_atual == "porretada" else "passo_ogro", onde)
	tremer(corpo.position, 4.5 if golpe_atual == "porretada" else 1.6)
	var c := Vector3i(onde.floor())
	var chao := corpo.mundo.bloco(c + Vector3i.DOWN)
	for i in 3 if golpe_atual == "porretada" else 1:
		var pra := ataque.rumo.rotated(Vector3.UP, (i - 1) * 2.1)
		if chao != Mundo.Bloco.AR and chao != Mundo.Bloco.AGUA:
			Lascas.do_bloco(corpo.mundo, chao, onde + pra * 0.4 + Vector3.UP * 0.2, pra + Vector3.UP * 0.6, true)
		Lascas.poeira(corpo.mundo, chao, onde + pra * 0.6 + Vector3.UP * 0.1, pra)

# Também de quem já caiu. A câmera balança conforme a distância.
static func tremer(onde: Vector3, forca: float) -> void:
	var quem := Jogo.jogador
	if quem == null or quem.corpo == null or not quem.is_inside_tree():
		return
	var longe := quem.corpo.position.distance_to(onde)
	if longe < TREME_ATE:
		quem.golpe.tranco = maxf(quem.golpe.tranco, forca * (1.0 - longe / TREME_ATE))

# Calmo: senta do lado do fogo, coça a barriga, dá umas voltas. De noite dorme.
func _passear() -> Vector3:
	if casa != Vector3.INF and _ate(casa).length() > quintal:
		jeito = ""
		return _ate(casa).normalized() * dados()["passeio"] * (2.0 if voltando else 1.0)
	if voltando:
		return _ate(casa).normalized() * dados()["passeio"] * 2.0
	if _pensa_em <= 0:
		var sorte := fauna.sorte
		var dado := sorte.randf()
		jeito = ""
		if Relogio.e_noite() or dado < 0.45:
			if casa != Vector3.INF and _ate(casa).length() > 0.7:
				_ir_pra(casa)
				_pensa_em = 8.0
			else:
				estado = Estado.ATENTO
				jeito = "dorme" if Relogio.e_noite() else "senta"
				_pensa_em = sorte.randf_range(14.0, 30.0)
		elif dado < 0.65:
			estado = Estado.ATENTO
			jeito = "coca"
			_pensa_em = sorte.randf_range(3.5, 6.0)
		else:
			var giro := sorte.randf() * TAU
			_ir_pra((casa if casa != Vector3.INF else corpo.position) + Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(2.5, 6.0))
			_pensa_em = 7.0
	if estado != Estado.ANDA:
		if fogo != Vector3.INF and (jeito == "senta" or jeito == "dorme"):
			_encara = _ate(fogo).normalized()
		return Vector3.ZERO
	var falta := _ate(_destino)
	if falta.length() < 0.6:
		estado = Estado.ATENTO
		_pensa_em = minf(_pensa_em, 0.6)
		return Vector3.ZERO
	return falta.normalized() * dados()["passeio"]

func _cair(_pra: Vector3) -> void:
	QuedaDoOgro.cair(self, _modelo, _corpo_do_ogro)

func _jeito_de_agora() -> String:
	return "urro" if urrando() and vida > 0 else super()

# O barulho é o do pé que bateu. Fora da vista a pose não é feita, e vale o relógio de sempre.
func _animar(dt: float) -> void:
	_passo += dt * lerpf(2.6, 8.5, _ritmo)
	super(dt)
	var desenhado := _deve < POSE_SUMIU_S
	if _ritmo > 0.12 and is_inside_tree() and (_corpo_do_ogro.toques != _toques if desenhado else floori(_passo / PI) != _passada):
		Sons.tocar("passo_ogro", corpo.position)
		tremer(corpo.position, 0.5)
	_toques = _corpo_do_ogro.toques
	_passada = floori(_passo / PI)
	_roncar(dt)
	_chao.passar(ataque)

# O ronco, e o "z" que sobe, cresce e some.
func _roncar(dt: float) -> void:
	if not dormindo() or atencao.fase != Atencao.Fase.CALMO:
		if _z != null:
			_z.visible = false
		return
	if _z == null:
		_z = Label3D.new()
		_z.text = "z"
		_z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_z.font_size = 96
		_z.pixel_size = 0.006
		_z.outline_size = 24
		_z.outline_modulate = Color(0.1, 0.12, 0.2, 0.9)
		add_child(_z)
	_ronca += dt / 2.6
	if _ronca >= 1.0:
		_ronca = 0.0
		if is_inside_tree():
			Sons.tocar("ronco", corpo.position)
	_z.visible = true
	_z.position = Vector3(0.35 + sin(_ronca * 7.0) * 0.12, 2.1 + _ronca * 1.3, 0.0)
	_z.scale = Vector3.ONE * (0.6 + _ronca)
	_z.modulate.a = sin(_ronca * PI)
