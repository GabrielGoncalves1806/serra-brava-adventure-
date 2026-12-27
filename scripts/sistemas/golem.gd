extends Animal
class_name Golem
# O do fundo da caverna. Encolhido, parece uma pedra com minério; quem repara vê que ela respira: cai um pozinho, a fresta acende, e de perto dois olhos abrem.
# Quem encosta ou bate acorda ele. Lento, avisa muito e bate pesado. Só picareta machuca de verdade: espada e flecha quase não arranham.
# Não depende de caverna: onde nasce é a pedra dele, e na sala de uma dungeon respeita a `cerca`.

enum Sono { DORME, ESPIA, LEVANTA, DE_PE }

const ESPIA_DE := 5.0      # m em que abre os olhos
const ENCOSTOU := 2.3      # m em que começa a perder a paciência
const PACIENCIA := 1.1     # s com alguém aí
const LEVANTA_S := 1.5
const NA_SALA_S := 5.0     # s com alguém na sala de dungeon dele: a grade só sobe quando ele cair, e ninguém tem que adivinhar qual pedra é
const ANDAR := 3.0         # m acima ou abaixo: outro lugar
const RESPIRA_S := 4.2
const PEDRADA_DE := 4.2    # m: mais longe que isto, joga pedra
const PEDRADA_A_CADA := 4.5
const SUBIDO := 1.4        # m: mais alto que isto o soco não chega
const SARA_S := 14.0       # encolhido em casa, de quase morto a inteiro
const VOLTA_S := 16.0      # sem achar o caminho neste tempo, aparece lá, se ninguém estiver vendo
const CAMINHO := 30
const ENSINA_A_CADA := 9.0
const MINERIOS := {Mundo.Bloco.CARVAO: "carvao_pedra", Mundo.Bloco.COBRE: "cobre", Mundo.Bloco.ESTANHO: "estanho", Mundo.Bloco.FERRO: "ferro"}
const QUANTO_SOLTA := 4

var sono := Sono.DORME
var minerio: int = Mundo.Bloco.COBRE   # do que ele se finge
var frente := 0.0                      # rad: pra onde olha encolhido
var _sono_s := 0.0
var _perto := 0.0
var _na_sala := 0.0
var _pedrada_em := 0.0
var _voltando := 0.0
var _dt := 0.0                # deste passo
var _caminho: Array[Vector3] = []
var _busca_em := 0.0
var _respira := 0.0
var _voou := false
var _cristais: Array[MeshInstance3D] = []
var _passada := 0
var _corpo_do_golem := PoseDeGolem.new()
var _chao: MarcaNoChao

static var _malhas: Dictionary = {}    # bloco -> a malha de cada parte
static var _ensina_em := 0.0           # Jogo.tempo em que volta a dizer que é de picareta

func _montar_modelo() -> void:
	var pivo := func(nome: String) -> Vector3: return Modelos.partes(modelo())[nome]["pivo"]
	var tronco := _por_parte("corpo", _modelo)
	_por_parte("fresta", tronco, pivo.call("corpo"))
	_por_parte("olhos", _por_parte("cabeca", tronco, pivo.call("corpo")), pivo.call("cabeca"))
	for lado: String in ["_d", "_e"]:
		_por_parte("ante" + lado, _por_parte("braco" + lado, tronco, pivo.call("corpo")), pivo.call("braco" + lado))
		_por_parte("perna" + lado, _modelo)
	_corpo_do_golem.montar(_partes)
	_chao = MarcaNoChao.new()
	add_child(_chao)

func configurar(nova: String, onde: Vector3, da_fauna: Fauna, mundo: Mundo) -> void:
	super(nova, onde, da_fauna, mundo)
	casa = onde
	quintal = 0.6
	fingir(MINERIOS.keys()[posmod(hash(Vector3i(onde.floor())), MINERIOS.size())], _modelo.rotation.y)

# De que minério ele se finge, e pra que lado fica virado encolhido.
func fingir(bloco: int, giro: float) -> void:
	minerio = bloco
	frente = giro
	_modelo.rotation.y = giro
	for m in _cristais:
		m.queue_free()
	_cristais.clear()
	for parte: String in ["corpo", "ante_d", "ante_e"]:
		var m := MeshInstance3D.new()
		m.mesh = _malha_dos_cristais(bloco)[parte]
		_partes[parte].add_child(m)
		_cristais.append(m)

# As mesmas peças do minério da parede, cravadas nele: [parte, onde na parte, face, tamanho, qual arranjo].
static func _malha_dos_cristais(bloco: int) -> Dictionary:
	if not _malhas.has(bloco):
		var partes := {"corpo": Malha.new(), "ante_d": Malha.new(), "ante_e": Malha.new()}
		for c: Array in [["corpo", Vector3(0.05, 0.77, -0.08), Vector3.UP, 0.8, 0], ["corpo", Vector3(0.0, 0.3, -0.46), Vector3.FORWARD, 0.95, 1], ["corpo", Vector3(0.52, 0.36, -0.27), Vector3.RIGHT, 0.45, 2], ["corpo", Vector3(-0.52, 0.36, -0.27), Vector3.LEFT, 0.45, 5],
				["ante_d", Vector3(-0.01, -0.36, 0.21), Vector3.BACK, 0.5, 4], ["ante_e", Vector3(0.01, -0.3, 0.21), Vector3.BACK, 0.5, 6]]:
			var n: Vector3 = c[2]
			var u := Vector3(n.y, n.z, n.x).abs()
			(partes[c[0]] as Malha).somar(Cristais._arranjos[bloco][c[4]]["dentro"], Transform3D(Basis(u, n.cross(u), n).scaled(Vector3.ONE * c[3]), c[1]))
		_malhas[bloco] = {}
		for nome: String in partes:
			_malhas[bloco][nome] = partes[nome].fechar(null, Malha.material_polido())
	return _malhas[bloco]

func encolhido() -> bool:
	return sono == Sono.DORME or sono == Sono.ESPIA

func disfarcado() -> bool:
	return encolhido()

# Encolhido ocupa menos.
func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"] if not encolhido() else Vector3(1.1, 1.05, 1.1)
	return AABB(corpo.position - Vector3(t.x / 2, 0, t.x / 2), Vector3(t.x, t.y, t.x))

# Picareta quebra pedra. O resto quase não arranha.
func sofre(com: StringName) -> float:
	var casca: Dictionary = dados()["casca"]
	return casca.get(String(com), casca.get(Dados.item(com).get("tool", ""), casca["resto"]))

func so_arranhou(de: Vector3) -> void:
	var pra := _longe_de(de) * -1.0
	Lascas.faisca(get_parent(), corpo.position + pra * 0.55 + Vector3.UP * 0.9, pra)
	Sons.tocar("resvala", corpo.position)
	if Jogo.tempo >= _ensina_em or _ensina_em > Jogo.tempo + ENSINA_A_CADA:
		_ensina_em = Jogo.tempo + ENSINA_A_CADA
		Eventos.aviso.emit("É pedra: assim quase não arranha. Vá de picareta")

func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void:
	super(dano, de, forca, rende)
	if vida <= 0:
		if rende:
			Jogo.drops.soltar(StringName(MINERIOS[minerio]), QUANTO_SOLTA, corpo.position + Vector3(0.2, 0.6, 0.3))
	elif encolhido():
		levantar()

func ouvir_flecha(onde: Vector3, de: Vector3) -> void:
	if sono == Sono.DE_PE:
		super(onde, de)

# ---------- pedra ----------

func levantar() -> void:
	if not encolhido():
		return
	sono = Sono.LEVANTA
	_sono_s = 0.0
	Sons.tocar("pedra_acorda", corpo.position)
	Ogro.tremer(corpo.position, 1.4)
	_soltar_po(true)

func _soltar_po(muito := false) -> void:
	var topo := corpo.position + Vector3.UP * 0.95
	Lascas.do_bloco(get_parent(), Mundo.Bloco.PEDRA, topo + _frente() * 0.35, Vector3.DOWN + _frente() * 0.3, muito)

func _physics_process(dt: float) -> void:
	_dt = dt
	if sono != Sono.DE_PE and _na_teia(dt):
		return
	if sono == Sono.DE_PE:
		super(dt)
		return
	_brabo = maxf(0.0, _brabo - dt)
	_empurrao = 0.0
	_trava = 0.0
	_ritmo = 0.0
	corpo.mover(Vector3.ZERO, dt)  # quebraram o chão dele: cai
	_de = corpo.position
	_sono_s += dt
	if sono == Sono.LEVANTA:
		if _sono_s >= LEVANTA_S:
			_ficar_de_pe()
		return
	vida = minf(vida_cheia(), vida + vida_cheia() * dt / SARA_S)
	_respirar(dt)
	var pessoa := Jogo.mais_perto(corpo.position)
	var longe := _ate(pessoa.corpo.position).length() if pessoa != null and absf(pessoa.corpo.position.y - corpo.position.y) < ANDAR and not _fora_da_cerca(pessoa) and not pessoa.dormindo else INF
	if longe < ESPIA_DE and sono == Sono.DORME and _sono_s > 1.0:
		_sono_s = 0.0
		sono = Sono.ESPIA
		_soltar_po()
		Sons.tocar("raspa", corpo.position)
	elif longe > ESPIA_DE + 1.5 and sono == Sono.ESPIA:
		_sono_s = 0.0
		sono = Sono.DORME
	_perto = _perto + dt if longe < ENCOSTOU and sono == Sono.ESPIA else maxf(0.0, _perto - dt)
	if cerca.has_volume() and longe < INF:
		_na_sala += dt
	if _perto >= PACIENCIA or _na_sala >= NA_SALA_S:
		levantar()

# O que entrega ele de longe: de tempos em tempos a pedra incha, estala e solta pó.
func _respirar(dt: float) -> void:
	var antes := _respira
	_respira = fmod(_respira + dt / RESPIRA_S, 1.0)
	if _respira < antes:
		_soltar_po()
		Sons.tocar("ressona", corpo.position)

func _ficar_de_pe() -> void:
	sono = Sono.DE_PE
	_perto = 0.0
	_na_sala = 0.0
	_pedrada_em = 0.6
	_voltando = 0.0
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa != null:
		atencao.ultimo = pessoa.corpo.position
	atencao.enfurecer()

# ---------- de pé ----------

func _alcanca(pessoa: Pessoa) -> bool:
	return pessoa != null and absf(pessoa.corpo.position.y - corpo.position.y) < SUBIDO and not _fora_da_cerca(pessoa)

func _decidir(dt: float) -> Vector3:
	_pedrada_em -= dt
	_busca_em -= dt
	return super(dt)

# Chega perto e soca. De longe, ou se a pessoa subiu, joga pedra.
func _investir() -> Vector3:
	jeito = ""
	_voltando = 0.0
	var pessoa := Jogo.mais_perto(corpo.position)
	if pessoa == null:
		return Vector3.ZERO
	var falta := _ate(pessoa.corpo.position)
	_encara = falta.normalized()
	if not ataque.pronto():
		return Vector3.ZERO
	var golpes: Dictionary = dados()["golpes"]
	var chega := _alcanca(pessoa)
	if chega and falta.length() < golpes["soco"]["de"]:
		_bater(golpes["soco"])
		return Vector3.ZERO
	if (not chega or falta.length() > PEDRADA_DE) and _pedrada_em <= (0.0 if chega else PEDRADA_A_CADA - 1.0) and falta.length() < golpes["pedrada"]["de"] and not _fora_da_cerca(pessoa) and _mao_livre(pessoa):
		_pedrada_em = PEDRADA_A_CADA
		var golpe: Dictionary = golpes["pedrada"].duplicate()
		golpe["longe"] = falta.length()
		_voou = false
		_bater(golpe)
		return Vector3.ZERO
	if not chega and falta.length() < 2.5:
		return Vector3.ZERO
	return falta.normalized() * dados()["corrida"]

func _mao_livre(pessoa: Pessoa) -> bool:
	return Golpe.livre(corpo.mundo, corpo.position + Vector3.UP * 1.4, pessoa.corpo.position + Vector3.UP * 0.9)

func _bater(golpe: Dictionary) -> void:
	ataque.comecar(golpe)
	_chao.comecar(self)

func _atacar(dt: float) -> Vector3:
	var antes := ataque.fase
	var pedrada: bool = ataque.golpe["jeito"] == "pedrada"
	var pessoa := Jogo.mais_perto(corpo.position)
	var quer := super(dt)
	if pedrada and ataque.fase == Ataque.Fase.AVISA and not ataque.preso() and pessoa != null:  # a mancha segue a pessoa até a mira travar
		ataque.golpe["longe"] = minf(_ate(pessoa.corpo.position).length(), dados()["golpes"]["pedrada"]["de"])
		_chao.cair_a(ataque.golpe["longe"])
	if pedrada and ataque.fase == Ataque.Fase.BATE and not _voou:
		_voou = true
		_voa_a_pedra(pessoa)
	if antes == Ataque.Fase.BATE and ataque.fase == Ataque.Fase.DESCANSA:
		var onde: Vector3 = corpo.position + ataque.rumo * ataque.golpe["longe"]
		Sons.tocar("porretada", onde)
		Ogro.tremer(onde, 2.2 if pedrada else 4.0)
		var chao := corpo.mundo.bloco(Vector3i(onde.floor()) + Vector3i.DOWN)
		for i in 3:
			var pra := ataque.rumo.rotated(Vector3.UP, (i - 1) * 2.1)
			Lascas.do_bloco(corpo.mundo, chao, onde + pra * 0.4 + Vector3.UP * 0.2, pra + Vector3.UP * 0.6, true)
	return quer

func _voa_a_pedra(pessoa: Pessoa) -> void:
	if not is_inside_tree():
		return
	var pedra := MeshInstance3D.new()
	pedra.mesh = Modelos.malha("pedrinha")
	pedra.scale = Vector3.ONE * 2.2
	get_parent().add_child(pedra)
	var de := corpo.position + Vector3.UP * 1.9 + ataque.rumo * 0.5
	var ate: Vector3 = corpo.position + ataque.rumo * ataque.golpe["longe"]
	ate.y = pessoa.corpo.position.y + 0.2 if pessoa != null else ate.y
	var t := pedra.create_tween()
	t.tween_method(func(u: float) -> void:
		pedra.position = de.lerp(ate, u) + Vector3.UP * sin(u * PI) * 0.7
		pedra.rotation = Vector3(u * 9.0, u * 5.0, 0), 0.0, 1.0, ataque.golpe["bate"] * Ataque.CAI)
	t.tween_callback(pedra.queue_free)

# Flecha não faz ele ir embora: ele responde com pedra.
func _desistir_da_flecha() -> void:
	_tentando = 0.0

# Largou a briga: volta pro lugar dele e vira pedra de novo.
func _passear() -> Vector3:
	jeito = ""
	estado = Estado.ANDA
	_voltando += _dt
	if _ate(casa).length() < 0.35:
		sono = Sono.DORME
		_sono_s = 0.0
		corpo.position = Vector3(casa.x, corpo.position.y, casa.z)
		_modelo.rotation.y = frente
		return Vector3.ZERO
	if _voltando > VOLTA_S and not fauna.a_vista(corpo.position) and not fauna.a_vista(casa):
		corpo.position = casa
		return Vector3.ZERO
	if _caminho.is_empty() and _busca_em <= 0:
		_busca_em = 2.0
		var veio := Trilha.chao(corpo.mundo, Vector3i((corpo.position + Vector3.UP * 0.1).floor()), CAMINHO)
		_caminho = Trilha.ate(veio, Vector3i((casa + Vector3.UP * 0.1).floor()))
	while not _caminho.is_empty() and _ate(_caminho[0]).length() < 0.4:
		_caminho.pop_front()
	return (_ate(casa) if _caminho.is_empty() else _ate(_caminho[0])).normalized() * dados()["passeio"]

func sossegar(de: Vector3) -> void:
	super(de)
	_caminho.clear()
	_busca_em = 0.0

# ---------- desenho ----------

func _animar(dt: float) -> void:
	_passo += dt * lerpf(2.4, 6.5, _ritmo)
	if _ritmo > 0.15 and floori(_passo / PI) != _passada and is_inside_tree():
		Sons.tocar("passo_ogro", corpo.position)
		Ogro.tremer(corpo.position, 0.35)
	_passada = floori(_passo / PI)
	var pessoa := Jogo.mais_perto(corpo.position)
	var olha := clampf(wrapf(atan2(_ate(pessoa.corpo.position).x, _ate(pessoa.corpo.position).z) - _modelo.rotation.y, -PI, PI), -1.0, 1.0) if pessoa != null else 0.0
	_corpo_do_golem.dormir(sono, clampf(_sono_s / LEVANTA_S, 0.0, 1.0), sin(clampf(_respira * 3.0, 0.0, 1.0) * PI), olha, dt)
	_corpo_do_golem.passar(ataque, _jeito_de_agora(), atencao.raiva, _ritmo, _passo, dt)
	_corpo_do_golem.vestir(_modelo, _inclina * _forca, _treme)
	_chao.passar(ataque)

func _cair(_pra: Vector3) -> void:
	QuedaDoGolem.desmontar(self, _modelo)
