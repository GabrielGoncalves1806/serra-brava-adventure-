extends RefCounted
class_name Pesca
# A vara de pesca, num botão só: joga, espera a boia afundar, puxa. Só decide; quem desenha é a LinhaDePesca, e o que morde é dos Peixes.

const ALCANCE := 14.0
const PERTO := 1.5
const LONGE := 19.0         # m até a boia: daí em diante a linha não chega
const VOA_S := 0.6          # a boia, até cair
const ESPERA := Vector2(3.5, 9.0)  # s até a primeira beliscada
const CHEGA_S := 2.4        # antes dela, a sombra do peixe já vem vindo
const BELISCA_S := Vector2(0.55, 1.1)  # entre uma e outra
const JANELA := 1.0         # s com a boia no fundo, pra puxar
const JANELA_NO_DEDO := 1.35
const VOLTA_S := 0.65       # o peixe no ar, ou a linha vazia
const ENTRE_S := 0.25
const DE_LADO := 1.5         # m que a câmera de trás chega pro lado: senão o boneco tapa a boia

enum Fase { NADA, VOA, BOIA, BELISCA, FISGOU, VOLTA }

var fase := Fase.NADA
var ponto := Vector3.ZERO   # onde a boia está, na flor da água
var onde := ""              # o lugar, uma chave de Peixes.LUGARES
var presa: StringName = &"" # o que está vindo, ou mordeu
var sorte := RandomNumberGenerator.new()
var ha := 0.0               # s nesta fase
var falta := 0.0            # s até a próxima beliscada
var beliscadas := 0         # quantas já deu
var numero := 0             # muda a cada jogada
var _quantas := 0           # quantas ele dá antes de morder
var _segurava := true       # o botão já vinha apertado
var _espera := 0.0
var _linha: LinhaDePesca
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem
	sorte.randomize()

static func e_vara(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "rod"

func ativo() -> bool:
	return fase != Fase.NADA

# A boia está na água, ou vindo: é o que o corpo olha e a vara aponta.
func na_agua() -> bool:
	return fase in [Fase.BOIA, Fase.BELISCA, Fase.FISGOU]

func fisgou() -> bool:
	return fase == Fase.FISGOU

static func janela() -> float:
	return JANELA_NO_DEDO if Toque.usando else JANELA

# O que o botão faz agora, pra tela do celular.
func verbo() -> String:
	return "Puxar!" if fisgou() else "Recolher" if ativo() else "Jogar"

# Guarda a linha na hora. O que já vinha voando é da pessoa.
func parar() -> void:
	_segurava = true
	if fase == Fase.VOLTA and presa != &"":
		_entregar()
	if ativo():
		_ir(Fase.NADA)
	presa = &""

func _ir(nova: Fase) -> void:
	fase = nova
	ha = 0.0

# Um passo, com a mira já no lugar.
func passo(dt: float) -> void:
	_espera = maxf(0.0, _espera - dt)
	var aperta := Input.is_action_pressed("quebrar")
	var agora := aperta and not _segurava
	_segurava = aperta
	if not e_vara(_quem.mao()) or _quem.rolamento.ativo() or _quem.escudo.erguido:
		if ativo():
			parar()
		_segurava = aperta
		return
	ha += dt
	if fase == Fase.NADA:
		if agora and _espera <= 0.0:
			_jogar()
		return
	if fase != Fase.VOLTA and not _ainda_da():
		return
	match fase:
		Fase.VOA:
			if ha >= VOA_S:
				Sons.tocar("boia_cai", ponto)
				_esperar()
		Fase.BOIA:
			falta -= dt
			if presa == &"" and falta <= CHEGA_S:
				presa = Peixes.sortear(onde, Relogio.e_noite(), sorte)
			if agora:
				_recolher()
			elif falta <= 0.0:
				_ir(Fase.BELISCA)
				beliscadas = 0
				_quantas = sorte.randi_range(1, 3)
				_beliscar()
		Fase.BELISCA:
			falta -= dt
			if agora:
				Eventos.aviso.emit("Cedo demais: ele fugiu. Espere a boia afundar")
				_recolher()
			elif falta <= 0.0 and beliscadas < _quantas:
				_beliscar()
			elif falta <= 0.0:
				_ir(Fase.FISGOU)
				Sons.tocar("fisga", ponto)
		Fase.FISGOU:
			if agora:
				_puxar()
			elif ha >= janela():
				Eventos.aviso.emit("Escapou! Puxe assim que a boia afundar")
				_esperar()
		Fase.VOLTA:
			if ha >= VOLTA_S:
				if presa != &"":
					_entregar()
				presa = &""
				_espera = ENTRE_S
				_ir(Fase.NADA)

func _esperar() -> void:
	presa = &""
	falta = sorte.randf_range(ESPERA.x, ESPERA.y)
	_ir(Fase.BOIA)

func _beliscar() -> void:
	beliscadas += 1
	falta = sorte.randf_range(BELISCA_S.x, BELISCA_S.y)
	Sons.tocar("belisca", ponto)

# A boia continua numa água com peixe, e ao alcance da linha?
func _ainda_da() -> bool:
	if _quem.corpo.position.distance_to(ponto) > LONGE:
		Eventos.aviso.emit("A linha não chega tão longe")
	elif fase == Fase.VOA or _quem.corpo.mundo.agua(celula(ponto)) == Mundo.FONTE:
		return true
	_recolher()
	return false

static func celula(p: Vector3) -> Vector3i:
	return Vector3i((p + Vector3.DOWN * 0.1).floor())

func _jogar() -> void:
	var p := achar_agua(_quem.raio["origem"], (_quem.raio["dir"] as Vector3).normalized())
	if p == Vector3.INF:
		Eventos.aviso.emit("Mire na água pra jogar a linha")
		return
	var m := _quem.corpo.mundo
	onde = Peixes.lugar(m, celula(p))
	if onde == "":
		Eventos.aviso.emit(Peixes.porque_nao(m, celula(p)))
		return
	ponto = p
	presa = &""
	numero += 1
	_ir(Fase.VOA)
	Sons.tocar("joga_linha", _quem.corpo.position + Vector3.UP)

func _recolher() -> void:
	presa = &""
	_ir(Fase.VOLTA)
	Sons.tocar("joga_linha", _quem.corpo.position + Vector3.UP, 1.25)

func _puxar() -> void:
	var problema := Pedidos.aplicar({"tipo": &"pescar", "item": _quem.mao(), "quem": _quem, "onde": ponto, "presa": presa}, func(_p: Dictionary) -> String: return "")
	if problema != "":
		Eventos.aviso.emit(problema)
		_recolher()
		return
	_ir(Fase.VOLTA)
	Sons.tocar("peixe_sai", ponto)

func _entregar() -> void:
	var id := presa
	presa = &""
	var leva := Peixes.vira(id)
	var sobra := _quem.inventario.adicionar(leva[0], leva[1])
	if sobra > 0:
		Jogo.drops.soltar(leva[0], sobra, _quem.corpo.position + Vector3.UP * 0.6, 1.0)
	if _quem != Jogo.jogador:
		return
	Sons.tocar("raro" if Peixes.e_raro(id) else "pegar")
	Eventos.aviso.emit(_dizer(id, leva))
	if Peixes.PEIXES.has(id):
		Eventos.fez.emit("pescou:" + id, 1)
		Eventos.fez.emit("pescou", 1)

func _dizer(id: StringName, leva: Array) -> String:
	if Peixes.DIZ.has(id):
		return Peixes.DIZ[id][sorte.randi() % Peixes.DIZ[id].size()]
	if Peixes.e_raro(id):
		return "Peixe raro: %s (%s)" % [Peixes.nome(id), Raros.por_cento(Peixes.LUGARES[onde]["chance"])]
	var novo := Jogo.progressao != null and not Jogo.progressao.feito("pescou:" + id)
	return "%s! +%d %s%s" % [Peixes.nome(id), leva[1], Dados.nome(leva[0]), ". Novo no Diário" if novo else ""]

# Onde a boia cai com esta mira: a água que se aponta ou, se ela está longe demais ou o olhar passa por cima, a mais longe pra aquele lado. INF = nenhuma.
func achar_agua(origem: Vector3, dir: Vector3) -> Vector3:
	var pe := _quem.corpo.position
	var olho := pe + Jogador.OLHOS
	var m := _quem.corpo.mundo
	var ate := origem.distance_to(olho) + ALCANCE + 3.0
	var parede := _quem._mira.raio(origem, dir, ate)
	if not parede.is_empty():
		ate = Flechas._ponto(parede, origem, dir)
	for k in int(ate / 0.2):
		var p := origem + dir * 0.2 * k
		if m.agua(Vector3i(p.floor())) > 0:
			var perto := Vector2(p.x - pe.x, p.z - pe.z).length()
			if perto >= PERTO and perto <= ALCANCE:
				return _flor(m, p)
			break
	var pra := Vector3(dir.x, 0, dir.z).normalized()
	if pra == Vector3.ZERO or not parede.is_empty() and ate < ALCANCE * 0.5 and dir.y > -0.5:
		return Vector3.INF
	for d in range(int(ALCANCE), 2, -1):
		var p := olho + pra * d
		for k in 14:
			var c := Vector3i((p + Vector3.DOWN * k).floor())
			if m.solido(c):
				break
			if m.agua(c) > 0:
				var na_flor := _flor(m, Vector3(p.x, c.y + 0.5, p.z))
				var falta_ate := na_flor + Vector3.UP * 0.3 - olho
				if _quem._mira.raio(olho, falta_ate.normalized(), falta_ate.length()).is_empty():
					return na_flor
				break
	return Vector3.INF

func _flor(m: Mundo, p: Vector3) -> Vector3:
	var c := Vector3i(p.floor())
	while m.agua(c + Vector3i.UP) > 0:
		c.y += 1
	return Vector3(p.x, c.y + m.altura_da_agua(c), p.z)

# ---------- desenho: a linha sai da ponta da vara que se vê

func desenhar(dt: float, primeira: bool) -> void:
	_olhar_de_lado(dt, primeira)
	if _linha == null:
		if not ativo() or not _quem.is_inside_tree():
			return
		_linha = LinhaDePesca.new()
		_quem.add_child(_linha)
	if not ativo() and not _linha.visible:
		return
	var camera := _quem.camera_rig.camera.global_transform
	var mao := camera * Vector3(0.22, -0.32, -1.1) if primeira else _quem.boneco.global_transform * Vector3(-0.15, 1.1, 0.45)
	_quem.corpo.mundo.sombrear(_linha, ponto)
	_linha.mostrar(self, ponta(primeira), mao, camera.origin, dt)

func _olhar_de_lado(dt: float, primeira: bool) -> void:
	var camera := _quem.camera_rig.camera
	var quer := DE_LADO if ativo() and not primeira else 0.0
	if quer == camera.h_offset:
		return
	var daqui := camera.global_position + camera.global_basis.y * camera.v_offset
	while quer > 0.0 and _quem.corpo.mundo.cheio(daqui + camera.global_basis.x * (quer + 0.2)):
		quer = maxf(0.0, quer - 0.3)
	camera.h_offset = lerpf(camera.h_offset, quer, 1.0 - exp(-5.0 * dt)) if not primeira and absf(quer - camera.h_offset) > 0.01 else quer

# Onde a ponta da vara está agora, no mundo.
func ponta(primeira: bool) -> Vector3:
	var vara: MeshInstance3D = _quem.de_perto._item if primeira else _quem.boneco.ferramenta
	return vara.global_transform * _quem.boneco.vara.ponta()
