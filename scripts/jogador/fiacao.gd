extends Node3D
class_name Fiacao
# Esticar o fio de cobre: um clique em cada ponta. Enquanto isso, o fio acompanha a mão.

const FIO := &"fio_cobre"
const MAO := Vector3(0, 1.15, 0)

var de: Estrutura = null  # onde a primeira ponta está presa
var _jogador: Jogador
var _solto := MeshInstance3D.new()
var _tinta := StandardMaterial3D.new()

func _init(dono: Jogador) -> void:
	_jogador = dono
	_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_solto.material_override = _tinta
	_solto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solto.visible = false
	add_child(_solto)

func clicar() -> String:
	acompanhar()
	var ate := _jogador.alvo.get("objeto") as Estrutura
	if ate == null:
		return ""
	if not ate.dados().has("fio"):
		return ate.dados().get("sem_fio", "Aí não tem onde prender o fio")
	if de == null:
		de = ate
		Sons.tocar("fio", ate.ponta())
		Eventos.aviso.emit("Preso. Agora faça o mesmo na outra ponta")
		return ""
	if ate == de:
		de = null
		return ""
	var problema := Pedidos.aplicar({"tipo": &"ligar", "quem": _jogador, "item": _jogador.mao(), "celula": de.celula, "ate": ate.celula}, atender)
	if problema == "":
		de = null
		Sons.tocar("fio", ate.ponta())
	return problema

# Prende ou, se já tinha fio entre as duas, solta e devolve o rolo.
func atender(pedido: Dictionary) -> String:
	var a := Jogo.construcao.em(pedido["celula"])
	var b := Jogo.construcao.em(pedido["ate"])
	var mochila: Inventario = pedido["quem"].inventario
	if Jogo.fabrica.soltar(a, b):
		if mochila.adicionar(FIO, 1) > 0:
			Jogo.drops.soltar(FIO, 1, b.position + Vector3.UP)
		return ""
	var problema := Jogo.fabrica.energia.pode_ligar(a, b)
	if problema == "" and mochila.remover(FIO, 1):
		Jogo.fabrica.ligar(a, b)
	return problema

# Larga a ponta se ela sumiu ou se o fio saiu da mão.
func acompanhar() -> void:
	if not is_instance_valid(de) or de.is_queued_for_deletion() or _jogador.mao() != FIO:
		de = null

func _process(_dt: float) -> void:
	acompanhar()
	_solto.visible = de != null
	if de == null:
		return
	var ate := _jogador.alvo.get("objeto") as Estrutura
	var prende := ate != null and ate != de and ate.dados().has("fio")
	var fim := ate.ponta() if prende else _jogador.boneco.position + MAO
	var pode := Jogo.fabrica.energia.pode_ligar(de, ate) == "" if prende else de.ponta().distance_to(fim) <= Energia.ALCANCE
	_tinta.albedo_color = Color("#7be07f") if pode else Color("#ff6a55")
	_solto.mesh = Fios.malha(de.ponta(), fim, 0.03)
