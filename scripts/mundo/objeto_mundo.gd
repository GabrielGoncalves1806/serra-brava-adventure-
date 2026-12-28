extends Node3D
class_name ObjetoMundo
# Qualquer coisa fincada numa célula do mundo: árvore, pedra, graveto, cerca, fogueira...

signal destruido(objeto: ObjetoMundo)

const DANO := [1, 2, 4, 6, 10]  # por nível, no que a pessoa construiu; no resto manda a Regua
const FRUTA_VOLTA_S := 80.0
const FRUTA_AO_QUEBRAR := 2  # colhendo são 3, e volta
const TREME_S := 0.3
const POR_UM_FIO := 0.001
# muda = o que ela solta pra plantar; escala = tamanho do desenho
# copa = árvore: tomba, ganha um furo na frente do jogador e volta a nascer; renasce = volta também
# dureza = ver Regua, com `vida` dizendo o tamanho (24 = normal); ferramenta = a que rende; pega = item que E recolhe; mole = espada também corta
const PAGINA := {"nome": "página", "ler": true, "caixa": Vector3(.6, .35, .6)}
const TIPOS := {
	"arvore": {"nome": "árvore", "copa": true, "muda": "muda_arvore", "dureza": "arvore", "vida": 24, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 5, "cipo": 1}, "caixa": Vector3(1, 3.8, 1)},
	"arvore_mata": {"nome": "árvore", "copa": true, "muda": "muda_mata", "dureza": "arvore", "vida": 32, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 7, "cipo": 1}, "caixa": Vector3(1, 4.4, 1)},
	"pinheiro_neve": {"nome": "pinheiro", "copa": true, "muda": "muda_pinheiro", "dureza": "arvore", "vida": 24, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 5}, "caixa": Vector3(1, 3.6, 1)},
	"arvore_brejo": {"nome": "árvore retorcida", "copa": true, "muda": "muda_brejo", "dureza": "arvore", "vida": 19, "altura": 3, "ferramenta": "axe", "solta": {"madeira": 3, "cipo": 2}, "caixa": Vector3(1, 2.9, 1)},
	"tronco": {"nome": "tronco caído", "dureza": "arvore", "vida": 12, "altura": 1, "ferramenta": "axe", "solta": {"madeira": 3}, "caixa": Vector3(1.2, .6, 1.2)},
	"pedra_neve": {"nome": "pedra", "dureza": "rocha", "vida": 24, "altura": 2, "ferramenta": "pick", "solta": {"pedra": 4}, "caixa": Vector3(1, 1.1, 1)},
	"pedra": {"nome": "pedra", "dureza": "rocha", "vida": 24, "altura": 2, "ferramenta": "pick", "solta": {"pedra": 4}, "caixa": Vector3(1, 1.1, 1)},
	"veio_cobre": {"nome": "veio de cobre", "dureza": "cobre", "vida": 24, "altura": 2, "ferramenta": "pick", "solta": {"cobre": 4}, "caixa": Vector3(1, 1.1, 1)},
	"veio_cobre_pobre": {"nome": "veio pobre de cobre", "dureza": "cobre", "vida": 16, "altura": 1, "ferramenta": "pick", "solta": {"cobre": 2}, "caixa": Vector3(.9, .6, .9)},
	"veio_cobre_rico": {"nome": "veio rico de cobre", "dureza": "cobre", "vida": 44, "altura": 2, "ferramenta": "pick", "solta": {"cobre": 9}, "caixa": Vector3(1.2, 1.5, 1.2)},
	"veio_estanho": {"nome": "veio de estanho", "dureza": "estanho", "vida": 24, "altura": 2, "ferramenta": "pick", "solta": {"estanho": 4}, "caixa": Vector3(1, 1.1, 1)},
	"veio_estanho_pobre": {"nome": "veio pobre de estanho", "dureza": "estanho", "vida": 16, "altura": 1, "ferramenta": "pick", "solta": {"estanho": 2}, "caixa": Vector3(.9, .6, .9)},
	"veio_estanho_rico": {"nome": "veio rico de estanho", "dureza": "estanho", "vida": 44, "altura": 2, "ferramenta": "pick", "solta": {"estanho": 9}, "caixa": Vector3(1.2, 1.5, 1.2)},
	"veio_ferro": {"nome": "veio de ferro", "dureza": "ferro", "vida": 24, "altura": 2, "ferramenta": "pick", "solta": {"ferro": 4}, "caixa": Vector3(1, 1.1, 1)},
	"veio_ferro_pobre": {"nome": "veio pobre de ferro", "dureza": "ferro", "vida": 16, "altura": 1, "ferramenta": "pick", "solta": {"ferro": 2}, "caixa": Vector3(.9, .6, .9)},
	"veio_ferro_rico": {"nome": "veio rico de ferro", "dureza": "ferro", "vida": 44, "altura": 2, "ferramenta": "pick", "solta": {"ferro": 9}, "caixa": Vector3(1.2, 1.5, 1.2)},
	"veio_carvao": {"nome": "veio de carvão", "dureza": "carvao", "vida": 24, "altura": 1, "ferramenta": "pick", "solta": {"carvao_pedra": 4}, "caixa": Vector3(1, .6, .9)},
	"arbusto": {"nome": "arbusto", "vida": 3, "ferramenta": "axe", "mole": true, "solta": {"graveto": 2, "muda_arbusto": 1}, "caixa": Vector3(1, 1, 1)},
	"graveto": {"nome": "graveto", "pega": "graveto", "caixa": Vector3(.8, .35, .8)},
	"pedrinha": {"nome": "pedra", "pega": "pedra", "caixa": Vector3(.7, .35, .7)},
	"cipo": {"nome": "cipó", "pega": "cipo", "caixa": Vector3(.8, .6, .8)},
	"menir": {"nome": "pedra antiga", "altura": 3, "caixa": Vector3(1, 3, 1)},
	"menir_2": {"nome": "pedra antiga", "altura": 2, "caixa": Vector3(1, 2.1, 1)},
	"altar": {"nome": "altar", "altura": 1, "caixa": Vector3(1.6, .8, 1)},
	"coluna": {"nome": "coluna", "altura": 3, "caixa": Vector3(.9, 3.2, .9)},
	"coluna_quebrada": {"nome": "coluna quebrada", "altura": 2, "caixa": Vector3(.9, 1.4, .9)},
	"tenda_rasgada": {"nome": "barraca velha", "caixa": Vector3(2.2, 1.5, 2)},
	"fogueira_velha": {"nome": "fogueira apagada", "caixa": Vector3(.9, .3, .9)},
	"ossada": {"nome": "ossada", "altura": 1, "caixa": Vector3(.9, .85, .9)},
	"mesa_velha": {"nome": "mesa velha", "altura": 1, "caixa": Vector3(1.1, .75, .7)},
	"pagina_1": PAGINA, "pagina_2": PAGINA, "pagina_3": PAGINA, "pagina_4": PAGINA, "pagina_5": PAGINA, "pagina_6": PAGINA,
	"cristal_luz": {"nome": "cristal", "dureza": "cristal", "vida": 24, "altura": 1, "ferramenta": "pick", "solta": {"cristal": 2}, "caixa": Vector3(.9, .9, .9)},
	"cogumelo": {"nome": "cogumelo", "pega": "cogumelo", "renasce": true, "caixa": Vector3(.6, .4, .6)},
	"flor_brejo": {"nome": "flor-lanterna", "pega": "flor_brejo", "renasce": true, "caixa": Vector3(.6, .6, .6)},
	# a ilha do cânion
	"palmeira": {"nome": "palmeira", "copa": true, "dureza": "arvore", "vida": 24, "altura": 3, "ferramenta": "axe", "solta": {"madeira": 4, "cipo": 2}, "caixa": Vector3(.8, 3.6, .8)},
	"cacto": {"nome": "cacto", "renasce": true, "dureza": "arvore", "vida": 12, "altura": 2, "ferramenta": "axe", "solta": {"figo_cacto": 3}, "caixa": Vector3(.9, 2.6, .9)},
	"cacto_bola": {"nome": "figo do cacto", "pega": "figo_cacto", "renasce": true, "caixa": Vector3(.9, .75, .9)},
	"agave": {"nome": "fibra de agave", "pega": "cipo", "renasce": true, "caixa": Vector3(1, .7, 1)},
	"arbusto_seco": {"nome": "arbusto seco", "vida": 2, "ferramenta": "axe", "mole": true, "solta": {"graveto": 2}, "caixa": Vector3(.9, .8, .9)},
	"veio_turquesa": {"nome": "veio de turquesa", "dureza": "cobre", "vida": 20, "altura": 1, "ferramenta": "pick", "solta": {"turquesa": 2}, "caixa": Vector3(1, .95, 1)},
	"pote": {"nome": "pote", "vida": 1, "mole": true, "solta": {"semente_milho": 1}, "caixa": Vector3(.6, .75, .6)},
	"pedra_vermelha": {"nome": "pedra vermelha", "dureza": "rocha", "vida": 20, "altura": 1, "ferramenta": "pick", "solta": {"pedra": 3, "terra_vermelha": 1}, "caixa": Vector3(1.1, .9, 1.1)},
	# o bosque de outono
	"arvore_outono": {"nome": "árvore dourada", "copa": true, "muda": "muda_dourada", "dureza": "arvore", "vida": 24, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 5, "cipo": 1}, "caixa": Vector3(.9, 4.4, .9)},
	"bordo": {"nome": "bordo", "copa": true, "muda": "muda_bordo", "dureza": "arvore", "vida": 24, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 5, "cipo": 1}, "caixa": Vector3(.9, 4.0, .9)},
	# plantadas (Pomar): a muda e a de meio tamanho, que ainda não seguram o corpo
	"muda_arvore": {"nome": "muda de árvore", "pega": "muda_arvore", "caixa": Vector3(.6, .65, .6)},
	"muda_mata": {"nome": "muda da mata", "pega": "muda_mata", "caixa": Vector3(.6, .65, .6)},
	"muda_pinheiro": {"nome": "muda de pinheiro", "pega": "muda_pinheiro", "caixa": Vector3(.6, .65, .6)},
	"muda_brejo": {"nome": "muda do brejo", "pega": "muda_brejo", "caixa": Vector3(.6, .65, .6)},
	"muda_dourada": {"nome": "muda dourada", "pega": "muda_dourada", "caixa": Vector3(.6, .7, .6)},
	"muda_bordo": {"nome": "muda de bordo", "pega": "muda_bordo", "caixa": Vector3(.6, .6, .6)},
	"muda_arbusto": {"nome": "muda de arbusto", "pega": "muda_arbusto", "caixa": Vector3(.6, .4, .6)},
	"meia_arvore": {"nome": "árvore nova", "escala": 0.5, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_arvore": 1}, "caixa": Vector3(.8, 1.9, .8)},
	"meia_mata": {"nome": "árvore nova", "escala": 0.45, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_mata": 1}, "caixa": Vector3(.8, 2.2, .8)},
	"meia_pinheiro": {"nome": "pinheiro novo", "escala": 0.5, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_pinheiro": 1}, "caixa": Vector3(.8, 1.9, .8)},
	"meia_brejo": {"nome": "árvore nova", "escala": 0.5, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_brejo": 1}, "caixa": Vector3(.8, 1.8, .8)},
	"meia_dourada": {"nome": "árvore dourada nova", "escala": 0.45, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_dourada": 1}, "caixa": Vector3(.8, 2.2, .8)},
	"meia_bordo": {"nome": "bordo novo", "escala": 0.45, "dureza": "arvore", "vida": 6, "ferramenta": "axe", "solta": {"muda_bordo": 1}, "caixa": Vector3(.8, 2.0, .8)},
	"meia_arbusto": {"nome": "arbusto novo", "escala": 0.65, "vida": 2, "ferramenta": "axe", "mole": true, "solta": {"muda_arbusto": 1}, "caixa": Vector3(.7, .6, .7)},
}
const COPA_EM_VOLTA := 2.0  # m do tronco até a ponta da copa mais larga
const VARIANTES := {"cacto": ["cacto", "cacto_2"], "pedra_vermelha": ["pedra_vermelha", "pedra_vermelha_2"], "arvore": ["arvore", "arvore_2"], "pedra": ["pedra", "pedra_2"], "arvore_mata": ["arvore_mata", "arvore_mata_2", "arvore_mata_3"],
	"pinheiro_neve": ["pinheiro_neve", "pinheiro_neve_2"], "arvore_brejo": ["arvore_brejo", "arvore_brejo_2"], "tronco": ["tronco_caido"],
	"meia_arvore": ["arvore", "arvore_2"], "meia_mata": ["arvore_mata", "arvore_mata_2"], "meia_pinheiro": ["pinheiro_neve", "pinheiro_neve_2"],
	"meia_brejo": ["arvore_brejo", "arvore_brejo_2"], "meia_arbusto": ["arbusto"],
	"arvore_outono": ["arvore_outono", "arvore_outono_2"], "bordo": ["bordo", "bordo", "bordo_2"], "meia_dourada": ["arvore_outono", "arvore_outono_2"], "meia_bordo": ["bordo", "bordo", "bordo_2"],
	"pagina_1": ["pagina"], "pagina_2": ["pagina"], "pagina_3": ["pagina"], "pagina_4": ["pagina"], "pagina_5": ["pagina"], "pagina_6": ["pagina"]}
static var miudo_ate := 85.0  # coisa miúda: a essa distância não se vê mesmo
static var fundo_ate := 0.0   # a que está dentro da rocha; 0 = sem limite

var tipo: String
var modelo := ""      # a variante que a célula sorteou
var celula: Vector3i
var vida := 1.0
var solido := false
var enterrado := false
var virado := INF    # giro escolhido; INF = sai da célula
var fruta_em := 0.0:  # Jogo.tempo em que a fruta volta
	set(quando):
		fruta_em = quando
		set_process(true)
var _mundo: Mundo
var _frutas: MeshInstance3D
var _corpo: MeshInstance3D
var _treme := 0.0      # segundos que faltam
var _pancada := Vector3.ZERO  # pra onde o golpe empurra; o tamanho é a força
var rumo := Vector3.ZERO      # pra onde a próxima pancada empurra, quando quem bate é uma máquina

func configurar(novo_tipo: String, onde: Vector3i) -> void:
	tipo = novo_tipo
	celula = onde
	vida = dados().get("vida", 1)
	solido = dados().has("altura")
	position = Vector3(onde) + Vector3(0.5, 0, 0.5)
	_visual()
	add_to_group("interagivel")

func dados() -> Dictionary:
	return TIPOS[tipo]

# Variante, giro e tamanho saem da célula: variado pela ilha, mas sempre igual no mesmo lugar.
func _visual() -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(celula)
	var opcoes: Array = VARIANTES.get(tipo, [tipo])
	var m := MeshInstance3D.new()
	modelo = opcoes[sorte.randi() % opcoes.size()]
	m.mesh = Modelos.malha(modelo)
	m.rotation.y = sorte.randf() * TAU
	if virado != INF:
		m.rotation.y = virado
	var folga := 0.14 if dados().has("copa") else 0.07
	m.scale = Vector3.ONE * sorte.randf_range(1.0 - folga, 1.0 + folga) * float(dados().get("escala", 1.0))
	m.scale.y *= sorte.randf_range(1.0 - folga, 1.0 + folga / 2.0)
	add_child(m)
	_corpo = m
	if tipo == "flor_brejo":
		m.add_child(_luzinha(Color("#7df0d0"), 0.9, 3.2))
	elif tipo == "cristal_luz":
		m.add_child(_luzinha(Color("#8f7bff"), 1.8, 7.0))
	if tipo == "arbusto":
		_frutas = MeshInstance3D.new()
		_frutas.mesh = Modelos.malha("frutas")
		m.add_child(_frutas)
	ajustar_alcance()

func ajustar_alcance() -> void:
	var ate := 0.0 if dados().has("altura") else miudo_ate
	if enterrado and fundo_ate > 0:
		ate = fundo_ate
	_corpo.visibility_range_end = ate
	if _frutas != null:
		_frutas.visibility_range_end = ate

func _luzinha(cor: Color, forca: float, alcance: float) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 0.55, 0.1)
	luz.light_color = cor
	luz.light_energy = forca
	luz.omni_range = alcance
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 22.0
	luz.distance_fade_length = 8.0
	luz.add_to_group("clareia")
	return luz

# Do meio dela até onde se encosta: quem é larga se usa contando daí.
func pra_encostar() -> float:
	return 0.0

# O corpo não atravessa esta célula dela?
func tapa(_c: Vector3i) -> bool:
	return solido

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for y in int(dados().get("altura", 1)):
		lista.append(celula + Vector3i(0, y, 0))
	return lista

func fincar(mundo: Mundo) -> void:
	_mundo = mundo
	for c in celulas():
		mundo.ocupados[c] = self
	mundo.sombrear(self, position)

func arrancar() -> void:
	if _mundo != null:
		for c in celulas():
			if _mundo.ocupados.get(c) == self:
				_mundo.ocupados.erase(c)
				_mundo.desocupou.emit(c)
	queue_free()

# Sai da cena sem sair do lugar: quem joga está longe, e nada em volta fica sabendo.
func guardar() -> void:
	for c in celulas():
		if _mundo.ocupados.get(c) == self:
			_mundo.ocupados.erase(c)
	queue_free()

func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"]
	return AABB(position - Vector3(t.x / 2, 0, t.z / 2), t)

# São milhares: só roda quem tem o que fazer. Construção cuida da sua vida.
func _ready() -> void:
	set_process(_treme > 0 or _tem_vida())

func _tem_vida() -> bool:
	return _frutas != null or self is Estrutura

func _process(_dt: float) -> void:
	if _frutas != null:
		_frutas.visible = Jogo.tempo >= fruta_em
	if _treme <= 0 and (_frutas.visible if _frutas != null else not _tem_vida()):  # com a fruta no pé não há o que olhar: quem colhe mexe em fruta_em
		set_process(false)
	if _treme > 0:
		_treme = maxf(0.0, _treme - _dt)
		var passou := 1.0 - _treme / TREME_S
		var balanco := sin(passou * TAU * 1.75) * (1.0 - passou)
		rotation = Vector3(_pancada.z, 0, -_pancada.x) * balanco

# Entre a câmera e quem joga: abre um furo em volta dele. Com a câmera dentro da copa, a copa sai inteira.
func furar(sim: bool, sem_copa := false) -> void:
	var m: ShaderMaterial = null
	if sim:
		m = Malha.material_sem_copa() if sem_copa else Malha.material_furado()
	(get_child(0) as GeometryInstance3D).material_override = m

# A lente está dentro da copa? Já estando, precisa se afastar um pouco mais pra ela voltar: senão, na beira, pisca.
func dentro_da_copa(lente: Vector3, ja_estava: bool) -> bool:
	var folga := 0.35 if ja_estava else 0.0
	var acima := lente.y - position.y
	var de := 2.4 if tipo == "arvore_mata" else 0.6  # a da mata tem o tronco limpo até lá
	return acima > de - folga and acima < 6.4 + folga and Vector2(lente.x - position.x, lente.z - position.z).length() < COPA_EM_VOLTA + folga

func texto_acao() -> String:
	if tipo == "arbusto":
		return "Colher frutas" if Jogo.tempo >= fruta_em else ""
	if dados().has("ler"):
		return "Ler a página"
	return "Pegar " + String(dados()["nome"]) if dados().has("pega") else ""

func interagir(quem: Node = null) -> void:
	if quem != null and not quem is Jogador:
		return
	var autor: Jogador = quem as Jogador if quem != null else Jogo.jogador
	var mochila := autor.inventario if quem != null and autor != null else Jogo.inventario
	if texto_acao() == "":
		return
	if tipo == "arbusto":
		Sons.tocar("passo_grama", position)
		fruta_em = Jogo.tempo + FRUTA_VOLTA_S
		Eventos.coisa_mudou.emit(self)
		Jogo.drops.soltar(&"fruta", 3, position + Vector3.UP)
		if randf() < 0.45:
			Jogo.drops.soltar([&"semente_cenoura", &"semente_batata", &"semente_milho"].pick_random(), 1, position + Vector3.UP)
		return
	if dados().has("ler"):
		Junto.conta.pagina(autor, int(tipo.trim_prefix("pagina_")))
		destruido.emit(self)
		arrancar()
		return
	var item := StringName(dados()["pega"])
	if mochila == null:
		return
	if mochila.adicionar(item, 1) > 0:
		Junto.conta.aviso(autor, "Mochila cheia")
		return
	Junto.conta.som_pra(autor, "pegar")
	destruido.emit(self)
	arrancar()

# Quantos golpes disto, inteiro, com este item; 0 = nem arranha.
func golpes(item: StringName) -> int:
	if dados().has("dureza"):
		return Regua.golpes(dados()["dureza"], item, dados()["vida"])
	var info := Dados.item(item)
	return ceili(float(dados()["vida"]) / (DANO[int(info.get("tier", 0))] if info.get("tool", "") == dados()["ferramenta"] else 1))

# Devolve "" ou o motivo de não ter funcionado.
func golpear(item: StringName, quem: Jogador = null) -> String:
	if texto_acao() != "" and not dados().has("vida"):
		if Jogo.mando:  # quem colhe é quem hospeda
			interagir(quem)
		return ""
	if not dados().has("vida"):
		return ""
	var aguenta := golpes(item)
	if aguenta == 0:
		_apanhar(0.02, quem)
		Lascas.faisca(get_parent(), _onde_bateu(), -_pancada.normalized())
		Sons.tocar("resvala", position)
		return Regua.precisa(dados()["dureza"])
	var de_maquina := rumo != Vector3.ZERO
	vida -= float(dados()["vida"]) / aguenta
	if vida < 0.001 * dados()["vida"]:  # a conta em pedaços não fecha redonda
		vida = 0.0
	_apanhar(0.035 if dados().has("copa") else 0.075, quem)
	Lascas.do_objeto(get_parent(), tipo, _onde_bateu(), -_pancada.normalized(), vida <= 0)
	Sons.golpe(tipo, position, vida <= 0, aguenta, 1.0 - vida_restante())
	Eventos.coisa_mudou.emit(self)
	if vida <= 0 and not Jogo.mando:  # fica por um fio até quem hospeda dizer que caiu
		vida = POR_UM_FIO
		return ""
	if vida <= 0:
		for id: String in dados()["solta"]:
			Jogo.drops.soltar(StringName(id), dados()["solta"][id], position + Vector3(0, 0.6, 0))
			Eventos.extraiu.emit(StringName(id))
		var mudas := Pomar.quantas() if dados().has("muda") else 0
		if de_maquina and dados().has("muda"):
			mudas = maxi(1, mudas)  # senão a farm pequena morre num dia de azar
		if mudas > 0:
			Jogo.drops.soltar(StringName(dados()["muda"]), mudas, position + Vector3(0, 0.6, 0))
		if tipo == "arbusto" and Jogo.tempo >= fruta_em:
			Jogo.drops.soltar(&"fruta", FRUTA_AO_QUEBRAR, position + Vector3(0, 0.6, 0))
		if dados().has("copa") and is_inside_tree():
			ArvoreCaindo.tombar(self, _pancada, _mundo)
		destruido.emit(self)
		arrancar()
	return ""

# Visitando: ela está assim agora, na ilha de quem hospeda. Se perdeu vida que aqui não se viu perder, treme. A lasca e o som vêm à parte (ContaNaRede).
func ficou_com(vida_dela: float, pancada: Vector3) -> void:
	if vida_dela < vida - POR_UM_FIO * 2.0:
		_pancada = pancada
		_treme = TREME_S
		set_process(true)
	vida = vida_dela

# Visitando: caiu na ilha de quem hospeda. O que ela solta vem de lá.
func sumir(pancada: Vector3) -> void:
	_pancada = pancada
	if dados().has("copa") and is_inside_tree() and pancada != Vector3.ZERO:
		ArvoreCaindo.tombar(self, _pancada, _mundo)
	destruido.emit(self)
	arrancar()

func _apanhar(forca: float, quem: Jogador = null) -> void:
	_treme = TREME_S
	set_process(true)
	_pancada = (Vector3.FORWARD if rumo == Vector3.ZERO else rumo) * forca
	if rumo != Vector3.ZERO:
		rumo = Vector3.ZERO
		return
	var autor := quem if quem != null else Jogo.jogador
	if autor != null:
		var dele := position - autor.corpo.position
		if dele.x != 0 or dele.z != 0:
			_pancada = Vector3(dele.x, 0, dele.z).normalized() * forca

# A casca do objeto, do lado de quem bate, na altura do golpe.
func _onde_bateu() -> Vector3:
	var t: Vector3 = dados()["caixa"]
	var altura := 0.5 if dados().has("copa") else t.y * 0.6  # na árvore, embaixo da copa
	return position - _pancada.normalized() * t.x * 0.42 + Vector3(0, altura, 0)

func vida_restante() -> float:
	return vida / dados().get("vida", 1)
