extends ObjetoMundo
class_name Estrutura
# O que o jogador constrói. Algumas são estação de fabricar.
# base = células que ocupa; fio = onde o fio prende, a partir da posição; fonte = quanta força dá; usa = quanta gasta (0 = só precisa estar ligada);
# peca = o que guarda dentro, na Fabrica; corre = leva item em cima, e passa energia por contato; mastro = o conector só aparece quando tem fio; sem_fio = o que dizer a quem tenta prender um

signal mudou(e: Estrutura)  # o que se vê dela parado: outra malha, outra peça, ou começou ou acabou de tremer

const ESTRUTURAS := {
	"cerca": {"nome": "cerca", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"cerca": 1}, "caixa": Vector3(.6, 1.1, .6)},
	"fogueira": {"nome": "fogueira", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"fogueira": 1},
		"caixa": Vector3(.9, .7, .9), "estacao": "fire", "alcance": 4.0},
	"fornalha": {"nome": "fornalha", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"fornalha": 1},
		"caixa": Vector3(1, 1.4, 1), "peca": "maquina", "sem_fio": "Fornalha a lenha não usa fio. Com um kit elétrico ela passa a usar"},
	"fornalha_eletrica": {"nome": "fornalha elétrica", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"fornalha_eletrica": 1},
		"caixa": Vector3(1, 1.4, 1), "fio": Vector3(-0.42, 2.03, -0.42), "mastro": true, "usa": 2, "peca": "maquina"},
	"oficina": {"nome": "oficina", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"oficina": 1},
		"caixa": Vector3(1, .9, 1), "estacao": "workshop", "alcance": 5.0},
	"mesa_pedreiro": {"nome": "mesa de pedreiro", "vida": 6, "altura": 1, "ferramenta": "axe", "solta": {"mesa_pedreiro": 1},
		"caixa": Vector3(1, 1.05, .8), "estacao": "mason", "alcance": 6.0},
	"roda_agua": {"nome": "roda d’água", "vida": 10, "base": Vector3i(3, 3, 1), "ferramenta": "axe", "solta": {"roda_agua": 1},
		"caixa": Vector3(2.7, 2.7, .9), "na_agua": true, "fio": Vector3(0, 1.92, 0.65), "fonte": 6},
	"gerador": {"nome": "gerador", "vida": 10, "base": Vector3i(2, 2, 2), "ferramenta": "axe", "solta": {"gerador": 1},
		"caixa": Vector3(1.9, 1.5, 1.3), "fio": Vector3(-0.37, 1.61, 0), "fonte": 4, "peca": "maquina"},
	"moinho": {"nome": "moinho de vento", "vida": 14, "base": Vector3i(5, 10, 5), "ferramenta": "axe", "solta": {"moinho": 1},
		"caixa": Vector3(3.9, 9.6, 3.9), "fio": Vector3(-1.98, 2.98, 0), "fonte": 0, "peca": "moinho"},  # a força são as pás: TorreDoMoinho.forca
	"quadro_forca": {"nome": "quadro de força", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"quadro_forca": 1},
		"caixa": Vector3(1, 1.8, 1), "fio": Vector3(0, 2.03, -0.33)},
	"poste": {"nome": "poste", "vida": 6, "altura": 3, "ferramenta": "axe", "solta": {"poste": 1},
		"caixa": Vector3(.5, 3, .5), "fio": Vector3(0, 3, 0)},
	"serraria": {"nome": "serraria", "vida": 10, "base": Vector3i(2, 2, 2), "ferramenta": "axe", "solta": {"serraria": 1},
		"caixa": Vector3(1.9, 1.5, 1.7), "fio": Vector3(-0.78, 2.03, -0.88), "usa": 3, "peca": "maquina"},
	"bau": {"nome": "baú", "vida": 6, "altura": 1, "ferramenta": "axe", "solta": {"bau": 1},
		"caixa": Vector3(.9, .75, .7), "peca": "bau"},
	"cama": {"nome": "cama", "vida": 6, "base": Vector3i(1, 1, 2), "ferramenta": "axe", "solta": {"cama": 1}, "caixa": Vector3(.96, .7, 1.92)},
	"esteira": {"nome": "esteira", "vida": 4, "ferramenta": "axe", "solta": {"esteira": 1},
		"caixa": Vector3(.9, .4, 1), "fio": Vector3(-0.46, 2.03, -0.46), "mastro": true, "usa": 0, "peca": "esteira", "corre": true},
	"filtro": {"nome": "filtro", "vida": 5, "ferramenta": "axe", "solta": {"filtro": 1},
		"caixa": Vector3(1, 1.5, 1), "fio": Vector3(-0.46, 2.03, -0.46), "mastro": true, "usa": 1, "peca": "filtro", "corre": true},
	"funil": {"nome": "funil", "vida": 6, "altura": 1, "ferramenta": "axe", "solta": {"funil": 1},
		"caixa": Vector3(.8, .95, 1), "peca": "funil", "sem_fio": "O funil não usa energia: ele puxa no fôlego"},
	"bomba": {"nome": "bomba", "vida": 6, "altura": 1, "ferramenta": "axe", "solta": {"bomba": 1},
		"caixa": Vector3(.9, 1.15, .9), "na_beira": true, "fio": Vector3(0, 1.38, 0), "usa": 1},
	"quebrador": {"nome": "quebrador", "vida": 8, "altura": 1, "ferramenta": "axe", "solta": {"quebrador": 1},
		"caixa": Vector3(.95, 1.1, 1), "fio": Vector3(-0.42, 2.03, -0.42), "mastro": true, "usa": 1, "peca": "quebrador"},
	"colocador": {"nome": "colocador", "vida": 8, "altura": 2, "ferramenta": "axe", "solta": {"colocador": 1},
		"caixa": Vector3(.95, 1.9, 1), "fio": Vector3(-0.42, 2.03, -0.42), "mastro": true, "usa": 1, "peca": "colocador"},
	"composteira": {"nome": "composteira", "vida": 6, "altura": 2, "ferramenta": "axe", "solta": {"composteira": 1},
		"caixa": Vector3(1, 1.45, 1), "peca": "composteira", "sem_fio": "A composteira não usa energia: quem trabalha é a pedra"},
	"triturador": {"nome": "triturador", "vida": 12, "base": Vector3i(2, 3, 2), "ferramenta": "axe", "solta": {"triturador": 1},
		"caixa": Vector3(1.95, 2.45, 1.95), "fio": Vector3(-0.84, 2.12, -0.8), "usa": 4, "peca": "maquina"},
	"portal": {"nome": "portal", "vida": 14, "base": Vector3i(3, 3, 1), "ferramenta": "axe", "solta": {"portal": 1},
		"caixa": Vector3(2.96, 2.95, 0.98), "fio": Vector3(-1.42, 2.5, -0.33), "usa": 6, "peca": "portal"},
	"calha": {"nome": "calha", "vida": 3, "ferramenta": "axe", "solta": {"calha": 1}, "caixa": Vector3(1, .32, 1)},
	"tocha": {"nome": "tocha", "vida": 1, "ferramenta": "axe", "solta": {"tocha": 1}, "caixa": Vector3(.35, .75, .35), "parede": true},
	"lampiao": {"nome": "lampião", "vida": 1, "ferramenta": "axe", "solta": {"lampiao": 1}, "caixa": Vector3(.4, .6, .4), "parede": true},
	"trampolim": {"nome": "trampolim de gosma", "vida": 4, "ferramenta": "axe", "solta": {"trampolim": 1}, "caixa": Vector3(.95, .4, .95)},
	"pote_vagalume": {"nome": "pote de vagalumes", "vida": 1, "ferramenta": "axe", "solta": {"pote_vagalume": 1}, "caixa": Vector3(.4, .6, .4), "parede": true},
	"pote_borboleta": {"nome": "pote de borboletas", "vida": 1, "ferramenta": "axe", "solta": {"pote_borboleta": 1}, "caixa": Vector3(.4, .6, .4), "parede": true},
	"escada_corda": {"nome": "escada de corda", "vida": 2, "ferramenta": "axe", "solta": {"escada_corda": 1}, "caixa": Vector3(.7, 1, .2), "parede": true},
	# os troféus (Trofeus): só na parede
	"trofeu_ogro": {"nome": "troféu do Ogro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_ogro": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_rei_da_mina": {"nome": "troféu do Rei da mina", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_rei_da_mina": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_aranha_rainha": {"nome": "troféu da Aranha-rainha", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_aranha_rainha": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_dragao": {"nome": "troféu do Dragão", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_dragao": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_coelho": {"nome": "coelho de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_coelho": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_cervo": {"nome": "cervo de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_cervo": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_javali": {"nome": "javali de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_javali": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_lobo": {"nome": "lobo de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_lobo": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_goblin": {"nome": "goblin de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_goblin": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_golem": {"nome": "golem de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_golem": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_aranha": {"nome": "aranha de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_aranha": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_sapo": {"nome": "sapo de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_sapo": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_morcego": {"nome": "morcego de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_morcego": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_slime_rei": {"nome": "troféu do Slime rei", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_slime_rei": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_raposa": {"nome": "raposa de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_raposa": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_cabra": {"nome": "cabra de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_cabra": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_mimico": {"nome": "mímico de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_mimico": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"trofeu_slime": {"nome": "slime de ouro", "vida": 1, "ferramenta": "axe", "solta": {"trofeu_slime": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"peixe_lua": {"nome": "peixe-lua", "vida": 1, "ferramenta": "axe", "solta": {"peixe_lua": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"peixe_dourado": {"nome": "dourado", "vida": 1, "ferramenta": "axe", "solta": {"peixe_dourado": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"peixe_pirarucu": {"nome": "pirarucu", "vida": 1, "ferramenta": "axe", "solta": {"peixe_pirarucu": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	"peixe_lanterna": {"nome": "peixe-lanterna", "vida": 1, "ferramenta": "axe", "solta": {"peixe_lanterna": 1}, "caixa": Vector3(.9, .9, .9), "parede": true, "so_parede": true},
	# as da casa (Peca): casa = "modulo", um quadrado inteiro, ou "parede", a divisa entre dois. Já não se fabricam (a casa é de bloco): quem tem continua com elas, e quebradas devolvem o material
	"fundacao": {"nome": "fundação", "vida": 10, "base": Vector3i(3, 1, 3), "ferramenta": "axe", "solta": {"madeira": 2, "pedra": 6}, "caixa": Vector3(3, 1, 3), "casa": "modulo"},
	"piso": {"nome": "piso", "vida": 8, "base": Vector3i(3, 1, 3), "ferramenta": "axe", "solta": {"madeira": 3}, "caixa": Vector3(3, 1, 3), "casa": "modulo"},
	"piso_escada": {"nome": "piso com escada", "vida": 8, "base": Vector3i(3, 1, 3), "ferramenta": "axe", "solta": {"madeira": 5}, "caixa": Vector3(3, 1, 3), "casa": "modulo"},
	"parede": {"nome": "parede", "vida": 8, "base": Vector3i(3, 3, 1), "ferramenta": "axe", "solta": {"madeira": 3}, "caixa": Vector3(3, 3, 1), "casa": "parede"},
	"parede_porta": {"nome": "parede com porta", "vida": 8, "base": Vector3i(3, 3, 1), "ferramenta": "axe", "solta": {"madeira": 4}, "caixa": Vector3(3, 3, 1), "casa": "parede"},
	"parede_janela": {"nome": "parede com janela", "vida": 8, "base": Vector3i(3, 3, 1), "ferramenta": "axe", "solta": {"madeira": 4}, "caixa": Vector3(3, 3, 1), "casa": "parede"},
	"telhado": {"nome": "telhado", "vida": 8, "base": Vector3i(3, 1, 3), "ferramenta": "axe", "solta": {"madeira": 4}, "caixa": Vector3(3, 2, 3), "casa": "modulo"},
	"porta": {"nome": "porta", "vida": 6, "base": Vector3i(1, 2, 1), "ferramenta": "axe", "solta": {"porta": 1}, "caixa": Vector3(1, 2, .2)},
	"canteiro": {"nome": "canteiro", "vida": 3, "ferramenta": "hoe", "solta": {}, "caixa": Vector3(1, .3, 1)},
}

const LUZ_FORA := 0.25  # m: da chama da tocha presa até onde a luz nasce, pra longe da parede

var giro := 0  # quartos de volta
var desligada := false  # a chave dela, no quadro de força
var fogo: Fogo
var _malha := MeshInstance3D.new()
const KIT := &"kit_eletrico"
const EM_PE: Array[StringName] = [&"lampiao", &"pote_vagalume", &"pote_borboleta"]  # o que se pendura na parede sem tombar
const PES_POR_FILEIRA := {"cenoura": 3, "batata": 2, "milho": 2}
const MEIO_CRESCIDA := 0.4
var cultura := ""  # "" = canteiro vazio
var plantado_em := 0.0
var adubada := false  # a planta de agora já levou adubo
var _planta: MeshInstance3D
var _agua: MeshInstance3D  # a que corre na calha
var bicas: Array = []      # os lados em que a calha está despejando num lago
var _estagio := 0  # 1 = broto, 2 = meio, 3 = pronta

func dados() -> Dictionary:
	return ESTRUTURAS[tipo]

# Quanta força ela dá e quanta usa, ligada.
func forca() -> int:
	return dados().get("fonte", 0)

func gasto() -> int:
	return 0 if desligada else dados().get("usa", 0)

# Como o modelo fica dentro da célula. dir 4 a 7 = preso na parede daquele lado, inclinado pra fora.
static func pose(id: StringName, dir: int) -> Transform3D:
	if dir < 4:
		return Transform3D(Basis(Vector3.UP, dir * PI / 2.0), Vector3.ZERO)
	var parede := Vector3(Construcao.LADOS[dir - 4])
	if id == Construcao.ESCADA:
		return Transform3D(Basis(Vector3.UP, atan2(-parede.x, -parede.z)), Vector3.ZERO)
	if ESTRUTURAS[String(id)].has("so_parede"):  # rente a ela, olhando pra fora
		return Transform3D(Basis(Vector3.UP, atan2(-parede.x, -parede.z)), parede * 0.5 + Vector3(0, 0.5, 0))
	if id in EM_PE:  # pendurado, em pé
		return Transform3D(Basis(), parede * 0.28 + Vector3(0, 0.3, 0))
	return Transform3D(Basis(Vector3.UP.cross(-parede).normalized(), 0.45), parede * 0.42 + Vector3(0, 0.18, 0))

# Células que ela ocupa, já girada.
static func tamanho(id: StringName, dir: int) -> Vector3i:
	var dela: Dictionary = ESTRUTURAS[String(id)]
	var t: Vector3i = dela.get("base", Vector3i(1, dela.get("altura", 1), 1))
	return Vector3i(t.z, t.y, t.x) if dir % 2 == 1 else t

func configurar(novo_tipo: String, onde: Vector3i) -> void:
	super(novo_tipo, onde)
	var t := tamanho(StringName(tipo), giro)
	solido = solido or dados().has("base")
	position = Vector3(onde) + Vector3(t.x, 0, t.z) / 2.0

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var t := tamanho(StringName(tipo), giro)
	for x in t.x:
		for y in t.y:
			for z in t.z:
				lista.append(celula + Vector3i(x, y, z))
	return lista

func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"]
	if giro % 2 == 1:
		t = Vector3(t.z, t.y, t.x)
	return AABB(position - Vector3(t.x / 2, 0, t.z / 2), t)

# Onde o fio prende, no mundo.
func ponta() -> Vector3:
	return position + Basis(Vector3.UP, giro * PI / 2.0) * (dados().get("fio", Vector3.ZERO) as Vector3)

func _visual() -> void:
	_malha.mesh = Obras.fixa(StringName(tipo))
	if Engenho.precisa(tipo):
		_malha.add_child(Engenho.new(self))  # gira junto com ela
	if tipo == "quebrador":
		_malha.add_child(QuebradorVivo.new(self))
	elif tipo == "colocador":
		_malha.add_child(ColocadorVivo.new(self))
	elif tipo == "funil":
		_malha.add_child(FunilVivo.new(self))
	elif tipo == "filtro":
		_malha.add_child(FiltroVivo.new(self))
	elif tipo == "quadro_forca":
		_malha.add_child(QuadroVivo.new(self))
	elif tipo == "composteira":
		_malha.add_child(ComposteiraViva.new(self))
	elif tipo == "triturador":
		_malha.add_child(TrituradorVivo.new(self))
	elif tipo == "portal":
		_malha.add_child(PortalVivo.new(self))
	if dados().has("corre"):
		add_child(Carga.new(self))
	_malha.transform = pose(StringName(tipo), giro)
	add_child(_malha)
	add_to_group("construcao")
	if tipo == "fogueira":
		add_child(Fogo.da_fogueira())
	elif tipo in ["tocha", "lampiao"]:
		_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a luz sai de dentro dela: a sombra dela mesma cobria a parede
		var fora := -Vector3(Construcao.LADOS[giro - 4]) * LUZ_FORA if giro >= 4 else Vector3.ZERO
		_malha.add_child(Fogo.de_parede(tipo, _malha.basis.inverse() * fora))
	elif tipo == "pote_vagalume":
		_malha.add_child(Fogo.de_parede(tipo))
	elif tipo == "trampolim":
		add_child(Mola.new(self))
	elif tipo in Maquina.FORNALHAS:
		fogo = Fogo.da_fornalha(tipo == "fornalha_eletrica")
		_malha.add_child(fogo)  # gira junto, com a boca

# Troca de tipo sem sair do lugar.
func trocar_tipo(novo: String) -> void:
	tipo = novo
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_malha = MeshInstance3D.new()
	_visual()
	for nota: String in ["celula", "camada"]:  # o desenho novo ainda não sabe se está em caverna
		remove_meta(nota)
	_mundo.sombrear(self, position)
	mudou.emit(self)

# Cerca estica a trave pra cada vizinha.
func ligar_cerca(vizinhas: Array) -> void:
	_malha.rotation.y = 0.0
	_malha.mesh = Modelos.cerca(vizinhas)
	mudou.emit(self)

func ligar_calha(vizinhas: Array, desce: Array) -> void:
	_malha.rotation.y = 0.0
	_malha.mesh = Obras.calha(vizinhas)
	if _agua == null:
		_agua = MeshInstance3D.new()
		_agua.visible = false
		add_child(_agua)
	_agua.mesh = Obras.agua_da_calha(vizinhas, desce)
	mudou.emit(self)

# Presa na parede da casa, que é mais fina que o bloco: chega até a tábua, ou até o pilar.
static func folga(mundo: Mundo, p: Vector3i, dir: int) -> Vector3:
	if dir < 4:
		return Vector3.ZERO
	var segura: Vector3i = p + Construcao.LADOS[dir - 4]
	var dela := mundo.ocupados.get(segura) as Peca
	return Vector3(Construcao.LADOS[dir - 4]) * (0.4 if dela.miolo(segura) else 0.27) if dela != null else Vector3.ZERO

func encostar(mundo: Mundo) -> void:
	_malha.position += folga(mundo, celula, giro)

func curvar(modelo: StringName) -> void:
	if _malha.mesh != Obras.obra(modelo):
		_malha.mesh = Obras.obra(modelo)
		mudou.emit(self)

# O que dela não se mexe sozinho: Repetidas junta com o das outras iguais.
func parados() -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	if _treme > 0:
		return lista
	lista.append(_malha)
	for c in _malha.get_children():
		if c is Engenho:
			lista.append_array(c.parados())
	return lista

func _apanhar(forca: float, quem: Jogador = null) -> void:
	super(forca, quem)
	mudou.emit(self)

func texto_acao() -> String:
	if tipo == "esteira":
		var em_cima: StringName = Jogo.fabrica.peca(self).item if Jogo.fabrica != null else &""
		return "Pegar " + Dados.nome(em_cima).to_lower() if em_cima != &"" else ""
	if tipo == "canteiro":
		return "Colher " + cultura if crescimento() >= 1.0 else ""
	if tipo == "cama":
		return "Levantar" if Jogo.jogador != null and Jogo.jogador.dormindo else "Dormir"
	if tipo == "quadro_forca":
		return "Abrir quadro de força"
	if tipo == "portal":
		return "Usar o portal"
	if dados().has("parede"):
		return "Pegar " + String(dados()["nome"])
	if dados().has("estacao"):
		return "Usar " + String(dados()["nome"])
	if tipo == "fornalha" and Jogo.jogador != null and Jogo.jogador.mao() == KIT:
		return "Instalar o kit elétrico"
	return "Abrir " + String(dados()["nome"]) if dados().has("peca") else ""

# Mesa em que se fabrica: abrir não mexe em nada na ilha.
func so_abre_tela() -> bool:
	return dados().has("estacao") and not dados().has("peca") and tipo != "fornalha"

func interagir(quem: Node = null) -> void:
	if tipo == "canteiro":
		if crescimento() >= 1.0:
			colher()
			if quem == null or quem == Jogo.jogador:
				Eventos.fez.emit("colheu", 1)
		return
	if tipo == "esteira":
		_pegar_de_cima(quem as Jogador if quem != null else Jogo.jogador)
		return
	if tipo == "cama":
		if Jogo.sono != null:
			Jogo.sono.usar(quem as Jogador if quem != null else Jogo.jogador, self)
		return
	if dados().has("parede"):
		_recolher(quem as Jogador if quem != null else Jogo.jogador)
		return
	if tipo == "fornalha" and quem is Jogador and (quem as Jogador).mao() == KIT:
		(quem as Jogador).interacao.melhorar(self)
		return
	if quem != null and quem != Jogo.jogador:
		return
	if tipo == "quadro_forca":
		Eventos.quadro_aberto.emit(self)
	elif tipo == "portal":
		Eventos.portal_aberto.emit(self, false)
	elif dados().has("peca"):
		Eventos.peca_aberta.emit(self)
	elif dados().has("estacao"):
		Eventos.estacao_aberta.emit(StringName(dados()["estacao"]))

# O que está maduro cai no chão, e a terra fica pronta pra outra.
func colher() -> void:
	Jogo.drops.soltar(StringName(cultura), int(Dados.const_("colheita")[cultura]), position + Vector3.UP)
	Jogo.drops.soltar(StringName("semente_" + cultura), 1, position + Vector3.UP)
	cultura = ""
	Eventos.coisa_mudou.emit(self)

func _recolher(autor: Jogador) -> void:
	if autor.inventario.adicionar(StringName(tipo), 1) > 0:
		Junto.conta.aviso(autor, "Mochila cheia")
		return
	Junto.conta.som_pra(autor, "pegar")
	destruido.emit(self)
	arrancar()

func _pegar_de_cima(autor: Jogador) -> void:
	var e: Esteira = Jogo.fabrica.peca(self)
	if autor.inventario.adicionar(e.item, 1) == 0:
		e.tirar(e.item, 1)
		Junto.conta.som_pra(autor, "pegar")
	else:
		Junto.conta.aviso(autor, "Mochila cheia")

func plantar(nova: String, quando: float) -> void:
	cultura = nova
	adubada = false
	plantado_em = quando
	if _planta == null:
		_planta = MeshInstance3D.new()
		add_child(_planta)
	_estagio = 0
	_mostrar_planta()
	Eventos.coisa_mudou.emit(self)

# "" = pode.
func pode_adubar() -> String:
	if cultura == "":
		return "Plante primeiro, e adube depois"
	return "Já está no ponto de colher" if crescimento() >= 1.0 else ""

# Um pedaço da espera de uma vez, o `aduba` do item. "" = adubou.
func adubar(com: StringName = &"adubo") -> String:
	var problema := pode_adubar()
	if problema != "":
		return problema
	plantado_em -= float(Dados.const_("cultura_segundos")[cultura]) * float(Dados.item(com)["aduba"])
	adubada = true
	Lascas.do_objeto(get_parent(), "adubo", position + Vector3(0, 0.35, 0), Vector3.UP, true)
	Sons.tocar("golpe_terra", position)
	Eventos.coisa_mudou.emit(self)
	return ""

func _mostrar_planta() -> void:
	_planta.visible = cultura != ""
	if cultura == "":
		return
	var c := crescimento()
	var estagio := 1 if c < MEIO_CRESCIDA else (2 if c < 1.0 else 3)
	if estagio != _estagio:
		_estagio = estagio
		var nome := "broto" if estagio == 1 else "%s_%d" % [cultura, estagio]
		_planta.mesh = Modelos.horta(nome, PES_POR_FILEIRA[cultura], hash(celula) % 4)
	# dentro do estágio ela ainda estica um pouco, pra não crescer só aos pulos
	var dentro := c / MEIO_CRESCIDA if estagio == 1 else (c - MEIO_CRESCIDA) / (1.0 - MEIO_CRESCIDA)
	_planta.scale.y = lerpf(0.7, 1.0, dentro)

# 0 = acabou de plantar, 1 = pronto pra colher
func crescimento() -> float:
	if cultura == "":
		return 0.0
	return clampf((Jogo.tempo - plantado_em) / float(Dados.const_("cultura_segundos")[cultura]), 0.0, 1.0)

func _process(dt: float) -> void:
	var tremia := _treme > 0
	super(dt)
	if tremia and _treme <= 0:
		mudou.emit(self)
	if _planta != null:
		_mostrar_planta()
	if tipo == "calha" and _agua != null:
		_agua.visible = Jogo.fabrica != null and Jogo.fabrica.energia.molhado(self)
	elif tipo == "canteiro":
		var terra := Obras.canteiro(Jogo.fabrica != null and Jogo.fabrica.energia.molhado(self))
		if _malha.mesh != terra:
			_malha.mesh = terra
			mudou.emit(self)
