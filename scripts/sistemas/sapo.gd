extends Animal
class_name Sapo
# O gigante do pântano. Fica boiando só com os olhos de fora; de longe, a língua sai em linha reta e puxa quem ela pega; de perto, cai de barriga em cima.
# Escudo erguido segura a língua, e ninguém é puxado. Aparada na hora certa, quem vem é ele, tonto.

const LINGUA_DE := 2.6       # m: mais perto que isto é barrigada
const GUARDA := [3.6, 5.6]   # m que gosta de ficar enquanto junta fôlego
const SALTO_S := 0.72        # um pulo e o descanso dele
const NO_AR := 0.6           # quanto do pulo é no ar
const NADA := 1.7            # vezes mais rápido na água
const PUXA := 11.0           # m/s
const PUXA_S := 0.55
const PUXA_ATE := 1.75       # m: solta aqui
const RECOLHE_S := 0.3
const EMENDA_S := 3.0        # trouxe alguém: não se afasta, e a barrigada vem em seguida, com o aviso inteiro
const SUBIDO := 6.5          # m: a língua alcança quem subiu até aqui
const COAXA_A_CADA := [7.0, 15.0]
const BOCA := Vector3(0, 0.8, 0.55)

var _salto := 0.0            # 0 a 1, de um pulo
var _presa: Pessoa           # quem a língua está trazendo
var _dono_do_escudo: Pessoa  # quem aparou: é ele que vai até lá
var _puxando := 0.0
var _ponta := Vector3.ZERO   # da língua, no mundo
var _emenda := 0.0
var _comprida := 0.0         # m de língua pra fora
var _sobe_lingua := 0.0      # m que ela sobe por metro
var _coaxa_em := 4.0
var _coaxando := 0.0
var _corpo_do_sapo := PoseDeSapo.new()
var _chao: MarcaNoChao
var _lingua: MeshInstance3D
var _bola: MeshInstance3D

static var _malhas: Array[Mesh] = []

func _montar_modelo() -> void:
	for nome: String in ["corpo", "papo", "queixo", "cabeca", "perna_1", "perna_2", "perna_3", "perna_4"]:
		_por_parte(nome, _modelo)
	_corpo_do_sapo.montar(_partes)
	_chao = MarcaNoChao.new()
	add_child(_chao)
	_montar_lingua()

func na_agua() -> bool:
	return corpo.na_agua()

# Boiando, repara menos; e no brejo ninguém seca o pé: só o mar segura ele.
func repara() -> float:
	return 0.7 if jeito == "boia" else 1.0

# Ele sabe nadar.
func caiu_na_agua() -> bool:
	return false

func _molha(p: Vector3) -> bool:
	return not Mundo.dentro(Vector3i(p.floor())) or corpo.mundo.mar_aberto(p)

func _alcanca(pessoa: Pessoa) -> bool:
	var sobe := pessoa.corpo.position.y - corpo.position.y if pessoa != null else INF
	return sobe < SUBIDO and sobe > -SUBIDO and not _fora_da_cerca(pessoa)

func _decidir(dt: float) -> Vector3:
	_coaxar(dt)
	_emenda -= dt
	return _aos_pulos(super(dt), dt)

func _sumir_dali(dt: float) -> Vector3:
	return _aos_pulos(super(dt), dt)

# Em terra anda aos pulos: no ar vai mais depressa, e no chão para. Nadando, vai direto.
func _aos_pulos(quer: Vector3, dt: float) -> Vector3:
	if quer.length() < 0.1 and _salto <= 0.0:
		return quer
	if na_agua():
		_salto = 0.0
		return quer * NADA
	var era := _salto
	_salto += dt / SALTO_S
	if _salto >= 1.0:
		_salto = 0.0
	if era < NO_AR and _salto >= NO_AR:
		Sons.tocar("passo_agua" if na_agua() else "passo_grama", corpo.position)
	return quer / NO_AR if _salto > 0.0 and _salto < NO_AR else quer * 0.02

func _coaxar(dt: float) -> void:
	_coaxando -= dt
	_coaxa_em -= dt
	if _coaxa_em > 0 or atencao.fase != Atencao.Fase.CALMO:
		return
	_coaxa_em = fauna.sorte.randf_range(COAXA_A_CADA[0], COAXA_A_CADA[1])
	_coaxando = 0.9
	Sons.tocar("coaxa", corpo.position)

# Calmo: boia no lugar dele; de vez em quando vai até outro canto.
func _passear() -> Vector3:
	if casa != Vector3.INF and _ate(casa).length() > quintal:
		jeito = ""
		return _ate(casa).normalized() * dados()["corrida"]
	if estado == Estado.ANDA and _ate(_destino).length() < 0.6:
		_boiar()
	if _pensa_em <= 0:
		if fauna.sorte.randf() < 0.7:
			_boiar()
		else:
			var giro := fauna.sorte.randf() * TAU
			jeito = ""
			_ir_pra((casa if casa != Vector3.INF else corpo.position) + Vector3(cos(giro), 0, sin(giro)) * fauna.sorte.randf_range(0.0, 4.0))
			_pensa_em = 5.0
	if estado != Estado.ANDA:
		if estado != Estado.ATENTO:
			_boiar()
		return Vector3.ZERO
	return _ate(_destino).normalized() * dados()["passeio"]

func _boiar() -> void:
	estado = Estado.ATENTO
	jeito = "boia"
	_pensa_em = fauna.sorte.randf_range(8.0, 18.0)

func _investir() -> Vector3:
	jeito = ""
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	var longe := falta.length()
	_encara = falta.normalized()
	_avanca = ataque.pronto() and _salto <= 0.0 and (_avanca or _tem_vez())
	var golpes: Dictionary = dados()["golpes"]
	if _avanca and _alcanca(pessoa):
		if longe < LINGUA_DE and absf(pessoa.corpo.position.y - corpo.position.y) < Ataque.ALTURA:
			_bater(golpes["barrigada"], pessoa)
			return Vector3.ZERO
		if _emenda <= 0 and longe >= 1.2 and longe < golpes["lingua"]["de"] and _boca_livre(pessoa):
			_bater(golpes["lingua"], pessoa)
			return Vector3.ZERO
	if longe > GUARDA[1]:
		return _encara * dados()["corrida"]
	if _emenda > 0:
		return _encara * dados()["corrida"] if longe > LINGUA_DE * 0.8 else Vector3.ZERO
	if longe < GUARDA[0]:
		return -_encara * dados()["corrida"] * 0.8
	return _encara.rotated(Vector3.UP, PI / 2.0 * _lado) * dados()["passeio"]

func _boca_livre(pessoa: Pessoa) -> bool:
	return Golpe.livre(corpo.mundo, corpo.position + Vector3.UP * BOCA.y, pessoa.corpo.position + Vector3.UP * 0.9)

func _bater(golpe: Dictionary, pessoa: Pessoa) -> void:
	_salto = 0.0
	ataque.comecar(golpe)
	_chao.comecar(self)
	_apontar(pessoa)

# Quanto a língua sobe ou desce até o peito de quem ela mira.
func _apontar(pessoa: Pessoa) -> void:
	if pessoa != null:
		_sobe_lingua = (pessoa.corpo.position.y + 1.0 - corpo.position.y - BOCA.y) / maxf(1.0, _ate(pessoa.corpo.position).length())

func _atacar(dt: float) -> Vector3:
	if ataque.fase == Ataque.Fase.AVISA and not ataque.preso():
		_apontar(Jogo.mais_perto(corpo.position))
	var quer := super(dt)
	if ataque.golpe["jeito"] != "lingua":
		_emenda = 0.0
		return quer
	if not ataque.ativo() and _emenda > 0:
		ataque._folga = 0.2
	match ataque.fase:
		Ataque.Fase.AVISA:
			_comprida = 0.0
		Ataque.Fase.BATE:
			_comprida = _ate_a_parede(ataque.golpe["alcance"] * ataque.p)
		_:
			if _puxando > 0:
				_puxando -= dt
				return quer + _puxar(dt)
			_comprida = maxf(0.0, _comprida - dt * ataque.golpe["alcance"] / RECOLHE_S)
	return quer

# Traz a pessoa; ou, se ela aparou, é ele que vai. Devolve o quanto ele anda.
func _puxar(dt: float) -> Vector3:
	var quem := _presa if _presa != null else _dono_do_escudo
	if quem == null or not is_instance_valid(quem) or quem.intocavel() or _ate(quem.corpo.position).length() < PUXA_ATE:
		_soltar()
		return Vector3.ZERO
	var falta := _ate(quem.corpo.position)
	_comprida = falta.length()
	if _presa == null:
		return falta.normalized() * PUXA * 0.8
	if not quem.arrastar(-falta.normalized() * PUXA * dt):
		_soltar()
	return Vector3.ZERO

func _soltar() -> void:
	_puxando = 0.0
	_presa = null
	_dono_do_escudo = null

# A língua encostou em alguém.
func acertou(pessoa: Pessoa, deu: Escudo.Defesa) -> void:
	if ataque.golpe["jeito"] != "lingua":
		return
	_presa = pessoa if deu in [Escudo.Defesa.PASSOU, Escudo.Defesa.ABRIU] else null
	_dono_do_escudo = pessoa if deu == Escudo.Defesa.APAROU else null
	_puxando = 0.0 if deu == Escudo.Defesa.SEGUROU else PUXA_S
	if _presa != null:
		_emenda = EMENDA_S
	if _puxando > 0:
		ataque.agarrou()

# Aparada a língua, ele não é jogado pra trás: é puxado por ela.
func cambalear(vinha: Vector3) -> void:
	super(vinha)
	if ataque.golpe["jeito"] == "lingua":
		_empurrao = 0.0

func puxando() -> bool:
	return _puxando > 0

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	_soltar()
	super(dano, de, forca, rende)

# A língua para na parede, e não atravessa.
func _ate_a_parede(quer: float) -> float:
	var boca := corpo.position + Vector3.UP * BOCA.y
	var passo := 0.4
	while passo < quer:
		var p := boca + ataque.rumo * passo + Vector3.UP * _sobe_lingua * passo
		if corpo.mundo.barra(Vector3i(p.floor())):
			return passo
		passo += 0.4
	return quer

# ---------- desenho ----------

func _montar_lingua() -> void:
	if _malhas.is_empty():
		var tinta := StandardMaterial3D.new()
		tinta.albedo_color = Color("#e8607a")
		tinta.roughness = 0.45
		var tubo := CylinderMesh.new()
		tubo.top_radius = 0.075
		tubo.bottom_radius = 0.1
		tubo.height = 1.0
		tubo.radial_segments = 6
		tubo.rings = 0
		tubo.material = tinta
		var bola := SphereMesh.new()
		bola.radius = 0.17
		bola.height = 0.3
		bola.radial_segments = 8
		bola.rings = 4
		bola.material = tinta
		_malhas = [tubo, bola]
	_lingua = MeshInstance3D.new()
	_bola = MeshInstance3D.new()
	_lingua.mesh = _malhas[0]
	_bola.mesh = _malhas[1]
	for m: MeshInstance3D in [_lingua, _bola]:
		m.top_level = true
		m.visible = false
		add_child(m)

func _process(dt: float) -> void:
	super(dt)
	var fora := _comprida > 0.3 and ataque.ativo()
	_lingua.visible = fora
	_bola.visible = fora
	if not fora:
		return
	var boca := position + Basis(Vector3.UP, _modelo.rotation.y) * BOCA + Vector3.UP * 0.1
	var plano := maxf(0.05, _comprida - BOCA.z)
	_ponta = boca + ataque.rumo * plano + Vector3.UP * _sobe_lingua * _comprida
	var quem := _presa if _presa != null else _dono_do_escudo
	if quem != null and is_instance_valid(quem):
		_ponta = quem.boneco.position + Vector3.UP * 1.05
	Aranha._esticar(_lingua, _ponta, boca)
	_bola.position = _ponta
	for m: MeshInstance3D in [_lingua, _bola]:
		corpo.mundo.sombrear(m, corpo.position)

func _animar(dt: float) -> void:
	_passo += dt * 6.0
	var ar := sin(clampf(_salto / NO_AR, 0.0, 1.0) * PI)
	_corpo_do_sapo.passar(ataque, _jeito_de_agora(), atencao.raiva, ar, na_agua(), clampf(sin(_coaxando / 0.9 * PI), 0.0, 1.0) if _coaxando > 0 else 0.0, dt)
	_corpo_do_sapo.vestir(_modelo, _inclina * _forca, _treme)
	_chao.passar(ataque)
