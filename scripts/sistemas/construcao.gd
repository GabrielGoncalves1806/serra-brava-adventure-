extends Node3D
class_name Construcao

signal entrou(e: Estrutura)
signal saiu(e: Estrutura, quebrada: bool)  # false = o save foi recarregado

const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
const GIRO_DO_RIO: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.LEFT, Vector3i.BACK]  # pra onde o +x aponta em cada giro

var giro := 0
var _mundo: Mundo
var pecas: Array[Peca] = []  # só as da casa
var _vivas: Dictionary = {}  # Vector3i -> Estrutura
var _fogueiras: Array[Vector3] = []
var _fantasma := MeshInstance3D.new()
var _tinta := StandardMaterial3D.new()

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")
	_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fantasma.material_override = _tinta
	_fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantasma.visible = false
	add_child(_fantasma)
	Eventos.bloco_mudou.connect(_ao_mudar_bloco)

static func conhece(id: StringName) -> bool:
	return Estrutura.ESTRUTURAS.has(String(id))

# Quem mirou numa célula quer a construção onde? Grande cresce pro lado oposto de quem coloca;
# a de água desce até o rio e se vira pra correnteza. Devolve {p: menor canto, dir}.
func encaixe(id: StringName, mirada: Vector3i, dir: int, de: Vector3, face := Vector3i.UP) -> Dictionary:
	if id == &"fundacao":
		return Encaixe.solta(mirada, de, _mundo)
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
	if dir >= 4:  # presa na parede
		return _celula_livre(p, false) if _mundo.firme(p + LADOS[dir - 4]) else "Precisa de uma parede"
	var t := Estrutura.tamanho(id, dir)
	var na_agua: bool = Estrutura.ESTRUTURAS[String(id)].has("na_agua")
	if Estrutura.ESTRUTURAS[String(id)].has("na_beira") and not LADOS.any(func(d: Vector3i) -> bool: return _tem_agua(p + d)):
		return "Precisa ficar encostada na água"
	for x in t.x:
		for z in t.z:
			var pe := p + Vector3i(x, 0, z)
			if na_agua and _mundo.correnteza(pe) == Vector3i.ZERO:
				return "Só gira onde a água corre"
			if not _mundo.firme(pe + Vector3i.DOWN):
				return "Precisa de chão embaixo" if t.x * t.z == 1 else "Precisa de chão plano embaixo dela toda"
			for y in t.y:
				var problema := _celula_livre(pe + Vector3i(0, y, 0), na_agua)
				if problema != "":
					return problema
	return ""

func _celula_livre(c: Vector3i, na_agua: bool) -> String:
	var vazia := _mundo.bloco(c) == Mundo.Bloco.AR or na_agua and _mundo.bloco(c) == Mundo.Bloco.AGUA
	if not Mundo.dentro(c) or not vazia or _mundo.ocupados.has(c):
		return "Não cabe aqui"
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
	Eventos.construido.emit(id, p)

# Já estava no mundo quando ele começou: não conta como coisa que o jogador construiu.
func achado(id: StringName, p: Vector3i, dir: int) -> void:
	_erguer(id, p, dir)

func _erguer(id: StringName, p: Vector3i, dir: int) -> void:
	var e := Peca.new() if Peca.e_peca(id) else Estrutura.new()
	e.giro = dir
	e.configurar(String(id), p)
	if e is Peca:
		_limpar_lugar(e)
		pecas.append(e)
	e.fincar(_mundo)
	e.destruido.connect(_ao_destruir)
	_vivas[p] = e
	add_child(e)
	if e.tipo == "telhado":
		_acertar_telhado(e)
	Emendas.refazer(self, p)
	_anotar_fogueiras()
	entrou.emit(e)

# Tocha e lampião caem quando somem com o que segura eles.
func _ao_mudar_bloco(p: Vector3i) -> void:
	if _mundo.firme(p):
		return
	for d: Vector3i in LADOS + [Vector3i.UP]:
		var e := em(p + d)
		if e != null and e.dados().has("parede") and (p == e.celula + LADOS[e.giro - 4] if e.giro >= 4 else d == Vector3i.UP):
			quebrar(e.celula)

# O telhado é um só: quem entra ou sai muda a forma de todas as peças encostadas.
func _acertar_telhado(e: Peca) -> void:
	var juntas := {Vector2i.ZERO: e}
	var falta: Array[Vector2i] = [Vector2i.ZERO]
	while not falta.is_empty():
		var c: Vector2i = falta.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var outra := no_canto(e.celula + Vector3i(c.x + d.x, 0, c.y + d.y) * Peca.PASSO)
			if not juntas.has(c + d) and outra != null and outra.tipo == "telhado":
				juntas[c + d] = outra
				falta.append(c + d)
	var giros := {}
	for c: Vector2i in juntas:
		juntas[c].largar()
		giros[c] = juntas[c].giro
	var aguas := Telhado.aguas(giros)
	for c: Vector2i in juntas:
		juntas[c].aguas = aguas.map(func(a: Array) -> Array: return [Rect2i(a[0].position - c, a[0].size), a[1]])
	for c: Vector2i in juntas:
		juntas[c].segurar()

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

func estacoes_perto(pos: Vector3) -> Array[StringName]:
	var perto: Array[StringName] = []
	for e: Estrutura in _vivas.values():
		if e.dados().has("estacao") and e.position.distance_to(pos) <= e.dados()["alcance"]:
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
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		giro = (giro + 1) % 4

# Onde a peça que está na mão de `j` vai: {p, dir}, ou {} se não há vaga pra onde se olha.
func vaga(j: Jogador) -> Dictionary:
	return Encaixe.achar(j.mao(), giro, j.raio, j.corpo.position + Jogador.OLHOS, self)

# Fantasma verde ou vermelho onde a construção vai ficar.
func _process(_dt: float) -> void:
	var j: Jogador = Jogo.jogador
	_fantasma.visible = false
	if j == null or not conhece(j.mao()) or Peca.e_peca(j.mao()) or j.alvo.is_empty() or j.alvo["normal"] == Vector3i.ZERO:
		return
	var id := j.mao()
	var onde := encaixe(id, j.alvo["bloco"] + j.alvo["normal"], giro, j.corpo.position, j.alvo["normal"])
	var t := Estrutura.tamanho(id, onde["dir"])
	_fantasma.visible = true
	_fantasma.mesh = Obras.obra(id)
	_fantasma.transform = Transform3D(Basis(), Vector3(onde["p"]) + Vector3(t.x / 2.0, 0.01, t.z / 2.0)) * Estrutura.pose(id, onde["dir"])
	_tinta.albedo_color = Color(0.3, 1, 0.4, 0.45) if pode_colocar(id, onde["p"], onde["dir"]) == "" else Color(1, 0.25, 0.2, 0.45)

func id_save() -> StringName:
	return &"construcoes"

func salvar() -> Dictionary:
	var lista: Array = []
	for e: Estrutura in _vivas.values():
		lista.append([e.tipo, e.celula.x, e.celula.y, e.celula.z, e.giro, e.cultura, e.plantado_em, e is Peca and e.aberta])
	return {"lista": lista}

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
			if c.size() > 7 and c[7]:
				(no_canto(Vector3i(int(c[1]), int(c[2]), int(c[3]))) as Peca).aberta = true
