extends RefCounted
# Qualidade de vídeo (tarefa D4): no PC nada muda, e trocar de nível ida e volta não deixa resto.

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await _quadros(3)
	return p

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _escolher(n: int) -> void:
	Opcoes.mudar("qualidade", n)
	Eventos.qualidade_mudou.emit()
	await _quadros(3)

func _retrato(p: Principal) -> Array:
	var a := p._ambiente
	return [Engine.get_main_loop().root.scaling_3d_scale, a.ssao_enabled, a.glow_enabled, p._sol.shadow_enabled, p._sol.directional_shadow_mode,
		p._sol.directional_shadow_max_distance, p.jogador.camera_rig.camera.far, snappedf(a.fog_depth_end, 1.0), _miudeza(p),
		_shader(MalhaChunk.material_chao()), _shader(Malha.material()), _shader(Malha.material_polido()), _shader(Relva.material())]

func _shader(m: ShaderMaterial) -> String:
	return m.shader.resource_path.get_file()

# até onde aparece um graveto
func _miudeza(p: Principal) -> float:
	for o: Node in p.objetos.get_children():
		if o is ObjetoMundo and o.tipo == "graveto":
			return (o.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).visibility_range_end
	return -1.0

func test_no_pc_e_o_jogo_de_sempre() -> bool:
	Opcoes.mudar("qualidade", -1)
	var p := await _abrir()
	var veio := _retrato(p)
	var certo: bool = Qualidade.nivel() == Qualidade.ALTA and veio.slice(0, 7) == [1.0, true, true, true, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 70.0, 400.0] and veio[7] >= 140.0 and veio[8] == 85.0
	p.free()
	if not certo:
		print(veio)
	return certo

func test_leve_corta_e_a_volta_nao_deixa_resto() -> bool:
	Opcoes.mudar("qualidade", -1)
	var p := await _abrir()
	var antes := _retrato(p)
	await _escolher(Qualidade.LEVE)
	var leve := _retrato(p)
	await _escolher(Qualidade.ALTA)
	var depois := _retrato(p)
	p.free()
	Opcoes.mudar("qualidade", -1)
	var no_menu: float = Engine.get_main_loop().root.scaling_3d_scale
	var certo: bool = depois == antes and no_menu == 1.0 and leve[0] < 0.8 and not leve[1] and not leve[2] and leve[3] \
		and leve[4] == DirectionalLight3D.SHADOW_ORTHOGONAL and leve[6] < 100.0 and leve[7] < leve[6] and leve[8] < 40.0 \
		and antes.slice(9) == ["chao.gdshader", "modelo.gdshader", "modelo.gdshader", "relva.gdshader"] \
		and leve.slice(9) == ["chao_leve.gdshader", "modelo_leve.gdshader", "modelo_leve.gdshader", "relva_leve.gdshader"]
	if not certo:
		print(antes, leve, depois, no_menu)
	return certo

# Longe, as árvores do chunk são desenhadas juntas: cada uma tem que aparecer uma vez só, solta ou no monte.
func test_longe_junta_e_ninguem_some_nem_dobra() -> bool:
	var p := await _abrir()
	p.objetos.terminar()
	await _quadros(120)
	var certo: bool = _conta_certa(p, "no começo") and p.objetos.bosque.juntos() > 500
	p.jogador._pular_pra(Vector3(170.5, Jogo.mundo.altura(170, 128), 128.5))
	await _quadros(120)
	certo = _conta_certa(p, "depois de andar 40 m") and certo
	# derrubada longe do jogador: some do monte
	var longe: ObjetoMundo = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arvore" and not o._corpo.visible)[0]
	var tinha: int = p.objetos.bosque.juntos()
	longe.destruido.emit(longe)
	longe.queue_free()
	await _quadros(60)
	certo = _conta_certa(p, "depois de derrubar uma de longe") and certo and p.objetos.bosque.juntos() < tinha
	p.free()
	return certo

func _conta_certa(p: Principal, quando: String) -> bool:
	var escondidas := 0
	var perto_escondida := 0
	for o: ObjetoMundo in p.objetos._vivos.values():
		if not o._corpo.visible:
			escondidas += 1
			perto_escondida += int(o.position.distance_to(p.jogador.corpo.position) < 14.0)
	var no_monte: int = p.objetos.bosque.juntos()
	if escondidas != no_monte or perto_escondida > 0:
		print(quando, ": escondidas ", escondidas, ", no monte ", no_monte, ", perto e escondidas ", perto_escondida)
		return false
	return true
