extends RefCounted
# Tarefa P5: a dica mora no alto da tela, é curta, some sozinha e se desliga nas Opções. Aviso de perigo não é dica.

const CURTA := 72  # letras, já com o nome da tecla no lugar

var p: Principal
var d: Dicas

func _abrir(dedo := false) -> void:
	Toque.usando = dedo
	Opcoes.mudar("dicas", true)
	Jogo.semente = 12345
	Jogo.concluidos = []
	Salvar.caminho = "user://save_dicas_no_alto.json"
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	Salvar.automatico = false
	Jogo.fauna.set_physics_process(false)
	d = p.barra.find_children("*", "Dicas", true, false)[0]

func _fechar() -> void:
	p.free()
	Toque.usando = false
	Opcoes.mudar("dicas", true)
	Jogo.pausar(false)
	Jogo.concluidos = []
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save_dicas_no_alto.json"))

func _passar(segundos: float) -> void:
	for k in int(segundos * 10.0):
		d._process(0.1)

func _diz(certo: Array) -> bool:
	var falhou := range(certo.size()).filter(func(i: int) -> bool: return not certo[i])
	if not falhou.is_empty():
		print("   falhou: ", falhou, " de ", certo, " | ", d._texto.text if is_instance_valid(d) else "")
	return falhou.is_empty()

func test_mora_no_alto_nos_dois_tamanhos() -> bool:
	var certo := []
	for dedo: bool in [false, true]:
		_abrir(dedo)
		_passar(0.5)
		var tela := d.get_viewport_rect().size
		var cabe := d.get_combined_minimum_size()
		certo.append_array([d.visible, d.offset_top <= 20.0, d.offset_top + cabe.y <= tela.y * 0.17, cabe.x <= tela.x * 0.5])
		_fechar()
	return _diz(certo)

func test_some_sozinha_e_so_volta_depois() -> bool:
	_abrir()
	_passar(0.5)
	var certo := [d.visible]
	_passar(Dicas.DURA_MAX + 1.0)
	certo.append(not d.visible)
	_passar(Dicas.VOLTA_S - 20.0)
	certo.append(not d.visible)
	var voltou := false
	for k in 300:  # volta, e some outra vez: basta ter aparecido
		d._process(0.1)
		voltou = voltou or d.visible
	certo.append(voltou)
	_fechar()
	return _diz(certo)

func test_dica_nova_aparece_na_hora_e_a_urgente_nao_some() -> bool:
	_abrir()
	_passar(Dicas.DURA_MAX + 1.0)
	var certo := [not d.visible]
	Jogo.progressao.marcar("dica:andar")  # aprendeu: a seguinte é outra, e não espera
	_passar(0.5)
	certo.append_array([d.visible, d._texto.text.begins_with("Cate")])
	d.set_process(false)
	d._mostrar("Agora!", true)
	for k in 200:
		d._envelhecer(0.1)
	certo.append(d.visible)
	_fechar()
	return _diz(certo)

func test_a_chave_desliga_as_dicas_e_nao_os_avisos() -> bool:
	_abrir()
	var certo := [Opcoes.PADRAO.get("dicas", false) == true]
	Opcoes.mudar("dicas", false)
	_passar(0.5)
	certo.append(not d.visible)
	Eventos.aviso.emit("Você está congelando. Acenda uma fogueira ou desça")
	p.barra._process(0.1)
	certo.append_array([p.barra.mensagem.visible, p.barra.mensagem.text.contains("congelando")])
	Opcoes.mudar("dicas", true)
	_passar(0.5)
	certo.append(d.visible)
	p.pausa.alternar()
	p.pausa._abrir_opcoes()
	certo.append(not p.pausa.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "Dicas na tela").is_empty())
	_fechar()
	return _diz(certo)

func test_todas_sao_curtas_nos_quatro_jeitos() -> bool:
	var compridas := []
	var constantes: Dictionary = (load("res://scripts/ui/dicas.gd") as Script).get_script_constant_map()
	var frases: Array = []
	for nome: String in constantes:
		var v: Variant = constantes[nome]
		if v is String:
			frases.append(v)
		elif v is Array:
			for linha: Variant in v:
				if linha is Array:
					frases.append_array((linha as Array).slice(1))
				elif linha is String and (linha as String).contains(" "):
					frases.append(linha)
	for f: String in frases:
		for controle: bool in [false, true]:
			Controle.usando = controle
			var dita := Teclas.dizer(f).replace("%s", "noroeste")
			if dita.length() > CURTA and not compridas.has(dita):
				compridas.append(dita)
	Controle.usando = false
	for dita: String in compridas:
		print("   ", dita.length(), ": ", dita)
	return compridas.is_empty() and frases.size() > 60
