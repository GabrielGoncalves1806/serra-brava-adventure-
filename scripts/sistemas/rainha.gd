extends Animal
class_name Rainha
# A Aranha-rainha, no ninho da árvore oca. Mora de barriga pros fios da TeiaDaRainha: de baixo só se vê o casco, e golpe nenhum passa dele. Quem corta os cabos
# (no toco, no nó, ou fazendo ela mergulhar ou varrer o toco) derruba ela de costas, e aí a marca da barriga aparece: é só ali que ela apanha.
# Depois se vira, briga um pouco no chão, sobe pelo fio e tece de novo, noutros tocos. Da metade da vida em diante são quatro cabos, e os casulos que ninguém quebrou se abrem.
# Os números da luta moram em ESPECIES e em data/masmorras.json; o corpo, em CorpoDeRainha.

enum Modo { NADA, ALTO, MERGULHA, CHAO, SOBE, CAI }

const TEIA := 5.7           # m do chão à teia
const SOBE_V := 3.4         # m/s, no fio
const AMEACA_S := 1.5
const FURIA_S := 1.8
const NO_CHAO_S := 7.0      # quanto briga no chão antes de subir
const NO_CHAO_GOLPES := 2
const PERTO := 4.0          # m: aqui ela varre; mais longe, pula
const CORTA := 2.6          # m do toco: mergulhou ali, rasga o cabo
const NO_RAIO := 0.55       # m em volta do nó que brilha: flecha que passa por ele corta
const GRUDA_S := 1.9
const MIRA_ATE := 13.0      # m
const DEGRAU := 0.6         # m acima do chão do ninho: na escada ela não pula, cospe
const ARCO := 1.6           # m que sobe no meio do pulo
const GANCHO := 7.4         # m do chão, na parede
const FILHOTES := 3         # vivos ao mesmo tempo
const VIRA_S := 5.0
const FLECHA := 2.8
const QUEDA := {"avisa": 0.5, "bate": 0.1, "descansa": VIRA_S, "folga": 0.5, "alcance": 0.0, "jeito": "queda", "som": "rainha_cai"}

var modo := Modo.NADA
var golpe_atual := ""
var furia := false
var teia := TeiaDaRainha.new()
var filhotes: Array[Animal] = []
var _tocos: Array[AmarraDaRainha] = []   # os seis do ninho
var _com_cabo: Array[AmarraDaRainha] = []
var _rodada := 0
var _golpes_no_chao := 0
var _no_chao_ha := 0.0
var _ameaca := 0.0
var _espera := 0.0        # s até nascer o próximo filhote
var _cai_v := 0.0
var _piso := 0.0
var _hub := Vector3.ZERO
var _sai := Vector3.ZERO  # de onde pulou
var _alvo := Vector3.ZERO
var _era := Atencao.Fase.CALMO
var _corpo := CorpoDeRainha.new()
var _chao := MarcaNoChao.new()
var _cuspe := CuspeDeTeia.new()
var _pisou := 0

func _montar_modelo() -> void:
	_corpo.montar(_modelo)
	_partes = {"pele": _corpo.corpo.pele}
	add_child(_chao)
	add_child(_cuspe)
	add_child(teia)

# O clarão de quem apanhou é da própria pele.
func _piscar(dt: float) -> void:
	if _pisca > 0:
		_pisca -= dt
		_corpo.corpo.pintar(&"pisca", 1.0 if _pisca > 0 else 0.0)

func pele_dobrada() -> Esqueleto:
	return _corpo.corpo

func _junta(parte: String) -> Node3D:
	return _corpo.corpo.prender(parte)

func _pivo(parte: String) -> Vector3:
	return _corpo.corpo.casa(parte)

# ---------- a teia ----------

func _instalar() -> void:
	var sala := cerca if cerca.has_volume() else AABB(corpo.position - Vector3(12, 1, 12), Vector3(24, 12, 24))
	_piso = _piso_em(corpo.position)
	_hub = Vector3(corpo.position.x, _piso + TEIA, corpo.position.z)
	_tocos = AmarraDaRainha.de(corpo.mundo, sala)
	_tocos.sort_custom(func(a: AmarraDaRainha, b: AmarraDaRainha) -> bool: return _giro_de(a) < _giro_de(b))
	for o in OvoDaRainha.de(corpo.mundo, sala):
		o.refazer()
	_tecer()
	modo = Modo.ALTO
	corpo.position = _hub - Vector3.UP * PoseDeRainha.ALTO
	_de = corpo.position

func _giro_de(a: AmarraDaRainha) -> float:
	return atan2(a.position.z - _hub.z, a.position.x - _hub.x)

# Cabos novos, em tocos que não são os da vez passada, espalhados em volta: a roda nunca fica torta de nascença.
func _tecer() -> void:
	for a in _tocos:
		a.desligar()
	_com_cabo.clear()
	var quantos := mini(4 if furia else 3, _tocos.size())
	for k in quantos:
		_com_cabo.append(_tocos[(floori(k * _tocos.size() / float(quantos)) + _rodada) % _tocos.size()])
	_rodada += 1
	var embaixo: Array[Vector3] = []
	var ganchos: Array[Vector3] = []
	for k in _com_cabo.size():
		embaixo.append(_com_cabo[k].topo())
		var fora := (_com_cabo[k].position - _hub) * Vector3(1, 0, 1)
		ganchos.append(Vector3(_hub.x, _piso + GANCHO, _hub.z) + fora * 1.04)
		_com_cabo[k].ligar(_cortaram.bind(k))
	teia.tecer(_hub, _piso, embaixo, ganchos)

func _cortaram(_com_fogo: bool, k: int) -> void:
	teia.cortar(k)
	Sons.tocar("teia_arrebenta", _com_cabo[k].topo() + Vector3.UP * 2.0)
	if teia.inteiros() > 0:
		_treme = 0.4
		return
	_perder_a_teia()

# Acabaram os cabos. No alto, despenca; no chão, a teia cai por cima e enrola ela; no meio do pulo, chega primeiro.
func _perder_a_teia() -> void:
	if vida <= 0 or caida():
		return
	match modo:
		Modo.ALTO, Modo.SOBE:
			_despencar()
		Modo.MERGULHA when ataque.fase == Ataque.Fase.AVISA:
			_despencar()
		Modo.CHAO:
			_virar_de_costas()

func _despencar() -> void:
	ataque.largar()
	_ameaca = 0.0
	modo = Modo.CAI
	_cai_v = 0.0
	Sons.tocar("rainha_chia", corpo.position)

func caida() -> bool:
	return golpe_atual == "queda" and ataque.ativo()

func _virar_de_costas() -> void:
	modo = Modo.CHAO
	golpe_atual = "queda"
	ritmo.parar()
	_ameaca = 0.0
	ataque.derrubar(QUEDA)
	ponto.abrir()
	_treme = 0.4
	Sons.tocar("rainha_cai", corpo.position)
	Ogro.tremer(corpo.position, 6.0)
	_poeira_em_volta(corpo.position, 9, 1.7)

func _poeira_em_volta(onde: Vector3, n: int, raio: float) -> void:
	if is_inside_tree():
		for i in n:
			var pra := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n)
			Lascas.poeira(corpo.mundo, Mundo.Bloco.TERRA, onde + pra * raio + Vector3.UP * 0.2, pra)

# Uma flecha que passe pelo nó corta o cabo e segue.
func _olhar_as_flechas(dt: float) -> void:
	if Jogo.flechas == null:
		return
	for f in Jogo.flechas.voando():
		for k in teia.cabos.size():
			if teia.cabos[k].inteiro and teia.cabos[k].p >= 1.0:
				var de: Vector3 = f.position - f.velocidade * dt * 1.2
				if Geometry3D.get_closest_point_to_segment(teia.no_de(k), de, f.position).distance_to(teia.no_de(k)) < NO_RAIO:
					_com_cabo[k].romper()

# ---------- o que ela faz ----------

func _physics_process(dt: float) -> void:
	if modo == Modo.NADA:
		_instalar()
	_olhar_as_flechas(dt)
	teia.passar(dt)
	var antes := corpo.position
	if modo != Modo.CHAO:
		corpo.velocidade_y = 0.0
	super(dt)
	if modo != Modo.CHAO:
		corpo.velocidade_y = 0.0
		corpo.position = antes
		_no_ar(dt)
		_de = antes
	_chocar(dt)

# Fora do chão quem manda no lugar é isto, e não o andar dos bichos.
func _no_ar(dt: float) -> void:
	match modo:
		Modo.ALTO:
			corpo.position = corpo.position.lerp(teia.agora() - Vector3.UP * PoseDeRainha.ALTO, 1.0 - exp(-9.0 * dt))
		Modo.SOBE:
			var alto := teia.agora() - Vector3.UP * PoseDeRainha.ALTO
			corpo.position.y = move_toward(corpo.position.y, alto.y, SOBE_V * dt)
			var falta := (alto - corpo.position) * Vector3(1, 0, 1)
			corpo.position += falta.limit_length(SOBE_V * 1.4 * dt)
			if absf(corpo.position.y - alto.y) < 0.05 and falta.length() < 0.4:
				modo = Modo.ALTO
		Modo.CAI:
			_cai_v += 24.0 * dt
			corpo.position.y = maxf(_piso, corpo.position.y - _cai_v * dt)
			if corpo.position.y <= _piso:
				_virar_de_costas()
		Modo.MERGULHA:
			if ataque.fase == Ataque.Fase.AVISA:
				corpo.position = corpo.position.lerp(teia.agora() - Vector3.UP * PoseDeRainha.ALTO, 1.0 - exp(-9.0 * dt))
				_sai = corpo.position
			elif ataque.fase == Ataque.Fase.BATE:
				var u := minf(1.0, ataque.p / Ataque.CAI)
				corpo.position = _sai.lerp(_alvo, u)
				corpo.position.y = lerpf(_sai.y, _alvo.y, u * u) + sin(u * PI) * ARCO * (1.0 - u)

func rosnando() -> bool:
	return _ameaca > 0

func _decidir(dt: float) -> Vector3:
	_ameaca -= dt
	var quer: Variant = atencao.passo(dt)
	_era = atencao.fase if atencao.fase != Atencao.Fase.BRAVO else _era
	if modo == Modo.CHAO and atencao.fase == Atencao.Fase.CALMO:   # foram embora: volta pro alto
		_subir()
	return Vector3.ZERO if quer == null or modo != Modo.CHAO else quer

func _ameacar(quanto: float) -> void:
	_ameaca = quanto
	Sons.tocar("rainha_chia", corpo.position)
	Ogro.tremer(corpo.position, 2.5)

# De arco só cabem umas quatro por queda: na barriga mole a flecha entra fundo.
func sofre(com: StringName) -> float:
	return FLECHA if Dados.item(com).has("flecha") else 1.0

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida <= 0:
		_largar_tudo()
	elif not furia and vida < vida_cheia() * dados()["furia"]["abaixo"]:
		furia = true
		ritmo.comecar()
		_espera = 0.0

func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if _era != Atencao.Fase.BRAVO:
		_era = Atencao.Fase.BRAVO
		_ameacar(AMEACA_S)
	if golpe_atual == "queda" and not ataque.ativo():   # acabou de se virar
		golpe_atual = ""
		_golpes_no_chao = 0
		_no_chao_ha = 0.0
		_corpo.brava = 1.0 if furia else 0.0
		if furia:
			_ameacar(FURIA_S)
	if rosnando() or not ataque.pronto():
		return Vector3.ZERO
	match modo:
		Modo.ALTO:
			_atacar_do_alto(pessoa)
		Modo.CHAO:
			return _brigar_no_chao(pessoa, falta)
	return Vector3.ZERO

func _atacar_do_alto(pessoa: Pessoa) -> void:
	var ordem: Array = dados()["furia"]["sequencia"] if furia else dados()["sequencia"]
	var qual := ritmo.proximo(ordem)
	_bater("cuspe" if qual == "mergulho" and not _da_pra_pular(pessoa) else qual)
	if golpe_atual == "mergulho":
		modo = Modo.MERGULHA

func _brigar_no_chao(pessoa: Pessoa, falta: Vector3) -> Vector3:
	_no_chao_ha += get_physics_process_delta_time() if is_inside_tree() else 1.0 / 60.0
	if teia.inteiros() == 0 or _golpes_no_chao >= NO_CHAO_GOLPES + (1 if furia else 0) or _no_chao_ha > NO_CHAO_S:
		_subir()
		return Vector3.ZERO
	if falta.length() < PERTO:
		_golpes_no_chao += 1
		_bater("varrida")
	elif not _da_pra_pular(pessoa):
		_golpes_no_chao += 1
		_bater("cuspe")
	elif falta.length() < dados()["golpes"]["bote"]["de"]:
		_golpes_no_chao += 1
		_bater("bote")
	else:
		return _encara * (dados()["furia"]["corrida"] if furia else dados()["corrida"])
	return Vector3.ZERO

# Sem nenhum cabo inteiro, tece outros enquanto sobe: nunca falta o que cortar.
func _subir() -> void:
	if teia.inteiros() == 0:
		_tecer()
	modo = Modo.SOBE
	Sons.tocar("estica", corpo.position)

func _da_pra_pular(pessoa: Pessoa) -> bool:
	return pessoa.corpo.position.y < _piso + DEGRAU + 1.4 and _piso_em(pessoa.corpo.position) < _piso + DEGRAU and _cabe(pessoa.corpo.position)

func _cabe(p: Vector3) -> bool:
	return na_cerca(Vector3(p.x, _piso + 0.1, p.z))

func _piso_em(p: Vector3) -> float:
	for y in range(floori(p.y + 0.6), floori(p.y) - 10, -1):
		if corpo.mundo.barra(Vector3i(floori(p.x), y - 1, floori(p.z))):
			return float(y)
	return p.y

func _bater(qual: String) -> void:
	golpe_atual = qual
	var golpe: Dictionary = dados()["golpes"][qual].duplicate()
	if furia:
		for tempo: String in ["avisa", "descansa"]:
			golpe[tempo] *= dados()["furia"][tempo]
	ritmo.dar(golpe, qual, furia)
	if golpe.has("longe") and qual != "varrida":
		golpe["longe"] = MIRA_ATE    # o forro da marca é largo: ela anda com a mira
	ataque.comecar(golpe)
	_chao.comecar(self, Vector3(corpo.position.x, _piso, corpo.position.z))
	_mirar_nele()

# O círculo vai onde a pessoa está, até a mira travar.
func _mirar_nele() -> void:
	if not ataque.golpe.has("longe") or golpe_atual == "varrida" or ataque.preso():
		return
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return
	var longe := minf(_ate(pessoa.corpo.position).length(), MIRA_ATE)
	if golpe_atual != "cuspe":     # pulando, não sai do ninho nem sobe na escada
		while longe > 0.3 and (not _cabe(corpo.position + ataque.rumo * longe) or _piso_em(_embaixo() + ataque.rumo * longe + Vector3.UP) > _piso + DEGRAU):
			longe -= 0.3
	ataque.golpe["longe"] = longe
	_alvo = _embaixo() + ataque.rumo * longe

func _embaixo() -> Vector3:
	return Vector3(corpo.position.x, _piso, corpo.position.z)

func _atacar(dt: float) -> Vector3:
	var antes := ataque.fase
	var quer := ataque.passo(dt)
	_avanca = ataque.armado()
	if ataque.fase == Ataque.Fase.AVISA:
		_mirar_nele()
		_sai = corpo.position
	if antes == Ataque.Fase.AVISA and ataque.fase == Ataque.Fase.BATE:
		_soltar_o_golpe()
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		_acabou()
	if golpe_atual == "bote" and ataque.fase == Ataque.Fase.BATE:   # no chão, o pulo é dela, e não do corpo que anda
		return (_alvo - _sai) * Vector3(1, 0, 1) / float(ataque.golpe["bate"])
	return quer if golpe_atual == "varrida" else Vector3.ZERO

func _soltar_o_golpe() -> void:
	match golpe_atual:
		"cuspe":
			var pessoa := Jogo.mais_perto(corpo.position)
			var y := _piso_em(_alvo + Vector3.UP * ((pessoa.corpo.position.y - _piso + 0.5) if pessoa != null else 0.5))
			Sons.tocar("rainha_cospe", corpo.position)
			_cuspe.jogar(_boca(), Vector3(_alvo.x, y, _alvo.z), float(ataque.golpe["bate"]) * Ataque.CAI, float(ataque.golpe["raio"]))
		"mergulho", "bote":
			Sons.tocar("vento", corpo.position)

func _acabou() -> void:
	match golpe_atual:
		"mergulho":
			modo = Modo.CHAO
			corpo.position = _alvo
			_golpes_no_chao = 0
			_no_chao_ha = 0.0
			_bater_no_chao(5.0)
		"bote":
			_bater_no_chao(3.5)
		"varrida":   # a garra passa pelo toco que estiver no caminho, e rasga o cabo também
			for a in _com_cabo.duplicate():
				var falta := _ate(a.position)
				if a.ligada() and falta.length() < float(ataque.golpe["alcance"]) and ataque.rumo.angle_to(falta) < deg_to_rad(ataque.golpe["arco"]) / 2.0:
					a.romper()

func _bater_no_chao(forca: float) -> void:
	Sons.tocar("porretada", corpo.position)
	Ogro.tremer(corpo.position, forca)
	_poeira_em_volta(corpo.position, 6, 1.9)
	for a in _com_cabo.duplicate():    # caiu em cima do toco: a garra rasga o cabo
		if a.ligada() and _ate(a.position).length() < CORTA:
			a.romper()
	if teia.inteiros() == 0 and not caida():
		_virar_de_costas()

func acertou(pessoa: Pessoa, deu: Escudo.Defesa) -> void:
	if golpe_atual == "cuspe" and deu in [Escudo.Defesa.PASSOU, Escudo.Defesa.ABRIU] and pessoa is Jogador:
		(pessoa as Jogador).teia.grudar(GRUDA_S)

# ---------- os casulos ----------

func _chocar(dt: float) -> void:
	filhotes = filhotes.filter(func(a: Variant) -> bool: return is_instance_valid(a) and a.vida > 0)
	if not furia or vida <= 0 or caida():
		return
	_espera -= dt
	if _espera > 0 or filhotes.size() >= FILHOTES:
		return
	for o in OvoDaRainha.de(corpo.mundo, cerca):
		if o.inteiro:
			_espera = 1.2
			o.quebrar()
			var a := fauna.criar("aranhinha", Trilha.meio(o.celula))
			a.cerca = cerca
			a.curral = curral
			a.casa = casa
			a.atencao.ultimo = Jogo.mais_perto(a.corpo.position).corpo.position if Jogo.mais_perto(a.corpo.position) != null else a.corpo.position
			a.atencao.enfurecer()
			filhotes.append(a)
			return

func _largar_tudo() -> void:
	for a in _com_cabo:
		if is_instance_valid(a):
			a.desligar()
	for a in filhotes:
		if is_instance_valid(a) and a.vida > 0:
			a.apanhar(99.0, corpo.position, 1.0, false)
	filhotes.clear()

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE and vida > 0:   # foram embora no meio: ninguém fica pra trás
		for a in _com_cabo:
			if is_instance_valid(a):
				a.desligar()
		for a in filhotes:
			if is_instance_valid(a) and fauna != null and is_instance_valid(fauna):
				fauna.sumir(a)

# ---------- desenho ----------

func _cair(_pra: Vector3) -> void:
	QuedaDaRainha.cair(self, _modelo, _corpo)

func _boca() -> Vector3:
	return _corpo.corpo.pele.global_transform * _corpo.corpo.agora("dente_e").origin if is_inside_tree() else corpo.position + Vector3.UP * 1.2

func _jeito_de_agora() -> String:
	return "ameaca" if rosnando() and modo == Modo.CHAO and vida > 0 else {Modo.SOBE: "escala", Modo.CAI: "cai"}.get(modo, "tece" if modo == Modo.ALTO and teia._abre < 1.0 else "")

# Onde o pé dela encosta: nos fios, ou no chão embaixo dele.
func _apoio(p: Vector3) -> Vector3:
	if _corpo.pendurada:
		return teia.segura(p)
	return Vector3(p.x, _piso, p.z)

func _animar(dt: float) -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	var olha := Vector3.ZERO
	if pessoa != null and atencao.fase != Atencao.Fase.CALMO:
		olha = (pessoa.corpo.position + Vector3.UP * 1.2 - corpo.position).rotated(Vector3.UP, -_modelo.rotation.y)
	_corpo.pendurada = modo == Modo.ALTO or modo == Modo.MERGULHA and ataque.fase == Ataque.Fase.AVISA
	if not _corpo.segura.is_valid():
		_corpo.segura = _apoio
	_corpo.passar(ataque, _jeito_de_agora(), corpo_anda() if modo == Modo.CHAO else Vector3.ZERO, olha, dt)
	_corpo.vestir(_inclina * _forca, _treme)
	if _corpo.pisou > _pisou + 3 and is_inside_tree() and modo == Modo.CHAO:
		_pisou = _corpo.pisou
		Sons.tocar("rainha_passo", corpo.position)
	_modelo.position = Vector3.ZERO  # a Tontura balança o corpo por cima disto
	_modelo.rotation.x = 0.0
	_modelo.rotation.z = 0.0
	_chao.passar(ataque)
	if ataque.armado() and ataque.golpe.has("longe") and golpe_atual != "varrida":
		_chao.andar(Vector3(_sai.x, _piso, _sai.z) if ataque.fase == Ataque.Fase.BATE else _embaixo(), ataque.golpe["longe"])
	_chao.visible = _chao.visible and golpe_atual != "queda"

# A velocidade de verdade, no chão, medida entre dois passos da física.
func corpo_anda() -> Vector3:
	return (corpo.position - _de) * Vector3(1, 0, 1) * Engine.physics_ticks_per_second
