extends Node3D
class_name Relva
# Capim e flores em cima do chão de grama, junco na beira do rio e nenúfar na nascente. Só enfeite: não ocupa célula, não colide e sai sempre igual no mesmo mundo.

const LADO := Mundo.CHUNK
const CAMADA := Mundo.TAM.x * Mundo.TAM.z
const POR_BLOCO := 3      # tufos num bloco de mato fechado
const FLORES := [["petala", "#f4f1e6"], ["petala", "#f3c53f"], ["petala", "#b48ae0"]]  # uma cor por canteiro natural
const LADOS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
enum { CAPIM, FLOR, JUNCO = 4, NENUFAR, SAMAMBAIA, FOLHAS }  # posição em _malhas
const COM_MATO := [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.LAMA]
const SOBRA := 10.0       # o shader já encolheu tudo antes
const POR_QUADRO_US := 1500  # e quanto do quadro se gasta plantando: no celular um pedaço inteiro de uma vez é um tranco

var _mundo: Mundo
var _semente := 0
var _malhas: Array[ArrayMesh] = [Modelos.malha("capim")]
var _tufos: Dictionary = {}  # Vector2i do chunk -> um MultiMeshInstance3D por malha
var _sujos: Dictionary = {}
var _alagados: Dictionary = {}  # Vector3i com terra embaixo e corrente em cima
var _fila := PertoPrimeiro.new()
var _aqui := PertoPrimeiro.NENHUM
var _de_sobra: Array[Vector2i] = []
var _solta := true
var _aos_poucos := DisplayServer.get_name() != "headless"
var _plantando := PertoPrimeiro.NENHUM  # o pedaço que está pela metade
var _ate_x := 0                         # quantas fileiras dele já foram
var _mudas: Array[Array] = []           # o que elas deram: lugares, por malha
static var _vento: ShaderMaterial
static var _ate := 80.0   # até onde tem mato
static var _quanto := 1.0 # 1 = todo o mato

static func material() -> ShaderMaterial:
	if _vento == null:
		_vento = ShaderMaterial.new()
		_vento.shader = load("res://scripts/mundo/relva.gdshader")
	return _vento

func montar(mundo: Mundo, semente: int, tudo := true) -> void:
	_mundo = mundo
	_semente = semente
	for f: Array in FLORES:
		_malhas.append(Modelos.tingida("flor", {f[0]: f[1]}))
	for nome: String in ["junco", "nenufar", "samambaia"]:
		_malhas.append(Modelos.malha(nome))
	_malhas.append(Outono.folhas_no_chao())
	_fila.encher(mundo.pedacos())
	_montar_ate(INF if tudo else PertoPrimeiro.PERTO)
	Eventos.bloco_mudou.connect(_sujar)
	mundo.agua_mudou.connect(_ao_molhar)
	Eventos.construido.connect(func(_id: StringName, p: Vector3i) -> void:
		_sujar(p)
		_sujar(p + Vector3i(2, 0, 2)))  # a maior ocupa 3
	mundo.fora.brotou.connect(_fila.pedir)
	mundo.recarregado.connect(func() -> void:
		_fila.encher(mundo.pedacos())
		_alagados.clear()
		for i: int in mundo.corrente:
			_ao_molhar(Mundo.lugar(i)))

# O mato de uma ilha que chegou.
func somar(t: Trecho) -> void:
	var novos := []
	for x in t.lado.x / LADO:
		for z in t.lado.y / LADO:
			novos.append(t.origem / LADO + Vector2i(x, z))
	_fila.encher(novos)

func _sujar(p: Vector3i) -> void:
	if Mundo.pedaco(p.x, p.z) == _plantando:
		_ate_x = 0
	if _tufos.has(Mundo.pedaco(p.x, p.z)):  # senão nasce certo quando chegar a vez dele
		_sujos[Mundo.pedaco(p.x, p.z)] = true

# Só quando alaga ou seca de vez: mudar de força não mexe no capim. Vai pela fila, um pedaço por quadro.
func _ao_molhar(p: Vector3i) -> void:
	var alagou := _mundo.agua(p) > 0
	if alagou == _alagados.has(p) or not _mundo.bloco(p + Vector3i.DOWN) in COM_MATO:
		return
	if alagou:
		_alagados[p] = true
	else:
		_alagados.erase(p)
	_fila.pedir(Mundo.pedaco(p.x, p.z))

# Já nasceu todo o mato que dá pra ver daqui?
func montado() -> bool:
	return _plantando == PertoPrimeiro.NENHUM and _sujos.is_empty() and _fila.nada_a_menos_de(_longe())

func _longe() -> float:
	return _ate + SOBRA + LADO  # mais longe que isto não se vê

func _process(_dt: float) -> void:
	for c: Vector2i in _sujos:
		_refazer(c)
	_sujos.clear()
	var longe := _longe()
	if _plantando == PertoPrimeiro.NENHUM:
		_plantando = _fila.proximo(longe)
		_ate_x = 0
	if _plantando != PertoPrimeiro.NENHUM:
		_plantar_mais()
	if not _solta:
		return
	var onde := PertoPrimeiro.de_onde()[0]
	if Mundo.pedaco(floori(onde.x), floori(onde.y)) != _aqui:
		_aqui = Mundo.pedaco(floori(onde.x), floori(onde.y))
		_de_sobra = PertoPrimeiro.de_sobra(_tufos.keys(), longe)
	if not _de_sobra.is_empty():
		_soltar(_de_sobra.pop_back())

func _soltar(c: Vector2i) -> void:
	for g: MultiMeshInstance3D in _tufos.get(c, []):
		g.queue_free()
	if _tufos.erase(c):
		_fila.pedir(c)

func ver_ate(metros: float, quanto := 1.0) -> void:
	_ate = metros
	_quanto = quanto
	material().set_shader_parameter("encolhe_ate", metros)
	for c: Vector2i in _tufos:
		var aparece := _aparece(c)
		for g: MultiMeshInstance3D in _tufos[c]:
			g.visible = aparece
			g.visibility_range_end = metros + SOBRA
			_ralear(g.multimesh)

# Com o mato ralo da Leve, a mata das outras ilhas fica sem: ela já desenha o que o celular aguenta.
func _aparece(c: Vector2i) -> bool:
	var meio := c * LADO + Vector2i.ONE * (LADO / 2)
	return _quanto >= 1.0 or Mundo.em_casa(meio.x, meio.y) or _mundo.bioma(Vector3(meio.x, 0, meio.y)) != Terreno.Bioma.MATA

# Tudo, e daí em diante nada sai da memória.
func terminar() -> void:
	_solta = false
	_montar_ate(INF)

func _montar_ate(longe: float) -> void:
	var c := _fila.proximo(longe)
	while c != PertoPrimeiro.NENHUM:
		_refazer(c)
		c = _fila.proximo(longe)

# Umas fileiras do pedaço da vez, até onde o quadro deixa; pôr na cena é um passo só dele.
func _plantar_mais() -> void:
	var comeco := Time.get_ticks_usec()
	if _ate_x == 0:
		_mudas = _vazias()
	while _ate_x < LADO:
		_fileira(_plantando.x * LADO + _ate_x, _plantando, _mudas)
		_ate_x += 1
		if _aos_poucos and Time.get_ticks_usec() - comeco > POR_QUADRO_US:
			return
	var c := _plantando
	_plantando = PertoPrimeiro.NENHUM
	_por(c, _mudas)

func _refazer(c: Vector2i) -> void:
	_fila.falta.erase(c)
	if c == _plantando:
		_plantando = PertoPrimeiro.NENHUM
	var lugares := _vazias()
	for x in range(c.x * LADO, (c.x + 1) * LADO):
		_fileira(x, c, lugares)
	_por(c, lugares)

func _vazias() -> Array[Array]:
	var lugares: Array[Array] = []
	for m in _malhas:
		lugares.append([])
	return lugares

func _fileira(x: int, c: Vector2i, lugares: Array[Array]) -> void:
	for z in range(c.y * LADO, (c.y + 1) * LADO):
		var y := _chao(x, z)
		if y >= 0:
			_plantar(x, y, z, lugares)
		_enfeitar_rio(x, y, z, lugares)

func _por(c: Vector2i, lugares: Array[Array]) -> void:
	if not _tufos.has(c):
		_tufos[c] = _malhas.map(_novo_grupo)
	for g: MultiMeshInstance3D in _tufos[c]:
		g.visible = _aparece(c)
	for i in _malhas.size():
		var mm: MultiMesh = _tufos[c][i].multimesh
		_embaralhar(lugares[i], c)
		mm.instance_count = lugares[i].size()
		_ralear(mm)
		for k in lugares[i].size():
			mm.set_instance_transform(k, lugares[i][k])

# Fora de ordem, mostrar só os primeiros tira um pouco de cada canto, e não um pedaço inteiro.
func _embaralhar(lista: Array, c: Vector2i) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(c)
	for k in range(lista.size() - 1, 0, -1):
		var n := sorte.randi_range(0, k)
		var troca: Variant = lista[k]
		lista[k] = lista[n]
		lista[n] = troca

static func _ralear(mm: MultiMesh) -> void:
	mm.visible_instance_count = -1 if _quanto >= 1.0 else int(mm.instance_count * _quanto)

func _novo_grupo(malha: ArrayMesh) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.mesh = malha
	g.material_override = material()
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = _ate + SOBRA
	add_child(g)
	return g

# Altura da grama livre nesta coluna, ou -1.
func _chao(x: int, z: int) -> int:
	var y := Mundo.TAM.y
	if Mundo.em_casa(x, z):  # lida direto: são 256 colunas por pedaço
		var i := x + z * Mundo.TAM.x + (Mundo.TAM.y - 1) * CAMADA
		while i >= 0 and _mundo.blocos[i] == Mundo.Bloco.AR:
			i -= CAMADA
		y = i / CAMADA + 1 if i >= 0 else 0
	else:
		var nasceu := _mundo.nasceu(x, z)
		if nasceu > 0 and not _mundo.mexidas.has(Vector2i(x, z)) and _mundo.bloco(Vector3i(x, nasceu + 1, z)) == Mundo.Bloco.AR:
			y = nasceu + 1  # sem descer o céu inteiro, que no celular engasga
		while y > 0 and _mundo.bloco(Vector3i(x, y - 1, z)) == Mundo.Bloco.AR:
			y -= 1
	var chao := _mundo.bloco(Vector3i(x, y - 1, z)) if y > 0 else Mundo.Bloco.AR
	var no_canion := chao == Mundo.Bloco.TERRA_VERMELHA and _mundo.bioma(Vector3(x, 0, z)) == Terreno.Bioma.CANION  # em casa, a parede de terra vermelha não cria mato em cima
	if not no_canion and not chao in COM_MATO:
		return -1
	return -1 if _mundo.tem_coisa(Vector3i(x, y, z)) else y

# A sorte sai da coluna: mexer num bloco não embaralha o mato do lado.
func _plantar(x: int, y: int, z: int, lugares: Array[Array]) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(Vector3i(x, _semente, z))
	var mato := smoothstep(0.35, 0.75, Gerador._noise(_semente + 7, x / 9.0, z / 9.0))
	var bioma := _mundo.bioma(Vector3(x, 0, z))
	var ralo: float = {Terreno.Bioma.MATA: 0.45, Terreno.Bioma.SERRA: 0.5, Terreno.Bioma.PANTANO: 0.6, Terreno.Bioma.CANION: 0.22, Terreno.Bioma.OUTONO: 0.42}.get(bioma, 1.0)
	for k in POR_BLOCO:
		if sorte.randf() < lerpf(0.06, 0.62, mato) * ralo:
			lugares[CAPIM].append(_lugar(x, y, z, sorte))
	if bioma == Terreno.Bioma.MATA and sorte.randf() < 0.05 + 0.30 * smoothstep(0.4, 0.8, Gerador._noise(_semente + 57, x / 6.0, z / 6.0)):
		lugares[SAMAMBAIA].append(_lugar(x, y, z, sorte))
	if bioma == Terreno.Bioma.OUTONO and sorte.randf() < 0.28 + 0.50 * smoothstep(0.30, 0.65, Gerador._noise(_semente + 91, x / 5.0, z / 5.0)):
		lugares[FOLHAS].append(_lugar(x, y, z, sorte))
	if bioma != Terreno.Bioma.CAMPO:
		return
	var florido := smoothstep(0.62, 0.85, Gerador._noise(_semente + 19, x / 7.0, z / 7.0))
	if sorte.randf() < 0.008 + 0.38 * florido:
		var cor := int(Gerador._noise(_semente + 31, x / 16.0, z / 16.0) * 2.99)
		lugares[FLOR + cor].append(_lugar(x, y, z, sorte))

# Junco em touceiras, na terra encostada no rio; nenúfar onde a água do poço está parada.
func _enfeitar_rio(x: int, y: int, z: int, lugares: Array[Array]) -> void:
	var c := Vector2i(x, z)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(Vector3i(z, _semente + 5, x))
	if y < 0:
		var agua := Vector3i(x, Mundo.NIVEL_AGUA, z)
		var parada: bool = _mundo.rio.get(c, Vector2i.ONE) == Vector2i.ZERO or not _mundo.rio.has(c) and _mundo.bioma(Vector3(agua)) == Terreno.Bioma.PANTANO
		if parada and _mundo.agua(agua) == Mundo.FONTE and not _mundo.ocupados.has(agua) and sorte.randf() < 0.22:
			var folha := _lugar(x, Mundo.NIVEL_AGUA, z, sorte)
			folha.origin.y += MalhaChunk.ALTURA_AGUA + 0.03
			lugares[FOLHAS if sorte.randf() < 0.6 and Ilhas.em(Vector3(agua)).get("id", "") == "outono" else NENUFAR].append(folha)
	elif y == Mundo.NIVEL_AGUA + 1 and LADOS.any(func(d: Vector2i) -> bool: return _mundo.agua(Vector3i(x + d.x, Mundo.NIVEL_AGUA, z + d.y)) == Mundo.FONTE):
		var touceira := smoothstep(0.5, 0.8, Gerador._noise(_semente + 43, x / 5.0, z / 5.0))
		for k in 2:
			if sorte.randf() < 0.05 + 0.75 * touceira:
				lugares[JUNCO].append(_lugar(x, y, z, sorte))

func _lugar(x: int, y: int, z: int, sorte: RandomNumberGenerator) -> Transform3D:
	var tamanho := sorte.randf_range(0.75, 1.3)
	var onde := Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * tamanho),
		Vector3(x + sorte.randf_range(0.2, 0.8), y, z + sorte.randf_range(0.2, 0.8)))
	if PeleLisa.ligada:
		onde.origin.y = PeleLisa.altura(onde.origin)
	return onde
