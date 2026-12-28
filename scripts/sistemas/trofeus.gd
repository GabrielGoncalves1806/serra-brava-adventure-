extends RefCounted
class_name Trofeus
# O que se pendura na parede: a cabeça de um chefe, a de um bicho dourado, e o peixe raro. A cabeça é a do próprio bicho, tirada do modelo dele, numa tábua.
# de = o modelo; ossos = o que da pele dele aparece ([] = ele inteiro, fora o que está em `sem`); abre = os que giram pra trás, como a tampa do mímico; tam = m da maior medida; gira = graus; sobe e entra = m, pra cima e tábua adentro.
# Troféu novo: uma linha aqui, uma em Estrutura.ESTRUTURAS, o item (com `serve` e `raridade`) e o desenho.

const OUTRA_VEZ := 0.25  # a chance de um chefe que já deu o dele dar outro
const QUATRO_PATAS := ["cabeca", "mandibula", "olhos", "orelha_e", "orelha_d", "nuca", "pescoco"]
const DUAS_PERNAS := ["cabeca", "mandibula", "olhos", "testa", "orelha_e", "ponta_e", "orelha_d", "ponta_d", "pescoco"]
const SLIME := ["gel_0", "gel_1", "gel_2", "gel_3", "olho_e", "sobr_e", "olho_d", "sobr_d", "boca"]
const TROFEUS := {
	"trofeu_ogro": {"de": "ogro", "ossos": ["cabeca", "mandibula", "olhos", "testa", "coque", "orelha_e", "orelha_d", "pescoco"], "tam": 0.9, "sobe": 0.06, "entra": 0.09},
	"trofeu_rei_da_mina": {"de": "rei_da_mina", "ossos": ["cabeca", "mandibula", "olhos", "testa", "coroa", "orelha_e", "ponta_e", "orelha_d", "ponta_d", "pescoco"], "tam": 1.05, "sobe": 0.03, "entra": 0.09},
	"trofeu_aranha_rainha": {"de": "aranha_rainha", "ossos": ["cabeca", "olho_e", "olho_d", "palpebra_e", "palpebra_d", "presa_e", "presa_d", "dente_e", "dente_d", "palpo_e", "palpo_d", "palpo_b_e", "palpo_b_d"], "tam": 0.9, "sobe": 0.04, "entra": 0.14},
	"trofeu_dragao": {"de": "dragao", "ossos": ["cabeca", "mandibula", "olho_e", "olho_d", "palpebra_e", "palpebra_d", "orelha_e", "orelha_d", "pescoco_6", "pescoco_5", "pescoco_4"], "tam": 1.3, "sobe": 0.05, "entra": 0.3},
	"trofeu_slime_rei": {"de": "slime_rei", "ossos": SLIME + ["coroa"], "tam": 0.86, "entra": 0.2},
	"trofeu_coelho": {"de": "coelho", "ossos": QUATRO_PATAS, "tam": 0.72, "entra": 0.09},
	"trofeu_cervo": {"de": "cervo", "ossos": QUATRO_PATAS, "tam": 0.98, "sobe": 0.12, "entra": 0.1},
	"trofeu_javali": {"de": "javali", "ossos": QUATRO_PATAS, "tam": 0.72},
	"trofeu_lobo": {"de": "lobo", "ossos": QUATRO_PATAS, "tam": 0.74},
	"trofeu_raposa": {"de": "raposa", "ossos": QUATRO_PATAS, "tam": 0.74},
	"trofeu_cabra": {"de": "cabra", "ossos": QUATRO_PATAS, "tam": 0.84, "sobe": 0.06, "entra": 0.16},
	"trofeu_mimico": {"de": "mimico", "ossos": ["caixa", "dentes_b", "lingua_1", "lingua_2", "lingua_3", "lingua_4", "pe_1", "pe_2", "pe_3", "pe_4"], "abre": ["tampa", "dentes_c", "olho_e", "olho_d"], "tam": 0.72},
	"trofeu_slime": {"de": "slime", "ossos": SLIME + ["broto"], "tam": 0.62, "entra": 0.16},
	"trofeu_goblin": {"de": "goblin", "ossos": DUAS_PERNAS + ["topete"], "tam": 0.86, "entra": 0.06},
	"trofeu_golem": {"de": "golem", "ossos": ["cabeca", "mandibula", "olhos", "pescoco"], "tam": 0.56, "entra": 0.09},
	"trofeu_aranha": {"de": "aranha", "ossos": [], "tam": 0.8, "gira": Vector3(90, 0, 0)},
	"trofeu_sapo": {"de": "sapo", "ossos": [], "sem": ["nenufar", "flor", "miolo_flor"], "tam": 0.66, "gira": Vector3(62, 0, 0)},
	"trofeu_morcego": {"de": "morcego", "ossos": [], "tam": 0.95},
}
const PEIXES := ["peixe_lua", "peixe_dourado", "peixe_pirarucu", "peixe_lanterna"]  # o raro já é o troféu
const FUNDO := 0.07       # m de tábua
const ENTRA := 0.05       # quanto a cabeça entra nela, se a linha não diz
const ESCURA := [Color("#5b3a22"), Color("#6d4629"), Color("#4a2e1b")]
const CLARA := [Color("#a8713c"), Color("#b98048"), Color("#95602f")]
const OURO := Color("#e0a93a")
const FERRO := Color("#5f6973")

static var _prontos := {}

static func tem(id: StringName) -> bool:
	return TROFEUS.has(String(id)) or String(id) in PEIXES

static func todos() -> Array:
	return TROFEUS.keys() + PEIXES

static func do_bicho(especie: String) -> StringName:
	return StringName("trofeu_" + especie) if TROFEUS.has("trofeu_" + especie) else &""

# O chefe de dungeon é um `chefe_<id dela>`: vale como o bicho de que é feito, se for ele mesmo. O Guarda da ruína é um ogro com outro nome, e não dá o do Ogro da serra.
static func de_quem(especie: String) -> String:
	if Animal.ESPECIES.has(especie):
		return especie
	var linha := Animal.linha(especie)
	return linha["de"] if Animal.ESPECIES[linha["de"]].get("chefe", "") == linha["chefe"] else especie

static func de_chefe(id: String) -> bool:
	return TROFEUS.has(id) and Animal.ESPECIES[TROFEUS[id]["de"]].has("chefe")

# Já teve um destes na mão?
static func ganhou(id: String) -> bool:
	return Jogo.progressao != null and Jogo.progressao.feito(("pescou:" if id in PEIXES else "trofeu:") + id)

# O dourado sempre dá. O chefe dá na primeira vitória (a de quem já tinha vencido antes de existir troféu também conta), e depois de vez em quando.
static func sai(especie: String, dourado: bool, ja_tem: bool, dado: float) -> StringName:
	var id := do_bicho(especie)
	if id == &"" or not (dourado or de_chefe(id) and (not ja_tem or dado < OUTRA_VEZ)):
		return &""
	return id

static func soltar(a: Animal) -> void:
	var dele := de_quem(a.especie)
	var id := sai(dele, a.dourado != null, ganhou("trofeu_" + dele), randf())
	if id != &"":
		_cair(id, a.corpo.position + Vector3(0, 1.0, 0.4))

# O de quem venceu o chefe desta dungeon antes de ele dar troféu.
static func soltar_o_que_faltou(dungeon: String, onde: Vector3) -> void:
	var id := do_bicho(de_quem("chefe_" + dungeon))
	if id != &"" and Jogo.progressao != null and not ganhou(id):
		_cair(id, onde)

static func _cair(id: StringName, onde: Vector3) -> void:
	Jogo.drops.soltar(id, 1, onde, Raros.ESPERA).realcar(Raros.raridade(id))
	Eventos.fez.emit("trofeu:" + id, 1)
	Eventos.aviso.emit("Pra pendurar na parede: " + Dados.nome(id))

# Na tábua, de costas pra parede: ela fica em z 0, e o bicho olha pra +Z. O meio dela é a origem.
static func malha(id: StringName) -> ArrayMesh:
	if not _prontos.has(id):
		_prontos[id] = _fazer(String(id))
	return _prontos[id]

static func _fazer(id: String) -> ArrayMesh:
	var fosca := Malha.new()
	var polida := Malha.new()
	var acesa := Malha.new()
	if id in PEIXES:
		var peixe := Modelos.malha(id)
		var caixa := peixe.get_aabb()
		var k := minf(0.96 / caixa.size.x, 1.1 / caixa.size.y)
		_tabua(fosca, polida, _oval(0.08 + caixa.size.x * k * 0.5, 0.08 + caixa.size.y * k * 0.3), CLARA, FERRO)
		var t := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(0, 0, FUNDO + caixa.size.z * k * 0.24) - caixa.get_center() * k)
		_somar(peixe, t, fosca, polida, acesa)
	else:
		var dele: Dictionary = TROFEUS[id]
		var chefe := de_chefe(id)
		var cabeca := _cabeca(dele)
		if not chefe:
			cabeca = Dourado.dourada(cabeca)
		var gira: Vector3 = dele.get("gira", Vector3.ZERO) * PI / 180.0
		var base := Basis.from_euler(gira)
		var caixa := Transform3D(base) * cabeca.get_aabb()
		var k: float = dele["tam"] / caixa.get_longest_axis_size()
		_tabua(fosca, polida, _escudo(0.46, 0.52) if chefe else _roda(0.36), ESCURA, OURO if chefe else FERRO)
		var meio := caixa.get_center()
		_somar(cabeca, Transform3D(base.scaled(Vector3.ONE * k), Vector3(-meio.x, -meio.y, -caixa.position.z) * k + Vector3(0, dele.get("sobe", 0.0), FUNDO - dele.get("entra", ENTRA))), fosca, polida, acesa)
	return Malha.num_so(fosca, polida, acesa)

static func _cabeca(dele: Dictionary) -> ArrayMesh:
	if dele.has("abre"):
		var fosca := Malha.new()
		var acesa := Malha.new()
		var feito := Esqueleto._pronto(dele["de"])
		var casa := func(o: String) -> Vector3: return feito["casas"][feito["nomes"].find(o)]
		for parte: Array in [[dele["ossos"], 0.0], [dele["abre"], -0.75]]:
			_somar(Esqueleto.peca(dele["de"], parte[0]), Transform3D(Basis(Vector3.RIGHT, parte[1]), casa.call(parte[0][0]) + Vector3(0, 0, 9)), fosca, fosca, acesa)
		return acesa.fechar(fosca.fechar(), Malha.material_aceso())
	if not dele["ossos"].is_empty():
		return Esqueleto.peca(dele["de"], dele["ossos"])
	return Modelos._juntar([[dele["de"], Transform3D(), {}, func(peca: String) -> bool: return not peca in dele.get("sem", [])]])

static func _somar(m: ArrayMesh, t: Transform3D, fosca: Malha, polida: Malha, acesa: Malha) -> void:
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var p := [t * v[idx[i]], t * v[idx[i + 1]], t * v[idx[i + 2]]]
			var destino := acesa if mat == Malha.material_aceso() else polida if mat == Malha.material_polido() or Malha.brilha(cores[idx[i]]) else fosca
			if p.any(func(q: Vector3) -> bool: return q.z >= 0.0):  # o que fica todo dentro da parede não se desenha
				destino.triangulo(p[0], p[1], p[2], cores[idx[i]])

# Prancha chanfrada com uma moldura fina em volta, em três tons de madeira.
static func _tabua(fosca: Malha, polida: Malha, contorno: PackedVector2Array, tons: Array, moldura: Color) -> void:
	var n := contorno.size()
	for i in n:
		var a := contorno[i]
		var b := contorno[(i + 1) % n]
		_faixa(fosca, a, b, 1.0, 0.0, 1.0, FUNDO * 0.55, tons[2])
		_faixa(polida, a, b, 1.0, FUNDO * 0.55, 0.96, FUNDO, moldura)
		_faixa(polida, a, b, 0.96, FUNDO, 0.88, FUNDO, moldura)
		_faixa(fosca, a, b, 0.88, FUNDO, 0.84, FUNDO * 0.8, tons[2])
		fosca.triangulo(Vector3(0, 0, FUNDO * 0.8), Vector3(b.x * 0.84, b.y * 0.84, FUNDO * 0.8), Vector3(a.x * 0.84, a.y * 0.84, FUNDO * 0.8), tons[i % 2])

static func _faixa(m: Malha, a: Vector2, b: Vector2, k0: float, z0: float, k1: float, z1: float, cor: Color) -> void:
	var p := [Vector3(a.x * k0, a.y * k0, z0), Vector3(b.x * k0, b.y * k0, z0), Vector3(b.x * k1, b.y * k1, z1), Vector3(a.x * k1, a.y * k1, z1)]
	m.triangulo(p[0], p[2], p[1], cor)
	m.triangulo(p[0], p[3], p[2], cor)

static func _roda(raio: float) -> PackedVector2Array:
	return _oval(raio, raio)

static func _oval(x: float, y: float) -> PackedVector2Array:
	var c := PackedVector2Array()
	for i in 14:
		c.append(Vector2(cos(TAU * i / 14.0) * x, sin(TAU * i / 14.0) * y))
	return c

# De brasão: reto em cima, com as pontas de fora, e fechando em bico embaixo.
static func _escudo(x: float, y: float) -> PackedVector2Array:
	var meio := [Vector2(0, 0.86), Vector2(0.42, 0.92), Vector2(0.80, 1.0), Vector2(0.94, 0.72), Vector2(0.98, 0.20), Vector2(0.86, -0.32), Vector2(0.52, -0.74)]
	var c := PackedVector2Array()
	c.append(Vector2(0, -1.0 * y))
	for i in range(meio.size() - 1, -1, -1):
		c.append(Vector2(meio[i].x * x, meio[i].y * y))
	for i in range(1, meio.size()):
		c.append(Vector2(-meio[i].x * x, meio[i].y * y))
	return c
