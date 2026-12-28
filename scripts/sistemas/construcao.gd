extends Node3D
class_name Construcao

signal entrou(e: Estrutura)
signal saiu(e: Estrutura, quebrada: bool)  # false = o save foi recarregado

const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
const GIRO_DO_RIO: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.LEFT, Vector3i.BACK]  # pra onde o +x aponta em cada giro

const ESCADA := &"escada_corda"

var giro := 0
var _mundo: Mundo
var pecas: Array[Peca] = []  # só as da casa
var casario := Casario.new(self)
var repetidas := Repetidas.new(self)
var _vivas: Dictionary = {}  # Vector3i -> Estrutura
var _fogueiras: Array[Vector3] = []
var _fantasma := MeshInstance3D.new()
var _tinta := TintaLisa.new()
var _ver: Array = []       # a peça que o fantasma mostra agora
var _espera_vaga := 0.0
var _pode := false

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")
	_fantasma.material_override = _tinta
	_fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantasma.visible = false
	add_child(_fantasma)
	add_child(casario)
	add_child(repetidas)
	Eventos.bloco_mudou.connect(_ao_mudar_bloco)

static func conhece(id: StringName) -> bool:
	return Estrutura.ESTRUTURAS.has(String(id))

# Quem mirou numa célula quer a construção onde? Grande cresce pro lado oposto de quem coloca;
# a de água desce até o rio e se vira pra correnteza. Devolve {p: menor canto, dir}.
func encaixe(id: StringName, mirada: Vector3i, dir: int, de: Vector3, face := Vector3i.UP) -> Dictionary:
	if id == &"fundacao":
		return Encaixe.solta(mirada, de, _mundo)
	if id == &"porta":  # atravessada no vão; solta, de frente pra quem põe
		var no_x := LADOS.slice(0, 2).filter(func(d: Vector3i) -> bool: return _mundo.solido(mirada + d) or em(mirada + d) is Porta).size()
		var no_z := LADOS.slice(2).filter(func(d: Vector3i) -> bool: return _mundo.solido(mirada + d) or em(mirada + d) is Porta).size()
		return {"p": mirada, "dir": int(no_z > no_x or no_z == no_x and absf(de.x - mirada.x - 0.5) > absf(de.z - mirada.z - 0.5))}
	if id == ESCADA and face == Vector3i.UP:  # mirou no chão da beirada: ela pende da quina, pro lado que se olha
		var lado := EscadaDeCorda.achar_lado(_mundo, mirada + Vector3i.DOWN, de)
		return {"p": mirada + Vector3i.DOWN - LADOS[lado - 4], "dir": lado} if lado > 0 else {"p": mirada, "dir": 0}
	if Estrutura.ESTRUTURAS[String(id)].has("parede"):
		return {"p": mirada, "dir": 4 + LADOS.find(-face) if face.y == 0 else 0}
	if Estrutura.ESTRUTURAS[String(id)].has("na_agua"):
		if _mundo.bloco(mirada) == Mundo.Bloco.AR and _mundo.bloco(mirada + Vector3i.DOWN) == Mundo.Bloco.AGUA:
			mirada += Vector3i.DOWN
		dir = maxi(0, GIRO_DO_RIO.find(_mundo.correnteza(mirada)))
	elif Estrutura.ESTRUTURAS[String(id)].has("na_beira"):
		for giro_dela in 4:
			if _tem_agua(mirada - Esteira.DIRECOES[giro_dela]):  # o cano que puxa fica atrás
				dir = giro_dela
	var t := Estrutura.tamanho(id, dir)
	for e: int in [0, 2]:
		if t[e] % 2 == 1:
			mirada[e] -= t[e] / 2
		elif de[e] > mirada[e] + 0.5:
			mirada[e] -= t[e] - 1
	return {"p": mirada, "dir": dir}

# Água do lado, no nível do pé ou rente à margem.
func _tem_agua(c: Vector3i) -> bool:
	return _mundo.bloco(c) == Mundo.Bloco.AGUA or _mundo.bloco(c + Vector3i.DOWN) == Mundo.Bloco.AGUA and not _mundo.solido(c)

# Roda e bomba: ainda têm a água de que precisam? O resto não precisa.
func molhada(e: Estrutura) -> bool:
	if e.dados().has("na_agua"):
		return e.celulas().any(func(c: Vector3i) -> bool: return _mundo.agua(c) > 0)
	return not e.dados().has("na_beira") or LADOS.any(func(d: Vector3i) -> bool: return _tem_agua(e.celula + d))

# "" = pode. p é o menor canto.
func pode_colocar(id: StringName, p: Vector3i, dir := 0) -> String:
	if Peca.e_peca(id):
		return Encaixe.problema(id, p, dir, self)
	if id == ESCADA and (dir < 4 or not EscadaDeCorda.cabe(_mundo, p) and not _mundo.barra(p)):
		return "Prenda na beirada de um buraco, ou no alto de uma parede"
	if dir < 4 and Estrutura.ESTRUTURAS[String(id)].has("so_parede"):
		return "Pendure numa parede"
	if dir >= 4:  # presa na parede
		var dela := em(p + LADOS[dir - 4]) as Peca
		if dela != null and not dela.prende(p + LADOS[dir - 4]):
			return "Aqui não tem onde prender"
		return _celula_livre(p, false) if _mundo.apoia(p + LADOS[dir - 4]) else "Precisa de uma parede"
	var t := Estrutura.tamanho(id, dir)
	var na_agua: bool = Estrutura.ESTRUTURAS[String(id)].has("na_agua")
	if Estrutura.ESTRUTURAS[String(id)].has("na_beira") and not LADOS.any(func(d: Vector3i) -> bool: return _tem_agua(p + d)):
		return "Precisa ficar encostada na água"
	for x in t.x:
		for z in t.z:
			var pe := p + Vector3i(x, 0, z)
			if na_agua and _mundo.correnteza(pe) == Vector3i.ZERO:
				return "Só gira onde a água corre"
			if not _mundo.apoia(pe + Vector3i.DOWN):
				return "Precisa de chão embaixo" if t.x * t.z == 1 else "Precisa de chão plano embaixo dela toda"
			for y in t.y:
				var problema := _celula_livre(pe + Vector3i(0, y, 0), na_agua)
				if problema != "":
					return problema
	if id == &"portal" and Jogo.masmorras != null and Jogo.masmorras.em(p) != null:
		return "Portal não abre dentro de uma dungeon"
	return Moinho.pode(self, p, dir) if id == &"moinho" else ""

func _celula_livre(c: Vector3i, na_agua: bool) -> String:
	var vazia := _mundo.bloco(c) == Mundo.Bloco.AR or na_agua and _mundo.bloco(c) == Mundo.Bloco.AGUA
	if not Mundo.dentro(c) or not vazia or _mundo.ocupados.has(c):
		return "Não cabe aqui"
	if _mundo.selado(c):
		return Selo.AVISO
	if Jogo.jogador != null and Jogo.jogador.ocupa(c):
		return "Você está em cima"
	for pessoa: Pessoa in Jogo.pessoas:
		if is_instance_valid(pessoa) and pessoa.ocupa(c):
			return "Tem alguém em cima"
	return ""

func mundo() -> Mundo:
	return _mundo

func todas() -> Array:
	return _vivas.values()

func colocar(id: StringName, p: Vector3i, dir: int) -> void:
	_erguer(id, p, dir)
	if id == ESCADA:
		(em(p) as EscadaDeCorda).desenrolar()
	Eventos.construido.emit(id, p)

# Já estava no mundo quando ele começou: não conta como coisa que o jogador construiu.
func achado(id: StringName, p: Vector3i, dir: int) -> void:
	_erguer(id, p, dir)

func _erguer(id: StringName, p: Vector3i, dir: int) -> void:
	var e: Estrutura = Peca.new() if Peca.e_peca(id) else (Porta.new() if id == &"porta" else EscadaDeCorda.new() if id == ESCADA else TorreDoMoinho.new() if id == &"moinho" else Estrutura.new())
	e.giro = dir
	e.configurar(String(id), p)
	if e is Peca:
		_limpar_lugar(e)
		pecas.append(e)
	e.fincar(_mundo)
	e.destruido.connect(_ao_destruir)
	_vivas[p] = e
	add_child(e)
	e.encostar(_mundo)
	if e.tipo == "telhado":
		_acertar_telhado(e)
	Emendas.refazer(self, p)
	_anotar_fogueiras()
	entrou.emit(e)

# Tocha e lampião caem quando somem com o que segura eles.
func _ao_mudar_bloco(p: Vector3i) -> void:
	if not Jogo.mando or _mundo.apoia(p):  # visitando, quem hospeda diz o que caiu
		return
	for d: Vector3i in LADOS + [Vector3i.UP]:
		var e := em(p + d)
		if e != null and e.dados().has("parede") and (p == e.celula + LADOS[e.giro - 4] if e.giro >= 4 else d == Vector3i.UP):
			quebrar(e.celula)

# O telhado é um só: quem entra ou sai muda a forma de todas as peças encostadas.
func _acertar_telhado(e: Peca) -> void:
	var giros := _telhados(e.celula, e.giro)
	var juntas := {}
	for c: Vector2i in giros:
		juntas[c] = no_canto(e.celula + Vector3i(c.x, 0, c.y) * Peca.PASSO)
		juntas[c].largar()
	var aguas := Telhado.aguas(giros)
	for c: Vector2i in juntas:
		juntas[c].aguas = aguas.map(func(a: Array) -> Array: return [Rect2i(a[0].position - c, a[0].size), a[1]])
	for c: Vector2i in juntas:
		juntas[c].segurar()

# As peças de telhado encostadas na que fica em p, contadas a partir dela: Vector2i -> giro.
func _telhados(p: Vector3i, dir: int) -> Dictionary:
	var giros := {Vector2i.ZERO: dir}
	var falta: Array[Vector2i] = [Vector2i.ZERO]
	while not falta.is_empty():
		var c: Vector2i = falta.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var outra := no_canto(p + Vector3i(c.x + d.x, 0, c.y + d.y) * Peca.PASSO)
			if not giros.has(c + d) and outra != null and outra.tipo == "telhado":
				giros[c + d] = outra.giro
				falta.append(c + d)
	return giros

# Graveto e pedrinha que estavam no lugar da peça caem do lado.
func _limpar_lugar(e: Peca) -> void:
	for c in Peca.lugares(StringName(e.tipo), e.celula, e.giro):
		for fundo in (Peca.FUNDO + 1 if e.tipo == "fundacao" else 1):
			var o: ObjetoMundo = _mundo.ocupados.get(c + Vector3i(0, -fundo, 0))
			if o != null and Encaixe._leve(o):
				Jogo.drops.soltar(StringName(o.dados()["pega"]), 1, Vector3(c) + Vector3(0.5, 1.2, 0.5))
				o.destruido.emit(o)
				o.arrancar()

# Tira do mundo e devolve o item no chão.
func quebrar(p: Vector3i) -> void:
	var e := em(p)
	if e != null:
		e.vida = 1
		e.golpear(&"")

# Vale qualquer célula dela.
func em(p: Vector3i) -> Estrutura:
	return _mundo.ocupados.get(p) as Estrutura

# A que tem p como o menor canto dela.
func no_canto(p: Vector3i) -> Estrutura:
	return _vivas.get(p)

# A mais perto primeiro.
func estacoes_perto(pos: Vector3) -> Array[StringName]:
	var quais := _vivas.values().filter(func(e: Estrutura) -> bool: return e.dados().has("estacao") and e.position.distance_to(pos) <= e.dados()["alcance"])
	quais.sort_custom(func(a: Estrutura, b: Estrutura) -> bool: return a.position.distance_squared_to(pos) < b.position.distance_squared_to(pos))
	var perto: Array[StringName] = []
	for e: Estrutura in quais:
		perto.append(StringName(e.dados()["estacao"]))
	return perto

func fogueiras() -> Array[Vector3]:
	return _fogueiras

func _anotar_fogueiras() -> void:
	_fogueiras.clear()
	for e: Estrutura in _vivas.values():
		if e.tipo == "fogueira":
			_fogueiras.append(e.position)

func _ao_destruir(o: ObjetoMundo) -> void:
	_vivas.erase(o.celula)
	var tinha := o.celulas()
	o.arrancar()  # larga as células antes de acertar as vizinhas
	Emendas.refazer(self, o.celula)
	if o is Peca:
		_tirar_peca(o as Peca, tinha)
	_anotar_fogueiras()
	saiu.emit(o as Estrutura, true)

# A beira passa pra vizinha, e o que estava preso na peça cai.
func _tirar_peca(e: Peca, tinha: Array[Vector3i]) -> void:
	pecas.erase(e)
	if e.tipo == "telhado":
		for d in Encaixe.LADOS:
			var outra := no_canto(e.celula + d)
			if outra != null and outra.tipo == "telhado":
				_acertar_telhado(outra as Peca)
	for outra in pecas:
		if outra.celula.distance_squared_to(e.celula) < 100:
			outra.segurar()
	for c in tinha:
		_ao_mudar_bloco(c)

func _unhandled_input(event: InputEvent) -> void:
	if Jogo.pausado:
		return
	if event.is_action_pressed("girar_peca"):
		giro = (giro + 1) % 4

# Onde a peça que está na mão de `j` vai: {p, dir}, ou {} se não há vaga pra onde se olha.
func vaga(j: Jogador) -> Dictionary:
	return Encaixe.achar(j.mao(), giro, j.raio, j.corpo.position + Jogador.OLHOS, self)

# Fantasma verde ou vermelho onde a construção vai ficar.
func _process(dt: float) -> void:
	var j: Jogador = Jogo.jogador
	if j == null or not conhece(j.mao()):
		_fantasma.visible = false
	elif Peca.e_peca(j.mao()):
		_espera_vaga -= dt
		if _espera_vaga <= 0:  # procurar vaga em casa grande custa: umas dez vezes por segundo basta
			_espera_vaga = 0.1
			_mostrar_peca(j.mao(), vaga(j))
	else:
		_mostrar(j, j.mao())

func _mostrar(j: Jogador, id: StringName) -> void:
	_fantasma.visible = not j.alvo.is_empty() and j.alvo["normal"] != Vector3i.ZERO
	if not _fantasma.visible:
		return
	var onde := encaixe(id, j.alvo["bloco"] + j.alvo["normal"], giro, j.corpo.position, j.alvo["normal"])
	var t := Estrutura.tamanho(id, onde["dir"])
	_espera_vaga -= get_process_delta_time()
	if _espera_vaga <= 0.0 or _ver != [id, onde]:  # a do moinho são centenas de células: não a cada quadro
		_espera_vaga = 0.1
		_pode = pode_colocar(id, onde["p"], onde["dir"]) == ""
	_ver = [id, onde]
	_fantasma.mesh = EscadaDeCorda.amostra() if id == ESCADA else Obras.obra(id)
	_fantasma.transform = Transform3D(Basis(), Vector3(onde["p"]) + Vector3(t.x / 2.0, 0.01, t.z / 2.0) + Estrutura.folga(_mundo, onde["p"], onde["dir"])) * Estrutura.pose(id, onde["dir"])
	_pintar_fantasma(_pode)

# A da casa aparece já emendada nas vizinhas.
func _mostrar_peca(id: StringName, onde: Dictionary) -> void:
	_fantasma.visible = not onde.is_empty()
	if onde.is_empty():
		return
	var p: Vector3i = onde["p"]
	var ver := [id, p, onde["dir"], pecas.size()]
	if ver != _ver:
		_ver = ver
		_fantasma.mesh = casario.molde_de(id, p, onde["dir"], Telhado.aguas(_telhados(p, onde["dir"])) if id == &"telhado" else []).malha()
		_fantasma.transform = casario.pose_de(id, p, onde["dir"])
	_pintar_fantasma(pode_colocar(id, p, onde["dir"]) == "")

func _pintar_fantasma(cabe: bool) -> void:
	_tinta.albedo_color = Color(0.3, 1, 0.4, 0.45) if cabe else Color(1, 0.25, 0.2, 0.45)

func id_save() -> StringName:
	return &"construcoes"

func salvar() -> Dictionary:
	var lista: Array = []
	for e: Estrutura in _vivas.values():
		lista.append(_linha(e))
	return {"lista": lista}

func _linha(e: Estrutura) -> Array:
	var dela := [e.tipo, e.celula.x, e.celula.y, e.celula.z, e.giro, e.cultura, e.plantado_em]
	if e.get("aberta") == true or e.adubada:
		dela.append(e.get("aberta") == true)
	if e.adubada:
		dela.append(true)
	return dela

# A que tem esta célula por menor canto: [vida, a linha dela na partida]. [] = nenhuma.
func estado(c: Vector3i) -> Array:
	return [no_canto(c).vida, _linha(no_canto(c))] if no_canto(c) != null else []

# Visitando: o que há nesta célula na ilha de quem hospeda.
func por_de_fora(c: Vector3i, estado_dela: Array) -> void:
	var e := no_canto(c)
	if estado_dela.is_empty():
		if e != null:
			e.sumir(e._pancada)
		return
	var dela: Array = estado_dela[1]
	if e != null and (e.tipo != dela[0] or e.giro != dela[4]):
		e.sumir(Vector3.ZERO)
		e = null
	if e == null:
		if not conhece(StringName(dela[0])):
			return
		_erguer(StringName(dela[0]), c, dela[4])
		e = no_canto(c)
		if e is EscadaDeCorda:
			(e as EscadaDeCorda).desenrolar()
	if e.cultura != dela[5] or e.plantado_em != dela[6]:
		if dela[5] == "":
			e.cultura = ""
		elif e.cultura != dela[5]:
			e.plantar(dela[5], dela[6])
		e.plantado_em = dela[6]
	e.adubada = dela.size() > 8 and dela[8]
	var aberta: bool = dela.size() > 7 and dela[7]
	if e.get("aberta") != null and e.get("aberta") != aberta:
		e.set("aberta", aberta)
		e.set_process(true)
	e.ficou_com(estado_dela[0], e._pancada if e._pancada != Vector3.ZERO else Vector3.FORWARD * 0.05)

func carregar(d: Dictionary) -> void:
	for e: Estrutura in _vivas.values():
		e.arrancar()
		saiu.emit(e, false)
	_vivas.clear()
	pecas.clear()
	_anotar_fogueiras()
	for c: Array in d.get("lista", []):
		if conhece(StringName(c[0])):
			_erguer(StringName(c[0]), Vector3i(int(c[1]), int(c[2]), int(c[3])), int(c[4]))
			if c.size() > 5 and c[5] != "":
				em(Vector3i(int(c[1]), int(c[2]), int(c[3]))).plantar(c[5], float(c[6]))
				em(Vector3i(int(c[1]), int(c[2]), int(c[3]))).adubada = c.size() > 8 and c[8]
			if c.size() > 7 and c[7]:
				no_canto(Vector3i(int(c[1]), int(c[2]), int(c[3]))).set("aberta", true)
