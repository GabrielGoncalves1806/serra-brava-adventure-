extends MovelDeMasmorra
class_name AltarDoChefe
# O altar da sala do chefe. Dorme até ele cair pela primeira vez; depois, com o invocador, chama ele de novo.
# Sem abrir tela, diz tudo: as três pedras acendem conforme a espera passa, em cima flutua o que ele pede, e de perto se lê quanto falta.

const PEDRAS := 3       # as que contam a espera
const LE_A := 7.0       # m
const ACESA := Color("#ffb84d")
const APAGADA := Color("#3b3630")

var _pedras: Array[MeshInstance3D] = []
var _pede := Sprite3D.new()
var _letra := Label3D.new()
var _luz := OmniLight3D.new()
static var _tintas: Array[StandardMaterial3D] = []

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Ferragem.altar()
	_corpo.rotation.y = virado
	add_child(_corpo)
	if _tintas.is_empty():
		for cor: Color in [APAGADA, ACESA * 1.7]:
			var t := StandardMaterial3D.new()
			t.albedo_color = cor
			t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_tintas.append(t)
	for k in PEDRAS:
		var m := MeshInstance3D.new()
		m.mesh = Ferragem.pedrinha()
		m.position = Vector3((k - 1) * 0.34, 0.46, 0.38)
		_corpo.add_child(m)
		_pedras.append(m)
	_pede.texture = Dados.icone(StringName(masmorra.estado.altar()["invocador"]))
	_pede.pixel_size = 0.62 / maxf(1.0, _pede.texture.get_width() if _pede.texture != null else 1.0)
	_pede.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pede.shaded = false
	add_child(_pede)
	_letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_letra.font_size = 48
	_letra.pixel_size = 0.0052
	_letra.outline_size = 14
	_letra.position.y = 2.05
	add_child(_letra)
	_luz.light_color = Color("#ffb060")
	_luz.omni_range = 4.0
	_luz.light_energy = 1.1
	_luz.position = Vector3(0, 1.5, 0)
	add_child(_luz)
	_mostrar()

# A mesa é larga: três células, de lado pra quem chega.
func celulas() -> Array[Vector3i]:
	var pro_lado := Vector3i(roundi(cos(virado)), 0, roundi(-sin(virado)))
	return [celula, celula + pro_lado, celula - pro_lado]

func acordado() -> bool:
	return masmorra.estado.vitorias > 0

func pronto() -> bool:
	return acordado() and not masmorra.estado.chamado and masmorra.estado.falta() <= 0

# Quantas das três estão acesas agora.
func acesas() -> int:
	if not acordado() or masmorra.estado.chamado:
		return 0
	var espera := float(masmorra.estado.altar()["dias"]) * float(Dados.const_("dia_segundos"))
	return clampi(floori((1.0 - masmorra.estado.falta() / espera) * PEDRAS + 0.001), 0, PEDRAS)

func usado() -> bool:
	return false

func texto_acao() -> String:
	if not acordado() or masmorra.estado.chamado:
		return ""
	var problema := masmorra.estado.motivo_do_altar(Jogo.inventario) if Jogo.inventario != null else ""
	return "Chamar o chefe de novo" if problema == "" else problema

func interagir(quem: Node = null) -> void:
	var autor: Jogador = quem as Jogador if quem != null else Jogo.jogador
	if autor == null:
		return
	var problema := masmorra.vivas.chamar(autor)
	if problema != "" and autor == Jogo.jogador:
		Eventos.aviso.emit(problema)

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	return Selo.negar(_mundo, celula, Vector3i.UP)

func _process(_dt: float) -> void:
	_mostrar()

func _mostrar() -> void:
	var quantas := acesas()
	for k in PEDRAS:
		_pedras[k].material_override = _tintas[1 if k < quantas else 0]
	_luz.visible = quantas == PEDRAS
	_pede.visible = acordado() and not masmorra.estado.chamado
	_pede.position.y = 1.45 + 0.06 * sin(Jogo.tempo * 2.0)
	_pede.modulate = Color.WHITE if quantas == PEDRAS else Color(0.35, 0.35, 0.42, 0.75)
	var perto := Jogo.jogador != null and Jogo.jogador.corpo.position.distance_to(position) < LE_A
	_letra.visible = _pede.visible and perto
	if _letra.visible:
		var quanto := EstadoDaMasmorra.por_extenso(masmorra.estado.falta())
		_letra.text = "Pronto" if quantas == PEDRAS else quanto[0].to_upper() + quanto.substr(1)
