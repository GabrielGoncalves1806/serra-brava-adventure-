extends Animal
class_name Morcego
# O da caverna. Dorme pendurado no teto, embrulhado nas asas. Barulho faz ele abrir o olho; luz faz ele vir: guincha, abre as asas e voa. Apagou a luz, perde a graça.
# Em bando, um mergulha por vez; os outros rodam por cima. Depois do mergulho fica zonzo na altura da espada.
# Voa sem `CorpoVoxel.mover`: nada de gravidade nem degrau, mas não atravessa nada. Funciona em qualquer lugar que tenha teto, e na sala de uma dungeon não sai da `cerca`.

const ACELERA := 7.0          # quão depressa muda de rumo
const PASSO := 0.3            # m: nenhum passo pula uma parede
const TETO_ATE := 10          # m acima em que procura onde se pendurar
const FOGE_DE := 3.0          # m: esperando a vez, ninguém fica ao alcance da espada
const RONDA := [3.9, 1.9]    # m da pessoa e m do chão dela, esperando a vez
const MIRA := [2.7, 1.25]     # e de onde mergulha
const PARTE_DE := [1.7, 3.5]  # m, de longe a perto demais
const FRENTE := 1.2             # rad: mergulha de onde a pessoa vê, até tantos pra cada lado de pra onde ela olha
const PROCURA_FRENTE_S := 3.2 # s tentando; não deu, vai de onde está
const PEITO := 0.75           # m do pé da pessoa até a barriga dele, no fim do mergulho
const ZONZO := 0.7            # m do chão, depois de mergulhar
const VOLTA_PRA_TRAS := 3.2   # m/s, batendo em alguém
const PRESO_S := 0.5          # s sem sair do lugar: tenta outro rumo
const SEM_RETO_S := 2.5       # agarrou: por este tempo só anda pelo caminho, senão sai dele e agarra de novo
const DESISTE := 5.0          # s preso, e vai embora
const PROCURA_A_CADA := 0.8   # s: achar caminho custa caro
const CAMINHO := 22           # passos de `Trilha`
const SOBE_NO := 1.2          # m do chão em que segue um caminho
const VOLTA_S := 14.0         # sem achar o teto dele neste tempo, aparece lá, se ninguém estiver vendo
const BATE_ASA_S := 0.62

var poleiro := Vector3.INF    # onde se pendura
var pendurado := false
var velocidade := Vector3.ZERO
var preso := 0.0              # s querendo ir e não saindo do lugar
var _procurou := false        # já olhou o teto
var _canto := Vector3.INF     # pra onde voa agora
var _sem_reto := 0.0
var _troca_em := 0.0
var _caminho: Array[Vector3] = []
var _busca_em := 0.0
var _voltando := 0.0
var _dt := 0.0                # deste passo
var _querendo := 0.0          # s procurando a frente da pessoa
var _asa_em := 0.0
var _corpo_do_morcego := PoseDeMorcego.new()
var _palpebras: MeshInstance3D

static var _palpebra: ArrayMesh

func _montar_modelo() -> void:
	var pivo := func(nome: String) -> Vector3: return Modelos.partes(modelo())[nome]["pivo"]
	var tronco := _por_parte("corpo", _modelo)
	_por_parte("cabeca", tronco, pivo.call("corpo"))
	for lado: String in ["_d", "_e"]:
		_por_parte("ponta" + lado, _por_parte("asa" + lado, tronco, pivo.call("corpo")), pivo.call("asa" + lado))
	_corpo_do_morcego.montar(_partes)
	_palpebras = MeshInstance3D.new()
	_palpebras.mesh = _malha_da_palpebra()
	_partes["cabeca"].add_child(_palpebras)
	_lado = 1.0 if fauna.sorte.randf() < 0.5 else -1.0

# Uma bolinha da cor do pelo por cima de cada olho: é o que diz que ele dorme.
static func _malha_da_palpebra() -> ArrayMesh:
	if _palpebra == null:
		var bola := SphereMesh.new()
		bola.radius = 0.066
		bola.height = 0.132
		bola.radial_segments = 8
		bola.rings = 4
		var a := bola.get_mesh_arrays()
		var malha := Malha.new()
		for lado: float in [-1.0, 1.0]:
			var onde := Vector3(0.09 * lado, 0.095, 0.172)
			for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
				var q := [0, 1, 2].map(func(k: int) -> Vector3: return a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][i + k]] + onde)
				malha.triangulo(q[0], q[1], q[2], Color("#4c5580"))
		_palpebra = malha.fechar()
	return _palpebra

# No escuro ele só ouve. Em dungeon a luz é da sala.
func ve_luz(pessoa: Pessoa) -> bool:
	return pessoa != null and (cerca.has_volume() or pessoa.alumia())

func repara() -> float:
	var pessoa := Jogo.mais_perto(corpo.position)
	return 0.0 if not ve_luz(pessoa) or pendurado and _outra_briga(pessoa) else 1.0

# Já tem goblin ou golem em cima dela: ele espera a vez dele.
func _outra_briga(pessoa: Pessoa) -> bool:
	return fauna.bichos.any(func(a: Animal) -> bool:
		return not a is Morcego and a.atencao != null and a.atencao.fase == Atencao.Fase.BRAVO and _ate(a.corpo.position).length() < 24.0 and pessoa.corpo.position.distance_to(a.corpo.position) < 14.0)

# Sem luz não tem briga. E pra fora da caverna ele não vai.
func briga_em(p: Vector3) -> bool:
	return ve_luz(Jogo.mais_perto(p)) and (cerca.has_volume() or corpo.mundo.fundo(p + Vector3.UP) > 1.0)

func _golpe_da_vez() -> Dictionary:
	return dados()["golpe"]

func _physics_process(dt: float) -> void:
	_dt = dt
	if enrolado > 0:
		pendurado = false
		velocidade = Vector3.ZERO
	if _na_teia(dt):
		return
	if not _procurou:
		_procurar_teto()
	if _trava > 0:
		_trava -= dt
		_de = corpo.position
		return
	_brabo = maxf(0.0, _brabo - dt)
	_alvejado -= dt
	_troca_em -= dt
	_busca_em -= dt
	_sem_reto = SEM_RETO_S if preso > PRESO_S else _sem_reto - dt
	ataque.descansar(dt)
	var quer := _atacar(dt) if ataque.ativo() else _decidir(dt)
	if _empurrao > 0:
		_empurrao -= dt
		pendurado = false
		velocidade = _longe_de(_empurra_de) * 6.0 + Vector3.UP * 0.8
	elif ataque.fase == Ataque.Fase.BATE:
		velocidade = quer
	else:
		velocidade = velocidade.lerp(quer, 1.0 - exp(-ACELERA * dt))
	_de = corpo.position
	if pendurado:
		velocidade = Vector3.ZERO
	else:
		_voar(velocidade + (_abrir_espaco() * 0.3 if preso < 0.2 else Vector3.ZERO), dt)  # de frente num túnel, dois que se empurram não passam nunca
		var andou := corpo.position.distance_to(_de)
		preso = preso + dt if not ataque.ativo() and quer.length() > 0.8 and andou < quer.length() * dt * 0.25 else maxf(0.0, preso - dt * 2.0)
	_ritmo = clampf(velocidade.length() / 5.0, 0.0, 1.0)
	var olha := ataque.rumo if ataque.ativo() else _encara if _encara != Vector3.ZERO else Vector3(velocidade.x, 0, velocidade.z)
	if olha.length() > 0.2 or _encara != Vector3.ZERO:
		_virar(olha, dt)
	_encara = Vector3.ZERO
	_bater_asa(dt)

# ---------- voar ----------

# Anda no ar, um eixo por vez: o que bate para, e o resto escorrega pela parede.
func _voar(v: Vector3, dt: float) -> void:
	if corpo._colide_em(corpo.position) and not _sair_da_pedra():
		return
	var passos := ceili(v.length() * dt / PASSO)
	for i in passos:
		for eixo in 3:
			var d := Vector3.ZERO
			d[eixo] = v[eixo] * dt / passos
			if corpo._colide_em(corpo.position + d):
				velocidade[eixo] = 0.0
			else:
				corpo.position += d
	if cerca.has_volume():
		var beira := Vector3(corpo.largura, 0, corpo.largura) / 2.0
		corpo.position = corpo.position.clamp(cerca.position + beira, cerca.end - beira - Vector3.UP * corpo.altura)
		_ficar_no_curral()

# Puseram um bloco em cima dele: vai pro vão mais perto, e nunca pra fora da caverna por cima.
func _sair_da_pedra() -> bool:
	pendurado = false
	for longe: float in [0.3, 0.6, 1.0, 1.5]:
		for k in 26:
			var i := k if k < 13 else k + 1
			var lado := Vector3(i % 3 - 1, i / 9 - 1, i / 3 % 3 - 1).normalized() * longe
			if not corpo._colide_em(corpo.position + lado):
				corpo.position += lado
				return true
	return false

func _livre_ate(p: Vector3) -> bool:
	return Golpe.livre(corpo.mundo, _meio(), p + Vector3.UP * corpo.altura / 2.0)

func _meio() -> Vector3:
	return corpo.position + Vector3.UP * corpo.altura / 2.0

# Voando reto até lá.
func _ir_ate(p: Vector3, rapidez: float) -> Vector3:
	var falta := p - corpo.position
	return falta.limit_length(1.0) * rapidez if falta.length() > 0.12 else Vector3.ZERO

# Um lugar no ar em volta de `centro`, o mais perto de `giro`: cabe ele, ele chega lá reto, e dá pra ver a pessoa de lá. INF = nenhum.
func _vaga(centro: Vector3, longe: float, alto: float, giro: float) -> Vector3:
	for perto: float in [1.0, 0.75]:
		for desvio: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
			for desce: float in [0.0, 0.5, 0.9]:
				var p := centro + Vector3(sin(giro + desvio), 0, cos(giro + desvio)) * longe * perto + Vector3.UP * (alto - desce)
				if corpo._colide_em(p) or not na_cerca(p):
					continue
				if Golpe.livre(corpo.mundo, centro + Vector3.UP * 1.2, p + Vector3.UP * corpo.altura / 2.0) and _livre_ate(p):
					return p
	return Vector3.INF

# ---------- com gente ----------

func _decidir(dt: float) -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if not pendurado and cerca.has_volume() and pessoa != null and not _fora_da_cerca(pessoa):  # sala trancada só abre quando todos caem: não pode cansar e ir pro teto
		_brabo = maxf(_brabo, 1.0)
	var quer: Variant = atencao.passo(dt)
	if quer == null:
		return _passear()
	if atencao.fase != Atencao.Fase.BRAVO:
		if pendurado:
			return Vector3.ZERO
		return _seguir_ou_ir(atencao.ultimo + Vector3.UP * RONDA[1], dados()["passeio"]) if atencao.fase == Atencao.Fase.PROCURA else Vector3.UP * sin(_passo * 0.3) * 0.2
	return quer

# Pra onde ela olha, em rad. Quem joga olha pela câmera: parado, o corpo não vira junto.
static func _olha(pessoa: Pessoa) -> float:
	if pessoa is Jogador and (pessoa as Jogador).camera_rig.modo != CameraRig.Modo.CIMA:
		var pra := (pessoa as Jogador).camera_rig.direcao(Vector2(0, -1))
		return atan2(pra.x, pra.z)
	return pessoa.boneco.rotation.y

# Bravo: na vez dele vai pra frente da pessoa e mergulha; fora dela, roda por cima.
func _investir() -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	pendurado = false
	_voltando = 0.0
	var pe := pessoa.corpo.position
	var falta := _ate(pe)
	_encara = falta.normalized()
	if preso > DESISTE:
		_brabo = 0.0
		preso = 0.0
		atencao.desistir()
		return Vector3.ZERO
	_avanca = ataque.pronto() and (_avanca or _tem_vez())
	_querendo = _querendo + _dt if _avanca else 0.0
	if not _livre_ate(pe + Vector3.UP * 0.9) or _sem_reto > 0 and falta.length() > PARTE_DE[1]:
		return _seguir_ou_ir(pe + Vector3.UP * SOBE_NO, dados()["corrida"])
	_caminho.clear()
	var na_frente := absf(angle_difference(atan2(-falta.x, -falta.z), _olha(pessoa))) < FRENTE
	if _avanca and (na_frente or _querendo > PROCURA_FRENTE_S) and falta.length() > PARTE_DE[0] and falta.length() < PARTE_DE[1] and absf(corpo.position.y - pe.y - MIRA[1]) < 0.8:
		ataque.comecar(_golpe_da_vez())
		return Vector3.ZERO
	if not _avanca and falta.length() < FOGE_DE and preso < PRESO_S:
		_canto = Vector3.INF
		return (-_encara + Vector3.UP * (0.6 if corpo.position.y < pe.y + RONDA[1] else 0.0)).rotated(Vector3.UP, _lado * 0.5) * dados()["corrida"]
	if not _avanca and preso > PRESO_S:  # agarrou numa quina: para, respira e tenta pelo outro lado
		preso = 0.0
		_lado = -_lado
		_canto = corpo.position
		_troca_em = 0.6
	if _troca_em <= 0 or _canto == Vector3.INF or preso > PRESO_S or corpo.position.distance_to(_canto) < 0.4:
		_troca_em = 0.3 if _avanca else fauna.sorte.randf_range(0.7, 1.2)
		if preso > PRESO_S:
			_lado = -_lado
		var giro := atan2(-falta.x, -falta.z)
		if _avanca:  # de frente, onde ela vê o aviso
			_canto = _vaga(pe, MIRA[0], MIRA[1], giro if na_frente else _olha(pessoa))
		else:
			_canto = _vaga(pe, RONDA[0] + fauna.sorte.randf_range(-0.3, 0.5), RONDA[1] + fauna.sorte.randf_range(-0.2, 0.4), giro + _lado * fauna.sorte.randf_range(0.7, 1.4))
	if _canto == Vector3.INF and not _avanca:  # sem pra onde ir: espera ali mesmo
		return Vector3.UP * sin(_passo * 0.3) * 0.2
	if _canto == Vector3.INF:
		return _ir_ate(pe + Vector3.UP * MIRA[1], dados()["corrida"]) if falta.length() > PARTE_DE[0] else -_encara * dados()["passeio"]
	return _ir_ate(_canto, dados()["corrida"] * (1.4 if _avanca else 0.75))

func _atacar(dt: float) -> Vector3:
	var pessoa := Jogo.mais_perto(corpo.position)
	var antes := ataque.fase
	var acertos := ataque.acertos
	var quer := ataque.passo(dt)
	_avanca = ataque.armado()
	var pe := pessoa.corpo.position if pessoa != null else corpo.position
	match ataque.fase:
		Ataque.Fase.AVISA:  # para no ar, um pouco pra trás, com as asas abertas
			return Vector3(0, clampf((pe.y + MIRA[1] - corpo.position.y) * 3.0, -1.5, 1.5), 0) - ataque.rumo * (0.5 if ataque.p > 0.5 else 0.0)
		Ataque.Fase.BATE:
			if antes == Ataque.Fase.AVISA:
				Sons.tocar("asas", corpo.position)
			var falta: float = (1.0 - ataque.p) * ataque.golpe["bate"]
			return quer + Vector3.UP * clampf((pe.y + PEITO - corpo.position.y) / maxf(0.08, falta), -7.0, 7.0)
	if ataque.acertos != acertos or antes == Ataque.Fase.BATE and _ate(pe).length() < 1.3:
		velocidade = -ataque.rumo * VOLTA_PRA_TRAS
	var alto := 0.1 if ataque.tonto > 0 else ZONZO
	return Vector3(0, clampf((_chao_embaixo() + alto - corpo.position.y) * 4.0, -2.5, 2.5), 0)

func _chao_embaixo() -> float:
	for y in range(floori(corpo.position.y), floori(corpo.position.y) - 6, -1):
		if corpo.mundo.barra(Vector3i(floori(corpo.position.x), y - 1, floori(corpo.position.z))):
			return y
	return corpo.position.y - ZONZO

# De cima de um pilar ou do fundo de um buraco, tanto faz: ele voa.
func _alcanca(pessoa: Pessoa) -> bool:
	return pessoa != null and not _fora_da_cerca(pessoa)

# Até lá reto, se dá; senão pelo chão da caverna, na altura do ombro.
func _seguir_ou_ir(ate: Vector3, rapidez: float) -> Vector3:
	if _livre_ate(ate) and _sem_reto <= 0:
		_caminho.clear()
		return _ir_ate(ate, rapidez)
	if _caminho.is_empty() and _busca_em <= 0:
		_busca_em = PROCURA_A_CADA
		_caminho = _achar_caminho(ate)
	if preso > PRESO_S and _busca_em <= 0:
		_caminho.clear()
	while not _caminho.is_empty() and corpo.position.distance_to(_caminho[0]) < 0.3:
		_caminho.pop_front()
	return Vector3.ZERO if _caminho.is_empty() else _ir_ate(_caminho[0], rapidez)

func _achar_caminho(ate: Vector3) -> Array[Vector3]:
	var de := _pisada(corpo.position)
	var alvo := _pisada(ate)
	var caminho: Array[Vector3] = []
	if de == Vector3i.MIN or alvo == Vector3i.MIN:
		return caminho
	var veio := Trilha.chao(corpo.mundo, de, CAMINHO, 420)
	if not veio.has(alvo):  # longe demais: vai até o mais perto dela que conhece
		var melhor := de
		for c: Vector3i in veio:
			if (c - alvo).length_squared() < (melhor - alvo).length_squared():
				melhor = c
		alvo = melhor
	caminho.append(Trilha.meio(de) + Vector3.UP * SOBE_NO)  # pelo meio das células: cortando quina ele agarra na parede
	for p in Trilha.ate(veio, alvo):
		caminho.append(p + Vector3.UP * SOBE_NO)
	return caminho

# A célula de pisar embaixo deste ponto.
func _pisada(p: Vector3) -> Vector3i:
	var c := Vector3i((p + Vector3.UP * 0.2).floor())
	for k in 8:
		if corpo.mundo.barra(c + Vector3i.DOWN):
			return c if not corpo.mundo.barra(c) else Vector3i.MIN
		c.y -= 1
	return Vector3i.MIN

func sossegar(_de_quem: Vector3) -> void:
	_avanca = false
	_canto = Vector3.INF
	_caminho.clear()
	_voltando = 0.0

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	pendurado = false
	super(dano, de, forca, rende)

# ---------- em casa ----------

# Olha pra cima de onde está e se pendura. Sem teto, fica voando por ali mesmo.
func _procurar_teto() -> void:
	_procurou = true
	var c := Vector3i((corpo.position + Vector3.UP * 0.1).floor())
	for k in TETO_ATE:
		if corpo.mundo.barra(c + Vector3i(0, k + 1, 0)):
			pendurar_em(Vector3(corpo.position.x, c.y + k + 1, corpo.position.z))
			return
	poleiro = corpo.position + Vector3.UP * 2.0

# teto = o ponto da pedra em que se agarra.
func pendurar_em(teto: Vector3) -> void:
	_procurou = true
	poleiro = teto - Vector3.UP * (corpo.altura + 0.01)
	corpo.position = poleiro
	_de = poleiro
	position = poleiro
	pendurado = not corpo._colide_em(poleiro)
	jeito = "dorme"

func _passear() -> Vector3:
	if pendurado:
		jeito = "dorme"
		return Vector3.ZERO
	jeito = ""
	_voltando += _dt
	if corpo.position.distance_to(poleiro) < 0.35:
		if corpo.mundo.barra(Vector3i((poleiro + Vector3.UP * (corpo.altura + 0.1)).floor())):
			corpo.position = poleiro
			pendurado = true
			preso = 0.0
			return Vector3.ZERO
		_procurou = false  # quebraram o teto dele: acha outro
		return Vector3.ZERO
	if _voltando > VOLTA_S and not fauna.a_vista(corpo.position) and not fauna.a_vista(poleiro):
		corpo.position = poleiro
		return Vector3.ZERO
	return _seguir_ou_ir(poleiro, dados()["passeio"] * 1.6)

# ---------- desenho ----------

func _process(dt: float) -> void:
	super(dt)
	position = _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())

func _bater_asa(dt: float) -> void:
	if pendurado or ataque.fase == Ataque.Fase.BATE:
		return
	_asa_em -= dt
	if _asa_em <= 0:
		_asa_em = BATE_ASA_S * fauna.sorte.randf_range(0.9, 1.2)
		Sons.tocar("asas", corpo.position)

func _animar(dt: float) -> void:
	_passo += dt * lerpf(15.0, 24.0, _ritmo)
	_corpo_do_morcego.passar(ataque, _jeito_de_agora(), atencao.raiva, _ritmo, _passo, pendurado, dt)
	_palpebras.visible = pendurado and atencao.fase == Atencao.Fase.CALMO or fmod(_passo, 61.0) < 1.6  # e pisca
	_corpo_do_morcego.vestir(_modelo, corpo.altura, _inclina * _forca, _treme)

func _cair(pra: Vector3) -> void:
	for m: MeshInstance3D in _partes.values():
		m.material_overlay = null
	super(pra)
