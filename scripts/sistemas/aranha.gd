extends Animal
class_name Aranha
# A da mata. Mora na copa, e a árvore dela tem um casulo pendurado. Quem chega perto ouve as folhas; quem fica embaixo ganha uma mancha no chão, e ela cai ali.
# Sem morar em lugar nenhum (`morar`), briga no chão como qualquer bicho.

enum Alto { NAO, ESCONDIDA, DESCE, SOBE }

const OUVE := 9.0          # m do pé da árvore em que as folhas farfalham
const PULA := 4.9          # e em que ela desce
const ESPERA := 0.4        # s com a pessoa ali
const JA_BRIGA := 14.0      # m: com outro bicho em cima da pessoa, ela espera
const ANDAR := 4.0         # m acima ou abaixo: já é outro lugar
const PENDURA := 1.7       # m do chão, no fio, antes de cair: em 1ª pessoa ainda cabe na tela, com o "!"
const SAI := 1.3           # m do meio do tronco
const ALCANCA := 4.6       # m de onde está pendurada até onde consegue cair
const DESCEU := 0.4        # em que pedaço do aviso ela já chegou no fim do fio
const PULINHO := 0.5       # m que sobe antes de cair
const RECUA_S := 0.5       # deu o bote: pula pra trás
const QUICA_S := 0.17      # caiu em cima de alguém: é jogada pra fora
const SOBE := 2.4          # m/s no fio
const SARA_S := 10.0       # escondida, de quase morta a inteira
const VOLTA_S := 16.0      # não achou o caminho da árvore: aparece lá, se ninguém estiver vendo
const FARFALHA_A_CADA := 3.5

var pe := Vector3.INF       # o chão embaixo dela
var galho := Vector3.INF    # onde fica escondida
var avisou := false         # as folhas já farfalharam pra quem está aí
var _alto := Alto.NAO
var _firme := Callable()    # a árvore ainda está de pé?
var _queda: Dictionary      # o golpe de cair, com a distância de agora
var _pendurada := Vector3.ZERO
var _alvo := Vector3.ZERO
var _perto := 0.0
var _espia_em := 0.0
var _farfalha_em := 0.0
var _recua := 0.0
var _voltando := -1.0       # Jogo.tempo em que saiu pra casa; -1 = não saiu
var _agita := 0.0           # o casulo balançando
var _t := 0.0
var _corpo_da_aranha := PoseDeAranha.new()
var _chao: MarcaNoChao
var _fio: MeshInstance3D
var _casulo: Node3D

static var _linha: CylinderMesh

func _montar_modelo() -> void:
	for nome: String in ["corpo", "cabeca"]:
		_por_parte(nome, _modelo)
	for i in 8:
		_por_parte("perna_%d" % (i + 1), _modelo)
	_corpo_da_aranha.montar(_partes)
	_modelo.scale = Vector3.ONE * dados().get("tamanho", 1.0)
	_chao = MarcaNoChao.new()
	add_child(_chao)
	_fio = _novo_fio()
	_fio.top_level = true
	_fio.visible = false
	add_child(_fio)

# Passa a morar lá em cima. base = o chão, no meio do tronco; alto = m até o galho; firme = a árvore ainda está de pé? (vazio = teto, que não cai, e onde ela aparece)
func morar(base: Vector3, alto: float, firme := Callable()) -> void:
	_firme = firme
	pe = base
	casa = base
	var lado := _lado_livre(fauna.sorte.randf() * TAU, 1.0, alto) if firme.is_valid() else Vector3.ZERO
	galho = base + lado + Vector3.UP * alto
	corpo.position = galho
	_de = galho
	position = galho
	_alto = Alto.ESCONDIDA
	_pendurar_o_casulo(lado)

func escondida() -> bool:
	return _alto == Alto.ESCONDIDA

# Onde a queda de agora vai bater.
func onde_cai() -> Vector3:
	return _alvo

# Escondida não se mira nela: o golpe é na árvore.
func caixa() -> AABB:
	return AABB(Vector3(corpo.position.x, -50.0, corpo.position.z), Vector3.ZERO) if escondida() else super()

func _golpe_da_vez() -> Dictionary:
	return dados()["golpes"]["bote"]

func _physics_process(dt: float) -> void:
	if _alto == Alto.NAO:
		super(dt)
		return
	_t += dt
	_brabo = maxf(0.0, _brabo - dt)
	_alvejado -= dt
	_empurrao = 0.0
	_trava = 0.0
	_de = corpo.position
	ataque.descansar(dt)
	if _firme.is_valid() and not _firme.call():
		_perder_a_arvore()
		return
	match _alto:
		Alto.ESCONDIDA:
			vida = minf(vida_cheia(), vida + vida_cheia() * dt / SARA_S)
			_espreitar(dt)
		Alto.DESCE:
			_descer(dt)
		Alto.SOBE:
			_subir(dt)

# ---------- na copa ----------

func _espreitar(dt: float) -> void:
	_farfalha_em -= dt
	_espia_em -= dt
	if _espia_em > 0:
		return
	_espia_em = 0.1
	var pessoa := Jogo.mais_perto(pe)
	var longe := Fauna._distancia(pessoa.corpo.position, pe) if pessoa != null else INF
	if longe > OUVE or absf(pessoa.corpo.position.y - pe.y) > ANDAR or _fora_da_cerca(pessoa) or pessoa.dormindo:
		avisou = false
		_perto = 0.0
		return
	if _farfalha_em <= 0:
		_farfalhar()
	_perto = _perto + 0.1 if longe < PULA else 0.0
	if _perto >= ESPERA and ataque.pronto() and not fauna.tem_atras(pessoa.corpo.position, JA_BRIGA, self):
		_comecar_a_descer(pessoa)

func _farfalhar() -> void:
	avisou = true
	_agita = 1.0
	_farfalha_em = FARFALHA_A_CADA
	Sons.tocar("farfalha", galho)
	if _firme.is_valid():
		Lascas.do_objeto(get_parent(), "arbusto", galho, Vector3.DOWN, true)

# Sai da copa pelo lado da pessoa. Sem lugar pra se pendurar, fica onde está.
func _comecar_a_descer(pessoa: Pessoa) -> void:
	var falta := pessoa.corpo.position - pe
	var lado := _lado_livre(atan2(falta.x, falta.z), SAI if _firme.is_valid() else 0.0, PENDURA)
	if lado == Vector3.INF:
		return
	_perto = 0.0
	_pendurada = pe + lado + Vector3.UP * minf(PENDURA, galho.y - pe.y)
	_queda = dados()["golpes"]["queda"].duplicate()
	_queda["longe"] = ALCANCA
	corpo.position = _pendurada
	ataque.comecar(_queda)
	_chao.comecar(self)
	corpo.position = galho
	_farfalhar()
	_alto = Alto.DESCE

func _descer(dt: float) -> void:
	if ataque.fase == Ataque.Fase.AVISA:
		corpo.position = _pendurada
		if not ataque.preso():
			ataque._mirar()
			_queda["longe"] = _ate_onde()
			_alvo = _pousa_em(_queda["longe"])
			_chao.cair_a(_queda["longe"])
	ataque.passo(dt)
	match ataque.fase:
		Ataque.Fase.AVISA:
			corpo.position = galho.lerp(_pendurada, smoothstep(0.0, DESCEU, ataque.p))
		Ataque.Fase.BATE:
			corpo.position = _pendurada.lerp(_alvo, ataque.p)
			corpo.position.y = lerpf(_pendurada.y, _alvo.y, ataque.p * ataque.p) + sin(ataque.p * PI) * PULINHO * (1.0 - ataque.p)
		_:
			corpo.position = _alvo
			Sons.tocar("golpe_terra", _alvo)
			_no_chao()
			_quicar()
	_virar(ataque.rumo, dt)

# A quantos metros de onde está pendurada ela consegue cair, no rumo de agora: em cima da pessoa, ou o mais perto que dá.
func _ate_onde() -> float:
	var pessoa := Jogo.mais_perto(_pendurada)
	var quer := minf(Fauna._distancia(pessoa.corpo.position, _pendurada), ALCANCA) if pessoa != null else 0.0
	while quer > 0.0 and not _cabe(_pousa_em(quer)):
		quer -= 0.3
	return maxf(0.0, quer)

func _pousa_em(longe: float) -> Vector3:
	var p := _pendurada + ataque.rumo * longe
	for y in range(floori(p.y), floori(p.y) - 7, -1):
		if corpo.mundo.barra(Vector3i(floori(p.x), y - 1, floori(p.z))):
			return Vector3(p.x, y, p.z)
	return Vector3(p.x, pe.y, p.z)

func _cabe(p: Vector3) -> bool:
	return not corpo._colide_em(p) and na_cerca(p + Vector3.UP * 0.1)

func _no_chao() -> void:
	_alto = Alto.NAO
	_voltando = -1.0
	corpo.velocidade_y = 0.0
	_de = corpo.position
	_enfurecer_com_quem_esta_aqui()

# Pro lado de onde veio, e não fica dentro da pessoa.
func _quicar() -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa != null and _ate(pessoa.corpo.position).length() < 0.9:
		_empurrao = QUICA_S
		_empurra_de = corpo.position + ataque.rumo

func _enfurecer_com_quem_esta_aqui() -> void:
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa != null:
		atencao.ultimo = pessoa.corpo.position
	atencao.enfurecer()

# Levou uma pendurada, flecharam a copa ou cortaram a árvore: cai sem golpe nenhum.
func despencar() -> void:
	if _alto == Alto.NAO:
		return
	ataque.largar()
	ataque._folga = dados()["golpes"]["queda"]["folga"]
	_brabo = BRABEZA_S
	_no_chao()

func _perder_a_arvore() -> void:
	despencar()
	_firme = Callable()
	galho = Vector3.INF
	_largar_o_casulo()

func _subir(dt: float) -> void:
	corpo.position = Vector3(galho.x, minf(galho.y, corpo.position.y + SOBE * dt), galho.z)
	if corpo.position.y >= galho.y:
		_alto = Alto.ESCONDIDA
		_farfalha_em = FARFALHA_A_CADA
		_voltando = -1.0

# Um lado do tronco em que ela cabe do chão até `alto`, o mais perto possível de `giro`; INF se não tem.
func _lado_livre(giro: float, longe: float, alto: float) -> Vector3:
	for desvio: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var lado := Vector3(sin(giro + desvio), 0, cos(giro + desvio)) * longe
		if not corpo._colide_em(pe + lado + Vector3.UP * maxf(1.05, alto - 0.6)):
			return lado
	return Vector3.INF if longe != 1.0 else Vector3(sin(giro), 0, cos(giro))

# ---------- no chão ----------

func _decidir(dt: float) -> Vector3:
	_recua -= dt
	return super(dt)

func _investir() -> Vector3:
	_voltando = -1.0
	var pessoa := Jogo.mais_perto(corpo.position)
	if _recua > 0 and pessoa != null:
		_encara = _ate(pessoa.corpo.position).normalized()
		return -_encara * dados()["corrida"]
	return super()

func _atacar(dt: float) -> Vector3:
	var quer := super(dt)
	if not ataque.ativo():
		_recua = RECUA_S
	return quer

# Calma e fora da copa: volta pra árvore e sobe pelo fio.
func _passear() -> Vector3:
	if galho == Vector3.INF:
		return super()
	if _voltando < 0:
		_voltando = Jogo.tempo
	jeito = ""
	var falta := _ate(galho)
	if falta.length() < 0.5 and corpo.position.y < galho.y:
		_alto = Alto.SOBE
		return Vector3.ZERO
	if Jogo.tempo - _voltando > VOLTA_S and not fauna.a_vista(corpo.position) and not fauna.a_vista(galho):
		corpo.position = galho
		_alto = Alto.SOBE
		return Vector3.ZERO
	estado = Estado.ANDA
	return falta.normalized() * (dados()["corrida"] if _alvejado > 0 else dados()["passeio"] * 1.6)

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida > 0:
		despencar()
	else:
		_largar_o_casulo()

# De onde ela não chega, não insiste: corre pra árvore, e lá em cima ninguém acerta.
func flechado(dano: float, de: Vector3, forca: float) -> void:
	despencar()
	super(dano, de, forca)
	if vida > 0 and not _alcanca(Jogo.mais_perto(corpo.position)):
		_desistir_da_flecha()

func _desistir_da_flecha() -> void:
	super()
	if galho != Vector3.INF:
		_some = 0.0
		atencao.desistir()

# Uma flecha na copa: ela perdeu o susto que ia dar.
func ouvir_flecha(onde: Vector3, de: Vector3) -> void:
	if _alto == Alto.NAO:
		super(onde, de)
		return
	_alvejado = ALVEJADO_S
	despencar()

# ---------- desenho ----------

func _process(dt: float) -> void:
	super(dt)
	if _alto != Alto.NAO:
		position = _de.lerp(corpo.position, Engine.get_physics_interpolation_fraction())
	_modelo.visible = not escondida() or not _firme.is_valid()
	_fio.visible = _alto == Alto.SOBE or _alto == Alto.DESCE and ataque.fase == Ataque.Fase.AVISA or escondida() and _modelo.visible
	if _fio.visible:
		_esticar(_fio, galho + Vector3.UP * 0.9, position + Vector3.UP * 0.75)
	if _casulo != null:
		_agita = maxf(0.0, _agita - dt * 0.5)
		_casulo.rotation = Vector3(sin(_t * 1.1) * 0.05 + sin(_t * 13.0) * 0.3 * _agita, 0, cos(_t * 0.9) * 0.05)
		corpo.mundo.sombrear(_casulo, _casulo.position)

func _animar(dt: float) -> void:
	_passo += dt * lerpf(6.0, 24.0, _ritmo)
	_corpo_da_aranha.passar(ataque, _jeito_de_agora(), atencao.raiva, _ritmo, _passo, _alto != Alto.NAO, dt)
	_corpo_da_aranha.vestir(_modelo, _inclina * _forca, _treme)
	_chao.passar(ataque)

static func _novo_fio() -> MeshInstance3D:
	if _linha == null:
		_linha = CylinderMesh.new()
		_linha.top_radius = 0.016
		_linha.bottom_radius = 0.016
		_linha.height = 1.0
		_linha.radial_segments = 4
		_linha.rings = 0
		var tinta := StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tinta.albedo_color = Color("#d9d5c8")
		_linha.material = tinta
	var m := MeshInstance3D.new()
	m.mesh = _linha
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _esticar(fio: MeshInstance3D, de: Vector3, ate: Vector3) -> void:
	var d := de - ate
	if d.length() < 0.01:
		return
	var lado := d.normalized().cross(Vector3.FORWARD if absf(d.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	fio.transform = Transform3D(Basis(lado, d, lado.cross(d.normalized())), (de + ate) / 2.0)

# O sinal de que ali mora uma: do outro lado do galho, na altura dos olhos de quem anda pela mata.
func _pendurar_o_casulo(lado: Vector3) -> void:
	_largar_o_casulo()
	var onde := lado.rotated(Vector3.UP, 2.0) * 1.15
	_casulo = Node3D.new()
	_casulo.top_level = true
	_casulo.position = pe + onde + Vector3.UP * (galho.y - pe.y + 0.4)
	var bola := MeshInstance3D.new()
	bola.mesh = Modelos.malha("casulo")
	bola.position.y = -1.75
	_casulo.add_child(bola)
	var fio := _novo_fio()
	fio.scale.y = 1.2
	fio.position.y = -0.6
	_casulo.add_child(fio)
	add_child(_casulo)

func _largar_o_casulo() -> void:
	if _casulo == null:
		return
	Lascas.do_objeto(get_parent(), "casulo", _casulo.position + Vector3.DOWN * 1.4, Vector3.UP, true)
	_casulo.queue_free()
	_casulo = null
