extends Node3D
class_name Construcao

signal entrou(e: Estrutura)
signal saiu(e: Estrutura, quebrada: bool)  # false = o save foi recarregado

const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
const GIRO_DO_RIO: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.LEFT, Vector3i.BACK]  # pra onde o +x aponta em cada giro

var giro := 0
var _mundo: Mundo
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
	if dir >= 4:  # presa na parede
		return _celula_livre(p, false) if _mundo.solido(p + LADOS[dir - 4]) else "Precisa de uma parede"
	var t := Estrutura.tamanho(id, dir)
	var na_agua: bool = Estrutura.ESTRUTURAS[String(id)].has("na_agua")
	if Estrutura.ESTRUTURAS[String(id)].has("na_beira") and not LADOS.any(func(d: Vector3i) -> bool: return _tem_agua(p + d)):
		return "Precisa ficar encostada na água"
	for x in t.x:
		for z in t.z:
			var pe := p + Vector3i(x, 0, z)
			if na_agua and _mundo.correnteza(pe) == Vector3i.ZERO:
				return "Só gira onde a água corre"
			if not _mundo.solido(pe + Vector3i.DOWN):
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
	var e := Estrutura.new()
	e.giro = dir
	e.configurar(String(id), p)
	e.fincar(_mundo)
	e.destruido.connect(_ao_destruir)
	_vivas[p] = e
	add_child(e)
	Emendas.refazer(self, p)
	_anotar_fogueiras()
	entrou.emit(e)

# Tocha e lampião caem quando somem com o que segura eles.
func _ao_mudar_bloco(p: Vector3i) -> void:
	if _mundo.solido(p):
		return
	for d: Vector3i in LADOS + [Vector3i.UP]:
		var e := em(p + d)
		if e != null and e.dados().has("parede") and (p == e.celula + LADOS[e.giro - 4] if e.giro >= 4 else d == Vector3i.UP):
			quebrar(e.celula)

# Tira do mundo e devolve o item no chão.
func quebrar(p: Vector3i) -> void:
	var e := em(p)
	if e != null:
		e.vida = 1
		e.golpear(&"")

# Vale qualquer célula dela.
func em(p: Vector3i) -> Estrutura:
	return _mundo.ocupados.get(p) as Estrutura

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
	o.arrancar()  # larga as células antes de acertar as vizinhas
	Emendas.refazer(self, o.celula)
	_anotar_fogueiras()
	saiu.emit(o as Estrutura, true)

func _unhandled_input(event: InputEvent) -> void:
	if Jogo.pausado:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		giro = (giro + 1) % 4

# Fantasma verde ou vermelho onde a construção vai ficar.
func _process(_dt: float) -> void:
	var j: Jogador = Jogo.jogador
	_fantasma.visible = false
	if j == null or not conhece(j.mao()) or j.alvo.is_empty() or j.alvo["normal"] == Vector3i.ZERO:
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
		lista.append([e.tipo, e.celula.x, e.celula.y, e.celula.z, e.giro, e.cultura, e.plantado_em])
	return {"lista": lista}

func carregar(d: Dictionary) -> void:
	for e: Estrutura in _vivas.values():
		e.arrancar()
		saiu.emit(e, false)
	_vivas.clear()
	_anotar_fogueiras()
	for c: Array in d.get("lista", []):
		if conhece(StringName(c[0])):
			_erguer(StringName(c[0]), Vector3i(int(c[1]), int(c[2]), int(c[3])), int(c[4]))
			if c.size() > 5 and c[5] != "":
				em(Vector3i(int(c[1]), int(c[2]), int(c[3]))).plantar(c[5], float(c[6]))
