extends Animal
class_name Cavaleiro
# O cavaleiro esquecido: um homem velho que vive do lado de uma ruína, com uma fogueira. De frente, o escudo dele segura tudo.
# A luta ensina uma coisa só: a guarda abre quando ele erra. Role do golpe, ou apare, e bata enquanto ele busca ar; ou role por ele e bata nas costas.
# Vencido não morre: ajoelha, dá o escudo dele e volta pra fogueira (CavaleiroEmPaz). Onde mora e quando quer revanche: Redutos.
# Na linha dele em ESPECIES: golpes, sequencia, furia, coleira e cura_s, como no Ogro; so_dele e depois, como no SlimeRei.

const COBRE := 130.0          # graus na frente que o escudo dele segura
const VIRA := 3.4             # de guarda, vira devagar: quem rola por ele acha as costas
const PERTO_DE_CASA := 1.2
const FALA_A_CADA := 7.0
const FALA := "O escudo dele segura tudo de frente. Espere ele errar, ou role pra trás dele"
const SAUDA := "\"Faz tempo que ninguém vem. Quer lutar?\""

var furia := false
var voltando := false
var fogo := Vector3.INF       # pra onde se vira sentado
var _vez := 0
var _era := Atencao.Fase.CALMO
var _chao: MarcaNoChao
var _falou_em := -INF
var _saudou := false

func _montar_modelo() -> void:
	super()
	_chao = MarcaNoChao.new()
	add_child(_chao)

func _corpo_dele() -> CorpoDeCavaleiro:
	return _vivo as CorpoDeCavaleiro

# A guarda só abre depois do golpe, ou aparada; na trombada o escudo vem na frente.
func guardando() -> bool:
	if vida <= 0 or enrolado > 0 or atencao.fase in [Atencao.Fase.CALMO, Atencao.Fase.DESCONFIA]:
		return false
	match ataque.fase:
		Ataque.Fase.NADA, Ataque.Fase.AVISA:
			return true
		Ataque.Fase.BATE:
			return ataque.golpe["jeito"] == "trombada"
	return false

func resvala(de: Vector3) -> bool:
	if not guardando() or _frente().angle_to(_ate(de)) > deg_to_rad(COBRE) / 2.0:
		return false
	var pra := _ate(de).normalized()
	var onde := corpo.position + pra * 0.55 + Vector3.UP * 1.2
	Lascas.faisca(get_parent(), onde, pra)
	Sons.tocar("segura_ferro", onde)
	_corpo_dele().bateram()
	if Jogo.tempo - _falou_em >= FALA_A_CADA or Jogo.tempo < _falou_em:
		_falou_em = Jogo.tempo
		Eventos.aviso.emit(FALA)
	if atencao.fase < Atencao.Fase.BRAVO:
		atencao.ultimo = de
		atencao.enfurecer()
	return true

func repara() -> float:
	return 0.8 if jeito != "" else 1.0

func _decidir(dt: float) -> Vector3:
	var longe := _ate(casa).length() if casa != Vector3.INF else 0.0
	if voltando and longe < PERTO_DE_CASA:
		voltando = false
	if longe > dados()["coleira"] and atencao.fase >= Atencao.Fase.ENCARA:
		_brabo = 0.0
		atencao.desistir()
	if _nao_chega > 0 and not _alcanca(Jogo.mais_perto(corpo.position)):
		_brabo = 0.0
		if atencao.fase >= Atencao.Fase.ENCARA:
			atencao.desistir()
	var quer: Variant = null if voltando else atencao.passo(dt)
	_era = atencao.fase
	if quer == null:
		_sarar(dt)
		return _passear()
	jeito = ""
	if atencao.fase == Atencao.Fase.ENCARA and not _saudou:
		_saudou = true
		Eventos.aviso.emit(SAUDA)
	return quer

func _desistir_da_flecha() -> void:
	if _nao_chega <= 0:
		Eventos.aviso.emit("Ele não te alcança aí, e vai sarar. Desça pra brigar")
	super()
	_some = 0.0
	atencao.desistir()

func _sarar(dt: float) -> void:
	vida = minf(vida_cheia(), vida + vida_cheia() * dt / dados()["cura_s"])
	furia = furia and vida < vida_cheia()

func sossegar(_de_quem: Vector3) -> void:
	_avanca = false
	jeito = ""
	voltando = true
	_saudou = false
	_pensa_em = 0.0

# Chega perto de guarda fechada e bate na ordem de sempre.
func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:
		_era = Atencao.Fase.BRAVO
		_vez = 0
		Sons.tocar("cavaleiro_chama", corpo.position)
	var sequencia: Array = dados()["furia"]["sequencia"] if furia else dados()["sequencia"]
	var golpe: Dictionary = dados()["golpes"][sequencia[_vez % sequencia.size()]].duplicate()
	if falta.length() > golpe["de"]:
		return _encara * dados()["corrida"]
	if not ataque.pronto() or absf(pessoa.corpo.position.y - corpo.position.y) > golpe["altura"]:
		return Vector3.ZERO
	if furia:
		golpe["avisa"] *= dados()["furia"]["avisa"]
	_vez += 1
	ataque.comecar(golpe)
	_chao.comecar(self)
	return Vector3.ZERO

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	var primeira := Jogo.progressao == null or not Jogo.progressao.feito("matou:" + especie)
	super(dano, de, forca, rende)
	if vida <= 0:
		if rende and Jogo.drops != null and (primeira or fauna.sorte.randf() < dados()["depois"]):
			Jogo.drops.soltar(StringName(dados()["so_dele"]), 1, corpo.position + _longe_de(de) * -0.8 + Vector3.UP * 1.0)
	elif not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true

func _virar(pra: Vector3, dt: float) -> void:
	super(pra, dt * VIRA / 8.0 if atencao.fase == Atencao.Fase.BRAVO else dt)

# Calmo: sentado na frente do fogo, e de vez em quando cuida da espada.
func _passear() -> Vector3:
	var falta := _ate(casa) if casa != Vector3.INF else Vector3.ZERO
	if falta.length() > 0.5:
		jeito = ""
		return falta.normalized() * dados()["passeio"]
	estado = Estado.ATENTO
	if fogo != Vector3.INF:
		_encara = _ate(fogo).normalized()
	if _pensa_em <= 0 or jeito == "":
		_pensa_em = fauna.sorte.randf_range(7.0, 15.0)
		jeito = "afia" if jeito == "senta" and not Relogio.e_noite() else "senta"
	return Vector3.ZERO

func _jeito_de_agora() -> String:
	return "guarda" if vida > 0 and atencao.fase == Atencao.Fase.BRAVO else super()

func _cair(_pra: Vector3) -> void:
	CavaleiroEmPaz.render_se(self, _modelo, _corpo_dele())

func _animar(dt: float) -> void:
	super(dt)
	_chao.passar(ataque)
