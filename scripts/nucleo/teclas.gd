extends RefCounted
class_name Teclas
# Qual tecla, botão do mouse e botão do controle faz cada coisa. O padrão mora no project.godot; as opções guardam só o que a pessoa trocou.
# Código: tecla é o número dela (pelo lugar no teclado, não pela letra), botão do mouse é negativo, e no controle é o do botão.

const NENHUMA := -999  # o zero é o A do controle
# As tabelas moram em comandos.gd.
const LT := Comandos.LT
const RT := Comandos.RT
const ASSUNTOS := Comandos.ASSUNTOS
const NOMES := Comandos.NOMES
const ASSUNTOS_DO_CONTROLE := Comandos.ASSUNTOS_DO_CONTROLE
const NOMES_NO_CONTROLE := Comandos.NOMES_NO_CONTROLE
const JUNTO := Comandos.JUNTO
const NO_CONTROLE := Comandos.NO_CONTROLE
const NAS_TELAS := ["interagir", "inventario", "mapa", "jornada", "ui_save", "ui_load"]  # valem com uma tela aberta, onde o clique é de clicar

const BOTOES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "analógico esquerdo", JOY_BUTTON_RIGHT_STICK: "analógico direito", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "direcional ↑", JOY_BUTTON_DPAD_DOWN: "direcional ↓", JOY_BUTTON_DPAD_LEFT: "direcional ←", JOY_BUTTON_DPAD_RIGHT: "direcional →",
	LT: "LT", RT: "RT",
}
const CANCELA := "Esc cancela"
const FIXOS := "Não mudam: Esc fecha e pausa · a roda do mouse troca o item · Shift e a roda aproximam · o mouse olha"
const FIXOS_DO_CONTROLE := "Não mudam: Start pausa · o analógico esquerdo anda e o direito olha · nas telas, A clica, X é o clique direito e B fecha"
const CLIQUES := {MOUSE_BUTTON_LEFT: "clique esquerdo", MOUSE_BUTTON_RIGHT: "clique direito", MOUSE_BUTTON_MIDDLE: "botão do meio",
	MOUSE_BUTTON_XBUTTON1: "botão lateral 1", MOUSE_BUTTON_XBUTTON2: "botão lateral 2"}
const ESPECIAIS := {KEY_SPACE: "Espaço", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down"}
const ESCREVEM := [KEY_BACKSPACE, KEY_DELETE, KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END, KEY_ENTER, KEY_SHIFT]  # num campo de texto, além das letras

static var _de := {}           # ação -> código
static var _de_controle := {}

# As que se trocam.
static func todas(controle := false) -> Array:
	var lista := []
	for a: Array in ASSUNTOS_DO_CONTROLE if controle else ASSUNTOS:
		lista.append_array(a[1])
	return lista

static func da(acao: String, controle := false) -> int:
	if _de.is_empty():
		aplicar()
	return _de_controle[JUNTO.get(acao, acao)] if controle else _de[acao]

# O que esse botão do controle faz; "" = nada.
static func do_botao(b: int) -> String:
	return _quem_usa(b, true)

static func _quem_usa(codigo: int, controle: bool) -> String:
	for acao: String in todas(controle):
		if codigo != NENHUMA and da(acao, controle) == codigo:
			return acao
	return ""

static func nome_da_acao(acao: String, controle := false) -> String:
	return NOMES_NO_CONTROLE.get(acao, NOMES.get(acao, acao)) if controle else NOMES[acao]

# Põe a ação no código e guarda. Devolve o que dizer à pessoa; se não pôde, por quê, e nada muda.
static func trocar(acao: String, codigo: int, controle := false) -> String:
	var velho := da(acao, controle)
	if codigo == velho:
		return "%s já é %s" % [nome_da_acao(acao, controle), nome(codigo, controle)]
	var problema := _porque_nao(acao, codigo, controle)
	var outra := _quem_usa(codigo, controle)
	if problema == "" and outra != "":
		if not controle and velho == NENHUMA:
			problema = "%s já é %s. Escolha outra" % [grande(nome(codigo)), nome_da_acao(outra)]
		elif _porque_nao(outra, velho, controle) != "":
			problema = "%s ficaria com %s, que é de clicar nas telas. Escolha outra" % [nome_da_acao(outra, controle), nome(velho, controle)]
	if problema != "":
		return problema
	var agora: Dictionary = (_de_controle if controle else _de).duplicate()
	agora[acao] = codigo
	if outra != "":
		agora[outra] = velho
	_guardar(agora, controle)
	var disse := "%s agora é %s" % [nome_da_acao(acao, controle), nome(codigo, controle)]
	return disse if outra == "" else disse + ", e %s ficou com %s" % [nome_da_acao(outra, controle), nome(velho, controle)]

static func voltar_ao_padrao(controle := false) -> void:
	_guardar(_padrao(controle), controle)

static func _guardar(agora: Dictionary, controle: bool) -> void:
	var padrao := _padrao(controle)
	var so := {}
	for acao: String in agora:
		if agora[acao] != padrao[acao]:
			so[acao] = agora[acao]
	Opcoes.mudar("botoes_do_controle" if controle else "teclas", so)
	aplicar()
	Eventos.teclas_mudaram.emit()

static func _padrao(controle: bool) -> Dictionary:
	if controle:
		return NO_CONTROLE
	var padrao := {}
	for acao: String in todas():
		padrao[acao] = NENHUMA
		for e: InputEvent in ProjectSettings.get_setting("input/" + acao)["events"]:
			if codigo_de(e) != NENHUMA:
				padrao[acao] = codigo_de(e)
	return padrao

# Teclado e mouse: o código do que foi apertado; NENHUMA se não é nem um nem outro.
static func codigo_de(e: InputEvent) -> int:
	if e is InputEventKey:
		return e.physical_keycode if e.physical_keycode != 0 else e.keycode
	return -e.button_index if e is InputEventMouseButton else NENHUMA

static func _porque_nao(acao: String, codigo: int, controle: bool) -> String:
	if controle:
		return "" if BOTOES.has(codigo) and codigo != JOY_BUTTON_START else "Esse botão não dá pra usar"
	if codigo in [0, NENHUMA, KEY_ESCAPE, KEY_META, KEY_CAPSLOCK]:
		return "Essa tecla não dá pra usar"
	if codigo < 0 and not CLIQUES.has(-codigo):
		return "A roda do mouse já troca o item da mão"
	if codigo in [-MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_RIGHT] and acao in NAS_TELAS:
		return "O clique é de clicar nas telas. Escolha outra tecla pra %s" % nome_da_acao(acao)
	return ""

# Lê as opções e põe tudo no InputMap.
static func aplicar() -> void:
	_de = _repartir(false, Opcoes.pegar("teclas"))
	_de_controle = _repartir(true, Opcoes.pegar("botoes_do_controle"))
	for acao: String in _de:
		var eixos := InputMap.action_get_events(acao).filter(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and not e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT])
		InputMap.action_erase_events(acao)
		for e: InputEvent in eixos:
			InputMap.action_add_event(acao, e)
		if _de[acao] != NENHUMA:
			InputMap.action_add_event(acao, _evento(_de[acao]))
		if direto_no_mapa(acao):
			var gatilho := InputEventJoypadMotion.new()
			gatilho.device = -1
			gatilho.axis = (_de_controle[acao] - 100) as JoyAxis
			gatilho.axis_value = 1.0
			InputMap.action_add_event(acao, gatilho)
		Input.action_release(acao)  # a tecla que estava apertada na troca não vai soltar a ação antiga

# Bater e colocar no gatilho vão pelo InputMap, sem passar pelo Controle.
static func direto_no_mapa(acao: String) -> bool:
	return acao in ["quebrar", "colocar"] and _de_controle[acao] in [LT, RT]

static func _evento(codigo: int) -> InputEvent:
	var e: InputEvent
	if codigo > 0:
		e = InputEventKey.new()
		e.physical_keycode = codigo as Key
	else:
		e = InputEventMouseButton.new()
		e.button_index = -codigo as MouseButton
	e.device = -1
	return e

# Primeiro o que a pessoa escolheu, depois o padrão no que sobrou. Ação nova cujo padrão ela já usa em outra coisa fica com uma tecla livre.
static func _repartir(controle: bool, escolhas: Dictionary) -> Dictionary:
	var padrao := _padrao(controle)
	var fica := {}
	var usados := {}
	for acao: String in padrao:
		var c: Variant = escolhas.get(acao)
		if c is int and _porque_nao(acao, c, controle) == "" and not usados.has(c):
			fica[acao] = c
			usados[c] = true
	for acao: String in padrao:
		if not fica.has(acao) and not usados.has(padrao[acao]):
			fica[acao] = padrao[acao]
			if padrao[acao] != NENHUMA:
				usados[padrao[acao]] = true
	for acao: String in padrao:
		for livre: int in (BOTOES if controle else range(KEY_A, KEY_Z + 1)) if not fica.has(acao) else []:
			if not usados.has(livre) and _porque_nao(acao, livre, controle) == "":
				fica[acao] = livre
				usados[livre] = true
				break
	return fica

# Uma tela que se abre e fecha por tecla pergunta por aqui: escrevendo num campo, letra é só letra.
static func apertou(quem: Node, event: InputEvent, acao: String) -> bool:
	return event.is_action_pressed(acao) and not (event is InputEventKey and quem.get_viewport().gui_get_focus_owner() is LineEdit \
		and (event.physical_keycode < KEY_SPECIAL or event.physical_keycode in ESCREVEM))

static func nome(codigo: int, controle := false) -> String:
	if controle:
		return BOTOES.get(codigo, "botão %d" % codigo)
	if codigo == NENHUMA or ESPECIAIS.has(codigo):
		return ESPECIAIS.get(codigo, "")
	if codigo < 0:
		return CLIQUES.get(-codigo, "botão %d do mouse" % -codigo)
	var letra := codigo  # a letra que está escrita naquele lugar, no teclado desta máquina
	if DisplayServer.get_name() != "headless":
		letra = DisplayServer.keyboard_get_label_from_physical(codigo as Key)
	return OS.get_keycode_string((letra if letra != 0 else codigo) as Key).replace("Kp ", "Num ")

# Como a pessoa está jogando agora: "R", "clique direito", "LT". Com artigo, pra "segure o botão direito".
static func nome_da(acao: String, artigo := false) -> String:
	var c := da(acao, Controle.usando)
	if c == NENHUMA:
		c = da(JUNTO[acao])
	var n := nome(c, Controle.usando)
	if not artigo or n != n.to_lower():
		return n
	return "o " + n.replace("clique", "botão")

# Troca {acao} e {o acao} pela tecla que está valendo, e {andar} e {barra} pelas do conjunto.
static func dizer(texto: String) -> String:
	var pedacos := texto.split("{")
	var pronto := pedacos[0]
	for i in range(1, pedacos.size()):
		var acao := pedacos[i].get_slice("}", 0)
		var n := ""
		match acao:
			"andar":
				n = _juntas(["mover_frente", "mover_esquerda", "mover_tras", "mover_direita"])
			"barra":
				n = _juntas(range(Inventario.BARRA).map(func(k: int) -> String: return "barra_%d" % (k + 1)), ", ")
				n = "1 a 8" if n == "1, 2, 3, 4, 5, 6, 7, 8" else n
			_:
				n = nome_da(acao.trim_prefix("o "), acao.begins_with("o "))
		pronto += (grande(n) if pronto == "" or pronto.ends_with(". ") else n) + pedacos[i].get_slice("}", 1)
	return pronto

static func _juntas(acoes: Array, entre := "") -> String:
	var nomes := acoes.map(func(a: String) -> String: return nome(da(a)))
	return (entre if entre != "" or nomes.all(func(n: String) -> bool: return n.length() == 1) else " ").join(nomes)

static func grande(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)
