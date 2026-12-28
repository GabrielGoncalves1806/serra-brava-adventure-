extends RefCounted
# O peso das máquinas novas (tarefa A20): quem faz sombra é pouco, e o miúdo some de longe.

const Campo := preload("res://tests/campo_da_farm.gd")
const COM_SOMBRA := {"quebrador": 3, "colocador": 3, "funil": 2, "filtro": 3, "composteira": 3, "triturador": 3}  # corpo, braço e ferramenta; corpo, lança e coisa; corpo e fole; corpo, porta e o que passa em cima; corpo, tambor e pedra; corpo e os dois rolos

func test_so_o_grande_faz_sombra_e_o_miudo_some_de_longe() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var certo := []
	var x := 1
	for id: String in COM_SOMBRA:
		var e := campo.construir(StringName(id), Vector3i(x, 0, 5))
		x += 3
		var peca: RefCounted = Jogo.fabrica.peca(e)
		if peca is Quebrador:
			peca.inserir(&"machado4", 1)
		elif peca is Colocador:
			peca.inserir(&"muda_arvore", 20)
		elif peca is Filtro:
			peca.escolhido = &"madeira"
			peca.inserir(&"madeira", 1)
		elif peca is Composteira:
			peca.inserir(&"cipo", 5)
		elif peca is Triturador:
			peca.inserir(&"cobre", 5)
		for i in 20:
			await Engine.get_main_loop().process_frame
		var fazem := 0
		for m: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null or m.get_parent().get_parent() is Engenho or m.get_parent() is Engenho:  # o mastro do fio é de todas
				continue
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				fazem += 1
			elif m.visibility_range_end <= 0.0 or m.visibility_range_end > 40.0:
				certo.append(false)
		if fazem > COM_SOMBRA[id]:
			print(id, " tem ", fazem, " peças com sombra")
		certo.append(fazem <= COM_SOMBRA[id])
	campo.fechar()
	return Campo.certo(certo)

# Oito quebradores postos juntos não batem no mesmo quadro.
func test_cada_maquina_no_seu_compasso() -> bool:
	var comecos := {}
	for x in 8:
		comecos[Quebrador.new(Vector3i(100 + x * 3, 40, 100), 0)._olha_em] = true
	return Campo.certo([comecos.size() >= 4, comecos.keys().all(func(s: float) -> bool: return s >= 0.0 and s < Braco.OLHA_S)])

static func _triangulos(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i) / 3
	return n

# As peças de uma máquina, paradas no lugar em que nasceram: [quantos triângulos, a caixa de tudo].
func _peso(id: String) -> Array:
	var malhas: Array = [Obras.fixa(StringName(id))]
	for comeco: String in Obras.VIVAS[id]:
		malhas.append(Obras.viva(StringName(id), comeco, Vector3.ZERO))
	var caixa: AABB = malhas[0].get_aabb()
	for m: ArrayMesh in malhas:
		if m.get_surface_count() == 0:
			print(id, " tem peça viva vazia")
			return [INF, caixa]
		caixa = caixa.merge(m.get_aabb())
	return [malhas.reduce(func(a: int, m: ArrayMesh) -> int: return a + _triangulos(m), 0), caixa]

func test_na_leve_cada_maquina_e_magra_e_do_mesmo_tamanho() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var antes := Qualidade.nivel()
	var certo := []
	for id: String in COM_SOMBRA:
		Opcoes.mudar("qualidade", Qualidade.ALTA)
		var cheia := _peso(id)
		Opcoes.mudar("qualidade", Qualidade.LEVE)
		var magra := _peso(id)
		var igual: bool = (cheia[1].position - magra[1].position).length() < 0.08 and (cheia[1].end - magra[1].end).length() < 0.08
		if magra[0] > 1500 or not igual:
			print(id, " ", cheia, " ", magra)
		certo.append(magra[0] <= 1500 and magra[0] < cheia[0] and igual)
	Opcoes.mudar("qualidade", antes)
	campo.fechar()
	return Campo.certo(certo)

func test_longe_da_camera_o_desenho_para_e_volta_no_lugar() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	Jogo.fabrica.set_physics_process(false)
	var e := campo.construir(&"quebrador", Vector3i(5, 0, 5))
	var vivo: QuebradorVivo = e.find_children("*", "QuebradorVivo", true, false)[0]
	var q: Quebrador = Jogo.fabrica.peca(e)
	q.inserir(&"machado4", 1)
	q.trabalhando = true
	q.andou = 0.0
	var cam := Camera3D.new()
	campo.p.add_child(cam)
	var certo := []
	var aqui := e.position
	for caso: Array in [[Vector3(0, 2, 6), 0.0, true], [Vector3(0, 2, 90), 0.6, false], [Vector3(0, 2, 6), 0.6, true]]:
		cam.look_at_from_position(aqui + caso[0], aqui)
		cam.make_current()
		q.andou = caso[1] * q.ritmo
		vivo._process(0.016)
		certo.append(vivo.a_vista() == caso[2])
		certo.append(is_equal_approx(vivo.grau(), QuebradorVivo.angulo(caso[1] if caso[2] else 0.0, 50.0)))
	cam.look_at_from_position(aqui + Vector3(0, 2, 6), aqui + Vector3(0, 2, 40))  # perto, mas de costas
	cam.make_current()
	certo.append(not vivo.a_vista())
	campo.fechar()
	return Campo.certo(certo)
