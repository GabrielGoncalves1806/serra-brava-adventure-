extends RefCounted
# Ir de um canto do mundo a outro de uma vez (tarefa A27): a ilha de lá se levanta antes, o chão está montado e na cor certa quando a tela abre, e ninguém cai nem apanha no caminho.

const Viajante := preload("res://tests/viajante.gd")

var v := Viajante.new()

func test_ilha_que_ainda_nao_existe() -> bool:
	v.abrir()
	var casa := v.j.corpo.position
	var certo := []
	for id: String in ["farol", "partida"]:
		var onde := v.pe_em(id)
		certo.append(not Jogo.arquipelago.prontas.has(id))
		certo.append_array(await v.ir(onde))
		certo.append_array([Jogo.arquipelago.prontas.has(id), Ilhas.em(v.j.corpo.position).get("id") == id])
	v.j.camera_rig.usar(CameraRig.Modo.TERCEIRA)  # aqui a câmera chega de frente pra ele
	certo.append_array(await v.ir(casa))
	certo.append(absf(angle_difference(v.j.boneco.rotation.y, 0.7 + PI)) < 0.05)
	for k in 200:  # e quando o que ficou pra trás sai da memória, o de cá continua certo
		v.p.visao._process(0.016)
	certo.append_array(v.chao_certo())
	v.fechar()
	return v.diz(certo)

func test_larga_o_que_estava_fazendo() -> bool:
	v.abrir()
	var t := Jogo.travessia
	var de := v.j.corpo.position
	v.j.inventario.adicionar(&"escudo_ferro", 1)
	v.j.dormindo = false
	var certo := []
	t.levar(v.j, de + Vector3(3, 0, 0), 0.0)
	var pra: Vector3 = t._onde
	t.levar(v.j, Vector3.ZERO, 0.0)  # uma por vez
	certo.append(t._onde == pra)
	v.j.ferir(30.0)
	certo.append(v.j.status.vida == 100.0)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	while t.ativa():
		await Engine.get_main_loop().process_frame
	certo.append(not Jogo.pausado and not v.p.mochila.visible and v.j.barco == null)
	v.fechar()
	return v.diz(certo)
