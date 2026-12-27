extends RefCounted
# A pesca que se vê (tarefa X2): a linha vai da ponta da vara à boia nas duas visões, nada sobra na cena depois, e na 3ª pessoa o boneco não tapa a boia.

const DT := 1.0 / 60.0
const Y := 51
const PE := Vector3(128.5, Y, 134.5)

var p: Principal
var j: Jogador

func _abrir(modo: CameraRig.Modo) -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	Jogo.tempo = 60.0
	for x in range(110, 147):
		for z in range(108, 146):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 2, z), Mundo.Bloco.PEDRA)
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.AGUA if z < 131 and z > 109 and x > 111 and x < 145 else Mundo.Bloco.TERRA)
	j.set_physics_process(false)
	j.set_process(false)
	j._pular_pra(PE)
	j.camera_rig.usar(modo)
	j.camera_rig._yaw = 0.0
	j.camera_rig._pitch = -0.2
	j.inventario.slots[0] = {"id": &"vara_pesca", "n": 1}
	j.selecionar(0)
	j.pesca.sorte.seed = 5
	_andar(1.0)

func _fechar() -> void:
	Input.action_release("quebrar")
	p.free()
	Jogo.tempo = 0.0

func _andar(s: float) -> void:
	for i in roundi(s / DT):
		j._physics_process(DT)
		j._process(DT)

func _apertar() -> void:
	Input.action_press("quebrar")
	_andar(DT * 2)
	Input.action_release("quebrar")

func _ate(fase: Pesca.Fase) -> void:
	var t := 0.0
	while j.pesca.fase != fase and t < 20.0:
		_andar(DT)
		t += DT

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func test_a_linha_vai_da_vara_ate_a_boia() -> bool:
	var certo := []
	var medidas := []
	for modo: CameraRig.Modo in [CameraRig.Modo.PRIMEIRA, CameraRig.Modo.TERCEIRA]:
		_abrir(modo)
		certo.append(j.pesca._linha == null)  # sem pescar, nada na cena
		_apertar()
		for fase: Pesca.Fase in [Pesca.Fase.BOIA, Pesca.Fase.BELISCA, Pesca.Fase.FISGOU]:
			_ate(fase)
			_andar(0.4)
			var l := j.pesca._linha
			var na_vara := l.traco[0].distance_to(j.pesca.ponta(modo == CameraRig.Modo.PRIMEIRA))
			var na_boia := l.traco[-1].distance_to(l._gancho(j.pesca))
			medidas.append([modo, fase, na_vara, na_boia])
			certo.append(l.visible and na_vara < 0.05 and na_boia < 0.1 and l.alerta.visible == (fase == Pesca.Fase.FISGOU))
			for k in LinhaDePesca.PEDACOS:  # só desce: nenhum pedaço mergulha antes da boia
				certo.append(l.traco[k + 1].y <= l.traco[k].y + 0.001)
		certo.append(j.boneco.vara.nivel() >= 5 if j.boneco.is_visible_in_tree() else true)  # vergada
		j.pesca.presa = &"peixe_lua"
		_apertar()
		_andar(0.2)
		certo.append(j.pesca._linha.peixe.visible and not j.pesca._linha.boia.visible)
		_andar(1.5)
		certo.append(not j.pesca._linha.visible and j.boneco.ferramenta.mesh == Modelos.item(&"vara_pesca") and absf(j.camera_rig.camera.h_offset) < 0.02)
		_fechar()
	return _certo(certo, medidas)

# Na 3ª, entre a lente e a boia não passa o corpo dele. E a mão segura a vara.
func test_o_boneco_nao_tapa_a_boia() -> bool:
	_abrir(CameraRig.Modo.TERCEIRA)
	_apertar()
	_ate(Pesca.Fase.BOIA)
	_andar(1.0)
	var lente := j.camera_rig.camera.get_camera_transform().origin
	var perto := Geometry3D.get_closest_points_between_segments(lente, j.pesca.ponto, j.boneco.global_position, j.boneco.cabeca.global_position + Vector3.UP * 0.4)
	var folga := perto[0].distance_to(perto[1])
	var b := j.boneco
	var cabo := b.ferramenta.global_transform * Vector3(0, 0.125, 0)
	var certo := [folga > 0.45, cabo.distance_to(b.mao.global_position) < 0.12]
	var frente := b.global_transform.basis * Vector3(0, 0, 1)
	var pra_boia := (j.pesca.ponto - b.global_position) * Vector3(1, 0, 1)
	certo.append(frente.angle_to(pra_boia.normalized()) < 0.3)  # virado pra lá
	_fechar()
	return _certo(certo, folga)

func test_a_vara_verga_sem_se_desmanchar() -> bool:
	var pose := PoseDePesca.new()
	pose.peso = 1.0
	var certo := []
	var antes := 0.0
	for n in PoseDePesca.NIVEIS:
		var m := PoseDePesca.malha(PoseDePesca.VARA, n)
		pose.verga = n / float(PoseDePesca.NIVEIS - 1)
		var caixa := m.get_aabb()
		certo.append(m.get_faces().size() == Modelos.item(PoseDePesca.VARA).get_faces().size())
		certo.append(caixa.grow(0.03).has_point(pose.ponta()) and caixa.end.x >= antes)
		antes = caixa.end.x
	certo.append(antes > 0.35)
	return _certo(certo, antes)

# O19: voltando, a linha prende no focinho do peixe, e no alto do lixo, e não embaixo da barriga. Nas duas visões, com todos.
func test_a_linha_prende_na_boca() -> bool:
	var certo := []
	var medidas := []
	for modo: CameraRig.Modo in [CameraRig.Modo.PRIMEIRA, CameraRig.Modo.TERCEIRA]:
		_abrir(modo)
		for id: StringName in Peixes.PEIXES.keys() + Peixes.DIZ.keys():
			_apertar()
			_ate(Pesca.Fase.FISGOU)
			j.pesca.presa = id
			_apertar()
			_andar(0.25)
			var l := j.pesca._linha
			var caixa := l.peixe.mesh.get_aabb()
			var fim := (l.traco[-1] - l.peixe.position) * l.peixe.basis / l.peixe.scale.x / l.peixe.scale.x  # no espaço do modelo
			var u := (fim - caixa.position) / caixa.size
			var na_boca := u.x > 0.8 and u.x <= 1.01 and u.y > 0.2 and u.y < 0.75 and absf(u.z - 0.5) < 0.15
			if not Peixes.PEIXES.has(id):
				na_boca = u.y > 0.9 and u.y <= 1.01
			certo.append(l.peixe.visible and na_boca)
			if not certo[-1]:
				medidas.append([id, u.snappedf(0.01)])
			_andar(2.0)
		_fechar()
	return _certo(certo, medidas)

