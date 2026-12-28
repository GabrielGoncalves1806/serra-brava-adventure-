extends RefCounted
class_name Tamanhos
# As medidas das telas de mexer com a mão: no PC as de sempre, no celular as que o dedo acerta sem mirar.

const ALVO := 84.0  # uns 9 mm no aparelho do dono (409 pontos por polegada), com a tela crescida por `Toque.MENU`
const SLOT_MAX := 92
const SLOT_MIN := 64

static func letra(pc: int) -> int:
	return roundi(pc * 1.3) if Toque.usando else pc

static func lado(pc: int) -> int:
	return roundi(pc * 1.5) if Toque.usando else pc

# Doze slots deitados têm que caber na largura: mochila e baú, um do lado do outro.
static func slot(pc: int) -> int:
	return clampi(floori((_largura() - 130.0) / 12.0), SLOT_MIN, SLOT_MAX) if Toque.usando else pc

# E na mochila, oito: seis dela e dois do corpo, com as abas de um lado e o boneco no meio.
static func slot_da_mochila(pc: int) -> int:
	return clampi(floori((_largura() - 510.0) / 8.0), SLOT_MIN, slot(pc)) if Toque.usando else pc

# A da tela, sem a folga dos lados.
static func _largura() -> float:
	var tela := Vector2((Engine.get_main_loop() as SceneTree).root.size)
	return maxf(1280.0, 720.0 * tela.aspect()) / Toque.MENU - 2.0 * Toque.recuo()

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
