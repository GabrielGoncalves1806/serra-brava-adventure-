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
	"porta": {"nome": "porta", "altura": 1, "caixa": Vector3.ONE},
}
const GIRA := 1.6            # rad/s da chave
const PEGA_A := 1.25         # m: a chave se pega passando por ela

var masmorra: Masmorra
var sala := -1
var numero := 0              # qual das alavancas da sala, ou qual das portas
var _movel := MeshInstance3D.new()  # a parte que mexe
var _fogo: Fogo

func dados() -> Dictionary:
	return MOVEIS[tipo]

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	add_child(_corpo)
	add_child(_movel)
	match tipo:
		"alavanca":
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
		"chave", "mestra":
			_movel.mesh = Ferragem.chave(tipo == "mestra")
			_movel.position.y = 0.95
			add_child(_luzinha(Color("#ffd166"), 0.9, 3.5))
		"braseiro":
			_corpo.mesh = Ferragem.braseiro()
			_fogo = Fogo.de_braseiro()
			_fogo.position.y = Ferragem.BRASA
			add_child(_fogo)

func _tem_vida() -> bool:
	return tipo != "braseiro"

func ajustar_alcance() -> void:
	pass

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
	return ""

func interagir(quem: Node = null) -> void:
	if usado():
		return
	if tipo == "alavanca":
		masmorra.estado.ligadas[_nome_dela()] = true
		Sons.tocar("alavanca", position)
	elif tipo == "arca":
		masmorra.estado.pegos[sala] = true
		Sons.tocar("arca", position)
		var tem := masmorra.vivas.do_bau(sala)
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
	elif tipo == "alavanca":
		_movel.rotation.z = move_toward(_movel.rotation.z, _vai(), dt * 6.0)
	elif tipo == "arca":
		_movel.rotation.x = move_toward(_movel.rotation.x, _vai(), dt * 5.0)
