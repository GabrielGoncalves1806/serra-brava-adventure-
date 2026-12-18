extends RefCounted

const TECLAS := {
	"mover_frente": KEY_W, "mover_tras": KEY_S, "mover_esquerda": KEY_A, "mover_direita": KEY_D,
	"correr": KEY_SHIFT, "interagir": KEY_E, "inventario": KEY_TAB, "largar": KEY_Q,
	"camera": KEY_V, "ui_save": KEY_F5, "ui_load": KEY_F6,
}
const MOUSE := {
	"quebrar": MOUSE_BUTTON_LEFT, "usar": MOUSE_BUTTON_LEFT,
	"colocar": MOUSE_BUTTON_RIGHT, "girar": MOUSE_BUTTON_MIDDLE,
}

func _tecla(codigo: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	return e

func _botao(indice: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = indice
	e.pressed = true
	return e

# O evento tem que disparar a ação certa e nenhuma outra do jogo.
func _confere(evento: InputEvent, esperadas: Array) -> bool:
	var certo := true
	for acao in TECLAS.keys() + MOUSE.keys():
		var dispara := InputMap.event_is_action(evento, acao)
		if dispara != (acao in esperadas):
			print(evento.as_text(), " em ", acao, ": disparou=", dispara, ", esperado=", not dispara)
			certo = false
	return certo

func test_cada_tecla_dispara_so_a_sua_acao() -> bool:
	var certo := true
	for acao in TECLAS:
		certo = _confere(_tecla(TECLAS[acao]), [acao]) and certo
	return certo

func test_botoes_do_mouse() -> bool:
	var certo := _confere(_botao(MOUSE_BUTTON_LEFT), ["quebrar", "usar"])
	certo = _confere(_botao(MOUSE_BUTTON_RIGHT), ["colocar"]) and certo
	return _confere(_botao(MOUSE_BUTTON_MIDDLE), ["girar"]) and certo

func test_salvar_e_carregar_uma_vez_por_aperto() -> bool:
	var fonte: String = (load("res://scripts/jogador/jogador.gd") as GDScript).source_code
	return fonte.contains('is_action_just_pressed("ui_save")') \
		and fonte.contains('is_action_just_pressed("ui_load")')
