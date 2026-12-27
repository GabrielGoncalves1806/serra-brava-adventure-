extends Animal
class_name Lobo
# Mora na mata e na serra; de noite ronda em todo lugar. Encara gente que chega perto, tem pavor de fogueira e deixa os outros bichos em paz.

const BEIRA_DA_LUZ := 6.8  # daqui pra dentro ele contorna em vez de entrar
const VOLTA := 1.6
const VAI_EMBORA := 5.0    # m/s, de quem amanheceu fora da terra dele
const SOME_DE_DIA := 28.0

const DEITA_S := [12.0, 28.0]
const UIVA_S := 3.4
const UIVA_A_CADA := [50.0, 110.0]
const SOLTO := 4.5         # m do líder em que os outros vão atrás
const ATRASADO := 11.0     # e em que vão correndo

var _uiva_em := 0.0
var _responde_em := INF   # s até uivar junto com quem começou

func _decidir(dt: float) -> Vector3:
	_responde_em -= dt
	if fauna.sobra(self) or not fauna.terra_de_lobo(corpo.position):
		return _voltar_pra_terra()
	var fogo: Variant = fauna.fogo_perto(corpo.position, BEIRA_DA_LUZ)
	if fogo != null and _ate(fogo).length() < Dados.const_("fogueira_afasta_lobo_m"):
		estado = Estado.FOGE
		foge_de = fogo
		_avanca = false
		return _longe_de(fogo) * dados()["corrida"]
	var quer: Variant = atencao.passo(dt)
	if quer == null:
		quer = _passear()
	if fogo != null and quer.normalized().dot(_longe_de(fogo)) < 0.3:
		quer = _longe_de(fogo).rotated(Vector3.UP, PI / 2.0 * _lado) * VOLTA
		_barrado = true
	return quer

# De dia: quem é da mata volta pra ela. Quem só veio pela noite vai embora, e some longe da vista.
func _voltar_pra_terra() -> Vector3:
	_avanca = false
	atencao.fase = Atencao.Fase.CALMO
	jeito = ""
	var pessoa := Jogo.mais_perto(corpo.position)
	if casa != Vector3.INF and not fauna.sobra(self) and fauna.terra_de_lobo(casa):
		estado = Estado.ANDA
		return _ate(casa).normalized() * dados()["corrida"]
	if pessoa == null:
		return Vector3.ZERO
	estado = Estado.FOGE
	foge_de = pessoa.corpo.position
	if _ate(foge_de).length() > SOME_DE_DIA and not fauna.a_vista(corpo.position):
		fauna.sumir(self)
	return _longe_de(foge_de) * VAI_EMBORA

func repara() -> float:
	return 0.6 if jeito == "deita" else 0.8 if jeito == "fareja" else super()

# Calmo: anda, fareja, deita e uiva, com o bando junto. De noite quase não para.
func _passear() -> Vector3:
	var noite := Relogio.e_noite()
	if _responde_em <= 0:
		_responde_em = INF
		jeito = "uiva"
		_parar()
	if _pensa_em <= 0:
		_escolher(noite)
	var chefe := fauna.lider_de(self)
	if chefe != null and _ate(chefe.corpo.position).length() > (ATRASADO if jeito == "deita" or jeito == "uiva" else SOLTO):
		jeito = ""
		_ir_pra(_perto_de(chefe.corpo.position))
		_pensa_em = 2.0
	if estado != Estado.ANDA:
		return Vector3.ZERO
	var falta := _ate(_destino)
	if falta.length() < 0.6:
		_parar()
		return Vector3.ZERO
	var pressa: float = dados()["corrida"] if chefe != null and _ate(chefe.corpo.position).length() > ATRASADO else 0.8 if jeito == "fareja" else 2.2 if noite else dados()["passeio"]
	return falta.normalized() * pressa

func _escolher(noite: bool) -> void:
	var sorte := fauna.sorte
	jeito = ""
	if (lider or bando == 0) and Jogo.tempo > _uiva_em:
		_uiva_em = Jogo.tempo + sorte.randf_range(UIVA_A_CADA[0], UIVA_A_CADA[1])
		_uivar()
		return
	var dado := sorte.randf()
	if dado < (0.06 if noite else 0.36):
		jeito = "deita"
		_parar()
		_pensa_em = sorte.randf_range(DEITA_S[0], DEITA_S[1]) * (0.4 if noite else 1.0)
	elif dado < (0.22 if noite else 0.62):
		jeito = "fareja"
		_ir_pra(_canto(sorte.randf_range(2.0, 5.0)))
		_pensa_em = sorte.randf_range(4.0, 8.0)
	elif dado < (0.3 if noite else 0.72):
		_parar()
		_pensa_em = sorte.randf_range(1.5, 3.5)
	else:
		_ir_pra(_canto(sorte.randf_range(12.0, 22.0) if noite else sorte.randf_range(4.0, 9.0)))
		_pensa_em = 9.0 if noite else 5.0

# Um uiva, e os outros respondem com a cabeça.
func _uivar() -> void:
	Sons.tocar("uivo", corpo.position)
	for l in _matilha():
		if l.atencao.fase == Atencao.Fase.CALMO:
			l._responde_em = 0.0 if l == self else fauna.sorte.randf_range(0.4, 1.6)
			l._pensa_em = l._responde_em + UIVA_S + fauna.sorte.randf_range(-0.6, 0.8)

func _parar() -> void:
	estado = Estado.ATENTO

# Pra onde ir a seguir: dentro do quintal, e de dia sem sair da terra dele.
func _canto(longe: float) -> Vector3:
	for tentativa in 5:
		var giro := fauna.sorte.randf() * TAU
		var p := corpo.position + Vector3(cos(giro), 0, sin(giro)) * longe
		if (casa == Vector3.INF or Fauna._distancia(p, casa) < quintal) and fauna.terra_de_lobo(p):
			return p
	return corpo.position + _ate(casa).limit_length(longe) if casa != Vector3.INF else corpo.position

func _perto_de(p: Vector3) -> Vector3:
	var giro := fauna.sorte.randf() * TAU
	return p + Vector3(cos(giro), 0, sin(giro)) * fauna.sorte.randf_range(1.6, 3.2)

func briga_em(p: Vector3) -> bool:
	return fauna.terra_de_lobo(p)

func _matilha() -> Array[Lobo]:
	var lista: Array[Lobo] = [self]
	for a in fauna.bichos:
		if a is Lobo and a != self and bando != 0 and a.bando == bando:
			lista.append(a)
	return lista
