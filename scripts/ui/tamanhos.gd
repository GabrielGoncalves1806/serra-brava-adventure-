extends RefCounted
class_name Tamanhos
# As medidas das telas de mexer com a mão: no PC as de sempre, no celular as que o dedo acerta sem mirar.

const ALVO := 84.0  # uns 9 mm no aparelho do dono (409 pontos por polegada), com a tela crescida por `Toque.MENU`
const SLOT_MAX := 92
const SLOT_MIN := 64
const SLOT_APERTADO := 56
const DOBRADA_MAX := 66   # com a barra em duas linhas, mais que isto passa da altura
const FORA := 270.0       # da largura da mochila, o que não é lugar: abas, folgas e vãos

static func letra(pc: int) -> int:
	return roundi(pc * 1.3) if Toque.usando else pc

static func lado(pc: int) -> int:
	return roundi(pc * 1.5) if Toque.usando else pc

# Catorze slots deitados têm que caber na largura: os oito da barra e, do lado, seis do baú.
static func slot(pc: int) -> int:
	return clampi(floori((_largura() - 130.0) / (6.0 + Inventario.BARRA)), SLOT_MIN, SLOT_MAX) if Toque.usando else pc

# E na mochila, treze: a barra e, do lado, os cinco do corpo, com as abas. Em tela estreita (ou com recorte de câmera grande) a barra dobra em duas linhas, bastam onze, e quem aperta é a altura.
static func slot_da_mochila(pc: int) -> int:
	if not Toque.usando:
		return pc
	if barra_em_linha() == Inventario.BARRA:
		return mini(floori((_largura() - FORA) / 13.0), slot(pc))
	return clampi(floori((_largura() - FORA) / 11.0), SLOT_APERTADO, DOBRADA_MAX)

# Quantos da barra por linha, nas telas de mexer.
static func barra_em_linha() -> int:
	return Inventario.BARRA if not Toque.usando or _largura() - FORA >= SLOT_MIN * 13.0 else 4

# O lado de cada lugar da barra de jogar, no dedo: com oito, a tela estreita aperta um pouco, pra não encostar no direcional.
static func da_barra(tela: Vector2) -> int:
	return clampi(roundi(72.0 + (tela.x - 1280.0) / 32.0), 72, 82)

# A da tela, sem a folga dos lados.
static func _largura() -> float:
	var tela := Vector2((Engine.get_main_loop() as SceneTree).root.size)
	return maxf(1280.0, 720.0 * tela.aspect()) / Toque.MENU - 2.0 * Toque.recuo()

# Organizar o baú e guardar nos baús: a tecla de girar a construção e, no controle, a de ir pro próximo item. Com uma tela aberta nenhuma das duas faz outra coisa.
static func pediu_arrumar(no: Node, event: InputEvent) -> bool:
	if Controle.usando:
		return event is InputEventAction and event.is_action_pressed("item_depois")
	return event is InputEventKey and Teclas.apertou(no, event, "girar_peca")

static func tecla_de_arrumar() -> String:
	if Toque.usando:
		return ""
	var codigo := Teclas.da("item_depois" if Controle.usando else "girar_peca", Controle.usando)
	return " (%s)" % Teclas.nome(codigo, Controle.usando) if codigo > 0 or Controle.usando else ""  # posta num botão do mouse, aqui ela é clique

static func botao(b: Button, largura := ALVO) -> Button:
	if Toque.usando:
		b.custom_minimum_size = b.custom_minimum_size.max(Vector2(largura, ALVO))
		b.add_theme_font_size_override("font_size", letra(16))
	return b

# A placa da tela, no meio dela. No celular, `cheio` estica até a folga dos lados.
static func placa(dona: Node, cheio := false) -> PanelContainer:
	var painel := PanelContainer.new()
	var volta: Container = MarginContainer.new() if cheio and Toque.usando else CenterContainer.new()
	if Toque.usando:
		painel.add_theme_stylebox_override("panel", Estilo.painel(14))
		if cheio:
			for par: Array in [["margin_left", Toque.recuo()], ["margin_right", Toque.recuo()], ["margin_top", 8.0], ["margin_bottom", 8.0]]:
				volta.add_theme_constant_override(par[0], int(par[1]))
	volta.set_anchors_preset(Control.PRESET_FULL_RECT)
	volta.mouse_filter = Control.MOUSE_FILTER_IGNORE  # em volta é fora: ali se joga no chão
	volta.add_child(painel)
	dona.add_child(volta)
	return painel
