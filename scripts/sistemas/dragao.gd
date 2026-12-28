extends Animal
class_name Dragao
# O dragão que dorme no fundo da geleira. Golpe nenhum passa da escama dele: quem racha a do peito é o teto, e quem derruba o teto é o fogo dele mesmo,
# quando pega numa ColunaDeGelo que esteja perto. Da metade da vida em diante ele também voa: dá a volta por cima, cospe onde a pessoa está, e pousa de baque.
# Os números da luta moram em ESPECIES e em data/masmorras.json; o corpo, em CorpoDeDragao.

const RUGE_S := 1.6
const FURIA_S := 1.9
const LARGA_S := 3.0      # correndo atrás de quem não deixa chegar perto: cospe fogo
const GROSSO := 0.9       # m, meia coluna: o fogo que raspa nela já derrete
const SOTERRADO := {"avisa": 0.5, "bate": 0.1, "descansa": 5.0, "folga": 0.1, "alcance": 0.0, "jeito": "soterrado", "som": "dragao"}
const LEVANTA_S := 1.45   # o aviso da rabada de quem se levanta: colado no peito, ainda se sai andando
const ALTURA := 4.2       # m, voando
const SOBE := 4.5         # m/s
const EM_VOLTA := 4.6     # m do meio do ninho: por dentro das colunas
const PLANA := 5.5        # m/s
const CUSPIDAS := 3
const CANSA_S := 13.0     # e pousa de qualquer jeito
const MIRA_ATE := 12.0    # m
const DESPENCA := -9.0    # m/s, pousando ou derrubado

var golpe_atual := ""
var furia := false
var bateu := false        # caiu do céu com o teto: demora mais pra se levantar
var voando := false
var _alto := 0.0         # m do chão, voando
var _piso := 0.0
var _cuspiu := 0         # quantas, neste voo
var _no_ar_ha := 0.0
var _volta := 0.0        # rad, em volta do ninho
var _vez := 0
var _ruge := 0.0
var _era := Atencao.Fase.CALMO
var _atras := 0.0
var _pisou := 0           # quantas pisadas já fizeram barulho
var _parou_em := INF      # m: onde uma coluna segurou o fogo deste sopro
var _corpo := CorpoDeDragao.new()
var _chao := MarcaNoChao.new()
var _fogo := SoproDeFogo.new()

func _montar_modelo() -> void:
	_corpo.montar(_modelo)
	_partes = {"pele": _corpo.corpo.pele}
	add_child(_chao)
	add_child(_fogo)

# O clarão de quem apanhou é da própria pele.
func _piscar(dt: float) -> void:
	if _pisca > 0:
		_pisca -= dt
		_corpo.corpo.pintar(&"pisca", 1.0 if _pisca > 0 else 0.0)

# Em que osso o ponto fraco se prende, e onde ele nasce.
func _junta(parte: String) -> Node3D:
	return _corpo.corpo.prender(parte)

func _pivo(parte: String) -> Vector3:
	return _corpo.corpo.casa(parte)

func rugindo() -> bool:
	return _ruge > 0

func _decidir(dt: float) -> Vector3:
	_ruge -= dt
	var quer: Variant = atencao.passo(dt)
	_era = atencao.fase if atencao.fase != Atencao.Fase.BRAVO else _era
	return Vector3.ZERO if quer == null else quer

func _rugir(quanto: float) -> void:
	_ruge = quanto
	Sons.tocar("dragao_ruge", corpo.position)
	Ogro.tremer(corpo.position, 3.0)

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida > 0 and not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true
		_vez = 0
		ritmo.comecar("voo")

func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:
		_era = Atencao.Fase.BRAVO
		_vez = 0
		_atras = 0.0
		ritmo.comecar("voo" if furia else "")
		_rugir(RUGE_S)
	if furia and _vez == 0 and _atras == 0.0 and _ruge < -1.0:
		_rugir(FURIA_S)
	if voando:
		return _no_ar()
	if rugindo() or not ataque.pronto():
		return Vector3.ZERO
	_atras += get_physics_process_delta_time() if is_inside_tree() else 1.0 / 60.0
	var qual := proximo()
	if qual == "voo":
		_decolar()
		return Vector3.ZERO
	if falta.length() < dados()["golpes"][qual]["de"]:
		_bater(qual)
		return Vector3.ZERO
	if _atras > LARGA_S:
		_bater("sopro")
		return Vector3.ZERO
	return _encara * (dados()["furia"]["corrida"] if furia else dados()["corrida"])

# O golpe da vez, do sorteio (Ritmo).
func proximo() -> String:
	var ordem: Array = dados()["furia"]["sequencia"] if furia else dados()["sequencia"]
	return ritmo.proximo(ordem)

func _bater(qual: String) -> void:
	var levanta := golpe_atual == "soterrado"
	golpe_atual = qual
	bateu = false
	_vez += 1
	_atras = 0.0
	_parou_em = INF
	var golpe: Dictionary = dados()["golpes"][qual].duplicate()
	if furia:
		for tempo: String in ["avisa", "descansa"]:
			golpe[tempo] *= dados()["furia"][tempo]
	if qual not in ["cospe", "pouso"]:
		ritmo.dar(golpe, qual, furia)
		if levanta and qual == "rabada":
			golpe["avisa"] = LEVANTA_S
	else:
		golpe["longe"] = MIRA_ATE  # o forro da marca é largo: ela anda com a mira
	ataque.comecar(golpe)
	_chao.comecar(self, _embaixo())

func _atacar(dt: float) -> Vector3:
	var antes := ataque.fase
	var quer := super(dt)
	if golpe_atual in ["cospe", "pouso"]:
		quer = _mirar_de_cima(antes)
	if golpe_atual in ["sopro", "cospe"]:
		if antes == Ataque.Fase.AVISA and ataque.fase == Ataque.Fase.BATE:
			Sons.tocar("dragao_fogo", corpo.position)
		if ataque.fase == Ataque.Fase.BATE:
			_queimar()
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		_acabou()
	return quer

# ---------- o fogo e o teto ----------
# Até onde o fogo já foi, em m.
func alcance_do_fogo() -> float:
	if _parou_em < INF:
		return _parou_em
	return float(ataque.golpe["longe"]) * minf(1.0, ataque.p / Ataque.CAI) if golpe_atual == "cospe" else float(ataque.golpe["alcance"]) * ataque.p

# A primeira coluna no caminho segura o fogo, e começa a derreter.
func _queimar() -> void:
	if _parou_em < INF:
		return
	var de := ataque._de
	var perto := _coluna_no_caminho(de, alcance_do_fogo() + (float(ataque.golpe["raio"]) if golpe_atual == "cospe" and ataque.p >= Ataque.CAI else 0.0))
	if perto != null:
		_parou_em = (perto.meio() - de).dot(ataque.rumo) - GROSSO
		ataque.golpe["alcance"] = minf(ataque.golpe["alcance"], _parou_em)  # quem está atrás dela não se queima, nem depois que ela some
		perto.derreter(self)

# A primeira coluna de pé na faixa, até tantos m dele; null = caminho livre.
func _coluna_no_caminho(de: Vector3, ate: float) -> ColunaDeGelo:
	var perto: ColunaDeGelo = null
	for c: ColunaDeGelo in ColunaDeGelo.de_pe(corpo.mundo):
		var falta := (c.meio() - de) * Vector3(1, 0, 1)
		var frente := falta.dot(ataque.rumo)
		if frente > 0 and frente - GROSSO < ate and (falta - ataque.rumo * frente).length() < float(ataque.golpe["largura"]) / 2.0 + GROSSO:
			if perto == null or frente < (perto.meio() - de).dot(ataque.rumo):
				perto = c
	return perto

# Até onde a faixa do sopro se pinta, já no aviso: atrás da coluna é seguro, e o chão tem que dizer isso.
func faixa_ate() -> float:
	if _parou_em < INF:
		return _parou_em
	var de := ataque._de if ataque.fase == Ataque.Fase.BATE else corpo.position
	var longe := float(dados()["golpes"]["sopro"]["alcance"])
	var c := _coluna_no_caminho(de, longe)
	return longe if c == null else (c.meio() - de).dot(ataque.rumo) - GROSSO

# O teto caiu em cima dele: estatelado, com a escama do peito rachada. Só aí ele apanha.
func soterrar() -> void:
	if vida <= 0:
		return
	golpe_atual = "soterrado"
	ritmo.comecar("rabada")  # levanta varrendo: quem ficou no peito até o fim paga
	_ruge = 0.0
	bateu = voando
	if voando:
		_descer()
	ataque.derrubar(SOTERRADO)
	ponto.abrir()
	_treme = 0.4
	Sons.tocar("dragao", corpo.position)
	Ogro.tremer(corpo.position, 6.0)

# ---------- voando ----------
func _embaixo() -> Vector3:
	return Vector3(corpo.position.x, _piso, corpo.position.z) if voando else corpo.position

func _decolar() -> void:
	_vez += 1
	ritmo.dar({}, "voo", true)
	_atras = 0.0
	voando = true
	_alto = 0.0
	_piso = corpo.position.y
	_cuspiu = 0
	_no_ar_ha = 0.0
	var fora := corpo.position - _meio_do_ninho()
	_volta = atan2(fora.z, fora.x)
	Sons.tocar("dragao_asas", corpo.position)
	for i in 6:
		Lascas.poeira(corpo.mundo, Mundo.Bloco.PEDRA, corpo.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0) * 1.8 + Vector3.UP * 0.2, Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0))

func _descer() -> void:
	voando = false
	corpo.velocidade_y = DESPENCA

func _meio_do_ninho() -> Vector3:
	return cerca.get_center() if cerca.has_volume() else casa if casa != Vector3.INF else corpo.position

func _physics_process(dt: float) -> void:
	if voando:
		_no_ar_ha += dt
		_alto = move_toward(_alto, ALTURA, SOBE * dt)
		corpo.velocidade_y = 0.0
	super(dt)
	if voando:
		corpo.velocidade_y = 0.0
		corpo.position.y = _piso + _alto

# Dá a volta por cima do ninho, de olho na pessoa; cospe três vezes e pousa.
func _no_ar() -> Vector3:
	if _alto >= ALTURA and ataque.pronto():
		if _cuspiu >= CUSPIDAS or _no_ar_ha > CANSA_S:
			_bater_do_ar("pouso")
		else:
			_cuspiu += 1
			_bater_do_ar("cospe")
		return Vector3.ZERO
	_volta += PLANA / EM_VOLTA * (get_physics_process_delta_time() if is_inside_tree() else 1.0 / 60.0)
	return _voar_pra(_meio_do_ninho() + Vector3(cos(_volta), 0, sin(_volta)) * EM_VOLTA)

func _voar_pra(p: Vector3) -> Vector3:
	return (_ate(p) * 3.0).limit_length(PLANA)

func _bater_do_ar(qual: String) -> void:
	var vez := _vez
	_bater(qual)
	_vez = vez

# Até a mira travar, a marca segue a pessoa: a do fogo vai onde ela está, a do pouso anda com ele, que vai pra cima dela.
func _mirar_de_cima(antes: int) -> Vector3:
	var pousa := golpe_atual == "pouso"
	if ataque.fase == Ataque.Fase.AVISA and not ataque.preso():
		var pessoa := Jogo.mais_perto(corpo.position)
		if pessoa == null:
			return Vector3.ZERO
		if not pousa:
			ataque.golpe["longe"] = minf(_ate(pessoa.corpo.position).length(), MIRA_ATE)
			return Vector3.ZERO
		ataque.golpe["longe"] = 0.0
		var alvo := pessoa.corpo.position - _meio_do_ninho()
		return _voar_pra(_meio_do_ninho() + (alvo * Vector3(1, 0, 1)).limit_length(EM_VOLTA + 1.4))
	if pousa and antes == Ataque.Fase.AVISA and ataque.fase == Ataque.Fase.BATE:
		_descer()
	return Vector3.ZERO

const CHAMAS_EM := [0.5, 0.9]   # do caminho do sopro: entre um fogo e o outro se passa
const ATRAS_DA_COLUNA := 2.1    # m do meio dela
const CHAMAS_LONGE := 4.5       # m dele: perto do peito, quem vai bater não encontra fogo

# Onde o fogo bateu, o chão continua queimando.
func _deixar_chamas() -> void:
	var ate := alcance_do_fogo()
	for quanto: float in CHAMAS_EM if golpe_atual == "sopro" else [1.0]:
		var longe := ate * quanto
		if golpe_atual == "cospe" and _parou_em == INF or longe >= CHAMAS_LONGE:
			_acender(longe)
	if golpe_atual == "sopro" and _parou_em < INF:  # e dá a volta na coluna: ali atrás se escapa do jato, mas não se fica
		_acender(_parou_em + GROSSO + ATRAS_DA_COLUNA)

func _acender(longe: float) -> void:
	ChaoEmChamas.acender(get_parent(), corpo.mundo, Vector3(ataque._de.x, _embaixo().y, ataque._de.z) + ataque.rumo * longe, ataque.golpe["chamas"])

func _acabou() -> void:
	if ataque.golpe.has("chamas"):
		_deixar_chamas()
	if golpe_atual == "pouso":
		Sons.tocar("porretada", corpo.position)
		Ogro.tremer(corpo.position, 6.0)
		for i in 7:
			Lascas.poeira(corpo.mundo, Mundo.Bloco.PEDRA, corpo.position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 7.0) * 2.4 + Vector3.UP * 0.2, Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 7.0))
	if golpe_atual == "mordida":
		var onde: Vector3 = corpo.position + ataque.rumo * float(ataque.golpe["longe"])
		Sons.tocar("porretada", onde)
		Ogro.tremer(corpo.position, 3.5)
		for i in 2:
			Lascas.poeira(corpo.mundo, Mundo.Bloco.PEDRA, onde + Vector3.UP * 0.2, ataque.rumo.rotated(Vector3.UP, i * 2.6 - 1.3))
	elif golpe_atual == "rabada":
		for i in 5:  # o rabo levanta o gelo do chão: é ele que gela o pé
			Lascas.do_bloco(corpo.mundo, Mundo.Bloco.NEVE, corpo.position + ataque.rumo.rotated(Vector3.UP, i * TAU / 5.0) * 4.6 + Vector3.UP * 0.4, ataque.rumo.rotated(Vector3.UP, i * TAU / 5.0) + Vector3.UP * 0.8, true)
			Lascas.poeira(corpo.mundo, Mundo.Bloco.PEDRA, corpo.position + ataque.rumo.rotated(Vector3.UP, i * TAU / 5.0) * 4.2 + Vector3.UP * 0.2, ataque.rumo.rotated(Vector3.UP, i * TAU / 5.0))

func _cair(_pra: Vector3) -> void:
	QuedaDoDragao.cair(self, _modelo, _corpo)

func _jeito_de_agora() -> String:
	return "ruge" if rugindo() and vida > 0 else "voa" if voando else super()

func _animar(dt: float) -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	var olha := Vector3.ZERO
	if pessoa != null and atencao.fase != Atencao.Fase.CALMO:
		olha = (pessoa.corpo.position + Vector3.UP * 1.2 - corpo.position).rotated(Vector3.UP, -_modelo.rotation.y)
	_corpo.passar(ataque, _jeito_de_agora(), corpo_anda(), olha, dt)
	_corpo.vestir(_inclina * _forca, _treme)
	if _corpo.pisou > _pisou and is_inside_tree():
		if _corpo.pisou % 2 == 0:  # as patas saem aos pares: um barulho por par
			Sons.tocar("passo_ogro", corpo.position)
			Ogro.tremer(corpo.position, 0.7)
	_pisou = _corpo.pisou
	_modelo.position = Vector3.ZERO  # a Tontura balança o corpo por cima disto
	_modelo.rotation.x = 0.0
	_modelo.rotation.z = 0.0
	_chao.passar(ataque)
	if golpe_atual in ["cospe", "pouso"] and ataque.armado():
		_chao.andar(_embaixo(), ataque.golpe["longe"])
	elif golpe_atual == "sopro" and ataque.armado():
		_chao.ate(faixa_ate())
	_chao.visible = _chao.visible and golpe_atual != "soterrado"
	var cospe := golpe_atual in ["sopro", "cospe"] and ataque.fase == Ataque.Fase.BATE
	_fogo.passar(cospe, _corpo.boca(), _embaixo(), ataque.rumo, alcance_do_fogo() if cospe else 0.0, dt, _parou_em < INF and golpe_atual == "sopro", golpe_atual == "cospe", float(ataque.golpe.get("raio", 2.0)))

# A velocidade de verdade, no chão, medida entre dois passos da física.
func corpo_anda() -> Vector3:
	return (corpo.position - _de) * Vector3(1, 0, 1) * Engine.physics_ticks_per_second
