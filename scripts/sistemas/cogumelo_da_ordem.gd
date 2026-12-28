extends MovelDeMasmorra
class_name CogumeloDaOrdem
# Os cogumelos da sala piscam numa ordem, e a pessoa toca neles na mesma. Errou, apagam todos e piscam de novo. Cada um tem a sua cor e a sua nota. Quem conta a vez é o de número 0.

const COR := [Color("#5ff0d0"), Color("#ff8fc4"), Color("#ffd257"), Color("#7fb2ff"), Color("#ff9a5a"), Color("#b58cff")]
const NOTA := [0.8, 0.9, 1.0, 1.2, 1.35, 1.6]
const PISCA_S := 0.6         # cada um, na demonstração
const ESPERA_S := 2.2        # antes de mostrar outra vez

var certos := 0              # quantos já foram tocados na ordem (só no de número 0)
var _mostra := -0.8          # s da demonstração (só no de número 0)
var _aceso := 0.0            # s que falta pra apagar
var _pula := 0.0
var _claro := MeshInstance3D.new()

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	add_child(_corpo)
	_corpo.mesh = Mata.cogumelo_da_ordem(numero, false)
	_claro.mesh = Mata.cogumelo_da_ordem(numero, true)
	_corpo.rotation.y = numero * 1.3
	_claro.rotation.y = _corpo.rotation.y
	add_child(_claro)
	_mostrar()

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func irmaos() -> Array:
	return masmorra.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is CogumeloDaOrdem and m.sala == sala)

func chefe() -> CogumeloDaOrdem:
	return irmaos().filter(func(m: CogumeloDaOrdem) -> bool: return m.numero == 0)[0]

# A ordem sai da ilha e da sala: fechar e abrir não muda.
func ordem() -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash("%d cogumelos %d" % [Jogo.semente, sala])
	var l := range(irmaos().size())
	for k in range(l.size() - 1, 0, -1):
		var q := sorte.randi() % (k + 1)
		var a: int = l[k]
		l[k] = l[q]
		l[q] = a
	return l

func aceso() -> bool:
	return usado() or _aceso > 0

func texto_acao() -> String:
	return "" if usado() else "Tocar o cogumelo"

func interagir(_quem: Node = null) -> void:
	if not usado():
		chefe().tocaram(numero)

func golpear(_item: StringName, quem: Jogador = null) -> String:
	interagir(quem)
	return ""

func flechado(_id: StringName) -> bool:
	interagir()
	return false

func tocaram(qual: int) -> void:
	var todos := irmaos()
	var certo: bool = ordem()[certos] == qual
	for m: CogumeloDaOrdem in todos:
		if m.numero == qual:
			m.acender(INF if certo else 0.25)
	_mostra = -ESPERA_S
	if not certo:
		certos = 0
		Sons.tocar("apaga_lanterna", position)
		for m: CogumeloDaOrdem in todos:
			m._aceso = minf(m._aceso, 0.25)
		return
	certos += 1
	if certos == todos.size():
		masmorra.vivas.fazer(sala)

func acender(por: float) -> void:
	_aceso = por
	_pula = 1.0
	Sons.tocar("acende_lanterna", position, NOTA[numero % NOTA.size()])

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_aceso = maxf(0.0, _aceso - dt)
	_pula = maxf(0.0, _pula - dt * 2.5)
	if numero == 0 and certos == 0 and not usado() and _tem_gente():
		var antes := _mostra
		_mostra += dt
		var l := ordem()
		for k in l.size():
			var em := k * PISCA_S
			if antes < em and _mostra >= em:
				for m: CogumeloDaOrdem in irmaos():
					if m.numero == l[k]:
						m.acender(PISCA_S * 0.75)
		if _mostra > l.size() * PISCA_S:
			_mostra = -ESPERA_S
	_mostrar()

func _tem_gente() -> bool:
	return Jogo.sem_amigos().any(func(p: Pessoa) -> bool: return is_instance_valid(p) and p.corpo != null and masmorra.sala_em(p.corpo.position + Vector3.UP * 0.5) == sala)

func _mostrar() -> void:
	_claro.visible = aceso()
	_corpo.visible = not _claro.visible
	var incha := 1.0 + 0.22 * sin(_pula * PI)
	_claro.scale = Vector3(incha, 2.0 - incha, incha)
	_corpo.scale = Vector3.ONE * (1.0 + 0.02 * sin(Jogo.tempo * 1.7 + numero))
