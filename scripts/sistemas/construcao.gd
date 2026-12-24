extends Node3D
class_name Construcao

const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]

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

static func conhece(id: StringName) -> bool:
	return Estrutura.ESTRUTURAS.has(String(id))

# "" = pode.
func pode_colocar(id: StringName, p: Vector3i) -> String:
	if not _mundo.solido(p + Vector3i.DOWN):
		return "Precisa de chão embaixo"
	for y in int(Estrutura.ESTRUTURAS[String(id)].get("altura", 1)):
		var c := p + Vector3i(0, y, 0)
		if not Mundo.dentro(c) or _mundo.bloco(c) != Mundo.Bloco.AR or _mundo.ocupados.has(c):
			return "Não cabe aqui"
		if Jogo.jogador != null and Jogo.jogador.ocupa(c):
			return "Você está em cima"
		for pessoa: Pessoa in Jogo.pessoas:
			if is_instance_valid(pessoa) and pessoa.ocupa(c):
				return "Tem alguém em cima"
	return ""

func todas() -> Array:
	return _vivas.values()

func colocar(id: StringName, p: Vector3i, dir: int) -> void:
	_erguer(id, p, dir)
	Eventos.construido.emit(id, p)

func _erguer(id: StringName, p: Vector3i, dir: int) -> void:
	var e := Estrutura.new()
	e.giro = dir
	e.configurar(String(id), p)
	e.fincar(_mundo)
	e.destruido.connect(_ao_destruir)
	_vivas[p] = e
	add_child(e)
	_ligar_cercas(p)
	_anotar_fogueiras()

# Tira do mundo e devolve o item no chão.
func quebrar(p: Vector3i) -> void:
	if _vivas.has(p):
		_vivas[p].vida = 1
		_vivas[p].golpear(&"")

func em(p: Vector3i) -> Estrutura:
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
	_ligar_cercas(o.celula)
	_anotar_fogueiras()

func _ligar_cercas(p: Vector3i) -> void:
	for c: Vector3i in [p] + LADOS.map(func(d: Vector3i) -> Vector3i: return p + d):
		if _e_cerca(c):
			_vivas[c].ligar_cerca(LADOS.filter(func(d: Vector3i) -> bool: return _e_cerca(c + d)))

func _e_cerca(p: Vector3i) -> bool:
	return _vivas.has(p) and _vivas[p].tipo == "cerca"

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
	var p: Vector3i = j.alvo["bloco"] + j.alvo["normal"]
	_fantasma.visible = true
	_fantasma.mesh = Modelos.malha(String(id))
	_fantasma.position = Vector3(p) + Vector3(0.5, 0.01, 0.5)
	_fantasma.rotation.y = giro * PI / 2.0
	_fantasma.scale = Vector3.ONE * Estrutura.ESTRUTURAS[String(id)].get("escala", 1.0)
	_tinta.albedo_color = Color(0.3, 1, 0.4, 0.45) if pode_colocar(id, p) == "" else Color(1, 0.25, 0.2, 0.45)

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
	_vivas.clear()
	_anotar_fogueiras()
	for c: Array in d.get("lista", []):
		if conhece(StringName(c[0])):
			_erguer(StringName(c[0]), Vector3i(int(c[1]), int(c[2]), int(c[3])), int(c[4]))
			if c.size() > 5 and c[5] != "":
				em(Vector3i(int(c[1]), int(c[2]), int(c[3]))).plantar(c[5], float(c[6]))
