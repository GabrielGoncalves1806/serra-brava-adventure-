extends RefCounted
# O que não se vê não gasta conta (tarefa J21): o mini chefe longe cochila, o arbusto só roda enquanto a fruta não volta, e a fogueira do cavaleiro esquenta igual.

const DT := 1.0 / 60.0

var p: Principal
var j: Jogador

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _abrir() -> void:
	Jogo.semente = 12345
	Jogo.tempo = 5.0
	p = Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	p.objetos.terminar()
	j = p.jogador
	for no: Node in [Jogo.fauna, Jogo.tocas, Jogo.covil, Jogo.redutos, j]:
		no.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	j.camera_rig.usar(CameraRig.Modo.PRIMEIRA)

func _fechar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(a: Animal, s: float) -> void:
	for k in int(s / DT):
		a._physics_process(DT)

# De onde ele está, a tantos metros, olhando pra ele ou de costas.
func _ficar(a: Animal, longe: float, olhando: bool) -> void:
	var onde := a.casa + Vector3(0, 0, longe)
	onde.y = Jogo.mundo.altura(floori(onde.x), floori(onde.z))
	j._pular_pra(onde)
	j.camera_rig._yaw = 0.0 if olhando else PI   # pra ele é -z
	j.camera_rig._pitch = 0.0
	j.camera_rig.seguir(onde + Jogador.OLHOS, DT)
	j.camera_rig._process(DT) if j.camera_rig.has_method("_process") else null

func test_o_mini_chefe_longe_cochila_e_acorda() -> bool:
	_abrir()
	var certo := []
	for especie: String in ["slime_rei", "cavaleiro"]:
		var u: Redutos.Um = Jogo.redutos.todos[especie]
		for k in 4:
			Jogo.redutos._physics_process(1.0)
		j._pular_pra(u.lugar + Vector3(0, 0, 40.0))
		j.camera_rig._yaw = PI
		Jogo.redutos._abriu = 2
		Jogo.redutos._physics_process(1.0)
		var a := u.bicho
		certo.append(a != null)
		if a == null:
			break
		_ficar(a, 45.0, false)
		_passar(a, 2.0)
		var era := a.corpo.position
		_passar(a, 12.0)
		certo.append_array([a.cochilando(), a.corpo.position == era])
		_ficar(a, 45.0, true)       # olhou pra lá
		_passar(a, 0.5)
		certo.append(not a.cochilando())
		_ficar(a, 45.0, false)
		_passar(a, 1.0)
		certo.append(a.cochilando())
		_ficar(a, 20.0, false)      # chegou, mesmo de costas
		_passar(a, 0.5)
		certo.append(not a.cochilando())
		_ficar(a, 45.0, false)
		_passar(a, 1.0)
		a.apanhar(5.0, j.corpo.position)   # flecha de longe
		certo.append(not a.cochilando())
		a._physics_process(DT)
		certo.append(not a.cochilando())
		Jogo.fauna.sumir(a)
		u.bicho = null
	_fechar()
	return _deu(certo, "cochilo")

# Bicho solto, e o de dungeon, nunca: quem liga é quem põe o mini chefe no mundo.
func test_so_quem_tem_casa_no_mundo_cochila() -> bool:
	_abrir()
	var certo := []
	for especie: String in ["lobo", "coelho", "slime_rei"]:
		var a := Jogo.fauna.criar(especie, j.corpo.position + Vector3(0, 0, 50))
		a.casa = a.corpo.position
		_ficar(a, 50.0, false)
		_passar(a, 2.0)
		certo.append(not a.cochilando())
		Jogo.fauna.sumir(a)
	_fechar()
	return _deu(certo, "só eles")

func test_o_arbusto_so_roda_ate_a_fruta_voltar() -> bool:
	_abrir()
	var o: ObjetoMundo = null
	for q: Node in p.objetos.get_children():
		if q is ObjetoMundo and (q as ObjetoMundo).tipo == "arbusto":
			o = q
			break
	var certo := [o != null]
	if o != null:
		o._process(DT)
		certo.append_array([not o.is_processing(), o._frutas.visible])
		o.interagir()
		certo.append(o.is_processing())
		o._process(DT)
		certo.append_array([o.is_processing(), not o._frutas.visible])
		Jogo.tempo = o.fruta_em + 1.0
		o._process(DT)
		certo.append_array([not o.is_processing(), o._frutas.visible])
		o._apanhar(0.05)   # a pancada ainda balança
		certo.append(o.is_processing())
	_fechar()
	return _deu(certo, "arbusto")

func test_a_fogueira_do_cavaleiro_esquenta_igual() -> bool:
	_abrir()
	for k in 4:
		Jogo.redutos._physics_process(1.0)
	var u: Redutos.Um = Jogo.redutos.todos["cavaleiro"]
	var fogo := Jogo.redutos._do_fogo(u.lugar)
	var certo := [u.enfeite != null]
	for x in range(-9, 10):
		for z in range(-9, 10):
			for y in [0, 3]:
				var q := u.lugar + Vector3(x, y, z)
				certo.append(Jogo.redutos.aquece(q) == (q.distance_to(fogo) < Redutos.AQUECE))
	_fechar()
	return _deu([not certo.has(false)], "fogueira")
