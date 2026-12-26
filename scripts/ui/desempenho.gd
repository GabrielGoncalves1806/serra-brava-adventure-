extends CanvasLayer
class_name Desempenho
# Mostra os quadros por segundo, se a opção pedir. E a medição: testa uma configuração por vez e mostra a tabela.

const ASSENTA_S := 1.2
const MEDE_S := 3.0
const ARQUIVO := "user://desempenho.txt"
# nome e o que muda em relação ao Leve
const PASSOS := [
	["Leve", {}],
	["Leve, com a pintura do PC", {"pintura_leve": false}],
	["Leve, resolução cheia", {"escala": 1.0}],
	["Leve, sem sombra do sol", {"sombra": 0.0}],
	["Leve, sem mato", {"relva": 0.0}],
	["Leve, vista de 40 m", {"vista": 40.0}],
	["Leve, com sombra de canto e brilho", {"canto": true, "brilho": true}],
	["Média", Qualidade.MEDIA],
	["Alta (a do PC)", Qualidade.ALTA],
]

var _principal: Principal
var _canto := Label.new()
var _painel := PanelContainer.new()
var _tabela := Label.new()
var _medindo := false

func montar(principal: Principal) -> void:
	_principal = principal
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("desempenho")
	Estilo.contorno(_canto)
	_canto.add_theme_font_size_override("font_size", 22)
	_canto.position = Vector2(Toque.recuo() + 190.0, 6) if Toque.usando else Vector2(16, 140)  # no celular, embaixo das barras fica o minimapa
	add_child(_canto)
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_painel.visible = false
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	_tabela.add_theme_font_size_override("font_size", 19)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.pressed.connect(func() -> void:
		_painel.visible = false
		Jogo.pausar(false))
	coluna.add_child(_tabela)
	coluna.add_child(fechar)
	_painel.add_child(coluna)
	add_child(_painel)

func _process(_dt: float) -> void:
	_canto.visible = _medindo or Opcoes.pegar("mostrar_fps")
	if not _medindo:
		_canto.text = "%d quadros/s" % Engine.get_frames_per_second()

# Fecha a pausa e mede com o jogo andando. Fique parado, olhando pro que quer medir.
func medir() -> void:
	if _medindo:
		return
	_medindo = true
	if _principal.pausa.visible:
		_principal.pausa.opcoes.fechar()
		_principal.pausa.alternar()
	var linhas: Array[String] = []
	for p: Array in PASSOS:
		var q: Dictionary = (Qualidade.NIVEIS[p[1]] if p[1] is int else Qualidade.NIVEIS[Qualidade.LEVE]).duplicate()
		if p[1] is Dictionary:
			q.merge(p[1], true)
		_principal.desenhar_com(q)
		_canto.text = "Medindo %d de %d. Fique parado" % [linhas.size() + 1, PASSOS.size()]
		await get_tree().create_timer(ASSENTA_S).timeout
		if not is_inside_tree():
			return
		linhas.append("%s:  %s" % [p[0], await _um_passo()])
	_principal.desenhar_com(Qualidade.agora())
	_medindo = false
	var tela := DisplayServer.window_get_size()
	_tabela.text = "%s · %s · %d × %d\n\n%s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), tela.x, tela.y, "\n".join(linhas)]
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f != null:
		f.store_string(_tabela.text)
	_painel.visible = true
	Jogo.pausar(true)

func _um_passo() -> String:
	var quadros := 0
	var de := Time.get_ticks_usec()
	while Time.get_ticks_usec() - de < MEDE_S * 1000000.0:
		await get_tree().process_frame
		quadros += 1
	var s := (Time.get_ticks_usec() - de) / 1000000.0
	return "%.0f quadros/s (%.0f ms) · %d desenhos · %d mil triângulos" % [quadros / s, 1000.0 * s / quadros,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]
