extends RefCounted
# O número do golpe não enche a placa de vídeo (tarefa J24): cada tamanho de letra que a fonte desenha é uma folha que o motor guarda pra sempre.

const PE := Vector3(128.5, 50, 128.5)

# Quem rodou antes no mesmo processo pode já ter desenhado estes tamanhos: sem esquecer, a conta daria zero.
func _esquecer() -> void:
	var ts := TextServerManager.get_primary_interface()
	for f: RID in ThemeDB.fallback_font.get_rids():
		ts.font_clear_size_cache(f)

func _tamanhos() -> int:
	var ts := TextServerManager.get_primary_interface()
	var soma := 0
	for f: RID in ThemeDB.fallback_font.get_rids():
		soma += ts.font_get_size_cache_list(f).size()
	return soma

func test_o_pulo_do_numero_nao_faz_letra_nova() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	Jogo.fauna.set_physics_process(false)
	p.jogador._pular_pra(PE)
	var t: LutaNaTela = p.barra.find_children("*", "LutaNaTela", true, false)[0]
	t.set_process(false)
	var a := Jogo.fauna.criar("ogro", PE + Vector3(0, 0, -3))
	a.set_physics_process(false)
	var camera := t.get_viewport().get_camera_3d()
	camera.look_at(a.corpo.position + Vector3.UP * 1.9)
	_esquecer()
	var antes := _tamanhos()
	for forca: float in [1.0, Golpe.FORTE]:
		Eventos.acertou.emit(a, 6.0, forca, false)
	var na_vista := t.numeros.size() == 2 and not camera.is_position_behind(t.numeros[0]["onde"])
	for k in 54:
		t.passar(LutaNaTela.DURA_S / 60.0)
		t.queue_redraw()
		await Engine.get_main_loop().process_frame
	var novos := _tamanhos() - antes
	if novos < 1 or novos > 3 or not na_vista:  # a letra, e o contorno do golpe comum e do forte
		print("tamanhos de letra novos: ", novos, ", na vista: ", na_vista)
	p.free()
	Jogo.tempo = 0.0
	return na_vista and novos >= 1 and novos <= 3
