extends RefCounted
# O facho do marcador no mundo (tarefa L17).

var p: Principal
var j: Jogador
var f: Fachos

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	f = p.fachos
	Jogo.fauna.set_physics_process(false)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)
	await _quadros(4)

func _fechar() -> void:
	Jogo.pausar(false)
	p.free()

func _quadros(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false

func _acesos() -> int:
	return f.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.visible).size()

func test_um_facho_por_marcador_a_vista() -> bool:
	await _abrir()
	var aqui := j.corpo.position
	Jogo.mapa.criar(j, aqui + Vector3(30, 0, 0), "Casa", 0)
	Jogo.mapa.criar(j, aqui + Vector3(0, 0, 40), "Lago", 1)
	await _quadros(2)
	var certo := [_acesos() == 2]
	Jogo.mapa.mudar(j, Jogo.mapa.marcadores[0]["id"], {"a_vista": false})
	await _quadros(2)
	certo.append(_acesos() == 1)
	Jogo.mapa.apagar(j, Jogo.mapa.marcadores[1]["id"])
	await _quadros(2)
	certo.append(_acesos() == 0)
	Jogo.mapa.mudar(j, Jogo.mapa.marcadores[0]["id"], {"a_vista": true})
	await _quadros(2)
	certo.append(_acesos() == 1)
	Jogo.mapa.carregar({})
	await _quadros(2)
	certo.append(_acesos() == 0)
	_fechar()
	return _certo(certo)

func test_some_de_perto() -> bool:
	await _abrir()
	var camera := j.camera_rig.camera
	var olho := camera.global_position
	var certo := []
	for par: Array in [[3.0, 0.0], [6.9, 0.0], [14.1, 1.0], [60.0, 1.0]]:
		certo.append(is_equal_approx(f.medir(olho + Vector3(par[0], -1, 0), olho, camera.far)["forca"], par[1]))
	var meio: float = f.medir(olho + Vector3(10, -1, 0), olho, camera.far)["forca"]
	certo.append(meio > 0.1 and meio < 0.9)
	_fechar()
	return _certo(certo)

# No celular a câmera só desenha até uns 74 m.
func test_longe_fica_na_mesma_direcao_e_dentro_da_vista() -> bool:
	await _abrir()
	p.desenhar_com(Qualidade.NIVEIS[Qualidade.LEVE])
	var camera := j.camera_rig.camera
	var olho := camera.global_position
	var lugar := olho + Vector3(120, -20, -160)
	var d := f.medir(lugar, olho, camera.far)
	var certo := [camera.far < 100.0, d["onde"].distance_to(olho) < camera.far * 0.95, d["onde"].distance_to(olho) > camera.far * 0.5,
		(d["onde"] - olho).normalized().is_equal_approx((lugar - olho).normalized()), d["metros"] == 200]
	# perto não muda nada
	var perto := olho + Vector3(20, -2, 0)
	certo.append(f.medir(perto, olho, camera.far)["onde"].is_equal_approx(perto) and f.medir(perto, olho, camera.far)["metros"] == 20)
	_fechar()
	return _certo(certo)

func test_nome_some_no_menu() -> bool:
	await _abrir()
	Jogo.mapa.criar(j, j.corpo.position + Vector3(0, 0, -30), "Casa", 0)
	await _quadros(2)
	var certo := [f.nomes.is_visible_in_tree()]
	p.mochila.abrir()
	await _quadros(2)
	certo.append(not f.nomes.visible)
	p.mochila.fechar()
	await _quadros(2)
	certo.append(f.nomes.visible)
	_fechar()
	return _certo(certo)
