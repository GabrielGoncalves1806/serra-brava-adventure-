extends RefCounted
# Fogo e partículas reduzidos: menos do que só enfeita, na hora; o que avisa ou machuca fica inteiro (tarefa Z2).

# Os que fazem gerador de partícula e ficam de fora de propósito: a poeira da parede é a pista do segredo, e o aquecimento é o ensaio das tintas.
const INTEIROS := ["parede_que_sopra.gd", "aquecimento.gd"]
# O que avisa ou machuca não sabe que a opção existe.
const AVISAM := ["sistemas/sopro_de_fogo.gd", "sistemas/marca_no_chao.gd", "sistemas/marca_de_golpe.gd", "sistemas/ponto_fraco.gd", "sistemas/parede_que_sopra.gd"]

func _raiz() -> Window:
	return (Engine.get_main_loop() as SceneTree).root

func _certo(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func _limpar() -> void:
	Opcoes.mudar("fogo_reduzido", false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opcoes.arquivo))

func _geradores(de: Node) -> Array:
	return de.find_children("*", "CPUParticles3D", true, false)

func _quantas(de: Node) -> Array:
	return _geradores(de).map(func(p: CPUParticles3D) -> int: return p.amount)

# Menos que cheio, e nunca nada.
func _menos(agora: Array, cheio: Array) -> bool:
	if agora.size() != cheio.size() or agora.is_empty():
		return false
	for i in agora.size():
		if agora[i] >= cheio[i] or agora[i] < 3:
			print("   gerador ", i, ": ", cheio[i], " -> ", agora[i])
			return false
	return true

func test_vem_completo_e_fica_guardado() -> bool:
	_limpar()
	var certo := [Opcoes.PADRAO["fogo_reduzido"] == false, Opcoes.pegar("fogo_reduzido") == false]
	Opcoes.mudar("fogo_reduzido", true)
	Opcoes.guardar()
	Opcoes._valores.clear()
	certo.append(Opcoes.pegar("fogo_reduzido") == true)
	_limpar()
	return _certo(certo)

func test_a_fogueira_troca_na_hora() -> bool:
	_limpar()
	var f := Fogo.da_fogueira()
	_raiz().add_child(f)
	var cheio := _quantas(f)
	var chama: ShaderMaterial = (f.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	var mexe: float = chama.get_shader_parameter("mexe")
	Opcoes.mudar("fogo_reduzido", true)
	var certo := [_menos(_quantas(f), cheio), f._luz.visible, chama.get_shader_parameter("mexe") < mexe, chama.get_shader_parameter("mexe") > 0.0]
	Opcoes.mudar("fogo_reduzido", false)
	certo.append_array([_quantas(f) == cheio, chama.get_shader_parameter("mexe") == mexe])
	f.free()
	_limpar()
	return _certo(certo)

# Quem nasce com a opção ligada já nasce com menos; quem estava fora da cena na hora da troca acerta ao entrar.
func test_quem_nasce_depois_e_quem_estava_fora() -> bool:
	_limpar()
	var ref := Fogo.da_fogueira()
	_raiz().add_child(ref)
	var cheio := _quantas(ref)
	ref.free()
	var fora := Fogo.da_fogueira()
	Opcoes.mudar("fogo_reduzido", true)
	_raiz().add_child(fora)
	var nova := Fogo.da_fogueira()
	_raiz().add_child(nova)
	var certo := [_menos(_quantas(fora), cheio), _menos(_quantas(nova), cheio)]
	fora.free()
	nova.free()
	_limpar()
	return _certo(certo)

func _lascas() -> Array:
	var pai := Node3D.new()
	_raiz().add_child(pai)
	Lascas.do_objeto(pai, "arvore", Vector3.ZERO, Vector3.UP, true)
	Lascas.do_objeto(pai, "arvore", Vector3.ZERO, Vector3.UP, false)
	Lascas.faisca(pai, Vector3.ZERO, Vector3.UP)
	Lascas.poeira(pai, Mundo.Bloco.TERRA, Vector3.ZERO, Vector3.UP)
	var q := _quantas(pai)
	pai.free()
	return q

func test_lasca_faisca_e_poeira_vem_menos() -> bool:
	_limpar()
	var cheio := _lascas()
	Opcoes.mudar("fogo_reduzido", true)
	var certo := [cheio == [22, 9, 9, 13], _menos(_lascas(), cheio)]
	_limpar()
	return _certo(certo)

# A neve continua sendo neve: o tempo que faz não some.
func test_o_ar_do_lugar_vem_menos_e_a_neve_continua() -> bool:
	_limpar()
	var clima := Clima.new()
	_raiz().add_child(clima)
	var cheio := _quantas(clima)
	var folhas: FolhasCaindo = clima._folhas
	Opcoes.mudar("fogo_reduzido", true)
	var certo := [_menos(_quantas(clima), cheio), clima._flocos.amount >= 200,
		folhas.multimesh.visible_instance_count > 30, folhas.multimesh.visible_instance_count < FolhasCaindo.QUANTAS / 2, Moitas.quantas() == 1]
	Opcoes.mudar("fogo_reduzido", false)
	certo.append_array([_quantas(clima) == cheio, folhas.multimesh.visible_instance_count == -1, Moitas.quantas() == Moitas.QUANTAS])
	clima.free()
	_limpar()
	return _certo(certo)

func test_a_coluna_que_se_ve_de_longe_fica_inteira() -> bool:
	_limpar()
	Opcoes.mudar("fogo_reduzido", true)
	var f := Fogo.de_vapor()
	_raiz().add_child(f)
	var certo := [_quantas(f) == [20]]
	f.free()
	_limpar()
	return _certo(certo)

func _scripts(pasta: String) -> Array:
	var todos := []
	for nome in DirAccess.get_files_at(pasta):
		if nome.ends_with(".gd"):
			todos.append(pasta + "/" + nome)
	for dentro in DirAccess.get_directories_at(pasta):
		todos.append_array(_scripts(pasta + "/" + dentro))
	return todos

# Gerador novo que esquecer da opção reprova aqui.
func test_todo_gerador_obedece_e_o_que_avisa_nao() -> bool:
	var certo := []
	for caminho: String in _scripts("res://scripts"):
		var texto := FileAccess.get_file_as_string(caminho)
		if texto.contains("CPUParticles3D.new()") and not INTEIROS.has(caminho.get_file()) and not texto.contains("Particulas."):
			print("   sem a opção: ", caminho)
			certo.append(false)
	for caminho: String in AVISAM:
		var texto := FileAccess.get_file_as_string("res://scripts/" + caminho)
		certo.append(texto != "" and not texto.contains("Particulas") and not texto.contains("fogo_reduzido"))
	return _certo(certo)

func test_o_botao_na_aba_video() -> bool:
	_limpar()
	var o := TelaOpcoes.new()
	_raiz().add_child(o)
	o.mostrar(TelaOpcoes.VIDEO)
	var achar := func(texto: String) -> Button:
		for b: Button in o.grades[TelaOpcoes.VIDEO].find_children("*", "Button", true, false):
			if b.text == texto:
				return b
		return null
	var b: Button = achar.call("Completos")
	var certo := [b != null and b.is_visible_in_tree(),
		o.grades[TelaOpcoes.VIDEO].find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Fogo e partículas")]
	if b != null:
		b.pressed.emit()
		certo.append_array([b.text == "Reduzidos", Opcoes.pegar("fogo_reduzido") == true])
		b.pressed.emit()
		certo.append_array([b.text == "Completos", Opcoes.pegar("fogo_reduzido") == false])
	o.free()
	TelaOpcoes.ultima = TelaOpcoes.SOM
	_limpar()
	return _certo(certo)
