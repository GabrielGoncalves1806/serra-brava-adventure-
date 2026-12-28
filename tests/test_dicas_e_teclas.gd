extends RefCounted
# Nenhuma dica mostra tecla errada, nem no teclado nem no controle, e a primeira briga ensina a rolar e a defender (tarefa L76).

const PE := Vector3(128.5, 50, 128.5)
# Nome de tecla escrito à mão num texto do jogo. Quem sabe os nomes é o teclas.gd; clique de clicar na tela pode.
const PROIBIDO := "\\b(WASD|Tab|Esc|Espaço|F5|F6|RT|LT|LB|RB|Back|Start)\\b|\\b[Bb]otão (direito|esquerdo)\\b|[Aa]perte o analógico|[Cc]lique (direito|esquerdo)|(^|[ (\"])[B-DF-NP-Z] (abre|pula|gira|rola|troca|mostra|anda|·)|[Aa]perte [A-Z]\\b"

var p: Principal
var d: Dicas

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().physics_frame

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	for x in range(120, 137):
		for z in range(120, 137):
			Jogo.mundo.definir_bloco(Vector3i(x, 49, z), Mundo.Bloco.TERRA)
	p.jogador.corpo.position = PE
	await _quadros(3)
	Jogo.fauna.set_physics_process(false)
	d = p.barra.find_children("*", "Dicas", true, false)[0]

func _fechar() -> void:
	Controle.usando = false
	p.free()
	Jogo.concluidos = []
	Teclas.voltar_ao_padrao()
	Teclas.voltar_ao_padrao(true)

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func test_nenhum_nome_de_tecla_escrito_a_mao() -> bool:
	var acha := RegEx.create_from_string(PROIBIDO)
	var texto := RegEx.create_from_string("\"([^\"]*)\"")
	var ruins := []
	for pasta: String in ["ui", "jogador", "sistemas", "nucleo", "mundo", "itens"]:
		for nome in DirAccess.get_files_at("res://scripts/" + pasta):
			if not nome.ends_with(".gd") or nome == "teclas.gd":
				continue
			for linha in FileAccess.get_file_as_string("res://scripts/%s/%s" % [pasta, nome]).split("\n"):
				for m in texto.search_all(linha.get_slice("  # ", 0)):
					if acha.search(m.get_string(1)) != null:
						ruins.append([nome, m.get_string(1)])
	for nome in DirAccess.get_files_at("res://data"):
		for m in texto.search_all(FileAccess.get_file_as_string("res://data/" + nome)):
			if acha.search(m.get_string(1)) != null:
				ruins.append([nome, m.get_string(1)])
	for r: Array in ruins:
		print("   ", r)
	return ruins.is_empty()

# Troca tudo por teclas que não existem no padrão: a dica tem que falar a nova e não a velha.
func test_a_dica_segue_a_troca() -> bool:
	var certo := []
	for par: Array in [["rolar", KEY_F, "F rola"], ["camera", KEY_G, "G troca a visão"], ["jornada", KEY_H, "H mostra a jornada"], ["interagir", KEY_T, "com T"],
			["inventario", KEY_I, "I abre a mochila"], ["girar_peca", KEY_U, "U gira"], ["mover_frente", KEY_UP, "↑"], ["correr", KEY_Z, "Z corre"], ["colocar", KEY_X, "X na terra"],
			["quebrar", KEY_B, "segure B"]]:
		Teclas.trocar(par[0], par[1])
		var tudo := "\n".join((Dicas.PASSOS + [Dicas.ROLAR, Dicas.MUDA, Dicas.FILA, Dicas.ARCO, Dicas.NO_BRACO, Dicas.DEFENDER]).map(func(q: Array) -> String: return Teclas.dizer(q[1])))
		certo.append(tudo.contains(par[2]) and not tudo.contains("{"))
	Teclas.voltar_ao_padrao()
	Controle.usando = true
	for par: Array in [["rolar", JOY_BUTTON_LEFT_SHOULDER, "LB rola"], ["inventario", JOY_BUTTON_BACK, "Back abre a mochila"], ["colocar", Teclas.RT, "Segure RT pra defender"], ["camera", JOY_BUTTON_A, "Aperte A pra trocar a visão"]]:
		Teclas.trocar(par[0], par[1], true)
		var tudo := "\n".join((Dicas.PASSOS + [Dicas.ROLAR, Dicas.MUDA, Dicas.FILA, Dicas.ARCO, Dicas.NO_BRACO, Dicas.DEFENDER]).map(func(q: Array) -> String: return Teclas.dizer(q[2])))
		certo.append(tudo.contains(par[2]) and not tudo.contains("{"))
	Controle.usando = false
	Teclas.voltar_ao_padrao(true)
	return _certo(certo)

func test_defender_diz_a_tecla_certa() -> bool:
	var certo := [Teclas.dizer("{o defender}") == "O botão direito"]
	Teclas.trocar("colocar", KEY_X)
	certo.append(Teclas.dizer("{o defender}") == "X")
	Teclas.trocar("defender", KEY_F)
	certo.append(Teclas.dizer("Segure {o defender}") == "Segure F")
	Teclas.voltar_ao_padrao()
	return _certo(certo)

func test_o_balao_e_a_barra_seguem_a_troca() -> bool:
	await _abrir()
	var certo := []
	Teclas.trocar("interagir", KEY_T)
	Teclas.trocar("barra_2", KEY_Z)
	await _quadros(2)
	certo.append(p.barra.slots[1]._numero.text == "Z" and p.barra.slots[0]._numero.text == "1")
	certo.append(Teclas.dizer(Barra.ACAO) == "T · ")
	Controle.usando = true
	certo.append(Teclas.dizer(Barra.ACAO) == "A · ")
	Controle.usando = false
	p.mochila.abrir()
	certo.append(p.mochila._dica.text.contains("Z") and not p.mochila._dica.text.contains("1 a 8"))
	Teclas.voltar_ao_padrao()
	p.mochila._atualizar()
	certo.append(p.mochila._dica.text.contains("1 a 8"))
	_fechar()
	return _certo(certo)

# Quem aprendeu no celular vê de novo no PC; sem escudo, só a de rolar; com ele, as duas juntas; cada uma some quando a pessoa faz.
func test_a_primeira_briga_ensina_os_dois() -> bool:
	await _abrir()
	for passo: Array in Dicas.PASSOS + [["encarado"], ["rolar"], ["noite"], ["caverna"], ["no_braco"], ["defender"], ["aparar"]]:
		Jogo.progressao.marcar("dica:" + passo[0])
	Jogo.covil.visto = true
	var certo := [d._qual() == ""]
	var a := Jogo.fauna.criar("javali", PE + Vector3(0, 0, -3))
	a.set_physics_process(false)
	a.estado = Animal.Estado.ATACA
	certo.append(d._qual().contains("C rola") and not d._qual().contains("defender"))
	p.jogador.inventario.slots[Inventario.SEGUNDA] = {"id": &"escudo_madeira", "n": 1}
	certo.append(d._qual().contains("C rola") and d._qual().contains("botão direito pra defender"))
	Controle.usando = true
	certo.append(d._qual().contains("X rola") and d._qual().contains("LT pra defender"))
	Controle.usando = false
	p.jogador.rolamento.numero = 1
	certo.append(not d._qual().contains("rola") and d._qual().contains("defender"))
	p.jogador.escudo.numero = 1
	p.jogador.escudo.defesa = Escudo.Defesa.APAROU
	certo.append(d._qual() == "")
	_fechar()
	return _certo(certo)
