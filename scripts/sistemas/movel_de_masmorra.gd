extends ObjetoMundo
class_name MovelDeMasmorra
# O que é da dungeon e não se quebra nem se leva: alavanca, baú, chave no pedestal, tocha. Não é Construcao: não conta como obra de ninguém, e quem salva é a dungeon.

const MOVEIS := {
	"alavanca": {"nome": "alavanca", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"arca": {"nome": "baú antigo", "altura": 1, "caixa": Vector3(1, .8, .8)},
	"chave": {"nome": "chave", "caixa": Vector3(.7, 1.3, .7)},
	"mestra": {"nome": "chave mestra", "caixa": Vector3(.7, 1.3, .7)},
	"braseiro": {"nome": "braseiro", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"altar": {"nome": "altar", "altura": 1, "caixa": Vector3(1.7, 1, 1.7)},
	"vagonete": {"nome": "vagonete", "altura": 1, "caixa": Vector3(1, 1, 1)},
	"cristais": {"nome": "cristais", "altura": 1, "caixa": Vector3(.9, 1, .9)},
	"carrinho": {"nome": "vagonete", "altura": 1, "caixa": Vector3(1, 1.1, 1)},
	"manivela": {"nome": "alavanca do trilho", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"lanterna": {"nome": "lanterna apagada", "altura": 2, "caixa": Vector3(.7, 2.2, .7)},
	"placa": {"nome": "placa", "caixa": Vector3(.1, .1, .1)},
	"painel": {"nome": "painel de pedra", "altura": 3, "caixa": Vector3(1, 2.7, 1)},
	"tralha": {"nome": "tralha de mina", "altura": 1, "caixa": Vector3(.9, .9, .9)},
	"boca": {"nome": "boca da geleira", "altura": 1, "caixa": Vector3(9, 9, 9)},
	"torre": {"nome": "torre da mina", "altura": 1, "caixa": Vector3(6, 8, 6)},
	"coluna_de_gelo": {"nome": "coluna de gelo", "altura": 5, "caixa": Vector3(2, 5, 2)},
	"porta": {"nome": "porta", "altura": 1, "caixa": Vector3.ONE},
	"arvore_oca": {"nome": "árvore oca", "altura": 1, "caixa": Vector3(14, 16, 14)},
	"teia": {"nome": "teia", "altura": 1, "caixa": Vector3.ONE},
	"cogumelo": {"nome": "cogumelo", "altura": 1, "caixa": Vector3(.9, 1.2, .9)},
	"casulo": {"nome": "casulo", "caixa": Vector3.ONE},
	"alavanca_do_frio": {"nome": "alavanca do frio", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"alavanca_de_la": {"nome": "alavanca do frio", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"espelho": {"nome": "espelho de gelo", "altura": 2, "caixa": Vector3(.8, 1.9, .8)},
	"farol": {"nome": "farol", "altura": 1, "caixa": Vector3(.7, 1.1, .7)},
	"gelo_da_chave": {"nome": "chave no gelo", "altura": 1, "caixa": Vector3(.8, 1.5, .8)},
	"ventania": {"nome": "fresta do vento", "altura": 1, "caixa": Vector3.ONE},
	"gelo_do_vao": {"nome": "parede de gelo", "altura": 1, "caixa": Vector3.ONE},
	"no": {"nome": "fio preso", "altura": 1, "caixa": Vector3(.8, 1.3, .8)},
	"amarra": {"nome": "toco com um cabo", "altura": 1, "caixa": Vector3(1.0, 1.3, 1.0)},
	"ovo": {"nome": "casulo que se mexe", "altura": 1, "caixa": Vector3(.9, 1.3, .9)},
	"fio": {"nome": "fio de teia", "caixa": Vector3(.7, 2.4, .7)},
}
const GIRA := 1.6            # rad/s da chave
const PEGA_A := 1.25         # m: a chave se pega passando por ela

var masmorra: Masmorra
var sala := -1
var numero := 0              # qual das alavancas da sala, ou qual das portas
var _movel := MeshInstance3D.new()  # a parte que mexe
var _fogo: Fogo
var _brilho: MeshInstance3D  # a luz que sai pelas frestas do baú que tem coisa boa

func dados() -> Dictionary:
	return MOVEIS[tipo]

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	add_child(_corpo)
	add_child(_movel)
	match tipo:
		"placa":
			_corpo.mesh = Ferragem.placa()
			_movel.mesh = Ferragem.placa_acesa()
		"alavanca", "manivela":
			_corpo.mesh = Ferragem.base_da_alavanca()
			_movel.mesh = Ferragem.haste()
			_movel.position.y = Ferragem.EIXO
			_movel.rotation.z = _vai()
		"arca":
			_corpo.mesh = Ferragem.arca()
			_movel.mesh = Ferragem.tampa()
			_movel.position = Ferragem.DOBRADICA
			_movel.rotation.x = _vai()
			_corpo.rotation.y = virado
			_movel.reparent(_corpo, false)
			var raridade: String = Saque.do_bau(masmorra, sala, Jogo.semente)["raridade"]
			if raridade != "comum" and not usado():
				_brilho = MeshInstance3D.new()
				_brilho.mesh = Ferragem.brilho_da_arca(raridade)
				_brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_corpo.add_child(_brilho)
				if raridade == "unico":
					_brilho.add_child(_luzinha(Saque.COR[raridade], 1.0, 4.0))
		"chave", "mestra":
			_movel.mesh = Ferragem.chave(tipo == "mestra")
			_movel.position.y = 0.95
			add_child(_luzinha(Color("#ffd166"), 0.9, 3.5))
		"vagonete", "cristais", "tralha":
			_corpo.mesh = Modelos.malha({"vagonete": "vagonete", "cristais": "cristais_mina", "tralha": "tralha_mina"}[tipo])
			_corpo.rotation.y = _ao_acaso()
		"painel":
			_corpo.mesh = Ferragem.painel()
			_corpo.rotation.y = virado
		"braseiro" when masmorra.tema() == "mina":
			_corpo.mesh = Modelos.partes("lanterna_mina")["poste"]["malha"]
			_movel.mesh = Modelos.partes("lanterna_mina")["vidro"]["malha"]
			_movel.position = Modelos.partes("lanterna_mina")["vidro"]["pivo"]
			_corpo.rotation.y = virado
			_movel.reparent(_corpo, false)
			_fogo = Fogo.de_lanterna(masmorra.planta.grande(sala))
			_fogo.position = _movel.position + Vector3(0, 0, 0.25)
			_corpo.add_child(_fogo)
		"braseiro" when masmorra.tema() == "mata":
			_corpo.mesh = Mata.cogumelo()
			_corpo.rotation.y = _ao_acaso()
			_corpo.scale = Vector3.ONE * (0.95 + 0.3 * Mata.acaso(position))
			_fogo = Fogo.de_cogumelo(masmorra.planta.grande(sala))
			add_child(_fogo)
		"braseiro":
			_corpo.mesh = Ferragem.braseiro()
			_fogo = Fogo.de_braseiro()
			_fogo.position.y = Ferragem.BRASA
			add_child(_fogo)

# Em cima do trilho, o vagonete acompanha a linha; o resto cada um está de um jeito, sempre o mesmo no mesmo lugar.
func _ao_acaso() -> float:
	var linha := Recheio.trilho_de(masmorra, sala)
	if linha.has(celula):
		var l := Trilhos.ligas(linha, celula)
		return PI / 2.0 if not l.is_empty() and l[0].x != 0 else 0.0
	return posmod(celula.x * 13 + celula.z * 7, 8) * PI / 4.0 + 0.3

# Uma flecha bateu aqui. true = ela não finca: some, ou o móvel cuida dela.
func flechado(_id: StringName) -> bool:
	return false

func _tem_vida() -> bool:
	return tipo in ["chave", "mestra", "alavanca", "arca", "altar", "placa"]

func ajustar_alcance() -> void:
	pass

# A placa fica embaixo do trilho: quem ocupa a célula é o vagonete.
func celulas() -> Array[Vector3i]:
	return [] as Array[Vector3i] if tipo == "placa" else super()

# Só a sala em que se está gasta luz: a chama continua, e se vê de longe.
func alumiar(sim: bool) -> void:
	_fogo.alumiar(sim)

func usado() -> bool:
	return masmorra.estado.ligadas.has(_nome_dela()) if tipo == "alavanca" else masmorra.estado.pegos.has(sala)

func _nome_dela() -> String:
	return "%d %d" % [sala, numero]

func _vai() -> float:
	return (-0.6 if usado() else 0.6) if tipo == "alavanca" else (-1.9 if usado() else 0.0)

func texto_acao() -> String:
	match tipo:
		"alavanca":
			return "" if usado() else "Puxar a alavanca"
		"arca":
			return "" if usado() else "Abrir o baú"
		"braseiro" when masmorra.tema() == "gelada":
			return "Pegar fogo"
	return ""

func interagir(quem: Node = null) -> void:
	if tipo == "braseiro":
		if masmorra.tema() == "gelada" and quem is Jogador:
			(quem as Jogador).chama.pegar()
		return
	if usado():
		return
	if tipo == "alavanca":
		masmorra.estado.ligadas[_nome_dela()] = true
		Sons.tocar("alavanca", position)
	elif tipo == "arca":
		masmorra.estado.pegos[sala] = true
		Sons.tocar("arca", position)
		var tem := masmorra.vivas.do_bau(sala)
		if _brilho != null:
			_brilho.queue_free()
			_brilho = null
		if quem == Jogo.jogador or quem == null:
			for id: String in tem:
				if Dados.item(StringName(id)).get("raridade", "") == "unico":
					Eventos.aviso.emit("%s: %s" % [Saque.NOME["unico"], Dados.nome(StringName(id))])
		for id: String in tem:
			Jogo.drops.soltar(StringName(id), int(tem[id]), position + Vector3(0, 0.9, 0) + Vector3(sin(virado), 0, cos(virado)) * 0.5, 0.35)
	masmorra.vivas.mexeram(sala, quem as Jogador)

# Bater na alavanca puxa, e no baú abre. O resto é selado como a pedra, e continua dela depois que o selo cai.
func golpear(_item: StringName, quem: Jogador = null) -> String:
	if texto_acao() != "":
		interagir(quem)
		return ""
	return Selo.negar(_mundo, celula, Vector3i.UP)

func _process(dt: float) -> void:
	super(dt)
	if tipo in ["chave", "mestra"]:
		_movel.rotation.y += dt * GIRA
		_movel.position.y = 0.95 + 0.07 * sin(Jogo.tempo * 2.2)
	elif tipo == "placa":  # apertada, afunda e para de piscar
		var feita := masmorra.estado.feitas.has(sala)
		_corpo.position.y = move_toward(_corpo.position.y, -0.05 if feita else 0.0, dt * 0.3)
		_movel.visible = feita or fmod(Jogo.tempo, 1.6) < 1.1
	elif tipo == "alavanca":
		_movel.rotation.z = move_toward(_movel.rotation.z, _vai(), dt * 6.0)
	elif tipo == "arca":
		_movel.rotation.x = move_toward(_movel.rotation.x, _vai(), dt * 5.0)
