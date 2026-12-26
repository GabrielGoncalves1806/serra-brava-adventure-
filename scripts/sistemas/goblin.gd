extends Animal
class_name Goblin
# O encrenqueiro da caverna. Em bando é atrevido: ri, provoca, bate um por vez e sai correndo. Sozinho morre de medo: foge, se esconde e volta pra espiar.
# Na linha dele em ESPECIES: golpes = um por arma, com os campos de Ataque; sorteia = solta uma destas coisas.

enum Medo { NADA, FOGE, ESCONDE, ESPIA }

const SUSTO_S := 0.85       # caiu um do bando: os outros pulam pra trás
const CORRE_S := 1.5        # bateu, e sai de perto
const RODA_LONGE := 5.6     # m de quem espera a vez
const RECUA := 4.2          # avançaram nele: sai de perto
const GRACA_S := [0.9, 1.6] # provocando parado
const GRACAS := ["rebola", "pula", "ri"]
const FUGA := 24            # passos que procura pra fugir
const FUGA_BASTA := 16.0     # m da pessoa: mais longe que isto não vale mais
const ESCONDIDO := 9.0      # e fora da vista vale tantos metros
const ESCONDE_S := [6.0, 10.0]
const ESPIA_S := 6.0
const PERTO := 6.0          # m: daqui pra dentro, sozinho, sai correndo de novo
const VIU := 10.0           # m em que para pra espiar
const CONTRA_ARCO := 3       # quantos avançam juntos em quem está puxando o arco
const PEDRA_VOA := 24.0     # m/s
const ACUADO_S := 6.0       # trancado com a pessoa, quanto corre de medo antes de se virar
const PEGADA := 1.1         # m entre um ponto e outro do rastro que ele deixa pra saber voltar

var arma := "faca"
var fogo := Vector3.INF     # em volta dele se senta
var medo := Medo.NADA
var _susto := 0.0
var _corre := 0.0
var _graca := ""
var _graca_em := 0.0
var _acertou := false
var _caminho: Array[Vector3] = []
var _rastro: Array[Vector3] = []   # por onde saiu de casa
var _medo_s := 0.0
var _olha_medo := 0.0
var _so := false            # não sobrou ninguém do bando
var trancado := false       # a grade da sala dele desceu: não tem pra onde fugir. Quem diz é a Grades
var _acuado := 0.0          # há quanto tempo está sozinho e trancado
var _conta_em := 0.0
var _fuga_em := 0.0
var _corpo_do_goblin := PoseDeGoblin.new()

func _montar_modelo() -> void:
	var tronco := _por_parte("corpo", _modelo)
	var pivo := func(nome: String) -> Vector3: return Modelos.partes(especie)[nome]["pivo"]
	for nome: String in ["cabeca", "braco_d", "braco_e"]:
		_por_parte(nome, tronco, pivo.call("corpo"))
	for nome: String in ["orelha_d", "orelha_e", "topete", "panela"]:
		_por_parte(nome, _partes["cabeca"], pivo.call("cabeca"))
	for nome: String in ["perna_d", "perna_e"]:
		_por_parte(nome, _modelo)
	for nome: String in ["faca", "porrete"]:
		_por_parte(nome, _partes["braco_d"], pivo.call("braco_d"))
	_corpo_do_goblin.montar(_partes)
	_modelo.scale = Vector3.ONE * fauna.sorte.randf_range(0.93, 1.07)
	_olhos = OlhosNoEscuro.new(Vector3(0.092, 0.2, 0.225))
	_partes["cabeca"].add_child(_olhos)
	_lado = 1.0 if fauna.sorte.randf() < 0.5 else -1.0  # metade por um lado, metade pelo outro
	armar("porrete" if fauna.sorte.randf() < 0.4 else "faca")

func armar(qual: String) -> void:
	arma = qual
	_partes["faca"].visible = arma == "faca"
	_partes["porrete"].visible = arma == "porrete"

func apavorado() -> bool:
	return medo != Medo.NADA

func _decidir(dt: float) -> Vector3:
	_susto -= dt
	_corre -= dt
	_conta_em -= dt
	_graca_em -= dt
	_fuga_em -= dt
	if _conta_em <= 0:
		_conta_em = 0.3
		_so = _companheiros().is_empty()
	_anotar_o_caminho()
	_acuado = _acuado + dt if _so and trancado else 0.0
	if _so and _acuado < ACUADO_S:
		return _sozinho(dt)
	if _acuado > 0 and atencao.fase != Atencao.Fase.BRAVO:  # trancado com ela, não esquece nem desiste
		if medo != Medo.NADA:
			Sons.tocar("atica", corpo.position)
			_caminho.clear()
		atencao.enfurecer(false)
	medo = Medo.NADA
	if _susto > 0:
		_encara = _ate(atencao.ultimo).normalized()
		return _escapar(atencao.ultimo) * 0.8
	var quer: Variant = atencao.passo(dt)
	if quer == null:
		return _passear()
	jeito = ""
	if atencao.fase == Atencao.Fase.ENCARA and _ate(atencao.ultimo).length() < RECUA:  # ri, mas de longe
		return _escapar(atencao.ultimo)
	return quer

func _companheiros() -> Array[Goblin]:
	var lista: Array[Goblin] = []
	for a in fauna.bichos:
		if a is Goblin and a != self and bando != 0 and a.bando == bando and a.vida > 0:
			lista.append(a)
	return lista

# ---------- em bando ----------

# Bravo: um vai e bate; os outros rodeiam, provocam e recuam de quem avança.
func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	if _nao_chega > 0 and not _alcanca(pessoa):
		return _apedrejar(falta)
	if _corre > 0:
		if falta.length() > RODA_LONGE + 1.0:
			_corre = 0.0
		return _escapar(pessoa.corpo.position)
	_avanca = ataque.pronto() and (_avanca or _tem_vez())
	if not _avanca:
		return _provocar(falta)
	_graca = ""
	var golpe: Dictionary = dados()["golpes"][arma]
	if falta.length() < golpe["de"]:
		if absf(pessoa.corpo.position.y - corpo.position.y) < Ataque.ALTURA:
			_acertou = false
			ataque.comecar(golpe)
		return Vector3.ZERO
	return falta.normalized() * dados()["corrida"]

# Um só, sempre: a graça é que os outros ficam olhando e rindo.
func _tem_vez() -> bool:
	var outros := _companheiros()
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa is Jogador and (pessoa as Jogador).arco.puxando():  # de arco esticado ninguém se defende: vão juntos
		return _corre <= 0 and outros.filter(func(g: Goblin) -> bool: return g._avanca or g.ataque.ativo()).size() < CONTRA_ARCO
	if _corre > 0 or outros.any(func(g: Goblin) -> bool: return g._avanca or g.ataque.ativo()):
		return false
	# covarde: prefere que vá quem está pelas costas da pessoa
	return not _na_cara() or not outros.any(func(g: Goblin) -> bool: return g._pode_ir() and not g._na_cara())

# Quem ele não alcança leva pedra. Anda de lado enquanto junta outra.
func _apedrejar(falta: Vector3) -> Vector3:
	var pedra: Dictionary = dados()["de_longe"]
	_graca = ""
	_encara = falta.normalized()
	if falta.length() > pedra["de"]:
		return _encara * dados()["corrida"]
	if ataque.pronto() and falta.length() > 1.5:
		ataque.comecar(pedra)
		return Vector3.ZERO
	return (_encara.rotated(Vector3.UP, PI / 2.0 * _lado) - _encara * float(falta.length() < RODA_LONGE)).limit_length() * RODA

# Subiram onde ele não chega: em vez de ir embora, passa a jogar pedra.
func _desistir_da_flecha() -> void:
	_tentando = 0.0
	_nao_chega = LEMBRA_S
	_brabo = maxf(_brabo, BRABEZA_S)

func _voa_a_pedra() -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return
	var pedra := MeshInstance3D.new()
	pedra.mesh = Modelos.malha("pedrinha")
	pedra.scale = Vector3.ONE * 0.6
	get_parent().add_child(pedra)
	var ate := corpo.position + ataque.rumo * _ate(pessoa.corpo.position).length()
	ate.y = pessoa.corpo.position.y + 1.1
	pedra.position = corpo.position + Vector3.UP * 1.1
	var t := pedra.create_tween()
	t.tween_property(pedra, "position", ate, maxf(0.1, pedra.position.distance_to(ate) / PEDRA_VOA))
	t.tween_callback(pedra.queue_free)

func _pode_ir() -> bool:
	return atencao.fase == Atencao.Fase.BRAVO and _corre <= 0 and _susto <= 0 and ataque.pronto() and _ate(atencao.ultimo).length() < RODA_LONGE * 1.5

# A pessoa está olhando pra ele?
func _na_cara() -> bool:
	var pessoa := Jogo.mais_perto(corpo.position)
	var olha := Vector3(sin(pessoa.boneco.rotation.y), 0, cos(pessoa.boneco.rotation.y))
	return olha.angle_to(-_ate(pessoa.corpo.position)) < deg_to_rad(60.0)

func _provocar(falta: Vector3) -> Vector3:
	var pra := falta.normalized()
	if falta.length() < RECUA:
		_graca = ""
		return _escapar(corpo.position + falta)
	if falta.length() > RODA_LONGE * 1.5:
		_graca = ""
		return pra * dados()["corrida"]
	if _graca_em <= 0:
		_graca = GRACAS[fauna.sorte.randi() % GRACAS.size()] if _graca == "" else ""
		_graca_em = fauna.sorte.randf_range(GRACA_S[0], GRACA_S[1])
		if _graca != "":
			Sons.tocar("atica" if _graca == "pula" else "risada", corpo.position)
		elif fauna.sorte.randf() < 0.5:
			_lado = -_lado
	_encara = -pra if _graca == "rebola" else pra
	if _graca != "":
		return Vector3.ZERO
	var volta := pra.rotated(Vector3.UP, PI / 2.0 * _lado)
	return (volta + pra * clampf(falta.length() - RODA_LONGE, -1.0, 1.0)).limit_length() * RODA

# Pra longe de `de`, escorregando pela parede em vez de parar nela.
func _escapar(de: Vector3) -> Vector3:
	var pra := _longe_de(de)
	for giro: float in [0.0, 0.7, -0.7, 1.3, -1.3, 1.8, -1.8]:
		var vai := pra.rotated(Vector3.UP, giro * _lado)
		if not corpo.mundo.barra(Vector3i((corpo.position + vai * 1.2 + Vector3.UP * 1.1).floor())):
			return vai * dados()["corrida"]
	return Vector3.ZERO

func _correr_de(p: Vector3) -> Vector3:
	return _escapar(p)

func _atacar(dt: float) -> Vector3:
	var antes := ataque.acertos
	var era := ataque.fase
	var pedrada: bool = ataque.golpe == dados()["de_longe"]
	var quer := super(dt)
	if pedrada and era == Ataque.Fase.AVISA and ataque.fase == Ataque.Fase.BATE:
		_voa_a_pedra()
	_acertou = _acertou or ataque.acertos != antes
	if not ataque.ativo():
		_corre = 0.0 if pedrada else CORRE_S
		if _acertou:
			Sons.tocar("risada", corpo.position)
	return quer

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca * 1.35, rende)  # leve: voa longe
	if lider:
		Sons.tocar("golpe_metal", corpo.position)  # a panela
	if vida > 0:
		_corre = CORRE_S * 0.7
		_acertou = false
		if ataque.fase == Ataque.Fase.DESCANSA and ataque.tonto <= 0:  # levou uma: não fica pra ver
			ataque.largar()
	else:
		for g in _companheiros():
			g._assustar_se(de)

func _assustar_se(de: Vector3) -> void:
	_susto = SUSTO_S
	_conta_em = 0.0
	_graca = ""
	_avanca = false
	atencao.ultimo = de
	if ataque.fase != Ataque.Fase.BATE:
		ataque.largar()

func sossegar(de: Vector3) -> void:
	super(de)
	_graca = ""
	_pensa_em = 0.0

# ---------- sozinho ----------

func _sozinho(dt: float) -> Vector3:
	_medo_s -= dt
	_olha_medo -= dt
	_avanca = false
	_graca = ""
	atencao.fase = Atencao.Fase.DESCONFIA if apavorado() else Atencao.Fase.CALMO  # é ela que acende o olho
	var pessoa := Jogo.mais_perto(corpo.position)
	var longe := _ate(pessoa.corpo.position).length() if pessoa != null else INF
	if _olha_medo <= 0:
		_olha_medo = 0.25
		if pessoa != null and longe < dados()["olho"]["ve"] and Atencao.ve_daqui(corpo.mundo, corpo.position + Vector3.UP * 0.9, pessoa.corpo.position + Vector3.UP * 1.4):
			atencao.ultimo = pessoa.corpo.position
			if medo == Medo.NADA or longe < PERTO and medo != Medo.FOGE or medo == Medo.FOGE and _caminho.is_empty() and _fuga_em <= 0:
				_fugir()
	match medo:
		Medo.FOGE:
			estado = Estado.FOGE
			var vai := _seguir(dados()["corrida"] * 1.1)
			if vai != Vector3.ZERO:
				return vai
			if longe > PERTO or not _me_ve(pessoa):
				medo = Medo.ESCONDE
				_medo_s = fauna.sorte.randf_range(ESCONDE_S[0], ESCONDE_S[1])
			_encara = _ate(atencao.ultimo).normalized()
			return Vector3.ZERO
		Medo.ESCONDE:
			estado = Estado.ATENTO
			_encara = _ate(atencao.ultimo).normalized()
			if _medo_s <= 0:
				medo = Medo.ESPIA
				_medo_s = 0.0
				_caminho = _de_volta()
			return Vector3.ZERO
		Medo.ESPIA:
			return _espiar(longe, pessoa)
	return _passear()

# Volta na ponta do pé até ver a pessoa, fica olhando, e se não der em nada vai pra casa.
func _espiar(longe: float, pessoa: Pessoa) -> Vector3:
	estado = Estado.ATENTO
	var vendo := longe < VIU and _me_ve(pessoa)
	if vendo:
		atencao.ultimo = pessoa.corpo.position
		_encara = _ate(pessoa.corpo.position).normalized()
		return Vector3.ZERO
	var vai := _seguir(dados()["passeio"])
	if vai != Vector3.ZERO:
		_medo_s = ESPIA_S
		return vai
	if _medo_s <= 0:
		medo = Medo.NADA
	return Vector3.ZERO

func _me_ve(pessoa: Pessoa) -> bool:
	return pessoa != null and Atencao.ve_daqui(corpo.mundo, pessoa.corpo.position + Vector3.UP * 1.6, corpo.position + Vector3.UP * 0.9)

# Pra onde a pessoa não vê, e longe dela. Sem ter pra onde ir, fica e se encolhe.
func _fugir() -> void:
	if medo != Medo.FOGE:
		Sons.tocar("pavor", corpo.position)
	medo = Medo.FOGE
	_fuga_em = 1.0
	_graca = ""
	var aqui := Vector3i((corpo.position + Vector3.UP * 0.1).floor())
	var chao := Trilha.chao(corpo.mundo, aqui, FUGA, 420)
	var de := atencao.ultimo
	var melhor := aqui
	var nota := _nota_da_fuga(aqui, de) + 2.0
	for c: Vector3i in chao:
		if minf(Fauna._distancia(Trilha.meio(c), de), FUGA_BASTA) + ESCONDIDO <= nota:  # nem escondida ganharia: ver custa caro
			continue
		var n := _nota_da_fuga(c, de)
		if n > nota:
			nota = n
			melhor = c
	_caminho = Trilha.ate(chao, melhor)
	# passar do lado da pessoa pra fugir não é fugir
	for p in _caminho.slice(0, 6):
		if Fauna._distancia(p, de) < minf(1.6, _ate(de).length() - 0.2):
			_caminho.clear()
			break

func _nota_da_fuga(c: Vector3i, de: Vector3) -> float:
	var p := Trilha.meio(c)
	var escondido := not Atencao.ve_daqui(corpo.mundo, de + Vector3.UP * 1.6, p + Vector3.UP * 0.9)
	return minf(Fauna._distancia(p, de), FUGA_BASTA) + (ESCONDIDO if escondido else 0.0)

# ---------- andar por túnel ----------

func _seguir(velocidade: float) -> Vector3:
	while not _caminho.is_empty() and _ate(_caminho[0]).length() < 0.45:
		_caminho.pop_front()
	return Vector3.ZERO if _caminho.is_empty() else _ate(_caminho[0]).normalized() * velocidade

# Saiu de perto de casa: deixa um ponto a cada passo. Voltando por cima dele, apaga.
func _anotar_o_caminho() -> void:
	if casa == Vector3.INF or _ate(casa).length() < quintal * 0.6:
		_rastro.clear()
		return
	for i in _rastro.size():
		if _ate(_rastro[i]).length() < PEGADA * 0.8:
			_rastro.resize(i + 1)
			return
	if _rastro.is_empty() or _ate(_rastro[-1]).length() > PEGADA:
		_rastro.append(corpo.position)

func _de_volta() -> Array[Vector3]:
	var volta := _rastro.duplicate()
	volta.reverse()
	if casa != Vector3.INF:
		volta.append(casa)
	return volta

# ---------- calmo ----------

# Em casa: senta perto do fogo, rói osso, se coça, ri à toa e dá umas voltas.
func _passear() -> Vector3:
	if casa != Vector3.INF and _ate(casa).length() > quintal and _caminho.is_empty():
		_caminho = _de_volta()
	if not _caminho.is_empty():
		jeito = ""
		estado = Estado.ANDA
		return _seguir(dados()["passeio"] * 1.6)
	if _pensa_em <= 0:
		var sorte := fauna.sorte
		var dado := sorte.randf()
		_pensa_em = sorte.randf_range(3.0, 8.0)
		estado = Estado.ATENTO
		jeito = "senta" if dado < 0.3 else "roi" if dado < 0.5 else "coca" if dado < 0.62 else "ri" if dado < 0.7 and not _so else ""
		if jeito == "ri":
			_pensa_em = 1.6
			Sons.tocar("risada", corpo.position)
		elif jeito == "":
			var giro := sorte.randf() * TAU
			_ir_pra((casa if casa != Vector3.INF else corpo.position) + Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(1.5, minf(quintal, 4.5)))
	if estado != Estado.ANDA:
		if fogo != Vector3.INF and jeito != "":
			_encara = _ate(fogo).normalized()
		return Vector3.ZERO
	var falta := _ate(_destino)
	if falta.length() < 0.5:
		estado = Estado.ATENTO
		_pensa_em = minf(_pensa_em, 0.5)
		return Vector3.ZERO
	return _em_volta_do_fogo(falta.normalized()) * dados()["passeio"]

func _em_volta_do_fogo(pra: Vector3) -> Vector3:
	var sai := -_ate(fogo) if fogo != Vector3.INF else Vector3.INF
	return (pra + sai.normalized() * 1.5).normalized() if sai.length() < 1.0 else pra

func repara() -> float:
	return 0.75 if jeito != "" else 1.0

# ---------- desenho ----------

func _jeito_de_agora() -> String:
	if vida <= 0:
		return ""
	match medo:
		Medo.FOGE:
			return "encolhe" if _caminho.is_empty() else "apavora"
		Medo.ESCONDE:
			return "encolhe"
		Medo.ESPIA:
			return "espia"
	if _susto > 0:
		return "susto"
	if atencao.fase == Atencao.Fase.BRAVO:
		return _graca if _graca != "" else ("foge_rindo" if _acertou else "apavora") if _corre > 0 else ""
	return super()

func _animar(dt: float) -> void:
	_passo += dt * lerpf(6.0, 19.0, _ritmo)
	_partes["panela"].visible = lider
	_partes["topete"].visible = not lider
	_corpo_do_goblin.passar(ataque, _jeito_de_agora(), atencao.raiva, _ritmo, _passo, dt)
	_corpo_do_goblin.vestir(_modelo, _inclina * _forca, _treme)

func _cair(pra: Vector3) -> void:
	for m: MeshInstance3D in _partes.values():
		m.material_overlay = null
	super(pra)
