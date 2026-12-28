extends Control
class_name Minimapa
# O mapa no canto da tela, redondo. No PC quem põe na tela é a Barra; no celular é o Toque, e ele vira também botão.

const METROS := 80.0        # quantos cabem de lado a lado
const LADO := 176.0         # no PC
const ARO := 7.0
const OLHA_A_CADA := 0.4
const ENTERRADO := Color(0.42, 0.40, 0.46)

var jogador: Jogador
var apertado := false       # é um botão do Toque, como os outros
var _folha := DesenhoMapa.new()
var _planta := PlantaNaTela.new()  # dentro da dungeon, ela no lugar da folha
var _por_cima := Control.new()
var _embaixo := false       # dentro da caverna
var _olhar_em := 0.0
var _antes := []

func _init(dono: Jogador) -> void:
	jogador = dono
	size = Vector2(LADO, LADO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_folha.clip_contents = false  # o círculo já corta
	_folha.material = ShaderMaterial.new()
	_folha.material.shader = load("res://scripts/ui/redondo.gdshader")
	_por_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_cima.draw.connect(_enfeitar)
	_planta.material = _folha.material
	for c: Control in [_folha, _planta, _por_cima]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)

func na_tela(lugar: Vector2) -> Vector2:
	return size / 2.0 + (lugar - _aqui()) * size.x / (PlantaNaTela.METROS if _planta.visible else METROS)

func _aqui() -> Vector2:
	return Vector2(jogador.corpo.position.x, jogador.corpo.position.z)

func olhar() -> Vector2:
	return DesenhoMapa.frente(jogador)

# Onde desenhar cada marcador à vista: id -> {onde, longe, cor}.
func pontos() -> Dictionary:
	var lista := {}
	var ate := size.x / 2.0 - ARO - 4.0
	for m: Dictionary in Jogo.mapa.marcadores:
		if m["a_vista"]:
			var pra := na_tela(Vector2(m["lugar"].x, m["lugar"].z)) - size / 2.0
			lista[m["id"]] = {"onde": size / 2.0 + pra.limit_length(ate), "longe": pra.length() > ate, "cor": Mapa.CORES[m["cor"]]}
	return lista

# Os portais que cabem no círculo: [{onde, ligado}]. De longe não aparecem: quem quer achar um olha no mapa.
func portais() -> Array[Dictionary]:
	var todos: Array[Dictionary] = []
	for m in Portais.no_mapa():
		var onde := na_tela(Vector2(m["lugar"].x, m["lugar"].z))
		if onde.distance_to(size / 2.0) <= size.x / 2.0 - ARO - 8.0:
			todos.append({"onde": onde, "ligado": m["ligado"]})
	return todos

# O corpo de quem desmaiou: [{onde, longe, metros}].
func coisas() -> Array[Dictionary]:
	var todas: Array[Dictionary] = []
	var ate := size.x / 2.0 - ARO - 8.0
	for m in Jogo.caidos.minhas():
		var lugar := Vector2(m["lugar"].x, m["lugar"].z)
		var pra := na_tela(lugar) - size / 2.0
		todas.append({"onde": size / 2.0 + pra.limit_length(ate), "longe": pra.length() > ate, "metros": roundi(lugar.distance_to(_aqui()))})
	return todas

# Os amigos: [{onde, longe, pra, cor}]. De longe, ficam na beirada, do lado em que estão.
func amigos() -> Array[Dictionary]:
	var ate := size.x / 2.0 - ARO - 7.0
	var todos: Array[Dictionary] = []
	for a in DesenhoMapa.amigos():
		var pra := na_tela(a["onde"]) - size / 2.0
		todos.append({"onde": (size / 2.0 + pra.limit_length(ate)).snapped(Vector2.ONE * 0.2), "longe": pra.length() > ate, "pra": (a["pra"] as Vector2).snapped(Vector2.ONE * 0.02), "cor": a["cor"]})
	return todos

func _process(dt: float) -> void:
	visible = Opcoes.pegar("minimapa") and not Jogo.pausado
	if not visible:
		return
	_olhar_em -= dt
	if _olhar_em <= 0:
		_olhar_em = OLHA_A_CADA
		_embaixo = Jogo.mundo.fundo(jogador.corpo.position + Vector3.UP) >= Mundo.ESCURO
	var dentro := PlantaNaTela.de(jogador)
	_planta.olhar(dentro, jogador)
	_folha.visible = dentro == null
	_folha.modulate = ENTERRADO if _embaixo else Color.WHITE
	_folha.olhar(_aqui().snapped(Vector2.ONE * 0.1), size.x / METROS)
	var agora := [_aqui().snapped(Vector2.ONE * 0.1), olhar().snapped(Vector2.ONE * 0.02), size, apertado, Jogo.mapa.marcadores.hash(), Jogo.caidos.minhas().hash(), Portais.no_mapa().hash(), amigos().hash() if Jogo.em_rede else 0]
	if agora != _antes:
		_antes = agora
		_folha.material.set_shader_parameter("meio", size / 2.0)
		_folha.material.set_shader_parameter("raio", size.x / 2.0 - ARO / 2.0)
		_por_cima.queue_redraw()

func _letra(qual: String, onde: Vector2, cor: Color) -> void:
	_por_cima.draw_circle(onde, 10.0, Color("#2a1c12"), true, -1.0, true)
	_por_cima.draw_string(ThemeDB.fallback_font, onde + Vector2(-10, 5), qual, HORIZONTAL_ALIGNMENT_CENTER, 20, 14, cor)

func _enfeitar() -> void:
	var meio := size / 2.0
	var raio := size.x / 2.0 - ARO / 2.0
	_por_cima.draw_arc(meio, raio, 0, TAU, 64, Color("#2a1c12"), ARO, true)
	_por_cima.draw_arc(meio, raio, 0, TAU, 64, Estilo.OURO if apertado else Estilo.BORDA, 3.0, true)
	_letra("N", Vector2(meio.x, ARO + 7.0), Estilo.OURO)
	if not Toque.usando:  # a tecla que abre o mapa
		_letra("M", Vector2(meio.x, size.y - ARO - 7.0), Estilo.CREME)
	for e in portais():
		DesenhoMapa.portal(_por_cima, e["onde"], 7.0, e["ligado"])
	var lista := pontos()
	for id: int in lista:
		DesenhoMapa.losango(_por_cima, lista[id]["onde"], 5.0 if lista[id]["longe"] else 7.0, lista[id]["cor"])
	for c in coisas():
		DesenhoMapa.mochila(_por_cima, c["onde"], 9.0)
		if c["longe"]:  # os metros vão pra dentro, onde o círculo não corta
			var letra := _pra_dentro(c["onde"])
			_por_cima.draw_string_outline(ThemeDB.fallback_font, letra, "%d m" % c["metros"], HORIZONTAL_ALIGNMENT_CENTER, 60, 13, 5, Color("#2a1c12"))
			_por_cima.draw_string(ThemeDB.fallback_font, letra, "%d m" % c["metros"], HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color.WHITE)
	for a in amigos():
		DesenhoMapa.seta(_por_cima, a["onde"], a["pra"], 6.0 if a["longe"] else 9.0, a["cor"])
	DesenhoMapa.seta(_por_cima, meio, olhar(), 10.0)

func _pra_dentro(marca: Vector2) -> Vector2:
	var pro_meio := (size / 2.0 - marca).normalized()
	return marca + Vector2(pro_meio.x * 28.0 - 30.0, pro_meio.y * 20.0 + 5.0)
